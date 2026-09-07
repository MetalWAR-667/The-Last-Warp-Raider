@tool
extends Node3D
class_name Stage2DistortedApproachBG

# ==============================================================================
# STAGE 2 — DISTORTED APPROACH (SPACE BEGINS TO BREAK)
# Space itself physically deforms: 3-layer starfield curves into gravitational
# vortices, volumetric filaments stretch along the forward axis, looming volcanic planet
# approaches and is passed at high intensity.
# ==============================================================================

@export_range(0.0, 1.0) var master_intensity: float = 0.5:
	set(val):
		master_intensity = val
		_apply_intensity()

@export_range(0.0, 2.0) var distortion_strength: float = 0.95

@export var is_paused: bool = false

# Starfield Layers
var multimesh_near: MultiMeshInstance3D
var multimesh_mid: MultiMeshInstance3D
var multimesh_far: MultiMeshInstance3D

const COUNT_NEAR = 380
const COUNT_MID = 550
const COUNT_FAR = 400

var near_base_positions: PackedVector3Array
var near_speeds: PackedFloat32Array
var near_phases: PackedFloat32Array

var mid_base_positions: PackedVector3Array
var mid_speeds: PackedFloat32Array
var mid_phases: PackedFloat32Array

var far_base_positions: PackedVector3Array
var far_speeds: PackedFloat32Array
var far_phases: PackedFloat32Array

# Shear & Distortion Quad
var shear_quad: MeshInstance3D
var shear_mat: ShaderMaterial

# Volcanic Looming Planet
var planet_root: Node3D
var planet_mesh: MeshInstance3D
var planet_mat: ShaderMaterial

var current_time: float = 0.0

func _ready() -> void:
	_build_shear_quad()
	_build_distorted_starfields()
	_build_looming_planet()
	_apply_intensity()

func _build_shear_quad() -> void:
	shear_quad = MeshInstance3D.new()
	shear_quad.name = "GravitationalShearQuad"
	
	var quad = QuadMesh.new()
	quad.size = Vector2(240.0, 160.0)
	shear_quad.mesh = quad
	shear_quad.position = Vector3(0.0, 0.0, -170.0)
	
	shear_mat = ShaderMaterial.new()
	shear_mat.shader = preload("res://art_tests/stage2_space_break.gdshader")
	shear_quad.material_override = shear_mat
	add_child(shear_quad)

func _build_distorted_starfields() -> void:
	# 1. Near Distorted Layer
	multimesh_near = _create_star_layer("Starfield_Near_Distorted", COUNT_NEAR, Vector3(0.25, 0.25, 2.2), Color(1.8, 1.2, 2.4, 1.0))
	near_base_positions.resize(COUNT_NEAR)
	near_speeds.resize(COUNT_NEAR)
	near_phases.resize(COUNT_NEAR)
	for i in range(COUNT_NEAR):
		_reset_near_star(i, randf_range(-90.0, 10.0))
	
	# 2. Mid Distorted Layer
	multimesh_mid = _create_star_layer("Starfield_Mid_Distorted", COUNT_MID, Vector3(0.2, 0.2, 1.4), Color(1.0, 1.4, 2.2, 1.0))
	mid_base_positions.resize(COUNT_MID)
	mid_speeds.resize(COUNT_MID)
	mid_phases.resize(COUNT_MID)
	for i in range(COUNT_MID):
		_reset_mid_star(i, randf_range(-160.0, 0.0))
	
	# 3. Far Distorted Layer
	multimesh_far = _create_star_layer("Starfield_Far_Distorted", COUNT_FAR, Vector3(0.14, 0.14, 0.6), Color(0.6, 0.4, 1.2, 0.8))
	far_base_positions.resize(COUNT_FAR)
	far_speeds.resize(COUNT_FAR)
	far_phases.resize(COUNT_FAR)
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
	near_base_positions[i] = Vector3(randf_range(-50.0, 50.0), randf_range(-32.0, 32.0), z_pos)
	near_speeds[i] = randf_range(1.2, 1.8)
	near_phases[i] = randf_range(0.0, TAU)

func _reset_mid_star(i: int, z_pos: float) -> void:
	mid_base_positions[i] = Vector3(randf_range(-75.0, 75.0), randf_range(-48.0, 48.0), z_pos)
	mid_speeds[i] = randf_range(0.9, 1.35)
	mid_phases[i] = randf_range(0.0, TAU)

func _reset_far_star(i: int, z_pos: float) -> void:
	far_base_positions[i] = Vector3(randf_range(-100.0, 100.0), randf_range(-65.0, 65.0), z_pos)
	far_speeds[i] = randf_range(0.4, 0.7)
	far_phases[i] = randf_range(0.0, TAU)

func _build_looming_planet() -> void:
	planet_root = Node3D.new()
	planet_root.name = "LoomingVolcanicPlanetRoot"
	planet_root.position = Vector3(26.0, 14.0, -75.0)
	add_child(planet_root)
	
	planet_mesh = MeshInstance3D.new()
	planet_mesh.name = "PlanetQuad"
	
	var quad = QuadMesh.new()
	quad.size = Vector2(48.0, 48.0) # Enormous destination looming
	planet_mesh.mesh = quad
	
	planet_mat = ShaderMaterial.new()
	planet_mat.shader = preload("res://art_tests/stage_volcanic_planet.gdshader")
	
	var tex = load("res://assets/Textures/volcanic_planet.png") as Texture2D
	if tex:
		planet_mat.set_shader_parameter("planet_texture", tex)
	
	planet_mat.set_shader_parameter("rim_intensity", 3.8)
	planet_mat.set_shader_parameter("lava_boost", 2.2)
	planet_mat.set_shader_parameter("atmo_rim_color", Color(0.3, 1.2, 2.4, 1.0))
	
	planet_mesh.material_override = planet_mat
	planet_root.add_child(planet_mesh)

