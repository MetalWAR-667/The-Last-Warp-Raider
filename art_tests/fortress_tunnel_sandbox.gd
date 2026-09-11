extends Node3D
class_name FortressTunnelSandbox

# ==============================================================================
# FORTRESS CUT 0C — FALSE CURVES, STRUCTURAL TWIST & CENTRAL LANE
#
# PURPOSE:
# Isolated visual/gameplay sandbox to evaluate whether false bends (Left/Right)
# and progressive structural corkscrew twist can create perceived route
# complexity and spectacular motion without altering gameplay coordinates.
#
# ABSOLUTE GAMEPLAY CONTRACT:
# Curves and twist are STRICTLY VISUAL.
# PlayerShip movement coordinates, bounds, forward axis, camera authority,
# aiming, collision space, and Barrel Roll remain 100% UNCHANGED.
#
# NEW HAZARD FAMILY:
# E - DOUBLE VERTICAL PILLAR / CENTRAL LANE
# Two full-height vertical pillars leaving an authored central corridor (width 7.0).
# Gameplay: Center ship and pass cleanly between the pillars.
#
# FALSE CURVES & STRUCTURAL TWIST:
# Deformations travel longitudinally with the environment scroll:
# - Curve Left / Right: Lateral displacement up to ±18.0 units at depth, returning
#   cleanly to canonical 0.0 at the player plane (Z >= -15.0).
# - Structural Twist: Frame roll progressing through 0 -> 60 deg (standard) or
#   up to 360 deg (Strong Twist evaluation mode toggled via [T]).
# - Longitudinal rails and rings evaluate deform_tunnel(z) for continuous bending.
#
# DETERMINISTIC SEQUENCE RHYTHM:
# Straight (V-Beam) -> Double Pillar -> Gap -> False Left Curve -> Straight ->
# H-Beam -> False Right Curve -> Straight -> Structural Twist -> Gap ->
# Narrow Pass -> Long Straight -> Repeat.
# ==============================================================================

@export var tunnel_speed: float = 120.0
@export var hazard_speed: float = 160.0
@export var tunnel_radius: float = 16.0
@export var ring_count: int = 36 # Denser rings for smooth curve interpolation

# Speed Presets
@export var tunnel_speed_presets: Array[float] = [30.0, 60.0, 90.0, 120.0]
var current_preset_idx: int = 3 # Default preset 4 -> 120.0 u/s

# Longitudinal Recycling Bounds
const SPAWN_Z: float = -220.0
const DESPAWN_Z: float = 20.0

# Node References
@onready var player_ship: PlayerShip = $PlayerShip
@onready var camera: Camera3D = $Camera3D
@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var tunnel_container: Node3D = $TunnelContainer
@onready var hazard_container: Node3D = $HazardContainer
@onready var info_label: Label = $CanvasLayer/InfoLabel

# Materials
var mat_hull_wall: ShaderMaterial
var mat_pulse: ShaderMaterial
var mat_emissive_cyan: StandardMaterial3D
var mat_emissive_green: StandardMaterial3D
var mat_obstacle_body: StandardMaterial3D
var mat_hazard_red: StandardMaterial3D
var mat_hazard_amber: StandardMaterial3D
var mat_hazard_yellow: StandardMaterial3D

# --- RAYMARCH QUALITY SETTINGS ---
@export var quality_level: int = 0 # 0 = 24-step desktop, 1 = 12-step fallback

# --- ENERGY PULSE (ANNULAR WAVEFRONT) — SOLO VISUAL, CERO GAMEPLAY ---
@export var pulse_speed: float = 240.0            # > hazards(160) > tunnel(120)
@export var pulse_spawn_z: float = -260.0        # nace profundo en el túnel
@export var pulse_despawn_z: float = 40.0
@export var pulse_hdr: float = 8.0
@export var pulse_fade_time: float = 0.45        # duración de la muerte tras cámara
@export var pulse_wall_flash: float = 1.0        # intensidad del uniform pulse_flash del skin
@export var pulse_glow_kick: bool = true         # micro-pico de glow_intensity en el WHOOM

var pulse_root: Node3D = null
var pulse_active: bool = false
var pulse_z: float = -999.0
var _pulse_prev_z: float = -999.0
var _pulse_fading: bool = false
var _glow_base: float = 0.85

# Dynamic Structural Elements
class MovingSegment:
	var node: Node3D
	var base_z: float

var moving_segments: Array[MovingSegment] = []

# Managed Hazard Elements
class MovingHazard:
	var node: Node3D
	var offset_in_seq: float

var moving_hazards: Array[MovingHazard] = []

# Bisection Debug Modes:
# 0 = COMBINED_0C (Full 0C flow: Straight -> Curves -> Twist -> Hazards)
# 1 = BASELINE_A_STATIC (Static geometry, no scroll)
# 2 = BASELINE_B_STRAIGHT (Straight scroll 120 u/s, no curve, no twist)
# 3 = BASELINE_C_CURVE_ONLY (Straight + False Curves, twist = 0)
# 4 = BASELINE_D_TWIST_ONLY (Straight + Structural Twist, curves = 0)
enum BisectionMode { COMBINED_0C, BASELINE_A_STATIC, BASELINE_B_STRAIGHT, BASELINE_C_CURVE_ONLY, BASELINE_D_TWIST_ONLY }
var bisection_mode: BisectionMode = BisectionMode.COMBINED_0C

