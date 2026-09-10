extends CanvasLayer
class_name Stage3Visuals

# ==============================================================================
# STAGE 3 PRODUCTION VISUALS CONTROLLER (DIRECT LAB REPLACEMENT)
# Architecture:
# - Layer: CanvasLayer (layer = -10, strictly behind all 3D gameplay and HUD)
# - Primary Medium: Fullscreen ColorRect using exact Screen-Space Lab Shader
#   (res://art_tests/stage3_metal_shader.gdshader)
# - PRE-W1 Motion Handoff: Smooth 1.8s transition from PRE-W1 vortex + soft starfield
#   speed (25.0 -> fade) into frozen W1 authority.
# - Secondary Depth Structures: REMOVED (STRUCTURES_COUNT = 0)
# - Flow Particles: Disabled / Not part of active production composition
# - Legacy Starfield: Soft fade during PRE-W1; completely disabled for W1-W4
# - Forward+ Glow: Primary WorldEnvironment background_mode set to BG_CANVAS
# - Wave-driven smooth approach progression (W1 -> W4)
# ==============================================================================

@onready var shader_rect: ColorRect = $ShaderRect

var vortex_material: ShaderMaterial
var world_environment_ref: WorldEnvironment = null
var starfield_ref: Starfield = null

var is_active: bool = false
var is_stage_active: bool:
	get: return is_active
var elapsed_time: float = 0.0

# Authoritative Approved Vortex Profile Constants (Validated Lab Profile)
const VORTEX_OPACITY: float = 0.70
const BODY_OPACITY: float = 1.40
const RING_OPACITY: float = 0.95
const SPARK_OPACITY: float = 1.00
const RING_INTENSITY: float = 2.40

const PLANET_INSIDE_BRIGHTNESS: float = 0.40
const PLANET_INSIDE_OPACITY: float = 0.15
const VORTEX_OVER_PLANET: float = 1.10

const APPROACH_DURATION: float = 1.75
const PRE_W1_DURATION: float = 1.75
const STRUCTURES_COUNT: int = 0

# PRE-W1 Candidate Vortex Profile
const PRE_W1_VORTEX = {
	"speed": 0.25,
	"swirl": 1.20,
	"ring_radius": 0.74,
	"lens_distortion": 0.010
}

# Empty array preserved for property reflection / compatibility
var structure_meshes: Array[MeshInstance3D] = []

# Wave Progression Configurations (Screen-Space Lab Coordinate Domain)
# Stage 2 W4 handoff baseline: planet_scale = 1.778, planet_uv_x = 0.679, planet_uv_y = -0.216
var WAVE_CONFIGS = [
	# W1: Exact Stage 2 W4 Handoff
	{
		"speed": 0.55,
		"swirl": 2.20,
		"ring_radius": 0.65,
		"lens_distortion": 0.030,
		"planet_scale": 1.778,
		"planet_uv_x": 0.679,
		"planet_uv_y": -0.216
	},
	# W2: Approaching even closer
	{
		"speed": 0.85,
		"swirl": 3.00,
		"ring_radius": 0.60,
		"lens_distortion": 0.050,
		"planet_scale": 2.150,
		"planet_uv_x": 0.520,
		"planet_uv_y": -0.160
	},
	# W3: Substantially closer / Massive
	{
		"speed": 1.25,
		"swirl": 4.10,
		"ring_radius": 0.52,
		"lens_distortion": 0.080,
		"planet_scale": 2.650,
		"planet_uv_x": 0.350,
		"planet_uv_y": -0.100
	},
	# W4: Enormous / Arrival imminent
	{
		"speed": 1.75,
		"swirl": 5.40,
		"ring_radius": 0.45,
		"lens_distortion": 0.120,
		"planet_scale": 3.200,
		"planet_uv_x": 0.150,
		"planet_uv_y": -0.040
	}
]

# PRE-W1 Transition State
var pre_w1_active: bool = false
var pre_w1_timer: float = 0.0
var pre_w1_duration: float = 1.80

# Wave Transition Interpolation State
var current_wave_idx: int = 0
var wave_interp_active: bool = false
var wave_interp_timer: float = 0.0
var wave_interp_duration: float = 1.80

var wave_start_scale: float = 1.778
var wave_start_uv_x: float = 0.679
var wave_start_uv_y: float = -0.216
var wave_start_speed: float = 0.55
var wave_start_swirl: float = 2.20
var wave_start_ring_r: float = 0.65
var wave_start_distortion: float = 0.030

var wave_target_scale: float = 1.778
var wave_target_uv_x: float = 0.679
var wave_target_uv_y: float = -0.216
var wave_target_speed: float = 0.55
var wave_target_swirl: float = 2.20
var wave_target_ring_r: float = 0.65
var wave_target_distortion: float = 0.030

