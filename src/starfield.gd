extends Node3D
class_name Starfield

# ==============================================================================
# STAGE 1 STARFIELD CONTROLLER (PRODUCTION)
# Compositing Architecture:
# - WorldEnvironment Sky Shader: Authoritative Stage 1 Interstellar Starfield
#   (Rendered natively as Godot 4 Sky background; ZERO depth/spatial interference)
# - 3D MultiMesh Starfield: Restrained Legacy Spatial Parallax Layer
# - Full Forward+ HDR Emissive and Geometry integrity strictly preserved
# ==============================================================================

# Legacy MultiMesh fields for Parallax & Stage 2/3 fallback
@export var star_count: int = 120 # Restrained density (~30% of legacy 400)
@export var base_speed: float = 14.0 # Slower speed (~35% of legacy 35.0)
@export var depth_near: float = 4.0
@export var depth_far: float = 140.0
@export var spread_x: float = 65.0
@export var spread_y: float = 40.0

var current_speed: float = 14.0
var target_speed: float = 14.0
var speed_lerp_rate: float = 3.0

var multimesh_instance: MultiMeshInstance3D
var multimesh: MultiMesh
var star_positions: PackedVector3Array
var star_velocities: PackedFloat32Array
var star_colors: PackedColorArray

# Stage 1 Sky Shader Material
var sky_material: ShaderMaterial
var world_environment_ref: WorldEnvironment

# Stage 1 Music & Shader Timing Authority
var accumulated_time: float = 0.0
var current_shader_speed: float = 1.05
var target_shader_speed: float = 1.05
var start_shader_speed: float = 1.05
var speed_transition_elapsed: float = 0.0
var is_speed_transitioning: bool = false
const SPEED_TRANSITION_DURATION: float = 1.5

# Stage 1 Music Breathing Authority (160 BPM / 1 BAR = 1.5s)
const BPM: float = 160.0
const BAR_DURATION: float = 1.50 # 4 beats at 160 BPM
const CALM_RADIUS_MIN: float = 0.74
const CALM_RADIUS_MAX: float = 1.00

# Stage 1 Authoritative Wave Speeds
const STAGE_1_WAVE_SPEEDS = {
	0: 1.05, # Wave 1
	1: 1.18, # Wave 2
	2: 1.32, # Wave 3
	3: 1.48  # Wave 4
}

# Music clock reference
var music_player_ref: AudioStreamPlayer = null
var is_stage_1_active: bool = true

func _ready() -> void:
	_find_world_environment()
	_setup_stage1_sky_shader()
	_setup_legacy_multimesh()
	set_stage_1_active(true)
	set_wave_speed_for_wave(0, true) # Immediate start at 1.05

func _find_world_environment() -> void:
	# Look for WorldEnvironment in parent arena or tree
	if get_parent():
		world_environment_ref = get_parent().get_node_or_null("WorldEnvironment")
	if not world_environment_ref:
		world_environment_ref = get_tree().root.find_child("WorldEnvironment", true, false)

func _setup_stage1_sky_shader() -> void:
	var shader = preload("res://src/stage1_starfield.gdshader")
	sky_material = ShaderMaterial.new()
	sky_material.shader = shader
	
	# Authored Profile 1 / DEF values
	sky_material.set_shader_parameter("speed", 1.05)
	sky_material.set_shader_parameter("density", 1.00)
	sky_material.set_shader_parameter("streak_length", 1.30)
	sky_material.set_shader_parameter("depth_range", 49.0)
	sky_material.set_shader_parameter("brightness", 2.65)
	sky_material.set_shader_parameter("chromatic_separation", 1.55)
	sky_material.set_shader_parameter("center_calm_radius", 0.87)
	sky_material.set_shader_parameter("center_calm_softness", 0.75)
	sky_material.set_shader_parameter("center_calm_attenuation", 0.20)
	sky_material.set_shader_parameter("peripheral_intensity", 1.55)
	sky_material.set_shader_parameter("master_intensity", 0.90)
	
	if world_environment_ref and world_environment_ref.environment:
		var env = world_environment_ref.environment
		var sky = Sky.new()
		sky.sky_material = sky_material
		sky.process_mode = Sky.PROCESS_MODE_REALTIME
		env.background_mode = Environment.BG_SKY
		env.sky = sky

func _setup_legacy_multimesh() -> void:
	current_speed = base_speed
	target_speed = base_speed
	
	multimesh_instance = MultiMeshInstance3D.new()
	multimesh_instance.name = "LegacyStarfieldMultiMesh"
	add_child(multimesh_instance)
	
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.instance_count = star_count
	
	var box = BoxMesh.new()
	box.size = Vector3(0.14, 0.14, 0.6) # Subtle, restrained star geometry
	
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	
	multimesh.mesh = box
	multimesh_instance.multimesh = multimesh
	multimesh_instance.material_override = mat
	multimesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	
	star_positions.resize(star_count)
	star_velocities.resize(star_count)
	star_colors.resize(star_count)
	
	for i in range(star_count):
		_reset_star(i, randf_range(-depth_far, -depth_near))

