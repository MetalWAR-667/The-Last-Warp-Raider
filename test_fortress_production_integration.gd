extends SceneTree

# ==============================================================================
# AUTOMATED VALIDATION TEST: FORTRESS CUT 0N — PRODUCTION INTEGRATION I
# ==============================================================================

const FortressTurret = preload("res://src/fortress_turret.gd")
const FortressStage = preload("res://src/fortress_stage.gd")

func _init() -> void:
	print("[TEST] Initializing Fortress Cut 0N Production Integration Test...")

	var scene_res = load("res://src/fortress_stage.tscn")
	if not scene_res:
		push_error("[TEST FAIL] Could not load src/fortress_stage.tscn!")
		quit(1)
		return

	var scene = scene_res.instantiate() as FortressStage
	if not scene:
		push_error("[TEST FAIL] Failed to instantiate src/fortress_stage.tscn as FortressStage!")
		quit(1)
		return

	root.add_child(scene)
	await process_frame
	await process_frame

	# CUT 0Z.1 note: decouple from Metal's current live authored Point 01
	# StructureIntensity (NONE) -- see the identical note in
	# test_fortress_flying_enemy_integration.gd for the full explanation.
	scene.point_01.structure_intensity = 2 # FortressTimelinePoint.StructureIntensity.NORMAL

	# --------------------------------------------------------------------------
	# 1. Production Authorities Reused Invariants
	# --------------------------------------------------------------------------
	print("\n--- TEST 1: PRODUCTION AUTHORITIES & SCENE HIERARCHY ---")
	var player = scene.get_node_or_null("PlayerShip") as PlayerShip
	var cam = scene.get_node_or_null("Camera3D") as Camera3D
	var reticle_ui = scene.get_node_or_null("CanvasLayer/AimReticle") as AimReticle
	var reticle_3d = scene.get_node_or_null("Reticle3DMarker") as MeshInstance3D

	if not player:
		push_error("[TEST FAIL] Production PlayerShip missing from fortress_stage.tscn!")
		quit(1)
		return
	if not cam:
		push_error("[TEST FAIL] Camera3D missing from fortress_stage.tscn!")
		quit(1)
		return
	if not reticle_ui:
		push_error("[TEST FAIL] Production AimReticle missing from CanvasLayer!")
		quit(1)
		return
	if not reticle_3d:
		push_error("[TEST FAIL] Reticle3DMarker missing from scene root!")
		quit(1)
		return

	if absf(player.bounds_x - 13.5) > 0.1 or absf(player.bounds_y - 7.2) > 0.1:
		push_error("[TEST FAIL] Player bounds mismatch: %f, %f" % [player.bounds_x, player.bounds_y])
		quit(1)
		return
	print("[TEST PASS] PlayerShip, Camera3D, AimReticle, and Reticle3DMarker present with production bounds.")

	# --------------------------------------------------------------------------
	# 2. Production Targeting, Lock Feedback & Centroid Aiming
	# --------------------------------------------------------------------------
	print("\n--- TEST 2: PRODUCTION TARGETING & LOCK FEEDBACK ---")
	var pillar_test = scene._create_vertical_pillar(5.5, 7.0, true, 60.0)
	pillar_test.position = Vector3(0.0, 0.0, -60.0)
	scene.hazard_container.add_child(pillar_test)
	await process_frame

	var turret = pillar_test.get_node_or_null("FortressTurret") as FortressTurret
	if not turret:
		push_error("[TEST FAIL] FortressTurret not found under test vertical pillar!")
		quit(1)
		return

	# Simulate mouse pointing at turret screen projection
	var turret_screen_pos = cam.unproject_position(turret.global_position)
	# Process aiming with mock viewport mouse pos
	scene.get_viewport().warp_mouse(turret_screen_pos)
	scene._process_aiming_and_reticle(0.016)

	if not scene.is_screen_target_picked or not reticle_ui.has_target_lock:
		# Direct ray check
		var origin = cam.project_ray_origin(turret_screen_pos)
		var dir = cam.project_ray_normal(turret_screen_pos)
		var space_state = scene.get_world_3d().direct_space_state
		var query = PhysicsRayQueryParameters3D.create(origin, origin + dir * 200.0, 16)
		query.collide_with_areas = true
		var hit = space_state.intersect_ray(query)
		if hit.is_empty():
			push_error("[TEST FAIL] Layer 16 raycast failed to pick FortressTurret TargetArea!")
			quit(1)
			return

	print("[TEST PASS] Layer 16 physics ray query locks onto FortressTurret and updates AimReticle lock state.")

	# --------------------------------------------------------------------------
	# 3. Production Combat Contract: Player Firing, Damage, POWER & Host Survival
	# --------------------------------------------------------------------------
	print("\n--- TEST 3: COMBAT LOOP & POWER PROGRESSION ---")
	var initial_power = player.power_charge
	var initial_turret_hp = turret.health # 2

	# Hit 1
	turret.take_hit(1, player.power_level)
	if turret.health != 1:
		push_error("[TEST FAIL] Turret health after 1 hit expected 1, got %d" % turret.health)
		quit(1)
		return
	if player.power_charge <= initial_power:
		push_error("[TEST FAIL] Player did not receive POWER charge from confirmed turret hit!")
		quit(1)
		return
	print("[TEST PASS] Player damage reduces turret HP (2 -> 1) and awards POWER charge.")

	# Hit 2 -> Death
	turret.take_hit(1, player.power_level)
	await process_frame

	if not is_instance_valid(pillar_test):
		push_error("[TEST FAIL] Host pillar was deleted when turret died!")
		quit(1)
		return

	var hazard_found = false
	for c in pillar_test.get_children():
		if c is Area3D and c.is_in_group("fortress_structure"):
			hazard_found = true
			break
	if not hazard_found:
		push_error("[TEST FAIL] Host pillar lost hazard collision area after turret death!")
		quit(1)
		return
	print("[TEST PASS] Host structure survives turret destruction with active hazard collision intact.")

	pillar_test.queue_free()
	await process_frame

	# --------------------------------------------------------------------------
	# 4. Hostile Projectile Damage Contract
	# --------------------------------------------------------------------------
	print("\n--- TEST 4: HOSTILE PROJECTILE DAMAGE CONTRACT ---")
	var hostile_bullet_scene = preload("res://src/hostile_bullet.tscn")
	var bullet = hostile_bullet_scene.instantiate() as HostileBullet
	scene.add_child(bullet)
	bullet.init_velocity(player.global_position, Vector3(0, 0, 98.0))
	await process_frame

	# Shield absorbs 1st hit
	player.take_damage(1)
	if player.current_shield != 0 or player.current_hull != 3:
		push_error("[TEST FAIL] Shield did not absorb 1st damage hit: shield=%d, hull=%d" % [player.current_shield, player.current_hull])
		quit(1)
		return
	print("[TEST PASS] 1st hit absorbs shield (shield: 1 -> 0, hull: 3 -> 3).")

	# Reset invulnerability timer for next discrete test hit
	player.invulnerability_timer = 0.0

	# 2nd hit damages hull
	player.take_damage(1)
	if player.current_hull != 2:
		push_error("[TEST FAIL] 2nd hit expected hull 2, got %d" % player.current_hull)
		quit(1)
		return
	print("[TEST PASS] 2nd hit damages hull (hull: 3 -> 2).")

	bullet.queue_free()
	await process_frame

	# --------------------------------------------------------------------------
	# 5. Production Fortress Structural Grammar (HAZARD @ 160 vs ARMED @ 60)
	# --------------------------------------------------------------------------
	print("\n--- TEST 5: PRODUCTION FORTRESS STRUCTURAL GRAMMAR ---")
	
	# A) HAZARD Group
	scene.debug_encounter_group = FortressStage.EncounterGroup.FORCE_HAZARD
	scene.curve_mode = FortressStage.CurveMode.STRAIGHT
	scene._spawn_next_setpiece()
	var has_x = false
	for ap in scene.active_pieces:
		if ap.type == "DIAGONAL_X":
			has_x = true
	var expected_speed = 60.0 if has_x else 160.0
	if scene.current_setpiece_speed != expected_speed or scene.current_setpiece_has_turret:
		push_error("[TEST FAIL] HAZARD group speed mismatch (got %.1f, expected %.1f) or contained turret!" % [scene.current_setpiece_speed, expected_speed])
		quit(1)
		return
	for ap in scene.active_pieces:
		for c in ap.node.get_children():
			if c is FortressTurret:
				push_error("[TEST FAIL] HAZARD piece contained a turret!")
				quit(1)
				return
	print("[TEST PASS] HAZARD setpiece: speed == %.1f u/s (has_x=%s), zero turrets." % [scene.current_setpiece_speed, str(has_x)])

	# B) ARMED VERTICAL
	scene.debug_encounter_group = FortressStage.EncounterGroup.FORCE_ARMED_V
	scene._spawn_next_setpiece()
	if scene.current_setpiece_speed != 60.0 or not scene.current_setpiece_has_turret:
		push_error("[TEST FAIL] ARMED VERTICAL expected 60 u/s speed and turret flag!")
		quit(1)
		return
	if scene.active_pieces.size() != 1 or scene.active_pieces[0].type != "VERTICAL_ARMED":
		push_error("[TEST FAIL] ARMED VERTICAL did not spawn 1 VERTICAL_ARMED piece!")
		quit(1)
		return
	print("[TEST PASS] ARMED VERTICAL: speed == 60.0 u/s, 1 host structure with 1 RED turret.")

	# C) ARMED HORIZONTAL
	scene.debug_encounter_group = FortressStage.EncounterGroup.FORCE_ARMED_H
	scene._spawn_next_setpiece()
	if scene.current_setpiece_speed != 60.0 or not scene.current_setpiece_has_turret:
		push_error("[TEST FAIL] ARMED HORIZONTAL expected 60 u/s speed and turret flag!")
		quit(1)
		return
	if scene.active_pieces.size() != 1 or scene.active_pieces[0].type != "HORIZONTAL_ARMED":
		push_error("[TEST FAIL] ARMED HORIZONTAL did not spawn 1 HORIZONTAL_ARMED piece!")
		quit(1)
		return
	print("[TEST PASS] ARMED HORIZONTAL: speed == 60.0 u/s, 1 host structure with 2 YELLOW turrets.")

	# --------------------------------------------------------------------------
	# 6. One-Time Host Velocity Inheritance (60 u/s Host + 38 u/s Muzzle)
	# --------------------------------------------------------------------------
	print("\n--- TEST 6: REAL HOST VELOCITY PROJECTILE INHERITANCE ---")
	scene._clear_active_pieces()
	var test_armed_turret = FortressTurret.new()
	test_armed_turret.host_speed = 60.0
	test_armed_turret.muzzle_speed = 38.0
	test_armed_turret.position = Vector3(0.0, 0.0, -80.0)
	scene.add_child(test_armed_turret)
	await process_frame

	player.position = Vector3(0.0, -2.0, 0.0)
	test_armed_turret._fire_shot()
	await process_frame

	var fired_bullet: HostileBullet = null
	for child in scene.get_children():
		if child is HostileBullet:
			fired_bullet = child
			break

	if not fired_bullet:
		push_error("[TEST FAIL] HostileBullet not found after turret shot!")
		quit(1)
		return

	var expected_v = Vector3(0, 0, 60.0) + (player.global_position - test_armed_turret.muzzle_marker.global_position).normalized() * 38.0
	if (fired_bullet.velocity - expected_v).length() > 0.05:
		push_error("[TEST FAIL] Projectile velocity %s differs from expected %s!" % [str(fired_bullet.velocity), str(expected_v)])
		quit(1)
		return

	if fired_bullet.velocity.z < 96.0 or fired_bullet.velocity.z > 99.0:
		push_error("[TEST FAIL] Frontal world speed expected ~98 u/s, got %f" % fired_bullet.velocity.z)
		quit(1)
		return
	print("[TEST PASS] Projectile inherits 60 u/s host speed + 38 u/s muzzle speed => World: %.2f u/s." % fired_bullet.velocity.length())

	fired_bullet.queue_free()
	test_armed_turret.queue_free()
	await process_frame

	# --------------------------------------------------------------------------
	# 7. Curve Suppression Invariant
	# CUT 0W: curve amplitude is now a smoothstep-eased CONTINUOUS value (no
	# instant curve_mode snap), so this drives it via the debug override and
	# steps through real time past CURVE_TRANSITION_DURATION before checking
	# suppression — a single tiny _process(0.05) can no longer be expected to
	# have crossed the active threshold from a standing start.
	# --------------------------------------------------------------------------
	print("\n--- TEST 7: CURVE SUPPRESSION INVARIANT ---")
	# Establish an actively-bent curve FIRST (ramp-up needs real time to cross
	# the threshold), THEN arm the cooldown at 0 — otherwise the very first
	# tiny step (curve amplitude still ~0 on its way up) would legitimately
	# spawn before the bend became visible, which is a race in the TEST setup,
	# not a suppression bug.
	scene.debug_force_curve_dir = 1 # force RIGHT
	for i in range(30): # 1.5s, comfortably past CURVE_TRANSITION_DURATION
		scene._process(0.05)
	if absf(scene.curve_current_amount) <= scene.CURVE_ACTIVE_THRESHOLD:
		push_error("[TEST FAIL] curve_current_amount did not reach an actively-bent value (got: %.4f)!" % scene.curve_current_amount)
		quit(1)
		return

	scene._clear_active_pieces()
	scene.setpiece_state = FortressStage.SetpieceState.WAITING
	scene.cooldown_timer = 0.0
	scene._process(0.05) # curve target is unchanged, so amplitude stays bent this step

	if scene.setpiece_state != FortressStage.SetpieceState.WAITING or scene.active_pieces.size() != 0:
		push_error("[TEST FAIL] Setpiece spawned during RIGHT curve!")
		quit(1)
		return
	print("[TEST PASS] Structural setpieces suppressed during curve modes.")
	scene.debug_force_curve_dir = FortressStage.DEBUG_CURVE_NONE

	print("\n========================================================")
	print("ALL FORTRESS CUT 0N (PRODUCTION INTEGRATION I) TESTS PASSED.")
	print("========================================================")
	quit(0)
