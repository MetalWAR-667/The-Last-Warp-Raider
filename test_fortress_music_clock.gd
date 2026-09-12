extends SceneTree

# ==============================================================================
# AUTOMATED VALIDATION TEST: FORTRESS CUT 0Z.3 — MUSIC TIME AUTHORING CLARITY + END HOLD
# ==============================================================================
# CUT 0Z.2 found that the Fortress track's real duration (233.51s) is shorter
# than several of Metal's authored timeline points, and that once playback
# naturally ends (loop_mode LOOP_DISABLED), the perceived clock used to snap
# back to 0.0 instead of holding at the track's end. This suite proves the
# fix: _current_music_pos() holds at stream length after a natural end, an
# explicit [R]-style restart still resets to 0, MM:SS.xx display formatting
# is correct, and FortressTimelinePoint.time_sec / _evaluate_timeline remain
# pure seconds throughout (no reinterpretation).

const FortressStage = preload("res://src/fortress_stage.gd")

func _fail(msg: String) -> void:
	push_error("[TEST FAIL] %s" % msg)
	quit(1)

func _init() -> void:
	print("[TEST] Initializing Fortress Cut 0Z.3 Music Clock Test...")

	var scene_res = load("res://src/fortress_stage.tscn")
	var scene = scene_res.instantiate() as FortressStage
	root.add_child(scene)
	await process_frame
	await process_frame

	var stream_len: float = scene.music_player.stream.get_length()

	# --------------------------------------------------------------------------
	# 1. Natural end HOLDS at stream length (not 0.0).
	# --------------------------------------------------------------------------
	print("\n--- TEST 1: NATURAL END HOLDS AT STREAM LENGTH ---")
	scene.music_player.seek(stream_len - 1.5)
	var reached_end = false
	var saw_hold_after_stop = false
	for i in range(150): # up to ~3s of real time, comfortably crossing the natural end
		scene._process(1.0 / 60.0)
		OS.delay_msec(20)
		var mp = scene._current_music_pos()
		if not scene.music_player.playing:
			reached_end = true
			if absf(mp - stream_len) > 0.01:
				_fail("After the track stopped playing, music_pos (%.4f) should HOLD at stream_len (%.4f), not drift/reset!" % [mp, stream_len])
				return
			saw_hold_after_stop = true
	if not reached_end:
		_fail("Setup invalid: never observed the track stop playing naturally within the test window!")
		return
	if not saw_hold_after_stop:
		_fail("Never actually confirmed the hold value after the track stopped!")
		return
	# Confirm it keeps holding (not a one-frame fluke) with a few more steps.
	for i in range(10):
		scene._process(1.0 / 60.0)
		if absf(scene._current_music_pos() - stream_len) > 0.01:
			_fail("music_pos drifted away from stream_len (%.4f) on a later frame -- got %.4f!" % [stream_len, scene._current_music_pos()])
			return
	print("[TEST PASS] music_pos holds exactly at stream_len (%.4f) after the track finishes naturally, across multiple frames." % stream_len)

	# --------------------------------------------------------------------------
	# 2. Explicit [R]-style restart still resets music/timeline to 0.
	# --------------------------------------------------------------------------
	print("\n--- TEST 2: EXPLICIT RESTART RETURNS TO 0 ---")
	scene._build_timeline() # mirrors the [R] handler's own call sequence
	scene.music_player.play(0.0)
	scene._process(1.0 / 60.0)
	var mp_after_restart = scene._current_music_pos()
	if mp_after_restart > 1.0:
		_fail("After an explicit restart, music_pos should be back near 0, got %.4f!" % mp_after_restart)
		return
	if not scene.music_player.playing:
		_fail("After an explicit restart, music_player should be playing again!")
		return
	if scene.timeline_segment_label != "P01" and scene.timeline_segment_label != "P01->P02":
		_fail("After restart, timeline should be at/just past Point 01, got segment %s!" % scene.timeline_segment_label)
		return
	print("[TEST PASS] Explicit restart (mirroring [R]) resets music_pos to ~0 and playing=true, independent of the end-hold fix.")

	# --------------------------------------------------------------------------
	# 3. MM:SS.xx formatting correct at 60 / 120 / 190 / 210 / 233.51 (the
	#    exact values from the authoring-contract examples).
	# --------------------------------------------------------------------------
	print("\n--- TEST 3: MM:SS.xx FORMATTING ---")
	var cases = {
		60.0: "01:00.00",
		120.0: "02:00.00",
		190.0: "03:10.00",
		210.0: "03:30.00",
		233.51: "03:53.51",
		0.0: "00:00.00",
		190.24: "03:10.24",
	}
	for raw in cases:
		var expected = cases[raw]
		var got = scene._format_mmss(raw)
		if got != expected:
			_fail("_format_mmss(%.2f) expected '%s', got '%s'!" % [raw, expected, got])
			return
	print("[TEST PASS] MM:SS.xx formatting correct at all authoring-contract example values (60/120/190/210/233.51/etc).")

	# --------------------------------------------------------------------------
	# 4. Timeline evaluation still consumes raw seconds -- time_sec is NEVER
	#    reinterpreted as MM:SS, and _format_mmss never feeds back into
	#    authoring/evaluation.
	# --------------------------------------------------------------------------
	print("\n--- TEST 4: TIMELINE EVALUATION STILL CONSUMES RAW SECONDS ---")
	var saved_p1 = scene.point_01.time_sec
	var saved_p2 = scene.point_02.time_sec
	var later_points = [scene.point_03, scene.point_04, scene.point_05, scene.point_06,
		scene.point_07, scene.point_08, scene.point_09, scene.point_10,
		scene.point_11, scene.point_12, scene.point_13, scene.point_14, scene.point_15,
		scene.point_16, scene.point_17, scene.point_18, scene.point_19, scene.point_20]
	var saved_later_times = []
	for p in later_points:
		saved_later_times.append(p.time_sec)
	scene.point_01.time_sec = 0.0
	scene.point_02.time_sec = 190.0 # 3:10 per the authoring contract -- must be compared as plain 190.0, not "3.10"
	for i in range(later_points.size()):
		later_points[i].time_sec = 190.0 + 10.0 * float(i + 1) # keep points 3-20 safely out of the way
	scene._build_timeline()
	scene._evaluate_timeline(189.999)
	if scene.timeline_segment_label != "P01->P02":
		_fail("At t=189.999 (raw seconds), expected segment P01->P02, got %s!" % scene.timeline_segment_label)
		return
	scene._evaluate_timeline(190.0)
	if scene.timeline_segment_label == "P01->P02":
		_fail("At t=190.0 (raw seconds), should have crossed into point_02's segment, still reads P01->P02!")
		return
	# Sanity-check it did NOT interpret 190.0 as some MM:SS-derived value
	# (e.g. 1:90 or 190 minutes) -- confirm the segment boundary crossed
	# exactly at the plain float 190.0, nothing else.
	scene._evaluate_timeline(189.5)
	if scene.timeline_segment_label != "P01->P02":
		_fail("At t=189.5, expected still P01->P02 (before the plain-seconds boundary at 190.0), got %s!" % scene.timeline_segment_label)
		return
	scene.point_01.time_sec = saved_p1
	scene.point_02.time_sec = saved_p2
	for i in range(later_points.size()):
		later_points[i].time_sec = saved_later_times[i]
	scene._build_timeline()
	print("[TEST PASS] _evaluate_timeline/time_sec comparisons operate on plain raw seconds -- no MM:SS reinterpretation anywhere in the resolution path.")

	print("\n========================================================")
	print("ALL FORTRESS CUT 0Z.3 (MUSIC TIME AUTHORING CLARITY + END HOLD) TESTS PASSED.")
	print("========================================================")
	quit(0)
