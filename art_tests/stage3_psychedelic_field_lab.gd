extends Node3D
class_name Stage3PsychedelicFieldLab

# ==============================================================================
# STAGE 3 VISUAL LAB V - TRANSLUCENT PSYCHEDELIC ENERGY FIELD
# Large-Scale Deep-Space Psychedelic Masses Behind 3D Corridor & Flow Particles
# ==============================================================================

@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var camera: Camera3D = $Camera3D
@onready var structures_root: Node3D = $StructuresRoot
@onready var destination_mesh: MeshInstance3D = $DestinationPlanet
@onready var particles_multimesh_instance: MultiMeshInstance3D = $FlowParticles
@onready var readability_layer: Control = $ReadabilityLayer
@onready var debug_label: Label = $UI/Panel/VBox/DebugLabel
@onready var profile_text_edit: TextEdit = $UI/Panel/VBox/ProfileText

# --- 1. PSYCHEDELIC BACKGROUND FIELD CONTROLS ---
@onready var check_field_enabled: CheckBox = $UI/Panel/VBox/Scroll/Grid/CheckFieldEnabled
@onready var val_field_enabled: Label = $UI/Panel/VBox/Scroll/Grid/ValFieldEnabled
@onready var slider_bg_opacity: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderBgOpacity
@onready var val_bg_opacity: Label = $UI/Panel/VBox/Scroll/Grid/ValBgOpacity
@onready var slider_pocket_strength: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderPocketStrength
@onready var val_pocket_strength: Label = $UI/Panel/VBox/Scroll/Grid/ValPocketStrength
@onready var slider_large_scale: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderLargeScale
@onready var val_large_scale: Label = $UI/Panel/VBox/Scroll/Grid/ValLargeScale
@onready var slider_medium_scale: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderMediumScale
@onready var val_medium_scale: Label = $UI/Panel/VBox/Scroll/Grid/ValMediumScale
@onready var slider_field_drift: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderFieldDrift
@onready var val_field_drift: Label = $UI/Panel/VBox/Scroll/Grid/ValFieldDrift
@onready var slider_def_speed: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderDefSpeed
@onready var val_def_speed: Label = $UI/Panel/VBox/Scroll/Grid/ValDefSpeed
@onready var slider_def_amount: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderDefAmount
@onready var val_def_amount: Label = $UI/Panel/VBox/Scroll/Grid/ValDefAmount
@onready var slider_depth_parallax: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderDepthParallax
@onready var val_depth_parallax: Label = $UI/Panel/VBox/Scroll/Grid/ValDepthParallax
@onready var slider_curve_influence: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderCurveInfluence
@onready var val_curve_influence: Label = $UI/Panel/VBox/Scroll/Grid/ValCurveInfluence
@onready var slider_color_sat: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderColorSat
@onready var val_color_sat: Label = $UI/Panel/VBox/Scroll/Grid/ValColorSat
@onready var slider_field_brightness: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderFieldBrightness
@onready var val_field_brightness: Label = $UI/Panel/VBox/Scroll/Grid/ValFieldBrightness
@onready var slider_hdr_accent: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderHdrAccent
@onready var val_hdr_accent: Label = $UI/Panel/VBox/Scroll/Grid/ValHdrAccent
@onready var slider_color_phase_speed: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderColorPhaseSpeed
@onready var val_color_phase_speed: Label = $UI/Panel/VBox/Scroll/Grid/ValColorPhaseSpeed
@onready var slider_layer_separation: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderLayerSeparation
@onready var val_layer_separation: Label = $UI/Panel/VBox/Scroll/Grid/ValLayerSeparation

# Field Colors
@onready var picker_deep_base: ColorPickerButton = $UI/Panel/VBox/Scroll/Grid/PickerDeepBase
@onready var val_deep_base: Label = $UI/Panel/VBox/Scroll/Grid/ValDeepBase
@onready var picker_violet: ColorPickerButton = $UI/Panel/VBox/Scroll/Grid/PickerViolet
@onready var val_violet: Label = $UI/Panel/VBox/Scroll/Grid/ValViolet
@onready var picker_magenta: ColorPickerButton = $UI/Panel/VBox/Scroll/Grid/PickerMagenta
@onready var val_magenta: Label = $UI/Panel/VBox/Scroll/Grid/ValMagenta
@onready var picker_blue: ColorPickerButton = $UI/Panel/VBox/Scroll/Grid/PickerBlue
@onready var val_blue: Label = $UI/Panel/VBox/Scroll/Grid/ValBlue
@onready var picker_cyan_accent: ColorPickerButton = $UI/Panel/VBox/Scroll/Grid/PickerCyanAccent
@onready var val_cyan_accent: Label = $UI/Panel/VBox/Scroll/Grid/ValCyanAccent

# --- 2. SPATIAL FOUNDATION (METAL BASELINE 01) ---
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

# --- 3. STRUCTURE LANGUAGE (METAL BASELINE 01) ---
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

# --- 4. ENERGY LANGUAGE (METAL BASELINE 01) ---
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

# Structure Colors
@onready var picker_core: ColorPickerButton = $UI/Panel/VBox/Scroll/Grid/PickerCore
@onready var val_core: Label = $UI/Panel/VBox/Scroll/Grid/ValCore
@onready var picker_energy_a: ColorPickerButton = $UI/Panel/VBox/Scroll/Grid/PickerEnergyA
@onready var val_energy_a: Label = $UI/Panel/VBox/Scroll/Grid/ValEnergyA
@onready var picker_energy_b: ColorPickerButton = $UI/Panel/VBox/Scroll/Grid/PickerEnergyB
@onready var val_energy_b: Label = $UI/Panel/VBox/Scroll/Grid/ValEnergyB

