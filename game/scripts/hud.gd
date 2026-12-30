extends Control
## Broadcast-style match display with a pad-like touch layout. Everything is drawn here; `g` is the match.
## Four buttons in the arc of the right thumb, the most used ones nearest to it. Hold to weight a kick; flick Pass or Through up to loft it.
## Without the ball: hold Press to close down and tackle, flick it up to hunt as a team, hold Keeper (the Through button) to bring him out. Two quick taps on Dash knock the ball ahead.
## A career goalkeeper: he holds his angle by himself, Dive (with the stick to the side) makes the save, Rush brings him off his line.
## With the ball: flick Dash sideways for step-overs, up to lift the ball.
signal pressed(slot: String)
signal released(slot: String, power: float, flick: Vector2)
signal dashed
const Fixture := preload("res://scripts/fixture.gd")
const SLOTS := {"south": Vector2(-0.98, 0.10), "west": Vector2(0.10, -1.02), "north": Vector2(-0.86, -0.92), "east": Vector2(0.06, 0.06), "far": Vector2(-1.80, -0.36)}
const SIZE := {"south": 62.0, "west": 60.0, "north": 60.0, "east": 76.0, "far": 54.0}
const ATTACK := {"south": "Pass", "west": "Shoot", "north": "Through", "east": "Dash", "far": "Lob"}
const DEFEND := {"south": "Press", "west": "Slide", "north": "Keeper", "east": "Dash", "far": "Switch"}
const KEEPS := {"south": "Rush", "west": "Dive", "east": "Dash"} ## the goalkeeper of a career as one
const DARK := Color(0.035, 0.045, 0.06, 0.88)
var bold: Font = load("res://assets/ui/BarlowCondensed-Bold.ttf")
var body: Font = load("res://assets/ui/BarlowCondensed-Medium.ttf")
var g: Node
var stick := Vector2.ZERO
var power := 0.0
var attacking := true
var safe := 0.0
var _finger := {}
var _origin := Vector2.ZERO
var _from := {}                ## where each button finger landed
var _way := {}                 ## and how far it has moved
var _charge := ""
var _last_dash := -9.0
var _time := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE

func spot(n: String) -> Vector2: return Vector2(size.x - 128 - safe, size.y - 128) + SLOTS[n] * 158.0
func held(n: String) -> bool: return n in _finger.values()

func busy() -> bool: return _finger.values().any(func(n: String) -> bool: return n != "stick" and n != "east")
func let_go() -> void: _finger.clear(); _charge = ""; stick = Vector2.ZERO; power = 0.0

func _input(e: InputEvent) -> void:
	if not visible or get_tree().paused or not (e is InputEventScreenTouch or e is InputEventScreenDrag): return
	var p: Vector2 = e.position
	if e is InputEventScreenDrag:
		if _finger.get(e.index) == "stick": _aim(p)
		elif _from.has(e.index): _way[e.index] = p - _from[e.index]
	elif e.pressed:
		for n in SLOTS:
			if p.distance_to(spot(n)) < SIZE[n] + 12.0 and not held(n):
				_finger[e.index] = n; _from[e.index] = p; _way[e.index] = Vector2.ZERO; pressed.emit(n)
				if n == "east":
					if _time - _last_dash < 0.30: dashed.emit()
					_last_dash = _time
				elif attacking and (g.owner_of_ball == g.me or g.owner_of_ball == null): power = 0.001; _charge = n
				return
		if p.x < size.x * 0.42 and p.y > size.y * 0.22 and not held("stick"): _finger[e.index] = "stick"; _origin = p; _aim(p)
	elif _finger.has(e.index):
		var n: String = _finger[e.index]; _finger.erase(e.index)
		if n == "stick": stick = Vector2.ZERO
		else:
			var w: Vector2 = _way.get(e.index, Vector2.ZERO); released.emit(n, power if n == _charge else 0.0, w.normalized() if w.length() > 30.0 else Vector2.ZERO)
			if n == _charge: power = 0.0; _charge = ""

func _aim(p: Vector2) -> void:
	var d := p - _origin
	if d.length() > 110.0: _origin = p - d.limit_length(110.0); d = p - _origin
	stick = Vector2.ZERO if d.length() < 14.0 else d / 110.0

func _process(dt: float) -> void:
	_time += dt
	if power > 0.0: power = minf(power + dt / 0.9, 1.0)
	queue_redraw()

func _text(f: Font, at: Vector2, w: float, s: String, px: int, c := Color.WHITE, al := HORIZONTAL_ALIGNMENT_CENTER) -> void: draw_string(f, at, s, al, w, px, c)

func _draw() -> void:
	if g == null or g.squad.is_empty(): return
	_score()
	if not g.at_penalty(): _radar(); _marks()
	if DisplayServer.is_touchscreen_available() or OS.has_feature("mobile") or g.demo: _pad()

