extends Control
class_name Stage3WarpFlowLab

# ==============================================================================
# STAGE 3 VISUAL LAB I - CURVED WARP FLOW FOUNDATION
# ==============================================================================

@onready var warp_far_rect: ColorRect = $WarpFarRect
@onready var warp_near_rect: ColorRect = $WarpNearRect
@onready var destination_rect: ColorRect = $DestinationContainer/PlanetRect
@onready var destination_container: Control = $DestinationContainer
@onready var readability_layer: Control = $ReadabilityLayer
@onready var curve_guide_layer: Control = $CurveGuideLayer
@onready var debug_label: Label = $UI/Panel/VBox/DebugLabel
@onready var profile_text_edit: TextEdit = $UI/Panel/VBox/ProfileText

# Flow & Depth Controls
@onready var slider_flow_speed: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderFlowSpeed
@onready var val_flow_speed: Label = $UI/Panel/VBox/Scroll/Grid/ValFlowSpeed
@onready var slider_depth_range: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderDepthRange
@onready var val_depth_range: Label = $UI/Panel/VBox/Scroll/Grid/ValDepthRange
@onready var slider_layer_slices: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderLayerSlices
@onready var val_layer_slices: Label = $UI/Panel/VBox/Scroll/Grid/ValLayerSlices

# Curvature & Torsion Controls
@onready var slider_curvature_amount: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderCurvatureAmount
@onready var val_curvature_amount: Label = $UI/Panel/VBox/Scroll/Grid/ValCurvatureAmount
@onready var slider_curvature_speed: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderCurvatureSpeed
@onready var val_curvature_speed: Label = $UI/Panel/VBox/Scroll/Grid/ValCurvatureSpeed
@onready var slider_curve_scale: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderCurveScale
@onready var val_curve_scale: Label = $UI/Panel/VBox/Scroll/Grid/ValCurveScale
@onready var slider_horiz_curvature: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderHorizCurvature
@onready var val_horiz_curvature: Label = $UI/Panel/VBox/Scroll/Grid/ValHorizCurvature
@onready var slider_vert_curvature: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderVertCurvature
@onready var val_vert_curvature: Label = $UI/Panel/VBox/Scroll/Grid/ValVertCurvature
@onready var slider_torsion: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderTorsion
@onready var val_torsion: Label = $UI/Panel/VBox/Scroll/Grid/ValTorsion

# Structural Character Controls
@onready var slider_density: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderDensity
@onready var val_density: Label = $UI/Panel/VBox/Scroll/Grid/ValDensity
@onready var slider_structure_scale: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderStructureScale
@onready var val_structure_scale: Label = $UI/Panel/VBox/Scroll/Grid/ValStructureScale
@onready var slider_ribbon_width: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderRibbonWidth
@onready var val_ribbon_width: Label = $UI/Panel/VBox/Scroll/Grid/ValRibbonWidth
@onready var slider_fragmentation: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderFragmentation
@onready var val_fragmentation: Label = $UI/Panel/VBox/Scroll/Grid/ValFragmentation
@onready var slider_faceting: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderFaceting
@onready var val_faceting: Label = $UI/Panel/VBox/Scroll/Grid/ValFaceting
@onready var slider_tunnel_radius: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderTunnelRadius
@onready var val_tunnel_radius: Label = $UI/Panel/VBox/Scroll/Grid/ValTunnelRadius
@onready var slider_tunnel_asymmetry: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderTunnelAsymmetry
@onready var val_tunnel_asymmetry: Label = $UI/Panel/VBox/Scroll/Grid/ValTunnelAsymmetry

# Readability & Retina Ring Controls
@onready var slider_calm_radius: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderCalmRadius
@onready var val_calm_radius: Label = $UI/Panel/VBox/Scroll/Grid/ValCalmRadius
@onready var slider_calm_softness: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderCalmSoftness
@onready var val_calm_softness: Label = $UI/Panel/VBox/Scroll/Grid/ValCalmSoftness
@onready var slider_peripheral: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderPeripheral
@onready var val_peripheral: Label = $UI/Panel/VBox/Scroll/Grid/ValPeripheral
@onready var slider_emission: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderEmission
@onready var val_emission: Label = $UI/Panel/VBox/Scroll/Grid/ValEmission
@onready var slider_master: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderMaster
@onready var val_master: Label = $UI/Panel/VBox/Scroll/Grid/ValMaster
@onready var slider_bias: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderBias
@onready var val_bias: Label = $UI/Panel/VBox/Scroll/Grid/ValBias

