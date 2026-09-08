extends Node3D
class_name Stage3EnergyCorridorLab

# ==============================================================================
# STAGE 3 VISUAL LAB II - CURVED NEON ENERGY CORRIDOR
# Real 3D Curved Energy Structures Forming an Open Spatial Corridor
# ==============================================================================

@onready var camera: Camera3D = $Camera3D
@onready var ribbons_root: Node3D = $RibbonsRoot
@onready var destination_mesh: MeshInstance3D = $DestinationPlanet
@onready var readability_layer: Control = $ReadabilityLayer
@onready var debug_label: Label = $UI/Panel/VBox/DebugLabel
@onready var profile_text_edit: TextEdit = $UI/Panel/VBox/ProfileText

# Geometry Controls
@onready var slider_structure_count: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderStructureCount
@onready var val_structure_count: Label = $UI/Panel/VBox/Scroll/Grid/ValStructureCount
@onready var slider_flow_speed: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderFlowSpeed
@onready var val_flow_speed: Label = $UI/Panel/VBox/Scroll/Grid/ValFlowSpeed
@onready var slider_depth_length: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderDepthLength
@onready var val_depth_length: Label = $UI/Panel/VBox/Scroll/Grid/ValDepthLength
@onready var slider_ribbon_width: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderRibbonWidth
@onready var val_ribbon_width: Label = $UI/Panel/VBox/Scroll/Grid/ValRibbonWidth

# Curvature & Path Controls
@onready var slider_curvature_amount: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderCurvatureAmount
@onready var val_curvature_amount: Label = $UI/Panel/VBox/Scroll/Grid/ValCurvatureAmount
@onready var slider_horiz_curvature: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderHorizCurvature
@onready var val_horiz_curvature: Label = $UI/Panel/VBox/Scroll/Grid/ValHorizCurvature
@onready var slider_vert_curvature: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderVertCurvature
@onready var val_vert_curvature: Label = $UI/Panel/VBox/Scroll/Grid/ValVertCurvature
@onready var slider_curve_freq: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderCurveFreq
@onready var val_curve_freq: Label = $UI/Panel/VBox/Scroll/Grid/ValCurveFreq
@onready var slider_torsion: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderTorsion
@onready var val_torsion: Label = $UI/Panel/VBox/Scroll/Grid/ValTorsion
@onready var slider_asymmetry: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderAsymmetry
@onready var val_asymmetry: Label = $UI/Panel/VBox/Scroll/Grid/ValAsymmetry
@onready var slider_corridor_radius: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderCorridorRadius
@onready var val_corridor_radius: Label = $UI/Panel/VBox/Scroll/Grid/ValCorridorRadius
@onready var slider_fragmentation: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderFragmentation
@onready var val_fragmentation: Label = $UI/Panel/VBox/Scroll/Grid/ValFragmentation

# Energy & Shader Controls
@onready var slider_core_width: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderCoreWidth
@onready var val_core_width: Label = $UI/Panel/VBox/Scroll/Grid/ValCoreWidth
@onready var slider_core_intensity: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderCoreIntensity
@onready var val_core_intensity: Label = $UI/Panel/VBox/Scroll/Grid/ValCoreIntensity
@onready var slider_halo_width: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderHaloWidth
@onready var val_halo_width: Label = $UI/Panel/VBox/Scroll/Grid/ValHaloWidth
@onready var slider_halo_intensity: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderHaloIntensity
@onready var val_halo_intensity: Label = $UI/Panel/VBox/Scroll/Grid/ValHaloIntensity
@onready var slider_flow_pulse: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderFlowPulse
@onready var val_flow_pulse: Label = $UI/Panel/VBox/Scroll/Grid/ValFlowPulse
@onready var slider_near_boost: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderNearBoost
@onready var val_near_boost: Label = $UI/Panel/VBox/Scroll/Grid/ValNearBoost
@onready var slider_fresnel_boost: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderFresnelBoost
@onready var val_fresnel_boost: Label = $UI/Panel/VBox/Scroll/Grid/ValFresnelBoost

