@tool
extends Node3D
class_name RammerMeshVisual

# ==============================================================================
# VISUAL LAB 02 — RAMMER VECTOR-BODY PROTOTYPE
# Archetype: RAMMER (Orange / Direct Collision & Kamikaze Dive Threat)
# Silhouette: Arcade Missile. Dominant needle nose, elongated dart body, heavy rear booster.
# Concept: "Go forward very fast and ruin somebody's day."
#
# Aesthetic Rule: DARK MASS + CONTROLLED VECTOR LIGHT
# ==============================================================================

@export_group("Inspection Controls")
@export var auto_rotate: bool = true:
	set(val):
		auto_rotate = val
		set_process(auto_rotate)
@export_range(0.0, 5.0, 0.1) var rotation_speed_y: float = 0.6
@export_range(0.0, 5.0, 0.1) var rotation_speed_x: float = 0.25
@export_range(0.0, 5.0, 0.1) var rotation_speed_z: float = 0.15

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
@export var emission_color: Color = Color(1.0, 0.55, 0.05, 1.0):
	set(val):
		emission_color = val
		_update_materials()
@export_range(0.0, 10.0, 0.2) var emission_energy_multiplier: float = 4.0:
	set(val):
		emission_energy_multiplier = val
		_update_materials()

@export_group("Structural Wire / Contour Accents")
@export var wire_emission_color: Color = Color(1.0, 0.7, 0.15, 1.0):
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
	emission_energy_multiplier = 4.0 * current_glow_attenuation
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
		if child.is_in_group("rammer_geo"):
			child.queue_free()
	
	# ==========================================================================
	# 1. 3D VOLUMETRIC BODY MESH (Long Missile Cone + 4 Cruciform Dart Stabilizers)
	# ==========================================================================
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	
	# Long Penetrating Dart Body
	var tip = Vector3(0.0, 0.0, -3.2)            # Sharp pointed nose spear
	var m_fwd_top = Vector3(0.0, 0.35, -1.0)
	var m_fwd_bot = Vector3(0.0, -0.35, -1.0)
	var m_fwd_L = Vector3(-0.35, 0.0, -1.0)
	var m_fwd_R = Vector3(0.35, 0.0, -1.0)
	
	var m_aft_top = Vector3(0.0, 0.5, 1.4)
	var m_aft_bot = Vector3(0.0, -0.5, 1.4)
	var m_aft_L = Vector3(-0.5, 0.0, 1.4)
	var m_aft_R = Vector3(0.5, 0.0, 1.4)
	
	# Fore Penetrator Cone (4 Triangles)
	_add_tri(st, tip, m_fwd_top, m_fwd_L)
	_add_tri(st, tip, m_fwd_R, m_fwd_top)
	_add_tri(st, tip, m_fwd_L, m_fwd_bot)
	_add_tri(st, tip, m_fwd_bot, m_fwd_R)
	
	# Main Fuselage Shaft (4 Quads = 8 Triangles)
	_add_quad(st, m_fwd_top, m_aft_top, m_aft_L, m_fwd_L)
	_add_quad(st, m_fwd_R, m_aft_R, m_aft_top, m_fwd_top)
	_add_quad(st, m_fwd_bot, m_aft_bot, m_aft_R, m_fwd_R)
	_add_quad(st, m_fwd_L, m_aft_L, m_aft_bot, m_fwd_bot)
	
	# Cruciform Tail Dart Fins (Top, Bottom, Left, Right)
	var fin_top = Vector3(0.0, 1.3, 1.5)
	var fin_bot = Vector3(0.0, -1.3, 1.5)
	var fin_L = Vector3(-1.3, 0.0, 1.5)
	var fin_R = Vector3(1.3, 0.0, 1.5)
	
	var fin_root_fwd_top = Vector3(0.0, 0.4, 0.4)
	var fin_root_fwd_bot = Vector3(0.0, -0.4, 0.4)
	var fin_root_fwd_L = Vector3(-0.4, 0.0, 0.4)
	var fin_root_fwd_R = Vector3(0.4, 0.0, 0.4)
	
	# Fin Triangles
	_add_tri(st, fin_root_fwd_top, fin_top, m_aft_top)
	_add_tri(st, fin_root_fwd_bot, m_aft_bot, fin_bot)
	_add_tri(st, fin_root_fwd_L, m_aft_L, fin_L)
	_add_tri(st, fin_root_fwd_R, fin_R, m_aft_R)
	
	st.generate_normals()
	var body_mesh = st.commit()
	
	body_mesh_inst = MeshInstance3D.new()
	body_mesh_inst.name = "BodyMesh"
	body_mesh_inst.mesh = body_mesh
	body_mesh_inst.material_override = body_mat
	body_mesh_inst.add_to_group("rammer_geo")
	add_child(body_mesh_inst)
	
	# ==========================================================================
	# 2. CONTROLLED VECTOR EMISSION PANELS (Massive Rear Booster Core + Ram Apex)
	# ==========================================================================
	var st_em = SurfaceTool.new()
	st_em.begin(Mesh.PRIMITIVE_TRIANGLES)
	
	# Massive Orange Rocket Exhaust Nozzle
	var exh_TL = Vector3(-0.38, 0.38, 1.42)
	var exh_TR = Vector3(0.38, 0.38, 1.42)
	var exh_BR = Vector3(0.38, -0.38, 1.42)
	var exh_BL = Vector3(-0.38, -0.38, 1.42)
	_add_quad(st_em, exh_TL, exh_TR, exh_BR, exh_BL)
	
	# Orange Forward Warhead Insets (Along 4 needle edges)
	var war_fwd = Vector3(0.0, 0.0, -3.22)
	var war_top = Vector3(0.0, 0.15, -2.0)
	var war_bot = Vector3(0.0, -0.15, -2.0)
	var war_L = Vector3(-0.15, 0.0, -2.0)
	var war_R = Vector3(0.15, 0.0, -2.0)
	_add_tri(st_em, war_fwd, war_top, war_L)
	_add_tri(st_em, war_fwd, war_R, war_top)
	_add_tri(st_em, war_fwd, war_L, war_bot)
	_add_tri(st_em, war_fwd, war_bot, war_R)
	
	st_em.generate_normals()
	var emission_mesh = st_em.commit()
	
	emission_mesh_inst = MeshInstance3D.new()
	emission_mesh_inst.name = "EmissionPanels"
	emission_mesh_inst.mesh = emission_mesh
	emission_mesh_inst.material_override = emission_mat
	emission_mesh_inst.add_to_group("rammer_geo")
	add_child(emission_mesh_inst)
	
	# ==========================================================================
	# 3. HIGH-IMPACT STRUCTURAL WIRE / CONTOURS (Missile Spine & Fin Edges)
	# ==========================================================================
	var st_w = SurfaceTool.new()
	st_w.begin(Mesh.PRIMITIVE_LINES)
	
	# Full-Length Missile Longitudinal Vectors
	_add_line(st_w, tip, m_fwd_top)
	_add_line(st_w, m_fwd_top, m_aft_top)
	_add_line(st_w, tip, m_fwd_bot)
	_add_line(st_w, m_fwd_bot, m_aft_bot)
	_add_line(st_w, tip, m_fwd_L)
	_add_line(st_w, m_fwd_L, m_aft_L)
	_add_line(st_w, tip, m_fwd_R)
	_add_line(st_w, m_fwd_R, m_aft_R)
	
	# Circumference Brace at Fore Ring
	_add_line(st_w, m_fwd_top, m_fwd_L)
	_add_line(st_w, m_fwd_L, m_fwd_bot)
	_add_line(st_w, m_fwd_bot, m_fwd_R)
	_add_line(st_w, m_fwd_R, m_fwd_top)
	
	# Cruciform Fin Edges
	_add_line(st_w, fin_root_fwd_top, fin_top)
	_add_line(st_w, fin_top, m_aft_top)
	_add_line(st_w, fin_root_fwd_bot, fin_bot)
	_add_line(st_w, fin_bot, m_aft_bot)
	_add_line(st_w, fin_root_fwd_L, fin_L)
	_add_line(st_w, fin_L, m_aft_L)
	_add_line(st_w, fin_root_fwd_R, fin_R)
	_add_line(st_w, fin_R, m_aft_R)
	
	var wire_mesh = st_w.commit()
	
	wire_mesh_inst = MeshInstance3D.new()
	wire_mesh_inst.name = "VectorContours"
	wire_mesh_inst.mesh = wire_mesh
	wire_mesh_inst.material_override = wire_mat
	wire_mesh_inst.add_to_group("rammer_geo")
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