# --- 5. FLOW PARTICLES CONTROLS ---
@onready var check_particle_enabled: CheckBox = $UI/Panel/VBox/Scroll/Grid/CheckParticleEnabled
@onready var val_particle_enabled: Label = $UI/Panel/VBox/Scroll/Grid/ValParticleEnabled
@onready var slider_particle_count: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderParticleCount
@onready var val_particle_count: Label = $UI/Panel/VBox/Scroll/Grid/ValParticleCount
@onready var slider_particle_speed: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderParticleSpeed
@onready var val_particle_speed: Label = $UI/Panel/VBox/Scroll/Grid/ValParticleSpeed
@onready var slider_depth_accel: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderDepthAccel
@onready var val_depth_accel: Label = $UI/Panel/VBox/Scroll/Grid/ValDepthAccel
@onready var slider_curve_adherence: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderCurveAdherence
@onready var val_curve_adherence: Label = $UI/Panel/VBox/Scroll/Grid/ValCurveAdherence
@onready var slider_flow_spread: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderFlowSpread
@onready var val_flow_spread: Label = $UI/Panel/VBox/Scroll/Grid/ValFlowSpread
@onready var slider_drift: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderDrift
@onready var val_drift: Label = $UI/Panel/VBox/Scroll/Grid/ValDrift
@onready var slider_far_size: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderFarSize
@onready var val_far_size: Label = $UI/Panel/VBox/Scroll/Grid/ValFarSize
@onready var slider_near_length: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderNearLength
@onready var val_near_length: Label = $UI/Panel/VBox/Scroll/Grid/ValNearLength
@onready var slider_filament_width: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderFilamentWidth
@onready var val_filament_width: Label = $UI/Panel/VBox/Scroll/Grid/ValFilamentWidth
@onready var slider_particle_intensity: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderParticleIntensity
@onready var val_particle_intensity: Label = $UI/Panel/VBox/Scroll/Grid/ValParticleIntensity
@onready var slider_near_particle_boost: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderNearParticleBoost
@onready var val_near_particle_boost: Label = $UI/Panel/VBox/Scroll/Grid/ValNearPartBoost

# Particle Colors
@onready var picker_part_a: ColorPickerButton = $UI/Panel/VBox/Scroll/Grid/PickerPartA
@onready var val_part_a: Label = $UI/Panel/VBox/Scroll/Grid/ValPartA
@onready var picker_part_b: ColorPickerButton = $UI/Panel/VBox/Scroll/Grid/PickerPartB
@onready var val_part_b: Label = $UI/Panel/VBox/Scroll/Grid/ValPartB
@onready var picker_part_accent: ColorPickerButton = $UI/Panel/VBox/Scroll/Grid/PickerPartAccent
@onready var val_part_accent: Label = $UI/Panel/VBox/Scroll/Grid/ValPartAccent

# --- 6. DESTINATION PLANET ---
@onready var check_dest_visible: CheckBox = $UI/Panel/VBox/Scroll/Grid/CheckDestVisible
@onready var slider_dest_x: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderDestX
@onready var val_dest_x: Label = $UI/Panel/VBox/Scroll/Grid/ValDestX
@onready var slider_dest_y: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderDestY
@onready var val_dest_y: Label = $UI/Panel/VBox/Scroll/Grid/ValDestY
@onready var slider_dest_z: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderDestZ
@onready var val_dest_z: Label = $UI/Panel/VBox/Scroll/Grid/ValDestZ
@onready var slider_dest_scale: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderDestScale
@onready var val_dest_scale: Label = $UI/Panel/VBox/Scroll/Grid/ValDestScale

# --- 7. DIAGNOSTICS & PRESETS ---
@onready var opt_diag_mode: OptionButton = $UI/Panel/VBox/Scroll/Grid/OptDiagMode
@onready var val_diag_mode: Label = $UI/Panel/VBox/Scroll/Grid/ValDiagMode
@onready var check_readability: CheckBox = $UI/Panel/VBox/Scroll/Grid/CheckReadability
@onready var btn_pause: Button = $UI/Panel/VBox/ActionRow1/BtnPause
@onready var btn_reset: Button = $UI/Panel/VBox/ActionRow1/BtnReset
@onready var btn_preset_veil: Button = $UI/Panel/VBox/ActionRow2/BtnPresetVeil
@onready var btn_preset_psychedelic: Button = $UI/Panel/VBox/ActionRow2/BtnPresetPsychedelic
@onready var btn_preset_minter: Button = $UI/Panel/VBox/ActionRow2/BtnPresetMinter
@onready var btn_copy_profile: Button = $UI/Panel/VBox/ActionRow2/BtnCopyProfile

var sky_material: ShaderMaterial
var structure_material: ShaderMaterial
var particle_material: ShaderMaterial
var is_paused: bool = false
var elapsed_time: float = 0.0

var structure_meshes: Array[MeshInstance3D] = []
var total_triangle_count: int = 0

# Flow Particle pool
var particle_mesh_instances: Array[MeshInstance3D] = []
var particle_pool: Array = []
const MAX_PARTICLES: int = 300

func _ready() -> void:
	if world_env and world_env.environment and world_env.environment.sky:
		sky_material = world_env.environment.sky.sky_material as ShaderMaterial
	
	structure_material = ShaderMaterial.new()
	structure_material.shader = load("res://art_tests/stage3_energy_structure.gdshader")
	
	particle_material = ShaderMaterial.new()
	particle_material.shader = load("res://art_tests/stage3_flow_particle.gdshader")
	
	_init_flow_particles()
	_connect_controls()
	_apply_field_preset_psychedelic()
	_rebuild_structure_geometry()
	_update_destination_transform()
	_update_profile_export()

