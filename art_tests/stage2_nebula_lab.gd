extends Control
class_name Stage2NebulaLab

# ==============================================================================
# STAGE 2 VISUAL LAB II - PLANET + NEBULA DEPTH COMPOSITING
# BREATHING GLOW + LAVA EMISSIVE EXPERIMENT I
# ==============================================================================

@onready var nebula_far_rect: ColorRect = $NebulaFarRect
@onready var nebula_near_rect: ColorRect = $NebulaNearRect
@onready var planet_container: Control = $PlanetContainer
@onready var planet_rect: ColorRect = $PlanetContainer/PlanetRect
@onready var readability_layer: Control = $ReadabilityLayer
@onready var debug_label: Label = $UI/Panel/VBox/DebugLabel

# Nebula Color Controls
@onready var picker_dark: ColorPickerButton = $UI/Panel/VBox/Scroll/Grid/PickerDark
@onready var val_dark: Label = $UI/Panel/VBox/Scroll/Grid/ValDark
@onready var picker_energy_a: ColorPickerButton = $UI/Panel/VBox/Scroll/Grid/PickerEnergyA
@onready var val_energy_a: Label = $UI/Panel/VBox/Scroll/Grid/ValEnergyA
@onready var picker_energy_b: ColorPickerButton = $UI/Panel/VBox/Scroll/Grid/PickerEnergyB
@onready var val_energy_b: Label = $UI/Panel/VBox/Scroll/Grid/ValEnergyB
@onready var picker_filament: ColorPickerButton = $UI/Panel/VBox/Scroll/Grid/PickerFilament
@onready var val_filament: Label = $UI/Panel/VBox/Scroll/Grid/ValFilament
@onready var slider_bias: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderBias
@onready var val_bias: Label = $UI/Panel/VBox/Scroll/Grid/ValBias

# Nebula Structural Controls
@onready var slider_speed: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderSpeed
@onready var val_speed: Label = $UI/Panel/VBox/Scroll/Grid/ValSpeed
@onready var slider_density: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderDensity
@onready var val_density: Label = $UI/Panel/VBox/Scroll/Grid/ValDensity
@onready var slider_depth: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderDepth
@onready var val_depth: Label = $UI/Panel/VBox/Scroll/Grid/ValDepth
@onready var slider_slices: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderSlices
@onready var val_slices: Label = $UI/Panel/VBox/Scroll/Grid/ValSlices
@onready var slider_scale: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderScale
@onready var val_scale: Label = $UI/Panel/VBox/Scroll/Grid/ValScale
@onready var slider_scale_var: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderScaleVar
@onready var val_scale_var: Label = $UI/Panel/VBox/Scroll/Grid/ValScaleVar
@onready var slider_drift: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderDrift
@onready var val_drift: Label = $UI/Panel/VBox/Scroll/Grid/ValDrift
@onready var slider_rotation: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderRotation
@onready var val_rotation: Label = $UI/Panel/VBox/Scroll/Grid/ValRotation
@onready var slider_opacity: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderOpacity
@onready var val_opacity: Label = $UI/Panel/VBox/Scroll/Grid/ValOpacity
@onready var slider_contrast: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderContrast
@onready var val_contrast: Label = $UI/Panel/VBox/Scroll/Grid/ValContrast
@onready var slider_emission: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderEmission
@onready var val_emission: Label = $UI/Panel/VBox/Scroll/Grid/ValEmission
@onready var slider_detail_scale: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderDetailScale
@onready var val_detail_scale: Label = $UI/Panel/VBox/Scroll/Grid/ValDetailScale
@onready var slider_detail_str: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderDetailStr
@onready var val_detail_str: Label = $UI/Panel/VBox/Scroll/Grid/ValDetailStr
@onready var slider_deformation: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderDeformation
@onready var val_deformation: Label = $UI/Panel/VBox/Scroll/Grid/ValDeformation
@onready var slider_calm_radius: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderCalmRadius
@onready var val_calm_radius: Label = $UI/Panel/VBox/Scroll/Grid/ValCalmRadius
@onready var slider_calm_softness: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderCalmSoftness
@onready var val_calm_softness: Label = $UI/Panel/VBox/Scroll/Grid/ValCalmSoftness
@onready var slider_peripheral: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderPeripheral
@onready var val_peripheral: Label = $UI/Panel/VBox/Scroll/Grid/ValPeripheral
@onready var slider_master: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderMaster
@onready var val_master: Label = $UI/Panel/VBox/Scroll/Grid/ValMaster

# Planet Composition & Approach Controls
@onready var slider_approach: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderApproachProgress
@onready var val_approach: Label = $UI/Panel/VBox/Scroll/Grid/ValApproachProgress

@onready var slider_planet_x: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderPlanetX
@onready var val_planet_x: Label = $UI/Panel/VBox/Scroll/Grid/ValPlanetX
@onready var slider_planet_y: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderPlanetY
@onready var val_planet_y: Label = $UI/Panel/VBox/Scroll/Grid/ValPlanetY
@onready var slider_planet_scale: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderPlanetScale
@onready var val_planet_scale: Label = $UI/Panel/VBox/Scroll/Grid/ValPlanetScale
@onready var slider_planet_opacity: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderPlanetOpacity
@onready var val_planet_opacity: Label = $UI/Panel/VBox/Scroll/Grid/ValPlanetOpacity
@onready var slider_planet_glow: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderPlanetGlow
@onready var val_planet_glow: Label = $UI/Panel/VBox/Scroll/Grid/ValPlanetGlow
@onready var slider_halo_intensity: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderHaloIntensity
@onready var val_halo_intensity: Label = $UI/Panel/VBox/Scroll/Grid/ValHaloIntensity
@onready var slider_halo_radius: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderHaloRadius
@onready var val_halo_radius: Label = $UI/Panel/VBox/Scroll/Grid/ValHaloRadius
@onready var slider_halo_softness: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderHaloSoftness
@onready var val_halo_softness: Label = $UI/Panel/VBox/Scroll/Grid/ValHaloSoftness
@onready var slider_edge_fade: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderEdgeFade
@onready var val_edge_fade: Label = $UI/Panel/VBox/Scroll/Grid/ValEdgeFade

