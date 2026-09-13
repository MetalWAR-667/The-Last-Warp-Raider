extends Node3D
class_name FortressStage

# CUT 0Y: explicit preload rather than relying on FortressTimelinePoint's
# global class_name registration — the global class cache is only rebuilt by
# the editor scanning the project, which a fresh headless script invocation
# (as used by the automated test suite) does not do, causing "not declared in
# the current scope" parse errors if referenced by bare class_name alone.
const FortressTimelinePoint = preload("res://src/fortress_timeline_point.gd")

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

# CUT 3: HERO MOMENT 3 -- FORTRESS INTRO. "PARTY'S OVER" plays a short beat
# after the BSO starts (see _init_music()) -- this is the ONE authoritative
# Fortress music start either way (normal HM3 run or direct F1 debug entry),
# since it lives entirely inside this scene's own _ready().
const FORTRESS_INTRO_STINGER_DELAY: float = 0.2

# CORRECTIVE MICRO-CUT (HM3 VISUAL COMPOSITION): brief, always-applied fade
# from the EntryWhiteout overlay -- purely cosmetic (input/gameplay are
# never gated on it), so direct debug entry stays immediately usable.
const FORTRESS_ENTRY_WHITEOUT_FADE_DURATION: float = 0.35

# CUT 3: RED COMBAT SHIELD -- Fortress-only VISUAL identity for the existing
# ShieldEnvelope (base_field_color/rim_color/impact_color are plain exported
# Color properties whose setters only touch shader params -- no HP, damage,
# invulnerability, regen, or collision change). Red equivalents of
# ShieldEnvelope's own default blue palette, same HDR magnitude.
const FORTRESS_SHIELD_BASE_COLOR: Color = Color(1.0, 0.08, 0.08, 1.0)
const FORTRESS_SHIELD_RIM_COLOR: Color = Color(3.0, 0.25, 0.2, 1.0)
const FORTRESS_SHIELD_IMPACT_COLOR: Color = Color(4.0, 1.2, 1.0, 1.0)

# =========================================================================
# CUT 4 — FORTRESS CORE / SINGLE STABILIZER / FINAL-SEQUENCE GATE
# "FORTRESS IS THE BOSS. THE STABILIZER IS ITS WEAK POINT. THE ESCAPE IS THE
# REWARD." Entry authority is the SAME music-clock authority the rest of the
# Fortress timeline already uses (_current_music_pos()) -- a >= threshold
# check, never frame-perfect equality, never a competing timer. One-way for
# the current run.
#
# CUT 5 — FORTRESS CLIMAX / SLOW-MO / FINAL SEQUENCE / ENDING
# Extends the same one-way local state machine to the full authored ending:
# FORTRESS_RUN -> CORE_REVEAL -> STABILIZER_ACTIVE -> CLIMACTIC_SLOWMO ->
# CORE_CRITICAL -> FORTRESS_KABOOM -> ENDING_MONTAGE -> END_HOLD. Still a
# small local enum/state extension, not a generalized architecture. The
# player's last meaningful gameplay action is destroying the Stabilizer
# (still fires fortress_core_critical exactly once, unchanged); everything
# from CORE_CRITICAL onward is authored presentation.
# =========================================================================
enum FortressFinalPhase {
	FORTRESS_RUN, CORE_REVEAL, STABILIZER_ACTIVE, CLIMACTIC_SLOWMO,
	CORE_CRITICAL, FORTRESS_KABOOM, ENDING_MONTAGE, END_HOLD
}
const CORE_ENTRY_TIME_SEC: float = 195.0 # Provisional authored entry (~03:15), tuned by Metal against the BSO
# CUT 5: Metal's playtest showed the player needs breathing room before the
# Core -- new AERIAL spawns stop a little earlier than Core entry so the
# player gets a few seconds of "pressure -> release -> light/tunnel
# spectacle -> Core" instead of pressure running right up to the reveal.
# Trivially tunable; structures/Core timing are untouched.
const AERIAL_SILENCE_TIME_SEC: float = 187.5
const CORE_REVEAL_DURATION: float = 1.5 # Brief presentational beat before the Stabilizer itself activates
const CORE_POSITION: Vector3 = Vector3(0.0, 0.0, -85.0)
# CUT 4 MANUAL VISUAL VERIFICATION FINDING: an on-axis (0,0,z) Stabilizer sat
# directly in front of the Core's own bright bloom halo and visually fused
# into it (both centered on screen at the same X/Y). Offset below/off-center
# so it reads as "one clearly separated Stabilizer target" instead of being
# lost inside the Core's glow -- confirmed via real GPU-rendered screenshot,
# not guessed.
const STABILIZER_POSITION: Vector3 = Vector3(8.5, 6.0, -38.0)

# CUT 5: objective warning + climactic slow-motion timing.
const STABILIZER_READABLE_DELAY: float = 0.5 # let the Stabilizer's own reveal settle before warning
const WARNING_TO_SLOWMO_DELAY: float = 0.5 # warning3x.wav + text register a beat before the world slows
const OBJECTIVE_LABEL_FADE_DURATION: float = 0.4
const OBJECTIVE_LABEL_VISIBLE_DURATION: float = 3.5 # readable, but never blocks aiming/never lingers forever
const CLIMACTIC_SLOWMO_FACTOR: float = 0.3 # perceptible + cinematic without breaking aim/fire feel
const CORE_CRITICAL_DURATION: float = 1.0 # short "OH SHIT" beat before the big KABOOM
const KABOOM_FLASH_DURATION: float = 0.6 # strongest flash of the game, ramps EndingWhiteout to full white
const ENDING_REVEAL_DURATION: float = 0.5 # whiteout -> end_1, mirrors the HM3/EntryWhiteout lesson: no black frame
const END_IMAGE_HOLD_DURATION: float = 3.0
const END_IMAGE_CROSSFADE_DURATION: float = 0.7

signal fortress_core_critical() # Explicit CORE_CRITICAL handoff -- the next cut's final-escape entry point

var final_phase: FortressFinalPhase = FortressFinalPhase.FORTRESS_RUN
var final_phase_elapsed: float = 0.0
var core_node: FortressCore = null
var stabilizer: FortressCoreStabilizer = null

# CUT 5 state
var _stabilizer_kill_processed: bool = false
var _warning_shown: bool = false
var _warning_hidden: bool = false
var objective_label_age: float = 0.0
var slowmo_factor: float = 1.0
var _kaboom_fired: bool = false
var ending_revealed: bool = false
var ending_crossfading: bool = false
var ending_slot_elapsed: float = 0.0
var ending_index: int = 0
var end_front: TextureRect = null
var end_back: TextureRect = null
var credits_opened: bool = false
var _credits_instance: Node = null

# RELEASE POLISH CUT 1: PLAYER DEATH / RUN FAILURE. Mirrors GreyboxArena's own
# death-sequence guard exactly (see greybox_arena.gd _on_player_lethal_condition /
# _play_player_death_sequence) so Fortress converges on the same presentation
# shape (freeze, destruction burst, brief hold, then High Score/Credits) rather
# than inventing a second Game Over implementation.
var _death_sequence_active: bool = false

# RELEASE POLISH CUT 1: PAUSE. Mirrors GreyboxArena's own mouse-mode-restore
# var exactly (see greybox_arena.gd mouse_mode_before_pause).
var mouse_mode_before_pause: int = Input.MOUSE_MODE_VISIBLE

var sound_warning3x = preload("res://assets/sound/voice/warning3x.wav")
var sound_final_explosion = preload("res://assets/sound/fx/final_explosion.wav")
const ending_textures: Array[Texture2D] = [
	preload("res://assets/Textures/end/end_1.png"),
	preload("res://assets/Textures/end/end_2.png"),
	preload("res://assets/Textures/end/end_3.png"),
	preload("res://assets/Textures/end/end_4.png"),
	preload("res://assets/Textures/end/end_5.png"),
]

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

# CUT 0X.2 — Inspector-facing tuning surface for the CUT 0X/0X.1 encounter
# presentation speed grammar. Defaults reproduce CUT 0X.1 behavior exactly;
# these exported properties ARE the runtime authority (the old hardcoded
# PRESENTATION_*/X_SLOWDOWN_DELAY_SEC constants are gone — no duplicate
# source of truth). Physical structure/enemy/projectile velocities, turret
# timing, and cooldowns are deliberately NOT exposed here — perceptual speed
# only.
@export_category("Fortress Speed Feel")
## Perceptual travel target once the X reveal delay expires (visual/perceptual
## only — never touches the physical DIAGONAL_X_SPEED).
@export_range(20.0, 200.0, 5.0) var x_slow_speed: float = 60.0
## Seconds from the X-containing encounter's ACTUAL release/spawn (not
## selection, not cooldown-ready, not curve-straightening) until deceleration
## toward X Slow Speed begins.
## NOTE: default is 6.0 (Metal's manually-tuned value going into this cut,
## already above the originally suggested 0-4 slider range) — "or_greater"
## keeps the 0-4 slider granularity for typical adjustments without silently
## clamping that default down to 4.0.
@export_range(0.0, 4.0, 0.1, "or_greater") var x_slowdown_delay: float = 6.0
## Perceptual travel target for ARMED V/H structural encounters (combat/aiming stability).
@export_range(100.0, 500.0, 10.0) var armed_speed: float = 250.0
## Perceptual travel target for UNARMED V/H HAZARD encounters (no DIAGONAL_X piece) — pure reflex/high-speed dodge.
@export_range(250.0, 1000.0, 25.0) var unarmed_hazard_speed: float = 800.0
## How long the smooth ease from the current perceived travel speed to a new
## presentation target takes (separate from X Slowdown Delay, which is WHEN
## the X braking starts — this is how long the transition itself takes).
@export_range(0.25, 4.0, 0.05) var speed_transition_time: float = 1.5

# ==============================================================================
# CUT 0Y — AUTHORED MUSIC TIMELINE (foundation)
# ==============================================================================
# Exactly 10 Inspector-editable points, clocked directly off
# music_player.get_playback_position() (see _evaluate_timeline). Each point's
# time_sec is authored BY EAR by Metal — never computed, evenly spaced, beat-
# quantized, or BPM-derived. Continuous fields (travel_speed, curve_amount,
# twist_amount) are smoothstep-interpolated between neighboring points;
# discrete fields (structure_intensity, papilla) use SEGMENT semantics — point
# N's discrete values hold from point N's time_sec until point N+1's.
#
# This is the new BASE authority for speed/curve/twist during normal
# FREE_FLIGHT play, replacing CUT 0V.4's music-phase table and CUT 0W's
# alternating curve test sequence as the primary source (those are NOT
# deleted — they remain as the legacy/base fallback used only if the timeline
# is authored with invalid — decreasing — point order). CUT 0X/0X.1's
# structural-encounter presentation safety override (clean-read speed/curve,
# and now twist) still takes priority over the timeline whenever a structural
# encounter needs to be read — timeline is DESIRED presentation, existing
# gameplay safety remains final permission to spawn. Full priority order (see
# _process_travel_speed / _process_curve_choreography / _process_twist_choreography):
#   DEBUG OVERRIDE  >  STRUCTURAL PRESENTATION SAFETY  >  AUTHORED TIMELINE  >  legacy/base fallback
#
# Placeholder defaults below are inert bootstrap values (simple round-number,
# evenly-spaced timestamps — deliberately NOT how a real author would place
# them, so their placeholder nature is obvious) so the feature works and is
# visibly demonstrable out of the box. They carry NO musical intent; Metal is
# expected to overwrite every field by ear. This is authored ONCE here as a
# literal static default, not computed at runtime.
static func _make_point(t: float, spd: float, curve: float, twist: float, intensity: FortressTimelinePoint.StructureIntensity, papilla: bool) -> FortressTimelinePoint:
	var p := FortressTimelinePoint.new()
	p.time_sec = t
	p.travel_speed = spd
	p.curve_amount = curve
	p.twist_amount = twist
	p.structure_intensity = intensity
	p.papilla = papilla
	return p

