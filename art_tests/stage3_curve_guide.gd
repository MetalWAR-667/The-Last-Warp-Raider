extends Control

func _draw() -> void:
	var lab = get_parent()
	if not lab:
		return
	
	var viewport_size = get_viewport_rect().size
	var center = viewport_size * 0.5
	
	var points: PackedVector2Array = []
	var colors: PackedColorArray = []
	
	var slices = int(lab.slider_layer_slices.value) if "slider_layer_slices" in lab else 24
	var total_depth = lab.slider_depth_range.value if "slider_depth_range" in lab else 45.0
	var flow_spd = lab.slider_flow_speed.value if "slider_flow_speed" in lab else 1.6
	var t = (lab.elapsed_time if "elapsed_time" in lab else 0.0) * flow_spd
	var curve_amt = lab.slider_curvature_amount.value if "slider_curvature_amount" in lab else 1.0
	var curve_spd = lab.slider_curvature_speed.value if "slider_curvature_speed" in lab else 0.8
	var curve_scl = lab.slider_curve_scale.value if "slider_curve_scale" in lab else 1.2
	var h_curv = lab.slider_horiz_curvature.value if "slider_horiz_curvature" in lab else 0.8
	var v_curv = lab.slider_vert_curvature.value if "slider_vert_curvature" in lab else -0.4
	
	for i in range(slices):
		var u = float(i) / float(slices)
		var depth_cycle = fmod(u - t * 0.12, 1.0)
		if depth_cycle < 0.0:
			depth_cycle += 1.0
		var z = lerpf(1.2, total_depth, pow(depth_cycle, 1.35))
		
		var z_scaled = z * curve_scl * 0.05
		var wave_t = t * curve_spd * 0.6
		var h = sin(z_scaled * 1.7 + wave_t) * h_curv + cos(z_scaled * 0.9 - wave_t * 0.7) * 0.5 * h_curv
		var v = cos(z_scaled * 1.4 + wave_t * 0.8) * v_curv + sin(z_scaled * 0.7 + wave_t * 0.5) * 0.4 * v_curv
		var spine = Vector2(h, v) * curve_amt * (1.0 + z * 0.035)
		
		var screen_pt = center + Vector2(spine.x * 60.0, spine.y * 60.0)
		points.append(screen_pt)
		
		var alpha = smoothstep(total_depth, total_depth * 0.2, z) * smoothstep(1.0, 3.5, z)
		colors.append(Color(0.2, 1.8, 2.5, alpha * 0.7))
	
	if points.size() > 1:
		for i in range(points.size() - 1):
			draw_line(points[i], points[i+1], colors[i], 2.0, true)
			draw_circle(points[i], 3.0, colors[i])