# Geological Life & Emissive Controls
@onready var slider_breath_amount: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderBreathAmount
@onready var val_breath_amount: Label = $UI/Panel/VBox/Scroll/Grid/ValBreathAmount
@onready var slider_breath_speed: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderBreathSpeed
@onready var val_breath_speed: Label = $UI/Panel/VBox/Scroll/Grid/ValBreathSpeed
@onready var slider_lava_base: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderLavaBase
@onready var val_lava_base: Label = $UI/Panel/VBox/Scroll/Grid/ValLavaBase
@onready var slider_lava_pulse_amount: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderLavaPulseAmount
@onready var val_lava_pulse_amount: Label = $UI/Panel/VBox/Scroll/Grid/ValLavaPulseAmount
@onready var slider_lava_pulse_speed: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderLavaPulseSpeed
@onready var val_lava_pulse_speed: Label = $UI/Panel/VBox/Scroll/Grid/ValLavaPulseSpeed
@onready var slider_lava_selectivity: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderLavaSelectivity
@onready var val_lava_selectivity: Label = $UI/Panel/VBox/Scroll/Grid/ValLavaSelectivity

# Depth Compositing Controls
@onready var slider_nebula_depth: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderNebulaDepth
@onready var val_nebula_depth: Label = $UI/Panel/VBox/Scroll/Grid/ValNebulaDepth
@onready var slider_fg_occlusion: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderFgOcclusion
@onready var val_fg_occlusion: Label = $UI/Panel/VBox/Scroll/Grid/ValFgOcclusion

# Buttons - Waves
@onready var btn_wave1: Button = $UI/Panel/VBox/HBoxWavePresets/BtnWave1
@onready var btn_wave2: Button = $UI/Panel/VBox/HBoxWavePresets/BtnWave2
@onready var btn_wave3: Button = $UI/Panel/VBox/HBoxWavePresets/BtnWave3
@onready var btn_wave4: Button = $UI/Panel/VBox/HBoxWavePresets/BtnWave4
@onready var btn_auto_wave: Button = $UI/Panel/VBox/HBoxWavePresets/BtnAutoWave

# Buttons - Planet Helpers
@onready var btn_plnt_far: Button = $UI/Panel/VBox/HBoxPlanetPresets/BtnPlntFar
@onready var btn_plnt_mid: Button = $UI/Panel/VBox/HBoxPlanetPresets/BtnPlntMid
@onready var btn_plnt_close: Button = $UI/Panel/VBox/HBoxPlanetPresets/BtnPlntClose
@onready var btn_plnt_huge: Button = $UI/Panel/VBox/HBoxPlanetPresets/BtnPlntHuge
@onready var btn_auto_approach: Button = $UI/Panel/VBox/HBoxPlanetPresets/BtnAutoApproach

# Buttons - Other Presets
@onready var btn_preset_candidate: Button = $UI/Panel/VBox/HBoxOtherPresets/BtnPresetCandidate
@onready var btn_preset_def: Button = $UI/Panel/VBox/HBoxOtherPresets/BtnPresetDef
@onready var btn_col_violet_cyan: Button = $UI/Panel/VBox/HBoxOtherPresets/BtnColVioletCyan
@onready var btn_col_blue_magenta: Button = $UI/Panel/VBox/HBoxOtherPresets/BtnColBlueMagenta

# Profile Export Controls
@onready var profile_text_edit: TextEdit = $UI/Panel/VBox/ProfileSection/ProfileTextEdit
@onready var btn_copy_profile: Button = $UI/Panel/VBox/ProfileSection/BtnCopyProfile

# Action Buttons
@onready var btn_pause: Button = $UI/Panel/VBox/HBoxActions/BtnPause
@onready var btn_lava_mask: Button = $UI/Panel/VBox/HBoxActions/BtnLavaMask
@onready var btn_readability: Button = $UI/Panel/VBox/HBoxActions/BtnReadability
@onready var btn_reset: Button = $UI/Panel/VBox/HBoxActions/BtnReset

var nebula_far_mat: ShaderMaterial
var nebula_near_mat: ShaderMaterial
var planet_mat: ShaderMaterial

var accumulated_time: float = 0.0
var is_paused: bool = false
var is_showing_lava_mask: bool = false
var current_profile_name: String = "METAL CANDIDATE"
var copy_feedback_timer: float = 0.0

# Wave Automation
var auto_wave_active: bool = false
var auto_wave_timer: float = 0.0
var auto_wave_from_idx: int = 0
var auto_wave_to_idx: int = 1
const WAVE_TRANSITION_TIME: float = 1.5

# Planet Approach Automation & Continuous Curve
var auto_approach_active: bool = false
var auto_approach_timer: float = 0.0
var is_updating_from_approach: bool = false
const APPROACH_CYCLE_TIME: float = 16.0

# Wave target definition table
const WAVE_TARGETS = [
	{ "bias": 0.25, "calm_r": 0.48, "calm_s": 0.49 }, # W1
	{ "bias": -0.15, "calm_r": 0.61, "calm_s": 0.59 }, # W2
	{ "bias": -0.55, "calm_r": 0.74, "calm_s": 0.69 }, # W3
	{ "bias": -1.00, "calm_r": 0.86, "calm_s": 0.79 }, # W4
]

# Wave Transition Interpolation State
var wave_interp_active: bool = false
var wave_interp_timer: float = 0.0
var wave_interp_duration: float = 1.5
var wave_start_bias: float = 0.25
var wave_start_r: float = 0.48
var wave_start_s: float = 0.49
var wave_target_bias: float = 0.25
var wave_target_r: float = 0.48
var wave_target_s: float = 0.49

