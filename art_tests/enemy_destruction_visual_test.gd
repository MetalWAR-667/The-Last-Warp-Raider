extends Node3D

# ==============================================================================
# ENEMY DESTRUCTION VISUAL LAB 01 — TEST CONTROLLER
# Interactive Lab Controls:
#  [1] STINGER  [2] RAIDER  [3] RAMMER  [4] WEAVER  [5] INTERCEPTOR
#  [K] Trigger Catastrophic Destruction Burst on Current Enemy
#  [R] Reset / Respawn Current Enemy
#  [SPACE] Toggle Idle Turntable / Inspection Motion
#  [B] Rapid Multi-Kill Stress Burst (Destroys & Respawns multiple crafts in quick succession)
#  [0] Gameplay-like Camera (Perspective)
#  [6] Close Inspection Camera
#  [ESC] Exit Lab
# ==============================================================================

const ARCHETYPES = ["stinger", "raider", "rammer", "weaver", "interceptor"]
const ARCHETYPE_SCRIPTS = {
	"stinger": preload("res://art_tests/stinger_mesh_visual.gd"),
	"raider": preload("res://art_tests/raider_mesh_visual.gd"),
	"rammer": preload("res://art_tests/rammer_mesh_visual.gd"),
	"weaver": preload("res://art_tests/weaver_mesh_visual.gd"),
	"interceptor": preload("res://art_tests/interceptor_mesh_visual.gd")
}

@onready var ship_mount: Node3D = $ShipMount
@onready var camera: Camera3D = $Camera3D
@onready var info_label: Label = $CanvasLayer/InfoLabel

var destruction_burst_script = preload("res://art_tests/enemy_destruction_burst.gd")

var current_archetype_idx: int = 0
var current_ship_node: Node3D = null
var auto_rotate: bool = true

var cam_mode: int = 0 # 0 = Gameplay (Z=9.0), 1 = Close (Z=4.8)
var cam_pos_gameplay = Vector3(0.0, 1.8, 8.5)
var cam_pos_close = Vector3(0.0, 0.8, 4.5)

# Rapid multi-kill test state
var multi_kill_active: bool = false
var multi_kill_timer: float = 0.0
var multi_kill_count: int = 0

func _ready() -> void:
	_spawn_enemy(0)
	_update_ui_text()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_1: _select_archetype(0)
			KEY_2: _select_archetype(1)
			KEY_3: _select_archetype(2)
			KEY_4: _select_archetype(3)
			KEY_5: _select_archetype(4)
			KEY_K: trigger_destruction()
			KEY_R: _respawn_current()
			KEY_SPACE:
				auto_rotate = not auto_rotate
				if current_ship_node and "auto_rotate" in current_ship_node:
					current_ship_node.auto_rotate = auto_rotate
				_update_ui_text()
			KEY_B:
				_start_rapid_multi_kill_test()
			KEY_0:
				_set_camera_mode(0)
			KEY_6:
				_set_camera_mode(1)
			KEY_ESCAPE:
				get_tree().quit()

func _select_archetype(idx: int) -> void:
	if idx < 0 or idx >= ARCHETYPES.size():
		return
	current_archetype_idx = idx
	_spawn_enemy(current_archetype_idx)

func _spawn_enemy(idx: int) -> void:
	if current_ship_node and is_instance_valid(current_ship_node):
		current_ship_node.queue_free()
		current_ship_node = null
	
	var arch_name = ARCHETYPES[idx]
	var script_res = ARCHETYPE_SCRIPTS.get(arch_name, null)
	if script_res:
		current_ship_node = script_res.new()
		current_ship_node.name = "InspectedEnemy_" + arch_name.to_upper()
		if "auto_rotate" in current_ship_node:
			current_ship_node.auto_rotate = auto_rotate
		ship_mount.add_child(current_ship_node)
	_update_ui_text()

func _respawn_current() -> void:
	_spawn_enemy(current_archetype_idx)

func trigger_destruction(custom_offset: Vector3 = Vector3.ZERO) -> void:
	if current_ship_node and is_instance_valid(current_ship_node):
		var arch_name = ARCHETYPES[current_archetype_idx]
		var xform = current_ship_node.global_transform
		xform.origin += custom_offset
		
		# Instant disappearance of intact craft
		current_ship_node.queue_free()
		current_ship_node = null
		
		# Spawn geometric disassembly burst
		var burst = destruction_burst_script.new()
		add_child(burst)
		burst.init_burst(arch_name, xform, Vector3.ZERO)
		
		_update_ui_text()

func _start_rapid_multi_kill_test() -> void:
	multi_kill_active = true
	multi_kill_timer = 0.0
	multi_kill_count = 0

func _process(delta: float) -> void:
	if multi_kill_active:
		multi_kill_timer += delta
		if multi_kill_timer >= 0.14:
			multi_kill_timer = 0.0
			multi_kill_count += 1
			
			# Cycle through archetypes rapidly and burst them across a slight spread
			var arch_idx = (current_archetype_idx + multi_kill_count) % ARCHETYPES.size()
			var spread_x = (float(multi_kill_count % 3) - 1.0) * 3.2
			var spread_y = (float((multi_kill_count / 3) % 2) - 0.5) * 2.0
			var burst_pos = Vector3(spread_x, spread_y, 0.0)
			
			var burst = destruction_burst_script.new()
			add_child(burst)
			var burst_xform = Transform3D(Basis(), burst_pos)
			burst.init_burst(ARCHETYPES[arch_idx], burst_xform, Vector3.ZERO)
			
			if multi_kill_count >= 5:
				multi_kill_active = false
				# Respawn current enemy in center
				_respawn_current()

func _set_camera_mode(mode: int) -> void:
	cam_mode = mode
	var target_pos = cam_pos_gameplay if cam_mode == 0 else cam_pos_close
	var tween = create_tween().set_parallel(true)
	tween.tween_property(camera, "position", target_pos, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_update_ui_text()

func _update_ui_text() -> void:
	if info_label == null:
		return
	var arch_name = ARCHETYPES[current_archetype_idx].to_upper()
	var state_str = "INTACT (Ready to Kill)" if (current_ship_node and is_instance_valid(current_ship_node)) else "DESTROYED (Press [R] or [1-5] to Respawn)"
	
	info_label.text = "[ ENEMY DESTRUCTION VISUAL LAB 01 — GEOMETRIC DISASSEMBLY BURST ]\n" + \
		"Current Archetype: " + arch_name + " | State: " + state_str + "\n" + \
		"Philosophy: Kill Flash -> Structural Disassembly -> Low-Poly Facets Outward -> Archetype Energy Burst\n\n" + \
		"CONTROLS:\n" + \
		" [K]     TRIGGER DESTRUCTION BURST\n" + \
		" [R]     RESPAWN CURRENT CRAFT\n" + \
		" [B]     RAPID MULTI-KILL STRESS TEST (5 overlapping bursts)\n" + \
		" [1] STINGER (Red)  [2] RAIDER (Green)  [3] RAMMER (Orange)  [4] WEAVER (Purple)  [5] INTERCEPTOR (Blue)\n" + \
		" [SPACE] Toggle Rotation (Currently: " + ("ON" if auto_rotate else "PAUSED") + ")\n" + \
		" [0]     Gameplay Cam  [6] Close Cam (Currently: " + ("Gameplay" if cam_mode == 0 else "Close") + ")\n" + \
		" [ESC]   Exit Lab"
