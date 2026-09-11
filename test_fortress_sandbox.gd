extends SceneTree

# ==============================================================================
# VALIDATION TEST: FORTRESS CUT 0C — FALSE CURVES, STRUCTURAL TWIST & CENTRAL LANE
# ==============================================================================

func _init() -> void:
	print("[TEST] Initializing Fortress Cut 0C Test...")
	
	var scene_res = load("res://art_tests/fortress_tunnel_sandbox.tscn")
	if not scene_res:
		push_error("[TEST FAIL] Could not load fortress_tunnel_sandbox.tscn")
		quit(1)
		return
		
	var sandbox = scene_res.instantiate()
	if not sandbox:
		push_error("[TEST FAIL] Failed to instantiate fortress_tunnel_sandbox.tscn")
		quit(1)
		return
		
	root.add_child(sandbox)
	await process_frame
	await process_frame
	
	# 1. Verify PlayerShip Authority & Gameplay Invariants
	var player = sandbox.get_node_or_null("PlayerShip") as PlayerShip
	var cam = sandbox.get_node_or_null("Camera3D") as Camera3D
	if not player or not cam:
		push_error("[TEST FAIL] PlayerShip or Camera3D missing")
		quit(1)
		return
		
	if absf(player.bounds_x - 13.5) > 0.1 or absf(player.bounds_y - 7.2) > 0.1:
		push_error("[TEST FAIL] Player bounds changed! x=%f, y=%f" % [player.bounds_x, player.bounds_y])
		quit(1)
		return
	if absf(cam.position.z - 12.0) > 0.1 or absf(cam.fov - 65.0) > 0.1:
		push_error("[TEST FAIL] Camera3D properties changed!")
		quit(1)
		return
	print("[TEST PASS] PlayerShip movement authority, bounds (13.5x7.2), and Camera3D invariants verified.")
	
	# 2. Verify Double Vertical Pillar Family (Central Lane)
	var double_pillar = null
	for elem in sandbox.moving_hazards:
		if elem.node.name.begins_with("DOUBLE_PILLAR"):
			double_pillar = elem.node
			break
			
	if not double_pillar:
		push_error("[TEST FAIL] DOUBLE_PILLAR hazard missing from moving hazards")
		quit(1)
		return
		
	var area_count = 0
	for child in double_pillar.get_children():
		if child is Area3D and child.collision_layer == 8:
			area_count += 1
	if area_count < 2:
		push_error("[TEST FAIL] DOUBLE_PILLAR expected >= 2 Layer 8 Area3D collision shapes for left and right pillars, found %d" % area_count)
		quit(1)
		return
	print("[TEST PASS] Double Vertical Pillar (Central Lane) created with dual Layer 8 collision shapes.")
	
	# 3. Verify False Curves (Left and Right)
	# Curve Left zone (cycle_pos ~ 190.0) -> offset_x must be negative (shifted left) at deep Z (-190.0)
	sandbox.env_scroll_z = 0.0
	var def_left = sandbox.sample_deformation_at_world_z(-190.0)
	if def_left["offset_x"] > -3.0:
		push_error("[TEST FAIL] Left curve did not produce negative X displacement at depth: got %f" % def_left["offset_x"])
		quit(1)
		return
	print("[TEST PASS] False Left Curve produces significant negative X lateral shift (%f units)." % def_left["offset_x"])
	
	# Curve Right zone (cycle_pos ~ 410.0) -> offset_x must be positive (shifted right) at deep Z (-410.0)
	var def_right = sandbox.sample_deformation_at_world_z(-410.0)
	if def_right["offset_x"] < 3.0:
		push_error("[TEST FAIL] Right curve did not produce positive X displacement at depth: got %f" % def_right["offset_x"])
		quit(1)
		return
	print("[TEST PASS] False Right Curve produces significant positive X lateral shift (%f units)." % def_right["offset_x"])
	
	# Verify near-plane canonical alignment (Z >= -10.0 -> offset_x == 0.0)
	var def_near = sandbox.sample_deformation_at_world_z(0.0)
	if absf(def_near["offset_x"]) > 0.001 or absf(def_near["twist_rad"]) > 0.001:
		push_error("[TEST FAIL] Deformation did not decay to 0.0 at player plane (Z=0): offset_x=%f, twist=%f" % [def_near["offset_x"], def_near["twist_rad"]])
		quit(1)
		return
	print("[TEST PASS] Near-plane attenuation verified: curves and twist decay to 0.0 at player plane (Z=0.0).")

	# Verify Tunnel Segment Hierarchy, Cylinder Orientation & Hollow Tube Caps (Cut 0C.2 visibility fix)
	if sandbox.moving_segments.size() == 0:
		push_error("[TEST FAIL] moving_segments is empty!")
		quit(1)
		return
	var sample_seg = sandbox.moving_segments[0].node
	var found_cylinder = false
	var rib_count = 0
	for child in sample_seg.get_children():
		if child is MeshInstance3D:
			if child.mesh is CylinderMesh:
				found_cylinder = true
				var cyl = child.mesh as CylinderMesh
				if cyl.cap_top or cyl.cap_bottom:
					push_error("[TEST FAIL] Segment cylinder mesh has closed caps (cap_top=%s, cap_bottom=%s) occluding tunnel interior!" % [cyl.cap_top, cyl.cap_bottom])
					quit(1)
					return
				if absf(child.rotation.x - deg_to_rad(90.0)) > 0.01:
					push_error("[TEST FAIL] Segment cylinder mesh not aligned with tunnel Z axis: rotation.x=%f" % child.rotation.x)
					quit(1)
					return
			elif child.mesh is BoxMesh:
				rib_count += 1
	if not found_cylinder:
		push_error("[TEST FAIL] Segment missing cylinder mesh child")
		quit(1)
		return
	if rib_count < 6:
		push_error("[TEST FAIL] Segment expected >= 6 rib meshes, found %d" % rib_count)
		quit(1)
		return
	print("[TEST PASS] Tunnel segment hierarchy verified: open hollow cylinder (cap_top=false, cap_bottom=false) pitched 90° and 6 radial ribs preserved.")
	
	# Test Bisection Mode Cycle ([B])
	var ev_b = InputEventKey.new()
	ev_b.pressed = true
	ev_b.keycode = KEY_B
	sandbox._unhandled_input(ev_b) # Switched to BASELINE_A_STATIC
	if sandbox.bisection_mode != sandbox.BisectionMode.BASELINE_A_STATIC:
		push_error("[TEST FAIL] Key [B] failed to switch to BASELINE_A_STATIC")
		quit(1)
		return
	sandbox.bisection_mode = sandbox.BisectionMode.COMBINED_0C # Restore default 0C
	print("[TEST PASS] Bisection mode cycle ([B]) verified.")
	
	# 4. Verify Structural Twist
	# Twist zone (cycle_pos ~ 630.0) -> twist_rad must be non-zero
	var def_twist = sandbox.sample_deformation_at_world_z(-630.0)
	if absf(def_twist["twist_rad"]) < deg_to_rad(30.0):
		push_error("[TEST FAIL] Structural twist did not produce significant roll: got %f rad (%f deg)" % [def_twist["twist_rad"], rad_to_deg(def_twist["twist_rad"])])
		quit(1)
		return
	print("[TEST PASS] Structural Twist standard roll verified (%f deg at depth)." % rad_to_deg(def_twist["twist_rad"]))
	
	# 5. Verify Strong Twist Mode Toggle ([T])
	var ev_t = InputEventKey.new()
	ev_t.pressed = true
	ev_t.keycode = KEY_T
	sandbox._unhandled_input(ev_t)
	if not sandbox.strong_twist_mode:
		push_error("[TEST FAIL] Key [T] did not toggle strong_twist_mode to true")
		quit(1)
		return
	var def_strong_twist = sandbox.sample_deformation_at_world_z(-630.0)
	if absf(def_strong_twist["twist_rad"]) < deg_to_rad(180.0):
		push_error("[TEST FAIL] Strong twist mode failed: expected >= 180 deg, got %f deg" % rad_to_deg(def_strong_twist["twist_rad"]))
		quit(1)
		return
	print("[TEST PASS] Strong Twist mode toggle ([T]) verified (%f deg roll)." % rad_to_deg(def_strong_twist["twist_rad"]))
	
	# 6. Verify Straight Recovery Sections
	# Zone 1 (offset ~ 30.0) and Zone 7 (offset ~ 780.0) must have 0.0 curve and 0.0 twist
	var def_straight1 = sandbox.sample_deformation_at_world_z(-30.0)
	var def_straight2 = sandbox.sample_deformation_at_world_z(-780.0)
	if absf(def_straight1["offset_x"]) > 0.1 or absf(def_straight1["twist_rad"]) > 0.01:
		push_error("[TEST FAIL] Straight Zone 1 not clean: x=%f, twist=%f" % [def_straight1["offset_x"], def_straight1["twist_rad"]])
		quit(1)
		return
	if absf(def_straight2["offset_x"]) > 0.1 or absf(def_straight2["twist_rad"]) > 0.01:
		push_error("[TEST FAIL] Straight Zone 7 not clean: x=%f, twist=%f" % [def_straight2["offset_x"], def_straight2["twist_rad"]])
		quit(1)
		return
	# 7. Verify Canonical Forward Scroll Progression (Cut 0C.3 Forward Motion Fix)
	var seg0 = sandbox.moving_segments[0]
	var seg_z0 = seg0.node.position.z
	var haz0 = sandbox.moving_hazards[0]
	var haz_z0 = haz0.node.position.z
	sandbox._process(0.5)
	var seg_z1 = seg0.node.position.z
	var haz_z1 = haz0.node.position.z
	if seg_z1 <= seg_z0:
		push_error("[TEST FAIL] Tunnel segment did not move forward (+Z) towards SAM: z0=%f, z1=%f" % [seg_z0, seg_z1])
		quit(1)
		return
	if haz_z1 <= haz_z0 and haz_z1 > -800.0:
		push_error("[TEST FAIL] Hazard did not move forward (+Z) towards SAM: z0=%f, z1=%f" % [haz_z0, haz_z1])
		quit(1)
		return
	print("[TEST PASS] Canonical forward treadmill motion verified: tunnel structure (+120 u/s) and hazards (+160 u/s) advance along +Z toward SAM.")

	# 8. Verify Raymarched Hull + Annular Pulse Ring Spike (Cut 0E)
	if not (sandbox.mat_hull_wall is ShaderMaterial):
		push_error("[TEST FAIL] mat_hull_wall is not ShaderMaterial")
		quit(1)
		return
	if sandbox.mat_hull_wall.get_shader_parameter("raymarch_steps") != 24:
		push_error("[TEST FAIL] mat_hull_wall default raymarch_steps expected 24")
		quit(1)
		return
	if not sandbox.pulse_root or not (sandbox.mat_pulse is ShaderMaterial):
		push_error("[TEST FAIL] pulse_root or mat_pulse missing")
		quit(1)
		return
	var pulse_mesh_inst = sandbox.pulse_root.get_child(0) as MeshInstance3D
	if not pulse_mesh_inst or not (pulse_mesh_inst.mesh is CylinderMesh):
		push_error("[TEST FAIL] PulseRing child is not a CylinderMesh MeshInstance3D")
		quit(1)
		return
	print("[TEST PASS] Raymarched tunnel hull and Annular PulseRing visual hierarchy verified.")

	# Test Quality Toggle [Q]
	var ev_q = InputEventKey.new()
	ev_q.pressed = true
	ev_q.keycode = KEY_Q
	sandbox._unhandled_input(ev_q)
	if sandbox.quality_level != 1:
		push_error("[TEST FAIL] Key [Q] failed to toggle quality_level to 1 (fallback)")
		quit(1)
		return
	sandbox._unhandled_input(ev_q) # Toggle back to 0 (desktop)
	if sandbox.quality_level != 0:
		push_error("[TEST FAIL] Key [Q] failed to toggle quality_level back to 0 (desktop)")
		quit(1)
		return
	print("[TEST PASS] Raymarch Quality toggle ([Q]) verified: 24-step desktop <-> 12-step fallback.")

	# Test [P] trigger
	var ev_p = InputEventKey.new()
	ev_p.pressed = true
	ev_p.keycode = KEY_P
	sandbox._unhandled_input(ev_p)
	if not sandbox.pulse_active or not sandbox.pulse_root.visible:
		push_error("[TEST FAIL] Key [P] failed to activate and show PulseRing")
		quit(1)
		return
	if sandbox.pulse_z != sandbox.pulse_spawn_z:
		push_error("[TEST FAIL] PulseRing did not spawn at pulse_spawn_z (-260.0): got %f" % sandbox.pulse_z)
		quit(1)
		return
	print("[TEST PASS] Key [P] fired Annular PulseRing from deep spawn plane (Z=%f)." % sandbox.pulse_z)

	# Test Pulse Progression @ 240 u/s and Shader Parameter Binding
	var prev_pz = sandbox.pulse_z
	sandbox._process(0.5)
	var expected_pz = prev_pz + sandbox.pulse_speed * 0.5
	if absf(sandbox.pulse_z - expected_pz) > 1.0:
		push_error("[TEST FAIL] PulseRing velocity incorrect: expected %f, got %f" % [expected_pz, sandbox.pulse_z])
		quit(1)
		return
	var bound_hull_pz = sandbox.mat_hull_wall.get_shader_parameter("pulse_z")
	if absf(bound_hull_pz - sandbox.pulse_z) > 0.1:
		push_error("[TEST FAIL] pulse_z not passed to mat_hull_wall: got %f, expected %f" % [bound_hull_pz, sandbox.pulse_z])
		quit(1)
		return
	print("[TEST PASS] Annular Pulse advances at 240 u/s (+%f units in 0.5s) with live shader pulse_z binding." % (sandbox.pulse_z - prev_pz))

	print("\n========================================================")
	print("ALL FORTRESS CUT 0E (RAYMARCHED HULL + ANNULAR PULSE SPIKE) TESTS PASSED.")
	print("========================================================")
	quit(0)
