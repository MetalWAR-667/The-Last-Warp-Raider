@tool
extends Node3D
class_name InterceptorMeshVisual

# ==============================================================================
# VISUAL LAB 01 — INTERCEPTOR VECTOR-BODY PROTOTYPE
# Archetype: INTERCEPTOR (Blue / Crossing Cut-off Threat)
# Concept: 1983 Vector Arcade Geometry materialized as a physical 3D body.
#
# Aesthetic Rule: DARK MASS + CONTROLLED VECTOR LIGHT (Not a blue Christmas tree).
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
@export var emission_color: Color = Color(0.1, 0.65, 1.0, 1.0):
	set(val):
		emission_color = val
		_update_materials()
@export_range(0.0, 10.0, 0.2) var emission_energy_multiplier: float = 3.5:
	set(val):
		emission_energy_multiplier = val
		_update_materials()

@export_group("Structural Wire / Contour Accents")
@export var wire_emission_color: Color = Color(0.25, 0.85, 1.0, 1.0):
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
	# Clear any previous generated children if rebuilding
	for child in get_children():
		if child.is_in_group("interceptor_geo"):
			child.queue_free()
	
	# ==========================================================================
	# 1. 3D VOLUMETRIC BODY MESH (Procedural ArrayMesh via SurfaceTool)
	# Target: 16-24 strategic vertices, bold faceted angular planes.
	# Shape: Needle nose, sweeping forward delta wings, tapered wingtips,
	#        angular upper ridge/canopy spine, undercut ventral keel, and rear core.
	# ==========================================================================
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	
	# Defined Key Vertices (X = Lateral, Y = Vertical, Z = Forward/Aft, -Z is Forward)
	var v_nose = Vector3(0.0, 0.0, -2.4)           # 0: Sharp front beak
	var v_spine_top = Vector3(0.0, 0.45, -0.6)      # 1: Upper cockpit spine apex
	var v_spine_mid = Vector3(0.0, 0.35, 0.5)       # 2: Upper fuselage mid
	var v_spine_rear = Vector3(0.0, 0.25, 1.5)      # 3: Upper aft centerline
	
	var v_belly_keel = Vector3(0.0, -0.4, -0.4)     # 4: Lower ventral keel peak
	var v_belly_mid = Vector3(0.0, -0.25, 0.6)      # 5: Lower fuselage mid
	var v_belly_rear = Vector3(0.0, -0.15, 1.4)     # 6: Lower aft centerline
	
	# Left Wing Structure (Negative X)
	var v_L_shoulder = Vector3(-0.65, 0.15, -0.5)   # 7: Left inner shoulder
	var v_L_wingtip_fwd = Vector3(-2.2, 0.05, 0.2)  # 8: Left outer swept wingtip (leading)
	var v_L_wingtip_aft = Vector3(-1.8, 0.0, 1.2)   # 9: Left outer wingtip (trailing)
	var v_L_wing_root = Vector3(-0.5, 0.1, 1.4)     # 10: Left rear wing root / engine flank
	var v_L_belly_shoulder = Vector3(-0.55, -0.2, 0.0) # 11: Left ventral shoulder
	
	# Right Wing Structure (Positive X - exact symmetry)
	var v_R_shoulder = Vector3(0.65, 0.15, -0.5)    # 12: Right inner shoulder
	var v_R_wingtip_fwd = Vector3(2.2, 0.05, 0.2)   # 13: Right outer swept wingtip (leading)
	var v_R_wingtip_aft = Vector3(1.8, 0.0, 1.2)    # 14: Right outer wingtip (trailing)
	var v_R_wing_root = Vector3(0.5, 0.1, 1.4)      # 15: Right rear wing root / engine flank
	var v_R_belly_shoulder = Vector3(0.55, -0.2, 0.0) # 16: Right ventral shoulder
	
	# --- UPPER DORSAL HULL FACETS ---
	# Nose to upper spine & shoulders
	_add_tri(st, v_nose, v_spine_top, v_L_shoulder)
	_add_tri(st, v_nose, v_R_shoulder, v_spine_top)
	
	# Dorsal spine to wing roots & trailing edges
	_add_tri(st, v_spine_top, v_spine_mid, v_L_shoulder)
	_add_tri(st, v_spine_top, v_R_shoulder, v_spine_mid)
	_add_tri(st, v_spine_mid, v_spine_rear, v_L_wing_root)
	_add_tri(st, v_spine_mid, v_R_wing_root, v_spine_rear)
	_add_tri(st, v_spine_mid, v_L_wing_root, v_L_shoulder)
	_add_tri(st, v_spine_mid, v_R_shoulder, v_R_wing_root)
	
	# Swept Outer Wings (Top facets)
	_add_tri(st, v_L_shoulder, v_L_wingtip_fwd, v_L_wingtip_aft)
	_add_tri(st, v_L_shoulder, v_L_wingtip_aft, v_L_wing_root)
	_add_tri(st, v_R_shoulder, v_R_wingtip_aft, v_R_wingtip_fwd)
	_add_tri(st, v_R_shoulder, v_R_wing_root, v_R_wingtip_aft)
	
	# --- VENTRAL (BELLY) HULL FACETS ---
	# Nose to belly keel & ventral shoulders
	_add_tri(st, v_nose, v_L_shoulder, v_belly_keel)
	_add_tri(st, v_nose, v_belly_keel, v_R_shoulder)
	_add_tri(st, v_belly_keel, v_L_shoulder, v_L_belly_shoulder)
	_add_tri(st, v_belly_keel, v_R_belly_shoulder, v_R_shoulder)
	
	# Ventral keel to mid & rear
	_add_tri(st, v_belly_keel, v_L_belly_shoulder, v_belly_mid)
	_add_tri(st, v_belly_keel, v_belly_mid, v_R_belly_shoulder)
	_add_tri(st, v_belly_mid, v_L_belly_shoulder, v_L_wing_root)
	_add_tri(st, v_belly_mid, v_R_wing_root, v_R_belly_shoulder)
	_add_tri(st, v_belly_mid, v_L_wing_root, v_belly_rear)
	_add_tri(st, v_belly_mid, v_belly_rear, v_R_wing_root)
	
	# Ventral wing undersides
	_add_tri(st, v_L_belly_shoulder, v_L_wingtip_fwd, v_L_wing_root)
	_add_tri(st, v_L_wingtip_fwd, v_L_wingtip_aft, v_L_wing_root)
	_add_tri(st, v_R_belly_shoulder, v_R_wing_root, v_R_wingtip_fwd)
	_add_tri(st, v_R_wingtip_fwd, v_R_wing_root, v_R_wingtip_aft)
	
	# --- REAR TRANSOM / ENGINE FLANK FACETS ---
	_add_tri(st, v_spine_rear, v_L_wing_root, v_belly_rear)
	_add_tri(st, v_spine_rear, v_belly_rear, v_R_wing_root)
	
	st.generate_normals()
	var body_mesh = st.commit()
	
	body_mesh_inst = MeshInstance3D.new()
	body_mesh_inst.name = "BodyMesh"
	body_mesh_inst.mesh = body_mesh
	body_mesh_inst.material_override = body_mat
	body_mesh_inst.add_to_group("interceptor_geo")
	add_child(body_mesh_inst)
	
	# ==========================================================================
	# 2. CONTROLLED VECTOR EMISSION PANELS (Circuitry / Plasma Core Insets)
	# Discrete, non-cluttered luminous facets:
	# - Aft Twin Plasma Thrusters (trapezoidal rear exhaust nozzles)
	# - Dual Dorsal Flow Inset Bands (along spine-to-shoulder breaklines)
	# ==========================================================================
	var st_em = SurfaceTool.new()
	st_em.begin(Mesh.PRIMITIVE_TRIANGLES)
	
	# Left Engine Core
	var e_L1 = Vector3(-0.35, 0.15, 1.42)
	var e_L2 = Vector3(-0.10, 0.18, 1.42)
	var e_L3 = Vector3(-0.10, -0.10, 1.42)
	var e_L4 = Vector3(-0.35, -0.08, 1.42)
	_add_quad(st_em, e_L1, e_L2, e_L3, e_L4)
	
	# Right Engine Core
	var e_R1 = Vector3(0.10, 0.18, 1.42)
	var e_R2 = Vector3(0.35, 0.15, 1.42)
	var e_R3 = Vector3(0.35, -0.08, 1.42)
	var e_R4 = Vector3(0.10, -0.10, 1.42)
	_add_quad(st_em, e_R1, e_R2, e_R3, e_R4)
	
	# Dorsal Luminous Energy Slits (Narrow razor insets along spine)
	var s_L1 = Vector3(-0.04, 0.38, -0.4)
	var s_L2 = Vector3(-0.04, 0.32, 0.4)
	var s_L3 = Vector3(-0.12, 0.26, 0.4)
	var s_L4 = Vector3(-0.12, 0.32, -0.4)
	_add_quad(st_em, s_L1, s_L2, s_L3, s_L4)
	
	var s_R1 = Vector3(0.04, 0.38, -0.4)
	var s_R2 = Vector3(0.12, 0.32, -0.4)
	var s_R3 = Vector3(0.12, 0.26, 0.4)
	var s_R4 = Vector3(0.04, 0.32, 0.4)
	_add_quad(st_em, s_R1, s_R2, s_R3, s_R4)
	
	st_em.generate_normals()
	var emission_mesh = st_em.commit()
	
	emission_mesh_inst = MeshInstance3D.new()
	emission_mesh_inst.name = "EmissionPanels"
	emission_mesh_inst.mesh = emission_mesh
	emission_mesh_inst.material_override = emission_mat
	emission_mesh_inst.add_to_group("interceptor_geo")
	add_child(emission_mesh_inst)
	
	# ==========================================================================
	# 3. HIGH-IMPACT VECTOR CONTOUR LINES (Pure 1983 Vector Arcade Accent)
	# Crisp, unshaded 3D lines outlining key silhouette vectors:
	# - Leading Edge Delta (Nose -> Shoulders -> Wingtips)
	# - Dorsal Keel Spine (Nose -> Canopy Peak -> Aft Spine)
	# ==========================================================================
	var st_w = SurfaceTool.new()
	st_w.begin(Mesh.PRIMITIVE_LINES)
	
	# Leading edge delta vectors
	_add_line(st_w, v_nose, v_L_shoulder)
	_add_line(st_w, v_L_shoulder, v_L_wingtip_fwd)
	_add_line(st_w, v_L_wingtip_fwd, v_L_wingtip_aft)
	
	_add_line(st_w, v_nose, v_R_shoulder)
	_add_line(st_w, v_R_shoulder, v_R_wingtip_fwd)
	_add_line(st_w, v_R_wingtip_fwd, v_R_wingtip_aft)
	
	# Central Dorsal Ridge vector
	_add_line(st_w, v_nose, v_spine_top)
	_add_line(st_w, v_spine_top, v_spine_mid)
	_add_line(st_w, v_spine_mid, v_spine_rear)
	
	# Trailing Wing Razor vectors
	_add_line(st_w, v_L_wingtip_aft, v_L_wing_root)
	_add_line(st_w, v_R_wingtip_aft, v_R_wing_root)
	
	var wire_mesh = st_w.commit()
	
	wire_mesh_inst = MeshInstance3D.new()
	wire_mesh_inst.name = "VectorContours"
	wire_mesh_inst.mesh = wire_mesh
	wire_mesh_inst.material_override = wire_mat
	wire_mesh_inst.add_to_group("interceptor_geo")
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
