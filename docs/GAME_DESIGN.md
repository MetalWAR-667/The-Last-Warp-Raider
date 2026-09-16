# THE LAST WARP RAIDER --- Game Design

**Final retained state (2026-09-16): feature-frozen jam game.**
Three stages, four waves per stage, authored Hero Moments, Fortress Run,
destructible Stabilizer/Core climax, win/loss flow and local Top 10/credits.
Current balance values live in source/scenes/resources; historical baseline
numbers below are not instructions to retune them. No new mechanics are authorized.

## Design Contract

**Feature Freeze:** the core gameplay design is closed. A new mechanic
must replace an existing mechanic, not simply be added.

This is a small solo game-jam project. It must remain finishable in
days, not months. The goal is a frantic, immediately understandable
arcade loop rather than reusable technology.

## High Concept

**The Last Warp Raider** is a front-facing vector-style SHMUP inspired
by 1980s arcade design.

The player pilots the last surviving Warp Raider through three defensive
enemy waves, then assaults an enemy fortress in a high-speed structure
run and destroys its core.

> The fleet is gone. The fortress remains. You are the last Warp Raider.

## Core Loop

**Move → Aim → Shoot → Dodge → Deal damage without being hit → Charge
weapon → Hit harder → Survive**

The player should understand the game within seconds.

-   **WASD:** move the ship / player position.
-   **Mouse:** aim independently with the targeting reticle.
-   **Fire:** continuous, frequent shooting appropriate to a SHMUP.
-   Enemies and hostile fire force constant movement.
-   Effective aggression without taking hits charges weapon power.
-   Higher weapon power increases offensive effectiveness and
    audiovisual intensity.
-   Taking damage interrupts charge progression and may reduce current
    power.

### Core Skill Test

-   If the player stops shooting effectively, enemies overwhelm them.
-   If the player stops dodging, they die.
-   Hiding or merely surviving does not build POWER.
-   Skilled aggressive no-hit play makes the player increasingly
    powerful.

## Spatial Aiming Contract

The targeting reticle represents a **firing direction into scene
depth**.

The player ship moves laterally and vertically with WASD while the mouse
independently controls the reticle. Shots travel from the player toward
the direction projected by the reticle into the forward Z axis.

The reticle is therefore **not a 2D click-target cursor**. It
communicates where the player's fire intersects the combat space in
depth.

This relationship must remain visually understandable during fast
movement. The player should always be able to read:

-   where the ship is;
-   where the reticle is aiming;
-   where shots are travelling;
-   whether a target lies on the firing trajectory.

The same aiming contract remains unchanged during the Fortress Run.

## Weapon Power

Weapon progression is part of the core loop, but **there is no upgrade
system**.

There are three fixed weapon states:

-   **POWER I:** baseline weapon.
-   **POWER II:** increased damage and stronger audiovisual feedback.
-   **POWER III:** maximum damage and the strongest audiovisual
    presentation.

### Weapon Charge Rule

Power progression rewards **aggressive survival**.

-   POWER charge is earned by **dealing damage while avoiding incoming
    hits**.
-   Merely surviving, hiding or dodging without engaging enemies does
    not build POWER.
-   Taking damage removes charge progress and may drop the player by one
    POWER tier.
-   Exact charge rates, thresholds and hit penalties are balance
    variables determined through playtesting.
-   Firing itself does **not** consume POWER.
-   Holding the fire button without damaging enemies provides no
    progression.

This prevents passive avoidance and reinforces the complete combat loop:

**Attack → Dodge → Keep attacking without being hit → Gain POWER →
Attack harder**

The player should feel that accurate aggression and good defensive
movement are two halves of the same skill.

## Player Survival & Power Transfer Contract

The player ship features a layered survival system based on discrete hits:

- **Shield Capacity:** 1 hit. Absorbs the first damage instance completely (0 Hull damage).
- **Hull Integrity:** 3 hits (`3 -> 2 -> 1 -> 0`).
- **Initial State:** `Shield = ACTIVE`, `Hull = 3`, `POWER = I`.

### Damage Resolution
- When **Shield is ACTIVE**: A valid hit sets `Shield = DOWN` and starts the recharge timer. Hull remains untouched.
- When **Shield is DOWN**: A valid hit removes 1 point of Hull (`current_hull -= 1`) and resets the recharge timer to 0.0s.
- Taking damage also removes current POWER charge progress and drops the player by 1 POWER tier (if above tier I).

