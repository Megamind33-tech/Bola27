class_name WorldCup extends RefCounted
## Everything a country can play for, all under names of their own. Nobody starts at a World Cup: two roads lead from the qualifiers of his part of the world (a group of four, home and away, the first two go on) either to its own cup (eight countries) or to the STREET WORLD CUP (sixteen), and who has won one of the two is asked to the CUP OF CHAMPIONS (four). A draw counts in the groups; after that the next goal wins. Every round is harder than the one before.
const NAME := "STREET WORLD CUP"
## kind: [countries, match days in the group, ties in the first round after it (0 = there is none)]
const KINDS := {"wq": [4, 6, 0], "world": [16, 3, 4], "cq": [4, 6, 0], "cont": [8, 3, 2], "champ": [4, 0, 2]}
## How much stronger than on any other day they are there: [first match of the group, quarter-final, semi-final, final]; in a group 0.02 more with every match.
const HARD := {"wq": [-0.06, 0, 0, 0], "world": [0.05, 0.14, 0.24, 0.36], "cq": [-0.10, 0, 0, 0], "cont": [0.0, 0.0, 0.16, 0.28], "champ": [0.0, 0.0, 0.22, 0.36]}
const NERVE := [1.0, 1.02, 1.04, 1.07] ## and how little goes wrong for them
const LANDS := {"AFRICA": ["ma", "eg", "ng", "gh", "sn", "cm", "ao", "zm", "za", "ke"], "EUROPE": ["pt", "es", "fr", "it", "gb-eng", "de", "nl", "be", "hr", "ua"], "ASIA": ["ir", "kz", "jp", "th", "kr", "sa"], "THE AMERICAS": ["br", "ar", "us", "mx", "co", "py"]}
const STAGES := ["GROUP MATCH", "QUARTER-FINAL", "SEMI-FINAL", "FINAL"]
const PAYS := {"wq": [1, 0, 0, 0], "world": [2, 4, 6, 20], "cq": [1, 0, 0, 0], "cont": [2, 0, 5, 14], "champ": [0, 0, 5, 16]} ## stars for a win at each stage
const DAYS := [[[0, 1], [2, 3]], [[0, 2], [1, 3]], [[0, 3], [1, 2]]] ## who meets whom in a group
var main
var me := "" ## the country he plays for, "" = none chosen
var teams := [] ## sixteen codes; the first four are group A, and so on; he is number 0
var played := [] ## of the groups: [a, b, goals, goals, day]
var ties := [] ## for each later stage: [a, b, goals, goals]; -1 = not played yet
var state := "" ## on, in (through the qualifiers, the cup itself is next), out, won
var kind := "wq" ## what they play just now, see KINDS
var won := {} ## country -> how often it has won the World Cup with him
var part := "world" ## where it is kept
var said := ""
var dice := RandomNumberGenerator.new()

func _init(m) -> void: main = m; dice.randomize(); fetch()
var one: bool:
	get: return _alone()
	set(v): main.league.one = v
func _alone() -> bool: return main.league.one
static func home_of(k: String) -> String:
	for q in LANDS: if k in LANDS[q]: return q
	return "AFRICA"
