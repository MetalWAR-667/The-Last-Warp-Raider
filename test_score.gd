extends SceneTree

# HIGH SCORE + CREDITS CUT: Score awarding tests.
# Covers: correct point value per archetype on real kill (enemy_destroyed
# authority), no award on escape, no award on other events, score resets
# only on NEW RUN (Stage 1 start), and score persists across waves/stages
# within a run (never reset per-wave or per-Hero-Moment).

func _init() -> void:
	print("[TEST] Starting Score Test...")

	var arena_scene = load("res://src/greybox_arena.tscn")
	var arena = arena_scene.instantiate()
	arena.intro_enabled = false
	arena.main_menu_enabled = false
	arena.story_intro_enabled = false
	root.add_child(arena)
	await process_frame
	await process_frame

	# =========================================================================
	# TEST 1: NEW RUN STARTS SCORE AT ZERO
	# =========================================================================
	print("\n--- TEST 1: NEW RUN RESETS SCORE TO ZERO ---")
	arena.current_score = 4242
	arena._start_stage(arena.StageID.STAGE_1_DEEP_SPACE)
	if arena.current_score != 0:
		push_error("[TEST FAIL] Starting Stage 1 (new run) should reset current_score to 0")
		quit(1)
		return
	print("[TEST PASS] Starting a new run (Stage 1) resets current_score to 0.")

	# =========================================================================
	# TEST 2-6: EACH ARCHETYPE AWARDS ITS EXACT POINT VALUE ON REAL KILL
	# =========================================================================
	print("\n--- TEST 2-6: PER-ARCHETYPE POINT VALUES ON KILL ---")
	var expected_points = {
		GreyboxTarget.Archetype.STINGER: 100,
		GreyboxTarget.Archetype.RAIDER: 150,
		GreyboxTarget.Archetype.RAMMER: 200,
		GreyboxTarget.Archetype.WEAVER: 250,
		GreyboxTarget.Archetype.INTERCEPTOR: 300,
	}
	for archetype in expected_points:
		var score_before = arena.current_score
		var fake_enemy = GreyboxTarget.new()
		fake_enemy.archetype = archetype
		fake_enemy.is_required_target = false
		arena._on_enemy_destroyed(fake_enemy)
		var awarded = arena.current_score - score_before
		if awarded != expected_points[archetype]:
			push_error("[TEST FAIL] Archetype %s awarded %d points, expected %d" % [archetype, awarded, expected_points[archetype]])
			quit(1)
			return
		fake_enemy.free()
	print("[TEST PASS] Every archetype awards exactly its assigned point value on a real kill (STINGER 100 / RAIDER 150 / RAMMER 200 / WEAVER 250 / INTERCEPTOR 300).")

	# =========================================================================
	# TEST 7: ESCAPE NEVER AWARDS POINTS
	# =========================================================================
	print("\n--- TEST 7: ESCAPE AWARDS NO POINTS ---")
	var score_before_escape = arena.current_score
	var escaping_enemy = GreyboxTarget.new()
	escaping_enemy.archetype = GreyboxTarget.Archetype.WEAVER
	arena._on_enemy_escaped(escaping_enemy)
	if arena.current_score != score_before_escape:
		push_error("[TEST FAIL] enemy_escaped must never award points")
		quit(1)
		return
	escaping_enemy.free()
	print("[TEST PASS] Escaping enemies never award points -- only confirmed kills do.")

	# =========================================================================
	# TEST 8: SCORE PERSISTS ACROSS WAVE ADVANCE (NOT RESET PER-WAVE)
	# =========================================================================
	print("\n--- TEST 8: SCORE SURVIVES WAVE ADVANCE ---")
	var score_before_wave = arena.current_score
	if score_before_wave <= 0:
		push_error("[TEST FAIL] Test setup: expected non-zero score going into wave-advance check")
		quit(1)
		return
	arena._start_wave(arena.current_wave_idx + 1)
	if arena.current_score != score_before_wave:
		push_error("[TEST FAIL] Score must not reset when a new wave starts within the same run")
		quit(1)
		return
	print("[TEST PASS] Score persists across wave transitions within a run.")

	# =========================================================================
	# TEST 9: SCORE PERSISTS ACROSS STAGE ADVANCE (STAGE 2/3, NOT A NEW RUN)
	# =========================================================================
	print("\n--- TEST 9: SCORE SURVIVES STAGE ADVANCE (NOT STAGE 1) ---")
	var score_before_stage2 = arena.current_score
	arena._start_stage(arena.StageID.STAGE_2_PLANETARY_APPROACH)
	if arena.current_score != score_before_stage2:
		push_error("[TEST FAIL] Advancing to Stage 2/3 must not reset score -- only a genuine new run (Stage 1) does")
		quit(1)
		return
	print("[TEST PASS] Score persists across Stage 2/3 transitions -- reset is exclusive to a new run.")

	# =========================================================================
	# TEST 10: SCORE HUD LABEL REFLECTS CURRENT SCORE (ZERO-PADDED)
	# =========================================================================
	print("\n--- TEST 10: SCORE HUD LABEL FORMATTING ---")
	arena.current_score = 1234
	arena._process_hud_text()
	if not arena.score_label or arena.score_label.text != "SCORE 001234":
		push_error("[TEST FAIL] Score HUD label should read 'SCORE 001234', got '%s'" % (arena.score_label.text if arena.score_label else "<missing>"))
		quit(1)
		return
	print("[TEST PASS] Score HUD label correctly reflects current_score with 6-digit zero padding.")

	print("\n========================================================")
	print("ALL SCORE TESTS PASSED CLEANLY.")
	print("========================================================")
	quit(0)
