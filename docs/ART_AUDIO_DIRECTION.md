# THE LAST WARP RAIDER --- Art & Audio Direction

**Final status (2026-09-16): audiovisual content is FROZEN.**
The retained desktop game uses Godot 3D geometry, procedural shaders, bloom,
particles and pre-rendered audio, plus authored splash/story/tutorial/ending art.
Candidate treatments and production priorities below preserve the original
direction; they are not future work. No further visual/audio polish is scheduled.

## Visual North Star

# SIMPLE GEOMETRY. VIVID COLOR. FLUID MOTION.

**The visual target is WOW in motion, not historical vector accuracy.**

The Last Warp Raider uses the visual language of classic vector arcades
as a starting point, not as a technical limitation to reproduce
faithfully.

The game should look good in a screenshot.

**It should look spectacular in motion.**

Simple ships, enemies and structures gain personality through:

-   vivid color;
-   smooth movement;
-   depth and perspective;
-   glow and light;
-   trails;
-   deformation;
-   impact feedback;
-   particles/fragments;
-   warp effects;
-   strong transitions between phases.

Complexity belongs primarily in **presentation and motion**, not in
model geometry.

## Visual Priority

When visual goals conflict, use this hierarchy:

**READABILITY → MOTION → COLOR → GLOW → DETAIL**

Gameplay readability always wins.

A spectacular shader that hides a hostile projectile is a failed shader.

A detailed enemy that becomes unreadable while moving is worse than a
simple enemy with a strong silhouette.

> **Cross-System Revalidation Note:** Mechanical enemy and bullet density accepted during greybox testing (CUT 6H) must trigger a formal readability and combat-pressure rebalance pass once representative visual/audio assets (glow, trails, impact flashes, particle bursts, audio layering) are integrated.

## Vector Language

Ships, enemies, defenses and structures should use deliberately simple
geometric/vector-like forms.

Prefer:

-   lines and edges;
-   polygons;
-   simple geometric volumes/silhouettes;
-   clear symmetry or deliberate asymmetry;
-   small numbers of recognizable structural features;
-   bright vector-like contours;
-   controlled deformation and animation.

Avoid spending jam time building complex models.

A ship made from a small number of lines that moves beautifully, glows,
rotates through depth and leaves a strong trail is more valuable than a
highly detailed static model.

### Vectorial Does Not Mean Monochrome

The game is **not** restricted to single-color wireframes.

Geometry may use:

-   multiple edge colors;
-   luminous accents;
-   translucent internal planes;
-   pulsing energy sections;
-   animated intensity;
-   gradients where inexpensive;
-   color changes tied to state or threat.

The visual language should feel like an imagined vector arcade freed
from the hardware limitations of the 1980s.

## Motion Is Part of the Art

Movement is a primary visual feature.

Enemy personality should come largely from how shapes move rather than
from model complexity.

Useful motion vocabulary includes:

-   smooth approach from depth;
-   banking and rotation;
-   lateral sweeps;
-   acceleration/deceleration;
-   formation movement;
-   controlled wobble;
-   geometric unfolding;
-   pulsing/scaling;
-   trails;
-   fragmentation on destruction.

Motion must remain fluid even when the screen becomes busy.

Avoid adding animation systems merely to obtain variety. Prefer a small
number of strong mathematical/tweened motions.

## Depth and Perspective

The front-facing combat space must strongly communicate movement through
depth.

Visual cues should help the player immediately understand:

-   what is far away;
-   what is approaching;
-   what can collide with the player;
-   where player fire is travelling;
-   where hostile fire is travelling.

Scale, motion, trails, brightness and perspective can all reinforce
depth.

The visual treatment must support the spatial aiming contract defined in
`GAME_DESIGN.md`.

## Gameplay Contrast Contract

High-speed backgrounds, grids and warp effects create a major
readability risk.

Gameplay elements therefore use deliberately separated color families.

### Environment / Background

Default family:

-   dark blue;
-   muted cyan;
-   deep violet/purple;
-   other restrained cool tones.

The environment progresses across Stages:
1. **STAGE 1 — DEEP SPACE:** Deep blue/indigo void with layered, cool-cyan star particles.
2. **STAGE 2 — PLANETARY APPROACH:** Deep void with visible procedural celestial body / planetary horizon.
3. **STAGE 3 — WARP / HYPERSPACE:** High-speed starfield streaking, tunnel distortion, and accelerated cool/cyan energy.
4. **FORTRESS RUN:** Geometrical fortress approach and trench climax.

Visual/audio identity belongs primarily to the **Stage**, while **Waves** control combat rhythm inside it. Music and environmental treatments have room to breathe across several combat encounters rather than changing every Wave.

