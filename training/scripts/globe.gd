class_name Globe extends RefCounted
## Between the game on the court and the one football world (Universe). Who plays for a street club or a country comes from there, every match of the two careers goes there, and it plays on by itself, in a thread of its own, as far as the career that has come furthest: one round there, some five weeks here.
const FILE := "user://world.sav"
const KEEPS := ["seen", "waits", "count"]
static var now := {} ## what is known of the men on the street and of the countries (Universe.seen): kept with the careers, so that nobody has to wait for the world
var main
var u: Universe ## only to be looked at while nothing runs: see idle()
var seen: Dictionary:
	get: return now
	set(v): now = v
var waits := [] ## notes the world has not taken in yet
var count := 0 ## how many notes there have been
var file := FILE
var on := false
var failed := "" ## the world could not be stored
var _run: Thread
var _stop := false
var _sold := {} ## who has been sold since the last note, and where to
signal done

func _init(m) -> void: main = m; now = {}; fetch()
func idle() -> bool: return u != null and _run == null
## Once the first picture stands. In the checks (they keep nothing) only if they ask for it.
func start() -> void:
	if on: return
	on = true
	if count == 0: # the first time: who is already on his way comes along; the save as it was is kept beside it
		var f: String = main.league.file; if f != "" and FileAccess.file_exists(f) and not FileAccess.file_exists(f + ".before"): DirAccess.copy_absolute(f, f + ".before")
		if main.career.on: _career(main.career, "begin")
		if main.manager.on: _owner(main.manager, "begin")
		main.league.store()
	_go()
func _streets() -> Array:
	var o := []
	for t in 6:
		for k: String in Pyramid.BEGIN[t]:
			var f := {"name": k}; if k == "@": o.append([k, Pyramid.good_(Pyramid.level(k, t)), main.club.plays.map(func(q): return Club.called(q)), main.club.plays.duplicate(), 2, 0, 16]); continue
			Clubs.fill(f); var at := [0, 16]; for i in League.TEAMS.size(): if k in League.TEAMS[i]: at = [-1, League.TEAMS[i].find(k)]
			if at[0] == 0 and Pyramid.INK.has(k): at = Pyramid.INK[k]
			o.append([k, Pyramid.good_(Pyramid.level(k, t)), f.names, f.faces, f.star, at[0], at[1]])
	return o
func _go() -> void:
	if not on or _run != null: return
	_stop = false; _run = Thread.new(); _run.start(_work.bind(waits.duplicate(true), count, _streets() if u == null else []), Thread.PRIORITY_LOW)
func _work(notes: Array, upto: int, list: Array) -> void:
	var w := u; var new := false
	if w == null:
		w = Universe.new()
		if not w.fetch(file): w = Universe.new(); w.begin(); new = true
		w.streets(list)
	if w.noted > upto: w.noted = upto - notes.size() # the careers were begun anew, the world was not
	var from := w.t
	for q: Dictionary in notes + [{}]: # one after the other, each on its own day; what is left when the game is closed is taken in next time
		while w.t < w.want and not _stop: w.advance()
		if _stop: break
		if q: w.note(q)
	var ok := true; if new or notes or w.t != from: ok = w.save(file)
	_over.call_deferred(w, w.seen(), ok)
func _over(w: Universe, s: Dictionary, ok: bool) -> void:
	if _run == null: return
	_run.wait_to_finish(); _run = null; u = w; failed = "" if ok else "THE WORLD COULD NOT BE SAVED"
	if ok: waits = waits.filter(func(q): return q.n > u.noted)
	now = s; main.league.store(); done.emit()
	if waits.any(func(q): return q.n > u.noted): _go()
## The game is being closed: it stops at the end of the day it is in; what is missing is played next time.
func stop() -> void:
	_stop = true; if _run != null: _run.wait_to_finish(); _run = null

# ---- what the careers say
func _note(what: String, mode: String, more: Dictionary) -> void:
	if not on and main.league.file == "": return # the checks keep nothing
	count += 1; var q := {"n": count, "what": what, "mode": mode}; q.merge(more); waits.append(q); _go()
static func _rounds(s: Season) -> int: return (s.season - 1) * Season.ROUNDS + s.round_
func _him(c: Career) -> Dictionary: return {"name": c.name_, "face": c.face, "place": c.place, "can": c.can.map(func(v): return float(v)), "foot": c.foot, "club": c.me, "land": Universe.country(c.duty.me) if c.duty and c.duty.me else "", "before": [c.all.matches, c.all.goals, c.all.assists, 0, 0, c.all.marks] if c.all.get("matches", 0) else []}
func _squad(m: Manager) -> Array: return m.squad.map(func(q): return {"name": q.name, "face": q.face, "place": q.spot, "can": q.can.map(func(v): return float(v)), "age": q.age})
func _career(c: Career, what: String) -> void: _note(what, "career", {"at": _rounds(c), "man": _him(c)})
func _owner(m: Manager, what: String) -> void: _note(what, "owner", {"at": _rounds(m), "squad": _squad(m)})
func began(s: Season) -> void:
	if s is Career: _career(s, "begin")
	else: _owner(s, "begin")
