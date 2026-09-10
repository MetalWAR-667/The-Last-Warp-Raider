extends SceneTree

func _init() -> void:
	print("[TEST] Starting Story Intro Unit & Integration Test...")
	
	# 1. Test Story Intro Scene directly
	var intro_scene = load("res://src/story_intro.tscn")
	if not intro_scene:
		push_error("[TEST FAIL] Could not load story_intro.tscn")
		quit(1)
		return
		
	var story_intro = intro_scene.instantiate()
	root.add_child(story_intro)
	await process_frame
	await process_frame
	
	# 2. Verify all six images resolve
	var panels = story_intro.PANELS
	print("[TEST] Total story intro panels defined: %d" % panels.size())
	if panels.size() != 6:
		push_error("[TEST FAIL] Expected 6 panels, got %d" % panels.size())
		quit(1)
		return
		
	for i in range(panels.size()):
		var path = panels[i]["image"]
		var tex = ResourceLoader.load(path)
		if not tex:
			push_error("[TEST FAIL] Panel %d image asset failed to load: %s" % [i + 1, path])
			quit(1)
			return
		print("[TEST PASS] Panel %d image resolves: %s" % [i + 1, path])
		
	# 3. Verify Music asset resolves
	var music_track = story_intro.music_track
	if not music_track:
		push_error("[TEST FAIL] Story intro music track failed to load")
		quit(1)
		return
	print("[TEST PASS] Story intro music track resolves: %s" % music_track.resource_path)
	
	# 4. Verify authoritative text exact match
	var expected_texts = [
		"FRIDAY NIGHT.\n\nTWO FRIENDS.\nONE ARCADE MACHINE.\nENOUGH BEER TO SURVIVE THE WEEKEND.\n\nWHAT COULD POSSIBLY GO WRONG?",
		"THEN THEY CAME.\n\nTHE GEOMETRIC BASTARDS.\n\nTHEY TOOK EVERYTHING.\n\n...THE BEER.",
		"METAL HAD A PLAN.\n\nIT WAS NOT A GOOD PLAN.\n\nBUT IT INVOLVED A\nTOROIDFIGHTER ASSAULT TZR-501.",
		"SAM WAS READY.\n\nMOSTLY.\n\nRECOVER THE BEER.\nDESTROY THE BASTARDS.\nTRY NOT TO SCRATCH THE SHIP.",
		"YOU WANTED TO PLAY\nTHE LAST WARP RAIDER...\n\nNOW GO BE ONE.",
		"NO BEER LEFT BEHIND."
	]
	
	for i in range(panels.size()):
		if panels[i]["text"] != expected_texts[i]:
			push_error("[TEST FAIL] Panel %d text mismatch!\nExpected:\n%s\nGot:\n%s" % [i + 1, expected_texts[i], panels[i]["text"]])
			quit(1)
			return
	print("[TEST PASS] All 6 panels authoritative text matched exactly.")
	
	# 5. Verify Editor-Authorable Layout Nodes and Structure Exist
	var text_regions = story_intro.get_node_or_null("PanelTextRegions")
	if not text_regions:
		push_error("[TEST FAIL] PanelTextRegions node missing in story_intro.tscn")
		quit(1)
		return
	for i in range(1, 7):
		var reg = text_regions.get_node_or_null("Panel%d" % i)
		if not reg:
			push_error("[TEST FAIL] PanelTextRegions/Panel%d node missing in story_intro.tscn" % i)
			quit(1)
			return
	print("[TEST PASS] All 6 editor-authorable PanelTextRegions exist in scene tree.")
	
	# Verify runtime baseline scale preserves authored base scale
	story_intro.image_container.scale = Vector2(1.10, 1.10)
	story_intro.start_intro()
	await process_frame
	if absf(story_intro.authored_base_scale.x - 1.10) > 0.01:
		push_error("[TEST FAIL] start_intro failed to capture authored_base_scale")
		quit(1)
		return
	print("[TEST PASS] Authored base transform scale baseline preserved.")
	
	# Reset back for progression test
	story_intro.authored_base_scale = Vector2.ONE
	
	# 6. Test Typewriter & Confirm Interaction on Panel 1
	# Finish fade in
	story_intro._process(story_intro.FADE_DURATION + 0.05)
	if story_intro.current_state != story_intro.IntroState.TYPING:
		push_error("[TEST FAIL] Expected TYPING state, got %d" % story_intro.current_state)
		quit(1)
		return
		
	# Verify TextBox positioned at Panel1 region
	var p1_reg = text_regions.get_node("Panel1")
	if story_intro.text_box.global_position != p1_reg.global_position:
		push_error("[TEST FAIL] TextBox position failed to match Panel1 authored region")
		quit(1)
		return
	print("[TEST PASS] TextBox directly inherits position and geometry from authored Panel1 region.")
		
	# Simulate 0.5s of typing (approx 16 characters)
	story_intro._process(0.5)
	var label = story_intro.label
	if label.visible_characters <= 0 or label.visible_characters >= story_intro.total_visible_chars:
		push_error("[TEST FAIL] Typewriter visible_characters expected mid-way, got %d / %d" % [label.visible_characters, story_intro.total_visible_chars])
		quit(1)
		return
	print("[TEST PASS] Typewriter progressively revealing characters (%d/%d)." % [label.visible_characters, story_intro.total_visible_chars])
	
	# Press Confirm while TYPING -> should complete text immediately without advancing panel
	story_intro.handle_confirm_input()
	if label.visible_characters != story_intro.total_visible_chars:
		push_error("[TEST FAIL] Confirm while typing failed to reveal full text")
		quit(1)
		return
	if story_intro.current_panel_idx != 0:
		push_error("[TEST FAIL] Confirm while typing erroneously advanced panel")
		quit(1)
		return
	if story_intro.current_state != story_intro.IntroState.HOLDING:
		push_error("[TEST FAIL] Expected state HOLDING after confirm, got %d" % story_intro.current_state)
		quit(1)
		return
	print("[TEST PASS] Confirm during typing reveals complete text and enters HOLDING state.")
	
	# Press Confirm while HOLDING -> should advance to FADING_OUT of Panel 1
	story_intro.handle_confirm_input()
	if story_intro.current_state != story_intro.IntroState.FADING_OUT:
		push_error("[TEST FAIL] Expected FADING_OUT after confirm on HOLDING, got %d" % story_intro.current_state)
		quit(1)
		return
	# Finish fade out
	story_intro._process(story_intro.FADE_DURATION + 0.05)
	if story_intro.current_panel_idx != 1:
		push_error("[TEST FAIL] Expected transition to Panel 2 (idx 1), got %d" % story_intro.current_panel_idx)
		quit(1)
		return
	print("[TEST PASS] Confirm during HOLDING cleanly advances to next panel.")
	
	# 7. Test Auto-Advance on Panel 2
	# Complete Fade In
	story_intro._process(story_intro.FADE_DURATION + 0.05)
	# Complete typing time
	var type_time = float(story_intro.total_visible_chars) / story_intro.text_chars_per_second
	story_intro._process(type_time + 0.1)
	if story_intro.current_state != story_intro.IntroState.HOLDING:
		push_error("[TEST FAIL] Expected HOLDING after type completion, got %d" % story_intro.current_state)
		quit(1)
		return
	# Complete hold time
	story_intro._process(story_intro.PANELS[1]["hold"] + 0.1)
	if story_intro.current_state != story_intro.IntroState.FADING_OUT:
		push_error("[TEST FAIL] Expected auto-advance to FADING_OUT after hold time, got %d" % story_intro.current_state)
		quit(1)
		return
	print("[TEST PASS] Auto-advance progresses naturally after hold time.")
	
	# 8. Test Panel 6 Special Breathing Room and Completion Signal
	story_intro._display_panel(5)
	# Fade in
	story_intro._process(story_intro.FADE_DURATION + 0.05)
	# Confirm to complete typing immediately
	story_intro.handle_confirm_input()
	if story_intro.current_state != story_intro.IntroState.HOLDING:
		push_error("[TEST FAIL] Panel 6 failed to enter HOLDING")
		quit(1)
		return
	if story_intro.PANELS[5]["hold"] < 2.5:
		push_error("[TEST FAIL] Panel 6 hold time should be >= 2.5s, got %s" % str(story_intro.PANELS[5]["hold"]))
		quit(1)
		return
		
	var completed_emitted = [false]
	story_intro.intro_completed.connect(func(): completed_emitted[0] = true)
	
	# Auto-advance past hold duration (trigger transition to FADING_OUT)
	story_intro._process(story_intro.PANELS[5]["hold"] + 0.05)
	if story_intro.current_state != story_intro.IntroState.FADING_OUT:
		push_error("[TEST FAIL] Panel 6 failed to transition to FADING_OUT after hold, state is %d" % story_intro.current_state)
		quit(1)
		return
	# Process fade out completion
	story_intro._process(story_intro.FADE_DURATION + 0.05)
	
	if not completed_emitted[0]:
		push_error("[TEST FAIL] Panel 6 completion did not emit intro_completed signal, state is %d" % story_intro.current_state)
		quit(1)
		return
	if story_intro.visible:
		push_error("[TEST FAIL] StoryIntro should be hidden after completion")
		quit(1)
		return
	print("[TEST PASS] Panel 6 completion emits intro_completed signal and hides cleanly.")
	
	# 9. Test ESC Skip behavior
	story_intro.start_intro()
	completed_emitted[0] = false
	story_intro.skip_intro()
	if not completed_emitted[0]:
		push_error("[TEST FAIL] skip_intro did not emit intro_completed signal")
		quit(1)
		return
	if story_intro.music_player.playing:
		push_error("[TEST FAIL] Music player should stop immediately on skip")
		quit(1)
		return
	print("[TEST PASS] ESC skip stops music and cleanly hands off immediately.")
	
	story_intro.queue_free()
	await process_frame
	
	# =========================================================================
	# 10. INTEGRATION TEST WITH GREYBOX_ARENA
	# =========================================================================
	print("\n--- INTEGRATION TEST: GREYBOX ARENA STORY INTRO HANDOFF ---")
	var arena_scene = load("res://src/greybox_arena.tscn")
	var arena = arena_scene.instantiate()
	arena.main_menu_enabled = false
	arena.story_intro_enabled = true
	arena.intro_enabled = true
	arena.tutorial_enabled = false
	root.add_child(arena)
	await process_frame
	await process_frame
	
	var arena_story_intro = arena.get_node_or_null("StoryIntro")
	if not arena_story_intro:
		push_error("[TEST FAIL] StoryIntro node missing in greybox_arena")
		quit(1)
		return
		
	if not arena_story_intro.visible:
		push_error("[TEST FAIL] StoryIntro should be visible at game launch")
		quit(1)
		return
	if arena.is_intro_active:
		push_error("[TEST FAIL] Run intro should not be active while StoryIntro is running")
		quit(1)
		return
	print("[TEST PASS] StoryIntro starts before Run Intro on game launch.")
	
	# Skip story intro in arena to verify handoff to Run Intro
	arena_story_intro.skip_intro()
	await process_frame
	
	if not arena.is_intro_active:
		push_error("[TEST FAIL] Run intro failed to activate after StoryIntro completed")
		quit(1)
		return
	if arena_story_intro.visible:
		push_error("[TEST FAIL] StoryIntro remained visible after handoff")
		quit(1)
		return
	print("[TEST PASS] StoryIntro handoff cleanly activates Run Intro.")
	
	# Advance Run Intro to completion to ensure Stage 1 begins
	arena._process_run_intro(14.0)
	await process_frame
	
	if arena.is_intro_active:
		push_error("[TEST FAIL] Run intro should be finished")
		quit(1)
		return
	if arena.current_stage != arena.StageID.STAGE_1_DEEP_SPACE:
		push_error("[TEST FAIL] Stage 1 should be active after Run Intro")
		quit(1)
		return
	print("[TEST PASS] Run Intro hands off cleanly to Stage 1 gameplay.")
	
	# =========================================================================
	# 11. DETERMINISTIC INITIAL AIM / MOUSE-MODE HANDOFF (INTRO CURSOR POLISH)
	# =========================================================================
	print("\n--- INTEGRATION TEST: DETERMINISTIC STAGE 1 AIM HANDOFF ---")

	var arena2_scene = load("res://src/greybox_arena.tscn")
	var arena2 = arena2_scene.instantiate()
	arena2.main_menu_enabled = false
	arena2.story_intro_enabled = true
	arena2.intro_enabled = true
	arena2.tutorial_enabled = false
	root.add_child(arena2)
	await process_frame
	await process_frame

	var arena2_story_intro = arena2.get_node_or_null("StoryIntro")
	if not arena2_story_intro:
		push_error("[TEST FAIL] StoryIntro node missing in greybox_arena (aim handoff test)")
		quit(1)
		return

	# The headless "Dummy" DisplayServer used to run this test from the
	# command line has no real cursor and silently ignores mouse_mode changes
	# (always reports VISIBLE). Only assert the CAPTURED state on backends
	# that actually support it; the deterministic-aim assertions below are
	# independent of DisplayServer capability and always run.
	var supports_mouse_capture = DisplayServer.get_name() != "headless"

	if supports_mouse_capture and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		push_error("[TEST FAIL] Mouse should be CAPTURED while Story Intro is active, got mode %d" % Input.mouse_mode)
		quit(1)
		return
	print("[TEST PASS] Mouse is CAPTURED during Story Intro." if supports_mouse_capture else "[TEST SKIP] Mouse capture check (headless DisplayServer has no real cursor).")

	# Simulate an arbitrary desktop mouse position that would otherwise leak
	# into Stage 1's initial aim -- this is exactly what the capture + explicit
	# canonical init must guard against.
	Input.warp_mouse(Vector2(1900.0, 40.0))

	arena2_story_intro.skip_intro()
	await process_frame

	if not arena2.is_intro_active:
		push_error("[TEST FAIL] Run intro failed to activate after StoryIntro completed (aim handoff test)")
		quit(1)
		return
	if supports_mouse_capture and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		push_error("[TEST FAIL] Mouse should remain CAPTURED during Run Intro, got mode %d" % Input.mouse_mode)
		quit(1)
		return
	print("[TEST PASS] Mouse remains CAPTURED through the Run Intro cinematic." if supports_mouse_capture else "[TEST SKIP] Mouse capture check (headless DisplayServer has no real cursor).")

	# Keep simulating a stray extreme mouse position throughout the cinematic.
	Input.warp_mouse(Vector2(5.0, 700.0))

	var player2 = arena2.player
	var camera2 = arena2.camera
	var reticle2 = arena2.get_node_or_null("CanvasLayer/AimReticle")
	if not player2 or not camera2 or not reticle2:
		push_error("[TEST FAIL] PlayerShip/Camera/AimReticle missing on arena (aim handoff test)")
		quit(1)
		return

	# Drive Run Intro to completion (13s+) -- the exact handoff moment where
	# gameplay input and aim tracking become active. Note: camera2's transform
	# is mid-cinematic right up until this call (the Run Intro moves it), so
	# the canonical expected position is computed AFTER the handoff resets the
	# camera to its resting pose -- exactly as production code does it -- not
	# from an earlier in-flight camera reading.
	arena2._process_run_intro(14.0)

	var expected_screen_pos: Vector2 = camera2.unproject_position(player2.canonical_position)

	if arena2.is_intro_active:
		push_error("[TEST FAIL] Run intro should be finished (aim handoff test)")
		quit(1)
		return
	if player2.is_intro_locked:
		push_error("[TEST FAIL] Player input should be unlocked once Stage 1 begins")
		quit(1)
		return
	if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		push_error("[TEST FAIL] Mouse should return to VISIBLE once Stage 1 gameplay begins, got mode %d" % Input.mouse_mode)
		quit(1)
		return
	print("[TEST PASS] Mouse mode restored to VISIBLE exactly at Stage 1 handoff.")

	# The reticle must already be at the canonical viewport position (centered
	# horizontally, over the ship) on this very first controllable frame --
	# NOT wherever the simulated stray mouse position (5, 700) was warped to
	# above. This is the actual regression this cut fixes: without an explicit
	# canonical init, aim_2d_pos would equal the stray mouse position instead.
	if reticle2.aim_2d_pos.distance_to(Vector2(5.0, 700.0)) < 5.0:
		push_error("[TEST FAIL] Reticle inherited the stray prior mouse position instead of the canonical one: %s" % reticle2.aim_2d_pos)
		quit(1)
		return
	if reticle2.aim_2d_pos.distance_to(expected_screen_pos) > 0.5:
		push_error("[TEST FAIL] Reticle did not initialize to canonical position. Expected %s, got %s" % [expected_screen_pos, reticle2.aim_2d_pos])
		quit(1)
		return
	print("[TEST PASS] Reticle initializes deterministically at the canonical viewport position over the ship, ignoring the stray prior mouse position.")

	# Sanity: the canonical position is derived from live viewport/camera
	# dimensions, not a hardcoded resolution -- it must land inside the
	# viewport rather than at a degenerate/off-screen value.
	var vp_size2 = arena2.get_viewport().get_visible_rect().size
	if expected_screen_pos.x < 0.0 or expected_screen_pos.x > vp_size2.x:
		push_error("[TEST FAIL] Canonical aim X (%s) falls outside viewport width (%s)" % [expected_screen_pos.x, vp_size2.x])
		quit(1)
		return
	print("[TEST PASS] Canonical aim position derives from live viewport/camera dimensions.")

	print("\n========================================================")
	print("ALL STORY INTRO TESTS PASSED CLEANLY.")
	print("========================================================")
	quit(0)
