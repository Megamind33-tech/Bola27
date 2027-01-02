class_name Atlas extends RefCounted
## The pages of the one world: its leagues and cups, its clubs, its men, and what has happened. Everything on them is read from Universe, nothing is made up for the page. While the world plays on, they wait for it.
var p: Pages
var m: Menu
var tab := "LEAGUES"
var league := "English League"
var cup := "Champions Trophy"
var club := -1
var way := [] ## the clubs he has come through, for BACK
const LANDS := ["England", "Spain", "Italy", "Germany", "France", "Egypt", "Morocco", "Algeria", "Tunisia", "South Africa", "DR Congo", "Tanzania", "Zambia", "Ivory Coast", "Nigeria"]
const DIM := Color(0.62, 0.70, 0.86)
func _init(pages: Pages) -> void: p = pages; m = p.m
func u() -> Universe: return m.main.globe.u
func open() -> void: m.open("globe")
func t(on: Control, s: String, r: Rect2, high: int, c := Color.WHITE, w := "SemiBold", side := HORIZONTAL_ALIGNMENT_LEFT) -> Label: var l := Ui.text(on, s, r, high, c, w, side); l.clip_text = true; return l
func ink(i: int, side := 0) -> Color: var c := u().clubs[i]; return Kit.INKS[c.b if side else c.a] if c.a >= 0 else Pyramid.colours(c.name)[side]
static func named(c: Universe.Crew) -> String: return League.YOU if c.name == "@" else c.name
func kit(i: int) -> Dictionary: var c := u().clubs[i]; return Kit.club(named(c).to_upper(), ink(i), ink(i, 1))
func draw(s: Vector2) -> void:
	var g: Globe = m.main.globe; m._ground(s, "stadium", 0.72)
	if not g.idle():
		m._tag("THE WORLD"); t(m, "THE WORLD PLAYS ON" if g.u else "THE WORLD IS BEING READ" if g.on else "THE WORLD BEGINS WITH THE NEXT MATCH", Rect2(0, s.y * 0.42, s.x, 60), 44, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER); t(m, "Every match in every league is being played. It takes a few seconds.", Rect2(0, s.y * 0.42 + 62, s.x, 40), 25, DIM, "Medium", HORIZONTAL_ALIGNMENT_CENTER); p.back_(s, func(): m.open("home"))
		if not g.done.is_connected(_ready_): g.done.connect(_ready_, CONNECT_ONE_SHOT)
		return
	m._tag("THE WORLD", u().date_text().to_upper())
	if club >= 0: _club(s); return
	p.tabs(["LEAGUES", "CUPS", "NEWS", "TRANSFERS"], tab, 48, s.x - 96.0, func(k): tab = k; open()); p.back_(s, func(): m.open("home"))
	match tab:
		"LEAGUES": _leagues(s)
		"CUPS": _cups(s)
		"NEWS": _news(s)
		"TRANSFERS": _moves(s)
func _ready_() -> void: if m.page == "globe" and m.visible: open()
func go(i: int) -> void:
	if club >= 0: way.append(club)
	club = i; open()
func _choice(k: String, r: Rect2, on: bool, do: Callable, word := "") -> void: var b := Ui.box(m, r, Color.WHITE if on else Color(Ui.NAVY, 0.92), 3); t(b, word if word else k, Rect2(12, 0, r.size.x - 16, r.size.y), 20, Ui.NAVY if on else Color.WHITE, "Bold"); m._hit(k, b, do)
func _row(on: Control, k: String, y: float, h: float, w: float, lit: bool, do: Callable) -> Control:
	var b := Ui.box(on, Rect2(8, y, w - 16, h - 2), Color(1, 1, 1, 0.13 if lit else 0.045), 2); if do.is_valid(): m._hit(k, b, do)
	return b

