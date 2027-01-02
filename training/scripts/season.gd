class_name Season extends RefCounted
## A season in one league of the pyramid: who plays whom, the table. The career of one man and the owner of a club both stand on it.
const ROUNDS := 10 ## everybody twice against everybody
var main
var world := Pyramid.fresh()
var me := "RED CLAY" ## his club
var division := 1 ## and in which league it is
var season := 1
var round_ := 0
var rows := [] ## his club first: [won, drawn, lost, scored, let in]
var ended := false
var results := [] ## of the last round
var dice := RandomNumberGenerator.new()

# --- who plays whom. 0 = his club, 1 to 5 the others
func id_(i: int) -> String: return me if i == 0 else world[division].filter(func(k): return k != me)[i - 1]
func own() -> String: return called_(me)
static func called_(id: String) -> String: return League.YOU if id == "@" else id
func name_of(i: int) -> String: return called_(id_(i))
func colours(i: int) -> Array: return [shirt(), shirt()] if i == 0 else away(id_(i), shirt())
## What they wear: their own, or if that looks like his, something else.
static func away(id: String, than: Color) -> Array:
	var c := Pyramid.colours(id); if Club._off(c[0], than) > 0.28: return c
	for k in [Kit.INKS[16], Kit.INKS[19], Kit.INKS[9]]: if Club._off(k, than) > 0.28: return [k, c[1]]
	return c
func emblem_(i: int) -> Dictionary: return main.club.emblem if id_(i) == "@" else Emblem.of(name_of(i), Pyramid.colours(id_(i))[0])
func level(i: int) -> float: return Pyramid.level(id_(i), division)
func good(i: int) -> int: return Pyramid.good(level(i))
func pairs(r: int) -> Array: return main.league.pairs(r % 5)
func rival() -> int: return pairs(round_)[0][1]
func foe() -> Dictionary:
	var i := rival(); var c := colours(i); var f := {"name": name_of(i), "shirt": c[0], "shorts": c[1], "level": level(i), "good": good(i)}
	if id_(i) == "@": f.kit = Kit.club(f.name, c[0], c[1]).duplicate(); f.kit.emblem = main.club.emblem; f.names = main.club.plays.map(func(k): return Club.called(k)) # the owner's own club wears its own emblem and sends its own four
	return Clubs.fill(f, four().map(func(q): return q[0]))
func title() -> String: return Pyramid.TIERS[division]
func when_() -> String: return "MATCH %d OF %d" % [round_ + 1, ROUNDS]
const HOMES := [["estate", "beach", "school"], ["estate", "roof", "beach"], ["school", "roof", "estate"], ["roof", "school", "beach"], ["arena", "school", "roof"], ["arena", "stadium", "arena"]] ## the higher, the better the places
func ground_() -> String: return HOMES[division][round_ % 3]
## The place decides it, not the player: indoors and in the two highest leagues it is futsal.
func rules_() -> String: return "futsal" if division >= 4 or ground_() == "school" else "street"
func shirt() -> Color: return Pyramid.colours(me)[0]
func kit() -> Dictionary: return main.club.look() if me == "@" else Kit.club(own(), shirt(), Pyramid.colours(me)[1])
func points(i: int) -> int: return rows[i][0] * 3 + rows[i][1]
func order() -> Array:
	var o := range(6); o.sort_custom(func(a, b):
		var x := [points(a), rows[a][3] - rows[a][4], rows[a][3]]; var y := [points(b), rows[b][3] - rows[b][4], rows[b][3]]; return x > y if x != y else a < b)
	return o
func place_() -> int: return order().find(0) + 1
func _rows() -> void:
	rows = []; round_ = 0; ended = false; results = []
	for i in 6: rows.append([0, 0, 0, 0, 0])
func _book(a: int, b: int, x: int, y: int) -> void:
	for q in [[a, x, y], [b, y, x]]: var r: Array = rows[q[0]]; r[0 if q[1] > q[2] else 1 if q[1] == q[2] else 2] += 1; r[3] += q[1]; r[4] += q[2]
	results.append([a, x, y, b])
## The whole round: his own match as it ended, the others by lot.
func _round(mine: int, theirs: int) -> void:
	results = []; _book(0, rival(), mine, theirs); var p := pairs(round_)
	for k in [1, 2]: var a: int = p[k][0]; var b: int = p[k][1]; _book(a, b, main.league._lot(level(a) - level(b)), main.league._lot(level(b) - level(a)))
	round_ += 1; if main.globe: main.globe.round_(self, round_ - 1)
## The season is over in every league.
func _turn() -> void: world = Pyramid.turn(world, [division, order().map(id_)], dice); division = Pyramid.tier(world, me); season += 1
func move() -> int: var at := place_(); return 1 if at <= 2 and division < 5 else -1 if at >= 5 and division > 0 else 0 ## his club goes up, or down

# --- how men grow. What a man does in a match he gets better at, slowly, and the better he is the slower: an ordinary player needs some forty matches from 60 to 70 and three hundred to 90, a very good one half of that.
const STEP := 0.26 ## so many points of his overall for an ordinary match at 60
static func pace_(v: float) -> float: return STEP * exp(-(maxf(v, 50.0) - 60.0) / 15.0)
## what: what he did of each thing. x: how well he played (1 = ordinary), and all that helps. Gives back [[thing, points]] for every whole point.
static func grow(can: Array, what: Array, x: float, top := 97.0) -> Array:
	var n := can.size(); var sum := 0.0; var o := []; for i in n: sum += what[i] if i < what.size() else 0.0
	for i in n:
		var share: float = 0.3 / n + 0.7 * ((what[i] / sum) if sum > 0.01 and i < what.size() else 1.0 / n); var was := int(can[i] + 0.0001)
		can[i] = minf(can[i] + minf(x * share * n * pace_(can[i]), 1.0), top); if int(can[i] + 0.0001) > was: o.append([i, int(can[i] + 0.0001) - was])
	return o
# what each of the two says of his men
func four() -> Array: return [] ## goalkeeper first: [face, name, what he can do]
func field(_men: Array) -> void: pass
func called(_k: int) -> String: return ""
func team_skill() -> int:
	var s := 0.0
	for q in four(): for v in q[2]: s += v / float(q[2].size())
	return roundi(s / 4.0)