# Colors
@onready var picker_core: ColorPickerButton = $UI/Panel/VBox/Scroll/Grid/PickerCore
@onready var val_core: Label = $UI/Panel/VBox/Scroll/Grid/ValCore
@onready var picker_energy_a: ColorPickerButton = $UI/Panel/VBox/Scroll/Grid/PickerEnergyA
@onready var val_energy_a: Label = $UI/Panel/VBox/Scroll/Grid/ValEnergyA
@onready var picker_energy_b: ColorPickerButton = $UI/Panel/VBox/Scroll/Grid/PickerEnergyB
@onready var val_energy_b: Label = $UI/Panel/VBox/Scroll/Grid/ValEnergyB

# Destination Controls
@onready var check_dest_visible: CheckBox = $UI/Panel/VBox/Scroll/Grid/CheckDestVisible
@onready var slider_dest_x: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderDestX
@onready var val_dest_x: Label = $UI/Panel/VBox/Scroll/Grid/ValDestX
@onready var slider_dest_y: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderDestY
@onready var val_dest_y: Label = $UI/Panel/VBox/Scroll/Grid/ValDestY
@onready var slider_dest_z: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderDestZ
@onready var val_dest_z: Label = $UI/Panel/VBox/Scroll/Grid/ValDestZ
@onready var slider_dest_scale: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderDestScale
@onready var val_dest_scale: Label = $UI/Panel/VBox/Scroll/Grid/ValDestScale

# Diagnostic Overlays & Actions
@onready var check_geom_only: CheckBox = $UI/Panel/VBox/Scroll/Grid/CheckGeomOnly
@onready var check_readability: CheckBox = $UI/Panel/VBox/Scroll/Grid/CheckReadability
@onready var btn_pause: Button = $UI/Panel/VBox/ActionRow1/BtnPause
@onready var btn_reset: Button = $UI/Panel/VBox/ActionRow1/BtnReset
@onready var btn_preset_clean: Button = $UI/Panel/VBox/ActionRow2/BtnPresetClean
@onready var btn_preset_flow: Button = $UI/Panel/VBox/ActionRow2/BtnPresetFlow
@onready var btn_preset_overdrive: Button = $UI/Panel/VBox/ActionRow2/BtnPresetOverdrive
@onready var btn_copy_profile: Button = $UI/Panel/VBox/ActionRow2/BtnCopyProfile

var ribbon_material: ShaderMaterial
var is_paused: bool = false
var elapsed_time: float = 0.0

var ribbon_meshes: Array[MeshInstance3D] = []
var total_triangle_count: int = 0

func _ready() -> void:
	var shader = load("res://art_tests/stage3_energy_ribbon.gdshader")
	ribbon_material = ShaderMaterial.new()
	ribbon_material.shader = shader
	
	_connect_controls()
	_apply_preset_flow()
	_rebuild_corridor_geometry()
	_update_destination_transform()
	_update_profile_export()

