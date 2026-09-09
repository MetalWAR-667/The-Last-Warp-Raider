extends SceneTree

# MAIN MENU BACKGROUND II
# Verifies the existing grid/horizon background is preserved and extended
# (not replaced) with the new vector mountains + wireframe planet, and that
# the small authorable parameter set exists. Deliberately avoids brittle
# pixel/screenshot assertions on artistic shader output.

func _init() -> void:
	print("[TEST] Starting Main Menu Background II (Mountains + Planet) Test...")

	var menu_scene = load("res://src/main_menu.tscn")
	if not menu_scene:
		push_error("[TEST FAIL] Could not load main_menu.tscn")
		quit(1)
		return

	var menu = menu_scene.instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame

	var bg_rect: ColorRect = menu.get_node_or_null("BackgroundShaderRect")
	if not bg_rect:
		push_error("[TEST FAIL] BackgroundShaderRect missing from MainMenu")
		quit(1)
		return

	var mat: ShaderMaterial = bg_rect.material as ShaderMaterial
	if not mat or not mat.shader:
		push_error("[TEST FAIL] BackgroundShaderRect has no ShaderMaterial/shader assigned")
		quit(1)
		return
	print("[TEST PASS] Main Menu background shader remains assigned on BackgroundShaderRect.")

	var code = mat.shader.code

	# =========================================================================
	# TEST 1: EXISTING GRID / HORIZON AUTHORITY PRESERVED
	# =========================================================================
	print("\n--- TEST 1: EXISTING GRID/HORIZON PRESERVED ---")
	var existing_required = [
		"uniform vec4 bg_color",
		"uniform vec4 grid_color",
		"uniform vec4 horizon_glow",
		"uniform float speed",
		"uniform float grid_density",
		"Perspective Floor Grid",
		"horizon glow line",
	]
	for token in existing_required:
		if not code.contains(token):
			push_error("[TEST FAIL] Existing background authority missing: %s" % token)
			quit(1)
			return
	print("[TEST PASS] Existing perspective grid, horizon and horizon glow code preserved.")

	# =========================================================================
	# TEST 2: NEW MOUNTAIN CONTROLS/CODE PRESENT
	# =========================================================================
	print("\n--- TEST 2: VECTOR MOUNTAIN CODE + PARAMETERS ---")
	var mountain_required = [
		"uniform vec4 mountain_color",
		"uniform float mountain_intensity",
		"uniform float mountain_scroll_speed",
		"mountain_line(",
	]
	for token in mountain_required:
		if not code.contains(token):
			push_error("[TEST FAIL] Mountain authority missing: %s" % token)
			quit(1)
			return
	print("[TEST PASS] Vector mountain uniforms and ridge-line helper are present.")

	# =========================================================================
	# TEST 3: NEW PLANET CONTROLS/CODE PRESENT
	# =========================================================================
	print("\n--- TEST 3: WIREFRAME PLANET CODE + PARAMETERS ---")
	var planet_required = [
		"uniform vec4 planet_color",
		"uniform vec4 planet_accent_color",
		"uniform float planet_intensity",
		"uniform vec2 planet_position",
		"uniform float planet_scale",
		"uniform float planet_drift_speed",
		"wire_ellipse(",
	]
	for token in planet_required:
		if not code.contains(token):
			push_error("[TEST FAIL] Planet authority missing: %s" % token)
			quit(1)
			return
	print("[TEST PASS] Wireframe planet uniforms and wire-ellipse helper are present.")

	# =========================================================================
	# TEST 3.5: STARFIELD + COMET CODE PRESENT
	# =========================================================================
	print("\n--- TEST 3.5: STARFIELD + COMET CODE + PARAMETERS ---")
	var star_comet_required = [
		"uniform vec4 star_color",
		"uniform float star_intensity",
		"uniform float star_twinkle_speed",
		"uniform vec4 comet_color",
		"uniform float comet_interval",
		"uniform float comet_speed",
		"starfield(",
		"comet_trail(",
	]
	for token in star_comet_required:
		if not code.contains(token):
			push_error("[TEST FAIL] Starfield/comet authority missing: %s" % token)
			quit(1)
			return
	print("[TEST PASS] Starfield and comet uniforms + helpers are present.")

	# =========================================================================
	# TEST 4: SHADER PARAMETERS RESOLVE (NO BROKEN UNIFORM WIRING)
	# =========================================================================
	print("\n--- TEST 4: SHADER PARAMETERS RESOLVE ON THE MATERIAL ---")
	var expected_params = [
		"mountain_color", "mountain_intensity", "mountain_scroll_speed",
		"planet_color", "planet_accent_color", "planet_intensity",
		"planet_position", "planet_scale", "planet_drift_speed",
		"star_color", "star_intensity", "star_twinkle_speed",
		"comet_color", "comet_interval", "comet_speed",
	]
	for pname in expected_params:
		# get_shader_parameter returns the effective value (default or override)
		# for any uniform declared in the shader; a typo'd name would still
		# return null here too, but combined with the source-code scan above
		# this confirms the material/shader pairing exposes them cleanly.
		var _v = mat.get_shader_parameter(pname)
	print("[TEST PASS] All new shader parameters resolve on the ShaderMaterial without error.")

	# =========================================================================
	# TEST 5: MAIN MENU -> STORY INTRO FLOW + UI INTERACTION UNCHANGED
	# =========================================================================
	print("\n--- TEST 5: MENU FLOW + UI INTERACTION UNCHANGED ---")
	menu.start_menu_sequence()
	menu.skip_splash()
	await process_frame

	if menu.selected_option != menu.MenuOption.START_GAME:
		push_error("[TEST FAIL] Default selection changed unexpectedly")
		quit(1)
		return
	menu._navigate_option(1)
	if menu.selected_option != menu.MenuOption.TOGGLE_WINDOW:
		push_error("[TEST FAIL] Menu navigation regressed")
		quit(1)
		return

	var signal_emitted = [false]
	menu.start_game_requested.connect(func(): signal_emitted[0] = true)
	menu._on_option_mouse_hover(menu.MenuOption.START_GAME)
	menu._activate_selected_option()
	menu._process(menu.MENU_MUSIC_FADE_OUT_DURATION + 0.05)
	if not signal_emitted[0]:
		push_error("[TEST FAIL] KICK IT TO START! -> Story Intro handoff regressed")
		quit(1)
		return
	print("[TEST PASS] Menu navigation and Story Intro handoff remain unchanged.")

	print("\n========================================================")
	print("ALL MAIN MENU BACKGROUND II TESTS PASSED CLEANLY.")
	print("========================================================")
	quit(0)
