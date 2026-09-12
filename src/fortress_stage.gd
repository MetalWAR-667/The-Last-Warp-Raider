extends Node3D
class_name FortressStage

# ==============================================================================
# THE LAST WARP RAIDER — FORTRESS RUN
# CUT 0N — PRODUCTION INTEGRATION I
#
# Production Fortress Scene reusing authoritative game systems:
# - PlayerShip (Movement, Fire, Shield, Hull, Power Tiers I/II/III, Roll, Invulnerability)
# - AimReticle (2D vector reticle, target lock feedback)
# - Reticle3DMarker (3D centroid aiming indicator)
# - Layer 16 Physics Ray Query Target Picking
# - Production Gameplay HUD & ScreenHitFlash
# - HostileBullet & Damage Contract
# - Fortress Structural Grammar (HAZARD @ 160 u/s vs ARMED @ 60 u/s)
# - One-Time Real Host Velocity Inheritance (muzzle 38 u/s)
#
# Background Visual Note:
# TEMPORARY_REFERENCE_VISUAL
# DO_NOT_SHIP
# References study shader until clean-room production Fortress shader is built.
# ==============================================================================

const HAZARD_SETPIECE_SPEED: float = 160.0 # Validated fast spatial dodge pressure (VERTICAL / HORIZONTAL)
const DIAGONAL_X_SPEED: float = 60.0       # Validated slower approach for spatial reading of X (CUT 0S)
const ARMED_SETPIECE_SPEED: float = 60.0   # Validated slow armed combat pressure

# CUT 0V — Dynamic global travel speed (visual tunnel motion dramaturgy only;
# fully independent of the validated structural approach speeds above).
# CUT 0V.4 speed palette (temporary authoring/test values, not sacred constants):
const TRAVEL_SPEED_SLOW: float = 60.0
const TRAVEL_SPEED_CRUISE: float = 120.0
const TRAVEL_SPEED_FAST: float = 250.0
const TRAVEL_SPEED_VERY_FAST: float = 500.0
const TRAVEL_SPEED_EXTREME: float = 800.0
const TRAVEL_SPEED_INSANE: float = 1000.0 # DEBUG-ONLY ceiling test — not authored choreography unless Metal approves it
const TRAVEL_SPEED_NORMAL: float = TRAVEL_SPEED_CRUISE # Baseline: matches the original fixed TIME * 0.8 tunnel rate

# CUT 0V.4: DEBUG [-]/[=] fixed-step speed nudging (only active while a debug override is set).
const DEBUG_SPEED_STEP: float = 50.0
const DEBUG_SPEED_MIN: float = 20.0
const DEBUG_SPEED_MAX: float = TRAVEL_SPEED_INSANE

# CUT 0V.3: `travel_z_offset` is subtracted from the shader's `p.z` directly —
# a true world-space depth translation of the sampled tunnel structure,
# uniform across every pixel regardless of ray direction. (CUT 0V.1 instead
# seeded the raymarch accumulator `d`; CUT 0V.2's audit found that caused
# anisotropic per-ray warp and coupled travel speed to curve/twist strength,
# since both are themselves `d`-driven. `d` is back to a plain 0.0 seed in the
# shader, untouched by travel speed.) Grows at TRAVEL_Z_OFFSET_RATE units/sec
# at the TRAVEL_SPEED_NORMAL baseline.
const TRAVEL_Z_OFFSET_RATE: float = 1.5
# CUT 0V.3a: NO wrap. CUT 0V.3 wrapped `travel_z_offset` every 9.0 units on the
# theory that an exact multiple of the hull's `round(p/0.9)` fold period would
# be a seamless reset. That reasoning was wrong: `round(p/0.9)` does shift by
# an exact integer N under a 0.9-multiple offset change, but the shader then
# takes `sin()` of that integer (`sin(round(p/0.9))`), and sin(k - N) != sin(k)
# for generic integer N — sine's period (2*PI) doesn't divide evenly into
# integers, so the "seamless" wrap was never actually seamless. Manual video
# review confirmed a periodic visible pop at each wrap. Measured via an
# automated frame-diff harness: with the wrap, every reset (e.g. offset ~8.8 ->
# ~0.0) produced a mean-pixel-diff spike roughly 2x the surrounding baseline;
# with the wrap removed, no such spike recurs. A ~250s continuous run at 220
# u/s (production ceiling) reached travel_z_offset ~692 with no palette drift,
# geometry instability, or precision artifacts — float32 headroom is not a
# concern at this scale (per-frame increments stay orders of magnitude above
# the ULP even after an hour of continuous play). So `travel_z_offset` is left
# to grow unbounded; do not reintroduce wrapping without a measured long-run
# problem to justify it.

# CUT 0V.4 — AUTHORED MUSIC-SYNCED SPEED CHOREOGRAPHY (first-pass playtest map,
# NOT a final music contract — Metal will retime this by ear later).
# Clocked directly off music_player.get_playback_position() every frame (see
# _process_travel_speed) rather than a free-running local timer, so the
# sequence can never drift away from give_back_my_beer_fortress_level_finalcut.wav
# and always resumes at the correct phase after any reset or debug override.
# Each phase eases smoothly ([start, end) seconds of MUSIC time) from `from` to
# `to` via smoothstep; a "hold" is simply a phase where from == to. Grammar is
# deliberately non-monotonic (accelerate -> hold -> brake -> breathe -> build
# again -> release -> final send) so contrast, not a constant climb, sells the
# speed. After the last phase's end (matches the existing 03:30 final-section
# diagnostic marker), speed holds at the last authored value — no Hero Moment
# or post-03:30 behavior is implemented in this cut.
const CHOREOGRAPHY_PHASES: Array[Dictionary] = [
	{"name": "BREACH_BUILD_1",   "start": 0.0,   "end": 10.0,  "from": 60.0,  "to": 120.0},
	{"name": "BREACH_BUILD_2",   "start": 10.0,  "end": 20.0,  "from": 120.0, "to": 200.0},
	{"name": "FIRST_PRESSURE",   "start": 20.0,  "end": 33.0,  "from": 200.0, "to": 350.0},
	{"name": "FIRST_HOLD",       "start": 33.0,  "end": 45.0,  "from": 350.0, "to": 350.0},
	{"name": "BRAKE_BREATH",     "start": 45.0,  "end": 60.0,  "from": 350.0, "to": 80.0},
	{"name": "SECOND_BUILD_1",   "start": 60.0,  "end": 75.0,  "from": 80.0,  "to": 250.0},
	{"name": "SECOND_BUILD_2",   "start": 75.0,  "end": 90.0,  "from": 250.0, "to": 450.0},
	{"name": "FAST_HOLD",        "start": 90.0,  "end": 105.0, "from": 450.0, "to": 500.0},
	{"name": "RELEASE",          "start": 105.0, "end": 120.0, "from": 500.0, "to": 120.0},
	{"name": "HARD_BUILD_1",     "start": 120.0, "end": 135.0, "from": 120.0, "to": 350.0},
	{"name": "HARD_BUILD_2",     "start": 135.0, "end": 150.0, "from": 350.0, "to": 550.0},
	{"name": "BREATH_TENSION",   "start": 150.0, "end": 165.0, "from": 550.0, "to": 100.0},
	{"name": "FINAL_BUILD_1",    "start": 165.0, "end": 177.5, "from": 100.0, "to": 500.0},
	{"name": "FINAL_BUILD_2",    "start": 177.5, "end": 190.0, "from": 500.0, "to": 650.0},
	{"name": "FULL_SEND",        "start": 190.0, "end": 210.0, "from": 650.0, "to": 800.0},
]

# Encounter Group Selection
enum EncounterGroup {
	DYNAMIC = 0,
	FORCE_HAZARD = 1,
	FORCE_ARMED_V = 2,
	FORCE_ARMED_H = 3,
	FORCE_AERIAL_RAIDER = 4,
	FORCE_AERIAL_SQUADRON = 5,
	# Backward-compatible aliases for prior test configurations
	FORCE_ARMED_V_RAIDER = 4,
	FORCE_ARMED_V_SQUADRON = 5,
	FORCE_ARMED_H_RAIDER = 6,
	FORCE_ARMED_H_SQUADRON = 7
}
@export var debug_encounter_group: EncounterGroup = EncounterGroup.DYNAMIC:
	set(val):
		debug_encounter_group = val
		_plan_next_structural_encounter()

enum TrackState { WAITING = 0, ACTIVE = 1 }
const SetpieceState = TrackState

enum ActiveGroup { HAZARD = 0, ARMED = 1 }
var current_active_group: ActiveGroup = ActiveGroup.HAZARD
var last_aerial_variant_str: String = "NONE"

var target_scene = preload("res://src/greybox_target.tscn")

# Tunable Parameters
@export var aim_depth: float = 40.0
@export var debug_rng_seed: int = -1

const TUNNEL_RADIUS: float = 15.5
const SPAWN_Z: float = -220.0
const DESPAWN_Z: float = 20.0
const SETPIECE_SPACING: float = 150.0

