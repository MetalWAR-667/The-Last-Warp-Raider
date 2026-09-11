extends Node3D
class_name FortressTunnelSandbox

# ==============================================================================
# THE LAST WARP RAIDER — FORTRESS RUN — CUT 0F
# ORIGINAL RAYMARCHED TUBULAR HULL — VISUAL TARGET SPIKE (ENERGY BALANCE)
#
# PURPOSE:
# Independent visual spike evaluating an original, non-derivative raymarched
# technological tunnel that creates deep volumetric architecture, dodecagonal
# radial structure, multi-tier machinery/cavities, and flowing energy veins
# within a sensible ~48-step production budget.
#
# ABSOLUTE DESIGN PRINCIPLE:
# RAYMARCH TO LIE. GEOMETRY TO PLAY.
#
# The raymarched hull is background infrastructure only.
# Gameplay coordinates, PlayerShip, collision, camera authority remain canonical.
# ==============================================================================

@export var tunnel_speed: float = 120.0 # Canonical Fortress travel speed
@export var hazard_speed: float = 160.0
@export var tunnel_radius: float = 15.5

# Step Presets: [1] 32, [2] 48 (DEFAULT), [3] 64
const STEP_PRESETS: Array[int] = [32, 48, 64]
var current_step_preset_idx: int = 1 # Index 1 -> 48 STEPS (DEFAULT)

# Visual Deformation Toggles
var bend_enabled: bool = false # Straight by default per objective, toggle with [B]
var twist_enabled: bool = true

# Energy / Chrome Balance Presets: [C] cycles SUBTLE (0) -> BALANCED (1 - DEFAULT) -> NUCLEAR (2)
enum EnergyPreset {
	SUBTLE = 0,
	BALANCED = 1,
	NUCLEAR = 2
}
var current_energy_preset: EnergyPreset = EnergyPreset.BALANCED

# Distraction filter
var show_hazards: bool = false
var show_player: bool = true

# Study Reference Toggle ([G]): swaps FullscreenQuad to the ported Shadertoy
# mirror-box reference shader for side-by-side visual study. Reference only —
# never the production hull; canonical Fortress hull returns on toggle-off.
var study_reference_mode: bool = false

# Study Reference Geometry Toggle ([O], only while study_reference_mode is
# active): RECTANGULAR (original port) <-> OVAL (geometry-only experimental
# variant, test_reference_heavy_oval.gdshader). Study only.
var reference_geometry_oval: bool = false

# Industrial Color Pass Toggle ([I], only while study_reference_mode AND
# reference_geometry_oval are active): adds the longitudinal conduit color
# layer on top of the validated OVAL reference (test_reference_heavy_oval_industrial.gdshader).
# Study only, additive over the untouched oval accumulation.
var industrial_pass_enabled: bool = false

# --- Manual Conduit Positioning (only meaningful while the industrial pass
# is active) -------------------------------------------------------------
# [4-7] select a conduit, [Left/Right] nudges its angle (fine steps), [Up/Down]
# nudges its width. Values mirror the shader's default uniforms -- once a
# placement looks right, copy these back as the shader's defaults.
enum Conduit { MAGENTA = 0, ORANGE = 1, CYAN = 2, GREEN = 3 }
var selected_conduit: Conduit = Conduit.MAGENTA
var conduit_angles: Dictionary = {
	Conduit.MAGENTA: -1.65,
	Conduit.ORANGE: -0.55,
	Conduit.CYAN: 0.55,
	Conduit.GREEN: 2.65, # Metal's tuned value
}
var conduit_widths: Dictionary = {
	Conduit.MAGENTA: 0.095,
	Conduit.ORANGE: 0.095,
	Conduit.CYAN: 0.095,
	Conduit.GREEN: 0.095,
}
const CONDUIT_ANGLE_STEP: float = 0.01 # radians per key press (fine adjustment)
const CONDUIT_WIDTH_STEP: float = 0.004
const CONDUIT_WIDTH_MIN: float = 0.02
const CONDUIT_WIDTH_MAX: float = 0.3
const CONDUIT_PARAM_NAMES: Dictionary = {
	Conduit.MAGENTA: {"angle": "tube_magenta_angle", "width": "tube_magenta_width", "label": "MAGENTA"},
	Conduit.ORANGE: {"angle": "tube_orange_angle", "width": "tube_orange_width", "label": "ORANGE"},
	Conduit.CYAN: {"angle": "tube_cyan_angle", "width": "tube_cyan_width", "label": "CYAN"},
	Conduit.GREEN: {"angle": "tube_green_angle", "width": "tube_green_width", "label": "GREEN"},
}