func _init_flow_particles() -> void:
	if particles_multimesh_instance:
		particles_multimesh_instance.custom_aabb = AABB(Vector3(-80, -80, -180), Vector3(160, 160, 200))
	
	var quad = QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	
	for mi in particle_mesh_instances:
		if is_instance_valid(mi):
			mi.queue_free()
	particle_mesh_instances.clear()
	
	for i in range(MAX_PARTICLES):
		var mi = MeshInstance3D.new()
		mi.mesh = quad
		mi.material_override = particle_material
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-10, -10, -10), Vector3(20, 20, 20))
		add_child(mi)
		particle_mesh_instances.append(mi)
	
	particle_pool.clear()
	for i in range(MAX_PARTICLES):
		var p = {
			"seed_x": sin(float(i) * 1.37) * 0.5 + 0.5,
			"seed_y": cos(float(i) * 2.89) * 0.5 + 0.5,
			"seed_z": sin(float(i) * 5.41) * 0.5 + 0.5,
			"seed_type": fposmod(float(i) * 0.61803398875, 1.0),
			"phase_offset": float(i) / float(MAX_PARTICLES)
		}
		particle_pool.append(p)

func _connect_controls() -> void:
	# 1. Psychedelic Field Controls
	check_field_enabled.toggled.connect(func(b): val_field_enabled.text = "ON" if b else "OFF"; _set_sky_param("field_enabled", b); _update_profile_export())
	slider_bg_opacity.value_changed.connect(func(v): val_bg_opacity.text = "%.2f" % v; _set_sky_param("background_opacity", v); _update_profile_export())
	slider_pocket_strength.value_changed.connect(func(v): val_pocket_strength.text = "%.2f" % v; _set_sky_param("pocket_strength", v); _update_profile_export())
	slider_large_scale.value_changed.connect(func(v): val_large_scale.text = "%.2f" % v; _set_sky_param("large_scale", v); _update_profile_export())
	slider_medium_scale.value_changed.connect(func(v): val_medium_scale.text = "%.2f" % v; _set_sky_param("medium_scale", v); _update_profile_export())
	slider_field_drift.value_changed.connect(func(v): val_field_drift.text = "%.2f" % v; _set_sky_param("field_drift_speed", v); _update_profile_export())
	slider_def_speed.value_changed.connect(func(v): val_def_speed.text = "%.2f" % v; _set_sky_param("deformation_speed", v); _update_profile_export())
	slider_def_amount.value_changed.connect(func(v): val_def_amount.text = "%.2f" % v; _set_sky_param("deformation_amount", v); _update_profile_export())
	slider_depth_parallax.value_changed.connect(func(v): val_depth_parallax.text = "%.2f" % v; _set_sky_param("depth_parallax", v); _update_profile_export())
	slider_curve_influence.value_changed.connect(func(v): val_curve_influence.text = "%.2f" % v; _set_sky_param("curve_influence", v); _update_profile_export())
	slider_color_sat.value_changed.connect(func(v): val_color_sat.text = "%.2f" % v; _set_sky_param("color_saturation", v); _update_profile_export())
	slider_field_brightness.value_changed.connect(func(v): val_field_brightness.text = "%.2f" % v; _set_sky_param("field_brightness", v); _update_profile_export())
	slider_hdr_accent.value_changed.connect(func(v): val_hdr_accent.text = "%.2f" % v; _set_sky_param("sparse_hdr_accent", v); _update_profile_export())
	slider_color_phase_speed.value_changed.connect(func(v): val_color_phase_speed.text = "%.2f" % v; _set_sky_param("color_phase_speed", v); _update_profile_export())
	slider_layer_separation.value_changed.connect(func(v): val_layer_separation.text = "%.2f" % v; _set_sky_param("layer_separation", v); _update_profile_export())
	
	picker_deep_base.color_changed.connect(func(c): val_deep_base.text = c.to_html(false); _set_sky_param("deep_base_color", c); _update_profile_export())
	picker_violet.color_changed.connect(func(c): val_violet.text = c.to_html(false); _set_sky_param("violet_color", c); _update_profile_export())
	picker_magenta.color_changed.connect(func(c): val_magenta.text = c.to_html(false); _set_sky_param("magenta_color", c); _update_profile_export())
	picker_blue.color_changed.connect(func(c): val_blue.text = c.to_html(false); _set_sky_param("blue_color", c); _update_profile_export())
	picker_cyan_accent.color_changed.connect(func(c): val_cyan_accent.text = c.to_html(false); _set_sky_param("cyan_accent", c); _update_profile_export())
	
	# 2. Spatial Foundation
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
	
	# 3. Structure Language
	slider_ribbon_width.value_changed.connect(func(v): val_ribbon_width.text = "%.2f" % v; _rebuild_structure_geometry(); _update_profile_export())
	slider_width_var.value_changed.connect(func(v): val_width_var.text = "%.2f" % v; _rebuild_structure_geometry(); _update_profile_export())
	slider_taper.value_changed.connect(func(v): val_taper.text = "%.2f" % v; _rebuild_structure_geometry(); _update_profile_export())
	slider_struct_frag.value_changed.connect(func(v): val_struct_frag.text = "%.2f" % v; _rebuild_structure_geometry(); _update_profile_export())
	slider_facet_amount.value_changed.connect(func(v): val_facet_amount.text = "%.2f" % v; _rebuild_structure_geometry(); _update_profile_export())
	slider_body_visibility.value_changed.connect(func(v): val_body_visibility.text = "%.2f" % v; _set_structure_param("body_visibility", v); _update_profile_export())
	slider_edge_irregularity.value_changed.connect(func(v): val_edge_irregularity.text = "%.2f" % v; _rebuild_structure_geometry(); _update_profile_export())
	
	# 4. Energy Language
	slider_core_width.value_changed.connect(func(v): val_core_width.text = "%.2f" % v; _set_structure_param("core_width", v); _update_profile_export())
	slider_core_intensity.value_changed.connect(func(v): val_core_intensity.text = "%.1f" % v; _set_structure_param("core_intensity", v); _update_profile_export())
	slider_halo_width.value_changed.connect(func(v): val_halo_width.text = "%.2f" % v; _set_structure_param("halo_width", v); _update_profile_export())
	slider_halo_intensity.value_changed.connect(func(v): val_halo_intensity.text = "%.2f" % v; _set_structure_param("halo_intensity", v); _update_profile_export())
	slider_edge_activity.value_changed.connect(func(v): val_edge_activity.text = "%.2f" % v; _set_structure_param("edge_activity", v); _update_profile_export())
	slider_energy_seg_len.value_changed.connect(func(v): val_energy_seg_len.text = "%.2f" % v; _set_structure_param("energy_segment_length", v); _update_profile_export())
	slider_energy_speed.value_changed.connect(func(v): val_energy_speed.text = "%.2f" % v; _set_structure_param("energy_travel_speed", v); _update_profile_export())
	slider_core_localization.value_changed.connect(func(v): val_core_localization.text = "%.2f" % v; _set_structure_param("core_localization", v); _update_profile_export())
	slider_near_boost.value_changed.connect(func(v): val_near_boost.text = "%.2f" % v; _set_structure_param("near_boost", v); _update_profile_export())
	slider_fresnel_boost.value_changed.connect(func(v): val_fresnel_boost.text = "%.2f" % v; _set_structure_param("fresnel_boost", v); _update_profile_export())
	slider_vein_strength.value_changed.connect(func(v): val_vein_strength.text = "%.2f" % v; _set_structure_param("vein_strength", v); _update_profile_export())
	
	picker_core.color_changed.connect(func(c): val_core.text = c.to_html(false); _set_structure_param("core_color", c); _update_profile_export())
	picker_energy_a.color_changed.connect(func(c): val_energy_a.text = c.to_html(false); _set_structure_param("energy_color_a", c); _update_profile_export())
	picker_energy_b.color_changed.connect(func(c): val_energy_b.text = c.to_html(false); _set_structure_param("energy_color_b", c); _update_profile_export())
	
	# 5. Flow Particles
	check_particle_enabled.toggled.connect(func(b): val_particle_enabled.text = "ON" if b else "OFF"; _update_flow_particles(0.0); _update_profile_export())
	slider_particle_count.value_changed.connect(func(v): val_particle_count.text = "%d" % int(v); _update_flow_particles(0.0); _update_profile_export())
	slider_particle_speed.value_changed.connect(func(v): val_particle_speed.text = "%.2f" % v; _update_profile_export())
	slider_depth_accel.value_changed.connect(func(v): val_depth_accel.text = "%.2f" % v; _update_profile_export())
	slider_curve_adherence.value_changed.connect(func(v): val_curve_adherence.text = "%.2f" % v; _update_profile_export())
	slider_flow_spread.value_changed.connect(func(v): val_flow_spread.text = "%.2f" % v; _update_profile_export())
	slider_drift.value_changed.connect(func(v): val_drift.text = "%.2f" % v; _update_profile_export())
	slider_far_size.value_changed.connect(func(v): val_far_size.text = "%.2f" % v; _update_profile_export())
	slider_near_length.value_changed.connect(func(v): val_near_length.text = "%.2f" % v; _update_profile_export())
	slider_filament_width.value_changed.connect(func(v): val_filament_width.text = "%.2f" % v; _update_profile_export())
	slider_particle_intensity.value_changed.connect(func(v): val_particle_intensity.text = "%.2f" % v; _set_particle_param("base_intensity", v); _update_profile_export())
	slider_near_particle_boost.value_changed.connect(func(v): val_near_particle_boost.text = "%.2f" % v; _set_particle_param("near_particle_boost", v); _update_profile_export())
	
	picker_part_a.color_changed.connect(func(c): val_part_a.text = c.to_html(false); _set_particle_param("particle_color_a", c); _update_profile_export())
	picker_part_b.color_changed.connect(func(c): val_part_b.text = c.to_html(false); _set_particle_param("particle_color_b", c); _update_profile_export())
	picker_part_accent.color_changed.connect(func(c): val_part_accent.text = c.to_html(false); _set_particle_param("particle_accent", c); _update_profile_export())
	
	# 6. Destination Planet
	check_dest_visible.toggled.connect(func(b): destination_mesh.visible = b; _update_profile_export())
	slider_dest_x.value_changed.connect(func(v): val_dest_x.text = "%.1f" % v; _update_destination_transform())
	slider_dest_y.value_changed.connect(func(v): val_dest_y.text = "%.1f" % v; _update_destination_transform())
	slider_dest_z.value_changed.connect(func(v): val_dest_z.text = "%.1f" % v; _update_destination_transform())
	slider_dest_scale.value_changed.connect(func(v): val_dest_scale.text = "%.2f" % v; _update_destination_transform())
	
	# 7. Diagnostics & Actions
	opt_diag_mode.item_selected.connect(func(idx):
		val_diag_mode.text = opt_diag_mode.get_item_text(idx)
		_apply_diag_mode(idx)
	)
	check_readability.toggled.connect(func(b): readability_layer.visible = b)
	
	btn_pause.pressed.connect(_toggle_pause)
	btn_reset.pressed.connect(_apply_field_preset_psychedelic)
	btn_preset_veil.pressed.connect(_apply_field_preset_veil)
	btn_preset_psychedelic.pressed.connect(_apply_field_preset_psychedelic)
	btn_preset_minter.pressed.connect(_apply_field_preset_minter)
	btn_copy_profile.pressed.connect(_copy_profile_to_clipboard)

