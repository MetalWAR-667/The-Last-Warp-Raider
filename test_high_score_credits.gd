extends SceneTree

# HIGH SCORE + CREDITS CUT: combined screen (Top10 + Credits + name entry +
# showcases) flow/UI tests, plus visual-only showcase reuse checks.

const TEST_SAVE_PATH: String = "user://top10_raiders.json"

func _delete_save_file() -> void:
	if FileAccess.file_exists(TEST_SAVE_PATH):
		DirAccess.remove_absolute(TEST_SAVE_PATH)

func _key(keycode: int) -> InputEventKey:
	var ev = InputEventKey.new()
	ev.pressed = true
	ev.keycode = keycode
	return ev

func _char(c: String) -> InputEventKey:
	var ev = InputEventKey.new()
	ev.pressed = true
	ev.unicode = c.unicode_at(0)
	return ev

# HIGH SCORE VISUAL RECOMPOSITION: Top10 rows are now real per-row Labels in
# a GridContainer (rank+name / dots / score columns), not one big multi-line
# Label -- concatenate all cell texts for the same content-level assertions
# the tests already made against the old single Top10List.text.
func _top10_combined_text(hsc) -> String:
	var parts: Array = []
	for child in hsc.top10_grid.get_children():
		parts.append(child.text)
	return " ".join(parts)

