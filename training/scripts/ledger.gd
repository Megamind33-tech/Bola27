class_name Ledger extends RefCounted
## The one book of a match. Whatever happens that counts is written here once, with a number of its own, the man's identity and the time; the score, the report, the studio, the statistics of the men and the careers are read from here and nowhere else.
## Every entry: {event, match, kind, clock, half, side, valid} and what belongs to its kind:
##   goal: id, name, face, number (who scored; for an own goal who put it in), by {id, name, face, number} or {}, own, how, kmh, far, at, nth, a, b (the score after it), golden, unseen (nobody watched: drawn by lot)
##   shot: id, name, face, number, at, far, kmh, end    save: id, name    card: id, name, face, red    foul: id, name    injury: id, name, out
##   on: id, name, face, seat (who plays, from when)    off: id, name, face, why    award: a, b (given to one side, whatever the score was)    end: a, b
##   set: n (only the checks: a score given by hand)
const KINDS := ["goal", "shot", "save", "card", "foul", "injury", "on", "off", "award", "end", "set"]
var f
var match_ := ""
var events := []
var _by := {} ## kind -> its entries, the same dictionaries
func _init(x) -> void: f = x
func open(n: int) -> void: match_ = "M%06d" % n; events = []; _by = {}
func add(kind: String, side: int, what := {}) -> Dictionary:
	var e := {"event": "%s-%03d" % [match_, events.size() + 1], "match": match_, "kind": kind, "clock": f.clock, "half": f.half, "side": side, "valid": true}
	e.merge(what, true); events.append(e); if not _by.has(kind): _by[kind] = []
	_by[kind].append(e); return e
func of(kind: String) -> Array: return _by.get(kind, [])
func last(kind: String) -> Dictionary: var o := of(kind); return o[-1] if o else {}

## The score: counted, never kept.
func score(side: int) -> int:
	var w := of("award"); if w: return w[-1]["a" if side == 0 else "b"]
	return made(side)
func made(side: int) -> int: ## what was scored, before anybody awarded anything
	var n := 0
	for g in of("goal"): n += int(g.side == side and g.valid)
	for s in of("set"): if s.side == side: n += s.n
	return n
## For the checks only: the match is to stand like this.
func set_(side: int, n: int) -> void: if n != made(side): add("set", side, {"n": n - made(side)})

## How many of these are his: goals and assists come from the goals, and no own goal is a goal of his.
func count(kind: String, id: String) -> int:
	if kind == "assist": return of("goal").filter(func(g): return g.valid and g.by.get("id", "") == id).size()
	return of(kind).filter(func(e): return e.valid and e.id == id and not e.get("own", false)).size()
## Everybody of this side who has been on the court: [{id, name, face, seat}], each once.
func played(side: int) -> Array:
	var o := []
	for e in of("on"): if e.side == side and o.all(func(q): return q.id != e.id): o.append(e)
	return o

## What contradicts itself in here; nothing, if all is well.
func wrong() -> Array:
	var o := []; var n := [0, 0]; var seen := {}; var ids := [played(0).map(func(q): return q.id), played(1).map(func(q): return q.id)]; var t := 0.0
	for e in events:
		if seen.has(e.event): o.append(e.event + ": twice")
		seen[e.event] = true; if e.match != match_: o.append(e.event + ": of another match")
		if e.has("id") and e.kind != "on" and e.id not in ids[1 - e.side if e.get("own", false) else e.side]: o.append("%s: %s by %s, who did not play" % [e.event, e.kind, e.id])
	for e in of("set"): n[e.side] += e.n
	for g in of("goal"):
		if not g.valid: continue
		n[g.side] += 1; if of("set").is_empty() and [g.a, g.b] != n: o.append("%s: says %d-%d, is %s" % [g.event, g.a, g.b, n])
		if g.clock < t: o.append(g.event + ": before the one before it")
		t = g.clock; if g.id == "": o.append(g.event + ": by nobody")
		if g.by: if g.by.id == g.id or g.own: o.append(g.event + ": set up by himself, or an own goal set up")
		if g.by and g.by.id not in ids[g.side]: o.append(g.event + ": set up by one who did not play")
	var w := last("end"); if w and [w.a, w.b] != [score(0), score(1)]: o.append("ended %d-%d, stands %d-%d" % [w.a, w.b, score(0), score(1)])
	return o