## The first match day of a road: "wq" to the World Cup, "cq" to the cup of his part of the world. (The others he only comes to by winning.)
func enter(k: String, what := "wq") -> void:
	if not Nations.ALL.has(k) or not KINDS.has(what): return
	var near: Array = LANDS[home_of(k)].filter(func(q): return q != k); var rest: Array; _mix(near)
	match what:
		"wq", "cq": # one of the strong ones, one from the middle, one of the small: never three giants
			near.sort_custom(func(a, b): return Nations.ALL[a][2] > Nations.ALL[b][2]); var n := near.size(); teams = [k]; for i in 3: var from := n * i / 3; teams.append(near[from + dice.randi() % (n * (i + 1) / 3 - from)])
		"world":
			rest = _came(Nations.ALL.keys(), k); var other := rest.pop_back() as String; var all: Array = rest.slice(0, 14) + [other, k]; all.sort_custom(func(a, b): return Nations.ALL[a][2] > Nations.ALL[b][2]); var pots := range(4).map(func(i): return all.slice(i * 4, i * 4 + 4)); var mine := 0 # four pots by strength, so that no group is all giants
			for i in 4:
				_mix(pots[i]); if k in pots[i]: mine = i; pots[i].erase(k)
			teams = []; for g in 4:
				var four := [k] if g == 0 else []
				for i in 4:
					if g > 0 or i != mine: four.append(pots[i].pop_back())
				teams += four
		"cont": # the eight of his part of the world; where there are fewer, guests are asked
			rest = _came(near, k); var other := rest.pop_back() as String; var all: Array = [other] + rest; if all.size() < 7: var far := Nations.ALL.keys().filter(func(q): return q != k and q not in near); _mix(far); far.sort_custom(func(a, b): return _seen_(a) > _seen_(b)); all += far.slice(0, 7 - all.size())
			all = all.slice(0, 7); all.sort_custom(func(a, b): return Nations.ALL[a][2] > Nations.ALL[b][2]); teams = [k, "", "", "", "", "", "", ""]; var a := [1, 2, 3]; var b := [4, 5, 6, 7]; for i in 7: var to: Array = (b if i % 2 == 0 else a) if b and a else (b if b else a); teams[to.pop_front()] = all[i]
		"champ": # the best of the other three parts of the world
			teams = [k]; for q in LANDS: if q != home_of(k): var l: Array = LANDS[q].duplicate(); l.sort_custom(func(a, b): return _seen_(a) > _seen_(b)); teams.append(l[0])
	me = k; kind = what; state = "on"; played = []; ties = []; if what in ["wq", "cq"]: said = ""
	if KINDS[kind][1] == 0: var o := [1, 2, 3]; _mix(o); ties = [[[0, o[0], -1, -1], [o[1], o[2], -1, -1]]]
	main.league.store()
var _luck := {}
func _seen_(k: String) -> float:
	if not _luck.has(k): _luck[k] = Nations.ALL[k][2] + dice.randfn(0.0, 0.10)
	return _luck[k]
## Who else has got there, the likeliest first; the last one is who came through the qualifiers with him, and who went out against him is not there.
func _came(from: Array, k: String) -> Array:
	_luck = {}; var second := ""; var gone := []
	if road() and me == k and state == "in":
		for q in table(0):
			var c: String = teams[q[0]]; if c == k: continue
			if second == "": second = c
			else: gone.append(c)
	var o := from.filter(func(q): return q != k and q != second and q not in gone); o.sort_custom(func(a, b): return _seen_(a) > _seen_(b)); if second == "": second = o.pop_back()
	o.append(second); return o
## From the qualifiers to the cup itself, and from a cup that was won to the champions.
func next_() -> String: return {"wq": "world", "cq": "cont"}.get(kind, "") if state == "in" else "champ" if state == "won" and kind != "champ" else ""
func go_on() -> void: var n := next_(); if n: enter(me, n)
func _mix(a: Array) -> void: for i in range(a.size() - 1, 0, -1): var j := dice.randi() % (i + 1); var x = a[i]; a[i] = a[j]; a[j] = x
func leave() -> void: me = ""; kind = "wq"; teams = []; played = []; ties = []; state = ""; said = ""; main.league.store()

func groups_() -> int: return teams.size() / 4 if KINDS[kind][1] else 0
func days() -> int: return KINDS[kind][1]
func day() -> int: return played.size() / maxi(groups_() * 2, 1)
func road() -> bool: return kind in ["wq", "cq"] ## the qualifiers
func stage() -> int: return 0 if ties.is_empty() else {4: 1, 2: 2, 1: 3}.get(ties[-1].size(), 0)
func grouped() -> bool: return ties.is_empty()
func rival() -> int: return DAYS[mini(day(), days() - 1) % 3][0][1] if grouped() else ties[-1][0][1]
func name_of(i: int) -> String: return Nations.name_of(teams[i])
func title() -> String: return title_(kind, me)
static func title_(what: String, k: String) -> String: return {"wq": "WORLD CUP QUALIFIERS", "world": NAME, "cq": "QUALIFIERS: CUP OF " + home_of(k), "cont": "STREET CUP OF " + home_of(k), "champ": "CUP OF CHAMPIONS"}[what]
func when_() -> String: return ("%s MATCH %d OF %d" % ["HOME," if day() % 2 == 0 else "AWAY,", day() + 1, days()] if road() else "GROUP A, MATCH %d" % (day() + 1)) if grouped() else STAGES[stage()]
func ground_() -> String: return Place.VENUES[day() % 2] if grouped() else Place.VENUES[stage() % 2] ## the final is under the lights
func level(i: int) -> float: return Nations.ALL[teams[i]][2]
func more_() -> float: return HARD[kind][stage()] + (0.02 * day() if grouped() else 0.0)
func against() -> float: return clampf(level(rival()) + more_(), 0.0, 2.0) ## how good they are on this day
func shirt() -> Color: return Nations.ALL[me][3]
func men() -> Array: return Nations.faces(me) ## his four, goalkeeper first
func names() -> Array: return Nations.names(me)
func called(k: int) -> String: var i := men().find(k); return names()[i] if i >= 0 else ""
func foe() -> Dictionary:
	var q := Nations.side(teams[rival()], shirt(), men(), more_()); q.mood = NERVE[stage()]; if stage() >= 2: q.plan = {"style": 1, "press": 2, "ball": 1} # from the semi-final on they come at you
	return q
