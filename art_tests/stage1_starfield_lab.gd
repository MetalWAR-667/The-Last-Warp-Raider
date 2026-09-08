extends Control
class_name Stage1StarfieldLab

# ==============================================================================
# STAGE 1 VISUAL LAB - MUSIC-SYNCED STARFIELD PULSE I
# Reference Authority: "Interstellar" by Hazel Quantock (CC0 License)
# Track: "Wireframe Overdrive.ogg" (BPM = 140.0)
# ==============================================================================

@onready var starfield_rect: ColorRect = $StarfieldRect
@onready var readability_layer: Control = $ReadabilityLayer
@onready var debug_label: Label = $UI/Panel/VBox/DebugLabel
@onready var audio_player: AudioStreamPlayer = $MusicPlayer

# Starfield Controls
@onready var slider_speed: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderSpeed
@onready var val_speed: Label = $UI/Panel/VBox/Scroll/Grid/ValSpeed

@onready var slider_density: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderDensity
@onready var val_density: Label = $UI/Panel/VBox/Scroll/Grid/ValDensity

@onready var slider_streak: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderStreak
@onready var val_streak: Label = $UI/Panel/VBox/Scroll/Grid/ValStreak

@onready var slider_depth: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderDepth
@onready var val_depth: Label = $UI/Panel/VBox/Scroll/Grid/ValDepth

@onready var slider_brightness: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderBrightness
@onready var val_brightness: Label = $UI/Panel/VBox/Scroll/Grid/ValBrightness

@onready var slider_chromatic: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderChromatic
@onready var val_chromatic: Label = $UI/Panel/VBox/Scroll/Grid/ValChromatic

@onready var slider_calm_radius: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderCalmRadius
@onready var val_calm_radius: Label = $UI/Panel/VBox/Scroll/Grid/ValCalmRadius

@onready var slider_calm_softness: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderCalmSoftness
@onready var val_calm_softness: Label = $UI/Panel/VBox/Scroll/Grid/ValCalmSoftness

@onready var slider_peripheral: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderPeripheral
@onready var val_peripheral: Label = $UI/Panel/VBox/Scroll/Grid/ValPeripheral

@onready var slider_master: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderMaster
@onready var val_master: Label = $UI/Panel/VBox/Scroll/Grid/ValMaster

# Music Sync UI
@onready var btn_music_sync: Button = $UI/Panel/VBox/Scroll/Grid/BtnMusicSync
@onready var slider_bpm: HSlider = $UI/Panel/VBox/Scroll/Grid/SliderBPM
@onready var val_bpm: Label = $UI/Panel/VBox/Scroll/Grid/ValBPM
@onready var opt_division: OptionButton = $UI/Panel/VBox/Scroll/Grid/OptDivision
@onready var btn_music_play: Button = $UI/Panel/VBox/Scroll/Grid/BtnMusicPlay
@onready var btn_music_restart: Button = $UI/Panel/VBox/Scroll/Grid/BtnMusicRestart
@onready var lbl_music_status: Label = $UI/Panel/VBox/Scroll/Grid/LblMusicStatus

# Lab Action Buttons
@onready var btn_pause: Button = $UI/Panel/VBox/HBoxActions/BtnPause
@onready var btn_readability: Button = $UI/Panel/VBox/HBoxActions/BtnReadability

var starfield_mat: ShaderMaterial

# Time Progression & Pause Authority
var accumulated_time: float = 0.0
var is_visual_paused: bool = false
var is_music_paused: bool = false
var current_preset_name: String = "PROFILE 1 / DEF"

# Music Sync Parameters
var music_sync_enabled: bool = true
var bpm: float = 140.0
enum PulseDivision { ONE_BEAT = 0, TWO_BEATS = 1, ONE_BAR = 2 }
var pulse_division: int = PulseDivision.TWO_BEATS

const CALM_RADIUS_MIN: float = 0.74
const CALM_RADIUS_MAX: float = 1.00

# Wave Transition Preview Authority
var current_wave_idx: int = 1
var is_transitioning: bool = false
var transition_elapsed: float = 0.0
const TRANSITION_DURATION: float = 1.5
var start_speed: float = 1.05
var target_speed: float = 1.05
var start_chrom: float = 1.55
var target_chrom: float = 1.55

