class_name Fit extends RefCounted
## How the men are. Running costs them wind, for the whole match, and breath, for the last half minute; a bad tackle or a tired leg can hurt one; who fouls again and again is booked, and banned.
## It holds in every match. In those that count it is carried over to the next one: some of the wind comes back, an injury and a ban last for so many matches.
const YELLOWS := 3 ## so many, over any number of matches, and he misses one
const REST := 0.75 ## so much of what he has lost comes back before the next match
const ROUGH := 0.10 ## how likely a foul is to hurt the man who was fouled
var f: Fives
var book := {} ## whose men -> {face: {fresh, out, why, cards}}
var fouls := {} ## in this match, by who he is (Fives.id_of), not by the body he has: who comes on for him has done nothing
var cards := {} ## the same: 1 yellow, 2 off
var hurts := {} ## by man: for how many matches he is out after this one
var wait := [] ## who has to come off as soon as the ball is dead: [his body, why, seconds since, his face]
var shown := [] ## a card on the street, for the picture: as Futsal.shown
var changes := 0 ## how often somebody came on, and how often somebody was hurt: for the checks
var knocks := 0
var _wipe := -1.0
var _dice := RandomNumberGenerator.new() ## his own, so that the matches of the checks stay what they were

func _init(m: Fives) -> void: f = m
static func none() -> Dictionary: return {"fresh": 1.0, "out": 0, "why": "", "cards": 0}
func key(i: int) -> String:
	var c = f.contest; if c == null: return ""
	if i == 1: return "them " + str(f.rival.name)
	return "owner" if c is Manager else "me" if f.solo() else "land " + str(c.me) if c is WorldCup else "club"
func of(k: String, face: int) -> Dictionary: return (book.get(k, {}) as Dictionary).get(face, none())
func _rec(k: String, face: int) -> Dictionary:
	if not book.has(k): book[k] = {}
	if not book[k].has(face): book[k][face] = none()
	return book[k][face]
func out_(k: String, face: int) -> bool: return of(k, face).out > 0
## One line on him, or "": "INJURED, 2 MATCHES".
func says(k: String, face: int) -> String: var q := of(k, face); return "" if q.out <= 0 else "%s, %d MATCH%s" % [q.why, q.out, "" if q.out == 1 else "ES"]

## Who of these cannot play the next match, and who is tired: lines for a page, two at the most.
func lines(k: String, faces: Array, names := []) -> Array:
	var o := []
	for i in faces.size():
		if out_(k, faces[i]): o.append(["%s: %s" % [str(names[i] if names else Club.called(faces[i])).capitalize(), says(k, faces[i]).to_lower()], 23, true])
	for i in faces.size():
		var q := of(k, faces[i]); if q.out <= 0 and q.fresh < 0.72: o.append(["%s is tired, %d%%" % [str(names[i] if names else Club.called(faces[i])).capitalize(), roundi(q.fresh * 100)], 22, false])
	return o.slice(0, 2)

## Before the first whistle: as they came out of the last match; who is out is not there.
func start() -> void:
	_dice.seed = randi() if f.led() else 5; fouls = {}; cards = {}; hurts = {}; wait = []; shown = []; _wipe = -1.0
	for i in 2:
		var k := key(i)
		for r: Runner in f.sides[i].men:
			var q := of(k, r.face) if k else none(); var a := r.able; a.breath = 1.0; a.hurt = 0.0; if k == "me" and r.face == f.contest.face: a.brittle *= f.contest.brittle()
			a.wind = f.contest.of(r.face).get("fresh", 1.0) if k == "owner" else q.fresh; r.mind.legs = a.legs()
			if k and q.out > 0 and k != "me": another(r, i)

## In every beat of play.
func tick(dt: float) -> void:
	if f._n % 6 == 0:
		for r in f.men:
			var a := r.able; var v: float = r.mind.pace; var work := clampf((v - 2.4) / 4.6, 0.0, 1.0); var gloves: bool = r == f.of(r).men[0]
			a.wind = maxf(a.wind - 0.1 * (0.0006 + 0.0072 * work * work) * a.lungs * (0.5 if gloves else 1.0), 0.0); a.breath = clampf(a.breath + 0.1 * (-0.10 * a.lungs if v > 5.4 else 0.11), 0.0, 1.0)
			if a.hurt > 0.0 and a.hurt < INF: a.hurt = maxf(a.hurt - 0.1, 0.0)
			r.mind.legs = a.legs()
			if f._n % 60 == 0 and a.wind < 0.3 and v > 5.4 and a.hurt <= 0.0 and _dice.randf() < 0.004 * a.brittle: hurt(r, true) # a tired leg pulls
	if f.contest is Manager and f._n % 60 == 0: for r: Runner in f.sides[0].men: var q: Dictionary = f.contest.of(r.face); if q: q.fresh = r.able.wind
	if shown: shown[2] += dt
	if wait.is_empty(): return
	for q in wait: q[2] += dt
	if _wipe > 0.0:
		_wipe -= dt; if _wipe <= 0.0: change()
	elif wait.any(func(q): return q[0] != f.holder) and f.may_change(wait.map(func(q): return q[0]), wait[0][2]): _wipe = Tv.LONG * Tv.HID + 0.06; f.main.tv.wipe(Club.bright(f.shirt()), {"nation": f.land(), "kit": f.kit()})

