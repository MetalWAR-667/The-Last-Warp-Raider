extends Control
class_name AimReticle

var aim_2d_pos: Vector2 = Vector2.ZERO
var reticle_color: Color = Color(0.2, 1.0, 0.5, 0.9)
var has_target_lock: bool = false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	aim_2d_pos = get_viewport_rect().size * 0.5

func update_reticle_position(pos: Vector2, is_locked: bool = false) -> void:
	aim_2d_pos = pos
	has_target_lock = is_locked
	queue_redraw()

func _draw() -> void:
	var color = Color(1.0, 0.3, 0.3, 0.95) if has_target_lock else reticle_color
	var radius = 18.0 if has_target_lock else 14.0
	var inner_gap = 6.0
	var outer_len = 22.0
	
	# Central aiming ring
	draw_arc(aim_2d_pos, radius, 0, TAU, 32, color, 2.0, true)
	
	# Center dot
	draw_circle(aim_2d_pos, 2.0, color)
	
	# 4 Crosshair ticks into depth
	draw_line(aim_2d_pos + Vector2(inner_gap, 0), aim_2d_pos + Vector2(outer_len, 0), color, 2.0)
	draw_line(aim_2d_pos - Vector2(inner_gap, 0), aim_2d_pos - Vector2(outer_len, 0), color, 2.0)
	draw_line(aim_2d_pos + Vector2(0, inner_gap), aim_2d_pos + Vector2(0, outer_len), color, 2.0)
	draw_line(aim_2d_pos - Vector2(0, inner_gap), aim_2d_pos - Vector2(0, outer_len), color, 2.0)
	
	# Diagonal depth chevron accents (giving that 80s HUD vector cockpit feel)
	var diag_gap = radius + 3.0
	var diag_len = 5.0
	draw_line(aim_2d_pos + Vector2(diag_gap, diag_gap), aim_2d_pos + Vector2(diag_gap + diag_len, diag_gap), color, 1.5)
	draw_line(aim_2d_pos + Vector2(diag_gap, diag_gap), aim_2d_pos + Vector2(diag_gap, diag_gap + diag_len), color, 1.5)
	
	draw_line(aim_2d_pos + Vector2(-diag_gap, diag_gap), aim_2d_pos + Vector2(-diag_gap - diag_len, diag_gap), color, 1.5)
	draw_line(aim_2d_pos + Vector2(-diag_gap, diag_gap), aim_2d_pos + Vector2(-diag_gap, diag_gap + diag_len), color, 1.5)
	
	draw_line(aim_2d_pos + Vector2(diag_gap, -diag_gap), aim_2d_pos + Vector2(diag_gap + diag_len, -diag_gap), color, 1.5)
	draw_line(aim_2d_pos + Vector2(diag_gap, -diag_gap), aim_2d_pos + Vector2(diag_gap, -diag_gap - diag_len), color, 1.5)
	
	draw_line(aim_2d_pos + Vector2(-diag_gap, -diag_gap), aim_2d_pos + Vector2(-diag_gap - diag_len, -diag_gap), color, 1.5)
	draw_line(aim_2d_pos + Vector2(-diag_gap, -diag_gap), aim_2d_pos + Vector2(-diag_gap, -diag_gap - diag_len), color, 1.5)
