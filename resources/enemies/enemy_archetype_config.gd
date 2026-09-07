class_name EnemyArchetypeConfig
extends Resource

## Display name of the archetype for debugging and Inspector clarity.
@export var archetype_name: String = "Enemy"

@export_group("Core Combat")
## Maximum damage points the enemy can sustain before destruction.
@export_range(1, 20, 1)
var max_hp: int = 3

## Whether this enemy archetype can fire hostile projectiles.
@export
var can_shoot: bool = true

## Minimum delay in seconds between hostile projectile shots.
@export_range(0.1, 10.0, 0.05, "suffix:s")
var fire_interval_min: float = 1.1

## Maximum delay in seconds between hostile projectile shots.
@export_range(0.1, 10.0, 0.05, "suffix:s")
var fire_interval_max: float = 1.9

## Speed of fired hostile projectiles in units per second.
@export_range(10.0, 100.0, 1.0, "suffix:units/s")
var bullet_speed: float = 36.0

@export_group("Movement & Kinematics")
## Speed in world units per second while following an authored transient Path3D route.
@export_range(10.0, 100.0, 1.0, "suffix:units/s")
var path_speed: float = 38.0

## Speed in world units per second during a committed high-speed dive or intercept pass.
@export_range(20.0, 120.0, 1.0, "suffix:units/s")
var commit_speed: float = 58.0

## Speed in world units per second along Z axis during ingress from far spawn to combat depth.
@export_range(10.0, 80.0, 1.0, "suffix:units/s")
var transit_speed_z: float = 28.0

## Base oscillation or orbital frequency multiplier for parametric maneuvers.
@export_range(0.1, 5.0, 0.05, "suffix:x")
var movement_frequency: float = 1.4

@export_group("Persistent Repositioning")
## Time in seconds spent in combat at one anchor before initiating a continuous reposition.
@export_range(2.0, 30.0, 0.5, "suffix:s")
var reposition_interval: float = 8.0

## Lateral (X/Y) speed in units per second when smoothly repositioning to a new combat anchor.
@export_range(5.0, 50.0, 1.0, "suffix:units/s")
var reposition_speed_lateral: float = 15.0

## Depth (Z) speed in units per second when smoothly repositioning to a new combat anchor.
@export_range(5.0, 60.0, 1.0, "suffix:units/s")
var reposition_speed_depth: float = 24.0

@export_group("Depth Pursuit")
## Maximum forward distance in world units the craft advances toward the player during depth pursuit.
@export_range(0.0, 25.0, 0.5, "suffix:units")
var pursuit_depth_range: float = 12.0

## Duration in seconds of a complete forward-and-back depth pursuit cycle.
@export_range(2.0, 20.0, 0.5, "suffix:s")
var pursuit_cycle_duration: float = 7.0
