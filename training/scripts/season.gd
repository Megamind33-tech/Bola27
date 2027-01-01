class_name Season extends RefCounted
## A season in one of the divisions with a club that is not the owner's own: who plays whom, the table. The career of one man and the manager both stand on it.
var main
var division := 0
var club := 0 ## the place of his club in League.TEAMS[division]
var season := 1
var round_ := 0
var rows := [] ## his club first: [won, drawn, lost, scored, let in]
var ended := false
var dice := RandomNumberGenerator.new()

# --- who plays whom. 0 = his club, 1 to 5 the others; the sixth team of each division is the owner's own
func _is(i: int) -> int: return club if i == 0 else range(6).filter(func(k): return k != club)[i - 1]
func own() -> String: return League.TEAMS[division][club]
func name_of(i: int) -> String: var k := _is(i); return own() if i == 0 else League.YOU if k == 5 else str(League.TEAMS[division][k])
func colours(i: int) -> Array:
	var k := _is(i); if k < 5: return League.SHIRTS[k]
	var c: Array = Club.KITS.BLUE; return c if Club._off(c[0], shirt()) > 0.28 else Club.KITS.WHITE
func level(i: int) -> float: return clampf(League.EASY[division] + 0.05 * (_is(i) % 5 - 2), 0.0, 2.0)
func rival() -> int: return main.league.pairs(round_)[0][1]
func foe() -> Dictionary:
	var i := rival(); var c := colours(i); var f := {"name": name_of(i), "shirt": c[0], "shorts": c[1], "level": level(i)}
	if _is(i) == 5: f.kit = Kit.club(f.name, c[0], c[1]).duplicate(); f.kit.emblem = main.club.emblem # the owner's own club wears its own emblem
	if _is(i) == 5: f.names = main.club.plays.map(func(k): return Club.called(k)) # and sends its own four
	return Clubs.fill(f, four().map(func(q): return q[0]))
func title() -> String: return League.DIVISIONS[division]
func when_() -> String: return "MATCH %d OF 5" % (round_ + 1)
func ground_() -> String: return Place.COURTS[(division + round_ + 1) % Place.COURTS.size()]
func shirt() -> Color: return League.SHIRTS[club][0]
func kit() -> Dictionary: return Kit.club(name_of(0), shirt(), League.SHIRTS[club][1])
func points(i: int) -> int: return rows[i][0] * 3 + rows[i][1]
func order() -> Array:
	var o := range(6); o.sort_custom(func(a, b):
		var x := [points(a), rows[a][3] - rows[a][4], rows[a][3]]; var y := [points(b), rows[b][3] - rows[b][4], rows[b][3]]; return x > y if x != y else a < b)
	return o
func _rows() -> void:
	rows = []; round_ = 0; ended = false
	for i in 6: rows.append([0, 0, 0, 0, 0])
func _book(a: int, b: int, x: int, y: int) -> void:
	for q in [[a, x, y], [b, y, x]]: var r: Array = rows[q[0]]; r[0 if q[1] > q[2] else 1 if q[1] == q[2] else 2] += 1; r[3] += q[1]; r[4] += q[2]
## The whole round: his own match as it ended, the others by lot.
func _round(mine: int, theirs: int) -> void:
	_book(0, rival(), mine, theirs); var p: Array = main.league.pairs(round_)
	for k in [1, 2]: var a: int = p[k][0]; var b: int = p[k][1]; _book(a, b, main.league._lot(level(a) - level(b)), main.league._lot(level(b) - level(a)))
	round_ += 1
# what each of the two says of his men
func four() -> Array: return [] ## goalkeeper first: [face, name, what he can do]
func field(_men: Array) -> void: pass
func called(_k: int) -> String: return ""
func team_skill() -> int:
	var s := 0.0
	for q in four(): for v in q[2]: s += v / float(q[2].size())
	return roundi(s / 4.0)