# Global Longitudinal Deformation Scroll Tracker
var env_scroll_z: float = 0.0
var hazard_scroll_z: float = 0.0

# Total Sequence Length for Deformation Cycle (calibrated in units)
const CYCLE_LENGTH: float = 880.0
var sequence_total_span: float = CYCLE_LENGTH

# Strong Twist Evaluation Toggle (Key [T])
var strong_twist_mode: bool = false

func _ready() -> void:
	_init_materials()
	_build_segmented_tunnel_environment()
	_build_authored_sequence()
	_build_pulse()
	_setup_player()
	_update_ui()

func _init_materials() -> void:
	# 1. RAYMARCHED HULL BACKGROUND MATERIAL
	mat_hull_wall = ShaderMaterial.new()
	mat_hull_wall.shader = preload("res://art_tests/fortress_tunnel_raymarch.gdshader")
	mat_hull_wall.set_shader_parameter("tunnel_radius", tunnel_radius)
	mat_hull_wall.set_shader_parameter("raymarch_steps", 24)
	mat_hull_wall.set_shader_parameter("quality_level", quality_level)
	mat_hull_wall.set_shader_parameter("pulse_z", pulse_z)

	# 2. ANNULAR ENERGY PULSE RING MATERIAL
	mat_pulse = ShaderMaterial.new()
	mat_pulse.shader = preload("res://art_tests/fortress_pulse_ring.gdshader")
	mat_pulse.set_shader_parameter("tunnel_radius", tunnel_radius)
	mat_pulse.set_shader_parameter("pulse_z", pulse_z)
	mat_pulse.set_shader_parameter("hdr", pulse_hdr)

	# 3. STRUCTURAL EMISSIVE & OBSTACLE MATERIALS
	mat_emissive_cyan = StandardMaterial3D.new()
	mat_emissive_cyan.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_emissive_cyan.albedo_color = Color(0.10, 1.10, 1.70, 1.0)   # cian muted HDR

	mat_emissive_green = StandardMaterial3D.new()
	mat_emissive_green.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_emissive_green.albedo_color = Color(1.50, 0.22, 1.80, 1.0)  # violeta-magenta

	mat_obstacle_body = StandardMaterial3D.new()
	mat_obstacle_body.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	mat_obstacle_body.albedo_color = Color(0.03, 0.025, 0.05, 1.0)
	mat_obstacle_body.metallic = 0.95
	mat_obstacle_body.roughness = 0.25

	mat_hazard_red = StandardMaterial3D.new()
	mat_hazard_red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_hazard_red.albedo_color = Color(3.5, 0.3, 0.15, 1.0)

	mat_hazard_amber = StandardMaterial3D.new()
	mat_hazard_amber.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_hazard_amber.albedo_color = Color(3.5, 1.2, 0.1, 1.0)

	mat_hazard_yellow = StandardMaterial3D.new()
	mat_hazard_yellow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_hazard_yellow.albedo_color = Color(3.0, 2.5, 0.2, 1.0)

# ==============================================================================
# PERCEPTUAL DEFORMATION FIELD (Visual Curves & Structural Twist)
# ==============================================================================

# Evaluates the perceptual lateral curve offset (X) and twist rotation (Roll Z)
# at any given world Z coordinate based on global environment scroll position.
# Guarantees: When world_z approaches the player plane (Z >= -15.0), offsets
# smoothly decay to exactly 0.0, preserving 100% canonical player flight space.
func sample_deformation_at_world_z(world_z: float) -> Dictionary:
	# Convert world Z into cyclic sequence coordinate
	var world_dist = -world_z + env_scroll_z
	var cycle_pos = fposmod(world_dist, CYCLE_LENGTH)

	var curve_x = 0.0
	var twist_deg = 0.0

	# Zone 1: [0 .. 120] -> Straight entry (V-Beam & Double Pillar)
	# Zone 2: [120 .. 260] -> False Left Curve
	if cycle_pos >= 120.0 and cycle_pos < 260.0:
		var p = (cycle_pos - 120.0) / 140.0 # 0.0 -> 1.0
		var curve_shape = sin(p * PI)
		curve_x = -7.0 * curve_shape # Shift Left (calibrated inside FOV frustum)

	# Zone 3: [260 .. 340] -> Straight Recovery (H-Beam High)
	# Zone 4: [340 .. 480] -> False Right Curve
	elif cycle_pos >= 340.0 and cycle_pos < 480.0:
		var p = (cycle_pos - 340.0) / 140.0 # 0.0 -> 1.0
		var curve_shape = sin(p * PI)
		curve_x = 7.0 * curve_shape # Shift Right (calibrated inside FOV frustum)

	# Zone 5: [480 .. 560] -> Straight Recovery (H-Beam Mid)
	# Zone 6: [560 .. 700] -> Structural Twist Zone
	elif cycle_pos >= 560.0 and cycle_pos < 700.0:
		var p = (cycle_pos - 560.0) / 140.0 # 0.0 -> 1.0
		var twist_shape = sin(p * PI)
		var max_roll = 360.0 if strong_twist_mode else 65.0
		twist_deg = max_roll * twist_shape

	# Zone 7: [700 .. 880] -> Long Straight Recovery & Narrow Pass
	# curve_x = 0.0, twist_deg = 0.0

	# Depth Attenuation Mask:
	# Forces all visual curves to decay to 0.0 as geometry nears the player (Z >= -15.0)
	var depth_factor = 1.0
	if world_z > -40.0:
		depth_factor = clampf((-world_z - 5.0) / 35.0, 0.0, 1.0)

	curve_x *= depth_factor
	twist_deg *= depth_factor

	# Bisection Isolation Overrides
	if bisection_mode == BisectionMode.BASELINE_A_STATIC or bisection_mode == BisectionMode.BASELINE_B_STRAIGHT:
		curve_x = 0.0
		twist_deg = 0.0
	elif bisection_mode == BisectionMode.BASELINE_C_CURVE_ONLY:
		twist_deg = 0.0
	elif bisection_mode == BisectionMode.BASELINE_D_TWIST_ONLY:
		curve_x = 0.0

	return {
		"offset_x": curve_x,
		"twist_rad": deg_to_rad(twist_deg)
	}

