extends Node3D
class_name FortressIntegrationTest

# ==============================================================================
# THE LAST WARP RAIDER — FORTRESS RUN — CLEAN INTEGRATION SCENE I
# CUT 0J — DESTRUCTIBLE TURRET PROOF
#
# Final Structural Grammar:
# - VERTICAL: Full-height pillar (blocks Left or Right, can host TURRET)
# - HORIZONTAL: Full-width beam (safe random Y in [-3.5, +3.5])
# - DIAGONAL_X: Two crossed diagonal beams (+45° and -45°)
# (PARTIAL_GATE and DOUBLE_PILLAR remain disabled from active grammar)
#
# Turret Rules:
# - Mount: ONLY on VERTICAL structural obstacles
# - HP: 2 (receives normal PlayerShip projectile damage)
# - Host vertical pillar survives turret destruction and remains a dangerous obstacle
# - Speed: Turret-bearing setpieces travel at 125 u/s (vs normal 160 u/s)
# - Visual: High-visibility Hazard Sunburst Amber-Yellow chassis (NOT black/near-black)
# - Charge: 0.5s telegraph with HDR energy buildup, scale pulse, and firing peak
# - Projectile: Reuses HostileBullet dealing standard damage to PlayerShip
# - Debug toggle: [T] forces turret on every VERTICAL piece for easy testing
# ==============================================================================

const HAZARD_SETPIECE_SPEED: float = 160.0 # Validated fast spatial dodge pressure speed
const ARMED_SETPIECE_SPEED: float = 60.0 # Validated slow armed combat pressure speed

# Encounter Group Selection (Cut 0M)
enum EncounterGroup { DYNAMIC = 0, FORCE_HAZARD = 1, FORCE_ARMED_V = 2, FORCE_ARMED_H = 3 }
@export var debug_encounter_group: EncounterGroup = EncounterGroup.DYNAMIC

enum ActiveGroup { HAZARD = 0, ARMED = 1 }
var current_active_group: ActiveGroup = ActiveGroup.HAZARD

# Preserved debug toggles
@export var hazard_speed: float = 160.0
@export var force_turret_on_vertical: bool = true
@export var force_turret_on_horizontal: bool = true

# Deterministic local seed for TEST EXECUTION ONLY (-1 = real randomness at runtime).
@export var debug_rng_seed: int = -1

const TUNNEL_RADIUS: float = 15.5
const SPAWN_Z: float = -220.0
const DESPAWN_Z: float = 20.0
const SETPIECE_SPACING: float = 150.0 # Validated minimum internal spacing (0.9375s @ 160 u/s)

const MIN_SETPIECE_PIECES: int = 1
const MAX_SETPIECE_PIECES: int = 3

# Retuned post-setpiece breathing cooldown (Cut 0I)
const MIN_COOLDOWN_SEC: float = 5.0
const MAX_COOLDOWN_SEC: float = 9.0

# Safe horizontal beam Y range & consecutive separation threshold
const HORIZONTAL_MIN_Y: float = -3.5
const HORIZONTAL_MAX_Y: float = 3.5
const MIN_HORIZONTAL_Y_DELTA: float = 2.0
const MAX_HORIZONTAL_Y_RETRIES: int = 6

enum CurveMode { STRAIGHT = 0, LEFT = 1, RIGHT = 2 }
enum TwistMode { OFF = 0, MODERATE = 1, STRONG = 2 }
var curve_mode: CurveMode = CurveMode.STRAIGHT
var twist_mode: TwistMode = TwistMode.OFF

enum SetpieceState { WAITING = 0, ACTIVE = 1 }
var setpiece_state: SetpieceState = SetpieceState.WAITING
var cooldown_timer: float = 0.0
var current_cooldown_target: float = 0.0
var current_setpiece_speed: float = 160.0
var current_setpiece_has_turret: bool = false

@onready var fullscreen_quad: MeshInstance3D = $FullscreenQuad
@onready var player_ship: PlayerShip = $PlayerShip
@onready var camera: Camera3D = $Camera3D
@onready var hazard_container: Node3D = $HazardContainer
@onready var info_label: Label = $CanvasLayer/InfoLabel

var mat_hull: ShaderMaterial

# --- Obstacle materials ---
var mat_obstacle_body: StandardMaterial3D
var mat_obstacle_panel: StandardMaterial3D
var mat_hazard_red: StandardMaterial3D     # vertical pillar
var mat_hazard_amber: StandardMaterial3D   # horizontal beam
var mat_hazard_cyan: StandardMaterial3D    # diagonal X
var mat_hazard_orange: StandardMaterial3D  # double pillar (preserved helper)

