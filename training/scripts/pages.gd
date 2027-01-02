class_name Pages extends RefCounted
## The pages about people and money: one man in every detail, the career of a player, the owner's club, the store, the trophies, the pyramid of leagues. Menu opens them.
var m: Menu
var tab := "NEXT" ## of the career
var office := "TEAM" ## of the club owner
var shelf := "boots" ## of the store
var level_ := -1 ## which league of the pyramid is looked at
var tell := "" ## what the last touch brought
var made := {"name": "", "face": 4, "place": 3, "left": false}
var looked := {} ## the man on the page "card": see card()
var back := "home"
const LIT := Color(0.16, 0.80, 0.56)
const LOW := Color(1.0, 0.42, 0.38)
const GLASS := Color(0.030, 0.050, 0.110, 0.94)
const PLACE := ["GK", "DF", "MF", "FW"]
const SAYS := {"START": "YOU START", "BENCH": "YOU START ON THE BENCH", "OUT": "NOT IN THE SQUAD", "INJURED": "INJURED", "BANNED": "BANNED"}

var atlas: Atlas
func _init(menu: Menu) -> void: m = menu; atlas = Atlas.new(self)
func glass(r: Rect2) -> Panel: var p := Ui.box(m, r, GLASS, 4); p.clip_contents = true; return p
func t(on: Control, s: String, r: Rect2, high: int, c := Color.WHITE, w := "Bold", side := HORIZONTAL_ALIGNMENT_LEFT) -> Label: return Ui.text(on, s, r, high, c, w, side)
func right(on: Control, s: String, r: Rect2, high: int, c := Color.WHITE, w := "Bold") -> Label: return Ui.text(on, s, r, high, c, w, HORIZONTAL_ALIGNMENT_RIGHT)
func meter(on: Control, r: Rect2, v: float, c: Color) -> void: Ui.box(on, r, Color(1, 1, 1, 0.12), 2); if v > 0.0: Ui.box(on, Rect2(r.position, Vector2(maxf(r.size.x * clampf(v, 0.0, 1.0), 3.0), r.size.y)), c, 2)
static func ink(v: float) -> Color: return LIT if v >= 80 else Color(0.62, 0.84, 0.30) if v >= 70 else Ui.GOLD if v >= 60 else Color(1.0, 0.56, 0.20)
func money(on: Control, r: Rect2, n: int, high := 24, word := "") -> void: coin(on, r.position + Vector2(r.size.y * 0.5, r.size.y * 0.5), r.size.y * 0.72); t(on, "%s%s" % [figure(n), word], Rect2(r.position + Vector2(r.size.y * 1.0, 0), r.size - Vector2(r.size.y, 0)), high)
static func coin(on: Control, at: Vector2, big: float) -> void: var q := TextureRect.new(); q.texture = Pic.of("res://assets/ui/coin.webp"); q.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; q.position = at - Vector2.ONE * big / 2.0; q.size = Vector2.ONE * big; q.mouse_filter = Control.MOUSE_FILTER_IGNORE; on.add_child(q)
static func figure(n: int) -> String: # 12 400
	var s := str(n); return s if s.length() < 5 else s.substr(0, s.length() - 3) + " " + s.substr(s.length() - 3) if s.length() < 7 else "%.1f MILLION" % (n / 1000000.0)
func cup(on: Control, k: String, at: Vector2, high: float, light := 1.0) -> void: Ui.figure(on, "cups/" + k, at, high, light)
func tabs(list: Array, now: String, x: float, w: float, do: Callable) -> void:
	var e := w / list.size()
	for i in list.size(): var k: String = list[i]; var p := Ui.box(m, Rect2(x + e * i, 92, e - 4, 52), Color.WHITE if k == now else Color(Ui.NAVY, 0.92), 3); t(p, k, Rect2(0, 0, e - 4, 52), 27, Ui.NAVY if k == now else Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER); m._hit(k, p, do.bind(k))
func back_(s: Vector2, do: Callable) -> void: m._key("BACK", Rect2(48, s.y - 84, 170, 56), do)

# --- one man
class Radar extends Control:
	var v := []
	func _draw() -> void:
		if v.size() < 3 or size.x < 2.0: return
		var c := size / 2.0; var r := minf(c.x, c.y); var n := v.size(); var at := func(i: int, u: float) -> Vector2: return c + Vector2.from_angle(-PI / 2 + TAU * i / n) * r * u
		for ring in [1.0, 0.75, 0.5, 0.25]: var o := PackedVector2Array(); for i in n + 1: o.append(at.call(i % n, ring)); draw_polyline(o, Color(1, 1, 1, 0.16), 1.5, true)
		var p := PackedVector2Array()
		for i in n: draw_line(c, at.call(i, 1.0), Color(1, 1, 1, 0.12), 1.5, true); p.append(at.call(i, clampf((float(v[i]) - 35.0) / 64.0, 0.05, 1.0)))
		draw_colored_polygon(p, Color(1.0, 0.80, 0.17, 0.42)); p.append(p[0]); draw_polyline(p, Ui.GOLD, 3.0, true)