var current_scale: float = 1.778
var current_uv_x: float = 0.679
var current_uv_y: float = -0.216
var current_speed: float = 0.55
var current_swirl: float = 2.20
var current_ring_r: float = 0.65
var current_distortion: float = 0.030

func _ready() -> void:
	layer = -10
	_find_world_environment()
	_find_starfield()
	_setup_materials()
	set_stage_active(false)

func _find_world_environment() -> void:
	if is_instance_valid(world_environment_ref):
		return
	if get_parent():
		world_environment_ref = get_parent().get_node_or_null("WorldEnvironment")
	if not world_environment_ref and is_inside_tree():
		world_environment_ref = get_tree().root.find_child("WorldEnvironment", true, false)

func _find_starfield() -> void:
	if is_instance_valid(starfield_ref):
		return
	if get_parent():
		starfield_ref = get_parent().get_node_or_null("Starfield")
	if not starfield_ref and is_inside_tree():
		starfield_ref = get_tree().root.find_child("Starfield", true, false)

func _setup_materials() -> void:
	if not shader_rect:
		shader_rect = get_node_or_null("ShaderRect")
	if shader_rect:
		vortex_material = shader_rect.material as ShaderMaterial
	if not vortex_material:
		var v_shader = preload("res://art_tests/stage3_metal_shader.gdshader")
		vortex_material = ShaderMaterial.new()
		vortex_material.shader = v_shader
		if shader_rect:
			shader_rect.material = vortex_material
	
	var planet_tex = preload("res://assets/Textures/volcanic_planet.png")
	if vortex_material:
		vortex_material.set_shader_parameter("planet_texture", planet_tex)
		vortex_material.set_shader_parameter("vortex_opacity", VORTEX_OPACITY)
		vortex_material.set_shader_parameter("body_opacity", BODY_OPACITY)
		vortex_material.set_shader_parameter("ring_opacity", RING_OPACITY)
		vortex_material.set_shader_parameter("spark_opacity", SPARK_OPACITY)
		vortex_material.set_shader_parameter("ring_intensity", RING_INTENSITY)
		vortex_material.set_shader_parameter("planet_inside_brightness", PLANET_INSIDE_BRIGHTNESS)
		vortex_material.set_shader_parameter("planet_inside_opacity", PLANET_INSIDE_OPACITY)
		vortex_material.set_shader_parameter("vortex_over_planet", VORTEX_OVER_PLANET)
		vortex_material.set_shader_parameter("planet_lava_emissive_factor", current_planet_lava_emissive_factor)
		vortex_material.set_shader_parameter("planet_lava_albedo_heat_factor", current_planet_lava_albedo_heat_factor)
		vortex_material.set_shader_parameter("planet_atmosphere_emissive_factor", current_planet_atmosphere_emissive_factor)

var current_planet_lava_emissive_factor: float = 1.0
var current_planet_lava_albedo_heat_factor: float = 1.0
var current_planet_atmosphere_emissive_factor: float = 1.0

func set_planet_lava_emissive_factor(factor: float) -> void:
	current_planet_lava_emissive_factor = clampf(factor, 0.0, 1.0)
	if vortex_material:
		vortex_material.set_shader_parameter("planet_lava_emissive_factor", current_planet_lava_emissive_factor)

func set_planet_lava_albedo_heat_factor(factor: float) -> void:
	current_planet_lava_albedo_heat_factor = clampf(factor, 0.0, 1.0)
	if vortex_material:
		vortex_material.set_shader_parameter("planet_lava_albedo_heat_factor", current_planet_lava_albedo_heat_factor)

func set_planet_atmosphere_emissive_factor(factor: float) -> void:
	current_planet_atmosphere_emissive_factor = clampf(factor, 0.0, 1.0)
	if vortex_material:
		vortex_material.set_shader_parameter("planet_atmosphere_emissive_factor", current_planet_atmosphere_emissive_factor)

func set_planet_emissive_factor(factor: float) -> void:
	set_planet_lava_emissive_factor(factor)
	set_planet_lava_albedo_heat_factor(factor)
	set_planet_atmosphere_emissive_factor(factor)

# Ensures the primary 3D WorldEnvironment uses BG_CANVAS so this CanvasLayer
# becomes the true background (clean Forward+ glow over the vortex). Split
# out from set_stage_active() so the Hero Moment 2 warp formation transition
# can activate/preview this vortex as a foreground overlay first (Stage 2's
# sky stays authoritative) and take over the real background exactly once,
# later, without re-triggering the PRE-W1 vortex interpolation a second time.
func apply_background_takeover() -> void:
	_find_world_environment()
	if world_environment_ref and world_environment_ref.environment:
		var env = world_environment_ref.environment
		env.background_mode = Environment.BG_CANVAS
		env.sky = null
		env.glow_enabled = true

