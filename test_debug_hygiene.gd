extends SceneTree

# ==============================================================================
# AUTOMATED VALIDATION TEST: RELEASE POLISH CUT 2 -- DEBUG HYGIENE (F11)
# ==============================================================================
# Every retained developer-only shortcut in GreyboxArena and FortressStage now
# checks one explicit authority (debug_mode_enabled, toggled by F11) instead
# of being reachable during normal play. Covers: default OFF on launch, F11
# toggling it, retained shortcuts doing nothing while OFF and working while
# ON, F11 not interfering with normal input (ESC/V), and that F11 OFF hides
# any debug overlay left visible.

func _key(keycode: int) -> InputEventKey:
	var ev = InputEventKey.new()
	ev.pressed = true
	ev.keycode = keycode
	return ev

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
	print("[TEST] Initializing Release Polish Cut 2 -- Debug Hygiene (F11) Test...")

	# ==========================================================================
	# PART A: GREYBOXARENA
	# ==========================================================================
	var arena = _new_arena()
	await process_frame
	await process_frame

	# --------------------------------------------------------------------------
	# TEST 1: DEBUG MODE DEFAULTS OFF
	# --------------------------------------------------------------------------
	print("\n--- TEST 1: DEBUG MODE DEFAULTS OFF ---")
	if arena.debug_mode_enabled:
		_fail("debug_mode_enabled must default to false on launch")
		return
	print("[TEST PASS] debug_mode_enabled defaults to false.")

	# --------------------------------------------------------------------------
	# TEST 2: RETAINED SHORTCUTS DO NOTHING WHILE OFF
	# --------------------------------------------------------------------------
	print("\n--- TEST 2: RETAINED SHORTCUTS INERT WHILE DEBUG MODE OFF ---")
	var score_before = arena.current_score
	arena._unhandled_input(_key(KEY_F5)) # DEBUG-ONLY: +1000 score cheat
	if arena.current_score != score_before:
		_fail("F5 debug score cheat must do nothing while debug_mode_enabled is false")
		return
	var overlay_before = GreyboxTarget.debug_overlay_visible
	arena._unhandled_input(_key(KEY_F3)) # DEBUG-ONLY: diagnostic overlay toggle
	if GreyboxTarget.debug_overlay_visible != overlay_before:
		_fail("F3 debug overlay toggle must do nothing while debug_mode_enabled is false")
		return
	var stage_before = arena.is_isolated_test_mode
	arena._unhandled_input(_key(KEY_1)) # DEBUG-ONLY: isolated pattern test spawn
	if arena.is_isolated_test_mode != stage_before:
		_fail("Isolated-test debug key [1] must do nothing while debug_mode_enabled is false")
		return
	print("[TEST PASS] Retained debug shortcuts (F3/F5/isolated-test keys) are completely inert while debug_mode_enabled is false.")

	# --------------------------------------------------------------------------
	# TEST 3: F11 ENABLES RETAINED SHORTCUTS
	# --------------------------------------------------------------------------
	print("\n--- TEST 3: F11 ENABLES RETAINED SHORTCUTS ---")
	arena._unhandled_input(_key(KEY_F11))
	if not arena.debug_mode_enabled:
		_fail("F11 should toggle debug_mode_enabled to true")
		return
	arena._unhandled_input(_key(KEY_F5))
	if arena.current_score != score_before + 1000:
		_fail("F5 debug score cheat should work once debug_mode_enabled is true")
		return
	arena._unhandled_input(_key(KEY_F3))
	if GreyboxTarget.debug_overlay_visible == overlay_before:
		_fail("F3 debug overlay toggle should work once debug_mode_enabled is true")
		return
	print("[TEST PASS] F11 enables retained debug shortcuts (F3/F5 verified).")

	# --------------------------------------------------------------------------
	# TEST 4: F11 OFF DISABLES THEM AGAIN AND HIDES ANY VISIBLE OVERLAY
	# --------------------------------------------------------------------------
	print("\n--- TEST 4: F11 OFF DISABLES SHORTCUTS AGAIN, HIDES OVERLAYS ---")
	if not GreyboxTarget.debug_overlay_visible:
		_fail("Test setup: expected the F3 overlay to be visible from TEST 3")
		return
	arena._unhandled_input(_key(KEY_F11))
	if arena.debug_mode_enabled:
		_fail("A second F11 press should toggle debug_mode_enabled back to false")
		return
	if GreyboxTarget.debug_overlay_visible:
		_fail("Turning debug mode back off must hide any debug overlay left visible")
		return
	var score_before_2 = arena.current_score
	arena._unhandled_input(_key(KEY_F5))
	if arena.current_score != score_before_2:
		_fail("F5 must be inert again once debug_mode_enabled is false")
		return
	print("[TEST PASS] F11 OFF disables retained shortcuts again and hides any debug overlay.")

	# --------------------------------------------------------------------------
	# TEST 5: F11 NEVER INTERFERES WITH NORMAL GAME INPUT (ESC / V)
	# --------------------------------------------------------------------------
	print("\n--- TEST 5: F11 DOES NOT INTERFERE WITH NORMAL INPUT ---")
	arena._start_stage(arena.StageID.STAGE_1_DEEP_SPACE)
	arena.rayfan_unlocked = true
	arena._unhandled_input(_key(KEY_F11)) # toggle on
	arena._unhandled_input(_key(KEY_V))
	if arena.current_rayfan_mode != arena.RayFanMode.RETINA_PROTECTION:
		_fail("V should still activate RAY-FAN normally regardless of debug_mode_enabled")
		return
	if not arena._can_open_pause_menu():
		_fail("Test setup: Pause should be openable during normal gameplay")
		return
	arena._unhandled_input(_key(KEY_ESCAPE))
	if not arena.pause_menu.visible or not paused:
		_fail("ESC should still open Pause normally regardless of debug_mode_enabled")
		return
	arena._on_pause_resume_requested()
	arena._unhandled_input(_key(KEY_F11)) # toggle back off, clean state
	print("[TEST PASS] F11 never interferes with normal ESC/V input.")

	# --------------------------------------------------------------------------
	# TEST 6: NORMAL PLAYER HUD CONTAINS NO DEVELOPER/DEBUG MESSAGES
	# --------------------------------------------------------------------------
	print("\n--- TEST 6: NORMAL RAY-FAN ACTIVATION BANNER HAS NO DEBUG CONTENT ---")
	arena.banner_label.visible = false
	arena._unhandled_input(_key(KEY_V)) # -> ACTIVE (debug_mode_enabled is false here)
	if arena.banner_label.text.contains("WIRE") or arena.banner_label.text.contains("LENS") or arena.banner_label.text.contains("LAVA") or arena.banner_label.text.contains("NUM "):
		_fail("The normal player-facing RAY-FAN banner must not expose internal tuning values/Numpad hints, got: %s" % arena.banner_label.text)
		return
	if arena.rayfan_hud_label.visible:
		_fail("The Numpad-tuning developer HUD label must stay hidden while debug_mode_enabled is false")
		return
	print("[TEST PASS] The normal RAY-FAN activation banner is plain player-facing text; the developer tuning HUD stays hidden.")

	# ==========================================================================
	# PART B: FORTRESS -- SAME MIRRORED AUTHORITY
	# ==========================================================================
	print("\n--- FORTRESS: MIRRORED DEBUG HYGIENE ---")
	var fortress = _new_fortress()
	await process_frame
	await process_frame

	if fortress.debug_mode_enabled:
		_fail("Fortress debug_mode_enabled must also default to false")
		return
	if fortress.debug_compound_curve_enabled or fortress.mat_hull.get_shader_parameter("compound_curve_enabled"):
		_fail("Experimental ARC2 must default OFF in both script and shader")
		return
	fortress._unhandled_input(_key(KEY_G))
	if fortress.debug_compound_curve_enabled:
		_fail("ARC2 [G] must do nothing outside F11 debug mode")
		return
	var phase_before = fortress.final_phase
	fortress._unhandled_input(_key(KEY_C)) # DEBUG-ONLY: Core jump
	if fortress.final_phase != phase_before:
		_fail("Fortress [C] debug jump must do nothing while debug_mode_enabled is false")
		return
	fortress._unhandled_input(_key(KEY_F11))
	if not fortress.debug_mode_enabled:
		_fail("Fortress F11 should toggle debug_mode_enabled to true")
		return
	fortress._unhandled_input(_key(KEY_G))
	if not fortress.debug_compound_curve_enabled or not fortress.mat_hull.get_shader_parameter("compound_curve_enabled"):
		_fail("ARC2 [G] must activate only through the enabled debug route")
		return
	fortress._unhandled_input(_key(KEY_C))
	if fortress.final_phase != fortress.FortressFinalPhase.CORE_REVEAL:
		_fail("Fortress [C] debug jump should work once debug_mode_enabled is true")
		return
	fortress._unhandled_input(_key(KEY_F11))
	if fortress.debug_mode_enabled:
		_fail("A second F11 press should disable Fortress debug mode again")
		return
	if fortress.debug_compound_curve_enabled or fortress.mat_hull.get_shader_parameter("compound_curve_enabled"):
		_fail("Leaving F11 debug must clear ARC2 in script and shader")
		return
	print("[TEST PASS] Fortress mirrors the exact same F11 debug-mode authority (default OFF, gates [C], toggles cleanly).")

	print("\n========================================================")
	print("ALL DEBUG HYGIENE (F11) TESTS PASSED CLEANLY.")
	print("========================================================")
	quit(0)