# Authoritative Metal Candidate Profile
const CANDIDATE_PROFILE = {
	"speed": 1.15,
	"density": 1.10,
	"depth": 46.0,
	"slices": 13,
	"scale": 1.60,
	"scale_var": 0.80,
	"drift": 0.60,
	"rotation": 0.60,
	"opacity": 0.30,
	"contrast": 1.15,
	"emission": 2.50,
	"detail_scale": 2.20,
	"detail_str": 0.75,
	"deformation": 0.75,
	"calm_radius": 0.48,
	"calm_softness": 0.49,
	"peripheral": 1.45,
	"master": 1.10,
	"dark_color": Color("#070217"),
	"energy_a": Color("#731fbf"),
	"energy_b": Color("#105ba2"),
	"filament": Color("#080866"),
	"bias": 0.25,
	# Planet Defaults for Candidate (Corresponds to MID approach ≈ 0.33)
	"approach_progress": 0.33,
	"planet_x": 220.0,
	"planet_y": -80.0,
	"planet_scale": 1.15,
	"nebula_depth": 0.50,
	"planet_opacity": 1.00,
	"planet_glow": 1.40,
	"halo_intensity": 1.20,
	"halo_radius": 1.28,
	"halo_softness": 0.40,
	"fg_occlusion": 0.75,
	"edge_fade": 0.02,
	# Geological Life & Emissive Defaults
	"breath_amount": 0.12,
	"breath_speed": 0.25,
	"lava_base": 1.40,
	"lava_pulse_amount": 0.25,
	"lava_pulse_speed": 0.55,
	"lava_selectivity": 1.60
}

func _ready() -> void:
	if nebula_far_rect and nebula_far_rect.material is ShaderMaterial:
		nebula_far_mat = nebula_far_rect.material as ShaderMaterial
	if nebula_near_rect and nebula_near_rect.material is ShaderMaterial:
		nebula_near_mat = nebula_near_rect.material as ShaderMaterial
	if planet_rect and planet_rect.material is ShaderMaterial:
		planet_mat = planet_rect.material as ShaderMaterial
	
	_connect_ui()
	apply_metal_candidate()

func _process(delta: float) -> void:
	if not is_paused:
		var spd = slider_speed.value if slider_speed else 1.15
		accumulated_time += delta * spd
		_set_nebula_param("u_time", accumulated_time)
		if planet_mat:
			planet_mat.set_shader_parameter("u_time", accumulated_time)
	
	if copy_feedback_timer > 0.0:
		copy_feedback_timer -= delta
		if copy_feedback_timer <= 0.0 and btn_copy_profile:
			btn_copy_profile.text = "COPY PROFILE"
	
	_process_wave_interpolation(delta)
	_process_auto_wave(delta)
	_process_auto_approach(delta)
	_update_debug_text()

func _update_debug_text() -> void:
	if debug_label:
		var fps = Engine.get_frames_per_second()
		var state_str = "PAUSED" if is_paused else "RUNNING"
		var wave_state = "AUTO" if auto_wave_active else ("INTERP" if wave_interp_active else "MANUAL")
		var appr_state = "AUTO" if auto_approach_active else "MANUAL"
		var prog = slider_approach.value if slider_approach else 0.0
		var mask_str = " | MASK: ON" if is_showing_lava_mask else ""
		debug_label.text = "FPS: %d | Time: %.2fs | State: %s\nProfile: %s | Wave: %s | Appr: %s (%.2f)%s" % [
			fps, accumulated_time, state_str, current_profile_name, wave_state, appr_state, prog, mask_str
		]

