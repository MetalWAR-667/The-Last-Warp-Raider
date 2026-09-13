extends Control
class_name RayFanTargetMarkers

# ==============================================================================
# RELEASE POLISH CUT 2 -- RAY-FAN TARGET MARKERS
# ==============================================================================
# The one useful idea TARGET_VISION used to provide (enemy identification
# against bright/emissive backgrounds) survives here as a much simpler part
# of the single RAY-FAN mode: a pulsing bracket drawn at each live enemy's
# projected screen position while RAY-FAN is active. This is NOT a second
# vision mode -- no shader/material switching, no giant HUD, no labels/
# distances/names. A single shared, host-agnostic Control (mirrors
# rayfan_visual.gd's "one shared implementation, instanced by each host"
# pattern) told which Camera3D and which enemy-container Node to read every
# frame. Purely a read-only visual overlay: never touches targeting/picking,
# collision, or score, and never becomes a permanent per-enemy scene child --
# there is exactly one of these nodes per host, reused every frame.
# ==============================================================================

const PULSE_SPEED: float = 6.0 # a clear, readable blink -- not seizure-fast
const PULSE_MIN_ALPHA: float = 0.35
const PULSE_MAX_ALPHA: float = 1.0
const MARKER_COLOR: Color = Color(0.85, 1.9, 2.2, 1.0)
const BRACKET_HALF_SIZE: float = 22.0
const BRACKET_ARM_LEN: float = 8.0
const BRACKET_LINE_WIDTH: float = 2.0

var host_camera: Camera3D = null
var enemies_root: Node = null
var is_active: bool = false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)

# Called by the host whenever RAY-FAN turns on/off (see _set_rayfan_mode in
# greybox_arena.gd / fortress_stage.gd). Markers disappear immediately when
# RAY-FAN turns OFF -- both via this explicit call and, defensively, via the
# is_active guard at the top of _draw() below.
func set_active(active: bool) -> void:
	if is_active == active:
		return
	is_active = active
	set_process(is_active)
	queue_redraw()

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if not is_active or not host_camera or not enemies_root:
		return
	var pulse = PULSE_MIN_ALPHA + (PULSE_MAX_ALPHA - PULSE_MIN_ALPHA) * (0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * PULSE_SPEED))
	var color = Color(MARKER_COLOR.r, MARKER_COLOR.g, MARKER_COLOR.b, pulse)
	for enemy in enemies_root.get_children():
		# Duck-typed "is a RAY-FAN-aware enemy" check -- the exact same
		# contract apply_enemy_visual_state() already uses, so this never
		# needs to depend on GreyboxTarget directly and automatically tracks
		# only living/valid enemies (a dead/despawned one is simply no longer
		# a child here, so its marker vanishes on the very next frame with no
		# per-enemy bookkeeping required).
		if not is_instance_valid(enemy) or enemy.is_queued_for_deletion():
			continue
		if not enemy.has_method("set_rayfan_visual_state"):
			continue
		if host_camera.is_position_behind(enemy.global_position):
			continue
		_draw_bracket(host_camera.unproject_position(enemy.global_position), color)

func _draw_bracket(center: Vector2, color: Color) -> void:
	var h = BRACKET_HALF_SIZE
	var a = BRACKET_ARM_LEN
	# 4 corner brackets -- "simple target/brackets" language only, no fill,
	# no text, no distance/name readout.
	draw_line(center + Vector2(-h, -h), center + Vector2(-h + a, -h), color, BRACKET_LINE_WIDTH)
	draw_line(center + Vector2(-h, -h), center + Vector2(-h, -h + a), color, BRACKET_LINE_WIDTH)
	draw_line(center + Vector2(h, -h), center + Vector2(h - a, -h), color, BRACKET_LINE_WIDTH)
	draw_line(center + Vector2(h, -h), center + Vector2(h, -h + a), color, BRACKET_LINE_WIDTH)
	draw_line(center + Vector2(-h, h), center + Vector2(-h + a, h), color, BRACKET_LINE_WIDTH)
	draw_line(center + Vector2(-h, h), center + Vector2(-h, h - a), color, BRACKET_LINE_WIDTH)
	draw_line(center + Vector2(h, h), center + Vector2(h - a, h), color, BRACKET_LINE_WIDTH)
	draw_line(center + Vector2(h, h), center + Vector2(h, h - a), color, BRACKET_LINE_WIDTH)
