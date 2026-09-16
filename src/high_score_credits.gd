extends Node3D
class_name HighScoreCredits

# ==============================================================================
# HIGH SCORE + CREDITS CUT
# One combined screen: static TOP 10 RAIDERS leaderboard + auto-scrolling
# Credits, reached either from Main Menu (view-only) or from genuine run
# completion (with name entry if the final score qualifies).
#
# Architecture: Node3D root (like greybox_arena itself) so the two decorative
# showcase slots can reuse the existing visual-only *_mesh_visual.gd Node3D
# scripts directly in the SAME viewport via a second Camera3D -- no
# SubViewport, no gameplay dependencies (no Area3D/AI/weapons instantiated).
# The 2D UI (Top10/Credits/name entry) lives in a child CanvasLayer, exactly
# like MainMenu/StoryIntro/PauseMenu already do.
# ==============================================================================

signal back_to_main_menu_requested

enum ScreenState { NONE, NAME_ENTRY, RESULT }

# Visual-only Node3D scripts (no Area3D/CollisionShape3D/AI/weapons) reused
# purely for decoration. Six subjects: five enemy archetypes + the player ship.
const SHOWCASE_SCRIPTS: Array = [
	preload("res://src/stinger_mesh_visual.gd"),
	preload("res://src/raider_mesh_visual.gd"),
	preload("res://src/rammer_mesh_visual.gd"),
	preload("res://src/weaver_mesh_visual.gd"),
	preload("res://src/interceptor_mesh_visual.gd"),
	preload("res://src/toroid_player_mesh_visual.gd"),
]
const SHOWCASE_FADE_DURATION: float = 0.4
const SHOWCASE_DISPLAY_DURATION: float = 3.5
const SHOWCASE_DEFAULT_ROTATE_SPEED: float = 0.42
const SHOWCASE_RAMMER_INDEX: int = 2      # slightly faster -- free personality touch
const SHOWCASE_TOROID_INDEX: int = 5      # slightly slower -- free personality touch

const CREDITS_SCROLL_SPEED: float = 26.0 # px/sec, slow enough to read

const CREDITS_TEXT: String = "BAD IDEAS\nMETAL\n\nWORSE IDEAS\nLUMEN (CHATGPT / OPENAI)\n\nART DIRECTION\nMETAL\n\nARTIST\nCHATGPT (OPENAI)\n\nADDITIONAL ART\nMETAL\n\nCODE & OTHER ACCIDENTS\nAGENT JACK (ANTIGRAVITY CLI)\n\nADDITIONAL ACCIDENTS\nAGENT BUTCH (CLAUDE / ANTHROPIC)\n\nAGENT 007\nCUT FOR BUDGET REASONS\n\nVISUAL ABUSE\nMETAL\n\nMUSIC & SYNTHS\nMETAL\n\nMUSIC MUTATION\nTREBLO\n\nWORDS & BAD JOKES\nMETAL + LUMEN (CHATGPT / OPENAI)\n\nVOICE OF SAM\nMETAL / ROBOT TEXT-TO-WAV\n\nPROFESSIONAL BUTTON PRESSING\nMETAL\n\nUNAUTHORIZED BEER ACQUISITION\nGEOMETRIC BASTARDS\n\nBEER RECOVERY SPECIALIST\nSAM\n\n\nTHIRD-PARTY ASSETS & LICENSES\n\nFONT (PXARTEMILMG): EMILMG -- PUBLIC DOMAIN\n\nUI SFX: SOUNDSHELFSTUDIO / PIXABAY\nPIXABAY CONTENT LICENSE\n\nMUSIC: METAL / TREBLO / SUNO\nFINAL TRACKS GENERATED WITH SUNO\nFREE / NON-COMMERCIAL RELEASE\n\nVOICE TOOL: ROBOT TEXT-TO-WAV\n2ND LAW GAMES / ESPEAK NG\n\n\nCREATED WITH\nGODOT ENGINE\nGODOT ENGINE CONTRIBUTORS -- MIT\nSEE GODOT_LICENSE.TXT\n\n\nTHE BEER WAS RECOVERED\n\nWEEKEND SAVED"

var state: ScreenState = ScreenState.NONE
var is_open: bool = false
var pending_score: int = 0
var pending_entries: Array = []
var entered_name: String = ""

var showcase_left_state: Dictionary = {}
var showcase_right_state: Dictionary = {}

@onready var showcase_camera: Camera3D = $ShowcaseCamera3D
@onready var left_mount: Node3D = $ShowcaseLeftMount
@onready var right_mount: Node3D = $ShowcaseRightMount
@onready var ui: CanvasLayer = $UI
@onready var top10_grid: GridContainer = $UI/Layout/Top10Panel/Top10Grid
@onready var credits_clip: Control = $UI/Layout/CreditsPanel/CreditsClip
@onready var credits_content: Label = $UI/Layout/CreditsPanel/CreditsClip/CreditsContent
@onready var name_entry_overlay: Control = $UI/NameEntryOverlay
@onready var name_display: Label = $UI/NameEntryOverlay/Panel/VBoxContainer/NameDisplay

