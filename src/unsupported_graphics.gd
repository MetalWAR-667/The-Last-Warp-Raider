extends CanvasLayer

# ==============================================================================
# UNSUPPORTED GRAPHICS SCREEN
# Shown only when the effective renderer is not Godot Forward+. Standalone and
# deliberately plain: ColorRect + Labels + one Button, no shaders or effects
# that would themselves require Forward+. ESC (or the EXIT control) quits.
# There is intentionally no "continue anyway" fallback.
# ==============================================================================

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var exit_button: Button = get_node_or_null("Center/VBox/ExitButton")
	if exit_button:
		exit_button.pressed.connect(_quit)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_quit()

func _quit() -> void:
	get_tree().quit()
