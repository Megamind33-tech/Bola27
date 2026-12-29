extends Node3D
## Builds the pitch, main stand, sky and sun from repeatable modules.
const BAY := 8.0
const BAYS := 17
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
	_sky(); _pitch(); _stand(); _seats(); _boards()
	if night: _flares()

func sun() -> Vector3: return Vector3(0.18, 0.88, 0.44).normalized() if night else SUN_DIR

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
	var sky := Sky.new(); var pm := PanoramaSkyMaterial.new(); pm.panorama = tex("sky_night.exr" if night else "sky.exr"); sky.sky_material = pm
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	var e := Environment.new(); e.background_mode = Environment.BG_SKY; e.sky = sky
	var k: Array = light_info.sky; var g := maxf(k[0], maxf(k[1], k[2]))
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(k[0] / g, k[1] / g, k[2] / g).linear_to_srgb(); e.ambient_light_energy = g
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.7 if night else 1.55
	e.glow_enabled = true; e.glow_intensity = 0.55 if night else 0.2; e.glow_bloom = 0.04; e.glow_hdr_threshold = 1.3; e.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	e.adjustment_enabled = true; e.adjustment_contrast = 1.10; e.adjustment_saturation = 1.18
	var w := WorldEnvironment.new(); w.environment = e; add_child(w)
	var s: Array = light_info.sun; g = maxf(s[0], maxf(s[1], s[2]))
	var l := DirectionalLight3D.new(); l.light_color = Color(s[0] / g, s[1] / g, s[2] / g).linear_to_srgb(); l.light_energy = g
	l.light_angular_distance = 0.5; l.shadow_enabled = true; l.shadow_blur = 0.7; l.shadow_bias = 0.02; l.shadow_normal_bias = 0.4
	l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; l.directional_shadow_max_distance = 45.0
	add_child(l); l.look_at_from_position(sun(), Vector3.ZERO)

func _pitch() -> void:
	var p := PlaneMesh.new(); p.size = Vector2(136, 80); p.subdivide_width = 16; p.subdivide_depth = 10
	var m := MeshInstance3D.new(); m.mesh = p; m.position = Vector3(0, 0, 37.4); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sm := shader("pitch", {turf = tex("turf.png"), stain_tex = _stain}); m.material_override = sm; _live.append(sm); add_child(m)

func _surface(n: String, lm: Texture2D) -> Material:
	var base := {lightmap = lm, level = 0.72 if night else 1.0, stain_tex = _stain, sky_reflect = Vector3(.035, .045, .07) if night else Vector3(.3, .4, .55)}
	match n:
		"tread": base.merge({albedo_tex = tex("tread_col.jpg"), normal_tex = tex("tread_nor.jpg"), metres = 2.4, stain = 1.0, tint = Vector3(.9, .9, .88)})
		"cast": base.merge({albedo_tex = tex("cast_col.jpg"), normal_tex = tex("cast_nor.jpg"), metres = 2.2, stain = 0.8, tint = Vector3(.86, .86, .84)})
		"wall": base.merge({albedo_tex = tex("wall_col.jpg"), normal_tex = tex("wall_nor.jpg"), metres = 3.0, stain = 1.0, tint = Vector3(.95, .94, .9)})
		"glass": return shader("glass", {})
		"poly": base.merge({tint = Vector3(1.0, 1.06, 1.06), gloss = 0.4})
		"lamp": return _glow(Color(1, .86, .66), 5.0 if not night else 3.0)
		"flood": return _glow(Color(1, .97, .92), 9.0 if not night else 22.0)
		"sign": return _glow(Color(.02, .45, .16), .7)
		"ribbon": return shader("ribbon", {ads = tex("ribbon.png"), power = 1.6})
		_:
			var c: Array = {yellow = [.72, .42, .02, 0], steel = [.45, .46, .47, 1.0], steeldark = [.022, .024, .027, .4], steelwhite = [.72, .73, .72, .3],
				green = [.008, .07, .038, .5], white = [.78, .78, .76, .3], panel = [.33, .32, .30, .1], dark = [.03, .03, .032, 0], turfmat = [.014, .055, .02, 0],
				deck = [.55, .57, .57, .1], leather = [.012, .05, .03, .4]}.get(n, [1, 0, 1, 0])
			base.merge({tint = Vector3(c[0], c[1], c[2]), gloss = c[3]})
	return shader("stand", base)

