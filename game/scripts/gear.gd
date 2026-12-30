extends RefCounted
## What officials carry and what stands round the pitch: flags, whistle, watches, spray, cards, corner flags.
static var _fist: Dictionary = {}
static var _closed: Mesh

static func paint(c: Color, rough := 0.6, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = rough; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if glow > 0.0: m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = glow
	return m

static func rod(r: float, h: float, m: Material, sides := 10) -> MeshInstance3D:
	var c := CylinderMesh.new(); c.top_radius = r; c.bottom_radius = r; c.height = h; c.radial_segments = sides; c.rings = 1; var x := MeshInstance3D.new(); x.mesh = c; x.material_override = m; x.layers = 2; return x

static func box(s: Vector3, m: Material) -> MeshInstance3D:
	var b := BoxMesh.new(); b.size = s; var x := MeshInstance3D.new(); x.mesh = b; x.material_override = m; x.layers = 2; return x

static func along(y: Vector3) -> Basis: ## a basis whose y runs along `y`
	y = y.normalized(); var x := y.cross(Vector3(0.1, 0.2, 0.97)).normalized(); return Basis(x, y, x.cross(y))

static func on(p: Node3D, bone: String, t: Transform3D) -> Node3D:
	var h := BoneAttachment3D.new(); h.bone_name = bone; p.body.add_child(h); var n := Node3D.new(); n.transform = t; h.add_child(n); return n

## The right hand of the footballer's body closed round a stick (art/extras.py fist).
static func close_hand(p: Node3D, body_mesh: MeshInstance3D) -> void:
	p._shut = true
	if _fist.is_empty(): _fist = (load("res://assets/athlete/fist.json") as JSON).data
	if _closed == null:
		var src := body_mesh.mesh as ArrayMesh; var a := src.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var at: Array = _fist.at; var by: Array = _fist.by; var where := {}
		for i in at.size(): where[Vector3i(Vector3(at[i][0], at[i][1], at[i][2]) * 1000.0)] = i
		var rest: Vector3 = p.body.get_bone_global_rest(12).origin
		for i in v.size():
			if v[i].x > rest.x + 0.03 or v[i].y > rest.y + 0.06: continue
			var c := Vector3i(v[i] * 1000.0); var hit := -1; var best := 0.0012
			for dx in [0, -1, 1]:
				for dy in [0, -1, 1]:
					for dz in [0, -1, 1]:
						var q: int = where.get(c + Vector3i(dx, dy, dz), -1)
						if q >= 0:
							var l := v[i].distance_to(Vector3(at[q][0], at[q][1], at[q][2]))
							if l < best: best = l; hit = q
			if hit >= 0: v[i] += Vector3(by[hit][0], by[hit][1], by[hit][2])
		a[Mesh.ARRAY_VERTEX] = v; var out := ArrayMesh.new(); out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, src.surface_get_format(0) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS); _closed = out
	body_mesh.mesh = _closed

static func grip() -> Transform3D:
	var c: Array = _fist.centre; var x: Array = _fist.axis; return Transform3D(along(Vector3(x[0], x[1], x[2])), Vector3(c[0], c[1], c[2]))

static func knuckles() -> Vector3: var x: Array = _fist.point; return Vector3(x[0], x[1], x[2])
static func thumb() -> Vector3: var x: Array = _fist.axis; return Vector3(x[0], x[1], x[2])

static func watch(p: Node3D, side_: int, strap: Color) -> void:
	var c := 5 + side_ * 4; var d: Vector3 = p.body.get_bone_rest(c + 3).origin; var dir := d.normalized(); var out := (Vector3(1.0 if side_ == 0 else -1.0, 0.35, -0.2)); out = (out - dir * out.dot(dir)).normalized()
	var n := on(p, ["loarm_L", "loarm_R"][side_], Transform3D(Basis(out.cross(dir), dir, out).orthonormalized(), d - dir * 0.030))
	var band := rod(0.0325, 0.021, paint(strap)); band.scale = Vector3(1.0, 1.0, 0.86); n.add_child(band)
	var face := box(Vector3(0.036, 0.040, 0.012), paint(Color(0.02, 0.02, 0.025), 0.25)); face.position = Vector3(0, 0, 0.031); n.add_child(face)
	var glass := box(Vector3(0.027, 0.030, 0.002), paint(Color(0.35, 0.75, 0.9), 0.2, 0.35)); glass.position = Vector3(0, 0, 0.038); n.add_child(glass)