class ActivePiece:
	var node: Node3D
	var type: String = "" # "VERTICAL", "HORIZONTAL", "DIAGONAL_X"
	var target_y: float = 0.0
	var spawn_z: float = 0.0

var active_pieces: Array[ActivePiece] = []
var current_setpiece_count: int = 0
var total_setpieces_spawned: int = 0
var last_completed_setpiece_summary: String = "None"

var _rng := RandomNumberGenerator.new()

const SAMPLE_BUFFER_SIZE: int = 90
var frame_time_samples: Array[float] = []
var sample_insert_idx: int = 0

func _ready() -> void:
	if debug_rng_seed >= 0:
		_rng.seed = debug_rng_seed
	else:
		_rng.randomize()

	_init_hull_material()
	_init_obstacle_materials()
	_setup_player()

	# Start in WAITING state with an initial breathing cooldown
	current_cooldown_target = _rng.randf_range(MIN_COOLDOWN_SEC, MAX_COOLDOWN_SEC)
	cooldown_timer = current_cooldown_target
	setpiece_state = SetpieceState.WAITING

	_update_ui()

func _init_hull_material() -> void:
	mat_hull = ShaderMaterial.new()
	mat_hull.shader = preload("res://reference_shaders/test_reference_heavy_oval_industrial.gdshader")

	mat_hull.set_shader_parameter("tube_magenta_angle", -2.450)
	mat_hull.set_shader_parameter("tube_orange_angle", -0.690)
	mat_hull.set_shader_parameter("tube_cyan_angle", 0.690)
	mat_hull.set_shader_parameter("tube_green_angle", 2.480)
	mat_hull.set_shader_parameter("tube_magenta_width", 0.095)
	mat_hull.set_shader_parameter("tube_orange_width", 0.095)
	mat_hull.set_shader_parameter("tube_cyan_width", 0.095)
	mat_hull.set_shader_parameter("tube_green_width", 0.095)
	mat_hull.set_shader_parameter("industrial_pass_enabled", true)

	_apply_curve_twist()
	if fullscreen_quad:
		fullscreen_quad.material_override = mat_hull

func _apply_curve_twist() -> void:
	if mat_hull:
		mat_hull.set_shader_parameter("curve_mode", int(curve_mode))
		mat_hull.set_shader_parameter("twist_mode", int(twist_mode))

func are_structural_setpieces_allowed() -> bool:
	return curve_mode == CurveMode.STRAIGHT

func _init_obstacle_materials() -> void:
	mat_obstacle_body = StandardMaterial3D.new()
	mat_obstacle_body.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	mat_obstacle_body.albedo_color = Color(0.16, 0.17, 0.19, 1.0)
	mat_obstacle_body.metallic = 0.35
	mat_obstacle_body.roughness = 0.55

	mat_obstacle_panel = StandardMaterial3D.new()
	mat_obstacle_panel.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	mat_obstacle_panel.albedo_color = Color(0.24, 0.26, 0.29, 1.0)
	mat_obstacle_panel.metallic = 0.4
	mat_obstacle_panel.roughness = 0.5

	mat_hazard_red = StandardMaterial3D.new()
	mat_hazard_red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_hazard_red.albedo_color = Color(2.2, 0.18, 0.12, 1.0) # alarm red

	mat_hazard_amber = StandardMaterial3D.new()
	mat_hazard_amber.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_hazard_amber.albedo_color = Color(2.4, 1.9, 0.15, 1.0) # yellow-leaning

	mat_hazard_cyan = StandardMaterial3D.new()
	mat_hazard_cyan.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_hazard_cyan.albedo_color = Color(0.18, 2.2, 2.5, 1.0) # electric cyan for Diagonal X

	mat_hazard_orange = StandardMaterial3D.new()
	mat_hazard_orange.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_hazard_orange.albedo_color = Color(2.6, 0.5, 0.08, 1.0) # burnt orange-red

# ==============================================================================
# OBSTACLE BUILDERS
# ==============================================================================

func _create_hazard_area(size: Vector3, offset: Vector3 = Vector3.ZERO) -> Area3D:
	var area = Area3D.new()
	area.collision_layer = 8 # Matches PlayerShip HitBoxArea mask (8)
	area.collision_mask = 0
	area.position = offset
	area.add_to_group("fortress_structure")

	var col = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = size
	col.shape = shape
	area.add_child(col)
	return area