# ==============================================================================
# UI WIRING
# ==============================================================================
func _connect_ui() -> void:
	# Nebula Color Pickers
	if picker_dark:
		picker_dark.color_changed.connect(func(c): 
			_on_color_changed("base_dark_color", c, val_dark)
			_refresh_profile_text()
		)
	if picker_energy_a:
		picker_energy_a.color_changed.connect(func(c): 
			_on_color_changed("energy_color_a", c, val_energy_a)
			_refresh_profile_text()
		)
	if picker_energy_b:
		picker_energy_b.color_changed.connect(func(c): 
			_on_color_changed("energy_color_b", c, val_energy_b)
			_refresh_profile_text()
		)
	if picker_filament:
		picker_filament.color_changed.connect(func(c): 
			_on_color_changed("filament_color", c, val_filament)
			_refresh_profile_text()
		)
	if slider_bias:
		slider_bias.value_changed.connect(func(v): 
			_on_nebula_param_changed("energy_color_bias", v, val_bias, "%.2f")
			_refresh_profile_text()
		)
	
	# Nebula Structural Sliders
	if slider_speed:
		slider_speed.value_changed.connect(func(v): 
			_on_nebula_param_changed("forward_speed", v, val_speed, "%.2f")
			_refresh_profile_text()
		)
	if slider_density:
		slider_density.value_changed.connect(func(v): 
			_on_nebula_param_changed("cloud_density", v, val_density, "%.2f")
			_refresh_profile_text()
		)
	if slider_depth:
		slider_depth.value_changed.connect(func(v): 
			_on_nebula_param_changed("depth_range", v, val_depth, "%.1f")
			_refresh_profile_text()
		)
	if slider_slices:
		slider_slices.value_changed.connect(func(v): 
			_set_nebula_param("layer_slices", int(v))
			if val_slices:
				val_slices.text = "%d" % int(v)
			_refresh_profile_text()
		)
	if slider_scale:
		slider_scale.value_changed.connect(func(v): 
			_on_nebula_param_changed("cloud_scale", v, val_scale, "%.2f")
			_refresh_profile_text()
		)
	if slider_scale_var:
		slider_scale_var.value_changed.connect(func(v): 
			_on_nebula_param_changed("scale_variation", v, val_scale_var, "%.2f")
			_refresh_profile_text()
		)
	if slider_drift:
		slider_drift.value_changed.connect(func(v): 
			_on_nebula_param_changed("lateral_drift", v, val_drift, "%.2f")
			_refresh_profile_text()
		)
	if slider_rotation:
		slider_rotation.value_changed.connect(func(v): 
			_on_nebula_param_changed("rotation_speed", v, val_rotation, "%.2f")
			_refresh_profile_text()
		)
	if slider_opacity:
		slider_opacity.value_changed.connect(func(v): 
			_on_nebula_param_changed("cloud_opacity", v, val_opacity, "%.2f")
			_refresh_profile_text()
		)
	if slider_contrast:
		slider_contrast.value_changed.connect(func(v): 
			_on_nebula_param_changed("cloud_contrast", v, val_contrast, "%.2f")
			_refresh_profile_text()
		)
	if slider_emission:
		slider_emission.value_changed.connect(func(v): 
			_on_nebula_param_changed("cloud_emission", v, val_emission, "%.2f")
			_refresh_profile_text()
		)
	if slider_detail_scale:
		slider_detail_scale.value_changed.connect(func(v): 
			_on_nebula_param_changed("detail_scale", v, val_detail_scale, "%.2f")
			_refresh_profile_text()
		)
	if slider_detail_str:
		slider_detail_str.value_changed.connect(func(v): 
			_on_nebula_param_changed("detail_strength", v, val_detail_str, "%.2f")
			_refresh_profile_text()
		)
	if slider_deformation:
		slider_deformation.value_changed.connect(func(v): 
			_on_nebula_param_changed("deformation", v, val_deformation, "%.2f")
			_refresh_profile_text()
		)
	if slider_calm_radius:
		slider_calm_radius.value_changed.connect(func(v): 
			_on_nebula_param_changed("center_calm_radius", v, val_calm_radius, "%.2f")
			_refresh_profile_text()
		)
	if slider_calm_softness:
		slider_calm_softness.value_changed.connect(func(v): 
			_on_nebula_param_changed("center_calm_softness", v, val_calm_softness, "%.2f")
			_refresh_profile_text()
		)
	if slider_peripheral:
		slider_peripheral.value_changed.connect(func(v): 
			_on_nebula_param_changed("peripheral_intensity", v, val_peripheral, "%.2f")
			_refresh_profile_text()
		)
	if slider_master:
		slider_master.value_changed.connect(func(v): 
			_on_nebula_param_changed("master_intensity", v, val_master, "%.2f")
			_refresh_profile_text()
		)
	
	# Approach Progress Slider
	if slider_approach:
		slider_approach.value_changed.connect(func(v):
			if not is_updating_from_approach:
				set_approach_progress(v)
			if val_approach: val_approach.text = "%.2f" % v
			_refresh_profile_text()
		)
	
	# Planet Composition Sliders
	if slider_planet_x:
		slider_planet_x.value_changed.connect(func(v):
			_update_planet_transform()
			if val_planet_x: val_planet_x.text = "%.1f" % v
			_refresh_profile_text()
		)
	if slider_planet_y:
		slider_planet_y.value_changed.connect(func(v):
			_update_planet_transform()
			if val_planet_y: val_planet_y.text = "%.1f" % v
			_refresh_profile_text()
		)
	if slider_planet_scale:
		slider_planet_scale.value_changed.connect(func(v):
			_update_planet_transform()
			if val_planet_scale: val_planet_scale.text = "%.2f" % v
			_refresh_profile_text()
		)
	if slider_planet_opacity:
		slider_planet_opacity.value_changed.connect(func(v):
			_on_planet_param_changed("planet_opacity", v, val_planet_opacity, "%.2f")
			_refresh_profile_text()
		)
	if slider_planet_glow:
		slider_planet_glow.value_changed.connect(func(v):
			_on_planet_param_changed("planet_glow_intensity", v, val_planet_glow, "%.2f")
			_refresh_profile_text()
		)
	if slider_halo_intensity:
		slider_halo_intensity.value_changed.connect(func(v):
			_on_planet_param_changed("halo_intensity", v, val_halo_intensity, "%.2f")
			_refresh_profile_text()
		)
	if slider_halo_radius:
		slider_halo_radius.value_changed.connect(func(v):
			_on_planet_param_changed("halo_radius", v, val_halo_radius, "%.2f")
			_refresh_profile_text()
		)
	if slider_halo_softness:
		slider_halo_softness.value_changed.connect(func(v):
			_on_planet_param_changed("halo_softness", v, val_halo_softness, "%.2f")
			_refresh_profile_text()
		)
	if slider_edge_fade:
		slider_edge_fade.value_changed.connect(func(v):
			_on_planet_param_changed("edge_fade", v, val_edge_fade, "%.2f")
			_refresh_profile_text()
		)
	
	# Geological Life & Emissive Sliders
	if slider_breath_amount:
		slider_breath_amount.value_changed.connect(func(v):
			_on_planet_param_changed("planet_breath_amount", v, val_breath_amount, "%.2f")
			_refresh_profile_text()
		)
	if slider_breath_speed:
		slider_breath_speed.value_changed.connect(func(v):
			_on_planet_param_changed("planet_breath_speed", v, val_breath_speed, "%.2f")
			_refresh_profile_text()
		)
	if slider_lava_base:
		slider_lava_base.value_changed.connect(func(v):
			_on_planet_param_changed("lava_emission_base", v, val_lava_base, "%.2f")
			_refresh_profile_text()
		)
	if slider_lava_pulse_amount:
		slider_lava_pulse_amount.value_changed.connect(func(v):
			_on_planet_param_changed("lava_pulse_amount", v, val_lava_pulse_amount, "%.2f")
			_refresh_profile_text()
		)
	if slider_lava_pulse_speed:
		slider_lava_pulse_speed.value_changed.connect(func(v):
			_on_planet_param_changed("lava_pulse_speed", v, val_lava_pulse_speed, "%.2f")
			_refresh_profile_text()
		)
	if slider_lava_selectivity:
		slider_lava_selectivity.value_changed.connect(func(v):
			_on_planet_param_changed("lava_selectivity", v, val_lava_selectivity, "%.2f")
			_refresh_profile_text()
		)
	
	# Depth Compositing Sliders
	if slider_nebula_depth:
		slider_nebula_depth.value_changed.connect(func(v):
			_update_depth_split(v)
			if val_nebula_depth: val_nebula_depth.text = "%.2f" % v
			_refresh_profile_text()
		)
	if slider_fg_occlusion:
		slider_fg_occlusion.value_changed.connect(func(v):
			if nebula_near_mat:
				nebula_near_mat.set_shader_parameter("foreground_occlusion", v)
			if val_fg_occlusion: val_fg_occlusion.text = "%.2f" % v
			_refresh_profile_text()
		)
	
	# Wave Buttons
	if btn_wave1: btn_wave1.pressed.connect(func(): trigger_wave(1))
	if btn_wave2: btn_wave2.pressed.connect(func(): trigger_wave(2))
	if btn_wave3: btn_wave3.pressed.connect(func(): trigger_wave(3))
	if btn_wave4: btn_wave4.pressed.connect(func(): trigger_wave(4))
	if btn_auto_wave: btn_auto_wave.pressed.connect(toggle_auto_wave)
	
	# Planet Position Helpers (Mapped directly to continuous sample points)
	if btn_plnt_far: btn_plnt_far.pressed.connect(func(): set_approach_progress(0.00))
	if btn_plnt_mid: btn_plnt_mid.pressed.connect(func(): set_approach_progress(0.33))
	if btn_plnt_close: btn_plnt_close.pressed.connect(func(): set_approach_progress(0.66))
	if btn_plnt_huge: btn_plnt_huge.pressed.connect(func(): set_approach_progress(1.00))
	if btn_auto_approach: btn_auto_approach.pressed.connect(toggle_auto_approach)
	
	# Preset Buttons
	if btn_preset_candidate: btn_preset_candidate.pressed.connect(apply_metal_candidate)
	if btn_preset_def: btn_preset_def.pressed.connect(apply_preset_default)
	if btn_col_violet_cyan: btn_col_violet_cyan.pressed.connect(apply_color_preset_violet_cyan)
	if btn_col_blue_magenta: btn_col_blue_magenta.pressed.connect(apply_color_preset_blue_magenta)
	
	# Actions
	if btn_copy_profile: btn_copy_profile.pressed.connect(copy_profile_to_clipboard)
	if btn_pause: btn_pause.pressed.connect(toggle_pause)
	if btn_lava_mask: btn_lava_mask.pressed.connect(toggle_lava_mask_debug)
	if btn_readability: btn_readability.pressed.connect(toggle_readability_reference)
	if btn_reset: btn_reset.pressed.connect(apply_metal_candidate)

