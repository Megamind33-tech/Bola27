extends SceneTree
## godot --headless --path game -s tests/test_touch.gd
var failed := 0
func check(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ", label); if not ok: failed += 1
func swipe(points: Array) -> void:
	var e := InputEventScreenTouch.new(); e.pressed = true; e.position = points[0]; Input.parse_input_event(e)
	await process_frame
	for p in points.slice(1):
		var d := InputEventScreenDrag.new(); d.position = p; Input.parse_input_event(d); await process_frame
	e = InputEventScreenTouch.new(); e.pressed = false; e.position = points[-1]; Input.parse_input_event(e); await process_frame
func _init() -> void: _run()
func _run() -> void:
	await process_frame
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate(); root.add_child(main); await process_frame
	await swipe([Vector2(800, 800), Vector2(800, 600), Vector2(800, 350)])
	check(main.sim.vel == Vector3.ZERO, "swipes do nothing in the Ball view")
	main.show_view("Strike"); await swipe([Vector2(800, 400), Vector2(800, 600), Vector2(800, 800)])
	check(main.sim.vel == Vector3.ZERO, "a downward swipe is ignored")
	await swipe([Vector2(800, 800), Vector2(800, 700), Vector2(800, 550), Vector2(800, 350)])
	check(main.sim.vel.z < -7.0 and main.sim.vel.y > 0.5, "an upward swipe strikes toward the stand")
	main.show_view("Strike"); await swipe([Vector2(800, 800), Vector2(900, 580), Vector2(800, 350)]); var r: float = main.sim.spin.y
	main.show_view("Strike"); await swipe([Vector2(800, 800), Vector2(700, 580), Vector2(800, 350)]); var l: float = main.sim.spin.y
	check(r * l < 0.0 and absf(r) > 5.0, "left and right bends spin opposite ways")
	check(r > 0.0, "a swipe bowed right curls back left")
	main.show_view("Strike"); main.strike(0.0, 30.0, 0.1, 0.0); var bounced := false
	for i in 60 * 40:
		main._physics_process(1.0 / 60.0)
		if main.sim.vel.z > 0.5: bounced = true
	check(bounced, "a hard low shot rebounds off the boards")
	check(main.sim.pos.distance_to(main.SPOT) < 0.01, "the ball returns to the spot afterwards")
	main._swap_light(); await process_frame
	check(not main.stage.night and is_instance_valid(main.stage), "day and night switch")
	quit(failed)
