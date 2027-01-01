class_name Menu extends Control
## The pages, made like a television broadcast. Each is put together afresh when it opens; what can be touched on it stands in hits.
##   home: his player and the strip of results; match: face to face, before every match; lineups: both teams; lands: every country; world: the world's cup; club: squad, market, scout, store; league, training, player, settings, pause.
var main
var page := ""
var hits := {} ## name -> [Control, what it does]
var contest = null ## the match to come is one of the league or of a cup: that League or Cup; null = a friendly
var tab := "SQUAD" ## of the club
var chosen := -1 ## the man looked at there
var told := "" ## what the last touch there brought
var _from := "home"
var _run: Control ## the words that run along the bottom
var _wait := 0.0 ## the line-ups go by themselves
const LEVELS := [["EASY", 0.97], ["FAIR", 1.25], ["STRONG", 1.5], ["TOP", 1.75], ["LEGENDS", 2.0]] ## the easiest is what used to be the top
const RIVALS := [11, 13, 15, 17] ## the others' faces
var studio := Studio.new(self)
var strong := 1

func build(m) -> void: main = m; set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; visible = false; get_viewport().size_changed.connect(func(): main.hud.place_(); if visible: open(page))
func at(k: String) -> Vector2: return (hits[k][0] as Control).get_global_rect().get_center()
func touch(p: Vector2) -> void:
	for k in hits:
		if (hits[k][0] as Control).get_global_rect().has_point(p): var do: Callable = hits[k][1]; main.sounds.tap(); do.call(); return
func close() -> void: studio.leave(); visible = false; page = ""; hits = {}; _clear()
func _clear() -> void:
	_run = null; for c in get_children(): remove_child(c); c.queue_free()
func _process(dt: float) -> void:
	if _run:
		_run.position.x -= dt * 70.0; if _run.position.x < -_run.size.x: _run.position.x = get_viewport().get_visible_rect().size.x
	_age += minf(dt, 0.05); if _age < 1.6 and visible: _move()
	if visible: studio.tick(minf(dt, 0.05))
	if page == "lineups" and visible:
		_wait -= dt; if _wait <= 0.0: _go()

## A page comes in: it lights up; in the line-ups one man after the other steps up.
var _age := 9.0
var _late := [] ## [what, where it belongs, from where, when]
func _move() -> void:
	modulate.a = 1.0 if page == "pause" else Tv.ease_(_age / 0.22)
	for q in _late: var u := Tv.ease_((_age - float(q[3])) / 0.4); (q[0] as Control).position = (q[1] as Vector2) + (q[2] as Vector2) * (1.0 - u); (q[0] as Control).modulate.a = minf(u * 1.5, 1.0)
func _in(c: Control, from: Vector2, when: float) -> void: if _new_page: _late.append([c, c.position, from, when])
var _new_page := false
func open(what: String) -> void:
	if what in ["home", "pause"]: _from = what
	_late = []; _new_page = what != page or not visible; if _new_page: told = ""; _age = 0.0; _sure = false
	studio.leave(); page = what; visible = true; hits = {}; _clear(); main.club.against = _them().shirt if what in ["match", "lineups"] else main.fives.rival.shirt if main.fives.on else Color(0, 0, 0, 0); call("_" + what, get_viewport().get_visible_rect().size); _move()

func _hit(k: String, c: Control, do: Callable) -> void: hits[k] = [c, do]
func _ground(s: Vector2, pic: String, dark := 0.0) -> void:
	Ui.picture(self, "wide_" + pic, Rect2(Vector2.ZERO, s)); if dark > 0.0: Ui.box(self, Rect2(Vector2.ZERO, s), Color(Ui.NAVY, dark), 0)
func _key(k: String, r: Rect2, do: Callable, main_one := false, word := "") -> void:
	var p := Ui.bar(self, r, Ui.GOLD if main_one else Color(Ui.NAVY, 0.92), Color(1.0, 0.68, 0.0) if main_one else Color(Ui.NAVY, 0.92), 14.0, 14.0); Ui.text(p, word if word else k, Rect2(Vector2.ZERO, r.size), 40 if main_one else 27, Ui.NAVY if main_one else Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER); _hit(k, p, do)
