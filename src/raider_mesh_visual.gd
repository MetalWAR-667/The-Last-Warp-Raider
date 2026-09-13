@tool
extends Node3D
class_name RaiderMeshVisual

# ==============================================================================
# VISUAL LAB 02 — RAIDER VECTOR-BODY PROTOTYPE
# Archetype: RAIDER (Green / Fast Transient Curved Harassment Target)
# Silhouette: Narrow, fast wedge/diamond core + 4 aggressive forward-swept energy blades/forks.
# Homage: "TIE Interceptor de Hacendado" (broad composition of 4 forward-pointing limbs; original geometry).
#
# Aesthetic Rule: DARK MASS + CONTROLLED VECTOR LIGHT
# ==============================================================================

@export_group("Inspection Controls")
@export var auto_rotate: bool = true:
	set(val):
		auto_rotate = val
		set_process(auto_rotate)
@export_range(0.0, 5.0, 0.1) var rotation_speed_y: float = 0.7
@export_range(0.0, 5.0, 0.1) var rotation_speed_x: float = 0.3
@export_range(0.0, 5.0, 0.1) var rotation_speed_z: float = 0.2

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
@export var emission_color: Color = Color(0.1, 1.0, 0.3, 1.0):
	set(val):
		emission_color = val
		_update_materials()
@export_range(0.0, 10.0, 0.2) var emission_energy_multiplier: float = 3.5:
	set(val):
		emission_energy_multiplier = val
		_update_materials()

