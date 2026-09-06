extends Node3D
class_name CelestialBody

@export var rotation_speed: float = 0.15
@export var base_scale: Vector3 = Vector3(18.0, 18.0, 18.0)

@onready var planet_mesh: MeshInstance3D = $PlanetMesh
@onready var atmosphere_mesh: MeshInstance3D = $AtmosphereMesh

var planet_mat: StandardMaterial3D
var atmo_mat: StandardMaterial3D

func _ready() -> void:
	planet_mat = StandardMaterial3D.new()
	planet_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# Dark deep indigo / dark purple planetary surface with subtle vector wireframe or rim
	planet_mat.albedo_color = Color(0.08, 0.05, 0.18, 1.0)
	if planet_mesh:
		planet_mesh.material_override = planet_mat
	
	atmo_mat = StandardMaterial3D.new()
	atmo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	atmo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	# Luminous cyan-violet atmospheric rim / aura
	atmo_mat.albedo_color = Color(0.15, 0.6, 1.0, 0.4)
	if atmosphere_mesh:
		atmosphere_mesh.material_override = atmo_mat

func _process(delta: float) -> void:
	rotate_y(delta * rotation_speed)
	rotate_x(delta * rotation_speed * 0.3)