const MIN_SETPIECE_PIECES: int = 1
const MAX_SETPIECE_PIECES: int = 3

# Structure Cooldown Track (1.0–3.0s continuous pressure cadence)
const MIN_STRUCTURE_COOLDOWN_SEC: float = 0.25
const MAX_STRUCTURE_COOLDOWN_SEC: float = 1.0
const MIN_COOLDOWN_SEC: float = MIN_STRUCTURE_COOLDOWN_SEC
const MAX_COOLDOWN_SEC: float = MAX_STRUCTURE_COOLDOWN_SEC

# Aerial Cooldown Track (4.0–7.0s baseline)
const MIN_AERIAL_COOLDOWN_SEC: float = 4.0
const MAX_AERIAL_COOLDOWN_SEC: float = 7.0

const HORIZONTAL_MIN_Y: float = -3.5
const HORIZONTAL_MAX_Y: float = 3.5
const MIN_HORIZONTAL_Y_DELTA: float = 2.0
const MAX_HORIZONTAL_Y_RETRIES: int = 6

enum CurveMode { STRAIGHT = 0, LEFT = 1, RIGHT = 2 }
enum TwistMode { OFF = 0, MODERATE = 1, STRONG = 2 }
var curve_mode: CurveMode = CurveMode.STRAIGHT # derived each frame from curve_amount_target's sign (see _process_curve_choreography)
var twist_mode: TwistMode = TwistMode.OFF

# CUT 0W — FALSE CURVES AS STRUCTURAL BREATHING SECTORS.
# Curves are visual only: PlayerShip/Camera3D/aim/reticle/collision coordinates
# are never touched. The shader's `curve_amount` uniform (continuous, signed)
# is driven here by a smoothstep-eased ENTER/HOLD/EXIT envelope so it never
# snaps; structural spawning is suppressed based on this CONTINUOUS amplitude
# (a threshold check), not a discrete enum, so a setpiece can't spawn while
# the tunnel is still visibly mid-bend (see are_structural_setpieces_allowed).
const CURVE_TARGET_AMOUNT: float = 0.45 # validated study target (shader-study CURVE_STRENGTH_REFERENCE)
const CURVE_TRANSITION_DURATION: float = 1.25 # ENTER/EXIT ease time, ~1.0-1.5s per spec
const CURVE_ACTIVE_THRESHOLD: float = 0.05 # abs(curve_amount) at/under this = "structurally straight"

# Temporary deterministic TEST sequence only (NOT final music choreography —
# that belongs to a later Fortress choreography pass): STRAIGHT -> LEFT
# (enter+hold+exit) -> STRAIGHT -> RIGHT (enter+hold+exit) -> repeat. This is
# a local free-running clock, independent of CUT 0V.4's music-driven speed
# choreography (which this cut does not touch).
const CURVE_STRAIGHT_DURATION: float = 10.0
const CURVE_SEGMENT_HOLD_DURATION: float = 5.0 # target stays non-zero this long; true full-amplitude hold ~= this minus CURVE_TRANSITION_DURATION (~3.75s, within the 3-5s spec range)
const CURVE_TEST_CYCLE_DURATION: float = (CURVE_STRAIGHT_DURATION + CURVE_SEGMENT_HOLD_DURATION) * 2.0

const DEBUG_CURVE_NONE: int = -99 # sentinel: no override, follow the automatic test sequence

var curve_amount_target: float = 0.0
var curve_current_amount: float = 0.0
var curve_transition_start_amount: float = 0.0
var curve_transition_start_time: float = 0.0
var _curve_elapsed_clock: float = 0.0 # monotonic; never wrapped, used only for transition timing
var curve_test_time: float = 0.0 # wrapped every CURVE_TEST_CYCLE_DURATION; drives the auto test sequence
var curve_phase_name: String = "STRAIGHT"
var debug_force_curve_dir: int = DEBUG_CURVE_NONE # -1=LEFT, 0=STRAIGHT, 1=RIGHT, DEBUG_CURVE_NONE=auto sequence

# Independent Structure Track State
var structure_state: TrackState = TrackState.WAITING
var setpiece_state: TrackState:
	get:
		return structure_state
	set(val):
		structure_state = val

var structure_cooldown_timer: float = 0.0
var structure_cooldown_target: float = 0.0
var cooldown_timer: float:
	get:
		return structure_cooldown_timer
	set(val):
		structure_cooldown_timer = val

var current_setpiece_speed: float = 160.0
var current_setpiece_has_turret: bool = false

# Cut 0T: Pre-planned Structure State & Anti-Starvation Guard
var x_starvation_count: int = 0
var planned_is_armed: bool = false
var planned_has_diagonal_x: bool = false
var planned_structural_types: Array[String] = []
var planned_summary_str: String = "PENDING"
var planned_pieces_data: Array[Dictionary] = []

# Independent Aerial Track State
var aerial_state: TrackState = TrackState.WAITING
var aerial_cooldown_timer: float = 0.0
var aerial_cooldown_target: float = 0.0
var active_aerial_enemies: Array[GreyboxTarget] = []

# Music Authority
var music_player: AudioStreamPlayer = null

# Diagnostic Pressure Tracking (Cut 0R)
var no_pressure_time: float = 0.0

# CUT 0V.4 — Dynamic Travel Speed State (music-clocked; no local sequence timer)
var current_travel_speed: float = TRAVEL_SPEED_SLOW
var travel_speed_target: float = TRAVEL_SPEED_CRUISE
var travel_speed_phase_name: String = CHOREOGRAPHY_PHASES[0]["name"]
var travel_z_offset: float = 0.0

# DEBUG ONLY: forces current_travel_speed to a fixed value, bypassing the
# authored choreography entirely. -1.0 = no override (resume music choreography).
var debug_force_travel_speed: float = -1.0

# HUD Styling Constants (matching greybox_arena authority)
const STRUCTURAL_PURPLE = Color(0.85, 0.45, 1.0, 1.0)
const HUD_GLOW_TINT = Color(0.9, 0.35, 1.0, 1.0)
const HUD_GLOW_BASE_ALPHA = 0.35
const HUD_GLOW_AMPLITUDE = 0.35
const HUD_GLOW_SPEED = 2.5

# Scene Nodes
@onready var camera: Camera3D = $Camera3D
@onready var player: PlayerShip = $PlayerShip
@onready var reticle_ui: AimReticle = $CanvasLayer/AimReticle
@onready var reticle_3d_marker: MeshInstance3D = $Reticle3DMarker
@onready var screen_hit_flash: ColorRect = $CanvasLayer/ScreenHitFlash
@onready var fullscreen_quad: MeshInstance3D = $FullscreenQuad
@onready var hazard_container: Node3D = $HazardContainer
@onready var targets_root: Node3D = $Targets if has_node("Targets") else null

# HUD Nodes
@onready var stage_label: Label = $CanvasLayer/StageLabel
@onready var wave_label: Label = $CanvasLayer/WaveLabel
@onready var score_label: Label = $CanvasLayer/ScoreLabel
@onready var power_label: Label = $CanvasLayer/PowerLabel
@onready var power_bar: ProgressBar = $CanvasLayer/PowerBar
@onready var roll_label: Label = $CanvasLayer/RollLabel
@onready var debug_label: Label = $CanvasLayer/DebugLabel

var mat_hull: ShaderMaterial
var reticle_3d_mat: StandardMaterial3D

# --- Obstacle Materials ---
var mat_obstacle_body: StandardMaterial3D
var mat_obstacle_panel: StandardMaterial3D
var mat_hazard_red: StandardMaterial3D
var mat_hazard_amber: StandardMaterial3D
var mat_hazard_cyan: StandardMaterial3D

class ActivePiece:
	var node: Node3D
	var type: String = ""
	var target_y: float = 0.0
	var spawn_z: float = 0.0

var active_pieces: Array[ActivePiece] = []
var current_setpiece_count: int = 0
var total_setpieces_spawned: int = 0
var last_completed_setpiece_summary: String = "None"
var current_score: int = 0

# Aiming & Target Lock
var is_screen_target_picked: bool = false
var current_picked_target: GreyboxTarget = null
var picked_target_info_str: String = "TARGET: NONE | AIM_PLANE"

var _rng := RandomNumberGenerator.new()

# Frame time sampling for diagnostic HUD
const SAMPLE_BUFFER_SIZE: int = 90
var frame_time_samples: Array[float] = []
var sample_insert_idx: int = 0
var show_debug_hud: bool = false

