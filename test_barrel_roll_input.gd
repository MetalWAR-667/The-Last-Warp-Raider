extends SceneTree

# ==============================================================================
# RC1 BUGFIX -- SHIFT BARREL ROLL LOOP
# ==============================================================================
# Barrel roll must be edge-triggered: exactly one roll per key-DOWN, for Q, E,
# and Shift alike. A held (or engine-misreported) Shift must never repeatedly
# retrigger the roll. Godot 4.7 reports modifier keys unreliably through
# Input.is_key_pressed()/is_action_pressed(), so the request is captured from
# key events instead of polled.

func _key(code: int, pressed: bool, echo: bool = false) -> InputEventKey:
	var e := InputEventKey.new()
	e.pressed = pressed
	e.keycode = code
	e.echo = echo
	return e

func _fail(msg: String) -> void:
	push_error("[TEST FAIL] %s" % msg)
	quit(1)

func _new_ship() -> PlayerShip:
	var ship = load("res://src/player_ship.tscn").instantiate()
	root.add_child(ship)
	return ship

# Runs `seconds` of roll processing with NO new key events, returning the number
# of NEW roll starts (rising edge of is_barrel_rolling).
func _sim(ship: PlayerShip, seconds: float, step: float = 0.05) -> int:
	var starts := 0
	var t := 0.0
	while t < seconds:
		var was := ship.is_barrel_rolling
		ship._handle_barrel_roll_input(step)
		if ship.is_barrel_rolling and not was:
			starts += 1
		t += step
	return starts

func _reset(ship: PlayerShip) -> void:
	ship.is_barrel_rolling = false
	ship.barrel_roll_timer = 0.0
	ship.barrel_roll_cooldown = 0.0
	ship._barrel_roll_requested = false

func _init() -> void:
	print("[TEST] Barrel roll input contract (Q / E / Shift edge-triggered)...")
	var ship = _new_ship()
	await process_frame

	print("\n--- TEST 1: Q -> ONE ROLL ---")
	_reset(ship)
	ship._unhandled_input(_key(KEY_Q, true))
	var q_starts := _sim(ship, 3.0)
	if q_starts != 1:
		_fail("Q should start exactly one roll, got %d" % q_starts)
		return
	print("[TEST PASS] Q -> exactly one roll.")

	print("\n--- TEST 2: E -> ONE ROLL ---")
	_reset(ship)
	ship._unhandled_input(_key(KEY_E, true))
	var e_starts := _sim(ship, 3.0)
	if e_starts != 1:
		_fail("E should start exactly one roll, got %d" % e_starts)
		return
	print("[TEST PASS] E -> exactly one roll.")

	print("\n--- TEST 3: SHIFT TAP -> ONE ROLL ---")
	_reset(ship)
	ship._unhandled_input(_key(KEY_SHIFT, true))
	ship._unhandled_input(_key(KEY_SHIFT, false))
	var shift_starts := _sim(ship, 3.0)
	if shift_starts != 1:
		_fail("Shift tap should start exactly one roll, got %d" % shift_starts)
		return
	print("[TEST PASS] Shift tap -> exactly one roll.")

	print("\n--- TEST 4: HELD SHIFT DOES NOT RETRIGGER ---")
	_reset(ship)
	ship._unhandled_input(_key(KEY_SHIFT, true)) # press once, never release
	var held_starts := _sim(ship, 5.0)            # 5s >> cooldown (1.0s)
	if held_starts != 1:
		_fail("Held Shift must not retrigger; expected 1 roll over 5s, got %d" % held_starts)
		return
	print("[TEST PASS] Held Shift does not retrigger (%d roll over 5s)." % held_starts)

	print("\n--- TEST 5: RELEASE + REPRESS -> ONE MORE ROLL ---")
	ship._unhandled_input(_key(KEY_SHIFT, false))
	ship._unhandled_input(_key(KEY_SHIFT, true))
	var second_starts := _sim(ship, 3.0)
	if second_starts != 1:
		_fail("Repress after release should trigger exactly one more roll, got %d" % second_starts)
		return
	print("[TEST PASS] Release + repress triggers exactly one more roll.")

	print("\n--- TEST 6: ECHO (OS KEY-REPEAT) DOES NOT TRIGGER ---")
	_reset(ship)
	ship._unhandled_input(_key(KEY_SHIFT, true, true))
	var echo_starts := _sim(ship, 3.0)
	if echo_starts != 0:
		_fail("Echo key events must not trigger a roll, got %d" % echo_starts)
		return
	print("[TEST PASS] Echo/repeat key events do not trigger a roll.")

	print("\n--- TEST 7: SHIFT NOT POLLED VIA HELD-STATE APIS ---")
	var src := FileAccess.get_file_as_string("res://src/player_ship.gd")
	if src.find("is_key_pressed(KEY_SHIFT)") != -1 or src.find("is_physical_key_pressed(KEY_SHIFT)") != -1:
		_fail("player_ship.gd must not poll Shift through held-state input APIs")
		return
	print("[TEST PASS] Shift is not polled through held-state input APIs.")

	print("\n========================================================")
	print("ALL BARREL ROLL INPUT CONTRACT TESTS PASSED CLEANLY.")
	print("========================================================")
	quit(0)
