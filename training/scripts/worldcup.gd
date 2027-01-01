class_name WorldCup extends RefCounted
## The world's cup of the street, under a name of its own: sixteen countries, four groups of four, the first two of each go on; quarter-final, semi-final, final. He picks a country and plays its men. A draw counts in the groups; after that the next goal wins.
const NAME := "STREET WORLD CUP"
const STAGES := ["GROUP MATCH", "QUARTER-FINAL", "SEMI-FINAL", "FINAL"]
const PAYS := [2, 4, 6, 20] ## stars for a win at each stage
const DAYS := [[[0, 1], [2, 3]], [[0, 2], [1, 3]], [[0, 3], [1, 2]]] ## who meets whom in a group
var main
var me := "" ## the country he plays for, "" = none chosen
var teams := [] ## sixteen codes; the first four are group A, and so on; he is number 0
var played := [] ## of the groups: [a, b, goals, goals, day]
var ties := [] ## for each later stage: [a, b, goals, goals]; -1 = not played yet
var state := "" ## on, out, won
var won := {} ## country -> how often
var said := ""
var dice := RandomNumberGenerator.new()

func _init(m) -> void: main = m; dice.randomize(); fetch()
var one: bool:
	get: return main.league.one
	set(v): main.league.one = v
func enter(k: String) -> void:
	if not Nations.ALL.has(k): return
	var rest := Nations.ALL.keys().filter(func(q): return q != k); rest.sort_custom(func(a, b): return Nations.ALL[a][2] > Nations.ALL[b][2]); var pots := []; for i in 4: pots.append(rest.slice(i * 8, i * 8 + 8)); # four pots by strength, so that no group is all giants
	for p in pots: _mix(p)
	var mine := 0; for i in 4: if k in _pot(i): mine = i
	teams = []; for g in 4:
		var four := []; for i in 4: four.append(k if g == 0 and i == mine else pots[i].pop_back())
		if g == 0: four.erase(k); four.push_front(k)
		teams += four
	me = k; state = "on"; said = ""; played = []; ties = []; main.league.store()
static func _pot(i: int) -> Array: var a := Nations.ALL.keys(); a.sort_custom(func(x, y): return Nations.ALL[x][2] > Nations.ALL[y][2]); return a.slice(i * 8, i * 8 + 8)
func _mix(a: Array) -> void: for i in range(a.size() - 1, 0, -1): var j := dice.randi() % (i + 1); var x = a[i]; a[i] = a[j]; a[j] = x
func leave() -> void: me = ""; teams = []; played = []; ties = []; state = ""; said = ""; main.league.store()

func day() -> int: return played.size() / 8
func stage() -> int: return clampi(ties.size(), 0, 3)
func grouped() -> bool: return ties.is_empty()
func rival() -> int: return DAYS[mini(day(), 2)][0][1] if grouped() else ties[-1][0][1]
func name_of(i: int) -> String: return Nations.name_of(teams[i])
func title() -> String: return NAME
func when_() -> String: return "GROUP A, MATCH %d" % (day() + 1) if grouped() else STAGES[stage()]
func ground_() -> String: return Place.VENUES[day() % 2] if grouped() else Place.VENUES[ties.size() % 2] ## the final is under the lights
func level(i: int) -> float: return clampf(Nations.ALL[teams[i]][2] + 0.02 * stage(), 0.0, 2.0)
func shirt() -> Color: return Nations.ALL[me][3]
func called(k: int) -> String: var i := Nations.faces(me).find(k); return Nations.ALL[me][6][i] if i >= 0 else ""
func foe() -> Dictionary: return Nations.side(teams[rival()], shirt(), Nations.faces(me), 0.02 * stage())
func field(men: Array) -> void: var f := Nations.faces(me); for i in 4: main.club.wear(men[i], i, f[i], Nations.can(me, i), Kit.nation(me, shirt(), Nations.ALL[me][4]))

## The table of a group: [team, points, goals for, goals against], best first.
func table(g: int) -> Array:
	var rows := range(4).map(func(i): return [g * 4 + i, 0, 0, 0])
	for q in played: if q[0] / 4 == g:
		var a: Array = rows[q[0] % 4]; var b: Array = rows[q[1] % 4]; a[2] += q[2]; a[3] += q[3]; b[2] += q[3]; b[3] += q[2]
		if q[2] == q[3]: a[1] += 1; b[1] += 1
		elif q[2] > q[3]: a[1] += 3
		else: b[1] += 3
	rows.sort_custom(func(a, b): return [a[1], a[2] - a[3], a[2], -a[0]] > [b[1], b[2] - b[3], b[2], -b[0]]); return rows

