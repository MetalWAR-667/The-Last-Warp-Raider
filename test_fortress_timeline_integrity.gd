extends SceneTree

# ==============================================================================
# AUTOMATED VALIDATION TEST: FORTRESS CUT 0Y.1 — TIMELINE RESOURCE INTEGRITY FIX
# ==============================================================================
# Regression cut: Godot reported "Invalid custom type script UID:
# uid://cplne45eplrih. Removing." and the Inspector showed Point 03..Point 10
# as <empty>. Root cause was a stale .godot/uid_cache.bin that predated
# fortress_timeline_point.gd's creation, so the editor could not resolve the
# script class for any point not already literally embedded in the .tscn.
# Fixed by (a) forcing a full project rescan to rebuild the UID cache, and
# (b) literally embedding all 10 point resources in fortress_stage.tscn so the
# Inspector never again depends on invisible script-default resolution.
# This suite proves the fix and hardens _build_timeline() against ever
# crashing on a null/wrong-type slot again.
# ==============================================================================

const FortressStage = preload("res://src/fortress_stage.gd")
const FortressTimelinePoint = preload("res://src/fortress_timeline_point.gd")

func _fail(msg: String) -> void:
	push_error("[TEST FAIL] %s" % msg)
	quit(1)

func _load_scene() -> FortressStage:
	var scene_res = load("res://src/fortress_stage.tscn")
	var scene = scene_res.instantiate() as FortressStage
	root.add_child(scene)
	return scene