@export_category("Fortress Music Timeline")
@export var point_01: FortressTimelinePoint = _make_point(0.0,   120.0, 0.0,   0.0,  FortressTimelinePoint.StructureIntensity.NORMAL, false)
@export var point_02: FortressTimelinePoint = _make_point(20.0,  250.0, 0.0,   0.0,  FortressTimelinePoint.StructureIntensity.NORMAL, false)
@export var point_03: FortressTimelinePoint = _make_point(40.0,  350.0, -0.45, 0.0,  FortressTimelinePoint.StructureIntensity.LOW,    false)
@export var point_04: FortressTimelinePoint = _make_point(60.0,  120.0, 0.0,   0.0,  FortressTimelinePoint.StructureIntensity.HIGH,   false)
@export var point_05: FortressTimelinePoint = _make_point(80.0,  500.0, 0.45,  0.0,  FortressTimelinePoint.StructureIntensity.NORMAL, false)
@export var point_06: FortressTimelinePoint = _make_point(100.0, 250.0, 0.0,   0.06, FortressTimelinePoint.StructureIntensity.HIGH,   false)
@export var point_07: FortressTimelinePoint = _make_point(120.0, 800.0, 0.0,   0.0,  FortressTimelinePoint.StructureIntensity.HIGH,   false)
@export var point_08: FortressTimelinePoint = _make_point(140.0, 100.0, 0.0,   0.0,  FortressTimelinePoint.StructureIntensity.LOW,    false)
@export var point_09: FortressTimelinePoint = _make_point(160.0, 650.0, 0.0,   0.0,  FortressTimelinePoint.StructureIntensity.NORMAL, false)
@export var point_10: FortressTimelinePoint = _make_point(180.0, 800.0, 0.0,   0.0,  FortressTimelinePoint.StructureIntensity.HIGH,   false)
# CUT 0Z.1: point_11..point_20 double the authoring resolution so authored
# HOLD sections (two consecutive points sharing a value, e.g. curve=0.83 held
# across a whole segment) no longer compete with earlier points for the same
# 10 slots. Same inert bootstrap-placeholder convention as point_01..point_10
# above: simple round-number timestamps continuing past point_10's, carrying
# no musical intent -- Metal is expected to overwrite every field by ear.
@export var point_11: FortressTimelinePoint = _make_point(200.0, 800.0, 0.0,   0.0,  FortressTimelinePoint.StructureIntensity.NORMAL, false)
@export var point_12: FortressTimelinePoint = _make_point(220.0, 800.0, 0.0,   0.0,  FortressTimelinePoint.StructureIntensity.NORMAL, false)
@export var point_13: FortressTimelinePoint = _make_point(240.0, 800.0, 0.0,   0.0,  FortressTimelinePoint.StructureIntensity.NORMAL, false)
@export var point_14: FortressTimelinePoint = _make_point(260.0, 800.0, 0.0,   0.0,  FortressTimelinePoint.StructureIntensity.NORMAL, false)
@export var point_15: FortressTimelinePoint = _make_point(280.0, 800.0, 0.0,   0.0,  FortressTimelinePoint.StructureIntensity.NORMAL, false)
@export var point_16: FortressTimelinePoint = _make_point(300.0, 800.0, 0.0,   0.0,  FortressTimelinePoint.StructureIntensity.NORMAL, false)
@export var point_17: FortressTimelinePoint = _make_point(320.0, 800.0, 0.0,   0.0,  FortressTimelinePoint.StructureIntensity.NORMAL, false)
@export var point_18: FortressTimelinePoint = _make_point(340.0, 800.0, 0.0,   0.0,  FortressTimelinePoint.StructureIntensity.NORMAL, false)
@export var point_19: FortressTimelinePoint = _make_point(360.0, 800.0, 0.0,   0.0,  FortressTimelinePoint.StructureIntensity.NORMAL, false)
@export var point_20: FortressTimelinePoint = _make_point(380.0, 800.0, 0.0,   0.0,  FortressTimelinePoint.StructureIntensity.NORMAL, false)

const DEBUG_TWIST_NONE: float = -1.0 # sentinel: no override, follow authored/legacy twist
const TWIST_MODERATE_PRESET: float = 0.06
const TWIST_STRONG_PRESET: float = 1.6

# Structural pressure multipliers applied to the EXISTING validated cooldown
# roll (MIN/MAX_STRUCTURE_COOLDOWN_SEC) at roll time — NOT a new spawn
# director, just a scalar on the existing randf_range. NONE is handled
# separately (outright suppression), so its multiplier entry is unused/moot.
const STRUCTURE_INTENSITY_COOLDOWN_MULTIPLIER: Dictionary = {
	FortressTimelinePoint.StructureIntensity.NONE: 1.0,
	FortressTimelinePoint.StructureIntensity.LOW: 1.6,
	FortressTimelinePoint.StructureIntensity.NORMAL: 1.0,
	FortressTimelinePoint.StructureIntensity.HIGH: 0.6,
}

var timeline_points: Array[FortressTimelinePoint] = [] # built from point_01..point_20 in slot order (see _build_timeline)
var timeline_valid_order: bool = true
var timeline_invalid_reason: String = "" # CUT 0Y.1: "" when valid, else "EMPTY POINT 0N" / "INVALID RESOURCE (POINT 0N)" / "INVALID ORDER"
var timeline_segment_label: String = "P01"
# CUT 0Z.2: diagnostic-only bookkeeping (F3 display), set alongside the
# existing resolution logic in _evaluate_timeline but never read by it or by
# any presentation/gameplay code -- purely for Metal to see which point is
# active, what's next, and the segment's real start/end seconds.
var timeline_current_point_index: int = 0 # 0-based index into timeline_points
var timeline_next_point_index: int = -1 # -1 when there is no next point (HOLD past the last point, or invalid)
var timeline_segment_start_time: float = 0.0
var timeline_segment_end_time: float = 0.0 # equals start_time when holding at/past the last point (no next point)
var timeline_target_speed: float = 120.0
var timeline_target_curve: float = 0.0
var timeline_target_twist: float = 0.0
var timeline_structure_intensity: FortressTimelinePoint.StructureIntensity = FortressTimelinePoint.StructureIntensity.NORMAL
var timeline_papilla: bool = false

# CUT 0Z: PAPILLA is Metal's name for the existing strong-twist distortion
# effect (TWIST_STRONG_PRESET, the same value the [J] DEBUG cycle's "Strong"
# option already drives) — NOT a separate shader effect and NOT "extreme
# twist" typed by hand into a point's own twist_amount. resolved_papilla is
# the one final ON/OFF authority (DEBUG > TIMELINE > LEGACY-always-OFF); when
# ON it forces the SAME twist target pipeline to TWIST_STRONG_PRESET,
# overriding that segment's own authored twist_amount for the duration.
var resolved_papilla: bool = false
var papilla_source: String = "LEGACY"

var debug_force_twist_amount: float = DEBUG_TWIST_NONE
var twist_amount_target: float = 0.0
var twist_current_amount: float = 0.0
var twist_transition_start_amount: float = 0.0
var twist_transition_start_time: float = 0.0
var _twist_elapsed_clock: float = 0.0
var _twist_active_source: String = "" # CUT 0Y.2: which branch last drove twist_amount_target (see _set_twist_target)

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
# CUT 0Y: twist is now a real, timeline-authored continuous value (previously
# always OFF/0.0), so it can now ALSO make a structure unreadable the same way
# curve can — extend the exact same clean-read gate to it.
const TWIST_ACTIVE_THRESHOLD: float = 0.03 # twist_current_amount at/under this = "structurally readable"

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
var _curve_active_source: String = "" # CUT 0Y.2: which branch last drove curve_amount_target (see _set_curve_target)
var curve_test_time: float = 0.0 # wrapped every CURVE_TEST_CYCLE_DURATION; drives the auto test sequence
var curve_phase_name: String = "STRAIGHT"
var debug_force_curve_dir: int = DEBUG_CURVE_NONE # -1=LEFT, 0=STRAIGHT, 1=RIGHT, DEBUG_CURVE_NONE=auto sequence

# ==============================================================================
# CUT 0X — ENCOUNTER-DRIVEN PRESENTATION
# ==============================================================================
# NEW CORE RULE: the next structural encounter determines the presentation
# (curve + travel speed) required to read it — not the other way around.
# Presentation supports gameplay; gameplay geometry is never bent to match it.
#
# CUT 0V.4's music choreography is preserved in full as the BASE/DESIRED speed
# (see base_travel_speed below) — it keeps evaluating every frame and is what
# FREE_FLIGHT returns control to. Encounter presentation is a TEMPORARY
# override on top of it, exactly like the existing debug speed override, and
# uses the same "never snap, ease toward whatever the current target is"
# pattern already validated for curves in CUT 0W.
#
# No new state machine needed for "is a structural encounter demanding
# presentation right now": derivable from EXISTING structure-track state
# (structure_state, structure_cooldown_timer, planned_has_diagonal_x) plus one
# flag describing the encounter that is CURRENTLY active (current_setpiece_is_x
# — planned_has_diagonal_x has already moved on to describe the FOLLOWING
# encounter by the time one is active, since _spawn_structural_encounter()
# re-plans immediately after spawning). CUT 0X.1 adds a small classification
# enum (PresentationEncounterType) so each encounter can get its own speed
# personality instead of a flat X/non-X split — still just a pure function of
# existing state, no new tracked mode.
# CUT 0X.2: the presentation speed targets/durations formerly hardcoded here
# (PRESENTATION_ARMED_SPEED, PRESENTATION_EXTREME_SPEED, PRESENTATION_X_SPEED,
# PRESENTATION_SPEED_TRANSITION_DURATION, X_SLOWDOWN_DELAY_SEC) are now the
# exported "Fortress Speed Feel" Inspector properties declared near the top of
# the file (armed_speed, unarmed_hazard_speed, x_slow_speed,
# speed_transition_time, x_slowdown_delay) — those are the sole runtime
# authority now, no duplicate constants left behind.

enum PresentationEncounterType { NONE = 0, X = 1, UNARMED_VH = 2, ARMED_VH = 3 }

var current_setpiece_is_x: bool = false # true while the currently ACTIVE encounter is an X-containing HAZARD burst
var x_reveal_elapsed: float = 0.0 # CUT 0X.1: seconds since the current X encounter was actually released/spawned; 0 unless ACTIVE and X (see _process_travel_speed) — always a fresh window per encounter, never inherited

var base_travel_speed: float = TRAVEL_SPEED_SLOW # CUT 0V.4 music-evaluated BASE/DESIRED speed — never overwritten by presentation
var base_travel_speed_target: float = TRAVEL_SPEED_CRUISE
var base_travel_phase_name: String = CHOREOGRAPHY_PHASES[0]["name"]

var _speed_elapsed_clock: float = 0.0 # monotonic; used only for the presentation<->base speed transition timing
var _speed_ease_target: float = TRAVEL_SPEED_SLOW
var _speed_ease_start_amount: float = TRAVEL_SPEED_SLOW
var _speed_ease_start_time: float = 0.0
var _speed_active_source: String = "" # CUT 0Y.2: which branch last drove _speed_ease_target (see _process_travel_speed)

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
# CORRECTIVE MICRO-CUT (HM3 VISUAL COMPOSITION): a small self-contained
# "fade in from white" on scene entry, decoupled from GreyboxArena entirely
# (no cross-scene flag/state) -- this is what lets the HM3 whiteout (which
# ends the previous scene on a fully opaque white frame) resolve into
# Fortress with no intervening black frame, while an identical, brief,
# input-non-blocking fade also plays on a direct debug entry (see
# FORTRESS_ENTRY_WHITEOUT_FADE_DURATION -- short enough not to read as an
# "unwanted long white screen").
@onready var entry_whiteout: ColorRect = $CanvasLayer/EntryWhiteout if has_node("CanvasLayer/EntryWhiteout") else null
# CUT 5: FORTRESS CLIMAX / SLOW-MO / FINAL SEQUENCE / ENDING
@onready var objective_label: Label = $CanvasLayer/ObjectiveLabel if has_node("CanvasLayer/ObjectiveLabel") else null
@onready var ending_whiteout: ColorRect = $CanvasLayer/EndingWhiteout if has_node("CanvasLayer/EndingWhiteout") else null
@onready var ending_backing: ColorRect = $CanvasLayer/EndingBacking if has_node("CanvasLayer/EndingBacking") else null
@onready var end_image_a: TextureRect = $CanvasLayer/EndImageA if has_node("CanvasLayer/EndImageA") else null
@onready var end_image_b: TextureRect = $CanvasLayer/EndImageB if has_node("CanvasLayer/EndImageB") else null
@onready var end_hold_prompt: Label = $CanvasLayer/EndHoldPrompt if has_node("CanvasLayer/EndHoldPrompt") else null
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
@onready var sam_lives_display: SamLivesDisplay = $CanvasLayer/SamLivesDisplay if has_node("CanvasLayer/SamLivesDisplay") else null
@onready var debug_label: Label = $CanvasLayer/DebugLabel
@onready var clock_label: Label = $CanvasLayer/ClockLabel

# RELEASE POLISH CUT 1: reuses the exact existing PauseMenu scene/script
# (res://src/pause_menu.tscn / pause_menu.gd) already used by GreyboxArena --
# no Fortress-specific pause UI, no new pause architecture.
@onready var pause_menu: PauseMenu = $PauseMenu if has_node("PauseMenu") else null

# CUT 2 (RAY-FAN FORTRESS INTEGRATION): reuses the exact same RayFanVisual
# presentation mechanics (res://src/rayfan_visual.gd) already used by
# GreyboxArena's Stage 1/2/3 RAY-FAN -- not a second implementation. Only the
# scene-local glue differs: Fortress has no GreyboxTarget enemies (so
# TARGET_VISION's enemy-highlighting effect is simply a no-op here -- Fortress
# enemy visuals are untouched by design) and no Stage 3 lava/atmosphere hooks.
@onready var rayfan_filter_rect: ColorRect = $CanvasLayer/RayFanRetinaFilter
@onready var rayfan_lens_rect: TextureRect = $CanvasLayer/RayFanLens
@onready var rayfan_frame_rect: TextureRect = $CanvasLayer/RayFanFrame
var rayfan_sfx_player: AudioStreamPlayer = null
var sound_rayfan_visor_on = preload("res://assets/sound/fx/Rayfan_visor_on.wav")
var sound_rayfan_view_change = preload("res://assets/sound/fx/change_rayfan_view.wav")

# CUT 3: HERO MOMENT 3 -- FORTRESS INTRO stinger. Played once, shortly after
# BSO start, via the EXISTING rayfan_sfx_player (CUT 2) rather than a new
# dedicated AudioStreamPlayer.
var sound_partys_over = preload("res://assets/sound/voice/partys_over.wav")
var tex_rayfan_lens: Texture2D = null
var tex_rayfan_frame: Texture2D = null
const RayFanMode = RayFanVisual.Mode
var current_rayfan_mode: RayFanMode = RayFanMode.OFF
var rayfan_visor_drop_tween: Tween = null
var rayfan_tuned_lens_opacity: float = RayFanVisual.INITIAL_LENS_OPACITY
var rayfan_tuned_wire_energy: float = RayFanVisual.INITIAL_WIRE_ENERGY
# FORTRESS ENEMY VISUAL PARITY: mirrors GreyboxArena's own three vars of the
# same name exactly. GreyboxTarget._setup_visual() looks these up generically
# (get_tree().get_first_node_in_group("arena"), duck-typed via `in`) so a
# flying enemy spawned WHILE RAY-FAN is already active picks up the correct
# visual state immediately, the same as in Stage 1-3 -- no changes needed in
# greybox_target.gd itself, this only makes FortressStage participate in
# that already-existing, already-generic mechanism.
var rayfan_enemy_energy_attenuation: float = 1.0
var rayfan_enemy_wire_energy: float = 4.5
var rayfan_enemy_wire_color_override = null