## Small marks in a row: so many of five.
func five(on: Control, at: Vector2, n: int) -> void: for i in 5: Ui.box(on, Rect2(at.x + 19 * i, at.y, 15, 15), Ui.GOLD if i < n else Color(1, 1, 1, 0.16), 3)
## q: name, face, place, can, kit, whose (the club's name), fresh, out, and if there is anything: marks, rows [[word, figure]], under (one line), way (true: the part behind the dot is shown).
func sheet(s: Vector2, q: Dictionary, top := 156.0) -> void:
	var high := s.y - top - 104.0; var spot: int = q.place; var can: Array = q.can; var b: Dictionary = q.trait; var paint := Club.bright(q.kit.shirt); var wide := s.x - 96.0; var a := minf(wide * 0.27, 420.0)
	# he himself, on the colour of his club
	var p := Ui.shade(m, Rect2(48, top, a, high), paint.darkened(0.25), Ui.NAVY); p.clip_contents = true; Emblem.put(p, q.kit.emblem, Vector2(a * 0.5 - high * 0.36, high * 0.05), high * 0.72).modulate.a = 0.13; m.statue(p, q, Vector2(a * 0.5 - high * 0.505, -high * 0.02), high * 1.10); Ui.shade(p, Rect2(0, high - 150, a, 150), Color(Ui.NAVY, 0.0), Color(Ui.NAVY, 0.98))
	t(p, str(Career.total(can)), Rect2(16, 6, 110, 74), 70, Ui.GOLD); t(p, PLACE[spot], Rect2(20, 72, 80, 34), 30); Emblem.put(p, q.kit.emblem, Vector2(18, 112), 56.0); t(p, q.name, Rect2(18, high - 84, a - 30, 50), 42); t(p, q.whose, Rect2(18, high - 40, a - 30, 30), 21, Ui.DIM, "SemiBold")
	# what he can do
	var x := 48.0 + a + 12.0; var w := (wide - a - 24.0) * 0.52; var c := glass(Rect2(x, top, w, high)); t(c, "ATTRIBUTES", Rect2(20, 6, 200, 36), 22, Ui.DIM); var names: Array = Club.TELLS[0 if spot == 0 else 1]; var ra := minf(high * 0.40, w * 0.40); var rd := Radar.new(); rd.v = can; rd.size = Vector2(ra, ra); rd.position = Vector2(w - ra - 34, 34); rd.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.add_child(rd)
	for i in can.size(): var d := rd.position + Vector2(ra, ra) / 2.0 + Vector2.from_angle(-PI / 2 + TAU * i / can.size()) * (ra * 0.5 + 13.0); t(c, str(names[i]).left(3), Rect2(d.x - 24, d.y - 11, 48, 22), 16, Ui.DIM, "Bold", HORIZONTAL_ALIGNMENT_CENTER)
	t(c, "CONDITION", Rect2(20, 48, 150, 28), 19, Ui.DIM, "SemiBold"); meter(c, Rect2(20, 80, w - ra - 90, 12), q.fresh, LIT if q.fresh > 0.66 else Ui.GOLD if q.fresh > 0.4 else LOW); var y := 98.0
	t(c, q.out if q.get("out", "") else "FRESH" if q.fresh > 0.85 else "A LITTLE TIRED" if q.fresh > 0.66 else "TIRED" if q.fresh > 0.4 else "WORN OUT", Rect2(20, y, w - ra - 70, 28), 20, LOW if q.get("out", "") else Color.WHITE, "SemiBold"); y += 34.0
	if q.get("marks", []):
		t(c, "LAST MATCHES", Rect2(20, y, 180, 28), 19, Ui.DIM, "SemiBold"); y += 30.0
		for i in q.marks.size(): var v: float = q.marks[i]; var k := Ui.box(c, Rect2(20 + 50 * i, y, 45, 32), LIT.darkened(0.25) if v >= 7.0 else Color(0.60, 0.46, 0.06) if v >= 6.0 else Color(0.62, 0.16, 0.16), 4); t(k, "%.1f" % v, Rect2(0, 0, 45, 32), 21, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER)
	y = 42.0 + ra + 26.0; var step := (high - y - 8.0) / can.size()
	for i in can.size():
		var v := int(float(can[i]) + 0.0001); t(c, names[i], Rect2(20, y, 150, step), 24); meter(c, Rect2(164, y + step * 0.5 - 7, w - 250, 14), (float(can[i]) - 30.0) / 69.0, ink(v)); right(c, str(v), Rect2(w - 76, y, 56, step), 31, ink(v))
		if q.get("way", false): meter(c, Rect2(164, y + step * 0.5 + 11, w - 250, 4), fmod(float(can[i]) + 0.0001, 1.0), Ui.GOLD)
		y += step
	# who he is
	x += w + 12.0; w = s.x - 48.0 - x; var e := glass(Rect2(x, top, w, high)); t(e, "PROFILE", Rect2(20, 6, 200, 36), 22, Ui.DIM); y = 42.0; var h := 29.0
	for r: Array in [["HEIGHT, WEIGHT", "%d cm, %d kg" % [b.high, b.kilos]], ["BETTER FOOT", Trait.foot_(b)], ["OTHER FOOT", b.weak], ["TRICKS", b.tricks]] + q.get("rows", []):
		t(e, r[0], Rect2(20, y, w * 0.6, h), 20, Ui.DIM, "SemiBold")
		if r[1] is int and r.size() == 2: five(e, Vector2(w - 20 - 95, y + 7), r[1])
		else: right(e, str(r[1]), Rect2(w * 0.35, y, w * 0.65 - 20, h), 22)
		y += h
	y += 6.0
	for k in 2:
		for v in Trait.words(b, k == 0):
			Ui.box(e, Rect2(20, y + 4, 5, 34), LIT if k == 0 else LOW, 1); t(e, v[0], Rect2(36, y - 2, w - 46, 26), 21, LIT if k == 0 else LOW); t(e, v[1], Rect2(36, y + 20, w - 46, 22), 17, Ui.DIM, "Medium"); y += 45.0
	if b.shot and y < high - 50.0: var z := Ui.bar(e, Rect2(0, high - 62, w, 62), Ui.GOLD, Color(1.0, 0.66, 0.0)); t(z, "SPECIAL SHOT:  " + Trait.SHOTS[b.shot][0], Rect2(20, 3, w - 30, 32), 25, Ui.NAVY); t(z, Trait.SHOTS[b.shot][1], Rect2(20, 33, w - 30, 24), 17, Color(0.26, 0.20, 0.0), "SemiBold")
## The page of any man: whoever opens it says who, and where BACK leads.
func show(q: Dictionary, from: String) -> void: looked = q; back = from; m.open("card")
func card(s: Vector2) -> void: m._ground(s, "stadium", 0.62); m._tag("PLAYER", looked.whose); sheet(s, looked, 100.0); back_(s, func(): m.open(back))
func of_club(k: int) -> Dictionary: var c: Club = m.main.club; return {"name": Club.called(k), "face": k, "place": Club.spot(k), "can": c.can(k), "trait": Trait.of(k, c.can(k)), "kit": c.look(), "whose": League.YOU if k in c.squad else "FREE", "fresh": m.main.fives.fit.of("club", k).fresh, "out": m.main.fives.fit.says("club", k)}
func of_owner(q: Dictionary) -> Dictionary: var u: Manager = m.main.manager; var ours := q in u.squad; return {"name": q.name, "face": q.face, "place": q.spot, "can": q.can, "trait": Trait.of(q.face, q.can.map(func(v): return int(v))), "kit": u.kit() if ours else Kit.club("MARKET", Color(0.3, 0.32, 0.36), Color(0.05, 0.05, 0.06)), "whose": u.own() if ours else "FOR SALE", "fresh": q.fresh, "out": m.main.fives.fit.says("owner", q.face), "way": ours, "rows": [["AGE", str(q.age)], ["MATCHES, GOALS", "%d, %d" % [q.played, q.goals]], ["WORTH", str(Manager.price(q))]]}

# --- the career
func _say(a: String) -> void: tell = a; m.open("career")
func career(s: Vector2) -> void:
	var u: Career = m.main.career; if not u.on: make(s); return
	m._ground(s, u.ground_(), 0.62); m._tag("PLAYER CAREER", "SEASON %d" % u.season); m._stars(s); tabs(["NEXT", "PLAYER", "LIFE", "OFFERS", "TABLE", "COUNTRY"], tab, 48, s.x - 96.0, func(k): tab = k; tell = ""; m.open("career")); var news: int = u.offers.size() + int(not u.pitch.is_empty())
	if news and tab != "OFFERS": var b := Ui.box(m.hits.OFFERS[0], Rect2((s.x - 96.0) / 6.0 - 46, 10, 32, 32), Ui.RED, 16); t(b, str(news), Rect2(0, 0, 32, 32), 21, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER)
	match tab:
		"NEXT": _next(s, u)
		"PLAYER": sheet(s, him(u))
		"LIFE": _life(s, u)
		"OFFERS": _offers(s, u)
		"TABLE": _standing(s, u)
		"COUNTRY": _country(s, u); return
	if u.duty.due and tab != "COUNTRY": var b := Ui.box(m.hits.COUNTRY[0], Rect2((s.x - 96.0) / 6.0 - 46, 10, 32, 32), Ui.RED, 16); t(b, "1", Rect2(0, 0, 32, 32), 21, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER)
	back_(s, func(): m.main.go_home()); var r := Rect2(s.x - 448, s.y - 100, 400, 72)
	if u.duty.due: _calls(u, Rect2(s.x - 862, s.y - 100, 400, 72))
	if u.ended: m._key("PLAY", r, func(): u.stay(); tab = "NEXT"; m.open("career"), true, "NEXT SEASON")
	elif u.plays_(): m._key("PLAY", r, func(): m.contest = u; m.open("match"), true, "NEXT MATCH")
	else: m._key("PLAY", r, func(): var w := Tale.stand(u); u.sit_out(); tab = "NEXT"; m.main.show_.scene(u, w, func(): m.open("career")), true, "LET IT GO BY")
	if tell: t(m, tell, Rect2(240, s.y - 84, s.x - 710, 56), 25, Ui.GOLD)
