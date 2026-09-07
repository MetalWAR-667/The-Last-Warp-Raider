@tool
extends Node3D
class_name ToroidPlayerMeshVisual

# ==============================================================================
# PLAYER SHIP VISUAL LAB 01B — BROKEN TOROID COMPOSITION
# Concept: Compact central assault fuselage + two separated broken-toroid lateral arcs
#          + 4-engine quad thruster cluster + 4 energetic exhaust trails
#          + twin inboard cannons + restrained 15-25% retro red/white livery.
#
# Hierarchy:
#  - PRIMARY: Compact central fuselage (sharp forward nose, clear directionality).
#  - SECONDARY: Two sweeping broken-toroid lateral arms with generous negative space.
#  - TERTIARY: 4 rear engines + 4 trails, twin inboard cannons, restrained livery.
# ==============================================================================

@export_group("Inspection Controls")
@export var auto_rotate: bool = true:
	set(val):
		auto_rotate = val
		set_process(auto_rotate)
@export_range(0.0, 5.0, 0.1) var rotation_speed_y: float = 0.65
@export_range(0.0, 5.0, 0.1) var rotation_speed_x: float = 0.2
@export_range(0.0, 5.0, 0.1) var rotation_speed_z: float = 0.15

@export_group("Body Material")
@export var body_color: Color = Color(0.07, 0.08, 0.10, 1.0):
	set(val):
		body_color = val
		_update_materials()
@export_range(0.0, 1.0, 0.05) var body_metallic: float = 0.4:
	set(val):
		body_metallic = val
		_update_materials()
@export_range(0.0, 1.0, 0.05) var body_roughness: float = 0.38:
	set(val):
		body_roughness = val
		_update_materials()

@export_group("Retro Livery (15-25% Accent)")
@export var livery_red_color: Color = Color(0.90, 0.12, 0.14, 1.0):
	set(val):
		livery_red_color = val
		_update_materials()
@export var livery_white_color: Color = Color(0.96, 0.96, 0.98, 1.0):
	set(val):
		livery_white_color = val
		_update_materials()
@export_range(0.0, 1.0, 0.05) var livery_roughness: float = 0.32:
	set(val):
		livery_roughness = val
		_update_materials()
@export_range(0.0, 1.0, 0.05) var livery_metallic: float = 0.25:
	set(val):
		livery_metallic = val
		_update_materials()

@export_group("Inboard Cannons")
@export var cannon_color: Color = Color(0.04, 0.045, 0.055, 1.0):
	set(val):
		cannon_color = val
		_update_materials()
@export_range(0.0, 1.0, 0.05) var cannon_metallic: float = 0.65:
	set(val):
		cannon_metallic = val
		_update_materials()

@export_group("4-Engine Propulsion")
@export var engine_emission_color: Color = Color(0.2, 1.8, 3.2, 1.0): # High-energy Cyan / Electric Blue
	set(val):
		engine_emission_color = val
		_update_materials()
@export_range(0.0, 10.0, 0.2) var engine_emission_energy: float = 4.0:
	set(val):
		engine_emission_energy = val
		_update_materials()

@export_group("4-Trail Particle Exhaust")
@export var particles_enabled: bool = true:
	set(val):
		particles_enabled = val
		_update_particles()
@export var exhaust_color_start: Color = Color(1.8, 2.5, 3.5, 1.0):
	set(val):
		exhaust_color_start = val
		_update_particles()
@export var exhaust_color_end: Color = Color(0.1, 0.35, 1.8, 0.0):
	set(val):
		exhaust_color_end = val
		_update_particles()
@export_range(5.0, 40.0, 1.0) var exhaust_speed: float = 17.0:
	set(val):
		exhaust_speed = val
		_update_particles()
@export_range(0.1, 1.5, 0.05) var exhaust_lifetime: float = 0.28:
	set(val):
		exhaust_lifetime = val
		_update_particles()
@export_range(8, 128, 4) var exhaust_amount: int = 36:
	set(val):
		exhaust_amount = val
		_update_particles()

