extends GreyboxTarget
class_name FortressTurret

# ==============================================================================
# THE LAST WARP RAIDER — FORTRESS RUN
# CUT 0J — DESTRUCTIBLE TURRET PROOF
#
# Turret Rules:
# - Mount: ONLY on VERTICAL structural obstacles
# - HP: 2 (receives normal PlayerShip projectile damage)
# - Host vertical pillar survives turret destruction and remains a dangerous obstacle
# - Speed: Turret-bearing setpieces travel at 125 u/s (vs normal 160 u/s)
# - Visual: High-visibility Hazard Sunburst Amber-Yellow chassis (NOT black/near-black)
# - Charge: 0.5s telegraph with HDR energy buildup, scale pulse, and firing peak
# - Projectile: Reuses HostileBullet dealing standard damage to PlayerShip
# ==============================================================================

const TURRET_MAX_HP: int = 2
const CHARGE_DURATION: float = 0.52 # Readable charge-up telegraph in [0.4, 0.7]s range

# Velocity & Approach Depth Configuration (Cut 0L/0M)
@export var muzzle_speed: float = 38.0 # Muzzle speed relative to host platform
@export var host_speed: float = 60.0 # Inherited host platform speed (60 u/s for ARMED group)
@export var fire_cooldown_time: float = 2.2 # Cadence between shots (centralized for manual tuning)
@export var engage_min_z: float = -200.0 # Deepest approach distance to begin engaging
@export var latest_charge_start_z: float = -70.0 # Forward limit beyond which a NEW charge cannot start

enum PaletteTheme { RED = 0, YELLOW = 1 }
@export var palette_theme: PaletteTheme = PaletteTheme.RED
@export var initial_stagger_delay: float = 0.0

enum TurretState { IDLE, CHARGING, COOLDOWN, DESTROYED }
var turret_state: TurretState = TurretState.IDLE

var charge_timer: float = 0.0
var cooldown_timer: float = 0.0
var flash_hit_timer: float = 0.0

# Diagnostic Tracking
var last_charge_start_z: float = 0.0
var last_fire_turret_z: float = 0.0
var last_fired_world_velocity: Vector3 = Vector3.ZERO

# Pivot & Muzzle references
var pivot_node: Node3D
var body_mesh: MeshInstance3D
var barrel_l: MeshInstance3D
var barrel_r: MeshInstance3D
var charge_core_mesh: MeshInstance3D
var muzzle_marker: Node3D
var local_muzzle_flash: OmniLight3D

# Materials
var mat_chassis: StandardMaterial3D
var mat_chassis_amber: StandardMaterial3D:
	get:
		return mat_chassis
var mat_mount_bracket: StandardMaterial3D
var mat_barrel_dark: StandardMaterial3D
var mat_charge_core: StandardMaterial3D
var mat_hazard_accent: StandardMaterial3D
var base_charge_color: Color = Color(3.2, 0.35, 1.0, 1.0)

func _init() -> void:
	# Satisfy base class GreyboxTarget @onready node references cleanly
	var vr = Node3D.new()
	vr.name = "VisualRoot"
	add_child(vr)
	var cs = CollisionShape3D.new()
	cs.name = "CollisionShape3D"
	add_child(cs)

func _ready() -> void:
	# Inherit base archetype configuration for GreyboxTarget compliance
	archetype = Archetype.RAMMER
	max_health = TURRET_MAX_HP
	health = TURRET_MAX_HP
	can_shoot = false # Custom charge/firing loop used instead of base GreyboxTarget
	
	# Configure Area3D collision layer (4 = enemy hurtbox, hit by PlayerLaser mask 4)
	collision_layer = 4
	collision_mask = 0
	
	_init_materials()
	_build_turret_geometry()
	_setup_collision()
	
	# Initial stagger delay (allows deterministic left/right stagger on twin turrets)
	cooldown_timer = initial_stagger_delay
	turret_state = TurretState.IDLE