func _calls(u: Career, r: Rect2) -> void: m._key("COUNTRY_", r, func(): m.contest = u.duty; m.open("match"), false, "PLAY FOR " + Nations.name_of(u.duty.me))
## The country he plays for: chosen once, and from then on it is the coach of the country who chooses.
func _country(s: Vector2, u: Career) -> void:
	var d := u.duty; back_(s, func(): m.main.go_home())
	if d.me == "":
		m._countries(s, m._asked, "", func(k): m._asked = k; m.open("career"), 156.0); if m._asked: m._key("PLAY", Rect2(s.x - 548, s.y - 92, 500, 70), func(): d.choose(m._asked); m._asked = ""; m.open("career"), true, "I AM FROM " + Nations.name_of(m._asked))
		else: t(m, "Where is %s from? It cannot be changed later. Small countries call sooner." % u.name_.capitalize(), Rect2(240, s.y - 84, s.x - 300, 56), 25, Color.WHITE, "Medium")
		return
	d.news = ""; var w := (s.x - 110.0) * 0.62; var high := s.y - 176.0 - 112.0; t(m, d.title() + "  ·  " + m._when(d), Rect2(48, 146, w, 30), 23, Ui.GOLD) if d.grouped() else null; m.land_(d, w, 180.0, high); var x := 62.0 + w; var v := s.x - 48.0 - x; var c := glass(Rect2(x, 156, v, s.y - 156.0 - 112.0)); var y := 12.0
	m._flag(c, d.me, Rect2(22, 18, 76, 56)); y = words(c, [[Nations.name_of(d.me), 38, Color.WHITE], ["%d caps, %d goals" % [d.caps, d.goals], 22, Ui.DIM]], 114, 8, v - 120) + 6.0
	var go := "YOU ARE CALLED UP" if d.due else "INJURED OR BANNED" if not d.fit_() else "ONE FOR THE NEXT SQUAD" if d.wanted() else "NOT IN THE SQUAD"; var z := Ui.bar(c, Rect2(0, y, v, 46), LIT.darkened(0.35) if d.due or d.wanted() else Color(0.60, 0.12, 0.14), Color(Ui.NAVY, 0.3)); t(z, go, Rect2(22, 0, v - 30, 46), 27); y += 56.0
	t(c, "WHAT THE COUNTRY ASKS", Rect2(22, y, v - 120, 26), 19, Ui.DIM, "SemiBold"); right(c, "%.0f / %.0f" % [d.worth(), d.asks_for()], Rect2(v - 162, y - 4, 140, 32), 25, LIT if d.wanted() else Ui.GOLD); y += 30.0; meter(c, Rect2(22, y, v - 44, 12), (d.worth() - 45.0) / maxf(d.asks_for() - 45.0, 1.0), LIT if d.wanted() else Ui.GOLD); y += 24.0
	for q in (d.said.split("\n") if d.said else []):
		if q != "+0 COINS": t(c, q, Rect2(22, y, v - 40, 30), 23 if q.length() * 11.0 < v - 40.0 else 18, Color.WHITE, "Medium"); y += 28.0
	y += 6.0
	if d.state == "on" and y < high - 60.0: var i := d.rival(); t(c, "NEXT: " + d.when_(), Rect2(22, y, v - 40, 26), 20, Ui.DIM, "SemiBold"); m._flag(c, d.teams[i], Rect2(22, y + 32, 54, 40)); t(c, d.name_of(i), Rect2(90, y + 28, v - 180, 48), 32); right(c, str(League.skill(d.against())), Rect2(v - 90, y + 28, 68, 48), 32, Ui.GOLD)
	var r := Rect2(s.x - 548, s.y - 100, 500, 72)
	if d.due: m._key("PLAY", r, func(): m.contest = d; m.open("match"), true, "PLAY FOR " + Nations.name_of(d.me))
	else: t(m, "Play well for %s and the country will look at you." % u.own().capitalize() if not d.wanted() else "The next match for your country comes after your next league match.", Rect2(240, s.y - 84, s.x - 300, 56), 25, Color.WHITE, "Medium")
func him(u: Career) -> Dictionary: return {"name": u.name_, "face": u.face, "place": u.place, "can": u.can, "trait": u.traits(), "kit": u.kit(), "whose": u.own(), "fresh": u.energy(), "out": m.main.fives.fit.says("me", u.face), "marks": u.marks, "way": true, "rows": [["KIND OF PLAYER", u.kind_()], ["MATCHES, GOALS", "%d, %d" % [u.all.matches, u.all.goals]]]}
func words(on: Control, list: Array, x: float, y: float, w: float) -> float:
	for q in list: t(on, q[0], Rect2(x, y, w, q[1] + 10), q[1], q[2], "Bold" if q[2] != Ui.DIM else "Medium"); y += q[1] + 10.0
	return y
