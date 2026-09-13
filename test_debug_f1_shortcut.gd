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

	# RELEASE POLISH CUT 2 (DEBUG HYGIENE): F1 is now gated behind the single
	# debug_mode_enabled authority (toggled by F11) instead of OS.is_debug_build() --
	# must do nothing while off, and must work once enabled.
	var f1_event = InputEventKey.new()
	f1_event.keycode = KEY_F1
	f1_event.pressed = true
	f1_event.echo = false

	arena._unhandled_input(f1_event)
	await process_frame
	if current_scene and current_scene.get_script() and current_scene.get_script().resource_path == "res://src/fortress_stage.gd":
		push_error("[TEST FAIL] F1 must do nothing while debug_mode_enabled is false")
		quit(1)
		return
	print("[TEST PASS] F1 is inert while debug_mode_enabled is false.")

	arena.debug_mode_enabled = true
	arena._unhandled_input(f1_event)
	await process_frame
	await process_frame
	await process_frame
	if not current_scene or not current_scene.get_script() or current_scene.get_script().resource_path != "res://src/fortress_stage.gd":
		push_error("[TEST FAIL] F1 should jump directly to FortressStage once debug_mode_enabled is true")
		quit(1)
		return
	print("[TEST PASS] F1 debug shortcut jumps to FortressStage once debug_mode_enabled is true.")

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
