extends CanvasLayer
class_name MainMenu

signal start_game_requested

# ==============================================================================
# MAIN MENU & METALLABS SPLASH CONTROLLER
#
# Startup Flow:
# 1. Game Start: Black screen, Vector Beer Tank Arcade Battalion begins.
# 2. Splash (0.0s -> ~5.0s): MetalLabs logo appears and fades/holds.
# 3. Musical Hit at ~5.0s (ZASCA): Decisive transition into Main Menu.
# 4. Main Menu: Continuous music, subtle zoom-out reveal, arcade menu options.
# 5. Options:
#    - INSERT BEER TO PLAY - (Starts Story Intro -> Run Intro -> Stage 1)
#    - FULL SCREEN / WINDOW - (DisplayServer window mode toggle)
#    - EXIT - (Clean application quit)
# ==============================================================================

# Timing Constants (Behavior Authority)
const MAIN_MENU_REVEAL_TIME: float = 5.0
const SPLASH_FADE_IN_START: float = 0.30
const SPLASH_FADE_IN_END: float = 1.10
const SPLASH_FADE_OUT_START: float = 4.70

const MENU_FADE_DURATION: float = 0.65
const MENU_ZOOM_DURATION: float = 0.90
const MENU_START_SCALE_MULTIPLIER: float = 1.06
const MENU_END_SCALE_MULTIPLIER: float = 1.00

const MENU_MUSIC_FADE_OUT_DURATION: float = 0.50

# Menu Option Indices
enum MenuOption {
	START_GAME = 0,
	TOGGLE_WINDOW = 1,
	EXIT = 2
}

# State Machine
enum MenuState {
	INACTIVE,
	SPLASH,
	MENU_REVEAL,
	MENU_ACTIVE,
	TRANSITIONING_TO_GAME,
	COMPLETED
}

var current_state: MenuState = MenuState.INACTIVE
var elapsed_time: float = 0.0
var state_timer: float = 0.0
var selected_option: int = 0
var is_starting_game: bool = false

var is_fading_audio: bool = false
var audio_fade_timer: float = 0.0
var initial_music_volume_db: float = -4.0

# Scene-authored base scales
var authored_splash_scale: Vector2 = Vector2.ONE
var authored_main_art_scale: Vector2 = Vector2.ONE

# Node References
@onready var bg_shader_rect: ColorRect = $BackgroundShaderRect
@onready var splash_layer: Control = $SplashLayer
@onready var metallabs_logo: TextureRect = $SplashLayer/MetalLabsLogo
@onready var main_art_container: Control = $MainArtworkContainer
@onready var main_artwork: TextureRect = $MainArtworkContainer/MainArtwork
@onready var menu_container: VBoxContainer = $MenuContainer
@onready var start_option_label: Label = $MenuContainer/StartOption
@onready var window_option_label: Label = $MenuContainer/WindowOption
@onready var exit_option_label: Label = $MenuContainer/ExitOption
@onready var music_player: AudioStreamPlayer = $MusicPlayer

var music_track = preload("res://assets/sound/music/Vector Beer Tank Arcade Battalion.ogg")

# Menu Colors (Authored in Scene / Applied to Highlight)
const COLOR_SELECTED = Color(0.3, 2.2, 2.5, 1.0)
const COLOR_UNSELECTED = Color(0.65, 0.75, 0.85, 0.75)

func _ready() -> void:
	layer = 60
	visible = false
	if metallabs_logo:
		authored_splash_scale = metallabs_logo.scale
	if main_artwork:
		authored_main_art_scale = main_artwork.scale
	if music_player:
		music_player.volume_db = initial_music_volume_db

	_connect_mouse_signals()

func _connect_mouse_signals() -> void:
	if start_option_label:
		start_option_label.mouse_entered.connect(func(): _on_option_mouse_hover(MenuOption.START_GAME))
		start_option_label.gui_input.connect(func(event): _on_option_gui_input(event, MenuOption.START_GAME))
	if window_option_label:
		window_option_label.mouse_entered.connect(func(): _on_option_mouse_hover(MenuOption.TOGGLE_WINDOW))
		window_option_label.gui_input.connect(func(event): _on_option_gui_input(event, MenuOption.TOGGLE_WINDOW))
	if exit_option_label:
		exit_option_label.mouse_entered.connect(func(): _on_option_mouse_hover(MenuOption.EXIT))
		exit_option_label.gui_input.connect(func(event): _on_option_gui_input(event, MenuOption.EXIT))