func _connect_controls() -> void:
	# Geometry
	slider_structure_count.value_changed.connect(func(v): val_structure_count.text = "%d" % int(v); _rebuild_corridor_geometry(); _update_profile_export())
	slider_flow_speed.value_changed.connect(func(v): val_flow_speed.text = "%.2f" % v; _set_shader_param("speed", v); _update_profile_export())
	slider_depth_length.value_changed.connect(func(v): val_depth_length.text = "%.0f" % v; _rebuild_corridor_geometry(); _update_profile_export())
	slider_ribbon_width.value_changed.connect(func(v): val_ribbon_width.text = "%.2f" % v; _rebuild_corridor_geometry(); _update_profile_export())
	
	# Curvature & Path
	slider_curvature_amount.value_changed.connect(func(v): val_curvature_amount.text = "%.2f" % v; _rebuild_corridor_geometry(); _update_profile_export())
	slider_horiz_curvature.value_changed.connect(func(v): val_horiz_curvature.text = "%.2f" % v; _rebuild_corridor_geometry(); _update_profile_export())
	slider_vert_curvature.value_changed.connect(func(v): val_vert_curvature.text = "%.2f" % v; _rebuild_corridor_geometry(); _update_profile_export())
	slider_curve_freq.value_changed.connect(func(v): val_curve_freq.text = "%.2f" % v; _rebuild_corridor_geometry(); _update_profile_export())
	slider_torsion.value_changed.connect(func(v): val_torsion.text = "%.2f" % v; _rebuild_corridor_geometry(); _update_profile_export())
	slider_asymmetry.value_changed.connect(func(v): val_asymmetry.text = "%.2f" % v; _rebuild_corridor_geometry(); _update_profile_export())
	slider_corridor_radius.value_changed.connect(func(v): val_corridor_radius.text = "%.2f" % v; _rebuild_corridor_geometry(); _update_profile_export())
	slider_fragmentation.value_changed.connect(func(v): val_fragmentation.text = "%.2f" % v; _rebuild_corridor_geometry(); _update_profile_export())
	
	# Energy Shader
	slider_core_width.value_changed.connect(func(v): val_core_width.text = "%.2f" % v; _set_shader_param("core_width", v); _update_profile_export())
	slider_core_intensity.value_changed.connect(func(v): val_core_intensity.text = "%.1f" % v; _set_shader_param("core_intensity", v); _update_profile_export())
	slider_halo_width.value_changed.connect(func(v): val_halo_width.text = "%.2f" % v; _set_shader_param("halo_width", v); _update_profile_export())
	slider_halo_intensity.value_changed.connect(func(v): val_halo_intensity.text = "%.2f" % v; _set_shader_param("halo_intensity", v); _update_profile_export())
	slider_flow_pulse.value_changed.connect(func(v): val_flow_pulse.text = "%.2f" % v; _set_shader_param("flow_pulse", v); _update_profile_export())
	slider_near_boost.value_changed.connect(func(v): val_near_boost.text = "%.2f" % v; _set_shader_param("near_boost", v); _update_profile_export())
	slider_fresnel_boost.value_changed.connect(func(v): val_fresnel_boost.text = "%.2f" % v; _set_shader_param("fresnel_boost", v); _update_profile_export())
	
	# Colors
	picker_core.color_changed.connect(func(c): val_core.text = c.to_html(false); _set_shader_param("core_color", c); _update_profile_export())
	picker_energy_a.color_changed.connect(func(c): val_energy_a.text = c.to_html(false); _set_shader_param("energy_color_a", c); _update_profile_export())
	picker_energy_b.color_changed.connect(func(c): val_energy_b.text = c.to_html(false); _set_shader_param("energy_color_b", c); _update_profile_export())
	
	# Destination
	check_dest_visible.toggled.connect(func(b): destination_mesh.visible = b; _update_profile_export())
	slider_dest_x.value_changed.connect(func(v): val_dest_x.text = "%.1f" % v; _update_destination_transform())
	slider_dest_y.value_changed.connect(func(v): val_dest_y.text = "%.1f" % v; _update_destination_transform())
	slider_dest_z.value_changed.connect(func(v): val_dest_z.text = "%.1f" % v; _update_destination_transform())
	slider_dest_scale.value_changed.connect(func(v): val_dest_scale.text = "%.2f" % v; _update_destination_transform())
	
	# Diagnostics & Actions
	check_geom_only.toggled.connect(func(b): _set_shader_param("geometry_only", b))
	check_readability.toggled.connect(func(b): readability_layer.visible = b)
	
	btn_pause.pressed.connect(_toggle_pause)
	btn_reset.pressed.connect(_reset_defaults)
	btn_preset_clean.pressed.connect(_apply_preset_clean)
	btn_preset_flow.pressed.connect(_apply_preset_flow)
	btn_preset_overdrive.pressed.connect(_apply_preset_overdrive)
	btn_copy_profile.pressed.connect(_copy_profile_to_clipboard)

