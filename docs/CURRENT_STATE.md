# THE LAST WARP RAIDER --- Current State

**Status date:** 2026-09-06\
**Project:** Warp Arcade Jam 2026 entry\
**Phase:** PRE-PRODUCTION / DESIGN LOCK\
**Current cut:** PROJECT BOOTSTRAP → GREYBOX COMBAT\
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
-   Three combat waves lead to a Fortress Run.
-   Fortress Run reuses the same controls and combat rules.
-   Final objective: destroy the fortress Core.
-   Target successful run: approximately 5--8 minutes, subject to
    playtesting.
-   Visual North Star: **SIMPLE GEOMETRY. VIVID COLOR. FLUID MOTION.
    WOW.**
-   Visual priority: **READABILITY → MOTION → COLOR → GLOW → DETAIL**
-   Geometry/models remain deliberately simple; visual complexity comes
    from motion, effects, color, depth and warp.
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

## ACTIVE

### Bootstrap / Greybox Combat

Next implementation must prove the smallest playable spatial loop:

-   player movement;
-   independent reticle;
-   firing trajectory into depth;
-   target hit detection;
-   readable relationship between player, reticle, shot and target.

No polish is required for this cut.

## PENDING

After greybox combat:

1.  Dodge pressure / hostile threat.
2.  POWER charge loop.
3.  Representative warp/vector visual slice.
4.  Optional Web/Compatibility feasibility check.
5.  Three-wave flow.
6.  Fortress Run.
7.  Complete Core / victory / defeat / restart loop.
8.  Visual and audio polish.
9.  Optional arcade extras.

## DEFERRED / OPTIONAL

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
space must feel immediately understandable.

**Validation:** greybox before visual production.

### Visual Readability

Warp, glow and saturated vector effects can hide hostile fire.

**Contract:** gameplay readability wins over spectacle.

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

# GREYBOX COMBAT I

Goal:

> Prove that moving with WASD while independently aiming and firing into
> depth is readable, responsive and fun enough to support the rest of
> the game.

Exit criteria:

-   movement feels responsive;
-   reticle is independent and readable;
-   shot direction into depth is visually understandable;
-   targets can be hit consistently;
-   no architecture or polish is required to prove the loop.

If this cut fails, adjust the interaction model before building waves,
POWER or visual spectacle.
