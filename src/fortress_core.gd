extends Node3D
class_name FortressCore

# ==============================================================================
# CUT 4 — FORTRESS CORE / SINGLE STABILIZER / FINAL-SEQUENCE GATE
#
# Purely decorative, non-targetable setpiece: "FORTRESS IS THE BOSS." This is
# the Core itself (the body of the boss); the separate FortressCoreStabilizer
# is its one damageable weak point. Built from cheap primitive meshes
# (SphereMesh + TorusMesh) with unshaded HDR emissive materials, same
# lightweight technique already used by the archetype visual scripts (e.g.
# art_tests/stinger_mesh_visual.gd) -- no shader work, no physics simulation,
# no reusable-architecture ambitions. This is a setpiece for one cut.
# ==============================================================================

const CORE_RADIUS: float = 9.0
const RING_COLOR := Color(1.2, 0.35, 1.7, 1.0) # Fortress's established structural magenta/purple
const CORE_COLOR := Color(1.5, 0.55, 0.12, 1.0) # Warm amber-orange reactor glow, distinct from RING/enemy hues -- kept below full HDR blowout so the silhouette/rings stay readable (tuned after manual visual verification)
const RING_BASE_SPIN: float = 0.35
const RING_CRITICAL_SPIN: float = 1.8
const REVEAL_DURATION: float = 1.0

var is_critical: bool = false
var _elapsed: float = 0.0
var _pulse_extra: float = 0.0

var core_mesh_inst: MeshInstance3D
var core_mat: StandardMaterial3D
var ring_insts: Array[MeshInstance3D] = []
var ring_mats: Array[StandardMaterial3D] = []

func _ready() -> void:
	_build_geometry()
	scale = Vector3.ONE * 0.001 # revealed via reveal()

func _build_geometry() -> void:
	core_mat = StandardMaterial3D.new()
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_mat.albedo_color = CORE_COLOR

	var core_mesh = SphereMesh.new()
	core_mesh.radius = CORE_RADIUS
	core_mesh.height = CORE_RADIUS * 2.0
	core_mesh_inst = MeshInstance3D.new()
	core_mesh_inst.name = "CoreSphere"
	core_mesh_inst.mesh = core_mesh
	core_mesh_inst.material_override = core_mat
	add_child(core_mesh_inst)

	# 3 concentric rings, increasing radius, each on its own tilted axis so
	# they read as a "reactor" rather than a flat halo.
	var ring_configs := [
		{"radius": CORE_RADIUS * 1.35, "thickness": 0.45, "tilt": Vector3(0.15, 0.0, 0.0)},
		{"radius": CORE_RADIUS * 1.65, "thickness": 0.38, "tilt": Vector3(0.0, 0.0, 0.55)},
		{"radius": CORE_RADIUS * 1.95, "thickness": 0.30, "tilt": Vector3(0.55, 0.25, 0.0)},
	]
	for i in range(ring_configs.size()):
		var cfg = ring_configs[i]
		var ring_mat = StandardMaterial3D.new()
		ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ring_mat.albedo_color = RING_COLOR
		ring_mats.append(ring_mat)

		var torus = TorusMesh.new()
		torus.inner_radius = cfg.radius - cfg.thickness
		torus.outer_radius = cfg.radius
		var ring_inst = MeshInstance3D.new()
		ring_inst.name = "Ring%d" % (i + 1)
		ring_inst.mesh = torus
		ring_inst.material_override = ring_mat
		ring_inst.rotation = cfg.tilt
		add_child(ring_inst)
		ring_insts.append(ring_inst)

func reveal() -> void:
	scale = Vector3.ONE * 0.001
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector3.ONE, REVEAL_DURATION).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

# CUT 4: cheap CORE_CRITICAL reaction -- stronger emissive pulse + ring
# acceleration + one controlled shake. No Fortress destruction here; that is
# explicitly deferred to the next cut (see FortressStage.fortress_core_critical).
func set_critical(active: bool) -> void:
	is_critical = active
	if active:
		var shake_tween = create_tween()
		var base_pos = position
		shake_tween.tween_property(self, "position", base_pos + Vector3(0.3, 0.0, 0.0), 0.04)
		shake_tween.tween_property(self, "position", base_pos - Vector3(0.3, 0.0, 0.0), 0.06)
		shake_tween.tween_property(self, "position", base_pos, 0.05)

func _process(delta: float) -> void:
	_elapsed += delta
	var spin_speed = RING_CRITICAL_SPIN if is_critical else RING_BASE_SPIN
	for i in range(ring_insts.size()):
		var axis_speed = spin_speed * (1.0 + 0.2 * i)
		ring_insts[i].rotate_object_local(Vector3.UP, axis_speed * delta)

	var pulse_speed = 4.0 if is_critical else 1.2
	var pulse_amount = 1.0 if is_critical else 0.15
	var breathe = 0.5 + 0.5 * sin(_elapsed * pulse_speed)
	var brightness = 1.0 + pulse_amount * breathe
	core_mat.albedo_color = CORE_COLOR * brightness
	for ring_mat in ring_mats:
		ring_mat.albedo_color = RING_COLOR * brightness
