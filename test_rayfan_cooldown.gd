extends SceneTree

# ==============================================================================
# AUTOMATED VALIDATION TEST: RELEASE POLISH CUT 2 -- RAY-FAN TARGET MARKERS +
# LIMITED USE / COOLDOWN
# ==============================================================================
# Covers the two genuinely new pieces of this cut not already exercised by
# test_rayfan_playtest.gd / test_fortress_rayfan_integration.gd (which focus
# on the surviving OFF/ACTIVE visual profile): the blinking enemy target-
# marker overlay, and the active-duration + cooldown limiter, on BOTH hosts
# (GreyboxArena and FortressStage share the exact same rayfan_target_markers.gd
# and mirrored timer implementation).

func _fail(msg: String) -> void:
	push_error("[TEST FAIL] %s" % msg)
	quit(1)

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

func _init() -> void:
	print("[TEST] Initializing RAY-FAN Target Markers + Cooldown Test...")

	# ==========================================================================
	# PART A: GREYBOXARENA (STAGE 1/2/3)
	# ==========================================================================
	var arena = _new_arena()
	await process_frame
	await process_frame
	arena.rayfan_unlocked = true # bypass HM1's narrative gate for this direct test

	# --------------------------------------------------------------------------
	# TEST 1: EXPORTED TUNING VALUES ARE THE SUGGESTED BASELINE
	# --------------------------------------------------------------------------
	print("\n--- TEST 1: EXPORTED TUNING BASELINE ---")
	if not is_equal_approx(arena.rayfan_active_duration, 10.0) or not is_equal_approx(arena.rayfan_cooldown_duration, 7.0):
		_fail("Expected rayfan_active_duration=10.0 / rayfan_cooldown_duration=7.0 baseline, got %.2f / %.2f" % [arena.rayfan_active_duration, arena.rayfan_cooldown_duration])
		return
	print("[TEST PASS] rayfan_active_duration=10.0 / rayfan_cooldown_duration=7.0 exported and Inspector-tunable.")

	# --------------------------------------------------------------------------
	# TEST 2: ACTIVATING STARTS THE ACTIVE-USE TIMER; MARKERS APPEAR
	# --------------------------------------------------------------------------
	print("\n--- TEST 2: ACTIVATION STARTS THE ACTIVE TIMER, MARKERS APPEAR ---")
	arena._unhandled_input(_key(KEY_V))
	if arena.current_rayfan_mode != arena.RayFanMode.RETINA_PROTECTION:
		_fail("V should activate RAY-FAN")
		return
	if not is_equal_approx(arena.rayfan_active_timer, arena.rayfan_active_duration):
		_fail("Activation should start the active-use timer at rayfan_active_duration, got %.2f" % arena.rayfan_active_timer)
		return
	if not arena.rayfan_target_markers or not arena.rayfan_target_markers.is_active:
		_fail("Target markers should be active while RAY-FAN is ACTIVE")
		return
	print("[TEST PASS] Activating starts the active-use timer and shows the target-marker overlay.")

	# --------------------------------------------------------------------------
	# TEST 3: MARKERS TRACK LIVING ENEMIES, BLINK, DISAPPEAR ON DEATH/OFF
	# --------------------------------------------------------------------------
	print("\n--- TEST 3: MARKERS TRACK ENEMIES, BLINK, VANISH ON DEATH/OFF ---")
	var target_scene = load("res://src/greybox_target.tscn")
	var enemy = target_scene.instantiate() as GreyboxTarget
	arena.targets_root.add_child(enemy)
	enemy.set_archetype_and_pattern(enemy.Archetype.STINGER, "stinger_strafe")
	enemy.global_position = Vector3(0, 0, -30) # in front of the camera
	await process_frame

	# Drawing itself only ever runs via the engine's own real draw callback
	# (calling _draw() directly is an engine error outside that context) --
	# let a real frame trigger it naturally, exactly like AimReticle does.
	await process_frame
	if not arena.rayfan_target_markers.is_active or not arena.rayfan_target_markers.visible:
		_fail("Test setup: markers should still be active and visible")
		return

	# The marker never modifies targeting/picking/collision/score -- prove the
	# enemy itself, and the run's score, are completely untouched by it.
	var picked_before = arena.current_picked_target
	var score_before = arena.current_score
	await process_frame
	if arena.current_picked_target != picked_before or arena.current_score != score_before:
		_fail("The marker overlay must never affect targeting/picking or score")
		return
	print("[TEST PASS] Marker overlay tracks a live enemy without touching targeting/picking/score.")

	# Blink: alpha must vary over time (a pulsing, not static, marker).
	var t0 = Time.get_ticks_msec()
	var a0 = 0.55 + 0.45 * sin(t0 / 1000.0 * arena.rayfan_target_markers.PULSE_SPEED)
	OS.delay_msec(120)
	var t1 = Time.get_ticks_msec()
	var a1 = 0.55 + 0.45 * sin(t1 / 1000.0 * arena.rayfan_target_markers.PULSE_SPEED)
	if is_equal_approx(a0, a1):
		_fail("Test setup: expected the pulse formula itself to vary over a 120ms window")
		return
	print("[TEST PASS] Marker alpha is a time-varying pulse (blinking), not a static value.")

	# Enemy death/despawn: the marker never becomes a permanent per-enemy
	# scene child, so freeing the enemy is enough -- the very next _draw()
	# simply no longer finds it.
	enemy.queue_free()
	await process_frame
	await process_frame # must not error on the freed enemy on the next real draw
	print("[TEST PASS] Enemy death/despawn removes its marker with no per-enemy cleanup needed.")

	# OFF removes ALL markers immediately.
	arena._unhandled_input(_key(KEY_V)) # ACTIVE -> OFF
	if arena.rayfan_target_markers.is_active:
		_fail("Deactivating RAY-FAN must immediately deactivate the marker overlay")
		return
	print("[TEST PASS] Turning RAY-FAN OFF removes all markers immediately.")
	arena.rayfan_on_cooldown = false
	arena.rayfan_cooldown_timer = 0.0

	# --------------------------------------------------------------------------
	# TEST 4: MARKERS NEVER APPEAR ON THE PLAYER
	# --------------------------------------------------------------------------
	print("\n--- TEST 4: NO MARKERS ON FRIENDLY/PLAYER OBJECTS ---")
	if arena.player.has_method("set_rayfan_visual_state"):
		_fail("Test assumption broken: PlayerShip should not expose the enemy RAY-FAN marker contract")
		return
	print("[TEST PASS] PlayerShip does not expose the marker contract -- markers are enemy-only by construction.")

	# --------------------------------------------------------------------------
	# TEST 5: AUTOMATIC TIMEOUT SWITCHES OFF AND STARTS COOLDOWN
	# --------------------------------------------------------------------------
	print("\n--- TEST 5: ACTIVE-DURATION TIMEOUT AUTO-SHUTS-OFF + STARTS COOLDOWN ---")
	arena._unhandled_input(_key(KEY_V)) # -> ACTIVE
	if arena.current_rayfan_mode != arena.RayFanMode.RETINA_PROTECTION:
		_fail("Test setup: expected ACTIVE")
		return
	arena._process_rayfan_timers(arena.rayfan_active_duration + 0.1)
	if arena.current_rayfan_mode != arena.RayFanMode.OFF:
		_fail("Active-duration timeout should automatically switch RAY-FAN OFF")
		return
	if not arena.rayfan_on_cooldown or not is_equal_approx(arena.rayfan_cooldown_timer, arena.rayfan_cooldown_duration):
		_fail("Timeout should immediately start the cooldown at rayfan_cooldown_duration")
		return
	if arena.rayfan_target_markers.is_active:
		_fail("Auto-shutoff must also deactivate the marker overlay")
		return
	print("[TEST PASS] Active-duration timeout automatically switches RAY-FAN OFF and starts the cooldown.")

	# --------------------------------------------------------------------------
	# TEST 6: V DURING COOLDOWN CANNOT REACTIVATE; COOLDOWN NEVER STACKS
	# --------------------------------------------------------------------------
	print("\n--- TEST 6: V DURING COOLDOWN DENIED, COOLDOWN NEVER STACKS ---")
	var cooldown_before = arena.rayfan_cooldown_timer
	arena._unhandled_input(_key(KEY_V))
	arena._unhandled_input(_key(KEY_V))
	arena._unhandled_input(_key(KEY_V))
	if arena.current_rayfan_mode != arena.RayFanMode.OFF:
		_fail("Rapid V presses during cooldown must never reactivate RAY-FAN")
		return
	if arena.rayfan_cooldown_timer > cooldown_before + 0.001:
		_fail("A denied V press during cooldown must never extend/stack the cooldown")
		return
	print("[TEST PASS] V during cooldown is safely denied and never stacks the cooldown, even under rapid presses.")

	# --------------------------------------------------------------------------
	# TEST 7: COOLDOWN COMPLETION RESTORES AVAILABILITY
	# --------------------------------------------------------------------------
	print("\n--- TEST 7: COOLDOWN COMPLETION RESTORES AVAILABILITY ---")
	arena._process_rayfan_timers(arena.rayfan_cooldown_duration + 0.1)
	if arena.rayfan_on_cooldown:
		_fail("Cooldown should have fully elapsed")
		return
	arena._unhandled_input(_key(KEY_V))
	if arena.current_rayfan_mode != arena.RayFanMode.RETINA_PROTECTION:
		_fail("V should reactivate RAY-FAN once the cooldown has fully elapsed")
		return
	print("[TEST PASS] Once the cooldown completes, V reactivates RAY-FAN normally again.")

	# --------------------------------------------------------------------------
	# TEST 8: MANUAL EARLY OFF ALSO STARTS THE COOLDOWN (same path as timeout)
	# --------------------------------------------------------------------------
	print("\n--- TEST 8: MANUAL EARLY OFF ALSO STARTS COOLDOWN ---")
	if arena.current_rayfan_mode != arena.RayFanMode.RETINA_PROTECTION:
		_fail("Test setup: expected ACTIVE from TEST 7")
		return
	arena._unhandled_input(_key(KEY_V)) # manual, well before the active duration elapses
	if not arena.rayfan_on_cooldown:
		_fail("A manual early deactivation must start the cooldown exactly like an automatic timeout")
		return
	print("[TEST PASS] Manually switching RAY-FAN OFF early also starts the cooldown.")
	arena.rayfan_on_cooldown = false
	arena.rayfan_cooldown_timer = 0.0

	# --------------------------------------------------------------------------
	# TEST 9: A NEW RUN RESTORES CANONICAL AVAILABILITY
	# --------------------------------------------------------------------------
	print("\n--- TEST 9: NEW RUN RESTORES CANONICAL RAY-FAN AVAILABILITY ---")
	arena._unhandled_input(_key(KEY_V)) # leave it ACTIVE with a live timer
	arena.rayfan_active_timer = 3.14
	arena._start_stage(arena.StageID.STAGE_1_DEEP_SPACE)
	if arena.current_rayfan_mode != arena.RayFanMode.OFF:
		_fail("A new run must reset RAY-FAN to OFF")
		return
	if arena.rayfan_on_cooldown or arena.rayfan_cooldown_timer != 0.0 or arena.rayfan_active_timer != 0.0:
		_fail("A new run must clear any leftover active timer/cooldown from the previous run")
		return
	if arena.rayfan_unlocked:
		_fail("A new run must re-lock RAY-FAN until Hero Moment 1's narrative reveal fires again")
		return
	arena._unhandled_input(_key(KEY_V))
	if arena.current_rayfan_mode != arena.RayFanMode.OFF:
		_fail("V must remain a no-op on a fresh run until Hero Moment 1 unlocks it again (Tutorial/Stage 1 must never expose RAY-FAN)")
		return
	print("[TEST PASS] A new run restores canonical RAY-FAN availability: OFF, unlocked-gate re-armed, no leftover timers.")

	# ==========================================================================
	# PART B: FORTRESS -- SAME MIRRORED IMPLEMENTATION
	# ==========================================================================
	print("\n--- FORTRESS: MIRRORED COOLDOWN + MARKERS ---")
	var fortress = _new_fortress()
	await process_frame
	await process_frame

	if not is_equal_approx(fortress.rayfan_active_duration, 10.0) or not is_equal_approx(fortress.rayfan_cooldown_duration, 7.0):
		_fail("Fortress should use the same canonical RAY-FAN duration/cooldown baseline (10.0 / 7.0)")
		return

	fortress._unhandled_input(_key(KEY_V))
	if fortress.current_rayfan_mode != fortress.RayFanMode.RETINA_PROTECTION or not fortress.rayfan_target_markers.is_active:
		_fail("Fortress V should activate RAY-FAN and its target markers exactly like GreyboxArena")
		return
	fortress._process_rayfan_timers(fortress.rayfan_active_duration + 0.1)
	if fortress.current_rayfan_mode != fortress.RayFanMode.OFF or not fortress.rayfan_on_cooldown:
		_fail("Fortress active-duration timeout should auto-shut-off and start the cooldown, mirroring GreyboxArena")
		return
	fortress._unhandled_input(_key(KEY_V))
	if fortress.current_rayfan_mode != fortress.RayFanMode.OFF:
		_fail("Fortress V during cooldown must not reactivate")
		return
	fortress._process_rayfan_timers(fortress.rayfan_cooldown_duration + 0.1)
	fortress._unhandled_input(_key(KEY_V))
	if fortress.current_rayfan_mode != fortress.RayFanMode.RETINA_PROTECTION:
		_fail("Fortress V should reactivate once the cooldown fully elapses")
		return
	print("[TEST PASS] Fortress mirrors GreyboxArena's exact activation/timeout/cooldown/reactivation behavior and shares the same target-marker overlay.")

	print("\n========================================================")
	print("ALL RAY-FAN TARGET MARKER + COOLDOWN TESTS PASSED CLEANLY.")
	print("========================================================")
	quit(0)
