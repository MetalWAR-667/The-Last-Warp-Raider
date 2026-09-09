extends Control
class_name Stage3MetalShaderLab

# ==============================================================================
# STAGE 3 VISUAL LAB: METAL SHADER (VORTEX APPROACH EXPERIMENT)
# - Vortex Shader as Primary Warp-Space Visual Medium
# - Analytical Volcanic Planet composited BEHIND vortex with Structural Alpha
# - Subtle light-bending / lens distortion derived from vortex energy
# - Exact Stage 2 -> Stage 3 handoff continuity & W1 -> W4 approach progression
# - Optional flow particles and 3D structure context tests
# ==============================================================================

@onready var shader_rect: ColorRect = $ShaderRect
@onready var readability_layer: Control = $ReadabilityLayer
@onready var debug_label: Label = $UI/Panel/VBox/DebugLabel
@onready var profile_text_edit: TextEdit = $UI/Panel/VBox/ProfileText

# UI Controls - STAGE 2 HANDOFF
@onready var slider_handoff_x: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderHandoffX
@onready var val_handoff_x: Label = $UI/Panel/VBox/Scroll/Grid/ValHandoffX
@onready var slider_handoff_y: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderHandoffY
@onready var val_handoff_y: Label = $UI/Panel/VBox/Scroll/Grid/ValHandoffY
@onready var slider_handoff_scale: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderHandoffScale
@onready var val_handoff_scale: Label = $UI/Panel/VBox/Scroll/Grid/ValHandoffScale

# UI Controls - STAGE 3 APPROACH
@onready var lbl_current_wave: Label = $UI/Panel/VBox/Scroll/Grid/ValCurrentWave
@onready var btn_w1: Button = $UI/Panel/VBox/WaveBtnRow/BtnW1
@onready var btn_w2: Button = $UI/Panel/VBox/WaveBtnRow/BtnW2
@onready var btn_w3: Button = $UI/Panel/VBox/WaveBtnRow/BtnW3
@onready var btn_w4: Button = $UI/Panel/VBox/WaveBtnRow/BtnW4
@onready var btn_next_wave: Button = $UI/Panel/VBox/WaveBtnRow/BtnNextWave

@onready var slider_approach_duration: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderApproachDur
@onready var val_approach_duration: Label = $UI/Panel/VBox/Scroll/Grid/ValApproachDur

@onready var slider_scale_w2: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderScaleW2
@onready var val_scale_w2: Label = $UI/Panel/VBox/Scroll/Grid/ValScaleW2
@onready var slider_scale_w3: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderScaleW3
@onready var val_scale_w3: Label = $UI/Panel/VBox/Scroll/Grid/ValScaleW3
@onready var slider_scale_w4: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderScaleW4
@onready var val_scale_w4: Label = $UI/Panel/VBox/Scroll/Grid/ValScaleW4

# UI Controls - VORTEX KINEMATICS & EVOLUTION
@onready var slider_speed: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderSpeed
@onready var val_speed: Label = $UI/Panel/VBox/Scroll/Grid/ValSpeed
@onready var slider_swirl: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderSwirl
@onready var val_swirl: Label = $UI/Panel/VBox/Scroll/Grid/ValSwirl

# UI Controls - STRUCTURAL OPACITY & RING
@onready var slider_vortex_opacity: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderVortexOpacity
@onready var val_vortex_opacity: Label = $UI/Panel/VBox/Scroll/Grid/ValVortexOpacity
@onready var slider_body_opacity: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderBodyOpacity
@onready var val_body_opacity: Label = $UI/Panel/VBox/Scroll/Grid/ValBodyOpacity
@onready var slider_ring_radius: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderRingRadius
@onready var val_ring_radius: Label = $UI/Panel/VBox/Scroll/Grid/ValRingRadius
@onready var slider_ring_intensity: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderRingIntensity
@onready var val_ring_intensity: Label = $UI/Panel/VBox/Scroll/Grid/ValRingIntensity
@onready var slider_ring_opacity: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderRingOpacity
@onready var val_ring_opacity: Label = $UI/Panel/VBox/Scroll/Grid/ValRingOpacity
@onready var slider_spark_opacity: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderSparkOpacity
@onready var val_spark_opacity: Label = $UI/Panel/VBox/Scroll/Grid/ValSparkOpacity

