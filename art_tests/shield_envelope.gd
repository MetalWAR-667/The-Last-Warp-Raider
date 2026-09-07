@tool
extends Node3D
class_name ShieldEnvelope

# ==============================================================================
# SHIELD VISUAL LAB 01 — SHIELD ENVELOPE CONTROLLER
# Manages the reactive energy envelope around the player assault craft.
# States:
#   - ACTIVE_IDLE: Faint translucent energy field, subtle edge Fresnel.
#   - IMPACT: Rapid blue-white HDR flash + pulse expansion (0.22s).
#   - COLLAPSE: Cohesion loss / dissolve into DOWN state (0.35s).
#   - DOWN: Visually absent (alpha = 0, discarded).
#   - RECHARGING: Energizing forward sweep along Z axis (0.65s).
# ==============================================================================

enum ShieldVisualState {
	DOWN,
	ACTIVE_IDLE,
	IMPACT,
	COLLAPSE,
	RECHARGING
}

@export_group("Shield Dimensions")
@export var shield_scale: Vector3 = Vector3(2.15, 0.95, 2.15):
	set(val):
		shield_scale = val
		if mesh_instance:
			mesh_instance.scale = shield_scale

@export_group("Colors")
@export var base_field_color: Color = Color(0.12, 0.65, 1.0, 1.0):
	set(val):
		base_field_color = val
		_update_shader_params()
@export var rim_color: Color = Color(0.3, 1.6, 3.0, 1.0):
	set(val):
		rim_color = val
		_update_shader_params()
@export var impact_color: Color = Color(2.8, 3.2, 4.0, 1.0):
	set(val):
		impact_color = val
		_update_shader_params()

@export_group("Idle Field Properties")
@export_range(0.0, 0.5, 0.01) var idle_opacity: float = 0.05:
	set(val):
		idle_opacity = val
		_update_shader_params()
@export_range(0.0, 3.0, 0.05) var idle_emission: float = 0.6:
	set(val):
		idle_emission = val
		_update_shader_params()
@export_range(0.5, 8.0, 0.1) var fresnel_power: float = 3.5:
	set(val):
		fresnel_power = val
		_update_shader_params()
@export_range(0.0, 5.0, 0.1) var fresnel_strength: float = 1.8:
	set(val):
		fresnel_strength = val
		_update_shader_params()

@export_group("Animation Timings")
@export_range(0.1, 1.0, 0.02) var impact_duration: float = 0.22
@export_range(0.1, 1.0, 0.02) var collapse_duration: float = 0.35
@export_range(0.2, 2.0, 0.05) var recharge_duration: float = 0.65

var current_state: ShieldVisualState = ShieldVisualState.ACTIVE_IDLE
var state_timer: float = 0.0

var mesh_instance: MeshInstance3D = null
var shader_mat: ShaderMaterial = null
var shield_shader = preload("res://art_tests/shield_envelope.gdshader")

func _ready() -> void:
	_setup_mesh()
	_update_shader_params()
	set_state(ShieldVisualState.ACTIVE_IDLE)

func _setup_mesh() -> void:
	for child in get_children():
		if child.is_in_group("shield_envelope_geo"):
			child.queue_free()
	
	mesh_instance = MeshInstance3D.new()
	mesh_instance.name = "ShieldMesh"
	mesh_instance.add_to_group("shield_envelope_geo")
	
	var sphere = SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 32
	sphere.rings = 20
	mesh_instance.mesh = sphere
	mesh_instance.scale = shield_scale
	
	shader_mat = ShaderMaterial.new()
	shader_mat.shader = shield_shader
	mesh_instance.material_override = shader_mat
	
	add_child(mesh_instance)

func _update_shader_params() -> void:
	if not shader_mat:
		return
	shader_mat.set_shader_parameter("base_field_color", base_field_color)
	shader_mat.set_shader_parameter("rim_color", rim_color)
	shader_mat.set_shader_parameter("impact_color", impact_color)
	shader_mat.set_shader_parameter("idle_opacity", idle_opacity)
	shader_mat.set_shader_parameter("idle_emission", idle_emission)
	shader_mat.set_shader_parameter("fresnel_power", fresnel_power)
	shader_mat.set_shader_parameter("fresnel_strength", fresnel_strength)

func _process(delta: float) -> void:
	if not shader_mat:
		return
	
	match current_state:
		ShieldVisualState.ACTIVE_IDLE:
			shader_mat.set_shader_parameter("field_alpha", 1.0)
			shader_mat.set_shader_parameter("impact_intensity", 0.0)
			shader_mat.set_shader_parameter("collapse_progress", 0.0)
			shader_mat.set_shader_parameter("recharge_progress", 1.0)
			
		ShieldVisualState.IMPACT:
			state_timer += delta
			var progress = clampf(state_timer / impact_duration, 0.0, 1.0)
			shader_mat.set_shader_parameter("impact_intensity", 1.0 - progress)
			if progress >= 1.0:
				set_state(ShieldVisualState.COLLAPSE)
				
		ShieldVisualState.COLLAPSE:
			state_timer += delta
			var progress = clampf(state_timer / collapse_duration, 0.0, 1.0)
			shader_mat.set_shader_parameter("collapse_progress", progress)
			shader_mat.set_shader_parameter("field_alpha", 1.0 - progress)
			if progress >= 1.0:
				set_state(ShieldVisualState.DOWN)
				
		ShieldVisualState.DOWN:
			shader_mat.set_shader_parameter("field_alpha", 0.0)
			shader_mat.set_shader_parameter("impact_intensity", 0.0)
			shader_mat.set_shader_parameter("collapse_progress", 1.0)
			shader_mat.set_shader_parameter("recharge_progress", 0.0)
			
		ShieldVisualState.RECHARGING:
			state_timer += delta
			var progress = clampf(state_timer / recharge_duration, 0.0, 1.0)
			shader_mat.set_shader_parameter("field_alpha", 1.0)
			shader_mat.set_shader_parameter("recharge_progress", progress)
			shader_mat.set_shader_parameter("collapse_progress", 0.0)
			shader_mat.set_shader_parameter("impact_intensity", 0.0)
			if progress >= 1.0:
				set_state(ShieldVisualState.ACTIVE_IDLE)

func set_state(new_state: ShieldVisualState) -> void:
	current_state = new_state
	state_timer = 0.0

func trigger_impact_sequence() -> void:
	set_state(ShieldVisualState.IMPACT)

func trigger_recharge_sequence() -> void:
	set_state(ShieldVisualState.RECHARGING)

func set_shield_active(is_active: bool) -> void:
	if is_active:
		set_state(ShieldVisualState.ACTIVE_IDLE)
	else:
		set_state(ShieldVisualState.DOWN)