# AGENTS.md --- The Last Warp Raider

## Mission

Help finish **The Last Warp Raider** as a small solo game-jam entry.

The project values:

**FUN → READABILITY → FLUIDITY → WOW → COMPLETION**

This is not an architecture project.

## Authorities

Before changing gameplay or presentation, read:

1.  `GAME_DESIGN.md` --- gameplay authority.
2.  `ART_AUDIO_DIRECTION.md` --- visual/audio authority.
3.  `SCOPE.md` --- scope, development order and cut authority.
4.  `CURRENT_STATE.md` --- current operational state and immediate next
    cut.

If implementation convenience conflicts with these documents, do not
silently redesign the game.

## Core Gameplay Contract

The frozen loop is:

**Move → Aim → Shoot → Dodge → Deal damage without being hit → Charge →
Hit harder → Survive**

Controls:

-   WASD moves the player.
-   Mouse independently controls the targeting reticle.
-   The reticle represents a firing direction into scene depth, not a 2D
    click cursor.

POWER:

-   POWER is earned through effective damage while avoiding hits.
-   Passive survival does not charge POWER.
-   Firing does not consume POWER.
-   Exact thresholds/penalties are balance values, not architecture.

Structure:

**Wave 1 → Wave 2 → Wave 3 → Fortress Run → Core → Victory**

The Fortress Run reuses/recombines established mechanics. Do not turn it
into a separate game.

## Technical Direction

-   Engine: Godot 4.
-   Primary renderer: **Forward+**.
-   Prioritize stable desktop delivery.
-   Web/HTML5 is optional and must not constrain the main visual target.
-   Use the simplest Godot primitive/mesh approach that proves
    sufficient.
-   Optimize only against observed problems.

## Visual Contract

North Star:

**SIMPLE GEOMETRY. VIVID COLOR. FLUID MOTION. WOW.**

Priority:

**READABILITY → MOTION → COLOR → GLOW → DETAIL**

Do not trade projectile/reticle readability for shader spectacle.

Complexity belongs in effects, motion and composition---not
unnecessarily complex models.

## Scope Guard

Do not introduce without explicit approval:

-   reusable frameworks;
-   generalized renderers;
-   generalized editors;
-   generalized shader systems;
-   procedural content systems;
-   persistent progression;
-   complex AI;
-   additional gameplay systems;
-   new weapon families;
-   architectural abstractions justified mainly by future reuse.

If a task begins expanding beyond the current cut, stop and report the
expansion instead of implementing it.

## Jam Engineering Rules

-   Prefer direct, readable code over speculative abstraction.
-   Small duplication is acceptable when abstraction would increase risk
    or time.
-   Do not refactor unrelated working code during a feature cut.
-   Do not add dependencies unless they clearly reduce delivery risk.
-   Keep assets and scene structure easy to delete/change.
-   Tune through exported/configurable values where useful, but do not
    build configuration systems.
-   Tests are useful where they cheaply protect gameplay-critical logic;
    do not build a large test infrastructure for the jam.
-   Fix observed bugs before speculative optimization.
- For visual-effect work, consult `docs/JACK.md`.
  JACK is the demoscene visual engineering authority for spectacle,
  motion, warp, glow, depth, and cheap high-impact effects.
  JACK remains subordinate to `GAME_DESIGN.md`,
  `ART_AUDIO_DIRECTION.md`, and `SCOPE.md`; visual ambition never
  overrides gameplay readability, scope, or completion.

## Development Order

Respect `SCOPE.md`:

**Greybox combat → Dodge pressure → POWER → Representative visual slice
→ optional Web check → 3 Waves → Fortress → Win/Loss → Polish → Arcade
extras**

Do not jump ahead to attract screens, elaborate menus, cover work or
generalized tooling while the playable loop is incomplete.

## Reporting

At the end of a meaningful cut, report briefly:

-   what changed;
-   what was validated;
-   known issues;
-   whether scope changed;
-   recommended next cut.

### CURRENT_STATE Policy

At the end of every meaningful cut, evaluate whether the operational
truth in `CURRENT_STATE.md` changed.

Update it only when there is a real change in:

-   current phase/cut;
-   DONE / ACTIVE / PENDING / DEFERRED / BLOCKED status;
-   material blocker or risk;
-   validated gameplay/visual fact;
-   immediate Next Cut.

If nothing material changed, do not touch the file and report:

`CURRENT_STATE_UPDATE: NOT_REQUIRED`

If it changed, update it concisely and report:

`CURRENT_STATE_UPDATE: UPDATED`

## Final Rule

If an implementation idea is impressive but does not help ship this jam
game, it is probably the wrong task.
