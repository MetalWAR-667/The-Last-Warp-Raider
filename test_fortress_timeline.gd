extends SceneTree

# ==============================================================================
# AUTOMATED VALIDATION TEST: FORTRESS CUT 0Y — AUTHORED MUSIC TIMELINE FOUNDATION
# ==============================================================================

const FortressStage = preload("res://src/fortress_stage.gd")
const FortressTimelinePoint = preload("res://src/fortress_timeline_point.gd")
const SHADER_PATH = "res://src/fortress_hull.gdshader"

func _fail(msg: String) -> void:
	push_error("[TEST FAIL] %s" % msg)
	quit(1)

func _init() -> void:
	print("[TEST] Initializing Fortress Cut 0Y Authored Music Timeline Test...")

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
	# StructureIntensity (NONE) so TEST 12's structural-readability-gate
	# check exercises curve/twist amplitude (what it's actually testing),
	# not Metal's current intensity choice. See the identical note in
	# test_fortress_flying_enemy_integration.gd for the full explanation.
	scene.point_01.structure_intensity = FortressTimelinePoint.StructureIntensity.NORMAL

	# --------------------------------------------------------------------------
	# 1. Exactly 20 timeline points exist (CUT 0Z.1: expanded from 10).
	# --------------------------------------------------------------------------
	print("\n--- TEST 1: EXACTLY 20 TIMELINE POINTS ---")
	var all_points = [scene.point_01, scene.point_02, scene.point_03, scene.point_04, scene.point_05,
		scene.point_06, scene.point_07, scene.point_08, scene.point_09, scene.point_10,
		scene.point_11, scene.point_12, scene.point_13, scene.point_14, scene.point_15,
		scene.point_16, scene.point_17, scene.point_18, scene.point_19, scene.point_20]
	for i in range(all_points.size()):
		if not (all_points[i] is FortressTimelinePoint):
			_fail("point_%02d is not a FortressTimelinePoint resource!" % (i + 1))
			return
	if all_points.size() != 20:
		_fail("Expected exactly 20 points, got %d!" % all_points.size())
		return
	scene._build_timeline()
	if scene.timeline_points.size() != 20:
		_fail("timeline_points (built array) should have exactly 20 entries, got %d!" % scene.timeline_points.size())
		return
	print("[TEST PASS] Exactly 20 FortressTimelinePoint slots exist (point_01..point_20).")

	# --------------------------------------------------------------------------
	# 2-3. Each timestamp is independently editable; decimal precision works.
	# --------------------------------------------------------------------------
	print("\n--- TEST 2-3: INDEPENDENTLY EDITABLE, DECIMAL-PRECISE TIMESTAMPS ---")
	var custom_times = [0.0, 17.3, 41.8, 58.2, 72.25, 90.1, 111.05, 130.4, 155.75, 190.9]
	scene.point_01.time_sec = custom_times[0]
	scene.point_02.time_sec = custom_times[1]
	scene.point_03.time_sec = custom_times[2]
	scene.point_04.time_sec = custom_times[3]
	scene.point_05.time_sec = custom_times[4]
	scene.point_06.time_sec = custom_times[5]
	scene.point_07.time_sec = custom_times[6]
	scene.point_08.time_sec = custom_times[7]
	scene.point_09.time_sec = custom_times[8]
	scene.point_10.time_sec = custom_times[9]
	# CUT 0Z.1/0Z.2 note: point_11..point_20 are Metal's own live-authored
	# timestamps and keep shifting as they fit the timeline to the real music
	# track -- push them safely past this test's own point_10 (190.9) so this
	# check only ever exercises points 1-10's own order, decoupled from
	# whatever Metal currently has 11-20 set to.
	var later_points = [scene.point_11, scene.point_12, scene.point_13, scene.point_14, scene.point_15,
		scene.point_16, scene.point_17, scene.point_18, scene.point_19, scene.point_20]
	for i in range(later_points.size()):
		later_points[i].time_sec = custom_times[9] + 10.0 * float(i + 1)
	scene._build_timeline()
	if not scene.timeline_valid_order:
		_fail("Custom monotonic timestamps were incorrectly flagged as invalid order!")
		return
	for i in range(10):
		if scene.timeline_points[i].time_sec != custom_times[i]:
			_fail("Point %02d time_sec mismatch: expected %.2f, got %.2f!" % [i + 1, custom_times[i], scene.timeline_points[i].time_sec])
			return
	print("[TEST PASS] Each point's time_sec is independently editable and decimal-precise (e.g. 17.3, 41.8, 111.05 all preserved exactly).")

	# --------------------------------------------------------------------------
	# 4. music_player.get_playback_position() is the timeline clock authority
	# (not a parallel local timer) — _evaluate_timeline is a PURE function of
	# the music_pos argument, independent of elapsed real/frame time.
	# --------------------------------------------------------------------------
	print("\n--- TEST 4: MUSIC PLAYBACK POSITION IS THE CLOCK AUTHORITY ---")
	scene._evaluate_timeline(45.0)
	var speed_at_45_a = scene.timeline_target_speed
	# Advance many real frames (with a large delta) WITHOUT changing the music
	# position argument — a pure function must return the identical result.
	for i in range(50):
		scene._evaluate_timeline(45.0)
	var speed_at_45_b = scene.timeline_target_speed
	if speed_at_45_a != speed_at_45_b:
		_fail("_evaluate_timeline(45.0) gave different results across repeated calls (%.4f vs %.4f) — it must be a pure function of music_pos, not an accumulating local timer!" % [speed_at_45_a, speed_at_45_b])
		return
	# Confirm _process_travel_speed actually calls _evaluate_timeline with the
	# LIVE music_player position, not a local clock: force the music player to
	# a specific position and check the timeline reacts to THAT.
	if scene.music_player:
		scene.music_player.seek(30.0)
		scene._process(0.016)
		var expected := {}
		scene._evaluate_timeline(30.0)
		var expected_speed = scene.timeline_target_speed
		scene._process(0.016) # this call re-derives music_pos from music_player itself
		if absf(scene.timeline_target_speed - expected_speed) > 5.0:
			_fail("Timeline did not react to the actual music_player position (expected ~%.2f, got %.2f)!" % [expected_speed, scene.timeline_target_speed])
			return
	print("[TEST PASS] _evaluate_timeline is a pure function of music_pos, and _process_travel_speed feeds it the LIVE music_player position (no parallel local timer).")

	# --------------------------------------------------------------------------
	# 5. Correct neighboring points are selected at various music positions.
	# --------------------------------------------------------------------------
	print("\n--- TEST 5: CORRECT NEIGHBORING POINTS SELECTED (INCLUDING P10->P11 AND P19->P20) ---")
	scene._evaluate_timeline(0.0)
	if scene.timeline_segment_label != "P01":
		_fail("At t=0.0, expected segment label P01, got %s!" % scene.timeline_segment_label)
		return
	scene._evaluate_timeline(custom_times[2] + 1.0) # just after point 03 (41.8)
	if scene.timeline_segment_label != "P03->P04":
		_fail("Just after point 03's time, expected segment P03->P04, got %s!" % scene.timeline_segment_label)
		return
	# CUT 0Z.1: the P10->P11 handoff across the old 10-point boundary must
	# resolve exactly like any other segment crossing.
	var p10_p11_mid = (scene.point_10.time_sec + scene.point_11.time_sec) / 2.0
	scene._evaluate_timeline(p10_p11_mid)
	if scene.timeline_segment_label != "P10->P11":
		_fail("Between point 10 and point 11, expected segment P10->P11, got %s!" % scene.timeline_segment_label)
		return
	# And the new final segment, P19->P20.
	var p19_p20_mid = (scene.point_19.time_sec + scene.point_20.time_sec) / 2.0
	scene._evaluate_timeline(p19_p20_mid)
	if scene.timeline_segment_label != "P19->P20":
		_fail("Between point 19 and point 20, expected segment P19->P20, got %s!" % scene.timeline_segment_label)
		return
	scene._evaluate_timeline(scene.point_20.time_sec + 5.0) # past the last point
	if scene.timeline_segment_label != "P20_HOLD":
		_fail("Past the last point's time, expected P20_HOLD, got %s!" % scene.timeline_segment_label)
		return
	print("[TEST PASS] Correct neighboring points/segments are selected across early, mid, P10->P11, P19->P20, and past-the-end music positions.")

	# --------------------------------------------------------------------------
	# 6-8. Continuous properties (speed/curve/twist) interpolate correctly.
	# Uses the exact example from the spec: point A time=40 speed=200, point B
	# time=50 speed=800 -> at 45s (frac=0.5), smoothstep(0.5)=0.5 exactly, so
	# the expected value is precisely the midpoint.
	# --------------------------------------------------------------------------
	print("\n--- TEST 6-8: CONTINUOUS INTERPOLATION (SPEED/CURVE/TWIST) ---")
	scene.point_03.time_sec = 40.0
	scene.point_03.travel_speed = 200.0
	scene.point_03.curve_amount = -0.2
	scene.point_03.twist_amount = 0.0
	scene.point_04.time_sec = 50.0
	scene.point_04.travel_speed = 800.0
	scene.point_04.curve_amount = 0.4
	scene.point_04.twist_amount = 0.06
	scene._build_timeline()
	if not scene.timeline_valid_order:
		_fail("Setup invalid: timeline order broken while setting up interpolation test!")
		return
	scene._evaluate_timeline(45.0)
	if absf(scene.timeline_target_speed - 500.0) > 0.5:
		_fail("At the exact midpoint (45s between 40s/200 and 50s/800), expected speed ~500.0, got %.2f!" % scene.timeline_target_speed)
		return
	var expected_curve = lerpf(-0.2, 0.4, 0.5)
	if absf(scene.timeline_target_curve - expected_curve) > 0.01:
		_fail("At the midpoint, expected curve ~%.3f, got %.3f!" % [expected_curve, scene.timeline_target_curve])
		return
	var expected_twist = lerpf(0.0, 0.06, 0.5)
	if absf(scene.timeline_target_twist - expected_twist) > 0.01:
		_fail("At the midpoint, expected twist ~%.3f, got %.3f!" % [expected_twist, scene.timeline_target_twist])
		return
	print("[TEST PASS] Speed/curve/twist all interpolate correctly (midpoint speed=%.1f, curve=%.3f, twist=%.3f)." % [scene.timeline_target_speed, scene.timeline_target_curve, scene.timeline_target_twist])

	# --------------------------------------------------------------------------
	# 9. Discrete segment state (structure_intensity, papilla) changes exactly
	# at the point's timestamp, using SEGMENT semantics (point N holds until N+1).
	# --------------------------------------------------------------------------
	print("\n--- TEST 9: DISCRETE SEGMENT STATE CHANGES AT THE CORRECT TIMESTAMP ---")
	scene.point_03.structure_intensity = FortressTimelinePoint.StructureIntensity.LOW
	scene.point_03.papilla = false
	scene.point_04.structure_intensity = FortressTimelinePoint.StructureIntensity.HIGH
	scene.point_04.papilla = true
	scene._build_timeline()
	scene._evaluate_timeline(49.999) # just before point 04's timestamp -- still point 03's segment
	if scene.timeline_structure_intensity != FortressTimelinePoint.StructureIntensity.LOW or scene.timeline_papilla != false:
		_fail("Just before point 04's timestamp, discrete state should still be point 03's segment (LOW/false)!")
		return
	scene._evaluate_timeline(50.0) # exactly at point 04's timestamp -- now point 04's segment
	if scene.timeline_structure_intensity != FortressTimelinePoint.StructureIntensity.HIGH or scene.timeline_papilla != true:
		_fail("At/after point 04's timestamp, discrete state should be point 04's segment (HIGH/true)!")
		return
	print("[TEST PASS] Discrete structure_intensity/papilla change exactly at the point's own timestamp (segment semantics: point N holds from N until N+1).")

	# --------------------------------------------------------------------------
	# 10. Restart resets timeline evaluation (no accumulated state).
	# --------------------------------------------------------------------------
	print("\n--- TEST 10: RESTART RESETS TIMELINE EVALUATION ---")
	scene._evaluate_timeline(45.0) # mid-timeline
	if scene.timeline_segment_label == "P01":
		_fail("Setup invalid: expected to NOT be on segment P01 before simulating a restart!")
		return
	if scene.music_player:
		scene.music_player.play(0.0) # matches [R]/_ready's reset behavior
	scene._build_timeline()
	scene._process(0.016) # re-evaluates from the (now ~0) music position
	# A few ms after t=0 we're legitimately already interpolating INTO the
	# P01->P02 segment (that's correct continuous behavior, not stale state);
	# what matters is it's NOT still parked on some LATER segment/value.
	if scene.timeline_segment_label != "P01" and scene.timeline_segment_label != "P01->P02":
		_fail("After restart, timeline should be at/just past Point 01, got segment %s!" % scene.timeline_segment_label)
		return
	if absf(scene.timeline_target_speed - scene.point_01.travel_speed) > 5.0:
		_fail("After restart, timeline speed target (%.2f) should be back near Point 01's authored value (%.2f), not left at the pre-restart mid-timeline value!" % [scene.timeline_target_speed, scene.point_01.travel_speed])
		return
	print("[TEST PASS] Restart returns timeline evaluation to Point 01 with no accumulated state (segment=%s, speed=%.2f ~= point_01's %.2f)." % [scene.timeline_segment_label, scene.timeline_target_speed, scene.point_01.travel_speed])

	# --------------------------------------------------------------------------
	# 11. Invalid point ordering warns safely (no crash).
	# --------------------------------------------------------------------------
	print("\n--- TEST 11: INVALID POINT ORDER WARNS SAFELY ---")
	scene.point_05.time_sec = -50.0 # forces disorder (point_04 is 50.0)
	scene._build_timeline() # must not crash
	if scene.timeline_valid_order:
		_fail("Deliberately broken order (point_05 before point_04) was not detected!")
		return
	scene._evaluate_timeline(45.0) # must not crash even though order is invalid
	if scene.timeline_segment_label != "INVALID":
		_fail("With invalid order, timeline_segment_label should read INVALID, got %s!" % scene.timeline_segment_label)
		return
	print("[TEST PASS] Invalid point order is detected, warned, and evaluated safely without crashing (no silent reordering).")
	scene.point_05.time_sec = 72.25 # restore
	scene._build_timeline()
	if not scene.timeline_valid_order:
		_fail("Timeline did not become valid again after restoring point_05's timestamp!")
		return

	# --------------------------------------------------------------------------
	# 12. Structural readability gate remains active (curve/twist still block spawn).
	# --------------------------------------------------------------------------
	print("\n--- TEST 12: STRUCTURAL READABILITY GATE REMAINS ACTIVE ---")
	scene.debug_force_curve_dir = -1
	scene.debug_force_twist_amount = FortressStage.DEBUG_TWIST_NONE
	for i in range(30):
		scene._process(0.05)
	if scene.are_structural_setpieces_allowed():
		_fail("Structural setpieces should be BLOCKED while curve is bent, even with the authored timeline active!")
		return
	scene.debug_force_curve_dir = FortressStage.DEBUG_CURVE_NONE
	scene.debug_force_twist_amount = 1.6 # strong twist, also unreadable
	for i in range(30):
		scene._process(0.05)
	if scene.are_structural_setpieces_allowed():
		_fail("Structural setpieces should be BLOCKED while twist is strong (unreadable), same as curve!")
		return
	scene.debug_force_twist_amount = FortressStage.DEBUG_TWIST_NONE
	scene.debug_force_curve_dir = 0 # force straight to clear
	for i in range(40):
		scene._process(0.05)
	if not scene.are_structural_setpieces_allowed():
		_fail("Structural setpieces should be ALLOWED once curve/twist are back near 0!")
		return
	print("[TEST PASS] Structural readability gate remains active for both curve and (now-authored) twist.")
	scene.debug_force_curve_dir = FortressStage.DEBUG_CURVE_NONE

	# --------------------------------------------------------------------------
	# 13. Debug override still has priority (speed, curve, and twist).
	# --------------------------------------------------------------------------
	print("\n--- TEST 13: DEBUG OVERRIDE STILL HAS HIGHEST PRIORITY ---")
	scene.debug_force_travel_speed = 999.0
	scene.debug_force_curve_dir = 1
	scene.debug_force_twist_amount = 0.06
	scene._process(0.016)
	if scene.current_travel_speed != 999.0:
		_fail("Debug speed override did not take priority over the authored timeline (got %.2f)!" % scene.current_travel_speed)
		return
	for i in range(40):
		scene._process(0.05)
	if absf(scene.curve_current_amount - FortressStage.CURVE_TARGET_AMOUNT) > 0.02:
		_fail("Debug curve override did not take priority over the authored timeline (curve=%.4f)!" % scene.curve_current_amount)
		return
	if absf(scene.twist_current_amount - 0.06) > 0.02:
		_fail("Debug twist override did not take priority over the authored timeline (twist=%.4f)!" % scene.twist_current_amount)
		return
	print("[TEST PASS] Debug overrides (speed/curve/twist) all still take priority over the authored timeline.")
	scene.debug_force_travel_speed = -1.0
	scene.debug_force_curve_dir = FortressStage.DEBUG_CURVE_NONE
	scene.debug_force_twist_amount = FortressStage.DEBUG_TWIST_NONE

	# --------------------------------------------------------------------------
	# 14. Physical structure speeds unchanged regardless of timeline authoring.
	# --------------------------------------------------------------------------
	print("\n--- TEST 14: PHYSICAL STRUCTURE SPEEDS UNCHANGED ---")
	if FortressStage.HAZARD_SETPIECE_SPEED != 160.0:
		_fail("Physical HAZARD_SETPIECE_SPEED changed! Expected 160.0, got %.1f." % FortressStage.HAZARD_SETPIECE_SPEED)
		return
	if FortressStage.DIAGONAL_X_SPEED != 60.0:
		_fail("Physical DIAGONAL_X_SPEED changed! Expected 60.0, got %.1f." % FortressStage.DIAGONAL_X_SPEED)
		return
	if FortressStage.ARMED_SETPIECE_SPEED != 60.0:
		_fail("Physical ARMED_SETPIECE_SPEED changed! Expected 60.0, got %.1f." % FortressStage.ARMED_SETPIECE_SPEED)
		return
	print("[TEST PASS] Physical V/H (160), X (60), and ARMED (60) structure speeds remain unchanged.")

	# --------------------------------------------------------------------------
	# 15. Engine.time_scale unchanged.
	# --------------------------------------------------------------------------
	print("\n--- TEST 15: ENGINE.TIME_SCALE UNCHANGED ---")
	if not is_equal_approx(Engine.time_scale, 1.0):
		_fail("Engine.time_scale was modified! Expected 1.0, got %.4f." % Engine.time_scale)
		return
	print("[TEST PASS] Engine.time_scale remains 1.0.")

	# --------------------------------------------------------------------------
	# 16. Shader travel authority unchanged: d=0.0, p.z-=travel_z_offset,
	# q.z+=t, travel_z_offset monotonic, no wrap.
	# --------------------------------------------------------------------------
	print("\n--- TEST 16: SHADER TRAVEL AUTHORITY UNCHANGED ---")
	var shader_file = FileAccess.open(SHADER_PATH, FileAccess.READ)
	if not shader_file:
		_fail("Could not open shader source at %s!" % SHADER_PATH)
		return
	var shader_text = shader_file.get_as_text()
	shader_file.close()
	if not shader_text.contains("float t = 0.0;"):
		_fail("Shader no longer seeds its march accumulator `t` at 0.0!")
		return
	if not shader_text.contains("z_pat = local_z - travel_z_offset"):
		_fail("Shader no longer derives scrolling pattern space from local tunnel distance minus travel_z_offset!")
		return
	if not shader_text.contains("tunnel_local_space(p, local_cross, local_z)"):
		_fail("Shader no longer derives geometry and material coordinates from the shared curved local frame!")
		return
	if not shader_text.contains("CRAWL_DENSITY"):
		_fail("Shader no longer carries an ambient crawl term!")
		return
	print("[TEST PASS] Shader seeds its march at 0.0, derives pattern travel from local_z, shares the curved local frame, and keeps the ambient crawl term.")

	scene.debug_force_travel_speed = FortressStage.TRAVEL_SPEED_CRUISE
	var offset_a = scene.travel_z_offset
	for i in range(40):
		scene._process(0.05)
	var offset_b = scene.travel_z_offset
	if offset_b <= offset_a:
		_fail("travel_z_offset did not keep increasing monotonically!")
		return
	for i in range(400): # 20s -- well past the old 9.0 wrap period
		scene._process(0.05)
	var offset_c = scene.travel_z_offset
	if offset_c < offset_b or offset_c < 9.0:
		_fail("travel_z_offset appears wrapped/reset -- no wrap should exist!")
		return
	print("[TEST PASS] travel_z_offset remains monotonic with no wrap reintroduced (grew to %.2f)." % offset_c)
	scene.debug_force_travel_speed = -1.0

	print("\n========================================================")
	print("ALL FORTRESS CUT 0Y (AUTHORED MUSIC TIMELINE FOUNDATION) TESTS PASSED.")
	print("========================================================")
	quit(0)
