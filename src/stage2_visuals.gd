extends Node
class_name Stage2Visuals

# ==============================================================================
# STAGE 2 PRODUCTION VISUALS (SKY BACKGROUND CONTROLLER)
# Compositing Architecture:
# - WorldEnvironment Sky Shader (src/stage2_sky.gdshader)
# - Pure background authority: renders strictly behind all 3D gameplay
# - Zero depth interference with player, enemies, lasers, shields, destruction FX
# - Hero Moment 1 (Stage 1 -> Stage 2) Transient Hyperspace Streaks & Emergence
# - Legacy MultiMesh physical stars render on top of Sky in true 3D space
# ==============================================================================

var sky_material: ShaderMaterial
var world_environment_ref: WorldEnvironment

var accumulated_time: float = 0.0
var is_active: bool = false
var is_stage_active: bool:
	get: return is_active
var forward_speed: float = 1.15

# Wave Transition Interpolation State (1.5s smooth transition)
const WAVE_TRANSITION_TIME: float = 1.5
const WAVE_TARGETS = [
	{ "bias": 0.25, "calm_r": 0.48, "calm_s": 0.49, "approach": 0.00 }, # W1 (FAR)
	{ "bias": -0.15, "calm_r": 0.61, "calm_s": 0.59, "approach": 0.33 }, # W2 (MID)
	{ "bias": -0.55, "calm_r": 0.74, "calm_s": 0.69, "approach": 0.66 }, # W3 (CLOSE)
	{ "bias": -1.00, "calm_r": 0.86, "calm_s": 0.79, "approach": 1.00 }, # W4 (HUGE/EDGE)
]

var wave_interp_active: bool = false
var wave_interp_timer: float = 0.0
var wave_interp_duration: float = 1.5
var wave_start_bias: float = 0.25
var wave_start_r: float = 0.48
var wave_start_s: float = 0.49
var wave_start_approach: float = 0.00

var wave_target_bias: float = 0.25
var wave_target_r: float = 0.48
var wave_target_s: float = 0.49
var wave_target_approach: float = 0.00

var current_bias: float = 0.25
var current_calm_r: float = 0.48
var current_calm_s: float = 0.49
var current_approach_progress: float = 0.0

# Authoritative Frozen Metal Candidate Profile
const CANDIDATE_PROFILE = {
	"speed": 1.15,
	"density": 1.10,
	"depth": 46.0,
	"slices": 13,
	"scale": 1.60,
	"scale_var": 0.80,
	"drift": 0.60,
	"rotation": 0.60,
	"opacity": 0.30,
	"contrast": 1.15,
	"emission": 2.50,
	"detail_scale": 2.20,
	"detail_str": 0.75,
	"deformation": 0.75,
	"calm_radius": 0.48,
	"calm_softness": 0.49,
	"peripheral": 1.45,
	"master": 1.10,
	"dark_color": Color("#070217"),
	"energy_a": Color("#731fbf"),
	"energy_b": Color("#105ba2"),
	"filament": Color("#080866"),
	"bias": 0.25,
	# Planet Defaults
	"approach_progress": 0.00,
	"planet_opacity": 1.00,
	"planet_glow": 1.40,
	"halo_intensity": 1.20,
	"halo_radius": 1.28,
	"halo_softness": 0.40,
	"edge_fade": 0.02,
	# Geological Life & Emissive Defaults
	"breath_amount": 0.12,
	"breath_speed": 0.25,
	"lava_base": 1.40,
	"lava_pulse_amount": 0.25,
	"lava_pulse_speed": 0.55,
	"lava_selectivity": 1.60
}

func _ready() -> void:
	_find_world_environment()
	_setup_sky_material()

func _find_world_environment() -> void:
	if get_parent():
		world_environment_ref = get_parent().get_node_or_null("WorldEnvironment")
	if not world_environment_ref:
		world_environment_ref = get_tree().root.find_child("WorldEnvironment", true, false)

