extends CanvasLayer
class_name StoryIntro

signal intro_completed

# ==============================================================================
# STORY INTRO CONTROLLER (STATIC ARCADE PANELS)
#
# Ownership Contract:
# - TSCN owns: Visual layouts, text regions (PanelTextRegions/Panel1..6),
#   TextBox StyleBoxFlat, font/colors/outlines, SkipHint styling, and base geometry.
# - GDScript owns: Sequence, image/text data assignment, typewriter progression,
#   fade state, zoom animation (relative to authored baseline), input & audio lifecycle.
# ==============================================================================

# STORY INTRO POLISH II: Inspector-tunable typewriter speed (sole authority --
# no other hardcoded chars-per-second value exists elsewhere).
@export_category("Story Intro Tuning")
@export_range(10.0, 50.0, 1.0) var text_chars_per_second: float = 32.0

# Presentation tuning constants (Behavior Authority)
const PANEL_HOLD_AFTER_TEXT_DEFAULT: float = 2.0
const PANEL_HOLD_AFTER_TEXT_P6: float = 2.8
const FADE_DURATION: float = 0.35
const ZOOM_AMOUNT: float = 1.025 # 2.5% cinematic expansion relative to authored scale

# Authoritative Panels Definition (Content & Sequence Authority)
const PANELS: Array = [
	{
		"image": "res://assets/Textures/intro/intro_scene_1.png",
		"text": "FRIDAY NIGHT.\n\nTWO FRIENDS.\nONE ARCADE MACHINE.\nENOUGH BEER TO SURVIVE THE WEEKEND.\n\nWHAT COULD POSSIBLY GO WRONG?",
		"region_node": "Panel1",
		"hold": PANEL_HOLD_AFTER_TEXT_DEFAULT
	},
	{
		"image": "res://assets/Textures/intro/intro_scene_2.png",
		"text": "THEN THEY CAME.\n\nTHE GEOMETRIC BASTARDS.\n\nTHEY TOOK EVERYTHING.\n\n...THE BEER.",
		"region_node": "Panel2",
		"hold": PANEL_HOLD_AFTER_TEXT_DEFAULT
	},
	{
		"image": "res://assets/Textures/intro/intro_scene_3.png",
		"text": "METAL HAD A PLAN.\n\nIT WAS NOT A GOOD PLAN.\n\nBUT IT INVOLVED A\nTOROIDFIGHTER ASSAULT TZR-501.",
		"region_node": "Panel3",
		"hold": PANEL_HOLD_AFTER_TEXT_DEFAULT
	},
	{
		"image": "res://assets/Textures/intro/intro_scene_4.png",
		"text": "SAM WAS READY.\n\nMOSTLY.\n\nRECOVER THE BEER.\nDESTROY THE BASTARDS.\nTRY NOT TO SCRATCH THE SHIP.",
		"region_node": "Panel4",
		"hold": PANEL_HOLD_AFTER_TEXT_DEFAULT
	},
	{
		"image": "res://assets/Textures/intro/intro_scene_5.png",
		"text": "YOU WANTED TO PLAY\nTHE LAST WARP RAIDER...\n\nNOW GO BE ONE.",
		"region_node": "Panel5",
		"hold": PANEL_HOLD_AFTER_TEXT_DEFAULT
	},
	{
		"image": "res://assets/Textures/intro/intro_scene_6.png",
		"text": "NO BEER LEFT BEHIND.",
		"region_node": "Panel6",
		"hold": PANEL_HOLD_AFTER_TEXT_P6
	}
]

# State Machine
enum IntroState {
	INACTIVE,
	FADING_IN,
	TYPING,
	HOLDING,
	FADING_OUT,
	COMPLETED
}

var current_state: IntroState = IntroState.INACTIVE
var current_panel_idx: int = 0
var state_elapsed: float = 0.0
var panel_elapsed: float = 0.0

var current_full_text: String = ""
var total_visible_chars: int = 0
var typed_chars_float: float = 0.0

var is_fading_audio: bool = false
var audio_fade_timer: float = 0.0
const AUDIO_FADE_DURATION: float = 0.60
var initial_music_volume_db: float = -4.0

# Base transform authored in TSCN
var authored_base_scale: Vector2 = Vector2.ONE

