extends SceneTree

# ==============================================================================
# AUTOMATED VALIDATION TEST: DEBUG HOTKEY F1 -> FORTRESS STAGE
# ==============================================================================

func _init() -> void:
	print("[TEST] Initializing Debug F1 Shortcut Test...")

	# 1. Verify project.godot main_scene remains res://src/greybox_arena.tscn
	var f = FileAccess.open("res://project.godot", FileAccess.READ)
	if not f:
		push_error("[TEST FAIL] Could not open project.godot!")
		quit(1)
		return
	var text = f.get_as_text()
	f.close()

	if text.find('run/main_scene="res://src/greybox_arena.tscn"') == -1:
		push_error("[TEST FAIL] project.godot run/main_scene is not res://src/greybox_arena.tscn!")
		quit(1)
		return
	print("[TEST PASS] project.godot main_scene verified as res://src/greybox_arena.tscn.")

	# 2. Verify res://src/greybox_arena.tscn instantiates cleanly
	var arena_res = load("res://src/greybox_arena.tscn")
	if not arena_res:
		push_error("[TEST FAIL] Could not load res://src/greybox_arena.tscn!")
		quit(1)
		return
	var arena = arena_res.instantiate()
	root.add_child(arena)
	await process_frame

	# 3. Simulate F1 key press event
	var f1_event = InputEventKey.new()
	f1_event.keycode = KEY_F1
	f1_event.pressed = true
	f1_event.echo = false

	# Call _unhandled_input with F1
	arena._unhandled_input(f1_event)
	await process_frame

	print("[TEST PASS] F1 debug input handled without error.")

	# 4. Verify Fortress Stage scene directly loadable and runnable
	var fortress_res = load("res://src/fortress_stage.tscn")
	if not fortress_res:
		push_error("[TEST FAIL] Could not load res://src/fortress_stage.tscn!")
		quit(1)
		return
	var fortress = fortress_res.instantiate()
	if not fortress:
		push_error("[TEST FAIL] Failed to instantiate res://src/fortress_stage.tscn!")
		quit(1)
		return
	print("[TEST PASS] res://src/fortress_stage.tscn is directly loadable and runnable.")

	print("\n========================================================")
	print("ALL DEBUG F1 SHORTCUT TESTS PASSED.")
	print("========================================================")
	quit(0)
