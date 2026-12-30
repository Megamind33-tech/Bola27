extends Node3D
## Builds the pitch, main stand, sky and sun from repeatable modules.
const BAY := 8.0
## Four stands from the same 8 m bay: [name, bays, transform]. The main stand is the local shape itself.
const BAYS := 17
var sides := {}
var _at: Node3D
var _n := 13
const DATA := "res://assets/"
const SUN_DIR := Vector3(-0.4384, 0.7408, 0.5091)
var light_info: Dictionary
var _stain: Texture2D
var _live: Array[ShaderMaterial] = []
var night := true

func _ready() -> void:
	light_info = (load(DATA + "light.json") as JSON).data
	if night: light_info = light_info.night
	_stain = tex("stain.png")
	RenderingServer.global_shader_parameter_set("sun_dir", Vector4(SUN_DIR.x, SUN_DIR.y, SUN_DIR.z, 0.0 if night else 1.0))
	_sky(); _pitch()
	if club.has("a"): _tint = _lin(club.a); _tint2 = _lin(club.b)
	for s in plan():
		_at = Node3D.new(); _at.transform = s[2]; _n = s[1]; _rise = s[3]; add_child(_at)
		if s[0] == "corner": (sides.main as Node3D if s[4] < 2 else sides.far as Node3D).add_child(_corner_of(s[2], s[4]))
		else: sides[s[0]] = _at
		if _n == 0: _n = 9; _rise = 0.0
		if _rise > 0.0: _stand(s[0] == "main", s[0] != "corner"); _seats()
		if s[0] == "corner": continue
		_at = Node3D.new(); _at.transform = s[2]; add_child(_at); _boards(s[0] == "main", 13 if s[0] in ["main", "far"] else 9); _at = sides[s[0]] # the boards stay when the camera's own stand is not drawn
		if night and _rise > 0.0: _flares()
	if not measure(ground).corners: _fill_corners()
	_goals()

## A smaller ground does not stop at the end of its stand: a low old stand fills the touchline up to the corner, and a wall closes the corner.
func _fill_corners() -> void:
	var brick := _surface("wall", _flat(0.42 if night else 0.8)); var cap := _surface("green", _flat(0.6)); var m := measure(ground)
	for side: String in ["main", "far"]:
		var home: Node3D = sides[side]; var gap := (13 - int(m[side][0])) / 2
		for e: float in [-1.0, 1.0]:
			if gap > 0: _at = Node3D.new(); _at.position = Vector3(e * (52.0 - gap * 4.0), 0, 0); home.add_child(_at); _n = gap; _rise = 0.40 + 0.05 * float((int(ground.seed) + int(e)) % 3); _stand(false); _seats()
			for w: Array in [[Vector3(52.0, 0, -9.0), Vector3(67.0, 0, -9.0)], [Vector3(67.0, 0, -9.0), Vector3(67.0, 0, 4.0)]]:
				_wall(home, w[0] * Vector3(e, 1, 1), w[1] * Vector3(e, 1, 1), 3.2, brick); _wall(home, w[0] * Vector3(e, 1, 1), w[1] * Vector3(e, 1, 1), 0.28, cap, 3.2, 0.07)
func _wall(on: Node3D, a: Vector3, b: Vector3, h: float, look: Material, y := 0.0, out := 0.0) -> void: ## both faces and the top, its pattern laid in metres
	if a.x > b.x or a.x == b.x and a.z < b.z and a.x > 0.0: var t := a; a = b; b = t
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var l := a.distance_to(b); var along := (b - a) / l; var n := along.cross(Vector3.UP).normalized(); var w := 0.18 + out; var up := Vector3(0, h, 0); a.y = y; b.y = y
	for f: Array in [[a + n * w, b + n * w, up, n, h], [b - n * w, a - n * w, up, -n, h], [a + n * w + up, b + n * w + up, n * -2.0 * w, Vector3.UP, 2.0 * w]]:
		for k: Vector2 in [Vector2(0, 0), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0), Vector2(0, 1), Vector2(1, 1)]: st.set_normal(f[3]); st.set_tangent(Plane(along, 1.0)); st.set_uv(Vector2(k.x * l, (1.0 - k.y) * f[4])); st.set_uv2(Vector2(0.5, 0.5)); st.set_color(Color.WHITE); st.add_vertex((f[0] as Vector3).lerp(f[1], k.x) + (f[2] as Vector3) * k.y)
	var q := MeshInstance3D.new(); q.mesh = st.commit(); q.material_override = look; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; on.add_child(q)