func _init_materials() -> void:
	# Mounting Bracket: Heavy industrial reinforced dark slate
	mat_mount_bracket = StandardMaterial3D.new()
	mat_mount_bracket.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	mat_mount_bracket.albedo_color = Color(0.20, 0.22, 0.25, 1.0)
	mat_mount_bracket.metallic = 0.6
	mat_mount_bracket.roughness = 0.4
	
	# Barrel Tubes: Dark blued steel
	mat_barrel_dark = StandardMaterial3D.new()
	mat_barrel_dark.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	mat_barrel_dark.albedo_color = Color(0.12, 0.13, 0.16, 1.0)
	mat_barrel_dark.metallic = 0.7
	mat_barrel_dark.roughness = 0.3

	mat_chassis = StandardMaterial3D.new()
	mat_chassis.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	mat_chassis.metallic = 0.45
	mat_chassis.roughness = 0.35

	mat_charge_core = StandardMaterial3D.new()
	mat_charge_core.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	mat_hazard_accent = StandardMaterial3D.new()
	mat_hazard_accent.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	if palette_theme == PaletteTheme.YELLOW:
		# HORIZONTAL TWIN TURRET: YELLOW visual identity
		mat_chassis.albedo_color = Color(0.98, 0.84, 0.08, 1.0) # Saturated bright weapon yellow
		base_charge_color = Color(3.5, 2.4, 0.2, 1.0) # Radiant plasma gold-yellow
		mat_charge_core.albedo_color = base_charge_color
		mat_hazard_accent.albedo_color = Color(2.6, 2.0, 0.18, 1.0) # High-energy warning yellow
	else:
		# VERTICAL TURRET: RED visual identity (preserved from Cut 0J)
		mat_chassis.albedo_color = Color(0.96, 0.72, 0.08, 1.0) # Amber-yellow chassis
		base_charge_color = Color(3.2, 0.35, 1.0, 1.0) # Hot plasma pink-crimson
		mat_charge_core.albedo_color = base_charge_color
		mat_hazard_accent.albedo_color = Color(2.4, 0.2, 0.1, 1.0) # Saturated alarm red warning edge

func _build_turret_geometry() -> void:
	# 1. Base Mounting Plate (attached rigidly to host pillar)
	var base_bracket = MeshInstance3D.new()
	var base_box = BoxMesh.new()
	base_box.size = Vector3(2.2, 2.6, 2.2)
	base_bracket.mesh = base_box
	base_bracket.material_override = mat_mount_bracket
	base_bracket.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(base_bracket)
	
	# Beveled collar ring
	var collar = MeshInstance3D.new()
	var collar_mesh = BoxMesh.new()
	collar_mesh.size = Vector3(2.5, 0.35, 2.5)
	collar.mesh = collar_mesh
	collar.material_override = mat_hazard_accent
	collar.position = Vector3(0.0, 0.0, 1.15)
	collar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(collar)
	
	# 2. Articulated Turret Pivot (tracks PlayerShip)
	pivot_node = Node3D.new()
	pivot_node.name = "TurretPivot"
	pivot_node.position = Vector3(0.0, 0.0, 1.2)
	add_child(pivot_node)
	
	# 3. Turret Chassis / Armored Head
	body_mesh = MeshInstance3D.new()
	var body_box = BoxMesh.new()
	body_box.size = Vector3(2.0, 1.6, 2.2)
	body_mesh.mesh = body_box
	body_mesh.material_override = mat_chassis
	body_mesh.position = Vector3(0.0, 0.0, 1.0)
	body_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot_node.add_child(body_mesh)
	
	# Top armored hood visor
	var hood = MeshInstance3D.new()
	var hood_box = BoxMesh.new()
	hood_box.size = Vector3(1.6, 0.25, 2.4)
	hood.mesh = hood_box
	hood.material_override = mat_mount_bracket
	hood.position = Vector3(0.0, 0.88, 1.05)
	hood.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot_node.add_child(hood)
	
	# 4. Dual Forward Heavy Barrels (Facing +Z toward oncoming player)
	var barrel_len = 2.4
	var barrel_rad = 0.28
	
	for side in [-1.0, 1.0]:
		var barrel = MeshInstance3D.new()
		var cyl = CylinderMesh.new()
		cyl.top_radius = barrel_rad
		cyl.bottom_radius = barrel_rad
		cyl.height = barrel_len
		cyl.radial_segments = 12
		barrel.mesh = cyl
		barrel.material_override = mat_barrel_dark
		barrel.rotation.x = deg_to_rad(90.0) # Cylinder along Z axis
		barrel.position = Vector3(side * 0.55, 0.0, 2.1)
		barrel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot_node.add_child(barrel)
		
		# Emissive muzzle tip ring
		var tip = MeshInstance3D.new()
		var tip_cyl = CylinderMesh.new()
		tip_cyl.top_radius = barrel_rad * 1.15
		tip_cyl.bottom_radius = barrel_rad * 1.15
		tip_cyl.height = 0.22
		tip_cyl.radial_segments = 12
		tip.mesh = tip_cyl
		tip.material_override = mat_hazard_accent
		tip.rotation.x = deg_to_rad(90.0)
		tip.position = Vector3(side * 0.55, 0.0, 2.1 + (barrel_len * 0.5))
		tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot_node.add_child(tip)
		
		if side < 0:
			barrel_l = barrel
		else:
			barrel_r = barrel
	
	# 5. Central Plasma Charge Core (between barrels)
	charge_core_mesh = MeshInstance3D.new()
	var sphere = SphereMesh.new()
	sphere.radius = 0.42
	sphere.height = 0.84
	sphere.radial_segments = 16
	sphere.rings = 8
	charge_core_mesh.mesh = sphere
	charge_core_mesh.material_override = mat_charge_core
	charge_core_mesh.position = Vector3(0.0, 0.0, 2.3)
	charge_core_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot_node.add_child(charge_core_mesh)
	
	# 6. Muzzle Marker (Bullet spawn origin)
	muzzle_marker = Node3D.new()
	muzzle_marker.name = "MuzzleMarker"
	muzzle_marker.position = Vector3(0.0, 0.0, 3.4)
	pivot_node.add_child(muzzle_marker)
	
	# 7. Optional peak firing light flash
	local_muzzle_flash = OmniLight3D.new()
	local_muzzle_flash.light_color = Color(3.0, 0.4, 1.0) if palette_theme == PaletteTheme.RED else Color(3.2, 2.4, 0.3)
	local_muzzle_flash.light_energy = 0.0
	local_muzzle_flash.omni_range = 8.0
	local_muzzle_flash.position = Vector3(0.0, 0.0, 3.2)
	pivot_node.add_child(local_muzzle_flash)