const WAVE_PREVIEWS = {
	1: {"speed": 1.05, "chrom": 1.55},
	2: {"speed": 1.27, "chrom": 1.98},
	3: {"speed": 1.48, "chrom": 2.42},
	4: {"speed": 1.70, "chrom": 2.85}
}

# PROFILE 1 / DEF Authored Values
const PROFILE_1_DEF = {
	"speed": 1.05,
	"density": 1.00,
	"streak": 1.30,
	"depth": 49.0,
	"brightness": 2.65,
	"chromatic": 1.55,
	"calm_radius": 0.87, # Initial mid-point
	"calm_softness": 0.75,
	"peripheral": 1.55,
	"master": 0.90,
	"bpm": 140.0,
	"division": PulseDivision.TWO_BEATS,
	"music_sync": true
}

func _ready() -> void:
	if starfield_rect and starfield_rect.material is ShaderMaterial:
		starfield_mat = starfield_rect.material as ShaderMaterial
	else:
		var shader = preload("res://art_tests/stage1_starfield.gdshader")
		starfield_mat = ShaderMaterial.new()
		starfield_mat.shader = shader
		if starfield_rect:
			starfield_rect.material = starfield_mat
	
	_setup_division_options()
	_connect_ui()
	apply_profile_1_def()
	
	# Start music automatically on launch
	if audio_player and audio_player.stream:
		audio_player.play(0.0)

func _setup_division_options() -> void:
	if opt_division:
		opt_division.clear()
		opt_division.add_item("1 BEAT", PulseDivision.ONE_BEAT)
		opt_division.add_item("2 BEATS", PulseDivision.TWO_BEATS)
		opt_division.add_item("1 BAR (4 Beats)", PulseDivision.ONE_BAR)
		opt_division.select(PulseDivision.TWO_BEATS)

func _process(delta: float) -> void:
	# 1. Update Wave Transition Preview Interpolation
	if is_transitioning:
		transition_elapsed += delta
		var t = clampf(transition_elapsed / TRANSITION_DURATION, 0.0, 1.0)
		var ease_t = 0.5 - 0.5 * cos(t * PI) # Smooth ease in-out
		var cur_spd = lerpf(start_speed, target_speed, ease_t)
		var cur_chr = lerpf(start_chrom, target_chrom, ease_t)
		
		if slider_speed:
			slider_speed.value = cur_spd
		if slider_chromatic:
			slider_chromatic.value = cur_chr
		
		if transition_elapsed >= TRANSITION_DURATION:
			is_transitioning = false
	
	# 2. Tick visual shader time when not visually paused
	if not is_visual_paused:
		var spd = slider_speed.value if slider_speed else 1.05
		accumulated_time += delta * spd
		if starfield_mat:
			starfield_mat.set_shader_parameter("u_time", accumulated_time)
	
	# 3. Calculate and modulate music-synced calm radius
	_process_music_sync()
	
	# 4. Refresh status text readouts
	_update_debug_text()

func _process_music_sync() -> void:
	if not audio_player:
		return
	
	var playback_time: float = 0.0
	if audio_player.playing:
		playback_time = audio_player.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
		playback_time = maxf(0.0, playback_time)
	
	var seconds_per_beat = 60.0 / maxf(bpm, 1.0)
	var current_beat = playback_time / seconds_per_beat
	
	var cycle_beats: float = 2.0
	match pulse_division:
		PulseDivision.ONE_BEAT:
			cycle_beats = 1.0
		PulseDivision.TWO_BEATS:
			cycle_beats = 2.0
		PulseDivision.ONE_BAR:
			cycle_beats = 4.0
	
	var cycle_duration = cycle_beats * seconds_per_beat
	var phase = fmod(playback_time, cycle_duration) / cycle_duration # [0.0, 1.0)
	
	# Smooth sinusoidal breathing wave: MIN -> MAX -> MIN
	# (1.0 - cos(phase * 2 * PI)) * 0.5 goes 0.0 -> 1.0 -> 0.0 smoothly
	var sine_mod = (1.0 - cos(phase * TAU)) * 0.5
	var modulated_radius = lerpf(CALM_RADIUS_MIN, CALM_RADIUS_MAX, sine_mod)
	
	if music_sync_enabled:
		if starfield_mat:
			starfield_mat.set_shader_parameter("center_calm_radius", modulated_radius)
		if val_calm_radius:
			val_calm_radius.text = "%.2f (SYNC)" % modulated_radius
	else:
		# Manual slider authority
		var manual_val = slider_calm_radius.value if slider_calm_radius else 0.87
		if starfield_mat:
			starfield_mat.set_shader_parameter("center_calm_radius", manual_val)
		if val_calm_radius:
			val_calm_radius.text = "%.2f" % manual_val
	
	if lbl_music_status:
		var sync_str = "ON" if music_sync_enabled else "OFF"
		lbl_music_status.text = "Time: %.2fs | Beat: %.2f | Radius: %.2f | Sync: %s" % [
			playback_time,
			current_beat,
			modulated_radius if music_sync_enabled else (slider_calm_radius.value if slider_calm_radius else 0.87),
			sync_str
		]

