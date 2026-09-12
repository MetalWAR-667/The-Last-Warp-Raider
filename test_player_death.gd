extends SceneTree

# PLAYER DEATH / RUN FAILURE CUT: Hull reaching 0 must trigger a real death
# presentation (reusing the existing Bastard geometric destruction burst),
# finalize the run score through the SAME leaderboard/High Score authority
# used by a successful Stage 3 completion, and never leave gameplay running
# in a frozen limbo.

const TEST_SAVE_PATH: String = "user://top10_raiders.json"

func _delete_save_file() -> void:
	if FileAccess.file_exists(TEST_SAVE_PATH):
		DirAccess.remove_absolute(TEST_SAVE_PATH)

func _key(keycode: int) -> InputEventKey:
	var ev = InputEventKey.new()
	ev.pressed = true
	ev.keycode = keycode
	return ev

func _new_arena() -> Node:
	var arena_scene = load("res://src/greybox_arena.tscn")
	var arena = arena_scene.instantiate()
	arena.intro_enabled = false
	arena.main_menu_enabled = false
	arena.story_intro_enabled = false
	root.add_child(arena)
	return arena

# Deals exactly the hits needed to bring Hull to 0 (Shield first, then 3 Hull
# hits), waiting out the 0.6s post-hit invulnerability window between each so
# every hit actually lands, mirroring real gameplay pacing.
func _kill_player(arena) -> void:
	arena.player.take_damage(1) # Shield absorbs
	await process_frame
	for i in range(arena.player.max_hull):
		await create_timer(0.65).timeout
		arena.player.take_damage(1)
		await process_frame