func _leagues(s: Vector2) -> void:
	var w := u(); var top := 156.0; var high := s.y - top - 100.0; var list := []; var names := {}
	for land: String in LANDS: for c in w.comps: if c.kind == "league" and c.land == land: list.append(c.name); names[c.name] = c
	for c in w.comps: if c.kind == "street": list.append(c.name + "|" + c.land); names[c.name + "|" + c.land] = c
	if not names.has(league): league = list[0]
	var cols := 2; var rows := ceili(list.size() / float(cols)); var e := minf(high / rows, 46.0); var wide := 216.0
	for i in list.size(): var k: String = list[i]; _choice("L " + k, Rect2(48 + (wide + 4) * (i / rows), top + e * (i % rows), wide, e - 4), k == league, func(): league = k; open(), k.get_slice("|", 0).capitalize() if "|" in k else k)
	var c: Universe.Comp = names[league]; var x := 48.0 + (wide + 4) * cols + 8.0; var v := s.x - 48.0 - x; var a := v * 0.60; var g := p.glass(Rect2(x, top, a, high)); var q := Universe.ranking(c); var n := q.size(); var h := minf((high - 40.0) / n, 44.0); var size := int(clampf(h * 0.72, 13, 22)); var f := [a - 250, a - 200, a - 150, a - 100, a - 52]
	for i in 5: t(g, ["P", "W", "GOALS", "", "PTS"][i], Rect2(f[i] - (10 if i == 2 else 0), 6, 70, 26), 16, DIM)
	for i in n:
		var r: Array = c.table[q[i]]; var b := _row(g, "T%d" % i, 34 + h * i, h, a, i % 2 == 0, go.bind(q[i])); var hh := h - 2; t(b, str(i + 1), Rect2(4, 0, 30, hh), size, Ui.GOLD if i == 0 else DIM, "Bold", HORIZONTAL_ALIGNMENT_RIGHT); Ui.box(b, Rect2(42, hh * 0.18, 7, hh * 0.64), Club.bright(ink(q[i])), 1); t(b, named(w.clubs[q[i]]), Rect2(58, 0, a - 320, hh), size)
		for z in [[f[0], str(r[0])], [f[1], str(r[1])], [f[2] - 10, "%d-%d" % [r[4], r[5]]], [f[4], str(r[6])]]: t(b, z[1], Rect2(z[0] - 8, 0, 90, hh), size, Ui.GOLD if z[0] == f[4] else Color.WHITE, "Bold" if z[0] == f[4] else "Medium")
	_scorers(c, Rect2(x + a + 8, top, v - a - 8, high))
func _scorers(c: Universe.Comp, r: Rect2) -> void:
	var g := p.glass(r); t(g, "SCORERS", Rect2(16, 6, 200, 28), 20, DIM); var y := 40.0; var h := minf((r.size.y - 48.0) / 10.0, 50.0); var w := u(); var k := 0
	for q in w.scorers(c):
		if not w.who.has(q[0]): continue
		var he: Universe.Man = w.who[q[0]]; var b := _row(g, "S%d" % k, y, h, r.size.x, k % 2 == 0, man.bind(he)); t(b, he.name, Rect2(10, 1, r.size.x - 86, h * 0.52), 19); t(b, named(w.clubs[he.club]) if he.club >= 0 else "No club", Rect2(10, h * 0.48, r.size.x - 86, h * 0.42), 15, DIM, "Medium"); t(b, str(q[1]), Rect2(r.size.x - 80, 0, 54, h - 2), 26, Ui.GOLD, "Bold", HORIZONTAL_ALIGNMENT_RIGHT); y += h; k += 1
	if k == 0: t(g, "Nobody has scored yet.", Rect2(16, 44, r.size.x - 20, 30), 20, DIM, "Medium")

func _cups(s: Vector2) -> void:
	var w := u(); var top := 156.0; var high := s.y - top - 100.0; var list := w.comps.filter(func(c: Universe.Comp) -> bool: return c.kind in ["cup", "europe", "africa"]); list.sort_custom(func(a: Universe.Comp, b: Universe.Comp) -> bool: return [int(a.kind == "cup"), a.name] < [int(b.kind == "cup"), b.name]); var rows := list.size(); var e := minf(high / rows, 46.0); var c: Universe.Comp = list[0]
	for q: Universe.Comp in list: if q.name == cup: c = q
	for i in rows: var k: String = list[i].name; _choice("C " + k, Rect2(48, top + e * i, 270, e - 4), k == c.name, func(): cup = k; open(), k)
	var x := 330.0; var v := s.x - 48.0 - x; var a := v * 0.62; var g := p.glass(Rect2(x, top, a, high)); t(g, ("WON BY " + named(w.clubs[c.won]).to_upper()) if c.won >= 0 else c.stage.to_upper(), Rect2(18, 6, a - 30, 34), 26, Ui.GOLD if c.won >= 0 else Color.WHITE, "Bold"); var ties := c.ties.duplicate(); ties.sort_custom(func(z: Universe.Tie, y: Universe.Tie) -> bool: return z.d > y.d or z.d == y.d and z.id < y.id); var rest := ties.filter(func(z: Universe.Tie) -> bool: return z.s.is_empty()); var done := ties.filter(func(z: Universe.Tie) -> bool: return not z.s.is_empty())
	rest.reverse(); var show := rest.slice(0, 5) + done.slice(0, 16 - mini(rest.size(), 5)); var h := minf((high - 48.0) / maxi(show.size(), 1), 42.0); var i := 0
	for z: Universe.Tie in show:
		var b := _row(g, "", 44 + h * i, h, a, i % 2 == 0, Callable()); var hh := h - 2; var size := int(clampf(h * 0.56, 13, 22)); t(b, w.date_text(z.d).left(-5), Rect2(8, 0, 84, hh), 14, DIM, "Medium"); var mid := a * 0.5 - 40.0; var side := mid - 94.0
		var one := t(b, named(w.clubs[z.a]), Rect2(88, 0, side, hh), size, Color.WHITE, "SemiBold", HORIZONTAL_ALIGNMENT_RIGHT); m._hit("A%d" % i, one, go.bind(z.a)); t(b, "%d - %d" % z.s if z.s else "-", Rect2(mid - 6, 0, 76, hh), size, Ui.GOLD, "Bold", HORIZONTAL_ALIGNMENT_CENTER); var two := t(b, named(w.clubs[z.b]), Rect2(mid + 74, 0, side, hh), size); m._hit("B%d" % i, two, go.bind(z.b)); t(b, "%d-%d on pens" % z.p if z.p else z.r.replace("Matchday", "Day"), Rect2(a - 112, 0, 90, hh), 13, DIM, "Medium", HORIZONTAL_ALIGNMENT_RIGHT); i += 1
	_scorers(c, Rect2(x + a + 8, top, v - a - 8, high))
