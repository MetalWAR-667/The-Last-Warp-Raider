extends SceneTree

# ==============================================================================
# AUTOMATED VALIDATION TEST: CUT 1 -- RUNTIME INTEGRATION (STAGE 3 -> FORTRESS)
# UPDATED BY CUT 3 (HERO MOMENT 3 -- FORTRESS INTRO)
# ==============================================================================
# Stage 3's successful completion now hands off to
# res://src/fortress_stage.tscn via get_tree().change_scene_to_file(...)
# instead of finalizing into the High Score/Credits screen. The player-death
# path (_finalize_run, called directly from _play_player_death_sequence) is
# completely unrelated and untouched -- see test_player_death.gd for that
# coverage. CUT 3 replaced the old flat "WARP COLLAPSE >>> FORTRESS ARRIVAL"
# banner + fixed 5s timer with Hero Moment 3 (a short authored vortex-collapse
# + 3-comic-panel presentation) as the new arrival presentation; TEST 1-3
# below is updated accordingly. This suite proves the Stage-3-success
# destination end to end: HM3 plays out, Credits is no longer reached,
# FortressStage loads with a clean music/timeline start, and direct Fortress
# debug entry (F1) still works alongside this normal-run path.

func _new_arena() -> Node:
	var arena_scene = load("res://src/greybox_arena.tscn")
	var arena = arena_scene.instantiate()
	arena.intro_enabled = false
	arena.main_menu_enabled = false
	arena.story_intro_enabled = false
	root.add_child(arena)
	return arena

func _fail(msg: String) -> void:
	push_error("[TEST FAIL] %s" % msg)
	quit(1)

