extends Node3D
class_name Stage3EnergyStructureLab

# ==============================================================================
# STAGE 3 VISUAL LAB III - FRACTURED NEON STRUCTURE LANGUAGE
# Dark Faceted 3D Bodies + Asymmetric Broken Neon + Localized Energy Surges
# ==============================================================================

@onready var camera: Camera3D = $Camera3D
@onready var structures_root: Node3D = $StructuresRoot
@onready var destination_mesh: MeshInstance3D = $DestinationPlanet
@onready var readability_layer: Control = $ReadabilityLayer
@onready var debug_label: Label = $UI/Panel/VBox/DebugLabel
@onready var profile_text_edit: TextEdit = $UI/Panel/VBox/ProfileText

# --- 1. SPATIAL FOUNDATION (FROZEN BASELINE) ---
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
@onready var slider_structure_count: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderStructureCount
@onready var val_structure_count: Label = $UI/Panel/VBox/Scroll/Grid/ValStructureCount
@onready var slider_flow_speed: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderFlowSpeed
@onready var val_flow_speed: Label = $UI/Panel/VBox/Scroll/Grid/ValFlowSpeed
@onready var slider_depth_length: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderDepthLength
@onready var val_depth_length: Label = $UI/Panel/VBox/Scroll/Grid/ValDepthLength

# --- 2. STRUCTURE LANGUAGE (FRACTURED 3D GEOMETRY) ---
@onready var slider_ribbon_width: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderRibbonWidth
@onready var val_ribbon_width: Label = $UI/Panel/VBox/Scroll/Grid/ValRibbonWidth
@onready var slider_width_var: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderWidthVar
@onready var val_width_var: Label = $UI/Panel/VBox/Scroll/Grid/ValWidthVar
@onready var slider_taper: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderTaper
@onready var val_taper: Label = $UI/Panel/VBox/Scroll/Grid/ValTaper
@onready var slider_struct_frag: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderStructFrag
@onready var val_struct_frag: Label = $UI/Panel/VBox/Scroll/Grid/ValStructFrag
@onready var slider_facet_amount: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderFacetAmount
@onready var val_facet_amount: Label = $UI/Panel/VBox/Scroll/Grid/ValFacetAmount
@onready var slider_body_visibility: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderBodyVisibility
@onready var val_body_visibility: Label = $UI/Panel/VBox/Scroll/Grid/ValBodyVisibility
@onready var slider_edge_irregularity: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderEdgeIrregularity
@onready var val_edge_irregularity: Label = $UI/Panel/VBox/Scroll/Grid/ValEdgeIrreg

# --- 3. ENERGY LANGUAGE ---
@onready var slider_core_width: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderCoreWidth
@onready var val_core_width: Label = $UI/Panel/VBox/Scroll/Grid/ValCoreWidth
@onready var slider_core_intensity: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderCoreIntensity
@onready var val_core_intensity: Label = $UI/Panel/VBox/Scroll/Grid/ValCoreIntensity
@onready var slider_halo_width: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderHaloWidth
@onready var val_halo_width: Label = $UI/Panel/VBox/Scroll/Grid/ValHaloWidth
@onready var slider_halo_intensity: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderHaloIntensity
@onready var val_halo_intensity: Label = $UI/Panel/VBox/Scroll/Grid/ValHaloIntensity
@onready var slider_edge_activity: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderEdgeActivity
@onready var val_edge_activity: Label = $UI/Panel/VBox/Scroll/Grid/ValEdgeActivity
@onready var slider_energy_seg_len: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderEnergySegLen
@onready var val_energy_seg_len: Label = $UI/Panel/VBox/Scroll/Grid/ValEnergySegLen
@onready var slider_energy_speed: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderEnergySpeed
@onready var val_energy_speed: Label = $UI/Panel/VBox/Scroll/Grid/ValEnergySpeed
@onready var slider_core_localization: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderCoreLocalization
@onready var val_core_localization: Label = $UI/Panel/VBox/Scroll/Grid/ValCoreLocalization
@onready var slider_near_boost: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderNearBoost
@onready var val_near_boost: Label = $UI/Panel/VBox/Scroll/Grid/ValNearBoost
@onready var slider_fresnel_boost: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderFresnelBoost
@onready var val_fresnel_boost: Label = $UI/Panel/VBox/Scroll/Grid/ValFresnelBoost
@onready var slider_vein_strength: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderVeinStrength
@onready var val_vein_strength: Label = $UI/Panel/VBox/Scroll/Grid/ValVeinStrength