# RELEASE POLISH CUT 2: RAY-FAN LIMITED USE + COOLDOWN. Mirrors GreyboxArena's
# own implementation exactly (same export names/defaults) -- simple per-frame
# float countdowns, no Timer-node architecture. Fortress is always reached
# well after Hero Moment 1's narrative reveal, so there is no "unlocked" gate
# to mirror here.
@export_group("RAY-FAN")
@export var rayfan_active_duration: float = 10.0
@export var rayfan_cooldown_duration: float = 7.0
var rayfan_active_timer: float = 0.0
var rayfan_on_cooldown: bool = false
var rayfan_cooldown_timer: float = 0.0

# RELEASE POLISH CUT 2: shared marker overlay (see rayfan_target_markers.gd).
@onready var rayfan_target_markers: RayFanTargetMarkers = $CanvasLayer/RayFanTargetMarkers if has_node("CanvasLayer/RayFanTargetMarkers") else null

# RELEASE POLISH CUT 2 (DEBUG HYGIENE): one explicit authority gating every
# retained developer-only shortcut (see _handle_debug_input below) -- default
# OFF on launch, toggled by F11, never persisted between runs.
var debug_mode_enabled: bool = false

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
var show_clock_hud: bool = false # [F2]: standalone red on-screen music clock

func _ready() -> void:
	# FORTRESS ENEMY VISUAL PARITY: joins the same "arena" group GreyboxArena
	# already uses -- GreyboxTarget._setup_visual() looks up
	# get_tree().get_first_node_in_group("arena") generically (duck-typed via
	# `in`, no type check) to apply the CURRENT RAY-FAN visual state to a
	# freshly-spawned enemy. Zero changes needed in greybox_target.gd itself.
	add_to_group("arena")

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

	_init_music()
	_init_rayfan()
	_play_fortress_intro_stinger()
	_start_entry_whiteout_fade()
	_build_timeline() # before the first cooldown roll, so it reflects the authored intensity from frame 0

	# Initialize independent cooldown tracks
	structure_cooldown_target = _roll_structure_cooldown()
	structure_cooldown_timer = structure_cooldown_target
	structure_state = TrackState.WAITING

	aerial_cooldown_target = _rng.randf_range(MIN_AERIAL_COOLDOWN_SEC, MAX_AERIAL_COOLDOWN_SEC)
	aerial_cooldown_timer = aerial_cooldown_target
	aerial_state = TrackState.WAITING

	_plan_next_structural_encounter()
	_reset_travel_speed_sequence()
	_reset_curve_sequence()
	_reset_twist_sequence()

	# RELEASE POLISH CUT 1: PAUSE -- reuses the exact same PauseMenu node/
	# signals GreyboxArena already connects.
	if pause_menu:
		if not pause_menu.resume_requested.is_connected(_on_pause_resume_requested):
			pause_menu.resume_requested.connect(_on_pause_resume_requested)
		if not pause_menu.main_menu_requested.is_connected(_on_pause_main_menu_requested):
			pause_menu.main_menu_requested.connect(_on_pause_main_menu_requested)

	# RELEASE POLISH CUT 1: PLAYER DEATH -- PlayerShip.player_lethal_condition
	# already exists and is already the single exactly-once lethal signal
	# GreyboxArena listens to for Stage 1/2/3; Fortress never connected it, so
	# a Fortress death previously reached no failure/finalization path at all.
	if player:
		if not player.player_lethal_condition.is_connected(_on_player_lethal_condition):
			player.player_lethal_condition.connect(_on_player_lethal_condition)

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

# CUT 3: HERO MOMENT 3 -- FORTRESS INTRO. "PARTY'S OVER" fires once, a short
# beat after the BSO start above -- this fires identically on every entry
# path (normal HM3 run and direct F1 debug entry alike), since it's driven
# entirely by this scene's own _ready(), not by any transient state owned by
# GreyboxArena/Stage 3.
func _play_fortress_intro_stinger() -> void:
	get_tree().create_timer(FORTRESS_INTRO_STINGER_DELAY).timeout.connect(_on_fortress_intro_stinger_timeout)

func _on_fortress_intro_stinger_timeout() -> void:
	if rayfan_sfx_player and sound_partys_over:
		rayfan_sfx_player.stream = sound_partys_over
		rayfan_sfx_player.play()

# CORRECTIVE MICRO-CUT (HM3 VISUAL COMPOSITION): fades EntryWhiteout out from
# opaque white -- the exact color/alpha the PREVIOUS scene's HM3 whiteout
# ends on -- so the Stage3->Fortress transition resolves white-to-Fortress
# with no black frame in between. Runs identically on a direct debug entry
# (no HM3 dependency), where it just reads as a brief, non-blocking fade-in.
func _start_entry_whiteout_fade() -> void:
	if not entry_whiteout:
		return
	entry_whiteout.color = Color(1.0, 1.0, 1.0, 1.0)
	var tween = create_tween()
	tween.tween_property(entry_whiteout, "color:a", 0.0, FORTRESS_ENTRY_WHITEOUT_FADE_DURATION)

# CUT 2 (RAY-FAN FORTRESS INTEGRATION): a dedicated SFX player for the two
# existing RAY-FAN cues, independent of music_player -- Fortress's timeline
# clock remains driven exclusively by music_player's own playback position
# (CUT 0Z.3), untouched by this.
func _init_rayfan() -> void:
	if not rayfan_sfx_player:
		rayfan_sfx_player = AudioStreamPlayer.new()
		rayfan_sfx_player.name = "RayFanSfxPlayer"
		rayfan_sfx_player.bus = &"Master"
		add_child(rayfan_sfx_player)
	tex_rayfan_lens = RayFanVisual.load_lens_texture()
	tex_rayfan_frame = RayFanVisual.load_frame_texture()
	if rayfan_target_markers:
		rayfan_target_markers.host_camera = camera
		rayfan_target_markers.enemies_root = targets_root
	_set_rayfan_mode(RayFanMode.OFF, false)

# RELEASE POLISH CUT 2: mirrors GreyboxArena's _toggle_rayfan_mode exactly --
# OFF<->ACTIVE only (RETINA_PROTECTION is the final, only surviving mode),
# with the same limited-use + cooldown behavior.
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

func _deactivate_rayfan() -> void:
	_set_rayfan_mode(RayFanMode.OFF)
	rayfan_on_cooldown = true
	rayfan_cooldown_timer = rayfan_cooldown_duration

# Fortress has no generic banner system (unlike GreyboxArena's _show_banner) --
# reuses the exact same existing wave_label HUD element every other final-
# sequence status line already uses, with a small transient priority window
# (see _process_hud_text) rather than inventing a new HUD component.
const RAYFAN_FEEDBACK_HOLD: float = 0.8
var rayfan_feedback_text: String = ""
var rayfan_feedback_timer: float = 0.0

func _show_rayfan_cooldown_feedback() -> void:
	rayfan_feedback_text = "RAY-FAN COOLING"
	rayfan_feedback_timer = RAYFAN_FEEDBACK_HOLD

func _process_rayfan_timers(delta: float) -> void:
	if rayfan_feedback_timer > 0.0:
		rayfan_feedback_timer -= delta
	if current_rayfan_mode == RayFanMode.RETINA_PROTECTION:
		rayfan_active_timer -= delta
		if rayfan_active_timer <= 0.0:
			_deactivate_rayfan()
	elif rayfan_on_cooldown:
		rayfan_cooldown_timer -= delta
		if rayfan_cooldown_timer <= 0.0:
			rayfan_on_cooldown = false
			rayfan_cooldown_timer = 0.0
			rayfan_feedback_text = "RAY-FAN READY"
			rayfan_feedback_timer = RAYFAN_FEEDBACK_HOLD

# CUT 2 (RAY-FAN FORTRESS INTEGRATION): mirrors GreyboxArena's _set_rayfan_mode
# using the SAME shared RayFanVisual filter/visor mechanics and the SAME two
# sound cues -- deliberately omits GreyboxTarget enemy-attenuation and Stage 3
# lava/atmosphere hooks (Fortress has neither concept; those are unaffected,
# per this cut's explicit scope). No Hero Moment 1-style tutorial exists in
# Fortress, so there is no "already dropped, don't replay" case to guard
# against here -- every activation plays the normal drop-in entrance.
func _set_rayfan_mode(new_mode: RayFanMode, show_feedback: bool = true) -> void:
	var previous_mode = current_rayfan_mode
	current_rayfan_mode = new_mode

	match current_rayfan_mode:
		RayFanMode.OFF:
			if rayfan_visor_drop_tween and rayfan_visor_drop_tween.is_valid():
				rayfan_visor_drop_tween.kill()
			RayFanVisual.disable_filter(rayfan_filter_rect)
			RayFanVisual.hide_visor_instant(rayfan_lens_rect, rayfan_frame_rect)
			# FORTRESS ENEMY VISUAL PARITY: restores full unattenuated panels,
			# 4.5 HDR wire, and normal archetype colors -- exactly mirrors
			# GreyboxArena's OFF branch (see _apply_enemy_rayfan_visual_state_to_all).
			# Also updates the three rayfan_enemy_* vars below (mirroring
			# GreyboxArena's own state) so a flying enemy spawned AFTER this
			# point picks up the correct (unattenuated) state immediately via
			# GreyboxTarget._setup_visual()'s existing "arena" group lookup.
			rayfan_enemy_energy_attenuation = 1.0
			rayfan_enemy_wire_energy = 4.5
			rayfan_enemy_wire_color_override = null
			RayFanVisual.apply_enemy_visual_state(targets_root, rayfan_enemy_energy_attenuation, rayfan_enemy_wire_energy, rayfan_enemy_wire_color_override)
			if rayfan_target_markers:
				rayfan_target_markers.set_active(false)
		RayFanMode.RETINA_PROTECTION:
			RayFanVisual.apply_retina_filter(rayfan_filter_rect)
			rayfan_visor_drop_tween = RayFanVisual.drop_in_visor(self, rayfan_lens_rect, rayfan_frame_rect, tex_rayfan_lens, tex_rayfan_frame,
				RayFanVisual.RETINA_PROFILE["mask_scale"], RayFanVisual.RETINA_PROFILE["mask_offset_y"], rayfan_tuned_lens_opacity,
				RayFanVisual.VISOR_ENTRANCE_DURATION, rayfan_visor_drop_tween)
			# FORTRESS ENEMY VISUAL PARITY: same fixed 25% panel attenuation
			# and tuned wire energy RETINA_PROTECTION already uses in
			# Stage 1-3, applied to Fortress's own GreyboxTarget flying
			# enemies (root cause of this bug: this call was simply missing).
			rayfan_enemy_energy_attenuation = RayFanVisual.RETINA_PROFILE["enemy_glow_attenuation"]
			rayfan_enemy_wire_energy = rayfan_tuned_wire_energy
			rayfan_enemy_wire_color_override = null
			RayFanVisual.apply_enemy_visual_state(targets_root, rayfan_enemy_energy_attenuation, rayfan_enemy_wire_energy, rayfan_enemy_wire_color_override)
			if rayfan_target_markers:
				rayfan_target_markers.set_active(true)

	if show_feedback and previous_mode != current_rayfan_mode and rayfan_sfx_player:
		if previous_mode == RayFanMode.OFF and current_rayfan_mode == RayFanMode.RETINA_PROTECTION:
			rayfan_sfx_player.stream = sound_rayfan_visor_on
		else:
			rayfan_sfx_player.stream = sound_rayfan_view_change
		rayfan_sfx_player.play()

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

# ==============================================================================
# CUT 0Y — AUTHORED MUSIC TIMELINE
# ==============================================================================

# CUT 0Y.1: classifies a single raw point_0N value BEFORE it is placed into the
# strictly-typed timeline_points array. Returns "" when p is a genuine
# FortressTimelinePoint resource, "EMPTY" when the Inspector slot is null (a
# resource-serialization/UID-resolution failure previously left slots
# <empty>), or "INVALID_RESOURCE" when p is some other non-null object (a
# corrupted scene reference pointing at the wrong script/type). Kept as its
# own function so resource-integrity handling is unit-testable directly,
# without needing to defeat the exported property's static typing.
func _classify_timeline_point(p) -> String:
	if p == null:
		return "EMPTY"
	if not is_instance_of(p, FortressTimelinePoint):
		return "INVALID_RESOURCE"
	return ""

# Populates timeline_points from point_01..point_20 IN INSPECTOR SLOT ORDER
# (never reordered) and validates (a) every slot holds an actual, non-null
# FortressTimelinePoint resource and (b) time_sec is non-decreasing across
# that order. Called once at _ready() and again on [R] reset (Inspector edits
# only take effect on the next scene run anyway, so no need to rebuild
# mid-play). CUT 0Y.1: hardened against a stale/partial resource load (e.g. a
# UID cache miss leaving a slot null) so a broken Inspector state degrades to
# the existing safe Point-01-fallback instead of crashing.
func _build_timeline() -> void:
	var raw_points: Array = [point_01, point_02, point_03, point_04, point_05, point_06, point_07, point_08, point_09, point_10,
		point_11, point_12, point_13, point_14, point_15, point_16, point_17, point_18, point_19, point_20]
	timeline_points.clear()
	timeline_valid_order = true
	timeline_invalid_reason = ""
	for i in range(raw_points.size()):
		var reason := _classify_timeline_point(raw_points[i])
		if reason == "EMPTY":
			timeline_valid_order = false
			timeline_invalid_reason = "EMPTY POINT %02d" % (i + 1)
			push_warning("[FORTRESS TIMELINE] Point %02d is empty (null resource) in the Inspector. Timeline held at Point 01 until fixed." % (i + 1))
			return
		if reason == "INVALID_RESOURCE":
			timeline_valid_order = false
			timeline_invalid_reason = "INVALID RESOURCE (POINT %02d)" % (i + 1)
			push_warning("[FORTRESS TIMELINE] Point %02d does not hold a FortressTimelinePoint resource. Timeline held at Point 01 until fixed." % (i + 1))
			return
		timeline_points.append(raw_points[i])
	for i in range(timeline_points.size() - 1):
		if timeline_points[i + 1].time_sec < timeline_points[i].time_sec:
			timeline_valid_order = false
			timeline_invalid_reason = "INVALID ORDER"
			push_warning("[FORTRESS TIMELINE] Invalid point order: Point %02d (time_sec=%.2f) comes before Point %02d (time_sec=%.2f). Timeline held at Point 01 until fixed in the Inspector." % [i + 2, timeline_points[i + 1].time_sec, i + 1, timeline_points[i].time_sec])
			return

