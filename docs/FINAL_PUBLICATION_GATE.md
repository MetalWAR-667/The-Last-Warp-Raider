# Final publication gate — frozen public source

2026-09-16. **RELEASE_READY**. RELEASE BLOCKERS: NONE.
DEVELOPMENT CLOSED / FEATURES FROZEN / NEXT CUT NONE.

## Authority and acceptance

Metal explicitly reports final packaged Windows playthrough PASS, corrected voice
mix PASS, Windows executable/export validation PASS. These supplied manual results
are authoritative; no new export, packaged run or invented build checksum was requested.
Voice provenance CLOSED. Fortress timing assertion remains NON_BLOCKING_TEST_ISSUE:
six isolated reruns and two adjacent suites passed during triage; fixture mixes
manual delta simulation with a live music clock. No retirement/fix/quality roadmap.
Earlier pending statements in final closure/voice docs are superseded by acceptance.

## Exact production voice integrity

EXPECTED 19 / PRESENT 19 / MISSING 0 / HASH CHANGES 0. All 19 documented SHA256
entries reverified; no WAV bytes/import settings/audio gain changed in this gate.
Metal also confirmed ALL retained voice WAVs, including 17 unused extras, were
regenerated using Robot Text-To-WAV. Their provenance REVIEW is resolved. He requests
the unused files be ignored, not added to public source. 19 final active paths stay
included; extras stay locally intact and shipping-excluded.
Tool permission/evidence stays in assets/sound/voice/Licence.md and
Licensecrap_screenshot.png. Software GPL and generated-output permission stay distinct.
Music remains free/non-commercial under the existing Suno FREE audit; no blanket
game license or inferred commercial music rights. CREDITS.md remains accurate.

## Path inventory and classification rules

Every initial changed/deleted/untracked path is listed individually in the appendix.
INCLUDE production source, approved referenced assets and import identity/settings,
resources, root project/config/bus/engine notice, author docs/credits and active tests.
INTENTIONAL_DELETE all 149 current deletions: removed labs/reference shaders (including
rejected external provenance material), retired Fortress WAV music/sidecars, the
unused old voice, and removed local notes/concept duplicate. No production quoted
reference resolves to a deleted path; no missing runtime asset was detected.
EXCLUDE unused licensed voice extras, procedural voice experiments/scripts/duplicates,
caches/builds/editors/logs and obsolete lab validation helpers. These are not rights
blockers; exclusions implement Metal's minimal public-source preference.
REVIEW local archived/unreferenced source assets already identified in earlier audits:
retain if intentional history, no automatic deletion. No unresolved material rights,
secret or runtime dependency REVIEW remains in the proposed public snapshot.

## .gitignore and index distinction — Metal's final Git operations

Ignore now covers tools/, both voice-test directories, unused voice stems, the
untracked retired hull lab test, existing .godot/build/release/assistant/editor/log/
executable/credential rules. UID and text .import sidecars of INCLUDED assets stay:
they are source identity/import settings, not generated .godot import output.

IMPORTANT: .gitignore is NOT retroactive. Unused voices and some helpers/logs already
tracked must be removed from Metal's final index/public snapshot while keeping local
files. Do NOT blindly stage-all/commit/push the old HEAD versions: that could publish
old SAM bytes if changed voice files were omitted. Metal may use git rm --cached on
only the exclusion paths confirmed tracked by git ls-files; the retired hull-lab test
pair is untracked/ignored already and needs no index removal. No agent index operation.
The task is READY for this specified manual selection, not a claim Git is clean or
that the entire existing history can safely be pushed.

Exact files to omit/untrack from the PUBLIC snapshot (keep local, no deletion here):

