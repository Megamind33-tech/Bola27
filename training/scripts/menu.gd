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
var _ahead := 2 ## what of the match has been got ready behind the line-ups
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
		if _ahead < 2 and _age > [0.9, 1.2][_ahead] and main.curtain.wanted(): main.fives.ahead(_ahead, contest, _them()); _ahead += 1 # the men have stepped up by now: a short stop is not seen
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
	if main.league.fresh_cup and what in ["career", "cup", "league", "manager", "world"]: _next_ = what; what = "won" # first what has been won
	if what in ["home", "pause"]: _from = what
	_late = []; _new_page = what != page or not visible; if _new_page: told = ""; _age = 0.0; _sure = false
	studio.leave(); page = what; visible = true; hits = {}; _clear(); main.club.against = _them().shirt if what in ["match", "lineups"] else main.fives.rival.shirt if main.fives.on else Color(0, 0, 0, 0); call("_" + what, get_viewport().get_visible_rect().size); _move()

func _hit(k: String, c: Control, do: Callable) -> void: hits[k] = [c, do]
func _ground(s: Vector2, pic: String, dark := 0.0) -> void:
	Ui.picture(self, "wide_" + pic, Rect2(Vector2.ZERO, s)); if dark > 0.0: Ui.box(self, Rect2(Vector2.ZERO, s), Color(Ui.NAVY, dark), 0)
func _key(k: String, r: Rect2, do: Callable, main_one := false, word := "") -> void:
	var p := Ui.bar(self, r, Ui.GOLD if main_one else Color(Ui.NAVY, 0.92), Color(1.0, 0.68, 0.0) if main_one else Color(Ui.NAVY, 0.92), 14.0, 14.0); Ui.text(p, word if word else k, Rect2(Vector2.ZERO, r.size), 40 if main_one else 27, Ui.NAVY if main_one else Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER); _hit(k, p, do)
func _soft(k: String, r: Rect2, do: Callable, word := "") -> void: # one that stands on a dark tile
	var p := Ui.bar(self, r, Color(0.19, 0.27, 0.47), Color(0.14, 0.21, 0.40), 12.0, 12.0); Ui.text(p, word if word else k, Rect2(Vector2.ZERO, r.size), 25, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER); _hit(k, p, do)