func _process(delta: float) -> void:
	if not is_paused:
		elapsed_time += delta
		_set_shader_param("u_time", elapsed_time)
		
		# Animate spatial 3D curve dynamically over time
		_rebuild_corridor_geometry()
	
	_update_debug_text()

func _update_debug_text() -> void:
	if debug_label:
		debug_label.text = "STAGE 3 ENERGY CORRIDOR LAB II\nTime: %.2fs | FPS: %d\nStructures: %d | Triangles: %d" % [
			elapsed_time,
			Engine.get_frames_per_second(),
			ribbon_meshes.size(),
			total_triangle_count
		]

func _set_shader_param(param_name: String, val: Variant) -> void:
	if ribbon_material:
		ribbon_material.set_shader_parameter(param_name, val)

func _update_destination_transform() -> void:
	if destination_mesh:
		destination_mesh.position = Vector3(slider_dest_x.value, slider_dest_y.value, slider_dest_z.value)
		var s = slider_dest_scale.value * 35.0
		destination_mesh.scale = Vector3(s, s, s)

func _toggle_pause() -> void:
	is_paused = not is_paused
	btn_pause.text = "Resume" if is_paused else "Pause"

func _reset_defaults() -> void:
	_apply_preset_flow()

# ==============================================================================
# 3D PROCEDURAL RIBBON GEOMETRY GENERATOR
# ==============================================================================

func _sample_master_path(z: float, t: float) -> Vector3:
	var curve_amt = slider_curvature_amount.value
	var h_curv = slider_horiz_curvature.value
	var v_curv = slider_vert_curvature.value
	var freq = slider_curve_freq.value * 0.015
	
	var h = (sin(z * freq + t * 0.8) * h_curv + cos(z * freq * 0.5 - t * 0.4) * 0.6 * h_curv) * curve_amt * 8.0
	var v = (cos(z * freq * 0.8 + t * 0.6) * v_curv + sin(z * freq * 0.4 + t * 0.5) * 0.4 * v_curv) * curve_amt * 6.0
	return Vector3(h, v, z)

