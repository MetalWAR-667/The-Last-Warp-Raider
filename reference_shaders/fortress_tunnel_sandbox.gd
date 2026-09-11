# Nuevas variables
var mat_pulse: ShaderMaterial
var pulse_z: float = -250.0
@export var pulse_speed: float = 240.0
@export var pulse_spawn_z: float = -280.0
@export var pulse_despawn_z: float = 50.0

# En _init_materials(), reemplaza el material del hull:
func _init_materials() -> void:
	# Tunnel raymarch material
	mat_hull_wall = ShaderMaterial.new()
	mat_hull_wall.shader = preload("res://art_tests/fortress_tunnel_raymarch.gdshader")
	mat_hull_wall.set_shader_parameter("tunnel_radius", tunnel_radius)
	mat_hull_wall.set_shader_parameter("raymarch_steps", 24)
	mat_hull_wall.set_shader_parameter("quality_level", 0) # 0=high, 1=low
	
	# Pulse ring material
	mat_pulse = ShaderMaterial.new()
	mat_pulse.shader = preload("res://art_tests/fortress_pulse_ring.gdshader")
	mat_pulse.set_shader_parameter("pulse_z", pulse_z)
	
	# Resto de materiales igual...

# En _ready(), crea el pulse mesh:
func _ready() -> void:
	# ... código existente
	
	# Crear pulse ring mesh
	_create_pulse_ring()
	_update_ui()

func _create_pulse_ring() -> void:
	var pulse_mesh = MeshInstance3D.new()
	pulse_mesh.name = "PulseRing"
	
	var cyl = CylinderMesh.new()
	cyl.top_radius = tunnel_radius
	cyl.bottom_radius = tunnel_radius
	cyl.height = 40.0 # longitud del pulso
	cyl.radial_segments = 32
	cyl.rings = 1
	cyl.cap_top = false
	cyl.cap_bottom = false
	cyl.material = mat_pulse
	
	pulse_mesh.mesh = cyl
	pulse_mesh.position = Vector3(0, 0, pulse_z)
	tunnel_container.add_child(pulse_mesh)

# En _process(), actualiza el pulse:
func _process(delta: float) -> void:
	# ... código existente de scroll
	
	# Actualizar pulse position
	if bisection_mode != BisectionMode.BASELINE_A_STATIC:
		pulse_z += pulse_speed * delta
		
		# Recycle pulse
		if pulse_z > pulse_despawn_z:
			pulse_z = pulse_spawn_z
		
		# Actualizar pulse mesh position
		var pulse_node = tunnel_container.get_node_or_null("PulseRing")
		if pulse_node:
			pulse_node.position.z = pulse_z
		
		# Pasar pulse_z a ambos shaders
		if mat_hull_wall:
			mat_hull_wall.set_shader_parameter("pulse_z", pulse_z)
		if mat_pulse:
			mat_pulse.set_shader_parameter("pulse_z", pulse_z)

# Añade tecla debug [P] para resetear pulse:
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		# ... código existente
		
		# Reset pulse (Key [P])
		elif event.keycode == KEY_P:
			pulse_z = pulse_spawn_z
			_update_ui()

# Actualiza el UI para mostrar pulse status:
func _update_ui() -> void:
	if info_label:
		# ... código existente
		info_label.text += "\nPULSE: Z=%.1f | Speed=%.1f u/s | [P] Reset" % [pulse_z, pulse_speed]