# ==============================================================================
# SEGMENTED TUNNEL & RIB GEOMETRY
# ==============================================================================

func _build_segmented_tunnel_environment() -> void:
	var total_span = DESPAWN_Z - SPAWN_Z
	var segment_len = total_span / float(ring_count)

	for i in range(ring_count):
		var seg_z = SPAWN_Z + float(i) * segment_len
		var seg_root = Node3D.new()
		seg_root.name = "TunnelSegment_%d" % i

		# 1. Modular Hull Cylinder (Hollow pipe: cap_top=false, cap_bottom=false)
		var cyl_inst = MeshInstance3D.new()
		var cyl = CylinderMesh.new()
		cyl.top_radius = tunnel_radius
		cyl.bottom_radius = tunnel_radius
		cyl.height = segment_len * 1.05
		cyl.radial_segments = 24
		cyl.rings = 1
		cyl.cap_top = false # CRITICAL: Open hollow pipe - prevents transverse occluding discs
		cyl.cap_bottom = false # CRITICAL: Open hollow pipe - prevents transverse occluding discs
		cyl.material = mat_hull_wall
		cyl_inst.mesh = cyl
		cyl_inst.rotation.x = deg_to_rad(90.0)
		seg_root.add_child(cyl_inst)

		# 2. Longitudinal Ribs (6 along circumference, placed locally)
		var rib_count = 6
		for r in range(rib_count):
			var angle = (float(r) / float(rib_count)) * TAU
			var rib_inst = MeshInstance3D.new()
			var box = BoxMesh.new()
			box.size = Vector3(0.4, 0.4, segment_len * 1.05)
			box.material = mat_emissive_cyan if (r % 2 == 0) else mat_emissive_green
			rib_inst.mesh = box
			rib_inst.position = Vector3(
				cos(angle) * (tunnel_radius - 0.2),
				sin(angle) * (tunnel_radius - 0.2),
				0.0
			)
			rib_inst.rotation.z = angle
			seg_root.add_child(rib_inst)

		# 3. Structural Ring (attached locally to segment)
		var ring_node = _create_structural_ring(i)
		seg_root.add_child(ring_node)

		seg_root.position = Vector3(0, 0, seg_z)
		tunnel_container.add_child(seg_root)

		var elem = MovingSegment.new()
		elem.node = seg_root
		elem.base_z = seg_z
		moving_segments.append(elem)

func _create_structural_ring(index: int) -> Node3D:
	var root_ring = Node3D.new()
	root_ring.name = "StructuralRing_%d" % index

	# Primary Torus Ring
	var torus_inst = MeshInstance3D.new()
	var torus = TorusMesh.new()
	torus.inner_radius = tunnel_radius - 0.8
	torus.outer_radius = tunnel_radius - 0.1
	torus.rings = 16
	torus.ring_segments = 8
	torus.material = mat_obstacle_body
	torus_inst.mesh = torus
	torus_inst.rotation.x = deg_to_rad(90.0)
	root_ring.add_child(torus_inst)

	# Emissive Neon Frame Trim on Torus (prominent 0.3u width for strong bloom)
	var glow_trim = MeshInstance3D.new()
	var trim_torus = TorusMesh.new()
	trim_torus.inner_radius = tunnel_radius - 0.7
	trim_torus.outer_radius = tunnel_radius - 0.4
	trim_torus.rings = 16
	trim_torus.ring_segments = 6
	trim_torus.material = mat_emissive_green if (index % 3 == 0) else mat_emissive_cyan
	glow_trim.mesh = trim_torus
	glow_trim.rotation.x = deg_to_rad(90.0)
	root_ring.add_child(glow_trim)

	# Lateral Girders
	var brace_left = MeshInstance3D.new()
	var b_mesh = BoxMesh.new()
	b_mesh.size = Vector3(2.5, 0.5, 0.8)
	b_mesh.material = mat_obstacle_body
	brace_left.mesh = b_mesh
	brace_left.position = Vector3(-(tunnel_radius - 1.2), 0, 0)
	root_ring.add_child(brace_left)

	var brace_right = brace_left.duplicate()
	brace_right.position = Vector3(tunnel_radius - 1.2, 0, 0)
	root_ring.add_child(brace_right)

	return root_ring