func _list(s: Vector2, rows: Array, none: String) -> void: ## [the day, words, small words, what a touch does]
	var g := p.glass(Rect2(48, 156, s.x - 96, s.y - 256)); var h := minf((s.y - 272.0) / 12.0, 46.0); var i := 0
	for q: Array in rows.slice(0, 12): var b := _row(g, "N%d" % i, 8 + h * i, h, s.x - 96, i % 2 == 0, q[3]); t(b, u().date_text(q[0]), Rect2(14, 0, 210, h - 2), 19, DIM, "Medium"); t(b, q[1], Rect2(230, 0, s.x - 640, h - 2), 23); t(b, q[2], Rect2(s.x - 400, 0, 270, h - 2), 21, Ui.GOLD, "Bold", HORIZONTAL_ALIGNMENT_RIGHT); i += 1
	if rows.is_empty(): t(g, none, Rect2(20, 16, s.x - 140, 40), 24, DIM, "Medium")
func _news(s: Vector2) -> void:
	var w := u(); _list(s, w.news.map(func(q: Array) -> Array: return [q[0], q[2].replace("@", League.YOU), {"trophy": "TROPHY", "injury": "INJURED", "transfer": "TRANSFER", "farewell": "FAREWELL"}.get(q[1], ""), man.bind(w.who[q[4]]) if w.who.has(q[4]) else go.bind(q[3]) if q[3] >= 0 else Callable()]), "Nothing has happened yet.")
static func coins(v: float) -> String: return "ON LOAN" if v < 0.0 else "FREE" if v == 0.0 else "%.1f MILLION" % (v / 1e6) if v >= 1e6 else "%d 000" % int(v / 1000.0)
func _moves(s: Vector2) -> void:
	var w := u(); _list(s, w.moves.map(func(q: Array) -> Array: return [q[0], "%s:  %s  to  %s" % [q[2], named(w.clubs[q[3]]) if q[3] >= 0 else "no club", named(w.clubs[q[4]])], coins(q[5]), man.bind(w.who[q[1]]) if w.who.has(q[1]) else Callable()]), "Nobody has moved yet. The window is open in the summer and in January.")

