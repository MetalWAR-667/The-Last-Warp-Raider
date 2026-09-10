extends Control
class_name RayFanVisualLab

# ==============================================================================
# RAY-FAN VISUAL LAB I — SUNGLASSES MASK + RETINA FILTER + USER MASK LOADER
#
# PURPOSE:
# Isolated visual lab for RAY-FAN sunglasses concept testing against frozen
# Stage 3 visual authority, extended with runtime arbitrary external mask loading.
#
# COMPOSITION ORDER:
# 1. Stage 3 World (reusing production Stage3Visuals / ShaderRect with frozen Stage 3 authority)
# 2. Ray-Fan Retina Filter (fullscreen ColorRect using screen_texture filter shader)
# 3. Readability Layer (mock crosshair, ship bounds, reticle to verify UI stays crisp)
# 4. Ray-Fan Sunglasses Mask (TextureRect displaying default or user-loaded mask, 16:9)
# 5. Lab UI / Tuning Controls + FileDialog Mask Loader
# ==============================================================================

# Nodes
@onready var stage3_rect: ColorRect = $Stage3ShaderRect
@onready var retina_filter_rect: ColorRect = $RetinaFilterRect
@onready var sunglasses_mask: TextureRect = $SunglassesMask
@onready var readability_layer: Control = $ReadabilityLayer

# UI Controls
@onready var btn_toggle_rayfan: Button = $UI/Panel/VBox/HeaderRow/BtnToggleRayFan
@onready var lbl_mode: Label = $UI/Panel/VBox/HeaderRow/LblMode
@onready var debug_label: Label = $UI/Panel/VBox/DebugLabel

# Mask Loader UI
@onready var btn_load_mask: Button = $UI/Panel/VBox/MaskLoaderRow/BtnLoadMask
@onready var btn_reload_mask: Button = $UI/Panel/VBox/MaskLoaderRow/BtnReloadMask
@onready var btn_reset_mask: Button = $UI/Panel/VBox/MaskLoaderRow/BtnResetMask
@onready var lbl_mask_name: Label = $UI/Panel/VBox/LblMaskName
@onready var mask_file_dialog: FileDialog = $MaskFileDialog

# Primary Tuning Sliders (Target ~4 primary controls)
@onready var slider_exposure: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderExposure
@onready var val_exposure: Label = $UI/Panel/VBox/Scroll/Grid/ValExposure

@onready var slider_highlight: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderHighlight
@onready var val_highlight: Label = $UI/Panel/VBox/Scroll/Grid/ValHighlight

@onready var slider_tint_strength: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderTint
@onready var val_tint_strength: Label = $UI/Panel/VBox/Scroll/Grid/ValTint

@onready var slider_glow_attenuation: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderGlowAtten
@onready var val_glow_attenuation: Label = $UI/Panel/VBox/Scroll/Grid/ValGlowAtten

# Wave Preset Buttons
@onready var btn_w1: Button = $UI/Panel/VBox/WaveRow/BtnW1
@onready var btn_w2: Button = $UI/Panel/VBox/WaveRow/BtnW2
@onready var btn_w3: Button = $UI/Panel/VBox/WaveRow/BtnW3
@onready var btn_w4: Button = $UI/Panel/VBox/WaveRow/BtnW4

# Mask placement adjustment sliders (for first-person fitting diagnosis)
@onready var slider_mask_scale: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderMaskScale
@onready var val_mask_scale: Label = $UI/Panel/VBox/Scroll/Grid/ValMaskScale
@onready var slider_mask_offset_y: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderMaskOffsetY
@onready var val_mask_offset_y: Label = $UI/Panel/VBox/Scroll/Grid/ValMaskOffsetY
@onready var slider_mask_opacity: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderMaskOpacity
@onready var val_mask_opacity: Label = $UI/Panel/VBox/Scroll/Grid/ValMaskOpacity

@onready var profile_text_edit: TextEdit = $UI/Panel/VBox/ProfileText
@onready var btn_copy: Button = $UI/Panel/VBox/ActionRow/BtnCopyProfile
@onready var btn_reset: Button = $UI/Panel/VBox/ActionRow/BtnResetDefaults

# Materials
var stage3_mat: ShaderMaterial
var filter_mat: ShaderMaterial

# State
var is_rayfan_on: bool = true
var current_wave_idx: int = 3 # Start on W4 (Hot state: enormous planet, hot ring, max speed)
var elapsed_time: float = 0.0

