extends Node3D

# ==============================================================================
# VISUAL LAB 01 — INTERCEPTOR VISUAL TEST SCENE CONTROLLER
# Controls runtime inspection conveniences (toggle rotation with Space,
# toggle wireframes with F, reset transform with R, exit with Esc).
# ==============================================================================

@onready var interceptor: InterceptorMeshVisual = $InterceptorPrototype
@onready var info_label: Label = $CanvasLayer/InfoLabel

func _ready() -> void:
	_update_ui_text()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_SPACE:
			interceptor.auto_rotate = not interceptor.auto_rotate
			_update_ui_text()
		elif event.keycode == KEY_R:
			interceptor.rotation = Vector3.ZERO
		elif event.keycode == KEY_W:
			if interceptor.wire_mesh_inst:
				interceptor.wire_mesh_inst.visible = not interceptor.wire_mesh_inst.visible
				_update_ui_text()
		elif event.keycode == KEY_ESCAPE:
			get_tree().quit()

func _update_ui_text() -> void:
	if info_label == null:
		return
	var wire_vis = interceptor.wire_mesh_inst.visible if interceptor.wire_mesh_inst else true
	info_label.text = "[ VISUAL LAB 01 — BLUE INTERCEPTOR VECTOR-BODY PROTOTYPE ]\n" + \
		"Archetype: INTERCEPTOR (Blue / Crossing Cut-off Threat)\n" + \
		"Philosophy: Dark Polyhedral Mass (17 Verts / 24 Tris) + Controlled Vector Accents\n\n" + \
		"CONTROLS:\n" + \
		" [SPACE] Toggle Auto-Rotation (Currently: " + ("ON" if interceptor.auto_rotate else "PAUSED") + ")\n" + \
		" [R]     Reset Orientation\n" + \
		" [W]     Toggle Vector Contour Lines (Currently: " + ("ON" if wire_vis else "OFF") + ")\n" + \
		" [ESC]   Exit Test"