func _tag(what: String, extra := "") -> void: # the badge in the corner, as a channel has it
	Ui.bar(self, Rect2(48, 32, 86, 46), Ui.RED, Ui.RED); Ui.text(self, "LIVE", Rect2(48, 32, 86, 46), 30, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER); var w := Ui.font("Bold").get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 40.0; Ui.bar(self, Rect2(134, 32, w, 46), Ui.NAVY, Ui.NAVY); Ui.text(self, what, Rect2(134, 32, w, 46), 30, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER)
	if extra: var v := Ui.font("Bold").get_string_size(extra, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 36.0; Ui.bar(self, Rect2(134 + w, 32, v, 46), Color.WHITE, Color.WHITE); Ui.text(self, extra, Rect2(134 + w, 32, v, 46), 30, Ui.NAVY, "Bold", HORIZONTAL_ALIGNMENT_CENTER)
func _stars(s: Vector2) -> void:
	var p := Ui.bar(self, Rect2(s.x - 218, 32, 170, 46), Ui.NAVY, Ui.NAVY); _star(p, Vector2(30, 23), 13.0); Ui.text(p, "%d" % main.league.stars, Rect2(52, 0, 106, 46), 30, Color.WHITE, "Bold")
class Star extends Control:
	var r := 12.0
	func _draw() -> void:
		var o := PackedVector2Array(); for i in 10: o.append(Vector2.from_angle(-PI / 2 + TAU * i / 10.0) * r * (1.0 if i % 2 == 0 else 0.45))
		draw_colored_polygon(o, Ui.GOLD)
func _star(on: Control, p: Vector2, r: float) -> void: var q := Star.new(); q.r = r; q.position = p; q.mouse_filter = MOUSE_FILTER_IGNORE; on.add_child(q)
func _back_key(s: Vector2, to := "") -> void: _key("BACK", Rect2(48, s.y - 84, 170, 56), func(): open(to if to else _from))
func _bar(k: String, r: Rect2, line: String, do: Callable, on := false) -> Control:
	var p := Ui.bar(self, r, Ui.GOLD if on else Color(Ui.NAVY, 0.95), Color(1.0, 0.68, 0.0) if on else Color(Ui.NAVY, 0.80), r.size.y * 0.34); Ui.text(p, k, Rect2(64, r.size.y * (0.09 if line else 0.2), r.size.x - 130, r.size.y * 0.54), roundi(r.size.y * 0.46), Ui.NAVY if on else Color.WHITE, "Bold"); if line: Ui.text(p, line, Rect2(64, r.size.y * 0.58, r.size.x - 130, r.size.y * 0.32), 21, Color(0.28, 0.22, 0.0) if on else Ui.DIM, "Medium")
	_hit(k, p, do); return p

## A row of choices, one of them taken.
func _pick(name_: String, words: Array, taken: int, r: Rect2, do: Callable) -> void:
	Ui.text(self, name_, Rect2(r.position, Vector2(r.size.x, 28)), 20, Ui.DIM, "SemiBold"); var w := r.size.x / words.size()
	for i in words.size():
		var p := Ui.box(self, Rect2(r.position.x + w * i, r.position.y + 31, w - 4, r.size.y - 31), Color.WHITE if i == taken else Color(Ui.NAVY, 0.88), 2); Ui.text(p, words[i], Rect2(Vector2.ZERO, p.size), 24, Ui.NAVY if i == taken else Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER); _hit(words[i], p, do.bind(i))

# --- the first page
## One of his own men, as he is on the court, in the shirt he plays in.
var hero: Hero
func _hero(at: Vector2, high: float) -> void:
	if hero == null: hero = Hero.new(); main.add_child(hero)
	hero.pose(main.club, 1, main.club.look()); var t := TextureRect.new(); t.texture = hero.get_texture(); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.position = at; t.size = Vector2(high * 0.9, high); t.mouse_filter = MOUSE_FILTER_IGNORE; add_child(t)
func _home(s: Vector2) -> void:
	var l: League = main.league; var c: Club = main.club; _ground(s, main.where); Ui.shade(self, Rect2(s.x * 0.4, 0, s.x * 0.6, s.y), Color(Ui.NAVY, 0.0), Color(Ui.NAVY, 0.72), true); Ui.shade(self, Rect2(0, s.y - 320, s.x, 320), Color(Ui.NAVY, 0.0), Color(Ui.NAVY, 0.95))
	_hero(Vector2(s.x * 0.10, 40), 800); _tag("BOLA 27", "STREET NIGHT"); _stars(s); Emblem.put(self, c.emblem, Vector2(56, 100), 168.0, League.YOU)
	var man: int = c.plays[1]; Ui.bar(self, Rect2(64, s.y - 176, 330, 60), Ui.GOLD, Color(1.0, 0.68, 0.0), 0.0, 18.0); Ui.text(self, "4   " + Club.called(man), Rect2(88, s.y - 176, 290, 60), 44, Ui.NAVY, "Bold"); Ui.bar(self, Rect2(64, s.y - 116, 450, 44), Color(Ui.NAVY, 0.95), Color(Ui.NAVY, 0.95)); Ui.text(self, "%s   ·   %s   ·   SKILL %d" % [Club.SPOTS[1], League.YOU, main.club.worth(man)], Rect2(88, s.y - 116, 420, 44), 25, Color.WHITE)
	var x := s.x - 600.0; var y := 108.0
	var p := _bar("PLAY NOW", Rect2(x - 60, y, 660, 112), "%s, 3 against 3" % str(Place.LIST[main.where].name).capitalize(), func(): contest = null; open("match"), true); var got: int = main.daily.done.size(); var tri := Polygon2D.new(); tri.polygon = [Vector2(570, 34), Vector2(570, 78), Vector2(608, 56)]; tri.color = Ui.NAVY; p.add_child(tri); y += 122
	_bar("STREET CHALLENGES", Rect2(x, y, 600, 74), "All three done. New ones tomorrow." if got == 3 else "%d of 3 done today" % got, open.bind("daily")); var hold := _dots(Vector2(s.x - 150, y + 37)); hold.name = "dots"; y += 80
	var wc: WorldCup = main.world; var wp := _bar("WORLD CUP", Rect2(x, y, 296, 74), wc.line(), func(): wc.open()); if wc.me: _flag(wp, wc.me, Rect2(296 - 62, 12, 40, 29))
	_bar("CUP", Rect2(x + 302, y, 298, 74), main.cup.line(), func(): main.cup.open()); y += 80
	_bar("LEAGUE", Rect2(x, y, 296, 74), "%s  ·  %s" % [str(League.DIVISIONS[l.division]).capitalize(), ["1st", "2nd", "3rd", "4th", "5th", "6th"][l.order().find(0)]], func(): l.open()); _bar("CLUB", Rect2(x + 302, y, 298, 74), "Squad, shirt, emblem", func(): tab = "SQUAD"; chosen = -1; open("club")); y += 80
	_bar("CAREER", Rect2(x, y, 296, 74), main.career.line(), func(): main.career.open()); _bar("MANAGER", Rect2(x + 302, y, 298, 74), main.manager.line(), func(): main.manager.open()); y += 80
	_bar("TRAINING", Rect2(x, y, 296, 74), "Pass, tackle, save", open.bind("training")); _bar("MY PLAYER", Rect2(x + 302, y, 298, 74), "Foot, style, moves", open.bind("player")); var q := Ui.bar(self, Rect2(s.x - 390, 32, 166, 46), Color.WHITE, Color.WHITE); Ui.text(q, "SETTINGS", Rect2(0, 0, 166, 46), 28, Ui.NAVY, "Bold", HORIZONTAL_ALIGNMENT_CENTER); _hit("SETTINGS", q, open.bind("settings"))
	Ui.bar(self, Rect2(0, s.y - 48, s.x, 48), Ui.NAVY, Ui.NAVY); var t := "        ".join(l.results) if l.results else "WELCOME TO THE STREET LEAGUE"; if not l.ended: t += "        NEXT: %s, AT THE %s" % [l.name_of(l.rival()), Place.LIST[l.ground_()].name]
	if c.news: t += "        SCOUT " + c.news
	_run = Control.new(); _run.position = Vector2(180, s.y - 48); _run.mouse_filter = MOUSE_FILTER_IGNORE; add_child(_run); var long := Ui.font().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x + 20.0; _run.size = Vector2(long, 48); Ui.text(_run, t, Rect2(0, 0, long, 48), 25, Color.WHITE)
	Ui.bar(self, Rect2(0, s.y - 48, 152, 48), Ui.RED, Ui.RED, 0.0, 14.0); Ui.text(self, "RESULTS" if l.results else "NEWS", Rect2(0, s.y - 48, 140, 48), 26, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER); Ui.bar(self, Rect2(s.x - 170, s.y - 48, 170, 48), Ui.NAVY, Ui.NAVY); Ui.text(self, "VERSION " + main.VERSION, Rect2(s.x - 170, s.y - 48, 150, 48), 19, Ui.DIM, "Medium", HORIZONTAL_ALIGNMENT_RIGHT)

## Three stars in a row, gold for what is done.
func _dots(p: Vector2) -> Control:
	var h := Control.new(); h.position = p; h.mouse_filter = MOUSE_FILTER_IGNORE; add_child(h)
	for i in 3:
		var q := Star.new(); q.r = 15.0; q.position = Vector2(38 * i, 0); q.mouse_filter = MOUSE_FILTER_IGNORE; q.modulate = Color.WHITE if i < main.daily.done.size() else Color(0.35, 0.42, 0.62); h.add_child(q)
	return h
func _daily(s: Vector2) -> void:
	main.daily.today(); var d: Daily = main.daily; _ground(s, "estate", 0.35); _tag("STREET CHALLENGES", "TODAY"); _stars(s); var w := s.x - 96.0; var g := 18.0; var each := (w - g * 2) / 3.0
	for i in 3:
		var k: String = d.list[i]; var c: Array = Daily.ALL[k]; var on: bool = k in d.done; var have: int = c[1] if on else int(d.have.get(k, 0)); var p := Ui.shade(self, Rect2(48 + (each + g) * i, 116, each, 420), [Color(0.10, 0.36, 0.30), Color(0.09, 0.22, 0.50), Color(0.48, 0.12, 0.12)][i], Ui.NAVY); p.clip_contents = true
		var man: int = [main.club.plays[1], main.club.plays[2], main.club.plays[3]][i]; Ui.portrait(p, man, Vector2(each - 250, 8), 270, main.club.look(), 1.0 if on else 0.75); Ui.shade(p, Rect2(0, 150, each, 130), Color(Ui.NAVY, 0.0), Ui.NAVY); Ui.box(p, Rect2(0, 280, each, 140), Ui.NAVY, 0)
		Ui.text(p, ["EASY", "MEDIUM", "HARD"][i], Rect2(24, 16, 200, 44), 34, Color.WHITE, "Bold"); for n in int(c[3]): _star(p, Vector2(38 + 36 * n, 82), 15.0)
		var t := Ui.text(p, c[0], Rect2(24, 236, each - 48, 84), 33, Color.WHITE, "Bold"); t.autowrap_mode = TextServer.AUTOWRAP_WORD; t.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM; Ui.box(p, Rect2(24, 340, each - 48, 14), Color(1, 1, 1, 0.14), 0); if have > 0: Ui.box(p, Rect2(24, 340, (each - 48) * have / float(c[1]), 14), Ui.GREEN.lightened(0.2) if on else Ui.GOLD, 0)
		Ui.text(p, "DONE" if on else "%d of %d" % [have, c[1]], Rect2(24, 362, 200, 42), 28, Color(0.35, 0.90, 0.55) if on else Ui.DIM, "Bold"); Ui.text(p, "in one match" if c[2] == "match" and c[1] > 1 else "", Rect2(each - 224, 362, 200, 42), 22, Ui.DIM, "Medium", HORIZONTAL_ALIGNMENT_RIGHT)
	Ui.text(self, "All three today: 2 stars more. They count in every match, league or friendly." if d.done.size() < 3 else "All three done. New ones tomorrow.", Rect2(48, 548, w, 40), 25, Color.WHITE, "Medium"); _back_key(s, "home"); _key("PLAY NOW", Rect2(s.x - 398, s.y - 104, 350, 76), func(): contest = null; open("match"), true)

# --- before a match: face to face
func _them() -> Dictionary: return contest.foe() if contest else main.visitors(LEVELS[strong][1])
## His own side: name, shirt, the four faces and names, how good.
func _us() -> Dictionary:
	var c: Club = main.club; if contest is Season: var t: Array = contest.four(); return {"name": contest.name_of(0), "shirt": contest.shirt(), "kit": contest.kit(), "faces": t.map(func(q): return q[0]), "names": t.map(func(q): return q[1]), "skill": contest.team_skill()}
	var n: String = contest.me if contest is WorldCup else main.land if contest == null else ""
	if n: return {"name": Nations.name_of(n), "shirt": Nations.ALL[n][3], "shorts": Nations.ALL[n][4], "faces": Nations.faces(n), "names": Nations.ALL[n][6], "skill": Nations.good(n), "nation": n}
	var sum := 0; for k in c.plays: sum += c.worth(k)
	return {"name": League.YOU, "shirt": c.shirt(), "kit": c.look(), "faces": c.plays, "names": c.plays.map(func(k): return Club.called(k)), "skill": roundi(sum / 4.0)}
func _where() -> String: return contest.ground_() if contest else main.big if main.international() else main.where
func _four(r: Dictionary) -> int: var v: float = r.level; return League.skill(v)
func _match(s: Vector2) -> void:
	var u_ := _us(); var r := _them(); var a: Color = u_.shirt; var b: Color = r.shirt; var pa := Club.bright(a); var pb := Club.bright(b); var m := s.x / 2.0; var low := s.y - 238.0
	_ground(s, _where()); Ui.shade(self, Rect2(0, 0, m, s.y), Color(pa.darkened(0.3), 0.86), Color(pa.darkened(0.3), 0.05), true); Ui.shade(self, Rect2(m, 0, m, s.y), Color(pb.darkened(0.3), 0.05), Color(pb.darkened(0.3), 0.86), true)
	var u := s.x / 1600.0
	for q in [[u_.faces[2] if not contest is Career or contest.place != 2 else u_.faces[3], -30.0, 90.0, 430.0, 0.70], [u_.faces[3] if not contest is Career else contest.face, 165.0, 50.0, 510.0, 1.0]]: Ui.portrait(self, q[0], Vector2(q[1] * u, q[2]), q[3], Kit.side(u_), q[4])
	var rf: Array = r.get("faces", RIVALS); for q in [[rf[1], -30.0, 90.0, 430.0, 0.70], [rf[3], 165.0, 50.0, 510.0, 1.0]]: Ui.portrait(self, q[0], Vector2(s.x - q[1] * u - q[3] * 320.0 / 360.0, q[2]), q[3], Kit.side(r), q[4])
	Ui.shade(self, Rect2(0, s.y - 330, s.x, 130), Color(Ui.NIGHT, 0.0), Color(Ui.NIGHT, 0.97)); Ui.box(self, Rect2(0, s.y - 200, s.x, 200), Color(Ui.NIGHT, 0.97), 0)
	Ui.text(self, "%s   ·   %s" % [contest.title(), contest.when_()] if contest else "FRIENDLY MATCH", Rect2(0, 30, s.x, 40), 27, Color.WHITE, "SemiBold", HORIZONTAL_ALIGNMENT_CENTER); Ui.text(self, "VS", Rect2(m - 150, 120, 300, 150), 140, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER); Ui.text(self, "%s   ·   %s" % [Place.LIST[_where()].name, str(Place.LIST[_where()].town).to_upper()], Rect2(m - 300, 272, 600, 36), 27, Color.WHITE, "SemiBold", HORIZONTAL_ALIGNMENT_CENTER)
	_key("KICK OFF", Rect2(m - 160, 322, 320, 86), func(): open("lineups"), true)
	Ui.shade(self, Rect2(48, low - 34, m - 110, 58), pa.darkened(0.15), Color(pa.darkened(0.15), 0.0), true); Ui.text(self, "%s   %d" % [u_.name, u_.skill], Rect2(70, low - 34, 500, 58), 44, Color.WHITE, "Bold"); Ui.shade(self, Rect2(m + 62, low - 34, m - 110, 58), Color(pb.darkened(0.15), 0.0), pb.darkened(0.15), true); var good := _four(r); Ui.text(self, "%d   %s" % [good, r.name], Rect2(s.x - 570, low - 34, 500, 58), 44, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_RIGHT)
	var w := s.x - 96.0; var y := s.y - 198.0
	if contest is Career: _pick("CAMERA", ["SIDE", "CLOSE"], int(main.eye_for(contest) == 7), Rect2(48, y, w * 0.49, 88), func(i): main.look_from(7 if i else 2, contest); open("match")); Ui.text(self, "%s: %s.%s" % [contest.name_, contest.asks(), "" if contest.starts() else " You come on at half time."], Rect2(48 + w * 0.51, y + 31, w * 0.49, 57), 27, Color.WHITE, "SemiBold")
	elif contest is Manager: _pick("CAMERA", ["SIDE", "CLOSE"], int(main.eye_for(contest) == 7), Rect2(48, y, w * 0.49, 88), func(i): main.look_from(7 if i else 2, contest); open("match")); Ui.text(self, "Your orders from the line count at once.", Rect2(48 + w * 0.51, y + 31, w * 0.49, 57), 27, Color.WHITE, "Medium")
	elif contest: _pick("YOU PLAY AS", ["WHOLE TEAM", "ONE PLAYER"], int(main.league.one), Rect2(48, y, w * 0.49, 88), func(i): main.league.one = i == 1; main.league.store(); open("match")); _pick("CAMERA", ["SIDE", "CLOSE"], int(main.eye_for(contest) == 7), Rect2(48 + w * 0.51, y, w * 0.49, 88), func(i): main.look_from(7 if i else 2, contest); open("match"))
	else:
		var spots: Array = Place.VENUES if main.international() else Place.COURTS; _pick("PLACE", spots.map(func(k): return Place.LIST[k].name), spots.find(_where()), Rect2(48, y, w * 0.30, 88), func(i): main.choose_place(spots[i]); open("match")); _pick("THE OTHERS", LEVELS.map(func(q): return q[0]), strong, Rect2(48 + w * 0.308, y, w * 0.262, 88), func(i): strong = i; main._save(); open("match"))
		_pick("YOU PLAY AS", ["WHOLE TEAM", "ONE PLAYER", "KEEPER"], 0 if not main.fives.one else 2 if main.fives.goalie else 1, Rect2(48 + w * 0.578, y, w * 0.28, 88), func(i): main.fives.one = i > 0; main.fives.goalie = i == 2; main._save(); open("match")); _pick("CAMERA", ["SIDE", "CLOSE"], int(main.eye_for(contest) == 7), Rect2(48 + w * 0.865, y, w * 0.135, 88), func(i): main.look_from(7 if i else 2, contest); open("match"))
	for q in [[u_, Rect2(70, low - 84, 66, 48)], [r, Rect2(s.x - 136, low - 84, 66, 48)]]: _mark(self, q[0], q[1])
	_key("BACK", Rect2(48, s.y - 84, 170, 56), func(): (contest.open() if contest else open("home")))
	var x := 236.0; var e := (s.x - 48.0 - x) / 4.0; var i := 0
	for q in [["STREET RULES", "street"], ["FUTSAL RULES", "futsal"]]: var on: bool = main.rules == q[1]; var p := Ui.box(self, Rect2(x + e * i, s.y - 84, e - 8, 56), Color.WHITE if on else Color(Ui.NAVY, 0.88), 2); Ui.text(p, q[0], Rect2(Vector2.ZERO, p.size), 26, Ui.NAVY if on else Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER); _hit(q[0], p, func(): main.play_by(q[1]); open("match")); i += 1
	if contest: Ui.text(self, "Kick-ins, corners, fouls that count, four seconds." if main.rules == "futsal" else "Boards all round. The ball never stops.", Rect2(x + e * 2 + 14, s.y - 84, e * 2 - 14, 56), 24, Ui.DIM, "Medium")
	else:
		for q in [["YOU ARE", u_, "land"], ["AGAINST", r, "guest"]]: var p := Ui.bar(self, Rect2(x + e * i, s.y - 84, e - (8 if i < 3 else 0), 56), Color(Ui.NAVY, 0.92), Color(Ui.NAVY, 0.92), 10.0, 10.0); Ui.text(p, "%s:  %s" % [q[0], q[1].name], Rect2(22, 0, e - 70, 56), 25 if e > 300 or str(q[1].name).length() < 10 else 21, Color.WHITE, "Bold"); Ui.text(p, ">", Rect2(e - 50, 0, 24, 56), 30, Ui.GOLD, "Bold"); _hit(q[0], p, func(): _whose = q[2]; open("lands")); i += 1

func _lineups(s: Vector2) -> void:
	_wait = 5.0; var u_ := _us(); var r := _them(); _ground(s, _where(), 0.55); var m := s.x / 2.0; Ui.bar(self, Rect2(m - 80, 66, 160, 44), Ui.RED, Ui.RED); Ui.text(self, "LINE-UPS", Rect2(m - 80, 66, 160, 44), 29, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER); Ui.text(self, "%s   ·   %s" % [contest.title() if contest else "FRIENDLY MATCH", Place.LIST[_where()].name], Rect2(0, 116, s.x, 44), 29, Color.WHITE, "SemiBold", HORIZONTAL_ALIGNMENT_CENTER)
	var w := m - 76.0; var each := (w - 24.0) / 4.0
	for side in 2:
		var x := 48.0 if side == 0 else m + 28.0; var shirt: Color = u_.shirt if side == 0 else r.shirt; var p := Club.bright(shirt); _in(Ui.bar(self, Rect2(x, 186, w, 62), p.darkened(0.1), p.darkened(0.3)), Vector2(-260 if side == 0 else 260, 0), 0.12); Ui.text(self, str(u_.name) if side == 0 else str(r.name), Rect2(x + 20, 186, w - 40, 62), 46, Color.WHITE if p.get_luminance() < 0.6 else Ui.NAVY, "Bold", HORIZONTAL_ALIGNMENT_LEFT if side == 0 else HORIZONTAL_ALIGNMENT_RIGHT)
		var team: Dictionary = u_ if side == 0 else r; var wears := Kit.side(team); _mark(self, team, Rect2(x + w - 72 if side == 0 else x + 14, 198, 52, 38))
		for i in 4:
			var k: int = u_.faces[i] if side == 0 else (r.get("faces", RIVALS) as Array)[i]; var q := Ui.shade(self, Rect2(x + (each + 8) * i, 256, each, 288), p.darkened(0.15), p.darkened(0.65)); q.clip_contents = true; _in(q, Vector2(0, 70), 0.35 + 0.13 * i + 0.06 * side); var high := 250.0; Ui.portrait(q, k, Vector2(each / 2.0 - high * 0.444, 2), high, wears); Ui.box(q, Rect2(0, 230, each, 58), Color.WHITE, 0)
			Ui.text(q, str(Club.NUMBER[i]), Rect2(10, 230, 34, 58), 30, Color(0.80, 0.55, 0.0), "Bold"); Ui.text(q, str(u_.names[i]) if side == 0 else str(r.names[i]) if r.has("names") else Club.SPOTS[i], Rect2(44, 230, each - 48, 58), 25, Ui.NAVY, "Bold")
	if r.has("star"): var b := Ui.box(self, Rect2(m + 28.0 + (each + 8) * r.star + each - 66, 264, 58, 28), Ui.GOLD, 2); Ui.text(b, "STAR", Rect2(0, 0, 58, 28), 19, Ui.NAVY, "Bold", HORIZONTAL_ALIGNMENT_CENTER); Ui.text(self, Clubs.told(r), Rect2(m + 28.0, 550, w, 34), 22, Color.WHITE, "Medium", HORIZONTAL_ALIGNMENT_RIGHT)
	Ui.text(self, "TOUCH TO KICK OFF", Rect2(0, 590, s.x, 44), 27, Color.WHITE, "SemiBold", HORIZONTAL_ALIGNMENT_CENTER); var all := Control.new(); all.size = s; all.mouse_filter = MOUSE_FILTER_IGNORE; add_child(all); _hit("PLAY", all, _go)
static func _mark(on: Control, u: Dictionary, r: Rect2) -> void: # a country's flag or a club's emblem, in the same place
	if u.get("nation", ""): _flag(on, u.nation, r)
	else: var a := r.size.y * 1.42; Emblem.put(on, Kit.side(u).emblem, r.get_center() - Vector2.ONE * a / 2.0, a)
static func _flag(on: Control, k: String, r: Rect2) -> void:
	Ui.box(on, r.grow(2), Color(0.02, 0.03, 0.05, 0.55), 2); var t := TextureRect.new(); t.texture = Nations.flag(k); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.position = r.position; t.size = r.size; t.mouse_filter = MOUSE_FILTER_IGNORE; on.add_child(t)
var _whose := "land"
var _asked := "" ## the country touched, not yet entered with
## Every country, eight in a row.
func _countries(s: Vector2, taken: String, not_: String, do: Callable) -> void:
	var g := 8.0; var w := (s.x - 96.0 - g * 7) / 8.0; var h := (s.y - 104.0 - 112.0 - g * 3) / 4.0; var i := 0
	for k: String in Nations.list():
		var p := Ui.box(self, Rect2(48 + (w + g) * (i % 8), 100 + (h + g) * (i / 8), w, h), Ui.GOLD if k == taken else Color(Ui.NAVY, 0.45 if k == not_ else 0.94), 3); i += 1; _flag(p, k, Rect2(12, 12, h * 0.46 * 4 / 3, h * 0.46)); var ink := Ui.NAVY if k == taken else Ui.DIM if k == not_ else Color.WHITE
		Ui.text(p, str(Nations.good(k)), Rect2(w - 66, 8, 54, h * 0.5), 34, ink, "Bold", HORIZONTAL_ALIGNMENT_RIGHT); Ui.text(p, Nations.name_of(k), Rect2(12, h * 0.56, w - 16, h * 0.42), 24 if w > 170 or Nations.name_of(k).length() < 11 else 19, ink, "Bold"); if k != not_: _hit(k, p, do.bind(k))
func _lands(s: Vector2) -> void:
	_ground(s, main.where, 0.55); _tag("WHO YOU ARE" if _whose == "land" else "WHO YOU PLAY"); var now: String = main.get(_whose); var other: String = main.get("guest" if _whose == "land" else "land")
	_countries(s, now, other, func(k): main.set(_whose, k); main._save(); open("match")); _key("BACK", Rect2(48, s.y - 84, 170, 56), func(): open("match")); _key("CLUB", Rect2(s.x - 448, s.y - 84, 400, 56), func(): main.set(_whose, ""); main._save(); open("match"), true, "YOUR OWN CLUB" if _whose == "land" else "THE RED STREET SIDE")

## The world's cup: a country is chosen; then the groups, then the tree.
func _world(s: Vector2) -> void:
	var u: WorldCup = main.world; if u.state == "":
		_ground(s, "beach", 0.45); _tag(WorldCup.NAME, "PICK YOUR COUNTRY"); _countries(s, _asked, "", func(k): _asked = k; open("world")); _key("BACK", Rect2(48, s.y - 84, 170, 56), func(): _asked = ""; main.go_home())
		if _asked: _key("PLAY", Rect2(s.x - 548, s.y - 92, 500, 70), func(): u.enter(_asked); _asked = ""; open("world"), true, "PLAY FOR " + Nations.name_of(_asked))
		else: Ui.text(self, "The number is how good they are. A small country is a harder road.", Rect2(260, s.y - 84, s.x - 300, 56), 26, Color.WHITE, "Medium")
		return
	_ground(s, u.ground_(), 0.45); _tag(WorldCup.NAME, u.when_() if u.state == "on" else "CHAMPIONS" if u.state == "won" else "OUT"); _stars(s); var w := (s.x - 110.0) * 0.66
	if u.grouped() or u.ties.size() == 1 and u.state == "out" and u.ties[0][0][2] < 0: _groups(u, w)
	else: _tree(u, w)
	var a := 62.0 + w; var v := s.x - 48.0 - a; var c := Ui.box(self, Rect2(a, 104, v, 490), Color(Ui.NAVY, 0.95), 0); c.clip_contents = true; var y := 14.0; var words := []
	if u.said: var q := u.said.split("\n"); words += [[q[0], 30, true], [q[1], 23, false]]; if q[2] != "+0 STARS": words += [[q[2], 28, true]]
	if u.state == "on": words += [["", 4, false], ["NEXT: " + u.when_(), 22, false]]
	elif u.state == "out": words += [["", 4, false], ["%s won it." % u.name_of(u.champion()).capitalize(), 24, false], ["The next one can begin at once.", 23, false]]
	else: words += [["", 4, false], ["Nobody on earth plays it better.", 24, false]]
	for q in words: Ui.text(c, q[0], Rect2(24, y, v - 40, q[1] + 12), q[1], Color.WHITE if q[2] else Ui.DIM, "Bold" if q[2] else "Medium"); y += q[1] + 12.0
	if u.state == "on": var i := u.rival(); _flag(c, u.teams[i], Rect2(24, y + 8, 60, 44)); Ui.text(c, u.name_of(i), Rect2(98, y, v - 110, 60), 38, Color.WHITE, "Bold"); y += 64.0; Ui.text(c, "Skill %d, at the %s" % [League.skill(u.level(i)), str(Place.LIST[u.ground_()].name).to_lower()], Rect2(24, y, v - 40, 32), 23, Ui.DIM, "Medium")
	var him := u.foe() if u.state == "on" else {"faces": Nations.faces(u.me), "shirt": u.shirt()}; var hold := Ui.shade(c, Rect2(0, 330, v, 160), Color(Ui.NAVY, 0.0), Club.bright(him.shirt).darkened(0.35)); hold.clip_contents = true
	for i in 4: Ui.portrait(hold, him.faces[i], Vector2(v * i / 4.0 + v / 8.0 - 84, 4), 190, Kit.side(him) if him.has("name") else Kit.nation(u.me, u.shirt(), Nations.ALL[u.me][4]))
	_key("BACK", Rect2(48, s.y - 84, 170, 56), func(): main.go_home()); if u.state == "on": _key("LEAVE", Rect2(232, s.y - 84, 260, 56), func(): if _sure: _sure = false; u.leave(); open("world")
	else: _sure = true; open("world"), false, "REALLY LEAVE?" if _sure else "LEAVE THE CUP")
	_key("PLAY", Rect2(a, s.y - 104, v, 76), func(): if u.state == "on": contest = u; open("match")
	else: u.leave(); open("world"), true, "NEXT MATCH" if u.state == "on" else "NEW WORLD CUP")
func _groups(u: WorldCup, w: float) -> void:
	var g := 12.0; var each := (w - g) / 2.0; var h := (490.0 - g) / 2.0
	for n in 4:
		var p := Ui.box(self, Rect2(48 + (each + g) * (n % 2), 104 + (h + g) * (n / 2), each, h), Color(Ui.NAVY, 0.95), 0); Ui.text(p, "GROUP " + "ABCD"[n], Rect2(16, 2, 200, 38), 25, Ui.GOLD, "Bold"); Ui.text(p, "+/-", Rect2(each - 130, 2, 56, 38), 20, Ui.DIM, "SemiBold", HORIZONTAL_ALIGNMENT_RIGHT); Ui.text(p, "PTS", Rect2(each - 66, 2, 52, 38), 20, Ui.DIM, "SemiBold", HORIZONTAL_ALIGNMENT_RIGHT); var k := 0
		for t in u.table(n):
			var me: bool = t[0] == 0; var b := Ui.box(p, Rect2(0, 41 + 49 * k, each, 46), Ui.GOLD if me else Color(1, 1, 1, 0.11 if k < 2 else 0.045), 0); var ink := Ui.NAVY if me else Color.WHITE; _flag(b, u.teams[t[0]], Rect2(16, 9, 38, 28)); Ui.text(b, u.name_of(t[0]), Rect2(68, 0, each - 210, 46), 25, ink, "Bold"); Ui.text(b, "%+d" % (t[2] - t[3]), Rect2(each - 130, 0, 56, 46), 24, ink, "SemiBold", HORIZONTAL_ALIGNMENT_RIGHT); Ui.text(b, str(t[1]), Rect2(each - 66, 0, 52, 46), 26, ink, "Bold", HORIZONTAL_ALIGNMENT_RIGHT); k += 1
func _tree(u: WorldCup, w: float) -> void:
	var each := (w - 60.0) / 3.0
	for n in 3:
		var many: int = [4, 2, 1][n]; var x := 48.0 + (each + 30.0) * n; var mid := 490.0 / many; Ui.text(self, WorldCup.STAGES[n + 1], Rect2(x, 84, each, 26), 20, Color.WHITE, "SemiBold")
		for i in many:
			var y := 112.0 + mid * (i + 0.5) - 54.0; var t: Array = u.ties[n][i] if n < u.ties.size() else []
			if n < 2:
				Ui.box(self, Rect2(x + each, y + 53, 15, 3), Color(1, 1, 1, 0.55), 0)
				if i % 2 == 0: Ui.box(self, Rect2(x + each + 14, y + 53, 3, mid + 3), Color(1, 1, 1, 0.55), 0); Ui.box(self, Rect2(x + each + 14, y + 53 + mid / 2.0, 16, 3), Color(1, 1, 1, 0.55), 0)
			for k in 2:
				var me: bool = t != [] and t[k] == 0; var done: bool = t != [] and t[2] >= 0; var lost: bool = done and WorldCup._through(t) != t[k]; var p := Ui.box(self, Rect2(x, y + 55 * k, each, 52), Ui.GOLD if me and not lost else Color(Ui.NAVY, 0.70 if lost else 0.95), 0); if t == []: continue
				var ink := Ui.NAVY if me and not lost else Ui.DIM if lost else Color.WHITE; _flag(p, u.teams[t[k]], Rect2(12, 11, 40, 30)); Ui.text(p, u.name_of(t[k]), Rect2(64, 0, each - 110, 52), 25, ink, "Bold"); if done: Ui.text(p, str(t[2 + k]), Rect2(each - 52, 0, 40, 52), 30, ink, "Bold", HORIZONTAL_ALIGNMENT_RIGHT)
func _go() -> void:
	var u := _us(); var r := _them(); var line := "%s  ·  %s" % ["%s  ·  %s" % [contest.title(), contest.when_()] if contest else "FRIENDLY MATCH", Place.LIST[_where()].name]; main.tv.cut(Club.bright(u.shirt))
	if contest: close(); main.play_contest(contest)
	else: main.play_friendly(LEVELS[strong][1])
	if main.fives.half == 1: main.fives.phase = "intro"; main.fives._t = Entrance.CINEMA; main.tv.call_(u, r, line); if not main.short: main.entrance.call_(u, r, line)

# --- the club: white tiles, his men in them
func _club(s: Vector2) -> void:
	var c: Club = main.club; Ui.shade(self, Rect2(Vector2.ZERO, s), Color(0.95, 0.965, 0.98), Color(0.69, 0.74, 0.81)); Ui.box(self, Rect2(0, 0, s.x, 92), Color.WHITE, 0); Ui.text(self, "CLUB", Rect2(48, 14, 160, 64), 52, Ui.NAVY, "Bold"); var x := 210.0
	for k in ["SQUAD", "DESIGN", "MARKET", "SCOUT", "STORE"]:
		var w := Ui.font("Bold").get_string_size(k, HORIZONTAL_ALIGNMENT_LEFT, -1, 33).x + 44.0; var p := Ui.box(self, Rect2(x, 0, w, 92), Color(0, 0, 0, 0), 0); Ui.text(p, k, Rect2(0, 18, w, 60), 33, Ui.NAVY if k == tab else Color(0.48, 0.53, 0.60), "Bold", HORIZONTAL_ALIGNMENT_CENTER); if k == tab: Ui.box(p, Rect2(20, 84, w - 40, 8), Ui.GREEN, 0)
		_hit(k, p, func(): tab = k; chosen = -1; told = ""; open("club")); x += w
	var q := Ui.box(self, Rect2(s.x - 218, 22, 170, 48), Ui.NAVY, 3); _star(q, Vector2(30, 24), 13.0); Ui.text(q, "%d" % main.league.stars, Rect2(52, 0, 106, 48), 30, Color.WHITE, "Bold")
	if tab == "DESIGN": studio.page(s)
	elif tab == "STORE": _store(s, c)
	else:
		var men := c.squad.duplicate() if tab == "SQUAD" else c.market() if tab == "MARKET" else c.found.filter(func(k): return k not in c.squad); if tab == "SQUAD": men.sort_custom(func(a, b): return [Club.spot(a), int(a not in c.plays), a] < [Club.spot(b), int(b not in c.plays), b])
		if chosen not in men: chosen = -1 if men.is_empty() else men[0]
		var wide := s.x * 0.62 - 48.0; var cols := 6 if tab == "MARKET" and men.size() > 8 else 4; var g := 10.0; var each := (wide - g * (cols - 1)) / cols; var high := minf((s.y - 92.0 - 118.0 - g) / 2.0, 250.0); var top := 112.0
		if tab == "SCOUT": top = 292.0; high = 240.0; _scout(s, c, wide)
		for i in men.size():
			if i >= cols * (1 if tab == "SCOUT" else 2): break
			_card(men[i], Rect2(48 + (each + g) * (i % cols), top + (high + g) * (i / cols), each, high), c)
		if tab == "SQUAD": for i in range(men.size(), Club.MOST): var e := Ui.box(self, Rect2(48 + (each + g) * (i % 4), top + (high + g) * (i / 4), each, high), Color(Ui.NAVY, 0.07), 3); Ui.text(e, "FREE PLACE", Rect2(0, 0, each, high), 24, Color(Ui.NAVY, 0.35), "Bold", HORIZONTAL_ALIGNMENT_CENTER)
		if men.is_empty() and tab == "SCOUT": Ui.text(self, "Whom he finds stands here, and on the market for less.", Rect2(48, 292, wide, 60), 26, Ui.SOFT, "Medium")
		if chosen >= 0: _man(chosen, Rect2(s.x * 0.62 + 18, 112, s.x * 0.38 - 66, s.y - 210), c)
	if told: Ui.text(self, told, Rect2(240, s.y - 84, s.x - 600, 56), 30, Ui.NAVY, "Bold")
	_back_key(s, "home")
func _card(k: int, r: Rect2, c: Club) -> void:
	var p := Ui.box(self, r, Color.WHITE, 3); p.clip_contents = true; var foot := 62.0; var paint := Club.bright(c.shirt()); var h := r.size.y - foot; Ui.shade(p, Rect2(0, 0, r.size.x, h), paint.darkened(0.2), paint.darkened(0.6)); var high := maxf(h * 1.12, r.size.x * 0.98); var hold := Control.new(); hold.clip_contents = true; hold.size = Vector2(r.size.x, h); hold.mouse_filter = MOUSE_FILTER_IGNORE; p.add_child(hold); Ui.portrait(hold, k, Vector2(r.size.x / 2.0 - high * 0.444, 4), high, c.look())
	Ui.text(p, Club.called(k), Rect2(10, h + 2, r.size.x - 14, 34), 26, Ui.NAVY, "Bold"); Ui.text(p, Club.SPOTS[Club.spot(k)], Rect2(10, h + 32, r.size.x - 60, 26), 18, Ui.SOFT, "SemiBold"); Ui.text(p, str(main.club.worth(k)), Rect2(8, 4, 50, 38), 32, Color.WHITE, "Bold")
	if k in c.plays: Ui.box(p, Rect2(r.size.x - 74, 8, 66, 26), Ui.GREEN, 2); Ui.text(p, "PLAYS", Rect2(r.size.x - 74, 8, 66, 26), 18, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER)
	elif k not in c.squad: _star(p, Vector2(r.size.x - 48, h + 45), 9.0); Ui.text(p, str(c.price(k)), Rect2(r.size.x - 36, h + 32, 34, 26), 22, Ui.NAVY, "Bold")
	if k == chosen: var b := Panel.new(); var st := Ui.style(Color(0, 0, 0, 0), 3); st.set_border_width_all(6); st.border_color = Ui.GREEN; b.add_theme_stylebox_override("panel", st); b.size = r.size; b.mouse_filter = MOUSE_FILTER_IGNORE; p.add_child(b)
	_hit("man %d" % k, p, func(): chosen = k; told = ""; open("club"))
## Everything about one man, beside the one who plays there now.
func _man(k: int, r: Rect2, c: Club) -> void:
	var p := Ui.box(self, r, Ui.NAVY, 3); Ui.text(p, Club.called(k), Rect2(24, 10, r.size.x - 130, 60), 46, Color.WHITE, "Bold"); Ui.text(p, Club.SPOTS[Club.spot(k)], Rect2(24, 62, 300, 32), 23, Ui.DIM, "SemiBold"); Ui.text(p, str(main.club.worth(k)), Rect2(r.size.x - 124, 14, 100, 76), 64, Ui.GOLD, "Bold", HORIZONTAL_ALIGNMENT_RIGHT); var now: int = c.plays[Club.spot(k)]; var y := 108.0; var names: Array = Club.TELLS[0 if Club.spot(k) == 0 else 1]
	for i in names.size():
		var v: int = main.club.can(k)[i]; var o: int = main.club.can(now)[i]; Ui.text(p, names[i], Rect2(24, y, 150, 40), 23, Color.WHITE); Ui.box(p, Rect2(166, y + 14, r.size.x - 320, 12), Color(1, 1, 1, 0.13), 0); Ui.box(p, Rect2(166, y + 14, (r.size.x - 320) * clampf((v - 50) / 50.0, 0.02, 1.0), 12), Ui.GREEN.lightened(0.15) if v >= 80 else Ui.GOLD, 0); if k in c.squad and v < 99: Ui.box(p, Rect2(166, y + 28, (r.size.x - 320) * c.way(k, i), 4), Ui.GOLD if c.up_(k, i) < c.room(k, i) else Color(1, 1, 1, 0.3), 0)
		Ui.text(p, str(v), Rect2(r.size.x - 142, y, 50, 40), 27, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_RIGHT)
		if k != now and v != o: Ui.text(p, "%+d" % (v - o), Rect2(r.size.x - 86, y, 62, 40), 24, Color(0.35, 0.90, 0.55) if v > o else Color(1.0, 0.45, 0.42), "Bold", HORIZONTAL_ALIGNMENT_RIGHT)
		y += 44.0
		if k == now and c.up_(k, i) > 0: Ui.text(p, "+%d" % c.up_(k, i), Rect2(r.size.x - 86, y - 44.0, 62, 40), 24, Color(0.35, 0.90, 0.55), "Bold", HORIZONTAL_ALIGNMENT_RIGHT)
	if k == now: Ui.text(p, "The thin line is the way to the next point: he learns what he does in matches." , Rect2(24, y + 2, r.size.x - 48, 30), 18, Ui.DIM, "Medium")
	if k != now: Ui.text(p, "Beside %s, who plays there now" % Club.called(now).capitalize(), Rect2(24, y + 2, r.size.x - 48, 30), 20, Ui.DIM, "Medium")
	var b := Vector2(r.position.x + 20, r.end.y - 82); var w := r.size.x - 40.0
	if k not in c.squad: _key("BUY", Rect2(b, Vector2(w, 64)), func(): told = c.buy(k); open("club"), true, "BUY FOR %d STARS" % c.price(k))
	elif k != now: _key("PLAY HIM", Rect2(b, Vector2(w * 0.5 - 5, 64)), func(): c.pick(k); told = "%s PLAYS" % Club.called(k); open("club"), true); var z := Ui.bar(self, Rect2(b + Vector2(w * 0.5 + 5, 0), Vector2(w * 0.5 - 5, 64)), Color(1, 1, 1, 0.14), Color(1, 1, 1, 0.14), 14.0, 14.0); Ui.text(z, "SELL FOR %d" % c.back_for(k), Rect2(Vector2.ZERO, z.size), 28, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER); _hit("SELL", z, func(): told = c.sell(k); open("club"))
	else: Ui.text(p, "HE IS IN THE TEAM", Rect2(24, r.size.y - 82, w, 64), 27, Color(0.35, 0.90, 0.55), "Bold")
func _scout(s: Vector2, c: Club, wide: float) -> void:
	var p := Ui.box(self, Rect2(48, 112, wide, 166), Ui.NAVY, 3); Ui.text(p, "THE SCOUT", Rect2(24, 8, 400, 52), 40, Color.WHITE, "Bold"); var l: League = main.league
	Ui.text(p, "He is on his way: back after your next league match." if c.away else c.news if c.news else "He looks for men nobody else has seen.", Rect2(24, 56, wide - 330, 34), 23, Ui.DIM, "Medium")
	if l.ended == "": var i := l.rival(); Ui.text(p, "NEXT RIVAL: %s   %d" % [l.name_of(i), League.skill(l.level(i))], Rect2(24, 100, wide - 330, 40), 25, Color.WHITE, "SemiBold")
	if not c.away and c.found.size() < Club.HIDDEN.size(): _key("SEND", Rect2(48 + wide - 290, 156, 262, 76), func(): told = c.send(); open("club"), true, "SEND  ·  %d" % Club.FEE); _star(self, Vector2(48 + wide - 62, 194), 14.0)
func _store(s: Vector2, c: Club) -> void:
	var w := s.x - 96.0; var g := 12.0; var i := 0; var n := Kit.COST.filter(func(v): return v > 0).size(); var each := (w - g * (n - 1)) / n; Ui.text(self, "SHIRT PATTERNS", Rect2(48, 100, 300, 34), 24, Ui.SOFT, "Bold"); var hue := c.look()
	for k in Kit.DESIGNS.size():
		if Kit.COST[k] == 0: continue
		var p := Ui.box(self, Rect2(48 + (each + g) * i, 138, each, 290), Color.WHITE, 3); p.clip_contents = true; Ui.shade(p, Rect2(0, 0, each, 228), Color(0.80, 0.84, 0.89), Color(0.52, 0.58, 0.67)); var hold := Control.new(); hold.clip_contents = true; hold.size = Vector2(each, 228); hold.mouse_filter = MOUSE_FILTER_IGNORE; p.add_child(hold); var o := hue.duplicate(); o.design = k; Ui.portrait(hold, c.plays[3], Vector2(each / 2.0 - 250 * 0.455, 4), 250, o)
		_ware(p, Kit.DESIGNS[k], 228.0, k in c.cuts, k == c.design.design, Kit.COST[k]); _hit("cut " + Kit.DESIGNS[k], p, func(): told = c.cut(k); open("club")); i += 1
	i = 0; n = Club.BOOTS.size(); each = (w - g * (n - 1)) / n; Ui.text(self, "BOOTS", Rect2(48, 440, 300, 34), 24, Ui.SOFT, "Bold")
	for k: String in Club.BOOTS:
		var p := Ui.box(self, Rect2(48 + (each + g) * i, 478, each, 126), Color.WHITE, 3); if k != "OWN": Ui.box(p, Rect2(0, 0, each, 62), Club.bright(Club.BOOTS[k][0]), 0)
		else: for q in 3: Ui.box(p, Rect2(each * q / 3.0, 0, each / 3.0 + 1, 62), Club.bright([Color(0.7, 0.7, 0.68), Color(0.04, 0.04, 0.045), Color(0.75, 0.25, 0.04)][q]), 0)
		_ware(p, "EACH HIS OWN" if k == "OWN" else k, 62.0, k in c.boots, k == c.boot, Club.BOOTS[k][1]); _hit("boots " + k, p, func(): told = c.shoe(k); open("club")); i += 1
func _ware(p: Control, k: String, y: float, own: bool, on: bool, cost: int) -> void:
	Ui.text(p, k, Rect2(14, y, p.size.x - 16, 34), 27 if p.size.x > 150 else 17, Ui.NAVY, "Bold"); Ui.text(p, "WORN" if on else "YOURS" if own else "%d STARS" % cost, Rect2(14, y + 31, p.size.x - 20, 26), 20, Ui.GREEN if on else Ui.SOFT, "Bold")
	if on: Ui.box(p, Rect2(0, y, 6, 64), Ui.GREEN, 0)

# --- the league's table
func _league(s: Vector2) -> void:
	var l: League = main.league; _ground(s, l.ground_(), 0.45); _tag(League.DIVISIONS[l.division], "SEASON %d" % l.season); _stars(s)
	var w := (s.x - 110.0) * 0.61; var p := Ui.box(self, Rect2(48, 104, w, 490), Color(Ui.NAVY, 0.95), 0); var cols := [w * 0.50, w * 0.58, w * 0.66, w * 0.74, w * 0.84, w * 0.95]; var row := func(y: float, c: Array, ink: Color, f: String) -> void:
		Ui.text(p, c[0], Rect2(20, y, 40, 62), 28, ink, f); Ui.text(p, c[1], Rect2(104 if y > 10 else 64, y, w * 0.4, 62), 30, ink, f); for i in 6: Ui.text(p, c[i + 2], Rect2(cols[i] - 70, y, 74, 62), 28, ink, f, HORIZONTAL_ALIGNMENT_RIGHT)
	row.call(4.0, ["", "TEAM", "P", "W", "D", "L", "+/-", "PTS"], Ui.DIM, "SemiBold"); var n := 0
	for i in l.order():
		var y := 66.0 + 70.0 * n; n += 1; var r: Array = l.rows[i]; if i == 0: Ui.bar(p, Rect2(0, y, w, 66), Ui.GOLD, Color(1.0, 0.68, 0.0))
		else: Ui.box(p, Rect2(0, y, w, 66), Color(1, 1, 1, 0.055), 0); Ui.box(p, Rect2(0, y, 7, 66), Club.bright(League.SHIRTS[i - 1][0]), 0)
		Emblem.put(p, main.club.emblem if i == 0 else Emblem.of(l.name_of(i), League.SHIRTS[i - 1][0]), Vector2(46, y + 7), 52.0)
		row.call(y + 2.0, [str(n), l.name_of(i), str(r[0] + r[1] + r[2]), str(r[0]), str(r[1]), str(r[2]), "%+d" % (r[3] - r[4]), str(l.points(i))], Ui.NAVY if i == 0 else Color.WHITE, "Bold" if i == 0 else "SemiBold")
	var x := 62.0 + w; var v := s.x - 48.0 - x; var c := Ui.box(self, Rect2(x, 104, v, 490), Color(Ui.NAVY, 0.95), 0); c.clip_contents = true; var y := 14.0
	for q in l.words(): Ui.text(c, q[0], Rect2(24, y, v - 40, q[1] + 12), q[1], Color.WHITE if q[2] else Ui.DIM, "Bold" if q[2] else "Medium"); y += q[1] + 12.0
	if l.ended == "": Emblem.put(c, Kit.side(l.foe()).emblem, Vector2(v - 150, 12), 130.0)
	if l.ended == "" and y < 330: var hold := Ui.shade(c, Rect2(0, 330, v, 160), Color(Ui.NAVY, 0.0), Club.bright(League.SHIRTS[l.rival() - 1][0]).darkened(0.35)); hold.clip_contents = true; for i in 4: Ui.portrait(hold, l.foe().faces[i], Vector2(v * i / 4.0 + v / 8.0 - 84, 4), 190, Kit.side(l.foe()))
	_key("BACK", Rect2(48, s.y - 84, 170, 56), func(): main.go_home()); _key("PLAY", Rect2(x, s.y - 104, v, 76), func(): l.go(), true, "NEXT MATCH" if l.ended == "" else "NEXT SEASON")

## The cups: four to choose from, or the tree of the one he is in.
func _cup(s: Vector2) -> void:
	var u: Cup = main.cup; _ground(s, u.ground_(), 0.45); _stars(s)
	if u.state == "":
		_tag("TOURNAMENT"); var g := 14.0; var each := (s.x - 96.0 - g * 3) / 4.0
		for i in 4:
			var free := u.open_(i); var p := Ui.box(self, Rect2(48 + (each + g) * i, 104, each, 490), Color(Ui.NAVY, 0.95), 0); p.clip_contents = true; Ui.picture(p, "wide_" + str(Place.COURTS[(i + 4) % Place.COURTS.size()]), Rect2(0, 0, each, 200)); Ui.shade(p, Rect2(0, 60, each, 140), Color(Ui.NAVY, 0.0), Color(Ui.NAVY, 0.95))
			Ui.text(p, Cup.CUPS[i][0], Rect2(22, 190, each - 30, 50), 36, Color.WHITE if free else Ui.DIM, "Bold"); Ui.text(p, "Eight teams, one winner", Rect2(22, 238, each - 30, 32), 22, Ui.DIM, "Medium"); Ui.text(p, "Their skill  %d to %d" % [League.skill(Cup.CUPS[i][1]), League.skill(minf(Cup.CUPS[i][1] + 0.24, 2.0))], Rect2(22, 280, each - 30, 34), 25, Color.WHITE, "SemiBold")
			Ui.text(p, "%d, then %d, then %d for the final" % (Cup.WINS + [Cup.CUPS[i][2]]), Rect2(52, 318, each - 60, 34), 22, Color.WHITE, "SemiBold"); _star(p, Vector2(34, 335), 11.0); if u.won[i]: Ui.text(p, "WON %d TIME%s" % [u.won[i], "" if u.won[i] == 1 else "S"], Rect2(22, 358, each - 30, 34), 25, Color(0.35, 0.90, 0.55), "Bold")
			if free: _key("ENTER %d" % (i + 1), Rect2(48 + (each + g) * i + 20, 512, each - 40, 66), func(): u.enter(i); open("cup"), true, "ENTER")
			else: Ui.text(p, "First win the %s" % str(Cup.CUPS[i - 1][0]).capitalize(), Rect2(22, 418, each - 40, 50), 23, Ui.DIM, "Medium")
		_key("BACK", Rect2(48, s.y - 84, 170, 56), func(): main.go_home()); return
	_tag(u.title(), u.when_() if u.state == "on" else "WON" if u.state == "won" else "OUT"); var w := (s.x - 110.0) * 0.66; var each := (w - 60.0) / 3.0
	for n in 3:
		var many: int = [4, 2, 1][n]; var x := 48.0 + (each + 30.0) * n; var mid := 490.0 / many; Ui.text(self, Cup.STAGES[n], Rect2(x, 84, each, 26), 20, Color.WHITE, "SemiBold")
		for i in many:
			var y := 112.0 + mid * (i + 0.5) - 54.0; var t: Array = u.ties[n][i] if n < u.ties.size() else []
			if n < 2:
				Ui.box(self, Rect2(x + each, y + 53, 15, 3), Color(1, 1, 1, 0.55), 0)
				if i % 2 == 0: Ui.box(self, Rect2(x + each + 14, y + 53, 3, mid + 3), Color(1, 1, 1, 0.55), 0); Ui.box(self, Rect2(x + each + 14, y + 53 + mid / 2.0, 16, 3), Color(1, 1, 1, 0.55), 0)
			for k in 2:
				var me: bool = t != [] and t[k] == 0; var done: bool = t != [] and t[2] >= 0; var lost: bool = done and Cup._through(t) != t[k]; var p := Ui.box(self, Rect2(x, y + 55 * k, each, 52), Ui.GOLD if me and not lost else Color(Ui.NAVY, 0.70 if lost else 0.95), 0); if t == []: continue
				var ink := Ui.NAVY if me and not lost else Ui.DIM if lost else Color.WHITE; Emblem.put(p, main.club.emblem if t[k] == 0 else Emblem.of(u.name_of(t[k]), u.colours(t[k])[0]), Vector2(8, 5), 42.0)
				Ui.text(p, u.name_of(t[k]), Rect2(58, 0, each - 100, 52), 25, ink, "Bold"); if done: Ui.text(p, str(t[2 + k]), Rect2(each - 52, 0, 40, 52), 30, ink, "Bold", HORIZONTAL_ALIGNMENT_RIGHT)
	var a := 62.0 + w; var v := s.x - 48.0 - a; var c := Ui.box(self, Rect2(a, 104, v, 490), Color(Ui.NAVY, 0.95), 0); c.clip_contents = true; var y := 14.0; var words := []
	if u.said: var q := u.said.split("\n"); words += [[q[0], 34, true], [q[1], 23, false], [q[2], 28, true], ["", 6, false]] if q[2] != "+0 STARS" else [[q[0], 34, true], [q[1], 23, false], ["", 6, false]]
	if u.state == "on": words += [["NEXT: " + u.when_(), 22, false], [u.name_of(u.rival()), 38, true], ["Skill %d, at the %s" % [League.skill(u.level(u.rival())), str(Place.LIST[u.ground_()].name).to_lower()], 23, false], ["Lose, and you are out.", 23, false]]
	elif u.state == "out": words += [["%s won it." % u.name_of(Cup._through(u.ties[2][0])).capitalize(), 24, false], ["Enter again whenever you like.", 23, false]]
	else: words += [["%s is open to you now." % str(Cup.CUPS[u.cup + 1][0]).capitalize() if u.cup < 3 else "Nobody in the land is better.", 24, false]]
	for q in words: Ui.text(c, q[0], Rect2(24, y, v - 40, q[1] + 12), q[1], Color.WHITE if q[2] else Ui.DIM, "Bold" if q[2] else "Medium"); y += q[1] + 12.0
	if y < 330:
		var shirt: Color = u.colours(u.rival())[0] if u.state == "on" else main.club.shirt(); var hold := Ui.shade(c, Rect2(0, 330, v, 160), Color(Ui.NAVY, 0.0), Club.bright(shirt).darkened(0.35)); hold.clip_contents = true
		for i in 4: Ui.portrait(hold, u.foe().faces[i] if u.state == "on" else main.club.plays[i], Vector2(v * i / 4.0 + v / 8.0 - 84, 4), 190, Kit.side(u.foe()) if u.state == "on" else main.club.look())
	if u.state == "on": Emblem.put(c, Kit.side(u.foe()).emblem, Vector2(v - 118, 12), 100.0)
	_key("BACK", Rect2(48, s.y - 84, 170, 56), func(): main.go_home())
	_key("PLAY", Rect2(a, s.y - 104, v, 76), _tie, true, "NEXT MATCH" if u.state == "on" else "ALL CUPS")
func _tie() -> void:
	if main.cup.state == "on": contest = main.cup; open("match")
	else: main.cup.leave(); open("cup")

## The career: first he is made, then his page.
var _new := {"name": 0, "face": 4, "place": 2}
var _sure := false
func _career(s: Vector2) -> void:
	var u: Career = main.career; _ground(s, u.ground_() if u.on else "estate", 0.5); _stars(s)
	if not u.on: _made(s); return
	var shirt := u.shirt(); var paint := Club.bright(shirt); _tag("CAREER", "SEASON %d" % u.season); var p := Ui.shade(self, Rect2(48, 104, 400, 490), paint.darkened(0.2), Ui.NAVY); p.clip_contents = true; Ui.portrait(p, u.face, Vector2(200 - 340 * 0.444, 8), 340, u.kit()); Emblem.put(p, u.kit().emblem, Vector2(12, 12), 92.0)
	Ui.shade(p, Rect2(0, 170, 400, 60), Color(Ui.NAVY, 0.0), Ui.NAVY); Ui.box(p, Rect2(0, 230, 400, 260), Ui.NAVY, 0); Ui.text(p, u.name_, Rect2(20, 222, 280, 52), 42, Color.WHITE, "Bold"); Ui.text(p, str(u.skill()), Rect2(290, 214, 92, 64), 56, Ui.GOLD, "Bold", HORIZONTAL_ALIGNMENT_RIGHT); Ui.text(p, "%s   ·   %s" % [Career.PLACES[u.place], u.name_of(0)], Rect2(20, 268, 360, 30), 21, Ui.DIM)
	for i in u.can.size():
		var y := 302.0 + 36.0 * i; var v: float = u.can[i]; Ui.text(p, Club.TELLS[0 if u.place == 0 else 1][i], Rect2(20, y, 130, 34), 21, Color.WHITE); Ui.box(p, Rect2(150, y + 11, 170, 10), Color(1, 1, 1, 0.13), 0); Ui.box(p, Rect2(150, y + 11, 170 * clampf((v - 50) / 50.0, 0.02, 1.0), 10), Ui.GREEN.lightened(0.15) if v >= 80 else Ui.GOLD, 0); Ui.box(p, Rect2(150, y + 23, 170 * fmod(v + 0.0001, 1.0), 3), Ui.GOLD, 0); Ui.text(p, str(int(v + 0.0001)), Rect2(322, y, 60, 34), 25, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_RIGHT)
	var x := 462.0; var w := (s.x - 48.0 - x - 14.0) * 0.52; var c := Ui.box(self, Rect2(x, 104, w, 490), Color(Ui.NAVY, 0.95), 0); c.clip_contents = true; var y := 14.0; var words := []; var q := u.said.split("\n")
	for n in q.size(): words.append([q[n], [28, 23, 24][mini(n, 2)], n != 1])
	if not u.ended: words += [["", 4, false], ["NEXT:  " + u.when_(), 21, false], [u.name_of(u.rival()), 38, true], ["Skill %d, at the %s" % [League.skill(u.level(u.rival())), str(Place.LIST[u.ground_()].name).to_lower()], 23, false], ["", 4, false], ["THE COACH ASKS", 21, false], [u.asks() + ".", 27, true]]
	else: words += [["", 4, false], ["SEASON OVER", 21, false], ["%s finished %s" % [u.name_of(0).capitalize(), ["1st", "2nd", "3rd", "4th", "5th", "6th"][u.order().find(0)]], 32, true], ["%d goals, %d set up, mean mark %.1f%s" % [u.now.goals, u.now.assists, u.mean(u.now), ". Player of the season!" if u.mean(u.now) >= 8.0 else ""], 23, false], ["", 4, false], ["THEY WANT YOU" if u.kept() else "YOUR CLUB LETS YOU GO. THESE WANT YOU", 21, false]]
	for l in words: Ui.text(c, l[0], Rect2(24, y, w - 40, l[1] + 11), l[1], Color.WHITE if l[2] else Ui.DIM, "Bold" if l[2] else "Medium"); y += l[1] + 11.0
	var z := x + w + 14.0; var v_ := s.x - 48.0 - z
	if u.ended:
		for n in u.offers.size(): var o: Array = u.offers[n]; _bar("SIGN %d" % (n + 1), Rect2(x + 16, 104 + y + 4 + 78 * n, w - 32, 72), "%s, %d star%s a match" % [str(League.DIVISIONS[o[0]]).capitalize(), Career.PAY[o[0]], "" if Career.PAY[o[0]] == 1 else "s"], func(): u.sign_(n); open("career"), o[0] > u.division); var lab: Label = (hits["SIGN %d" % (n + 1)][0] as Control).get_child(0); lab.text = League.TEAMS[o[0]][o[1]]
	else:
		Ui.text(c, "HIS TRUST IN YOU", Rect2(24, 404, w - 40, 28), 21, Ui.DIM, "Medium"); Ui.box(c, Rect2(24, 438, w - 48, 16), Color(1, 1, 1, 0.13), 0); Ui.box(c, Rect2(24, 438, (w - 48) * u.trust / 100.0, 16), Ui.GREEN.lightened(0.15) if u.starts() else Ui.RED, 0); Ui.box(c, Rect2(24 + (w - 48) * Career.BENCH / 100.0, 432, 3, 28), Color.WHITE, 0); Ui.text(c, "You start." if u.starts() else "You are on the bench: you come on at half time.", Rect2(24, 456, w - 40, 30), 21, Color.WHITE, "Medium")
	var t := Ui.box(self, Rect2(z, 104, v_, 490), Color(Ui.NAVY, 0.95), 0); Ui.text(t, u.title(), Rect2(18, 6, v_ * 0.6, 40), 25, Ui.DIM, "Bold"); Ui.text(t, "P", Rect2(v_ - 190, 6, 40, 40), 22, Ui.DIM, "SemiBold", HORIZONTAL_ALIGNMENT_RIGHT); Ui.text(t, "+/-", Rect2(v_ - 140, 6, 56, 40), 22, Ui.DIM, "SemiBold", HORIZONTAL_ALIGNMENT_RIGHT); Ui.text(t, "PTS", Rect2(v_ - 74, 6, 56, 40), 22, Ui.DIM, "SemiBold", HORIZONTAL_ALIGNMENT_RIGHT); var k := 0
	for i in u.order():
		var r: Array = u.rows[i]; var b := Ui.box(t, Rect2(0, 48 + 46 * k, v_, 43), Ui.GOLD if i == 0 else Color(1, 1, 1, 0.055), 0); k += 1; var ink := Ui.NAVY if i == 0 else Color.WHITE; if i: Ui.box(b, Rect2(0, 0, 6, 43), Club.bright(u.colours(i)[0]), 0)
		Ui.text(b, "%d   %s" % [k, u.name_of(i)], Rect2(18, 0, v_ - 200, 43), 24, ink, "Bold"); Ui.text(b, str(r[0] + r[1] + r[2]), Rect2(v_ - 190, 0, 40, 43), 24, ink, "SemiBold", HORIZONTAL_ALIGNMENT_RIGHT); Ui.text(b, "%+d" % (r[3] - r[4]), Rect2(v_ - 140, 0, 56, 43), 24, ink, "SemiBold", HORIZONTAL_ALIGNMENT_RIGHT); Ui.text(b, str(u.points(i)), Rect2(v_ - 74, 0, 56, 43), 24, ink, "Bold", HORIZONTAL_ALIGNMENT_RIGHT)
	Ui.text(t, "CAREER", Rect2(18, 330, 200, 32), 21, Ui.DIM, "Bold"); k = 0
	for f in [["MATCHES", u.all.matches], ["GOALS", u.all.goals], ["SET UP", u.all.assists], ["MARK", "%.1f" % u.mean(u.all)], ["TITLES", u.all.titles], ["AWARDS", u.all.awards]]: var e := v_ / 6.0; Ui.text(t, str(f[1]), Rect2(e * k, 362, e, 50), 36, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER); Ui.text(t, f[0], Rect2(e * k, 408, e, 26), 17, Ui.DIM, "SemiBold", HORIZONTAL_ALIGNMENT_CENTER); k += 1
	if u.past: var a: Array = u.past[-1]; Ui.text(t, "Season %d: %s, %s, %d goals" % [a[0], str(a[1]).capitalize(), ["1st", "2nd", "3rd", "4th", "5th", "6th"][a[2] - 1], a[3]], Rect2(18, 442, v_ - 30, 34), 21, Ui.DIM, "Medium")
	_key("BACK", Rect2(48, s.y - 84, 170, 56), func(): _sure = false; main.go_home()); _key("NEW CAREER", Rect2(232, s.y - 84, 216, 56), _again, false, "REALLY?" if _sure else "NEW CAREER")
	if not u.ended: _key("PLAY", Rect2(z, s.y - 104, v_, 76), func(): contest = u; open("match"), true, "NEXT MATCH")
	elif u.kept(): _key("PLAY", Rect2(z, s.y - 104, v_, 76), func(): u.sign_(-1); open("career"), true, "STAY")
func _again() -> void: # touched twice: he begins anew
	if (hits["NEW CAREER"][0] as Control).get_child(0).text == "REALLY?": main.career.quit(); open("career")
	else: _sure = true; open("career")
func _made(s: Vector2) -> void:
	_tag("NEW CAREER"); var p := Ui.shade(self, Rect2(48, 104, 400, 490), Club.bright(Club.KITS.BLUE[0]).darkened(0.1), Ui.NAVY); p.clip_contents = true; Ui.portrait(p, _new.face, Vector2(200 - 430 * 0.444, 14), 430, Club.KITS.BLUE[0]); Ui.box(p, Rect2(0, 400, 400, 90), Ui.NAVY, 0); Ui.text(p, Career.CALLED[_new.name], Rect2(20, 402, 360, 54), 44, Color.WHITE, "Bold"); Ui.text(p, Career.PLACES[_new.place], Rect2(20, 452, 360, 30), 22, Ui.DIM)
	var x := 470.0; var w := s.x - 48.0 - x; var g := 8.0; var each := (w - g * 6) / 7.0; Ui.text(self, "HIS FACE", Rect2(x, 92, 300, 28), 20, Ui.DIM, "SemiBold")
	for i in Career.FACES.size():
		var k: int = Career.FACES[i]; var q := Ui.shade(self, Rect2(x + (each + g) * (i % 7), 124 + 140 * (i / 7), each, 132), Color(0.35, 0.42, 0.55), Ui.NAVY); q.clip_contents = true; Ui.portrait(q, k, Vector2(each / 2.0 - 170 * 0.444, 2), 170, Club.KITS.BLUE[0]); if k == _new.face: Ui.box(q, Rect2(0, 122, each, 10), Ui.GOLD, 0)
		_hit("face %d" % k, q, func(): _new.face = k; open("career"))
	_pick("WHERE HE PLAYS", Career.PLACES, _new.place, Rect2(x, 412, w * 0.55, 88), func(i): _new.place = i; open("career")); var n: int = Career.CALLED.size()
	Ui.text(self, "HIS NAME", Rect2(x + w * 0.57, 412, 200, 28), 20, Ui.DIM, "SemiBold"); _key("NEXT NAME", Rect2(x + w * 0.57, 443, w * 0.43, 57), func(): _new.name = (_new.name + 1) % n; open("career"), false, "%s     NEXT >" % Career.CALLED[_new.name]); Ui.text(self, "He begins at a small street club. Play well, and better ones will want him.", Rect2(x, 516, w, 40), 25, Color.WHITE, "Medium")
	_key("BACK", Rect2(48, s.y - 84, 170, 56), func(): main.go_home()); _key("BEGIN", Rect2(s.x - 448, s.y - 104, 400, 76), func(): main.career.begin(Career.CALLED[_new.name], _new.face, _new.place); open("career"), true)

# --- the manager
var _office := "TEAM"
var _who := -1 ## the man he has touched
var _told := ""
var _boss := {"name": 0, "club": 0}
func _table(u: Season, t: Control, w: float, each := 46.0) -> void:
	Ui.text(t, u.title(), Rect2(18, 6, w * 0.6, 40), 25, Ui.DIM, "Bold"); var k := 0
	for q in [["P", 190.0, 40.0], ["+/-", 140.0, 56.0], ["PTS", 74.0, 56.0]]: Ui.text(t, q[0], Rect2(w - q[1], 6, q[2], 40), 22, Ui.DIM, "SemiBold", HORIZONTAL_ALIGNMENT_RIGHT)
	for i in u.order():
		var r: Array = u.rows[i]; var b := Ui.box(t, Rect2(0, 48 + each * k, w, each - 3), Ui.GOLD if i == 0 else Color(1, 1, 1, 0.055), 0); k += 1; var ink := Ui.NAVY if i == 0 else Color.WHITE; if i: Ui.box(b, Rect2(0, 0, 6, each - 3), Club.bright(u.colours(i)[0]), 0)
		Ui.text(b, "%d   %s" % [k, u.name_of(i)], Rect2(18, 0, w - 200, each - 3), 24, ink, "Bold")
		for q in [[str(r[0] + r[1] + r[2]), 190.0, 40.0], ["%+d" % (r[3] - r[4]), 140.0, 56.0], [str(u.points(i)), 74.0, 56.0]]: Ui.text(b, q[0], Rect2(w - q[1], 0, q[2], each - 3), 24, ink, "Bold", HORIZONTAL_ALIGNMENT_RIGHT)
func _coins(s: Vector2) -> void: var p := Ui.bar(self, Rect2(s.x - 268, 32, 220, 46), Ui.NAVY, Ui.NAVY); Ui.text(p, "%d COINS" % main.manager.money, Rect2(0, 0, 204, 46), 28, Ui.GOLD, "Bold", HORIZONTAL_ALIGNMENT_RIGHT)
## One man in a row of cards: his picture, his place, how good, how fresh.
func _mate(k: String, q: Dictionary, r: Rect2, kit, foot: String, on: bool, do: Callable) -> void:
	var p := Ui.shade(self, r, Color.WHITE if on else Color(0.33, 0.40, 0.53), Ui.GOLD if on else Ui.NAVY); p.clip_contents = true; var high := r.size.y * 0.86; Ui.portrait(p, q.face, Vector2(r.size.x / 2.0 - high * 0.444 + 14, 4), high, kit); Ui.text(p, str(Manager.worth(q)), Rect2(8, 2, 60, 40), 34, Ui.NAVY if on else Ui.GOLD, "Bold"); Ui.text(p, str(Manager.SPOTS[q.spot]).left(3), Rect2(9, 38, 60, 24), 18, Ui.NAVY if on else Color.WHITE, "SemiBold")
	Ui.box(p, Rect2(0, r.size.y - 54, r.size.x, 54), Ui.NAVY, 0); Ui.text(p, q.name, Rect2(8, r.size.y - 54, r.size.x - 12, 28), 21, Color.WHITE, "Bold"); Ui.text(p, foot, Rect2(8, r.size.y - 29, r.size.x - 12, 22), 17, Ui.DIM, "Medium")
	Ui.box(p, Rect2(0, r.size.y - 5, r.size.x, 5), Color(1, 1, 1, 0.14), 0); Ui.box(p, Rect2(0, r.size.y - 5, r.size.x * q.fresh, 5), Ui.GREEN.lightened(0.1) if q.fresh > 0.6 else Ui.GOLD if q.fresh > 0.35 else Ui.RED, 0); _hit(k, p, do)
func _touched(f: int, on: String) -> void: # two touches change two men; one in the team and one on the bench, or two in the team
	var u: Manager = main.manager; _told = ""
	if _who < 0 or _who == f: _who = -1 if _who == f else f
	else:
		var a := u.plays.find(_who); var b := u.plays.find(f)
		if a < 0 and b < 0: _who = f
		else: _told = u.put(f, a) if a >= 0 else u.put(_who, b); _who = -1; main.league.store()
	open(on)
func _four_and_bench(s: Vector2, y: float, high: float, on: String) -> void:
	var u: Manager = main.manager; var rest := u.squad.filter(func(q): return q.face not in u.plays); rest.sort_custom(func(a, b): return a.spot < b.spot); var n := maxi(rest.size(), 4); var x := 48.0; var w := (s.x - 96.0 - 34.0 - 8.0 * (4 + n)) / (4 + n)
	Ui.text(self, "THEY START", Rect2(x, y - 30, 300, 28), 21, Color.WHITE, "Bold"); Ui.text(self, "THE BENCH", Rect2(x + (w + 8) * 4 + 34, y - 30, 300, 28), 21, Ui.DIM, "Bold")
	for i in 4: var q := u.of(u.plays[i]); _mate("man %d" % q.face, q, Rect2(x + (w + 8) * i, y, w, high), u.kit(), str(Manager.SPOTS[i]).capitalize() + ("" if q.spot == i else "  !"), _who == q.face, _touched.bind(q.face, on))
	for i in rest.size(): _mate("man %d" % rest[i].face, rest[i], Rect2(x + 34 + (w + 8) * (4 + i), y, w, high), u.kit(), "%d years" % rest[i].age, _who == rest[i].face, _touched.bind(rest[i].face, on))
func _manager(s: Vector2) -> void:
	var u: Manager = main.manager; _ground(s, u.ground_() if u.on else "roof", 0.55)
	if not u.on: _hired(s); return
	_tag("MANAGER", "SEASON %d" % u.season); _coins(s); Emblem.put(self, u.kit().emblem, Vector2(48, 92), 76.0, u.own()); Ui.text(self, u.own(), Rect2(136, 90, 420, 46), 40, Color.WHITE, "Bold"); Ui.text(self, "%s   ·   skill %d" % [u.name_, u.team_skill()], Rect2(136, 132, 420, 30), 22, Ui.DIM, "Medium")
	var x := 560.0; var w := (s.x - 48.0 - x) / 3.0; var i := 0
	for k in ["TEAM", "MARKET", "TABLE"]: var p := Ui.box(self, Rect2(x + w * i, 100, w - 6, 58), Color.WHITE if _office == k else Color(Ui.NAVY, 0.9), 2); Ui.text(p, k, Rect2(0, 0, w - 6, 58), 29, Ui.NAVY if _office == k else Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER); _hit(k, p, func(): _office = k; _who = -1; _told = ""; open("manager")); i += 1
	match _office:
		"TEAM":
			_four_and_bench(s, 210, 218, "manager"); var v := (s.x - 96.0) / 4.0; var say: String = _told if _told else "Touch two men to change them over." if _who < 0 else "%s: %s" % [u.of(_who).name, _things(u.of(_who))]; Ui.text(self, say, Rect2(48, 434, s.x - 96, 32), 23, Ui.GOLD if _told else Color.WHITE, "Medium"); i = 0
			for q in [["style", "HOW WE PLAY"], ["press", "WITHOUT THE BALL"], ["ball", "PASSING"]]: _pick(q[1], Manager.ORDERS[q[0]], u.plan[q[0]], Rect2(48 + v * i, 474, v - 14, 82), func(n): u.plan[q[0]] = n; main.league.store(); open("manager")); i += 1
			Ui.text(self, "TRAINING THIS WEEK", Rect2(48 + v * 3, 474, v, 28), 20, Ui.DIM, "SemiBold"); var p := Ui.box(self, Rect2(48 + v * 3, 505, v, 51), Color(Ui.NAVY, 0.9), 2); Ui.text(p, "%s     NEXT >" % Manager.WORK[u.work], Rect2(Vector2.ZERO, p.size), 24, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER); _hit("WORK", p, func(): u.work = (u.work + 1) % 4; main.league.store(); open("manager"))
		"MARKET": _deals(s, u)
		"TABLE":
			var wide := (s.x - 96.0 - 14.0) / 2.0; var t := Ui.box(self, Rect2(48, 180, wide, 376), Color(Ui.NAVY, 0.95), 0); _table(u, t, wide, 52.0); var c := Ui.box(self, Rect2(62 + wide, 180, wide, 376), Color(Ui.NAVY, 0.95), 0); Ui.text(c, "THE BOARD", Rect2(20, 6, 300, 40), 25, Ui.DIM, "Bold"); Ui.text(c, "Wants %s or better. You are %s." % [Manager.TH[u.wants - 1], Manager.TH[u.order().find(0)]], Rect2(20, 46, wide - 40, 36), 27, Color.WHITE, "Bold")
			Ui.text(c, "ITS TRUST IN YOU", Rect2(20, 92, 300, 28), 20, Ui.DIM); Ui.box(c, Rect2(20, 124, wide - 40, 14), Color(1, 1, 1, 0.13), 0); Ui.box(c, Rect2(20, 124, (wide - 40) * u.trust / 100.0, 14), Ui.GREEN.lightened(0.15) if u.trust > 40 else Ui.GOLD if u.trust > 15 else Ui.RED, 0); i = 0
			for q in [["MATCHES", u.all.matches], ["WON", u.all.won], ["TITLES", u.all.titles], ["BOUGHT", u.all.bought]]: var e := (wide - 40) / 4.0; Ui.text(c, str(q[1]), Rect2(20 + e * i, 150, e, 50), 38, Color.WHITE, "Bold"); Ui.text(c, q[0], Rect2(20 + e * i, 196, e, 26), 18, Ui.DIM); i += 1
			var best := u.squad.duplicate(); best.sort_custom(func(a, b): return a.goals > b.goals); Ui.text(c, "TOP SCORER", Rect2(20, 236, 300, 28), 20, Ui.DIM); Ui.text(c, "%s, %d goals in %d matches" % [best[0].name, best[0].goals, best[0].played] if best[0].goals else "Nobody yet", Rect2(20, 262, wide - 40, 34), 26, Color.WHITE, "Bold")
			if u.past: var a: Array = u.past[-1]; Ui.text(c, "Season %d: %s in the %s with %s" % [a[0], Manager.TH[a[3] - 1], str(League.DIVISIONS[a[2]]).capitalize(), str(a[1]).capitalize()], Rect2(20, 318, wide - 40, 34), 21, Ui.DIM, "Medium")
	_key("BACK", Rect2(48, s.y - 84, 170, 56), func(): _sure = false; _who = -1; main.go_home()); _key("NEW CLUB", Rect2(232, s.y - 84, 196, 56), _leave_club, false, "REALLY?" if _sure else "NEW CLUB")
	if u.ended: _key("SEASON", Rect2(s.x - 448, s.y - 104, 400, 76), open.bind("board"), true, "SEASON OVER"); Ui.text(self, u.said, Rect2(446, s.y - 92, s.x - 920, 56), 23, Color.WHITE, "Medium"); return
	_key("AT ONCE", Rect2(s.x - 668, s.y - 92, 206, 60), func(): u.lot(); _who = -1; open("manager"), false, "RESULT NOW"); _key("PLAY", Rect2(s.x - 448, s.y - 104, 400, 76), func(): _who = -1; contest = u; open("match"), true, "WATCH MATCH")
	var l := Ui.text(self, "%s\nNext: %s, skill %d" % [u.said, u.name_of(u.rival()), League.skill(u.level(u.rival()))], Rect2(446, s.y - 104, s.x - 1134, 80), 21, Color.WHITE, "Medium"); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
func _leave_club() -> void: # touched twice: he begins anew
	if _sure: main.manager.quit()
	_sure = not _sure; open("manager")
func _deal(f: int, ours: bool) -> void:
	_told = main.manager.sell(f) if ours else main.manager.buy(f)
	if _told == "": _who = -1
	open("manager")
func _things(q: Dictionary) -> String:
	var o := "%d years   " % q.age; var n: Array = Club.TELLS[0 if q.spot == 0 else 1]
	for i in n.size(): o += "  %s %d" % [str(n[i]).capitalize(), int(q.can[i])]
	return o + "   Fresh %d%%" % roundi(q.fresh * 100)
func _deals(s: Vector2, u: Manager) -> void:
	var w := (s.x - 96.0) / 2.0; Ui.text(self, "THEY ARE FOR SALE", Rect2(48, 176, 400, 28), 21, Color.WHITE, "Bold"); Ui.text(self, "YOUR MEN", Rect2(48 + w + 14, 176, 400, 28), 21, Ui.DIM, "Bold"); var n := maxi(u.market.size(), 4); var e := (w - 8.0 * n) / n; var i := 0
	for q in u.market: _mate("buy %d" % q.face, q, Rect2(48 + (e + 8) * i, 208, e, 200), Kit.club("MARKET", Color(0.3, 0.32, 0.36), Color(0.05, 0.05, 0.06)), "%d coins, %d years" % [Manager.price(q), q.age], _who == q.face, func(): _who = -1 if _who == q.face else q.face; _told = ""; open("manager")); i += 1
	var g := (w - 14.0 - 8.0 * 5) / 5.0; i = 0
	for q in u.squad: _mate("sell %d" % q.face, q, Rect2(62 + w + (g + 8) * (i % 5), 208 + 176 * (i / 5), g, 170), u.kit(), "%d coins" % u.back_for(q), _who == q.face, func(): _who = -1 if _who == q.face else q.face; _told = ""; open("manager")); i += 1
	var him := {}; var ours := false
	for q in u.market + u.squad: if q.face == _who: him = q; ours = q in u.squad
	if him:
		var c := Ui.box(self, Rect2(48, 418, w - 8, 138), Color(Ui.NAVY, 0.95), 0); Ui.text(c, him.name, Rect2(16, 4, 300, 40), 31, Color.WHITE, "Bold"); var t: Array = Club.TELLS[0 if him.spot == 0 else 1]; var v := (w - 30.0) / t.size()
		for k in t.size(): Ui.text(c, t[k], Rect2(16 + v * k, 52, v, 24), 17, Ui.DIM); Ui.text(c, str(int(him.can[k])), Rect2(16 + v * k, 70, v, 38), 31, Color.WHITE, "Bold")
		if _told: Ui.text(c, _told, Rect2(16, 106, w - 40, 28), 20, Ui.GOLD, "Bold")
		elif ours: Ui.text(c, "%d matches, %d goals" % [him.played, him.goals], Rect2(16, 106, w - 40, 28), 20, Ui.DIM, "Medium")
		_key("DEAL", Rect2(48 + w - 8 - 230, 423, 216, 44), _deal.bind(him.face, ours), true, ("SELL  %d" % u.back_for(him)) if ours else "BUY  %d" % Manager.price(him))
	else: Ui.text(self, "Touch a man to see what he can do. New men every week. Coins are earned by playing.", Rect2(48, 424, w, 34), 21, Color.WHITE, "Medium")
## The season is over: what the board says, and who else wants him.
func _board(s: Vector2) -> void:
	var u: Manager = main.manager; _ground(s, u.ground_(), 0.6); _tag("MANAGER", "SEASON %d IS OVER" % u.season); _coins(s); var at := u.order().find(0) + 1; var w := (s.x - 110.0) / 2.0; var c := Ui.box(self, Rect2(48, 104, w, 480), Color(Ui.NAVY, 0.95), 0); _table(u, c, w, 52.0); var x := 62.0 + w
	Ui.text(self, "%s finished %s" % [u.own().capitalize(), Manager.TH[at - 1]], Rect2(x, 104, w, 56), 44, Color.WHITE, "Bold"); Ui.text(self, ("The board lets you go." if u.gone else "The board got what it wanted." if at <= u.wants else "The board wanted %s." % Manager.TH[u.wants - 1]) + ("" if u.gone else ["  Your club goes down.", "", "  Your club goes up!"][u.move() + 1]), Rect2(x, 158, w, 40), 26, Ui.GOLD, "SemiBold")
	if u.offers: Ui.text(self, "THEY WANT YOU", Rect2(x, 222, w, 30), 21, Ui.DIM, "Bold")
	for n in u.offers.size(): var o: Array = u.offers[n]; var b := _bar("TAKE %d" % (n + 1), Rect2(x, 256 + 90 * n, w, 82), str(League.DIVISIONS[o[0]]).capitalize(), func(): u.sign_(n); _office = "TEAM"; open("manager")); (b.get_child(0) as Label).text = League.TEAMS[o[0]][o[1]]
	_key("BACK", Rect2(48, s.y - 84, 170, 56), open.bind("manager")); if not u.gone: _key("STAY", Rect2(s.x - 448, s.y - 104, 400, 76), func(): u.sign_(-1); _office = "TEAM"; open("manager"), true, "NEXT SEASON")
func _hired(s: Vector2) -> void: # which club, which name
	_tag("MANAGER"); Ui.text(self, "TAKE OVER A STREET CLUB", Rect2(48, 100, 800, 56), 44, Color.WHITE, "Bold"); Ui.text(self, "You choose the four, buy and sell, train, and give the orders from the line. The men play for you.", Rect2(48, 152, s.x - 96, 34), 24, Color.WHITE, "Medium"); var w := (s.x - 96.0 + 8.0) / 5.0
	for i in 5: var on: bool = _boss.club == i; var c: Color = League.SHIRTS[i][0]; var n: String = League.TEAMS[0][i]; var p := Ui.shade(self, Rect2(48 + w * i, 204, w - 8, 260), Color.WHITE if on else Club.bright(c).darkened(0.15), Ui.NAVY); Emblem.put(p, Kit.club(n, c, League.SHIRTS[i][1]).emblem, Vector2((w - 8) / 2.0 - 75, 18), 150.0, n); Ui.box(p, Rect2(0, 190, w - 8, 70), Ui.GOLD if on else Ui.NAVY, 0); Ui.text(p, n, Rect2(0, 190, w - 8, 70), 27, Ui.NAVY if on else Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER); _hit("club %d" % i, p, func(): _boss.club = i; open("manager"))
	_key("NEXT NAME", Rect2(48, 484, 520, 57), func(): _boss.name = (_boss.name + 1) % Manager.CALLED.size(); open("manager"), false, "%s     NEXT >" % Manager.CALLED[_boss.name]); _key("BACK", Rect2(48, s.y - 84, 170, 56), func(): main.go_home()); _key("BEGIN", Rect2(s.x - 448, s.y - 104, 400, 76), func(): main.manager.begin(Manager.CALLED[_boss.name], _boss.club); _office = "TEAM"; open("manager"), true)
## In the match: the play stands while he changes a man.
func _bench(s: Vector2) -> void:
	var f: Fives = main.fives; Ui.shade(self, Rect2(Vector2.ZERO, s), Color(Ui.NAVY, 0.6), Color(Ui.NAVY, 0.9)); _tag("SUBSTITUTION", "%s %d - %d %s" % [f.name_, f.sides[0].score, f.sides[1].score, f.rival.name]); _four_and_bench(s, 180, 300, "bench"); Ui.text(self, _told if _told else "Touch a man in the team and one on the bench. He comes on when a goalkeeper has the ball, or play stops." if _who < 0 else _things(main.manager.of(_who)), Rect2(48, 500, s.x - 96, 40), 26, Ui.GOLD if _told else Color.WHITE, "Medium"); _key("GO ON", Rect2(s.x - 448, s.y - 104, 400, 76), func(): _who = -1; _told = ""; close(); main.hud._orders(), true)

func _training(s: Vector2) -> void:
	_ground(s, "field", 0.35); _tag("TRAINING"); var w := s.x - 96.0; var g := 14.0; var each := (w - g * 3) / 4.0
	for i in 4:
		var p := Ui.shade(self, Rect2(48 + (each + g) * i, 120, each, 470), Color(Ui.NAVY, 0.25), Color(Ui.NAVY, 0.95)); p.clip_contents = true
		if i == 1: Ui.portrait(p, 18, Vector2(each / 2.0 - 178, 30), 400, main.club.look())
		else: Ui.figure(p, ["blue", "", "red", "keep"][i], Vector2(each / 2.0 - [210, 0, 200, 210][i], 20), 540)
		Ui.shade(p, Rect2(0, 250, each, 116), Color(Ui.NAVY, 0.0), Ui.NAVY); Ui.box(p, Rect2(0, 366, each, 104), Ui.NAVY, 0); Ui.box(p, Rect2(0, 366, 7, 104), Ui.GOLD, 0); Ui.text(p, main.DRILLS[i], Rect2(26, 374, each - 30, 50), 40, Color.WHITE, "Bold"); Ui.text(p, ["With a team mate", "Chest, head, volley", "Win the ball", "Shoot past him"][i], Rect2(26, 422, each - 30, 34), 22, Ui.DIM, "Medium"); _hit(main.DRILLS[i], p, func(): close(); main._start(i))
	_back_key(s)

# --- his player: the poster
func _player(s: Vector2) -> void:
	var t: Touch = main.owner_().touch; _ground(s, "estate"); Ui.shade(self, Rect2(Vector2.ZERO, s), Color(0.03, 0.035, 0.05, 0.96), Color(0.03, 0.035, 0.05, 0.35), true); Ui.text(self, "27", Rect2(s.x - 640, -120, 700, 760), 640, Color(1.0, 0.35, 0.12), "Bold"); _hero(Vector2(s.x - 720, 40), 800); Ui.box(self, Rect2(48, 34, 12, 60), Color(1.0, 0.35, 0.12), 0); Ui.text(self, "MY PLAYER", Rect2(80, 24, 600, 80), 70, Color.WHITE, "Bold"); var w := s.x - 740.0; var third := (w - 28.0) / 3.0
	_pick("SKILL ON THE BALL", main.GIFTS.map(func(v): return str(v)), main._gift, Rect2(48, 116, third, 92), func(i): main._gift = i; main._rate(); main._save(); open("player"))
	_pick("STYLE", main.STYLES, t.style + 1, Rect2(62 + third, 116, third, 92), func(i): t.style = i - 1; main._save(); open("player"))
	_pick("FOOT", ["ANY", "LEFT", "RIGHT"], posmod(t.prefer + 1, 3), Rect2(76 + third * 2, 116, third, 92), func(i): t.prefer = [-1, 0, 1][i]; main._save(); open("player"))
	Ui.text(self, "HIS MOVES", Rect2(48, 220, 400, 30), 20, Ui.DIM); var cols := 2; var tall := ceili(float(Touch.MOVES.size()) / cols); var high := minf((s.y - 100.0 - 254.0) / tall, 58.0); var each := (w - 10.0) / cols; var i := 0
	for k: String in Touch.MOVES:
		var on: bool = t.has[k]; var p := Ui.box(self, Rect2(48 + (each + 10) * (i % cols), 254 + high * (i / cols), each, high - 6), Color(1, 1, 1, 0.93) if on else Color(0.02, 0.025, 0.04, 0.75), 2); Ui.text(p, Touch.MOVES[k], Rect2(18, 0, each - 90, high - 6), 24, Ui.INK if on else Color(0.8, 0.84, 0.9), "Bold"); Ui.text(p, "ON" if on else "OFF", Rect2(each - 78, 0, 60, high - 6), 22, Color(0.85, 0.27, 0.05) if on else Color(0.6, 0.65, 0.72), "Bold", HORIZONTAL_ALIGNMENT_RIGHT); _hit("move " + k, p, func(): t.has[k] = not t.has[k]; main._save(); open("player")); i += 1
	_back_key(s)

func _settings(s: Vector2) -> void:
	_ground(s, "school", 0.62); _tag("SETTINGS"); var w := minf(s.x - 96.0, 900.0)
	_pick("CAMERA IN A MATCH", ["SIDE", "CLOSE"], int(main.eye == 7), Rect2(48, 130, w, 108), func(i): main.look_from(7 if i else 2, null, true); open("settings"))
	_pick("SOUND", ["SOUND ON", "SOUND OFF"], int(main.quiet), Rect2(48, 262, w, 108), func(i): main.quiet = i == 1; main._hush(); main._save(); open("settings"))
	_pick("BEFORE A MATCH", ["FULL INTRO", "SHORT INTRO"], int(main.short), Rect2(48, 394, w, 108), func(i): main.short = i == 1; main._save(); open("settings"))
	_pick("FRAME RATE ON THE SCREEN", ["HIDE", "SHOW"], int(main.shows_rate), Rect2(48, 520, w * 0.49, 92), func(i): main.shows_rate = i == 1; main._save(); open("settings")); _pick("ON THE STREET THEY WEAR", ["STREET CLOTHES", "THE KIT"], int(main.kits), Rect2(48 + w * 0.51, 520, w * 0.49, 92), func(i): main.kits = i == 1; main._save(); open("settings"))
	_key("NAMES", Rect2(s.x - 388, 32, 340, 56), func(): _club_ = ""; open("names"), false, "RENAME CLUBS AND MEN")
	_back_key(s)

## The owner's own names for clubs and men: touch one, type, done. The line to type in is at the top, where the phone's keyboard does not cover it.
var _club_ := "" ## whose men are on the right
var _word := ""
func _names(s: Vector2) -> void:
	_ground(s, "school", 0.72); var w := s.x - 96.0; var all: Array = Clubs.ALL.keys(); if _club_ == "": _club_ = all[0]; _word = all[0]
	var e := LineEdit.new(); e.name = "type"; e.text = Names.now.get(_word, _word); e.max_length = Names.LONG; e.position = Vector2(48, 32); e.size = Vector2(w - 410, 64); e.add_theme_font_override("font", Ui.font("Bold")); e.add_theme_font_size_override("font_size", 42); e.add_theme_color_override("font_color", Ui.NAVY); e.add_theme_color_override("caret_color", Ui.GREEN); e.context_menu_enabled = false; e.select_all_on_focus = true
	for q in ["normal", "focus"]: var b := Ui.style(Color.WHITE, 3); b.content_margin_left = 18; b.border_width_bottom = 5; b.border_color = Ui.GOLD; e.add_theme_stylebox_override(q, b)
	var k := _word; e.text_changed.connect(func(t: String): Names.give(k, t); main.league.store()); e.text_submitted.connect(func(_t): e.release_focus(); open("names")); add_child(e); _hit("TYPE", e, func(): e.grab_focus())
	_key("DONE", Rect2(s.x - 448, 32, 190, 64), func(): open("names"), true); _key("OLD NAME", Rect2(s.x - 248, 32, 200, 64), func(): Names.give(k, k); main.league.store(); open("names"))
	var g := 6.0; var left := w * 0.66; var c := (left - g * 3) / 4.0; var top := 138.0; var h := (s.y - 100.0 - top - g * 5) / 6.0; Ui.text(self, "CLUBS", Rect2(48, 102, left, 32), 22, Ui.DIM, "SemiBold"); var i := 0
	for n: String in all + ["YOUR MEN", "PLAYERS 1", "PLAYERS 2"]:
		var on := n == _club_; var p := Ui.bar(self, Rect2(48 + (c + g) * (i % 4), top + (h + g) * (i / 4), c, h), Ui.GOLD if on else Color(Ui.NAVY, 0.95), Color(1.0, 0.68, 0.0) if on else Color(Ui.NAVY, 0.9)); Ui.text(p, n, Rect2(14, 0, c - 20, h), 25, Ui.NAVY if on else Color.WHITE, "Bold"); i += 1; _hit("club " + n, p, _of.bind(n))
	var men: Array = Clubs.ALL[_club_][1] if Clubs.ALL.has(_club_) else Club.MEN.values().map(func(q): return q[0]).filter(func(q): return q != "") if _club_ == "YOUR MEN" else Career.CALLED if _club_ == "PLAYERS 1" else Career.MATES
	var x := 48.0 + left + 16.0; var v := w - left - 16.0; var cols := 1 if men.size() < 7 else 2; var rows := ceili(float(men.size()) / cols); var high := minf((s.y - 100.0 - top - 5.0 * (rows - 1)) / rows, 78.0); Ui.text(self, "THEIR MEN" if men.size() == 4 else "THE MEN", Rect2(x, 102, v, 32), 22, Ui.DIM, "SemiBold"); i = 0; var z := (v - g * (cols - 1)) / cols
	for n: String in men: var on := n == _word; var p := Ui.box(self, Rect2(x + (z + g) * (i % cols), top + (high + 5.0) * (i / cols), z, high), Ui.GOLD if on else Color.WHITE, 2); Ui.text(p, n, Rect2(12, 0, z - 16, high), 27 if cols == 1 else 21, Ui.NAVY, "Bold"); i += 1; _hit("name " + n, p, func(): _word = n; open("names"))
	_key("BACK", Rect2(48, s.y - 84, 170, 56), open.bind("settings")); Ui.text(self, "Touch a name, then the white line at the top to type. Letters and figures, twelve at most.", Rect2(240, s.y - 84, w - 200, 56), 22, Ui.DIM, "Medium")
func _of(n: String) -> void: _club_ = n; _word = n if Clubs.ALL.has(n) else "LATCH" if n == "YOUR MEN" else Career.CALLED[0] if n == "PLAYERS 1" else Career.MATES[0]; open("names")

## A friendly is over: the card stays, and under it he chooses.
func _ended(s: Vector2) -> void:
	var f: Fives = main.fives; var w := 1000.0; var x := (s.x - w) / 2.0; var y := s.y - 64.0; var each := (w - 28.0) / 3.0; contest = null
	_key("MAIN MENU", Rect2(x, y, each, 54), func(): main.go_home()); _key("CHANGE TEAMS", Rect2(x + each + 14, y, each, 54), func(): main.go_home(); open("match"))
	_key("PLAY AGAIN", Rect2(x + (each + 14) * 2, y, each, 54), func(): close(); main.play_friendly(f.rival.get("asked", f.rival.level)), true)
## Out of a match that counts only at the second touch: it is lost then.
func _quit() -> void:
	var f: Fives = main.fives
	if f.contest == null or f.phase in ["over", "done"]: main.go_home(); return
	if not _sure: _sure = true; open("pause"); return
	_sure = false; f.give_up(); main.go_home()
func _pause(s: Vector2) -> void:
	var f: Fives = main.fives; Ui.shade(self, Rect2(Vector2.ZERO, s), Color(Ui.NAVY, 0.25), Color(Ui.NAVY, 0.80), true); var list := [["RESUME", func(): close()]]; _tag("PAUSED", "%s %d - %d %s" % [f.name_, f.sides[0].score, f.sides[1].score, f.rival.name] if f.on else main.DRILLS[main._which()])
	if f.on:
		list += [["CAMERA: " + ("CLOSE" if main.eye == 7 else "SIDE"), func(): main.look_from(2 if main.eye == 7 else 7); open("pause")]]
		if not f.contest: list += [["YOU PLAY AS: " + ("ONE PLAYER" if f.one else "WHOLE TEAM"), func(): f.choose(); main._save(); open("pause")], ["START AGAIN", func(): main.play_friendly(f.rival.get("asked", f.rival.level))]]
	else: list += [["WARM UP", func(): close(); main._warm_up()], ["BALL: " + ("WITHOUT" if main.bare else "WITH"), func(): main.give(main.man.ball == null); close()], ["CAMERA: " + str(main.VIEWS[main.view]).to_upper(), func(): main.view = (main.view + 1) % 7; open("pause")], ["SPEED: " + ("QUARTER" if main.slow < 1.0 else "REAL"), func(): main.slow = 0.25 if main.slow == 1.0 else 1.0; open("pause")]]
	list += [["MY PLAYER", open.bind("player")], ["QUIT: REALLY?" if _sure and f.contest else "QUIT", _quit]]; var y := (s.y - 82.0 * list.size()) / 2.0 + 30.0
	for i in list.size(): var k := str(list[i][0]); var p := _bar(k.get_slice(":", 0), Rect2(s.x - (640 if i == 0 else 580), y + 82 * i, 640 if i == 0 else 580, 74), "", list[i][1], i == 0); if ":" in k: Ui.text(p, k.get_slice(": ", 1), Rect2(300, 14, 230, 44), 28, Ui.GOLD, "Bold", HORIZONTAL_ALIGNMENT_RIGHT)
	if f.contest: Ui.text(self, "Quit now and this match is lost.", Rect2(48, s.y - 74, 600, 40), 25, Color.WHITE, "Medium")
