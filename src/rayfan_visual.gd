class_name RayFanVisual

# ==============================================================================
# CUT 2 (RAY-FAN STAGE 2 FIX + FORTRESS INTEGRATION)
# ==============================================================================
# The single, shared "RAY-FAN presentation mechanics" implementation: the
# 3-state vision-cycle enum, the accepted RETINA_PROTECTION/TARGET_VISION
# visual profiles, the visor drop-in/snap-in-place animation, and the
# fullscreen filter shader parameter application. Extracted verbatim out of
# greybox_arena.gd (which owned all of this alone until now) so FortressStage
# can toggle the SAME RAY-FAN presentation with its own local nodes, instead
# of forking a second implementation.
#
# Deliberately NOT extracted (stays host-specific, in whichever script calls
# these helpers): mode STATE itself (current_rayfan_mode lives on the host,
# since GreyboxArena's Hero Moment 1/2 tutorials and numpad-tuning debug HUD
# read/write it directly and extensively), Stage 3 lava/atmosphere hooks, and
# any banner/HUD text feedback (each host has its own UI conventions). These
# functions are pure: given explicit node/texture arguments, they mutate
# exactly those nodes and return whatever state (a Tween) the caller needs
# to keep locally, mirroring exactly how greybox_arena.gd already tracked
# rayfan_visor_drop_tween itself.
#
# CORRECTION (FORTRESS ENEMY VISUAL PARITY micro cut): GreyboxTarget is NOT
# a Stage 1/2/3-only concept -- Fortress's flying/aerial enemies are real
# GreyboxTarget instances too (see FortressStage._spawn_flying_enemy), spawned
# under its own $Targets root exactly like every other stage. The original
# CUT 2 comment above was simply wrong: it assumed Fortress had no
# GreyboxTarget-equivalent and so left enemy visual attenuation out of
# FortressStage's RAY-FAN entirely, which is the root cause of Fortress
# enemies keeping their normal glow under RAY-FAN. apply_enemy_visual_state()
# below is now shared and used by BOTH hosts.
# ==============================================================================

enum Mode { OFF, RETINA_PROTECTION, TARGET_VISION }

const LENS_PATH: String = "res://assets/Textures/ray-fan_lens.png"
const FRAME_PATH: String = "res://assets/Textures/ray-fan_frame.png"

# RETINA_PROTECTION: accepted/frozen RAY-FAN visual profile.
const RETINA_PROFILE: Dictionary = {
	"exposure": 0.96,
	"highlight_compression": 0.00,
	"tint_strength": 0.00,
	"glow_attenuation": 1.00,
	"mask_scale": 1.34,
	"mask_offset_y": 10.0,
	"enemy_glow_attenuation": 0.25
}

# TARGET_VISION: initial prototype profile (Terminator/Predator-debug-like
# combat sensor view). Not frozen -- Metal tunes further after playtest.
const TARGET_VISION_PROFILE: Dictionary = {
	"exposure": 0.50,
	"highlight_compression": 0.65,
	"tint_strength": 0.00,
	"glow_attenuation": 0.60,
	"enemy_panel_attenuation": 0.15,
	"enemy_wire_energy": 4.00,
	"enemy_wire_color": Color(0.80, 0.95, 1.00),
	"target_mono_strength": 0.85,
	"target_scanline_intensity": 0.35,
	"target_noise_strength": 0.04
}

const INITIAL_WIRE_ENERGY: float = 1.00
const MIN_WIRE_ENERGY: float = 1.00
const MAX_WIRE_ENERGY: float = 4.50
const STEP_WIRE_ENERGY: float = 0.25

const INITIAL_LENS_OPACITY: float = 0.40
const MIN_LENS_OPACITY: float = 0.40
const MAX_LENS_OPACITY: float = 1.00
const STEP_LENS_OPACITY: float = 0.05

const VISOR_ENTRANCE_DURATION: float = 0.5

static func load_lens_texture() -> Texture2D:
	if ResourceLoader.exists(LENS_PATH):
		return load(LENS_PATH)
	var img = Image.load_from_file(ProjectSettings.globalize_path(LENS_PATH))
	return ImageTexture.create_from_image(img) if img else null

static func load_frame_texture() -> Texture2D:
	if ResourceLoader.exists(FRAME_PATH):
		return load(FRAME_PATH)
	var img = Image.load_from_file(ProjectSettings.globalize_path(FRAME_PATH))
	return ImageTexture.create_from_image(img) if img else null

# Sets the visor Lens/Frame directly to their final resting transform with no
# tween/animation -- used when the visor is already known to be in place
# (e.g. Hero Moment 1's tutorial completing its first real V press).
static func snap_visor(lens_rect: TextureRect, frame_rect: TextureRect, tex_lens: Texture2D, tex_frame: Texture2D,
		mask_scale: float, mask_offset_y: float, lens_opacity: float, drop_tween: Tween) -> void:
	if drop_tween and drop_tween.is_valid():
		drop_tween.kill()
	if lens_rect:
		lens_rect.texture = tex_lens
		lens_rect.visible = true
		lens_rect.modulate.a = lens_opacity
		lens_rect.scale = Vector2(mask_scale, mask_scale)
		lens_rect.pivot_offset = lens_rect.size * 0.5
		lens_rect.position.y = mask_offset_y
	if frame_rect:
		frame_rect.texture = tex_frame
		frame_rect.visible = true
		frame_rect.modulate.a = 1.00
		frame_rect.scale = Vector2(mask_scale, mask_scale)
		frame_rect.pivot_offset = frame_rect.size * 0.5
		frame_rect.position.y = mask_offset_y