# Material references
var body_mat: StandardMaterial3D = null
var red_livery_mat: StandardMaterial3D = null
var white_livery_mat: StandardMaterial3D = null
var cannon_mat: StandardMaterial3D = null
var engine_mat: StandardMaterial3D = null
var exhaust_mat: StandardMaterial3D = null

# Mesh instances
var body_mesh_inst: MeshInstance3D = null
var red_mesh_inst: MeshInstance3D = null
var white_mesh_inst: MeshInstance3D = null
var cannon_mesh_inst: MeshInstance3D = null
var engine_mesh_inst: MeshInstance3D = null

# 4 Exhaust particle emitters
var exhaust_emitters: Array[GPUParticles3D] = []

func _ready() -> void:
	_setup_materials()
	_build_geometry()
	_setup_particles()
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
	
	if red_livery_mat == null:
		red_livery_mat = StandardMaterial3D.new()
	red_livery_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	red_livery_mat.cull_mode = BaseMaterial3D.CULL_BACK
	red_livery_mat.albedo_color = livery_red_color
	red_livery_mat.metallic = livery_metallic
	red_livery_mat.roughness = livery_roughness
	
	if white_livery_mat == null:
		white_livery_mat = StandardMaterial3D.new()
	white_livery_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	white_livery_mat.cull_mode = BaseMaterial3D.CULL_BACK
	white_livery_mat.albedo_color = livery_white_color
	white_livery_mat.metallic = livery_metallic
	white_livery_mat.roughness = livery_roughness
	
	if cannon_mat == null:
		cannon_mat = StandardMaterial3D.new()
	cannon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	cannon_mat.cull_mode = BaseMaterial3D.CULL_BACK
	cannon_mat.albedo_color = cannon_color
	cannon_mat.metallic = cannon_metallic
	cannon_mat.roughness = 0.35
	
	if engine_mat == null:
		engine_mat = StandardMaterial3D.new()
	engine_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	engine_mat.albedo_color = engine_emission_color * engine_emission_energy
	
	if exhaust_mat == null:
		exhaust_mat = StandardMaterial3D.new()
	exhaust_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	exhaust_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	exhaust_mat.vertex_color_use_as_albedo = true
	exhaust_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

func _update_materials() -> void:
	_setup_materials()
	if body_mesh_inst: body_mesh_inst.material_override = body_mat
	if red_mesh_inst: red_mesh_inst.material_override = red_livery_mat
	if white_mesh_inst: white_mesh_inst.material_override = white_livery_mat
	if cannon_mesh_inst: cannon_mesh_inst.material_override = cannon_mat
	if engine_mesh_inst: engine_mesh_inst.material_override = engine_mat

func apply_material_override(mat: Material) -> void:
	if body_mesh_inst: body_mesh_inst.material_override = mat
	if red_mesh_inst: red_mesh_inst.material_override = mat
	if white_mesh_inst: white_mesh_inst.material_override = mat
	if cannon_mesh_inst: cannon_mesh_inst.material_override = mat

func restore_normal_materials() -> void:
	_update_materials()

