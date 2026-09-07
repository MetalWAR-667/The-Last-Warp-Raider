extends Node3D

const ToroidPlayerMeshVisual = preload("res://art_tests/toroid_player_mesh_visual.gd")

# ==============================================================================
# PLAYER SHIP VISUAL LAB 01B — TEST SCENE CONTROLLER
# Controls runtime inspection for the Broken Toroid Assault Craft prototype:
# - [0]: Default Gameplay View (Behind & Above)
# - [1]: Rear / 4-Engine Propulsion View
# - [2]: Side Profile View
# - [3]: Front Attack View
# - [SPACE]: Toggle Auto-Rotation
# - [R]: Reset Orientation
# - [B]: Test Barrel Roll Evasion (360-deg spin + 4-trail particle helix)
# - [P]: Toggle Particle Exhaust Trails
# - [F]: Test Alternating Laser Muzzle Flash
# - [ESC]: Exit Test
# ==============================================================================

@onready var ship: ToroidPlayerMeshVisual = $ToroidPlayerPrototype
@onready var camera: Camera3D = $Camera3D
@onready var info_label: Label = $CanvasLayer/InfoLabel

var active_view_name: String = "[0] Gameplay View (Behind & Above)"
var is_rolling: bool = false
var roll_timer: float = 0.0
const ROLL_DURATION: float = 0.45

# Preset Camera Angles
const CAM_PRESETS := {
	0: {"pos": Vector3(0.0, 2.2, 5.5), "rot": Vector3(deg_to_rad(-16.0), 0.0, 0.0), "name": "[0] Gameplay View (Behind & Above)"},
	1: {"pos": Vector3(0.0, 0.4, 4.0), "rot": Vector3(deg_to_rad(-4.0), 0.0, 0.0), "name": "[1] Rear / 4-Engine Propulsion View"},
	2: {"pos": Vector3(5.2, 0.8, 0.0), "rot": Vector3(deg_to_rad(-6.0), deg_to_rad(90.0), 0.0), "name": "[2] Side Profile View"},
	3: {"pos": Vector3(0.0, 0.6, -4.8), "rot": Vector3(deg_to_rad(-4.0), deg_to_rad(180.0), 0.0), "name": "[3] Front Attack View"},
}

func _ready() -> void:
	_switch_camera_preset(0, false)
	_update_ui_text()

func _process(delta: float) -> void:
	if is_rolling and ship:
		roll_timer += delta
		var progress = clampf(roll_timer / ROLL_DURATION, 0.0, 1.0)
		var eased_spin = ease(progress, 0.5) * TAU
		ship.rotation.z = eased_spin
		if progress >= 1.0:
			is_rolling = false
			ship.rotation.z = 0.0
			if ship.auto_rotate:
				ship.set_process(true)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_SPACE:
			if ship:
				ship.auto_rotate = not ship.auto_rotate
				if not ship.auto_rotate:
					ship.rotation = Vector3.ZERO
			_update_ui_text()
		elif event.keycode == KEY_R:
			if ship:
				ship.rotation = Vector3.ZERO
		elif event.keycode == KEY_0:
			_switch_camera_preset(0)
		elif event.keycode == KEY_1:
			_switch_camera_preset(1)
		elif event.keycode == KEY_2:
			_switch_camera_preset(2)
		elif event.keycode == KEY_3:
			_switch_camera_preset(3)
		elif event.keycode == KEY_B:
			_trigger_sample_barrel_roll()
		elif event.keycode == KEY_P:
			if ship:
				ship.particles_enabled = not ship.particles_enabled
			_update_ui_text()
		elif event.keycode == KEY_F:
			_trigger_muzzle_flash_pulse()
		elif event.keycode == KEY_ESCAPE:
			get_tree().quit()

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
	if is_rolling or ship == null:
		return
	is_rolling = true
	roll_timer = 0.0
	ship.auto_rotate = false

func _trigger_muzzle_flash_pulse() -> void:
	if ship and ship.cannon_mat:
		var orig_color = ship.cannon_mat.albedo_color
		ship.cannon_mat.albedo_color = Color(2.5, 2.5, 3.0, 1.0)
		var tween = create_tween()
		tween.tween_property(ship.cannon_mat, "albedo_color", orig_color, 0.12)

func _update_ui_text() -> void:
	if info_label == null:
		return
	var p_status = "ON" if (ship and ship.particles_enabled) else "OFF"
	var r_status = "ON" if (ship and ship.auto_rotate) else "PAUSED"
	
	info_label.text = "[ PLAYER SHIP VISUAL LAB 01B — BROKEN TOROID COMPOSITION ]\n" + \
		"Active View: " + active_view_name + "\n" + \
		"Hierarchy: Slender Fuselage + Broken Toroid Arcs (Open Negative Space) + 4 Engines + Twin Inboard Cannons\n\n" + \
		"CONTROLS:\n" + \
		" [0] Gameplay View  [1] Rear 4-Engines  [2] Side Profile  [3] Front View\n" + \
		" [SPACE] Toggle Auto-Rotation (Currently: " + r_status + ")\n" + \
		" [B]     Simulate Barrel Roll (360-deg Evasion Spin + Quad Trail Helix)\n" + \
		" [P]     Toggle 4-Trail Particle Exhaust (Currently: " + p_status + ")\n" + \
		" [F]     Simulate Cannon Muzzle Flash\n" + \
		" [R]     Reset Orientation\n" + \
		" [ESC]   Exit Test"