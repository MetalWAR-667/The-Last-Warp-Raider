extends GreyboxTarget
class_name FortressCoreStabilizer

# ==============================================================================
# CUT 4 — FORTRESS CORE / SINGLE STABILIZER / FINAL-SEQUENCE GATE
#
# "THE STABILIZER IS ITS WEAK POINT." A GreyboxTarget subclass built entirely
# in code, mirroring the EXISTING FortressTurret pattern (src/fortress_turret.gd)
# exactly -- not a new architecture. Reusing GreyboxTarget (rather than a
# duck-typed lookalike) is required, not a stylistic choice: both the reticle
# raycast (FortressStage._process_aiming_and_reticle, Layer 16) and
# PlayerLaser's hit detection (_on_area_entered) do a hard `is GreyboxTarget`
# type check with no duck-typed fallback, so anything the player can target
# and damage with existing fire MUST be a real GreyboxTarget (or subclass).
#
# Deliberately NOT reused: any of the 5 archetype flight patterns / AI states.
# _process() is fully overridden below to do ONLY a readability pulse --
# no movement, no hunting, no evasion, no shooting. "SEE IT -> TARGET IT ->
# SHOOT IT -> BOOM -> GET OUT."
# ==============================================================================

const STABILIZER_MAX_HP: int = 2
const STABILIZER_RADIUS: float = 2.6
# CUT 5 (FORTRESS CLIMAX) VISUAL CORRECTIVE: changed from the CUT 4 cyan-white
# identity to unmistakable HOSTILE RED -- "SEE IT -> SHOOT IT" must read as a
# threat, not a curiosity. Still visually distinct from the Core's own warm
# amber glow (src/fortress_core.gd) and kept at the CUT 4 offset position so
# it stays clearly separated from the Core's bloom (see FortressStage's
# STABILIZER_POSITION comment).
const CORE_COLOR := Color(3.2, 0.12, 0.1, 1.0) # Saturated HDR red body
const RING_COLOR := Color(3.6, 0.25, 0.15, 1.0) # Slightly hotter red collar
const PULSE_SPEED: float = 3.0
const PULSE_AMOUNT: float = 0.6

var body_mesh: MeshInstance3D
var ring_mesh: MeshInstance3D
var body_mat: StandardMaterial3D
var ring_mat: StandardMaterial3D
var flash_hit_timer: float = 0.0
var _elapsed: float = 0.0

func _init() -> void:
	# Satisfy base class GreyboxTarget @onready node references, exactly like
	# FortressTurret._init() does.
	var vr = Node3D.new()
	vr.name = "VisualRoot"
	add_child(vr)
	var cs = CollisionShape3D.new()
	cs.name = "CollisionShape3D"
	add_child(cs)

func _ready() -> void:
	# Deliberately does NOT call super._ready() -- that pipeline auto-resolves
	# an ARCHETYPE_CONFIGS resource and would overwrite max_health/can_shoot
	# with archetype defaults (same reason FortressTurret bypasses it too).
	archetype = Archetype.INTERCEPTOR # cyan burst-color match on destruction; cosmetic label only, see FortressStage's arch_name override
	max_health = STABILIZER_MAX_HP
	health = STABILIZER_MAX_HP
	can_shoot = false
	is_required_target = false

	collision_layer = 4
	collision_mask = 0

	_init_materials()
	_build_geometry()
	_setup_collision()

func _init_materials() -> void:
	body_mat = StandardMaterial3D.new()
	body_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	body_mat.albedo_color = CORE_COLOR

	ring_mat = StandardMaterial3D.new()
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.albedo_color = RING_COLOR

	hit_mat = StandardMaterial3D.new()
	hit_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hit_mat.albedo_color = Color(3.5, 3.5, 3.5, 1.0)

