extends Area3D
class_name GreyboxTarget

enum Archetype {
	STINGER,      # RED: Persistent anchor / pressure target (stays until killed)
	RAIDER,       # GREEN: Fast harassment pass / curved opportunity target (may escape)
	RAMMER,       # ORANGE: Direct collision threat / Hunt -> Commit -> Violent dive (may escape)
	WEAVER,       # PURPLE: Complex multi-axis tracking / evasive persistent target (stays until killed)
	INTERCEPTOR   # BLUE: Predictive crossing threat (may escape)
}

enum PatternType {
	STRAFE,
	DIAGONAL,
	ARC_PASS,
	ELLIPTICAL_PASS,
	S_PASS,
	WEAVE_ORBIT,
	CURVED_HUNT,
	PREDICTIVE_CROSS
}

enum SpeedProfile {
	CONSTANT,
	FAST_SLOW_FAST,
	ACCELERATE_OUT,
	VIOLENT_COMMIT
}

enum EntityState {
	SPAWNING_APPROACH,   # Moving from far spawn (-120 Z) to target combat depth (-35..-50 Z)
	IN_COMBAT,           # Active combat engagement / maneuver execution
	HUNTING,             # RAMMER / INTERCEPTOR acquiring / tracking player before commitment
	COMMITTED_PASS,      # High-speed committed charge / pass through near-player space
	REPOSITIONING,       # Persistent targets (STINGER / WEAVER) smoothly changing combat position
	RETREATING,          # Disengaging transiently or returning to deep space
	EXITED,              # Left combat volume / screen frustum, awaiting despawn
	FOLLOWING_PATH       # CUT 6E.2: Following authored Path3D via PathFollow3D
}

# CUT 6E.2: Path3D Prototype Tracking
var path_follow_node: PathFollow3D = null
var is_path_driven: bool = false
var path_speed: float = 38.0
var path_duration_est: float = 4.0
var path_route_name: String = ""
var formation_local_offset: Vector3 = Vector3.ZERO

# =========================================================================
# PARAMETRIC FLIGHT PATTERN DICTIONARY
# =========================================================================
const FLIGHT_PATTERNS := {
	# --- STINGER PATTERNS (Active lateral/depth ranged pressure) ---
	"stinger_strafe": {
		"type": PatternType.STRAFE,
		"speed_z": 28.0,
		"amplitude_x": 11.5,
		"amplitude_y": 1.2,
		"frequency": 1.4,
		"speed_profile": SpeedProfile.CONSTANT,
	},
	"stinger_diagonal": {
		"type": PatternType.DIAGONAL,
		"speed_z": 28.0,
		"amplitude_x": 13.0,
		"amplitude_y": 5.5,
		"frequency": 1.4,
		"speed_profile": SpeedProfile.CONSTANT,
	},
	
	# --- RAIDER PATTERNS (Cheap parametric variants) ---
	"raider_arc": {
		"type": PatternType.ARC_PASS,
		"speed_z": 42.0,
		"amplitude_x": 13.0,
		"amplitude_y": 2.5,
		"frequency": 1.0,
		"duration": 5.5,
		"speed_profile": SpeedProfile.FAST_SLOW_FAST,
	},
	"raider_arc_wide": {
		"type": PatternType.ARC_PASS,
		"speed_z": 42.0,
		"amplitude_x": 17.0,
		"amplitude_y": 3.2,
		"frequency": 1.0,
		"duration": 5.0,
		"speed_profile": SpeedProfile.FAST_SLOW_FAST,
	},
	"raider_ellipse": {
		"type": PatternType.ELLIPTICAL_PASS,
		"speed_z": 40.0,
		"amplitude_x": 12.0,
		"amplitude_y": 5.0,
		"frequency": 1.2,
		"duration": 5.5,
		"speed_profile": SpeedProfile.ACCELERATE_OUT,
	},
	"raider_s_pass": {
		"type": PatternType.S_PASS,
		"speed_z": 44.0,
		"amplitude_x": 14.0,
		"amplitude_y": 3.0,
		"frequency": 1.5,
		"duration": 5.2,
		"speed_profile": SpeedProfile.CONSTANT,
	},
	
	# --- RAMMER PATTERNS ---
	"rammer_hunt": {
		"type": PatternType.CURVED_HUNT,
		"speed_z": 32.0,
		"amplitude_x": 6.0,
		"amplitude_y": 3.0,
		"frequency": 0.8,
		"commit_speed": 54.0,
		"speed_profile": SpeedProfile.VIOLENT_COMMIT,
	},
	"rammer_hunt_fast": {
		"type": PatternType.CURVED_HUNT,
		"speed_z": 36.0,
		"amplitude_x": 7.0,
		"amplitude_y": 3.5,
		"frequency": 1.0,
		"commit_speed": 58.0,
		"speed_profile": SpeedProfile.VIOLENT_COMMIT,
	},
	
	# --- WEAVER PATTERNS (Harmonic multi-axis evasive flight) ---
	"weaver_orbit": {
		"type": PatternType.WEAVE_ORBIT,
		"speed_z": 28.0,
		"amplitude_x": 13.5,
		"amplitude_y": 6.0,
		"amplitude_z": 14.0,
		"frequency": 1.75,
		"speed_profile": SpeedProfile.CONSTANT,
	},
	"weaver_orbit_wide": {
		"type": PatternType.WEAVE_ORBIT,
		"speed_z": 28.0,
		"amplitude_x": 16.5,
		"amplitude_y": 7.0,
		"amplitude_z": 16.0,
		"frequency": 1.9,
		"speed_profile": SpeedProfile.CONSTANT,
	},
	
	# --- INTERCEPTOR PATTERNS ---
	"interceptor_cross": {
		"type": PatternType.PREDICTIVE_CROSS,
		"speed_z": 36.0,
		"amplitude_x": 8.0,
		"amplitude_y": 4.0,
		"frequency": 1.0,
		"commit_speed": 58.0,
		"speed_profile": SpeedProfile.VIOLENT_COMMIT,
	}
}