func _score() -> void:
	var x := 36.0 + safe; var y := 28.0; var h := 42.0
	draw_rect(Rect2(x, y, 82, h), Color(0.93, 0.94, 0.95)); _text(bold, Vector2(x, y + 32), 82, g.log.clock_text(), 30, Color(0.05, 0.06, 0.08))
	draw_rect(Rect2(x + 82, y, 262, h), DARK)
	if g.s.size() > 13 and g.s[13] > 3.0: # the referee counts the keeper's last five seconds on his fingers
		var c := Vector2(size.x * 0.5, 96); draw_circle(c, 38, DARK, true, -1.0, true); draw_arc(c, 34, -PI / 2, -PI / 2 + TAU * (8.0 - g.s[13]) / 5.0, 40, Color(0.96, 0.76, 0.12), 5.0, true); _text(bold, c + Vector2(-38, 14), 76, str(ceili(8.0 - g.s[13])), 40, Color.WHITE)
	if g.log.added > 0: draw_rect(Rect2(x, y + h, 82, 32), Color(0.96, 0.76, 0.12)); _text(bold, Vector2(x, y + h + 25), 82, "+%d" % g.log.added, 25, Color(0.05, 0.06, 0.08))
	if not g.log.kicks.is_empty() or g.log.period == 4: _kicks(x + 82, y + h)
	for s in 2:
		var tx := x + 82 + (0 if s == Fixture.host else 172); draw_rect(Rect2(tx + (0 if s == Fixture.host else 84), y, 6, h), g.COLOURS[s]); _text(bold, Vector2(tx + 4, y + 32), 82, g.CLUBS[s], 30)
	draw_rect(Rect2(x + 172, y, 82, h), Color(1, 1, 1, 0.10)); _text(bold, Vector2(x + 172, y + 32), 82, "%d  %d" % [g.score[Fixture.host], g.score[1 - Fixture.host]], 32); draw_rect(Rect2(x + 212, y + 13, 2, 16), Color(1, 1, 1, 0.5))
	if g.banner != "":
		var c := size.x * 0.5; draw_rect(Rect2(c - 250, size.y * 0.20 - 72, 500, 60), DARK); draw_rect(Rect2(c - 250, size.y * 0.20 - 72, 8, 60), g.COLOURS[g.banner_side])
		_text(bold, Vector2(c - 226, size.y * 0.20 - 29), 230, g.banner, 40, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT); _text(body, Vector2(c - 60, size.y * 0.20 - 32), 290, g.banner_note, 26, Color(1, 1, 1, 0.8), HORIZONTAL_ALIGNMENT_RIGHT)

func _kicks(x: float, y: float) -> void: ## one dot a penalty: green in, red out
	draw_rect(Rect2(x, y, 262, 58), DARK)
	for s in 2:
		var mine: Array = g.log.kicks.filter(func(k: Array) -> bool: return k[0] == s); var from := maxi(mine.size() - 5, 0) if mine.size() > 5 else 0
		for i in 5: var c := Vector2(x + 24 + i * 25 + s * 116, y + 29); draw_circle(c, 8.5, Color(1, 1, 1, 0.18) if from + i >= mine.size() else Color(0.20, 0.76, 0.36) if mine[from + i][2] else Color(0.86, 0.16, 0.18), true, -1.0, true)

func _radar() -> void:
	var w := 210.0; var h := w * 68.0 / 105.0; var o := Vector2(size.x * 0.5 - w * 0.5, size.y - h - 22); var line := Color(1, 1, 1, 0.35)
	draw_rect(Rect2(o, Vector2(w, h)), Color(0.02, 0.07, 0.04, 0.42)); draw_rect(Rect2(o, Vector2(w, h)), line, false, 1.5); draw_line(o + Vector2(w * 0.5, 0), o + Vector2(w * 0.5, h), line, 1.5); draw_arc(o + Vector2(w, h) * 0.5, 18, 0, TAU, 32, line, 1.5, true)
	for s in [0.0, 1.0]: draw_rect(Rect2(o + Vector2(s * (w - 33), h * 0.5 - 40), Vector2(33, 80)), line, false, 1.5)
	var e := -1.0 if g.flipped else 1.0; var at := func(q: Vector3) -> Vector2: var p := Vector3(q.x * e, 0, 34.0 + (q.z - 34.0) * e); return o + Vector2(clampf((p.x + 52.5) / 105.0, 0, 1) * w, clampf(p.z / 68.0, 0, 1) * h)
	for p in g.squad:
		if p == g.me: draw_circle(at.call(p.position), 7.5, Color(1, 0.82, 0.2), false, 2.0, true)
		draw_circle(at.call(p.position), 4.5, g.COLOURS[p.side], true, -1.0, true)
	draw_circle(at.call(g.sim.pos), 3.0, Color(1, 0.82, 0.2), true, -1.0, true)

