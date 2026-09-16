extends SceneTree

# ==============================================================================
# RC1 BUG #002B -- STAGE3 -> FORTRESS HANDOFF ISOLATION (F2 debug entry)
# ==============================================================================
# Verifies the new debug-only F2 shortcut: inert without debug mode, enters the
# REAL production Stage 3 (W4) with debug mode on (NOT Fortress), and the normal
# Stage3 -> HM3 -> Fortress handoff still runs unmodified. F1 behavior unchanged.

func _key(code: int) -> InputEventKey:
	var e := InputEventKey.new()
	e.pressed = true
	e.keycode = code
	return e

func _fail(msg: String) -> void:
	push_error("[TEST FAIL] %s" % msg)
	quit(1)

func _new_arena() -> Node:
	var arena_scene = load("res://src/greybox_arena.tscn")
	var arena = arena_scene.instantiate()
	arena.intro_enabled = false
	arena.main_menu_enabled = false
	arena.story_intro_enabled = false
	root.add_child(arena)
	return arena

func _init() -> void:
	print("[TEST] RC1 #002B: Stage3 -> Fortress handoff / F2 debug entry...")

	var arena = _new_arena()
	await process_frame
	await process_frame
	arena._start_stage(arena.StageID.STAGE_1_DEEP_SPACE)
	await process_frame

	# --- TEST 1: F2 is inert without debug mode ---
	print("\n--- TEST 1: F2 INERT WITHOUT DEBUG MODE ---")
	var stage_before = arena.current_stage
	arena._unhandled_input(_key(KEY_F2))
	if arena.current_stage != stage_before:
		_fail("F2 must be inert without F11 debug mode (stage changed)")
		return
	if current_scene != null:
		_fail("F2 without debug mode must not change scene")
		return
	print("[TEST PASS] F2 does nothing while debug mode is off.")

	# --- TEST 2: F1 is inert without debug mode ---
	print("\n--- TEST 2: F1 INERT WITHOUT DEBUG MODE ---")
	arena._unhandled_input(_key(KEY_F1))
	await process_frame
	if current_scene != null:
		_fail("F1 without debug mode must not jump to Fortress")
		return
	print("[TEST PASS] F1 does nothing while debug mode is off.")

	# --- TEST 3: F11 enables debug; F2 enters REAL Stage 3 (W4), NOT Fortress ---
	print("\n--- TEST 3: F2 ENTERS STAGE 3 (NOT FORTRESS) ---")
	arena._unhandled_input(_key(KEY_F11))
	if not arena.debug_mode_enabled:
		_fail("F11 should enable debug mode")
		return
	arena._unhandled_input(_key(KEY_F2))
	if arena.current_stage != arena.StageID.STAGE_3_HYPERSPACE:
		_fail("F2 should enter STAGE_3_HYPERSPACE, got %s" % arena.current_stage)
		return
	if arena.current_wave_idx != 3:
		_fail("F2 should enter at W4 (idx 3), got %d" % arena.current_wave_idx)
		return
	if current_scene != null:
		_fail("F2 must NOT change scene directly (Fortress must only be reached via HM3)")
		return
	if arena.hm3_phase != arena.HM3Phase.NONE:
		_fail("F2 must not have started HM3 directly")
		return
	print("[TEST PASS] F2 enters the real Stage 3 W4 with no direct Fortress hand-off.")

	# --- TEST 4: normal Stage3 W4 -> HM3 -> Fortress production path runs ---
	print("\n--- TEST 4: F2 PATH PRESERVES PRODUCTION HANDOFF ---")
	arena._on_wave_completed() # W4 completion -> _on_stage_completed() -> HM3
	if arena.current_stage != arena.StageID.STAGE_3_ARRIVAL_REVEAL:
		_fail("W4 completion should set STAGE_3_ARRIVAL_REVEAL, got %s" % arena.current_stage)
		return
	if arena.hm3_phase == arena.HM3Phase.NONE:
		_fail("W4 completion should start Hero Moment 3")
		return
	var hm3_total = arena.HM3_COLLAPSE_RAMP_DURATION + arena.hm3_panel_1_hold + arena.HM3_PANEL_2_HOLD_DURATION + arena.hm3_panel_3_hold + arena.HM3_WHITEOUT_DURATION + arena.HM3_HANDOFF_DURATION
	var ticks = int(ceil(hm3_total / 0.05)) + 10
	for i in range(ticks):
		arena._process(0.05)
	for i in range(3):
		await process_frame
	if not current_scene:
		_fail("HM3 completion should hand off to Fortress via _on_run_complete/_transition_to_fortress")
		return
	var cur_script = current_scene.get_script()
	if not cur_script or cur_script.resource_path != "res://src/fortress_stage.gd":
		_fail("expected FortressStage after HM3, got %s" % current_scene)
		return
	print("[TEST PASS] F2 path still reaches Fortress through the unmodified HM3 handoff.")

	# --- TEST 5: F1 still works with debug mode on ---
	print("\n--- TEST 5: F1 DIRECT FORTRESS STILL WORKS ---")
	var arena2 = _new_arena()
	await process_frame
	await process_frame
	arena2._unhandled_input(_key(KEY_F11))
	arena2._unhandled_input(_key(KEY_F1))
	await process_frame
	await process_frame
	await process_frame
	var cur_script2 = current_scene.get_script() if current_scene else null
	if not cur_script2 or cur_script2.resource_path != "res://src/fortress_stage.gd":
		_fail("F1 should still jump directly to FortressStage")
		return
	print("[TEST PASS] F1 direct Fortress entry unchanged.")

	print("\n========================================================")
	print("ALL RC1 #002B STAGE3 -> FORTRESS HANDOFF TESTS PASSED CLEANLY.")
	print("========================================================")
	quit(0)
