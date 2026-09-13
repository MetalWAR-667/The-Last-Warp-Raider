extends SceneTree

# ==============================================================================
# AUTOMATED VALIDATION TEST: RELEASE POLISH CUT 1 -- FORTRESS DEATH + PAUSE
# ==============================================================================
# Fortress previously never connected PlayerShip.player_lethal_condition at
# all (a death in Fortress reached no failure/finalization path -- the ship
# just froze forever) and had no PauseMenu node/wiring whatsoever (ESC only
# ever handled the END_HOLD -> Credits handoff). This proves both now reuse
# the exact same authorities GreyboxArena already established: the real
# get_tree().paused Pause Menu, and a death sequence that converges on the
# same High Score/Credits authority the winning ending already uses. It also
# proves the boot-only Photosensitivity Warning is never re-armed by either
# of Fortress's "return to Main Menu" paths.

func _fail(msg: String) -> void:
	push_error("[TEST FAIL] %s" % msg)
	quit(1)

func _new_fortress() -> Node:
	var scene_res = load("res://src/fortress_stage.tscn")
	var scene = scene_res.instantiate()
	root.add_child(scene)
	return scene

func _key(keycode: int) -> InputEventKey:
	var ev = InputEventKey.new()
	ev.pressed = true
	ev.keycode = keycode
	return ev

