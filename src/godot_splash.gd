extends CanvasLayer
class_name GodotSplash

# ==============================================================================
# GODOT WINNERS SPLASH CUT
# The very first visual splash shown on launch, before the existing MetalLabs
# splash. Minimal fade in -> hold -> fade out -> signal completion. Reuses the
# exact same skip input policy as the existing MetalLabs splash
# (SPACE/ENTER/left-click) -- no new input framework.
# ==============================================================================

signal splash_completed

const FADE_IN_DURATION: float = 0.3
const HOLD_DURATION: float = 2.2
const FADE_OUT_DURATION: float = 0.3

var elapsed_time: float = 0.0
var is_active: bool = false

@onready var image_rect: TextureRect = $ImageRect

func _ready() -> void:
	layer = 70
	visible = false
	set_process(false)

func start_splash() -> void:
	elapsed_time = 0.0
	is_active = true
	visible = true
	if image_rect:
		image_rect.modulate = Color(1, 1, 1, 0)
	set_process(true)

func _process(delta: float) -> void:
	if not is_active:
		return
	elapsed_time += delta
	var total_duration = FADE_IN_DURATION + HOLD_DURATION + FADE_OUT_DURATION
	var alpha: float = 1.0
	if elapsed_time < FADE_IN_DURATION:
		alpha = clampf(elapsed_time / FADE_IN_DURATION, 0.0, 1.0)
	elif elapsed_time < FADE_IN_DURATION + HOLD_DURATION:
		alpha = 1.0
	elif elapsed_time < total_duration:
		var fade_out_t = elapsed_time - FADE_IN_DURATION - HOLD_DURATION
		alpha = 1.0 - clampf(fade_out_t / FADE_OUT_DURATION, 0.0, 1.0)
	else:
		_finish_splash()
		return
	if image_rect:
		image_rect.modulate = Color(1, 1, 1, alpha)

func _unhandled_input(event: InputEvent) -> void:
	if not is_active:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE or event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			get_viewport().set_input_as_handled()
			skip_splash()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		skip_splash()

func skip_splash() -> void:
	if not is_active:
		return
	_finish_splash()

func _finish_splash() -> void:
	is_active = false
	set_process(false)
	visible = false
	splash_completed.emit()
