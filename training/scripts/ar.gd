class_name Ar extends Node3D
## What television puts into the ground before a match, as if it stood there: the cup they play for, the flags or the emblems of both sides, their names in solid letters; and for one man his number, his name and what he is best at.
## Everything is put together from who plays and what for, and taken away again afterwards.
var age := 0.0
var high := 5.0 ## how high the highest of it is
var _mats := []
var _turns: Node3D
var _plate := false ## a shield has a back that is not for showing: it swings instead of turning round
var _floor: ShaderMaterial
var _grows := [] ## [node, how high in the end, from when]

func clear() -> void:
	for c in get_children(): remove_child(c); c.queue_free()
	_mats = []; _turns = null; _floor = null; _grows = []; age = 0.0; visible = false
func _mat(kind: int) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://ar.gdshader"); m.set_shader_parameter("kind", kind); m.set_shader_parameter("rise", 0.0); _mats.append(m); return m
func _put(mesh: Mesh, m: Material, at: Vector3, on: Node3D = self) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = mesh; n.material_override = m; n.position = at; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.extra_cull_margin = 2.0; on.add_child(n); return n
## Solid letters, standing. big: how high a capital letter is.
func letters(what: String, at: Vector3, big: float, front: Color, side: Color, wide := 99.0, deep := 0.22) -> MeshInstance3D:
	var t := TextMesh.new(); t.font = Ui.font("Bold"); t.font_size = 72; t.text = what; t.pixel_size = big / 50.0; t.depth = big * deep; t.curve_step = 2.0; t.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	var w := Ui.font("Bold").get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1, 72).x * t.pixel_size; if w > wide: t.pixel_size *= wide / w; t.depth *= wide / w
	var m := _mat(1); m.set_shader_parameter("face", front); m.set_shader_parameter("side", side); var n := _put(t, m, at); n.position.y -= t.get_aabb().position.y; return n
func cup(name_: String, at: Vector3, tall: float) -> void:
	var s: Node = (load("res://assets/ar/%s.glb" % name_) as PackedScene).instantiate(); var mi: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]; var box := mi.mesh.get_aabb(); _turns = Node3D.new(); _turns.position = at; add_child(_turns); _plate = name_ in ["cup0", "cup1", "street"]
	var n := _put(mi.mesh, _mat(0), Vector3.ZERO, _turns); n.scale = Vector3.ONE * tall / box.size.y; n.position.y = -box.position.y * n.scale.y; s.free()
func flag(k: String, at: Vector3, big: Vector2) -> void: # on a mast, its middle where it is said
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); const A := 22; const B := 8
	for i in A + 1: for j in B + 1: st.set_uv(Vector2(float(i) / A, float(j) / B)); st.set_normal(Vector3.BACK); st.add_vertex(Vector3((float(i) / A - 0.5) * big.x, (0.5 - float(j) / B) * big.y, 0))
	for i in A: for j in B: var o := i * (B + 1) + j; for q in [o, o + B + 1, o + 1, o + 1, o + B + 1, o + B + 2]: st.add_index(q)
	var m := _mat(2); m.set_shader_parameter("tex", Ui.flag(k)); _put(st.commit(), m, at)
	var pole := CylinderMesh.new(); pole.top_radius = 0.045; pole.bottom_radius = 0.06; pole.height = at.y + big.y * 0.5 + 0.25; pole.radial_segments = 10; var g := _mat(1); g.set_shader_parameter("side", Color(0.85, 0.86, 0.9)); g.set_shader_parameter("face", Color(0.85, 0.86, 0.9)); _put(pole, g, Vector3(at.x - big.x * 0.5 - 0.05, pole.height * 0.5, at.z))
func emblem(t: Texture2D, at: Vector3, big: float, edge: Color) -> void: # cut out of a thick plate
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); const MANY := 12
	for l in MANY + 1:
		var z := (float(l) / MANY - 1.0) * big * 0.11; st.set_color(Color(1.0 if l == MANY else 0.0, float(l) / MANY, 0)); st.set_normal(Vector3.BACK)
		for q in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]: st.set_uv(q); st.add_vertex(Vector3((q.x - 0.5) * big, (0.5 - q.y) * big, z))
	var m := _mat(3); m.set_shader_parameter("tex", t); m.set_shader_parameter("part", Vector4(4.0 / 512, 132.0 / 384, 252.0 / 512, 380.0 / 384)); m.set_shader_parameter("side", edge); _put(st.commit(), m, at)