func _setup_collision() -> void:
	# 1. Main Hurtbox (Layer 4 for PlayerLaser detection)
	var col_shape = CollisionShape3D.new()
	var box_shape = BoxShape3D.new()
	box_shape.size = Vector3(3.0, 3.0, 3.6)
	col_shape.shape = box_shape
	col_shape.position = Vector3(0.0, 0.0, 1.2)
	add_child(col_shape)
	
	# 2. TargetArea (Layer 16 for reticle ray picking)
	var target_area = Area3D.new()
	target_area.name = "TargetArea"
	target_area.collision_layer = 16
	target_area.collision_mask = 0
	
	var target_col = CollisionShape3D.new()
	target_col.shape = box_shape
	target_col.position = Vector3(0.0, 0.0, 1.2)
	target_area.add_child(target_col)
	add_child(target_area)

func _process(delta: float) -> void:
	if turret_state == TurretState.DESTROYED:
		return
	
	_handle_hit_flash(delta)
	_update_targeting(delta)
	_update_firing_state_machine(delta)

func _update_targeting(delta: float) -> void:
	if not pivot_node:
		return
	
	var player = get_tree().get_first_node_in_group("player") as PlayerShip
	if not player:
		return
	
	# Track PlayerShip position smoothly in local space
	var target_world = player.global_position
	var local_target = to_local(target_world)
	
	# Only aim forward toward player (+Z)
	if local_target.z > 0.5:
		var target_yaw = -atan2(local_target.x, local_target.z)
		var horiz_dist = Vector2(local_target.x, local_target.z).length()
		var target_pitch = atan2(local_target.y, horiz_dist)
		
		# Clamp rotation angles for plausible mechanical articulation (yaw: +/- 45 deg, pitch: +/- 30 deg)
		target_yaw = clampf(target_yaw, deg_to_rad(-45.0), deg_to_rad(45.0))
		target_pitch = clampf(target_pitch, deg_to_rad(-30.0), deg_to_rad(30.0))
		
		pivot_node.rotation.y = lerp_angle(pivot_node.rotation.y, target_yaw, delta * 6.0)
		pivot_node.rotation.x = lerp_angle(pivot_node.rotation.x, target_pitch, delta * 6.0)

func _update_firing_state_machine(delta: float) -> void:
	var current_z = global_position.z
	var can_start_charge = (current_z >= engage_min_z and current_z <= latest_charge_start_z)
	
	match turret_state:
		TurretState.IDLE:
			if can_start_charge:
				cooldown_timer -= delta
				if cooldown_timer <= 0.0:
					_begin_charge()
			else:
				_reset_charge_visuals()
				
		TurretState.CHARGING:
			charge_timer += delta
			var progress = clampf(charge_timer / CHARGE_DURATION, 0.0, 1.0)
			
			# Visual Juice: Quadratic HDR intensity ramp (1.0 -> 6.5)
			var glow_multiplier = 1.0 + 5.5 * pow(progress, 2.0)
			mat_charge_core.albedo_color = base_charge_color * glow_multiplier
			
			# Scale pulse on charge core (1.0 -> 1.85)
			var core_scale = 1.0 + 0.85 * progress
			if charge_core_mesh:
				charge_core_mesh.scale = Vector3.ONE * core_scale
			
			# Optional subtle pre-peak light buildup
			if local_muzzle_flash and progress > 0.7:
				local_muzzle_flash.light_energy = (progress - 0.7) * 4.0
				
			if charge_timer >= CHARGE_DURATION:
				_fire_shot()
				
		TurretState.COOLDOWN:
			cooldown_timer -= delta
			if cooldown_timer <= 0.0:
				turret_state = TurretState.IDLE

