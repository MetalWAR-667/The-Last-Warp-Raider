extends CanvasLayer
class_name PhotosensitivityWarning

# ==============================================================================
# STARTUP -- PHOTOSENSITIVITY / EPILEPSY WARNING
# The very first thing shown on a normal launch, before the existing MetalLabs
# logo (src/main_menu.gd's MenuState.SPLASH). Mirrors src/godot_splash.gd's
# structural conventions (a plain CanvasLayer with its own draw-order `layer`
# set in code, a full-rect black Background ColorRect) but is deliberately
# NOT a fade/phase machine like that splash -- the whole point of this screen
# is to be calm, static, and legible, so it just shows until dismissed with
# no animation/flash/glow of its own.
# ==============================================================================

signal warning_dismissed

var is_active: bool = false

# RELEASE POLISH CUT 1: one-shot cross-scene-reload flag. The Warning screen
# is boot-only -- it must never reappear on the return trip from a completed
# run, which reloads greybox_arena.tscn (re-running its full _ready()) via
# the exact same authority as a cold launch. Mirrors the existing
# GreyboxTarget.debug_overlay_visible static-flag idiom: a static var belongs
# to this script's class definition, not any node instance, so it survives a
# change_scene_to_file() reload. Whoever is about to trigger that reload sets
# it; the next greybox_arena.gd _ready() consumes it (and resets it to false)
# exactly once.
static var skip_on_next_load: bool = false

func _ready() -> void:
	# Above MainMenu's own SplashLayer (60) / GodotSplash (70), below
	# PauseMenu (100) -- see docs audit of the CanvasLayer registry.
	layer = 90
	visible = false
	set_process(false)

func start_warning() -> void:
	is_active = true
	visible = true

func _continue() -> void:
	if not is_active:
		return
	is_active = false
	visible = false
	warning_dismissed.emit()

# "PRESS ANY KEY TO CONTINUE" means exactly that -- genuinely any keyboard
# key, not the narrow SPACE/ENTER/KP_ENTER whitelist every other startup
# screen (godot_splash/main_menu/story_intro) uses, since that whitelist
# would silently contradict the displayed instruction. A left mouse click is
# also accepted, matching those same screens' existing generic mouse-confirm
# convention. No gamepad handling is added: nothing else in this project
# reads gamepad input, so that would be a new input capability, not a reuse
# of an existing one.
func _unhandled_input(event: InputEvent) -> void:
	if not is_active:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		_continue()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		_continue()