func _add_dressed_slab(parent: Node3D, size: Vector3, pos: Vector3) -> Dictionary:
	var body = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = size
	box.material = mat_obstacle_body
	body.mesh = box
	body.position = pos
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(body)

	var panel = MeshInstance3D.new()
	var panel_mesh = BoxMesh.new()
	panel_mesh.size = Vector3(size.x * 0.65, size.y * 0.7, 0.15)
	panel_mesh.material = mat_obstacle_panel
	panel.mesh = panel_mesh
	panel.position = pos + Vector3(0.0, 0.0, size.z * 0.5 + 0.08)
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(panel)

	return {"body": body, "panel": panel}

func _add_frame_ring(parent: Node3D, center: Vector2, size: Vector2, margin: float, thickness: float, mat: Material, z: float) -> void:
	var half_w = size.x * 0.5 + margin
	var half_h = size.y * 0.5 + margin

	var top = MeshInstance3D.new()
	var top_m = BoxMesh.new()
	top_m.size = Vector3(size.x + margin * 2.0 + thickness, thickness, 0.4)
	top_m.material = mat
	top.mesh = top_m
	top.position = Vector3(center.x, center.y + half_h, z)
	top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(top)

	var bottom = top.duplicate()
	bottom.position = Vector3(center.x, center.y - half_h, z)
	parent.add_child(bottom)

	var left = MeshInstance3D.new()
	var left_m = BoxMesh.new()
	left_m.size = Vector3(thickness, size.y + margin * 2.0, 0.4)
	left_m.material = mat
	left.mesh = left_m
	left.position = Vector3(center.x - half_w, center.y, z)
	left.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(left)

	var right = left.duplicate()
	right.position = Vector3(center.x + half_w, center.y, z)
	parent.add_child(right)

# 1 — FULL-HEIGHT VERTICAL PILLAR (blocks Left or Right, optional TURRET host)
func _create_vertical_pillar(offset_x: float, width: float = 7.0, with_turret: bool = false, host_speed: float = 60.0) -> Node3D:
	var root_node = Node3D.new()
	root_node.name = "VerticalPillar"

	var beam_height = TUNNEL_RADIUS * 2.1
	var size = Vector3(width, beam_height, 3.5)
	var pos = Vector3(offset_x, 0, 0)
	_add_dressed_slab(root_node, size, pos)
	root_node.add_child(_create_hazard_area(size, pos))

	var edge_x = offset_x - (width * 0.5) if offset_x > 0 else offset_x + (width * 0.5)
	var edge = MeshInstance3D.new()
	var edge_mesh = BoxMesh.new()
	edge_mesh.size = Vector3(0.35, beam_height, 0.4)
	edge_mesh.material = mat_hazard_red
	edge.mesh = edge_mesh
	edge.position = Vector3(edge_x, 0, 1.8)
	edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root_node.add_child(edge)

	# CUT 0J/0K/0L/0M: Destructible Turret mounted on inner facing corridor flank (RED)
	if with_turret:
		var turret_script = preload("res://src/fortress_turret.gd")
		var turret = turret_script.new()
		turret.name = "FortressTurret"
		turret.palette_theme = FortressTurret.PaletteTheme.RED
		turret.initial_stagger_delay = 0.0
		turret.host_speed = host_speed
		turret.muzzle_speed = 38.0
		turret.latest_charge_start_z = -70.0
		
		# Inner edge facing the corridor:
		# If pillar is on the right (+5.5), inner edge is at -width/2 relative to pillar
		# If pillar is on the left (-5.5), inner edge is at +width/2 relative to pillar
		var mount_local_x = offset_x + (-width * 0.5 + 0.3 if offset_x > 0 else width * 0.5 - 0.3)
		turret.position = Vector3(mount_local_x, 0.0, 0.0)
		root_node.add_child(turret)

	return root_node