const ARCHETYPE_CONFIGS := {
	Archetype.STINGER: preload("res://resources/enemies/stinger.tres"),
	Archetype.RAIDER: preload("res://resources/enemies/raider.tres"),
	Archetype.RAMMER: preload("res://resources/enemies/rammer.tres"),
	Archetype.WEAVER: preload("res://resources/enemies/weaver.tres"),
	Archetype.INTERCEPTOR: preload("res://resources/enemies/interceptor.tres"),
}

@export var archetype: Archetype = Archetype.STINGER
@export var config: EnemyArchetypeConfig
@export var pattern_id: String = "stinger_strafe"
@export var max_health: int = 3
@export var can_shoot: bool = true
@export var fire_interval_min: float = 1.8
@export var fire_interval_max: float = 3.2
@export var bullet_speed: float = 36.0

@export var phase_offset: float = 0.0

# Far-Spawn & Reachable Boundaries
@export var far_spawn_z: float = -120.0
@export var combat_depth_z: float = -38.0
@export var attack_exit_z: float = 16.0

# Wave Encounter Role: REQUIRED TARGET vs PRESSURE TARGET
@export var is_required_target: bool = false

# Entity Lifecycle & State
var state: EntityState = EntityState.SPAWNING_APPROACH
var target_combat_pos: Vector3 = Vector3.ZERO
var attack_exit_vector: Vector3 = Vector3.ZERO
var attack_prepare_timer: float = 0.0
var combat_lifespan: float = 0.0
var max_combat_lifespan: float = 8.0 # Active repositioning interval (reduced from 14.0s for lively movement)

# Transient phase & origin tracking
var phase_origin: Vector3 = Vector3.ZERO
var phase_t: float = 0.0
var pass_progress: float = 0.0
var curve_dir: float = 1.0

# Hunt / Commit tracking variables
var hunt_timer: float = 0.0
var committed_velocity: Vector3 = Vector3.ZERO
var rammer_commit_ratio: float = 0.52

# CUT 6I.1: STINGER Continuity & Depth Pursuit Tracking
var combat_pattern_time: float = 0.0
var stinger_z_phase: String = "FAR/MID"

# CUT 6L.2: INTERCEPTOR Longitudinal Visual Roll
var interceptor_roll_direction: float = 1.0

var health: int = 3
var base_pos: Vector3
var bob_offset: float = 0.0
var flash_timer: float = 0.0
var shoot_timer: float = 0.0
var move_time: float = 0.0

# Diagnostic & Corridor metadata
var spawn_sector_name: String = "FAR_C"
var engagement_sector_name: String = "MID_C"
var last_position: Vector3 = Vector3.ZERO
var has_last_position: bool = false
static var debug_overlay_visible: bool = false

func can_cause_collision_damage() -> bool:
	# CUT 6I.1: Guard collision damage during rear ingress / off-camera flight
	# Only active committed dives at/near player depth (Z <= 2.0) deal collision damage
	if archetype == Archetype.RAMMER:
		return state == EntityState.COMMITTED_PASS and global_position.z <= 2.0
	return state == EntityState.COMMITTED_PASS and global_position.z <= 2.0

@onready var visual_root: Node3D = $VisualRoot
@onready var collision_shape: CollisionShape3D = $CollisionShape3D

const VISUAL_SCRIPTS := {
	Archetype.STINGER: preload("res://art_tests/stinger_mesh_visual.gd"),
	Archetype.RAIDER: preload("res://art_tests/raider_mesh_visual.gd"),
	Archetype.RAMMER: preload("res://art_tests/rammer_mesh_visual.gd"),
	Archetype.WEAVER: preload("res://art_tests/weaver_mesh_visual.gd"),
	Archetype.INTERCEPTOR: preload("res://art_tests/interceptor_mesh_visual.gd"),
}

var current_visual: Node3D = null

var hostile_bullet_scene = preload("res://src/hostile_bullet.tscn")

var normal_mat: StandardMaterial3D
var hit_mat: StandardMaterial3D
var dive_mat: StandardMaterial3D

# Temporary diagnostic label
var debug_label_3d: Label3D

signal enemy_destroyed(enemy_instance: GreyboxTarget)
signal enemy_escaped(enemy_instance: GreyboxTarget)

func _ready() -> void:
	if not config and ARCHETYPE_CONFIGS.has(archetype):
		config = ARCHETYPE_CONFIGS[archetype]
	_apply_config()
	
	bob_offset = randf() * TAU
	shoot_timer = randf_range(fire_interval_min * 0.4, fire_interval_max)
	move_time = phase_offset
	combat_lifespan = 0.0
	curve_dir = -1.0 if randf() < 0.5 else 1.0
	
	_setup_materials()
	_setup_debug_label()
	_setup_visual()

