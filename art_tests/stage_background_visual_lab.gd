extends Node3D
class_name StageBackgroundVisualLab

# ==============================================================================
# VISUAL LAB — STAGE BACKGROUND LANGUAGE 01
# Isolated interactive visual exploration environment for:
#   [1] STAGE 1 — GIVE BACK MY BEER / DESTINATION
#   [2] STAGE 2 - APPROACH TO GEOMETRIC BASTARDS H.Q.
#   [3] STAGE 3 — KNOCK KNOCK / WARP (RETINA MELT)
# ==============================================================================

const Stage1DeepSpaceBG = preload("res://art_tests/stage1_deep_space_bg.gd")
const Stage2DistortedApproachBG = preload("res://art_tests/stage2_distorted_approach_bg.gd")
const Stage3HyperspaceWarpBG = preload("res://art_tests/stage3_hyperspace_warp_bg.gd")
const ReadabilityReference = preload("res://art_tests/readability_reference.gd")

enum StageSelection {
	STAGE_1_DEEP_SPACE = 1,
	STAGE_2_DISTORTED_APPROACH = 2,
	STAGE_3_HYPERSPACE = 3
}

@export var current_stage: StageSelection = StageSelection.STAGE_1_DEEP_SPACE
@export_range(0.0, 1.0) var master_intensity: float = 0.5

var is_paused: bool = false
var show_readability_ref: bool = true
var glow_enabled: bool = true
var is_lowres_subviewport: bool = false

# Node references
var bg_stage1: Stage1DeepSpaceBG
var bg_stage2: Stage2DistortedApproachBG
var bg_stage3: Stage3HyperspaceWarpBG
var readability_ref: ReadabilityReference
var world_env: WorldEnvironment
var ui_label: Label
var ui_sublabel: Label

func _ready() -> void:
	_setup_environment()
	_setup_backgrounds()
	_setup_readability_reference()
	_setup_ui()
	_switch_stage(StageSelection.STAGE_1_DEEP_SPACE)

func _setup_environment() -> void:
	world_env = WorldEnvironment.new()
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.008, 0.012, 0.025, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.6, 0.8, 1.0)
	
	# Forward+ tuned HDR Glow
	env.glow_enabled = true
	env.glow_intensity = 0.95
	env.glow_strength = 1.05
	env.glow_bloom = 0.28
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_hdr_threshold = 1.2
	env.glow_hdr_scale = 1.6
	
	world_env.environment = env
	add_child(world_env)

func _setup_backgrounds() -> void:
	var bg_root = Node3D.new()
	bg_root.name = "BackgroundRoot"
	add_child(bg_root)
	
	bg_stage1 = Stage1DeepSpaceBG.new()
	bg_stage1.name = "Stage1Background"
	bg_root.add_child(bg_stage1)
	
	bg_stage2 = Stage2DistortedApproachBG.new()
	bg_stage2.name = "Stage2Background"
	bg_root.add_child(bg_stage2)
	
	bg_stage3 = Stage3HyperspaceWarpBG.new()
	bg_stage3.name = "Stage3Background"
	bg_root.add_child(bg_stage3)

func _setup_readability_reference() -> void:
	readability_ref = ReadabilityReference.new()
	readability_ref.name = "ReadabilityReference"
	add_child(readability_ref)

func _setup_ui() -> void:
	var canvas = CanvasLayer.new()
	add_child(canvas)
	
	var vbox = VBoxContainer.new()
	vbox.position = Vector2(24, 20)
	canvas.add_child(vbox)
	
	ui_label = Label.new()
	ui_label.text = "STAGE BACKGROUND VISUAL LAB"
	ui_label.add_theme_font_size_override("font_size", 20)
	ui_label.add_theme_color_override("font_color", Color(0.2, 1.8, 2.5, 1.0))
	vbox.add_child(ui_label)
	
	ui_sublabel = Label.new()
	ui_sublabel.add_theme_font_size_override("font_size", 14)
	ui_sublabel.add_theme_color_override("font_color", Color(0.85, 0.9, 1.0, 0.9))
	vbox.add_child(ui_sublabel)
	
	_update_ui_text()

func _switch_stage(stage: StageSelection) -> void:
	current_stage = stage
	
	if bg_stage1:
		bg_stage1.visible = (current_stage == StageSelection.STAGE_1_DEEP_SPACE)
		bg_stage1.is_paused = is_paused
	if bg_stage2:
		bg_stage2.visible = (current_stage == StageSelection.STAGE_2_DISTORTED_APPROACH)
		bg_stage2.is_paused = is_paused
	if bg_stage3:
		bg_stage3.visible = (current_stage == StageSelection.STAGE_3_HYPERSPACE)
		bg_stage3.is_paused = is_paused
	
	_apply_master_intensity()
	_update_ui_text()