## bad: he cannot go on. Otherwise it may be only a knock, and he runs it off.
func hurt(r: Runner, bad := false) -> void:
	if r.able.hurt > 0.0 or r == f.of(r).men[0]: return
	knocks += 1; if not bad and _dice.randf() < 0.55: r.able.hurt = _dice.randf_range(10.0, 22.0); f.main.say("%s HAS TAKEN A KNOCK" % f.named(r)); return
	r.able.hurt = INF; hurts[r.face] = 1 + int(_dice.randf() < 0.45) + int(_dice.randf() < 0.2); wait.append([r, "INJURED", 0.0, r.face]); f.ledger.add("injury", f.team[r], f.tale._who(r).merged({"out": hurts[r.face]})); f.main.say("%s IS HURT" % f.named(r))
## He has been fouled by this one.
func fouled(him: Runner, by: Runner) -> void:
	if him and _dice.randf() < ROUGH * him.able.brittle * (1.8 if by and by.state == "slide" else 1.0): hurt(him)
## On the street there is no referee with a whistle for every touch, but three fouls are enough for anybody.
func street(by: Runner) -> void:
	if by == null or by == f.of(by).men[0]: return
	var k := f.id_of(by); fouls[k] = fouls.get(k, 0) + 1; if fouls[k] < 3 and _dice.randf() > 0.10 * by.able.temper + (0.18 if by.state == "slide" else 0.0): return
	fouls[k] = 0; card(by, "RED" if cards.get(k, 0) == 1 else "YELLOW"); shown = [by, "RED" if cards[k] == 2 else "YELLOW", 0.0]; if cards[k] == 2: wait.append([by, "SENT OFF", 0.0, by.face])
func card(r: Runner, what: String) -> void: f.ledger.add("card", f.team[r], f.tale._who(r).merged({"red": what == "RED"})); cards[f.id_of(r)] = 2 if what == "RED" else 1; _note(r, what); if f.main and f.led(): f.main.sounds.air.booked(f.team[r], f.named(r), what == "RED")
var _noted := [] ## [whose men, face, what]
func _note(r: Runner, what: String) -> void: var k := key(f.team[r]); if k and (k != "me" or r.face == f.contest.face): _noted.append([k, r.face, what])

## Now: the picture changes, or play has stopped anyway.
func change() -> void:
	_wipe = -1.0; var still := []
	for q in wait:
		var r: Runner = q[0]; if r == f.holder: still.append(q); continue
		var i: int = f.team[r]; if r.face != q[3]: continue # the manager was quicker
		if q[1] == "INJURED": _hurt_out(i, q[3])
		if f.solo() and i == 0 and r.get_meta("seat") == f.contest.place:
			f.off = true; f.why_off = q[1]; if q[1] == "SENT OFF": f.tally.reds = 1
		else: f.goes_off(r, q[1]); another(r, i); f.comes_on(r); f.main.say("%s COMES ON" % f.named(r)); changes += 1
	wait = still
## Somebody else is sent on for him before his turn has come: what has happened to him stays with him.
func leaves(r: Runner) -> void:
	for q in wait: if q[0] == r and q[1] == "INJURED": _hurt_out(f.team[r], q[3])
	wait = wait.filter(func(q): return q[0] != r)
## Has he been sent off in this match? Then he does not come on again.
func off_(face: int) -> bool: return f.on and cards.get("%s#%d" % [key(0), face], 0) == 2
func _hurt_out(i: int, face: int) -> void:
	var k := key(i); if k and (k != "me" or face == f.contest.face): var q := _rec(k, face); q.out = hurts.get(face, 1) + 1; q.why = "INJURED" # one of them is this match itself