var rayfan_enemy_energy_attenuation: float = 1.0
var rayfan_enemy_wire_energy: float = 4.5
# null = normal archetype color (the only surviving RAY-FAN modes, ACTIVE and
# OFF, never override it). A Color here would temporarily override the
# dominant VectorContours color -- kept as generic plumbing on the shared
# set_rayfan_visual_state() contract even though nothing currently passes a
# non-null value (TARGET_VISION, the one mode that used to, was removed in
# Release Polish Cut 2).
var rayfan_enemy_wire_color_override = null

func set_rayfan_visual_state(panel_attenuation: float, wire_energy: float, wire_color_override = null) -> void:
	rayfan_enemy_energy_attenuation = clampf(panel_attenuation, 0.0, 1.0)
	rayfan_enemy_wire_energy = clampf(wire_energy, 1.0, 4.5)
	rayfan_enemy_wire_color_override = wire_color_override
	if current_visual and is_instance_valid(current_visual):
		if current_visual.has_method("set_rayfan_visual_state"):
			current_visual.set_rayfan_visual_state(rayfan_enemy_energy_attenuation, rayfan_enemy_wire_energy, wire_color_override)
		elif current_visual.has_method("set_glow_attenuation"):
			current_visual.set_glow_attenuation(rayfan_enemy_energy_attenuation)

func set_rayfan_energy_attenuation(attenuation: float) -> void:
	set_rayfan_visual_state(attenuation, 1.0 + (4.5 - 1.0) * attenuation)

func _setup_visual() -> void:
	if not visual_root:
		return
	for child in visual_root.get_children():
		child.queue_free()
	
	current_visual = null
	if VISUAL_SCRIPTS.has(archetype):
		var script_ref = VISUAL_SCRIPTS[archetype]
		var visual_node = script_ref.new()
		if "auto_rotate" in visual_node:
			visual_node.auto_rotate = false
		if archetype == Archetype.WEAVER:
			visual_node.rotation.y = PI
		elif archetype == Archetype.INTERCEPTOR:
			visual_node.rotation = Vector3.ZERO
		visual_root.add_child(visual_node)
		current_visual = visual_node
		
		# Apply current arena Ray-Fan state if active
		var arena = get_tree().get_first_node_in_group("arena")
		if arena and "rayfan_enemy_energy_attenuation" in arena and "rayfan_enemy_wire_energy" in arena:
			var arena_color_override = arena.rayfan_enemy_wire_color_override if "rayfan_enemy_wire_color_override" in arena else null
			set_rayfan_visual_state(arena.rayfan_enemy_energy_attenuation, arena.rayfan_enemy_wire_energy, arena_color_override)
		elif arena and "rayfan_enemy_energy_attenuation" in arena:
			set_rayfan_energy_attenuation(arena.rayfan_enemy_energy_attenuation)
		elif rayfan_enemy_energy_attenuation != 1.0 or rayfan_enemy_wire_energy != 4.5:
			set_rayfan_visual_state(rayfan_enemy_energy_attenuation, rayfan_enemy_wire_energy, rayfan_enemy_wire_color_override)

func _setup_materials() -> void:
	normal_mat = StandardMaterial3D.new()
	normal_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	
	# Archetype Canonical Colors (Readable under Forward+ Glow/Warp)
	match archetype:
		Archetype.STINGER:
			normal_mat.albedo_color = Color(1.8, 0.25, 0.25, 1.0) # Saturated Vivid RED
		Archetype.RAIDER:
			normal_mat.albedo_color = Color(0.2, 1.8, 0.35, 1.0) # Electric Saturated GREEN
		Archetype.RAMMER:
			normal_mat.albedo_color = Color(2.2, 0.85, 0.1, 1.0) # Intense Saturated ORANGE
		Archetype.WEAVER:
			normal_mat.albedo_color = Color(1.6, 0.2, 2.2, 1.0) # High-Glow Saturated PURPLE
		Archetype.INTERCEPTOR:
			normal_mat.albedo_color = Color(0.2, 1.2, 2.5, 1.0) # Electric Vivid BLUE
			
	dive_mat = StandardMaterial3D.new()
	dive_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dive_mat.albedo_color = Color(3.0, 1.2, 0.2, 1.0) # Hot gold-orange commitment flash
	
	hit_mat = StandardMaterial3D.new()
	hit_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hit_mat.albedo_color = Color(2.5, 2.5, 2.5, 1.0) # Pure white HDR hit flash

func _setup_debug_label() -> void:
	debug_label_3d = Label3D.new()
	debug_label_3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	debug_label_3d.pixel_size = 0.012
	debug_label_3d.position = Vector3(0, 1.8, 0)
	debug_label_3d.visible = debug_overlay_visible
	debug_label_3d.modulate = Color(1.0, 1.0, 0.2)
	add_child(debug_label_3d)

func set_archetype_and_pattern(arch: Archetype, p_id: String, phase: float = 0.0, custom_cfg: EnemyArchetypeConfig = null) -> void:
	archetype = arch
	pattern_id = p_id
	phase_offset = phase
	move_time = phase
	pass_progress = 0.0
	interceptor_roll_direction = 1.0 if randf() < 0.5 else -1.0
	
	if custom_cfg:
		config = custom_cfg
	else:
		config = ARCHETYPE_CONFIGS.get(archetype, ARCHETYPE_CONFIGS[Archetype.STINGER])
	
	_apply_config()
	_setup_materials()
	_setup_visual()