# --- False Curve / Structural Twist (only meaningful while the industrial
# pass is active): shader-space-only deformation shared by the oval hull and
# all four conduits. Gameplay coordinates are never touched -- see the
# shader's own header comment for how curve/twist are threaded through the
# untouched accumulation loop.
enum CurveMode { STRAIGHT = 0, LEFT = 1, RIGHT = 2 }
enum TwistMode { OFF = 0, MODERATE = 1, STRONG = 2 }
var curve_mode: CurveMode = CurveMode.STRAIGHT
var twist_mode: TwistMode = TwistMode.OFF

# Node References
@onready var fullscreen_quad: MeshInstance3D = $FullscreenQuad
@onready var player_ship: PlayerShip = $PlayerShip
@onready var camera: Camera3D = $Camera3D
@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var tunnel_container: Node3D = $TunnelContainer
@onready var hazard_container: Node3D = $HazardContainer
@onready var info_label: Label = $CanvasLayer/InfoLabel

var mat_raymarch_hull: ShaderMaterial
var mat_reference_heavy: ShaderMaterial
var mat_reference_heavy_oval: ShaderMaterial
var mat_reference_heavy_oval_industrial: ShaderMaterial

# Performance Sampling Ring Buffer
const SAMPLE_BUFFER_SIZE: int = 180 # ~3 seconds @ 60fps
var frame_time_samples: Array[float] = []
var sample_insert_idx: int = 0
var sample_count: int = 0

# VSync State
var vsync_enabled: bool = false

func _ready() -> void:
	# Uncapped VSync by default for honest GPU measurement
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	vsync_enabled = false
	
	_init_shader_material()
	_apply_step_preset()
	_apply_deformation_flags()
	_apply_energy_preset()
	_update_hazard_visibility()
	_update_ui(0.0)

func _init_shader_material() -> void:
	mat_raymarch_hull = ShaderMaterial.new()
	mat_raymarch_hull.shader = preload("res://art_tests/fortress_tunnel_raymarch.gdshader")

	mat_reference_heavy = ShaderMaterial.new()
	mat_reference_heavy.shader = preload("res://reference_shaders/test_reference_heavy.gdshader")

	mat_reference_heavy_oval = ShaderMaterial.new()
	mat_reference_heavy_oval.shader = preload("res://reference_shaders/test_reference_heavy_oval.gdshader")

	mat_reference_heavy_oval_industrial = ShaderMaterial.new()
	mat_reference_heavy_oval_industrial.shader = preload("res://reference_shaders/test_reference_heavy_oval_industrial.gdshader")

	_apply_conduit_params()
	_apply_curve_twist()
	_apply_shader_mode()

func _apply_conduit_params() -> void:
	if not mat_reference_heavy_oval_industrial:
		return
	for conduit in CONDUIT_PARAM_NAMES.keys():
		var names = CONDUIT_PARAM_NAMES[conduit]
		mat_reference_heavy_oval_industrial.set_shader_parameter(names.angle, conduit_angles[conduit])
		mat_reference_heavy_oval_industrial.set_shader_parameter(names.width, conduit_widths[conduit])

func _apply_curve_twist() -> void:
	if mat_reference_heavy_oval_industrial:
		mat_reference_heavy_oval_industrial.set_shader_parameter("curve_mode", int(curve_mode))
		mat_reference_heavy_oval_industrial.set_shader_parameter("twist_mode", int(twist_mode))

func _apply_shader_mode() -> void:
	if not fullscreen_quad:
		return
	if not study_reference_mode:
		fullscreen_quad.material_override = mat_raymarch_hull
	elif not reference_geometry_oval:
		fullscreen_quad.material_override = mat_reference_heavy
	elif industrial_pass_enabled:
		fullscreen_quad.material_override = mat_reference_heavy_oval_industrial
	else:
		fullscreen_quad.material_override = mat_reference_heavy_oval

