# THE LAST WARP RAIDER --- Current State

**Status date:** 2026-09-12\
**Project:** Warp Arcade Jam 2026 entry\
**Phase:** FORTRESS RUN / PRODUCTION INTEGRATION\
**Current cut:** FORTRESS RUN — CUT 0W (CURVES + STRUCTURAL BREATHING: integrated smooth false LEFT/RIGHT curves as structural breathing sectors. The shader's `curve_mode` int uniform (discrete instant 0/-0.45/+0.45 ternary) was replaced by a continuous signed `curve_amount` uniform driven every frame from fortress_stage.gd via a smoothstep-eased ENTER/HOLD/EXIT envelope (~1.25s ease, ~3.75s true hold at the validated ±0.45 target) — curves now animate instead of snapping. `d` remains seeded at `0.0` (untouched, still a pure per-ray march accumulator) and curve math still only *consumes* `d` for its depth-based bend envelope, exactly as before; travel authority remains exclusively `p.z -= travel_z_offset`, uncoupled from curve amplitude or amplitude-changes. Structural spawn suppression (`are_structural_setpieces_allowed`) is now gated on the CONTINUOUS `abs(curve_current_amount) <= 0.05` threshold rather than the old discrete enum, so a setpiece can't spawn while the tunnel is still visibly mid-bend; an already-ACTIVE setpiece is never interrupted, cooldown keeps ticking during the curve, and exactly one pending encounter is held and released promptly once the exit-ease crosses back under threshold (verified: no catch-up burst). Aerial track is fully unaffected/independent, confirmed still spawning during curves. A temporary deterministic local test sequence (STRAIGHT 10s -> LEFT enter+hold+exit -> STRAIGHT 10s -> RIGHT enter+hold+exit -> repeat, 30s cycle) drives curves for now — NOT tied to the music clock; final music-synced curve placement is a later pass. Debug: `[K]` cycles a smooth override (STRAIGHT/LEFT/RIGHT), `[`=force LEFT, `]`=force RIGHT, `\`=force STRAIGHT, `'`=clear override/resume auto sequence (bracket cluster chosen because every digit key was already bound by CUT 0V.4's speed debug). F3 gained one new line: `CURVE: ... | CURVE AMOUNT: ...`; Metal's F3 readability fix untouched. CUT 0V.4's music-driven speed choreography is completely unmodified and uncoupled from curve state (verified via automated test). Two pre-existing automated tests that directly poked the old discrete `curve_mode` were updated to drive the new smooth system instead (`debug_force_curve_dir` + real time stepping) — this is an intentional behavior change (curves are deliberately no longer instant), not a regression. A new `test_fortress_curve_choreography.gd` covers the CUT 0W-specific contracts.)\
**Renderer target:** Godot 4 Forward+\
**Primary delivery:** Desktop\
**Web/HTML5:** Optional feasibility target, not a design constraint

> Fortress Run encounters operate with continuous combat pressure across independent STRUCTURE and AERIAL tracks. Hazard generation maintains a balanced 3-family pool (VERTICAL ~33%, HORIZONTAL ~33%, DIAGONAL_X ~33%) with an anti-starvation guard (maximum 3 non-X HAZARD setpieces before an X-containing setpiece is forced). Multi-piece setpieces travel at 60 u/s if they contain any DIAGONAL_X, or 160 u/s for pure V/H obstacles, preserving 150-unit spacing. Pending structural setpieces are pre-planned and preserved during curve suppression without rerolling. Fortress background music (`give_back_my_beer_fortress_level_finalcut.wav`) plays once from 0:00 upon entry or reset. Real-time F3 diagnostics track music position, 03:30 final section playtest marker, X starvation counter, next structure composition, and downtime timers. Production mouse aiming, F1 debug shortcut, and deferred Area3D physics destruction fixes are preserved.

## Design Status

### CLOSED / AGREED

-   Title: **The Last Warp Raider**
-   Genre: front-facing vector-style SHMUP.
-   Core loop: **Move → Aim → Shoot → Dodge → Deal damage without being
    hit → Charge → Hit harder → Survive**
-   Controls: WASD movement + independent mouse reticle + Barrel Roll (`Shift`/`Q`/`E`).
-   Reticle represents firing direction into scene depth.
-   Barrel Roll / Emergency Evasion: **ACCEPTED CORE MECHANIC** (360° spin, invulnerability window, short cooldown).
-   POWER has three tiers: I / II / III.
-   POWER charge rewards effective damage while avoiding hits.
-   Passive survival does not charge POWER.
-   Hierarchy & Terminology:
    - **STAGE:** Major visual/narrative chapter (Stage 1: Deep Space $\rightarrow$ Stage 2: Planetary Approach $\rightarrow$ Stage 3: Hyperspace $\rightarrow$ Fortress Run).
    - **WAVE:** Bounded combat encounter inside a Stage (4 Waves per Stage).
    - **HERO MOMENT:** Short authored transition beat connecting Stages.
-   POWER and score carry across Waves and Stages.
-   Target successful run: approximately 5--8 minutes total (open-space stages ~9-12m), subject to playtesting.
-   Visual North Star: **SIMPLE GEOMETRY. VIVID COLOR. FLUID MOTION. WOW.**
-   Visual priority: **READABILITY → MOTION → COLOR → GLOW → DETAIL**
-   Geometry/models remain deliberately simple; visual complexity comes
    from motion, effects, color, depth, and warp.
-   Synthetic/SAM-style pre-rendered cockpit voices are part of the
    audio direction.
-   Forward+ is preferred to protect the visual target.
-   HTML5 is optional.

### FEATURE FREEZE

The core gameplay design is frozen.

New mechanics should replace existing complexity, not accumulate it.

## Existing Production Assets

-   Some synthetic/SAM-style voice assets have already been generated
    externally.
-   Audio assets are intended to be imported as pre-rendered game files;
    no runtime TTS is planned.

## DONE

### Greybox Combat I

Smallest playable spatial combat loop implemented, tested, and validated:
- WASD player ship movement with responsive banking and bounds.
- Mouse-driven 3D depth raycasting projecting an aim point in forward space.
- 2D vector HUD reticle + 3D depth ring indicator.
- Dual-cannon alternating laser projectiles traveling into scene depth.
- Dumb targets placed across near, mid, and far depth planes (-20 to -80 Z).
- Hit confirmation with white flash and scale punch.
- **Manual player validation: PASS** (fluid simultaneous WASD movement + mouse aiming; dual-cannon offset convergence accepted and verified as desirable physical weapon character).

### Dodge Pressure (Cut 2)

Hostile threat and incoming projectile layer implemented:
- Hostile targets fire projectiles with staggered cadence toward the player ship position.
- High-contrast incoming projectiles: bright white core with saturated orange-red halo.
- Player collision / HitBoxArea detecting hostile fire.
- Minimal player damage feedback: ship red flash, screen red perimeter flash, brief invulnerability flicker.
- Auto-replenishing shield loop (5 HP) for uninterrupted continuous pressure playtesting.
- **Manual player validation: PASS** (simultaneous attack/dodge confirmed fluid; hostile fire easily read and dodged).

### POWER Loop (Cut 3)

Aggressive no-hit reward loop implemented:
- 3 fixed weapon tiers: POWER I (1 dmg, phosphor green), POWER II (2 dmg, bright thick cyan), POWER III (3 dmg, dominant white-cyan beam).
- Anti-passivity rule enforced: charge is generated strictly by effective target damage dealt. Idle survival, dodging, or firing into empty space grants 0 charge.
- Tier advancement: 6 hits to reach Tier II; 10 additional hits to reach Tier III.
- Damage penalty: taking a hit resets charge progress and drops current tier by 1.
- Immediate visual escalation: projectile color/scale, target hit impact punch, ship color accent, HUD charge meter, and tier-up banner.
- **Manual player validation: PASS** (POWER progression validated; baseline thresholds & penalty confirmed).

### Representative Visual Slice (Cut 4)

Forward+ visual thesis in motion established and verified:
- Procedural `MultiMeshInstance3D` Deep Space starfield (500 stars) streaming smoothly through depth (-160 to +14 Z) with speed-dependent elongation.
- Forward+ WorldEnvironment with tuned HDR bloom/glow threshold ($1.2$), giving vector-style emissive radiance without washing out the scene.
- Gameplay Contrast Contract strictly preserved:
  - Background: deep midnight blue / restrained cool cyan.
  - Player fire / Ship: vibrant phosphor green, electric cyan, luminous gold accents.
  - Hostile projectiles: ultra-hot white core + saturated orange-red additive halo.
- Prototype Inter-Wave Hero Transition (`[T]` key): real-time starfield hyperspace speed ramp ($38 \rightarrow 190$), camera FOV expansion ($65^\circ \rightarrow 85^\circ$), cockpit SAM voice alert, and banner announcement.
- **Manual player validation: PASS** (starfield forward motion confirmed smooth, visual treatment readable in combat, escalation path proven).

### Enemy Movement & Formations (Cut 5)

Differentiated movement patterns and group formations implemented without framework bloat:
- **Pattern A (Lateral Strafe):** 3-ship horizontal strafe line with bank-into-turn at mid depth ($Z=-35$).
- **Pattern B (Diagonal Sweep):** Figure-8 diagonal cross sweepers exercising full 2D reticle tracking at far depth ($Z=-55$).
- **Pattern C (Depth Approach / Flyby):** Staggered V-formation advancing from $-125$ to $-12$ Z before resetting.
- Hostile projectile firing and damage detection fully active across all moving targets.
- **Manual player validation: PASS** (tracking moving targets feels natural; close-range dive requirement identified).

### Attack Runs & Barrel Roll (Cut 5B)

Kinetic close-range pressure and panic evasion loop implemented:
- **Pattern D (Attack Run Enemies):** High-speed ($52 \text{ units/s}$) dive from far depth ($-110$ Z), committing toward player airspace and crossing through screen boundaries (left, right, top, bottom exits) before recycling. Shifts to alert orange material during dive. Physical ship-to-ship collision enabled.
- **Barrel Roll (`Shift` / `Q` / `E`):** Fast 360° spin ($0.45\text{s}$) along player ship axis with $0.38\text{s}$ invulnerability window, HDR emission flash, and $2.5\text{s}$ cooldown. Preserves movement momentum while granting defensive immunity to preserve POWER.
- **Manual player validation: PASS** (Attack runs provide urgent kinetic threat; Barrel Roll officially accepted as core mechanic).

### Three-Stage Multi-Wave Combat Flow (Cut 6)

Structured campaign progression architecture implemented:
- **Stage 1 (Deep Space - Learn):** 4 Waves escalating from isolated strafers $\rightarrow$ diagonal sweepers $\rightarrow$ depth V-formation $\rightarrow$ introductory Attack Run.
- **Hero Moment 1 (Destination Reveal):** Stage 1 clear, combat pressure lifts, SAM voice alert, planetary celestial body appears and looms on horizon.
- **Stage 2 (Planetary Approach - Combine):** 4 Waves combining movement families with active celestial body backdrop and escalating Attack Run divers.
- **Hero Moment 2 (Warp Entry):** Stage 2 clear, brief calm, rapid starfield acceleration ($45 \rightarrow 180$), camera FOV kick ($68^\circ \rightarrow 85^\circ$), SAM voice alert, transition to Stage 3.
- **Stage 3 (Hyperspace - Survive):** 4 Waves in high-speed hyperspace tunnel ($140\text{ units/s}$) escalating to open-space combat climax combining all movement families.
- **Arrival Moment:** Warp speed collapses, camera FOV normalizes, SAM voice announces arrival at fortress.
- POWER carries seamlessly across waves, stages, and hero moments.

### Enemy Spawn, Reachability & Attack Path Correction (Cut 6A)

Canonical spatial choreography and lifecycle rules implemented:
- Strict spatial rule enforced: near-player space is **transient attack space**, never persistent combat space.
- Canonical entity lifecycle:
  `FAR SPAWN (-120 Z) → APPROACH (-35 to -50 Z) → IN COMBAT → RETREAT (-120 Z) or COMMITTED PASS (+16 Z) → DESPAWN → REPLACEMENT SPAWN (-120 Z)`.
- All Wave enemies spawn far in deep space and smoothly transit forward into reachable combat depth ($Z \in [-35, -50]$).
- Dual-cannon physical convergence trajectory is guaranteed natural reach on all active combat targets.
- Disengaged or surviving enemies cleanly retreat to deep space or commit to high-speed passes, freeing nodes and spawning fresh replacements from far space.

