extends Node3D
class_name Starfield

@export var star_count: int = 400
@export var base_speed: float = 35.0
@export var depth_near: float = 2.0
@export var depth_far: float = 160.0
@export var spread_x: float = 65.0
@export var spread_y: float = 40.0

var current_speed: float = 35.0
var target_speed: float = 35.0
var speed_lerp_rate: float = 4.0

var multimesh_instance: MultiMeshInstance3D
var multimesh: MultiMesh

# Star data arrays for continuous fast streaming
var star_positions: PackedVector3Array
var star_velocities: PackedFloat32Array
var star_colors: PackedColorArray

# Environmental color palettes for transitions
var color_deep_space = Color(0.65, 0.85, 1.0, 1.0)
var color_warp_hyper = Color(0.2, 0.9, 1.0, 1.0)

func _ready() -> void:
	current_speed = base_speed
	target_speed = base_speed
	
	multimesh_instance = MultiMeshInstance3D.new()
	add_child(multimesh_instance)
	
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.instance_count = star_count
	
	# Mesh: Box elongated along Z for streaking
	var box = BoxMesh.new()
	box.size = Vector3(0.2, 0.2, 1.0)
	
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	
	multimesh.mesh = box
	multimesh_instance.multimesh = multimesh
	multimesh_instance.material_override = mat
	
	# Initialize star particles
	star_positions.resize(star_count)
	star_velocities.resize(star_count)
	star_colors.resize(star_count)
	
	for i in range(star_count):
		_reset_star(i, randf_range(-depth_far, -depth_near))

func _reset_star(i: int, z_pos: float) -> void:
	var x = randf_range(-spread_x, spread_x)
	var y = randf_range(-spread_y, spread_y)
	star_positions[i] = Vector3(x, y, z_pos)
	star_velocities[i] = randf_range(0.7, 1.3)
	
	# Depth / brightness variation with cool electric tones
	var depth_t = clampf((-z_pos) / depth_far, 0.0, 1.0)
	var brightness = lerpf(1.5, 0.4, depth_t)
	var tint = Color(randf_range(0.4, 0.8), randf_range(0.7, 1.0), randf_range(0.9, 1.0), 1.0) * brightness
	star_colors[i] = tint

func set_warp_speed(speed: float, lerp_rate: float = 4.0) -> void:
	target_speed = speed
	speed_lerp_rate = lerp_rate

func _process(delta: float) -> void:
	current_speed = lerpf(current_speed, target_speed, speed_lerp_rate * delta)
	
	# Dynamic stretch factor based on speed for forward speed sensation
	var stretch = clampf(current_speed / base_speed, 1.0, 8.0)
	var speed_ratio = current_speed / base_speed
	
	for i in range(star_count):
		var pos = star_positions[i]
		pos.z += current_speed * star_velocities[i] * delta
		
		# Star passed behind camera
		if pos.z > 14.0:
			_reset_star(i, -depth_far)
			pos = star_positions[i]
		else:
			star_positions[i] = pos
		
		# Build transform with Z stretch
		var t = Transform3D()
		t = t.scaled(Vector3(1.0, 1.0, stretch * star_velocities[i]))
		t.origin = pos
		multimesh.set_instance_transform(i, t)
		
		# Reactive star color intensity when accelerating
		if speed_ratio > 1.5:
			multimesh.set_instance_color(i, star_colors[i] * (1.0 + (speed_ratio - 1.0) * 0.4))
		else:
			multimesh.set_instance_color(i, star_colors[i])
