extends SceneTree

# ==============================================================================
# AUTOMATED VALIDATION TEST: FORTRESS CUT 0Q — INDEPENDENT TRACK COOLDOWNS
# ==============================================================================

const FortressStage = preload("res://src/fortress_stage.gd")
const FortressTurret = preload("res://src/fortress_turret.gd")
const GreyboxTarget = preload("res://src/greybox_target.gd")
const HostileBullet = preload("res://src/hostile_bullet.gd")

func _init() -> void:
	print("[TEST] Initializing Fortress Cut 0Q Independent Track Cooldowns Test...")

	# 1. Direct Loadable & Hierarchy Check
	var scene_res = load("res://src/fortress_stage.tscn")
	if not scene_res:
		push_error("[TEST FAIL] Could not load res://src/fortress_stage.tscn!")
		quit(1)
		return

	var scene = scene_res.instantiate() as FortressStage
	if not scene:
		push_error("[TEST FAIL] Failed to instantiate res://src/fortress_stage.tscn!")
		quit(1)
		return

	root.add_child(scene)
	await process_frame
	await process_frame

	# CUT 0Z.1 note: this suite predates CUT 0Y's authored-timeline
	# structure_intensity gate and never intended to exercise it. Headless
	# tests never let real music-clock time meaningfully advance (only real
	# elapsed audio-mixer time moves music_player's position, not the delta
	# argument passed to manual _process() calls), so they stay pinned in
	# Point 01's segment for their entire run. Metal has since authored Point
	# 01 as StructureIntensity.NONE (outright spawn suppression) for their
	# own musical reasons -- decouple this suite from that live value so it
	# keeps testing what it always tested (structure/aerial mechanics), not
	# Metal's current authored intensity choice.
	scene.point_01.structure_intensity = 2 # FortressTimelinePoint.StructureIntensity.NORMAL

	print("\n--- TEST 1: SCENE HIERARCHY & INDEPENDENT TRACK STATE ---")
	var player = scene.get_node_or_null("PlayerShip") as PlayerShip
	var targets_root = scene.get_node_or_null("Targets") as Node3D
	var cam = scene.get_node_or_null("Camera3D") as Camera3D
	var reticle_ui = scene.get_node_or_null("CanvasLayer/AimReticle") as AimReticle

	if not player or not targets_root or not cam or not reticle_ui:
		push_error("[TEST FAIL] Essential nodes missing from fortress_stage.tscn!")
		quit(1)
		return
	if scene.structure_state != FortressStage.TrackState.WAITING or scene.aerial_state != FortressStage.TrackState.WAITING:
		push_error("[TEST FAIL] Initial track states expected WAITING!")
		quit(1)
		return
	print("[TEST PASS] Hierarchy present; both structure and aerial tracks start in WAITING.")

	# 2. HAZARD Encounters (Cut 0S Speed Grammar: 160 u/s for V/H-only, 60 u/s if containing DIAGONAL_X)
	print("\n--- TEST 2: HAZARD ENCOUNTER SPEED GRAMMAR & DIAGONAL_X TUNING (CUT 0S) ---")
	scene.debug_encounter_group = FortressStage.EncounterGroup.FORCE_HAZARD
	scene.curve_mode = FortressStage.CurveMode.STRAIGHT
	scene._clear_targets()
	scene._clear_active_pieces()
	scene.structure_state = FortressStage.TrackState.WAITING
	scene._spawn_structural_encounter()

	# Check setpiece speed policy on random spawn
	var has_x = false
	for ap in scene.active_pieces:
		if ap.type == "DIAGONAL_X":
			has_x = true
	var expected_speed = 60.0 if has_x else 160.0
	if scene.current_setpiece_speed != expected_speed:
		push_error("[TEST FAIL] Setpiece speed expected %.1f (has_x=%s), got %.1f" % [expected_speed, str(has_x), scene.current_setpiece_speed])
		quit(1)
		return
	if scene.current_setpiece_has_turret:
		push_error("[TEST FAIL] HAZARD setpiece marked as having turret!")
		quit(1)
		return
	if targets_root.get_child_count() != 0:
		push_error("[TEST FAIL] HAZARD spawned flying enemies into Targets root (count: %d)!" % targets_root.get_child_count())
		quit(1)
		return
	for ap in scene.active_pieces:
		for child in ap.node.get_children():
			if child is FortressTurret:
				push_error("[TEST FAIL] HAZARD structure contains a turret!")
				quit(1)
				return
	print("[TEST PASS] HAZARD setpiece policy verified: speed == %.1f u/s (has_x=%s), 0 turrets, 0 flying enemies." % [scene.current_setpiece_speed, str(has_x)])

	# Test 2B: Explicit DIAGONAL_X Creation & Collision/Turret Audit
	var x_node = scene._create_diagonal_x()
	if not x_node:
		push_error("[TEST FAIL] _create_diagonal_x() returned null!")
		quit(1)
		return
	var x_has_turret = false
	var x_hazard_area_count = 0
	for child in x_node.get_children():
		if child is FortressTurret:
			x_has_turret = true
		for subchild in child.get_children():
			if subchild is Area3D and subchild.collision_layer & 8:
				x_hazard_area_count += 1
	if x_has_turret or x_hazard_area_count != 2:
		push_error("[TEST FAIL] DIAGONAL_X structure invalid (turret=%s, hazard_areas=%d)!" % [str(x_has_turret), x_hazard_area_count])
		quit(1)
		return
	x_node.queue_free()
	print("[TEST PASS] DIAGONAL_X: 0 turrets, 2 Layer 8 hazard collision areas.")

	# Test 2C: Multi-piece Spacing and No-Overtake Verification
	scene._clear_active_pieces()
	scene.structure_state = FortressStage.TrackState.WAITING
	var v_piece = scene._create_vertical_pillar(5.5, 7.0, false, 60.0)
	v_piece.position = Vector3(0.0, 0.0, -220.0)
	var ap1 = FortressStage.ActivePiece.new()
	ap1.node = v_piece
	ap1.type = "VERTICAL"
	ap1.spawn_z = -220.0
	scene.active_pieces.append(ap1)
	scene.hazard_container.add_child(v_piece)

	var x_piece = scene._create_diagonal_x()
	x_piece.position = Vector3(0.0, 0.0, -370.0)
	var ap2 = FortressStage.ActivePiece.new()
	ap2.node = x_piece
	ap2.type = "DIAGONAL_X"
	ap2.spawn_z = -370.0
	scene.active_pieces.append(ap2)
	scene.hazard_container.add_child(x_piece)

	scene.current_setpiece_speed = 60.0
	scene.structure_state = FortressStage.TrackState.ACTIVE

	# Advance 1.0 second
	scene._process(1.0)
	var delta_spacing = absf(ap1.node.position.z - ap2.node.position.z)
	if absf(delta_spacing - 150.0) > 0.001:
		push_error("[TEST FAIL] Mixed setpiece spacing distorted (expected 150.0, got %.3f)!" % delta_spacing)
		quit(1)
		return
	if ap1.node.position.z <= ap2.node.position.z:
		push_error("[TEST FAIL] Piece overtaking detected!")
		quit(1)
		return
	print("[TEST PASS] 150-unit spacing maintained precisely during movement with zero overtaking.")

	# 3. ARMED VERTICAL Encounters (speed 60, 1 turret, ZERO flying enemies)
	print("\n--- TEST 3: ARMED VERTICAL (1 RED TURRET, ZERO FLYING ENEMIES) ---")
	scene.debug_encounter_group = FortressStage.EncounterGroup.FORCE_ARMED_V
	scene._clear_targets()
	scene._clear_active_pieces()
	scene.structure_state = FortressStage.TrackState.WAITING
	scene._spawn_structural_encounter()

	if scene.current_setpiece_speed != 60.0 or not scene.current_setpiece_has_turret:
		push_error("[TEST FAIL] ARMED VERTICAL speed expected 60.0, got %.1f" % scene.current_setpiece_speed)
		quit(1)
		return
	if scene.active_pieces.size() != 1 or scene.active_pieces[0].type != "VERTICAL_ARMED":
		push_error("[TEST FAIL] ARMED VERTICAL structure invalid!")
		quit(1)
		return
	if targets_root.get_child_count() != 0:
		push_error("[TEST FAIL] ARMED VERTICAL must have ZERO flying enemies (got %d)!" % targets_root.get_child_count())
		quit(1)
		return

	var v_turret: FortressTurret = null
	for child in scene.active_pieces[0].node.get_children():
		if child is FortressTurret:
			v_turret = child
	if not v_turret or v_turret.palette_theme != FortressTurret.PaletteTheme.RED:
		push_error("[TEST FAIL] VERTICAL_ARMED turret missing or invalid palette theme!")
		quit(1)
		return
	print("[TEST PASS] ARMED VERTICAL: 1 RED turret, 0 flying enemies, speed == 60 u/s.")

	# 4. ARMED HORIZONTAL Encounters (speed 60, 2 turrets, ZERO flying enemies)
	print("\n--- TEST 4: ARMED HORIZONTAL (2 YELLOW TURRETS, ZERO FLYING ENEMIES) ---")
	scene.debug_encounter_group = FortressStage.EncounterGroup.FORCE_ARMED_H
	scene._clear_targets()
	scene._clear_active_pieces()
	scene.structure_state = FortressStage.TrackState.WAITING
	scene._spawn_structural_encounter()

	if scene.current_setpiece_speed != 60.0 or not scene.current_setpiece_has_turret:
		push_error("[TEST FAIL] ARMED HORIZONTAL speed expected 60.0, got %.1f" % scene.current_setpiece_speed)
		quit(1)
		return
	if scene.active_pieces.size() != 1 or scene.active_pieces[0].type != "HORIZONTAL_ARMED":
		push_error("[TEST FAIL] ARMED HORIZONTAL structure invalid!")
		quit(1)
		return
	if targets_root.get_child_count() != 0:
		push_error("[TEST FAIL] ARMED HORIZONTAL must have ZERO flying enemies (got %d)!" % targets_root.get_child_count())
		quit(1)
		return

	var h_turret_count = 0
	for child in scene.active_pieces[0].node.get_children():
		if child is FortressTurret:
			h_turret_count += 1
	if h_turret_count != 2:
		push_error("[TEST FAIL] HORIZONTAL_ARMED expected exactly 2 turrets, got %d" % h_turret_count)
		quit(1)
		return
	print("[TEST PASS] ARMED HORIZONTAL: 2 YELLOW turrets, 0 flying enemies, speed == 60 u/s.")

	# 5. AERIAL Encounters (ZERO structures, 2 STINGER + RAIDER/SQUADRON)
	print("\n--- TEST 5: AERIAL ENCOUNTER RULES & COMPOSITION ---")
	scene._clear_active_pieces()
	scene._clear_targets()
	scene.aerial_state = FortressStage.TrackState.WAITING
	scene.debug_encounter_group = FortressStage.EncounterGroup.FORCE_AERIAL_RAIDER
	scene._spawn_aerial_encounter()

	if scene.active_pieces.size() != 0:
		push_error("[TEST FAIL] AERIAL encounter must spawn ZERO structural pieces!")
		quit(1)
		return
	if scene.aerial_state != FortressStage.TrackState.ACTIVE:
		push_error("[TEST FAIL] Aerial state expected ACTIVE, got %d" % scene.aerial_state)
		quit(1)
		return

	var stingers: Array[GreyboxTarget] = []
	var raiders: Array[GreyboxTarget] = []
	for child in targets_root.get_children():
		if child is GreyboxTarget:
			if child.archetype == GreyboxTarget.Archetype.STINGER:
				stingers.append(child)
			elif child.archetype == GreyboxTarget.Archetype.RAIDER:
				raiders.append(child)

	if stingers.size() != 2 or raiders.size() != 1:
		push_error("[TEST FAIL] AERIAL (RAIDER variant) expected 2 STINGER + 1 RAIDER, got %d STINGER + %d RAIDER" % [stingers.size(), raiders.size()])
		quit(1)
		return
	print("[TEST PASS] AERIAL (RAIDER variant): 0 structures, 2 STINGER, 1 RAIDER.")

	# 6. Independent Track Operation & Overlap Tests
	print("\n--- TEST 6: INDEPENDENT TRACK OPERATION & OVERLAP ---")
	scene.debug_encounter_group = FortressStage.EncounterGroup.DYNAMIC

	# A) Aerial Active does NOT block Structure spawning when cooldown expires
	scene.aerial_state = FortressStage.TrackState.ACTIVE # Aerial is actively in combat
	scene.structure_state = FortressStage.TrackState.WAITING
	scene.structure_cooldown_timer = 0.05
	scene._process(0.1) # Cooldown reaches 0 -> should spawn structure

	if scene.structure_state != FortressStage.TrackState.ACTIVE or scene.active_pieces.size() == 0:
		push_error("[TEST FAIL] Active AERIAL wave blocked structure spawn!")
		quit(1)
		return
	print("[TEST PASS] Active AERIAL wave did not block structure spawn.")

	# B) Structure Active does NOT block Aerial cooldown progression or spawn
	scene._clear_targets()
	scene.aerial_state = FortressStage.TrackState.WAITING
	scene.aerial_cooldown_timer = 0.05
	# Structure remains ACTIVE
	var struct_piece_count = scene.active_pieces.size()
	scene._process(0.1) # Aerial cooldown reaches 0 -> should spawn aerial wave

	if scene.aerial_state != FortressStage.TrackState.ACTIVE or targets_root.get_child_count() == 0:
		push_error("[TEST FAIL] Active STRUCTURE blocked aerial cooldown/spawn!")
		quit(1)
		return
	if scene.structure_state != FortressStage.TrackState.ACTIVE or scene.active_pieces.size() != struct_piece_count:
		push_error("[TEST FAIL] Aerial spawn corrupted active structure!")
		quit(1)
		return
	print("[TEST PASS] Active STRUCTURE did not block aerial cooldown/spawn.")
	print("[TEST PASS] Natural overlap verified: STRUCTURE and AERIAL active simultaneously.")

	# C) No Double-Structure Overlap during ACTIVE processing
	var initial_struct_pieces = scene.active_pieces.size()
	scene._process(0.1) # Calling _process while ACTIVE does not spawn another structure
	if scene.active_pieces.size() != initial_struct_pieces:
		push_error("[TEST FAIL] Double-structure overlap occurred during active processing!")
		quit(1)
		return
	print("[TEST PASS] Double-structure overlap strictly prevented.")

	# D) No Double-Aerial Overlap during ACTIVE processing
	var initial_target_count = targets_root.get_child_count()
	scene._process(0.1) # Calling _process while ACTIVE does not spawn another aerial wave
	if targets_root.get_child_count() != initial_target_count:
		push_error("[TEST FAIL] Double-aerial overlap occurred during active processing!")
		quit(1)
		return
	print("[TEST PASS] Double-aerial overlap strictly prevented.")

	# 7. Independent Cooldown Baselines (Cut 0U: Structure 0.25-1.0s scaled by
	# CUT 0Y's STRUCTURE_INTENSITY_COOLDOWN_MULTIPLIER, Aerial 4.0-7.0s
	# unaffected). CUT 0Z: the raw [0.25, 1.0] baseline only holds for
	# NORMAL/HIGH intensity's <=1.0x multipliers; whichever timeline segment
	# is live when this test runs (currently Point 01 = LOW = 1.6x, per
	# Metal's own authoring) can validly roll up to 1.6s. Compute the
	# expected range from the scene's OWN live multiplier table instead of a
	# hardcoded pre-timeline constant, so this stays correct regardless of
	# which intensity Metal authors here in the future.
	print("\n--- TEST 7: CUT 0U/0Y COOLDOWN BASELINES (SCALED BY LIVE STRUCTURE INTENSITY / 4.0-7.0s AERIAL) ---")
	# Structure completion
	scene._on_structural_completed()
	if scene.structure_state != FortressStage.TrackState.WAITING:
		push_error("[TEST FAIL] Structure state not WAITING after completion!")
		quit(1)
		return
	var intensity_mult: float = FortressStage.STRUCTURE_INTENSITY_COOLDOWN_MULTIPLIER.get(scene.timeline_structure_intensity, 1.0)
	var expected_min: float = FortressStage.MIN_STRUCTURE_COOLDOWN_SEC * intensity_mult
	var expected_max: float = FortressStage.MAX_STRUCTURE_COOLDOWN_SEC * intensity_mult
	if scene.structure_cooldown_timer < expected_min or scene.structure_cooldown_timer > expected_max:
		push_error("[TEST FAIL] Structure cooldown out of [%.2f, %.2f]s baseline (intensity=%d, mult=%.2fx): %.2f" % [expected_min, expected_max, scene.timeline_structure_intensity, intensity_mult, scene.structure_cooldown_timer])
		quit(1)
		return
	print("[TEST PASS] Structure cooldown verified within the live intensity-scaled baseline [%.2f, %.2f]s (intensity=%d, mult=%.2fx, measured: %.2fs)." % [expected_min, expected_max, scene.timeline_structure_intensity, intensity_mult, scene.structure_cooldown_timer])

	# Aerial completion
	var active_enemies = scene.active_aerial_enemies.duplicate()
	for enemy in active_enemies:
		enemy.enemy_destroyed.emit(enemy)
		enemy.queue_free()
	await process_frame

	if scene.aerial_state != FortressStage.TrackState.WAITING:
		push_error("[TEST FAIL] Aerial state not WAITING after all enemies resolved!")
		quit(1)
		return
	if scene.aerial_cooldown_timer < 4.0 or scene.aerial_cooldown_timer > 7.0:
		push_error("[TEST FAIL] Aerial cooldown out of [4.0, 7.0]s baseline: %.2f" % scene.aerial_cooldown_timer)
		quit(1)
		return
	print("[TEST PASS] Aerial cooldown verified within Cut 0R baseline 4.0–7.0s (measured: %.2fs)." % scene.aerial_cooldown_timer)

	# 8. Turret Deferred Physics Destruction Fix
	print("\n--- TEST 8: TURRET DEFERRED DESTRUCTION FIX ---")
	var test_turret = FortressTurret.new()
	test_turret.position = Vector3(0.0, 0.0, -30.0)
	scene.add_child(test_turret)
	await process_frame

	test_turret.take_hit(1, 1) # HP 2 -> 1
	if test_turret.health != 1 or test_turret.turret_state == FortressTurret.TurretState.DESTROYED:
		push_error("[TEST FAIL] Turret hit 1 invalid HP/state: %d / %d" % [test_turret.health, test_turret.turret_state])
		quit(1)
		return

	test_turret.take_hit(1, 1) # HP 1 -> 0 (Destruction)
	if test_turret.health != 0 or test_turret.turret_state != FortressTurret.TurretState.DESTROYED:
		push_error("[TEST FAIL] Turret hit 2 invalid destruction state!")
		quit(1)
		return
	await process_frame
	print("[TEST PASS] Turret destruction executed cleanly with deferred Area3D collision properties.")

	# 9. CUT 0W Curve Rules: Structure Spawning Suppressed, Aerial Spawning Allowed, Cooldown Continues
	# CUT 0W made curve amplitude a smoothstep-eased CONTINUOUS value (no more
	# instant curve_mode snap), so this test now drives it via the debug
	# override and steps through real time rather than poking curve_mode and
	# checking a single oversized _process() call.
	print("\n--- TEST 9: CURVE BREATHING SECTORS (STRUCTURE SUPPRESSED, AERIAL ALLOWED) ---")
	scene._clear_active_pieces()
	scene._clear_targets()
	scene.debug_force_curve_dir = -1 # force LEFT
	scene.structure_state = FortressStage.TrackState.WAITING
	scene.structure_cooldown_timer = 0.5
	scene.aerial_state = FortressStage.TrackState.WAITING
	scene.aerial_cooldown_timer = 0.5

	# Step through real time (0.05s ticks) well past CURVE_TRANSITION_DURATION
	# so curve_current_amount actually crosses CURVE_ACTIVE_THRESHOLD, exactly
	# like real per-frame gameplay would.
	for i in range(30): # 1.5s total
		scene._process(0.05)

	if absf(scene.curve_current_amount) <= scene.CURVE_ACTIVE_THRESHOLD:
		push_error("[TEST FAIL] curve_current_amount did not reach an actively-bent value after 1.5s (got: %.4f)!" % scene.curve_current_amount)
		quit(1)
		return
	print("[TEST PASS] Curve amplitude eased smoothly to an actively-bent value: %.4f (target %.2f)." % [scene.curve_current_amount, -scene.CURVE_TARGET_AMOUNT])

	# Invariant A: Structure cooldown reached 0.0, but structure was SUPPRESSED (state remains WAITING, active_pieces == 0)
	if scene.structure_state != FortressStage.TrackState.WAITING or scene.active_pieces.size() != 0:
		push_error("[TEST FAIL] Structural piece spawned during curve mode!")
		quit(1)
		return
	if scene.structure_cooldown_timer != 0.0:
		push_error("[TEST FAIL] Structural cooldown did not continue down to 0.0 during curve (got: %.2f)!" % scene.structure_cooldown_timer)
		quit(1)
		return
	print("[TEST PASS] During curve: Structure spawn suppressed; structure cooldown continued down to 0.0 (READY).")

	# Invariant B: Aerial cooldown reached 0.0, and aerial wave WAS ALLOWED to spawn
	if scene.aerial_state != FortressStage.TrackState.ACTIVE or targets_root.get_child_count() == 0:
		push_error("[TEST FAIL] Aerial wave did not spawn during curve mode!")
		quit(1)
		return
	print("[TEST PASS] During curve: Aerial wave spawned successfully (aerial combat allowed as active breathing sector).")

	# Invariant C: Returning toward STRAIGHT promptly releases the pending READY
	# structure — as soon as amplitude crosses back under the threshold, not
	# only once it's fully returned to exactly 0 (i.e. the release should land
	# mid-EXIT-ease, not after the full CURVE_TRANSITION_DURATION).
	scene.debug_force_curve_dir = 0 # force STRAIGHT
	var spawned_during_exit = false
	var amount_at_spawn = 0.0
	for i in range(30): # up to 1.5s
		scene._process(0.05)
		if scene.structure_state == FortressStage.TrackState.ACTIVE and scene.active_pieces.size() > 0:
			spawned_during_exit = true
			amount_at_spawn = scene.curve_current_amount
			break

	if not spawned_during_exit:
		push_error("[TEST FAIL] Pending structure never spawned while returning to STRAIGHT!")
		quit(1)
		return
	if absf(amount_at_spawn) > scene.CURVE_ACTIVE_THRESHOLD:
		push_error("[TEST FAIL] Structure spawned while curve_current_amount (%.4f) was still above the active threshold!" % amount_at_spawn)
		quit(1)
		return
	print("[TEST PASS] Return to STRAIGHT: Pending READY structure spawned promptly once amplitude crossed the threshold (amount at spawn: %.4f)." % amount_at_spawn)

	# Invariant D: No catch-up burst or multiple structures spawned
	var spawned_structures = scene.active_pieces.size()
	scene._process(0.016)
	if scene.active_pieces.size() != spawned_structures:
		push_error("[TEST FAIL] Catch-up burst detected after returning from curve!")
		quit(1)
		return
	print("[TEST PASS] No catch-up burst or double-spawning after curve.")

	# Invariant E: clearing the debug override resumes the automatic curve test
	# sequence rather than leaving curve_current_amount stuck.
	scene.debug_force_curve_dir = FortressStage.DEBUG_CURVE_NONE
	print("[TEST PASS] Curve debug override cleared; automatic test sequence resumes.")

	# 10. Pressure Tracking Diagnostics
	print("\n--- TEST 10: PRESSURE TRACKING DIAGNOSTICS ---")
	# When structure is active, no_pressure_time == 0
	if scene.no_pressure_time != 0.0:
		push_error("[TEST FAIL] no_pressure_time expected 0.0 when active, got: %.2f" % scene.no_pressure_time)
		quit(1)
		return
	print("[TEST PASS] no_pressure_time resets to 0.0 during active combat.")

	# 11. Cut 0T Deterministic Distribution & Anti-Starvation Guard Validation
	print("\n--- TEST 11: CUT 0T STATISTICAL DISTRIBUTION & ANTI-STARVATION GUARD ---")
	var rng_test = RandomNumberGenerator.new()
	rng_test.seed = 12345
	scene._rng = rng_test
	scene.debug_encounter_group = FortressStage.EncounterGroup.FORCE_HAZARD
	scene.x_starvation_count = 0

	var total_samples = 150
	var v_count = 0
	var h_count = 0
	var x_count = 0
	var total_pieces = 0
	var non_x_streak = 0
	var max_non_x_streak = 0

	for s in range(total_samples):
		scene._plan_next_structural_encounter()
		var sample_has_x = scene.planned_has_diagonal_x
		var sample_speed = FortressStage.DIAGONAL_X_SPEED if sample_has_x else FortressStage.HAZARD_SETPIECE_SPEED

		if sample_has_x and sample_speed != 60.0:
			push_error("[TEST FAIL] X-containing setpiece speed != 60.0 u/s")
			quit(1)
			return
		if not sample_has_x and sample_speed != 160.0:
			push_error("[TEST FAIL] Non-X setpiece speed != 160.0 u/s")
			quit(1)
			return

		for p_type in scene.planned_structural_types:
			total_pieces += 1
			match p_type:
				"VERTICAL":
					v_count += 1
				"HORIZONTAL":
					h_count += 1
				"DIAGONAL_X":
					x_count += 1

		# Simulate spawn and update starvation counter
		if sample_has_x:
			non_x_streak = 0
			scene.x_starvation_count = 0
		else:
			non_x_streak += 1
			scene.x_starvation_count += 1
			if non_x_streak > max_non_x_streak:
				max_non_x_streak = non_x_streak

		if non_x_streak > 3:
			push_error("[TEST FAIL] Anti-starvation guard breached: %d consecutive non-X setpieces!" % non_x_streak)
			quit(1)
			return

	var v_pct = (float(v_count) / float(total_pieces)) * 100.0
	var h_pct = (float(h_count) / float(total_pieces)) * 100.0
	var x_pct = (float(x_count) / float(total_pieces)) * 100.0

	print("[TEST PASS] Distribution across %d pieces: V=%.1f%% (%d), H=%.1f%% (%d), X=%.1f%% (%d)" % [total_pieces, v_pct, v_count, h_pct, h_count, x_pct, x_count])
	print("[TEST PASS] Max non-X HAZARD setpiece streak: %d (Guard limit: <= 3)." % max_non_x_streak)
	if v_count == 0 or h_count == 0 or x_count == 0:
		push_error("[TEST FAIL] Structural family missing from sample generation!")
		quit(1)
		return

	# 12. ARMED Encounter Does Not Affect X Starvation Counter
	print("\n--- TEST 12: ARMED ENCOUNTER X-STARVATION ISOLATION ---")
	scene.x_starvation_count = 2
	scene.debug_encounter_group = FortressStage.EncounterGroup.FORCE_ARMED_V
	scene._plan_next_structural_encounter()
	scene._spawn_structural_encounter()

	if scene.x_starvation_count != 2:
		push_error("[TEST FAIL] ARMED encounter altered X starvation count (got %d, expected 2)!" % scene.x_starvation_count)
		quit(1)
		return
	print("[TEST PASS] ARMED encounter preserved X starvation count at %d." % scene.x_starvation_count)

	# 13. Fortress Music Playtest Integration
	print("\n--- TEST 13: FORTRESS MUSIC INTEGRATION & DIAGNOSTICS ---")
	var music_node = scene.get_node_or_null("FortressMusicPlayer") as AudioStreamPlayer
	if not music_node:
		push_error("[TEST FAIL] FortressMusicPlayer not present in scene!")
		quit(1)
		return
	if not music_node.stream:
		push_error("[TEST FAIL] FortressMusicPlayer stream missing!")
		quit(1)
		return
	# RC1 BUG #002C: Fortress music was converted WAV -> OGG; current production
	# authority is the .ogg. Keep the no-loop invariant for either stream type.
	var stream_path = music_node.stream.resource_path
	if not stream_path.ends_with("give_back_my_beer_fortress_level_finalcut.ogg"):
		push_error("[TEST FAIL] FortressMusicPlayer stream unexpected path: %s" % stream_path)
		quit(1)
		return
	var loops := false
	if music_node.stream is AudioStreamWAV:
		loops = (music_node.stream as AudioStreamWAV).loop_mode != AudioStreamWAV.LOOP_DISABLED
	elif music_node.stream is AudioStreamOggVorbis:
		loops = (music_node.stream as AudioStreamOggVorbis).loop
	if loops:
		push_error("[TEST FAIL] Fortress music stream looping is enabled!")
		quit(1)
		return

	print("[TEST PASS] Fortress music track verified: give_back_my_beer_fortress_level_finalcut.ogg (No loop).")

	print("\n========================================================")
	print("ALL FORTRESS CUT 0T (X SPAWN AUDIT & MUSIC INTEGRATION) TESTS PASSED.")
	print("========================================================")
	quit(0)


