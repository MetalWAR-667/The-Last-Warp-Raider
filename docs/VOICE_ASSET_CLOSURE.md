# Final voice assets — SAM provenance closure

2026-09-16. VOICE / SAM PROVENANCE BLOCKER: CLOSED.
DEVELOPMENT CLOSED / FEATURES FROZEN / NEXT CUT NONE.
Final acceptance update: Windows packaged playthrough and voice mix PASS, confirmed
by Metal. Windows/voice runtime release gates CLOSED. Final source-publication status
is in FINAL_PUBLICATION_GATE.md; previous build-handoff instructions are historical.
Metal subsequently confirmed ALL retained voice WAVs were regenerated with Robot
Text-To-WAV, including the 17 unreferenced extras. Their earlier provenance REVIEW
is resolved; extras remain excluded as unused at Metal's request. Historical REVIEW
statements below describe the evidence available at that earlier cut.

## Inventory and mechanical mapping

The historical SAM footprint was 37 WAVs under `assets/sound/voice/`, of which 19
were production-referenced. Metal replaced the files himself with approved Robot
Text-To-WAV renders. At the first inspection, 18 active files differed but warning3x
was still the original; cleanup/closure stopped. Metal then replaced warning3x.
All 19 now differ from the historical originals. The WAVs were NOT regenerated,
processed, normalized, resampled or otherwise modified by this cut.

Every replacement keeps the exact production filename/path and existing import
settings/UID. No runtime voice reference, trigger, bus, volume, gameplay script,
shader, Fortress scene or timing constant was modified. The only production source
edit is credits wording in `src/high_score_credits.gd`.

G = src/greybox_arena.gd; P = src/player_ship.gd; F = src/fortress_stage.gd.
All table filenames are under `assets/sound/voice/`; spoken text follows the titles
as confirmed by Metal. warning3x represents three Warning calls.
Final duration is the imported stream's measured seconds; inherent differences
are accepted without asset processing or gameplay compensation.

| Old and final filename | Reference | Old seconds (rounded) | Final seconds |
| --- | --- | ---: | ---: |
| enemy_forces_approaching.wav | G:293; greybox_arena.tscn:9 | 2.67 | 2.202250 |
| sector_clear.wav | G:294 | 1.07 | 0.883125 |
| warning3x.wav | G:295; F:65 | 1.99 | 1.839500 |
| give_back_my_beer.wav | G:298 | 1.97 | 1.295750 |
| where_is_my_beer.wav | G:299 | 3.20 | 1.270875 |
| heres_sam.wav | G:300 | 1.29 | 3.247500 |
| these_lights_are_killing_me.wav | G:303 | 3.17 | 2.321625 |
| oh_yeah.wav | G:304; P:43 | 1.45 | 0.474250 |
| tracking_device_activated.wav | G:311 | 2.84 | 2.427625 |
| music_in.wav | G:312 | 3.00 | 1.093500 |
| kill_more.wav | P:34 | 0.86 | 0.768375 |
| shieldup.wav | P:35 | 1.06 | 0.873375 |
| more_power.wav | P:36 | 1.32 | 0.823750 |
| i_have_a_machine_gun.wav | P:37 | 3.60 | 2.724125 |
| sexy.wav | P:40 | 0.87 | 0.736250 |
| yahoo.wav | P:41 | 0.85 | 0.719125 |
| nice.wav | P:42 | 0.83 | 0.464250 |
| watch_me_roll.wav | P:44 | 1.31 | 1.124375 |
| partys_over.wav | F:402 | 3.52 | 3.160625 |

Existing Hero Moment holds derived from get_length() naturally reflect the new
lights/tracking/music durations. Manual packaged playthrough must check these holds,
longer Here's SAM, warning repetition and bark overlap/audibility in the unchanged mix.
Metal's standalone manual audio acceptance is authoritative, not a claim of a new
complete in-game listening pass by this audit.

## Exact final SHA256 manifest

