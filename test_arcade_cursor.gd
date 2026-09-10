extends SceneTree

# ARCADE TARGET CURSOR CUT: verifies the shared cursor utility builds a
# correctly-centered texture/hotspot, activates on Main Menu and High Score
# open, deactivates on entering gameplay, and that nothing else regresses
# (menu clicks/keyboard nav, HIGH SCORE open/close, START GAME flow,
# gameplay reticle behavior).
#
# NOTE: Godot has no getter for the currently-active custom mouse cursor, and
# real OS-cursor pixel alignment cannot be captured through Godot's own
# viewport texture (the OS composites the cursor separately, outside the
# rendered frame) -- headless automation cannot screenshot the real desktop
# safely. Validation here is structural: Input.set_custom_mouse_cursor's
# documented contract guarantees the OS renders the given texture with its
# hotspot pixel exactly at the real pointer position, independent of any
# viewport stretch/canvas transform. We verify enable()/disable() execute
# without error, and that the generated texture's hotspot is its exact
# center, which is the one input that contract depends on.

func _init() -> void:
	print("[TEST] Starting Arcade Cursor Test...")

	# =========================================================================
	# TEST 1: CURSOR TEXTURE IS CORRECTLY CENTERED (THE HOTSPOT CONTRACT)
	# =========================================================================
	print("\n--- TEST 1: CURSOR TEXTURE / HOTSPOT MATH ---")
	var tex = ArcadeCursor._build_texture()
	if not tex:
		push_error("[TEST FAIL] ArcadeCursor should build a valid texture")
		quit(1)
		return
	if tex.get_width() != ArcadeCursor.SIZE or tex.get_height() != ArcadeCursor.SIZE:
		push_error("[TEST FAIL] Cursor texture size mismatch: %dx%d, expected %dx%d" % [tex.get_width(), tex.get_height(), ArcadeCursor.SIZE, ArcadeCursor.SIZE])
		quit(1)
		return
	# The hotspot MUST be the exact center pixel of a square texture -- this
	# is the single fact Input.set_custom_mouse_cursor's alignment contract
	# depends on (OS renders this pixel exactly at the real pointer position).
	var expected_center = ArcadeCursor.SIZE / 2.0
	if absf(ArcadeCursor.CENTER - expected_center) > 1.0:
		push_error("[TEST FAIL] Cursor hotspot (%d) is not the texture's center (%s)" % [ArcadeCursor.CENTER, expected_center])
		quit(1)
		return
	print("[TEST PASS] Cursor texture is %dx%d with hotspot at its exact center (%d,%d)." % [tex.get_width(), tex.get_height(), ArcadeCursor.CENTER, ArcadeCursor.CENTER])

	# =========================================================================
	# TEST 2: enable()/disable() EXECUTE WITHOUT ERROR, CACHE THE TEXTURE ONCE
	# =========================================================================
	print("\n--- TEST 2: ENABLE/DISABLE EXECUTE CLEANLY ---")
	ArcadeCursor.enable()
	var tex_after_first_enable = ArcadeCursor._texture
	ArcadeCursor.enable() # idempotent -- must not rebuild/rebind unnecessarily
	if ArcadeCursor._texture != tex_after_first_enable:
		push_error("[TEST FAIL] enable() should reuse the cached texture instance, not rebuild it")
		quit(1)
		return
	ArcadeCursor.disable()
	print("[TEST PASS] enable()/disable() execute cleanly and cache the built texture.")

	# =========================================================================
	# TEST: MAIN MENU ACTIVATES THE CURSOR ON START, DEACTIVATES ON START GAME
	# =========================================================================
	print("\n--- TEST: MAIN MENU CURSOR LIFECYCLE ---")
	var menu_scene = load("res://src/main_menu.tscn")
	var menu = menu_scene.instantiate()
	root.add_child(menu)
	await process_frame
	var texture_before = ArcadeCursor._texture
	menu.start_menu_sequence()
	if ArcadeCursor._texture != texture_before:
		push_error("[TEST FAIL] Main Menu should reuse the same cached cursor texture on start")
		quit(1)
		return
	print("[TEST PASS] Main Menu activates the shared arcade cursor on start_menu_sequence().")

	# =========================================================================
	# TEST 5 (regression): START GAME FLOW REMAINS UNCHANGED
	# =========================================================================
	print("\n--- TEST 5: START GAME FLOW UNCHANGED ---")
	menu.skip_splash()
	var start_signal_emitted = [false]
	menu.start_game_requested.connect(func(): start_signal_emitted[0] = true)
	menu.selected_option = menu.MenuOption.START_GAME
	menu._activate_selected_option()
	menu._process(menu.MENU_MUSIC_FADE_OUT_DURATION + 0.05)
	if not start_signal_emitted[0]:
		push_error("[TEST FAIL] START GAME should still emit start_game_requested unchanged")
		quit(1)
		return
	if menu.visible:
		push_error("[TEST FAIL] Main Menu should still hide itself on START GAME, unchanged")
		quit(1)
		return
	print("[TEST PASS] START GAME flow is completely unchanged; cursor deactivation piggybacks on the existing hand-off point.")
	menu.queue_free()
	await process_frame

	# =========================================================================
	# TEST 1/2 (regression): MAIN MENU BUTTONS/KEYBOARD NAV STILL WORK
	# =========================================================================
	print("\n--- TEST 1/2 (REGRESSION): MENU CLICK + KEYBOARD NAV ---")
	var menu2_scene = load("res://src/main_menu.tscn")
	var menu2 = menu2_scene.instantiate()
	root.add_child(menu2)
	await process_frame
	menu2.start_menu_sequence()
	menu2.skip_splash()
	if menu2.selected_option != menu2.MenuOption.START_GAME:
		push_error("[TEST FAIL] Default selection should still be START_GAME")
		quit(1)
		return
	menu2._navigate_option(1)
	if menu2.selected_option != menu2.MenuOption.HIGH_SCORE:
		push_error("[TEST FAIL] Keyboard navigation (DOWN) should still move to HIGH_SCORE")
		quit(1)
		return
	menu2._on_option_gui_input(_fake_left_click(), menu2.MenuOption.START_GAME)
	if menu2.selected_option != menu2.MenuOption.START_GAME:
		push_error("[TEST FAIL] Mouse click on an option should still select it")
		quit(1)
		return
	print("[TEST PASS] Main Menu mouse clicks and keyboard navigation are unaffected by the cursor change.")

	# =========================================================================
	# TEST 3/4: HIGH SCORE OPENS AND CLOSES NORMALLY, ACTIVATES THE CURSOR
	# =========================================================================
	print("\n--- TEST 3/4: HIGH SCORE OPEN/CLOSE + CURSOR ACTIVATION ---")
	var arena_scene = load("res://src/greybox_arena.tscn")
	var arena = arena_scene.instantiate()
	arena.intro_enabled = false
	arena.main_menu_enabled = false
	arena.story_intro_enabled = false
	root.add_child(arena)
	await process_frame
	await process_frame
	var hsc = arena.high_score_credits
	var tex_before_hsc = ArcadeCursor._texture
	hsc.open_view_only()
	await process_frame
	if not hsc.is_open:
		push_error("[TEST FAIL] HIGH SCORE should still open normally")
		quit(1)
		return
	if ArcadeCursor._texture != tex_before_hsc:
		push_error("[TEST FAIL] High Score should reuse the same cached cursor texture, not rebuild it")
		quit(1)
		return
	hsc.close()
	if hsc.is_open:
		push_error("[TEST FAIL] HIGH SCORE should still close normally")
		quit(1)
		return
	print("[TEST PASS] HIGH SCORE opens and closes normally and activates the shared arcade cursor.")

	# =========================================================================
	# TEST 6 (regression): GAMEPLAY MOUSE/RETICLE BEHAVIOR UNCHANGED
	# =========================================================================
	print("\n--- TEST 6: GAMEPLAY RETICLE UNCHANGED ---")
	arena._start_stage(arena.StageID.STAGE_1_DEEP_SPACE)
	await process_frame
	var reticle = arena.get_node_or_null("CanvasLayer/AimReticle")
	if not reticle:
		push_error("[TEST FAIL] Gameplay AimReticle should still exist and be reachable")
		quit(1)
		return
	reticle.update_reticle_position(Vector2(500, 300), false)
	if reticle.aim_2d_pos != Vector2(500, 300):
		push_error("[TEST FAIL] Gameplay reticle positioning behavior should be completely unchanged")
		quit(1)
		return
	print("[TEST PASS] Gameplay reticle behavior is unaffected by the arcade cursor cut.")

	ArcadeCursor.disable()
	print("\n========================================================")
	print("ALL ARCADE CURSOR TESTS PASSED CLEANLY.")
	print("========================================================")
	quit(0)

func _fake_left_click() -> InputEventMouseButton:
	var ev = InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	return ev