func _setup_sky_material() -> void:
	var shader = preload("res://src/stage2_sky.gdshader")
	sky_material = ShaderMaterial.new()
	sky_material.shader = shader
	
	var planet_tex = preload("res://assets/Textures/volcanic_planet.png")
	sky_material.set_shader_parameter("planet_texture", planet_tex)
	
	forward_speed = CANDIDATE_PROFILE["speed"]
	sky_material.set_shader_parameter("forward_speed", CANDIDATE_PROFILE["speed"])
	sky_material.set_shader_parameter("cloud_density", CANDIDATE_PROFILE["density"])
	sky_material.set_shader_parameter("depth_range", CANDIDATE_PROFILE["depth"])
	sky_material.set_shader_parameter("layer_slices", CANDIDATE_PROFILE["slices"])
	sky_material.set_shader_parameter("cloud_scale", CANDIDATE_PROFILE["scale"])
	sky_material.set_shader_parameter("scale_variation", CANDIDATE_PROFILE["scale_var"])
	sky_material.set_shader_parameter("lateral_drift", CANDIDATE_PROFILE["drift"])
	sky_material.set_shader_parameter("rotation_speed", CANDIDATE_PROFILE["rotation"])
	sky_material.set_shader_parameter("cloud_opacity", CANDIDATE_PROFILE["opacity"])
	sky_material.set_shader_parameter("cloud_contrast", CANDIDATE_PROFILE["contrast"])
	sky_material.set_shader_parameter("cloud_emission", CANDIDATE_PROFILE["emission"])
	sky_material.set_shader_parameter("detail_scale", CANDIDATE_PROFILE["detail_scale"])
	sky_material.set_shader_parameter("detail_strength", CANDIDATE_PROFILE["detail_str"])
	sky_material.set_shader_parameter("deformation", CANDIDATE_PROFILE["deformation"])
	sky_material.set_shader_parameter("peripheral_intensity", CANDIDATE_PROFILE["peripheral"])
	sky_material.set_shader_parameter("master_intensity", CANDIDATE_PROFILE["master"])
	sky_material.set_shader_parameter("base_dark_color", CANDIDATE_PROFILE["dark_color"])
	sky_material.set_shader_parameter("energy_color_a", CANDIDATE_PROFILE["energy_a"])
	sky_material.set_shader_parameter("energy_color_b", CANDIDATE_PROFILE["energy_b"])
	sky_material.set_shader_parameter("filament_color", CANDIDATE_PROFILE["filament"])
	sky_material.set_shader_parameter("energy_color_bias", CANDIDATE_PROFILE["bias"])
	
	sky_material.set_shader_parameter("planet_opacity", CANDIDATE_PROFILE["planet_opacity"])
	sky_material.set_shader_parameter("planet_glow_intensity", CANDIDATE_PROFILE["planet_glow"])
	sky_material.set_shader_parameter("halo_intensity", CANDIDATE_PROFILE["halo_intensity"])
	sky_material.set_shader_parameter("halo_radius", CANDIDATE_PROFILE["halo_radius"])
	sky_material.set_shader_parameter("halo_softness", CANDIDATE_PROFILE["halo_softness"])
	sky_material.set_shader_parameter("edge_fade", CANDIDATE_PROFILE["edge_fade"])
	sky_material.set_shader_parameter("planet_breath_amount", CANDIDATE_PROFILE["breath_amount"])
	sky_material.set_shader_parameter("planet_breath_speed", CANDIDATE_PROFILE["breath_speed"])
	sky_material.set_shader_parameter("lava_emission_base", CANDIDATE_PROFILE["lava_base"])
	sky_material.set_shader_parameter("lava_pulse_amount", CANDIDATE_PROFILE["lava_pulse_amount"])
	sky_material.set_shader_parameter("lava_pulse_speed", CANDIDATE_PROFILE["lava_pulse_speed"])
	sky_material.set_shader_parameter("lava_selectivity", CANDIDATE_PROFILE["lava_selectivity"])
	
	sky_material.set_shader_parameter("transition_mix", 1.0)
	sky_material.set_shader_parameter("transition_streak", 0.0)
	sky_material.set_shader_parameter("transition_flare", 0.0)
	
	set_approach_progress(0.0)

func set_stage_active(active: bool) -> void:
	is_active = active
	if not world_environment_ref:
		_find_world_environment()
	
	if world_environment_ref and world_environment_ref.environment:
		var env = world_environment_ref.environment
		if active:
			var sky = Sky.new()
			sky.sky_material = sky_material
			sky.process_mode = Sky.PROCESS_MODE_REALTIME
			env.background_mode = Environment.BG_SKY
			env.sky = sky
			accumulated_time = 0.0
			wave_interp_active = false
			set_transition_state(1.0, 0.0, 0.0)
			set_wave(0, true)
		else:
			wave_interp_active = false
			set_transition_state(1.0, 0.0, 0.0)