# Colors
@onready var picker_core: ColorPickerButton = $UI/Panel/VBox/Scroll/Grid/PickerCore
@onready var val_core: Label = $UI/Panel/VBox/Scroll/Grid/ValCore
@onready var picker_energy_a: ColorPickerButton = $UI/Panel/VBox/Scroll/Grid/PickerEnergyA
@onready var val_energy_a: Label = $UI/Panel/VBox/Scroll/Grid/ValEnergyA
@onready var picker_energy_b: ColorPickerButton = $UI/Panel/VBox/Scroll/Grid/PickerEnergyB
@onready var val_energy_b: Label = $UI/Panel/VBox/Scroll/Grid/ValEnergyB

# --- 4. DESTINATION ---
@onready var check_dest_visible: CheckBox = $UI/Panel/VBox/Scroll/Grid/CheckDestVisible
@onready var slider_dest_x: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderDestX
@onready var val_dest_x: Label = $UI/Panel/VBox/Scroll/Grid/ValDestX
@onready var slider_dest_y: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderDestY
@onready var val_dest_y: Label = $UI/Panel/VBox/Scroll/Grid/ValDestY
@onready var slider_dest_z: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderDestZ
@onready var val_dest_z: Label = $UI/Panel/VBox/Scroll/Grid/ValDestZ
@onready var slider_dest_scale: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderDestScale
@onready var val_dest_scale: Label = $UI/Panel/VBox/Scroll/Grid/ValDestScale

# --- 5. DIAGNOSTICS & ACTIONS ---
@onready var check_geom_only: CheckBox = $UI/Panel/VBox/Scroll/Grid/CheckGeomOnly
@onready var check_energy_only: CheckBox = $UI/Panel/VBox/Scroll/Grid/CheckEnergyOnly
@onready var check_readability: CheckBox = $UI/Panel/VBox/Scroll/Grid/CheckReadability
@onready var btn_pause: Button = $UI/Panel/VBox/ActionRow1/BtnPause
@onready var btn_reset: Button = $UI/Panel/VBox/ActionRow1/BtnReset
@onready var btn_preset_structure: Button = $UI/Panel/VBox/ActionRow2/BtnPresetStructure
@onready var btn_preset_flow: Button = $UI/Panel/VBox/ActionRow2/BtnPresetFlow
@onready var btn_preset_meltdown: Button = $UI/Panel/VBox/ActionRow2/BtnPresetMeltdown
@onready var btn_copy_profile: Button = $UI/Panel/VBox/ActionRow2/BtnCopyProfile

var structure_material: ShaderMaterial
var is_paused: bool = false
var elapsed_time: float = 0.0

var structure_meshes: Array[MeshInstance3D] = []
var total_triangle_count: int = 0

func _ready() -> void:
	var shader = load("res://art_tests/stage3_energy_structure.gdshader")
	structure_material = ShaderMaterial.new()
	structure_material.shader = shader
	
	_connect_controls()
	_apply_preset_flow()
	_rebuild_structure_geometry()
	_update_destination_transform()
	_update_profile_export()

