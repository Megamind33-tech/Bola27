class_name Led extends Node3D
## Everything that shines round a court: the boards with the adverts, the big screens and what is thrown on the floor of a hall. Before a match they show who plays, after a goal who has scored.
const BIG := Vector2i(768, 432)
static var _board: ShaderMaterial
static func board() -> ShaderMaterial: # one for all boards: they change together
	if _board == null: _board = ShaderMaterial.new(); _board.shader = load("res://board.gdshader"); _board.set_shader_parameter("ads", Pic.of("res://assets/venue/ads.png"))
	return _board
var wall := ShaderMaterial.new() ## of every big screen
var floor_ := MeshInstance3D.new()
var poster := ShaderMaterial.new() ## the same words printed, on the walls of a tunnel
var screens := [] ## where they stand: [middle, where it looks, how big]
var mode := 0 ## 0 adverts, 1 the two sides, 2 a goal
var age := 0.0
var bright := 1.0
var _light := ShaderMaterial.new()
var _pages: SubViewport
var _us := {}
var _them := {}
var _for := ""
var _shown := ""
var _said := ["", "", 0, 0, "0:00"]
var _by := 0
var _who := ""
var _face := -1
var _ad := 0

func _ready() -> void:
	wall.shader = load("res://screen.gdshader"); poster.shader = load("res://poster.gdshader"); _light.shader = load("res://show.gdshader"); var m := _plane(Vector2(Fives.L + 2.0, Fives.B + 2.0)); floor_.mesh = m; floor_.material_override = _light; floor_.position.y = 0.02; floor_.visible = false; floor_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(floor_)
	if DisplayServer.get_name() == "headless": return
	_pages = _view(BIG); wall.set_shader_parameter("show", _pages.get_texture())
static func _plane(h: Vector2) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); for q in [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]: st.set_uv(Vector2(q[0], q[1]) * h); st.add_vertex(Vector3(q[0] * h.x, 0, q[1] * h.y))
	return st.commit()
func _view(big: Vector2i) -> SubViewport: var v := SubViewport.new(); v.size = big; v.disable_3d = true; v.transparent_bg = true; v.render_target_update_mode = SubViewport.UPDATE_ONCE; add_child(v); return v

## Who plays today. Their boards and emblems are drawn once.
func call_(u: Dictionary, r: Dictionary, firm := "") -> void:
	_us = u; _them = r; board().set_shader_parameter("friend_", Brand.ALL.keys().find(firm) + 1 if Brand.ALL.has(firm) else -1); _shown = ""; var key := "%s|%s|%s|%s" % [u.name, r.name, u.shirt, r.shirt]
	if _pages == null or key == _for: return
	_for = key; var v := _view(Vector2i(1024, 512)); var root := Control.new(); v.add_child(root)
	for k in 4:
		var o: Dictionary = [u, r][k % 2]; var c := _ink(o); var p := Ui.box(root, Rect2(0, 128 * k, 1024, 128), c.darkened(0.25), 0); Ui.bar(p, Rect2(-40, 0, 700, 128), c, c.darkened(0.35), 0.0, 60.0); p.clip_contents = true; var n: String = Names.said(o.name) if k < 2 else "GOAL!"
		Menu._mark(p, o, Rect2(60, 29, 96, 70)); Ui.text(p, n, Rect2(200, -6, 800, 134), 104 if n.length() < 13 else 82, Kit.over(c), "Bold"); if k > 1: Menu._mark(p, o, Rect2(480, 29, 96, 70)); Ui.text(p, n, Rect2(620, -6, 400, 134), 104, Color.WHITE, "Bold")
	_keep(v, "team", [board(), poster])
	var w := _view(Vector2i(1024, 512)); var two := Control.new(); w.add_child(two)
	for k in 2:
		var o: Dictionary = [u, r][k]
		if o.get("nation", ""): Menu._flag(two, o.nation, Rect2(512 * k + 30, 106, 452, 300))
		else: Emblem.put(two, Kit.side(o).emblem, Vector2(512 * k + 6, 6), 500.0)
	_keep(w, "crest", [_light]); _light.set_shader_parameter("one", _ink(u)); _light.set_shader_parameter("two", _ink(r))
static func _ink(o: Dictionary) -> Color: return Club.bright(o.shirt)
func _keep(v: SubViewport, as_: String, on: Array) -> void:
	await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw
	if not is_instance_valid(v): return
	var i := v.get_texture().get_image(); v.queue_free(); if i == null or i.is_empty(): return
	i.convert(Image.FORMAT_RGBA8); i.fix_alpha_edges(); i.generate_mipmaps(); var t := ImageTexture.create_from_image(i); for m: ShaderMaterial in on: m.set_shader_parameter(as_, t)

