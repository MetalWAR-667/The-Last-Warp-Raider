extends Node3D

enum StageID {
	STAGE_1_DEEP_SPACE,
	HERO_MOMENT_1_DESTINATION_REVEAL,
	STAGE_2_PLANETARY_APPROACH,
	HERO_MOMENT_2_WARP_ENTRY,
	STAGE_3_HYPERSPACE,
	STAGE_3_ARRIVAL_REVEAL
}

@export var aim_depth: float = 40.0

# ==============================================================================
# STARTUP, STORY & RUN INTRO PRESENTATION
# ==============================================================================
@export_group("Startup & Main Menu Options")
@export var photosensitivity_warning_enabled: bool = true
@export var main_menu_enabled: bool = true
@export var godot_splash_enabled: bool = true

@export_group("Story Intro Options")
@export var story_intro_enabled: bool = true

@export_group("Run Intro Timing")
@export var intro_enabled: bool = true
@export var intro_duration: float = 13.0
@export var ship_entry_time: float = 3.0
@export var hero_motion_time: float = 7.0
@export var settle_start_time: float = 10.0
@export var control_release_time: float = 13.0

@export_group("Playable Tutorial Options")
@export var tutorial_enabled: bool = true

@export_group("Run Intro Choreography")
@export var intro_ship_start_pos: Vector3 = Vector3(0.0, -14.0, 16.0)
@export var intro_ship_entry_pos: Vector3 = Vector3(0.0, -5.5, 6.0)
@export var intro_hero_bank_deg: float = 18.0
@export var intro_hero_sway_x: float = 3.2
@export var intro_hero_sway_y: float = 0.8
@export var intro_cam_start_pos: Vector3 = Vector3(0.0, 1.2, 13.0)
@export var intro_cam_start_rot_x: float = -2.5
@export var intro_cam_start_fov: float = 68.0

@export_group("Hero Moment 1 Timing")
@export var hero_moment_1_duration: float = 3.5
@export var hm1_surge_time: float = 1.2
@export var hm1_streak_time: float = 2.4
@export var hm1_settle_time: float = 3.5

@export_group("Hero Moment 2 Timing")
@export var hero_moment_2_duration: float = 8.0
const HERO_MOMENT_2_MUSIC_HIT_TIME: float = 8.0

var is_hero_moment_1_active: bool = false
var hero_moment_1_elapsed: float = 0.0

# HERO MOMENT 1 MICRO-CUT: RAY-FAN tutorial beat, appended after the existing
# surge/streak/settle presentation (t >= hero_moment_1_duration). Local to
# this one Hero Moment -- not a generalized tutorial system.
enum HM1RayFanPhase { NONE, LIGHTS_LINE, VISOR_ENTRANCE, WAITING_FOR_V, ACTIVATED_HOLD }
var hm1_rayfan_phase: HM1RayFanPhase = HM1RayFanPhase.NONE
var hm1_rayfan_phase_elapsed: float = 0.0
var hm1_rayfan_lights_line_duration: float = 1.0
var hm1_rayfan_activated_hold_total: float = 0.0
const HM1_RAYFAN_VISOR_ENTRANCE_DURATION: float = 0.5
const HM1_RAYFAN_ACTIVATED_HOLD_DURATION: float = 0.8

# RAY-FAN DROP REUSE CUT: tracks the single in-flight visor drop-in tween
# (shared by Hero Moment 1's one-shot entrance and every normal V-driven
# activation) so a rapid repeated V press cleanly interrupts/replaces it
# instead of stacking a second tween on the same properties.
var rayfan_visor_drop_tween: Tween = null

# CUT 3: HERO MOMENT 3 -- FORTRESS INTRO. Short (~6-8s) presentation bridging
# Stage 3's hyperspace collapse and Fortress gameplay: a brief vortex-collapse
# flash/blackout (reusing Stage3Visuals' existing exposed shader parameters
# and the same fullscreen-ColorRect-flash idiom already used elsewhere in
# this file -- no shader rewrite), then 3 authored comic panels, each timed to
# its own SAM line where one exists, ending in the EXISTING
# _transition_to_fortress() (CUT 1) unchanged. Local to this one Hero Moment
# -- not a generalized slideshow/cinematic system.
# CORRECTIVE MICRO-CUT (HM3 VISUAL COMPOSITION): the comic panels now
# ACCUMULATE over the still-visible, still-animating Stage 3 vortex (no
# opaque black backdrop) instead of replacing each other on a black
# slideshow. HM3Overlay is repurposed as a WHITEOUT-only device (the
# bridge into Fortress), never an opaque black one. WHITEOUT is a new
# phase; HANDOFF is now just a brief hold at full white before the
# existing _on_run_complete() fires.
enum HM3Phase { NONE, COLLAPSE, PANEL_1, PANEL_2, PANEL_3, WHITEOUT, HANDOFF }
var hm3_phase: HM3Phase = HM3Phase.NONE
var hm3_phase_elapsed: float = 0.0
var hm3_panel_1_hold: float = 0.0
var hm3_panel_3_hold: float = 0.0
var hm3_collapse_start_scale: float = 3.2
var hm3_collapse_start_swirl: float = 5.4
var hm3_collapse_start_ring_r: float = 0.45
var hm3_collapse_start_distortion: float = 0.12
var hm3_collapse_start_speed: float = 1.75

const HM3_COLLAPSE_RAMP_DURATION: float = 0.45
const HM3_PANEL_ENTRANCE_DURATION: float = 0.35
const HM3_PANEL_SLIDE_DISTANCE: float = 140.0
const HM3_PANEL_2_HOLD_DURATION: float = 0.8
const HM3_WHITEOUT_DURATION: float = 0.5
const HM3_HANDOFF_DURATION: float = 0.2
const HM3_AUDIO_HOLD_PAD: float = 0.2
const HM3_COLLAPSE_SWIRL_MULT: float = 3.0
const HM3_COLLAPSE_DISTORTION_MULT: float = 4.0
const HM3_COLLAPSE_SPEED_MULT: float = 2.5
const HM3_COLLAPSE_TARGET_SCALE: float = 0.4
const HM3_COLLAPSE_TARGET_RING_R: float = 0.05

# HERO MOMENT 2 CUT: warp formation choreography inside the existing 8s
# Hero Moment 2 window. Timings are elapsed-time targets (t = hero_moment_2_duration
# - hero_moment_timer), not a rewrite of the existing countdown/trigger.
var is_rayfan_locked_for_hero_moment_2: bool = false
var hm2_stage3_preview_started: bool = false
const HM2_VISOR_EXIT_DURATION: float = 0.5
const HM2_ANOMALY_START_TIME: float = 2.0
const HM2_FORMATION_END_TIME: float = 6.5
const HM2_ENGULF_END_TIME: float = 7.7
const HM2_APERTURE_MAX_RADIUS: float = 1.7
const HM2_APERTURE_FEATHER: float = 0.35

# HERO MOMENT 2 POLISH CUT: SAM visual continuity. The growing warp aperture
# overlay is opaque and centered on screen; SAM's canonical position sits
# close enough to screen-center that it gets painted over early, reading as
# an abrupt disappearance. Fix: a temporary PRESENTATION-ONLY offset applied
# to PlayerShip.visual_root (a purely cosmetic child transform -- it does not
# move the ship root used by movement/firing/hitbox/camera-relative aim), so
# SAM is pulled toward the lower-right, staying visible far longer, and
# recovers smoothly before the Stage 3 handoff. Never touches canonical_position.
const HM2_SAM_PULL_END_TIME: float = 0.8
const HM2_SAM_RECOVER_START_TIME: float = 7.0
const HM2_SAM_OFFSET: Vector3 = Vector3(3.4, -2.4, 0.0)
const HM2_SAM_ROLL_DEG: float = 14.0
const HM2_SAM_SCALE: float = 0.95
const HM2_SAM_DRIFT_AMOUNT: float = 0.06
const HM2_SAM_DRIFT_SPEED: float = 1.3

var is_intro_active: bool = false
var intro_elapsed_time: float = 0.0

@onready var camera: Camera3D = $Camera3D
@onready var player: PlayerShip = $PlayerShip
@onready var reticle_ui: AimReticle = $CanvasLayer/AimReticle
@onready var debug_label: Label = $CanvasLayer/DebugLabel
@onready var stage_label: Label = $CanvasLayer/StageLabel
@onready var wave_label: Label = $CanvasLayer/WaveLabel
@onready var score_label: Label = $CanvasLayer/ScoreLabel if has_node("CanvasLayer/ScoreLabel") else null
@onready var wave_progress_bar: ProgressBar = $CanvasLayer/WaveProgressBar
@onready var power_label: Label = $CanvasLayer/PowerLabel
@onready var power_bar: ProgressBar = $CanvasLayer/PowerBar
@onready var roll_label: Label = $CanvasLayer/RollLabel
@onready var sam_lives_display: SamLivesDisplay = $CanvasLayer/SamLivesDisplay if has_node("CanvasLayer/SamLivesDisplay") else null
@onready var banner_label: Label = $CanvasLayer/BannerLabel
@onready var reticle_3d_marker: MeshInstance3D = $Reticle3DMarker
@onready var screen_hit_flash: ColorRect = $CanvasLayer/ScreenHitFlash
@onready var starfield: Starfield = $Starfield
@onready var celestial_body: CelestialBody = $CelestialBody
@onready var stage2_visuals: Stage2Visuals = $Stage2Visuals if has_node("Stage2Visuals") else null
@onready var stage3_visuals: Stage3Visuals = $Stage3Visuals if has_node("Stage3Visuals") else null
@onready var world_environment: WorldEnvironment = $WorldEnvironment if has_node("WorldEnvironment") else null
@onready var audio_player: AudioStreamPlayer = $HeroAudioPlayer
@onready var targets_root: Node3D = $Targets
@onready var flight_paths_root: Node3D = $FlightPaths
@onready var raider_path_node: Path3D = $FlightPaths/RaiderPath_Arc
@onready var raider_path_mirror_node: Path3D = $FlightPaths/RaiderPath_Arc_Mirror
@onready var rammer_path_node: Path3D = $FlightPaths/RammerPath_Dive
@onready var interceptor_path_node: Path3D = $FlightPaths/InterceptorPath_Cross
@onready var interceptor_path_mirror_node: Path3D = $FlightPaths/InterceptorPath_Cross_Mirror
@onready var music_player: AudioStreamPlayer = $MusicPlayer if has_node("MusicPlayer") else null
@onready var story_intro: StoryIntro = $StoryIntro if has_node("StoryIntro") else null
@onready var main_menu: MainMenu = $MainMenu if has_node("MainMenu") else null
@onready var godot_splash: GodotSplash = $GodotSplash if has_node("GodotSplash") else null
@onready var photosensitivity_warning: PhotosensitivityWarning = $PhotosensitivityWarning if has_node("PhotosensitivityWarning") else null
@onready var metal_tutorial: MetalTutorial = $MetalTutorial if has_node("MetalTutorial") else null
@onready var pause_menu: PauseMenu = $PauseMenu if has_node("PauseMenu") else null
@onready var high_score_credits: HighScoreCredits = $HighScoreCredits if has_node("HighScoreCredits") else null

# PAUSE MENU CUT: mouse mode is restored exactly as it was before pausing
# (Stage 1/2/3 gameplay already runs with MOUSE_MODE_VISIBLE, but this stays
# correct even if that ever changes).
var mouse_mode_before_pause: int = Input.MOUSE_MODE_VISIBLE

# RAY-FAN PRODUCTION: Frozen Winning Profile (HORROSTYLE Split: Lens + Frame)
@onready var rayfan_filter_rect: ColorRect = $CanvasLayer/RayFanRetinaFilter if has_node("CanvasLayer/RayFanRetinaFilter") else null
@onready var rayfan_lens_rect: TextureRect = $CanvasLayer/RayFanLens if has_node("CanvasLayer/RayFanLens") else null
@onready var rayfan_frame_rect: TextureRect = $CanvasLayer/RayFanFrame if has_node("CanvasLayer/RayFanFrame") else null
@onready var rayfan_hud_label: Label = $CanvasLayer/RayFanHUDLabel if has_node("CanvasLayer/RayFanHUDLabel") else null
# RELEASE POLISH CUT 2: shared marker overlay (see rayfan_target_markers.gd) --
# told which enemies root/camera to read once here, toggled on/off exactly
# when RAY-FAN itself is (see _set_rayfan_mode).
@onready var rayfan_target_markers: RayFanTargetMarkers = $CanvasLayer/RayFanTargetMarkers if has_node("CanvasLayer/RayFanTargetMarkers") else null

# RELEASE POLISH CUT 2: DEBUG HYGIENE. One explicit authority gating every
# retained developer-only shortcut (see _handle_debug_input below) -- default
# OFF on launch, toggled by F11, never persisted between runs.
var debug_mode_enabled: bool = false
# CUT 3: HERO MOMENT 3 -- FORTRESS INTRO overlay/panel nodes.
@onready var hm3_overlay: ColorRect = $CanvasLayer/HM3Overlay if has_node("CanvasLayer/HM3Overlay") else null
@onready var hm3_panel_1: TextureRect = $CanvasLayer/HM3Panel1 if has_node("CanvasLayer/HM3Panel1") else null
@onready var hm3_panel_2: TextureRect = $CanvasLayer/HM3Panel2 if has_node("CanvasLayer/HM3Panel2") else null
@onready var hm3_panel_3: TextureRect = $CanvasLayer/HM3Panel3 if has_node("CanvasLayer/HM3Panel3") else null

# RELEASE POLISH CUT 2: RAY-FAN is now a single OFF<->RETINA_PROTECTION
# toggle (the old 3-state OFF/RETINA_PROTECTION/TARGET_VISION cycle is gone --
# TARGET_VISION as a player-selectable second mode has been removed; its
# enemy-identification idea survives as the always-on-while-active blinking
# target-marker overlay, see rayfan_target_markers.gd). The enum/profile/
# tuning-constant definitions themselves still live in
# res://src/rayfan_visual.gd (RayFanVisual), the single shared implementation
# also used by FortressStage, so there is exactly one canonical definition --
# these are aliases, not a second copy, preserving every existing external
# reference (arena.RayFanMode, arena.RAYFAN_PROFILE, etc.) unchanged.
const RayFanMode = RayFanVisual.Mode
const RAYFAN_LENS_PATH: String = RayFanVisual.LENS_PATH
const RAYFAN_FRAME_PATH: String = RayFanVisual.FRAME_PATH
const RAYFAN_PROFILE = RayFanVisual.RETINA_PROFILE

var current_rayfan_mode: RayFanMode = RayFanMode.OFF
var rayfan_enemy_energy_attenuation: float = 1.0
var rayfan_enemy_wire_energy: float = 4.5
# null = normal archetype colors (both OFF and RETINA_PROTECTION leave enemy
# colors untouched -- never mutates archetype base colors).
var rayfan_enemy_wire_color_override = null

# RELEASE POLISH CUT 2: RAY-FAN LIMITED USE + COOLDOWN. Simple per-frame
# float countdowns (no Timer-node architecture) -- exactly the same idiom
# already used throughout this file (banner_timer, hero_moment_timer, etc.).
# Exported so Metal can playtest/tune these in the Inspector; not frozen
# design values.
@export_group("RAY-FAN")
@export var rayfan_active_duration: float = 10.0
@export var rayfan_cooldown_duration: float = 7.0
var rayfan_active_timer: float = 0.0
var rayfan_on_cooldown: bool = false
var rayfan_cooldown_timer: float = 0.0
# RAY-FAN must still not appear in the Tutorial or Stage 1: true only once
# Hero Moment 1's own narrative reveal has shown "PRESS [V] TO ENGAGE" (see
# _start_hm1_rayfan_wait_for_v below) -- V is a no-op before that, same as
# it already is during Hero Moment 2.
var rayfan_unlocked: bool = false

# A. ENEMY WIRE ENERGY (1.0 -> 4.5, step 0.25, initial 1.00)
const RAYFAN_INITIAL_WIRE_ENERGY: float = RayFanVisual.INITIAL_WIRE_ENERGY
const RAYFAN_MIN_WIRE_ENERGY: float = RayFanVisual.MIN_WIRE_ENERGY
const RAYFAN_MAX_WIRE_ENERGY: float = RayFanVisual.MAX_WIRE_ENERGY
const RAYFAN_STEP_WIRE_ENERGY: float = RayFanVisual.STEP_WIRE_ENERGY
var rayfan_tuned_wire_energy: float = RAYFAN_INITIAL_WIRE_ENERGY

# B. RAY-FAN LENS OPACITY (0.40 -> 1.00, step 0.05, initial 0.40)
const RAYFAN_INITIAL_LENS_OPACITY: float = RayFanVisual.INITIAL_LENS_OPACITY
const RAYFAN_MIN_LENS_OPACITY: float = RayFanVisual.MIN_LENS_OPACITY
const RAYFAN_MAX_LENS_OPACITY: float = RayFanVisual.MAX_LENS_OPACITY
const RAYFAN_STEP_LENS_OPACITY: float = RayFanVisual.STEP_LENS_OPACITY
var rayfan_tuned_lens_opacity: float = RAYFAN_INITIAL_LENS_OPACITY

# C. STAGE 3 PLANET LAVA EMISSIVE CONTRIBUTION (0.00 -> 1.00, step 0.10, initial 0.00)
const RAYFAN_INITIAL_LAVA_EMISSIVE: float = 0.00
const RAYFAN_MIN_LAVA_EMISSIVE: float = 0.00
const RAYFAN_MAX_LAVA_EMISSIVE: float = 1.00
const RAYFAN_STEP_LAVA_EMISSIVE: float = 0.10
var rayfan_tuned_lava_emissive: float = RAYFAN_INITIAL_LAVA_EMISSIVE
var current_lava_emissive: float = 1.00

# D. STAGE 3 PLANET LAVA ALBEDO HEAT (0.00 -> 1.00, step 0.10, initial 0.00)
const RAYFAN_INITIAL_LAVA_ALBEDO_HEAT: float = 0.00
const RAYFAN_MIN_LAVA_ALBEDO_HEAT: float = 0.00
const RAYFAN_MAX_LAVA_ALBEDO_HEAT: float = 1.00
const RAYFAN_STEP_LAVA_ALBEDO_HEAT: float = 0.10
var rayfan_tuned_lava_albedo_heat: float = RAYFAN_INITIAL_LAVA_ALBEDO_HEAT
var current_lava_albedo_heat: float = 1.00

# E. STAGE 3 PLANET ATMOSPHERE / HALO (Fixed at 1.00)
const RAYFAN_FIXED_ATMO_EMISSIVE: float = 1.00
var current_atmo_emissive: float = RAYFAN_FIXED_ATMO_EMISSIVE

var tex_rayfan_lens: Texture2D = null
var tex_rayfan_frame: Texture2D = null

# RAY-FAN MICRO-CUT: vision-cycle audio (these_lights_are_killing_me.wav is
# reserved for the upcoming Hero Moment cut -- not wired here).
var sound_rayfan_visor_on = preload("res://assets/sound/fx/Rayfan_visor_on.wav")
var sound_rayfan_view_change = preload("res://assets/sound/fx/change_rayfan_view.wav")

var music_stage_1 = preload("res://assets/sound/music/Wireframe Overdrive.ogg")
var music_stage_3 = preload("res://assets/sound/music/Wireframe Ascension.ogg")

var target_scene = preload("res://src/greybox_target.tscn")
var sound_approaching = preload("res://assets/sound/voice/enemy_forces_approaching.wav")
var sound_sector_clear = preload("res://assets/sound/voice/sector_clear.wav")
var sound_warning = preload("res://assets/sound/voice/warning3x.wav")

# STAGE ANNOUNCEMENTS POLISH I: Stage-entry SAM mission lines.
var sound_give_back_my_beer = preload("res://assets/sound/voice/give_back_my_beer.wav")
var sound_where_is_my_beer = preload("res://assets/sound/voice/where_is_my_beer.wav")
var sound_heres_sam = preload("res://assets/sound/voice/heres_sam.wav")

# HERO MOMENT 1 MICRO-CUT: RAY-FAN tutorial beat SAM lines.
var sound_these_lights_are_killing_me = preload("res://assets/sound/voice/these_lights_are_killing_me.wav")
var sound_oh_yeah = preload("res://assets/sound/voice/oh_yeah.wav")

# CUT 3: HERO MOMENT 3 -- FORTRESS INTRO. Authored comic panels + SAM lines
# for the short Stage 3 -> Fortress presentation.
var tex_hm3_panel_1 = preload("res://assets/Textures/fortress/fortress_intro_1.png")
var tex_hm3_panel_2 = preload("res://assets/Textures/fortress/fortress_intro_2.png")
var tex_hm3_panel_3 = preload("res://assets/Textures/fortress/fortress_intro_3.png")
var sound_tracking_device_activated = preload("res://assets/sound/voice/tracking_device_activated.wav")
var sound_music_in = preload("res://assets/sound/voice/music_in.wav")

# STAGE ANNOUNCEMENTS POLISH I: Structural announcement purple-neon language
# (STAGE N / WAVE N / COMPLETE). Not frozen -- Metal tunes exact value later.
const STRUCTURAL_PURPLE: Color = Color(1.85, 0.45, 3.4)

# Breathing neon glow for the persistent Stage/Wave HUD text -- keeps the
# gameplay HUD's fluorescent language alive/consistent with the Main Menu's
# breathing option text instead of sitting static next to it.
const HUD_GLOW_TINT: Color = Color(0.95, 0.35, 1.9)
const HUD_GLOW_BASE_ALPHA: float = 0.4
const HUD_GLOW_AMPLITUDE: float = 0.55
const HUD_GLOW_SPEED: float = 3.0

# WEAVE HUD POLISH I: brief bright punch when the WAVE progress bar value
# changes (a kill registers). -1.0 sentinel skips the punch on the very
# first HUD update of a run/wave.
var last_wave_bar_value: float = -1.0

var current_stage: StageID = StageID.STAGE_1_DEEP_SPACE
var current_wave_idx: int = 0
var max_waves_in_stage: int = 4

# Wave pacing timers
var wave_timer: float = 0.0
var wave_duration: float = 24.0
var wave_intermission_timer: float = 0.0
var is_wave_intermission: bool = false
var hero_moment_timer: float = 0.0

var reticle_3d_mat: StandardMaterial3D
var hit_flash_alpha: float = 0.0
var banner_timer: float = 0.0

var original_fov: float = 65.0
var target_fov: float = 65.0