func _process(delta: float) -> void:
	if not is_paused:
		elapsed_time += delta
		_set_sky_param("u_time", elapsed_time)
		_set_structure_param("u_time", elapsed_time)
		
		# Sample corridor mid-depth spine for sky curve influence
		var master_t = elapsed_time * (slider_flow_speed.value * 0.25)
		var curve_pt = _sample_master_path(-40.0, master_t)
		_set_sky_param("curve_offset", Vector2(curve_pt.x, curve_pt.y))
		
		_rebuild_structure_geometry()
		_update_flow_particles(delta)
	
	_update_debug_text()

func _update_debug_text() -> void:
	if debug_label:
		var p_count = int(slider_particle_count.value) if (check_particle_enabled.button_pressed and opt_diag_mode.selected != 1 and opt_diag_mode.selected != 2) else 0
		var struct_count = structure_meshes.size() if (opt_diag_mode.selected != 1 and opt_diag_mode.selected != 3) else 0
		debug_label.text = "STAGE 3 PSYCHEDELIC FIELD LAB V\nTime: %.2fs | FPS: %d\nField Opacity: %.2f | Pockets: %.2f\nStructures: %d (%d tris) | Particles: %d" % [
			elapsed_time,
			Engine.get_frames_per_second(),
			slider_bg_opacity.value,
			slider_pocket_strength.value,
			struct_count,
			total_triangle_count,
			p_count
		]

