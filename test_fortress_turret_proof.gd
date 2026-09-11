extends SceneTree

# ==============================================================================
# AUTOMATED VALIDATION TEST: FORTRESS CUT 0M — ARMED SETPIECE GROUP
# ==============================================================================

const FortressTurret = preload("res://src/fortress_turret.gd")

func _init() -> void:
	print("[TEST] Initializing Fortress Cut 0M Armed Setpiece Group Validation Test...")

	var scene_res = load("res://art_tests/fortress_integration_test.tscn")
	if not scene_res:
		push_error("[TEST FAIL] Could not load fortress_integration_test.tscn")
		quit(1)
		return

	var scene = scene_res.instantiate() as FortressIntegrationTest
	if not scene:
		push_error("[TEST FAIL] Failed to instantiate fortress_integration_test.tscn")
		quit(1)
		return

	root.add_child(scene)
	await process_frame
	await process_frame

	var player = scene.get_node_or_null("PlayerShip") as PlayerShip
	if not player:
		push_error("[TEST FAIL] PlayerShip missing from scene")
		quit(1)
		return

	# --------------------------------------------------------------------------
	# 1. HAZARD GROUP Invariants (Speed = 160 u/s, 0 Turrets, 1..3 pieces)
	# --------------------------------------------------------------------------
	print("\n--- TEST 1: HAZARD GROUP INVARIANTS (160 u/s, 0 TURRETS) ---")
	scene.debug_encounter_group = FortressIntegrationTest.EncounterGroup.FORCE_HAZARD
	scene.curve_mode = FortressIntegrationTest.CurveMode.STRAIGHT
	
	for trial in range(10):
		scene._spawn_next_setpiece()
		if scene.current_setpiece_speed != 160.0:
			push_error("[TEST FAIL] HAZARD setpiece speed expected 160.0, got %f" % scene.current_setpiece_speed)
			quit(1)
			return
		if scene.current_setpiece_has_turret:
			push_error("[TEST FAIL] HAZARD setpiece flagged has_turret = true!")
			quit(1)
			return
		
		# Check all spawned pieces for 0 turrets
		for ap in scene.active_pieces:
			var turrets = []
			for c in ap.node.get_children():
				if c is FortressTurret:
					turrets.append(c)
			if not turrets.is_empty():
				push_error("[TEST FAIL] HAZARD piece %s contains a turret!" % ap.type)
				quit(1)
				return
				
	print("[TEST PASS] HAZARD setpieces verified: speed == 160.0 u/s, zero turrets across all families.")

	# --------------------------------------------------------------------------
	# 2. ARMED GROUP Invariants (Speed = 60 u/s, 1 Host Structure, No DIAGONAL_X)
	# --------------------------------------------------------------------------
	print("\n--- TEST 2: ARMED GROUP INVARIANTS (60 u/s, 1 PIECE, NO X) ---")
	
	# A) Test ARMED VERTICAL
	scene.debug_encounter_group = FortressIntegrationTest.EncounterGroup.FORCE_ARMED_V
	scene._spawn_next_setpiece()
	if scene.current_setpiece_speed != 60.0:
		push_error("[TEST FAIL] ARMED VERTICAL speed expected 60.0, got %f" % scene.current_setpiece_speed)
		quit(1)
		return
	if scene.active_pieces.size() != 1 or scene.active_pieces[0].type != "VERTICAL_ARMED":
		push_error("[TEST FAIL] ARMED VERTICAL did not spawn exactly 1 VERTICAL_ARMED piece!")
		quit(1)
		return
	
	var v_piece = scene.active_pieces[0].node
	var v_turrets = []
	for c in v_piece.get_children():
		if c is FortressTurret:
			v_turrets.append(c)
	if v_turrets.size() != 1:
		push_error("[TEST FAIL] ARMED VERTICAL expected exactly 1 turret, found %d" % v_turrets.size())
		quit(1)
		return
	var v_turret = v_turrets[0] as FortressTurret
	if v_turret.palette_theme != FortressTurret.PaletteTheme.RED or v_turret.health != 2:
		push_error("[TEST FAIL] ARMED VERTICAL turret expected RED theme and 2 HP!")
		quit(1)
		return
	print("[TEST PASS] ARMED VERTICAL: speed == 60.0 u/s, count == 1, exactly 1 RED turret (HP=2).")

	# B) Test ARMED HORIZONTAL
	scene.debug_encounter_group = FortressIntegrationTest.EncounterGroup.FORCE_ARMED_H
	scene._spawn_next_setpiece()
	if scene.current_setpiece_speed != 60.0:
		push_error("[TEST FAIL] ARMED HORIZONTAL speed expected 60.0, got %f" % scene.current_setpiece_speed)
		quit(1)
		return
	if scene.active_pieces.size() != 1 or scene.active_pieces[0].type != "HORIZONTAL_ARMED":
		push_error("[TEST FAIL] ARMED HORIZONTAL did not spawn exactly 1 HORIZONTAL_ARMED piece!")
		quit(1)
		return

	var h_piece = scene.active_pieces[0].node
	var h_turrets = []
	for c in h_piece.get_children():
		if c is FortressTurret:
			h_turrets.append(c)
	if h_turrets.size() != 2:
		push_error("[TEST FAIL] ARMED HORIZONTAL expected exactly 2 turrets, found %d" % h_turrets.size())
		quit(1)
		return
	for ht in h_turrets:
		if ht.palette_theme != FortressTurret.PaletteTheme.YELLOW or ht.health != 2:
			push_error("[TEST FAIL] ARMED HORIZONTAL turret expected YELLOW theme and 2 HP!")
			quit(1)
			return
	print("[TEST PASS] ARMED HORIZONTAL: speed == 60.0 u/s, count == 1, exactly 2 YELLOW turrets (HP=2).")

	# C) Verify ARMED group never spawns DIAGONAL_X
	for trial in range(20):
		scene.debug_encounter_group = FortressIntegrationTest.EncounterGroup.DYNAMIC
		scene._spawn_next_setpiece()
		if scene.current_active_group == FortressIntegrationTest.ActiveGroup.ARMED:
			for ap in scene.active_pieces:
				if ap.type == "DIAGONAL_X" or ap.type == "X":
					push_error("[TEST FAIL] DIAGONAL_X spawned in ARMED group!")
					quit(1)
					return
	print("[TEST PASS] DIAGONAL_X never appears in ARMED group (closed rule verified).")

	# --------------------------------------------------------------------------
	# 3. No Mixed-Speed Setpieces & Single Encounter Speed Invariant
	# --------------------------------------------------------------------------
	print("\n--- TEST 3: NO MIXED-SPEED SETPIECES ---")
	# Advance active setpieces and check that all pieces in a setpiece move at the identical velocity
	scene.debug_encounter_group = FortressIntegrationTest.EncounterGroup.FORCE_HAZARD
	scene._spawn_next_setpiece()
	var dt = 0.1
	var z_initial = []
	for ap in scene.active_pieces:
		z_initial.append(ap.node.position.z)
	scene._process(dt)
	for i in range(scene.active_pieces.size()):
		var expected_z = z_initial[i] + 160.0 * dt
		if absf(scene.active_pieces[i].node.position.z - expected_z) > 0.01:
			push_error("[TEST FAIL] Hazard piece speed mismatch at 160 u/s!")
			quit(1)
			return
	print("[TEST PASS] All pieces in active setpiece move at exact identical speed (no multi-speed mixing).")

	# --------------------------------------------------------------------------
	# 4. Projectile Inheritance with Host Velocity (60 u/s) & Reacquisition
	# --------------------------------------------------------------------------
	print("\n--- TEST 4: CUT 0M PROJECTILE INHERITANCE (60 u/s HOST + 38 u/s MUZZLE) ---")
	scene._clear_active_pieces()
	
	var armed_turret = FortressTurret.new()
	armed_turret.host_speed = 60.0
	armed_turret.muzzle_speed = 38.0
	armed_turret.position = Vector3(4.0, 0.0, -100.0)
	scene.add_child(armed_turret)
	await process_frame

	# Shot 1: Aiming at Player at (0, -2, 0)
	player.position = Vector3(0.0, -2.0, 0.0)
	var spawn1 = armed_turret.muzzle_marker.global_position
	var aim1 = (player.global_position - spawn1).normalized()
	var expected_vel1 = Vector3(0.0, 0.0, 60.0) + (aim1 * 38.0)

	armed_turret._fire_shot()
	await process_frame

	var bullet1: HostileBullet = null
	for child in scene.get_children():
		if child is HostileBullet:
			bullet1 = child
			break

	if not bullet1:
		push_error("[TEST FAIL] Bullet 1 not spawned in scene!")
		quit(1)
		return

	if (bullet1.velocity - expected_vel1).length() > 0.05:
		push_error("[TEST FAIL] Shot 1 velocity %s differs from expected %s!" % [str(bullet1.velocity), str(expected_vel1)])
		quit(1)
		return
	
	# Frontal world speed approx 60 + 38 = 98 u/s
	if bullet1.velocity.z < 96.0 or bullet1.velocity.z > 99.0:
		push_error("[TEST FAIL] Shot 1 world Z speed expected ~98 u/s, got %f" % bullet1.velocity.z)
		quit(1)
		return
	print("[TEST PASS] Shot 1 velocity: %s (World speed: %.2f u/s, expected ~98 u/s)." % [str(bullet1.velocity), bullet1.velocity.length()])

	# Shot 2: Move player laterally to (8.0, 3.0, 0.0) and verify aim is recalculated
	player.position = Vector3(8.0, 3.0, 0.0)
	var spawn2 = armed_turret.muzzle_marker.global_position
	var aim2 = (player.global_position - spawn2).normalized()
	var expected_vel2 = Vector3(0.0, 0.0, 60.0) + (aim2 * 38.0)

	armed_turret._fire_shot()
	await process_frame

	var bullets = []
	for child in scene.get_children():
		if child is HostileBullet:
			bullets.append(child)

	if bullets.size() < 2:
		push_error("[TEST FAIL] Shot 2 was not spawned!")
		quit(1)
		return

	var bullet2 = bullets[1] as HostileBullet
	if (bullet2.velocity - expected_vel2).length() > 0.05:
		push_error("[TEST FAIL] Shot 2 did not reacquire player's new position! Got: %s, Expected: %s" % [str(bullet2.velocity), str(expected_vel2)])
		quit(1)
		return
	
	# Verify lateral velocity X is now positive (aiming right towards +8.0)
	if bullet2.velocity.x <= 0.0:
		push_error("[TEST FAIL] Shot 2 lateral aim direction failed to track lateral player motion!")
		quit(1)
		return
	print("[TEST PASS] Shot 2 recalculated aim direction toward new player position (velocity: %s)." % str(bullet2.velocity))

	# Clean up
	for b in bullets:
		b.queue_free()
	armed_turret.queue_free()
	await process_frame

	# --------------------------------------------------------------------------
	# 5. Curve Suppression Invariant
	# --------------------------------------------------------------------------
	print("\n--- TEST 5: CURVE SUPPRESSION INVARIANT ---")
	scene.curve_mode = FortressIntegrationTest.CurveMode.LEFT
	scene._clear_active_pieces()
	scene.setpiece_state = FortressIntegrationTest.SetpieceState.WAITING
	scene.cooldown_timer = 0.0
	
	scene._process(0.05)
	if scene.setpiece_state != FortressIntegrationTest.SetpieceState.WAITING or scene.active_pieces.size() != 0:
		push_error("[TEST FAIL] Setpiece spawned during LEFT curve!")
		quit(1)
		return
	print("[TEST PASS] Structural/turret setpieces properly suppressed during curve modes.")

	print("\n========================================================")
	print("ALL FORTRESS CUT 0M (ARMED SETPIECE GROUP) TESTS PASSED.")
	print("========================================================")
	quit(0)