func _apply_step_preset() -> void:
	var steps = STEP_PRESETS[current_step_preset_idx]
	if mat_raymarch_hull:
		mat_raymarch_hull.set_shader_parameter("max_steps", steps)
		mat_raymarch_hull.set_shader_parameter("travel_speed", tunnel_speed)
	frame_time_samples.clear()
	sample_count = 0

func _apply_deformation_flags() -> void:
	if mat_raymarch_hull:
		mat_raymarch_hull.set_shader_parameter("bend_enabled", bend_enabled)
		mat_raymarch_hull.set_shader_parameter("twist_enabled", twist_enabled)

func _apply_energy_preset() -> void:
	if mat_raymarch_hull:
		mat_raymarch_hull.set_shader_parameter("energy_mode", int(current_energy_preset))
	frame_time_samples.clear()
	sample_count = 0

func cycle_energy_preset() -> void:
	match current_energy_preset:
		EnergyPreset.SUBTLE:
			current_energy_preset = EnergyPreset.BALANCED
		EnergyPreset.BALANCED:
			current_energy_preset = EnergyPreset.NUCLEAR
		EnergyPreset.NUCLEAR:
			current_energy_preset = EnergyPreset.SUBTLE
	_apply_energy_preset()

func _update_hazard_visibility() -> void:
	if hazard_container:
		hazard_container.visible = show_hazards
	if tunnel_container:
		tunnel_container.visible = false # Geometric greybox tunnel hidden to judge raymarch hull

func _process(delta: float) -> void:
	# 1. Sample frame timing
	_record_frame_sample(delta)
	
	# 2. Update HUD
	_update_ui(delta)

func _record_frame_sample(delta: float) -> void:
	if frame_time_samples.size() < SAMPLE_BUFFER_SIZE:
		frame_time_samples.append(delta)
	else:
		frame_time_samples[sample_insert_idx] = delta
		sample_insert_idx = (sample_insert_idx + 1) % SAMPLE_BUFFER_SIZE
	sample_count = frame_time_samples.size()

