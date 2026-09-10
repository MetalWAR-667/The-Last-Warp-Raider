extends SceneTree

# MAIN MENU POLISH II
# Verifies focus/confirm glitch + UI audio wiring: initial-focus silence,
# one-shot focus feedback on real selection change, no retrigger on repeated
# hover of the same option, confirm feedback + action, and the debounce
# against repeated confirmation. Avoids brittle glitch-position/timing checks.

func _init() -> void:
	print("[TEST] Starting Main Menu Polish II (Focus/Confirm Glitch + UI Audio) Test...")

	var menu_scene = load("res://src/main_menu.tscn")
	if not menu_scene:
		push_error("[TEST FAIL] Could not load main_menu.tscn")
		quit(1)
		return

	var menu = menu_scene.instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame

	if not menu.focus_audio_player or not menu.confirm_audio_player:
		push_error("[TEST FAIL] FocusAudioPlayer / ConfirmAudioPlayer missing on MainMenu")
		quit(1)
		return
	if not menu.sound_focus or not menu.sound_click:
		push_error("[TEST FAIL] focus.mp3 / click.mp3 failed to resolve")
		quit(1)
		return

	# =========================================================================
	# TEST 1: PRIMARY OPTION TEXT
	# =========================================================================
	print("\n--- TEST 1: PRIMARY OPTION TEXT ---")
	if menu.start_option_label.text != "KICK IT TO START!":
		push_error("[TEST FAIL] Primary option text mismatch: %s" % menu.start_option_label.text)
		quit(1)
		return
	print("[TEST PASS] Primary option is exactly KICK IT TO START!.")

	# =========================================================================
	# TEST 2: INITIAL FOCUS IS SILENT
	# =========================================================================
	print("\n--- TEST 2: INITIAL FOCUS SILENCE ---")
	menu.start_menu_sequence()
	menu.skip_splash()
	await process_frame

	if menu.selected_option != menu.MenuOption.START_GAME:
		push_error("[TEST FAIL] Default selection should be START_GAME")
		quit(1)
		return
	if menu.focus_audio_player.playing:
		push_error("[TEST FAIL] focus.mp3 played merely because the menu became visible")
		quit(1)
		return
	print("[TEST PASS] Menu reveal with default selection does not play focus.mp3.")

	# =========================================================================
	# TEST 3: KEYBOARD NAVIGATION -> FOCUS SOUND + GLITCH ONCE
	# =========================================================================
	print("\n--- TEST 3: KEYBOARD NAVIGATION FOCUS FEEDBACK ---")
	menu.focus_audio_player.stop()
	var nav_target_label: Label = menu.high_score_option_label
	var base_x = nav_target_label.position.x

	menu._navigate_option(1) # START_GAME -> HIGH_SCORE
	if menu.selected_option != menu.MenuOption.HIGH_SCORE:
		push_error("[TEST FAIL] Navigation did not select HIGH_SCORE")
		quit(1)
		return
	if not menu.focus_audio_player.playing:
		push_error("[TEST FAIL] Navigating to a new option did not play focus.mp3")
		quit(1)
		return
	if not nav_target_label.has_meta("glitch_tween"):
		push_error("[TEST FAIL] Navigating to a new option did not trigger a focus glitch")
		quit(1)
		return
	print("[TEST PASS] Keyboard navigation to a new option plays focus.mp3 and triggers a glitch.")

	# =========================================================================
	# TEST 4: MOUSE HOVER FOCUS FEEDBACK + NO RETRIGGER ON SAME OPTION
	# =========================================================================
	print("\n--- TEST 4: MOUSE HOVER FOCUS FEEDBACK + RETRIGGER GUARD ---")
	menu.focus_audio_player.stop()
	menu._on_option_mouse_hover(menu.MenuOption.EXIT)
	if menu.selected_option != menu.MenuOption.EXIT:
		push_error("[TEST FAIL] Mouse hover did not change selection to EXIT")
		quit(1)
		return
	if not menu.focus_audio_player.playing:
		push_error("[TEST FAIL] Mouse hover changing selection did not play focus.mp3")
		quit(1)
		return
	print("[TEST PASS] Mouse hover changing selection plays focus.mp3.")

	menu.focus_audio_player.stop()
	menu._on_option_mouse_hover(menu.MenuOption.EXIT) # same option again, still hovered
	if menu.focus_audio_player.playing:
		push_error("[TEST FAIL] Re-hovering the already-selected option retriggered focus.mp3")
		quit(1)
		return
	print("[TEST PASS] Continued hover over the same option does not retrigger focus feedback.")

	# =========================================================================
	# TEST 5: CONFIRM FEEDBACK (TOGGLE_WINDOW) + DOUBLE-CONFIRM GUARD
	# =========================================================================
	print("\n--- TEST 5: CONFIRM FEEDBACK + REPEATED-CONFIRM GUARD ---")
	menu._on_option_mouse_hover(menu.MenuOption.TOGGLE_WINDOW)
	menu.confirm_audio_player.stop()

	menu._activate_selected_option()
	if not menu.confirm_audio_player.playing:
		push_error("[TEST FAIL] Confirming an option did not play click.mp3")
		quit(1)
		return
	if not menu.is_confirming:
		push_error("[TEST FAIL] Confirming TOGGLE_WINDOW did not set the confirm guard")
		quit(1)
		return

	# Simulate a held/repeated ENTER while the confirm delay is in flight.
	menu.confirm_audio_player.stop()
	menu._activate_selected_option()
	menu._activate_selected_option()
	if menu.confirm_audio_player.playing:
		push_error("[TEST FAIL] Repeated confirmation during the confirm delay replayed click.mp3")
		quit(1)
		return
	print("[TEST PASS] Confirm plays click.mp3 once and repeated confirmation is guarded.")

	await create_timer(menu.CONFIRM_ACTION_DELAY + 0.1).timeout
	if menu.is_confirming:
		push_error("[TEST FAIL] Confirm guard never cleared -- FULL SCREEN / WINDOW action did not execute")
		quit(1)
		return
	print("[TEST PASS] FULL SCREEN / WINDOW executes once after the confirm delay and clears the guard.")

	# =========================================================================
	# TEST 6: KICK IT TO START! STILL ENTERS STORY INTRO FLOW (SYNCHRONOUS)
	# =========================================================================
	print("\n--- TEST 6: KICK IT TO START! STILL TRANSITIONS IMMEDIATELY ---")
	menu._on_option_mouse_hover(menu.MenuOption.START_GAME)
	menu.confirm_audio_player.stop()
	menu._activate_selected_option()
	if menu.current_state != menu.MenuState.TRANSITIONING_TO_GAME:
		push_error("[TEST FAIL] KICK IT TO START! did not transition immediately (no added latency)")
		quit(1)
		return
	if not menu.confirm_audio_player.playing:
		push_error("[TEST FAIL] KICK IT TO START! confirmation did not play click.mp3")
		quit(1)
		return
	print("[TEST PASS] KICK IT TO START! confirms with click.mp3 and starts the fade with no added latency.")

	print("\n========================================================")
	print("ALL MAIN MENU POLISH II TESTS PASSED CLEANLY.")
	print("========================================================")
	quit(0)