func _connect_controls() -> void:
	# Spatial Foundation (Frozen Defaults)
	slider_curvature_amount.value_changed.connect(func(v): val_curvature_amount.text = "%.2f" % v; _rebuild_structure_geometry(); _update_profile_export())
	slider_horiz_curvature.value_changed.connect(func(v): val_horiz_curvature.text = "%.2f" % v; _rebuild_structure_geometry(); _update_profile_export())
	slider_vert_curvature.value_changed.connect(func(v): val_vert_curvature.text = "%.2f" % v; _rebuild_structure_geometry(); _update_profile_export())
	slider_curve_freq.value_changed.connect(func(v): val_curve_freq.text = "%.2f" % v; _rebuild_structure_geometry(); _update_profile_export())
	slider_torsion.value_changed.connect(func(v): val_torsion.text = "%.2f" % v; _rebuild_structure_geometry(); _update_profile_export())
	slider_asymmetry.value_changed.connect(func(v): val_asymmetry.text = "%.2f" % v; _rebuild_structure_geometry(); _update_profile_export())
	slider_corridor_radius.value_changed.connect(func(v): val_corridor_radius.text = "%.2f" % v; _rebuild_structure_geometry(); _update_profile_export())
	slider_structure_count.value_changed.connect(func(v): val_structure_count.text = "%d" % int(v); _rebuild_structure_geometry(); _update_profile_export())
	slider_flow_speed.value_changed.connect(func(v): val_flow_speed.text = "%.2f" % v; _update_profile_export())
	slider_depth_length.value_changed.connect(func(v): val_depth_length.text = "%.0f" % v; _rebuild_structure_geometry(); _update_profile_export())
	
	# Structure Language
	slider_ribbon_width.value_changed.connect(func(v): val_ribbon_width.text = "%.2f" % v; _rebuild_structure_geometry(); _update_profile_export())
	slider_width_var.value_changed.connect(func(v): val_width_var.text = "%.2f" % v; _rebuild_structure_geometry(); _update_profile_export())
	slider_taper.value_changed.connect(func(v): val_taper.text = "%.2f" % v; _rebuild_structure_geometry(); _update_profile_export())
	slider_struct_frag.value_changed.connect(func(v): val_struct_frag.text = "%.2f" % v; _rebuild_structure_geometry(); _update_profile_export())
	slider_facet_amount.value_changed.connect(func(v): val_facet_amount.text = "%.2f" % v; _rebuild_structure_geometry(); _update_profile_export())
	slider_body_visibility.value_changed.connect(func(v): val_body_visibility.text = "%.2f" % v; _set_shader_param("body_visibility", v); _update_profile_export())
	slider_edge_irregularity.value_changed.connect(func(v): val_edge_irregularity.text = "%.2f" % v; _rebuild_structure_geometry(); _update_profile_export())
	
	# Energy Language
	slider_core_width.value_changed.connect(func(v): val_core_width.text = "%.2f" % v; _set_shader_param("core_width", v); _update_profile_export())
	slider_core_intensity.value_changed.connect(func(v): val_core_intensity.text = "%.1f" % v; _set_shader_param("core_intensity", v); _update_profile_export())
	slider_halo_width.value_changed.connect(func(v): val_halo_width.text = "%.2f" % v; _set_shader_param("halo_width", v); _update_profile_export())
	slider_halo_intensity.value_changed.connect(func(v): val_halo_intensity.text = "%.2f" % v; _set_shader_param("halo_intensity", v); _update_profile_export())
	slider_edge_activity.value_changed.connect(func(v): val_edge_activity.text = "%.2f" % v; _set_shader_param("edge_activity", v); _update_profile_export())
	slider_energy_seg_len.value_changed.connect(func(v): val_energy_seg_len.text = "%.2f" % v; _set_shader_param("energy_segment_length", v); _update_profile_export())
	slider_energy_speed.value_changed.connect(func(v): val_energy_speed.text = "%.2f" % v; _set_shader_param("energy_travel_speed", v); _update_profile_export())
	slider_core_localization.value_changed.connect(func(v): val_core_localization.text = "%.2f" % v; _set_shader_param("core_localization", v); _update_profile_export())
	slider_near_boost.value_changed.connect(func(v): val_near_boost.text = "%.2f" % v; _set_shader_param("near_boost", v); _update_profile_export())
	slider_fresnel_boost.value_changed.connect(func(v): val_fresnel_boost.text = "%.2f" % v; _set_shader_param("fresnel_boost", v); _update_profile_export())
	slider_vein_strength.value_changed.connect(func(v): val_vein_strength.text = "%.2f" % v; _set_shader_param("vein_strength", v); _update_profile_export())
	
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
	
	# Diagnostics
	check_geom_only.toggled.connect(func(b): 
		if b: check_energy_only.button_pressed = false
		_set_shader_param("geometry_only", b)
	)
	check_energy_only.toggled.connect(func(b): 
		if b: check_geom_only.button_pressed = false
		_set_shader_param("energy_only", b)
	)
	check_readability.toggled.connect(func(b): readability_layer.visible = b)
	
	btn_pause.pressed.connect(_toggle_pause)
	btn_reset.pressed.connect(_reset_defaults)
	btn_preset_structure.pressed.connect(_apply_preset_structure)
	btn_preset_flow.pressed.connect(_apply_preset_flow)
	btn_preset_meltdown.pressed.connect(_apply_preset_meltdown)
	btn_copy_profile.pressed.connect(_copy_profile_to_clipboard)

