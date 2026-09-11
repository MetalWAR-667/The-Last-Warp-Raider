extends SceneTree

# ==============================================================================
# AUTOMATED VALIDATION TEST: FORTRESS CUT 0H/0I — SETPIECE RHYTHM & CURVE SUPPRESSION
# ==============================================================================

func _init() -> void:
	print("[TEST] Initializing Fortress Cut 0H/0I Setpiece Rhythm & Curve Suppression Test...")

	var scene_res = load("res://art_tests/fortress_integration_test.tscn")
	if not scene_res:
		push_error("[TEST FAIL] Could not load fortress_integration_test.tscn")
		quit(1)
		return

	var scene = scene_res.instantiate()
	if not scene:
		push_error("[TEST FAIL] Failed to instantiate fortress_integration_test.tscn")
		quit(1)
		return

	root.add_child(scene)
	await process_frame
	await process_frame

	# 1. Verify Invariants (PlayerShip, bounds, camera)
	var player = scene.get_node_or_null("PlayerShip") as PlayerShip
	var cam = scene.get_node_or_null("Camera3D") as Camera3D
	if not player or not cam:
		push_error("[TEST FAIL] PlayerShip or Camera3D missing")
		quit(1)
		return

	if absf(player.bounds_x - 13.5) > 0.1 or absf(player.bounds_y - 7.2) > 0.1:
		push_error("[TEST FAIL] Player bounds changed: x=%f, y=%f" % [player.bounds_x, player.bounds_y])
		quit(1)
		return
	print("[TEST PASS] PlayerShip authority, bounds (13.5x7.2), and Camera3D invariants verified.")

	# 2. Verify Initial State & Cooldown range
	if scene.setpiece_state != FortressIntegrationTest.SetpieceState.WAITING:
		push_error("[TEST FAIL] Initial state expected WAITING, got %d" % scene.setpiece_state)
		quit(1)
		return

	if scene.current_cooldown_target < 5.0 or scene.current_cooldown_target > 9.0:
		push_error("[TEST FAIL] Initial cooldown out of [5.0, 9.0] range: %f" % scene.current_cooldown_target)
		quit(1)
		return
	print("[TEST PASS] Initial WAITING state and cooldown (%f s) within [5.0, 9.0] range." % scene.current_cooldown_target)

	# 3. Test Setpiece Generation & Grammar Over 60 Setpieces in STRAIGHT
	scene.curve_mode = FortressIntegrationTest.CurveMode.STRAIGHT
	scene.debug_encounter_group = FortressIntegrationTest.EncounterGroup.FORCE_HAZARD
	var observed_counts = {1: 0, 2: 0, 3: 0}
	var observed_families = {"VERTICAL": 0, "HORIZONTAL": 0, "DIAGONAL_X": 0}
	var total_tested = 60

	for s in range(total_tested):
		scene._spawn_next_setpiece()
		var count = scene.current_setpiece_count
		if count < 1 or count > 3:
			push_error("[TEST FAIL] Setpiece count %d out of [1, 3] range!" % count)
			quit(1)
			return
		observed_counts[count] = observed_counts.get(count, 0) + 1

		if scene.active_pieces.size() != count:
			push_error("[TEST FAIL] active_pieces size %d does not match count %d" % [scene.active_pieces.size(), count])
			quit(1)
			return

		var prev_was_h = false
		var prev_h_y = 0.0

		for idx in range(scene.active_pieces.size()):
			var ap = scene.active_pieces[idx]
			# Allowed families: VERTICAL, HORIZONTAL, or DIAGONAL_X
			if ap.type != "VERTICAL" and ap.type != "HORIZONTAL" and ap.type != "DIAGONAL_X":
				push_error("[TEST FAIL] Invalid obstacle family '%s' spawned in STRAIGHT grammar!" % ap.type)
				quit(1)
				return
			observed_families[ap.type] = observed_families.get(ap.type, 0) + 1

			# Check internal spacing
			var expected_z = FortressIntegrationTest.SPAWN_Z - float(idx) * FortressIntegrationTest.SETPIECE_SPACING
			if absf(ap.node.position.z - expected_z) > 0.01:
				push_error("[TEST FAIL] Piece %d spawn Z %f does not match expected %f (spacing=%f)" % [idx, ap.node.position.z, expected_z, FortressIntegrationTest.SETPIECE_SPACING])
				quit(1)
				return

			# Check Horizontal Y range & consecutive separation
			if ap.type == "HORIZONTAL":
				if ap.target_y < FortressIntegrationTest.HORIZONTAL_MIN_Y - 0.01 or ap.target_y > FortressIntegrationTest.HORIZONTAL_MAX_Y + 0.01:
					push_error("[TEST FAIL] Horizontal beam Y %f out of safe range [%f, %f]" % [ap.target_y, FortressIntegrationTest.HORIZONTAL_MIN_Y, FortressIntegrationTest.HORIZONTAL_MAX_Y])
					quit(1)
					return

				if prev_was_h:
					var delta_y = absf(ap.target_y - prev_h_y)
					if delta_y < FortressIntegrationTest.MIN_HORIZONTAL_Y_DELTA - 0.01:
						push_error("[TEST FAIL] Consecutive horizontals vertical delta %f < MIN_HORIZONTAL_Y_DELTA (%f)!" % [delta_y, FortressIntegrationTest.MIN_HORIZONTAL_Y_DELTA])
						quit(1)
						return

				prev_was_h = true
				prev_h_y = ap.target_y
			elif ap.type == "DIAGONAL_X":
				# Verify DIAGONAL_X has 2 child arms rotated ~45 and -45 degrees
				var arm_count = 0
				for child in ap.node.get_children():
					if child is Node3D:
						var rz_deg = rad_to_deg(child.rotation.z)
						if absf(absf(rz_deg) - 45.0) < 1.0:
							arm_count += 1
				if arm_count != 2:
					push_error("[TEST FAIL] DIAGONAL_X did not have 2 crossed 45-degree arms! Found %d" % arm_count)
					quit(1)
					return
				prev_was_h = false
			else:
				prev_was_h = false

	# Verify all 3 piece counts (1, 2, 3) were observed
	for k in [1, 2, 3]:
		if observed_counts[k] == 0:
			push_error("[TEST FAIL] Piece count %d was never observed in %d setpieces!" % [k, total_tested])
			quit(1)
			return
			
	# Verify all 3 families (VERTICAL, HORIZONTAL, DIAGONAL_X) were observed
	for f in ["VERTICAL", "HORIZONTAL", "DIAGONAL_X"]:
		if observed_families[f] == 0:
			push_error("[TEST FAIL] Family '%s' was never spawned in %d setpieces!" % [f, total_tested])
			quit(1)
			return
			
	print("[TEST PASS] 60 setpieces tested: counts distribution=%s, family distribution=%s (all 3 observed)." % [str(observed_counts), str(observed_families)])

	# 4. Test Flight, Fixed-Y during approach, and Cooldown Trigger on Final Piece Completion
	scene.debug_rng_seed = 42
	scene._rng.seed = 42
	scene._spawn_next_setpiece()
	while scene.current_setpiece_count != 3:
		scene._spawn_next_setpiece()

	var p0 = scene.active_pieces[0]
	var p1 = scene.active_pieces[1]
	var p2 = scene.active_pieces[2]

	var initial_y0 = p0.target_y
	var initial_y1 = p1.target_y
	var initial_y2 = p2.target_y

	# Advance time step by step and verify Y does not change
	for frame in range(30):
		scene._process(0.016)
		if p0.type == "HORIZONTAL" and absf(p0.target_y - initial_y0) > 0.001:
			push_error("[TEST FAIL] Piece 0 Y changed mid-flight!")
			quit(1)
			return
		if p1.type == "HORIZONTAL" and absf(p1.target_y - initial_y1) > 0.001:
			push_error("[TEST FAIL] Piece 1 Y changed mid-flight!")
			quit(1)
			return
		if p2.type == "HORIZONTAL" and absf(p2.target_y - initial_y2) > 0.001:
			push_error("[TEST FAIL] Piece 2 Y changed mid-flight!")
			quit(1)
			return
	print("[TEST PASS] Horizontal beam Y remains fixed during flight approach (no mid-approach re-rolls).")

	# Advance until piece 0 and 1 pass DESPAWN_Z while piece 2 is still in flight
	while scene.setpiece_state == FortressIntegrationTest.SetpieceState.ACTIVE and is_instance_valid(p2.node) and p2.node.position.z < -50.0:
		scene._process(0.05)

	if scene.setpiece_state != FortressIntegrationTest.SetpieceState.ACTIVE:
		push_error("[TEST FAIL] State switched to WAITING while piece 2 was still deep in tunnel!")
		quit(1)
		return
	print("[TEST PASS] State remains ACTIVE after piece 0 and 1 clear while piece 2 is still in flight.")

	# Advance until piece 2 clears DESPAWN_Z
	while scene.setpiece_state == FortressIntegrationTest.SetpieceState.ACTIVE:
		scene._process(0.05)

	if scene.setpiece_state != FortressIntegrationTest.SetpieceState.WAITING:
		push_error("[TEST FAIL] State did not transition to WAITING after final piece passed DESPAWN_Z!")
		quit(1)
		return

	if scene.cooldown_timer < 5.0 or scene.cooldown_timer > 9.0:
		push_error("[TEST FAIL] New cooldown %f out of [5.0, 9.0] range!" % scene.cooldown_timer)
		quit(1)
		return
	print("[TEST PASS] Setpiece completion lifecycle verified: cooldown (%f s) starts strictly after the final piece clears DESPAWN_Z." % scene.cooldown_timer)

	# 5. CUT 0I: Test Curve Setpiece Suppression & Twist Independence
	print("\n--- TEST 5: CUT 0I CURVE SUPPRESSION RULES ---")
	
	# A) Verify STRAIGHT + Twist combinations ALLOW structural setpieces
	for t_mode in [FortressIntegrationTest.TwistMode.OFF, FortressIntegrationTest.TwistMode.MODERATE, FortressIntegrationTest.TwistMode.STRONG]:
		scene.curve_mode = FortressIntegrationTest.CurveMode.STRAIGHT
		scene.twist_mode = t_mode
		if not scene.are_structural_setpieces_allowed():
			push_error("[TEST FAIL] STRAIGHT with twist_mode %d should ALLOW setpieces!" % t_mode)
			quit(1)
			return
	print("[TEST PASS] STRAIGHT with OFF, MODERATE, and STRONG twist all allow setpieces.")

	# B) Verify LEFT and RIGHT curve SUPPRESS setpieces regardless of twist
	for c_mode in [FortressIntegrationTest.CurveMode.LEFT, FortressIntegrationTest.CurveMode.RIGHT]:
		for t_mode in [FortressIntegrationTest.TwistMode.OFF, FortressIntegrationTest.TwistMode.MODERATE, FortressIntegrationTest.TwistMode.STRONG]:
			scene.curve_mode = c_mode
			scene.twist_mode = t_mode
			if scene.are_structural_setpieces_allowed():
				push_error("[TEST FAIL] Curve mode %d with twist %d should SUPPRESS setpieces!" % [c_mode, t_mode])
				quit(1)
				return
	print("[TEST PASS] LEFT and RIGHT curves suppress setpiece generation across all twist modes.")

	# C) Test Cooldown Expiry During Curve (Must hold without spawning)
	scene._clear_active_pieces()
	scene.setpiece_state = FortressIntegrationTest.SetpieceState.WAITING
	scene.cooldown_timer = 2.0
	scene.curve_mode = FortressIntegrationTest.CurveMode.LEFT
	
	var initial_total_spawned = scene.total_setpieces_spawned
	# Advance 5.0 seconds (cooldown expires past 0.0)
	for f in range(100):
		scene._process(0.05)
		
	if scene.setpiece_state != FortressIntegrationTest.SetpieceState.WAITING:
		push_error("[TEST FAIL] State changed from WAITING while LEFT curve was active!")
		quit(1)
		return
	if scene.active_pieces.size() != 0 or scene.total_setpieces_spawned != initial_total_spawned:
		push_error("[TEST FAIL] Setpieces spawned during LEFT curve!")
		quit(1)
		return
	if scene.cooldown_timer > 0.001:
		push_error("[TEST FAIL] Cooldown timer should be 0.0 (ready), got %f" % scene.cooldown_timer)
		quit(1)
		return
	print("[TEST PASS] Cooldown expiring during curve holds in WAITING ready state (timer=0.0) without spawning.")

	# D) Test Return From Curve to STRAIGHT (Must spawn exactly ONE setpiece immediately, no burst)
	scene.curve_mode = FortressIntegrationTest.CurveMode.STRAIGHT
	scene._process(0.016)
	if scene.setpiece_state != FortressIntegrationTest.SetpieceState.ACTIVE:
		push_error("[TEST FAIL] State did not transition to ACTIVE upon returning to STRAIGHT with expired cooldown!")
		quit(1)
		return
	if scene.total_setpieces_spawned != initial_total_spawned + 1:
		push_error("[TEST FAIL] Expected exactly 1 new setpiece spawned on return, got delta=%d" % (scene.total_setpieces_spawned - initial_total_spawned))
		quit(1)
		return
	print("[TEST PASS] Returning to STRAIGHT with expired cooldown immediately spawned exactly 1 setpiece (no burst).")

	# E) Test Active Setpiece Surviving Curve Transition
	var live_p0 = scene.active_pieces[0]
	var live_p0_z_before = live_p0.node.position.z
	# Switch to RIGHT curve mid-flight
	scene.curve_mode = FortressIntegrationTest.CurveMode.RIGHT
	scene._process(0.1)
	if not is_instance_valid(live_p0.node):
		push_error("[TEST FAIL] Active piece node deleted when entering curve!")
		quit(1)
		return
	if live_p0.node.position.z <= live_p0_z_before:
		push_error("[TEST FAIL] Active piece stopped moving when entering curve!")
		quit(1)
		return
	if scene.setpiece_state != FortressIntegrationTest.SetpieceState.ACTIVE:
		push_error("[TEST FAIL] Active setpiece state aborted when entering curve!")
		quit(1)
		return
	print("[TEST PASS] Active setpiece continues flight and encounter normally when entering a curve.")

	# 6. Damage Handling Validation
	player.current_hull = 3
	player.is_shield_active = true
	player.invulnerability_timer = 0.0
	var test_area = Area3D.new()
	test_area.add_to_group("fortress_structure")
	
	scene._on_structure_hit(test_area)
	if player.is_shield_active or player.current_hull != 3:
		push_error("[TEST FAIL] 1st hit did not consume shield properly: shield=%s, hull=%d" % [player.is_shield_active, player.current_hull])
		quit(1)
		return
		
	player.invulnerability_timer = 0.0
	scene._on_structure_hit(test_area)
	if player.current_hull != 2:
		push_error("[TEST FAIL] 2nd hit did not damage hull to 2: hull=%d" % player.current_hull)
		quit(1)
		return
	print("[TEST PASS] Collision damage contract verified (1st hit absorbs shield, 2nd hit reduces hull 3 -> 2).")

	test_area.free()

	print("\n========================================================")
	print("ALL FORTRESS CUT 0H/0I (RHYTHM & CURVE SUPPRESSION) TESTS PASSED.")
	print("========================================================")
	quit(0)
