@tool
extends Node3D
class_name StingerMeshVisual

# ==============================================================================
# VISUAL LAB 02 — STINGER VECTOR-BODY PROTOTYPE
# Archetype: STINGER (Red / Persistent Ranged Pressure Anchor)
# Silhouette: Heavy, symmetrical anchor. Compact central core + twin dominant lateral outrigger frames.
# Homage: Broad compositional echo of small core + dominant lateral frames (original geometry).
#
# Aesthetic Rule: DARK MASS + CONTROLLED VECTOR LIGHT
# ==============================================================================

@export_group("Inspection Controls")
@export var auto_rotate: bool = true:
	set(val):
		auto_rotate = val
		set_process(auto_rotate)
@export_range(0.0, 5.0, 0.1) var rotation_speed_y: float = 0.5
@export_range(0.0, 5.0, 0.1) var rotation_speed_x: float = 0.2
@export_range(0.0, 5.0, 0.1) var rotation_speed_z: float = 0.1

@export_group("Body Material")
@export var body_color: Color = Color(0.03, 0.035, 0.045, 1.0):
	set(val):
		body_color = val
		_update_materials()
@export_range(0.0, 1.0, 0.05) var body_metallic: float = 0.2:
	set(val):
		body_metallic = val
		_update_materials()
@export_range(0.0, 1.0, 0.05) var body_roughness: float = 0.45:
	set(val):
		body_roughness = val
		_update_materials()

@export_group("Vector Emission Accents")
@export var emission_color: Color = Color(1.0, 0.15, 0.15, 1.0):
	set(val):
		emission_color = val
		_update_materials()
@export_range(0.0, 10.0, 0.2) var emission_energy_multiplier: float = 3.5:
	set(val):
		emission_energy_multiplier = val
		_update_materials()

@export_group("Structural Wire / Contour Accents")
@export var wire_emission_color: Color = Color(1.0, 0.3, 0.3, 1.0):
	set(val):
		wire_emission_color = val
		_update_materials()
@export_range(0.0, 10.0, 0.2) var wire_energy_multiplier: float = 4.5:
	set(val):
		wire_energy_multiplier = val
		_update_materials()

var body_mat: StandardMaterial3D = null
var emission_mat: StandardMaterial3D = null
var wire_mat: StandardMaterial3D = null

var body_mesh_inst: MeshInstance3D = null
var emission_mesh_inst: MeshInstance3D = null
var wire_mesh_inst: MeshInstance3D = null

func _ready() -> void:
	_setup_materials()
	_build_geometry()
	if not Engine.is_editor_hint():
		set_process(auto_rotate)

func _process(delta: float) -> void:
	if auto_rotate:
		rotate_y(rotation_speed_y * delta)
		rotate_x(rotation_speed_x * delta)
		rotate_z(rotation_speed_z * delta)

func _setup_materials() -> void:
	if body_mat == null:
		body_mat = StandardMaterial3D.new()
	body_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	body_mat.cull_mode = BaseMaterial3D.CULL_BACK
	body_mat.albedo_color = body_color
	body_mat.metallic = body_metallic
	body_mat.roughness = body_roughness
	
	if emission_mat == null:
		emission_mat = StandardMaterial3D.new()
	emission_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	emission_mat.cull_mode = BaseMaterial3D.CULL_BACK
	emission_mat.albedo_color = body_color
	emission_mat.emission_enabled = true
	emission_mat.emission = emission_color
	emission_mat.emission_energy_multiplier = emission_energy_multiplier
	
	if wire_mat == null:
		wire_mat = StandardMaterial3D.new()
	wire_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wire_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	wire_mat.albedo_color = wire_emission_color * wire_energy_multiplier

func _update_materials() -> void:
	_setup_materials()
	if body_mesh_inst:
		body_mesh_inst.material_override = body_mat
	if emission_mesh_inst:
		emission_mesh_inst.material_override = emission_mat
	if wire_mesh_inst:
		wire_mesh_inst.material_override = wire_mat

var current_glow_attenuation: float = 1.0
var current_wire_energy: float = 4.5