func _ready() -> void:
	# FORWARD+ REQUIRED -- no degraded fallback. If Godot did not actually select
	# Forward+ at runtime, abort boot immediately to the dedicated unsupported-
	# graphics screen, which replaces this scene entirely (no gameplay runs on).
	if not RendererGate.is_supported(RendererGate.current_method()):
		_abort_to_unsupported_graphics()
		return

	add_to_group("arena")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	
	if music_stage_1 is AudioStreamOggVorbis:
		music_stage_1.loop = true
	if music_stage_3 is AudioStreamOggVorbis:
		music_stage_3.loop = true

	if not music_player:
		music_player = AudioStreamPlayer.new()
		music_player.name = "MusicPlayer"
		music_player.volume_db = -4.0
		add_child(music_player)
	
	if starfield:
		starfield.set_music_player(music_player)
	
	reticle_3d_mat = StandardMaterial3D.new()
	reticle_3d_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	reticle_3d_mat.albedo_color = Color(0.4, 2.5, 1.0, 0.9)
	if reticle_3d_marker:
		reticle_3d_marker.material_override = reticle_3d_mat

	_apply_structural_glow(stage_label)
	_apply_structural_glow(wave_label)
	_apply_structural_glow(banner_label)
	
	_init_rayfan_playtest()
	
	if player:
		if not player.player_damaged.is_connected(_on_player_damaged):
			player.player_damaged.connect(_on_player_damaged)
		if not player.power_changed.is_connected(_on_power_changed):
			player.power_changed.connect(_on_power_changed)
		if not player.power_upgraded.is_connected(_on_power_upgraded):
			player.power_upgraded.connect(_on_power_upgraded)
		if not player.barrel_roll_state_changed.is_connected(_on_barrel_roll_state_changed):
			player.barrel_roll_state_changed.connect(_on_barrel_roll_state_changed)
		if not player.player_lethal_condition.is_connected(_on_player_lethal_condition):
			player.player_lethal_condition.connect(_on_player_lethal_condition)
		if not player.shield_changed.is_connected(_on_tutorial_shield_changed):
			player.shield_changed.connect(_on_tutorial_shield_changed)
		if not player.hull_changed.is_connected(_on_hull_changed):
			player.hull_changed.connect(_on_hull_changed)
		_on_power_changed(player.power_level, player.power_charge, player.charge_to_tier_2)
		_on_hull_changed(player.current_hull, player.max_hull)
	
	if main_menu:
		if not main_menu.start_game_requested.is_connected(_on_main_menu_start_game):
			main_menu.start_game_requested.connect(_on_main_menu_start_game)
			
	if story_intro:
		if not story_intro.intro_completed.is_connected(_on_story_intro_completed):
			story_intro.intro_completed.connect(_on_story_intro_completed)

	if pause_menu:
		if not pause_menu.resume_requested.is_connected(_on_pause_resume_requested):
			pause_menu.resume_requested.connect(_on_pause_resume_requested)
		if not pause_menu.main_menu_requested.is_connected(_on_pause_main_menu_requested):
			pause_menu.main_menu_requested.connect(_on_pause_main_menu_requested)

	if high_score_credits:
		if not high_score_credits.back_to_main_menu_requested.is_connected(_on_high_score_back_to_main_menu):
			high_score_credits.back_to_main_menu_requested.connect(_on_high_score_back_to_main_menu)
	if main_menu:
		if not main_menu.high_score_requested.is_connected(_on_main_menu_high_score_requested):
			main_menu.high_score_requested.connect(_on_main_menu_high_score_requested)
	
	# STARTUP -- PHOTOSENSITIVITY WARNING: the very first thing shown on a
	# normal launch, before everything else (including the MetalLabs splash
	# inside Main Menu's own MenuState.SPLASH). Gated on main_menu_enabled
	# too -- it's conceptually a prefix to that splash, not an independent
	# feature, so any existing test that already disables main_menu_enabled
	# to jump straight past the whole menu/logo experience needs no changes
	# here. Mirrors the exact existing godot_splash "is_connected guard +
	# CONNECT_ONE_SHOT" idiom used one layer further in (_on_main_menu_start_game).
	# RELEASE POLISH CUT 1: the Warning screen is boot-only -- a scene reload
	# that returns from a completed run (Fortress's own "back to Main Menu"
	# paths) sets this one-shot static flag first so it re-runs this exact
	# same _ready() without replaying the Warning screen. Consumed (and reset)
	# exactly once, regardless of which branch below is taken, so a later
	# genuine cold boot is never affected.
	var skip_warning_this_load = PhotosensitivityWarning.skip_on_next_load
	PhotosensitivityWarning.skip_on_next_load = false
	if photosensitivity_warning_enabled and main_menu_enabled and photosensitivity_warning and not skip_warning_this_load:
		if not photosensitivity_warning.warning_dismissed.is_connected(_proceed_past_warning_screen):
			photosensitivity_warning.warning_dismissed.connect(_proceed_past_warning_screen, CONNECT_ONE_SHOT)
		photosensitivity_warning.start_warning()
	else:
		_proceed_past_warning_screen()

# Initial Startup Flow: Main Menu (Splash + Title) -> Story Intro -> Stage 1
func _proceed_past_warning_screen() -> void:
	if main_menu_enabled and main_menu:
		_start_main_menu()
	elif story_intro_enabled and story_intro:
		_start_story_intro()
	else:
		_start_stage(StageID.STAGE_1_DEEP_SPACE)

func _start_main_menu() -> void:
	if player:
		player.set_intro_locked(true)
	if music_player:
		music_player.stop()
	if main_menu:
		main_menu.start_menu_sequence()

# GODOT WINNERS SPLASH CUT (corrected placement): shown once, right after
# Main Menu's START GAME is chosen and before the existing Story Intro
# sequence -- not at application boot. `godot_splash_enabled` mirrors the
# existing `main_menu_enabled`/`story_intro_enabled` test-isolation
# convention so tests that need Story Intro to start immediately can skip it.
func _on_main_menu_start_game() -> void:
	if godot_splash_enabled and godot_splash:
		if not godot_splash.splash_completed.is_connected(_proceed_past_godot_splash):
			godot_splash.splash_completed.connect(_proceed_past_godot_splash, CONNECT_ONE_SHOT)
		godot_splash.start_splash()
	else:
		_proceed_past_godot_splash()

func _proceed_past_godot_splash() -> void:
	if story_intro_enabled and story_intro:
		_start_story_intro()
	else:
		_start_stage(StageID.STAGE_1_DEEP_SPACE)

# =========================================================================
# PAUSE MENU CUT: minimal ESC pause (RESUME / MAIN MENU). Uses real
# get_tree().paused semantics -- no per-subsystem freezing -- so RAY-FAN
# mode, Hero Moment phase/timers, wave timers, POWER, Shield/Hull, and
# enemy state are all preserved automatically simply by being frozen in
# place, with zero extra bookkeeping.
# RELEASE POLISH CUT 1: this arena node (and therefore _process_tutorial())
# uses the same default pausable process mode during the Tutorial as it does
# during real Stage 1/2/3 gameplay, so get_tree().paused already freezes
# tutorial_step progression for free -- the ONLY reason Pause previously
# refused to open during the Tutorial was this function's own explicit
# `if tutorial_active: return false` guard, now removed.
# =========================================================================

func _can_open_pause_menu() -> bool:
	if not pause_menu or pause_menu.visible:
		return false
	if main_menu and main_menu.visible:
		return false
	if story_intro and story_intro.visible:
		return false
	if is_intro_active: # Run Intro
		return false
	if player and player.is_lethal_disabled: # avoid conflicting with a future Game Over state
		return false
	if high_score_credits and high_score_credits.is_open:
		return false
	return true

func _open_pause_menu() -> void:
	mouse_mode_before_pause = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	pause_menu.open()

func _on_pause_resume_requested() -> void:
	pause_menu.close()
	get_tree().paused = false
	Input.mouse_mode = mouse_mode_before_pause

func _on_pause_main_menu_requested() -> void:
	pause_menu.close()
	get_tree().paused = false
	# Reuses the exact existing boot-flow authority (same function called at
	# _ready()) -- no scene-transition rewrite, no manual boot reconstruction.
	_start_main_menu()

# =========================================================================
# HIGH SCORE + CREDITS CUT
# =========================================================================

# Called once the existing 5.0s "WARP COLLAPSE >>> FORTRESS ARRIVAL" arrival
# banner (Stage 3 W4 completion) has played out. Fortress is bonus scope and
# does not exist yet, so this IS the current run's real completion point.
# Main Menu's opaque artwork and the live gameplay HUD/starfield would
# otherwise sit between the 3D world and the High Score screen's own UI
# layer, hiding its decorative showcase models -- hide them for the
# duration of the screen; _show_arena_ambient_layer() restores them.
var _ambient_env_saved_mode: int = -1
var _ambient_env_saved_color: Color = Color.BLACK

func _hide_arena_ambient_layer() -> void:
	if main_menu:
		main_menu.visible = false
	var hud = get_node_or_null("CanvasLayer")
	if hud:
		hud.visible = false
	if starfield:
		starfield.visible = false
	if celestial_body:
		celestial_body.visible = false
	# The Stage 1 sky (WorldEnvironment.environment.background_mode = BG_SKY)
	# renders behind everything regardless of the Starfield node's own
	# visibility -- swap it to a plain dark backdrop so it doesn't compete
	# with the showcase models; restored exactly in _show_arena_ambient_layer().
	if world_environment and world_environment.environment and _ambient_env_saved_mode == -1:
		var env = world_environment.environment
		_ambient_env_saved_mode = env.background_mode
		_ambient_env_saved_color = env.background_color
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0.01, 0.01, 0.03)

func _show_arena_ambient_layer() -> void:
	if world_environment and world_environment.environment and _ambient_env_saved_mode != -1:
		world_environment.environment.background_mode = _ambient_env_saved_mode
		world_environment.environment.background_color = _ambient_env_saved_color
		_ambient_env_saved_mode = -1
	var hud = get_node_or_null("CanvasLayer")
	if hud:
		hud.visible = true
	if starfield:
		starfield.visible = true
	if celestial_body:
		celestial_body.visible = true

func _on_run_complete() -> void:
	_rc1_trace("_on_run_complete ENTER stage=%s" % current_stage)
	if current_stage != StageID.STAGE_3_ARRIVAL_REVEAL:
		_rc1_trace("_on_run_complete EARLY RETURN (stage guard)")
		return # defensive guard in case a restart happened before this fired
	_transition_to_fortress()

# CUT 1 (RUNTIME INTEGRATION): Stage 3's completion no longer finalizes the
# run into Credits -- Fortress is now the next real stage of the run. This
# reuses the EXACT same get_tree().change_scene_to_file(...) call already
# used by the F1 debug shortcut (see _unhandled_input) rather than inventing
# a new transfer path; per that debug entry's own long-standing behavior,
# Fortress starts with its own fresh scene defaults (its own PlayerShip with
# full Shield/Hull/POWER I, its own music timeline reset to Point 01) --
# there is no existing mechanism in this codebase for carrying transient
# run state (current_score, POWER tier, Shield/Hull) across an actual scene
# switch (Stage 1/2/3 only ever transition internally within this same node,
# never via change_scene_to_file), so none is invented here.
# Stops this scene's own music explicitly first: change_scene_to_file is
# DEFERRED (processed at end of frame), so without this the old
# AudioStreamPlayer could still be audible for a frame or two after the
# switch is requested, overlapping with Fortress's own music start. The
# entire Stage 3 node tree (player, music, HUD, targets) is freed by the
# scene switch itself, so no separate cleanup is needed to guarantee no
# previous Stage 3 entities remain alive.
func _transition_to_fortress() -> void:
	# RC1 BUG #002C (EXPERIMENTAL TIMING EXPERIMENT): the scene replacement is
	# deliberately moved OUT of the current HM3 _process() call stack -- arm a
	# one-shot guard, do the existing stop/cleanup, then wait exactly one
	# SceneTree process frame before requesting the scene change. Behaviour
	# (music stop, target cleanup, run-finalization semantics, whiteout) is
	# otherwise unchanged.
	if _fortress_transition_pending:
		_rc1_trace("_transition_to_fortress IGNORED (already pending)")
		return
	_fortress_transition_pending = true
	_rc1_trace("FORTRESS TRANSITION REQUESTED")
	if music_player:
		_rc1_trace("BEFORE music_player.stop()")
		music_player.stop()
		_rc1_trace("AFTER music_player.stop()")

	_rc1_trace("WAITING ONE PROCESS FRAME")
	await get_tree().process_frame
	_rc1_trace("NEXT PROCESS FRAME REACHED")

	# Safety: only proceed if this arena is still alive and in the tree.
	if not is_inside_tree():
		_rc1_trace("ABORT: arena no longer inside tree")
		return
	var tree := get_tree()
	if tree == null:
		_rc1_trace("ABORT: no SceneTree")
		return

	_rc1_trace("BEFORE DEFERRED change_scene_to_file")
	var rc1_change_err: int = tree.change_scene_to_file("res://src/fortress_stage.tscn")
	_rc1_trace("AFTER DEFERRED change_scene_to_file err=%d" % rc1_change_err)

# RC1 BUG #002B (TEMPORARY DIAGNOSTIC): source-scene teardown markers.
func _exit_tree() -> void:
	_rc1_trace("GreyboxArena _exit_tree ENTER")

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		print("[RC1_FORTRESS_TRACE] GreyboxArena NOTIFICATION_PREDELETE (frame=%d)" % Engine.get_process_frames())

# PLAYER DEATH / RUN FAILURE CUT: the single convergence point for BOTH a
# successful Stage 3 completion and a player death -- both paths snapshot a
# final score and hand off to the exact same leaderboard/High Score screen
# authority. Runs at most once per run (guarded by _run_finalized).
func _finalize_run(final_score: int) -> void:
	if _run_finalized:
		return
	if not high_score_credits:
		return
	_run_finalized = true
	_high_score_opened_from_main_menu = false
	if get_tree().paused:
		get_tree().paused = false
	_hide_arena_ambient_layer()
	high_score_credits.open_for_completion(final_score)

# RELEASE POLISH CUT 1: distinguishes "opened manually while Main Menu is
# already active" from "opened by genuine run completion" so
# _on_high_score_back_to_main_menu() can return each one to the right place
# (see that function below).
var _high_score_opened_from_main_menu: bool = false

func _on_main_menu_high_score_requested() -> void:
	if high_score_credits:
		_high_score_opened_from_main_menu = true
		_hide_arena_ambient_layer()
		high_score_credits.open_view_only()

func _on_high_score_back_to_main_menu() -> void:
	_show_arena_ambient_layer()
	if high_score_credits:
		high_score_credits.close()
	if _high_score_opened_from_main_menu:
		# RELEASE POLISH CUT 1: a manual Main Menu -> High Score/Credits
		# viewing never actually left Main Menu -- it was only hidden behind
		# the showcase screen (main_menu keeps running -- music, barks, its
		# own MENU_ACTIVE state -- the whole time, see
		# _on_main_menu_high_score_requested() above), so return to it
		# directly instead of replaying the MetalLabs splash via
		# _start_main_menu() -> main_menu.start_menu_sequence().
		_high_score_opened_from_main_menu = false
		if main_menu:
			main_menu.visible = true
	else:
		# Genuine run completion: return through the existing MetalLabs logo
		# presentation, exactly like a cold boot.
		_start_main_menu()

# =========================================================================
# PLAYER DEATH / RUN FAILURE CUT
# Hull reaches 0 -> PlayerShip.player_lethal_condition fires (existing
# signal, previously unconnected) -> a brief destruction presentation
# reusing the existing Bastard geometric-disassembly burst authority ->
# converges into the exact same _finalize_run() path as a successful Stage
# 3 completion.
# =========================================================================
func _on_player_lethal_condition() -> void:
	if _death_sequence_active or _run_finalized:
		return # exactly-once: take_damage() itself only fires this once per run,
			   # but guard defensively against any overlap with run completion.
	_death_sequence_active = true
	_play_player_death_sequence(current_score)

func _play_player_death_sequence(run_final_score: int) -> void:
	# Freeze all live gameplay (enemy movement/spawning, wave timers, HUD) the
	# exact same way the existing Pause Menu does -- zero per-subsystem
	# bookkeeping. The destruction burst and the delay timer below both run
	# regardless of pause (process_always / PROCESS_MODE_ALWAYS).
	get_tree().paused = true

	if player and player.visual_root:
		player.visual_root.visible = false

	# Reuse the existing geometric enemy-destruction burst authority (same
	# visual language as a Bastard kill: kill flash, faceted fragments flung
	# radially, energy sparks) at the player's own position/identity, instead
	# of building a new destruction framework.
	var burst_script = preload("res://src/enemy_destruction_burst.gd")
	var burst = burst_script.new()
	add_child(burst)
	burst.process_mode = Node.PROCESS_MODE_ALWAYS
	var burst_xform = player.visual_root.global_transform if player and player.visual_root else global_transform
	burst.init_burst("player", burst_xform, Vector3.ZERO)

	_show_banner("SAM DOWN\nFINAL SCORE %06d" % run_final_score, Color(3.0, 0.4, 0.4), 2.0)

	await get_tree().create_timer(2.0, true).timeout

	# Clear the death banner explicitly -- _process() (which normally counts
	# banner_timer down) was frozen for the whole sequence above.
	if banner_label:
		banner_label.visible = false
	banner_timer = 0.0

	get_tree().paused = false
	_death_sequence_active = false
	_finalize_run(run_final_score)

func _start_story_intro() -> void:
	if player:
		player.set_intro_locked(true)
	if music_player:
		music_player.stop()
	# Non-interactive presentation: capture the OS cursor so an arbitrary
	# desktop mouse position can't leak into Stage 1's initial aim once the
	# intro sequence hands off to gameplay (see _init_canonical_aim()).
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if story_intro:
		story_intro.start_intro()

func _on_story_intro_completed() -> void:
	_start_stage(StageID.STAGE_1_DEEP_SPACE)

func _process(delta: float) -> void:
	if is_intro_active:
		_process_run_intro(delta)
		_process_hud_text()
		_handle_screen_hit_flash(delta)
		_handle_banner(delta)
		return

	if tutorial_active:
		# Real aiming/firing/movement/POWER/shield/roll all run as normal --
		# only wave/edge-camp/STINGER-replenishment progression is withheld,
		# since Stage 1's real wave 0 has not started yet (see
		# _begin_stage_1_wave_0()).
		_process_tutorial(delta)
		_process_aiming_and_reticle(delta)
		_process_hud_text()
		_handle_screen_hit_flash(delta)
		_handle_banner(delta)
		return

	_process_edge_camp_detection(delta)
	_process_stinger_replenishment(delta)
	_process_stage_and_wave_flow(delta)
	_process_rayfan_timers(delta)
	_process_aiming_and_reticle(delta)
	_process_hud_text()
	_handle_screen_hit_flash(delta)
	_handle_banner(delta)

# =========================================================================
# STAGE & WAVE LOGIC
# =========================================================================

func _start_stage(new_stage: StageID) -> void:
	current_stage = new_stage
	current_wave_idx = 0
	if not world_environment:
		world_environment = get_node_or_null("WorldEnvironment")
	
	match current_stage:
		StageID.STAGE_1_DEEP_SPACE:
			max_waves_in_stage = 4
			target_fov = 65.0
			# HIGH SCORE CUT: new run begins here -- reset current run score.
			# The persisted Top 10 leaderboard is never touched by this.
			current_score = 0
			# PLAYER DEATH CUT: also clear any death/finalization state and
			# restore PlayerShip's Hull/Shield/visual state -- it is a single
			# persistent node across the whole session, never re-instantiated.
			_run_finalized = false
			_death_sequence_active = false
			# RELEASE POLISH CUT 2: a new run restores canonical RAY-FAN
			# availability -- locked again until HM1's reveal, OFF, no active
			# timer, no cooldown carried over from a previous run.
			if current_rayfan_mode != RayFanMode.OFF:
				_set_rayfan_mode(RayFanMode.OFF, false)
			rayfan_active_timer = 0.0
			rayfan_on_cooldown = false
			rayfan_cooldown_timer = 0.0
			rayfan_unlocked = false
			if player:
				player.reset_for_new_run()
			_cancel_hero_moment_1()
			if stage2_visuals:
				stage2_visuals.set_stage_active(false)
			if stage3_visuals:
				stage3_visuals.set_stage_active(false)
			if starfield:
				starfield.set_stage_1_active(true)
				starfield.set_multimesh_visible(true)
				starfield.set_wave_speed_for_wave(0, true)
				starfield.set_warp_speed(38.0, 2.0)
			if celestial_body:
				celestial_body.visible = false
			# STAGE 1 VOICE TIMING CORRECTIVE: the "GIVE BACK MY BEER" voice line
			# no longer plays here -- it now plays exactly at the real Stage 1
			# announcement banner, via _begin_stage_1_wave_0(), after Run Intro
			# (and the playable tutorial, if enabled) have finished. See
			# _finish_run_intro() / _begin_stage_1_wave_0() below.
			if intro_enabled:
				_start_run_intro()
			else:
				_init_canonical_aim()
				_play_music(music_stage_1)
				# No Run Intro entrance to play -- gameplay begins immediately,
				# so the ship's entrance is effectively "now".
				if player:
					player.begin_engine_entrance()
				_begin_stage_1_wave_0()

		StageID.STAGE_2_PLANETARY_APPROACH:
			max_waves_in_stage = 4
			target_fov = 68.0
			_cancel_hero_moment_1()
			if starfield:
				starfield.set_stage_1_active(false)
				starfield.set_multimesh_visible(true)
				starfield.set_warp_speed(45.0, 2.0)
			if stage3_visuals:
				stage3_visuals.set_stage_active(false)
			if stage2_visuals:
				stage2_visuals.set_stage_active(true)
				stage2_visuals.set_transition_state(1.0, 0.0, 0.0)
				stage2_visuals.set_wave(0, true)
			if celestial_body:
				celestial_body.visible = false # Handled by stage2_visuals impostor
			# Stage 2 shares Stage 1 music (Wireframe Overdrive.ogg) seamlessly.
			# If entering Stage 2 directly without running Stage 1, start music.
			if not music_player or music_player.stream != music_stage_1 or not music_player.playing:
				_play_music(music_stage_1)
			_play_stage2_voice_sequence()
			_show_banner("STAGE 2\nAPPROACH TO GEOMETRIC BASTARDS H.Q.", STRUCTURAL_PURPLE, 3.0)
			_start_wave(0)
			
		StageID.STAGE_3_HYPERSPACE:
			max_waves_in_stage = 4
			target_fov = 76.0
			is_rayfan_locked_for_hero_moment_2 = false
			# HERO MOMENT 2 POLISH CUT: guarantee the temporary SAM presentation
			# offset is fully cleared, regardless of exact recovery-curve timing.
			if player and player.visual_root:
				player.visual_root.position = Vector3.ZERO
				player.visual_root.rotation = Vector3.ZERO
				player.visual_root.scale = Vector3.ONE
			if stage2_visuals:
				stage2_visuals.set_stage_active(false)
			if starfield:
				starfield.set_stage_1_active(false)
			if stage3_visuals:
				# HERO MOMENT 2 CUT: restore normal production layering/state.
				# If the warp formation transition already activated Stage 3
				# (as an overlay), avoid re-triggering set_stage_active(true)
				# a second time -- that would restart its PRE-W1 vortex
				# interpolation and glitch the handoff. Entering Stage 3
				# directly (no Hero Moment 2) still activates it normally.
				stage3_visuals.layer = -10
				if not stage3_visuals.is_stage_active:
					stage3_visuals.set_stage_active(true)
				else:
					stage3_visuals.apply_background_takeover()
				if stage3_visuals.vortex_material:
					stage3_visuals.vortex_material.set_shader_parameter("transition_aperture_enabled", false)
				stage3_visuals.set_planet_lava_emissive_factor(current_lava_emissive)
				stage3_visuals.set_planet_lava_albedo_heat_factor(current_lava_albedo_heat)
				stage3_visuals.set_planet_atmosphere_emissive_factor(current_atmo_emissive)
			if celestial_body:
				celestial_body.visible = false
			# Stage 3 continues music_stage_3 started at Hero Moment 2.
			# If entering Stage 3 directly without HM2, start music.
			if not music_player or music_player.stream != music_stage_3 or not music_player.playing:
				_play_music(music_stage_3)
			_play_voice(sound_heres_sam)
			_show_banner("STAGE 3\nKNOCK KNOCK", STRUCTURAL_PURPLE, 3.0)
			_start_wave(0)

# =========================================================================
# RUN INTRO PRESENTATION (13-Second Music-Synced Arcade Opening)
# =========================================================================

func _start_run_intro() -> void:
	is_intro_active = true
	intro_elapsed_time = 0.0
	is_wave_intermission = false
	is_wave_cleanup_phase = false
	is_waiting_for_presentation_gate = false
	is_gameplay_wave_completed = false
	_clear_targets()
	wave_timeline.clear()
	pressure_templates.clear()

	# Covers the direct-to-run-intro path (Story Intro disabled) so the
	# cinematic is always non-interactive with respect to the OS cursor.
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	if player:
		player.set_intro_locked(true)
		player.position = intro_ship_start_pos
		player.rotation = Vector3(deg_to_rad(12.0), 0.0, 0.0)
		# SAM ENGINE PARTICLE ENTRY CUT: this is SAM's actual visible entrance
		# beginning -- engine exhaust turns on here, not at ship creation, so
		# it never emits at the canonical/visible position during Main
		# Menu/Story Intro's opaque presentation beforehand.
		player.begin_engine_entrance()

	if camera:
		camera.position = intro_cam_start_pos
		camera.rotation = Vector3(deg_to_rad(intro_cam_start_rot_x), 0.0, 0.0)
		camera.fov = intro_cam_start_fov

	# Start Stage 1 Music synchronized with intro at t = 0
	_play_music(music_stage_1)

