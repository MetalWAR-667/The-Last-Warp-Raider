extends SceneTree

func _init() -> void:
	print("[TEST] Starting Audio Flow Across Stages Test...")
	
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
	
	var music_player: AudioStreamPlayer = arena.music_player
	if not music_player:
		push_error("[TEST FAIL] MusicPlayer node missing in greybox_arena")
		quit(1)
		return
		
	var stage1_track = arena.music_stage_1
	var stage3_track = arena.music_stage_3
	
	if not stage1_track or not stage1_track.resource_path.ends_with("Wireframe Overdrive.ogg"):
		push_error("[TEST FAIL] Stage 1 track mismatch: %s" % (stage1_track.resource_path if stage1_track else "null"))
		quit(1)
		return
	if not stage3_track or not stage3_track.resource_path.ends_with("Wireframe Ascension.ogg"):
		push_error("[TEST FAIL] Stage 3 track mismatch: %s" % (stage3_track.resource_path if stage3_track else "null"))
		quit(1)
		return
		
	print("[TEST PASS] Preloads verified: Wireframe Overdrive.ogg and Wireframe Ascension.ogg.")
	
	if stage1_track is AudioStreamOggVorbis and not stage1_track.loop:
		push_error("[TEST FAIL] Stage 1 track loop must be true")
		quit(1)
		return
	if stage3_track is AudioStreamOggVorbis and not stage3_track.loop:
		push_error("[TEST FAIL] Stage 3 track loop must be true")
		quit(1)
		return
	print("[TEST PASS] Track loop properties verified (true).")

	# TEST 1: STAGE 1 ENTRY
	print("\n--- TEST 1: Stage 1 Music Entry ---")
	arena._start_stage(arena.StageID.STAGE_1_DEEP_SPACE)
	await process_frame
	
	if music_player.stream != stage1_track:
		push_error("[TEST FAIL] Expected Stage 1 music stream to be Wireframe Overdrive.ogg, got %s" % (music_player.stream.resource_path if music_player.stream else "null"))
		quit(1)
		return
	if not music_player.playing:
		push_error("[TEST FAIL] Music player should be playing in Stage 1")
		quit(1)
		return
	print("[TEST PASS] Stage 1 playing Wireframe Overdrive.ogg.")

	# TEST 2: HERO MOMENT 1
	print("\n--- TEST 2: Hero Moment 1 Transition ---")
	arena.current_stage = arena.StageID.STAGE_1_DEEP_SPACE
	arena.current_wave_idx = 3
	arena._on_wave_completed()
	await process_frame
	
	if arena.current_stage != arena.StageID.HERO_MOMENT_1_DESTINATION_REVEAL:
		push_error("[TEST FAIL] Expected HERO_MOMENT_1_DESTINATION_REVEAL state")
		quit(1)
		return
	if music_player.stream != stage1_track or not music_player.playing:
		push_error("[TEST FAIL] Stage 1 music stopped or changed during Hero Moment 1")
		quit(1)
		return
	print("[TEST PASS] Hero Moment 1 keeps playing Wireframe Overdrive.ogg continuously.")

	# TEST 3: STAGE 2 ENTRY
	print("\n--- TEST 3: Stage 2 Entry ---")
	arena._finish_hero_moment_1()
	await process_frame
	
	if arena.current_stage != arena.StageID.STAGE_2_PLANETARY_APPROACH:
		push_error("[TEST FAIL] Expected STAGE_2_PLANETARY_APPROACH state")
		quit(1)
		return
	if music_player.stream != stage1_track or not music_player.playing:
		push_error("[TEST FAIL] Stage 2 interrupted Wireframe Overdrive.ogg")
		quit(1)
		return
	print("[TEST PASS] Stage 2 continues playing Wireframe Overdrive.ogg seamlessly.")

	# TEST 4: HERO MOMENT 2 (WARP ENTRY)
	print("\n--- TEST 4: Hero Moment 2 Entry ---")
	arena.current_wave_idx = 3
	arena._on_wave_completed()
	await process_frame
	
	if arena.current_stage != arena.StageID.HERO_MOMENT_2_WARP_ENTRY:
		push_error("[TEST FAIL] Expected HERO_MOMENT_2_WARP_ENTRY state")
		quit(1)
		return
	if music_player.stream != stage3_track or not music_player.playing:
		push_error("[TEST FAIL] Hero Moment 2 did not start Wireframe Ascension.ogg")
		quit(1)
		return
	if absf(arena.hero_moment_timer - arena.hero_moment_2_duration) > 0.05 or absf(arena.hero_moment_2_duration - 8.0) > 0.01:
		push_error("[TEST FAIL] Hero Moment 2 duration mismatch: %f (expected 8.0)" % arena.hero_moment_timer)
		quit(1)
		return
	print("[TEST PASS] Hero Moment 2 correctly started Wireframe Ascension.ogg with 8.0s duration runway.")

	# TEST 5: STAGE 3 ENTRY
	print("\n--- TEST 5: Stage 3 Transition ---")
	arena.hero_moment_timer = 0.0
	arena._process_stage_and_wave_flow(0.016)
	await process_frame
	
	if arena.current_stage != arena.StageID.STAGE_3_HYPERSPACE:
		push_error("[TEST FAIL] Expected STAGE_3_HYPERSPACE state")
		quit(1)
		return
	if music_player.stream != stage3_track or not music_player.playing:
		push_error("[TEST FAIL] Stage 3 interrupted Wireframe Ascension.ogg")
		quit(1)
		return
	print("[TEST PASS] Stage 3 continues playing Wireframe Ascension.ogg continuously from Hero Moment 2.")

	# TEST 6: RESTART TO STAGE 1
	print("\n--- TEST 6: Reset to Stage 1 ---")
	arena._start_stage(arena.StageID.STAGE_1_DEEP_SPACE)
	await process_frame
	
	if music_player.stream != stage1_track or not music_player.playing:
		push_error("[TEST FAIL] Restart to Stage 1 failed to switch back to Wireframe Overdrive.ogg")
		quit(1)
		return
	print("[TEST PASS] Reset back to Stage 1 cleanly restarts Wireframe Overdrive.ogg.")
	
	print("\n========================================================")
	print("ALL AUDIO FLOW AND TRANSITION TESTS PASSED CLEANLY.")
	print("========================================================")
	quit(0)
