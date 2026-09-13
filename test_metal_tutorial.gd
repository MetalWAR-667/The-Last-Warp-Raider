extends SceneTree

# PLAYABLE METAL TUTORIAL CUT: verifies the authored linear pre-Stage-1
# tutorial reuses the real movement/fire/POWER/shield/barrel-roll authorities
# directly, never pollutes real score/wave-quota state, cleans up completely,
# and that the give_back_my_beer.wav timing corrective actually lands the
# voice at the real Stage 1 announcement instead of at Run Intro start.

func _new_arena(tutorial_on: bool = true) -> Node:
	var arena_scene = load("res://src/greybox_arena.tscn")
	var arena = arena_scene.instantiate()
	arena.intro_enabled = true
	arena.main_menu_enabled = false
	arena.story_intro_enabled = false
	arena.tutorial_enabled = tutorial_on
	root.add_child(arena)
	return arena

func _init() -> void:
	print("[TEST] Starting Playable Metal Tutorial Test...")

	var arena = _new_arena(true)
	await process_frame
	await process_frame
	arena._process_run_intro(14.0) # fast-forward the existing Run Intro to completion
	await process_frame

	# =========================================================================
	# TEST 1: TUTORIAL OCCURS AFTER INTRO, BEFORE STAGE 1 PROPER
	# =========================================================================
	print("\n--- TEST 1: TUTORIAL STARTS AFTER RUN INTRO, BEFORE STAGE 1 ---")
	if arena.is_intro_active:
		push_error("[TEST FAIL] Run Intro should be finished")
		quit(1)
		return
	if not arena.tutorial_active or arena.tutorial_step != arena.TutorialStep.MOVEMENT:
		push_error("[TEST FAIL] Tutorial should be active and on MOVEMENT immediately after Run Intro")
		quit(1)
		return
	if arena.banner_label.visible:
		push_error("[TEST FAIL] The Stage 1 banner must not appear before the tutorial completes")
		quit(1)
		return
	print("[TEST PASS] Tutorial starts immediately after Run Intro and before any Stage 1 announcement.")

	# =========================================================================
	# TEST 13: give_back_my_beer.wav DOES NOT PLAY DURING THE TUTORIAL
	# =========================================================================
	print("\n--- TEST 13: VOICE LINE DOES NOT PLAY DURING TUTORIAL ---")
	if arena.audio_player.stream == arena.sound_give_back_my_beer:
		push_error("[TEST FAIL] give_back_my_beer.wav must not have played yet -- tutorial is still active")
		quit(1)
		return
	print("[TEST PASS] give_back_my_beer.wav has not played while the tutorial is active.")

	# =========================================================================
	# TEST 2/9/10: STAGE 1 WAVES DO NOT PROGRESS; NO SCORE/QUOTA CONTAMINATION
	# =========================================================================
	print("\n--- TEST 2/9/10: NO WAVE PROGRESSION OR SCORE/QUOTA CONTAMINATION ---")
	var wave_idx_before = arena.current_wave_idx
	var required_before = arena.required_targets_remaining
	var score_before = arena.current_score
	# Real confirmed hits during FIRE/POWER must never touch score.
	arena.tutorial_step = arena.TutorialStep.FIRE
	arena._tutorial_spawn_training_target()
	for i in range(5):
		arena._on_power_changed(1, float(i + 1), 11.0)
	await process_frame
	if arena.current_wave_idx != wave_idx_before:
		push_error("[TEST FAIL] Wave index must not change while the tutorial is active")
		quit(1)
		return
	if arena.required_targets_remaining != required_before:
		push_error("[TEST FAIL] Real wave quota must not be touched by tutorial targets")
		quit(1)
		return
	if arena.current_score != score_before:
		push_error("[TEST FAIL] Tutorial hits must never contaminate the real run score")
		quit(1)
		return
	print("[TEST PASS] Stage 1 waves do not progress and tutorial activity never touches score or wave quota.")

	# =========================================================================
	# TEST 3: MOVEMENT STEP REQUIRES ACTUAL MOVEMENT
	# =========================================================================
	print("\n--- TEST 3: MOVEMENT STEP REQUIRES REAL MOVEMENT ---")
	var arena_m = _new_arena(true)
	await process_frame
	await process_frame
	arena_m._process_run_intro(14.0)
	await process_frame
	if arena_m.tutorial_step != arena_m.TutorialStep.MOVEMENT:
		push_error("[TEST FAIL] Test setup: expected MOVEMENT step")
		quit(1)
		return
	arena_m.player.position += Vector3(0.05, 0.0, 0.0) # a single tiny/accidental nudge
	arena_m._process_tutorial(0.016)
	if arena_m.tutorial_step != arena_m.TutorialStep.MOVEMENT:
		push_error("[TEST FAIL] A single tiny movement should not complete the MOVEMENT step")
		quit(1)
		return
	arena_m.player.position += Vector3(3.0, 0.0, 0.0) # meaningful, sustained movement
	arena_m._process_tutorial(0.016)
	if arena_m.tutorial_step != arena_m.TutorialStep.FIRE:
		push_error("[TEST FAIL] Meaningful movement should advance past the MOVEMENT step")
		quit(1)
		return
	print("[TEST PASS] MOVEMENT step ignores a trivial nudge but advances on real, meaningful movement.")

	# =========================================================================
	# TEST 4: FIRE STEP REQUIRES MEANINGFUL SUSTAINED HITS, NOT ONE CLICK
	# =========================================================================
	print("\n--- TEST 4: FIRE STEP REQUIRES MULTIPLE CONFIRMED HITS ---")
	if not arena_m.tutorial_target:
		push_error("[TEST FAIL] Advancing to FIRE should have spawned a training target")
		quit(1)
		return
	# Drive the REAL confirmed-hit authority (PlayerShip.on_target_hit_confirmed,
	# the exact call GreyboxTarget.take_hit() makes on a landed shot) rather
	# than the tutorial's own signal handler directly, so this exercises the
	# genuine POWER charge/tier mechanism end-to-end.
	arena_m.player.on_target_hit_confirmed(1) # a single confirmed hit
	if arena_m.tutorial_step != arena_m.TutorialStep.FIRE:
		push_error("[TEST FAIL] A single confirmed hit should not complete the FIRE step")
		quit(1)
		return
	for i in range(2, arena_m.TUTORIAL_FIRE_HIT_THRESHOLD + 1):
		arena_m.player.on_target_hit_confirmed(1)
	if arena_m.tutorial_step != arena_m.TutorialStep.POWER:
		push_error("[TEST FAIL] Reaching the FIRE hit threshold should advance to POWER")
		quit(1)
		return
	print("[TEST PASS] FIRE step requires multiple confirmed hits, not a single click.")

	# =========================================================================
	# TEST 5: POWER STEP USES REAL POWER AUTHORITY, COMPLETES AT POWER II
	# =========================================================================
	print("\n--- TEST 5: POWER STEP COMPLETES AT REAL POWER II ---")
	# charge_to_tier_2 defaults to 11.0; TUTORIAL_FIRE_HIT_THRESHOLD hits (5) at
	# 1.0 charge each have already landed above -- keep landing real hits until
	# just below the real tier-2 threshold, confirming POWER step doesn't fire early.
	while arena_m.player.power_charge < arena_m.player.charge_to_tier_2 - 1.0:
		arena_m.player.on_target_hit_confirmed(1)
	if arena_m.player.power_level != 1 or arena_m.tutorial_step != arena_m.TutorialStep.POWER:
		push_error("[TEST FAIL] Test setup: should still be real POWER I, tutorial still on POWER step")
		quit(1)
		return
	arena_m.player.on_target_hit_confirmed(1) # the real hit that crosses into POWER II
	if arena_m.player.power_level < 2:
		push_error("[TEST FAIL] Test setup: real PlayerShip.power_level should now be POWER II")
		quit(1)
		return
	if arena_m.tutorial_step != arena_m.TutorialStep.SHIELD:
		push_error("[TEST FAIL] Reaching POWER II should advance to the SHIELD step")
		quit(1)
		return
	if arena_m.player.is_shield_active:
		push_error("[TEST FAIL] Advancing to SHIELD should have forced the shield down for the lesson")
		quit(1)
		return
	print("[TEST PASS] POWER step uses the real POWER authority and completes exactly at POWER II.")

	# =========================================================================
	# TEST 6: SHIELD STEP USES THE REAL RMB TRANSFER, OBSERVES REAL CHANGE
	# =========================================================================
	print("\n--- TEST 6: SHIELD STEP USES THE REAL RMB TRANSFER ---")
	var power_before_transfer = arena_m.player.power_level
	arena_m.player.try_power_shield_transfer() # the exact call RMB input performs
	if arena_m.player.power_level != power_before_transfer - 1:
		push_error("[TEST FAIL] Real RMB transfer should have decreased POWER by one tier")
		quit(1)
		return
	if not arena_m.player.is_shield_active:
		push_error("[TEST FAIL] Real RMB transfer should have restored the shield")
		quit(1)
		return
	if arena_m.tutorial_step != arena_m.TutorialStep.BARREL_ROLL:
		push_error("[TEST FAIL] Observing the real shield restoration should advance to BARREL_ROLL")
		quit(1)
		return
	print("[TEST PASS] SHIELD step is completed by the real RMB transfer; POWER visibly decreased and shield visibly returned.")

	# =========================================================================
	# TEST 7/8: BARREL ROLL STEP USES THE REAL ROLL AUTHORITY AND COMPLETES
	# =========================================================================
	print("\n--- TEST 7/8: BARREL ROLL STEP USES THE REAL ROLL AUTHORITY ---")
	if not arena_m.tutorial_bullet:
		push_error("[TEST FAIL] Advancing to BARREL_ROLL should have spawned a telegraphed threat")
		quit(1)
		return
	arena_m.player.trigger_barrel_roll() # the exact call Shift/Q/E performs
	if not arena_m.player.is_barrel_rolling:
		push_error("[TEST FAIL] Test setup: real barrel roll should now be active")
		quit(1)
		return
	if arena_m.tutorial_step != arena_m.TutorialStep.COMPLETE:
		push_error("[TEST FAIL] Executing the real barrel roll should reach tutorial COMPLETE")
		quit(1)
		return
	print("[TEST PASS] BARREL_ROLL step is completed by the real roll authority, reaching COMPLETE.")

	# =========================================================================
	# TEST 11/12/14: CLEANUP, STAGE 1 BEGINS NORMALLY, VOICE SYNCED TO BANNER
	# =========================================================================
	print("\n--- TEST 11/12/14: CLEANUP + STAGE 1 HANDOFF + VOICE SYNCED TO BANNER ---")
	await create_timer(arena_m.TUTORIAL_COMPLETE_HOLD + 0.3).timeout
	await process_frame

	if arena_m.tutorial_active or arena_m.tutorial_target or arena_m.tutorial_bullet:
		push_error("[TEST FAIL] Tutorial state/props should be fully cleaned up after completion")
		quit(1)
		return
	if arena_m.metal_tutorial.visible:
		push_error("[TEST FAIL] Metal tutorial transmission should be closed after completion")
		quit(1)
		return
	if not arena_m.banner_label.visible or not arena_m.banner_label.text.contains("GIVE BACK MY BEER"):
		push_error("[TEST FAIL] The real Stage 1 announcement should appear right after tutorial completion")
		quit(1)
		return
	if arena_m.audio_player.stream != arena_m.sound_give_back_my_beer or not arena_m.audio_player.playing:
		push_error("[TEST FAIL] give_back_my_beer.wav should be playing exactly at the Stage 1 announcement")
		quit(1)
		return
	if arena_m.current_wave_idx != 0:
		push_error("[TEST FAIL] Stage 1 wave 0 should have started normally after the tutorial")
		quit(1)
		return
	print("[TEST PASS] Tutorial cleans up completely; Stage 1 begins normally with give_back_my_beer.wav synced to its announcement banner.")

	# =========================================================================
	# TEST 15: STAGE 2 ANNOUNCEMENT REMAINS UNCHANGED (NOT AFFECTED BY THE FIX)
	# =========================================================================
	print("\n--- TEST 15: STAGE 2 ANNOUNCEMENT UNCHANGED ---")
	arena_m._start_stage(arena_m.StageID.STAGE_2_PLANETARY_APPROACH)
	await process_frame
	if not arena_m.banner_label.text.contains("STAGE 2"):
		push_error("[TEST FAIL] Stage 2 announcement text should be unaffected by this cut")
		quit(1)
		return
	print("[TEST PASS] Stage 2 announcement is unaffected by the Stage 1 voice-timing corrective.")

	# =========================================================================
	# TEST 18: NEW-RUN/RESET STARTS THE TUTORIAL CORRECTLY, NO STALE STATE
	# =========================================================================
	print("\n--- TEST 18: NEW RUN RESTARTS TUTORIAL CLEANLY ---")
	arena_m._start_stage(arena_m.StageID.STAGE_1_DEEP_SPACE) # new run
	if arena_m.intro_enabled:
		arena_m._process_run_intro(14.0)
	await process_frame
	if arena_m.tutorial_active and arena_m.tutorial_step != arena_m.TutorialStep.MOVEMENT:
		push_error("[TEST FAIL] A fresh run's tutorial should start cleanly on MOVEMENT, no stale step")
		quit(1)
		return
	if arena_m.tutorial_target != null:
		push_error("[TEST FAIL] No stale training target should exist at the start of a fresh tutorial")
		quit(1)
		return
	if arena_m.tutorial_bullet != null:
		push_error("[TEST FAIL] No stale barrel-roll threat should exist at the start of a fresh tutorial")
		quit(1)
		return
	print("[TEST PASS] Starting a new run restarts the tutorial cleanly with no stale state from the previous run.")

	# =========================================================================
	# TEST 16: RELEASE POLISH CUT 1 -- PAUSE OPENS DURING THE TUTORIAL, FREEZES
	# PROGRESSION, AND RESUMES TO THE SAME STEP
	# Previously _can_open_pause_menu() had an explicit `if tutorial_active:
	# return false` guard, so ESC never opened anything during the Tutorial.
	# =========================================================================
	print("\n--- TEST 16: TUTORIAL PAUSE OPENS, FREEZES PROGRESSION, RESUMES CLEANLY ---")
	var arena_p = _new_arena(true)
	await process_frame
	await process_frame
	arena_p._process_run_intro(14.0)
	await process_frame
	if not arena_p.tutorial_active or arena_p.tutorial_step != arena_p.TutorialStep.MOVEMENT:
		push_error("[TEST FAIL] Test setup: expected Tutorial active on MOVEMENT")
		quit(1)
		return
	if not arena_p._can_open_pause_menu():
		push_error("[TEST FAIL] Pause Menu should now be openable during the Tutorial")
		quit(1)
		return
	arena_p._open_pause_menu()
	if not paused or not arena_p.pause_menu.visible:
		push_error("[TEST FAIL] Opening Pause during the Tutorial should pause the tree and show the Pause Menu")
		quit(1)
		return
	var step_before_pause = arena_p.tutorial_step
	var distance_before_pause = arena_p.tutorial_movement_distance
	# A real engine-level timer (process_always = true) proves real time
	# passes here without relying on any manually-invoked _process() call,
	# which would bypass real SceneTree pause semantics entirely.
	await create_timer(0.2, true).timeout
	if arena_p.tutorial_step != step_before_pause or arena_p.tutorial_movement_distance != distance_before_pause:
		push_error("[TEST FAIL] Tutorial progression must not advance while paused")
		quit(1)
		return
	arena_p._on_pause_resume_requested()
	if paused or arena_p.pause_menu.visible:
		push_error("[TEST FAIL] Resume should unpause the tree and hide the Pause Menu")
		quit(1)
		return
	if arena_p.tutorial_step != step_before_pause:
		push_error("[TEST FAIL] Resume should return to the exact same tutorial step")
		quit(1)
		return
	print("[TEST PASS] Pause opens during the Tutorial, freezes progression via the real tree pause, and Resume returns to the same step.")

	# =========================================================================
	# TEST 17: PAUSING DURING THE COMPLETE HOLD DOES NOT FINISH THE TUTORIAL
	# SceneTree.create_timer() defaults process_always to true; the COMPLETE-
	# hold timer now explicitly passes false so pausing during that final
	# hold cannot silently finish/clean up the tutorial in the background.
	# =========================================================================
	print("\n--- TEST 17: PAUSE DURING COMPLETE HOLD DOES NOT FINISH THE TUTORIAL ---")
	arena_p.tutorial_step = arena_p.TutorialStep.BARREL_ROLL
	arena_p._tutorial_advance_from_barrel_roll() # the exact call that starts the COMPLETE hold timer
	if arena_p.tutorial_step != arena_p.TutorialStep.COMPLETE or not arena_p.tutorial_active:
		push_error("[TEST FAIL] Test setup: expected the tutorial to reach COMPLETE and still be active during the hold")
		quit(1)
		return
	arena_p._open_pause_menu()
	await create_timer(arena_p.TUTORIAL_COMPLETE_HOLD + 0.3, true).timeout
	if not arena_p.tutorial_active:
		push_error("[TEST FAIL] The COMPLETE hold must not finish the tutorial while paused")
		quit(1)
		return
	arena_p._on_pause_resume_requested()
	await create_timer(arena_p.TUTORIAL_COMPLETE_HOLD + 0.3, true).timeout
	if arena_p.tutorial_active:
		push_error("[TEST FAIL] The COMPLETE hold should finish the tutorial normally once resumed")
		quit(1)
		return
	print("[TEST PASS] Pausing during the COMPLETE hold prevents the tutorial from finishing in the background; it completes normally once resumed.")

	print("\n========================================================")
	print("ALL PLAYABLE METAL TUTORIAL TESTS PASSED CLEANLY.")
	print("========================================================")
	quit(0)
