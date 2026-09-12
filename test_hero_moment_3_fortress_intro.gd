extends SceneTree

# ==============================================================================
# AUTOMATED VALIDATION TEST: CUT 3 -- HERO MOMENT 3 (FORTRESS INTRO)
# CORRECTIVE MICRO-CUT: HM3 VISUAL COMPOSITION / NO BLACK SLIDESHOW
# ==============================================================================
# Covers the short (~6-9s) presentation bridging Stage 3's hyperspace
# collapse and Fortress gameplay: the vortex stays visible throughout, and
# the 3 authored comic panels (fortress_intro_1/2/3.png) ACCUMULATE over it
# (never one texture replacing another, never an opaque black backdrop),
# each timed to its own SAM line where one exists
# (tracking_device_activated.wav / music_in.wav), then a WHITEOUT (never an
# intermediate black frame) bridges into Fortress, which fades in from white
# on its own. Also covers the Fortress-side beats that follow (STAGE 4
# title, red combat shield, partys_over.wav, single authoritative BSO
# start) and confirms direct Fortress debug entry remains fully valid with
# no Hero-Moment-3 dependency.
#
# Automated coverage proves STATE/TIMING/ORDERING correctness only -- it
# cannot validate that the composition actually LOOKS right. A manual visual
# check of the real Stage3->Fortress transition is still required (see the
# corrective micro-cut's own deliverable report).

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
	print("[TEST] Initializing Cut 3 Hero Moment 3 (Fortress Intro) Test...")

	var arena = _new_arena()
	await process_frame
	await process_frame

	# --------------------------------------------------------------------------
	# Aspect ratio preservation setup (static, doesn't depend on phase).
	# --------------------------------------------------------------------------
	print("\n--- TEST: ALL THREE PANELS PRESERVE ASPECT RATIO REGARDLESS OF BOX SHAPE ---")
	for panel in [arena.hm3_panel_1, arena.hm3_panel_2, arena.hm3_panel_3]:
		if panel.stretch_mode != TextureRect.STRETCH_KEEP_ASPECT_CENTERED:
			_fail("Every HM3 panel should use STRETCH_KEEP_ASPECT_CENTERED to preserve its own aspect ratio!")
			return
		if panel.expand_mode != TextureRect.EXPAND_IGNORE_SIZE:
			_fail("Every HM3 panel should use EXPAND_IGNORE_SIZE so its aspect ratio isn't distorted by its box!")
			return
	# Panel 3 is the wide/panoramic image -- its box must be noticeably wider
	# than tall, distinct from panels 1/2's more square upper boxes.
	var p3_w = arena.hm3_panel_3.anchor_right - arena.hm3_panel_3.anchor_left
	var p3_h = arena.hm3_panel_3.anchor_bottom - arena.hm3_panel_3.anchor_top
	if p3_w <= p3_h:
		_fail("Panel 3's box should be wide/panoramic (width anchor span > height), got w=%.2f h=%.2f!" % [p3_w, p3_h])
		return
	# Panels 1 and 2 must sit side by side in the upper screen, Panel 3 below both.
	if arena.hm3_panel_1.anchor_right > arena.hm3_panel_2.anchor_left:
		_fail("Panel 1 and Panel 2 should sit side by side (Panel 1 right edge <= Panel 2 left edge)!")
		return
	if arena.hm3_panel_3.anchor_top < arena.hm3_panel_1.anchor_bottom:
		_fail("Panel 3 should sit below Panels 1/2 (Panel 3 top >= Panel 1/2 bottom)!")
		return
	print("[TEST PASS] All three panels preserve aspect ratio; layout is side-by-side upper pair + wide lower panel.")

	# --------------------------------------------------------------------------
	# Start Hero Moment 3 and confirm the COLLAPSE phase + input lock. The
	# overlay must start fully TRANSPARENT (never opaque black) so the vortex
	# stays visible from the very first frame of the presentation.
	# --------------------------------------------------------------------------
	print("\n--- TEST: HERO MOMENT 3 STARTS IN COLLAPSE, VORTEX VISIBLE, NO BLACK BACKDROP ---")
	arena.current_stage = arena.StageID.STAGE_3_HYPERSPACE
	arena._on_stage_completed()
	if arena.hm3_phase != arena.HM3Phase.COLLAPSE:
		_fail("Hero Moment 3 should start in COLLAPSE phase, got %s!" % arena.hm3_phase)
		return
	if not arena.player.is_intro_locked:
		_fail("Player input should be locked during Hero Moment 3!")
		return
	if arena.hm3_overlay.color.a > 0.001:
		_fail("HM3Overlay must start fully TRANSPARENT -- the vortex must be visible from frame 1, no black backdrop!")
		return
	if arena.hm3_panel_1.visible or arena.hm3_panel_2.visible or arena.hm3_panel_3.visible:
		_fail("No comic panel should be visible yet during COLLAPSE!")
		return
	print("[TEST PASS] Hero Moment 3 starts in COLLAPSE with a fully transparent overlay (vortex visible) and no panels shown yet.")

	var panel_1_hold = arena.hm3_panel_1_hold
	var panel_3_hold = arena.hm3_panel_3_hold
	if panel_1_hold <= 0.0 or panel_3_hold <= 0.0:
		_fail("hm3_panel_1_hold/hm3_panel_3_hold should be computed from real audio lengths (got %.2f / %.2f)!" % [panel_1_hold, panel_3_hold])
		return

	# --------------------------------------------------------------------------
	# Drive the state machine tick by tick. Confirm: overlay stays transparent
	# (vortex visible) all the way through PANEL_3, panels ACCUMULATE (once
	# shown, a panel never goes invisible or gets its texture swapped again),
	# audio fires in order, then WHITEOUT ramps the overlay to fully opaque
	# WHITE (never black) before HANDOFF hands off to Fortress.
	# --------------------------------------------------------------------------
	print("\n--- TEST: PANELS ACCUMULATE OVER A VISIBLE VORTEX, THEN WHITEOUT (NO BLACK) ---")
	var step: float = 0.02
	var t_total: float = 0.0
	var seen_panel_1 := false
	var seen_panel_2 := false
	var seen_panel_3 := false
	var seen_whiteout := false
	var seen_handoff := false
	var panel_1_audio_ok := false
	var panel_3_audio_ok := false
	var max_overlay_alpha_before_whiteout: float = 0.0
	var saw_black_overlay := false
	var max_t: float = 12.0 # generous safety cap so a bug can't hang the test

	while arena.hm3_phase != arena.HM3Phase.NONE and t_total < max_t:
		arena._process(step)
		t_total += step

		var in_comic_phase = arena.hm3_phase in [arena.HM3Phase.COLLAPSE, arena.HM3Phase.PANEL_1, arena.HM3Phase.PANEL_2, arena.HM3Phase.PANEL_3]
		if in_comic_phase:
			max_overlay_alpha_before_whiteout = maxf(max_overlay_alpha_before_whiteout, arena.hm3_overlay.color.a)
			# A near-opaque overlay with near-zero color (black) during the
			# comic sequence would reproduce exactly the rejected "black
			# slideshow" bug -- explicitly guard against it.
			if arena.hm3_overlay.color.a > 0.5 and arena.hm3_overlay.color.r < 0.2:
				saw_black_overlay = true

		if arena.hm3_phase == arena.HM3Phase.PANEL_1 and not seen_panel_1:
			seen_panel_1 = true
			if arena.hm3_panel_1.texture != arena.tex_hm3_panel_1:
				_fail("PANEL_1 should show fortress_intro_1.png!")
				return
			if not arena.hm3_panel_1.visible:
				_fail("Panel 1 should be visible once PANEL_1 phase starts!")
				return
			if arena.audio_player.stream == arena.sound_tracking_device_activated:
				panel_1_audio_ok = true

		elif arena.hm3_phase == arena.HM3Phase.PANEL_2 and not seen_panel_2:
			if not seen_panel_1:
				_fail("PANEL_2 reached before PANEL_1 was ever observed -- wrong order!")
				return
			seen_panel_2 = true
			if arena.hm3_panel_2.texture != arena.tex_hm3_panel_2:
				_fail("PANEL_2 should show fortress_intro_2.png!")
				return
			if not arena.hm3_panel_1.visible:
				_fail("Panel 1 must STILL be visible once Panel 2 appears -- panels accumulate, they don't replace each other!")
				return

		elif arena.hm3_phase == arena.HM3Phase.PANEL_3 and not seen_panel_3:
			if not seen_panel_2:
				_fail("PANEL_3 reached before PANEL_2 was ever observed -- wrong order!")
				return
			seen_panel_3 = true
			if arena.hm3_panel_3.texture != arena.tex_hm3_panel_3:
				_fail("PANEL_3 should show fortress_intro_3.png!")
				return
			if not arena.hm3_panel_1.visible or not arena.hm3_panel_2.visible:
				_fail("Panels 1 AND 2 must STILL be visible once Panel 3 appears -- all three accumulate!")
				return
			if arena.audio_player.stream == arena.sound_music_in:
				panel_3_audio_ok = true

		elif arena.hm3_phase == arena.HM3Phase.WHITEOUT and not seen_whiteout:
			if not seen_panel_3:
				_fail("WHITEOUT reached before PANEL_3 was ever observed -- wrong order!")
				return
			if not (arena.hm3_panel_1.visible and arena.hm3_panel_2.visible and arena.hm3_panel_3.visible):
				_fail("All three panels should still be visible (behind the whitening overlay) entering WHITEOUT!")
				return
			seen_whiteout = true

		elif arena.hm3_phase == arena.HM3Phase.HANDOFF and not seen_handoff:
			if not seen_whiteout:
				_fail("HANDOFF reached before WHITEOUT was ever observed -- wrong order!")
				return
			if arena.hm3_overlay.color.a < 0.99 or arena.hm3_overlay.color.r < 0.99 or arena.hm3_overlay.color.g < 0.99 or arena.hm3_overlay.color.b < 0.99:
				_fail("HANDOFF should be reached at FULL WHITE, got color=%s!" % arena.hm3_overlay.color)
				return
			seen_handoff = true

	if not (seen_panel_1 and seen_panel_2 and seen_panel_3 and seen_whiteout and seen_handoff):
		_fail("Did not observe all phases (panel1=%s panel2=%s panel3=%s whiteout=%s handoff=%s)!" % [seen_panel_1, seen_panel_2, seen_panel_3, seen_whiteout, seen_handoff])
		return
	print("[TEST PASS] Phases progress in order: COLLAPSE -> PANEL_1 -> PANEL_2 -> PANEL_3 -> WHITEOUT -> HANDOFF, panels accumulating throughout.")

	if saw_black_overlay:
		_fail("Overlay went opaque-and-black at some point during the comic sequence -- the rejected black-slideshow bug is back!")
		return
	if max_overlay_alpha_before_whiteout > 0.01:
		_fail("Overlay should stay fully transparent (vortex+comic visible) until WHITEOUT begins, got max alpha %.3f during the comic sequence!" % max_overlay_alpha_before_whiteout)
		return
	print("[TEST PASS] Overlay stayed fully transparent (vortex + comic visible, no black backdrop) for the entire comic sequence.")
	print("[TEST PASS] Whiteout reaches full opaque WHITE (never black) before handing off.")

	# --------------------------------------------------------------------------
	# Audio order preserved.
	# --------------------------------------------------------------------------
	if not panel_1_audio_ok:
		_fail("tracking_device_activated.wav should have played during PANEL_1!")
		return
	if not panel_3_audio_ok:
		_fail("music_in.wav should have played during PANEL_3!")
		return
	print("[TEST PASS] tracking_device_activated.wav played during PANEL_1, music_in.wav played during PANEL_3.")

	# --------------------------------------------------------------------------
	# Total presentation duration lands in a sane range (spec target ~6-8s,
	# explicitly allowed to be adjusted slightly; the whiteout bridge adds a
	# small amount of extra time).
	# --------------------------------------------------------------------------
	print("\n--- TEST: TOTAL PRESENTATION DURATION IS SANE (~6-9.5s) ---")
	if t_total >= max_t:
		_fail("Hero Moment 3 never reached NONE phase within %.1fs safety cap -- presentation is hanging!" % max_t)
		return
	if t_total < 5.5 or t_total > 9.5:
		_fail("Hero Moment 3 total duration %.2fs is outside the sane ~6-9.5s window!" % t_total)
		return
	print("[TEST PASS] Hero Moment 3 total duration is %.2fs (within the ~6-9.5s window)." % t_total)

	# --------------------------------------------------------------------------
	# Ends via the existing _transition_to_fortress() -- scene switches to
	# FortressStage exactly once, cleanly.
	# --------------------------------------------------------------------------
	print("\n--- TEST: HERO MOMENT 3 HANDS OFF TO FORTRESS CLEANLY ---")
	await process_frame
	await process_frame
	await process_frame
	if not current_scene:
		_fail("No scene switch occurred after Hero Moment 3 completed!")
		return
	var cur_script = current_scene.get_script()
	if not cur_script or cur_script.resource_path != "res://src/fortress_stage.gd":
		_fail("Hero Moment 3 should hand off to FortressStage, got %s!" % current_scene)
		return
	var fortress = current_scene
	print("[TEST PASS] Hero Moment 3 hands off cleanly to res://src/fortress_stage.tscn.")

	# --------------------------------------------------------------------------
	# Fortress side: white->Fortress bridge (EntryWhiteout starts fully
	# opaque white, matching the color HM3 ends on, then fades away), STAGE 4
	# title, red combat shield, partys_over.wav, single authoritative BSO
	# start.
	# --------------------------------------------------------------------------
	print("\n--- TEST: FORTRESS FADES IN FROM WHITE (NO BLACK), TITLE, RED SHIELD, PARTY'S OVER, SINGLE BSO START ---")
	if not fortress.entry_whiteout:
		_fail("Fortress should have an EntryWhiteout overlay, matching the color HM3's final whiteout frame ends on!")
		return
	# NOTE: by this point several real process_frame ticks have already
	# elapsed (needed to let change_scene_to_file's deferred switch resolve),
	# so the fade may already be partway through -- the fresh, zero-elapsed-
	# time instantiation below (fortress2) is what proves it STARTS fully
	# opaque. Here we only need to confirm it reaches fully transparent.
	await create_timer(fortress.FORTRESS_ENTRY_WHITEOUT_FADE_DURATION + 0.3).timeout
	if fortress.entry_whiteout.color.a > 0.01:
		_fail("Fortress EntryWhiteout should have faded to fully transparent shortly after entry, got alpha %.3f!" % fortress.entry_whiteout.color.a)
		return
	print("[TEST PASS] Fortress's white entry overlay fades to fully transparent shortly after entry -- no black frame in between.")

	for i in range(3):
		fortress._process(0.016)
	if not fortress.stage_label.text.contains("STAGE 4") or not fortress.stage_label.text.contains("FORTRESS RUN"):
		_fail("Fortress stage_label should read 'STAGE 4 / FORTRESS RUN', got '%s'!" % fortress.stage_label.text)
		return
	print("[TEST PASS] Fortress presents 'STAGE 4 / FORTRESS RUN'.")

	if not fortress.player.current_shield_visual:
		_fail("Fortress player should have a current_shield_visual!")
		return
	var shield = fortress.player.current_shield_visual
	if shield.base_field_color != fortress.FORTRESS_SHIELD_BASE_COLOR:
		_fail("Fortress shield base_field_color should be the red override, got %s!" % shield.base_field_color)
		return
	if not fortress.player.is_shield_active:
		_fail("Red shield override must not change shield activation -- shield should still be ACTIVE by default!")
		return
	if fortress.player.current_hull != fortress.player.max_hull:
		_fail("Red shield override must not change Hull -- gameplay stats must be untouched!")
		return
	print("[TEST PASS] Fortress shield is visually RED, with Shield/Hull gameplay stats unchanged.")

	if not fortress.rayfan_sfx_player or fortress.rayfan_sfx_player.stream != fortress.sound_partys_over:
		_fail("partys_over.wav should have played via rayfan_sfx_player shortly after Fortress music start!")
		return
	print("[TEST PASS] partys_over.wav played once, shortly after Fortress BSO start.")

	var music_stream_player_count = 0
	for child in fortress.get_children():
		if child is AudioStreamPlayer and child.stream == fortress.music_player.stream:
			music_stream_player_count += 1
	if music_stream_player_count != 1 or not fortress.music_player.playing:
		_fail("Fortress BSO should be playing from exactly ONE AudioStreamPlayer, found %d (playing=%s)!" % [music_stream_player_count, fortress.music_player.playing])
		return
	print("[TEST PASS] Fortress BSO started exactly once, from a single authoritative AudioStreamPlayer.")

	# --------------------------------------------------------------------------
	# Direct Fortress debug entry: no Hero-Moment-3 dependency, and the
	# self-fade must be brief (not an unwanted long white screen).
	# --------------------------------------------------------------------------
	print("\n--- TEST: DIRECT FORTRESS ENTRY HAS NO HERO-MOMENT-3 DEPENDENCY, BRIEF FADE ONLY ---")
	var fortress_scene = load("res://src/fortress_stage.tscn")
	var fortress2 = fortress_scene.instantiate()
	root.add_child(fortress2)
	# add_child() runs _ready() synchronously, with zero frames/tween-time
	# elapsed -- this is the reliable point to prove the fade STARTS fully
	# opaque white (the fortress-via-HM3 check above can only prove it ENDS
	# transparent, since several real frames necessarily elapse first while
	# waiting for change_scene_to_file's deferred switch to resolve).
	if not fortress2.entry_whiteout or fortress2.entry_whiteout.color.a < 0.99:
		_fail("Fortress should begin with EntryWhiteout fully opaque white!")
		return
	await process_frame
	await process_frame
	if not fortress2.music_player or not fortress2.music_player.playing:
		_fail("Direct Fortress entry should start its own music, independent of Hero Moment 3!")
		return
	if not fortress2.stage_label.text.contains("STAGE 4"):
		_fail("Direct Fortress entry should present 'STAGE 4' title without Hero Moment 3 ever running!")
		return
	if not fortress2.player.current_shield_visual or fortress2.player.current_shield_visual.base_field_color != fortress2.FORTRESS_SHIELD_BASE_COLOR:
		_fail("Direct Fortress entry should initialize the red shield without Hero Moment 3 ever running!")
		return
	if not fortress2.player.is_shield_active:
		_fail("Direct Fortress entry should initialize with Shield ACTIVE, same as before this cut!")
		return
	if fortress2.FORTRESS_ENTRY_WHITEOUT_FADE_DURATION > 0.6:
		_fail("Direct Fortress entry's self-fade should be brief, not an unwanted long white screen (got %.2fs)!" % fortress2.FORTRESS_ENTRY_WHITEOUT_FADE_DURATION)
		return
	await create_timer(fortress2.FORTRESS_ENTRY_WHITEOUT_FADE_DURATION + 0.2).timeout
	if fortress2.entry_whiteout.color.a > 0.01:
		_fail("Direct Fortress entry's whiteout should also fade away promptly!")
		return
	print("[TEST PASS] Direct Fortress debug entry initializes music/title/red-shield/gameplay correctly with zero Hero-Moment-3 dependency, and its own self-fade is brief.")
	fortress2.queue_free()

	print("\n========================================================")
	print("ALL CUT 3 HERO MOMENT 3 (FORTRESS INTRO) TESTS PASSED.")
	print("REMINDER: automated coverage validates STATE/TIMING/ORDERING only.")
	print("A manual visual pass of the real Stage3->Fortress transition is")
	print("still required to confirm the composition actually reads well.")
	print("========================================================")
	quit(0)