func _reset_star(i: int, z_pos: float) -> void:
	# Center bias avoidance: push legacy stars outward to keep combat reticle clean
	var angle = randf() * TAU
	var min_r = 8.0 # Keep inner core clean
	var max_r_x = spread_x
	var max_r_y = spread_y
	var rx = randf_range(min_r, max_r_x)
	var ry = randf_range(min_r * 0.6, max_r_y)
	var x = cos(angle) * rx
	var y = sin(angle) * ry
	
	star_positions[i] = Vector3(x, y, z_pos)
	star_velocities[i] = randf_range(0.8, 1.2)
	
	# Restrained brightness (~30% of previous standalone brightness)
	var depth_t = clampf((-z_pos) / depth_far, 0.0, 1.0)
	var brightness = lerpf(0.55, 0.18, depth_t)
	# Crisp white with subtle cool cyan variation (no harsh saturated coloring)
	var tint = Color(randf_range(0.85, 0.95), randf_range(0.92, 1.0), 1.0, 1.0) * brightness
	star_colors[i] = tint

func set_music_player(player: AudioStreamPlayer) -> void:
	music_player_ref = player

func set_stage_1_active(active: bool) -> void:
	is_stage_1_active = active
	if not world_environment_ref:
		_find_world_environment()
		
	if active:
		if world_environment_ref and world_environment_ref.environment:
			var env = world_environment_ref.environment
			var sky = Sky.new()
			sky.sky_material = sky_material
			sky.process_mode = Sky.PROCESS_MODE_REALTIME
			env.background_mode = Environment.BG_SKY
			env.sky = sky
			env.glow_enabled = true
		if multimesh_instance:
			multimesh_instance.visible = true
			set_multimesh_alpha(1.0)
		accumulated_time = 0.0
		set_wave_speed_for_wave(0, true)

func set_multimesh_visible(is_vis: bool) -> void:
	if multimesh_instance:
		multimesh_instance.visible = is_vis
		if is_vis:
			set_multimesh_alpha(1.0)

func set_multimesh_alpha(alpha: float) -> void:
	if multimesh_instance and multimesh_instance.material_override:
		var a = clampf(alpha, 0.0, 1.0)
		multimesh_instance.material_override.albedo_color = Color(a, a, a, 1.0)
		multimesh_instance.visible = (a > 0.001)

func set_wave_speed_for_wave(wave_idx: int, immediate: bool = false) -> void:
	if not STAGE_1_WAVE_SPEEDS.has(wave_idx):
		return
	var tgt = STAGE_1_WAVE_SPEEDS[wave_idx]
	if immediate:
		current_shader_speed = tgt
		target_shader_speed = tgt
		is_speed_transitioning = false
		if sky_material:
			sky_material.set_shader_parameter("speed", current_shader_speed)
	else:
		start_shader_speed = current_shader_speed
		target_shader_speed = tgt
		speed_transition_elapsed = 0.0
		is_speed_transitioning = true

# Compatibility method for Hero Moments and Stage 2/3 transitions
func set_warp_speed(speed: float, lerp_rate: float = 4.0) -> void:
	target_speed = speed
	speed_lerp_rate = lerp_rate

func _process(delta: float) -> void:
	# Always process legacy spatial MultiMesh for 3D parallax depth
	_process_legacy_multimesh(delta)
	
	if is_stage_1_active:
		_process_stage1_starfield(delta)

func _process_stage1_starfield(delta: float) -> void:
	# 1. Smooth Wave Speed Interpolation (1.5s cosine ease in-out)
	if is_speed_transitioning:
		speed_transition_elapsed += delta
		var t = clampf(speed_transition_elapsed / SPEED_TRANSITION_DURATION, 0.0, 1.0)
		var ease_t = 0.5 - 0.5 * cos(t * PI)
		current_shader_speed = lerpf(start_shader_speed, target_shader_speed, ease_t)
		if speed_transition_elapsed >= SPEED_TRANSITION_DURATION:
			current_shader_speed = target_shader_speed
			is_speed_transitioning = false
		if sky_material:
			sky_material.set_shader_parameter("speed", current_shader_speed)
	
	# 2. Accumulate visual shader time
	accumulated_time += delta * current_shader_speed
	if sky_material:
		sky_material.set_shader_parameter("u_time", accumulated_time)
	
	# 3. Music Clock Synchronization (160 BPM, 1 BAR = 1.5s)
	var playback_time: float = 0.0
	if music_player_ref and music_player_ref.playing:
		playback_time = music_player_ref.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
		playback_time = maxf(0.0, playback_time)
	elif music_player_ref and music_player_ref.stream_paused:
		playback_time = music_player_ref.get_playback_position()
	
	var phase = fmod(playback_time, BAR_DURATION) / BAR_DURATION
	var sine_mod = (1.0 - cos(phase * TAU)) * 0.5
	var modulated_radius = lerpf(CALM_RADIUS_MIN, CALM_RADIUS_MAX, sine_mod)
	
	if sky_material:
		sky_material.set_shader_parameter("center_calm_radius", modulated_radius)

func _process_legacy_multimesh(delta: float) -> void:
	current_speed = lerpf(current_speed, target_speed, speed_lerp_rate * delta)
	var stretch = clampf(current_speed / base_speed, 1.0, 4.0)
	var speed_ratio = current_speed / base_speed
	
	for i in range(star_count):
		var pos = star_positions[i]
		pos.z += current_speed * star_velocities[i] * delta
		
		if pos.z > 14.0:
			_reset_star(i, -depth_far)
			pos = star_positions[i]
		else:
			star_positions[i] = pos
		
		var t = Transform3D()
		t = t.scaled(Vector3(1.0, 1.0, stretch * star_velocities[i]))
		t.origin = pos
		multimesh.set_instance_transform(i, t)
		
		if speed_ratio > 1.5:
			multimesh.set_instance_color(i, star_colors[i] * (1.0 + (speed_ratio - 1.0) * 0.4))
		else:
			multimesh.set_instance_color(i, star_colors[i])