func _ready() -> void:
	if debug_rng_seed >= 0:
		_rng.seed = debug_rng_seed
	else:
		_rng.randomize()

	# Production mouse mode & cursor authority: disable arcade cursor overlay and ensure mouse is visible
	ArcadeCursor.disable()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	_init_hull_material()
	_init_obstacle_materials()
	_init_reticle_3d()
	_setup_player()
	_init_canonical_aim()

	# Initialize independent cooldown tracks
	structure_cooldown_target = _rng.randf_range(MIN_STRUCTURE_COOLDOWN_SEC, MAX_STRUCTURE_COOLDOWN_SEC)
	structure_cooldown_timer = structure_cooldown_target
	structure_state = TrackState.WAITING

	aerial_cooldown_target = _rng.randf_range(MIN_AERIAL_COOLDOWN_SEC, MAX_AERIAL_COOLDOWN_SEC)
	aerial_cooldown_timer = aerial_cooldown_target
	aerial_state = TrackState.WAITING

	_init_music()
	_plan_next_structural_encounter()
	_reset_travel_speed_sequence()
	_reset_curve_sequence()

func _init_music() -> void:
	if not music_player:
		music_player = AudioStreamPlayer.new()
		music_player.name = "FortressMusicPlayer"
		music_player.bus = &"Master"
		var stream = preload("res://assets/sound/music/give_back_my_beer_fortress_level_finalcut.wav")
		if stream is AudioStreamWAV:
			stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
		music_player.stream = stream
		add_child(music_player)
	music_player.play(0.0)

func _init_hull_material() -> void:
	# ==========================================================================
	# TEMPORARY_REFERENCE_VISUAL
	# DO_NOT_SHIP
	# Visual placeholder from reference research study. Clean-room shader pending.
	# ==========================================================================
	mat_hull = ShaderMaterial.new()
	mat_hull.shader = preload("res://reference_shaders/test_reference_heavy_oval_industrial.gdshader")

	# Validated conduit baseline calibration
	mat_hull.set_shader_parameter("tube_magenta_angle", -2.450)
	mat_hull.set_shader_parameter("tube_orange_angle", -0.690)
	mat_hull.set_shader_parameter("tube_cyan_angle", 0.690)
	mat_hull.set_shader_parameter("tube_green_angle", 2.480)
	mat_hull.set_shader_parameter("tube_magenta_width", 0.095)
	mat_hull.set_shader_parameter("tube_orange_width", 0.095)
	mat_hull.set_shader_parameter("tube_cyan_width", 0.095)
	mat_hull.set_shader_parameter("tube_green_width", 0.095)
	mat_hull.set_shader_parameter("industrial_pass_enabled", true)

	_apply_curve_twist()
	if fullscreen_quad:
		fullscreen_quad.material_override = mat_hull

func _apply_curve_twist() -> void:
	if mat_hull:
		mat_hull.set_shader_parameter("curve_mode", int(curve_mode))
		mat_hull.set_shader_parameter("twist_mode", int(twist_mode))

# CUT 0W: gated on the CONTINUOUS curve amplitude, not the discrete curve_mode
# enum — a setpiece must not spawn while the tunnel is still visibly mid-bend
# during the ENTER/EXIT ease, which a pure enum check can't see.
func are_structural_setpieces_allowed() -> bool:
	return absf(curve_current_amount) <= CURVE_ACTIVE_THRESHOLD

# ==============================================================================
# CUT 0W — FALSE CURVE CHOREOGRAPHY (structural breathing sectors)
# ==============================================================================

func _reset_curve_sequence() -> void:
	curve_test_time = 0.0
	_curve_elapsed_clock = 0.0
	curve_amount_target = 0.0
	curve_current_amount = 0.0
	curve_transition_start_amount = 0.0
	curve_transition_start_time = 0.0
	curve_mode = CurveMode.STRAIGHT
	curve_phase_name = "STRAIGHT"
	debug_force_curve_dir = DEBUG_CURVE_NONE
	if mat_hull:
		mat_hull.set_shader_parameter("curve_amount", 0.0)
		mat_hull.set_shader_parameter("curve_mode", int(curve_mode))

# Pure function of the wrapped local test-sequence clock -> {target, phase}.
# STRAIGHT(10s) -> LEFT hold-window(5s) -> STRAIGHT(10s) -> RIGHT hold-window(5s) -> repeat.
# The actual ENTER/HOLD/EXIT shaping is NOT encoded here: it falls out of the
# shared smoothstep transition in _process_curve_choreography reacting to this
# step function's target changes, so entering/leaving a hold-window eases
# smoothly rather than needing separate per-phase easing math.
func _evaluate_curve_test_segment(t: float) -> Dictionary:
	if t < CURVE_STRAIGHT_DURATION:
		return {"target": 0.0, "phase": "STRAIGHT"}
	var t2 = t - CURVE_STRAIGHT_DURATION
	if t2 < CURVE_SEGMENT_HOLD_DURATION:
		return {"target": -CURVE_TARGET_AMOUNT, "phase": "LEFT"}
	t2 -= CURVE_SEGMENT_HOLD_DURATION
	if t2 < CURVE_STRAIGHT_DURATION:
		return {"target": 0.0, "phase": "STRAIGHT"}
	t2 -= CURVE_STRAIGHT_DURATION
	if t2 < CURVE_SEGMENT_HOLD_DURATION:
		return {"target": CURVE_TARGET_AMOUNT, "phase": "RIGHT"}
	return {"target": 0.0, "phase": "STRAIGHT"} # unreachable given the fmod wrap; safe fallback

func _set_curve_target(new_target: float) -> void:
	if new_target != curve_amount_target:
		curve_transition_start_amount = curve_current_amount
		curve_transition_start_time = _curve_elapsed_clock
		curve_amount_target = new_target

func _process_curve_choreography(delta: float) -> void:
	_curve_elapsed_clock += delta

	if debug_force_curve_dir != DEBUG_CURVE_NONE:
		# DEBUG OVERRIDE — bypasses the automatic test sequence entirely, but
		# still goes through the same smoothstep transition (no snap).
		_set_curve_target(float(debug_force_curve_dir) * CURVE_TARGET_AMOUNT)
		if debug_force_curve_dir == 0:
			curve_phase_name = "DEBUG_STRAIGHT"
		elif debug_force_curve_dir < 0:
			curve_phase_name = "DEBUG_LEFT"
		else:
			curve_phase_name = "DEBUG_RIGHT"
	else:
		curve_test_time = fmod(curve_test_time + delta, CURVE_TEST_CYCLE_DURATION)
		var seg: Dictionary = _evaluate_curve_test_segment(curve_test_time)
		_set_curve_target(seg["target"])
		curve_phase_name = seg["phase"]

	var frac = clampf((_curve_elapsed_clock - curve_transition_start_time) / CURVE_TRANSITION_DURATION, 0.0, 1.0)
	var eased = frac * frac * (3.0 - 2.0 * frac) # smoothstep: no snap transitions
	curve_current_amount = lerpf(curve_transition_start_amount, curve_amount_target, eased)

	curve_mode = CurveMode.STRAIGHT if curve_amount_target == 0.0 else (CurveMode.LEFT if curve_amount_target < 0.0 else CurveMode.RIGHT)

	if mat_hull:
		mat_hull.set_shader_parameter("curve_amount", curve_current_amount)
		mat_hull.set_shader_parameter("curve_mode", int(curve_mode))

# ==============================================================================
# CUT 0V.4 — MUSIC-SYNCED TRAVEL SPEED CHOREOGRAPHY
# ==============================================================================

func _reset_travel_speed_sequence() -> void:
	# No local sequence timer to reset: the choreography clock IS
	# music_player.get_playback_position(), which music_player.play(0.0)
	# (called by _ready/[R]/F1-fresh-entry) already resets to 0:00. These
	# defensive resets just avoid a stale value being visible for one frame.
	current_travel_speed = CHOREOGRAPHY_PHASES[0]["from"]
	travel_speed_target = CHOREOGRAPHY_PHASES[0]["to"]
	travel_speed_phase_name = CHOREOGRAPHY_PHASES[0]["name"]
	travel_z_offset = 0.0
	if mat_hull:
		mat_hull.set_shader_parameter("travel_z_offset", travel_z_offset)

# Looks up the authored speed/phase for a given MUSIC-CLOCK time (seconds).
# Pure function of `music_pos` — never accumulates local state — so clearing a
# debug override always resumes exactly the phase the music is currently in,
# never phase 0.
func _evaluate_choreography_phase(music_pos: float) -> void:
	var last_phase: Dictionary = CHOREOGRAPHY_PHASES[CHOREOGRAPHY_PHASES.size() - 1]
	if music_pos >= last_phase["end"]:
		# Past the authored map (matches the existing 03:30 marker): hold the
		# final authored speed. No Hero Moment / post-03:30 behavior here.
		current_travel_speed = last_phase["to"]
		travel_speed_target = last_phase["to"]
		travel_speed_phase_name = "%s_HOLD" % last_phase["name"]
		return

	for phase in CHOREOGRAPHY_PHASES:
		var p_start: float = phase["start"]
		var p_end: float = phase["end"]
		if music_pos >= p_start and music_pos < p_end:
			var local_frac = clampf((music_pos - p_start) / (p_end - p_start), 0.0, 1.0)
			var eased = local_frac * local_frac * (3.0 - 2.0 * local_frac) # smoothstep: no snap transitions
			current_travel_speed = lerpf(phase["from"], phase["to"], eased)
			travel_speed_target = phase["to"]
			travel_speed_phase_name = phase["name"]
			return

	# Before the first phase's start (shouldn't happen; first phase starts at 0.0).
	current_travel_speed = CHOREOGRAPHY_PHASES[0]["from"]
	travel_speed_target = CHOREOGRAPHY_PHASES[0]["from"]
	travel_speed_phase_name = "PRE_BUILD"

