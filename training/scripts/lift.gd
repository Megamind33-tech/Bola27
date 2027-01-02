class_name Lift extends Control
## Who has won a cup takes it in his own hands: it stands before them, the captain lifts it, and then the hall is theirs. Whoever lost the final has to look on while the others do it. Pictures like those before a match (Entrance): it is the same men, in the same place, on the clock of the match. A touch ends it; what was won has been written down before.
const TALL := 0.60 ## metres
## Where two hands hold each of them: how far up (0..1), and how far from its middle (centimetres).
const GRIP := {"ears": [0.74, 27.0], "tall": [0.60, 15.0], "globe": [0.24, 12.0], "shield": [0.52, 20.0], "urn": [0.66, 22.0], "wings": [0.50, 15.0]}
const SORT := {"league0": "ears", "league1": "ears", "league2": "ears", "league3": "tall", "league4": "tall", "league5": "globe", "street": "shield", "cup0": "shield", "cup1": "shield", "cup2": "tall", "cup3": "globe", "world": "globe", "cont": "urn", "champ": "wings"}
const BANG := 0.62 ## seconds after he begins to lift it: it is up
var main
var on := false
var side := 0
var shots := [] ## [what, seconds]
var t := 0.0
var _i := -1
var _then := Callable()
var _what := "" ## which cup
var _title := ""
var _name := ""
var _cap: Runner
var _rest := [] ## the other three
var _cup: MeshInstance3D
var _stand: MeshInstance3D
var _paper: MultiMeshInstance3D
var _skin: ShaderMaterial
var _shot := 0.0 ## how long the picture has been there
var _up := 0.0 ## 0 before his chest, 1 over his head
var _fired := -1.0
var _card := Control.new()
var _acc := 0.0
var _n := 0
var _cues := {}
var _bulb := 0.0
var _flash := ColorRect.new()

static func prize(c) -> String: ## the cup a match is about, as art/ar.py calls it; "" = none
	return "cup%d" % c.cup if c is Cup else {"world": "world", "cont": "cont", "champ": "champ"}.get(c.kind, "") if c is WorldCup else "league%d" % c.division if c is Season else "street" if c is League else ""
static func last(c) -> bool: ## is this match the final?
	return c is Cup and c.state == "on" and c.stage() == 2 or c is WorldCup and c.state == "on" and not c.grouped() and c.stage() == 3

func build(m) -> void:
	main = m; set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; _card.mouse_filter = MOUSE_FILTER_IGNORE; _flash.mouse_filter = MOUSE_FILTER_IGNORE; _flash.set_anchors_and_offsets_preset(PRESET_FULL_RECT); _flash.color = Color(1, 1, 1, 0); add_child(_flash); add_child(_card); visible = false
## own: 0 = his side has won it, 1 = the others.
func call_(own: int, what: String, title: String, who: String, then: Callable) -> void:
	var f: Fives = main.fives; if not SORT.has(what) or f.sides[own].men.size() < 4 or not ResourceLoader.exists("res://assets/ar/%s.glb" % what): then.call(); return
	side = own; _what = what; _title = title; _name = who; _then = then; on = true; visible = true; t = 0.0; _i = -1; _up = 0.0; _fired = -1.0; _acc = 0.0; main._let_go(); main.hud.visible = false; main.replay.stop()
	var men: Array = f.sides[own].men; _cap = main.man if own == 0 and main.man in men.slice(1) else men[clampi(int(f.rival.get("star", 3)), 1, 3) if own == 1 else 3]; _rest = men.filter(func(r): return r != _cap)
	shots = [["stand", 3.2], ["take", 2.6], ["lift", 4.6], ["wide", 4.4], ["hero", 3.0], ["mate", 3.6], ["photo", 4.2]] if own == 0 else [["lift", 4.2], ["wide", 4.0]]
	_props(); main.sounds.anthem(true); _next(0)
func _props() -> void:
	var s: Node = (load("res://assets/ar/%s.glb" % _what) as PackedScene).instantiate(); var mi: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]; var box := mi.mesh.get_aabb(); _cup = MeshInstance3D.new(); _cup.mesh = mi.mesh; s.free()
	var m := ShaderMaterial.new(); m.shader = load("res://ar.gdshader"); m.set_shader_parameter("kind", 0); _cup.material_override = m; _cup.set_meta("k", TALL / box.size.y); _cup.set_meta("foot", box.position.y * TALL / box.size.y); main.add_child(_cup)
	_stand = plinth(); main.add_child(_stand); var o: Dictionary = {"shirt": main.fives.shirt()} if side == 0 else main.fives.rival; _paper = paper(Club.bright(o.shirt)); _skin = _paper.material_override; main.add_child(_paper)