# Color Controls
@onready var picker_dark: ColorPickerButton = $UI/Panel/VBox/Scroll/Grid/PickerDark
@onready var val_dark: Label = $UI/Panel/VBox/Scroll/Grid/ValDark
@onready var picker_energy_a: ColorPickerButton = $UI/Panel/VBox/Scroll/Grid/PickerEnergyA
@onready var val_energy_a: Label = $UI/Panel/VBox/Scroll/Grid/ValEnergyA
@onready var picker_energy_b: ColorPickerButton = $UI/Panel/VBox/Scroll/Grid/PickerEnergyB
@onready var val_energy_b: Label = $UI/Panel/VBox/Scroll/Grid/ValEnergyB
@onready var picker_hot_core: ColorPickerButton = $UI/Panel/VBox/Scroll/Grid/PickerHotCore
@onready var val_hot_core: Label = $UI/Panel/VBox/Scroll/Grid/ValHotCore

# Destination Controls
@onready var check_dest_visible: CheckBox = $UI/Panel/VBox/Scroll/Grid/CheckDestVisible
@onready var slider_dest_x: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderDestX
@onready var val_dest_x: Label = $UI/Panel/VBox/Scroll/Grid/ValDestX
@onready var slider_dest_y: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderDestY
@onready var val_dest_y: Label = $UI/Panel/VBox/Scroll/Grid/ValDestY
@onready var slider_dest_scale: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderDestScale
@onready var val_dest_scale: Label = $UI/Panel/VBox/Scroll/Grid/ValDestScale

# Lab Diagnostics & Actions
@onready var check_readability: CheckBox = $UI/Panel/VBox/Scroll/Grid/CheckReadability
@onready var check_curve_guide: CheckBox = $UI/Panel/VBox/Scroll/Grid/CheckCurveGuide
@onready var btn_pause: Button = $UI/Panel/VBox/ActionRow1/BtnPause
@onready var btn_reset: Button = $UI/Panel/VBox/ActionRow1/BtnReset
@onready var btn_preset_calm: Button = $UI/Panel/VBox/ActionRow2/BtnPresetCalm
@onready var btn_preset_flow: Button = $UI/Panel/VBox/ActionRow2/BtnPresetFlow
@onready var btn_preset_violent: Button = $UI/Panel/VBox/ActionRow2/BtnPresetViolent
@onready var btn_copy_profile: Button = $UI/Panel/VBox/ActionRow2/BtnCopyProfile

var far_mat: ShaderMaterial
var near_mat: ShaderMaterial
var dest_mat: ShaderMaterial

var is_paused: bool = false
var elapsed_time: float = 0.0

func _ready() -> void:
	if warp_far_rect and warp_far_rect.material is ShaderMaterial:
		far_mat = warp_far_rect.material as ShaderMaterial
	if warp_near_rect and warp_near_rect.material is ShaderMaterial:
		near_mat = warp_near_rect.material as ShaderMaterial
	if destination_rect and destination_rect.material is ShaderMaterial:
		dest_mat = destination_rect.material as ShaderMaterial
	
	_connect_controls()
	_apply_all_to_shaders()
	_update_destination_transform()
	_update_profile_export()