### Shield Restoration Modes
1. **Natural Recharge:**
   - 30.0s of continuous damage-free survival restores Shield to ACTIVE.
   - Any Hull hit taken while Shield is DOWN resets this timer back to 0.0s (requiring a clean 30s window).
2. **Emergency Power Transfer (RMB):**
   - The player can trade weapon offensive superiority for immediate defensive survivability:
     - `Shield DOWN` + `POWER III` + RMB → `Shield ACTIVE`, `POWER II`.
     - `Shield DOWN` + `POWER II` + RMB → `Shield ACTIVE`, `POWER I`.
     - `Shield DOWN` + `POWER I` + RMB → Transfer denied (cannot sacrifice floor tier); triggers SAM voice feedback (`assets/sound/voice/kill_more.wav`) with a 2.5s spam cooldown.
     - `Shield ACTIVE` + RMB → Ignored (no power spent, no SAM voice).

### Lethal Threshold
- Reaching `Hull == 0` disables player inputs/actions and emits `player_lethal_condition`; the retained failure flow opens the existing result/high-score screen.

## Game Feel Contract

The three POWER levels must be recognizable through play and audiovisual
feedback without requiring the player to read a number.

The descriptions below define the intended escalation, not immutable
implementation details.

### POWER I --- Sharp / Basic

-   thin, fast laser or projectile;
-   simple, clean presentation;
-   short, dry firing sound;
-   clear but restrained hit feedback.

### POWER II --- Strong / Escalated

-   visibly wider, doubled or more intense shot;
-   increased damage;
-   heavier/lower firing sound;
-   stronger impact feedback;
-   optional very subtle micro screen shake where it improves feel
    without harming aim.

### POWER III --- Maximum

-   clearly dominant beam/projectile presentation;
-   maximum damage;
-   strong trail, glow/bloom or equivalent vector-style intensity;
-   pronounced enemy hit flash;
-   firing and impact audio with substantially greater weight.

POWER III may use a continuous-looking or thick beam if it feels good in
playtesting, but this is **not a requirement**. Presentation must not
create a new weapon mechanic or undermine aiming readability.

### Impact Feedback

Enemy hits should communicate immediately through inexpensive effects
such as:

-   silhouette/line flash;
-   brief brightness increase;
-   small particles/fragments;
-   compact impact sound;
-   minimal screen response for significant hits.

Large or important enemy destruction should feel substantially heavier
than routine kills without requiring unique destruction systems.

### Hitstop / Micro-pause

A very short hitstop may be used for **significant destruction only**,
such as a large enemy or the final Core.

Target range: approximately **30--60 ms / 2--4 frames**, subject to
testing.

Routine enemy kills should not repeatedly interrupt the frantic flow.
Hitstop must never make controls feel unresponsive or interfere with
aiming.

## Game Structure

The overall campaign structure follows a clear hierarchical progression:

**RUN → STAGE → WAVES → HERO MOMENT → NEXT STAGE**

- **Stage:** A major visual/narrative section of the journey.
- **Wave:** A bounded combat encounter inside a Stage.
- **Hero Moment:** A short authored transition beat between Stages (executed seamlessly in the gameplay scene).

POWER and score carry naturally across Waves and Stages.

### STAGE 1 — DEEP SPACE (Learn)

Teach movement, aiming, depth perception, and firing through escalating combat encounters.

- **Wave 1A:** Simple lateral moving targets. Learn mouse tracking while maneuvering.
- **Wave 1B:** Diagonal tracking. Exercises the 2D reticle area.
- **Wave 1C:** Depth approach formation. Demonstrates depth scaling and trajectory convergence.
- **Wave 1D:** Attack Runs. Introduces high-speed close-range passes and emergency Barrel Roll defense.

**HERO MOMENT 1 (Destination Reveal):** Stage 1 clear, combat pressure lifts, brief breathing space, planetary body appears on the horizon.

### STAGE 2 — PLANETARY APPROACH (Combine)

Combine established enemy movement families and threats in overlapping formations.

- **Wave 2A:** Re-establish combat against planetary backdrop.
- **Wave 2B:** Overlapping lateral strafers + diagonal sweepers.
- **Wave 2C:** Ranged projectile suppression combined with aggressive Attack Runs.
- **Wave 2D:** Climax formation + rapid depth approaches + frequent Attack Runs.