The environment may become vivid during transitions or peaks, but must
remain subordinate to active threats.

### Player / Allied Fire

Default family:

-   phosphor green;
-   electric blue;
-   bright cyan;
-   white/cyan accents at maximum POWER.

POWER changes should be visible immediately through intensity,
thickness, glow and/or color.

### Enemies / Hostile Fire

Default family:

-   **RED (STINGER):** Saturated red — persistent anchor target.
-   **GREEN (RAIDER):** Electric phosphor green — fast curved harassment pass target.
-   **ORANGE (RAMMER):** Intense orange-gold — direct collision threat / dive commitment.
-   **PURPLE (WEAVER):** Vivid saturated purple/violet — multi-axis evasive persistent target.
-   **BLUE (INTERCEPTOR):** Electric vivid blue/cyan — predictive crossing cut-off threat.

**Hostile projectiles maintain separate priority:**
- Hostile projectiles strictly use a **bright pure-white core plus an intense saturated orange-red halo** across all archetypes.
- Projectiles are never recolored by enemy archetype to preserve 100% split-second dodge readability over warp effects and stars.


### Contrast Rule

No background effect may routinely occupy the same visual priority as
hostile projectiles.

If readability fails during playtesting, simplify or darken the
background before making gameplay objects visually more complicated.

## Warp as Visual Identity

The warp environment is one of the game's main visual signatures.

Candidate treatments include:

-   star streaks;
-   tunnel/vortex;
-   perspective grids;
-   energy bands;
-   procedural noise;
-   radial motion;
-   controlled distortion;
-   color pulses;
-   speed-dependent trails.

The warp should communicate speed even when few enemies are present.

### Reactive Warp

The background should not feel dead.

Where inexpensive, shader parameters may react to:

-   game speed;
-   wave intensity;
-   transitions;
-   entry into the Fortress Run;
-   victory/destruction of the Core.

These reactions should be parameter changes, not new gameplay systems.

**The warp is scenery and feedback, not a mechanic.**

Do not build navigation physics, procedural space, tunnel simulation or
a reusable warp framework.

## Fortress Run

The Fortress Run should be the visual climax.

It keeps the same geometric language but replaces open-space freedom
with rapidly approaching structures and constrained paths.

Use:

-   large simple geometric structures;
-   strong perspective;
-   luminous edges;
-   fixed defenses;
-   gates/pillars/walls;
-   rapidly changing depth;
-   increased sensation of speed.

The environment should appear richer through composition, movement and
lighting rather than through complex models.

The fortress is original. Historical trench-run arcades are references
for pacing and visual language, not IP to reproduce.

## Weapon Presentation

The three POWER levels must be visually distinct at a glance.

### POWER I --- Sharp

-   thin laser/projectile;
-   clean saturated color;
-   restrained glow;
-   fast readable movement.

### POWER II --- Heavy

-   wider, doubled or intensified shot;
-   stronger glow;
-   more substantial trail;
-   heavier impact;
-   subtle screen response if it does not interfere with aiming.

### POWER III --- Maximum

-   dominant thick/intense shot;
-   brightest allied-fire treatment;
-   strong trail or bloom;
-   pronounced enemy hit flash;
-   maximum impact presence.

A continuous-looking beam is permitted if it feels good, but is not
required.

The visual escalation must not create a new weapon mechanic.

## Impact, Destruction and Juice

Cheap effects should make simple geometry feel powerful.

Candidate effects:

-   white/bright hit flash;
-   edge intensity pulse;
-   small particle burst;
-   geometric fragments;
-   short trails;
-   brief scale/deformation response;
-   compact screen shake;
-   glow spike;
-   audio reinforcement.

Routine enemies should die quickly and cleanly.

Large targets and the final Core may receive heavier destruction
treatment and very short hitstop as defined in `GAME_DESIGN.md`.

Avoid building a generalized destruction system.

## Glow / Bloom / CRT Treatment

Glow is encouraged because it strongly reinforces the luminous vector
aesthetic.

Use it deliberately rather than uniformly.

Gameplay objects should glow more strongly than background decoration.

CRT-inspired treatment may include:

-   subtle scanlines;
-   slight phosphor character;
-   restrained distortion;
-   very mild chromatic effects where useful.

CRT effects are optional and must remain light.

**Never sacrifice HUD clarity, projectile readability or aiming
precision for CRT authenticity.**

Historical accuracy is not the goal.

## Rendering Strategy --- Implementation Open

The art direction does **not** mandate a specific rendering
architecture.