## Headset: earpiece, arm and microphone at the corner of the mouth.
static func headset(p: Node3D) -> void:
	var n := on(p, "head", Transform3D.IDENTITY); var black := paint(Color(0.015, 0.015, 0.018), 0.4)
	var ear := rod(0.013, 0.012, black); ear.position = Vector3(-0.080, 0.070, 0.005); ear.rotation.z = PI / 2; n.add_child(ear)
	var a := Vector3(-0.082, 0.060, 0.012); var b := Vector3(-0.052, 0.012, 0.092); var arm := rod(0.0022, a.distance_to(b), black, 6); arm.transform = Transform3D(along(b - a), (a + b) * 0.5); n.add_child(arm)
	var mic := rod(0.0055, 0.014, black); mic.transform = Transform3D(along(b - a), b); n.add_child(mic)

static func referee(p: Node3D) -> Dictionary:
	var g := grip(); var hand := on(p, "hand_R", g); var got := {}
	var whistle := Node3D.new(); hand.add_child(whistle); var steel := paint(Color(0.03, 0.03, 0.035), 0.3)
	var barrel := rod(0.0085, 0.015, steel); barrel.rotation.x = PI / 2; barrel.position = Vector3(0, 0.040, 0); whistle.add_child(barrel); var mouth := box(Vector3(0.006, 0.020, 0.011), steel); mouth.position = Vector3(0.005, 0.053, 0); whistle.add_child(mouth)
	var cord := rod(0.0018, 0.10, paint(Color(0.9, 0.75, 0.05)), 6); cord.position = Vector3(0.006, -0.03, 0.012); whistle.add_child(cord); got.whistle = whistle
	var card := box(Vector3(0.075, 0.110, 0.003), StandardMaterial3D.new()); (card.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; card.position = Vector3(0, 0.085, 0); card.hide(); hand.add_child(card); got.card = card
	for s in 2: watch(p, s, Color(0.02, 0.02, 0.025) if s == 0 else Color(0.75, 0.1, 0.08))
	headset(p)
	var hip := on(p, "hips", Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(-0.158, 0.005, 0.045))) # foul spray in its holster
	var can := rod(0.019, 0.115, paint(Color(0.92, 0.93, 0.95), 0.3)); hip.add_child(can); var cap := rod(0.013, 0.022, paint(Color(0.05, 0.25, 0.75), 0.4)); cap.position.y = 0.068; hip.add_child(cap); var clip := rod(0.0215, 0.05, paint(Color(0.02, 0.02, 0.02), 0.8)); clip.position.y = -0.03; hip.add_child(clip)
	var pocket := box(Vector3(0.056, 0.020, 0.004), paint(Color(0.98, 0.84, 0.05), 0.8)); var ch := on(p, "chest", Transform3D(Basis(Vector3.RIGHT, -0.1), Vector3(0.072, 0.012, 0.128))); ch.add_child(pocket); pocket.hide(); return got

## Held low in a closed hand on a black handle, the way assistants carry it; the stick lies a little slantwise across the palm. Returns the cloth.
static func assistant(p: Node3D, i: int) -> Node3D:
	var g := grip(); var hand := on(p, "hand_R", g); var black := paint(Color(0.025, 0.025, 0.028), 0.85)
	var handle := rod(0.0125, 0.175, black, 14); handle.position.y = 0.012; hand.add_child(handle); var knob := rod(0.0155, 0.014, black, 14); knob.position.y = -0.078; hand.add_child(knob)
	var stick := rod(0.0060, 0.40, paint(Color(0.10, 0.10, 0.11), 0.4)); stick.position.y = 0.285; hand.add_child(stick)
	var cloth := flag(Color(0.93, 0.86, 0.04), Color(0.90, 0.13, 0.03), 0.38, 0.36, true); cloth.position.y = 0.115; hand.add_child(cloth); watch(p, 0, Color(0.02, 0.02, 0.025)); headset(p); cloth.set_instance_shader_parameter("at", float(i)); return cloth