func _club(s: Vector2) -> void:
	var w := u(); var c := w.clubs[club]; var top := 96.0; var high := s.y - top - 100.0; var a := 380.0; var k := kit(club); var g := Ui.shade(m, Rect2(48, top, a, high), Club.bright(ink(club)).darkened(0.35), Ui.NAVY); Emblem.put(g, k.emblem if c.name != "@" else m.main.club.emblem, Vector2(a * 0.5 - 75, 12), 150.0); t(g, named(c).to_upper(), Rect2(10, 166, a - 20, 44), 30, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER); t(g, c.land, Rect2(10, 206, a - 20, 28), 20, DIM, "Medium", HORIZONTAL_ALIGNMENT_CENTER); var y := 242.0
	var rows := [["LEAGUE", c.league if c.league else "Plays in the cups of Europe"]]; if not c.street: rows += [["GROUND", "%s, %d" % [c.ground, c.seats]], ["COACH", c.coach], ["STRENGTH", "%.0f" % c.power], ["LINE-UP", c.form], ["LAST FIVE", c.run if c.run else "-"], ["MONEY", coins(maxf(c.cash, 0.0)) if c.cash >= 1e3 else "IN DEBT"]]
	for q: Array in rows: t(g, q[0], Rect2(18, y, 120, 27), 17, DIM); t(g, q[1], Rect2(132, y, a - 146, 27), 19, Color.WHITE, "SemiBold", HORIZONTAL_ALIGNMENT_RIGHT); y += 28.0
	y += 8.0; if c.cups: t(g, "HAS WON", Rect2(18, y, 200, 26), 17, DIM); y += 26.0
	var won := c.cups.duplicate(); won.reverse(); for q: Array in won: if y < high - 26.0: t(g, "%d  %s" % q, Rect2(18, y, a - 30, 25), 19, Ui.GOLD); y += 25.0
	var x := 48.0 + a + 8.0; var v := s.x - 48.0 - x; var b := p.glass(Rect2(x, top, v, high)); var men := c.men.duplicate(); var line := Universe.LINE; men.sort_custom(func(i: Universe.Man, j: Universe.Man) -> bool: return line[i.pos] < line[j.pos] if line[i.pos] != line[j.pos] else Universe._better(i, j)); var h := minf((high - 40.0) / men.size(), 40.0); var size := int(clampf(h * 0.74, 13, 24)); var f := [v - 330, v - 270, v - 190, v - 120, v - 60]
	for i in 5: t(b, ["AGE", "SKILL", "GAMES", "GOALS", ""][i], Rect2(f[i] - 10, 6, 74, 26), 15, DIM)
	for i in men.size():
		var q: Universe.Man = men[i]; var r := _row(b, "M%d" % i, 34 + h * i, h, v, i % 2 == 0, man.bind(q)); var hh := h - 2; t(r, str(q.num), Rect2(4, 0, 34, hh), size, DIM, "Bold", HORIZONTAL_ALIGNMENT_RIGHT); t(r, q.pos, Rect2(48, 0, 44, hh), size, Ui.GOLD, "Bold"); t(r, q.name, Rect2(98, 0, v * 0.34, hh), size); t(r, q.nation, Rect2(98 + v * 0.35, 0, f[0] - 110 - v * 0.35, hh), int(minf(size * 0.85, 17)), DIM, "Medium")
		for z in [[f[0], str(q.age)], [f[1], "%.0f" % q.all], [f[2], "%d" % q.sum(0)], [f[3], "%d" % q.sum(1)], [f[4] - 20, "HURT" if q.hurt > w.t else "BANNED" if q.ban > 0 else "LENT" if q.loan >= 0 else ""]]: t(r, z[1], Rect2(z[0] - 14, 0, 76, hh), size if z[0] != f[4] - 20 else 14, p.ink(q.all) if z[0] == f[1] else Color.WHITE if z[0] != f[4] - 20 else p.LOW, "Medium")
	p.back_(s, func(): club = way.pop_back() if way else -1; open())
func man(q: Universe.Man) -> void:
	var w := u(); var spot: int = [0, 1, 2, 3][Universe.LINE[q.pos]]; var can := Array(q.can); var line: String = named(w.clubs[q.club]).to_upper() if q.club >= 0 else "NO CLUB"; var rows := [["AGE", str(q.age)], ["FROM", q.nation], ["PLACE", q.pos]]
	if q.club >= 0 and not w.clubs[q.club].street: rows += [["WORTH", coins(Universe.worth(q) * 1e6)], ["CONTRACT", "June %d" % q.until]]
	rows.append(["THIS SEASON", "%d games, %d goals, %d set up" % [q.sum(0), q.sum(1), q.sum(2)]]); var old := q.past.duplicate(); old.reverse()
	for z: Array in old.slice(0, 3): rows.append(["%d %s" % [z[0], named(w.clubs[z[1]]).left(14)], "%d games, %d goals" % [z[2], z[3]]])
	rows.append(["ALL OF IT", "%d games, %d goals" % [q.ever(0), q.ever(1)]]); if q.caps: rows.append(["FOR HIS COUNTRY", "%d games, %d goals" % [q.caps, q.capgoals]])
	p.show({"name": q.name.to_upper(), "face": q.face, "place": spot, "can": can, "trait": Trait.of(q.face, can.map(func(v): return int(v)), q.foot), "kit": kit(q.club) if q.club >= 0 else Kit.club("FREE", Color(0.3, 0.32, 0.36), Color(0.05, 0.05, 0.06)), "whose": line, "fresh": w.wind(q) / 100.0, "out": "%s, back on %s" % [q.ail.to_upper(), w.date_text(q.hurt)] if q.hurt > w.t else "", "rows": rows, "marks": []}, "globe")
