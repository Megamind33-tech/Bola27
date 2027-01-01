class_name Board extends Control
## The graphics behind and beside the analysts: the score, a goal drawn on the pitch, the shots, a man and his number, the numbers of the match, the table, the last results. It builds itself up while they talk. Drawn for 740 by 420.
const W := 740.0
const H := 420.0
var f: Fives
var what := {}
var _t := 0.0
var us: Dictionary
var them: Dictionary
func _init() -> void: mouse_filter = MOUSE_FILTER_IGNORE; clip_contents = true
func _process(dt: float) -> void: _t += dt
func paint(side: int) -> Color: return Club.bright(us.shirt if side == 0 else them.shirt)
func show_(fives: Fives, w: Dictionary) -> void:
	f = fives; what = w; _t = 0.0; size = Vector2(W, H); for c in get_children(): remove_child(c); c.queue_free()
	us = {"name": f.name_, "shirt": f.shirt(), "nation": f.land(), "kit": f.kit()}; them = f.rival; Ui.shade(self, Rect2(0, 0, W, H), Color(0.03, 0.07, 0.20), Color(0.01, 0.025, 0.09)); call("_" + str(w.kind)); var ink := Ink.new(); ink.b = self; ink.size = size; ink.mouse_filter = MOUSE_FILTER_IGNORE; add_child(ink)
func _title(a: String, b := "") -> void:
	Ui.bar(self, Rect2(0, 0, W, 58), Color(0.05, 0.13, 0.36), Color(0.03, 0.07, 0.20)); Ui.box(self, Rect2(0, 0, 12, 58), Ui.GOLD, 0); Ui.text(self, a, Rect2(32, 0, 480, 58), 38, Color.WHITE, "Bold"); if b: Ui.text(self, b, Rect2(W - 330, 0, 310, 58), 26, Ui.GOLD, "Bold", HORIZONTAL_ALIGNMENT_RIGHT)
func _in(at: float, long := 0.5) -> float: return Tv.ease_((_t - at) / long)

func _score() -> void:
	_title("FULL TIME", str(f.contest.title()) if f.contest else "FRIENDLY")
	for i in 2:
		var x := 30.0 + 455.0 * i; var q: Dictionary = us if i == 0 else them; var p := Ui.shade(self, Rect2(x, 84, 225, 190), paint(i).darkened(0.2), paint(i).darkened(0.7)); Menu._mark(p, q, Rect2(57, 20, 110, 82)); Ui.text(p, q.name, Rect2(4, 126, 217, 56), 32 if str(q.name).length() < 13 else 25, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER); var y := 284.0
		for s: String in f.tale.scorers(i).slice(0, 4): Ui.text(self, s, Rect2(x if i == 0 else x - 95, y, 320, 30), 22, Color.WHITE, "SemiBold", HORIZONTAL_ALIGNMENT_LEFT if i == 0 else HORIZONTAL_ALIGNMENT_RIGHT); y += 31.0
	Ui.text(self, "%d - %d" % [f.sides[0].score, f.sides[1].score], Rect2(255, 110, 230, 130), 104, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER)
func _versus() -> void:
	_title("TONIGHT", str(f.contest.title()) if f.contest else "FRIENDLY"); var u := [League.skill(f.contest.level(0)) if f.contest is Season else Nations.good(f.land()) if f.land() else main_skill(), int(them.get("good", League.skill(them.level)))]
	for i in 2:
		var x := 30.0 + 455.0 * i; var q: Dictionary = us if i == 0 else them; var p := Ui.shade(self, Rect2(x, 84, 225, 300), paint(i).darkened(0.2), paint(i).darkened(0.7)); Menu._mark(p, q, Rect2(57, 26, 110, 82)); Ui.text(p, q.name, Rect2(4, 132, 217, 56), 32 if str(q.name).length() < 13 else 25, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER); Ui.text(p, str(u[i]), Rect2(0, 186, 225, 76), 66, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER); Ui.text(p, "SKILL", Rect2(0, 256, 225, 30), 20, Color(1, 1, 1, 0.7), "SemiBold", HORIZONTAL_ALIGNMENT_CENTER)
	Ui.text(self, "V", Rect2(255, 150, 230, 130), 104, Ui.GOLD, "Bold", HORIZONTAL_ALIGNMENT_CENTER); Ui.text(self, str(f.contest.when_()) if f.contest else "KICK-OFF", Rect2(255, 290, 230, 40), 25, Color.WHITE, "SemiBold", HORIZONTAL_ALIGNMENT_CENTER)
