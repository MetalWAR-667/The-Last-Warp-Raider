extends SceneTree

# ==============================================================================
# AUTOMATED VALIDATION TEST: FORTRESS CUT 0X / 0X.1 / 0X.2 -- ENCOUNTER PRESENTATION
# ==============================================================================

const FortressStage = preload("res://src/fortress_stage.gd")
const SHADER_PATH = "res://src/fortress_hull.gdshader"

func _fail(msg: String) -> void:
	push_error("[TEST FAIL] %s" % msg)
	quit(1)

# Ramps the curve to a bent state (via debug override) while no structural
# encounter is ready yet, then makes the given encounter ready. Avoids the
# same-frame race where a JUST-changed curve target hasn't visibly moved yet
# (curve_current_amount lags one frame behind a fresh target).
func _bend_curve_then_arm(scene, dir: int, is_armed: bool, has_x: bool, pieces: Array) -> void:
	scene._clear_active_pieces()
	scene._clear_targets()
	scene.structure_state = FortressStage.TrackState.WAITING
	scene.structure_cooldown_timer = 5.0 # not ready yet -- let the curve actually bend first
	scene.debug_force_curve_dir = dir
	for i in range(30): # 1.5s
		scene._process(0.05)

	scene.planned_is_armed = is_armed
	scene.planned_has_diagonal_x = has_x
	scene.planned_pieces_data.clear()
	for p in pieces:
		scene.planned_pieces_data.append(p)
	scene.planned_summary_str = "TEST_ENCOUNTER"
	scene.structure_cooldown_timer = 0.0

