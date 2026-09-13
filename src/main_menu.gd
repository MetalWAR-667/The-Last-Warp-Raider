extends CanvasLayer
class_name MainMenu

signal start_game_requested
signal high_score_requested

# ==============================================================================
# MAIN MENU & METALLABS SPLASH CONTROLLER
#
# Startup Flow:
# 1. Game Start: Black screen, Vector Beer Tank Arcade Battalion begins.
# 2. Splash (0.0s -> ~5.0s): MetalLabs logo appears and fades/holds.
# 3. Musical Hit at ~5.0s (ZASCA): Decisive transition into Main Menu.
# 4. Main Menu: Continuous music, subtle zoom-out reveal, arcade menu options.
# 5. Options:
#    - KICK IT TO START! - (Starts Story Intro -> Run Intro -> Stage 1)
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

# ==============================================================================
# METAL MENU BARKS
# Lightweight, authorable incidental one-liners Metal says while the Main Menu
# is active. Each Array entry is exactly ONE bark. Edit the Array directly in
# the Inspector: change Size, type a line, run the game. No dialogue framework,
# no custom Resource, no database -- just a local exported pool.
# ==============================================================================
@export_category("Metal Menu Barks")
@export_multiline var barks: Array[String] = [
	"[pulse freq=1.0 color=#ffffff40 ease=-2.0][wave amp=50.0 freq=3.0 connected=1]I’m also working on\n[rainbow freq=1.0 sat=0.8 val=0.8 speed=1.0]Lands of Folklore[/rainbow]\n\nWell, at least I’m trying to.[/wave]\n\n[url=https://metalwar.itch.io/lands-of-folklore]*VISIT HERE!*[/url]",
	"[pulse freq=1.0 color=#ffffff40 ease=-2.0][wave amp=50.0 freq=3.0 connected=1]\nSometimes I study old RPGs to find out how they were made.\n[rainbow freq=1.0 sat=0.8 val=0.8 speed=1.0]RPG Archaeology[/rainbow]\n[/wave]\n[url=https://metalwar-667.github.io/RPG-Archaeology]*VISIT HERE!*[/url]",
	"[pulse freq=1.0 color=#ffffff40 ease=-2.0][wave amp=50.0 freq=3.0 connected=1]\nOne weekend I was bored, so I created a little music player that does a few other things as well...\n[rainbow freq=1.0 sat=0.8 val=0.8 speed=1.0]ToroidAMP[/rainbow]\n\n[/wave][url=https://github.com/MetalWAR-667/toroidAMP]*VISIT HERE!*[/url]",
	"[pulse freq=1.0 color=#ffffff40 ease=-2.0][wave amp=50.0 freq=3.0 connected=1]Whilst I’m learning Godot and getting to grips with it, I’m publishing a few experiments on\n[rainbow freq=1.0 sat=0.8 val=0.8 speed=1.0]Itch.io[/rainbow]\n\n[/wave][url=https://metalwar.itch.io]*VISIT HERE!*[/url]",
	"We came for the beer.\nWe stayed for the neon lights.",
	"This ship runs on beer\nand bad decisions.",
	"Min-Ja is running late for the prologue.\nMaybe she'll make it for Part II",
	"If it moves, SHOOT IT.\nIf it's a beer, DRINK IT.",
	"SAM doesn't talk much. He'd rather drink beer.",
	"We could have added a volume control. The budget went to neon instead.",
	"If it bleeds, it can die. If it glows, hide your beer.",
	
]

@export_category("Metal Bark Tuning")
# Seconds per revealed character for the simple typewriter.
@export var bark_type_speed: float = 0.025
# Seconds the fully-typed bubble stays on screen before hiding.
@export var bark_hold_time: float = 4.5
# Random idle wait between barks (seconds).
@export var bark_interval_min: float = 5.0
@export var bark_interval_max: float = 9.0

# Native [url] BBCode links in a bark may only ever open normal web URLs.
const ALLOWED_BARK_URL_PREFIXES: Array[String] = ["http://", "https://"]

# MAIN MENU POLISH II: Focus/Confirm glitch + UI audio timing.
const FOCUS_GLITCH_DURATION: float = 0.10
const CONFIRM_GLITCH_DURATION: float = 0.18
# Actions that abruptly end/disrupt the scene (fullscreen toggle, quit) get a
# tiny delay so the confirm glitch/click are perceptible first. START_GAME
# needs none of this -- its existing music fade (0.5s) already gives the
# glitch plenty of time to read before the handoff completes.
const CONFIRM_ACTION_DELAY: float = 0.18