func _process(delta: float) -> void:
	if not is_paused:
		elapsed_time += delta
		_set_shader_param("u_time", elapsed_time)
		_rebuild_structure_geometry()
	
	_update_debug_text()

func _update_debug_text() -> void:
	if debug_label:
		debug_label.text = "STAGE 3 FRACTURED ENERGY LAB III\nTime: %.2fs | FPS: %d\nStructures: %d | Triangles: %d" % [
			elapsed_time,
			Engine.get_frames_per_second(),
			structure_meshes.size(),
			total_triangle_count
		]

func _set_shader_param(param_name: String, val: Variant) -> void:
	if structure_material:
		structure_material.set_shader_parameter(param_name, val)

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
# FRACTURED 3D GEOMETRY GENERATOR
# ==============================================================================

func _sample_master_path(z: float, t: float) -> Vector3:
	var curve_amt = slider_curvature_amount.value
	var h_curv = slider_horiz_curvature.value
	var v_curv = slider_vert_curvature.value
	var freq = slider_curve_freq.value * 0.015
	
	var h = (sin(z * freq + t * 0.8) * h_curv + cos(z * freq * 0.5 - t * 0.4) * 0.6 * h_curv) * curve_amt * 8.0
	var v = (cos(z * freq * 0.8 + t * 0.6) * v_curv + sin(z * freq * 0.4 + t * 0.5) * 0.4 * v_curv) * curve_amt * 6.0
	return Vector3(h, v, z)

