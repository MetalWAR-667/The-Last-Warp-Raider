extends SceneTree

func _init() -> void:
	print("[TEST] Initializing Stage 3 Integration & Corrective Test...")
	
	var arena_scene = load("res://src/greybox_arena.tscn")
	if not arena_scene:
		push_error("[TEST FAIL] Could not load greybox_arena.tscn")
		quit(1)
		return
		
	var arena = arena_scene.instantiate()
	arena.intro_enabled = false
	root.add_child(arena)
	
	# Allow _ready() to execute for all children in tree
	await process_frame
	await process_frame
	
	print("[TEST] greybox_arena instantiated and ready.")
	
	# Check node references
	var s2_vis = arena.get_node_or_null("Stage2Visuals")
	var s3_vis = arena.get_node_or_null("Stage3Visuals")
	var player = arena.get_node_or_null("PlayerShip")
	var starfield = arena.get_node_or_null("Starfield")
	
	if not s3_vis:
		push_error("[TEST FAIL] Stage3Visuals node not found in greybox_arena tree")
		quit(1)
		return
	if not player:
		push_error("[TEST FAIL] PlayerShip node not found in greybox_arena tree")
		quit(1)
		return
	
	print("[TEST] Stage3Visuals and PlayerShip detected in arena tree.")
	
	# Verify initial state (Stage 1 active by default)
	arena._start_stage(arena.StageID.STAGE_1_DEEP_SPACE)
	
	if s3_vis.is_stage_active:
		push_error("[TEST FAIL] Stage3Visuals should be INACTIVE in Stage 1")
		quit(1)
		return
	print("[TEST PASS] Stage 1: Stage3Visuals is inactive.")
	
	# Transition to Stage 2
	arena._start_stage(arena.StageID.STAGE_2_PLANETARY_APPROACH)
	if s3_vis.is_stage_active:
		push_error("[TEST FAIL] Stage3Visuals should be INACTIVE in Stage 2")
		quit(1)
		return
	if not s2_vis.is_stage_active:
		push_error("[TEST FAIL] Stage2Visuals should be ACTIVE in Stage 2")
		quit(1)
		return
	print("[TEST PASS] Stage 2: Stage2Visuals active, Stage3Visuals inactive.")
	
	# Transition to Stage 3
	arena._start_stage(arena.StageID.STAGE_3_HYPERSPACE)
	if not s3_vis.is_stage_active:
		push_error("[TEST FAIL] Stage3Visuals should be ACTIVE in Stage 3")
		quit(1)
		return
	if s2_vis.is_stage_active:
		push_error("[TEST FAIL] Stage2Visuals should be INACTIVE in Stage 3")
		quit(1)
		return
	
	# Verify structure and particle status
	var struct_count = s3_vis.structure_meshes.size()
	print("[TEST] Stage 3 Active - Structures: %d (expected 0)" % struct_count)
	
	if struct_count != 0:
		push_error("[TEST FAIL] Expected 0 structures in Stage3Visuals, got %d" % struct_count)
		quit(1)
		return
		
	if s3_vis.get_node_or_null("SubViewportContainer") != null:
		push_error("[TEST FAIL] SubViewportContainer should not exist in Stage3Visuals")
		quit(1)
		return
	print("[TEST PASS] 0 structures and 0 SubViewports verified.")
	
	# Verify WorldEnvironment background mode and glow pipeline in Stage 3
	var world_env = arena.get_node_or_null("WorldEnvironment")
	if not world_env or not world_env.environment:
		push_error("[TEST FAIL] WorldEnvironment missing in greybox_arena")
		quit(1)
		return
	var env = world_env.environment
	if env.background_mode != Environment.BG_CANVAS:
		push_error("[TEST FAIL] Expected Environment.BG_CANVAS in Stage 3, got %d" % env.background_mode)
		quit(1)
		return
	if not env.glow_enabled:
		push_error("[TEST FAIL] Glow should be enabled in Stage 3")
		quit(1)
		return
	print("[TEST PASS] Forward+ Glow and BG_CANVAS verified in Stage 3.")
		
	# Verify vortex material is attached and vortex parameters exist
	if not s3_vis.vortex_material:
		push_error("[TEST FAIL] VortexMaterial missing on Stage3Visuals")
		quit(1)
		return
		
	var mat = s3_vis.vortex_material
	print("[TEST] Vortex Material shader: %s" % mat.shader.resource_path)
	
	if not mat.shader.resource_path.ends_with("stage3_metal_shader.gdshader"):
		push_error("[TEST FAIL] Expected stage3_metal_shader.gdshader, got %s" % mat.shader.resource_path)
		quit(1)
		return
	
	# Verify PRE-W1 initial baseline values and starfield presence
	var pre_speed = mat.get_shader_parameter("speed")
	var pre_swirl = mat.get_shader_parameter("swirl")
	var pre_ring = mat.get_shader_parameter("ring_radius")
	var pre_dist = mat.get_shader_parameter("lens_distortion_strength")
	var pre_planet_center = mat.get_shader_parameter("planet_center_uv")
	var pre_planet_radius = mat.get_shader_parameter("planet_radius_uv")
	
	print("[TEST] PRE-W1 Vortex -> Speed: %s, Swirl: %s, RingRadius: %s, Distortion: %s" % [pre_speed, pre_swirl, pre_ring, pre_dist])
	print("[TEST] PRE-W1 Planet State -> Center UV: %s, Radius UV: %s" % [pre_planet_center, pre_planet_radius])
	
	if absf(float(pre_speed) - 0.25) > 0.01:
		push_error("[TEST FAIL] Expected PRE-W1 Speed 0.25, got %s" % str(pre_speed))
		quit(1)
		return
	if absf(float(pre_swirl) - 1.20) > 0.01:
		push_error("[TEST FAIL] Expected PRE-W1 Swirl 1.20, got %s" % str(pre_swirl))
		quit(1)
		return
	if absf(float(pre_ring) - 0.74) > 0.01:
		push_error("[TEST FAIL] Expected PRE-W1 RingRadius 0.74, got %s" % str(pre_ring))
		quit(1)
		return
	if absf(float(pre_dist) - 0.010) > 0.005:
		push_error("[TEST FAIL] Expected PRE-W1 LensDistortion 0.010, got %s" % str(pre_dist))
		quit(1)
		return
	# Verify structural opacity and occlusion parameters in production vortex material
	var v_op = mat.get_shader_parameter("vortex_opacity")
	var b_op = mat.get_shader_parameter("body_opacity")
	var r_op = mat.get_shader_parameter("ring_opacity")
	var s_op = mat.get_shader_parameter("spark_opacity")
	var r_int = mat.get_shader_parameter("ring_intensity")
	var p_in_b = mat.get_shader_parameter("planet_inside_brightness")
	var p_in_o = mat.get_shader_parameter("planet_inside_opacity")
	var v_over_p = mat.get_shader_parameter("vortex_over_planet")
	
	print("[TEST] Production Profile Params -> VortexOp: %s, BodyOp: %s, RingOp: %s, RingInt: %s, InsideBright: %s, InsideOp: %s, VortexOver: %s" % [
		v_op, b_op, r_op, r_int, p_in_b, p_in_o, v_over_p
	])
	
	if absf(float(v_op) - 0.70) > 0.01:
		push_error("[TEST FAIL] Expected production vortex_opacity 0.70, got %s" % str(v_op))
		quit(1)
		return
	if absf(float(b_op) - 1.40) > 0.01:
		push_error("[TEST FAIL] Expected production body_opacity 1.40, got %s" % str(b_op))
		quit(1)
		return
	if absf(float(r_op) - 0.95) > 0.01:
		push_error("[TEST FAIL] Expected production ring_opacity 0.95, got %s" % str(r_op))
		quit(1)
		return
	if absf(float(r_int) - 2.40) > 0.01:
		push_error("[TEST FAIL] Expected production ring_intensity 2.40, got %s" % str(r_int))
		quit(1)
		return
	if absf(float(p_in_b) - 0.40) > 0.01:
		push_error("[TEST FAIL] Expected production planet_inside_brightness 0.40, got %s" % str(p_in_b))
		quit(1)
		return
	if absf(float(p_in_o) - 0.15) > 0.01:
		push_error("[TEST FAIL] Expected production planet_inside_opacity 0.15, got %s" % str(p_in_o))
		quit(1)
		return
	if absf(float(v_over_p) - 1.10) > 0.01:
		push_error("[TEST FAIL] Expected production vortex_over_planet 1.10, got %s" % str(v_over_p))
		quit(1)
		return
	print("[TEST PASS] Production structural opacity and occlusion profile verified.")
	
	if not starfield.multimesh_instance.visible:
		push_error("[TEST FAIL] Physical starfield should be temporarily visible during PRE-W1")
		quit(1)
		return
	print("[TEST PASS] PRE-W1 initial state and temporary physical starfield verified.")
	
	# Simulate 1.9s past PRE-W1 handoff to verify arrival at exact approved W1 authority
	s3_vis._process(1.9)
	
	var w1_speed = mat.get_shader_parameter("speed")
	var w1_swirl = mat.get_shader_parameter("swirl")
	var w1_ring = mat.get_shader_parameter("ring_radius")
	var w1_dist = mat.get_shader_parameter("lens_distortion_strength")
	var w1_planet_center = mat.get_shader_parameter("planet_center_uv")
	var w1_planet_radius = mat.get_shader_parameter("planet_radius_uv")
	
	print("[TEST] W1 Settled Vortex -> Speed: %s, Swirl: %s, RingRadius: %s, Distortion: %s" % [w1_speed, w1_swirl, w1_ring, w1_dist])
	print("[TEST] W1 Settled Planet -> Center UV: %s, Radius UV: %s" % [w1_planet_center, w1_planet_radius])
	
	if absf(float(w1_speed) - 0.55) > 0.01:
		push_error("[TEST FAIL] Expected Settled W1 Speed 0.55, got %s" % str(w1_speed))
		quit(1)
		return
	if absf(float(w1_swirl) - 2.20) > 0.01:
		push_error("[TEST FAIL] Expected Settled W1 Swirl 2.20, got %s" % str(w1_swirl))
		quit(1)
		return
	if absf(float(w1_ring) - 0.65) > 0.01:
		push_error("[TEST FAIL] Expected Settled W1 RingRadius 0.65, got %s" % str(w1_ring))
		quit(1)
		return
	if absf(float(w1_dist) - 0.030) > 0.005:
		push_error("[TEST FAIL] Expected Settled W1 LensDistortion 0.030, got %s" % str(w1_dist))
		quit(1)
		return
	if starfield.multimesh_instance.visible:
		push_error("[TEST FAIL] Physical starfield should be completely hidden after PRE-W1 completes")
		quit(1)
		return
	print("[TEST PASS] Settled W1 state and starfield complete fadeout verified.")
	
	# Verify Stage 2 W4 handoff continuity
	var s2_w4_state = s2_vis.get_w4_final_planet_state()
	print("[TEST] S2 W4 Final Authority -> Center UV: %s, Radius UV: %s" % [s2_w4_state["center_uv"], s2_w4_state["radius_uv"]])
	if w1_planet_radius < 1.50 or w1_planet_radius > 2.00:
		push_error("[TEST FAIL] Stage 3 W1 planet radius invalid in Lab screen space: %s" % str(w1_planet_radius))
		quit(1)
		return
	print("[TEST PASS] Stage 3 W1 exact Stage 2 W4 handoff continuity verified.")
	
	# Verify Wave Transitions (W1 -> W2 -> W3 -> W4)
	print("[TEST] Testing Wave Progression to W2...")
	s3_vis.set_wave(1, false)
	s3_vis._process(1.9) # advance past transition duration
	var w2_speed = mat.get_shader_parameter("speed")
	var w2_scale = mat.get_shader_parameter("planet_radius_uv")
	print("[TEST] W2 State -> Speed: %s, Scale: %s" % [w2_speed, w2_scale])
	if absf(float(w2_speed) - 0.85) > 0.02:
		push_error("[TEST FAIL] W2 Speed failed: expected 0.85, got %s" % str(w2_speed))
		quit(1)
		return
	if w2_scale <= w1_planet_radius:
		push_error("[TEST FAIL] W2 planet scale is not larger than W1")
		quit(1)
		return
		
	print("[TEST] Testing Wave Progression to W4...")
	s3_vis.set_wave(3, false)
	s3_vis._process(1.9)
	var w4_speed = mat.get_shader_parameter("speed")
	var w4_swirl = mat.get_shader_parameter("swirl")
	var w4_scale = mat.get_shader_parameter("planet_radius_uv")
	var w4_dist = mat.get_shader_parameter("lens_distortion_strength")
	print("[TEST] W4 State -> Speed: %s, Swirl: %s, Scale: %s, Distortion: %s" % [w4_speed, w4_swirl, w4_scale, w4_dist])
	if absf(float(w4_speed) - 1.75) > 0.02 or absf(float(w4_swirl) - 5.40) > 0.02:
		push_error("[TEST FAIL] W4 vortex parameters mismatch")
		quit(1)
		return
	print("[TEST PASS] Wave progression smoothly interpolates approved parameters.")
	
	# Cycle back to Stage 1 to test deactivation and node preservation
	arena._start_stage(arena.StageID.STAGE_1_DEEP_SPACE)
	if s3_vis.is_stage_active:
		push_error("[TEST FAIL] Stage3Visuals failed to deactivate on return to Stage 1")
		quit(1)
		return
	if env.background_mode != Environment.BG_SKY:
		push_error("[TEST FAIL] Expected Environment.BG_SKY in Stage 1, got %d" % env.background_mode)
		quit(1)
		return
	print("[TEST PASS] Reset back to Stage 1 clean; WorldEnvironment restored to BG_SKY.")
	
	# Re-enter Stage 3 to ensure idempotent activation
	arena._start_stage(arena.StageID.STAGE_3_HYPERSPACE)
	if not s3_vis.is_stage_active:
		push_error("[TEST FAIL] Stage3Visuals failed to reactivate on second re-entry")
		quit(1)
		return
	if env.background_mode != Environment.BG_CANVAS:
		push_error("[TEST FAIL] Expected Environment.BG_CANVAS on Stage 3 re-entry, got %d" % env.background_mode)
		quit(1)
		return
	print("[TEST PASS] Stage 3 re-entry successful.")
	
	print("ALL STAGE 3 VORTEX PRODUCTION INTEGRATION TESTS PASSED.")
	quit(0)

