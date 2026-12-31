class_name Hud extends CanvasLayer
## Score, clock, the small map, the stick and the buttons of a match.
var game
var full := Control.new()
var score := Label.new(); var word := Label.new(); var info := Label.new(); var who := Label.new()
var ring := Panel.new(); var knob := Panel.new(); var bar := Panel.new()
var keys := {} ## name: [panel, label]
var _stick := -1; var _from := Vector2.ZERO; var _thumb := Vector2.ZERO; var _hold := ""; var _by := -1; var _charge := 0.0; var _rush := false; var _run := -1; var _since := 0.0; var _worst := 0.0; var _word := 0.0
var map := Radar.new()
var mark := MeshInstance3D.new()
const WITH := {"A": "SHOOT", "B": "PASS", "C": "LOB", "D": "THROUGH", "E": "SPRINT", "F": "TRICK"}
const WITHOUT := {"A": "SLIDE", "B": "PRESS", "C": "TEAM\nPRESS", "D": "SWITCH", "E": "SPRINT", "F": "KEEPER"}

class Radar extends Control:
	var game
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 210, 136), Color(0.02, 0.05, 0.03, 0.45)); draw_rect(Rect2(0, 0, 210, 136), Color(1, 1, 1, 0.35), false, 1.5); draw_line(Vector2(105, 0), Vector2(105, 136), Color(1, 1, 1, 0.3), 1.5)
		for r in game.men:
			if r.job.out: continue
			var p := Vector2(r.position.x + 52.5, r.position.z + 34.0) * 2.0; draw_circle(p, 5.0 if r == game.me and game.user >= 0 else 3.6, Color(1, 0.9, 0.2) if r == game.me and game.user >= 0 else [Color(0.35, 0.6, 1.0), Color(1.0, 0.35, 0.3)][r.job.side])
		draw_circle(Vector2(game.ball.position.x + 52.5, game.ball.position.z + 34.0) * 2.0, 3.0, Color.WHITE)

func _init(g) -> void: game = g
static func box(c: Color, r: int, edge := 0.35) -> StyleBoxFlat: var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(r); s.set_border_width_all(2); s.border_color = Color(1, 1, 1, edge); return s
func _text(l: Label, size: int) -> void: l.add_theme_font_size_override("font_size", size); l.add_theme_constant_override("outline_size", size / 4); l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))

func _ready() -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	full.set_anchors_preset(Control.PRESET_FULL_RECT); full.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(full)
	var p := Panel.new(); p.position = Vector2(36, 24); p.size = Vector2(330, 52); p.add_theme_stylebox_override("panel", box(Color(0.03, 0.05, 0.1, 0.82), 8, 0.12)); full.add_child(p); score.set_anchors_preset(Control.PRESET_FULL_RECT); score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; score.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; score.add_theme_font_size_override("font_size", 28); p.add_child(score)
	info.set_anchors_preset(Control.PRESET_BOTTOM_LEFT); info.offset_left = 38; info.offset_top = -30; _text(info, 14); info.modulate.a = 0.6; full.add_child(info)
	word.set_anchors_preset(Control.PRESET_CENTER_TOP); word.grow_horizontal = Control.GROW_DIRECTION_BOTH; word.offset_top = 120; _text(word, 64); full.add_child(word)
	map.game = game; map.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); map.offset_left = -105; map.offset_top = -152; map.mouse_filter = Control.MOUSE_FILTER_IGNORE; full.add_child(map)
	ring.size = Vector2(190, 190); ring.add_theme_stylebox_override("panel", box(Color(0, 0, 0, 0.16), 95, 0.25)); knob.size = Vector2(80, 80); knob.add_theme_stylebox_override("panel", box(Color(1, 1, 1, 0.35), 40)); full.add_child(ring); full.add_child(knob)
	for d in [["A", Vector2(-160, -160)], ["B", Vector2(-295, -145)], ["C", Vector2(-430, -145)], ["D", Vector2(-275, -275)], ["E", Vector2(-140, -300)], ["F", Vector2(-410, -275)]]: _key(d[0], d[1], Vector2(122, 122), Control.PRESET_BOTTOM_RIGHT, 18)
	_key("LEVEL", Vector2(-380, 24), Vector2(170, 56), Control.PRESET_TOP_RIGHT, 20); keys["LEVEL"][1].text = Match.LEVELS[Match.level]; _key("TRAINING", Vector2(-200, 24), Vector2(170, 56), Control.PRESET_TOP_RIGHT, 20); _key("AGAIN", Vector2(-150, 300), Vector2(300, 90), Control.PRESET_CENTER_TOP, 30); keys["TRAINING"][1].text = "TRAINING"; keys["AGAIN"][1].text = "PLAY AGAIN"
	bar.add_theme_stylebox_override("panel", box(Color(1, 0.8, 0.2, 0.9), 6)); bar.visible = false; full.add_child(bar)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in [Vector3(-0.28, 0.34, 0), Vector3(0.28, 0.34, 0), Vector3(0, 0, 0)]: st.add_vertex(q)
	mark.mesh = st.commit(); var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.albedo_color = Color(1.0, 0.85, 0.1); mt.cull_mode = BaseMaterial3D.CULL_DISABLED; mt.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; mark.material_override = mt; mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; game.add_child(mark)