func _rebuild_structure_geometry() -> void:
	var count = int(slider_structure_count.value)
	var max_depth = slider_depth_length.value
	var base_width = slider_ribbon_width.value
	var width_var = slider_width_var.value
	var taper = slider_taper.value
	var struct_frag = slider_struct_frag.value
	var facet_amt = slider_facet_amount.value
	var edge_irreg = slider_edge_irregularity.value
	var corridor_radius = slider_corridor_radius.value
	var asymmetry = slider_asymmetry.value
	var torsion_amt = slider_torsion.value
	var t = elapsed_time * (slider_flow_speed.value * 0.25)
	
	# Adjust pool size
	while structure_meshes.size() < count:
		var mi = MeshInstance3D.new()
		mi.material_override = structure_material
		structures_root.add_child(mi)
		structure_meshes.append(mi)
		
	while structure_meshes.size() > count:
		var mi = structure_meshes.pop_back()
		mi.queue_free()
	
	total_triangle_count = 0
	var segments_per_structure = 48
	
	for i in range(count):
		var mi = structure_meshes[i]
		var seed_val = float(i) / float(count) # Deterministic per-structure seed
		
		var angle_base = seed_val * TAU
		var angle_asym = angle_base + sin(float(i) * 1.7) * asymmetry * 0.6
		var radius_var = corridor_radius * (1.0 + sin(float(i) * 2.3) * asymmetry * 0.35)
		
		var depth_start = 2.0 + float(i % 3) * 3.5
		var depth_end = max_depth - float(i % 2) * 12.0
		
		var surf_tool = SurfaceTool.new()
		surf_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		
		var current_quad_idx = 0
		
		for s in range(segments_per_structure - 1):
			var u0 = float(s) / float(segments_per_structure - 1)
			var u1 = float(s + 1) / float(segments_per_structure - 1)
			
			# Real Structural Fragmentation & Finite Gaps
			var gap_wave = sin(u0 * 14.0 + float(i) * 2.8 - t * 1.2)
			if struct_frag > 0.1 and gap_wave > (1.3 - struct_frag * 0.75):
				# Skip segment creation -> real physical gap in 3D geometry
				continue
			
			var z0 = lerpf(depth_start, depth_end, u0)
			var z1 = lerpf(depth_start, depth_end, u1)
			
			# Faceted angular quantization
			if facet_amt > 0.05:
				var f_step = 0.06 / max(facet_amt, 0.01)
				u0 = floor(u0 / f_step) * f_step
				u1 = floor(u1 / f_step) * f_step
			
			# Variable Width Modulation along length
			var w_mod0 = (1.0 + width_var * sin(u0 * 5.0 + float(i) * 1.5)) * (1.0 - taper * u0 * 0.5)
			var w_mod1 = (1.0 + width_var * sin(u1 * 5.0 + float(i) * 1.5)) * (1.0 - taper * u1 * 0.5)
			
			var w0 = base_width * max(w_mod0, 0.15)
			var w1 = base_width * max(w_mod1, 0.15)
			
			# Asymmetric Left vs Right edge offsets
			var left_ext0 = w0 * 0.5 * (1.0 + edge_irreg * sin(u0 * 8.0 + float(i)))
			var right_ext0 = w0 * 0.5 * (1.0 + edge_irreg * cos(u0 * 8.0 + float(i) * 2.0))
			var left_ext1 = w1 * 0.5 * (1.0 + edge_irreg * sin(u1 * 8.0 + float(i)))
			var right_ext1 = w1 * 0.5 * (1.0 + edge_irreg * cos(u1 * 8.0 + float(i) * 2.0))
			
			# Sample spine positions
			var spine0 = _sample_master_path(-z0, t)
			var spine1 = _sample_master_path(-z1, t)
			
			# Torsion twists
			var twist0 = z0 * torsion_amt * 0.02 + float(i) * 0.4
			var twist1 = z1 * torsion_amt * 0.02 + float(i) * 0.4
			var ang0 = angle_asym + twist0
			var ang1 = angle_asym + twist1
			
			var center0 = spine0 + Vector3(cos(ang0) * radius_var, sin(ang0) * radius_var * 0.7, 0.0)
			var center1 = spine1 + Vector3(cos(ang1) * radius_var, sin(ang1) * radius_var * 0.7, 0.0)
			
			var binorm0 = Vector3(-sin(ang0), cos(ang0), sin(z0 * 0.05) * 0.3).normalized()
			var binorm1 = Vector3(-sin(ang1), cos(ang1), sin(z1 * 0.05) * 0.3).normalized()
			
			var p0_left = center0 - binorm0 * left_ext0
			var p0_right = center0 + binorm0 * right_ext0
			var p1_left = center1 - binorm1 * left_ext1
			var p1_right = center1 + binorm1 * right_ext1
			
			var norm0 = Vector3(cos(ang0), sin(ang0), 0.0).normalized()
			var norm1 = Vector3(cos(ang1), sin(ang1), 0.0).normalized()
			
			# Pass per-structure seed via COLOR.r
			var vert_color = Color(seed_val, 0.0, 0.0, 1.0)
			
			# Vertex 0 (p0_left)
			surf_tool.set_color(vert_color)
			surf_tool.set_normal(norm0)
			surf_tool.set_uv(Vector2(u0 * 6.0, 0.0))
			surf_tool.add_vertex(p0_left)
			
			# Vertex 1 (p0_right)
			surf_tool.set_color(vert_color)
			surf_tool.set_normal(norm0)
			surf_tool.set_uv(Vector2(u0 * 6.0, 1.0))
			surf_tool.add_vertex(p0_right)
			
			# Vertex 2 (p1_left)
			surf_tool.set_color(vert_color)
			surf_tool.set_normal(norm1)
			surf_tool.set_uv(Vector2(u1 * 6.0, 0.0))
			surf_tool.add_vertex(p1_left)
			
			# Vertex 3 (p1_right)
			surf_tool.set_color(vert_color)
			surf_tool.set_normal(norm1)
			surf_tool.set_uv(Vector2(u1 * 6.0, 1.0))
			surf_tool.add_vertex(p1_right)
			
			# Indices
			var base_idx = current_quad_idx * 4
			surf_tool.add_index(base_idx)
			surf_tool.add_index(base_idx + 1)
			surf_tool.add_index(base_idx + 2)
			
			surf_tool.add_index(base_idx + 1)
			surf_tool.add_index(base_idx + 3)
			surf_tool.add_index(base_idx + 2)
			
			current_quad_idx += 1
			total_triangle_count += 2
			
		mi.mesh = surf_tool.commit()