# ARCADE DISPLAY POLISH II: breathing neon glow for the narrative text.
# Only the glow halo breathes -- the letters themselves stay at rock-solid
# brightness so the typewriter remains easy to read while it feels part of
# the same fluorescent visual language as the rest of the game.
const TEXT_GLOW_TINT: Color = Color(0.55, 0.85, 1.0)
const TEXT_GLOW_BASE_ALPHA: float = 0.15
const TEXT_GLOW_AMPLITUDE: float = 0.20
const TEXT_GLOW_SPEED: float = 2.2

# Node References
@onready var panel_texture: TextureRect = $ImageContainer/PanelTexture
@onready var image_container: Control = $ImageContainer
@onready var text_regions_root: Control = $PanelTextRegions
@onready var text_box: PanelContainer = $TextBox
@onready var label: RichTextLabel = $TextBox/Label
@onready var music_player: AudioStreamPlayer = $MusicPlayer
@onready var skip_hint: Label = $SkipHint

var music_track = preload("res://assets/sound/music/Vector Assault - Wireframe Horizon.ogg")

func _ready() -> void:
	layer = 50
	visible = false
	if image_container:
		authored_base_scale = image_container.scale
	if music_player:
		music_player.volume_db = initial_music_volume_db
	_apply_text_glow_base()

# ARCADE DISPLAY POLISH II: cheap crisp-outline halo, set once. Only the
# shadow's alpha is animated per-frame in _process() -- font/outline/color
# authored on the Label in the scene are left untouched.
func _apply_text_glow_base() -> void:
	if not label:
		return
	label.add_theme_constant_override("shadow_outline_size", 8)
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", 0)

func start_intro() -> void:
	visible = true
	current_panel_idx = 0
	current_state = IntroState.INACTIVE
	is_fading_audio = false
	
	if image_container:
		authored_base_scale = image_container.scale
		
	if music_player and music_track:
		music_player.stream = music_track
		music_player.volume_db = initial_music_volume_db
		music_player.stop()
		music_player.play()
		
	_display_panel(0)

func _display_panel(idx: int) -> void:
	if idx < 0 or idx >= PANELS.size():
		_finish_intro()
		return
		
	current_panel_idx = idx
	var data = PANELS[idx]
	
	# Load panel texture
	var tex = load(data["image"]) as Texture2D
	if panel_texture:
		panel_texture.texture = tex
		panel_texture.modulate = Color(1, 1, 1, 0)
	
	# Reset scale relative to scene-authored base scale
	if image_container:
		image_container.pivot_offset = image_container.size * 0.5
		image_container.scale = authored_base_scale
	
	# Setup Text
	current_full_text = data["text"]
	total_visible_chars = current_full_text.length()
	typed_chars_float = 0.0
	
	if label:
		label.text = current_full_text
		label.visible_characters = 0
		
	if text_box:
		text_box.modulate = Color(1, 1, 1, 0)
		_apply_panel_text_region(data["region_node"])
		
	panel_elapsed = 0.0
	state_elapsed = 0.0
	current_state = IntroState.FADING_IN

func _apply_panel_text_region(region_name: String) -> void:
	if not text_box or not text_regions_root:
		return
		
	var region = text_regions_root.get_node_or_null(region_name) as Control
	if region:
		# Directly inherit position and size from the scene-authored Control region
		text_box.position = region.global_position
		text_box.size = region.size
		text_box.custom_minimum_size = region.size