# UI Controls - REFRACTION & LENS DISTORTION
@onready var slider_lens_distortion: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderLensDistortion
@onready var val_lens_distortion: Label = $UI/Panel/VBox/Scroll/Grid/ValLensDistortion

# UI Controls - PLANET OCCLUSION & APERTURE
@onready var slider_inside_bright: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderInsideBright
@onready var val_inside_bright: Label = $UI/Panel/VBox/Scroll/Grid/ValInsideBright
@onready var slider_inside_opacity: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderInsideOpacity
@onready var val_inside_opacity: Label = $UI/Panel/VBox/Scroll/Grid/ValInsideOpacity
@onready var slider_vortex_over_planet: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderVortexOverPlanet
@onready var val_vortex_over_planet: Label = $UI/Panel/VBox/Scroll/Grid/ValVortexOverPlanet

# Header Actions
@onready var btn_pause: Button = $UI/Panel/VBox/ActionRow/BtnPause
@onready var btn_reset_handoff: Button = $UI/Panel/VBox/ActionRow/BtnResetHandoff
@onready var btn_copy: Button = $UI/Panel/VBox/ActionRow/BtnCopyProfile

# Stage 2 W4 Exact Continuity Baseline Constants
const HANDOFF_PLANET_X: float = 220.0   # Screen pixel coords mapped to UV (220px / 324 -> 0.679)
const HANDOFF_PLANET_Y: float = -70.0   # (-70px / 324 -> -0.216)
const HANDOFF_PLANET_SCALE: float = 1.778 # Normalized radius UV in shader space (matches Stage 2 W4 final scale)

# Authored Wave Evolution Targets (Speed, Swirl, RingRadius, LensDistortion, PlanetScale, PlanetUV_X, PlanetUV_Y)
var WAVE_CONFIGS = [
	# W1: Exact Stage 2 W4 Handoff
	{
		"speed": 0.55,
		"swirl": 2.20,
		"ring_radius": 0.65,
		"lens_distortion": 0.030,
		"planet_scale": 1.778,
		"planet_uv_x": 0.679,
		"planet_uv_y": -0.216
	},
	# W2: Approaching
	{
		"speed": 0.85,
		"swirl": 3.00,
		"ring_radius": 0.60,
		"lens_distortion": 0.050,
		"planet_scale": 2.150,
		"planet_uv_x": 0.520,
		"planet_uv_y": -0.160
	},
	# W3: Strong Compression & Motion
	{
		"speed": 1.25,
		"swirl": 4.10,
		"ring_radius": 0.52,
		"lens_distortion": 0.080,
		"planet_scale": 2.650,
		"planet_uv_x": 0.350,
		"planet_uv_y": -0.100
	},
	# W4: High Energy Final Arrival
	{
		"speed": 1.75,
		"swirl": 5.40,
		"ring_radius": 0.45,
		"lens_distortion": 0.120,
		"planet_scale": 3.200,
		"planet_uv_x": 0.150,
		"planet_uv_y": -0.040
	}
]

var mat: ShaderMaterial
var current_wave_idx: int = 0
var is_paused: bool = false
var elapsed_time: float = 0.0

# Approach Transition Interpolation State
var is_transitioning: bool = false
var transition_timer: float = 0.0
var transition_duration: float = 1.75

var start_planet_uv_x: float = 0.679
var start_planet_uv_y: float = -0.216
var start_planet_scale: float = 1.778
var start_speed: float = 0.55
var start_swirl: float = 2.20
var start_ring_radius: float = 0.65
var start_lens_distortion: float = 0.030