func main_skill() -> int: return roundi(f.main.club.plays.reduce(func(a, k): return a + f.main.club.can(k).reduce(func(x, y): return x + y, 0.0) / f.main.club.can(k).size(), 0.0) / 4.0)
func _man() -> void:
	var g: Dictionary = what.g; var side: int = g.get("side", 0); var p := Ui.shade(self, Rect2(0, 0, 330, H), paint(side).darkened(0.15), paint(side).darkened(0.7)); p.clip_contents = true; Ui.portrait(p, g.face, Vector2(-22, 30), 420.0, f.kit() if side == 0 else Kit.side(f.rival))
	Ui.text(self, g.name, Rect2(356, 30, 370, 70), 54 if str(g.name).length() < 11 else 40, Color.WHITE, "Bold"); Ui.box(self, Rect2(358, 100, 90, 5), Ui.GOLD, 0); var big: String = what.big
	if big: Ui.text(self, big, Rect2(352, 108, 370, 150), 150, Ui.GOLD, "Bold"); Ui.text(self, what.what, Rect2(358, 256, 360, 50), 40, Color.WHITE, "Bold")
	else: Ui.text(self, what.what, Rect2(358, 130, 360, 60), 27, Color.WHITE, "SemiBold")
	var mine := f.tale.goals.filter(func(q): return q.side == side and not q.own and q.name == g.name); if mine: Ui.text(self, "  ".join(mine.map(func(q): return Tale.at_(q.clock))), Rect2(358, 312, 370, 40), 28, Ui.DIM, "SemiBold"); Ui.text(self, "FASTEST SHOT %d KM/H" % mine.map(func(q): return q.kmh).max(), Rect2(358, 352, 370, 40), 24, Ui.DIM, "SemiBold")
func _stats() -> void:
	_title("THE NUMBERS", "%d - %d" % [f.sides[0].score, f.sides[1].score]); var s: Dictionary = f.stats; var all: float = maxf(s.had[0] + s.had[1], 1.0); var rows := [["POSSESSION", s.had[0] / all * 100.0, s.had[1] / all * 100.0, "%"], ["SHOTS", s.shots[0], s.shots[1], ""], ["GOOD PASSES", s.good[0], s.good[1], ""], ["WON BACK", s.won[0], s.won[1], ""], ["SAVES", s.saves[0], s.saves[1], ""]]; var y := 76.0; _bars = []; _ink = [paint(0), paint(1)]
	for q in rows: Ui.text(self, "%d%s" % [q[1], q[3]], Rect2(24, y, 110, 44), 34, Color.WHITE, "Bold"); Ui.text(self, "%d%s" % [q[2], q[3]], Rect2(W - 134, y, 110, 44), 34, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_RIGHT); Ui.text(self, q[0], Rect2(220, y, 300, 44), 25, Ui.DIM, "SemiBold", HORIZONTAL_ALIGNMENT_CENTER); _bars.append([y + 46.0, float(q[1]), float(q[2])]); y += 66.0
var _bars := []
var _ink := []
func _table() -> void:
	var c: Season = f.contest; _title(c.title(), c.when_() if not c.ended else "FINAL TABLE"); var y := 70.0; var n := 1
	for i: int in c.order():
		var me := i == 0; var r: Array = c.rows[i]; var p := Ui.box(self, Rect2(20, y, W - 40, 54), Ui.GOLD if me else Color(1, 1, 1, 0.07), 2); var ink := Ui.NAVY if me else Color.WHITE; Ui.text(p, str(n), Rect2(16, 0, 40, 54), 32, ink, "Bold"); Emblem.put(p, c.emblem_(i), Vector2(54, 3), 48.0); Ui.text(p, c.name_of(i), Rect2(116, 0, 330, 54), 31, ink, "Bold"); Ui.text(p, "%d-%d-%d" % [r[0], r[1], r[2]], Rect2(430, 0, 130, 54), 25, ink, "SemiBold", HORIZONTAL_ALIGNMENT_CENTER); Ui.text(p, str(c.points(i)), Rect2(590, 0, 90, 54), 36, ink, "Bold", HORIZONTAL_ALIGNMENT_RIGHT); n += 1; y += 58.0