## Every ground is built to its own measure: how many bays along each side, how high they climb, whether the corners are filled and an end is left open.
static func measure(ground_: Dictionary) -> Dictionary:
	var k := clampf((float(ground_.seats) - 5000.0) / 70000.0, 0.0, 1.0); var r := RandomNumberGenerator.new(); r.seed = int(ground_.seed) + 7; var rise := 0.56 + 0.62 * sqrt(k)
	var long := 13 if ground_.seats > 26000 else 11 if ground_.seats > 14000 else 9; var ends := 9 if ground_.seats > 14000 else 7
	return {main = [long, rise * r.randf_range(0.98, 1.1)], far = [long, rise * r.randf_range(0.88, 1.06)], left = [ends if ground_.seats > 9000 or r.randf() < 0.5 else 0, rise * r.randf_range(0.72, 1.02)], right = [ends, rise * r.randf_range(0.72, 1.02)], corners = ground_.seats > 42000 or ground_.seats > 30000 and r.randf() < 0.5}
func plan() -> Array:
	var m := measure(ground); var a := [["main", m.main[0], Transform3D(), m.main[1], 0], ["far", m.far[0], Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, 68)), m.far[1], 0],
		["left", m.left[0], Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-55.5, 0, 34)), m.left[1], 0], ["right", m.right[0], Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(55.5, 0, 34)), m.right[1], 0]]
	if m.corners: for i in 4: var x := -1.0 if i % 2 == 0 else 1.0; var z := -1.0 if i < 2 else 1.0; a.append(["corner", 3, Transform3D(Basis(Vector3.UP, PI * (0.25 if z < 0 else 0.75) * -x), Vector3(57.5 * x, 0, 34 + 39.5 * z)), minf(m.main[1], m.far[1]) * 0.96, i])
	return a
func _corner_of(t: Transform3D, i: int) -> Node3D: ## the corners belong to the long side they stand by, and are hidden with it
	remove_child(_at); var home: Node3D = sides.main if i < 2 else sides.far; _at.transform = home.transform.affine_inverse() * t; return _at
var _rise := 1.0
var _tint := Vector3(.008, .07, .038)
var _tint2 := Vector3(.7, .1, .01)
const FOOT := -7.5                  ## the stands climb from here
func _climb(at: Vector3) -> Vector3: return Vector3(at.x, at.y * _rise, FOOT + (at.z - FOOT) * _rise)
func _lin(c: String) -> Vector3: var q := Color(c).srgb_to_linear(); return Vector3(q.r, q.g, q.b)
func _paint(n: String) -> Array:
	if n == "green" or n == "leather": return [_tint.x * 0.55 + 0.004, _tint.y * 0.55 + 0.004, _tint.z * 0.55 + 0.004, 0.45]
	if n == "yellow": return [_tint2.x * 0.7, _tint2.y * 0.7, _tint2.z * 0.7, 0.1]
	return PAINT[n]

func sun() -> Vector3: return Vector3(0.18, 0.88, 0.44).normalized() if night else SUN_DIR

func turned(on: bool) -> void: ## the sides have changed ends and the whole ground with them; the light stays with the ground
	_flip = Vector3(-1, 1, -1) if on else Vector3.ONE; var d := SUN_DIR * _flip; RenderingServer.global_shader_parameter_set("sun_dir", Vector4(d.x, d.y, d.z, 0.0 if night else 1.0))
var _flip := Vector3.ONE
var club := {}
var ground := {name = "Bola27 Park", seats = 40000, seed = 1}

