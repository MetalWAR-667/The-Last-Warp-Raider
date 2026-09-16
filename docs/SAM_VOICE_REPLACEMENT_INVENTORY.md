# SAM voice replacement — pre-change inventory

ARCHIVED: pre-replacement findings and rejected procedural candidates only.
Final assets and closure are documented in `VOICE_ASSET_CLOSURE.md`; none of the
procedural candidates were adopted. Status statements below are historical.

2026-09-16. Production unchanged: no runtime WAV, reference, credit or release status changed.
SAM_LICENSE_BLOCKER: UNRESOLVED. CURRENT_STATE_UPDATE: NOT_REQUIRED.

## Authority and limits

The current asset audit attributes `assets/sound/voice/*.wav` to SAM, together with
Metal's confirmed discordier SAM tool provenance. This is group-level provenance,
not embedded per-file metadata. No other robotic/synthetic asset is classified as
SAM merely because of its sound. Music, project-synthesized FX and Pixabay UI sounds
are outside this replacement set. No SAM generator/runtime dependency was found.

37 voice WAVs exist. Static source/scene/resource references identify 19 production
files and 18 unreferenced candidates. All original files remain intact.
Durations below were read from WAV headers with the existing local FFmpeg; rounded
to 0.01 seconds. Metal subsequently confirmed that the spoken words are the file
titles (2026-09-16). The text expansions below use that confirmation; warning3x is
rendered as three Warning calls. This is not an independent auditory transcription.

## Production inventory

Every filename below is under `assets/sound/voice/`.
G = src/greybox_arena.gd; P = src/player_ship.gd; F = src/fortress_stage.gd.

| WAV | Original seconds | Confirmed title-derived text | Reference |
| --- | ---: | --- | --- |
| enemy_forces_approaching.wav | 2.67 | Enemy forces approaching | G:293; greybox_arena.tscn:9 |
| sector_clear.wav | 1.07 | Sector clear | G:294 |
| warning3x.wav | 1.99 | Warning. Warning. Warning. | G:295; F:65 |
| give_back_my_beer.wav | 1.97 | Give back my beer | G:298 |
| where_is_my_beer.wav | 3.20 | Where is my beer? | G:299 |
| heres_sam.wav | 1.29 | Here's SAM | G:300 |
| these_lights_are_killing_me.wav | 3.17 | These lights are killing me | G:303 |
| oh_yeah.wav | 1.45 | Oh yeah | G:304; P:43 |
| tracking_device_activated.wav | 2.84 | Tracking device activated | G:311 |
| music_in.wav | 3.00 | Music in | G:312 |
| kill_more.wav | 0.86 | Kill more | P:34 |
| shieldup.wav | 1.06 | Shield up | P:35 |
| more_power.wav | 1.32 | More power | P:36 |
| i_have_a_machine_gun.wav | 3.60 | I have a machine gun | P:37 |
| sexy.wav | 0.87 | Sexy | P:40 |
| yahoo.wav | 0.85 | Yahoo | P:41 |
| nice.wav | 0.83 | Nice | P:42 |
| watch_me_roll.wav | 1.31 | Watch me roll | P:44 |
| partys_over.wav | 3.52 | Party's over | F:402 |

Existing behavior: G routes narrative/combat calls through its existing voice player;
P routes shield/power/action confirmations and random roll barks through its bark
player; F reuses its existing rayfan_sfx_player for warning and the intro stinger.
The Hero Moment lights line and two Fortress-intro panel holds derive duration from
`get_length()` (G:2484,3097,3098). Asset-side duration preservation matters: changing
the audio's duration can change those existing holds even without changing scripts.
No routing/bus/volume/trigger change is proposed. Same-path WAV replacement would
preserve source references and import UID/settings.

## Unreferenced voice inventory

Proposed text is not needed for regeneration: these files are removal candidates,
not invitations to add dialogue. Once replacements are validated and group provenance
is confirmed, remove their WAVs and matching `.import` sidecars from the release tree.

| WAV | Original seconds |
| --- | ---: |
| a_big_mf_incomming.wav | 2.16 |
| alert3x.wav | 2.25 |
| die_geometric_bastard.wav | 2.70 |
| die.wav | 1.22 |
| dont_drink_my_beer.wav | 2.66 |
| enemy_wave.wav | 1.17 |
| incomming_weave.wav | 1.29 |
| lights_out.wav | 2.90 |
| not_yet.wav | 1.23 |
| ohno_game_is_over.wav | 2.01 |
| ouch.wav | 0.34 |
| seek_and_destroy.wav | 1.36 |
| seeya.wav | 0.52 |
| shield_low.wav | 1.02 |
| system_initializating.wav | 2.85 |
| this_war_is_over.wav | 2.65 |
| wiplash.wav | 1.43 |
| you_are_the_last_warp_raider.wav | 2.42 |

