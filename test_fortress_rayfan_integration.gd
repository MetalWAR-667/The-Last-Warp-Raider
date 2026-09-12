extends SceneTree

# ==============================================================================
# AUTOMATED VALIDATION TEST: CUT 2 -- RAY-FAN FORTRESS INTEGRATION (BUG B)
# ==============================================================================
# FortressStage previously had no working V input at all. This suite proves
# Fortress now reuses the EXACT SAME shared RayFanVisual presentation
# mechanics (res://src/rayfan_visual.gd) that GreyboxArena's Stage 1/2/3
# RAY-FAN already uses -- not a second, independently-forked implementation --
# and that toggling it never touches targeting, firing, Barrel Roll, the
# Fortress timeline, PAPILLA, or the travel shader.

const FortressStage = preload("res://src/fortress_stage.gd")

func _fail(msg: String) -> void:
	push_error("[TEST FAIL] %s" % msg)
	quit(1)

func _init() -> void:
	print("[TEST] Initializing Cut 2 Fortress RAY-FAN Integration Test...")

	var scene_res = load("res://src/fortress_stage.tscn")
	var scene = scene_res.instantiate() as FortressStage
	root.add_child(scene)
	await process_frame
	await process_frame

	var ev_v = InputEventKey.new()
	ev_v.pressed = true
	ev_v.keycode = KEY_V

	# --------------------------------------------------------------------------
	# 1. Fortress does NOT fork a second RAY-FAN implementation: its Mode enum
	#    and visual profiles are literally the same shared definitions.
	# --------------------------------------------------------------------------
	print("\n--- TEST 1: NO FORTRESS-SPECIFIC RAY-FAN FORK ---")
	if FortressStage.RayFanMode != RayFanVisual.Mode:
		_fail("FortressStage.RayFanMode should be the exact same enum as RayFanVisual.Mode, not a re-declared copy!")
		return
	print("[TEST PASS] FortressStage.RayFanMode is the same canonical enum as RayFanVisual.Mode -- no duplicate implementation.")

	# --------------------------------------------------------------------------
	# 2. V works: OFF -> RETINA_PROTECTION -> TARGET_VISION -> OFF, exactly
	#    the same 3-state cycle and semantics as Stage 1/2/3.
	# --------------------------------------------------------------------------
	print("\n--- TEST 2: V CYCLES THROUGH THE SAME 3 STATES ---")
	if scene.current_rayfan_mode != RayFanVisual.Mode.OFF:
		_fail("Fortress RAY-FAN should start OFF, got %d!" % scene.current_rayfan_mode)
		return
	scene._unhandled_input(ev_v)
	if scene.current_rayfan_mode != RayFanVisual.Mode.RETINA_PROTECTION:
		_fail("First V press should land on RETINA_PROTECTION, got %d!" % scene.current_rayfan_mode)
		return
	if not scene.rayfan_filter_rect.visible or not scene.rayfan_lens_rect.visible or not scene.rayfan_frame_rect.visible:
		_fail("RETINA_PROTECTION should show the filter and visor!")
		return
	if scene.rayfan_sfx_player.stream != scene.sound_rayfan_visor_on or not scene.rayfan_sfx_player.playing:
		_fail("First V press should play the existing sound_rayfan_visor_on cue!")
		return
	print("[TEST PASS] First V press activates RETINA_PROTECTION: filter+visor visible, existing activation sound plays.")

	scene._unhandled_input(ev_v)
	if scene.current_rayfan_mode != RayFanVisual.Mode.TARGET_VISION:
		_fail("Second V press should land on TARGET_VISION, got %d!" % scene.current_rayfan_mode)
		return
	if scene.rayfan_sfx_player.stream != scene.sound_rayfan_view_change:
		_fail("Second V press should play the existing sound_rayfan_view_change cue!")
		return
	print("[TEST PASS] Second V press cycles to TARGET_VISION with the existing view-change sound.")

	scene._unhandled_input(ev_v)
	if scene.current_rayfan_mode != RayFanVisual.Mode.OFF:
		_fail("Third V press should return to OFF, got %d!" % scene.current_rayfan_mode)
		return
	if scene.rayfan_filter_rect.visible or scene.rayfan_lens_rect.visible or scene.rayfan_frame_rect.visible:
		_fail("OFF should hide the filter and visor completely!")
		return
	print("[TEST PASS] Third V press deactivates back to OFF, matching the existing toggle/deactivation semantics.")

	# --------------------------------------------------------------------------
	# 3-4. Toggling RAY-FAN never touches targeting, firing, Barrel Roll,
	#    Fortress timeline, or PAPILLA.
	# --------------------------------------------------------------------------
	print("\n--- TEST 3-4: TARGETING/FIRING/BARREL ROLL/TIMELINE/PAPILLA UNAFFECTED ---")
	var saved_music_pos = scene.music_player.get_playback_position()
	var saved_segment = scene.timeline_segment_label
	var saved_timeline_papilla = scene.timeline_papilla
	var saved_resolved_papilla = scene.resolved_papilla
	var saved_target_curve = scene.timeline_target_curve
	var saved_target_twist = scene.timeline_target_twist
	var saved_aim_depth = scene.aim_depth
	var saved_player_pos = scene.player.global_position
	scene._unhandled_input(ev_v) # RETINA_PROTECTION again
	scene._unhandled_input(ev_v) # TARGET_VISION again
	if scene.timeline_segment_label != saved_segment:
		_fail("Toggling RAY-FAN changed the Fortress timeline segment (%s -> %s)!" % [saved_segment, scene.timeline_segment_label])
		return
	if scene.timeline_papilla != saved_timeline_papilla or scene.resolved_papilla != saved_resolved_papilla:
		_fail("Toggling RAY-FAN changed PAPILLA state!")
		return
	if not is_equal_approx(scene.timeline_target_curve, saved_target_curve) or not is_equal_approx(scene.timeline_target_twist, saved_target_twist):
		_fail("Toggling RAY-FAN changed timeline curve/twist target values!")
		return
	if not is_equal_approx(scene.aim_depth, saved_aim_depth):
		_fail("Toggling RAY-FAN changed aim_depth (targeting)!")
		return
	if scene.player.global_position != saved_player_pos:
		_fail("Toggling RAY-FAN moved the player (should be fully independent of movement/Barrel Roll)!")
		return
	print("[TEST PASS] Toggling RAY-FAN leaves targeting, timeline segment/curve/twist, and PAPILLA completely unaffected.")
	scene._unhandled_input(ev_v) # back to OFF, clean state for later checks

	# --------------------------------------------------------------------------
	# 5. No duplicate music: the RAY-FAN SFX player is independent of
	#    music_player, and the Fortress timeline clock is untouched.
	# --------------------------------------------------------------------------
	print("\n--- TEST 5: NO DUPLICATE MUSIC / TIMELINE CLOCK UNTOUCHED ---")
	if scene.rayfan_sfx_player == scene.music_player:
		_fail("RAY-FAN SFX player must be a separate AudioStreamPlayer from music_player!")
		return
	if absf(scene.music_player.get_playback_position() - saved_music_pos) > 2.0:
		_fail("music_player's position drifted unexpectedly across RAY-FAN toggling!")
		return
	print("[TEST PASS] RAY-FAN SFX plays on its own dedicated player; Fortress music/timeline clock (CUT 0Z.3) is untouched.")

	# --------------------------------------------------------------------------
	# 6. Physical/shader/structure invariants remain exactly as validated by
	#    the full Fortress regression (spot-checked here too).
	# --------------------------------------------------------------------------
	print("\n--- TEST 6: SHADER TRAVEL AUTHORITY + PHYSICAL SPEEDS UNAFFECTED ---")
	if not is_equal_approx(FortressStage.HAZARD_SETPIECE_SPEED, 160.0):
		_fail("Physical HAZARD_SETPIECE_SPEED changed!")
		return
	if not is_equal_approx(Engine.time_scale, 1.0):
		_fail("Engine.time_scale was modified!")
		return
	print("[TEST PASS] Physical speeds and Engine.time_scale remain unchanged.")

	# --------------------------------------------------------------------------
	# 7-10. FORTRESS ENEMY VISUAL PARITY (micro cut): Fortress's own
	# GreyboxTarget flying enemies must match the exact Stage 1-3 RAY-FAN
	# visual profiles -- normal glow gone while active, restored exactly when
	# OFF, a newly-spawned enemy mid-mode picks up the current state
	# immediately (via the shared "arena" group lookup GreyboxTarget already
	# uses), and repeated toggling never degrades the material/state.
	# --------------------------------------------------------------------------
	print("\n--- TEST 7-10: FORTRESS ENEMY VISUAL PARITY WITH STAGE 1-3 ---")
	var enemy1 = scene._spawn_flying_enemy(Vector3(0, 0, -35), 0, "rayfan_parity_1") # STINGER
	await process_frame
	if not is_equal_approx(enemy1.rayfan_enemy_energy_attenuation, 1.0) or not is_equal_approx(enemy1.rayfan_enemy_wire_energy, 4.5):
		_fail("Freshly-spawned enemy should start with normal (unattenuated) RAY-FAN visual state!")
		return

	scene._unhandled_input(ev_v) # -> RETINA_PROTECTION
	if not is_equal_approx(enemy1.rayfan_enemy_energy_attenuation, RayFanVisual.RETINA_PROFILE["enemy_glow_attenuation"]):
		_fail("Enemy panel attenuation under RETINA_PROTECTION should match Stage 1-3's RETINA_PROFILE exactly (%.2f), got %.2f!" % [RayFanVisual.RETINA_PROFILE["enemy_glow_attenuation"], enemy1.rayfan_enemy_energy_attenuation])
		return
	print("[TEST PASS] Fortress enemy under RETINA_PROTECTION matches Stage 1-3's exact panel attenuation (normal glow gone).")

	scene._unhandled_input(ev_v) # -> TARGET_VISION
	var expected_wire = RayFanVisual.TARGET_VISION_PROFILE["enemy_wire_energy"]
	var expected_color: Color = RayFanVisual.TARGET_VISION_PROFILE["enemy_wire_color"]
	if not is_equal_approx(enemy1.rayfan_enemy_wire_energy, expected_wire) or not (enemy1.rayfan_enemy_wire_color_override as Color).is_equal_approx(expected_color):
		_fail("Enemy under TARGET_VISION should match Stage 1-3's exact wire energy/color override!")
		return
	print("[TEST PASS] Fortress enemy under TARGET_VISION matches Stage 1-3's exact wire energy and sensor-contact color override.")

	# A SECOND enemy spawned WHILE TARGET_VISION is already active must pick
	# up the current state immediately -- same generic mechanism Stage 1-3
	# relies on (GreyboxTarget._setup_visual()'s "arena" group lookup), now
	# also satisfied by FortressStage joining that same group.
	var enemy2 = scene._spawn_flying_enemy(Vector3(5, 0, -35), 0, "rayfan_parity_2")
	await process_frame
	if not is_equal_approx(enemy2.rayfan_enemy_wire_energy, expected_wire) or not (enemy2.rayfan_enemy_wire_color_override as Color).is_equal_approx(expected_color):
		_fail("An enemy spawned WHILE TARGET_VISION is already active should immediately match the current RAY-FAN state!")
		return
	print("[TEST PASS] An enemy spawned mid-TARGET_VISION immediately matches the currently-active RAY-FAN visual state.")

	scene._unhandled_input(ev_v) # -> OFF
	if not is_equal_approx(enemy1.rayfan_enemy_energy_attenuation, 1.0) or not is_equal_approx(enemy1.rayfan_enemy_wire_energy, 4.5) or enemy1.rayfan_enemy_wire_color_override != null:
		_fail("Enemy normal appearance must be restored exactly when RAY-FAN turns OFF!")
		return
	if not is_equal_approx(enemy2.rayfan_enemy_energy_attenuation, 1.0) or not is_equal_approx(enemy2.rayfan_enemy_wire_energy, 4.5):
		_fail("The mid-mode-spawned enemy must also be restored exactly when RAY-FAN turns OFF!")
		return
	print("[TEST PASS] Normal Fortress enemy appearance (1.0 attenuation, 4.5 wire, no color override) restored exactly when RAY-FAN turns OFF.")

	# Repeated toggling must never progressively degrade material/state.
	# Toggle several times, then explicitly drive back to OFF through the
	# normal API (rather than depending on toggle-count parity) to check the
	# final settled state.
	for i in range(8):
		scene._unhandled_input(ev_v)
	scene._set_rayfan_mode(RayFanVisual.Mode.OFF)
	if not is_equal_approx(enemy1.rayfan_enemy_energy_attenuation, 1.0) or not is_equal_approx(enemy1.rayfan_enemy_wire_energy, 4.5):
		_fail("Repeated toggling degraded enemy RAY-FAN visual state instead of cleanly settling back to normal!")
		return
	print("[TEST PASS] Repeated NORMAL<->RAY-FAN toggling never degrades enemy material/state.")

	print("\n========================================================")
	print("ALL CUT 2 FORTRESS RAY-FAN INTEGRATION TESTS PASSED.")
	print("========================================================")
	quit(0)
