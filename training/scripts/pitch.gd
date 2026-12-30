class_name Pitch extends Node3D
## The ground: grass, white lines, and the shadows on it. Made to cost a phone as little as possible.
static var shade: ShaderMaterial

func _init(sun: Vector3) -> void:
	shade = ShaderMaterial.new(); shade.shader = load("res://shade.gdshader"); shade.render_priority = 1; shade.set_shader_parameter("sun", sun)
	var g := MeshInstance3D.new(); var pl := PlaneMesh.new(); pl.size = Vector2(240, 200); pl.subdivide_width = 11; pl.subdivide_depth = 9; g.mesh = pl; var gm := ShaderMaterial.new(); gm.shader = load("res://grass.gdshader"); gm.set_shader_parameter("tex", load("res://assets/grass.jpg")); g.material_override = gm; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(g)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); _path(st, [Vector2(-52.5, -34), Vector2(52.5, -34), Vector2(52.5, 34), Vector2(-52.5, 34)], true); _path(st, [Vector2(0, -34), Vector2(0, 34)], false)
	var round := []; for i in 72: round.append(Vector2.from_angle(TAU * i / 72) * 9.15)
	_path(st, round, true)
	for s in [-1.0, 1.0]: _path(st, [Vector2(52.5 * s, -20.16), Vector2(36 * s, -20.16), Vector2(36 * s, 20.16), Vector2(52.5 * s, 20.16)], false)
	var m := MeshInstance3D.new(); m.mesh = st.commit(); var lm := ShaderMaterial.new(); lm.shader = load("res://line.gdshader"); m.material_override = lm; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)

func _path(st: SurfaceTool, p: Array, closed: bool) -> void:
	var n := p.size(); var half := 0.3
	for i in (n if closed else n - 1):
		var a: Vector2 = p[i]; var b: Vector2 = p[(i + 1) % n]; var d := (b - a).normalized(); var o := d.orthogonal() * half
		if n < 9: a -= d * (0.06 if closed or i > 0 else 0.0); b += d * (0.06 if closed or i < n - 2 else 0.0)
		for q in [[a, -half], [b, -half], [a, half], [b, -half], [b, half], [a, half]]: st.set_uv(Vector2(q[1], 0)); var e: Vector2 = q[0] + o * signf(q[1]); st.add_vertex(Vector3(e.x, 0, e.y))

## Everything under this node throws its shadow on the ground.
static func cast(on: Node) -> void:
	for m: MeshInstance3D in on.find_children("*", "MeshInstance3D", true, false): if m.visible and not m.has_meta("small") and (m.material_override != null or m.skin != null): m.material_overlay = shade