func _build_geometry() -> void:
	for child in get_children():
		if child.is_in_group("toroid_player_geo"):
			child.queue_free()
	
	# ==========================================================================
	# 1. PRIMARY: COMPACT CENTRAL FUSELAGE & BRIDGING WINGS (Graphite)
	# ==========================================================================
	var st_body = SurfaceTool.new()
	st_body.begin(Mesh.PRIMITIVE_TRIANGLES)
	
	# Central Cockpit Core Vertices
	var c_nose = Vector3(0.0, 0.05, -1.7)           # Sharp beak/nose
	var c_nose_b = Vector3(0.0, -0.05, -1.7)
	var c_apex = Vector3(0.0, 0.30, -0.4)           # Canopy spine peak
	var c_keel = Vector3(0.0, -0.25, -0.4)          # Ventral keel peak
	var c_aft_top = Vector3(0.0, 0.18, 0.7)         # Aft dorsal joint
	var c_aft_bot = Vector3(0.0, -0.18, 0.7)        # Aft ventral joint
	
	# Fuselage Flanks / Inboard Cannon Mounts (X = +/- 0.45)
	var f_L_fwd = Vector3(-0.45, 0.10, -0.9)
	var f_L_fwd_b = Vector3(-0.45, -0.10, -0.9)
	var f_L_mid = Vector3(-0.48, 0.14, -0.1)
	var f_L_mid_b = Vector3(-0.48, -0.14, -0.1)
	var f_L_aft = Vector3(-0.42, 0.12, 0.65)
	var f_L_aft_b = Vector3(-0.42, -0.12, 0.65)
	
	var f_R_fwd = Vector3(0.45, 0.10, -0.9)
	var f_R_fwd_b = Vector3(0.45, -0.10, -0.9)
	var f_R_mid = Vector3(0.48, 0.14, -0.1)
	var f_R_mid_b = Vector3(0.48, -0.14, -0.1)
	var f_R_aft = Vector3(0.42, 0.12, 0.65)
	var f_R_aft_b = Vector3(0.42, -0.12, 0.65)
	
	# Central Fuselage Facets (Left & Right halves)
	# Dorsal Nose to Mid
	_add_tri(st_body, c_nose, c_apex, f_L_fwd)
	_add_tri(st_body, c_apex, f_L_mid, f_L_fwd)
	_add_tri(st_body, c_nose, f_R_fwd, c_apex)
	_add_tri(st_body, c_apex, f_R_fwd, f_R_mid)
	# Dorsal Mid to Aft
	_add_tri(st_body, c_apex, c_aft_top, f_L_mid)
	_add_tri(st_body, c_aft_top, f_L_aft, f_L_mid)
	_add_tri(st_body, c_apex, f_R_mid, c_aft_top)
	_add_tri(st_body, c_aft_top, f_R_mid, f_R_aft)
	# Ventral Nose to Mid
	_add_tri(st_body, c_nose_b, f_L_fwd_b, c_keel)
	_add_tri(st_body, c_keel, f_L_fwd_b, f_L_mid_b)
	_add_tri(st_body, c_nose_b, c_keel, f_R_fwd_b)
	_add_tri(st_body, c_keel, f_R_mid_b, f_R_fwd_b)
	# Ventral Mid to Aft
	_add_tri(st_body, c_keel, f_L_mid_b, c_aft_bot)
	_add_tri(st_body, c_aft_bot, f_L_mid_b, f_L_aft_b)
	_add_tri(st_body, c_keel, c_aft_bot, f_R_mid_b)
	_add_tri(st_body, c_aft_bot, f_R_aft_b, f_R_mid_b)
	# Aft Transom
	_add_quad(st_body, c_aft_top, f_L_aft, f_L_aft_b, c_aft_bot)
	_add_quad(st_body, c_aft_top, c_aft_bot, f_R_aft_b, f_R_aft)
	
	# ==========================================================================
	# 2. SECONDARY: TWO BROKEN TOROID LATERAL ARCS (Left & Right)
	# Separated from central fuselage by substantial negative space (X = 0.48 -> 1.05)
	# ==========================================================================
	
	# Structural Cross-Struts (Connecting Fuselage to Broken Arcs across the gap)
	var strut_L_in_fwd = Vector3(-0.48, 0.05, -0.2)
	var strut_L_in_aft = Vector3(-0.45, 0.05, 0.35)
	var strut_L_out_fwd = Vector3(-1.15, 0.05, -0.2)
	var strut_L_out_aft = Vector3(-1.15, 0.05, 0.35)
	_build_box(st_body, Vector3(-0.80, 0.0, 0.08), Vector3(0.68, 0.08, 0.45))
	_build_box(st_body, Vector3(0.80, 0.0, 0.08), Vector3(0.68, 0.08, 0.45))
	
	# --- LEFT BROKEN TOROID ARC (X: -1.05 to -1.65, Z: -0.85 to +1.0) ---
	var aL_tip_fwd = Vector3(-1.05, 0.0, -0.85)     # Forward tapered tip of broken ring
	var aL_mid_out = Vector3(-1.65, 0.0, 0.05)      # Outer perimeter shoulder
	var aL_mid_in = Vector3(-1.15, 0.0, 0.05)       # Inner aperture rim
	
	# Aft Fork (Splitting into Upper & Lower Engine Booms)
	var aL_up_aft_out = Vector3(-1.45, 0.28, 0.95)
	var aL_up_aft_in = Vector3(-1.05, 0.24, 0.95)
	var aL_dn_aft_out = Vector3(-1.45, -0.28, 0.95)
	var aL_dn_aft_in = Vector3(-1.05, -0.24, 0.95)
	
	# Left Arc Upper Facets
	_add_tri(st_body, aL_tip_fwd, aL_mid_out, aL_mid_in)
	_add_quad(st_body, aL_mid_out, aL_up_aft_out, aL_up_aft_in, aL_mid_in)
	# Left Arc Lower Facets
	_add_quad(st_body, aL_mid_out, aL_mid_in, aL_dn_aft_in, aL_dn_aft_out)
	# Left Arc Outer Flank Wall
	_add_tri(st_body, aL_tip_fwd, aL_up_aft_out, aL_mid_out)
	_add_tri(st_body, aL_tip_fwd, aL_mid_out, aL_dn_aft_out)
	_add_quad(st_body, aL_mid_out, aL_up_aft_out, aL_dn_aft_out, aL_mid_out)
	# Left Arc Inner Flank Wall
	_add_tri(st_body, aL_tip_fwd, aL_mid_in, aL_up_aft_in)
	_add_tri(st_body, aL_tip_fwd, aL_dn_aft_in, aL_mid_in)
	
	# --- RIGHT BROKEN TOROID ARC (X: +1.05 to +1.65, Z: -0.85 to +1.0) ---
	var aR_tip_fwd = Vector3(1.05, 0.0, -0.85)      # Forward tapered tip of broken ring
	var aR_mid_out = Vector3(1.65, 0.0, 0.05)       # Outer perimeter shoulder
	var aR_mid_in = Vector3(1.15, 0.0, 0.05)        # Inner aperture rim
	
	var aR_up_aft_out = Vector3(1.45, 0.28, 0.95)
	var aR_up_aft_in = Vector3(1.05, 0.24, 0.95)
	var aR_dn_aft_out = Vector3(1.45, -0.28, 0.95)
	var aR_dn_aft_in = Vector3(1.05, -0.24, 0.95)
	
	# Right Arc Upper Facets
	_add_tri(st_body, aR_tip_fwd, aR_mid_in, aR_mid_out)
	_add_quad(st_body, aR_mid_out, aR_mid_in, aR_up_aft_in, aR_up_aft_out)
	# Right Arc Lower Facets
	_add_quad(st_body, aR_mid_out, aR_dn_aft_out, aR_dn_aft_in, aR_mid_in)
	# Right Arc Outer Flank Wall
	_add_tri(st_body, aR_tip_fwd, aR_mid_out, aR_up_aft_out)
	_add_tri(st_body, aR_tip_fwd, aR_dn_aft_out, aR_mid_out)
	# Right Arc Inner Flank Wall
	_add_tri(st_body, aR_tip_fwd, aR_up_aft_in, aR_mid_in)
	_add_tri(st_body, aR_tip_fwd, aR_mid_in, aR_dn_aft_in)
	
	# Engine Pod Housings (4 Structural engine housings on the aft arms)
	_build_box(st_body, Vector3(-1.25, 0.26, 1.05), Vector3(0.36, 0.24, 0.45))
	_build_box(st_body, Vector3(-1.25, -0.26, 1.05), Vector3(0.36, 0.24, 0.45))
	_build_box(st_body, Vector3(1.25, 0.26, 1.05), Vector3(0.36, 0.24, 0.45))
	_build_box(st_body, Vector3(1.25, -0.26, 1.05), Vector3(0.36, 0.24, 0.45))
	
	st_body.generate_normals()
	body_mesh_inst = MeshInstance3D.new()
	body_mesh_inst.name = "BrokenToroidBody"
	body_mesh_inst.mesh = st_body.commit()
	body_mesh_inst.material_override = body_mat
	body_mesh_inst.add_to_group("toroid_player_geo")
	add_child(body_mesh_inst)
	
	# ==========================================================================
	# 3. RESTAINED RETRO RED LIVERY (15-20% coverage: Racing stripes on arcs & canopy)
	# ==========================================================================
	var st_red = SurfaceTool.new()
	st_red.begin(Mesh.PRIMITIVE_TRIANGLES)
	
	# Slender Red Racing Chevron on Left Arc Leading Edge
	var rL_1 = Vector3(-1.08, 0.02, -0.75)
	var rL_2 = Vector3(-1.48, 0.02, -0.15)
	var rL_3 = Vector3(-1.58, 0.02, -0.05)
	var rL_4 = Vector3(-1.18, 0.02, -0.65)
	_add_quad(st_red, rL_1, rL_2, rL_3, rL_4)
	
	# Slender Red Racing Chevron on Right Arc Leading Edge
	var rR_1 = Vector3(1.08, 0.02, -0.75)
	var rR_2 = Vector3(1.18, 0.02, -0.65)
	var rR_3 = Vector3(1.58, 0.02, -0.05)
	var rR_4 = Vector3(1.48, 0.02, -0.15)
	_add_quad(st_red, rR_1, rR_2, rR_3, rR_4)
	
	# Central Fuselage Canopy Accent Stripe
	var rc_1 = Vector3(0.0, 0.31, -0.4)
	var rc_2 = Vector3(0.0, 0.22, 0.2)
	var rc_L = Vector3(-0.18, 0.20, -0.1)
	var rc_R = Vector3(0.18, 0.20, -0.1)
	_add_tri(st_red, rc_1, rc_2, rc_L)
	_add_tri(st_red, rc_1, rc_R, rc_2)
	
	st_red.generate_normals()
	red_mesh_inst = MeshInstance3D.new()
	red_mesh_inst.name = "RedLiveryAccents"
	red_mesh_inst.mesh = st_red.commit()
	red_mesh_inst.material_override = red_livery_mat
	red_mesh_inst.add_to_group("toroid_player_geo")
	add_child(red_mesh_inst)
	
	# ==========================================================================
	# 4. RESTAINED RETRO WHITE LIVERY (5-8% coverage: Crisp nose cap & wingtip accents)
	# ==========================================================================
	var st_white = SurfaceTool.new()
	st_white.begin(Mesh.PRIMITIVE_TRIANGLES)
	
	# Nose Tip Accent Beak
	var wn_tip = Vector3(0.0, 0.05, -1.72)
	var wn_top = Vector3(0.0, 0.14, -1.35)
	var wn_L = Vector3(-0.16, 0.04, -1.35)
	var wn_R = Vector3(0.16, 0.04, -1.35)
	_add_tri(st_white, wn_tip, wn_top, wn_L)
	_add_tri(st_white, wn_tip, wn_R, wn_top)
	
	# Left Arc Forward Tip Accent
	var wL_1 = Vector3(-1.05, 0.03, -0.86)
	var wL_2 = Vector3(-1.18, 0.03, -0.65)
	var wL_3 = Vector3(-1.08, 0.03, -0.65)
	_add_tri(st_white, wL_1, wL_2, wL_3)
	
	# Right Arc Forward Tip Accent
	var wR_1 = Vector3(1.05, 0.03, -0.86)
	var wR_2 = Vector3(1.08, 0.03, -0.65)
	var wR_3 = Vector3(1.18, 0.03, -0.65)
	_add_tri(st_white, wR_1, wR_2, wR_3)
	
	st_white.generate_normals()
	white_mesh_inst = MeshInstance3D.new()
	white_mesh_inst.name = "WhiteLiveryAccents"
	white_mesh_inst.mesh = st_white.commit()
	white_mesh_inst.material_override = white_livery_mat
	white_mesh_inst.add_to_group("toroid_player_geo")
	add_child(white_mesh_inst)
	
	# ==========================================================================
	# 5. TWIN INBOARD PHYSICAL CANNONS (Flanking Central Fuselage at X = +/- 0.55)
	# ==========================================================================
	var st_cannons = SurfaceTool.new()
	st_cannons.begin(Mesh.PRIMITIVE_TRIANGLES)
	
	# Left Inboard Cannon
	_build_box(st_cannons, Vector3(-0.55, 0.0, -0.35), Vector3(0.15, 0.14, 1.2))
	_build_box(st_cannons, Vector3(-0.55, 0.0, -1.25), Vector3(0.10, 0.10, 0.7))
	
	# Right Inboard Cannon
	_build_box(st_cannons, Vector3(0.55, 0.0, -0.35), Vector3(0.15, 0.14, 1.2))
	_build_box(st_cannons, Vector3(0.55, 0.0, -1.25), Vector3(0.10, 0.10, 0.7))
	
	st_cannons.generate_normals()
	cannon_mesh_inst = MeshInstance3D.new()
	cannon_mesh_inst.name = "InboardCannonsMesh"
	cannon_mesh_inst.mesh = st_cannons.commit()
	cannon_mesh_inst.material_override = cannon_mat
	cannon_mesh_inst.add_to_group("toroid_player_geo")
	add_child(cannon_mesh_inst)
	
	# ==========================================================================
	# 6. FOUR EMISSIVE ENGINE NOZZLE DISKS (Aft faces at Z = 1.28)
	# ==========================================================================
	var st_engines = SurfaceTool.new()
	st_engines.begin(Mesh.PRIMITIVE_TRIANGLES)
	
	# Left Upper
	_build_quad_face(st_engines, Vector3(-1.25, 0.26, 1.28), Vector2(0.26, 0.18))
	# Left Lower
	_build_quad_face(st_engines, Vector3(-1.25, -0.26, 1.28), Vector2(0.26, 0.18))
	# Right Upper
	_build_quad_face(st_engines, Vector3(1.25, 0.26, 1.28), Vector2(0.26, 0.18))
	# Right Lower
	_build_quad_face(st_engines, Vector3(1.25, -0.26, 1.28), Vector2(0.26, 0.18))
	
	st_engines.generate_normals()
	engine_mesh_inst = MeshInstance3D.new()
	engine_mesh_inst.name = "QuadEngineCores"
	engine_mesh_inst.mesh = st_engines.commit()
	engine_mesh_inst.material_override = engine_mat
	engine_mesh_inst.add_to_group("toroid_player_geo")
	add_child(engine_mesh_inst)