func _set_sky_param(param_name: String, val: Variant) -> void:
	if sky_material:
		sky_material.set_shader_parameter(param_name, val)

func _set_structure_param(param_name: String, val: Variant) -> void:
	if structure_material:
		structure_material.set_shader_parameter(param_name, val)

func _set_particle_param(param_name: String, val: Variant) -> void:
	if particle_material:
		particle_material.set_shader_parameter(param_name, val)

func _update_destination_transform() -> void:
	if destination_mesh:
		destination_mesh.position = Vector3(slider_dest_x.value, slider_dest_y.value, slider_dest_z.value)
		var s = slider_dest_scale.value * 35.0
		destination_mesh.scale = Vector3(s, s, s)

func _toggle_pause() -> void:
	is_paused = not is_paused
	btn_pause.text = "Resume" if is_paused else "Pause"

func _apply_diag_mode(mode_idx: int) -> void:
	if opt_diag_mode:
		opt_diag_mode.selected = mode_idx
	# 0: FULL COMPOSITE
	# 1: BACKGROUND ONLY (hide corridor & particles)
	# 2: CORRIDOR ONLY (hide background & particles)
	# 3: PARTICLES ONLY (hide background & corridor)
	match mode_idx:
		0:
			_set_sky_param("field_enabled", check_field_enabled.button_pressed)
			structures_root.visible = true
			_update_flow_particles(0.0)
		1:
			_set_sky_param("field_enabled", true)
			structures_root.visible = false
			for mi in particle_mesh_instances:
				mi.visible = false
		2:
			_set_sky_param("field_enabled", false)
			structures_root.visible = true
			for mi in particle_mesh_instances:
				mi.visible = false
		3:
			_set_sky_param("field_enabled", false)
			structures_root.visible = false
			_update_flow_particles(0.0)

func _sample_master_path(z: float, t: float) -> Vector3:
	var curve_amt = slider_curvature_amount.value
	var h_curv = slider_horiz_curvature.value
	var v_curv = slider_vert_curvature.value
	var freq = slider_curve_freq.value * 0.015
	
	var h = (sin(z * freq + t * 0.8) * h_curv + cos(z * freq * 0.5 - t * 0.4) * 0.6 * h_curv) * curve_amt * 8.0
	var v = (cos(z * freq * 0.8 + t * 0.6) * v_curv + sin(z * freq * 0.4 + t * 0.5) * 0.4 * v_curv) * curve_amt * 6.0
	return Vector3(h, v, z)

func _update_flow_particles(delta: float) -> void:
	var is_enabled = check_particle_enabled.button_pressed and (opt_diag_mode.selected == 0 or opt_diag_mode.selected == 3)
	var count = int(slider_particle_count.value) if is_enabled else 0
	
	for i in range(particle_mesh_instances.size()):
		if i >= count or not is_enabled:
			particle_mesh_instances[i].visible = false
	
	if not is_enabled or count <= 0:
		return
	
	var p_speed = slider_particle_speed.value
	var depth_accel = slider_depth_accel.value
	var curve_adh = slider_curve_adherence.value
	var spread = slider_flow_spread.value
	var drift_amt = slider_drift.value
	var far_s = slider_far_size.value
	var near_l = slider_near_length.value
	var fil_w = slider_filament_width.value
	var max_depth = slider_depth_length.value
	
	var master_t = elapsed_time * (slider_flow_speed.value * 0.25)
	var cam_pos = camera.global_position if camera else Vector3.ZERO
	
	for i in range(mini(count, particle_mesh_instances.size())):
		var p_data = particle_pool[i]
		var mi = particle_mesh_instances[i]
		mi.visible = true
		
		var base_cycle = fposmod(p_data["phase_offset"] + elapsed_time * (p_speed * 0.06), 1.0)
		var depth_ratio = pow(base_cycle, 1.0 + depth_accel * 0.8)
		var z = lerpf(-max_depth, 4.0, depth_ratio)
		
		var spine_pos = _sample_master_path(z, master_t)
		var angle = p_data["seed_x"] * TAU + z * 0.03
		var rad = lerpf(1.5, slider_corridor_radius.value * 1.3, p_data["seed_y"]) * spread
		
		var drift_vec = Vector3(
			sin(z * 0.08 + p_data["seed_z"] * 6.0) * drift_amt * 2.0,
			cos(z * 0.08 + p_data["seed_x"] * 6.0) * drift_amt * 2.0,
			0.0
		)
		
		var corridor_offset = Vector3(cos(angle) * rad, sin(angle) * rad * 0.7, 0.0)
		var pos = spine_pos * curve_adh + corridor_offset + drift_vec
		pos.z = z
		
		var z_next = z + 1.2
		var spine_next = _sample_master_path(z_next, master_t)
		var pos_next = spine_next * curve_adh + corridor_offset + drift_vec
		pos_next.z = z_next
		
		var forward_dir = (pos_next - pos).normalized()
		if forward_dir.length_squared() < 0.001:
			forward_dir = Vector3(0, 0, 1)
		
		var to_cam = (cam_pos - pos).normalized()
		if to_cam.length_squared() < 0.001:
			to_cam = Vector3(0, 0, 1)
		
		var transverse_dir = forward_dir.cross(to_cam).normalized()
		if transverse_dir.length_squared() < 0.001:
			transverse_dir = Vector3.RIGHT
		
		var normal_dir = transverse_dir.cross(forward_dir).normalized()
		
		var length_scale = maxf(lerpf(far_s, near_l, pow(depth_ratio, 1.8)), 2.5)
		var width_scale = maxf(fil_w * lerpf(0.6, 1.4, depth_ratio), 0.8)
		
		var basis = Basis(transverse_dir * width_scale, forward_dir * length_scale, normal_dir * 1.0)
		mi.global_transform = Transform3D(basis, pos)
		
		var near_boost_gate = smoothstep(0.7, 1.0, depth_ratio)
		var custom_data = Color(depth_ratio, length_scale, p_data["seed_type"], near_boost_gate)
		mi.set_instance_shader_parameter("custom_data", custom_data)

