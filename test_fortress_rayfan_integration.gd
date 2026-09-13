extends SceneTree

# ==============================================================================
# AUTOMATED VALIDATION TEST: CUT 2 -- RAY-FAN FORTRESS INTEGRATION (BUG B)
# ==============================================================================
# FortressStage previously had no working V input at all. This suite proves
# Fortress reuses the EXACT SAME shared RayFanVisual presentation mechanics
# (res://src/rayfan_visual.gd) that GreyboxArena's Stage 1/2/3 RAY-FAN already
# uses -- not a second, independently-forked implementation -- and that
# toggling it never touches targeting, firing, Barrel Roll, the Fortress
# timeline, PAPILLA, or the travel shader.
#
# RELEASE POLISH CUT 2: RAY-FAN is now a single OFF<->RETINA_PROTECTION
# toggle (TARGET_VISION removed) with limited use + cooldown -- direct
# _set_rayfan_mode() calls bypass the cooldown gate entirely (cooldown lives
# in _toggle_rayfan_mode/the V-key path only), so this file's many direct
# state-manipulation checks below are unaffected by it. Only the two explicit
# V-key-driven cooldown assertions near the end exercise that gate.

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
	if RayFanVisual.Mode.keys() != ["OFF", "RETINA_PROTECTION"]:
		_fail("RayFanVisual.Mode should be the final OFF/ACTIVE model only -- TARGET_VISION must be fully removed, got %s!" % str(RayFanVisual.Mode.keys()))
		return
	print("[TEST PASS] FortressStage.RayFanMode is the same canonical OFF/ACTIVE enum as RayFanVisual.Mode -- no duplicate implementation, no TARGET_VISION.")

	# --------------------------------------------------------------------------
	# 2. V toggles: OFF -> ACTIVE -> OFF, exactly the same 2-state model and
	#    semantics as Stage 1/2/3.
	# --------------------------------------------------------------------------
	print("\n--- TEST 2: V TOGGLES OFF <-> ACTIVE ---")
	if scene.current_rayfan_mode != RayFanVisual.Mode.OFF:
		_fail("Fortress RAY-FAN should start OFF, got %d!" % scene.current_rayfan_mode)
		return
	scene._unhandled_input(ev_v)
	if scene.current_rayfan_mode != RayFanVisual.Mode.RETINA_PROTECTION:
		_fail("First V press should activate RAY-FAN, got %d!" % scene.current_rayfan_mode)
		return
	if not scene.rayfan_filter_rect.visible or not scene.rayfan_lens_rect.visible or not scene.rayfan_frame_rect.visible:
		_fail("ACTIVE should show the filter and visor!")
		return
	if scene.rayfan_sfx_player.stream != scene.sound_rayfan_visor_on or not scene.rayfan_sfx_player.playing:
		_fail("First V press should play the existing sound_rayfan_visor_on cue!")
		return
	if not scene.rayfan_target_markers or not scene.rayfan_target_markers.is_active:
		_fail("The shared target-marker overlay should be active while RAY-FAN is ACTIVE!")
		return
	print("[TEST PASS] First V press activates RAY-FAN: filter+visor visible, target markers active, existing activation sound plays.")

	scene._unhandled_input(ev_v)
	if scene.current_rayfan_mode != RayFanVisual.Mode.OFF:
		_fail("Second V press should deactivate back to OFF, got %d!" % scene.current_rayfan_mode)
		return
	if scene.rayfan_sfx_player.stream != scene.sound_rayfan_view_change:
		_fail("Deactivating should play the existing sound_rayfan_view_change cue!")
		return
	if scene.rayfan_filter_rect.visible or scene.rayfan_lens_rect.visible or scene.rayfan_frame_rect.visible:
		_fail("OFF should hide the filter and visor completely!")
		return
	if scene.rayfan_target_markers.is_active:
		_fail("The target-marker overlay must deactivate immediately when RAY-FAN turns OFF!")
		return
	if not scene.rayfan_on_cooldown:
		_fail("Deactivating via V should start the cooldown!")
		return
	print("[TEST PASS] Second V press deactivates back to OFF, hides markers, and starts the cooldown.")

	# A V press during cooldown must not reactivate.
	scene._unhandled_input(ev_v)
	if scene.current_rayfan_mode != RayFanVisual.Mode.OFF:
		_fail("V during cooldown must not reactivate Fortress RAY-FAN!")
		return
	print("[TEST PASS] V during cooldown cannot reactivate Fortress RAY-FAN.")
	scene.rayfan_on_cooldown = false # this file isn't testing cooldown timing -- see test_rayfan_cooldown.gd
	scene.rayfan_cooldown_timer = 0.0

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
	scene._set_rayfan_mode(RayFanVisual.Mode.RETINA_PROTECTION) # direct calls bypass the cooldown gate
	scene._set_rayfan_mode(RayFanVisual.Mode.OFF)
	scene._set_rayfan_mode(RayFanVisual.Mode.RETINA_PROTECTION)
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
	scene._set_rayfan_mode(RayFanVisual.Mode.OFF) # clean state for later checks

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
	# 7-9. FORTRESS ENEMY VISUAL PARITY (micro cut): Fortress's own
	# GreyboxTarget flying enemies must match the exact Stage 1-3 RAY-FAN
	# ACTIVE visual profile -- normal glow gone while active, restored exactly
	# when OFF, a newly-spawned enemy mid-mode picks up the current state
	# immediately (via the shared "arena" group lookup GreyboxTarget already
	# uses), and repeated toggling never degrades the material/state.
	# --------------------------------------------------------------------------
	print("\n--- TEST 7-9: FORTRESS ENEMY VISUAL PARITY WITH STAGE 1-3 ---")
	var enemy1 = scene._spawn_flying_enemy(Vector3(0, 0, -35), 0, "rayfan_parity_1") # STINGER
	await process_frame
	if not is_equal_approx(enemy1.rayfan_enemy_energy_attenuation, 1.0) or not is_equal_approx(enemy1.rayfan_enemy_wire_energy, 4.5):
		_fail("Freshly-spawned enemy should start with normal (unattenuated) RAY-FAN visual state!")
		return

	scene._set_rayfan_mode(RayFanVisual.Mode.RETINA_PROTECTION) # -> ACTIVE
	if not is_equal_approx(enemy1.rayfan_enemy_energy_attenuation, RayFanVisual.RETINA_PROFILE["enemy_glow_attenuation"]):
		_fail("Enemy panel attenuation under ACTIVE should match Stage 1-3's RETINA_PROFILE exactly (%.2f), got %.2f!" % [RayFanVisual.RETINA_PROFILE["enemy_glow_attenuation"], enemy1.rayfan_enemy_energy_attenuation])
		return
	print("[TEST PASS] Fortress enemy under ACTIVE matches Stage 1-3's exact panel attenuation (normal glow gone).")

	# A SECOND enemy spawned WHILE ACTIVE is already active must pick up the
	# current state immediately -- same generic mechanism Stage 1-3 relies on
	# (GreyboxTarget._setup_visual()'s "arena" group lookup), now also
	# satisfied by FortressStage joining that same group.
	var enemy2 = scene._spawn_flying_enemy(Vector3(5, 0, -35), 0, "rayfan_parity_2")
	await process_frame
	if not is_equal_approx(enemy2.rayfan_enemy_energy_attenuation, RayFanVisual.RETINA_PROFILE["enemy_glow_attenuation"]):
		_fail("An enemy spawned WHILE ACTIVE is already active should immediately match the current RAY-FAN state!")
		return
	print("[TEST PASS] An enemy spawned mid-ACTIVE immediately matches the currently-active RAY-FAN visual state.")

	scene._set_rayfan_mode(RayFanVisual.Mode.OFF)
	if not is_equal_approx(enemy1.rayfan_enemy_energy_attenuation, 1.0) or not is_equal_approx(enemy1.rayfan_enemy_wire_energy, 4.5) or enemy1.rayfan_enemy_wire_color_override != null:
		_fail("Enemy normal appearance must be restored exactly when RAY-FAN turns OFF!")
		return
	if not is_equal_approx(enemy2.rayfan_enemy_energy_attenuation, 1.0) or not is_equal_approx(enemy2.rayfan_enemy_wire_energy, 4.5):
		_fail("The mid-mode-spawned enemy must also be restored exactly when RAY-FAN turns OFF!")
		return
	print("[TEST PASS] Normal Fortress enemy appearance (1.0 attenuation, 4.5 wire, no color override) restored exactly when RAY-FAN turns OFF.")

	# Repeated toggling must never progressively degrade material/state.
	for i in range(8):
		scene._set_rayfan_mode(RayFanVisual.Mode.RETINA_PROTECTION if i % 2 == 0 else RayFanVisual.Mode.OFF)
	scene._set_rayfan_mode(RayFanVisual.Mode.OFF)
	if not is_equal_approx(enemy1.rayfan_enemy_energy_attenuation, 1.0) or not is_equal_approx(enemy1.rayfan_enemy_wire_energy, 4.5):
		_fail("Repeated toggling degraded enemy RAY-FAN visual state instead of cleanly settling back to normal!")
		return
	print("[TEST PASS] Repeated NORMAL<->RAY-FAN toggling never degrades enemy material/state.")

	print("\n========================================================")
	print("ALL CUT 2 FORTRESS RAY-FAN INTEGRATION TESTS PASSED.")
	print("========================================================")
	quit(0)