# Menu Option Indices
enum MenuOption {
	START_GAME = 0,
	HIGH_SCORE = 1,
	TOGGLE_WINDOW = 2,
	EXIT = 3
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

# Metal bark sequence states (local, Main Menu presentation only).
enum BarkState {
	IDLE,
	WAIT,
	TYPING,
	HOLDING
}

var current_state: MenuState = MenuState.INACTIVE
var elapsed_time: float = 0.0
var state_timer: float = 0.0
var selected_option: int = 0
var is_starting_game: bool = false

# Bark runtime state. Driven entirely from _process so it can never outlive the
# Main Menu's own state machine (no free-standing Timer/Tween callbacks).
var _barks_running: bool = false
var _bark_state: int = BarkState.IDLE
var _bark_timer: float = 0.0
var _bark_wait_time: float = 0.0
var _bark_typed: float = 0.0
var _bark_last_index: int = -1
# FIRST BARK CONTRACT: the very first bark shown on every fresh Main Menu
# visit must deterministically be barks[0] (the existing "Hi!, Im Metal..."
# greeting) -- reset true on every (re-)entry, cleared once that first bark
# has been shown so the existing random pool resumes exactly as before.
var _bark_is_first: bool = true

var is_fading_audio: bool = false
var audio_fade_timer: float = 0.0
var initial_music_volume_db: float = -4.0

# MAIN MENU POLISH II: guards against double-confirm (held/repeated ENTER)
# while a confirm action's tiny perceptual delay is in flight.
var is_confirming: bool = false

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
@onready var high_score_option_label: Label = $MenuContainer/HighScoreOption
@onready var window_option_label: Label = $MenuContainer/WindowOption
@onready var exit_option_label: Label = $MenuContainer/ExitOption
@onready var music_player: AudioStreamPlayer = $MusicPlayer
@onready var focus_audio_player: AudioStreamPlayer = $FocusAudioPlayer
@onready var confirm_audio_player: AudioStreamPlayer = $ConfirmAudioPlayer
@onready var bark_bubble: PanelContainer = $BarkBubble
@onready var bark_text: RichTextLabel = $BarkBubble/BarkText

var music_track = preload("res://assets/sound/music/Vector Beer Tank Arcade Battalion.ogg")
var sound_focus = preload("res://assets/sound/ui/focus.mp3")
var sound_click = preload("res://assets/sound/ui/click.mp3")

# Menu Colors (Authored in Scene / Applied to Highlight)
const COLOR_SELECTED: Color = Color(1.3, 0.55, 2.3, 1.0)   # light purple
const COLOR_UNSELECTED: Color = Color(0.55, 1.0, 1.9, 1.0) # light blue

# Old-school arcade "breathing" neon glow (cheap font_shadow halo, same
# technique as the Stage HUD's structural glow -- no shader). Selected
# option breathes stronger/faster than the deselected ones.
const GLOW_BASE_ALPHA: float = 0.30
const GLOW_SELECTED_AMPLITUDE: float = 0.55
const GLOW_SELECTED_SPEED: float = 3.2
const GLOW_UNSELECTED_AMPLITUDE: float = 0.18
const GLOW_UNSELECTED_SPEED: float = 1.6

func _ready() -> void:
	layer = 60
	visible = false
	if metallabs_logo:
		authored_splash_scale = metallabs_logo.scale
	if main_artwork:
		authored_main_art_scale = main_artwork.scale
	if music_player:
		music_player.volume_db = initial_music_volume_db

	# Stream-level loop authority: the Main Menu track loops itself seamlessly
	# for as long as the menu owns the music player. Mirrors the existing
	# Stage 1/3 convention in greybox_arena.gd -- no Timer/finished->play() hack.
	if music_track is AudioStreamOggVorbis:
		music_track.loop = true

	if bark_bubble:
		bark_bubble.visible = false

	_apply_menu_glow_base(start_option_label)
	_apply_menu_glow_base(high_score_option_label)
	_apply_menu_glow_base(window_option_label)
	_apply_menu_glow_base(exit_option_label)

	_connect_mouse_signals()