func _ready() -> void:
	set_process(false)
	if ui:
		ui.visible = false
	if name_entry_overlay:
		name_entry_overlay.visible = false
	if credits_content:
		credits_content.text = CREDITS_TEXT
	showcase_left_state = {"mount": left_mount, "node": null, "index": 0, "elapsed": 0.0}
	showcase_right_state = {"mount": right_mount, "node": null, "index": 3, "elapsed": 0.0}

# --- Public entry points -----------------------------------------------------

# Main Menu -> HIGH SCORE: view-only, never touches the leaderboard.
func open_view_only() -> void:
	_show_result(Leaderboard.load_entries())

# Genuine run completion: shows name entry first if the score qualifies,
# otherwise goes straight to the (unmodified) result screen.
func open_for_completion(score: int) -> void:
	var entries = Leaderboard.load_entries()
	if Leaderboard.qualifies(entries, score):
		pending_score = score
		pending_entries = entries
		_show_name_entry()
	else:
		_show_result(entries)

func close() -> void:
	is_open = false
	state = ScreenState.NONE
	if ui:
		ui.visible = false
	set_process(false)
	_stop_showcases()
	# RELEASE POLISH CUT 1: every fresh opening must start from the canonical
	# initial showcase pairing/cycle position, not wherever the previous
	# viewing session's cycle had advanced to -- credits_content's own scroll
	# position is already reset unconditionally by _show_result() on every
	# open, but the showcase index/elapsed were never restored here.
	showcase_left_state["index"] = 0
	showcase_left_state["elapsed"] = 0.0
	showcase_right_state["index"] = 3
	showcase_right_state["elapsed"] = 0.0

# --- Internal state transitions ----------------------------------------------

func _show_name_entry() -> void:
	state = ScreenState.NAME_ENTRY
	ArcadeCursor.enable()
	entered_name = ""
	_update_name_display()
	is_open = true
	if ui:
		ui.visible = true
	if name_entry_overlay:
		name_entry_overlay.visible = true
	set_process(true)

func _confirm_name_entry() -> void:
	var result = Leaderboard.try_insert(pending_entries, entered_name, pending_score)
	Leaderboard.save_entries(result["entries"])
	if name_entry_overlay:
		name_entry_overlay.visible = false
	_show_result(result["entries"])

func _show_result(entries: Array) -> void:
	state = ScreenState.RESULT
	ArcadeCursor.enable()
	_populate_top10(entries)
	if credits_content:
		credits_content.position.y = 0.0
		await get_tree().process_frame # let the Label's auto-size settle once
		if credits_clip:
			credits_content.position.y = credits_clip.size.y
	is_open = true
	if ui:
		ui.visible = true
	if name_entry_overlay:
		name_entry_overlay.visible = false
	set_process(true)
	_start_showcases()

const TOP10_FONT: FontFile = preload("res://assets/fonts/Ikaruga/Ikaruga.ttf")
const TOP10_NAME_COLOR: Color = Color(0.85, 1.9, 2.2, 1.0)
const TOP10_DOTS_COLOR: Color = Color(0.4, 0.75, 0.9, 0.55) # secondary -- readable but never competes with name/score
const TOP10_SCORE_COLOR: Color = Color(0.85, 1.9, 2.2, 1.0)
const TOP10_OUTLINE_COLOR: Color = Color(0, 0, 0, 0.9)

# Real column layout via GridContainer (rank+name / dotted leader / score) --
# NOT manual space-padding. Each row is 3 Labels; the GridContainer sizes
# columns 1 and 3 to their widest cell across all rows, so every score
# terminates at the same X regardless of name length (e.g. JACKBURTON never
# shifts the score column).
func _populate_top10(entries: Array) -> void:
	if not top10_grid:
		return
	for child in top10_grid.get_children():
		child.queue_free()

	for i in range(entries.size()):
		var entry = entries[i]
		var name_str: String = entry["name"]
		var score_str = "%06d" % int(entry["score"])

		var name_label = Label.new()
		name_label.text = "%2d. %s" % [i + 1, name_str]
		_style_top10_label(name_label, TOP10_NAME_COLOR, HORIZONTAL_ALIGNMENT_LEFT)
		top10_grid.add_child(name_label)

		var dots_label = Label.new()
		dots_label.text = ".".repeat(80)
		dots_label.clip_text = true
		dots_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_style_top10_label(dots_label, TOP10_DOTS_COLOR, HORIZONTAL_ALIGNMENT_LEFT)
		top10_grid.add_child(dots_label)

		var score_label = Label.new()
		score_label.text = score_str
		score_label.custom_minimum_size = Vector2(90, 0)
		_style_top10_label(score_label, TOP10_SCORE_COLOR, HORIZONTAL_ALIGNMENT_RIGHT)
		top10_grid.add_child(score_label)