### Enemy Archetypes & Flight Language (Cut 6B)

Five distinct enemy archetypes with separated intention and fluid flight language implemented:
- **1. STINGER (RED):** Persistent anchor / ranged pressure. Stays until destroyed, performing stable lateral strafes and diagonal sweeps with smooth repositioning.
- **2. RAIDER (GREEN):** Fast harassment pass craft with curved flight geometry (Arc Passes, Elliptical trajectories, S-curves) and a fluid speed profile (fast entry $\rightarrow$ firing deceleration $\rightarrow$ exit acceleration). May escape.
- **3. RAMMER (ORANGE):** Direct collision threat. Distinct **Hunt Phase** (decelerates and makes limited tracking corrections) $\rightarrow$ **Commit Phase** (locks trajectory, flashes bright gold, violent acceleration through near space). Natural trigger for Barrel Roll. May escape.
- **4. WEAVER (PURPLE):** Complex multi-axis tracking challenge introduced in Stage 2. Graceful orbital looping and continuous depth oscillation ($Z \in [-28, -56]$) within reachable combat space. Persistent until killed.
- **5. INTERCEPTOR (BLUE):** Predictive crossing threat introduced in Stage 3. Samples player position and velocity to compute a single cutting trajectory across the player's path before committing decisively. May escape.
- **Kill vs Escape Contract:** Player kills strictly awarded on weapon destruction; transient escapes tracked independently without rewarding score/kills.
- **Visual & Contrast Priority:** Archetype hull colors remain vibrant and distinct under Forward+ HDR bloom/warp while hostile projectiles preserve universal pure-white core + orange-red halo.

### Wave Completion & Required Target Contract (Cut 6C)

Strict offensive progression architecture implemented:
- **Canonical Rule Enforced:** `NO SHOOTING = NO PROGRESSION`.
- **Elapsed Wave Time Authority Removed:** Timers no longer clear Waves or grant victory. A Wave continues indefinitely until all authored **Required Targets** are destroyed by the player.
- **Required vs Pressure Roles:**
  - *Required Targets:* Authored combat objectives (primarily STINGER / WEAVER anchors) that must be killed by the player to advance.
  - *Pressure Targets:* Transient craft (RAIDER / RAMMER / INTERCEPTOR) that perform flybys/dives and recycle to provide bounded combat pressure while required targets remain active.
  - *Escape $\neq$ Progress:* Pressure-target escapes do not advance Wave progress or count as kills.
- **Variable Wave Duration:** Skilled, aggressive players clear Waves faster; passive dodging makes zero progress.
- **Bounded Concurrency:** Pressure slots and spawn intervals maintain a strictly controlled maximum number of simultaneous threats.
- Headless execution test passed cleanly (exit code 0).

### Parametric Flight Patterns & Teleport Diagnostics (Cut 6D)

Motion continuity and lightweight parametric pattern architecture implemented:
- **Teleport / Snapping Root Causes Diagnosed & Fixed:**
  1. *Spawning Handoff:* Eliminated discrete position snapping upon reaching combat depth; transit smoothly glides into base anchor coordinates without discontinuous jumps.
  2. *Anchor Repositioning:* Refactored `_process_persistent_reposition()` to smoothly fly persistent targets to new anchor coordinates using interpolated motion rather than sudden position resetting.
  3. *Single-Frame Diagnostic:* Added runtime continuity monitor detecting and logging any single-frame displacement exceeding $70\text{ units/s} \times \Delta t$.
- **Parametric Flight Pattern Dictionary (`FLIGHT_PATTERNS`):**
  - Lightweight dictionary replacing scattered constants with authored motion parameters (`type`, `speed_z`, `amplitude_x`, `amplitude_y`, `frequency`, `speed_profile`).
  - Authored patterns: `stinger_strafe`, `stinger_diagonal`, `raider_arc`, `raider_arc_wide`, `raider_ellipse`, `raider_s_pass`, `rammer_hunt`, `rammer_hunt_fast`, `weaver_orbit`, `weaver_orbit_wide`, `interceptor_cross`.
- **Persistent Slot vs Kill Quota:**
  - Decoupled on-screen concurrent target slots from wave kill requirements.
  - When a required target is destroyed and quota remains, a replacement spawns seamlessly from deep space ($-120$ Z) and flies continuously into combat depth.
- **Diagnostic Tooling:**
  - Added 3D billboarded debug overlay on targets showing `ARCHETYPE | STATE | PATTERN_ID`, toggled in real time via `[F3]`.
### Transient Flight Continuity Audit (Cut 6D.1)

Comprehensive audit and correction of transient enemy flight families (**RAIDER**, **RAMMER**, **INTERCEPTOR**):
- **Root Cause Analysis (RAIDER Snapping):**
  - RAIDER parametric curves (`raider_arc`, `raider_ellipse`, `raider_s_pass`) evaluated absolute coordinates with non-zero initial values ($t=0 \implies X = -\text{amp\_x}$, etc.), causing an immediate position jump upon transitioning from `SPAWNING_APPROACH` into `IN_COMBAT`.
  - Phase handoff captured `phase_origin = position` and reformulated parametric trajectories as offsets starting strictly at zero ($t=0 \implies \text{offset} = 0$), guaranteeing exact $C^0$ positional continuity.
- **Audit Findings (RAMMER & INTERCEPTOR):**
  - RAMMER and INTERCEPTOR verified continuous: transition from `HUNTING` into `COMMITTED_PASS` locks trajectory vector directly from current world position, producing purely velocity-driven motion with zero position reset.
- **Isolated Test Mode:**
  - Added dedicated debug hotkeys `[1]` to `[5]` to spawn isolated recurring streams of individual transient patterns (Arc, Ellipse, S-Pass, Rammer Hunt, Interceptor Cross) for instant repetitive continuity verification, plus `[0]` to resume normal campaign progression.
- **Diagnostic Tooling Extended:**
  - `[F3]` target debug labels now display progress/phase (`prog: 0.42`, `hunt: 1.2`, or dive speed `v: 54`), state, archetype, pattern ID, and instance ID.
### Authored Wave Timeline + Safe Spawn Sectors + Player Bounds (Cut 6E)

Encounter choreography, fair ingress geometry, and strict player bounds implemented:
- **Authored Wave Timeline:**
  - Pacing decoupled from victory: each Wave defines sequential squad entry events (`time`, `archetype`, `pattern`, `spawn_sector`, `formation`, `count`).
  - Required kill quota retains sole authority over Wave completion.
  - Early clear cancels unused pending timeline events.
  - Fallback bounded pressure activates if timeline finishes while quota remains.
- **Safe Spawn Sectors & Anti-Camp Variety:**
  - Replaced deterministic fixed-point spawning with 9 authored sectors (`FAR_CENTER`, `FAR_LEFT`, `FAR_RIGHT`, `FAR_TOP`, `FAR_BOTTOM`, `FAR_UPPER_LEFT`, `FAR_UPPER_RIGHT`, `FAR_LOWER_LEFT`, `FAR_LOWER_RIGHT`).
  - Derived safe far-spawn ranges ($X \in [-16, 16], Y \in [-8, 8]$ at $Z = -120$) to guarantee every enemy and formation member is naturally targetable by the dual-cannon firing cone.
  - Formations supported: `SOLO`, `V` (3-craft), `LINE_H` (2-craft horizontal), `STAGGER`, `COLUMN`.
- **Player Viewport Visibility & Bounds Contract:**
  - Inset player movement limits ($X = \pm 13.5, Y = \pm 7.2$) to guarantee the full visible ship mesh footprint stays inside the camera viewport at all times (including banking, pitch, and Barrel Roll impulse).
- Headless verification passed cleanly (exit code 0).

### Screen-Pixel Target Picking + Physical Projectiles (Cut 6F)

Screen-pixel target picking on Layer 16 implemented and validated:
- **Screen-Space Target Picking:** Mouse pixel projects camera selection ray against dedicated `TargetArea` (Collision Layer 16). The nearest visible craft under the reticle resolves its exact current 3D centroid (`Option B: Target Centroid`).
- **Fallback Aim Plane:** When aiming at empty space, targeting seamlessly falls back to the default distant aim plane ($Z = -40$).
- **Physical Projectile Contract Preserved:** Firing remains 100% physical from alternating dual-cannon muzzles toward the resolved 3D point. No hitscan, no homing, no target-following post-launch.
- **HUD Feedback:** Reticle lock indication displays target acquisition; HUD top banner displays real-time aim status.
- **Manual player validation: PASS** (intuitive aiming on close and crossing targets; blue interceptor difficulty stems naturally from flight kinematics rather than projection distortion).

### Transient Path Integration + Wave Cleanup + Roll Tuning (Cut 6G)

Integrated authored Path3D trajectories into campaign flow, resolved wave cleanup semantics, and tuned roll cooldown:
- **Transient Path3D Campaign Integration:** All 12 Waves across Stages 1, 2, and 3 route transient craft (**RAIDER**, **RAMMER**, **INTERCEPTOR**) through authored Godot `Path3D` curves with camera-relative entry ($Z \in [-25, -8]$).
- **Two-Phase Wave Completion (Player-Driven Cleanup):** Wave clears strictly when required quota is met AND all active combatants are cleared.
- **Barrel Roll Cooldown Tuning:** Cooldown set to $1.0\,\text{s}$.
- **Manual player validation: PASS (Core mechanics validated; combat identified as substantially too easy / requiring increased concurrency, bullet pressure, and slowed POWER progression).**

#### Combat Pressure & POWER Tuning (Cut 6H)

Comprehensive rebalancing of mechanical pressure and progression pacing:
- **Stage Concurrency Envelopes:**
  - *Stage 1:* Typical active pressure 3–4 concurrent enemies (tightened timeline arrivals, 2 persistent STINGER anchors).
  - *Stage 2:* Typical active pressure 4–5 concurrent enemies (2–3 persistent anchors + overlapping transient waves).
  - *Stage 3:* Typical active pressure 5–6 concurrent enemies (3 persistent anchors + interleaved INTERCEPTOR/RAMMER/RAIDER waves).
- **Hostile Projectile Suppression:**
  - *STINGER (RED):* Ranged fire cadence increased to $1.1\text{s} - 1.9\text{s}$ at $36.0\,\text{units/s}$.
  - *WEAVER (PURPLE):* Highly disruptive fire cadence increased to $0.85\text{s} - 1.5\text{s}$ at $38.0\,\text{units/s}$.
- **Persistent Flight Activity:**
  - STINGER strafe and diagonal sweep oscillation frequency boosted to $1.4\times$; active repositioning speed increased ($15\,\text{units/s}$ lateral, $24\,\text{units/s}$ depth) with shorter combat cycle ($8.0\text{s}$).
  - WEAVER orbit frequency boosted to $1.75 - 1.9\times$ for lively multi-axis evasion.
- **Selective Enemy Durability:**
  - RAIDER: 3 HP (requires sustained tracking).
  - INTERCEPTOR: 4 HP (rewarding continuous lead aim across crossing).
  - RAMMER: 2 HP (fragile, rewards fast twitch interception).
  - STINGER: 3 HP | WEAVER: 4 HP.
- **POWER Progression Pacing:**
  - Tuned `charge_to_tier_2 = 11.0` hits (slowed from 6.0) and `charge_to_tier_3 = 19.0` additional hits (slowed from 10.0), requiring 30 total continuous hits from zero.
- **Manual player validation: PASS (Combat pressure confirmed good and challenging across full 12-wave campaign; reflexes and roll required).**

### STINGER Pressure Continuity + Edge-Camp Counterplay (Cut 6I)

Implemented STINGER baseline replenishment and anti-camp tactical route denial:
- **STINGER Continuous Baseline Presence:**
  - STINGER presence maintained as long as meaningful non-STINGER combat remains (active WEAVERs, active transient craft, unfulfilled non-STINGER kill quota).
  - Stage-specific baseline: Stage 1 = 1–2 STINGERs; Stage 2 = 2 STINGERs; Stage 3 = 2 STINGERs.
  - Bounded random replenishment delay ($0.6\,\text{s} - 1.8\,\text{s}$) with randomized safe far spawn sectors and combat anchor positions.
  - Replenishment STINGERs do not count toward or inflate required kill quotas (`is_required_target = false`).
  - Strict termination: as soon as non-STINGER combat ends, pending replenishment is immediately cancelled.
