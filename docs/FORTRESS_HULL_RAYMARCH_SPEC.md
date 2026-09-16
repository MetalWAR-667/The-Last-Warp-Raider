# FORTRESS HULL RAYMARCH SPEC --- Clean-Room Rebuild

**HISTORICAL SPECIFICATION -- archived at final closure, 2026-09-16.**
The shader was promoted and subsequently corrected to a shared analytic local
tunnel frame. The prototype labs have been removed. Parameters, pending gates
and cut order below document development history, not the final implementation
or an active backlog. Runtime authority: `src/fortress_hull.gdshader`.

**Status:** APPROVED BY METAL --- all open decisions resolved
(2026-09-15: pulse color electric blue, 160 BPM, density/bounces per
JACK recommendation below). Ready for CUT A.\
**Authority role:** build contract for the next Fortress hull shader cut.\
**Supersedes:** nothing yet. `src/fortress_hull.gdshader` remains the
production authority until this spec is approved AND the replacement
passes its validation gates.

---

## 0. Provenance Declaration (the whole point)

The new shader is a **100% original, spec-driven, clean-room
implementation**. Its only permitted inputs are:

1. **The production uniform contract** --- names, ranges and values
   already authored by this project in `src/fortress_stage.gd`
   (`_init_hull_material()` and the per-frame curve/twist/travel
   setters) and in the current `src/fortress_hull.gdshader`.
2. **This specification** --- the feature list Metal requested:
   metallic/shiny walls, long chrome-like specular, beat pulses that
   travel along the walls, simulated indirect bounces.
3. **Generic public-domain technique** --- sphere tracing, analytic
   SDFs, gradient normals, Schlick fresnel, procedural noise. Textbook
   math with no single restrictive source (same classification the
   Release Polish Cut 5 provenance audit applied to the project's own
   shaders).

**Forbidden inputs:** anything in `reference_shaders/` or its
`art_tests/` descendants (`fortress_tunnel_raymarch.gdshader`,
`raymarch_benchmark*.gdshader`, tunnel skins, pulse rings...). No
porting, copying, structural mirroring, constant reuse, deformation
function shapes, palettes or presets from any of those files. The
shader header will document this lineage explicitly.

## 1. Scope Guard

- Sandbox-first: the prototype lives in `art_tests/` and touches zero
  production files and deletes nothing.
- Promotion to `src/` happens only after the validation gates in
  section 9 pass.
- Revert is a one-line preload swap back (the current hull stays
  intact in git history; production filename is reused, see section 10).
- No generalized raymarch framework, no shared lighting system, no
  editor. One shader file + a handful of tunable uniforms.

## 2. Uniform Contract (PRESERVED EXACTLY)

These keep their names, types, ranges and production values so
`FortressStage` keeps driving them with zero coupling changes, and the
existing presentation-authority tests keep passing after repointing:

| Uniform | Type / range | Notes |
|---|---|---|
| `curve_amount` | float [-1, 1] | continuous, driven per frame |
| `twist_amount` | float [0, 2] | continuous, driven per frame |
| `travel_z_offset` | float | continuous, driven per frame |
| `curve_mode`, `twist_mode` | int [0, 2] | legacy selectors, accepted + ignored (kept for material-setup compatibility, same as today) |
| `tube_magenta_angle` | float [-PI, PI] | default -1.65; production sets -2.450 |
| `tube_orange_angle` | float [-PI, PI] | default -0.55; production sets -0.690 |
| `tube_cyan_angle` | float [-PI, PI] | default 0.55; production sets 0.690 |
| `tube_green_angle` | float [-PI, PI] | default 2.65; production sets 2.480 |
| `tube_*_width` | float [0.02, 0.3] | default 0.095 (all four) |
| `industrial_pass_enabled` | bool | default true |

## 3. New Uniforms (all tunable, sane inert defaults)

