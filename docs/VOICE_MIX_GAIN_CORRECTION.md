# Final voice mix gain correction

2026-09-16. VOICE MIX MANUAL VALIDATION: PASS — Metal accepted the packaged Windows mix.
Windows packaged playthrough/export validation: PASS. Previous listening instructions
below are historical handoff, not an open gate. Publication status: FINAL_PUBLICATION_GATE.md.
DEVELOPMENT CLOSED / FEATURES FROZEN / NEXT CUT NONE.

## Architecture and minimum centralized control

No dedicated voice bus previously existed. Narrative calls use GreyboxArena's
HeroAudioPlayer (-2 dB, Master); player confirmations/random barks use SAMPlayer
(0 dB, Master). Fortress's RayFanSfxPlayer (0 dB, Master) shares two voices with
RAY-FAN feedback and the final explosion. A Master gain change would affect all
audio; raising the shared Fortress player would also raise unrelated effects.

Metal authorized a limited exception for routing the two Fortress voice calls
through the same centralized control, preserving effects/triggers/timing/assets.
The new `default_bus_layout.tres`, automatically loaded by Godot, contains unchanged
Master at 0 dB and Voice at +5 dB sending to Master. No effects, compressors,
limiters, ducking, autoload, dynamic audio manager or generation dependency.

HeroAudioPlayer and SAMPlayer now send to Voice without changing their player gains.
Fortress Party's Over and Warning select Voice before playback. Both existing
RAY-FAN feedback branches and the final explosion select Master before playback,
so reusing the shared node never carries the voice gain into those effects.
Only four bus-selection lines were added to Fortress; no other Fortress edit.

| Path | Old effective gain | New effective gain | Increase |
| --- | ---: | ---: | ---: |
| HeroAudioPlayer narrative voices | -2 dB | +3 dB | +5 dB |
| SAMPlayer confirmations/roll barks | 0 dB | +5 dB | +5 dB |
| Fortress Party's Over / Warning | 0 dB | +5 dB | +5 dB |
| Shared Fortress effects | 0 dB | 0 dB | 0 dB |

The single adjustment point for any authorized follow-up is Voice bus volume_db.
Music/player SFX/weapon players keep their prior routing and gain. No WAV/import
configuration, clip reference, pitch, trigger, timer or gameplay behavior changed.

## Approved asset integrity and coverage

The 19 approved SHA256 entries in VOICE_ASSET_CLOSURE.md matched before and after
implementation. TOTAL 19 / UNCHANGED 19 / CHANGED 0 / MISSING 0.
MODIFIED APPROVED WAVS: 0. The original approved manifest remains the authority;
no replacement hashes or provenance/credits changes.

All 19 unique production paths still resolve. Ten GreyboxArena preloads route via
HeroAudioPlayer; nine player preload/roll entries via SAMPlayer, including shared
Oh Yeah; two Fortress preloads via the explicitly routed shared node. The union is
19 clips, not 21 distinct assets. These existing routes and resource references
were not renamed or rewritten. Asset-inherent durations are unchanged by this cut.

## Validation

- test_voice_mix_gain.gd: PASS, exit 0. Verifies default bus presence/+5 dB/send/no
  effects, Master 0 dB, real narrative/player routing and retained node gains,
  both Fortress voice calls, both RAY-FAN feedback paths returning to Master, and
  final explosion returning to Master after a voice. Final authorized run clean.
- test_audio_flow.gd: PASS, exit 0.
- test_hero_moment_3_fortress_intro.gd: PASS, exit 0.
- test_fortress_climax_ending.gd: PASS, exit 0.
- test_fortress_rayfan_integration.gd: PASS, exit 0.
- test_rayfan_playtest.gd: PASS, exit 0.
- Production startup: Godot 4.7.2 Forward+ D3D12 / RTX 3070, 120 frames, exit 0;
  authorized run contains no missing-resource/import/script errors.
- Restricted checks emitted known local log/certificate permission diagnostics.
  An initial version of the new test used a nonexistent RayFan enum name; corrected
  the test to the actual OFF feedback path, without a production workaround.
- Historical lab tests and NON_BLOCKING_TEST_ISSUE Fortress timing test were not
  revived, modified or used to broaden this gain correction.

## Changes and handoff

Added: default_bus_layout.tres, test_voice_mix_gain.gd, this report.
Modified: src/player_ship.gd (voice bus assignment), src/greybox_arena.tscn (voice
bus assignment), src/fortress_stage.gd (four scoped bus assignments),
docs/CURRENT_STATE.md (manual mix gate). No existing files deleted; no commit,
staging, publication, export or new release. Preserve all existing dirty baseline.
Provenance/credits and approved WAV bytes remain unchanged.

Completed manual validation checklist (accepted by Metal in packaged Windows):
combat confirmations/roll barks; Hero Moment narrative calls; Fortress entry
Party's Over and Stabilizer Warning; RAY-FAN feedback and final explosion still at
their previous level. Check intelligibility, excessive level/distortion and overlap.
Automated tests prove routing/gain, NOT perceptual audibility or mix headroom;
the subsequent manual acceptance closes this distinction. RELEASE READY, blockers NONE.
If +5 dB is insufficient/excessive, adjust only the same Voice bus gain in an
authorized follow-up. Do not process the WAVs or rebalance unrelated audio.

VOICE PROVENANCE: CLOSED. VOICE ASSET INTEGRITY: PASS.
VOICE MIX CORRECTION: PASS — manual packaged-build acceptance by Metal.
CURRENT_STATE_UPDATE: UPDATED. No new production cut scheduled.