func set_stage_active(active: bool, affect_background: bool = true) -> void:
	is_active = active
	visible = active

	if active:
		elapsed_time = 0.0
		_resolve_handoff_from_stage2()
		_find_world_environment()
		_find_starfield()

		# HERO MOMENT 2 CUT: affect_background=false lets the warp formation
		# transition activate/preview this vortex as a foreground overlay
		# while Stage 2's own sky background stays authoritative underneath.
		# The real Stage 3 handoff calls apply_background_takeover() once,
		# separately, when the transition aperture reaches full coverage.
		if affect_background:
			apply_background_takeover()

		if vortex_material:
			vortex_material.set_shader_parameter("planet_lava_emissive_factor", current_planet_lava_emissive_factor)
			vortex_material.set_shader_parameter("planet_lava_albedo_heat_factor", current_planet_lava_albedo_heat_factor)
			vortex_material.set_shader_parameter("planet_atmosphere_emissive_factor", current_planet_atmosphere_emissive_factor)
		
		_start_pre_w1_handoff()
	else:
		pre_w1_active = false
		wave_interp_active = false

func _start_pre_w1_handoff() -> void:
	current_wave_idx = 0
	wave_interp_active = false
	
	# Initial PRE-W1 Vortex candidate parameters
	current_speed = PRE_W1_VORTEX["speed"]
	current_swirl = PRE_W1_VORTEX["swirl"]
	current_ring_r = PRE_W1_VORTEX["ring_radius"]
	current_distortion = PRE_W1_VORTEX["lens_distortion"]
	
	# Planet remains strictly at inherited handoff state (zero displacement or pop)
	current_scale = WAVE_CONFIGS[0]["planet_scale"]
	current_uv_x = WAVE_CONFIGS[0]["planet_uv_x"]
	current_uv_y = WAVE_CONFIGS[0]["planet_uv_y"]
	
	_apply_vortex_parameters()
	
	pre_w1_timer = 0.0
	pre_w1_duration = PRE_W1_DURATION
	pre_w1_active = true
	
	# Temporary physical starfield forward motion (25.0 units/s)
	_find_starfield()
	if is_instance_valid(starfield_ref):
		starfield_ref.set_multimesh_visible(true)
		starfield_ref.set_multimesh_alpha(1.0)
		starfield_ref.set_warp_speed(25.0, 4.0)

func _resolve_handoff_from_stage2() -> void:
	var s2_vis: Stage2Visuals = null
	if get_parent():
		s2_vis = get_parent().get_node_or_null("Stage2Visuals")
	if not s2_vis and is_inside_tree():
		s2_vis = get_tree().root.find_child("Stage2Visuals", true, false)
		
	if s2_vis and s2_vis.has_method("get_w4_final_planet_state"):
		var final_s2 = s2_vis.get_w4_final_planet_state()
		var center_uv: Vector2 = final_s2["center_uv"] if final_s2.has("center_uv") else Vector2(1.358, -0.432)
		var radius_uv: float = final_s2["radius_uv"] if final_s2.has("radius_uv") else 3.556
		
		# Stage 2 Sky shader UV domain: center_uv in [-1, 1], radius_uv = (cur_scale * 360)/324
		# Stage 3 Screen shader UV domain: (FRAGCOORD.xy - 0.5*res)/res.y = 0.5 * Stage 2 UV
		# Apparent on-screen size and position match:
		var stage3_scale = radius_uv * 0.5
		var stage3_uv_x = center_uv.x * 0.5
		var stage3_uv_y = center_uv.y * 0.5
		
		WAVE_CONFIGS[0]["planet_scale"] = clampf(stage3_scale, 1.50, 2.00)
		WAVE_CONFIGS[0]["planet_uv_x"] = clampf(stage3_uv_x, 0.60, 0.75)
		WAVE_CONFIGS[0]["planet_uv_y"] = clampf(stage3_uv_y, -0.25, -0.15)