# 2 — FULL-WIDTH HORIZONTAL BEAM (optional TWIN YELLOW TURRETS)
func _create_horizontal_beam(offset_y: float, height: float = 4.5, with_turrets: bool = false, host_speed: float = 60.0) -> Dictionary:
	var root_node = Node3D.new()
	root_node.name = "HorizontalBeam"

	var beam_width = TUNNEL_RADIUS * 2.1
	var size = Vector3(beam_width, height, 3.5)
	var pos = Vector3(0, offset_y, 0)
	var slab = _add_dressed_slab(root_node, size, pos)
	var hazard_area = _create_hazard_area(size, pos)
	root_node.add_child(hazard_area)

	var top_edge = MeshInstance3D.new()
	var top_m = BoxMesh.new()
	top_m.size = Vector3(beam_width, 0.35, 0.4)
	top_m.material = mat_hazard_amber
	top_edge.mesh = top_m
	top_edge.position = Vector3(0, offset_y + (height * 0.5), 1.8)
	top_edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root_node.add_child(top_edge)

	var bot_edge = MeshInstance3D.new()
	var bot_m = BoxMesh.new()
	bot_m.size = Vector3(beam_width, 0.35, 0.4)
	bot_m.material = mat_hazard_amber
	bot_edge.mesh = bot_m
	bot_edge.position = Vector3(0, offset_y - (height * 0.5), 1.8)
	bot_edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root_node.add_child(bot_edge)

	var turret_l: Node3D = null
	var turret_r: Node3D = null

	# CUT 0K/0L/0M: Destructible Twin Turrets mounted at Left (-7.5) and Right (+7.5)
	if with_turrets:
		var turret_script = preload("res://src/fortress_turret.gd")
		
		# Left Turret (Yellow palette, stagger delay 0.0s)
		var turret_left = turret_script.new()
		turret_left.name = "FortressTurret_Left"
		turret_left.palette_theme = FortressTurret.PaletteTheme.YELLOW
		turret_left.initial_stagger_delay = 0.0
		turret_left.host_speed = host_speed
		turret_left.muzzle_speed = 38.0
		turret_left.latest_charge_start_z = -70.0
		turret_left.position = Vector3(-7.5, offset_y, 0.0)
		root_node.add_child(turret_left)
		turret_l = turret_left

		# Right Turret (Yellow palette, stagger delay 0.30s)
		var turret_right = turret_script.new()
		turret_right.name = "FortressTurret_Right"
		turret_right.palette_theme = FortressTurret.PaletteTheme.YELLOW
		turret_right.initial_stagger_delay = 0.30
		turret_right.host_speed = host_speed
		turret_right.muzzle_speed = 38.0
		turret_right.latest_charge_start_z = -70.0
		turret_right.position = Vector3(7.5, offset_y, 0.0)
		root_node.add_child(turret_right)
		turret_r = turret_right

	var body: MeshInstance3D = slab.body
	var panel: MeshInstance3D = slab.panel
	var reposition_y = func(new_y: float) -> void:
		body.position.y = new_y
		panel.position.y = new_y
		top_edge.position.y = new_y + (height * 0.5)
		bot_edge.position.y = new_y - (height * 0.5)
		hazard_area.position.y = new_y
		if turret_l and is_instance_valid(turret_l):
			turret_l.position.y = new_y
		if turret_r and is_instance_valid(turret_r):
			turret_r.position.y = new_y

	return {"node": root_node, "reposition_y": reposition_y}

# 3 — DIAGONAL X (two crossed 45-degree beams: \ + / = X)
func _create_diagonal_x(beam_thickness: float = 3.2) -> Node3D:
	var root_node = Node3D.new()
	root_node.name = "DiagonalX"

	var beam_len = TUNNEL_RADIUS * 2.8 # ~43.4 units, extends deep past hull
	var depth = 3.5

	# Two crossed diagonal arms: +45 deg and -45 deg
	for rot_deg in [45.0, -45.0]:
		var arm = Node3D.new()
		arm.rotation.z = deg_to_rad(rot_deg)

		var size = Vector3(beam_thickness, beam_len, depth)
		_add_dressed_slab(arm, size, Vector3.ZERO)
		arm.add_child(_create_hazard_area(size, Vector3.ZERO))

		var half_w = beam_thickness * 0.5
		for side in [-1.0, 1.0]:
			var edge = MeshInstance3D.new()
			var edge_mesh = BoxMesh.new()
			edge_mesh.size = Vector3(0.35, beam_len, 0.4)
			edge_mesh.material = mat_hazard_cyan
			edge.mesh = edge_mesh
			edge.position = Vector3(side * half_w, 0.0, 1.8)
			edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			arm.add_child(edge)

		root_node.add_child(arm)

	return root_node