func field(them: Array) -> void: var f: Array = self.men(); for i in 4: main.club.wear(them[i], i, f[i], Nations.can(me, i), Kit.nation(me, shirt(), Nations.ALL[me][4]))

## The table of a group: [team, points, goals for, goals against], best first.
func table(g: int) -> Array:
	var rows := range(4).map(func(i): return [g * 4 + i, 0, 0, 0])
	for q in played: if q[0] / 4 == g:
		var a: Array = rows[q[0] % 4]; var b: Array = rows[q[1] % 4]; a[2] += q[2]; a[3] += q[3]; b[2] += q[3]; b[3] += q[2]
		if q[2] == q[3]: a[1] += 1; b[1] += 1
		elif q[2] > q[3]: a[1] += 3
		else: b[1] += 3
	rows.sort_custom(func(a, b): return [a[1], a[2] - a[3], a[2], -a[0]] > [b[1], b[2] - b[3], b[2], -b[0]]); return rows

func finish(mine: int, theirs: int, there := true) -> void:
	if state != "on": return
	if there and main.globe: main.globe.abroad(self, mine, theirs)
	var at := stage(); var foe_ := name_of(rival()); var beat := mine > theirs; var got: int = PAYS[kind][at] if beat else 1 if at == 0 and mine == theirs and not road() else 0; var head := "A WIN" if beat else "A DRAW" if mine == theirs else "BEATEN"
	if grouped():
		var d := day(); for g in groups_(): for q in DAYS[d % 3]:
			var a: int = g * 4 + q[0]; var b: int = g * 4 + q[1]; if a == 0: played.append([a, b, mine, theirs, d]); continue
			var by := level(a) - level(b); played.append([a, b, main.league._lot(by), main.league._lot(-by), d])
		if d == days() - 1: # the groups are over
			var t := range(groups_()).map(func(g): return table(g))
			if road(): var through: bool = t[0].slice(0, 2).any(func(q): return q[0] == 0); state = "in" if through else "out"; head = "QUALIFIED: " + title_({"wq": "world", "cq": "cont"}[kind], me) if through else "NOT QUALIFIED"
			else:
				var first := [[t[0][0][0], t[1][1][0]], [t[1][0][0], t[0][1][0]]]; if t.size() == 4: first = [first[0], [t[2][0][0], t[3][1][0]], first[1], [t[3][0][0], t[2][1][0]]]
				ties = [first.map(func(q): return [q[0], q[1], -1, -1])]; _front(); var on_: bool = ties[-1][0][0] == 0; head = "THROUGH TO THE %sS" % STAGES[stage()] if on_ else "OUT IN THE GROUPS"; if not on_: state = "out"; _rest()
	else:
		var now: Array = ties[-1]; now[0][2] = mine; now[0][3] = theirs; for t in now.slice(1): _lots(t)
		if not beat: state = "out"; head = "OUT IN THE " + STAGES[at]; _rest()
		elif at == 3:
			state = "won"; if kind == "world" and there: won[me] = int(won.get(me, 0)) + 1
			head = {"world": "CHAMPIONS OF THE WORLD", "cont": "CHAMPIONS OF " + home_of(me), "champ": "CHAMPIONS OF CHAMPIONS"}[kind]; if there: main.league.cabinet_(kind, title(), Nations.name_of(me))
		else: _next(); head = "THROUGH TO THE " + STAGES[at + 1]
	got = got * 50 if there else 0; main.league.coins += got; said = "%s\n%s %d - %d %s\n%s" % [head, name_of(0), mine, theirs, foe_, "+%d COINS" % got]; if there: main.club.home(dice)
	main.league.store()