# Slides the Lens/Frame down from just above the screen into their final
# resting position. `host` supplies the Tween (any Node works via its own
# create_tween()) -- the caller is expected to store the returned Tween in
# its own local "drop tween" var, exactly as before this extraction.
static func drop_in_visor(host: Node, lens_rect: TextureRect, frame_rect: TextureRect, tex_lens: Texture2D, tex_frame: Texture2D,
		mask_scale: float, mask_offset_y: float, lens_opacity: float, duration: float, drop_tween: Tween,
		on_finished: Callable = Callable()) -> Tween:
	if drop_tween and drop_tween.is_valid():
		drop_tween.kill()

	var start_y = mask_offset_y - 700.0

	if lens_rect:
		lens_rect.texture = tex_lens
		lens_rect.visible = true
		lens_rect.modulate.a = lens_opacity
		lens_rect.scale = Vector2(mask_scale, mask_scale)
		lens_rect.pivot_offset = lens_rect.size * 0.5
		lens_rect.position.y = start_y
	if frame_rect:
		frame_rect.texture = tex_frame
		frame_rect.visible = true
		frame_rect.modulate.a = 1.00
		frame_rect.scale = Vector2(mask_scale, mask_scale)
		frame_rect.pivot_offset = frame_rect.size * 0.5
		frame_rect.position.y = start_y

	var tween = host.create_tween()
	tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if lens_rect:
		tween.tween_property(lens_rect, "position:y", mask_offset_y, duration)
	if frame_rect:
		tween.parallel().tween_property(frame_rect, "position:y", mask_offset_y, duration)
	if on_finished.is_valid():
		tween.finished.connect(on_finished)
	return tween

# Completely disables the visor (no drop-out animation -- matches the
# existing instant-hide OFF behavior).
static func hide_visor_instant(lens_rect: TextureRect, frame_rect: TextureRect) -> void:
	if lens_rect:
		lens_rect.visible = false
		lens_rect.modulate.a = 0.0
	if frame_rect:
		frame_rect.visible = false
		frame_rect.modulate.a = 0.0

# Fullscreen filter shader parameter application, one function per mode.
# filter_rect's material is expected to be the existing RAY-FAN ShaderMaterial
# (same shader resource used by both hosts) or null, in which case this is a
# harmless no-op (matches the existing `if rayfan_filter_rect:` guard style).
static func disable_filter(filter_rect: ColorRect) -> void:
	if not filter_rect:
		return
	filter_rect.visible = false
	if filter_rect.material is ShaderMaterial:
		var sm := filter_rect.material as ShaderMaterial
		sm.set_shader_parameter("filter_enabled", false)
		sm.set_shader_parameter("target_vision_enabled", false)

static func apply_retina_filter(filter_rect: ColorRect) -> void:
	if not filter_rect:
		return
	filter_rect.visible = true
	if filter_rect.material is ShaderMaterial:
		var sm := filter_rect.material as ShaderMaterial
		sm.set_shader_parameter("filter_enabled", true)
		sm.set_shader_parameter("target_vision_enabled", false)
		sm.set_shader_parameter("exposure", RETINA_PROFILE["exposure"])
		sm.set_shader_parameter("highlight_compression", RETINA_PROFILE["highlight_compression"])
		sm.set_shader_parameter("tint_strength", RETINA_PROFILE["tint_strength"])
		sm.set_shader_parameter("glow_attenuation", RETINA_PROFILE["glow_attenuation"])

static func apply_target_vision_filter(filter_rect: ColorRect) -> void:
	if not filter_rect:
		return
	filter_rect.visible = true
	if filter_rect.material is ShaderMaterial:
		var sm := filter_rect.material as ShaderMaterial
		sm.set_shader_parameter("filter_enabled", true)
		sm.set_shader_parameter("target_vision_enabled", true)
		sm.set_shader_parameter("exposure", TARGET_VISION_PROFILE["exposure"])
		sm.set_shader_parameter("highlight_compression", TARGET_VISION_PROFILE["highlight_compression"])
		sm.set_shader_parameter("tint_strength", TARGET_VISION_PROFILE["tint_strength"])
		sm.set_shader_parameter("glow_attenuation", TARGET_VISION_PROFILE["glow_attenuation"])
		sm.set_shader_parameter("target_mono_strength", TARGET_VISION_PROFILE["target_mono_strength"])
		sm.set_shader_parameter("target_scanline_intensity", TARGET_VISION_PROFILE["target_scanline_intensity"])
		sm.set_shader_parameter("target_noise_strength", TARGET_VISION_PROFILE["target_noise_strength"])

# Applies the RAY-FAN enemy visual state (panel attenuation / wire energy /
# optional wire color override) to every enemy under `targets_root` that
# exposes the existing set_rayfan_visual_state() contract (GreyboxTarget,
# reused as-is by every host -- Fortress's flying enemies included). Uses
# duck-typing (has_method) rather than an `is GreyboxTarget` check so this
# shared, generic file never needs to depend on that Stage-1/2/3-authored
# class directly. A missing/null targets_root is a harmless no-op, matching
# the existing `if not targets_root: return` guard style used throughout
# this codebase.
static func apply_enemy_visual_state(targets_root: Node, panel_attenuation: float, wire_energy: float, wire_color_override = null) -> void:
	if not targets_root:
		return
	for child in targets_root.get_children():
		if child.has_method("set_rayfan_visual_state"):
			child.set_rayfan_visual_state(panel_attenuation, wire_energy, wire_color_override)
