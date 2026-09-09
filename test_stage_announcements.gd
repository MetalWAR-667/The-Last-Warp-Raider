extends SceneTree

# STAGE ANNOUNCEMENTS POLISH I
# Verifies narrative Stage titles, one-shot SAM voice triggering on Stage
# entry, and the purple structural announcement language, without asserting
# brittle exact color/pixel tuning values.

func _init() -> void:
	print("[TEST] Starting Stage Announcements Polish I Test...")

	var arena_scene = load("res://src/greybox_arena.tscn")
	if not arena_scene:
		push_error("[TEST FAIL] Could not load greybox_arena.tscn")
		quit(1)
		return

	var arena = arena_scene.instantiate()
	arena.intro_enabled = false
	root.add_child(arena)

	await process_frame
	await process_frame

	var stage_label: Label = arena.get_node_or_null("CanvasLayer/StageLabel")
	var wave_label: Label = arena.get_node_or_null("CanvasLayer/WaveLabel")
	var banner_label: Label = arena.get_node_or_null("CanvasLayer/BannerLabel")
	var audio_player: AudioStreamPlayer = arena.get_node_or_null("HeroAudioPlayer")

	if not stage_label or not wave_label or not banner_label or not audio_player:
		push_error("[TEST FAIL] Required HUD/audio nodes missing on greybox_arena")
		quit(1)
		return

	# =========================================================================
	# TEST 1: STAGE 1 -- TITLE + SAM VOICE (ONCE)
	# =========================================================================
	print("\n--- TEST 1: STAGE 1 TITLE + give_back_my_beer.wav ---")
	arena._start_stage(arena.StageID.STAGE_1_DEEP_SPACE)
	arena._process_hud_text()

	if stage_label.text != "STAGE 1\nGIVE BACK MY BEER":
		push_error("[TEST FAIL] Stage 1 title mismatch: %s" % stage_label.text)
		quit(1)
		return
	if audio_player.stream != arena.sound_give_back_my_beer:
		push_error("[TEST FAIL] Stage 1 entry did not trigger give_back_my_beer.wav")
		quit(1)
		return
	print("[TEST PASS] Stage 1 title + one-shot SAM voice verified.")

	# Retrigger safety: repeated HUD text processing must not replay the line.
	audio_player.stream = null
	for i in range(5):
		arena._process_hud_text()
	if audio_player.stream != null:
		push_error("[TEST FAIL] _process_hud_text() retriggered Stage voice audio")
		quit(1)
		return
	print("[TEST PASS] HUD text refresh does not retrigger stage voice.")

	# =========================================================================
	# TEST 2: STAGE 2 -- TITLE + SINGLE SAM LINE
	# =========================================================================
	print("\n--- TEST 2: STAGE 2 TITLE + where_is_my_beer.wav ---")
	arena._start_stage(arena.StageID.STAGE_2_PLANETARY_APPROACH)
	arena._process_hud_text()

	if stage_label.text != "STAGE 2\nAPPROACH TO GEOMETRIC BASTARDS H.Q.":
		push_error("[TEST FAIL] Stage 2 title mismatch: %s" % stage_label.text)
		quit(1)
		return
	if audio_player.stream != arena.sound_where_is_my_beer:
		push_error("[TEST FAIL] Stage 2 entry did not trigger where_is_my_beer.wav")
		quit(1)
		return
	print("[TEST PASS] Stage 2 title + single SAM voice (where_is_my_beer.wav) verified.")

	# =========================================================================
	# TEST 3: STAGE 3 -- TITLE + SAM VOICE (ONCE)
	# =========================================================================
	print("\n--- TEST 3: STAGE 3 TITLE + heres_sam.wav ---")
	arena._start_stage(arena.StageID.STAGE_3_HYPERSPACE)
	arena._process_hud_text()

	if stage_label.text != "STAGE 3\nKNOCK KNOCK":
		push_error("[TEST FAIL] Stage 3 title mismatch: %s" % stage_label.text)
		quit(1)
		return
	if audio_player.stream != arena.sound_heres_sam:
		push_error("[TEST FAIL] Stage 3 entry did not trigger heres_sam.wav")
		quit(1)
		return
	print("[TEST PASS] Stage 3 title + one-shot SAM voice verified.")

	# =========================================================================
	# TEST 4: STRUCTURAL PURPLE LANGUAGE + WAVE NUMBERING UNCHANGED
	# =========================================================================
	print("\n--- TEST 4: STRUCTURAL PURPLE PRESENTATION + WAVE NUMBERING ---")
	# Modulate now breathes (brightness pulses ~0.92-1.0x STRUCTURAL_PURPLE),
	# so check the color family/ratio rather than an exact snapshot value.
	var ref = arena.STRUCTURAL_PURPLE
	if not _is_breathing_structural_purple(stage_label.modulate, ref):
		push_error("[TEST FAIL] StageLabel is not using the structural purple language: %s" % stage_label.modulate)
		quit(1)
		return
	if not _is_breathing_structural_purple(wave_label.modulate, ref):
		push_error("[TEST FAIL] WaveLabel is not using the structural purple language: %s" % wave_label.modulate)
		quit(1)
		return
	if not wave_label.text.begins_with("WAVE 1 / 4"):
		push_error("[TEST FAIL] Wave numbering changed unexpectedly: %s" % wave_label.text)
		quit(1)
		return
	print("[TEST PASS] Structural purple language + unchanged Wave numbering verified.")

	# =========================================================================
	# TEST 5: STAGE PROGRESSION UNCHANGED (SANITY)
	# =========================================================================
	print("\n--- TEST 5: STAGE PROGRESSION SANITY ---")
	if arena.current_stage != arena.StageID.STAGE_3_HYPERSPACE:
		push_error("[TEST FAIL] current_stage did not remain STAGE_3_HYPERSPACE after entry")
		quit(1)
		return
	print("[TEST PASS] Stage progression unaffected by announcement changes.")

	print("\n========================================================")
	print("ALL STAGE ANNOUNCEMENTS POLISH I TESTS PASSED CLEANLY.")
	print("========================================================")
	quit(0)

# Structural HUD text now breathes (brightness pulses ~0.92-1.0x), so verify
# the modulate is still clearly the STRUCTURAL_PURPLE color family rather
# than pinning an exact time-dependent snapshot value.
func _is_breathing_structural_purple(actual: Color, reference: Color) -> bool:
	for i in range(3):
		var ratio = actual[i] / reference[i] if reference[i] != 0.0 else 1.0
		if ratio < 0.85 or ratio > 1.05:
			return false
	return true
