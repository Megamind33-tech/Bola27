extends Control
## Broadcast-style match display with a pad-like touch layout. Everything is drawn here; `g` is the match.
## Attack: south Pass, west Shoot, north Through, east Sprint. Defence: Press, Tackle, Switch, Sprint.
signal pressed(slot: String)
signal released(slot: String, power: float)
const SLOTS := {"south": Vector2(0, 1), "west": Vector2(-1, 0), "north": Vector2(0, -1), "east": Vector2(1, 0)}
const ATTACK := {"south": "Pass", "west": "Shoot", "north": "Through", "east": "Sprint"}
const DEFEND := {"south": "Press", "west": "Tackle", "north": "Switch", "east": "Sprint"}
const PAD := 62.0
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

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE

func spot(n: String) -> Vector2: return Vector2(size.x - 218 - safe, size.y - 196) + SLOTS[n] * 108.0
func held(n: String) -> bool: return n in _finger.values()

func let_go() -> void: _finger.clear(); stick = Vector2.ZERO; power = 0.0

func _input(e: InputEvent) -> void:
	if not visible or get_tree().paused or not (e is InputEventScreenTouch or e is InputEventScreenDrag): return
	var p: Vector2 = e.position
	if e is InputEventScreenDrag:
		if _finger.get(e.index) == "stick": _aim(p)
	elif e.pressed:
		for n in SLOTS:
			if p.distance_to(spot(n)) < PAD + 12.0 and not held(n):
				_finger[e.index] = n; pressed.emit(n)
				if n == "west" and g.owner_of_ball == g.me: power = 0.001
				return
		if p.x < size.x * 0.42 and p.y > size.y * 0.22 and not held("stick"): _finger[e.index] = "stick"; _origin = p; _aim(p)
	elif _finger.has(e.index):
		var n: String = _finger[e.index]; _finger.erase(e.index)
		if n == "stick": stick = Vector2.ZERO
		else: released.emit(n, power)
		if n == "west": power = 0.0

func _aim(p: Vector2) -> void:
	var d := p - _origin
	if d.length() > 110.0: _origin = p - d.limit_length(110.0); d = p - _origin
	stick = Vector2.ZERO if d.length() < 14.0 else d / 110.0

func _process(dt: float) -> void:
	if power > 0.0: power = minf(power + dt / 0.9, 1.0)
	queue_redraw()

func _text(f: Font, at: Vector2, w: float, s: String, px: int, c := Color.WHITE, al := HORIZONTAL_ALIGNMENT_CENTER) -> void: draw_string(f, at, s, al, w, px, c)

func _draw() -> void:
	if g == null or g.squad.is_empty(): return
	_score(); _radar(); _names()
	if DisplayServer.is_touchscreen_available() or OS.has_feature("mobile") or g.demo: _pad()

func _score() -> void:
	var x := 36.0 + safe; var y := 28.0; var h := 42.0
	draw_rect(Rect2(x, y, 82, h), Color(0.93, 0.94, 0.95)); _text(bold, Vector2(x, y + 32), 82, "%02d:%02d" % [int(g.clock) / 60, int(g.clock) % 60], 30, Color(0.05, 0.06, 0.08))
	draw_rect(Rect2(x + 82, y, 262, h), DARK)
	for s in 2:
		var tx := x + 82 + (0 if s == 0 else 172); draw_rect(Rect2(tx + (0 if s == 0 else 84), y, 6, h), g.COLOURS[s]); _text(bold, Vector2(tx + 4, y + 32), 82, g.CLUBS[s], 30)
	draw_rect(Rect2(x + 172, y, 82, h), Color(1, 1, 1, 0.10)); _text(bold, Vector2(x + 172, y + 32), 82, "%d  %d" % [g.score[0], g.score[1]], 32); draw_rect(Rect2(x + 212, y + 13, 2, 16), Color(1, 1, 1, 0.5))
	if g.banner != "":
		var c := size.x * 0.5; draw_rect(Rect2(c - 250, size.y * 0.70 - 72, 500, 60), DARK); draw_rect(Rect2(c - 250, size.y * 0.70 - 72, 8, 60), g.COLOURS[g.banner_side])
		_text(bold, Vector2(c - 226, size.y * 0.70 - 29), 230, g.banner, 40, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT); _text(body, Vector2(c - 60, size.y * 0.70 - 32), 290, g.banner_note, 26, Color(1, 1, 1, 0.8), HORIZONTAL_ALIGNMENT_RIGHT)

