extends Node3D

@export var aim_depth: float = 40.0 # Depth plane in front of camera

@onready var camera: Camera3D = $Camera3D
@onready var player: PlayerShip = $PlayerShip
@onready var reticle_ui: AimReticle = $CanvasLayer/AimReticle
@onready var debug_label: Label = $CanvasLayer/DebugLabel
@onready var power_label: Label = $CanvasLayer/PowerLabel
@onready var power_bar: ProgressBar = $CanvasLayer/PowerBar
@onready var roll_label: Label = $CanvasLayer/RollLabel
@onready var power_banner: Label = $CanvasLayer/PowerBanner
@onready var transition_banner: Label = $CanvasLayer/TransitionBanner
@onready var reticle_3d_marker: MeshInstance3D = $Reticle3DMarker
@onready var screen_hit_flash: ColorRect = $CanvasLayer/ScreenHitFlash
@onready var starfield: Starfield = $Starfield
@onready var audio_player: AudioStreamPlayer = $HeroAudioPlayer

var reticle_3d_mat: StandardMaterial3D
var hit_flash_alpha: float = 0.0
var banner_timer: float = 0.0
var transition_banner_timer: float = 0.0

# Hero Transition State (T key triggers test hero transition)
var is_in_warp_burst: bool = false
var warp_transition_timer: float = 0.0
var original_fov: float = 65.0
var target_fov: float = 65.0

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	
	reticle_3d_mat = StandardMaterial3D.new()
	reticle_3d_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	reticle_3d_mat.albedo_color = Color(0.4, 2.5, 1.0, 0.9) # HDR Phosphor reticle marker
	if reticle_3d_marker:
		reticle_3d_marker.material_override = reticle_3d_mat
	
	if player:
		player.player_damaged.connect(_on_player_damaged)
		player.power_changed.connect(_on_power_changed)
		player.power_upgraded.connect(_on_power_upgraded)
		player.barrel_roll_state_changed.connect(_on_barrel_roll_state_changed)
		_on_power_changed(player.power_level, player.power_charge, player.charge_to_tier_2)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.is_echo():
		if event.keycode == KEY_T:
			trigger_hero_warp_transition()

func trigger_hero_warp_transition() -> void:
	if is_in_warp_burst:
		return
	is_in_warp_burst = true
	warp_transition_timer = 2.8
	
	if audio_player and audio_player.stream:
		audio_player.play()
	
	if transition_banner:
		transition_banner.text = ">>> HYPERSPACE ACCELERATION <<<"
		transition_banner.visible = true
		transition_banner_timer = 2.5
	
	if starfield:
		starfield.set_warp_speed(190.0, 3.0)
	
	target_fov = 85.0

func _process(delta: float) -> void:
	var mouse_pos = get_viewport().get_mouse_position()
	
	if is_in_warp_burst:
		warp_transition_timer -= delta
		if warp_transition_timer <= 0.0:
			is_in_warp_burst = false
			target_fov = original_fov
			if starfield:
				starfield.set_warp_speed(35.0, 2.0)
	
	if camera:
		camera.fov = lerpf(camera.fov, target_fov, 4.0 * delta)
	
	# Raycast from camera through mouse position to aim depth plane (Z = -aim_depth)
	var ray_origin = camera.project_ray_origin(mouse_pos)
	var ray_dir = camera.project_ray_normal(mouse_pos)
	
	var target_z = camera.global_position.z - aim_depth
	
	var aim_world_pos: Vector3
	if absf(ray_dir.z) > 0.0001:
		var t = (target_z - ray_origin.z) / ray_dir.z
		aim_world_pos = ray_origin + ray_dir * t
	else:
		aim_world_pos = ray_origin + ray_dir * aim_depth
	
	if player:
		player.set_aim_target(aim_world_pos)
	
	if reticle_3d_marker:
		reticle_3d_marker.global_position = aim_world_pos
	
	var is_locked = _check_target_lock(player.global_position, aim_world_pos)
	
	if reticle_ui:
		reticle_ui.update_reticle_position(mouse_pos, is_locked)
	
	_handle_screen_hit_flash(delta)
	_handle_banner(delta)
	
	if debug_label and player:
		debug_label.text = "CUT 5B: ATTACK RUNS + BARREL ROLL\nWASD: Move | Mouse: Aim/Fire | [Shift/Q/E]: Barrel Roll | [T]: Warp Test\nShield: %d / %d | Ship: (%.1f, %.1f)" % [
			player.current_shield, player.max_shield, player.position.x, player.position.y
		]