	# Native RichTextLabel hyperlinks: authoring [url=...] in a bark is enough.
	if bark_text and not bark_text.meta_clicked.is_connected(_on_bark_text_meta_clicked):
		bark_text.meta_clicked.connect(_on_bark_text_meta_clicked)

# Old-school arcade breathing glow: cheap halo via font_shadow (offset 0,0 +
# wide shadow_outline_size), set once. Only the shadow's alpha and color
# animate per-frame in _update_option_visual() -- the authored outline/base
# theme from the scene is left untouched.
func _apply_menu_glow_base(label: Label) -> void:
	if not label:
		return
	label.add_theme_constant_override("shadow_outline_size", 10)
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", 0)

func _connect_mouse_signals() -> void:
	if start_option_label:
		start_option_label.mouse_entered.connect(func(): _on_option_mouse_hover(MenuOption.START_GAME))
		start_option_label.gui_input.connect(func(event): _on_option_gui_input(event, MenuOption.START_GAME))
	if high_score_option_label:
		high_score_option_label.mouse_entered.connect(func(): _on_option_mouse_hover(MenuOption.HIGH_SCORE))
		high_score_option_label.gui_input.connect(func(event): _on_option_gui_input(event, MenuOption.HIGH_SCORE))
	if window_option_label:
		window_option_label.mouse_entered.connect(func(): _on_option_mouse_hover(MenuOption.TOGGLE_WINDOW))
		window_option_label.gui_input.connect(func(event): _on_option_gui_input(event, MenuOption.TOGGLE_WINDOW))
	if exit_option_label:
		exit_option_label.mouse_entered.connect(func(): _on_option_mouse_hover(MenuOption.EXIT))
		exit_option_label.gui_input.connect(func(event): _on_option_gui_input(event, MenuOption.EXIT))

func start_menu_sequence() -> void:
	visible = true
	ArcadeCursor.enable()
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

	# Clean bark state on every (re-)entry so returning to the menu can never
	# stack sequences or resurrect a stale line.
	_stop_barks()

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

	# Metal menu barks: presentation belongs to the visible Main Menu only.
	# If the menu stops being the active visible screen (start transition,
	# high score overlay, hidden), stop cleanly. Re-entry re-arms via
	# start_menu_sequence() -> _stop_barks(), so only one sequence can exist.
	if _barks_running and (not visible or current_state != MenuState.MENU_ACTIVE):
		_stop_barks()
	if visible and current_state == MenuState.MENU_ACTIVE:
		if not _barks_running:
			_begin_barks()
		_process_barks(delta)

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
	var new_option = (selected_option + dir) % 4
	if new_option < 0:
		new_option += 4
	_set_selected_option(new_option)

func _on_option_mouse_hover(option: int) -> void:
	if is_starting_game or (current_state != MenuState.MENU_ACTIVE and current_state != MenuState.MENU_REVEAL):
		return
	_set_selected_option(option)

func _on_option_gui_input(event: InputEvent, option: int) -> void:
	if is_starting_game or (current_state != MenuState.MENU_ACTIVE and current_state != MenuState.MENU_REVEAL):
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_set_selected_option(option)
		_activate_selected_option()

# MAIN MENU POLISH II: single point of truth for changing the selected
# option. Only fires focus feedback (sound + micro glitch) when the
# selection ACTUALLY changes -- this is what guarantees the initial default
# focus stays silent and that hovering the already-selected item, or the
# same item repeatedly, never re-triggers anything.
func _set_selected_option(option: int) -> void:
	if option == selected_option:
		return
	selected_option = option
	_update_menu_visuals()
	_play_focus_sound()
	_play_glitch(_label_for_option(option), false)

func _label_for_option(option: int) -> Label:
	match option:
		MenuOption.START_GAME:
			return start_option_label
		MenuOption.HIGH_SCORE:
			return high_score_option_label
		MenuOption.TOGGLE_WINDOW:
			return window_option_label
		MenuOption.EXIT:
			return exit_option_label
	return null

func _update_menu_visuals() -> void:
	_update_option_visual(start_option_label, selected_option == MenuOption.START_GAME)
	_update_option_visual(high_score_option_label, selected_option == MenuOption.HIGH_SCORE)
	_update_option_visual(window_option_label, selected_option == MenuOption.TOGGLE_WINDOW)
	_update_option_visual(exit_option_label, selected_option == MenuOption.EXIT)

# Old-school arcade breathing glow: selected option breathes stronger/faster
# (light purple) than the deselected ones (light blue, subtler breath).
func _update_option_visual(label: Label, is_selected: bool) -> void:
	if not label:
		return
	var base_color = COLOR_SELECTED if is_selected else COLOR_UNSELECTED
	var amplitude = GLOW_SELECTED_AMPLITUDE if is_selected else GLOW_UNSELECTED_AMPLITUDE
	var speed = GLOW_SELECTED_SPEED if is_selected else GLOW_UNSELECTED_SPEED
	var breath = 0.5 + 0.5 * sin(elapsed_time * speed)