func set_rayfan_visual_state(panel_attenuation: float, wire_energy: float, wire_color_override = null) -> void:
	current_glow_attenuation = clampf(panel_attenuation, 0.0, 1.0)
	current_wire_energy = clampf(wire_energy, 1.0, 4.5)
	emission_energy_multiplier = 3.5 * current_glow_attenuation
	wire_energy_multiplier = current_wire_energy
	# RAY-FAN CORRECTIVE MICRO-CUT: optional TARGET_VISION contact color.
	# wire_emission_color (the authored archetype hue) is never mutated, so
	# passing null always restores the exact original color automatically.
	var base_wire_color: Color = wire_color_override if wire_color_override != null else wire_emission_color
	if wire_mat:
		wire_mat.albedo_color = base_wire_color * wire_energy_multiplier
	if emission_mat:
		emission_mat.emission_energy_multiplier = emission_energy_multiplier
	if wire_mesh_inst and wire_mesh_inst.material_override == wire_mat:
		wire_mesh_inst.material_override = wire_mat

func set_glow_attenuation(factor: float) -> void:
	set_rayfan_visual_state(factor, 1.0 + (4.5 - 1.0) * factor)

func apply_material_override(mat: Material) -> void:
	if body_mesh_inst:
		body_mesh_inst.material_override = mat
	if emission_mesh_inst:
		emission_mesh_inst.material_override = mat
	if wire_mesh_inst:
		wire_mesh_inst.material_override = mat

func restore_normal_materials() -> void:
	if body_mesh_inst:
		body_mesh_inst.material_override = body_mat
	if emission_mesh_inst:
		emission_mesh_inst.material_override = emission_mat
	if wire_mesh_inst:
		wire_mesh_inst.material_override = wire_mat