func _rebuild_corridor_geometry() -> void:
	var count = int(slider_structure_count.value)
	var max_depth = slider_depth_length.value
	var base_width = slider_ribbon_width.value
	var corridor_radius = slider_corridor_radius.value
	var asymmetry = slider_asymmetry.value
	var torsion_amt = slider_torsion.value
	var fragmentation = slider_fragmentation.value
	var t = elapsed_time * 0.5
	
	# Adjust pool size
	while ribbon_meshes.size() < count:
		var mi = MeshInstance3D.new()
		mi.material_override = ribbon_material
		ribbons_root.add_child(mi)
		ribbon_meshes.append(mi)
		
	while ribbon_meshes.size() > count:
		var mi = ribbon_meshes.pop_back()
		mi.queue_free()
	
	total_triangle_count = 0
	
	# Generate distinct independent 3D ribbon strips
	var segments_per_ribbon = 36
	for i in range(count):
		var mi = ribbon_meshes[i]
		
		# Individual structural identity (asymmetric angles & offsets)
		var angle_base = (float(i) / float(count)) * TAU
		# Asymmetric offset to avoid circular tunnel
		var angle_asym = angle_base + sin(float(i) * 1.7) * asymmetry * 0.6
		var radius_var = corridor_radius * (1.0 + sin(float(i) * 2.3) * asymmetry * 0.35)
		
		# Longitudinal start / end depth range
		var depth_start = 2.0 + float(i % 3) * 3.5
		var depth_end = max_depth - float(i % 2) * 12.0
		
		var surf_tool = SurfaceTool.new()
		surf_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		
		var ribbon_w = base_width * (0.8 + 0.5 * sin(float(i) * 1.5))
		
		for s in range(segments_per_ribbon):
			var u_seg = float(s) / float(segments_per_ribbon - 1)
			var z = lerpf(depth_start, depth_end, u_seg)
			
			# Sample spine position at depth z
			var spine_pos = _sample_master_path(-z, t)
			
			# Torsion twist along depth
			var twist = z * torsion_amt * 0.02 + float(i) * 0.4
			var ang = angle_asym + twist
			
			# Radial offset from spine
			var rad_offset = Vector3(cos(ang) * radius_var, sin(ang) * radius_var * 0.7, 0.0)
			var center_pt = spine_pos + rad_offset
			
			# Ribbon normal & lateral binormal (perpendicular strip vector)
			var binormal = Vector3(-sin(ang), cos(ang), sin(z * 0.05) * 0.3).normalized() * (ribbon_w * 0.5)
			
			var pt_left = center_pt - binormal
			var pt_right = center_pt + binormal
			
			var normal = Vector3(cos(ang), sin(ang), 0.0).normalized()
			
			# UV: x = longitudinal (0..1), y = transverse (0..1)
			surf_tool.set_normal(normal)
			surf_tool.set_uv(Vector2(u_seg * (4.0 + fragmentation * 2.0), 0.0))
			surf_tool.add_vertex(pt_left)
			
			surf_tool.set_normal(normal)
			surf_tool.set_uv(Vector2(u_seg * (4.0 + fragmentation * 2.0), 1.0))
			surf_tool.add_vertex(pt_right)
		
		# Generate quad indices
		for s in range(segments_per_ribbon - 1):
			var idx = s * 2
			# Triangle 1
			surf_tool.add_index(idx)
			surf_tool.add_index(idx + 1)
			surf_tool.add_index(idx + 2)
			# Triangle 2
			surf_tool.add_index(idx + 1)
			surf_tool.add_index(idx + 3)
			surf_tool.add_index(idx + 2)
			total_triangle_count += 2
		
		mi.mesh = surf_tool.commit()

# ==============================================================================
# PRESETS
# ==============================================================================

func _apply_preset_clean() -> void:
	slider_structure_count.value = 8
	slider_flow_speed.value = 1.4
	slider_depth_length.value = 75.0
	slider_ribbon_width.value = 1.6
	slider_curvature_amount.value = 0.8
	slider_horiz_curvature.value = 0.8
	slider_vert_curvature.value = -0.4
	slider_torsion.value = 0.5
	slider_corridor_radius.value = 6.5
	slider_asymmetry.value = 0.6
	slider_fragmentation.value = 0.5
	
	slider_core_width.value = 0.05
	slider_core_intensity.value = 4.0
	slider_halo_width.value = 0.35
	slider_halo_intensity.value = 1.2
	slider_flow_pulse.value = 0.4
	slider_near_boost.value = 1.0
	slider_fresnel_boost.value = 0.8
	_sync_all_to_shader()

func _apply_preset_flow() -> void: # Standard Candidate
	slider_structure_count.value = 10
	slider_flow_speed.value = 2.4
	slider_depth_length.value = 85.0
	slider_ribbon_width.value = 2.0
	slider_curvature_amount.value = 1.2
	slider_horiz_curvature.value = 1.1
	slider_vert_curvature.value = -0.6
	slider_curve_freq.value = 1.0
	slider_torsion.value = 0.85
	slider_corridor_radius.value = 7.2
	slider_asymmetry.value = 0.85
	slider_fragmentation.value = 0.9
	
	slider_core_width.value = 0.06
	slider_core_intensity.value = 8.5
	slider_halo_width.value = 0.42
	slider_halo_intensity.value = 2.2
	slider_flow_pulse.value = 0.8
	slider_near_boost.value = 1.6
	slider_fresnel_boost.value = 1.2
	_sync_all_to_shader()

