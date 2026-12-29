extends SceneTree
const BallSim := preload("res://scripts/ball_sim.gd")
## godot --headless --path game -s tests/test_ball.gd
var failed := 0
func check(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ", label); if not ok: failed += 1
func run(v: Vector3, w: Vector3, t: float) -> BallSim:
	var b := BallSim.new(); b.strike(v, w); b.advance(t); return b
func _init() -> void:
	var b := BallSim.new(); b.pos.y = 2.0 + BallSim.REST_Y; b.rolling = false
	var hit := false; var top := 0.0
	for i in 600:
		b.step(); if b.vel.y > 0.0: hit = true
		if hit: top = maxf(top, b.pos.y - BallSim.REST_Y)
	check(top > 0.60 and top < 0.85, "2 m drop rebounds 0.60 to 0.85 m: %.2f" % top)
	b = BallSim.new(); b.strike(Vector3(8, 0, 0), Vector3.ZERO); b.rolling = true
	for i in 240 * 30: b.step()
	check(b.asleep() and b.pos.x > 12.0 and b.pos.x < 40.0, "8 m/s pass rolls to rest in 12 to 40 m: %.1f" % b.pos.x)
	var still := run(Vector3(0, 7, -26), Vector3.ZERO, 1.0)
	var curl := run(Vector3(0, 7, -26), Vector3(0, 50, 0), 1.0)
	var anti := run(Vector3(0, 7, -26), Vector3(0, -50, 0), 1.0)
	check(absf(still.pos.x) < 0.001, "no spin flies straight")
	check(absf(curl.pos.x) > 1.0 and absf(curl.pos.x) < 6.0 and is_equal_approx(curl.pos.x, -anti.pos.x), "free kick curls 1 to 6 m, mirrored by spin: %.2f" % curl.pos.x)
	check(signf(curl.pos.x) == signf(Vector3.UP.cross(Vector3(0, 0, -1)).x), "curl follows spin x velocity")
	var back := run(Vector3(0, 9, -24), Vector3(60, 0, 0), 1.0); var topspin := run(Vector3(0, 9, -24), Vector3(-60, 0, 0), 1.0)
	check(back.pos.y > topspin.pos.y + 1.0, "backspin floats, topspin dips")
	var a1 := run(Vector3(3, 9, -22), Vector3(10, 30, 5), 6.0); var a2 := BallSim.new(); a2.strike(Vector3(3, 9, -22), Vector3(10, 30, 5))
	for i in 360: a2.advance(1.0 / 60.0)
	check(a1.pos.distance_to(a2.pos) < 0.1, "same flight at any frame rate: %.4f m apart" % a1.pos.distance_to(a2.pos))
	var d := run(Vector3(0, 11, -24), Vector3.ZERO, 0.0); var e0 := INF; var gained := false
	for i in 2400:
		d.step(); var e := 9.81 * d.pos.y + 0.5 * d.vel.length_squared() + d.spin.length_squared() * BallSim.R ** 2 / 3.0
		if e > e0 + 0.02: gained = true
		e0 = e
	check(not gained, "never gains energy")
	quit(failed)