func _form() -> void:
	_title("THE LAST MATCHES", what.title); var q := str(Told.form.get(what.title, "")).right(6); var x := W / 2.0 - q.length() * 55.0; Menu._mark(self, us, Rect2(W / 2.0 - 60, 84, 120, 90)); Ui.text(self, us.name, Rect2(0, 190, W, 50), 38, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER)
	for k in q: var p := Ui.box(self, Rect2(x, 262, 98, 98), {"W": Ui.GREEN, "D": Color(0.45, 0.50, 0.60), "L": Ui.RED}[k], 6); Ui.text(p, k, Rect2(0, 0, 98, 98), 62, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER); x += 110.0
	Ui.text(self, "the newest on the right", Rect2(0, 368, W, 34), 20, Ui.DIM, "Medium", HORIZONTAL_ALIGNMENT_CENTER)
func _goal() -> void:
	var g: Dictionary = what.g; _title("%s  %s" % [Tale.at_(g.clock), g.name], "%d KM/H  ·  %d M" % [g.kmh, roundi(g.far)]); if g.how: Ui.text(self, g.how, Rect2(24, H - 46, 420, 40), 30, Ui.GOLD, "Bold")
	if g.by: Ui.text(self, "ASSIST  " + g.by.name, Rect2(W - 420, H - 46, 396, 40), 26, Color.WHITE, "SemiBold", HORIZONTAL_ALIGNMENT_RIGHT)
func _shots() -> void:
	_title("EVERY SHOT", "%d  -  %d" % [f.stats.shots[0], f.stats.shots[1]]); Ui.text(self, us.name, Rect2(24, H - 44, 340, 36), 26, paint(0).lightened(0.25), "Bold"); Ui.text(self, them.name, Rect2(W - 364, H - 44, 340, 36), 26, paint(1).lightened(0.25), "Bold", HORIZONTAL_ALIGNMENT_RIGHT)
func _course() -> void:
	_title("HOW IT WENT", "%d - %d" % [f.sides[0].score, f.sides[1].score]); Ui.text(self, us.name, Rect2(20, 64, 300, 36), 25, Color.WHITE, "Bold"); Ui.text(self, them.name, Rect2(20, H - 50, 300, 36), 25, Color.WHITE, "Bold"); Ui.text(self, "0:00", Rect2(20, 222, 80, 30), 20, Ui.DIM); Ui.text(self, Tale.at_(Fives.HALF * 2.0), Rect2(W - 90, 222, 80, 30), 20, Ui.DIM)
	for g in f.tale.goals: var x := 40.0 + clampf(g.clock / (Fives.HALF * 2.0), 0, 1) * (W - 80.0); Ui.text(self, "%d-%d" % [g.a, g.b], Rect2(x - 45, 128 if g.side == 0 else 262, 90, 34), 27, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER); Ui.text(self, g.name.left(10), Rect2(x - 70, 104 if g.side == 0 else 292, 140, 26), 18, Ui.DIM, "SemiBold", HORIZONTAL_ALIGNMENT_CENTER)
func _spot(p: Vector2) -> Vector2: return Vector2(W / 2.0 + p.x / Fives.L * 325.0, 212.0 + p.y / Fives.B * 142.0)
func _pitch(on: Control) -> void:
	var line := Color(1, 1, 1, 0.55); on.draw_rect(Rect2(W / 2.0 - 325, 70, 650, 284), Color(0.05, 0.28, 0.20)); for i in 10: if i % 2: on.draw_rect(Rect2(W / 2.0 - 325 + 65 * i, 70, 65, 284), Color(1, 1, 1, 0.035))
	on.draw_rect(Rect2(W / 2.0 - 325, 70, 650, 284), line, false, 3.0); on.draw_line(Vector2(W / 2.0, 70), Vector2(W / 2.0, 354), line, 3.0); on.draw_arc(Vector2(W / 2.0, 212), 40.0, 0, TAU, 40, line, 3.0, true)
	for s in [-1.0, 1.0]: on.draw_arc(Vector2(W / 2.0 + s * 325.0, 212), 78.0, PI / 2.0 if s > 0 else -PI / 2.0, PI * 1.5 if s > 0 else PI / 2.0, 30, line, 3.0, true); on.draw_rect(Rect2(W / 2.0 + s * 325.0 - (0.0 if s > 0 else 9.0), 188, 9, 48), Color.WHITE)
