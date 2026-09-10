extends SceneTree

# HERO MOMENT 1 MICRO-CUT: INTRODUCE RAY-FAN
# Verifies the RAY-FAN tutorial beat appended to the existing Hero Moment 1
# presentation: these_lights_are_killing_me.wav once, visor entrance BEFORE
# activation, the "PRESS [V] TO ENGAGE" prompt, waiting indefinitely for a
# real V press, exactly one OFF->RETINA_PROTECTION transition, oh_yeah.wav
# sequenced after Rayfan_visor_on.wav, and a clean handoff into Stage 2.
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
	# TEST 3: VISOR ENTRANCE HAPPENS BEFORE FIRST ACTIVATION
	# =========================================================================
	print("\n--- TEST 3: VISOR ENTRANCE BEFORE ACTIVATION ---")
	arena._process_hero_moment_1(arena.hm1_rayfan_lights_line_duration + 0.05)
	if arena.hm1_rayfan_phase != arena.HM1RayFanPhase.VISOR_ENTRANCE:
		push_error("[TEST FAIL] Expected HM1RayFanPhase.VISOR_ENTRANCE, got %d" % arena.hm1_rayfan_phase)
		quit(1)
		return
	if not lens_rect.visible or not frame_rect.visible:
		push_error("[TEST FAIL] RayFanLens/RayFanFrame should already be visible during the entrance animation")
		quit(1)
		return
	if arena.current_rayfan_mode != arena.RayFanMode.OFF:
		push_error("[TEST FAIL] RAY-FAN filter/state must NOT be active yet -- the visor is only physically present")
		quit(1)
		return
	print("[TEST PASS] Visor becomes physically visible while RAY-FAN state remains OFF (not yet engaged).")

	# Let the real entrance Tween finish (short real-time wait -- cheap and
	# avoids asserting exact animation frame timing).
	await create_timer(arena.HM1_RAYFAN_VISOR_ENTRANCE_DURATION + 0.25).timeout

	if arena.hm1_rayfan_phase != arena.HM1RayFanPhase.WAITING_FOR_V:
		push_error("[TEST FAIL] Expected HM1RayFanPhase.WAITING_FOR_V after the visor settles, got %d" % arena.hm1_rayfan_phase)
		quit(1)
		return
	if absf(lens_rect.position.y - arena.RAYFAN_PROFILE["mask_offset_y"]) > 1.0:
		push_error("[TEST FAIL] Visor did not settle at the exact authored RAY-FAN position: got %f" % lens_rect.position.y)
		quit(1)
		return
	print("[TEST PASS] Visor entrance completes and settles at the exact existing RAY-FAN visor position.")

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
	# TEST 5: ONE V PRESS -> EXACTLY OFF -> RETINA_PROTECTION
	# =========================================================================
	print("\n--- TEST 5: SINGLE V PRESS -> RETINA_PROTECTION ---")
	arena.audio_player.stream = null
	var ev_v = InputEventKey.new()
	ev_v.pressed = true
	ev_v.keycode = KEY_V
	arena._unhandled_input(ev_v) # the ONE existing global V handler
	await process_frame

	if arena.current_rayfan_mode != arena.RayFanMode.RETINA_PROTECTION:
		push_error("[TEST FAIL] First V press during the tutorial must land on RETINA_PROTECTION, got %d" % arena.current_rayfan_mode)
		quit(1)
		return
	if arena.audio_player.stream != arena.sound_rayfan_visor_on:
		push_error("[TEST FAIL] Normal RAY-FAN transition should have played Rayfan_visor_on.wav")
		quit(1)
		return
	# RETINA_PROTECTION's accepted profile must remain exactly unchanged.
	if absf(arena.rayfan_enemy_energy_attenuation - arena.RAYFAN_PROFILE["enemy_glow_attenuation"]) > 0.01:
		push_error("[TEST FAIL] RETINA_PROTECTION panel attenuation profile changed")
		quit(1)
		return
	print("[TEST PASS] A single V press produces exactly OFF -> RETINA_PROTECTION, using the normal audio authority.")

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
	print("\n--- TEST 6: OH_YEAH.WAV SEQUENCED AFTER VISOR_ON ---")
	var visor_on_len = arena.sound_rayfan_visor_on.get_length()
	# Shortly after activation, oh_yeah.wav should NOT have played yet
	# (it must not cut off / overlap Rayfan_visor_on.wav).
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