func _setup_particles() -> void:
	for child in get_children():
		if child.is_in_group("toroid_player_particles"):
			child.queue_free()
	exhaust_emitters.clear()
	
	# 4 Dedicated Engine Exhaust Trails
	var nozzle_positions = [
		Vector3(-1.25, 0.26, 1.30),  # Left Upper
		Vector3(-1.25, -0.26, 1.30), # Left Lower
		Vector3(1.25, 0.26, 1.30),   # Right Upper
		Vector3(1.25, -0.26, 1.30)   # Right Lower
	]
	
	for i in range(nozzle_positions.size()):
		var gp = _create_exhaust_emitter(nozzle_positions[i])
		gp.name = "ExhaustEmitter_%d" % i
		add_child(gp)
		exhaust_emitters.append(gp)

func _create_exhaust_emitter(emitter_pos: Vector3) -> GPUParticles3D:
	var gp = GPUParticles3D.new()
	gp.position = emitter_pos
	gp.amount = exhaust_amount
	gp.lifetime = exhaust_lifetime
	gp.explosiveness = 0.0
	gp.randomness = 0.2
	gp.local_coords = false # World-space particles create continuous motion ribbons / barrel-roll helices
	gp.add_to_group("toroid_player_particles")
	
	var p_mat = ParticleProcessMaterial.new()
	p_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p_mat.emission_box_extents = Vector3(0.06, 0.05, 0.04)
	
	# Trail velocity pointing +Z (trailing backward from ship)
	p_mat.direction = Vector3(0.0, 0.0, 1.0)
	p_mat.spread = 3.5
	p_mat.initial_velocity_min = exhaust_speed * 0.85
	p_mat.initial_velocity_max = exhaust_speed * 1.15
	p_mat.gravity = Vector3.ZERO
	
	# Color Gradient (Intense white-cyan HDR -> Deep electric blue fade)
	var grad = Gradient.new()
	grad.set_color(0, exhaust_color_start)
	grad.set_color(1, exhaust_color_end)
	var grad_tex = GradientTexture1D.new()
	grad_tex.gradient = grad
	p_mat.color_ramp = grad_tex
	
	# Scale Curve (Wide near nozzle, tapered at tail)
	var curve = Curve.new()
	curve.add_point(Vector2(0.0, 1.0))
	curve.add_point(Vector2(0.5, 0.65))
	curve.add_point(Vector2(1.0, 0.08))
	var curve_tex = CurveTexture.new()
	curve_tex.curve = curve
	p_mat.scale_curve = curve_tex
	
	gp.process_material = p_mat
	
	# Quad draw pass with additive blend
	var quad_mesh = QuadMesh.new()
	quad_mesh.size = Vector2(0.28, 0.28)
	quad_mesh.material = exhaust_mat
	gp.draw_pass_1 = quad_mesh
	
	gp.emitting = particles_enabled
	return gp

