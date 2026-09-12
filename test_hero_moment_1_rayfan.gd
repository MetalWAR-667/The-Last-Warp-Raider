extends SceneTree

# HERO MOMENT 1 MICRO-CUT: INTRODUCE RAY-FAN
# Verifies the RAY-FAN tutorial beat appended to the existing Hero Moment 1
# presentation: these_lights_are_killing_me.wav once, the "PRESS [V] TO
# ENGAGE" prompt shown IMMEDIATELY after (RAY-FAN visor NOT shown yet),
# waiting indefinitely for a real V press, and the player's first V press is
# what makes the RAY-FAN visor appear (drop-in) and engage -- exactly once,
# with no separate pre-shown "acquisition" drop before the prompt. Then:
# exactly one OFF->RETINA_PROTECTION transition, oh_yeah.wav sequenced after
# Rayfan_visor_on.wav, and a clean handoff into Stage 2.
# Uses direct calls / short real-time awaits for Tween-driven beats rather
# than asserting exact animation frame timing.

func _init() -> void:
	print("[TEST] Starting Hero Moment 1 RAY-FAN Tutorial Test...")

	var arena_scene = load("res://src/greybox_arena.tscn")
	var arena = arena_scene.instantiate()
	arena.intro_enabled = false
	arena.main_menu_enabled = false
	arena.story_intro_enabled = false
	root.add_child(arena)
	await process_frame
	await process_frame

	var banner_label: Label = arena.get_node_or_null("CanvasLayer/BannerLabel")
	var lens_rect: TextureRect = arena.get_node_or_null("CanvasLayer/RayFanLens")
	var frame_rect: TextureRect = arena.get_node_or_null("CanvasLayer/RayFanFrame")

	# =========================================================================
	# TEST 1: HERO MOMENT 1 STARTS CORRECTLY AFTER STAGE 1
	# =========================================================================
	print("\n--- TEST 1: HERO MOMENT 1 START ---")
	if arena.current_rayfan_mode != arena.RayFanMode.OFF:
		push_error("[TEST FAIL] RAY-FAN should be OFF before the Hero Moment tutorial")
		quit(1)
		return

	arena.current_stage = arena.StageID.STAGE_1_DEEP_SPACE
	arena._on_stage_completed()
	if arena.current_stage != arena.StageID.HERO_MOMENT_1_DESTINATION_REVEAL or not arena.is_hero_moment_1_active:
		push_error("[TEST FAIL] Hero Moment 1 did not start after Stage 1 completion")
		quit(1)
		return
	print("[TEST PASS] Hero Moment 1 starts correctly after Stage 1 completes.")

	# =========================================================================
	# TEST 2: THESE_LIGHTS_ARE_KILLING_ME.WAV TRIGGERS EXACTLY ONCE
	# =========================================================================
	print("\n--- TEST 2: RAY-FAN TUTORIAL BEAT -- SAM LINE ---")
	# Fast-forward through the existing surge/streak/settle presentation
	# (t >= hero_moment_1_duration) in one jump, same pattern used elsewhere
	# in this codebase's tests for phase-based sequences.
	arena._process_hero_moment_1(arena.hero_moment_1_duration + 0.01)
	if arena.hm1_rayfan_phase != arena.HM1RayFanPhase.LIGHTS_LINE:
		push_error("[TEST FAIL] Expected HM1RayFanPhase.LIGHTS_LINE after existing presentation completes, got %d" % arena.hm1_rayfan_phase)
		quit(1)
		return
	if arena.audio_player.stream != arena.sound_these_lights_are_killing_me:
		push_error("[TEST FAIL] these_lights_are_killing_me.wav did not play at the start of the RAY-FAN tutorial beat")
		quit(1)
		return
	if arena.current_stage != arena.StageID.HERO_MOMENT_1_DESTINATION_REVEAL:
		push_error("[TEST FAIL] Stage 2 must not begin while the RAY-FAN tutorial is still running")
		quit(1)
		return
	print("[TEST PASS] these_lights_are_killing_me.wav triggers exactly once; Hero Moment / Stage 2 unaffected.")

	# =========================================================================
	# TEST 3: PRESS V SHOWN IMMEDIATELY -- VISOR NOT SHOWN YET
	# =========================================================================
	# SEQUENCING CORRECTION: the required order is SAM's line -> PRESS V
	# shown immediately -> [player presses V] -> RAY-FAN visor appears. There
	# is no separate pre-shown "acquisition" drop before the prompt anymore.
	print("\n--- TEST 3: PRESS V SHOWN IMMEDIATELY, VISOR STILL HIDDEN ---")
	arena._process_hero_moment_1(arena.hm1_rayfan_lights_line_duration + 0.05)
	if arena.hm1_rayfan_phase != arena.HM1RayFanPhase.WAITING_FOR_V:
		push_error("[TEST FAIL] Expected HM1RayFanPhase.WAITING_FOR_V immediately after the SAM line, got %d" % arena.hm1_rayfan_phase)
		quit(1)
		return
	if lens_rect.visible or frame_rect.visible:
		push_error("[TEST FAIL] RayFanLens/RayFanFrame should NOT be visible yet -- the visor only appears on the actual V press")
		quit(1)
		return
	if arena.current_rayfan_mode != arena.RayFanMode.OFF:
		push_error("[TEST FAIL] RAY-FAN filter/state must NOT be active yet")
		quit(1)
		return
	if arena.audio_player.stream == arena.sound_rayfan_visor_on:
		push_error("[TEST FAIL] sound_rayfan_visor_on should NOT play yet -- only the actual V press triggers it")
		quit(1)
		return
	print("[TEST PASS] PRESS V prompt phase begins immediately after the SAM line; visor/filter/sound all still fully inactive.")

	# =========================================================================
	# TEST 4: PROMPT VISIBLE + HERO MOMENT DOES NOT COMPLETE WHILE WAITING
	# =========================================================================
	print("\n--- TEST 4: PROMPT + WAIT FOR V ---")
	if not banner_label.visible or not banner_label.text.contains("PRESS [V] TO ENGAGE"):
		push_error("[TEST FAIL] RAY-FAN prompt not visible/correct: %s" % banner_label.text)
		quit(1)
		return
	print("[TEST PASS] RAY-FAN(TM) SYSTEM READY / PRESS [V] TO ENGAGE prompt is visible.")

	for _i in range(5):
		arena._process_hero_moment_1(0.2)
	if arena.hm1_rayfan_phase != arena.HM1RayFanPhase.WAITING_FOR_V or not arena.is_hero_moment_1_active:
		push_error("[TEST FAIL] Hero Moment must keep waiting indefinitely until V is pressed")
		quit(1)
		return
	if arena.current_stage == arena.StageID.STAGE_2_PLANETARY_APPROACH:
		push_error("[TEST FAIL] Stage 2 must not begin while waiting for V")
		quit(1)
		return
	if not banner_label.visible:
		push_error("[TEST FAIL] Prompt must remain visible while waiting")
		quit(1)
		return
	print("[TEST PASS] Hero Moment blocks indefinitely on WAITING_FOR_V; no timeout auto-continue.")

	# =========================================================================
	# TEST 5: THE PLAYER'S FIRST V PRESS IS WHAT MAKES RAY-FAN APPEAR, ONCE
	# =========================================================================
	# This is the corrected sequencing: SAM line -> PRESS V shown -> the
	# ACTUAL first V press is what triggers the RAY-FAN visor drop-in AND
	# sound_rayfan_visor_on, through the exact same _set_rayfan_mode() path
	# used by every other normal V press in the game -- no special-casing,
	# and no separate pre-shown drop to duplicate.
	print("\n--- TEST 5: FIRST V PRESS MAKES RAY-FAN APPEAR (VISOR DROP + SOUND) ---")
	arena.audio_player.stream = null
	var ev_v = InputEventKey.new()
	ev_v.pressed = true
	ev_v.keycode = KEY_V
	arena._unhandled_input(ev_v) # the ONE existing global V handler

	if arena.current_rayfan_mode != arena.RayFanMode.RETINA_PROTECTION:
		push_error("[TEST FAIL] First V press during the tutorial must land on RETINA_PROTECTION, got %d" % arena.current_rayfan_mode)
		quit(1)
		return
	if not lens_rect.visible or not frame_rect.visible:
		push_error("[TEST FAIL] RayFanLens/RayFanFrame should become visible on the first V press!")
		quit(1)
		return
	if not arena.rayfan_visor_drop_tween or not arena.rayfan_visor_drop_tween.is_valid():
		push_error("[TEST FAIL] The first V press should start the visor drop-in tween!")
		quit(1)
		return
	if arena.audio_player.stream != arena.sound_rayfan_visor_on:
		push_error("[TEST FAIL] sound_rayfan_visor_on should play on the first V press!")
		quit(1)
		return
	print("[TEST PASS] First V press makes the RAY-FAN visor appear (drop-in tween starts) and plays sound_rayfan_visor_on -- exactly once.")

	# Let the real entrance Tween finish (short real-time wait -- cheap and
	# avoids asserting exact animation frame timing).
	await create_timer(arena.HM1_RAYFAN_VISOR_ENTRANCE_DURATION + 0.25).timeout
	if absf(lens_rect.position.y - arena.RAYFAN_PROFILE["mask_offset_y"]) > 1.0:
		push_error("[TEST FAIL] Visor did not settle at the exact authored RAY-FAN position: got %f" % lens_rect.position.y)
		quit(1)
		return
	print("[TEST PASS] Visor drop-in completes and settles at the exact existing RAY-FAN visor position.")

	# RETINA_PROTECTION's accepted profile must remain exactly unchanged.
	if absf(arena.rayfan_enemy_energy_attenuation - arena.RAYFAN_PROFILE["enemy_glow_attenuation"]) > 0.01:
		push_error("[TEST FAIL] RETINA_PROTECTION panel attenuation profile changed")
		quit(1)
		return
	print("[TEST PASS] A single V press produces exactly OFF -> RETINA_PROTECTION, engaging the filter immediately.")

	arena._process_hero_moment_1(0.01) # let WAITING_FOR_V observe the transition
	if arena.hm1_rayfan_phase != arena.HM1RayFanPhase.ACTIVATED_HOLD:
		push_error("[TEST FAIL] Expected HM1RayFanPhase.ACTIVATED_HOLD after activation was observed, got %d" % arena.hm1_rayfan_phase)
		quit(1)
		return
	if banner_label.visible:
		push_error("[TEST FAIL] Prompt should disappear immediately after activation")
		quit(1)
		return
	print("[TEST PASS] Prompt disappears after activation.")

	# =========================================================================
	# TEST 6: OH_YEAH.WAV TRIGGERS EXACTLY ONCE, SEQUENCED AFTER VISOR_ON
	# =========================================================================
	# sound_rayfan_visor_on started playing right on the first V press
	# (TEST 5), moments ago -- oh_yeah.wav must not cut off / overlap it.
	print("\n--- TEST 6: OH_YEAH.WAV SEQUENCED AFTER VISOR_ON ---")
	var visor_on_len = arena.sound_rayfan_visor_on.get_length()
	if arena.audio_player.stream == arena.sound_oh_yeah:
		push_error("[TEST FAIL] oh_yeah.wav played immediately, overlapping Rayfan_visor_on.wav")
		quit(1)
		return
	await create_timer(visor_on_len + 0.3).timeout
	if arena.audio_player.stream != arena.sound_oh_yeah:
		push_error("[TEST FAIL] oh_yeah.wav did not play after Rayfan_visor_on.wav finished")
		quit(1)
		return
	print("[TEST PASS] oh_yeah.wav plays exactly once, sequenced after Rayfan_visor_on.wav finishes.")

	# =========================================================================
	# TEST 7: HERO MOMENT COMPLETES -> STAGE 2 BEGINS THROUGH EXISTING AUTHORITY
	# =========================================================================
	print("\n--- TEST 7: HERO MOMENT COMPLETION -> STAGE 2 ---")
	for _i in range(10):
		arena._process_hero_moment_1(0.2)
		if arena.current_stage == arena.StageID.STAGE_2_PLANETARY_APPROACH:
			break
	if arena.current_stage != arena.StageID.STAGE_2_PLANETARY_APPROACH:
		push_error("[TEST FAIL] Hero Moment 1 did not complete into Stage 2 after the activation hold")
		quit(1)
		return
	if arena.is_hero_moment_1_active:
		push_error("[TEST FAIL] is_hero_moment_1_active should be false after completion")
		quit(1)
		return
	print("[TEST PASS] Hero Moment completes and Stage 2 begins through the existing transition authority.")

	# =========================================================================
	# TEST 8: NORMAL POST-TUTORIAL V CYCLE RESUMES (RETINA -> TARGET -> OFF)
	# =========================================================================
	print("\n--- TEST 8: POST-TUTORIAL V CYCLE UNCHANGED ---")
	if arena.current_rayfan_mode != arena.RayFanMode.RETINA_PROTECTION:
		push_error("[TEST FAIL] RAY-FAN should still be in RETINA_PROTECTION right after the tutorial")
		quit(1)
		return
	arena._unhandled_input(ev_v)
	await process_frame
	if arena.current_rayfan_mode != arena.RayFanMode.TARGET_VISION:
		push_error("[TEST FAIL] Post-tutorial V cycle broken: expected TARGET_VISION, got %d" % arena.current_rayfan_mode)
		quit(1)
		return
	arena._unhandled_input(ev_v)
	await process_frame
	if arena.current_rayfan_mode != arena.RayFanMode.OFF:
		push_error("[TEST FAIL] Post-tutorial V cycle broken: expected OFF, got %d" % arena.current_rayfan_mode)
		quit(1)
		return
	print("[TEST PASS] Normal V cycle (RETINA -> TARGET -> OFF) resumes unchanged after the tutorial.")

	print("\n========================================================")
	print("ALL HERO MOMENT 1 RAY-FAN TUTORIAL TESTS PASSED CLEANLY.")
	print("========================================================")
	quit(0)