	label.add_theme_color_override("font_color", base_color)
	var shadow_alpha = clampf(GLOW_BASE_ALPHA + amplitude * breath, 0.0, 1.0)
	label.add_theme_color_override("font_shadow_color", Color(base_color.r, base_color.g, base_color.b, shadow_alpha))

	if is_selected:
		var scale_pulse = 0.9 + 0.1 * breath
		label.modulate = Color(scale_pulse, scale_pulse, scale_pulse, 1.0)
	else:
		label.modulate = Color(1, 1, 1, 1)

func _activate_selected_option() -> void:
	if is_starting_game or is_confirming:
		return

	var option = selected_option
	_play_confirm_sound()
	_play_glitch(_label_for_option(option), true)

	match option:
		MenuOption.START_GAME:
			# The existing music fade (0.5s) already outlasts the confirm
			# glitch, so no extra delay is needed here; is_starting_game
			# itself blocks any re-entry from a held/repeated ENTER.
			_start_game_flow()
		MenuOption.HIGH_SCORE:
			high_score_requested.emit()
		MenuOption.TOGGLE_WINDOW:
			is_confirming = true
			get_tree().create_timer(CONFIRM_ACTION_DELAY).timeout.connect(func():
				_toggle_fullscreen()
				is_confirming = false
			)
		MenuOption.EXIT:
			is_confirming = true
			get_tree().create_timer(CONFIRM_ACTION_DELAY).timeout.connect(func():
				_exit_game()
			)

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

# ==============================================================================
# MAIN MENU POLISH II: FOCUS/CONFIRM GLITCH + UI AUDIO
# Dedicated one-shot players so UI sound never restarts/interrupts music.
# ==============================================================================

func _play_focus_sound() -> void:
	if focus_audio_player and sound_focus:
		focus_audio_player.stream = sound_focus
		focus_audio_player.play()

func _play_confirm_sound() -> void:
	if confirm_audio_player and sound_click:
		confirm_audio_player.stream = sound_click
		confirm_audio_player.play()

# Cheap arcade "electrical malfunction" micro glitch: a short deterministic
# horizontal jitter sequence on the affected Label via Tween, settling back
# to its authored position. `punchy` selects the stronger confirm variant.
# Any in-flight glitch on the same label is killed first so rapid nav/confirm
# never stacks tweens on top of each other.
func _play_glitch(label: Label, punchy: bool) -> void:
	if not label:
		return
	if label.has_meta("glitch_tween"):
		var old_tween: Tween = label.get_meta("glitch_tween")
		if old_tween and old_tween.is_valid():
			old_tween.kill()
			label.position.x = label.get_meta("glitch_base_x", label.position.x)

	var base_x = label.position.x
	label.set_meta("glitch_base_x", base_x)

	var tween = create_tween()
	label.set_meta("glitch_tween", tween)