func _apply_config() -> void:
	if not config:
		return
	max_health = config.max_hp
	health = max_health
	can_shoot = config.can_shoot
	fire_interval_min = config.fire_interval_min
	fire_interval_max = config.fire_interval_max
	bullet_speed = config.bullet_speed
	path_speed = config.path_speed
	max_combat_lifespan = config.reposition_interval
	shoot_timer = randf_range(fire_interval_min * 0.4, fire_interval_max)

func init_far_spawn(target_x: float, target_y: float, target_z: float, spawn_z: float = -120.0, initial_pos: Vector3 = Vector3.ZERO, s_sector_name: String = "FAR_C", e_sector_name: String = "MID_C") -> void:
	target_combat_pos = Vector3(target_x, target_y, target_z)
	base_pos = target_combat_pos
	spawn_sector_name = s_sector_name
	engagement_sector_name = e_sector_name
	if initial_pos != Vector3.ZERO:
		position = initial_pos
	else:
		position = Vector3(target_x * 0.45, target_y * 0.45, spawn_z)
	last_position = position
	has_last_position = true
	state = EntityState.SPAWNING_APPROACH
	pass_progress = 0.0
	phase_t = 0.0
	phase_origin = position
	hunt_timer = randf_range(1.0, 2.0)
	attack_prepare_timer = randf_range(1.2, 2.5) + phase_offset
	interceptor_roll_direction = 1.0 if randf() < 0.5 else -1.0
	if current_visual and archetype == Archetype.INTERCEPTOR:
		current_visual.rotation.z = 0.0

# CUT 6E.2: Path3D Prototype Initializer
func init_path_follow(p_follow: PathFollow3D, route_name: String, local_offset: Vector3 = Vector3.ZERO, spd: float = 38.0) -> void:
	path_follow_node = p_follow
	is_path_driven = true
	path_route_name = route_name
	formation_local_offset = local_offset
	path_speed = spd
	state = EntityState.FOLLOWING_PATH
	rammer_commit_ratio = randf_range(0.48, 0.56)
	
	if route_name.findn("Mirror") != -1:
		interceptor_roll_direction = -1.0
	else:
		interceptor_roll_direction = 1.0 if randf() < 0.5 else -1.0
	
	global_transform = path_follow_node.global_transform
	if formation_local_offset != Vector3.ZERO:
		position += formation_local_offset
	
	last_position = position
	has_last_position = true
	pass_progress = 0.0
	if current_visual and archetype == Archetype.INTERCEPTOR:
		current_visual.rotation.z = 0.0

func _process(delta: float) -> void:
	_process_lifecycle_and_movement(delta)
	_process_visual_presentation(delta)
	_diagnose_motion_continuity(delta)
	_update_debug_label()
	
	if flash_timer > 0.0:
		flash_timer -= delta
		if flash_timer <= 0.0 and current_visual:
			if state == EntityState.COMMITTED_PASS:
				current_visual.apply_material_override(dive_mat)
			else:
				current_visual.restore_normal_materials()
	
	# Only fire while in active combat, hunting, committed dive / passes, or during combat section of path
	if can_shoot:
		if state == EntityState.IN_COMBAT or state == EntityState.HUNTING or state == EntityState.COMMITTED_PASS:
			_process_shooting(delta)
		elif state == EntityState.FOLLOWING_PATH and path_follow_node:
			# Fire during the combat engagement section of the path (ratio 0.25 to 0.75)
			if path_follow_node.progress_ratio >= 0.25 and path_follow_node.progress_ratio <= 0.75:
				_process_shooting(delta)

func _process_visual_presentation(_delta: float) -> void:
	if not current_visual:
		return
	
	if archetype == Archetype.INTERCEPTOR:
		# CUT 6L.2: Smooth visual roll around local forward / longitudinal axis (-Z)
		# Derived from path progress ratio or pass progress
		var r = clampf(pass_progress, 0.0, 1.0)
		var roll_t = clampf((r - 0.08) / 0.84, 0.0, 1.0)
		var smooth_t = roll_t * roll_t * (3.0 - 2.0 * roll_t) # Smoothstep C1
		var roll_angle = smooth_t * TAU * interceptor_roll_direction
		current_visual.rotation.z = roll_angle

