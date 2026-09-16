# THE LAST WARP RAIDER --- Scope & Jam Contract

**Final status (2026-09-16): DEVELOPMENT CLOSED / FEATURES FROZEN. NEXT CUT: NONE.**
The retained game has three stages with four combat waves each, followed by the
Fortress Run and its Core/Stabilizer ending. Development-order and candidate
sections below are historical jam planning, not an active backlog.
Only release validation, attribution and confirmed release blockers remain in scope.

## Prime Directive

**First make it fun. Then make it spectacular. Do not build technology
looking for a reason to exist.**

This is a solo game-jam microproject, not a reusable engine, framework
or future platform.

## Target & Presentation Priority

Primary development target: **Godot 4 / Forward+**.

The visual goal is **WOW in motion**. Do not constrain the project to
Compatibility solely to preserve optional Web export.

Submission priority:

1.  finished and fun;
2.  fluid and readable;
3.  visually spectacular;
4.  stable desktop build;
5.  Web/HTML5 only if achievable without meaningful visual compromise.

### Web Export --- Optional Validation

HTML5/Web is recommended by the jam, not required.

Once the game has a representative warp/background effect plus real
gameplay geometry and projectiles, perform a lightweight
Web/Compatibility feasibility check.

Do not spend early development time validating an empty scene: the
useful question is whether a representative visual slice survives the
Web path.

If Web requires substantial degradation or rework, ship desktop and move
on.

## Definition of Done

The game is complete when a player can:

1.  Start a run.
2.  Move with WASD.
3.  Aim independently with the mouse into scene depth.
4.  Shoot enemies.
5.  Dodge hostile attacks.
6.  Build POWER I--III through effective aggressive no-hit play.
7.  Survive three escalating waves.
8.  Enter the Fortress Run.
9.  Dodge structures and destroy fixed/mobile threats.
10. Destroy the fortress Core.
11. Win or lose.
12. Immediately restart.

Everything beyond this list is secondary.

## MVP --- Must Have

-   player movement;
-   independent mouse aiming with readable depth projection;
-   firing;
-   hit detection;
-   player damage/death;
-   at least one functional enemy;
-   enemy attack/threat;
-   POWER charge from dealing damage without being hit;
-   POWER I--III;
-   three-wave progression using a small set of patterns/enemies;
-   final Fortress Run;
-   final destructible Core;
-   score;
-   game over;
-   victory;
-   restart;
-   simple vector/geometric visual language;
-   representative warp/background effect;
-   required cover art before submission.

## Development Order

Build in risk order:

1.  **Greybox combat** --- movement, aiming into depth, firing, target
    hits.
2.  **Dodge pressure** --- hostile threat makes movement necessary.
3.  **POWER loop** --- aggressive no-hit play visibly increases power.
4.  **Representative visual slice** --- one convincing warp treatment,
    vector geometry, projectiles and basic glow.
5.  **Optional Web feasibility check** --- only now is the test
    representative.
6.  **Three-wave flow** --- escalation using established systems.
7.  **Fortress Run** --- recombine movement, aiming, threats and
    obstacles.
8.  **Complete win/loss loop** --- Core, victory, failure, restart.
9.  **Visual/audio polish** --- motion, color, glow, trails, impacts,
    SAM, SFX, music.
10. **Arcade extras / submission polish** --- records, TOP 10, attract
    mode, cover, page presentation.

The first days must produce a playable loop, not a polished intro or
technology demo.

## Polish --- Only After the Complete Loop Works

Candidates:

-   additional enemy pattern/shape;
-   stronger hit/explosion feedback;
-   SAM voice calls;
-   improved/reactive warp;
-   refined HUD;
-   local high-score / TOP 10;
-   record display;
-   attract screen;
-   INSERT COIN presentation;
-   additional music/SFX polish;
-   extra Fortress visual composition.

These may be cut without threatening the game.

## Explicitly Out of Scope

Do **not** add:

-   campaign;
-   multiple ships or ship selection;
-   inventory;
-   currency or shops;
-   branching upgrades or skill trees;
-   weapon inventory;
-   alternate weapon systems unless replacing the existing weapon;
-   procedural levels or galaxy;
-   complex enemy AI;
-   boss architecture/subsystems;
-   persistent progression;
-   online leaderboards;
-   multiplayer;
-   save-game architecture;
-   general-purpose vector renderer;
-   general-purpose enemy editor as a dependency;
-   general-purpose shader framework;
-   runtime TTS;
-   runtime MIDI synthesizer;
-   reusable gameplay framework;
-   architecture whose main benefit exists after the jam.

## Polygon / Vector Experiment Rule

Learning about Polygon2D, vector composition, vertices and deformation
is valuable.

However:

> The jam game must never depend on completing a general enemy/vector
> editor.

A disposable helper is acceptable if it immediately saves production
time. Stop if it starts requiring extensibility, undo/redo
infrastructure, definitive asset formats or a general pipeline.

Knowledge may be reusable. Code does not need to be.

## Feature Freeze

The core design is frozen:

**Move → Aim → Shoot → Dodge → Deal damage without being hit → Charge →
Hit harder → Survive**

A proposed mechanic must strengthen this loop and remain cheap enough to
remove tomorrow.

New mechanics should replace complexity, not accumulate it.

## Emergency Cut Order

If time tightens, cut in this order:

1.  attract screen;
2.  TOP 10 (retain a single record if trivial);
3.  optional voice lines;
4.  extra enemy variants;
5.  non-essential shader layers/effects;
6.  Fortress decoration/variety;
7.  secondary audiovisual polish;
8.  Web export work.

Do **not** cut:

-   movement / independent aiming;
-   shooting / dodge pressure;
-   POWER relationship;
-   three-wave progression;
-   basic Fortress climax;
-   complete win/loss/restart loop;
-   core readability.

## Success Criterion

Success is not code reuse or architectural elegance.

Success is:

> A small, finished arcade game that is immediately understandable,
> frantic, fluid, visually memorable and makes the player want another
> run.

A strong jam placement is welcome. It must come from execution, feel and
identity---not uncontrolled scope.