func _tag(what: String, extra := "") -> void: # the badge in the corner, as a channel has it
	Ui.bar(self, Rect2(48, 32, 86, 46), Ui.RED, Ui.RED); Ui.text(self, "LIVE", Rect2(48, 32, 86, 46), 30, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER); var w := Ui.font("Bold").get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 40.0; Ui.bar(self, Rect2(134, 32, w, 46), Ui.NAVY, Ui.NAVY); Ui.text(self, what, Rect2(134, 32, w, 46), 30, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER)
	if extra: var v := Ui.font("Bold").get_string_size(extra, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 36.0; Ui.bar(self, Rect2(134 + w, 32, v, 46), Color.WHITE, Color.WHITE); Ui.text(self, extra, Rect2(134 + w, 32, v, 46), 30, Ui.NAVY, "Bold", HORIZONTAL_ALIGNMENT_CENTER)
func _stars(s: Vector2) -> void:
	var p := Ui.bar(self, Rect2(s.x - 218, 32, 170, 46), Ui.NAVY, Ui.NAVY); _star(p, Vector2(30, 23), 13.0); Ui.text(p, "%d" % main.league.coins, Rect2(52, 0, 106, 46), 30, Color.WHITE, "Bold")
class Star extends Control:
	var r := 12.0
	func _draw() -> void:
		var o := PackedVector2Array(); for i in 10: o.append(Vector2.from_angle(-PI / 2 + TAU * i / 10.0) * r * (1.0 if i % 2 == 0 else 0.45))
		draw_colored_polygon(o, Ui.GOLD)
func _star(on: Control, p: Vector2, r: float) -> void: Pages.coin(on, p, r * 2.5) ## a gold coin
func _back_key(s: Vector2, to := "") -> void: _key("BACK", Rect2(48, s.y - 84, 170, 56), func(): open(to if to else _from))
func _bar(k: String, r: Rect2, line: String, do: Callable, on := false) -> Control:
	var p := Ui.bar(self, r, Ui.GOLD if on else Color(Ui.NAVY, 0.95), Color(1.0, 0.68, 0.0) if on else Color(Ui.NAVY, 0.80), r.size.y * 0.34); Ui.text(p, k, Rect2(64, r.size.y * (0.09 if line else 0.2), r.size.x - 86, r.size.y * 0.54), roundi(r.size.y * 0.46), Ui.NAVY if on else Color.WHITE, "Bold"); if line: Ui.text(p, line, Rect2(64, r.size.y * 0.58, r.size.x - 130, r.size.y * 0.32), 21, Color(0.28, 0.22, 0.0) if on else Ui.DIM, "Medium")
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
	var ca: Career = main.career
	if ca.on: hero.show_(main.club, ca.place, ca.face, ca.able(), ca.kit(), Hero.STRIKE, ca.traits())
	else: hero.pose(main.club, 1, main.club.look())
	var t := TextureRect.new(); t.texture = hero.get_texture(); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.position = at; t.size = Vector2(high * 0.9, high); t.mouse_filter = MOUSE_FILTER_IGNORE; add_child(t)
## The same camera for a man who only stands there, on a page about him.
func statue(on: Control, q: Dictionary, at: Vector2, high: float) -> void:
	if hero == null: hero = Hero.new(); main.add_child(hero)
	hero.show_(main.club, q.place, q.face, q.can, q.kit, ["idle", 0.9, 0.34], q.get("trait", {})); var t := TextureRect.new(); t.texture = hero.get_texture(); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.position = at; t.size = Vector2(high * 0.9, high); t.mouse_filter = MOUSE_FILTER_IGNORE; on.add_child(t)
func _home(s: Vector2) -> void:
	var l: League = main.league; var c: Club = main.club; _ground(s, main.where); Ui.shade(self, Rect2(s.x * 0.4, 0, s.x * 0.6, s.y), Color(Ui.NAVY, 0.0), Color(Ui.NAVY, 0.72), true); Ui.shade(self, Rect2(0, s.y - 320, s.x, 320), Color(Ui.NAVY, 0.0), Color(Ui.NAVY, 0.95))
	_hero(Vector2(s.x * 0.10, 40), 800); _tag("BOLA 27", "STREET NIGHT"); _stars(s); Emblem.put(self, c.emblem, Vector2(56, 100), 168.0, League.YOU)
	var ca: Career = main.career; var man: int = c.plays[1]; Ui.bar(self, Rect2(64, s.y - 176, 330, 60), Ui.GOLD, Color(1.0, 0.68, 0.0), 0.0, 18.0); Ui.text(self, ca.name_ if ca.on else "4   " + Club.called(man), Rect2(88, s.y - 176, 290, 60), 44, Ui.NAVY, "Bold"); Ui.bar(self, Rect2(64, s.y - 116, 450, 44), Color(Ui.NAVY, 0.95), Color(Ui.NAVY, 0.95)); Ui.text(self, "%s   ·   %s   ·   SKILL %d" % ([Career.PLACES[ca.place], ca.own(), ca.skill()] if ca.on else [Club.SPOTS[1], League.YOU, main.club.worth(man)]), Rect2(88, s.y - 116, 420, 44), 25, Color.WHITE)
	var x := s.x - 600.0; var y := 108.0
	var p := _bar("PLAY NOW", Rect2(x - 60, y, 660, 112), "%s, 3 against 3" % str(Place.LIST[main.where].name).capitalize(), func(): contest = null; open("match"), true); var got: int = main.daily.done.size(); var tri := Polygon2D.new(); tri.polygon = [Vector2(570, 34), Vector2(570, 78), Vector2(608, 56)]; tri.color = Ui.NAVY; p.add_child(tri); y += 122
	_bar("STREET CHALLENGES", Rect2(x, y, 600, 74), "All three done. New ones tomorrow." if got == 3 else "%d of 3 done today" % got, open.bind("daily")); var hold := _dots(Vector2(s.x - 150, y + 37)); hold.name = "dots"; y += 80
	var wc: WorldCup = main.world; var wp := _bar("WORLD CUP", Rect2(x, y, 296, 74), wc.line(), func(): wc.open()); if wc.me: _flag(wp, wc.me, Rect2(296 - 62, 12, 40, 29))
	_bar("CUP", Rect2(x + 302, y, 298, 74), main.cup.line(), func(): main.cup.open()); y += 80
	_bar("PLAYER CAREER", Rect2(x, y, 296, 74), main.career.line(), func(): pages.tell = ""; main.career.open()); _bar("CLUB OWNER", Rect2(x + 302, y, 298, 74), main.manager.line(), func(): main.manager.open()); y += 80
	_bar("LEAGUE", Rect2(x, y, 296, 74), "%s  ·  %s" % [str(League.DIVISIONS[l.division]).capitalize(), Manager.TH[l.order().find(0)]], func(): l.open()); _bar("MY TEAM", Rect2(x + 302, y, 298, 74), "Squad, shirt, emblem", func(): tab = "SQUAD"; chosen = -1; open("club")); y += 80
	_bar("TRAINING", Rect2(x, y, 296, 74), "Pass, tackle, save", open.bind("training")); _bar("STORE", Rect2(x + 302, y, 298, 74), "Boots, balls, trails", func(): pages.tell = ""; open("goods")); var z := s.x - 390.0
	for q in [["SETTINGS", 166.0, "settings"], ["TROPHIES", 166.0, "trophies"], ["THE WORLD", 166.0, "globe"]]: var b := Ui.bar(self, Rect2(z, 32, q[1], 46), Color.WHITE, Color.WHITE); Ui.text(b, q[0], Rect2(0, 0, q[1], 46), 28, Ui.NAVY, "Bold", HORIZONTAL_ALIGNMENT_CENTER); _hit(q[0], b, open.bind(q[2])); z -= q[1] + 8.0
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
		var k: String = d.list[i]; var c: Array = [d.says(k), d.many(k), Daily.of(k)[2], Daily.of(k)[3]]; var on: bool = k in d.done; var have: int = c[1] if on else int(d.have.get(k, 0)); var p := Ui.shade(self, Rect2(48 + (each + g) * i, 116, each, 420), [Color(0.10, 0.36, 0.30), Color(0.09, 0.22, 0.50), Color(0.48, 0.12, 0.12)][i], Ui.NAVY); p.clip_contents = true
		var man: int = [main.club.plays[1], main.club.plays[2], main.club.plays[3]][i]; Ui.portrait(p, man, Vector2(each - 250, 8), 270, main.club.look(), 1.0 if on else 0.75); Ui.shade(p, Rect2(0, 150, each, 130), Color(Ui.NAVY, 0.0), Ui.NAVY); Ui.box(p, Rect2(0, 280, each, 140), Ui.NAVY, 0)
		Ui.text(p, ["EASY", "MEDIUM", "HARD"][i], Rect2(24, 16, 200, 44), 34, Color.WHITE, "Bold"); _star(p, Vector2(40, 82), 14.0); Ui.text(p, str(c[3] * 50), Rect2(66, 62, 100, 40), 28, Ui.GOLD, "Bold")
		var t := Ui.text(p, c[0], Rect2(24, 236, each - 48, 84), 33, Color.WHITE, "Bold"); t.autowrap_mode = TextServer.AUTOWRAP_WORD; t.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM; Ui.box(p, Rect2(24, 340, each - 48, 14), Color(1, 1, 1, 0.14), 0); if have > 0: Ui.box(p, Rect2(24, 340, (each - 48) * have / float(c[1]), 14), Ui.GREEN.lightened(0.2) if on else Ui.GOLD, 0)
		Ui.text(p, "DONE" if on else "%d of %d" % [have, c[1]], Rect2(24, 362, 200, 42), 28, Color(0.35, 0.90, 0.55) if on else Ui.DIM, "Bold"); Ui.text(p, "in one match" if c[2] == "match" and c[1] > 1 else "", Rect2(each - 224, 362, 200, 42), 22, Ui.DIM, "Medium", HORIZONTAL_ALIGNMENT_RIGHT)
	Ui.text(self, "All three today: 100 coins more. They count in every match, league or friendly." if d.done.size() < 3 else "All three done. New ones tomorrow.", Rect2(48, 548, w, 40), 25, Color.WHITE, "Medium"); _back_key(s, "home"); _key("PLAY NOW", Rect2(s.x - 398, s.y - 104, 350, 76), func(): contest = null; open("match"), true)

# --- before a match: face to face
func _alone() -> bool: return contest is Career or contest is Duty
func _them() -> Dictionary: return contest.foe() if contest else main.visitors(LEVELS[strong][1])
## His own side: name, shirt, the four faces and names, how good.
func _us() -> Dictionary:
	var c: Club = main.club; if contest is Season: var t: Array = contest.four(); return {"name": contest.name_of(0), "shirt": contest.shirt(), "kit": contest.kit(), "faces": t.map(func(q): return q[0]), "names": t.map(func(q): return q[1]), "skill": contest.team_skill()}
	var n: String = contest.me if contest is WorldCup else main.land if contest == null else ""
	if n: var w: bool = contest is WorldCup; return {"name": Nations.name_of(n), "shirt": Nations.ALL[n][3], "shorts": Nations.ALL[n][4], "faces": contest.men() if w else Nations.faces(n), "names": contest.names() if w else Nations.names(n), "skill": Nations.good(n), "nation": n}
	var sum := 0; for k in c.plays: sum += c.worth(k)
	return {"name": League.YOU, "shirt": c.shirt(), "kit": c.look(), "faces": c.plays, "names": c.plays.map(func(k): return Club.called(k)), "skill": roundi(sum / 4.0)}
func _where() -> String: return contest.ground_() if contest else main.big if main.international() else main.where
func _four(r: Dictionary) -> int: var v: float = r.level; return r.good if r.has("good") else League.skill(v)
func _match(s: Vector2) -> void:
	Curtain.ahead(_where())
	var u_ := _us(); var r := _them(); var a: Color = u_.shirt; var b: Color = r.shirt; var pa := Club.bright(a); var pb := Club.bright(b); var m := s.x / 2.0; var low := s.y - 238.0
	_ground(s, _where()); Ui.shade(self, Rect2(0, 0, m, s.y), Color(pa.darkened(0.3), 0.86), Color(pa.darkened(0.3), 0.05), true); Ui.shade(self, Rect2(m, 0, m, s.y), Color(pb.darkened(0.3), 0.05), Color(pb.darkened(0.3), 0.86), true)
	var u := s.x / 1600.0
	for q in [[u_.faces[2] if not _alone() or contest.place != 2 else u_.faces[3], -30.0, 90.0, 430.0, 0.70], [u_.faces[3] if not _alone() else contest.face, 165.0, 50.0, 510.0, 1.0]]: Ui.portrait(self, q[0], Vector2(q[1] * u, q[2]), q[3], Kit.side(u_), q[4])
	var rf: Array = r.get("faces", RIVALS); for q in [[rf[1], -30.0, 90.0, 430.0, 0.70], [rf[3], 165.0, 50.0, 510.0, 1.0]]: Ui.portrait(self, q[0], Vector2(s.x - q[1] * u - q[3] * 320.0 / 360.0, q[2]), q[3], Kit.side(r), q[4])
	Ui.shade(self, Rect2(0, s.y - 330, s.x, 130), Color(Ui.NIGHT, 0.0), Color(Ui.NIGHT, 0.97)); Ui.box(self, Rect2(0, s.y - 200, s.x, 200), Color(Ui.NIGHT, 0.97), 0)
	Ui.text(self, "%s   ·   %s" % [contest.title(), contest.when_()] if contest else "FRIENDLY MATCH", Rect2(0, 30, s.x, 40), 27, Color.WHITE, "SemiBold", HORIZONTAL_ALIGNMENT_CENTER); Ui.text(self, "VS", Rect2(m - 150, 120, 300, 150), 140, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER); Ui.text(self, "%s   ·   %s" % [Place.LIST[_where()].name, str(Place.LIST[_where()].town).to_upper()], Rect2(m - 300, 272, 600, 36), 27, Color.WHITE, "SemiBold", HORIZONTAL_ALIGNMENT_CENTER)
	_key("KICK OFF", Rect2(m - 160, 322, 320, 86), func(): open("lineups"), true)
	Ui.shade(self, Rect2(48, low - 34, m - 110, 58), pa.darkened(0.15), Color(pa.darkened(0.15), 0.0), true); Ui.text(self, "%s   %d" % [u_.name, u_.skill], Rect2(70, low - 34, 500, 58), 44, Color.WHITE, "Bold"); Ui.shade(self, Rect2(m + 62, low - 34, m - 110, 58), Color(pb.darkened(0.15), 0.0), pb.darkened(0.15), true); var good := _four(r); Ui.text(self, "%d   %s" % [good, r.name], Rect2(s.x - 570, low - 34, 500, 58), 44, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_RIGHT)
	var w := s.x - 96.0; var y := s.y - 198.0
	if _alone(): _pick("CAMERA", ["SIDE", "CLOSE"], int(main.eye_for(contest) == 7), Rect2(48, y, w * 0.49, 88), func(i): main.look_from(7 if i else 2, contest); open("match")); Ui.text(self, "The coach asks: %s.%s" % [contest.asks(), "" if contest.starts() else " You come on at half time."], Rect2(48 + w * 0.51, y + 31, w * 0.49, 57), 27, Color.WHITE, "SemiBold")
	elif contest is Manager: _pick("YOU PLAY AS", ["WHOLE TEAM", "ONE PLAYER", "WATCH"], 2 if contest.watch else int(contest.one), Rect2(48, y, w * 0.60, 88), func(i): contest.one = i == 1; contest.watch = i == 2; main.league.store(); open("match")); _pick("CAMERA", ["SIDE", "CLOSE"], int(main.eye_for(contest) == 7), Rect2(48 + w * 0.62, y, w * 0.38, 88), func(i): main.look_from(7 if i else 2, contest); open("match"))
	elif contest: _pick("YOU PLAY AS", ["WHOLE TEAM", "ONE PLAYER"], int(main.league.one), Rect2(48, y, w * 0.49, 88), func(i): main.league.one = i == 1; main.league.store(); open("match")); _pick("CAMERA", ["SIDE", "CLOSE"], int(main.eye_for(contest) == 7), Rect2(48 + w * 0.51, y, w * 0.49, 88), func(i): main.look_from(7 if i else 2, contest); open("match"))
	else:
		var spots: Array = Place.VENUES if main.international() else Place.COURTS; _pick("PLACE", spots.map(func(k): return Place.LIST[k].name), spots.find(_where()), Rect2(48, y, w * 0.30, 88), func(i): main.choose_place(spots[i]); open("match")); _pick("THE OTHERS", LEVELS.map(func(q): return q[0]), strong, Rect2(48 + w * 0.308, y, w * 0.262, 88), func(i): strong = i; main._save(); open("match"))
		_pick("YOU PLAY AS", ["WHOLE TEAM", "ONE PLAYER", "KEEPER"], 0 if not main.fives.one else 2 if main.fives.goalie else 1, Rect2(48 + w * 0.578, y, w * 0.28, 88), func(i): main.fives.one = i > 0; main.fives.goalie = i == 2; main._save(); open("match")); _pick("CAMERA", ["SIDE", "CLOSE"], int(main.eye_for(contest) == 7), Rect2(48 + w * 0.865, y, w * 0.135, 88), func(i): main.look_from(7 if i else 2, contest); open("match"))
	for q in [[u_, Rect2(70, low - 84, 66, 48)], [r, Rect2(s.x - 136, low - 84, 66, 48)]]: _mark(self, q[0], q[1])
	_key("BACK", Rect2(48, s.y - 84, 170, 56), func(): (contest.open() if contest else open("home")))
	var x := 236.0; var e := (s.x - 48.0 - x) / 4.0; var i := 0
	if contest is Season: Ui.text(self, "%s  ·  %s" % ["FUTSAL RULES" if contest.rules_() == "futsal" else "STREET RULES", "Kick-ins, corners, fouls that count, four seconds." if contest.rules_() == "futsal" else "Boards all round. The ball never stops."], Rect2(x + 10, s.y - 84, s.x - x - 60, 56), 25, Color.WHITE, "SemiBold"); return
	for q in [["STREET RULES", "street"], ["FUTSAL RULES", "futsal"]]: var on: bool = main.rules == q[1]; var p := Ui.box(self, Rect2(x + e * i, s.y - 84, e - 8, 56), Color.WHITE if on else Color(Ui.NAVY, 0.88), 2); Ui.text(p, q[0], Rect2(Vector2.ZERO, p.size), 26, Ui.NAVY if on else Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER); _hit(q[0], p, func(): main.play_by(q[1]); open("match")); i += 1
	if contest: Ui.text(self, "Kick-ins, corners, fouls that count, four seconds." if main.rules == "futsal" else "Boards all round. The ball never stops.", Rect2(x + e * 2 + 14, s.y - 84, e * 2 - 14, 56), 24, Ui.DIM, "Medium")
	else:
		for q in [["YOU ARE", u_, "land"], ["AGAINST", r, "guest"]]: var p := Ui.bar(self, Rect2(x + e * i, s.y - 84, e - (8 if i < 3 else 0), 56), Color(Ui.NAVY, 0.92), Color(Ui.NAVY, 0.92), 10.0, 10.0); Ui.text(p, "%s:  %s" % [q[0], q[1].name], Rect2(22, 0, e - 70, 56), 25 if e > 300 or str(q[1].name).length() < 10 else 21, Color.WHITE, "Bold"); Ui.text(p, ">", Rect2(e - 50, 0, 24, 56), 30, Ui.GOLD, "Bold"); _hit(q[0], p, func(): _whose = q[2]; open("lands")); i += 1

func _lineups(s: Vector2) -> void:
	_ahead = 0; _wait = 5.0; var u_ := _us(); var r := _them(); _ground(s, _where(), 0.55); var m := s.x / 2.0; Ui.bar(self, Rect2(m - 80, 66, 160, 44), Ui.RED, Ui.RED); Ui.text(self, "LINE-UPS", Rect2(m - 80, 66, 160, 44), 29, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER); Ui.text(self, "%s   ·   %s" % [contest.title() if contest else "FRIENDLY MATCH", Place.LIST[_where()].name], Rect2(0, 116, s.x, 44), 29, Color.WHITE, "SemiBold", HORIZONTAL_ALIGNMENT_CENTER)
	var w := m - 76.0; var each := (w - 24.0) / 4.0
	for side in 2:
		var x := 48.0 if side == 0 else m + 28.0; var shirt: Color = u_.shirt if side == 0 else r.shirt; var p := Club.bright(shirt); _in(Ui.bar(self, Rect2(x, 186, w, 62), p.darkened(0.1), p.darkened(0.3)), Vector2(-260 if side == 0 else 260, 0), 0.12); Ui.text(self, str(u_.name) if side == 0 else str(r.name), Rect2(x + 20, 186, w - 40, 62), 46, Color.WHITE if p.get_luminance() < 0.6 else Ui.NAVY, "Bold", HORIZONTAL_ALIGNMENT_LEFT if side == 0 else HORIZONTAL_ALIGNMENT_RIGHT)
		var team: Dictionary = u_ if side == 0 else r; var wears := Kit.side(team); _mark(self, team, Rect2(x + w - 72 if side == 0 else x + 14, 198, 52, 38))
		for i in 4:
			var k: int = u_.faces[i] if side == 0 else (r.get("faces", RIVALS) as Array)[i]; var q := Ui.shade(self, Rect2(x + (each + 8) * i, 256, each, 288), p.darkened(0.15), p.darkened(0.65)); q.clip_contents = true; _in(q, Vector2(0, 70), 0.35 + 0.13 * i + 0.06 * side); var high := 250.0; Ui.portrait(q, k, Vector2(each / 2.0 - high * 0.444, 2), high, wears); Ui.box(q, Rect2(0, 230, each, 58), Color.WHITE, 0)
			Ui.text(q, str(Club.NUMBER[i]), Rect2(10, 230, 34, 58), 30, Color(0.80, 0.55, 0.0), "Bold"); Ui.text(q, str(u_.names[i]) if side == 0 else str(r.names[i]) if r.has("names") else Club.SPOTS[i], Rect2(44, 230, each - 48, 58), 25, Ui.NAVY, "Bold")
	if r.has("star"): var b := Ui.box(self, Rect2(m + 28.0 + (each + 8) * r.star + each - 66, 264, 58, 28), Ui.GOLD, 2); Ui.text(b, "STAR", Rect2(0, 0, 58, 28), 19, Ui.NAVY, "Bold", HORIZONTAL_ALIGNMENT_CENTER); Ui.text(self, Clubs.told(r), Rect2(m + 28.0, 548, w, 30), 21, Color(1, 1, 1, 0.8), "Medium", HORIZONTAL_ALIGNMENT_RIGHT)
	var kn := Clubs.known(r); if kn: _in(Ui.bar(self, Rect2(48, 634, s.x - 96, 56), Color(Ui.NAVY, 0.94), Color(Ui.NAVY, 0.94)), Vector2(0, 60), 0.9); Ui.text(self, kn[0], Rect2(72, 634, 300, 56), 30, Ui.GOLD, "Bold"); Ui.text(self, kn[1], Rect2(300, 634, s.x - 380, 56), 25, Color.WHITE, "SemiBold")
	Ui.text(self, "TOUCH TO KICK OFF", Rect2(0, 590, s.x, 44), 27, Color.WHITE, "SemiBold", HORIZONTAL_ALIGNMENT_CENTER); var all := Control.new(); all.size = s; all.mouse_filter = MOUSE_FILTER_IGNORE; add_child(all); _hit("PLAY", all, _go)
static func _mark(on: Control, u: Dictionary, r: Rect2) -> void: # a country's flag or a club's emblem, in the same place
	if u.get("nation", ""): _flag(on, u.nation, r)
	else: var a := r.size.y * 1.42; Emblem.put(on, Kit.side(u).emblem, r.get_center() - Vector2.ONE * a / 2.0, a)
static func _flag(on: Control, k: String, r: Rect2) -> void:
	Ui.box(on, r.grow(2), Color(0.02, 0.03, 0.05, 0.55), 2); var t := TextureRect.new(); t.texture = Nations.flag(k); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.position = r.position; t.size = r.size; t.mouse_filter = MOUSE_FILTER_IGNORE; on.add_child(t)
var _whose := "land"
var _asked := "" ## the country touched, not yet entered with
## Every country, eight in a row.
func _countries(s: Vector2, taken: String, not_: String, do: Callable, top := 100.0) -> void:
	var g := 8.0; var w := (s.x - 96.0 - g * 7) / 8.0; var h := (s.y - 4.0 - top - 112.0 - g * 3) / 4.0; var i := 0
	for k: String in Nations.list():
		var p := Ui.box(self, Rect2(48 + (w + g) * (i % 8), top + (h + g) * (i / 8), w, h), Ui.GOLD if k == taken else Color(Ui.NAVY, 0.45 if k == not_ else 0.94), 3); i += 1; _flag(p, k, Rect2(12, 12, h * 0.46 * 4 / 3, h * 0.46)); var ink := Ui.NAVY if k == taken else Ui.DIM if k == not_ else Color.WHITE
		Ui.text(p, str(Nations.good(k)), Rect2(w - 66, 8, 54, h * 0.5), 34, ink, "Bold", HORIZONTAL_ALIGNMENT_RIGHT); Ui.text(p, Nations.name_of(k), Rect2(12, h * 0.56, w - 16, h * 0.42), 24 if w > 170 or Nations.name_of(k).length() < 11 else 19, ink, "Bold"); if k != not_: _hit(k, p, do.bind(k))
func _lands(s: Vector2) -> void:
	_ground(s, main.where, 0.55); _tag("WHO YOU ARE" if _whose == "land" else "WHO YOU PLAY"); var now: String = main.get(_whose); var other: String = main.get("guest" if _whose == "land" else "land")
	_countries(s, now, other, func(k): main.set(_whose, k); main._save(); open("match")); _key("BACK", Rect2(48, s.y - 84, 170, 56), func(): open("match")); _key("CLUB", Rect2(s.x - 448, s.y - 84, 400, 56), func(): main.set(_whose, ""); main._save(); open("match"), true, "YOUR OWN CLUB" if _whose == "land" else "THE RED STREET SIDE")

## The countries: one is chosen, and a road; then the groups, then the tree.
func _world(s: Vector2) -> void:
	var u: WorldCup = main.world; if u.state == "":
		_ground(s, "beach", 0.45); _tag("COUNTRIES", "PICK YOUR COUNTRY"); _countries(s, _asked, "", func(k): _asked = k; open("world")); _key("BACK", Rect2(48, s.y - 84, 170, 56), func(): _asked = ""; main.go_home())
		if _asked:
			var e := (s.x - 48.0 - 236.0 - 14.0) / 2.0; _key("CONTINENT", Rect2(236, s.y - 92, e, 70), func(): u.enter(_asked, "cq"); _asked = ""; open("world"), false, "CUP OF %s" % WorldCup.home_of(_asked)); _key("PLAY", Rect2(250 + e, s.y - 92, e, 70), func(): u.enter(_asked, "wq"); _asked = ""; open("world"), true, "ROAD TO THE WORLD CUP")
		else: Ui.text(self, "The number is how good they are. Every cup begins with its qualifiers.", Rect2(260, s.y - 84, s.x - 300, 56), 26, Color.WHITE, "Medium")
		return
	_ground(s, u.ground_(), 0.45); _tag(u.title(), _when(u)); _stars(s); var w := (s.x - 110.0) * 0.66; land_(u, w, 104.0); var a := 62.0 + w; var v := s.x - 48.0 - a; told_(u, Rect2(a, 104, v, 490))
	_key("BACK", Rect2(48, s.y - 84, 170, 56), func(): main.go_home()); if u.state in ["on", "in"]: _key("LEAVE", Rect2(232, s.y - 84, 260, 56), func(): if _sure: _sure = false; u.leave(); open("world")
	else: _sure = true; open("world"), false, "REALLY LEAVE?" if _sure else "LEAVE")
	elif u.next_(): _key("LEAVE", Rect2(232, s.y - 84, 300, 56), func(): _again(u), false, "NEW TOURNAMENT")
	_key("PLAY", Rect2(a, s.y - 104, v, 76), func(): if u.state == "on": contest = u; open("match")
	elif u.next_(): u.go_on(); open("world")
	else: _again(u), true, "NEXT MATCH" if u.state == "on" else {"world": "TO THE WORLD CUP", "cont": "TO THE CUP", "champ": "CUP OF CHAMPIONS"}[u.next_()] if u.next_() else "NEW TOURNAMENT")
func _again(u: WorldCup) -> void: var k := u.me; u.leave(); _asked = k; open("world")
func _when(u: WorldCup) -> String: return u.when_() if u.state == "on" else {"in": "QUALIFIED", "won": "CHAMPIONS", "out": "OUT"}[u.state]
## Where they stand: the groups, or the tree once it has begun.
func land_(u: WorldCup, w: float, top: float, high := 490.0) -> void:
	if u.grouped() or u.ties.size() == 1 and u.state == "out" and u.groups_() and u.ties[0][0][2] < 0: _groups(u, w, top, high)
	else: _tree(u, w, top, high)
func told_(u: WorldCup, r: Rect2) -> void:
	var v := r.size.x; var c := Ui.box(self, r, Color(Ui.NAVY, 0.95), 0); c.clip_contents = true; var y := 14.0; var words := []
	if u.said: var q := u.said.split("\n"); words += [[q[0], 30 if q[0].length() < 24 else 23, true]]; for i in range(1, q.size()): if q[i] != "+0 COINS": words += [[q[i], 23 if i == 1 else 28, i > 1]]
	if u.state == "on": words += [["", 4, false], ["NEXT: " + u.when_(), 22, false]] + main.fives.fit.lines("land " + u.me, u.men(), u.names())
	elif u.state == "in": words += [["", 4, false], ["The qualifiers are behind you.", 24, false], ["Now it gets harder.", 23, false]]
	elif u.state == "out" and u.road(): words += [["", 4, false], ["%s and %s go." % [u.name_of(u.table(0)[0][0]).capitalize(), u.name_of(u.table(0)[1][0]).capitalize()], 24, false], ["The first two of the group.", 23, false]]
	elif u.state == "out": words += [["", 4, false], ["%s won it." % u.name_of(u.champion()).capitalize(), 24, false], ["The next road can begin at once.", 23, false]]
	else: words += [["", 4, false], [{"world": "Nobody on earth plays it better.", "cont": "Nobody near you plays it better.", "champ": "The best of the best."}.get(u.kind, ""), 24, false]]
	for q in words: Ui.text(c, q[0], Rect2(24, y, v - 40, q[1] + 12), q[1], Color.WHITE if q[2] else Ui.DIM, "Bold" if q[2] else "Medium"); y += q[1] + 12.0
	if u.state == "on": var i := u.rival(); _flag(c, u.teams[i], Rect2(24, y + 8, 60, 44)); Ui.text(c, u.name_of(i), Rect2(98, y, v - 110, 60), 38, Color.WHITE, "Bold"); y += 64.0; Ui.text(c, "Skill %d, at the %s" % [League.skill(u.against()), str(Place.LIST[u.ground_()].name).to_lower()], Rect2(24, y, v - 40, 32), 23, Ui.DIM, "Medium")
	var him := u.foe() if u.state == "on" else {"faces": u.men(), "shirt": u.shirt()}; var hold := Ui.shade(c, Rect2(0, r.size.y - 160, v, 160), Color(Ui.NAVY, 0.0), Club.bright(him.shirt).darkened(0.35)); hold.clip_contents = true
	for i in 4: Ui.portrait(hold, him.faces[i], Vector2(v * i / 4.0 + v / 8.0 - 84, 4), 190, Kit.side(him) if him.has("name") else Kit.nation(u.me, u.shirt(), Nations.ALL[u.me][4]))
func _groups(u: WorldCup, w: float, top := 104.0, high := 490.0) -> void:
	var g := 12.0; var many := u.groups_(); var each := (w - g) / 2.0 if many > 1 else w; var h := (high - g) / 2.0 if many > 2 else minf(high - 152.0, 330.0) if many == 1 else minf(high, 330.0)
	for n in many:
		var p := Ui.box(self, Rect2(48 + (each + g) * (n % 2), top + (h + g) * (n / 2), each, h), Color(Ui.NAVY, 0.95), 0); var row := (h - 41.0) / 4.0; Ui.text(p, "GROUP " + "ABCD"[n] if many > 1 else "THE FIRST TWO GO THROUGH", Rect2(16, 2, 400, 38), 25, Ui.GOLD, "Bold"); Ui.text(p, "+/-", Rect2(each - 130, 2, 56, 38), 20, Ui.DIM, "SemiBold", HORIZONTAL_ALIGNMENT_RIGHT); Ui.text(p, "PTS", Rect2(each - 66, 2, 52, 38), 20, Ui.DIM, "SemiBold", HORIZONTAL_ALIGNMENT_RIGHT); var k := 0
		for t in u.table(n):
			var me: bool = t[0] == 0; var b := Ui.box(p, Rect2(0, 41 + row * k, each, row - 3), Ui.GOLD if me else Color(1, 1, 1, 0.11 if k < 2 else 0.045), 0); var ink := Ui.NAVY if me else Color.WHITE; var m := (row - 3) / 2.0; _flag(b, u.teams[t[0]], Rect2(16, m - 14, 38, 28)); Ui.text(b, u.name_of(t[0]), Rect2(68, 0, each - 210, row - 3), 25, ink, "Bold"); Ui.text(b, "%+d" % (t[2] - t[3]), Rect2(each - 130, 0, 56, row - 3), 24, ink, "SemiBold", HORIZONTAL_ALIGNMENT_RIGHT); Ui.text(b, str(t[1]), Rect2(each - 66, 0, 52, row - 3), 26, ink, "Bold", HORIZONTAL_ALIGNMENT_RIGHT); k += 1
	if many == 1: # his matches, those that were and those to come
		var y := top + h + g; var e := (w - 5.0 * 8.0) / 6.0; var p := Ui.box(self, Rect2(48, y, w, high - h - g), Color(Ui.NAVY, 0.95), 0)
		for d in u.days():
			var q := u.played.filter(func(x): return x[0] == 0 and x[4] == d); var i: int = WorldCup.DAYS[d % 3][0][1]; var b := Ui.box(p, Rect2((e + 8.0) * d, 0, e, high - h - g), Color(1, 1, 1, 0.14 if d == u.day() and u.state == "on" else 0.05), 0); _flag(b, u.teams[i], Rect2(e / 2.0 - 30, 20, 60, 44)); Ui.text(b, "HOME" if d % 2 == 0 else "AWAY", Rect2(0, 68, e, 26), 18, Ui.DIM, "SemiBold", HORIZONTAL_ALIGNMENT_CENTER)
			Ui.text(b, "%d - %d" % [q[0][2], q[0][3]] if q else "-", Rect2(0, 92, e, 44), 32, Color.WHITE if not q else Ui.GOLD if q[0][2] > q[0][3] else Color.WHITE if q[0][2] == q[0][3] else Pages.LOW, "Bold", HORIZONTAL_ALIGNMENT_CENTER)
func _tree(u: WorldCup, w: float, top := 104.0, high := 490.0) -> void:
	var first: int = WorldCup.KINDS[u.kind][2]; var cols := 3 if first == 4 else 2; var each := (w - 30.0 * (cols - 1)) / cols
	for n in cols:
		var many: int = first >> n; var x := 48.0 + (each + 30.0) * n; var mid := high / many; Ui.text(self, WorldCup.STAGES[n + 4 - cols], Rect2(x, top - 20, each, 26), 20, Color.WHITE, "SemiBold")
		for i in many:
			var y := top + 8.0 + mid * (i + 0.5) - 54.0; var t: Array = u.ties[n][i] if n < u.ties.size() else []
			if n < cols - 1:
				Ui.box(self, Rect2(x + each, y + 53, 15, 3), Color(1, 1, 1, 0.55), 0)
				if i % 2 == 0: Ui.box(self, Rect2(x + each + 14, y + 53, 3, mid + 3), Color(1, 1, 1, 0.55), 0); Ui.box(self, Rect2(x + each + 14, y + 53 + mid / 2.0, 16, 3), Color(1, 1, 1, 0.55), 0)
			for k in 2:
				var me: bool = t != [] and t[k] == 0; var done: bool = t != [] and t[2] >= 0; var lost: bool = done and WorldCup._through(t) != t[k]; var p := Ui.box(self, Rect2(x, y + 55 * k, each, 52), Ui.GOLD if me and not lost else Color(Ui.NAVY, 0.70 if lost else 0.95), 0); if t == []: continue
				var ink := Ui.NAVY if me and not lost else Ui.DIM if lost else Color.WHITE; _flag(p, u.teams[t[k]], Rect2(12, 11, 40, 30)); Ui.text(p, u.name_of(t[k]), Rect2(64, 0, each - 110, 52), 25, ink, "Bold"); if done: Ui.text(p, str(t[2 + k]), Rect2(each - 52, 0, 40, 52), 30, ink, "Bold", HORIZONTAL_ALIGNMENT_RIGHT)
func _go() -> void:
	var u := _us(); var r := _them(); var line := "%s  ·  %s" % ["%s  ·  %s" % [contest.title(), contest.when_()] if contest else "FRIENDLY MATCH", Place.LIST[_where()].name]; if main.curtain.on: return
	if not main.curtain.wanted(): main.tv.cut(Club.bright(u.shirt)); _make(u, r); _begin(u, r, line); return
	var s := [_make.bind(u, r)]; var e: Entrance = main.entrance; var f: Fives = main.fives
	s.append(func(): if f.half == 1: f.phase = "intro"; f._t = Entrance.CINEMA; main.tick(Mover.TICK)) # the court, as the game shows it
	s.append(func():
		if f.half != 1 or main.short: return
		e.call_(u, r, line); for i in e.shots.size(): main.curtain.todo.append(func(): f._t = e._from(i) + 0.4 * e.shots[i][3]; for k in 2: main.tick(Mover.TICK)))
	s.append(func(): main.curtain.todo.append(func(): if main.show_.wants == 2 and f.half == 1 and f.led(): main.show_.warm())) # after the shots: they have just been put at the end
	s.append(main.curtain.party.bind(f.kit())); s.append(main.curtain.bare.bind(true)); s.append(main.curtain.bare.bind(false))
	main.curtain.run(u, r, line, s, _begin.bind(u, r, line))
## Everything a match needs, all at once: on a phone this takes seconds.
func _make(u: Dictionary, r: Dictionary) -> void:
	if contest: close(); main.play_contest(contest)
	else: main.play_friendly(LEVELS[strong][1])
## And from here its clock runs.
func _begin(u: Dictionary, r: Dictionary, line: String) -> void:
	main.show_.cool(); if main.place.blaze: main.place.blaze.rest()
	main.place.led.call_(u, r, contest.deals[0].name if contest is Career and contest.deals else "")
	if main.fives.half != 1: main.fives.tale.begins()
	else:
		main.fives.phase = "intro"; main.fives._t = Entrance.CINEMA; main.place.led.sides(); main.tv.call_(u, r, line); if not main.short: main.entrance.call_(u, r, line)
		main.show_.before(); if not main.show_.on and main.entrance.on: main.sounds.drums(true)

# --- the club: white tiles, his men in them
func _club(s: Vector2) -> void:
	var c: Club = main.club; Ui.shade(self, Rect2(Vector2.ZERO, s), Color(0.95, 0.965, 0.98), Color(0.69, 0.74, 0.81)); Ui.box(self, Rect2(0, 0, s.x, 92), Color.WHITE, 0); Ui.text(self, "MY TEAM", Rect2(48, 14, 220, 64), 52, Ui.NAVY, "Bold"); var x := 262.0
	for k in ["SQUAD", "DESIGN", "MARKET", "SCOUT"]:
		var w := Ui.font("Bold").get_string_size(k, HORIZONTAL_ALIGNMENT_LEFT, -1, 33).x + 44.0; var p := Ui.box(self, Rect2(x, 0, w, 92), Color(0, 0, 0, 0), 0); Ui.text(p, k, Rect2(0, 18, w, 60), 33, Ui.NAVY if k == tab else Color(0.48, 0.53, 0.60), "Bold", HORIZONTAL_ALIGNMENT_CENTER); if k == tab: Ui.box(p, Rect2(20, 84, w - 40, 8), Ui.GREEN, 0)
		_hit(k, p, func(): tab = k; chosen = -1; told = ""; open("club")); x += w
	var q := Ui.box(self, Rect2(s.x - 218, 22, 170, 48), Ui.NAVY, 3); _star(q, Vector2(30, 24), 13.0); Ui.text(q, "%d" % main.league.coins, Rect2(52, 0, 106, 48), 30, Color.WHITE, "Bold")
	if tab == "DESIGN": studio.page(s)
	else:
		var men := c.squad.duplicate() if tab == "SQUAD" else c.market() if tab == "MARKET" else c.found.filter(func(k): return k not in c.squad); if tab == "SQUAD": men.sort_custom(func(a, b): return [Club.spot(a), int(a not in c.plays), a] < [Club.spot(b), int(b not in c.plays), b])
		if chosen not in men: chosen = -1 if men.is_empty() else men[0]
		var wide := s.x * 0.62 - 48.0; var cols := 6 if tab == "MARKET" and men.size() > 8 else 4; var g := 10.0; var each := (wide - g * (cols - 1)) / cols; var high := minf((s.y - 92.0 - 118.0 - g) / 2.0, 250.0); var top := 112.0
		if tab == "SCOUT": top = 292.0; high = 240.0; _scout(s, c, wide)
		for i in men.size():
			if i >= cols * (1 if tab == "SCOUT" else 2): break
			_tile(men[i], Rect2(48 + (each + g) * (i % cols), top + (high + g) * (i / cols), each, high), c)
		if tab == "SQUAD": for i in range(men.size(), Club.MOST): var e := Ui.box(self, Rect2(48 + (each + g) * (i % 4), top + (high + g) * (i / 4), each, high), Color(Ui.NAVY, 0.07), 3); Ui.text(e, "FREE PLACE", Rect2(0, 0, each, high), 24, Color(Ui.NAVY, 0.35), "Bold", HORIZONTAL_ALIGNMENT_CENTER)
		if men.is_empty() and tab == "SCOUT": Ui.text(self, "Whom he finds stands here, and on the market for less.", Rect2(48, 292, wide, 60), 26, Ui.SOFT, "Medium")
		if chosen >= 0: _man(chosen, Rect2(s.x * 0.62 + 18, 112, s.x * 0.38 - 66, s.y - 210), c)
	if told: Ui.text(self, told, Rect2(240, s.y - 84, s.x - 600, 56), 30, Ui.NAVY, "Bold")
	_back_key(s, "home")
func _tile(k: int, r: Rect2, c: Club) -> void:
	var p := Ui.box(self, r, Color.WHITE, 3); p.clip_contents = true; var foot := 62.0; var paint := Club.bright(c.shirt()); var h := r.size.y - foot; Ui.shade(p, Rect2(0, 0, r.size.x, h), paint.darkened(0.2), paint.darkened(0.6)); var high := maxf(h * 1.12, r.size.x * 0.98); var hold := Control.new(); hold.clip_contents = true; hold.size = Vector2(r.size.x, h); hold.mouse_filter = MOUSE_FILTER_IGNORE; p.add_child(hold); Ui.portrait(hold, k, Vector2(r.size.x / 2.0 - high * 0.444, 4), high, c.look())
	Ui.text(p, Club.called(k), Rect2(10, h + 2, r.size.x - 14, 34), 26, Ui.NAVY, "Bold"); Ui.text(p, Club.SPOTS[Club.spot(k)], Rect2(10, h + 32, r.size.x - 60, 26), 18, Ui.SOFT, "SemiBold"); Ui.text(p, str(main.club.worth(k)), Rect2(8, 4, 50, 38), 32, Color.WHITE, "Bold")
	var away: String = main.fives.fit.says("club", k); var fresh: float = main.fives.fit.of("club", k).fresh
	if k in c.squad: Ui.box(p, Rect2(0, h - 5, r.size.x, 5), Color(0, 0, 0, 0.35), 0); Ui.box(p, Rect2(0, h - 5, r.size.x * fresh, 5), Ui.GREEN.lightened(0.1) if fresh > 0.66 else Ui.GOLD if fresh > 0.4 else Ui.RED, 0)
	if away: Ui.box(p, Rect2(r.size.x - 96, 8, 88, 26), Ui.RED, 2); Ui.text(p, away.get_slice(",", 0), Rect2(r.size.x - 96, 8, 88, 26), 18, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER)
	elif k in c.plays: Ui.box(p, Rect2(r.size.x - 74, 8, 66, 26), Ui.GREEN, 2); Ui.text(p, "PLAYS", Rect2(r.size.x - 74, 8, 66, 26), 18, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER)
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
	var b := Vector2(r.position.x + 20, r.end.y - 82); var w := r.size.x - 40.0; _soft("DETAILS", Rect2(b.x, b.y - 62, w, 50), func(): pages.show(pages.of_club(k), "club"))
	if k not in c.squad: _key("BUY", Rect2(b, Vector2(w, 64)), func(): told = c.buy(k); open("club"), true, "BUY FOR %d COINS" % c.price(k))
	elif k != now: _key("PLAY HIM", Rect2(b, Vector2(w * 0.5 - 5, 64)), func(): c.pick(k); told = "%s PLAYS" % Club.called(k); open("club"), true); var z := Ui.bar(self, Rect2(b + Vector2(w * 0.5 + 5, 0), Vector2(w * 0.5 - 5, 64)), Color(1, 1, 1, 0.14), Color(1, 1, 1, 0.14), 14.0, 14.0); Ui.text(z, "SELL FOR %d" % c.back_for(k), Rect2(Vector2.ZERO, z.size), 28, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER); _hit("SELL", z, func(): told = c.sell(k); open("club"))
	else: Ui.text(p, "HE IS IN THE TEAM", Rect2(24, r.size.y - 82, w, 64), 27, Color(0.35, 0.90, 0.55), "Bold")
func _scout(s: Vector2, c: Club, wide: float) -> void:
	var p := Ui.box(self, Rect2(48, 112, wide, 166), Ui.NAVY, 3); Ui.text(p, "THE SCOUT", Rect2(24, 8, 400, 52), 40, Color.WHITE, "Bold"); var l: League = main.league
	Ui.text(p, "He is on his way: back after your next league match." if c.away else c.news if c.news else "He looks for men nobody else has seen.", Rect2(24, 56, wide - 330, 34), 23, Ui.DIM, "Medium")
	if l.ended == "": var i := l.rival(); Ui.text(p, "NEXT RIVAL: %s   %d" % [l.name_of(i), League.skill(l.level(i))], Rect2(24, 100, wide - 330, 40), 25, Color.WHITE, "SemiBold")
	if not c.away and c.found.size() < Club.HIDDEN.size(): _key("SEND", Rect2(48 + wide - 290, 156, 262, 76), func(): told = c.send(); open("club"), true, "SEND  ·  %d" % Club.FEE); _star(self, Vector2(48 + wide - 62, 194), 14.0)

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
			Ui.text(p, "%d, then %d, then %d for the final" % (Cup.WINS + [Cup.CUPS[i][2]]).map(func(v): return v * 50), Rect2(52, 318, each - 60, 34), 22, Color.WHITE, "SemiBold"); _star(p, Vector2(34, 335), 11.0); if u.won[i]: Ui.text(p, "WON %d TIME%s" % [u.won[i], "" if u.won[i] == 1 else "S"], Rect2(22, 358, each - 30, 34), 25, Color(0.35, 0.90, 0.55), "Bold")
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
	if u.said: var q := u.said.split("\n"); words += [[q[0], 34, true], [q[1], 23, false], [q[2], 28, true], ["", 6, false]] if q[2] != "+0 COINS" else [[q[0], 34, true], [q[1], 23, false], ["", 6, false]]
	if u.state == "on": words += [["NEXT: " + u.when_(), 22, false], [u.name_of(u.rival()), 38, true], ["Skill %d, at the %s" % [League.skill(u.level(u.rival())), str(Place.LIST[u.ground_()].name).to_lower()], 23, false], ["Lose, and you are out.", 23, false]] + main.fives.fit.lines("club", main.club.plays)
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

## The career, the store, the trophies and the leagues: see Pages.
var _sure := false
var pages := Pages.new(self)
func _career(s: Vector2) -> void: pages.career(s)
func _card(s: Vector2) -> void: pages.card(s)
func _goods(s: Vector2) -> void: pages.goods(s)
func _trophies(s: Vector2) -> void: pages.trophies(s)
var _next_ := ""
func _won(s: Vector2) -> void: var q: Array = main.league.fresh_cup; main.league.fresh_cup = []; main.sounds.roar(0.0); pages.won(s, q, _next_)
func _pyramid(s: Vector2) -> void: pages.pyramid(s)
func _globe(s: Vector2) -> void: pages.atlas.draw(s)

# --- the owner of a club
var _who := -1 ## the man he has touched
var _told := ""
func _coins(s: Vector2) -> void: var p := Ui.bar(self, Rect2(s.x - 268, 32, 220, 46), Ui.NAVY, Ui.NAVY); Ui.text(p, "CLUB  %d" % main.manager.money, Rect2(0, 0, 204, 46), 28, Ui.GOLD, "Bold", HORIZONTAL_ALIGNMENT_RIGHT)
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
	var u: Manager = main.manager; if not u.on: pages.found(s); return
	_ground(s, u.ground_(), 0.62); _tag("CLUB OWNER", "SEASON %d" % u.season); _coins(s); pages.tabs(["TEAM", "MARKET", "CLUB", "TABLE"], pages.office, 48, s.x - 96.0, func(k): pages.office = k; _who = -1; _told = ""; open("manager"))
	if u.bids and pages.office != "MARKET": var z := Ui.box(hits.MARKET[0], Rect2((s.x - 96.0) / 4.0 - 46, 10, 32, 32), Ui.RED, 16); Ui.text(z, str(u.bids.size()), Rect2(0, 0, 32, 32), 21, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER)
	match pages.office:
		"TEAM":
			_four_and_bench(s, 184, 236, "manager"); var v := (s.x - 96.0) / 4.0; var say: String = _told if _told else "Touch two men to change them over." if _who < 0 else "%s: %s" % [u.of(_who).name, _things(u.of(_who))]; Ui.text(self, say, Rect2(48, 424, s.x - 300, 40), 23, Ui.GOLD if _told else Color.WHITE, "Medium"); var i := 0
			if _who >= 0: _soft("DETAILS", Rect2(s.x - 248, 426, 200, 42), func(): pages.show(pages.of_owner(u.of(_who)), "manager"))
			for q in [["style", "HOW WE PLAY"], ["press", "WITHOUT THE BALL"], ["ball", "PASSING"]]: _pick(q[1], Manager.ORDERS[q[0]], u.plan[q[0]], Rect2(48 + v * i, 474, v - 14, 82), func(n): u.plan[q[0]] = n; main.league.store(); open("manager")); i += 1
			Ui.text(self, "TRAINING THIS WEEK", Rect2(48 + v * 3, 474, v, 28), 20, Ui.DIM, "SemiBold"); var p := Ui.box(self, Rect2(48 + v * 3, 505, v, 51), Color(Ui.NAVY, 0.9), 2); Ui.text(p, "%s     NEXT >" % Manager.WORK[u.work], Rect2(Vector2.ZERO, p.size), 24, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER); _hit("WORK", p, func(): u.work = (u.work + 1) % 4; main.league.store(); open("manager"))
		"MARKET": _deals(s, u)
		"CLUB": pages.club(s, u)
		"TABLE": pages._standing(s, u)
	_key("BACK", Rect2(48, s.y - 84, 170, 56), func(): _who = -1; main.go_home())
	if u.ended: _key("PLAY", Rect2(s.x - 448, s.y - 100, 400, 72), func(): u.next_(); pages.office = "TEAM"; open("manager"), true, "NEXT SEASON"); Ui.text(self, "%s finished %s. %s" % [u.own().capitalize(), Manager.TH[u.place_() - 1], ["Down a league.", "Same league again.", "Up a league!"][u.move() + 1]], Rect2(240, s.y - 84, s.x - 710, 56), 27, Ui.GOLD); return
	_key("AT ONCE", Rect2(s.x - 668, s.y - 92, 206, 60), func(): u.lot(); _who = -1; open("manager"), false, "RESULT NOW"); _key("PLAY", Rect2(s.x - 448, s.y - 100, 400, 72), _field_them, true, "NEXT MATCH"); if _told and pages.office == "CLUB": return
	var l := Ui.text(self, "%s\nNext: %s, skill %d, %s" % [u.said, u.name_of(u.rival()), u.good(u.rival()), str(Place.LIST[u.ground_()].name).to_lower()], Rect2(240, s.y - 96, s.x - 920, 72), 21, Color.WHITE, "Medium"); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
func _field_them() -> void:
	_who = -1; contest = main.manager
	if not main.manager.ready_(): main.manager._best_()
	open("match")
func _deal(f: int, ours: bool) -> void:
	_told = main.manager.sell(f) if ours else main.manager.buy(f)
	if _told == "": _who = -1
	open("manager")
func _things(q: Dictionary) -> String:
	var o := "%d years   " % q.age; var n: Array = Club.TELLS[0 if q.spot == 0 else 1]
	for i in n.size(): o += "  %s %d" % [str(n[i]).capitalize(), int(q.can[i])]
	return o + "   Fresh %d%%" % roundi(q.fresh * 100)
func _deals(s: Vector2, u: Manager) -> void:
	var w := (s.x - 96.0) / 2.0; Ui.text(self, "FOR SALE THIS WEEK", Rect2(48, 150, 400, 28), 21, Color.WHITE, "Bold"); Ui.text(self, "YOUR MEN", Rect2(62 + w, 150, 400, 28), 21, Ui.DIM, "Bold"); var n := maxi(u.market.size(), 4); var e := (w - 8.0 * n) / n; var i := 0; var touch_ := func(f: int): _who = -1 if _who == f else f; _told = ""; open("manager")
	for q in u.market: _mate("buy %d" % q.face, q, Rect2(48 + (e + 8) * i, 180, e, 214), Kit.club("MARKET", Color(0.3, 0.32, 0.36), Color(0.05, 0.05, 0.06)), "%d, %d years" % [Manager.price(q), q.age], _who == q.face, touch_.bind(q.face)); i += 1
	var g := (w - 14.0 - 8.0 * 5) / 5.0; i = 0
	for q in u.squad: var b := u.bid_for(q.face); _mate("sell %d" % q.face, q, Rect2(62 + w + (g + 8) * (i % 5), 180 + 196 * (i / 5), g, 188), u.kit(), ("BID  %d" % b[2]) if b else "%d" % u.back_for(q), _who == q.face, touch_.bind(q.face)); i += 1
	var him := {}; var ours := false
	for q in u.market + u.squad: if q.face == _who: him = q; ours = q in u.squad
	if him.is_empty(): Ui.text(self, _told if _told else "Touch a man to see what he can do. %s" % ("A bid lies here for one of yours." if u.bids else "New men come every week."), Rect2(48, 408, w, 34), 22, Ui.GOLD if _told else Color.WHITE, "Medium"); return
	var c := Ui.box(self, Rect2(48, 404, w - 8, 162), Color(Ui.NAVY, 0.95), 0); Ui.text(c, him.name, Rect2(16, 4, 300, 40), 31, Color.WHITE, "Bold"); var t: Array = Club.TELLS[0 if him.spot == 0 else 1]; var v := (w - 30.0) / t.size()
	for k in t.size(): Ui.text(c, t[k], Rect2(16 + v * k, 50, v, 24), 17, Ui.DIM); Ui.text(c, str(int(him.can[k])), Rect2(16 + v * k, 68, v, 38), 31, Pages.ink(him.can[k]), "Bold")
	var bid := u.bid_for(him.face) if ours else []; Ui.text(c, _told if _told else "%s offer %d for him" % [str(bid[1]).capitalize(), bid[2]] if bid else "%d matches, %d goals" % [him.played, him.goals] if ours else "%s, %d years" % [str(Manager.SPOTS[him.spot]).capitalize(), him.age], Rect2(16, 116, w - 40, 32), 22, Ui.GOLD if _told or bid else Ui.DIM, "Bold")
	_soft("DETAILS", Rect2(48 + w - 8 - 384, 409, 160, 44), func(): pages.show(pages.of_owner(him), "manager")); _key("DEAL", Rect2(48 + w - 8 - 216, 409, 204, 44), _deal.bind(him.face, ours), true, ("SELL  %d" % u.back_for(him)) if ours else "BUY  %d" % Manager.price(him))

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
	var t: Touch = main.owner_().touch; _ground(s, "school", 0.66); _tag("MOVES AND STYLE", "OF THE MAN UNDER YOUR THUMB"); var w := s.x - 96.0; var third := (w - 28.0) / 3.0
	_pick("SKILL ON THE BALL", main.GIFTS.map(func(v): return str(v)), main._gift, Rect2(48, 116, third, 92), func(i): main._gift = i; main._rate(); main._save(); open("player"))
	_pick("STYLE", main.STYLES, t.style + 1, Rect2(62 + third, 116, third, 92), func(i): t.style = i - 1; main._save(); open("player"))
	_pick("FOOT", ["ANY", "LEFT", "RIGHT"], posmod(t.prefer + 1, 3), Rect2(76 + third * 2, 116, third, 92), func(i): t.prefer = [-1, 0, 1][i]; main._save(); open("player"))
	Ui.text(self, "HIS MOVES", Rect2(48, 220, 400, 30), 20, Ui.DIM); var cols := 3; var tall := ceili(float(Touch.MOVES.size()) / cols); var high := minf((s.y - 100.0 - 254.0) / tall, 58.0); var each := (w - 10.0 * (cols - 1)) / cols; var i := 0
	for k: String in Touch.MOVES:
		var on: bool = t.has[k]; var p := Ui.box(self, Rect2(48 + (each + 10) * (i % cols), 254 + high * (i / cols), each, high - 6), Color(1, 1, 1, 0.93) if on else Color(0.02, 0.025, 0.04, 0.75), 2); Ui.text(p, Touch.MOVES[k], Rect2(18, 0, each - 90, high - 6), 24, Ui.INK if on else Color(0.8, 0.84, 0.9), "Bold"); Ui.text(p, "ON" if on else "OFF", Rect2(each - 78, 0, 60, high - 6), 22, Color(0.85, 0.27, 0.05) if on else Color(0.6, 0.65, 0.72), "Bold", HORIZONTAL_ALIGNMENT_RIGHT); _hit("move " + k, p, func(): t.has[k] = not t.has[k]; main._save(); open("player")); i += 1
	_back_key(s)

func _settings(s: Vector2) -> void:
	_ground(s, "school", 0.62); _tag("SETTINGS"); var w := minf(s.x - 96.0, 900.0)
	_pick("CAMERA IN A MATCH", ["SIDE", "CLOSE"], int(main.eye == 7), Rect2(48, 130, w, 108), func(i): main.look_from(7 if i else 2, null, true); open("settings"))
	_pick("SOUND", ["SOUND ON", "SOUND OFF"], int(main.quiet), Rect2(48, 262, w, 108), func(i): main.quiet = i == 1; main._hush(); main._save(); open("settings"))
	_pick("BEFORE A MATCH", ["FULL INTRO", "SHORT INTRO"], int(main.short), Rect2(48, 394, w * 0.44, 108), func(i): main.short = i == 1; main._save(); open("settings")); _pick("STUDIO, PRESS, SCENES", ["NONE", "HIGHLIGHTS", "ALL"], main.show_.wants, Rect2(48 + w * 0.46, 394, w * 0.54, 108), func(i): main.show_.wants = i; main._save(); open("settings"))
	_pick("FRAME RATE ON THE SCREEN", ["HIDE", "SHOW"], int(main.shows_rate), Rect2(48, 520, w * 0.49, 92), func(i): main.shows_rate = i == 1; main._save(); open("settings")); _pick("ON THE STREET THEY WEAR", ["STREET CLOTHES", "THE KIT"], int(main.kits), Rect2(48 + w * 0.51, 520, w * 0.49, 92), func(i): main.kits = i == 1; main._save(); open("settings"))
	_key("MOVES", Rect2(s.x - 738, 32, 340, 56), open.bind("player"), false, "MOVES AND STYLE"); _key("NAMES", Rect2(s.x - 388, 32, 340, 56), func(): _club_ = ""; open("names"), false, "RENAME CLUBS AND MEN")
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
	var g := 6.0; var left := w * 0.66; var c := (left - g * 4) / 5.0; var top := 138.0; var h := (s.y - 100.0 - top - g * 7) / 8.0; Ui.text(self, "CLUBS", Rect2(48, 102, left, 32), 22, Ui.DIM, "SemiBold"); var i := 0
	for n: String in all + ["YOUR MEN", "PLAYERS 1", "PLAYERS 2"]:
		var on := n == _club_; var p := Ui.bar(self, Rect2(48 + (c + g) * (i % 5), top + (h + g) * (i / 5), c, h), Ui.GOLD if on else Color(Ui.NAVY, 0.95), Color(1.0, 0.68, 0.0) if on else Color(Ui.NAVY, 0.9)); Ui.text(p, n, Rect2(10, 0, c - 14, h), 21, Ui.NAVY if on else Color.WHITE, "Bold"); i += 1; _hit("club " + n, p, _of.bind(n))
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
	if f.on and f.contest is Manager and not f.watched: list += [["SUBSTITUTION", open.bind("bench")]]
	list += [["MOVES", open.bind("player")], ["QUIT: REALLY?" if _sure and f.contest else "QUIT", _quit]]; var y := (s.y - 82.0 * list.size()) / 2.0 + 30.0
	for i in list.size(): var k := str(list[i][0]); var p := _bar(k.get_slice(":", 0), Rect2(s.x - (640 if i == 0 else 580), y + 82 * i, 640 if i == 0 else 580, 74), "", list[i][1], i == 0); if ":" in k: Ui.text(p, k.get_slice(": ", 1), Rect2(300, 14, 230, 44), 28, Ui.GOLD, "Bold", HORIZONTAL_ALIGNMENT_RIGHT)
	if f.contest: Ui.text(self, "Quit now and this match is lost.", Rect2(48, s.y - 74, 600, 40), 25, Color.WHITE, "Medium")
