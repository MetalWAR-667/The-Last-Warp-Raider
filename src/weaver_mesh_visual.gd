@tool
extends Node3D
class_name WeaverMeshVisual

# ==============================================================================
# VISUAL LAB 02 — WEAVER VECTOR-BODY PROTOTYPE
# Archetype: WEAVER (Purple / Multi-Axis Evasive Depth Tracker)
# Silhouette: Predatory Bird / Descending Chevron. Projected narrow beak + broad descending inverted-gull wings.
# Homage: "Klingon del Día%" (compositional echo of broad descending lateral geometry; original geometry).
#
# Aesthetic Rule: DARK MASS + CONTROLLED VECTOR LIGHT
# ==============================================================================

@export_group("Inspection Controls")
@export var auto_rotate: bool = true:
	set(val):
		auto_rotate = val
		set_process(auto_rotate)
@export_range(0.0, 5.0, 0.1) var rotation_speed_y: float = 0.55
@export_range(0.0, 5.0, 0.1) var rotation_speed_x: float = 0.22
@export_range(0.0, 5.0, 0.1) var rotation_speed_z: float = 0.18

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
@export var emission_color: Color = Color(0.85, 0.2, 1.0, 1.0):
	set(val):
		emission_color = val
		_update_materials()
@export_range(0.0, 10.0, 0.2) var emission_energy_multiplier: float = 3.5:
	set(val):
		emission_energy_multiplier = val
		_update_materials()

