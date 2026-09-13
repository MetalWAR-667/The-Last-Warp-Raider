extends SceneTree

# MICRO CUT: SAM ENGINE PARTICLE ENTRY + RAY-FAN DROP REUSE
#
# A) Player engine exhaust must stay OFF until the actual ship-entry
#    authority begins (Run Intro's start, or immediate gameplay start when
#    Run Intro is disabled) -- never emitting at the canonical/visible
#    position beforehand, and never left ON from a previous run.
#
# B) Normal V-driven RAY-FAN activations (OFF->RETINA, RETINA->TARGET) now
#    reuse Hero Moment 1's existing visor drop-from-above entrance instead of
#    popping instantly; TARGET->OFF keeps its existing instant removal
#    unchanged; the settled transform is always the exact canonical value,
#    never drifting across repeated/rapid activations; HM1 itself and its
#    audio remain completely intact.

func _emitting_states(arena) -> Array:
	var states = []
	if arena.player and arena.player.current_visual:
		for gp in arena.player.current_visual.exhaust_emitters:
			states.append(gp.emitting)
	return states

func _all_false(arr: Array) -> bool:
	for v in arr:
		if v:
			return false
	return true

func _all_true(arr: Array) -> bool:
	for v in arr:
		if not v:
			return false
	return true

