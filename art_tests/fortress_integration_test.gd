extends Node3D
class_name FortressIntegrationTest

# ==============================================================================
# THE LAST WARP RAIDER — FORTRESS RUN — CLEAN INTEGRATION SCENE I
#
# Answers ONE question: do the production PlayerShip, the validated oval +
# industrial Fortress hull, and real gameplay geometry read as one coherent
# level, rather than a shader study?
#
# This is NOT the research lab (art_tests/fortress_tunnel_sandbox.tscn,
# left fully untouched). This scene intentionally omits the calibration HUD,
# rectangular/oval A/B toggle, industrial pass toggle, and per-conduit
# editing controls from the lab -- the conduit values below are the accepted
# tuned baseline, authored directly as fixed shader defaults, not editable
# here.
#
# Curves/twist remain a background-shader-only illusion (see
# reference_shaders/test_reference_heavy_oval_industrial.gdshader's header
# comment for exactly how). PlayerShip and all gameplay geometry stay in
# straight, canonical coordinates; only the background hull bends. No
# PathFollow3D, no curved gameplay path, no moving camera authority.
#
# OBSTACLE GRAMMAR: the four _create_*() builders below are duplicated (not
# extracted into shared architecture) from the validated Cut 0C sandbox --
# see `git show 7c4d8d6:art_tests/fortress_tunnel_sandbox.gd` for the
# original _create_vertical_beam / _create_horizontal_beam /
# _create_partial_gate / _create_double_pillar this was copied from, adapted
# only to drop the false-curve/twist position sampling those never actually
# used for hazards anyway (hazards always stayed in canonical X/Y there too).
# ==============================================================================

@export var hazard_speed: float = 160.0 # Validated Fortress hazard approach speed

const TUNNEL_RADIUS: float = 15.5
const CYCLE_LENGTH: float = 600.0
const DESPAWN_Z: float = 20.0

enum CurveMode { STRAIGHT = 0, LEFT = 1, RIGHT = 2 }
enum TwistMode { OFF = 0, MODERATE = 1, STRONG = 2 }
var curve_mode: CurveMode = CurveMode.STRAIGHT
var twist_mode: TwistMode = TwistMode.OFF

@onready var fullscreen_quad: MeshInstance3D = $FullscreenQuad
@onready var player_ship: PlayerShip = $PlayerShip
@onready var camera: Camera3D = $Camera3D
@onready var hazard_container: Node3D = $HazardContainer
@onready var info_label: Label = $CanvasLayer/InfoLabel

var mat_hull: ShaderMaterial

var mat_obstacle_body: StandardMaterial3D
var mat_hazard_red: StandardMaterial3D
var mat_hazard_amber: StandardMaterial3D

class MovingHazard:
	var node: Node3D
	var offset_in_seq: float

var moving_hazards: Array[MovingHazard] = []
var hazard_scroll_z: float = 0.0

const SAMPLE_BUFFER_SIZE: int = 90
var frame_time_samples: Array[float] = []
var sample_insert_idx: int = 0

func _ready() -> void:
	_init_hull_material()
	_init_obstacle_materials()
	_build_sequence()
	_setup_player()
	_update_ui()

func _init_hull_material() -> void:
	mat_hull = ShaderMaterial.new()
	mat_hull.shader = preload("res://reference_shaders/test_reference_heavy_oval_industrial.gdshader")

	# Accepted visual baseline (final tuned conduit values from the manual
	# calibration pass) -- authored directly as fixed defaults, no runtime
	# editing controls in this scene.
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

func _init_obstacle_materials() -> void:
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

# ==============================================================================
# OBSTACLE GRAMMAR (duplicated from the validated Cut 0C sandbox, see header)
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

# 1 — FULL-HEIGHT VERTICAL PILLAR (blocks Left or Right)
func _create_vertical_pillar(offset_x: float, width: float = 7.0) -> Node3D:
	var root_node = Node3D.new()
	root_node.name = "VerticalPillar"

	var body = MeshInstance3D.new()
	var box = BoxMesh.new()
	var beam_height = TUNNEL_RADIUS * 2.1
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

# 2 — FULL-WIDTH HORIZONTAL BEAM (blocks High / Mid / Low)
func _create_horizontal_beam(offset_y: float, height: float = 4.5) -> Node3D:
	var root_node = Node3D.new()
	root_node.name = "HorizontalBeam"

	var body = MeshInstance3D.new()
	var box = BoxMesh.new()
	var beam_width = TUNNEL_RADIUS * 2.1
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

# 3 — PARTIAL GATE (large architectural gate with an offset opening)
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

	# Emissive border frame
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

# 4 — DOUBLE VERTICAL PILLAR / CENTRAL CORRIDOR
func _create_double_pillar(corridor_width: float = 7.0) -> Node3D:
	var root_node = Node3D.new()
	root_node.name = "DoublePillar"

	var total_w = TUNNEL_RADIUS * 2.1
	var beam_height = TUNNEL_RADIUS * 2.1
	var depth = 3.5

	var pillar_w = (total_w - corridor_width) * 0.5
	var left_center_x = -corridor_width * 0.5 - pillar_w * 0.5
	var right_center_x = corridor_width * 0.5 + pillar_w * 0.5

	var left_body = MeshInstance3D.new()
	var box_l = BoxMesh.new()
	box_l.size = Vector3(pillar_w, beam_height, depth)
	box_l.material = mat_obstacle_body
	left_body.mesh = box_l
	left_body.position = Vector3(left_center_x, 0, 0)
	root_node.add_child(left_body)
	root_node.add_child(_create_hazard_area(box_l.size, left_body.position))

	var right_body = MeshInstance3D.new()
	var box_r = BoxMesh.new()
	box_r.size = Vector3(pillar_w, beam_height, depth)
	box_r.material = mat_obstacle_body
	right_body.mesh = box_r
	right_body.position = Vector3(right_center_x, 0, 0)
	root_node.add_child(right_body)
	root_node.add_child(_create_hazard_area(box_r.size, right_body.position))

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
# DETERMINISTIC TEST LOOP (not a level -- a short repeating readability check)
# clear tunnel -> vertical pillar -> gap -> horizontal beam -> gap ->
# partial gate -> gap -> double pillar -> repeat.
# ==============================================================================