func _process_lifecycle_and_movement(delta: float) -> void:
	move_time += delta
	var pattern_data = FLIGHT_PATTERNS.get(pattern_id, FLIGHT_PATTERNS["stinger_strafe"])
	var transit_spd: float = config.transit_speed_z if config else pattern_data.get("speed_z", 28.0)
	
	match state:
		EntityState.FOLLOWING_PATH:
			_process_path_follow_movement(delta)
			
		EntityState.SPAWNING_APPROACH:
			# 1. FAR SPAWN -> CONTINUOUS FLIGHT TO COMBAT DEPTH
			position.z = move_toward(position.z, target_combat_pos.z, transit_spd * delta)
			position.x = move_toward(position.x, target_combat_pos.x, 14.0 * delta)
			position.y = move_toward(position.y, target_combat_pos.y, 14.0 * delta)
			
			rotate_y(delta * 0.8)
			rotate_x(delta * 0.4)
			
			# Continuous handoff into combat or hunting when within arrival threshold
			if absf(position.z - target_combat_pos.z) < 0.5:
				base_pos = target_combat_pos
				position = target_combat_pos
				combat_pattern_time = 0.0
				phase_origin = position
				phase_t = 0.0
				pass_progress = 0.0
				
				if archetype == Archetype.RAMMER or archetype == Archetype.INTERCEPTOR:
					state = EntityState.HUNTING
				else:
					state = EntityState.IN_COMBAT
					
		EntityState.IN_COMBAT:
			combat_lifespan += delta
			_process_parametric_flight(delta, pattern_data)
			
		EntityState.HUNTING:
			_process_hunting_behavior(delta, pattern_data)
			
		EntityState.COMMITTED_PASS:
			_process_committed_pass(delta)
			
		EntityState.REPOSITIONING:
			_process_persistent_reposition(delta)
			
		EntityState.RETREATING:
			# Disengage smoothly into deep space
			position.z -= transit_spd * 1.2 * delta
			position.x += sin(move_time * 2.0) * delta * 4.0
			rotate_y(delta * 1.2)
			if position.z <= far_spawn_z:
				_handle_escape_exit()

func _process_parametric_flight(delta: float, data: Dictionary) -> void:
	combat_pattern_time += delta
	
	var p_type: int = data.get("type", PatternType.STRAFE)
	var amp_x: float = data.get("amplitude_x", 10.0)
	var amp_y: float = data.get("amplitude_y", 3.0)
	var freq: float = config.movement_frequency if config else data.get("frequency", 1.0)
	var p_dur: float = data.get("duration", 5.5)
	
	match p_type:
		PatternType.STRAFE:
			# Horizontal tracking anchor (STINGER)
			var offset_x = sin(combat_pattern_time * freq * 0.7) * amp_x
			var offset_y = sin(combat_pattern_time * 2.0) * amp_y
			position.x = base_pos.x + offset_x
			position.y = base_pos.y + offset_y
			
			# CUT 6I.1 / 6J: STINGER Depth Pursuit Oscillation from config
			# FAR/MID (-36..-38) -> APPROACH -> CLOSER PRESSURE (-24..-26) -> RETREAT -> FAR/MID
			var cycle_dur: float = config.pursuit_cycle_duration if config else 7.0
			var z_omega = TAU / maxf(cycle_dur, 0.1)
			var depth_range: float = config.pursuit_depth_range if config else 12.0
			var z_offset = (1.0 - cos(combat_pattern_time * z_omega)) * 0.5 * depth_range
			position.z = base_pos.z + z_offset
			
			var z_ratio = z_offset / maxf(depth_range, 0.001)
			var dz_dt = sin(combat_pattern_time * z_omega)
			if z_ratio > 0.75:
				stinger_z_phase = "PRESSURE"
			elif dz_dt > 0.3:
				stinger_z_phase = "APPROACH"
			elif dz_dt < -0.3:
				stinger_z_phase = "RETREAT"
			else:
				stinger_z_phase = "FAR/MID"
			
			var vel_x = cos(combat_pattern_time * freq * 0.7)
			rotation.z = lerpf(rotation.z, -vel_x * 0.35, delta * 5.0)
			
			if archetype == Archetype.STINGER and combat_lifespan >= max_combat_lifespan:
				_trigger_persistent_reposition()
				
		PatternType.DIAGONAL:
			# Figure-8 2D tracking anchor (STINGER)
			var offset_x = sin(combat_pattern_time * freq * 0.7) * amp_x
			var offset_y = sin(combat_pattern_time * freq * 1.4) * amp_y
			position.x = base_pos.x + offset_x
			position.y = base_pos.y + offset_y
			
			# CUT 6I.1 / 6J: STINGER Depth Pursuit Oscillation from config
			var cycle_dur: float = config.pursuit_cycle_duration if config else 7.0
			var z_omega = TAU / maxf(cycle_dur, 0.1)
			var depth_range: float = config.pursuit_depth_range if config else 12.0
			var z_offset = (1.0 - cos(combat_pattern_time * z_omega)) * 0.5 * depth_range
			position.z = base_pos.z + z_offset
			
			var z_ratio = z_offset / maxf(depth_range, 0.001)
			var dz_dt = sin(combat_pattern_time * z_omega)
			if z_ratio > 0.75:
				stinger_z_phase = "PRESSURE"
			elif dz_dt > 0.3:
				stinger_z_phase = "APPROACH"
			elif dz_dt < -0.3:
				stinger_z_phase = "RETREAT"
			else:
				stinger_z_phase = "FAR/MID"
			
			var vel_x = cos(combat_pattern_time * freq * 0.7)
			rotation.z = lerpf(rotation.z, -vel_x * 0.4, delta * 5.0)
			
			if archetype == Archetype.STINGER and combat_lifespan >= max_combat_lifespan:
				_trigger_persistent_reposition()
				
		PatternType.ARC_PASS:
			# Parabolic curved flyby in X/Z with fast-slow-fast profile (C0 continuous from phase_origin)
			pass_progress += delta / p_dur
			var t = clampf(pass_progress, 0.0, 1.0)
			
			# Sinusoidal lateral arc: 0 at t=0, peak at t=0.5, 0 at t=1.0
			var x_offset = curve_dir * sin(t * PI) * amp_x
			var y_offset = sin(t * TAU) * amp_y
			var z_offset = t * (attack_exit_z + 4.0 - phase_origin.z)
			
			position.x = phase_origin.x + x_offset
			position.y = phase_origin.y + y_offset
			position.z = phase_origin.z + z_offset
			
			rotation.z = -curve_dir * cos(t * PI) * 0.5
			
			if t >= 1.0 or position.z >= attack_exit_z or absf(position.x) > 28.0:
				_handle_escape_exit()
				
		PatternType.ELLIPTICAL_PASS:
			# Partial ellipse in X/Y accelerating through depth (C0 continuous from phase_origin)
			pass_progress += delta / p_dur
			var t = clampf(pass_progress, 0.0, 1.0)
			
			# Smooth offset starting at 0 at t=0
			var x_offset = (1.0 - cos(t * PI * 1.5)) * amp_x * curve_dir * 0.7
			var y_offset = sin(t * PI * 1.5) * amp_y
			var z_offset = (t * t) * (attack_exit_z + 4.0 - phase_origin.z)
			
			position.x = phase_origin.x + x_offset
			position.y = phase_origin.y + y_offset
			position.z = phase_origin.z + z_offset
			
			rotation.z = -curve_dir * sin(t * PI) * 0.4
			
			if t >= 1.0 or position.z >= attack_exit_z or absf(position.x) > 28.0:
				_handle_escape_exit()
				
		PatternType.S_PASS:
			# Sinusoidal S-curve across lateral plane (C0 continuous from phase_origin)
			pass_progress += delta / p_dur
			var t = clampf(pass_progress, 0.0, 1.0)
			
			var x_offset = sin(t * TAU * 1.5) * amp_x * curve_dir
			var y_offset = (1.0 - cos(t * PI)) * amp_y * 0.5
			var z_offset = t * (attack_exit_z + 4.0 - phase_origin.z)
			
			position.x = phase_origin.x + x_offset
			position.y = phase_origin.y + y_offset
			position.z = phase_origin.z + z_offset
			
			rotation.z = -curve_dir * cos(t * TAU * 1.5) * 0.45
			
			if t >= 1.0 or position.z >= attack_exit_z or absf(position.x) > 28.0:
				_handle_escape_exit()
				
		PatternType.WEAVE_ORBIT:
			# Harmonic multi-axis orbital looping & continuous depth oscillation (WEAVER)
			var amp_z: float = data.get("amplitude_z", 12.0)
			var orbit_t = combat_pattern_time * freq
			var weave_x = sin(orbit_t) * amp_x
			var weave_y = sin(orbit_t * 2.0) * amp_y
			var weave_z = sin(orbit_t * 1.2) * amp_z
			
			position.x = base_pos.x + weave_x
			position.y = base_pos.y + weave_y
			position.z = clampf(base_pos.z + weave_z, -56.0, -28.0)
			
			var vel_x = cos(orbit_t)
			rotation.z = lerpf(rotation.z, -vel_x * 0.5, delta * 4.0)
			rotation.y = lerpf(rotation.y, vel_x * 0.3, delta * 4.0)
			
			if combat_lifespan >= max_combat_lifespan:
				_trigger_persistent_reposition()