@export_group("Structural Wire / Contour Accents")
@export var wire_emission_color: Color = Color(0.95, 0.4, 1.0, 1.0):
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
		if child.is_in_group("weaver_geo"):
			child.queue_free()
	
	# ==========================================================================
	# 1. 3D VOLUMETRIC BODY MESH (Projected Beak + Broad Descending Gull Wings)
	# ==========================================================================
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	
	# Central Fuselage & Projected Beak
	var beak_tip = Vector3(0.0, -0.1, -2.5)         # Projected narrow head
	var beak_crown = Vector3(0.0, 0.4, -1.3)        # Head crown
	var head_neck = Vector3(0.0, 0.25, -0.6)        # Neck joint
	var spine_apex = Vector3(0.0, 0.6, 0.3)         # Raised central hump
	var spine_aft = Vector3(0.0, 0.2, 1.4)          # Aft centerline
	var belly_mid = Vector3(0.0, -0.4, 0.2)         # Ventral body keel
	
	# Lateral Wing Elbows (High shoulder hinge)
	var elbow_L = Vector3(-1.1, 0.45, 0.1)
	var elbow_R = Vector3(1.1, 0.45, 0.1)
	
	# Lateral Wingtips (Descending inverted-gull tips, pointing forward & down)
	var tip_L_fwd = Vector3(-2.6, -0.7, -0.5)
	var tip_L_aft = Vector3(-2.2, -0.8, 0.9)
	var tip_R_fwd = Vector3(2.6, -0.7, -0.5)
	var tip_R_aft = Vector3(2.2, -0.8, 0.9)
	
	# Wing Roots (Aft engine block connections)
	var root_L = Vector3(-0.6, 0.1, 1.3)
	var root_R = Vector3(0.6, 0.1, 1.3)
	
	# --- HEAD & FORWARD CORE FACETS ---
	_add_tri(st, beak_tip, beak_crown, head_neck)
	_add_tri(st, beak_tip, head_neck, belly_mid)
	_add_tri(st, head_neck, spine_apex, elbow_L)
	_add_tri(st, head_neck, elbow_R, spine_apex)
	_add_tri(st, spine_apex, spine_aft, root_L)
	_add_tri(st, spine_apex, root_R, spine_aft)
	_add_tri(st, spine_apex, root_L, elbow_L)
	_add_tri(st, spine_apex, elbow_R, root_R)
	
	# --- DESCENDING INVERTED-GULL WINGS (Left & Right) ---
	# Left Wing Upper
	_add_tri(st, elbow_L, tip_L_fwd, tip_L_aft)
	_add_tri(st, elbow_L, tip_L_aft, root_L)
	# Left Wing Ventral
	_add_tri(st, belly_mid, tip_L_fwd, elbow_L)
	_add_tri(st, belly_mid, root_L, tip_L_aft)
	
	# Right Wing Upper
	_add_tri(st, elbow_R, tip_R_aft, tip_R_fwd)
	_add_tri(st, elbow_R, root_R, tip_R_aft)
	# Right Wing Ventral
	_add_tri(st, belly_mid, elbow_R, tip_R_fwd)
	_add_tri(st, belly_mid, tip_R_aft, root_R)
	
	# --- REAR TRANSOM ---
	_add_tri(st, spine_aft, root_L, belly_mid)
	_add_tri(st, spine_aft, belly_mid, root_R)
	
	st.generate_normals()
	var body_mesh = st.commit()
	
	body_mesh_inst = MeshInstance3D.new()
	body_mesh_inst.name = "BodyMesh"
	body_mesh_inst.mesh = body_mesh
	body_mesh_inst.material_override = body_mat
	body_mesh_inst.add_to_group("weaver_geo")
	add_child(body_mesh_inst)
	
	# ==========================================================================
	# 2. CONTROLLED VECTOR EMISSION PANELS (Predatory Violet Eye + Wing Emitters)
	# ==========================================================================
	var st_em = SurfaceTool.new()
	st_em.begin(Mesh.PRIMITIVE_TRIANGLES)
	
	# Aft Twin Violet Plasma Nozzles
	var exh_L1 = Vector3(-0.45, 0.25, 1.35)
	var exh_L2 = Vector3(-0.10, 0.25, 1.35)
	var exh_L3 = Vector3(-0.10, -0.15, 1.35)
	var exh_L4 = Vector3(-0.45, -0.15, 1.35)
	_add_quad(st_em, exh_L1, exh_L2, exh_L3, exh_L4)
	
	var exh_R1 = Vector3(0.10, 0.25, 1.35)
	var exh_R2 = Vector3(0.45, 0.25, 1.35)
	var exh_R3 = Vector3(0.45, -0.15, 1.35)
	var exh_R4 = Vector3(0.10, -0.15, 1.35)
	_add_quad(st_em, exh_R1, exh_R2, exh_R3, exh_R4)
	
	# Violet Forehead Scanning Visor
	var vis_fwd = Vector3(0.0, -0.05, -2.52)
	var vis_top = Vector3(0.0, 0.35, -1.35)
	var vis_L = Vector3(-0.25, 0.05, -1.35)
	var vis_R = Vector3(0.25, 0.05, -1.35)
	_add_tri(st_em, vis_fwd, vis_top, vis_L)
	_add_tri(st_em, vis_fwd, vis_R, vis_top)
	
	st_em.generate_normals()
	var emission_mesh = st_em.commit()
	
	emission_mesh_inst = MeshInstance3D.new()
	emission_mesh_inst.name = "EmissionPanels"
	emission_mesh_inst.mesh = emission_mesh
	emission_mesh_inst.material_override = emission_mat
	emission_mesh_inst.add_to_group("weaver_geo")
	add_child(emission_mesh_inst)
	
	# ==========================================================================
	# 3. HIGH-IMPACT STRUCTURAL WIRE / CONTOURS (Predatory Purple Wing Chevron)
	# ==========================================================================
	var st_w = SurfaceTool.new()
	st_w.begin(Mesh.PRIMITIVE_LINES)
	
	# Beak & Dorsal Spine Lines
	_add_line(st_w, beak_tip, beak_crown)
	_add_line(st_w, beak_crown, head_neck)
	_add_line(st_w, head_neck, spine_apex)
	_add_line(st_w, spine_apex, spine_aft)
	_add_line(st_w, beak_tip, belly_mid)
	
	# Swept Descending Inverted-Gull Wing Contours
	_add_line(st_w, head_neck, elbow_L)
	_add_line(st_w, elbow_L, tip_L_fwd)
	_add_line(st_w, tip_L_fwd, tip_L_aft)
	_add_line(st_w, tip_L_aft, root_L)
	_add_line(st_w, root_L, spine_aft)
	
	_add_line(st_w, head_neck, elbow_R)
	_add_line(st_w, elbow_R, tip_R_fwd)
	_add_line(st_w, tip_R_fwd, tip_R_aft)
	_add_line(st_w, tip_R_aft, root_R)
	_add_line(st_w, root_R, spine_aft)
	
	var wire_mesh = st_w.commit()
	
	wire_mesh_inst = MeshInstance3D.new()
	wire_mesh_inst.name = "VectorContours"
	wire_mesh_inst.mesh = wire_mesh
	wire_mesh_inst.material_override = wire_mat
	wire_mesh_inst.add_to_group("weaver_geo")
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
