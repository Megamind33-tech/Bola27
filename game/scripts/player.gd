extends Node3D
## One footballer: skin, kit with simulated cloth motion, and clips made from recorded football movement.
const DIR := "res://assets/player/"
var info: Dictionary
var anim: AnimationPlayer
var body: Skeleton3D
var shade: MeshInstance3D
static var _mats := {}

func _init() -> void:
	info = (load(DIR + "player.json") as JSON).data
	var s: Node3D = (load(DIR + "player.glb") as PackedScene).instantiate(); add_child(s)
	anim = s.find_children("*", "AnimationPlayer", true, false)[0]; body = s.find_children("*", "Skeleton3D", true, false)[0]
	if _mats.is_empty(): _make()
	for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		m.extra_cull_margin = 1.0; m.layers = 3
		if m.name == "Shade": shade = m; continue
		m.material_override = _mats[String(m.name)]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if m.name in ["Hair", "Eye", "Brow", "Lash"]: m.visibility_range_end = 26.0 if m.name == "Hair" else 14.0
	for n in ["run", "ready"]: anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	anim.playback_default_blend_time = 0.18; anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL

func _make() -> void:
	var t := func(n: String) -> Texture2D: return load(DIR + n)
	var sh := func(n: String, p: Dictionary) -> ShaderMaterial:
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/" + n + ".gdshader")
		for k in p: m.set_shader_parameter(k, p[k])
		return m
	var knit: Texture2D = t.call("knit.png")
	_mats = {Skin = sh.call("skin", {albedo_tex = t.call("skin.jpg"), normal_tex = t.call("skin_nor.png")}), Eye = sh.call("eye", {albedo_tex = t.call("eye.png")}),
		Shirt = sh.call("kit", {albedo_tex = null, knit_tex = knit, knit = Vector2(16, 14)}), Shorts = sh.call("kit", {albedo_tex = t.call("shorts.png"), knit_tex = knit, knit = Vector2(12, 7), rough = 0.62}),
		Sock = sh.call("kit", {albedo_tex = t.call("sock.png"), knit_tex = knit, knit = Vector2(5, 7), weave = 0.8, rough = 0.9}), Boot = sh.call("kit", {albedo_tex = t.call("boot.png"), knit_tex = knit, knit = Vector2(6, 2), weave = 0.25, rough = 0.38, sheen = 0.0}),
		Brow = sh.call("hairline", {albedo_tex = t.call("brow.png")}), Lash = sh.call("hairline", {albedo_tex = t.call("lash.png")}), Hair = sh.call("hair", {})}

## Small natural differences so four team mates are not clones.
var side := 0                  ## 0 home, attacking +x; 1 away
var pname := ""
var number := 0
var stamina := 1.0
var think := 0.0
var _extra: Array[MeshInstance3D] = []

func vary(i: int, away: bool, slot: int) -> void:
	if away and not _mats.has("Sock_b"):
		for n in ["Shorts", "Sock"]: var k: ShaderMaterial = _mats[n].duplicate(); k.set_shader_parameter("albedo_tex", load(DIR + n.to_lower() + "_b.png")); _mats[n + "_b"] = k
	for m: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		if m.name == "Shirt": var k: ShaderMaterial = m.material_override.duplicate(); k.set_shader_parameter("albedo_tex", load(DIR + "shirt_%d%d.png" % [side, slot])); m.material_override = k
		if away and m.name in ["Shorts", "Sock"]: m.material_override = _mats[m.name + "_b"]
	var tone: Color = [Color(1, 1, 1), Color(.42, .36, .33), Color(1.20, 1.27, 1.30), Color(.68, .62, .58)][i % 4]; scale = Vector3.ONE * [1.0, 1.03, .975, 1.01][i % 4]
	for m: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		if m.name == "Skin": var k: ShaderMaterial = m.material_override.duplicate(); k.set_shader_parameter("tone", Vector3(tone.r, tone.g, tone.b)); m.material_override = k

func play(clip: String, from := 0.0, blend := 0.18, speed := 1.0) -> void:
	anim.play(clip, blend, speed)
	if from > 0.0: anim.seek(from)

func tick(dt: float) -> void: anim.advance(dt)

## One flattened copy of a low-detail body per floodlight direction.
func light_from(dirs: Array) -> void:
	for m in _extra: m.queue_free()
	_extra.clear()
	for d in dirs:
		var m := shade
		if d != dirs[0]: m = shade.duplicate(); shade.get_parent().add_child(m); m.skeleton = shade.skeleton; _extra.append(m)
		var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/shadow.gdshader"); sm.set_shader_parameter("to_light", d[0]); sm.set_shader_parameter("dark", d[1]); m.material_override = sm; m.sorting_offset = -5.0; m.extra_cull_margin = 4.0

# ---- movement on the pitch
var pace := 0.0                 ## m/s
var facing := Vector3(1, 0, 0)
var busy := false               ## striking the ball
var _t := 0.0
var _hit := 0.0
var _drift := Vector3.ZERO
var _goal := Vector3.ZERO       ## strike direction
var _rate := 1.0
var phase := 0.0                ## 0..1 through one stride pair

func turn_to(d: Vector3, k: float) -> void:
	if d.length() < 0.01: return
	var a := lerp_angle(atan2(facing.x, facing.z), atan2(d.x, d.z), k); facing = Vector3(sin(a), 0, cos(a)); rotation.y = a

func _root(t: float) -> Vector3:
	var p: Array = info.root; var x := clampf(t * 60.0, 0.0, p.size() - 1.001); var a: Array = p[int(x)]; var b: Array = p[int(x) + 1]; var k := x - int(x)
	return Vector3(lerpf(a[0], b[0], k), 0, lerpf(a[1], b[1], k))

## want: direction times speed in m/s.
func move(want: Vector3, dt: float) -> void:
	if busy: _strike_step(dt); return
	var top := want.length(); pace = move_toward(pace, top, (7.5 if top > pace else 11.0) * dt)
	if top > 0.1: turn_to(want, 1.0 - exp(-lerpf(13.0, 7.0, clampf(pace / 8.0, 0, 1)) * dt))
	position += facing * pace * dt
	if pace > 0.6:
		if anim.current_animation != "run": play("run", 0.0, 0.16)
		anim.speed_scale = clampf(pace / info.run_speed, 0.62, 1.4); phase = fposmod(anim.current_animation_position / info.run_len, 1.0)
	else:
		if anim.current_animation != "ready": play("ready", 0.0, 0.25)
		anim.speed_scale = 1.0
	tick(dt)

## Starts the strike `lead` seconds before the foot meets the ball. Returns where the ball will be met.
func strike(dir: Vector3, lead: float, rate := 1.0) -> Vector3:
	busy = true; _rate = rate; _hit = info.hit; _t = _hit - lead * rate; _goal = dir; _drift = facing * pace * 0.55; anim.speed_scale = 1.0
	play("kick", _t, 0.10); var b := Basis(Vector3.UP, atan2(dir.x, dir.z)); var toe: Array = info.hit_toe
	return position + b * (_root(_hit) - _root(_t)) + _drift * (1.0 - exp(-4.0 * lead)) / 4.0 + b * Vector3(toe[0], 0, toe[2] + 0.14)

func _strike_step(dt: float) -> void:
	var a := _root(_t); _t += dt * _rate; var b := Basis(Vector3.UP, atan2(_goal.x, _goal.z)); position += b * (_root(_t) - a) + _drift * dt; _drift *= exp(-4.0 * dt)
	turn_to(_goal, 1.0 - exp(-22.0 * dt)); tick(dt * _rate)
	if _t > _hit + 0.42: busy = false; pace = 2.5