| WAV stem | SHA256 |
| --- | --- |
| enemy_forces_approaching | 268253D79116E589875693651D71B9D908B8067867A692DCAAB3F3AF3A6F4BCD |
| sector_clear | FC257AFF6D6B41AB85DF1DFB95B9B39943DB73D7CB2D45CD16451E030432B4FF |
| warning3x | F2CF6CA11FA0ACAAC9F896617F72FB664A7658AF53F17547412298B7FCEF89AB |
| give_back_my_beer | 7B58851A0A1DC14382EA913EB9C43A1DE19C8A78A51619FE4ECE29AC9C3FD7C1 |
| where_is_my_beer | 3B8F231E0E503B3276E7BD0EE3F9BDD505BB5A5C0F1C3DCC41B3AE816AA2BF26 |
| heres_sam | 68B015387DEA5333941BDDB5EA482673D4FB1EED8F7E5497AE3EC8244A708201 |
| these_lights_are_killing_me | DD8DD64A09673C2BFDEEEB70BFED9B4E487EB31E76C0DA5B0F3966733FFB765C |
| oh_yeah | 2F385F8F7447EFDECAA2E7DDCC9BB7F56C0388347F040FCE1BE7620B01198E72 |
| tracking_device_activated | 187BA11FEFC888566C406BAA5C35060A0C9BADAF6B387468A642F32D48EA96F5 |
| music_in | C001C0EBF85859B7BC3BA50E969638206BE1CE7F8BE2953871676C3C2991A4D0 |
| kill_more | 9EAD3FFA5ECE7F0E916CC6A68E3D3EB6255CA95451A6B9EAB5204ECBE79C7D12 |
| shieldup | 23AD7AD164497F3FF363C452E2E4C527B06FC6C1AE2E71CE9C9AD9388FFC6228 |
| more_power | 05BEEDCD087F5D0F939F8D08747B08E45126B11A948533BEA8A4357D263E3E99 |
| i_have_a_machine_gun | B57A490A9FFCAAF901D881FF762D221E8557E284236472F03EB52FBB1B8DA238 |
| sexy | F36FB358094043263369C8EA1D92E6069227CFA3E756FDDC998BC56BFF79802A |
| yahoo | 5FDF472DA931445FFDA86DB6B12337E95D36E650BA60A69B72947F81D8F17EC7 |
| nice | F88BFCB8317CD558B90665BAA4144949976AB1EF9A4BC49B2FE9F1DF09E2501E |
| watch_me_roll | 692DF74430F22B90F9F8FA2E6EC3D3162EF4FED256C3867D3AAE1FE352833B50 |
| partys_over | C827E327D4638B99F53997F7273F20CFDEFE342F120DA07CA511BF656993B28A |

## Permission and preserved evidence