# CUT 0Y: applies the current segment's authored STRUCTURE_INTENSITY as a
# scalar multiplier on the EXISTING validated cooldown roll — not a new spawn
# director, just a knob on the existing randf_range. NONE is handled
# separately as an outright suppression in are_structural_setpieces_allowed();
# the multiplier here is moot for NONE (nothing will spawn regardless).
func _roll_structure_cooldown() -> float:
	var mult: float = STRUCTURE_INTENSITY_COOLDOWN_MULTIPLIER.get(timeline_structure_intensity, 1.0)
	return _rng.randf_range(MIN_STRUCTURE_COOLDOWN_SEC, MAX_STRUCTURE_COOLDOWN_SEC) * mult

# Pure function of music_pos: writes timeline_target_speed/curve/twist
# (smoothstep-interpolated between the two neighboring points) and
# timeline_structure_intensity/timeline_papilla (SEGMENT semantics: point N's
# discrete values hold from point N's time_sec until point N+1's) plus
# timeline_segment_label for F3. If the authored order is invalid, freezes on
# Point 01's values as a safe, non-crashing degenerate fallback (see
# _build_timeline) — F3 shows "INVALID POINT ORDER" in this case.
func _evaluate_timeline(music_pos: float) -> void:
	if not timeline_valid_order or timeline_points.is_empty():
		var p0: FortressTimelinePoint = timeline_points[0] if not timeline_points.is_empty() else null
		timeline_target_speed = p0.travel_speed if p0 else base_travel_speed
		timeline_target_curve = p0.curve_amount if p0 else 0.0
		timeline_target_twist = p0.twist_amount if p0 else 0.0
		timeline_structure_intensity = p0.structure_intensity if p0 else FortressTimelinePoint.StructureIntensity.NORMAL
		timeline_papilla = p0.papilla if p0 else false
		timeline_segment_label = "INVALID"
		timeline_current_point_index = 0
		timeline_next_point_index = -1
		timeline_segment_start_time = p0.time_sec if p0 else 0.0
		timeline_segment_end_time = timeline_segment_start_time
		return

	var last_idx = timeline_points.size() - 1
	if music_pos <= timeline_points[0].time_sec:
		var p: FortressTimelinePoint = timeline_points[0]
		timeline_target_speed = p.travel_speed
		timeline_target_curve = p.curve_amount
		timeline_target_twist = p.twist_amount
		timeline_structure_intensity = p.structure_intensity
		timeline_papilla = p.papilla
		timeline_segment_label = "P01"
		timeline_current_point_index = 0
		timeline_next_point_index = 1 if timeline_points.size() > 1 else -1
		timeline_segment_start_time = p.time_sec
		timeline_segment_end_time = timeline_points[1].time_sec if timeline_points.size() > 1 else p.time_sec
		return

	if music_pos >= timeline_points[last_idx].time_sec:
		var p: FortressTimelinePoint = timeline_points[last_idx]
		timeline_target_speed = p.travel_speed
		timeline_target_curve = p.curve_amount
		timeline_target_twist = p.twist_amount
		timeline_structure_intensity = p.structure_intensity
		timeline_papilla = p.papilla
		timeline_segment_label = "P%02d_HOLD" % (last_idx + 1)
		timeline_current_point_index = last_idx
		timeline_next_point_index = -1
		timeline_segment_start_time = p.time_sec
		timeline_segment_end_time = p.time_sec
		return

	for i in range(timeline_points.size() - 1):
		var a: FortressTimelinePoint = timeline_points[i]
		var b: FortressTimelinePoint = timeline_points[i + 1]
		if music_pos >= a.time_sec and music_pos < b.time_sec:
			var span = b.time_sec - a.time_sec
			var frac = clampf((music_pos - a.time_sec) / span, 0.0, 1.0) if span > 0.0 else 1.0
			var eased = frac * frac * (3.0 - 2.0 * frac) # smoothstep, consistent with existing Fortress presentation easing
			timeline_target_speed = lerpf(a.travel_speed, b.travel_speed, eased)
			timeline_target_curve = lerpf(a.curve_amount, b.curve_amount, eased)
			timeline_target_twist = lerpf(a.twist_amount, b.twist_amount, eased)
			# Discrete: SEGMENT semantics — point i's values hold for this whole segment.
			timeline_structure_intensity = a.structure_intensity
			timeline_papilla = a.papilla
			timeline_segment_label = "P%02d->P%02d" % [i + 1, i + 2]
			timeline_current_point_index = i
			timeline_next_point_index = i + 1
			timeline_segment_start_time = a.time_sec
			timeline_segment_end_time = b.time_sec
			return

# CUT 0W: gated on the CONTINUOUS curve amplitude, not the discrete curve_mode
# enum — a setpiece must not spawn while the tunnel is still visibly mid-bend
# during the ENTER/EXIT ease, which a pure enum check can't see.
# CUT 0X.1: the earlier extra "X must ease down near 60 before releasing" gate
# is REMOVED — X no longer decelerates before release at all (see
# PresentationEncounterType.X below), so there is nothing to wait for there
# anymore. Curve-straightness is the only clean-read requirement for every
# encounter type now, exactly as CUT 0X intended for V/H.
# CUT 0Y: also requires twist near 0 (same reasoning as curve — TIMELINE is
# desired presentation, this gate remains the final permission to spawn), and
# an authored STRUCTURE_INTENSITY of NONE outright suppresses spawning for
# that segment regardless of curve/twist/cooldown state.
func are_structural_setpieces_allowed() -> bool:
	if timeline_structure_intensity == FortressTimelinePoint.StructureIntensity.NONE:
		return false
	if absf(curve_current_amount) > CURVE_ACTIVE_THRESHOLD:
		return false
	if absf(twist_current_amount) > TWIST_ACTIVE_THRESHOLD:
		return false
	return true

# ==============================================================================
# CUT 0X / 0X.1 — ENCOUNTER PRESENTATION HELPERS
# ==============================================================================

# True whenever a structural encounter is either ACTIVE (mid-flight) or
# WAITING with its cooldown already elapsed (selected/pending, blocked only on
# presentation) — the window where curve/speed presentation must serve that
# encounter's read requirement instead of running free-flight.
func _structural_presentation_needed() -> bool:
	return structure_state == TrackState.ACTIVE or (structure_state == TrackState.WAITING and structure_cooldown_timer <= 0.0)

# CUT 0X.1: classifies the encounter currently demanding presentation (see
# above) into its speed personality. Uses current_setpiece_is_x/current_setpiece_has_turret
# while ACTIVE (planned_* fields have already moved on to describe the
# FOLLOWING encounter by then) and planned_has_diagonal_x/planned_is_armed
# while WAITING-and-pending (not yet spawned, so still accurate). X always
# wins: an X-containing HAZARD is classified X regardless of piece count or
# what else it contains, never UNARMED_VH.
func _presentation_encounter_type() -> PresentationEncounterType:
	if structure_state == TrackState.ACTIVE:
		if current_setpiece_is_x:
			return PresentationEncounterType.X
		elif current_setpiece_has_turret:
			return PresentationEncounterType.ARMED_VH
		else:
			return PresentationEncounterType.UNARMED_VH
	elif structure_state == TrackState.WAITING and structure_cooldown_timer <= 0.0:
		if planned_has_diagonal_x:
			return PresentationEncounterType.X
		elif planned_is_armed:
			return PresentationEncounterType.ARMED_VH
		else:
			return PresentationEncounterType.UNARMED_VH
	return PresentationEncounterType.NONE

# Convenience boolean used by curve choreography's HUD phase label — a thin
# wrapper over the canonical classifier above.
func _presentation_encounter_is_x() -> bool:
	return _presentation_encounter_type() == PresentationEncounterType.X

# CUT 0X eligibility scaffold for a later Twist/PAPILLA_MODE cut — not used
# for any behavior yet, just exposed so that cut doesn't have to rediscover
# this logic. Spectacle is disallowed exactly during presentation-needed
# windows (prepare / active clean-read / X slow-motion / curve forced
# straight for an encounter) and allowed during genuine FREE_FLIGHT.
func is_spectacle_allowed() -> bool:
	return not _structural_presentation_needed()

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
	_curve_active_source = ""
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

# CUT 0Y.2: source_label identifies WHICH branch below is driving new_target
# ("DEBUG" / "STRUCTURAL" / "TIMELINE" / "LEGACY"). This distinction is the
# fix for a real bug (reported as "the shader doesn't respond to a raised
# twist/curve slider at the authored second"): the ORIGINAL version keyed the
# never-snap transition purely off "did the numeric target change", which is
# correct for a genuinely DISCRETE target (a DEBUG toggle, or the LEGACY step
# function) but breaks for the AUTHORED TIMELINE's target, which changes by a
# tiny amount EVERY frame by design (see _evaluate_timeline's own per-frame
# smoothstep interpolation). Under the old code, every frame's tiny change
# was treated as a brand-new discrete jump, resetting
# curve_transition_start_time to "now" every frame — so frac stayed at ~0.0
# forever and curve_current_amount never actually moved.
#
# Fix: only re-arm the catch-up ease's start snapshot when the ACTIVE SOURCE
# itself changes (a real handoff, e.g. DEBUG releasing back to TIMELINE, or
# STRUCTURAL safety kicking in) or when a genuinely discrete non-timeline
# target changes (DEBUG cycling direction, or the LEGACY step function
# advancing to its next phase). While the source stays the SAME and is
# TIMELINE, the start snapshot is left untouched entirely: the existing
# frac/eased/lerp math in _process_curve_choreography keeps climbing 0->1 on
# its own over CURVE_TRANSITION_DURATION (a normal smooth catch-up right
# after the handoff), and once frac naturally saturates at 1.0 it reduces to
# lerp(start, curve_amount_target, 1.0) == curve_amount_target every frame —
# i.e. a live, direct mirror of the (still continuously moving)
# timeline_target_curve, with zero extra snap. (An earlier version of this
# fix forced frac to 1.0 immediately on every same-source TIMELINE frame,
# which caused a one-frame smooth nudge followed by an instant snap on the
# very next frame — this version lets the catch-up complete naturally
# instead.)
func _set_curve_target(new_target: float, source_label: String) -> void:
	if source_label != _curve_active_source:
		curve_transition_start_amount = curve_current_amount
		curve_transition_start_time = _curve_elapsed_clock
	elif source_label != "TIMELINE" and new_target != curve_amount_target:
		curve_transition_start_amount = curve_current_amount
		curve_transition_start_time = _curve_elapsed_clock
	_curve_active_source = source_label
	curve_amount_target = new_target

func _process_curve_choreography(delta: float) -> void:
	_curve_elapsed_clock += delta

	if debug_force_curve_dir != DEBUG_CURVE_NONE:
		# DEBUG OVERRIDE — bypasses everything else entirely, but still goes
		# through the same smoothstep transition (no snap).
		_set_curve_target(float(debug_force_curve_dir) * CURVE_TARGET_AMOUNT, "DEBUG")
		if debug_force_curve_dir == 0:
			curve_phase_name = "DEBUG_STRAIGHT"
		elif debug_force_curve_dir < 0:
			curve_phase_name = "DEBUG_LEFT"
		else:
			curve_phase_name = "DEBUG_RIGHT"
	elif timeline_valid_order:
		# CUT 0Z: AUTHORED TIMELINE is now PRIMARY presentation authority
		# whenever it's valid — it WINS even while a structural encounter is
		# prepping or active. Gameplay safety no longer bends presentation to
		# fit a structure; instead are_structural_setpieces_allowed() (still
		# gated on this same curve_current_amount) simply holds the structure
		# WAITING until an authored segment brings curve back under threshold
		# on its own. See are_structural_setpieces_allowed() and
		# _process()'s spawn-trigger check.
		_set_curve_target(timeline_target_curve, "TIMELINE")
		curve_phase_name = "TIMELINE_%s" % timeline_segment_label
	elif _structural_presentation_needed():
		# LEGACY FALLBACK (CUT 0X), reachable only while the timeline is
		# INVALID: an already-selected structural encounter needs a clean
		# read — force the curve back toward STRAIGHT so it can spawn.
		_set_curve_target(0.0, "STRUCTURAL_LEGACY")
		curve_phase_name = "PREPARE_X" if _presentation_encounter_is_x() else "PREPARE_STRUCTURE"
	else:
		# LEGACY FALLBACK — the temporary CUT 0W test sequence (simple
		# alternating LEFT/RIGHT loop), used only while the authored timeline
		# has invalid (decreasing) point order. Its clock only advances here,
		# so it naturally pauses whenever it isn't the active source and
		# resumes where it left off if control returns to it.
		curve_test_time = fmod(curve_test_time + delta, CURVE_TEST_CYCLE_DURATION)
		var seg: Dictionary = _evaluate_curve_test_segment(curve_test_time)
		_set_curve_target(seg["target"], "LEGACY")
		curve_phase_name = seg["phase"]

	var frac = clampf((_curve_elapsed_clock - curve_transition_start_time) / CURVE_TRANSITION_DURATION, 0.0, 1.0)
	var eased = frac * frac * (3.0 - 2.0 * frac) # smoothstep: no snap transitions
	curve_current_amount = lerpf(curve_transition_start_amount, curve_amount_target, eased)

	curve_mode = CurveMode.STRAIGHT if curve_amount_target == 0.0 else (CurveMode.LEFT if curve_amount_target < 0.0 else CurveMode.RIGHT)

	if mat_hull:
		mat_hull.set_shader_parameter("curve_amount", curve_current_amount)
		mat_hull.set_shader_parameter("curve_mode", int(curve_mode))