func _build_geometry() -> void:
	for child in get_children():
		if child.is_in_group("stinger_geo"):
			child.queue_free()
	
	# ==========================================================================
	# 1. 3D VOLUMETRIC BODY MESH (Central Octahedral Pod + Lateral Pylon Struts)
	# ==========================================================================
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	
	# Central Fuselage Pod (Faceted Diamond Core)
	var c_fwd = Vector3(0.0, 0.0, -1.2)
	var c_aft = Vector3(0.0, 0.0, 1.0)
	var c_top = Vector3(0.0, 0.7, 0.0)
	var c_bot = Vector3(0.0, -0.7, 0.0)
	var c_left = Vector3(-0.8, 0.0, 0.0)
	var c_right = Vector3(0.8, 0.0, 0.0)
	
	# Core Facets (8 Triangles forming faceted diamond pod)
	_add_tri(st, c_fwd, c_top, c_left)
	_add_tri(st, c_fwd, c_right, c_top)
	_add_tri(st, c_fwd, c_left, c_bot)
	_add_tri(st, c_fwd, c_bot, c_right)
	_add_tri(st, c_aft, c_left, c_top)
	_add_tri(st, c_aft, c_top, c_right)
	_add_tri(st, c_aft, c_bot, c_left)
	_add_tri(st, c_aft, c_right, c_bot)
	
	# Heavy Lateral Structural Wing Pylons (Horizontal bridge spars)
	var p_L_outer = Vector3(-2.2, 0.0, 0.0)
	var p_R_outer = Vector3(2.2, 0.0, 0.0)
	
	# Left Lateral Wing-Blade Frame Nodes (Hexagonal / Diamond Brackets)
	var L_top = Vector3(-2.2, 1.8, 0.1)
	var L_bot = Vector3(-2.2, -1.8, 0.1)
	var L_fwd = Vector3(-2.2, 0.0, -1.3)
	var L_aft = Vector3(-2.2, 0.0, 1.1)
	var L_mid = Vector3(-2.2, 0.0, 0.0)
	
	# Right Lateral Wing-Blade Frame Nodes
	var R_top = Vector3(2.2, 1.8, 0.1)
	var R_bot = Vector3(2.2, -1.8, 0.1)
	var R_fwd = Vector3(2.2, 0.0, -1.3)
	var R_aft = Vector3(2.2, 0.0, 1.1)
	var R_mid = Vector3(2.2, 0.0, 0.0)
	
	# Left Lateral Facets (Faceted outrigger shields)
	_add_tri(st, L_fwd, L_top, L_mid)
	_add_tri(st, L_mid, L_top, L_aft)
	_add_tri(st, L_fwd, L_mid, L_bot)
	_add_tri(st, L_mid, L_aft, L_bot)
	
	# Right Lateral Facets
	_add_tri(st, R_fwd, R_mid, R_top)
	_add_tri(st, R_mid, R_aft, R_top)
	_add_tri(st, R_fwd, R_bot, R_mid)
	_add_tri(st, R_mid, R_bot, R_aft)
	
	st.generate_normals()
	var body_mesh = st.commit()
	
	body_mesh_inst = MeshInstance3D.new()
	body_mesh_inst.name = "BodyMesh"
	body_mesh_inst.mesh = body_mesh
	body_mesh_inst.material_override = body_mat
	body_mesh_inst.add_to_group("stinger_geo")
	add_child(body_mesh_inst)
	
	# ==========================================================================
	# 2. CONTROLLED VECTOR EMISSION PANELS (Sensory Ocular Core + Pylon Emitters)
	# ==========================================================================
	var st_em = SurfaceTool.new()
	st_em.begin(Mesh.PRIMITIVE_TRIANGLES)
	
	# Front Ocular Heavy Pressure Inset (Aggressive red optical diamond)
	var eye_fwd = Vector3(0.0, 0.0, -1.22)
	var eye_top = Vector3(0.0, 0.35, -0.6)
	var eye_bot = Vector3(0.0, -0.35, -0.6)
	var eye_L = Vector3(-0.4, 0.0, -0.6)
	var eye_R = Vector3(0.4, 0.0, -0.6)
	_add_tri(st_em, eye_fwd, eye_top, eye_L)
	_add_tri(st_em, eye_fwd, eye_R, eye_top)
	_add_tri(st_em, eye_fwd, eye_L, eye_bot)
	_add_tri(st_em, eye_fwd, eye_bot, eye_R)
	
	# Aft Heavy Thruster Core
	var thr_aft = Vector3(0.0, 0.0, 1.02)
	var thr_top = Vector3(0.0, 0.3, 0.5)
	var thr_bot = Vector3(0.0, -0.3, 0.5)
	var thr_L = Vector3(-0.35, 0.0, 0.5)
	var thr_R = Vector3(0.35, 0.0, 0.5)
	_add_tri(st_em, thr_aft, thr_L, thr_top)
	_add_tri(st_em, thr_aft, thr_top, thr_R)
	_add_tri(st_em, thr_aft, thr_bot, thr_L)
	_add_tri(st_em, thr_aft, thr_R, thr_bot)
	
	st_em.generate_normals()
	var emission_mesh = st_em.commit()
	
	emission_mesh_inst = MeshInstance3D.new()
	emission_mesh_inst.name = "EmissionPanels"
	emission_mesh_inst.mesh = emission_mesh
	emission_mesh_inst.material_override = emission_mat
	emission_mesh_inst.add_to_group("stinger_geo")
	add_child(emission_mesh_inst)
	
	# ==========================================================================
	# 3. HIGH-IMPACT STRUCTURAL WIRE / CONTOURS (Red Energy Outriggers)
	# ==========================================================================
	var st_w = SurfaceTool.new()
	st_w.begin(Mesh.PRIMITIVE_LINES)
	
	# Central Core Structural Vectors
	_add_line(st_w, c_fwd, c_top)
	_add_line(st_w, c_fwd, c_bot)
	_add_line(st_w, c_fwd, c_left)
	_add_line(st_w, c_fwd, c_right)
	_add_line(st_w, c_top, c_left)
	_add_line(st_w, c_top, c_right)
	_add_line(st_w, c_bot, c_left)
	_add_line(st_w, c_bot, c_right)
	_add_line(st_w, c_aft, c_top)
	_add_line(st_w, c_aft, c_bot)
	
	# Pylon Spar Connections
	_add_line(st_w, c_left, L_mid)
	_add_line(st_w, c_right, R_mid)
	
	# Left Lateral Outer Frame Contours
	_add_line(st_w, L_fwd, L_top)
	_add_line(st_w, L_top, L_aft)
	_add_line(st_w, L_aft, L_bot)
	_add_line(st_w, L_bot, L_fwd)
	_add_line(st_w, L_top, L_bot)
	_add_line(st_w, L_fwd, L_aft)
	
	# Right Lateral Outer Frame Contours
	_add_line(st_w, R_fwd, R_top)
	_add_line(st_w, R_top, R_aft)
	_add_line(st_w, R_aft, R_bot)
	_add_line(st_w, R_bot, R_fwd)
	_add_line(st_w, R_top, R_bot)
	_add_line(st_w, R_fwd, R_aft)
	
	var wire_mesh = st_w.commit()
	
	wire_mesh_inst = MeshInstance3D.new()
	wire_mesh_inst.name = "VectorContours"
	wire_mesh_inst.mesh = wire_mesh
	wire_mesh_inst.material_override = wire_mat
	wire_mesh_inst.add_to_group("stinger_geo")
	add_child(wire_mesh_inst)

func _add_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

func _add_line(st: SurfaceTool, a: Vector3, b: Vector3) -> void:
	st.add_vertex(a)
	st.add_vertex(b)
