extends SceneTree

# ARCADE DISPLAY POLISH I
# Verifies the shared scanline/phosphor overlay shader is used by both Main
# Menu and Story Intro, each with its own independently tunable material,
# sits topmost, and never intercepts mouse input. Deliberately avoids
# screenshot/pixel assertions on artistic shader output.

func _init() -> void:
	print("[TEST] Starting Arcade Display Overlay (Scanlines + Phosphor) Test...")

	var shader_res = ResourceLoader.load("res://src/arcade_display_overlay.gdshader")
	if not shader_res:
		push_error("[TEST FAIL] Shared arcade_display_overlay.gdshader failed to resolve")
		quit(1)
		return
	print("[TEST PASS] Shared overlay shader resolves: res://src/arcade_display_overlay.gdshader")

	# =========================================================================
	# TEST 1: MAIN MENU USES THE SHARED SHADER, TOPMOST, MOUSE-TRANSPARENT
	# =========================================================================
	print("\n--- TEST 1: MAIN MENU OVERLAY WIRING ---")
	var menu_scene = load("res://src/main_menu.tscn")
	var menu = menu_scene.instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame

	var menu_overlay: ColorRect = menu.get_node_or_null("ArcadeOverlay")
	if not menu_overlay:
		push_error("[TEST FAIL] MainMenu has no ArcadeOverlay node")
		quit(1)
		return
	var menu_mat: ShaderMaterial = menu_overlay.material as ShaderMaterial
	if not menu_mat or menu_mat.shader != shader_res:
		push_error("[TEST FAIL] MainMenu ArcadeOverlay is not using the shared shader")
		quit(1)
		return
	if menu_overlay.mouse_filter != Control.MOUSE_FILTER_IGNORE:
		push_error("[TEST FAIL] MainMenu ArcadeOverlay must use MOUSE_FILTER_IGNORE, got %d" % menu_overlay.mouse_filter)
		quit(1)
		return
	if menu_overlay.get_index() != menu.get_child_count() - 1:
		push_error("[TEST FAIL] MainMenu ArcadeOverlay is not the topmost (last) child")
		quit(1)
		return
	print("[TEST PASS] MainMenu ArcadeOverlay uses the shared shader, is topmost, and ignores mouse input.")

	# =========================================================================
	# TEST 2: STORY INTRO USES THE SAME SHADER, TOPMOST, MOUSE-TRANSPARENT,
	# WITH ITS OWN INDEPENDENT MATERIAL INSTANCE
	# =========================================================================
	print("\n--- TEST 2: STORY INTRO OVERLAY WIRING ---")
	var intro_scene = load("res://src/story_intro.tscn")
	var intro = intro_scene.instantiate()
	root.add_child(intro)
	await process_frame
	await process_frame

	var intro_overlay: ColorRect = intro.get_node_or_null("ArcadeOverlay")
	if not intro_overlay:
		push_error("[TEST FAIL] StoryIntro has no ArcadeOverlay node")
		quit(1)
		return
	var intro_mat: ShaderMaterial = intro_overlay.material as ShaderMaterial
	if not intro_mat or intro_mat.shader != shader_res:
		push_error("[TEST FAIL] StoryIntro ArcadeOverlay is not using the shared shader")
		quit(1)
		return
	if intro_overlay.mouse_filter != Control.MOUSE_FILTER_IGNORE:
		push_error("[TEST FAIL] StoryIntro ArcadeOverlay must use MOUSE_FILTER_IGNORE, got %d" % intro_overlay.mouse_filter)
		quit(1)
		return
	if intro_overlay.get_index() != intro.get_child_count() - 1:
		push_error("[TEST FAIL] StoryIntro ArcadeOverlay is not the topmost (last) child")
		quit(1)
		return
	if intro_mat == menu_mat:
		push_error("[TEST FAIL] StoryIntro and MainMenu must use independent ShaderMaterial instances")
		quit(1)
		return
	print("[TEST PASS] StoryIntro ArcadeOverlay uses the shared shader via its own material, is topmost, and ignores mouse input.")

	# =========================================================================
	# TEST 3: MATERIAL PARAMETERS ARE INDEPENDENTLY TUNABLE
	# (Current art direction: Story Intro ships a STRONGER scanline treatment
	# than Main Menu -- Metal's manual retune of both scenes.)
	# =========================================================================
	print("\n--- TEST 3: INDEPENDENT PARAMETER TUNING ---")
	var menu_scanline = menu_mat.get_shader_parameter("scanline_strength")
	var intro_scanline = intro_mat.get_shader_parameter("scanline_strength")
	if menu_scanline == null or intro_scanline == null:
		push_error("[TEST FAIL] scanline_strength did not resolve on one of the materials")
		quit(1)
		return
	if intro_scanline <= menu_scanline:
		push_error("[TEST FAIL] Story Intro scanline_strength (%s) should be stronger than Main Menu (%s)" % [intro_scanline, menu_scanline])
		quit(1)
		return
	menu_mat.set_shader_parameter("scanline_strength", 0.5)
	if intro_mat.get_shader_parameter("scanline_strength") == 0.5:
		push_error("[TEST FAIL] Materials are not independent -- editing MainMenu's affected StoryIntro's")
		quit(1)
		return
	print("[TEST PASS] Main Menu and Story Intro tune scanline/phosphor/flicker independently.")

	# =========================================================================
	# TEST 4: MAIN MENU NAVIGATION + STORY INTRO HANDOFF REMAIN INTACT
	# =========================================================================
	print("\n--- TEST 4: MENU INTERACTION + STORY INTRO HANDOFF UNCHANGED ---")
	menu.start_menu_sequence()
	menu.skip_splash()
	await process_frame

	if menu.selected_option != menu.MenuOption.START_GAME:
		push_error("[TEST FAIL] Default selection changed unexpectedly")
		quit(1)
		return
	menu._navigate_option(1)
	# Current menu order: START_GAME(0) -> HIGH_SCORE(1) -> TOGGLE_WINDOW(2) -> EXIT(3).
	if menu.selected_option != menu.MenuOption.HIGH_SCORE:
		push_error("[TEST FAIL] Menu navigation regressed with overlay present (expected HIGH_SCORE, got %d)" % menu.selected_option)
		quit(1)
		return

	var signal_emitted = [false]
	menu.start_game_requested.connect(func(): signal_emitted[0] = true)
	menu._on_option_mouse_hover(menu.MenuOption.START_GAME)
	menu._activate_selected_option()
	menu._process(menu.MENU_MUSIC_FADE_OUT_DURATION + 0.05)
	if not signal_emitted[0]:
		push_error("[TEST FAIL] KICK IT TO START! -> Story Intro handoff regressed with overlay present")
		quit(1)
		return
	print("[TEST PASS] Menu navigation and Story Intro handoff remain unchanged with the overlay active.")

	print("\n========================================================")
	print("ALL ARCADE DISPLAY OVERLAY TESTS PASSED CLEANLY.")
	print("========================================================")
	quit(0)