## What moves is drawn above the rest, by a sheet of its own.
class Ink extends Control:
	var b: Board
	func _process(_d: float) -> void: queue_redraw()
	func _draw() -> void: b._over(self)
func _over(on: Control) -> void:
	if str(what.get("kind", "")) in ["goal", "shots"]: _pitch(on)
	match str(what.get("kind", "")):
		"stats":
			for i in _bars.size():
				var q: Array = _bars[i]; var most := maxf(q[1] + q[2], 1.0); var u := _in(0.3 + 0.12 * i, 0.7); on.draw_rect(Rect2(24, q[0], W - 48, 8), Color(1, 1, 1, 0.08)); var a: float = (W - 52.0) * q[1] / most * u; var c: float = (W - 52.0) * q[2] / most * u; on.draw_rect(Rect2(24, q[0], a, 8), (_ink[0] as Color).lightened(0.15)); on.draw_rect(Rect2(W - 24 - c, q[0], c, 8), (_ink[1] as Color).lightened(0.15))
		"goal":
			var g: Dictionary = what.g; var s: float = 1.0 if g.side == 0 else -1.0; var from := _spot(g.at * s); var to := _spot(Vector2(Fives.L * s, 0)); var u := _in(0.5, 0.9); var mid := (from + to) / 2.0 + Vector2(0, -26); var pts := PackedVector2Array(); for i in int(24 * u) + 1: var k := i / 24.0; pts.append(from.lerp(mid, k).lerp(mid.lerp(to, k), k))
			if pts.size() > 1: on.draw_polyline(pts, Color(0, 0, 0, 0.45), 9.0, true); on.draw_polyline(pts, Ui.GOLD, 5.0, true); on.draw_circle(pts[-1], 9.0, Color.WHITE, true, -1.0, true)
			on.draw_circle(from, 15.0, Color.WHITE, true, -1.0, true); on.draw_circle(from, 11.0, paint(g.side), true, -1.0, true); on.draw_arc(from, 15.0 + 22.0 * fmod(_t, 1.3) / 1.3, 0, TAU, 32, Color(1, 1, 1, 0.8 * (1.0 - fmod(_t, 1.3) / 1.3)), 3.0, true)
		"shots":
			var i := 0
			for q in f.tale.shots:
				var u := _in(0.3 + 0.08 * i); i += 1; if u <= 0.0: continue
				var s: float = 1.0 if q.side == 0 else -1.0; var p := _spot(q.at * s); var goal: bool = q.end == "GOAL"; var c := paint(q.side).lightened(0.2); if goal: on.draw_line(p, _spot(Vector2(Fives.L * s, 0)), Color(c, 0.5 * u), 3.0, true)
				on.draw_circle(p, (13.0 if goal else 9.0) * u, Color.WHITE if goal else c, true, -1.0, true); if goal: on.draw_circle(p, 9.0 * u, c, true, -1.0, true)
		"course":
			var u := _in(0.2, 1.4); on.draw_rect(Rect2(40, 208, W - 80, 6), Color(1, 1, 1, 0.15)); on.draw_rect(Rect2(40, 208, (W - 80) * u, 6), Ui.GOLD); on.draw_rect(Rect2(W / 2.0 - 1, 196, 3, 30), Color(1, 1, 1, 0.5))
			for g in f.tale.goals:
				var k: float = clampf(g.clock / (Fives.HALF * 2.0), 0, 1); if k > u: continue
				var x := 40.0 + k * (W - 80.0); var y := 172.0 if g.side == 0 else 250.0; on.draw_line(Vector2(x, 211), Vector2(x, y), paint(g.side).lightened(0.2), 4.0); on.draw_circle(Vector2(x, 211), 11.0, Color.WHITE, true, -1.0, true); on.draw_circle(Vector2(x, 211), 8.0, paint(g.side), true, -1.0, true)