func _connect_controls() -> void:
	# Flow & Depth
	slider_flow_speed.value_changed.connect(func(v): val_flow_speed.text = "%.2f" % v; _set_param("flow_speed", v); _update_profile_export())
	slider_depth_range.value_changed.connect(func(v): val_depth_range.text = "%.1f" % v; _set_param("depth_range", v); _update_profile_export())
	slider_layer_slices.value_changed.connect(func(v): val_layer_slices.text = "%d" % int(v); _set_param("layer_slices", int(v)); _update_profile_export())
	
	# Curvature & Torsion
	slider_curvature_amount.value_changed.connect(func(v): val_curvature_amount.text = "%.2f" % v; _set_param("curvature_amount", v); _queue_guide_redraw(); _update_profile_export())
	slider_curvature_speed.value_changed.connect(func(v): val_curvature_speed.text = "%.2f" % v; _set_param("curvature_speed", v); _update_profile_export())
	slider_curve_scale.value_changed.connect(func(v): val_curve_scale.text = "%.2f" % v; _set_param("curve_scale", v); _queue_guide_redraw(); _update_profile_export())
	slider_horiz_curvature.value_changed.connect(func(v): val_horiz_curvature.text = "%.2f" % v; _set_param("horizontal_curvature", v); _queue_guide_redraw(); _update_profile_export())
	slider_vert_curvature.value_changed.connect(func(v): val_vert_curvature.text = "%.2f" % v; _set_param("vertical_curvature", v); _queue_guide_redraw(); _update_profile_export())
	slider_torsion.value_changed.connect(func(v): val_torsion.text = "%.2f" % v; _set_param("torsion", v); _update_profile_export())
	
	# Structural Character
	slider_density.value_changed.connect(func(v): val_density.text = "%.2f" % v; _set_param("structure_density", v); _update_profile_export())
	slider_structure_scale.value_changed.connect(func(v): val_structure_scale.text = "%.2f" % v; _set_param("structure_scale", v); _update_profile_export())
	slider_ribbon_width.value_changed.connect(func(v): val_ribbon_width.text = "%.2f" % v; _set_param("ribbon_width", v); _update_profile_export())
	slider_fragmentation.value_changed.connect(func(v): val_fragmentation.text = "%.2f" % v; _set_param("fragmentation", v); _update_profile_export())
	slider_faceting.value_changed.connect(func(v): val_faceting.text = "%.2f" % v; _set_param("faceting", v); _update_profile_export())
	slider_tunnel_radius.value_changed.connect(func(v): val_tunnel_radius.text = "%.2f" % v; _set_param("tunnel_radius", v); _update_profile_export())
	slider_tunnel_asymmetry.value_changed.connect(func(v): val_tunnel_asymmetry.text = "%.2f" % v; _set_param("tunnel_asymmetry", v); _update_profile_export())
	
	# Readability & Retina Ring
	slider_calm_radius.value_changed.connect(func(v): val_calm_radius.text = "%.2f" % v; _set_param("calm_radius", v); _update_profile_export())
	slider_calm_softness.value_changed.connect(func(v): val_calm_softness.text = "%.2f" % v; _set_param("calm_softness", v); _update_profile_export())
	slider_peripheral.value_changed.connect(func(v): val_peripheral.text = "%.2f" % v; _set_param("peripheral_intensity", v); _update_profile_export())
	slider_emission.value_changed.connect(func(v): val_emission.text = "%.2f" % v; _set_param("emission", v); _update_profile_export())
	slider_master.value_changed.connect(func(v): val_master.text = "%.2f" % v; _set_param("master_intensity", v); _update_profile_export())
	slider_bias.value_changed.connect(func(v): val_bias.text = "%.2f" % v; _set_param("energy_bias", v); _update_profile_export())
	
	# Colors
	picker_dark.color_changed.connect(func(c): val_dark.text = c.to_html(false); _set_param("base_dark_color", c); _update_profile_export())
	picker_energy_a.color_changed.connect(func(c): val_energy_a.text = c.to_html(false); _set_param("energy_color_a", c); _update_profile_export())
	picker_energy_b.color_changed.connect(func(c): val_energy_b.text = c.to_html(false); _set_param("energy_color_b", c); _update_profile_export())
	picker_hot_core.color_changed.connect(func(c): val_hot_core.text = c.to_html(false); _set_param("hot_core_color", c); _update_profile_export())
	
	# Destination
	check_dest_visible.toggled.connect(func(b): destination_container.visible = b; _update_profile_export())
	slider_dest_x.value_changed.connect(func(v): val_dest_x.text = "%d" % int(v); _update_destination_transform())
	slider_dest_y.value_changed.connect(func(v): val_dest_y.text = "%d" % int(v); _update_destination_transform())
	slider_dest_scale.value_changed.connect(func(v): val_dest_scale.text = "%.2f" % v; _update_destination_transform())
	
	# Lab Actions
	check_readability.toggled.connect(func(b): readability_layer.visible = b)
	check_curve_guide.toggled.connect(func(b): curve_guide_layer.visible = b; _queue_guide_redraw())
	
	btn_pause.pressed.connect(_toggle_pause)
	btn_reset.pressed.connect(_reset_defaults)
	btn_preset_calm.pressed.connect(_apply_preset_calm)
	btn_preset_flow.pressed.connect(_apply_preset_flow)
	btn_preset_violent.pressed.connect(_apply_preset_violent)
	btn_copy_profile.pressed.connect(_copy_profile_to_clipboard)