func _build_sequence() -> void:
	# Offsets deliberately avoid landing any hazard at world Z=0 when
	# hazard_scroll_z starts at 0.0 -- an offset of exactly 0 would place a
	# hazard directly on top of the player at the very first frame.
	var sequence_defs = [
		{"type": "VERTICAL_PILLAR", "x": 5.5, "offset": 50.0},
		{"type": "HORIZONTAL_BEAM", "y": 3.8, "offset": 200.0},
		{"type": "PARTIAL_GATE", "center": Vector2(-3.0, 1.0), "size": Vector2(6.0, 5.0), "offset": 350.0},
		{"type": "DOUBLE_PILLAR", "corridor": 7.0, "offset": 500.0},
	]

	for i in range(sequence_defs.size()):
		var def = sequence_defs[i]
		var hazard_node: Node3D = null

		match def["type"]:
			"VERTICAL_PILLAR":
				hazard_node = _create_vertical_pillar(def["x"])
			"HORIZONTAL_BEAM":
				hazard_node = _create_horizontal_beam(def["y"])
			"PARTIAL_GATE":
				hazard_node = _create_partial_gate(def["center"], def["size"])
			"DOUBLE_PILLAR":
				hazard_node = _create_double_pillar(def["corridor"])

		if hazard_node:
			hazard_node.name = "%s_%d" % [def["type"], i]
			hazard_container.add_child(hazard_node)

			var elem = MovingHazard.new()
			elem.node = hazard_node
			elem.offset_in_seq = def["offset"]
			moving_hazards.append(elem)
			# Position immediately -- otherwise the node sits at its default
			# Z=0 (directly on the player) until the first _process() tick.
			_update_hazard_position(elem)

func _setup_player() -> void:
	if not player_ship:
		return
	player_ship.position = Vector3(0.0, -2.0, 0.0)
	player_ship.begin_engine_entrance()
	if player_ship.current_visual and "particles_enabled" in player_ship.current_visual:
		player_ship.current_visual.particles_enabled = true

	# Real collision/damage: additive listener on the production HitBoxArea's
	# EXISTING signal (does not modify player_ship.tscn/.gd). Structural
	# hazards are plain Area3D nodes (see _create_hazard_area) which
	# player_ship.gd's own _on_hit_box_area_entered does not recognize
	# (it only handles HostileBullet / GreyboxTarget) -- so damage is routed
	# here, through the same public, already-validated take_damage() API
	# HostileBullet itself uses, guarded by the same invulnerability rules
	# take_damage() already enforces internally (Barrel Roll included).
	var hitbox = player_ship.get_node_or_null("HitBoxArea")
	if hitbox:
		hitbox.area_entered.connect(_on_structure_hit)

func _on_structure_hit(area: Area3D) -> void:
	if not area.is_in_group("fortress_structure"):
		return
	if player_ship and player_ship.has_method("take_damage"):
		player_ship.take_damage(1)

func _update_hazard_position(elem: MovingHazard) -> void:
	var cycle_dist = fposmod(hazard_scroll_z - elem.offset_in_seq - DESPAWN_Z, CYCLE_LENGTH)
	var hazard_z = DESPAWN_Z - CYCLE_LENGTH + cycle_dist
	elem.node.position.z = hazard_z
	# Hazards stay strictly in canonical gameplay space (X/Y unchanged, no
	# curve/twist sampling) -- fair, consistent player collision.

func _process(delta: float) -> void:
	hazard_scroll_z += hazard_speed * delta

	for elem in moving_hazards:
		_update_hazard_position(elem)

	_record_frame_sample(delta)
	_update_ui()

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

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		# Curve Mode Cycle ([K]: Straight -> Left -> Right -> Straight)
		if event.keycode == KEY_K:
			curve_mode = ((curve_mode + 1) % 3) as CurveMode
			_apply_curve_twist()
		# Twist Mode Cycle ([J]: Off -> Moderate -> Strong -> Off)
		elif event.keycode == KEY_J:
			twist_mode = ((twist_mode + 1) % 3) as TwistMode
			_apply_curve_twist()
		# Reset Run ([R])
		elif event.keycode == KEY_R:
			if player_ship and player_ship.has_method("reset_for_new_run"):
				player_ship.reset_for_new_run()

func _update_ui() -> void:
	if not info_label:
		return
	var avg_ms = _get_avg_frame_ms()
	var avg_fps = 1000.0 / avg_ms if avg_ms > 0.001 else 0.0
	var hull_str = "%d/%d" % [player_ship.current_hull, player_ship.max_hull] if player_ship else "-/-"

	info_label.text = "FORTRESS INTEGRATION TEST I\n" \
		+ "CURVE: %s  [K] Cycle   |   TWIST: %s  [J] Cycle\n" % [get_curve_mode_name(), get_twist_mode_name()] \
		+ "HULL: %s   |   [R] Reset Run\n" % hull_str \
		+ "FPS: %.1f  (%.2f ms)" % [avg_fps, avg_ms]