## The column it stands on: dark, with a lit edge.
static func plinth() -> MeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var g := func(h: float, y: float, r: float, c: Color) -> void:
		for i in 6:
			var a := [[Vector3(-r, y, r), Vector3(r, y, r)], [Vector3(r, y, r), Vector3(r, y, -r)], [Vector3(r, y, -r), Vector3(-r, y, -r)], [Vector3(-r, y, -r), Vector3(-r, y, r)]]; st.set_color(c)
			if i < 4: var q: Array = a[i]; var up := Vector3(0, h, 0); st.set_normal((q[1] - q[0]).cross(Vector3.UP).normalized() * -1.0); for p in [q[0], q[0] + up, q[1] + up, q[0], q[1] + up, q[1]]: st.add_vertex(p)
			elif i == 4: st.set_normal(Vector3.UP); for p in [Vector3(-r, y + h, r), Vector3(-r, y + h, -r), Vector3(r, y + h, -r), Vector3(-r, y + h, r), Vector3(r, y + h, -r), Vector3(r, y + h, r)]: st.add_vertex(p)
	g.call(0.06, 0.0, 0.30, Color(0.03, 0.035, 0.06)); g.call(0.84, 0.06, 0.21, Color(0.03, 0.04, 0.085)); g.call(0.025, 0.90, 0.235, Color(1.0, 0.66, 0.16)); g.call(0.035, 0.925, 0.23, Color(0.03, 0.035, 0.06))
	var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.roughness = 0.35; m.metallic = 0.2; var n := MeshInstance3D.new(); n.mesh = st.commit(); n.material_override = m; return n
static func shown(what: String) -> Node3D: ## the cup on its column
	var o := Node3D.new(); var c := plinth(); o.add_child(c); var s: Node = (load("res://assets/ar/%s.glb" % what) as PackedScene).instantiate(); var mi: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]; var box := mi.mesh.get_aabb(); var n := MeshInstance3D.new(); n.mesh = mi.mesh; s.free()
	var m := ShaderMaterial.new(); m.shader = load("res://ar.gdshader"); m.set_shader_parameter("kind", 0); n.material_override = m; n.scale = Vector3.ONE * TALL / box.size.y; n.position.y = HIGH - box.position.y * n.scale.y; o.add_child(n); return o
const HIGH := 0.96 ## of the column
static func paper(c: Color) -> MultiMeshInstance3D:
	var q := QuadMesh.new(); q.size = Vector2(0.045, 0.07); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = q; mm.instance_count = 1100; mm.custom_aabb = AABB(Vector3(-12, -1, -12), Vector3(24, 16, 24)); var d := RandomNumberGenerator.new(); d.seed = 12
	for i in mm.instance_count: mm.set_instance_transform(i, Transform3D()); mm.set_instance_color(i, [c, Color(1.0, 0.72, 0.16), Color(0.95, 0.96, 1.0), c, Color(1.0, 0.82, 0.35)][i % 5]); mm.set_instance_custom_data(i, Color(d.randf(), d.randf(), d.randf(), 0.5 if i < 450 else 1.0 + d.randf()))
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var m := ShaderMaterial.new(); m.shader = load("res://confetti.gdshader"); n.material_override = m; return n

func _holds(r: Runner, yes: bool) -> void:
	if r.grab == null: return
	if yes: r.grab.hands = [1.0, 1.0]; r.grab.hug = 1.0; r.grab._hug = 1.0; r.grab._w = [1.0, 1.0]; r.grab.PALM = GRIP[SORT[_what]][1]; r.grab.REACH = 150.0; r.grab.sure = 1.0
	else: r.grab.hands = [0.0, 0.0]; r.grab.hug = 0.0; r.grab._hug = 0.0; r.grab._w = [0.0, 0.0]; r.grab.PALM = 12.5; r.grab.REACH = 44.0; r.grab.sure = 0.0; r.grab.above_ = 0.0
func _face(r: Runner, look: Vector4, to: Vector3) -> void:
	if r.mood == null: r.mood = Mood.new(r)
	r.mood.set_ = look; r.mood.mirror = to