# 4 — PARTIAL GATE (preserved helper, disabled from active grammar in Cut 0H/0I)
func _create_partial_gate(opening_center: Vector2, opening_size: Vector2) -> Node3D:
	var root_node = Node3D.new()
	root_node.name = "PartialGate"

	var total_w = TUNNEL_RADIUS * 2.1
	var total_h = TUNNEL_RADIUS * 2.1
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
		var size = Vector3(left_w, total_h, depth)
		var pos = Vector3(-total_w * 0.5 + left_w * 0.5, 0, 0)
		_add_dressed_slab(root_node, size, pos)
		root_node.add_child(_create_hazard_area(size, pos))

	if right_w > 0.1:
		var size = Vector3(right_w, total_h, depth)
		var pos = Vector3(total_w * 0.5 - right_w * 0.5, 0, 0)
		_add_dressed_slab(root_node, size, pos)
		root_node.add_child(_create_hazard_area(size, pos))

	if top_h > 0.1:
		var size = Vector3(opening_size.x, top_h, depth)
		var pos = Vector3(opening_center.x, total_h * 0.5 - top_h * 0.5, 0)
		_add_dressed_slab(root_node, size, pos)
		root_node.add_child(_create_hazard_area(size, pos))

	if bot_h > 0.1:
		var size = Vector3(opening_size.x, bot_h, depth)
		var pos = Vector3(opening_center.x, -total_h * 0.5 + bot_h * 0.5, 0)
		_add_dressed_slab(root_node, size, pos)
		root_node.add_child(_create_hazard_area(size, pos))

	_add_frame_ring(root_node, opening_center, opening_size, 0.0, 0.55, mat_hazard_amber, 1.8)
	_add_frame_ring(root_node, opening_center, opening_size, 1.3, 0.5, mat_obstacle_panel, 1.72)

	return root_node

# 5 — DOUBLE VERTICAL PILLAR (preserved helper, disabled from active grammar in Cut 0H/0I)
func _create_double_pillar(corridor_width: float = 7.0) -> Node3D:
	var root_node = Node3D.new()
	root_node.name = "DoublePillar"

	var total_w = TUNNEL_RADIUS * 2.1
	var beam_height = TUNNEL_RADIUS * 2.1
	var depth = 3.5

	var pillar_w = (total_w - corridor_width) * 0.5
	var left_center_x = -corridor_width * 0.5 - pillar_w * 0.5
	var right_center_x = corridor_width * 0.5 + pillar_w * 0.5

	for side_x in [left_center_x, right_center_x]:
		var size = Vector3(pillar_w, beam_height, depth)
		var pos = Vector3(side_x, 0, 0)
		_add_dressed_slab(root_node, size, pos)
		root_node.add_child(_create_hazard_area(size, pos))

	var edge_l = MeshInstance3D.new()
	var e_mesh = BoxMesh.new()
	e_mesh.size = Vector3(0.35, beam_height, 0.4)
	e_mesh.material = mat_hazard_orange
	edge_l.mesh = e_mesh
	edge_l.position = Vector3(-corridor_width * 0.5, 0, 1.8)
	edge_l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root_node.add_child(edge_l)

	var edge_r = edge_l.duplicate()
	edge_r.position = Vector3(corridor_width * 0.5, 0, 1.8)
	root_node.add_child(edge_r)

	return root_node

# ==============================================================================
# SETPIECE RHYTHM & TURRET SYSTEM (CUT 0J)
# ==============================================================================

func _pick_horizontal_y(has_prev: bool, prev_y: float) -> float:
	if not has_prev:
		return clampf(_rng.randf_range(HORIZONTAL_MIN_Y, HORIZONTAL_MAX_Y), HORIZONTAL_MIN_Y, HORIZONTAL_MAX_Y)

	var candidate_y: float = 0.0
	var found_valid: bool = false

	for attempt in range(MAX_HORIZONTAL_Y_RETRIES):
		candidate_y = clampf(_rng.randf_range(HORIZONTAL_MIN_Y, HORIZONTAL_MAX_Y), HORIZONTAL_MIN_Y, HORIZONTAL_MAX_Y)
		if absf(candidate_y - prev_y) >= MIN_HORIZONTAL_Y_DELTA:
			found_valid = true
			break

	if not found_valid:
		if absf(HORIZONTAL_MAX_Y - prev_y) >= absf(HORIZONTAL_MIN_Y - prev_y):
			candidate_y = HORIZONTAL_MAX_Y
		else:
			candidate_y = HORIZONTAL_MIN_Y

	return clampf(candidate_y, HORIZONTAL_MIN_Y, HORIZONTAL_MAX_Y)