## Where shadows fall from: [direction to the light, darkness].
func shadow_dirs() -> Array: return [[sun() * _flip, 0.42], [Vector3(-0.62, 0.75, -0.35).normalized() * _flip, 0.20]] if night else [[SUN_DIR * _flip, 0.62]]

func tex(n: String) -> Texture2D: return load(DATA + "textures/" + n)

func model(n: String) -> Mesh:
	var s: Node = (load(DATA + "models/" + n + ".glb") as PackedScene).instantiate()
	var found := s.find_children("*", "MeshInstance3D", true, false)
	var m: Mesh = (found[0] as MeshInstance3D).mesh.duplicate()
	s.free(); return m

func shader(n: String, params: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/" + n + ".gdshader")
	for k in params: m.set_shader_parameter(k, params[k])
	return m

func _sky() -> void:
	var sky := Sky.new(); var pm := PanoramaSkyMaterial.new(); pm.panorama = tex("sky_night.jpg" if night else "sky.jpg"); sky.sky_material = pm
	pm.energy_multiplier = light_info.get("sky_gain", 1.0); sky.radiance_size = Sky.RADIANCE_SIZE_128
	var e := Environment.new(); e.background_mode = Environment.BG_SKY; e.sky = sky
	var k: Array = light_info.sky; var g := maxf(k[0], maxf(k[1], k[2]))
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(k[0] / g, k[1] / g, k[2] / g).linear_to_srgb(); e.ambient_light_energy = g
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.7 if night else 1.55
	e.glow_enabled = true; e.glow_intensity = 0.55 if night else 0.2; e.glow_bloom = 0.04; e.glow_hdr_threshold = 1.3; e.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	e.fog_enabled = true; e.fog_light_color = Color(.30, .38, .50) if night else Color(.62, .72, .84); e.fog_light_energy = 0.35 if night else 0.5; e.fog_density = 0.0014; e.fog_sky_affect = 0.0; e.fog_aerial_perspective = 0.0
	e.adjustment_enabled = true; e.adjustment_contrast = 1.20 if night else 1.24; e.adjustment_saturation = 1.10
	var w := WorldEnvironment.new(); w.environment = e; add_child(w)
	var s: Array = light_info.sun; g = maxf(s[0], maxf(s[1], s[2]))
	var l := DirectionalLight3D.new(); l.light_color = Color(s[0] / g, s[1] / g, s[2] / g).linear_to_srgb(); l.light_energy = g
	l.light_angular_distance = 0.5; l.shadow_enabled = false # shadows are projected, see shadow.gdshader
	add_child(l); l.look_at_from_position(sun(), Vector3.ZERO); l.light_cull_mask = 1
	pl = l.duplicate() as DirectionalLight3D; pl.light_cull_mask = 2; pl.light_energy = g * (1.05 if night else 1.0); add_child(pl) # players only: arms, chin and shorts shade the body
	pl.shadow_enabled = true; pl.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; pl.directional_shadow_max_distance = 12.0; pl.directional_shadow_fade_start = 0.85; pl.shadow_bias = 0.05; pl.shadow_normal_bias = 2.0; pl.shadow_blur = 1.2
	for r in ([[Vector3(-0.7, 0.45, -0.6), 0.55], [Vector3(0.75, 0.4, -0.55), 0.4]] if night else [[Vector3(0.6, 0.4, -0.6), 0.18]]): # rows of lamps behind the players, for edge light only
		var b := DirectionalLight3D.new(); b.light_color = Color(0.86, 0.93, 1.0); b.light_energy = r[1]; b.light_cull_mask = 2; add_child(b); b.look_at_from_position(r[0], Vector3.ZERO)

func _pitch() -> void:
	var p := PlaneMesh.new(); p.size = Vector2(150, 108); p.subdivide_width = 16; p.subdivide_depth = 10
	var m := MeshInstance3D.new(); m.mesh = p; m.position = Vector3(0, 0, 34); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sm := shader("pitch", {turf = tex("turf.png"), stain_tex = _stain, gain = GAIN[int(night)]}); m.material_override = sm; _live.append(sm); add_child(m)

const GAIN := [Vector3(1.25, 1.2, .85), Vector3(1.75, 1.55, 1.6)] ## day, night: set so the lawn matches real match pictures
var pl: DirectionalLight3D
## Body shading is only worth drawing close up, where it has the detail to look right.
func body_shade(d: float) -> void:
	pl.shadow_enabled = d < 20.0; pl.directional_shadow_max_distance = clampf(d + 5.0, 6.0, 25.0)
const PAINT := {yellow = [.72, .42, .02, 0], steel = [.45, .46, .47, 1.0], steeldark = [.022, .024, .027, .4], steelwhite = [.72, .73, .72, .3],
	green = [.008, .07, .038, .5], white = [.78, .78, .76, .3], panel = [.33, .32, .30, .1], dark = [.03, .03, .032, 0], turfmat = [.014, .055, .02, 0],
	deck = [.55, .57, .57, .1], leather = [.012, .05, .03, .4], poly = [1.0, 1.06, 1.06, .4]}

func _surface(n: String, lm: Texture2D) -> Material:
	var base := {lightmap = lm, level = 0.72 if night else 1.0, stain_tex = _stain, sky_reflect = Vector3(.035, .045, .07) if night else Vector3(.3, .4, .55)}
	match n:
		"tread": base.merge({albedo_tex = tex("tread_col.jpg"), normal_tex = tex("tread_nor.jpg"), metres = 2.4, stain = 1.0, tint = Vector3(.9, .9, .88)})
		"cast": base.merge({albedo_tex = tex("cast_col.jpg"), normal_tex = tex("cast_nor.jpg"), metres = 2.2, stain = 0.8, tint = Vector3(.86, .86, .84)})
		"wall": base.merge({albedo_tex = tex("wall_col.jpg"), normal_tex = tex("wall_nor.jpg"), metres = 3.0, stain = 1.0, tint = Vector3(.95, .94, .9)})
		"glass": return shader("glass", {})
		"painted": base.merge({painted = 1.0})
		"lamp": return _glow(Color(1, .86, .66), 5.0 if not night else 3.0)
		"flood": return _glow(Color(1, .97, .92), 9.0 if not night else 22.0)
		"sign": return _glow(Color(_tint.x + .02, _tint.y + .02, _tint.z + .02), .7)
		"ribbon": return _own_ribbon()
		_:
			var c: Array = PAINT.get(n, [1, 0, 1, 0])
			base.merge({tint = Vector3(c[0], c[1], c[2]), gloss = c[3]})
	return shader("stand", base)

## The lit band on the balcony: the club's name and its ground's, in its colours.
class Band extends Control:
	var c := {}; var place := ""
	func _draw() -> void:
		var f: Font = load("res://assets/ui/BarlowCondensed-Bold.ttf"); var a := Color(c.a as String); var b := Color(c.b as String)
		if a.get_luminance() > 0.45: var z := a; a = b; b = z
		if a.get_luminance() > 0.45: a = Color("#10151d")
		if absf(a.get_luminance() - b.get_luminance()) < 0.25: b = Color.WHITE
		draw_rect(Rect2(Vector2.ZERO, size), a.darkened(0.25))
		for i in 2:
			var t: String = [c.name, place][i].to_upper(); var px := 150; while f.get_string_size(t, 0, -1, px).x > 900: px -= 6
			draw_string(f, Vector2(i * 1024, 96 + px * 0.36), t, HORIZONTAL_ALIGNMENT_CENTER, 1024, px, Color.WHITE if i == 0 else b)
func _own_ribbon() -> Material:
	var m := shader("ribbon", {ads = tex("ribbon.png"), power = 1.6}) as ShaderMaterial
	if not club.has("name") or DisplayServer.get_name() == "headless": return m
	var v := SubViewport.new(); v.size = Vector2i(2048, 192); v.disable_3d = true; v.render_target_update_mode = SubViewport.UPDATE_ONCE; add_child(v); var d := Band.new(); d.c = club; d.place = ground.get("name", ""); d.size = Vector2(2048, 192); v.add_child(d); _hang(v, m); return m
func _hang(v: SubViewport, m: ShaderMaterial) -> void: ## once drawn it becomes a picture of its own, with small copies for the far end
	await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw; var im := v.get_texture().get_image(); v.queue_free()
	if im: im.generate_mipmaps(); m.set_shader_parameter("ads", ImageTexture.create_from_image(im))

func _glow(c: Color, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var x := c * e; m.albedo_color = Color.BLACK; m.emission_enabled = true
	var g := maxf(x.r, maxf(x.g, x.b)); m.emission = Color(x.r / g, x.g / g, x.b / g).linear_to_srgb(); m.emission_energy_multiplier = g
	return m

## Plain painted surfaces are joined into one, so a bay needs 8 or 9 draws, not 19.
func _dress(mesh: Mesh, lm: Texture2D) -> Mesh:
	var out := ArrayMesh.new(); var joint := []; joint.resize(Mesh.ARRAY_MAX); var idx := PackedInt32Array(); var col := PackedColorArray(); var at := 0
	for i in mesh.get_surface_count():
		var n: String = mesh.surface_get_material(i).resource_name; var a := mesh.surface_get_arrays(i)
		if not PAINT.has(n):
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); out.surface_set_material(out.get_surface_count() - 1, _surface(n, lm)); continue
		var k: int = a[Mesh.ARRAY_VERTEX].size(); var p: Array = _paint(n)
		for c in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
			if a[c] == null: a[c] = PackedVector2Array(); a[c].resize(k)
			if joint[c] == null: joint[c] = a[c]
			else: joint[c].append_array(a[c])
		for v in k: col.append(Color(p[0], p[1], p[2], p[3]))
		for v in a[Mesh.ARRAY_INDEX]: idx.append(v + at)
		at += k
	if at > 0:
		joint[Mesh.ARRAY_COLOR] = col; joint[Mesh.ARRAY_INDEX] = idx; out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, joint); out.surface_set_material(out.get_surface_count() - 1, _surface("painted", lm))
	return out

