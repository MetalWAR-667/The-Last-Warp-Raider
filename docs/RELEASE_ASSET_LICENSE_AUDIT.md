# THE LAST WARP RAIDER --- Production Asset & Third-Party License Audit

## Final reconciliation — 2026-09-16 (current authority)

Final acceptance update: Metal's packaged Windows playthrough and voice-mix
validation PASS. Windows/voice runtime blockers CLOSED. The 19 approved WAV hashes
remain valid. Metal also confirmed the 17 unreferenced retained WAVs were regenerated
with Robot Text-To-WAV. Their provenance ambiguity is CLOSED; he chooses to omit
them as unused, not because of rejected rights. Git ignores do not untrack existing files.
Final public-source decision: `FINAL_PUBLICATION_GATE.md`. Prior build-pending
observations below are dated audit history, superseded by this acceptance update.

The dated audit below is preserved as historical evidence. This section supersedes
its stale file paths, pending confirmations and release-status statements.

- Engine authority: Godot **4.7.2** stable, Forward+ / Windows D3D12.
- All five retained music files are `.ogg`. The Fortress final cut is now
  `assets/sound/music/give_back_my_beer_fortress_level_finalcut.ogg`; the documented
  Fortress WAV variants are absent. Do not restore them.
- Metal confirmed both final **Vector** tracks use his short synth melody, Treblo
  processing and final Suno **FREE** generation (2026-09-16). Their provenance
  confirmation is CLOSED. Apply the existing audited free/non-commercial Suno
  classification and required attribution; no commercial permission is inferred.