func _apply_preset_overdrive() -> void:
	slider_structure_count.value = 12
	slider_flow_speed.value = 3.8
	slider_depth_length.value = 95.0
	slider_ribbon_width.value = 2.6
	slider_curvature_amount.value = 1.8
	slider_horiz_curvature.value = 1.6
	slider_vert_curvature.value = -1.0
	slider_torsion.value = 1.5
	slider_corridor_radius.value = 6.0
	slider_asymmetry.value = 1.1
	slider_fragmentation.value = 1.4
	
	slider_core_width.value = 0.08
	slider_core_intensity.value = 16.0
	slider_halo_width.value = 0.55
	slider_halo_intensity.value = 4.5
	slider_flow_pulse.value = 1.4
	slider_near_boost.value = 2.8
	slider_fresnel_boost.value = 2.0
	_sync_all_to_shader()

func _sync_all_to_shader() -> void:
	_set_shader_param("speed", slider_flow_speed.value)
	_set_shader_param("core_width", slider_core_width.value)
	_set_shader_param("core_intensity", slider_core_intensity.value)
	_set_shader_param("halo_width", slider_halo_width.value)
	_set_shader_param("halo_intensity", slider_halo_intensity.value)
	_set_shader_param("flow_pulse", slider_flow_pulse.value)
	_set_shader_param("near_boost", slider_near_boost.value)
	_set_shader_param("fresnel_boost", slider_fresnel_boost.value)
	_set_shader_param("core_color", picker_core.color)
	_set_shader_param("energy_color_a", picker_energy_a.color)
	_set_shader_param("energy_color_b", picker_energy_b.color)
	_rebuild_corridor_geometry()
	_update_profile_export()

func _update_profile_export() -> void:
	if not profile_text_edit:
		return
	var lines: Array[String] = []
	lines.append("STAGE3_ENERGY_CORRIDOR_PROFILE")
	lines.append("StructureCount=%d" % int(slider_structure_count.value))
	lines.append("FlowSpeed=%.2f" % slider_flow_speed.value)
	lines.append("DepthLength=%.1f" % slider_depth_length.value)
	lines.append("RibbonWidth=%.2f" % slider_ribbon_width.value)
	lines.append("CurvatureAmount=%.2f" % slider_curvature_amount.value)
	lines.append("HorizontalCurvature=%.2f" % slider_horiz_curvature.value)
	lines.append("VerticalCurvature=%.2f" % slider_vert_curvature.value)
	lines.append("CurveFrequency=%.2f" % slider_curve_freq.value)
	lines.append("Torsion=%.2f" % slider_torsion.value)
	lines.append("Asymmetry=%.2f" % slider_asymmetry.value)
	lines.append("CorridorRadius=%.2f" % slider_corridor_radius.value)
	lines.append("Fragmentation=%.2f" % slider_fragmentation.value)
	lines.append("CoreWidth=%.2f" % slider_core_width.value)
	lines.append("CoreIntensity=%.1f" % slider_core_intensity.value)
	lines.append("HaloWidth=%.2f" % slider_halo_width.value)
	lines.append("HaloIntensity=%.2f" % slider_halo_intensity.value)
	lines.append("FlowPulse=%.2f" % slider_flow_pulse.value)
	lines.append("NearBoost=%.2f" % slider_near_boost.value)
	lines.append("FresnelBoost=%.2f" % slider_fresnel_boost.value)
	lines.append("CoreColor=#%s" % picker_core.color.to_html(false))
	lines.append("EnergyA=#%s" % picker_energy_a.color.to_html(false))
	lines.append("EnergyB=#%s" % picker_energy_b.color.to_html(false))
	
	profile_text_edit.text = "\n".join(lines)

func _copy_profile_to_clipboard() -> void:
	if profile_text_edit:
		DisplayServer.clipboard_set(profile_text_edit.text)
		btn_copy_profile.text = "COPIED!"
		get_tree().create_timer(1.2).timeout.connect(func():
			if btn_copy_profile:
				btn_copy_profile.text = "COPY PROFILE"
		)