- **Edge-Camp Detector & Tactical Route Denial:**
  - Screen boundary dwell detector monitoring outer $18\%$ envelope ($|X| \ge 11.0, |Y| \ge 5.9$) with $1.2\,\text{s}$ dwell threshold and center hysteresis reset ($|X| < 10.0, |Y| < 5.2$).
  - When edge camping is active, subsequent INTERCEPTOR arrivals select authored paths cutting across that edge (`InterceptorPath_Cross_Mirror` for LEFT, `InterceptorPath_Cross` for RIGHT) without artificial homing or flight tracking.
  - RAMMER naturally preserves its single-point dive commit onto player sampled coordinates.
- **HUD Diagnostics:** Live edge dwell and camp status indicators on debug HUD overlay.
- **Headless verification passed cleanly (exit code 0).**

### RAMMER & STINGER Flight Refinement (Cut 6I.1)

Refined RAMMER rear ingress & continuous commit, resolved STINGER transition snap, and added STINGER depth pursuit:
- **RAMMER Rear Ingress Family:**
  - Preserved Metal's authored `RammerPath_Dive` as the rear-top authority curve.
  - Added `RammerPath_Left` (rear-left ingress) and `RammerPath_Right` (rear-right ingress) with identical curve and handle style.
  - RAMMER sweeps from behind/around the camera into visible forward space, acting as an intuitive visual telegraph.
  - Guarded collision damage during rear ingress (`can_cause_collision_damage()`) so off-camera craft never cause unfair damage to the player before becoming visible in front of the camera plane.
- **RAMMER Continuous Commit (No Pause):**
  - Removed artificial slowdown pause; speed stays fluid along path ($46.0\text{ units/s}$) accelerating directly into a $58.0\text{ units/s}$ dive.
  - Single-sample contract strictly preserved: samples player coordinates once at commit ratio ($r \approx 0.48 - 0.56$), locks velocity vector, with zero homing post-commit and full overshoot/egress.
- **STINGER Teleport Diagnosis & Continuity Fix:**
  - Diagnosed root cause: `move_time` accumulated during ingress/repositioning caused an instant single-frame offset jump of up to $11.5\text{ units}$ upon entering `IN_COMBAT`.
  - Fixed via dedicated `combat_pattern_time` initialized to $0.0$ at arrival, guaranteeing exact $C^0$ positional continuity at transitions.
- **STINGER Depth Pursuit Oscillation:**
  - Periodic harmonic depth oscillation added: `FAR/MID (-36..-38) -> APPROACH -> CLOSER PRESSURE (-24..-26) -> RETREAT -> FAR/MID` ($7.0\text{s}$ cycle).
  - Maintains $\ge 24\text{ units}$ safe separation from player at all times, preserving persistent suppressive anchor role without ramming or dive collisions.
### Enemy Archetype Balance Resources (Cut 6J)

Extracted numerical balance and tuning parameters into editable Godot Resources without altering gameplay architecture:
- **`EnemyArchetypeConfig` Resource:**
  - Lightweight `Resource` (`resources/enemies/enemy_archetype_config.gd`) with `@export_group` organization and descriptive docstrings.
  - Exposes health, projectile shooting parameters, speeds (path, commit, transit), oscillation frequencies, repositioning kinematics, and depth pursuit parameters.
  - Zero behavioral, FSM, wave quota, or spatial targeting ownership.
- **Dedicated Archetype `.tres` Files:**
  - `stinger.tres`: HP 3, shoot true, fire 1.1–1.9s, bullet speed 36, transit speed 28, freq 1.4, reposition lateral 15 / depth 24, pursuit depth range 12 / cycle 7.0s.
  - `raider.tres`: HP 3, shoot true, fire 1.4–2.4s, bullet speed 36, path speed 38, commit speed 54, transit speed 42, freq 1.0.
  - `rammer.tres`: HP 2, shoot false, path speed 46, commit speed 58, transit speed 32, freq 1.0.
  - `weaver.tres`: HP 4, shoot true, fire 0.85–1.5s, bullet speed 38, path speed 38, transit speed 28, freq 1.75.
  - `interceptor.tres`: HP 4, shoot true, fire 1.2–2.0s, bullet speed 40, path speed 48, commit speed 58, transit speed 36, freq 1.0.
- **Runtime Resolution & Live Inspector Authority:**
  - `GreyboxTarget` preloads and resolves archetypes from `resources/enemies/*.tres`, falling back gracefully to exported defaults if unassigned.
  - `GreyboxArena` respects `EnemyArchetypeConfig.path_speed` when spawning transient path squads.
  - Verified live editability: changing `.tres` properties in Inspector directly updates runtime enemy attributes without code modifications.
- **Headless verification passed cleanly (exit code 0).**

### Shield, Hull & Power Transfer Foundation (Cut 6K)

Implemented the player greybox survival layer, discrete damage routing, natural shield recharge, and emergency POWER transfer:
- **Survival Capacity & Initial State:**
  - `Shield Capacity = 1 hit` (`is_shield_active: bool`, `current_shield = 1` or `0`).
  - `Hull Integrity = 3 hits` (`current_hull = 3, 2, 1, 0`).
  - Initial State: `Shield = ACTIVE`, `Hull = 3`, `POWER = I`.
- **Discrete Damage Resolution:**
  - When `Shield == ACTIVE`: valid damage sets `Shield = DOWN` and starts the 30s recharge timer. Hull remains untouched.
  - When `Shield == DOWN`: valid damage inflicts exactly 1 point of Hull damage (`current_hull -= 1`) and resets the recharge timer back to 0.0s.
  - Taking damage drops 1 POWER tier (if above tier I) and clears charge progress.
- **Natural Shield Recharge:**
  - 30.0s continuous damage-free survival restores Shield to ACTIVE.
  - Any Hull hit taken while Shield is DOWN resets the timer to 0.0s (requiring a full clean 30s window).
- **Emergency Power Transfer (RMB):**
  - Instant defensive sacrifice trading offensive superiority:
    - `Shield DOWN` + `POWER III` + RMB → `Shield ACTIVE`, `POWER II`.
    - `Shield DOWN` + `POWER II` + RMB → `Shield ACTIVE`, `POWER I`.
    - `Shield DOWN` + `POWER I` + RMB → Denied; triggers SAM voice feedback (`assets/sound/voice/kill_more.wav`) with 2.5s anti-spam cooldown.
    - `Shield ACTIVE` + RMB → Ignored (no power spent, no SAM voice).
- **Lethal Threshold:**
  - `Hull == 0` disables player movement/fire inputs (`is_lethal_disabled = true`) and emits `player_lethal_condition` signal (connected as of "Player Death / Run Failure Completion" below -- no longer deferred).
### Enemy Visuals v1 Production Integration (Cut 6L)

Production integration of the approved 1983 vector arcade 3D enemy models:
- **Visual Models Integrated:**
  - `STINGER` (Red): Heavy faceted diamond fuselage pod + twin dominant lateral outrigger box frames.
  - `RAIDER` (Green): Forward-swept faceted wedge fuselage + canted twin swept wings + hot phosphor green vector contours.
  - `RAMMER` (Orange): Heavy faceted wedge core + aggressive forward-projecting dual ramming mandibles.
  - `WEAVER` (Purple): Dual-layer nested gyro-rings (outer hexagonal ring + inner equatorial ring) surrounding high-glow octahedral core.
  - `INTERCEPTOR` (Blue): Ultra-sharp needle fuselage + high-aspect swept delta wings + twin ventral stabilizer fins.
- **Gameplay Authority Preserved:**
  - Strict preservation of `CollisionShape3D`, `TargetArea` (Layer 16), flight paths, archetype configurations, damage rules, and campaign wave flow.

### WEAVER Presentation & Player Damage Lock Audit (Cut 6L.1)

Diagnostic and corrective cut addressing visual presentation and player damage authority:
- **WEAVER Camera-Facing Presentation Fix:**
  - Removed legacy cube-tumbling pitch/yaw rotations (`rotate_y`, `rotate_x`) from `_process_parametric_flight()`.
  - Oriented WEAVER visual presentation node with $\pi$ yaw rotation (`rotation.y = PI`), ensuring its predatory beak and inverted-gull wings face the active player camera directly while preserving multi-axis orbital movement and aerodynamic banking.
- **Player Damage Lock Audit & Diagnostic Instrumentation:**
  - Audited full damage lifecycle and input gating in `PlayerShip`.
  - Confirmed `is_lethal_disabled` activates strictly on Hull reaching 0 (after 1 Shield hit + 3 Hull hits = 4 hits total), causing player ship immobilization as intended -- the run-failure/restart flow itself is implemented in "Player Death / Run Failure Completion" below.
  - Added structured diagnostic logging (`[DAMAGE_AUDIT]`) tracking Shield, Hull, Power tier drops, and Lethal state transitions across all hit events.
- **Headless Verification:** All unit tests and headless Godot runs passed cleanly (exit code 0).

### Player Ship Visual Language v1 Production Integration

Production integration of the approved Broken Toroid Assault Craft:
- **Visual Model Integrated:**
  - Slender, aggressive central assault fuselage + two broken-toroid lateral structural arcs separated by open negative space.
  - Symmetrical quad heavy engine thruster cluster with unshaded HDR emissive cyan/electric-blue core disks (`Color(0.2, 1.8, 3.2)` at energy $4.0\times$).
  - Four dedicated `GPUParticles3D` world-space particle exhaust trails trailing backward along $+Z$ with additive white-cyan $\rightarrow$ deep electric blue fade.
  - Twin physical inboard cannons flanking the central fuselage at $X = \pm 0.55$, forward-aligned with LeftCannon and RightCannon projectile origins.
  - Restrained retro red/white livery ($\approx 16\%$ red racing chevrons, $\approx 6\%$ crisp white trim, $\approx 78\%$ dark graphite hull).
- **Gameplay Authority Preserved:**
  - Movement envelope ($X = \pm 13.5, Y = \pm 7.2$), Barrel Roll evasion window ($0.38\text{s}$), cooldown ($1.0\text{s}$), and 360° spin authority.
  - Alternating dual-cannon physical projectile firing cadence ($0.12\text{s}$), velocities, and damage values.
  - 1-hit Shield + 3-hit Hull survival rules, 30.0s natural recharge, and RMB POWER $\rightarrow$ Shield emergency transfer.
  - Obsolete greybox `MeshInstance3D` cleanly removed.
- **Headless & Runtime Verification:** All automated integration tests and main campaign execution passed cleanly (exit code 0).

### Shield Visual v1 Production Integration

Production integration of the approved Shield Energy Envelope:
- **Visual Model & Pipeline Integrated:**
  - Subtle ellipsoidal energy boundary around player craft ($X=2.15, Y=0.95, Z=2.15$) via `ShieldEnvelope` child of `VisualRoot`.
  - Unshaded additive Fresnel shader with longitudinal depth-waves and zero refraction.
  - Active Idle: faint $\sim 5\%$ field, crisp non-intrusive rim glow.
  - Hit Absorption: high-luminance blue-white HDR impact pulse ($0.22\text{s}$) $\rightarrow$ procedural dissipation collapse ($0.35\text{s}$) $\rightarrow$ DOWN.
  - Restoration (Natural & RMB Transfer): energized rear-to-front reconstruction sweep ($0.65\text{s}$) $\rightarrow$ ACTIVE_IDLE.
- **Strict Separation of Hit Feedback:**
  - Shield hit: absorbed entirely by `ShieldEnvelope` (hull remains undamaged and does not flash).
  - Hull hit: ship material flashes pure-white HDR with invulnerability flicker; `ShieldEnvelope` remains absent.
- **Gameplay Authority Preserved:**
  - 1-hit Shield absorption, 3-hit Hull integrity, 30.0s natural recharge, RMB emergency POWER transfer, and SAM voice triggers remain 100% authoritative and unmodified.
### Enemy Destruction Visual v1 Production Integration

Production integration of the approved Geometric Disassembly Burst:
- **Visual Model & Sequence Integrated:**
  - Preserved approved sequence: White HDR Kill Flash ($0.07\text{s}$) $\rightarrow$ Catastrophic Geometric Disassembly ($0.65\text{s}$) $\rightarrow$ Archetype-colored wireframe fragment tumble $\rightarrow$ 28 zero-gravity energy spark needles.
  - Archetype-specific fragment blueprints: STINGER (outrigger brackets + core halves), RAIDER (4 forward knife blades + spine), RAMMER (spear nose + dart stabilizers + booster core), WEAVER (predatory beak + descending gull wings), INTERCEPTOR (needle delta beak + swept delta plates).
  - Transform and roll continuity: Disassembly burst spawns at exact apparent world transform and visual roll orientation of craft at lethal moment.