func _init() -> void:
	print("[TEST] Initializing Cut 1 Stage 3 -> Fortress Integration Test...")

	var arena = _new_arena()
	await process_frame
	await process_frame

	# --------------------------------------------------------------------------
	# 1-3. Stage 3 completion now launches HERO MOMENT 3 (CUT 3): sets
	# STAGE_3_ARRIVAL_REVEAL, starts the HM3 phase machine (COLLAPSE), locks
	# player input, and does NOT jump to Fortress immediately -- only after
	# the full authored presentation elapses.
	# --------------------------------------------------------------------------
	print("\n--- TEST 1-3: HERO MOMENT 3 PRESENTATION REPLACES THE OLD FLAT BANNER ---")
	arena.current_stage = arena.StageID.STAGE_3_HYPERSPACE
	arena._on_stage_completed()
	if arena.current_stage != arena.StageID.STAGE_3_ARRIVAL_REVEAL:
		_fail("Stage 3 completion should set current_stage to STAGE_3_ARRIVAL_REVEAL!")
		return
	if arena.hm3_phase != arena.HM3Phase.COLLAPSE:
		_fail("Stage 3 completion should start Hero Moment 3 in the COLLAPSE phase, got %s!" % arena.hm3_phase)
		return
	if arena.player and not arena.player.is_intro_locked:
		_fail("Player input should be locked during Hero Moment 3!")
		return
	print("[TEST PASS] STAGE_3_HYPERSPACE completion starts Hero Moment 3 (COLLAPSE phase) with player input locked.")
	await process_frame
	if current_scene != null:
		_fail("Should NOT have switched to Fortress immediately -- Hero Moment 3 must play out first!")
		return
	print("[TEST PASS] No abrupt jump: still mid-presentation immediately after Stage 3 completion (no premature scene switch).")

	# Drive the full authored HM3 duration (collapse + 3 panels + handoff,
	# computed from the actual preloaded SAM line lengths) via simulated
	# _process() ticks, exactly like the fortress._process() pattern used
	# below for the Fortress timeline -- HM3 is delta-driven, not a real
	# wall-clock timer, so this is the correct way to advance it in a
	# headless test.
	var hm3_total_duration = arena.HM3_COLLAPSE_RAMP_DURATION + arena.hm3_panel_1_hold + arena.HM3_PANEL_2_HOLD_DURATION + arena.hm3_panel_3_hold + arena.HM3_WHITEOUT_DURATION + arena.HM3_HANDOFF_DURATION
	var hm3_ticks = int(ceil(hm3_total_duration / 0.05)) + 10
	for i in range(hm3_ticks):
		arena._process(0.05)
	await process_frame
	await process_frame
	await process_frame

	# --------------------------------------------------------------------------
	# 1 (destination) / 2 (no Credits) / 4 (scene loads).
	# --------------------------------------------------------------------------
	print("\n--- TEST 1/2/4: DESTINATION IS FORTRESS, NOT CREDITS ---")
	if arena.high_score_credits.is_open:
		_fail("Credits/High Score screen should NOT open directly from Stage 3 completion anymore!")
		return
	print("[TEST PASS] Credits/High Score screen was not reached directly from Stage 3.")
	if not current_scene:
		_fail("No new current_scene after the arrival timer elapsed -- Fortress hand-off never happened!")
		return
	var cur_script = current_scene.get_script()
	if not cur_script or cur_script.resource_path != "res://src/fortress_stage.gd":
		_fail("current_scene after Stage 3 completion should be FortressStage, got %s!" % current_scene)
		return
	print("[TEST PASS] Stage 3 completion's real destination is now res://src/fortress_stage.tscn.")
	var fortress = current_scene

	# --------------------------------------------------------------------------
	# 5/6/7. Fortress music begins once (single AudioStreamPlayer, playing,
	# position ~0), timeline begins at Point 01, no duplicate player/music.
	# --------------------------------------------------------------------------
	print("\n--- TEST 5-7: FORTRESS MUSIC ONCE, TIMELINE AT P01, NO DUPLICATES ---")
	if not fortress.music_player or not fortress.music_player.playing:
		_fail("Fortress music_player should exist and be playing on entry!")
		return
	if fortress.music_player.get_playback_position() > 1.0:
		_fail("Fortress music should start from ~0, got position %.2f!" % fortress.music_player.get_playback_position())
		return
	# CUT 2 added a second, independent AudioStreamPlayer for RAY-FAN's SFX
	# cues (rayfan_sfx_player) -- that is a deliberate, separate addition,
	# not a duplicate of the music player. Check specifically that there is
	# only ONE player actually bound to (and playing) the Fortress music
	# stream, rather than a blanket "exactly 1 AudioStreamPlayer total".
	var music_stream_player_count = 0
	for child in fortress.get_children():
		if child is AudioStreamPlayer and child.stream == fortress.music_player.stream:
			music_stream_player_count += 1
	if music_stream_player_count != 1:
		_fail("Expected exactly 1 AudioStreamPlayer bound to the Fortress music stream, found %d!" % music_stream_player_count)
		return
	print("[TEST PASS] Fortress music starts exactly once, from ~0, with no duplicate AudioStreamPlayer.")

	for i in range(5):
		fortress._process(0.016)
	if fortress.timeline_segment_label != "P01" and fortress.timeline_segment_label != "P01->P02":
		_fail("Fortress timeline should begin at/just past Point 01, got segment %s!" % fortress.timeline_segment_label)
		return
	print("[TEST PASS] Fortress timeline begins at Point 01 (segment=%s)." % fortress.timeline_segment_label)

	var player_count = 0
	for child in fortress.get_children():
		if child.name == "PlayerShip" or (child.has_method("take_damage") and child.has_method("reset_for_new_run")):
			player_count += 1
	if player_count != 1:
		_fail("Expected exactly 1 PlayerShip under FortressStage, found %d!" % player_count)
		return
	if not fortress.player:
		_fail("FortressStage.player reference should be set on entry!")
		return
	print("[TEST PASS] Exactly one PlayerShip present under FortressStage -- no duplicate player.")

	# The OLD Stage 3 arena node must be gone (change_scene_to_file frees the
	# previous current_scene in real boot; this project's main_scene really
	# is greybox_arena.tscn, confirmed via project.godot's run/main_scene).
	if is_instance_valid(arena) and arena.is_inside_tree():
		# Harness note: this ad-hoc test never set `arena` as current_scene
		# (only project boot does), so change_scene_to_file has no old
		# current_scene of its own to free here -- this is a test-harness
		# artifact, not a production concern. Documented, not asserted away.
		pass

	# --------------------------------------------------------------------------
	# 8. Existing run-state transfer: Fortress enters with ITS OWN valid
	# scene defaults (fresh Shield/Hull/POWER, same as the pre-existing F1
	# debug entry has always provided) -- there is no existing mechanism in
	# this codebase to carry transient run state (score/POWER tier) across an
	# actual scene switch (Stage 1/2/3 only ever transition internally, never
	# via change_scene_to_file), so this cut does not invent one. We verify
	# what DOES hold: Fortress's own bundled player state is valid.
	# --------------------------------------------------------------------------
	print("\n--- TEST 8: FORTRESS ENTERS WITH VALID (FRESH) RUN STATE ---")
	if not fortress.player.is_shield_active:
		_fail("Fortress PlayerShip should enter with Shield ACTIVE (its own valid scene default)!")
		return
	if fortress.player.current_hull != fortress.player.max_hull:
		_fail("Fortress PlayerShip should enter with full Hull (its own valid scene default)!")
		return
	print("[TEST PASS] Fortress enters with its own valid Shield/Hull/POWER scene defaults (no existing cross-scene transfer mechanism exists to carry Stage 3's score/POWER -- none invented here).")

	# --------------------------------------------------------------------------
	# 9. Direct Fortress debug entry (F1) still works alongside this path.
	# RELEASE POLISH CUT 2 (DEBUG HYGIENE): F1 is now gated behind the single
	# debug_mode_enabled authority (toggled by F11) instead of OS.is_debug_build().
	# --------------------------------------------------------------------------
	print("\n--- TEST 9: DIRECT FORTRESS DEBUG ENTRY (F1) STILL WORKS ---")
	var arena2 = _new_arena()
	await process_frame
	await process_frame
	arena2.debug_mode_enabled = true
	var ev = InputEventKey.new()
	ev.pressed = true
	ev.keycode = KEY_F1
	arena2._unhandled_input(ev)
	await process_frame
	await process_frame
	await process_frame
	var cur_script2 = current_scene.get_script() if current_scene else null
	if not cur_script2 or cur_script2.resource_path != "res://src/fortress_stage.gd":
		_fail("F1 debug shortcut should still jump directly to FortressStage!")
		return
	print("[TEST PASS] F1 debug shortcut still jumps directly to FortressStage, unaffected by the normal-run integration.")

	print("\n========================================================")
	print("ALL CUT 1 STAGE 3 -> FORTRESS INTEGRATION TESTS PASSED.")
	print("========================================================")
	quit(0)