func _rebuild_structure_geometry() -> void:
	var is_visible = (opt_diag_mode.selected != 1 and opt_diag_mode.selected != 3)
	structures_root.visible = is_visible
	if not is_visible:
		return
		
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
		var seed_val = float(i) / float(count)
		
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
			
			var gap_wave = sin(u0 * 14.0 + float(i) * 2.8 - t * 1.2)
			if struct_frag > 0.1 and gap_wave > (1.3 - struct_frag * 0.75):
				continue
			
			var z0 = lerpf(depth_start, depth_end, u0)
			var z1 = lerpf(depth_start, depth_end, u1)
			
			if facet_amt > 0.05:
				var f_step = 0.06 / max(facet_amt, 0.01)
				u0 = floor(u0 / f_step) * f_step
				u1 = floor(u1 / f_step) * f_step
			
			var w_mod0 = (1.0 + width_var * sin(u0 * 5.0 + float(i) * 1.5)) * (1.0 - taper * u0 * 0.5)
			var w_mod1 = (1.0 + width_var * sin(u1 * 5.0 + float(i) * 1.5)) * (1.0 - taper * u1 * 0.5)
			
			var w0 = base_width * max(w_mod0, 0.15)
			var w1 = base_width * max(w_mod1, 0.15)
			
			var left_ext0 = w0 * 0.5 * (1.0 + edge_irreg * sin(u0 * 8.0 + float(i)))
			var right_ext0 = w0 * 0.5 * (1.0 + edge_irreg * cos(u0 * 8.0 + float(i) * 2.0))
			var left_ext1 = w1 * 0.5 * (1.0 + edge_irreg * sin(u1 * 8.0 + float(i)))
			var right_ext1 = w1 * 0.5 * (1.0 + edge_irreg * cos(u1 * 8.0 + float(i) * 2.0))
			
			var spine0 = _sample_master_path(-z0, t)
			var spine1 = _sample_master_path(-z1, t)
			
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
			
			var vert_color = Color(seed_val, 0.0, 0.0, 1.0)
			
			surf_tool.set_color(vert_color)
			surf_tool.set_normal(norm0)
			surf_tool.set_uv(Vector2(u0 * 6.0, 0.0))
			surf_tool.add_vertex(p0_left)
			
			surf_tool.set_color(vert_color)
			surf_tool.set_normal(norm0)
			surf_tool.set_uv(Vector2(u0 * 6.0, 1.0))
			surf_tool.add_vertex(p0_right)
			
			surf_tool.set_color(vert_color)
			surf_tool.set_normal(norm1)
			surf_tool.set_uv(Vector2(u1 * 6.0, 0.0))
			surf_tool.add_vertex(p1_left)
			
			surf_tool.set_color(vert_color)
			surf_tool.set_normal(norm1)
			surf_tool.set_uv(Vector2(u1 * 6.0, 1.0))
			surf_tool.add_vertex(p1_right)
			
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

# --- PRESETS ---

func _apply_field_preset_veil() -> void:
	check_field_enabled.button_pressed = true
	slider_bg_opacity.value = 0.35
	slider_pocket_strength.value = 0.85
	slider_large_scale.value = 1.10
	slider_medium_scale.value = 2.00
	slider_field_drift.value = 0.20
	slider_def_speed.value = 0.25
	slider_def_amount.value = 0.50
	slider_depth_parallax.value = 0.40
	slider_curve_influence.value = 0.30
	slider_color_sat.value = 1.10
	slider_field_brightness.value = 0.90
	slider_hdr_accent.value = 0.30
	slider_color_phase_speed.value = 0.15
	slider_layer_separation.value = 0.90
	
	picker_deep_base.color = Color("#05030d")
	picker_violet.color = Color("#6b0dc7")
	picker_magenta.color = Color("#d9158c")
	picker_blue.color = Color("#1438e0")
	picker_cyan_accent.color = Color("#33e6f2")
	
	_reset_frozen_baseline()
	_sync_all_to_materials()

func _apply_field_preset_psychedelic() -> void:
	check_field_enabled.button_pressed = true
	slider_bg_opacity.value = 0.55
	slider_pocket_strength.value = 0.65
	slider_large_scale.value = 1.25
	slider_medium_scale.value = 2.50
	slider_field_drift.value = 0.35
	slider_def_speed.value = 0.45
	slider_def_amount.value = 0.75
	slider_depth_parallax.value = 0.55
	slider_curve_influence.value = 0.45
	slider_color_sat.value = 1.30
	slider_field_brightness.value = 1.05
	slider_hdr_accent.value = 0.65
	slider_color_phase_speed.value = 0.25
	slider_layer_separation.value = 1.00
	
	picker_deep_base.color = Color("#05030d")
	picker_violet.color = Color("#6b0dc7")
	picker_magenta.color = Color("#d9158c")
	picker_blue.color = Color("#1438e0")
	picker_cyan_accent.color = Color("#33e6f2")
	
	_reset_frozen_baseline()
	_sync_all_to_materials()

