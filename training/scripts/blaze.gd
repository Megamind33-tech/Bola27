class_name Blaze extends Node3D
## Fire for the big moments: shells over the open roof, fountains of sparks beside the tunnel and along the far line, flares and coloured smoke in the hands of the supporters. Each sort is one draw; nothing is drawn while nothing burns.
const SHELLS := 12
const JETS := 6
const FLARES := 12
const HUES := [Color(1.0, 0.16, 0.10), Color(1.0, 0.66, 0.16), Color(0.24, 0.95, 0.36), Color(0.26, 0.48, 1.0), Color(0.86, 0.26, 1.0), Color(1.0, 0.92, 0.80)]
var clock := 10.0
var spots := [[], []] ## where a flare may burn: among ours, among theirs
var jets_at := []
var open := false ## the sky is over it
var dark := 0.0 ## how dark it is there, 0 in the afternoon
var _sets := []; var _ends := [0.0, 0.0, 0.0]; var _next := [0, 0, 0]; var _ink := [Color.RED, Color.BLUE]; var _plan := []; var _flash := 0.0; var _was := -1.0
var _luck := RandomNumberGenerator.new(); var _place: Place

func _init(place: Place, open_: bool, dark_: float, day: float) -> void:
	_place = place; open = open_; dark = dark_; _luck.seed = 31; var sh: Shader = load("res://blaze.gdshader")
	for k in 3:
		var mt := ShaderMaterial.new(); mt.shader = sh; mt.set_shader_parameter("what", k); mt.set_shader_parameter("day", day); mt.set_shader_parameter("puff", Pic.of("res://assets/venue/smoke.png")); mt.render_priority = 2
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = _quads([[190, 14, 1, 5, 0], [260, 0, 2, 6, 1], [7, 0, 2, 15, 0]][k]); mm.instance_count = [SHELLS, JETS, FLARES][k]; mm.custom_aabb = AABB(Vector3(-90, -5, -70), Vector3(180, 120, 140))
		for i in mm.instance_count: mm.set_instance_transform(i, Transform3D()); mm.set_instance_custom_data(i, Color(-100, -99, 1, 0)); mm.set_instance_color(i, Color.WHITE)
		var q := MultiMeshInstance3D.new(); q.multimesh = mm; q.material_override = mt; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; q.visible = false; add_child(q); _sets.append([mm, mt, q])
## So many sparks, pieces of a tail, lights, puffs, lights on the floor.
func _quads(many: Array) -> ArrayMesh:
	var v := PackedVector3Array(); var c := PackedFloat32Array(); var x := PackedInt32Array(); var d := RandomNumberGenerator.new(); d.seed = 4; var order := [3, 4, 2, 0, 1] # smoke first, fire over it
	for part: int in order:
		for i in int(many[part]):
			var n := v.size(); var r := [d.randf(), d.randf(), d.randf()]; if part in [1, 2, 3]: r[0] = (i + 0.5 if part != 1 else float(i)) / float(many[part])
			for e in [Vector3(-1, 0, 0), Vector3(1, 0, 0), Vector3(1, 1, 0), Vector3(-1, 1, 0)]: v.append(e); c.append_array([r[0], r[1], r[2], float(part)])
			for k in [0, 1, 2, 0, 2, 3]: x.append(n + k)
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_CUSTOM0] = c; a[Mesh.ARRAY_INDEX] = x; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); return m
func dress(a: Color, b: Color) -> void: _ink = [_hot(a), _hot(b)]
func _hot(c: Color) -> Color: return Color(0.9, 0.9, 0.92) if c.s < 0.25 and c.v > 0.3 else Color(1.0, 0.12, 0.07) if c.s < 0.25 else Color.from_hsv(c.h, minf(c.s * 1.05, 0.95), 1.0) # fire has no dark colours
func _burn(k: int, at: Vector3, c: Color, q: Color, till: float) -> void:
	var s: Array = _sets[k]; var mm: MultiMesh = s[0]; var i: int = _next[k]; _next[k] = (i + 1) % mm.instance_count; mm.set_instance_transform(i, Transform3D(Basis(), at)); mm.set_instance_color(i, c); mm.set_instance_custom_data(i, q); _ends[k] = maxf(_ends[k], till); s[2].visible = true