func _apply_intensity() -> void:
	distortion_strength = lerpf(0.5, 1.6, master_intensity)
	
	if shear_mat:
		shear_mat.set_shader_parameter("intensity", lerpf(0.55, 1.35, master_intensity))
		shear_mat.set_shader_parameter("distortion_amount", distortion_strength)
		shear_mat.set_shader_parameter("time_scale", lerpf(0.5, 1.4, master_intensity))
	
	if planet_root:
		# Planet progression: begins enormous in upper right, at high intensity rushes past camera into positive Z
		var p_scale = lerpf(1.2, 2.2, master_intensity)
		planet_root.scale = Vector3.ONE * p_scale
		# As intensity reaches 1.0, planet flies past the camera (exiting behind player into warp)
		var p_z = lerpf(-75.0, -25.0, master_intensity)
		var p_x = lerpf(26.0, 36.0, master_intensity)
		var p_y = lerpf(14.0, 20.0, master_intensity)
		planet_root.position = Vector3(p_x, p_y, p_z)
	
	if planet_mat:
		planet_mat.set_shader_parameter("rim_intensity", lerpf(2.8, 5.2, master_intensity))
		planet_mat.set_shader_parameter("lava_boost", lerpf(1.6, 3.0, master_intensity))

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
	if near_base_positions.size() < COUNT_NEAR or multimesh_near == null:
		return
	current_time += delta
	
	var base_v = lerpf(60.0, 130.0, master_intensity)
	var vortex_target = planet_root.position if planet_root else Vector3(26.0, 14.0, -75.0)
	
	# 1. Update Near Stars (Violent curved trajectories passing camera)
	var speed_near = base_v * 1.85
	var stretch_near = clampf(speed_near / 40.0, 1.5, 9.0)
	for i in range(COUNT_NEAR):
		var base_pos = near_base_positions[i]
		base_pos.z += speed_near * near_speeds[i] * delta
		if base_pos.z > 14.0:
			_reset_near_star(i, -90.0)
			base_pos = near_base_positions[i]
		else:
			near_base_positions[i] = base_pos
		
		# Curved mathematical trajectory
		var bend_x = sin(base_pos.z * 0.045 + current_time * 2.8 + near_phases[i]) * 6.5 * distortion_strength
		var bend_y = cos(base_pos.z * 0.04 + current_time * 2.2 + near_phases[i]) * 5.0 * distortion_strength
		
		# Gravitational pull vector towards looming planet
		var to_vortex = vortex_target - base_pos
		var v_dist = max(to_vortex.length(), 20.0)
		var pull = to_vortex.normalized() * (180.0 / v_dist) * distortion_strength
		
		var effective_pos = base_pos + Vector3(bend_x + pull.x, bend_y + pull.y, 0.0)
		
		var t = Transform3D().scaled(Vector3(1.0, 1.0, stretch_near * near_speeds[i]))
		var tangent_angle = atan2(bend_y, bend_x) * 0.22
		t = t.rotated(Vector3(0, 0, 1), tangent_angle)
		t.origin = effective_pos
		multimesh_near.multimesh.set_instance_transform(i, t)
	
	# 2. Update Mid Stars
	var speed_mid = base_v * 1.0
	var stretch_mid = clampf(speed_mid / 40.0, 1.2, 5.5)
	for i in range(COUNT_MID):
		var base_pos = mid_base_positions[i]
		base_pos.z += speed_mid * mid_speeds[i] * delta
		if base_pos.z > 10.0:
			_reset_mid_star(i, -160.0)
			base_pos = mid_base_positions[i]
		else:
			mid_base_positions[i] = base_pos
		
		var bend_x = sin(base_pos.z * 0.035 + current_time * 2.0 + mid_phases[i]) * 4.5 * distortion_strength
		var bend_y = cos(base_pos.z * 0.03 + current_time * 1.6 + mid_phases[i]) * 3.5 * distortion_strength
		var effective_pos = base_pos + Vector3(bend_x, bend_y, 0.0)
		
		var t = Transform3D().scaled(Vector3(1.0, 1.0, stretch_mid * mid_speeds[i]))
		t.origin = effective_pos
		multimesh_mid.multimesh.set_instance_transform(i, t)
	
	# 3. Update Far Stars
	var speed_far = base_v * 0.45
	for i in range(COUNT_FAR):
		var base_pos = far_base_positions[i]
		base_pos.z += speed_far * far_speeds[i] * delta
		if base_pos.z > -30.0:
			_reset_far_star(i, -220.0)
			base_pos = far_base_positions[i]
		else:
			far_base_positions[i] = base_pos
		
		var bend_x = sin(base_pos.z * 0.02 + current_time * 1.2) * 2.5 * distortion_strength
		var effective_pos = base_pos + Vector3(bend_x, 0.0, 0.0)
		
		var t = Transform3D().scaled(Vector3(1.0, 1.0, 1.4 * far_speeds[i]))
		t.origin = effective_pos
		multimesh_far.multimesh.set_instance_transform(i, t)
