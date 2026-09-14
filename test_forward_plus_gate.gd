extends SceneTree

# ==============================================================================
# RELEASE POLISH CUT 9 -- FORWARD+ RUNTIME GATE
# ==============================================================================
# Verifies: the gate decision (forward_plus ALLOW; everything else BLOCK), the
# standalone unsupported screen, that boot aborts to it when the effective
# renderer is not Forward+, and that the normal Forward+ boot flow is unchanged.

func _fail(msg: String) -> void:
	push_error("[TEST FAIL] %s" % msg)
	quit(1)

func _init() -> void:
	print("[TEST] Forward+ runtime gate test...")

	# --- Decision seam ---
	print("\n--- TEST 1: GATE DECISION ---")
	if not RendererGate.is_supported("forward_plus"):
		_fail("forward_plus should be ALLOWED")
		return
	if RendererGate.is_supported("gl_compatibility"):
		_fail("gl_compatibility should be BLOCKED")
		return
	if RendererGate.is_supported("mobile"):
		_fail("mobile should be BLOCKED")
		return
	if RendererGate.is_supported(""):
		_fail("empty renderer should be BLOCKED")
		return
	if RendererGate.is_supported("totally_unknown"):
		_fail("unknown renderer should be BLOCKED")
		return
	print("[TEST PASS] forward_plus=ALLOW; gl_compatibility/mobile/empty/unknown=BLOCK.")

	# --- Unsupported screen is standalone (dark bg + exit, no gameplay) ---
	print("\n--- TEST 2: UNSUPPORTED SCREEN IS STANDALONE ---")
	var screen_scene = load("res://src/unsupported_graphics.tscn")
	if not screen_scene:
		_fail("could not load unsupported_graphics.tscn")
		return
	var screen = screen_scene.instantiate()
	root.add_child(screen)
	await process_frame
	if not screen.get_node_or_null("Background"):
		_fail("unsupported screen missing dark background")
		return
	if not screen.get_node_or_null("Center/VBox/ExitButton"):
		_fail("unsupported screen missing EXIT control")
		return
	screen.queue_free()
	await process_frame
	print("[TEST PASS] Unsupported screen loads with a dark background and an EXIT control.")

	# --- Boot aborts to the unsupported screen when the renderer is not Forward+ ---
	print("\n--- TEST 3: NON-FORWARD+ BOOT ABORTS ---")
	RendererGate.set_test_override_method("gl_compatibility")
	change_scene_to_file("res://src/greybox_arena.tscn")
	for i in range(5):
		await process_frame
	if not current_scene or current_scene.name != "UnsupportedGraphics":
		_fail("boot should abort to UnsupportedGraphics, got %s" % (current_scene.name if current_scene else "<null>"))
		return
	print("[TEST PASS] Non-Forward+ boot aborts to the unsupported screen (arena replaced).")

	# --- Supported branch: normal boot proceeds unchanged ---
	print("\n--- TEST 4: FORWARD+ BOOT PROCEEDS ---")
	RendererGate.clear_test_override_method()
	change_scene_to_file("res://src/greybox_arena.tscn")
	for i in range(5):
		await process_frame
	if not current_scene or current_scene.name != "GreyboxArena":
		_fail("supported renderer should boot the arena, got %s" % (current_scene.name if current_scene else "<null>"))
		return
	print("[TEST PASS] Forward+ boots the arena normally (no gate screen).")

	print("\n========================================================")
	print("ALL FORWARD+ RUNTIME GATE TESTS PASSED CLEANLY.")
	print("========================================================")
	quit(0)