	if punchy:
		# Confirm glitch (~180ms): stronger jumps, clearly punchier than focus.
		tween.tween_property(label, "position:x", base_x + 8.0, 0.02)
		tween.tween_property(label, "position:x", base_x - 7.0, 0.02)
		tween.tween_property(label, "position:x", base_x + 5.0, 0.03)
		tween.tween_property(label, "position:x", base_x - 3.0, 0.04)
		tween.tween_property(label, "position:x", base_x, 0.07)
	else:
		# Focus glitch (~100ms): subtle, immediately settles.
		tween.tween_property(label, "position:x", base_x + 3.0, 0.025)
		tween.tween_property(label, "position:x", base_x - 2.0, 0.025)
		tween.tween_property(label, "position:x", base_x, 0.05)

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
	ArcadeCursor.disable() # hand off to the existing gameplay reticle/aiming system
	if music_player:
		music_player.stop()
	_stop_barks()
	start_game_requested.emit()

# ==============================================================================
# METAL MENU BARKS -- SELECTION + TYPEWRITER
# Small, self-contained, driven from _process. One sequence at a time.
# ==============================================================================

# Arm the bark sequence for a fresh Main Menu visit.
func _begin_barks() -> void:
	_barks_running = true
	_bark_state = BarkState.WAIT
	_bark_timer = 0.0
	_bark_typed = 0.0
	_bark_last_index = -1
	_bark_is_first = true
	_bark_wait_time = randf_range(bark_interval_min, bark_interval_max)
	if bark_bubble:
		bark_bubble.visible = false
	if bark_text:
		bark_text.visible_characters = 0

# Stop/hide immediately. Safe to call repeatedly and from any state.
func _stop_barks() -> void:
	_barks_running = false
	_bark_state = BarkState.IDLE
	_bark_timer = 0.0
	_bark_typed = 0.0
	_bark_last_index = -1
	_bark_is_first = true
	if bark_bubble:
		bark_bubble.visible = false
	if bark_text:
		bark_text.visible_characters = 0

# Random index that never repeats the previous bark when more than one exists.
func _pick_bark_index() -> int:
	var count = barks.size()
	if count <= 1:
		return 0
	var idx = randi_range(0, count - 1)
	while idx == _bark_last_index:
		idx = randi_range(0, count - 1)
	_bark_last_index = idx
	return idx

func _process_barks(delta: float) -> void:
	match _bark_state:
		BarkState.WAIT:
			_bark_timer += delta
			if _bark_timer >= _bark_wait_time:
				_start_bark()
		BarkState.TYPING:
			var total = bark_text.get_total_character_count() if bark_text else 0
			# RichTextLabel may not have parsed the freshly-assigned text yet on
			# the first TYPING frame; wait rather than instantly "completing".
			if total <= 0:
				return
			_bark_typed += delta / maxf(bark_type_speed, 0.0001)
			var shown = clampi(int(_bark_typed), 0, total)
			if bark_text:
				bark_text.visible_characters = shown
			if shown >= total:
				if bark_text:
					bark_text.visible_characters = -1
				_bark_state = BarkState.HOLDING
				_bark_timer = 0.0
		BarkState.HOLDING:
			_bark_timer += delta
			if _bark_timer >= bark_hold_time:
				_hide_bark()

func _start_bark() -> void:
	# Empty pool: nothing to say. Idle safely and wait again (never busy-loop).
	if barks.is_empty():
		_bark_state = BarkState.WAIT
		_bark_timer = 0.0
		_bark_wait_time = randf_range(bark_interval_min, bark_interval_max)
		return

	# FIRST BARK CONTRACT: force the deterministic greeting (barks[0]) on the
	# first bark of this Main Menu visit, then fall through to the existing
	# random pool exactly as before. _pick_bark_index()'s own "never repeat
	# _bark_last_index" guard (fed here) is what stops the greeting from
	# being immediately re-selected right after.
	var idx: int
	if _bark_is_first:
		idx = 0
		_bark_is_first = false
		_bark_last_index = idx
	else:
		idx = _pick_bark_index()
	if bark_text:
		bark_text.text = barks[idx]
		bark_text.visible_characters = 0
		# Force RichTextLabel to parse the freshly-assigned text now so the
		# first TYPING frame sees a non-zero character count.
		bark_text.get_total_character_count()
	_bark_typed = 0.0
	if bark_bubble:
		bark_bubble.visible = true
	_bark_state = BarkState.TYPING

func _hide_bark() -> void:
	if bark_bubble:
		bark_bubble.visible = false
	_bark_state = BarkState.WAIT
	_bark_timer = 0.0
	_bark_wait_time = randf_range(bark_interval_min, bark_interval_max)

# ==============================================================================
# METAL MENU BARKS -- NATIVE [url] HYPERLINKS
# Only normal web URLs are ever handed to the OS. Everything else is ignored.
# ==============================================================================

# True only for non-empty http:// or https:// URLs (surrounding space ignored).
func _is_allowed_bark_url(url: String) -> bool:
	var trimmed := url.strip_edges()
	if trimmed.is_empty():
		return false
	for prefix in ALLOWED_BARK_URL_PREFIXES:
		if trimmed.begins_with(prefix):
			return true
	return false

# Validates then dispatches. Returns false (and does nothing) for anything else.
func _open_bark_url(url: String) -> bool:
	if not _is_allowed_bark_url(url):
		return false
	_dispatch_bark_url(url.strip_edges())
	return true

# Single seam for the actual OS launch so tests can verify dispatch without
# opening a real browser. Production behavior is exactly OS.shell_open(url).
func _dispatch_bark_url(url: String) -> void:
	OS.shell_open(url)

# Native RichTextLabel link click. Links are only actionable once the bark is
# fully revealed (HOLDING) -- simple and avoids partial-reveal edge cases.
func _on_bark_text_meta_clicked(meta: Variant) -> void:
	if _bark_state != BarkState.HOLDING:
		return
	_open_bark_url(str(meta))