func _next(s: Vector2, u: Career) -> void:
	var top := 156.0; var high := s.y - top - 104.0; var w := (s.x - 96.0 - 24.0) / 3.0; var a := glass(Rect2(48, top, w, high)); var y := 0.0; var go: String = u.stands(); var ok: bool = go == "START"
	if u.ended:
		y = words(a, [["SEASON OVER", 21, Ui.DIM], ["%s FINISHED %s" % [u.own(), Manager.TH[u.place_() - 1]], 34, Color.WHITE], ["%d goals, %d set up, mean mark %.1f" % [u.now.goals, u.now.assists, u.mean(u.now)], 23, Ui.DIM], [["They go down a league.", "They stay in the league.", "They go up a league!"][u.move() + 1], 25, Ui.GOLD]], 22, 12, w - 40); if u.place_() == 1: cup(a, "league%d" % u.division, Vector2(w * 0.5 - 105, y + 6), 250)
		else: Emblem.put(a, u.kit().emblem, Vector2(w * 0.5 - 100, y + 24), 200.0)
	else:
		var r := u.rival(); var hold := Ui.shade(a, Rect2(0, 0, w, 168), Club.bright(u.colours(r)[0]).darkened(0.35), Color(Ui.NAVY, 0.0)); hold.clip_contents = true; Emblem.put(hold, u.emblem_(r), Vector2(w - 150, 14), 132.0); words(hold, [[u.when_(), 21, Color.WHITE], [u.name_of(r), 40, Color.WHITE], ["Skill %d, %s" % [u.good(r), str(Place.LIST[u.ground_()].name).to_lower()], 22, Color.WHITE], ["Futsal rules" if u.rules_() == "futsal" else "Street rules", 20, Ui.DIM]], 22, 12, w - 170)
		var z := Ui.bar(a, Rect2(0, 176, w, 50), LIT.darkened(0.35) if ok else Color(0.62, 0.44, 0.04) if go == "BENCH" else Color(0.60, 0.12, 0.14), Color(Ui.NAVY, 0.3)); t(z, SAYS[go], Rect2(22, 0, w - 30, 50), 31); y = 234.0
		if go in ["INJURED", "BANNED"]: words(a, [[m.main.fives.fit.says("me", u.face).capitalize(), 24, Color.WHITE], ["The team plays without you.", 21, Ui.DIM]], 22, y, w - 40)
		else:
			t(a, "WHO IS BETTER JUST NOW", Rect2(22, y, w - 40, 26), 19, Ui.DIM, "SemiBold"); y += 30.0
			for q in [[u.face, u.name_, u.worth(), true], [u.mate.face, u.mate.name, u.his_worth(), false]]: var row := Ui.box(a, Rect2(14, y, w - 28, 62), Color(1, 1, 1, 0.10 if q[3] else 0.045), 3); row.clip_contents = true; Ui.portrait(row, q[0], Vector2(4, 2), 78, u.kit()); t(row, q[1], Rect2(86, 2, w - 190, 34), 24); meter(row, Rect2(86, 42, w - 200, 9), (q[2] - 45.0) / 50.0, Ui.GOLD if q[3] else Color(0.55, 0.63, 0.80)); right(row, "%.0f" % q[2], Rect2(w - 110, 0, 66, 62), 34, Ui.GOLD if q[3] else Color.WHITE); y += 67.0
			if go != "OUT": words(a, [["THE COACH ASKS", 18, Ui.DIM], [u.asks() + ".", 23, Color.WHITE]], 22, y - 2, w - 40)
	var b := glass(Rect2(60 + w, top, w, high)); var said := u.said.split("\n"); y = 12.0
	if u.mark > 0.0:
		t(b, "LAST MATCH", Rect2(22, y, 200, 28), 21, Ui.DIM, "SemiBold"); right(b, "%.1f" % u.mark, Rect2(w - 142, 6, 120, 66), 62, LIT if u.mark >= 7.0 else Ui.GOLD if u.mark >= 5.8 else LOW); t(b, "MAN OF THE MATCH" if u.mark >= 8.5 else "VERY GOOD" if u.mark >= 7.3 else "SOLID" if u.mark >= 6.2 else "BELOW PAR" if u.mark >= 5.5 else "POOR", Rect2(22, 38, w - 170, 34), 28); y = 84.0
		for k: String in u.parts: var v: float = u.parts[k]; t(b, k, Rect2(22, y, 150, 30), 20, Color.WHITE, "SemiBold"); meter(b, Rect2(160, y + 10, w - 250, 11), (v - 2.0) / 8.0, LIT if v >= 7.0 else Ui.GOLD if v >= 5.5 else LOW); right(b, "%.1f" % v, Rect2(w - 82, y, 60, 30), 24); y += 31.0
		y += 4.0
		for q in u.learnt + u.lost: var bad: bool = q in u.lost; t(b, "%s %s%d" % [Club.TELLS[0 if u.place == 0 else 1][q[0]], "-" if bad else "+", q[1]], Rect2(22, y, w - 40, 30), 24, LOW if bad else LIT); y += 29.0
	for i in said.size():
		var twice := said[i].length() * 9.0 > w - 40.0; var l := t(b, said[i], Rect2(22, y, w - 40, 54 if twice else 30), 21 if u.mark > 0.0 else 25, Color.WHITE, "Medium"); l.autowrap_mode = TextServer.AUTOWRAP_WORD if twice else TextServer.AUTOWRAP_OFF; y += 56.0 if twice else 29.0
	if u.all.matches == 0: # the first day: what it is about
		y += 14.0; for q in ["Play well and you start the next match. Play badly and the other man does.", "Pass, win the ball, set others up: a coach keeps a team player.", "What you do in a match is what you get better at, little by little.", "Clubs and sponsors watch. They ring when you are good."]: Ui.box(b, Rect2(22, y + 9, 9, 9), Ui.GOLD, 2); var l := t(b, q, Rect2(44, y, w - 62, 60), 21, Color.WHITE, "Medium"); l.autowrap_mode = TextServer.AUTOWRAP_WORD; l.vertical_alignment = VERTICAL_ALIGNMENT_TOP; y += 66.0
	var c := glass(Rect2(72 + w * 2, top, w, high)); y = 12.0; t(c, Career.ROLES[u.role()][0], Rect2(22, y, w - 40, 40), 32); money(c, Rect2(20, y + 44, w, 34), u.wage, 23, " a match"); y = 100.0
	for q in [["FORM", (u.form() - 3.0) / 7.0, "%.1f" % u.form()], ["TEAM PLAYER", (u.team - 3.0) / 7.0, u.kind_()], ["MOOD", u.mood / 100.0, "HAPPY" if u.mood >= 66 else "FINE" if u.mood >= 40 else "DOWN"], ["ENERGY", u.energy(), "%d%%" % roundi(u.energy() * 100)]]: t(c, q[0], Rect2(22, y, 200, 28), 20, Ui.DIM, "SemiBold"); right(c, q[2], Rect2(w - 222, y, 200, 28), 21); meter(c, Rect2(22, y + 30, w - 44, 10), q[1], LIT if q[1] > 0.6 else Ui.GOLD if q[1] > 0.36 else LOW); y += 51.0
	y += 4.0; for q in [["FOLLOWERS", figure(u.fans)], ["SPONSORS", str(u.deals.size())], ["TITLES, AWARDS", "%d, %d" % [u.all.titles, u.all.awards]]]: t(c, q[0], Rect2(22, y, 220, 30), 20, Ui.DIM, "SemiBold"); right(c, q[1], Rect2(w - 222, y, 200, 30), 24); y += 32.0
func _life(s: Vector2, u: Career) -> void:
	var top := 156.0; var w := (s.x - 96.0 - 4 * 10.0) / 5.0; var i := 0; t(m, "BEFORE THE NEXT MATCH:  ONE THING" if u.week == "" else "DONE:  " + Career.WEEK[u.week][0], Rect2(48, top - 4, 700, 32), 22, Ui.DIM); right(m, "MOOD %d     ENERGY %d%%" % [roundi(u.mood), roundi(u.energy() * 100)], Rect2(s.x - 548, top - 4, 500, 32), 22)
	for k: String in Career.WEEK:
		var on := u.week == k; var free := u.week == "" and not u.ended; var p := Ui.shade(m, Rect2(48 + (w + 10) * i, top + 32, w, 150), Ui.GOLD if on else Color(0.12, 0.22, 0.46) if free else Color(0.10, 0.13, 0.22), Color(1.0, 0.66, 0.0) if on else Ui.NAVY); i += 1; var c := Ui.NAVY if on else Color.WHITE if free else Ui.DIM; t(p, Career.WEEK[k][0], Rect2(16, 8, w - 20, 38), 27 if w > 270 else 22, c); var l := t(p, Career.WEEK[k][1], Rect2(16, 46, w - 28, 62), 19, c, "Medium"); l.autowrap_mode = TextServer.AUTOWRAP_WORD; l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		t(p, {"TRAIN": "ENERGY -13", "REST": "ENERGY +28", "FRIENDS": "MOOD +11", "SHOOT": "ENERGY -9", "NIGHT": "MOOD +20  ENERGY -24"}[k], Rect2(16, 114, w - 20, 28), 19, c); if free: m._hit("week " + k, p, func(): _say(u.spend(k)))
	var y := top + 196.0; var g := (s.x - 96.0 - 30.0) / 4.0; var high := s.y - y - 104.0; i = 0
	for k: String in Career.LIFE:
		var d: Array = Career.LIFE[k]; var n: int = u.own_[k]; var p := glass(Rect2(48 + (g + 10) * i, y, g, high)); i += 1; t(p, d[0], Rect2(18, 6, 200, 28), 19, Ui.DIM, "SemiBold"); t(p, d[1][n][0], Rect2(18, 32, g - 24, 40), 30); var l := t(p, d[2], Rect2(18, 74, g - 30, 50), 18, Ui.DIM, "Medium"); l.autowrap_mode = TextServer.AUTOWRAP_WORD; l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		for j in d[1].size(): Ui.box(p, Rect2(18 + j * 34, 130, 28, 7), Ui.GOLD if j <= n else Color(1, 1, 1, 0.16), 2)
		if n + 1 < d[1].size(): var z := Ui.bar(p, Rect2(12, high - 62, g - 24, 52), Color(1, 1, 1, 0.13), Color(1, 1, 1, 0.13)); t(z, d[1][n + 1][0], Rect2(14, 0, g - 150, 52), 22 if g > 300 else 18); money(z, Rect2(g - 24 - 112, 8, 108, 36), d[1][n + 1][1], 22); m._hit("buy " + k, z, func(): _say(u.buy(k)))
