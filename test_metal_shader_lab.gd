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
	var w4_scale = mat.get_shader_parameter("planet_radius_uv")
	print("[TEST] W4 state -> speed: %s, swirl: %s, planet_radius: %s" % [
		mat.get_shader_parameter("speed"),
		mat.get_shader_parameter("swirl"),
		w4_scale
	])
	if absf(float(w4_scale) - 3.20) > 0.05:
		push_error("[TEST FAIL] Expected W4 scale 3.20, got %s" % str(w4_scale))
		quit(1)
		return
	
	# Test Reset to Handoff
	print("[TEST] Testing Reset to Stage 2 Handoff...")
	lab._apply_preset_w1(true)
	var handoff_scale = mat.get_shader_parameter("planet_radius_uv")
	if absf(float(handoff_scale) - 1.778) > 0.01:
		push_error("[TEST FAIL] Reset to Stage 2 handoff failed: expected 1.778, got %s" % str(handoff_scale))
		quit(1)
		return
		
	# Test Planet Occlusion & Aperture Parameters
	print("[TEST] Testing Planet Occlusion Parameters...")
	var p_inside_bright = mat.get_shader_parameter("planet_inside_brightness")
	var p_inside_op = mat.get_shader_parameter("planet_inside_opacity")
	var p_vortex_over = mat.get_shader_parameter("vortex_over_planet")
	print("[TEST] Planet inside bright: %s, inside opacity: %s, vortex over planet: %s" % [p_inside_bright, p_inside_op, p_vortex_over])
	if p_inside_bright == null or p_inside_op == null or p_vortex_over == null:
		push_error("[TEST FAIL] Planet occlusion shader parameters missing")
		quit(1)
		return
		
	# Verify SubViewport removal
	if lab.get_node_or_null("SubViewportContainer") != null:
		push_error("[TEST FAIL] SubViewportContainer should not exist in Stage 3 Lab")
		quit(1)
		return
		
	print("[TEST PASS] All Metal Shader Lab verification checks passed successfully.")
	quit(0)