Tool: Robot Text-To-WAV by 2nd Law Games.
[Official tool page](https://2ndlawgames.itch.io/text-to-wav), checked 2026-09-16,
identifies eSpeak NG backend and states: "Generated files may be used for personal
or commercial projects". This output permission is the acceptance basis for game
incorporation. It is NOT inferred solely from an open-source software license.
[eSpeak NG upstream](https://github.com/espeak-ng/espeak-ng) declares GNU GPL v3.0 or
later for its software. Exact bundled version, voice and slider settings are unknown.
No separately acquired model/data package was introduced. No claim of WAV ownership
transfer, standalone resale rights, sublicensing or extra grant beyond the statement.

Metal preserved `assets/sound/voice/Licensecrap_screenshot.png`, visually checked
against the official page, and `assets/sound/voice/Licence.md` (now annotated with
the actual provenance distinction). Neither tool is integrated into the runtime or
shipped with the game. Only approved resulting WAVs are production voice content.
No mandatory output attribution is stated in the cited section; acknowledgement
in CREDITS.md and player-facing credits is voluntary. SAM is still the fictional
character; historical SAM generator experiments are preserved as history.

## Shipping set and conservative REVIEW

EXPECTED active clips: 19. PRESENT active clips: 19. MISSING: 0.
STALE old-SAM shipping WAVs: 0. Runtime reference paths changed: 0.
Repository voice folder contains 36 WAVs: active 19 plus 17 unreferenced changed
files whose final provenance/retention is not independently assigned here.

Retain REVIEW, explicitly shipping-excluded: alert3x, die_geometric_bastard, die,
dont_drink_my_beer, enemy_wave, incomming_weave, lights_out, not_yet,
ohno_game_is_over, ouch, seek_and_destroy, seeya, shield_low, system_initializating,
this_war_is_over, wiplash, you_are_the_last_warp_raider (WAVs and sidecars).
`a_big_mf_incomming.wav` was already deleted by Metal; its remaining `.import` is
retained REVIEW/shipping-excluded. Automated approval rejected deleting that sidecar;
the safe alternative is preservation, not bypass or a broader cleanup request.

Retain REVIEW/shipping-excluded: `assets/sound/voice_test/`, `voice_test_male/`,
`tools/` (two procedural scripts, usage notes and duplicate test samples).
Earlier `build/owned_voice_candidates/` is already excluded and was NEVER adopted.
No procedural synth was run in this final cut. No unrelated assets were deleted.

Both existing presets receive only voice-chain exclusion additions for these REVIEW
paths. Engine version, template handling, platform options, output paths and runtime
behavior are unchanged. No export/build/package was generated or inspected in this
cut; packaging must later confirm the filters in the final Windows release.

Byte-identity scan across assets/tools/build WAVs against every historical SAM WAV
blob in HEAD found zero matches. This confirms old files are absent from the checked
filesystem, not that old Git history or ignored engine caches were erased. Do not
copy old Git history blindly into a fresh public repository; final package uses
current resource imports. No runtime SAM/eSpeak/TTS module was introduced.

## Validation and limits

- Godot 4.7.2 headless editor import: WAV imports completed; restricted-run certificate
  and editor-settings-write errors were environment diagnostics, not missing WAVs.
- Corrected temporary probe: 19/19 imported AudioStreamWAV loads, positive durations
  and play-start checks PASS; real high_score_credits.tscn instantiate/content check
  PASS, exit 0 without engine errors on the authorized run. An initial probe wrongly
  instantiated the credits script without its scene and produced missing-node errors;
  corrected to the actual scene, with no product code fix.
- Active sweep: 47 scripts executed, 46 PASS / 1 FAIL. Seven known obsolete lab suites
  were excluded. Voice/audio flow, player/Hero Moments, credits, stage integration and
  release-flow tests passed. Existing test harness teardown diagnostics may remain.
- FAIL: test_fortress_encounter_presentation.gd:414, invalid-timeline fallback expects
  current_travel_speed ~= base_travel_speed after 1 second: observed 86.85 vs 60.02.
  The current speed easing restarts when the moving legacy target changes. This is
  outside voice replacement, on source already dirty before the cut; no voice playback
  occurs in that assertion. Not repaired or assertions weakened. No claim that the
  entire active suite is green. Assess this finding separately before publication.
- Authorized production source boot: Forward+ D3D12 / RTX 3070, 120 frames, exit 0
  without engine errors. This is not a full gameplay/audio or packaged-build test.
- Original Top 10 save backed up/restored with identical hash (SAVE_RESTORED=True).
- Temporary voice probe removed after checks. No active test file modified.

## Files changed/removed and Git handoff

Changed this closure: CREDITS.md, README.md, src/high_score_credits.gd (text only),
assets/sound/voice/Licence.md, docs/ART_AUDIO_DIRECTION.md (source clarification),
docs/SAM_VOICE_REPLACEMENT_INVENTORY.md (archive banner), docs/RELEASE_ASSET_LICENSE_AUDIT.md,
docs/FINAL_PROJECT_CLOSURE.md, docs/CURRENT_STATE.md, export_presets.cfg (scoped voice
exclusions); added this report. Natural Godot import also created screenshot import
metadata. The 36 replaced WAVs/deleted old WAV and extensive earlier code/lab changes
belong to Metal's dirty baseline, not agent regeneration or deletion in this cut.
Removed by this cut: only temporary test_voice_closure_probe.gd.
Old active SAM content was overwritten by Metal's supplied WAVs at the same paths;
no approved WAV or uncertain user leftover was removed by the agent.

Git snapshot before adding this report: 148 deleted, 54 modified, 20 untracked
porcelain entries (directory entries count as one). Report adds one untracked entry.
Index/publication actions: NONE. Do not attribute this dirty baseline to the voice
closure; Metal owns commits and publication.

## Final operational state

SAM_LICENSE_BLOCKER: RESOLVED. VOICE / SAM PROVENANCE BLOCKER: CLOSED.
WINDOWS EXPORT VALIDATION BLOCKER: CLOSED — Metal's accepted packaged playthrough.
Voice mix manual validation: PASS. Runtime release blockers: NONE.
Overall public-source decision: FINAL_PUBLICATION_GATE.md.
Unrelated invalid-timeline regression finding is reported, not silently fixed or
declared harmless. No additional feature cut is scheduled.
Former Windows/mix gate: completed and accepted by Metal in the final packaged
playthrough. RELEASE READY; remaining release blockers NONE. No new development.
No Windows export work, feature changes, commits, publication or release creation.
CURRENT_STATE_UPDATE: UPDATED.
