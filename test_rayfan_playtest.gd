extends SceneTree

# RELEASE POLISH CUT 2: RAY-FAN is now a single OFF<->RETINA_PROTECTION
# toggle (TARGET_VISION removed as a player-selectable second mode -- its
# enemy-identification idea survives as the always-on-while-active blinking
# target-marker overlay, covered by test_rayfan_cooldown.gd). This file keeps
# the enemy-visual-profile/tuning regression coverage the old 3-state cycle
# test used to provide, trimmed to the surviving OFF/ACTIVE cycle. The Numpad
# tuning inputs are now debug-only (F11), so this test explicitly enables
# debug_mode_enabled before exercising them.

func _init() -> void:
	print("[TEST] Starting RAY-FAN OFF/ACTIVE Cycle Validation...")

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

	# RELEASE POLISH CUT 2: the final public state model is OFF/ACTIVE only
	# (RETINA_PROTECTION is the one surviving mode, kept under its existing
	# name -- "OFF / ACTIVE or equivalent existing naming").
	if arena.RayFanMode.keys() != ["OFF", "RETINA_PROTECTION"]:
		push_error("[TEST FAIL] RayFanMode enum should be ['OFF', 'RETINA_PROTECTION'] only -- TARGET_VISION must be fully removed, got %s" % str(arena.RayFanMode.keys()))
		quit(1)
		return
	print("[TEST PASS] RayFanMode is the final OFF/ACTIVE (RETINA_PROTECTION) model -- no TARGET_VISION.")

	# =========================================================================
	# 2. V KEY TOGGLE: OFF -> ACTIVE -> OFF (single step each way)
	# =========================================================================
	var ev_v = InputEventKey.new()
	ev_v.pressed = true
	ev_v.keycode = KEY_V
	arena.rayfan_unlocked = true # bypass HM1's narrative gate for this direct-toggle test

	# --- OFF -> ACTIVE ---
	arena._unhandled_input(ev_v)
	await process_frame

	if arena.current_rayfan_mode != arena.RayFanMode.RETINA_PROTECTION:
		push_error("[TEST FAIL] Expected ACTIVE (RETINA_PROTECTION) after 1st V press, got %d" % arena.current_rayfan_mode)
		quit(1)
		return
	if not filter_rect.visible or not lens_rect.visible or not frame_rect.visible:
		push_error("[TEST FAIL] Filter, lens, and frame should be visible while ACTIVE")
		quit(1)
		return
	if hud_label.visible:
		push_error("[TEST FAIL] The Numpad-tuning HUD label is a developer overlay -- must stay hidden while debug_mode_enabled is false")
		quit(1)
		return
	if arena.audio_player.stream != arena.sound_rayfan_visor_on:
		push_error("[TEST FAIL] OFF -> ACTIVE should play Rayfan_visor_on.wav")
		quit(1)
		return

	var f_mat = filter_rect.material as ShaderMaterial
	var exp1 = float(f_mat.get_shader_parameter("exposure"))
	var hl1 = float(f_mat.get_shader_parameter("highlight_compression"))
	var tint1 = float(f_mat.get_shader_parameter("tint_strength"))
	var glow1 = float(f_mat.get_shader_parameter("glow_attenuation"))

	print("[TEST] ACTIVE Filter -> Exp: %.2f, Hl: %.2f, Tint: %.2f, Glow: %.2f" % [exp1, hl1, tint1, glow1])
	if absf(exp1 - 0.96) > 0.01 or absf(hl1 - 0.00) > 0.01 or absf(tint1 - 0.00) > 0.01 or absf(glow1 - 1.00) > 0.01:
		push_error("[TEST FAIL] ACTIVE filter profile mismatch (values must stay exactly unchanged)")
		quit(1)
		return

	# RAY-FAN DROP REUSE CUT: the visor drops in from above and settles over
	# HM1_RAYFAN_VISOR_ENTRANCE_DURATION -- wait for it before asserting the
	# canonical final transform.
	await arena.get_tree().create_timer(arena.HM1_RAYFAN_VISOR_ENTRANCE_DURATION + 0.1).timeout

	if absf(lens_rect.scale.x - 1.34) > 0.01 or absf(lens_rect.position.y - 10.0) > 0.1 or absf(lens_rect.modulate.a - 0.40) > 0.01:
		push_error("[TEST FAIL] ACTIVE lens transform/opacity mismatch: scale=%s, pos=%s, a=%s" % [lens_rect.scale, lens_rect.position, lens_rect.modulate.a])
		quit(1)
		return
	if absf(frame_rect.scale.x - 1.34) > 0.01 or absf(frame_rect.position.y - 10.0) > 0.1 or absf(frame_rect.modulate.a - 1.00) > 0.01:
		push_error("[TEST FAIL] ACTIVE frame transform/opacity mismatch: scale=%s, pos=%s, a=%s" % [frame_rect.scale, frame_rect.position, frame_rect.modulate.a])
		quit(1)
		return
	print("[TEST PASS] ACTIVE exact frozen profile + visor_on.wav verified.")

	# --- ACTIVE -> OFF ---
	arena.audio_player.stream = null
	arena._unhandled_input(ev_v)
	await process_frame

	if arena.current_rayfan_mode != arena.RayFanMode.OFF:
		push_error("[TEST FAIL] Expected OFF after 2nd V press, got %d" % arena.current_rayfan_mode)
		quit(1)
		return
	if arena.audio_player.stream != arena.sound_rayfan_view_change:
		push_error("[TEST FAIL] ACTIVE -> OFF should play change_rayfan_view.wav")
		quit(1)
		return
	if filter_rect.visible or lens_rect.visible or frame_rect.visible or hud_label.visible:
		push_error("[TEST FAIL] Elements should be hidden when returning to OFF")
		quit(1)
		return
	if not arena.rayfan_on_cooldown:
		push_error("[TEST FAIL] Deactivating (manually, via V) must start the cooldown")
		quit(1)
		return
	print("[TEST PASS] V toggles the full OFF -> ACTIVE -> OFF cycle cleanly, and starts the cooldown on deactivation.")

	# A rapid V press while on cooldown must not reactivate.
	arena._unhandled_input(ev_v)
	await process_frame
	if arena.current_rayfan_mode != arena.RayFanMode.OFF:
		push_error("[TEST FAIL] V during cooldown must not reactivate RAY-FAN")
		quit(1)
		return
	print("[TEST PASS] V during cooldown cannot reactivate RAY-FAN.")

	# Clear the cooldown directly (this file isn't testing cooldown timing --
	# see test_rayfan_cooldown.gd) so the rest of this suite can freely toggle.
	arena.rayfan_on_cooldown = false
	arena.rayfan_cooldown_timer = 0.0

	# =========================================================================
	# 2B. REPEATED CYCLING DOES NOT ACCUMULATE MATERIAL STATE
	# =========================================================================
	for _cycle in range(3):
		arena._unhandled_input(ev_v) # OFF -> ACTIVE
		arena._unhandled_input(ev_v) # ACTIVE -> OFF (starts cooldown)
		arena.rayfan_on_cooldown = false # bypass cooldown for the next cycle -- rapid-press safety is TEST above's job
		arena.rayfan_cooldown_timer = 0.0
	await process_frame
	if arena.current_rayfan_mode != arena.RayFanMode.OFF:
		push_error("[TEST FAIL] Repeated cycling should land back exactly on OFF")
		quit(1)
		return
	if filter_rect.visible or lens_rect.visible or frame_rect.visible or hud_label.visible:
		push_error("[TEST FAIL] Repeated cycling left stale visible RAY-FAN state")
		quit(1)
		return
	print("[TEST PASS] Repeated OFF/ACTIVE cycling does not accumulate stale material state.")

	# =========================================================================
	# 4. Enemy Emission Panels (25%) and Decoupled Wire Energy in ACTIVE vs OFF (100% / 4.5)
	# =========================================================================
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

	# OFF -> ACTIVE (direct _set_rayfan_mode call -- bypasses cooldown entirely,
	# same as every other direct call in this file)
	arena._set_rayfan_mode(arena.RayFanMode.RETINA_PROTECTION)
	await process_frame

	if absf(vis.emission_energy_multiplier - 0.875) > 0.01:
		push_error("[TEST FAIL] Target emission in ACTIVE expected 0.875 (25%%), got %s" % str(vis.emission_energy_multiplier))
		quit(1)
		return
	var expected_wire_on = vis.wire_emission_color * 1.00
	if not vis.wire_mat.albedo_color.is_equal_approx(expected_wire_on):
		push_error("[TEST FAIL] Target wire color in ACTIVE expected %s, got %s" % [expected_wire_on, vis.wire_mat.albedo_color])
		quit(1)
		return
	print("[TEST PASS] Existing enemy immediately changes to fixed 25% panels and initial 1.00 wire energy in ACTIVE.")

	# 5. Test Wire Energy Tuning via NUMPAD - and NUMPAD * (ACTIVE only, debug-only)
	arena.debug_mode_enabled = true # Numpad tuning is now gated behind F11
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
	print("[TEST PASS] NUMPAD - / * correctly tunes wire energy while keeping panels fixed at 25% (debug_mode_enabled only).")

	# Numpad tuning must do nothing while debug mode is off.
	arena.debug_mode_enabled = false
	var wire_before_gate_check = arena.rayfan_enemy_wire_energy
	arena._unhandled_input(ev_mul)
	if arena.rayfan_enemy_wire_energy != wire_before_gate_check:
		push_error("[TEST FAIL] NUMPAD tuning must be inert while debug_mode_enabled is false")
		quit(1)
		return
	print("[TEST PASS] NUMPAD tuning is inert while debug mode is off.")
	arena.debug_mode_enabled = true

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

	# 6. Spawn new enemy while ACTIVE (tuned to 2.0 wire, 25% panels)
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

	# 9. OFF -> ACTIVE again -> restores tuned wire energy (2.00) and 25% panels
	arena._set_rayfan_mode(arena.RayFanMode.RETINA_PROTECTION)
	await process_frame
	if absf(arena.rayfan_enemy_wire_energy - 2.00) > 0.01:
		push_error("[TEST FAIL] Re-enabling ACTIVE did not retain tuned wire energy 2.00, got %f" % arena.rayfan_enemy_wire_energy)
		quit(1)
		return

	# 10. Hit Flash and Archetype Reconfiguration Test for all 5 archetypes under ACTIVE (Wire=2.00, Panels=25%)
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
	print("[TEST PASS] Hit-flash restore + archetype reconfiguration verified under ACTIVE.")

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
		push_error("[TEST FAIL] Stage 3 lava/heat/atmo in ACTIVE expected 0.00/0.00/1.00, got %f/%f/%f" % [on_lava, on_heat, on_atmo])
		quit(1)
		return
	print("[TEST PASS] Stage 3 planet lava receives 0.00, heat receives 0.00, and atmo receives 1.00 when ACTIVE.")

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
	print("ALL RAY-FAN OFF/ACTIVE CYCLE VALIDATION TESTS PASSED.")
	print("========================================================")
	quit(0)