func _init() -> void:
	print("[TEST] Starting Player Death Test...")
	_delete_save_file()
	Leaderboard.reset_to_factory_defaults()

	var arena = _new_arena()
	await process_frame
	await process_frame
	arena._start_stage(arena.StageID.STAGE_1_DEEP_SPACE)
	await process_frame

	# =========================================================================
	# TEST 1: HULL REACHING 0 TRIGGERS THE DEATH FLOW
	# =========================================================================
	print("\n--- TEST 1: HULL 0 TRIGGERS DEATH FLOW ---")
	await _kill_player(arena)
	if not arena.player.is_lethal_disabled:
		push_error("[TEST FAIL] Test setup: player should be lethally disabled after 3 Hull hits")
		quit(1)
		return
	if not arena._death_sequence_active:
		push_error("[TEST FAIL] Hull reaching 0 should immediately start the death sequence")
		quit(1)
		return
	print("[TEST PASS] Hull reaching 0 triggers the player death flow.")

	# =========================================================================
	# TEST 2: MOVEMENT IS DISABLED
	# =========================================================================
	print("\n--- TEST 2: PLAYER MOVEMENT DISABLED ---")
	var pos_before = arena.player.position
	arena.player._handle_movement(1.0) # simulate a full second of input polling
	if arena.player.position != pos_before:
		push_error("[TEST FAIL] Player position changed after lethal disable")
		quit(1)
		return
	print("[TEST PASS] Player movement is disabled once lethally disabled.")

	# =========================================================================
	# TEST 3: FIRING IS DISABLED
	# =========================================================================
	print("\n--- TEST 3: PLAYER FIRING DISABLED ---")
	var lasers_before = arena.get_children().filter(func(c): return c is PlayerLaser).size()
	arena.player.fire_cooldown = 0.0
	arena.player._handle_firing(0.016)
	var lasers_after = arena.get_children().filter(func(c): return c is PlayerLaser).size()
	if lasers_after != lasers_before:
		push_error("[TEST FAIL] Player should not be able to fire once lethally disabled")
		quit(1)
		return
	print("[TEST PASS] Player firing is disabled once lethally disabled.")

	# =========================================================================
	# TEST 4: DESTRUCTION PRESENTATION BEGINS (VISUAL HIDDEN + BURST SPAWNED)
	# =========================================================================
	print("\n--- TEST 4: DESTRUCTION PRESENTATION BEGINS ---")
	if arena.player.visual_root.visible:
		push_error("[TEST FAIL] Player visual should be hidden once the destruction presentation begins")
		quit(1)
		return
	var burst_found = false
	for c in arena.get_children():
		if c is EnemyDestructionBurst:
			burst_found = true
	if not burst_found:
		push_error("[TEST FAIL] A destruction burst should have been spawned for the player death")
		quit(1)
		return
	print("[TEST PASS] Player visual hides and a destruction burst begins, reusing the existing enemy destruction authority.")

	# =========================================================================
	# TEST 5: SCORE IS SNAPSHOTTED AT DEATH; LATE CLEANUP DOES NOT CHANGE IT
	# =========================================================================
	print("\n--- TEST 5 / 6: SCORE SNAPSHOTTED, LATE CLEANUP NEVER CHANGES IT ---")
	var score_at_death = arena.current_score
	var fake_enemy = GreyboxTarget.new()
	fake_enemy.archetype = GreyboxTarget.Archetype.WEAVER
	arena._on_enemy_destroyed(fake_enemy) # simulate a late in-flight kill signal
	fake_enemy.free()
	if arena.current_score != score_at_death:
		push_error("[TEST FAIL] Score changed after death from a late enemy_destroyed signal -- must be frozen")
		quit(1)
		return
	print("[TEST PASS] Score is snapshotted at death and immune to late cleanup/despawn signals.")

	# =========================================================================
	# TEST 7 (part 2): TREE IS PAUSED DURING THE DEATH SEQUENCE (NO FROZEN
	# LIMBO -- gameplay/enemy movement genuinely stops, not just player input)
	# =========================================================================
	print("\n--- TEST 7: SCENETREE PAUSED DURING DEATH SEQUENCE ---")
	if not paused:
		push_error("[TEST FAIL] SceneTree should be paused while the death sequence plays out")
		quit(1)
		return
	print("[TEST PASS] SceneTree is paused during the death sequence -- gameplay does not continue in the background.")

	# Let the ~2s death sequence run to completion (create_timer with
	# process_always=true keeps counting down even while the tree is paused).
	await create_timer(2.3).timeout
	await process_frame

	# =========================================================================
	# TEST 8/10: NON-QUALIFYING DEATH SCORE SKIPS NAME ENTRY, REACHES SCREEN
	# =========================================================================
	print("\n--- TEST 8/10: DEATH FLOW REACHES HIGH SCORE SCREEN (RESULT STATE) ---")
	if paused:
		push_error("[TEST FAIL] SceneTree should be unpaused once the death sequence finishes")
		quit(1)
		return
	if not arena._run_finalized:
		push_error("[TEST FAIL] Run should be finalized once the death sequence completes")
		quit(1)
		return
	if not arena.high_score_credits.is_open:
		push_error("[TEST FAIL] The combined High Score/Credits screen should be open after death")
		quit(1)
		return
	if score_at_death > 0:
		push_error("[TEST FAIL] Test setup: expected a 0 (non-qualifying) score for this pass")
		quit(1)
		return
	if arena.high_score_credits.state != arena.high_score_credits.ScreenState.RESULT:
		push_error("[TEST FAIL] A non-qualifying death score should skip name entry and land on the result screen")
		quit(1)
		return
	print("[TEST PASS] A non-qualifying death score skips name entry and reaches the High Score/Credits screen.")

	# =========================================================================
	# TEST 12: RETURNING TO MAIN MENU FROM A DEATH-TRIGGERED SCREEN WORKS
	# =========================================================================
	print("\n--- TEST 12: RETURN TO MAIN MENU AFTER DEATH ---")
	arena.high_score_credits._unhandled_input(_key(KEY_ESCAPE))
	await process_frame
	if not arena.main_menu.visible:
		push_error("[TEST FAIL] Returning from the death-triggered High Score screen should reach Main Menu")
		quit(1)
		return
	print("[TEST PASS] Main Menu is reachable after a death-triggered High Score screen.")

	# =========================================================================
	# TEST 13/14: NEW RUN RESETS HULL/SHIELD/VISUAL/SCORE, NO STALE DEATH STATE
	# =========================================================================
	print("\n--- TEST 13/14: NEW RUN RESETS PLAYER + CLEARS DEATH STATE ---")
	arena._start_stage(arena.StageID.STAGE_1_DEEP_SPACE)
	await process_frame
	if arena.player.current_hull != arena.player.max_hull:
		push_error("[TEST FAIL] New run should restore full Hull")
		quit(1)
		return
	if not arena.player.is_shield_active:
		push_error("[TEST FAIL] New run should restore active Shield")
		quit(1)
		return
	if arena.player.is_lethal_disabled:
		push_error("[TEST FAIL] New run should clear is_lethal_disabled")
		quit(1)
		return
	if not arena.player.visual_root.visible:
		push_error("[TEST FAIL] New run should restore the player visual's visibility")
		quit(1)
		return
	if arena.current_score != 0:
		push_error("[TEST FAIL] New run should reset current_score to 0")
		quit(1)
		return
	if arena._run_finalized or arena._death_sequence_active:
		push_error("[TEST FAIL] New run should clear death/finalization guards for the next run")
		quit(1)
		return
	print("[TEST PASS] Starting a new run resets Hull/Shield/lethal-state/visual and current score; no stale death state leaks in.")

	arena.high_score_credits.close()

	# =========================================================================
	# TEST 9: QUALIFYING DEATH SCORE REACHES NAME ENTRY
	# =========================================================================
	print("\n--- TEST 9: QUALIFYING DEATH SCORE REACHES NAME ENTRY ---")
	arena.current_score = 99999
	arena._on_player_lethal_condition()
	await create_timer(2.3).timeout
	await process_frame
	if arena.high_score_credits.state != arena.high_score_credits.ScreenState.NAME_ENTRY:
		push_error("[TEST FAIL] A qualifying death score should reach the existing name-entry flow")
		quit(1)
		return
	print("[TEST PASS] A qualifying death score reaches the existing name-entry flow.")
	arena.high_score_credits._unhandled_input(_key(KEY_ENTER)) # confirm with SAM fallback
	await process_frame
	var entries = Leaderboard.load_entries()
	var found = false
	for e in entries:
		if e["score"] == 99999:
			found = true
	if not found:
		push_error("[TEST FAIL] Qualifying death score should be inserted into the persisted leaderboard")
		quit(1)
		return
	print("[TEST PASS] Qualifying death score is inserted into the persisted leaderboard.")

	# =========================================================================
	# TEST 11: SUCCESSFUL STAGE 3 COMPLETION NOW GOES TO FORTRESS, NOT CREDITS
	# =========================================================================
	# CUT 1 (RUNTIME INTEGRATION): this is a DELIBERATE behavior change.
	# Successful Stage 3 completion (_on_run_complete) no longer shares
	# _finalize_run with the death path -- it now hands off to FortressStage
	# via the same get_tree().change_scene_to_file(...) mechanism the F1
	# debug shortcut already used. The death path below (Hull reaching 0)
	# is completely unaffected: it still calls _finalize_run directly and
	# still reaches the High Score/Credits screen, which is exactly why this
	# suite's OTHER tests (death-triggered completion) keep passing unchanged.
	print("\n--- TEST 11: SUCCESSFUL COMPLETION NOW ROUTES TO FORTRESS, NOT CREDITS ---")
	arena.high_score_credits.close()
	arena._start_stage(arena.StageID.STAGE_1_DEEP_SPACE)
	await process_frame
	arena.current_score = 500
	arena.current_stage = arena.StageID.STAGE_3_ARRIVAL_REVEAL
	arena._on_run_complete()
	if arena.high_score_credits.is_open:
		push_error("[TEST FAIL] Successful Stage 3 completion should NO LONGER reach the High Score/Credits screen directly")
		quit(1)
		return
	print("[TEST PASS] Successful Stage 3 completion no longer opens the High Score/Credits screen.")
	await process_frame
	await process_frame
	await process_frame
	if not (current_scene and current_scene.get_script() and current_scene.get_script().resource_path == "res://src/fortress_stage.gd"):
		push_error("[TEST FAIL] Successful Stage 3 completion should hand off to FortressStage (res://src/fortress_stage.tscn)!")
		quit(1)
		return
	print("[TEST PASS] Successful Stage 3 completion hands off to FortressStage via change_scene_to_file.")

	# =========================================================================
	# TEST 2 (exactly-once): A SECOND take_damage()/signal CANNOT double-fire
	# =========================================================================
	print("\n--- TEST: DEATH FLOW FIRES EXACTLY ONCE ---")
	arena.high_score_credits.close()
	var arena2 = _new_arena()
	await process_frame
	await process_frame
	arena2._start_stage(arena2.StageID.STAGE_1_DEEP_SPACE)
	await process_frame
	await _kill_player(arena2)
	var burst_count_after_first = 0
	for c in arena2.get_children():
		if c is EnemyDestructionBurst:
			burst_count_after_first += 1
	# take_damage() itself already no-ops once is_lethal_disabled is true, and
	# the signal handler guards on _death_sequence_active -- calling both again
	# directly must not spawn a second burst or restart the sequence.
	arena2.player.take_damage(1)
	arena2._on_player_lethal_condition()
	await process_frame
	var burst_count_after_second = 0
	for c in arena2.get_children():
		if c is EnemyDestructionBurst:
			burst_count_after_second += 1
	if burst_count_after_second != burst_count_after_first:
		push_error("[TEST FAIL] Death flow must execute exactly once -- a second trigger spawned another burst")
		quit(1)
		return
	print("[TEST PASS] The death flow executes exactly once even if triggered again.")
	await create_timer(2.3).timeout
	await process_frame
	arena2.high_score_credits.close()

	_delete_save_file()
	Leaderboard.reset_to_factory_defaults()
	print("\n========================================================")
	print("ALL PLAYER DEATH TESTS PASSED CLEANLY.")
	print("========================================================")
	quit(0)
