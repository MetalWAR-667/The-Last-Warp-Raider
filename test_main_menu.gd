extends SceneTree

func _init() -> void:
	print("[TEST] Starting Main Menu & MetalLabs Splash Unit & Integration Test...")
	
	# 1. Test Main Menu Scene directly
	var menu_scene = load("res://src/main_menu.tscn")
	if not menu_scene:
		push_error("[TEST FAIL] Could not load main_menu.tscn")
		quit(1)
		return
		
	var main_menu = menu_scene.instantiate()
	root.add_child(main_menu)
	await process_frame
	await process_frame
	
	# 2. Verify MetalLabs and Main Screen image assets resolve
	var metallabs_tex = ResourceLoader.load("res://assets/Textures/main_screen/metallabs_logo.png")
	if not metallabs_tex:
		push_error("[TEST FAIL] metallabs_logo.png failed to load")
		quit(1)
		return
	print("[TEST PASS] MetalLabs logo resolves: res://assets/Textures/main_screen/metallabs_logo.png")
	
	var main_logo_tex = ResourceLoader.load("res://assets/Textures/main_screen/logo.png")
	if not main_logo_tex:
		push_error("[TEST FAIL] main logo.png failed to load")
		quit(1)
		return
	print("[TEST PASS] Main Menu artwork resolves: res://assets/Textures/main_screen/logo.png")
	
	# 3. Verify Music asset resolves
	var music_track = main_menu.music_track
	if not music_track:
		push_error("[TEST FAIL] Main Menu music track failed to load")
		quit(1)
		return
	print("[TEST PASS] Main Menu music track resolves: %s" % music_track.resource_path)
	
	# 4. Start sequence -> verifies initial state is SPLASH
	main_menu.start_menu_sequence()
	await process_frame
	
	if main_menu.current_state != main_menu.MenuState.SPLASH:
		push_error("[TEST FAIL] Expected initial state SPLASH (1), got %d" % main_menu.current_state)
		quit(1)
		return
	if not main_menu.splash_layer.visible:
		push_error("[TEST FAIL] Splash layer should be visible at startup")
		quit(1)
		return
	if main_menu.menu_container.visible:
		push_error("[TEST FAIL] Menu options should NOT be visible during splash")
		quit(1)
		return
	if not main_menu.music_player.playing:
		push_error("[TEST FAIL] Music should start playing immediately with splash")
		quit(1)
		return
	print("[TEST PASS] Startup begins in MetalLabs splash with continuous music playing.")
	
	# 5. Process through splash up to 4.5s -> verify still in SPLASH and music playing continuously
	main_menu._process(4.5)
	if main_menu.current_state != main_menu.MenuState.SPLASH:
		push_error("[TEST FAIL] Should still be in SPLASH at t=4.5s")
		quit(1)
		return
	if not main_menu.music_player.playing:
		push_error("[TEST FAIL] Music stopped prematurely during splash")
		quit(1)
		return
	print("[TEST PASS] Splash holds logo and music through opening phrase.")
	
	# 6. Hit 5.0s mark -> ZASCA -> transitions to MENU_REVEAL
	main_menu._process(0.6) # t = 5.1s
	if main_menu.current_state != main_menu.MenuState.MENU_REVEAL and main_menu.current_state != main_menu.MenuState.MENU_ACTIVE:
		push_error("[TEST FAIL] At 5.0s musical hit, should transition to MENU_REVEAL, got %d" % main_menu.current_state)
		quit(1)
		return
	if main_menu.splash_layer.visible:
		push_error("[TEST FAIL] Splash layer should hide on menu reveal")
		quit(1)
		return
	if not main_menu.menu_container.visible:
		push_error("[TEST FAIL] Menu container should become visible on reveal")
		quit(1)
		return
	if not main_menu.music_player.playing:
		push_error("[TEST FAIL] Music should continue seamlessly through menu reveal without stopping")
		quit(1)
		return
	print("[TEST PASS] At 5.0s musical hit, Main Menu reveals smoothly with continuous music.")
	
	# Process past zoom/fade duration into MENU_ACTIVE
	main_menu._process(1.0)
	if main_menu.current_state != main_menu.MenuState.MENU_ACTIVE:
		push_error("[TEST FAIL] Expected MENU_ACTIVE state, got %d" % main_menu.current_state)
		quit(1)
		return
	print("[TEST PASS] Main Menu settled into active state.")
	
	# 7. Verify Menu Options and Default Selection
	if main_menu.start_option_label.text != "KICK IT TO START!":
		push_error("[TEST FAIL] Start option text mismatch: %s" % main_menu.start_option_label.text)
		quit(1)
		return
	if main_menu.high_score_option_label.text != "- HIGH SCORE -":
		push_error("[TEST FAIL] High Score option text mismatch: %s" % main_menu.high_score_option_label.text)
		quit(1)
		return
	if main_menu.window_option_label.text != "- FULL SCREEN / WINDOW -":
		push_error("[TEST FAIL] Window option text mismatch: %s" % main_menu.window_option_label.text)
		quit(1)
		return
	if main_menu.exit_option_label.text != "- SEE YA, IN THA SCENE! -":
		push_error("[TEST FAIL] Exit option text mismatch: %s" % main_menu.exit_option_label.text)
		quit(1)
		return
	if main_menu.selected_option != main_menu.MenuOption.START_GAME:
		push_error("[TEST FAIL] Default selected option should be START_GAME (0), got %d" % main_menu.selected_option)
		quit(1)
		return
	print("[TEST PASS] All 4 authoritative menu options verified (incl. HIGH SCORE cut), default is KICK IT TO START!.")

	# 8. Test Navigation (DOWN -> HIGH_SCORE -> TOGGLE_WINDOW -> EXIT -> START_GAME)
	main_menu._navigate_option(1)
	if main_menu.selected_option != main_menu.MenuOption.HIGH_SCORE:
		push_error("[TEST FAIL] Navigate DOWN expected HIGH_SCORE (1), got %d" % main_menu.selected_option)
		quit(1)
		return
	main_menu._navigate_option(1)
	if main_menu.selected_option != main_menu.MenuOption.TOGGLE_WINDOW:
		push_error("[TEST FAIL] Navigate DOWN expected TOGGLE_WINDOW (2), got %d" % main_menu.selected_option)
		quit(1)
		return
	main_menu._navigate_option(1)
	if main_menu.selected_option != main_menu.MenuOption.EXIT:
		push_error("[TEST FAIL] Navigate DOWN expected EXIT (3), got %d" % main_menu.selected_option)
		quit(1)
		return
	main_menu._navigate_option(1)
	if main_menu.selected_option != main_menu.MenuOption.START_GAME:
		push_error("[TEST FAIL] Wrap-around navigate DOWN expected START_GAME (0), got %d" % main_menu.selected_option)
		quit(1)
		return
	main_menu._navigate_option(-1)
	if main_menu.selected_option != main_menu.MenuOption.EXIT:
		push_error("[TEST FAIL] Navigate UP expected EXIT (3), got %d" % main_menu.selected_option)
		quit(1)
		return
	print("[TEST PASS] UP/DOWN and wrap-around navigation verified across all 4 options.")
	
	# 9. Test Splash Skip Behavior
	main_menu.start_menu_sequence()
	if main_menu.current_state != main_menu.MenuState.SPLASH:
		push_error("[TEST FAIL] Re-started sequence not in SPLASH")
		quit(1)
		return
	main_menu.skip_splash()
	if main_menu.current_state != main_menu.MenuState.MENU_ACTIVE:
		push_error("[TEST FAIL] skip_splash failed to transition directly to MENU_ACTIVE")
		quit(1)
		return
	if not main_menu.music_player.playing:
		push_error("[TEST FAIL] Music should continue without restarting when skipping splash")
		quit(1)
		return
	print("[TEST PASS] Splash skip immediately enters Main Menu without interrupting music.")
	
	# 10. Test START GAME Handoff Signal
	var start_signal_emitted = [false]
	main_menu.start_game_requested.connect(func(): start_signal_emitted[0] = true)
	
	main_menu.selected_option = main_menu.MenuOption.START_GAME
	main_menu._activate_selected_option()
	if main_menu.current_state != main_menu.MenuState.TRANSITIONING_TO_GAME:
		push_error("[TEST FAIL] Expected TRANSITIONING_TO_GAME state, got %d" % main_menu.current_state)
		quit(1)
		return
	# Process fade out
	main_menu._process(main_menu.MENU_MUSIC_FADE_OUT_DURATION + 0.05)
	
	if not start_signal_emitted[0]:
		push_error("[TEST FAIL] start_game_requested signal not emitted after fade")
		quit(1)
		return
	if main_menu.visible:
		push_error("[TEST FAIL] MainMenu should be hidden after completion")
		quit(1)
		return
	if main_menu.music_player.playing:
		push_error("[TEST FAIL] Menu music player should be stopped after transition")
		quit(1)
		return
	print("[TEST PASS] KICK IT TO START! cleanly fades out and emits start_game_requested signal.")
	
	main_menu.queue_free()
	await process_frame
	
	# =========================================================================
	# 11. FULL STARTUP CHAIN INTEGRATION TEST IN GREYBOX_ARENA
	# =========================================================================
	print("\n--- INTEGRATION TEST: COMPLETE STARTUP CHAIN (MAIN MENU -> STORY INTRO -> RUN INTRO) ---")
	var arena_scene = load("res://src/greybox_arena.tscn")
	var arena = arena_scene.instantiate()
	arena.photosensitivity_warning_enabled = false
	arena.main_menu_enabled = true
	arena.godot_splash_enabled = false
	arena.story_intro_enabled = true
	arena.intro_enabled = true
	arena.tutorial_enabled = false
	root.add_child(arena)
	await process_frame
	await process_frame
	
	var arena_menu = arena.get_node_or_null("MainMenu")
	var arena_story = arena.get_node_or_null("StoryIntro")
	
	if not arena_menu or not arena_story:
		push_error("[TEST FAIL] MainMenu or StoryIntro node missing in arena tree")
		quit(1)
		return
		
	if not arena_menu.visible:
		push_error("[TEST FAIL] MainMenu should be active/visible on initial launch")
		quit(1)
		return
	if arena_story.visible:
		push_error("[TEST FAIL] StoryIntro should NOT be visible while MainMenu is running")
		quit(1)
		return
	if arena.is_intro_active:
		push_error("[TEST FAIL] Run Intro should NOT be active while MainMenu is running")
		quit(1)
		return
	print("[TEST PASS] Game launches into MainMenu with StoryIntro and RunIntro completely blocked.")
	
	# Fast-forward MainMenu to start game
	arena_menu.skip_splash()
	arena_menu.selected_option = arena_menu.MenuOption.START_GAME
	arena_menu._activate_selected_option()
	arena_menu._process(arena_menu.MENU_MUSIC_FADE_OUT_DURATION + 0.05)
	await process_frame
	
	if not arena_story.visible:
		push_error("[TEST FAIL] StoryIntro should be visible after MainMenu start")
		quit(1)
		return
	if arena_menu.visible:
		push_error("[TEST FAIL] MainMenu remained visible after start")
		quit(1)
		return
	print("[TEST PASS] MainMenu handoff cleanly activates StoryIntro.")
	
	# Skip StoryIntro -> Run Intro begins
	arena_story.skip_intro()
	await process_frame
	
	if not arena.is_intro_active:
		push_error("[TEST FAIL] Run Intro should be active after StoryIntro skip")
		quit(1)
		return
	print("[TEST PASS] StoryIntro handoff cleanly activates 13s Run Intro.")
	
	# Complete Run Intro -> Stage 1 begins
	arena._process_run_intro(14.0)
	await process_frame
	
	if arena.is_intro_active:
		push_error("[TEST FAIL] Run Intro should be finished")
		quit(1)
		return
	if arena.current_stage != arena.StageID.STAGE_1_DEEP_SPACE:
		push_error("[TEST FAIL] Stage 1 should be active")
		quit(1)
		return
	print("[TEST PASS] Full startup chain seamlessly completes into Stage 1 gameplay.")
	
	print("\n========================================================")
	print("ALL MAIN MENU & STARTUP INTEGRATION TESTS PASSED CLEANLY.")
	print("========================================================")
	quit(0)