func get_benchmark_metrics() -> Dictionary:
	var steps = STEP_PRESETS[current_step_preset_idx]
	if frame_time_samples.size() == 0:
		return {
			"steps": steps,
			"avg_fps": 0.0,
			"avg_frame_ms": 0.0,
			"min_frame_ms": 0.0,
			"max_frame_ms": 0.0,
			"cpu_process_ms": 0.0,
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
		"steps": steps,
		"avg_fps": avg_fps,
		"avg_frame_ms": avg_dt * 1000.0,
		"min_frame_ms": min_dt * 1000.0,
		"max_frame_ms": max_dt * 1000.0,
		"cpu_process_ms": cpu_process_sec * 1000.0,
		"resolution": get_viewport().size
	}

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		# Step Presets: [1] 32, [2] 48 (Default), [3] 64
		if event.keycode == KEY_1:
			current_step_preset_idx = 0 # 32 steps
			_apply_step_preset()
		elif event.keycode == KEY_2:
			current_step_preset_idx = 1 # 48 steps (DEFAULT)
			_apply_step_preset()
		elif event.keycode == KEY_3:
			current_step_preset_idx = 2 # 64 steps
			_apply_step_preset()
		# Energy Preset Cycle ([C])
		elif event.keycode == KEY_C:
			cycle_energy_preset()
		# Bend Toggle ([B])
		elif event.keycode == KEY_B:
			bend_enabled = not bend_enabled
			_apply_deformation_flags()
		# Twist Toggle ([T])
		elif event.keycode == KEY_T:
			twist_enabled = not twist_enabled
			_apply_deformation_flags()
		# VSync Toggle ([V])
		elif event.keycode == KEY_V:
			vsync_enabled = not vsync_enabled
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync_enabled else DisplayServer.VSYNC_DISABLED)
			frame_time_samples.clear()
		# Hazards Toggle ([H])
		elif event.keycode == KEY_H:
			show_hazards = not show_hazards
			_update_hazard_visibility()
		# Study Reference Toggle ([G])
		elif event.keycode == KEY_G:
			study_reference_mode = not study_reference_mode
			_apply_shader_mode()
		# Study Reference Geometry Toggle ([O], only while Study Reference is active)
		elif event.keycode == KEY_O and study_reference_mode:
			reference_geometry_oval = not reference_geometry_oval
			_apply_shader_mode()
		# Industrial Color Pass Toggle ([I], only while Study Reference + Oval are active)
		elif event.keycode == KEY_I and study_reference_mode and reference_geometry_oval:
			industrial_pass_enabled = not industrial_pass_enabled
			_apply_shader_mode()
		# Curve Mode Cycle ([K]: Straight -> Left -> Right -> Straight, only while the industrial pass is active)
		elif event.keycode == KEY_K and study_reference_mode and reference_geometry_oval and industrial_pass_enabled:
			curve_mode = ((curve_mode + 1) % 3) as CurveMode
			_apply_curve_twist()
		# Twist Mode Cycle ([J]: Off -> Moderate -> Strong -> Off, only while the industrial pass is active)
		elif event.keycode == KEY_J and study_reference_mode and reference_geometry_oval and industrial_pass_enabled:
			twist_mode = ((twist_mode + 1) % 3) as TwistMode
			_apply_curve_twist()
		# Manual Conduit Selection ([4-7], only while the industrial pass is active)
		elif event.keycode == KEY_4 and study_reference_mode and reference_geometry_oval and industrial_pass_enabled:
			selected_conduit = Conduit.MAGENTA
		elif event.keycode == KEY_5 and study_reference_mode and reference_geometry_oval and industrial_pass_enabled:
			selected_conduit = Conduit.ORANGE
		elif event.keycode == KEY_6 and study_reference_mode and reference_geometry_oval and industrial_pass_enabled:
			selected_conduit = Conduit.CYAN
		elif event.keycode == KEY_7 and study_reference_mode and reference_geometry_oval and industrial_pass_enabled:
			selected_conduit = Conduit.GREEN
		# Manual Conduit Angle Nudge ([Left/Right], only while the industrial pass is active)
		elif event.keycode == KEY_LEFT and study_reference_mode and reference_geometry_oval and industrial_pass_enabled:
			conduit_angles[selected_conduit] = wrapf(conduit_angles[selected_conduit] - CONDUIT_ANGLE_STEP, -PI, PI)
			_apply_conduit_params()
		elif event.keycode == KEY_RIGHT and study_reference_mode and reference_geometry_oval and industrial_pass_enabled:
			conduit_angles[selected_conduit] = wrapf(conduit_angles[selected_conduit] + CONDUIT_ANGLE_STEP, -PI, PI)
			_apply_conduit_params()
		# Manual Conduit Width Nudge ([Up/Down], only while the industrial pass is active)
		elif event.keycode == KEY_UP and study_reference_mode and reference_geometry_oval and industrial_pass_enabled:
			conduit_widths[selected_conduit] = clampf(conduit_widths[selected_conduit] + CONDUIT_WIDTH_STEP, CONDUIT_WIDTH_MIN, CONDUIT_WIDTH_MAX)
			_apply_conduit_params()
		elif event.keycode == KEY_DOWN and study_reference_mode and reference_geometry_oval and industrial_pass_enabled:
			conduit_widths[selected_conduit] = clampf(conduit_widths[selected_conduit] - CONDUIT_WIDTH_STEP, CONDUIT_WIDTH_MIN, CONDUIT_WIDTH_MAX)
			_apply_conduit_params()
		# Print full conduit configuration to console, copy/paste-friendly ([P], only while the industrial pass is active)
		elif event.keycode == KEY_P and study_reference_mode and reference_geometry_oval and industrial_pass_enabled:
			print_conduit_config()
		# Snapshot ([R] or [Space])
		elif event.keycode == KEY_R or event.keycode == KEY_SPACE:
			print_snapshot()

const CONDUIT_ORDER: Array[Conduit] = [Conduit.MAGENTA, Conduit.ORANGE, Conduit.CYAN, Conduit.GREEN]