func set_wave(wave_idx: int, immediate: bool = false) -> void:
	var idx = clampi(wave_idx, 0, 3)
	current_wave_idx = idx
	var target = WAVE_CONFIGS[idx]
	
	if idx > 0 and pre_w1_active:
		pre_w1_active = false
		if is_instance_valid(starfield_ref):
			starfield_ref.set_multimesh_alpha(0.0)
			starfield_ref.set_multimesh_visible(false)
	
	if immediate:
		pre_w1_active = false
		wave_interp_active = false
		current_scale = target["planet_scale"]
		current_uv_x = target["planet_uv_x"]
		current_uv_y = target["planet_uv_y"]
		current_speed = target["speed"]
		current_swirl = target["swirl"]
		current_ring_r = target["ring_radius"]
		current_distortion = target["lens_distortion"]
		
		_apply_vortex_parameters()
		
		if idx == 0 and is_instance_valid(starfield_ref):
			starfield_ref.set_multimesh_alpha(0.0)
			starfield_ref.set_multimesh_visible(false)
	else:
		if idx == 0:
			# Re-trigger PRE-W1 handoff when wave 0 is requested
			_start_pre_w1_handoff()
			return
			
		wave_start_scale = current_scale
		wave_start_uv_x = current_uv_x
		wave_start_uv_y = current_uv_y
		wave_start_speed = current_speed
		wave_start_swirl = current_swirl
		wave_start_ring_r = current_ring_r
		wave_start_distortion = current_distortion
		
		wave_target_scale = target["planet_scale"]
		wave_target_uv_x = target["planet_uv_x"]
		wave_target_uv_y = target["planet_uv_y"]
		wave_target_speed = target["speed"]
		wave_target_swirl = target["swirl"]
		wave_target_ring_r = target["ring_radius"]
		wave_target_distortion = target["lens_distortion"]
		
		wave_interp_timer = 0.0
		wave_interp_duration = APPROACH_DURATION
		wave_interp_active = true

func _apply_vortex_parameters() -> void:
	if not vortex_material:
		return
	vortex_material.set_shader_parameter("planet_center_uv", Vector2(current_uv_x, current_uv_y))
	vortex_material.set_shader_parameter("planet_radius_uv", current_scale)
	vortex_material.set_shader_parameter("speed", current_speed)
	vortex_material.set_shader_parameter("swirl", current_swirl)
	vortex_material.set_shader_parameter("ring_radius", current_ring_r)
	vortex_material.set_shader_parameter("lens_distortion_strength", current_distortion)

func _process(delta: float) -> void:
	if not is_active:
		return
		
	elapsed_time += delta
	
	if vortex_material:
		vortex_material.set_shader_parameter("u_time", elapsed_time)
		
	if pre_w1_active:
		pre_w1_timer += delta
		var p = clampf(pre_w1_timer / maxf(pre_w1_duration, 0.001), 0.0, 1.0)
		var smooth_p = (1.0 - cos(p * PI)) * 0.5
		
		current_speed = lerpf(PRE_W1_VORTEX["speed"], WAVE_CONFIGS[0]["speed"], smooth_p)
		current_swirl = lerpf(PRE_W1_VORTEX["swirl"], WAVE_CONFIGS[0]["swirl"], smooth_p)
		current_ring_r = lerpf(PRE_W1_VORTEX["ring_radius"], WAVE_CONFIGS[0]["ring_radius"], smooth_p)
		current_distortion = lerpf(PRE_W1_VORTEX["lens_distortion"], WAVE_CONFIGS[0]["lens_distortion"], smooth_p)
		
		_apply_vortex_parameters()
		
		if is_instance_valid(starfield_ref):
			starfield_ref.set_multimesh_alpha(1.0 - smooth_p)
			
		if p >= 1.0:
			pre_w1_active = false
			current_speed = WAVE_CONFIGS[0]["speed"]
			current_swirl = WAVE_CONFIGS[0]["swirl"]
			current_ring_r = WAVE_CONFIGS[0]["ring_radius"]
			current_distortion = WAVE_CONFIGS[0]["lens_distortion"]
			_apply_vortex_parameters()
			if is_instance_valid(starfield_ref):
				starfield_ref.set_multimesh_alpha(0.0)
				starfield_ref.set_multimesh_visible(false)
		
	elif wave_interp_active:
		wave_interp_timer += delta
		var t = clampf(wave_interp_timer / maxf(wave_interp_duration, 0.001), 0.0, 1.0)
		var smooth_t = (1.0 - cos(t * PI)) * 0.5
		
		current_scale = lerpf(wave_start_scale, wave_target_scale, smooth_t)
		current_uv_x = lerpf(wave_start_uv_x, wave_target_uv_x, smooth_t)
		current_uv_y = lerpf(wave_start_uv_y, wave_target_uv_y, smooth_t)
		current_speed = lerpf(wave_start_speed, wave_target_speed, smooth_t)
		current_swirl = lerpf(wave_start_swirl, wave_target_swirl, smooth_t)
		current_ring_r = lerpf(wave_start_ring_r, wave_target_ring_r, smooth_t)
		current_distortion = lerpf(wave_start_distortion, wave_target_distortion, smooth_t)
		
		_apply_vortex_parameters()
		
		if t >= 1.0:
			wave_interp_active = false
