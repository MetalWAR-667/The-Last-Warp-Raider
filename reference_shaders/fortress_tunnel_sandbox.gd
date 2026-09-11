extends Node3D

# ==============================================================================
# REFERENCE / PROTOTYPE SANDBOX SNIPPET
# ==============================================================================

enum BisectionMode {
	BASELINE_A_STATIC,
	COMBINED_0C
}

var bisection_mode: BisectionMode = BisectionMode.COMBINED_0C

var mat_hull_wall: ShaderMaterial
var mat_pulse: ShaderMaterial
var pulse_z: float = -250.0
@export var tunnel_radius: float = 16.0
@export var pulse_speed: float = 240.0
@export var pulse_spawn_z: float = -280.0
@export var pulse_despawn_z: float = 50.0

@onready var tunnel_container: Node3D = $TunnelContainer if has_node("TunnelContainer") else null
@onready var info_label: Label = $CanvasLayer/InfoLabel if has_node("CanvasLayer/InfoLabel") else null

func _ready() -> void:
	if not tunnel_container:
		tunnel_container = Node3D.new()
		tunnel_container.name = "TunnelContainer"
		add_child(tunnel_container)
	_init_materials()
	_create_pulse_ring()
	_update_ui()

func _init_materials() -> void:
	mat_hull_wall = ShaderMaterial.new()
	mat_hull_wall.shader = preload("res://art_tests/fortress_tunnel_raymarch.gdshader")
	mat_hull_wall.set_shader_parameter("travel_speed", 120.0)
	mat_hull_wall.set_shader_parameter("max_steps", 48)
	
	mat_pulse = ShaderMaterial.new()
	mat_pulse.shader = preload("res://art_tests/fortress_pulse_ring.gdshader")
	mat_pulse.set_shader_parameter("pulse_z", pulse_z)

func _create_pulse_ring() -> void:
	var pulse_mesh = MeshInstance3D.new()
	pulse_mesh.name = "PulseRing"
	
	var cyl = CylinderMesh.new()
	cyl.top_radius = tunnel_radius
	cyl.bottom_radius = tunnel_radius
	cyl.height = 40.0
	cyl.radial_segments = 32
	cyl.rings = 1
	cyl.cap_top = false
	cyl.cap_bottom = false
	cyl.material = mat_pulse
	
	pulse_mesh.mesh = cyl
	pulse_mesh.position = Vector3(0, 0, pulse_z)
	if tunnel_container:
		tunnel_container.add_child(pulse_mesh)

func _process(delta: float) -> void:
	if bisection_mode != BisectionMode.BASELINE_A_STATIC:
		pulse_z += pulse_speed * delta
		if pulse_z > pulse_despawn_z:
			pulse_z = pulse_spawn_z
		
		if tunnel_container:
			var pulse_node = tunnel_container.get_node_or_null("PulseRing")
			if pulse_node:
				pulse_node.position.z = pulse_z
		
		if mat_hull_wall:
			mat_hull_wall.set_shader_parameter("pulse_z", pulse_z)
		if mat_pulse:
			mat_pulse.set_shader_parameter("pulse_z", pulse_z)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_P:
			pulse_z = pulse_spawn_z
			_update_ui()

func _update_ui() -> void:
	if info_label:
		info_label.text = "PULSE: Z=%.1f | Speed=%.1f u/s | [P] Reset" % [pulse_z, pulse_speed]