# ==============================================================================
# CUT 0Y — AUTHORED TWIST CHOREOGRAPHY (mirrors curve exactly)
# ==============================================================================
# Twist was previously never automated (always OFF, manual [J] cycling only).
# CUT 0Y makes it a real continuous, timeline-authored value for the first
# time, using the identical priority/easing pattern already validated for
# curve: DEBUG OVERRIDE > structural presentation safety (forces 0, since a
# twisted structure is just as unreadable as a curved one) > AUTHORED TIMELINE
# > legacy fallback (0.0 — twist's prior permanent default).

func _reset_twist_sequence() -> void:
	_twist_elapsed_clock = 0.0
	twist_amount_target = 0.0
	twist_current_amount = 0.0
	twist_transition_start_amount = 0.0
	twist_transition_start_time = 0.0
	_twist_active_source = ""
	twist_mode = TwistMode.OFF
	debug_force_twist_amount = DEBUG_TWIST_NONE
	if mat_hull:
		mat_hull.set_shader_parameter("twist_amount", 0.0)
		mat_hull.set_shader_parameter("twist_mode", int(twist_mode))

# CUT 0Y.2: mirrors _set_curve_target's fix exactly — see its comment for the
# full explanation. Only a genuine authority handoff (source_label changes)
# or a discrete non-timeline value change re-arms the catch-up ease's start
# snapshot; while the source stays TIMELINE, the snapshot is left alone and
# the existing frac/eased/lerp math naturally saturates to a direct,
# frame-by-frame mirror of timeline_target_twist once the handoff's catch-up
# completes.
func _set_twist_target(new_target: float, source_label: String) -> void:
	if source_label != _twist_active_source:
		twist_transition_start_amount = twist_current_amount
		twist_transition_start_time = _twist_elapsed_clock
	elif source_label != "TIMELINE" and new_target != twist_amount_target:
		twist_transition_start_amount = twist_current_amount
		twist_transition_start_time = _twist_elapsed_clock
	_twist_active_source = source_label
	twist_amount_target = new_target

func _process_twist_choreography(delta: float) -> void:
	_twist_elapsed_clock += delta

	# CUT 0Z: resolve PAPILLA's own ON/OFF authority first (DEBUG > TIMELINE >
	# LEGACY-always-OFF) — this decides whether the twist target below gets
	# forced to TWIST_STRONG_PRESET (the "existing strong distortion effect")
	# regardless of the segment's own authored twist_amount.
	if debug_force_twist_amount != DEBUG_TWIST_NONE:
		papilla_source = "DEBUG"
		resolved_papilla = is_equal_approx(debug_force_twist_amount, TWIST_STRONG_PRESET)
	elif timeline_valid_order:
		papilla_source = "TIMELINE"
		resolved_papilla = timeline_papilla
	else:
		papilla_source = "LEGACY"
		resolved_papilla = false

	if debug_force_twist_amount != DEBUG_TWIST_NONE:
		# DEBUG OVERRIDE — unchanged: an explicit numeric override (including
		# Metal cycling [J] to the Strong preset, which IS "papilla via debug")
		# always wins outright.
		_set_twist_target(debug_force_twist_amount, "DEBUG")
	elif timeline_valid_order:
		# CUT 0Z: AUTHORED TIMELINE is primary presentation authority — no
		# structural-safety zeroing here anymore (see _process_curve_choreography's
		# matching comment). PAPILLA ON overrides this segment's own numeric
		# twist_amount with the fixed strong-distortion preset; PAPILLA OFF
		# just follows the authored value normally.
		_set_twist_target(TWIST_STRONG_PRESET if timeline_papilla else timeline_target_twist, "TIMELINE")
	else:
		# LEGACY FALLBACK: twist was never automated before CUT 0Y (always
		# OFF outside manual [J] cycling), so its only meaningful fallback
		# value while the timeline is invalid is still 0.0.
		_set_twist_target(0.0, "LEGACY")

	var frac = clampf((_twist_elapsed_clock - twist_transition_start_time) / CURVE_TRANSITION_DURATION, 0.0, 1.0)
	var eased = frac * frac * (3.0 - 2.0 * frac) # smoothstep: no snap transitions
	twist_current_amount = lerpf(twist_transition_start_amount, twist_amount_target, eased)

	# Legacy discrete display bucketing only (F3's existing TWIST:OFF/MODERATE/STRONG
	# text) — not read by the shader, which now uses the continuous uniform directly.
	if absf(twist_current_amount) < 0.03:
		twist_mode = TwistMode.OFF
	elif absf(twist_current_amount) < 0.5:
		twist_mode = TwistMode.MODERATE
	else:
		twist_mode = TwistMode.STRONG

	if mat_hull:
		mat_hull.set_shader_parameter("twist_amount", twist_current_amount)
		mat_hull.set_shader_parameter("twist_mode", int(twist_mode))

# ==============================================================================
# CUT 0V.4 — MUSIC-SYNCED TRAVEL SPEED CHOREOGRAPHY
# ==============================================================================

func _reset_travel_speed_sequence() -> void:
	# No local sequence timer to reset for the BASE speed: its clock IS
	# music_player.get_playback_position(), which music_player.play(0.0)
	# (called by _ready/[R]/F1-fresh-entry) already resets to 0:00. These
	# defensive resets just avoid a stale value being visible for one frame,
	# and also reset the CUT 0X presentation-vs-base easing state.
	base_travel_speed = CHOREOGRAPHY_PHASES[0]["from"]
	base_travel_speed_target = CHOREOGRAPHY_PHASES[0]["to"]
	base_travel_phase_name = CHOREOGRAPHY_PHASES[0]["name"]
	current_travel_speed = CHOREOGRAPHY_PHASES[0]["from"]
	travel_speed_target = CHOREOGRAPHY_PHASES[0]["to"]
	travel_speed_phase_name = CHOREOGRAPHY_PHASES[0]["name"]
	travel_z_offset = 0.0
	_speed_elapsed_clock = 0.0
	_speed_ease_target = CHOREOGRAPHY_PHASES[0]["from"]
	_speed_ease_start_amount = CHOREOGRAPHY_PHASES[0]["from"]
	_speed_ease_start_time = 0.0
	_speed_active_source = ""
	x_reveal_elapsed = 0.0 # CUT 0X.1: defensive reset — no stale/inherited X reveal progress across a reset
	if mat_hull:
		mat_hull.set_shader_parameter("travel_z_offset", travel_z_offset)

# Looks up the authored speed/phase for a given MUSIC-CLOCK time (seconds) and
# writes it into base_travel_speed/base_travel_speed_target/base_travel_phase_name
# — the CUT 0V.4 BASE/DESIRED speed, preserved and evaluated every frame
# regardless of what's actually driving current_travel_speed this frame (see
# _process_travel_speed). Pure function of `music_pos` — never accumulates
# local state — so this always reflects exactly the phase the music is
# currently in, with no drift.
func _evaluate_choreography_phase(music_pos: float) -> void:
	var last_phase: Dictionary = CHOREOGRAPHY_PHASES[CHOREOGRAPHY_PHASES.size() - 1]
	if music_pos >= last_phase["end"]:
		# Past the authored map (matches the existing 03:30 marker): hold the
		# final authored speed. No Hero Moment / post-03:30 behavior here.
		base_travel_speed = last_phase["to"]
		base_travel_speed_target = last_phase["to"]
		base_travel_phase_name = "%s_HOLD" % last_phase["name"]
		return

	for phase in CHOREOGRAPHY_PHASES:
		var p_start: float = phase["start"]
		var p_end: float = phase["end"]
		if music_pos >= p_start and music_pos < p_end:
			var local_frac = clampf((music_pos - p_start) / (p_end - p_start), 0.0, 1.0)
			var eased = local_frac * local_frac * (3.0 - 2.0 * local_frac) # smoothstep: no snap transitions
			base_travel_speed = lerpf(phase["from"], phase["to"], eased)
			base_travel_speed_target = phase["to"]
			base_travel_phase_name = phase["name"]
			return

	# Before the first phase's start (shouldn't happen; first phase starts at 0.0).
	base_travel_speed = CHOREOGRAPHY_PHASES[0]["from"]
	base_travel_speed_target = CHOREOGRAPHY_PHASES[0]["from"]
	base_travel_phase_name = "PRE_BUILD"

# CUT 0Z.3: the timeline clock. While the Fortress track is actually
# playing, this is simply its real position. The instant it finishes
# naturally (loop_mode is LOOP_DISABLED, so playing flips false on its own),
# HOLD at the stream's real duration instead of snapping back to 0.0 — 0.0
# is reserved for an explicit [R] restart, which calls music_player.play(0.0)
# itself (immediately setting playing=true again), so this never confuses
# "just restarted" with "finished playing". Root-caused in CUT 0Z.2: without
# this hold, everything Metal authors near/after the track's real duration
# was unreachable, since the perceived clock reset to 0 the moment the track
# ended rather than holding at the end where it belongs.
func _current_music_pos() -> float:
	if not music_player:
		return 0.0
	if music_player.playing:
		return music_player.get_playback_position()
	return music_player.stream.get_length() if music_player.stream else 0.0

# =========================================================================
# CUT 4 / CUT 5 — FORTRESS CORE / SINGLE STABILIZER / CLIMAX / ENDING
# =========================================================================
func _process_final_sequence(delta: float) -> void:
	match final_phase:
		FortressFinalPhase.FORTRESS_RUN:
			if _current_music_pos() >= CORE_ENTRY_TIME_SEC:
				_enter_core_reveal()
		FortressFinalPhase.CORE_REVEAL:
			final_phase_elapsed += delta
			if final_phase_elapsed >= CORE_REVEAL_DURATION:
				_enter_stabilizer_active()
		FortressFinalPhase.STABILIZER_ACTIVE:
			final_phase_elapsed += delta
			_process_objective_warning(delta)
			if not _warning_shown and final_phase_elapsed >= STABILIZER_READABLE_DELAY:
				_show_stabilizer_warning()
			elif _warning_shown and final_phase_elapsed >= STABILIZER_READABLE_DELAY + WARNING_TO_SLOWMO_DELAY:
				_enter_climactic_slowmo()
		FortressFinalPhase.CLIMACTIC_SLOWMO:
			_process_objective_warning(delta)
			# Waits on _on_stabilizer_destroyed(); slow-motion itself is applied
			# locally at its own read sites (_process_travel_speed's
			# travel_z_offset increment, PlayerShip/PlayerLaser/HostileBullet's
			# external_speed_multiplier) -- see _enter_climactic_slowmo().
		FortressFinalPhase.CORE_CRITICAL:
			final_phase_elapsed += delta
			if final_phase_elapsed >= CORE_CRITICAL_DURATION:
				_enter_fortress_kaboom()
		FortressFinalPhase.FORTRESS_KABOOM:
			final_phase_elapsed += delta
			if not _kaboom_fired:
				_kaboom_fired = true
				if rayfan_sfx_player and sound_final_explosion:
					rayfan_sfx_player.stream = sound_final_explosion
					rayfan_sfx_player.play()
			if ending_whiteout:
				ending_whiteout.visible = true
				ending_whiteout.color = Color(1.0, 1.0, 1.0, clampf(final_phase_elapsed / KABOOM_FLASH_DURATION, 0.0, 1.0))
			if final_phase_elapsed >= KABOOM_FLASH_DURATION:
				_enter_ending_montage()
		FortressFinalPhase.ENDING_MONTAGE:
			if not ending_revealed:
				final_phase_elapsed += delta
				if ending_whiteout:
					ending_whiteout.color = Color(1.0, 1.0, 1.0, 1.0 - clampf(final_phase_elapsed / ENDING_REVEAL_DURATION, 0.0, 1.0))
				if final_phase_elapsed >= ENDING_REVEAL_DURATION:
					ending_revealed = true
					if ending_whiteout:
						ending_whiteout.visible = false
					ending_slot_elapsed = 0.0
			else:
				_process_ending_montage_slot(delta)
		FortressFinalPhase.END_HOLD:
			pass # indefinite hold; ESC handled in _unhandled_input

func _enter_core_reveal() -> void:
	final_phase = FortressFinalPhase.CORE_REVEAL
	final_phase_elapsed = 0.0
	if not core_node or not is_instance_valid(core_node):
		core_node = FortressCore.new()
		core_node.name = "FortressCore"
		core_node.position = CORE_POSITION
		if targets_root:
			targets_root.add_child(core_node)
		else:
			add_child(core_node)
	core_node.reveal()

func _enter_stabilizer_active() -> void:
	final_phase = FortressFinalPhase.STABILIZER_ACTIVE
	final_phase_elapsed = 0.0
	_spawn_core_stabilizer()

func _spawn_core_stabilizer() -> void:
	if stabilizer and is_instance_valid(stabilizer):
		return # defensive: never spawn a second Stabilizer
	stabilizer = FortressCoreStabilizer.new()
	stabilizer.name = "FortressCoreStabilizer"
	stabilizer.position = STABILIZER_POSITION
	if targets_root:
		targets_root.add_child(stabilizer)
	else:
		add_child(stabilizer)
	stabilizer.enemy_destroyed.connect(_on_stabilizer_destroyed)

