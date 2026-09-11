extends Node3D
class_name RaymarchBenchmark

# ==============================================================================
# RAYMARCH PERFORMANCE BENCHMARK
# Technical GPU & CPU Budget Measurement Tool for Godot 4.7.1 Forward+
#
# Workload A:
# Port of reference_shaders/test_reference_objetivo.frag (SHAU 2017)
# SDF Tunnel + 12 Angular Tiles + 3 Ring Harmonics + Glyphs + Early Exits
# Presets: 24, 48, 64 (Target), 96 steps
#
# Workload B:
# Port of reference_shaders/test_reference_heavy.gdshader
# Heavy procedural raymarch (~100 fixed iterations, heavy sin/cos/vector math,
# color accumulation, no early exit)
#
# EXPERIMENTAL PERFORMANCE BENCHMARK ONLY.
# ==============================================================================

enum Workload {
	REF_A_SDF,
	REF_B_HEAVY
}

var current_workload: Workload = Workload.REF_A_SDF

# Benchmark Step Presets (for Workload A)
const STEP_PRESETS: Array[int] = [0, 24, 48, 64, 96]
var current_step_preset_idx: int = 3 # Default: 64 steps (Primary Target)

# Synthetic Gameplay Load Presets
const LOAD_PRESETS: Array[int] = [0, 250, 500]
var current_load_preset_idx: int = 0 # Default: LOAD OFF

# Node References
@onready var quad_mesh_inst: MeshInstance3D = $FullscreenQuad
@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var info_label: Label = $CanvasLayer/InfoLabel

var benchmark_mat: ShaderMaterial
var shader_ref_a: Shader
var shader_ref_b: Shader

# Performance Sampling Ring Buffer
const SAMPLE_BUFFER_SIZE: int = 180 # ~3 seconds @ 60fps
var frame_time_samples: Array[float] = []
var sample_insert_idx: int = 0
var sample_count: int = 0

# Synthetic Load Simulation Agents
class SimAgent:
	var pos: Vector3
	var vel: Vector3
	var target: Vector3
	var speed: float
	var heading: float

var sim_agents: Array[SimAgent] = []

# VSync State
var vsync_enabled: bool = false

func _ready() -> void:
	# Disable VSync by default for unconstrained GPU benchmark measurement
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	vsync_enabled = false
	
	_init_material()
	_rebuild_synthetic_load()
	_apply_workload_and_preset()
	_update_ui(0.0)

func _init_material() -> void:
	shader_ref_a = preload("res://art_tests/raymarch_benchmark.gdshader")
	shader_ref_b = preload("res://art_tests/raymarch_benchmark_heavy.gdshader")
	
	benchmark_mat = ShaderMaterial.new()
	benchmark_mat.shader = shader_ref_a
	if quad_mesh_inst:
		quad_mesh_inst.material_override = benchmark_mat

func set_workload(workload: Workload) -> void:
	current_workload = workload
	_apply_workload_and_preset()

func toggle_workload() -> void:
	if current_workload == Workload.REF_A_SDF:
		current_workload = Workload.REF_B_HEAVY
	else:
		current_workload = Workload.REF_A_SDF
	_apply_workload_and_preset()

func set_step_preset_index(idx: int) -> void:
	current_step_preset_idx = clampi(idx, 0, STEP_PRESETS.size() - 1)
	_apply_workload_and_preset()

func _apply_workload_and_preset() -> void:
	if not benchmark_mat:
		return
		
	var is_baseline_off = (current_step_preset_idx == 0)
	
	if current_workload == Workload.REF_A_SDF:
		benchmark_mat.shader = shader_ref_a
		if is_baseline_off:
			benchmark_mat.set_shader_parameter("raymarch_enabled", false)
			benchmark_mat.set_shader_parameter("max_steps", 0)
		else:
			benchmark_mat.set_shader_parameter("raymarch_enabled", true)
			benchmark_mat.set_shader_parameter("max_steps", STEP_PRESETS[current_step_preset_idx])
	else: # Workload.REF_B_HEAVY
		benchmark_mat.shader = shader_ref_b
		if is_baseline_off:
			benchmark_mat.set_shader_parameter("raymarch_enabled", false)
		else:
			benchmark_mat.set_shader_parameter("raymarch_enabled", true)
			
	# Clear sampling buffer on mode switch so average reflects new mode cleanly
	frame_time_samples.clear()
	sample_count = 0

func _rebuild_synthetic_load() -> void:
	sim_agents.clear()
	var target_count = LOAD_PRESETS[current_load_preset_idx]
	var rng = RandomNumberGenerator.new()
	rng.seed = 1337 # Deterministic benchmark seed
	
	for i in range(target_count):
		var a = SimAgent.new()
		a.pos = Vector3(rng.randf_range(-15.0, 15.0), rng.randf_range(-8.0, 8.0), rng.randf_range(-40.0, 0.0))
		a.vel = Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)).normalized()
		a.target = Vector3(rng.randf_range(-15.0, 15.0), rng.randf_range(-8.0, 8.0), rng.randf_range(-40.0, 0.0))
		a.speed = rng.randf_range(15.0, 45.0)
		a.heading = rng.randf_range(0.0, TAU)
		sim_agents.append(a)

