extends SceneTree

func _init() -> void:
	print("[TEST] Starting RAY-FAN Production Playtest II (Frozen Winner) Validation...")
	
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
		
	# Verify draw order: Lens is before Frame in hierarchy (Frame draws over Lens)
	if lens_rect.get_index() >= frame_rect.get_index():
		push_error("[TEST FAIL] Draw order invalid: RayFanLens must be before RayFanFrame so Frame renders on top")
		quit(1)
		return
		
	print("[TEST PASS] Ray-Fan CanvasLayer nodes (Filter, Lens, Frame, HUD) and draw order verified.")
	
	# Verify Initial State is OFF
	if arena.current_rayfan_mode != arena.RayFanMode.OFF:
		push_error("[TEST FAIL] Arena initial RayFanMode expected OFF, got %d" % arena.current_rayfan_mode)
		quit(1)
		return
	if filter_rect.visible:
		push_error("[TEST FAIL] FilterRect should be invisible when OFF")
		quit(1)
		return
	if lens_rect.visible or lens_rect.modulate.a > 0.001:
		push_error("[TEST FAIL] LensRect should be invisible with alpha 0.0 when OFF")
		quit(1)
		return
	if frame_rect.visible or frame_rect.modulate.a > 0.001:
		push_error("[TEST FAIL] FrameRect should be invisible with alpha 0.0 when OFF")
		quit(1)
		return
	if hud_label.visible:
		push_error("[TEST FAIL] HUD label should be invisible when OFF")
		quit(1)
		return
	print("[TEST PASS] Clean initial OFF baseline verified.")
	
	# Verify rejected HORTERA state no longer exists in RayFanMode enum
	if arena.RayFanMode.keys().has("HORTERA") or arena.RayFanMode.keys().has("HORROSTYLE"):
		push_error("[TEST FAIL] RayFanMode enum still has experimental multi-state values! Keys: %s" % str(arena.RayFanMode.keys()))
		quit(1)
		return
	if arena.RayFanMode.keys() != ["OFF", "ON"]:
		push_error("[TEST FAIL] RayFanMode enum should only contain ['OFF', 'ON'], got %s" % str(arena.RayFanMode.keys()))
		quit(1)
		return
	print("[TEST PASS] RayFanMode is strictly OFF <-> ON (HORTERA completely purged).")
	
	# 2. Test V Key Toggle: OFF -> ON
	var ev_v = InputEventKey.new()
	ev_v.pressed = true
	ev_v.keycode = KEY_V
	arena._unhandled_input(ev_v)
	await process_frame
	
	if arena.current_rayfan_mode != arena.RayFanMode.ON:
		push_error("[TEST FAIL] Expected ON mode after V press, got %d" % arena.current_rayfan_mode)
		quit(1)
		return
	if not filter_rect.visible or not lens_rect.visible or not frame_rect.visible or not hud_label.visible:
		push_error("[TEST FAIL] Filter, lens, frame, and HUD elements should be visible in ON")
		quit(1)
		return
		
	var f_mat = filter_rect.material as ShaderMaterial
	var exp1 = float(f_mat.get_shader_parameter("exposure"))
	var hl1 = float(f_mat.get_shader_parameter("highlight_compression"))
	var tint1 = float(f_mat.get_shader_parameter("tint_strength"))
	var glow1 = float(f_mat.get_shader_parameter("glow_attenuation"))
	
	print("[TEST] ON Filter -> Exp: %.2f, Hl: %.2f, Tint: %.2f, Glow: %.2f" % [exp1, hl1, tint1, glow1])
	if absf(exp1 - 0.96) > 0.01 or absf(hl1 - 0.00) > 0.01 or absf(tint1 - 0.00) > 0.01 or absf(glow1 - 1.00) > 0.01:
		push_error("[TEST FAIL] ON filter profile mismatch")
		quit(1)
		return
		
	# Verify Lens & Frame shared transform and separate opacity
	if absf(lens_rect.scale.x - 1.34) > 0.01 or absf(lens_rect.position.y - 10.0) > 0.1 or absf(lens_rect.modulate.a - 0.40) > 0.01:
		push_error("[TEST FAIL] ON lens transform/opacity mismatch: scale=%s, pos=%s, a=%s" % [lens_rect.scale, lens_rect.position, lens_rect.modulate.a])
		quit(1)
		return
	if absf(frame_rect.scale.x - 1.34) > 0.01 or absf(frame_rect.position.y - 10.0) > 0.1 or absf(frame_rect.modulate.a - 1.00) > 0.01:
		push_error("[TEST FAIL] ON frame transform/opacity mismatch: scale=%s, pos=%s, a=%s" % [frame_rect.scale, frame_rect.position, frame_rect.modulate.a])
		quit(1)
		return
	if not lens_rect.texture or not lens_rect.texture.resource_path.ends_with("ray-fan_lens.png"):
		push_error("[TEST FAIL] ON lens texture mismatch: %s" % (lens_rect.texture.resource_path if lens_rect.texture else "null"))
		quit(1)
		return
	if not frame_rect.texture or not frame_rect.texture.resource_path.ends_with("ray-fan_frame.png"):
		push_error("[TEST FAIL] ON frame texture mismatch: %s" % (frame_rect.texture.resource_path if frame_rect.texture else "null"))
		quit(1)
		return
	print("[TEST PASS] Winning HORROSTYLE SPLIT (Lens at 0.40, Frame at 1.00) exact profile and shared transform verified on ON state.")
	
	# 3. Test V Key Toggle: ON -> OFF
	arena._unhandled_input(ev_v)
	await process_frame
	if arena.current_rayfan_mode != arena.RayFanMode.OFF:
		push_error("[TEST FAIL] Expected OFF mode after 2nd V press, got %d" % arena.current_rayfan_mode)
		quit(1)
		return
	if filter_rect.visible or lens_rect.visible or frame_rect.visible or hud_label.visible:
		push_error("[TEST FAIL] Elements should be hidden when returning to OFF")
		quit(1)
		return
	print("[TEST PASS] V toggles cleanly back to OFF.")

	
	# 4. Test Enemy Emission Panels (25%) and Decoupled Wire Energy (initial 1.00 for Playtest VIII) in ON vs OFF (100% / 4.5)
	var target_scene = load("res://src/greybox_target.tscn")
	var target = target_scene.instantiate() as GreyboxTarget
	arena.targets_root.add_child(target)
	target.set_archetype_and_pattern(target.Archetype.STINGER, "stinger_strafe")
	await process_frame
	
	var vis = target.current_visual
	if not vis:
		push_error("[TEST FAIL] Target visual not instantiated")
		quit(1)
		return
		
	# In OFF mode: unattenuated 100% (emission=3.5, wire=4.5)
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
	
	# Toggle ON -> Existing enemy immediately transitions to fixed 25% panels (0.875) and initial 1.00 wire
	arena._toggle_rayfan_mode()
	await process_frame
	
	# Base 3.5 * 0.25 = 0.875
	if absf(vis.emission_energy_multiplier - 0.875) > 0.01:
		push_error("[TEST FAIL] Target emission in ON expected 0.875 (25%%), got %s" % str(vis.emission_energy_multiplier))
		quit(1)
		return
	# Wire energy starts at initial test value: 1.00
	var expected_wire_on = vis.wire_emission_color * 1.00
	if not vis.wire_mat.albedo_color.is_equal_approx(expected_wire_on):
		push_error("[TEST FAIL] Target wire color in ON expected %s, got %s" % [expected_wire_on, vis.wire_mat.albedo_color])
		quit(1)
		return
	print("[TEST PASS] Existing enemy immediately changes to fixed 25% panels and initial 1.00 wire energy when ON.")
	
	# 5. Test Wire Energy Tuning via NUMPAD - and NUMPAD *
	var ev_sub = InputEventKey.new()
	ev_sub.pressed = true
	ev_sub.keycode = KEY_KP_SUBTRACT
	
	var ev_mul = InputEventKey.new()
	ev_mul.pressed = true
	ev_mul.keycode = KEY_KP_MULTIPLY
	
	# NUMPAD * increases by 0.25: 1.00 -> 1.25 -> 1.50
	arena._unhandled_input(ev_mul)
	arena._unhandled_input(ev_mul)
	await process_frame
	if absf(arena.rayfan_enemy_wire_energy - 1.50) > 0.01 or absf(vis.wire_energy_multiplier - 1.50) > 0.01:
		push_error("[TEST FAIL] NUMPAD * did not increase wire energy to 1.50: arena=%.2f, vis=%.2f" % [arena.rayfan_enemy_wire_energy, vis.wire_energy_multiplier])
		quit(1)
		return
		
	# NUMPAD - decreases by 0.25: 1.50 -> 1.25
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
	
	# Test clamping: Max clamp 4.5
	for _i in range(15):
		arena._unhandled_input(ev_mul)
	if absf(arena.rayfan_enemy_wire_energy - 4.5) > 0.01 or absf(vis.wire_energy_multiplier - 4.5) > 0.01:
		push_error("[TEST FAIL] Max clamp 4.5 violated: got %f" % arena.rayfan_enemy_wire_energy)
		quit(1)
		return
		
	# Test clamping: Min clamp 1.0
	for _i in range(25):
		arena._unhandled_input(ev_sub)
	if absf(arena.rayfan_enemy_wire_energy - 1.0) > 0.01 or absf(vis.wire_energy_multiplier - 1.0) > 0.01:
		push_error("[TEST FAIL] Min clamp 1.0 violated: got %f" % arena.rayfan_enemy_wire_energy)
		quit(1)
		return
	print("[TEST PASS] Wire energy clamping strictly within [1.0, 4.5] verified.")
	
	# Tune to test value 2.0 for subsequent inheritance tests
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
		
	# NUMPAD 5 increases by 0.05: 0.40 -> 0.45 -> 0.50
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
		
	# NUMPAD 4 decreases by 0.05: 0.50 -> 0.45
	arena._unhandled_input(ev_lens_down)
	await process_frame
	if absf(arena.rayfan_tuned_lens_opacity - 0.45) > 0.01 or absf(lens_rect.modulate.a - 0.45) > 0.01:
		push_error("[TEST FAIL] NUMPAD 4 did not decrease lens opacity: arena=%f, rect=%f" % [arena.rayfan_tuned_lens_opacity, lens_rect.modulate.a])
		quit(1)
		return
		
	# Lens Max clamp 1.00
	for _i in range(15):
		arena._unhandled_input(ev_lens_up)
	if absf(arena.rayfan_tuned_lens_opacity - 1.00) > 0.01 or absf(lens_rect.modulate.a - 1.00) > 0.01:
		push_error("[TEST FAIL] Lens max clamp 1.00 violated: got %f" % arena.rayfan_tuned_lens_opacity)
		quit(1)
		return
		
	# Lens Min clamp 0.40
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
	
	# Tune lens back to default 0.40
	for _i in range(15):
		arena._unhandled_input(ev_lens_down)
	
	# 5C. Test Lava Emissive Contribution Tuning via NUMPAD 1 and NUMPAD 2 (0.00 -> 1.00, step 0.10, initial 0.00)
	var ev_lava_down = InputEventKey.new()
	ev_lava_down.pressed = true
	ev_lava_down.keycode = KEY_KP_1
	
	var ev_lava_up = InputEventKey.new()
	ev_lava_up.pressed = true
	ev_lava_up.keycode = KEY_KP_2
	
	# Note: Outside Stage 3, lava tuning changes arena state safely with zero errors
	if absf(arena.current_lava_emissive - 0.00) > 0.01:
		push_error("[TEST FAIL] Initial lava emissive expected 0.00, got %f" % arena.current_lava_emissive)
		quit(1)
		return
	if absf(arena.current_atmo_emissive - 1.00) > 0.01:
		push_error("[TEST FAIL] Initial atmo emissive expected fixed 1.00, got %f" % arena.current_atmo_emissive)
		quit(1)
		return
		
	# NUMPAD 2 increases by 0.10: 0.00 -> 0.10 -> 0.20
	arena._unhandled_input(ev_lava_up)
	arena._unhandled_input(ev_lava_up)
	await process_frame
	if absf(arena.current_lava_emissive - 0.20) > 0.01:
		push_error("[TEST FAIL] NUMPAD 2 did not increase lava emissive to 0.20: got %f" % arena.current_lava_emissive)
		quit(1)
		return
		
	# NUMPAD 1 decreases by 0.10: 0.20 -> 0.10
	arena._unhandled_input(ev_lava_down)
	await process_frame
	if absf(arena.current_lava_emissive - 0.10) > 0.01:
		push_error("[TEST FAIL] NUMPAD 1 did not decrease lava emissive to 0.10: got %f" % arena.current_lava_emissive)
		quit(1)
		return
		
	# Lava Min clamp 0.00
	for _i in range(15):
		arena._unhandled_input(ev_lava_down)
	if absf(arena.current_lava_emissive - 0.00) > 0.01:
		push_error("[TEST FAIL] Lava min clamp 0.00 violated: got %f" % arena.current_lava_emissive)
		quit(1)
		return
		
	# Lava Max clamp 1.00
	for _i in range(15):
		arena._unhandled_input(ev_lava_up)
	if absf(arena.current_lava_emissive - 1.00) > 0.01:
		push_error("[TEST FAIL] Lava max clamp 1.00 violated: got %f" % arena.current_lava_emissive)
		quit(1)
		return
	print("[TEST PASS] Lava emissive tuning and clamping [0.00, 1.00] verified with zero errors outside Stage 3.")
	
	# Tune lava emissive back to 0.00 for default profile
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
		
	# NUMPAD 8 increases by 0.10: 0.00 -> 0.10 -> 0.20
	arena._unhandled_input(ev_heat_up)
	arena._unhandled_input(ev_heat_up)
	await process_frame
	if absf(arena.current_lava_albedo_heat - 0.20) > 0.01:
		push_error("[TEST FAIL] NUMPAD 8 did not increase lava albedo heat to 0.20: got %f" % arena.current_lava_albedo_heat)
		quit(1)
		return
		
	# NUMPAD 7 decreases by 0.10: 0.20 -> 0.10
	arena._unhandled_input(ev_heat_down)
	await process_frame
	if absf(arena.current_lava_albedo_heat - 0.10) > 0.01:
		push_error("[TEST FAIL] NUMPAD 7 did not decrease lava albedo heat to 0.10: got %f" % arena.current_lava_albedo_heat)
		quit(1)
		return
		
	# Heat Min clamp 0.00
	for _i in range(15):
		arena._unhandled_input(ev_heat_down)
	if absf(arena.current_lava_albedo_heat - 0.00) > 0.01:
		push_error("[TEST FAIL] Heat min clamp 0.00 violated: got %f" % arena.current_lava_albedo_heat)
		quit(1)
		return
		
	# Heat Max clamp 1.00
	for _i in range(15):
		arena._unhandled_input(ev_heat_up)
	if absf(arena.current_lava_albedo_heat - 1.00) > 0.01:
		push_error("[TEST FAIL] Heat max clamp 1.00 violated: got %f" % arena.current_lava_albedo_heat)
		quit(1)
		return
	print("[TEST PASS] Lava albedo heat tuning and clamping [0.00, 1.00] verified.")
	
	# Tune heat back to default 0.00
	for _i in range(15):
		arena._unhandled_input(ev_heat_down)
	
	# 6. Spawn new enemy while ON (tuned to 2.0 wire, 25% panels)
	var new_target = target_scene.instantiate() as GreyboxTarget
	arena.targets_root.add_child(new_target)
	new_target.set_archetype_and_pattern(new_target.Archetype.RAMMER, "rammer_hunt")
	await process_frame
	
	var rammer_vis = new_target.current_visual
	# Base RAMMER emission is 4.0 * 0.25 = 1.0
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
	
	# 7. Toggle back to OFF: all active enemies restore 100% panels and 4.5 wire
	arena._toggle_rayfan_mode()
	await process_frame
	if absf(vis.emission_energy_multiplier - 3.5) > 0.01 or absf(rammer_vis.emission_energy_multiplier - 4.0) > 0.01:
		push_error("[TEST FAIL] Returning to OFF did not restore 100%% emission on existing enemies: stinger=%s, rammer=%s" % [vis.emission_energy_multiplier, rammer_vis.emission_energy_multiplier])
		quit(1)
		return
	if not vis.wire_mat.albedo_color.is_equal_approx(vis.wire_emission_color * 4.5) or not rammer_vis.wire_mat.albedo_color.is_equal_approx(rammer_vis.wire_emission_color * 4.5):
		push_error("[TEST FAIL] Returning to OFF did not restore full 4.5 HDR wireframe color")
		quit(1)
		return
	print("[TEST PASS] Toggling to OFF instantly restores 100% panels and 4.5 HDR wire on all active enemies.")
	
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
	
	# 9. Toggle ON again -> restores tuned wire energy (2.00) and 25% panels
	arena._toggle_rayfan_mode()
	await process_frame
	if absf(arena.rayfan_enemy_wire_energy - 2.00) > 0.01:
		push_error("[TEST FAIL] Re-enabling ON did not retain tuned wire energy 2.00, got %f" % arena.rayfan_enemy_wire_energy)
		quit(1)
		return
	
	# 10. Hit Flash and Archetype Reconfiguration Test for all 5 archetypes under RAY-FAN ON (Wire=2.00, Panels=25%)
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
		
		# Test take_hit() feedback and restoration (ensure non-lethal for test)
		enemy.health = 5
		enemy.take_hit(1, 1)
		# While flashing, hit material override is active
		if v_node.wire_mesh_inst.material_override != enemy.hit_mat:
			push_error("[TEST FAIL] Hit flash material override not applied on archetype %d" % idx)
			quit(1)
			return
		# Fast-forward past flash timer (0.12s)
		enemy._process(0.15)
		# After hit flash ends, must restore 25% panels and 2.00 wire (NOT 100% / 4.5)
		if absf(v_node.emission_energy_multiplier - base_em * 0.25) > 0.01:
			push_error("[TEST FAIL] Archetype %d hit flash restore failed: expected emission %f, got %f" % [idx, base_em * 0.25, v_node.emission_energy_multiplier])
			quit(1)
			return
		var exp_wire = v_node.wire_emission_color * 2.00
		if not v_node.wire_mat.albedo_color.is_equal_approx(exp_wire):
			push_error("[TEST FAIL] Archetype %d hit flash restore wire color mismatch: expected %s, got %s" % [idx, exp_wire, v_node.wire_mat.albedo_color])
			quit(1)
			return
			
		# Test reconfiguration via set_archetype_and_pattern while RAY-FAN ON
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
	
	# 11. Verify Stage 3 Lava Emissive, Lava Albedo Heat, and Atmosphere Factor Overrides while RAY-FAN ON vs OFF
	arena._toggle_rayfan_mode() # Turn OFF
	await process_frame
	arena._start_stage(arena.StageID.STAGE_3_HYPERSPACE)
	await process_frame
	var s3_vis = arena.stage3_visuals
	if not s3_vis or not s3_vis.vortex_material:
		push_error("[TEST FAIL] Stage 3 visuals or vortex_material not active")
		quit(1)
		return
		
	# While OFF, Stage 3 lava emissive, lava heat, and atmo must all be exactly 1.00
	var off_lava = float(s3_vis.vortex_material.get_shader_parameter("planet_lava_emissive_factor"))
	var off_heat = float(s3_vis.vortex_material.get_shader_parameter("planet_lava_albedo_heat_factor"))
	var off_atmo = float(s3_vis.vortex_material.get_shader_parameter("planet_atmosphere_emissive_factor"))
	if absf(off_lava - 1.00) > 0.01:
		push_error("[TEST FAIL] Stage 3 lava factor in OFF expected 1.00, got %f" % off_lava)
		quit(1)
		return
	if absf(off_heat - 1.00) > 0.01:
		push_error("[TEST FAIL] Stage 3 lava heat in OFF expected 1.00, got %f" % off_heat)
		quit(1)
		return
	if absf(off_atmo - 1.00) > 0.01:
		push_error("[TEST FAIL] Stage 3 atmo factor in OFF expected 1.00, got %f" % off_atmo)
		quit(1)
		return
	print("[TEST PASS] Stage 3 planet lava, heat & atmo factors are 1.00 (neutral baseline) when RAY-FAN is OFF.")
	
	# Turn ON -> Stage 3 planet immediately receives default lava 0.00, default heat 0.00, and fixed atmo 1.00
	arena._toggle_rayfan_mode()
	await process_frame
	var on_lava = float(s3_vis.vortex_material.get_shader_parameter("planet_lava_emissive_factor"))
	var on_heat = float(s3_vis.vortex_material.get_shader_parameter("planet_lava_albedo_heat_factor"))
	var on_atmo = float(s3_vis.vortex_material.get_shader_parameter("planet_atmosphere_emissive_factor"))
	if absf(on_lava - 0.00) > 0.01:
		push_error("[TEST FAIL] Stage 3 lava factor in ON expected 0.00, got %f" % on_lava)
		quit(1)
		return
	if absf(on_heat - 0.00) > 0.01:
		push_error("[TEST FAIL] Stage 3 lava heat in ON expected default 0.00, got %f" % on_heat)
		quit(1)
		return
	if absf(on_atmo - 1.00) > 0.01:
		push_error("[TEST FAIL] Stage 3 atmo factor in ON expected 1.00, got %f" % on_atmo)
		quit(1)
		return
	print("[TEST PASS] Stage 3 planet lava receives 0.00, heat receives 0.00, and atmo receives 1.00 when RAY-FAN is ON.")
	
	# Tune heat live while Stage 3 is active: 0.00 -> 0.10
	arena._unhandled_input(ev_heat_up)
	await process_frame
	var live_heat = float(s3_vis.vortex_material.get_shader_parameter("planet_lava_albedo_heat_factor"))
	if absf(live_heat - 0.10) > 0.01:
		push_error("[TEST FAIL] Live heat tuning in Stage 3 failed: expected 0.10, got %f" % live_heat)
		quit(1)
		return
	print("[TEST PASS] Live Stage 3 planet lava albedo heat tuning verified.")
	
	# Turn OFF -> Instantly restores 1.00 on Stage 3 for all parameters
	arena._toggle_rayfan_mode()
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
	print("ALL RAY-FAN PLAYTEST VIII (SELECTIVE BAKED-LAVA SUPPRESSION) VALIDATION TESTS PASSED.")
	print("========================================================")
	quit(0)