func _offers(s: Vector2, u: Career) -> void:
	var top := 156.0; var high := s.y - top - 104.0; var w := (s.x - 96.0 - 12.0) / 2.0; var a := glass(Rect2(48, top, w, high)); t(a, "CLUBS THAT WANT YOU", Rect2(20, 6, 400, 38), 24); var y := 50.0
	for i in u.offers.size():
		var o: Array = u.offers[i]; var ti := Pyramid.tier(u.world, o[0]); var col: Color = Pyramid.colours(o[0])[0]; var p := Ui.shade(a, Rect2(12, y, w - 24, 92), Club.bright(col).darkened(0.35), Ui.NAVY, true); Emblem.put(p, m.main.club.emblem if o[0] == "@" else Emblem.of(o[0], col), Vector2(12, 10), 72.0); t(p, Season.called_(o[0]), Rect2(98, 6, w - 320, 42), 32); t(p, "%s, skill %d" % [str(Pyramid.TIERS[ti]).capitalize(), Pyramid.good(Pyramid.level(o[0], ti))], Rect2(98, 48, w - 320, 30), 20, Color.WHITE, "Medium"); money(p, Rect2(w - 236, 8, 120, 30), o[1], 22); (m._key.bind(true, "JOIN") if ti > u.division else m._soft.bind("JOIN")).call("JOIN %d" % (i + 1), Rect2(48 + w - 210, top + y + 42, 184, 44), func(): u.join(i); tab = "NEXT"; m.open("career")); y += 100.0
	if u.offers.is_empty(): words(a, [["Nobody has asked for you.", 24, Color.WHITE], ["Clubs ring when your marks are good.", 21, Ui.DIM]], 20, y, w - 40)
	m._soft("AGENT", Rect2(64, top + high - 70, w - 32, 56), func(): _say(u.agent()), "JOIN ANOTHER TEAM: ASK AROUND")
	var b := glass(Rect2(60 + w, top, w, high)); t(b, "SPONSORS", Rect2(20, 6, 300, 38), 24); right(b, figure(u.fans) + " FOLLOWERS", Rect2(w - 320, 6, 300, 38), 21, Ui.DIM); y = 50.0
	if u.pitch: brand(b, u.pitch[0], Rect2(12, y, w - 24, 96), "%d a match for %d matches, %d at once" % [u.pitch[1], u.pitch[2], u.pitch[3]]); m._key("SIGN", Rect2(60 + w + w - 290, top + y + 102, 140, 46), func(): u.sign_up(); _say(""), true); m._soft("NO", Rect2(60 + w + w - 142, top + y + 102, 120, 46), func(): u.refuse(); _say(""), "NO"); t(b, "THEY WANT YOUR FACE", Rect2(20, y + 102, 260, 46), 21, Ui.GOLD); y += 158.0
	for d in u.deals: brand(b, d.name, Rect2(12, y, w - 24, 70), "%d a match, %d more match%s" % [d.pay, d.left, "" if d.left == 1 else "es"]); y += 76.0
	if u.deals.is_empty() and u.pitch.is_empty(): words(b, [["No firm has come yet.", 24, Color.WHITE], ["They follow a man with followers. Goals and good marks bring them.", 21, Ui.DIM]], 20, y, w - 40)
	elif u.deals: t(b, "Three bad matches running, and a firm leaves.", Rect2(20, high - 36, w - 40, 28), 18, Ui.DIM, "Medium")
func brand(on: Control, k: String, r: Rect2, line: String) -> void: var d: Array = Brand.ALL[k]; var p := Ui.box(on, r, d[2], 3); t(p, k, Rect2(18, r.size.y * 0.06, r.size.x - 200, r.size.y * 0.52), roundi(r.size.y * 0.42), d[3]); t(p, line, Rect2(18, r.size.y * 0.56, r.size.x - 30, r.size.y * 0.38), 20, d[3], "SemiBold"); right(p, d[0], Rect2(r.size.x - 190, 6, 172, 28), 18, d[3], "SemiBold")
func _standing(s: Vector2, u: Season) -> void:
	var top := 156.0; var high := s.y - top - 104.0; var w := (s.x - 96.0 - 12.0) * 0.56; var a := glass(Rect2(48, top, w, high)); _rows_(a, u, w, high); var x := 60.0 + w; var v := s.x - 48.0 - x; var b := glass(Rect2(x, top, v, high)); var n: int = u.past.size(); t(b, "SEASONS", Rect2(20, 6, 300, 38), 24); var y := 48.0
	if n == 0: t(b, "This is the first one.", Rect2(20, y, v - 30, 34), 22, Ui.DIM, "Medium")
	for i in mini(n, 6): var q: Array = u.past[n - 1 - i]; var line := "%s  %s, %d goals, mark %.1f" % [Manager.TH[q[2] - 1], str(q[1]).capitalize(), q[3], q[5]] if u is Career else "%s in the %s" % [Manager.TH[q[2] - 1], str(Pyramid.TIERS[q[1]]).capitalize()]; t(b, str(q[0]), Rect2(20, y, 40, 40), 25, Ui.GOLD); t(b, line, Rect2(62, y, v - 76, 40), 22, Color.WHITE, "SemiBold"); y += 42.0
	m._soft("PYRAMID", Rect2(x + 16, top + high - 70, v - 32, 56), func(): back = m.page; level_ = -1; whose = u; m.open("pyramid"), "THE SIX LEAGUES")
func _rows_(a: Control, u: Season, w: float, high: float) -> void:
	t(a, u.title(), Rect2(20, 4, w * 0.5, 38), 25); for q in [["P", 236.0], ["+/-", 166.0], ["PTS", 90.0]]: right(a, q[0], Rect2(w - q[1], 4, 66, 38), 20, Ui.DIM, "SemiBold")
	var e := (high - 46.0 - 26.0) / 6.0; var k := 0
	for i in u.order():
		var r: Array = u.rows[i]; var me: bool = i == 0; var p := Ui.box(a, Rect2(0, 44 + e * k, w, e - 4), Ui.GOLD if me else Color(1, 1, 1, 0.055), 0); var c := Ui.NAVY if me else Color.WHITE; Ui.box(p, Rect2(0, 0, 7, e - 4), LIT if k < 2 and u.division < 5 else LOW if k > 3 and u.division > 0 else Color(1, 1, 1, 0.2), 0); k += 1
		t(p, str(k), Rect2(22, 0, 30, e - 4), 26, c); Emblem.put(p, u.emblem_(i), Vector2(54, 3), e - 10.0); t(p, u.name_of(i), Rect2(66 + e, 0, w - 320, e - 4), 27, c); for q in [[str(r[0] + r[1] + r[2]), 236.0], ["%+d" % (r[3] - r[4]), 166.0], [str(u.points(i)), 90.0]]: right(p, q[0], Rect2(w - q[1], 0, 66, e - 4), 26, c)
	t(a, "Two go up, two go down.", Rect2(20, high - 28, w - 40, 24), 17, Ui.DIM, "Medium")