func _init() -> void:
	print("[TEST] Initializing Fortress Cut 0Y.1 Timeline Resource Integrity Test...")

	var scene = _load_scene()
	await process_frame
	await process_frame

	# --------------------------------------------------------------------------
	# 1. All 10 scene slots are non-null.
	# --------------------------------------------------------------------------
	print("\n--- TEST 1: ALL 20 SCENE SLOTS NON-NULL ---")
	var names = ["point_01","point_02","point_03","point_04","point_05",
		"point_06","point_07","point_08","point_09","point_10",
		"point_11","point_12","point_13","point_14","point_15",
		"point_16","point_17","point_18","point_19","point_20"]
	var all_points = []
	for n in names:
		var p = scene.get(n)
		if p == null:
			_fail("%s is NULL — Inspector slot would show <empty>!" % n)
			return
		all_points.append(p)
	print("[TEST PASS] All 20 point_0N slots are non-null.")

	# --------------------------------------------------------------------------
	# 2. All 10 resources have the expected script/type.
	# --------------------------------------------------------------------------
	print("\n--- TEST 2: ALL 20 RESOURCES ARE FortressTimelinePoint ---")
	for i in range(all_points.size()):
		if not is_instance_of(all_points[i], FortressTimelinePoint):
			_fail("%s is not a FortressTimelinePoint (got %s)!" % [names[i], all_points[i]])
			return
	print("[TEST PASS] All 20 resources are genuine FortressTimelinePoint instances.")

	# --------------------------------------------------------------------------
	# 3. Resource script UID resolves successfully / no "Invalid custom type
	#    script UID" failure mode. Proven positively: a UID resolution failure
	#    is exactly what previously left slots null/wrong-typed, which TEST 1
	#    and TEST 2 above already rule out on this fresh load.
	# --------------------------------------------------------------------------
	print("\n--- TEST 3: SCRIPT UID RESOLUTION (no 'Invalid custom type script UID') ---")
	var uid_file = "res://src/fortress_timeline_point.gd.uid"
	if not FileAccess.file_exists(uid_file):
		_fail("Missing UID sidecar file %s!" % uid_file)
		return
	var script_res = load("res://src/fortress_timeline_point.gd")
	if script_res == null:
		_fail("fortress_timeline_point.gd failed to load!")
		return
	print("[TEST PASS] Script UID sidecar present and script loads; all 20 points resolved as the correct type above.")

	# --------------------------------------------------------------------------
	# 4. timeline_valid_order == true with bootstrap values.
	# --------------------------------------------------------------------------
	print("\n--- TEST 4: TIMELINE VALID WITH BOOTSTRAP VALUES ---")
	scene._build_timeline()
	if not scene.timeline_valid_order:
		_fail("timeline_valid_order should be true with bootstrap values, reason=%s!" % scene.timeline_invalid_reason)
		return
	if scene.timeline_invalid_reason != "":
		_fail("timeline_invalid_reason should be empty when valid, got '%s'!" % scene.timeline_invalid_reason)
		return
	if scene.timeline_points.size() != 20:
		_fail("timeline_points should have exactly 20 entries, got %d!" % scene.timeline_points.size())
		return
	print("[TEST PASS] timeline_valid_order == true, timeline_points has 20 entries.")

	# --------------------------------------------------------------------------
	# 5. Point 02 Papilla becomes active at >= 10 sec. Point_01/point_02 are
	#    Metal's own live-tuned Inspector values and are expected to keep
	#    changing during authoring (by ear, mid-session) -- so this test
	#    temporarily forces a known, controlled pair of values on the IN-MEMORY
	#    scene instance only (never written back to fortress_stage.tscn) and
	#    restores Metal's real values afterward, rather than asserting the
	#    live Inspector content directly.
	# --------------------------------------------------------------------------
	print("\n--- TEST 5: P02 PAPILLA ACTIVE AT >= 10 SEC ---")
	var saved_p1_time = scene.point_01.time_sec
	var saved_p1_papilla = scene.point_01.papilla
	var saved_p2_time = scene.point_02.time_sec
	var saved_p2_papilla = scene.point_02.papilla
	scene.point_01.time_sec = 0.0
	scene.point_01.papilla = false
	scene.point_02.time_sec = 10.0
	scene.point_02.papilla = true
	scene._build_timeline()
	scene._evaluate_timeline(9.999)
	if scene.timeline_papilla:
		_fail("PAPILLA should still be false just before 10 sec!")
		return
	scene._evaluate_timeline(10.0)
	if not scene.timeline_papilla:
		_fail("PAPILLA should become true at exactly 10 sec (Point 02's segment)!")
		return
	if scene.timeline_segment_label != "P02->P03":
		_fail("Expected segment label 'P02->P03' at t=10.0, got '%s'!" % scene.timeline_segment_label)
		return
	print("[TEST PASS] PAPILLA flips to true and segment reports 'P02->P03' exactly at 10 sec.")

	# --------------------------------------------------------------------------
	# 6. Restarting preserves correct timeline evaluation (simulated [R] reset:
	#    rebuild + re-evaluate from t=0 behaves identically, no leftover state).
	#    Still using the controlled values from TEST 5.
	# --------------------------------------------------------------------------
	print("\n--- TEST 6: RESTART PRESERVES CORRECT TIMELINE EVALUATION ---")
	scene._build_timeline()
	scene._evaluate_timeline(0.0)
	if scene.timeline_segment_label != "P01" and scene.timeline_segment_label != "P01->P02":
		_fail("Expected 'P01' or 'P01->P02' immediately after restart, got '%s'!" % scene.timeline_segment_label)
		return
	if scene.timeline_papilla:
		_fail("PAPILLA should be false immediately after restart (Point 01's segment)!")
		return
	scene._evaluate_timeline(10.0)
	if not scene.timeline_papilla or scene.timeline_segment_label != "P02->P03":
		_fail("Restart's second evaluation should reproduce the same 10-sec PAPILLA/segment result!")
		return
	# Restore Metal's real live values before continuing to the next tests.
	scene.point_01.time_sec = saved_p1_time
	scene.point_01.papilla = saved_p1_papilla
	scene.point_02.time_sec = saved_p2_time
	scene.point_02.papilla = saved_p2_papilla
	scene._build_timeline()
	print("[TEST PASS] Restart (rebuild + re-evaluate) reproduces identical timeline behavior.")

	# --------------------------------------------------------------------------
	# 7. Scene reload preserves all 10 points (fresh instantiate from disk).
	# --------------------------------------------------------------------------
	print("\n--- TEST 7: SCENE RELOAD PRESERVES ALL 20 POINTS ---")
	var scene2 = _load_scene()
	await process_frame
	for n in names:
		var p = scene2.get(n)
		if p == null or not is_instance_of(p, FortressTimelinePoint):
			_fail("On reload, %s is missing or wrong type!" % n)
			return
	if not scene2.timeline_valid_order:
		_fail("On reload, timeline_valid_order should be true, reason=%s!" % scene2.timeline_invalid_reason)
		return
	print("[TEST PASS] A second, independent scene instantiation also resolves all 20 points correctly.")

	# --------------------------------------------------------------------------
	# 8. Defensive hardening: a null or wrong-type slot is reported, not a crash.
	# --------------------------------------------------------------------------
	print("\n--- TEST 8: DEFENSIVE HANDLING OF EMPTY / INVALID-RESOURCE SLOTS ---")
	if scene._classify_timeline_point(null) != "EMPTY":
		_fail("_classify_timeline_point(null) should return 'EMPTY'!")
		return
	if scene._classify_timeline_point(Resource.new()) != "INVALID_RESOURCE":
		_fail("_classify_timeline_point(Resource.new()) should return 'INVALID_RESOURCE'!")
		return
	if scene._classify_timeline_point(FortressTimelinePoint.new()) != "":
		_fail("_classify_timeline_point(FortressTimelinePoint.new()) should return '' (valid)!")
		return
	var saved_point_05 = scene2.point_05
	scene2.point_05 = null
	scene2._build_timeline()
	if scene2.timeline_valid_order:
		_fail("timeline_valid_order should be false after nulling point_05!")
		return
	if scene2.timeline_invalid_reason != "EMPTY POINT 05":
		_fail("Expected reason 'EMPTY POINT 05', got '%s'!" % scene2.timeline_invalid_reason)
		return
	# Confirm no crash: evaluating against the degraded state still returns safely.
	scene2._evaluate_timeline(50.0)
	if scene2.timeline_segment_label != "INVALID":
		_fail("Degraded timeline should report segment_label 'INVALID', got '%s'!" % scene2.timeline_segment_label)
		return
	scene2.point_05 = saved_point_05
	scene2._build_timeline()
	if not scene2.timeline_valid_order:
		_fail("Restoring point_05 should make the timeline valid again!")
		return
	print("[TEST PASS] Null/wrong-type slots are detected and reported without crashing; restoring the slot recovers validity.")

	# --------------------------------------------------------------------------
	# 9. CUT 0Z.1: Point 11..Point 20 are independently editable, exactly like
	#    Point 01..Point 10 -- same fields, same behavior, no special-casing.
	# --------------------------------------------------------------------------
	print("\n--- TEST 9: POINT 11..POINT 20 ARE INDEPENDENTLY EDITABLE ---")
	# Point 11's neighbors (point_10/point_12) are Metal's own live-authored
	# timestamps and keep shifting -- save point_11..point_20 as a whole and
	# temporarily re-space them from point_10's CURRENT time_sec so this test
	# never depends on wherever Metal currently has them.
	var saved_points_11_20_time = []
	var later_points = [scene2.point_11, scene2.point_12, scene2.point_13, scene2.point_14, scene2.point_15,
		scene2.point_16, scene2.point_17, scene2.point_18, scene2.point_19, scene2.point_20]
	for p in later_points:
		saved_points_11_20_time.append(p.time_sec)
	var base_t = scene2.point_10.time_sec
	for i in range(later_points.size()):
		later_points[i].time_sec = base_t + 10.0 * float(i + 1)
	var saved_p20_papilla = scene2.point_20.papilla
	scene2.point_11.travel_speed = 333.0
	scene2.point_11.curve_amount = 0.2
	scene2.point_11.twist_amount = 0.3
	scene2.point_11.structure_intensity = FortressTimelinePoint.StructureIntensity.HIGH
	scene2.point_11.papilla = true
	scene2.point_20.papilla = true
	scene2._build_timeline()
	if not scene2.timeline_valid_order:
		_fail("Setup invalid: editing point_11/point_20 should not break a valid order!")
		return
	if not is_equal_approx(scene2.point_11.time_sec, base_t + 10.0) or not is_equal_approx(scene2.point_11.travel_speed, 333.0) \
			or not is_equal_approx(scene2.point_11.curve_amount, 0.2) or not is_equal_approx(scene2.point_11.twist_amount, 0.3) \
			or scene2.point_11.structure_intensity != FortressTimelinePoint.StructureIntensity.HIGH or not scene2.point_11.papilla:
		_fail("Point 11's fields did not hold their independently-edited values!")
		return
	if not scene2.point_20.papilla:
		_fail("Point 20's papilla did not hold its independently-edited value!")
		return
	for i in range(later_points.size()):
		later_points[i].time_sec = saved_points_11_20_time[i]
	scene2.point_11.travel_speed = 120.0
	scene2.point_11.curve_amount = 0.0
	scene2.point_11.twist_amount = 0.0
	scene2.point_11.structure_intensity = FortressTimelinePoint.StructureIntensity.NORMAL
	scene2.point_11.papilla = false
	scene2.point_20.papilla = saved_p20_papilla
	scene2._build_timeline()
	print("[TEST PASS] Point 11..Point 20 expose and independently hold all 6 fields (time/speed/curve/twist/intensity/papilla), same as Point 01..10.")

	# --------------------------------------------------------------------------
	# 10. CUT 0Z.1: Point 01..Point 10's existing serialized identity in
	#    fortress_stage.tscn is untouched -- each still maps to its ORIGINAL
	#    SubResource id, proving this cut only ADDED point_11..point_20 rather
	#    than touching/reordering/recreating anything Metal already authored.
	# --------------------------------------------------------------------------
	print("\n--- TEST 10: POINT 01..POINT 10 SERIALIZED IDENTITY PRESERVED ---")
	var tscn_file = FileAccess.open("res://src/fortress_stage.tscn", FileAccess.READ)
	if not tscn_file:
		_fail("Could not open fortress_stage.tscn to verify Point 01-10 preservation!")
		return
	var tscn_text = tscn_file.get_as_text()
	tscn_file.close()
	var original_ids = {
		"point_01": "Resource_kyxbs", "point_02": "Resource_guafs", "point_03": "Resource_p03",
		"point_04": "Resource_p04", "point_05": "Resource_p05", "point_06": "Resource_p06",
		"point_07": "Resource_p07", "point_08": "Resource_p08", "point_09": "Resource_p09",
		"point_10": "Resource_p10",
	}
	for point_name in original_ids:
		var expected_line = '%s = SubResource("%s")' % [point_name, original_ids[point_name]]
		if not tscn_text.contains(expected_line):
			_fail("Point 01-10 serialized identity changed! Expected to still find '%s' in fortress_stage.tscn." % expected_line)
			return
	print("[TEST PASS] Point 01..Point 10 still map to their original, untouched SubResource ids -- Metal's authoring was not overwritten/reordered/recreated.")

	print("\n[TEST SUITE PASSED] ALL FORTRESS CUT 0Y.1 / 0Z.1 TIMELINE RESOURCE INTEGRITY TESTS PASSED.")
	quit(0)
