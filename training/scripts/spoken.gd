class_name Spoken extends RefCounted
## The names that can be said aloud: of everybody the game came with. A man his owner has made himself, or has given another name, is not called by name by anybody.
static var _at: Dictionary
static var _sound := {}
static func at(who: String, n: String) -> Array: ## [from, how long], or nothing. who: A and B in the studio, D at the microphone of the ground
	if _at.is_empty(): _at = JSON.parse_string(FileAccess.get_file_as_string("res://assets/call/names.json"))
	return [] if Names.now.has(n) else _at.get(who, {}).get(n, [])
static func sound(who: String) -> AudioStream:
	if not _sound.has(who): _sound[who] = load("res://assets/call/names_%s.ogg" % who.to_lower())
	return _sound[who]
static func nice(n: String) -> String: return " ".join(Array(n.split(" ")).map(func(w): return str(w).capitalize()))
