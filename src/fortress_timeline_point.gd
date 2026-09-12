extends Resource
class_name FortressTimelinePoint

# ==============================================================================
# CUT 0Y — AUTHORED MUSIC TIMELINE FOUNDATION
# ==============================================================================
# One authored point on the Fortress music timeline. FortressStage exports
# exactly 20 of these (point_01..point_20, CUT 0Z.1) as its Inspector
# authoring surface.
#
# Segment semantics: this point's discrete fields (structure_intensity,
# papilla) describe the SEGMENT that begins at this point's time_sec and lasts
# until the next point's time_sec (or forever, for point 20). Continuous
# fields (travel_speed, curve_amount, twist_amount) are smoothly interpolated
# between this point and the next one — see FortressStage._evaluate_timeline().
#
# time_sec is NEVER computed automatically: Metal enters it by ear, listening
# to the song. Do not evenly space, quantize to beats, or derive from BPM.
# ==============================================================================

enum StructureIntensity {
	NONE = 0,   # suppress structural spawning entirely for this segment
	LOW = 1,    # less frequent than the validated baseline
	NORMAL = 2, # the validated CUT 0U/0X baseline, unchanged
	HIGH = 3,   # more frequent than the validated baseline
}

## Exact song timestamp (seconds) this point represents. Enter by ear —
## decimal precision is expected and required (e.g. 47.3). Points must be
## authored in non-decreasing time_sec order across point_01..point_20.
@export var time_sec: float = 0.0

## Desired perceptual tunnel travel speed at this point (u/s). Shader/world
## presentation only — never touches physical structure/enemy/projectile speeds.
@export var travel_speed: float = 120.0

## Signed continuous curve amount at this point. Validated shader range is
## approximately -0.45 (LEFT) .. +0.45 (RIGHT); 0.0 = straight.
@export_range(-1.0, 1.0, 0.01, "or_greater", "or_less") var curve_amount: float = 0.0

## Continuous twist amount at this point. 0.0 = none, ~0.06 = moderate
## playable twist, ~1.6 = strong/PAPILLA territory.
@export_range(0.0, 2.0, 0.01, "or_greater") var twist_amount: float = 0.0

## Structural pressure requested for the segment beginning at this point.
@export var structure_intensity: StructureIntensity = StructureIntensity.NORMAL

## Authored discrete PAPILLA spectacle request for the segment beginning at
## this point. OFF by default. Exposed for authoring/testing only in this cut —
## no mechanical/visual effect is wired to it yet (see CUT 0Y scope notes).
@export var papilla: bool = false
