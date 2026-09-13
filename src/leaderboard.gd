extends RefCounted
class_name Leaderboard

# ==============================================================================
# HIGH SCORE + CREDITS CUT: minimal local Top 10 persistence.
# Plain JSON under user:// -- no profiles, no cloud, no encryption, no
# versioned save architecture. Callable as static functions from anywhere
# (Main Menu, in-run completion) without an autoload/singleton.
#
# Tie rule: EXISTING score wins ties. try_insert() only inserts a new entry
# strictly ABOVE (>) an existing entry; equal scores keep the existing entry
# first and the new one is placed immediately after it.
# ==============================================================================

const SAVE_PATH: String = "user://top10_raiders.json"
const MAX_ENTRIES: int = 10
const MAX_NAME_LENGTH: int = 10
const FALLBACK_NAME: String = "SAM"

# Factory seed entries. Deliberate homage/easter-egg names, NOT protected --
# player scores may push them down and eventually out of the Top 10.
# Scores are scaled to the actual achievable range of the current 12-wave
# run (see greybox_arena.gd RAY-FAN/score reconnaissance notes / final
# report): guaranteed required-kill baseline ~12,400, realistic skilled
# full-clear-with-pressure-kills ceiling roughly 18,000-25,000.
const FACTORY_ENTRIES: Array = [
	{"name": "MINTER", "score": 18000},
	{"name": "SAM", "score": 15500},
	{"name": "MINJA", "score": 13000},
	{"name": "METAL", "score": 11000},
	{"name": "LUMEN", "score": 9000},
	{"name": "BYDONEVERWINS", "score": 7200},
	{"name": "JACKBURTON", "score": 5600},
	{"name": "ED-2099", "score": 4200},
	{"name": "LOGGRAINS", "score": 3000},
	{"name": "NISHIKADO", "score": 2000},
]

static func get_factory_defaults() -> Array:
	var out: Array = []
	for entry in FACTORY_ENTRIES:
		out.append({"name": entry["name"], "score": entry["score"]})
	return out

# Loads the Top 10 from disk. Any missing/corrupt/malformed data safely falls
# back to the factory defaults -- never blocks the game from starting.
static func load_entries() -> Array:
	if not FileAccess.file_exists(SAVE_PATH):
		return get_factory_defaults()

	var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		return get_factory_defaults()

	var text = file.get_as_text()
	file.close()

	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("entries") or typeof(parsed["entries"]) != TYPE_ARRAY:
		return get_factory_defaults()

	var entries: Array = []
	for raw in parsed["entries"]:
		if typeof(raw) != TYPE_DICTIONARY or not raw.has("name") or not raw.has("score"):
			continue
		var name_str = str(raw["name"])
		var score_val = int(raw["score"])
		if name_str.is_empty() or score_val < 0:
			continue
		entries.append({"name": name_str.substr(0, MAX_NAME_LENGTH), "score": score_val})

	if entries.is_empty():
		return get_factory_defaults()

	entries.sort_custom(func(a, b): return a["score"] > b["score"])
	if entries.size() > MAX_ENTRIES:
		entries.resize(MAX_ENTRIES)
	return entries

static func save_entries(entries: Array) -> void:
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if not file:
		return
	file.store_string(JSON.stringify({"entries": entries}))
	file.close()

static func reset_to_factory_defaults() -> Array:
	var entries = get_factory_defaults()
	save_entries(entries)
	return entries

# Returns whether `score` qualifies for the current `entries` (unchanged).
static func qualifies(entries: Array, score: int) -> bool:
	if entries.size() < MAX_ENTRIES:
		return true
	return score > entries[entries.size() - 1]["score"]

# Inserts {name, score} into `entries` (descending, existing-wins-ties),
# trims to MAX_ENTRIES, and returns {"entries": Array, "rank": int} where
# rank is the 0-based insertion index. Does NOT save to disk by itself --
# call save_entries() separately once the caller is done mutating.
static func try_insert(entries: Array, player_name: String, score: int) -> Dictionary:
	var clean_name = player_name.strip_edges()
	if clean_name.is_empty():
		clean_name = FALLBACK_NAME
	clean_name = clean_name.substr(0, MAX_NAME_LENGTH)

	if not qualifies(entries, score):
		return {"entries": entries, "rank": -1}

	var insert_idx = entries.size()
	for i in range(entries.size()):
		if score > entries[i]["score"]:
			insert_idx = i
			break

	var new_entries = entries.duplicate(true)
	new_entries.insert(insert_idx, {"name": clean_name, "score": score})
	if new_entries.size() > MAX_ENTRIES:
		new_entries.resize(MAX_ENTRIES)

	return {"entries": new_entries, "rank": insert_idx}