- **Strict Separation of Kill vs Escape Semantics:**
  - Confirmed lethal kills spawn destruction burst and clean up target immediately.
  - Escaped or disengaged enemies produce zero destruction burst, reinforcing the Wave Victory Contract.
- **Immediate Gameplay Removal:**
  - Destroyed enemy immediately ceases collision, targeting, firing, and screen-picking upon lethal hit; visual debris continues independently.
- **White Kill Core Contextual Status:**
  - Preserved exactly as approved for contextual evaluation under real multi-kill combat (`WHITE_KILL_CORE: ACCEPTED_FOR_PRODUCTION_TEST`).
### Basic Audio Pass I — Synthetic Combat SFX + SAM Action Feedback

Implemented first coherent production audio feedback layer with offline synthesized combat SFX and action-triggered SAM voice barks:
- **Offline Synthetic Combat SFX (11 PCM WAV Assets in `assets/sound/fx/`):**
  - Player Lasers: Differentiated timbres for POWER I (`laser_power_1.wav`, crisp synthetic pulse), POWER II (`laser_power_2.wav`, heavier twin-pulse), and POWER III (`laser_power_3.wav`, sharp rapid arcade burst).
  - Target Hit Confirmation: Short 35ms digital click/tick on valid projectile impact (`hit_confirmed.wav`).
  - Enemy Destruction: Energized mechanical rupture/fracture (`enemy_destruction.wav`) hooked directly into `_on_destruction_start` of disassembly bursts.
  - Shield vs Hull Damage: Glassy digital dispersion for Shield collapse (`shield_impact.wav`) vs dull mechanical strike for Hull damage (`hull_impact.wav`). Strictly zero vocal groan/ouch on player damage.
  - Shield Recharge: Rising synthesized energy sweep (`shield_recharge.wav`) on natural 30s recharge completion and RMB power transfer.
  - POWER Tier Transitions: Ascending harmonic chime on tier-up (`power_tier_up.wav`) and descending de-energize tone on hit penalty (`power_tier_down.wav`).
  - Barrel Roll: Dynamic whoosh/phase-roll SFX (`barrel_roll.wav`).
- **SAM Action Feedback & Bark Engine:**
  - Shield Transfer Success: `shieldup.wav` triggered alongside recharge SFX.
  - Shield Transfer Refusal: `kill_more.wav` triggered with minimal overlap protection (anti-stacking without arbitrary lockouts).
  - Power Tier Advancement: `more_power.wav` on reaching Tier II; `i_have_a_machine_gun.wav` on reaching Tier III.
  - Barrel Roll Action Barks: Deterministic non-repeating shuffle from approved 5-line pool (`sexy.wav`, `yahoo.wav`, `nice.wav`, `oh_yeah.wav`, `watch_me_roll.wav`).
- **Gameplay Authority Preserved:**
  - Zero changes to weapon logic, power progression math, survival thresholds, or combat balance.
- **Verification:** Headless integration test suite and campaign runtime passed cleanly (exit code 0).

### Stage 1 Starfield Profile 1 / DEF Production Integration

Promoted the manually approved Stage 1 starfield configuration from the Visual Lab into production gameplay:
- **Authoritative Stage 1 Forward Depth Shader (`src/stage1_starfield.gdshader`):**
  - Fullscreen spatial quad implementation based on Hazel Quantock's CC0 `Interstellar` algorithm.
  - Frozen Profile 1 / DEF values: Density = 1.00, Streak Length = 1.30, Depth Range = 49.0, Brightness = 2.65, Chromatic Separation = 1.55, Calm Softness = 0.75, Peripheral Intensity = 1.55, Master Intensity = 0.90.
- **Stage 1 Music Clock Synchronization (160 BPM / 1 BAR):**
  - Consumes existing production `AudioStreamPlayer` playing `Wireframe Overdrive.ogg`.
  - Modulates Calm Radius between $0.74 \leftrightarrow 1.00$ over 1.5s (1 bar) via smooth sinusoidal breathing curve.
- **Authoritative Stage 1 Wave Speed Progression:**
  - Wave 1 = 1.05 | Wave 2 = 1.18 | Wave 3 = 1.32 | Wave 4 = 1.48.
  - Smooth 1.5s cosine ease-in/out transitions between wave speeds.
  - Chromatic Separation remains fixed at 1.55 across all of Stage 1.
- **Seamless Run Intro & Stage Transition Integration:**
  - Continuous music phase and starfield motion from $t = 0.0$ through the 13s Run Intro into Wave 1 without snapping or phase jumps.
  - Preserved backward compatibility for Stage 2/3 transitions and Hero Moments via dual shader/MultiMesh controller in `Starfield`.

### Stage 2 Visual Production Integration (Nebula + Volcanic Planet Impostor Sky)

Promoted the manually approved Stage 2 visual system from the Visual Lab into production gameplay using the proven WorldEnvironment Sky background architecture:
- **True Background Architecture (`src/stage2_sky.gdshader` & `src/stage2_visuals.gd`):**
  - Integrated directly into `WorldEnvironment.environment.sky` (Background Mode = `BG_SKY`), establishing true background authority behind all 3D gameplay.
  - Guarantees deterministic rendering order: `Stage 2 Sky (Far Nebula -> Planet -> Near Nebula) < MultiMesh physical stars < Player Ship / Enemies / Lasers / Shields / Bursts < HUD / Canvas UI`.
  - Zero depth competition, zero clipping against gameplay elements.
  - Multi-pass composition unified in shader: Far Nebula (`z >= planet_depth_split`) -> Volcanic Planet Impostor (analytical halo + lava pulse + atmosphere rim) -> Near Nebula (`z < planet_depth_split` with `foreground_occlusion`).
- **Authoritative Metal Candidate Frozen Profile:**
  - Nebula: Speed = 1.15, Density = 1.10, Depth Range = 46.0, Slices = 13, Scale = 1.60, Scale Variation = 0.80, Drift = 0.60, Rotation = 0.60, Opacity = 0.30, Contrast = 1.15, Emission = 2.50, Detail Scale = 2.20, Detail Strength = 0.75, Deformation = 0.75, Peripheral = 1.45, Master = 1.10.
  - Colors: Base Dark = `#070217`, Energy A = `#731FBF`, Energy B = `#105BA2`, Filament = `#080866`, Initial Energy Bias = +0.25.
  - Planet Optics & Life: Planet Glow = 1.40, Halo Intensity = 1.20, Halo Radius = 1.28, Halo Softness = 0.40, Edge Fade = 0.02, Atmospheric Breath Amount = 0.12 (Speed = 0.25), Lava Base = 1.40, Lava Pulse Amount = 0.25 (Speed = 0.55), Lava Selectivity = 1.60.
- **Wave-Based Evolution & Continuous Planet Approach:**
  - W1–W4 smooth 1.5s cosine interpolation for nebula parameters: W1 (`Bias = +0.25`, `Calm R = 0.48`, `Calm S = 0.49`), W2 (`Bias = -0.15`, `Calm R = 0.61`, `Calm S = 0.59`), W3 (`Bias = -0.55`, `Calm R = 0.74`, `Calm S = 0.69`), W4 (`Bias = -1.00`, `Calm R = 0.86`, `Calm S = 0.79`).
  - Continuous planet approach mapping: W1 FAR (`Progress = 0.00`, `Scale = 0.45`, `X = 140.0`, `Y = -50.0`, `Depth = 0.75`, `FgOcclusion = 0.90`) $\rightarrow$ W2 MID (`Progress = 0.33`) $\rightarrow$ W3 CLOSE (`Progress = 0.66`) $\rightarrow$ W4 HUGE/EDGE (`Progress = 1.00`, `Scale = 3.20`, `X = 440.0`, `Y = -140.0`, `Depth = 0.15`, `FgOcclusion = 0.45`).
- **Full Campaign Integration & Regression Protection:**
  - Stage 1 Sky starfield, music sync, and wave speeds remain 100% regression-free.
  - Clean activation on entering Stage 2; clean deactivation and reset on entering Stage 3 or restarting Stage 1.
  - Automated simulation & headless verification suites passed cleanly (exit code 0).

### Hero Moment 1 — Stage 1 $\rightarrow$ Stage 2 Authored Transition

Implemented continuous 3.5s authored cinematic handoff connecting Stage 1 (Deep Space) and Stage 2 (Planetary Approach):
- **Obsolete Planet Removal:**
  - Disabled legacy 3D celestial sphere from Stage 1 clear and transition; Stage 2 Sky shader impostor retains sole volcanic planet authority.
- **3-Phase Dynamic Choreography (3.5s total):**
  - **Phase 1: Surge & Acceleration (0.0s – 1.2s):** Ship surges forward into scene depth ($Z \approx -1.2$) with subtle pitch and banking sway; camera pushes in ($Z = 12.0 \rightarrow 11.5$); starfield speed ramps smoothly ($1.48 \rightarrow 3.2$), streak length increases ($1.30 \rightarrow 3.0$), target FOV kicks ($65^\circ \rightarrow 74^\circ$).
  - **Phase 2: Hyperspace Streaks & Emergence (1.2s – 2.4s):** Starfield hands off seamlessly to Stage 2 Sky shader; evaluates 48 angular radial hyperspace streaks and electric cyan/white core compression flare peaking mid-transition ($u = 0.5$) while Stage 2 nebula emerges smoothly ($0.0 \rightarrow 1.0$); ship glides with counter-bank.
  - **Phase 3: Settle & Title Banner (2.4s – 3.5s):** Ship settles cleanly back to canonical gameplay pose ($Z = 0.0$); camera returns to standard framing ($Z = 12.0$, $\text{FOV} = 68.0^\circ$); "STAGE 2 — PLANETARY APPROACH" banner displays; Stage 2 W1 planet starts at FAR state; control unlocks cleanly as Stage 2 Wave 1 begins.
- **Gameplay Authority & Safety:**
  - Player input locked (`set_intro_locked(true)`) during sequence; zero modification to weapon, collision, or power values.
  - Fully interruptible/resettable on `[0]` restart.
  - Headless verification passed cleanly (exit code 0).

### Stage 3 Production Direct Lab Replacement (Metal Vortex Screen-Space + Glow Restore)

Superseded the rejected sky-shader conversion and removed player-anchored structures, establishing the direct productionization of the manually approved Metal Shader:
- **Direct Screen-Space CanvasItem Architecture:**
  - Uses `Stage3Visuals` (`CanvasLayer` at `layer = -10`) hosting fullscreen `ColorRect` running the exact approved `res://art_tests/stage3_metal_shader.gdshader`.
  - Preserves exact screen-space coordinate semantics ($[-1, 1]$ centered aspect domain) guaranteeing visual identity with the approved Lab.
  - Positioned strictly behind all primary 3D gameplay entities (player, enemies, projectiles) and HUD (`CanvasLayer` at `layer = 1`).
- **Structure Removal (`StructuresCount = 0` & `FlowParticles = 0`):**
  - Completely removed the 4 physical 3D energy structures, inner `SubViewport`, inner `WorldEnvironment`, and per-frame mesh generation from Stage 3 production. Zero geometry or particles rendered.
- **Forward+ Glow & Emissive Restoration:**
  - In Stage 3, `WorldEnvironment.environment.background_mode` is set cleanly to `Environment.BG_CANVAS`, drawing 3D scene elements directly over the `-10` CanvasLayer.
  - Full Forward+ HDR bloom/glow and enemy wire emissive intensity (`emission_energy_multiplier = 3.5`, `wire_energy_multiplier = 4.5`) are fully preserved and identical to Stage 1 and Stage 2.
  - Resolved `starfield.gd` deactivation conflict that was previously stomping `background_mode = BG_COLOR`.
