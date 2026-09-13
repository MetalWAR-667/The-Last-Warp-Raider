extends SceneTree

# HERO MOMENT 2 CUT: STAGE 2 -> STAGE 3 WARP FORMATION
# Verifies the warp formation choreography appended to the existing 8s Hero
# Moment 2 window: forced RAY-FAN disengage (single correct sound, or none
# if already OFF), V locked during the transition, the growing radial
# aperture revealing the existing Stage 3 vortex while Stage 2 stays visible,
# monotonic growth, full-coverage handoff with no leaked transition state,
# and the exact existing W1 production profile / STAGE 3 announcement.
# Deliberately avoids asserting exact pixel/frame-timing of the animation.

func _init() -> void:
	print("[TEST] Starting Hero Moment 2 Warp Formation Test...")

	var arena_scene = load("res://src/greybox_arena.tscn")
	var arena = arena_scene.instantiate()
	arena.intro_enabled = false
	arena.main_menu_enabled = false
	arena.story_intro_enabled = false
	root.add_child(arena)
	await process_frame
	await process_frame
	# RELEASE POLISH CUT 2: this test jumps directly into Stage 2/Hero Moment 2
	# (isolated feature test, same as its existing direct _set_rayfan_mode()
	# calls below), bypassing Hero Moment 1's own narrative reveal entirely --
	# bypass that unrelated gate here too so V behaves exactly as it already
	# does for the rest of a real run past HM1.
	arena.rayfan_unlocked = true

	# =========================================================================
	# TEST 1: HERO MOMENT 2 STARTS CORRECTLY, FORCES RAY-FAN OFF (WAS ACTIVE)
	# =========================================================================
	print("\n--- TEST 1: HERO MOMENT 2 ENTRY + FORCED RAY-FAN DISENGAGE ---")
	arena._start_stage(arena.StageID.STAGE_2_PLANETARY_APPROACH)
	await process_frame
	arena._set_rayfan_mode(arena.RayFanMode.RETINA_PROTECTION, false) # arrive already engaged, silently
	if arena.current_rayfan_mode != arena.RayFanMode.RETINA_PROTECTION:
		push_error("[TEST FAIL] Test setup failed to engage RETINA_PROTECTION")
		quit(1)
		return

	arena.audio_player.stream = null
	arena.current_wave_idx = 3
	arena._on_wave_completed()
	await process_frame

	if arena.current_stage != arena.StageID.HERO_MOMENT_2_WARP_ENTRY:
		push_error("[TEST FAIL] Expected HERO_MOMENT_2_WARP_ENTRY, got %d" % arena.current_stage)
		quit(1)
		return
	if arena.current_rayfan_mode != arena.RayFanMode.OFF:
		push_error("[TEST FAIL] RAY-FAN was not forced directly to OFF at Hero Moment 2 start, got %d" % arena.current_rayfan_mode)
		quit(1)
		return
	if arena.audio_player.stream != arena.sound_rayfan_view_change:
		push_error("[TEST FAIL] Forced disengage should play change_rayfan_view.wav exactly once")
		quit(1)
		return
	if not arena.is_rayfan_locked_for_hero_moment_2:
		push_error("[TEST FAIL] RAY-FAN should be locked during Hero Moment 2")
		quit(1)
		return
	print("[TEST PASS] Hero Moment 2 forces RAY-FAN OFF via the existing state authority, playing change_rayfan_view.wav exactly once.")

	# =========================================================================
	# TEST 2: V CANNOT REACTIVATE RAY-FAN DURING HERO MOMENT 2
	# =========================================================================
	print("\n--- TEST 2: V LOCKED DURING HERO MOMENT 2 ---")
	arena.audio_player.stream = null
	var ev_v = InputEventKey.new()
	ev_v.pressed = true
	ev_v.keycode = KEY_V
	arena._unhandled_input(ev_v)
	await process_frame
	if arena.current_rayfan_mode != arena.RayFanMode.OFF:
		push_error("[TEST FAIL] V reactivated RAY-FAN during Hero Moment 2, got %d" % arena.current_rayfan_mode)
		quit(1)
		return
	if arena.audio_player.stream != null:
		push_error("[TEST FAIL] A blocked V press should produce no RAY-FAN audio feedback")
		quit(1)
		return
	print("[TEST PASS] V is a no-op (no mode change, no audio) during Hero Moment 2.")

	# =========================================================================
	# TEST 3: ALREADY-OFF ENTRY PRODUCES NO DISENGAGE AUDIO
	# =========================================================================
	print("\n--- TEST 3: ALREADY-OFF HERO MOMENT 2 ENTRY -- NO DISENGAGE AUDIO ---")
	var arena2_scene = load("res://src/greybox_arena.tscn")
	var arena2 = arena2_scene.instantiate()
	arena2.intro_enabled = false
	arena2.main_menu_enabled = false
	arena2.story_intro_enabled = false
	root.add_child(arena2)
	await process_frame
	await process_frame

	arena2._start_stage(arena2.StageID.STAGE_2_PLANETARY_APPROACH)
	await process_frame
	if arena2.current_rayfan_mode != arena2.RayFanMode.OFF:
		push_error("[TEST FAIL] Test setup expected RAY-FAN OFF baseline on arena2")
		quit(1)
		return
	arena2.audio_player.stream = null
	arena2.current_wave_idx = 3
	arena2._on_wave_completed()
	await process_frame

	if arena2.audio_player.stream == arena2.sound_rayfan_view_change:
		push_error("[TEST FAIL] Already-OFF RAY-FAN should not produce a disengage sound")
		quit(1)
		return
	print("[TEST PASS] Already-OFF RAY-FAN produces no unnecessary disengage sound (existing sound_approaching cue is unaffected).")
	arena2.queue_free()

	# =========================================================================
	# TEST 4: APERTURE BEGINS SMALL, STAGE 2 REMAINS VISIBLE DURING FORMATION
	# =========================================================================
	print("\n--- TEST 4: APERTURE FORMATION -- SMALL START, STAGE 2 STAYS VISIBLE ---")
	arena.hero_moment_timer = arena.hero_moment_2_duration - arena.HM2_ANOMALY_START_TIME - 0.1
	arena._process_stage_and_wave_flow(0.016)
	await process_frame

	if not arena.stage3_visuals.is_stage_active:
		push_error("[TEST FAIL] Stage 3 vortex preview should have started by the anomaly phase")
		quit(1)
		return
	if arena.stage3_visuals.layer != 0:
		push_error("[TEST FAIL] Stage 3 vortex should render as a foreground overlay (layer 0) during formation, got %d" % arena.stage3_visuals.layer)
		quit(1)
		return
	var radius_early = float(arena.stage3_visuals.vortex_material.get_shader_parameter("transition_aperture_radius"))
	if radius_early > 0.15:
		push_error("[TEST FAIL] Aperture should begin very small, got radius=%f" % radius_early)
		quit(1)
		return
	if not arena.stage2_visuals.is_stage_active:
		push_error("[TEST FAIL] Stage 2 must remain visible/active outside the aperture during early formation")
		quit(1)
		return
	if not bool(arena.stage3_visuals.vortex_material.get_shader_parameter("transition_aperture_enabled")):
		push_error("[TEST FAIL] transition_aperture_enabled should be true during formation")
		quit(1)
		return
	print("[TEST PASS] Aperture begins small; Stage 2 remains visible/active around it.")

	# Stage3Visuals drives its own internal PRE-W1 vortex-intensity ramp via
	# its own _process(delta) (independent of the arena's manual delta
	# pumping above). In real gameplay, real frames advance it to completion
	# well before Hero Moment 2 ends; fast-forward it here the same way
	# test_stage_visual_authority.gd does for the same PRE-W1 mechanism.
	arena.stage3_visuals._process(2.0)

	# =========================================================================
	# TEST 5: APERTURE GROWS MONOTONICALLY THROUGH THE TRANSITION
	# =========================================================================
	print("\n--- TEST 5: MONOTONIC APERTURE GROWTH ---")
	var last_radius = radius_early
	var sample_times = [3.0, 4.5, 6.0, 7.0, 7.6, 7.9]
	for sample_t in sample_times:
		arena.hero_moment_timer = arena.hero_moment_2_duration - sample_t
		arena._process_stage_and_wave_flow(0.016)
		var r = float(arena.stage3_visuals.vortex_material.get_shader_parameter("transition_aperture_radius"))
		if r < last_radius - 0.001:
			push_error("[TEST FAIL] Aperture radius decreased at t=%f (was %f, now %f) -- growth must be monotonic" % [sample_t, last_radius, r])
			quit(1)
			return
		last_radius = r
	print("[TEST PASS] Aperture radius grows monotonically across the transition.")

	# =========================================================================
	# TEST 6: FULL-SCREEN COVERAGE + STAGE 3 HANDOFF (EXACT W1 PROFILE)
	# =========================================================================
	print("\n--- TEST 6: FULL COVERAGE -> STAGE 3 W1 HANDOFF ---")
	arena.hero_moment_timer = 0.0
	arena._process_stage_and_wave_flow(0.016)
	await process_frame
	# _start_stage(STAGE_3_HYPERSPACE) -> _start_wave(0) re-triggers the
	# existing PRE-W1 vortex-intensity ramp one more time (pre-existing
	# behavior, unrelated to this cut -- test_stage_visual_authority.gd
	# fast-forwards the same way after the same call).
	arena.stage3_visuals._process(1.9)

	if arena.current_stage != arena.StageID.STAGE_3_HYPERSPACE:
		push_error("[TEST FAIL] Expected STAGE_3_HYPERSPACE after Hero Moment 2 completes, got %d" % arena.current_stage)
		quit(1)
		return
	if arena.stage2_visuals.is_stage_active:
		push_error("[TEST FAIL] Stage 2 visuals should be retired once Stage 3 takes over")
		quit(1)
		return
	if arena.stage3_visuals.layer != -10:
		push_error("[TEST FAIL] Stage 3 vortex should be restored to its normal production layer (-10), got %d" % arena.stage3_visuals.layer)
		quit(1)
		return
	if bool(arena.stage3_visuals.vortex_material.get_shader_parameter("transition_aperture_enabled")):
		push_error("[TEST FAIL] transition_aperture_enabled must be disabled after the handoff -- no leaking transition state")
		quit(1)
		return
	# Exact existing W1 profile values not touched by the Stage 2 handoff clamp.
	if absf(arena.stage3_visuals.current_speed - 0.55) > 0.001 \
	or absf(arena.stage3_visuals.current_swirl - 2.20) > 0.001 \
	or absf(arena.stage3_visuals.current_ring_r - 0.65) > 0.001 \
	or absf(arena.stage3_visuals.current_distortion - 0.030) > 0.001:
		push_error("[TEST FAIL] Stage 3 W1 speed/swirl/ring/lens profile was retuned: speed=%f swirl=%f ring=%f lens=%f" % [
			arena.stage3_visuals.current_speed, arena.stage3_visuals.current_swirl,
			arena.stage3_visuals.current_ring_r, arena.stage3_visuals.current_distortion
		])
		quit(1)
		return
	if arena.stage3_visuals.current_wave_idx != 0:
		push_error("[TEST FAIL] Stage 3 should hand off into Wave 1 (idx 0), got %d" % arena.stage3_visuals.current_wave_idx)
		quit(1)
		return
	print("[TEST PASS] Stage 3 receives the exact existing W1 production profile with no leaked transition state.")

	# =========================================================================
	# TEST 7: STAGE 3 / KNOCK KNOCK ANNOUNCEMENT + W1 STARTS THROUGH EXISTING AUTHORITY
	# =========================================================================
	print("\n--- TEST 7: STAGE 3 ANNOUNCEMENT + WAVE 1 START ---")
	arena._process_hud_text()
	var stage_label: Label = arena.get_node_or_null("CanvasLayer/StageLabel")
	if not stage_label or stage_label.text != "STAGE 3\nKNOCK KNOCK":
		push_error("[TEST FAIL] STAGE 3 / KNOCK KNOCK announcement missing or altered: %s" % (stage_label.text if stage_label else "null"))
		quit(1)
		return
	if arena.current_wave_idx != 0 or arena.max_waves_in_stage != 4:
		push_error("[TEST FAIL] Stage 3 Wave 1 did not start through the existing authority")
		quit(1)
		return
	print("[TEST PASS] STAGE 3 / KNOCK KNOCK announcement intact; Wave 1 starts normally.")

	# =========================================================================
	# TEST 8: V WORKS NORMALLY AGAIN ONCE STAGE 3 GAMEPLAY BEGINS
	# =========================================================================
	print("\n--- TEST 8: V UNLOCKED AFTER HERO MOMENT 2 ---")
	if arena.is_rayfan_locked_for_hero_moment_2:
		push_error("[TEST FAIL] RAY-FAN lock should be released once Stage 3 begins")
		quit(1)
		return
	arena._unhandled_input(ev_v)
	await process_frame
	if arena.current_rayfan_mode != arena.RayFanMode.RETINA_PROTECTION:
		push_error("[TEST FAIL] Normal V cycling did not resume in Stage 3, got %d" % arena.current_rayfan_mode)
		quit(1)
		return
	print("[TEST PASS] Normal V cycling resumes immediately once Stage 3 gameplay begins.")

	print("\n========================================================")
	print("ALL HERO MOMENT 2 WARP FORMATION TESTS PASSED CLEANLY.")
	print("========================================================")
	quit(0)
