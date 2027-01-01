class_name Studio extends RefCounted
## Where the owner designs his club: the shirt, the emblem, the name. On the left a real footballer of his turns round in what he has chosen.
const PARTS := [["SHIRT", "shirt"], ["PATTERN", "second"], ["EDGES", "trim"], ["SHORTS", "shorts"], ["SOCKS", "socks"], ["NUMBERS", "ink"]]
const PAINTS := [["GROUND", "a"], ["SECOND", "b"], ["SIGN", "c"], ["RIM", "r"]]
var menu: Menu
var room := "SHIRT"
var part := 0
var tint := 2
var view: SubViewport
var man: Runner
var cam: Camera3D
var _pic: TextureRect
var _badge: Emblem
var _turn := -0.35

func _init(m: Menu) -> void: menu = m
func club() -> Club: return menu.main.club
func _stand() -> void: # a small world of its own, made when it is first needed
	view = SubViewport.new(); view.own_world_3d = true; view.size = Vector2i(560, 720); view.transparent_bg = true; view.msaa_3d = Viewport.MSAA_4X; menu.main.add_child(view); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.80, 0.87, 1.0); e.ambient_light_energy = 0.62; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new(); we.environment = e; view.add_child(we)
	for q in [[Vector3(-35, -40, 0), Color(1.0, 0.95, 0.88), 1.55], [Vector3(-20, 150, 0), Color(0.7, 0.82, 1.0), 0.8]]: var l := DirectionalLight3D.new(); l.rotation_degrees = q[0]; l.light_color = q[1]; l.light_energy = q[2]; view.add_child(l)
	cam = Camera3D.new(); view.add_child(cam); cam.fov = 21.0; cam.position = Vector3(0, 1.22, 5.0); cam.look_at_from_position(cam.position, Vector3(0, 0.95, 0)); cam.current = true
	for q in Ground.KITS: if not Looks.KITS.has(q): Looks.KITS[q] = Ground.KITS[q]
	man = Runner.new(); man.face = club().plays[3]; man.number = Club.NUMBER[3]; man.looks = "home"; view.add_child(man); man.see(0)
func leave() -> void:
	if view: view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_pic = null
func tick(dt: float) -> void:
	if view == null or _pic == null or not is_instance_valid(_pic): return
	_turn += dt * (0.22 if cos(_turn) > 0.75 or cos(_turn) < -0.8 else 1.1) # he lingers with his chest and his back to us
	man.step(dt); man.mind.facing = _turn; man.rotation.y = _turn; man.position = Vector3.ZERO; man.mind.pos = Vector3.ZERO; man.see(0)
func _wear() -> void:
	if man == null: return
	if man.face != club().plays[3]: man.recast(club().plays[3])
	club().against = Color(0, 0, 0, 0); club().wear(man, 3, club().plays[3], club().can(club().plays[3]), club().look())
func _set_(d: Dictionary, k: String, v: int) -> void: d[k] = v; club().store(); menu.open("club")

func page(s: Vector2) -> void:
	if view == null: _stand()
	var c := club(); _wear(); view.render_target_update_mode = SubViewport.UPDATE_ALWAYS; var low := s.y - 100.0; var wide := 380.0; var paint := Kit.ink(c.design.shirt); var hold := Ui.shade(menu, Rect2(48, 108, wide, low - 108), Ui.NAVY.lerp(paint, 0.25), Ui.NAVY); hold.clip_contents = true
	var big := Emblem.put(hold, c.emblem, Vector2(wide / 2.0 - 250, 40), 500.0); big.modulate = Color(1, 1, 1, 0.10); _pic = TextureRect.new(); _pic.texture = view.get_texture(); _pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; _pic.size = hold.size; _pic.mouse_filter = Control.MOUSE_FILTER_IGNORE; hold.add_child(_pic)
	_badge = Emblem.put(hold, c.emblem, Vector2(14, 12), 118.0, League.YOU)
	var x := 48.0 + wide + 18.0; var w := s.x - 48.0 - x; var g := 8.0; var each := (w - g * 3) / 4.0; var i := 0
	for k: String in ["SHIRT", "EMBLEM", "NAME", "SURPRISE ME"]:
		var on := k == room; var p := Ui.box(menu, Rect2(x + (each + g) * i, 108, each, 46), Ui.NAVY if on else Color.WHITE, 3); i += 1; Ui.text(p, k, Rect2(0, 0, each, 46), 27, Color.WHITE if on else Ui.NAVY, "Bold", HORIZONTAL_ALIGNMENT_CENTER); menu._hit("room " + k, p, func(): _dice() if k == "SURPRISE ME" else _enter(k))
	call("_" + room.to_lower(), Rect2(x, 164, w, low - 164))