# CUT 5: "DESTROY THE STABILIZER" -- same typography language/scale as the
# existing tutorial instruction text (src/metal_tutorial.tscn's CommandLabel:
# Ikaruga font, HDR color, black outline, font_size 34), not a new giant boss
# banner. warning3x.wav plays at the same beat via the SAME existing one-shot
# player Fortress already uses for its intro stinger/RAY-FAN cues
# (rayfan_sfx_player) -- no new AudioStreamPlayer.
func _show_stabilizer_warning() -> void:
	_warning_shown = true
	objective_label_age = 0.0
	if rayfan_sfx_player and sound_warning3x:
		rayfan_sfx_player.stream = sound_warning3x
		rayfan_sfx_player.play()
	if objective_label:
		objective_label.text = "DESTROY THE STABILIZER"
		objective_label.visible = true
		objective_label.modulate = Color(1.0, 1.0, 1.0, 0.0)

# Independent of `final_phase_elapsed` (which the phase transitions themselves
# consume) so the label's own fade-in/hold/fade-out timeline survives the
# STABILIZER_ACTIVE -> CLIMACTIC_SLOWMO phase change without a jump cut.
func _process_objective_warning(delta: float) -> void:
	if not _warning_shown or _warning_hidden or not objective_label:
		return
	objective_label_age += delta
	var fade_in_end = OBJECTIVE_LABEL_FADE_DURATION
	var hold_end = fade_in_end + OBJECTIVE_LABEL_VISIBLE_DURATION
	var fade_out_end = hold_end + OBJECTIVE_LABEL_FADE_DURATION
	if objective_label_age < fade_in_end:
		objective_label.modulate = Color(1.0, 1.0, 1.0, objective_label_age / fade_in_end)
	elif objective_label_age < hold_end:
		objective_label.modulate = Color(1.0, 1.0, 1.0, 1.0)
	elif objective_label_age < fade_out_end:
		var t = (objective_label_age - hold_end) / OBJECTIVE_LABEL_FADE_DURATION
		objective_label.modulate = Color(1.0, 1.0, 1.0, 1.0 - t)
	else:
		objective_label.visible = false
		_warning_hidden = true

# CUT 5: "THE WORLD HOLDS ITS BREATH, BUT THE MUSIC KEEPS RUNNING." Explicit
# LOCAL slow-motion, NOT Engine.time_scale (which would also slow every
# delta-driven timer/state-machine in this exact function and, more
# fundamentally, is unnecessary here: only 3 concrete things need to read
# slower -- the tunnel's perceived travel speed, PlayerShip movement, and
# PlayerLaser/HostileBullet velocity -- so those are scaled directly at
# their own read sites instead). The music clock is never touched.
func _enter_climactic_slowmo() -> void:
	final_phase = FortressFinalPhase.CLIMACTIC_SLOWMO
	final_phase_elapsed = 0.0
	slowmo_factor = CLIMACTIC_SLOWMO_FACTOR
	if player:
		player.external_speed_multiplier = slowmo_factor

# Continuously re-applied while slow-mo is active so any hostile bullet still
# in flight from the previous segment (or fired by a not-yet-finished turret)
# also respects it, per the cut's "if this can be achieved locally and
# safely" allowance -- cheap at this point in the run since normal spawn
# pressure has long since stopped.
func _process_climactic_slowmo_bullets() -> void:
	if slowmo_factor == 1.0:
		return
	for b in find_children("*", "HostileBullet", true, false):
		b.external_speed_multiplier = slowmo_factor

func _exit_climactic_slowmo() -> void:
	slowmo_factor = 1.0
	if player:
		player.external_speed_multiplier = 1.0
	for b in find_children("*", "HostileBullet", true, false):
		b.external_speed_multiplier = 1.0

# CUT 4: the ONE explicit, inspectable trigger for "FINAL ESCAPE MAY BEGIN."
# CUT 5: guarded via a dedicated one-shot flag (not an exact `final_phase`
# check) since destruction can now legitimately land during either
# STABILIZER_ACTIVE or CLIMACTIC_SLOWMO. Still fires exactly once; still the
# single hand-off the ending sequence below attaches to.
func _on_stabilizer_destroyed(_enemy: GreyboxTarget) -> void:
	if _stabilizer_kill_processed:
		return
	_stabilizer_kill_processed = true
	final_phase = FortressFinalPhase.CORE_CRITICAL
	final_phase_elapsed = 0.0
	stabilizer = null
	current_score += 500
	if score_label:
		score_label.text = "SCORE %06d" % current_score
	# Gameplay ends here: the player's last meaningful action was destroying
	# the Stabilizer. Reuse the EXISTING input-lock lever (same one HM1/HM2/
	# HM3 already use) rather than inventing a new one.
	if player:
		player.set_intro_locked(true)
	if objective_label:
		objective_label.visible = false
	_warning_hidden = true
	if core_node and is_instance_valid(core_node):
		core_node.set_critical(true)
	fortress_core_critical.emit()

# CUT 5: the actual Fortress destruction. final_explosion.wav (NOT
# warning3x.wav, NOT the Stabilizer's own small destruction burst) plays
# exactly once, then EndingWhiteout ramps to fully opaque white -- reusing
# the exact HM3/EntryWhiteout lesson (z_index above every sibling in the same
# CanvasLayer so it genuinely consumes everything, not just the background).
func _enter_fortress_kaboom() -> void:
	final_phase = FortressFinalPhase.FORTRESS_KABOOM
	final_phase_elapsed = 0.0
	_exit_climactic_slowmo()

# CUT 5: end_1 is already fully opaque UNDER the still-opaque EndingWhiteout
# before this is called (set below), so the whiteout only ever needs to fade
# OUT from here -- no accidental black frame between gameplay and end_1.
func _enter_ending_montage() -> void:
	final_phase = FortressFinalPhase.ENDING_MONTAGE
	final_phase_elapsed = 0.0
	ending_revealed = false
	ending_crossfading = false
	ending_slot_elapsed = 0.0
	ending_index = 0
	if ending_backing:
		ending_backing.visible = true
	if end_image_a and end_image_b:
		end_image_a.z_index = 8
		end_image_b.z_index = 7
		end_front = end_image_a
		end_back = end_image_b
		end_front.texture = ending_textures[0]
		end_front.visible = true
		end_front.modulate = Color(1.0, 1.0, 1.0, 1.0)
		end_back.visible = false
		end_back.modulate = Color(1.0, 1.0, 1.0, 0.0)

# CUT 5: end_1 -> end_2 -> ... -> end_5 via a two-node crossfade (never a
# reusable cinematic framework -- just enough local state to hold two
# textures and swap which one is fading). end_5 is NOT auto-completed into
# END_HOLD by a hold timer -- the montage enters END_HOLD the instant end_5's
# own crossfade-in finishes, then simply stops advancing (see
# FortressFinalPhase.END_HOLD above): the final hold is indefinite by
# construction, not by a guard against a timer that would otherwise fire.
func _process_ending_montage_slot(delta: float) -> void:
	ending_slot_elapsed += delta
	if ending_crossfading:
		var p = clampf(ending_slot_elapsed / END_IMAGE_CROSSFADE_DURATION, 0.0, 1.0)
		if end_front:
			end_front.modulate = Color(1.0, 1.0, 1.0, 1.0 - p)
		if p >= 1.0:
			if end_front:
				end_front.visible = false
			_swap_ending_front_back()
			ending_index += 1
			ending_crossfading = false
			ending_slot_elapsed = 0.0
			if ending_index >= ending_textures.size() - 1:
				final_phase = FortressFinalPhase.END_HOLD
				final_phase_elapsed = 0.0
				# ENDING - FINAL HOLD PROMPT: only appears once END_HOLD is
				# actually ready to accept ESC (same instant as the ESC
				# handler's own final_phase == END_HOLD gate), never during
				# end_1..end_4.
				if end_hold_prompt:
					end_hold_prompt.visible = true
	else:
		if ending_slot_elapsed >= END_IMAGE_HOLD_DURATION and ending_index < ending_textures.size() - 1:
			ending_crossfading = true
			ending_slot_elapsed = 0.0
			if end_back:
				end_back.texture = ending_textures[ending_index + 1]
				end_back.visible = true
				end_back.modulate = Color(1.0, 1.0, 1.0, 1.0)

func _swap_ending_front_back() -> void:
	if not end_front or not end_back:
		return
	var tmp_z = end_front.z_index
	end_front.z_index = end_back.z_index
	end_back.z_index = tmp_z
	var tmp = end_front
	end_front = end_back
	end_back = tmp

# CUT 5: the smallest correct way to reach the EXISTING Credits flow from
# Fortress (which has never had any Credits reference before this cut) --
# HighScoreCredits is a self-contained scene (own Camera3D + UI), so it is
# instanced fresh as a child here rather than duplicating its logic. Its
# `back_to_main_menu_requested` has no handler in Fortress (Fortress has no
# main menu of its own), so it routes to the project's actual main scene.
# RELEASE POLISH CUT 1: this is now also the convergence point for a player
# death in Fortress (see _play_player_death_sequence below) -- both the
# winning ending and a lethal death open the exact same Credits authority.
func _open_ending_credits() -> void:
	if credits_opened:
		return
	credits_opened = true
	if ending_whiteout:
		ending_whiteout.visible = false
	if ending_backing:
		ending_backing.visible = false
	if end_image_a:
		end_image_a.visible = false
	if end_image_b:
		end_image_b.visible = false
	if objective_label:
		objective_label.visible = false
	if end_hold_prompt:
		end_hold_prompt.visible = false
	var credits_scene = preload("res://src/high_score_credits.tscn")
	_credits_instance = credits_scene.instantiate()
	add_child(_credits_instance)
	_credits_instance.back_to_main_menu_requested.connect(_on_ending_credits_back_to_main_menu)
	_credits_instance.open_for_completion(current_score)

func _on_ending_credits_back_to_main_menu() -> void:
	# RELEASE POLISH CUT 1: the Photosensitivity Warning is boot-only and must
	# never reappear on the return trip from a completed run -- reloading
	# greybox_arena.tscn re-runs its full _ready() (the exact same boot path
	# as a cold launch), so a one-shot static flag (mirrors the existing
	# GreyboxTarget.debug_overlay_visible cross-instance static-flag idiom)
	# tells it to skip straight to the existing MetalLabs logo -> Main Menu
	# presentation instead.
	PhotosensitivityWarning.skip_on_next_load = true
	get_tree().change_scene_to_file("res://src/greybox_arena.tscn")

# =========================================================================
# RELEASE POLISH CUT 1: PLAYER DEATH / RUN FAILURE (FORTRESS)
# Mirrors GreyboxArena's own _on_player_lethal_condition /
# _play_player_death_sequence shape exactly: freeze gameplay via the real
# SceneTree pause (zero per-subsystem freezing), play the same geometric
# destruction burst at the player's position, hold briefly, then converge on
# the same High Score/Credits authority the winning ending already uses.
# =========================================================================
func _on_player_lethal_condition() -> void:
	if _death_sequence_active or credits_opened:
		return # exactly-once: take_damage() itself only fires this once per
			   # run, but guard defensively against any overlap with the
			   # winning-ending Credits flow.
	_death_sequence_active = true
	_play_player_death_sequence(current_score)

func _play_player_death_sequence(run_final_score: int) -> void:
	# Freeze all live Fortress gameplay (structure/aerial spawns, travel,
	# curve/twist choreography, hostile bullets) the exact same way
	# GreyboxArena's Pause Menu and death sequence already do -- zero
	# per-subsystem bookkeeping. The destruction burst and delay timer below
	# both run regardless of pause (PROCESS_MODE_ALWAYS / process_always).
	get_tree().paused = true

	if player and player.visual_root:
		player.visual_root.visible = false

	# Reuse the exact same geometric enemy-destruction burst authority
	# GreyboxArena's own player death uses, at the player's own position.
	var burst_script = preload("res://art_tests/enemy_destruction_burst.gd")
	var burst = burst_script.new()
	add_child(burst)
	burst.process_mode = Node.PROCESS_MODE_ALWAYS
	var burst_xform = player.visual_root.global_transform if player and player.visual_root else global_transform
	burst.init_burst("player", burst_xform, Vector3.ZERO)

	# Reuses the existing wave_label HUD element (already repurposed for
	# every other final-sequence status line) rather than inventing a
	# banner system Fortress has never had -- same "SAM DOWN" text
	# GreyboxArena's own banner_label shows on Stage 1/2/3 death.
	if wave_label:
		wave_label.text = "SAM DOWN\nFINAL SCORE %06d" % run_final_score

	await get_tree().create_timer(2.0, true).timeout

	get_tree().paused = false
	_death_sequence_active = false
	_open_ending_credits()

# =========================================================================
# RELEASE POLISH CUT 1: PAUSE (FORTRESS)
# Reuses the exact same real get_tree().paused authority and PauseMenu node/
# script GreyboxArena already uses -- RAY-FAN mode, final-sequence phase/
# timers, travel speed, and hostile bullets are all preserved automatically
# simply by being frozen in place, with zero extra bookkeeping.
# =========================================================================
func _can_open_pause_menu() -> bool:
	if not pause_menu or pause_menu.visible:
		return false
	if credits_opened:
		return false
	if player and player.is_lethal_disabled: # death sequence in progress / already dead
		return false
	if final_phase == FortressFinalPhase.CORE_CRITICAL or final_phase == FortressFinalPhase.FORTRESS_KABOOM or final_phase == FortressFinalPhase.ENDING_MONTAGE or final_phase == FortressFinalPhase.END_HOLD:
		return false # non-interactive climax/ending presentation, not live gameplay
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
	# Fortress has no Main Menu node of its own -- reuses the exact same
	# "return to Main Menu" authority the winning ending's Credits screen
	# already uses (a full scene reload of greybox_arena.tscn), including the
	# same boot-only Warning-screen skip.
	PhotosensitivityWarning.skip_on_next_load = true
	get_tree().change_scene_to_file("res://src/greybox_arena.tscn")

