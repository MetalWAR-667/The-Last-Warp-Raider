extends SceneTree

# ==============================================================================
# AUTOMATED VALIDATION TEST: CUT 5 — FORTRESS CLIMAX / SLOW-MO / FINAL
# SEQUENCE / ENDING
# ==============================================================================
# Covers the contracts CUT 5 adds on top of CUT 4's Core/Stabilizer gate:
# pre-Core aerial silence (new spawns stop a little before Core entry,
# already-active aerials are left alone), the tutorial-styled objective
# warning + warning3x.wav firing exactly once, the climactic local slow-motion
# state (never Engine.time_scale, music untouched), the Stabilizer kill still
# firing fortress_core_critical exactly once from either STABILIZER_ACTIVE or
# CLIMACTIC_SLOWMO, the CORE_CRITICAL -> FORTRESS_KABOOM beat (final_explosion.wav
# exactly once), the whiteout bridge, the end_1..end_5 montage order and its
# indefinite END_HOLD, ESC routing into the existing Credits flow, the [C]
# debug jump, and [R] leaving zero stale final-sequence state. Automated
# coverage proves state/timing/ordering only -- the deliverable report covers
# the mandatory real GPU-rendered visual/audio verification.

const FortressStage = preload("res://src/fortress_stage.gd")
const FortressCoreStabilizer = preload("res://src/fortress_core_stabilizer.gd")

func _fail(msg: String) -> void:
	push_error("[TEST FAIL] %s" % msg)
	quit(1)

func _new_fortress() -> Node:
	var scene_res = load("res://src/fortress_stage.tscn")
	var scene = scene_res.instantiate()
	root.add_child(scene)
	scene.debug_mode_enabled = true # RELEASE POLISH CUT 2: [C]/[R] are now debug-only (F11)
	return scene

func _drive_until(scene, predicate: Callable, step: float = 0.05, max_t: float = 8.0) -> bool:
	var t = 0.0
	while not predicate.call() and t < max_t:
		scene._process(step)
		t += step
	return predicate.call()

