extends SceneTree

# ==============================================================================
# AUTOMATED VALIDATION TEST: STARTUP -- PHOTOSENSITIVITY / EPILEPSY WARNING
# ==============================================================================
# Verifies the new warning screen appears before everything else on a normal
# launch (including the existing MetalLabs logo, which lives inside
# MainMenu's own MenuState.SPLASH), that it never animates/flashes/glows
# itself (the WARNING title is a plain static Label, never BBCode/rainbow),
# that the joke line IS the existing RichTextLabel [rainbow] BBCode pattern
# and nothing else on the screen uses it, that any key or a left click
# advances exactly once into the existing MetalLabs logo flow, and that
# disabling it (or disabling main_menu_enabled, since this screen is a
# prefix to that flow, not an independent feature) preserves the exact
# existing boot behavior.

func _key(keycode: int) -> InputEventKey:
	var ev = InputEventKey.new()
	ev.pressed = true
	ev.keycode = keycode
	return ev

func _click() -> InputEventMouseButton:
	var ev = InputEventMouseButton.new()
	ev.pressed = true
	ev.button_index = MOUSE_BUTTON_LEFT
	return ev

func _new_arena() -> Node:
	var arena_scene = load("res://src/greybox_arena.tscn")
	var arena = arena_scene.instantiate()
	root.add_child(arena)
	return arena

func _fail(msg: String) -> void:
	push_error("[TEST FAIL] %s" % msg)
	quit(1)