func quit(s: Season) -> void: _note("quit", "career" if s is Career else "owner", {})
func sold(q: Dictionary, to: String) -> void: _sold["owner %d %s" % [q.face, q.name]] = to

## A round is over: his own match as the ledger has it, the others as they were drawn. It is called before anything is stored, so that neither of the two can be lost without the other.
func round_(s: Season, before: int) -> void:
	var o := []; var f: Fives = main.fives; var was: bool = f.on and f.contest == s
	for i in s.results.size():
		var r: Array = s.results[i]; var z := [s.id_(r[0]), s.id_(r[3]), r[1], r[2], [], [], {}]
		if i == 0 and was: _told(z, f, s)
		elif i == 0 and s is Manager and s.drawn:
			z[5] = [s.drawn.who.map(_key.bind(s)), [-1, -1, -1, -1]]; var at := 0
			for k: int in s.drawn.scored: for n in s.drawn.scored[k]: at += 1; z[4].append([Universe.GOAL, 0, _key(k, s), at * 7, 0])
			for n in int(r[2]): z[4].append([Universe.GOAL, 1, -1, 5 + n * 9, 0])
		o.append(z)
	var more := {"at": _rounds(s), "round": before + 1, "title": s.title(), "clubs": range(6).map(s.id_), "matches": o}
	if s is Career: more.man = _him(s)
	else: more.squad = _squad(s); more.sold = _sold; _sold = {}
	_note("round", "career" if s is Career else "owner", more)
static func _key(face: int, m: Manager) -> String: return "owner %d %s" % [face, m.called(face)]
## A match between countries that he has played: who played and who scored goes into the men's books.
func abroad(c: WorldCup, mine: int, theirs: int) -> void:
	var f: Fives = main.fives; if not (f.on and f.contest == c): return
	var z := [c.teams[0], c.teams[c.rival()], mine, theirs, [], [], {}]; _told(z, f, c); _note("abroad", "career" if c is Duty else "", {"title": c.title(), "match": z})
func _told(z: Array, f: Fives, c) -> void:
	var l := f.ledger; var who := func(q: Dictionary, side: int) -> Variant: return _id(q, side, f, c)
	z[5] = [[], []]; for s in 2: for q in l.played(s): z[5][s].append(who.call(q, s))
	var n := [0, 0]; var long := maxf(f.clock, 1.0); var at := func(e: Dictionary) -> int: return clampi(ceili(e.clock / maxf(Fives.HALF * 2.0, long) * 90.0), 1, 90)
	for g in l.of("goal"): if g.valid: n[g.side] += 1; z[4].append([Universe.OWN if g.own else Universe.GOAL, g.side, who.call(g, 1 - g.side if g.own else g.side), at.call(g), who.call(g.by, g.side) if g.by else 0])
	for g in l.of("card"): z[4].append([Universe.RED if g.red else Universe.YELLOW, g.side, who.call(g, g.side), at.call(g), 0])
	for s in 2:
		if n[s] > z[2 + s]: z[4] = z[4].filter(func(e): return e[0] > Universe.OWN); n = [0, 0] # not what was played: the score was given
	for s in 2: for i in int(z[2 + s]) - n[s]: z[4].append([Universe.GIVEN, s, 0, 90, 0])
	if c is Career and c.mark > 0.0: z[6]["career"] = c.mark
func _id(q: Dictionary, side: int, f: Fives, c) -> Variant:
	if side == 1: var i: int = f.rival.get("names", []).find(q.name); var ids: Array = f.rival.get("ids", []); return ids[i] if i >= 0 and i < ids.size() else -1
	if c is Manager: return "owner %d %s" % [q.face, q.name]
	if (c is Career or c is Duty) and q.face == c.face: return "career"
	var t: Dictionary = now.get("land", {}).get(c.me, {}) if c is WorldCup else now.get("street", {}).get(c.me, {}); var k: int = t.get("names", []).find(q.name); return t.ids[k] if k >= 0 else -1

# ---- kept with everything else the owner has
func write(c: ConfigFile) -> void: for k in KEEPS: c.set_value("globe", k, get(k))
func fetch() -> void:
	var c := ConfigFile.new(); var f: String = main.league.file; if f == "" or c.load(f) != OK: return
	for k in KEEPS: var v = c.get_value("globe", k, get(k)); if typeof(v) == typeof(get(k)): set(k, v)
	if not (now.get("street") is Dictionary and now.get("land") is Dictionary and (now.street.values() + now.land.values()).all(func(q): return q is Dictionary and q.get("ids") is Array and q.get("names") is Array and q.get("faces") is Array and q.ids.size() == 4 and q.names.size() == 4 and q.faces.size() == 4)): now = {}
