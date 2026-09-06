# THE LAST WARP RAIDER --- Current State

**Status date:** 2026-09-06\
**Project:** Warp Arcade Jam 2026 entry\
**Phase:** PRE-PRODUCTION / ATTACK RUNS & BARREL ROLL VALIDATION\
**Current cut:** ATTACK RUNS + BARREL ROLL VALIDATION → THREE-WAVE COMBAT FLOW\
**Renderer target:** Godot 4 Forward+\
**Primary delivery:** Desktop\
**Web/HTML5:** Optional feasibility target, not a design constraint

## Design Status

### CLOSED / AGREED

-   Title: **The Last Warp Raider**
-   Genre: front-facing vector-style SHMUP.
-   Core loop: **Move → Aim → Shoot → Dodge → Deal damage without being
    hit → Charge → Hit harder → Survive**
-   Controls: WASD movement + independent mouse reticle.
-   Reticle represents firing direction into scene depth.
-   POWER has three tiers: I / II / III.
-   POWER charge rewards effective damage while avoiding hits.
-   Passive survival does not charge POWER.
-   Environmental progression: **Wave 1 (Deep Space) → Wave 2 (Planetary Approach) → Wave 3 (Warp / Hyperspace) → Fortress Run / Core**.
-   Inter-Wave Hero Moments: approved visual/pacing concept (speed ramp, starfield acceleration, camera FOV kick, SAM voice calls), seamlessly executed in the gameplay scene without separate cutscene architecture.
-   Target successful run: approximately 5--8 minutes, subject to playtesting.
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
- **Manual player observation:** Moving targets improved tracking, but distant floating enemies required high-speed kinetic dive threats (Attack Runs) and emergency evasion testing.

### Attack Runs & Barrel Roll (Cut 5B Implementation)

Kinetic close-range pressure and panic evasion loop implemented:
- **Pattern D (Attack Run Enemies):** High-speed ($52 \text{ units/s}$) dive from far depth ($-110$ Z), committing toward player airspace and crossing through screen boundaries (left, right, top, bottom exits) before recycling. Shifts to alert orange material during dive. Physical ship-to-ship collision enabled.
- **Barrel Roll (`Shift` / `Q` / `E`):** Fast 360° spin ($0.45\text{s}$) along player ship axis with $0.38\text{s}$ invulnerability window, HDR emission flash, and $2.5\text{s}$ cooldown. Preserves movement momentum while granting defensive immunity to preserve POWER.

## ACTIVE

### Cut 5B Manual Playtesting & Evaluation

Metal evaluating kinetic dive urgency, cross-screen readability, and deciding if Barrel Roll is permanently accepted into the core design.

## PENDING

After Cut 5B validation:

1.  Optional Web/Compatibility feasibility check.
2.  Three-wave flow (Wave 1 Deep Space $\rightarrow$ Wave 2 Planetary $\rightarrow$ Wave 3 Warp).
3.  Fortress Run.
4.  Complete Core / victory / defeat / restart loop.
5.  Visual and audio polish.
6.  Optional arcade extras.

## DEFERRED / CANDIDATE MECHANICS

-   **Barrel Roll / Emergency Evasion:** `ACTIVE CANDIDATE / PROTOTYPE VALIDATION` in Cut 5B.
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
space must feel immediately understandable under dodge pressure and moving enemy patterns.

**Validation:** movement & formation testing before full wave orchestration.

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

# CUT 6: THREE-WAVE COMBAT FLOW

Goal:

> Implement the structured 3-wave progression (Wave 1: Deep Space $\rightarrow$ Wave 2: Planetary Approach $\rightarrow$ Wave 3: Hyperspace Warp) with wave timers, wave transitions, escalating formations, and inter-wave hero moments.

Exit criteria:
- Structured Wave 1, 2, and 3 pacing.
- Seamless inter-wave hero transitions between waves.
- Formations spawning and clearing by wave.