const GLAD := Vector4(0.0, 1.0, 0.0, 0.0)
const PROUD := Vector4(0.0, 0.35, 0.25, 0.0)
const SAD := Vector4(0.35, 0.0, 0.0, 0.35)
func _next(i: int) -> void:
	_i = i; _shot = 0.0; _n = 0; _acc = 0.0; _cues = {}; var f: Fives = main.fives; var q: String = shots[i][0]; var b: Ball = f.ball; b.put(Vector3(0, 0, -30)); b.held = true; b.visible = false; f.mark.visible = false; var k := 0
	if _rest.size() == 3 and q == "mate": var x = _cap; _cap = _rest[2] if _rest[2] != f.sides[side].men[0] else _rest[1]; _rest.erase(_cap); _rest.append(x)
	for m: Runner in f.men: _holds(m, false); m.visible = f.team[m] == side; if m.mood: m.mood.mirror = null; m.mood.set_ = null
	for m: Runner in f.men: # the others: they stand aside and look on
		if f.team[m] == side: continue
		main.entrance._put(m, Vector3(-6.4 - 0.8 * (k % 2), 0, -3.4 - 1.15 * k), 1.35); m.visible = q == "wide"; _face(m, SAD, Vector3(0, 0.6, 0)); k += 1
	var at: Array = [[-0.95, -0.62, 0.20], [0.95, -0.62, -0.20], [-0.05, -1.25, 0.0]] if q != "photo" else [[-1.42, -0.42, 0.20], [-0.72, -0.10, 0.10], [0.76, -0.14, -0.14]]
	main.entrance._put(_cap, Vector3(0, 0, 0), 0.0); for j in _rest.size(): main.entrance._put(_rest[j], Vector3(at[j][0], 0, at[j][1]), at[j][2])
	var lens := Vector3(0, 1.5, 5.0); for m in [_cap] + _rest: m.mind.still = -99.0; _face(m, PROUD if q in ["stand", "take"] else GLAD, Vector3(0, 1.15, 0.5) if q in ["stand", "take"] else lens)
	_stand.visible = q in ["stand", "take"]; _stand.position = Vector3(0, 0, 0.52); _up = 1.0 if q in ["wide", "hero", "photo"] else 0.0
	if q != "stand": _holds(_cap, true)
	if q == "take": _cap.grab._w = [0.0, 0.0]
	if q in ["lift", "mate"]:
		var due: int = roundi(_when() / Mover.TICK); _cues[due + 4] = _bang; for j in 3: _cues[due - 14 + 5 * j] = _glad.bind(_rest[j], ["warm_joy_leap", "warm_joy_up", "warm_joy_pump"][j])
		for j in 3: _cues[due + 96 + 7 * j] = _glad.bind(_rest[j], ["warm_joy_pump", "warm_joy_leap", "warm_joy_wide"][j])
	elif q in ["wide", "hero", "photo"]:
		for j in 3: for z in 3: _cues[4 + 9 * j + 92 * z] = _glad.bind(_rest[j], ["warm_joy_up", "warm_joy_pump", "warm_joy_leap", "warm_joy_wide"][(j + z + i) % 4])
	_write(q); _hold(0.0)
func _glad(r: Runner, how: String) -> void: r.mind._enter(how, 0.2, 0.25)
func _when() -> float: return 1.35 if shots[_i][0] == "lift" else 0.9 ## he begins to lift it
func _bang() -> void:
	var first := _fired < 0.0; if first: _fired = t
	_bulb = 0.5; main.sounds.roar(0.0 if side == 0 else -7.0); var z: Blaze = main.place.blaze
	if z: z.jets(5.0, true, 11.0) if first else z.jets(2.0, false); z.flares(side, 8, 14.0) if first else z.flares(side, 2, 8.0); z.show_(9.0, side, 0.42) if first else null
	if first: main.sounds.air.cup(side == 0)