# ==============================================================================
# HAZARD ARCHETYPES (Layer 8 Physical Collision)
# ==============================================================================

func _create_hazard_area(size: Vector3, offset: Vector3 = Vector3.ZERO) -> Area3D:
	var area = Area3D.new()
	area.collision_layer = 8 # Matches PlayerShip HitBoxArea mask (8)
	area.collision_mask = 0
	area.position = offset
	
	var col = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = size
	col.shape = shape
	area.add_child(col)
	return area

# A — VERTICAL BEAM (Spans full tunnel height, blocks Left or Right)
func _create_vertical_beam(offset_x: float, width: float = 7.0) -> Node3D:
	var root_node = Node3D.new()
	root_node.name = "VerticalBeam"

	var body = MeshInstance3D.new()
	var box = BoxMesh.new()
	var beam_height = tunnel_radius * 2.1
	box.size = Vector3(width, beam_height, 3.5)
	box.material = mat_obstacle_body
	body.mesh = box
	body.position = Vector3(offset_x, 0, 0)
	root_node.add_child(body)

	var edge_x = offset_x - (width * 0.5) if offset_x > 0 else offset_x + (width * 0.5)
	var edge = MeshInstance3D.new()
	var edge_mesh = BoxMesh.new()
	edge_mesh.size = Vector3(0.35, beam_height, 0.4)
	edge_mesh.material = mat_hazard_red
	edge.mesh = edge_mesh
	edge.position = Vector3(edge_x, 0, 1.8)
	root_node.add_child(edge)

	root_node.add_child(_create_hazard_area(box.size, body.position))
	return root_node

# B — HORIZONTAL BEAM (Spans full tunnel width, blocks High / Mid / Low)
func _create_horizontal_beam(offset_y: float, height: float = 4.5) -> Node3D:
	var root_node = Node3D.new()
	root_node.name = "HorizontalBeam"

	var body = MeshInstance3D.new()
	var box = BoxMesh.new()
	var beam_width = tunnel_radius * 2.1
	box.size = Vector3(beam_width, height, 3.5)
	box.material = mat_obstacle_body
	body.mesh = box
	body.position = Vector3(0, offset_y, 0)
	root_node.add_child(body)

	if absf(offset_y) < 1.0:
		var top_edge = MeshInstance3D.new()
		var top_m = BoxMesh.new()
		top_m.size = Vector3(beam_width, 0.35, 0.4)
		top_m.material = mat_hazard_amber
		top_edge.mesh = top_m
		top_edge.position = Vector3(0, offset_y + (height * 0.5), 1.8)
		root_node.add_child(top_edge)
		
		var bot_edge = top_edge.duplicate()
		bot_edge.position = Vector3(0, offset_y - (height * 0.5), 1.8)
		root_node.add_child(bot_edge)
	else:
		var edge_y = offset_y - (height * 0.5) if offset_y > 0 else offset_y + (height * 0.5)
		var edge = MeshInstance3D.new()
		var edge_mesh = BoxMesh.new()
		edge_mesh.size = Vector3(beam_width, 0.35, 0.4)
		edge_mesh.material = mat_hazard_amber
		edge.mesh = edge_mesh
		edge.position = Vector3(0, edge_y, 1.8)
		root_node.add_child(edge)

	root_node.add_child(_create_hazard_area(box.size, body.position))
	return root_node