# ==============================================================================
# PARAMETER SETTERS
# ==============================================================================
func _set_nebula_param(param_name: String, val: Variant) -> void:
	if nebula_far_mat:
		nebula_far_mat.set_shader_parameter(param_name, val)
	if nebula_near_mat:
		nebula_near_mat.set_shader_parameter(param_name, val)

func _on_nebula_param_changed(param_name: String, val: float, label: Label, fmt: String) -> void:
	if label:
		label.text = fmt % val
	_set_nebula_param(param_name, val)

func _on_color_changed(param_name: String, col: Color, label: Label) -> void:
	if label:
		label.text = "#" + col.to_html(false).to_upper()
	_set_nebula_param(param_name, col)

func _on_planet_param_changed(param_name: String, val: float, label: Label, fmt: String) -> void:
	if label:
		label.text = fmt % val
	if planet_mat:
		planet_mat.set_shader_parameter(param_name, val)

func _update_planet_transform() -> void:
	if planet_container:
		var px = slider_planet_x.value if slider_planet_x else 220.0
		var py = slider_planet_y.value if slider_planet_y else -80.0
		var sc = slider_planet_scale.value if slider_planet_scale else 1.15
		planet_container.position = Vector2(px, py)
		planet_container.scale = Vector2(sc, sc)

func _update_depth_split(depth_split: float) -> void:
	# Far layer renders from depth_split up to 1.0 (far background)
	if nebula_far_mat:
		nebula_far_mat.set_shader_parameter("slice_depth_min", depth_split)
		nebula_far_mat.set_shader_parameter("slice_depth_max", 1.0)
	# Near layer renders from 0.0 (near camera) up to depth_split
	if nebula_near_mat:
		nebula_near_mat.set_shader_parameter("slice_depth_min", 0.0)
		nebula_near_mat.set_shader_parameter("slice_depth_max", depth_split)

# ==============================================================================
# CONTINUOUS APPROACH PROGRESS AUTHORITY
# ==============================================================================
func set_approach_progress(p: float) -> void:
	var progress = clamp(p, 0.0, 1.0)
	is_updating_from_approach = true
	
	if slider_approach and not is_equal_approx(slider_approach.value, progress):
		slider_approach.value = progress
	if val_approach:
		val_approach.text = "%.2f" % progress
	
	# Smooth continuous spatial curves from FAR (0.0) to HUGE/EDGE (1.0)
	var cur_scale = lerp(0.45, 3.20, progress * (0.4 + 0.6 * progress))
	var cur_x = lerp(140.0, 440.0, progress)
	var cur_y = lerp(-50.0, -140.0, progress)
	var cur_depth = lerp(0.75, 0.15, progress)
	var cur_occ = lerp(0.90, 0.45, progress)
	
	if slider_planet_x: slider_planet_x.value = cur_x
	if slider_planet_y: slider_planet_y.value = cur_y
	if slider_planet_scale: slider_planet_scale.value = cur_scale
	if slider_nebula_depth: slider_nebula_depth.value = cur_depth
	if slider_fg_occlusion: slider_fg_occlusion.value = cur_occ
	
	_update_planet_transform()
	_update_depth_split(cur_depth)
	if nebula_near_mat:
		nebula_near_mat.set_shader_parameter("foreground_occlusion", cur_occ)
	
	is_updating_from_approach = false

func toggle_auto_approach() -> void:
	auto_approach_active = not auto_approach_active
	if btn_auto_approach:
		btn_auto_approach.text = "APPR: ON" if auto_approach_active else "APPR: OFF"
	if auto_approach_active:
		auto_approach_timer = (slider_approach.value if slider_approach else 0.0) * APPROACH_CYCLE_TIME

func _process_auto_approach(delta: float) -> void:
	if not auto_approach_active:
		return
	
	auto_approach_timer += delta
	var t = fmod(auto_approach_timer, APPROACH_CYCLE_TIME) / APPROACH_CYCLE_TIME
	set_approach_progress(t)

