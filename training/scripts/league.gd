class_name League extends Control
## The league he plays alone against the game: four divisions of six teams, everybody once against everybody. The first two go up, the last one goes down.
## His own matches are played on the court; the others are drawn by lot, by how good the teams are. All names are made up.
const DIVISIONS := ["STREET LEAGUE", "DISTRICT LEAGUE", "CITY LEAGUE", "NATIONAL LEAGUE"]
const EASY := [0.1, 0.38, 0.66, 0.92] ## how good they are in each
const TEAMS := [["DUST ROAD", "TIN ROOF", "BUS STOP BOYS", "CORNER SHOP", "RED CLAY"], ["MARKET LANE", "RAILSIDE", "NIGHT SHIFT", "BRIDGE END", "WATER TOWER"], ["ROOFTOP KINGS", "COPPER LANE", "FLOODLIGHT", "SIXTH STREET", "THE FOUNDRY"], ["CAGE MASTERS", "IRON CURB", "BLACK TARMAC", "GOLDEN HOUR", "LAST BUS HOME"]]
const SHIRTS := [[Color(0.52, 0.045, 0.05), Color(0.75, 0.75, 0.74)], [Color(0.72, 0.72, 0.70), Color(0.05, 0.05, 0.055)], [Color(0.62, 0.20, 0.02), Color(0.05, 0.05, 0.055)], [Color(0.05, 0.05, 0.055), Color(0.05, 0.05, 0.055)], [Color(0.22, 0.05, 0.30), Color(0.72, 0.72, 0.70)]]
const YOU := "BOLA 27"
const FILE := "user://league.cfg"
var file := FILE if OS.has_feature("mobile") else "" ## the checks give it one of their own
var main
var division := 0
var round_ := 0
var rows := [] ## for each team, he first: [won, drawn, lost, scored, let in]
var stars := 0
var titles := 0
var season := 1
var one := false
var said := "" ## what the last match brought
var ended := "" ## the season is over: what it brought
var dice := RandomNumberGenerator.new()
var _table := Label.new()
var _cols: Array[Label] = []
var _side := Label.new()
var _head := Label.new()
var _keys := {}

func _init(m) -> void: main = m; dice.randomize(); _fresh()
func _fresh() -> void:
	rows = []; round_ = 0; ended = ""
	for i in 6: rows.append([0, 0, 0, 0, 0])
func name_of(i: int) -> String: return YOU if i == 0 else TEAMS[division][i - 1]
func level(i: int) -> float: return clampf(EASY[division] + 0.05 * (i - 3), 0.0, 1.0)
func points(i: int) -> int: return rows[i][0] * 3 + rows[i][1]
## Everybody once against everybody: the first stands still, the others go round.
func pairs(r: int) -> Array:
	var ring := [0]; for k in 5: ring.append((k + r) % 5 + 1)
	return [[ring[0], ring[5]], [ring[1], ring[4]], [ring[2], ring[3]]]
func rival() -> int: return pairs(round_)[0][1]
func order() -> Array:
	var o := range(6); o.sort_custom(func(a, b):
		var x := [points(a), rows[a][3] - rows[a][4], rows[a][3]]; var y := [points(b), rows[b][3] - rows[b][4], rows[b][3]]; return x > y if x != y else a < b)
	return o

func _book(a: int, b: int, x: int, y: int) -> void:
	for q in [[a, x, y], [b, y, x]]: var r: Array = rows[q[0]]; r[0 if q[1] > q[2] else 1 if q[1] == q[2] else 2] += 1; r[3] += q[1]; r[4] += q[2]

## His match is over: the table, his stars, and at the end of the season up or down.
func finish(mine: int, theirs: int) -> void:
	if ended != "" or round_ > 4: return
	var got := (3 if mine > theirs else 1 if mine == theirs else 0) + int(mine > theirs and theirs == 0) + int(mine > theirs and mine >= 3); stars += got
	said = "%s\n%s %d - %d %s\n%s" % ["YOU WON" if mine > theirs else "A DRAW" if mine == theirs else "YOU LOST", YOU, mine, theirs, name_of(rival()), "+%d STARS" % got if got != 1 else "+1 STAR"]
	_book(0, rival(), mine, theirs); var p := pairs(round_)
	for k in [1, 2]: var a: int = p[k][0]; var b: int = p[k][1]; _book(a, b, _lot(level(a) - level(b)), _lot(level(b) - level(a)))
	round_ += 1
	if round_ == 5:
		var place := order().find(0) + 1
		if place == 1: titles += 1
		if place <= 2 and division < 3: ended = "UP"
		elif place == 6 and division > 0: ended = "DOWN"
		else: ended = "STAY"
	store()
func _lot(by: float) -> int:
	var n := 0
	for i in 6: n += int(dice.randf() < 0.36 + by * 0.6)
	return n

func next_season() -> void:
	division = clampi(division + (1 if ended == "UP" else -1 if ended == "DOWN" else 0), 0, 3); season += 1; said = ""; _fresh(); store()

func store() -> void:
	if file == "": return
	var c := ConfigFile.new(); for k in ["division", "round_", "rows", "stars", "titles", "season", "one", "ended", "said"]: c.set_value("league", k, get(k))
	if c.save(file + ".new") == OK: DirAccess.rename_absolute(file + ".new", file) # never half a file