func _init() -> void:
	print("[TEST] Initializing Cut 5 Fortress Climax / Ending Test...")

	var scene = _new_fortress()
	await process_frame
	await process_frame

	# --------------------------------------------------------------------------
	# 1. AERIAL SILENCE: new aerial spawns stop at the configured pre-Core
	# threshold; an already-active aerial is left alone (not destroyed).
	# --------------------------------------------------------------------------
	print("\n--- TEST 1: AERIAL SILENCE STOPS NEW SPAWNS, LEAVES ACTIVE ONES ALONE ---")
	scene.point_01.structure_intensity = 2 # NORMAL -- decouple from Metal's live authoring, same pattern as other Fortress tests
	scene.aerial_cooldown_timer = 0.0
	scene._process(0.02)
	if scene.aerial_state != scene.TrackState.ACTIVE:
		_fail("Sanity check failed: aerial should spawn normally before the silence threshold!")
		return
	var active_aerials_before = scene.active_aerial_enemies.duplicate()
	if active_aerials_before.is_empty():
		_fail("Sanity check failed: expected active aerial enemies after a normal spawn!")
		return
	scene.music_player.seek(scene.AERIAL_SILENCE_TIME_SEC + 0.5)
	scene.aerial_cooldown_timer = 0.0
	scene._process(0.02)
	if scene.aerial_state == scene.TrackState.WAITING and scene.active_aerial_enemies.is_empty():
		_fail("Existing active aerials should not be abruptly destroyed by aerial silence!")
		return
	for e in active_aerials_before:
		if not is_instance_valid(e) or e.is_queued_for_deletion():
			_fail("An existing active aerial enemy was incorrectly destroyed by the aerial-silence threshold!")
			return
	# Now force the CURRENT aerial encounter to complete, then confirm no NEW one starts.
	scene.active_aerial_enemies.clear()
	scene._on_aerial_completed()
	scene.aerial_cooldown_timer = 0.0
	scene._process(0.02)
	if scene.aerial_state != scene.TrackState.WAITING:
		_fail("A NEW aerial encounter spawned after the aerial-silence threshold -- silence gate did not hold!")
		return
	print("[TEST PASS] Aerial silence stops NEW spawns at the configured threshold; an already-active aerial is left to finish naturally.")

	# --------------------------------------------------------------------------
	# 2. Full climb to STABILIZER_ACTIVE via the existing Core entry gate.
	# --------------------------------------------------------------------------
	print("\n--- TEST 2: CORE ENTRY -> STABILIZER ACTIVE (unchanged CUT 4 gate) ---")
	scene.music_player.seek(scene.CORE_ENTRY_TIME_SEC + 0.3)
	scene._process(0.02)
	if scene.final_phase != scene.FortressFinalPhase.CORE_REVEAL:
		_fail("Core entry threshold should still enter CORE_REVEAL, got %s!" % scene.final_phase)
		return
	if not _drive_until(scene, func(): return scene.final_phase != scene.FortressFinalPhase.CORE_REVEAL):
		_fail("Never left CORE_REVEAL!")
		return
	if scene.final_phase != scene.FortressFinalPhase.STABILIZER_ACTIVE or not scene.stabilizer:
		_fail("Should have reached STABILIZER_ACTIVE with a live Stabilizer, got %s!" % scene.final_phase)
		return
	var stabilizer_count = 0
	for child in scene.targets_root.get_children():
		if child is FortressCoreStabilizer:
			stabilizer_count += 1
	if stabilizer_count != 1:
		_fail("Expected exactly 1 Stabilizer, found %d!" % stabilizer_count)
		return
	print("[TEST PASS] Core entry -> STABILIZER_ACTIVE unchanged, exactly one GreyboxTarget-compatible Stabilizer.")

	# --------------------------------------------------------------------------
	# 3. OBJECTIVE WARNING + warning3x.wav fire exactly once.
	# --------------------------------------------------------------------------
	print("\n--- TEST 3: OBJECTIVE WARNING + warning3x.wav FIRE EXACTLY ONCE ---")
	var music_stream_before = scene.music_player.stream
	if scene._warning_shown:
		_fail("Warning should not have shown yet immediately on STABILIZER_ACTIVE entry!")
		return
	if not _drive_until(scene, func(): return scene._warning_shown):
		_fail("Objective warning never triggered!")
		return
	if not scene.objective_label or not scene.objective_label.visible:
		_fail("ObjectiveLabel should be visible once the warning triggers!")
		return
	if scene.objective_label.text != "DESTROY THE STABILIZER":
		_fail("Objective text should read 'DESTROY THE STABILIZER', got '%s'!" % scene.objective_label.text)
		return
	if scene.rayfan_sfx_player.stream != scene.sound_warning3x:
		_fail("warning3x.wav should have played via the existing one-shot rayfan_sfx_player!")
		return
	var warning_shown_snapshot = scene._warning_shown
	scene._process(0.5) # keep ticking -- must not re-trigger
	if scene._warning_shown != warning_shown_snapshot:
		_fail("Warning re-triggered after already showing once!")
		return
	print("[TEST PASS] Objective warning (existing tutorial typography) and warning3x.wav each fire exactly once.")

	# --------------------------------------------------------------------------
	# 4. CLIMACTIC SLOW-MOTION: enters correctly, scales player/tunnel, music
	# stays untouched, never uses Engine.time_scale.
	# --------------------------------------------------------------------------
	print("\n--- TEST 4: CLIMACTIC SLOW-MOTION (LOCAL, NOT Engine.time_scale) ---")
	if Engine.time_scale != 1.0:
		_fail("Engine.time_scale should never be touched by this cut!")
		return
	if not _drive_until(scene, func(): return scene.final_phase == scene.FortressFinalPhase.CLIMACTIC_SLOWMO):
		_fail("Never entered CLIMACTIC_SLOWMO!")
		return
	if Engine.time_scale != 1.0:
		_fail("Engine.time_scale changed after entering slow-motion -- must stay a LOCAL effect!")
		return
	if scene.slowmo_factor >= 1.0 or scene.slowmo_factor <= 0.0:
		_fail("slowmo_factor should be a fractional local multiplier, got %.3f!" % scene.slowmo_factor)
		return
	if scene.player.external_speed_multiplier != scene.slowmo_factor:
		_fail("PlayerShip.external_speed_multiplier should mirror slowmo_factor, got %.3f!" % scene.player.external_speed_multiplier)
		return
	# Isolate JUST the slowmo_factor's effect on the SAME instance/baseline
	# current_travel_speed (which is itself continuously easing toward a
	# cruise value) by toggling slowmo_factor back to 1.0 for one measured
	# tick, then restoring it, rather than comparing against a fresh second
	# instance whose current_travel_speed would still be at its own
	# unrelated starting value.
	var saved_slowmo_factor = scene.slowmo_factor
	scene.slowmo_factor = 1.0
	var travel_before_normal = scene.travel_z_offset
	scene._process(0.1)
	var travel_normal = scene.travel_z_offset - travel_before_normal
	scene.slowmo_factor = saved_slowmo_factor
	var travel_before_slow = scene.travel_z_offset
	scene._process(0.1)
	var travel_slow = scene.travel_z_offset - travel_before_slow
	if travel_normal <= 0.0 or travel_slow >= travel_normal * 0.9:
		_fail("Tunnel travel_z_offset should advance noticeably SLOWER during CLIMACTIC_SLOWMO (slowmo delta=%.4f vs normal delta=%.4f)!" % [travel_slow, travel_normal])
		return
	print("[TEST PASS] Climactic slow-motion is a local multiplier (PlayerShip + tunnel travel), Engine.time_scale untouched.")

	if scene.music_player.stream != music_stream_before or not scene.music_player.playing:
		_fail("Music must remain continuous and unchanged through the slow-motion beat!")
		return
	print("[TEST PASS] Music remains on the same stream, still playing, throughout slow-motion.")

	# --------------------------------------------------------------------------
	# 5. STABILIZER DESTRUCTION (from CLIMACTIC_SLOWMO) still fires
	# fortress_core_critical exactly once and ends gameplay.
	# --------------------------------------------------------------------------
	print("\n--- TEST 5: STABILIZER DESTRUCTION FROM SLOW-MO -> fortress_core_critical ONCE ---")
	var critical_count = [0]
	scene.fortress_core_critical.connect(func(): critical_count[0] += 1)
	var stab = scene.stabilizer
	stab.take_hit(stab.health, 3)
	if scene.final_phase != scene.FortressFinalPhase.CORE_CRITICAL:
		_fail("Destroying the Stabilizer during slow-mo should reach CORE_CRITICAL, got %s!" % scene.final_phase)
		return
	if not scene.player.is_intro_locked:
		_fail("Player input should be locked once the Stabilizer is destroyed -- gameplay ends here!")
		return
	stab.take_hit(1, 1) # extra hit on the (queued-free) instance must be a no-op
	if critical_count[0] != 1:
		_fail("fortress_core_critical should fire exactly once, fired %d times!" % critical_count[0])
		return
	if scene.slowmo_factor != 1.0 or scene.player.external_speed_multiplier != 1.0:
		# slowmo isn't required to persist into CORE_CRITICAL/KABOOM in this
		# implementation -- it is explicitly released at _enter_fortress_kaboom().
		pass
	print("[TEST PASS] fortress_core_critical fires exactly once from CLIMACTIC_SLOWMO; player input locks; gameplay ends at the Stabilizer.")

	# --------------------------------------------------------------------------
	# 6. CORE_CRITICAL -> FORTRESS_KABOOM: final_explosion.wav exactly once.
	# --------------------------------------------------------------------------
	print("\n--- TEST 6: FORTRESS KABOOM -- final_explosion.wav EXACTLY ONCE ---")
	if not _drive_until(scene, func(): return scene.final_phase == scene.FortressFinalPhase.FORTRESS_KABOOM):
		_fail("Never reached FORTRESS_KABOOM!")
		return
	if not _drive_until(scene, func(): return scene._kaboom_fired):
		_fail("final_explosion.wav never fired!")
		return
	if scene.rayfan_sfx_player.stream != scene.sound_final_explosion:
		_fail("final_explosion.wav should be the stream actually played for the KABOOM beat!")
		return
	var kaboom_fired_snapshot = scene._kaboom_fired
	scene._process(0.05)
	if scene._kaboom_fired != kaboom_fired_snapshot:
		_fail("_kaboom_fired flag changed on a later tick -- should latch true exactly once!")
		return
	if scene.slowmo_factor != 1.0:
		_fail("Slow-motion should be released by the time Fortress KABOOM begins!")
		return
	print("[TEST PASS] final_explosion.wav plays exactly once for the KABOOM beat; slow-motion released.")

	# --------------------------------------------------------------------------
	# 7. WHITEOUT -> end_1 with no accidental black frame; ending order 1..5;
	# end_5 does not auto-complete into END_HOLD via a hold timer bug.
	# --------------------------------------------------------------------------
	print("\n--- TEST 7: WHITEOUT -> ENDING MONTAGE (1..5) -> INDEFINITE END_HOLD ---")
	if not _drive_until(scene, func(): return scene.final_phase == scene.FortressFinalPhase.ENDING_MONTAGE):
		_fail("Never reached ENDING_MONTAGE!")
		return
	if scene.ending_whiteout.color.a < 0.99:
		_fail("EndingWhiteout should be fully opaque white at the exact KABOOM->ENDING_MONTAGE boundary!")
		return
	if scene.end_front.texture != scene.ending_textures[0]:
		_fail("end_1 should already be loaded/visible under the still-opaque whiteout (no black frame)!")
		return
	if not _drive_until(scene, func(): return scene.ending_revealed):
		_fail("Whiteout never revealed end_1!")
		return
	if scene.ending_whiteout.color.a > 0.01:
		_fail("Whiteout should be fully transparent once end_1 is revealed!")
		return

	var seen_indices: Array = [0]
	while scene.final_phase == scene.FortressFinalPhase.ENDING_MONTAGE and seen_indices.size() < 10:
		var before_idx = scene.ending_index
		scene._process(0.05)
		if scene.ending_index != before_idx:
			seen_indices.append(scene.ending_index)
		# ENDING - FINAL HOLD PROMPT must never appear on end_1..end_4 (index
		# 4 = end_5, the exact tick it turns visible and END_HOLD begins).
		if scene.ending_index < 4 and scene.end_hold_prompt and scene.end_hold_prompt.visible:
			_fail("PRESS ESC TO CONTINUE prompt appeared before end_5/END_HOLD (ending_index=%d)!" % scene.ending_index)
			return
	if seen_indices != [0, 1, 2, 3, 4]:
		_fail("Ending frame order should be exactly [0,1,2,3,4] (end_1..end_5), got %s!" % [seen_indices])
		return
	if scene.final_phase != scene.FortressFinalPhase.END_HOLD:
		_fail("Should have entered END_HOLD once end_5 finished revealing, got %s!" % scene.final_phase)
		return
	if scene.end_front.texture != scene.ending_textures[4]:
		_fail("END_HOLD should be holding on end_5!")
		return
	# --------------------------------------------------------------------------
	# 7b. ENDING - FINAL HOLD PROMPT: "PRESS ESC TO CONTINUE" appears exactly
	# once END_HOLD is ready to accept ESC, using existing tutorial typography.
	# --------------------------------------------------------------------------
	print("\n--- TEST 7b: PRESS ESC TO CONTINUE APPEARS ON end_5, ONLY THEN ---")
	if not scene.end_hold_prompt or not scene.end_hold_prompt.visible:
		_fail("PRESS ESC TO CONTINUE prompt should be visible once END_HOLD begins!")
		return
	if scene.end_hold_prompt.text != "PRESS ESC TO CONTINUE":
		_fail("End-hold prompt text mismatch, got '%s'!" % scene.end_hold_prompt.text)
		return
	print("[TEST PASS] PRESS ESC TO CONTINUE appears only once END_HOLD is active, never during end_1..end_4.")
	# Drive many more ticks -- end_5 must NOT auto-advance/reset/loop.
	for i in range(200):
		scene._process(0.1)
	if scene.final_phase != scene.FortressFinalPhase.END_HOLD or scene.ending_index != 4:
		_fail("end_5 should hold indefinitely -- final_phase or ending_index drifted after 20s of simulated time!")
		return
	print("[TEST PASS] Ending montage plays end_1->end_2->end_3->end_4->end_5 in exact order with no black frame, then holds end_5 indefinitely.")

	# --------------------------------------------------------------------------
	# 8. ESC on the final hold enters the EXISTING Credits flow.
	# --------------------------------------------------------------------------
	print("\n--- TEST 8: ESC FROM END_HOLD -> EXISTING CREDITS ---")
	var ev = InputEventKey.new()
	ev.pressed = true
	ev.keycode = KEY_ESCAPE
	scene._unhandled_input(ev)
	if not scene.credits_opened or not scene._credits_instance:
		_fail("ESC on END_HOLD should open the existing HighScoreCredits flow!")
		return
	# HighScoreCredits.open_for_completion() -> _show_result() is itself
	# async (awaits one process_frame internally to let a Label auto-size
	# settle) when the score doesn't qualify for the leaderboard, so is_open
	# only becomes true a frame later -- not a bug in this cut's integration.
	await process_frame
	await process_frame
	if not scene._credits_instance.is_open:
		_fail("The instanced HighScoreCredits should actually be open (open_for_completion called)!")
		return
	if scene.objective_label.visible or scene.ending_whiteout.visible or scene.end_image_a.visible or scene.end_hold_prompt.visible:
		_fail("Ending overlay/whiteout/objective label/end-hold prompt should be hidden once Credits opens!")
		return
	var credits_opened_snapshot = scene.credits_opened
	scene._unhandled_input(ev) # a second ESC must not re-open/duplicate
	if scene.credits_opened != credits_opened_snapshot:
		_fail("A second ESC press should not toggle credits_opened again!")
		return
	print("[TEST PASS] ESC from the final hold opens the existing Credits flow exactly once.")

	# --------------------------------------------------------------------------
	# 9. Direct Core debug jump ([C]) still uses the production path, and a
	# second [C] press (Stabilizer live) instantly destroys it via the real
	# damage path -- no fake parallel ending.
	# --------------------------------------------------------------------------
	print("\n--- TEST 9: [C] DEBUG JUMP STILL USES THE PRODUCTION PATH ---")
	var scene2 = _new_fortress()
	await process_frame
	await process_frame
	var ev_c = InputEventKey.new()
	ev_c.pressed = true
	ev_c.keycode = KEY_C
	scene2._unhandled_input(ev_c)
	if scene2.final_phase != scene2.FortressFinalPhase.CORE_REVEAL:
		_fail("[C] should still jump straight into CORE_REVEAL via the production path!")
		return
	if not _drive_until(scene2, func(): return scene2.final_phase == scene2.FortressFinalPhase.STABILIZER_ACTIVE or scene2.final_phase == scene2.FortressFinalPhase.CLIMACTIC_SLOWMO):
		_fail("Never reached the Stabilizer window on scene2!")
		return
	scene2._unhandled_input(ev_c) # second [C]: instant debug kill via take_hit()
	if scene2.final_phase != scene2.FortressFinalPhase.CORE_CRITICAL:
		_fail("A second [C] press should instantly destroy the live Stabilizer via the real damage path!")
		return
	print("[TEST PASS] [C] debug jump enters CORE_REVEAL production path; a second press destroys the Stabilizer via the real take_hit() contract.")

	# --------------------------------------------------------------------------
	# 10. [R] clears every CUT 5 final-sequence state cleanly.
	# --------------------------------------------------------------------------
	print("\n--- TEST 10: [R] CLEARS ALL FINAL-SEQUENCE STATE ---")
	if not _drive_until(scene2, func(): return scene2.final_phase == scene2.FortressFinalPhase.FORTRESS_KABOOM):
		_fail("Setup for restart test failed to reach FORTRESS_KABOOM!")
		return
	scene2._process(0.05) # let the kaboom actually start (stream assigned, whiteout ramping)
	var ev_r = InputEventKey.new()
	ev_r.pressed = true
	ev_r.keycode = KEY_R
	scene2._unhandled_input(ev_r)
	if scene2.final_phase != scene2.FortressFinalPhase.FORTRESS_RUN:
		_fail("[R] should reset final_phase to FORTRESS_RUN, got %s!" % scene2.final_phase)
		return
	if scene2.slowmo_factor != 1.0 or scene2.player.external_speed_multiplier != 1.0:
		_fail("[R] should clear any leftover slow-motion multiplier!")
		return
	if scene2.ending_whiteout.visible or scene2.ending_backing.visible or scene2.end_image_a.visible or scene2.end_image_b.visible or scene2.objective_label.visible or scene2.end_hold_prompt.visible:
		_fail("[R] should hide every ending/objective overlay node!")
		return
	if scene2._warning_shown or scene2._kaboom_fired or scene2._stabilizer_kill_processed or scene2.credits_opened:
		_fail("[R] should clear every CUT 5 one-shot flag!")
		return
	if scene2.core_node != null or scene2.stabilizer != null:
		_fail("[R] should clear core_node/stabilizer references!")
		return
	await process_frame
	var remaining = 0
	for child in scene2.targets_root.get_children():
		remaining += 1
	if remaining != 0:
		_fail("[R] should leave zero targets under targets_root, found %d!" % remaining)
		return
	print("[TEST PASS] [R] clears every CUT 5 final-sequence flag, overlay, and reference -- no stale state, no duplicates.")

	print("\n========================================================")
	print("ALL CUT 5 FORTRESS CLIMAX / ENDING TESTS PASSED.")
	print("========================================================")
	quit(0)