Candidate Godot approaches may include:

-   `_draw()` primitives;
-   `Line2D`;
-   `Polygon2D`;
-   `MeshInstance2D`;
-   `ImmediateMesh` / generated mesh primitives;
-   additive materials (`Blend Mode: Add`);
-   combinations of the above.

Additive blending is particularly attractive for luminous
vector/phosphor effects.

However, the implementation should be chosen through the smallest
practical prototype.

Do not build a general-purpose vector renderer unless the finished game
demonstrably requires one.

Test the intended enemy/projectile density first. Optimize only when
there is an observed problem.

## HUD

The HUD should evoke an arcade machine rather than a simulator.

Candidate information:

-   SCORE;
-   health/shield;
-   WEAPON POWER;
-   wave/phase;
-   record/high score;
-   targeting reticle.

The reticle is gameplay-critical and must remain readable against every
environment.

HUD text must stay sharp even if CRT/post-processing effects are
enabled.

## Audio North Star

Audio should reinforce the fantasy of a lost high-energy arcade machine
without requiring runtime audio technology.

**Short. Synthetic. Immediate. Punchy.**

## Voice --- SAM / Synthetic Arcade Speech

Final asset source: Metal's approved Robot Text-To-WAV renders (2nd Law Games,
eSpeak NG backend). SAM-style wording below is historical direction, not a claim
that the final WAVs use the SAM synthesizer. No runtime TTS is bundled.

Use pre-rendered synthetic speech with an intentionally early-computer
character.

SAM-style speech is appropriate because its limitations contribute to
the identity.

Voice clips are production assets.

**Do not build runtime TTS.**

### P0 --- Cockpit Voice

Prioritize:

-   `WARNING`
-   `SHIELD LOW`
-   `POWER UP`
-   `MAXIMUM POWER`
-   `FORTRESS APPROACHING`
-   `TARGET DESTROYED`
-   `MISSION FAILED`
-   `VICTORY`

These calls should correspond to meaningful gameplay events and remain
short enough not to clutter combat audio.

### P1 --- Optional Calls

Only if useful after the core game works:

-   `ENEMY WAVE`
-   `POWER TWO`
-   `POWER THREE`
-   additional wave/phase announcements;
-   attract-screen / arcade presentation lines.

Do not create dozens of voice clips merely because they are cheap to
generate.

## Music

Use a deliberately retro composition vocabulary:

-   MIDI/chiptune-like character;
-   repeating arcade patterns;
-   strong rhythm;
-   limited instrumentation;
-   forward momentum.

The music should support speed and escalation rather than dominate the
soundscape.

MIDI may be used as a production method and rendered to game-ready
WAV/OGG.

**Do not build a runtime MIDI synthesizer.**

## Core SFX

Prioritize a small reusable set.

### Weapons

-   POWER I: short, sharp, higher-pitched shot.
-   POWER II: heavier version with more body/lower frequencies.
-   POWER III: strongest version with substantial weight and presence.

Variants may be produced through pitch/processing rather than separate
systems.

### Impacts

-   enemy hit;
-   metallic/energy deflection where required;
-   significant-target hit;
-   player damage.

### Explosions

Use synthetic/noise-driven arcade explosions.

Filtered white noise and short envelopes are appropriate for the desired
character.

Large enemies/Core may use layered or heavier versions of the same sound
vocabulary.

### Other Core Events

-   POWER increase;
-   warning;
-   warp/transition;
-   player destruction;
-   Core destruction/victory.

## Asset Philosophy

The target remains **near-zero conventional graphical assets**.

Visible game content should primarily come from:

-   Godot geometry;
-   lines/polygons/meshes;
-   shaders;
-   particles;
-   trails;
-   text/HUD.

Audio should use pre-rendered assets whenever that saves development
time.

Knowledge and experimentation are welcome.

Runtime technology that exists mainly for future reuse is not.

## Cover Art

Required by the jam.

Create it after the moving game's visual identity is established.

It should communicate:

-   the lone Warp Raider;
-   extreme depth/speed;
-   vivid warp energy;
-   hostile geometric forces;
-   the enemy fortress;
-   strong arcade title treatment.

A subtle visual nod to the Warp Arcade Jam identity is acceptable, but
**The Last Warp Raider** must retain its own logo and visual identity.

## Final Art Test

Before adding visual complexity, ask:

> Does this make the game more readable, more fluid or more spectacular
> in motion?

If not, it is probably unnecessary.

The target is not a museum-perfect vector arcade.

The target is:

# SIMPLE GEOMETRY. VIVID COLOR. FLUID MOTION. WOW.