var whose: Season
func pyramid(s: Vector2) -> void:
	var u := whose; m._ground(s, "stadium", 0.66); m._tag("THE SIX LEAGUES"); var top := 96.0; var e := (s.y - top - 100.0) / 6.0; var wide := s.x - 96.0
	for n in 6:
		var ti := 5 - n; var w := wide * (0.52 + 0.48 * n / 5.0); var x := (s.x - w) / 2.0; var mine := ti == u.division; var p := Ui.shade(m, Rect2(x, top + e * n, w, e - 7), Color(0.70, 0.52, 0.10) if mine else Color(Ui.NAVY, 0.96), Color(0.45, 0.32, 0.04) if mine else Color(0.05, 0.11, 0.26, 0.96)); var g := 236.0; t(p, Pyramid.TIERS[ti], Rect2(20, 2, g, e * 0.5), 25); t(p, "Skill %d" % Pyramid.good(Pyramid.LEVEL[ti]), Rect2(20, e * 0.46, g, e * 0.4), 19, Color.WHITE if mine else Ui.DIM, "Medium"); var each := (w - g - 10.0) / 6.0
		for i in 6: var k: String = u.world[ti][i]; var big := minf(e - 20.0, each - 8.0); var h := Ui.box(p, Rect2(g + each * i, 3, each - 4, e - 13), Color(1, 1, 1, 0.20 if k == u.me else 0.0), 4); Emblem.put(h, m.main.club.emblem if k == "@" else Emblem.of(k, Pyramid.colours(k)[0]), Vector2(4 if each > 150 else (each - 4 - big) / 2.0, (e - 13 - big) / 2.0), big); if each > 150: t(h, Season.called_(k), Rect2(big + 8, 0, each - big - 12, e - 13), 17 if each < 190 else 20, Color.WHITE, "SemiBold")
	back_(s, func(): m.open(back)); t(m, "The best two of every league go up, the last two go down.", Rect2(244, s.y - 84, s.x - 300, 56), 24, Color.WHITE, "Medium")

## He is made: a name, a face, a place, a better foot. Nothing else is asked: the rest comes from how he plays.
func make(s: Vector2) -> void:
	m._ground(s, "estate", 0.62); m._tag("CREATE YOUR PLAYER"); var a := 400.0; var high := s.y - 100.0 - 104.0; var kit := Kit.club("BACKYARD", Color(0.10, 0.12, 0.16), Color(0.06, 0.07, 0.09)); var p := Ui.shade(m, Rect2(48, 100, a, high), Color(0.14, 0.26, 0.52), Ui.NAVY); p.clip_contents = true; var can: Array = Career.BEGIN[made.place]
	m.statue(p, {"face": made.face, "place": made.place, "can": can, "kit": kit, "trait": Trait.of(made.face, can, 0 if made.left else 1)}, Vector2(a * 0.5 - high * 0.505, -high * 0.02), high * 1.10); Ui.shade(p, Rect2(0, high - 130, a, 130), Color(Ui.NAVY, 0.0), Ui.NAVY); t(p, made.name if made.name else "YOUR NAME", Rect2(20, high - 78, a - 30, 50), 44, Color.WHITE if made.name else Ui.DIM); t(p, "%s, %s FOOT" % [Career.PLACES[made.place], "LEFT" if made.left else "RIGHT"], Rect2(20, high - 34, a - 30, 28), 20, Ui.DIM, "SemiBold")
	var x := 48.0 + a + 18.0; var w := s.x - 48.0 - x; t(m, "HIS NAME", Rect2(x, 96, 300, 28), 20, Ui.DIM, "SemiBold"); var e := LineEdit.new(); e.name = "type"; e.text = made.name; e.placeholder_text = "TOUCH AND TYPE"; e.max_length = Names.LONG; e.position = Vector2(x, 126); e.size = Vector2(w, 60); e.add_theme_font_override("font", Ui.font("Bold")); e.add_theme_font_size_override("font_size", 38); e.add_theme_color_override("font_color", Ui.NAVY); e.add_theme_color_override("font_placeholder_color", Color(0.45, 0.50, 0.60)); e.add_theme_color_override("caret_color", Ui.GREEN); e.context_menu_enabled = false
	for q in ["normal", "focus"]: var b := Ui.style(Color.WHITE, 3); b.content_margin_left = 18; b.border_width_bottom = 5; b.border_color = Ui.GOLD; e.add_theme_stylebox_override(q, b)
	e.text_changed.connect(func(v: String): made.name = Club.tidy(v)); e.text_submitted.connect(func(_v): e.release_focus(); m.open("career")); m.add_child(e); m._hit("TYPE", e, func(): e.grab_focus())
	m._pick("WHERE HE PLAYS", ["DEFENCE", "MIDFIELD", "ATTACK"], made.place - 1, Rect2(x, 196, w * 0.60 - 8, 88), func(i): made.place = i + 1; m.open("career")); m._pick("BETTER FOOT", ["LEFT", "RIGHT"], int(not made.left), Rect2(x + w * 0.60 + 8, 196, w * 0.40 - 8, 88), func(i): made.left = i == 0; m.open("career"))
	t(m, "HIS LOOKS", Rect2(x, 292, 300, 28), 20, Ui.DIM, "SemiBold"); var g := 6.0; var n := 9; var c := (w - g * (n - 1)) / n; var h := (s.y - 110.0 - 322.0 - g * 2) / 3.0
	for i in Career.FACES.size(): var k: int = Career.FACES[i]; var on: bool = made.face == k; var q := Ui.shade(m, Rect2(x + (c + g) * (i % n), 322 + (h + g) * (i / n), c, h), Ui.GOLD if on else Color(0.34, 0.42, 0.56), Color(1.0, 0.66, 0.0) if on else Ui.NAVY); q.clip_contents = true; var big := maxf(h * 1.25, c * 0.95); Ui.portrait(q, k, Vector2(c / 2.0 - big * 0.444, 2), big, kit); m._hit("face %d" % k, q, func(): made.face = k; m.open("career"))
	back_(s, func(): m.main.go_home()); t(m, tell if tell else "He begins at about 60. Only his matches make him better.", Rect2(240, s.y - 84, s.x - 710, 56), 24, Ui.GOLD if tell else Color.WHITE, "Medium")
	m._key("BEGIN", Rect2(s.x - 448, s.y - 100, 400, 72), _sign, true, "SIGN HIM UP")
func _sign() -> void:
	if made.name == "": _say("FIRST GIVE HIM A NAME"); return
	m.main.career.begin(made.name, made.face, made.place, made.left); tab = "NEXT"; _say("")