## Mentions requiring reconciliation after successful replacement

- CREDITS.md: SAM generator contribution and output-rights caveat.
- src/high_score_credits.gd: humorous VOICE OF SAM/SAM and serious SAM-JS tool credit.
  SAM is also the game's character; retain character references, remove obsolete
  generator attribution, and identify the real replacement contribution.
- docs/RELEASE_ASSET_LICENSE_AUDIT.md: current authority reconciliation and blocker.
- docs/CURRENT_STATE.md, README.md, docs/FINAL_PROJECT_CLOSURE.md: current release gate.
- docs/ART_AUDIO_DIRECTION.md: distinguish historical SAM-style direction from the
  final generic synthetic voice. Do not rewrite historical development records.

## Replacement assessment

The existing project FX generator produces effects, not intelligible spoken dialogue.
Reusing it unchanged cannot satisfy this cut. A bespoke offline formant renderer was
authored for exactly the 19 confirmed phrases. Its intelligibility is unverified;
it must not be presented as a validated production replacement.

eSpeak's published GPLv3 software license and description of formant synthesis were
checked separately. The GPL output clause alone is not treated as an unconditional,
product-specific WAV redistribution grant under this cut's strict acceptance rule.
No eSpeak engine/voice was downloaded, adopted or bundled.
Evidence: https://espeak.sourceforge.net/license.html and
https://espeak.sourceforge.net/ . No conclusion that eSpeak audio is prohibited.

Azure paid-tier TTS has explicit output-use provisions in Microsoft's Product Terms,
but needs a paid resource/account and is not available as a configured generation
tool here. No subscription, paid call or account change is authorized by inference.
Evidence: https://www.microsoft.com/licensing/terms/en-US/productoffering/MicrosoftAzure/EAEAS
 . No service or voice model adopted.

Metal recording the 19 lines himself is another fully owned input route, if these
procedural candidates do not pass the listening gate. No recordings were supplied.

## Generated candidates — not yet adopted

19 WAVs were generated under `build/owned_voice_candidates/`, with exactly the
production filenames in the table. This directory is already ignored/export-excluded.
Originals remain untouched; candidates do not replace any production resource yet.

Tool: bespoke Python standard-library offline renderer, authored in this cut; no TTS
package, service, model, third-party phoneme database, human recording or SAM code.
Voice: hand-authored English pronunciations and approximate acoustic parameters.
Output-rights basis: new procedural project audio from analytic oscillators/noise/
filters and Metal's confirmed dialogue; no third-party speech content incorporated.
This is NOT an inference from an open-source engine/model license. No third-party
voice/model/data license applies and no external voice attribution is required.
Python is local tooling only; its implementation is not bundled in the output/game.
Generation environment: Python 3.14.6. Temporary renderer SHA256:
`4D6526DC6D06C46DA35D5EFE04F0C47C519917560C9491CB585D16C725DB3B29`.

Method: 128 Hz analytic glottal excitation; three two-pole formant resonators with
hand-authored targets; deterministic noise for consonants, stop closures/releases,
35 ms formant transitions and 9 ms edge envelopes. Weighted phoneme timing fits each
original's exact frame count. Outputs are PCM16 mono, 22050 Hz. Original audio is read
only for duration and RMS targets, never copied, mixed, transformed or used as a sample.
Gain aims at original RMS and is limited to 0.92 peak to avoid clipping; some candidates
are quieter, so Metal must evaluate audibility against the unchanged mix. No gameplay
timer, bus or player volume was changed. The temporary generator is removed after
candidate production; only rendered audio and this provenance record remain.

Validation: all 19 headers readable; same sample rate/frame count as originals;
PCM16 mono; all candidate SHA256 hashes differ from their originals. All 37 original
WAVs remain present. This is structural validation, NOT speech intelligibility/playback
or production flow validation. No credit/permission closure is claimed yet.

## Next required input and validation boundary

Literal dialogue confirmation is received. Metal must listen to the procedural
candidates for intelligibility and adequate audibility before production replacement.
If acceptable, replace the 19 same-path WAVs, remove the 18 obsolete originals and
their sidecars, reconcile current credits/provenance, run relevant active tests and
verify the final release asset set. Until that gate, originals and both release gates
remain unchanged. A fully owned recording fallback requires Metal's recordings.
No post-replacement tests have run because no replacement has occurred. The preceding
47-test PASS is historical baseline validation, not validation of this incomplete cut.
No stale lab suite was resurrected. Windows templates/engine/export presets are untouched.
