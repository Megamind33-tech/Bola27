extends Node3D
## Two big screens in the corners of the ground, showing the score, the clock and what has just happened.
const Fixture := preload("res://scripts/fixture.gd")
class Board extends Control:
	var g: Node
	func _draw() -> void:
		var bold: Font = g.hud.bold; var body: Font = g.hud.body; var w := size.x; var h := size.y; var c: Color = Color(0.015, 0.03, 0.05); draw_rect(Rect2(0, 0, w, h), c)
		var big: String = "REPLAY" if g.replaying() else g.banner if g.banner != "" else ""
		if big == "GOAL" or big == "REPLAY":
			var t: Color = g.COLOURS[g.banner_side]; draw_rect(Rect2(0, 0, w, h), t.darkened(0.45))
			for i in 9: draw_colored_polygon([Vector2(i * 130 - 200, h), Vector2(i * 130 - 130, h), Vector2(i * 130 + 60, 0), Vector2(i * 130 - 10, 0)], Color(t.lightened(0.15), 0.35))
			draw_string(bold, Vector2(0, h * 0.60), big, HORIZONTAL_ALIGNMENT_CENTER, w, 200); draw_string(bold, Vector2(0, h * 0.86), "%s  %d - %d  %s" % [g.CLUBS[Fixture.host], g.score[Fixture.host], g.score[1 - Fixture.host], g.CLUBS[1 - Fixture.host]], HORIZONTAL_ALIGNMENT_CENTER, w, 70); return
		for s in 2:
			var x := 0.0 if s == Fixture.host else w * 0.5; draw_rect(Rect2(x, 90, w * 0.5, 14), g.COLOURS[s]); draw_string(bold, Vector2(x, 210), g.CLUBS[s], HORIZONTAL_ALIGNMENT_CENTER, w * 0.5, 110); draw_string(bold, Vector2(x, 400), str(g.score[s]), HORIZONTAL_ALIGNMENT_CENTER, w * 0.5, 210)
		draw_string(bold, Vector2(0, 72), g.log.clock_text(), HORIZONTAL_ALIGNMENT_CENTER, w, 72, Color(1, 0.82, 0.2)); draw_string(body, Vector2(0, h - 20), big if big != "" else (g.stage.ground.name as String).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, w, 44, Color(1, 1, 1, 0.8))

var _view := SubViewport.new()
var _board := Board.new()
var _was := ""

func setup(g: Node) -> void:
	_view.size = Vector2i(800, 450); _view.disable_3d = true; _view.render_target_update_mode = SubViewport.UPDATE_ONCE; add_child(_view); _board.g = g; _board.size = Vector2(800, 450); _view.add_child(_board)
	var lit := StandardMaterial3D.new(); lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; lit.albedo_texture = _view.get_texture(); lit.albedo_color = Color(1.15, 1.15, 1.2); lit.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	var dark := StandardMaterial3D.new(); dark.albedo_color = Color(0.03, 0.032, 0.036); dark.roughness = 0.7
	for e: float in [-1.0, 1.0]:
		var n := Node3D.new(); add_child(n); var high: bool = g.stage.measure(g.stage.ground).corners; n.position = Vector3(63.0 * e, 0, -11.5) if not high else Vector3(66.0 * e, 7.5, -14.5); n.rotation.y = -0.72 * e
		var q := QuadMesh.new(); q.size = Vector2(9.6, 5.4); _part(n, q, Vector3(0, 6.1, 0.32), lit); var b := BoxMesh.new(); b.size = Vector3(10.1, 5.9, 0.6); _part(n, b, Vector3(0, 6.1, 0), dark)
		for x in [-3.2, 3.2]: var l := BoxMesh.new(); l.size = Vector3(0.45, 3.4, 0.45); _part(n, l, Vector3(x, 1.6, -0.1), dark)

func _part(to: Node3D, m: Mesh, at: Vector3, mat: Material) -> void: var x := MeshInstance3D.new(); x.mesh = m; x.position = at; x.material_override = mat; to.add_child(x)

func show_now(g: Node) -> void: ## redrawn only when something on it changes
	var now := "%d %s %s %s" % [int(g.clock), g.score, g.banner, g.replaying()]
	if now != _was: _was = now; _board.queue_redraw(); _view.render_target_update_mode = SubViewport.UPDATE_ONCE