func _update_debug_text() -> void:
	if debug_label:
		var fps = Engine.get_frames_per_second()
		var v_state = "PAUSED" if is_visual_paused else "RUNNING"
		var m_state = "PLAYING" if (audio_player and audio_player.playing) else "PAUSED"
		debug_label.text = "FPS: %d | Time: %.2fs | Vis: %s | Music: %s | W%d" % [
			fps,
			accumulated_time,
			v_state,
			m_state,
			current_wave_idx
		]

func _connect_ui() -> void:
	if slider_speed:
		slider_speed.value_changed.connect(func(v): _on_param_changed("speed", v, val_speed, "%.2f"))
	if slider_density:
		slider_density.value_changed.connect(func(v): _on_param_changed("density", v, val_density, "%.2f"))
	if slider_streak:
		slider_streak.value_changed.connect(func(v): _on_param_changed("streak_length", v, val_streak, "%.2f"))
	if slider_depth:
		slider_depth.value_changed.connect(func(v): _on_param_changed("depth_range", v, val_depth, "%.1f"))
	if slider_brightness:
		slider_brightness.value_changed.connect(func(v): _on_param_changed("brightness", v, val_brightness, "%.2f"))
	if slider_chromatic:
		slider_chromatic.value_changed.connect(func(v): _on_param_changed("chromatic_separation", v, val_chromatic, "%.2f"))
	if slider_calm_radius:
		slider_calm_radius.value_changed.connect(func(v): 
			if not music_sync_enabled:
				_on_param_changed("center_calm_radius", v, val_calm_radius, "%.2f")
		)
	if slider_calm_softness:
		slider_calm_softness.value_changed.connect(func(v): _on_param_changed("center_calm_softness", v, val_calm_softness, "%.2f"))
	if slider_peripheral:
		slider_peripheral.value_changed.connect(func(v): _on_param_changed("peripheral_intensity", v, val_peripheral, "%.2f"))
	if slider_master:
		slider_master.value_changed.connect(func(v): _on_param_changed("master_intensity", v, val_master, "%.2f"))
	
	if slider_bpm:
		slider_bpm.value_changed.connect(func(v):
			bpm = v
			if val_bpm:
				val_bpm.text = "%.1f" % v
		)
	if opt_division:
		opt_division.item_selected.connect(func(idx):
			pulse_division = opt_division.get_item_id(idx)
		)

func _on_param_changed(param_name: String, val: float, label: Label, fmt: String) -> void:
	if label:
		label.text = fmt % val
	if starfield_mat:
		starfield_mat.set_shader_parameter(param_name, val)

func toggle_visual_pause() -> void:
	is_visual_paused = not is_visual_paused
	if btn_pause:
		btn_pause.text = "RESUME VIS (Space)" if is_visual_paused else "PAUSE VIS (Space)"

func toggle_music_play() -> void:
	if not audio_player:
		return
	if audio_player.playing:
		audio_player.stream_paused = true
		is_music_paused = true
		if btn_music_play:
			btn_music_play.text = "RESUME MUSIC"
	else:
		if audio_player.stream_paused:
			audio_player.stream_paused = false
		else:
			audio_player.play(0.0)
		is_music_paused = false
		if btn_music_play:
			btn_music_play.text = "PAUSE MUSIC"

func restart_music() -> void:
	if not audio_player:
		return
	audio_player.stream_paused = false
	audio_player.play(0.0)
	is_music_paused = false
	if btn_music_play:
		btn_music_play.text = "PAUSE MUSIC"

func toggle_music_sync() -> void:
	music_sync_enabled = not music_sync_enabled
	if btn_music_sync:
		btn_music_sync.text = "SYNC: ON" if music_sync_enabled else "SYNC: OFF"
	if slider_calm_radius:
		slider_calm_radius.editable = not music_sync_enabled