# Mask State
const DEFAULT_MASK_PATH: String = "res://assets/Textures/ray-fan_sunglasses.png"
var current_mask_path: String = ""
var current_mask_name: String = "ray-fan_sunglasses.png (Default)"
var default_mask_texture: Texture2D = null

# Stage 3 Authoritative Wave Presets (Validated Production Authority)
const WAVE_CONFIGS = [
	{
		"name": "W1",
		"speed": 0.55,
		"swirl": 2.20,
		"ring_radius": 0.65,
		"lens_distortion": 0.030,
		"planet_scale": 1.778,
		"planet_uv_x": 0.679,
		"planet_uv_y": -0.216
	},
	{
		"name": "W2",
		"speed": 0.85,
		"swirl": 3.00,
		"ring_radius": 0.60,
		"lens_distortion": 0.050,
		"planet_scale": 2.150,
		"planet_uv_x": 0.520,
		"planet_uv_y": -0.160
	},
	{
		"name": "W3",
		"speed": 1.25,
		"swirl": 4.10,
		"ring_radius": 0.52,
		"lens_distortion": 0.080,
		"planet_scale": 2.650,
		"planet_uv_x": 0.350,
		"planet_uv_y": -0.100
	},
	{
		"name": "W4 (HOT)",
		"speed": 1.75,
		"swirl": 5.40,
		"ring_radius": 0.45,
		"lens_distortion": 0.120,
		"planet_scale": 3.200,
		"planet_uv_x": 0.150,
		"planet_uv_y": -0.040
	}
]

func _ready() -> void:
	if stage3_rect:
		stage3_mat = stage3_rect.material as ShaderMaterial
	if retina_filter_rect:
		filter_mat = retina_filter_rect.material as ShaderMaterial
	
	# Load Stage 3 volcanic planet texture
	var planet_tex = preload("res://assets/Textures/volcanic_planet.png")
	if stage3_mat:
		stage3_mat.set_shader_parameter("planet_texture", planet_tex)
		# Ensure production structural profile
		stage3_mat.set_shader_parameter("vortex_opacity", 0.70)
		stage3_mat.set_shader_parameter("body_opacity", 1.40)
		stage3_mat.set_shader_parameter("ring_opacity", 0.95)
		stage3_mat.set_shader_parameter("spark_opacity", 1.00)
		stage3_mat.set_shader_parameter("ring_intensity", 2.40)
		stage3_mat.set_shader_parameter("planet_inside_brightness", 0.40)
		stage3_mat.set_shader_parameter("planet_inside_opacity", 0.15)
		stage3_mat.set_shader_parameter("vortex_over_planet", 1.10)

	# Setup Default Mask Texture
	_init_default_mask()
		
	_connect_ui()
	_apply_wave_preset(current_wave_idx) # Start on W4
	_set_rayfan_state(true) # Start ON
	_update_profile_export()

func _init_default_mask() -> void:
	if ResourceLoader.exists(DEFAULT_MASK_PATH):
		default_mask_texture = load(DEFAULT_MASK_PATH)
	else:
		var global_path = ProjectSettings.globalize_path(DEFAULT_MASK_PATH)
		var img = Image.load_from_file(global_path)
		if img:
			var tex = ImageTexture.create_from_image(img)
			tex.resource_path = DEFAULT_MASK_PATH
			default_mask_texture = tex
			
	if sunglasses_mask and default_mask_texture:
		sunglasses_mask.texture = default_mask_texture
	current_mask_path = DEFAULT_MASK_PATH
	current_mask_name = "ray-fan_sunglasses.png (Default)"
	_update_mask_label()

func load_mask_from_file(file_path: String) -> bool:
	if file_path.is_empty():
		return false
		
	var global_path = file_path
	if file_path.begins_with("res://") or file_path.begins_with("user://"):
		global_path = ProjectSettings.globalize_path(file_path)
		
	if not FileAccess.file_exists(global_path) and not FileAccess.file_exists(file_path):
		_show_mask_error("File not found: %s" % file_path.get_file())
		return false
		
	var img = Image.load_from_file(global_path)
	if not img or img.is_empty():
		# Try fallback direct path
		img = Image.load_from_file(file_path)
		
	if not img or img.is_empty():
		_show_mask_error("Failed to decode image: %s" % file_path.get_file())
		return false
		
	var new_tex = ImageTexture.create_from_image(img)
	
	if sunglasses_mask:
		sunglasses_mask.texture = new_tex
		
	current_mask_path = file_path
	current_mask_name = file_path.get_file()
	_update_mask_label()
	_update_mask_transform()
	_update_profile_export()
	return true