func _put(mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = mesh; m.position = at; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _at.add_child(m); return m

func _flat(v: float) -> Texture2D:
	var i := Image.create(4, 4, false, Image.FORMAT_RGB8); var s := sqrt(v / 4.0); i.fill(Color(s, s, s)); return ImageTexture.create_from_image(i)

var _bays: Array[Mesh] = []
var _end: Mesh
func _stand(first: bool, ends := true) -> void:
	if _bays.is_empty():
		_bays = [_dress(model("bay"), tex("light_bay_night.png" if night else "light_bay.png")), _dress(model("bay_vom"), tex("light_bay_vom_night.png" if night else "light_bay_vom.png"))]
		_end = _dress(model("end"), _flat(0.25 if night else 0.55))
	for k in 2:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = _bays[k]; mm.instance_count = (_n + 1 - k) / 2
		for i in mm.instance_count: mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(1, _rise, _rise)), Vector3((i * 2 + k - _n * 0.5) * BAY, 0, FOOT * (1.0 - _rise))))
		var m := MultiMeshInstance3D.new(); m.multimesh = mm; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _at.add_child(m)
	if ends: for x: float in [-_n * BAY * 0.5 - 0.3, _n * BAY * 0.5]: _put(_end, Vector3(x, 0, FOOT * (1.0 - _rise))).scale = Vector3(1, _rise, _rise)
	if first: var dug := _dress(model("dugout"), _flat(0.8)); _put(dug, Vector3(-18.5, 0, 0)); _put(dug, Vector3(11.5, 0, 0))

