extends SceneTree

func _init() -> void:
	print("[TEST] Starting Comprehensive Stage Visual Authority & State Leak Test...")
	
	var arena_scene = load("res://src/greybox_arena.tscn")
	if not arena_scene:
		push_error("[TEST FAIL] Could not load greybox_arena.tscn")
		quit(1)
		return
		
	var arena = arena_scene.instantiate()
	arena.intro_enabled = false
	root.add_child(arena)
	
	await process_frame
	await process_frame
	
	var world_env = arena.get_node_or_null("WorldEnvironment")
	var s2_vis = arena.get_node_or_null("Stage2Visuals")
	var s3_vis = arena.get_node_or_null("Stage3Visuals")
	var starfield = arena.get_node_or_null("Starfield")
	
	if not world_env or not world_env.environment:
		push_error("[TEST FAIL] WorldEnvironment missing in greybox_arena")
		quit(1)
		return
	if not s2_vis:
		push_error("[TEST FAIL] Stage2Visuals missing in greybox_arena")
		quit(1)
		return
	if not s3_vis:
		push_error("[TEST FAIL] Stage3Visuals missing in greybox_arena")
		quit(1)
		return
	if not starfield:
		push_error("[TEST FAIL] Starfield missing in greybox_arena")
		quit(1)
		return

	var env = world_env.environment

	# =========================================================================
	# TEST 1: STAGE 1 ACTIVE
	# =========================================================================
	print("\n--- TEST 1: STAGE 1 (GIVE BACK MY BEER) VISUAL AUTHORITY ---")
	arena._start_stage(arena.StageID.STAGE_1_DEEP_SPACE)
	await process_frame
	
	if env.background_mode != Environment.BG_SKY:
		push_error("[TEST FAIL] Stage 1 background_mode should be BG_SKY (2), got %d" % env.background_mode)
		quit(1)
		return
	if not env.sky or not env.sky.sky_material:
		push_error("[TEST FAIL] Stage 1 Sky or sky_material is missing in WorldEnvironment")
		quit(1)
		return
		
	var s1_mat = env.sky.sky_material as ShaderMaterial
	if not s1_mat.shader or not s1_mat.shader.resource_path.ends_with("stage1_starfield.gdshader"):
		push_error("[TEST FAIL] Stage 1 active sky shader is not stage1_starfield.gdshader: %s" % (s1_mat.shader.resource_path if s1_mat.shader else "null"))
		quit(1)
		return
		
	# Verify approved Stage 1 Profile 1 / DEF parameters
	var density = s1_mat.get_shader_parameter("density")
	var streak = s1_mat.get_shader_parameter("streak_length")
	var depth = s1_mat.get_shader_parameter("depth_range")
	var brightness = s1_mat.get_shader_parameter("brightness")
	var chromatic = s1_mat.get_shader_parameter("chromatic_separation")
	var calm_softness = s1_mat.get_shader_parameter("center_calm_softness")
	var peripheral = s1_mat.get_shader_parameter("peripheral_intensity")
	var master_int = s1_mat.get_shader_parameter("master_intensity")
	
	print("[TEST] Stage 1 Shader Params -> Density: %s, Streak: %s, Depth: %s, Brightness: %s, Chromatic: %s, CalmSoftness: %s, Peripheral: %s, Master: %s" % [
		density, streak, depth, brightness, chromatic, calm_softness, peripheral, master_int
	])
	
	if absf(float(density) - 1.00) > 0.01 or absf(float(streak) - 1.30) > 0.01 or absf(float(depth) - 49.0) > 0.1:
		push_error("[TEST FAIL] Stage 1 shader parameters mismatch Profile 1 authority")
		quit(1)
		return
	if absf(float(brightness) - 2.65) > 0.01 or absf(float(chromatic) - 1.55) > 0.01:
		push_error("[TEST FAIL] Stage 1 optics parameters mismatch Profile 1 authority")
		quit(1)
		return
		
	# Verify Stage 1 physical stars
	if not starfield.multimesh_instance or not starfield.multimesh_instance.visible:
		push_error("[TEST FAIL] Stage 1 physical 3D star MultiMesh should be visible")
		quit(1)
		return
	if starfield.multimesh.instance_count != 120:
		push_error("[TEST FAIL] Stage 1 physical star count expected 120, got %d" % starfield.multimesh.instance_count)
		quit(1)
		return
		
	if s2_vis.is_stage_active or s3_vis.is_stage_active:
		push_error("[TEST FAIL] Stage 2 or Stage 3 visuals active while in Stage 1")
		quit(1)
		return
	print("[TEST PASS] Stage 1 visual authority verified.")

	# =========================================================================
	# TEST 2: STAGE 2 TRANSITION & AUTHORITY
	# =========================================================================
	print("\n--- TEST 2: STAGE 2 (PLANETARY APPROACH) VISUAL AUTHORITY ---")
	arena._start_stage(arena.StageID.STAGE_2_PLANETARY_APPROACH)
	await process_frame
	
	if env.background_mode != Environment.BG_SKY:
		push_error("[TEST FAIL] Stage 2 background_mode should be BG_SKY (2), got %d" % env.background_mode)
		quit(1)
		return
	if not env.sky or not env.sky.sky_material:
		push_error("[TEST FAIL] Stage 2 Sky or sky_material is missing in WorldEnvironment")
		quit(1)
		return
		
	var s2_mat = env.sky.sky_material as ShaderMaterial
	if not s2_mat.shader or not s2_mat.shader.resource_path.ends_with("stage2_sky.gdshader"):
		push_error("[TEST FAIL] Stage 2 active sky shader is not stage2_sky.gdshader: %s" % (s2_mat.shader.resource_path if s2_mat.shader else "null"))
		quit(1)
		return
		
	if not s2_vis.is_stage_active:
		push_error("[TEST FAIL] Stage2Visuals should be active in Stage 2")
		quit(1)
		return
	if starfield.is_stage_1_active:
		push_error("[TEST FAIL] Starfield Stage 1 sky should be inactive in Stage 2")
		quit(1)
		return
	if not starfield.multimesh_instance.visible:
		push_error("[TEST FAIL] Stage 2 physical star parallax MultiMesh should be visible")
		quit(1)
		return
	if s3_vis.is_stage_active:
		push_error("[TEST FAIL] Stage 3 CanvasLayer should be inactive in Stage 2")
		quit(1)
		return
	print("[TEST PASS] Stage 2 visual authority verified.")

	# =========================================================================
	# TEST 3: STAGE 3 TRANSITION & AUTHORITY
	# =========================================================================
	print("\n--- TEST 3: STAGE 3 (HYPERSPACE) VISUAL AUTHORITY ---")
	arena._start_stage(arena.StageID.STAGE_3_HYPERSPACE)
	await process_frame
	
	if env.background_mode != Environment.BG_CANVAS:
		push_error("[TEST FAIL] Stage 3 background_mode should be BG_CANVAS (3), got %d" % env.background_mode)
		quit(1)
		return
	if not env.glow_enabled:
		push_error("[TEST FAIL] Forward+ glow should be enabled in Stage 3")
		quit(1)
		return
	if not s3_vis.is_stage_active or not s3_vis.visible:
		push_error("[TEST FAIL] Stage3Visuals CanvasLayer should be active and visible in Stage 3")
		quit(1)
		return
	if s3_vis.structure_meshes.size() != 0:
		push_error("[TEST FAIL] Stage 3 should have 0 structures in production, got %d" % s3_vis.structure_meshes.size())
		quit(1)
		return
	if not starfield.multimesh_instance.visible:
		push_error("[TEST FAIL] Legacy physical stars should be temporarily visible during PRE-W1")
		quit(1)
		return
	if s2_vis.is_stage_active:
		push_error("[TEST FAIL] Stage 2 should be inactive in Stage 3")
		quit(1)
		return

	# Simulate completion of PRE-W1 handoff
	s3_vis._process(1.9)
	if starfield.multimesh_instance.visible:
		push_error("[TEST FAIL] Legacy physical stars should be completely hidden after PRE-W1 handoff")
		quit(1)
		return
	print("[TEST PASS] Stage 3 visual authority and PRE-W1 handoff verified.")

	# =========================================================================
	# TEST 4: RESTART BACK TO STAGE 1 (STATE LEAK REGRESSION TEST)
	# =========================================================================
	print("\n--- TEST 4: RESTART / RETURN TO STAGE 1 (STATE RESTORATION) ---")
	arena._start_stage(arena.StageID.STAGE_1_DEEP_SPACE)
	await process_frame
	
	if env.background_mode != Environment.BG_SKY:
		push_error("[TEST FAIL] On restart to Stage 1, background_mode failed to restore BG_SKY (2), got %d" % env.background_mode)
		quit(1)
		return
	if not env.sky or not env.sky.sky_material:
		push_error("[TEST FAIL] On restart to Stage 1, Sky resource missing")
		quit(1)
		return
		
	var s1_restored_mat = env.sky.sky_material as ShaderMaterial
	if not s1_restored_mat.shader or not s1_restored_mat.shader.resource_path.ends_with("stage1_starfield.gdshader"):
		push_error("[TEST FAIL] On restart to Stage 1, sky shader did not restore stage1_starfield.gdshader: %s" % (s1_restored_mat.shader.resource_path if s1_restored_mat.shader else "null"))
		quit(1)
		return
		
	if not starfield.is_stage_1_active:
		push_error("[TEST FAIL] On restart to Stage 1, starfield is_stage_1_active is false")
		quit(1)
		return
	if not starfield.multimesh_instance.visible:
		push_error("[TEST FAIL] On restart to Stage 1, physical stars failed to become visible")
		quit(1)
		return
	if s3_vis.is_stage_active or s3_vis.visible:
		push_error("[TEST FAIL] On restart to Stage 1, Stage 3 CanvasLayer remained active/visible")
		quit(1)
		return
	if s2_vis.is_stage_active:
		push_error("[TEST FAIL] On restart to Stage 1, Stage 2 remained active")
		quit(1)
		return
	print("[TEST PASS] Clean restoration of Stage 1 on restart verified.")

	# =========================================================================
	# TEST 5: FULL RAPID CYCLE TEST (IDEMPOTENCY & LEAK PREVENTION)
	# =========================================================================
	print("\n--- TEST 5: FULL RAPID CYCLE (STAGE 1 -> 2 -> 3 -> 1 -> 2 -> 3) ---")
	for cycle in range(2):
		arena._start_stage(arena.StageID.STAGE_2_PLANETARY_APPROACH)
		if env.background_mode != Environment.BG_SKY or not s2_vis.is_stage_active:
			push_error("[TEST FAIL] Cycle %d: Stage 2 failed" % cycle)
			quit(1)
			return
			
		arena._start_stage(arena.StageID.STAGE_3_HYPERSPACE)
		if env.background_mode != Environment.BG_CANVAS or not s3_vis.is_stage_active:
			push_error("[TEST FAIL] Cycle %d: Stage 3 failed" % cycle)
			quit(1)
			return
			
		arena._start_stage(arena.StageID.STAGE_1_DEEP_SPACE)
		if env.background_mode != Environment.BG_SKY or not starfield.is_stage_1_active:
			push_error("[TEST FAIL] Cycle %d: Stage 1 failed" % cycle)
			quit(1)
			return
	print("[TEST PASS] Full cycle idempotency verified.")

	print("\n========================================================")
	print("ALL STAGE VISUAL AUTHORITY & LEAK TESTS PASSED CLEANLY.")
	print("========================================================")
	quit(0)