func reload_current_mask() -> bool:
	if current_mask_path.is_empty() or current_mask_path == DEFAULT_MASK_PATH:
		if default_mask_texture and sunglasses_mask:
			sunglasses_mask.texture = default_mask_texture
			_update_mask_label()
		return true
	return load_mask_from_file(current_mask_path)

func reset_to_default_mask() -> void:
	if default_mask_texture and sunglasses_mask:
		sunglasses_mask.texture = default_mask_texture
	current_mask_path = DEFAULT_MASK_PATH
	current_mask_name = "ray-fan_sunglasses.png (Default)"
	_update_mask_label()
	_update_mask_transform()
	_update_profile_export()

func _update_mask_label() -> void:
	if lbl_mask_name:
		lbl_mask_name.text = "MASK: %s" % current_mask_name
		lbl_mask_name.modulate = Color(0.3, 1.8, 2.5, 1.0)

func _show_mask_error(err_msg: String) -> void:
	if lbl_mask_name:
		lbl_mask_name.text = "ERROR: %s" % err_msg
		lbl_mask_name.modulate = Color(3.0, 0.4, 0.3, 1.0)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE or event.keycode == KEY_TAB or event.keycode == KEY_R:
			_toggle_rayfan()
		elif event.keycode == KEY_1:
			_apply_wave_preset(0)
		elif event.keycode == KEY_2:
			_apply_wave_preset(1)
		elif event.keycode == KEY_3:
			_apply_wave_preset(2)
		elif event.keycode == KEY_4:
			_apply_wave_preset(3)

func _process(delta: float) -> void:
	elapsed_time += delta
	if stage3_mat:
		stage3_mat.set_shader_parameter("u_time", elapsed_time)
	_update_debug_text()

func _connect_ui() -> void:
	btn_toggle_rayfan.pressed.connect(_toggle_rayfan)
	
	btn_w1.pressed.connect(func(): _apply_wave_preset(0))
	btn_w2.pressed.connect(func(): _apply_wave_preset(1))
	btn_w3.pressed.connect(func(): _apply_wave_preset(2))
	btn_w4.pressed.connect(func(): _apply_wave_preset(3))
	
	# Mask Loader Actions
	if btn_load_mask:
		btn_load_mask.pressed.connect(func():
			if mask_file_dialog:
				mask_file_dialog.popup_centered(Vector2i(700, 500))
		)
	if btn_reload_mask:
		btn_reload_mask.pressed.connect(func(): reload_current_mask())
	if btn_reset_mask:
		btn_reset_mask.pressed.connect(func(): reset_to_default_mask())
		
	if mask_file_dialog:
		mask_file_dialog.file_selected.connect(func(path: String):
			load_mask_from_file(path)
		)
	
	slider_exposure.value_changed.connect(func(v):
		val_exposure.text = "%.2f" % v
		if filter_mat:
			filter_mat.set_shader_parameter("exposure", v)
		_update_profile_export()
	)
	
	slider_highlight.value_changed.connect(func(v):
		val_highlight.text = "%.2f" % v
		if filter_mat:
			filter_mat.set_shader_parameter("highlight_compression", v)
		_update_profile_export()
	)
	
	slider_tint_strength.value_changed.connect(func(v):
		val_tint_strength.text = "%.2f" % v
		if filter_mat:
			filter_mat.set_shader_parameter("tint_strength", v)
		_update_profile_export()
	)
	
	slider_glow_attenuation.value_changed.connect(func(v):
		val_glow_attenuation.text = "%.2f" % v
		if filter_mat:
			filter_mat.set_shader_parameter("glow_attenuation", v)
		_update_profile_export()
	)
	
	slider_mask_scale.value_changed.connect(func(v):
		val_mask_scale.text = "%.2f" % v
		_update_mask_transform()
		_update_profile_export()
	)
	
	slider_mask_offset_y.value_changed.connect(func(v):
		val_mask_offset_y.text = "%dpx" % int(v)
		_update_mask_transform()
		_update_profile_export()
	)
	
	slider_mask_opacity.value_changed.connect(func(v):
		val_mask_opacity.text = "%.2f" % v
		if sunglasses_mask:
			sunglasses_mask.modulate.a = v if is_rayfan_on else 0.0
		_update_profile_export()
	)
	
	btn_copy.pressed.connect(_copy_profile_to_clipboard)
	btn_reset.pressed.connect(_reset_to_defaults)

