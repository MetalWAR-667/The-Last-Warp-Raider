# THE LAST WARP RAIDER --- Current State

**Status date:** 2026-09-06\
**Project:** Warp Arcade Jam 2026 entry\
**Phase:** PRE-PRODUCTION / THREE-STAGE ARCADE FLOW VALIDATION\
**Current cut:** THREE-STAGE MULTI-WAVE COMBAT FLOW → FORTRESS RUN\
**Renderer target:** Godot 4 Forward+\
**Primary delivery:** Desktop\
**Web/HTML5:** Optional feasibility target, not a design constraint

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
  - `Hull == 0` disables player movement/fire inputs (`is_lethal_disabled = true`) and emits `player_lethal_condition` signal (final Game Over flow deferred to Cut 7).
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
  - Confirmed `is_lethal_disabled` activates strictly on Hull reaching 0 (after 1 Shield hit + 3 Hull hits = 4 hits total), causing player ship immobilization as intended before full Game Over / restart flow (Cut 7).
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


## ACTIVE

### PRE-STAGE 7 INTEGRATION / COMBAT FLOW AUDIT

- All core visual, audio, and gameplay foundations (Enemy fleet v1, Player Ship v1, Shield v1, Enemy Destruction v1, Basic Audio Pass I) integrated into production.

## PENDING

After Cut 6 validation:

1.  Optional Web/Compatibility feasibility check.
2.  Fortress Run (Structures, Obstacles, Trench Navigation, Fixed Defenses).
3.  Destructible Fortress Core / Win / Loss / Restart loop.
4.  Visual and audio polish.
5.  Optional arcade extras.

## DEFERRED / CANDIDATE MECHANICS

-   Web/HTML5 submission.
-   TOP 10.
-   record display.
-   attract screen.
-   INSERT COIN presentation.
-   additional voice lines.
-   additional enemy variants beyond what the three-wave flow needs.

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

## Immediate Next Cut

# CUT 7: FORTRESS RUN & CORE

Goal:

> Recombine established flight, aiming, dodging, barrel roll, and weapon power mechanics inside a high-speed approaching structure with environmental obstacles, fixed defenses, and a destructible Core climax.

Exit criteria:
- Approaching trench / fortress structure geometry.
- Fixed turrets and mobile defensive obstacles.
- Destructible Core target with hitstop and climax feedback.
- Complete Victory / Defeat / Fast Restart loop.






