extends HBoxContainer
class_name SamLivesDisplay

# ==============================================================================
# RELEASE POLISH CUT 4: SAM LIVES / HULL INDICATOR
# One icon per remaining hull point, drawn directly beneath SCORE.
# The icons ARE the counter -- no HULL text, no numeric value, no bar.
# Reads the existing PlayerShip.current_hull authority (via hull_changed);
# never a second lives system.
# ==============================================================================

const ICON_TEXTURE: Texture2D = preload("res://assets/Textures/sam_life.png")
const ICON_SIZE: float = 26.0
const ICON_SEPARATION: int = 4

var _icons: Array[TextureRect] = []

func _ready() -> void:
	alignment = BoxContainer.ALIGNMENT_END
	add_theme_constant_override("separation", ICON_SEPARATION)
	if _icons.is_empty():
		_build_icons(3)

func _build_icons(max_lives: int) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_icons.clear()
	for _i in range(maxi(0, max_lives)):
		var icon := TextureRect.new()
		icon.texture = ICON_TEXTURE
		icon.custom_minimum_size = Vector2(ICON_SIZE, ICON_SIZE)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(icon)
		_icons.append(icon)

# Authoritative update -- call with PlayerShip.current_hull / max_hull.
# A shield absorption leaves current_hull unchanged, so no icon is removed;
# only a real hull decrement hides an icon.
func set_lives(current: int, max_lives: int) -> void:
	var max_val := maxi(1, max_lives)
	if _icons.size() != max_val:
		_build_icons(max_val)
	var shown := clampi(current, 0, max_val)
	for i in range(_icons.size()):
		_icons[i].visible = i < shown

func get_icon_count() -> int:
	return _icons.size()

func get_visible_icon_count() -> int:
	var count := 0
	for icon in _icons:
		if icon.visible:
			count += 1
	return count
