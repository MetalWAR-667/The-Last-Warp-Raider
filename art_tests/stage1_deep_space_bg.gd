@tool
extends Node3D
class_name Stage1DeepSpaceBG

# ==============================================================================
# STAGE 1 — GIVE BACK MY BEER (FORWARD DEPTH REBUILD)
# Three-layer forward starfield (Near/Mid/Far) + 3 volumetric depth cloud planes
# + Volcanic destination planet impostor with atmospheric glow.
# ==============================================================================

@export_range(0.0, 1.0) var master_intensity: float = 0.5:
	set(val):
		master_intensity = val
		_apply_intensity()

@export var is_paused: bool = false

# Starfield Layers
var multimesh_near: MultiMeshInstance3D
var multimesh_mid: MultiMeshInstance3D
var multimesh_far: MultiMeshInstance3D

const COUNT_NEAR = 350
const COUNT_MID = 550
const COUNT_FAR = 400

var near_positions: PackedVector3Array
var near_speeds: PackedFloat32Array
var near_colors: PackedColorArray

var mid_positions: PackedVector3Array
var mid_speeds: PackedFloat32Array
var mid_colors: PackedColorArray

var far_positions: PackedVector3Array
var far_speeds: PackedFloat32Array
var far_colors: PackedColorArray

# Volumetric Depth Slices (Far, Mid, Near)
var cloud_planes: Array[MeshInstance3D] = []
var cloud_mats: Array[ShaderMaterial] = []
var cloud_depths: Array[float] = [-50.0, -105.0, -165.0]

# Volcanic Destination Planet
var planet_root: Node3D
var planet_mesh: MeshInstance3D
var planet_mat: ShaderMaterial

var current_time: float = 0.0

func _ready() -> void:
	_build_starfields()
	_build_volumetric_cloud_slices()
	_build_volcanic_planet()
	_apply_intensity()

func _build_starfields() -> void:
	# 1. NEAR LAYER (Fast, bold streaks rushing past the camera)
	multimesh_near = _create_star_layer("Starfield_Near", COUNT_NEAR, Vector3(0.24, 0.24, 1.8), Color(1.5, 1.8, 2.4, 1.0))
	near_positions.resize(COUNT_NEAR)
	near_speeds.resize(COUNT_NEAR)
	near_colors.resize(COUNT_NEAR)
	for i in range(COUNT_NEAR):
		_reset_near_star(i, randf_range(-90.0, 10.0))
	
	# 2. MID LAYER (Volumetric body)
	multimesh_mid = _create_star_layer("Starfield_Mid", COUNT_MID, Vector3(0.18, 0.18, 1.0), Color(0.8, 1.2, 1.8, 1.0))
	mid_positions.resize(COUNT_MID)
	mid_speeds.resize(COUNT_MID)
	mid_colors.resize(COUNT_MID)
	for i in range(COUNT_MID):
		_reset_mid_star(i, randf_range(-160.0, 0.0))
	
	# 3. FAR LAYER (Distant infinite cosmic field)
	multimesh_far = _create_star_layer("Starfield_Far", COUNT_FAR, Vector3(0.12, 0.12, 0.4), Color(0.4, 0.6, 1.0, 0.7))
	far_positions.resize(COUNT_FAR)
	far_speeds.resize(COUNT_FAR)
	far_colors.resize(COUNT_FAR)
	for i in range(COUNT_FAR):
		_reset_far_star(i, randf_range(-220.0, -40.0))

func _create_star_layer(p_name: String, p_count: int, p_box_size: Vector3, p_color: Color) -> MultiMeshInstance3D:
	var inst = MultiMeshInstance3D.new()
	inst.name = p_name
	add_child(inst)
	
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.instance_count = p_count
	
	var box = BoxMesh.new()
	box.size = p_box_size
	
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = p_color
	
	mm.mesh = box
	inst.multimesh = mm
	inst.material_override = mat
	return inst

func _reset_near_star(i: int, z_pos: float) -> void:
	near_positions[i] = Vector3(randf_range(-45.0, 45.0), randf_range(-28.0, 28.0), z_pos)
	near_speeds[i] = randf_range(1.1, 1.6)
	var brightness = randf_range(1.6, 2.5)
	near_colors[i] = Color(randf_range(0.7, 1.0), randf_range(0.85, 1.0), 1.0, 1.0) * brightness

func _reset_mid_star(i: int, z_pos: float) -> void:
	mid_positions[i] = Vector3(randf_range(-70.0, 70.0), randf_range(-44.0, 44.0), z_pos)
	mid_speeds[i] = randf_range(0.8, 1.2)
	var brightness = randf_range(0.9, 1.6)
	mid_colors[i] = Color(randf_range(0.5, 0.8), randf_range(0.75, 1.0), randf_range(0.9, 1.1), 1.0) * brightness

func _reset_far_star(i: int, z_pos: float) -> void:
	far_positions[i] = Vector3(randf_range(-95.0, 95.0), randf_range(-60.0, 60.0), z_pos)
	far_speeds[i] = randf_range(0.3, 0.6)
	var brightness = randf_range(0.35, 0.8)
	far_colors[i] = Color(randf_range(0.3, 0.6), randf_range(0.5, 0.8), randf_range(0.8, 1.0), 1.0) * brightness

