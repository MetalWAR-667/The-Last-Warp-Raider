extends Node3D

const ToroidPlayerMeshVisual = preload("res://art_tests/toroid_player_mesh_visual.gd")
const ShieldEnvelope = preload("res://art_tests/shield_envelope.gd")

# ==============================================================================
# SHIELD VISUAL LAB 01 — TEST SCENE CONTROLLER
# Controls runtime inspection for the Player Shield Energy Envelope:
# - [0]: Gameplay View (Behind & Above)
# - [1]: Front Attack View
# - [2]: Side Profile View
# - [3]: Rear Engine View
# - [SPACE]: Toggle Auto-Rotation
# - [H]: Simulate Shield Hit (ACTIVE -> IMPACT -> COLLAPSE -> DOWN)
# - [R]: Simulate Shield Recharge (DOWN -> RECHARGING -> ACTIVE)
# - [I]: Toggle Idle Field On/Off (Comparison)
# - [B]: Simulate Barrel Roll Evasion
# - [P]: Toggle Particle Exhaust Trails
# - [F]: Simulate Cannon Muzzle Flash
# - [ESC]: Exit Test
# ==============================================================================

@onready var assembly: Node3D = $PlayerAssembly
@onready var ship: ToroidPlayerMeshVisual = $PlayerAssembly/ToroidPlayerPrototype
@onready var shield: ShieldEnvelope = $PlayerAssembly/ShieldEnvelope
@onready var camera: Camera3D = $Camera3D
@onready var info_label: Label = $CanvasLayer/InfoLabel

var active_view_name: String = "[0] Gameplay View (Behind & Above)"
var is_rolling: bool = false
var roll_timer: float = 0.0
const ROLL_DURATION: float = 0.45
var is_auto_rotating: bool = false

# Preset Camera Angles
const CAM_PRESETS := {
	0: {"pos": Vector3(0.0, 2.2, 5.5), "rot": Vector3(deg_to_rad(-16.0), 0.0, 0.0), "name": "[0] Gameplay View (Behind & Above)"},
	1: {"pos": Vector3(0.0, 0.6, -4.8), "rot": Vector3(deg_to_rad(-4.0), deg_to_rad(180.0), 0.0), "name": "[1] Front Attack View"},
	2: {"pos": Vector3(5.2, 0.8, 0.0), "rot": Vector3(deg_to_rad(-6.0), deg_to_rad(90.0), 0.0), "name": "[2] Side Profile View"},
	3: {"pos": Vector3(0.0, 0.4, 4.0), "rot": Vector3(deg_to_rad(-4.0), 0.0, 0.0), "name": "[3] Rear Engine View"},
}

func _ready() -> void:
	if ship:
		ship.auto_rotate = false
	_switch_camera_preset(0, false)
	_update_ui_text()

func _process(delta: float) -> void:
	if is_auto_rotating and assembly and not is_rolling:
		assembly.rotate_y(0.65 * delta)
		assembly.rotate_x(0.2 * delta)
		assembly.rotate_z(0.15 * delta)
	
	if is_rolling and assembly:
		roll_timer += delta
		var progress = clampf(roll_timer / ROLL_DURATION, 0.0, 1.0)
		var eased_spin = ease(progress, 0.5) * TAU
		assembly.rotation.z = eased_spin
		if progress >= 1.0:
			is_rolling = false
			assembly.rotation.z = 0.0

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_SPACE:
			is_auto_rotating = not is_auto_rotating
			if not is_auto_rotating and assembly:
				assembly.rotation = Vector3.ZERO
			_update_ui_text()
		elif event.keycode == KEY_H:
			if shield:
				shield.trigger_impact_sequence()
		elif event.keycode == KEY_R:
			if shield:
				shield.trigger_recharge_sequence()
		elif event.keycode == KEY_I:
			if shield:
				var is_now_active = (shield.current_state == ShieldEnvelope.ShieldVisualState.DOWN)
				shield.set_shield_active(is_now_active)
		elif event.keycode == KEY_B:
			_trigger_sample_barrel_roll()
		elif event.keycode == KEY_P:
			if ship:
				ship.particles_enabled = not ship.particles_enabled
		elif event.keycode == KEY_F:
			_trigger_muzzle_flash_pulse()
		elif event.keycode == KEY_0:
			_switch_camera_preset(0)
		elif event.keycode == KEY_1:
			_switch_camera_preset(1)
		elif event.keycode == KEY_2:
			_switch_camera_preset(2)
		elif event.keycode == KEY_3:
			_switch_camera_preset(3)
		elif event.keycode == KEY_ESCAPE:
			get_tree().quit()
		_update_ui_text()