**HERO MOMENT 2 (Warp Entry):** Stage 2 clear, brief calm, rapid starfield acceleration and streak stretching, camera FOV kick, SAM voice alert, hyperspace entry into Stage 3.

### STAGE 3 — HYPERSPACE (Survive)

Peak open-space combat intensity inside the high-speed warp tunnel.

- **Wave 3A:** Adaptation to warp tunnel environment with moderate pressure.
- **Wave 3B:** Dense crossing trajectories.
- **Wave 3C:** High-frequency Attack Runs and multi-depth projectile barrages.
- **Wave 3D:** Open-space combat climax combining all movement families and intensive Barrel Roll usage.

**ARRIVAL MOMENT:** Warp collapses, revealing the destination fortress.

### FINAL PHASE — FORTRESS RUN (Climax)

The player penetrates the enemy installation.

Controls and fundamental rules do not change.

-   Forward motion through the structure creates environmental pressure.
-   Structures and geometry must be dodged.
-   Fixed targets and defenses can be destroyed.
-   Mobile enemies reuse established combat behavior.
-   The reticle continues to project fire into depth.
-   POWER progression continues to reward aggressive no-hit play.
-   The final Core is a clear priority target, not a new boss subsystem.

## Enemy Archetypes & Flight Language

Enemy roles are clearly separated by color, combat intention, and flight language:

> **ARCHETYPE** defines combat intention. **STATE** defines the phase of engagement. **FLIGHT PATTERN** defines the parametric trajectory used to express it.

| Archetype | Hull Color | Intent | Persistence | Canonical Resolution |
| :--- | :--- | :--- | :--- | :--- |
| **STINGER** | **RED** | Persistent ranged pressure / anchor | Stays until destroyed | Killed by Player |
| **RAIDER** | **GREEN** | Fast curved harassment pass | May escape | Killed or Escaped |
| **RAMMER** | **ORANGE** | Direct collision dive / evasion trigger | May escape | Killed or Escaped |
| **WEAVER** | **PURPLE** | Multi-axis evasive tracking challenge | Stays until destroyed | Killed by Player |
| **INTERCEPTOR** | **BLUE** | Predictive crossing / cut-off attack | May escape | Killed or Escaped |

### Entity States
1. `SPAWNING_APPROACH`: Smooth transit from deep ingress ($-120$ Z) to combat depth ($-35 \dots -50$ Z).
2. `IN_COMBAT`: Active engagement executing parametric flight pattern.
3. `HUNTING`: Lead/tracking phase before committing to high-speed run.
4. `COMMITTED_PASS`: Violent dive/pass through near-player space with HDR flash.
5. `REPOSITIONING`: Smooth continuous flight to new anchor coordinates for persistent targets.
6. `RETREATING`: Smooth disengagement into deep space.
7. `EXITED`: Clean boundary departure awaiting despawn.

### Parametric Flight Pattern Dictionary
A lightweight dictionary of parametric trajectories replaces hardcoded movement routines without introducing complex animation systems:
- `stinger_strafe`, `stinger_diagonal`: Ranged anchors with harmonic oscillation and roll-banking.
- `raider_arc`, `raider_arc_wide`, `raider_ellipse`, `raider_s_pass`: High-speed curved harassment runs.
- `rammer_hunt`, `rammer_hunt_fast`: Lead tracking followed by violent dive.
- `weaver_orbit`, `weaver_orbit_wide`: Lissajous 3D figure-eight evasive maneuvers.
- `interceptor_cross`: Angular intercept cutting across player firing lanes.

### Kill vs Escape Contract
- **Player Kill:** Explicitly awarded only when the player's weapon fire destroys the target before it leaves.
- **Escape:** When transient craft (**RAIDER**, **RAMMER**, **INTERCEPTOR**) complete their attack pass and exit screen boundaries, they cleanly despawn without counting as player kills.
- **Target Availability:** Persistent craft (**STINGER**, **WEAVER**) maintain target availability throughout the wave, repositioning within reachable depth ($Z \in [-30, -60]$) rather than escaping.

## Wave Completion & Required Target Contract

Progression through the arcade run is governed by a strict offensive requirement:

> **NO SHOOTING = NO PROGRESSION**