func _process(delta: float) -> void:
	if not is_paused:
		elapsed_time += delta
		_set_param("u_time", elapsed_time)
		if dest_mat:
			dest_mat.set_shader_parameter("u_time", elapsed_time)
		if curve_guide_layer and curve_guide_layer.visible:
			curve_guide_layer.queue_redraw()
	
	_update_debug_text()

func _update_debug_text() -> void:
	if debug_label:
		debug_label.text = "STAGE 3 WARP FLOW LAB I\nTime: %.2fs | FPS: %d | Slices: %d\nCurvature: (%.2f, %.2f) | Torsion: %.2f" % [
			elapsed_time,
			Engine.get_frames_per_second(),
			int(slider_layer_slices.value),
			slider_horiz_curvature.value,
			slider_vert_curvature.value,
			slider_torsion.value
		]

func _set_param(param_name: String, val: Variant) -> void:
	if far_mat:
		far_mat.set_shader_parameter(param_name, val)
	if near_mat:
		near_mat.set_shader_parameter(param_name, val)

func _update_destination_transform() -> void:
	if not destination_rect:
		return
	var center = get_viewport_rect().size * 0.5
	var base_size = Vector2(400, 400)
	var s = slider_dest_scale.value
	var dest_size = base_size * s
	var dest_pos = center + Vector2(slider_dest_x.value, slider_dest_y.value) - dest_size * 0.5
	destination_rect.size = dest_size
	destination_rect.position = dest_pos

func _toggle_pause() -> void:
	is_paused = not is_paused
	btn_pause.text = "Resume" if is_paused else "Pause"

func _reset_defaults() -> void:
	_apply_preset_flow()

func _apply_preset_calm() -> void:
	slider_flow_speed.value = 1.0
	slider_curvature_amount.value = 0.6
	slider_curvature_speed.value = 0.5
	slider_horiz_curvature.value = 0.5
	slider_vert_curvature.value = -0.2
	slider_torsion.value = 0.4
	slider_density.value = 0.9
	slider_structure_scale.value = 2.0
	slider_ribbon_width.value = 0.35
	slider_fragmentation.value = 0.5
	slider_faceting.value = 0.4
	slider_calm_radius.value = 0.55
	slider_calm_softness.value = 0.6
	slider_peripheral.value = 1.3
	slider_emission.value = 2.0
	slider_master.value = 1.0
	_apply_all_to_shaders()

func _apply_preset_flow() -> void: # Standard Candidate
	slider_flow_speed.value = 1.6
	slider_depth_range.value = 45.0
	slider_layer_slices.value = 24
	slider_curvature_amount.value = 1.0
	slider_curvature_speed.value = 0.8
	slider_curve_scale.value = 1.2
	slider_horiz_curvature.value = 0.8
	slider_vert_curvature.value = -0.4
	slider_torsion.value = 0.75
	slider_density.value = 1.2
	slider_structure_scale.value = 2.4
	slider_ribbon_width.value = 0.45
	slider_fragmentation.value = 0.85
	slider_faceting.value = 0.65
	slider_tunnel_radius.value = 2.2
	slider_tunnel_asymmetry.value = 0.45
	slider_calm_radius.value = 0.42
	slider_calm_softness.value = 0.45
	slider_peripheral.value = 1.6
	slider_emission.value = 2.8
	slider_master.value = 1.15
	slider_bias.value = 0.0
	_apply_all_to_shaders()

func _apply_preset_violent() -> void:
	slider_flow_speed.value = 2.8
	slider_curvature_amount.value = 1.8
	slider_curvature_speed.value = 1.4
	slider_horiz_curvature.value = 1.4
	slider_vert_curvature.value = -0.9
	slider_torsion.value = 1.6
	slider_density.value = 1.8
	slider_structure_scale.value = 3.6
	slider_ribbon_width.value = 0.6
	slider_fragmentation.value = 1.4
	slider_faceting.value = 0.85
	slider_calm_radius.value = 0.35
	slider_calm_softness.value = 0.35
	slider_peripheral.value = 2.2
	slider_emission.value = 4.2
	slider_master.value = 1.4
	_apply_all_to_shaders()

