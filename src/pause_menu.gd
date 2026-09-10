extends CanvasLayer
class_name PauseMenu

# ==============================================================================
# PAUSE MENU CUT: minimal run pause.
# Two options only: RESUME / MAIN MENU. Reuses the same manual label-based
# menu pattern already established by main_menu.gd (no native Button, no
# Theme resource, keyboard + mouse navigation, same neon color language).
# This node runs at PROCESS_MODE_WHEN_PAUSED so it stays interactive while
# the rest of the SceneTree (gameplay) is frozen by get_tree().paused.
# ==============================================================================

signal resume_requested
signal main_menu_requested

enum PauseOption { RESUME = 0, MAIN_MENU = 1 }

const COLOR_SELECTED: Color = Color(1.3, 0.55, 2.3, 1.0)   # light purple
const COLOR_UNSELECTED: Color = Color(0.55, 1.0, 1.9, 1.0) # light blue

var selected_option: int = PauseOption.RESUME

@onready var resume_label: Label = $CenterContainer/Panel/VBoxContainer/ResumeOption
@onready var main_menu_label: Label = $CenterContainer/Panel/VBoxContainer/MainMenuOption

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	visible = false
	_connect_mouse_signals()

func _connect_mouse_signals() -> void:
	if resume_label:
		resume_label.mouse_entered.connect(func(): _set_selected(PauseOption.RESUME))
		resume_label.gui_input.connect(func(event): _on_option_gui_input(event, PauseOption.RESUME))
	if main_menu_label:
		main_menu_label.mouse_entered.connect(func(): _set_selected(PauseOption.MAIN_MENU))
		main_menu_label.gui_input.connect(func(event): _on_option_gui_input(event, PauseOption.MAIN_MENU))

func open() -> void:
	selected_option = PauseOption.RESUME
	_update_visuals()
	visible = true

func close() -> void:
	visible = false

func _set_selected(option: int) -> void:
	if selected_option == option:
		return
	selected_option = option
	_update_visuals()

func _update_visuals() -> void:
	if resume_label:
		resume_label.add_theme_color_override("font_color", COLOR_SELECTED if selected_option == PauseOption.RESUME else COLOR_UNSELECTED)
	if main_menu_label:
		main_menu_label.add_theme_color_override("font_color", COLOR_SELECTED if selected_option == PauseOption.MAIN_MENU else COLOR_UNSELECTED)

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return

	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			resume_requested.emit()
		elif event.keycode == KEY_UP or event.keycode == KEY_W:
			get_viewport().set_input_as_handled()
			_navigate(-1)
		elif event.keycode == KEY_DOWN or event.keycode == KEY_S:
			get_viewport().set_input_as_handled()
			_navigate(1)
		elif event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER or event.keycode == KEY_SPACE:
			get_viewport().set_input_as_handled()
			_activate_selected()

func _navigate(dir: int) -> void:
	var new_option = (selected_option + dir) % 2
	if new_option < 0:
		new_option += 2
	_set_selected(new_option)

func _on_option_gui_input(event: InputEvent, option: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_set_selected(option)
		_activate_selected()

func _activate_selected() -> void:
	match selected_option:
		PauseOption.RESUME:
			resume_requested.emit()
		PauseOption.MAIN_MENU:
			main_menu_requested.emit()