func _begin_charge() -> void:
	turret_state = TurretState.CHARGING
	charge_timer = 0.0
	last_charge_start_z = global_position.z

func _reset_charge_visuals() -> void:
	if mat_charge_core:
		mat_charge_core.albedo_color = base_charge_color
	if charge_core_mesh:
		charge_core_mesh.scale = Vector3.ONE
	if local_muzzle_flash:
		local_muzzle_flash.light_energy = 0.0

func _fire_shot() -> void:
	var player = get_tree().get_first_node_in_group("player") as PlayerShip
	var target_pos = player.global_position if player else Vector3(0.0, -2.0, 0.0)
	var spawn_pos = muzzle_marker.global_position if muzzle_marker else global_position + Vector3(0, 0, 3.0)
	
	# CUT 0L: Host Setpiece Velocity + Muzzle Relative Velocity along aim direction
	var aim_dir = (target_pos - spawn_pos).normalized()
	var host_velocity = Vector3(0.0, 0.0, host_speed)
	var muzzle_velocity = aim_dir * muzzle_speed
	var projectile_velocity = host_velocity + muzzle_velocity
	
	last_fire_turret_z = global_position.z
	last_fired_world_velocity = projectile_velocity
	
	# Spawn hostile bullet using existing game hostile projectile system
	if hostile_bullet_scene:
		var bullet = hostile_bullet_scene.instantiate() as HostileBullet
		
		# Add to parent container (or scene root) so bullet travels independently in world space
		var root_tree = get_tree().current_scene if get_tree().current_scene else get_parent()
		if root_tree:
			root_tree.add_child(bullet)
		else:
			get_tree().root.add_child(bullet)
			
		bullet.init_trajectory(spawn_pos, target_pos, muzzle_speed, host_velocity)
	
	# Muzzle Flash / Peak Visual Reaction
	if local_muzzle_flash:
		local_muzzle_flash.light_energy = 3.5
		var light_tween = create_tween()
		light_tween.tween_property(local_muzzle_flash, "light_energy", 0.0, 0.12)
	
	# Barrel recoil pulse
	var recoil_tween = create_tween()
	if barrel_l and barrel_r:
		barrel_l.position.z = 1.7
		barrel_r.position.z = 1.7
		recoil_tween.tween_property(barrel_l, "position:z", 2.1, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		recoil_tween.parallel().tween_property(barrel_r, "position:z", 2.1, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	
	_reset_charge_visuals()
	turret_state = TurretState.COOLDOWN
	cooldown_timer = fire_cooldown_time

func _handle_hit_flash(delta: float) -> void:
	if flash_hit_timer > 0.0:
		flash_hit_timer -= delta
		if flash_hit_timer <= 0.0 and body_mesh:
			body_mesh.material_override = mat_chassis

func take_hit(damage: int = 1, from_power: int = 1) -> void:
	if turret_state == TurretState.DESTROYED:
		return
		
	health -= damage
	
	# Notify PlayerShip for POWER progression
	var player = get_tree().get_first_node_in_group("player") as PlayerShip
	if player and player.has_method("on_target_hit_confirmed"):
		player.on_target_hit_confirmed(damage)
		
	if health <= 0:
		_destroy_turret()
	else:
		# Non-lethal Hit Feedback: White flash + scale punch
		flash_hit_timer = 0.12
		if body_mesh and hit_mat:
			body_mesh.material_override = hit_mat
			
		var punch_scale = 1.25 if from_power == 1 else (1.45 if from_power == 2 else 1.7)
		var tween = create_tween()
		scale = Vector3.ONE * punch_scale
		tween.tween_property(self, "scale", Vector3.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _destroy_turret() -> void:
	turret_state = TurretState.DESTROYED
	health = 0
	
	# Disable self Area3D collision properties deferred to prevent in/out signal flush errors
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)

	# Disable all collision shapes and areas deferred
	for child in get_children():
		if child is CollisionShape3D:
			child.set_deferred("disabled", true)
		elif child is Area3D:
			child.set_deferred("monitoring", false)
			child.set_deferred("monitorable", false)
			for grand_child in child.get_children():
				if grand_child is CollisionShape3D:
					grand_child.set_deferred("disabled", true)
	
	# Spawn geometric disassembly burst
	var burst_script = preload("res://art_tests/enemy_destruction_burst.gd")
	if burst_script:
		var burst = burst_script.new()
		var scene_root = get_tree().current_scene if get_tree().current_scene else get_tree().root
		if scene_root:
			scene_root.add_child(burst)
		var burst_arch = "rammer" if palette_theme == PaletteTheme.YELLOW else "stinger"
		burst.init_burst(burst_arch, global_transform, Vector3.ZERO)
	
	enemy_destroyed.emit(self)
	
	# Turret frees itself without affecting parent host structure
	queue_free()
