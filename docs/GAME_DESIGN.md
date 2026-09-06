# THE LAST WARP RAIDER --- Game Design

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

### Wave 1 --- Introduction

Teach movement, aiming and firing through simple threats.

Establish:

-   the spatial relationship between ship, reticle and depth;
-   basic enemy approach;
-   hostile fire;
-   the POWER feedback loop.

### Wave 2 --- Pressure

Increase enemy density and introduce attacks or movement patterns that
make active dodging necessary.

The player should now need to attack accurately while moving rather than
treating aiming and dodging as separate activities.

### Wave 3 --- Assault

Combine established threats at higher intensity.

This is the peak open-space combat wave. It should test the complete
loop without introducing a new subsystem.

### Final Phase --- Fortress Run

The player reaches the enemy installation.

Controls and fundamental rules do not change.

-   Forward motion through the structure creates environmental pressure.
-   Structures and geometry must be dodged.
-   Fixed targets and defenses can be destroyed.
-   Mobile enemies reuse established combat behavior.
-   The reticle continues to project fire into depth.
-   POWER progression continues to reward aggressive no-hit play.
-   The final Core is a clear priority target, not a new boss subsystem.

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
