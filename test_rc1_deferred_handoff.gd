extends SceneTree

# ==============================================================================
# RC1 BUG #002C -- DEFERRED FORTRESS HANDOFF (ONE PROCESS FRAME)
# ==============================================================================
# Verifies _transition_to_fortress() arms exactly once, does NOT execute the
# scene change synchronously inside the original HM3 _process() call, ignores
# repeated requests while pending, and executes the change on the next frame.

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
	print("[TEST] RC1 #002C: deferred Fortress handoff (one process frame)...")

	var arena = _new_arena()
	await process_frame
	await process_frame
	arena._start_stage(arena.StageID.STAGE_3_HYPERSPACE)
	await process_frame

	# --- TEST 1: arms the guard but does NOT change scene synchronously ---
	print("\n--- TEST 1: ARMS ONCE, NOT SYNCHRONOUS ---")
	if arena._fortress_transition_pending:
		_fail("transition guard should start false")
		return
	arena._transition_to_fortress() # coroutine (not awaited) -- must return immediately
	if not arena._fortress_transition_pending:
		_fail("transition should arm the pending guard synchronously")
		return
	if current_scene != null:
		_fail("scene must NOT change synchronously inside the original call stack")
		return
	print("[TEST PASS] Guard armed; scene not changed synchronously.")

	# --- TEST 2: repeated requests while pending are ignored ---
	print("\n--- TEST 2: REPEATED REQUESTS IGNORED ---")
	arena._transition_to_fortress()
	arena._transition_to_fortress()
	if not arena._fortress_transition_pending:
		_fail("pending guard should remain true")
		return
	if current_scene != null:
		_fail("repeated requests must not change the scene synchronously")
		return
	print("[TEST PASS] Repeated transition requests while pending are ignored.")

	# --- TEST 3: executes after one process frame ---
	print("\n--- TEST 3: EXECUTES AFTER ONE PROCESS FRAME ---")
	await process_frame
	await process_frame
	await process_frame
	if not current_scene:
		_fail("scene change should have executed after one process frame")
		return
	var cs = current_scene.get_script()
	if not cs or cs.resource_path != "res://src/fortress_stage.gd":
		_fail("expected FortressStage after the deferred change, got %s" % current_scene)
		return
	# exactly one Fortress instance (no duplicate execution)
	var fortress_count := 0
	for child in root.get_children():
		if child.get_script() and child.get_script().resource_path == "res://src/fortress_stage.gd":
			fortress_count += 1
	if fortress_count != 1:
		_fail("expected exactly one Fortress instance, got %d" % fortress_count)
		return
	print("[TEST PASS] Scene change executed once, after one process frame.")

	print("\n========================================================")
	print("ALL RC1 #002C DEFERRED FORTRESS HANDOFF TESTS PASSED CLEANLY.")
	print("========================================================")
	quit(0)