func _apply_all_to_shaders() -> void:
	_set_param("flow_speed", slider_flow_speed.value)
	_set_param("depth_range", slider_depth_range.value)
	_set_param("layer_slices", int(slider_layer_slices.value))
	_set_param("curvature_amount", slider_curvature_amount.value)
	_set_param("curvature_speed", slider_curvature_speed.value)
	_set_param("curve_scale", slider_curve_scale.value)
	_set_param("horizontal_curvature", slider_horiz_curvature.value)
	_set_param("vertical_curvature", slider_vert_curvature.value)
	_set_param("torsion", slider_torsion.value)
	_set_param("structure_density", slider_density.value)
	_set_param("structure_scale", slider_structure_scale.value)
	_set_param("ribbon_width", slider_ribbon_width.value)
	_set_param("fragmentation", slider_fragmentation.value)
	_set_param("faceting", slider_faceting.value)
	_set_param("tunnel_radius", slider_tunnel_radius.value)
	_set_param("tunnel_asymmetry", slider_tunnel_asymmetry.value)
	_set_param("calm_radius", slider_calm_radius.value)
	_set_param("calm_softness", slider_calm_softness.value)
	_set_param("peripheral_intensity", slider_peripheral.value)
	_set_param("emission", slider_emission.value)
	_set_param("master_intensity", slider_master.value)
	_set_param("energy_bias", slider_bias.value)
	_set_param("base_dark_color", picker_dark.color)
	_set_param("energy_color_a", picker_energy_a.color)
	_set_param("energy_color_b", picker_energy_b.color)
	_set_param("hot_core_color", picker_hot_core.color)
	
	if far_mat:
		far_mat.set_shader_parameter("slice_depth_min", 0.5)
		far_mat.set_shader_parameter("slice_depth_max", 1.0)
	if near_mat:
		near_mat.set_shader_parameter("slice_depth_min", 0.0)
		near_mat.set_shader_parameter("slice_depth_max", 0.5)
		
	_update_profile_export()

func _update_profile_export() -> void:
	if not profile_text_edit:
		return
	var lines: Array[String] = []
	lines.append("STAGE3_WARP_PROFILE")
	lines.append("FlowSpeed=%.2f" % slider_flow_speed.value)
	lines.append("DepthRange=%.1f" % slider_depth_range.value)
	lines.append("Density=%.2f" % slider_density.value)
	lines.append("LayerSlices=%d" % int(slider_layer_slices.value))
	lines.append("StructureScale=%.2f" % slider_structure_scale.value)
	lines.append("RibbonWidth=%.2f" % slider_ribbon_width.value)
	lines.append("Fragmentation=%.2f" % slider_fragmentation.value)
	lines.append("Faceting=%.2f" % slider_faceting.value)
	lines.append("TunnelRadius=%.2f" % slider_tunnel_radius.value)
	lines.append("TunnelAsymmetry=%.2f" % slider_tunnel_asymmetry.value)
	lines.append("CurvatureAmount=%.2f" % slider_curvature_amount.value)
	lines.append("CurvatureSpeed=%.2f" % slider_curvature_speed.value)
	lines.append("CurveScale=%.2f" % slider_curve_scale.value)
	lines.append("HorizontalCurvature=%.2f" % slider_horiz_curvature.value)
	lines.append("VerticalCurvature=%.2f" % slider_vert_curvature.value)
	lines.append("Torsion=%.2f" % slider_torsion.value)
	lines.append("CalmRadius=%.2f" % slider_calm_radius.value)
	lines.append("CalmSoftness=%.2f" % slider_calm_softness.value)
	lines.append("PeripheralIntensity=%.2f" % slider_peripheral.value)
	lines.append("Emission=%.2f" % slider_emission.value)
	lines.append("MasterIntensity=%.2f" % slider_master.value)
	lines.append("EnergyBias=%.2f" % slider_bias.value)
	lines.append("BaseDark=#%s" % picker_dark.color.to_html(false))
	lines.append("EnergyA=#%s" % picker_energy_a.color.to_html(false))
	lines.append("EnergyB=#%s" % picker_energy_b.color.to_html(false))
	lines.append("HotCore=#%s" % picker_hot_core.color.to_html(false))
	
	profile_text_edit.text = "\n".join(lines)

func _copy_profile_to_clipboard() -> void:
	if profile_text_edit:
		DisplayServer.clipboard_set(profile_text_edit.text)
		btn_copy_profile.text = "COPIED!"
		get_tree().create_timer(1.2).timeout.connect(func():
			if btn_copy_profile:
				btn_copy_profile.text = "COPY PROFILE"
		)

func _queue_guide_redraw() -> void:
	if curve_guide_layer and curve_guide_layer.visible:
		curve_guide_layer.queue_redraw()