var target_planet_uv_x: float = 0.679
var target_planet_uv_y: float = -0.216
var target_planet_scale: float = 1.778
var target_speed: float = 0.55
var target_swirl: float = 2.20
var target_ring_radius: float = 0.65
var target_lens_distortion: float = 0.030

func _ready() -> void:
	if shader_rect:
		mat = shader_rect.material as ShaderMaterial
	
	var planet_tex = preload("res://assets/Textures/volcanic_planet.png")
	if mat:
		mat.set_shader_parameter("planet_texture", planet_tex)
	
	_connect_ui()
	_apply_preset_w1(true)
	_update_profile_export()

func _connect_ui() -> void:
	# Stage 2 Handoff Sliders
	slider_handoff_x.value_changed.connect(func(v):
		val_handoff_x.text = "%dpx" % int(v)
		WAVE_CONFIGS[0]["planet_uv_x"] = (v / 324.0)
		if current_wave_idx == 0 and not is_transitioning:
			_set_shader_param("planet_center_uv", Vector2(WAVE_CONFIGS[0]["planet_uv_x"], WAVE_CONFIGS[0]["planet_uv_y"]))
		_update_profile_export()
	)
	slider_handoff_y.value_changed.connect(func(v):
		val_handoff_y.text = "%dpx" % int(v)
		WAVE_CONFIGS[0]["planet_uv_y"] = (v / 324.0)
		if current_wave_idx == 0 and not is_transitioning:
			_set_shader_param("planet_center_uv", Vector2(WAVE_CONFIGS[0]["planet_uv_x"], WAVE_CONFIGS[0]["planet_uv_y"]))
		_update_profile_export()
	)
	slider_handoff_scale.value_changed.connect(func(v):
		val_handoff_scale.text = "%.3f" % v
		WAVE_CONFIGS[0]["planet_scale"] = v
		if current_wave_idx == 0 and not is_transitioning:
			_set_shader_param("planet_radius_uv", v)
		_update_profile_export()
	)
	
	# Wave Selection Buttons
	btn_w1.pressed.connect(func(): _start_wave_transition(0))
	btn_w2.pressed.connect(func(): _start_wave_transition(1))
	btn_w3.pressed.connect(func(): _start_wave_transition(2))
	btn_w4.pressed.connect(func(): _start_wave_transition(3))
	btn_next_wave.pressed.connect(func(): _start_wave_transition((current_wave_idx + 1) % 4))
	
	slider_approach_duration.value_changed.connect(func(v):
		transition_duration = v
		val_approach_duration.text = "%.2fs" % v
		_update_profile_export()
	)
	
	slider_scale_w2.value_changed.connect(func(v):
		WAVE_CONFIGS[1]["planet_scale"] = v
		val_scale_w2.text = "%.3f" % v
		if current_wave_idx == 1 and not is_transitioning:
			_set_shader_param("planet_radius_uv", v)
		_update_profile_export()
	)
	slider_scale_w3.value_changed.connect(func(v):
		WAVE_CONFIGS[2]["planet_scale"] = v
		val_scale_w3.text = "%.3f" % v
		if current_wave_idx == 2 and not is_transitioning:
			_set_shader_param("planet_radius_uv", v)
		_update_profile_export()
	)
	slider_scale_w4.value_changed.connect(func(v):
		WAVE_CONFIGS[3]["planet_scale"] = v
		val_scale_w4.text = "%.3f" % v
		if current_wave_idx == 3 and not is_transitioning:
			_set_shader_param("planet_radius_uv", v)
		_update_profile_export()
	)
	
	# Vortex Parameters
	slider_speed.value_changed.connect(func(v):
		val_speed.text = "%.2f" % v
		_set_shader_param("speed", v)
		_update_profile_export()
	)
	slider_swirl.value_changed.connect(func(v):
		val_swirl.text = "%.2f" % v
		_set_shader_param("swirl", v)
		_update_profile_export()
	)
	
	slider_vortex_opacity.value_changed.connect(func(v):
		val_vortex_opacity.text = "%.2f" % v
		_set_shader_param("vortex_opacity", v)
		_update_profile_export()
	)
	slider_body_opacity.value_changed.connect(func(v):
		val_body_opacity.text = "%.2f" % v
		_set_shader_param("body_opacity", v)
		_update_profile_export()
	)
	slider_ring_radius.value_changed.connect(func(v):
		val_ring_radius.text = "%.2f" % v
		_set_shader_param("ring_radius", v)
		_update_profile_export()
	)
	slider_ring_intensity.value_changed.connect(func(v):
		val_ring_intensity.text = "%.2f" % v
		_set_shader_param("ring_intensity", v)
		_update_profile_export()
	)
	slider_ring_opacity.value_changed.connect(func(v):
		val_ring_opacity.text = "%.2f" % v
		_set_shader_param("ring_opacity", v)
		_update_profile_export()
	)
	slider_spark_opacity.value_changed.connect(func(v):
		val_spark_opacity.text = "%.2f" % v
		_set_shader_param("spark_opacity", v)
		_update_profile_export()
	)
	slider_lens_distortion.value_changed.connect(func(v):
		val_lens_distortion.text = "%.3f" % v
		_set_shader_param("lens_distortion_strength", v)
		_update_profile_export()
	)
	
	# Planet Occlusion Controls
	slider_inside_bright.value_changed.connect(func(v):
		val_inside_bright.text = "%.2f" % v
		_set_shader_param("planet_inside_brightness", v)
		_update_profile_export()
	)
	slider_inside_opacity.value_changed.connect(func(v):
		val_inside_opacity.text = "%.2f" % v
		_set_shader_param("planet_inside_opacity", v)
		_update_profile_export()
	)
	slider_vortex_over_planet.value_changed.connect(func(v):
		val_vortex_over_planet.text = "%.2f" % v
		_set_shader_param("vortex_over_planet", v)
		_update_profile_export()
	)
	
	btn_pause.pressed.connect(_toggle_pause)
	btn_reset_handoff.pressed.connect(func(): _apply_preset_w1(true))
	btn_copy.pressed.connect(_copy_profile_to_clipboard)