- assets/sound/voice/alert3x.wav
- assets/sound/voice/alert3x.wav.import
- assets/sound/voice/die_geometric_bastard.wav
- assets/sound/voice/die_geometric_bastard.wav.import
- assets/sound/voice/die.wav
- assets/sound/voice/die.wav.import
- assets/sound/voice/dont_drink_my_beer.wav
- assets/sound/voice/dont_drink_my_beer.wav.import
- assets/sound/voice/enemy_wave.wav
- assets/sound/voice/enemy_wave.wav.import
- assets/sound/voice/incomming_weave.wav
- assets/sound/voice/incomming_weave.wav.import
- assets/sound/voice/lights_out.wav
- assets/sound/voice/lights_out.wav.import
- assets/sound/voice/not_yet.wav
- assets/sound/voice/not_yet.wav.import
- assets/sound/voice/ohno_game_is_over.wav
- assets/sound/voice/ohno_game_is_over.wav.import
- assets/sound/voice/ouch.wav
- assets/sound/voice/ouch.wav.import
- assets/sound/voice/seek_and_destroy.wav
- assets/sound/voice/seek_and_destroy.wav.import
- assets/sound/voice/seeya.wav
- assets/sound/voice/seeya.wav.import
- assets/sound/voice/shield_low.wav
- assets/sound/voice/shield_low.wav.import
- assets/sound/voice/system_initializating.wav
- assets/sound/voice/system_initializating.wav.import
- assets/sound/voice/this_war_is_over.wav
- assets/sound/voice/this_war_is_over.wav.import
- assets/sound/voice/wiplash.wav
- assets/sound/voice/wiplash.wav.import
- assets/sound/voice/you_are_the_last_warp_raider.wav
- assets/sound/voice/you_are_the_last_warp_raider.wav.import
- test_out.txt
- assets/sound/voice/a_big_mf_incomming.wav.import
- build_stage2_lab.gd
- build_stage2_lab.gd.uid
- test_stage2_integration.gd.uid
- test_fortress_setpiece_rhythm.gd
- test_fortress_setpiece_rhythm.gd.uid
- test_fortress_hull_raymarch_lab.gd
- test_fortress_hull_raymarch_lab.gd.uid
- test_fortress_sandbox.gd
- test_fortress_sandbox.gd.uid
- test_fortress_turret_proof.gd
- test_fortress_turret_proof.gd.uid
- test_metal_shader_lab.gd
- test_metal_shader_lab.gd.uid
- test_rayfan_lab.gd
- test_rayfan_lab.gd.uid
- test_raymarch_benchmark.gd
- test_raymarch_benchmark.gd.uid

Also omit all tools/, assets/sound/voice_test/, assets/sound/voice_test_male/,
.godot/, .git metadata from a fresh source copy, .claude/, .codex/, build/, release/,
*.exe, *.pck, *.log, *.tmp, export_credentials.cfg, IDE/OS state. Old Git history
can retain rejected references and SAM audio after working-tree deletion; publish
a fresh reviewed snapshot/history rather than blindly pushing old history. No
remote was inspected, created, rewritten or modified. This is not a history audit.

Recommended final commit:

- Root .editorconfig, .gitattributes, .gitignore, AGENTS.md, project.godot,
  export_presets.cfg, default_bus_layout.tres, icon.svg + sidecar, GODOT_LICENSE.txt,
  README.md, CREDITS.md; optionally the project-owned generate_sfx.py development source.
- src/ and resources/ (all current production/class-referenced source and authored data).
- assets/ with notices/evidence and import sidecars, EXCEPT explicit exclusions above.
  Unused licensed BoldPixels retains its notice if source retained; it is not runtime.
- docs/ (current freeze records and explicitly historical development evidence).
- All active root test_*.gd + UID pairs except seven obsolete suites above. Include
  test_fortress_encounter_presentation.gd unchanged as NON_BLOCKING_TEST_ISSUE.
- Record EVERY INTENTIONAL_DELETE in the appendix/current status; do not restore labs,
  old WAVs/reference content or deleted notes. Include all modified approved active
  voice WAVs so they replace old HEAD content, plus Fortress final OGG and its sidecar.

## Security, provenance and lightweight checks

- No tracked .godot/assistant/build/release cache directory; local credentials remain
  ignored/untracked, never included. No credential values printed or copied.
- Heuristic public-text scan found no common token/private-key/password/user-home
  patterns. Only machine-like string was intentional nonexistent C:/ path in an
  obsolete lab test, explicitly excluded. Not exhaustive security certification.
- No retained rejected reference_shaders/art_tests folder. Clean-room production hull
  authority remains the existing audit; no shader/audio/gameplay changes or broad
  new reverse-engineering analysis. Deleted content in history is a separate concern.