func _radar() -> void:
	var w := 210.0; var h := w * 68.0 / 105.0; var o := Vector2(size.x * 0.5 - w * 0.5, size.y - h - 22); var line := Color(1, 1, 1, 0.35)
	draw_rect(Rect2(o, Vector2(w, h)), Color(0.02, 0.07, 0.04, 0.42)); draw_rect(Rect2(o, Vector2(w, h)), line, false, 1.5); draw_line(o + Vector2(w * 0.5, 0), o + Vector2(w * 0.5, h), line, 1.5); draw_arc(o + Vector2(w, h) * 0.5, 18, 0, TAU, 32, line, 1.5, true)
	for s in [0.0, 1.0]: draw_rect(Rect2(o + Vector2(s * (w - 33), h * 0.5 - 40), Vector2(33, 80)), line, false, 1.5)
	var at := func(p: Vector3) -> Vector2: return o + Vector2(clampf((p.x + 52.5) / 105.0, 0, 1) * w, clampf(p.z / 68.0, 0, 1) * h)
	for p in g.squad:
		if p == g.me: draw_circle(at.call(p.position), 7.5, Color(1, 0.82, 0.2), false, 2.0, true)
		draw_circle(at.call(p.position), 4.5, Color(0.95, 0.97, 0.96) if p.side == 0 else Color(0.22, 0.42, 0.98), true, -1.0, true)
	draw_circle(at.call(g.sim.pos), 3.0, Color(1, 0.82, 0.2), true, -1.0, true)

func _names() -> void:
	var y := size.y - 26; var c := size.x * 0.5; var foe = g.nearest(1, g.sim.pos)
	for s in 2:
		var p = g.me if s == 0 else foe; var x := c - 128 - 190 if s == 0 else c + 128; var al := HORIZONTAL_ALIGNMENT_RIGHT if s == 0 else HORIZONTAL_ALIGNMENT_LEFT
		draw_string_outline(bold, Vector2(x, y - 14), "%d  %s" % [p.number, p.pname], al, 190, 27, 5, Color(0, 0, 0, 0.45)); _text(bold, Vector2(x, y - 14), 190, "%d  %s" % [p.number, p.pname], 27, Color.WHITE, al)
		var bw := 120.0; var bx := x + 190 - bw if s == 0 else x; draw_rect(Rect2(bx, y - 4, bw, 5), Color(0, 0, 0, 0.5)); draw_rect(Rect2(bx + (bw * (1 - p.stamina) if s == 0 else 0.0), y - 4, bw * p.stamina, 5), Color(0.45, 0.9, 0.5) if p.stamina > 0.35 else Color(0.95, 0.6, 0.2))
	var head: Vector3 = g.me.position + Vector3(0, 2.05, 0)
	if g.cam.is_position_behind(head) or g.view != "Broadcast": head = Vector3.INF
	else:
		var a: Vector2 = g.cam.unproject_position(head); draw_colored_polygon([a, a + Vector2(-9, -12), a + Vector2(9, -12)], Color(1, 0.82, 0.2))
		draw_string_outline(bold, a + Vector2(-90, -18), g.me.pname, HORIZONTAL_ALIGNMENT_CENTER, 180, 21, 4, Color(0, 0, 0, 0.5)); _text(bold, a + Vector2(-90, -18), 180, g.me.pname, 21)
		if g.next_up and not attacking: # the man Switch would give you
			var b: Vector2 = g.cam.unproject_position(g.next_up.position + Vector3(0, 2.05, 0)); draw_colored_polygon([b, b + Vector2(-7, -10), b + Vector2(7, -10)], Color(1, 1, 1, 0.55))
	if power > 0.0: # power bar beside the name plate, as on a broadcast pad game
		var r := Rect2(c - 318, y - 58, 190, 9); draw_rect(r, Color(0, 0, 0, 0.55)); r.size.x *= power; draw_rect(r, Color(0.4, 0.9, 0.45).lerp(Color(0.98, 0.3, 0.15), smoothstep(0.45, 0.95, power)))