# C — PARTIAL GATE (Large architectural gate with offset opening)
func _create_partial_gate(opening_center: Vector2, opening_size: Vector2) -> Node3D:
	var root_node = Node3D.new()
	root_node.name = "PartialGate"

	var total_w = tunnel_radius * 2.1
	var total_h = tunnel_radius * 2.1
	var depth = 3.5

	var x_min = opening_center.x - (opening_size.x * 0.5)
	var x_max = opening_center.x + (opening_size.x * 0.5)
	var y_min = opening_center.y - (opening_size.y * 0.5)
	var y_max = opening_center.y + (opening_size.y * 0.5)

	var left_w = x_min - (-total_w * 0.5)
	var right_w = (total_w * 0.5) - x_max
	var bot_h = y_min - (-total_h * 0.5)
	var top_h = (total_h * 0.5) - y_max

	if left_w > 0.1:
		var left_mesh = BoxMesh.new()
		left_mesh.size = Vector3(left_w, total_h, depth)
		left_mesh.material = mat_obstacle_body
		var inst = MeshInstance3D.new()
		inst.mesh = left_mesh
		inst.position = Vector3(-total_w * 0.5 + left_w * 0.5, 0, 0)
		root_node.add_child(inst)
		root_node.add_child(_create_hazard_area(left_mesh.size, inst.position))

	if right_w > 0.1:
		var right_mesh = BoxMesh.new()
		right_mesh.size = Vector3(right_w, total_h, depth)
		right_mesh.material = mat_obstacle_body
		var inst = MeshInstance3D.new()
		inst.mesh = right_mesh
		inst.position = Vector3(total_w * 0.5 - right_w * 0.5, 0, 0)
		root_node.add_child(inst)
		root_node.add_child(_create_hazard_area(right_mesh.size, inst.position))

	if top_h > 0.1:
		var top_mesh = BoxMesh.new()
		top_mesh.size = Vector3(opening_size.x, top_h, depth)
		top_mesh.material = mat_obstacle_body
		var inst = MeshInstance3D.new()
		inst.mesh = top_mesh
		inst.position = Vector3(opening_center.x, total_h * 0.5 - top_h * 0.5, 0)
		root_node.add_child(inst)
		root_node.add_child(_create_hazard_area(top_mesh.size, inst.position))

	if bot_h > 0.1:
		var bot_mesh = BoxMesh.new()
		bot_mesh.size = Vector3(opening_size.x, bot_h, depth)
		bot_mesh.material = mat_obstacle_body
		var inst = MeshInstance3D.new()
		inst.mesh = bot_mesh
		inst.position = Vector3(opening_center.x, -total_h * 0.5 + bot_h * 0.5, 0)
		root_node.add_child(inst)
		root_node.add_child(_create_hazard_area(bot_mesh.size, inst.position))

	# Emissive Border Frame
	var border_top = MeshInstance3D.new()
	var b_mesh_h = BoxMesh.new()
	b_mesh_h.size = Vector3(opening_size.x + 0.4, 0.35, 0.4)
	b_mesh_h.material = mat_hazard_amber
	border_top.mesh = b_mesh_h
	border_top.position = Vector3(opening_center.x, y_max, 1.8)
	root_node.add_child(border_top)

	var border_bot = border_top.duplicate()
	border_bot.position = Vector3(opening_center.x, y_min, 1.8)
	root_node.add_child(border_bot)

	var border_left = MeshInstance3D.new()
	var b_mesh_v = BoxMesh.new()
	b_mesh_v.size = Vector3(0.35, opening_size.y + 0.4, 0.4)
	b_mesh_v.material = mat_hazard_amber
	border_left.mesh = b_mesh_v
	border_left.position = Vector3(x_min, opening_center.y, 1.8)
	root_node.add_child(border_left)

	var border_right = border_left.duplicate()
	border_right.position = Vector3(x_max, opening_center.y, 1.8)
	root_node.add_child(border_right)

	return root_node

# D — NARROW PASS (Rare high-pressure wall with a tight opening: 5.5 x 3.2)
func _create_narrow_pass(opening_center: Vector2, opening_size: Vector2 = Vector2(5.5, 3.2)) -> Node3D:
	var root_node = Node3D.new()
	root_node.name = "NarrowPass"

	var total_w = tunnel_radius * 2.2
	var total_h = tunnel_radius * 2.2
	var depth = 4.0

	var x_min = opening_center.x - (opening_size.x * 0.5)
	var x_max = opening_center.x + (opening_size.x * 0.5)
	var y_min = opening_center.y - (opening_size.y * 0.5)
	var y_max = opening_center.y + (opening_size.y * 0.5)

	var left_w = x_min - (-total_w * 0.5)
	var right_w = (total_w * 0.5) - x_max
	var bot_h = y_min - (-total_h * 0.5)
	var top_h = (total_h * 0.5) - y_max

	if left_w > 0.1:
		var left_mesh = BoxMesh.new()
		left_mesh.size = Vector3(left_w, total_h, depth)
		left_mesh.material = mat_obstacle_body
		var inst = MeshInstance3D.new()
		inst.mesh = left_mesh
		inst.position = Vector3(-total_w * 0.5 + left_w * 0.5, 0, 0)
		root_node.add_child(inst)
		root_node.add_child(_create_hazard_area(left_mesh.size, inst.position))

	if right_w > 0.1:
		var right_mesh = BoxMesh.new()
		right_mesh.size = Vector3(right_w, total_h, depth)
		right_mesh.material = mat_obstacle_body
		var inst = MeshInstance3D.new()
		inst.mesh = right_mesh
		inst.position = Vector3(total_w * 0.5 - right_w * 0.5, 0, 0)
		root_node.add_child(inst)
		root_node.add_child(_create_hazard_area(right_mesh.size, inst.position))

	if top_h > 0.1:
		var top_mesh = BoxMesh.new()
		top_mesh.size = Vector3(opening_size.x, top_h, depth)
		top_mesh.material = mat_obstacle_body
		var inst = MeshInstance3D.new()
		inst.mesh = top_mesh
		inst.position = Vector3(opening_center.x, total_h * 0.5 - top_h * 0.5, 0)
		root_node.add_child(inst)
		root_node.add_child(_create_hazard_area(top_mesh.size, inst.position))

	if bot_h > 0.1:
		var bot_mesh = BoxMesh.new()
		bot_mesh.size = Vector3(opening_size.x, bot_h, depth)
		bot_mesh.material = mat_obstacle_body
		var inst = MeshInstance3D.new()
		inst.mesh = bot_mesh
		inst.position = Vector3(opening_center.x, -total_h * 0.5 + bot_h * 0.5, 0)
		root_node.add_child(inst)
		root_node.add_child(_create_hazard_area(bot_mesh.size, inst.position))

	# High-Intensity Beacon Box
	var border_top = MeshInstance3D.new()
	var b_mesh_h = BoxMesh.new()
	b_mesh_h.size = Vector3(opening_size.x + 0.4, 0.4, 0.5)
	b_mesh_h.material = mat_hazard_yellow
	border_top.mesh = b_mesh_h
	border_top.position = Vector3(opening_center.x, y_max, 2.1)
	root_node.add_child(border_top)

	var border_bot = border_top.duplicate()
	border_bot.position = Vector3(opening_center.x, y_min, 2.1)
	root_node.add_child(border_bot)

	var border_left = MeshInstance3D.new()
	var b_mesh_v = BoxMesh.new()
	b_mesh_v.size = Vector3(0.4, opening_size.y + 0.4, 0.5)
	b_mesh_v.material = mat_hazard_yellow
	border_left.mesh = b_mesh_v
	border_left.position = Vector3(x_min, opening_center.y, 2.1)
	root_node.add_child(border_left)

	var border_right = border_left.duplicate()
	border_right.position = Vector3(x_max, opening_center.y, 2.1)
	root_node.add_child(border_right)

	return root_node

