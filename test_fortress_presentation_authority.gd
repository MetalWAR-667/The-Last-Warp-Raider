extends SceneTree

# ==============================================================================
# AUTOMATED VALIDATION TEST: FORTRESS CUT 0Z — PRESENTATION AUTHORITY CLEANUP
# ==============================================================================
# Proves the new final authority contract:
#   DEBUG OVERRIDE > TIMELINE PRESENTATION > LEGACY FALLBACK
# for speed/curve/twist/papilla, and that gameplay safety (structure
# readiness) only ever GATES spawning -- it may no longer rewrite presentation
# values. See fortress_stage.gd's _process_curve_choreography /
# _process_twist_choreography / _process_travel_speed for the resolution
# chain this suite exercises.

const FortressStage = preload("res://src/fortress_stage.gd")
const FortressTimelinePoint = preload("res://src/fortress_timeline_point.gd")
const SHADER_PATH = "res://src/fortress_hull.gdshader"

func _fail(msg: String) -> void:
	push_error("[TEST FAIL] %s" % msg)
	quit(1)

func _load_scene() -> FortressStage:
	var scene_res = load("res://src/fortress_stage.tscn")
	var scene = scene_res.instantiate() as FortressStage
	root.add_child(scene)
	return scene

# Authors a simple two-point timeline (point_01/point_02) with fully
# controlled values and rebuilds it, so tests are decoupled from Metal's own
# live Inspector authoring. Also pushes point_03..point_20's own time_sec well
# past t2 (holding their other fields alone) so the full 20-point (CUT 0Z.1)
# order stays valid regardless of whatever Metal's own timestamps currently
# are -- this suite only cares about the point_01->point_02 segment. Restores
# nothing -- callers own their own save/restore if they need further tests.
func _author_two_points(scene: FortressStage, t1: float, spd1: float, curve1: float, twist1: float, intensity1: int, papilla1: bool,
		t2: float, spd2: float, curve2: float, twist2: float, intensity2: int, papilla2: bool) -> void:
	scene.point_01.time_sec = t1
	scene.point_01.travel_speed = spd1
	scene.point_01.curve_amount = curve1
	scene.point_01.twist_amount = twist1
	scene.point_01.structure_intensity = intensity1
	scene.point_01.papilla = papilla1
	scene.point_02.time_sec = t2
	scene.point_02.travel_speed = spd2
	scene.point_02.curve_amount = curve2
	scene.point_02.twist_amount = twist2
	scene.point_02.structure_intensity = intensity2
	scene.point_02.papilla = papilla2
	var later_points = [scene.point_03, scene.point_04, scene.point_05, scene.point_06,
		scene.point_07, scene.point_08, scene.point_09, scene.point_10,
		scene.point_11, scene.point_12, scene.point_13, scene.point_14, scene.point_15,
		scene.point_16, scene.point_17, scene.point_18, scene.point_19, scene.point_20]
	for i in range(later_points.size()):
		later_points[i].time_sec = t2 + 100.0 * float(i + 1)
	scene._build_timeline()

# Populates the "next structure" plan fields _spawn_structural_encounter()
# actually reads (mirrors the pattern used by other Fortress test files' own
# _bend_curve_then_arm helpers) so structure_state=WAITING /
# structure_cooldown_timer=0.0 setups don't crash on an empty piece plan.
func _arm_planned_pieces(scene: FortressStage, is_armed: bool, has_x: bool, pieces: Array) -> void:
	scene.planned_is_armed = is_armed
	scene.planned_has_diagonal_x = has_x
	scene.planned_pieces_data.clear()
	for p in pieces:
		scene.planned_pieces_data.append(p)
	scene.planned_summary_str = "TEST_ENCOUNTER"

