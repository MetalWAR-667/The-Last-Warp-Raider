extends SceneTree

func _init() -> void:
	print("[TEST] Initializing Metal Shader Lab Verification...")
	var lab_scene = load("res://art_tests/stage3_metal_shader_lab.tscn")
	if not lab_scene:
		push_error("[TEST FAIL] Could not load art_tests/stage3_metal_shader_lab.tscn")
		quit(1)
		return
		
	var lab = lab_scene.instantiate()
	root.add_child(lab)
	
	# Wait 2 frames for @onready variables and _ready() execution
	await process_frame
	await process_frame
	
	print("[TEST] stage3_metal_shader_lab instantiated and ready.")
	
	var shader_rect = lab.get_node_or_null("ShaderRect")
	if not shader_rect or not shader_rect.material:
		push_error("[TEST FAIL] ShaderRect or material missing")
		quit(1)
		return
		
	var mat = shader_rect.material as ShaderMaterial
	print("[TEST] Shader attached: %s" % mat.shader.resource_path)
	print("[TEST] Initial parameters -> speed: %s, swirl: %s, ring_radius: %s" % [
		mat.get_shader_parameter("speed"),
		mat.get_shader_parameter("swirl"),
		mat.get_shader_parameter("ring_radius")
	])
	
	# Test wave transitions
	print("[TEST] Testing Wave Transition to W4...")
	lab._start_wave_transition(3)
	lab._process(1.9) # advance past transition duration
	print("[TEST] W4 state -> speed: %s, swirl: %s, planet_radius: %s" % [
		mat.get_shader_parameter("speed"),
		mat.get_shader_parameter("swirl"),
		mat.get_shader_parameter("planet_radius_uv")
	])
	
	# Test Reset to Handoff
	print("[TEST] Testing Reset to Stage 2 Handoff...")
	lab._apply_preset_w1(true)
	var handoff_scale = mat.get_shader_parameter("planet_radius_uv")
	if abs(handoff_scale - 0.355) > 0.001:
		push_error("[TEST FAIL] Reset to Stage 2 handoff failed: expected 0.355, got %s" % str(handoff_scale))
		quit(1)
		return
		
	# Test 3D context elements
	if lab.particles_root:
		print("[TEST] Particle instances created: %d" % lab.particle_mesh_instances.size())
	if lab.structures_root:
		print("[TEST] Structure instances created: %d" % lab.structure_meshes.size())
		
	print("[TEST PASS] All Metal Shader Lab verification checks passed successfully.")
	quit(0)
