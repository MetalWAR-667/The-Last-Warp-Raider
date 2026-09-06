extends Area3D
class_name GreyboxTarget

enum MovePattern {
	STATIONARY,
	LATERAL_STRAFE,      # Pattern A: Horizontal tracking
	DIAGONAL_SWEEP,      # Pattern B: 2D sweeping across area
	DEPTH_APPROACH,      # Pattern C: Flyby toward camera through depth
	ATTACK_RUN           # Pattern D (Cut 5B): High-speed committed pass through player's near airspace
}

@export var max_health: int = 3
@export var can_shoot: bool = true
@export var fire_interval_min: float = 1.8
@export var fire_interval_max: float = 3.2
@export var bullet_speed: float = 36.0

@export var move_pattern: MovePattern = MovePattern.STATIONARY
@export var move_speed: float = 8.0
@export var move_range_x: float = 12.0
@export var move_range_y: float = 5.0
@export var phase_offset: float = 0.0

# Depth approach parameters
@export var approach_start_z: float = -90.0
@export var approach_end_z: float = -12.0
@export var approach_speed: float = 18.0

# Attack Run parameters (Pattern D)
@export var attack_dive_speed: float = 48.0
@export var attack_start_z: float = -110.0
@export var attack_exit_z: float = 14.0 # Crosses past camera
enum AttackState { PREPARING, COMMITTED_DIVE, EXITING }
var attack_state: AttackState = AttackState.PREPARING
var attack_prepare_timer: float = 0.0
var attack_target_pos: Vector3 = Vector3.ZERO
var attack_exit_vector: Vector3 = Vector3.ZERO

var health: int = 3
var base_pos: Vector3
var bob_offset: float = 0.0
var flash_timer: float = 0.0
var shoot_timer: float = 0.0
var move_time: float = 0.0

@onready var mesh_instance: MeshInstance3D = $MeshInstance3D
@onready var collision_shape: CollisionShape3D = $CollisionShape3D

var hostile_bullet_scene = preload("res://src/hostile_bullet.tscn")

var normal_mat: StandardMaterial3D
var hit_mat: StandardMaterial3D
var dive_mat: StandardMaterial3D

func _ready() -> void:
	health = max_health
	base_pos = position
	bob_offset = randf() * TAU
	shoot_timer = randf_range(fire_interval_min * 0.5, fire_interval_max)
	move_time = phase_offset
	
	normal_mat = StandardMaterial3D.new()
	normal_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	normal_mat.albedo_color = Color(1.0, 0.25, 0.25, 1.0) # Saturated red
	
	dive_mat = StandardMaterial3D.new()
	dive_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dive_mat.albedo_color = Color(1.0, 0.55, 0.1, 1.0) # Hot orange-gold alert during attack run
	
	hit_mat = StandardMaterial3D.new()
	hit_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hit_mat.albedo_color = Color(1.0, 1.0, 1.0, 1.0) # White hit flash
	
	if mesh_instance:
		mesh_instance.material_override = normal_mat
	
	if move_pattern == MovePattern.ATTACK_RUN:
		_reset_attack_run()

func _reset_attack_run() -> void:
	attack_state = AttackState.PREPARING
	attack_prepare_timer = randf_range(0.8, 2.2) + phase_offset
	position = Vector3(randf_range(-14.0, 14.0), randf_range(2.0, 8.0), attack_start_z)
	if mesh_instance:
		mesh_instance.material_override = normal_mat

func _process(delta: float) -> void:
	_process_movement(delta)
	
	if flash_timer > 0.0:
		flash_timer -= delta
		if flash_timer <= 0.0:
			if mesh_instance:
				mesh_instance.material_override = dive_mat if (move_pattern == MovePattern.ATTACK_RUN and attack_state != AttackState.PREPARING) else normal_mat
	
	if can_shoot:
		_process_shooting(delta)

func _process_movement(delta: float) -> void:
	move_time += delta
	
	# Gentle idle hover/spin for standard patterns
	if move_pattern != MovePattern.ATTACK_RUN:
		rotate_y(delta * 0.8)
		rotate_x(delta * 0.4)
	
	match move_pattern:
		MovePattern.STATIONARY:
			position.y = base_pos.y + sin(Time.get_ticks_msec() * 0.003 + bob_offset) * 0.5
		
		MovePattern.LATERAL_STRAFE:
			# Pattern A: Smooth horizontal oscillation with banking
			var offset_x = sin(move_time * (move_speed / move_range_x)) * move_range_x
			position.x = base_pos.x + offset_x
			position.y = base_pos.y + sin(move_time * 2.0 + bob_offset) * 0.4
			var vel_x = cos(move_time * (move_speed / move_range_x))
			rotation.z = lerpf(rotation.z, -vel_x * 0.35, delta * 5.0)
		
		MovePattern.DIAGONAL_SWEEP:
			# Pattern B: Diagonal figure-8 sweep exercising full 2D reticle tracking
			var offset_x = sin(move_time * (move_speed / move_range_x)) * move_range_x
			var offset_y = sin(move_time * (move_speed / move_range_x) * 2.0) * move_range_y
			position.x = base_pos.x + offset_x
			position.y = base_pos.y + offset_y
			var vel_x = cos(move_time * (move_speed / move_range_x))
			rotation.z = lerpf(rotation.z, -vel_x * 0.4, delta * 5.0)
		
		MovePattern.DEPTH_APPROACH:
			# Pattern C: Advances smoothly through forward depth from far to near, then loops
			position.z += approach_speed * delta
			position.x = base_pos.x + sin(move_time * 1.5) * 4.0
			position.y = base_pos.y + cos(move_time * 1.5) * 2.0
			if position.z >= approach_end_z:
				position.z = approach_start_z
		
		MovePattern.ATTACK_RUN:
			_process_attack_run(delta)