### Wave Choreography & Authored Timelines
Waves use authored timeline events to control when and from which safe far-space sectors squads/pressure enemies enter.
- **Timeline Controls Pacing, Never Victory:** Encounter timeline events sequence squad arrivals and pressure rhythm, but the encounter clears strictly when the required kill quota is reached.
- **Early Clear Cancels Pending Events:** Skilled, fast play that finishes the kill quota cancels unused future timeline events and advances immediately.
- **Fallback Bounded Pressure:** If the authored timeline completes before the kill quota is met, bounded baseline pressure continues until the player finishes the objective.

### Safe Spawn Sectors & Targetable Ingress
Enemy ingress begins inside the player's valid targetable far-space volume.
- **Anti-Camp Spawn Variety:** Enemies originate from varied authored far sectors (`FAR_CENTER`, `FAR_LEFT`, `FAR_RIGHT`, `FAR_TOP`, `FAR_BOTTOM`, `FAR_UPPER_LEFT`, etc.) with controlled randomized offsets.
- **Targetability Contract:** Spawn variety must defeat pre-aiming without creating unreachable enemies. Every spawn point and squad member remains visible and targetable within the player's dual-cannon engagement cone.

### Player Screen-Bounds & Three Spatial Volumes
Three distinct spatial volumes govern combat:
1. **Player Movement Volume:** The player ship remains fully visible inside the gameplay viewport at all times (including during Barrel Roll and lateral impulse). Screen edges are physical movement boundaries, not clipping safe zones.
2. **Targetable Ingress / Engagement Volume:** Safe far-spawn space and combat depth where enemies approach, maneuver, and remain engageable by the player's firing model.
3. **Egress Volume:** Transient craft may exit the screen boundaries after their attack passes, cleanly despawning off-screen.

### Authored Transient Flight Paths (Path3D & Hybrid Dives)
Authored Godot `Path3D` trajectories govern transient craft (**RAIDER**, **RAMMER**, **INTERCEPTOR**):
- **Immediate Combat Entry:** Transient craft begin directly within visible camera-relative combat depths ($Z \in [-25, -8]$) already executing curved maneuvers rather than crawling from deep space ($Z = -120$).
- **Multi-Axis Dynamics:** Curves use all 3 spatial axes, producing non-linear depth variations, sweeping crossing passes, and close camera proximity before clean egress.
- **Hybrid RAMMER Dives:** RAMMERs approach along curved ingress before locking onto the player's sampled coordinates and executing a high-speed non-homing collision dive.
- **Continuous Egress:** Transient craft that complete their route exit screen boundaries naturally and despawn without contributing to player kill count.

### Two-Phase Wave Completion (Player-Driven Cleanup)
To ensure that combat encounters are fully earned and enemies are never magically vanished:
1. **Phase 1 (Objective Active):** Player fights to fulfill the authored required kill quota (`required_targets_remaining`). Future timeline spawns and replenishment operate continuously.
2. **Phase 2 (Cleanup Phase):** When the required quota reaches 0, new timeline and pressure spawns cease immediately. Active combatants remain on screen and active—the wave completes only when `active_combat_targets == 0` (either destroyed by the player or having completed their natural flight egress).

### Evasive Barrel Roll Cooldown Tuning
- **Cooldown:** Tuned to $1.0\,\text{s}$ (down from $2.5\,\text{s}$) to provide rapid, responsive emergency defensive maneuverability under dense multi-angle bullet and collision pressure.

### Mechanical Combat Pressure & Durability Baseline (Cut 6H & 6I)
> *Note:* Current numbers establish the **greybox mechanical-pressure baseline** and will undergo a readability and intensity revalidation pass after rich audiovisual content (trails, glow, explosions) is integrated.
- **Stage Concurrency Envelopes:**
  - *Stage 1 (Deep Space):* 3–4 active concurrent threats (persistent anchors + transient sweeps).
  - *Stage 2 (Planetary Approach):* 4–5 active concurrent threats (evasive WEAVERs + RAMMER dive threats).
  - *Stage 3 (Hyperspace):* 5–6 active concurrent threats (multi-angle INTERCEPTOR crossing + dense suppressing fire).