func _toggle_rayfan() -> void:
	_set_rayfan_state(not is_rayfan_on)

func _set_rayfan_state(enable: bool) -> void:
	is_rayfan_on = enable
	if retina_filter_rect:
		retina_filter_rect.visible = is_rayfan_on
		if filter_mat:
			filter_mat.set_shader_parameter("filter_enabled", is_rayfan_on)
	
	if sunglasses_mask:
		sunglasses_mask.visible = is_rayfan_on
		if is_rayfan_on:
			sunglasses_mask.modulate.a = slider_mask_opacity.value
		else:
			sunglasses_mask.modulate.a = 0.0
			
	if lbl_mode:
		if is_rayfan_on:
			lbl_mode.text = "RAY-FAN: ON [PROTECTED]"
			lbl_mode.modulate = Color(0.2, 2.5, 1.2)
			btn_toggle_rayfan.text = "SWITCH TO OFF (RETINA MELT)"
		else:
			lbl_mode.text = "RAY-FAN: OFF [RETINA MELT]"
			lbl_mode.modulate = Color(3.0, 0.4, 0.3)
			btn_toggle_rayfan.text = "SWITCH TO ON (RAY-FAN)"

func _apply_wave_preset(idx: int) -> void:
	current_wave_idx = idx
	var cfg = WAVE_CONFIGS[idx]
	if stage3_mat:
		stage3_mat.set_shader_parameter("speed", cfg["speed"])
		stage3_mat.set_shader_parameter("swirl", cfg["swirl"])
		stage3_mat.set_shader_parameter("ring_radius", cfg["ring_radius"])
		stage3_mat.set_shader_parameter("lens_distortion_strength", cfg["lens_distortion"])
		stage3_mat.set_shader_parameter("planet_radius_uv", cfg["planet_scale"])
		stage3_mat.set_shader_parameter("planet_center_uv", Vector2(cfg["planet_uv_x"], cfg["planet_uv_y"]))
	_update_debug_text()

func _update_mask_transform() -> void:
	if not sunglasses_mask:
		return
	var scale_val = slider_mask_scale.value
	var offset_y = slider_mask_offset_y.value
	sunglasses_mask.scale = Vector2(scale_val, scale_val)
	sunglasses_mask.pivot_offset = sunglasses_mask.size * 0.5
	sunglasses_mask.position.y = offset_y

func _reset_to_defaults() -> void:
	slider_exposure.value = 0.66
	slider_highlight.value = 0.56
	slider_tint_strength.value = 0.50
	slider_glow_attenuation.value = 0.72
	slider_mask_scale.value = 1.00
	slider_mask_offset_y.value = 0.0
	slider_mask_opacity.value = 1.00
	_update_profile_export()

func _update_debug_text() -> void:
	if debug_label:
		var cfg = WAVE_CONFIGS[current_wave_idx]
		debug_label.text = "RAY-FAN LAB I | Status: %s | Stage 3 State: %s\nKeys: [SPACE/TAB/R]: Toggle Ray-Fan | [1-4]: Stage 3 Waves\nExposure: %.2f | HighlightComp: %.2f | Tint: %.2f | GlowAtten: %.2f" % [
			"ON (PROTECTED)" if is_rayfan_on else "OFF (RETINA MELT)",
			cfg["name"],
			slider_exposure.value,
			slider_highlight.value,
			slider_tint_strength.value,
			slider_glow_attenuation.value
		]

func _update_profile_export() -> void:
	if not profile_text_edit:
		return
	var lines = [
		"RAYFAN_FILTER_PROFILE",
		"",
		"FilterExposure=%.2f" % slider_exposure.value,
		"HighlightCompression=%.2f" % slider_highlight.value,
		"TintStrength=%.2f" % slider_tint_strength.value,
		"GlowAttenuation=%.2f" % slider_glow_attenuation.value,
		"",
		"MaskPath=%s" % current_mask_name,
		"MaskScale=%.2f" % slider_mask_scale.value,
		"MaskOffsetY=%.1f" % slider_mask_offset_y.value,
		"MaskOpacity=%.2f" % slider_mask_opacity.value
	]
	profile_text_edit.text = "\n".join(lines)

func _copy_profile_to_clipboard() -> void:
	if profile_text_edit:
		DisplayServer.clipboard_set(profile_text_edit.text)
		btn_copy.text = "Copied!"
		var t = get_tree().create_timer(1.2)
		t.timeout.connect(func(): if is_instance_valid(btn_copy): btn_copy.text = "Copy Profile")