func _build_volumetric_cloud_slices() -> void:
	var shader = preload("res://art_tests/stage1_cosmic_depth.gdshader")
	var sizes = [Vector2(120.0, 80.0), Vector2(180.0, 120.0), Vector2(250.0, 160.0)]
	var tints = [
		Color(0.04, 0.09, 0.25, 1.0),
		Color(0.08, 0.05, 0.22, 1.0),
		Color(0.02, 0.04, 0.12, 1.0)
	]
	
	for i in range(3):
		var mesh_inst = MeshInstance3D.new()
		mesh_inst.name = "CloudSlice_%d" % i
		
		var quad = QuadMesh.new()
		quad.size = sizes[i]
		mesh_inst.mesh = quad
		mesh_inst.position = Vector3(0.0, 0.0, cloud_depths[i])
		
		var mat = ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("color_primary", tints[i])
		mat.set_shader_parameter("intensity", 0.45 + i * 0.1)
		mat.set_shader_parameter("time_scale", 0.15 + i * 0.08)
		mesh_inst.material_override = mat
		
		add_child(mesh_inst)
		cloud_planes.append(mesh_inst)
		cloud_mats.append(mat)

func _build_volcanic_planet() -> void:
	planet_root = Node3D.new()
	planet_root.name = "VolcanicPlanetRoot"
	planet_root.position = Vector3(18.0, 10.0, -135.0)
	add_child(planet_root)
	
	planet_mesh = MeshInstance3D.new()
	planet_mesh.name = "PlanetQuad"
	
	var quad = QuadMesh.new()
	quad.size = Vector2(24.0, 24.0)
	planet_mesh.mesh = quad
	
	planet_mat = ShaderMaterial.new()
	planet_mat.shader = preload("res://art_tests/stage_volcanic_planet.gdshader")
	
	var tex = load("res://assets/Textures/volcanic_planet.png") as Texture2D
	if tex:
		planet_mat.set_shader_parameter("planet_texture", tex)
	
	planet_mesh.material_override = planet_mat
	planet_root.add_child(planet_mesh)

func _apply_intensity() -> void:
	# Velocity escalation across intensity
	var base_v = lerpf(35.0, 75.0, master_intensity)
	
	for i in range(cloud_mats.size()):
		var mat = cloud_mats[i]
		mat.set_shader_parameter("intensity", lerpf(0.35, 0.75, master_intensity) * (0.8 + i * 0.2))
		mat.set_shader_parameter("time_scale", lerpf(0.12, 0.4, master_intensity))
	
	if planet_root:
		# Planet grows and moves closer as intensity advances
		var p_scale = lerpf(1.0, 1.6, master_intensity)
		planet_root.scale = Vector3.ONE * p_scale
		var p_z = lerpf(-135.0, -105.0, master_intensity)
		var p_x = lerpf(18.0, 20.0, master_intensity)
		var p_y = lerpf(10.0, 11.5, master_intensity)
		planet_root.position = Vector3(p_x, p_y, p_z)
	
	if planet_mat:
		planet_mat.set_shader_parameter("rim_intensity", lerpf(1.8, 3.2, master_intensity))
		planet_mat.set_shader_parameter("lava_boost", lerpf(1.0, 2.4, master_intensity))

func reset_state() -> void:
	current_time = 0.0
	for i in range(COUNT_NEAR):
		_reset_near_star(i, randf_range(-90.0, 10.0))
	for i in range(COUNT_MID):
		_reset_mid_star(i, randf_range(-160.0, 0.0))
	for i in range(COUNT_FAR):
		_reset_far_star(i, randf_range(-220.0, -40.0))
	_apply_intensity()

func _process(delta: float) -> void:
	if is_paused:
		return
	if near_positions.size() < COUNT_NEAR or multimesh_near == null:
		return
	current_time += delta
	
	var base_v = lerpf(35.0, 75.0, master_intensity)
	
	# 1. Update Near Stars (Fastest stream, fly past camera into Z > 14)
	var speed_near = base_v * 1.85
	var stretch_near = clampf(speed_near / 35.0, 1.2, 7.5)
	for i in range(COUNT_NEAR):
		var pos = near_positions[i]
		pos.z += speed_near * near_speeds[i] * delta
		if pos.z > 14.0:
			_reset_near_star(i, -90.0)
			pos = near_positions[i]
		else:
			near_positions[i] = pos
		
		var t = Transform3D().scaled(Vector3(1.0, 1.0, stretch_near * near_speeds[i]))
		t.origin = pos
		multimesh_near.multimesh.set_instance_transform(i, t)
	
	# 2. Update Mid Stars
	var speed_mid = base_v * 1.0
	var stretch_mid = clampf(speed_mid / 35.0, 1.0, 4.5)
	for i in range(COUNT_MID):
		var pos = mid_positions[i]
		pos.z += speed_mid * mid_speeds[i] * delta
		if pos.z > 10.0:
			_reset_mid_star(i, -160.0)
			pos = mid_positions[i]
		else:
			mid_positions[i] = pos
		
		var t = Transform3D().scaled(Vector3(1.0, 1.0, stretch_mid * mid_speeds[i]))
		t.origin = pos
		multimesh_mid.multimesh.set_instance_transform(i, t)
	
	# 3. Update Far Stars (Slow distant drift)
	var speed_far = base_v * 0.35
	for i in range(COUNT_FAR):
		var pos = far_positions[i]
		pos.z += speed_far * far_speeds[i] * delta
		if pos.z > -30.0:
			_reset_far_star(i, -220.0)
			pos = far_positions[i]
		else:
			far_positions[i] = pos
		
		var t = Transform3D().scaled(Vector3(1.0, 1.0, 1.2 * far_speeds[i]))
		t.origin = pos
		multimesh_far.multimesh.set_instance_transform(i, t)
	
	# Volumetric cloud planes slow drift in parallax
	for i in range(cloud_planes.size()):
		var plane = cloud_planes[i]
		var drift_x = sin(current_time * 0.2 + i) * 1.8
		var drift_y = cos(current_time * 0.15 + i * 1.5) * 1.2
		plane.position.x = drift_x
		plane.position.y = drift_y