func _process(delta: float) -> void:
	if current_state == IntroState.INACTIVE or current_state == IntroState.COMPLETED:
		return
		
	state_elapsed += delta
	panel_elapsed += delta

	if label:
		var breathe = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * TEXT_GLOW_SPEED)
		var glow_alpha = clampf(TEXT_GLOW_BASE_ALPHA + TEXT_GLOW_AMPLITUDE * breathe, 0.0, 1.0)
		label.add_theme_color_override("font_shadow_color", Color(TEXT_GLOW_TINT.r, TEXT_GLOW_TINT.g, TEXT_GLOW_TINT.b, glow_alpha))

	# Subtle continuous slow zoom during panel (relative to authored baseline)
	if image_container:
		if image_container.pivot_offset == Vector2.ZERO and image_container.size != Vector2.ZERO:
			image_container.pivot_offset = image_container.size * 0.5
		var zoom_progress = clampf(panel_elapsed / 7.0, 0.0, 1.0)
		var current_zoom_mult = lerpf(1.0, ZOOM_AMOUNT, zoom_progress)
		image_container.scale = authored_base_scale * current_zoom_mult
		
	# Synchronize text box position with authored region in case viewport or layout changed
	var cur_data = PANELS[current_panel_idx]
	_apply_panel_text_region(cur_data["region_node"])
		
	match current_state:
		IntroState.FADING_IN:
			var p = clampf(state_elapsed / maxf(FADE_DURATION, 0.001), 0.0, 1.0)
			if panel_texture:
				panel_texture.modulate = Color(1, 1, 1, p)
			if text_box:
				text_box.modulate = Color(1, 1, 1, p)
			if p >= 1.0:
				current_state = IntroState.TYPING
				state_elapsed = 0.0
				
		IntroState.TYPING:
			if panel_texture:
				panel_texture.modulate = Color(1, 1, 1, 1)
			if text_box:
				text_box.modulate = Color(1, 1, 1, 1)
				
			typed_chars_float += delta * text_chars_per_second
			var chars_to_show = clampi(int(typed_chars_float), 0, total_visible_chars)
			if label:
				label.visible_characters = chars_to_show
				
			if chars_to_show >= total_visible_chars:
				current_state = IntroState.HOLDING
				state_elapsed = 0.0
				
		IntroState.HOLDING:
			var hold_time = PANELS[current_panel_idx]["hold"]
			if state_elapsed >= hold_time:
				_advance_to_next_or_finish()
				
		IntroState.FADING_OUT:
			var p = clampf(state_elapsed / maxf(FADE_DURATION, 0.001), 0.0, 1.0)
			if panel_texture:
				panel_texture.modulate = Color(1, 1, 1, 1.0 - p)
			if text_box:
				text_box.modulate = Color(1, 1, 1, 1.0 - p)
			if p >= 1.0:
				if current_panel_idx + 1 < PANELS.size():
					_display_panel(current_panel_idx + 1)
				else:
					_finish_intro()

	# Audio fade out handling
	if is_fading_audio and music_player:
		audio_fade_timer += delta
		var ap = clampf(audio_fade_timer / maxf(AUDIO_FADE_DURATION, 0.001), 0.0, 1.0)
		music_player.volume_db = lerpf(initial_music_volume_db, -80.0, ap)
		if ap >= 1.0:
			music_player.stop()
			is_fading_audio = false

func _unhandled_input(event: InputEvent) -> void:
	if current_state == IntroState.INACTIVE or current_state == IntroState.COMPLETED:
		return
		
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			skip_intro()
		elif event.keycode == KEY_SPACE or event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			get_viewport().set_input_as_handled()
			handle_confirm_input()
			
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			get_viewport().set_input_as_handled()
			handle_confirm_input()

func handle_confirm_input() -> void:
	match current_state:
		IntroState.FADING_IN:
			# Complete fade immediately and start typing
			if panel_texture:
				panel_texture.modulate = Color(1, 1, 1, 1)
			if text_box:
				text_box.modulate = Color(1, 1, 1, 1)
			current_state = IntroState.TYPING
			state_elapsed = 0.0
			
		IntroState.TYPING:
			# Instantly reveal complete text
			typed_chars_float = float(total_visible_chars)
			if label:
				label.visible_characters = total_visible_chars
			current_state = IntroState.HOLDING
			state_elapsed = 0.0
			
		IntroState.HOLDING:
			# Advance immediately
			_advance_to_next_or_finish()
			
		IntroState.FADING_OUT:
			# Fast-forward fade out
			if current_panel_idx + 1 < PANELS.size():
				_display_panel(current_panel_idx + 1)
			else:
				_finish_intro()

func _advance_to_next_or_finish() -> void:
	if current_panel_idx + 1 < PANELS.size():
		current_state = IntroState.FADING_OUT
		state_elapsed = 0.0
	else:
		# Last panel (Panel 6) finished holding -> fade out & handoff
		_start_final_handoff()

func _start_final_handoff() -> void:
	current_state = IntroState.FADING_OUT
	state_elapsed = 0.0
	_fade_music()

func _fade_music() -> void:
	if music_player and music_player.playing:
		is_fading_audio = true
		audio_fade_timer = 0.0
	else:
		if music_player:
			music_player.stop()

func skip_intro() -> void:
	if current_state == IntroState.COMPLETED or current_state == IntroState.INACTIVE:
		return
	if music_player:
		music_player.stop()
	is_fading_audio = false
	_finish_intro()

func _finish_intro() -> void:
	if current_state == IntroState.COMPLETED:
		return
	current_state = IntroState.COMPLETED
	visible = false
	if music_player:
		music_player.stop()
	intro_completed.emit()