var _lods: Array[Mesh] = []
func _seats() -> void:
	var rows: Array = (load(DATA + "seats.json") as JSON).data.slice((BAYS - _n) / 2, (BAYS + _n) / 2)
	var mats := shader("seat", {sun_dir = sun(), level = 0.72 if night else 1.0}); var lods := _lods
	if lods.is_empty(): for l in 3:
		var m := model("seat%d" % l)
		for s in m.get_surface_count():
			var dark: bool = m.surface_get_material(s).resource_name != "seat"
			m.surface_set_material(s, _surface("steeldark", _flat(0.6)) if dark else mats)
		lods.append(m)
	var ranges := [[0.0, 13.0], [13.0, 42.0], [42.0, 95.0]]
	var o := 3 if night else 0
	for bay: Array in rows:
		_crowd(bay, o)
		for l in 3:
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true
			mm.mesh = lods[l]; mm.instance_count = bay.size()
			var c := _climb(Vector3((bay[0][0] + bay[-1][0]) * 0.5, bay[0][1], bay[0][2]))
			for i in bay.size():
				var s: Array = bay[i]
				mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(s[3], s[4], 0)), _climb(Vector3(s[0], s[1], s[2])) - c))
				mm.set_instance_color(i, _seat(s)); mm.set_instance_custom_data(i, Color(s[8 + o], s[9 + o], s[10 + o]))
			var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.position = c; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.visibility_range_begin = ranges[l][0]; n.visibility_range_end = ranges[l][1]; _at.add_child(n)

