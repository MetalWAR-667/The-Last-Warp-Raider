extends SceneTree

# ==============================================================================
# AUTOMATED VALIDATION TEST: FORTRESS CUT 0W — CURVES + STRUCTURAL BREATHING
# ==============================================================================

const FortressStage = preload("res://src/fortress_stage.gd")

func _init() -> void:
	print("[TEST] Initializing Fortress Cut 0W Curve Choreography Test...")

	var scene_res = load("res://src/fortress_stage.tscn")
	if not scene_res:
		push_error("[TEST FAIL] Could not load res://src/fortress_stage.tscn!")
		quit(1)
		return

	var scene = scene_res.instantiate() as FortressStage
	if not scene:
		push_error("[TEST FAIL] Failed to instantiate res://src/fortress_stage.tscn!")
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
	# 1. LEFT curve reaches the validated ~-0.45 target
	# --------------------------------------------------------------------------
	print("\n--- TEST 1: LEFT CURVE TARGET ---")
	scene.debug_force_curve_dir = -1
	for i in range(40): # 2.0s, comfortably past CURVE_TRANSITION_DURATION
		scene._process(0.05)
	if absf(scene.curve_current_amount - (-scene.CURVE_TARGET_AMOUNT)) > 0.01:
		push_error("[TEST FAIL] LEFT curve did not settle near -%.2f (got: %.4f)!" % [scene.CURVE_TARGET_AMOUNT, scene.curve_current_amount])
		quit(1)
		return
	print("[TEST PASS] LEFT curve settled at %.4f (target -%.2f)." % [scene.curve_current_amount, scene.CURVE_TARGET_AMOUNT])

	# --------------------------------------------------------------------------
	# 2. RIGHT curve reaches the validated ~+0.45 target
	# --------------------------------------------------------------------------
	print("\n--- TEST 2: RIGHT CURVE TARGET ---")
	scene.debug_force_curve_dir = 1
	for i in range(40):
		scene._process(0.05)
	if absf(scene.curve_current_amount - scene.CURVE_TARGET_AMOUNT) > 0.01:
		push_error("[TEST FAIL] RIGHT curve did not settle near %.2f (got: %.4f)!" % [scene.CURVE_TARGET_AMOUNT, scene.curve_current_amount])
		quit(1)
		return
	print("[TEST PASS] RIGHT curve settled at %.4f (target %.2f)." % [scene.curve_current_amount, scene.CURVE_TARGET_AMOUNT])

	# --------------------------------------------------------------------------
	# 3. Curve returns smoothly to ~0
	# --------------------------------------------------------------------------
	print("\n--- TEST 3: RETURN TO STRAIGHT ---")
	scene.debug_force_curve_dir = 0
	for i in range(40):
		scene._process(0.05)
	if absf(scene.curve_current_amount) > 0.01:
		push_error("[TEST FAIL] Curve did not return to ~0 (got: %.4f)!" % scene.curve_current_amount)
		quit(1)
		return
	print("[TEST PASS] Curve returned to %.4f (~0)." % scene.curve_current_amount)

	# --------------------------------------------------------------------------
	# 4. No discontinuous amplitude snap during ENTER (fresh transition from 0)
	# --------------------------------------------------------------------------
	print("\n--- TEST 4: NO DISCONTINUOUS SNAP ON ENTER ---")
	scene.debug_force_curve_dir = FortressStage.DEBUG_CURVE_NONE
	scene._reset_curve_sequence()
	scene.debug_force_curve_dir = -1 # fresh ENTER from exactly 0.0
	var prev_amount = scene.curve_current_amount
	var max_step_jump = 0.0
	for i in range(65): # 65 * 0.02s = 1.3s, spans the whole ENTER transition
		scene._process(0.02)
		var jump = absf(scene.curve_current_amount - prev_amount)
		max_step_jump = maxf(max_step_jump, jump)
		prev_amount = scene.curve_current_amount
	# A true snap would move ~the full amplitude (0.45) in a single 0.02s step;
	# smooth easing keeps every single-step delta well under that.
	if max_step_jump > 0.15:
		push_error("[TEST FAIL] Detected a discontinuous snap: max single-step jump = %.4f!" % max_step_jump)
		quit(1)
		return
	print("[TEST PASS] No discontinuous snap detected; max single-step jump = %.4f (well under full amplitude)." % max_step_jump)

	# --------------------------------------------------------------------------
	# 6. An already-ACTIVE structural setpiece is allowed to finish when a
	# curve engages mid-flight (not despawned merely because curve starts)
	# --------------------------------------------------------------------------
	print("\n--- TEST 6: ACTIVE SETPIECE SURVIVES CURVE ENGAGEMENT ---")
	scene.debug_force_curve_dir = FortressStage.DEBUG_CURVE_NONE
	scene._reset_curve_sequence()
	scene._clear_active_pieces()
	scene._clear_targets()
	# CUT 0X: FORCE_ARMED_V (never X-flagged) instead of FORCE_HAZARD, so this
	# test isn't incidentally gated by the new X presentation-speed-readiness
	# check (random HAZARD selection could pick DIAGONAL_X) — that's a
	# separate, deliberate contract covered elsewhere, not what TEST 6 checks.
	scene.debug_encounter_group = FortressStage.EncounterGroup.FORCE_ARMED_V
	scene._plan_next_structural_encounter()
	scene.structure_cooldown_timer = 0.0
	scene.structure_state = FortressStage.TrackState.WAITING
	scene._process(0.016) # curve is still ~0 here (auto sequence starts at STRAIGHT), so spawn is allowed
	if scene.structure_state != FortressStage.TrackState.ACTIVE or scene.active_pieces.size() == 0:
		push_error("[TEST FAIL] Could not establish an ACTIVE structural setpiece to test against!")
		quit(1)
		return
	var active_count_before_curve = scene.active_pieces.size()

	scene.debug_force_curve_dir = -1 # engage curve WHILE the setpiece is mid-flight
	for i in range(10): # 0.5s — well before the pieces would naturally despawn
		scene._process(0.05)
	if scene.active_pieces.size() != active_count_before_curve or scene.structure_state != FortressStage.TrackState.ACTIVE:
		push_error("[TEST FAIL] Active setpiece was disturbed/despawned merely because a curve engaged (had %d pieces, now %d, state=%s)!" % [active_count_before_curve, scene.active_pieces.size(), scene.structure_state])
		quit(1)
		return
	print("[TEST PASS] Active setpiece continued undisturbed while curve engaged mid-flight (%d pieces still in flight)." % scene.active_pieces.size())
	scene.debug_force_curve_dir = FortressStage.DEBUG_CURVE_NONE
	scene._reset_curve_sequence()
	scene._clear_active_pieces()
	scene._clear_targets()

	# --------------------------------------------------------------------------
	# 12/14. Travel speed choreography and d/p.z travel authority are untouched
	# by this cut, and NOT coupled to curve state.
	# --------------------------------------------------------------------------
	print("\n--- TEST 12/14: TRAVEL AUTHORITY UNCOUPLED FROM CURVE, STILL MONOTONIC ---")
	if FortressStage.CHOREOGRAPHY_PHASES[0]["name"] != "BREACH_BUILD_1":
		push_error("[TEST FAIL] CUT 0V.4 choreography table appears modified (first phase name changed)!")
		quit(1)
		return
	if scene.TRAVEL_Z_OFFSET_RATE != 1.5:
		push_error("[TEST FAIL] TRAVEL_Z_OFFSET_RATE was changed by this cut (got: %.3f)!" % scene.TRAVEL_Z_OFFSET_RATE)
		quit(1)
		return
	scene.debug_force_travel_speed = FortressStage.TRAVEL_SPEED_CRUISE
	scene.debug_force_curve_dir = -1 # curve fully engaged during this measurement
	for i in range(20):
		scene._process(0.05)
	var offset_a = scene.travel_z_offset
	for i in range(20):
		scene._process(0.05)
	var offset_b = scene.travel_z_offset
	if offset_b <= offset_a:
		push_error("[TEST FAIL] travel_z_offset did not keep increasing monotonically while a curve was active (a=%.4f, b=%.4f)!" % [offset_a, offset_b])
		quit(1)
		return
	var expected_delta = 1.0 * scene.TRAVEL_Z_OFFSET_RATE * (FortressStage.TRAVEL_SPEED_CRUISE / scene.TRAVEL_SPEED_NORMAL) # 20*0.05=1.0s
	var actual_delta = offset_b - offset_a
	if absf(actual_delta - expected_delta) > 0.05:
		push_error("[TEST FAIL] travel_z_offset rate was altered while curve active (expected delta ~%.4f, got %.4f) — curve must not couple to travel!" % [expected_delta, actual_delta])
		quit(1)
		return
	print("[TEST PASS] travel_z_offset remains monotonic and its rate is unaffected by an active curve (delta=%.4f, expected~%.4f)." % [actual_delta, expected_delta])
	scene.debug_force_travel_speed = -1.0
	scene.debug_force_curve_dir = FortressStage.DEBUG_CURVE_NONE

	print("\n========================================================")
	print("ALL FORTRESS CUT 0W (CURVES + STRUCTURAL BREATHING) TESTS PASSED.")
	print("========================================================")
	quit(0)
