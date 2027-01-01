class_name Names extends RefCounted
## What the owner has called them. Inside, every club and every man keeps the name he was made with; wherever a name is shown, his own word stands in its place.
static var now := {} ## the made-up name: the owner's
static var _all: RegEx
const LONG := 12
static func _make() -> void:
	_all = null; if now.is_empty(): return
	var k := now.keys(); k.sort_custom(func(a, b): return a.length() > b.length()); _all = RegEx.new(); _all.compile("(?i)\\b(?:%s)\\b" % "|".join(k))
static func said(s: String) -> String:
	if _all == null or s.is_empty(): return s
	var o := ""; var at := 0
	for m in _all.search_all(s): var w := m.get_string(); var n := str(now[w.to_upper()]); o += s.substr(at, m.get_start() - at) + (n if w == w.to_upper() else n.capitalize()); at = m.get_end()
	return o + s.substr(at)
static func give(k: String, n: String) -> void:
	n = Club.tidy(n); if n == "" or n == k: now.erase(k)
	else: now[k] = n
	_make()
static func known(k) -> bool:
	if not k is String: return false
	if Clubs.ALL.has(k) or k in Career.CALLED or k in Career.MATES: return true
	for c in Clubs.ALL.values(): if k in c[1]: return true
	for m in Club.MEN.values(): if m[0] == k and k != "": return true
	return false
static func write(c: ConfigFile) -> void: c.set_value("names", "now", now)
static func read(c: ConfigFile) -> void:
	now = {}; var q = c.get_value("names", "now", {}); if q is Dictionary: for k in q: if known(k) and q[k] is String and Club.tidy(q[k]) != "": now[k] = Club.tidy(q[k])
	_make()