func finish(mine: int, theirs: int) -> void:
	if state != "on": return
	var at := stage(); var foe_ := name_of(rival()); var beat := mine > theirs; var got: int = PAYS[at] if beat else 1 if at == 0 and mine == theirs else 0; var head := "A WIN" if beat else "A DRAW" if mine == theirs else "BEATEN"
	if grouped():
		var d := day(); for g in 4: for q in DAYS[d]:
			var a: int = g * 4 + q[0]; var b: int = g * 4 + q[1]; if a == 0: played.append([a, b, mine, theirs, d]); continue
			var by := level(a) - level(b); played.append([a, b, main.league._lot(by), main.league._lot(-by), d])
		if d == 2: # the groups are over
			var t := range(4).map(func(g): return table(g)); var first := [[t[0][0][0], t[1][1][0]], [t[2][0][0], t[3][1][0]], [t[1][0][0], t[0][1][0]], [t[3][0][0], t[2][1][0]]]
			ties = [first.map(func(q): return [q[0], q[1], -1, -1])]; _front(); var on_: bool = ties[-1][0][0] == 0; head = "THROUGH TO THE QUARTER-FINALS" if on_ else "OUT IN THE GROUPS"; if not on_: state = "out"; _rest()
	else:
		var now: Array = ties[-1]; now[0][2] = mine; now[0][3] = theirs; for t in now.slice(1): _lots(t)
		if not beat: state = "out"; head = "OUT IN THE " + STAGES[at]; _rest()
		elif at == 3: state = "won"; won[me] = int(won.get(me, 0)) + 1; head = "CHAMPIONS OF THE WORLD"; main.league.cabinet_("world", NAME, Nations.name_of(me))
		else: _next(); head = "THROUGH TO THE " + STAGES[at + 1]
	got *= 50; main.league.coins += got; said = "%s\n%s %d - %d %s\n%s" % [head, name_of(0), mine, theirs, foe_, "+%d COINS" % got]; main.club.home(dice); main.league.store()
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
func champion() -> int: return _through(ties[-1][0]) if ties.size() == 3 and ties[-1][0][2] >= 0 else -1

func open() -> void: main.menu.open("world")
func line() -> String: return "Pick your country" if state == "" else "%s: %s" % [Nations.ALL[me][1], when_().to_lower()] if state == "on" else "Champions!" if state == "won" else "%s are out" % Nations.ALL[me][1]
func write(c: ConfigFile) -> void: for k in ["me", "teams", "played", "ties", "state", "won", "said"]: c.set_value("world", k, get(k))
func fetch() -> void:
	var c := ConfigFile.new(); var f: String = main.league.file; if f == "" or c.load(f) != OK: return
	var w = c.get_value("world", "won", {}); if w is Dictionary and w.keys().all(func(k): return Nations.ALL.has(k) and w[k] is int): won = w
	var k = c.get_value("world", "me", ""); var t = c.get_value("world", "teams", []); var p = c.get_value("world", "played", []); var q = c.get_value("world", "ties", []); var s = c.get_value("world", "state", "")
	if not (k is String and Nations.ALL.has(k) and s in ["on", "out", "won"] and t is Array and t.size() == 16 and t[0] is String and t[0] == k and t.all(func(x): return x is String and Nations.ALL.has(x) and t.count(x) == 1)): return
	if not (p is Array and p.size() in [0, 8, 16, 24] and range(p.size()).all(func(i): return p[i] is Array and p[i].size() == 5 and p[i].all(func(v): return v is int) and p[i][2] >= 0 and p[i][3] >= 0 and p[i][0] >= 0 and p[i][0] < 16 and p[i][1] >= 0 and p[i][1] < 16)): return
	if not (q is Array and q.size() <= 3 and (q.size() > 0) == (p.size() == 24) and range(q.size()).all(func(n): return q[n] is Array and q[n].size() == [4, 2, 1][n] and q[n].all(func(x): return x is Array and x.size() == 4 and x.all(func(v): return v is int) and x[0] >= 0 and x[0] < 16 and x[1] >= 0 and x[1] < 16))): return
	if s == "on" and q.size() > 0 and q[-1][0][0] != 0: return
	me = k; teams = t; played = p; ties = q; state = s; said = str(c.get_value("world", "said", ""))