func _on_barrel_roll_state_changed(is_rolling: bool, cooldown_left: float, _cooldown_max: float) -> void:
	if not roll_label:
		return
	if is_rolling:
		roll_label.text = "ROLL: >>> EVADING <<<"
		roll_label.modulate = Color(3.0, 2.5, 0.5) # Bright gold
	elif cooldown_left > 0.0:
		roll_label.text = "ROLL: COOLDOWN (%.1fs)" % cooldown_left
		roll_label.modulate = Color(0.6, 0.6, 0.6)
	else:
		roll_label.text = "ROLL: [READY] (Shift / Q / E)"
		roll_label.modulate = Color(0.2, 2.5, 1.2) # Bright green

func _on_power_changed(level: int, current_charge: float, max_charge: float) -> void:
	if not power_label or not power_bar:
		return
	
	var tier_roman = ["I", "II", "III"][clampi(level - 1, 0, 2)]
	var tier_color = [Color(0.3, 2.0, 2.5), Color(0.2, 2.5, 1.2), Color(3.0, 2.8, 0.8)][clampi(level - 1, 0, 2)]
	
	if level >= 3:
		power_label.text = "WEAPON: POWER III [MAXIMUM]"
		power_label.modulate = tier_color
		power_bar.max_value = 1.0
		power_bar.value = 1.0
	else:
		var next_tier = "II" if level == 1 else "III"
		power_label.text = "WEAPON: POWER %s  (→ Tier %s: %d/%d)" % [tier_roman, next_tier, int(current_charge), int(max_charge)]
		power_label.modulate = tier_color
		power_bar.max_value = max_charge
		power_bar.value = current_charge

func _on_power_upgraded(new_level: int) -> void:
	if power_banner:
		var tier_roman = ["I", "II", "III"][clampi(new_level - 1, 0, 2)]
		power_banner.text = ">>> POWER UP: TIER %s <<<" % tier_roman
		power_banner.modulate = [Color(0.3, 2.0, 2.5), Color(0.2, 2.5, 1.2), Color(3.0, 2.8, 0.8)][clampi(new_level - 1, 0, 2)]
		power_banner.visible = true
		banner_timer = 1.5

func _handle_banner(delta: float) -> void:
	if banner_timer > 0.0:
		banner_timer -= delta
		if banner_timer <= 0.0 and power_banner:
			power_banner.visible = false
	
	if transition_banner_timer > 0.0:
		transition_banner_timer -= delta
		if transition_banner_timer <= 0.0 and transition_banner:
			transition_banner.visible = false

func _on_player_damaged() -> void:
	hit_flash_alpha = 0.35

func _handle_screen_hit_flash(delta: float) -> void:
	if screen_hit_flash:
		if hit_flash_alpha > 0.0:
			hit_flash_alpha -= delta * 2.5
			if hit_flash_alpha < 0.0:
				hit_flash_alpha = 0.0
			screen_hit_flash.color = Color(1.0, 0.0, 0.0, hit_flash_alpha)

func _check_target_lock(from_pos: Vector3, to_pos: Vector3) -> bool:
	var shoot_dir = (to_pos - from_pos).normalized()
	var targets = get_tree().get_nodes_in_group("targets")
	for node in targets:
		if node is GreyboxTarget:
			var target_pos = node.global_position
			var to_target = target_pos - from_pos
			var proj_dist = to_target.dot(shoot_dir)
			if proj_dist > 0:
				var closest_point = from_pos + shoot_dir * proj_dist
				if closest_point.distance_to(target_pos) < 2.2:
					return true
	return false
