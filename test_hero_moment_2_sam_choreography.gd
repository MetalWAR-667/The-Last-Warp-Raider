extends SceneTree

# HERO MOMENT 2 POLISH CUT: SAM TRANSITION CHOREOGRAPHY
# Verifies SAM's temporary lower-right pull/hold/recover presentation offset
# (PlayerShip.visual_root only -- never canonical_position/root transform),
# added to fix SAM being painted over early by the existing (unmodified) warp
# aperture overlay. Confirms the existing HM2 warp/RAY-FAN/timing authority
# is completely untouched by this cut.

func _init() -> void:
	print("[TEST] Starting Hero Moment 2 SAM Choreography Test...")

	var arena_scene = load("res://src/greybox_arena.tscn")
	var arena = arena_scene.instantiate()
	arena.intro_enabled = false
	arena.main_menu_enabled = false
	arena.story_intro_enabled = false
	root.add_child(arena)
	await process_frame
	await process_frame

	var vr: Node3D = arena.player.visual_root
	if not vr:
		push_error("[TEST FAIL] PlayerShip.visual_root missing")
		quit(1)
		return

	# =========================================================================
	# TEST 1: HERO MOMENT 2 DURATION UNCHANGED (8.0s)
	# =========================================================================
	print("\n--- TEST 1: HM2 DURATION UNCHANGED ---")
	if absf(arena.hero_moment_2_duration - 8.0) > 0.001:
		push_error("[TEST FAIL] hero_moment_2_duration changed: %f" % arena.hero_moment_2_duration)
		quit(1)
		return
	print("[TEST PASS] Hero Moment 2 remains exactly 8.0 seconds.")

	arena._start_stage(arena.StageID.STAGE_2_PLANETARY_APPROACH)
	await process_frame
	arena.current_wave_idx = 3
	arena._on_wave_completed()
	await process_frame

	if arena.current_stage != arena.StageID.HERO_MOMENT_2_WARP_ENTRY:
		push_error("[TEST FAIL] Expected HERO_MOMENT_2_WARP_ENTRY, got %d" % arena.current_stage)
		quit(1)
		return

	# =========================================================================
	# TEST 2: SAM IS NOT ABRUPTLY HIDDEN; CANONICAL ROOT TRANSFORM UNTOUCHED
	# =========================================================================
	print("\n--- TEST 2: SAM STAYS VISIBLE, ROOT TRANSFORM UNTOUCHED ---")
	if not arena.player.visible:
		push_error("[TEST FAIL] Player ship was hidden -- must remain visible throughout HM2")
		quit(1)
		return
	var root_pos_before = arena.player.position
	print("[TEST PASS] SAM (PlayerShip) remains visible at Hero Moment 2 start.")

	# =========================================================================
	# TEST 3: SAM BEGINS MOVING TOWARD LOWER-RIGHT EARLY (BEFORE 0.8s)
	# =========================================================================
	print("\n--- TEST 3: EARLY PULL TOWARD LOWER-RIGHT ---")
	arena.hero_moment_timer = arena.hero_moment_2_duration - 0.3
	arena._process_stage_and_wave_flow(0.016)

	if vr.position.x <= 0.0 or vr.position.y >= 0.0:
		push_error("[TEST FAIL] SAM should already be offset lower-right (+x, -y) shortly after HM2 starts, got %s" % vr.position)
		quit(1)
		return
	if vr.position.length() >= arena.HM2_SAM_OFFSET.length():
		push_error("[TEST FAIL] SAM should not yet be fully displaced this early (t=0.3s < pull duration)")
		quit(1)
		return
	if arena.player.position != root_pos_before:
		push_error("[TEST FAIL] Ship ROOT position (movement/hitbox/aim authority) must not be touched by HM2 choreography")
		quit(1)
		return
	print("[TEST PASS] SAM's visual offset begins pulling lower-right early, without touching the ship root transform.")

	# =========================================================================
	# TEST 4: SAM REACHES/HOLDS THE DISPLACED TRANSITION POSE
	# =========================================================================
	print("\n--- TEST 4: HOLD POSE ---")
	arena.hero_moment_timer = arena.hero_moment_2_duration - 3.5
	arena._process_stage_and_wave_flow(0.016)

	var hold_offset = vr.position
	if absf(hold_offset.x - arena.HM2_SAM_OFFSET.x) > 0.2 or absf(hold_offset.y - arena.HM2_SAM_OFFSET.y) > 0.2:
		push_error("[TEST FAIL] SAM should be holding near its full displaced offset at t=3.5s, got %s (target %s)" % [hold_offset, arena.HM2_SAM_OFFSET])
		quit(1)
		return
	if vr.rotation.z >= 0.0:
		push_error("[TEST FAIL] SAM should show a roll/tilt while displaced, got rotation.z=%f" % vr.rotation.z)
		quit(1)
		return
	if vr.scale.x >= 1.0:
		push_error("[TEST FAIL] SAM should show the slight scale-down while displaced, got scale=%s" % vr.scale)
		quit(1)
		return
	print("[TEST PASS] SAM holds the displaced lower-right pose with roll and slight scale-down.")

	# =========================================================================
	# TEST 5: SAM REMAINS INSIDE A REASONABLE VISIBLE REGION (NOT OFF-SCREEN)
	# =========================================================================
	print("\n--- TEST 5: DISPLACEMENT STAYS ON-SCREEN ---")
	if hold_offset.length() > 6.0:
		push_error("[TEST FAIL] SAM's displacement is too large / effectively off-screen: %s" % hold_offset)
		quit(1)
		return
	print("[TEST PASS] SAM's lower-right displacement stays within a reasonable on-screen range.")

	# =========================================================================
	# TEST 6 + 7: RECOVERY BEGINS BEFORE HM2 COMPLETES AND REACHES CANONICAL
	# =========================================================================
	print("\n--- TEST 6/7: RECOVERY BEGINS EARLY, REACHES CANONICAL BY HANDOFF ---")
	arena.hero_moment_timer = arena.hero_moment_2_duration - 7.5
	arena._process_stage_and_wave_flow(0.016)
	var mid_recovery = vr.position
	if mid_recovery.length() >= hold_offset.length():
		push_error("[TEST FAIL] Recovery should already be reducing the offset by t=7.5s, got %s (was holding at %s)" % [mid_recovery, hold_offset])
		quit(1)
		return
	print("[TEST PASS] Recovery begins before Hero Moment 2 completes (t=7.5s already less displaced than the hold pose).")

	arena.hero_moment_timer = 0.0
	arena._process_stage_and_wave_flow(0.016)
	await process_frame
	arena.stage3_visuals._process(1.9) # pre-existing PRE-W1 re-trigger from _start_wave(0), unrelated to this cut

	if arena.current_stage != arena.StageID.STAGE_3_HYPERSPACE:
		push_error("[TEST FAIL] Expected STAGE_3_HYPERSPACE after HM2 completes, got %d" % arena.current_stage)
		quit(1)
		return
	if not vr.position.is_equal_approx(Vector3.ZERO):
		push_error("[TEST FAIL] SAM should be at canonical presentation (zero offset) by the Stage 3 handoff, got %s" % vr.position)
		quit(1)
		return
	print("[TEST PASS] SAM is back at canonical presentation exactly at the Stage 3 handoff -- no pop.")

	# =========================================================================
	# TEST 8: TEMPORARY ROTATION/SCALE/OFFSET STATE FULLY CLEARED
	# =========================================================================
	print("\n--- TEST 8: TEMPORARY STATE FULLY CLEARED ---")
	if not vr.rotation.is_equal_approx(Vector3.ZERO):
		push_error("[TEST FAIL] visual_root rotation not cleared: %s" % vr.rotation)
		quit(1)
		return
	if not vr.scale.is_equal_approx(Vector3.ONE):
		push_error("[TEST FAIL] visual_root scale not cleared: %s" % vr.scale)
		quit(1)
		return
	print("[TEST PASS] Temporary rotation/scale/offset fully cleared after Hero Moment 2.")

	# =========================================================================
	# TEST 9: STAGE 3 W1 STARTS NORMALLY
	# =========================================================================
	print("\n--- TEST 9: STAGE 3 W1 STARTS NORMALLY ---")
	if arena.current_wave_idx != 0 or arena.max_waves_in_stage != 4:
		push_error("[TEST FAIL] Stage 3 Wave 1 did not start normally")
		quit(1)
		return
	print("[TEST PASS] Stage 3 Wave 1 starts through the existing authority.")

	# =========================================================================
	# TEST 10 + 11: EXISTING HM2 WARP/APERTURE AND RAY-FAN BEHAVIOR UNCHANGED
	# =========================================================================
	print("\n--- TEST 10/11: EXISTING WARP + RAY-FAN AUTHORITY UNTOUCHED ---")
	if arena.stage3_visuals.layer != -10:
		push_error("[TEST FAIL] Stage 3 layer restoration regressed")
		quit(1)
		return
	if bool(arena.stage3_visuals.vortex_material.get_shader_parameter("transition_aperture_enabled")):
		push_error("[TEST FAIL] transition_aperture_enabled leak regressed")
		quit(1)
		return
	if absf(arena.stage3_visuals.current_speed - 0.55) > 0.001 or absf(arena.stage3_visuals.current_swirl - 2.20) > 0.001:
		push_error("[TEST FAIL] Stage 3 W1 profile regressed: speed=%f swirl=%f" % [arena.stage3_visuals.current_speed, arena.stage3_visuals.current_swirl])
		quit(1)
		return
	if arena.is_rayfan_locked_for_hero_moment_2:
		push_error("[TEST FAIL] RAY-FAN lock should be released after HM2 (unchanged behavior)")
		quit(1)
		return
	print("[TEST PASS] Existing HM2 warp aperture, W1 handoff, and RAY-FAN lock/release behavior are unchanged.")

	print("\n========================================================")
	print("ALL HERO MOMENT 2 SAM CHOREOGRAPHY TESTS PASSED CLEANLY.")
	print("========================================================")
	quit(0)