## Another man in his place: from the bench, or if there is nobody, somebody they know.
func another(r: Runner, i: int) -> void:
	var seat: int = r.get_meta("seat"); var k := key(i); var here := f.men.map(func(q): return q.face); var c: Club = f.main.club; r.touch.reset(); r.ball = null; if f.holder == r: f.holder = null
	if r.has_meta("sub"): r.remove_meta("sub")
	var own: bool = i == 0 and f.land() == "" and not f.contest is Career; var list := []
	if own: list = (f.contest.squad.map(func(q): return q.face) if f.contest is Manager else c.squad).filter(func(n): return n not in here and not (k and out_(k, n)) and not hurts.has(n) and not off_(n))
	if f.contest is Manager and i == 0: # who is to come on here anyway comes on; who waits for another place keeps waiting for that
		var next: int = f.contest.plays[seat]; list = list.filter(func(n): return (f.contest.of(n).spot == 0) == (seat == 0) and (n == next or n not in f.contest.plays)); if next in list: list = [next]
	if f.contest is Manager and i == 0: list.sort_custom(func(a, b): return Manager.today(f.contest.of(a), seat) > Manager.today(f.contest.of(b), seat))
	elif own: list = list.filter(func(n): return (Club.spot(n) == 0) == (seat == 0)); list.sort_custom(func(a, b): return c.worth(a) - 4 * absi(Club.spot(a) - seat) > c.worth(b) - 4 * absi(Club.spot(b) - seat))
	if list and f.contest is Manager: f.contest.put(list[0], seat); f.contest.waits = f.sides[0].men.any(func(m): return m != r and m.face != f.contest.plays[m.get_meta("seat")]); var q: Dictionary = f.contest.of(list[0]); c.wear(r, seat, list[0], Manager.now_(q, seat), f.kit()); r.able.wind = q.fresh
	elif list: c.wear(r, seat, list[0], c.can(list[0]), f.kit()); r.able.wind = of(k, list[0]).fresh if k else 1.0
	else:
		var pool := (Career.KEEPERS if seat == 0 else Career.FACES).filter(func(n): return n not in here); var n: int = pool[(r.face + seat * 5 + int(f.clock)) % pool.size()]; var names := Career.MATES.filter(func(q): return f.men.all(func(m): return f.named(m) != q)); var can := r.able.can.duplicate()
		if i == 0:
			var v := []; for q in (4 if seat == 0 else 5): v.append(f.contest.team_skill() - 5 + (n + q * 3) % 5 - 2 if f.contest is Season else 76 + (n + q * 3) % 5 - 2)
			c.wear(r, seat, n, v, f.kit())
		else:
			r.recast(n); r.paint(Kit.paint(r, Kit.side(f.rival))) if seat else Kit.keeper(r, Kit.side(f.rival)); for q in can: r.able.can[q] = can[q] * 0.95
		r.set_meta("sub", names[n % names.size()]); r.able.wind = 1.0
	r.able.breath = 1.0; r.able.hurt = 0.0; r.mind.legs = r.able.legs(); f.dress_(r, i); r.touch.has = Trait.moves(r.able, f.main.owner_().touch.has) if i == 0 else r.touch.has

## The last whistle of a match that counts.
func over() -> void:
	for q in wait: if q[1] == "INJURED": _hurt_out(f.team[q[0]], q[3])
	wait = []
	for i in 2:
		var k := key(i); if k == "": continue
		for r: Runner in f.sides[i].men:
			if r.has_meta("sub") or k == "me" and r.face != f.contest.face: continue
			if k == "owner":
				var q: Dictionary = f.contest.of(r.face); if q: q.fresh = r.able.wind
			else: _rec(k, r.face).fresh = r.able.wind
		rest(k)
	for q in _noted:
		var e := _rec(q[0], q[1]); if q[2] == "RED": e.out = maxi(e.out, 1); e.why = "BANNED"; e.cards = 0
		else:
			e.cards += 1; if e.cards >= YELLOWS: e.cards = 0; e.out = maxi(e.out, 1); e.why = "BANNED"
	_noted = []
## A match has gone by for these men.
func rest(k: String) -> void:
	for n in book.get(k, {}): var q: Dictionary = book[k][n]; q.out = maxi(q.out - 1, 0); q.fresh = lerpf(q.fresh, 1.0, REST)

func write(c: ConfigFile) -> void: c.set_value("fit", "book", book)
func read(c: ConfigFile) -> void:
	var b = c.get_value("fit", "book", {}); if not b is Dictionary: return
	for k in b:
		if not (k is String and b[k] is Dictionary): continue
		for n in b[k]: var q = b[k][n]; if n is int and q is Dictionary and q.has_all(none().keys()) and q.fresh is float and q.out is int and q.cards is int and q.why is String: var e := _rec(k, n); e.fresh = clampf(q.fresh, 0.0, 1.0); e.out = clampi(q.out, 0, 5); e.cards = clampi(q.cards, 0, 3); e.why = q.why.left(12)