func _process(delta: float) -> void:
	if not is_paused:
		elapsed_time += delta
		_set_shader_param("u_time", elapsed_time)
		
		if is_transitioning:
			_process_approach_transition(delta)
	
	_update_debug_text()

func _process_approach_transition(delta: float) -> void:
	transition_timer += delta
	var t = clampf(transition_timer / maxf(transition_duration, 0.001), 0.0, 1.0)
	# Smooth cosine easing for natural spaceflight approach
	var ease_t = (1.0 - cos(t * PI)) * 0.5
	
	var cur_x = lerpf(start_planet_uv_x, target_planet_uv_x, ease_t)
	var cur_y = lerpf(start_planet_uv_y, target_planet_uv_y, ease_t)
	var cur_scale = lerpf(start_planet_scale, target_planet_scale, ease_t)
	var cur_speed = lerpf(start_speed, target_speed, ease_t)
	var cur_swirl = lerpf(start_swirl, target_swirl, ease_t)
	var cur_ring_r = lerpf(start_ring_radius, target_ring_radius, ease_t)
	var cur_distortion = lerpf(start_lens_distortion, target_lens_distortion, ease_t)
	
	_set_shader_param("planet_center_uv", Vector2(cur_x, cur_y))
	_set_shader_param("planet_radius_uv", cur_scale)
	_set_shader_param("speed", cur_speed)
	_set_shader_param("swirl", cur_swirl)
	_set_shader_param("ring_radius", cur_ring_r)
	_set_shader_param("lens_distortion_strength", cur_distortion)
	
	# Update active sliders smoothly
	slider_speed.set_value_no_signal(cur_speed)
	val_speed.text = "%.2f" % cur_speed
	slider_swirl.set_value_no_signal(cur_swirl)
	val_swirl.text = "%.2f" % cur_swirl
	slider_ring_radius.set_value_no_signal(cur_ring_r)
	val_ring_radius.text = "%.2f" % cur_ring_r
	slider_lens_distortion.set_value_no_signal(cur_distortion)
	val_lens_distortion.text = "%.3f" % cur_distortion
	
	if t >= 1.0:
		is_transitioning = false