## The man you control (his ring lies on the grass, see main.gd): name, stamina and arrow over his head, and the weight of the kick on the grass beneath him.
func _marks() -> void:
	if g.view != "Broadcast": return
	var gold := Color(1, 0.82, 0.2); var me = g.me
	if not g.cam.is_position_behind(me.position):
		_tag(me, gold, true)
		var foe = g.nearest(1, g.sim.pos)
		if (foe.position - g.sim.pos).length() < 9.0 and (g.cam.unproject_position(foe.position) - g.cam.unproject_position(me.position)).length() > 90.0: _tag(foe, Color(1, 1, 1, 0.8), false)
		if g.next_up and not attacking and Fixture.only < 0: # the man Switch would give you
			var b: Vector2 = g.cam.unproject_position(g.next_up.position + Vector3(0, 2.05, 0)); draw_colored_polygon([b, b + Vector2(-8, -11), b + Vector2(8, -11)], Color(1, 1, 1, 0.7))
		if power > 0.0:
			var at: Vector2 = g.cam.unproject_position(me.position) + Vector2(-48, 20); draw_rect(Rect2(at - Vector2(2, 2), Vector2(100, 11)), Color(0, 0, 0, 0.6))
			for i in 24: if i < power * 24.0: draw_rect(Rect2(at + Vector2(i * 4, 0), Vector2(3, 7)), Color(0.40, 0.90, 0.45).lerp(Color(0.98, 0.30, 0.15), smoothstep(0.45, 0.95, i / 24.0)))

func _tag(p, c: Color, mine: bool) -> void:
	var a: Vector2 = g.cam.unproject_position(p.position + Vector3(0, 2.05, 0)); var px := 22 if mine else 18
	if mine:
		draw_colored_polygon([a, a + Vector2(-9, -12), a + Vector2(9, -12)], c); draw_rect(Rect2(a + Vector2(-27, -20), Vector2(54, 5)), Color(0, 0, 0, 0.6)); draw_rect(Rect2(a + Vector2(-26, -19), Vector2(52 * p.stamina, 3)), Color(0.45, 0.9, 0.5) if p.stamina > 0.35 else Color(0.98, 0.45, 0.2))
	draw_string_outline(bold, a + Vector2(-100, -26 if mine else -6), p.pname, HORIZONTAL_ALIGNMENT_CENTER, 200, px, 5, Color(0, 0, 0, 0.6)); _text(bold, a + Vector2(-100, -26 if mine else -6), 200, p.pname, px, Color.WHITE if mine else c)

## Facing a penalty: the goal as his keeper guards it, and where he will go. Hold the stick there when the ball is struck.
func _dive_pad() -> void:
	var on := held("stick"); var c := _origin if on else Vector2(206 + safe, size.y - 190); draw_circle(c, 104, Color(0, 0, 0, 0.12)); draw_arc(c, 104, 0, TAU, 72, Color(1, 1, 1, 0.45 if on else 0.25), 2, true); draw_circle(c + stick * 104.0, 40, Color(1, 1, 1, 0.42 if on else 0.18))
	var w := 330.0; var h := 110.0; var o := Vector2(size.x - w - 60 - safe, size.y - h - 70); draw_rect(Rect2(o - Vector2(18, 46), Vector2(w + 36, h + 64)), DARK); _text(bold, o + Vector2(0, -14), w, "Hold the stick where you will dive", 24)
	draw_line(o + Vector2(0, h), o, Color.WHITE, 5); draw_line(o, o + Vector2(w, 0), Color.WHITE, 5); draw_line(o + Vector2(w, 0), o + Vector2(w, h), Color.WHITE, 5)
	var d: Vector2i = g.dive(); var at := o + Vector2(w * (0.5 + d.x * 0.33), h * (0.30 if d.y > 0 else 0.72)); draw_rect(Rect2(at - Vector2(w / 6.0 - 4, h * 0.22), Vector2(w / 3.0 - 8, h * 0.44)), Color(1, 0.82, 0.2, 0.55)); draw_circle(at, 9, Color(1, 0.82, 0.2))