func _apply_master_intensity() -> void:
	if bg_stage1:
		bg_stage1.master_intensity = master_intensity
	if bg_stage2:
		bg_stage2.master_intensity = master_intensity
	if bg_stage3:
		bg_stage3.master_intensity = master_intensity
	_update_ui_text()

func _update_ui_text() -> void:
	if not ui_label or not ui_sublabel:
		return
	
	var stage_name = ""
	var desc = ""
	match current_stage:
		StageSelection.STAGE_1_DEEP_SPACE:
			stage_name = "[1] STAGE 1: SPACE (FORWARD DEPTH)"
			desc = "Three-Layer Forward Starfield (Near/Mid/Far) + 3 Volumetric Dust Slices + Volcanic Destination Planet"
		StageSelection.STAGE_2_DISTORTED_APPROACH:
			stage_name = "[2] STAGE 2: STRETCHED / DISTORTED SPACE"
			desc = "Space Physically Deforming: Non-Euclidean Star Vortices + Shear Filaments + Looming Volcanic Destination"
		StageSelection.STAGE_3_HYPERSPACE:
			stage_name = "[3] STAGE 3: RAYMARCHED CURVED WARP (RETINA MELT)"
			desc = "Raymarched Volumetric 3D Corridor: Continuous Evolving Curves & Torsion + Segmented Rings + Calm Combat Core"
	
	ui_label.text = stage_name
	
	var controls_text = "%s\n" % desc
	controls_text += "Master Intensity: %.2f  [Up / Down or + / -]\n" % master_intensity
	controls_text += "Animation: %s  [SPACE to toggle]\n" % ("PAUSED" if is_paused else "RUNNING")
	controls_text += "Readability Reference Layer: %s  [TAB to toggle]\n" % ("VISIBLE" if show_readability_ref else "HIDDEN")
	controls_text += "HDR Glow: %s  [G to toggle] | Reset Stage: [R] | Exit: [ESC]\n" % ("ON" if glow_enabled else "OFF")
	var rm_steps = bg_stage3.raymarch_steps if bg_stage3 else 36
	controls_text += "Raymarch Quality: %d Steps (%s)  [V to toggle 24 / 48 steps]" % [
		rm_steps,
		"Performance Mode" if rm_steps <= 24 else "High-Fidelity Mode"
	]
	
	ui_sublabel.text = controls_text

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1:
				_switch_stage(StageSelection.STAGE_1_DEEP_SPACE)
			KEY_2:
				_switch_stage(StageSelection.STAGE_2_DISTORTED_APPROACH)
			KEY_3:
				_switch_stage(StageSelection.STAGE_3_HYPERSPACE)
			KEY_SPACE:
				is_paused = not is_paused
				if bg_stage1: bg_stage1.is_paused = is_paused
				if bg_stage2: bg_stage2.is_paused = is_paused
				if bg_stage3: bg_stage3.is_paused = is_paused
				_update_ui_text()
			KEY_R:
				if bg_stage1 and bg_stage1.visible: bg_stage1.reset_state()
				if bg_stage2 and bg_stage2.visible: bg_stage2.reset_state()
				if bg_stage3 and bg_stage3.visible: bg_stage3.reset_state()
				_update_ui_text()
			KEY_TAB:
				show_readability_ref = not show_readability_ref
				if readability_ref:
					readability_ref.visible = show_readability_ref
				_update_ui_text()
			KEY_G:
				glow_enabled = not glow_enabled
				if world_env and world_env.environment:
					world_env.environment.glow_enabled = glow_enabled
				_update_ui_text()
			KEY_V:
				if bg_stage3:
					var new_steps = 48 if bg_stage3.raymarch_steps <= 24 else 24
					bg_stage3.set_raymarch_steps(new_steps)
				_update_ui_text()
			KEY_UP, KEY_EQUAL, KEY_KP_ADD:
				master_intensity = clampf(master_intensity + 0.1, 0.0, 1.0)
				_apply_master_intensity()
			KEY_DOWN, KEY_MINUS, KEY_KP_SUBTRACT:
				master_intensity = clampf(master_intensity - 0.1, 0.0, 1.0)
				_apply_master_intensity()
			KEY_ESCAPE:
				get_tree().quit()