func _process_hunting_behavior(delta: float, data: Dictionary) -> void:
	hunt_timer -= delta
	
	var player = get_tree().get_first_node_in_group("player") as PlayerShip
	var target_pos = player.global_position if player else Vector3.ZERO
	var commit_spd: float = config.commit_speed if config else data.get("commit_speed", 54.0)
	
	if archetype == Archetype.RAMMER:
		# RAMMER: Hunt phase - smooth limited tracking correction while gliding forward
		position.x = move_toward(position.x, target_pos.x, 8.0 * delta)
		position.y = move_toward(position.y, target_pos.y, 8.0 * delta)
		position.z = move_toward(position.z, combat_depth_z + 4.0, delta * 6.0)
		
		rotate_z(sin(move_time * 6.0) * delta * 0.5)
		
		if hunt_timer <= 0.0 or position.z >= -26.0:
			_commit_rammer_attack(target_pos, commit_spd)
			
	elif archetype == Archetype.INTERCEPTOR:
		# INTERCEPTOR: Sample player velocity to compute crossing point
		var player_vel = player.current_velocity if player and "current_velocity" in player else Vector3.ZERO
		position.x += sin(move_time * 2.0) * delta * 3.0
		position.y += cos(move_time * 2.0) * delta * 2.0
		
		if hunt_timer <= 0.0:
			_commit_interceptor_attack(target_pos, player_vel, commit_spd)

func _commit_rammer_attack(player_target_pos: Vector3, spd: float) -> void:
	state = EntityState.COMMITTED_PASS
	if current_visual:
		current_visual.apply_material_override(dive_mat)
	
	# Sync position from PathFollow3D if transitioning out of path
	if path_follow_node and is_instance_valid(path_follow_node):
		global_transform = path_follow_node.global_transform
		if formation_local_offset != Vector3.ZERO:
			var rot_basis = path_follow_node.global_transform.basis
			global_position += rot_basis * formation_local_offset
	
	# Compute fixed locked attack velocity directly from exact current position
	var aim_spot = Vector3(player_target_pos.x, player_target_pos.y, attack_exit_z + 4.0)
	attack_exit_vector = (aim_spot - global_position).normalized()
	committed_velocity = attack_exit_vector * spd