func _enter(k: String) -> void: room = k; menu.told = ""; menu.open("club")
func _dice() -> void:
	var c := club(); var r := func(n: int) -> int: return randi() % n
	if room == "NAME": League.YOU = "%s %s" % [["CONCRETE", "SUNSET", "HARBOUR", "NORTHSIDE", "SOUTHSIDE", "MIDNIGHT", "RIVER", "GOLDEN", "IRON", "THUNDER"].pick_random().left(9), ["FC", "UTD", "XI", "27"].pick_random()]; League.YOU = Club.tidy(League.YOU)
	elif room == "EMBLEM":
		var e := c.emblem; for k in ["shape", "field", "sign", "a", "b", "c", "r"]: e[k] = r.call(Emblem.MOST[k])
		while Club._off(Kit.INKS[e.c], Kit.INKS[e.a]) < 0.5: e.c = r.call(20)
		while Club._off(Kit.INKS[e.b], Kit.INKS[e.c]) < 0.35: e.b = r.call(20)
		while Club._off(Kit.INKS[e.r], Kit.INKS[e.a]) < 0.4: e.r = [7, 16, 17, 19, 6].pick_random()
	else:
		var d := c.design; var own := range(Kit.DESIGNS.size()).filter(func(q): return c.has_cut(q)); d.design = own.pick_random(); d.shirt = r.call(20); d.second = r.call(20)
		while Club._off(Kit.INKS[d.second], Kit.INKS[d.shirt]) < 0.3: d.second = r.call(20)
		d.trim = [d.second, 16, 19].pick_random(); d.shorts = [d.shirt, d.second, 16, 19].pick_random(); d.socks = [d.shirt, d.second].pick_random(); d.font = r.call(3); d.ink = 19 if Kit.INKS[d.shirt].get_luminance() > 0.3 else 16
	c.store(); menu.open("club")
## Colours for one part of it: the parts above, twenty colours below.
func _inks(r: Rect2, parts: Array, now: int, d: Dictionary, pick: Callable) -> void:
	var g := 6.0; var n := parts.size(); var each := (r.size.x - g * (n - 1)) / n; var h := 40.0
	for i in n:
		var p := Ui.box(menu, Rect2(r.position.x + (each + g) * i, r.position.y, each, h), Ui.NAVY if i == now else Color.WHITE, 3); Ui.box(p, Rect2(8, 8, 24, 24), Kit.ink(d[parts[i][1]]), 3); Ui.text(p, parts[i][0], Rect2(38, 0, each - 39, h), 22 if each > 118 else 17, Color.WHITE if i == now else Ui.NAVY, "Bold"); menu._hit("part " + parts[i][0], p, func(): pick.call(i); menu.open("club"))
	var many := 20 if r.size.x > 1000.0 else 10; var rows := 20 / many; var w := (r.size.x - g * (many - 1)) / many; var high := (r.size.y - h - g * rows) / rows; var k: String = parts[now][1]
	for i in 20:
		var q := Rect2(r.position.x + (w + g) * (i % many), r.position.y + h + g + (high + g) * (i / many), w, high); if d[k] == i: Ui.box(menu, q.grow(3), Ui.GREEN, 5)
		var p := Ui.box(menu, q, Kit.ink(i), 3); menu._hit("ink " + Kit.WORDS[i], p, _set_.bind(d, k, i))
func _shirt(r: Rect2) -> void:
	var c := club(); var d := c.design; var g := 7.0; var top := r.size.y * 0.60; var w := (r.size.x - g * 9) / 10.0; var h := (top - g * 2) / 2.0
	for i in Kit.DESIGNS.size():
		var mine := c.has_cut(i); var p := Ui.box(menu, Rect2(r.position.x + (w + g) * (i % 10), r.position.y + (h + g) * (i / 10), w, h), Color.WHITE, 3); p.clip_contents = true; Ui.shade(p, Rect2(0, 0, w, h - 26), Color(0.84, 0.87, 0.92), Color(0.62, 0.68, 0.76)); var a := minf(w - 6, h - 32); var t := ColorRect.new(); t.position = Vector2((w - a) / 2.0, (h - 26 - a) / 2.0); t.size = Vector2.ONE * a; t.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(t)
		var m := ShaderMaterial.new(); m.shader = load("res://kitcut.gdshader"); m.set_shader_parameter("design", i); for q in ["shirt", "second", "trim"]: var v := Kit.ink(d[q]); m.set_shader_parameter(q, Vector3(v.r, v.g, v.b))
		t.material = m; Ui.text(p, Kit.DESIGNS[i], Rect2(2, h - 27, w - 4, 26), 17 if w > 85 else 13, Ui.NAVY, "Bold", HORIZONTAL_ALIGNMENT_CENTER)
		if not mine: var b := Ui.box(p, Rect2(w - 46, 3, 43, 25), Ui.NAVY, 3); menu._star(b, Vector2(11, 13), 7.0); Ui.text(b, str(Kit.COST[i]), Rect2(21, 0, 24, 25), 14, Color.WHITE, "Bold")
		if d.design == i: Ui.box(p, Rect2(0, h - 5, w, 5), Ui.GREEN, 0)
		menu._hit("cut " + Kit.DESIGNS[i], p, func(): menu.told = c.cut(i); menu.open("club"))
	var x := r.size.x - 150.0; var y := r.position.y + top + 4; _inks(Rect2(r.position.x, y, x - 10, r.size.y - top - 4), PARTS, part, d, func(i): part = i); var e := (r.size.y - top - 4 - g * 2) / 3.0
	for i in 3: var p := Ui.box(menu, Rect2(r.position.x + x, y + (e + g) * i, 150, e), Ui.NAVY if d.font == i else Color.WHITE, 3); Ui.text(p, Kit.FONTS[i], Rect2(0, 0, 150, e), 22, Color.WHITE if d.font == i else Ui.NAVY, "Bold", HORIZONTAL_ALIGNMENT_CENTER); menu._hit("font " + Kit.FONTS[i], p, _set_.bind(d, "font", i))