func _init() -> void:
	print("[TEST] Initializing Fortress Cut 0X.2 Encounter Speed Feel Test...")

	var scene_res = load("res://src/fortress_stage.tscn")
	if not scene_res:
		_fail("Could not load res://src/fortress_stage.tscn!")
		return
	var scene = scene_res.instantiate() as FortressStage
	if not scene:
		_fail("Failed to instantiate res://src/fortress_stage.tscn!")
		return
	root.add_child(scene)
	await process_frame
	await process_frame

	# CUT 0Z.1 note: decouple from Metal's current live authored Point 01
	# StructureIntensity (NONE). Even the timeline-invalidation trick below
	# (breaking point_02's order for the legacy-fallback tests) does not
	# bypass this: _evaluate_timeline's own invalid-order fallback still
	# reads Point 01's structure_intensity as its degenerate safe value,
	# so it must be neutralized directly. See the identical note in
	# test_fortress_flying_enemy_integration.gd for the full explanation.
	scene.point_01.structure_intensity = 2 # FortressTimelinePoint.StructureIntensity.NORMAL

	# --------------------------------------------------------------------------
	# 0a-0e. CUT 0X.2: exported "Fortress Speed Feel" SCRIPT-LEVEL defaults are
	# unchanged. Deliberately checked against a bare, non-scene FortressStage
	# instance (fresh .new()), NOT the loaded fortress_stage.tscn scene: the
	# whole point of CUT 0X.2 is that Metal can (and, per the scene diff going
	# into this cut, already has) override these per-scene via the Inspector —
	# that is expected, correct, and not something this test should flag.
	# --------------------------------------------------------------------------
	print("\n--- TEST 0: EXPORTED SPEED FEEL SCRIPT DEFAULTS (bare instance, not the scene) ---")
	var bare := FortressStage.new()
	if bare.armed_speed != 250.0:
		_fail("Script-level default armed_speed changed! Expected 250.0, got %.2f." % bare.armed_speed)
		return
	if bare.unarmed_hazard_speed != 800.0:
		_fail("Script-level default unarmed_hazard_speed changed! Expected 800.0, got %.2f." % bare.unarmed_hazard_speed)
		return
	if bare.x_slow_speed != 60.0:
		_fail("Script-level default x_slow_speed changed! Expected 60.0, got %.2f." % bare.x_slow_speed)
		return
	if bare.x_slowdown_delay != 6.0:
		_fail("Script-level default x_slowdown_delay changed! Expected 6.0, got %.2f." % bare.x_slowdown_delay)
		return
	if bare.speed_transition_time != 1.5:
		_fail("Script-level default speed_transition_time changed! Expected 1.5, got %.2f." % bare.speed_transition_time)
		return
	bare.free()
	print("[TEST PASS] Script-level Fortress Speed Feel defaults unchanged (scene-level overrides, e.g. Metal's current tuning, are expected and untouched by this check).")
	print("[TEST PASS] Exported Fortress Speed Feel defaults reproduce CUT 0X.1 exactly (armed=250, unarmed=800, x_slow=60, x_delay=6.0, transition=1.5).")

	# --------------------------------------------------------------------------
	# CUT 0Z: TIMELINE PRESENTATION is now PRIMARY authority whenever it's
	# valid -- ARMED/UNARMED/X's old encounter-presentation SPEED
	# personalities (tests 1-15 and 23-27 below) are LEGACY FALLBACK ONLY now,
	# reachable exclusively while the timeline is invalid (see
	# _process_travel_speed's restructured priority chain). The loaded
	# scene's bootstrap timeline is valid by default, so this deliberately
	# breaks its point order for the rest of this legacy-behavior test file.
	# TEST 16 explicitly restores validity first to prove TIMELINE wins there,
	# then re-breaks it for its own pre-existing invalid-fallback check, and
	# the timeline stays invalid (harmlessly) for tests 17+, which don't care.
	# --------------------------------------------------------------------------
	var original_p2_time_sec = scene.point_02.time_sec # restored for TEST 16 below
	scene.point_02.time_sec = -999.0
	scene._build_timeline()
	if scene.timeline_valid_order:
		_fail("Could not deliberately invalidate the timeline for legacy-fallback testing!")
		return

	# --------------------------------------------------------------------------
	# 1-2. UNARMED HAZARD V/H requests 800 presentation; physical speed stays 160.
	# --------------------------------------------------------------------------
	print("\n--- TEST 1-2: UNARMED HAZARD V/H -> EXTREME 800 ---")
	scene.debug_force_travel_speed = -1.0
	_bend_curve_then_arm(scene, -1, false, false, [{"type": "VERTICAL", "index": 0, "offset_x": 5.5}])
	scene._process(0.05) # curve still bent this instant; encounter should not have released yet
	if scene.structure_state == FortressStage.TrackState.ACTIVE:
		_fail("UNARMED HAZARD spawned while curve was still bent!")
		return
	if scene.travel_speed_target != scene.unarmed_hazard_speed:
		_fail("UNARMED HAZARD V/H should request presentation speed %.0f, got target %.1f!" % [scene.unarmed_hazard_speed, scene.travel_speed_target])
		return
	print("[TEST PASS] UNARMED HAZARD V/H requests presentation speed %.0f before release." % scene.unarmed_hazard_speed)

	scene.debug_force_curve_dir = 0 # release toward straight
	var spawned = false
	for i in range(60): # up to 3s
		scene._process(0.05)
		if scene.structure_state == FortressStage.TrackState.ACTIVE:
			spawned = true
			break
	if not spawned:
		_fail("UNARMED HAZARD V/H never spawned after curve straightened!")
		return
	if scene.current_setpiece_speed != FortressStage.HAZARD_SETPIECE_SPEED:
		_fail("Physical V/H HAZARD speed changed! Expected %.1f, got %.1f." % [FortressStage.HAZARD_SETPIECE_SPEED, scene.current_setpiece_speed])
		return
	print("[TEST PASS] UNARMED HAZARD V/H physical speed remains unchanged at %.1f u/s (160)." % scene.current_setpiece_speed)
	scene.debug_force_curve_dir = FortressStage.DEBUG_CURVE_NONE
	scene._reset_curve_sequence()
	scene._clear_active_pieces()
	scene._clear_targets()

	# --------------------------------------------------------------------------
	# 3-4. ARMED V/H requests 250 presentation; physical speed unchanged (60).
	# --------------------------------------------------------------------------
	print("\n--- TEST 3-4: ARMED V/H -> COMBAT 250 ---")
	_bend_curve_then_arm(scene, 1, true, false, [{"type": "VERTICAL_ARMED", "index": 0, "offset_x": 5.5}])
	scene._process(0.05)
	if scene.travel_speed_target != scene.armed_speed:
		_fail("ARMED V/H should request presentation speed %.0f, got target %.1f!" % [scene.armed_speed, scene.travel_speed_target])
		return
	print("[TEST PASS] ARMED V/H requests presentation speed %.0f (not 800)." % scene.armed_speed)

	scene.debug_force_curve_dir = 0
	spawned = false
	for i in range(60):
		scene._process(0.05)
		if scene.structure_state == FortressStage.TrackState.ACTIVE:
			spawned = true
			break
	if not spawned:
		_fail("ARMED V/H never spawned after curve straightened!")
		return
	if scene.current_setpiece_speed != FortressStage.ARMED_SETPIECE_SPEED:
		_fail("Physical ARMED speed changed! Expected %.1f, got %.1f." % [FortressStage.ARMED_SETPIECE_SPEED, scene.current_setpiece_speed])
		return
	print("[TEST PASS] ARMED physical speed remains unchanged at %.1f u/s." % scene.current_setpiece_speed)
	scene.debug_force_curve_dir = FortressStage.DEBUG_CURVE_NONE
	scene._reset_curve_sequence()
	scene._clear_active_pieces()
	scene._clear_targets()

	# --------------------------------------------------------------------------
	# 5-11. X-containing HAZARD: no 800, released before slowdown, delay timer
	# starts at actual release, holds fast during reveal, targets x_slow_speed
	# after the delay, smooth transition, physical X speed unchanged.
	# --------------------------------------------------------------------------
	print("\n--- TEST 5-11: X DELAYED SLOWDOWN CONTRACT ---")
	# NOTE: a single DIAGONAL_X piece physically crosses SPAWN_Z->DESPAWN_Z in a
	# FIXED 4.0s (240 units / the validated 60 u/s physical DIAGONAL_X_SPEED,
	# entirely independent of presentation). The LIVE default x_slowdown_delay
	# is 6.0s (Metal's tuned value, verified exactly in TEST 0) -- longer than
	# that 4.0s transit, so with the real default a single-piece X encounter
	# actually completes and clears BEFORE the slowdown phase would ever
	# trigger. That's a real, worth-flagging interaction (see final report),
	# not something to silently fix here. To validate the reveal->slowdown
	# MECHANISM itself (as opposed to the specific default value, already
	# checked exactly above), this block temporarily uses a delay short enough
	# to fit inside that 4.0s window, then restores the real default after.
	var original_x_slowdown_delay = scene.x_slowdown_delay
	scene.x_slowdown_delay = 1.5

	scene.debug_force_travel_speed = FortressStage.TRAVEL_SPEED_VERY_FAST # simulate "fast before X" (500)
	_bend_curve_then_arm(scene, 1, false, true, [{"type": "DIAGONAL_X", "index": 0}])
	scene._process(0.05)
	if scene.travel_speed_target == scene.unarmed_hazard_speed:
		_fail("X-containing HAZARD incorrectly requested the UNARMED extreme 800 target!")
		return
	print("[TEST PASS] X-containing HAZARD does not request 800 (X always wins its own grammar).")

	scene.debug_force_curve_dir = 0 # release toward straight; speed debug override still fast (500)
	spawned = false
	for i in range(60):
		scene._process(0.05)
		if scene.structure_state == FortressStage.TrackState.ACTIVE:
			spawned = true
			break
	if not spawned:
		_fail("X-containing HAZARD never released!")
		return
	if scene.x_reveal_elapsed > 0.2:
		_fail("x_reveal_elapsed should be freshly starting right after release, got %.3f!" % scene.x_reveal_elapsed)
		return
	print("[TEST PASS] X-containing HAZARD released; reveal timer freshly started at release (x_reveal_elapsed=%.3f)." % scene.x_reveal_elapsed)

	# Clear the debug speed override now that X is released. travel_speed_target
	# was 500 (the debug value) the instant before this; the reveal phase HOLDS
	# whatever travel_speed_target already was, so it should still read ~500
	# here, not have dropped toward base or x_slow_speed -- this is the actual
	# manual acceptance concern: X must keep rushing in at whatever fast speed
	# was already happening (e.g. from a preceding UNARMED_VH 800 HAZARD), not
	# reset to a lower base/music value the instant it's selected.
	scene.debug_force_travel_speed = -1.0
	scene._process(0.05)
	if scene.travel_speed_target == scene.x_slow_speed:
		_fail("X targeted x_slow_speed immediately upon release -- should preserve fast/base during the reveal window!")
		return
	if absf(scene.travel_speed_target - FortressStage.TRAVEL_SPEED_VERY_FAST) > 5.0:
		_fail("X reveal should HOLD the prior fast target (~%.0f), not fall back to base -- got target %.1f!" % [FortressStage.TRAVEL_SPEED_VERY_FAST, scene.travel_speed_target])
		return
	print("[TEST PASS] X does not target x_slow_speed immediately upon release and holds the prior fast target (target=%.1f)." % scene.travel_speed_target)

	# Step through most of the reveal window (using the LIVE x_slowdown_delay
	# value, whatever it's set to); must still hold the fast target throughout.
	var reveal_end_time = scene.x_slowdown_delay - 0.2
	while scene.x_reveal_elapsed < reveal_end_time:
		scene._process(0.05)
		if scene.travel_speed_target == scene.x_slow_speed:
			_fail("X targeted x_slow_speed before the %.1fs reveal delay elapsed (elapsed=%.3f)!" % [scene.x_slowdown_delay, scene.x_reveal_elapsed])
			return
		if absf(scene.travel_speed_target - FortressStage.TRAVEL_SPEED_VERY_FAST) > 5.0:
			_fail("X reveal drifted away from the held fast target mid-window (elapsed=%.3f, target=%.1f)!" % [scene.x_reveal_elapsed, scene.travel_speed_target])
			return
	print("[TEST PASS] X holds the fast target throughout the %.1fs reveal window (checked up to elapsed=%.3f)." % [scene.x_slowdown_delay, scene.x_reveal_elapsed])

	# Cross the delay threshold; must now target x_slow_speed.
	var crossed = false
	for i in range(20):
		scene._process(0.05)
		if scene.x_reveal_elapsed >= scene.x_slowdown_delay:
			crossed = true
			break
	if not crossed:
		_fail("x_reveal_elapsed never reached x_slowdown_delay!")
		return
	if scene.travel_speed_target != scene.x_slow_speed:
		_fail("After %.1fs, X should target %.0f, got target %.1f!" % [scene.x_slowdown_delay, scene.x_slow_speed, scene.travel_speed_target])
		return
	print("[TEST PASS] After %.1fs reveal delay, X now targets presentation speed %.0f." % [scene.x_slowdown_delay, scene.x_slow_speed])

	# Smooth transition: sample a few frames, confirm no single-step snap.
	var prev_speed = scene.current_travel_speed
	var max_step_jump = 0.0
	for i in range(30): # 1.5s, spans the speed transition duration
		scene._process(0.05)
		max_step_jump = maxf(max_step_jump, absf(scene.current_travel_speed - prev_speed))
		prev_speed = scene.current_travel_speed
	if max_step_jump > 150.0: # a true snap would move most of the 500->60 range in one 0.05s step
		_fail("X deceleration toward x_slow_speed was not smooth: max single-step jump = %.2f!" % max_step_jump)
		return
	print("[TEST PASS] X deceleration toward x_slow_speed is smooth (max single-step jump = %.2f)." % max_step_jump)

	if scene.current_setpiece_speed != FortressStage.DIAGONAL_X_SPEED:
		_fail("Physical DIAGONAL_X structure speed changed! Expected %.1f, got %.1f." % [FortressStage.DIAGONAL_X_SPEED, scene.current_setpiece_speed])
		return
	print("[TEST PASS] Physical DIAGONAL_X structure speed remains unchanged at %.1f u/s." % FortressStage.DIAGONAL_X_SPEED)

	scene.x_slowdown_delay = original_x_slowdown_delay # restore the real (live) default

	# --------------------------------------------------------------------------
	# 12. Multi-piece HAZARD containing any X uses X grammar (not 800).
	# --------------------------------------------------------------------------
	print("\n--- TEST 12: MULTI-PIECE X PRIORITY ---")
	scene.debug_force_curve_dir = FortressStage.DEBUG_CURVE_NONE
	scene._reset_curve_sequence()
	scene._clear_active_pieces()
	scene._clear_targets()
	_bend_curve_then_arm(scene, -1, false, true, [
		{"type": "VERTICAL", "index": 0, "offset_x": 5.5},
		{"type": "DIAGONAL_X", "index": 1},
		{"type": "HORIZONTAL", "index": 2, "chosen_y": 0.0},
	])
	scene._process(0.05)
	if scene.travel_speed_target == scene.unarmed_hazard_speed:
		_fail("Multi-piece HAZARD containing DIAGONAL_X incorrectly used the 800 UNARMED grammar!")
		return
	print("[TEST PASS] Multi-piece HAZARD containing any DIAGONAL_X uses X grammar, never 800.")
	scene.debug_force_curve_dir = FortressStage.DEBUG_CURVE_NONE
	scene._reset_curve_sequence()
	scene._clear_active_pieces()
	scene._clear_targets()

	# --------------------------------------------------------------------------
	# 13-14. Next X gets a fresh full delay; timer/state clears after encounter.
	# --------------------------------------------------------------------------
	print("\n--- TEST 13-14: FRESH DELAY PER X, NO STALE STATE ---")
	_bend_curve_then_arm(scene, 1, false, true, [{"type": "DIAGONAL_X", "index": 0}])
	scene.debug_force_curve_dir = 0
	spawned = false
	for i in range(60):
		scene._process(0.05)
		if scene.structure_state == FortressStage.TrackState.ACTIVE:
			spawned = true
			break
	if not spawned:
		_fail("Setup invalid: first X never released!")
		return
	# Let it fully decelerate then complete (piece travels to DESPAWN_Z at 60 u/s from SPAWN_Z).
	var completed = false
	for i in range(600): # generous ceiling
		scene._process(0.05)
		if scene.structure_state == FortressStage.TrackState.WAITING:
			completed = true
			break
	if not completed:
		_fail("First X encounter never completed!")
		return
	# One more frame: _process_travel_speed evaluates structure_state at the
	# START of the frame, one frame before the completion transition (which
	# happens later in the SAME _process() call that flips it to WAITING) is
	# externally visible -- so the reset itself lands on the following frame.
	scene._process(0.05)
	if scene.x_reveal_elapsed != 0.0:
		_fail("x_reveal_elapsed did not clear after the X encounter completed (got %.3f)!" % scene.x_reveal_elapsed)
		return
	print("[TEST PASS] X reveal state clears once the encounter completes (no stale timer).")

	# Arm a SECOND X encounter and confirm it gets a full fresh delay window.
	_bend_curve_then_arm(scene, 1, false, true, [{"type": "DIAGONAL_X", "index": 0}])
	scene.debug_force_curve_dir = 0
	spawned = false
	for i in range(60):
		scene._process(0.05)
		if scene.structure_state == FortressStage.TrackState.ACTIVE:
			spawned = true
			break
	if not spawned:
		_fail("Second X encounter never released!")
		return
	if scene.x_reveal_elapsed > 0.2:
		_fail("Second X encounter did not receive a fresh delay window (x_reveal_elapsed=%.3f right after release)!" % scene.x_reveal_elapsed)
		return
	print("[TEST PASS] A following X encounter receives a fresh full %.1fs delay window (no inherited progress)." % scene.x_slowdown_delay)
	scene.debug_force_curve_dir = FortressStage.DEBUG_CURVE_NONE
	scene._reset_curve_sequence()
	scene._clear_active_pieces()
	scene._clear_targets()

	# --------------------------------------------------------------------------
	# 15. Debug speed override still has highest priority.
	# --------------------------------------------------------------------------
	print("\n--- TEST 15: DEBUG SPEED OVERRIDE PRIORITY ---")
	_bend_curve_then_arm(scene, 1, false, true, [{"type": "DIAGONAL_X", "index": 0}]) # X active-ish state
	scene.debug_force_travel_speed = FortressStage.TRAVEL_SPEED_INSANE
	scene._process(0.05)
	if scene.current_travel_speed != FortressStage.TRAVEL_SPEED_INSANE:
		_fail("Debug speed override did not take priority over X presentation (got %.2f, expected %.1f)!" % [scene.current_travel_speed, FortressStage.TRAVEL_SPEED_INSANE])
		return
	print("[TEST PASS] Debug speed override still overrides encounter presentation instantly.")
	scene.debug_force_travel_speed = -1.0
	scene.debug_force_curve_dir = FortressStage.DEBUG_CURVE_NONE
	scene._reset_curve_sequence()
	scene._clear_active_pieces()
	scene._clear_targets()

	# --------------------------------------------------------------------------
	# 16. FREE_FLIGHT authority chain: CUT 0Y's authored timeline is now the
	# primary FREE_FLIGHT source (with a valid timeline); CUT 0V.4's
	# base_travel_speed remains the LEGACY FALLBACK, used only while the
	# timeline is authored with invalid (decreasing) point order.
	# --------------------------------------------------------------------------
	print("\n--- TEST 16: FREE_FLIGHT AUTHORITY CHAIN (TIMELINE, THEN LEGACY FALLBACK) ---")
	# The block right after TEST 0 deliberately broke the timeline's point
	# order for tests 1-15's legacy-fallback checks -- restore point_02's
	# ORIGINAL authored time_sec first so this test can prove TIMELINE
	# actually wins while genuinely (validly) active.
	var saved_p2_time = original_p2_time_sec
	scene.point_02.time_sec = saved_p2_time
	scene._build_timeline()
	if not scene.timeline_valid_order:
		_fail("Could not restore a valid (non-decreasing) point order for TEST 16!")
		return
	scene.structure_state = FortressStage.TrackState.WAITING
	scene.structure_cooldown_target = 5.0
	scene.structure_cooldown_timer = 5.0
	for i in range(60):
		scene._process(0.05)
	if not scene.timeline_valid_order:
		_fail("Setup invalid: restored timeline should have valid (non-decreasing) point order!")
		return
	if absf(scene.current_travel_speed - scene.timeline_target_speed) > 1.0:
		_fail("FREE_FLIGHT current_travel_speed (%.2f) should track the AUTHORED TIMELINE target (%.2f) while the timeline is valid!" % [scene.current_travel_speed, scene.timeline_target_speed])
		return
	print("[TEST PASS] FREE_FLIGHT tracks the authored timeline target while valid (%.2f ~= %.2f)." % [scene.current_travel_speed, scene.timeline_target_speed])

	# Now deliberately author an INVALID (decreasing) point order and confirm
	# the LEGACY base_travel_speed fallback takes over, with a clear warning.
	scene.point_02.time_sec = -999.0 # forces point_02 before point_01 -> invalid order
	scene._build_timeline()
	if scene.timeline_valid_order:
		_fail("Deliberately broken point order was not detected as invalid!")
		return
	for i in range(20):
		scene._process(0.05)
	if absf(scene.current_travel_speed - scene.base_travel_speed) > 1.0:
		_fail("With an INVALID timeline, FREE_FLIGHT current_travel_speed (%.2f) should fall back to base_travel_speed (%.2f)!" % [scene.current_travel_speed, scene.base_travel_speed])
		return
	print("[TEST PASS] With invalid point order, FREE_FLIGHT correctly falls back to the legacy CUT 0V.4 base speed (%.2f ~= %.2f)." % [scene.current_travel_speed, scene.base_travel_speed])
	scene.point_02.time_sec = saved_p2_time
	scene._build_timeline()
	if not scene.timeline_valid_order:
		_fail("Timeline did not become valid again after restoring point_02's timestamp!")
		return

	# CUT 0Z: tests 23-27 below (and 17/18/19-22, which don't care either way)
	# also exercise ARMED/UNARMED/X's LEGACY FALLBACK presentation-speed
	# tuning -- re-invalidate the timeline again so those apply, exactly like
	# the block right after TEST 0 did for tests 1-15.
	scene.point_02.time_sec = -999.0
	scene._build_timeline()
	if scene.timeline_valid_order:
		_fail("Could not re-invalidate the timeline for the remaining legacy-fallback tests!")
		return

	# --------------------------------------------------------------------------
	# 17. Engine.time_scale unchanged.
	# --------------------------------------------------------------------------
	print("\n--- TEST 17: NO GLOBAL TIME_SCALE MODIFICATION ---")
	if not is_equal_approx(Engine.time_scale, 1.0):
		_fail("Engine.time_scale was modified! Expected 1.0, got %.4f." % Engine.time_scale)
		return
	print("[TEST PASS] Engine.time_scale remains 1.0 -- X slow-motion is presentation-only.")

	# --------------------------------------------------------------------------
	# 18. Aerial track unchanged/independent.
	# --------------------------------------------------------------------------
	print("\n--- TEST 18: AERIAL TRACK REMAINS INDEPENDENT ---")
	scene._clear_targets()
	scene.aerial_state = FortressStage.TrackState.WAITING
	scene.aerial_cooldown_timer = 0.0
	scene.debug_force_curve_dir = 1
	scene.debug_force_travel_speed = FortressStage.TRAVEL_SPEED_VERY_FAST
	scene._process(0.05)
	if scene.aerial_state != FortressStage.TrackState.ACTIVE:
		_fail("Aerial encounter did not spawn despite curve/fast presentation -- aerial should be independent!")
		return
	print("[TEST PASS] Aerial track spawned independently while curve and fast travel speed were both forced.")
	scene.debug_force_curve_dir = FortressStage.DEBUG_CURVE_NONE
	scene.debug_force_travel_speed = -1.0

	# --------------------------------------------------------------------------
	# 19-22. Shader/travel authority invariants unchanged.
	# --------------------------------------------------------------------------
	print("\n--- TEST 19-22: SHADER/TRAVEL AUTHORITY UNCHANGED ---")
	var shader_file = FileAccess.open(SHADER_PATH, FileAccess.READ)
	if not shader_file:
		_fail("Could not open shader source at %s to verify d/p.z contracts!" % SHADER_PATH)
		return
	var shader_text = shader_file.get_as_text()
	shader_file.close()

	if not shader_text.contains("float t = 0.0;"):
		_fail("Shader no longer seeds its march accumulator `t` at 0.0 -- travel authority contract broken!")
		return
	print("[TEST PASS] Shader still seeds its per-ray march accumulator at 0.0 (CUT B raymarch).")

	if not shader_text.contains("z_pat = local_z - travel_z_offset"):
		_fail("Shader no longer derives pattern travel from continuous local tunnel distance!")
		return
	if not shader_text.contains("tunnel_local_space(p, local_cross, local_z)"):
		_fail("Shader no longer shares the curved local frame between geometry and materials!")
		return
	print("[TEST PASS] Shader keeps pattern travel separate from geometry using the shared local tunnel frame.")

	scene.debug_force_travel_speed = FortressStage.TRAVEL_SPEED_CRUISE
	var offset_a = scene.travel_z_offset
	for i in range(40): # 2s
		scene._process(0.05)
	var offset_b = scene.travel_z_offset
	if offset_b <= offset_a:
		_fail("travel_z_offset did not keep increasing monotonically (a=%.4f, b=%.4f)!" % [offset_a, offset_b])
		return
	print("[TEST PASS] travel_z_offset remains monotonic (a=%.4f -> b=%.4f)." % [offset_a, offset_b])

	for i in range(400): # 20s at CRUISE -- well past the old 9.0 wrap period
		scene._process(0.05)
	var offset_c = scene.travel_z_offset
	if offset_c < offset_b or offset_c < 9.0:
		_fail("travel_z_offset appears wrapped/reset (b=%.4f, c=%.4f) -- no wrap should exist!" % [offset_b, offset_c])
		return
	print("[TEST PASS] No wrap reintroduced: travel_z_offset grew past the old 9.0 wrap period to %.4f without resetting." % offset_c)
	scene.debug_force_travel_speed = -1.0

	# --------------------------------------------------------------------------
	# 23-27. CUT 0X.2: tuning the exported properties actually changes runtime
	# behavior (proves the exports are the real authority, not shadowed by
	# stale constants).
	# --------------------------------------------------------------------------
	print("\n--- TEST 23-27: TUNING THE EXPORTED PROPERTIES AFFECTS RUNTIME ---")

	# 23: Armed Speed
	scene.armed_speed = 333.0
	scene.debug_force_curve_dir = FortressStage.DEBUG_CURVE_NONE
	scene._reset_curve_sequence()
	scene._clear_active_pieces()
	scene._clear_targets()
	_bend_curve_then_arm(scene, 1, true, false, [{"type": "VERTICAL_ARMED", "index": 0, "offset_x": 5.5}])
	scene._process(0.05)
	if scene.travel_speed_target != 333.0:
		_fail("Changing armed_speed to 333 did not affect the ARMED presentation target (got %.1f)!" % scene.travel_speed_target)
		return
	print("[TEST PASS] Changing Armed Speed (250 -> 333) affects the ARMED presentation target.")
	scene.armed_speed = 250.0

	# 24: Unarmed Hazard Speed
	scene.unarmed_hazard_speed = 777.0
	scene.debug_force_curve_dir = FortressStage.DEBUG_CURVE_NONE
	scene._reset_curve_sequence()
	scene._clear_active_pieces()
	scene._clear_targets()
	_bend_curve_then_arm(scene, 1, false, false, [{"type": "HORIZONTAL", "index": 0, "chosen_y": 0.0}])
	scene._process(0.05)
	if scene.travel_speed_target != 777.0:
		_fail("Changing unarmed_hazard_speed to 777 did not affect the UNARMED V/H target (got %.1f)!" % scene.travel_speed_target)
		return
	print("[TEST PASS] Changing Unarmed Hazard Speed (800 -> 777) affects the UNARMED V/H presentation target.")
	scene.unarmed_hazard_speed = 800.0

	# 25: X Slow Speed (post-delay target)
	# Uses a short delay (see the TEST 5-11 note on the 4.0s physical transit
	# window vs the live 6.0s default) purely so the slowdown phase is actually
	# reached within this single piece's lifetime; x_slow_speed itself is what
	# is under test here, independent of the delay length.
	scene.x_slow_speed = 45.0
	var saved_delay_25 = scene.x_slowdown_delay
	scene.x_slowdown_delay = 0.3
	scene.debug_force_curve_dir = FortressStage.DEBUG_CURVE_NONE
	scene._reset_curve_sequence()
	scene._clear_active_pieces()
	scene._clear_targets()
	_bend_curve_then_arm(scene, 1, false, true, [{"type": "DIAGONAL_X", "index": 0}])
	scene.debug_force_curve_dir = 0
	spawned = false
	for i in range(60):
		scene._process(0.05)
		if scene.structure_state == FortressStage.TrackState.ACTIVE:
			spawned = true
			break
	if not spawned:
		_fail("Setup invalid for X Slow Speed tuning test: X never released!")
		return
	for i in range(20): # 1.0s -- comfortably past the 0.3s delay, well inside the 4.0s physical window
		scene._process(0.05)
		if scene.x_reveal_elapsed >= scene.x_slowdown_delay:
			break
	if scene.travel_speed_target != 45.0:
		_fail("Changing x_slow_speed to 45 did not affect the post-delay X target (got %.1f)!" % scene.travel_speed_target)
		return
	print("[TEST PASS] Changing X Slow Speed (60 -> 45) affects the post-delay X presentation target.")
	scene.x_slow_speed = 60.0
	scene.x_slowdown_delay = saved_delay_25
	scene.debug_force_curve_dir = FortressStage.DEBUG_CURVE_NONE
	scene._reset_curve_sequence()
	scene._clear_active_pieces()
	scene._clear_targets()

	# 26: X Slowdown Delay (reveal hold duration)
	scene.x_slowdown_delay = 0.3
	_bend_curve_then_arm(scene, 1, false, true, [{"type": "DIAGONAL_X", "index": 0}])
	scene.debug_force_curve_dir = 0
	spawned = false
	for i in range(60):
		scene._process(0.05)
		if scene.structure_state == FortressStage.TrackState.ACTIVE:
			spawned = true
			break
	if not spawned:
		_fail("Setup invalid for X Slowdown Delay tuning test: X never released!")
		return
	var reached_slowdown_quickly = false
	for i in range(20): # 1.0s -- would still be well within the default 6.0s delay, but should already be past a 0.3s one
		scene._process(0.05)
		if scene.travel_speed_target == scene.x_slow_speed:
			reached_slowdown_quickly = true
			break
	if not reached_slowdown_quickly:
		_fail("Changing x_slowdown_delay to 0.3 did not shorten the reveal hold duration!")
		return
	print("[TEST PASS] Changing X Slowdown Delay (6.0 -> 0.3) shortens the reveal hold duration accordingly.")
	scene.x_slowdown_delay = 6.0
	scene.debug_force_curve_dir = FortressStage.DEBUG_CURVE_NONE
	scene._reset_curve_sequence()
	scene._clear_active_pieces()
	scene._clear_targets()

	# 27: Speed Transition Time (how long the ease itself takes)
	scene.speed_transition_time = 6.0 # much longer than default 1.5s
	scene.debug_force_travel_speed = -1.0
	_bend_curve_then_arm(scene, 1, true, false, [{"type": "VERTICAL_ARMED", "index": 0, "offset_x": 5.5}])
	scene.debug_force_curve_dir = 0
	spawned = false
	for i in range(60):
		scene._process(0.05)
		if scene.structure_state == FortressStage.TrackState.ACTIVE:
			spawned = true
			break
	if not spawned:
		_fail("Setup invalid for Speed Transition Time tuning test: ARMED never released!")
		return
	# With a 6s transition, 1s after the target changed we should still be far
	# from armed_speed (250); with the default 1.5s transition we'd already be
	# very close to it by 1s in.
	for i in range(20): # 1.0s
		scene._process(0.05)
	if absf(scene.current_travel_speed - scene.armed_speed) < 20.0:
		_fail("Changing speed_transition_time to 6.0 did not slow down the ease (current=%.1f, target=%.1f after only 1s)!" % [scene.current_travel_speed, scene.armed_speed])
		return
	print("[TEST PASS] Changing Speed Transition Time (1.5 -> 6.0) slows the perceived speed transition accordingly (current=%.1f after 1s, target=%.1f)." % [scene.current_travel_speed, scene.armed_speed])
	scene.speed_transition_time = 1.5

	print("\n========================================================")
	print("ALL FORTRESS CUT 0X.2 (ENCOUNTER SPEED FEEL TUNING) TESTS PASSED.")
	print("========================================================")
	quit(0)
