extends CanvasLayer
class_name MetalTutorial

# ==============================================================================
# PLAYABLE METAL TUTORIAL CUT
# Presentation-only layer for the pre-Stage-1 playable tutorial: a Metal
# transmission portrait (cheap 4-frame retro talk-cycle), a large action-order
# label, a control-hint label, and a short dialogue line. ALL gameplay logic
# (the lesson state machine, real POWER/shield/roll authorities, training
# target spawning) lives in greybox_arena.gd -- this node only presents
# whatever it's told via show_step()/idle()/open()/close().
# ==============================================================================

# Cheap retro talk-cycle: avatar_1 (idle/closed) -> avatar_2 (talking) ->
# avatar_3 (emphatic) -> avatar_2, looping at ~7 FPS while Metal is speaking.
const TALK_FRAME_SEQUENCE: Array[int] = [0, 1, 2, 1]
const TALK_FRAME_DURATION: float = 1.0 / 7.0
const PUNCHLINE_AVATAR_INDEX: int = 3

var avatar_textures: Array[Texture2D] = []
var talk_timer: float = 0.0
var talk_frame_idx: int = 0
var is_talking: bool = false

@onready var portrait_rect: TextureRect = $Layout/TransmissionPanel/Row/Portrait
@onready var command_label: Label = $Layout/CommandLabel
@onready var control_label: Label = $Layout/ControlLabel
@onready var metal_line_label: Label = $Layout/TransmissionPanel/Row/DialogueColumn/MetalLineLabel

func _ready() -> void:
	visible = false
	set_process(false)
	avatar_textures = [
		preload("res://assets/Textures/tutorial/metal_avatar_1.png"),
		preload("res://assets/Textures/tutorial/metal_avatar_2.png"),
		preload("res://assets/Textures/tutorial/metal_avatar_3.png"),
		preload("res://assets/Textures/tutorial/metal_avatar_4.png"),
	]
	_set_avatar(0)

func open() -> void:
	visible = true

func close() -> void:
	visible = false
	set_process(false)
	is_talking = false

# command_text: large action order ("MOVE IT!"). control_text: the literal
# current control binding (may be multi-line, may be empty). metal_line:
# Metal's short in-character comment. punchline: true selects avatar_4 and
# skips the talk-cycle (used for the final approval beat only).
func show_step(command_text: String, control_text: String, metal_line: String, punchline: bool = false) -> void:
	if command_label:
		command_label.text = command_text
	if control_label:
		control_label.text = control_text
		control_label.visible = not control_text.is_empty()
	if metal_line_label:
		metal_line_label.text = "\"%s\"" % metal_line
	if punchline:
		is_talking = false
		set_process(false)
		_set_avatar(PUNCHLINE_AVATAR_INDEX)
	else:
		is_talking = true
		talk_timer = 0.0
		talk_frame_idx = 0
		_set_avatar(TALK_FRAME_SEQUENCE[0])
		set_process(true)

func _process(delta: float) -> void:
	if not is_talking:
		return
	talk_timer += delta
	if talk_timer >= TALK_FRAME_DURATION:
		talk_timer = 0.0
		talk_frame_idx = (talk_frame_idx + 1) % TALK_FRAME_SEQUENCE.size()
		_set_avatar(TALK_FRAME_SEQUENCE[talk_frame_idx])

func _set_avatar(index: int) -> void:
	if portrait_rect and index >= 0 and index < avatar_textures.size():
		portrait_rect.texture = avatar_textures[index]