# ==============================================================================
# LAVA MASK DEBUG VIEW
# ==============================================================================
func toggle_lava_mask_debug() -> void:
	is_showing_lava_mask = not is_showing_lava_mask
	if planet_mat:
		planet_mat.set_shader_parameter("show_lava_mask", is_showing_lava_mask)
	if btn_lava_mask:
		btn_lava_mask.text = "LAVA MASK: ON (M)" if is_showing_lava_mask else "LAVA MASK: OFF (M)"

# ==============================================================================
# PROFILE SERIALIZATION & CLIPBOARD EXPORT
# ==============================================================================
func _build_profile_text() -> String:
	var spd = slider_speed.value if slider_speed else 1.15
	var den = slider_density.value if slider_density else 1.10
	var dep = slider_depth.value if slider_depth else 46.0
	var sli = int(slider_slices.value) if slider_slices else 13
	var sca = slider_scale.value if slider_scale else 1.60
	var scv = slider_scale_var.value if slider_scale_var else 0.80
	var drf = slider_drift.value if slider_drift else 0.60
	var rot = slider_rotation.value if slider_rotation else 0.60
	var opa = slider_opacity.value if slider_opacity else 0.30
	var con = slider_contrast.value if slider_contrast else 1.15
	var emi = slider_emission.value if slider_emission else 2.50
	var dts = slider_detail_scale.value if slider_detail_scale else 2.20
	var dtt = slider_detail_str.value if slider_detail_str else 0.75
	var dfm = slider_deformation.value if slider_deformation else 0.75
	var clr = slider_calm_radius.value if slider_calm_radius else 0.48
	var cls = slider_calm_softness.value if slider_calm_softness else 0.49
	var per = slider_peripheral.value if slider_peripheral else 1.45
	var mas = slider_master.value if slider_master else 1.10
	
	var c_dark = "#" + (picker_dark.color if picker_dark else Color("#070217")).to_html(false).to_upper()
	var c_ea = "#" + (picker_energy_a.color if picker_energy_a else Color("#731fbf")).to_html(false).to_upper()
	var c_eb = "#" + (picker_energy_b.color if picker_energy_b else Color("#105ba2")).to_html(false).to_upper()
	var c_fil = "#" + (picker_filament.color if picker_filament else Color("#080866")).to_html(false).to_upper()
	var bias = slider_bias.value if slider_bias else 0.25
	
	# Planet & Approach values
	var appr = slider_approach.value if slider_approach else 0.33
	var px = slider_planet_x.value if slider_planet_x else 220.0
	var py = slider_planet_y.value if slider_planet_y else -80.0
	var p_scale = slider_planet_scale.value if slider_planet_scale else 1.15
	var p_depth = slider_nebula_depth.value if slider_nebula_depth else 0.50
	var p_opac = slider_planet_opacity.value if slider_planet_opacity else 1.00
	var p_glow = slider_planet_glow.value if slider_planet_glow else 1.40
	var h_int = slider_halo_intensity.value if slider_halo_intensity else 1.20
	var h_rad = slider_halo_radius.value if slider_halo_radius else 1.28
	var h_sft = slider_halo_softness.value if slider_halo_softness else 0.40
	var fg_occ = slider_fg_occlusion.value if slider_fg_occlusion else 0.75
	var p_edge = slider_edge_fade.value if slider_edge_fade else 0.02
	
	# Geological Life & Emissive values
	var br_amt = slider_breath_amount.value if slider_breath_amount else 0.12
	var br_spd = slider_breath_speed.value if slider_breath_speed else 0.25
	var lv_base = slider_lava_base.value if slider_lava_base else 1.40
	var lv_p_amt = slider_lava_pulse_amount.value if slider_lava_pulse_amount else 0.25
	var lv_p_spd = slider_lava_pulse_speed.value if slider_lava_pulse_speed else 0.55
	var lv_sel = slider_lava_selectivity.value if slider_lava_selectivity else 1.60
	
	var lines = [
		"STAGE2_NEBULA_PROFILE",
		"Speed=%.2f" % spd,
		"Density=%.2f" % den,
		"DepthRange=%.1f" % dep,
		"LayerSlices=%d" % sli,
		"Scale=%.2f" % sca,
		"ScaleVariation=%.2f" % scv,
		"LateralDrift=%.2f" % drf,
		"RotationSpeed=%.2f" % rot,
		"Opacity=%.2f" % opa,
		"Contrast=%.2f" % con,
		"Emission=%.2f" % emi,
		"DetailScale=%.2f" % dts,
		"DetailStrength=%.2f" % dtt,
		"Deformation=%.2f" % dfm,
		"CalmRadius=%.2f" % clr,
		"CalmSoftness=%.2f" % cls,
		"PeripheralIntensity=%.2f" % per,
		"MasterIntensity=%.2f" % mas,
		"BaseDark=%s" % c_dark,
		"EnergyA=%s" % c_ea,
		"EnergyB=%s" % c_eb,
		"Filament=%s" % c_fil,
		"EnergyBias=%.2f" % bias,
		"",
		"PLANET",
		"ApproachProgress=%.2f" % appr,
		"X=%.1f" % px,
		"Y=%.1f" % py,
		"Scale=%.2f" % p_scale,
		"NebulaDepth=%.2f" % p_depth,
		"Opacity=%.2f" % p_opac,
		"GlowIntensity=%.2f" % p_glow,
		"HaloIntensity=%.2f" % h_int,
		"HaloRadius=%.2f" % h_rad,
		"HaloSoftness=%.2f" % h_sft,
		"ForegroundOcclusion=%.2f" % fg_occ,
		"EdgeFade=%.2f" % p_edge,
		"",
		"PLANET_LIFE",
		"BreathAmount=%.2f" % br_amt,
		"BreathSpeed=%.2f" % br_spd,
		"LavaEmissionBase=%.2f" % lv_base,
		"LavaPulseAmount=%.2f" % lv_p_amt,
		"LavaPulseSpeed=%.2f" % lv_p_spd,
		"LavaSelectivity=%.2f" % lv_sel
	]
	return "\n".join(lines)