# --- the store and the cabinet
func goods(s: Vector2) -> void:
	var c: Club = m.main.club; m._ground(s, "arena", 0.66); m._tag("STORE"); m._stars(s); var list := Goods.ALL.keys(); tabs(list.map(func(k): return Goods.ALL[k][0]) + ["SHIRTS"], "SHIRTS" if shelf == "shirts" else str(Goods.ALL[shelf][0]), 48, s.x - 96.0, _shelf)
	var ware := []
	if shelf == "shirts": for k in Kit.DESIGNS.size(): if Kit.COST[k]: ware.append([Kit.DESIGNS[k], Color.WHITE, Kit.COST[k], c.has_cut(k), c.design.design == k, k])
	if shelf != "shirts": for k: String in Goods.ALL[shelf][1]: var q: Array = Goods.ALL[shelf][1][k]; ware.append([k, q[0], q[1], c.has(shelf, k), c.wears(shelf) == k, k])
	t(m, "Your own shirt is designed under MY TEAM" if shelf == "shirts" else Goods.ALL[shelf][2], Rect2(48, 150, 800, 34), 22, Color.WHITE, "Medium"); var n := 6 if ware.size() > 10 else 5; var rows := ceili(ware.size() / float(n)); var g := 12.0; var w := (s.x - 96.0 - g * (n - 1)) / n; var h := minf((s.y - 190.0 - 104.0 - g * (rows - 1)) / rows, 250.0)
	for i in ware.size():
		var q: Array = ware[i]; var on: bool = q[4]; var p := Ui.shade(m, Rect2(48 + (w + g) * (i % n), 190 + (h + g) * (i / n), w, h), Color(0.30, 0.38, 0.54), Color(0.10, 0.15, 0.28)); p.clip_contents = true; _ware(p, q, w, h - 54.0, c); Ui.box(p, Rect2(0, h - 54, w, 54), Ui.GOLD if on else Color(Ui.NAVY, 0.98), 0); t(p, q[0], Rect2(14, h - 54, w - 130, 54), 24 if w > 220 else 19, Ui.NAVY if on else Color.WHITE)
		if on: right(p, "WORN" if shelf != "ball" else "IN PLAY", Rect2(w - 120, h - 54, 106, 54), 19, Ui.NAVY)
		elif q[3]: right(p, "YOURS", Rect2(w - 120, h - 54, 106, 54), 19, LIT)
		else: money(p, Rect2(w - 104, h - 46, 100, 38), q[2], 22)
		m._hit("ware " + str(q[0]), p, func(): tell = c.cut(q[5]) if shelf == "shirts" else c.get_(shelf, q[5]); m.open("goods"))
	back_(s, func(): m.open("home")); t(m, tell if tell else "Coins are earned by playing, in every mode. They cannot be bought.", Rect2(240, s.y - 84, s.x - 300, 56), 25, Ui.GOLD if tell else Ui.DIM, "Bold" if tell else "Medium")
func _shelf(k: String) -> void:
	shelf = "shirts"; tell = ""
	for q in Goods.ALL: if Goods.ALL[q][0] == k: shelf = q
	m.open("goods")
## Every ware as it is in the game: photographed there by tools/wares.gd, and dyed.
func _ware(p: Control, q: Array, w: float, h: float, c: Club) -> void:
	if shelf == "shirts": var o := c.look().duplicate(); o.design = q[5]; var big := h * 1.15; Ui.portrait(p, c.plays[3], Vector2(w / 2.0 - big * 0.444, 4), big, o); return
	var pic: String = ["joy_own", "joy_up", "joy_pump", "joy_wide", "joy_leap"][Goods.ALL.joy[1].keys().find(q[0])] if shelf == "joy" else "ball_CLASSIC" if shelf == "trail" else "%s_%s" % [shelf, str(q[0]).replace(" ", "_")]
	if shelf == "trail": Ui.shade(p, Rect2(0, h * 0.5 - h * 0.15, w * 0.62, h * 0.30), Color(q[1], 0.0), Color(q[1], 0.95), true)
	var f := Ui.figure(p, "wares/" + pic, Vector2.ZERO, h * (0.55 if shelf == "trail" else 0.86)); f.position = Vector2((w - f.size.x) * (0.84 if shelf == "trail" else 0.5), (h - f.size.y) * 0.5)
const CASE := [["league0", "BACKYARD"], ["league1", "STREET"], ["league2", "DISTRICT"], ["league3", "CITY"], ["league4", "NATIONAL"], ["league5", "CROWN LEAGUE"], ["world", "WORLD CUP"], ["cont", "CONTINENT"], ["champ", "CUP OF CHAMPIONS"], ["cup0", "BACKYARD CUP"], ["cup1", "DISTRICT CUP"], ["cup2", "CITY CUP"], ["cup3", "CUP OF THE LAND"], ["street", "STREET LEAGUE"], ["player", "PLAYER OF THE SEASON"], ["boot", "GOLDEN BOOT"]]
## Everything there is to win; what has not been won yet stands in the dark.
func trophies(s: Vector2) -> void:
	m._ground(s, "arena", 0.74); var l: League = m.main.league; var won := {}; for q in l.cups: var k: String = str(q[0]).replace("owner", "league"); won[k] = won.get(k, 0) + int(q[3])
	m._tag("TROPHIES", "%d WON" % won.values().reduce(func(a, b): return a + b, 0)); m._stars(s); var n := 8; var g := 12.0; var w := (s.x - 96.0 - g * (n - 1)) / n; var h := (s.y - 96.0 - 104.0 - g) / 2.0
	for i in CASE.size():
		var q: Array = CASE[i]; var has: int = won.get(q[0], 0); var p := Ui.shade(m, Rect2(48 + (w + g) * (i % n), 96 + (h + g) * (i / n), w, h), Color(0.34, 0.40, 0.52) if has else Color(0.08, 0.10, 0.16), Color(0.06, 0.09, 0.18)); p.clip_contents = true; var big := minf(h - 50.0, w * 1.15); cup(p, q[0], Vector2(w / 2.0 - big * 5.0 / 12.0, 4), big, 1.0 if has else 0.16); Ui.box(p, Rect2(0, h - 50, w, 50), Color(Ui.NAVY, 0.98), 0); t(p, q[1], Rect2(4, h - 50, w - 8, 50), 19 if str(q[1]).length() < 14 else 16, Ui.GOLD if has else Ui.DIM, "Bold", HORIZONTAL_ALIGNMENT_CENTER)
		if has > 1: var b := Ui.box(p, Rect2(w - 50, 8, 42, 32), Ui.GOLD, 4); t(b, "x%d" % has, Rect2(0, 0, 42, 32), 22, Ui.NAVY, "Bold", HORIZONTAL_ALIGNMENT_CENTER)
	back_(s, func(): m.open("home")); t(m, "Last: %s, %s" % [str(l.cups[-1][1]).capitalize(), str(l.cups[-1][2]).capitalize()] if l.cups else "The cabinet is empty. Win something.", Rect2(244, s.y - 84, s.x - 300, 56), 24, Color.WHITE, "Medium")