func _process_travel_speed(delta: float) -> void:
	if debug_force_travel_speed >= 0.0:
		# DEBUG OVERRIDE — bypasses the authored choreography entirely, but does
		# NOT touch the music clock, so clearing it resumes the correct phase.
		current_travel_speed = debug_force_travel_speed
		travel_speed_target = debug_force_travel_speed
		travel_speed_phase_name = "DEBUG_OVERRIDE"
	else:
		var music_pos: float = music_player.get_playback_position() if (music_player and music_player.playing) else 0.0
		_evaluate_choreography_phase(music_pos)

	# Drive the tunnel's forward-motion visual read (see CUT 0V.3 shader note); independent of structural approach speeds.
	# CUT 0V.3a: grows unbounded, no wrap — see TRAVEL_Z_OFFSET_RATE comment above.
	travel_z_offset += delta * TRAVEL_Z_OFFSET_RATE * (current_travel_speed / TRAVEL_SPEED_NORMAL)
	if mat_hull:
		mat_hull.set_shader_parameter("travel_z_offset", travel_z_offset)

func _init_obstacle_materials() -> void:
	mat_obstacle_body = StandardMaterial3D.new()
	mat_obstacle_body.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	mat_obstacle_body.albedo_color = Color(0.16, 0.17, 0.19, 1.0)
	mat_obstacle_body.metallic = 0.35
	mat_obstacle_body.roughness = 0.55

	mat_obstacle_panel = StandardMaterial3D.new()
	mat_obstacle_panel.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	mat_obstacle_panel.albedo_color = Color(0.24, 0.26, 0.29, 1.0)
	mat_obstacle_panel.metallic = 0.4
	mat_obstacle_panel.roughness = 0.5

	mat_hazard_red = StandardMaterial3D.new()
	mat_hazard_red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_hazard_red.albedo_color = Color(2.2, 0.18, 0.12, 1.0)

	mat_hazard_amber = StandardMaterial3D.new()
	mat_hazard_amber.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_hazard_amber.albedo_color = Color(2.4, 1.9, 0.15, 1.0)

	mat_hazard_cyan = StandardMaterial3D.new()
	mat_hazard_cyan.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_hazard_cyan.albedo_color = Color(0.18, 2.2, 2.5, 1.0)

func _init_reticle_3d() -> void:
	reticle_3d_mat = StandardMaterial3D.new()
	reticle_3d_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	reticle_3d_mat.albedo_color = Color(0.4, 2.5, 1.0, 0.9)
	if reticle_3d_marker:
		reticle_3d_marker.material_override = reticle_3d_mat

func _setup_player() -> void:
	if not player:
		return
	player.position = Vector3(0.0, -2.0, 0.0)
	player.begin_engine_entrance()
	if player.current_visual and "particles_enabled" in player.current_visual:
		player.current_visual.particles_enabled = true

	# Connect Production Signals
	if not player.player_damaged.is_connected(_on_player_damaged):
		player.player_damaged.connect(_on_player_damaged)
	if not player.power_changed.is_connected(_on_power_changed):
		player.power_changed.connect(_on_power_changed)
	if not player.barrel_roll_state_changed.is_connected(_on_barrel_roll_state_changed):
		player.barrel_roll_state_changed.connect(_on_barrel_roll_state_changed)

	var hitbox = player.get_node_or_null("HitBoxArea")
	if hitbox and not hitbox.area_entered.is_connected(_on_structure_hit):
		hitbox.area_entered.connect(_on_structure_hit)

func _on_player_damaged() -> void:
	if screen_hit_flash and player:
		var flash_color = Color(0.2, 0.6, 1.0, 0.45) if player.is_shield_active else Color(1.0, 0.1, 0.1, 0.55)
		screen_hit_flash.color = flash_color
		var tween = create_tween()
		tween.tween_property(screen_hit_flash, "color:a", 0.0, 0.25)

func _on_power_changed(level: int, current_charge: float, max_charge: float) -> void:
	if power_label:
		power_label.text = "WEAPON: POWER %s" % ["I", "II", "III"][clampi(level - 1, 0, 2)]
	if power_bar:
		power_bar.max_value = max_charge
		power_bar.value = current_charge

func _on_barrel_roll_state_changed(is_rolling: bool, cooldown_left: float, _cooldown_max: float) -> void:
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

func _on_structure_hit(area: Area3D) -> void:
	if not area.is_in_group("fortress_structure"):
		return
	if player and player.has_method("take_damage"):
		player.take_damage(1)

# ==============================================================================
# PRODUCTION AIMING & RETICLE AUTHORITY
# ==============================================================================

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

	# Warp OS cursor to canonical screen position and ensure mouse is visible
	Input.warp_mouse(screen_pos)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _process_aiming_and_reticle(_delta: float, override_mouse_pos: Vector2 = Vector2.INF) -> void:
	if not camera or not player:
		return
	var mouse_pos = override_mouse_pos if override_mouse_pos != Vector2.INF else get_viewport().get_mouse_position()
	var ray_origin = camera.project_ray_origin(mouse_pos)
	var ray_dir = camera.project_ray_normal(mouse_pos)

	# 1. Physics ray query against TargetArea (Collision Layer 16)
	var space_state = get_world_3d().direct_space_state
	var ray_query = PhysicsRayQueryParameters3D.create(ray_origin, ray_origin + ray_dir * 300.0, 16)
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
			# Centroid aiming toward target
			aim_world_pos = target_obj.global_position
			var arch_name = "TURRET"
			if not (target_obj is FortressTurret):
				arch_name = ["STINGER", "RAIDER", "RAMMER", "WEAVER", "INTERCEPTOR"][clampi(target_obj.archetype, 0, 4)]
			picked_target_info_str = "TARGET: %s | Z=%.1f | LOCKED" % [arch_name, target_obj.global_position.z]

	if not has_picked_target:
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

	var is_locked = is_screen_target_picked
	if reticle_ui:
		reticle_ui.update_reticle_position(mouse_pos, is_locked)

# ==============================================================================
# OBSTACLE BUILDERS & GEOMETRY
# ==============================================================================

func _create_hazard_area(size: Vector3, offset: Vector3 = Vector3.ZERO) -> Area3D:
	var area = Area3D.new()
	area.collision_layer = 8 # Matches PlayerShip HitBoxArea mask (8)
	area.collision_mask = 0
	area.position = offset
	area.add_to_group("fortress_structure")

	var col = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = size
	col.shape = shape
	area.add_child(col)
	return area

func _add_dressed_slab(parent: Node3D, size: Vector3, pos: Vector3) -> Dictionary:
	var body = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = size
	box.material = mat_obstacle_body
	body.mesh = box
	body.position = pos
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(body)

	var panel = MeshInstance3D.new()
	var panel_mesh = BoxMesh.new()
	panel_mesh.size = Vector3(size.x * 0.65, size.y * 0.7, 0.15)
	panel_mesh.material = mat_obstacle_panel
	panel.mesh = panel_mesh
	panel.position = pos + Vector3(0.0, 0.0, size.z * 0.5 + 0.08)
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(panel)

	return {"body": body, "panel": panel}

# 1 — FULL-HEIGHT VERTICAL PILLAR
func _create_vertical_pillar(offset_x: float, width: float = 7.0, with_turret: bool = false, host_speed: float = 60.0) -> Node3D:
	var root_node = Node3D.new()
	root_node.name = "VerticalPillar"

	var beam_height = TUNNEL_RADIUS * 2.1
	var size = Vector3(width, beam_height, 3.5)
	var pos = Vector3(offset_x, 0, 0)
	_add_dressed_slab(root_node, size, pos)
	root_node.add_child(_create_hazard_area(size, pos))

	var edge_x = offset_x - (width * 0.5) if offset_x > 0 else offset_x + (width * 0.5)
	var edge = MeshInstance3D.new()
	var edge_mesh = BoxMesh.new()
	edge_mesh.size = Vector3(0.35, beam_height, 0.4)
	edge_mesh.material = mat_hazard_red
	edge.mesh = edge_mesh
	edge.position = Vector3(edge_x, 0, 1.8)
	edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root_node.add_child(edge)

	if with_turret:
		var turret_script = preload("res://src/fortress_turret.gd")
		var turret = turret_script.new()
		turret.name = "FortressTurret"
		turret.palette_theme = FortressTurret.PaletteTheme.RED
		turret.initial_stagger_delay = 0.0
		turret.host_speed = host_speed
		turret.muzzle_speed = 38.0
		turret.latest_charge_start_z = -70.0
		
		var mount_local_x = offset_x + (-width * 0.5 + 0.3 if offset_x > 0 else width * 0.5 - 0.3)
		turret.position = Vector3(mount_local_x, 0.0, 0.0)
		root_node.add_child(turret)

	return root_node

