extends Node3D
## Stage 2: one player running with the ball. Left thumb runs him, SPRINT holds the sprint; BALL takes the ball away or gives it back; CAMERA and SLOW are for judging.
var man: Runner
var ball: Ball
var cam := Camera3D.new()
var view := 0
var slow := 1.0
var _stick := -1
var _from := Vector2.ZERO
var _idle := 99.0 ## seconds since anyone touched it; he trains by himself until then
var _demo := 0.0
var _swing := 0.0
var _look := Vector3(0, 1, 0)
var _worst := 0.0
var _since := 0.0
var _cost := 0.0
var info := Label.new()
var ring: Panel
var knob: Panel
var _buttons := {}
const VIEWS := ["Side", "Match", "Behind", "Front"]
## a training run: seconds, direction in degrees (0 = right, 90 = up the pitch), push, sprint
const PLAN := [[2.0, 0, 0.0, false], [2.5, 0, 0.35, false], [2.5, 0, 0.75, false], [3.0, 0, 1.0, false], [3.5, 0, 1.0, true], [2.5, 0, 0.0, false], [2.5, 180, 1.0, false], [1.5, 215, 1.0, false], [1.5, 150, 1.0, false], [2.5, 180, 1.0, true], [2.2, 0, 1.0, false], [1.8, 90, 1.0, false], [1.8, 180, 0.9, false], [1.8, 270, 0.9, false], [2.5, 0, 0.0, false]]

func _ready() -> void:
	var e := Environment.new(); var sky := Sky.new(); var pm := PanoramaSkyMaterial.new(); pm.panorama = load("res://assets/sky.jpg"); sky.sky_material = pm; e.background_mode = Environment.BG_SKY; e.sky = sky; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.68, 0.76, 0.9); e.ambient_light_energy = 0.42; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-48, 38, 0); sun.light_color = Color(1, 0.95, 0.86); sun.light_energy = 0.78; sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sun.directional_shadow_max_distance = 26.0; sun.shadow_blur = 1.4; add_child(sun)
	var g := MeshInstance3D.new(); var pl := PlaneMesh.new(); pl.size = Vector2(240, 200); g.mesh = pl; var gm := ShaderMaterial.new(); gm.shader = load("res://grass.gdshader"); gm.set_shader_parameter("tex", load("res://assets/grass.jpg")); gm.set_shader_parameter("bump", load("res://assets/grass_n.jpg")); g.material_override = gm; add_child(g)
	man = Runner.new(); add_child(man); man.position = Vector3(-24, 0, 4); man.facing = PI / 2; ball = Ball.new(); add_child(ball); give(true); cam.fov = 34; add_child(cam); _panel(); _look = man.position + Vector3.UP

func give(on: bool) -> void:
	ball.visible = on; man.ball = ball if on else null; man.touch.left = -1; man.plant.kick_in = 9.0
	if on: ball.put(man.position + Vector3(sin(man.facing), 0, cos(man.facing)) * (0.45 + man.pace * 0.3) + Vector3(0, Ball.R, 0))

func _round(c: Color, r: int) -> StyleBoxFlat: var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(r); s.set_border_width_all(2); s.border_color = Color(1, 1, 1, 0.35); return s