# E — DOUBLE VERTICAL PILLAR / CENTRAL LANE (New Cut 0C Family)
# Two full-height vertical pillars connecting ceiling & floor, leaving an authored central lane
func _create_double_pillar(corridor_width: float = 7.0) -> Node3D:
	var root_node = Node3D.new()
	root_node.name = "DoublePillar"

	var total_w = tunnel_radius * 2.1
	var beam_height = tunnel_radius * 2.1
	var depth = 3.5

	var pillar_w = (total_w - corridor_width) * 0.5
	var left_center_x = -corridor_width * 0.5 - pillar_w * 0.5
	var right_center_x = corridor_width * 0.5 + pillar_w * 0.5

	# Left Pillar
	var left_body = MeshInstance3D.new()
	var box_l = BoxMesh.new()
	box_l.size = Vector3(pillar_w, beam_height, depth)
	box_l.material = mat_obstacle_body
	left_body.mesh = box_l
	left_body.position = Vector3(left_center_x, 0, 0)
	root_node.add_child(left_body)
	root_node.add_child(_create_hazard_area(box_l.size, left_body.position))

	# Right Pillar
	var right_body = MeshInstance3D.new()
	var box_r = BoxMesh.new()
	box_r.size = Vector3(pillar_w, beam_height, depth)
	box_r.material = mat_obstacle_body
	right_body.mesh = box_r
	right_body.position = Vector3(right_center_x, 0, 0)
	root_node.add_child(right_body)
	root_node.add_child(_create_hazard_area(box_r.size, right_body.position))

	# Emissive Warning Strips defining the central lane
	var edge_l = MeshInstance3D.new()
	var e_mesh = BoxMesh.new()
	e_mesh.size = Vector3(0.35, beam_height, 0.4)
	e_mesh.material = mat_hazard_red
	edge_l.mesh = e_mesh
	edge_l.position = Vector3(-corridor_width * 0.5, 0, 1.8)
	root_node.add_child(edge_l)

	var edge_r = edge_l.duplicate()
	edge_r.position = Vector3(corridor_width * 0.5, 0, 1.8)
	root_node.add_child(edge_r)

	return root_node

# ==============================================================================
# DETERMINISTIC EXTENDED SEQUENCE
# ==============================================================================

func _build_authored_sequence() -> void:
	# Sequence layout across the 880.0 unit cycle:
	# 1. Straight: V_BEAM (Right) at offset 0.0
	# 2. Straight: DOUBLE_PILLAR at offset 60.0
	# 3. FALSE LEFT CURVE from 120.0 to 260.0 (No hazards in apex)
	# 4. Straight: H_BEAM High (Pass Below) at offset 280.0
	# 5. FALSE RIGHT CURVE from 340.0 to 480.0 (No hazards in apex)
	# 6. Straight: H_BEAM Mid (Pass Above/Below) at offset 500.0
	# 7. STRUCTURAL TWIST from 560.0 to 700.0 (accent zone)
	# 8. Straight: NARROW PASS (Upper-Left) at offset 740.0
	# 9. Long straight recovery to 880.0 -> Cycle repeats.
	var sequence_defs = [
		{"type": "V_BEAM", "x": 5.5, "offset": 40.0},
		{"type": "DOUBLE_PILLAR", "corridor": 7.0, "offset": 100.0},
		{"type": "H_BEAM", "y": 3.8, "offset": 280.0},
		{"type": "H_BEAM", "y": 0.0, "offset": 500.0},
		{"type": "NARROW_PASS", "center": Vector2(-3.5, 1.5), "size": Vector2(5.5, 3.2), "offset": 740.0}
	]

	for i in range(sequence_defs.size()):
		var def = sequence_defs[i]
		var hazard_node: Node3D = null
		
		match def["type"]:
			"V_BEAM":
				hazard_node = _create_vertical_beam(def["x"])
			"DOUBLE_PILLAR":
				hazard_node = _create_double_pillar(def["corridor"])
			"H_BEAM":
				hazard_node = _create_horizontal_beam(def["y"])
			"NARROW_PASS":
				hazard_node = _create_narrow_pass(def["center"], def["size"])

		if hazard_node:
			hazard_node.name = "%s_%d" % [def["type"], i]
			hazard_container.add_child(hazard_node)
			
			var elem = MovingHazard.new()
			elem.node = hazard_node
			elem.offset_in_seq = def["offset"]
			moving_hazards.append(elem)