static func _through(t: Array) -> int: return t[0] if t[2] > t[3] else t[1]
func _next() -> void: var w: Array = ties[-1].map(_through); ties.append(range(0, w.size(), 2).map(func(i): return [w[i], w[i + 1], -1, -1])); _front()
func _front() -> void: # his tie stands first, and he on its left
	for i in ties[-1].size():
		var t: Array = ties[-1][i]; if 0 not in t.slice(0, 2): continue
		if t[1] == 0: t[1] = t[0]; t[0] = 0
		if ties[-1].size() == 4 and i > 1: ties[-1] = ties[-1].slice(2) + ties[-1].slice(0, 2); i -= 2
		if i == 1: var x = ties[-1][0]; ties[-1][0] = ties[-1][1]; ties[-1][1] = x
		return
func _rest() -> void:
	while true:
		for t in ties[-1]: if t[2] < 0: _lots(t)
		if ties[-1].size() == 1: return
		var w: Array = ties[-1].map(_through); ties.append(range(0, w.size(), 2).map(func(i): return [w[i], w[i + 1], -1, -1]))
func _lots(t: Array) -> void:
	var by := level(t[0]) - level(t[1]); t[2] = main.league._lot(by); t[3] = main.league._lot(-by); if t[2] == t[3]: t[2 if dice.randf() < 0.5 + by else 3] += 1
func champion() -> int: return _through(ties[-1][0]) if ties and ties[-1].size() == 1 and ties[-1][0][2] >= 0 else -1

func open() -> void: main.menu.open("world")
func line() -> String: return "Qualifiers and cups" if state == "" else "%s: %s" % [Nations.ALL[me][1], when_().to_lower()] if state == "on" else "%s have qualified!" % Nations.ALL[me][1] if state == "in" else "Champions!" if state == "won" else "%s are out" % Nations.ALL[me][1]
const KEEP := ["me", "kind", "teams", "played", "ties", "state", "won", "said"]
func write(c: ConfigFile) -> void: for k in KEEP: c.set_value(part, k, get(k))
func fetch() -> void:
	var c := ConfigFile.new(); var f: String = main.league.file; if f == "" or c.load(f) != OK: return
	var w = c.get_value(part, "won", {}); if w is Dictionary and w.keys().all(func(k): return Nations.ALL.has(k) and w[k] is int): won = w
	var z = c.get_value(part, "kind", "world") # one from before there were qualifiers is a World Cup, and goes on as one
	var k = c.get_value(part, "me", ""); var t = c.get_value(part, "teams", []); var p = c.get_value(part, "played", []); var q = c.get_value(part, "ties", []); var s = c.get_value(part, "state", "")
	if not (z is String and KINDS.has(z) and k is String and Nations.ALL.has(k) and s in ["on", "in", "out", "won"] and t is Array and t.size() == KINDS[z][0] and t[0] is String and t[0] == k and t.all(func(x): return x is String and Nations.ALL.has(x) and t.count(x) == 1)): return
	var n: int = KINDS[z][0]; var each := n / 2; var full: int = each * KINDS[z][1]; var deep: Array = {4: [4, 2, 1], 2: [2, 1], 0: []}[KINDS[z][2]]
	if not (p is Array and p.size() <= full and p.size() % each == 0 and range(p.size()).all(func(i): return p[i] is Array and p[i].size() == 5 and p[i].all(func(v): return v is int) and p[i][2] >= 0 and p[i][3] >= 0 and p[i][0] >= 0 and p[i][0] < n and p[i][1] >= 0 and p[i][1] < n)): return
	if not (q is Array and q.size() <= deep.size() and (q.size() > 0) == (p.size() == full and deep.size() > 0) and range(q.size()).all(func(i): return q[i] is Array and q[i].size() == deep[i] and q[i].all(func(x): return x is Array and x.size() == 4 and x.all(func(v): return v is int) and x[0] >= 0 and x[0] < n and x[1] >= 0 and x[1] < n))): return
	if s == "on" and (q.size() > 0 and q[-1][0][0] != 0 or deep.is_empty() and p.size() == full) or s == "in" and (deep or p.size() != full): return
	me = k; kind = z; teams = t; played = p; ties = q; state = s; said = str(c.get_value(part, "said", ""))