func _spawn_next_setpiece() -> void:
	if not are_structural_setpieces_allowed():
		return

	_clear_active_pieces()

	var is_armed: bool = false
	match debug_encounter_group:
		EncounterGroup.FORCE_HAZARD:
			is_armed = false
		EncounterGroup.FORCE_ARMED_V, EncounterGroup.FORCE_ARMED_H:
			is_armed = true
		EncounterGroup.DYNAMIC:
			is_armed = (_rng.randf() < 0.5)

	var summary_types: Array[String] = []

	if not is_armed:
		# ----------------------------------------------------------------------
		# 1. HAZARD SETPIECE (160 u/s, 1..3 pieces, 0 turrets)
		# ----------------------------------------------------------------------
		current_active_group = ActiveGroup.HAZARD
		current_setpiece_speed = HAZARD_SETPIECE_SPEED
		current_setpiece_has_turret = false
		current_setpiece_count = _rng.randi_range(MIN_SETPIECE_PIECES, MAX_SETPIECE_PIECES)

		const HAZARD_FAMILIES = ["VERTICAL", "HORIZONTAL", "DIAGONAL_X"]
		var prev_was_horizontal: bool = false
		var prev_horizontal_y: float = 0.0

		for i in range(current_setpiece_count):
			var family_idx = _rng.randi_range(0, 2)
			var piece_type = HAZARD_FAMILIES[family_idx]
			var piece_node: Node3D = null
			var chosen_y: float = 0.0

			match piece_type:
				"HORIZONTAL":
					chosen_y = _pick_horizontal_y(prev_was_horizontal, prev_horizontal_y)
					var built = _create_horizontal_beam(chosen_y, 4.5, false, HAZARD_SETPIECE_SPEED)
					piece_node = built["node"]
					prev_was_horizontal = true
					prev_horizontal_y = chosen_y
					summary_types.append("H(y=%.1f)" % chosen_y)
				"VERTICAL":
					var offset_x = 5.5 if _rng.randf() < 0.5 else -5.5
					piece_node = _create_vertical_pillar(offset_x, 7.0, false, HAZARD_SETPIECE_SPEED)
					prev_was_horizontal = false
					summary_types.append("V(x=%.1f)" % offset_x)
				"DIAGONAL_X":
					piece_node = _create_diagonal_x()
					prev_was_horizontal = false
					summary_types.append("X")

			if piece_node:
				piece_node.name = "HazardPiece_%d_%s" % [i, piece_type]
				var piece_spawn_z = SPAWN_Z - float(i) * SETPIECE_SPACING
				piece_node.position = Vector3(0.0, 0.0, piece_spawn_z)
				if hazard_container:
					hazard_container.add_child(piece_node)

				var ap = ActivePiece.new()
				ap.node = piece_node
				ap.type = piece_type
				ap.target_y = chosen_y
				ap.spawn_z = piece_spawn_z
				active_pieces.append(ap)

	else:
		# ----------------------------------------------------------------------
		# 2. ARMED SETPIECE (60 u/s, 1 host structure, combat pressure)
		# ----------------------------------------------------------------------
		current_active_group = ActiveGroup.ARMED
		current_setpiece_speed = ARMED_SETPIECE_SPEED
		current_setpiece_has_turret = true
		current_setpiece_count = 1

		var pick_vertical: bool = true
		if debug_encounter_group == EncounterGroup.FORCE_ARMED_V:
			pick_vertical = true
		elif debug_encounter_group == EncounterGroup.FORCE_ARMED_H:
			pick_vertical = false
		else:
			pick_vertical = (_rng.randf() < 0.5)

		var piece_node: Node3D = null
		var piece_type: String = ""
		var chosen_y: float = 0.0

		if pick_vertical:
			piece_type = "VERTICAL_ARMED"
			var offset_x = 5.5 if _rng.randf() < 0.5 else -5.5
			piece_node = _create_vertical_pillar(offset_x, 7.0, true, ARMED_SETPIECE_SPEED)
			summary_types.append("V-ARMED(x=%.1f)" % offset_x)
		else:
			piece_type = "HORIZONTAL_ARMED"
			chosen_y = clampf(_rng.randf_range(HORIZONTAL_MIN_Y, HORIZONTAL_MAX_Y), HORIZONTAL_MIN_Y, HORIZONTAL_MAX_Y)
			var built = _create_horizontal_beam(chosen_y, 4.5, true, ARMED_SETPIECE_SPEED)
			piece_node = built["node"]
			summary_types.append("H-ARMED-2x(y=%.1f)" % chosen_y)

		if piece_node:
			piece_node.name = "ArmedPiece_0_%s" % piece_type
			piece_node.position = Vector3(0.0, 0.0, SPAWN_Z)
			if hazard_container:
				hazard_container.add_child(piece_node)

			var ap = ActivePiece.new()
			ap.node = piece_node
			ap.type = piece_type
			ap.target_y = chosen_y
			ap.spawn_z = SPAWN_Z
			active_pieces.append(ap)

	total_setpieces_spawned += 1
	var group_label = "HAZARD" if current_active_group == ActiveGroup.HAZARD else "ARMED"
	last_completed_setpiece_summary = "[%s] %s" % [group_label, " -> ".join(summary_types)]
	setpiece_state = SetpieceState.ACTIVE