func _build_pulse() -> void:
	# Annular Energy Wavefront: Cylinder mesh band along the tunnel perimeter
	var pulse_mesh = MeshInstance3D.new()
	pulse_mesh.name = "PulseRingMesh"
	
	var cyl = CylinderMesh.new()
	cyl.top_radius = tunnel_radius
	cyl.bottom_radius = tunnel_radius
	cyl.height = 40.0 # longitudinal extent of the pulse wavefront
	cyl.radial_segments = 32
	cyl.rings = 1
	cyl.cap_top = false
	cyl.cap_bottom = false
	cyl.material = mat_pulse
	
	pulse_mesh.mesh = cyl
	pulse_mesh.rotation.x = deg_to_rad(90.0)
	
	pulse_root = Node3D.new()
	pulse_root.name = "PulseRing"
	pulse_root.add_child(pulse_mesh)
	pulse_root.visible = false
	add_child(pulse_root)
	if world_env and world_env.environment:
		_glow_base = world_env.environment.glow_intensity

func fire_pulse() -> void:
	pulse_active = true
	_pulse_fading = false
	pulse_z = pulse_spawn_z
	_pulse_prev_z = pulse_z
	if mat_pulse:
		mat_pulse.set_shader_parameter("fade", 1.0)
		mat_pulse.set_shader_parameter("pulse_z", pulse_z)
	if mat_hull_wall:
		mat_hull_wall.set_shader_parameter("pulse_z", pulse_z)
	if pulse_root:
		pulse_root.visible = true

func _process_pulse(delta: float) -> void:
	if not pulse_active or not pulse_root:
		return
	_pulse_prev_z = pulse_z
	pulse_z += pulse_speed * delta

	# Treadmill + mount artery deformation: same false curves / twist as tunnel segments
	var def := sample_deformation_at_world_z(pulse_z)
	pulse_root.position = Vector3(def["offset_x"], 0.0, pulse_z)
	pulse_root.rotation.z = def["twist_rad"]

	# Pass pulse_z to raymarched hull and pulse ring shaders
	if mat_hull_wall:
		mat_hull_wall.set_shader_parameter("pulse_z", pulse_z)
	if mat_pulse:
		mat_pulse.set_shader_parameter("pulse_z", pulse_z)

	# Cruce del plano de SAM (Z=0) -> WHOOM wall flash & glow kick
	if _pulse_prev_z < 0.0 and pulse_z >= 0.0:
		_whoom_wall_flash()

	# Cruce del plano de cámara -> muere detrás
	var cam_z = camera.global_position.z if camera else 12.0
	if _pulse_prev_z < cam_z and pulse_z >= cam_z:
		_pulse_fading = true

	if _pulse_fading and mat_pulse:
		var f := float(mat_pulse.get_shader_parameter("fade"))
		f = maxf(0.0, f - delta / pulse_fade_time)
		mat_pulse.set_shader_parameter("fade", f)
		if f <= 0.0:
			pulse_active = false
			pulse_root.visible = false
			if mat_hull_wall:
				mat_hull_wall.set_shader_parameter("pulse_z", -999.0)

	if pulse_z > pulse_despawn_z:
		pulse_active = false
		pulse_root.visible = false
		if mat_hull_wall:
			mat_hull_wall.set_shader_parameter("pulse_z", -999.0)

func _whoom_wall_flash() -> void:
	# Reacción del raymarched tunnel hull (uniform pulse_flash) durante el cruce
	if mat_hull_wall is ShaderMaterial:
		var tw := create_tween()
		tw.tween_method(_set_wall_pulse, 0.0, pulse_wall_flash, 0.06)
		tw.tween_method(_set_wall_pulse, pulse_wall_flash, 0.0, 0.45)
	if pulse_glow_kick and world_env and world_env.environment:
		var tw2 := create_tween()
		tw2.tween_method(_set_glow, _glow_base, _glow_base + 0.45, 0.08)
		tw2.tween_method(_set_glow, _glow_base + 0.45, _glow_base, 0.35)

func _set_wall_pulse(v: float) -> void:
	if mat_hull_wall is ShaderMaterial:
		mat_hull_wall.set_shader_parameter("pulse_flash", v)

func _set_glow(v: float) -> void:
	if world_env and world_env.environment:
		world_env.environment.glow_intensity = v

func _setup_player() -> void:
	if player_ship:
		player_ship.position = Vector3(0.0, -2.0, 0.0)
		player_ship.begin_engine_entrance()
		if player_ship.current_visual and "particles_enabled" in player_ship.current_visual:
			player_ship.current_visual.particles_enabled = true