## The cloth falls from its stick: down, and a little behind him.
static func hang(cloth: Node3D, facing: Vector3) -> void:
	var h := cloth.get_parent_node_3d().global_basis.orthonormalized(); var y := h.y; var fall := Vector3.DOWN - facing * 0.55 + facing.cross(Vector3.UP) * 0.35; fall = (fall - y * fall.dot(y)).normalized(); cloth.global_basis = Basis(fall, y, fall.cross(y))

## A cloth flag hanging from +y along its stick; it beats in the wind.
static func flag(a: Color, b: Color, w: float, h: float, checks := false) -> MeshInstance3D:
	var q := PlaneMesh.new(); q.size = Vector2(w, h); q.orientation = PlaneMesh.FACE_Z; q.center_offset = Vector3(w * 0.5, h * 0.5, 0); q.subdivide_width = 8; q.subdivide_depth = 3
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/flag.gdshader"); m.set_shader_parameter("one", a); m.set_shader_parameter("two", b); m.set_shader_parameter("width", w); m.set_shader_parameter("checks", checks)
	var x := MeshInstance3D.new(); x.mesh = q; x.material_override = m; x.layers = 2; x.extra_cull_margin = 0.3; return x

static func corner_flags(to: Node3D, one: Color, two: Color) -> void: ## the home club's colours
	for i in 4:
		var n := Node3D.new(); n.position = Vector3(-52.5 if i < 2 else 52.5, 0, 0.0 if i % 2 == 0 else 68.0); to.add_child(n)
		var pole := rod(0.016, 1.52, paint(Color(0.95, 0.95, 0.93), 0.4)); pole.position.y = 0.76; n.add_child(pole); var foot := rod(0.026, 0.10, paint(Color(0.05, 0.05, 0.05))); foot.position.y = 0.05; n.add_child(foot)
		var f := flag(one, two, 0.46, 0.34); f.position.y = 1.18; n.add_child(f); f.set_instance_shader_parameter("at", i * 1.7)
		var s := rod(0.016, 1.52, null, 6); var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/shadow.gdshader"); s.material_override = sm; s.position.y = 0.76; s.extra_cull_margin = 3.0; s.sorting_offset = -5.0; n.add_child(s); s.name = "Shade"

## Foam on the grass at a free kick: a ring round the ball and the line the wall must stand behind.
static func foam(ball: Vector3, goal: Vector3) -> MeshInstance3D:
	var d := goal - ball; d.y = 0; d = d.normalized(); var side := d.cross(Vector3.UP); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var strip := func(a: Vector3, b: Vector3, w: float, u: float, v: float):
		var n := (b - a).normalized().cross(Vector3.UP) * w * 0.5
		for t: Array in [[a - n, u, 0.0], [a + n, u, 1.0], [b + n, v, 1.0], [a - n, u, 0.0], [b + n, v, 1.0], [b - n, v, 0.0]]: st.set_uv(Vector2(t[1], t[2])); st.set_normal(Vector3.UP); st.add_vertex(t[0])
	for i in 20: strip.call(Vector3(cos(i * TAU / 20), 0, sin(i * TAU / 20)) * 0.17, Vector3(cos((i + 1) * TAU / 20), 0, sin((i + 1) * TAU / 20)) * 0.17, 0.045, i * 0.05, (i + 1) * 0.05)
	for i in 24: strip.call(d * 9.15 + side * (i / 24.0 - 0.5) * 4.6, d * 9.15 + side * ((i + 1) / 24.0 - 0.5) * 4.6, 0.085, 1.0 + i / 6.0, 1.0 + (i + 1) / 6.0)
	var x := MeshInstance3D.new(); x.mesh = st.commit(); x.position = Vector3(ball.x, 0.016, ball.z); var m := ShaderMaterial.new(); m.shader = load("res://shaders/foam.gdshader"); x.material_override = m; x.sorting_offset = -4.5; return x