func _seat(s: Array) -> Color: ## built green with orange letters; dyed for the club that plays here
	if s[5] > 0.3 and s[6] < 0.3: return Color(_tint2.x * 0.8, _tint2.y * 0.8, _tint2.z * 0.8)
	if s[6] > s[5] * 1.5: var k: float = 0.55 + s[6] * 2.6; return Color(_tint.x * k + 0.004, _tint.y * k + 0.004, _tint.z * k + 0.004)
	return Color(s[5], s[6], s[7])

## About nine seats in ten are taken. Each fan is one card with its own clothes, skin, pose and baked light.
func _crowd(bay: Array, o: int) -> void:
	var r := RandomNumberGenerator.new(); r.seed = int(bay[0][0] * 10.0) + 2700
	var quad := QuadMesh.new(); quad.size = Vector2(1.2, 2.4); quad.center_offset = Vector3(0, 1.2, 0)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = quad
	var fans: Array = bay.filter(func(_s): return r.randf() < 0.91)
	mm.instance_count = fans.size(); var c := _climb(Vector3(fans[0][0], fans[0][1], fans[0][2]))
	for i in fans.size():
		var s: Array = fans[i]; var tall := r.randf_range(0.93, 1.08); var x := r.randf(); var k: Color
		if x < 0.30: var q := _tint * r.randf_range(.45, .95) + Vector3(.004, .004, .004); k = Color(q.x, q.y, q.z) # club colours
		elif x < 0.38: k = Color(.40, .39, .36) * r.randf_range(.5, 1.15)
		elif x < 0.45: var q := _tint2 * r.randf_range(.4, .8) + Vector3(.004, .004, .004); k = Color(q.x, q.y, q.z)
		elif x < 0.80: k = Color(.022, .024, .032) * r.randf_range(.5, 2.4) # most coats and jumpers are dark
		else: k = Color.from_hsv(r.randf(), r.randf_range(.2, .55), r.randf_range(.05, .22))
		k.a = r.randf()
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(tall, tall, 1)), _climb(Vector3(s[0], s[1], s[2])) + Vector3(r.randf_range(-.06, .06), 0, 0.22 + r.randf_range(-.05, .1)) - c))
		mm.set_instance_color(i, k); mm.set_instance_custom_data(i, Color(s[8 + o], s[9 + o], s[10 + o], r.randf() * 0.999))
	if _fan == null: _fan = shader("crowd", {atlas = tex("crowd.png"), level = 0.92 if night else 1.4})
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = _fan; n.position = c; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _at.add_child(n)
var _fan: ShaderMaterial

func _flares() -> void:
	var q := QuadMesh.new(); q.size = Vector2(2, 2); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = q; mm.instance_count = _n * 2
	for i in _n * 2:
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3((i * 0.5 - _n * 0.5) * BAY + 2.0, 27.42 * _rise, FOOT - 2.5 * _rise))); mm.set_instance_custom_data(i, Color(fmod(i * 0.618, 1.0), 0, 0))
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = shader("flare", {}); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.extra_cull_margin = 20.0; _at.add_child(n)
	var b := QuadMesh.new(); b.size = Vector2(15, 24); b.center_offset = Vector3(0, -12, 0); var bm := MultiMesh.new(); bm.transform_format = MultiMesh.TRANSFORM_3D; bm.mesh = b; bm.instance_count = _n
	for i in _n: bm.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, -0.72), Vector3((i - _n * 0.5 + 0.5) * BAY, 27.4 * _rise, FOOT - 2.5 * _rise)))
	var h := MultiMeshInstance3D.new(); h.multimesh = bm; h.material_override = shader("beam", {}); h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _at.add_child(h)

