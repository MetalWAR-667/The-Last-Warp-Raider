extends SceneTree

# ==============================================================================
# AUTOMATED VALIDATION TEST: CUT 4 — FORTRESS CORE / SINGLE STABILIZER /
# FINAL-SEQUENCE GATE
# ==============================================================================
# Covers: the music-clock-driven Core entry threshold (one-way, fires once),
# normal structure/aerial spawn pressure stopping on entry, exactly one
# Stabilizer spawning and being recognized by the EXISTING reticle/targeting
# system (no duck-typed shortcut -- it is a real GreyboxTarget subclass, same
# pattern as the existing FortressTurret), damage via the EXISTING player-fire
# contract (take_hit), a guarded one-shot destruction path, the CORE_CRITICAL
# reaction + explicit fortress_core_critical handoff signal, music never
# restarting/seeking during the normal flow, and the debug Core-jump shortcut
# reusing the exact production path. Automated coverage proves state/timing/
# ordering only -- see the deliverable report for the mandatory manual visual
# verification of the Core/Stabilizer's actual readability.

const FortressStage = preload("res://src/fortress_stage.gd")
const FortressCoreStabilizer = preload("res://src/fortress_core_stabilizer.gd")

func _fail(msg: String) -> void:
	push_error("[TEST FAIL] %s" % msg)
	quit(1)

func _new_fortress() -> Node:
	var scene_res = load("res://src/fortress_stage.tscn")
	var scene = scene_res.instantiate()
	root.add_child(scene)
	return scene