- **Archetype Durability & Firing Cadence:**
  - **STINGER (RED):** 3 HP | Steady ranged suppression (cadence $1.1\text{s} - 1.9\text{s}$, speed $36.0$) with active repositioning ($8.0\text{s}$ cycle).
  - **RAIDER (GREEN):** 3 HP | Fast harassment pass ($1.4\text{s} - 2.4\text{s}$, speed $36.0$) requiring sustained tracking over single hits.
  - **RAMMER (ORANGE):** 2 HP | High-threat collision diver without projectile fire; fragile to reward quick twitch kills.
  - **WEAVER (PURPLE):** 4 HP | Highly evasive multi-axis orbital flight with rapid disruptive fire ($0.85\text{s} - 1.5\text{s}$, speed $38.0$).
  - **INTERCEPTOR (BLUE):** 4 HP | High-durability predictive crossing craft ($1.2\text{s} - 2.0\text{s}$, speed $40.0$) rewarding continuous aim tracking.
- **POWER Progression Pacing:**
  - *POWER I $\rightarrow$ POWER II:* 11 confirmed hits (slowed from 6).
  - *POWER II $\rightarrow$ POWER III:* 19 additional confirmed hits (slowed from 10). Total 30 hits from zero without taking damage.

### STINGER Baseline Continuity & Edge Denial Counterplay (Cut 6I)
- **Continuous STINGER Baseline Presence:**
  - STINGER acts as the fundamental suppressive anchor of combat. As long as meaningful non-STINGER combat remains (active WEAVERs, active transient craft, or unfulfilled non-STINGER kill quotas), STINGER presence is maintained at a steady baseline count (Stage 1: 1–2; Stage 2: 2; Stage 3: 2).
  - **Bounded Replenishment:** If active STINGERs fall below baseline while non-STINGER combat remains active, a single replacement spawns from a randomized safe far sector after a brief bounded delay ($0.6\,\text{s} - 1.8\,\text{s}$). Replenishment STINGERs do not inflate required kill quotas.
  - **Strict Termination:** The moment no non-STINGER combat remains, pending STINGER replenishment is cancelled immediately. The encounter concludes naturally when remaining combatants are cleared.
- **Edge-Camp Detection & Tactical Route Counterplay:**
  - **Edge Camping Detector:** Detects sustained player dwelling in the outer $18\%$ screen envelope ($|X| \ge 11.0, |Y| \ge 5.9$) with a $1.2\,\text{s}$ dwell threshold. Returning to center ($|X| < 10.0, |Y| < 5.2$) resets the detection immediately.
  - **Tactical INTERCEPTOR Route Selection:** When the player dwells at an edge, subsequent INTERCEPTOR arrivals choose authored flight routes that cut directly across that edge (`InterceptorPath_Cross_Mirror` for LEFT, `InterceptorPath_Cross` for RIGHT), forcing defensive movement without utilizing artificial projectile homing or tracking.
  - **RAMMER Commit:** RAMMERs naturally sample the player's position at the moment of dive commitment, maintaining physical evasion pressure.

The Fortress Run is a **recombination and escalation of existing
mechanics**, not a second game.

Obstacles are effectively threats that cannot be shot away. Fixed
defenses are enemies that do not move. Mobile enemies are already-known
combat threats placed inside a more constrained environment.


## Win / Loss

**Victory:** survive the three waves, penetrate the fortress and destroy
its Core.

**Defeat:** player health reaches zero or an equivalent fatal collision
occurs.

After either result, returning to another run must be fast.

## Session Target

Target a complete successful run of roughly **5--8 minutes**, subject to
playtesting.

The desired reaction after failure or completion is:

> "One more run."

## Score

Score supports arcade replayability but must remain simple.

Primary scoring should naturally reward destroying enemies and
surviving. POWER already rewards accurate aggressive play, so avoid
adding complicated hidden multipliers unless playtesting demonstrates a
clear need.

A local record / TOP 10 table is desirable only after the complete core
game works.

## Story Requirement

Minimal arcade fiction only:

> Enemy forces have activated a fortress beyond the outer sectors. The
> fleet has fallen. As the last Warp Raider, break through three
> defensive waves, penetrate the installation and destroy its Core.

No lore system, dialogue tree, cutscene pipeline or campaign narrative
is required.

## Final Design Test

Every gameplay decision should reinforce at least one part of this
chain:

**Move → Aim → Shoot → Dodge → Deal damage without being hit → Charge →
Hit harder → Survive**

If a proposed mechanic does not strengthen that loop, it does not belong
in the jam build.