func _apply_field_preset_minter() -> void:
	check_field_enabled.button_pressed = true
	slider_bg_opacity.value = 0.75
	slider_pocket_strength.value = 0.50
	slider_large_scale.value = 1.45
	slider_medium_scale.value = 3.10
	slider_field_drift.value = 0.55
	slider_def_speed.value = 0.70
	slider_def_amount.value = 1.10
	slider_depth_parallax.value = 0.75
	slider_curve_influence.value = 0.60
	slider_color_sat.value = 1.60
	slider_field_brightness.value = 1.25
	slider_hdr_accent.value = 1.20
	slider_color_phase_speed.value = 0.45
	slider_layer_separation.value = 1.20
	
	picker_deep_base.color = Color("#05030d")
	picker_violet.color = Color("#7f0fe6")
	picker_magenta.color = Color("#f0189a")
	picker_blue.color = Color("#1a45ff")
	picker_cyan_accent.color = Color("#46f9ff")
	
	_reset_frozen_baseline()
	_sync_all_to_materials()

func _reset_frozen_baseline() -> void:
	# FROZEN BASELINE 01: STRUCTURES
	slider_structure_count.value = 10
	slider_flow_speed.value = 2.40
	slider_depth_length.value = 85.0
	
	slider_curvature_amount.value = 1.75
	slider_horiz_curvature.value = 1.70
	slider_vert_curvature.value = -0.50
	slider_curve_freq.value = 2.40
	slider_torsion.value = -0.20
	slider_asymmetry.value = 0.10
	slider_corridor_radius.value = 7.00
	
	slider_ribbon_width.value = 2.00
	slider_width_var.value = 0.55
	slider_taper.value = -0.50
	slider_struct_frag.value = 0.10
	slider_facet_amount.value = 0.25
	slider_body_visibility.value = 0.40
	slider_edge_irregularity.value = 0.45
	
	slider_core_width.value = 0.04
	slider_core_intensity.value = 2.0
	slider_halo_width.value = 0.11
	slider_halo_intensity.value = 2.50
	slider_edge_activity.value = 1.25
	slider_energy_seg_len.value = 1.25
	slider_energy_speed.value = 2.80
	slider_core_localization.value = 1.45
	slider_near_boost.value = 2.00
	slider_fresnel_boost.value = 1.20
	slider_vein_strength.value = 0.90
	
	picker_core.color = Color("#46f9ff")
	picker_energy_a.color = Color("#1518c9")
	picker_energy_b.color = Color("#7b14ed")
	
	# FROZEN BASELINE: PARTICLES
	check_particle_enabled.button_pressed = true
	slider_particle_count.value = 110
	slider_particle_speed.value = 2.6
	slider_depth_accel.value = 1.35
	slider_curve_adherence.value = 0.95
	slider_flow_spread.value = 1.20
	slider_drift.value = 0.35
	slider_far_size.value = 0.22
	slider_near_length.value = 3.2
	slider_filament_width.value = 0.10
	slider_particle_intensity.value = 2.2
	slider_near_particle_boost.value = 2.4
	
	picker_part_a.color = Color("#1518c9")
	picker_part_b.color = Color("#7b14ed")
	picker_part_accent.color = Color("#46f9ff")

func _sync_all_to_materials() -> void:
	# Sky Shader Sync
	_set_sky_param("field_enabled", check_field_enabled.button_pressed)
	_set_sky_param("background_opacity", slider_bg_opacity.value)
	_set_sky_param("pocket_strength", slider_pocket_strength.value)
	_set_sky_param("large_scale", slider_large_scale.value)
	_set_sky_param("medium_scale", slider_medium_scale.value)
	_set_sky_param("field_drift_speed", slider_field_drift.value)
	_set_sky_param("deformation_speed", slider_def_speed.value)
	_set_sky_param("deformation_amount", slider_def_amount.value)
	_set_sky_param("depth_parallax", slider_depth_parallax.value)
	_set_sky_param("curve_influence", slider_curve_influence.value)
	_set_sky_param("color_saturation", slider_color_sat.value)
	_set_sky_param("field_brightness", slider_field_brightness.value)
	_set_sky_param("sparse_hdr_accent", slider_hdr_accent.value)
	_set_sky_param("color_phase_speed", slider_color_phase_speed.value)
	_set_sky_param("layer_separation", slider_layer_separation.value)
	_set_sky_param("deep_base_color", picker_deep_base.color)
	_set_sky_param("violet_color", picker_violet.color)
	_set_sky_param("magenta_color", picker_magenta.color)
	_set_sky_param("blue_color", picker_blue.color)
	_set_sky_param("cyan_accent", picker_cyan_accent.color)
	
	# Structure Material Sync
	_set_structure_param("body_visibility", slider_body_visibility.value)
	_set_structure_param("core_width", slider_core_width.value)
	_set_structure_param("core_intensity", slider_core_intensity.value)
	_set_structure_param("halo_width", slider_halo_width.value)
	_set_structure_param("halo_intensity", slider_halo_intensity.value)
	_set_structure_param("edge_activity", slider_edge_activity.value)
	_set_structure_param("energy_segment_length", slider_energy_seg_len.value)
	_set_structure_param("energy_travel_speed", slider_energy_speed.value)
	_set_structure_param("core_localization", slider_core_localization.value)
	_set_structure_param("near_boost", slider_near_boost.value)
	_set_structure_param("fresnel_boost", slider_fresnel_boost.value)
	_set_structure_param("vein_strength", slider_vein_strength.value)
	_set_structure_param("core_color", picker_core.color)
	_set_structure_param("energy_color_a", picker_energy_a.color)
	_set_structure_param("energy_color_b", picker_energy_b.color)
	
	# Flow Particle Material Sync
	_set_particle_param("base_intensity", slider_particle_intensity.value)
	_set_particle_param("near_particle_boost", slider_near_particle_boost.value)
	_set_particle_param("particle_color_a", picker_part_a.color)
	_set_particle_param("particle_color_b", picker_part_b.color)
	_set_particle_param("particle_accent", picker_part_accent.color)
	
	_rebuild_structure_geometry()
	_update_flow_particles(0.0)
	_update_profile_export()

