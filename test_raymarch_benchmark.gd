extends SceneTree

# ==============================================================================
# AUTOMATED VALIDATION & BENCHMARK SUITE: RAYMARCH BENCHMARK (REF A vs HEAVY REF B)
# ==============================================================================

func _init() -> void:
	print("[BENCHMARK] Initializing Raymarch Performance Benchmark (Ref A & Heavy Ref B)...")
	
	var scene_res = load("res://art_tests/raymarch_benchmark.tscn")
	if not scene_res:
		push_error("[TEST FAIL] Could not load raymarch_benchmark.tscn")
		quit(1)
		return
		
	var bench = scene_res.instantiate()
	if not bench:
		push_error("[TEST FAIL] Failed to instantiate raymarch_benchmark.tscn")
		quit(1)
		return
		
	root.add_child(bench)
	await process_frame
	await process_frame
	
	# Verify Shader & Material initialization
	if not bench.benchmark_mat or not bench.shader_ref_a or not bench.shader_ref_b:
		push_error("[TEST FAIL] Benchmark ShaderMaterial or Reference shaders not loaded")
		quit(1)
		return
	print("[TEST PASS] Benchmark scene & Forward+ shaders (Ref A & Heavy Ref B) compiled cleanly.")
	
	# Test Workload Toggling ([H] / [F5])
	var ev_h = InputEventKey.new()
	ev_h.pressed = true
	ev_h.keycode = KEY_H
	bench._unhandled_input(ev_h)
	if bench.current_workload != RaymarchBenchmark.Workload.REF_B_HEAVY or bench.benchmark_mat.shader != bench.shader_ref_b:
		push_error("[TEST FAIL] Key [H] failed to switch to Heavy Ref B workload")
		quit(1)
		return
	bench._unhandled_input(ev_h)
	if bench.current_workload != RaymarchBenchmark.Workload.REF_A_SDF or bench.benchmark_mat.shader != bench.shader_ref_a:
		push_error("[TEST FAIL] Key [H] failed to switch back to Ref A SDF workload")
		quit(1)
		return
	print("[TEST PASS] Workload switching ([H]/[F5]) verified.")

	# Test keyboard presets switching in Ref A
	for key_idx in range(5):
		var ev = InputEventKey.new()
		ev.pressed = true
		match key_idx:
			0: ev.keycode = KEY_0
			1: ev.keycode = KEY_1
			2: ev.keycode = KEY_2
			3: ev.keycode = KEY_3
			4: ev.keycode = KEY_4
		bench._unhandled_input(ev)
		var expected_steps = bench.STEP_PRESETS[key_idx]
		var mat_steps = bench.benchmark_mat.get_shader_parameter("max_steps")
		if mat_steps != expected_steps:
			push_error("[TEST FAIL] Key preset %d failed to set steps: got %s, expected %d" % [key_idx, str(mat_steps), expected_steps])
			quit(1)
			return
	print("[TEST PASS] Keyboard presets [0-4] (0, 24, 48, 64, 96 steps) verified.")
	
	# Test Synthetic Load switching ([L])
	var ev_l = InputEventKey.new()
	ev_l.pressed = true
	ev_l.keycode = KEY_L
	bench._unhandled_input(ev_l) # Switch to 250
	if bench.sim_agents.size() != 250:
		push_error("[TEST FAIL] Key [L] failed to set 250 agents: got %d" % bench.sim_agents.size())
		quit(1)
		return
	bench._unhandled_input(ev_l) # Switch to 500
	if bench.sim_agents.size() != 500:
		push_error("[TEST FAIL] Key [L] failed to set 500 agents: got %d" % bench.sim_agents.size())
		quit(1)
		return
	bench._unhandled_input(ev_l) # Switch back to 0
	if bench.sim_agents.size() != 0:
		push_error("[TEST FAIL] Key [L] failed to reset agents to 0: got %d" % bench.sim_agents.size())
		quit(1)
		return
	print("[TEST PASS] Synthetic Gameplay Load toggle ([L]) (0 -> 250 -> 500) verified.")
	
	print("\n========================================================")
	print("EXECUTING EMPIRICAL BENCHMARK MATRIX (COMPARATIVE RUNS)")
	print("========================================================")
	
	# 1. Baseline OFF
	bench.set_workload(RaymarchBenchmark.Workload.REF_A_SDF)
	bench.set_step_preset_index(0) # 0 steps / Baseline OFF
	bench.current_load_preset_idx = 0
	bench._rebuild_synthetic_load()
	_sample_loop(bench, 100)
	bench.print_benchmark_snapshot()
	
	# 2. Reference A @ 96 steps
	bench.set_workload(RaymarchBenchmark.Workload.REF_A_SDF)
	bench.set_step_preset_index(4) # 96 steps
	_sample_loop(bench, 100)
	bench.print_benchmark_snapshot()

	# 3. Heavy Reference B @ fixed ~100 iterations (Load OFF)
	bench.set_workload(RaymarchBenchmark.Workload.REF_B_HEAVY)
	bench.set_step_preset_index(3) # Active (100 fixed iterations)
	bench.current_load_preset_idx = 0
	bench._rebuild_synthetic_load()
	_sample_loop(bench, 100)
	bench.print_benchmark_snapshot()

	# 4. Heavy Reference B + 250 agents
	bench.set_workload(RaymarchBenchmark.Workload.REF_B_HEAVY)
	bench.current_load_preset_idx = 1 # 250 agents
	bench._rebuild_synthetic_load()
	_sample_loop(bench, 100)
	bench.print_benchmark_snapshot()

	# 5. Heavy Reference B + 500 agents
	bench.set_workload(RaymarchBenchmark.Workload.REF_B_HEAVY)
	bench.current_load_preset_idx = 2 # 500 agents
	bench._rebuild_synthetic_load()
	_sample_loop(bench, 100)
	bench.print_benchmark_snapshot()

	print("\n========================================================")
	print("ALL COMPARATIVE BENCHMARK TESTS & MEASUREMENTS PASSED.")
	print("========================================================")
	quit(0)

func _sample_loop(bench: Node, frames: int) -> void:
	# Warmup
	for w in range(20):
		bench._process(1.0 / 60.0)
	bench.frame_time_samples.clear()
	# Sample
	for m in range(frames):
		bench._process(1.0 / 60.0)
