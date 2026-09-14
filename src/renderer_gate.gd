extends RefCounted
class_name RendererGate

# ==============================================================================
# RENDERER GATE — FORWARD+ REQUIRED
# The Last Warp Raider's presentation relies on Forward+ HDR glow. There is no
# degraded renderer mode and no compatibility fallback: if the renderer Godot
# actually selected at runtime is not Forward+, boot is aborted.
#
# This checks the effective runtime rendering method only -- never GPU name,
# vendor, OS version, or project settings.
# ==============================================================================

const REQUIRED_RENDERER: String = "forward_plus"

# Test-only override. Never set by normal gameplay; lets tests and manual
# validation exercise the unsupported branch without changing hardware.
static var _test_override_method: String = ""

static func is_supported(rendering_method: String) -> bool:
	return rendering_method == REQUIRED_RENDERER

static func current_method() -> String:
	if _test_override_method != "":
		return _test_override_method
	return RenderingServer.get_current_rendering_method()

static func set_test_override_method(rendering_method: String) -> void:
	_test_override_method = rendering_method

static func clear_test_override_method() -> void:
	_test_override_method = ""