# 2 — FULL-WIDTH HORIZONTAL BEAM
func _create_horizontal_beam(offset_y: float, height: float = 4.5, with_turrets: bool = false, host_speed: float = 60.0) -> Dictionary:
	var root_node = Node3D.new()
	root_node.name = "HorizontalBeam"

	var beam_width = TUNNEL_RADIUS * 2.1
	var size = Vector3(beam_width, height, 3.5)
	var pos = Vector3(0, offset_y, 0)
	var slab = _add_dressed_slab(root_node, size, pos)
	var hazard_area = _create_hazard_area(size, pos)
	root_node.add_child(hazard_area)

	var top_edge = MeshInstance3D.new()
	var top_m = BoxMesh.new()
	top_m.size = Vector3(beam_width, 0.35, 0.4)
	top_m.material = mat_hazard_amber
	top_edge.mesh = top_m
	top_edge.position = Vector3(0, offset_y + (height * 0.5), 1.8)
	top_edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root_node.add_child(top_edge)

	var bot_edge = MeshInstance3D.new()
	var bot_m = BoxMesh.new()
	bot_m.size = Vector3(beam_width, 0.35, 0.4)
	bot_m.material = mat_hazard_amber
	bot_edge.mesh = bot_m
	bot_edge.position = Vector3(0, offset_y - (height * 0.5), 1.8)
	bot_edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root_node.add_child(bot_edge)

	var turret_l: Node3D = null
	var turret_r: Node3D = null

	if with_turrets:
		var turret_script = preload("res://src/fortress_turret.gd")
		
		var turret_left = turret_script.new()
		turret_left.name = "FortressTurret_Left"
		turret_left.palette_theme = FortressTurret.PaletteTheme.YELLOW
		turret_left.initial_stagger_delay = 0.0
		turret_left.host_speed = host_speed
		turret_left.muzzle_speed = 38.0
		turret_left.latest_charge_start_z = -70.0
		turret_left.position = Vector3(-7.5, offset_y, 0.0)
		root_node.add_child(turret_left)
		turret_l = turret_left

		var turret_right = turret_script.new()
		turret_right.name = "FortressTurret_Right"
		turret_right.palette_theme = FortressTurret.PaletteTheme.YELLOW
		turret_right.initial_stagger_delay = 0.30
		turret_right.host_speed = host_speed
		turret_right.muzzle_speed = 38.0
		turret_right.latest_charge_start_z = -70.0
		turret_right.position = Vector3(7.5, offset_y, 0.0)
		root_node.add_child(turret_right)
		turret_r = turret_right

	var body: MeshInstance3D = slab.body
	var panel: MeshInstance3D = slab.panel
	var reposition_y = func(new_y: float) -> void:
		body.position.y = new_y
		panel.position.y = new_y
		top_edge.position.y = new_y + (height * 0.5)
		bot_edge.position.y = new_y - (height * 0.5)
		hazard_area.position.y = new_y
		if turret_l and is_instance_valid(turret_l):
			turret_l.position.y = new_y
		if turret_r and is_instance_valid(turret_r):
			turret_r.position.y = new_y

	return {"node": root_node, "reposition_y": reposition_y}

# 3 — DIAGONAL X
func _create_diagonal_x(beam_thickness: float = 3.2) -> Node3D:
	var root_node = Node3D.new()
	root_node.name = "DiagonalX"

	var beam_len = TUNNEL_RADIUS * 2.8
	var depth = 3.5

	for rot_deg in [45.0, -45.0]:
		var arm = Node3D.new()
		arm.rotation.z = deg_to_rad(rot_deg)

		var size = Vector3(beam_thickness, beam_len, depth)
		_add_dressed_slab(arm, size, Vector3.ZERO)
		arm.add_child(_create_hazard_area(size, Vector3.ZERO))

		var half_w = beam_thickness * 0.5
		for side in [-1.0, 1.0]:
			var edge = MeshInstance3D.new()
			var edge_mesh = BoxMesh.new()
			edge_mesh.size = Vector3(0.35, beam_len, 0.4)
			edge_mesh.material = mat_hazard_cyan
			edge.mesh = edge_mesh
			edge.position = Vector3(side * half_w, 0.0, 1.8)
			edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			arm.add_child(edge)

		root_node.add_child(arm)

	return root_node

# ==============================================================================
# ENCOUNTER GENERATION & STATE MACHINE
# ==============================================================================

func _pick_horizontal_y(has_prev: bool, prev_y: float) -> float:
	if not has_prev:
		return clampf(_rng.randf_range(HORIZONTAL_MIN_Y, HORIZONTAL_MAX_Y), HORIZONTAL_MIN_Y, HORIZONTAL_MAX_Y)

	var candidate_y: float = 0.0
	var found_valid: bool = false

	for attempt in range(MAX_HORIZONTAL_Y_RETRIES):
		candidate_y = clampf(_rng.randf_range(HORIZONTAL_MIN_Y, HORIZONTAL_MAX_Y), HORIZONTAL_MIN_Y, HORIZONTAL_MAX_Y)
		if absf(candidate_y - prev_y) >= MIN_HORIZONTAL_Y_DELTA:
			found_valid = true
			break

	if not found_valid:
		if absf(HORIZONTAL_MAX_Y - prev_y) >= absf(HORIZONTAL_MIN_Y - prev_y):
			candidate_y = HORIZONTAL_MAX_Y
		else:
			candidate_y = HORIZONTAL_MIN_Y

	return clampf(candidate_y, HORIZONTAL_MIN_Y, HORIZONTAL_MAX_Y)

func _spawn_flying_enemy(combat_pos: Vector3, arch: GreyboxTarget.Archetype, p_id: String, phase: float = 0.0, far_spawn_z: float = -120.0, explicit_spawn_pos: Vector3 = Vector3.ZERO, s_name: String = "FAR_C", e_name: String = "MID_C", initial_curve_dir: float = 0.0) -> GreyboxTarget:
	if not target_scene:
		return null
	var t = target_scene.instantiate() as GreyboxTarget
	if targets_root:
		targets_root.add_child(t)
	else:
		add_child(t)
	t.far_spawn_z = far_spawn_z
	t.combat_depth_z = combat_pos.z
	t.is_required_target = false
	if initial_curve_dir != 0.0:
		t.curve_dir = initial_curve_dir

	t.set_archetype_and_pattern(arch, p_id, phase)

	# Connect lifecycle signals
	t.enemy_destroyed.connect(_on_enemy_destroyed)
	t.enemy_escaped.connect(_on_enemy_escaped)

	# Safe continuous ingress handoff with corridor metadata
	t.init_far_spawn(combat_pos.x, combat_pos.y, combat_pos.z, far_spawn_z, explicit_spawn_pos, s_name, e_name)
	return t

func _on_enemy_destroyed(enemy: GreyboxTarget) -> void:
	if not enemy:
		return
	if enemy is FortressTurret:
		current_score += 250
	else:
		match enemy.archetype:
			GreyboxTarget.Archetype.STINGER:
				current_score += 100
			GreyboxTarget.Archetype.RAIDER:
				current_score += 150
			_:
				current_score += 100
	if score_label:
		score_label.text = "SCORE %06d" % current_score
	_check_aerial_enemy_completion(enemy)

func _on_enemy_escaped(enemy: GreyboxTarget) -> void:
	_check_aerial_enemy_completion(enemy)

func _check_aerial_enemy_completion(enemy: GreyboxTarget) -> void:
	if aerial_state == TrackState.ACTIVE:
		active_aerial_enemies.erase(enemy)
		var valid_remaining = 0
		for e in active_aerial_enemies:
			if is_instance_valid(e) and not e.is_queued_for_deletion():
				valid_remaining += 1
		if valid_remaining == 0:
			_on_aerial_completed()

func _clear_targets() -> void:
	active_aerial_enemies.clear()
	if targets_root:
		for child in targets_root.get_children():
			targets_root.remove_child(child)
			child.queue_free()

func _spawn_next_setpiece() -> void:
	if not are_structural_setpieces_allowed():
		return
	match debug_encounter_group:
		EncounterGroup.FORCE_AERIAL_RAIDER, EncounterGroup.FORCE_AERIAL_SQUADRON:
			_spawn_aerial_encounter()
		EncounterGroup.FORCE_HAZARD, EncounterGroup.FORCE_ARMED_V, EncounterGroup.FORCE_ARMED_H:
			_spawn_structural_encounter()
		_:
			if structure_state == TrackState.WAITING:
				_spawn_structural_encounter()
			elif aerial_state == TrackState.WAITING:
				_spawn_aerial_encounter()