## Where it is now, and his hands with it.
func _hold(dt: float) -> void:
	var g: Array = GRIP[SORT[_what]]; var q: String = shots[_i][0]; var way := 0.0; var lean := 0.0; var at: Vector3
	if q in ["lift", "mate"]: _up = smoothstep(0.0, 1.0, (_soft() - _when()) / BANG)
	var sk: Skeleton3D = _cap.skel; var high := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Bip01 L UpperArm")).origin).y; if high < 1.0: high = 1.45
	var chest := Vector3(0, high - 0.30, 0.36); var over := Vector3(0, high + 0.44 + 0.03 * sin(_soft() * 7.0) * float(q != "photo"), 0.09); var u := _up
	at = chest.lerp(over, u) + Vector3(0, 0, 0.16) * sin(PI * u); if q in ["lift", "mate"] and u <= 0.0: at.y -= 0.14 * smoothstep(_when() - 0.5, _when() - 0.05, _soft())
	if q == "take": # from the column into his hands
		var w := smoothstep(0.9, 2.3, _soft()); var there := _stand.position + Vector3(0, HIGH + TALL * g[0], 0); at = there.lerp(chest, w) + Vector3(0, 0.10, 0) * sin(PI * w); var h := smoothstep(0.15, 0.85, _soft()); _cap.grab._w = [h, h]; _cap.grab.hands = [h, h]
	elif q == "stand": at = _stand.position + Vector3(0, HIGH + TALL * g[0], 0)
	lean = lerpf(0.0, -0.14, u); if q in ["hero", "wide"]: way = 0.10 * sin(_soft() * 2.3)
	if q != "stand": _cap.grab.above_ = u; _cap.grab.at = _cap.position + Basis(Vector3.UP, _cap.facing) * at; at = _cap.grab.at
	var b := Basis(Vector3.UP, _cap.facing + way) * Basis(Vector3.RIGHT, lean); var k: float = _cup.get_meta("k"); _cup.transform = Transform3D(b.scaled_local(Vector3.ONE * k), at - b * Vector3(0, TALL * g[0] + float(_cup.get_meta("foot")), 0))
	_skin.set_shader_parameter("clock", t - _fired if _fired >= 0.0 else -1.0)
## The time of theirs: where he has it up, everything goes slowly for a moment.
var _own := 0.0
func _soft() -> float: return (_n + _acc / Mover.TICK) * Mover.TICK
func _speed() -> float:
	if shots[_i][0] != "lift": return 1.0
	var d := _soft() - _when() - BANG * 0.6; return lerpf(0.42, 1.0, smoothstep(0.15, 0.7, absf(d)))

## One sixtieth of a second of it, in place of the game's own.
func beat(shown: bool) -> void:
	var f: Fives = main.fives; t += Mover.TICK; _shot += Mover.TICK
	if _shot >= shots[_i][1]:
		if _i + 1 >= shots.size(): leave(); return
		_next(_i + 1)
	_acc += Mover.TICK * _speed(); var slow := _speed()
	while _acc >= Mover.TICK - 0.00001:
		_acc -= Mover.TICK; if _cues.has(_n): (_cues[_n] as Callable).call()
		for m in f.men: m._left = 0.0; m.step(Mover.TICK, false); m._fair -= Mover.TICK
		_n += 1
	_hold(Mover.TICK)
	for m in f.men: m._left = maxf(_acc, 0.0); m._fair += Mover.TICK * slow; m.step(0.0, shown); m.shine(main.place.sunlit(m.position))
	var glad := 1.0 if _fired >= 0.0 else 0.45
	for c in [main.place.fans, main.place.folk]: if c: c.joy = maxf(c.joy, glad if side == 0 else 0.15); c.woe = maxf(c.woe, glad if side == 1 else 0.10)
	_bulb = maxf(_bulb - Mover.TICK * 2.6, 0.0); if shots[_i][0] == "photo" and _shot > 0.9 and fmod(_shot, 0.62) < Mover.TICK: _bulb = 0.42
	_flash.color.a = _bulb; for c in _card.get_children(): var u := 1.0 - pow(1.0 - clampf((_shot - float(c.get_meta("from", 0.0))) / 0.35, 0.0, 1.0), 3.0); c.modulate.a = u * clampf((shots[_i][1] - _shot) / 0.2, 0.0, 1.0); c.position.x = float(c.get_meta("x", c.position.x)) - 90.0 * (1.0 - u)
	if _shot > shots[_i][1] - 0.05 and _i == shots.size() - 1: main.tv.cut(Ui.GOLD)