func _update_particles() -> void:
	_setup_materials()
	for gp in exhaust_emitters:
		if gp and is_instance_valid(gp):
			gp.emitting = particles_enabled
			gp.amount = exhaust_amount
			gp.lifetime = exhaust_lifetime
			if gp.process_material is ParticleProcessMaterial:
				var mat = gp.process_material as ParticleProcessMaterial
				mat.initial_velocity_min = exhaust_speed * 0.85
				mat.initial_velocity_max = exhaust_speed * 1.15
				if mat.color_ramp and mat.color_ramp.gradient:
					mat.color_ramp.gradient.set_color(0, exhaust_color_start)
					mat.color_ramp.gradient.set_color(1, exhaust_color_end)

# ==============================================================================
# GEOMETRY HELPERS
# ==============================================================================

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

func _build_box(st: SurfaceTool, center: Vector3, size: Vector3) -> void:
	var hx = size.x * 0.5
	var hy = size.y * 0.5
	var hz = size.z * 0.5
	
	var v0 = center + Vector3(-hx, -hy, -hz)
	var v1 = center + Vector3(hx, -hy, -hz)
	var v2 = center + Vector3(hx, hy, -hz)
	var v3 = center + Vector3(-hx, hy, -hz)
	var v4 = center + Vector3(-hx, -hy, hz)
	var v5 = center + Vector3(hx, -hy, hz)
	var v6 = center + Vector3(hx, hy, hz)
	var v7 = center + Vector3(-hx, hy, hz)
	
	# Front (-Z)
	_add_quad(st, v1, v0, v3, v2)
	# Back (+Z)
	_add_quad(st, v4, v5, v6, v7)
	# Top (+Y)
	_add_quad(st, v3, v7, v6, v2)
	# Bottom (-Y)
	_add_quad(st, v0, v1, v5, v4)
	# Left (-X)
	_add_quad(st, v0, v4, v7, v3)
	# Right (+X)
	_add_quad(st, v5, v1, v2, v6)

func _build_quad_face(st: SurfaceTool, center: Vector3, size: Vector2) -> void:
	var hx = size.x * 0.5
	var hy = size.y * 0.5
	var a = center + Vector3(-hx, hy, 0.0)
	var b = center + Vector3(hx, hy, 0.0)
	var c = center + Vector3(hx, -hy, 0.0)
	var d = center + Vector3(-hx, -hy, 0.0)
	_add_quad(st, a, b, c, d)