func sides() -> void: _go(1)
func goal(by: int, who: String, face: int, x := 0, y := 0) -> void: _said[2] = x; _said[3] = y; _by = by; _who = who; _face = face; board().set_shader_parameter("which", by); _go(2)
func plain() -> void: _go(0)
func _go(m: int) -> void: mode = m; age = 0.0; board().set_shader_parameter("mode", m if _for else 0); board().set_shader_parameter("age", 0.0); _shown = ""
func tell(a: String, b: String, x: int, y: int, clock: int) -> void: _said = [a, b, x, y, "%d:%02d" % [clock / 60, clock % 60]]; _ad = clock / 12; if mode == 1 and clock > 5: plain()
func glow(k: float) -> void: # when the hall goes dark the camera opens wider: what shines must not
	bright = k; board().set_shader_parameter("gain", 0.9 * k); wall.set_shader_parameter("gain", k); _light.set_shader_parameter("gain", k)
func beam(at: float) -> void: floor_.visible = at >= 0.0 and _for != ""; _light.set_shader_parameter("age", at)
func _process(dt: float) -> void:
	if mode: age += dt; board().set_shader_parameter("age", age)
	if mode == 2 and age > 7.0: plain()
	if _pages == null or screens.is_empty() or _us.is_empty(): return
	var page := "%d|%d" % [mode, int(age / 1.5) % 3 if mode == 1 else 0] if mode else "%s" % [_said + [_ad]]
	if page != _shown: _shown = page; _draw_()
func _draw_() -> void:
	for c in _pages.get_children(): _pages.remove_child(c); c.queue_free()
	var on := Control.new(); _pages.add_child(on); var s := Vector2(BIG); _pages.render_target_update_mode = SubViewport.UPDATE_ONCE; var k := int(age / 1.5) % 3
	if mode == 1 and k < 2 or mode == 2:
		var i := k if mode == 1 else _by; var o: Dictionary = [_us, _them][i]; var c := _ink(o); Ui.shade(on, Rect2(Vector2.ZERO, s), c, c.darkened(0.72)); Ui.bar(on, Rect2(430, 0, 500, s.y), Color(1, 1, 1, 0.10), Color(1, 1, 1, 0.0), 160.0, 160.0)
		if mode == 1:
			if o.get("nation", ""): Menu._flag(on, o.nation, Rect2(224, 50, 320, 212))
			else: Emblem.put(on, Kit.side(o).emblem, Vector2(244, 12), 280.0)
			Ui.text(on, o.name, Rect2(0, 292, s.x, 130), 118, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER)
		else:
			if _face >= 0: Ui.portrait(on, _face, Vector2(430, 20), 412.0, Kit.side(o))
			Ui.text(on, "GOAL!", Rect2(34, 40, 480, 200), 190, Color.WHITE, "Bold"); Ui.text(on, _who, Rect2(38, 240, 440, 100), 84, Ui.GOLD, "Bold"); Ui.text(on, "%d - %d" % [_said[2], _said[3]], Rect2(38, 330, 300, 90), 76, Color.WHITE, "Bold")
		return
	Ui.shade(on, Rect2(Vector2.ZERO, s), Color(0.05, 0.10, 0.24), Color(0.015, 0.025, 0.065)); var vs := mode == 1
	for i in 2:
		var o: Dictionary = [_us, _them][i]; var c := _ink(o); var x := 24.0 + 486.0 * i; Ui.box(on, Rect2(0.0 if i == 0 else s.x - 14.0, 0, 14, 336), c, 0)
		if o.get("nation", ""): Menu._flag(on, o.nation, Rect2(x + 28, 52, 178, 118))
		else: Emblem.put(on, Kit.side(o).emblem, Vector2(x + 22, 12), 190.0)
		Ui.text(on, o.name, Rect2(x - 4, 206, 242, 60), 44, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER)
	Ui.text(on, "VS" if vs else "%d - %d" % [_said[2], _said[3]], Rect2(254, 30, 260, 180), 150, Color.WHITE, "Bold", HORIZONTAL_ALIGNMENT_CENTER); Ui.text(on, "TODAY" if vs else _said[4], Rect2(254, 206, 260, 80), 66, Ui.GOLD, "Bold", HORIZONTAL_ALIGNMENT_CENTER)
	var t := TextureRect.new(); var a := AtlasTexture.new(); a.atlas = Pic.of("res://assets/venue/ads.png"); a.region = Rect2(0, 128 * (_ad % 16), 1024, 128); t.texture = a; t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.position = Vector2(0, 336); t.size = Vector2(768, 96); on.add_child(t)

## A screen there, looking that way, in a black frame.
func screen(on: Node3D, at: Vector3, way: float, big: Vector2, paint: Material) -> void:
	var n := Node3D.new(); n.position = at; n.rotation.y = way; on.add_child(n); var q := QuadMesh.new(); q.size = big; var m := MeshInstance3D.new(); m.mesh = q; m.position.z = 0.02; m.material_override = wall; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(m); screens.append([at, Vector3(sin(way), 0, cos(way)), big])
	if paint: var b := MeshInstance3D.new(); var x := BoxMesh.new(); x.size = Vector3(big.x + 0.16, big.y + 0.16, 0.22); b.mesh = x; b.position.z = -0.10; b.material_override = paint; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(b)