func _commit_interceptor_attack(player_pos: Vector3, player_vel: Vector3, spd: float) -> void:
	state = EntityState.COMMITTED_PASS
	if current_visual:
		current_visual.apply_material_override(dive_mat)
	
	# Predicted crossing destination in 0.65s
	var intercept_lead_time = 0.65
	var predicted_x = clampf(player_pos.x + player_vel.x * intercept_lead_time, -16.0, 16.0)
	var predicted_y = clampf(player_pos.y + player_vel.y * intercept_lead_time, -8.0, 8.0)
	
	var exit_x = -predicted_x * 1.5 if absf(predicted_x) > 2.0 else (24.0 if randf() < 0.5 else -24.0)
	var final_exit = Vector3(exit_x, predicted_y * 1.2, attack_exit_z + 4.0)
	
	# Compute fixed locked intercept velocity directly from exact current position
	attack_exit_vector = (final_exit - position).normalized()
	committed_velocity = attack_exit_vector * spd

func _process_committed_pass(delta: float) -> void:
	# Continuous violent acceleration with zero homing correction (C0 continuous)
	position += committed_velocity * delta
	
	if committed_velocity.length_squared() > 0.001:
		look_at(global_position + committed_velocity, Vector3.UP)
	
	if position.z >= attack_exit_z or absf(position.x) > 30.0 or absf(position.y) > 20.0:
		_handle_escape_exit()

func _trigger_persistent_reposition() -> void:
	# Persistent targets smoothly fly to a new anchor coordinate
	state = EntityState.REPOSITIONING
	combat_lifespan = 0.0
	target_combat_pos = Vector3(
		randf_range(-10.0, 10.0),
		randf_range(-4.0, 5.0),
		randf_range(-34.0, -48.0)
	)

func _process_persistent_reposition(delta: float) -> void:
	# Continuous flight to new anchor without snapping (tuned from config)
	var rep_lat: float = config.reposition_speed_lateral if config else 15.0
	var rep_dep: float = config.reposition_speed_depth if config else 24.0
	position.x = move_toward(position.x, target_combat_pos.x, rep_lat * delta)
	position.y = move_toward(position.y, target_combat_pos.y, rep_lat * delta)
	position.z = move_toward(position.z, target_combat_pos.z, rep_dep * delta)
	
	if position.distance_to(target_combat_pos) < 0.8:
		base_pos = target_combat_pos
		position = target_combat_pos
		combat_pattern_time = 0.0
		state = EntityState.IN_COMBAT

func _handle_escape_exit() -> void:
	state = EntityState.EXITED
	# Transient escape is NOT a player kill
	if path_follow_node and is_instance_valid(path_follow_node):
		path_follow_node.queue_free()
	enemy_escaped.emit(self)
	queue_free()

func _diagnose_motion_continuity(delta: float) -> void:
	if not has_last_position:
		last_position = position
		has_last_position = true
		return
	
	var frame_displacement = position.distance_to(last_position)
	var max_expected_speed = 70.0 # Upper bound for high-speed dives
	var max_allowed_displacement = max_expected_speed * delta + 0.6
	
	if frame_displacement > max_allowed_displacement and delta > 0.0:
		var state_str = ["SPAWN", "COMBAT", "HUNT", "DIVE", "REPOS", "RETREAT", "EXIT", "PATH"][clampi(state, 0, 7)]
		push_warning("[CUT 6I.1 CONTINUITY DIAGNOSTIC] Enemy %s sudden displacement: %.2f units in 1 frame (state: %s, pattern: %s, pos: %s -> %s, delta: %.4f)" % [
			name, frame_displacement, state_str, pattern_id, last_position, position, delta
		])
	
	last_position = position

func _process_path_follow_movement(delta: float) -> void:
	if not path_follow_node or not is_instance_valid(path_follow_node):
		_handle_escape_exit()
		return
	
	# Speed profile evaluation along path progress ratio (0.0 to 1.0)
	var r = path_follow_node.progress_ratio
	var base_spd: float = config.path_speed if config else path_speed
	var current_step_speed = base_spd
	
	match archetype:
		Archetype.RAIDER:
			# Fast ingress -> slightly slower engagement section -> fast egress
			if r < 0.25:
				current_step_speed = base_spd * 1.25
			elif r < 0.75:
				current_step_speed = base_spd * 0.85
			else:
				current_step_speed = base_spd * 1.35
		Archetype.RAMMER:
			# Fast rear ingress -> continuous positioning curve -> single-sample commit (no pause)
			if r < 0.35:
				current_step_speed = base_spd * 1.15
			elif r < rammer_commit_ratio:
				current_step_speed = base_spd * 1.0
			else:
				# Transition smoothly to dynamic player-sampled committed dive
				var player = get_tree().get_first_node_in_group("player") as PlayerShip
				var target_pos = player.global_position if player else Vector3.ZERO
				var commit_jitter = Vector3(randf_range(-0.5, 0.5), randf_range(-0.3, 0.3), 0.0)
				var c_spd: float = config.commit_speed if config else 58.0
				_commit_rammer_attack(target_pos + commit_jitter, c_spd)
				return
		Archetype.INTERCEPTOR:
			# Steady entry -> fast crossing
			if r < 0.3:
				current_step_speed = base_spd * 0.95
			else:
				current_step_speed = base_spd * 1.35
	
	# Advance PathFollow3D progress in world units
	path_follow_node.progress += current_step_speed * delta
	
	# Match PathFollow3D global transform + local formation offset
	global_transform = path_follow_node.global_transform
	if formation_local_offset != Vector3.ZERO:
		# Apply offset in local rotated space
		var rot_basis = path_follow_node.global_transform.basis
		global_position += rot_basis * formation_local_offset
	
	pass_progress = path_follow_node.progress_ratio
	
	# Check egress / path completion
	if path_follow_node.progress_ratio >= 0.999 or position.z >= attack_exit_z or absf(position.x) > 32.0:
		_handle_escape_exit()