func _plan_next_structural_encounter() -> void:
	var is_armed: bool = false
	match debug_encounter_group:
		EncounterGroup.FORCE_HAZARD:
			is_armed = false
		EncounterGroup.FORCE_ARMED_V, EncounterGroup.FORCE_ARMED_H:
			is_armed = true
		_:
			is_armed = (_rng.randf() < 0.5)

	planned_is_armed = is_armed
	planned_pieces_data.clear()
	planned_structural_types.clear()
	var summary_types: Array[String] = []

	if not is_armed:
		# 1. HAZARD SETPIECE (1..3 pieces, 0 turrets)
		var count = _rng.randi_range(MIN_SETPIECE_PIECES, MAX_SETPIECE_PIECES)
		const HAZARD_FAMILIES = ["VERTICAL", "HORIZONTAL", "DIAGONAL_X"]
		var has_x: bool = false
		var raw_types: Array[String] = []

		for i in range(count):
			var f_idx = _rng.randi_range(0, 2)
			var p_type = HAZARD_FAMILIES[f_idx]
			if p_type == "DIAGONAL_X":
				has_x = true
			raw_types.append(p_type)

		# Cut 0T Anti-Starvation Guard:
		# After 3 completed HAZARD setpieces containing NO DIAGONAL_X, the next HAZARD setpiece MUST contain at least one DIAGONAL_X
		if x_starvation_count >= 3 and not has_x:
			raw_types[0] = "DIAGONAL_X"
			has_x = true

		planned_has_diagonal_x = has_x
		planned_structural_types = raw_types

		var prev_was_h: bool = false
		var prev_h_y: float = 0.0
		for i in range(count):
			var p_type = raw_types[i]
			var piece_dict: Dictionary = {"type": p_type, "index": i}
			match p_type:
				"HORIZONTAL":
					var chosen_y = _pick_horizontal_y(prev_was_h, prev_h_y)
					piece_dict["chosen_y"] = chosen_y
					prev_was_h = true
					prev_h_y = chosen_y
					summary_types.append("H(y=%.1f)" % chosen_y)
				"VERTICAL":
					var offset_x = 5.5 if _rng.randf() < 0.5 else -5.5
					piece_dict["offset_x"] = offset_x
					prev_was_h = false
					summary_types.append("V(x=%.1f)" % offset_x)
				"DIAGONAL_X":
					prev_was_h = false
					summary_types.append("X")
			planned_pieces_data.append(piece_dict)

		planned_summary_str = "HAZARD [%s]" % ", ".join(summary_types)

	else:
		# 2. ARMED SETPIECE (1 host structure, 1 or 2 turrets)
		planned_has_diagonal_x = false
		var pick_vertical: bool = true
		if debug_encounter_group == EncounterGroup.FORCE_ARMED_V:
			pick_vertical = true
		elif debug_encounter_group == EncounterGroup.FORCE_ARMED_H:
			pick_vertical = false
		else:
			pick_vertical = (_rng.randf() < 0.5)

		if pick_vertical:
			var offset_x = 5.5 if _rng.randf() < 0.5 else -5.5
			planned_pieces_data.append({"type": "VERTICAL_ARMED", "index": 0, "offset_x": offset_x})
			planned_structural_types.append("VERTICAL_ARMED")
			summary_types.append("V-ARMED(x=%.1f)" % offset_x)
		else:
			var chosen_y = clampf(_rng.randf_range(HORIZONTAL_MIN_Y, HORIZONTAL_MAX_Y), HORIZONTAL_MIN_Y, HORIZONTAL_MAX_Y)
			planned_pieces_data.append({"type": "HORIZONTAL_ARMED", "index": 0, "chosen_y": chosen_y})
			planned_structural_types.append("HORIZONTAL_ARMED")
			summary_types.append("H-ARMED-2x(y=%.1f)" % chosen_y)

		planned_summary_str = "ARMED [%s]" % ", ".join(summary_types)

func _spawn_structural_encounter() -> void:
	_clear_active_pieces()

	if planned_pieces_data.is_empty():
		_plan_next_structural_encounter()

	var summary_types: Array[String] = []

	if not planned_is_armed:
		# 1. HAZARD SETPIECE
		current_active_group = ActiveGroup.HAZARD
		current_setpiece_has_turret = false
		current_setpiece_count = planned_pieces_data.size()
		current_setpiece_speed = DIAGONAL_X_SPEED if planned_has_diagonal_x else HAZARD_SETPIECE_SPEED

		# Anti-starvation update on spawn:
		if planned_has_diagonal_x:
			x_starvation_count = 0
		else:
			x_starvation_count += 1

		for item in planned_pieces_data:
			var i: int = item["index"]
			var p_type: String = item["type"]
			var piece_node: Node3D = null
			var chosen_y: float = 0.0

			match p_type:
				"HORIZONTAL":
					chosen_y = item["chosen_y"]
					var built = _create_horizontal_beam(chosen_y, 4.5, false, current_setpiece_speed)
					piece_node = built["node"]
					summary_types.append("H(y=%.1f)" % chosen_y)
				"VERTICAL":
					var offset_x: float = item["offset_x"]
					piece_node = _create_vertical_pillar(offset_x, 7.0, false, current_setpiece_speed)
					summary_types.append("V(x=%.1f)" % offset_x)
				"DIAGONAL_X":
					piece_node = _create_diagonal_x()
					summary_types.append("X")

			if piece_node:
				piece_node.name = "HazardPiece_%d_%s" % [i, p_type]
				var piece_spawn_z = SPAWN_Z - float(i) * SETPIECE_SPACING
				piece_node.position = Vector3(0.0, 0.0, piece_spawn_z)
				if hazard_container:
					hazard_container.add_child(piece_node)

				var ap = ActivePiece.new()
				ap.node = piece_node
				ap.type = p_type
				ap.target_y = chosen_y
				ap.spawn_z = piece_spawn_z
				active_pieces.append(ap)

	else:
		# 2. ARMED SETPIECE (ARMED does not change or reset x_starvation_count)
		current_active_group = ActiveGroup.ARMED
		current_setpiece_speed = ARMED_SETPIECE_SPEED
		current_setpiece_has_turret = true
		current_setpiece_count = 1

		var item = planned_pieces_data[0]
		var p_type: String = item["type"]
		var piece_node: Node3D = null
		var chosen_y: float = 0.0

		if p_type == "VERTICAL_ARMED":
			var offset_x: float = item["offset_x"]
			piece_node = _create_vertical_pillar(offset_x, 7.0, true, ARMED_SETPIECE_SPEED)
			summary_types.append("V-ARMED(x=%.1f)" % offset_x)
		else:
			chosen_y = item["chosen_y"]
			var built = _create_horizontal_beam(chosen_y, 4.5, true, ARMED_SETPIECE_SPEED)
			piece_node = built["node"]
			summary_types.append("H-ARMED-2x(y=%.1f)" % chosen_y)

		if piece_node:
			piece_node.name = "ArmedPiece_0_%s" % p_type
			piece_node.position = Vector3(0.0, 0.0, SPAWN_Z)
			if hazard_container:
				hazard_container.add_child(piece_node)

			var ap = ActivePiece.new()
			ap.node = piece_node
			ap.type = p_type
			ap.target_y = chosen_y
			ap.spawn_z = SPAWN_Z
			active_pieces.append(ap)

	total_setpieces_spawned += 1
	var group_label = "HAZARD" if current_active_group == ActiveGroup.HAZARD else "ARMED"
	last_completed_setpiece_summary = "[STRUCTURAL:%s] %s" % [group_label, " -> ".join(summary_types)]
	structure_state = TrackState.ACTIVE

	# Pre-plan the next upcoming structural setpiece for live display and deterministic ready holding
	_plan_next_structural_encounter()