func _start_wave_transition(target_idx: int) -> void:
	var cfg = WAVE_CONFIGS[target_idx]
	current_wave_idx = target_idx
	lbl_current_wave.text = "W%d" % (target_idx + 1)
	
	start_planet_uv_x = mat.get_shader_parameter("planet_center_uv").x if mat else cfg["planet_uv_x"]
	start_planet_uv_y = mat.get_shader_parameter("planet_center_uv").y if mat else cfg["planet_uv_y"]
	start_planet_scale = mat.get_shader_parameter("planet_radius_uv") if mat else cfg["planet_scale"]
	start_speed = slider_speed.value
	start_swirl = slider_swirl.value
	start_ring_radius = slider_ring_radius.value
	start_lens_distortion = slider_lens_distortion.value
	
	target_planet_uv_x = cfg["planet_uv_x"]
	target_planet_uv_y = cfg["planet_uv_y"]
	target_planet_scale = cfg["planet_scale"]
	target_speed = cfg["speed"]
	target_swirl = cfg["swirl"]
	target_ring_radius = cfg["ring_radius"]
	target_lens_distortion = cfg["lens_distortion"]
	
	transition_timer = 0.0
	is_transitioning = true

func _apply_preset_w1(immediate: bool = true) -> void:
	current_wave_idx = 0
	lbl_current_wave.text = "W1 (Handoff)"
	var cfg = WAVE_CONFIGS[0]
	
	slider_handoff_x.value = HANDOFF_PLANET_X
	slider_handoff_y.value = HANDOFF_PLANET_Y
	slider_handoff_scale.value = HANDOFF_PLANET_SCALE
	
	slider_approach_duration.value = 1.75
	
	slider_speed.value = cfg["speed"]
	slider_swirl.value = cfg["swirl"]
	slider_ring_radius.value = cfg["ring_radius"]
	slider_ring_intensity.value = 2.40
	slider_vortex_opacity.value = 0.70
	slider_body_opacity.value = 1.40
	slider_ring_opacity.value = 0.95
	slider_spark_opacity.value = 1.00
	slider_lens_distortion.value = cfg["lens_distortion"]
	
	slider_inside_bright.value = 0.40
	slider_inside_opacity.value = 0.15
	slider_vortex_over_planet.value = 1.10
	
	slider_scale_w2.value = WAVE_CONFIGS[1]["planet_scale"]
	slider_scale_w3.value = WAVE_CONFIGS[2]["planet_scale"]
	slider_scale_w4.value = WAVE_CONFIGS[3]["planet_scale"]
	
	if immediate:
		is_transitioning = false
		_set_shader_param("planet_center_uv", Vector2(cfg["planet_uv_x"], cfg["planet_uv_y"]))
		_set_shader_param("planet_radius_uv", cfg["planet_scale"])
		_set_shader_param("speed", cfg["speed"])
		_set_shader_param("swirl", cfg["swirl"])
		_set_shader_param("ring_radius", cfg["ring_radius"])
		_set_shader_param("ring_intensity", 2.40)
		_set_shader_param("vortex_opacity", 0.70)
		_set_shader_param("body_opacity", 1.40)
		_set_shader_param("ring_opacity", 0.95)
		_set_shader_param("spark_opacity", 1.00)
		_set_shader_param("lens_distortion_strength", cfg["lens_distortion"])
		_set_shader_param("planet_inside_brightness", 0.40)
		_set_shader_param("planet_inside_opacity", 0.15)
		_set_shader_param("vortex_over_planet", 1.10)

func _set_shader_param(param_name: String, val: Variant) -> void:
	if mat:
		mat.set_shader_parameter(param_name, val)