func _init() -> void:
	print("[TEST] Initializing Cut 4 Fortress Core / Stabilizer Test...")

	var scene = _new_fortress()
	await process_frame
	await process_frame

	# --------------------------------------------------------------------------
	# 1. Before threshold: normal FORTRESS_RUN phase, no Core/Stabilizer.
	# --------------------------------------------------------------------------
	print("\n--- TEST 1: NORMAL FORTRESS_RUN BEFORE CORE ENTRY ---")
	if scene.final_phase != scene.FortressFinalPhase.FORTRESS_RUN:
		_fail("Fortress should start in FORTRESS_RUN, got %s!" % scene.final_phase)
		return
	if scene.core_node != null or scene.stabilizer != null:
		_fail("Core/Stabilizer should not exist before the entry threshold!")
		return
	print("[TEST PASS] Fortress starts in FORTRESS_RUN with no Core/Stabilizer.")

	# --------------------------------------------------------------------------
	# 2. Core entry threshold: music-clock driven, robust >= check, fires once.
	# --------------------------------------------------------------------------
	print("\n--- TEST 2: CORE ENTRY THRESHOLD (MUSIC-CLOCK DRIVEN, FIRES ONCE) ---")
	var music_stream_before = scene.music_player.stream
	scene.music_player.seek(scene.CORE_ENTRY_TIME_SEC + 0.3) # past threshold, not frame-perfect equality
	scene._process(0.02)
	if scene.final_phase != scene.FortressFinalPhase.CORE_REVEAL:
		_fail("Crossing CORE_ENTRY_TIME_SEC should enter CORE_REVEAL, got %s!" % scene.final_phase)
		return
	if not scene.core_node or not is_instance_valid(scene.core_node):
		_fail("CORE_REVEAL should spawn a FortressCore node!" )
		return
	var core_ref = scene.core_node
	scene._process(0.02) # tick again while still past threshold -- must not re-enter/duplicate
	if scene.core_node != core_ref:
		_fail("Core entry re-fired on a second tick past threshold -- should be one-way/once!")
		return
	print("[TEST PASS] Core entry fires exactly once from the music-clock threshold, not frame-perfect equality.")

	# --------------------------------------------------------------------------
	# 3. Normal spawn pressure stops (structures + aerial), existing objects
	#    are not abruptly deleted (only new spawns are gated).
	# --------------------------------------------------------------------------
	print("\n--- TEST 3: NORMAL STRUCTURE/AERIAL SPAWNING STOPS AFTER CORE ENTRY ---")
	scene.structure_cooldown_timer = 0.0
	scene.aerial_cooldown_timer = 0.0
	# CUT 5 NOTE: kept comfortably inside CORE_REVEAL_DURATION (1.5s) -- CUT 5
	# added auto-advancing phases AFTER STABILIZER_ACTIVE, so a long, blunt
	# multi-second drive here (previously harmless, since STABILIZER_ACTIVE
	# used to just wait forever) would now cascade past the phases TEST 4
	# below still expects to observe. Cooldowns are already forced to 0
	# above, so a shorter repeated-tick window proves the gate holds just as
	# well without racing ahead of the state machine.
	for i in range(10):
		scene._process(0.05) # 0.5s of simulated delta, repeated ticks with cooldown already at 0
	if scene.structure_state != scene.TrackState.WAITING or scene.aerial_state != scene.TrackState.WAITING:
		_fail("No new structure/aerial encounter should spawn once Core entry has fired (structure=%s aerial=%s)!" % [scene.structure_state, scene.aerial_state])
		return
	print("[TEST PASS] Structure and aerial spawn cooldowns reached zero with no new encounter spawned -- normal pressure is stopped.")

	# --------------------------------------------------------------------------
	# 4. CORE_REVEAL -> STABILIZER_ACTIVE: exactly one Stabilizer.
	# --------------------------------------------------------------------------
	print("\n--- TEST 4: EXACTLY ONE STABILIZER BECOMES ACTIVE ---")
	var t = 0.0
	while scene.final_phase == scene.FortressFinalPhase.CORE_REVEAL and t < 5.0:
		scene._process(0.05)
		t += 0.05
	if scene.final_phase != scene.FortressFinalPhase.STABILIZER_ACTIVE:
		_fail("Should have reached STABILIZER_ACTIVE after the reveal window, got %s!" % scene.final_phase)
		return
	if not scene.stabilizer or not is_instance_valid(scene.stabilizer):
		_fail("STABILIZER_ACTIVE should have a valid stabilizer instance!")
		return
	var stabilizer_count = 0
	for child in scene.targets_root.get_children():
		if child is FortressCoreStabilizer:
			stabilizer_count += 1
	if stabilizer_count != 1:
		_fail("Expected exactly 1 FortressCoreStabilizer under targets_root, found %d!" % stabilizer_count)
		return
	scene._spawn_core_stabilizer() # defensive: calling again must not spawn a second one
	stabilizer_count = 0
	for child in scene.targets_root.get_children():
		if child is FortressCoreStabilizer:
			stabilizer_count += 1
	if stabilizer_count != 1:
		_fail("Calling _spawn_core_stabilizer() again should be a no-op, found %d instances!" % stabilizer_count)
		return
	print("[TEST PASS] Exactly one Stabilizer exists, and re-spawning is defensively guarded.")

	# --------------------------------------------------------------------------
	# 5. Existing reticle/targeting system recognizes the Stabilizer.
	# --------------------------------------------------------------------------
	print("\n--- TEST 5: EXISTING RETICLE/TARGETING RECOGNIZES THE STABILIZER ---")
	# The Stabilizer's collision shapes were added via manual _process() ticks
	# above (delta-driven, not real engine frames) -- the physics server only
	# commits newly added shapes on a real frame step, so let at least one
	# genuine frame pass before the raycast-based pick below (same reason
	# test_fortress_production_integration.gd awaits a frame after spawning
	# its own test turret before raycasting).
	await process_frame
	await process_frame
	var stabilizer_screen_pos = scene.camera.unproject_position(scene.stabilizer.global_position)
	scene.get_viewport().warp_mouse(stabilizer_screen_pos)
	scene._process_aiming_and_reticle(0.016)
	# Headless dummy-display quirk (same as test_fortress_production_integration.gd
	# TEST 2): get_viewport().get_mouse_position() is not reliably readable back
	# after warp_mouse() in this mode. Primary check is the full reticle
	# pipeline; if that didn't land, fall back to the same direct Layer 16
	# raycast that pipeline itself performs -- proving the Stabilizer really is
	# recognized by the existing targeting system rather than a pipeline-only
	# artifact.
	if scene.current_picked_target == scene.stabilizer:
		if not scene.picked_target_info_str.contains("STABILIZER"):
			_fail("Picked-target HUD string should read STABILIZER for readability, got '%s'!" % scene.picked_target_info_str)
			return
		print("[TEST PASS] Existing reticle/targeting pipeline recognizes the Stabilizer and labels it STABILIZER.")
	else:
		var origin = scene.camera.project_ray_origin(stabilizer_screen_pos)
		var dir = scene.camera.project_ray_normal(stabilizer_screen_pos)
		var space_state = scene.get_world_3d().direct_space_state
		var query = PhysicsRayQueryParameters3D.create(origin, origin + dir * 300.0, 16)
		query.collide_with_areas = true
		query.collide_with_bodies = false
		var hit = space_state.intersect_ray(query)
		if hit.is_empty():
			_fail("Layer 16 raycast failed to pick the Stabilizer's TargetArea!")
			return
		var collider = hit.get("collider")
		if not (collider is FortressCoreStabilizer or collider.get_parent() is FortressCoreStabilizer):
			_fail("Layer 16 raycast hit something other than the Stabilizer's TargetArea: %s!" % collider)
			return
		print("[TEST PASS] Layer 16 physics ray query (the same mechanism FortressStage's reticle uses) locks onto the Stabilizer's TargetArea.")

	# --------------------------------------------------------------------------
	# 6. Existing player-fire damage contract destroys it in very few hits;
	#    duplicate destruction is guarded.
	# --------------------------------------------------------------------------
	print("\n--- TEST 6: EXISTING FIRE DAMAGES IT, FEW HITS, DUPLICATE-GUARDED ---")
	var start_hp = scene.stabilizer.health
	if start_hp > 3:
		_fail("Stabilizer max HP (%d) should be very low (a competent player kills it in a few shots)!" % start_hp)
		return
	# NOTE: a GDScript lambda captures outer local vars BY VALUE, not by
	# reference -- a plain `var destroyed_count = 0` mutated inside the lambda
	# would silently modify a copy. Using a 1-element Array as a mutable box
	# (Arrays are reference types) is the correct way to count signal fires.
	var destroyed_count = [0]
	scene.fortress_core_critical.connect(func(): destroyed_count[0] += 1)
	var stab = scene.stabilizer
	for i in range(start_hp):
		stab.take_hit(1, 1) # POWER I damage, same as PlayerLaser.take_hit(damage, power_level)
	if scene.final_phase != scene.FortressFinalPhase.CORE_CRITICAL:
		_fail("Destroying the Stabilizer should reach CORE_CRITICAL, got %s!" % scene.final_phase)
		return
	if scene.stabilizer != null:
		_fail("FortressStage.stabilizer reference should be cleared once destroyed!")
		return
	stab.take_hit(1, 1) # extra hit on the (queued-free but not yet freed) instance must be a no-op
	if destroyed_count[0] != 1:
		_fail("fortress_core_critical should fire exactly once, fired %d times!" % destroyed_count[0])
		return
	print("[TEST PASS] %d hits destroyed the Stabilizer exactly once; an extra hit afterward is a no-op." % start_hp)

	# --------------------------------------------------------------------------
	# 7. CORE_CRITICAL reaction + explicit handoff.
	# --------------------------------------------------------------------------
	print("\n--- TEST 7: CORE_CRITICAL REACTION + EXPLICIT HANDOFF ---")
	if not core_ref.is_critical:
		_fail("Core should visibly enter its critical reaction once the Stabilizer is destroyed!")
		return
	print("[TEST PASS] Core enters its critical reaction; fortress_core_critical is the explicit, inspectable handoff for the next cut.")

	# --------------------------------------------------------------------------
	# 8. Music never stopped/restarted/seeked by the Core sequence itself.
	# --------------------------------------------------------------------------
	print("\n--- TEST 8: MUSIC CONTINUOUS THROUGHOUT (NO STOP/RESTART/SEEK) ---")
	if not scene.music_player.playing:
		_fail("Fortress music should still be playing after the full Core sequence!")
		return
	if scene.music_player.stream != music_stream_before:
		_fail("Fortress music stream identity changed -- should never be swapped/restarted!")
		return
	if scene.music_player.get_playback_position() < scene.CORE_ENTRY_TIME_SEC:
		_fail("Music position should have kept advancing forward, never reset!")
		return
	print("[TEST PASS] Music kept playing continuously on the same stream; the Core sequence never stopped/restarted/seeked it.")

	# --------------------------------------------------------------------------
	# 9. Direct debug Core jump ([C]) reuses the exact production path.
	# --------------------------------------------------------------------------
	print("\n--- TEST 9: DIRECT DEBUG CORE JUMP ([C]) REUSES THE PRODUCTION PATH ---")
	var scene2 = _new_fortress()
	await process_frame
	await process_frame
	if scene2.final_phase != scene2.FortressFinalPhase.FORTRESS_RUN:
		_fail("Fresh Fortress instance should start in FORTRESS_RUN!")
		return
	scene2.debug_mode_enabled = true # RELEASE POLISH CUT 2: [C]/[R] are now debug-only (F11)
	var ev = InputEventKey.new()
	ev.pressed = true
	ev.keycode = KEY_C
	scene2._unhandled_input(ev)
	if scene2.final_phase != scene2.FortressFinalPhase.CORE_REVEAL:
		_fail("[C] debug shortcut should jump straight into CORE_REVEAL via the production path!")
		return
	if scene2.music_player.get_playback_position() < scene2.CORE_ENTRY_TIME_SEC:
		_fail("[C] debug shortcut should place the music position at/after the Core entry timestamp!")
		return
	print("[TEST PASS] [C] debug shortcut seeks near the Core-entry timestamp and enters the exact same production CORE_REVEAL path.")

	# --------------------------------------------------------------------------
	# 10. Restart ([R]) leaves no stale Core/Stabilizer state or duplicates.
	# --------------------------------------------------------------------------
	print("\n--- TEST 10: RESTART ([R]) CLEARS CORE/STABILIZER STATE CLEANLY ---")
	var t2 = 0.0
	while scene2.final_phase == scene2.FortressFinalPhase.CORE_REVEAL and t2 < 5.0:
		scene2._process(0.05)
		t2 += 0.05
	if scene2.final_phase != scene2.FortressFinalPhase.STABILIZER_ACTIVE or not scene2.stabilizer:
		_fail("Setup for restart test failed to reach STABILIZER_ACTIVE with a live stabilizer!")
		return
	var ev_r = InputEventKey.new()
	ev_r.pressed = true
	ev_r.keycode = KEY_R
	scene2._unhandled_input(ev_r)
	if scene2.final_phase != scene2.FortressFinalPhase.FORTRESS_RUN:
		_fail("[R] restart should reset final_phase back to FORTRESS_RUN, got %s!" % scene2.final_phase)
		return
	if scene2.core_node != null or scene2.stabilizer != null:
		_fail("[R] restart should clear core_node/stabilizer references!")
		return
	await process_frame
	var remaining = 0
	for child in scene2.targets_root.get_children():
		remaining += 1
	if remaining != 0:
		_fail("[R] restart should leave zero targets under targets_root, found %d!" % remaining)
		return
	print("[TEST PASS] [R] restart clears Core/Stabilizer state and frees all targets -- no stale state, no duplicates.")

	print("\n========================================================")
	print("ALL CUT 4 FORTRESS CORE / STABILIZER TESTS PASSED.")
	print("========================================================")
	quit(0)
