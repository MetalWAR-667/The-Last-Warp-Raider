extends RefCounted
class_name ArcadeCursor

# ==============================================================================
# ARCADE TARGET CURSOR CUT
# One small custom OS-level mouse cursor shared by Main Menu and High Score /
# Credits. Uses Godot's real custom-cursor API (Input.set_custom_mouse_cursor)
# rather than a drawn Control -- the OS composites this cursor directly at the
# real pointer position, on top of the window, completely independent of the
# project's viewport stretch/canvas scaling. That makes correct alignment
# structural rather than something to calculate: as long as the hotspot is the
# image's own center, the visible target center always equals the real mouse
# position, at any resolution, at any screen edge.
#
# Procedurally generated (no external asset file, no shader).
# ==============================================================================

const SIZE: int = 28
const CENTER: int = 14

static var _texture: ImageTexture = null

static func _build_texture() -> ImageTexture:
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0)) # transparent canvas

	var outline := Color(0.0, 0.05, 0.05, 0.95) # dark contrast edge, readable over bright or dark backdrops
	var cyan := Color(0.3, 0.95, 1.0, 1.0)      # neon cyan, matches the project's existing vector/arcade language

	# Outline pass -- compact crosshair target: four ticks + center dot,
	# gap in the middle (per the requested silhouette), slightly larger than
	# the cyan fill pass below so it reads as a high-contrast edge.
	img.fill_rect(Rect2i(2, 12, 9, 4), outline)   # left tick
	img.fill_rect(Rect2i(17, 12, 9, 4), outline)  # right tick
	img.fill_rect(Rect2i(12, 2, 4, 9), outline)   # top tick
	img.fill_rect(Rect2i(12, 17, 4, 9), outline)  # bottom tick
	img.fill_rect(Rect2i(12, 12, 4, 4), outline)  # center

	# Cyan fill pass, 1px inset from the outline on every side.
	img.fill_rect(Rect2i(3, 13, 7, 2), cyan)
	img.fill_rect(Rect2i(18, 13, 7, 2), cyan)
	img.fill_rect(Rect2i(13, 3, 2, 7), cyan)
	img.fill_rect(Rect2i(13, 18, 2, 7), cyan)
	img.fill_rect(Rect2i(13, 13, 2, 2), cyan)

	return ImageTexture.create_from_image(img)

# Activates the arcade target cursor. Safe to call repeatedly (Main Menu and
# High Score/Credits both call this on their own opening; idempotent).
static func enable() -> void:
	if not _texture:
		_texture = _build_texture()
	Input.set_custom_mouse_cursor(_texture, Input.CURSOR_ARROW, Vector2(CENTER, CENTER))

# Restores the default OS arrow. Called exactly once, at the point Main Menu
# hands off into real gameplay (Story Intro/Run Intro/Tutorial/Stage 1),
# where the existing gameplay reticle/aiming system takes over instead.
static func disable() -> void:
	Input.set_custom_mouse_cursor(null, Input.CURSOR_ARROW)