# CUT 4/5: compact F3 diagnostic -- final phase, Core active YES/NO,
# Stabilizer state, new aerial-spawns/slowmo/ending-frame fields per the
# cut's own "diagnose without rediscovering state" requirement.
func _final_sequence_debug_str() -> String:
	var phase_names = ["FORTRESS_RUN", "CORE_REVEAL", "STABILIZER_ACTIVE", "CLIMACTIC_SLOWMO", "CORE_CRITICAL", "FORTRESS_KABOOM", "ENDING_MONTAGE", "END_HOLD"]
	var phase_name = phase_names[final_phase]
	var core_active_str = "NO" if final_phase == FortressFinalPhase.FORTRESS_RUN else "YES"
	var aerial_spawns_str = "ON" if (final_phase == FortressFinalPhase.FORTRESS_RUN and _current_music_pos() < AERIAL_SILENCE_TIME_SEC) else "OFF"
	var stabilizer_str: String
	if final_phase == FortressFinalPhase.FORTRESS_RUN or final_phase == FortressFinalPhase.CORE_REVEAL:
		stabilizer_str = "--"
	elif stabilizer and is_instance_valid(stabilizer):
		stabilizer_str = "ACTIVE (%d/%d HP)" % [stabilizer.health, FortressCoreStabilizer.STABILIZER_MAX_HP]
	else:
		stabilizer_str = "DESTROYED"
	var slowmo_str = "%.2fx" % slowmo_factor if slowmo_factor != 1.0 else "OFF"
	var ending_frame_str = "%d/%d" % [ending_index + 1, ending_textures.size()] if (final_phase == FortressFinalPhase.ENDING_MONTAGE or final_phase == FortressFinalPhase.END_HOLD) else "--"
	return "FINAL: %s | CORE: %s | STABILIZER: %s | AERIAL_SPAWNS: %s | SLOWMO: %s | ENDING_FRAME: %s | [C] Debug Core/Kill Jump" % [phase_name, core_active_str, stabilizer_str, aerial_spawns_str, slowmo_str, ending_frame_str]

func _process_travel_speed(delta: float) -> void:
	_speed_elapsed_clock += delta

	# 1. BASE/DESIRED speed — CUT 0V.4 preserved verbatim, always evaluated
	# from the music clock even when something else is actually driving
	# current_travel_speed this frame. Never destroyed: FREE_FLIGHT returns
	# control to this value.
	var music_pos: float = _current_music_pos()
	_evaluate_choreography_phase(music_pos)
	_evaluate_timeline(music_pos) # CUT 0Y: shared by speed/curve/twist processing this same frame

	if debug_force_travel_speed >= 0.0:
		# DEBUG OVERRIDE — unchanged from CUT 0V.4: bypasses everything
		# (base AND CUT 0X presentation), snaps instantly, and does NOT touch
		# the music clock, so clearing it resumes the correct phase.
		current_travel_speed = debug_force_travel_speed
		travel_speed_target = debug_force_travel_speed
		travel_speed_phase_name = "DEBUG_OVERRIDE"
		_speed_ease_target = debug_force_travel_speed
		_speed_ease_start_amount = debug_force_travel_speed
		_speed_ease_start_time = _speed_elapsed_clock
		_speed_active_source = "DEBUG" # so releasing DEBUG is detected as a source change and eases back smoothly
	else:
		# 2. CUT 0Z: while the AUTHORED TIMELINE is valid, it is PRIMARY
		# presentation authority, full stop — ARMED/UNARMED/X's old speed
		# personalities (and the plain CUT 0V.4 base) are NOT consulted at
		# all here; they only apply as LEGACY FALLBACK once the timeline is
		# invalid. enc_type/x_reveal_elapsed bookkeeping still runs
		# unconditionally below (cheap, and keeps state correct if the
		# timeline later becomes invalid mid-run).
		var enc_type := _presentation_encounter_type()

		# X reveal-delay bookkeeping: the delay only counts up once the X
		# encounter is actually ACTIVE (released/spawned into the world) — not
		# while merely selected/pending/cooldown-ready/curve-straightening.
		# Resets to 0 the instant it's not an active X encounter, so a
		# following X always gets a fresh full window, never inherited
		# progress or a stale timer.
		if enc_type == PresentationEncounterType.X and structure_state == TrackState.ACTIVE:
			x_reveal_elapsed += delta
		else:
			x_reveal_elapsed = 0.0

		var desired_target: float
		var desired_phase_name: String
		var desired_source: String
		if timeline_valid_order:
			desired_target = timeline_target_speed
			desired_phase_name = "TIMELINE_%s" % timeline_segment_label
			desired_source = "TIMELINE"
		else:
			match enc_type:
				PresentationEncounterType.X:
					# LEGACY FALLBACK (CUT 0X.1), reachable only while the
					# timeline is INVALID. X ALWAYS WINS its own grammar:
					# reveal first (does NOT decelerate merely because it was
					# selected or released), then — only once actually
					# released AND the reveal window has elapsed — smooth
					# deceleration toward x_slow_speed. During reveal, HOLD
					# whatever travel_speed_target already was (this var's
					# value from last frame, read before this frame
					# reassigns it below) rather than falling back to
					# base_travel_speed: if the player was just at 800 from a
					# preceding UNARMED_VH HAZARD, X must keep rushing in at
					# 800, not drop to base the instant it's selected.
					desired_source = "X"
					if x_reveal_elapsed >= x_slowdown_delay:
						desired_target = x_slow_speed
						desired_phase_name = "X_SLOWDOWN"
					else:
						desired_target = travel_speed_target
						desired_phase_name = "X_REVEAL"
				PresentationEncounterType.UNARMED_VH:
					desired_target = unarmed_hazard_speed
					desired_phase_name = "PRESENT_EXTREME"
					desired_source = "UNARMED_VH"
				PresentationEncounterType.ARMED_VH:
					desired_target = armed_speed
					desired_phase_name = "PRESENT_ARMED"
					desired_source = "ARMED_VH"
				_: # NONE — legacy CUT 0V.4 base_travel_speed fallback.
					desired_target = base_travel_speed
					desired_phase_name = base_travel_phase_name
					desired_source = "LEGACY"

		# 3. Never snap: ease current_travel_speed toward whatever the desired
		# target is, restarting the ease from wherever we currently are
		# whenever that target changes (same pattern as CUT 0W's curve ease).
		# CUT 0Y.2: this must be keyed off a SOURCE change (or a genuinely
		# discrete non-timeline value change), not a raw value change — see
		# _set_curve_target's comment for the full bug explanation. desired_source
		# stays the single stable label "TIMELINE" across every segment (never
		# the per-segment phase name), so crossing an authored point does NOT
		# spuriously re-arm a catch-up right at the authored second; only a
		# genuine authority handoff (DEBUG/X/ARMED/etc. <-> TIMELINE) does. While
		# the source stays TIMELINE, the ease start snapshot is left alone: frac
		# naturally saturates to 1.0 over speed_transition_time after the
		# handoff, after which current_travel_speed directly mirrors the
		# (still continuously moving) timeline_target_speed each frame.
		if desired_source != _speed_active_source:
			_speed_ease_start_amount = current_travel_speed
			_speed_ease_start_time = _speed_elapsed_clock
		elif desired_source != "TIMELINE" and desired_target != _speed_ease_target:
			_speed_ease_start_amount = current_travel_speed
			_speed_ease_start_time = _speed_elapsed_clock
		_speed_active_source = desired_source
		_speed_ease_target = desired_target
		var frac = clampf((_speed_elapsed_clock - _speed_ease_start_time) / speed_transition_time, 0.0, 1.0)
		var eased = frac * frac * (3.0 - 2.0 * frac) # smoothstep: no snap transitions
		current_travel_speed = lerpf(_speed_ease_start_amount, desired_target, eased)
		travel_speed_target = desired_target
		travel_speed_phase_name = desired_phase_name

	# Drive the tunnel's forward-motion visual read (see CUT 0V.3 shader note); independent of structural approach speeds.
	# CUT 0V.3a: grows unbounded, no wrap — see TRAVEL_Z_OFFSET_RATE comment above.
	# CUT 5: scaled by slowmo_factor (1.0 outside CLIMACTIC_SLOWMO/CORE_CRITICAL/
	# FORTRESS_KABOOM, so zero behavior change otherwise) -- the perceived
	# tunnel travel slows without touching current_travel_speed itself (which
	# is still being eased/read by the F3 HUD) or Engine.time_scale.
	travel_z_offset += delta * TRAVEL_Z_OFFSET_RATE * (current_travel_speed / TRAVEL_SPEED_NORMAL) * slowmo_factor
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
	if not player.hull_changed.is_connected(_on_hull_changed):
		player.hull_changed.connect(_on_hull_changed)
	_on_hull_changed(player.current_hull, player.max_hull)

	var hitbox = player.get_node_or_null("HitBoxArea")
	if hitbox and not hitbox.area_entered.is_connected(_on_structure_hit):
		hitbox.area_entered.connect(_on_structure_hit)

	# CUT 3: RED COMBAT SHIELD -- Fortress-only visual identity. PlayerShip's
	# own _ready()/_setup_visual() (which sets current_shield_visual) has
	# already run by this point, since Godot fires child _ready() before the
	# parent's. VISUAL ONLY: no HP/damage/invulnerability/regen/collision
	# change -- Stage 1-3 keep the existing (blue) shield appearance.
	if player.current_shield_visual:
		player.current_shield_visual.base_field_color = FORTRESS_SHIELD_BASE_COLOR
		player.current_shield_visual.rim_color = FORTRESS_SHIELD_RIM_COLOR
		player.current_shield_visual.impact_color = FORTRESS_SHIELD_IMPACT_COLOR

func _on_player_damaged() -> void:
	if screen_hit_flash and player:
		var flash_color = Color(0.2, 0.6, 1.0, 0.45) if player.is_shield_active else Color(1.0, 0.1, 0.1, 0.55)
		screen_hit_flash.color = flash_color
		var tween = create_tween()
		tween.tween_property(screen_hit_flash, "color:a", 0.0, 0.25)