var say := Callable() ## who plays the sounds
func _say(n: String, loud: float, high := 1.0) -> void: if say.is_valid(): say.call(n, loud, high)

## A shell that climbs now and bursts there in a moment.
func shell(at: Vector3, kind: int, hue: Color, far := 12.0, ago := 0.0) -> void: # ago: it has been in the air for so long already
	var at_ := clock + 1.25 - ago; _burn(0, at, hue, Color(at_, kind, _luck.randf() * 9.0, far), at_ + 7.25); _say("rise", -19.0); var loud := _luck.randf_range(-7.0, -3.5)
	_plan.append([at_, func(): _flash = 1.0]); _plan.append([at_ + 0.11, func(): _say("boom%d" % (_luck.randi() % 3), loud)]); if kind == 2: _plan.append([at_ + 1.1, func(): _say("crackle", -11.0)])
## Shells for so long, from behind the roofs.
func show_(long: float, who := -1, every := 0.5) -> void:
	if not open: return
	var t := 0.0; var n := 0
	while t < long:
		var k := n; var hue: Color = _ink[who] if who >= 0 and k % 2 == 0 else HUES[_luck.randi() % HUES.size()]; var kind: int = [0, 0, 3, 1, 0, 2][k % 6]; if kind == 1: hue = HUES[1]
		var at := Vector3([-24.0, 9.0, -7.0, 25.0, 0.0, 17.0, -15.0][k % 7] + _luck.randf_range(-4, 4), _luck.randf_range(40, 56), _luck.randf_range(-40, -28)); _plan.append([clock + t, func(): shell(at, kind, hue, _luck.randf_range(12.0, 18.0))]); t += every * _luck.randf_range(0.6, 1.5); n += 1
## Fountains: two at the mouth of the tunnel, or all along the far side.
func jets(long: float, all: bool, high := 9.5) -> void:
	if jets_at.is_empty(): return
	for i in (jets_at.size() if all else mini(2, jets_at.size())): var d := 0.0 if not all else 0.09 * absi(i / 2); _burn(1, jets_at[i], Color.WHITE, Color(clock + d, clock + d + long, high, i * 1.7), clock + long + 4.5)
	_say("fizz", -12.0)
## Flares among the supporters of one side; where it is light, smoke alone is what is seen.
func flares(side: int, many: int, long: float) -> void:
	var at: Array = spots[side].duplicate(); var hue: Color = _ink[side]
	for n in mini(many, at.size()):
		var i := _luck.randi() % at.size(); var wait := _luck.randf_range(0.0, 1.6); var smoke := dark < 0.3 or n % 3 == 2
		_burn(2, at[i], hue, Color(clock + wait, clock + wait + long * _luck.randf_range(0.8, 1.1), (-1.25 if smoke else 1.0) * _luck.randf_range(0.9, 1.15), _luck.randf() * 9.0), clock + wait + long * 1.1 + 8.0); at.remove_at(i)
func goal(i: int) -> void: jets(2.6, true); flares(i, 3, 9.0)
func win(i: int) -> void: jets(4.0, true, 11.0); flares(i, 6, 16.0); if dark > 0.3: show_(9.0, i, 0.5)
func rest() -> void: # everything out at once
	_plan = []; _flash = 0.0; for k in 3: _ends[k] = 0.0; var mm: MultiMesh = _sets[k][0]; for i in mm.instance_count: mm.set_instance_custom_data(i, Color(-100, -99, 1, 0))
func _process(dt: float) -> void:
	clock += dt
	for q in _plan.duplicate(): if clock >= q[0]: _plan.erase(q); q[1].call()
	for k in 3:
		var on: bool = clock < _ends[k]; if on: _sets[k][1].set_shader_parameter("clock", clock)
		if _sets[k][2].visible != on: _sets[k][2].visible = on
	if _flash > 0.0 or _was >= 0.0: # a shell lights the men for an instant
		if _was < 0.0: _was = _place.env.ambient_light_energy
		_flash = maxf(_flash - dt * 3.4, 0.0); _place.env.ambient_light_energy = _was + 0.35 * _flash * _flash; if _flash == 0.0: _was = -1.0
