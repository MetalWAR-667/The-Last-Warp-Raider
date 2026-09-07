extends Area3D
class_name PlayerLaser

@export var speed: float = 120.0
@export var max_lifetime: float = 1.2
@export var damage: int = 1
@export var power_level: int = 1

var velocity: Vector3 = Vector3.ZERO
var lifetime: float = 0.0

@onready var mesh_instance: MeshInstance3D = $MeshInstance3D
@onready var collision_shape: CollisionShape3D = $CollisionShape3D

func _ready() -> void:
	area_entered.connect(_on_area_entered)
	_apply_power_appearance()

func init_trajectory(start_pos: Vector3, target_point_in_depth: Vector3, p_level: int = 1) -> void:
	global_position = start_pos
	power_level = p_level
	
	match power_level:
		1:
			damage = 1
		2:
			damage = 2
		3:
			damage = 3
	
	var dir = (target_point_in_depth - start_pos).normalized()
	velocity = dir * speed
	if dir.length_squared() > 0.001:
		look_at(start_pos + dir, Vector3.UP)
	
	_apply_power_appearance()

func _apply_power_appearance() -> void:
	if not mesh_instance:
		return
	
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	
	match power_level:
		1:
			# POWER I: Sharp clean phosphor green with HDR glow
			mat.albedo_color = Color(0.3, 2.2, 0.7, 1.0)
			mesh_instance.scale = Vector3(1.0, 1.0, 1.0)
			if collision_shape:
				collision_shape.scale = Vector3(1.0, 1.0, 1.0)
		2:
			# POWER II: Electric bright cyan, doubled thickness with higher emission
			mat.albedo_color = Color(0.3, 2.2, 3.0, 1.0)
			mesh_instance.scale = Vector3(1.7, 1.7, 1.3)
			if collision_shape:
				collision_shape.scale = Vector3(1.4, 1.4, 1.2)
		3:
			# POWER III: Dominant hot white-cyan beam with massive bloom presence
			mat.albedo_color = Color(3.0, 3.5, 4.0, 1.0)
			mesh_instance.scale = Vector3(2.6, 2.6, 1.8)
			if collision_shape:
				collision_shape.scale = Vector3(1.9, 1.9, 1.5)
	
	mesh_instance.material_override = mat

func _process(delta: float) -> void:
	global_position += velocity * delta
	lifetime += delta
	if lifetime >= max_lifetime:
		queue_free()

var sound_hit = preload("res://assets/sound/fx/hit_confirmed.wav")

func _on_area_entered(other_area: Area3D) -> void:
	if other_area is GreyboxTarget:
		# Play confirmed hit SFX
		var hit_player = AudioStreamPlayer.new()
		hit_player.stream = sound_hit
		hit_player.volume_db = -4.0
		hit_player.finished.connect(hit_player.queue_free)
		get_parent().add_child(hit_player)
		hit_player.play()
		
		other_area.take_hit(damage, power_level)
		queue_free()