func _process(delta: float) -> void:
	# 1. Update Synthetic Gameplay Load (Matrix/Vector Integration, Steering, Bounds)
	if sim_agents.size() > 0:
		_process_synthetic_load(delta)
	
	# 2. Record Frame Timing
	_record_frame_sample(delta)
	
	# 3. Update HUD Display
	_update_ui(delta)

func _process_synthetic_load(delta: float) -> void:
	for a in sim_agents:
		var to_target = a.target - a.pos
		var dist_sq = to_target.length_squared()
		if dist_sq < 4.0:
			a.target = Vector3(
				sin(a.heading * 2.3) * 14.0,
				cos(a.heading * 1.7) * 7.0,
				-20.0 + sin(a.heading * 0.9) * 20.0
			)
			a.heading = fmod(a.heading + 1.25, TAU)
		var desired_dir = to_target.normalized()
		a.vel = (a.vel + desired_dir * 12.0 * delta).normalized() * a.speed
		a.pos += a.vel * delta
		
		# Bounds check & reflection
		if absf(a.pos.x) > 16.0:
			a.pos.x = signf(a.pos.x) * 16.0
			a.vel.x = -a.vel.x
		if absf(a.pos.y) > 9.0:
			a.pos.y = signf(a.pos.y) * 9.0
			a.vel.y = -a.vel.y
		if a.pos.z > 5.0 or a.pos.z < -45.0:
			a.pos.z = clampf(a.pos.z, -45.0, 5.0)
			a.vel.z = -a.vel.z

func _record_frame_sample(delta: float) -> void:
	if frame_time_samples.size() < SAMPLE_BUFFER_SIZE:
		frame_time_samples.append(delta)
	else:
		frame_time_samples[sample_insert_idx] = delta
		sample_insert_idx = (sample_insert_idx + 1) % SAMPLE_BUFFER_SIZE
	sample_count = frame_time_samples.size()

func get_benchmark_metrics() -> Dictionary:
	var workload_str = "REFERENCE A — SDF / EARLY EXIT (SHAU 2017)" if current_workload == Workload.REF_A_SDF else "REFERENCE B — HEAVY PROCEDURAL (~100 FIXED ITERATIONS)"
	var steps_val = 0
	if current_step_preset_idx == 0:
		steps_val = 0
	elif current_workload == Workload.REF_A_SDF:
		steps_val = STEP_PRESETS[current_step_preset_idx]
	else:
		steps_val = 100
		
	if frame_time_samples.size() == 0:
		return {
			"workload": workload_str,
			"workload_enum": current_workload,
			"avg_fps": 0.0,
			"avg_frame_ms": 0.0,
			"min_frame_ms": 0.0,
			"max_frame_ms": 0.0,
			"cpu_process_ms": 0.0,
			"steps": steps_val,
			"is_baseline_off": (current_step_preset_idx == 0),
			"load": LOAD_PRESETS[current_load_preset_idx],
			"resolution": get_viewport().size
		}
	
	var total_time = 0.0
	var min_dt = 9999.0
	var max_dt = 0.0
	for dt in frame_time_samples:
		total_time += dt
		if dt < min_dt: min_dt = dt
		if dt > max_dt: max_dt = dt
		
	var avg_dt = total_time / float(frame_time_samples.size())
	var avg_fps = 1.0 / avg_dt if avg_dt > 0.00001 else 0.0
	var cpu_process_sec = Performance.get_monitor(Performance.TIME_PROCESS)
	
	return {
		"workload": workload_str,
		"workload_enum": current_workload,
		"avg_fps": avg_fps,
		"avg_frame_ms": avg_dt * 1000.0,
		"min_frame_ms": min_dt * 1000.0,
		"max_frame_ms": max_dt * 1000.0,
		"cpu_process_ms": cpu_process_sec * 1000.0,
		"steps": steps_val,
		"is_baseline_off": (current_step_preset_idx == 0),
		"load": LOAD_PRESETS[current_load_preset_idx],
		"resolution": get_viewport().size
	}

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		# Workload Selector ([H] or [F5])
		if event.keycode == KEY_H or event.keycode == KEY_F5:
			toggle_workload()
		# Step Preset Switching
		elif event.keycode == KEY_0:
			current_step_preset_idx = 0 # OFF (0 steps / baseline)
			_apply_workload_and_preset()
		elif event.keycode == KEY_1:
			current_step_preset_idx = 1 # 24 steps (Ref A) / Active (Ref B)
			_apply_workload_and_preset()
		elif event.keycode == KEY_2:
			current_step_preset_idx = 2 # 48 steps (Ref A) / Active (Ref B)
			_apply_workload_and_preset()
		elif event.keycode == KEY_3:
			current_step_preset_idx = 3 # 64 steps (Ref A target) / Active (Ref B)
			_apply_workload_and_preset()
		elif event.keycode == KEY_4:
			current_step_preset_idx = 4 # 96 steps (Ref A stress) / Active (Ref B)
			_apply_workload_and_preset()
		# Synthetic Load Toggle ([L])
		elif event.keycode == KEY_L:
			current_load_preset_idx = (current_load_preset_idx + 1) % LOAD_PRESETS.size()
			_rebuild_synthetic_load()
		# VSync Toggle ([V])
		elif event.keycode == KEY_V:
			vsync_enabled = not vsync_enabled
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync_enabled else DisplayServer.VSYNC_DISABLED)
			frame_time_samples.clear()
		# Resolution Switching ([F1] 720p, [F2] 1080p, [F3] 1440p)
		elif event.keycode == KEY_F1:
			get_window().size = Vector2i(1280, 720)
			frame_time_samples.clear()
		elif event.keycode == KEY_F2:
			get_window().size = Vector2i(1920, 1080)
			frame_time_samples.clear()
		elif event.keycode == KEY_F3:
			get_window().size = Vector2i(2560, 1440)
			frame_time_samples.clear()
		# Print Snapshot to Console ([R] or [Space])
		elif event.keycode == KEY_R or event.keycode == KEY_SPACE:
			print_benchmark_snapshot()