# ==============================================================================
# PRESETS
# ==============================================================================

func _apply_preset_structure() -> void:
	# Emphasizes faceted geometry & dark body language with low energy
	slider_ribbon_width.value = 2.4
	slider_width_var.value = 0.65
	slider_taper.value = 0.4
	slider_struct_frag.value = 0.95
	slider_facet_amount.value = 0.65
	slider_body_visibility.value = 0.95
	slider_edge_irregularity.value = 0.55
	
	slider_core_width.value = 0.04
	slider_core_intensity.value = 4.0
	slider_halo_width.value = 0.35
	slider_halo_intensity.value = 1.4
	slider_edge_activity.value = 1.0
	slider_energy_seg_len.value = 1.4
	slider_energy_speed.value = 2.0
	slider_core_localization.value = 1.2
	slider_near_boost.value = 1.2
	slider_fresnel_boost.value = 0.9
	slider_vein_strength.value = 0.5
	_sync_all_to_shader()

func _apply_preset_flow() -> void: # Primary Candidate (Preserves Frozen Spatial Baseline)
	# Preserved Spatial Baseline
	slider_curvature_amount.value = 1.75
	slider_horiz_curvature.value = 1.70
	slider_vert_curvature.value = 0.30
	slider_curve_freq.value = 2.40
	slider_torsion.value = 1.35
	slider_asymmetry.value = 1.00
	slider_corridor_radius.value = 7.00
	slider_structure_count.value = 10
	slider_flow_speed.value = 2.40
	slider_depth_length.value = 85.0
	
	# Fractured Structure Language
	slider_ribbon_width.value = 2.00
	slider_width_var.value = 0.55
	slider_taper.value = 0.35
	slider_struct_frag.value = 0.90
	slider_facet_amount.value = 0.50
	slider_body_visibility.value = 0.85
	slider_edge_irregularity.value = 0.45
	
	# Energy Language
	slider_core_width.value = 0.05
	slider_core_intensity.value = 10.5
	slider_halo_width.value = 0.41
	slider_halo_intensity.value = 2.40
	slider_edge_activity.value = 1.25
	slider_energy_seg_len.value = 1.20
	slider_energy_speed.value = 2.80
	slider_core_localization.value = 1.40
	slider_near_boost.value = 1.80
	slider_fresnel_boost.value = 1.20
	slider_vein_strength.value = 0.85
	_sync_all_to_shader()

func _apply_preset_meltdown() -> void: # High-energy aggressive state
	slider_ribbon_width.value = 2.60
	slider_width_var.value = 0.80
	slider_taper.value = 0.20
	slider_struct_frag.value = 1.20
	slider_facet_amount.value = 0.75
	slider_body_visibility.value = 0.70
	slider_edge_irregularity.value = 0.70
	
	slider_core_width.value = 0.07
	slider_core_intensity.value = 22.0
	slider_halo_width.value = 0.55
	slider_halo_intensity.value = 4.80
	slider_edge_activity.value = 1.80
	slider_energy_seg_len.value = 0.90
	slider_energy_speed.value = 4.20
	slider_core_localization.value = 1.80
	slider_near_boost.value = 3.20
	slider_fresnel_boost.value = 2.00
	slider_vein_strength.value = 1.60
	_sync_all_to_shader()

