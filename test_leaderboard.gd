extends SceneTree

# HIGH SCORE + CREDITS CUT: Leaderboard persistence tests.
# Covers: factory fallback on missing/corrupt data, descending order,
# correct insertion position, cap at 10, tie rule (existing wins), safe
# persistence round-trip, and that reset-to-factory works on demand.

const TEST_SAVE_PATH: String = "user://top10_raiders.json"

func _delete_save_file() -> void:
	if FileAccess.file_exists(TEST_SAVE_PATH):
		DirAccess.remove_absolute(TEST_SAVE_PATH)

func _init() -> void:
	print("[TEST] Starting Leaderboard Test...")
	_delete_save_file()

	# =========================================================================
	# TEST 1: MISSING SAVE FILE FALLS BACK TO FACTORY DEFAULTS
	# =========================================================================
	print("\n--- TEST 1: MISSING FILE -> FACTORY DEFAULTS ---")
	var entries = Leaderboard.load_entries()
	if entries.size() != Leaderboard.FACTORY_ENTRIES.size():
		push_error("[TEST FAIL] Missing save file should fall back to factory defaults")
		quit(1)
		return
	if entries[0]["name"] != "MINTER" or entries[0]["score"] != 18000:
		push_error("[TEST FAIL] Factory defaults not in expected order/values")
		quit(1)
		return
	print("[TEST PASS] Missing save file safely falls back to factory defaults.")

	# =========================================================================
	# TEST 2: FACTORY DEFAULTS ARE ALREADY DESCENDING
	# =========================================================================
	print("\n--- TEST 2: FACTORY DEFAULTS DESCENDING ---")
	for i in range(entries.size() - 1):
		if entries[i]["score"] < entries[i + 1]["score"]:
			push_error("[TEST FAIL] Factory defaults are not in descending score order")
			quit(1)
			return
	print("[TEST PASS] Factory defaults are strictly descending.")

	# =========================================================================
	# TEST 3: CORRUPT JSON FALLS BACK SAFELY
	# =========================================================================
	print("\n--- TEST 3: CORRUPT SAVE DATA -> SAFE FALLBACK ---")
	var f = FileAccess.open(TEST_SAVE_PATH, FileAccess.WRITE)
	f.store_string("{ this is not valid json ][")
	f.close()
	var corrupt_entries = Leaderboard.load_entries()
	if corrupt_entries.size() != Leaderboard.FACTORY_ENTRIES.size():
		push_error("[TEST FAIL] Corrupt JSON did not fall back to factory defaults")
		quit(1)
		return
	print("[TEST PASS] Corrupt save data safely falls back to factory defaults, never blocks.")

	# =========================================================================
	# TEST 4: MALFORMED ENTRIES (missing fields) ARE SKIPPED, NOT CRASHED ON
	# =========================================================================
	print("\n--- TEST 4: MALFORMED ENTRIES SKIPPED SAFELY ---")
	f = FileAccess.open(TEST_SAVE_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify({"entries": [{"name": "OK", "score": 500}, {"bad": true}, {"name": "", "score": 100}]}))
	f.close()
	var malformed_entries = Leaderboard.load_entries()
	if malformed_entries.size() != 1 or malformed_entries[0]["name"] != "OK":
		push_error("[TEST FAIL] Malformed/empty entries should be skipped, valid ones kept")
		quit(1)
		return
	print("[TEST PASS] Malformed entries are safely skipped; valid entries survive.")
	_delete_save_file()

	# =========================================================================
	# TEST 5: QUALIFIES() -- FEWER THAN 10 ENTRIES ALWAYS QUALIFIES
	# =========================================================================
	print("\n--- TEST 5: QUALIFIES WITH < 10 ENTRIES ---")
	var few_entries: Array = [{"name": "A", "score": 100}]
	if not Leaderboard.qualifies(few_entries, 1):
		push_error("[TEST FAIL] Any score should qualify when fewer than MAX_ENTRIES exist")
		quit(1)
		return
	print("[TEST PASS] Any score qualifies when the board has fewer than 10 entries.")

	# =========================================================================
	# TEST 6: QUALIFIES() -- FULL BOARD REQUIRES BEATING LAST PLACE
	# =========================================================================
	print("\n--- TEST 6: QUALIFIES WITH FULL BOARD ---")
	var full_defaults = Leaderboard.get_factory_defaults()
	if Leaderboard.qualifies(full_defaults, 1500):
		push_error("[TEST FAIL] Score below last place should not qualify on a full board")
		quit(1)
		return
	if not Leaderboard.qualifies(full_defaults, 2001):
		push_error("[TEST FAIL] Score above last place should qualify on a full board")
		quit(1)
		return
	if Leaderboard.qualifies(full_defaults, 2000):
		push_error("[TEST FAIL] Exact tie with last place should NOT qualify (existing wins ties)")
		quit(1)
		return
	print("[TEST PASS] qualifies() correctly requires strictly beating last place on a full board.")

	# =========================================================================
	# TEST 7: TRY_INSERT() -- CORRECT POSITION, NAME CLEANUP, CAP AT 10
	# =========================================================================
	print("\n--- TEST 7: TRY_INSERT POSITION + CAP ---")
	var result = Leaderboard.try_insert(full_defaults, "newbie", 12000)
	if result["rank"] != 3: # below MINTER(18000)/SAM(15500)/MINJA(13000), above METAL(11000)
		push_error("[TEST FAIL] Expected insertion at rank 3, got %s" % result["rank"])
		quit(1)
		return
	if result["entries"][3]["name"] != "newbie":
		push_error("[TEST FAIL] Name should be preserved (trimmed/clamped) on insert")
		quit(1)
		return
	if result["entries"].size() != Leaderboard.MAX_ENTRIES:
		push_error("[TEST FAIL] Leaderboard should stay capped at MAX_ENTRIES after insert")
		quit(1)
		return
	if result["entries"][result["entries"].size() - 1]["name"] == "NISHIKADO":
		push_error("[TEST FAIL] Last place (NISHIKADO) should have been pushed out by the new entry")
		quit(1)
		return
	print("[TEST PASS] try_insert() inserts at the correct rank, cleans the name, and caps at 10.")

	# =========================================================================
	# TEST 8: TIE RULE -- EXISTING ENTRY WINS, NEW ONE GOES AFTER
	# =========================================================================
	print("\n--- TEST 8: TIE RULE (EXISTING WINS) ---")
	var tie_result = Leaderboard.try_insert(full_defaults, "TIER", 11000) # exact tie with METAL
	var metal_idx = -1
	var tier_idx = -1
	for i in range(tie_result["entries"].size()):
		if tie_result["entries"][i]["name"] == "METAL":
			metal_idx = i
		elif tie_result["entries"][i]["name"] == "TIER":
			tier_idx = i
	if metal_idx == -1 or tier_idx == -1 or tier_idx != metal_idx + 1:
		push_error("[TEST FAIL] On an exact tie, the existing entry must stay first and the new one directly after")
		quit(1)
		return
	print("[TEST PASS] Tie rule holds: existing entry keeps priority, new entry placed immediately after.")

	# =========================================================================
	# TEST 9: EMPTY NAME FALLS BACK TO 'SAM'; NAME LENGTH CLAMPED TO 10
	# =========================================================================
	print("\n--- TEST 9: EMPTY NAME FALLBACK + LENGTH CLAMP ---")
	var empty_name_result = Leaderboard.try_insert(full_defaults, "   ", 12500)
	if empty_name_result["entries"][empty_name_result["rank"]]["name"] != Leaderboard.FALLBACK_NAME:
		push_error("[TEST FAIL] Empty/whitespace name should fall back to '%s'" % Leaderboard.FALLBACK_NAME)
		quit(1)
		return
	var long_name_result = Leaderboard.try_insert(full_defaults, "WAYTOOLONGANAME", 12500)
	if long_name_result["entries"][long_name_result["rank"]]["name"].length() > Leaderboard.MAX_NAME_LENGTH:
		push_error("[TEST FAIL] Overlong name should be clamped to MAX_NAME_LENGTH")
		quit(1)
		return
	print("[TEST PASS] Empty name falls back to SAM; overlong names are clamped to 10 chars.")

	# =========================================================================
	# TEST 10: SAVE / LOAD ROUND-TRIP PERSISTS TO user://
	# =========================================================================
	print("\n--- TEST 10: SAVE/LOAD ROUND-TRIP ---")
	Leaderboard.save_entries(result["entries"])
	var reloaded = Leaderboard.load_entries()
	if reloaded.size() != result["entries"].size():
		push_error("[TEST FAIL] Reloaded entries size mismatch after save/load round-trip")
		quit(1)
		return
	var found_newbie = false
	for e in reloaded:
		if e["name"] == "newbie" and e["score"] == 12000:
			found_newbie = true
	if not found_newbie:
		push_error("[TEST FAIL] Saved entry did not survive the save/load round-trip")
		quit(1)
		return
	print("[TEST PASS] save_entries()/load_entries() round-trip correctly through user://.")

	# =========================================================================
	# TEST 11: RESET TO FACTORY DEFAULTS
	# =========================================================================
	print("\n--- TEST 11: RESET TO FACTORY DEFAULTS ---")
	var reset_entries = Leaderboard.reset_to_factory_defaults()
	if reset_entries.size() != Leaderboard.FACTORY_ENTRIES.size() or reset_entries[0]["name"] != "MINTER":
		push_error("[TEST FAIL] reset_to_factory_defaults() did not restore the factory board")
		quit(1)
		return
	var reloaded_after_reset = Leaderboard.load_entries()
	if reloaded_after_reset[0]["name"] != "MINTER":
		push_error("[TEST FAIL] Factory reset did not persist to disk")
		quit(1)
		return
	print("[TEST PASS] reset_to_factory_defaults() restores and persists the factory board.")

	_delete_save_file()
	print("\n========================================================")
	print("ALL LEADERBOARD TESTS PASSED CLEANLY.")
	print("========================================================")
	quit(0)