func _update_profile_export() -> void:
	if not profile_text_edit:
		return
	var lines: Array[String] = []
	lines.append("STAGE3_PSYCHEDELIC_FIELD_PROFILE")
	lines.append("FieldEnabled=%s" % str(check_field_enabled.button_pressed).to_lower())
	lines.append("BackgroundOpacity=%.2f" % slider_bg_opacity.value)
	lines.append("PocketStrength=%.2f" % slider_pocket_strength.value)
	lines.append("")
	lines.append("LargeScale=%.2f" % slider_large_scale.value)
	lines.append("MediumScale=%.2f" % slider_medium_scale.value)
	lines.append("")
	lines.append("FieldDriftSpeed=%.2f" % slider_field_drift.value)
	lines.append("DeformationSpeed=%.2f" % slider_def_speed.value)
	lines.append("DeformationAmount=%.2f" % slider_def_amount.value)
	lines.append("")
	lines.append("DepthParallax=%.2f" % slider_depth_parallax.value)
	lines.append("CurveInfluence=%.2f" % slider_curve_influence.value)
	lines.append("")
	lines.append("ColorSaturation=%.2f" % slider_color_sat.value)
	lines.append("FieldBrightness=%.2f" % slider_field_brightness.value)
	lines.append("SparseHDRAccent=%.2f" % slider_hdr_accent.value)
	lines.append("ColorPhaseSpeed=%.2f" % slider_color_phase_speed.value)
	lines.append("LayerSeparation=%.2f" % slider_layer_separation.value)
	lines.append("")
	lines.append("DeepBase=#%s" % picker_deep_base.color.to_html(false))
	lines.append("Violet=#%s" % picker_violet.color.to_html(false))
	lines.append("Magenta=#%s" % picker_magenta.color.to_html(false))
	lines.append("Blue=#%s" % picker_blue.color.to_html(false))
	lines.append("CyanAccent=#%s" % picker_cyan_accent.color.to_html(false))
	lines.append("")
	lines.append("STAGE3_FRACTURED_ENERGY_PROFILE")
	lines.append("StructureCount=%d" % int(slider_structure_count.value))
	lines.append("FlowSpeed=%.2f" % slider_flow_speed.value)
	lines.append("DepthLength=%.1f" % slider_depth_length.value)
	lines.append("CurvatureAmount=%.2f" % slider_curvature_amount.value)
	lines.append("HorizontalCurvature=%.2f" % slider_horiz_curvature.value)
	lines.append("VerticalCurvature=%.2f" % slider_vert_curvature.value)
	lines.append("CurveFrequency=%.2f" % slider_curve_freq.value)
	lines.append("Torsion=%.2f" % slider_torsion.value)
	lines.append("Asymmetry=%.2f" % slider_asymmetry.value)
	lines.append("CorridorRadius=%.2f" % slider_corridor_radius.value)
	lines.append("RibbonWidth=%.2f" % slider_ribbon_width.value)
	lines.append("WidthVariation=%.2f" % slider_width_var.value)
	lines.append("Taper=%.2f" % slider_taper.value)
	lines.append("StructuralFragmentation=%.2f" % slider_struct_frag.value)
	lines.append("FacetAmount=%.2f" % slider_facet_amount.value)
	lines.append("BodyVisibility=%.2f" % slider_body_visibility.value)
	lines.append("EdgeIrregularity=%.2f" % slider_edge_irregularity.value)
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
	lines.append("CoreColor=#%s" % picker_core.color.to_html(false))
	lines.append("EnergyA=#%s" % picker_energy_a.color.to_html(false))
	lines.append("EnergyB=#%s" % picker_energy_b.color.to_html(false))
	lines.append("")
	lines.append("STAGE3_FLOW_PARTICLE_PROFILE")
	lines.append("ParticleEnabled=%s" % str(check_particle_enabled.button_pressed).to_lower())
	lines.append("ParticleCount=%d" % int(slider_particle_count.value))
	lines.append("ParticleFlowSpeed=%.2f" % slider_particle_speed.value)
	lines.append("DepthAcceleration=%.2f" % slider_depth_accel.value)
	lines.append("CurveAdherence=%.2f" % slider_curve_adherence.value)
	lines.append("FlowSpread=%.2f" % slider_flow_spread.value)
	lines.append("Drift=%.2f" % slider_drift.value)
	lines.append("FarSize=%.2f" % slider_far_size.value)
	lines.append("NearLength=%.2f" % slider_near_length.value)
	lines.append("FilamentWidth=%.2f" % slider_filament_width.value)
	lines.append("ParticleIntensity=%.2f" % slider_particle_intensity.value)
	lines.append("NearParticleBoost=%.2f" % slider_near_particle_boost.value)
	lines.append("ParticleColorA=#%s" % picker_part_a.color.to_html(false))
	lines.append("ParticleColorB=#%s" % picker_part_b.color.to_html(false))
	lines.append("ParticleAccent=#%s" % picker_part_accent.color.to_html(false))
	
	profile_text_edit.text = "\n".join(lines)

func _copy_profile_to_clipboard() -> void:
	if profile_text_edit:
		DisplayServer.clipboard_set(profile_text_edit.text)
		btn_copy_profile.text = "COPIED!"
		get_tree().create_timer(1.2).timeout.connect(func():
			if btn_copy_profile:
				btn_copy_profile.text = "COPY PROFILE"
		)