func _switch_camera_preset(preset_idx: int, animate: bool = true) -> void:
	if not CAM_PRESETS.has(preset_idx) or not camera:
		return
	var target = CAM_PRESETS[preset_idx]
	active_view_name = target["name"]
	
	if animate:
		var tween = create_tween().set_parallel(true)
		tween.tween_property(camera, "position", target["pos"], 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.tween_property(camera, "rotation", target["rot"], 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		camera.position = target["pos"]
		camera.rotation = target["rot"]
	
	_update_ui_text()

func _trigger_sample_barrel_roll() -> void:
	if is_rolling or assembly == null:
		return
	is_rolling = true
	roll_timer = 0.0
	is_auto_rotating = false
	assembly.rotation = Vector3.ZERO

func _trigger_muzzle_flash_pulse() -> void:
	if ship and ship.cannon_mat:
		var orig_color = ship.cannon_mat.albedo_color
		ship.cannon_mat.albedo_color = Color(2.5, 2.5, 3.0, 1.0)
		var tween = create_tween()
		tween.tween_property(ship.cannon_mat, "albedo_color", orig_color, 0.12)

func _update_ui_text() -> void:
	if info_label == null:
		return
	var state_name = "ACTIVE / IDLE"
	if shield:
		match shield.current_state:
			ShieldEnvelope.ShieldVisualState.DOWN: state_name = "DOWN (Depleted / Inactive)"
			ShieldEnvelope.ShieldVisualState.ACTIVE_IDLE: state_name = "ACTIVE / IDLE (Subtle Fresnel Envelope)"
			ShieldEnvelope.ShieldVisualState.IMPACT: state_name = ">>> IMPACT FLASH <<<"
			ShieldEnvelope.ShieldVisualState.COLLAPSE: state_name = "COLLAPSE / DISSOLVE"
			ShieldEnvelope.ShieldVisualState.RECHARGING: state_name = "RECHARGING (Energy Sweep)"
	
	var r_status = "ON" if is_auto_rotating else "PAUSED"
	var p_status = "ON" if (ship and ship.particles_enabled) else "OFF"
	
	info_label.text = "[ SHIELD VISUAL LAB 01 — ENERGY ENVELOPE PROTOTYPE ]\n" + \
		"Active View: " + active_view_name + "\n" + \
		"Shield State: " + state_name + "\n" + \
		"Philosophy: Subtle Translucent Field + Bright Impact Flash + Decisive Collapse + Forward Sweep Recharge\n\n" + \
		"CONTROLS:\n" + \
		" [H]     Simulate SHIELD HIT (Active -> Impact Flash -> Collapse -> Down)\n" + \
		" [R]     Simulate RECHARGE (Down -> Energy Sweep -> Active)\n" + \
		" [I]     Toggle IDLE Field (Instant Comparison Active / Down)\n" + \
		" [B]     Simulate Barrel Roll Evasion with Shield\n" + \
		" [0] Gameplay  [1] Front View  [2] Side View  [3] Rear View\n" + \
		" [SPACE] Toggle Auto-Rotation (Currently: " + r_status + ")\n" + \
		" [P]     Toggle Engine Particle Trails (Currently: " + p_status + ")\n" + \
		" [F]     Simulate Cannon Muzzle Flash\n" + \
		" [ESC]   Exit Test"