func print_benchmark_snapshot() -> void:
	var m = get_benchmark_metrics()
	var vsync_str = "ON" if vsync_enabled else "OFF (Uncapped)"
	var mode_str = "BASELINE OFF" if m.is_baseline_off else ("%d STEPS" % m.steps if m.workload_enum == Workload.REF_A_SDF else "FIXED ~100 ITERATIONS")
	print("\n========================================================")
	print("RAYMARCH BENCHMARK SNAPSHOT")
	print("========================================================")
	print("  WORKLOAD:          %s" % m.workload)
	print("  MODE:              %s" % mode_str)
	print("  RESOLUTION:        %dx%d" % [m.resolution.x, m.resolution.y])
	print("  VSYNC:             %s" % vsync_str)
	print("  SYNTHETIC LOAD:    %d active simulated agents" % m.load)
	print("  AVG FPS:           %.2f FPS" % m.avg_fps)
	print("  AVG FRAME TIME:    %.2f ms" % m.avg_frame_ms)
	print("  FRAME TIME RANGE:  %.2f ms (Min) - %.2f ms (Max)" % [m.min_frame_ms, m.max_frame_ms])
	print("  CPU PROCESS TIME:  %.3f ms" % m.cpu_process_ms)
	print("  DRAW CALLS:        %d" % Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	print("========================================================\n")

func _update_ui(delta: float) -> void:
	if not info_label:
		return
		
	var m = get_benchmark_metrics()
	var steps_str = ""
	if m.is_baseline_off:
		steps_str = "BASELINE OFF (0 steps)"
	elif m.workload_enum == Workload.REF_A_SDF:
		steps_str = "%d STEPS (Primary Target)" % m.steps if m.steps == 64 else "%d STEPS" % m.steps
	else:
		steps_str = "FIXED ~100 ITERATIONS (Presets [1-4] Active)"
		
	var load_str = "OFF (0 agents)" if m.load == 0 else ("~%d agents" % m.load)
	var vsync_str = "ENABLED" if vsync_enabled else "DISABLED (Uncapped)"
	
	info_label.text = "RAYMARCH PERFORMANCE BENCHMARK (GODOT 4.7.1 FORWARD+)\n" \
		+ "======================================================================\n" \
		+ "WORKLOAD [H/F5]:    %s\n" % m.workload \
		+ "MODE [0-4]:        %s\n" % steps_str \
		+ "RESOLUTION:        %dx%d  |  [F1] 720p  [F2] 1080p  [F3] 1440p\n" % [m.resolution.x, m.resolution.y] \
		+ "VSYNC [V]:          %s\n" % vsync_str \
		+ "SYNTHETIC LOAD [L]: %s (Game logic headroom test)\n" % load_str \
		+ "----------------------------------------------------------------------\n" \
		+ "AVG FPS:           %.1f FPS  (Sample Window: ~%d frames)\n" % [m.avg_fps, sample_count] \
		+ "AVG FRAME TIME:    %.2f ms  [Min: %.2f ms | Max: %.2f ms]\n" % [m.avg_frame_ms, m.min_frame_ms, m.max_frame_ms] \
		+ "CPU PROCESS TIME:  %.3f ms  (Script / main thread)\n" % m.cpu_process_ms \
		+ "----------------------------------------------------------------------\n" \
		+ "CONTROLS: [H/F5] Toggle Workload (Ref A / Heavy Ref B)\n" \
		+ "          [0] Baseline OFF | [1] 24 | [2] 48 | [3] 64 (Target) | [4] 96\n" \
		+ "          [L] Toggle Load (~250/~500) | [V] VSync | [R/Space] Print Snapshot"
