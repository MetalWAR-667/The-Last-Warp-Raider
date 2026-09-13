extends Area3D
class_name HostileBullet

@export var speed: float = 38.0
@export var max_lifetime: float = 4.0
@export var damage: int = 1

var velocity: Vector3 = Vector3.ZERO
var lifetime: float = 0.0

# CUT 5 (FORTRESS CLIMAX): optional external speed multiplier, defaulting to
# 1.0 (zero behavior change everywhere it's never touched). Set by
# FortressStage on any still-alive hostile bullets during the climactic
# local slow-motion beat -- mirrors PlayerShip.external_speed_multiplier.
var external_speed_multiplier: float = 1.0

@onready var core_mesh: MeshInstance3D = $CoreMesh
@onready var halo_mesh: MeshInstance3D = $HaloMesh

func _ready() -> void:
	area_entered.connect(_on_area_entered)
	
	# High-contrast hostile projectile presentation:
	# Ultra-bright white core (HDR 2.5) + saturated hot magenta/orange-red halo (ART_AUDIO_DIRECTION / JACK)
	var core_mat = StandardMaterial3D.new()
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_mat.albedo_color = Color(2.5, 2.5, 2.5, 1.0) # HDR Emissive white core for crisp bloom
	if core_mesh:
		core_mesh.material_override = core_mat
	
	var halo_mat = StandardMaterial3D.new()
	halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo_mat.albedo_color = Color(2.0, 0.3, 0.05, 0.9) # Saturated fiery orange-red emissive halo
	if halo_mesh:
		halo_mesh.material_override = halo_mat

func init_trajectory(start_pos: Vector3, target_pos: Vector3, bullet_speed: float = 38.0, inherited_velocity: Vector3 = Vector3.ZERO) -> void:
	global_position = start_pos
	var dir = (target_pos - start_pos).normalized()
	velocity = inherited_velocity + (dir * bullet_speed)
	speed = velocity.length()
	if velocity.length_squared() > 0.001:
		look_at(start_pos + velocity.normalized(), Vector3.UP)

func init_velocity(start_pos: Vector3, initial_velocity: Vector3) -> void:
	global_position = start_pos
	velocity = initial_velocity
	speed = velocity.length()
	if velocity.length_squared() > 0.001:
		look_at(start_pos + velocity.normalized(), Vector3.UP)

func _process(delta: float) -> void:
	global_position += velocity * external_speed_multiplier * delta
	lifetime += delta
	# Rotate halo slightly for subtle visual energy in motion
	rotate_z(delta * 6.0)
	
	if lifetime >= max_lifetime:
		queue_free()

func _on_area_entered(other_area: Area3D) -> void:
	# If player ship hit-box enters
	if other_area.has_method("take_damage"):
		other_area.take_damage(damage)
		queue_free()