func _boards(first: bool, n: int) -> void: ## from corner to corner, however short the stand behind
	var m := model("board"); var ads := tex("ads.png"); var frame := _surface("steeldark", _flat(0.8))
	for i in n:
		var x := (i - n * 0.5) * BAY
		if first and absf(x + 4) < 18 and absf(x + 4) > 5: continue
		var b := _put(m, Vector3(x, 0, 0))
		for s in m.get_surface_count():
			b.set_surface_override_material(s, shader("led", {ads = ads, row = float((i * 5) % 6)}) if m.surface_get_material(s).resource_name == "led" else frame)

func _goals() -> void:
	var white := StandardMaterial3D.new(); white.albedo_color = Color(.86, .87, .86); white.roughness = .35
	for e in [-1.0, 1.0]:
		var g := Node3D.new(); g.position = Vector3(52.5 * e, 0, 34); g.scale.x = e; add_child(g)
		for b in [[Vector3(0, 1.22, -3.72), 2.44, Vector3.ZERO], [Vector3(0, 1.22, 3.72), 2.44, Vector3.ZERO], [Vector3(0, 2.50, 0), 7.56, Vector3(PI * .5, 0, 0)]]:
			var c := CylinderMesh.new(); c.top_radius = .06; c.bottom_radius = .06; c.height = b[1]; c.radial_segments = 12; c.rings = 1
			var m := MeshInstance3D.new(); m.mesh = c; m.position = b[0]; m.rotation = b[2]; m.material_override = white; m.layers = 3; g.add_child(m)
		var n := MeshInstance3D.new(); n.mesh = _netting(); n.material_override = shader("net", {}); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.extra_cull_margin = 0.6; g.add_child(n); nets.append(n)
		var dark := StandardMaterial3D.new(); dark.albedo_color = Color(.16, .17, .18); dark.roughness = .6
		for side_ in [-1.0, 1.0]: # the poles behind that hold the net up by its corners
			var foot := Vector3(2.55, 0, 4.25 * side_); _rod(g, foot, foot + Vector3(0, 2.62, 0), .028, dark); _rod(g, foot + Vector3(0, 2.60, 0), Vector3(1.0, 2.42, 3.7 * side_), .005, white)
func _rod(on: Node3D, from: Vector3, to: Vector3, r: float, look: Material) -> void:
	var c := CylinderMesh.new(); c.top_radius = r; c.bottom_radius = r; c.height = from.distance_to(to); c.radial_segments = 8; c.rings = 1
	var m := MeshInstance3D.new(); m.mesh = c; m.material_override = look; m.layers = 3; on.add_child(m); var up := (to - from).normalized(); var x := up.cross(Vector3.FORWARD).normalized(); m.basis = Basis(x, up, x.cross(up)); m.position = (from + to) * 0.5
