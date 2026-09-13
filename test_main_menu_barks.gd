extends SceneTree

# MICRO CUT: METAL MENU BARKS + MAIN MENU MUSIC LOOP
# MICRO CUT: METAL BARK PACING + INTERACTIVE URLS
# Focused regression coverage for the authorable bark pool, the simple
# typewriter lifecycle, 4.5s post-typewriter hold, native [url] hyperlink
# validation/dispatch, Main Menu enter/exit cleanup, and the stream-level
# music loop authority. No gameplay systems are touched.

# Test-only subclass that captures browser dispatch instead of launching a real
# browser. Production behavior (OS.shell_open) is unchanged.
class DispatchCaptureMenu extends MainMenu:
	var dispatched: Array[String] = []
	func _dispatch_bark_url(url: String) -> void:
		dispatched.append(url)

func _fail(msg: String) -> void:
	push_error("[TEST FAIL] " + msg)
	quit(1)

func _init() -> void:
	print("[TEST] Starting Metal Menu Barks + Main Menu Music Loop Test...")

	var menu_scene = load("res://src/main_menu.tscn")
	if not menu_scene:
		_fail("Could not load main_menu.tscn")
		return

	var menu: MainMenu = menu_scene.instantiate()
	menu.set_script(DispatchCaptureMenu)
	root.add_child(menu)
	await process_frame
	await process_frame

	var capture: DispatchCaptureMenu = menu as DispatchCaptureMenu
	if not capture:
		_fail("Could not install dispatch-capture test subclass")
		return

	if not menu.bark_bubble or not menu.bark_text:
		_fail("BarkBubble / BarkText nodes missing on MainMenu")
		return
	if not menu.bark_text is RichTextLabel:
		_fail("BarkText is not a RichTextLabel")
		return
	if not menu.bark_text.bbcode_enabled:
		_fail("BarkText BBCode must be enabled")
		return

	# =========================================================================
	# TEST 0: EFFECTIVE DEFAULT BARK HOLD TIME
	# =========================================================================
	print("\n--- TEST 0: EFFECTIVE DEFAULT HOLD TIME ---")
	if not is_equal_approx(menu.bark_hold_time, 4.5):
		_fail("Effective bark_hold_time should be 4.5s, got %f" % menu.bark_hold_time)
		return
	if menu.bark_text.mouse_filter != Control.MOUSE_FILTER_PASS:
		_fail("BarkText mouse_filter should be PASS so links work without blocking the menu")
		return
	if not menu.bark_text.meta_clicked.is_connected(menu._on_bark_text_meta_clicked):
		_fail("BarkText.meta_clicked is not connected to the bark URL handler")
		return
	print("[TEST PASS] Effective hold time is 4.5s; links wired with PASS mouse filter.")

	# Fast, deterministic typewriter timing for the tests.
	menu.bark_type_speed = 0.001
	menu.bark_hold_time = 0.1
	menu.bark_interval_min = 0.0
	menu.bark_interval_max = 0.0

	# =========================================================================
	# TEST 1: EMPTY ARRAY DOES NOTHING SAFELY
	# =========================================================================
	print("\n--- TEST 1: EMPTY BARK ARRAY ---")
	menu.barks = []
	menu._begin_barks()
	menu._bark_state = menu.BarkState.WAIT
	menu._bark_timer = 0.0
	menu._bark_wait_time = 0.0
	menu._process_barks(0.01)
	if menu.bark_bubble.visible:
		_fail("Empty bark array revealed the bubble")
		return
	if menu._bark_state != menu.BarkState.WAIT:
		_fail("Empty bark array did not settle back into WAIT")
		return
	print("[TEST PASS] Empty bark array idles safely (no bubble, no crash).")

	# =========================================================================
	# TEST 2: SINGLE BARK WORKS
	# =========================================================================
	print("\n--- TEST 2: SINGLE BARK ---")
	menu.barks = ["ONLY BARK"]
	menu._begin_barks()
	menu._process_barks(0.01) # WAIT -> start
	if not menu.bark_bubble.visible:
		_fail("Single bark did not show the bubble")
		return
	menu._process_barks(1.0) # fully reveal
	if menu.bark_text.text != "ONLY BARK":
		_fail("Single bark text mismatch: %s" % menu.bark_text.text)
		return
	print("[TEST PASS] Single bark shows and reveals correctly.")

	# =========================================================================
	# TEST 3: MULTIPLE BARKS WORK
	# =========================================================================
	print("\n--- TEST 3: MULTIPLE BARKS ---")
	menu.barks = ["A", "B", "C"]
	var seen := {}
	for i in range(60):
		seen[menu._pick_bark_index()] = true
	if seen.size() < 2:
		_fail("Multiple bark pool never varied selection")
		return
	print("[TEST PASS] Multiple bark pool selects across entries.")

	# =========================================================================
	# TEST 4: IMMEDIATE REPEAT IS AVOIDED
	# =========================================================================
	print("\n--- TEST 4: NO IMMEDIATE REPEAT ---")
	menu.barks = ["A", "B", "C"]
	menu._bark_last_index = -1
	var prev := -1
	var repeated := false
	for i in range(200):
		var idx = menu._pick_bark_index()
		if idx == prev:
			repeated = true
		prev = idx
	if repeated:
		_fail("Bark selection repeated the same bark immediately")
		return
	print("[TEST PASS] Bark selection never repeats the previous bark immediately.")

	# =========================================================================
	# TEST 5: TYPEWRITER RESOLVES TO EXACT AUTHORED TEXT (BBCode preserved)
	# =========================================================================
	print("\n--- TEST 5: TYPEWRITER EXACT TEXT ---")
	var authored := "HELLO [b]WORLD[/b]"
	menu.barks = [authored]
	menu._begin_barks()
	menu._process_barks(0.01) # WAIT -> TYPING (text set)
	var total = menu.bark_text.get_total_character_count()
	if total != 11:
		_fail("Expected 11 visible characters in authored text, got %d" % total)
		return
	# Partial reveal must actually be partial (guards against instant-complete
	# when RichTextLabel has not parsed the freshly-assigned text yet).
	menu.bark_type_speed = 0.1
	menu._process_barks(0.3)
	var mid = menu.bark_text.visible_characters
	if mid <= 0 or mid >= total:
		_fail("Typewriter did not reveal progressively (mid=%d, total=%d)" % [mid, total])
		return
	# Full reveal resolves to the exact authored BBCode source.
	menu.bark_type_speed = 0.001
	menu._process_barks(2.0)
	if menu.bark_text.text != authored:
		_fail("Typewriter text mismatch: %s" % menu.bark_text.text)
		return
	if menu.bark_text.visible_characters != -1:
		_fail("Typewriter did not fully reveal authored text")
		return
	print("[TEST PASS] Typewriter reveals progressively and resolves to exact authored BBCode text.")

	# =========================================================================
	# TEST 5B: BBCode URL RENDERS WITHOUT EXPOSING MARKUP
	# =========================================================================
	print("\n--- TEST 5B: BBCode URL RENDER ---")
	menu.barks = ["Read the [url=https://example.com]devlog[/url] now"]
	menu._begin_barks()
	menu._process_barks(0.01)
	menu._process_barks(2.0)
	var parsed = menu.bark_text.get_parsed_text()
	if parsed.find("[url") != -1 or parsed.find("[/url]") != -1:
		_fail("BBCode markup leaked into rendered text: %s" % parsed)
		return
	if parsed.find("devlog") == -1 or parsed.find("Read the") == -1:
		_fail("Rendered text lost its authored content: %s" % parsed)
		return
	print("[TEST PASS] [url] renders as plain visible text with no exposed markup.")

	# =========================================================================
	# TEST 6: FULL BARK REMAINS VISIBLE THROUGH HOLDING, THEN HIDES
	# =========================================================================
	print("\n--- TEST 6: VISIBLE DURING HOLD, HIDES AFTER ---")
	menu.barks = ["BYE"]
	menu._begin_barks()
	menu._process_barks(0.01) # start
	menu._process_barks(1.0)  # reveal -> HOLDING
	if menu._bark_state != menu.BarkState.HOLDING:
		_fail("Bark did not reach HOLDING after full reveal")
		return
	if not menu.bark_bubble.visible:
		_fail("Bubble should remain visible during HOLDING")
		return
	menu._process_barks(0.05) # still within hold time
	if not menu.bark_bubble.visible:
		_fail("Bubble hid before the hold time elapsed")
		return
	menu._process_barks(0.2)  # exceed hold -> hide
	if menu.bark_bubble.visible:
		_fail("Bubble stayed visible after hold time")
		return
	if menu._bark_state != menu.BarkState.WAIT:
		_fail("Bark sequence did not return to WAIT after hiding")
		return
	print("[TEST PASS] Full bark stays visible through HOLDING and hides after the hold.")

	# =========================================================================
	# TEST 7: LEAVING MAIN MENU STOPS BARK ACTIVITY
	# =========================================================================
	print("\n--- TEST 7: EXIT STOPS BARKS ---")
	menu.barks = ["X"]
	menu.start_menu_sequence()
	menu.skip_splash()
	menu._process(0.01)
	if not menu._barks_running:
		_fail("Barks did not arm while Main Menu was active")
		return
	menu._start_game_flow()
	menu._process(menu.MENU_MUSIC_FADE_OUT_DURATION + 0.05)
	if menu._barks_running:
		_fail("Barks kept running after leaving Main Menu")
		return
	if menu.bark_bubble.visible:
		_fail("Bark bubble still visible after leaving Main Menu")
		return
	print("[TEST PASS] Leaving Main Menu stops bark activity and hides the bubble.")

	# =========================================================================
	# TEST 8: RETURNING CREATES ONLY ONE ACTIVE SEQUENCE
	# =========================================================================
	print("\n--- TEST 8: CLEAN RE-ENTRY ---")
	menu.bark_interval_min = 100.0
	menu.bark_interval_max = 100.0
	menu.start_menu_sequence()
	if menu._barks_running:
		_fail("Barks were still running after start_menu_sequence reset")
		return
	menu.skip_splash()
	menu._process(0.01)
	if not menu._barks_running:
		_fail("Barks did not re-arm on returning to Main Menu")
		return
	if menu._bark_state != menu.BarkState.WAIT:
		_fail("Re-entered bark sequence did not start from a clean WAIT")
		return
	var bubble_nodes = menu.find_children("BarkBubble", "PanelContainer", false, false)
	if bubble_nodes.size() != 1:
		_fail("Expected exactly one BarkBubble node, found %d" % bubble_nodes.size())
		return
	print("[TEST PASS] Returning to Main Menu creates exactly one clean bark sequence.")

	# =========================================================================
	# TEST 9: NO BARK APPEARS AFTER MENU EXIT (gameplay handoff)
	# =========================================================================
	print("\n--- TEST 9: NO LEAK INTO GAMEPLAY ---")
	menu.barks = ["GAMEPLAY LEAK"]
	menu.bark_interval_min = 100.0
	menu.bark_interval_max = 100.0
	menu.start_menu_sequence()
	menu.skip_splash()
	menu._process(0.01) # arm, but far from first bark
	menu.selected_option = menu.MenuOption.START_GAME
	menu._activate_selected_option()
	menu._process(menu.MENU_MUSIC_FADE_OUT_DURATION + 0.05)
	for i in range(50):
		menu._process(1.0)
	if menu.bark_bubble.visible:
		_fail("Bark bubble appeared after menu exit")
		return
	if menu._barks_running:
		_fail("Bark sequence survived into gameplay")
		return
	print("[TEST PASS] No bark appears after menu exit.")

	# =========================================================================
	# TEST 10: MAIN MENU STREAM CONFIGURED TO LOOP
	# =========================================================================
	print("\n--- TEST 10: MUSIC STREAM LOOP AUTHORITY ---")
	menu.bark_interval_min = 0.0
	menu.bark_interval_max = 0.0
	menu.start_menu_sequence()
	if not (menu.music_track is AudioStreamOggVorbis):
		_fail("Main Menu track is not an AudioStreamOggVorbis")
		return
	if not menu.music_track.loop:
		_fail("Main Menu track loop is not enabled")
		return
	if menu.music_player.stream != menu.music_track:
		_fail("MusicPlayer is not playing the Main Menu track")
		return
	if not menu.music_player.playing:
		_fail("Main Menu music is not playing")
		return
	print("[TEST PASS] Main Menu stream loop authority enabled and playing.")

	# =========================================================================
	# TEST 11: MUSIC REMAINS ACTIVE ACROSS A LOOP BOUNDARY
	# =========================================================================
	print("\n--- TEST 11: LOOP BOUNDARY ---")
	var track_len = menu.music_track.get_length()
	if track_len > 0.5:
		menu.music_player.seek(track_len - 0.1)
		await create_timer(0.3).timeout
	if not menu.music_player.playing:
		_fail("Menu music stopped while crossing the track loop boundary")
		return
	if menu.music_player.stream != menu.music_track:
		_fail("Menu music stream changed across the loop boundary")
		return
	print("[TEST PASS] Menu music remains active across the loop boundary (stream-level loop).")

	# =========================================================================
	# TEST 12: LEAVING PRESERVES EXISTING HANDOFF BEHAVIOR
	# =========================================================================
	print("\n--- TEST 12: EXISTING HANDOFF PRESERVED ---")
	var start_signal_emitted = [false]
	menu.start_game_requested.connect(func(): start_signal_emitted[0] = true)
	menu.start_menu_sequence()
	menu.skip_splash()
	menu.selected_option = menu.MenuOption.START_GAME
	menu._activate_selected_option()
	menu._process(menu.MENU_MUSIC_FADE_OUT_DURATION + 0.05)
	if not start_signal_emitted[0]:
		_fail("start_game_requested was not emitted on leaving Main Menu")
		return
	if menu.music_player.playing:
		_fail("Menu music did not stop on handoff to gameplay")
		return
	if menu.visible:
		_fail("Main Menu did not hide on handoff")
		return
	print("[TEST PASS] Existing Main Menu music handoff behavior preserved.")

	# =========================================================================
	# TEST 13: URL SCHEME VALIDATION
	# =========================================================================
	print("\n--- TEST 13: URL SCHEME VALIDATION ---")
	if not menu._is_allowed_bark_url("http://example.com"):
		_fail("http:// URL should be accepted")
		return
	if not menu._is_allowed_bark_url("https://example.com/path"):
		_fail("https:// URL should be accepted")
		return
	if not menu._is_allowed_bark_url("  https://example.com  "):
		_fail("Surrounding whitespace should be tolerated")
		return
	for bad in ["javascript:alert(1)", "ftp://example.com", "file:///etc/passwd", "mailto:x@y.z", "example.com", "", "   "]:
		if menu._is_allowed_bark_url(str(bad)):
			_fail("Unsupported metadata should be rejected: '%s'" % str(bad))
			return
	print("[TEST PASS] Only non-empty http:// and https:// URLs are accepted.")

	# =========================================================================
	# TEST 14: URL DISPATCH (http/https) AND REJECTION
	# =========================================================================
	print("\n--- TEST 14: URL DISPATCH ---")
	capture.dispatched.clear()
	if not menu._open_bark_url("https://example.com/a"):
		_fail("_open_bark_url rejected a valid https URL")
		return
	if capture.dispatched != ["https://example.com/a"]:
		_fail("https URL was not dispatched exactly once: %s" % str(capture.dispatched))
		return
	capture.dispatched.clear()
	if not menu._open_bark_url("http://example.com/b"):
		_fail("_open_bark_url rejected a valid http URL")
		return
	if capture.dispatched != ["http://example.com/b"]:
		_fail("http URL was not dispatched exactly once: %s" % str(capture.dispatched))
		return
	capture.dispatched.clear()
	if menu._open_bark_url("javascript:alert(1)"):
		_fail("_open_bark_url accepted an unsupported scheme")
		return
	if menu._open_bark_url(""):
		_fail("_open_bark_url accepted empty metadata")
		return
	if not capture.dispatched.is_empty():
		_fail("Unsupported/empty metadata reached browser dispatch: %s" % str(capture.dispatched))
		return
	print("[TEST PASS] http/https dispatch exactly once; unsupported/empty never dispatch.")

	# =========================================================================
	# TEST 15: META CLICK GATING (HOLDING ONLY)
	# =========================================================================
	print("\n--- TEST 15: META CLICK GATING ---")
	menu._stop_barks()
	capture.dispatched.clear()
	menu._on_bark_text_meta_clicked("https://example.com/gated")
	if not capture.dispatched.is_empty():
		_fail("Link click dispatched while the bark was inactive")
		return
	menu.barks = ["[url=https://example.com]x[/url]"]
	menu._begin_barks()
	menu._process_barks(0.01)
	menu._process_barks(2.0) # fully reveal -> HOLDING
	if menu._bark_state != menu.BarkState.HOLDING:
		_fail("Bark did not reach HOLDING for click gating test")
		return
	capture.dispatched.clear()
	menu._on_bark_text_meta_clicked("https://example.com/ok")
	if capture.dispatched != ["https://example.com/ok"]:
		_fail("Link click during HOLDING did not dispatch: %s" % str(capture.dispatched))
		return
	print("[TEST PASS] Links only dispatch while the bark is fully revealed (HOLDING).")

	# =========================================================================
	# TEST 16: STOPPING BARKS REMOVES INTERACTIVE STATE
	# =========================================================================
	print("\n--- TEST 16: STOP REMOVES INTERACTIVE STATE ---")
	menu._stop_barks()
	if menu.bark_bubble.visible:
		_fail("Bubble still visible after _stop_barks")
		return
	if menu.bark_text.is_visible_in_tree():
		_fail("BarkText still visible in tree after _stop_barks (invisible input risk)")
		return
	capture.dispatched.clear()
	menu._on_bark_text_meta_clicked("https://example.com/after-stop")
	if not capture.dispatched.is_empty():
		_fail("Link click dispatched after barks were stopped")
		return
	print("[TEST PASS] Stopping barks hides the bubble and disables link interaction.")

	# =========================================================================
	# TEST 17: LEAVING MAIN MENU LEAVES NO INVISIBLE INPUT BLOCKER
	# =========================================================================
	print("\n--- TEST 17: NO INPUT BLOCKER AFTER MENU EXIT ---")
	menu.barks = ["X"]
	menu.bark_interval_min = 100.0
	menu.bark_interval_max = 100.0
	menu.start_menu_sequence()
	menu.skip_splash()
	menu._process(0.01)
	menu.selected_option = menu.MenuOption.START_GAME
	menu._activate_selected_option()
	menu._process(menu.MENU_MUSIC_FADE_OUT_DURATION + 0.05)
	if menu.bark_bubble.visible or menu.bark_text.is_visible_in_tree():
		_fail("Bark UI left an interactive/visible region after Main Menu exit")
		return
	print("[TEST PASS] No invisible bark input region remains after leaving Main Menu.")

	# =========================================================================
	# TEST 18: FIRST BARK ON A FRESH MAIN MENU VISIT IS ALWAYS THE GREETING
	# =========================================================================
	print("\n--- TEST 18: FIRST BARK IS ALWAYS THE EXISTING GREETING ---")
	menu.bark_interval_min = 0.0
	menu.bark_interval_max = 0.0
	menu.barks = [
		"[rainbow freq=1.0 sat=0.8 val=0.8 speed=1.0][wave amp=50.0 freq=3.0 connected=1]\nHi!, Im Metal.\n\nA dude at home trying to make stuff!\n",
		"BARK B", "BARK C", "BARK D",
	]
	var greeting_text = menu.barks[0]
	menu._begin_barks()
	menu._process_barks(0.01) # WAIT -> start_bark (text assigned)
	if menu.bark_text.text != greeting_text:
		_fail("First bark after _begin_barks() should be the exact existing greeting (barks[0]), got: %s" % menu.bark_text.text)
		return
	if menu._bark_last_index != 0:
		_fail("_bark_last_index should be 0 right after the greeting shows, got %d" % menu._bark_last_index)
		return
	print("[TEST PASS] First bark on a fresh visit is always barks[0], the exact existing greeting text (not rewritten/duplicated).")

	# --------------------------------------------------------------------------
	# 19. After the greeting completes its normal cycle, the existing random
	# pool resumes -- and never immediately repeats the greeting.
	# --------------------------------------------------------------------------
	print("\n--- TEST 19: RANDOM POOL RESUMES AFTER GREETING, NEVER IMMEDIATE REPEAT ---")
	menu.bark_type_speed = 0.001
	menu.bark_hold_time = 0.05
	menu._process_barks(1.0)  # fully reveal -> HOLDING
	menu._process_barks(0.2)  # exceed hold -> _hide_bark() -> WAIT
	if menu._bark_state != menu.BarkState.WAIT:
		_fail("Should be back in WAIT after the greeting's normal hold cycle completes!")
		return
	var saw_non_greeting = false
	for i in range(30):
		menu._process_barks(0.01) # WAIT -> start_bark
		if menu.bark_text.text != greeting_text:
			saw_non_greeting = true
		# fully reveal, hold past, hide -> back to WAIT for the next iteration
		menu._process_barks(1.0)
		menu._process_barks(0.2)
	if not saw_non_greeting:
		_fail("Random bark pool never resumed after the greeting -- kept repeating the greeting!")
		return
	print("[TEST PASS] Existing random bark selection resumes exactly as before once the greeting has completed its cycle.")

	# --------------------------------------------------------------------------
	# 20. Returning to the Main Menu starts again with the greeting.
	# --------------------------------------------------------------------------
	print("\n--- TEST 20: RETURNING TO MAIN MENU STARTS WITH THE GREETING AGAIN ---")
	menu._begin_barks() # re-entry re-arms the sequence (mirrors start_menu_sequence's own _stop_barks()+re-arm flow)
	menu._process_barks(0.01)
	if menu.bark_text.text != greeting_text:
		_fail("Returning to the Main Menu should start with the greeting again, got: %s" % menu.bark_text.text)
		return
	print("[TEST PASS] Returning to the Main Menu always starts again with the polite greeting.")

	menu.queue_free()
	await process_frame

	print("\n========================================================")
	print("ALL METAL MENU BARKS + MUSIC LOOP TESTS PASSED CLEANLY.")
	print("========================================================")
	quit(0)