func _clear_active_pieces() -> void:
	for ap in active_pieces:
		if is_instance_valid(ap.node):
			ap.node.queue_free()
	active_pieces.clear()

func _on_setpiece_completed() -> void:
	_clear_active_pieces()
	current_setpiece_speed = HAZARD_SETPIECE_SPEED
	current_setpiece_has_turret = false
	current_cooldown_target = _rng.randf_range(MIN_COOLDOWN_SEC, MAX_COOLDOWN_SEC)
	cooldown_timer = current_cooldown_target
	setpiece_state = SetpieceState.WAITING

func _setup_player() -> void:
	if not player_ship:
		return
	player_ship.position = Vector3(0.0, -2.0, 0.0)
	player_ship.begin_engine_entrance()
	if player_ship.current_visual and "particles_enabled" in player_ship.current_visual:
		player_ship.current_visual.particles_enabled = true

	var hitbox = player_ship.get_node_or_null("HitBoxArea")
	if hitbox:
		hitbox.area_entered.connect(_on_structure_hit)

func _on_structure_hit(area: Area3D) -> void:
	if not area.is_in_group("fortress_structure"):
		return
	if player_ship and player_ship.has_method("take_damage"):
		player_ship.take_damage(1)

func _process(delta: float) -> void:
	_process_aiming()

	match setpiece_state:
		SetpieceState.WAITING:
			cooldown_timer = maxf(0.0, cooldown_timer - delta)
			if cooldown_timer <= 0.0 and are_structural_setpieces_allowed():
				_spawn_next_setpiece()

		SetpieceState.ACTIVE:
			var all_completed: bool = true
			for ap in active_pieces:
				if is_instance_valid(ap.node):
					# All pieces in the setpiece share the exact same speed (125 or 160 u/s)
					ap.node.position.z += current_setpiece_speed * delta
					if ap.node.position.z < DESPAWN_Z:
						all_completed = false

			if all_completed and active_pieces.size() > 0:
				_on_setpiece_completed()

	_record_frame_sample(delta)
	_update_ui()

func _process_aiming() -> void:
	if not camera or not player_ship:
		return
	var mouse_pos = get_viewport().get_mouse_position()
	var ray_origin = camera.project_ray_origin(mouse_pos)
	var ray_dir = camera.project_ray_normal(mouse_pos)

	# Raycast against TargetArea (Collision Layer 16) or default aim depth
	var space_state = get_world_3d().direct_space_state
	var ray_query = PhysicsRayQueryParameters3D.create(ray_origin, ray_origin + ray_dir * 250.0, 16)
	ray_query.collide_with_areas = true
	ray_query.collide_with_bodies = false
	var ray_hit = space_state.intersect_ray(ray_query)

	var aim_world_pos: Vector3
	if not ray_hit.is_empty():
		var collider = ray_hit.get("collider")
		if collider is Area3D:
			aim_world_pos = collider.global_position
	else:
		var target_z = camera.global_position.z - 52.0
		if absf(ray_dir.z) > 0.0001:
			var t = (target_z - ray_origin.z) / ray_dir.z
			aim_world_pos = ray_origin + ray_dir * t
		else:
			aim_world_pos = ray_origin + ray_dir * 52.0

	player_ship.set_aim_target(aim_world_pos)

func _record_frame_sample(delta: float) -> void:
	if frame_time_samples.size() < SAMPLE_BUFFER_SIZE:
		frame_time_samples.append(delta)
	else:
		frame_time_samples[sample_insert_idx] = delta
		sample_insert_idx = (sample_insert_idx + 1) % SAMPLE_BUFFER_SIZE

func _get_avg_frame_ms() -> float:
	if frame_time_samples.is_empty():
		return 0.0
	var total = 0.0
	for dt in frame_time_samples:
		total += dt
	return (total / float(frame_time_samples.size())) * 1000.0

func get_curve_mode_name() -> String:
	match curve_mode:
		CurveMode.STRAIGHT: return "STRAIGHT"
		CurveMode.LEFT: return "LEFT"
		CurveMode.RIGHT: return "RIGHT"
	return "UNKNOWN"

func get_twist_mode_name() -> String:
	match twist_mode:
		TwistMode.OFF: return "OFF"
		TwistMode.MODERATE: return "MODERATE"
		TwistMode.STRONG: return "STRONG"
	return "UNKNOWN"

func get_structure_status_name() -> String:
	return "ENABLED" if are_structural_setpieces_allowed() else "CURVE SUPPRESSED"

