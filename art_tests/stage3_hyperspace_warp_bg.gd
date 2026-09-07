@tool
extends Node3D
class_name Stage3HyperspaceWarpBG

# ==============================================================================
# STAGE 3 — RAYMARCHED CURVED WARP CORRIDOR (RETINA MELT)
# Continuously bending 3D warp corridor through space. Procedural raymarched
# segmented rings, torsion ribs, hyper-speed photon needles, calm combat core,
# strict HDR clipping safeguards.
# ==============================================================================

@export_range(0.0, 1.0) var master_intensity: float = 0.65:
	set(val):
		master_intensity = val
		_apply_intensity()

@export var is_paused: bool = false
@export var raymarch_steps: int = 36

# Sub-nodes
var warp_quad: MeshInstance3D
var warp_mat: ShaderMaterial

# 3D Physical Hyper-Speedline Particles (adds forward physical parallax)
var speedline_particles: GPUParticles3D

var current_time: float = 0.0

func _ready() -> void:
	_build_raymarched_corridor()
	_build_speedline_particles()
	_apply_intensity()

func _build_raymarched_corridor() -> void:
	warp_quad = MeshInstance3D.new()
	warp_quad.name = "RaymarchedWarpQuad"
	
	# Quad placed at Z = -60.0 covering the full frustum behind combat zone
	var quad = QuadMesh.new()
	quad.size = Vector2(240.0, 135.0)
	warp_quad.mesh = quad
	warp_quad.position = Vector3(0.0, 0.0, -60.0)
	
	warp_mat = ShaderMaterial.new()
	warp_mat.shader = preload("res://art_tests/stage3_raymarched_warp.gdshader")
	warp_mat.set_shader_parameter("max_steps", raymarch_steps)
	warp_quad.material_override = warp_mat
	add_child(warp_quad)

func _build_speedline_particles() -> void:
	speedline_particles = GPUParticles3D.new()
	speedline_particles.name = "SpeedlineParticles"
	speedline_particles.amount = 90
	speedline_particles.lifetime = 0.55
	speedline_particles.explosiveness = 0.0
	speedline_particles.randomness = 0.3
	
	var part_mat = ParticleProcessMaterial.new()
	part_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	part_mat.emission_ring_radius = 16.0
	part_mat.emission_ring_inner_radius = 5.5 # Preserves combat core clearance
	part_mat.emission_ring_height = 1.0
	part_mat.emission_ring_axis = Vector3(0, 0, 1)
	
	part_mat.direction = Vector3(0, 0, 1)
	part_mat.spread = 4.0
	part_mat.initial_velocity_min = 160.0
	part_mat.initial_velocity_max = 240.0
	part_mat.gravity = Vector3.ZERO
	part_mat.color = Color(0.8, 2.2, 3.5, 1.0)
	
	var ribbon = RibbonTrailMesh.new()
	ribbon.shape = RibbonTrailMesh.SHAPE_CROSS
	ribbon.size = 0.16
	ribbon.sections = 3
	ribbon.section_length = 3.2
	
	var pass_mat = StandardMaterial3D.new()
	pass_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pass_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pass_mat.albedo_color = Color(1.0, 2.0, 3.2, 1.0)
	
	speedline_particles.process_material = part_mat
	speedline_particles.draw_pass_1 = ribbon
	speedline_particles.material_override = pass_mat
	speedline_particles.position = Vector3(0, 0, -90.0)
	add_child(speedline_particles)

func _apply_intensity() -> void:
	var eff_speed = lerpf(20.0, 52.0, master_intensity)
	var eff_curve = lerpf(3.8, 8.5, master_intensity)
	var eff_torsion = lerpf(0.025, 0.065, master_intensity)
	
	if warp_mat:
		warp_mat.set_shader_parameter("intensity", lerpf(0.65, 1.25, master_intensity))
		warp_mat.set_shader_parameter("warp_speed", eff_speed)
		warp_mat.set_shader_parameter("curve_amplitude", eff_curve)
		warp_mat.set_shader_parameter("torsion_rate", eff_torsion)
		warp_mat.set_shader_parameter("time_scale", lerpf(0.8, 1.6, master_intensity))
		warp_mat.set_shader_parameter("max_steps", raymarch_steps)
	
	if speedline_particles and speedline_particles.process_material is ParticleProcessMaterial:
		var pm = speedline_particles.process_material as ParticleProcessMaterial
		pm.initial_velocity_min = lerpf(120.0, 260.0, master_intensity)
		pm.initial_velocity_max = lerpf(180.0, 340.0, master_intensity)

func set_raymarch_steps(steps: int) -> void:
	raymarch_steps = steps
	if warp_mat:
		warp_mat.set_shader_parameter("max_steps", steps)

func reset_state() -> void:
	current_time = 0.0
	_apply_intensity()
	if speedline_particles:
		speedline_particles.restart()

func _process(delta: float) -> void:
	if is_paused:
		return
	current_time += delta