func _init() -> void:
	print("[TEST] Initializing Fortress Cut 0Z Presentation Authority Test...")

	var scene = _load_scene()
	await process_frame
	await process_frame

	# --------------------------------------------------------------------------
	# 1. Timeline speed survives legacy writers (ARMED encounter ready/prepping
	#    must not touch it while timeline is valid).
	# --------------------------------------------------------------------------
	print("\n--- TEST 1: TIMELINE SPEED SURVIVES LEGACY WRITERS (ARMED READY) ---")
	_author_two_points(scene, 0.0, 480.0, 0.0, 0.0, FortressTimelinePoint.StructureIntensity.NORMAL, false,
		1000.0, 480.0, 0.0, 0.0, FortressTimelinePoint.StructureIntensity.NORMAL, false)
	scene.music_player.seek(5.0)
	scene.structure_state = FortressStage.TrackState.WAITING
	scene.structure_cooldown_timer = 0.0 # "ready" -- would have forced ARMED/UNARMED speed under the old contract
	_arm_planned_pieces(scene, true, false, [{"type": "VERTICAL_ARMED", "index": 0, "offset_x": 5.5}])
	for i in range(90): # 1.5s -- long enough for the speed ease to fully catch up
		scene._process(1.0 / 60.0)
	if absf(scene.current_travel_speed - 480.0) > 2.0:
		_fail("Timeline speed (480) did not survive an ARMED-ready structure; current_travel_speed=%.2f, source=%s!" % [scene.current_travel_speed, scene._speed_active_source])
		return
	if scene._speed_active_source != "TIMELINE":
		_fail("Expected speed source TIMELINE while an ARMED encounter was ready, got %s!" % scene._speed_active_source)
		return
	print("[TEST PASS] Timeline speed (480) survives an ARMED-ready structure (source=TIMELINE).")

	# --------------------------------------------------------------------------
	# 2-3. Timeline curve/twist survive structural preparation (a "ready"
	#    structure must NOT force curve/twist toward 0 anymore).
	# --------------------------------------------------------------------------
	print("\n--- TEST 2-3: TIMELINE CURVE/TWIST SURVIVE STRUCTURAL PREPARATION ---")
	_author_two_points(scene, 0.0, 480.0, 0.83, 0.51, FortressTimelinePoint.StructureIntensity.NORMAL, false,
		1000.0, 480.0, 0.83, 0.51, FortressTimelinePoint.StructureIntensity.NORMAL, false)
	scene._evaluate_timeline(5.0)
	scene.structure_state = FortressStage.TrackState.WAITING
	scene.structure_cooldown_timer = 0.0 # "ready" -- old code would force curve/twist to 0 here
	for i in range(120): # 2s of choreography stepping, decoupled from real music-clock timing
		scene._evaluate_timeline(5.0)
		scene._process_curve_choreography(1.0 / 60.0)
		scene._process_twist_choreography(1.0 / 60.0)
	if absf(scene.curve_current_amount - 0.83) > 0.02:
		_fail("Timeline curve (0.83) did not survive structural preparation; curve_current_amount=%.4f!" % scene.curve_current_amount)
		return
	if absf(scene.twist_current_amount - 0.51) > 0.02:
		_fail("Timeline twist (0.51) did not survive structural preparation; twist_current_amount=%.4f!" % scene.twist_current_amount)
		return
	print("[TEST PASS] Timeline curve (0.83) and twist (0.51) both survive a structure being ready-to-spawn.")

	# --------------------------------------------------------------------------
	# 4. Timeline PAPILLA drives the existing strong-twist F3 distortion
	#    effect (TWIST_STRONG_PRESET), overriding the segment's own numeric
	#    twist_amount -- not a separate lookalike effect.
	# --------------------------------------------------------------------------
	print("\n--- TEST 4: TIMELINE PAPILLA DRIVES THE EXISTING STRONG-TWIST EFFECT ---")
	_author_two_points(scene, 0.0, 480.0, 0.0, 0.1, FortressTimelinePoint.StructureIntensity.NORMAL, true,
		1000.0, 480.0, 0.0, 0.1, FortressTimelinePoint.StructureIntensity.NORMAL, true)
	for i in range(120):
		scene._evaluate_timeline(5.0)
		scene._process_twist_choreography(1.0 / 60.0)
	if not scene.resolved_papilla:
		_fail("resolved_papilla should be true when the current segment authors papilla=true!")
		return
	if scene.papilla_source != "TIMELINE":
		_fail("Expected papilla_source TIMELINE, got %s!" % scene.papilla_source)
		return
	if absf(scene.twist_current_amount - FortressStage.TWIST_STRONG_PRESET) > 0.02:
		_fail("PAPILLA ON should drive twist to TWIST_STRONG_PRESET (%.2f) regardless of the segment's own twist_amount (0.1); got %.4f!" % [FortressStage.TWIST_STRONG_PRESET, scene.twist_current_amount])
		return
	print("[TEST PASS] PAPILLA ON overrides the segment's own twist_amount and drives twist to the existing TWIST_STRONG_PRESET effect (%.2f)." % FortressStage.TWIST_STRONG_PRESET)

	# --------------------------------------------------------------------------
	# 5. Structure intensity affects spawn permission/pressure only -- NONE
	#    suppresses spawning outright; LOW/NORMAL/HIGH only scale the
	#    cooldown roll, never presentation.
	# --------------------------------------------------------------------------
	print("\n--- TEST 5: STRUCTURE INTENSITY IS SPAWN POLICY ONLY ---")
	_author_two_points(scene, 0.0, 480.0, 0.0, 0.0, FortressTimelinePoint.StructureIntensity.NONE, false,
		1000.0, 480.0, 0.0, 0.0, FortressTimelinePoint.StructureIntensity.NONE, false)
	scene._evaluate_timeline(5.0)
	if scene.are_structural_setpieces_allowed():
		_fail("StructureIntensity.NONE should suppress structural spawning outright!")
		return
	var speed_before_intensity_check = scene.timeline_target_speed
	var curve_before_intensity_check = scene.timeline_target_curve
	if not is_equal_approx(speed_before_intensity_check, 480.0) or not is_equal_approx(curve_before_intensity_check, 0.0):
		_fail("Sanity check failed: presentation values changed unexpectedly while setting up the NONE-intensity check!")
		return
	print("[TEST PASS] StructureIntensity.NONE suppresses spawning without touching speed/curve presentation.")

	# --------------------------------------------------------------------------
	# 6. Curve/twist do not get zeroed to permit structures: with a
	#    nonzero authored curve/twist and a structure sitting "ready", the
	#    structure must stay blocked (WAITING) rather than curve/twist being
	#    forced to 0 to let it through.
	# --------------------------------------------------------------------------
	print("\n--- TEST 6: CURVE/TWIST ARE NOT ZEROED TO PERMIT A STRUCTURE ---")
	_author_two_points(scene, 0.0, 480.0, 0.83, 0.51, FortressTimelinePoint.StructureIntensity.NORMAL, false,
		1000.0, 480.0, 0.83, 0.51, FortressTimelinePoint.StructureIntensity.NORMAL, false)
	for i in range(120):
		scene._evaluate_timeline(5.0)
		scene._process_curve_choreography(1.0 / 60.0)
		scene._process_twist_choreography(1.0 / 60.0)
	if scene.are_structural_setpieces_allowed():
		_fail("A structure should NOT be allowed to spawn while authored curve/twist are well above threshold!")
		return
	if absf(scene.curve_current_amount - 0.83) > 0.02 or absf(scene.twist_current_amount - 0.51) > 0.02:
		_fail("curve/twist appear to have been flattened toward 0 (curve=%.4f, twist=%.4f) instead of just blocking the spawn!" % [scene.curve_current_amount, scene.twist_current_amount])
		return
	print("[TEST PASS] Structure spawn correctly blocked while curve/twist stay at their full authored values (no flattening).")

	# --------------------------------------------------------------------------
	# 7. An incompatible new structure waits instead of forcing presentation
	#    straight: cooldown reaching 0 while curve is high must NOT spawn;
	#    once the timeline naturally returns curve near 0, it spawns.
	# --------------------------------------------------------------------------
	print("\n--- TEST 7: INCOMPATIBLE STRUCTURE WAITS FOR A COMPATIBLE SEGMENT ---")
	scene._clear_active_pieces()
	scene._clear_targets()
	_author_two_points(scene, 0.0, 480.0, 0.83, 0.0, FortressTimelinePoint.StructureIntensity.NORMAL, false,
		20.0, 480.0, 0.0, 0.0, FortressTimelinePoint.StructureIntensity.NORMAL, false)
	scene.music_player.seek(1.0) # inside the high-curve segment
	scene.structure_state = FortressStage.TrackState.WAITING
	scene.structure_cooldown_timer = 0.0
	_arm_planned_pieces(scene, false, false, [{"type": "HORIZONTAL", "index": 0, "chosen_y": 0.0}])
	for i in range(30): # 0.5s -- plenty of frames for a wrongly-permissive system to have spawned by now
		scene._process(1.0 / 60.0)
	if scene.structure_state == FortressStage.TrackState.ACTIVE:
		_fail("Structure spawned during an incompatible (curve=0.83) authored segment!")
		return
	print("[TEST PASS] Structure correctly held WAITING while the authored segment is incompatible (curve=0.83).")
	scene.music_player.seek(25.0) # past point_02 -- timeline naturally returns curve to 0.0 here
	var spawned_after_compatible = false
	for i in range(180): # 3s -- covers the curve transition duration plus spawn logic
		scene._process(1.0 / 60.0)
		if scene.structure_state == FortressStage.TrackState.ACTIVE:
			spawned_after_compatible = true
			break
	if not spawned_after_compatible:
		_fail("Structure never spawned once the timeline naturally returned to a compatible (curve=0.0) segment!")
		return
	print("[TEST PASS] Structure spawns as soon as the timeline naturally authors a compatible (curve~0) segment -- no presentation flattening needed.")
	scene._clear_active_pieces()
	scene._clear_targets()

	# --------------------------------------------------------------------------
	# 8. An already-ACTIVE structure can finish safely even if the timeline's
	#    curve later authors a high value mid-flight (no abrupt despawn, no
	#    presentation forced back to 0 for its sake).
	# --------------------------------------------------------------------------
	print("\n--- TEST 8: ACTIVE STRUCTURE FINISHES SAFELY DESPITE A LATER CURVE SPIKE ---")
	_author_two_points(scene, 0.0, 480.0, 0.0, 0.0, FortressTimelinePoint.StructureIntensity.NORMAL, false,
		1000.0, 480.0, 0.0, 0.0, FortressTimelinePoint.StructureIntensity.NORMAL, false)
	scene.music_player.seek(1.0)
	scene.structure_state = FortressStage.TrackState.WAITING
	scene.structure_cooldown_timer = 0.0
	_arm_planned_pieces(scene, false, false, [{"type": "HORIZONTAL", "index": 0, "chosen_y": 0.0}])
	var got_active = false
	for i in range(120):
		scene._process(1.0 / 60.0)
		if scene.structure_state == FortressStage.TrackState.ACTIVE:
			got_active = true
			break
	if not got_active:
		_fail("Setup invalid: structure never went ACTIVE under a compatible (curve=0) segment!")
		return
	var pieces_at_active = scene.active_pieces.size()
	# Now author a high curve for the rest of the timeline while the structure is mid-flight.
	scene.point_02.time_sec = 2.0
	scene.point_02.curve_amount = 0.83
	scene._build_timeline()
	for i in range(300): # up to 5s -- generous ceiling for the piece(s) to clear DESPAWN_Z
		scene._process(1.0 / 60.0)
		if scene.structure_state == FortressStage.TrackState.WAITING:
			break
	if scene.structure_state != FortressStage.TrackState.WAITING:
		_fail("Active structure appears to have been abruptly interrupted rather than finishing normally!")
		return
	if pieces_at_active <= 0:
		_fail("Sanity check failed: no active pieces were ever recorded for the structure under test!")
		return
	print("[TEST PASS] An already-ACTIVE structure (%d piece(s)) finished normally despite the timeline later authoring a high curve mid-flight." % pieces_at_active)
	scene._clear_active_pieces()
	scene._clear_targets()

	# --------------------------------------------------------------------------
	# 9-11. X / ARMED / UNARMED HAZARD cannot override timeline speed while
	#    timeline is valid.
	# --------------------------------------------------------------------------
	print("\n--- TEST 9-11: X / ARMED / UNARMED CANNOT OVERRIDE TIMELINE SPEED ---")
	_author_two_points(scene, 0.0, 333.0, 0.0, 0.0, FortressTimelinePoint.StructureIntensity.NORMAL, false,
		1000.0, 333.0, 0.0, 0.0, FortressTimelinePoint.StructureIntensity.NORMAL, false)
	scene.music_player.seek(5.0)

	scene.structure_state = FortressStage.TrackState.ACTIVE
	scene.current_setpiece_is_x = true
	for i in range(90):
		scene._process(1.0 / 60.0)
	if absf(scene.current_travel_speed - 333.0) > 2.0 or scene._speed_active_source != "TIMELINE":
		_fail("X encounter overrode timeline speed! current=%.2f source=%s" % [scene.current_travel_speed, scene._speed_active_source])
		return
	print("[TEST PASS] X cannot override timeline speed (current=%.2f, source=TIMELINE)." % scene.current_travel_speed)
	scene.current_setpiece_is_x = false

	scene.current_setpiece_has_turret = true
	for i in range(90):
		scene._process(1.0 / 60.0)
	if absf(scene.current_travel_speed - 333.0) > 2.0 or scene._speed_active_source != "TIMELINE":
		_fail("ARMED encounter overrode timeline speed! current=%.2f source=%s" % [scene.current_travel_speed, scene._speed_active_source])
		return
	print("[TEST PASS] ARMED cannot override timeline speed (current=%.2f, source=TIMELINE)." % scene.current_travel_speed)

	scene.current_setpiece_has_turret = false
	for i in range(90):
		scene._process(1.0 / 60.0)
	if absf(scene.current_travel_speed - 333.0) > 2.0 or scene._speed_active_source != "TIMELINE":
		_fail("UNARMED HAZARD overrode timeline speed! current=%.2f source=%s" % [scene.current_travel_speed, scene._speed_active_source])
		return
	print("[TEST PASS] UNARMED HAZARD cannot override timeline speed (current=%.2f, source=TIMELINE)." % scene.current_travel_speed)
	scene.structure_state = FortressStage.TrackState.WAITING
	scene.structure_cooldown_timer = 999.0

	# --------------------------------------------------------------------------
	# 12. Legacy choreography remains fallback when timeline invalid.
	# --------------------------------------------------------------------------
	print("\n--- TEST 12: LEGACY CHOREOGRAPHY REMAINS FALLBACK WHEN TIMELINE INVALID ---")
	scene.point_02.time_sec = -999.0
	scene._build_timeline()
	if scene.timeline_valid_order:
		_fail("Could not invalidate the timeline for the legacy-fallback check!")
		return
	scene.structure_state = FortressStage.TrackState.WAITING
	scene.structure_cooldown_timer = 0.0 # "ready" -- should force curve toward 0 again now (legacy CUT 0X behavior)
	_arm_planned_pieces(scene, true, false, [{"type": "VERTICAL_ARMED", "index": 0, "offset_x": 5.5}])
	scene.debug_force_curve_dir = 1
	for i in range(60):
		scene._process(1.0 / 60.0)
	scene.debug_force_curve_dir = FortressStage.DEBUG_CURVE_NONE
	for i in range(120):
		scene._process(1.0 / 60.0)
	if scene._curve_active_source != "STRUCTURAL_LEGACY":
		_fail("Expected legacy STRUCTURAL_LEGACY curve forcing while timeline is invalid and a structure is ready, got source=%s!" % scene._curve_active_source)
		return
	if absf(scene.curve_current_amount) > 0.05:
		_fail("Legacy structural forcing should bring curve back near 0 while timeline is invalid, got %.4f!" % scene.curve_current_amount)
		return
	if absf(scene.current_travel_speed - scene.armed_speed) > 5.0 or scene._speed_active_source != "ARMED_VH":
		_fail("Legacy ARMED speed personality should apply while timeline is invalid, got current=%.2f source=%s!" % [scene.current_travel_speed, scene._speed_active_source])
		return
	print("[TEST PASS] Legacy structural curve-forcing and ARMED speed personality both correctly resume once the timeline is invalid.")
	scene._clear_active_pieces()
	scene._clear_targets()
	scene.structure_cooldown_timer = 999.0

	# --------------------------------------------------------------------------
	# 13-14. Debug override beats timeline; releasing debug returns cleanly.
	# --------------------------------------------------------------------------
	print("\n--- TEST 13-14: DEBUG BEATS TIMELINE, THEN RELEASES CLEANLY ---")
	_author_two_points(scene, 0.0, 480.0, 0.83, 0.51, FortressTimelinePoint.StructureIntensity.NORMAL, false,
		1000.0, 480.0, 0.83, 0.51, FortressTimelinePoint.StructureIntensity.NORMAL, false)
	scene.music_player.seek(5.0)
	scene.debug_force_travel_speed = 200.0
	scene.debug_force_curve_dir = 0
	scene.debug_force_twist_amount = 0.0
	for i in range(90):
		scene._process(1.0 / 60.0)
	if absf(scene.current_travel_speed - 200.0) > 2.0 or absf(scene.curve_current_amount) > 0.02 or absf(scene.twist_current_amount) > 0.02:
		_fail("DEBUG override did not win over TIMELINE presentation (speed=%.2f curve=%.4f twist=%.4f)!" % [scene.current_travel_speed, scene.curve_current_amount, scene.twist_current_amount])
		return
	print("[TEST PASS] DEBUG override (speed=200, curve=0, twist=0) beats TIMELINE presentation (0.83 curve / 0.51 twist / 480 speed authored).")

	scene.debug_force_travel_speed = -1.0
	scene.debug_force_curve_dir = FortressStage.DEBUG_CURVE_NONE
	scene.debug_force_twist_amount = FortressStage.DEBUG_TWIST_NONE
	var max_speed_step = 0.0
	var max_curve_step = 0.0
	var max_twist_step = 0.0
	var prev_speed = scene.current_travel_speed
	var prev_curve = scene.curve_current_amount
	var prev_twist = scene.twist_current_amount
	for i in range(180): # 3s -- generous window for the catch-up ease to complete
		scene._process(1.0 / 60.0)
		max_speed_step = maxf(max_speed_step, absf(scene.current_travel_speed - prev_speed))
		max_curve_step = maxf(max_curve_step, absf(scene.curve_current_amount - prev_curve))
		max_twist_step = maxf(max_twist_step, absf(scene.twist_current_amount - prev_twist))
		prev_speed = scene.current_travel_speed
		prev_curve = scene.curve_current_amount
		prev_twist = scene.twist_current_amount
	if absf(scene.current_travel_speed - 480.0) > 2.0 or absf(scene.curve_current_amount - 0.83) > 0.02 or absf(scene.twist_current_amount - 0.51) > 0.02:
		_fail("Releasing DEBUG did not return cleanly to TIMELINE values (speed=%.2f curve=%.4f twist=%.4f)!" % [scene.current_travel_speed, scene.curve_current_amount, scene.twist_current_amount])
		return
	# A true single-frame SNAP would move most of the whole gap in one step;
	# these ceilings are generous (well under the full jump) just to catch a
	# reintroduction of the CUT 0Y.1-era snap bug, not to demand perfect smoothness.
	if max_speed_step > 100.0 or max_curve_step > 0.3 or max_twist_step > 0.3:
		_fail("Releasing DEBUG produced a snap instead of a smooth ease (max steps: speed=%.2f curve=%.4f twist=%.4f)!" % [max_speed_step, max_curve_step, max_twist_step])
		return
	print("[TEST PASS] Releasing DEBUG returns cleanly and smoothly to TIMELINE values (no jump/stuck value).")

	# --------------------------------------------------------------------------
	# 15. Timeline continuous values do not restart easing every frame (the
	#    CUT 0Y.1/0Y.2 freeze regression).
	# --------------------------------------------------------------------------
	print("\n--- TEST 15: TIMELINE CONTINUOUS VALUES DO NOT RESTART EASING EVERY FRAME ---")
	_author_two_points(scene, 0.0, 120.0, 0.0, 0.0, FortressTimelinePoint.StructureIntensity.NORMAL, false,
		10.0, 620.0, 1.0, 2.0, FortressTimelinePoint.StructureIntensity.NORMAL, false)
	scene.structure_state = FortressStage.TrackState.WAITING
	scene.structure_cooldown_timer = 999.0
	for i in range(600): # march music_pos from 0 -> 10s in-process (real elapsed time drives music_player)
		scene._process(1.0 / 60.0)
	scene.music_player.seek(9.9)
	for i in range(30):
		scene._process(1.0 / 60.0)
	if absf(scene.curve_current_amount - scene.timeline_target_curve) > 0.05 or absf(scene.twist_current_amount - scene.timeline_target_twist) > 0.05:
		_fail("curve/twist appear frozen relative to their continuously-moving timeline targets (curve: %.4f vs %.4f, twist: %.4f vs %.4f)!" % [scene.curve_current_amount, scene.timeline_target_curve, scene.twist_current_amount, scene.timeline_target_twist])
		return
	print("[TEST PASS] curve/twist continue tracking their continuously-moving timeline targets late into a long segment (no freeze).")

	# --------------------------------------------------------------------------
	# 16. Physical structure speeds unchanged.
	# --------------------------------------------------------------------------
	print("\n--- TEST 16: PHYSICAL STRUCTURE SPEEDS UNCHANGED ---")
	scene._clear_active_pieces()
	scene._clear_targets()
	_author_two_points(scene, 0.0, 480.0, 0.0, 0.0, FortressTimelinePoint.StructureIntensity.NORMAL, false,
		1000.0, 480.0, 0.0, 0.0, FortressTimelinePoint.StructureIntensity.NORMAL, false)
	scene.music_player.seek(1.0)
	scene.structure_state = FortressStage.TrackState.WAITING
	scene.structure_cooldown_timer = 0.0
	_arm_planned_pieces(scene, false, false, [{"type": "HORIZONTAL", "index": 0, "chosen_y": 0.0}])
	var spawned16 = false
	for i in range(120):
		scene._process(1.0 / 60.0)
		if scene.structure_state == FortressStage.TrackState.ACTIVE:
			spawned16 = true
			break
	if not spawned16:
		_fail("Setup invalid: HAZARD structure never spawned for the physical-speed check!")
		return
	if not is_equal_approx(scene.current_setpiece_speed, FortressStage.HAZARD_SETPIECE_SPEED):
		_fail("Physical HAZARD speed changed! Expected %.1f, got %.1f." % [FortressStage.HAZARD_SETPIECE_SPEED, scene.current_setpiece_speed])
		return
	print("[TEST PASS] Physical HAZARD structure speed remains unchanged at %.1f u/s." % FortressStage.HAZARD_SETPIECE_SPEED)
	scene._clear_active_pieces()
	scene._clear_targets()

	# --------------------------------------------------------------------------
	# 17. Engine.time_scale unchanged.
	# --------------------------------------------------------------------------
	print("\n--- TEST 17: NO GLOBAL TIME_SCALE MODIFICATION ---")
	if not is_equal_approx(Engine.time_scale, 1.0):
		_fail("Engine.time_scale was modified! Expected 1.0, got %.4f." % Engine.time_scale)
		return
	print("[TEST PASS] Engine.time_scale remains 1.0.")

	# --------------------------------------------------------------------------
	# 18. Shader travel authority unchanged.
	# --------------------------------------------------------------------------
	print("\n--- TEST 18: SHADER TRAVEL AUTHORITY UNCHANGED ---")
	var shader_file = FileAccess.open(SHADER_PATH, FileAccess.READ)
	if not shader_file:
		_fail("Could not open shader source at %s!" % SHADER_PATH)
		return
	var shader_text = shader_file.get_as_text()
	shader_file.close()
	if not shader_text.contains("float t = 0.0;"):
		_fail("Shader no longer seeds its march accumulator `t` at 0.0!")
		return
	if not shader_text.contains("float d = map(p);"):
		_fail("Shader no longer samples the tunnel distance field via `map(p)`!")
		return
	if not shader_text.contains("z_pat = local_z - travel_z_offset"):
		_fail("Shader no longer derives scrolling pattern space from local tunnel distance minus travel_z_offset!")
		return
	if not shader_text.contains("tunnel_local_space(p, local_cross, local_z)"):
		_fail("Shader no longer derives geometry and material coordinates from the shared curved local frame!")
		return
	var offset_a = scene.travel_z_offset
	scene.debug_force_travel_speed = FortressStage.TRAVEL_SPEED_CRUISE
	for i in range(400): # ~6.7s at 60fps, well past the old 9.0 wrap period
		scene._process(1.0 / 60.0)
	var offset_b = scene.travel_z_offset
	if offset_b <= offset_a or offset_b < 9.0:
		_fail("travel_z_offset did not grow monotonically past the old wrap period (a=%.2f, b=%.2f)!" % [offset_a, offset_b])
		return
	scene.debug_force_travel_speed = -1.0
	print("[TEST PASS] Shader travel authority (t=0.0, d=map(p), pattern z from local_z - travel offset) remains separated from geometry; travel_z_offset grew monotonically to %.2f with no wrap." % offset_b)

	print("\n========================================================")
	print("ALL FORTRESS CUT 0Z (PRESENTATION AUTHORITY CLEANUP) TESTS PASSED.")
	print("========================================================")
	quit(0)