func _process_attack_run(delta: float) -> void:
	match attack_state:
		AttackState.PREPARING:
			# Loiter at distance before locking onto player space
			position.x += sin(move_time * 2.5) * delta * 4.0
			position.y += cos(move_time * 2.0) * delta * 2.0
			attack_prepare_timer -= delta
			if attack_prepare_timer <= 0.0:
				_commit_attack_dive()
		
		AttackState.COMMITTED_DIVE:
			# High-speed committed charge toward acquired player region and through screen exit
			position += attack_exit_vector * attack_dive_speed * delta
			
			# Orient aggressively along dive direction
			if attack_exit_vector.length_squared() > 0.001:
				look_at(global_position + attack_exit_vector, Vector3.UP)
			
			# Check if passed behind player / camera
			if position.z >= attack_exit_z or absf(position.x) > 28.0 or absf(position.y) > 16.0:
				_reset_attack_run()

func _commit_attack_dive() -> void:
	attack_state = AttackState.COMMITTED_DIVE
	if mesh_instance:
		mesh_instance.material_override = dive_mat
	
	var player = get_tree().get_first_node_in_group("player")
	var target_pt = player.global_position if player else Vector3.ZERO
	
	# Select a high-speed exit vector that sweeps through the player's airspace with controlled variation
	var exit_types = [
		Vector3(randf_range(-18.0, -26.0), randf_range(-6.0, 6.0), attack_exit_z), # Left exit
		Vector3(randf_range(18.0, 26.0), randf_range(-6.0, 6.0), attack_exit_z),  # Right exit
		Vector3(randf_range(-10.0, 10.0), randf_range(-14.0, -20.0), attack_exit_z), # Bottom exit
		Vector3(randf_range(-10.0, 10.0), randf_range(14.0, 20.0), attack_exit_z)    # Top exit
	]
	var chosen_exit = exit_types.pick_random()
	
	# Vector starts at current pos and charges toward player region then blows through chosen exit
	attack_exit_vector = (chosen_exit - position).normalized()

func _process_shooting(delta: float) -> void:
	shoot_timer -= delta
	if shoot_timer <= 0.0:
		shoot_timer = randf_range(fire_interval_min, fire_interval_max)
		_fire_at_player()

func _fire_at_player() -> void:
	if not hostile_bullet_scene:
		return
	
	var player = get_tree().get_first_node_in_group("player")
	if not player:
		return
	
	var target_pos = player.global_position
	# Slight aim lead / offset variation for natural pressure
	var aim_offset = Vector3(randf_range(-1.5, 1.5), randf_range(-1.0, 1.0), 0)
	var final_target = target_pos + aim_offset
	
	var bullet = hostile_bullet_scene.instantiate() as HostileBullet
	get_parent().get_parent().add_child(bullet)
	bullet.init_trajectory(global_position, final_target, bullet_speed)

func take_hit(damage: int = 1, from_power: int = 1) -> void:
	health -= damage
	flash_timer = 0.12
	if mesh_instance:
		mesh_instance.material_override = hit_mat
	
	# Notify player ship of confirmed hit on hostile target to build POWER
	var player = get_tree().get_first_node_in_group("player")
	if player and player.has_method("on_target_hit_confirmed"):
		player.on_target_hit_confirmed(damage)
	
	# Visual scale punch escalates with incoming weapon POWER
	var punch_scale = 1.35
	match from_power:
		1: punch_scale = 1.35
		2: punch_scale = 1.6
		3: punch_scale = 2.0
	
	var tween = create_tween()
	scale = Vector3.ONE * punch_scale
	tween.tween_property(self, "scale", Vector3.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	
	if health <= 0:
		_respawn()

func _respawn() -> void:
	health = max_health
	shoot_timer = randf_range(fire_interval_min, fire_interval_max)
	
	if move_pattern == MovePattern.ATTACK_RUN:
		_reset_attack_run()
	elif move_pattern == MovePattern.DEPTH_APPROACH:
		position.z = approach_start_z
	else:
		base_pos.x = randf_range(-10.0, 10.0)
		base_pos.y = randf_range(-5.0, 5.0)
		position = base_pos