| Uniform | Type / range | Default | Notes |
|---|---|---|---|
| `beat_phase` | float | 0.0 | seconds-of-beats, computed GDScript-side from `_current_music_pos()` |
| `pulse_intensity` | float [0, 3] | 1.6 | RESOLVED starting point (0 = pulse system OFF remains available) |
| `pulse_width` | float [0.5, 12] | 3.0 | ring band width in world depth units |
| `pulse_span` | float [10, 200] | 90.0 | depth distance a pulse travels per beat |
| `pulse_color` | vec3 | electric blue (0.25, 0.72, 1.0) | RESOLVED; emission = color x intensity, max channel capped at 2.5 |
| `pulse_beat_divisor` | int [1, 4] | 1 | RESOLVED: every beat at 160 BPM (see section 7) |
| `chrome_reflectivity` | float [0, 1] | 0.75 | mirror mix weight at grazing |
| `chrome_streak_sharpness` | float [4, 64] | 16.0 | low = long chrome streaks |
| `rib_intensity` | float [0, 2] | 1.0 | transverse ribs (lit edge + groove) — the tunnel's visible spine; added 2026-09-15 after Metal's first lab review (bend read only through the conduits at parity AMP) |
| `bounce_count` | int [0, 2] | 2 | real secondary reflection marches |
| `bounce_falloff` | float [0.1, 0.8] | 0.45 | energy multiplier per bounce |
| `max_steps` | int [16, 96] | 64 | primary march budget |

`beat_phase` writer (Cut B, one line of GDScript in
`FortressStage` next to the existing `travel_z_offset` setter):
`music_pos * bpm / 60.0`, with `bpm` a new `@export` on FortressStage
(**default 160.0**, Metal-confirmed track tempo; the timeline itself
is NEVER quantized to beats --- pulses are a visual layer only).

## 4. Geometry