func _glow(c: Color, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var x := c * e; m.albedo_color = Color.BLACK; m.emission_enabled = true
	var g := maxf(x.r, maxf(x.g, x.b)); m.emission = Color(x.r / g, x.g / g, x.b / g).linear_to_srgb(); m.emission_energy_multiplier = g
	return m

func _dress(mesh: Mesh, lm: Texture2D) -> Mesh:
	for i in mesh.get_surface_count(): mesh.surface_set_material(i, _surface(mesh.surface_get_material(i).resource_name, lm))
	return mesh

func _put(mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = mesh; m.position = at; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); return m

func _flat(v: float) -> Texture2D:
	var i := Image.create(4, 4, false, Image.FORMAT_RGB8); var s := sqrt(v / 4.0); i.fill(Color(s, s, s)); return ImageTexture.create_from_image(i)

func _stand() -> void:
	var kinds: Array[Mesh] = [_dress(model("bay"), tex("light_bay_night.png" if night else "light_bay.png")), _dress(model("bay_vom"), tex("light_bay_vom_night.png" if night else "light_bay_vom.png"))]
	for i in BAYS: _put(kinds[i % 2], Vector3((i - BAYS * 0.5) * BAY, 0, 0))
	var side := _dress(model("end"), _flat(0.25 if night else 0.55)); _put(side, Vector3(-BAYS * BAY * 0.5 - 0.3, 0, 0)); _put(side, Vector3(BAYS * BAY * 0.5, 0, 0))
	var dug := _dress(model("dugout"), _flat(0.8)); _put(dug, Vector3(-18.5, 0, 0)); _put(dug, Vector3(11.5, 0, 0))

func _seats() -> void:
	var rows: Array = (load(DATA + "seats.json") as JSON).data
	var mats := shader("seat", {sun_dir = sun(), level = 0.72 if night else 1.0}); var lods: Array[Mesh] = []
	for l in 3:
		var m := model("seat%d" % l)
		for s in m.get_surface_count():
			var dark: bool = m.surface_get_material(s).resource_name != "seat"
			m.surface_set_material(s, _surface("steeldark", _flat(0.6)) if dark else mats)
		lods.append(m)
	var ranges := [[0.0, 13.0], [13.0, 42.0], [42.0, 0.0]]
	var o := 3 if night else 0
	for bay: Array in rows:
		_crowd(bay, o)
		for l in 3:
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true
			mm.mesh = lods[l]; mm.instance_count = bay.size()
			var c := Vector3((bay[0][0] + bay[-1][0]) * 0.5, bay[0][1], bay[0][2])
			for i in bay.size():
				var s: Array = bay[i]
				mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(s[3], s[4], 0)), Vector3(s[0], s[1], s[2]) - c))
				mm.set_instance_color(i, Color(s[5], s[6], s[7])); mm.set_instance_custom_data(i, Color(s[8 + o], s[9 + o], s[10 + o]))
			var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.position = c; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.visibility_range_begin = ranges[l][0]; n.visibility_range_end = ranges[l][1]; add_child(n)

## About nine seats in ten are taken. Each fan is one card with its own clothes, skin, pose and baked light.
func _crowd(bay: Array, o: int) -> void:
	var r := RandomNumberGenerator.new(); r.seed = int(bay[0][0] * 10.0) + 2700
	var quad := QuadMesh.new(); quad.size = Vector2(1.2, 2.4); quad.center_offset = Vector3(0, 1.2, 0)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = quad
	var fans: Array = bay.filter(func(_s): return r.randf() < 0.91)
	mm.instance_count = fans.size(); var c := Vector3(fans[0][0], fans[0][1], fans[0][2])
	for i in fans.size():
		var s: Array = fans[i]; var tall := r.randf_range(0.93, 1.08); var x := r.randf(); var k: Color
		if x < 0.50: k = Color(.012, .15, .07) * r.randf_range(.8, 1.25)
		elif x < 0.66: k = Color(.62, .62, .58) * r.randf_range(.75, 1.1)
		elif x < 0.74: k = Color(.62, .13, .02)
		elif x < 0.90: k = Color(.03, .034, .042) * r.randf_range(.6, 2.2)
		else: k = Color.from_hsv(r.randf(), .55, .28)
		k.a = r.randf()
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(tall, tall, 1)), Vector3(s[0] + r.randf_range(-.06, .06), s[1], s[2] + 0.22 + r.randf_range(-.05, .1)) - c))
		mm.set_instance_color(i, k); mm.set_instance_custom_data(i, Color(s[8 + o], s[9 + o], s[10 + o], r.randf() * 0.999))
	if _fan == null: _fan = shader("crowd", {atlas = tex("crowd.png"), level = 0.92 if night else 1.4})
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = _fan; n.position = c; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n)
var _fan: ShaderMaterial

func _flares() -> void:
	var q := QuadMesh.new(); q.size = Vector2(2, 2); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = q; mm.instance_count = BAYS * 2
	for i in BAYS * 2:
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3((i * 0.5 - BAYS * 0.5) * BAY + 2.0, 27.42, -10.0))); mm.set_instance_custom_data(i, Color(fmod(i * 0.618, 1.0), 0, 0))
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = shader("flare", {}); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.extra_cull_margin = 20.0; add_child(n)

func _boards() -> void:
	var m := model("board"); var ads := tex("ads.png"); var frame := _surface("steeldark", _flat(0.8))
	for i in BAYS:
		var x := (i - BAYS * 0.5) * BAY
		if absf(x + 4) < 18 and absf(x + 4) > 5: continue
		var b := _put(m, Vector3(x, 0, 0))
		for s in m.get_surface_count():
			b.set_surface_override_material(s, shader("led", {ads = ads, row = float((i * 5) % 6)}) if m.surface_get_material(s).resource_name == "led" else frame)

var _blades: MultiMeshInstance3D
func grow_blades(eye: Vector3, reach: float) -> void:
	if _blades == null:
		_blades = MultiMeshInstance3D.new(); _blades.multimesh = MultiMesh.new(); _blades.multimesh.transform_format = MultiMesh.TRANSFORM_3D; _blades.multimesh.mesh = model("blades")
		var sm := shader("blades", {}); _blades.material_override = sm; _live.append(sm); _blades.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_blades)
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