func _update_debug_label() -> void:
	if not debug_label_3d:
		return
	debug_label_3d.visible = debug_overlay_visible
	if debug_overlay_visible:
		var state_str = ["SPAWN", "COMBAT", "HUNT", "DIVE", "REPOS", "RETREAT", "EXIT", "PATH"][clampi(state, 0, 7)]
		var arch_str = ["STINGER", "RAIDER", "RAMMER", "WEAVER", "INTERCEPTOR"][clampi(archetype, 0, 4)]
		if archetype == Archetype.STINGER:
			debug_label_3d.text = "STINGER [%s] | HP:%d | Z: %s (Z: %.1f)\n%s → %s | %s" % [state_str, health, stinger_z_phase, position.z, spawn_sector_name, engagement_sector_name, pattern_id]
		elif archetype == Archetype.RAMMER:
			var rammer_phase = "REAR_INGRESS" if (state == EntityState.FOLLOWING_PATH and pass_progress < 0.35) else ("POSITIONING" if (state == EntityState.FOLLOWING_PATH and pass_progress >= 0.35) else ("COMMIT" if state == EntityState.COMMITTED_PASS else state_str))
			var cur_spd = config.path_speed if config else path_speed
			var c_spd = config.commit_speed if config else 58.0
			debug_label_3d.text = "RAMMER: %s [prog: %.2f] | HP:%d\nROUTE: %s | spd: %.0f | commit: %.0f" % [rammer_phase, pass_progress, health, path_route_name, cur_spd, c_spd]
		elif state == EntityState.FOLLOWING_PATH:
			var progress_str = "prog: %.2f" % pass_progress
			var cur_spd = config.path_speed if config else path_speed
			debug_label_3d.text = "%s | %s [%s] | HP:%d\nPATH: %s | spd: %.0f" % [arch_str, state_str, progress_str, health, path_route_name, cur_spd]
		else:
			var progress_str = "prog: %.2f" % pass_progress if state == EntityState.IN_COMBAT else ("hunt: %.1f" % hunt_timer if state == EntityState.HUNTING else "v: %.0f" % committed_velocity.length())
			debug_label_3d.text = "%s | %s [%s] | HP:%d\n%s → %s | %s" % [arch_str, state_str, progress_str, health, spawn_sector_name, engagement_sector_name, pattern_id]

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
	var aim_offset = Vector3(randf_range(-1.2, 1.2), randf_range(-0.8, 0.8), 0)
	var final_target = target_pos + aim_offset
	
	var bullet = hostile_bullet_scene.instantiate() as HostileBullet
	get_parent().get_parent().add_child(bullet)
	bullet.init_trajectory(global_position, final_target, bullet_speed)

func take_hit(damage: int = 1, from_power: int = 1) -> void:
	health -= damage
	
	var player = get_tree().get_first_node_in_group("player")
	if player and player.has_method("on_target_hit_confirmed"):
		player.on_target_hit_confirmed(damage)
	
	if health <= 0:
		_destroy()
	else:
		# Non-lethal hit feedback
		flash_timer = 0.12
		if current_visual:
			current_visual.apply_material_override(hit_mat)
		
		var punch_scale = 1.35
		match from_power:
			1: punch_scale = 1.35
			2: punch_scale = 1.6
			3: punch_scale = 2.0
		
		var tween = create_tween()
		scale = Vector3.ONE * punch_scale
		tween.tween_property(self, "scale", Vector3.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _destroy() -> void:
	# Explicit PLAYER KILL
	# 1. Capture exact apparent visual world transform and velocity for continuous disassembly
	var burst_xform = global_transform
	if current_visual and is_instance_valid(current_visual):
		burst_xform = current_visual.global_transform
	
	var arch_name = ["stinger", "raider", "rammer", "weaver", "interceptor"][clampi(archetype, 0, 4)]
	var cur_vel = committed_velocity if state == EntityState.COMMITTED_PASS else Vector3.ZERO
	
	# 2. Spawn approved geometric disassembly burst into scene tree
	var burst_script = preload("res://art_tests/enemy_destruction_burst.gd")
	var burst = burst_script.new()
	var arena = get_tree().get_first_node_in_group("arena")
	if arena:
		arena.add_child(burst)
		if arena.has_method("register_destruction_burst"):
			arena.register_destruction_burst(burst)
	else:
		var arena_root = get_parent()
		if arena_root:
			arena_root.add_child(burst)
		else:
			get_tree().root.add_child(burst)
	burst.init_burst(arch_name, burst_xform, cur_vel)
	
	# 3. Clean gameplay teardown
	if path_follow_node and is_instance_valid(path_follow_node):
		path_follow_node.queue_free()
	enemy_destroyed.emit(self)
	queue_free()