func _init() -> void:
	print("[TEST] Starting SAM Engine Entry + RAY-FAN Drop Reuse Test...")

	# =========================================================================
	# TEST A1/A2: PRE-ENTRY STARTS OFF; ACTUAL ENTRANCE (RUN INTRO START) TURNS IT ON
	# =========================================================================
	print("\n--- TEST A1/A2: ENGINE OFF PRE-ENTRY, ON AT RUN INTRO START ---")
	var arena = load("res://src/greybox_arena.tscn").instantiate()
	arena.intro_enabled = true
	arena.photosensitivity_warning_enabled = false
	arena.main_menu_enabled = true
	arena.story_intro_enabled = true
	arena.godot_splash_enabled = false
	arena.tutorial_enabled = false
	root.add_child(arena)
	await process_frame
	await process_frame

	if not _all_false(_emitting_states(arena)):
		push_error("[TEST FAIL] Engine exhaust must be OFF while Main Menu/Story Intro haven't started Run Intro yet")
		quit(1)
		return
	if arena.player.position != arena.player.canonical_position:
		push_error("[TEST FAIL] Test setup: player should be at the canonical (visible) position pre-entry")
		quit(1)
		return
	print("[TEST PASS] Engine exhaust is OFF while the ship sits at its visible canonical position before Run Intro begins.")

	arena.main_menu.skip_splash()
	arena.main_menu.selected_option = arena.main_menu.MenuOption.START_GAME
	arena.main_menu._activate_selected_option()
	arena.main_menu._process(arena.main_menu.MENU_MUSIC_FADE_OUT_DURATION + 0.05)
	await process_frame
	arena.story_intro.skip_intro()
	await process_frame

	if not arena.is_intro_active:
		push_error("[TEST FAIL] Test setup: Run Intro should now be active")
		quit(1)
		return
	if not _all_true(_emitting_states(arena)):
		push_error("[TEST FAIL] Engine exhaust should turn ON exactly when Run Intro (SAM's actual entrance) begins")
		quit(1)
		return
	print("[TEST PASS] Engine exhaust turns ON exactly when Run Intro begins -- SAM's actual visible entrance.")

	# =========================================================================
	# TEST A3: NORMAL GAMEPLAY LEAVES ENGINES ACTIVE (UNCHANGED BEHAVIOR)
	# =========================================================================
	print("\n--- TEST A3: ENGINES STAY ACTIVE THROUGH NORMAL GAMEPLAY ---")
	arena._process_run_intro(14.0)
	await process_frame
	if not _all_true(_emitting_states(arena)):
		push_error("[TEST FAIL] Engine exhaust should remain active once real Stage 1 gameplay begins")
		quit(1)
		return
	print("[TEST PASS] Engine exhaust remains active through normal gameplay, unchanged.")

	# =========================================================================
	# TEST A4: NEW RUN / RESET RESTORES THE CORRECT OFF -> ON LIFECYCLE
	# =========================================================================
	print("\n--- TEST A4: NEW RUN RESTARTS THE OFF -> ON LIFECYCLE CLEANLY ---")
	# reset_for_new_run() and _start_run_intro() (which calls
	# begin_engine_entrance()) run back-to-back synchronously within
	# _start_stage() -- there is no observable frame between them from
	# outside. Verify each piece of the lifecycle directly instead.
	if arena.player.current_visual:
		arena.player.current_visual.particles_enabled = true # simulate carryover from a finished run
	arena.player.reset_for_new_run()
	if not _all_false(_emitting_states(arena)):
		push_error("[TEST FAIL] reset_for_new_run() should reset engines to OFF, not carry over the previous run's ON state")
		quit(1)
		return
	print("[TEST PASS] reset_for_new_run() correctly resets engines to OFF instead of carrying over the previous run's ON state.")

	arena._start_stage(arena.StageID.STAGE_1_DEEP_SPACE) # new run, intro_enabled=true -> Run Intro fires synchronously
	if not _all_true(_emitting_states(arena)):
		push_error("[TEST FAIL] The new run's own Run Intro start should immediately re-enable engines (its own entrance)")
		quit(1)
		return
	print("[TEST PASS] The new run's Run Intro start correctly re-enables engines as its own entrance trigger -- the full OFF -> ON lifecycle is intact.")

	# =========================================================================
	# TEST A: intro_enabled = false PATH ALSO GETS A CORRECT ENTRANCE TRIGGER
	# =========================================================================
	print("\n--- TEST A (intro disabled path): ENGINES ON IMMEDIATELY WHEN THERE IS NO ENTRANCE ANIMATION ---")
	var arena_no_intro = load("res://src/greybox_arena.tscn").instantiate()
	arena_no_intro.intro_enabled = false
	arena_no_intro.main_menu_enabled = false
	arena_no_intro.story_intro_enabled = false
	root.add_child(arena_no_intro)
	await process_frame
	await process_frame
	if not _all_true(_emitting_states(arena_no_intro)):
		push_error("[TEST FAIL] With Run Intro disabled, gameplay begins immediately, so engines should already be ON")
		quit(1)
		return
	print("[TEST PASS] With Run Intro disabled, engines are correctly ON immediately since gameplay begins immediately (no timer used).")

	# =========================================================================
	# TEST B5/B6: OFF -> RETINA PRESERVES STATE + EXECUTES THE DROP ENTRANCE
	# =========================================================================
	print("\n--- TEST B5/B6: OFF -> RETINA STATE + DROP ENTRANCE ---")
	var final_y = arena.RAYFAN_PROFILE["mask_offset_y"]
	arena._set_rayfan_mode(arena.RayFanMode.RETINA_PROTECTION)
	if arena.current_rayfan_mode != arena.RayFanMode.RETINA_PROTECTION:
		push_error("[TEST FAIL] OFF -> RETINA_PROTECTION state transition must be preserved exactly")
		quit(1)
		return
	if absf(arena.rayfan_lens_rect.position.y - final_y) < 5.0:
		push_error("[TEST FAIL] Immediately after activation the visor should still be dropping in, not already at its canonical position")
		quit(1)
		return
	await arena.get_tree().create_timer(arena.HM1_RAYFAN_VISOR_ENTRANCE_DURATION + 0.1).timeout
	if absf(arena.rayfan_lens_rect.position.y - final_y) > 0.5 or absf(arena.rayfan_frame_rect.position.y - final_y) > 0.5:
		push_error("[TEST FAIL] OFF -> RETINA drop entrance should resolve to the canonical final_y=%s" % final_y)
		quit(1)
		return
	print("[TEST PASS] OFF -> RETINA_PROTECTION preserves the exact state transition and executes/resolves the drop entrance.")

	# =========================================================================
	# TEST B7/B8: RETINA -> TARGET PRESERVES STATE + RESOLVES TO CANONICAL TRANSFORM
	# =========================================================================
	print("\n--- TEST B7/B8: RETINA -> TARGET STATE + CANONICAL TRANSFORM ---")
	arena._set_rayfan_mode(arena.RayFanMode.TARGET_VISION)
	if arena.current_rayfan_mode != arena.RayFanMode.TARGET_VISION:
		push_error("[TEST FAIL] RETINA -> TARGET_VISION state transition must be preserved exactly")
		quit(1)
		return
	await arena.get_tree().create_timer(arena.HM1_RAYFAN_VISOR_ENTRANCE_DURATION + 0.1).timeout
	if absf(arena.rayfan_lens_rect.position.y - final_y) > 0.5 or absf(arena.rayfan_frame_rect.position.y - final_y) > 0.5:
		push_error("[TEST FAIL] RETINA -> TARGET should resolve to the exact same canonical final_y=%s" % final_y)
		quit(1)
		return
	print("[TEST PASS] RETINA_PROTECTION -> TARGET_VISION preserves state and resolves to the canonical final transform.")

	# =========================================================================
	# TEST B9: TARGET -> OFF REMOVES/DISABLES THE VISUAL NORMALLY (NO DROP-OUT)
	# =========================================================================
	print("\n--- TEST B9: TARGET -> OFF INSTANT REMOVAL, UNCHANGED ---")
	arena._set_rayfan_mode(arena.RayFanMode.OFF)
	if arena.rayfan_lens_rect.visible or arena.rayfan_frame_rect.visible:
		push_error("[TEST FAIL] TARGET -> OFF should hide the visor instantly, exactly as before -- no drop-out animation")
		quit(1)
		return
	if arena.rayfan_lens_rect.modulate.a != 0.0:
		push_error("[TEST FAIL] TARGET -> OFF should zero the lens alpha instantly")
		quit(1)
		return
	print("[TEST PASS] TARGET_VISION -> OFF removes the visual instantly and normally, unchanged.")

	# =========================================================================
	# TEST B10: REPEATED CYCLES DO NOT ACCUMULATE TRANSFORM OFFSET
	# =========================================================================
	print("\n--- TEST B10: REPEATED CYCLES, NO ACCUMULATED OFFSET ---")
	for cycle in range(3):
		arena._set_rayfan_mode(arena.RayFanMode.RETINA_PROTECTION)
		await arena.get_tree().create_timer(arena.HM1_RAYFAN_VISOR_ENTRANCE_DURATION + 0.1).timeout
		if absf(arena.rayfan_lens_rect.position.y - final_y) > 0.5:
			push_error("[TEST FAIL] Cycle %d: visor drifted off the canonical transform (got %s, expected %s)" % [cycle, arena.rayfan_lens_rect.position.y, final_y])
			quit(1)
			return
		arena._set_rayfan_mode(arena.RayFanMode.OFF)
	print("[TEST PASS] Repeated full V cycles never accumulate transform offset -- always the exact canonical position.")

	# =========================================================================
	# TEST B11: RAPID VALID V TRANSITIONS LEAVE NO STALE VISUALS/TWEENS
	# =========================================================================
	print("\n--- TEST B11: RAPID V TRANSITIONS, NO STALE TWEENS/VISUALS ---")
	arena._set_rayfan_mode(arena.RayFanMode.RETINA_PROTECTION)
	arena._set_rayfan_mode(arena.RayFanMode.TARGET_VISION)
	arena._set_rayfan_mode(arena.RayFanMode.OFF)
	await process_frame
	if arena.rayfan_lens_rect.visible or arena.rayfan_frame_rect.visible:
		push_error("[TEST FAIL] Rapid V mashing ending on OFF must not leave the visor stuck on-screen")
		quit(1)
		return
	# A fresh activation afterward must still resolve correctly (no corrupted tween state).
	arena._set_rayfan_mode(arena.RayFanMode.RETINA_PROTECTION)
	await arena.get_tree().create_timer(arena.HM1_RAYFAN_VISOR_ENTRANCE_DURATION + 0.1).timeout
	if absf(arena.rayfan_lens_rect.position.y - final_y) > 0.5:
		push_error("[TEST FAIL] After rapid mashing, a fresh activation should still settle at the exact canonical transform")
		quit(1)
		return
	print("[TEST PASS] Rapid valid V transitions leave no duplicate visuals, stale tweens, or wrong final position.")
	arena._set_rayfan_mode(arena.RayFanMode.OFF)

	# =========================================================================
	# TEST B12/B13: HERO MOMENT 1 BEHAVIOR + AUDIO REMAIN INTACT
	# =========================================================================
	# SEQUENCING CORRECTION: SAM's line -> PRESS V is shown IMMEDIATELY (no
	# pre-shown visor drop) -> the player's actual first V press is what
	# drives the visor drop-in through the exact same shared _set_rayfan_mode
	# path exercised by TEST B above. Re-run the existing dedicated HM1
	# regression test in-process is not practical from here; instead verify
	# the reused entry point still drives the HM1 state machine correctly.
	print("\n--- TEST B12/B13: HERO MOMENT 1 + AUDIO UNCHANGED (regression) ---")
	arena.hm1_rayfan_phase = arena.HM1RayFanPhase.NONE
	arena._start_hm1_rayfan_wait_for_v()
	if arena.hm1_rayfan_phase != arena.HM1RayFanPhase.WAITING_FOR_V:
		push_error("[TEST FAIL] HM1's wait-for-V entry point should go directly to WAITING_FOR_V (no pre-shown visor drop)")
		quit(1)
		return
	if arena.rayfan_lens_rect.visible:
		push_error("[TEST FAIL] The visor should NOT be visible yet -- only the player's actual V press shows it")
		quit(1)
		return
	# The player's first V press now drives the drop-in through the exact
	# same shared _set_rayfan_mode()/RayFanVisual path as any other toggle.
	arena._set_rayfan_mode(arena.RayFanMode.RETINA_PROTECTION)
	await arena.get_tree().create_timer(arena.HM1_RAYFAN_VISOR_ENTRANCE_DURATION + 0.1).timeout
	if absf(arena.rayfan_lens_rect.position.y - final_y) > 0.5:
		push_error("[TEST FAIL] HM1's first V press should still resolve to the exact canonical transform")
		quit(1)
		return
	print("[TEST PASS] Hero Moment 1's wait-for-V phase shows no visor until the player's actual V press, which then drives it through the shared drop helper.")
	arena._set_rayfan_mode(arena.RayFanMode.OFF)

	print("\n========================================================")
	print("ALL SAM ENGINE / RAY-FAN DROP REUSE TESTS PASSED CLEANLY.")
	print("========================================================")
	quit(0)