func start_menu_sequence() -> void:
	visible = true
	elapsed_time = 0.0
	state_timer = 0.0
	selected_option = MenuOption.START_GAME
	is_starting_game = false
	is_fading_audio = false
	
	if metallabs_logo:
		authored_splash_scale = metallabs_logo.scale
		metallabs_logo.modulate = Color(1, 1, 1, 0)
	if splash_layer:
		splash_layer.visible = true
	if main_art_container:
		main_art_container.visible = false
	if main_artwork:
		authored_main_art_scale = main_artwork.scale
		main_artwork.modulate = Color(1, 1, 1, 0)
	if menu_container:
		menu_container.visible = false
		menu_container.modulate = Color(1, 1, 1, 0)
		
	# Start Main Menu / Splash continuous music track
	if music_player and music_track:
		music_player.stream = music_track
		music_player.volume_db = initial_music_volume_db
		music_player.stop()
		music_player.play()
		
	current_state = MenuState.SPLASH

func _process(delta: float) -> void:
	if current_state == MenuState.INACTIVE or current_state == MenuState.COMPLETED:
		return
		
	elapsed_time += delta
	state_timer += delta
	
	match current_state:
		MenuState.SPLASH:
			_process_splash(delta)
			if elapsed_time >= MAIN_MENU_REVEAL_TIME:
				_reveal_main_menu()
				
		MenuState.MENU_REVEAL:
			_process_menu_reveal(delta)
			
		MenuState.MENU_ACTIVE:
			_process_menu_active(delta)
			
		MenuState.TRANSITIONING_TO_GAME:
			_process_transition_to_game(delta)
			
	# Process audio fade if active
	if is_fading_audio and music_player:
		audio_fade_timer += delta
		var p = clampf(audio_fade_timer / maxf(MENU_MUSIC_FADE_OUT_DURATION, 0.001), 0.0, 1.0)
		music_player.volume_db = lerpf(initial_music_volume_db, -80.0, p)
		if p >= 1.0:
			music_player.stop()
			is_fading_audio = false

func _process_splash(delta: float) -> void:
	if not metallabs_logo:
		return
		
	var t = elapsed_time
	var alpha: float = 0.0
	
	if t < SPLASH_FADE_IN_START:
		alpha = 0.0
	elif t < SPLASH_FADE_IN_END:
		alpha = clampf((t - SPLASH_FADE_IN_START) / (SPLASH_FADE_IN_END - SPLASH_FADE_IN_START), 0.0, 1.0)
	elif t < SPLASH_FADE_OUT_START:
		alpha = 1.0
	else:
		alpha = clampf(1.0 - (t - SPLASH_FADE_OUT_START) / (MAIN_MENU_REVEAL_TIME - SPLASH_FADE_OUT_START), 0.0, 1.0)
		
	metallabs_logo.modulate = Color(1, 1, 1, alpha)
	
	# Very subtle scale drift (1.00 -> 1.025 relative to authored scale)
	var drift_p = clampf(t / MAIN_MENU_REVEAL_TIME, 0.0, 1.0)
	var scale_mult = lerpf(1.0, 1.025, drift_p)
	metallabs_logo.scale = authored_splash_scale * scale_mult

func _reveal_main_menu() -> void:
	if splash_layer:
		splash_layer.visible = false
	if main_art_container:
		main_art_container.visible = true
	if menu_container:
		menu_container.visible = true
		
	state_timer = 0.0
	current_state = MenuState.MENU_REVEAL
	_update_menu_visuals()

func _process_menu_reveal(delta: float) -> void:
	var fade_p = clampf(state_timer / maxf(MENU_FADE_DURATION, 0.001), 0.0, 1.0)
	var zoom_p = clampf(state_timer / maxf(MENU_ZOOM_DURATION, 0.001), 0.0, 1.0)
	var ease_zoom = (1.0 - cos(zoom_p * PI)) * 0.5 # Cosine smooth easing
	
	var scale_mult = lerpf(MENU_START_SCALE_MULTIPLIER, MENU_END_SCALE_MULTIPLIER, ease_zoom)
	if main_artwork:
		main_artwork.scale = authored_main_art_scale * scale_mult
		main_artwork.modulate = Color(1, 1, 1, fade_p)
		
	if menu_container:
		menu_container.modulate = Color(1, 1, 1, fade_p)
		
	if state_timer >= maxf(MENU_FADE_DURATION, MENU_ZOOM_DURATION):
		current_state = MenuState.MENU_ACTIVE
		if main_artwork:
			main_artwork.scale = authored_main_art_scale
			main_artwork.modulate = Color(1, 1, 1, 1)
		if menu_container:
			menu_container.modulate = Color(1, 1, 1, 1)

func _process_menu_active(delta: float) -> void:
	# Subtle selected option pulse
	_update_menu_visuals()