func _style_top10_label(label: Label, color: Color, alignment: HorizontalAlignment) -> void:
	label.add_theme_font_override("font", TOP10_FONT)
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", TOP10_OUTLINE_COLOR)
	label.add_theme_constant_override("outline_size", 3)
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

# --- Name entry input ---------------------------------------------------------

const NAME_ALLOWED_CHARS: String = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-"

func _update_name_display() -> void:
	if name_display:
		name_display.text = entered_name + "_"

func _unhandled_input(event: InputEvent) -> void:
	if not is_open:
		return

	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE and not event.echo:
			get_viewport().set_input_as_handled()
			if state == ScreenState.NAME_ENTRY:
				# Never let ESC silently discard a qualifying score -- confirm
				# with whatever was typed (or the safe fallback) instead.
				_confirm_name_entry()
			else:
				back_to_main_menu_requested.emit()
			return

		if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			if state == ScreenState.NAME_ENTRY:
				get_viewport().set_input_as_handled()
				_confirm_name_entry()
			return

		if state != ScreenState.NAME_ENTRY:
			return

		if event.keycode == KEY_BACKSPACE and not event.echo:
			get_viewport().set_input_as_handled()
			if entered_name.length() > 0:
				entered_name = entered_name.substr(0, entered_name.length() - 1)
				_update_name_display()
		elif event.unicode > 0 and entered_name.length() < Leaderboard.MAX_NAME_LENGTH:
			var ch = char(event.unicode).to_upper()
			if NAME_ALLOWED_CHARS.contains(ch):
				get_viewport().set_input_as_handled()
				entered_name += ch
				_update_name_display()

# --- Per-frame: credits scroll + showcase cycling ------------------------------

func _process(delta: float) -> void:
	if not is_open or state != ScreenState.RESULT:
		return
	_scroll_credits(delta)
	_showcase_update(showcase_left_state, delta)
	_showcase_update(showcase_right_state, delta)

func _scroll_credits(delta: float) -> void:
	if not credits_content or not credits_clip:
		return
	credits_content.position.y -= CREDITS_SCROLL_SPEED * delta
	if credits_content.position.y < -credits_content.size.y:
		credits_content.position.y = credits_clip.size.y

# --- Showcase slots (Dictionary-based small state machine, no nested class) ---

func _start_showcases() -> void:
	if showcase_camera:
		showcase_camera.current = true
	if not showcase_left_state.get("node"):
		_showcase_spawn(showcase_left_state)
	if not showcase_right_state.get("node"):
		_showcase_spawn(showcase_right_state)

func _stop_showcases() -> void:
	_showcase_free(showcase_left_state)
	_showcase_free(showcase_right_state)
	if showcase_camera:
		showcase_camera.current = false

func _showcase_rotate_speed(index: int) -> float:
	if index == SHOWCASE_RAMMER_INDEX:
		return SHOWCASE_DEFAULT_ROTATE_SPEED * 1.4
	if index == SHOWCASE_TOROID_INDEX:
		return SHOWCASE_DEFAULT_ROTATE_SPEED * 0.7
	return SHOWCASE_DEFAULT_ROTATE_SPEED

func _showcase_spawn(showcase_state: Dictionary) -> void:
	var script = SHOWCASE_SCRIPTS[showcase_state["index"]]
	var node = script.new()
	if "auto_rotate" in node:
		node.auto_rotate = false
	node.scale = Vector3.ZERO
	showcase_state["mount"].add_child(node)
	showcase_state["node"] = node
	showcase_state["elapsed"] = 0.0

func _showcase_free(showcase_state: Dictionary) -> void:
	var node = showcase_state.get("node")
	if node and is_instance_valid(node):
		node.queue_free()
	showcase_state["node"] = null

func _showcase_update(showcase_state: Dictionary, delta: float) -> void:
	var node = showcase_state.get("node")
	if not node or not is_instance_valid(node):
		return

	showcase_state["elapsed"] += delta
	var t: float = showcase_state["elapsed"]
	node.rotate_y(_showcase_rotate_speed(showcase_state["index"]) * delta)
	node.rotate_x(0.08 * delta) # tiny secondary axis -- helps read the 3D form

	var fade_in_end = SHOWCASE_FADE_DURATION
	var hold_end = fade_in_end + SHOWCASE_DISPLAY_DURATION
	var fade_out_end = hold_end + SHOWCASE_FADE_DURATION

	var s: float
	if t < fade_in_end:
		s = clampf(t / fade_in_end, 0.0, 1.0)
	elif t < hold_end:
		s = 1.0
	elif t < fade_out_end:
		s = 1.0 - clampf((t - hold_end) / SHOWCASE_FADE_DURATION, 0.0, 1.0)
	else:
		s = 0.0
	node.scale = Vector3.ONE * s

	if t >= fade_out_end:
		_showcase_free(showcase_state)
		showcase_state["index"] = (showcase_state["index"] + 1) % SHOWCASE_SCRIPTS.size()
		_showcase_spawn(showcase_state)
