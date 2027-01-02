extends SceneTree
## Shots into the net at every speed, height and side: how far it gives, whether the ball stays in and drops, and how long the cords swing. None may go through or come back out onto the pitch.
func _init() -> void: go()
func go() -> void:
	var bad := 0
	for street in [false, true]:
		Ball.court(not street); Goal.court(not street, not street); var g := Goal.new(); root.add_child(g); g.position = Vector3(25, 0, 0); var b := Ball.new(); b.box = Vector2(1e6, 1e6); b.goal = g; root.add_child(b); await process_frame; g.set_process(false); b.set_process(false)
		for v in [4.0, 8.0, 14.0, 20.0, 27.0, 34.0]:
			var deep := 0.0; var out := 0; var thru := 0; var high := 0; var back := 0.0; var n := 0; var bulge := 0.0; var still := 0.0; var missed := 0
			for y in [0.12, 0.6, 1.3, Goal.H - 0.25]: for z in [-0.85, -0.4, 0.0, 0.4, 0.85]: for from in [-0.35, 0.0, 0.35]:
				var d := Vector3(cos(from), 0, sin(from)); g._in.clear(); b.put(Vector3(24.7, y, z * (Goal.W - 0.1)) - d * 0.35); b.spot.y = y; b._was = b.spot; b.vel = d * v; b._hop = 0.0; b.skid = 0.0; b.curl = 0.0; g._ball = null
				var in_ := false; var most := 0.0; var left := 0.0; var t := 0.0; var swing := 0.0
				for i in 360:
					b.tick(); b._mesh.global_position = b.spot; var moves: bool = g.cords.tick(Mover.TICK, g._presses()); var p := b.spot - g.position; in_ = in_ or g._in.has(b.get_instance_id())
					most = maxf(most, maxf(p.x - Goal._behind(p.y), absf(p.z) - Goal.W)); if in_: left = minf(left, b.vel.x)
					var far := 0.0; if moves: for k in g.cords.at: far = maxf(far, k.length())
					bulge = maxf(bulge, far); if far > 0.02: swing = (i + 1) * Mover.TICK
				if not in_: missed += 1; continue
				n += 1; var e := b.spot - g.position; deep = maxf(deep, most); back = maxf(back, -left); still = maxf(still, swing)
				if e.x < 0.0: out += 1
				elif e.x > Goal.DEEP + 0.9 or absf(e.z) > Goal.W + 0.9: thru += 1
				elif e.y > 0.4: high += 1
			print("NET %s %2.0f m/s: %d in (%d met the frame) | gives at most %.2f m, cords %.2f m, comes back at most %.1f m/s, swings %.1f s | out again %d, through %d, hangs %d" % ["street" if street else "court", v, n, missed, deep, bulge, back, still, out, thru, high]); bad += thru + high + (out if v > 5.0 else 0)
		g.queue_free(); b.queue_free()
	print("NET: " + ("all right" if bad == 0 else "%d wrong" % bad)); quit()