- **Analytical Destination Planet Continuity:**
  - Stage 3 Wave 1 inherits and converts Stage 2 Wave 4 final authority (`Stage2Visuals.get_w4_final_planet_state()`) into Lab screen-space coordinates (`Scale = 0.360`, `UV = (0.432, -0.123)`), eliminating jumps or recentering pops.
  - Continuous wave approach progression (W1 $\rightarrow$ W4): W1 ($0.360$, speed $0.55$, swirl $2.20$, ring $0.65$, dist $0.030$) $\rightarrow$ W2 ($0.560$, speed $0.85$, swirl $3.00$, ring $0.60$, dist $0.050$) $\rightarrow$ W3 ($0.860$, speed $1.25$, swirl $4.10$, ring $0.52$, dist $0.080$) $\rightarrow$ W4 ($1.250$, speed $1.75$, swirl $5.40$, ring $0.45$, dist $0.120$) with smooth 1.80s cosine interpolation (`ApproachDuration = 1.80`).
- **Status:** Integrated, automated test verified with exit code 0 (`test_stage3_production.gd`), ready for Metal's manual playtest.

### Stage 3 Vortex Stabilization & Validated Approach Profile

Two follow-up fixes (`b9c2cac`, `6d41a01`) stabilized the vortex/planet handoff described above and **supersede the static W1 planet numbers frozen in the entry above**. Current production values in `src/stage3_visuals.gd`:
- **Vortex motion parameters are unchanged and re-validated**: `speed`/`swirl`/`ring_radius`/`lens_distortion` per wave remain W1 (0.55, 2.20, 0.65, 0.030) → W2 (0.85, 3.00, 0.60, 0.050) → W3 (1.25, 4.10, 0.52, 0.080) → W4 (1.75, 5.40, 0.45, 0.120), interpolated over `APPROACH_DURATION = 1.75s`.
- **Planet scale/UV is now dynamically resolved at the Stage 2→3 handoff instead of purely static**: `_resolve_handoff_from_stage2()` reprojects Stage 2's actual final W4 planet state into Stage 3's screen-space UV domain (clamped `scale ∈ [1.50, 2.00]`, `uv_x ∈ [0.60, 0.75]`, `uv_y ∈ [-0.25, -0.15]`) so the planet does not pop at the transition. The `WAVE_CONFIGS` table's static fallback planet values are now `planet_scale` 1.778 → 2.150 → 2.650 → 3.200 and `planet_uv` (0.679,-0.216) → (0.520,-0.160) → (0.350,-0.100) → (0.150,-0.040) for W1→W4 — larger than the originally-frozen 0.360→1.250 scale range documented above, which is now historical/superseded.
- **New PRE-W1 candidate vortex profile**: `speed 0.25, swirl 1.20, ring_radius 0.74, lens_distortion 0.010`, cosine-interpolated into W1 over `pre_w1_duration = 1.80s`.
- Structural opacity/intensity constants (`VORTEX_OPACITY 0.70`, `BODY_OPACITY 1.40`, `RING_OPACITY 0.95`, `SPARK_OPACITY 1.00`, `RING_INTENSITY 2.40`, `PLANET_INSIDE_BRIGHTNESS 0.40`, `PLANET_INSIDE_OPACITY 0.15`, `VORTEX_OVER_PLANET 1.10`) unchanged.
- Production shader remains `art_tests/stage3_metal_shader.gdshader` (shared/authoritative; the `art_tests/stage3_metal_shader_lab.gd`/`.tscn` controller is still lab-only and not loaded by `greybox_arena.tscn`). Legacy physical-star `MultiMesh` remains hidden for all W1-W4 vortex waves, only transiently visible during the PRE-W1 handoff.
- **Verification:** `test_stage3_production.gd` asserts all values above (structural constants, PRE-W1 and W1 settled vortex params, wave transition deltas, Stage1/2/3 activation exclusivity).

### Boot Flow: MetalLabs Splash → Main Menu → Story Intro → Run Intro

