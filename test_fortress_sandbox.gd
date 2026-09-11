extends SceneTree

# ==============================================================================
# VALIDATION TEST: FORTRESS CUT 0F — ENERGY BALANCE TUNING (SUBTLE / BALANCED / NUCLEAR)
# ==============================================================================

func _init() -> void:
	print("[TEST] Initializing Fortress Cut 0F Visual Spike Test (Energy Balance Presets)...")
	
	var scene_res = load("res://art_tests/fortress_tunnel_sandbox.tscn")
	if not scene_res:
		push_error("[TEST FAIL] Could not load fortress_tunnel_sandbox.tscn")
		quit(1)
		return
		
	var sandbox = scene_res.instantiate()
	if not sandbox:
		push_error("[TEST FAIL] Failed to instantiate fortress_tunnel_sandbox.tscn")
		quit(1)
		return
		
	root.add_child(sandbox)
	await process_frame
	await process_frame
	
	# 1. Verify PlayerShip Authority & Gameplay Invariants
	var player = sandbox.get_node_or_null("PlayerShip") as PlayerShip
	var cam = sandbox.get_node_or_null("Camera3D") as Camera3D
	if not player or not cam:
		push_error("[TEST FAIL] PlayerShip or Camera3D missing")
		quit(1)
		return
		
	if absf(player.bounds_x - 13.5) > 0.1 or absf(player.bounds_y - 7.2) > 0.1:
		push_error("[TEST FAIL] Player bounds changed! x=%f, y=%f" % [player.bounds_x, player.bounds_y])
		quit(1)
		return
	if absf(cam.position.z - 12.0) > 0.1 or absf(cam.fov - 65.0) > 0.1:
		push_error("[TEST FAIL] Camera3D properties changed!")
		quit(1)
		return
	print("[TEST PASS] PlayerShip movement authority, bounds (13.5x7.2), and Camera3D invariants verified.")
	
	# 2. Verify Original Raymarch Shader Material & FullscreenQuad
	if not sandbox.fullscreen_quad or not (sandbox.mat_raymarch_hull is ShaderMaterial):
		push_error("[TEST FAIL] FullscreenQuad or mat_raymarch_hull missing")
		quit(1)
		return
	print("[TEST PASS] FullscreenQuad and Fortress raymarch ShaderMaterial initialized.")
	
	# 3. Verify Energy Balance Presets: Default is BALANCED (1)
	var default_energy = sandbox.mat_raymarch_hull.get_shader_parameter("energy_mode")
	if default_energy != 1 or sandbox.current_energy_preset != FortressTunnelSandbox.EnergyPreset.BALANCED:
		push_error("[TEST FAIL] Expected default energy_mode == 1 (BALANCED), got %s" % str(default_energy))
		quit(1)
		return
	print("[TEST PASS] Production default energy preset confirmed: BALANCED (1).")
	
	# Test [C] cycling: BALANCED (1) -> NUCLEAR (2) -> SUBTLE (0) -> BALANCED (1)
	var ev_c = InputEventKey.new()
	ev_c.pressed = true
	ev_c.keycode = KEY_C
	
	# Press 1 -> NUCLEAR (2)
	sandbox._unhandled_input(ev_c)
	var e_val1 = sandbox.mat_raymarch_hull.get_shader_parameter("energy_mode")
	if e_val1 != 2 or sandbox.current_energy_preset != FortressTunnelSandbox.EnergyPreset.NUCLEAR:
		push_error("[TEST FAIL] [C] cycle 1 failed: expected NUCLEAR (2), got %s" % str(e_val1))
		quit(1)
		return
		
	# Press 2 -> SUBTLE (0)
	sandbox._unhandled_input(ev_c)
	var e_val2 = sandbox.mat_raymarch_hull.get_shader_parameter("energy_mode")
	if e_val2 != 0 or sandbox.current_energy_preset != FortressTunnelSandbox.EnergyPreset.SUBTLE:
		push_error("[TEST FAIL] [C] cycle 2 failed: expected SUBTLE (0), got %s" % str(e_val2))
		quit(1)
		return

	# Press 3 -> BALANCED (1)
	sandbox._unhandled_input(ev_c)
	var e_val3 = sandbox.mat_raymarch_hull.get_shader_parameter("energy_mode")
	if e_val3 != 1 or sandbox.current_energy_preset != FortressTunnelSandbox.EnergyPreset.BALANCED:
		push_error("[TEST FAIL] [C] cycle 3 failed: expected BALANCED (1), got %s" % str(e_val3))
		quit(1)
		return
	print("[TEST PASS] Energy preset cycling [C] (BALANCED -> NUCLEAR -> SUBTLE -> BALANCED) verified.")

	# 4. Verify Step Presets: [1] 32, [2] 48 (DEFAULT), [3] 64
	var default_steps = sandbox.mat_raymarch_hull.get_shader_parameter("max_steps")
	if default_steps != 48:
		push_error("[TEST FAIL] Expected default max_steps == 48, got %s" % str(default_steps))
		quit(1)
		return
	print("[TEST PASS] Production default step budget confirmed: 48 STEPS.")

	# Test key presets
	for key_idx in range(3):
		var ev = InputEventKey.new()
		ev.pressed = true
		match key_idx:
			0: ev.keycode = KEY_1
			1: ev.keycode = KEY_2
			2: ev.keycode = KEY_3
		sandbox._unhandled_input(ev)
		var expected = sandbox.STEP_PRESETS[key_idx]
		var actual = sandbox.mat_raymarch_hull.get_shader_parameter("max_steps")
		if actual != expected:
			push_error("[TEST FAIL] Preset key %d failed to set steps: got %s, expected %d" % [key_idx + 1, str(actual), expected])
			quit(1)
			return
	print("[TEST PASS] Step presets [1] 32, [2] 48, [3] 64 verified.")
	
	# 5. Measure frames and print snapshot
	for w in range(20):
		sandbox._process(1.0 / 60.0)
	sandbox.frame_time_samples.clear()
	for m in range(100):
		sandbox._process(1.0 / 60.0)
		
	sandbox.print_snapshot()
	
	print("\n========================================================")
	print("ALL FORTRESS CUT 0F (ENERGY BALANCE TUNING) TESTS PASSED.")
	print("========================================================")
	quit(0)