func _spawn_aerial_encounter() -> void:
	active_aerial_enemies.clear()

	var summary_types: Array[String] = []

	# A) Always 2x STINGER (RED)
	var stinger_pat = "stinger_strafe" if _rng.randf() < 0.5 else "stinger_diagonal"
	var s1 = _spawn_flying_enemy(
		Vector3(-6.5, 2.5, -36.0),
		GreyboxTarget.Archetype.STINGER,
		stinger_pat,
		0.0,
		-120.0,
		Vector3(-10.0, 4.0, -120.0),
		"FAR_L", "MID_L",
		1.0
	)
	if s1:
		active_aerial_enemies.append(s1)

	var s2 = _spawn_flying_enemy(
		Vector3(6.5, 2.5, -36.0),
		GreyboxTarget.Archetype.STINGER,
		stinger_pat,
		0.5,
		-120.0,
		Vector3(10.0, 4.0, -120.0),
		"FAR_R", "MID_R",
		-1.0
	)
	if s2:
		active_aerial_enemies.append(s2)

	# B) PLUS ONE variable secondary aerial component: RAIDER (~65%) OR SQUADRON (~35%)
	var spawn_squadron: bool = false
	if debug_encounter_group == EncounterGroup.FORCE_AERIAL_RAIDER:
		spawn_squadron = false
	elif debug_encounter_group == EncounterGroup.FORCE_AERIAL_SQUADRON:
		spawn_squadron = true
	else:
		spawn_squadron = (_rng.randf() >= 0.65)

	if not spawn_squadron:
		# 1x RAIDER (GREEN)
		var raider_pat = "raider_arc" if _rng.randf() < 0.5 else "raider_s_pass"
		var start_x = -12.0 if _rng.randf() < 0.5 else 12.0
		var r1 = _spawn_flying_enemy(
			Vector3(0.0, 1.5, -38.0),
			GreyboxTarget.Archetype.RAIDER,
			raider_pat,
			0.0,
			-120.0,
			Vector3(start_x, 3.5, -120.0),
			"FAR_UL" if start_x < 0 else "FAR_UR", "MID_C"
		)
		if r1:
			active_aerial_enemies.append(r1)
		last_aerial_variant_str = "RAIDER"
		summary_types.append("AIR[2x STINGER + 1x RAIDER]")
	else:
		# 1x small production squadron (2x RAIDER)
		var raider_pat = "raider_arc"
		var r1 = _spawn_flying_enemy(
			Vector3(-1.8, 1.5, -38.0),
			GreyboxTarget.Archetype.RAIDER,
			raider_pat,
			0.0,
			-120.0,
			Vector3(-13.0, 3.5, -120.0),
			"FAR_UL", "MID_L"
		)
		if r1:
			active_aerial_enemies.append(r1)
		var r2 = _spawn_flying_enemy(
			Vector3(1.8, 1.5, -38.0),
			GreyboxTarget.Archetype.RAIDER,
			raider_pat,
			0.2,
			-120.0,
			Vector3(-10.0, 3.5, -120.0),
			"FAR_UL", "MID_R"
		)
		if r2:
			active_aerial_enemies.append(r2)
		last_aerial_variant_str = "SQUADRON (2x RAIDER)"
		summary_types.append("AIR[2x STINGER + SQUADRON(2x RAIDER)]")

	aerial_state = TrackState.ACTIVE

func _clear_active_pieces() -> void:
	for ap in active_pieces:
		if is_instance_valid(ap.node):
			if ap.node.get_parent():
				ap.node.get_parent().remove_child(ap.node)
			ap.node.queue_free()
	active_pieces.clear()

func _on_structural_completed() -> void:
	_clear_active_pieces()
	current_setpiece_speed = HAZARD_SETPIECE_SPEED
	current_setpiece_has_turret = false
	structure_cooldown_target = _rng.randf_range(MIN_STRUCTURE_COOLDOWN_SEC, MAX_STRUCTURE_COOLDOWN_SEC)
	structure_cooldown_timer = structure_cooldown_target
	structure_state = TrackState.WAITING

func _on_aerial_completed() -> void:
	active_aerial_enemies.clear()
	aerial_cooldown_target = _rng.randf_range(MIN_AERIAL_COOLDOWN_SEC, MAX_AERIAL_COOLDOWN_SEC)
	aerial_cooldown_timer = aerial_cooldown_target
	aerial_state = TrackState.WAITING

func _on_setpiece_completed() -> void:
	_on_structural_completed()

func _on_encounter_completed() -> void:
	_on_structural_completed()
	_on_aerial_completed()

# ==============================================================================
# PROCESS & UPDATE
# ==============================================================================

func _process(delta: float) -> void:
	_process_aiming_and_reticle(delta)
	_process_travel_speed(delta)
	_process_curve_choreography(delta)

	# 1. Structure Track Update (Cooldown continues during curves; spawning held until allowed sector returns)
	match structure_state:
		TrackState.WAITING:
			structure_cooldown_timer = maxf(0.0, structure_cooldown_timer - delta)
			if structure_cooldown_timer <= 0.0 and are_structural_setpieces_allowed():
				if debug_encounter_group not in [EncounterGroup.FORCE_AERIAL_RAIDER, EncounterGroup.FORCE_AERIAL_SQUADRON]:
					_spawn_structural_encounter()
		TrackState.ACTIVE:
			var all_completed: bool = true
			for ap in active_pieces:
				if is_instance_valid(ap.node):
					ap.node.position.z += current_setpiece_speed * delta
					if ap.node.position.z < DESPAWN_Z:
						all_completed = false

			if all_completed and active_pieces.size() > 0:
				_on_structural_completed()

	# 2. Aerial Track Update (Runs independently; allowed during curves as active breathing sector)
	match aerial_state:
		TrackState.WAITING:
			aerial_cooldown_timer = maxf(0.0, aerial_cooldown_timer - delta)
			if aerial_cooldown_timer <= 0.0:
				if debug_encounter_group not in [EncounterGroup.FORCE_HAZARD, EncounterGroup.FORCE_ARMED_V, EncounterGroup.FORCE_ARMED_H]:
					_spawn_aerial_encounter()
		TrackState.ACTIVE:
			var valid_count = 0
			for e in active_aerial_enemies:
				if is_instance_valid(e) and not e.is_queued_for_deletion():
					valid_count += 1
			if valid_count == 0 and active_aerial_enemies.size() > 0:
				_on_aerial_completed()

	# 3. Diagnostic Pressure Tracking (Cut 0R)
	var has_active_pressure = (structure_state == TrackState.ACTIVE) or (aerial_state == TrackState.ACTIVE)
	if has_active_pressure:
		no_pressure_time = 0.0
	else:
		no_pressure_time += delta

	_record_frame_sample(delta)
	_process_hud_text()

func _process_hud_text() -> void:
	var breathe = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * HUD_GLOW_SPEED)
	var glow_alpha = clampf(HUD_GLOW_BASE_ALPHA + HUD_GLOW_AMPLITUDE * breathe, 0.0, 1.0)
	var brightness_pulse = 0.92 + 0.08 * breathe
	var glow_color = Color(HUD_GLOW_TINT.r, HUD_GLOW_TINT.g, HUD_GLOW_TINT.b, glow_alpha)

	if stage_label:
		stage_label.modulate = STRUCTURAL_PURPLE * brightness_pulse
		stage_label.add_theme_color_override("font_shadow_color", glow_color)
		stage_label.text = "FORTRESS RUN\nINFILTRATION"

	if wave_label:
		wave_label.modulate = STRUCTURAL_PURPLE * brightness_pulse
		wave_label.add_theme_color_override("font_shadow_color", glow_color)
		if not are_structural_setpieces_allowed():
			wave_label.text = "CORRIDOR: CURVE TRANSITION"
		elif structure_state == TrackState.ACTIVE and aerial_state == TrackState.ACTIVE:
			wave_label.text = "SECTOR: COMBINED ENGAGEMENT"
		elif structure_state == TrackState.ACTIVE:
			var grp_name = "HAZARD" if current_active_group == ActiveGroup.HAZARD else "ARMED"
			wave_label.text = "SECTOR: %s ENGAGEMENT" % grp_name
		elif aerial_state == TrackState.ACTIVE:
			wave_label.text = "SECTOR: AERIAL ENGAGEMENT"
		else:
			wave_label.text = "CORRIDOR: CLEAR (S:%.1fs | A:%.1fs)" % [structure_cooldown_timer, aerial_cooldown_timer]

	if score_label:
		score_label.text = "SCORE %06d" % current_score

	if debug_label and show_debug_hud:
		var avg_ms = _get_avg_frame_ms()
		var avg_fps = 1000.0 / avg_ms if avg_ms > 0.001 else 0.0
		var mode_name = ["DYNAMIC", "FORCE_HAZARD", "FORCE_ARMED_V", "FORCE_ARMED_H", "FORCE_AIR_RAIDER", "FORCE_AIR_SQUAD"][clampi(debug_encounter_group, 0, 5)]
		var curve_str = ["STRAIGHT", "LEFT", "RIGHT"][clampi(curve_mode, 0, 2)]
		var twist_str = ["OFF", "MODERATE", "STRONG"][clampi(twist_mode, 0, 2)]
		var visual_str = "%s | TWIST:%s" % [curve_str, twist_str]
		var struct_status_str = "ACTIVE" if structure_state == TrackState.ACTIVE else ("READY" if structure_cooldown_timer <= 0.0 else "COOLDOWN (%.1fs)" % structure_cooldown_timer)
		var aerial_status_str = "ACTIVE" if aerial_state == TrackState.ACTIVE else ("READY" if aerial_cooldown_timer <= 0.0 else "COOLDOWN (%.1fs)" % aerial_cooldown_timer)
		var hull_str = "HULL: %d/%d" % [player.current_hull, player.max_hull] if player else "-/-"
		var shield_str = "SHIELD: ACTIVE" if (player and player.is_shield_active) else "SHIELD: DOWN"

		var current_pos: float = music_player.get_playback_position() if (music_player and music_player.playing) else 0.0
		var stream_len: float = music_player.stream.get_length() if (music_player and music_player.stream) else 0.0
		var cur_m = int(current_pos) / 60
		var cur_s = int(current_pos) % 60
		var total_m = int(stream_len) / 60
		var total_s = int(stream_len) % 60
		var music_str = "MUSIC: %02d:%02d / %02d:%02d" % [cur_m, cur_s, total_m, total_s]

		var final_marker_str: String = ""
		if current_pos < 210.0:
			var rem = 210.0 - current_pos
			var rem_m = int(rem) / 60
			var rem_s = int(rem) % 60
			final_marker_str = "FINAL SECTION IN: %02d:%02d (MARKER: 03:30)" % [rem_m, rem_s]
		else:
			final_marker_str = "FINAL SECTION MARKER: 03:30 (ACTIVE)"

		var next_struct_str = planned_summary_str if structure_state == TrackState.WAITING else "(ACTIVE IN FLIGHT)"
		var override_str = "NONE" if debug_force_travel_speed < 0.0 else "%.0f" % debug_force_travel_speed

		debug_label.text = "FORTRESS DEBUG [F3 to Hide]\n" \
			+ "MODE: %s [1..5, 0:Dyn] | SPEED: %.0f u/s | VISUAL: %s\n" % [mode_name, current_setpiece_speed, visual_str] \
			+ "STRUCTURE: %s (CD: %.1fs) | AERIAL: %s (CD: %.1fs)\n" % [struct_status_str, structure_cooldown_timer, aerial_status_str, aerial_cooldown_timer] \
			+ "NEXT STRUCTURE: %s | X STARVATION: %d / 3\n" % [next_struct_str, x_starvation_count] \
			+ "%s | %s\n" % [music_str, final_marker_str] \
			+ "STATUS: %s | %s | %s | NO_PRESSURE: %.1fs\n" % [picked_target_info_str, shield_str, hull_str, no_pressure_time] \
			+ "TRAVEL SPEED: %.1f | SPEED TARGET: %.1f | SPEED PHASE: %s\n" % [current_travel_speed, travel_speed_target, travel_speed_phase_name] \
			+ "SPEED OVERRIDE: %s | [8]Slow60 [9]VeryFast500 [6]Extreme800 [7]Clear [-/=]Step\n" % override_str \
			+ "CURVE: %s | CURVE AMOUNT: %.3f (%s) | [K]Cycle  [=Left  ]=Right  \\=Straight  '=Auto\n" % [curve_str, curve_current_amount, curve_phase_name] \
			+ "LAST BURST: %s\n" % last_completed_setpiece_summary \
			+ "FPS: %.1f (%.2f ms) | [K] Curve (%d) | [J] Twist (%d)" % [avg_fps, avg_ms, int(curve_mode), int(twist_mode)]

