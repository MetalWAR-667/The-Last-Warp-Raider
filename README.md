# The Last Warp Raider

A small front-facing arcade/shmup made for Warp Arcade Jam 2026.
Move the ship, aim independently into depth, shoot and dodge: effective damage
without taking hits charges POWER I–III. Three stages with four waves each lead
through authored transitions to the Fortress Run and its Stabilizer/Core ending.
Includes a tutorial, pause, failure/victory flow and a local Top 10/credits screen.

Godot 4.7.2 stable, Forward+; Windows desktop is the release target. Visuals use
simple 3D geometry, procedural shaders, glow and particles, with authored story
and ending images. The Fortress hull is raymarched with an analytic curved local
frame. Its optional second-arc experiment is debug-only, not normal gameplay.

## Controls

- WASD / arrow keys: move.
- Mouse: aim; left mouse / Space: fire.
- Shift / Q / E: barrel roll / emergency evasion.
- Right mouse: transfer POWER to a depleted shield when above POWER I.
- V: cycle RAY-FAN vision when available.
- Escape: pause; follow the on-screen instructions in menus/results.

## Run and build

Open `project.godot` in Godot 4.7.2 and run the project. Startup is
`src/greybox_arena.tscn`, not a development lab. Debug starts OFF; F11 deliberately
enables developer shortcuts. In Fortress, G toggles the experimental second arc.

Install matching 4.7.2 Windows export templates and export **Windows Desktop** in
release mode (x86_64, embedded PCK). Include `GODOT_LICENSE.txt` and `CREDITS.md`
beside the executable in the release ZIP. The Web preset is retained development
configuration, not a validated release: Forward+ desktop delivery is authoritative.

## Release status

Development is CLOSED and features are FROZEN. NEXT CUT: NONE.
Metal reports the final packaged Windows playthrough and corrected voice mix PASS.
The Windows export-validation and SAM provenance blockers are CLOSED; all 19
approved production voice hashes remain valid. The known Fortress timing test issue
is NON_BLOCKING_TEST_ISSUE, not a gameplay release blocker.
The public-source publication decision and exact include/exclude inventory are in
[publication gate](docs/FINAL_PUBLICATION_GATE.md). No new development is scheduled.

## Credits and permissions

See [credits](CREDITS.md) and the [asset/provenance audit](docs/RELEASE_ASSET_LICENSE_AUDIT.md).
This is a free, non-commercial jam release. No blanket open-source license is
declared for the game; do not assume its code and all assets share Godot's MIT license.
Historical development records are retained as history, not an active backlog.