func _toggle_pause() -> void:
	is_paused = not is_paused
	btn_pause.text = "Resume" if is_paused else "Pause"

func _update_debug_text() -> void:
	if debug_label:
		debug_label.text = "STAGE 3 METAL SHADER LAB I\nWave: %s | Time: %.2fs | FPS: %d\nSpeed: %.2f | Swirl: %.2f | Distortion: %.3f" % [
			lbl_current_wave.text,
			elapsed_time,
			Engine.get_frames_per_second(),
			slider_speed.value,
			slider_swirl.value,
			slider_lens_distortion.value
		]

func _update_profile_export() -> void:
	if not profile_text_edit:
		return
	var lines = [
		"STAGE3_VORTEX_APPROACH_PROFILE",
		"",
		"Stage2HandoffPlanetX=%.1f" % slider_handoff_x.value,
		"Stage2HandoffPlanetY=%.1f" % slider_handoff_y.value,
		"Stage2HandoffPlanetScale=%.3f" % slider_handoff_scale.value,
		"",
		"ApproachDuration=%.2f" % slider_approach_duration.value,
		"",
		"W1Speed=%.2f" % WAVE_CONFIGS[0]["speed"],
		"W1Swirl=%.2f" % WAVE_CONFIGS[0]["swirl"],
		"W1RingRadius=%.2f" % WAVE_CONFIGS[0]["ring_radius"],
		"W1LensDistortion=%.3f" % WAVE_CONFIGS[0]["lens_distortion"],
		"",
		"W2PlanetScale=%.3f" % slider_scale_w2.value,
		"W2Speed=%.2f" % WAVE_CONFIGS[1]["speed"],
		"W2Swirl=%.2f" % WAVE_CONFIGS[1]["swirl"],
		"W2RingRadius=%.2f" % WAVE_CONFIGS[1]["ring_radius"],
		"W2LensDistortion=%.3f" % WAVE_CONFIGS[1]["lens_distortion"],
		"",
		"W3PlanetScale=%.3f" % slider_scale_w3.value,
		"W3Speed=%.2f" % WAVE_CONFIGS[2]["speed"],
		"W3Swirl=%.2f" % WAVE_CONFIGS[2]["swirl"],
		"W3RingRadius=%.2f" % WAVE_CONFIGS[2]["ring_radius"],
		"W3LensDistortion=%.3f" % WAVE_CONFIGS[2]["lens_distortion"],
		"",
		"W4PlanetScale=%.3f" % slider_scale_w4.value,
		"W4Speed=%.2f" % WAVE_CONFIGS[3]["speed"],
		"W4Swirl=%.2f" % WAVE_CONFIGS[3]["swirl"],
		"W4RingRadius=%.2f" % WAVE_CONFIGS[3]["ring_radius"],
		"W4LensDistortion=%.3f" % WAVE_CONFIGS[3]["lens_distortion"],
		"",
		"VortexOpacity=%.2f" % slider_vortex_opacity.value,
		"BodyOpacity=%.2f" % slider_body_opacity.value,
		"RingOpacity=%.2f" % slider_ring_opacity.value,
		"SparkOpacity=%.2f" % slider_spark_opacity.value,
		"RingIntensity=%.2f" % slider_ring_intensity.value,
		"",
		"PlanetInsideBrightness=%.2f" % slider_inside_bright.value,
		"PlanetInsideOpacity=%.2f" % slider_inside_opacity.value,
		"VortexOverPlanet=%.2f" % slider_vortex_over_planet.value
	]
	profile_text_edit.text = "\n".join(lines)

func _copy_profile_to_clipboard() -> void:
	if profile_text_edit:
		DisplayServer.clipboard_set(profile_text_edit.text)
		btn_copy.text = "Copied!"
		var t = get_tree().create_timer(1.2)
		t.timeout.connect(func(): if is_instance_valid(btn_copy): btn_copy.text = "Copy Profile")
