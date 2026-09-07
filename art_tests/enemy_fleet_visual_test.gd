extends Node3D

# ==============================================================================
# VISUAL LAB 02 — ENEMY FLEET VISUAL TEST SCENE CONTROLLER
# Controls runtime inspection conveniences for all 5 archetypes:
# - [SPACE]: Toggle Auto-Rotation across all ships
# - [R]: Reset orientation of all ships
# - [W]: Toggle Vector Contour Lines across all ships
# - [1] to [5]: Focus / solo specific ship or view all
# - [ESC]: Exit Test
# ==============================================================================

@onready var stinger: Node3D = $Fleet/Stinger_RED
@onready var raider: Node3D = $Fleet/Raider_GREEN
@onready var rammer: Node3D = $Fleet/Rammer_ORANGE
@onready var weaver: Node3D = $Fleet/Weaver_PURPLE
@onready var interceptor: Node3D = $Fleet/Interceptor_BLUE
@onready var camera: Camera3D = $Camera3D
@onready var info_label: Label = $CanvasLayer/InfoLabel

var ships: Array[Node3D] = []
var global_rotate: bool = true
var global_wires: bool = true
var focused_ship_idx: int = -1 # -1 = All Fleet

var default_cam_pos = Vector3(0.0, 3.5, 12.0)
var default_cam_rot = Vector3(deg_to_rad(-12.0), 0.0, 0.0)

func _ready() -> void:
	ships = [stinger, raider, rammer, weaver, interceptor]
	_update_ui_text()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_SPACE:
			global_rotate = not global_rotate
			for s in ships:
				if s and "auto_rotate" in s:
					s.auto_rotate = global_rotate
			_update_ui_text()
		elif event.keycode == KEY_R:
			for s in ships:
				if s:
					s.rotation = Vector3.ZERO
		elif event.keycode == KEY_W:
			global_wires = not global_wires
			for s in ships:
				if s and "wire_mesh_inst" in s and s.wire_mesh_inst:
					s.wire_mesh_inst.visible = global_wires
			_update_ui_text()
		elif event.keycode == KEY_0:
			_focus_ship(-1)
		elif event.keycode == KEY_1:
			_focus_ship(0) # STINGER
		elif event.keycode == KEY_2:
			_focus_ship(1) # RAIDER
		elif event.keycode == KEY_3:
			_focus_ship(2) # RAMMER
		elif event.keycode == KEY_4:
			_focus_ship(3) # WEAVER
		elif event.keycode == KEY_5:
			_focus_ship(4) # INTERCEPTOR
		elif event.keycode == KEY_ESCAPE:
			get_tree().quit()

func _focus_ship(idx: int) -> void:
	focused_ship_idx = idx
	if idx == -1:
		# Return camera to wide fleet view
		var tween = create_tween().set_parallel(true)
		tween.tween_property(camera, "position", default_cam_pos, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.tween_property(camera, "rotation", default_cam_rot, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		var target_ship = ships[idx]
		if target_ship:
			var ship_pos = target_ship.position
			var target_cam_pos = ship_pos + Vector3(0.0, 1.2, 4.8)
			var tween = create_tween().set_parallel(true)
			tween.tween_property(camera, "position", target_cam_pos, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tween.tween_property(camera, "rotation", Vector3(deg_to_rad(-8.0), 0.0, 0.0), 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_update_ui_text()

func _update_ui_text() -> void:
	if info_label == null:
		return
	var mode_str = "ALL FLEET (Wide View)"
	if focused_ship_idx == 0: mode_str = "1: STINGER [RED] — Anchor / Pylon Outriggers"
	elif focused_ship_idx == 1: mode_str = "2: RAIDER [GREEN] — Transient / 4-Prong Blades"
	elif focused_ship_idx == 2: mode_str = "3: RAMMER [ORANGE] — Kamikaze / Dart Missile"
	elif focused_ship_idx == 3: mode_str = "4: WEAVER [PURPLE] — Evasive / Inverted-Gull Beak"
	elif focused_ship_idx == 4: mode_str = "5: INTERCEPTOR [BLUE] — Crossing / Swept Delta"
	
	info_label.text = "[ VISUAL LAB 02 — COMPLETE 5-ARCHETYPE VECTOR-BODY FLEET ]\n" + \
		"Active View: " + mode_str + "\n" + \
		"Philosophy: Dark Low-Poly Mass + Structural Wire + Archetype-Colored Wire Energy\n\n" + \
		"CONTROLS:\n" + \
		" [1] STINGER  [2] RAIDER  [3] RAMMER  [4] WEAVER  [5] INTERCEPTOR  [0] ALL FLEET\n" + \
		" [SPACE] Toggle Rotation (Currently: " + ("ON" if global_rotate else "PAUSED") + ")\n" + \
		" [R]     Reset Orientation\n" + \
		" [W]     Toggle Vector Wires (Currently: " + ("ON" if global_wires else "OFF") + ")\n" + \
		" [ESC]   Exit Test"