func _process_transition_to_game(delta: float) -> void:
	var p = clampf(state_timer / maxf(MENU_MUSIC_FADE_OUT_DURATION, 0.001), 0.0, 1.0)
	var alpha = 1.0 - p
	if main_artwork:
		main_artwork.modulate = Color(1, 1, 1, alpha)
	if menu_container:
		menu_container.modulate = Color(1, 1, 1, alpha)
	if bg_shader_rect:
		bg_shader_rect.modulate = Color(1, 1, 1, alpha)
	if p >= 1.0:
		_finish_menu_and_start_game()

func _unhandled_input(event: InputEvent) -> void:
	if current_state == MenuState.INACTIVE or current_state == MenuState.COMPLETED:
		return
		
	if current_state == MenuState.SPLASH:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_SPACE or event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
				get_viewport().set_input_as_handled()
				skip_splash()
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			get_viewport().set_input_as_handled()
			skip_splash()
		return
		
	if current_state == MenuState.MENU_REVEAL or current_state == MenuState.MENU_ACTIVE:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_UP or event.keycode == KEY_W:
				get_viewport().set_input_as_handled()
				_navigate_option(-1)
			elif event.keycode == KEY_DOWN or event.keycode == KEY_S:
				get_viewport().set_input_as_handled()
				_navigate_option(1)
			elif event.keycode == KEY_SPACE or event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
				get_viewport().set_input_as_handled()
				_activate_selected_option()

func skip_splash() -> void:
	if current_state != MenuState.SPLASH:
		return
	_reveal_main_menu()
	# Fast-forward reveal directly to active state
	current_state = MenuState.MENU_ACTIVE
	if main_artwork:
		main_artwork.scale = authored_main_art_scale
		main_artwork.modulate = Color(1, 1, 1, 1)
	if menu_container:
		menu_container.modulate = Color(1, 1, 1, 1)

func _navigate_option(dir: int) -> void:
	if is_starting_game:
		return
	selected_option = (selected_option + dir) % 3
	if selected_option < 0:
		selected_option += 3
	_update_menu_visuals()

func _on_option_mouse_hover(option: int) -> void:
	if is_starting_game or (current_state != MenuState.MENU_ACTIVE and current_state != MenuState.MENU_REVEAL):
		return
	selected_option = option
	_update_menu_visuals()

func _on_option_gui_input(event: InputEvent, option: int) -> void:
	if is_starting_game or (current_state != MenuState.MENU_ACTIVE and current_state != MenuState.MENU_REVEAL):
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		selected_option = option
		_activate_selected_option()

func _update_menu_visuals() -> void:
	var pulse = 0.85 + 0.15 * sin(elapsed_time * 6.0)
	
	if start_option_label:
		if selected_option == MenuOption.START_GAME:
			start_option_label.modulate = Color(pulse, pulse, pulse, 1.0)
			start_option_label.add_theme_color_override("font_color", COLOR_SELECTED)
		else:
			start_option_label.modulate = Color(1, 1, 1, 1)
			start_option_label.add_theme_color_override("font_color", COLOR_UNSELECTED)
			
	if window_option_label:
		if selected_option == MenuOption.TOGGLE_WINDOW:
			window_option_label.modulate = Color(pulse, pulse, pulse, 1.0)
			window_option_label.add_theme_color_override("font_color", COLOR_SELECTED)
		else:
			window_option_label.modulate = Color(1, 1, 1, 1)
			window_option_label.add_theme_color_override("font_color", COLOR_UNSELECTED)
			
	if exit_option_label:
		if selected_option == MenuOption.EXIT:
			exit_option_label.modulate = Color(pulse, pulse, pulse, 1.0)
			exit_option_label.add_theme_color_override("font_color", COLOR_SELECTED)
		else:
			exit_option_label.modulate = Color(1, 1, 1, 1)
			exit_option_label.add_theme_color_override("font_color", COLOR_UNSELECTED)

func _activate_selected_option() -> void:
	if is_starting_game:
		return
		
	match selected_option:
		MenuOption.START_GAME:
			_start_game_flow()
		MenuOption.TOGGLE_WINDOW:
			_toggle_fullscreen()
		MenuOption.EXIT:
			_exit_game()

func _start_game_flow() -> void:
	is_starting_game = true
	current_state = MenuState.TRANSITIONING_TO_GAME
	state_timer = 0.0
	_fade_music()

func _toggle_fullscreen() -> void:
	var mode = DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

func _exit_game() -> void:
	get_tree().quit()

func _fade_music() -> void:
	if music_player and music_player.playing:
		is_fading_audio = true
		audio_fade_timer = 0.0
	else:
		if music_player:
			music_player.stop()

func _finish_menu_and_start_game() -> void:
	if current_state == MenuState.COMPLETED:
		return
	current_state = MenuState.COMPLETED
	visible = false
	if music_player:
		music_player.stop()
	start_game_requested.emit()