func toggle_readability_reference() -> void:
	if readability_layer:
		readability_layer.visible = not readability_layer.visible
		if btn_readability:
			btn_readability.text = "REF: ON (H)" if readability_layer.visible else "REF: OFF"

func select_wave_preview(wave_num: int) -> void:
	if not WAVE_PREVIEWS.has(wave_num):
		return
	current_wave_idx = wave_num
	var target = WAVE_PREVIEWS[wave_num]
	start_speed = slider_speed.value if slider_speed else 1.05
	start_chrom = slider_chromatic.value if slider_chromatic else 1.55
	target_speed = target["speed"]
	target_chrom = target["chrom"]
	transition_elapsed = 0.0
	is_transitioning = true

func apply_profile_1_def() -> void:
	current_preset_name = "PROFILE 1 / DEF"
	current_wave_idx = 1
	is_transitioning = false
	music_sync_enabled = PROFILE_1_DEF["music_sync"]
	bpm = PROFILE_1_DEF["bpm"]
	pulse_division = PROFILE_1_DEF["division"]
	
	if btn_music_sync:
		btn_music_sync.text = "SYNC: ON" if music_sync_enabled else "SYNC: OFF"
	if slider_bpm:
		slider_bpm.value = bpm
	if opt_division:
		opt_division.select(pulse_division)
	if slider_calm_radius:
		slider_calm_radius.editable = not music_sync_enabled
	
	_apply_values(PROFILE_1_DEF)

func apply_preset_calm() -> void:
	current_preset_name = "CALM"
	_apply_values({
		"speed": 0.35,
		"density": 0.60,
		"streak": 0.40,
		"depth": 65.0,
		"brightness": 1.20,
		"chromatic": 0.00,
		"calm_radius": 0.40,
		"calm_softness": 0.50,
		"peripheral": 0.60,
		"master": 0.85
	})

func apply_preset_arcade() -> void:
	current_preset_name = "ARCADE"
	_apply_values({
		"speed": 1.40,
		"density": 1.20,
		"streak": 1.80,
		"depth": 45.0,
		"brightness": 2.00,
		"chromatic": 0.75,
		"calm_radius": 0.25,
		"calm_softness": 0.40,
		"peripheral": 1.80,
		"master": 1.20
	})

func apply_preset_insane() -> void:
	current_preset_name = "INSANE"
	_apply_values({
		"speed": 2.80,
		"density": 1.60,
		"streak": 3.20,
		"depth": 35.0,
		"brightness": 3.00,
		"chromatic": 1.80,
		"calm_radius": 0.15,
		"calm_softness": 0.30,
		"peripheral": 2.50,
		"master": 1.50
	})

func _apply_values(dict: Dictionary) -> void:
	if slider_speed and dict.has("speed"):
		slider_speed.value = dict["speed"]
	if slider_density and dict.has("density"):
		slider_density.value = dict["density"]
	if slider_streak and dict.has("streak"):
		slider_streak.value = dict["streak"]
	if slider_depth and dict.has("depth"):
		slider_depth.value = dict["depth"]
	if slider_brightness and dict.has("brightness"):
		slider_brightness.value = dict["brightness"]
	if slider_chromatic and dict.has("chromatic"):
		slider_chromatic.value = dict["chromatic"]
	if slider_calm_radius and dict.has("calm_radius"):
		slider_calm_radius.value = dict["calm_radius"]
	if slider_calm_softness and dict.has("calm_softness"):
		slider_calm_softness.value = dict["calm_softness"]
	if slider_peripheral and dict.has("peripheral"):
		slider_peripheral.value = dict["peripheral"]
	if slider_master and dict.has("master"):
		slider_master.value = dict["master"]

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE:
			toggle_visual_pause()
		elif event.keycode == KEY_R:
			apply_profile_1_def()
		elif event.keycode == KEY_1:
			select_wave_preview(1)
		elif event.keycode == KEY_2:
			select_wave_preview(2)
		elif event.keycode == KEY_3:
			select_wave_preview(3)
		elif event.keycode == KEY_4:
			select_wave_preview(4)
		elif event.keycode == KEY_H:
			toggle_readability_reference()
		elif event.keycode == KEY_M:
			toggle_music_play()
		elif event.keycode == KEY_S:
			toggle_music_sync()