Full pre-gameplay presentation chain implemented and integration-tested end to end (`test_main_menu.gd`, `test_story_intro.gd`):
- **Sequence:** MetalLabs Splash → Main Menu → Story Intro (6 static arcade panels) → Run Intro (pre-existing 13s cinematic) → Stage 1 Wave 1. Each stage is independently disable-able via `greybox_arena.gd` exported flags `main_menu_enabled`, `story_intro_enabled`, `intro_enabled`.
- **MetalLabs Splash + Main Menu (`src/main_menu.gd`/`.tscn`):** logo fade/hold/fade (5.0s, skippable) into a 3-option arcade menu (`KICK IT TO START!`, `- FULL SCREEN / WINDOW -`, `- SEE YA, IN THA SCENE! -`) navigable by keyboard (↑↓/W/S + Enter/Space) or mouse (hover + click). Confirm/toggle-window/exit actions get a short perceptual delay (0.18s) after their glitch/click feedback before firing.
- **Animated vector-space Main Menu backdrop (`src/main_menu_background.gdshader`):** procedural (no textures) 1980s-arcade scene — perspective floor grid + horizon glow, scrolling analytic mountain ridgelines, a slowly-rotating wireframe "globe" planet (foreshadowing the enemy homeworld), sparse twinkling starfield, and occasional wireframe comets.
- **Focus/confirm glitch + UI audio (`src/main_menu.gd`):** changing the selected option (keyboard nav or hovering a *different* option) plays `focus.mp3` + a short horizontal jitter tween; confirming plays `click.mp3` + a stronger jitter. Selected option "breathes" (purple, faster) vs unselected (blue, subtler) via the same font-shadow-glow technique used on the Stage HUD.
- **Arcade Story Intro (`src/story_intro.gd`/`.tscn`):** 6 static full-image panels with authored text, per-panel typewriter reveal (`text_chars_per_second`, now `@export_range(10.0, 50.0)`, default 32.0), fade-in/hold/fade-out per panel. Skip (`ESC`) and confirm/advance (`SPACE`/`ENTER`/left click) both supported; confirm is context-sensitive (completes fade → starts typing → reveals full line → advances panel, matching current state).
- **Deterministic intro→gameplay mouse handoff:** `Input.mouse_mode` is `MOUSE_MODE_CAPTURED` for the duration of Story Intro + Run Intro (so an arbitrary desktop cursor position can't leak into gameplay) and restored to `MOUSE_MODE_VISIBLE` exactly when Stage 1 unlocks input; the reticle/aim is explicitly initialized to a canonical viewport position (horizontally centered, over the ship, below the Stage 1 title) via `_init_canonical_aim()` in `src/greybox_arena.gd`, rather than inheriting whatever the OS cursor happened to be doing during the intro. Covered by `test_story_intro.gd`'s "DETERMINISTIC STAGE 1 AIM HANDOFF" integration section. This is a polish/fix, not a new input subsystem — targeting, firing, movement, and reticle behavior after handoff are unmodified.
- **Shared CRT/scanline presentation overlay (`src/arcade_display_overlay.gdshader`):** applied as a topmost `ArcadeOverlay` `ColorRect` on both Main Menu and Story Intro — fine scanlines, a cheap fake-bloom boost on already-bright pixels, and a subtle sinusoidal flicker, each scene with independently tuned intensity (Story Intro more restrained than Main Menu).
- **Stage Announcements Polish:** new arcade pixel fonts (Ikaruga, BoldPixels); Stage title banners now voice-tied one-shot per stage entry (Stage 1 → `give_back_my_beer.wav`, Stage 2 → `where_is_my_beer.wav`, Stage 3 → `heres_sam.wav`); Stage/Wave/Banner labels use a shared breathing-glow presentation (`_apply_structural_glow()`). `lights_out.wav` was added as an asset but is not currently referenced anywhere in `src/` (unused).
- **WAVE progress bar restyle:** re-skinned to a purple/magenta neon `StyleBoxFlat` (background near-black purple, fill bright HDR-punched magenta) with a white-flash "change-punch" (`_punch_wave_bar()`) whenever its value changes. Re-skin of the existing bar, not a new HUD element.
- **Verification:** `test_main_menu.gd`, `test_main_menu_polish.gd`, `test_main_menu_background.gd`, `test_story_intro.gd`, `test_stage_announcements.gd`, `test_arcade_display_overlay.gd` all pass headless.

### RAY-FAN Visual System — 3-State Vision Cycle, Now Introduced In-Run via Hero Moment 1

A synthetic-vision system for the player, implemented directly in the production scene/script (`src/greybox_arena.gd`, `src/greybox_target.gd`, mesh visuals under `art_tests/*_mesh_visual.gd`) and **now narratively introduced as part of the actual run** (Hero Moment 1, Stage 1 → Stage 2), not merely a background dev toggle. The `V` key remains available afterward for free cycling during gameplay.
- **3-state cycle:** `RayFanMode { OFF, RETINA_PROTECTION, TARGET_VISION }`. `V` cycles `OFF → RETINA_PROTECTION → TARGET_VISION → OFF → ...` (no reverse input). The earlier binary `OFF/ON` enum has been fully replaced.
- **RETINA_PROTECTION profile (frozen, `RAYFAN_PROFILE` in `src/greybox_arena.gd`):** Enemy Panel Attenuation fixed at **0.25**; Enemy Wire Energy starts tuned at **1.00** (range 1.00–4.50, live-adjustable via Numpad `-`/`*`, dev-only, active in this mode only); Lens Opacity starts at **0.40** (range 0.40–1.00, Numpad `4`/`5`, dev-only, active in this mode only); Frame Opacity **fixed at 1.00**; Lava Emissive/Albedo Heat start at **0.00** (Numpad `1`/`2` and `7`/`8`, dev-only, active in this mode only); Atmosphere **fixed at 1.00**.
- **TARGET_VISION profile (`RAYFAN_TARGET_VISION_PROFILE`, initial prototype values pending Metal's visual tuning):** fullscreen filter branch inside the same `art_tests/rayfan_retina_filter.gdshader` (monochrome cyan/blue shift, scanlines, tiny interference noise, restrained vignette — no second shader/pipeline). Enemy Panel Attenuation **0.15**, Enemy Wire Energy **4.00**, and the dominant VectorContours wire color is force-overridden to a bright white/blue-white HDR contact color (`Color(0.80, 0.95, 1.00)`) across all five archetypes via an optional `wire_color_override` argument added to the existing `set_rayfan_visual_state()` contract — archetype base hues (`wire_emission_color`) are never mutated, so switching modes restores them automatically. Numpad tuning keys are RETINA_PROTECTION-only and do not affect TARGET_VISION. **Visual tuning of TARGET_VISION world/filter values is explicitly deferred to Metal.**
- **Lens/Frame split:** `assets/Textures/ray-fan_lens.png` (translucent, tunable opacity) renders beneath `assets/Textures/ray-fan_frame.png` (fixed opaque) — both `TextureRect` nodes under the arena's `CanvasLayer`, draw order verified by `test_rayfan_playtest.gd`. Both modes currently share the same visor mask scale/offset and lens opacity (no independent TARGET lens tuning yet).
- **Per-enemy wiring:** `GreyboxTarget.set_rayfan_visual_state(panel_attenuation, wire_energy, wire_color_override = null)` syncs each enemy's wire energy/panel attenuation/contact-color override from the arena's current RAY-FAN state on spawn and on every mode change — including enemies spawned mid-TARGET_VISION.
- **Hero Moment 1 tutorial integration (`src/greybox_arena.gd`, `HM1RayFanPhase` local state machine):** appended after the existing Stage 1 → Stage 2 Hero Moment surge/streak/settle presentation (still starts from `RayFanMode.OFF`, forced as a safety baseline). Sequence: SAM `these_lights_are_killing_me.wav` → existing `RayFanLens`/`RayFanFrame` slide down into their normal authored position via a short Tween (visor physically present, RAY-FAN state still OFF) → banner prompt "RAY-FAN™ SYSTEM READY / PRESS [V] TO ENGAGE" → **Hero Moment blocks indefinitely** until the player presses `V` → the existing single global `_unhandled_input` V-handler performs the normal `OFF → RETINA_PROTECTION` transition (no duplicate/second input path), which plays `Rayfan_visor_on.wav` through the existing RAY-FAN audio authority → SAM `oh_yeah.wav` (sequenced after that clip's own length so the two lines don't overlap) → brief hold → Hero Moment completes into Stage 2 normally. Normal free `V` cycling (`RETINA_PROTECTION → TARGET_VISION → OFF → ...`) resumes immediately afterward, unrestricted.
- **Temporary tuning instrumentation (dev-only, NOT player-facing):** the Numpad tuning keys above (RETINA_PROTECTION-only), an on-screen debug HUD label (`RayFanHUDLabel`) printing live values + key legend per mode, and on-screen debug banners on every adjustment. None of this is shipped player UI.
- **Baked-lava selectivity: still DEFERRED / not currently wired.** `lava_selectivity` exists only as a fixed shader uniform (`art_tests/stage3_metal_shader.gdshader`, default 1.6) with no exported control anywhere; `Stage3Visuals` has lava setter methods (`set_planet_lava_emissive_factor()` etc.) but their wiring back into the shader has not been independently re-verified in this pass. TARGET_VISION reuses the exact same RETINA_PROTECTION lava/atmosphere suppression call, not a new wiring path — see Inconsistencies.
- **Verification:** `test_rayfan_lab.gd` (separate experimental `art_tests/rayfan_visual_lab.tscn` mask-tuning tool, lab-only), `test_rayfan_playtest.gd` (full 3-state cycle, RETINA_PROTECTION exact values, TARGET_VISION white-contact profile across all 5 archetypes, color restoration, repeated-cycle stability, Stage 3 lava/heat/atmo overrides), `test_hero_moment_1_rayfan.gd` (the Hero Moment 1 tutorial sequence end-to-end) all pass headless.

### Hero Moment 2 — Stage 2 → Stage 3 Warp Formation

The existing ~8s Hero Moment 2 (Stage 2 W4 clear → Stage 3) is now a deliberate warp-formation spectacle instead of a hard cut, choreographed entirely inside the existing 8s window / existing `Wireframe Ascension.ogg` timing (`src/greybox_arena.gd`, `src/stage3_visuals.gd`, `art_tests/stage3_metal_shader.gdshader`) — no second shader, no SubViewport, no new render stack.
- **RAY-FAN forced disengage:** at Hero Moment 2 entry, RAY-FAN is forced directly to `OFF` through the existing `_set_rayfan_mode()` authority (not a simulated `V` cycle). If it was active, `RayFanLens`/`RayFanFrame` animate sliding up off-screen (~0.5s) and `change_rayfan_view.wav` plays exactly once (sequenced after the existing `sound_approaching` SAM line so neither cuts the other off, since both share the single `HeroAudioPlayer`); if already `OFF`, no extra sound plays. `V` is locked (no mode change, no audio) for the duration of Hero Moment 2 and restored the instant Stage 3 begins.
- **Warp aperture (the reveal trick):** rather than trying to make Stage 2's sky (`Environment.background_mode = BG_SKY`) and Stage 3's vortex CanvasLayer (`BG_CANVAS`) coexist as two simultaneous "true backgrounds" (mutually exclusive on one `Environment`), `Stage3Visuals` is temporarily rendered as a **foreground overlay** (`layer = 0`, above the 3D scene/Stage 2 sky, below the HUD at `layer = 1`) starting ~2s into Hero Moment 2, and its existing shader gained a small growing-circle alpha mask (`transition_aperture_enabled/radius/feather` uniforms in `stage3_metal_shader.gdshader`, default `false`/`0.0` — zero behavior change for normal Stage 3 gameplay). Outside the aperture the shader outputs alpha 0, so Stage 2 shows through untouched; inside it, the existing vortex (already running its own existing PRE-W1 intensity ramp) is fully visible. `Stage3Visuals.set_stage_active()` gained an `affect_background` parameter (default `true`) so this early preview activation does **not** flip `Environment.background_mode` prematurely — a new `apply_background_takeover()` method does that once, separately, at the real handoff.
- **Choreography:** aperture radius grows `~2.0s→6.5s` (quadratic ease-in, small anomaly → dominant portal, Stage 2 still visible around it) then `~6.5s→7.7s` ENGULF (cubic ease-in, aggressive accelerating expansion to full-screen coverage) using only the existing vortex content — no second portal graphic. At the existing 8s trigger, the real Stage 3 handoff runs exactly as before (`_start_stage(StageID.STAGE_3_HYPERSPACE)`, unmodified duration/trigger/music timing) and additionally: `Stage3Visuals.layer` restored to `-10`, `apply_background_takeover()` called (background swap without re-triggering PRE-W1 a second time), `transition_aperture_enabled` set back to `false`. Stage 3 receives the exact existing W1 production profile (speed 0.55 / swirl 2.20 / ring 0.65 / lens 0.030) and `STAGE 3 / KNOCK KNOCK` unchanged.
- **No new dialogue:** the existing `sound_approaching` SAM line is the only voice line in Hero Moment 2, exactly as before (just re-sequenced when a disengage sound also needs to play first).
- **Verification:** `test_hero_moment_2_warp.gd` (forced disengage + single/no audio, V-lock + restore, small→monotonic→full aperture growth, Stage 2 visibility during formation, exact W1 handoff, no leaked transition state) and `test_audio_flow.gd` (Wireframe Ascension.ogg timing/continuity across Stage 2 → Hero Moment 2 → Stage 3, unmodified) both pass headless.

### FIX — Deterministic Intro Aim Handoff

Small polish cut (present in the working tree; see boot-flow entry above for the full description) making the reticle/aim state deterministic at the exact moment Stage 1 becomes player-controlled, instead of inheriting whatever the real OS mouse position was during Story Intro/Run Intro. No targeting, firing, movement, or reticle-lock behavior was changed.

### Minimal Run Pause Menu

`ESC` during active gameplay (Stage 1, Hero Moment 1, Stage 2, Hero Moment 2, Stage 3) opens a minimal pause menu (`src/pause_menu.tscn`/`.gd`, instanced as an always-present child of `greybox_arena.tscn` alongside `MainMenu`/`StoryIntro`) with exactly two options: **RESUME** and **MAIN MENU** — no settings, no confirmation dialog.
- **Real pause, not manual freezing:** uses actual `get_tree().paused = true`/`false`. `PauseMenu` runs at `PROCESS_MODE_WHEN_PAUSED` so it stays interactive (keyboard + mouse) while every other subsystem (enemies, wave/Hero Moment timers, RAY-FAN, POWER, Shield/Hull, camera lerps, HUD) freezes automatically with zero per-subsystem bookkeeping. Resume restores exactly where the run was — no state is reset or reinitialized.
- **ESC is dual-purpose by construction, not by a shared handler:** the arena's own `_unhandled_input` (default pausable process mode) only ever sees `ESC` while the tree is NOT paused, so it can safely open the menu; once paused, the arena's own input handling stops firing entirely, and `PauseMenu`'s own opted-in `_unhandled_input` is the only thing that can see `ESC` (to Resume) or Up/Down/Enter (navigation). No double-handling, no shared guard flag needed.
- **Guarded to active gameplay only:** `_can_open_pause_menu()` refuses to open while `MainMenu`/`StoryIntro` are visible, during Run Intro, or once the player is lethally disabled (`player.is_lethal_disabled`) — Story Intro's own pre-existing `ESC`-skip behavior is completely untouched (mutually exclusive by state, not by input-consumption order).
- **MAIN MENU** unpauses first, then reuses the exact existing `_start_main_menu()` boot-flow authority (the same function called once at `_ready()`) — no scene-transition rewrite, no manual boot reconstruction. This is the project's first "return to Main Menu from an active run" path; by design there is no run-state cleanup (game is short, no save system) — background gameplay nodes are simply left behind under the Main Menu's opaque fullscreen background until a fresh run resets them via the existing `_start_stage(StageID.STAGE_1_DEEP_SPACE)` restart path.
- **Mouse mode:** captured/restored locally (`mouse_mode_before_pause`) around the pause; in practice Stage 1/2/3 gameplay already runs with `MOUSE_MODE_VISIBLE`, so this is a no-op safety net rather than a behavior change.
- **Visual:** reuses the existing manual label-based menu pattern from `main_menu.gd` (no native `Button`, no `Theme` resource, same neon color language) plus Metal's `assets/Textures/pause_menu/sam_relax_moment.png` illustration.
- **Verification:** `test_pause_menu.gd` (open/pause/interactive-while-paused/resume/state-preservation/mouse-mode/Main-Menu-handoff/guards/Story-Intro-regression) passes headless, alongside the full existing regression set (`test_main_menu*.gd`, `test_story_intro.gd`, `test_hero_moment_1_rayfan.gd`, `test_hero_moment_2_warp.gd`, `test_hero_moment_2_sam_choreography.gd`, `test_rayfan_playtest.gd`, `test_stage_visual_authority.gd`, `test_audio_flow.gd`).

### High Score + Credits — Arcade Score / Top 10 Raiders / Credits

The final minimal arcade score loop: enemy destroyed → points, run completed → final score → local Top 10 check → name entry if qualified → one combined TOP 10 RAIDERS + CREDITS screen. No combos/multipliers/accuracy bonuses/score chains/online leaderboard/accounts/progression system.
- **Score (`src/greybox_arena.gd`):** `var current_score: int`, awarded only from the existing real-kill authority (`_on_enemy_destroyed()`, never `_on_enemy_escaped()`) via a small explicit `ENEMY_POINT_VALUES` map — STINGER 100 / RAIDER 150 / RAMMER 200 / WEAVER 250 / INTERCEPTOR 300. Resets to 0 only when a genuine new run starts (`_start_stage(STAGE_1_DEEP_SPACE)`), never per-wave or per-stage/Hero-Moment. Displayed persistently via a new top-right `ScoreLabel` HUD ("SCORE 000000", 6-digit zero-padded), mirroring the existing `WaveLabel` styling/position convention.
- **Leaderboard (`src/leaderboard.gd`, new, `class_name Leaderboard`, static-function API, no autoload):** local Top 10 persisted as JSON at `user://top10_raiders.json`. Any missing/corrupt/malformed save data falls back safely to a factory Top 10 (never blocks game start). Factory names (not protected, can be pushed out): MINTER 18000 / SAM 15500 / MINJA 13000 / METAL 11000 / LUMEN 9000 / R-9A 7200 / JACKBURTON 5600 / JARVIS 4200 / LOGGRAINS 3000 / NISHIKADO 2000 — scaled against the real 12-wave run's guaranteed required-kill baseline (~12,400 from required kills alone: 29 STINGER-wave + 38 WEAVER-wave required kills across the 12 waves) with headroom for skilled pressure-target kills. Tie rule: an existing entry always wins an exact tie; a new equal-score entry is inserted immediately after it (deterministic, documented in-code).
- **Combined screen (`src/high_score_credits.gd`/`.tscn`, new, `class_name HighScoreCredits`, Node3D-rooted, instanced as a child of `greybox_arena.tscn`):** ONE screen — a static Top 10 panel (never scrolls) alongside an independently auto-scrolling, looping Credits panel (own `CanvasLayer` reusing the Main Menu's vector background shader). Name entry (max 10 chars, letters/numbers/hyphen, backspace, ENTER confirms, empty → "SAM" fallback) appears first only when the final score actually qualifies; `ESC` during name entry confirms rather than discarding a qualifying score. Two decorative 3D showcase slots (LEFT/RIGHT, phase-offset) cycle fade-in→rotate→hold→fade-out→next forever through the 5 enemy archetypes' existing visual-only `art_tests/*_mesh_visual.gd` scripts plus the player ship visual — no gameplay Area3D/AI/weapons instantiated, rendered via a second `Camera3D` toggled in the same viewport (no SubViewport).
- **Entry points:** Main Menu gained a 4th option, **HIGH SCORE** (`MenuOption` enum extended, `main_menu.gd`/`.tscn`), opening the combined screen in view-only mode (never mutates the leaderboard, no name entry). Stage 3 W4's existing 5s arrival banner (the current run's real completion point — Fortress does not exist yet) now chains into `_on_run_complete()` → evaluates the final score → name entry if qualifying → the combined screen → back to Main Menu.
- **License/attribution placeholder:** a "THIRD-PARTY ASSETS & LICENSES" section is reserved in the credits text with the two unambiguous attributions already known (Ikaruga font, UI SFX) and an explicit "[FULL THIRD-PARTY AUDIT PENDING]" placeholder — no license audit was performed as part of this cut.
- **Debug-only helpers (`greybox_arena.gd` `_unhandled_input`, same runtime-toggle convention as `F3`):** `F5` adds debug score, `F6` simulates a qualifying run-complete score and opens the flow, `F7` resets the leaderboard to factory defaults. Not exposed in production UI.
- **Verification:** `test_score.gd` (per-archetype point values on real kill, no award on escape, new-run-only reset, score survives wave/stage transitions, HUD formatting), `test_leaderboard.gd` (factory fallback on missing/corrupt/malformed data, descending order, insertion rank, cap at 10, tie rule, name fallback/clamp, save/load round-trip, factory reset), `test_high_score_credits.gd` (view-only never mutates leaderboard, Top10 population, ESC handoff, qualifying/non-qualifying completion flow, name entry typing/backspace/cap/char-filter, ENTER confirm + persistence, empty-name fallback, ESC-during-name-entry-confirms, Top10 static while Credits scroll and loop, tree never left paused, showcases are visual-only with no Area3D, dual-slot phase offset, full 6-subject cycle + loop, clean close/reopen with no leaked nodes, Pause Menu guarded while open) all pass headless. Existing `test_main_menu.gd`/`test_main_menu_polish.gd`/`test_main_menu_background.gd` navigation assertions were updated for the new 4-option enum (an intended structural change from this cut, not a regression) and pass; the full existing regression set (`test_pause_menu.gd`, `test_story_intro.gd`, `test_stage_announcements.gd`, `test_audio_flow.gd`, `test_stage_visual_authority.gd`, `test_rayfan_playtest.gd`, `test_hero_moment_1_rayfan.gd`, `test_hero_moment_2_warp.gd`, `test_hero_moment_2_sam_choreography.gd`) passes with zero regressions.

### Player Death / Run Failure Completion

Hull reaching 0 (`PlayerShip.player_lethal_condition`, an existing signal that was previously emitted but never connected to anything -- the prior "frozen limbo" gap) now converges into the exact same run-completion/leaderboard/High Score screen path as a successful Stage 3 finish, instead of the game continuing indefinitely with an immobile ship.
- **Death presentation (`greybox_arena.gd` `_on_player_lethal_condition()` / `_play_player_death_sequence()`):** on the signal, the player's visual is hidden and the existing Bastard geometric-disassembly burst authority (`art_tests/enemy_destruction_burst.gd`, unmodified structure) is reused directly -- a new `"player"` entry was added to its `ARCHETYPE_COLORS` map (cyan, matching the ToroidFighter's engine identity) and it falls back to the existing generic needle/delta-wing fragment blueprint (no new blueprint authored, no new destruction framework). A `"SAM DOWN / FINAL SCORE ######"` banner reuses the existing `_show_banner()` HUD authority. No smoke/fireball/debris-physics/cinematic system was added.
- **Freeze, not per-subsystem bookkeeping:** the whole sequence runs under `get_tree().paused = true`, reusing the exact same real-pause approach the Pause Menu cut already established -- enemy movement/spawning, wave timers, and HUD all freeze automatically with zero new bookkeeping. Only the destruction burst and the ~2.0s hold timer are exempted (`PROCESS_MODE_ALWAYS` / `process_always` timer) so the destruction actually plays out and reads clearly before the hand-off. The tree is unpaused again before the High Score screen opens.
- **Convergence (`_finalize_run(final_score)`):** both the Stage 3 W4 arrival timer (`_on_run_complete()`) and the death sequence now call this single shared function, guarded by `_run_finalized` so it (and the leaderboard/screen it opens) can only run once per run. `_on_enemy_destroyed()`/`_on_enemy_escaped()` additionally early-return once a run is finalizing/finalized, so a late in-flight kill/escape signal during the death sequence can never change the score after the fact.
- **Reset for the next run:** `PlayerShip` is a single persistent node across the whole session (never re-instantiated), so `_start_stage(STAGE_1_DEEP_SPACE)` now also calls a new `player.reset_for_new_run()` (Hull/Shield/Power restored, `is_lethal_disabled` cleared, visual made visible again, materials restored) and clears the arena's own `_run_finalized`/`_death_sequence_active` guards -- no stale death state leaks into the next run.
- **Verification:** new `test_player_death.gd` (Hull-0 triggers the flow exactly once, movement/firing disabled, destruction presentation begins, score snapshotted and immune to late cleanup signals, SceneTree genuinely paused during the sequence, qualifying/non-qualifying death scores both reach the existing name-entry/result flow correctly, a death-triggered screen returns to Main Menu, a new run fully resets Hull/Shield/visual/score/guards, and a successful Stage 3 completion still reaches the same screen through the shared `_finalize_run()`) passes headless, verified further with a real non-headless screenshot of the destruction burst + banner mid-sequence. Full existing regression suite (`test_score.gd`, `test_leaderboard.gd`, `test_high_score_credits.gd`, `test_pause_menu.gd`, `test_main_menu*.gd`, `test_story_intro.gd`, `test_stage_announcements.gd`, `test_audio_flow.gd`, `test_stage_visual_authority.gd`, `test_rayfan_playtest.gd`, `test_hero_moment_1_rayfan.gd`, `test_hero_moment_2_warp.gd`, `test_hero_moment_2_sam_choreography.gd`) passes with zero regressions.
- **Known limitation:** the tree-wide pause freezes all `_process()`-driven gameplay immediately, but a handful of pre-existing `get_tree().create_timer(...)` callbacks elsewhere in the file default to `process_always = true` and are not explicitly cancelled on death; in the unlikely case one is already in flight at the exact moment of death (e.g. a wave-transition timer mid-fire), it could still fire during the ~2s death hold. The score-mutation path itself is fully guarded regardless (see convergence above), so this cannot affect the recorded score -- only a theoretical, very-low-probability presentation edge case.

### Playable Metal Tutorial

A short, authored, linear, playable tutorial (~30-45s for a normal first-time player) now runs between Run Intro and the real Stage 1 announcement, teaching MOVEMENT, CONTINUOUS FIRE, POWER buildup, POWER→SHIELD transfer, and BARREL ROLL by exercising the real gameplay authorities directly -- not a generalized tutorial framework, not simulated mechanics. RAY-FAN is not taught, mentioned, or altered here; its canonical introduction remains Hero Moment 1, untouched.
- **Placement (`greybox_arena.gd`):** `_finish_run_intro()` (Run Intro's real completion point) now branches to `_start_tutorial()` instead of announcing Stage 1 directly; tutorial completion calls the new shared `_begin_stage_1_wave_0()`, which is also what the `intro_enabled = false` fast-path calls. New `@export var tutorial_enabled: bool = true` mirrors the existing `main_menu_enabled`/`story_intro_enabled`/`godot_splash_enabled` test-isolation convention.
- **Lesson state machine (`TutorialStep` enum: MOVEMENT → FIRE → POWER → SHIELD → BARREL_ROLL → COMPLETE):** lives directly in `greybox_arena.gd`, advanced by real signals already wired for other purposes -- `PlayerShip.power_changed` (fires on every real confirmed hit; also used to detect FIRE-step hit count and the real POWER II threshold), `PlayerShip.shield_changed` (real RMB transfer completion), `PlayerShip.barrel_roll_state_changed` (real roll execution) -- plus direct position-delta tracking for MOVEMENT. No new signals were added to PlayerShip except one small tutorial-only helper (see below); no fake POWER/shield/fire/movement simulation.
- **Training props:** a durable, non-shooting (`can_shoot = false`, `health` overridden) STINGER dummy target is spawned via the existing `_spawn_enemy()` authority (now returns the spawned `GreyboxTarget`) for the FIRE/POWER lessons, auto-respawned if destroyed early; a single slow `HostileBullet` (existing scene, reused as-is) telegraphs the BARREL ROLL lesson. Both are cleaned up (`queue_free()`) at the relevant step transition and at tutorial completion -- no stale props reach Stage 1.
- **Score/quota isolation:** `_on_enemy_destroyed()`/`_on_enemy_escaped()` early-return entirely while `tutorial_active` (checked before the existing `_run_finalized`/death-sequence guards), so tutorial kills never touch `current_score`, `total_kills`, or real wave-quota (`required_targets_remaining`) bookkeeping -- no second scoring/leaderboard path.
- **SHIELD lesson setup:** a new `PlayerShip.tutorial_force_shield_down()` stages the precondition (shield down, `is_shield_active/current_shield/shield_recharge_timer` set directly, same fields `take_damage()` already sets) without that function's POWER-tier penalty, since the lesson specifically needs POWER II to still be available for the real RMB transfer. The transfer itself (`try_power_shield_transfer()`, triggered by the player's real right-click) is completely unmodified.
- **HUD:** `PowerLabel`/`PowerBar`/`RollLabel` -- pre-existing HUD elements that already tracked real state via `.text`/`.value` but were never actually shown to players (`visible` was never set true anywhere) -- are made visible starting at tutorial launch, and stay visible for the rest of the run. No layout/position/style change; this was the smallest way to satisfy the tutorial's explicit requirement that the player watch POWER change and shield return live, since those are the same elements the run already maintains.
- **Presentation (`src/metal_tutorial.gd`/`.tscn`, new):** a bottom-anchored transmission (large action-order label + control-hint label + a small Metal portrait/dialogue panel), reusing the 4 user-authored `assets/Textures/tutorial/metal_avatar_*.png` portraits with a cheap 4-frame retro talk-cycle (avatar_1→2→3→2 at ~7 FPS) and avatar_4 reserved for the final approval beat. Deliberately placed in the previously-unused bottom third of the screen so it never overlaps WAVE/POWER/ROLL (top-left), SCORE (top-right), or the reticle/targeting area (center) -- verified with real screenshots at each lesson.
- **STAGE 1 VOICE TIMING CORRECTIVE:** `give_back_my_beer.wav` previously played at `_start_stage(STAGE_1_DEEP_SPACE)`'s entry -- up to a full Run Intro (and now tutorial) before its own banner ever appeared. It now plays only inside the new `_begin_stage_1_wave_0()`, exactly alongside the real `"STAGE 1 / GIVE BACK MY BEER"` banner and `_start_wave(0)`, for both the tutorial path and the `intro_enabled = false` fast path. Stage 2/3 announcement voice timing is untouched.
- **Verification:** new `test_metal_tutorial.gd` (tutorial starts after Run Intro and before any Stage 1 banner; voice does not play during the tutorial; no wave progression or score/quota contamination from tutorial kills; MOVEMENT ignores a trivial nudge but advances on real movement; FIRE requires multiple real confirmed hits; POWER completes exactly at real POWER II; SHIELD is completed only by the real RMB transfer with real POWER decrease/shield return observed; BARREL_ROLL is completed only by the real roll authority; full cleanup with the voice line correctly synced to the Stage 1 banner; Stage 2 announcement unaffected; a new run restarts the tutorial cleanly with no stale props/state) passes headless, plus real non-headless screenshots of every lesson and the final Stage 1 hand-off at 1920x1080. Full existing regression suite (17 other test files, including `test_player_death.gd`, `test_hero_moment_1_rayfan.gd`, `test_hero_moment_2_*.gd`, `test_story_intro.gd`, `test_main_menu*.gd`) passes with zero regressions.

### Fortress Run — Cut 0N (Production Integration I)

- **Clean Production Scene Separation:** Created dedicated production files `src/fortress_stage.tscn` and `src/fortress_stage.gd` (class name `FortressStage`), migrating from the experimental `art_tests/fortress_integration_test.*` testbed.
- **Production Authority Reuse:** Directly reuses production `PlayerShip` (`res://src/player_ship.tscn`), production `AimReticle` (`src/aim_reticle.gd`), `Reticle3DMarker`, and Physics DirectSpaceState Layer 16 targeting / centroid lock logic.
- **Production HUD:** Uses glowing Ikaruga font (`Ikaruga.ttf`) for Stage, Wave, Score, Power, and Roll indicators, matching the main game HUD presentation.
- **Structural Grammar:** Preserves discrete `HAZARD` (160 u/s, 0 turrets, 1..3 pieces) and `ARMED` (60 u/s, 1 piece, VERTICAL with 1 RED turret / HORIZONTAL with 2 YELLOW turrets, DIAGONAL_X excluded).
- **Physical Velocity & Combat:** 1-hit/2-hit turret HP contracts, player POWER reward upon turret damage, host structure survival after turret destruction, and one-time host velocity inheritance at muzzle fire.
- **Temporary Visual Isolation:** Background shader marked explicitly with `TEMPORARY_REFERENCE_VISUAL / DO_NOT_SHIP` annotation.
- **Automated Validation:** `test_fortress_production_integration.gd` passes all 7 validation test suites cleanly.

### Fortress Run — Cut 0O (Armed Flying Enemy Integration)

- **Standalone F6 Direct Execution:** Fortress stage (`res://src/fortress_stage.tscn`) is directly runnable and testable via Godot F6 without modifying the authoritative normal game entry (`res://src/greybox_arena.tscn`).
- **Production Flying Enemy Authorities Reused:**
  - `GreyboxTarget.Archetype.STINGER` (RED): persistent lateral/diagonal anchor pressure ($Z = -36.0$, HP $3$).
  - `GreyboxTarget.Archetype.RAIDER` (GREEN): fast crossing harassment pass ($Z = -38.0$, HP $1$).
  - Small production squadron: 2x RAIDER in `LINE_H` formation.
- **ARMED Encounter Aerial Composition:**
  - Exactly 2x STINGER (RED) spawned with each armed host structure.
  - PLUS exactly 1 variable secondary aerial component: 1x RAIDER (~65%) OR 1x small squadron (~35%).
  - RAIDER and squadron are strictly mutually exclusive.
  - HAZARD encounters remain pure structural dodge pressure (0 turrets, 0 flying enemies, 160 u/s).
- **Targeting & Combat Coexistence:**
  - Production Layer 16 physics ray query recognizes turrets and flying enemies seamlessly, updating target lock HUD.
  - Player laser damage, POWER charge generation, enemy destruction, and scoring (+100 STINGER, +150 RAIDER, +250 Turret) verified.
  - Turret cooldown ($2.2\text{s}$) and charge telegraph ($0.52\text{s}$) preserved intact for gameplay evaluation.
- **Automated Validation:** `test_fortress_flying_enemy_integration.gd` passes all 8 test suites cleanly.

### Fortress Run — Cut 0P (Interleaved Encounter Rhythm & Physics Fix)

- **Separated Encounter Rhythm:** Separated flying-enemy squads from ARMED structural setpieces to eliminate concurrent clutter.
- **Turret Physics Destruction Fix:** Fixed `Area3D` physics query blocked signal error by deferring monitorable/monitoring state transitions (`set_deferred("monitorable", false)`).

### Fortress Run — Cut 0Q (Independent Track Cooldowns)

- **Independent Dual-Track Architecture:** Separated STRUCTURE track (HAZARD @ 160 u/s or ARMED @ 60 u/s) and AERIAL track (2x STINGER + 1x RAIDER / 2x RAIDER Squadron).
- **Non-Freezing Cooldowns:** Active aerial combat does not freeze structural cooldown progression, and active structures do not stall aerial cooldown progression.
- **Natural Overlap:** Cross-family overlap permitted while enforcing single-track concurrency (no double-structure or double-aerial spawning).

### Fortress Run — Cut 0R (Continuous Pressure & Curve Breathing Sectors)

- **Continuous Pressure Cadence:**
  - Structure cooldown retuned to **0.25–1.0 s** (`MIN_STRUCTURE_COOLDOWN_SEC = 0.25`, `MAX_STRUCTURE_COOLDOWN_SEC = 1.0`) as of CUT 0U, maintaining near-continuous structural engagement (previously 1.0–3.0 s).
  - Aerial cooldown maintained at **4.0–7.0 s** baseline.
- **Curve Breathing Sectors:**
  - During LEFT / RIGHT curve sectors (`curve_mode != STRAIGHT`):
    - New structural spawns are suppressed to allow navigation breathing room.
    - Structure cooldown timer continues counting down; if it expires during the curve, it holds exactly 1 READY pending structure.
    - Returning to STRAIGHT corridor immediately spawns the pending structure without restarting cooldown or firing catch-up bursts.
    - Aerial combat is allowed during curves as an active breathing engagement.
- **Live Diagnostics & F3 Overlay:**
  - Debug overlay displays `VISUAL` mode, `STRUCTURE` status + CD, `AERIAL` status + CD, and continuous `NO_PRESSURE` timer tracking downtime.
- **Automated Validation:** `test_fortress_flying_enemy_integration.gd` passes all 10 validation test suites cleanly.

### Fortress Run — Cut 0S (DIAGONAL_X Speed Tuning)

- **DIAGONAL_X Speed Tuning (60.0 u/s):**
  - Calibrated `DIAGONAL_X_SPEED = 60.0` u/s (matching ARMED structures @ 60 u/s), giving ~3.67 seconds of traversal time across 220 units for deliberate spatial reading and navigation.
  - VERTICAL and HORIZONTAL hazards remain fast reflex dodges at `HAZARD_SETPIECE_SPEED = 160.0` u/s.
- **Setpiece Coherent Speed Policy:**
  - If a HAZARD setpiece contains any `DIAGONAL_X` piece, the entire setpiece travels at 60.0 u/s.
  - VERTICAL/HORIZONTAL-only HAZARD setpieces travel at 160.0 u/s.
  - Maintains exact 150-unit spacing between pieces without distortion, overtaking, or per-piece velocity complexity.
- **Structural Invariants Preserved:**
  - DIAGONAL_X remains turret-free with standard Layer 8 hazard collision areas.
  - Independent structure cooldown (0.25–1.0 s as of CUT 0U) and aerial cooldown (4.0–7.0 s) unmodified relative to each other's independence.
- **Automated Validation:** `test_fortress_flying_enemy_integration.gd` passes all 10 validation test suites cleanly.

### Fortress Run — Cut 0T (DIAGONAL_X Spawn Audit & Anti-Starvation Guard + Music Playtest Integration)

- **DIAGONAL_X Spawn Audit & Root Cause Analysis:**
  - Audited generation pipeline: HAZARD vs ARMED (50%/50% in DYNAMIC), 1..3 pieces per setpiece, and 3 structural families (`VERTICAL`, `HORIZONTAL`, `DIAGONAL_X` at ~33% equal baseline weighting).
  - Identified that in a short 90-second run with ARMED encounters and curve intervals, unconstrained random selection could occasionally produce streaks of non-X HAZARD encounters.
- **Local Anti-Starvation Guard:**
  - Implemented local variety guard: if 3 consecutive completed HAZARD setpieces contain no `DIAGONAL_X`, the next HAZARD setpiece is guaranteed to contain at least one `DIAGONAL_X`.
  - Counter resets to 0 upon generating an X-containing HAZARD setpiece.
  - ARMED encounters and curve breathing sectors do not increment or reset the counter.
- **Pre-Planned Structural State Holding:**
  - Upcoming structural encounters are pre-planned ahead of time, ensuring `READY` state held during curve suppression does not reroll when the corridor returns to straight.
- **Fortress Music Playtest Integration:**
  - Reused `res://assets/sound/music/give_back_my_beer_fortress_level_finalcut.wav` in non-looping `AudioStreamPlayer`, starting at 0:00 on scene load / restart / F1 jump.
  - Added live F3 diagnostics for music timestamp (`MUSIC: MM:SS / MM:SS`), `FINAL SECTION IN: MM:SS (MARKER: 03:30)` (strictly non-gameplay playtest marker), `X STARVATION: <n> / 3`, and `NEXT STRUCTURE` preview.
- **Automated Validation:** `test_fortress_flying_enemy_integration.gd` passes all 13 validation test suites cleanly (including 150-sample deterministic distribution verification).

## ACTIVE

### PRESENTATION COMPLETION PASS

- Core three-stage combat campaign (Cut 6 and sub-cuts) and all core visual/audio/gameplay foundations (Enemy fleet v1, Player Ship v1, Shield v1, Enemy Destruction v1, Basic Audio Pass I) are integrated and closed.
- Boot flow (Splash → Main Menu → Story Intro → Run Intro), Stage 3 vortex stabilization, and the RAY-FAN 3-state vision system (now introduced in-run via Hero Moment 1) are implemented — see DONE above.
- Remaining work is closing out presentation/UX gaps before Fortress Run (bonus scope) is considered. Do not reopen combat/wave/archetype/POWER/Shield-Hull architecture for this pass — it is closed.

## PENDING

1.  **TARGET_VISION visual tuning** — the sensor-mode fullscreen filter (world darkness/blue-cyan/scanline/noise values) and white-contact enemy profile are functional prototype values pending Metal's manual visual pass in Stage 3. Also verify/fix the dangling lava-emissive/albedo-heat wiring noted under RAY-FAN above. (RAY-FAN's in-run introduction, previously planned for Hero Moment 2, shipped instead via Hero Moment 1 — see DONE above. Hero Moment 2 does now force RAY-FAN OFF at entry as a presentation-only side effect, so the Stage 2→3 warp spectacle isn't shot through the visor — see "Hero Moment 2 — Stage 2 → Stage 3 Warp Formation" in DONE.)
2.  **Warp formation visual tuning** — the aperture growth timings/curves and the transition-preview overlay compositing (Stage 3 vortex without its normal Forward+ glow pass, since `background_mode` isn't switched until full coverage) are initial choreography values pending Metal's manual playtest in-run.
3.  **Final Stage 3 transition / arrival moment** — the vortex/planet approach is stabilized, but the "arrival at destination" beat referenced in older design notes is not confirmed implemented; verify before building on top of it.
4.  ~~Credits screen.~~ Done — see "High Score + Credits" above.
5.  ~~Scoring system.~~ Done — see "High Score + Credits" above.
6.  ~~Local High Score table.~~ Done — see "High Score + Credits" above.
7.  **Third-party asset/license audit** — the credits screen reserves a "THIRD-PARTY ASSETS & LICENSES" section with a placeholder; a full audit of every third-party asset's license was explicitly deferred, not performed.
8.  Optional Web/Compatibility feasibility check.
9.  Visual and audio polish pass.
10. Optional arcade extras.

**Fortress Run is BONUS SCOPE, planned but not started.** Do not treat it as the immediate next cut — see "Immediate Next Focus" below.

## DEFERRED / CANDIDATE MECHANICS

-   Web/HTML5 submission.
-   attract screen.
-   INSERT COIN presentation.
-   additional voice lines.
-   additional enemy variants beyond what the three-wave flow needs.
-   Stage 3 baked-lava selectivity tuning (`lava_selectivity` shader uniform exists but is not exposed as a control anywhere — deferred).

## BONUS SCOPE (PLANNED, NOT CURRENT)

-   **Fortress Run** — Structures, Obstacles, Trench Navigation, Fixed Defenses, Destructible Fortress Core, Win/Loss/Restart loop. Recombines established flight/aiming/dodging/barrel-roll/POWER mechanics per `GAME_DESIGN.md`/`SCOPE.md`/`JACK.md`. Design notes for this exist in those documents and remain valid design intent, but no Fortress implementation exists in the current codebase. Do not begin before the PENDING presentation items above are closed.

## OUT OF SCOPE

No campaign, persistent progression, shops, inventory, branching upgrade
system, multiplayer, procedural galaxy/levels, complex AI, generalized
vector renderer, generalized enemy editor, generalized shader framework,
runtime TTS/MIDI or reusable jam framework.

## Known Risks

### Spatial Aiming Feel

WASD movement plus independent mouse aiming in a front-facing pseudo-3D
space must feel immediately understandable across multi-stage combat escalation.

**Validation:** playtesting complete 3-stage flow before building the Fortress Run.

### Visual Readability

Warp, glow and saturated vector effects can hide hostile fire.

**Contract:** gameplay readability wins over spectacle. Hostile projectiles maintain white-core + warm-halo priority.

### Visual Ambition

The project explicitly seeks a strong WOW factor. Effects can consume
time rapidly.

**Control:** simple geometry, representative visual slice after gameplay
loop, polish only after complete structure.

### Web Export

Forward+ presentation may not translate cleanly to Web/Compatibility.

**Disposition:** accepted. Web is optional and may be cut rather than
degrading the desktop visual target.

## Immediate Next Focus

Presentation completion, in the order listed under PENDING above:

1. Metal's manual visual tuning pass on TARGET_VISION in Stage 3 (and verify/fix RAY-FAN's lava-parameter wiring into `Stage3Visuals`).
2. Confirm/implement the final Stage 3 arrival moment.
3. Credits screen, scoring, local High Score table.

**Do not reopen** combat/wave/archetype/POWER/Shield-Hull/targeting architecture during this pass — that is closed (see DONE, Cut 6 and sub-cuts).

**Do not start Fortress Run** until the items above are closed. When it is time to start it, the exit criteria below (from prior design authority, still valid) apply:

> Recombine established flight, aiming, dodging, barrel roll, and weapon power mechanics inside a high-speed approaching structure with environmental obstacles, fixed defenses, and a destructible Core climax.

- Approaching trench / fortress structure geometry.
- Fixed turrets and mobile defensive obstacles.
- Destructible Core target with hitstop and climax feedback.
- Complete Victory / Defeat / Fast Restart loop.