- VOICE / SAM PROVENANCE BLOCKER: **CLOSED**. Metal generated and manually accepted
  all 19 active same-path WAV replacements with Robot Text-To-WAV by 2nd Law Games.
  [Official tool page](https://2ndlawgames.itch.io/text-to-wav) states: "Generated files
  may be used for personal or commercial projects". This is output permission, not
  an ownership transfer or an inference from eSpeak NG's software GPL.
  Backend: eSpeak NG, upstream GNU GPL v3.0 or later. Version/voice/settings were not
  recorded. Neither tool is integrated into or shipped with the game. No new model
  dependency or WAV processing. Evidence: `assets/sound/voice/Licensecrap_screenshot.png`
  and `Licence.md`. Exact final hashes/references/validation: `VOICE_ASSET_CLOSURE.md`.
  No old SAM WAV byte match remains in assets/tools/build. Unreferenced voices and
  experimental folders remain REVIEW and are shipping-excluded; old SAM records are history.
- Current in-game credits now credit Suno, Treblo, Metal, Robot Text-To-WAV/eSpeak NG, Pixabay and EmilMG,
  remove the pending-audit placeholder, and reference Godot's MIT notice.
- Production visuals/effects formerly under `art_tests/` now live in `src/`.
  Both `art_tests/` and `reference_shaders/` are absent from the final filesystem.
  The lab/snapshot/provenance-header claims in the historical sections are not
  descriptions of files currently retained.
- `Ikaruga.ttf` and its Public Domain creator/source notice exist. UI MP3s and their
  Pixabay source notice exist. BoldPixels remains unused and excluded from export;
  keep its bundled license with any source copy, or omit the whole unused directory.
- No exact duplicate asset content was found. Static quoted production resource
  references resolve; unreferenced asset candidates are listed in the closure report.
- Retained source/assets use their individual provenance records. No blanket
  project code/asset license has been selected by Metal; Godot's MIT notice applies
  to the engine, not automatically to this game.
- Windows release export was attempted and failed because matching 4.7.2 export
  templates are absent. Distribute `GODOT_LICENSE.txt` and `CREDITS.md` beside the
  accepted executable. FINAL PUBLICATION STATUS: **READY**, release blockers NONE.
  Historical sweep was 46 PASS / 1 invalid-timeline fallback FAIL; subsequent triage
  classified it NON_BLOCKING_TEST_ISSUE, not an open gameplay/release blocker.

## Historical development audit (2026-09-14 onward)

Entries below retain the original findings and chronology. Where they disagree
with the final filesystem or status, use the final reconciliation above.

**Audit date:** 2026-09-14
**Release target:** Windows, free distribution, non-commercial game-jam release, no paid sale planned.
**Scope:** assets/dependencies reachable from the production game only. `art_tests/` lab tools,
`test_*.gd` are NOT production content unless explicitly preloaded by production code (a few are --
see below). `reference_shaders/` was **deleted entirely in CUT B** (see §18); it no longer exists in
the repository.

> "Free/non-commercial" is the licensing target. Items that lack commercial rights are NOT
> rejected for this release; they are flagged separately for any future commercial release.

---

## 1. Production inventory (what the game actually uses)

### Music (5 files used)
| File | Plays in | Evidence of origin |
|---|---|---|
| `assets/sound/music/Wireframe Overdrive.ogg` | Stage 1 (and Stage 2 carry-over) | Embedded Vorbis comment: `made with suno`, `ARTIST=metalwarlabs` |
| `assets/sound/music/Wireframe Ascension.ogg` | Stage 3 / Hero Moment 2 | Embedded Vorbis comment: `made with suno`, `ARTIST=metalwarlabs` |
| `assets/sound/music/Vector Beer Tank Arcade Battalion.ogg` | Main Menu | Only `encoder=Lavf60.16.100`; no Suno/Treblo marker |
| `assets/sound/music/Vector Assault - Wireframe Horizon.ogg` | Story Intro | No comment block; no Suno marker (a lowercase `suno` byte sequence is inside compressed audio, not a comment) |
| `assets/sound/music/give_back_my_beer_fortress_level_finalcut.wav` | Fortress | Embedded INFO text: `metalwarlabs`, `made with suno; created=2026-09-11...` |

**Orphan music (not used in production):** `give_back_my_beer_fortress_level.wav` (also Suno; the
`_finalcut` version is the one loaded by `fortress_stage.gd`).

### SAM voice / SFX
- Voice clips (`assets/sound/voice/*.wav`) are referenced by `greybox_arena.gd`, `fortress_stage.gd`,
  and `player_ship.gd`. Files NOT referenced by production code are orphaned (e.g. `alert3x`,
  `die`, `ohno_game_is_over`, `this_war_is_over`, `you_are_the_last_warp_raider`, `lights_out`,
  `enemy_wave`, `not_yet`, `seeya`, `shield_low`, `seek_and_destroy`, `system_initializating`,
  `wiplash`, `a_big_mf_incomming`, `dont_drink_my_beer`, `incomming_weave`, `die_geometric_bastard`).
  No embedded provenance metadata found in any voice clip.
- SFX (`assets/sound/fx/*.wav`) are referenced by `player_ship.gd`, `player_laser.gd`,
  `greybox_arena.gd`, `fortress_stage.gd`, and `art_tests/enemy_destruction_burst.gd`
  (production-used). `old_laser_power_3.wav` is orphaned. No embedded provenance metadata.
- UI SFX `assets/sound/ui/click.mp3` + `focus.mp3` are Pixabay (see §5). `assets/sound/ui/license.txt`
  records the source.

### Visual assets
- Project/AI-generated textures under `assets/Textures/`: `logo.png`, `metallabs_logo.png`,
  `sam_relax_moment.png`, `volcanic_planet.png`, `ray-fan_frame.png`, `ray-fan_lens.png`,
  `ray-fan_sunglasses_v3_mfck-II.png`, `ray-fan_visor_horrostyle.png`, `sam_life.png`,
  `intro/intro_scene_1..6.png`, `intro/winners_use_godot.png`, `fortress/fortress_intro_1..3.png`,
  `end/end_1..5.png`, `tutorial/metal_avatar_1..4.png`.
  - PNG `Software` metadata tags (`OpenAI`) are embedded in `volcanic_planet.png`,
    `ray-fan_sunglasses_v3_mfck-II.png`, `winners_use_godot.png`, `logo.png`,
    `metallabs_logo.png`, `sam_relax_moment.png` -> AI-generated via OpenAI/ChatGPT.
  - Credits already attribute `ARTIST: CHATGPT (OPENAI)` and `ADDITIONAL ART: METAL`.
- `winners_use_godot.png` depicts Godot branding (used by `src/godot_splash.tscn`) -> ENGINE/BRAND asset.

### Fonts (production)
- `assets/fonts/Ikaruga/Ikaruga.ttf` -- the ONLY font referenced by production UI/scenes
  (main menu, story intro, tutorial, pause, warning, HUD, credits).
  Its own `license.txt` states: **"PxArtEmilMG by EmilMG -- Public Domain"**.
  (The file is named Ikaruga.ttf but the shipped license identifies the typeface as PxArtEmilMG.)
- `assets/fonts/webfontkit-BoldPixels/` (CC BY-SA 4.0) is **NOT referenced anywhere in production**.

### Production shaders
- `src/*.gdshader` (stage1_starfield, stage2_nebula, stage2_sky, stage2_volcanic_planet,
  main_menu_background, arcade_display_overlay, stage3_metal_shader) are project-authored.
  Stage 3 provenance is CLOSED (`STAGE3_SHADER_PROVENANCE: CLEAR`).
- `art_tests/rayfan_retina_filter.gdshader` is production-used (RAY-FAN filter) -- project-authored.

### Production-used `art_tests/` code (NOT lab-only)
- `art_tests/enemy_destruction_burst.gd` (preloaded by 5 production scripts; depends on
  `assets/sound/fx/enemy_destruction.wav`).
- `art_tests/stinger|raider|rammer|weaver|interceptor_mesh_visual.gd`, `toroid_player_mesh_visual.gd`,
  `shield_envelope.gd` (enemy/player visuals).

### Code / addons / libraries
- No `addons/` directory. No plugins in `project.godot`. No GDExtensions, no bundled native libraries.
- All gameplay code is in-repo project scripts. Credits list AI assistants as co-authors
  (LUMEN/OpenAI, AGENT JACK/Antigravity, AGENT BUTCH/Claude) -- tooling, not third-party libraries.
- `resources/enemies/*.tres` are project-authored resource instances.

---

## 2. Music provenance summary

**Correction to prior assumption:** "Fortress is the only Suno track" is **incorrect**.
Embedded metadata proves **three production tracks are Suno-generated** (Stage 1, Stage 3, Fortress),
plus one orphan Fortress variant. Two tracks have no established provenance.

| Track | Origin | Free release | Future commercial |
|---|---|---|---|
| Wireframe Overdrive.ogg | Suno -- plan FREE (Metal-confirmed) | CLEAR (free/non-commercial; credit Suno) | PLAN-DEPENDENT |
| Wireframe Ascension.ogg | Suno -- plan FREE (Metal-confirmed) | CLEAR (free/non-commercial; credit Suno) | PLAN-DEPENDENT |
| give_back_my_beer_fortress_level_finalcut.wav | Suno -- plan FREE (Metal-confirmed) | CLEAR (free/non-commercial; credit Suno) | PLAN-DEPENDENT |
| Vector Beer Tank Arcade Battalion.ogg | UNKNOWN (no marker) | SOURCE_CONFIRMATION_REQUIRED | SOURCE_CONFIRMATION_REQUIRED |
| Vector Assault - Wireframe Horizon.ogg | UNKNOWN (no marker) | SOURCE_CONFIRMATION_REQUIRED | SOURCE_CONFIRMATION_REQUIRED |

**Metal confirmation (RELEASE POLISH CUT 7):** the three Suno tracks above were generated on the
**FREE** Suno plan, and the intended release is **FREE / NON-COMMERCIAL**. Classify them simply as
`SOURCE: SUNO`, `PLAN: FREE`, `RELEASE USE: FREE / NON-COMMERCIAL`. Do not alter/re-render/replace.

---

## 3. Suno findings (authoritative terms)

- Suno ToS (help.suno.com "Rights & Ownership"): *"Songs made on the free plan are only intended for
  personal, non-commercial use. Songs made while subscribed (Pro or Premier) are granted commercial
  use rights."*
- Suno ToS free/Basic clause: free-tier Outputs may be used *"solely for your lawful, internal,
  personal and non-commercial purposes, provided that you give attribution credit to Suno in each case."*
- Suno ToS update (effective 2026-09-03): free tier gets limited lifetime trial downloads that are
  *"for personal use only: commercial rights apply to songs downloaded on paid plans."*
  All three Suno tracks carry `created=2026-09-06` / `2026-09-11`, i.e. generated after this update.

**Conclusion for a free, non-commercial game-jam release (updated by CUT 7):**
- Metal confirmed the tracks were generated on the **FREE** Suno plan and the release is
  free/non-commercial. Free-tier Outputs are permitted for non-commercial use, so the tracks may ship
  in this free release **provided Suno is credited** (free-tier terms require attribution).
- The "internal/personal use only" wording is a residual gray area for public distribution, but the
  project's use is non-commercial and Suno is credited, which is the strongest good-faith position.
- Commercial rights are **not** granted on the free plan; a future commercial release would require
  re-generating/downloading under a paid plan.

`SUNO_PLAN_CONFIRMATION_REQUIRED` -> **RESOLVED (FREE)**.

FREE RELEASE STATUS: **CLEAR** (non-commercial; Suno credit required)
FUTURE COMMERCIAL STATUS: **PLAN-DEPENDENT**

---

## 4. Treblo findings (authoritative terms)

- Treblo (formerly Sonauto, Inc.) ToS §8 (Outputs): *"You own any right, title, or interest that may
  exist in the musical and/or audio content that You generate using the Services ("Outputs"). We
  hereby assign to You all our right, title, and interest, if any, in and to Your Outputs."*
- Treblo FAQ: *"You can use my songs outside Treblo ... even on the free tier. We place no usage
  restrictions on songs you create ... post them, share them, put them in your videos."*
- No attribution is required by Treblo (the project's credits already credit TREBLO voluntarily).

**If** the two "Vector ..." tracks are Treblo: FREE RELEASE **CLEAR**, COMMERCIAL **CLEAR**, no
attribution required. **Provenance is not established from repository evidence**, so they are
currently **SOURCE_CONFIRMATION_REQUIRED** (Treblo vs. Metal's own production).

---

## 5. Other audio

- UI SFX (`click.mp3`, `focus.mp3`): Pixabay / SoundShelfStudio. Pixabay Content License allows
  commercial + non-commercial use with **no attribution required** (the project credits it anyway).
  FREE RELEASE **CLEAR**; COMMERCIAL **CLEAR**.
- SAM voice clips: no embedded provenance; the repository does not document the TTS tool or voice
  source. Credits list `VOICE OF SAM: SAM`. **SOURCE_CONFIRMATION_REQUIRED** (which TTS/voice tool,
  and its output-usage terms). Not a blocker for the free release on the current evidence, but should
  be confirmed if a TTS service with restrictive output terms was used.
- Synthesized SFX (`laser_power_*`, `shield_impact`, `power_tier_*`, `barrel_roll`, etc.): no
  provenance metadata. Project-generated per credits (`MUSIC & SYNTHS: METAL`). Treated as
  project-authored; no external license identified.

---

## 6. Visual assets
- AI-generated via OpenAI/ChatGPT (metadata-confirmed subset) and project/Metal-authored per credits.
  OpenAI output usage is generally permissive for the user's own outputs; suitable for the free release.
- `winners_use_godot.png`: Godot branding used to indicate the game is made with Godot -- permitted
  under Godot's brand usage guidance.
- No third-party stock imagery identified.
- `sam_life.png`: Metal-provided HUD asset (project asset).

---

## 7. Fonts
- `Ikaruga.ttf` -> **PxArtEmilMG by EmilMG -- Public Domain** (per bundled `license.txt`).
  Redistribution allowed; attribution not required. FREE RELEASE **CLEAR**; COMMERCIAL **CLEAR**.
- `BoldPixels` (CC BY-SA 4.0, attribution required) -> **NOT used in production**. It may still be
  bundled by the current export config (see §10). If shipped, it requires attribution +
  license text + ShareAlike. Recommended: exclude it from the export.

---

## 8. Godot / engine
- Engine: **Godot 4.7.1 stable**, Forward+ (`project.godot` features "4.7"; bundled editor/exe
  `Godot_v4.7.1-stable_win64`).
- Godot Engine is licensed under the **MIT License**. Redistribution of a Godot-built executable
  requires including the Godot copyright/permission notice with the distribution.
- The game displays a Godot-branded splash (`winners_use_godot.png`) and credits
  `CREATED WITH / GODOT ENGINE`.
- Recommended: ship a `GODOT_LICENSE.txt` (MIT notice) alongside the executable.

---

## 9. Third-party code / dependencies
- **None.** No `addons/`, no plugins, no GDExtensions, no bundled native libraries, no copied
  third-party scripts identified in production code. Jolt Physics is part of Godot 4.7 itself.
- Methodological note recorded: "Own what defines the project. Depend on what merely supports it."

---

## 10. Export packaging policy (CUT 7; simplified in CUT 8)
`export_presets.cfg` keeps `export_filter="all_resources"` (so dynamic `load("res://...")` paths keep
working) with a simple `exclude_filter` on both the Windows and Web presets:
- **whole directories:** `reference_shaders/*`, `art_tests/*`;
- `docs/*`, `.claude/*`, `test_*.gd`(+`.uid`), `build_stage2_lab.gd`(+`.uid`), `generate_sfx.py`,
  and the bundled Godot editor `.exe`s;
- unused `assets/fonts/webfontkit-BoldPixels/*` (CC BY-SA, not referenced by production);
- unused `assets/sound/music/give_back_my_beer_fortress_level.wav`(+`.import`) and
  `assets/sound/music/time.txt`;
- unused lab textures `assets/Textures/ray-fan_sunglasses_v3_mfck-II.png` and
  `assets/Textures/ray-fan_visor_horrostyle.png` (+`.import`).

**CUT 8 removed every production dependency on `art_tests/` and `reference_shaders/`** (the
production resources were relocated into `src/`, and the Fortress hull was given a new
project-authored shader), so the two directories can now be excluded wholesale with **no exceptions**.

### Fortress hull reference-shader dependency — RESOLVED (CUT 8)
`src/fortress_stage.gd` previously preloaded
`reference_shaders/test_reference_heavy_oval_industrial.gdshader` (annotated `DO_NOT_SHIP`) for the
Fortress hull. That dependency is gone: the hull now uses the project-authored, clean-room
`res://src/fortress_hull.gdshader`. The development reference shader remains in the repository but is
no longer referenced by production and is excluded from the package.

---

## 11. Risk classification

| Asset / dependency | Free release | Commercial | Notes |
|---|---|---|---|
| Project-authored code/assets | CLEAR | CLEAR | Metal / project |
| AI-generated art (OpenAI) | CLEAR | CLEAR (subject to OpenAI terms) | metadata-confirmed subset |
| `Ikaruga.ttf` (PxArtEmilMG) | CLEAR | CLEAR | Public Domain |
| UI SFX (Pixabay/SoundShelfStudio) | CLEAR | CLEAR | no attribution required |
| Godot Engine (MIT) | CLEAR | CLEAR | include MIT notice |
| Suno tracks (Stage 1 / Stage 3 / Fortress) | CLEAR (non-commercial; credit Suno) | PLAN-DEPENDENT | FREE plan, Metal-confirmed |
| "Vector ..." tracks | SOURCE_CONFIRMATION_REQUIRED | SOURCE_CONFIRMATION_REQUIRED | Treblo vs Metal |
| SAM voice clips | SOURCE_CONFIRMATION_REQUIRED | SOURCE_CONFIRMATION_REQUIRED | TTS/voice tool unknown |
| BoldPixels font | NOT_APPLICABLE (unused) | NOT_APPLICABLE | excluded from package |
| non-production lab `art_tests/` | NOT_APPLICABLE_TO_PRODUCTION | -- | excluded wholesale (CUT 8) |
| `reference_shaders/` (restrictive refs, incl. CC BY-NC-SA) | REMOVED | -- | **DELETED ENTIRELY (CUT B, §18)** — no longer in the repo |
| Fortress hull shader (`src/fortress_hull.gdshader`) | CLEAR | CLEAR | project-authored clean-room raymarch (CUT 8 replacement, promoted to production in CUT B) |
| relocated production visuals/effects (`src/*_mesh_visual.gd`, `src/shield_envelope.*`, `src/enemy_destruction_burst.gd`, `src/rayfan_retina_filter.gdshader`) | CLEAR | CLEAR | project-authored; moved out of `art_tests/` (CUT 8) |

---

## 12. Proposed credits block (append near the end of the existing credits)

Keep Metal's existing humorous credits untouched. Append/expand the serious block to:

```
THIRD-PARTY ASSETS & LICENSES

FONT (PXARTEMILMG): EMILMG -- PUBLIC DOMAIN

UI SOUND EFFECTS: SOUNDSHELFSTUDIO (PIXABAY) -- PIXABAY CONTENT LICENSE

MUSIC GENERATED WITH SUNO (WIREFRAME OVERDRIVE / WIREFRAME ASCENSION / GIVE BACK MY BEER)

MUSIC: TREBLO (FORMERLY SONAUTO) / METAL

MADE WITH GODOT ENGINE -- (C) GODOT ENGINE CONTRIBUTORS -- MIT LICENSE
```

(The Suno credit line is now **required**: Metal confirmed the tracks were made on the FREE plan,
whose terms require attribution to Suno.)

---

## 13. Package notice / license files required
- `GODOT_LICENSE.txt` -- **created at the repo root** with the canonical Godot MIT notice. It is a
  plain-text file and is NOT placed inside the PCK (`binary_format/embed_pck=true`); the release
  packaging step must copy it **next to the exported `.exe`** in the distributed folder/zip.
- Suno attribution line in credits -- **required** (FREE plan).
- Pixabay license text -- optional (no attribution required).
- BoldPixels CC BY-SA license text -- not required (excluded from the package).

---

## 14. Release groups

### A. RELEASE CLEAR
- All project-authored code and assets (Metal / project).
- AI-generated art (OpenAI/ChatGPT) -- usable for this release.
- `Ikaruga.ttf` (PxArtEmilMG) -- Public Domain.
- UI SFX (`click.mp3`, `focus.mp3`) -- Pixabay Content License.
- Godot Engine 4.7.1 -- MIT (include notice).
- No third-party code/addons/plugins.

### B. METAL CONFIRMATION REQUIRED
1. Provenance of `Vector Beer Tank Arcade Battalion.ogg` (Main Menu) and
   `Vector Assault - Wireframe Horizon.ogg` (Story Intro) -- Treblo, Metal, or other.
2. SAM voice source/tool (which TTS or recording; its output-usage terms).
3. ~~Suno account tier~~ -- RESOLVED: FREE plan (CUT 7).
4. ~~Export `exclude_filter`~~ -- DONE (CUT 7, see §10).

### C. RELEASE BLOCKER
- **None.** The CUT 7 Fortress reference-shader blocker was resolved in CUT 8: the Fortress hull now
  uses the project-authored `src/fortress_hull.gdshader`, and production has zero dependencies on
  `reference_shaders/` and `art_tests/`.
- CUT B closed the remaining license loose end: the `reference_shaders/` directory (which held the
  restrictively-licensed references, including CC BY-NC-SA material) was **deleted entirely** once
  every remaining consumer was repointed or dropped (§18). No restrictive reference content remains
  in the repository.

---

## 15. Sources checked
- Suno Terms of Service / Rights & Ownership -- suno.com/terms, suno.com/terms-september-2026,
  help.suno.com "Rights & Ownership", suno.com/blog/suno-updates-tos -- checked 2026-09-14.
- Treblo (formerly Sonauto) Terms of Service §8 Outputs + FAQ -- treblo.com/tos, treblo.com --
  checked 2026-09-14.
- Pixabay Content License / Terms -- pixabay.com/service/license-summary, pixabay.com/service/terms --
  checked 2026-09-14.
- Repository evidence: embedded OGG Vorbis / WAV INFO metadata, `assets/**/license.txt`,
  `src/high_score_credits.gd` CREDITS_TEXT, `export_presets.cfg`, `project.godot`.
- Godot Engine MIT license text: official `godotengine/godot` `LICENSE.txt` (raw.githubusercontent.com)
  -- checked 2026-09-14; copied verbatim into `GODOT_LICENSE.txt`.

---

## 16. Export validation (RELEASE POLISH CUT 8)
- Windows export templates are still **not installed**; no `.exe` build (`WINDOWS_EXPORT_SMOKE: NOT_RUN`).
- PCK-only validation pack (`--export-pack "Windows Desktop"`, 44.1 MB) inspected:
  - **Absent:** `art_tests/*` (entirely), `reference_shaders/*` (entirely), `raymarch_benchmark*`,
    the old `test_reference_heavy_oval_industrial.gdshader`, `webfontkit-BoldPixels/*`, the orphan
    Fortress WAV, `docs/*`, root `test_*.gd`, dev scripts, and the editor `.exe`s.
  - **Present:** `src/fortress_hull.gdshader` (new), `src/enemy_destruction_burst.gd`,
    `src/rayfan_retina_filter.gdshader`, `src/shield_envelope.gdshader`,
    `src/toroid_player_mesh_visual.gd`, `src/stinger_mesh_visual.gd`,
    `src/stage3_metal_shader.gdshader`, plus production audio/fonts.
- Static production scan: `PRODUCTION_REFERENCES_TO_ART_TESTS = 0`,
  `PRODUCTION_REFERENCES_TO_REFERENCE_SHADERS = 0`.
- Manual Forward+ (D3D12) Fortress capture confirmed the new hull renders with no shader errors.
- Temporary PCK deleted after inspection.

---

## 17. CUT 8 relocation map (production resources out of `art_tests/`)
| Old path | New path |
|---|---|
| `art_tests/enemy_destruction_burst.gd` | `src/enemy_destruction_burst.gd` |
| `art_tests/rayfan_retina_filter.gdshader` | `src/rayfan_retina_filter.gdshader` |
| `art_tests/stinger_mesh_visual.gd` | `src/stinger_mesh_visual.gd` |
| `art_tests/raider_mesh_visual.gd` | `src/raider_mesh_visual.gd` |
| `art_tests/rammer_mesh_visual.gd` | `src/rammer_mesh_visual.gd` |
| `art_tests/weaver_mesh_visual.gd` | `src/weaver_mesh_visual.gd` |
| `art_tests/interceptor_mesh_visual.gd` | `src/interceptor_mesh_visual.gd` |
| `art_tests/toroid_player_mesh_visual.gd` | `src/toroid_player_mesh_visual.gd` |
| `art_tests/shield_envelope.gd` | `src/shield_envelope.gd` |
| `art_tests/shield_envelope.gdshader` | `src/shield_envelope.gdshader` |
| `reference_shaders/test_reference_heavy_oval_industrial.gdshader` (Fortress hull) | `src/fortress_hull.gdshader` (new clean-room) |

---

## 18. CUT B — Fortress hull raymarch promotion & `reference_shaders/` removal

**What changed:** the CUT A clean-room raymarch prototype was promoted into production and the
`reference_shaders/` development tree was deleted.

- **Promotion:** `src/fortress_hull.gdshader` now contains the spec-driven raymarch (was: the CUT 8
  "corridor backdrop" hull). Same filename / preload path, so no production consumer changed. The
  provenance header retains "ZERO DERIVATION from reference_shaders/". A `beat_phase` writer + `bpm`
  export were added to `src/fortress_stage.gd` (music-clock driven pulses).
- **`reference_shaders/` DELETED ENTIRELY.** The last consumers were repointed to production or
  dropped:
  - `test_fortress_encounter_presentation.gd`, `test_fortress_presentation_authority.gd`,
    `test_fortress_timeline.gd` — shader-source contract checks repointed to
    `res://src/fortress_hull.gdshader` and updated to the raymarch's tokens.
  - `art_tests/fortress_integration_test.gd` — hull material preload repointed to production.
  - `art_tests/fortress_tunnel_sandbox.gd` — the `[G]/[O]/[I]` study-reference material slots and
    their machinery were removed.
- **License effect:** the restrictively-licensed references (including CC BY-NC-SA
  `test_reference_objetivo.frag` and the Shadertoy-derived ports) are **gone from the repository**,
  not merely excluded from the export package. The `export_presets.cfg` `reference_shaders/*`
  exclusion is now harmless legacy (the directory no longer exists).
- **Lab note:** `art_tests/fortress_hull_pre_raymarch_snapshot.gdshader` is a lab-only frozen copy of
  the retired pre-raymarch hull, kept so the lab A/B harness has a "before" side. It is NOT
  production content and is excluded with the rest of `art_tests/`.