## How deep the net is at this height.
static func net_back(y: float) -> float: return 2.1 - 1.1 * clampf(y / 2.4, 0.0, 1.0)
## Cloth, not glass: the roof sags, the back hangs in from the bar, the sides belly and the foot of it lies loose.
func _netting() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var top := 2.44
	for part in 4: # roof, back, left, right
		var nu := 36 if part < 2 else 12; var nv := 6 if part == 0 else 14
		var at: Array[Vector3] = []; var flat_: Array[Vector2] = []; var rim: Array[float] = []
		for v in nv + 1:
			for u in nu + 1:
				var a := float(u) / nu; var b := float(v) / nv; var p: Vector3; var q: Vector2; var hang := sin(PI * a) * sin(PI * b)
				if part == 0:
					p = Vector3(b, top - 0.04 * b - 0.16 * hang - 0.02 * absf(sin(a * PI * 9.0)) * sin(PI * b), lerpf(-3.7, 3.7, a)); q = Vector2(a * 7.4, b); rim.append(minf(minf(a, 1 - a) * 7.4, minf(b, 1 - b)))
				elif part == 1:
					var y := (top - 0.04) * (1.0 - b); p = Vector3(net_back(y) - 0.13 * sin(PI * b) * (0.4 + 0.6 * sin(PI * a)) + 0.03 * sin(a * 40.0) * b * sin(PI * a) - 0.02 * absf(sin(a * PI * 9.0)) * (1.0 - b), y + 0.012 * b, lerpf(-3.7, 3.7, a)); q = Vector2(a * 7.4, b * 2.64 + 1.0); rim.append(minf(minf(a, 1 - a) * 7.4, minf(b, 1 - b) * 2.64))
				else:
					var y := lerpf(top, 0.012, b); var deep := net_back(y) - 0.04 * sin(PI * b) * 0.4 * 3.2; var e := -1.0 if part == 2 else 1.0
					p = Vector3(deep * a, y - (0.04 * a * (1.0 - b)), e * (3.7 - 0.07 * hang + 0.025 * sin(a * 11.0) * b * sin(PI * a))); q = Vector2(deep * a, b * 2.44); rim.append(minf(minf(a, 1 - a) * deep, minf(b, 1 - b) * 2.44))
				at.append(p); flat_.append(q)
		for v in nv:
			for u in nu:
				var i := v * (nu + 1) + u
				for k in [i, i + 1, i + nu + 2, i, i + nu + 2, i + nu + 1]: st.set_uv(flat_[k]); st.set_uv2(Vector2(rim[k], part)); st.set_normal([Vector3.UP, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK][part]); st.add_vertex(at[k])
	st.index(); return st.commit()
var nets: Array[MeshInstance3D] = []

var _blades: MultiMeshInstance3D
func grow_blades(eye: Vector3, reach: float) -> void:
	if _blades == null:
		_blades = MultiMeshInstance3D.new(); _blades.multimesh = MultiMesh.new(); _blades.multimesh.transform_format = MultiMesh.TRANSFORM_3D; _blades.multimesh.mesh = model("blades")
		var sm := shader("blades", {gain = GAIN[int(night)]}); _blades.material_override = sm; _live.append(sm); _blades.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_blades)
	_blades.visible = eye.y < 4.0
	if not _blades.visible: return
	var sm := _blades.material_override as ShaderMaterial; sm.set_shader_parameter("eye", eye); sm.set_shader_parameter("reach", reach)
	var at := Vector2i(floori(eye.x), floori(eye.z)); var key := Vector3i(at.x, at.y, int(reach))
	if _blades.get_meta("key", Vector3i.MAX) == key: return
	_blades.set_meta("key", key)
	var spots: Array[Transform3D] = []; var r := int(ceil(reach))
	for x in range(-r, r + 1): for z in range(-r, r + 1):
		var c := at + Vector2i(x, z)
		if c.y < -3 or Vector2(x, z).length() > r + 0.7: continue
		var turn := posmod(floori(c.x / 5.25), 2) == 1
		spots.append(Transform3D(Basis(Vector3.UP, PI if turn else 0.0), Vector3(c.x + (1 if turn else 0), 0, c.y + (0 if turn else 1))))
	_blades.multimesh.instance_count = spots.size()
	for i in spots.size(): _blades.multimesh.set_instance_transform(i, spots[i])

func track_ball(p: Vector3) -> void:
	for m in _live: m.set_shader_parameter("ball_pos", p)

## Soft background for a close-up; focus is the distance to the player in metres.
func lens(cam: Camera3D, focus: float) -> MeshInstance3D:
	var q := QuadMesh.new(); q.size = Vector2.ONE; var m := MeshInstance3D.new(); m.mesh = q; m.position.z = -1.0; m.extra_cull_margin = 100.0; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var s := shader("lens", {focus = focus}); s.render_priority = 100; m.material_override = s; cam.add_child(m); return m