func get_state_name() -> String:
	match setpiece_state:
		SetpieceState.WAITING:
			if not are_structural_setpieces_allowed() and cooldown_timer <= 0.0:
				return "WAITING (Suppressed by Curve - Ready)"
			return "WAITING (Cooldown: %.1fs / %.1fs)" % [maxf(0.0, cooldown_timer), current_cooldown_target]
		SetpieceState.ACTIVE:
			return "ACTIVE (Burst of %d @ %.0f u/s: %s)" % [current_setpiece_count, current_setpiece_speed, last_completed_setpiece_summary]
	return "UNKNOWN"

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		# Encounter Group Hotkeys ([1]: Force Hazard, [2]: Force Armed V, [3]: Force Armed H, [0]: Dynamic)
		if event.keycode == KEY_1:
			debug_encounter_group = EncounterGroup.FORCE_HAZARD
		elif event.keycode == KEY_2:
			debug_encounter_group = EncounterGroup.FORCE_ARMED_V
		elif event.keycode == KEY_3:
			debug_encounter_group = EncounterGroup.FORCE_ARMED_H
		elif event.keycode == KEY_0:
			debug_encounter_group = EncounterGroup.DYNAMIC
		# Cycle Encounter Group ([T])
		elif event.keycode == KEY_T:
			debug_encounter_group = ((debug_encounter_group + 1) % 4) as EncounterGroup
		# Curve Mode Cycle ([K]: Straight -> Left -> Right -> Straight)
		elif event.keycode == KEY_K:
			curve_mode = ((curve_mode + 1) % 3) as CurveMode
			_apply_curve_twist()
		# Twist Mode Cycle ([J]: Off -> Moderate -> Strong -> Off)
		elif event.keycode == KEY_J:
			twist_mode = ((twist_mode + 1) % 3) as TwistMode
			_apply_curve_twist()
		# Force Immediate Setpiece Trigger ([Space] for testing/debug)
		elif event.keycode == KEY_SPACE:
			if are_structural_setpieces_allowed():
				_spawn_next_setpiece()
		# Reset Run ([R])
		elif event.keycode == KEY_R:
			if player_ship and player_ship.has_method("reset_for_new_run"):
				player_ship.reset_for_new_run()
			_clear_active_pieces()
			current_setpiece_speed = HAZARD_SETPIECE_SPEED
			current_setpiece_has_turret = false
			current_cooldown_target = _rng.randf_range(MIN_COOLDOWN_SEC, MAX_COOLDOWN_SEC)
			cooldown_timer = current_cooldown_target
			setpiece_state = SetpieceState.WAITING

func _update_ui() -> void:
	if not info_label:
		return
	var avg_ms = _get_avg_frame_ms()
	var avg_fps = 1000.0 / avg_ms if avg_ms > 0.001 else 0.0
	var hull_str = "%d/%d" % [player_ship.current_hull, player_ship.max_hull] if player_ship else "-/-"
	
	var mode_name = ""
	match debug_encounter_group:
		EncounterGroup.DYNAMIC: mode_name = "DYNAMIC (50/50)"
		EncounterGroup.FORCE_HAZARD: mode_name = "FORCE HAZARD (160u/s)"
		EncounterGroup.FORCE_ARMED_V: mode_name = "FORCE ARMED VERT (60u/s)"
		EncounterGroup.FORCE_ARMED_H: mode_name = "FORCE ARMED HORIZ (60u/s)"

	var group_name = "HAZARD (160 u/s)" if current_active_group == ActiveGroup.HAZARD else "ARMED (60 u/s)"

	info_label.text = "FORTRESS CUT 0M: ARMED SETPIECE GROUP\n" \
		+ "MODE: %s [1:Haz, 2:ArmV, 3:ArmH, 0/T:Cyc]  |  STRUCTURES: %s\n" % [mode_name, get_structure_status_name()] \
		+ "ACTIVE: %s  |  BURST SPEED: %.0f u/s\n" % [group_name, current_setpiece_speed] \
		+ "BALLISTICS: Host: %.0f u/s + Muzzle: 38.0 u/s => World: ~%.0f u/s | Cooldown: 2.2s\n" % [current_setpiece_speed, current_setpiece_speed + 38.0] \
		+ "STATE: %s\n" % get_state_name() \
		+ "ENCOUNTER: %s  |  TOTAL: %d\n" % [last_completed_setpiece_summary, total_setpieces_spawned] \
		+ "CURVE: %s [K]  |  TWIST: %s [J]  |  HULL: %s  [R] Reset\n" % [get_curve_mode_name(), get_twist_mode_name(), hull_str] \
		+ "AIM/FIRE: Mouse / Left-Click  |  FPS: %.1f (%.2f ms)" % [avg_fps, avg_ms]