- **Analytic oval tunnel SDF**, interior sphere tracing (camera inside
  the tube, marching to the wall). Cross-section ratio preserved
  **1.0 : 1.8** (same as today's OVAL_RX/RY) so conduits land at the
  same wall positions.
- Infinite along Z; distance fade handles the vanishing point
  (replaces today's screen-space center fade).
- **Surface detail is procedural shading, not SDF displacement**:
  panel cells, bevels and seams from a function of (wall angle, z),
  same spirit as today's `metal_albedo`. Keeps the SDF smooth = cheap
  marching.
- **Conduits are emissive surface bands** at the four production wall
  angles (rounded cross-section shading, rim, periodic couplers, halo
  --- calibration target: read like today's conduits at the same
  angles/widths). Raised pipe GEOMETRY is a deferred optional level,
  OFF by default (would add SDF cost for marginal gain).

## 5. Deformation: curve / twist / travel (the calibration contract)

- **travel**: all z-dependent features (panels, couplers, pulses)
  scroll by `travel_z_offset` --- same semantics as today.
- **curve**: lateral axis bend whose strength **saturates with depth**,
  applied as a domain warp inside the SDF. Because it is a TRUE 3D
  bend, reflection and bounce rays follow the bend --- the chrome
  visibly curves with the tunnel (this is the raymarch payoff).
- **twist**: progressive cross-section rotation with depth, applied as
  a domain rotation before the oval evaluation.
- **Calibration targets** (A/B against the current hull in the
  sandbox): at `curve_amount = 0.83` and at `curve_amount = 1.0`, the
  perceived mouth displacement should read approximately like the
  current `tanh(depth * 0.35)` drift; at `twist_amount = 1.0`
  ("Strong"/PAPILLA) the wall roll should read like today's
  `depth * 0.5` angular shear. Exact pixel parity is NOT a target ---
  approximate reading parity is, so Metal's 20 authored timeline
  points need only a re-listen pass with minor retouches, not
  re-authoring.
- Normals come from the gradient of the fully warped SDF (standard
  tetrahedron sampling) --- deformation correctness is automatic.

## 6. Surface: metallic chrome + long specular

- **Base albedo:** dark industrial plating, per-cell hash variation +
  bevels (calibrated to today's values: base ~ (0.055, 0.062, 0.078) x
  variation, never near 1.0).
- **Chrome:** real `reflect()` off the SDF normal, Schlick fresnel,
  mirror weight `mix(0.25, 0.75, fres) * chrome_reflectivity`.
- **Long specular:** the environment function uses LOW-exponent
  streak terms (driven by `chrome_streak_sharpness`) so glints smear
  longitudinally along the tunnel = long chrome veins, not dots.
- **Conduit reflections (the killer cheap trick):** the reflected
  direction's angular coordinate is evaluated against the four tube
  bands --- the walls pick up magenta/orange/cyan/green streaks that
  drag with curve/twist. This is what reads as "living chrome".
- **Environment function:** original dim ambient base + 2-3 streaked
  key lights + soft vertical gradient. All terms small; the combined
  hull obeys the ceiling below.

## 7. Beat pulses traveling along the walls

- **RESOLVED PARAMETERS:** 160 BPM, every beat (`divisor 1`),
  electric blue, starting intensity 1.6.
- One pulse ring per beat (2.67 rings/s at 160 BPM), emitted deep and
  traveling **toward the player** over `pulse_span` depth units per
  beat. At span 90 each ring lives ~0.4-0.8s on screen, so the tunnel
  reads as a continuous stream of energy flowing to the beat --- the
  "tunnel alive with the music" look. Rings are localized on the
  walls (never a whole-screen flash), so this is motion rhythm, not
  luminance strobe.
- **Rationale for every-beat density:** at 160 BPM each beat is slow
  enough (0.375s) that consecutive rings stay spatially separated;
  intensity starts moderate (1.6, ceiling 2.5) so hostile fire keeps
  dominance. **Documented fallback:** if the combat-speed readability
  gate fails, first lower `pulse_intensity`, then set `divisor 2`
  (one ring per 0.75s) --- never fix it by brightening bullets.
- **Color: electric blue (0.25, 0.72, 1.0) x intensity**, deliberately
  carrying less green than the cyan conduit (0.05, 2.4, 3.2) so pulse
  vs conduit reads apart in COLOR as well as in motion; a white-hot
  inner core inside the band (same rim convention as the conduits)
  keeps the pulse reading as pure energy.
- Band profile: smoothstep pair of `pulse_width`; sharp attack, decays
  as it approaches; **fades with distance** like everything else, so
  no hot dot at the vanishing point.
- `pulse_intensity = 0` remains the full-off switch.

## 8. Indirect bounces (real, few --- not 100)

- After the primary hit, `bounce_count` reflection rays are marched
  (cheaper budget: <= 48 steps, larger hit epsilon, capped max
  distance, early-out). At each secondary hit the shader samples the
  full emissive field (conduits + pulse band) plus a dimmed
  environment term, multiplied by `bounce_falloff` per bounce and
  weighted by the fresnel/mirror mix.
- Result: **pulse light genuinely wraps onto the opposite wall**, and
  the conduits tint the chrome around corners --- true indirect light
  that no fake echo fully reproduces.
- **Fallback cheap mode (`bounce_count = 0`):** 2 echo bands per pulse
  (phase delay, x1.6 width, x0.45 amplitude, slight hue drift) ---
  the "simulated indirect" of the earlier consultation.
- **The 100-pass idea is REJECTED and recorded here:** past bounce ~3
  a rough metal surface returns < 1% of the energy; a 100-iteration
  loop would cost ~100x the fragment for a difference no human can
  perceive at gameplay speed (JACK rule: if the human cannot perceive
  it, it does not exist).

## 9. Brightness ceilings, readability, photosafety

- **Hull hard ceiling 0.55** (albedo + chrome + ambient + bounces,
  unconditional `min()`) --- identical convention to today: only
  intentional emitters (conduits, pulses) may approach/beat 1.0 and
  bloom.
- Emitters: conduits (peak ~3.2, as today) + pulse band (<= 2.5).
  Nothing else blooms.
- **Hostile fire stays sacred (JACK.md section 7):** validation gate
  --- at combat speed with enemies + hostile bullets on screen, bullets
  must be identifiable instantly against the chrome and pulses. If
  they are not, darken/simplify the hull first (never brighten the
  bullets).
- No full-screen strobe (section 7).

## 10. Performance budget & delivery mechanics

- Same fullscreen far-plane quad + `vertex()` contract as today
  (z = 0 reversed depth, real 3D geometry still occludes the backdrop).
- Budget: **stable 60 fps at 1080p on the dev desktop during heavy
  Fortress combat** (enemies + bullets + particles + bloom active).
  Primary march <= 96 steps (uniform), bounces <= 48, early-out.
  Estimated fragment cost ~10-20x the current hull on the backdrop
  quad only --- typically fine on Forward+ desktop, but the gate is
  measured, not assumed.
- Validation workflow (existing project pattern): `art_tests/` sandbox
  A/B vs the current hull, combat-speed captures, perf check, THEN
  promotion decision.

## 11. Cut order & deliverables

- **CUT A (sandbox prototype):** new
  `art_tests/fortress_hull_raymarch_lab.gdshader` + reuse of the
  art_tests sandbox scene. Zero production changes, zero deletions.
  Deliverables: A/B captures vs current hull, perf numbers at combat
  load, calibration report for curve/twist parity.
- **CUT B (gated on Cut A approval):**
  1. Replace the CONTENTS of `src/fortress_hull.gdshader` with the
     raymarch (same filename = same preload path; git history keeps
     the old version for revert).
  2. Add the `beat_phase` writer + `bpm` export to `FortressStage`
     (one setter line, existing `_current_music_pos()` authority).
  3. **Delete `reference_shaders/` entirely** (production depends on
     nothing there since Release Polish Cut 8; export presets already
     exclude it).
  4. Repoint every file that still references it:
     `test_fortress_encounter_presentation.gd`,
     `test_fortress_presentation_authority.gd`,
     `test_fortress_timeline.gd` (root tests; they currently point at
     the OLD DO_NOT_SHIP `test_reference_heavy_oval_industrial.gdshader`
     --- stale vs the production authority),
     `art_tests/fortress_integration_test.gd` and
     `art_tests/fortress_tunnel_sandbox.gd` (drop their reference
     material slots).
  5. Update `docs/RELEASE_ASSET_LICENSE_AUDIT.md` (the CC BY-NC-SA
     loose ends in `reference_shaders/` leave the repo with it).
- **CUT C (Metal by ear):** timeline re-listen pass (calibration
  should keep retouches minor), `bpm` tuning, pulse
  intensity/direction/color sign-off.

## 12. Decisions (ALL RESOLVED 2026-09-15)

| Decision | Resolved value | Source |
|---|---|---|
| BPM | **160** (`@export` default on FortressStage) | Metal |
| Pulse color | **electric blue (0.25, 0.72, 1.0) x intensity**, white-hot core | Metal |
| Pulse direction | **toward the player** | JACK rec, approved |
| Pulse density | **every beat** (`divisor 1`) at 160 BPM, intensity 1.6; fallback: lower intensity, then `divisor 2` | JACK rec (section 7) |
| Bounces | **2 real bounces** (`bounce_count 2`, falloff 0.45); degradation path 2 -> 1 -> 0 (echo mode) if the perf gate fails | JACK rec (section 8) |

## 13. Acceptance checklist (Cut A gate)

- [ ] Chrome walls read as polished metal; streaks are LONG (veins,
      not dots).
- [ ] Conduits land at the same wall positions as the current hull
      (angles/widths parity).
- [ ] curve_amount/twist_amount/travel read approximately like the
      current hull at 0.83 / 1.0 / Strong --- calibration documented.
- [ ] Pulse ring travels the walls at beat rate; no full-screen strobe.
- [ ] Bounce light from a pulse visibly wraps the opposite wall.
- [ ] Hull never blooms; only conduits + pulse do.
- [ ] Hostile bullets identifiable instantly at combat speed.
- [ ] 60 fps @ 1080p sustained during heavy combat on the dev desktop.
- [ ] Clean-room header written; zero content derived from
      `reference_shaders/` or its descendants.