- Quoted production src/resources res:// references: MISSING 0.
- Forward+ Godot 4.7.2 D3D12 RTX 3070 production startup: 120 frames, exit 0, no missing
  resources/import/script errors.
- test_voice_mix_gain.gd: PASS, exit 0; central gain/routing and effect restoration
  verified. This final run emitted existing ObjectDB/resource teardown diagnostics
  after PASS; report as harness cleanup, not an absent warning or new quality gate.
- Known obsolete suites were not revived; timing issue not fixed; no full active
  sweep represented as freshly green. Authoritative acceptance remains Metal's manual
  packaged Windows playthrough.

## Final handoff and status

Only .gitignore and final state/publication documentation changed in this gate.
No files deleted; REVIEW artifacts retained locally. No production code, WAV, shader,
Fortress, timing, voice provenance origin or credits alteration. No build/export.
Full initial path-level appendix is below. Final status counts are recorded separately
after report creation (directory-based status differs from --untracked-files=all).
Final Git status: 149 deleted / 56 modified / 21 untracked directory-collapsed
entries; 226 path-level entries with --untracked-files=all. Index remains unchanged.
The extra deleted docs/agy.md was already absent at initial gate inspection, not
deleted by this gate. All 254 initial path-level entries were classified in the appendix.

RELEASE_READY / BLOCKERS NONE / NEXT CUT NONE.
CURRENT_STATE_UPDATE: UPDATED.
COMMITS: NONE. STAGING/INDEX WRITES: NONE. PUSH: NONE. PUBLICATION: NONE.
Metal owns final selection/index cleanup, final commit and public GitHub publication.

## Appendix — every path in the initial full Git inventory

Paths are repository-relative. Initial status is preserved even if ignore additions
hide formerly untracked EXCLUDE files from final status. Unchanged tracked EXCLUDE
files are enumerated above. This report itself is an additional INCLUDE path.