## Our own penalty: a mark in the goal mouth where it is meant to go, and one button.
func _spot_kick() -> void:
	var to: Vector2 = g.cam.unproject_position(g.pen_aim()); var r := 20.0 + 26.0 * maxf(power, 0.0); draw_arc(to, r, 0, TAU, 48, Color(0, 0, 0, 0.45), 6, true); draw_arc(to, r, 0, TAU, 48, Color(1, 0.82, 0.2, 0.95), 3, true); draw_circle(to, 4, Color(1, 0.82, 0.2))
	var p := spot("west"); draw_circle(p, SIZE.west, Color(1, 1, 1, 0.34) if held("west") else Color(0.03, 0.05, 0.07, 0.46), true, -1.0, true); draw_arc(p, SIZE.west, 0, TAU, 64, Color(1, 1, 1, 0.95), 2.5, true); _text(bold, p + Vector2(-SIZE.west, 9), SIZE.west * 2, "Shoot", 25, Color.WHITE)
	_text(bold, Vector2(size.x - 700 - safe, size.y - 40), 640, "Stick: side.  Hold Shoot: height and pace", 22, Color(1, 1, 1, 0.9), HORIZONTAL_ALIGNMENT_RIGHT)

func _pad() -> void:
	var on := held("stick"); var c := _origin if on else Vector2(206 + safe, size.y - 190)
	draw_circle(c, 104, Color(0, 0, 0, 0.12)); draw_arc(c, 104, 0, TAU, 72, Color(1, 1, 1, 0.45 if on else 0.25), 2, true)
	draw_circle(c + stick * 104.0, 40, Color(1, 1, 1, 0.42 if on else 0.18)); draw_arc(c + stick * 104.0, 40, 0, TAU, 48, Color(1, 1, 1, 0.6 if on else 0.35), 2, true)
	if g.facing_penalty(): _dive_pad(); return
	if g.taking_penalty(): _spot_kick(); return
	if g.at_penalty(): return
	if g._reset > 0.0 or g.set_piece in ["corner", "freekick", "goalkick", "throw"] and g.owner_side() != 0: return # nothing to press: the ball is out of play and theirs to bring back, or the goal is being cheered
	var names := (ATTACK if attacking else DEFEND).duplicate(); var flicks := {"south": [0], "north": [0], "east": [0, 1, 3]} if attacking else {"south": [0]}
	if g.owner_of_ball == g.me:
		if g.set_piece == "kickoff": names = {"south": "Pass"}; flicks = {}
		elif g.set_piece == "throw": names = {"south": "Throw", "west": "Throw", "north": "Throw", "east": "Dash", "far": "Throw"}; flicks = {}
		elif g.me.holding: names = {"south": "Roll", "west": "Kick", "north": "Kick", "east": "Dash", "far": "Kick"}; flicks = {}
		elif g.set_piece == "corner": names.north = "Cross"; names.west = "Cross"; flicks = {}
		elif g.set_piece == "goalkick": names.north = "Long"; names.west = "Long"; flicks = {}
		elif g.clearing(g.me): names.west = "Clear"
	if Fixture.only >= 0: # one man: he cannot be switched or send the keeper out, but he can shout for the ball
		if not attacking: names.erase("far"); names.erase("north")
		if not attacking and Fixture.only == 0: names = KEEPS; flicks = {}
		elif g.calling(): names = {"south": "Call", "east": "Dash"}; flicks = {}
	for n: String in SLOTS:
		if not names.has(n): continue
		var p := spot(n); var d := held(n); var r: float = SIZE[n]; draw_circle(p, r, Color(1, 1, 1, 0.34) if d else Color(0.03, 0.05, 0.07, 0.46), true, -1.0, true); draw_arc(p, r, 0, TAU, 64, Color(1, 1, 1, 0.95 if d else 0.55), 2.5, true)
		var px := 28 if n == "east" else 25; draw_string_outline(bold, p + Vector2(-r, px * 0.34), names[n], HORIZONTAL_ALIGNMENT_CENTER, r * 2, px, 4, Color(0, 0, 0, 0.4)); _text(bold, p + Vector2(-r, px * 0.34), r * 2, names[n], px, Color(1, 1, 1, 0.97))
		for k in flicks.get(n, []): # small arrows: this button can be flicked that way
			var v := Vector2(0, -1).rotated(k * PI * 0.5); var side := Vector2(-v.y, v.x); var t := p + v * (r - 9.0); draw_colored_polygon([t + v * 5, t - v * 3 + side * 6, t - v * 3 - side * 6], Color(1, 1, 1, 0.8))
	if attacking and g.owner_of_ball == g.me and g.set_piece == "" and g.tricks < 2 and not g.me.holding and g.me.slot > 0 and not g.crossing(g.me): _text(bold, spot("south") + Vector2(-350, 8), 280, "Flick Dash sideways: step-over", 20, Color(1, 1, 1, 0.9), HORIZONTAL_ALIGNMENT_RIGHT)
	if attacking and g.owner_of_ball == g.me and g.set_piece == "" and g.crossing(g.me): _text(bold, spot("south") + Vector2(-230, 8), 160, "Flick up to cross", 20, Color(1, 1, 1, 0.9), HORIZONTAL_ALIGNMENT_RIGHT)