func _init() -> void:
	print("[TEST] Starting High Score / Credits Test...")
	_delete_save_file()
	Leaderboard.reset_to_factory_defaults()

	var arena_scene = load("res://src/greybox_arena.tscn")
	var arena = arena_scene.instantiate()
	arena.intro_enabled = false
	arena.main_menu_enabled = false
	arena.story_intro_enabled = false
	root.add_child(arena)
	await process_frame
	await process_frame

	var hsc = arena.high_score_credits
	if not hsc:
		push_error("[TEST FAIL] HighScoreCredits node missing from greybox_arena")
		quit(1)
		return

	# =========================================================================
	# TEST 1: MAIN MENU -> HIGH SCORE IS VIEW-ONLY, NEVER TOUCHES LEADERBOARD
	# =========================================================================
	print("\n--- TEST 1: VIEW-ONLY OPEN NEVER MUTATES LEADERBOARD ---")
	var entries_before = Leaderboard.load_entries()
	hsc.open_view_only()
	await process_frame
	if not hsc.is_open or hsc.state != hsc.ScreenState.RESULT:
		push_error("[TEST FAIL] open_view_only() should open directly into the RESULT (Top10+Credits) state")
		quit(1)
		return
	var entries_after = Leaderboard.load_entries()
	if entries_after != entries_before:
		push_error("[TEST FAIL] view-only open must never mutate the persisted leaderboard")
		quit(1)
		return
	print("[TEST PASS] View-only open shows the combined screen directly and never mutates the leaderboard.")

	# =========================================================================
	# TEST 2: TOP10 LIST IS POPULATED FROM REAL LEADERBOARD DATA
	# =========================================================================
	print("\n--- TEST 2: TOP10 POPULATED FROM LEADERBOARD ---")
	if not _top10_combined_text(hsc).contains("MINTER"):
		push_error("[TEST FAIL] Top10 list should display the factory-default leader (MINTER)")
		quit(1)
		return
	print("[TEST PASS] Top10 panel correctly reflects real leaderboard data.")

	# =========================================================================
	# TEST 3: ESC FROM VIEW-ONLY RETURNS TO MAIN MENU (SIGNAL FIRES)
	# =========================================================================
	print("\n--- TEST 3: ESC RETURNS TO MAIN MENU ---")
	var back_signal_fired = [false]
	hsc.back_to_main_menu_requested.connect(func(): back_signal_fired[0] = true)
	hsc._unhandled_input(_key(KEY_ESCAPE))
	if not back_signal_fired[0]:
		push_error("[TEST FAIL] ESC on the result screen should emit back_to_main_menu_requested")
		quit(1)
		return
	print("[TEST PASS] ESC on the combined screen requests a return to Main Menu.")

	# =========================================================================
	# TEST 4: close() FULLY TEARS DOWN (NOT OPEN, SHOWCASES STOPPED)
	# =========================================================================
	print("\n--- TEST 4: CLOSE TEARS DOWN CLEANLY ---")
	hsc.close()
	if hsc.is_open or hsc.ui.visible:
		push_error("[TEST FAIL] close() should hide the UI and clear is_open")
		quit(1)
		return
	if hsc.showcase_camera.current:
		push_error("[TEST FAIL] close() should turn off the showcase camera")
		quit(1)
		return
	print("[TEST PASS] close() cleanly tears down the screen and stops showcases.")

	# =========================================================================
	# TEST 5: RUN COMPLETION WITH A NON-QUALIFYING SCORE SKIPS NAME ENTRY
	# =========================================================================
	print("\n--- TEST 5: NON-QUALIFYING SCORE SKIPS NAME ENTRY ---")
	hsc.open_for_completion(1) # below even 10th place (2000)
	await process_frame
	if hsc.state != hsc.ScreenState.RESULT:
		push_error("[TEST FAIL] A non-qualifying score should go straight to the result screen")
		quit(1)
		return
	hsc.close()
	print("[TEST PASS] Non-qualifying run completion skips name entry and shows the result directly.")

	# =========================================================================
	# TEST 6: RUN COMPLETION WITH A QUALIFYING SCORE SHOWS NAME ENTRY FIRST
	# =========================================================================
	print("\n--- TEST 6: QUALIFYING SCORE SHOWS NAME ENTRY ---")
	hsc.open_for_completion(99999)
	if hsc.state != hsc.ScreenState.NAME_ENTRY or not hsc.name_entry_overlay.visible:
		push_error("[TEST FAIL] A qualifying score should show the name entry overlay first")
		quit(1)
		return
	print("[TEST PASS] A qualifying score correctly shows name entry before the result screen.")

	# =========================================================================
	# TEST 7: NAME ENTRY -- TYPING, BACKSPACE, 10-CHAR CAP, ALLOWED CHARS
	# =========================================================================
	print("\n--- TEST 7: NAME ENTRY TYPING / BACKSPACE / CAP / CHAR FILTER ---")
	for c in "METALWAR12345": # 13 chars, should clamp at 10
		hsc._unhandled_input(_char(c))
	if hsc.entered_name.length() != Leaderboard.MAX_NAME_LENGTH:
		push_error("[TEST FAIL] Name entry should stop accepting input at MAX_NAME_LENGTH, got '%s'" % hsc.entered_name)
		quit(1)
		return
	hsc._unhandled_input(_key(KEY_BACKSPACE))
	if hsc.entered_name.length() != Leaderboard.MAX_NAME_LENGTH - 1:
		push_error("[TEST FAIL] Backspace should remove exactly one character")
		quit(1)
		return
	var len_before_symbol = hsc.entered_name.length()
	hsc._unhandled_input(_char("!"))
	if hsc.entered_name.length() != len_before_symbol:
		push_error("[TEST FAIL] Disallowed characters (e.g. '!') must be rejected")
		quit(1)
		return
	print("[TEST PASS] Name entry correctly types, backspaces, caps at 10 chars, and rejects disallowed characters.")

	# =========================================================================
	# TEST 8: ENTER CONFIRMS NAME ENTRY, INSERTS INTO LEADERBOARD, SHOWS RESULT
	# =========================================================================
	print("\n--- TEST 8: ENTER CONFIRMS AND INSERTS INTO LEADERBOARD ---")
	var typed_name = hsc.entered_name
	hsc._unhandled_input(_key(KEY_ENTER))
	await process_frame
	if hsc.state != hsc.ScreenState.RESULT or hsc.name_entry_overlay.visible:
		push_error("[TEST FAIL] ENTER should confirm name entry and move to the result screen")
		quit(1)
		return
	var saved_entries = Leaderboard.load_entries()
	var found = false
	for e in saved_entries:
		if e["name"] == typed_name and e["score"] == 99999:
			found = true
	if not found:
		push_error("[TEST FAIL] Confirmed name entry should be persisted into the leaderboard")
		quit(1)
		return
	print("[TEST PASS] ENTER confirms the typed name, persists the new entry, and shows the result screen.")
	hsc.close()
	Leaderboard.reset_to_factory_defaults()

	# =========================================================================
	# TEST 9: EMPTY NAME ON CONFIRM FALLS BACK TO 'SAM'
	# =========================================================================
	print("\n--- TEST 9: EMPTY NAME ON CONFIRM FALLS BACK TO SAM ---")
	hsc.open_for_completion(88888)
	if hsc.state != hsc.ScreenState.NAME_ENTRY:
		push_error("[TEST FAIL] Test setup: expected name entry for a qualifying score")
		quit(1)
		return
	hsc._unhandled_input(_key(KEY_ENTER)) # confirm with nothing typed
	await process_frame
	var entries_with_fallback = Leaderboard.load_entries()
	var fallback_found = false
	for e in entries_with_fallback:
		if e["name"] == Leaderboard.FALLBACK_NAME and e["score"] == 88888:
			fallback_found = true
	if not fallback_found:
		push_error("[TEST FAIL] Confirming with an empty name should fall back to '%s'" % Leaderboard.FALLBACK_NAME)
		quit(1)
		return
	print("[TEST PASS] Confirming an empty name falls back to the safe default name.")
	hsc.close()
	Leaderboard.reset_to_factory_defaults()

	# =========================================================================
	# TEST 10: ESC DURING NAME ENTRY CONFIRMS RATHER THAN DISCARDING THE SCORE
	# =========================================================================
	print("\n--- TEST 10: ESC DURING NAME ENTRY CONFIRMS (NEVER DISCARDS) ---")
	hsc.open_for_completion(77777)
	hsc._unhandled_input(_char("S"))
	hsc._unhandled_input(_char("A"))
	hsc._unhandled_input(_char("M"))
	hsc._unhandled_input(_key(KEY_ESCAPE))
	await process_frame
	if hsc.state != hsc.ScreenState.RESULT:
		push_error("[TEST FAIL] ESC during name entry should still confirm and move to the result screen")
		quit(1)
		return
	var entries_after_esc = Leaderboard.load_entries()
	var esc_score_found = false
	for e in entries_after_esc:
		if e["score"] == 77777:
			esc_score_found = true
	if not esc_score_found:
		push_error("[TEST FAIL] ESC during name entry must never silently discard a qualifying score")
		quit(1)
		return
	print("[TEST PASS] ESC during name entry confirms with whatever was typed -- the score is never lost.")
	hsc.close()
	Leaderboard.reset_to_factory_defaults()

	# =========================================================================
	# TEST 11: TOP10 STAYS STATIC WHILE CREDITS SCROLL (INDEPENDENT MOTION)
	# =========================================================================
	print("\n--- TEST 11: TOP10 STATIC WHILE CREDITS SCROLL ---")
	hsc.open_view_only()
	await process_frame
	var top10_text_before = _top10_combined_text(hsc)
	var credits_y_before = hsc.credits_content.position.y
	hsc._process(1.0) # simulate 1 second of frame time directly
	if _top10_combined_text(hsc) != top10_text_before:
		push_error("[TEST FAIL] Top10 list text must never change while the screen is open")
		quit(1)
		return
	if hsc.credits_content.position.y == credits_y_before:
		push_error("[TEST FAIL] Credits content should have moved (scrolled) after simulated time")
		quit(1)
		return
	print("[TEST PASS] Top10 remains static while Credits scroll independently.")

	# =========================================================================
	# TEST 12: CREDITS SCROLL LOOPS (WRAPS BACK INTO VIEW, NEVER STOPS)
	# =========================================================================
	print("\n--- TEST 12: CREDITS SCROLL LOOPS FOREVER ---")
	for i in range(400): # force well past one full scroll cycle
		hsc._process(1.0)
	if hsc.credits_content.position.y < -hsc.credits_content.size.y:
		push_error("[TEST FAIL] Credits scroll should wrap back into view instead of scrolling away forever")
		quit(1)
		return
	print("[TEST PASS] Credits scroll loops indefinitely instead of running off-screen.")

	# =========================================================================
	# TEST 13: RETURN TO MAIN MENU LEAVES THE SCENE TREE UNPAUSED
	# =========================================================================
	print("\n--- TEST 13: TREE NOT LEFT PAUSED ---")
	if paused:
		push_error("[TEST FAIL] SceneTree should never be paused by the High Score/Credits screen")
		quit(1)
		return
	print("[TEST PASS] SceneTree is never left paused by this screen.")
	hsc.close()

	# =========================================================================
	# TEST 14: SHOWCASES ARE VISUAL-ONLY (NO AREA3D/COLLISION ON SPAWNED NODES)
	# =========================================================================
	print("\n--- TEST 14: SHOWCASES ARE VISUAL-ONLY, NO GAMEPLAY HITBOXES ---")
	hsc.open_view_only()
	await process_frame
	hsc._process(0.01)
	var left_node = hsc.showcase_left_state.get("node")
	var right_node = hsc.showcase_right_state.get("node")
	if not left_node or not right_node:
		push_error("[TEST FAIL] Both showcase slots should have spawned a visual node")
		quit(1)
		return
	if left_node is Area3D or right_node is Area3D:
		push_error("[TEST FAIL] Showcase nodes must be visual-only, never Area3D gameplay enemies")
		quit(1)
		return
	print("[TEST PASS] Showcase slots reuse visual-only Node3D scripts -- no Area3D/hitbox/AI instantiated.")

	# =========================================================================
	# TEST 15: DUAL SLOTS SHOW DIFFERENT SUBJECTS (PHASE-OFFSET, NOT IDENTICAL)
	# =========================================================================
	print("\n--- TEST 15: DUAL SHOWCASE SLOTS ARE PHASE-OFFSET ---")
	if hsc.showcase_left_state["index"] == hsc.showcase_right_state["index"]:
		push_error("[TEST FAIL] Left and right showcase slots should not start on the same subject index")
		quit(1)
		return
	print("[TEST PASS] Left/right showcase slots are phase-offset (different subjects/cycle position).")

	# =========================================================================
	# TEST 16: SHOWCASE CYCLES THROUGH ALL 6 SUBJECTS AND LOOPS FOREVER
	# =========================================================================
	print("\n--- TEST 16: SHOWCASE CYCLES ALL 6 SUBJECTS, LOOPS ---")
	var seen_indices = {}
	var start_index = hsc.showcase_left_state["index"]
	seen_indices[start_index] = true
	var full_cycle_seconds = (hsc.SHOWCASE_FADE_DURATION * 2.0 + hsc.SHOWCASE_DISPLAY_DURATION) * hsc.SHOWCASE_SCRIPTS.size() + 1.0
	var elapsed = 0.0
	var step = 0.05
	while elapsed < full_cycle_seconds:
		hsc._process(step)
		elapsed += step
		seen_indices[hsc.showcase_left_state["index"]] = true
	if seen_indices.size() != hsc.SHOWCASE_SCRIPTS.size():
		push_error("[TEST FAIL] Showcase should cycle through all %d subjects, saw %d" % [hsc.SHOWCASE_SCRIPTS.size(), seen_indices.size()])
		quit(1)
		return
	if not hsc.showcase_left_state.get("node"):
		push_error("[TEST FAIL] Showcase should keep looping (a node should still be active after a full cycle)")
		quit(1)
		return
	print("[TEST PASS] Showcase cycles through all 6 subjects and keeps looping indefinitely.")

	# =========================================================================
	# RELEASE POLISH CUT 1 -- TEST 16b: CLOSING RESETS THE SHOWCASE CYCLE TO
	# ITS CANONICAL STARTING PAIR/POSITION (TEST 16 above deliberately cycled
	# it several subjects forward -- a fresh opening must never begin
	# "already advanced").
	# =========================================================================
	print("\n--- TEST 16b: CLOSE RESETS SHOWCASE CYCLE TO CANONICAL START ---")
	# Force the cycle position away from its canonical start (whatever TEST 16
	# above happened to leave it at -- a full cycle can legitimately land back
	# on index 0/3) so this test proves close() itself resets it, not luck.
	hsc.showcase_left_state["index"] = 2
	hsc.showcase_left_state["elapsed"] = 1.5
	hsc.showcase_right_state["index"] = 5
	hsc.showcase_right_state["elapsed"] = 2.0
	hsc.close()
	if hsc.showcase_left_state["index"] != 0 or hsc.showcase_left_state["elapsed"] != 0.0:
		push_error("[TEST FAIL] close() should reset the left showcase slot back to its canonical index (0) and elapsed (0.0)")
		quit(1)
		return
	if hsc.showcase_right_state["index"] != 3 or hsc.showcase_right_state["elapsed"] != 0.0:
		push_error("[TEST FAIL] close() should reset the right showcase slot back to its canonical index (3) and elapsed (0.0)")
		quit(1)
		return
	print("[TEST PASS] Closing the screen resets the showcase cycle to its canonical starting pair/position -- the next opening never begins already advanced.")

	# =========================================================================
	# TEST 17: CLOSING AND REOPENING LEAVES NO LEAKED SHOWCASE NODES
	# =========================================================================
	print("\n--- TEST 17: CLEAN CLOSE/REOPEN, NO LEAKED SHOWCASE NODES ---")
	var left_mount = hsc.left_mount
	var right_mount = hsc.right_mount
	hsc.close()
	await process_frame # queue_free() defers removal to end-of-frame
	if left_mount.get_child_count() != 0 or right_mount.get_child_count() != 0:
		push_error("[TEST FAIL] close() should free showcase nodes -- mounts should be empty")
		quit(1)
		return
	hsc.open_view_only()
	await process_frame
	hsc._process(0.01)
	if left_mount.get_child_count() != 1 or right_mount.get_child_count() != 1:
		push_error("[TEST FAIL] Reopening should spawn exactly one fresh showcase node per slot, no leaks/duplicates")
		quit(1)
		return
	print("[TEST PASS] Close/reopen cycle leaves no leaked showcase nodes -- exactly one fresh node per slot.")
	hsc.close()

	# =========================================================================
	# TEST 18: PAUSE MENU CANNOT OPEN WHILE HIGH SCORE SCREEN IS OPEN
	# =========================================================================
	print("\n--- TEST 18: PAUSE MENU GUARDED WHILE HIGH SCORE SCREEN OPEN ---")
	arena.main_menu_enabled = false
	arena.story_intro_enabled = false
	if arena.main_menu:
		arena.main_menu.visible = false # test 3's ESC legitimately transitioned back to Main Menu; return to gameplay for this unrelated guard check
	arena._start_stage(arena.StageID.STAGE_1_DEEP_SPACE)
	arena.is_intro_active = false # bypass Run Intro's transient lock, unrelated to this guard
	if arena.player:
		arena.player.is_lethal_disabled = false # bypass incidental gameplay damage from earlier tests, unrelated to this guard
	if not arena._can_open_pause_menu():
		push_error("[TEST FAIL] Test setup: Pause Menu should be openable during normal gameplay")
		quit(1)
		return
	hsc.open_view_only()
	await process_frame
	if arena._can_open_pause_menu():
		push_error("[TEST FAIL] Pause Menu must not be openable while the High Score/Credits screen is open")
		quit(1)
		return
	print("[TEST PASS] Pause Menu correctly refuses to open while the High Score/Credits screen is open.")
	hsc.close()

	# =========================================================================
	# TEST 19: MAIN MENU -> HIGH SCORE HIDES THE AMBIENT LAYER SO SHOWCASES ARE
	# ACTUALLY VISIBLE (CORRECTIVE: the previous cut's showcases spawned/rotated
	# correctly but were invisible on screen -- Main Menu's own opaque artwork
	# and the live gameplay HUD/starfield/sky sat on top of the 3D viewport,
	# fully occluding them). Restored exactly when returning to Main Menu.
	# =========================================================================
	print("\n--- TEST 19: AMBIENT LAYER HIDDEN WHILE OPEN, RESTORED ON RETURN ---")
	var arena2_scene = load("res://src/greybox_arena.tscn")
	var arena2 = arena2_scene.instantiate()
	arena2.intro_enabled = false
	arena2.photosensitivity_warning_enabled = false
	arena2.main_menu_enabled = true
	arena2.godot_splash_enabled = false
	arena2.story_intro_enabled = false
	root.add_child(arena2)
	await process_frame
	await process_frame
	arena2.main_menu.skip_splash()
	await process_frame

	var hud2 = arena2.get_node_or_null("CanvasLayer")
	var env2 = arena2.world_environment.environment if arena2.world_environment else null
	var mode_before = env2.background_mode if env2 else -1

	if not arena2.main_menu.visible:
		push_error("[TEST FAIL] Test setup: Main Menu should be visible before requesting High Score")
		quit(1)
		return
	arena2.main_menu.high_score_requested.emit()
	await process_frame

	if arena2.main_menu.visible:
		push_error("[TEST FAIL] Main Menu should be hidden while the High Score screen is open (was occluding showcases)")
		quit(1)
		return
	if hud2 and hud2.visible:
		push_error("[TEST FAIL] Live gameplay HUD should be hidden while the High Score screen is open")
		quit(1)
		return
	if arena2.starfield and arena2.starfield.visible:
		push_error("[TEST FAIL] Starfield node should be hidden while the High Score screen is open")
		quit(1)
		return
	if arena2.celestial_body and arena2.celestial_body.visible:
		push_error("[TEST FAIL] CelestialBody should be hidden while the High Score screen is open")
		quit(1)
		return
	if env2 and env2.background_mode == mode_before and mode_before == Environment.BG_SKY:
		push_error("[TEST FAIL] The Stage 1 sky background should be swapped away while the High Score screen is open")
		quit(1)
		return
	print("[TEST PASS] Main Menu / gameplay HUD / starfield / celestial body / sky background are all hidden so the showcase models are actually visible.")

	arena2.high_score_credits._unhandled_input(_key(KEY_ESCAPE))
	await process_frame

	if not arena2.main_menu.visible:
		push_error("[TEST FAIL] Main Menu should be visible again after returning from the High Score screen")
		quit(1)
		return
	if hud2 and not hud2.visible:
		push_error("[TEST FAIL] Live gameplay HUD should be restored after returning to Main Menu")
		quit(1)
		return
	if arena2.starfield and not arena2.starfield.visible:
		push_error("[TEST FAIL] Starfield should be restored after returning to Main Menu")
		quit(1)
		return
	if env2 and mode_before != -1 and env2.background_mode != mode_before:
		push_error("[TEST FAIL] The original sky background mode should be restored exactly after returning to Main Menu")
		quit(1)
		return
	print("[TEST PASS] Returning to Main Menu restores Main Menu visibility, gameplay HUD, starfield, and the original sky background exactly.")

	# =========================================================================
	# RELEASE POLISH CUT 1 -- TEST 19b: A MANUAL MAIN MENU -> HIGH SCORE
	# VIEWING RETURNS DIRECTLY TO MAIN MENU, NEVER REPLAYING THE METALLABS
	# SPLASH (this arena2/main_menu never actually left MENU_ACTIVE -- it was
	# only hidden behind the showcase screen the whole time).
	# =========================================================================
	print("\n--- TEST 19b: MANUAL HIGH SCORE EXIT DOES NOT REPLAY THE METALLABS SPLASH ---")
	if arena2.main_menu.current_state != arena2.main_menu.MenuState.MENU_ACTIVE:
		push_error("[TEST FAIL] A manual Main Menu -> High Score/Credits viewing must return directly to Main Menu (MENU_ACTIVE), not replay the MetalLabs splash -- got state %s!" % arena2.main_menu.current_state)
		quit(1)
		return
	print("[TEST PASS] Manual Main Menu -> High Score/Credits viewing returns directly to Main Menu without replaying the MetalLabs splash.")

	# =========================================================================
	# TEST 20: SHOWCASES NEVER REGISTER AS GAMEPLAY ENEMIES (NO WAVE/SCORE HOOKS)
	# =========================================================================
	print("\n--- TEST 20: SHOWCASES NEVER REGISTER AS GAMEPLAY ENEMIES ---")
	var score_before_showcases = arena2.current_score
	var kills_before_showcases = arena2.total_kills
	arena2.high_score_credits.open_view_only()
	await process_frame
	for i in range(10):
		arena2.high_score_credits._process(0.5) # force several showcase cycle transitions
	if arena2.current_score != score_before_showcases or arena2.total_kills != kills_before_showcases:
		push_error("[TEST FAIL] Showcase spawning/cycling must never affect score or kill counters")
		quit(1)
		return
	var targets_root = arena2.get_node_or_null("Targets")
	if targets_root and targets_root.get_child_count() != 0:
		push_error("[TEST FAIL] Showcase models must never be registered under the gameplay Targets root")
		quit(1)
		return
	arena2.high_score_credits.close()
	print("[TEST PASS] Showcase models never register as gameplay enemies -- no score/kill/Targets-root side effects.")

	# =========================================================================
	# RELEASE POLISH CUT 1 -- TEST 21: A GENUINE RUN-COMPLETION OPENING STILL
	# RETURNS THROUGH THE EXISTING METALLABS LOGO (the opposite branch from
	# TEST 19b above -- this is the intended contract for FIN, only the
	# manual Main Menu viewing path above is the new special case).
	# =========================================================================
	print("\n--- TEST 21: RUN-COMPLETION HIGH SCORE EXIT STILL REPLAYS THE METALLABS LOGO ---")
	var arena3 = load("res://src/greybox_arena.tscn").instantiate()
	arena3.intro_enabled = false
	arena3.photosensitivity_warning_enabled = false
	arena3.main_menu_enabled = true
	arena3.godot_splash_enabled = false
	arena3.story_intro_enabled = false
	root.add_child(arena3)
	await process_frame
	await process_frame
	arena3.main_menu.skip_splash()
	await process_frame
	arena3._finalize_run(1) # deliberately non-qualifying -- goes straight to RESULT, one ESC returns to Main Menu
	await process_frame
	if not arena3.high_score_credits.is_open:
		push_error("[TEST FAIL] Test setup: _finalize_run() should have opened the High Score/Credits screen")
		quit(1)
		return
	# Checked synchronously, before any further frame elapses: _start_main_menu()
	# -> main_menu.start_menu_sequence() sets current_state = SPLASH as its
	# very last (synchronous) step, and a slow intervening frame (real delta,
	# not a fixed step) could otherwise fast-forward straight through SPLASH /
	# MENU_REVEAL into MENU_ACTIVE before this gets a chance to observe it.
	arena3.high_score_credits._unhandled_input(_key(KEY_ESCAPE))
	if arena3.main_menu.current_state != arena3.main_menu.MenuState.SPLASH:
		push_error("[TEST FAIL] Returning from a genuine run-completion High Score/Credits screen should replay the existing MetalLabs SPLASH, got state %s!" % arena3.main_menu.current_state)
		quit(1)
		return
	print("[TEST PASS] A genuine run-completion High Score/Credits exit still returns through the existing MetalLabs logo, unaffected by the new manual-viewing special case.")

	_delete_save_file()
	Leaderboard.reset_to_factory_defaults()
	print("\n========================================================")
	print("ALL HIGH SCORE / CREDITS TESTS PASSED CLEANLY.")
	print("========================================================")
	quit(0)