# Formats one conduit's LIVE angle/width (the same dictionaries pushed to the
# shader via _apply_conduit_params()) for the calibration HUD/console dump.
# Marks the currently selected conduit with a leading ">".
func _format_conduit_line(conduit: Conduit) -> String:
	var label: String = CONDUIT_PARAM_NAMES[conduit].label
	var marker: String = ">" if conduit == selected_conduit else " "
	return "%s %-7s angle: %7.3f rad   width: %.3f" % [marker, label, conduit_angles[conduit], conduit_widths[conduit]]

func _get_all_conduits_block() -> String:
	var lines: Array[String] = []
	for conduit in CONDUIT_ORDER:
		lines.append(_format_conduit_line(conduit))
	return "\n".join(lines)

# [P] console dump, copy/paste-friendly, reads the same LIVE values.
func print_conduit_config() -> void:
	print("FORTRESS_CONDUITS:")
	for conduit in CONDUIT_ORDER:
		var label: String = CONDUIT_PARAM_NAMES[conduit].label
		print("%s=%.3f,%.3f" % [label, conduit_angles[conduit], conduit_widths[conduit]])

func get_curve_mode_name() -> String:
	match curve_mode:
		CurveMode.STRAIGHT: return "STRAIGHT"
		CurveMode.LEFT: return "LEFT"
		CurveMode.RIGHT: return "RIGHT"
	return "UNKNOWN"

func get_twist_mode_name() -> String:
	match twist_mode:
		TwistMode.OFF: return "OFF"
		TwistMode.MODERATE: return "MODERATE"
		TwistMode.STRONG: return "STRONG"
	return "UNKNOWN"

func get_energy_preset_name() -> String:
	match current_energy_preset:
		EnergyPreset.SUBTLE:
			return "SUBTLE (Dark Baseline)"
		EnergyPreset.BALANCED:
			return "BALANCED (Production Target Candidate)"
		EnergyPreset.NUCLEAR:
			return "NUCLEAR (Exaggerated Upper Bound)"
	return "UNKNOWN"

func print_snapshot() -> void:
	var m = get_benchmark_metrics()
	var vsync_str = "ON" if vsync_enabled else "OFF (Uncapped)"
	print("\n========================================================")
	print("FORTRESS HULL VISUAL SPIKE SNAPSHOT (CUT 0F)")
	print("========================================================")
	print("  STEPS:             %d %s" % [m.steps, "(DEFAULT TARGET)" if m.steps == 48 else ""])
	print("  ENERGY [C]:        %s" % get_energy_preset_name())
	print("  SPEED:             %.1f u/s" % tunnel_speed)
	print("  BENDS [B]:         %s" % ("ENABLED" if bend_enabled else "DISABLED"))
	print("  TWIST [T]:         %s" % ("ENABLED" if twist_enabled else "DISABLED"))
	print("  RESOLUTION:        %dx%d" % [m.resolution.x, m.resolution.y])
	print("  VSYNC:             %s" % vsync_str)
	print("  AVG FPS:           %.2f FPS" % m.avg_fps)
	print("  AVG FRAME TIME:    %.2f ms" % m.avg_frame_ms)
	print("  FRAME TIME RANGE:  %.2f ms (Min) - %.2f ms (Max)" % [m.min_frame_ms, m.max_frame_ms])
	print("  CPU PROCESS TIME:  %.3f ms" % m.cpu_process_ms)
	print("  SHADER [G]:        %s" % ("STUDY REFERENCE (mirror-box)" if study_reference_mode else "FORTRESS HULL (canonical)"))
	if study_reference_mode:
		print("  GEOMETRY [O]:      %s" % ("OVAL" if reference_geometry_oval else "RECTANGULAR"))
		if reference_geometry_oval:
			print("  INDUSTRIAL [I]:    %s" % ("CYAN / MAGENTA / ORANGE / GREEN" if industrial_pass_enabled else "OFF"))
			if industrial_pass_enabled:
				print("  CONDUITS [4-7 Select | Arrows Position]:")
				for line in _get_all_conduits_block().split("\n"):
					print("    %s" % line)
				print("  CURVE [K]:         %s" % get_curve_mode_name())
				print("  TWIST [J]:         %s" % get_twist_mode_name())
	print("========================================================\n")

