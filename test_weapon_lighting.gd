extends SceneTree

# ==============================================================================
# RELEASE POLISH CUT 4 -- SHARED SAM WEAPON LIGHTING
# ==============================================================================
# The single existing PlayerShip.fire() authority triggers a short, local,
# range-limited OmniLight3D pulse at the active cannon muzzle. Verifies the
# effect fires, decays/disables, never duplicates the fire event, never
# mutates gameplay state, and works on both hosts (shared PlayerShip).

func _new_arena() -> Node:
	var arena_scene = load("res://src/greybox_arena.tscn")
	var arena = arena_scene.instantiate()
	arena.intro_enabled = false
	arena.main_menu_enabled = false
	arena.story_intro_enabled = false
	root.add_child(arena)
	return arena

func _new_fortress() -> Node:
	var scene_res = load("res://src/fortress_stage.tscn")
	var scene = scene_res.instantiate()
	root.add_child(scene)
	return scene

func _fail(msg: String) -> void:
	push_error("[TEST FAIL] %s" % msg)
	quit(1)

func _laser_count(node: Node) -> int:
	var count := 0
	for child in node.get_children():
		if child is PlayerLaser:
			count += 1
	return count

func _init() -> void:
	print("[TEST] Initializing shared weapon-lighting test...")

	# ==========================================================================
	# PART A: GREYBOXARENA (STAGE 1/2/3)
	# ==========================================================================
	var arena = _new_arena()
	await process_frame
	await process_frame
	var p = arena.player
	if not p:
		_fail("PlayerShip missing in GreyboxArena")
		return

	print("\n--- TEST 1: LIGHT EXISTS AND IS OFF BEFORE FIRING ---")
	if not p.weapon_light:
		_fail("PlayerShip.weapon_light authority missing")
		return
	if p.weapon_light.visible or p.weapon_light_energy > 0.0:
		_fail("Weapon light should be off while idle")
		return
	if p.weapon_light.get_parent() != p:
		_fail("Weapon light should be attached to the player (local, not scene-wide)")
		return
	print("[TEST PASS] Weapon light exists on the player and is off while idle.")

	print("\n--- TEST 2: FIRING TRIGGERS THE LOCAL LIGHT PULSE ---")
	var power_before = p.power_level
	var hull_before = p.current_hull
	var shield_before = p.is_shield_active
	var lasers_before = _laser_count(arena)
	p.fire()
	if not p.weapon_light.visible or p.weapon_light_energy <= 0.0:
		_fail("Firing should light the weapon flash")
		return
	if not p.weapon_light.light_energy > 0.0:
		_fail("Firing should raise the light energy")
		return
	print("[TEST PASS] Firing raises the local weapon light.")

	print("\n--- TEST 3: NO DUPLICATE FIRE EVENT + NO GAMEPLAY MUTATION ---")
	if _laser_count(arena) != lasers_before + 1:
		_fail("Expected exactly one projectile per fire() (before=%d after=%d)" % [lasers_before, _laser_count(arena)])
		return
	if p.power_level != power_before or p.current_hull != hull_before or p.is_shield_active != shield_before:
		_fail("Weapon lighting must not mutate gameplay state")
		return
	print("[TEST PASS] Exactly one projectile; power/hull/shield unchanged.")

	print("\n--- TEST 4: LIGHT DECAYS AND DISABLES ---")
	var e0 = p.weapon_light_energy
	p._handle_weapon_light(0.02)
	if p.weapon_light_energy >= e0:
		_fail("Light energy should decay over time")
		return
	p._handle_weapon_light(10.0)
	if p.weapon_light_energy != 0.0 or p.weapon_light.visible:
		_fail("Light should fully disable after decay")
		return
	print("[TEST PASS] Weapon light decays and disables cleanly.")

	# ==========================================================================
	# PART B: FORTRESS (SHARED PlayerShip)
	# ==========================================================================
	print("\n--- TEST 5: SAME EFFECT IN FORTRESS ---")
	var fortress = _new_fortress()
	await process_frame
	await process_frame
	var fp = fortress.player
	if not fp or not fp.weapon_light:
		_fail("Fortress PlayerShip should carry the same weapon-light authority")
		return
	var f_lasers_before = _laser_count(fortress)
	fp.fire()
	if not fp.weapon_light.visible or fp.weapon_light_energy <= 0.0:
		_fail("Fortress firing should light the weapon flash")
		return
	if _laser_count(fortress) != f_lasers_before + 1:
		_fail("Fortress fire event duplicated/missing (before=%d after=%d)" % [f_lasers_before, _laser_count(fortress)])
		return
	fp._handle_weapon_light(10.0)
	if fp.weapon_light_energy != 0.0 or fp.weapon_light.visible:
		_fail("Fortress weapon light should decay/disable")
		return
	print("[TEST PASS] Fortress uses the same shared weapon-light effect.")

	print("\n========================================================")
	print("ALL SHARED WEAPON LIGHTING TESTS PASSED CLEANLY.")
	print("========================================================")
	quit(0)