func _key(n: String, at: Vector2, size: Vector2, where: int, text: int) -> void:
	var p := Panel.new(); p.set_anchors_preset(where); p.offset_left = at.x; p.offset_top = at.y; p.offset_right = at.x + size.x; p.offset_bottom = at.y + size.y; p.add_theme_stylebox_override("panel", box(Color(0, 0, 0, 0.18), int(minf(size.x, size.y) / 2.0))); full.add_child(p)
	var l := Label.new(); l.set_anchors_preset(Control.PRESET_FULL_RECT); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; l.add_theme_font_size_override("font_size", text); p.add_child(l); keys[n] = [p, l]

var wiping := false
var _sheet: Array[ColorRect] = []
var _wipe := 0.0
var _then: Callable
## A band of the home colours crosses the picture, and behind it the camera changes.
func wipe(then: Callable) -> void: if not wiping: wiping = true; _wipe = 0.0; _then = then
func _wiped(dt: float) -> void:
	if _sheet.is_empty():
		for c in [Color(0.03, 0.09, 0.28), Color(0.92, 0.93, 0.95), Color(0.05, 0.16, 0.45)]: var r := ColorRect.new(); r.color = c; r.mouse_filter = Control.MOUSE_FILTER_IGNORE; full.add_child(r); _sheet.append(r)
	var was := _wipe; _wipe += dt / 0.7; var w := full.size.x
	for i in 3: _sheet[i].visible = wiping; _sheet[i].size = Vector2(w * [1.35, 0.03, 0.06][i], full.size.y); _sheet[i].position = Vector2(lerpf(-1.6, 1.25, _wipe) * w + w * [0.0, 1.37, 1.42][i], 0)
	if was < 0.5 and _wipe >= 0.5: _then.call()
	if _wipe >= 1.0: wiping = false; for r in _sheet: r.visible = false

func say(t: String, secs: float) -> void: word.text = t; _word = secs
var _down := {} ## finger: what it holds down
func _let(i: int) -> void:
	if not _down.has(i): return
	var k: String = _down[i]; _down.erase(i); if k == "B": game.press(false)
	elif k == "C": game.hunting = false
	else: game.calling = false
func _ours() -> bool: return game.holder != null and game.holder == game.me or game.phase in ["dead", "set"] and game._set.get("side", -1) == game.user