func _init() -> void:
	print("[TEST] Initializing Release Polish Cut 1 -- Fortress Death / Pause Test...")

	# --------------------------------------------------------------------------
	# TEST A: FORTRESS DEATH CONVERGES ON THE SAME HIGH SCORE / CREDITS
	# AUTHORITY THE WINNING ENDING ALREADY USES
	# --------------------------------------------------------------------------
	print("\n--- TEST A: FORTRESS DEATH -> HIGH SCORE / CREDITS ---")
	var death_scene = _new_fortress()
	await process_frame
	await process_frame
	death_scene.current_score = 1234

	if not death_scene.player.player_lethal_condition.is_connected(death_scene._on_player_lethal_condition):
		_fail("PlayerShip.player_lethal_condition is not connected in Fortress -- a death would never reach any failure path!")
		return

	# Drive the REAL lethal threshold via the REAL damage authority (repeated
	# unshielded hull hits), not a direct call to the handler.
	death_scene.player.is_shield_active = false
	for i in range(death_scene.player.max_hull):
		death_scene.player.invulnerability_timer = 0.0
		death_scene.player.take_damage()
	if not death_scene.player.is_lethal_disabled:
		_fail("Test setup: repeated hull damage should reach the lethal condition")
		return
	if not death_scene._death_sequence_active:
		_fail("player_lethal_condition should have started the Fortress death sequence")
		return
	if not paused:
		_fail("The Fortress death sequence should pause the tree exactly like GreyboxArena's own player death")
		return

	await create_timer(2.3, true).timeout
	await process_frame

	if not death_scene.credits_opened or not death_scene._credits_instance:
		_fail("Fortress death should converge on the same High Score/Credits authority as the winning ending")
		return
	if not is_instance_valid(death_scene._credits_instance) or not death_scene._credits_instance.is_open:
		_fail("The instanced HighScoreCredits should actually be open (open_for_completion called)")
		return
	if paused:
		_fail("The tree should be unpaused again once Credits is showing (mirrors GreyboxArena's own _finalize_run)")
		return
	if death_scene._death_sequence_active:
		_fail("_death_sequence_active should be cleared once the death sequence has finished")
		return
	print("[TEST PASS] A Fortress death pauses gameplay, plays the destruction presentation, and converges on the same High Score/Credits authority as the winning ending.")

	# --------------------------------------------------------------------------
	# TEST B: NO STALE FORTRESS ACTIVITY MUTATES SCORE AFTER DEATH
	# --------------------------------------------------------------------------
	print("\n--- TEST B: NO SCORE MUTATION AFTER DEATH ---")
	var score_after_death = death_scene.current_score
	var fake_enemy = GreyboxTarget.new()
	fake_enemy.archetype = GreyboxTarget.Archetype.STINGER
	death_scene._on_enemy_destroyed(fake_enemy)
	if death_scene.current_score != score_after_death:
		_fail("current_score changed after death -- stale Fortress activity is still mutating score")
		return
	fake_enemy.free()
	print("[TEST PASS] Enemy-destroyed bookkeeping after death never mutates score again.")

	# --------------------------------------------------------------------------
	# TEST 1: PAUSE MENU NODE EXISTS AND IS WIRED (FRESH FORTRESS INSTANCE)
	# --------------------------------------------------------------------------
	print("\n--- TEST 1: PAUSE MENU NODE EXISTS AND IS WIRED ---")
	var scene = _new_fortress()
	await process_frame
	await process_frame
	if not scene.pause_menu:
		_fail("PauseMenu node missing from fortress_stage.tscn!")
		return
	if not scene.pause_menu.resume_requested.is_connected(scene._on_pause_resume_requested):
		_fail("PauseMenu.resume_requested is not connected!")
		return
	if not scene.pause_menu.main_menu_requested.is_connected(scene._on_pause_main_menu_requested):
		_fail("PauseMenu.main_menu_requested is not connected!")
		return
	print("[TEST PASS] PauseMenu is instanced and wired exactly like GreyboxArena's own -- no duplicate pause UI/architecture.")

	# --------------------------------------------------------------------------
	# TEST 2: ESC OPENS PAUSE MENU + REAL SCENETREE PAUSE DURING FORTRESS RUN
	# --------------------------------------------------------------------------
	print("\n--- TEST 2: ESC OPENS PAUSE MENU + REAL PAUSE ---")
	if paused:
		_fail("Tree should not start paused")
		return
	scene._unhandled_input(_key(KEY_ESCAPE))
	if not scene.pause_menu.visible:
		_fail("ESC did not open the Pause Menu during Fortress Run")
		return
	if not paused:
		_fail("paused should be true once the Pause Menu is open")
		return
	print("[TEST PASS] ESC opens the Pause Menu and pauses the SceneTree during Fortress Run.")

	# --------------------------------------------------------------------------
	# TEST 3: FORTRESS STATE IS FROZEN WHILE PAUSED -- NO PER-SUBSYSTEM
	# FREEZING NEEDED (real get_tree().paused, same as GreyboxArena)
	# --------------------------------------------------------------------------
	print("\n--- TEST 3: FORTRESS STATE FROZEN WHILE PAUSED ---")
	var travel_offset_before = scene.travel_z_offset
	var structure_timer_before = scene.structure_cooldown_timer
	await create_timer(0.2, true).timeout
	if scene.travel_z_offset != travel_offset_before or scene.structure_cooldown_timer != structure_timer_before:
		_fail("Fortress travel/structure-cooldown state changed while paused")
		return
	print("[TEST PASS] Travel offset and structure cooldown remain exactly frozen while paused.")

	# --------------------------------------------------------------------------
	# TEST 4: RESUME RESTORES FORTRESS, NO DUPLICATE PAUSE UI
	# --------------------------------------------------------------------------
	print("\n--- TEST 4: RESUME RESTORES FORTRESS ---")
	scene._on_pause_resume_requested()
	if paused or scene.pause_menu.visible:
		_fail("Resume should unpause the tree and hide the Pause Menu")
		return
	print("[TEST PASS] Resume unpauses the tree and hides the Pause Menu; Fortress continues normally.")

	# --------------------------------------------------------------------------
	# TEST 5: PAUSE IS GUARDED DURING NON-INTERACTIVE ENDING PRESENTATION
	# --------------------------------------------------------------------------
	print("\n--- TEST 5: PAUSE GUARDED DURING NON-INTERACTIVE ENDING PHASES ---")
	scene.final_phase = scene.FortressFinalPhase.ENDING_MONTAGE
	if scene._can_open_pause_menu():
		_fail("Pause Menu should not be openable during the non-interactive ending montage")
		return
	scene.final_phase = scene.FortressFinalPhase.FORTRESS_RUN
	if not scene._can_open_pause_menu():
		_fail("Test setup: Pause Menu should be openable again once back in FORTRESS_RUN")
		return
	print("[TEST PASS] Pause Menu correctly refuses to open during the non-interactive ending presentation, and is openable again during real gameplay.")

	# --------------------------------------------------------------------------
	# TEST 6: MAIN MENU FROM PAUSE UNPAUSES AND ARMS THE BOOT-ONLY
	# WARNING-SCREEN SKIP (the exact existing "return to Main Menu" authority
	# for Fortress -- a full scene reload of greybox_arena.tscn -- must never
	# replay the Warning screen, only the existing MetalLabs logo -> Main
	# Menu). change_scene_to_file() is deferred, so this scene/tree is left
	# untouched by the assertions below; nothing further is awaited or
	# exercised on `scene` after this point.
	# --------------------------------------------------------------------------
	print("\n--- TEST 6: MAIN MENU FROM PAUSE ARMS THE WARNING-SCREEN SKIP ---")
	PhotosensitivityWarning.skip_on_next_load = false
	scene._open_pause_menu()
	if not paused or not scene.pause_menu.visible:
		_fail("Test setup: Pause Menu should be open before requesting MAIN MENU")
		return
	scene._on_pause_main_menu_requested()
	if paused:
		_fail("MAIN MENU from Pause must unpause the tree before transitioning")
		return
	if scene.pause_menu.visible:
		_fail("Pause Menu should be hidden after choosing MAIN MENU")
		return
	if not PhotosensitivityWarning.skip_on_next_load:
		_fail("MAIN MENU from Fortress Pause should arm the boot-only Warning-screen skip flag before reloading greybox_arena.tscn")
		return
	PhotosensitivityWarning.skip_on_next_load = false
	print("[TEST PASS] MAIN MENU from Fortress Pause unpauses the tree and arms the Warning-screen skip flag for the return trip.")

	# --------------------------------------------------------------------------
	# TEST C: THE WINNING ENDING'S "BACK TO MAIN MENU" ALSO ARMS THE SAME SKIP
	# (a second, independent entry point into the same return authority).
	# --------------------------------------------------------------------------
	print("\n--- TEST C: ENDING CREDITS BACK-TO-MAIN-MENU ALSO ARMS THE WARNING SKIP ---")
	PhotosensitivityWarning.skip_on_next_load = false
	death_scene._on_ending_credits_back_to_main_menu()
	if not PhotosensitivityWarning.skip_on_next_load:
		_fail("Returning to Main Menu from Fortress's ending Credits should arm the boot-only Warning-screen skip")
		return
	PhotosensitivityWarning.skip_on_next_load = false
	print("[TEST PASS] Returning to Main Menu from the ending Credits also arms the Warning-screen skip flag.")

	print("\n========================================================")
	print("ALL RELEASE POLISH CUT 1 FORTRESS DEATH/PAUSE TESTS PASSED CLEANLY.")
	print("========================================================")
	quit(0)
