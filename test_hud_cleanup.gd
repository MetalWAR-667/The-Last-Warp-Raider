extends SceneTree

# ==============================================================================
# RELEASE POLISH CUT 4 -- HUD CLEANUP + SAM LIVES
# ==============================================================================
# Verifies the release HUD: WEAPON/POWER and ROLL text are hidden from normal
# gameplay, SCORE stays visible with unchanged formatting + purple/magenta
# neon color, and the SAM lives icons track the existing PlayerShip hull
# authority (shield absorption never removes an icon). Same on Fortress.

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

func _init() -> void:
	print("[TEST] Initializing HUD cleanup + SAM lives test...")

	# ==========================================================================
	# PART A: GREYBOXARENA (STAGE 1/2/3)
	# ==========================================================================
	var arena = _new_arena()
	await process_frame
	await process_frame
	arena._start_stage(arena.StageID.STAGE_1_DEEP_SPACE)
	await process_frame
	# Exercise the tutorial path too -- it used to be the one place that
	# force-showed the POWER/ROLL labels.
	arena._start_tutorial()
	await process_frame

	print("\n--- TEST 1: WEAPON/POWER + ROLL TEXT HIDDEN ---")
	if arena.power_label and arena.power_label.visible:
		_fail("PowerLabel must not be visible in normal gameplay")
		return
	if arena.power_bar and arena.power_bar.visible:
		_fail("PowerBar must not be visible in normal gameplay")
		return
	if arena.roll_label and arena.roll_label.visible:
		_fail("RollLabel must not be visible in normal gameplay")
		return
	print("[TEST PASS] WEAPON/POWER text, POWER bar, and ROLL text are all hidden.")

	print("\n--- TEST 2: SCORE VISIBLE + FORMATTING UNCHANGED ---")
	if not arena.score_label or not arena.score_label.visible:
		_fail("ScoreLabel must remain visible")
		return
	arena.current_score = 1234
	arena._process_hud_text()
	if arena.score_label.text != "SCORE 001234":
		_fail("Score formatting changed: '%s'" % arena.score_label.text)
		return
	print("[TEST PASS] Score remains visible and formats as 'SCORE %06d'.")

	print("\n--- TEST 3: SCORE COLOR IS PURPLE/MAGENTA NEON ---")
	var score_col: Color = arena.score_label.get_theme_color("font_color")
	if not (score_col.b > score_col.g and score_col.r > score_col.g):
		_fail("Score color is not purple/magenta (r=%.2f g=%.2f b=%.2f)" % [score_col.r, score_col.g, score_col.b])
		return
	print("[TEST PASS] Score color is purple/magenta (r=%.2f g=%.2f b=%.2f)." % [score_col.r, score_col.g, score_col.b])

	print("\n--- TEST 4: SAM LIVES SHOW 3 AT FULL HULL ---")
	var lives = arena.sam_lives_display
	if not lives:
		_fail("SamLivesDisplay node missing in GreyboxArena")
		return
	var p = arena.player
	p.is_intro_locked = false
	p.is_lethal_disabled = false
	p.is_shield_active = true
	p.current_shield = 1
	p.current_hull = p.max_hull
	arena._on_hull_changed(p.current_hull, p.max_hull)
	if lives.get_icon_count() != 3 or lives.get_visible_icon_count() != 3:
		_fail("Expected 3 SAM icons at full hull, got %d/%d" % [lives.get_visible_icon_count(), lives.get_icon_count()])
		return
	print("[TEST PASS] 3 SAM life icons at full hull.")

	print("\n--- TEST 5: SHIELD ABSORPTION DOES NOT REMOVE AN ICON ---")
	p.invulnerability_timer = 0.0
	p.take_damage(1) # Shield absorbs -- hull unchanged
	if p.current_hull != p.max_hull:
		_fail("Test setup: shield hit should not change hull")
		return
	if lives.get_visible_icon_count() != 3:
		_fail("Shield absorption must not remove a SAM icon (got %d)" % lives.get_visible_icon_count())
		return
	print("[TEST PASS] Shield absorption leaves all 3 icons intact.")

	print("\n--- TEST 6: HULL 3 -> 2 -> 1 -> 0 REMOVES ICONS IN STEP ---")
	p.invulnerability_timer = 0.0
	p.take_damage(1) # hull 3 -> 2
	if p.current_hull != 2 or lives.get_visible_icon_count() != 2:
		_fail("Hull 3->2 should leave 2 icons (hull=%d icons=%d)" % [p.current_hull, lives.get_visible_icon_count()])
		return
	p.invulnerability_timer = 0.0
	p.take_damage(1) # hull 2 -> 1
	if p.current_hull != 1 or lives.get_visible_icon_count() != 1:
		_fail("Hull 2->1 should leave 1 icon (hull=%d icons=%d)" % [p.current_hull, lives.get_visible_icon_count()])
		return
	p.invulnerability_timer = 0.0
	p.take_damage(1) # hull 1 -> 0 (lethal)
	if p.current_hull != 0 or lives.get_visible_icon_count() != 0:
		_fail("Hull 1->0 should leave 0 icons (hull=%d icons=%d)" % [p.current_hull, lives.get_visible_icon_count()])
		return
	if not p.is_lethal_disabled:
		_fail("Lethal hull should still disable the player through the existing path")
		return
	print("[TEST PASS] Icons step down 3 -> 2 -> 1 -> 0; existing lethal path still fires.")

	# ==========================================================================
	# PART B: FORTRESS (SAME EFFECTIVE DISPLAY)
	# ==========================================================================
	print("\n--- TEST 7: FORTRESS USES THE SAME HUD/LIVES STATE ---")
	var fortress = _new_fortress()
	await process_frame
	await process_frame
	if fortress.power_label and fortress.power_label.visible:
		_fail("Fortress PowerLabel must not be visible")
		return
	if fortress.roll_label and fortress.roll_label.visible:
		_fail("Fortress RollLabel must not be visible")
		return
	if not fortress.score_label or not fortress.score_label.visible:
		_fail("Fortress ScoreLabel must remain visible")
		return
	var f_lives = fortress.sam_lives_display
	if not f_lives:
		_fail("SamLivesDisplay node missing in FortressStage")
		return
	var fp = fortress.player
	fp.is_intro_locked = false
	fp.is_lethal_disabled = false
	fp.current_hull = fp.max_hull
	fp.is_shield_active = false # force the next hit to reach hull
	fortress._on_hull_changed(fp.current_hull, fp.max_hull)
	if f_lives.get_visible_icon_count() != 3:
		_fail("Fortress should show 3 icons at full hull (got %d)" % f_lives.get_visible_icon_count())
		return
	fp.invulnerability_timer = 0.0
	fp.take_damage(1) # hull 3 -> 2
	if f_lives.get_visible_icon_count() != 2:
		_fail("Fortress hull damage should remove an icon (got %d)" % f_lives.get_visible_icon_count())
		return
	print("[TEST PASS] Fortress hides POWER/ROLL, keeps SCORE, and tracks the same lives display.")

	print("\n========================================================")
	print("ALL HUD CLEANUP + SAM LIVES TESTS PASSED CLEANLY.")
	print("========================================================")
	quit(0)