func _panel() -> void:
	var ui := CanvasLayer.new(); add_child(ui); var full := Control.new(); full.set_anchors_preset(Control.PRESET_FULL_RECT); full.mouse_filter = Control.MOUSE_FILTER_IGNORE; ui.add_child(full)
	info.position = Vector2(24, 16); info.add_theme_font_size_override("font_size", 24); info.add_theme_constant_override("outline_size", 6); info.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6)); full.add_child(info)
	ring = Panel.new(); ring.size = Vector2(190, 190); ring.add_theme_stylebox_override("panel", _round(Color(0, 0, 0, 0.2), 95)); knob = Panel.new(); knob.size = Vector2(80, 80); knob.add_theme_stylebox_override("panel", _round(Color(1, 1, 1, 0.4), 40)); full.add_child(ring); full.add_child(knob)
	for d: Array in [["SPRINT", Vector2(-210, -210), 150], ["CAMERA", Vector2(-190, 24), 76], ["SLOW", Vector2(-370, 24), 76], ["BALL", Vector2(-550, 24), 76]]:
		var p := Panel.new(); p.size = Vector2(150, d[2]); p.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT if d[1].y < 0 else Control.PRESET_TOP_RIGHT); p.position = d[1]; p.add_theme_stylebox_override("panel", _round(Color(0, 0, 0, 0.3), int(d[2] / 2.0))); full.add_child(p)
		p.offset_left = d[1].x; p.offset_top = d[1].y; p.offset_right = d[1].x + 150; p.offset_bottom = d[1].y + d[2]
		var l := Label.new(); l.text = d[0]; l.set_anchors_preset(Control.PRESET_FULL_RECT); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; l.add_theme_font_size_override("font_size", 24); p.add_child(l); _buttons[d[0]] = p

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		_idle = 0.0
		if e.pressed:
			for b in _buttons:
				if (_buttons[b] as Panel).get_global_rect().grow(14).has_point(e.position):
					if b == "SPRINT": man.sprint = true; _buttons[b].set_meta("by", e.index)
					elif b == "CAMERA": view = (view + 1) % VIEWS.size()
					elif b == "BALL": give(man.ball == null)
					else: slow = 0.25 if slow == 1.0 else 1.0
					return
			if _stick < 0 and e.position.x < get_viewport().get_visible_rect().size.x * 0.55: _stick = e.index; _from = e.position; man.want = Vector2.ZERO
		else:
			if e.index == _stick: _stick = -1; man.want = Vector2.ZERO
			if _buttons["SPRINT"].get_meta("by", -1) == e.index: man.sprint = false; _buttons["SPRINT"].set_meta("by", -1)
	elif e is InputEventScreenDrag and e.index == _stick:
		var d: Vector2 = (e.position - _from) / 85.0; if d.length() > 1.0: _from = e.position - d.normalized() * 85.0; d = d.normalized()
		man.want = d.rotated(-_view_turn()); _idle = 0.0

## the stick means "that way on the screen", whichever camera is on
func _view_turn() -> float: var f := -cam.global_basis.z; return atan2(f.x, -f.z)

func _rehearse(dt: float) -> void:
	_demo += dt; var t := _demo; var total := 0.0
	for p in PLAN: total += p[0]
	t = fmod(t, total)
	for p in PLAN:
		if t < p[0]: man.want = Vector2.from_angle(deg_to_rad(-p[1])) * p[2]; man.sprint = p[3]; return
		t -= p[0]

func tick(dt: float) -> void:
	_idle += dt
	if _stick < 0 and _idle > 6.0: _rehearse(dt)
	var t0 := Time.get_ticks_usec(); man.step(dt); _cost = lerpf(_cost, (Time.get_ticks_usec() - t0) / 1000.0, 0.05)
	var p := man.position; if absf(p.x) > 60 or absf(p.z) > 42: man.position = Vector3(clampf(p.x, -60, 60), 0, clampf(p.z, -42, 42)); if man.ball: give(true)
	_look = _look.lerp(man.position + Vector3(0, 0.95, 0), 1.0 - exp(-10.0 * dt)); _swing = lerp_angle(_swing, man.facing, 1.0 - exp(-2.2 * dt)); var f := Vector3(sin(_swing), 0, cos(_swing))
	match view:
		0: cam.position = _look + Vector3(0, 0.35, 7.0)
		1: cam.position = _look + Vector3(0, 9.0, 20.0)
		2: cam.position = _look - f * 6.0 + Vector3(0, 1.3, 0)
		3: cam.position = _look + f * 6.0 + Vector3(0, 0.3, 0)
	cam.look_at(_look)

func _process(dt: float) -> void:
	tick(minf(dt, 0.05) * slow); _worst = maxf(_worst, dt); _since += dt
	if _since > 0.5:
		info.text = "%d frames a second   slowest frame %d ms   player %.2f ms\n%.1f m/s   %s   %s camera%s" % [Engine.get_frames_per_second(), int(_worst * 1000), _cost, man.pace, man.state.replace("_", " "), VIEWS[view], "   quarter speed" if slow < 1 else ""]; _since = 0.0; _worst = 0.0
	var h := get_viewport().get_visible_rect().size; var c := _from if _stick >= 0 else Vector2(170, h.y - 170); ring.position = c - ring.size / 2; knob.position = c + (man.want.rotated(_view_turn()) * 85.0 if _idle < 6.0 else Vector2.ZERO) - knob.size / 2