func _emblem(r: Rect2) -> void:
	var d := club().emblem; var g := 5.0; var tile := func(k: String, name_: String, i: int, q: Rect2) -> void:
		var on: bool = d[k] == i; var p := Ui.box(menu, q, Ui.NAVY if on else Color.WHITE, 3); var o := d.duplicate(); o[k] = i; var a := minf(q.size.x, q.size.y) - 6.0
		if k == "sign": o.shape = 11; o.r = 19 if not on else 16; o.c = 16 if not on else 7; o.a = 0
		elif k == "field": o.sign = d.sign
		Emblem.put(p, o, (q.size - Vector2.ONE * a) / 2.0, a); if on: Ui.box(p, Rect2(0, q.size.y - 4, q.size.x, 4), Ui.GREEN, 0)
		menu._hit(k + " " + name_, p, _set_.bind(d, k, i))
	var cols := 19 if r.size.x > 1000.0 else 14; var rows := ceili(56.0 / cols); var top := r.size.y * (0.40 if rows == 3 else 0.46); var w := (r.size.x - g * (cols - 1)) / cols; var h := (top - g * rows) / rows
	for i in 56: tile.call("sign", Emblem.SIGNS[i], i, Rect2(r.position + Vector2((w + g) * (i % cols), (h + g) * (i / cols)), Vector2(w, h)))
	var y := r.position.y + top + 4; var v := (r.size.x - g * 22 - 10) / 23.0; var hv := r.size.y * 0.17; if v < 42.0: v = (r.size.x - g * 11) / 12.0
	var one := v * 23 + g * 22 < r.size.x + 1; if not one: hv = r.size.y * 0.115
	for i in 12: tile.call("shape", Emblem.SHAPES[i], i, Rect2(r.position.x + (v + g) * i, y, v, hv))
	for i in 11: tile.call("field", Emblem.FIELDS[i], i, Rect2(r.position.x + (v + g) * i + ((v + g) * 12 + 10 if one else 0.0), y + (0.0 if one else hv + g), v, hv))
	y += (hv + g) * (1 if one else 2) + 4; _inks(Rect2(r.position.x, y, r.size.x, r.end.y - y), PAINTS, tint, d, func(i): tint = i)
func _name(r: Rect2) -> void:
	Ui.text(menu, "What is your club called? It goes on the chest, the emblem and the table.", Rect2(r.position.x, r.position.y + 4, r.size.x, 40), 26, Ui.SOFT, "Medium"); var e := LineEdit.new(); e.name = "type"; e.text = League.YOU; e.max_length = 12; e.position = r.position + Vector2(0, 54); e.size = Vector2(r.size.x, 92); e.add_theme_font_override("font", Ui.font("Bold")); e.add_theme_font_size_override("font_size", 62); e.add_theme_color_override("font_color", Ui.NAVY); e.add_theme_color_override("caret_color", Ui.GREEN); e.add_theme_color_override("font_selected_color", Color.WHITE); e.virtual_keyboard_enabled = true; e.context_menu_enabled = false
	for q in ["normal", "focus"]: var b := Ui.style(Color.WHITE, 3); b.content_margin_left = 22; b.border_width_bottom = 6; b.border_color = Ui.GREEN if q == "focus" else Color(Ui.NAVY, 0.3); e.add_theme_stylebox_override(q, b)
	e.text_changed.connect(func(t: String): var n := Club.tidy(t); League.YOU = n if n else "BOLA 27"; _badge.show_(club().emblem, League.YOU); club().store())
	e.text_submitted.connect(func(_t): e.release_focus(); menu.open("club")); e.focus_exited.connect(func(): _wear()); menu.add_child(e); menu._hit("TYPE", e, func(): e.grab_focus())
	Ui.text(menu, "Letters and figures, twelve at most. Touch the name to type.", Rect2(r.position.x, r.position.y + 152, r.size.x, 34), 22, Ui.SOFT, "Medium")
	Emblem.put(menu, club().emblem, Vector2(r.position.x + r.size.x / 2.0 - 125, r.position.y + 196), 250.0, League.YOU)