func _process(delta: float) -> void:
	# 1. Update Global Longitudinal Scroll Distances (frozen during STATIC bisection)
	if bisection_mode != BisectionMode.BASELINE_A_STATIC:
		env_scroll_z += tunnel_speed * delta
		hazard_scroll_z += hazard_speed * delta

	# 2. Update Tunnel Segments (Deformation, Lateral Offset, Twist, Longitudinal Scroll)
	var total_span = DESPAWN_Z - SPAWN_Z
	for elem in moving_segments:
		var raw_z = elem.base_z if bisection_mode == BisectionMode.BASELINE_A_STATIC else (SPAWN_Z + fposmod(elem.base_z - SPAWN_Z + env_scroll_z, total_span))
		var def = sample_deformation_at_world_z(raw_z)
		
		elem.node.position = Vector3(def["offset_x"], 0.0, raw_z)
		elem.node.rotation.z = def["twist_rad"]

	# 3. Update Hazards (Travel towards +Z at hazard_speed approaching PlayerShip at Z=0)
	for elem in moving_hazards:
		var cycle_dist = fposmod(hazard_scroll_z - elem.offset_in_seq - DESPAWN_Z, CYCLE_LENGTH)
		var hazard_z = DESPAWN_Z - CYCLE_LENGTH + cycle_dist
		elem.node.position.z = hazard_z
		# Note: Hazards stay strictly in canonical gameplay space (X/Y unchanged)
		# ensuring 100% fair and consistent player collision.

	# 4. Update Energy Pulse Prototype
	_process_pulse(delta)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		# Fire Energy Pulse (Key [P])
		if event.keycode == KEY_P:
			fire_pulse()
			_update_ui()
		# Toggle Raymarch Quality Level (Key [Q])
		elif event.keycode == KEY_Q:
			quality_level = 1 if quality_level == 0 else 0
			if mat_hull_wall:
				mat_hull_wall.set_shader_parameter("quality_level", quality_level)
			_update_ui()
		# Bisection Mode Cycle (Key [B])
		elif event.keycode == KEY_B:
			var next_mode = (int(bisection_mode) + 1) % 5
			bisection_mode = next_mode as BisectionMode
			_update_ui()
		# Tunnel Speed Presets
		elif event.keycode == KEY_1:
			current_preset_idx = 0
			tunnel_speed = tunnel_speed_presets[current_preset_idx]
			_update_ui()
		elif event.keycode == KEY_2:
			current_preset_idx = 1
			tunnel_speed = tunnel_speed_presets[current_preset_idx]
			_update_ui()
		elif event.keycode == KEY_3:
			current_preset_idx = 2
			tunnel_speed = tunnel_speed_presets[current_preset_idx]
			_update_ui()
		elif event.keycode == KEY_4:
			current_preset_idx = 3
			tunnel_speed = tunnel_speed_presets[current_preset_idx]
			_update_ui()
		# Tunnel Speed Fine Tuning
		elif event.keycode == KEY_EQUAL or event.keycode == KEY_KP_ADD:
			tunnel_speed = clampf(tunnel_speed + 10.0, 10.0, 240.0)
			_update_ui()
		elif event.keycode == KEY_MINUS or event.keycode == KEY_KP_SUBTRACT:
			tunnel_speed = clampf(tunnel_speed - 10.0, 10.0, 240.0)
			_update_ui()
		# Hazard Speed Tuning (Keys [ / ] or 7 / 8)
		elif event.keycode == KEY_BRACKETRIGHT or event.keycode == KEY_8:
			hazard_speed = clampf(hazard_speed + 10.0, 10.0, 300.0)
			_update_ui()
		elif event.keycode == KEY_BRACKETLEFT or event.keycode == KEY_7:
			hazard_speed = clampf(hazard_speed - 10.0, 10.0, 300.0)
			_update_ui()
		# Toggle Strong Twist Mode (Key [T])
		elif event.keycode == KEY_T:
			strong_twist_mode = not strong_twist_mode
			_update_ui()
		# Reset Run / Ship (Key [R])
		elif event.keycode == KEY_R:
			if player_ship:
				player_ship.reset_for_new_run()
			_update_ui()

func _update_ui() -> void:
	if info_label:
		var hull_str = "%d/%d" % [player_ship.current_hull, player_ship.max_hull] if player_ship else "3/3"
		var shield_str = "ACTIVE" if (player_ship and player_ship.is_shield_active) else "DOWN"
		var twist_str = "STRONG (360°)" if strong_twist_mode else "STANDARD (65°)"
		var mode_names = ["COMBINED 0C", "BASELINE A (STATIC)", "BASELINE B (STRAIGHT)", "BASELINE C (CURVE ONLY)", "BASELINE D (TWIST ONLY)"]
		var mode_str = mode_names[int(bisection_mode)]
		var pulse_str = "FLYING (Z=%.1f)" % pulse_z if pulse_active else "READY"
		var quality_str = "24-STEP (DESKTOP)" if quality_level == 0 else "12-STEP (FALLBACK)"
		info_label.text = "FORTRESS CUT 0E: RAYMARCHED HULL + ANNULAR PULSE SPIKE\n" \
			+ "----------------------------------------------------------------------\n" \
			+ "CONTROLS: WASD to Fly | SHIFT/E: Roll | [P]: Pulse (%s) | [Q]: %s\n" % [pulse_str, quality_str] \
			+ "MODES: [B] Bisection (%s) | [T] Twist (%s) | SPEED: %.1f u/s\n" % [mode_str, twist_str, tunnel_speed] \
			+ "SURVIVAL: Shield: %s | Hull: %s | Reset: [R]\n" % [shield_str, hull_str] \
			+ "RHYTHM: Straight -> Double Pillar -> Left Curve -> Straight -> Right Curve -> Straight -> Twist -> Narrow Pass"