func _refresh_profile_text() -> void:
	if profile_text_edit:
		profile_text_edit.text = _build_profile_text()

func copy_profile_to_clipboard() -> void:
	var txt = _build_profile_text()
	DisplayServer.clipboard_set(txt)
	if btn_copy_profile:
		btn_copy_profile.text = "COPIED!"
		copy_feedback_timer = 1.8

# ==============================================================================
# PRESETS & PROFILES
# ==============================================================================
func apply_metal_candidate() -> void:
	current_profile_name = "METAL CANDIDATE"
	_apply_dict_values(CANDIDATE_PROFILE)
	_refresh_profile_text()

func apply_preset_default() -> void:
	current_profile_name = "DEFAULT"
	_apply_dict_values({
		"speed": 0.80,
		"density": 1.00,
		"depth": 45.0,
		"slices": 14,
		"scale": 1.10,
		"scale_var": 0.60,
		"drift": 0.40,
		"rotation": 0.25,
		"opacity": 0.75,
		"contrast": 1.80,
		"emission": 1.50,
		"detail_scale": 2.40,
		"detail_str": 0.85,
		"deformation": 0.50,
		"calm_radius": 0.32,
		"calm_softness": 0.45,
		"peripheral": 1.30,
		"master": 1.00,
		"dark_color": Color("#03050b"),
		"energy_a": Color("#731fbf"),
		"energy_b": Color("#26b3f2"),
		"filament": Color("#d8f2ff"),
		"bias": 0.00,
		"approach_progress": 0.33,
		"planet_x": 220.0,
		"planet_y": -80.0,
		"planet_scale": 1.15,
		"nebula_depth": 0.50,
		"planet_opacity": 1.00,
		"planet_glow": 1.40,
		"halo_intensity": 1.20,
		"halo_radius": 1.28,
		"halo_softness": 0.40,
		"fg_occlusion": 0.75,
		"edge_fade": 0.02,
		"breath_amount": 0.12,
		"breath_speed": 0.25,
		"lava_base": 1.40,
		"lava_pulse_amount": 0.25,
		"lava_pulse_speed": 0.55,
		"lava_selectivity": 1.60
	})
	_refresh_profile_text()

func apply_color_preset_violet_cyan() -> void:
	_apply_colors(Color("#03050b"), Color("#731fbf"), Color("#26b3f2"), Color("#d8f2ff"), 0.0)
	_refresh_profile_text()

func apply_color_preset_blue_magenta() -> void:
	_apply_colors(Color("#020614"), Color("#1f45bf"), Color("#d91a8c"), Color("#f2a6e0"), 0.1)
	_refresh_profile_text()

func _apply_colors(dark: Color, ea: Color, eb: Color, fil: Color, bias: float) -> void:
	if picker_dark:
		picker_dark.color = dark
		_on_color_changed("base_dark_color", dark, val_dark)
	if picker_energy_a:
		picker_energy_a.color = ea
		_on_color_changed("energy_color_a", ea, val_energy_a)
	if picker_energy_b:
		picker_energy_b.color = eb
		_on_color_changed("energy_color_b", eb, val_energy_b)
	if picker_filament:
		picker_filament.color = fil
		_on_color_changed("filament_color", fil, val_filament)
	if slider_bias:
		slider_bias.value = bias
		_on_nebula_param_changed("energy_color_bias", bias, val_bias, "%.2f")

func _apply_dict_values(dict: Dictionary) -> void:
	# Nebula values
	if slider_speed and dict.has("speed"): slider_speed.value = dict["speed"]
	if slider_density and dict.has("density"): slider_density.value = dict["density"]
	if slider_depth and dict.has("depth"): slider_depth.value = dict["depth"]
	if slider_slices and dict.has("slices"): slider_slices.value = dict["slices"]
	if slider_scale and dict.has("scale"): slider_scale.value = dict["scale"]
	if slider_scale_var and dict.has("scale_var"): slider_scale_var.value = dict["scale_var"]
	if slider_drift and dict.has("drift"): slider_drift.value = dict["drift"]
	if slider_rotation and dict.has("rotation"): slider_rotation.value = dict["rotation"]
	if slider_opacity and dict.has("opacity"): slider_opacity.value = dict["opacity"]
	if slider_contrast and dict.has("contrast"): slider_contrast.value = dict["contrast"]
	if slider_emission and dict.has("emission"): slider_emission.value = dict["emission"]
	if slider_detail_scale and dict.has("detail_scale"): slider_detail_scale.value = dict["detail_scale"]
	if slider_detail_str and dict.has("detail_str"): slider_detail_str.value = dict["detail_str"]
	if slider_deformation and dict.has("deformation"): slider_deformation.value = dict["deformation"]
	if slider_calm_radius and dict.has("calm_radius"): slider_calm_radius.value = dict["calm_radius"]
	if slider_calm_softness and dict.has("calm_softness"): slider_calm_softness.value = dict["calm_softness"]
	if slider_peripheral and dict.has("peripheral"): slider_peripheral.value = dict["peripheral"]
	if slider_master and dict.has("master"): slider_master.value = dict["master"]
	
	if dict.has("dark_color") and dict.has("energy_a") and dict.has("energy_b") and dict.has("filament") and dict.has("bias"):
		_apply_colors(dict["dark_color"], dict["energy_a"], dict["energy_b"], dict["filament"], dict["bias"])
	
	# Planet values
	if slider_approach and dict.has("approach_progress"):
		slider_approach.value = dict["approach_progress"]
		if val_approach: val_approach.text = "%.2f" % dict["approach_progress"]
	
	if slider_planet_x and dict.has("planet_x"): slider_planet_x.value = dict["planet_x"]
	if slider_planet_y and dict.has("planet_y"): slider_planet_y.value = dict["planet_y"]
	if slider_planet_scale and dict.has("planet_scale"): slider_planet_scale.value = dict["planet_scale"]
	if slider_planet_opacity and dict.has("planet_opacity"): slider_planet_opacity.value = dict["planet_opacity"]
	if slider_planet_glow and dict.has("planet_glow"): slider_planet_glow.value = dict["planet_glow"]
	if slider_halo_intensity and dict.has("halo_intensity"): slider_halo_intensity.value = dict["halo_intensity"]
	if slider_halo_radius and dict.has("halo_radius"): slider_halo_radius.value = dict["halo_radius"]
	if slider_halo_softness and dict.has("halo_softness"): slider_halo_softness.value = dict["halo_softness"]
	if slider_edge_fade and dict.has("edge_fade"): slider_edge_fade.value = dict["edge_fade"]
	if slider_nebula_depth and dict.has("nebula_depth"): slider_nebula_depth.value = dict["nebula_depth"]
	if slider_fg_occlusion and dict.has("fg_occlusion"): slider_fg_occlusion.value = dict["fg_occlusion"]
	
	# Geological Life & Emissive values
	if slider_breath_amount and dict.has("breath_amount"):
		slider_breath_amount.value = dict["breath_amount"]
		_on_planet_param_changed("planet_breath_amount", dict["breath_amount"], val_breath_amount, "%.2f")
	if slider_breath_speed and dict.has("breath_speed"):
		slider_breath_speed.value = dict["breath_speed"]
		_on_planet_param_changed("planet_breath_speed", dict["breath_speed"], val_breath_speed, "%.2f")
	if slider_lava_base and dict.has("lava_base"):
		slider_lava_base.value = dict["lava_base"]
		_on_planet_param_changed("lava_emission_base", dict["lava_base"], val_lava_base, "%.2f")
	if slider_lava_pulse_amount and dict.has("lava_pulse_amount"):
		slider_lava_pulse_amount.value = dict["lava_pulse_amount"]
		_on_planet_param_changed("lava_pulse_amount", dict["lava_pulse_amount"], val_lava_pulse_amount, "%.2f")
	if slider_lava_pulse_speed and dict.has("lava_pulse_speed"):
		slider_lava_pulse_speed.value = dict["lava_pulse_speed"]
		_on_planet_param_changed("lava_pulse_speed", dict["lava_pulse_speed"], val_lava_pulse_speed, "%.2f")
	if slider_lava_selectivity and dict.has("lava_selectivity"):
		slider_lava_selectivity.value = dict["lava_selectivity"]
		_on_planet_param_changed("lava_selectivity", dict["lava_selectivity"], val_lava_selectivity, "%.2f")
	
	_update_planet_transform()
	if slider_nebula_depth:
		_update_depth_split(slider_nebula_depth.value)