func ground(at: Vector3, big: Vector2, a: Color, b: Color, shadow := Vector2.ONE) -> void:
	var q := QuadMesh.new(); q.size = big; q.orientation = PlaneMesh.FACE_Y; _floor = ShaderMaterial.new(); _floor.shader = load("res://ar_floor.gdshader"); _floor.set_shader_parameter("a", a); _floor.set_shader_parameter("b", b); _floor.set_shader_parameter("spread", shadow); _put(q, _floor, at + Vector3(0, 0.02, 0))

static func ink(o: Dictionary) -> Color: return Club.bright(o.shirt)
static func _on(c: Color) -> Color: return Color.WHITE if c.get_luminance() < 0.55 else Ui.NAVY
## Both sides and what it is about. prize: a cup by name, or "" for none.
func meet(u: Dictionary, r: Dictionary, line: String, prize: String) -> void:
	clear(); visible = true; high = 6.4; ground(Vector3(0, 0, -1.0), Vector2(17.0, 17.0), ink(u), ink(r), Vector2(0.9, 0.55))
	if prize: cup(prize, Vector3(0, 0, -1.6), 4.3)
	else: letters("VS", Vector3(0, 0.0, -1.6), 2.6, Ui.GOLD, Color(0.55, 0.30, 0.02))
	for i in 2:
		var o: Dictionary = [u, r][i]; var x := -5.1 if i == 0 else 5.1; var kit: Dictionary = o.kit if o.has("kit") else Kit.side(o); var k: String = kit.get("flag", ""); var c := ink(o)
		if k: flag(k, Vector3(x, 3.75, -2.2), Vector2(4.3, 2.9))
		else:
			var t := Emblem.cloth(get_tree().root, kit.emblem, "", ""); if t: emblem(t, Vector3(x, 3.35, -2.0), 3.3, c.darkened(0.45))
		letters(str(o.name), Vector3(x * 1.02, 0, 0.1), 1.05, Color.WHITE, c, 4.6)
	var b := line.split("·"); letters(b[0].strip_edges(), Vector3(0, 0, 3.9), 0.40, Ui.GOLD, Color(0.50, 0.28, 0.02), 9.0)
## One man: he stands at `at`. best: [[word, 0..99]...]
func star(at: Vector3, number: int, name_: String, c: Color, best: Array) -> void:
	clear(); visible = true; high = 3.4; ground(at + Vector3(0, 0, -0.3), Vector2(8.0, 8.0), c, c, Vector2(0.5, 0.4)); letters(str(number), at + Vector3(-1.75, 0, -1.9), 2.7, Color.WHITE, c, 2.9); letters(name_, at + Vector3(-0.85, 0, 1.0), 0.40, Color.WHITE, c, 2.9, 0.3)
	for i in best.size():
		var x := 1.05 + 0.72 * i; var h: float = 0.35 + 1.9 * clampf((best[i][1] - 40.0) / 57.0, 0.05, 1.0); var b := BoxMesh.new(); b.size = Vector3(0.42, h, 0.42); var m := _mat(1); m.set_shader_parameter("face", c); m.set_shader_parameter("side", c.darkened(0.25)); _put(b, m, at + Vector3(x, h * 0.5, -1.3))
		letters(str(int(best[i][1])), at + Vector3(x, h + 0.06, -1.25), 0.34, Ui.GOLD, Color(0.5, 0.28, 0.02)); letters(str(best[i][0]), at + Vector3(x, 0.03, -0.80), 0.15, Color.WHITE, Ui.NAVY, 0.68)
func _process(dt: float) -> void:
	if not visible: return
	age += dt; var k := clampf(age / 0.75, 0.0, 1.0); var up := 99.0 if k >= 1.0 else high * (1.0 - pow(1.0 - k, 2.2)); for m: ShaderMaterial in _mats: m.set_shader_parameter("rise", up); m.set_shader_parameter("shine", -9.0 + (age - 1.1) * 13.0 if age > 1.1 else -99.0)
	if _turns: _turns.rotation.y = 0.65 * cos(age * 1.1) if _plate else 0.5 - 0.9 * age
	if _floor: _floor.set_shader_parameter("age", age)