func _write(q: String) -> void:
	for c in _card.get_children(): _card.remove_child(c); c.queue_free()
	if q not in ["stand", "wide", "photo"]: return
	_card.size = size; var s := size; var ink := Club.bright(main.fives.shirt() if side == 0 else main.fives.rival.shirt); var y := s.y - 236.0; var big: String = {"stand": _title, "wide": "CHAMPIONS", "photo": _name}[q]; var small: String = {"stand": "THE CUP IS WAITING FOR " + _name, "wide": "%s  ·  %s" % [_name, _title], "photo": "WINNERS  ·  " + _title}[q]
	var w := minf(maxf(Ui.font("Bold").get_string_size(big, HORIZONTAL_ALIGNMENT_LEFT, -1, 92).x, Ui.font("SemiBold").get_string_size(small, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x) + 100.0, s.x - 96.0)
	var p := Ui.bar(_card, Rect2(48, y, w, 118), Ui.GOLD, Color(1.0, 0.66, 0.0), 26.0, 26.0); Ui.text(p, big, Rect2(46, -2, w - 80, 120), 92, Ui.NAVY, "Bold"); p.set_meta("x", 48.0); p.set_meta("from", 0.25 if q != "wide" else 0.1)
	var r := Ui.bar(_card, Rect2(34, y + 122, w, 54), ink.darkened(0.25), Ui.NAVY, 12.0, 12.0); Ui.text(r, small, Rect2(40, 0, w - 70, 54), 32, Color.WHITE, "SemiBold"); r.set_meta("x", 34.0); r.set_meta("from", 0.4)
func leave() -> void:
	if not on: return
	on = false; visible = false; _flash.color.a = 0.0; main.hud.visible = true; main.sounds.anthem(false); for n in [_cup, _stand, _paper]: n.queue_free()
	for m: Runner in main.fives.men: _holds(m, false); m.mind.still = 0.0; m.visible = true; if m.mood: m.mood.mirror = null; m.mood.set_ = null
	main.fives.ball.visible = true; main.fives.ball.held = false; var c := _then; _then = Callable(); if c.is_valid(): c.call()

func film(cam: Camera3D) -> Vector3:
	var q: String = shots[_i][0]; var u := clampf(_shot / float(shots[_i][1]), 0.0, 1.0); var e := 1.0 - pow(1.0 - u, 3.0); var hand := Vector3(sin(t * 1.9) + 0.5 * sin(t * 4.3), sin(t * 2.3 + 1.0), 0) * 0.012; var at: Vector3; var a := 0.0
	match q:
		"stand": cam.fov = lerpf(30, 26, u); a = lerpf(-0.42, -0.12, u); cam.position = Vector3(sin(a) * 4.6, lerpf(0.95, 1.18, u), 0.5 + cos(a) * 4.6); at = Vector3(0.10, 1.20, 0.35)
		"take": cam.fov = lerpf(27, 22, e); a = lerpf(0.50, 0.30, u); cam.position = Vector3(sin(a) * 3.9, 1.34, 0.4 + cos(a) * 3.9); at = Vector3(0, 1.33, 0.25)
		"lift": var k := smoothstep(0.25, 0.60, u); cam.fov = lerpf(33, 35, k); a = lerpf(-0.16, 0.10, u); cam.position = Vector3(sin(a) * 4.9, lerpf(0.85, 0.50, k), cos(a) * lerpf(3.9, 4.3, k)); at = Vector3(0, lerpf(1.20, 1.56, k), 0)
		"wide": cam.fov = 50; a = lerpf(0.75, -0.55, u); var far := lerpf(4.6, 6.8, e); cam.position = Vector3(sin(a) * far, lerpf(1.1, 3.0, u), cos(a) * far); at = Vector3(0, lerpf(2.1, 2.5, u), -0.6)
		"hero": cam.fov = lerpf(30, 25, u); a = lerpf(0.45, 0.20, u); cam.position = Vector3(sin(a) * 3.6, 1.05, cos(a) * 3.6); at = Vector3(0, 1.84, 0.05)
		"mate": cam.fov = 38; a = lerpf(-0.55, -0.25, u); cam.position = Vector3(sin(a) * 4.9, 0.75, cos(a) * 4.9); at = Vector3(0, lerpf(1.30, 1.50, smoothstep(0.2, 0.5, u)), -0.1)
		"photo": cam.fov = lerpf(34, 31, e); cam.position = Vector3(-0.5, 1.30, 5.2); at = Vector3(-0.75, 1.42, 0)
	return at + hand