func _update_ui(delta: float) -> void:
	if not info_label:
		return
		
	var m = get_benchmark_metrics()
	var vsync_str = "ENABLED" if vsync_enabled else "DISABLED (Uncapped)"

	if study_reference_mode:
		var geometry_str = "OVAL" if reference_geometry_oval else "RECTANGULAR"
		var industrial_line = ""
		var industrial_controls = ""
		var conduit_editor_line = ""
		if reference_geometry_oval:
			var industrial_str = "CYAN / MAGENTA / ORANGE / GREEN" if industrial_pass_enabled else "OFF"
			industrial_line = "INDUSTRIAL PASS: %s  [I] Toggle\n" % industrial_str
			industrial_controls = " | [I] Industrial Pass"
			if industrial_pass_enabled:
				conduit_editor_line = "%s\n" % _get_all_conduits_block() \
					+ "[4-7] Select  |  [Left/Right] Angle  |  [Up/Down] Width  |  [P] Print Config\n" \
					+ "CURVE: %s  [K] Cycle  |  TWIST: %s  [J] Cycle\n" % [get_curve_mode_name(), get_twist_mode_name()]
				industrial_controls += " | [4-7] Select Conduit | [Arrows] Position | [P] Print | [K] Curve | [J] Twist"
		info_label.text = "STUDY REFERENCE — PORTED MIRROR-BOX SHADER (NOT PRODUCTION HULL)\n" \
			+ "======================================================================\n" \
			+ "SHADER [G]:        STUDY REFERENCE  |  VSYNC [V]: %s\n" % vsync_str \
			+ "STUDY REFERENCE GEOMETRY: %s  [O] Rectangular/Oval\n" % geometry_str \
			+ industrial_line \
			+ conduit_editor_line \
			+ "----------------------------------------------------------------------\n" \
			+ "AVG FPS:           %.1f FPS  (Sample Window: ~%d frames)\n" % [m.avg_fps, sample_count] \
			+ "AVG FRAME TIME:    %.2f ms  [Min: %.2f ms | Max: %.2f ms]\n" % [m.avg_frame_ms, m.min_frame_ms, m.max_frame_ms] \
			+ "CPU PROCESS TIME:  %.3f ms\n" % m.cpu_process_ms \
			+ "----------------------------------------------------------------------\n" \
			+ "CONTROLS: [G] Back to Fortress Hull | [O] Rectangular/Oval%s | [V] VSync | [R/Space] Snapshot" % industrial_controls
		return

	var steps_str = "%d (DEFAULT PRODUCTION TARGET)" % m.steps if m.steps == 48 else ("%d (Fallback)" % m.steps if m.steps == 32 else "%d (High Quality)" % m.steps)

	info_label.text = "FORTRESS HULL VISUAL SPIKE (CUT 0F)\n" \
		+ "======================================================================\n" \
		+ "STEPS [1-3]:       %s\n" % steps_str \
		+ "CHROME/ENERGY [C]: %s\n" % get_energy_preset_name() \
		+ "BENDS [B]:         %s  |  TWIST [T]: %s\n" % ["ENABLED" if bend_enabled else "DISABLED", "ENABLED" if twist_enabled else "DISABLED"] \
		+ "TRAVEL SPEED:      %.1f u/s (Canonical Fortress)\n" % tunnel_speed \
		+ "VSYNC [V]:         %s  |  HAZARDS [H]: %s\n" % [vsync_str, "VISIBLE" if show_hazards else "HIDDEN (Hull isolated)"] \
		+ "----------------------------------------------------------------------\n" \
		+ "AVG FPS:           %.1f FPS  (Sample Window: ~%d frames)\n" % [m.avg_fps, sample_count] \
		+ "AVG FRAME TIME:    %.2f ms  [Min: %.2f ms | Max: %.2f ms]\n" % [m.avg_frame_ms, m.min_frame_ms, m.max_frame_ms] \
		+ "CPU PROCESS TIME:  %.3f ms\n" % m.cpu_process_ms \
		+ "----------------------------------------------------------------------\n" \
		+ "CONTROLS: [1] 32 | [2] 48 (Default) | [3] 64 | [C] Cycle Subtle/Balanced/Nuclear\n" \
		+ "          [B] Bends | [T] Twist | [V] VSync | [H] Hazards | [G] Study Ref | [R/Space] Snapshot"