| Initial Git status | Exact path | Classification |
| --- | --- | --- |
| M | .gitignore | INCLUDE |
| M | AGENTS.md | INCLUDE |
| D | art_tests/enemy_destruction_visual_test.gd | INTENTIONAL_DELETE |
| D | art_tests/enemy_destruction_visual_test.gd.uid | INTENTIONAL_DELETE |
| D | art_tests/enemy_destruction_visual_test.tscn | INTENTIONAL_DELETE |
| D | art_tests/enemy_fleet_visual_test.gd | INTENTIONAL_DELETE |
| D | art_tests/enemy_fleet_visual_test.gd.uid | INTENTIONAL_DELETE |
| D | art_tests/enemy_fleet_visual_test.tscn | INTENTIONAL_DELETE |
| D | art_tests/fortress_integration_test.gd | INTENTIONAL_DELETE |
| D | art_tests/fortress_integration_test.gd.uid | INTENTIONAL_DELETE |
| D | art_tests/fortress_integration_test.tscn | INTENTIONAL_DELETE |
| D | art_tests/fortress_pulse.gdshader | INTENTIONAL_DELETE |
| D | art_tests/fortress_pulse.gdshader.uid | INTENTIONAL_DELETE |
| D | art_tests/fortress_pulse_ring.gdshader | INTENTIONAL_DELETE |
| D | art_tests/fortress_pulse_ring.gdshader.uid | INTENTIONAL_DELETE |
| D | art_tests/fortress_tunnel_raymarch.gdshader | INTENTIONAL_DELETE |
| D | art_tests/fortress_tunnel_raymarch.gdshader.uid | INTENTIONAL_DELETE |
| D | art_tests/fortress_tunnel_sandbox.gd | INTENTIONAL_DELETE |
| D | art_tests/fortress_tunnel_sandbox.gd.uid | INTENTIONAL_DELETE |
| D | art_tests/fortress_tunnel_sandbox.tscn | INTENTIONAL_DELETE |
| D | art_tests/fortress_tunnel_skin.gdshader | INTENTIONAL_DELETE |
| D | art_tests/fortress_tunnel_skin.gdshader.uid | INTENTIONAL_DELETE |
| D | art_tests/interceptor_visual_test.gd | INTENTIONAL_DELETE |
| D | art_tests/interceptor_visual_test.gd.uid | INTENTIONAL_DELETE |
| D | art_tests/interceptor_visual_test.tscn | INTENTIONAL_DELETE |
| D | art_tests/player_ship_visual_test.gd | INTENTIONAL_DELETE |
| D | art_tests/player_ship_visual_test.gd.uid | INTENTIONAL_DELETE |
| D | art_tests/player_ship_visual_test.tscn | INTENTIONAL_DELETE |
| D | art_tests/rayfan_visual_lab.gd | INTENTIONAL_DELETE |
| D | art_tests/rayfan_visual_lab.gd.uid | INTENTIONAL_DELETE |
| D | art_tests/rayfan_visual_lab.tscn | INTENTIONAL_DELETE |
| D | art_tests/raymarch_benchmark.gd | INTENTIONAL_DELETE |
| D | art_tests/raymarch_benchmark.gd.uid | INTENTIONAL_DELETE |
| D | art_tests/raymarch_benchmark.gdshader | INTENTIONAL_DELETE |
| D | art_tests/raymarch_benchmark.gdshader.uid | INTENTIONAL_DELETE |
| D | art_tests/raymarch_benchmark.tscn | INTENTIONAL_DELETE |
| D | art_tests/raymarch_benchmark_heavy.gdshader | INTENTIONAL_DELETE |
| D | art_tests/raymarch_benchmark_heavy.gdshader.uid | INTENTIONAL_DELETE |
| D | art_tests/readability_reference.gd | INTENTIONAL_DELETE |
| D | art_tests/readability_reference.gd.uid | INTENTIONAL_DELETE |
| D | art_tests/shield_visual_test.gd | INTENTIONAL_DELETE |
| D | art_tests/shield_visual_test.gd.uid | INTENTIONAL_DELETE |
| D | art_tests/shield_visual_test.tscn | INTENTIONAL_DELETE |
| D | art_tests/stage1_cosmic_depth.gdshader | INTENTIONAL_DELETE |
| D | art_tests/stage1_cosmic_depth.gdshader.uid | INTENTIONAL_DELETE |
| D | art_tests/stage1_deep_space_bg.gd | INTENTIONAL_DELETE |
| D | art_tests/stage1_deep_space_bg.gd.uid | INTENTIONAL_DELETE |
| D | art_tests/stage1_nebula.gdshader | INTENTIONAL_DELETE |
| D | art_tests/stage1_nebula.gdshader.uid | INTENTIONAL_DELETE |
| D | art_tests/stage1_planet.gdshader | INTENTIONAL_DELETE |
| D | art_tests/stage1_planet.gdshader.uid | INTENTIONAL_DELETE |
| D | art_tests/stage1_starfield.gdshader | INTENTIONAL_DELETE |
| D | art_tests/stage1_starfield.gdshader.uid | INTENTIONAL_DELETE |
| D | art_tests/stage1_starfield_lab.gd | INTENTIONAL_DELETE |
| D | art_tests/stage1_starfield_lab.gd.uid | INTENTIONAL_DELETE |
| D | art_tests/stage1_starfield_lab.tscn | INTENTIONAL_DELETE |
| D | art_tests/stage2_distorted_approach_bg.gd | INTENTIONAL_DELETE |
| D | art_tests/stage2_distorted_approach_bg.gd.uid | INTENTIONAL_DELETE |
| D | art_tests/stage2_nebula.gdshader | INTENTIONAL_DELETE |
| D | art_tests/stage2_nebula.gdshader.uid | INTENTIONAL_DELETE |
| D | art_tests/stage2_nebula_lab.gd | INTENTIONAL_DELETE |
| D | art_tests/stage2_nebula_lab.gd.uid | INTENTIONAL_DELETE |
| D | art_tests/stage2_nebula_lab.tscn | INTENTIONAL_DELETE |
| D | art_tests/stage2_space_break.gdshader | INTENTIONAL_DELETE |
| D | art_tests/stage2_space_break.gdshader.uid | INTENTIONAL_DELETE |
| D | art_tests/stage2_volcanic_planet.gdshader | INTENTIONAL_DELETE |
| D | art_tests/stage2_volcanic_planet.gdshader.uid | INTENTIONAL_DELETE |
| D | art_tests/stage2_warp_lens.gdshader | INTENTIONAL_DELETE |
| D | art_tests/stage2_warp_lens.gdshader.uid | INTENTIONAL_DELETE |
| D | art_tests/stage3_curve_guide.gd | INTENTIONAL_DELETE |
| D | art_tests/stage3_curve_guide.gd.uid | INTENTIONAL_DELETE |
| D | art_tests/stage3_energy_corridor_lab.gd | INTENTIONAL_DELETE |
| D | art_tests/stage3_energy_corridor_lab.gd.uid | INTENTIONAL_DELETE |
| D | art_tests/stage3_energy_corridor_lab.tscn | INTENTIONAL_DELETE |
| D | art_tests/stage3_energy_ribbon.gdshader | INTENTIONAL_DELETE |
| D | art_tests/stage3_energy_ribbon.gdshader.uid | INTENTIONAL_DELETE |
| D | art_tests/stage3_energy_structure.gdshader | INTENTIONAL_DELETE |
| D | art_tests/stage3_energy_structure.gdshader.uid | INTENTIONAL_DELETE |
| D | art_tests/stage3_energy_structure_lab.gd | INTENTIONAL_DELETE |
| D | art_tests/stage3_energy_structure_lab.gd.uid | INTENTIONAL_DELETE |
| D | art_tests/stage3_energy_structure_lab.tscn | INTENTIONAL_DELETE |
| D | art_tests/stage3_flow_particle.gdshader | INTENTIONAL_DELETE |
| D | art_tests/stage3_flow_particle.gdshader.uid | INTENTIONAL_DELETE |
| D | art_tests/stage3_flow_particles_lab.gd | INTENTIONAL_DELETE |
| D | art_tests/stage3_flow_particles_lab.gd.uid | INTENTIONAL_DELETE |
| D | art_tests/stage3_flow_particles_lab.tscn | INTENTIONAL_DELETE |
| D | art_tests/stage3_hyperspace.gdshader | INTENTIONAL_DELETE |
| D | art_tests/stage3_hyperspace.gdshader.uid | INTENTIONAL_DELETE |
| D | art_tests/stage3_hyperspace_warp_bg.gd | INTENTIONAL_DELETE |
| D | art_tests/stage3_hyperspace_warp_bg.gd.uid | INTENTIONAL_DELETE |
| D | art_tests/stage3_metal_shader_lab.gd | INTENTIONAL_DELETE |
| D | art_tests/stage3_metal_shader_lab.gd.uid | INTENTIONAL_DELETE |
| D | art_tests/stage3_metal_shader_lab.tscn | INTENTIONAL_DELETE |
| D | art_tests/stage3_psychedelic_field.gdshader | INTENTIONAL_DELETE |
| D | art_tests/stage3_psychedelic_field.gdshader.uid | INTENTIONAL_DELETE |
| D | art_tests/stage3_psychedelic_field_lab.gd | INTENTIONAL_DELETE |
| D | art_tests/stage3_psychedelic_field_lab.gd.uid | INTENTIONAL_DELETE |
| D | art_tests/stage3_psychedelic_field_lab.tscn | INTENTIONAL_DELETE |
| D | art_tests/stage3_raymarched_warp.gdshader | INTENTIONAL_DELETE |
| D | art_tests/stage3_raymarched_warp.gdshader.uid | INTENTIONAL_DELETE |
| D | art_tests/stage3_warp_flow.gdshader | INTENTIONAL_DELETE |
| D | art_tests/stage3_warp_flow.gdshader.uid | INTENTIONAL_DELETE |
| D | art_tests/stage3_warp_flow_lab.gd | INTENTIONAL_DELETE |
| D | art_tests/stage3_warp_flow_lab.gd.uid | INTENTIONAL_DELETE |
| D | art_tests/stage3_warp_flow_lab.tscn | INTENTIONAL_DELETE |
| D | art_tests/stage_background_visual_lab.gd | INTENTIONAL_DELETE |
| D | art_tests/stage_background_visual_lab.gd.uid | INTENTIONAL_DELETE |
| D | art_tests/stage_background_visual_lab.tscn | INTENTIONAL_DELETE |
| D | art_tests/stage_volcanic_planet.gdshader | INTENTIONAL_DELETE |
| D | art_tests/stage_volcanic_planet.gdshader.uid | INTENTIONAL_DELETE |
| D | assets/sound/music/give_back_my_beer_fortress_level.wav | INTENTIONAL_DELETE |
| D | assets/sound/music/give_back_my_beer_fortress_level.wav.import | INTENTIONAL_DELETE |
| D | assets/sound/music/give_back_my_beer_fortress_level_finalcut.wav | INTENTIONAL_DELETE |
| D | assets/sound/music/give_back_my_beer_fortress_level_finalcut.wav.import | INTENTIONAL_DELETE |
| D | assets/sound/voice/a_big_mf_incomming.wav | INTENTIONAL_DELETE |
| M | assets/sound/voice/alert3x.wav | EXCLUDE |
| M | assets/sound/voice/die.wav | EXCLUDE |
| M | assets/sound/voice/die_geometric_bastard.wav | EXCLUDE |
| M | assets/sound/voice/dont_drink_my_beer.wav | EXCLUDE |
| M | assets/sound/voice/enemy_forces_approaching.wav | INCLUDE |
| M | assets/sound/voice/enemy_wave.wav | EXCLUDE |
| M | assets/sound/voice/give_back_my_beer.wav | INCLUDE |
| M | assets/sound/voice/heres_sam.wav | INCLUDE |
| M | assets/sound/voice/i_have_a_machine_gun.wav | INCLUDE |
| M | assets/sound/voice/incomming_weave.wav | EXCLUDE |
| M | assets/sound/voice/kill_more.wav | INCLUDE |
| M | assets/sound/voice/lights_out.wav | EXCLUDE |
| M | assets/sound/voice/more_power.wav | INCLUDE |
| M | assets/sound/voice/music_in.wav | INCLUDE |
| M | assets/sound/voice/nice.wav | INCLUDE |
| M | assets/sound/voice/not_yet.wav | EXCLUDE |
| M | assets/sound/voice/oh_yeah.wav | INCLUDE |
| M | assets/sound/voice/ohno_game_is_over.wav | EXCLUDE |
| M | assets/sound/voice/ouch.wav | EXCLUDE |
| M | assets/sound/voice/partys_over.wav | INCLUDE |
| M | assets/sound/voice/sector_clear.wav | INCLUDE |
| M | assets/sound/voice/seek_and_destroy.wav | EXCLUDE |
| M | assets/sound/voice/seeya.wav | EXCLUDE |
| M | assets/sound/voice/sexy.wav | INCLUDE |
| M | assets/sound/voice/shield_low.wav | EXCLUDE |
| M | assets/sound/voice/shieldup.wav | INCLUDE |
| M | assets/sound/voice/system_initializating.wav | EXCLUDE |
| M | assets/sound/voice/these_lights_are_killing_me.wav | INCLUDE |
| M | assets/sound/voice/this_war_is_over.wav | EXCLUDE |
| M | assets/sound/voice/tracking_device_activated.wav | INCLUDE |
| M | assets/sound/voice/warning3x.wav | INCLUDE |
| M | assets/sound/voice/watch_me_roll.wav | INCLUDE |
| M | assets/sound/voice/where_is_my_beer.wav | INCLUDE |
| M | assets/sound/voice/wiplash.wav | EXCLUDE |
| M | assets/sound/voice/yahoo.wav | INCLUDE |
| M | assets/sound/voice/you_are_the_last_warp_raider.wav | EXCLUDE |
| M | docs/ART_AUDIO_DIRECTION.md | INCLUDE |
| M | docs/CURRENT_STATE.md | INCLUDE |
| M | docs/GAME_DESIGN.md | INCLUDE |
| D | docs/JACK.md | INTENTIONAL_DELETE |
| M | docs/RELEASE_ASSET_LICENSE_AUDIT.md | INCLUDE |
| M | docs/SCOPE.md | INCLUDE |
| D | docs/agy.md | INTENTIONAL_DELETE |
| D | docs/concept_art/intro.png | INTENTIONAL_DELETE |
| D | docs/concept_art/intro.png.import | INTENTIONAL_DELETE |
| D | docs/pulido.txt | INTENTIONAL_DELETE |
| M | export_presets.cfg | INCLUDE |
| D | reference_shaders/Tunnel Raymarch Shader.gdshader | INTENTIONAL_DELETE |
| D | reference_shaders/Tunnel Raymarch Shader.gdshader.uid | INTENTIONAL_DELETE |
| D | reference_shaders/cloudsnebula.frag | INTENTIONAL_DELETE |
| D | reference_shaders/fortress_pulse.gdshader | INTENTIONAL_DELETE |
| D | reference_shaders/fortress_pulse.gdshader.uid | INTENTIONAL_DELETE |
| D | reference_shaders/fortress_tunnel_sandbox.gd | INTENTIONAL_DELETE |
| D | reference_shaders/fortress_tunnel_sandbox.gd.uid | INTENTIONAL_DELETE |
| D | reference_shaders/fortress_tunnel_sandbox.tscn | INTENTIONAL_DELETE |
| D | reference_shaders/fortress_tunnel_skin.gdshader | INTENTIONAL_DELETE |
| D | reference_shaders/fortress_tunnel_skin.gdshader.uid | INTENTIONAL_DELETE |
| D | reference_shaders/genshaderForStage3.shader | INTENTIONAL_DELETE |
| D | reference_shaders/hypertunnel.frag | INTENTIONAL_DELETE |
| D | reference_shaders/hypertunnel2.frag | INTENTIONAL_DELETE |
| D | reference_shaders/hypertunnel3.frag | INTENTIONAL_DELETE |
| D | reference_shaders/interstellar.frag | INTENTIONAL_DELETE |
| D | reference_shaders/interstellar2.frag | INTENTIONAL_DELETE |
| D | reference_shaders/metal_shader.gdshader | INTENTIONAL_DELETE |
| D | reference_shaders/metal_shader.gdshader.uid | INTENTIONAL_DELETE |
| D | reference_shaders/pulse shader front.gdshader | INTENTIONAL_DELETE |
| D | reference_shaders/pulse shader front.gdshader.uid | INTENTIONAL_DELETE |
| D | reference_shaders/refernce_objetive.png | INTENTIONAL_DELETE |
| D | reference_shaders/refernce_objetive.png.import | INTENTIONAL_DELETE |
| D | reference_shaders/stage2 ref_warp_tunnel.frag | INTENTIONAL_DELETE |
| D | reference_shaders/stage_transition.frag | INTENTIONAL_DELETE |
| D | reference_shaders/test_reference_heavy.gdshader | INTENTIONAL_DELETE |
| D | reference_shaders/test_reference_heavy.gdshader.uid | INTENTIONAL_DELETE |
| D | reference_shaders/test_reference_heavy_oval.gdshader | INTENTIONAL_DELETE |
| D | reference_shaders/test_reference_heavy_oval.gdshader.uid | INTENTIONAL_DELETE |
| D | reference_shaders/test_reference_heavy_oval_industrial.gdshader | INTENTIONAL_DELETE |
| D | reference_shaders/test_reference_heavy_oval_industrial.gdshader.uid | INTENTIONAL_DELETE |
| D | reference_shaders/test_reference_objetivo.frag | INTENTIONAL_DELETE |
| M | src/fortress_hull.gdshader | INCLUDE |
| M | src/fortress_stage.gd | INCLUDE |
| M | src/fortress_stage.tscn | INCLUDE |
| M | src/greybox_arena.gd | INCLUDE |
| M | src/greybox_arena.tscn | INCLUDE |
| M | src/high_score_credits.gd | INCLUDE |
| M | src/player_ship.gd | INCLUDE |
| M | test_debug_hygiene.gd | INCLUDE |
| M | test_fortress_encounter_presentation.gd | INCLUDE |
| M | test_fortress_flying_enemy_integration.gd | INCLUDE |
| M | test_fortress_presentation_authority.gd | INCLUDE |
| M | test_fortress_timeline.gd | INCLUDE |
| ?? | CREDITS.md | INCLUDE |
| ?? | README.md | INCLUDE |
| ?? | assets/sound/music/give_back_my_beer_fortress_level_finalcut.ogg | INCLUDE |
| ?? | assets/sound/music/give_back_my_beer_fortress_level_finalcut.ogg.import | INCLUDE |
| ?? | assets/sound/voice/Licence.md | INCLUDE |
| ?? | assets/sound/voice/Licensecrap_screenshot.png | INCLUDE |
| ?? | assets/sound/voice/Licensecrap_screenshot.png.import | INCLUDE |
| ?? | assets/sound/voice_test/give_back_my_beer.wav | EXCLUDE |
| ?? | assets/sound/voice_test/give_back_my_beer.wav.import | EXCLUDE |
| ?? | assets/sound/voice_test/more_power.wav | EXCLUDE |
| ?? | assets/sound/voice_test/more_power.wav.import | EXCLUDE |
| ?? | assets/sound/voice_test/shieldup.wav | EXCLUDE |
| ?? | assets/sound/voice_test/shieldup.wav.import | EXCLUDE |
| ?? | assets/sound/voice_test_male/give_back_my_beer.wav | EXCLUDE |
| ?? | assets/sound/voice_test_male/give_back_my_beer.wav.import | EXCLUDE |
| ?? | assets/sound/voice_test_male/more_power.wav | EXCLUDE |
| ?? | assets/sound/voice_test_male/more_power.wav.import | EXCLUDE |
| ?? | assets/sound/voice_test_male/shieldup.wav | EXCLUDE |
| ?? | assets/sound/voice_test_male/shieldup.wav.import | EXCLUDE |
| ?? | default_bus_layout.tres | INCLUDE |
| ?? | docs/FINAL_PROJECT_CLOSURE.md | INCLUDE |
| ?? | docs/FORTRESS_HULL_RAYMARCH_SPEC.md | INCLUDE |
| ?? | docs/SAM_VOICE_REPLACEMENT_INVENTORY.md | INCLUDE |
| ?? | docs/VOICE_ASSET_CLOSURE.md | INCLUDE |
| ?? | docs/VOICE_MIX_GAIN_CORRECTION.md | INCLUDE |
| ?? | test_barrel_roll_input.gd.uid | INCLUDE |
| ?? | test_fortress_hull_raymarch_lab.gd | EXCLUDE |
| ?? | test_fortress_hull_raymarch_lab.gd.uid | EXCLUDE |
| ?? | test_rc1_deferred_handoff.gd | INCLUDE |
| ?? | test_rc1_deferred_handoff.gd.uid | INCLUDE |
| ?? | test_rc1_fortress_handoff.gd | INCLUDE |
| ?? | test_rc1_fortress_handoff.gd.uid | INCLUDE |
| ?? | test_voice_mix_gain.gd | INCLUDE |
| ?? | test_voice_mix_gain.gd.uid | INCLUDE |
| ?? | tools/assets/sound/voice_test/give_back_my_beer.wav | EXCLUDE |
| ?? | tools/assets/sound/voice_test/give_back_my_beer.wav.import | EXCLUDE |
| ?? | tools/assets/sound/voice_test/more_power.wav | EXCLUDE |
| ?? | tools/assets/sound/voice_test/more_power.wav.import | EXCLUDE |
| ?? | tools/assets/sound/voice_test/shieldup.wav | EXCLUDE |
| ?? | tools/assets/sound/voice_test/shieldup.wav.import | EXCLUDE |
| ?? | tools/assets/sound/voice_test_male/give_back_my_beer.wav | EXCLUDE |
| ?? | tools/assets/sound/voice_test_male/give_back_my_beer.wav.import | EXCLUDE |
| ?? | tools/assets/sound/voice_test_male/more_power.wav | EXCLUDE |
| ?? | tools/assets/sound/voice_test_male/more_power.wav.import | EXCLUDE |
| ?? | tools/assets/sound/voice_test_male/shieldup.wav | EXCLUDE |
| ?? | tools/assets/sound/voice_test_male/shieldup.wav.import | EXCLUDE |
| ?? | tools/synth_robot_voice.py | EXCLUDE |
| ?? | tools/synth_roboty_voice.py | EXCLUDE |
| ?? | tools/usage.md | EXCLUDE |
