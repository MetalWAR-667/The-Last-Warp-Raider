extends SceneTree

# GODOT WINNERS SPLASH CUT (CORRECTED PLACEMENT): the splash must appear
# right after Main Menu's START GAME is chosen, immediately before the
# existing Story Intro sequence -- NOT at application boot. Boot must behave
# exactly as it did before this feature existed (MetalLabs splash -> Main
# Menu), and Story Intro/Run Intro must be completely unchanged.

func _key(keycode: int) -> InputEventKey:
	var ev = InputEventKey.new()
	ev.pressed = true
	ev.keycode = keycode
	return ev

func _new_arena(godot_splash_on: bool) -> Node:
	var arena_scene = load("res://src/greybox_arena.tscn")
	var arena = arena_scene.instantiate()
	arena.intro_enabled = true
	arena.photosensitivity_warning_enabled = false
	arena.main_menu_enabled = true
	arena.godot_splash_enabled = godot_splash_on
	arena.story_intro_enabled = true
	root.add_child(arena)
	return arena

func _init() -> void:
	print("[TEST] Starting Godot Splash Test (corrected placement)...")

	var arena = _new_arena(true)
	await process_frame
	await process_frame

	# =========================================================================
	# TEST 1: BOOT BEGINS WITH THE EXISTING METALLABS SPLASH, NOT GODOT SPLASH
	# =========================================================================
	print("\n--- TEST 1: BOOT STARTS WITH METALLABS SPLASH ---")
	if not arena.main_menu.visible:
		push_error("[TEST FAIL] Main Menu should be visible immediately on boot")
		quit(1)
		return
	if arena.main_menu.current_state != arena.main_menu.MenuState.SPLASH:
		push_error("[TEST FAIL] Main Menu should be in its own SPLASH (MetalLabs) state on boot")
		quit(1)
		return
	if arena.godot_splash.visible or arena.godot_splash.is_active:
		push_error("[TEST FAIL] Godot splash must NOT appear at application boot")
		quit(1)
		return
	print("[TEST PASS] Application boot begins with the existing MetalLabs splash; Godot splash does not appear yet.")

	# =========================================================================
	# TEST 2: MAIN MENU REACHES NORMAL ACTIVE STATE
	# =========================================================================
	print("\n--- TEST 2: MAIN MENU REACHES ACTIVE STATE ---")
	arena.main_menu.skip_splash()
	if arena.main_menu.current_state != arena.main_menu.MenuState.MENU_ACTIVE:
		push_error("[TEST FAIL] Main Menu should reach MENU_ACTIVE after skipping its own splash")
		quit(1)
		return
	print("[TEST PASS] Main Menu reaches its normal active state exactly as before.")

	# =========================================================================
	# TEST 3/4: START GAME LAUNCHES GODOT SPLASH FIRST; STORY INTRO STAYS
	# INACTIVE WHILE IT PLAYS
	# =========================================================================
	print("\n--- TEST 3/4: START GAME LAUNCHES GODOT SPLASH BEFORE STORY INTRO ---")
	arena.main_menu.selected_option = arena.main_menu.MenuOption.START_GAME
	arena.main_menu._activate_selected_option()
	arena.main_menu._process(arena.main_menu.MENU_MUSIC_FADE_OUT_DURATION + 0.05)
	await process_frame

	if arena.main_menu.visible:
		push_error("[TEST FAIL] Main Menu should be hidden once START GAME completes its handoff")
		quit(1)
		return
	if not arena.godot_splash.visible or not arena.godot_splash.is_active:
		push_error("[TEST FAIL] START GAME should launch the Godot splash before Story Intro")
		quit(1)
		return
	if arena.story_intro.visible or arena.story_intro.current_state != arena.story_intro.IntroState.INACTIVE:
		push_error("[TEST FAIL] Story Intro must remain completely inactive while the Godot splash plays")
		quit(1)
		return
	if arena.is_intro_active:
		push_error("[TEST FAIL] Run Intro must not be active while the Godot splash plays")
		quit(1)
		return
	print("[TEST PASS] START GAME launches the Godot splash first; Story Intro/Run Intro remain inactive while it plays.")

	# =========================================================================
	# TEST 5/6: GODOT SPLASH COMPLETION LAUNCHES STORY INTRO, WHICH THEN
	# CONTINUES INTO THE EXISTING RUN INTRO FLOW UNCHANGED
	# =========================================================================
	print("\n--- TEST 5/6: GODOT SPLASH -> STORY INTRO -> RUN INTRO ---")
	arena.godot_splash._unhandled_input(_key(KEY_SPACE)) # reuse the existing skip policy
	await process_frame

	if arena.godot_splash.visible or arena.godot_splash.is_active:
		push_error("[TEST FAIL] Godot splash should be fully hidden/inactive after skipping")
		quit(1)
		return
	if not arena.story_intro.visible:
		push_error("[TEST FAIL] Godot splash completion should launch Story Intro")
		quit(1)
		return
	print("[TEST PASS] Godot splash completion launches the existing Story Intro.")

	arena.story_intro.skip_intro()
	await process_frame
	if not arena.is_intro_active:
		push_error("[TEST FAIL] Story Intro should continue into the existing Run Intro flow, unchanged")
		quit(1)
		return
	print("[TEST PASS] Story Intro continues into the existing Run Intro flow, completely unchanged.")

	# =========================================================================
	# TEST 7: godot_splash_enabled = false BYPASSES ONLY THIS SPLASH
	# =========================================================================
	print("\n--- TEST 7: godot_splash_enabled = false SKIPS STRAIGHT TO STORY INTRO ---")
	var arena2 = _new_arena(false)
	await process_frame
	await process_frame
	arena2.main_menu.skip_splash()
	arena2.main_menu.selected_option = arena2.main_menu.MenuOption.START_GAME
	arena2.main_menu._activate_selected_option()
	arena2.main_menu._process(arena2.main_menu.MENU_MUSIC_FADE_OUT_DURATION + 0.05)
	await process_frame

	if arena2.godot_splash.visible:
		push_error("[TEST FAIL] Godot splash should not appear when godot_splash_enabled is false")
		quit(1)
		return
	if not arena2.story_intro.visible:
		push_error("[TEST FAIL] Disabling the Godot splash should start Story Intro directly")
		quit(1)
		return
	print("[TEST PASS] godot_splash_enabled = false bypasses only this splash and starts Story Intro directly.")

	print("\n========================================================")
	print("ALL GODOT SPLASH TESTS PASSED CLEANLY.")
	print("========================================================")
	quit(0)