@export_group("Structural Wire / Contour Accents")
@export var wire_emission_color: Color = Color(0.3, 1.0, 0.5, 1.0):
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
		if child.is_in_group("raider_geo"):
			child.queue_free()
	
	# ==========================================================================
	# 1. 3D VOLUMETRIC BODY MESH (Small Diamond Fuselage + 4 Angled Pylon Roots)
	# ==========================================================================
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	
	# Compact Elongated Wedge/Diamond Core
	var c_nose = Vector3(0.0, 0.0, -1.8)
	var c_rear = Vector3(0.0, 0.0, 1.2)
	var c_top = Vector3(0.0, 0.45, 0.1)
	var c_bot = Vector3(0.0, -0.45, 0.1)
	var c_L = Vector3(-0.6, 0.0, 0.2)
	var c_R = Vector3(0.6, 0.0, 0.2)
	
	# Fuselage Facets
	_add_tri(st, c_nose, c_top, c_L)
	_add_tri(st, c_nose, c_R, c_top)
	_add_tri(st, c_nose, c_L, c_bot)
	_add_tri(st, c_nose, c_bot, c_R)
	_add_tri(st, c_rear, c_L, c_top)
	_add_tri(st, c_rear, c_top, c_R)
	_add_tri(st, c_rear, c_bot, c_L)
	_add_tri(st, c_rear, c_R, c_bot)
	
	# 4 Forward-Swept Blade Tip Positions (Top-Left, Bottom-Left, Top-Right, Bottom-Right)
	var tip_TL = Vector3(-1.8, 1.3, -1.2)
	var tip_BL = Vector3(-1.8, -1.3, -1.2)
	var tip_TR = Vector3(1.8, 1.3, -1.2)
	var tip_BR = Vector3(1.8, -1.3, -1.2)
	
	# Blade Aft Roots
	var root_TL = Vector3(-1.4, 0.9, 0.9)
	var root_BL = Vector3(-1.4, -0.9, 0.9)
	var root_TR = Vector3(1.4, 0.9, 0.9)
	var root_BR = Vector3(1.4, -0.9, 0.9)
	
	# Blade Facets (4 aggressive forward darting knife fins)
	_add_tri(st, c_L, tip_TL, root_TL)
	_add_tri(st, c_L, root_BL, tip_BL)
	_add_tri(st, c_R, root_TR, tip_TR)
	_add_tri(st, c_R, tip_BR, root_BR)
	
	st.generate_normals()
	var body_mesh = st.commit()
	
	body_mesh_inst = MeshInstance3D.new()
	body_mesh_inst.name = "BodyMesh"
	body_mesh_inst.mesh = body_mesh
	body_mesh_inst.material_override = body_mat
	body_mesh_inst.add_to_group("raider_geo")
	add_child(body_mesh_inst)
	
	# ==========================================================================
	# 2. CONTROLLED VECTOR EMISSION PANELS (Dual Green Thruster Nozzles + Fore Strakes)
	# ==========================================================================
	var st_em = SurfaceTool.new()
	st_em.begin(Mesh.PRIMITIVE_TRIANGLES)
	
	# Aft Twin Nozzles
	var e_L1 = Vector3(-0.35, 0.15, 1.15)
	var e_L2 = Vector3(-0.08, 0.15, 1.15)
	var e_L3 = Vector3(-0.08, -0.15, 1.15)
	var e_L4 = Vector3(-0.35, -0.15, 1.15)
	_add_quad(st_em, e_L1, e_L2, e_L3, e_L4)
	
	var e_R1 = Vector3(0.08, 0.15, 1.15)
	var e_R2 = Vector3(0.35, 0.15, 1.15)
	var e_R3 = Vector3(0.35, -0.15, 1.15)
	var e_R4 = Vector3(0.08, -0.15, 1.15)
	_add_quad(st_em, e_R1, e_R2, e_R3, e_R4)
	
	# Green Nose Lance Accent
	var n_fwd = Vector3(0.0, 0.0, -1.82)
	var n_top = Vector3(0.0, 0.15, -1.2)
	var n_bot = Vector3(0.0, -0.15, -1.2)
	var n_L = Vector3(-0.15, 0.0, -1.2)
	var n_R = Vector3(0.15, 0.0, -1.2)
	_add_tri(st_em, n_fwd, n_top, n_L)
	_add_tri(st_em, n_fwd, n_R, n_top)
	_add_tri(st_em, n_fwd, n_L, n_bot)
	_add_tri(st_em, n_fwd, n_bot, n_R)
	
	st_em.generate_normals()
	var emission_mesh = st_em.commit()
	
	emission_mesh_inst = MeshInstance3D.new()
	emission_mesh_inst.name = "EmissionPanels"
	emission_mesh_inst.mesh = emission_mesh
	emission_mesh_inst.material_override = emission_mat
	emission_mesh_inst.add_to_group("raider_geo")
	add_child(emission_mesh_inst)
	
	# ==========================================================================
	# 3. HIGH-IMPACT STRUCTURAL WIRE / CONTOURS (4 Aggressive Green Energy Prongs)
	# ==========================================================================
	var st_w = SurfaceTool.new()
	st_w.begin(Mesh.PRIMITIVE_LINES)
	
	# Fuselage Spine Lines
	_add_line(st_w, c_nose, c_top)
	_add_line(st_w, c_top, c_rear)
	_add_line(st_w, c_nose, c_bot)
	_add_line(st_w, c_bot, c_rear)
	_add_line(st_w, c_nose, c_L)
	_add_line(st_w, c_nose, c_R)
	_add_line(st_w, c_L, c_rear)
	_add_line(st_w, c_R, c_rear)
	
	# 4 Pylon Connections & Forward Knife Edges
	_add_line(st_w, c_L, tip_TL)
	_add_line(st_w, tip_TL, root_TL)
	_add_line(st_w, root_TL, c_L)
	
	_add_line(st_w, c_L, tip_BL)
	_add_line(st_w, tip_BL, root_BL)
	_add_line(st_w, root_BL, c_L)
	
	_add_line(st_w, c_R, tip_TR)
	_add_line(st_w, tip_TR, root_TR)
	_add_line(st_w, root_TR, c_R)
	
	_add_line(st_w, c_R, tip_BR)
	_add_line(st_w, tip_BR, root_BR)
	_add_line(st_w, root_BR, c_R)
	
	var wire_mesh = st_w.commit()
	
	wire_mesh_inst = MeshInstance3D.new()
	wire_mesh_inst.name = "VectorContours"
	wire_mesh_inst.mesh = wire_mesh
	wire_mesh_inst.material_override = wire_mat
	wire_mesh_inst.add_to_group("raider_geo")
	add_child(wire_mesh_inst)

func _add_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

func _add_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)
	st.add_vertex(a)
	st.add_vertex(c)
	st.add_vertex(d)

func _add_line(st: SurfaceTool, a: Vector3, b: Vector3) -> void:
	st.add_vertex(a)
	st.add_vertex(b)