func fetch() -> void:
	var c := ConfigFile.new(); if file == "" or c.load(file) != OK: return
	var r = c.get_value("league", "rows", []); if not (r is Array and r.size() == 6 and r.all(func(x): return x is Array and x.size() == 5 and x.all(func(n): return n is int))): return
	rows = r; division = clampi(int(c.get_value("league", "division", 0)), 0, 3); round_ = clampi(int(c.get_value("league", "round_", 0)), 0, 5); stars = maxi(int(c.get_value("league", "stars", 0)), 0); titles = maxi(int(c.get_value("league", "titles", 0)), 0); season = maxi(int(c.get_value("league", "season", 1)), 1)
	one = bool(c.get_value("league", "one", false)); said = str(c.get_value("league", "said", "")); ended = str(c.get_value("league", "ended", "")); if round_ == 5 and ended not in ["UP", "DOWN", "STAY"]: ended = "STAY"

# --- the page
func build() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; visible = false; var veil := ColorRect.new(); veil.color = Color(0.02, 0.035, 0.05, 0.94); veil.set_anchors_preset(PRESET_FULL_RECT); add_child(veil)
	var page := Control.new(); page.set_anchors_preset(PRESET_CENTER); page.offset_left = -600; page.offset_right = 600; page.offset_top = -340; page.offset_bottom = 340; add_child(page)
	_put(page, _head, Vector2(0, 0), Vector2(1200, 60), 38)
	for i in 8: var l := Label.new(); _cols.append(l); _put(page, l, Vector2([0, 40, 330, 385, 440, 495, 550, 630][i], 84), Vector2(290 if i == 1 else 70, 470), 26); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if i == 1 else HORIZONTAL_ALIGNMENT_RIGHT; l.add_theme_constant_override("line_spacing", 22)
	_cols[0].size.x = 28; _put(page, _side, Vector2(760, 84), Vector2(440, 400), 28); _side.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for d in [["PLAY", Vector2(760, 570), Vector2(440, 100), 38], ["MODE", Vector2(330, 570), Vector2(400, 100), 24], ["CLOSE", Vector2(0, 570), Vector2(300, 100), 28]]:
		var p := Panel.new(); p.position = d[1]; p.size = d[2]; p.add_theme_stylebox_override("panel", main._round(Color(0.16, 0.5, 0.25, 0.95) if d[0] == "PLAY" else Color(1, 1, 1, 0.1), 20)); page.add_child(p); var l := Label.new(); _put(p, l, Vector2.ZERO, d[2], d[3]); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; l.text = d[0]; p.set_meta("label", l); _keys[d[0]] = p
	fetch()
func _put(on: Control, l: Label, at: Vector2, big: Vector2, high: int) -> void: l.position = at; l.size = big; l.add_theme_font_size_override("font_size", high); on.add_child(l)

func open() -> void:
	visible = true; _head.text = "%s   SEASON %d        STARS %d%s" % [DIVISIONS[division], season, stars, "   TITLES %d" % titles if titles else ""]
	var t := ["", "TEAM", "P", "W", "D", "L", "+/-", "PTS"]; var n := 0
	for i in order(): n += 1; var r: Array = rows[i]; var c := [str(n), ("> " if i == 0 else "") + name_of(i), str(r[0] + r[1] + r[2]), str(r[0]), str(r[1]), str(r[2]), "%+d" % (r[3] - r[4]), str(points(i))]; for k in 8: t[k] += "\n" + c[k]
	for k in 8: _cols[k].text = t[k]
	var next := "NEXT MATCH, %d OF 5\n%s\n%s" % [round_ + 1, name_of(rival()), ["EASY", "FAIR", "STRONG", "VERY STRONG"][mini(int(level(rival()) * 4.0), 3)]] if ended == "" else ""
	if ended != "": var place := order().find(0) + 1; next = "SEASON OVER: YOU FINISHED %s\n%s" % [["1ST", "2ND", "3RD", "4TH", "5TH", "6TH"][place - 1], "UP TO THE " + DIVISIONS[division + 1] if ended == "UP" else "DOWN TO THE " + DIVISIONS[division - 1] if ended == "DOWN" else "CHAMPIONS OF THE LAND!" if place == 1 and division == 3 else "YOU STAY IN THE " + DIVISIONS[division]]
	_side.text = (said + "\n\n" if said != "" else "") + next + ("\n\nThe first two go up%s." % ("" if division == 0 else ", the last one goes down") if ended == "" and division < 3 else "")
	(_keys.PLAY.get_meta("label") as Label).text = "PLAY" if ended == "" else "NEXT SEASON"; (_keys.MODE.get_meta("label") as Label).text = "YOU PLAY AS\n" + ("ONE PLAYER" if one else "THE WHOLE TEAM")

func touch(p: Vector2) -> void:
	for k in _keys:
		if not (_keys[k] as Panel).get_global_rect().has_point(p): continue
		if k == "CLOSE":
			visible = false
			if main.fives.on and main.fives.phase == "done": main._start(4)
		elif k == "MODE": one = not one; store(); open()
		elif ended != "": next_season(); open()
		else: visible = false; main.play_league()
		return