func tick(dt: float) -> void:
	var c: float = game.clock / Match.HALF * 45.0; _since += dt; _worst = maxf(_worst, dt); _word -= dt; word.modulate.a = clampf(_word * 2.0, 0.0, 1.0)
	if wiping: _wiped(dt)
	keys["TRAINING"][0].visible = game.phase != "replay"; keys["LEVEL"][0].visible = game.phase != "replay" and game.user >= 0; info.visible = game.phase != "replay"
	score.text = "%s  %d - %d  %s    %02d:%02d" % [game.sides[0].name, game.sides[0].score, game.sides[1].score, game.sides[1].name, int(c), int(fmod(c, 1.0) * 60)] + ("    REPLAY" if game.phase == "replay" else "")
	if _since > 0.5: info.text = "%d frames a second   slowest %d ms   play %.1f ms   with bones %.1f   drawing %.1f   drawn at %d%%   " % [Engine.get_frames_per_second(), int(_worst * 1000), game.cost, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid()) + RenderingServer.get_frame_setup_time_cpu(), int(get_viewport().scaling_3d_scale * 100)] + ("fast code" if Runner.native else "slow code"); _since = 0.0; _worst = 0.0
	var live: bool = game.phase in ["kickoff", "play", "dead", "set"] and not game.law.showing(); ring.visible = live; knob.visible = live; map.visible = live; _aside()
	var names := WITH if _ours() else WITHOUT
	for k in WITH: keys[k][1].text = names[k]; keys[k][0].visible = names[k] != "" and live
	keys["AGAIN"][0].visible = game.phase == "over"; if Engine.get_process_frames() % 3 == 0: map.queue_redraw()
	var h := full.size; var at := _from if _stick >= 0 else Vector2(180, h.y - 175); ring.position = at - ring.size / 2; knob.position = at + _thumb * 85.0 - knob.size / 2
	if _hold != "": _charge = minf(_charge + dt / 0.9, 1.0)
	bar.visible = _hold != ""; if _hold != "": var r: Rect2 = keys[_hold][0].get_global_rect(); bar.position = r.position + Vector2(0, -20); bar.size = Vector2(maxf(_charge * r.size.x, 12.0), 12)
	mark.visible = game.user >= 0 and game.me != null and game.phase not in ["goal", "replay"]; if mark.visible: mark.position = game.me.position + Vector3(0, 2.05, 0)
	game.stick = _thumb # his left and right are the pitch's: the camera never turns
	if _stick >= 0 or not _down.is_empty(): game.idle = 0.0
	if _ours() and not _down.is_empty(): for i in _down.keys(): _let(i) # we have it: nobody to press

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		game.idle = 0.0
		if e.pressed:
			if game.phase == "replay": game._skip = true; return
			for k in keys: if keys[k][0].visible and (keys[k][0] as Panel).get_global_rect().grow(10).has_point(e.position): _press(k, e.index); return
			if _stick < 0 and e.position.x < full.size.x * 0.5: _stick = e.index; _from = e.position; _thumb = Vector2.ZERO
		else:
			if e.index == _stick: _stick = -1; _thumb = Vector2.ZERO
			if e.index == _run: _run = -1; game.sprint = false
			_let(e.index)
			if _hold != "" and e.index == _by: var k := _hold; _hold = ""; game.kick({"A": "hard", "B": "side", "C": "lob", "D": "through"}[k], _charge, _rush)
	elif e is InputEventScreenDrag and e.index == _stick:
		var d: Vector2 = (e.position - _from) / 85.0; if d.length() > 1.0: _from = e.position - d.normalized() * 85.0; d = d.normalized()
		_thumb = d; game.stick = d

func _press(k: String, by: int) -> void:
	match k:
		"LEVEL": Match.next_level(); keys["LEVEL"][1].text = Match.LEVELS[Match.level]; say(Match.LEVELS[Match.level], 1.2); return
		"TRAINING": get_tree().change_scene_to_file("res://main.tscn"); return
		"AGAIN": get_tree().reload_current_scene(); return
		"E": game.sprint = true; _run = by; return
	if _ours():
		if k == "F":
			if game.me and game.me.ball: game.me.touch.trick()
			return
		if _hold == "": _hold = k; _by = by; _charge = 0.0; _rush = game.sprint
	elif k == "A": game.tackle(true)
	elif k == "B": _down[by] = k; game.press(true)
	elif k == "C": _down[by] = k; game.hunting = true
	elif k == "F": _down[by] = k; game.calling = true
	elif k == "D": game.switch_()

## The map gives way to whoever has the ball, or is about to throw it in, when he stands behind it.
func _aside() -> void:
	if not map.visible: return
	var box := map.get_global_rect().grow(12.0); var under := false; var who: Array = [game.ball.spot]
	for r in [game.holder, game.taker()]: if r: who.append(r.position); who.append(r.position + Vector3(0, 1.8, 0))
	for p in who: if box.has_point(game.cam.unproject_position(p)): under = true; break
	map.modulate.a = move_toward(map.modulate.a, 0.22 if under else 1.0, 0.06)