func _process_run_intro(delta: float) -> void:
	if not is_intro_active:
		return
	
	intro_elapsed_time += delta
	var t = intro_elapsed_time
	var canon_pos = player.canonical_position if player else Vector3(0.0, -2.0, 0.0)
	
	if t < ship_entry_time:
		# 0.0s -> 3.0s: ESTABLISHING
		var p = clampf(t / ship_entry_time, 0.0, 1.0)
		var ease_p = ease(p, -1.8)
		if player:
			player.position = intro_ship_start_pos.lerp(intro_ship_entry_pos, ease_p)
			player.rotation = Vector3(deg_to_rad(12.0 * (1.0 - ease_p * 0.5)), 0.0, 0.0)
		if camera:
			camera.position = intro_cam_start_pos.lerp(Vector3(0.0, 0.8, 12.5), ease_p)
			camera.rotation = Vector3(deg_to_rad(intro_cam_start_rot_x * (1.0 - ease_p)), 0.0, 0.0)
			camera.fov = lerpf(intro_cam_start_fov, 66.5, ease_p)
			
	elif t < hero_motion_time:
		# 3.0s -> 7.0s: ARRIVAL
		var arr_dur = maxf(hero_motion_time - ship_entry_time, 0.001)
		var p = clampf((t - ship_entry_time) / arr_dur, 0.0, 1.0)
		var ease_p = ease(p, -2.0)
		if player:
			player.position = intro_ship_entry_pos.lerp(canon_pos, ease_p)
			player.rotation = Vector3(deg_to_rad(6.0 * (1.0 - ease_p)), 0.0, 0.0)
		if camera:
			camera.position = Vector3(0.0, 0.8, 12.5).lerp(Vector3(0.0, 0.3, 12.0), ease_p)
			camera.rotation = Vector3.ZERO
			camera.fov = lerpf(66.5, 65.0, ease_p)
			
	elif t < settle_start_time:
		# 7.0s -> 10.0s: HERO MOTION
		var hero_dur = maxf(settle_start_time - hero_motion_time, 0.001)
		var u = clampf((t - hero_motion_time) / hero_dur, 0.0, 1.0)
		
		var bank = -sin(u * TAU) * deg_to_rad(intro_hero_bank_deg)
		var sway_x = -sin(u * TAU) * intro_hero_sway_x
		var sway_y = sin(u * TAU * 2.0) * intro_hero_sway_y * 0.5
		var pitch = -cos(u * TAU) * deg_to_rad(5.0)
		
		if player:
			player.position = canon_pos + Vector3(sway_x, sway_y, 0.0)
			player.rotation = Vector3(pitch, 0.0, bank)
		if camera:
			camera.position = Vector3(-sin(u * TAU) * 0.5, 0.15 + cos(u * TAU) * 0.15, 12.0)
			camera.rotation = Vector3(0.0, 0.0, -sin(u * TAU) * deg_to_rad(2.0))
			camera.fov = 65.0
			
	elif t < control_release_time:
		# 10.0s -> 13.0s: SETTLE
		var settle_dur = maxf(control_release_time - settle_start_time, 0.001)
		var s = clampf((t - settle_start_time) / settle_dur, 0.0, 1.0)
		var ease_s = ease(s, -2.2)
		
		var start_pitch = deg_to_rad(-5.0)
		if player:
			player.position = canon_pos
			player.rotation = Vector3(lerpf(start_pitch, 0.0, ease_s), 0.0, 0.0)
		if camera:
			camera.position = Vector3(0.0, 0.3 * (1.0 - ease_s), 12.0)
			camera.rotation = Vector3.ZERO
			camera.fov = 65.0
			
	else:
		# 13.0s+: COMPLETION
		_finish_run_intro()

func _finish_run_intro() -> void:
	is_intro_active = false
	intro_elapsed_time = 0.0

	if player:
		player.reset_to_canonical_pose()
	if camera:
		camera.position = Vector3(0.0, 0.0, 12.0)
		camera.rotation = Vector3.ZERO
		camera.fov = 65.0

	_init_canonical_aim()
	if player:
		player.set_intro_locked(false)

	if tutorial_enabled and metal_tutorial:
		_start_tutorial()
	else:
		_begin_stage_1_wave_0()

# STAGE 1 VOICE TIMING CORRECTIVE: the "GIVE BACK MY BEER" voice line and its
# banner must land together, at the real Stage 1 announcement -- not at
# _start_stage()'s entry (which fires up to a full Run Intro + tutorial
# earlier). This is now the single place that begins real Stage 1 gameplay.
func _begin_stage_1_wave_0() -> void:
	_play_voice(sound_give_back_my_beer)
	_show_banner("STAGE 1\nGIVE BACK MY BEER", STRUCTURAL_PURPLE, 3.0)
	_start_wave(0)

# =========================================================================
# PLAYABLE METAL TUTORIAL CUT -- lesson state machine
# =========================================================================

func _start_tutorial() -> void:
	tutorial_active = true
	tutorial_step = TutorialStep.MOVEMENT
	tutorial_movement_distance = 0.0
	tutorial_movement_last_pos = player.position if player else Vector3.ZERO
	tutorial_fire_hits = 0
	# RELEASE POLISH CUT 4: WEAPON/POWER and ROLL text are intentionally NOT
	# shown during normal gameplay (tutorial included). The underlying power
	# and barrel-roll state still updates exactly as before -- display cleanup
	# only, no mechanic removed.
	if metal_tutorial:
		metal_tutorial.open()
		metal_tutorial.show_step("MOVE IT!", "WASD / ARROWS", "Even a game critic could do it.")

func _process_tutorial(_delta: float) -> void:
	if not player:
		return
	if tutorial_step == TutorialStep.MOVEMENT:
		tutorial_movement_distance += player.position.distance_to(tutorial_movement_last_pos)
		tutorial_movement_last_pos = player.position
		if tutorial_movement_distance >= TUTORIAL_MOVEMENT_DISTANCE_THRESHOLD:
			_tutorial_advance_from_movement()

func _tutorial_advance_from_movement() -> void:
	tutorial_step = TutorialStep.FIRE
	tutorial_fire_hits = 0
	_tutorial_spawn_training_target()
	if metal_tutorial:
		metal_tutorial.show_step("HOLD FIRE!", "LEFT MOUSE BUTTON", "Just press the button on the joystick.")

# Called from _on_power_changed() -- which already fires on every real
# confirmed hit via PlayerShip.on_target_hit_confirmed() -- so FIRE/POWER
# progress is read directly off the existing POWER signal, not a second
# hit-tracking path.
func _tutorial_advance_from_fire() -> void:
	tutorial_step = TutorialStep.POWER
	if metal_tutorial:
		metal_tutorial.show_step("HITS BUILD POWER", "POWER I -> POWER II -> POWER III", "Keep hitting them. More hits, more power.")

func _tutorial_advance_from_power() -> void:
	tutorial_step = TutorialStep.SHIELD
	_tutorial_cleanup_target()
	if player:
		player.tutorial_force_shield_down()
	if metal_tutorial:
		metal_tutorial.show_step("SHIELD DOWN!", "RIGHT MOUSE BUTTON\nTRADE POWER FOR SHIELD", "Sacrifice power. Don't fuck up my paint job!")

func _tutorial_advance_from_shield() -> void:
	tutorial_step = TutorialStep.BARREL_ROLL
	_tutorial_spawn_barrel_roll_threat()
	if metal_tutorial:
		metal_tutorial.show_step("BARREL ROLL!", "SHIFT / Q / E", "When everything fails... make it look intentional.")

func _tutorial_advance_from_barrel_roll() -> void:
	tutorial_step = TutorialStep.COMPLETE
	_tutorial_cleanup_bullet()
	if metal_tutorial:
		metal_tutorial.show_step("GOOD ENOUGH.", "", "Now go get that fucking beer back.", true)
	# RELEASE POLISH CUT 1: SceneTree.create_timer() defaults process_always to
	# true, which would keep this hold counting down even while the new
	# Tutorial Pause is open -- explicitly false so it freezes like every
	# other piece of tutorial-step progression under get_tree().paused.
	get_tree().create_timer(TUTORIAL_COMPLETE_HOLD, false).timeout.connect(_tutorial_finish)

func _tutorial_finish() -> void:
	tutorial_active = false
	tutorial_step = TutorialStep.NONE
	_tutorial_cleanup_target()
	_tutorial_cleanup_bullet()
	if metal_tutorial:
		metal_tutorial.close()
	_begin_stage_1_wave_0()

# Reuses the exact same enemy-spawn authority as real waves (_spawn_enemy()),
# just with is_required_target = false and can_shoot/health overridden
# afterward for a safe, durable training dummy -- no separate spawn system.
func _tutorial_spawn_training_target() -> void:
	var t = _spawn_enemy(TUTORIAL_TARGET_COMBAT_POS, GreyboxTarget.Archetype.STINGER, "stinger_strafe", 0.0, false, TUTORIAL_TARGET_FAR_SPAWN_Z, TUTORIAL_TARGET_COMBAT_POS + Vector3(0, 0, TUTORIAL_TARGET_FAR_SPAWN_Z), "FAR_C", "MID_C")
	if t:
		t.health = TUTORIAL_TARGET_HEALTH
		t.can_shoot = false
	tutorial_target = t

# If the dummy target is destroyed early (e.g. an unlucky POWER III splash)
# while still needed, replace it immediately so the FIRE/POWER lessons always
# have something to shoot -- satisfies "must not soft-lock" without a timeout.
func _on_tutorial_target_destroyed(enemy: GreyboxTarget) -> void:
	if enemy != tutorial_target:
		return
	tutorial_target = null
	if tutorial_step == TutorialStep.FIRE or tutorial_step == TutorialStep.POWER:
		_tutorial_spawn_training_target()

func _tutorial_spawn_barrel_roll_threat() -> void:
	if not player:
		return
	var bullet_scene = preload("res://src/hostile_bullet.tscn")
	var bullet = bullet_scene.instantiate() as HostileBullet
	add_child(bullet)
	var start_pos = player.global_position + Vector3(0.0, 0.0, -40.0)
	bullet.init_trajectory(start_pos, player.global_position, TUTORIAL_BARREL_ROLL_BULLET_SPEED)
	bullet.max_lifetime = 8.0
	tutorial_bullet = bullet

func _tutorial_cleanup_target() -> void:
	if tutorial_target and is_instance_valid(tutorial_target):
		tutorial_target.queue_free()
	tutorial_target = null

func _tutorial_cleanup_bullet() -> void:
	if tutorial_bullet and is_instance_valid(tutorial_bullet):
		tutorial_bullet.queue_free()
	tutorial_bullet = null

func _cancel_run_intro() -> void:
	is_intro_active = false
	intro_elapsed_time = 0.0

	if player:
		player.reset_to_canonical_pose()
	if camera:
		camera.position = Vector3(0.0, 0.0, 12.0)
		camera.rotation = Vector3.ZERO
		camera.fov = 65.0

	_init_canonical_aim()
	if player:
		player.set_intro_locked(false)

# CUT: Deterministic Stage 1 hand-off. Explicitly establishes the reticle/aim
# state at the canonical viewport position (horizontally centered, over the
# player ship, derived from the same camera + aim-depth-plane authority as
# _process_aiming_and_reticle) instead of letting the first live-mouse read
# inherit wherever the OS cursor happened to be during the intro. Also warps
# the real cursor there and restores VISIBLE mode so the very first
# gameplay-controlled frame is already consistent with what get_mouse_position()
# will report.
func _init_canonical_aim() -> void:
	if not camera or not player:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return

	var screen_pos: Vector2 = camera.unproject_position(player.canonical_position)
	var ray_origin = camera.project_ray_origin(screen_pos)
	var ray_dir = camera.project_ray_normal(screen_pos)

	var aim_world_pos: Vector3
	var target_z = camera.global_position.z - aim_depth
	if absf(ray_dir.z) > 0.0001:
		var t = (target_z - ray_origin.z) / ray_dir.z
		aim_world_pos = ray_origin + ray_dir * t
	else:
		aim_world_pos = ray_origin + ray_dir * aim_depth

	is_screen_target_picked = false
	current_picked_target = null
	picked_target_info_str = "TARGET: NONE | AIM_PLANE (Z=%.0f)" % target_z

	player.set_aim_target(aim_world_pos)
	if reticle_3d_marker:
		reticle_3d_marker.global_position = aim_world_pos
	if reticle_ui:
		reticle_ui.update_reticle_position(screen_pos, false)

	# Move the real OS cursor to match before handing control back to the
	# player, so the next live get_viewport().get_mouse_position() read
	# (the frame gameplay processing resumes) agrees with what's on screen.
	Input.warp_mouse(screen_pos)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _play_music(stream: AudioStream) -> void:
	if not stream:
		return
	if not music_player:
		music_player = AudioStreamPlayer.new()
		music_player.name = "MusicPlayer"
		music_player.volume_db = -4.0
		add_child(music_player)
	
	if starfield:
		starfield.set_music_player(music_player)
	music_player.stop()
	music_player.stream = stream
	if is_inside_tree() and music_player.is_inside_tree():
		music_player.play()

enum SpawnSector {
	FAR_CENTER,
	FAR_LEFT,
	FAR_RIGHT,
	FAR_TOP,
	FAR_BOTTOM,
	FAR_UPPER_LEFT,
	FAR_UPPER_RIGHT,
	FAR_LOWER_LEFT,
	FAR_LOWER_RIGHT
}

enum EngagementSector {
	MID_CENTER,
	MID_LEFT,
	MID_RIGHT,
	MID_TOP,
	MID_BOTTOM
}

enum FormationType {
	SOLO,
	V,
	LINE_H,
	STAGGER,
	COLUMN
}

# Wave Required Targets & Authored Timeline Tracking
var required_targets_remaining: int = 0
var required_targets_total: int = 0
var active_required_slots: int = 2
var required_archetype: GreyboxTarget.Archetype = GreyboxTarget.Archetype.STINGER
var required_pattern_id: String = "stinger_strafe"
var required_spawn_sector: SpawnSector = SpawnSector.FAR_CENTER
var required_engagement_sector: EngagementSector = EngagementSector.MID_CENTER
var is_wave_cleanup_phase: bool = false

# CUT 6I: Bounded STINGER Baseline Pressure Tracking
var desired_stinger_baseline: int = 2
var stinger_replenish_timer: float = 0.0
var is_stinger_replenish_pending: bool = false

# CUT 6I: Edge-Camp Detection Tracking
var edge_camp_timer: float = 0.0
var is_edge_camping: bool = false
var edge_camp_region: String = "NONE"

# Authored Timeline Events Array
var wave_timeline: Array = []
var wave_timeline_idx: int = 0

# Baseline Fallback Pressure (used when timeline events conclude but quota remains)
var pressure_templates: Array = []
var max_active_pressure: int = 2
var pressure_spawn_cooldown: float = 0.0
var pressure_spawn_interval: float = 3.5

var total_kills: int = 0
var total_escapes: int = 0

# HIGH SCORE CUT: minimal arcade score. Enemy destroyed -> points. Nothing
# else awards score (no hits/spawns/escapes/despawns/victory cleanup).
const ENEMY_POINT_VALUES: Dictionary = {
	GreyboxTarget.Archetype.STINGER: 100,
	GreyboxTarget.Archetype.RAIDER: 150,
	GreyboxTarget.Archetype.RAMMER: 200,
	GreyboxTarget.Archetype.WEAVER: 250,
	GreyboxTarget.Archetype.INTERCEPTOR: 300,
}
var current_score: int = 0

# PLAYER DEATH / RUN FAILURE CUT: guards so the death sequence and the shared
# run-finalization path each execute exactly once per run.
var _death_sequence_active: bool = false
var _run_finalized: bool = false
# RC1 BUG #002C (EXPERIMENTAL): one-shot guard so the deferred Fortress scene
# replacement can only ever be armed/executed once per arena lifetime.
var _fortress_transition_pending: bool = false

# =========================================================================
# PLAYABLE METAL TUTORIAL CUT
# One authored, linear, playable sequence between Run Intro and the real
# Stage 1 announcement/wave 0 -- reuses the real movement/fire/POWER/shield/
# barrel-roll authorities directly rather than simulating them. RAY-FAN is
# never touched or mentioned here (its canonical introduction stays Hero
# Moment 1, between Stage 1 and Stage 2).
# =========================================================================
enum TutorialStep { NONE, MOVEMENT, FIRE, POWER, SHIELD, BARREL_ROLL, COMPLETE }

const TUTORIAL_MOVEMENT_DISTANCE_THRESHOLD: float = 2.0
const TUTORIAL_FIRE_HIT_THRESHOLD: int = 5
const TUTORIAL_TARGET_HEALTH: int = 30
const TUTORIAL_COMPLETE_HOLD: float = 2.0
const TUTORIAL_TARGET_COMBAT_POS: Vector3 = Vector3(0.0, 1.5, -32.0)
const TUTORIAL_TARGET_FAR_SPAWN_Z: float = -80.0
const TUTORIAL_BARREL_ROLL_BULLET_SPEED: float = 9.0

var tutorial_active: bool = false
var tutorial_step: TutorialStep = TutorialStep.NONE
var tutorial_movement_last_pos: Vector3 = Vector3.ZERO
var tutorial_movement_distance: float = 0.0
var tutorial_fire_hits: int = 0
var tutorial_target: GreyboxTarget = null
var tutorial_bullet: HostileBullet = null

# Wave End Presentation Gate (Destruction Completion)
var active_destruction_bursts: Array[Node] = []
var is_gameplay_wave_completed: bool = false
var is_waiting_for_presentation_gate: bool = false
var presentation_gate_safety_timer: float = 0.0
const PRESENTATION_GATE_SAFETY_TIMEOUT: float = 1.2

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		# RELEASE POLISH CUT 2 (DEBUG HYGIENE): the one explicit authority
		# gating every retained developer-only shortcut below -- default OFF,
		# never persisted between runs. F11 itself is always live (never
		# gated) and never touches normal game input.
		if event.keycode == KEY_F11:
			debug_mode_enabled = not debug_mode_enabled
			if not debug_mode_enabled:
				_disable_debug_overlays()
			return
		if event.keycode == KEY_ESCAPE:
			# Only reachable while NOT already paused (this whole node uses
			# the default pausable process mode, so it simply stops
			# receiving input once get_tree().paused is true -- PauseMenu's
			# own PROCESS_MODE_WHEN_PAUSED subtree handles ESC-to-resume).
			if _can_open_pause_menu():
				get_viewport().set_input_as_handled()
				_open_pause_menu()
			return
		if event.keycode == KEY_V:
			# HERO MOMENT 2 CUT: RAY-FAN is temporarily owned by the warp
			# formation spectacle -- V is a no-op (no mode change, no audio)
			# for the duration of Hero Moment 2, restored immediately after.
			# RELEASE POLISH CUT 2: also a no-op before Hero Moment 1's own
			# narrative reveal -- RAY-FAN must not appear in the Tutorial or
			# Stage 1.
			if not is_rayfan_locked_for_hero_moment_2 and rayfan_unlocked:
				_toggle_rayfan_mode()
			return
		if debug_mode_enabled:
			_handle_debug_input(event)

# RC1 BUG #002B (TEMPORARY DIAGNOSTIC): single milestone-only trace helper for
# the Stage3 -> HM3 -> Fortress handoff. Not per-frame. Remove after diagnosis.
func _rc1_trace(msg: String) -> void:
	print("[RC1_FORTRESS_TRACE] %s (frame=%d t=%.3f)" % [msg, Engine.get_process_frames(), Time.get_ticks_msec() / 1000.0])

# RC1 BUG #002B (DEBUG-ONLY): fast entry into the REAL production Stage 3 flow
# so the normal Stage3 -> HM3 -> Fortress handoff can be reproduced quickly.
# It does NOT touch the handoff authorities -- it only puts the arena into a
# live, valid Stage 3 W4 state and then lets the unmodified normal path run:
# _on_stage_completed() -> _start_hero_moment_3() -> _process_hero_moment_3()
# -> _on_run_complete() -> _transition_to_fortress().
func _debug_enter_stage_3() -> void:
	# Dismiss any pre-game presentation overlays so the arena is live.
	for overlay in [photosensitivity_warning, godot_splash, main_menu, story_intro, metal_tutorial]:
		if overlay and "visible" in overlay:
			overlay.visible = false
	if main_menu and main_menu.music_player:
		main_menu.music_player.stop()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	# Live gameplay state (mirrors a normal run start, then jumps to Stage 3).
	is_intro_active = false
	_run_finalized = false
	_death_sequence_active = false
	is_wave_intermission = false
	is_wave_cleanup_phase = false
	is_waiting_for_presentation_gate = false
	is_gameplay_wave_completed = false
	_cancel_hero_moment_1()
	if high_score_credits and high_score_credits.is_open:
		high_score_credits.close()
	current_score = 0
	if player:
		player.reset_for_new_run()
		player.set_intro_locked(false)
		player.begin_engine_entrance()

	# Real Stage 3 authorities; enter at W4 so one wave clear reaches HM3.
	_start_stage(StageID.STAGE_3_HYPERSPACE)
	_start_wave(3)
	_rc1_trace("F2 DEBUG ENTER STAGE 3 (W4) stage=%s wave=%d" % [current_stage, current_wave_idx])

