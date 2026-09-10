extends SceneTree

func _init() -> void:
	print("[TEST] Starting RAY-FAN 3-State Vision Cycle Validation...")

	var arena_scene = load("res://src/greybox_arena.tscn")
	if not arena_scene:
		push_error("[TEST FAIL] Could not load greybox_arena.tscn")
		quit(1)
		return

	var arena = arena_scene.instantiate()
	arena.intro_enabled = false
	arena.main_menu_enabled = false
	arena.story_intro_enabled = false
	root.add_child(arena)

	await process_frame
	await process_frame

	print("[TEST PASS] greybox_arena instantiated.")

	# 1. Verify Node References and Initial OFF State
	var filter_rect = arena.get_node_or_null("CanvasLayer/RayFanRetinaFilter") as ColorRect
	var lens_rect = arena.get_node_or_null("CanvasLayer/RayFanLens") as TextureRect
	var frame_rect = arena.get_node_or_null("CanvasLayer/RayFanFrame") as TextureRect
	var hud_label = arena.get_node_or_null("CanvasLayer/RayFanHUDLabel") as Label

	if not filter_rect:
		push_error("[TEST FAIL] CanvasLayer/RayFanRetinaFilter missing")
		quit(1)
		return
	if not lens_rect:
		push_error("[TEST FAIL] CanvasLayer/RayFanLens missing")
		quit(1)
		return
	if not frame_rect:
		push_error("[TEST FAIL] CanvasLayer/RayFanFrame missing")
		quit(1)
		return
	if not hud_label:
		push_error("[TEST FAIL] CanvasLayer/RayFanHUDLabel missing")
		quit(1)
		return

	if lens_rect.get_index() >= frame_rect.get_index():
		push_error("[TEST FAIL] Draw order invalid: RayFanLens must be before RayFanFrame so Frame renders on top")
		quit(1)
		return
	print("[TEST PASS] Ray-Fan CanvasLayer nodes (Filter, Lens, Frame, HUD) and draw order verified.")

	if arena.current_rayfan_mode != arena.RayFanMode.OFF:
		push_error("[TEST FAIL] Arena initial RayFanMode expected OFF, got %d" % arena.current_rayfan_mode)
		quit(1)
		return
	if filter_rect.visible or lens_rect.visible or lens_rect.modulate.a > 0.001 or frame_rect.visible or frame_rect.modulate.a > 0.001 or hud_label.visible:
		push_error("[TEST FAIL] RAY-FAN elements should be fully hidden/reset when OFF")
		quit(1)
		return
	print("[TEST PASS] Clean initial OFF baseline verified.")

	# RAY-FAN MICRO-CUT: enum is now a 3-state cycle, not a binary toggle.
	if arena.RayFanMode.keys() != ["OFF", "RETINA_PROTECTION", "TARGET_VISION"]:
		push_error("[TEST FAIL] RayFanMode enum should be ['OFF', 'RETINA_PROTECTION', 'TARGET_VISION'], got %s" % str(arena.RayFanMode.keys()))
		quit(1)
		return
	print("[TEST PASS] RayFanMode is the 3-state OFF / RETINA_PROTECTION / TARGET_VISION cycle.")

	# =========================================================================
	# 2. V KEY CYCLE: OFF -> RETINA_PROTECTION -> TARGET_VISION -> OFF
	# =========================================================================
	var ev_v = InputEventKey.new()
	ev_v.pressed = true
	ev_v.keycode = KEY_V

	# --- OFF -> RETINA_PROTECTION ---
	arena._unhandled_input(ev_v)
	await process_frame

	if arena.current_rayfan_mode != arena.RayFanMode.RETINA_PROTECTION:
		push_error("[TEST FAIL] Expected RETINA_PROTECTION after 1st V press, got %d" % arena.current_rayfan_mode)
		quit(1)
		return
	if not filter_rect.visible or not lens_rect.visible or not frame_rect.visible or not hud_label.visible:
		push_error("[TEST FAIL] Filter, lens, frame, and HUD should be visible in RETINA_PROTECTION")
		quit(1)
		return
	if arena.audio_player.stream != arena.sound_rayfan_visor_on:
		push_error("[TEST FAIL] OFF -> RETINA_PROTECTION should play Rayfan_visor_on.wav")
		quit(1)
		return

	var f_mat = filter_rect.material as ShaderMaterial
	var exp1 = float(f_mat.get_shader_parameter("exposure"))
	var hl1 = float(f_mat.get_shader_parameter("highlight_compression"))
	var tint1 = float(f_mat.get_shader_parameter("tint_strength"))
	var glow1 = float(f_mat.get_shader_parameter("glow_attenuation"))
	var target_enabled1 = bool(f_mat.get_shader_parameter("target_vision_enabled"))

	print("[TEST] RETINA Filter -> Exp: %.2f, Hl: %.2f, Tint: %.2f, Glow: %.2f" % [exp1, hl1, tint1, glow1])
	if absf(exp1 - 0.96) > 0.01 or absf(hl1 - 0.00) > 0.01 or absf(tint1 - 0.00) > 0.01 or absf(glow1 - 1.00) > 0.01:
		push_error("[TEST FAIL] RETINA_PROTECTION filter profile mismatch (values must stay exactly unchanged)")
		quit(1)
		return
	if target_enabled1:
		push_error("[TEST FAIL] target_vision_enabled should be false in RETINA_PROTECTION")
		quit(1)
		return

	# RAY-FAN DROP REUSE CUT: the visor now drops in from above and settles
	# over HM1_RAYFAN_VISOR_ENTRANCE_DURATION instead of popping to its final
	# position instantly -- scale/opacity/visibility are still set immediately
	# (checked above), only the Y position animates. Wait for it to settle
	# before asserting the canonical final transform.
	await arena.get_tree().create_timer(arena.HM1_RAYFAN_VISOR_ENTRANCE_DURATION + 0.1).timeout

	if absf(lens_rect.scale.x - 1.34) > 0.01 or absf(lens_rect.position.y - 10.0) > 0.1 or absf(lens_rect.modulate.a - 0.40) > 0.01:
		push_error("[TEST FAIL] RETINA lens transform/opacity mismatch: scale=%s, pos=%s, a=%s" % [lens_rect.scale, lens_rect.position, lens_rect.modulate.a])
		quit(1)
		return
	if absf(frame_rect.scale.x - 1.34) > 0.01 or absf(frame_rect.position.y - 10.0) > 0.1 or absf(frame_rect.modulate.a - 1.00) > 0.01:
		push_error("[TEST FAIL] RETINA frame transform/opacity mismatch: scale=%s, pos=%s, a=%s" % [frame_rect.scale, frame_rect.position, frame_rect.modulate.a])
		quit(1)
		return
	print("[TEST PASS] RETINA_PROTECTION exact frozen profile + visor_on.wav verified.")

	# --- RETINA_PROTECTION -> TARGET_VISION ---
	arena.audio_player.stream = null
	arena._unhandled_input(ev_v)
	await process_frame

	if arena.current_rayfan_mode != arena.RayFanMode.TARGET_VISION:
		push_error("[TEST FAIL] Expected TARGET_VISION after 2nd V press, got %d" % arena.current_rayfan_mode)
		quit(1)
		return
	if arena.audio_player.stream != arena.sound_rayfan_view_change:
		push_error("[TEST FAIL] RETINA_PROTECTION -> TARGET_VISION should play change_rayfan_view.wav")
		quit(1)
		return
	if not filter_rect.visible or not lens_rect.visible or not frame_rect.visible:
		push_error("[TEST FAIL] Filter, lens, and frame should remain visible in TARGET_VISION")
		quit(1)
		return

	var target_enabled2 = bool(f_mat.get_shader_parameter("target_vision_enabled"))
	if not target_enabled2:
		push_error("[TEST FAIL] target_vision_enabled should be true in TARGET_VISION")
		quit(1)
		return
	if absf(arena.rayfan_enemy_energy_attenuation - 0.15) > 0.01:
		push_error("[TEST FAIL] TARGET_VISION enemy panel attenuation expected 0.15, got %f" % arena.rayfan_enemy_energy_attenuation)
		quit(1)
		return
	if absf(arena.rayfan_enemy_wire_energy - 4.00) > 0.01:
		push_error("[TEST FAIL] TARGET_VISION enemy wire energy expected 4.00, got %f" % arena.rayfan_enemy_wire_energy)
		quit(1)
		return
	var expected_contact_color: Color = Color(0.80, 0.95, 1.00)
	if not arena.rayfan_enemy_wire_color_override is Color or not (arena.rayfan_enemy_wire_color_override as Color).is_equal_approx(expected_contact_color):
		push_error("[TEST FAIL] TARGET_VISION contact color expected %s, got %s" % [expected_contact_color, arena.rayfan_enemy_wire_color_override])
		quit(1)
		return
	# Section 8: Frame stays 1.00, Lens keeps the same 0.40 as RETINA_PROTECTION.
	if absf(frame_rect.modulate.a - 1.00) > 0.01:
		push_error("[TEST FAIL] TARGET_VISION frame opacity expected 1.00, got %f" % frame_rect.modulate.a)
		quit(1)
		return
	if absf(lens_rect.modulate.a - 0.40) > 0.01:
		push_error("[TEST FAIL] TARGET_VISION lens opacity expected the same 0.40 as RETINA_PROTECTION, got %f" % lens_rect.modulate.a)
		quit(1)
		return
	print("[TEST PASS] TARGET_VISION enables target filter mode + its own enemy profile (0.15 / 4.00 / white-blue contact color) + change_rayfan_view.wav.")

	# TARGET_VISION lifecycle: a newly spawned enemy must immediately inherit
	# the current TARGET_VISION profile (Section 12), INCLUDING the white/
	# blue-white contact color -- not its own archetype hue.
	var target_scene = load("res://src/greybox_target.tscn")
	var tv_target = target_scene.instantiate() as GreyboxTarget
	arena.targets_root.add_child(tv_target)
	tv_target.set_archetype_and_pattern(tv_target.Archetype.STINGER, "stinger_strafe")
	await process_frame
	var tv_vis = tv_target.current_visual
	if absf(tv_vis.emission_energy_multiplier - 3.5 * 0.15) > 0.01:
		push_error("[TEST FAIL] Enemy spawned during TARGET_VISION did not inherit 0.15 panel attenuation")
		quit(1)
		return
	if not tv_vis.wire_mat.albedo_color.is_equal_approx(expected_contact_color * 4.00):
		push_error("[TEST FAIL] Enemy spawned during TARGET_VISION did not inherit the white contact color at 4.00 energy: got %s" % tv_vis.wire_mat.albedo_color)
		quit(1)
		return
	if tv_vis.wire_mat.albedo_color.is_equal_approx(tv_vis.wire_emission_color * 4.00):
		push_error("[TEST FAIL] TARGET_VISION wire color is indistinguishable from the archetype's own hue -- override did not apply")
		quit(1)
		return
	print("[TEST PASS] Enemies spawned while TARGET_VISION is active immediately inherit its visual profile (including contact color).")

	# Section 5: apply consistently across all five enemy archetypes.
	var tv_arch_enums = [
		GreyboxTarget.Archetype.STINGER,
		GreyboxTarget.Archetype.RAIDER,
		GreyboxTarget.Archetype.RAMMER,
		GreyboxTarget.Archetype.WEAVER,
		GreyboxTarget.Archetype.INTERCEPTOR
	]
	var tv_arch_patterns = ["stinger_strafe", "raider_arc", "rammer_hunt", "weaver_orbit", "interceptor_cross"]
	var tv_archetype_targets: Array = []
	for idx in range(5):
		var t = target_scene.instantiate() as GreyboxTarget
		arena.targets_root.add_child(t)
		t.set_archetype_and_pattern(tv_arch_enums[idx], tv_arch_patterns[idx])
		await process_frame
		var v = t.current_visual
		if not v.wire_mat.albedo_color.is_equal_approx(expected_contact_color * 4.00):
			push_error("[TEST FAIL] Archetype %d did not receive the TARGET_VISION white contact color: got %s" % [idx, v.wire_mat.albedo_color])
			quit(1)
			return
		tv_archetype_targets.append(t)
	print("[TEST PASS] All five enemy archetypes receive the TARGET_VISION white/blue-white contact color.")

	# --- TARGET_VISION -> OFF ---
	arena.audio_player.stream = null
	arena._unhandled_input(ev_v)
	await process_frame

	if arena.current_rayfan_mode != arena.RayFanMode.OFF:
		push_error("[TEST FAIL] Expected OFF after 3rd V press, got %d" % arena.current_rayfan_mode)
		quit(1)
		return
	if arena.audio_player.stream != arena.sound_rayfan_view_change:
		push_error("[TEST FAIL] TARGET_VISION -> OFF should play change_rayfan_view.wav")
		quit(1)
		return
	if filter_rect.visible or lens_rect.visible or frame_rect.visible or hud_label.visible:
		push_error("[TEST FAIL] Elements should be hidden when returning to OFF")
		quit(1)
		return
	if arena.rayfan_enemy_wire_color_override != null:
		push_error("[TEST FAIL] OFF should clear the wire color override, got %s" % arena.rayfan_enemy_wire_color_override)
		quit(1)
		return
	if absf(tv_vis.emission_energy_multiplier - 3.5) > 0.01:
		push_error("[TEST FAIL] OFF did not restore 100%% panels on the TARGET_VISION-spawned enemy")
		quit(1)
		return
	if not tv_vis.wire_mat.albedo_color.is_equal_approx(tv_vis.wire_emission_color * 4.5):
		push_error("[TEST FAIL] OFF did not restore the original archetype wire color: got %s, expected %s" % [tv_vis.wire_mat.albedo_color, tv_vis.wire_emission_color * 4.5])
		quit(1)
		return
	for t in tv_archetype_targets:
		var v = t.current_visual
		if not v.wire_mat.albedo_color.is_equal_approx(v.wire_emission_color * 4.5):
			push_error("[TEST FAIL] OFF did not restore archetype %s original wire color: got %s" % [t.archetype, v.wire_mat.albedo_color])
			quit(1)
			return
		t.queue_free()
	print("[TEST PASS] V completes the full OFF -> RETINA_PROTECTION -> TARGET_VISION -> OFF cycle cleanly, fully restoring original archetype colors.")

	# =========================================================================
	# 2B. REPEATED CYCLING DOES NOT ACCUMULATE MATERIAL STATE
	# =========================================================================
	for _cycle in range(3):
		arena._unhandled_input(ev_v)
		arena._unhandled_input(ev_v)
		arena._unhandled_input(ev_v)
	await process_frame
	if arena.current_rayfan_mode != arena.RayFanMode.OFF:
		push_error("[TEST FAIL] Repeated 3x cycling should land back exactly on OFF")
		quit(1)
		return
	if filter_rect.visible or lens_rect.visible or frame_rect.visible or hud_label.visible:
		push_error("[TEST FAIL] Repeated cycling left stale visible RAY-FAN state")
		quit(1)
		return
	print("[TEST PASS] Repeated OFF/RETINA/TARGET cycling does not accumulate stale material state.")

	tv_target.queue_free()

	# =========================================================================
	# 4. Enemy Emission Panels (25%) and Decoupled Wire Energy in RETINA_PROTECTION vs OFF (100% / 4.5)
	# =========================================================================
	var target = target_scene.instantiate() as GreyboxTarget
	arena.targets_root.add_child(target)
	target.set_archetype_and_pattern(target.Archetype.STINGER, "stinger_strafe")
	await process_frame

	var vis = target.current_visual
	if not vis:
		push_error("[TEST FAIL] Target visual not instantiated")
		quit(1)
		return

	if absf(vis.emission_energy_multiplier - 3.5) > 0.01:
		push_error("[TEST FAIL] Target emission in OFF expected 3.5, got %s" % str(vis.emission_energy_multiplier))
		quit(1)
		return
	var expected_wire_off = vis.wire_emission_color * 4.5
	if not vis.wire_mat.albedo_color.is_equal_approx(expected_wire_off):
		push_error("[TEST FAIL] Target wire color in OFF expected %s, got %s" % [expected_wire_off, vis.wire_mat.albedo_color])
		quit(1)
		return
	print("[TEST PASS] OFF mode maintains 100% full neon glow (emission=3.5, wire=4.5).")

	# OFF -> RETINA_PROTECTION (single V-equivalent step from OFF)
	arena._set_rayfan_mode(arena.RayFanMode.RETINA_PROTECTION)
	await process_frame

	if absf(vis.emission_energy_multiplier - 0.875) > 0.01:
		push_error("[TEST FAIL] Target emission in RETINA_PROTECTION expected 0.875 (25%%), got %s" % str(vis.emission_energy_multiplier))
		quit(1)
		return
	var expected_wire_on = vis.wire_emission_color * 1.00
	if not vis.wire_mat.albedo_color.is_equal_approx(expected_wire_on):
		push_error("[TEST FAIL] Target wire color in RETINA_PROTECTION expected %s, got %s" % [expected_wire_on, vis.wire_mat.albedo_color])
		quit(1)
		return
	print("[TEST PASS] Existing enemy immediately changes to fixed 25% panels and initial 1.00 wire energy in RETINA_PROTECTION.")

	# 5. Test Wire Energy Tuning via NUMPAD - and NUMPAD * (RETINA_PROTECTION only)
	var ev_sub = InputEventKey.new()
	ev_sub.pressed = true
	ev_sub.keycode = KEY_KP_SUBTRACT

	var ev_mul = InputEventKey.new()
	ev_mul.pressed = true
	ev_mul.keycode = KEY_KP_MULTIPLY

	arena._unhandled_input(ev_mul)
	arena._unhandled_input(ev_mul)
	await process_frame
	if absf(arena.rayfan_enemy_wire_energy - 1.50) > 0.01 or absf(vis.wire_energy_multiplier - 1.50) > 0.01:
		push_error("[TEST FAIL] NUMPAD * did not increase wire energy to 1.50: arena=%.2f, vis=%.2f" % [arena.rayfan_enemy_wire_energy, vis.wire_energy_multiplier])
		quit(1)
		return

	arena._unhandled_input(ev_sub)
	await process_frame
	if absf(arena.rayfan_enemy_wire_energy - 1.25) > 0.01 or absf(vis.wire_energy_multiplier - 1.25) > 0.01:
		push_error("[TEST FAIL] NUMPAD - did not decrease wire energy: arena=%.2f, vis=%.2f" % [arena.rayfan_enemy_wire_energy, vis.wire_energy_multiplier])
		quit(1)
		return
	if absf(vis.emission_energy_multiplier - 0.875) > 0.01:
		push_error("[TEST FAIL] Panel attenuation changed during wire tuning! got %f" % vis.emission_energy_multiplier)
		quit(1)
		return
	print("[TEST PASS] NUMPAD - / * correctly tunes wire energy while keeping panels fixed at 25%.")

	for _i in range(15):
		arena._unhandled_input(ev_mul)
	if absf(arena.rayfan_enemy_wire_energy - 4.5) > 0.01 or absf(vis.wire_energy_multiplier - 4.5) > 0.01:
		push_error("[TEST FAIL] Max clamp 4.5 violated: got %f" % arena.rayfan_enemy_wire_energy)
		quit(1)
		return

	for _i in range(25):
		arena._unhandled_input(ev_sub)
	if absf(arena.rayfan_enemy_wire_energy - 1.0) > 0.01 or absf(vis.wire_energy_multiplier - 1.0) > 0.01:
		push_error("[TEST FAIL] Min clamp 1.0 violated: got %f" % arena.rayfan_enemy_wire_energy)
		quit(1)
		return
	print("[TEST PASS] Wire energy clamping strictly within [1.0, 4.5] verified.")

	for _i in range(4): # 1.0 -> 2.0 (4 steps of 0.25)
		arena._unhandled_input(ev_mul)
	if absf(arena.rayfan_enemy_wire_energy - 2.00) > 0.01:
		push_error("[TEST FAIL] Failed to tune wire to 2.00: got %f" % arena.rayfan_enemy_wire_energy)
		quit(1)
		return

	# 5B. Test Lens Opacity Tuning via NUMPAD 4 and NUMPAD 5 (0.40 -> 1.00, step 0.05, initial 0.40)
	var ev_lens_down = InputEventKey.new()
	ev_lens_down.pressed = true
	ev_lens_down.keycode = KEY_KP_4

	var ev_lens_up = InputEventKey.new()
	ev_lens_up.pressed = true
	ev_lens_up.keycode = KEY_KP_5

	if absf(arena.rayfan_tuned_lens_opacity - 0.40) > 0.01 or absf(lens_rect.modulate.a - 0.40) > 0.01:
		push_error("[TEST FAIL] Initial lens opacity expected 0.40, got %f" % arena.rayfan_tuned_lens_opacity)
		quit(1)
		return
	if absf(frame_rect.modulate.a - 1.00) > 0.01:
		push_error("[TEST FAIL] Frame opacity expected fixed 1.00, got %f" % frame_rect.modulate.a)
		quit(1)
		return

	arena._unhandled_input(ev_lens_up)
	arena._unhandled_input(ev_lens_up)
	await process_frame
	if absf(arena.rayfan_tuned_lens_opacity - 0.50) > 0.01 or absf(lens_rect.modulate.a - 0.50) > 0.01:
		push_error("[TEST FAIL] NUMPAD 5 did not increase lens opacity to 0.50: arena=%f, rect=%f" % [arena.rayfan_tuned_lens_opacity, lens_rect.modulate.a])
		quit(1)
		return
	if absf(frame_rect.modulate.a - 1.00) > 0.01:
		push_error("[TEST FAIL] Frame opacity altered during lens tuning: got %f" % frame_rect.modulate.a)
		quit(1)
		return

	arena._unhandled_input(ev_lens_down)
	await process_frame
	if absf(arena.rayfan_tuned_lens_opacity - 0.45) > 0.01 or absf(lens_rect.modulate.a - 0.45) > 0.01:
		push_error("[TEST FAIL] NUMPAD 4 did not decrease lens opacity: arena=%f, rect=%f" % [arena.rayfan_tuned_lens_opacity, lens_rect.modulate.a])
		quit(1)
		return

	for _i in range(15):
		arena._unhandled_input(ev_lens_up)
	if absf(arena.rayfan_tuned_lens_opacity - 1.00) > 0.01 or absf(lens_rect.modulate.a - 1.00) > 0.01:
		push_error("[TEST FAIL] Lens max clamp 1.00 violated: got %f" % arena.rayfan_tuned_lens_opacity)
		quit(1)
		return

	for _i in range(25):
		arena._unhandled_input(ev_lens_down)
	if absf(arena.rayfan_tuned_lens_opacity - 0.40) > 0.01 or absf(lens_rect.modulate.a - 0.40) > 0.01:
		push_error("[TEST FAIL] Lens min clamp 0.40 violated: got %f" % arena.rayfan_tuned_lens_opacity)
		quit(1)
		return
	if absf(frame_rect.modulate.a - 1.00) > 0.01:
		push_error("[TEST FAIL] Frame opacity altered: got %f" % frame_rect.modulate.a)
		quit(1)
		return
	print("[TEST PASS] Lens opacity tuning [0.40, 1.00] verified while Frame opacity strictly remains 1.00.")

	for _i in range(15):
		arena._unhandled_input(ev_lens_down)

	# 5C. Test Lava Emissive Contribution Tuning via NUMPAD 1 and NUMPAD 2 (0.00 -> 1.00, step 0.10, initial 0.00)
	var ev_lava_down = InputEventKey.new()
	ev_lava_down.pressed = true
	ev_lava_down.keycode = KEY_KP_1

	var ev_lava_up = InputEventKey.new()
	ev_lava_up.pressed = true
	ev_lava_up.keycode = KEY_KP_2

	if absf(arena.current_lava_emissive - 0.00) > 0.01:
		push_error("[TEST FAIL] Initial lava emissive expected 0.00, got %f" % arena.current_lava_emissive)
		quit(1)
		return
	if absf(arena.current_atmo_emissive - 1.00) > 0.01:
		push_error("[TEST FAIL] Initial atmo emissive expected fixed 1.00, got %f" % arena.current_atmo_emissive)
		quit(1)
		return

	arena._unhandled_input(ev_lava_up)
	arena._unhandled_input(ev_lava_up)
	await process_frame
	if absf(arena.current_lava_emissive - 0.20) > 0.01:
		push_error("[TEST FAIL] NUMPAD 2 did not increase lava emissive to 0.20: got %f" % arena.current_lava_emissive)
		quit(1)
		return

	arena._unhandled_input(ev_lava_down)
	await process_frame
	if absf(arena.current_lava_emissive - 0.10) > 0.01:
		push_error("[TEST FAIL] NUMPAD 1 did not decrease lava emissive to 0.10: got %f" % arena.current_lava_emissive)
		quit(1)
		return

	for _i in range(15):
		arena._unhandled_input(ev_lava_down)
	if absf(arena.current_lava_emissive - 0.00) > 0.01:
		push_error("[TEST FAIL] Lava min clamp 0.00 violated: got %f" % arena.current_lava_emissive)
		quit(1)
		return

	for _i in range(15):
		arena._unhandled_input(ev_lava_up)
	if absf(arena.current_lava_emissive - 1.00) > 0.01:
		push_error("[TEST FAIL] Lava max clamp 1.00 violated: got %f" % arena.current_lava_emissive)
		quit(1)
		return
	print("[TEST PASS] Lava emissive tuning and clamping [0.00, 1.00] verified with zero errors outside Stage 3.")

	for _i in range(15):
		arena._unhandled_input(ev_lava_down)

	# 5D. Test Lava Albedo Heat Tuning via NUMPAD 7 and NUMPAD 8 (0.00 -> 1.00, step 0.10, initial 0.00)
	var ev_heat_down = InputEventKey.new()
	ev_heat_down.pressed = true
	ev_heat_down.keycode = KEY_KP_7

	var ev_heat_up = InputEventKey.new()
	ev_heat_up.pressed = true
	ev_heat_up.keycode = KEY_KP_8

	if absf(arena.current_lava_albedo_heat - 0.00) > 0.01:
		push_error("[TEST FAIL] Initial lava albedo heat expected 0.00, got %f" % arena.current_lava_albedo_heat)
		quit(1)
		return

	arena._unhandled_input(ev_heat_up)
	arena._unhandled_input(ev_heat_up)
	await process_frame
	if absf(arena.current_lava_albedo_heat - 0.20) > 0.01:
		push_error("[TEST FAIL] NUMPAD 8 did not increase lava albedo heat to 0.20: got %f" % arena.current_lava_albedo_heat)
		quit(1)
		return

	arena._unhandled_input(ev_heat_down)
	await process_frame
	if absf(arena.current_lava_albedo_heat - 0.10) > 0.01:
		push_error("[TEST FAIL] NUMPAD 7 did not decrease lava albedo heat to 0.10: got %f" % arena.current_lava_albedo_heat)
		quit(1)
		return

	for _i in range(15):
		arena._unhandled_input(ev_heat_down)
	if absf(arena.current_lava_albedo_heat - 0.00) > 0.01:
		push_error("[TEST FAIL] Heat min clamp 0.00 violated: got %f" % arena.current_lava_albedo_heat)
		quit(1)
		return

	for _i in range(15):
		arena._unhandled_input(ev_heat_up)
	if absf(arena.current_lava_albedo_heat - 1.00) > 0.01:
		push_error("[TEST FAIL] Heat max clamp 1.00 violated: got %f" % arena.current_lava_albedo_heat)
		quit(1)
		return
	print("[TEST PASS] Lava albedo heat tuning and clamping [0.00, 1.00] verified.")

	for _i in range(15):
		arena._unhandled_input(ev_heat_down)

	# 6. Spawn new enemy while RETINA_PROTECTION is active (tuned to 2.0 wire, 25% panels)
	var new_target = target_scene.instantiate() as GreyboxTarget
	arena.targets_root.add_child(new_target)
	new_target.set_archetype_and_pattern(new_target.Archetype.RAMMER, "rammer_hunt")
	await process_frame

	var rammer_vis = new_target.current_visual
	if absf(rammer_vis.emission_energy_multiplier - 1.0) > 0.01:
		push_error("[TEST FAIL] Newly spawned enemy did not inherit 25%% panels: expected 1.0, got %s" % str(rammer_vis.emission_energy_multiplier))
		quit(1)
		return
	var rammer_expected_wire = rammer_vis.wire_emission_color * 2.00
	if not rammer_vis.wire_mat.albedo_color.is_equal_approx(rammer_expected_wire):
		push_error("[TEST FAIL] Newly spawned enemy wire color at 2.00 expected %s, got %s" % [rammer_expected_wire, rammer_vis.wire_mat.albedo_color])
		quit(1)
		return
	print("[TEST PASS] Newly spawned enemy automatically inherits fixed 25% panels and current tuned 2.00 wire energy.")

	# 7. Return to OFF directly: all active enemies restore 100% panels and 4.5 wire
	arena._set_rayfan_mode(arena.RayFanMode.OFF)
	await process_frame
	if absf(vis.emission_energy_multiplier - 3.5) > 0.01 or absf(rammer_vis.emission_energy_multiplier - 4.0) > 0.01:
		push_error("[TEST FAIL] Returning to OFF did not restore 100%% emission on existing enemies: stinger=%s, rammer=%s" % [vis.emission_energy_multiplier, rammer_vis.emission_energy_multiplier])
		quit(1)
		return
	if not vis.wire_mat.albedo_color.is_equal_approx(vis.wire_emission_color * 4.5) or not rammer_vis.wire_mat.albedo_color.is_equal_approx(rammer_vis.wire_emission_color * 4.5):
		push_error("[TEST FAIL] Returning to OFF did not restore full 4.5 HDR wireframe color")
		quit(1)
		return
	print("[TEST PASS] Returning to OFF instantly restores 100% panels and 4.5 HDR wire on all active enemies.")

	# 8. Spawn new enemy while OFF: must have 100% panels and 4.5 wire
	var target_off = target_scene.instantiate() as GreyboxTarget
	arena.targets_root.add_child(target_off)
	target_off.set_archetype_and_pattern(target_off.Archetype.WEAVER, "weaver_orbit")
	await process_frame

	var weaver_vis = target_off.current_visual
	if absf(weaver_vis.emission_energy_multiplier - 3.5) > 0.01 or not weaver_vis.wire_mat.albedo_color.is_equal_approx(weaver_vis.wire_emission_color * 4.5):
		push_error("[TEST FAIL] Enemy spawned while OFF does not have 100%% glow (3.5 / 4.5)")
		quit(1)
		return
	print("[TEST PASS] Enemies spawned while OFF use 100% full panels and 4.5 wire.")

	# 9. OFF -> RETINA_PROTECTION again -> restores tuned wire energy (2.00) and 25% panels
	arena._set_rayfan_mode(arena.RayFanMode.RETINA_PROTECTION)
	await process_frame
	if absf(arena.rayfan_enemy_wire_energy - 2.00) > 0.01:
		push_error("[TEST FAIL] Re-enabling RETINA_PROTECTION did not retain tuned wire energy 2.00, got %f" % arena.rayfan_enemy_wire_energy)
		quit(1)
		return

	# 10. Hit Flash and Archetype Reconfiguration Test for all 5 archetypes under RETINA_PROTECTION (Wire=2.00, Panels=25%)
	var arch_enums = [
		GreyboxTarget.Archetype.STINGER,
		GreyboxTarget.Archetype.RAIDER,
		GreyboxTarget.Archetype.RAMMER,
		GreyboxTarget.Archetype.WEAVER,
		GreyboxTarget.Archetype.INTERCEPTOR
	]
	var arch_patterns = [
		"stinger_strafe",
		"raider_arc",
		"rammer_hunt",
		"weaver_orbit",
		"interceptor_cross"
	]

	for idx in range(5):
		var enemy = target_scene.instantiate() as GreyboxTarget
		arena.targets_root.add_child(enemy)
		enemy.set_archetype_and_pattern(arch_enums[idx], arch_patterns[idx])
		await process_frame

		var v_node = enemy.current_visual
		var base_em = 4.0 if arch_enums[idx] == GreyboxTarget.Archetype.RAMMER else 3.5
		if absf(v_node.emission_energy_multiplier - base_em * 0.25) > 0.01:
			push_error("[TEST FAIL] Archetype %d failed to spawn with 25%% emission" % idx)
			quit(1)
			return
		if absf(v_node.wire_energy_multiplier - 2.00) > 0.01:
			push_error("[TEST FAIL] Archetype %d failed to spawn with tuned 2.00 wire" % idx)
			quit(1)
			return

		enemy.health = 5
		enemy.take_hit(1, 1)
		if v_node.wire_mesh_inst.material_override != enemy.hit_mat:
			push_error("[TEST FAIL] Hit flash material override not applied on archetype %d" % idx)
			quit(1)
			return
		enemy._process(0.15)
		if absf(v_node.emission_energy_multiplier - base_em * 0.25) > 0.01:
			push_error("[TEST FAIL] Archetype %d hit flash restore failed: expected emission %f, got %f" % [idx, base_em * 0.25, v_node.emission_energy_multiplier])
			quit(1)
			return
		var exp_wire = v_node.wire_emission_color * 2.00
		if not v_node.wire_mat.albedo_color.is_equal_approx(exp_wire):
			push_error("[TEST FAIL] Archetype %d hit flash restore wire color mismatch: expected %s, got %s" % [idx, exp_wire, v_node.wire_mat.albedo_color])
			quit(1)
			return

		var next_arch = arch_enums[(idx + 1) % 5]
		var next_pattern = arch_patterns[(idx + 1) % 5]
		enemy.set_archetype_and_pattern(next_arch, next_pattern)
		await process_frame
		var reconf_v = enemy.current_visual
		var reconf_base_em = 4.0 if next_arch == GreyboxTarget.Archetype.RAMMER else 3.5
		if absf(reconf_v.emission_energy_multiplier - reconf_base_em * 0.25) > 0.01:
			push_error("[TEST FAIL] Reconfigured archetype %d failed to inherit 25%% emission" % next_arch)
			quit(1)
			return
		if not reconf_v.wire_mat.albedo_color.is_equal_approx(reconf_v.wire_emission_color * 2.00):
			push_error("[TEST FAIL] Reconfigured archetype %d failed to inherit 2.00 wire color" % next_arch)
			quit(1)
			return
	print("[TEST PASS] Hit-flash restore + archetype reconfiguration verified under RETINA_PROTECTION.")

	# =========================================================================
	# 11. Stage 3 Lava Emissive, Lava Albedo Heat, and Atmosphere Factor Overrides
	# =========================================================================
	arena._set_rayfan_mode(arena.RayFanMode.OFF)
	await process_frame
	arena._start_stage(arena.StageID.STAGE_3_HYPERSPACE)
	await process_frame
	var s3_vis = arena.stage3_visuals
	if not s3_vis or not s3_vis.vortex_material:
		push_error("[TEST FAIL] Stage 3 visuals or vortex_material not active")
		quit(1)
		return

	var off_lava = float(s3_vis.vortex_material.get_shader_parameter("planet_lava_emissive_factor"))
	var off_heat = float(s3_vis.vortex_material.get_shader_parameter("planet_lava_albedo_heat_factor"))
	var off_atmo = float(s3_vis.vortex_material.get_shader_parameter("planet_atmosphere_emissive_factor"))
	if absf(off_lava - 1.00) > 0.01 or absf(off_heat - 1.00) > 0.01 or absf(off_atmo - 1.00) > 0.01:
		push_error("[TEST FAIL] Stage 3 lava/heat/atmo in OFF expected 1.00 baseline, got %f/%f/%f" % [off_lava, off_heat, off_atmo])
		quit(1)
		return
	print("[TEST PASS] Stage 3 planet lava, heat & atmo factors are 1.00 (neutral baseline) when RAY-FAN is OFF.")

	arena._set_rayfan_mode(arena.RayFanMode.RETINA_PROTECTION)
	await process_frame
	var on_lava = float(s3_vis.vortex_material.get_shader_parameter("planet_lava_emissive_factor"))
	var on_heat = float(s3_vis.vortex_material.get_shader_parameter("planet_lava_albedo_heat_factor"))
	var on_atmo = float(s3_vis.vortex_material.get_shader_parameter("planet_atmosphere_emissive_factor"))
	if absf(on_lava - 0.00) > 0.01 or absf(on_heat - 0.00) > 0.01 or absf(on_atmo - 1.00) > 0.01:
		push_error("[TEST FAIL] Stage 3 lava/heat/atmo in RETINA_PROTECTION expected 0.00/0.00/1.00, got %f/%f/%f" % [on_lava, on_heat, on_atmo])
		quit(1)
		return
	print("[TEST PASS] Stage 3 planet lava receives 0.00, heat receives 0.00, and atmo receives 1.00 when RETINA_PROTECTION is active.")

	# TARGET_VISION reuses the same lava/atmo suppression as RETINA_PROTECTION.
	arena._set_rayfan_mode(arena.RayFanMode.TARGET_VISION)
	await process_frame
	var tv_lava = float(s3_vis.vortex_material.get_shader_parameter("planet_lava_emissive_factor"))
	var tv_heat = float(s3_vis.vortex_material.get_shader_parameter("planet_lava_albedo_heat_factor"))
	var tv_atmo = float(s3_vis.vortex_material.get_shader_parameter("planet_atmosphere_emissive_factor"))
	if absf(tv_lava - 0.00) > 0.01 or absf(tv_heat - 0.00) > 0.01 or absf(tv_atmo - 1.00) > 0.01:
		push_error("[TEST FAIL] Stage 3 lava/heat/atmo in TARGET_VISION expected same suppression as RETINA (0.00/0.00/1.00), got %f/%f/%f" % [tv_lava, tv_heat, tv_atmo])
		quit(1)
		return
	print("[TEST PASS] TARGET_VISION keeps the volcanic planet suppressed the same way RETINA_PROTECTION does.")

	arena._unhandled_input(ev_heat_up)
	await process_frame
	var live_heat = float(s3_vis.vortex_material.get_shader_parameter("planet_lava_albedo_heat_factor"))
	if absf(live_heat - tv_heat) > 0.01:
		push_error("[TEST FAIL] NUMPAD lava tuning should be inert while in TARGET_VISION (scope-isolated from RETINA tuning), got %f" % live_heat)
		quit(1)
		return
	print("[TEST PASS] Numpad lava/wire/lens tuning stays RETINA_PROTECTION-only and does not leak into TARGET_VISION.")

	arena._set_rayfan_mode(arena.RayFanMode.OFF)
	await process_frame
	var restored_lava = float(s3_vis.vortex_material.get_shader_parameter("planet_lava_emissive_factor"))
	var restored_heat = float(s3_vis.vortex_material.get_shader_parameter("planet_lava_albedo_heat_factor"))
	var restored_atmo = float(s3_vis.vortex_material.get_shader_parameter("planet_atmosphere_emissive_factor"))
	if absf(restored_lava - 1.00) > 0.01 or absf(restored_heat - 1.00) > 0.01 or absf(restored_atmo - 1.00) > 0.01:
		push_error("[TEST FAIL] Returning to OFF did not restore 1.00 on Stage 3: lava=%f, heat=%f, atmo=%f" % [restored_lava, restored_heat, restored_atmo])
		quit(1)
		return
	print("[TEST PASS] Returning to OFF instantly restores 1.00 on Stage 3 (lava, heat, atmo).")

	# 12. Verify Stage Transitions do not corrupt visual state
	arena._start_stage(arena.StageID.STAGE_2_PLANETARY_APPROACH)
	await process_frame
	if filter_rect.visible or lens_rect.visible or frame_rect.visible:
		push_error("[TEST FAIL] Stage transition leaked RayFan visuals while OFF")
		quit(1)
		return
	print("[TEST PASS] Stage transitions clean without visual leaks.")

	print("\n========================================================")
	print("ALL RAY-FAN 3-STATE VISION CYCLE VALIDATION TESTS PASSED.")
	print("========================================================")
	quit(0)