# RELEASE POLISH CUT 4: SAM lives indicator -- same shared authority/behavior
# as GreyboxArena, reading only PlayerShip's existing hull state.
func _on_hull_changed(current: int, max_val: int) -> void:
	if sam_lives_display:
		sam_lives_display.set_lives(current, max_val)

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
			if target_obj is FortressCoreStabilizer:
				arch_name = "STABILIZER"
			elif not (target_obj is FortressTurret):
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
	# RELEASE POLISH CUT 1: mirrors GreyboxArena's own _run_finalized /
	# _death_sequence_active guard on _on_enemy_destroyed -- once the run has
	# converged on death or the winning ending, no further score bookkeeping.
	if _death_sequence_active or credits_opened:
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
		current_setpiece_is_x = planned_has_diagonal_x # CUT 0X: describes the encounter now ACTIVE, unlike planned_has_diagonal_x which moves on below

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
		current_setpiece_is_x = false # ARMED is never X-flagged; presented like V/H (CUT 0X)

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
	current_setpiece_is_x = false # CUT 0X: back to FREE_FLIGHT eligibility once no encounter is active/pending
	structure_cooldown_target = _roll_structure_cooldown()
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
	_process_twist_choreography(delta)
	_process_final_sequence(delta)
	_process_climactic_slowmo_bullets()
	_process_rayfan_timers(delta)

	# 1. Structure Track Update (Cooldown continues during curves; spawning held until allowed sector returns)
	match structure_state:
		TrackState.WAITING:
			structure_cooldown_timer = maxf(0.0, structure_cooldown_timer - delta)
			if structure_cooldown_timer <= 0.0 and are_structural_setpieces_allowed() and final_phase == FortressFinalPhase.FORTRESS_RUN:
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
			# CUT 5: AERIAL SILENCE -- stop authorizing NEW aerial spawns a
			# little before Core entry (pressure -> release -> breathing
			# room -> Core), independent of and slightly earlier than the
			# existing final_phase gate. Already-active aerials are untouched
			# (TrackState.ACTIVE below) and finish naturally.
			if aerial_cooldown_timer <= 0.0 and final_phase == FortressFinalPhase.FORTRESS_RUN and _current_music_pos() < AERIAL_SILENCE_TIME_SEC:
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
		stage_label.text = "STAGE 4\nFORTRESS RUN"

	# ENDING - FINAL HOLD PROMPT: reuses this exact existing subtle
	# breathing-brightness idiom (already used above for stage_label/
	# wave_label) rather than inventing a new pulse behavior.
	if end_hold_prompt and end_hold_prompt.visible:
		end_hold_prompt.modulate = Color(1.0, 1.0, 1.0, 1.0) * brightness_pulse

	if wave_label:
		wave_label.modulate = STRUCTURAL_PURPLE * brightness_pulse
		wave_label.add_theme_color_override("font_shadow_color", glow_color)
		if rayfan_feedback_timer > 0.0:
			# RELEASE POLISH CUT 2: a brief transient priority window for
			# RAY-FAN COOLING/READY feedback, reusing this exact existing
			# label rather than a new HUD component -- falls back to the
			# normal status text below once it expires.
			wave_label.text = rayfan_feedback_text
		elif final_phase == FortressFinalPhase.CORE_REVEAL:
			wave_label.text = "WARNING: FORTRESS CORE DETECTED"
		elif final_phase == FortressFinalPhase.STABILIZER_ACTIVE or final_phase == FortressFinalPhase.CLIMACTIC_SLOWMO:
			wave_label.text = "DESTROY THE STABILIZER"
		elif final_phase == FortressFinalPhase.CORE_CRITICAL or final_phase == FortressFinalPhase.FORTRESS_KABOOM:
			wave_label.text = "CORE CRITICAL"
		elif final_phase == FortressFinalPhase.ENDING_MONTAGE or final_phase == FortressFinalPhase.END_HOLD:
			pass # authored presentation owns the screen; leave the last HUD text as-is underneath the ending overlay
		elif not are_structural_setpieces_allowed():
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

	if clock_label and show_clock_hud:
		clock_label.text = _format_mmss(_current_music_pos())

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

		var current_pos: float = _current_music_pos() # CUT 0Z.3: holds at stream_len after natural end, not 0.0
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

		var enc_type := _presentation_encounter_type()
		var presentation_str: String
		var struct_type_str: String
		match enc_type:
			PresentationEncounterType.X:
				presentation_str = "X_SLOW"
				struct_type_str = "X"
			PresentationEncounterType.ARMED_VH:
				presentation_str = "STRUCTURE"
				struct_type_str = "ARMED"
			PresentationEncounterType.UNARMED_VH:
				presentation_str = "STRUCTURE"
				struct_type_str = "HAZARD"
			_:
				presentation_str = "FREE"
				struct_type_str = "-"
		var x_reveal_str: String
		if enc_type != PresentationEncounterType.X:
			x_reveal_str = "IDLE"
		elif x_reveal_elapsed >= x_slowdown_delay:
			x_reveal_str = "SLOWING"
		else:
			x_reveal_str = "%.2f...0.00" % (x_slowdown_delay - x_reveal_elapsed)

		var timeline_label_str = ("INVALID (%s)" % timeline_invalid_reason) if not timeline_valid_order else timeline_segment_label
		var intensity_str = ["NONE", "LOW", "NORMAL", "HIGH"][clampi(timeline_structure_intensity, 0, 3)]

		# CUT 0Z: authority-aware diagnostics — TL (authored timeline value) vs
		# FINAL (resolved value actually sent to the shader) vs SRC (which
		# branch is currently driving FINAL). Lets Metal directly see whether
		# TIMELINE PRESENTATION is actually winning, instead of inferring it
		# from behavior.
		var papilla_tl_str = "ON" if timeline_papilla else "OFF"
		var papilla_final_str = "ON" if resolved_papilla else "OFF"

		# CUT 0Z.2: music-clock / timeline diagnostics, so Metal can directly
		# see (a) the real audible position/length/remaining time of the
		# Fortress track, (b) the exact T value fed into _evaluate_timeline
		# this frame plus the current segment's authored FROM/TO seconds, and
		# (c) which point is active right now and which one is next -- rather
		# than inferring any of this from behavior. Diagnostic only; nothing
		# below this comment changes timeline/curve/twist/speed/papilla
		# resolution.
		var music_rem = maxf(0.0, stream_len - current_pos)
		# CUT 0Z.3: MM:SS.xx alongside raw seconds -- display formatting only.
		# FortressTimelinePoint.time_sec and every internal comparison remain
		# plain seconds; nothing here feeds back into authoring or evaluation.
		var cur_point_str = "P%02d @ %s (%.2fs)" % [timeline_current_point_index + 1, _format_mmss(timeline_segment_start_time), timeline_segment_start_time]
		var next_point_str = "P%02d @ %s (%.2fs)" % [timeline_next_point_index + 1, _format_mmss(timeline_segment_end_time), timeline_segment_end_time] if timeline_next_point_index >= 0 else "-- (final/invalid)"

		debug_label.text = "FORTRESS DEBUG [F3 to Hide]\n" \
			+ "TECLAS RAPIDAS - CURVAS=K TWIST=J SPEED=8 9 6" \
			+ "MODE: %s [1..5, 0:Dyn] | SPEED: %.0f u/s | VISUAL: %s\n" % [mode_name, current_setpiece_speed, visual_str] \
			+ "STRUCTURE: %s (CD: %.1fs) | AERIAL: %s (CD: %.1fs)\n" % [struct_status_str, structure_cooldown_timer, aerial_status_str, aerial_cooldown_timer] \
			+ "NEXT STRUCTURE: %s | X STARVATION: %d / 3\n" % [next_struct_str, x_starvation_count] \
			+ "%s | %s\n" % [music_str, final_marker_str] \
			+ "STATUS: %s | %s | %s | NO_PRESSURE: %.1fs\n" % [picked_target_info_str, shield_str, hull_str, no_pressure_time] \
			+ "SPEED: TL %.0f / FINAL %.0f / SRC %s | OVERRIDE: %s | [8]Slow60 [9]VeryFast500 [6]Extreme800 [7]Clear [-/=]Step\n" % [timeline_target_speed, current_travel_speed, _speed_active_source, override_str] \
			+ "CURVE: TL %.3f / FINAL %.3f / SRC %s | [K]Cycle  [=Left  ]=Right  \\=Straight  '=Auto\n" % [timeline_target_curve, curve_current_amount, _curve_active_source] \
			+ "TWIST: TL %.3f / FINAL %.3f / SRC %s | [J] Cycle Off/Mod/Strong/Auto\n" % [timeline_target_twist, twist_current_amount, _twist_active_source] \
			+ "PAPILLA: TL %s / FINAL %s / SRC %s\n" % [papilla_tl_str, papilla_final_str, papilla_source] \
			+ "TIMELINE: %s | STRUCTURES: %s\n" % [timeline_label_str, intensity_str] \
			+ "MUSIC POS: %s (%.2fs) | LEN: %s (%.2fs) | REM: %s (%.2fs)\n" % [_format_mmss(current_pos), current_pos, _format_mmss(stream_len), stream_len, _format_mmss(music_rem), music_rem] \
			+ "TIMELINE T: %s (%.2fs) | SEG FROM: %s (%.2fs) | SEG TO: %s (%.2fs)\n" % [_format_mmss(current_pos), current_pos, _format_mmss(timeline_segment_start_time), timeline_segment_start_time, _format_mmss(timeline_segment_end_time), timeline_segment_end_time] \
			+ "CURRENT POINT: %s | NEXT POINT: %s\n" % [cur_point_str, next_point_str] \
			+ "LEGACY (when TL invalid): PRESENTATION %s | TYPE %s | X REVEAL %s\n" % [presentation_str, struct_type_str, x_reveal_str] \
			+ "LAST BURST: %s\n" % last_completed_setpiece_summary \
			+ "%s\n" % _final_sequence_debug_str() \
			+ "FPS: %.1f (%.2f ms) | [K] Curve (%d) | [J] Twist (%d)" % [avg_fps, avg_ms, int(curve_mode), int(twist_mode)]

# CUT 0Z.3: pure display formatting (MM:SS.xx) for F3 diagnostics only.
# FortressTimelinePoint.time_sec and every internal timeline comparison
# remain plain seconds -- this never feeds back into authoring or evaluation.
func _format_mmss(t: float) -> String:
	var total_seconds: float = maxf(0.0, t)
	var m: int = int(total_seconds) / 60
	var s: float = fmod(total_seconds, 60.0)
	return "%02d:%05.2f" % [m, s]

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
		# RELEASE POLISH CUT 2 (DEBUG HYGIENE): the one explicit authority
		# gating every retained developer-only shortcut below -- default OFF,
		# never persisted between runs. F11 itself is always live (never
		# gated) and never touches normal game input.
		if event.keycode == KEY_F11:
			debug_mode_enabled = not debug_mode_enabled
			if not debug_mode_enabled:
				_disable_debug_overlays()
			return
		# CUT 2: RAY-FAN vision cycle ([V]) -- same existing gameplay system
		# and semantics as Stage 1/2/3 (see _set_rayfan_mode above).
		if event.keycode == KEY_V:
			_toggle_rayfan_mode()
			return
		# CUT 5: ESC exits the final ending hold into the EXISTING Credits
		# flow. Gated strictly to END_HOLD so this can never interfere with
		# any other ESC behavior (Fortress had no ESC handling before this).
		if event.keycode == KEY_ESCAPE:
			if final_phase == FortressFinalPhase.END_HOLD and not credits_opened:
				get_viewport().set_input_as_handled()
				_open_ending_credits()
			# RELEASE POLISH CUT 1: PAUSE -- only reachable while NOT already
			# paused (FortressStage uses the default pausable process mode,
			# so it simply stops receiving input once get_tree().paused is
			# true -- PauseMenu's own PROCESS_MODE_WHEN_PAUSED subtree
			# handles ESC-to-resume, exactly like GreyboxArena).
			elif _can_open_pause_menu():
				get_viewport().set_input_as_handled()
				_open_pause_menu()
			return
		if debug_mode_enabled:
			_handle_debug_input(event)

# RELEASE POLISH CUT 2 (DEBUG HYGIENE): every retained developer-only
# shortcut, moved here verbatim from the normal input handler above and
# gated behind debug_mode_enabled (F11) -- normal gameplay never reaches any
# of this. None of these are new; this is a relocation + gate, not a rewrite.
func _handle_debug_input(event: InputEvent) -> void:
	# Toggle Debug Diagnostic Overlay ([F3])
	if event.keycode == KEY_F3:
		show_debug_hud = not show_debug_hud
		if debug_label:
			debug_label.visible = show_debug_hud
	# Toggle standalone red on-screen music clock ([F2])
	elif event.keycode == KEY_F2:
		show_clock_hud = not show_clock_hud
		if clock_label:
			clock_label.visible = show_clock_hud
	# CUT 4: Debug Core Jump ([C]) -- reuses the EXACT production
	# _enter_core_reveal() path (no separate fake Core implementation for
	# debug); only seeks the music position, which the cut's own spec
	# explicitly sanctions for a debug-only Core jump.
	elif event.keycode == KEY_C:
		if final_phase == FortressFinalPhase.FORTRESS_RUN and music_player:
			music_player.seek(CORE_ENTRY_TIME_SEC)
			_enter_core_reveal()
		# CUT 5: a second [C] press while the Stabilizer is live instantly
		# destroys it via the EXACT production damage path (take_hit ->
		# _destroy_stabilizer -> enemy_destroyed -> _on_stabilizer_destroyed)
		# so Metal can inspect the climax/ending without needing to aim --
		# no separate fake ending implementation.
		elif (final_phase == FortressFinalPhase.STABILIZER_ACTIVE or final_phase == FortressFinalPhase.CLIMACTIC_SLOWMO) and stabilizer and is_instance_valid(stabilizer):
			stabilizer.take_hit(stabilizer.health, 3)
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
	# Twist Debug Cycle ([J]: Auto/Timeline -> Off -> Moderate -> Strong -> Auto/Timeline)
	# CUT 0Y: twist is now continuous and timeline-authored, so [J] cycles
	# a smooth DEBUG override through preset amounts (mirroring [K] for
	# curve) instead of snapping a discrete legacy enum. Cycling back to
	# "Auto" clears the override and resumes the authored timeline (or the
	# structural-safety/legacy fallback, per the normal priority order).
	elif event.keycode == KEY_J:
		if debug_force_twist_amount == DEBUG_TWIST_NONE:
			debug_force_twist_amount = 0.0
		elif debug_force_twist_amount == 0.0:
			debug_force_twist_amount = TWIST_MODERATE_PRESET
		elif debug_force_twist_amount == TWIST_MODERATE_PRESET:
			debug_force_twist_amount = TWIST_STRONG_PRESET
		else:
			debug_force_twist_amount = DEBUG_TWIST_NONE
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
		if are_structural_setpieces_allowed() and final_phase == FortressFinalPhase.FORTRESS_RUN:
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
		_build_timeline() # CUT 0Y: re-validate order + re-read Inspector values on reset
		structure_cooldown_target = _roll_structure_cooldown()
		structure_cooldown_timer = structure_cooldown_target
		structure_state = TrackState.WAITING
		aerial_cooldown_target = _rng.randf_range(MIN_AERIAL_COOLDOWN_SEC, MAX_AERIAL_COOLDOWN_SEC)
		aerial_cooldown_timer = aerial_cooldown_target
		aerial_state = TrackState.WAITING
		_plan_next_structural_encounter()
		_reset_travel_speed_sequence()
		_reset_curve_sequence()
		_reset_twist_sequence()
		# CUT 4: _clear_targets() above already frees core_node/stabilizer
		# (both parented under targets_root) -- just clear the now-stale
		# references and rewind the final-sequence state so a restart
		# never leaves Core/Stabilizer state or duplicate targets behind.
		final_phase = FortressFinalPhase.FORTRESS_RUN
		final_phase_elapsed = 0.0
		core_node = null
		stabilizer = null
		# CUT 5: clear every ending/climax leftover -- no stale slow-motion
		# multiplier, no ending overlay/whiteout, no duplicate audio flags,
		# final phase already reset correctly above.
		_stabilizer_kill_processed = false
		_warning_shown = false
		_warning_hidden = false
		objective_label_age = 0.0
		_kaboom_fired = false
		ending_revealed = false
		ending_crossfading = false
		ending_slot_elapsed = 0.0
		ending_index = 0
		credits_opened = false
		_exit_climactic_slowmo()
		if objective_label:
			objective_label.visible = false
		if end_hold_prompt:
			end_hold_prompt.visible = false
		if ending_whiteout:
			ending_whiteout.visible = false
			ending_whiteout.color = Color(1.0, 1.0, 1.0, 0.0)
		if ending_backing:
			ending_backing.visible = false
		if end_image_a:
			end_image_a.visible = false
			end_image_a.z_index = 8
		if end_image_b:
			end_image_b.visible = false
			end_image_b.z_index = 7
		end_front = end_image_a
		end_back = end_image_b
		if _credits_instance and is_instance_valid(_credits_instance):
			_credits_instance.queue_free()
		_credits_instance = null
		if music_player:
			music_player.play(0.0)
		# RELEASE POLISH CUT 1: clear death/pause state so a restart never
		# leaves the run frozen or the Pause Menu stuck open.
		_death_sequence_active = false
		if pause_menu and pause_menu.visible:
			pause_menu.close()
		if get_tree().paused:
			get_tree().paused = false

# RELEASE POLISH CUT 2 (DEBUG HYGIENE): turning debug mode back off must
# never leave a debug-only overlay stuck on-screen with no way to hide it.
func _disable_debug_overlays() -> void:
	show_debug_hud = false
	if debug_label:
		debug_label.visible = false
	show_clock_hud = false
	if clock_label:
		clock_label.visible = false