# RELEASE POLISH CUT 2 (DEBUG HYGIENE): every retained developer-only
# shortcut, moved here verbatim from the normal input handler above and
# gated behind debug_mode_enabled (F11) -- normal gameplay never reaches any
# of this. None of these are new; this is a relocation + gate, not a rewrite.
func _handle_debug_input(event: InputEvent) -> void:
	if event.keycode == KEY_F1:
		# DEBUG-ONLY: jump directly to Fortress level for fast iteration
		get_viewport().set_input_as_handled()
		get_tree().change_scene_to_file("res://src/fortress_stage.tscn")
	elif event.keycode == KEY_F2:
		# DEBUG-ONLY (RC1 BUG #002B): jump directly into the REAL production
		# Stage 3 flow (entered at W4) so the normal Stage3 -> HM3 -> Fortress
		# handoff can be reproduced quickly. Gated behind F11 debug mode like
		# every other shortcut; no release gameplay path calls this.
		get_viewport().set_input_as_handled()
		_debug_enter_stage_3()
	elif event.keycode == KEY_F3:
		GreyboxTarget.debug_overlay_visible = not GreyboxTarget.debug_overlay_visible
	elif event.keycode == KEY_F5:
		# DEBUG-ONLY (same convention as F3 above): add score for quick testing.
		current_score += 1000
	elif event.keycode == KEY_F6:
		# DEBUG-ONLY: simulate a qualifying run-complete score and jump
		# straight to the High Score/Credits name-entry flow.
		if high_score_credits:
			high_score_credits.open_for_completion(current_score + 50000)
	elif event.keycode == KEY_F7:
		# DEBUG-ONLY: reset the local Top 10 leaderboard to factory defaults.
		Leaderboard.reset_to_factory_defaults()
	elif event.keycode == KEY_1:
		_start_isolated_test_archetype(GreyboxTarget.Archetype.RAIDER, "raider_arc", SpawnSector.FAR_UPPER_LEFT, EngagementSector.MID_LEFT)
	elif event.keycode == KEY_2:
		_start_isolated_test_archetype(GreyboxTarget.Archetype.RAIDER, "raider_ellipse", SpawnSector.FAR_RIGHT, EngagementSector.MID_RIGHT)
	elif event.keycode == KEY_3:
		_start_isolated_test_archetype(GreyboxTarget.Archetype.RAIDER, "raider_s_pass", SpawnSector.FAR_LEFT, EngagementSector.MID_LEFT)
	elif event.keycode == KEY_4:
		_start_isolated_test_archetype(GreyboxTarget.Archetype.RAMMER, "rammer_hunt", SpawnSector.FAR_TOP, EngagementSector.MID_TOP)
	elif event.keycode == KEY_5:
		_start_isolated_test_archetype(GreyboxTarget.Archetype.INTERCEPTOR, "interceptor_cross", SpawnSector.FAR_RIGHT, EngagementSector.MID_RIGHT)
	elif event.keycode == KEY_6:
		# Direct Comparison: Current Parametric RAIDER
		_start_isolated_test_archetype(GreyboxTarget.Archetype.RAIDER, "raider_arc", SpawnSector.FAR_UPPER_LEFT, EngagementSector.MID_LEFT)
	elif event.keycode == KEY_7:
		# Direct Comparison: Path3D RAIDER (Reference Route)
		_start_isolated_path_test(GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc", 38.0, 1)
	elif event.keycode == KEY_Y:
		# Path3D RAIDER (Mirrored Variant Route)
		_start_isolated_path_test(GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc_Mirror", 38.0, 1)
	elif event.keycode == KEY_8:
		# Direct Comparison: Path3D RAMMER (Rear-Top Ingress -> Dynamic Commit)
		_start_isolated_path_test(GreyboxTarget.Archetype.RAMMER, "RammerPath_Dive", 46.0, 1)
	elif event.keycode == KEY_I:
		# Path3D RAMMER (Rear-Left Ingress -> Dynamic Commit)
		_start_isolated_path_test(GreyboxTarget.Archetype.RAMMER, "RammerPath_Left", 46.0, 1)
	elif event.keycode == KEY_O:
		# Path3D RAMMER (Rear-Right Ingress -> Dynamic Commit)
		_start_isolated_path_test(GreyboxTarget.Archetype.RAMMER, "RammerPath_Right", 46.0, 1)
	elif event.keycode == KEY_9:
		# Direct Comparison: Path3D INTERCEPTOR (Reference Crossing)
		_start_isolated_path_test(GreyboxTarget.Archetype.INTERCEPTOR, "InterceptorPath_Cross", 48.0, 1)
	elif event.keycode == KEY_U:
		# Path3D INTERCEPTOR (Mirrored Variant Crossing)
		_start_isolated_path_test(GreyboxTarget.Archetype.INTERCEPTOR, "InterceptorPath_Cross_Mirror", 48.0, 1)
	elif event.keycode == KEY_P:
		# Formation Experiment: 3 RAIDERs following RaiderPath_Arc with offset
		_start_isolated_path_test(GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc", 38.0, 3)
	elif event.keycode == KEY_KP_SUBTRACT:
		_adjust_rayfan_wire_energy(-RAYFAN_STEP_WIRE_ENERGY)
	elif event.keycode == KEY_KP_MULTIPLY:
		_adjust_rayfan_wire_energy(RAYFAN_STEP_WIRE_ENERGY)
	elif event.keycode == KEY_KP_4:
		_adjust_rayfan_lens_opacity(-RAYFAN_STEP_LENS_OPACITY)
	elif event.keycode == KEY_KP_5:
		_adjust_rayfan_lens_opacity(RAYFAN_STEP_LENS_OPACITY)
	elif event.keycode == KEY_KP_1:
		_adjust_rayfan_lava_emissive(-RAYFAN_STEP_LAVA_EMISSIVE)
	elif event.keycode == KEY_KP_2:
		_adjust_rayfan_lava_emissive(RAYFAN_STEP_LAVA_EMISSIVE)
	elif event.keycode == KEY_KP_7:
		_adjust_rayfan_lava_albedo_heat(-RAYFAN_STEP_LAVA_ALBEDO_HEAT)
	elif event.keycode == KEY_KP_8:
		_adjust_rayfan_lava_albedo_heat(RAYFAN_STEP_LAVA_ALBEDO_HEAT)
	elif event.keycode == KEY_0:
		_start_stage(StageID.STAGE_1_DEEP_SPACE)

# RELEASE POLISH CUT 2 (DEBUG HYGIENE): turning debug mode back off must
# never leave a debug-only overlay stuck on-screen with no way to hide it.
func _disable_debug_overlays() -> void:
	GreyboxTarget.debug_overlay_visible = false
	if rayfan_hud_label:
		rayfan_hud_label.visible = false

var is_isolated_test_mode: bool = false
var isolated_test_name: String = ""
var isolated_path_test_route: String = ""
var isolated_path_test_arch: GreyboxTarget.Archetype = GreyboxTarget.Archetype.RAIDER
var isolated_path_test_spd: float = 38.0
var isolated_path_test_count: int = 1
var is_path_test_mode: bool = false

func _start_isolated_test_archetype(arch: GreyboxTarget.Archetype, p_id: String, s_sec: SpawnSector = SpawnSector.FAR_LEFT, e_sec: EngagementSector = EngagementSector.MID_LEFT) -> void:
	if is_intro_active:
		_cancel_run_intro()
	is_isolated_test_mode = true
	is_path_test_mode = false
	is_waiting_for_presentation_gate = false
	is_gameplay_wave_completed = false
	presentation_gate_safety_timer = 0.0
	active_destruction_bursts.clear()
	isolated_test_name = "PARAMETRIC: %s [%s]" % [["STINGER", "RAIDER", "RAMMER", "WEAVER", "INTERCEPTOR"][arch], p_id]
	_clear_targets()
	wave_timeline.clear()
	pressure_templates.clear()
	_setup_wave_requirements(999, 1, arch, p_id, s_sec, e_sec, 1, 3.0)
	_add_pressure_template(arch, p_id, s_sec, e_sec)
	_spawn_squad(arch, p_id, s_sec, e_sec, FormationType.SOLO, 1, false)
	_show_banner("TEST: %s" % isolated_test_name, Color(0.2, 2.5, 1.2), 2.0)

func _start_isolated_path_test(arch: GreyboxTarget.Archetype, route_node_name: String, spd: float = 38.0, count: int = 1) -> void:
	if is_intro_active:
		_cancel_run_intro()
	is_isolated_test_mode = true
	is_path_test_mode = true
	is_waiting_for_presentation_gate = false
	is_gameplay_wave_completed = false
	presentation_gate_safety_timer = 0.0
	active_destruction_bursts.clear()
	isolated_path_test_route = route_node_name
	isolated_path_test_arch = arch
	isolated_path_test_spd = spd
	isolated_path_test_count = count
	var arch_str = ["STINGER", "RAIDER", "RAMMER", "WEAVER", "INTERCEPTOR"][arch]
	isolated_test_name = "PATH3D: %s (%s, cnt: %d)" % [arch_str, route_node_name, count]
	_clear_targets()
	wave_timeline.clear()
	pressure_templates.clear()
	pressure_spawn_cooldown = 4.0
	_spawn_path_squad(arch, route_node_name, spd, count, false)
	_show_banner("TEST: %s" % isolated_test_name, Color(0.3, 2.5, 3.0), 2.0)

func _spawn_path_squad(arch: GreyboxTarget.Archetype, route_node_name: String, spd: float, count: int, is_required: bool = false) -> void:
	var path_node: Path3D = null
	if flight_paths_root:
		path_node = flight_paths_root.get_node_or_null(route_node_name) as Path3D
	if not path_node:
		push_error("[CUT 6J] Flight path node not found: %s" % route_node_name)
		return
	
	var resolved_spd = spd
	if resolved_spd <= 0.0:
		var cfg = GreyboxTarget.ARCHETYPE_CONFIGS.get(arch)
		resolved_spd = cfg.path_speed if cfg else 38.0
	
	for i in range(count):
		# Create PathFollow3D under the Path3D
		var p_follow = PathFollow3D.new()
		p_follow.loop = false
		p_follow.rotation_mode = PathFollow3D.ROTATION_ORIENTED
		p_follow.use_model_front = false
		path_node.add_child(p_follow)
		
		# For multi-craft squad, apply progress offset along the curve
		var progress_offset = float(i) * 6.5 # 6.5 units offset along curve
		p_follow.progress = progress_offset
		
		var t = target_scene.instantiate() as GreyboxTarget
		targets_root.add_child(t)
		t.is_required_target = is_required
		t.set_archetype_and_pattern(arch, route_node_name, 0.0)
		
		# Connect signals
		t.enemy_destroyed.connect(_on_enemy_destroyed)
		t.enemy_escaped.connect(_on_enemy_escaped)
		
		var lateral_offset = Vector3.ZERO
		if count > 1 and i > 0:
			var side = -1.0 if (i % 2 == 1) else 1.0
			lateral_offset = Vector3(side * 1.8, (float(i) * 0.4), 0.0)
		
		t.init_path_follow(p_follow, route_node_name, lateral_offset, resolved_spd)

func _start_wave(wave_index: int) -> void:
	current_wave_idx = wave_index
	is_wave_intermission = false
	is_wave_cleanup_phase = false
	is_waiting_for_presentation_gate = false
	is_gameplay_wave_completed = false
	presentation_gate_safety_timer = 0.0
	active_destruction_bursts.clear()
	wave_timer = 0.0
	wave_timeline.clear()
	wave_timeline_idx = 0
	pressure_templates.clear()
	pressure_spawn_cooldown = 2.0
	
	# CUT 6I Resets
	is_stinger_replenish_pending = false
	stinger_replenish_timer = 0.0
	edge_camp_timer = 0.0
	is_edge_camping = false
	edge_camp_region = "NONE"
	
	# Stage-specific STINGER baseline
	match current_stage:
		StageID.STAGE_1_DEEP_SPACE:
			desired_stinger_baseline = 1 if wave_index == 0 else 2
		StageID.STAGE_2_PLANETARY_APPROACH:
			desired_stinger_baseline = 2
		StageID.STAGE_3_HYPERSPACE:
			desired_stinger_baseline = 2
	
	# Clear previous wave targets
	_clear_targets()
	
	# Update Stage 1 starfield wave speed with 1.5s smooth transition
	if current_stage == StageID.STAGE_1_DEEP_SPACE and starfield:
		starfield.set_wave_speed_for_wave(wave_index, false)
	elif current_stage == StageID.STAGE_2_PLANETARY_APPROACH and stage2_visuals:
		stage2_visuals.set_wave(wave_index, false)
	elif current_stage == StageID.STAGE_3_HYPERSPACE and stage3_visuals:
		stage3_visuals.set_wave(wave_index, false)
	
	# Spawn authored Wave composition based on Stage + Wave
	match current_stage:
		StageID.STAGE_1_DEEP_SPACE:
			_spawn_stage_1_wave(wave_index)
		StageID.STAGE_2_PLANETARY_APPROACH:
			_spawn_stage_2_wave(wave_index)
		StageID.STAGE_3_HYPERSPACE:
			_spawn_stage_3_wave(wave_index)

func _clear_targets() -> void:
	if targets_root:
		for child in targets_root.get_children():
			child.queue_free()

# =========================================================================
# SAFE SPAWN SECTOR, ENGAGEMENT SECTOR & FORMATION RESOLUTION
# =========================================================================

func _get_spawn_sector_name(sector: SpawnSector) -> String:
	return ["FAR_C", "FAR_L", "FAR_R", "FAR_T", "FAR_B", "FAR_UL", "FAR_UR", "FAR_LL", "FAR_LR"][sector]

func _get_engagement_sector_name(sector: EngagementSector) -> String:
	return ["MID_C", "MID_L", "MID_R", "MID_T", "MID_B"][sector]

# Safe far-spawn bounds derived from dual-cannon engagement cone (Z = -120)
func _resolve_spawn_sector_pos(sector: SpawnSector) -> Vector3:
	var x: float = 0.0
	var y: float = 0.0
	var z: float = -120.0
	
	match sector:
		SpawnSector.FAR_CENTER:
			x = randf_range(-3.5, 3.5)
			y = randf_range(-2.0, 3.0)
		SpawnSector.FAR_LEFT:
			x = randf_range(-14.0, -8.0)
			y = randf_range(-2.5, 3.0)
		SpawnSector.FAR_RIGHT:
			x = randf_range(8.0, 14.0)
			y = randf_range(-2.5, 3.0)
		SpawnSector.FAR_TOP:
			x = randf_range(-6.5, 6.5)
			y = randf_range(4.0, 7.2)
		SpawnSector.FAR_BOTTOM:
			x = randf_range(-6.5, 6.5)
			y = randf_range(-7.0, -3.5)
		SpawnSector.FAR_UPPER_LEFT:
			x = randf_range(-13.0, -6.5)
			y = randf_range(3.5, 7.0)
		SpawnSector.FAR_UPPER_RIGHT:
			x = randf_range(6.5, 13.0)
			y = randf_range(3.5, 7.0)
		SpawnSector.FAR_LOWER_LEFT:
			x = randf_range(-13.0, -6.5)
			y = randf_range(-6.5, -3.0)
		SpawnSector.FAR_LOWER_RIGHT:
			x = randf_range(6.5, 13.0)
			y = randf_range(-6.5, -3.0)
			
	return Vector3(x, y, z)

# Reachable Engagement Sector Anchors ($Z \in [-35, -45]$)
func _resolve_engagement_sector_pos(sector: EngagementSector, arch: GreyboxTarget.Archetype) -> Vector3:
	var combat_z = -36.0 if arch == GreyboxTarget.Archetype.STINGER else (-42.0 if arch == GreyboxTarget.Archetype.WEAVER else -40.0)
	var x: float = 0.0
	var y: float = 0.0
	
	match sector:
		EngagementSector.MID_CENTER:
			x = randf_range(-2.5, 2.5)
			y = randf_range(-1.0, 2.5)
		EngagementSector.MID_LEFT:
			x = randf_range(-8.5, -5.0)
			y = randf_range(-1.5, 3.0)
		EngagementSector.MID_RIGHT:
			x = randf_range(5.0, 8.5)
			y = randf_range(-1.5, 3.0)
		EngagementSector.MID_TOP:
			x = randf_range(-4.5, 4.5)
			y = randf_range(3.0, 4.8)
		EngagementSector.MID_BOTTOM:
			x = randf_range(-4.5, 4.5)
			y = randf_range(-4.0, -2.0)
			
	return Vector3(x, y, combat_z)

func _clamp_safe_spawn_point(pt: Vector3) -> Vector3:
	# Keep spawn point strictly within targetable far cone: X in [-16, 16], Y in [-8, 8]
	return Vector3(
		clampf(pt.x, -16.0, 16.0),
		clampf(pt.y, -8.0, 8.0),
		pt.z
	)

func _clamp_safe_combat_depth_point(pt: Vector3) -> Vector3:
	# Keep combat depth anchor reachable: X in [-12, 12], Y in [-5.5, 5.5]
	return Vector3(
		clampf(pt.x, -12.0, 12.0),
		clampf(pt.y, -5.5, 5.5),
		clampf(pt.z, -50.0, -32.0)
	)

func _spawn_squad(arch: GreyboxTarget.Archetype, p_id: String, s_sector: SpawnSector, e_sector: EngagementSector, formation: FormationType, count: int, is_required: bool = false, phase_step: float = 0.2) -> void:
	match arch:
		GreyboxTarget.Archetype.RAIDER:
			var route = "RaiderPath_Arc"
			if is_edge_camping:
				# Prefer crossing toward camped side to create pressure
				if edge_camp_region == "LEFT":
					route = "RaiderPath_Arc_Mirror"
				elif edge_camp_region == "RIGHT":
					route = "RaiderPath_Arc"
			elif p_id.to_lower().find("mirror") != -1 or s_sector in [SpawnSector.FAR_RIGHT, SpawnSector.FAR_UPPER_RIGHT, SpawnSector.FAR_LOWER_RIGHT]:
				route = "RaiderPath_Arc_Mirror"
			_spawn_path_squad(arch, route, -1.0, count, is_required)
			return
		GreyboxTarget.Archetype.RAMMER:
			var route = "RammerPath_Dive"
			if p_id in ["RammerPath_Left", "RammerPath_Right", "RammerPath_Dive"]:
				route = p_id
			elif is_edge_camping:
				# Anti-edge denial: rear sweeps toward camped side
				if edge_camp_region == "LEFT":
					route = "RammerPath_Left"
				elif edge_camp_region == "RIGHT":
					route = "RammerPath_Right"
				else:
					route = "RammerPath_Dive"
			elif s_sector in [SpawnSector.FAR_LEFT, SpawnSector.FAR_UPPER_LEFT, SpawnSector.FAR_LOWER_LEFT]:
				route = "RammerPath_Left"
			elif s_sector in [SpawnSector.FAR_RIGHT, SpawnSector.FAR_UPPER_RIGHT, SpawnSector.FAR_LOWER_RIGHT]:
				route = "RammerPath_Right"
			else:
				var rammer_routes = ["RammerPath_Dive", "RammerPath_Left", "RammerPath_Right"]
				route = rammer_routes.pick_random()
			_spawn_path_squad(arch, route, -1.0, count, is_required)
			return
		GreyboxTarget.Archetype.INTERCEPTOR:
			var route = "InterceptorPath_Cross"
			if is_edge_camping:
				# CUT 6I: Tactical Edge Denial Route Selection (Non-homing, purely authored path selection)
				if edge_camp_region == "LEFT":
					route = "InterceptorPath_Cross_Mirror" # Cuts into and across left screen boundaries
				elif edge_camp_region == "RIGHT":
					route = "InterceptorPath_Cross" # Cuts into and across right screen boundaries
			elif p_id.to_lower().find("mirror") != -1 or s_sector in [SpawnSector.FAR_LEFT, SpawnSector.FAR_UPPER_LEFT, SpawnSector.FAR_LOWER_LEFT]:
				route = "InterceptorPath_Cross_Mirror"
			_spawn_path_squad(arch, route, -1.0, count, is_required)
			return
		_:
			# STINGER & WEAVER (Persistent targets using continuous parametric corridor approach)
			var base_far_pt = _resolve_spawn_sector_pos(s_sector)
			var base_combat_pt = _resolve_engagement_sector_pos(e_sector, arch)
			var s_name = _get_spawn_sector_name(s_sector)
			var e_name = _get_engagement_sector_name(e_sector)
			var natural_curve_dir = 1.0 if base_far_pt.x < 0 else -1.0
			
			for i in range(count):
				var offset_spawn = Vector3.ZERO
				var offset_combat = Vector3.ZERO
				var member_phase = float(i) * phase_step
				
				match formation:
					FormationType.SOLO:
						pass
					FormationType.V:
						var side = -1.0 if (i % 2 == 1) else 1.0
						var tier = float((i + 1) / 2)
						offset_spawn = Vector3(side * tier * 2.8, tier * 1.2, -tier * 4.0)
						offset_combat = Vector3(side * tier * 2.0, tier * 0.8, 0.0)
					FormationType.LINE_H:
						var x_span = (float(i) - float(count - 1) * 0.5) * 3.5
						offset_spawn = Vector3(x_span, 0.0, 0.0)
						offset_combat = Vector3(x_span * 0.7, 0.0, 0.0)
					FormationType.STAGGER:
						offset_spawn = Vector3(float(i) * 2.5, float(i) * 1.5, -float(i) * 5.0)
						offset_combat = Vector3(float(i) * 1.8, float(i) * 0.8, 0.0)
					FormationType.COLUMN:
						offset_spawn = Vector3(0.0, 0.0, -float(i) * 8.0)
						offset_combat = Vector3(0.0, 0.0, 0.0)
				
				var final_spawn = _clamp_safe_spawn_point(base_far_pt + offset_spawn)
				var final_combat = _clamp_safe_combat_depth_point(base_combat_pt + offset_combat)
				
				_spawn_enemy(final_combat, arch, p_id, member_phase, is_required, -120.0, final_spawn, s_name, e_name, natural_curve_dir)

func _spawn_enemy(combat_pos: Vector3, arch: GreyboxTarget.Archetype, p_id: String, phase: float = 0.0, is_required: bool = false, far_spawn_z: float = -120.0, explicit_spawn_pos: Vector3 = Vector3.ZERO, s_name: String = "FAR_C", e_name: String = "MID_C", initial_curve_dir: float = 0.0) -> GreyboxTarget:
	if not target_scene:
		return null
	var t = target_scene.instantiate() as GreyboxTarget
	targets_root.add_child(t)
	t.far_spawn_z = far_spawn_z
	t.combat_depth_z = combat_pos.z
	t.is_required_target = is_required
	if initial_curve_dir != 0.0:
		t.curve_dir = initial_curve_dir

	t.set_archetype_and_pattern(arch, p_id, phase)

	# Connect lifecycle signals
	t.enemy_destroyed.connect(_on_enemy_destroyed)
	t.enemy_escaped.connect(_on_enemy_escaped)

	# Safe continuous ingress handoff with corridor metadata
	t.init_far_spawn(combat_pos.x, combat_pos.y, combat_pos.z, far_spawn_z, explicit_spawn_pos, s_name, e_name)
	return t

# =========================================================================
# AUTHORED WAVE COMPOSITION & TIMELINE DEFINITIONS
# =========================================================================

func _add_timeline_event(time_s: float, arch: GreyboxTarget.Archetype, p_id: String, s_sec: SpawnSector, e_sec: EngagementSector, formation: FormationType, count: int = 1) -> void:
	wave_timeline.append({
		"time": time_s,
		"arch": arch,
		"pattern": p_id,
		"spawn_sector": s_sec,
		"engagement_sector": e_sec,
		"formation": formation,
		"count": count
	})

func _spawn_stage_1_wave(w: int) -> void:
	match w:
		0: # Wave 1A (Teach STINGER - RED): 3 Required Kills, 2 Distinct Slots (LEFT & RIGHT anchors)
			_setup_wave_requirements(3, 2, GreyboxTarget.Archetype.STINGER, "stinger_strafe", SpawnSector.FAR_LEFT, EngagementSector.MID_LEFT, 1, 3.0)
			_spawn_enemy(Vector3(-6.5, 2.5, -35), GreyboxTarget.Archetype.STINGER, "stinger_strafe", 0.0, true, -120.0, Vector3(-12, 4, -120), "FAR_L", "MID_L")
			_spawn_enemy(Vector3(6.5, 2.5, -35), GreyboxTarget.Archetype.STINGER, "stinger_strafe", 0.5, true, -120.0, Vector3(12, 4, -120), "FAR_R", "MID_R")
			_add_pressure_template(GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc", SpawnSector.FAR_LEFT, EngagementSector.MID_LEFT)
			
			_add_timeline_event(2.0, GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc", SpawnSector.FAR_LEFT, EngagementSector.MID_LEFT, FormationType.SOLO, 1)
			_add_timeline_event(5.0, GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc_Mirror", SpawnSector.FAR_RIGHT, EngagementSector.MID_RIGHT, FormationType.SOLO, 1)
			
		1: # Wave 1B (Teach RAIDER - GREEN): 2 STINGERs + Crossing RAIDER corridors (3-4 concurrent)
			_setup_wave_requirements(4, 2, GreyboxTarget.Archetype.STINGER, "stinger_strafe", SpawnSector.FAR_TOP, EngagementSector.MID_TOP, 2, 2.5)
			_spawn_enemy(Vector3(-5.0, 3.5, -35), GreyboxTarget.Archetype.STINGER, "stinger_strafe", 0.0, true, -120.0, Vector3(-8, 6, -120), "FAR_UL", "MID_T")
			_spawn_enemy(Vector3(5.0, 3.5, -35), GreyboxTarget.Archetype.STINGER, "stinger_strafe", 0.5, true, -120.0, Vector3(8, 6, -120), "FAR_UR", "MID_T")
			_add_pressure_template(GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc", SpawnSector.FAR_UPPER_LEFT, EngagementSector.MID_LEFT)
			_add_pressure_template(GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc_Mirror", SpawnSector.FAR_UPPER_RIGHT, EngagementSector.MID_RIGHT)
			
			_add_timeline_event(1.5, GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc", SpawnSector.FAR_UPPER_LEFT, EngagementSector.MID_LEFT, FormationType.SOLO, 1)
			_add_timeline_event(3.8, GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc_Mirror", SpawnSector.FAR_UPPER_RIGHT, EngagementSector.MID_RIGHT, FormationType.SOLO, 1)
			_add_timeline_event(6.5, GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc", SpawnSector.FAR_UPPER_LEFT, EngagementSector.MID_LEFT, FormationType.LINE_H, 2)
			_add_timeline_event(9.5, GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc_Mirror", SpawnSector.FAR_UPPER_RIGHT, EngagementSector.MID_RIGHT, FormationType.SOLO, 1)
			
		2: # Wave 1C (Escalate STINGER movement): STINGERs at MID_LEFT and MID_RIGHT | Multi-RAIDER sweeps
			_setup_wave_requirements(5, 2, GreyboxTarget.Archetype.STINGER, "stinger_diagonal", SpawnSector.FAR_RIGHT, EngagementSector.MID_RIGHT, 2, 2.4)
			_spawn_enemy(Vector3(-7.0, -1.5, -45), GreyboxTarget.Archetype.STINGER, "stinger_diagonal", 0.0, true, -120.0, Vector3(-11, -3, -120), "FAR_L", "MID_L")
			_spawn_enemy(Vector3(7.0, -1.5, -45), GreyboxTarget.Archetype.STINGER, "stinger_diagonal", 3.14, true, -120.0, Vector3(11, -3, -120), "FAR_R", "MID_R")
			_add_pressure_template(GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc", SpawnSector.FAR_LEFT, EngagementSector.MID_LEFT)
			_add_pressure_template(GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc_Mirror", SpawnSector.FAR_RIGHT, EngagementSector.MID_RIGHT)
			
			_add_timeline_event(1.2, GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc", SpawnSector.FAR_LEFT, EngagementSector.MID_LEFT, FormationType.SOLO, 1)
			_add_timeline_event(3.5, GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc_Mirror", SpawnSector.FAR_RIGHT, EngagementSector.MID_RIGHT, FormationType.LINE_H, 2)
			_add_timeline_event(6.0, GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc", SpawnSector.FAR_LEFT, EngagementSector.MID_LEFT, FormationType.LINE_H, 2)
			_add_timeline_event(9.0, GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc_Mirror", SpawnSector.FAR_RIGHT, EngagementSector.MID_RIGHT, FormationType.LINE_H, 2)
			
		3: # Wave 1D (Teach RAMMER - ORANGE): STINGER anchors + Interleaved RAMMER Hunt & RAIDER crosses
			_setup_wave_requirements(5, 2, GreyboxTarget.Archetype.STINGER, "stinger_strafe", SpawnSector.FAR_CENTER, EngagementSector.MID_CENTER, 2, 2.2)
			_spawn_enemy(Vector3(-6.5, 3.0, -35), GreyboxTarget.Archetype.STINGER, "stinger_strafe", 0.0, true, -120.0, Vector3(-10, 4.5, -120), "FAR_L", "MID_L")
			_spawn_enemy(Vector3(6.5, 3.0, -35), GreyboxTarget.Archetype.STINGER, "stinger_strafe", 0.5, true, -120.0, Vector3(10, 4.5, -120), "FAR_R", "MID_R")
			_add_pressure_template(GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc", SpawnSector.FAR_LEFT, EngagementSector.MID_LEFT)
			_add_pressure_template(GreyboxTarget.Archetype.RAMMER, "RammerPath_Dive", SpawnSector.FAR_TOP, EngagementSector.MID_TOP)
			
			_add_timeline_event(1.2, GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc", SpawnSector.FAR_LEFT, EngagementSector.MID_LEFT, FormationType.SOLO, 1)
			_add_timeline_event(3.2, GreyboxTarget.Archetype.RAMMER, "RammerPath_Dive", SpawnSector.FAR_TOP, EngagementSector.MID_TOP, FormationType.SOLO, 1)
			_add_timeline_event(5.5, GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc_Mirror", SpawnSector.FAR_RIGHT, EngagementSector.MID_RIGHT, FormationType.LINE_H, 2)
			_add_timeline_event(8.0, GreyboxTarget.Archetype.RAMMER, "RammerPath_Dive", SpawnSector.FAR_UPPER_LEFT, EngagementSector.MID_LEFT, FormationType.SOLO, 1)
			_add_timeline_event(10.5, GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc", SpawnSector.FAR_LEFT, EngagementSector.MID_LEFT, FormationType.SOLO, 1)
			_add_timeline_event(10.5, GreyboxTarget.Archetype.RAMMER, "RammerPath_Dive", SpawnSector.FAR_UPPER_RIGHT, EngagementSector.MID_RIGHT, FormationType.SOLO, 1)

func _spawn_stage_2_wave(w: int) -> void:
	match w:
		0: # Wave 2A (Introduce WEAVER - PURPLE): STINGER at MID_LEFT + WEAVER orbiting MID_RIGHT (4 concurrent)
			_setup_wave_requirements(5, 2, GreyboxTarget.Archetype.WEAVER, "weaver_orbit", SpawnSector.FAR_RIGHT, EngagementSector.MID_RIGHT, 3, 2.0)
			_spawn_enemy(Vector3(-7.5, 3.0, -35), GreyboxTarget.Archetype.STINGER, "stinger_strafe", 0.0, true, -120.0, Vector3(-12, 4.5, -120), "FAR_L", "MID_L")
			_spawn_enemy(Vector3(6.5, 0.0, -42), GreyboxTarget.Archetype.WEAVER, "weaver_orbit", 0.0, true, -120.0, Vector3(10, 0, -120), "FAR_R", "MID_R")
			_add_pressure_template(GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc", SpawnSector.FAR_UPPER_LEFT, EngagementSector.MID_LEFT)
			_add_pressure_template(GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc_Mirror", SpawnSector.FAR_UPPER_RIGHT, EngagementSector.MID_RIGHT)
			
			_add_timeline_event(1.2, GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc", SpawnSector.FAR_UPPER_LEFT, EngagementSector.MID_LEFT, FormationType.SOLO, 1)
			_add_timeline_event(3.2, GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc_Mirror", SpawnSector.FAR_UPPER_RIGHT, EngagementSector.MID_RIGHT, FormationType.LINE_H, 2)
			_add_timeline_event(6.0, GreyboxTarget.Archetype.RAMMER, "RammerPath_Dive", SpawnSector.FAR_TOP, EngagementSector.MID_TOP, FormationType.SOLO, 1)
			_add_timeline_event(8.5, GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc", SpawnSector.FAR_LEFT, EngagementSector.MID_LEFT, FormationType.LINE_H, 2)
			_add_timeline_event(11.5, GreyboxTarget.Archetype.RAMMER, "RammerPath_Dive", SpawnSector.FAR_UPPER_RIGHT, EngagementSector.MID_RIGHT, FormationType.SOLO, 1)
			
		1: # Wave 2B (WEAVER + Fast RAIDER passes): STINGER + WEAVER + Continuous Crossing RAIDERs (4-5 concurrent)
			_setup_wave_requirements(5, 2, GreyboxTarget.Archetype.WEAVER, "weaver_orbit_wide", SpawnSector.FAR_TOP, EngagementSector.MID_TOP, 3, 1.8)
			_spawn_enemy(Vector3(-6.5, 3.0, -35), GreyboxTarget.Archetype.STINGER, "stinger_strafe", 0.0, true, -120.0, Vector3(-10, 4, -120), "FAR_L", "MID_L")
			_spawn_enemy(Vector3(0, 3.5, -40), GreyboxTarget.Archetype.WEAVER, "weaver_orbit_wide", 0.0, true, -120.0, Vector3(0, 6, -120), "FAR_T", "MID_T")
			_add_pressure_template(GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc", SpawnSector.FAR_UPPER_LEFT, EngagementSector.MID_LEFT)
			_add_pressure_template(GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc_Mirror", SpawnSector.FAR_LOWER_RIGHT, EngagementSector.MID_RIGHT)
			
			_add_timeline_event(1.0, GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc", SpawnSector.FAR_UPPER_LEFT, EngagementSector.MID_LEFT, FormationType.SOLO, 1)
			_add_timeline_event(2.8, GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc_Mirror", SpawnSector.FAR_LOWER_RIGHT, EngagementSector.MID_RIGHT, FormationType.SOLO, 1)
			_add_timeline_event(5.0, GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc", SpawnSector.FAR_RIGHT, EngagementSector.MID_RIGHT, FormationType.LINE_H, 2)
			_add_timeline_event(7.5, GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc_Mirror", SpawnSector.FAR_LEFT, EngagementSector.MID_LEFT, FormationType.LINE_H, 2)
			_add_timeline_event(10.0, GreyboxTarget.Archetype.RAMMER, "RammerPath_Dive", SpawnSector.FAR_TOP, EngagementSector.MID_TOP, FormationType.SOLO, 1)
			_add_timeline_event(12.5, GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc", SpawnSector.FAR_UPPER_LEFT, EngagementSector.MID_LEFT, FormationType.LINE_H, 2)
			
		2: # Wave 2C (WEAVER + RAMMER collision threat): STINGER + WEAVER + Dynamic RAMMER dives
			_setup_wave_requirements(6, 2, GreyboxTarget.Archetype.WEAVER, "weaver_orbit", SpawnSector.FAR_RIGHT, EngagementSector.MID_RIGHT, 3, 1.8)
			_spawn_enemy(Vector3(-6.5, 2.0, -35), GreyboxTarget.Archetype.STINGER, "stinger_strafe", 0.0, true, -120.0, Vector3(-10, 4, -120), "FAR_L", "MID_L")
			_spawn_enemy(Vector3(6.5, 0.0, -42), GreyboxTarget.Archetype.WEAVER, "weaver_orbit", 1.5, true, -120.0, Vector3(10, -2, -120), "FAR_R", "MID_R")
			_add_pressure_template(GreyboxTarget.Archetype.RAMMER, "RammerPath_Dive", SpawnSector.FAR_TOP, EngagementSector.MID_TOP)
			_add_pressure_template(GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc", SpawnSector.FAR_LEFT, EngagementSector.MID_LEFT)
			
			_add_timeline_event(1.0, GreyboxTarget.Archetype.RAMMER, "RammerPath_Dive", SpawnSector.FAR_UPPER_LEFT, EngagementSector.MID_LEFT, FormationType.SOLO, 1)
			_add_timeline_event(2.8, GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc", SpawnSector.FAR_RIGHT, EngagementSector.MID_RIGHT, FormationType.LINE_H, 2)
			_add_timeline_event(5.0, GreyboxTarget.Archetype.RAMMER, "RammerPath_Dive", SpawnSector.FAR_TOP, EngagementSector.MID_TOP, FormationType.SOLO, 1)
			_add_timeline_event(7.2, GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc_Mirror", SpawnSector.FAR_LEFT, EngagementSector.MID_LEFT, FormationType.LINE_H, 2)
			_add_timeline_event(9.5, GreyboxTarget.Archetype.RAMMER, "RammerPath_Dive", SpawnSector.FAR_UPPER_RIGHT, EngagementSector.MID_RIGHT, FormationType.LINE_H, 2)
			_add_timeline_event(12.0, GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc", SpawnSector.FAR_RIGHT, EngagementSector.MID_RIGHT, FormationType.SOLO, 1)
			_add_timeline_event(12.0, GreyboxTarget.Archetype.RAMMER, "RammerPath_Dive", SpawnSector.FAR_TOP, EngagementSector.MID_TOP, FormationType.SOLO, 1)
			
		3: # Wave 2D (Stage 2 Climax): 3 Persistent Anchors (2 STINGERs + 1 WEAVER) + Flank flows (5 concurrent)
			_setup_wave_requirements(7, 3, GreyboxTarget.Archetype.WEAVER, "weaver_orbit_wide", SpawnSector.FAR_BOTTOM, EngagementSector.MID_BOTTOM, 3, 1.6)
			_spawn_enemy(Vector3(-7.0, 3.5, -35), GreyboxTarget.Archetype.STINGER, "stinger_diagonal", 0.0, true, -120.0, Vector3(-10, 5, -120), "FAR_UL", "MID_T")
			_spawn_enemy(Vector3(7.0, 3.5, -35), GreyboxTarget.Archetype.STINGER, "stinger_diagonal", 3.14, true, -120.0, Vector3(10, 5, -120), "FAR_UR", "MID_T")
			_spawn_enemy(Vector3(0.0, -2.5, -42), GreyboxTarget.Archetype.WEAVER, "weaver_orbit_wide", 0.0, true, -120.0, Vector3(0, -4, -120), "FAR_LR", "MID_B")
			_add_pressure_template(GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc", SpawnSector.FAR_LEFT, EngagementSector.MID_LEFT)
			_add_pressure_template(GreyboxTarget.Archetype.RAMMER, "RammerPath_Dive", SpawnSector.FAR_TOP, EngagementSector.MID_TOP)
			
			_add_timeline_event(1.0, GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc", SpawnSector.FAR_LEFT, EngagementSector.MID_LEFT, FormationType.SOLO, 1)
			_add_timeline_event(2.6, GreyboxTarget.Archetype.RAMMER, "RammerPath_Dive", SpawnSector.FAR_UPPER_RIGHT, EngagementSector.MID_RIGHT, FormationType.SOLO, 1)
			_add_timeline_event(4.8, GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc_Mirror", SpawnSector.FAR_RIGHT, EngagementSector.MID_RIGHT, FormationType.LINE_H, 2)
			_add_timeline_event(7.0, GreyboxTarget.Archetype.RAMMER, "RammerPath_Dive", SpawnSector.FAR_TOP, EngagementSector.MID_TOP, FormationType.SOLO, 1)
			_add_timeline_event(9.5, GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc", SpawnSector.FAR_LEFT, EngagementSector.MID_LEFT, FormationType.LINE_H, 2)
			_add_timeline_event(12.0, GreyboxTarget.Archetype.RAMMER, "RammerPath_Dive", SpawnSector.FAR_UPPER_LEFT, EngagementSector.MID_LEFT, FormationType.LINE_H, 2)

func _spawn_stage_3_wave(w: int) -> void:
	match w:
		0: # Wave 3A (Introduce INTERCEPTOR - BLUE): 2 STINGERs + Rapid Crossing INTERCEPTORs (5 concurrent)
			_setup_wave_requirements(6, 2, GreyboxTarget.Archetype.STINGER, "stinger_diagonal", SpawnSector.FAR_LEFT, EngagementSector.MID_LEFT, 3, 1.6)
			_spawn_enemy(Vector3(-7.5, 2.5, -35), GreyboxTarget.Archetype.STINGER, "stinger_diagonal", 0.0, true, -120.0, Vector3(-12, 4, -120), "FAR_L", "MID_L")
			_spawn_enemy(Vector3(7.5, 2.5, -35), GreyboxTarget.Archetype.STINGER, "stinger_diagonal", 0.5, true, -120.0, Vector3(12, 4, -120), "FAR_R", "MID_R")
			_add_pressure_template(GreyboxTarget.Archetype.INTERCEPTOR, "InterceptorPath_Cross", SpawnSector.FAR_RIGHT, EngagementSector.MID_RIGHT)
			_add_pressure_template(GreyboxTarget.Archetype.INTERCEPTOR, "InterceptorPath_Cross_Mirror", SpawnSector.FAR_LEFT, EngagementSector.MID_LEFT)
			
			_add_timeline_event(1.0, GreyboxTarget.Archetype.INTERCEPTOR, "InterceptorPath_Cross", SpawnSector.FAR_RIGHT, EngagementSector.MID_RIGHT, FormationType.SOLO, 1)
			_add_timeline_event(2.6, GreyboxTarget.Archetype.INTERCEPTOR, "InterceptorPath_Cross_Mirror", SpawnSector.FAR_LEFT, EngagementSector.MID_LEFT, FormationType.SOLO, 1)
			_add_timeline_event(4.8, GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc", SpawnSector.FAR_LEFT, EngagementSector.MID_LEFT, FormationType.SOLO, 1)
			_add_timeline_event(4.8, GreyboxTarget.Archetype.INTERCEPTOR, "InterceptorPath_Cross", SpawnSector.FAR_UPPER_RIGHT, EngagementSector.MID_RIGHT, FormationType.SOLO, 1)
			_add_timeline_event(7.5, GreyboxTarget.Archetype.INTERCEPTOR, "InterceptorPath_Cross_Mirror", SpawnSector.FAR_LEFT, EngagementSector.MID_LEFT, FormationType.LINE_H, 2)
			_add_timeline_event(10.5, GreyboxTarget.Archetype.RAMMER, "RammerPath_Dive", SpawnSector.FAR_TOP, EngagementSector.MID_TOP, FormationType.SOLO, 1)
			_add_timeline_event(10.5, GreyboxTarget.Archetype.INTERCEPTOR, "InterceptorPath_Cross", SpawnSector.FAR_RIGHT, EngagementSector.MID_RIGHT, FormationType.SOLO, 1)
			
		1: # Wave 3B (INTERCEPTOR + RAIDER crossing pressure): 2 STINGERs + Crossing Corridors (5-6 concurrent)
			_setup_wave_requirements(6, 2, GreyboxTarget.Archetype.STINGER, "stinger_strafe", SpawnSector.FAR_CENTER, EngagementSector.MID_CENTER, 4, 1.5)
			_spawn_enemy(Vector3(-6.5, 3.0, -35), GreyboxTarget.Archetype.STINGER, "stinger_strafe", 0.0, true, -120.0, Vector3(-10, 4, -120), "FAR_L", "MID_L")
			_spawn_enemy(Vector3(6.5, 3.0, -35), GreyboxTarget.Archetype.STINGER, "stinger_strafe", 0.5, true, -120.0, Vector3(10, 4, -120), "FAR_R", "MID_R")
			_add_pressure_template(GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc", SpawnSector.FAR_UPPER_LEFT, EngagementSector.MID_LEFT)
			_add_pressure_template(GreyboxTarget.Archetype.INTERCEPTOR, "InterceptorPath_Cross", SpawnSector.FAR_UPPER_RIGHT, EngagementSector.MID_RIGHT)
			
			_add_timeline_event(1.0, GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc", SpawnSector.FAR_UPPER_LEFT, EngagementSector.MID_LEFT, FormationType.SOLO, 1)
			_add_timeline_event(2.2, GreyboxTarget.Archetype.INTERCEPTOR, "InterceptorPath_Cross", SpawnSector.FAR_UPPER_RIGHT, EngagementSector.MID_RIGHT, FormationType.SOLO, 1)
			_add_timeline_event(4.2, GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc_Mirror", SpawnSector.FAR_RIGHT, EngagementSector.MID_RIGHT, FormationType.SOLO, 1)
			_add_timeline_event(4.2, GreyboxTarget.Archetype.INTERCEPTOR, "InterceptorPath_Cross_Mirror", SpawnSector.FAR_LEFT, EngagementSector.MID_LEFT, FormationType.SOLO, 1)
			_add_timeline_event(6.8, GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc", SpawnSector.FAR_LEFT, EngagementSector.MID_LEFT, FormationType.LINE_H, 2)
			_add_timeline_event(9.2, GreyboxTarget.Archetype.INTERCEPTOR, "InterceptorPath_Cross", SpawnSector.FAR_RIGHT, EngagementSector.MID_RIGHT, FormationType.LINE_H, 2)
			_add_timeline_event(12.0, GreyboxTarget.Archetype.RAMMER, "RammerPath_Dive", SpawnSector.FAR_TOP, EngagementSector.MID_TOP, FormationType.SOLO, 1)
			_add_timeline_event(12.0, GreyboxTarget.Archetype.INTERCEPTOR, "InterceptorPath_Cross_Mirror", SpawnSector.FAR_LEFT, EngagementSector.MID_LEFT, FormationType.SOLO, 1)
			
		2: # Wave 3C (INTERCEPTOR + RAMMER + WEAVER): 3 Persistent Anchors (2 STINGERs + 1 WEAVER) + Multi-angle threats
			_setup_wave_requirements(7, 3, GreyboxTarget.Archetype.WEAVER, "weaver_orbit_wide", SpawnSector.FAR_RIGHT, EngagementSector.MID_RIGHT, 4, 1.4)
			_spawn_enemy(Vector3(-6.5, 2.5, -35), GreyboxTarget.Archetype.STINGER, "stinger_diagonal", 0.0, true, -120.0, Vector3(-9, 3, -120), "FAR_L", "MID_L")
			_spawn_enemy(Vector3(6.5, 2.5, -35), GreyboxTarget.Archetype.STINGER, "stinger_diagonal", 3.14, true, -120.0, Vector3(9, 3, -120), "FAR_R", "MID_R")
			_spawn_enemy(Vector3(0.0, -1.0, -42), GreyboxTarget.Archetype.WEAVER, "weaver_orbit_wide", 0.0, true, -120.0, Vector3(0, 0, -120), "FAR_T", "MID_C")
			_add_pressure_template(GreyboxTarget.Archetype.RAMMER, "RammerPath_Dive", SpawnSector.FAR_TOP, EngagementSector.MID_TOP)
			_add_pressure_template(GreyboxTarget.Archetype.INTERCEPTOR, "InterceptorPath_Cross", SpawnSector.FAR_RIGHT, EngagementSector.MID_RIGHT)
			
			_add_timeline_event(1.0, GreyboxTarget.Archetype.RAMMER, "RammerPath_Dive", SpawnSector.FAR_TOP, EngagementSector.MID_TOP, FormationType.SOLO, 1)
			_add_timeline_event(2.4, GreyboxTarget.Archetype.INTERCEPTOR, "InterceptorPath_Cross", SpawnSector.FAR_RIGHT, EngagementSector.MID_RIGHT, FormationType.SOLO, 1)
			_add_timeline_event(4.5, GreyboxTarget.Archetype.RAMMER, "RammerPath_Dive", SpawnSector.FAR_UPPER_LEFT, EngagementSector.MID_LEFT, FormationType.SOLO, 1)
			_add_timeline_event(4.5, GreyboxTarget.Archetype.INTERCEPTOR, "InterceptorPath_Cross_Mirror", SpawnSector.FAR_LEFT, EngagementSector.MID_LEFT, FormationType.SOLO, 1)
			_add_timeline_event(7.0, GreyboxTarget.Archetype.INTERCEPTOR, "InterceptorPath_Cross", SpawnSector.FAR_RIGHT, EngagementSector.MID_RIGHT, FormationType.LINE_H, 2)
			_add_timeline_event(9.5, GreyboxTarget.Archetype.RAMMER, "RammerPath_Dive", SpawnSector.FAR_TOP, EngagementSector.MID_TOP, FormationType.LINE_H, 2)
			_add_timeline_event(12.0, GreyboxTarget.Archetype.INTERCEPTOR, "InterceptorPath_Cross_Mirror", SpawnSector.FAR_LEFT, EngagementSector.MID_LEFT, FormationType.SOLO, 1)
			_add_timeline_event(12.0, GreyboxTarget.Archetype.RAMMER, "RammerPath_Dive", SpawnSector.FAR_UPPER_RIGHT, EngagementSector.MID_RIGHT, FormationType.SOLO, 1)
			
		3: # Wave 3D (Grand Climax): 3 Persistent Anchors (2 STINGERs + 1 WEAVER) + Full directional assault (5-6 concurrent)
			_setup_wave_requirements(8, 3, GreyboxTarget.Archetype.WEAVER, "weaver_orbit_wide", SpawnSector.FAR_RIGHT, EngagementSector.MID_RIGHT, 4, 1.3)
			_spawn_enemy(Vector3(-7.5, 3.0, -35), GreyboxTarget.Archetype.STINGER, "stinger_diagonal", 0.0, true, -120.0, Vector3(-12, 4, -120), "FAR_L", "MID_L")
			_spawn_enemy(Vector3(7.5, 3.0, -35), GreyboxTarget.Archetype.STINGER, "stinger_diagonal", 3.14, true, -120.0, Vector3(12, 4, -120), "FAR_R", "MID_R")
			_spawn_enemy(Vector3(0.0, -2.0, -42), GreyboxTarget.Archetype.WEAVER, "weaver_orbit_wide", 0.0, true, -120.0, Vector3(0, 2, -120), "FAR_T", "MID_B")
			_add_pressure_template(GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc", SpawnSector.FAR_LEFT, EngagementSector.MID_LEFT)
			_add_pressure_template(GreyboxTarget.Archetype.RAMMER, "RammerPath_Dive", SpawnSector.FAR_TOP, EngagementSector.MID_TOP)
			_add_pressure_template(GreyboxTarget.Archetype.INTERCEPTOR, "InterceptorPath_Cross", SpawnSector.FAR_RIGHT, EngagementSector.MID_RIGHT)
			
			_add_timeline_event(1.0, GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc", SpawnSector.FAR_LEFT, EngagementSector.MID_LEFT, FormationType.SOLO, 1)
			_add_timeline_event(1.0, GreyboxTarget.Archetype.INTERCEPTOR, "InterceptorPath_Cross", SpawnSector.FAR_RIGHT, EngagementSector.MID_RIGHT, FormationType.SOLO, 1)
			_add_timeline_event(2.8, GreyboxTarget.Archetype.RAMMER, "RammerPath_Dive", SpawnSector.FAR_UPPER_RIGHT, EngagementSector.MID_RIGHT, FormationType.SOLO, 1)
			_add_timeline_event(4.8, GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc_Mirror", SpawnSector.FAR_RIGHT, EngagementSector.MID_RIGHT, FormationType.LINE_H, 2)
			_add_timeline_event(4.8, GreyboxTarget.Archetype.INTERCEPTOR, "InterceptorPath_Cross_Mirror", SpawnSector.FAR_LEFT, EngagementSector.MID_LEFT, FormationType.SOLO, 1)
			_add_timeline_event(7.2, GreyboxTarget.Archetype.RAMMER, "RammerPath_Dive", SpawnSector.FAR_TOP, EngagementSector.MID_TOP, FormationType.LINE_H, 2)
			_add_timeline_event(9.8, GreyboxTarget.Archetype.INTERCEPTOR, "InterceptorPath_Cross", SpawnSector.FAR_RIGHT, EngagementSector.MID_RIGHT, FormationType.LINE_H, 2)
			_add_timeline_event(9.8, GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc", SpawnSector.FAR_LEFT, EngagementSector.MID_LEFT, FormationType.SOLO, 1)
			_add_timeline_event(12.5, GreyboxTarget.Archetype.RAMMER, "RammerPath_Dive", SpawnSector.FAR_UPPER_LEFT, EngagementSector.MID_LEFT, FormationType.LINE_H, 2)
			_add_timeline_event(12.5, GreyboxTarget.Archetype.INTERCEPTOR, "InterceptorPath_Cross_Mirror", SpawnSector.FAR_LEFT, EngagementSector.MID_LEFT, FormationType.SOLO, 1)
			_add_timeline_event(15.0, GreyboxTarget.Archetype.RAIDER, "RaiderPath_Arc_Mirror", SpawnSector.FAR_RIGHT, EngagementSector.MID_RIGHT, FormationType.LINE_H, 2)
			_add_timeline_event(15.0, GreyboxTarget.Archetype.INTERCEPTOR, "InterceptorPath_Cross", SpawnSector.FAR_RIGHT, EngagementSector.MID_RIGHT, FormationType.LINE_H, 2)

func _setup_wave_requirements(req_quota: int, active_slots: int, main_arch: GreyboxTarget.Archetype, main_pattern: String, spawn_sec: SpawnSector, engage_sec: EngagementSector, max_pressure: int, pressure_interval: float) -> void:
	required_targets_total = req_quota
	required_targets_remaining = req_quota
	active_required_slots = active_slots
	required_archetype = main_arch
	required_pattern_id = main_pattern
	required_spawn_sector = spawn_sec
	required_engagement_sector = engage_sec
	max_active_pressure = max_pressure
	pressure_spawn_interval = pressure_interval

func _add_pressure_template(arch: GreyboxTarget.Archetype, pattern_p_id: String, s_sec: SpawnSector, e_sec: EngagementSector) -> void:
	pressure_templates.append({
		"arch": arch,
		"pattern_id": pattern_p_id,
		"spawn_sector": s_sec,
		"engagement_sector": e_sec
	})

func _count_active_required_targets() -> int:
	var count = 0
	for child in targets_root.get_children():
		if child is GreyboxTarget and child.is_required_target and not child.is_queued_for_deletion():
			count += 1
	return count

func _count_all_active_combat_targets() -> int:
	var count = 0
	for child in targets_root.get_children():
		if child is GreyboxTarget and not child.is_queued_for_deletion():
			count += 1
	return count

# =========================================================================
# CUT 6I: STINGER REPLENISHMENT & EDGE CAMP COUNTERPLAY
# =========================================================================

func _has_meaningful_non_stinger_combat() -> bool:
	if required_targets_remaining > 0 and required_archetype != GreyboxTarget.Archetype.STINGER:
		return true
	if not targets_root:
		return false
	for child in targets_root.get_children():
		if child is GreyboxTarget and not child.is_queued_for_deletion():
			if child.archetype != GreyboxTarget.Archetype.STINGER:
				return true
	return false

func _count_active_stingers() -> int:
	var count = 0
	if not targets_root:
		return 0
	for child in targets_root.get_children():
		if child is GreyboxTarget and not child.is_queued_for_deletion():
			if child.archetype == GreyboxTarget.Archetype.STINGER:
				count += 1
	return count


func _process_stinger_replenishment(delta: float) -> void:
	if is_wave_intermission or is_path_test_mode:
		is_stinger_replenish_pending = false
		stinger_replenish_timer = 0.0
		return
	
	# Critical Termination Rule: Stop scheduling and cancel pending replenishment when no non-STINGER combat remains
	if not _has_meaningful_non_stinger_combat():
		is_stinger_replenish_pending = false
		stinger_replenish_timer = 0.0
		return
	
	var active_stingers = _count_active_stingers()
	if active_stingers < desired_stinger_baseline:
		if not is_stinger_replenish_pending:
			is_stinger_replenish_pending = true
			stinger_replenish_timer = randf_range(0.6, 1.8) # Bounded random interval
		else:
			stinger_replenish_timer -= delta
			if stinger_replenish_timer <= 0.0:
				is_stinger_replenish_pending = false
				if _count_active_stingers() < desired_stinger_baseline and _has_meaningful_non_stinger_combat():
					_spawn_replenishment_stinger()
	else:
		is_stinger_replenish_pending = false
		stinger_replenish_timer = 0.0

func _spawn_replenishment_stinger() -> void:
	var safe_spawn_sectors = [
		SpawnSector.FAR_LEFT,
		SpawnSector.FAR_RIGHT,
		SpawnSector.FAR_TOP,
		SpawnSector.FAR_UPPER_LEFT,
		SpawnSector.FAR_UPPER_RIGHT
	]
	var safe_engage_sectors = [
		EngagementSector.MID_LEFT,
		EngagementSector.MID_RIGHT,
		EngagementSector.MID_TOP,
		EngagementSector.MID_CENTER
	]
	
	var s_sec = safe_spawn_sectors.pick_random()
	var e_sec = safe_engage_sectors.pick_random()
	var pattern = "stinger_strafe" if randf() < 0.5 else "stinger_diagonal"
	var base_far_pt = _resolve_spawn_sector_pos(s_sec)
	var base_combat_pt = _clamp_safe_combat_depth_point(_resolve_engagement_sector_pos(e_sec, GreyboxTarget.Archetype.STINGER))
	var s_name = _get_spawn_sector_name(s_sec)
	var e_name = _get_engagement_sector_name(e_sec)
	var natural_curve_dir = 1.0 if base_far_pt.x < 0 else -1.0
	
	var jitter = Vector3(randf_range(-1.5, 1.5), randf_range(-0.8, 0.8), 0.0)
	var final_spawn = _clamp_safe_spawn_point(base_far_pt + jitter)
	var final_combat = _clamp_safe_combat_depth_point(base_combat_pt + jitter)
	
	_spawn_enemy(final_combat, GreyboxTarget.Archetype.STINGER, pattern, randf() * TAU, false, -120.0, final_spawn, s_name, e_name, natural_curve_dir)

func _process_edge_camp_detection(delta: float) -> void:
	if not player:
		return
	
	var px = player.global_position.x
	var py = player.global_position.y
	
	# Outer 18% of movement envelope (bounds_x = 13.5, bounds_y = 7.2)
	var in_left = px <= -11.0
	var in_right = px >= 11.0
	var in_top = py >= 5.9
	var in_bottom = py <= -5.9
	
	if in_left or in_right or in_top or in_bottom:
		edge_camp_timer += delta
		if edge_camp_timer >= 1.2: # 1.2s dwell threshold
			is_edge_camping = true
			if in_left:
				edge_camp_region = "LEFT"
			elif in_right:
				edge_camp_region = "RIGHT"
			elif in_top:
				edge_camp_region = "TOP"
			elif in_bottom:
				edge_camp_region = "BOTTOM"
	elif absf(px) < 10.0 and absf(py) < 5.2: # Reset hysteresis band (inner 75%)
		edge_camp_timer = 0.0
		is_edge_camping = false
		edge_camp_region = "NONE"

func _on_enemy_destroyed(enemy: GreyboxTarget) -> void:
	if tutorial_active:
		_on_tutorial_target_destroyed(enemy)
		return # tutorial kills never touch score/kills/wave quota
	if _run_finalized or _death_sequence_active:
		return # run already finalized (death/completion) -- no further score/wave bookkeeping
	total_kills += 1
	current_score += ENEMY_POINT_VALUES.get(enemy.archetype, 0)

	if enemy.is_required_target:
		required_targets_remaining -= 1
		if required_targets_remaining <= 0:
			required_targets_remaining = 0
			_on_wave_requirements_completed()
		else:
			# Replenish required target slot from varied safe sector if quota remains
			if _count_active_required_targets() - 1 < active_required_slots:
				var s_sec = required_spawn_sector if randf() < 0.5 else SpawnSector.FAR_TOP
				var e_sec = required_engagement_sector if randf() < 0.5 else EngagementSector.MID_CENTER
				var spawn_pt = _resolve_spawn_sector_pos(s_sec)
				var combat_pt = _clamp_safe_combat_depth_point(_resolve_engagement_sector_pos(e_sec, required_archetype))
				var s_name = _get_spawn_sector_name(s_sec)
				var e_name = _get_engagement_sector_name(e_sec)
				_spawn_enemy(combat_pt, required_archetype, required_pattern_id, randf() * TAU, true, -120.0, spawn_pt, s_name, e_name)
	
	# CUT 6I: Cancel pending STINGER replenishment immediately if no non-STINGER combat remains
	if not _has_meaningful_non_stinger_combat():
		is_stinger_replenish_pending = false
		stinger_replenish_timer = 0.0
	
	# If in cleanup phase, check if all active combat targets are cleared
	if is_wave_cleanup_phase:
		if _count_all_active_combat_targets() - 1 <= 0:
			_check_and_trigger_wave_completion()

func _on_enemy_escaped(_enemy: GreyboxTarget) -> void:
	if tutorial_active:
		return # tutorial targets never escape/count against real wave bookkeeping
	if _run_finalized or _death_sequence_active:
		return # run already finalized (death/completion) -- no further wave bookkeeping
	total_escapes += 1
	# Escaped pressure enemies NEVER contribute to kills or Wave progress
	# CUT 6I: Cancel pending STINGER replenishment immediately if no non-STINGER combat remains
	if not _has_meaningful_non_stinger_combat():
		is_stinger_replenish_pending = false
		stinger_replenish_timer = 0.0
	
	# If in cleanup phase, an escaping transient target brings us closer to wave clear
	if is_wave_cleanup_phase:
		if _count_all_active_combat_targets() - 1 <= 0:
			_check_and_trigger_wave_completion()

func _on_wave_requirements_completed() -> void:
	# All required targets killed by player! Enter Wave Cleanup Phase
	is_wave_cleanup_phase = true
	wave_timeline.clear()
	pressure_templates.clear()
	
	# If no combat targets are left on field, complete wave immediately; otherwise wait for player cleanup / escapes
	if _count_all_active_combat_targets() - 1 <= 0:
		_check_and_trigger_wave_completion()
	else:
		_show_banner("OBJECTIVE CLEAR >>> CLEANUP REMAINING FORCES", Color(0.4, 2.5, 1.0), 2.0)

func register_destruction_burst(burst: Node) -> void:
	if burst and not active_destruction_bursts.has(burst):
		active_destruction_bursts.append(burst)
		if burst.has_signal("burst_completed"):
			burst.connect("burst_completed", _on_destruction_burst_completed)
		burst.tree_exited.connect(_cleanup_invalid_destruction_bursts)

func _on_destruction_burst_completed(burst: Node) -> void:
	active_destruction_bursts.erase(burst)
	_cleanup_invalid_destruction_bursts()
	if is_waiting_for_presentation_gate:
		if active_destruction_bursts.is_empty():
			_proceed_to_wave_completion()

func _cleanup_invalid_destruction_bursts() -> void:
	var valid_bursts: Array[Node] = []
	for b in active_destruction_bursts:
		if is_instance_valid(b) and not b.is_queued_for_deletion():
			valid_bursts.append(b)
	active_destruction_bursts = valid_bursts
	if is_waiting_for_presentation_gate and active_destruction_bursts.is_empty():
		_proceed_to_wave_completion()

func _check_and_trigger_wave_completion() -> void:
	if is_wave_intermission or is_waiting_for_presentation_gate:
		return
	is_gameplay_wave_completed = true
	_cleanup_invalid_destruction_bursts()
	if active_destruction_bursts.is_empty():
		_proceed_to_wave_completion()
	else:
		is_waiting_for_presentation_gate = true
		presentation_gate_safety_timer = PRESENTATION_GATE_SAFETY_TIMEOUT

func _proceed_to_wave_completion() -> void:
	is_waiting_for_presentation_gate = false
	is_gameplay_wave_completed = false
	presentation_gate_safety_timer = 0.0
	_on_wave_completed()

func _count_active_pressure_targets() -> int:
	var count = 0
	for child in targets_root.get_children():
		if child is GreyboxTarget and not child.is_required_target and not child.is_queued_for_deletion():
			count += 1
	return count

func _process_authored_timeline_and_pressure(delta: float) -> void:
	if is_wave_intermission or is_waiting_for_presentation_gate:
		return
	
	# CUT 6E.2: Continuous loop for Path3D test mode
	if is_path_test_mode:
		pressure_spawn_cooldown -= delta
		if pressure_spawn_cooldown <= 0.0:
			pressure_spawn_cooldown = 4.0
			if _count_active_pressure_targets() < isolated_path_test_count + 1:
				_spawn_path_squad(isolated_path_test_arch, isolated_path_test_route, isolated_path_test_spd, isolated_path_test_count)
		return
	
	if required_targets_remaining <= 0:
		return
	
	wave_timer += delta
	
	# 1. Process authored timeline events sequentially
	while wave_timeline_idx < wave_timeline.size():
		var event = wave_timeline[wave_timeline_idx]
		if wave_timer >= event.time:
			wave_timeline_idx += 1
			if _count_active_pressure_targets() < max_active_pressure + 2:
				_spawn_squad(event.arch, event.pattern, event.spawn_sector, event.engagement_sector, event.formation, event.count, false)
		else:
			break
			
	# 2. Fallback bounded pressure loop (fires if timeline finished but required quota remains)
	if wave_timeline_idx >= wave_timeline.size() and max_active_pressure > 0 and not pressure_templates.is_empty():
		pressure_spawn_cooldown -= delta
		if pressure_spawn_cooldown <= 0.0:
			pressure_spawn_cooldown = pressure_spawn_interval
			if _count_active_pressure_targets() < max_active_pressure:
				var template = pressure_templates.pick_random()
				_spawn_squad(template.arch, template.pattern_id, template.spawn_sector, template.engagement_sector, FormationType.SOLO, 1, false)

func _process_stage_and_wave_flow(delta: float) -> void:
	if camera:
		camera.fov = lerpf(camera.fov, target_fov, 3.5 * delta)
	
	if is_waiting_for_presentation_gate:
		presentation_gate_safety_timer -= delta
		_cleanup_invalid_destruction_bursts()
		if presentation_gate_safety_timer <= 0.0 or active_destruction_bursts.is_empty():
			_proceed_to_wave_completion()
		return
	
	match current_stage:
		StageID.STAGE_1_DEEP_SPACE, StageID.STAGE_2_PLANETARY_APPROACH, StageID.STAGE_3_HYPERSPACE:
			if is_wave_intermission:
				wave_intermission_timer -= delta
				if wave_intermission_timer <= 0.0:
					_start_wave(current_wave_idx + 1)
			else:
				_process_authored_timeline_and_pressure(delta)
					
		StageID.HERO_MOMENT_1_DESTINATION_REVEAL:
			_process_hero_moment_1(delta)
					
		StageID.HERO_MOMENT_2_WARP_ENTRY:
			hero_moment_timer -= delta
			var hm2_t = hero_moment_2_duration - hero_moment_timer
			_process_hero_moment_2_warp_formation(hm2_t)
			_process_hero_moment_2_sam_choreography(hm2_t)
			if hero_moment_timer <= 0.0:
				_start_stage(StageID.STAGE_3_HYPERSPACE)
				
		StageID.STAGE_3_ARRIVAL_REVEAL:
			# CUT 3: HERO MOMENT 3 -- FORTRESS INTRO presentation.
			_process_hero_moment_3(delta)

func _process_hero_moment_1(delta: float) -> void:
	if not is_hero_moment_1_active:
		return
	
	hero_moment_1_elapsed += delta
	var t = hero_moment_1_elapsed
	var total_dur = maxf(hero_moment_1_duration, 0.001)
	var canon_pos = player.canonical_position if player else Vector3(0.0, -2.0, 0.0)
	
	# Phase 1: 0.0s -> 1.2s: SURGE & ACCELERATION
	if t < hm1_surge_time:
		var p = clampf(t / hm1_surge_time, 0.0, 1.0)
		var ease_p = ease(p, -1.8)
		
		# Star acceleration & FOV expansion
		if starfield:
			starfield.set_warp_speed(lerpf(38.0, 140.0, ease_p), 4.0)
			if starfield.sky_material:
				starfield.sky_material.set_shader_parameter("speed", lerpf(1.48, 3.2, ease_p))
				starfield.sky_material.set_shader_parameter("streak_length", lerpf(1.30, 3.0, ease_p))
		target_fov = lerpf(65.0, 74.0, ease_p)
		
		# Player hero surge: subtle forward thrust & slight lateral bank
		var surge_z = -1.2 * ease_p
		var sway_x = sin(ease_p * PI) * 1.5
		var bank_z = -sin(ease_p * PI) * deg_to_rad(8.0)
		if player:
			player.position = canon_pos + Vector3(sway_x, 0.0, surge_z)
			player.rotation = Vector3(deg_to_rad(-2.0 * ease_p), 0.0, bank_z)
		if camera:
			camera.position = Vector3(0.0, 0.0, 12.0).lerp(Vector3(0.0, 0.2, 11.5), ease_p)
			
	# Phase 2: 1.2s -> 2.4s: HYPERSPACE STREAK / ENERGY & NEBULA EMERGENCE
	elif t < hm1_streak_time:
		var streak_dur = maxf(hm1_streak_time - hm1_surge_time, 0.001)
		var u = clampf((t - hm1_surge_time) / streak_dur, 0.0, 1.0)
		
		# Hand off to Stage 2 Sky at beginning of streak phase (t >= 1.2s)
		if starfield and starfield.is_stage_1_active:
			starfield.set_stage_1_active(false)
			if stage2_visuals:
				stage2_visuals.set_stage_active(true)
		
		# Streaks peak at mid-point (u = 0.5) and decay, while nebula emerges
		var streak_energy = sin(u * PI)
		var flare_energy = pow(sin(u * PI), 2.0)
		var emergence = u # 0.0 -> 1.0
		
		if stage2_visuals:
			stage2_visuals.set_transition_state(emergence, streak_energy, flare_energy)
		
		target_fov = lerpf(74.0, 68.0, u)
		
		# Ship glides across peak velocity with subtle counter-bank
		var sway_x = 1.5 * cos(u * PI * 0.5)
		var bank_z = -deg_to_rad(8.0) * cos(u * PI * 0.5)
		if player:
			player.position = canon_pos + Vector3(sway_x, 0.0, -1.2 * (1.0 - u * 0.3))
			player.rotation = Vector3(deg_to_rad(-2.0 * (1.0 - u)), 0.0, bank_z)
		if camera:
			camera.position = Vector3(0.0, 0.2 * (1.0 - u), 11.5)
			
	# Phase 3: 2.4s -> 3.5s: SETTLE & TITLE BANNER
	elif t < hm1_settle_time:
		var settle_dur = maxf(hm1_settle_time - hm1_streak_time, 0.001)
		var s = clampf((t - hm1_streak_time) / settle_dur, 0.0, 1.0)
		var ease_s = ease(s, -2.0)
		
		if stage2_visuals:
			stage2_visuals.set_transition_state(1.0, 0.0, 0.0)
		
		target_fov = 68.0
		
		# Show Stage 2 title banner + SAM mission lines at onset of settle phase
		if s < 0.1 and not banner_label.visible:
			_play_stage2_voice_sequence()
			_show_banner("STAGE 2\nAPPROACH TO GEOMETRIC BASTARDS H.Q.", STRUCTURAL_PURPLE, 3.0)
		
		if player:
			player.position = (canon_pos + Vector3(0.0, 0.0, -0.84)).lerp(canon_pos, ease_s)
			player.rotation = Vector3.ZERO
		if camera:
			camera.position = Vector3(0.0, 0.0, 11.5).lerp(Vector3(0.0, 0.0, 12.0), ease_s)
			camera.rotation = Vector3.ZERO
			
	else:
		# 3.5s+: RAY-FAN tutorial beat, THEN finish Hero Moment & begin Stage 2
		_process_hm1_rayfan_intro(delta)

# HERO MOMENT 1 MICRO-CUT: small local state machine for the RAY-FAN
# tutorial beat. Not a generalized tutorial framework -- scoped to this one
# Hero Moment only, reusing existing RAY-FAN/voice/banner authorities.
func _process_hm1_rayfan_intro(delta: float) -> void:
	match hm1_rayfan_phase:
		HM1RayFanPhase.NONE:
			# Safety baseline (Section 2): the tutorial always starts from OFF,
			# regardless of anything the player did with V during Stage 1.
			if current_rayfan_mode != RayFanMode.OFF:
				_set_rayfan_mode(RayFanMode.OFF, false)
			hm1_rayfan_phase = HM1RayFanPhase.LIGHTS_LINE
			hm1_rayfan_phase_elapsed = 0.0
			_play_voice(sound_these_lights_are_killing_me)
			hm1_rayfan_lights_line_duration = sound_these_lights_are_killing_me.get_length() + 0.3

		HM1RayFanPhase.LIGHTS_LINE:
			hm1_rayfan_phase_elapsed += delta
			if hm1_rayfan_phase_elapsed >= hm1_rayfan_lights_line_duration:
				_start_hm1_rayfan_wait_for_v()

		HM1RayFanPhase.VISOR_ENTRANCE:
			pass # unused: kept only so HM1RayFanPhase's ordinal values don't shift

		HM1RayFanPhase.WAITING_FOR_V:
			# The existing single global V handler (_unhandled_input ->
			# _toggle_rayfan_mode) is the only thing that can change
			# current_rayfan_mode -- we simply observe it here. No second
			# input handler, no risk of a double transition per key press.
			if current_rayfan_mode == RayFanMode.RETINA_PROTECTION:
				_on_hm1_rayfan_activated()

		HM1RayFanPhase.ACTIVATED_HOLD:
			hm1_rayfan_phase_elapsed += delta
			if hm1_rayfan_phase_elapsed >= hm1_rayfan_activated_hold_total:
				_finish_hero_moment_1()

# RAY-FAN SEQUENCING CORRECTION: the required order is SAM's line -> PRESS V
# shown immediately (visor still fully hidden) -> the player's actual first V
# press is what makes the RAY-FAN visor appear (drop in) and engage. There is
# no separate pre-shown "acquisition" drop before the prompt anymore -- the
# normal _set_rayfan_mode(RETINA_PROTECTION) path (same as any other V press
# in the game) is what plays the drop-in animation and sound_rayfan_visor_on,
# exactly once, triggered directly by that press.
func _start_hm1_rayfan_wait_for_v() -> void:
	hm1_rayfan_phase = HM1RayFanPhase.WAITING_FOR_V
	hm1_rayfan_phase_elapsed = 0.0
	# RELEASE POLISH CUT 2: this is the exact narrative moment RAY-FAN is
	# revealed -- V is a no-op before this (Tutorial/Stage 1) and becomes live
	# from here on for the rest of the run (reset alongside every other
	# per-run RAY-FAN state in _start_stage(STAGE_1_DEEP_SPACE)).
	rayfan_unlocked = true
	_show_banner("RAY-FAN™ SYSTEM READY\nPRESS [V] TO ENGAGE", STRUCTURAL_PURPLE, 999.0)

# First V press of the run lands on RETINA_PROTECTION (guaranteed by the
# Section 2 OFF baseline above), which plays sound_rayfan_visor_on through
# the normal _set_rayfan_mode() audio authority (this IS the acquisition
# moment now -- see _start_hm1_rayfan_wait_for_v above). oh_yeah.wav is
# scheduled after that clip's own length so the two lines don't overlap/cut
# each other.
func _on_hm1_rayfan_activated() -> void:
	hm1_rayfan_phase = HM1RayFanPhase.ACTIVATED_HOLD
	hm1_rayfan_phase_elapsed = 0.0
	banner_timer = 0.0
	if banner_label:
		banner_label.visible = false

	var visor_on_len = sound_rayfan_visor_on.get_length() if sound_rayfan_visor_on else 0.6
	hm1_rayfan_activated_hold_total = visor_on_len + 0.15 + HM1_RAYFAN_ACTIVATED_HOLD_DURATION
	get_tree().create_timer(visor_on_len + 0.15).timeout.connect(
		func(): _play_voice(sound_oh_yeah)
	)

func _finish_hero_moment_1() -> void:
	is_hero_moment_1_active = false
	hero_moment_1_elapsed = 0.0
	hm1_rayfan_phase = HM1RayFanPhase.NONE
	hm1_rayfan_phase_elapsed = 0.0

	if player:
		player.reset_to_canonical_pose()
		player.set_intro_locked(false)
	if camera:
		camera.position = Vector3(0.0, 0.0, 12.0)
		camera.rotation = Vector3.ZERO
		camera.fov = 68.0
	
	current_stage = StageID.STAGE_2_PLANETARY_APPROACH
	current_wave_idx = 0
	max_waves_in_stage = 4
	
	if starfield:
		starfield.set_stage_1_active(false)
		starfield.set_warp_speed(45.0, 2.0)
	if stage2_visuals:
		stage2_visuals.set_stage_active(true)
		stage2_visuals.set_transition_state(1.0, 0.0, 0.0)
		stage2_visuals.set_wave(0, true) # Ensure W1 profile & FAR approach
	if stage3_visuals:
		stage3_visuals.set_stage_active(false)
	
	_start_wave(0)

func _cancel_hero_moment_1() -> void:
	is_hero_moment_1_active = false
	hero_moment_1_elapsed = 0.0
	hm1_rayfan_phase = HM1RayFanPhase.NONE
	hm1_rayfan_phase_elapsed = 0.0
	if banner_label and banner_label.visible:
		banner_label.visible = false
		banner_timer = 0.0
	if current_rayfan_mode != RayFanMode.OFF:
		_set_rayfan_mode(RayFanMode.OFF, false)
	if stage2_visuals:
		stage2_visuals.set_transition_state(1.0, 0.0, 0.0)
	if stage3_visuals:
		stage3_visuals.set_stage_active(false)
	if player:
		player.reset_to_canonical_pose()
		player.set_intro_locked(false)
	if camera:
		camera.position = Vector3(0.0, 0.0, 12.0)
		camera.rotation = Vector3.ZERO

func _on_wave_completed() -> void:
	if current_wave_idx + 1 < max_waves_in_stage:
		_rc1_trace("WAVE %d COMPLETE -> intermission" % (current_wave_idx + 1))
		# Short wave breath
		is_wave_intermission = true
		wave_intermission_timer = 2.5
		_clear_targets()
		_show_banner("WAVE %d CLEARED" % (current_wave_idx + 1), STRUCTURAL_PURPLE, 1.8)
	else:
		# Stage Cleared! Enter Hero Moment
		_rc1_trace("WAVE %d COMPLETE -> FINAL WAVE (stage complete)" % (current_wave_idx + 1))
		_on_stage_completed()

func _on_stage_completed() -> void:
	_rc1_trace("_on_stage_completed ENTER stage=%s wave=%d" % [current_stage, current_wave_idx])
	_clear_targets()
	
	match current_stage:
		StageID.STAGE_1_DEEP_SPACE:
			current_stage = StageID.HERO_MOMENT_1_DESTINATION_REVEAL
			is_hero_moment_1_active = true
			hero_moment_1_elapsed = 0.0
			is_wave_intermission = false
			is_wave_cleanup_phase = false
			is_waiting_for_presentation_gate = false
			is_gameplay_wave_completed = false
			
			if player:
				player.set_intro_locked(true)
			if celestial_body:
				celestial_body.visible = false # Obsolete 3D sphere permanently removed
			
			_play_voice(sound_sector_clear)
			_show_banner("STAGE 1 CLEAR >>> WARP SURGE", Color(0.4, 2.5, 1.0), 1.8)
				
		StageID.STAGE_2_PLANETARY_APPROACH:
			current_stage = StageID.HERO_MOMENT_2_WARP_ENTRY
			hero_moment_timer = hero_moment_2_duration
			hm2_stage3_preview_started = false
			# The forced RAY-FAN disengage and the existing sound_approaching
			# line share the same single HeroAudioPlayer -- sequence them so
			# one doesn't cut the other off. If RAY-FAN was already OFF, no
			# disengage sound plays and timing is unchanged from before.
			var rayfan_was_active_before_hm2 = current_rayfan_mode != RayFanMode.OFF
			_force_rayfan_disengage_for_hero_moment_2()
			_play_music(music_stage_3)
			if rayfan_was_active_before_hm2:
				get_tree().create_timer(sound_rayfan_view_change.get_length() + 0.1).timeout.connect(
					func(): _play_voice(sound_approaching)
				)
			else:
				_play_voice(sound_approaching)
			_show_banner("STAGE 2 CLEAR >>> WARP ACCELERATION", Color(0.3, 2.5, 3.0), 4.0)
			# Rapid speed ramp & FOV kick
			if starfield:
				starfield.set_warp_speed(180.0, 3.5)
			target_fov = 85.0
			
		StageID.STAGE_3_HYPERSPACE:
			current_stage = StageID.STAGE_3_ARRIVAL_REVEAL
			_rc1_trace("current_stage = STAGE_3_ARRIVAL_REVEAL")
			if starfield:
				starfield.set_warp_speed(20.0, 2.0)
			target_fov = 65.0
			# CUT 3 (HERO MOMENT 3 -- FORTRESS INTRO): replaces the old flat
			# "WARP COLLAPSE >>> FORTRESS ARRIVAL" banner + fixed 5s timer with
			# a short authored presentation (vortex collapse -> 3 comic panels
			# with their own SAM lines) that itself hands off to
			# _on_run_complete() -> _transition_to_fortress() when done.
			_start_hero_moment_3()

func _play_voice(stream: AudioStream) -> void:
	if audio_player and stream:
		audio_player.stream = stream
		audio_player.play()

# Stage 2 entry: single SAM mission line.
func _play_stage2_voice_sequence() -> void:
	_play_voice(sound_where_is_my_beer)

# STAGE ANNOUNCEMENTS POLISH I: cheap crisp-outline + soft halo glow for
# structural arcade text (STAGE N / WAVE N / COMPLETE), no shader/post-fx.
func _apply_structural_glow(label: Label) -> void:
	if not label:
		return
	label.add_theme_color_override("font_outline_color", Color(0.10, 0.0, 0.20))
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_shadow_color", Color(HUD_GLOW_TINT.r, HUD_GLOW_TINT.g, HUD_GLOW_TINT.b, HUD_GLOW_BASE_ALPHA))
	label.add_theme_constant_override("shadow_outline_size", 14)
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", 0)

# WEAVE HUD POLISH I: tiny bright emission punch on the WAVE progress bar
# when its value changes. Cheap Tween on modulate, no new animation system.
func _punch_wave_bar() -> void:
	if not wave_progress_bar:
		return
	if wave_progress_bar.has_meta("punch_tween"):
		var old_tween: Tween = wave_progress_bar.get_meta("punch_tween")
		if old_tween and old_tween.is_valid():
			old_tween.kill()
	wave_progress_bar.modulate = Color(1.7, 1.7, 1.7, 1.0)
	var tween = create_tween()
	wave_progress_bar.set_meta("punch_tween", tween)
	tween.tween_property(wave_progress_bar, "modulate", Color(1, 1, 1, 1), 0.12)

func _show_banner(text: String, col: Color, dur: float) -> void:
	if banner_label:
		banner_label.text = text
		banner_label.modulate = col
		banner_label.visible = true
		banner_timer = dur

func _handle_banner(delta: float) -> void:
	if banner_timer > 0.0:
		banner_timer -= delta
		if banner_timer <= 0.0 and banner_label:
			banner_label.visible = false

# =========================================================================
# AIMING, HUD & FEEDBACK
# =========================================================================

# CUT 6F: Screen-Pixel Target Picking State
var current_picked_target: GreyboxTarget = null
var is_screen_target_picked: bool = false
var picked_target_info_str: String = "TARGET: NONE | AIM_PLANE"

func _process_aiming_and_reticle(_delta: float) -> void:
	if not camera or not player:
		return
	var mouse_pos = get_viewport().get_mouse_position()
	var ray_origin = camera.project_ray_origin(mouse_pos)
	var ray_dir = camera.project_ray_normal(mouse_pos)
	
	# 1. Screen-pixel target picking via physics ray query against TargetArea (Collision Layer 16)
	var space_state = get_world_3d().direct_space_state
	var ray_query = PhysicsRayQueryParameters3D.create(ray_origin, ray_origin + ray_dir * 180.0, 16)
	ray_query.collide_with_areas = true
	ray_query.collide_with_bodies = false
	var ray_hit = space_state.intersect_ray(ray_query)
	
	var aim_world_pos: Vector3
	var has_picked_target = false
	current_picked_target = null
	
	if not ray_hit.is_empty():
		var collider = ray_hit.get("collider")
		var target_obj: GreyboxTarget = null
		if collider is Area3D:
			if collider is GreyboxTarget:
				target_obj = collider
			elif collider.get_parent() is GreyboxTarget:
				target_obj = collider.get_parent() as GreyboxTarget
		
		if target_obj and is_instance_valid(target_obj) and not target_obj.is_queued_for_deletion():
			current_picked_target = target_obj
			has_picked_target = true
			is_screen_target_picked = true
			# Option B (Clean Centroid Aiming): Resolve exact 3D center of picked craft
			aim_world_pos = target_obj.global_position
			var arch_name = ["STINGER", "RAIDER", "RAMMER", "WEAVER", "INTERCEPTOR"][clampi(target_obj.archetype, 0, 4)]
			picked_target_info_str = "TARGET: %s | Z=%.1f | PICKED" % [arch_name, target_obj.global_position.z]
	
	if not has_picked_target:
		# Fallback: Raycast to fixed distant aim depth plane (-40 Z)
		is_screen_target_picked = false
		var target_z = camera.global_position.z - aim_depth
		if absf(ray_dir.z) > 0.0001:
			var t = (target_z - ray_origin.z) / ray_dir.z
			aim_world_pos = ray_origin + ray_dir * t
		else:
			aim_world_pos = ray_origin + ray_dir * aim_depth
		picked_target_info_str = "TARGET: NONE | AIM_PLANE (Z=%.0f)" % target_z
	
	player.set_aim_target(aim_world_pos)
	if reticle_3d_marker:
		reticle_3d_marker.global_position = aim_world_pos
	
	# Target lock feedback is true if screen ray selected target, or fallback sphere overlaps
	var is_locked = is_screen_target_picked or _check_target_lock(player.global_position, aim_world_pos)
	if reticle_ui:
		reticle_ui.update_reticle_position(mouse_pos, is_locked)


func _process_hud_text() -> void:
	# Breathing neon: the glow halo (shadow) pulses continuously; the core
	# text brightness pulses only very slightly so STAGE/WAVE stay readable.
	var breathe = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * HUD_GLOW_SPEED)
	var glow_alpha = clampf(HUD_GLOW_BASE_ALPHA + HUD_GLOW_AMPLITUDE * breathe, 0.0, 1.0)
	var brightness_pulse = 0.92 + 0.08 * breathe
	var glow_color = Color(HUD_GLOW_TINT.r, HUD_GLOW_TINT.g, HUD_GLOW_TINT.b, glow_alpha)

	if stage_label:
		stage_label.modulate = STRUCTURAL_PURPLE * brightness_pulse
		stage_label.add_theme_color_override("font_shadow_color", glow_color)
		match current_stage:
			StageID.STAGE_1_DEEP_SPACE:
				stage_label.text = "STAGE 1\nGIVE BACK MY BEER"
			StageID.HERO_MOMENT_1_DESTINATION_REVEAL:
				stage_label.text = "STAGE 1 COMPLETE >>> DESTINATION DETECTED"
			StageID.STAGE_2_PLANETARY_APPROACH:
				stage_label.text = "STAGE 2\nAPPROACH TO GEOMETRIC BASTARDS H.Q."
			StageID.HERO_MOMENT_2_WARP_ENTRY:
				stage_label.text = "STAGE 2 COMPLETE >>> WARP ACCELERATION"
			StageID.STAGE_3_HYPERSPACE:
				stage_label.text = "STAGE 3\nKNOCK KNOCK"
			StageID.STAGE_3_ARRIVAL_REVEAL:
				stage_label.text = "STAGE 3 COMPLETE >>> ARRIVAL"
	
	if score_label:
		score_label.text = "SCORE %06d" % current_score

	if wave_label:
		wave_label.modulate = STRUCTURAL_PURPLE * brightness_pulse
		wave_label.add_theme_color_override("font_shadow_color", glow_color)
		if is_intro_active:
			wave_label.text = "STAGE 1 — APPROACHING SECTOR [RUN START: %.1fs]" % maxf(intro_duration - intro_elapsed_time, 0.0)
		elif is_wave_intermission:
			wave_label.text = "WAVE %d / %d  [STANDBY]" % [current_wave_idx + 1, max_waves_in_stage]
		elif is_wave_cleanup_phase:
			var remaining_combatants = _count_all_active_combat_targets()
			wave_label.text = "WAVE %d / %d  [CLEANUP: %d REMAINING]" % [current_wave_idx + 1, max_waves_in_stage, remaining_combatants]
		else:
			wave_label.text = "WAVE %d / %d  (REQUIRED: %d / %d)" % [
				current_wave_idx + 1, max_waves_in_stage,
				(required_targets_total - required_targets_remaining), required_targets_total
			]
	
	if wave_progress_bar:
		wave_progress_bar.max_value = required_targets_total if required_targets_total > 0 else 1
		var new_progress_value = float(required_targets_total - required_targets_remaining)
		if last_wave_bar_value >= 0.0 and new_progress_value != last_wave_bar_value:
			_punch_wave_bar()
		last_wave_bar_value = new_progress_value
		wave_progress_bar.value = new_progress_value
	
	if debug_label and player:
		var edge_str = "ACTIVE (%s)" % edge_camp_region if is_edge_camping else ("DWELL %.1fs" % edge_camp_timer if edge_camp_timer > 0.0 else "OFF")
		var shield_str = "ACTIVE" if player.is_shield_active else "DOWN (Recharge: %.1fs/%.0fs)" % [player.shield_recharge_timer, player.shield_recharge_duration]
		var hull_str = "HULL: %d/%d" % [player.current_hull, player.max_hull]
		if player.is_lethal_disabled:
			hull_str = "HULL: 0/%d [LETHAL DETECTED]" % player.max_hull
		
		if is_isolated_test_mode:
			debug_label.text = "CUT 6K: [%s] | EDGE: %s\nTEST: %s | [0]: Campaign | [F3]: Overlay\n[7/Y]: RAIDER Paths | [8/I/O]: RAMMER Rear Paths | [9/U]: INTERCEPTOR Paths | [P]: Squad\nSHIELD: %s | %s | RMB: Transfer | KILLS: %d | ESCAPES: %d" % [
				picked_target_info_str, edge_str, isolated_test_name, shield_str, hull_str, total_kills, total_escapes
			]
		else:
			var cleanup_str = " | [CLEANUP ACTIVE: %d]" % _count_all_active_combat_targets() if is_wave_cleanup_phase else ""
			debug_label.text = "CUT 6K: SURVIVAL FOUNDATION%s\nAIM: [%s] | EDGE: %s | [F3]: Overlay | [0]: Restart Stage\nWASD: Move | L-Click: Fire | R-Click: Shield Transfer | [Shift/Q/E]: Roll | SHIELD: %s | %s | REQ: %d | K: %d | ESC: %d" % [
				cleanup_str, picked_target_info_str, edge_str, shield_str, hull_str, required_targets_remaining, total_kills, total_escapes
			]



func _on_barrel_roll_state_changed(is_rolling: bool, cooldown_left: float, _cooldown_max: float) -> void:
	if tutorial_active and tutorial_step == TutorialStep.BARREL_ROLL and is_rolling:
		_tutorial_advance_from_barrel_roll()
	if not roll_label:
		return
	if is_rolling:
		roll_label.text = "ROLL: >>> EVADING <<<"
		roll_label.modulate = Color(3.0, 2.5, 0.5)
	elif cooldown_left > 0.0:
		roll_label.text = "ROLL: COOLDOWN (%.1fs)" % cooldown_left
		roll_label.modulate = Color(0.6, 0.6, 0.6)
	else:
		roll_label.text = "ROLL: [READY] (Shift / Q / E)"
		roll_label.modulate = Color(0.2, 2.5, 1.2)

func _on_power_changed(level: int, current_charge: float, max_charge: float) -> void:
	if tutorial_active:
		if tutorial_step == TutorialStep.FIRE:
			tutorial_fire_hits += 1
			if tutorial_fire_hits >= TUTORIAL_FIRE_HIT_THRESHOLD:
				_tutorial_advance_from_fire()
		elif tutorial_step == TutorialStep.POWER:
			if level >= 2:
				_tutorial_advance_from_power()
	if not power_label or not power_bar:
		return
	var tier_roman = ["I", "II", "III"][clampi(level - 1, 0, 2)]
	var tier_color = [Color(0.3, 2.0, 2.5), Color(0.2, 2.5, 1.2), Color(3.0, 2.8, 0.8)][clampi(level - 1, 0, 2)]
	if level >= 3:
		power_label.text = "WEAPON: POWER III [MAXIMUM]"
		power_label.modulate = tier_color
		power_bar.max_value = 1.0
		power_bar.value = 1.0
	else:
		var next_tier = "II" if level == 1 else "III"
		power_label.text = "WEAPON: POWER %s  (→ Tier %s: %d/%d)" % [tier_roman, next_tier, int(current_charge), int(max_charge)]
		power_label.modulate = tier_color
		power_bar.max_value = max_charge
		power_bar.value = current_charge

func _on_power_upgraded(new_level: int) -> void:
	var tier_roman = ["I", "II", "III"][clampi(new_level - 1, 0, 2)]
	_show_banner(">>> POWER UP: TIER %s <<<" % tier_roman, Color(0.3, 2.5, 3.0), 1.5)

func _on_tutorial_shield_changed(is_active: bool, _recharge_progress: float, _recharge_max: float) -> void:
	if tutorial_active and tutorial_step == TutorialStep.SHIELD and is_active:
		_tutorial_advance_from_shield()

func _on_player_damaged() -> void:
	hit_flash_alpha = 0.35

# RELEASE POLISH CUT 4: SAM lives indicator. Reads the existing PlayerShip
# hull authority only -- a shield absorption emits an unchanged hull value,
# so no icon is removed; only a real hull decrement hides one.
func _on_hull_changed(current: int, max_val: int) -> void:
	if sam_lives_display:
		sam_lives_display.set_lives(current, max_val)

func _handle_screen_hit_flash(delta: float) -> void:
	if screen_hit_flash:
		if hit_flash_alpha > 0.0:
			hit_flash_alpha -= delta * 2.5
			if hit_flash_alpha < 0.0:
				hit_flash_alpha = 0.0
			screen_hit_flash.color = Color(1.0, 0.0, 0.0, hit_flash_alpha)

func _check_target_lock(from_pos: Vector3, to_pos: Vector3) -> bool:
	if not targets_root:
		return false
	var shoot_dir = (to_pos - from_pos).normalized()
	for node in targets_root.get_children():
		if node is GreyboxTarget:
			var target_pos = node.global_position
			var to_target = target_pos - from_pos
			var proj_dist = to_target.dot(shoot_dir)
			if proj_dist > 0:
				var closest_point = from_pos + shoot_dir * proj_dist
				if closest_point.distance_to(target_pos) < 2.2:
					return true
	return false

# ==============================================================================
# RAY-FAN PRODUCTION PLAYTEST I CONTROLLER
# ==============================================================================
# RAY-FAN PRODUCTION CONTROLLER
# ==============================================================================

# FORWARD+ gate: replace the whole boot scene with the standalone unsupported
# screen. Stopping this scene's processing and switching scenes guarantees no
# gameplay/world nodes keep running behind it.
func _abort_to_unsupported_graphics() -> void:
	print("[RENDERER GATE] Unsupported renderer '%s' (Forward+ required)." % RendererGate.current_method())
	set_process(false)
	set_physics_process(false)
	get_tree().change_scene_to_file("res://src/unsupported_graphics.tscn")

func _init_rayfan_playtest() -> void:
	tex_rayfan_lens = RayFanVisual.load_lens_texture()
	tex_rayfan_frame = RayFanVisual.load_frame_texture()

	if rayfan_target_markers:
		rayfan_target_markers.host_camera = camera
		rayfan_target_markers.enemies_root = targets_root

	# Ensure initial state is OFF with 100% clean baseline
	_set_rayfan_mode(RayFanMode.OFF, false)

# HERO MOMENT 2 CUT: force RAY-FAN to OFF at the start of Hero Moment 2,
# through the existing state authority (not a simulated V press / cycle),
# so the warp spectacle is experienced at full intensity. If the visor was
# physically visible, animate it sliding up and off-screen instead of
# popping away; if RAY-FAN was already OFF, this is a silent no-op beyond
# the lock flag (existing _set_rayfan_mode(OFF) audio logic already skips
# the disengage sound when there is no actual mode change).
func _force_rayfan_disengage_for_hero_moment_2() -> void:
	var lens_was_visible = rayfan_lens_rect and rayfan_lens_rect.visible
	var frame_was_visible = rayfan_frame_rect and rayfan_frame_rect.visible
	var lens_y = rayfan_lens_rect.position.y if rayfan_lens_rect else 0.0
	var frame_y = rayfan_frame_rect.position.y if rayfan_frame_rect else 0.0
	var lens_alpha = rayfan_lens_rect.modulate.a if rayfan_lens_rect else 0.0

	# Direct semantic OFF transition: restores filter/enemy/Stage3 baseline
	# and plays change_rayfan_view.wav exactly once via the existing audio
	# authority IF a real mode change occurred (RETINA/TARGET -> OFF).
	_set_rayfan_mode(RayFanMode.OFF, true)
	is_rayfan_locked_for_hero_moment_2 = true

	# _set_rayfan_mode(OFF) already hid the visor instantly. If it was
	# actually visible a moment ago, briefly re-show it so it can slide
	# physically up and off-screen instead of just popping away.
	if lens_was_visible and rayfan_lens_rect:
		rayfan_lens_rect.visible = true
		rayfan_lens_rect.modulate.a = lens_alpha
		rayfan_lens_rect.position.y = lens_y
		var lens_exit_tween = create_tween()
		lens_exit_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		lens_exit_tween.tween_property(rayfan_lens_rect, "position:y", lens_y - 700.0, HM2_VISOR_EXIT_DURATION)
		lens_exit_tween.finished.connect(func():
			rayfan_lens_rect.visible = false
		)
	if frame_was_visible and rayfan_frame_rect:
		rayfan_frame_rect.visible = true
		rayfan_frame_rect.modulate.a = 1.0
		rayfan_frame_rect.position.y = frame_y
		var frame_exit_tween = create_tween()
		frame_exit_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		frame_exit_tween.tween_property(rayfan_frame_rect, "position:y", frame_y - 700.0, HM2_VISOR_EXIT_DURATION)
		frame_exit_tween.finished.connect(func():
			rayfan_frame_rect.visible = false
		)

# HERO MOMENT 2 CUT: warp formation choreography. Reuses the existing Stage 3
# vortex shader/CanvasLayer entirely -- no second shader, no SubViewport.
# Stage3Visuals is temporarily drawn as a foreground overlay (CanvasLayer
# layer 0, above the 3D scene + Stage 2 sky, below the HUD at layer 1) and
# its own shader is given a growing circular alpha aperture so Stage 2
# remains visible outside it while the existing vortex forms/grows inside.
func _process_hero_moment_2_warp_formation(t: float) -> void:
	if t < HM2_ANOMALY_START_TIME:
		return

	if not hm2_stage3_preview_started:
		hm2_stage3_preview_started = true
		if stage3_visuals:
			stage3_visuals.layer = 0
			stage3_visuals.set_stage_active(true, false) # preview only -- Stage 2's sky stays authoritative
			if stage3_visuals.vortex_material:
				stage3_visuals.vortex_material.set_shader_parameter("transition_aperture_enabled", true)
				stage3_visuals.vortex_material.set_shader_parameter("transition_aperture_radius", 0.0)
				stage3_visuals.vortex_material.set_shader_parameter("transition_aperture_feather", HM2_APERTURE_FEATHER)

	if not stage3_visuals or not stage3_visuals.vortex_material:
		return

	var radius: float
	if t < HM2_FORMATION_END_TIME:
		# ~2.0s -> 6.5s: a small anomaly grows into a dominant but still
		# bounded portal; Stage 2 stays clearly visible around it.
		var p = clampf((t - HM2_ANOMALY_START_TIME) / (HM2_FORMATION_END_TIME - HM2_ANOMALY_START_TIME), 0.0, 1.0)
		var ease_p = p * p
		radius = lerpf(0.02, 0.95, ease_p)
	elif t < HM2_ENGULF_END_TIME:
		# ~6.5s -> 7.7s: ENGULF -- aggressive accelerating expansion to full coverage.
		var p = clampf((t - HM2_FORMATION_END_TIME) / (HM2_ENGULF_END_TIME - HM2_FORMATION_END_TIME), 0.0, 1.0)
		var ease_p = p * p * p
		radius = lerpf(0.95, HM2_APERTURE_MAX_RADIUS, ease_p)
	else:
		radius = HM2_APERTURE_MAX_RADIUS

	stage3_visuals.vortex_material.set_shader_parameter("transition_aperture_radius", radius)

# HERO MOMENT 2 POLISH CUT: SAM continuity choreography. Drives ONLY
# PlayerShip.visual_root (a purely presentational child transform) -- the
# ship root position/rotation used by movement, firing, hitbox, and
# camera-relative aiming is completely untouched, so this never fights live
# player input (Hero Moment 2 does not lock movement, same as before this cut).
func _process_hero_moment_2_sam_choreography(t: float) -> void:
	if not player or not player.visual_root:
		return
	var vr = player.visual_root

	if t < HM2_SAM_PULL_END_TIME:
		# ~0.0s -> 0.8s: pulled/destabilized toward the lower-right.
		var p = clampf(t / HM2_SAM_PULL_END_TIME, 0.0, 1.0)
		var ease_p = ease(p, 2.2)
		vr.position = HM2_SAM_OFFSET * ease_p
		vr.rotation = Vector3(0.0, 0.0, -deg_to_rad(HM2_SAM_ROLL_DEG) * ease_p)
		vr.scale = Vector3.ONE.lerp(Vector3.ONE * HM2_SAM_SCALE, ease_p)
	elif t < HM2_SAM_RECOVER_START_TIME:
		# ~0.8s -> 7.0s: held displaced, with a very subtle drift.
		var drift = sin(t * HM2_SAM_DRIFT_SPEED) * HM2_SAM_DRIFT_AMOUNT
		vr.position = HM2_SAM_OFFSET + Vector3(drift, 0.0, 0.0)
		vr.rotation = Vector3(0.0, 0.0, -deg_to_rad(HM2_SAM_ROLL_DEG))
		vr.scale = Vector3.ONE * HM2_SAM_SCALE
	elif t < hero_moment_2_duration:
		# ~7.0s -> 8.0s: smooth recovery to canonical pose before Stage 3.
		var p = clampf((t - HM2_SAM_RECOVER_START_TIME) / (hero_moment_2_duration - HM2_SAM_RECOVER_START_TIME), 0.0, 1.0)
		var ease_p = (1.0 - cos(p * PI)) * 0.5
		vr.position = HM2_SAM_OFFSET.lerp(Vector3.ZERO, ease_p)
		vr.rotation = Vector3(0.0, 0.0, -deg_to_rad(HM2_SAM_ROLL_DEG) * (1.0 - ease_p))
		vr.scale = Vector3.ONE * lerpf(HM2_SAM_SCALE, 1.0, ease_p)
	else:
		vr.position = Vector3.ZERO
		vr.rotation = Vector3.ZERO
		vr.scale = Vector3.ONE

# =========================================================================
# CUT 3: HERO MOMENT 3 -- FORTRESS INTRO
# CORRECTIVE MICRO-CUT (HM3 VISUAL COMPOSITION): short (~6-9s) presentation
# bridging Stage 3's hyperspace collapse and Fortress gameplay. The comic
# panels ACCUMULATE over the still-visible, still-animating Stage 3 vortex
# (reusing Stage3Visuals' already-exposed shader params, driven externally
# here exactly like HM2 already does above -- no shader rewrite): PANEL_1
# appears and stays, PANEL_2 appears alongside it and stays, PANEL_3 appears
# below both -- never a black backdrop, never one texture replacing another.
# HM3Overlay is now WHITEOUT-only (never opaque black) -- the sole visual
# bridge into Fortress is VORTEX+COMIC -> WHITE -> FORTRESS. Ends by handing
# off to the EXISTING _on_run_complete() -> _transition_to_fortress()
# (CUT 1), unchanged.
# =========================================================================
func _start_hero_moment_3() -> void:
	_rc1_trace("_start_hero_moment_3 BEGIN")
	if player:
		player.set_intro_locked(true)

	hm3_phase = HM3Phase.COLLAPSE
	hm3_phase_elapsed = 0.0
	hm3_panel_1_hold = sound_tracking_device_activated.get_length() + HM3_AUDIO_HOLD_PAD
	hm3_panel_3_hold = sound_music_in.get_length() + HM3_AUDIO_HOLD_PAD

	if stage3_visuals:
		hm3_collapse_start_scale = stage3_visuals.current_scale
		hm3_collapse_start_swirl = stage3_visuals.current_swirl
		hm3_collapse_start_ring_r = stage3_visuals.current_ring_r
		hm3_collapse_start_distortion = stage3_visuals.current_distortion
		hm3_collapse_start_speed = stage3_visuals.current_speed

	# WHITEOUT-only overlay: fully transparent throughout COLLAPSE and the
	# whole comic sequence so the vortex (and the panels over it) stay
	# visible the entire time -- only ramped toward opaque white in the
	# WHITEOUT phase, right before handing off to Fortress.
	if hm3_overlay:
		hm3_overlay.visible = true
		hm3_overlay.color = Color(1.0, 1.0, 1.0, 0.0)

	for panel in [hm3_panel_1, hm3_panel_2, hm3_panel_3]:
		if panel:
			panel.visible = false
			panel.modulate = Color(1.0, 1.0, 1.0, 0.0)
			panel.offset_left = 0.0
			panel.offset_top = 0.0
			panel.offset_right = 0.0
			panel.offset_bottom = 0.0
	_rc1_trace("_start_hero_moment_3 END (COLLAPSE armed)")

func _process_hero_moment_3(delta: float) -> void:
	if hm3_phase == HM3Phase.NONE:
		return
	hm3_phase_elapsed += delta

	match hm3_phase:
		HM3Phase.COLLAPSE:
			_process_hm3_collapse(hm3_phase_elapsed)
			if hm3_phase_elapsed >= HM3_COLLAPSE_RAMP_DURATION:
				_hm3_enter_phase(HM3Phase.PANEL_1)
				_hm3_reveal_panel(hm3_panel_1, tex_hm3_panel_1, Vector2(-HM3_PANEL_SLIDE_DISTANCE, 0.0))
				_play_voice(sound_tracking_device_activated)
		HM3Phase.PANEL_1:
			_hm3_update_panel_entrance(hm3_panel_1, hm3_phase_elapsed, Vector2(-HM3_PANEL_SLIDE_DISTANCE, 0.0))
			if hm3_phase_elapsed >= hm3_panel_1_hold:
				_hm3_enter_phase(HM3Phase.PANEL_2)
				_hm3_reveal_panel(hm3_panel_2, tex_hm3_panel_2, Vector2(HM3_PANEL_SLIDE_DISTANCE, 0.0))
				_show_banner("RED COMBAT SHIELD ONLINE", Color(3.0, 0.3, 0.3), 2.0)
		HM3Phase.PANEL_2:
			_hm3_update_panel_entrance(hm3_panel_2, hm3_phase_elapsed, Vector2(HM3_PANEL_SLIDE_DISTANCE, 0.0))
			if hm3_phase_elapsed >= HM3_PANEL_2_HOLD_DURATION:
				_hm3_enter_phase(HM3Phase.PANEL_3)
				_hm3_reveal_panel(hm3_panel_3, tex_hm3_panel_3, Vector2(0.0, HM3_PANEL_SLIDE_DISTANCE))
				_play_voice(sound_music_in)
		HM3Phase.PANEL_3:
			_hm3_update_panel_entrance(hm3_panel_3, hm3_phase_elapsed, Vector2(0.0, HM3_PANEL_SLIDE_DISTANCE))
			if hm3_phase_elapsed >= hm3_panel_3_hold:
				_hm3_enter_phase(HM3Phase.WHITEOUT)
		HM3Phase.WHITEOUT:
			if hm3_overlay:
				var p = clampf(hm3_phase_elapsed / HM3_WHITEOUT_DURATION, 0.0, 1.0)
				hm3_overlay.color = Color(1.0, 1.0, 1.0, p)
			if hm3_phase_elapsed >= HM3_WHITEOUT_DURATION:
				_hm3_enter_phase(HM3Phase.HANDOFF)
		HM3Phase.HANDOFF:
			if hm3_phase_elapsed >= HM3_HANDOFF_DURATION:
				hm3_phase = HM3Phase.NONE
				_on_run_complete()

# Vortex keeps evolving/animating (still using only Stage3Visuals' already-
# exposed params, still no shader rewrite) while remaining fully visible --
# the overlay is untouched here (stays fully transparent).
func _process_hm3_collapse(t: float) -> void:
	if not stage3_visuals:
		return
	var p = clampf(t / HM3_COLLAPSE_RAMP_DURATION, 0.0, 1.0)
	var ease_p = p * p
	stage3_visuals.current_scale = lerpf(hm3_collapse_start_scale, HM3_COLLAPSE_TARGET_SCALE, ease_p)
	stage3_visuals.current_swirl = lerpf(hm3_collapse_start_swirl, hm3_collapse_start_swirl * HM3_COLLAPSE_SWIRL_MULT, ease_p)
	stage3_visuals.current_distortion = lerpf(hm3_collapse_start_distortion, hm3_collapse_start_distortion * HM3_COLLAPSE_DISTORTION_MULT, ease_p)
	stage3_visuals.current_ring_r = lerpf(hm3_collapse_start_ring_r, HM3_COLLAPSE_TARGET_RING_R, ease_p)
	stage3_visuals.current_speed = lerpf(hm3_collapse_start_speed, hm3_collapse_start_speed * HM3_COLLAPSE_SPEED_MULT, ease_p)
	stage3_visuals._apply_vortex_parameters()

func _hm3_enter_phase(phase: HM3Phase) -> void:
	_rc1_trace("HM3 PHASE ENTER %s" % HM3Phase.keys()[int(phase)])
	hm3_phase = phase
	hm3_phase_elapsed = 0.0

# Makes `panel` visible and starts its entrance (fade + slide-in from
# `start_offset`); PREVIOUSLY revealed panels are simply never touched again,
# so they remain exactly where their own entrance left them -- this is what
# makes the panels ACCUMULATE instead of replacing one another.
func _hm3_reveal_panel(panel: TextureRect, tex: Texture2D, start_offset: Vector2) -> void:
	if not panel:
		return
	panel.texture = tex
	panel.visible = true
	panel.modulate = Color(1.0, 1.0, 1.0, 0.0)
	panel.offset_left = start_offset.x
	panel.offset_right = start_offset.x
	panel.offset_top = start_offset.y
	panel.offset_bottom = start_offset.y

func _hm3_update_panel_entrance(panel: TextureRect, t: float, start_offset: Vector2) -> void:
	if not panel:
		return
	var p = clampf(t / HM3_PANEL_ENTRANCE_DURATION, 0.0, 1.0)
	var ease_p = 1.0 - pow(1.0 - p, 3.0)
	panel.modulate = Color(1.0, 1.0, 1.0, ease_p)
	var offset = start_offset.lerp(Vector2.ZERO, ease_p)
	panel.offset_left = offset.x
	panel.offset_right = offset.x
	panel.offset_top = offset.y
	panel.offset_bottom = offset.y

# RELEASE POLISH CUT 2: OFF<->ACTIVE only (RETINA_PROTECTION is the final,
# only surviving mode -- see rayfan_visual.gd). Limited use + cooldown: OFF
# refuses to (re)activate while on cooldown; leaving ACTIVE (manually or via
# automatic timeout, see _process_rayfan_timers) always starts the cooldown.
func _toggle_rayfan_mode() -> void:
	match current_rayfan_mode:
		RayFanMode.OFF:
			if rayfan_on_cooldown:
				_show_rayfan_cooldown_feedback()
				return
			_set_rayfan_mode(RayFanMode.RETINA_PROTECTION)
			rayfan_active_timer = rayfan_active_duration
		RayFanMode.RETINA_PROTECTION:
			_deactivate_rayfan()

# Shared by a manual V-driven deactivation and an automatic active-duration
# timeout (see _process_rayfan_timers) -- exactly one path starts the cooldown,
# so both cases are guaranteed to agree.
func _deactivate_rayfan() -> void:
	_set_rayfan_mode(RayFanMode.OFF)
	rayfan_on_cooldown = true
	rayfan_cooldown_timer = rayfan_cooldown_duration

func _show_rayfan_cooldown_feedback() -> void:
	_show_banner("RAY-FAN COOLING", Color(3.0, 0.4, 0.3), 0.8)

# Per-frame float countdowns (no Timer-node architecture) -- called once per
# real gameplay frame from _process() below, so entering/exiting stages (which
# simply stop/resume calling this) can never create a duplicate timer.
func _process_rayfan_timers(delta: float) -> void:
	if current_rayfan_mode == RayFanMode.RETINA_PROTECTION:
		rayfan_active_timer -= delta
		if rayfan_active_timer <= 0.0:
			_deactivate_rayfan()
	elif rayfan_on_cooldown:
		rayfan_cooldown_timer -= delta
		if rayfan_cooldown_timer <= 0.0:
			rayfan_on_cooldown = false
			rayfan_cooldown_timer = 0.0
			_show_banner("RAY-FAN READY", Color(0.3, 2.0, 2.5), 0.8)

func _set_rayfan_mode(new_mode: RayFanMode, show_feedback: bool = true) -> void:
	var previous_mode = current_rayfan_mode
	current_rayfan_mode = new_mode

	match current_rayfan_mode:
		RayFanMode.OFF:
			rayfan_enemy_energy_attenuation = 1.0
			rayfan_enemy_wire_energy = 4.5
			current_lava_emissive = 1.00
			current_lava_albedo_heat = 1.00
			current_atmo_emissive = 1.00

			# Completely disable filter, lens, and frame (100% clean baseline, 0 residual state)
			# RAY-FAN DROP REUSE CUT: kill any in-flight visor drop-in tween so
			# a rapid V press landing on OFF can never leave a stale tween
			# fighting the instant hide below (existing OFF/removal behavior
			# is otherwise completely unchanged -- no drop-out animation).
			if rayfan_visor_drop_tween and rayfan_visor_drop_tween.is_valid():
				rayfan_visor_drop_tween.kill()
			RayFanVisual.disable_filter(rayfan_filter_rect)
			RayFanVisual.hide_visor_instant(rayfan_lens_rect, rayfan_frame_rect)

			# In OFF mode, enemies restore full unattenuated 100% panels, 4.5
			# HDR wire, and their normal archetype colors (no override).
			rayfan_enemy_wire_color_override = null
			_apply_enemy_rayfan_visual_state_to_all(1.0, 4.5, null)

			# In OFF mode, Stage 3 planet restores full 1.00 neutral baseline on lava emissive, lava albedo heat, and atmosphere
			if stage3_visuals and is_instance_valid(stage3_visuals):
				stage3_visuals.set_planet_lava_emissive_factor(1.00)
				stage3_visuals.set_planet_lava_albedo_heat_factor(1.00)
				stage3_visuals.set_planet_atmosphere_emissive_factor(1.00)

			if rayfan_target_markers:
				rayfan_target_markers.set_active(false)

			if show_feedback:
				_show_banner("RAY-FAN: OFF", Color(3.0, 0.4, 0.3), 1.2)

		RayFanMode.RETINA_PROTECTION:
			rayfan_enemy_energy_attenuation = RAYFAN_PROFILE["enemy_glow_attenuation"] # Fixed at 0.25
			rayfan_enemy_wire_energy = rayfan_tuned_wire_energy # Retain tuned wire energy (initial 1.00)
			current_lava_emissive = rayfan_tuned_lava_emissive # Retain tuned lava emissive (initial 0.00)
			current_lava_albedo_heat = rayfan_tuned_lava_albedo_heat # Retain tuned lava albedo heat (initial 0.00)
			current_atmo_emissive = RAYFAN_FIXED_ATMO_EMISSIVE # Fixed at 1.00

			# Apply Filter Shader Parameters
			RayFanVisual.apply_retina_filter(rayfan_filter_rect)
			_apply_rayfan_visor_transform(RAYFAN_PROFILE["mask_scale"], RAYFAN_PROFILE["mask_offset_y"], rayfan_tuned_lens_opacity)

			# RETINA_PROTECTION preserves normal archetype colors -- no override.
			rayfan_enemy_wire_color_override = null

			# Apply fixed 25% panels and current tuned wire energy to active enemies
			_apply_enemy_rayfan_visual_state_to_all(rayfan_enemy_energy_attenuation, rayfan_enemy_wire_energy, null)

			# Apply tuned lava emissive, lava albedo heat, and fixed atmosphere factors to Stage 3 if active
			if stage3_visuals and is_instance_valid(stage3_visuals):
				stage3_visuals.set_planet_lava_emissive_factor(current_lava_emissive)
				stage3_visuals.set_planet_lava_albedo_heat_factor(current_lava_albedo_heat)
				stage3_visuals.set_planet_atmosphere_emissive_factor(current_atmo_emissive)

			if rayfan_target_markers:
				rayfan_target_markers.set_active(true)

			# The simple, player-facing feedback banner -- no internal tuning
			# numbers exposed here (Numpad tuning has its own dedicated debug-
			# only banners, see _adjust_rayfan_*).
			if show_feedback:
				_show_banner("RAY-FAN: ON", Color(0.3, 2.0, 2.5), 1.2)

	if show_feedback and previous_mode != current_rayfan_mode:
		if previous_mode == RayFanMode.OFF and current_rayfan_mode == RayFanMode.RETINA_PROTECTION:
			_play_voice(sound_rayfan_visor_on)
		else:
			_play_voice(sound_rayfan_view_change)

	_update_rayfan_hud()

# Shared visor Lens/Frame transform + opacity application (RETINA_PROTECTION
# and TARGET_VISION currently use the same mask scale/offset and lens opacity).
# RAY-FAN DROP REUSE CUT: reuses the same drop-from-above entrance language
# Hero Moment 1 introduced, instead of popping the visor into place
# instantly, for every normal V-driven activation -- including Hero Moment
# 1's own first activation, since the visor is never pre-shown before that
# press anymore (see _start_hm1_rayfan_wait_for_v).
func _apply_rayfan_visor_transform(mask_scale: float, mask_offset_y: float, lens_opacity: float) -> void:
	_animate_rayfan_visor_drop_in(mask_scale, mask_offset_y, lens_opacity)

# RAY-FAN DROP REUSE CUT: the single shared "visor drops from above and
# settles" animation -- reused as-is by both Hero Moment 1's one-shot
# narrative entrance and every normal V-driven RETINA_PROTECTION/
# TARGET_VISION activation, so there is exactly one implementation instead of
# two that could drift. CUT 2: the actual drop/snap mechanics now live in the
# shared RayFanVisual helper (also used by FortressStage) -- this stays a
# thin wrapper so existing call sites (including this function's own
# recursive-looking default-duration call from _apply_rayfan_visor_transform
# above) don't need to change.
func _animate_rayfan_visor_drop_in(mask_scale: float, mask_offset_y: float, lens_opacity: float, duration: float = HM1_RAYFAN_VISOR_ENTRANCE_DURATION, on_finished: Callable = Callable()) -> void:
	rayfan_visor_drop_tween = RayFanVisual.drop_in_visor(self, rayfan_lens_rect, rayfan_frame_rect, tex_rayfan_lens, tex_rayfan_frame,
		mask_scale, mask_offset_y, lens_opacity, duration, rayfan_visor_drop_tween, on_finished)

func _adjust_rayfan_wire_energy(delta: float) -> void:
	if current_rayfan_mode != RayFanMode.RETINA_PROTECTION:
		return
	rayfan_tuned_wire_energy = clampf(snappedf(rayfan_tuned_wire_energy + delta, 0.01), RAYFAN_MIN_WIRE_ENERGY, RAYFAN_MAX_WIRE_ENERGY)
	rayfan_enemy_wire_energy = rayfan_tuned_wire_energy
	_apply_enemy_rayfan_visual_state_to_all(rayfan_enemy_energy_attenuation, rayfan_enemy_wire_energy, rayfan_enemy_wire_color_override)
	_update_rayfan_hud()
	_show_banner("RAY-FAN WIRE: %.2f" % rayfan_enemy_wire_energy, Color(0.3, 2.2, 2.5), 0.8)

func _adjust_rayfan_lens_opacity(delta: float) -> void:
	if current_rayfan_mode != RayFanMode.RETINA_PROTECTION:
		return
	rayfan_tuned_lens_opacity = clampf(snappedf(rayfan_tuned_lens_opacity + delta, 0.01), RAYFAN_MIN_LENS_OPACITY, RAYFAN_MAX_LENS_OPACITY)
	if rayfan_lens_rect:
		rayfan_lens_rect.modulate.a = rayfan_tuned_lens_opacity
	_update_rayfan_hud()
	_show_banner("RAY-FAN LENS: %.2f" % rayfan_tuned_lens_opacity, Color(0.3, 2.2, 2.5), 0.8)

func _adjust_rayfan_lava_emissive(delta: float) -> void:
	if current_rayfan_mode != RayFanMode.RETINA_PROTECTION:
		return
	rayfan_tuned_lava_emissive = clampf(snappedf(rayfan_tuned_lava_emissive + delta, 0.01), RAYFAN_MIN_LAVA_EMISSIVE, RAYFAN_MAX_LAVA_EMISSIVE)
	current_lava_emissive = rayfan_tuned_lava_emissive
	if stage3_visuals and is_instance_valid(stage3_visuals):
		stage3_visuals.set_planet_lava_emissive_factor(current_lava_emissive)
	_update_rayfan_hud()
	_show_banner("RAY-FAN LAVA EMISSIVE: %.2f" % current_lava_emissive, Color(0.3, 2.2, 2.5), 0.8)

func _adjust_rayfan_lava_albedo_heat(delta: float) -> void:
	if current_rayfan_mode != RayFanMode.RETINA_PROTECTION:
		return
	rayfan_tuned_lava_albedo_heat = clampf(snappedf(rayfan_tuned_lava_albedo_heat + delta, 0.01), RAYFAN_MIN_LAVA_ALBEDO_HEAT, RAYFAN_MAX_LAVA_ALBEDO_HEAT)
	current_lava_albedo_heat = rayfan_tuned_lava_albedo_heat
	if stage3_visuals and is_instance_valid(stage3_visuals):
		stage3_visuals.set_planet_lava_albedo_heat_factor(current_lava_albedo_heat)
	_update_rayfan_hud()
	_show_banner("RAY-FAN LAVA ALBEDO HEAT: %.2f" % current_lava_albedo_heat, Color(0.3, 2.2, 2.5), 0.8)

func _apply_enemy_rayfan_visual_state_to_all(panel_attenuation: float, wire_energy: float, wire_color_override = null) -> void:
	RayFanVisual.apply_enemy_visual_state(targets_root, panel_attenuation, wire_energy, wire_color_override)

func _apply_enemy_energy_attenuation_to_all(attenuation: float) -> void:
	_apply_enemy_rayfan_visual_state_to_all(attenuation, 1.0 + (4.5 - 1.0) * attenuation)

# RELEASE POLISH CUT 2 (DEBUG HYGIENE): this is a developer tuning readout
# (raw internal values + Numpad key hints) -- never shown to a normal player,
# only while debug_mode_enabled (F11) is on, exactly like the Numpad tuning
# inputs themselves (see _handle_debug_input).
func _update_rayfan_hud() -> void:
	if not rayfan_hud_label:
		return
	if not debug_mode_enabled:
		rayfan_hud_label.visible = false
		return
	match current_rayfan_mode:
		RayFanMode.OFF:
			rayfan_hud_label.visible = false
		RayFanMode.RETINA_PROTECTION:
			rayfan_hud_label.text = "RAY-FAN: ON\nPANELS: 25%%\nWIRE:   %.2f [NUM - / *]\nLENS:   %.2f [NUM 4 / 5]\nLAVA E: %.2f [NUM 1 / 2]\nLAVA A: %.2f [NUM 7 / 8]\nATMO:   %.2f\n[ V: TOGGLE ]" % [
				rayfan_enemy_wire_energy,
				rayfan_tuned_lens_opacity,
				current_lava_emissive,
				current_lava_albedo_heat,
				current_atmo_emissive
			]
			rayfan_hud_label.visible = true