# ==============================================================================
# WAVE EVOLUTION PREVIEWS (Modifies ONLY EnergyBias, CalmRadius, CalmSoftness)
# ==============================================================================
func trigger_wave(wave_num: int) -> void:
	var idx = clamp(wave_num - 1, 0, 3)
	var target = WAVE_TARGETS[idx]
	
	wave_start_bias = slider_bias.value if slider_bias else 0.0
	wave_start_r = slider_calm_radius.value if slider_calm_radius else 0.48
	wave_start_s = slider_calm_softness.value if slider_calm_softness else 0.49
	
	wave_target_bias = target["bias"]
	wave_target_r = target["calm_r"]
	wave_target_s = target["calm_s"]
	
	wave_interp_timer = 0.0
	wave_interp_duration = WAVE_TRANSITION_TIME
	wave_interp_active = true

func _process_wave_interpolation(delta: float) -> void:
	if not wave_interp_active:
		return
	
	wave_interp_timer += delta
	var t = clamp(wave_interp_timer / wave_interp_duration, 0.0, 1.0)
	# Cosine ease-in/out: (1.0 - cos(t * PI)) * 0.5
	var smooth_t = (1.0 - cos(t * PI)) * 0.5
	
	var cur_bias = lerp(wave_start_bias, wave_target_bias, smooth_t)
	var cur_r = lerp(wave_start_r, wave_target_r, smooth_t)
	var cur_s = lerp(wave_start_s, wave_target_s, smooth_t)
	
	if slider_bias: slider_bias.value = cur_bias
	if slider_calm_radius: slider_calm_radius.value = cur_r
	if slider_calm_softness: slider_calm_softness.value = cur_s
	
	if t >= 1.0:
		wave_interp_active = false
		_refresh_profile_text()

func toggle_auto_wave() -> void:
	auto_wave_active = not auto_wave_active
	if btn_auto_wave:
		btn_auto_wave.text = "AUTO: ON" if auto_wave_active else "AUTO: OFF"
	if auto_wave_active:
		auto_wave_timer = 0.0
		auto_wave_from_idx = 0
		auto_wave_to_idx = 1
		trigger_wave(1)

func _process_auto_wave(delta: float) -> void:
	if not auto_wave_active:
		return
	
	auto_wave_timer += delta
	if auto_wave_timer >= (WAVE_TRANSITION_TIME + 2.0):
		auto_wave_timer = 0.0
		auto_wave_to_idx = (auto_wave_to_idx + 1) % 4
		trigger_wave(auto_wave_to_idx + 1)

# ==============================================================================
# ACTIONS
# ==============================================================================
func toggle_pause() -> void:
	is_paused = not is_paused
	if btn_pause:
		btn_pause.text = "RESUME (Space)" if is_paused else "PAUSE (Space)"

func toggle_readability_reference() -> void:
	if readability_layer:
		readability_layer.visible = not readability_layer.visible
		if btn_readability:
			btn_readability.text = "REF: ON (H)" if readability_layer.visible else "REF: OFF"

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE:
			toggle_pause()
		elif event.keycode == KEY_R:
			apply_metal_candidate()
		elif event.keycode == KEY_M:
			toggle_lava_mask_debug()
		elif event.keycode == KEY_1:
			trigger_wave(1)
		elif event.keycode == KEY_2:
			trigger_wave(2)
		elif event.keycode == KEY_3:
			trigger_wave(3)
		elif event.keycode == KEY_4:
			trigger_wave(4)
		elif event.keycode == KEY_H:
			toggle_readability_reference()