func _sync_all_to_shader() -> void:
	_set_shader_param("body_visibility", slider_body_visibility.value)
	_set_shader_param("core_width", slider_core_width.value)
	_set_shader_param("core_intensity", slider_core_intensity.value)
	_set_shader_param("halo_width", slider_halo_width.value)
	_set_shader_param("halo_intensity", slider_halo_intensity.value)
	_set_shader_param("edge_activity", slider_edge_activity.value)
	_set_shader_param("energy_segment_length", slider_energy_seg_len.value)
	_set_shader_param("energy_travel_speed", slider_energy_speed.value)
	_set_shader_param("core_localization", slider_core_localization.value)
	_set_shader_param("near_boost", slider_near_boost.value)
	_set_shader_param("fresnel_boost", slider_fresnel_boost.value)
	_set_shader_param("vein_strength", slider_vein_strength.value)
	_set_shader_param("core_color", picker_core.color)
	_set_shader_param("energy_color_a", picker_energy_a.color)
	_set_shader_param("energy_color_b", picker_energy_b.color)
	_rebuild_structure_geometry()
	_update_profile_export()

func _update_profile_export() -> void:
	if not profile_text_edit:
		return
	var lines: Array[String] = []
	lines.append("STAGE3_FRACTURED_ENERGY_PROFILE")
	lines.append("StructureCount=%d" % int(slider_structure_count.value))
	lines.append("FlowSpeed=%.2f" % slider_flow_speed.value)
	lines.append("DepthLength=%.1f" % slider_depth_length.value)
	lines.append("")
	lines.append("CurvatureAmount=%.2f" % slider_curvature_amount.value)
	lines.append("HorizontalCurvature=%.2f" % slider_horiz_curvature.value)
	lines.append("VerticalCurvature=%.2f" % slider_vert_curvature.value)
	lines.append("CurveFrequency=%.2f" % slider_curve_freq.value)
	lines.append("Torsion=%.2f" % slider_torsion.value)
	lines.append("Asymmetry=%.2f" % slider_asymmetry.value)
	lines.append("CorridorRadius=%.2f" % slider_corridor_radius.value)
	lines.append("")
	lines.append("RibbonWidth=%.2f" % slider_ribbon_width.value)
	lines.append("WidthVariation=%.2f" % slider_width_var.value)
	lines.append("Taper=%.2f" % slider_taper.value)
	lines.append("StructuralFragmentation=%.2f" % slider_struct_frag.value)
	lines.append("FacetAmount=%.2f" % slider_facet_amount.value)
	lines.append("BodyVisibility=%.2f" % slider_body_visibility.value)
	lines.append("EdgeIrregularity=%.2f" % slider_edge_irregularity.value)
	lines.append("")
	lines.append("CoreWidth=%.2f" % slider_core_width.value)
	lines.append("CoreIntensity=%.1f" % slider_core_intensity.value)
	lines.append("HaloWidth=%.2f" % slider_halo_width.value)
	lines.append("HaloIntensity=%.2f" % slider_halo_intensity.value)
	lines.append("EdgeActivity=%.2f" % slider_edge_activity.value)
	lines.append("EnergySegmentLength=%.2f" % slider_energy_seg_len.value)
	lines.append("EnergyTravelSpeed=%.2f" % slider_energy_speed.value)
	lines.append("CoreLocalization=%.2f" % slider_core_localization.value)
	lines.append("NearBoost=%.2f" % slider_near_boost.value)
	lines.append("FresnelBoost=%.2f" % slider_fresnel_boost.value)
	lines.append("VeinStrength=%.2f" % slider_vein_strength.value)
	lines.append("")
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