func _init() -> void:
	print("[TEST] Initializing Photosensitivity Warning Screen Test...")

	# --------------------------------------------------------------------------
	# 1. Normal startup: warning appears first, MetalLabs logo (MainMenu's
	# SPLASH state) has not started yet.
	# --------------------------------------------------------------------------
	print("\n--- TEST 1: WARNING APPEARS FIRST ON NORMAL STARTUP ---")
	var arena = _new_arena()
	await process_frame
	await process_frame
	if not arena.photosensitivity_warning:
		_fail("PhotosensitivityWarning node missing from greybox_arena!")
		return
	if not arena.photosensitivity_warning.is_active or not arena.photosensitivity_warning.visible:
		_fail("Warning screen should be active/visible immediately on a normal launch!")
		return
	if arena.main_menu.current_state != arena.main_menu.MenuState.INACTIVE:
		_fail("MainMenu (and its MetalLabs logo) must not start before the warning is dismissed, got state %s!" % arena.main_menu.current_state)
		return
	if arena.main_menu.visible:
		_fail("MainMenu must not be visible before the warning is dismissed!")
		return
	print("[TEST PASS] Warning screen is the very first thing shown; MetalLabs logo has not started.")

	# --------------------------------------------------------------------------
	# 2. Static presentation: the WARNING title is a plain Label (no BBCode/
	# rainbow); only the joke line uses RichTextLabel + [rainbow].
	# --------------------------------------------------------------------------
	print("\n--- TEST 2: WARNING TITLE IS STATIC, ONLY THE JOKE LINE IS RAINBOW ---")
	var title = arena.photosensitivity_warning.get_node_or_null("Layout/WarningTitle")
	var sub = arena.photosensitivity_warning.get_node_or_null("Layout/SubHeading")
	var body = arena.photosensitivity_warning.get_node_or_null("Layout/BodyText")
	var joke = arena.photosensitivity_warning.get_node_or_null("Layout/JokeLine")
	var play_safe = arena.photosensitivity_warning.get_node_or_null("Layout/PlayResponsibly")
	var hint = arena.photosensitivity_warning.get_node_or_null("Layout/ContinueHint")
	if not title or not sub or not body or not joke or not play_safe or not hint:
		_fail("One or more expected warning-screen labels are missing!")
		return
	if title is RichTextLabel or title.text.contains("[rainbow"):
		_fail("The WARNING title must never be rainbow/BBCode-animated!")
		return
	if title.text != "WARNING":
		_fail("WARNING title text mismatch, got '%s'!" % title.text)
		return
	if sub.text != "PHOTOSENSITIVITY / EPILEPSY":
		_fail("Secondary heading text mismatch, got '%s'!" % sub.text)
		return
	if body is RichTextLabel or body.text.contains("[rainbow"):
		_fail("The main warning body text must not be rainbow/BBCode-animated!")
		return
	if not body.text.contains("STOP PLAYING IMMEDIATELY"):
		_fail("Main warning body text is missing the required medical warning content!")
		return
	if not joke is RichTextLabel or not joke.bbcode_enabled:
		_fail("The joke line should be a RichTextLabel with BBCode enabled (existing [rainbow] pattern)!")
		return
	if not joke.text.contains("[rainbow") or not joke.text.contains("[/rainbow]"):
		_fail("The joke line should use the existing [rainbow]...[/rainbow] BBCode, got: %s" % joke.text)
		return
	if not joke.text.contains("MELTED RETINAS"):
		_fail("Joke line text mismatch -- should reuse the exact existing MetalLabs joke line!")
		return
	if not play_safe.text.begins_with("PLAY RESPONSIBLY"):
		_fail("'PLAY RESPONSIBLY' text mismatch, got '%s'!" % play_safe.text)
		return
	if not hint.text.contains("PRESS ANY KEY TO CONTINUE"):
		_fail("Continue hint text mismatch, got '%s'!" % hint.text)
		return
	var bg = arena.photosensitivity_warning.get_node_or_null("Background")
	if not bg or bg.color != Color(0, 0, 0, 1):
		_fail("Background should be solid black!")
		return
	print("[TEST PASS] WARNING/heading/body/PLAY RESPONSIBLY/hint are all static; only the joke line uses the existing [rainbow] BBCode.")

	# --------------------------------------------------------------------------
	# 3. Any keyboard key advances exactly once into the existing MetalLabs
	# logo flow.
	# --------------------------------------------------------------------------
	print("\n--- TEST 3: ANY KEY ADVANCES EXACTLY ONCE INTO THE METALLABS LOGO FLOW ---")
	var dismiss_count = [0]
	arena.photosensitivity_warning.warning_dismissed.connect(func(): dismiss_count[0] += 1)
	arena.photosensitivity_warning._unhandled_input(_key(KEY_A)) # not SPACE/ENTER -- must still work, it's genuinely ANY key
	if arena.photosensitivity_warning.visible or arena.photosensitivity_warning.is_active:
		_fail("Warning screen should be hidden immediately after any key is pressed!")
		return
	if dismiss_count[0] != 1:
		_fail("warning_dismissed should fire exactly once, fired %d times!" % dismiss_count[0])
		return
	if arena.main_menu.current_state != arena.main_menu.MenuState.SPLASH:
		_fail("Dismissing the warning should advance into the existing MetalLabs SPLASH state, got %s!" % arena.main_menu.current_state)
		return
	# A second, later key press must be a no-op (already dismissed).
	arena.photosensitivity_warning._unhandled_input(_key(KEY_B))
	if dismiss_count[0] != 1:
		_fail("A key press after the warning already dismissed re-fired warning_dismissed!")
		return
	print("[TEST PASS] Any key advances exactly once into the existing MetalLabs logo (MainMenu SPLASH) flow; further presses are inert.")

	# --------------------------------------------------------------------------
	# 4. A left mouse click also dismisses (matches every other existing
	# startup screen's generic mouse-confirm convention).
	# --------------------------------------------------------------------------
	print("\n--- TEST 4: LEFT MOUSE CLICK ALSO DISMISSES ---")
	var arena2 = _new_arena()
	await process_frame
	await process_frame
	arena2.photosensitivity_warning._unhandled_input(_click())
	if arena2.photosensitivity_warning.visible or arena2.photosensitivity_warning.is_active:
		_fail("A left mouse click should also dismiss the warning screen!")
		return
	if arena2.main_menu.current_state != arena2.main_menu.MenuState.SPLASH:
		_fail("Left-click dismissal should also advance into the MetalLabs SPLASH state!")
		return
	print("[TEST PASS] Left mouse click dismisses the warning exactly like a key press.")

	# --------------------------------------------------------------------------
	# 5. Disabling the warning preserves the EXACT existing boot behavior
	# (MetalLabs logo starts immediately).
	# --------------------------------------------------------------------------
	print("\n--- TEST 5: DISABLING THE WARNING PRESERVES EXISTING BOOT BEHAVIOR ---")
	var arena3 = load("res://src/greybox_arena.tscn").instantiate()
	arena3.photosensitivity_warning_enabled = false
	root.add_child(arena3)
	await process_frame
	await process_frame
	if arena3.photosensitivity_warning.visible or arena3.photosensitivity_warning.is_active:
		_fail("Disabled warning screen should never show!")
		return
	if arena3.main_menu.current_state != arena3.main_menu.MenuState.SPLASH:
		_fail("With the warning disabled, MainMenu's MetalLabs SPLASH should start immediately, got %s!" % arena3.main_menu.current_state)
		return
	print("[TEST PASS] photosensitivity_warning_enabled = false reproduces the exact pre-existing boot sequence.")

	# --------------------------------------------------------------------------
	# 6. The warning is a prefix to the Main Menu flow, not an independent
	# feature: disabling main_menu_enabled also skips it (existing tests that
	# already jump straight past the menu need no changes).
	# --------------------------------------------------------------------------
	print("\n--- TEST 6: WARNING IS SKIPPED WHEN main_menu_enabled IS FALSE ---")
	var arena4 = load("res://src/greybox_arena.tscn").instantiate()
	arena4.main_menu_enabled = false
	arena4.story_intro_enabled = false
	root.add_child(arena4)
	await process_frame
	await process_frame
	if arena4.photosensitivity_warning.visible or arena4.photosensitivity_warning.is_active:
		_fail("Warning screen should not show when main_menu_enabled is false!")
		return
	if arena4.current_stage != arena4.StageID.STAGE_1_DEEP_SPACE:
		_fail("With main_menu_enabled and story_intro_enabled both false, Stage 1 should start immediately, got stage %s!" % arena4.current_stage)
		return
	print("[TEST PASS] Warning screen is skipped whenever main_menu_enabled is false, matching every existing test that already bypasses the menu.")

	# --------------------------------------------------------------------------
	# 7. RELEASE POLISH CUT 1: the Warning screen is boot-only -- the one-shot
	# static skip flag (armed by Fortress's own "return to Main Menu" paths
	# before a full scene reload) must skip the warning exactly once, and
	# never suppress it on any later, unrelated boot.
	# --------------------------------------------------------------------------
	print("\n--- TEST 7: skip_on_next_load SKIPS THE WARNING EXACTLY ONCE ---")
	PhotosensitivityWarning.skip_on_next_load = true
	var arena5 = load("res://src/greybox_arena.tscn").instantiate()
	root.add_child(arena5)
	await process_frame
	await process_frame
	if arena5.photosensitivity_warning.visible or arena5.photosensitivity_warning.is_active:
		_fail("skip_on_next_load should have skipped the Warning screen on this boot!")
		return
	if arena5.main_menu.current_state != arena5.main_menu.MenuState.SPLASH:
		_fail("Skipping the Warning via skip_on_next_load should still reach the existing MetalLabs SPLASH state, got %s!" % arena5.main_menu.current_state)
		return
	if PhotosensitivityWarning.skip_on_next_load:
		_fail("skip_on_next_load must be consumed (reset to false) after being used, not stay armed forever!")
		return
	var arena6 = load("res://src/greybox_arena.tscn").instantiate()
	root.add_child(arena6)
	await process_frame
	await process_frame
	if not arena6.photosensitivity_warning.is_active or not arena6.photosensitivity_warning.visible:
		_fail("A later, unrelated boot must show the Warning screen normally -- the flag must not stay armed!")
		return
	print("[TEST PASS] skip_on_next_load skips the Warning screen exactly once and never affects a later boot.")

	print("\n========================================================")
	print("ALL PHOTOSENSITIVITY WARNING SCREEN TESTS PASSED CLEANLY.")
	print("========================================================")
	quit(0)