func _record_frame_sample(delta: float) -> void:
	if frame_time_samples.size() < SAMPLE_BUFFER_SIZE:
		frame_time_samples.append(delta)
	else:
		frame_time_samples[sample_insert_idx] = delta
		sample_insert_idx = (sample_insert_idx + 1) % SAMPLE_BUFFER_SIZE

func _get_avg_frame_ms() -> float:
	if frame_time_samples.is_empty():
		return 0.0
	var total = 0.0
	for dt in frame_time_samples:
		total += dt
	return (total / float(frame_time_samples.size())) * 1000.0

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		# Toggle Debug Diagnostic Overlay ([F3])
		if event.keycode == KEY_F3:
			show_debug_hud = not show_debug_hud
			if debug_label:
				debug_label.visible = show_debug_hud
		# Encounter Group Hotkeys ([1]..[5], [0]: Dynamic)
		elif event.keycode == KEY_1:
			debug_encounter_group = EncounterGroup.FORCE_HAZARD
			_plan_next_structural_encounter()
		elif event.keycode == KEY_2:
			debug_encounter_group = EncounterGroup.FORCE_ARMED_V
			_plan_next_structural_encounter()
		elif event.keycode == KEY_3:
			debug_encounter_group = EncounterGroup.FORCE_ARMED_H
			_plan_next_structural_encounter()
		elif event.keycode == KEY_4:
			debug_encounter_group = EncounterGroup.FORCE_AERIAL_RAIDER
		elif event.keycode == KEY_5:
			debug_encounter_group = EncounterGroup.FORCE_AERIAL_SQUADRON
		elif event.keycode == KEY_0:
			debug_encounter_group = EncounterGroup.DYNAMIC
			_plan_next_structural_encounter()
		# Cycle Encounter Group ([T])
		elif event.keycode == KEY_T:
			debug_encounter_group = ((debug_encounter_group + 1) % 6) as EncounterGroup
			_plan_next_structural_encounter()
		# Curve Debug Cycle ([K]: Straight -> Left -> Right -> Straight)
		# CUT 0W: now activates a smooth DEBUG curve override (eases via the
		# same transition as the automatic sequence, never snaps). Does NOT by
		# itself resume the automatic test sequence — use ['] for that.
		elif event.keycode == KEY_K:
			if debug_force_curve_dir == DEBUG_CURVE_NONE or debug_force_curve_dir == 1:
				debug_force_curve_dir = 0
			elif debug_force_curve_dir == 0:
				debug_force_curve_dir = -1
			else:
				debug_force_curve_dir = 1
		# Twist Mode Cycle ([J]: Off -> Moderate -> Strong -> Off)
		elif event.keycode == KEY_J:
			twist_mode = ((twist_mode + 1) % 3) as TwistMode
			_apply_curve_twist()
		# CUT 0W DEBUG CURVE OVERRIDE — direct force, for perceptual testing only.
		# Every digit 0-9 is already bound (encounter groups / travel-speed
		# debug), so these are the nearest unused keys, grouped like the
		# travel-speed debug cluster.
		elif event.keycode == KEY_BRACKETLEFT: # [
			debug_force_curve_dir = -1 # force LEFT
		elif event.keycode == KEY_BRACKETRIGHT: # ]
			debug_force_curve_dir = 1 # force RIGHT
		elif event.keycode == KEY_BACKSLASH: # \
			debug_force_curve_dir = 0 # force STRAIGHT
		elif event.keycode == KEY_APOSTROPHE: # '
			debug_force_curve_dir = DEBUG_CURVE_NONE # clear override, resume automatic curve test sequence
		# CUT 0V.4 DEBUG TRAVEL SPEED OVERRIDE — for perceptual testing, NOT for tuning.
		# NOTE: the spec's requested [0] for EXTREME conflicts with the pre-existing
		# [0]=DYNAMIC encounter-group hotkey above, so EXTREME is bound to [6] instead
		# (the one unused digit — [1]-[5] and [0] are all already encounter-group keys).
		elif event.keycode == KEY_8:
			debug_force_travel_speed = TRAVEL_SPEED_SLOW # SLOW TEST (60)
		elif event.keycode == KEY_9:
			debug_force_travel_speed = TRAVEL_SPEED_VERY_FAST # VERY_FAST TEST (500)
		elif event.keycode == KEY_6:
			debug_force_travel_speed = TRAVEL_SPEED_EXTREME # EXTREME TEST (800) — substituted for [0], see note above
		elif event.keycode == KEY_7:
			debug_force_travel_speed = -1.0 # Clear override, resume authored music choreography
		# Optional fixed-step nudge of the current debug override (no-op unless one is active)
		elif event.keycode == KEY_MINUS:
			if debug_force_travel_speed >= 0.0:
				debug_force_travel_speed = clampf(debug_force_travel_speed - DEBUG_SPEED_STEP, DEBUG_SPEED_MIN, DEBUG_SPEED_MAX)
		elif event.keycode == KEY_EQUAL:
			if debug_force_travel_speed >= 0.0:
				debug_force_travel_speed = clampf(debug_force_travel_speed + DEBUG_SPEED_STEP, DEBUG_SPEED_MIN, DEBUG_SPEED_MAX)
		# Force Immediate Setpiece Trigger ([Space] for testing/debug)
		elif event.keycode == KEY_SPACE:
			if are_structural_setpieces_allowed():
				_spawn_next_setpiece()
		# Reset Run ([R])
		elif event.keycode == KEY_R:
			if player and player.has_method("reset_for_new_run"):
				player.reset_for_new_run()
			_clear_active_pieces()
			_clear_targets()
			x_starvation_count = 0
			current_setpiece_speed = HAZARD_SETPIECE_SPEED
			current_setpiece_has_turret = false
			structure_cooldown_target = _rng.randf_range(MIN_STRUCTURE_COOLDOWN_SEC, MAX_STRUCTURE_COOLDOWN_SEC)
			structure_cooldown_timer = structure_cooldown_target
			structure_state = TrackState.WAITING
			aerial_cooldown_target = _rng.randf_range(MIN_AERIAL_COOLDOWN_SEC, MAX_AERIAL_COOLDOWN_SEC)
			aerial_cooldown_timer = aerial_cooldown_target
			aerial_state = TrackState.WAITING
			_plan_next_structural_encounter()
			_reset_travel_speed_sequence()
			_reset_curve_sequence()
			if music_player:
				music_player.play(0.0)