func _build_geometry() -> void:
	var sphere = SphereMesh.new()
	sphere.radius = STABILIZER_RADIUS
	sphere.height = STABILIZER_RADIUS * 2.0
	body_mesh = MeshInstance3D.new()
	body_mesh.name = "StabilizerCore"
	body_mesh.mesh = sphere
	body_mesh.material_override = body_mat
	visual_root.add_child(body_mesh)

	var torus = TorusMesh.new()
	torus.inner_radius = STABILIZER_RADIUS * 1.25
	torus.outer_radius = STABILIZER_RADIUS * 1.55
	ring_mesh = MeshInstance3D.new()
	ring_mesh.name = "StabilizerCollar"
	ring_mesh.mesh = torus
	ring_mesh.material_override = ring_mat
	ring_mesh.rotation = Vector3(deg_to_rad(90.0), 0.0, 0.0)
	visual_root.add_child(ring_mesh)

func _setup_collision() -> void:
	var sphere_shape = SphereShape3D.new()
	sphere_shape.radius = STABILIZER_RADIUS * 1.1
	collision_shape.shape = sphere_shape

	var target_area = Area3D.new()
	target_area.name = "TargetArea"
	target_area.collision_layer = 16
	target_area.collision_mask = 0
	var target_col = CollisionShape3D.new()
	target_col.shape = sphere_shape
	target_area.add_child(target_col)
	add_child(target_area)

# Deliberately fully overridden: no lifecycle/flight/shooting from the base
# class runs here -- only a small readability pulse and hit-flash decay.
func _process(delta: float) -> void:
	_elapsed += delta
	var breathe = 0.5 + 0.5 * sin(_elapsed * PULSE_SPEED)
	var brightness = 1.0 + PULSE_AMOUNT * breathe
	if body_mat:
		body_mat.albedo_color = CORE_COLOR * brightness
	if ring_mat:
		ring_mat.albedo_color = RING_COLOR * brightness

	if flash_hit_timer > 0.0:
		flash_hit_timer -= delta
		if flash_hit_timer <= 0.0:
			if body_mesh:
				body_mesh.material_override = body_mat
			if ring_mesh:
				ring_mesh.material_override = ring_mat

func take_hit(damage: int = 1, from_power: int = 1) -> void:
	if health <= 0:
		return # duplicate-destruction guard
	health -= damage

	var player = get_tree().get_first_node_in_group("player")
	if player and player.has_method("on_target_hit_confirmed"):
		player.on_target_hit_confirmed(damage)

	if health <= 0:
		_destroy_stabilizer()
	else:
		flash_hit_timer = 0.12
		if body_mesh and hit_mat:
			body_mesh.material_override = hit_mat
		if ring_mesh and hit_mat:
			ring_mesh.material_override = hit_mat

		var punch_scale = 1.25 if from_power == 1 else (1.45 if from_power == 2 else 1.7)
		var tween = create_tween()
		scale = Vector3.ONE * punch_scale
		tween.tween_property(self, "scale", Vector3.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _destroy_stabilizer() -> void:
	health = 0
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	for child in get_children():
		if child is CollisionShape3D:
			child.set_deferred("disabled", true)
		elif child is Area3D:
			child.set_deferred("monitoring", false)
			child.set_deferred("monitorable", false)
			for grand_child in child.get_children():
				if grand_child is CollisionShape3D:
					grand_child.set_deferred("disabled", true)

	# Reuse the existing destruction burst presentation ("existing explosion
	# presentation if suitable") -- "stinger" is the existing burst's red
	# color, matching this Stabilizer's CUT 5 hostile-red identity.
	var burst_script = preload("res://art_tests/enemy_destruction_burst.gd")
	if burst_script:
		var burst = burst_script.new()
		var scene_root = get_tree().current_scene if get_tree().current_scene else get_tree().root
		if scene_root:
			scene_root.add_child(burst)
		burst.init_burst("stinger", global_transform, Vector3.ZERO)

	enemy_destroyed.emit(self)
	queue_free()