func _pad() -> void:
	var on := held("stick"); var c := _origin if on else Vector2(206 + safe, size.y - 190)
	draw_circle(c, 104, Color(0, 0, 0, 0.12)); draw_arc(c, 104, 0, TAU, 72, Color(1, 1, 1, 0.45 if on else 0.25), 2, true)
	draw_circle(c + stick * 104.0, 40, Color(1, 1, 1, 0.42 if on else 0.18)); draw_arc(c + stick * 104.0, 40, 0, TAU, 48, Color(1, 1, 1, 0.6 if on else 0.35), 2, true)
	var names := (ATTACK if attacking else DEFEND).duplicate()
	if g.owner_of_ball == g.me:
		if g.set_piece == "throw": names = {"south": "Throw", "west": "Throw", "north": "Throw", "east": "Sprint"}
		elif g.me.holding: names = {"south": "Roll", "west": "Kick", "north": "Kick", "east": "Sprint"}
		elif g.crossing(g.me): names.north = "Cross"
		elif g.set_piece == "goalkick": names.north = "Long"
	for n: String in SLOTS:
		var p := spot(n); var d := held(n); draw_circle(p, PAD, Color(1, 1, 1, 0.30) if d else Color(0, 0, 0, 0.26)); draw_arc(p, PAD, 0, TAU, 64, Color(1, 1, 1, 0.95 if d else 0.5), 2.5, true)
		_icon(names[n], p + Vector2(0, -11)); draw_string_outline(body, p + Vector2(-PAD, 37), names[n], HORIZONTAL_ALIGNMENT_CENTER, PAD * 2, 22, 3, Color(0, 0, 0, 0.35)); _text(body, p + Vector2(-PAD, 37), PAD * 2, names[n], 22, Color(1, 1, 1, 0.95))

func _icon(n: String, p: Vector2) -> void:
	var w := Color(1, 1, 1, 0.92); var arrow := func(a: Vector2, b: Vector2) -> void:
		var d := (b - a).normalized(); var s := Vector2(-d.y, d.x); draw_line(a, b, w, 3, true); draw_colored_polygon([b + d * 6, b - d * 5 + s * 6.5, b - d * 5 - s * 6.5], w)
	match n:
		"Pass", "Roll", "Throw": draw_circle(p + Vector2(-17, 6), 6, w, true, -1, true); arrow.call(p + Vector2(-7, 6), p + Vector2(17, 6))
		"Through", "Cross", "Long", "Kick": draw_circle(p + Vector2(-17, 11), 6, w, true, -1, true); draw_line(p + Vector2(2, -14), p + Vector2(2, -4), w, 3); draw_line(p + Vector2(2, 9), p + Vector2(2, 17), w, 3); arrow.call(p + Vector2(-9, 8), p + Vector2(18, -5))
		"Shoot": draw_polyline([p + Vector2(-19, 15), p + Vector2(-19, -10), p + Vector2(19, -10), p + Vector2(19, 15)], w, 3); draw_circle(p + Vector2(8, 1), 5.5, w, true, -1, true)
		"Sprint": for i in 3: draw_polyline([p + Vector2(-16 + i * 12, -8), p + Vector2(-7 + i * 12, 2), p + Vector2(-16 + i * 12, 12)], w, 3, true)
		"Press": arrow.call(p + Vector2(-20, 3), p + Vector2(-6, 3)); arrow.call(p + Vector2(20, 3), p + Vector2(6, 3))
		"Tackle": draw_line(p + Vector2(-19, -5), p + Vector2(3, 11), w, 4, true); draw_line(p + Vector2(3, 11), p + Vector2(5, 3), w, 4, true); draw_circle(p + Vector2(14, 9), 5.5, w, true, -1, true)
		"Switch": arrow.call(p + Vector2(-15, -3), p + Vector2(13, -3)); arrow.call(p + Vector2(15, 9), p + Vector2(-13, 9))