# --- something has been won
class Shine extends Control: ## light behind the cup, and paper in its colours that comes down
	var age := 0.0; var bits := []; var mid := Vector2.ZERO
	func _ready() -> void:
		var d := RandomNumberGenerator.new(); d.seed = 5; mouse_filter = MOUSE_FILTER_IGNORE
		for i in 90: bits.append([d.randf() * size.x, -d.randf() * size.y * 1.3 - 20.0, d.randf_range(90, 210), d.randf() * TAU, d.randf_range(2, 6), [Ui.GOLD, Color(1.0, 0.95, 0.75), Color.WHITE, Color(0.95, 0.62, 0.05)][i % 4], d.randf_range(7, 15)])
	func _process(dt: float) -> void: age += minf(dt, 0.05); queue_redraw()
	func _draw() -> void:
		var on := clampf(age / 0.7, 0.0, 1.0)
		for k in 7: # fireworks behind it all
			var t := fposmod(age * 0.42 + k * 0.143, 1.0) * 2.4; var turn := int(age * 0.42 + k * 0.143); var d := RandomNumberGenerator.new(); d.seed = k * 31 + turn * 7 + 1; var at := Vector2((0.06 + 0.26 * d.randf()) if k % 2 == 0 else (0.68 + 0.26 * d.randf()), 0.10 + 0.34 * d.randf()) * size; var hue: Color = Blaze.HUES[d.randi() % 6]; var far := size.y * d.randf_range(0.16, 0.26)
			if t < 1.7:
				for n in 46:
					var a := d.randf() * TAU; var r := far * sqrt(d.randf()) * 1.05; var e1 := 1.0 - exp(-2.4 * t); var e0 := 1.0 - exp(-2.4 * maxf(t - 0.13, 0.0)); var way := Vector2.from_angle(a) * r; var c := Color.WHITE.lerp(hue, minf(t * 4.0, 1.0)); c.a = clampf((1.7 - t) * 1.3, 0.0, 1.0) * on; draw_line(at + way * e0 + Vector2(0, 30.0 * t * t), at + way * e1 + Vector2(0, 34.0 * t * t), c, 2.2)
		for i in 14:
			var a := TAU * i / 14.0 + age * 0.10; var w := 0.10 + 0.05 * sin(i * 2.1); var r := size.y * 1.1; var c := Color(1.0, 0.86, 0.45, 0.13 * on)
			draw_polygon([mid, mid + Vector2.from_angle(a - w) * r, mid + Vector2.from_angle(a + w) * r], [c, Color(c, 0.0), Color(c, 0.0)])
		for b in bits:
			var y: float = b[1] + b[2] * age; if y > size.y + 20.0: y = fposmod(y, size.y + 40.0) - 20.0
			var x: float = b[0] + 26.0 * sin(age * 1.3 + b[3]); var t_: float = b[3] + age * b[4]; var u: Vector2 = Vector2.from_angle(t_ * 0.4) * float(b[6]); var v: Vector2 = u.orthogonal() * 0.55 * cos(t_); var p := Vector2(x, y)
			if absf(v.length()) > 0.6 and y > -20.0: draw_colored_polygon([p - u - v, p + u - v, p + u + v, p - u + v], (b[5] as Color).darkened(0.25 * (1.0 - absf(cos(t_)))))
func won(s: Vector2, q: Array, next: String) -> void:
	m._ground(s, "arena", 0.62); var own := str(q[0]).replace("owner", "league"); var one: bool = own in ["player", "boot"]; var mid := Vector2(s.x * 0.32, s.y * 0.47); var z := Shine.new(); z.size = s; z.mid = mid; m.add_child(z)
	var big := s.y * 0.80; var f := Ui.figure(m, "cups/" + own, mid - Vector2(big * 5.0 / 12.0, big * 0.5), big); m._in(f, Vector2(0, 120), 0.0); m.move_child(z, f.get_index())
	var x := s.x * 0.54; var w := s.x - x - 48.0; var a := Ui.bar(m, Rect2(x, s.y * 0.27, w, 92), Ui.GOLD, Color(1.0, 0.68, 0.0)); t(a, "AWARD" if one else "CHAMPIONS", Rect2(28, 0, w - 40, 92), 74, Ui.NAVY); m._in(a, Vector2(160, 0), 0.25)
	var b := Ui.bar(m, Rect2(x - 16, s.y * 0.27 + 98, w, 132), Color(Ui.NAVY, 0.94), Color(Ui.NAVY, 0.94)); t(b, str(q[1]), Rect2(34, 8, w - 60, 62), 46 if str(q[1]).length() < 20 else 36); t(b, str(q[2]), Rect2(34, 70, w - 60, 44), 27, Color(0.66, 0.74, 0.90), "Medium"); m._in(b, Vector2(200, 0), 0.38)
	m._key("CONTINUE", Rect2(s.x - 48 - 340, s.y - 110, 340, 78), func(): m.open(next), true)

# --- the owner's club: what is not the team or the market
func club(s: Vector2, u: Manager) -> void:
	var top := 176.0; var high := s.y - top - 116.0; var g := 12.0; var w := (s.x - 96.0 - g * 3) / 4.0; var i := 0
	for k: String in Manager.WORKS:
		var d: Array = Manager.WORKS[k]; var n: int = u.built[k]; var p := glass(Rect2(48 + (w + g) * i, top, w, high)); Ui.picture(p, "wide_" + ["stadium", "school", "arena"][i], Rect2(0, 0, w, 130)); Ui.shade(p, Rect2(0, 40, w, 90), Color(GLASS, 0.0), GLASS); i += 1; t(p, d[0], Rect2(18, 126, w - 24, 40), 29); t(p, "LEVEL %d" % n, Rect2(18, 164, 200, 28), 20, Ui.GOLD); for j in 5: Ui.box(p, Rect2(18 + j * 36, 196, 30, 8), Ui.GOLD if j <= n else Color(1, 1, 1, 0.16), 2)
		var l := t(p, d[2], Rect2(18, 212, w - 30, 60), 20, Ui.DIM, "Medium"); l.autowrap_mode = TextServer.AUTOWRAP_WORD; l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		if n < 4: m._key("BUILD " + k, Rect2(48 + (w + g) * (i - 1) + 14, top + high - 64, w - 28, 52), func(): m._told = u.build(k); m.open("manager"), u.money >= d[1][n + 1], "BUILD  ·  %d" % d[1][n + 1])
	var c := glass(Rect2(48 + (w + g) * 3, top, w, high)); t(c, "THE FANS", Rect2(18, 6, 200, 38), 25); meter(c, Rect2(18, 50, w - 36, 14), u.trust / 100.0, LIT if u.trust > 55 else Ui.GOLD if u.trust > 25 else LOW); var y := 72.0
	for q in [["COME TO A MATCH", figure(u.crowd())], ["MATCHES, WON", "%d, %d" % [u.all.matches, u.all.won]], ["TITLES", str(u.all.titles)], ["BOUGHT, SOLD", "%d, %d" % [u.all.bought, u.all.sold]]]: t(c, q[0], Rect2(18, y, w * 0.6, 34), 20, Ui.DIM, "SemiBold"); right(c, q[1], Rect2(w * 0.4, y, w * 0.6 - 18, 34), 24); y += 35.0
	var best := u.squad.duplicate(); best.sort_custom(func(a, b): return a.goals > b.goals); t(c, "TOP SCORER", Rect2(18, y + 6, w - 30, 26), 20, Ui.DIM, "SemiBold"); t(c, "%s, %d" % [best[0].name, best[0].goals] if best[0].goals else "Nobody yet", Rect2(18, y + 32, w - 30, 34), 27); if m._told: t(m, m._told, Rect2(440, s.y - 84, s.x - 1120, 56), 24, Ui.GOLD)
func found(s: Vector2) -> void:
	m._ground(s, "roof", 0.5); m._tag("CLUB OWNER"); var c: Club = m.main.club; Emblem.put(m, c.emblem, Vector2(s.x * 0.72 - 190, 110), 380.0, League.YOU); m._hero(Vector2(s.x * 0.60, 60), 760); var w := s.x * 0.52; t(m, League.YOU, Rect2(48, 116, w, 80), 70); var y := 204.0
	for q in ["Your own club, in the shirt and with the emblem you design.", "You sign the men, you play the matches, you sell who shines.", "Six leagues, from the backyards to the crown.", "Build the ground, the training place, the doctor's room."]: Ui.box(m, Rect2(48, y + 12, 10, 10), Ui.GOLD, 2); t(m, q, Rect2(74, y, w, 36), 26, Color.WHITE, "Medium"); y += 44.0
	back_(s, func(): m.main.go_home()); m._key("DESIGN", Rect2(232, s.y - 84, 260, 56), func(): m.tab = "DESIGN"; m.open("club"), false, "DESIGN THE SHIRT"); m._key("BEGIN", Rect2(s.x - 448, s.y - 100, 400, 72), func(): m.main.manager.begin(); office = "TEAM"; m.open("manager"), true, "FOUND THE CLUB")