func set_transition_state(mix_val: float, streak_val: float, flare_val: float) -> void:
	_set_param("transition_mix", clampf(mix_val, 0.0, 1.0))
	_set_param("transition_streak", clampf(streak_val, 0.0, 1.0))
	_set_param("transition_flare", clampf(flare_val, 0.0, 1.0))

func set_wave(wave_idx: int, immediate: bool = false) -> void:
	var idx = clampi(wave_idx, 0, 3)
	var target = WAVE_TARGETS[idx]
	
	if immediate:
		wave_interp_active = false
		current_bias = target["bias"]
		current_calm_r = target["calm_r"]
		current_calm_s = target["calm_s"]
		current_approach_progress = target["approach"]
		
		_set_param("energy_color_bias", current_bias)
		_set_param("center_calm_radius", current_calm_r)
		_set_param("center_calm_softness", current_calm_s)
		set_approach_progress(current_approach_progress)
	else:
		wave_start_bias = current_bias
		wave_start_r = current_calm_r
		wave_start_s = current_calm_s
		wave_start_approach = current_approach_progress
		
		wave_target_bias = target["bias"]
		wave_target_r = target["calm_r"]
		wave_target_s = target["calm_s"]
		wave_target_approach = target["approach"]
		
		wave_interp_timer = 0.0
		wave_interp_duration = WAVE_TRANSITION_TIME
		wave_interp_active = true

func _process(delta: float) -> void:
	if not is_active:
		return
	
	accumulated_time += delta * forward_speed
	_set_param("u_time", accumulated_time)
	
	if wave_interp_active:
		wave_interp_timer += delta
		var t = clampf(wave_interp_timer / wave_interp_duration, 0.0, 1.0)
		var smooth_t = (1.0 - cos(t * PI)) * 0.5
		
		current_bias = lerpf(wave_start_bias, wave_target_bias, smooth_t)
		current_calm_r = lerpf(wave_start_r, wave_target_r, smooth_t)
		current_calm_s = lerpf(wave_start_s, wave_target_s, smooth_t)
		current_approach_progress = lerpf(wave_start_approach, wave_target_approach, smooth_t)
		
		_set_param("energy_color_bias", current_bias)
		_set_param("center_calm_radius", current_calm_r)
		_set_param("center_calm_softness", current_calm_s)
		set_approach_progress(current_approach_progress)
		
		if t >= 1.0:
			wave_interp_active = false

func get_planet_state_at_progress(p: float) -> Dictionary:
	var progress = clampf(p, 0.0, 1.0)
	var cur_scale = lerpf(0.45, 3.20, progress * (0.4 + 0.6 * progress))
	var cur_x = lerpf(140.0, 440.0, progress)
	var cur_y = lerpf(-50.0, -140.0, progress)
	var cur_depth = lerpf(0.75, 0.15, progress)
	var cur_occ = lerpf(0.90, 0.45, progress)
	
	var uv_x = (cur_x / 324.0)
	var uv_y = (cur_y / 324.0)
	var radius_uv = (cur_scale * 360.0) / 324.0
	
	return {
		"progress": progress,
		"pixel_x": cur_x,
		"pixel_y": cur_y,
		"pixel_scale": cur_scale,
		"center_uv": Vector2(uv_x, uv_y),
		"radius_uv": radius_uv,
		"depth_split": cur_depth,
		"foreground_occlusion": cur_occ
	}

func get_effective_planet_state() -> Dictionary:
	return get_planet_state_at_progress(current_approach_progress)

func get_w4_final_planet_state() -> Dictionary:
	return get_planet_state_at_progress(1.0)

func set_approach_progress(p: float) -> void:
	var state = get_planet_state_at_progress(p)
	current_approach_progress = state["progress"]
	
	_set_param("planet_center_uv", state["center_uv"])
	_set_param("planet_radius_uv", state["radius_uv"])
	_set_param("planet_depth_split", state["depth_split"])
	_set_param("foreground_occlusion", state["foreground_occlusion"])

func _set_param(param_name: String, val: Variant) -> void:
	if sky_material:
		sky_material.set_shader_parameter(param_name, val)
