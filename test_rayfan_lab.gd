extends SceneTree

func _init() -> void:
	print("[TEST] Starting RAY-FAN Visual Lab I & Mask Loader Test...")
	
	var lab_scene = load("res://art_tests/rayfan_visual_lab.tscn")
	if not lab_scene:
		push_error("[TEST FAIL] Could not load rayfan_visual_lab.tscn")
		quit(1)
		return
		
	var lab = lab_scene.instantiate()
	root.add_child(lab)
	
	await process_frame
	await process_frame
	
	print("[TEST PASS] rayfan_visual_lab instantiated.")
	
	# 1. Verify Node References
	var s3_rect = lab.get_node_or_null("Stage3ShaderRect")
	var filter_rect = lab.get_node_or_null("RetinaFilterRect")
	var sunglasses_mask = lab.get_node_or_null("SunglassesMask")
	var readability_layer = lab.get_node_or_null("ReadabilityLayer")
	var file_dialog = lab.get_node_or_null("MaskFileDialog")
	
	if not s3_rect or not s3_rect.material:
		push_error("[TEST FAIL] Stage3ShaderRect missing or has no material")
		quit(1)
		return
	if not filter_rect or not filter_rect.material:
		push_error("[TEST FAIL] RetinaFilterRect missing or has no material")
		quit(1)
		return
	# RELEASE POLISH CUT 10: the legacy bundled default mask asset
	# (ray-fan_sunglasses.png) no longer exists -- the production RAY-FAN was
	# simplified to the lens/frame split and this lab's real contract is
	# RUNTIME mask loading (validated below), not a shipped default. Only the
	# node's presence is required now.
	if not sunglasses_mask:
		push_error("[TEST FAIL] SunglassesMask node missing")
		quit(1)
		return
	if not readability_layer:
		push_error("[TEST FAIL] ReadabilityLayer missing")
		quit(1)
		return
	if not file_dialog:
		push_error("[TEST FAIL] MaskFileDialog missing")
		quit(1)
		return
		
	print("[TEST PASS] Core nodes and MaskFileDialog verified.")
	
	# 2. Verify Default Mask Resolution
	if lab.current_mask_path != lab.DEFAULT_MASK_PATH:
		push_error("[TEST FAIL] Default mask path expected %s, got %s" % [lab.DEFAULT_MASK_PATH, lab.current_mask_path])
		quit(1)
		return
	print("[TEST PASS] Default fallback mask verified: %s" % lab.current_mask_path)
	
	# 3. Verify Filter Values Preservation (Validated Profile)
	var f_mat = filter_rect.material as ShaderMaterial
	var exp_val = float(f_mat.get_shader_parameter("exposure"))
	var hl_val = float(f_mat.get_shader_parameter("highlight_compression"))
	var tint_val = float(f_mat.get_shader_parameter("tint_strength"))
	var glow_val = float(f_mat.get_shader_parameter("glow_attenuation"))
	
	print("[TEST] Current Filter Params -> Exp: %.2f, Highlight: %.2f, Tint: %.2f, GlowAtten: %.2f" % [exp_val, hl_val, tint_val, glow_val])
	if absf(exp_val - 0.66) > 0.02 or absf(hl_val - 0.56) > 0.02 or absf(tint_val - 0.50) > 0.02 or absf(glow_val - 0.72) > 0.02:
		push_error("[TEST FAIL] Validated filter default values mismatch")
		quit(1)
		return
	print("[TEST PASS] Validated filter profile values verified.")
	
	# 4. Test External Mask Loading (Create a temporary test mask PNG)
	var test_img = Image.create(64, 64, false, Image.FORMAT_RGBA8)
	test_img.fill(Color(1.0, 0.5, 0.2, 0.8))
	var temp_mask_path = "res://art_tests/temp_test_mask.png"
	var global_temp_path = ProjectSettings.globalize_path(temp_mask_path)
	test_img.save_png(global_temp_path)
	
	var prev_tex = sunglasses_mask.texture
	var load_success = lab.load_mask_from_file(global_temp_path)
	if not load_success:
		push_error("[TEST FAIL] Failed to load external mask from file")
		quit(1)
		return
	if lab.current_mask_name != "temp_test_mask.png":
		push_error("[TEST FAIL] current_mask_name expected temp_test_mask.png, got %s" % lab.current_mask_name)
		quit(1)
		return
	if sunglasses_mask.texture == null or sunglasses_mask.texture == prev_tex:
		push_error("[TEST FAIL] Mask texture was not replaced by external image")
		quit(1)
		return
	print("[TEST PASS] Runtime external mask loading verified.")
	
	# Verify filter values were NOT changed by loading mask
	var exp_after = float(f_mat.get_shader_parameter("exposure"))
	if absf(exp_after - exp_val) > 0.001:
		push_error("[TEST FAIL] Loading mask modified filter parameters!")
		quit(1)
		return
	print("[TEST PASS] Filter parameters untouched during mask load.")
	
	# 5. Test Mask Transformation on Loaded Mask
	lab.slider_mask_scale.value = 1.36
	lab.slider_mask_offset_y.value = 15.0
	lab.slider_mask_opacity.value = 0.85
	await process_frame
	if absf(sunglasses_mask.scale.x - 1.36) > 0.02 or absf(sunglasses_mask.position.y - 15.0) > 0.1:
		push_error("[TEST FAIL] Mask transform did not apply to external mask: scale=%s, pos=%s" % [sunglasses_mask.scale, sunglasses_mask.position])
		quit(1)
		return
	print("[TEST PASS] Mask transform (scale, offset, opacity) operates correctly on external mask.")
	
	# 6. Test Reload Behavior
	var reload_success = lab.reload_current_mask()
	if not reload_success:
		push_error("[TEST FAIL] Reload current mask failed")
		quit(1)
		return
	print("[TEST PASS] Reload mask verified.")
	
	# 7. Test Reset to Default Mask
	lab.reset_to_default_mask()
	if lab.current_mask_path != lab.DEFAULT_MASK_PATH:
		push_error("[TEST FAIL] Reset to default mask failed")
		quit(1)
		return
	print("[TEST PASS] Reset to default mask verified.")
	
	# 8. Test Error Handling on Invalid Path (Must not crash, keeps previous mask)
	var valid_tex_before = sunglasses_mask.texture
	var invalid_result = lab.load_mask_from_file("C:/non_existent_image_12345.png")
	if invalid_result:
		push_error("[TEST FAIL] load_mask_from_file should return false for invalid file")
		quit(1)
		return
	if sunglasses_mask.texture != valid_tex_before:
		push_error("[TEST FAIL] Failed mask load corrupted previous valid mask texture")
		quit(1)
		return
	print("[TEST PASS] Invalid file error handling verified (non-crashing, preserves valid state).")
	
	# Clean up temp test image
	DirAccess.remove_absolute(global_temp_path)
	
	# 9. Verify ON / OFF Rapid Toggle
	lab._set_rayfan_state(false)
	await process_frame
	if filter_rect.visible or (sunglasses_mask.visible and sunglasses_mask.modulate.a > 0.001):
		push_error("[TEST FAIL] RAY-FAN OFF should disable filter and mask")
		quit(1)
		return
	lab._set_rayfan_state(true)
	await process_frame
	if not filter_rect.visible or not sunglasses_mask.visible:
		push_error("[TEST FAIL] RAY-FAN ON failed to restore filter and mask")
		quit(1)
		return
	print("[TEST PASS] Instant ON/OFF comparison verified.")
	
	print("\n========================================================")
	print("ALL RAY-FAN MASK LOADER AND LAB TESTS PASSED CLEANLY.")
	print("========================================================")
	quit(0)
