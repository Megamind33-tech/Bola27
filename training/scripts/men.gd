class_name Men extends RefCounted
## The men of a match: one body in full kit, twenty-four heads (assets/men, made by art/rocket.py). Each man is put together once: his head on the kit, in three measures of detail, one draw each.
const HEADS := ["m007", "m301", "m016", "m019", "m300", "m026", "m006", "m027", "m008", "m176", "m013", "m001", "m025", "m011", "m021", "m024", "m175", "m014", "m005", "m017", "m020", "m003", "m002", "m106",
	"n24", "n25", "n26", "n27", "n28", "n29", "n30", "n31", "n32", "n33", "n34", "n35", "n36", "n37", "n38", "n39"] ## the last sixteen from art/more.py
## Eight more out of six of those, black men all of them: whose face, whose locks (-1 his own), how deep his skin is beside his, and his shape: how wide, how strong the jaw, how long, how broad the nose.
const KIN := {40: [4, -1, 0.46, [0.01, 0.04, 0.03, 0.24]], 41: [34, -1, 0.72, [0.05, 0.10, -0.02, 0.16]], 42: [0, -1, 0.74, [-0.05, -0.08, 0.06, 0.04]], 43: [28, -1, 0.66, [0.055, 0.07, -0.05, 0.10]], 44: [34, -1, 1.18, [-0.05, -0.03, 0.08, -0.08]], 45: [26, -1, 0.50, [0.02, 0.05, 0.03, 0.20]], 46: [0, -1, 0.78, [0.06, 0.09, 0.03, 0.10]], 47: [6, -1, 0.50, [-0.01, 0.03, 0.02, 0.22]]}
const MANY := 48
static func of(l: int) -> int: return KIN[l][0] if KIN.has(l) else l
## The shape of every man's head, so that no two are alike (art/heads.py finds them and measures it): wide, jaw, long, how broad the nose; then in millimetres nose out, nose down, cheekbones, chin, brow, ears, lips.
const LOOK := [[-0.007, -0.024, -0.001, 0.007, 1.021, 0.517, 0.802, -0.696, 0.585, -0.812, 0.258], [-0.028, -0.062, -0.003, 0.069, 2.034, -0.469, 0.077, 0.078, -1.338, -2.62, 0.057], [0.024, 0.066, 0.024, -0.119, -2.016, -0.68, -1.434, -2.637, 1.376, 2.154, 0.641], [0.022, -0.047, -0.018, 0.101, 1.77, 1.534, 0.093, 1.046, 1.428, 0.84, -0.99], [0.027, -0.026, -0.009, 0.114, 1.495, -0.523, -1.508, -0.656, -0.419, 2.072, 0.094], [-0.025, -0.066, 0.029, -0.084, 1.913, -0.377, -1.98, 1.974, 0.708, 2.613, 0.1], [0.026, -0.04, 0.04, 0.042, -1.576, -1.819, 1.929, 1.053, 0.734, -0.455, -0.989], [0.03, 0.007, 0.018, -0.008, -1.6, 0.627, -1.164, -0.289, -0.957, 2.142, -0.255], [-0.028, 0.067, -0.02, 0.114, -1.267, -0.548, 2.167, -1.453, 1.056, 1.774, -0.245], [0.019, -0.032, 0.008, -0.098, -1.85, 1.767, 1.675, -1.96, 0.505, 1.108, 0.072], [0.014, 0.007, 0.035, -0.049, 1.068, -0.681, 1.926, -1.168, -1.511, -0.074, 0.491], [-0.029, 0.058, 0.022, 0.047, -2.343, 0.749, 0.983, -0.965, 1.019, 2.61, -0.604], [0.012, 0.043, 0.006, -0.096, 1.691, 0.612, 1.482, 1.536, -0.982, 2.448, 0.679], [-0.027, 0.058, 0.008, -0.043, -1.331, -1.858, -2.112, 0.876, -0.07, -0.96, -0.078], [-0.03, 0.039, -0.011, 0.022, 0.793, 1.368, 2.157, 0.925, -0.172, 1.315, 0.509], [0.027, 0.061, 0.011, -0.004, 1.811, 0.116, 1.72, 0.707, 1.162, 1.695, -0.239], [-0.02, -0.062, -0.035, 0.023, -0.233, 0.459, -0.687, -2.34, -1.026, 2.475, 0.65], [-0.02, -0.063, -0.034, 0.014, -2.278, 1.233, 1.373, 2.453, 1.273, 0.648, -0.883], [0.016, -0.052, -0.012, -0.118, -1.293, -1.765, 0.561, 1.233, 0.865, 2.552, 1.142], [0.017, -0.066, -0.012, 0.046, -0.985, 0.356, 0.67, -2.423, 1.535, 0.534, -0.362], [0.007, 0.008, -0.012, -0.071, 0.64, -0.031, 1.428, 1.711, 0.037, 1.938, -0.46], [0.012, -0.031, -0.035, 0.03, 1.95, 0.974, -0.153, -0.638, 0.154, -2.527, 0.636], [-0.028, -0.023, -0.016, 0.098, 2.352, 0.332, -1.279, 1.577, -0.071, 0.705, -0.131], [-0.007, 0.052, -0.021, 0.071, 0.048, 1.357, 1.827, 2.309, -1.496, 2.101, -0.243], [-0.035, 0.077, -0.051, 0.071, 2.141, -1.931, -1.16, -1.55, -0.967, 1.062, -0.223], [-0.015, 0.085, 0.005, 0.116, 0.613, -0.113, -2.623, 2.308, -0.363, -2.52, -1.289], [-0.034, -0.021, -0.052, -0.14, 0.663, -0.224, -1.278, 1.186, -1.722, 2.711, -0.663], [-0.037, 0.021, 0.037, 0.151, -3.477, 2.066, -2.744, 1.544, 1.92, -1.156, -1.272], [0.033, 0.078, -0.041, -0.086, -2.053, -0.529, 1.508, -3.608, 1.276, -2.959, 0.642], [-0.02, 0.079, 0.008, 0.079, 3.135, -1.271, -2.802, 0.962, 0.436, 2.636, 0.239], [0.035, 0.08, -0.008, 0.079, 1.143, 1.007, -1.826, -3.426, -1.857, 0.981, 0.245], [0.031, 0.062, -0.002, 0.041, 0.795, -0.402, -2.168, -3.981, 1.266, -2.512, -0.708], [0.011, -0.086, -0.044, 0.018, 0.916, -1.071, -0.166, -2.946, -0.892, 0.593, -0.54], [-0.022, 0.069, 0.024, -0.041, 3.026, 0.007, -2.696, 2.36, -0.704, -2.653, 1.423], [0.035, -0.036, -0.036, -0.078, 2.685, -1.518, 2.524, -0.802, 0.761, 0.08, 0.026], [-0.035, -0.085, -0.017, -0.152, 3.139, 0.001, -0.909, 3.717, 1.437, 2.939, -0.077], [-0.022, 0.081, -0.052, 0.093, 0.666, -1.843, 0.457, 2.258, 1.748, 0.76, 1.394], [0.034, 0.082, 0, 0.137, -0.997, 0.702, 1.175, 0.409, -0.169, -0.91, -0.023], [0.032, -0.082, 0.044, 0.11, -1.152, -0.343, 0.945, 1.368, -1.73, 1.515, -0.3], [0.04, 0.089, -0.025, -0.082, 0.384, 1.376, -0.819, -3.764, 0.956, 2.559, -1.498], [0.001, 0.05, 0.042, 0.192, -1.363, -1.708, 0.884, 1.745, 1.935, -3.209, 0.911], [0.052, 0.127, -0.024, 0.183, 1.424, 1.703, 1.568, 3.245, 1.625, -1.638, -0.791], [-0.06, -0.08, 0.072, -0.006, -1.726, -0.136, 2.277, 3.356, -1.626, 0.04, 0.414], [0.066, 0.086, -0.058, 0.072, -2.331, 1.55, 2.922, 0.783, 0.177, 3.247, -0.247], [-0.054, -0.038, 0.068, -0.08, 2.988, -1.525, -2.085, -0.935, 2.102, 1.851, 0.401], [0.01, 0.027, 0.036, 0.224, -3.075, -1.301, -1.226, 0.802, 1.95, -2.984, 0.758], [0.056, 0.1, 0.033, 0.1, -0.94, 0.664, -1.563, 3.89, -2.037, 1.915, -1.295], [-0.018, 0.045, 0.03, 0.24, -1.376, -1.436, -2.922, -2.985, -2.174, -3.356, -1.249]]
## With his mouth open the upper teeth of some hid behind the lip: how far they come down and forward then, in millimetres, and how much the row turns (a thousandth of a metre for every metre from the middle).
const BITE := {0: [4, 0, -70], 2: [3, 0, 70], 3: [3, 0, -70], 5: [0, 8, 0], 7: [0, 8, 0], 8: [0, 8, 0], 13: [0, 8, -70], 16: [3, 0, 0], 18: [0, 8, 0], 19: [3, 0, -70], 24: [6, 3, 70], 26: [3, 0, 70], 27: [0, 3, 0], 28: [6, 0, -70], 29: [0, 8, 0], 32: [6, 3, 70], 33: [6, 0, -70], 34: [6, 0, -70], 36: [0, 3, 60], 37: [6, 0, 70], 41: [6, 0, -70], 42: [4, 0, -70], 43: [9, 0, 70], 44: [6, 0, -70], 45: [3, 0, 70], 46: [3, 0, -70]}
## A corner of a head, moved as his shape asks. The neck stays where the shirt expects it. The same sums as in art/heads.py.
static func _g(at: float, c: float, w: float) -> float: var d := (at - c) / w; return exp(-d * d)
## No face is the same left and right: nose and jaw a little to one side, one brow, one corner of the mouth and one ear a little higher. Up to 2 mm, his own, and the eyes stay where they are.
static func _uneven(p: Vector3, q: PackedFloat64Array, on: float, front: float) -> Vector3:
	var a := sin(q[4] * 7.1 + q[7] * 3.3); var b := sin(q[5] * 9.7 + q[8] * 5.1); var c := sin(q[6] * 6.3 + q[9] * 4.7); var o := Vector3.ZERO; var x := absf(p.x); var s := signf(p.x)
	if p.z > 0.05: o.x = 1.5 * a * _g(p.y, 1.640, 0.018) * _g(x, 0.0, 0.020) * smoothstep(0.095, 0.125, p.z) + 1.9 * b * _g(p.y, 1.580, 0.022) * front; o.y = 1.5 * c * s * _g(p.y, 1.712, 0.010) * _g(x, 0.035, 0.022) * front + 1.3 * a * s * _g(p.y, 1.617, 0.011) * _g(x, 0.026, 0.014) * front
	elif x > 0.064: o.y = 1.8 * b * s * _g(p.y, 1.665, 0.035) * smoothstep(0.064, 0.078, x)
	return o * on * 0.001
static func shape(p: Vector3, q: PackedFloat64Array) -> Vector3:
	var on := smoothstep(1.545, 1.60, p.y); if on <= 0.0: return p
	var front := smoothstep(-0.03, 0.06, p.z); var low := 1.0 - smoothstep(1.60, 1.665, p.y); var n := _g(p.x, 0.0, 0.021) * _g(p.y, 1.643, 0.016) * smoothstep(0.085, 0.115, p.z) if p.z > 0.085 else 0.0
	var s := signf(p.x); var x := absf(p.x); var o := Vector3.ZERO
	if p.z < 0.06: # behind the cheeks only his ears
		if x > 0.066: o.x = s * q[9] * _g(p.y, 1.665, 0.03) * smoothstep(0.066, 0.082, x) * _g(p.z, -0.005, 0.035)
		if p.z > -0.03: var b := _g(p.y, 1.655, 0.018) * front; o.z = q[6] * _g(x, 0.055, 0.022) * b + q[7] * _g(x, 0.0, 0.03) * _g(p.y, 1.583, 0.016) * front; o.x += s * q[6] * 0.7 * _g(x, 0.06, 0.02) * b
	elif p.y < 1.76 and p.y > 1.54:
		var tip: float = _g(x, 0.0, 0.016) * smoothstep(0.10, 0.125, p.z); var bone: float = _g(p.y, 1.655, 0.018) * front
		o.z = q[4] * tip * _g(p.y, 1.645, 0.016) + q[6] * _g(x, 0.055, 0.022) * bone + q[7] * _g(x, 0.0, 0.03) * _g(p.y, 1.583, 0.016) * front + q[8] * _g(p.y, 1.708, 0.014) * smoothstep(0.06, 0.10, p.z) + q[10] * _g(x, 0.0, 0.024) * _g(p.y, 1.617, 0.012) * smoothstep(0.08, 0.11, p.z)
		o.y = -q[5] * tip * _g(p.y, 1.638, 0.012); o.x = s * (q[6] * 0.7 * _g(x, 0.06, 0.02) * bone + q[9] * _g(p.y, 1.665, 0.03) * smoothstep(0.066, 0.082, x) * _g(p.z, -0.005, 0.035))
	return o * 0.001 + _uneven(p, q, on, front) + Vector3(p.x * (1.0 + on * (q[0] + q[1] * low * (0.35 + 0.65 * front) + q[3] * n * 1.6)), p.y - on * q[2] * front * maxf(1.668 - p.y, 0.0) + on * q[2] * 0.3 * maxf(p.y - 1.70, 0.0), p.z + on * front * low * q[1] * 0.02 - n * q[3] * 0.008)
## The skin of each face beside the arms of the kit's picture (art/skin.py measures it: the two lightest of neck, cheeks, under the eyes and forehead, so that no beard counts).
const TONES := [Vector3(0.213, 0.211, 0.19), Vector3(0.329, 0.299, 0.253), Vector3(0.681, 0.662, 0.531), Vector3(1.139, 1.31, 1.307), Vector3(0.741, 0.671, 0.504), Vector3(0.403, 0.361, 0.312), Vector3(0.466, 0.443, 0.341), Vector3(0.972, 0.978, 1.083), Vector3(1.097, 1.279, 1.159), Vector3(0.496, 0.482, 0.423), Vector3(1.004, 0.978, 0.803), Vector3(0.547, 0.579, 0.491), Vector3(0.912, 0.801, 0.709), Vector3(1.044, 1.128, 1.065), Vector3(1.25, 1.348, 1.285), Vector3(1.117, 1.116, 0.822), Vector3(0.244, 0.236, 0.213), Vector3(0.97, 0.946, 0.851), Vector3(0.943, 0.968, 0.941), Vector3(0.902, 1.024, 0.924), Vector3(1.191, 1.226, 1.217), Vector3(1.026, 1.177, 1.133), Vector3(0.895, 1.016, 1.012), Vector3(1.03, 1.098, 1.067), Vector3(0.848, 0.754, 0.693), Vector3(1.058, 0.979, 0.924), Vector3(0.547, 0.443, 0.323), Vector3(0.969, 0.878, 0.747), Vector3(0.199, 0.152, 0.123), Vector3(1.081, 1.027, 0.993), Vector3(0.506, 0.456, 0.335), Vector3(0.827, 0.836, 0.782), Vector3(0.53, 0.496, 0.329), Vector3(0.698, 0.685, 0.481), Vector3(0.213, 0.151, 0.116), Vector3(0.823, 0.831, 0.61), Vector3(0.538, 0.504, 0.385), Vector3(0.215, 0.187, 0.152), Vector3(0.326, 0.301, 0.252), Vector3(0.867, 0.957, 0.951)]
const BROWN := [0, 1, 2, 4, 5, 6, 9, 11, 15, 16, 26, 28, 30, 31, 32, 33, 34, 35, 36, 37, 38] ## brown eyes
## lean, standard, strong, compact, tall: how wide chest (across, deep), waist, thighs, calves, arms are
const BUILDS := [[0.97, 0.96, 0.95, 0.96, 0.97, 0.94, 0.975], [1.02, 1.01, 0.99, 1.03, 1.02, 1.03, 1.0], [1.08, 1.07, 1.04, 1.09, 1.06, 1.12, 1.035], [1.05, 1.05, 1.04, 1.09, 1.08, 1.07, 0.955], [1.02, 1.00, 0.97, 1.01, 1.00, 1.01, 1.02]] # frame only: the muscles are sculpted (athlete.glb), not scaled
## And how he is shaped beyond that, in millimetres: shoulders, chest, belly, seat, thighs in front, calves, upper arms, forearms, neck. `own` gives each man of a build something of his own.
const FORM := [[-3, -4, -4, -3, -3, 0, -3, -1, -3], [2, 3, 0, 2, 3, 3, 2, 1, 0], [13, 14, 6, 9, 11, 7, 10, 5, 8], [6, 8, 15, 10, 13, 11, 6, 4, 6], [4, 2, -3, 1, 3, 4, 1, 1, -1]]
static func form(l: int) -> Array:
	var o := []; for i in 9: o.append((FORM[build(l)][i] + (fposmod(sin(l * 12.9898 + i * 78.233) * 43758.5453, 1.0) - 0.5) * [6, 7, 9, 6, 6, 6, 5, 3, 4][i]) * 0.001)
	return o
## One corner of head or kit as he is built, standing as he was modelled, arms half out. By its place alone, so that two sides of a seam go together.
const ALONG := Vector3(0.681, -0.732, 0.0)
static func grown(p: Vector3, f: PackedFloat64Array) -> Vector3:
	var s := 1.0 if p.x >= 0.0 else -1.0; var q := Vector3(absf(p.x), p.y, p.z)
	var a := q - Vector3(0.185, 1.43, -0.02); var t := a.dot(ALONG); var off := a - ALONG * t; var arm := smoothstep(-0.03, 0.04, t) * smoothstep(0.15, 0.10, off.length()) * smoothstep(0.17, 0.21, q.x + 0.25 * t) # on his arm
	var move := Vector3.ZERO
	if arm > 0.0 and t < 0.56: move += off.normalized() * arm * (f[0] * _g(t, 0.04, 0.07) + f[6] * _g(t, 0.17, 0.08) + f[7] * _g(t, 0.36, 0.07))
	var trunk := 1.0 - arm
	if trunk > 0.0 and q.x < 0.30:
		var front := smoothstep(0.0, 0.08, q.z); var back := smoothstep(0.0, -0.07, q.z)
		if q.y > 0.80: move += trunk * Vector3(0, 0, front * (f[1] * _g(q.y, 1.33, 0.08) * _g(q.x, 0.08, 0.08) + f[2] * _g(q.y, 1.07, 0.11) * _g(q.x, 0.0, 0.13)))
		if q.y > 0.80: move.x += trunk * (f[1] * 0.45 * _g(q.y, 1.32, 0.10) + f[2] * 0.6 * _g(q.y, 1.06, 0.09)) * smoothstep(0.06, 0.14, q.x)
		move.z -= trunk * back * f[3] * _g(q.y, 0.93, 0.08) * _g(q.x, 0.08, 0.07)
		if q.y < 0.95:
			var leg := Vector2(q.x - 0.10, q.z - 0.01); var out := leg / maxf(leg.length(), 0.02); var th: float = f[4] * _g(q.y, 0.68, 0.11) * (0.55 + 0.45 * front); var ca: float = f[5] * _g(q.y, 0.34, 0.07) * (0.35 + 0.65 * back); move.x += out.x * (th + ca); move.z += out.y * (th + ca)
		if q.y > 1.44: var neck := Vector2(q.x, q.z + 0.015); var r := neck.length(); if r < 0.13: var k: float = f[8] * smoothstep(1.45, 1.50, q.y) * smoothstep(1.60, 1.54, q.y) * smoothstep(0.13, 0.08, r); neck /= maxf(r, 0.02); move.x += neck.x * k; move.z += neck.y * k
	return Vector3((q.x + move.x) * s, q.y + move.y, q.z + move.z)
const KILOS := [69.0, 76.0, 88.0, 75.0, 84.0] ## what each build weighs
static var _raw := {}
static var _made := {}
static var _skin: Skin
static var _skins := {}

static func _read() -> void:
	if not _raw.is_empty(): return
	var g: Node = (load("res://assets/men/men.glb") as PackedScene).instantiate()
	for m: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false): _raw[String(m.name)] = m.mesh; _skin = m.skin
	g.free(); g = (load("res://assets/men/athlete.glb") as PackedScene).instantiate() # the same bodies, rounded and with muscles (art/athlete.py)
	for m: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false): _raw[String(m.name)] = m.mesh; if _same(m.mesh, m.skin) != m.mesh: push_error("athlete.glb: other bones than men.glb")
	for n: String in _raw.keys():
		if (n.begins_with("Body_") or n.begins_with("Keeper_")) and _raw[n].get_blend_shape_count() > 0: _shapes[n] = _raw[n].surface_get_blend_shape_arrays(0) # opened once, here: it takes longer than the rest of making a man
	g.free(); g = (load("res://assets/men/more.glb") as PackedScene).instantiate()
	for m: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false): _raw[String(m.name)] = _same(m.mesh, m.skin)
	g.free(); g = (load("res://assets/men/wear.glb") as PackedScene).instantiate()
	for m: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false): _raw[String(m.name)] = _same(m.mesh, m.skin)
	g.free()

## The clothes come with a skeleton of their own, whose bones may be numbered in another order.
static func _same(m: Mesh, from: Skin) -> Mesh:
	var to := {}; for i in _skin.get_bind_count(): to[String(_skin.get_bind_name(i))] = i
	var map := []; for i in from.get_bind_count(): map.append(to[String(from.get_bind_name(i))])
	if map == range(map.size()): return m
	var a := m.surface_get_arrays(0); var b: PackedInt32Array = a[Mesh.ARRAY_BONES]; for i in b.size(): b[i] = map[b[i]]
	a[Mesh.ARRAY_BONES] = b; var o := ArrayMesh.new(); o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return o

static func layer(k: int) -> int: return posmod(k, 24) if k < 22 else k if k > 23 and k < MANY else 23
static func build(k: int) -> int: return [1, 0, 2, 4, 3, 1, 0, 2, 1, 4, 3][posmod(k * 3 + k / 11, 11)]

## Head and kit in one mesh. n: 0 all there is, 1 half, 2 for a distance.
## wear: -1 in his kit, 0 to 2 in the clothes of the street (assets/men/wear.glb).
const WEAR := ["m019", "m022", "m027"]
static func body(k: int, n: int, keeps := false, wear := -1) -> Mesh:
	_read(); var l := layer(k); var key := l * 4 + n + (1000 if keeps else 0) + 2000 * (wear + 1); if _made.has(key): return _made[key]
	var a: Array = _raw["Wear_%s_%d" % [WEAR[wear], n] if wear >= 0 else ("Keeper_%d" if keeps else "Body_%d") % n].surface_get_arrays(0); var h: Array = _raw["Head_%s_%d" % [HEADS[of(l)], n]].surface_get_arrays(0); _bend(h, l); var o := []; o.resize(Mesh.ARRAY_MAX); var many: int = a[Mesh.ARRAY_VERTEX].size(); var more: int = h[Mesh.ARRAY_VERTEX].size()
	if wear < 0: _trained(a, ("Keeper_%d" if keeps else "Body_%d") % n, PROFILE[build(l)])
	for i in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]: var q = a[i].duplicate(); q.append_array(h[i]); o[i] = q
	var v_: PackedVector3Array = o[Mesh.ARRAY_VERTEX]; var f_ := PackedFloat64Array(form(l)); v_ = _each(v_, func(p: Vector3) -> Vector3: return grown(p, f_) if p.y < 1.62 else p); o[Mesh.ARRAY_VERTEX] = v_
	var u: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2].duplicate(); u.resize(many + more); o[Mesh.ARRAY_TEX_UV2] = u; var c: PackedColorArray = a[Mesh.ARRAY_COLOR].duplicate(); c.append_array(h[Mesh.ARRAY_COLOR])
	o[Mesh.ARRAY_COLOR] = c; var t: PackedInt32Array = h[Mesh.ARRAY_INDEX].duplicate(); for i in t.size(): t[i] += many
	var x: PackedInt32Array = a[Mesh.ARRAY_INDEX].duplicate(); x.append_array(t); o[Mesh.ARRAY_INDEX] = x; var f := 0
	var name_ := "Head_%s_%d" % [HEADS[of(l)], n]; var can := _faces(of(l) > 23)
	if n < 2 and can.heads.has(name_) and can.many[name_] == more: # what his face can do
		for q in 4:
			var c_ := PackedByteArray(); c_.resize(many * 4); c_.append_array((can.data as PackedByteArray).slice(can.heads[name_] + q * more * 4, can.heads[name_] + (q + 1) * more * 4))
			if q == 1 and BITE.has(l): _bite(c_, h[Mesh.ARRAY_VERTEX], h[Mesh.ARRAY_TEX_UV], BITE[l], many, can.step)
			o[Mesh.ARRAY_CUSTOM0 + q] = c_; f |= Mesh.ARRAY_CUSTOM_RGBA8_SNORM << (Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT + q * Mesh.ARRAY_FORMAT_CUSTOM_BITS)
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o, [], {}, f); _made[key] = m; return m
static func _bite(c: PackedByteArray, v: PackedVector3Array, u: PackedVector2Array, b: Array, from: int, step: float) -> void:
	for i in v.size():
		if u[i].x < 0.060 or u[i].x > 0.0967 or u[i].y < 0.812 or u[i].y > 0.924: continue
		var at := (from + i) * 4; c.encode_s8(at + 1, clampi(c.decode_s8(at + 1) + roundi((v[i].x * b[2] - b[0]) * 0.001 / step), -127, 127)); c.encode_s8(at + 2, clampi(c.decode_s8(at + 2) + roundi(b[1] * 0.001 / step), -127, 127))
## The same sum for every corner, shared out over the cores of the phone: a man is made while the match loads.
## All numbers in it have to be typed: how an untyped sum is done is settled when it first runs, and two threads at that together crash (tools/race.gd).
static func _each(v: PackedVector3Array, what: Callable) -> PackedVector3Array:
	var n := v.size(); if n < 400:
		for i in n: v[i] = what.call(v[i])
		return v
	var w := 4; var got := []; got.resize(w)
	var job := func(k: int) -> void:
		var p: PackedVector3Array = v.slice(n * k / w, n * (k + 1) / w); for i in p.size(): p[i] = what.call(p[i])
		got[k] = p
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(job, w, w, true)); var o := PackedVector3Array(); for p in got: o.append_array(p)
	return o
## Which of the sculpted bodies of athlete.glb a build has; -1 is the standard one, the mesh itself. They are shapes of their own, muscle by muscle, not the same man made wider.
const PROFILE := [0, -1, 1, 2, 3]
static var _shapes := {}
static func _trained(a: Array, what: String, s: int) -> void:
	if s < 0 or not _shapes.has(what): return
	var b: Array = _shapes[what][s]; a[Mesh.ARRAY_VERTEX] = b[Mesh.ARRAY_VERTEX]; a[Mesh.ARRAY_NORMAL] = b[Mesh.ARRAY_NORMAL]
static func _bend(a: Array, l: int) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var q := PackedFloat64Array(LOOK[l]); a[Mesh.ARRAY_VERTEX] = _each(v, func(p: Vector3) -> Vector3: return shape(p, q))
static var _face := [{}, {}]
## assets/men/faces.bin (more.bin for the last sixteen), made by art/faces.py: for every corner of every head, where four faces would put it.
static func _faces(late := false) -> Dictionary:
	var d: Dictionary = _face[int(late)]; if not d.is_empty(): return d
	var b := FileAccess.get_file_as_bytes("res://assets/men/more.bin" if late else "res://assets/men/faces.bin"); var n := b.decode_u32(0); d = JSON.parse_string(b.slice(4, 4 + n).get_string_from_utf8()); d.many = d.heads.duplicate(); var at := 4 + n; var names: Array = d.heads.keys(); names.sort()
	for k in names: var w := int(d.many[k]); d.many[k] = w; d.heads[k] = at; at += w * 16
	d.data = b; _face[int(late)] = d; return d

## What throws his shadow: the same man in a few hundred corners, each on the bone that carries most of it. Flat on the grass nobody can tell.
## COLOR.g: what it is of him, for his likeness on a wet court. four: he is in it four times, COLOR.r 0, 0.25, 0.5, 0.75, a shadow for every lamp.
static func outline(k: int, keeps := false, wear := -1, four := false) -> Mesh:
	var key := layer(k) * 4 + 3 + (1000 if keeps else 0) + 2000 * (wear + 1) + (20000 if four else 0); if _made.has(key): return _made[key]
	var a: Array = body(k, 2, keeps, wear).surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var b: PackedInt32Array = a[Mesh.ARRAY_BONES]; var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]; var per := b.size() / v.size(); var ids := {}; var to := PackedInt32Array(); var sum := PackedVector3Array(); var n := PackedInt32Array(); var on := PackedInt32Array(); var wide := 0.0
	for p in v: wide = maxf(wide, absf(p.y))
	var cell := wide / 1.8 * 0.05
	for i in v.size():
		var top := 0; for j in per: if w[i * per + j] > w[i * per + top]: top = j
		var bone := b[i * per + top]; var id := [bone, Vector3i((v[i] / cell).round())]
		if not ids.has(id): ids[id] = sum.size(); sum.append(Vector3.ZERO); n.append(0); on.append(i)
		var q: int = ids[id]; to.append(q); sum[q] += v[i]; n[q] += 1
	var o := []; o.resize(Mesh.ARRAY_MAX); var bo := PackedInt32Array(); var we := PackedFloat32Array(); for q in sum.size(): sum[q] /= n[q]; bo.append_array(b.slice(on[q] * per, (on[q] + 1) * per)); we.append_array(w.slice(on[q] * per, (on[q] + 1) * per))
	var x := PackedInt32Array(); var old: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var seen := {}
	for i in range(0, old.size(), 3):
		var t := [to[old[i]], to[old[i + 1]], to[old[i + 2]]]; if t[0] == t[1] or t[1] == t[2] or t[0] == t[2]: continue
		var s := t.duplicate(); s.sort(); if seen.has(s): continue
		seen[s] = true; for q in t: x.append(q)
	var zone: PackedColorArray = a[Mesh.ARRAY_COLOR]; var c_ := PackedColorArray(); for r in (4 if four else 1): for q in on: c_.append(Color(r * 0.25 if four else 1.0, zone[q].r, 0))
	if four:
		var p1 := sum.duplicate(); var b1 := bo.duplicate(); var w1 := we.duplicate(); var x1 := x.duplicate()
		for r in range(1, 4):
			sum.append_array(p1); bo.append_array(b1); we.append_array(w1)
			for q in x1: x.append(q + r * p1.size())
	o[Mesh.ARRAY_VERTEX] = sum; o[Mesh.ARRAY_COLOR] = c_; o[Mesh.ARRAY_BONES] = bo; o[Mesh.ARRAY_WEIGHTS] = we; o[Mesh.ARRAY_INDEX] = x; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0); _made[key] = m; return m

## Whose hair he wears, if it is made of locks.
const WIG := {29: 18, 31: 6, 32: 8, 35: 10, 38: 4}
static func hair(k: int) -> Mesh: # it goes with the shape of his head
	_read(); var l := layer(k); var of_: String = "Hair_" + HEADS[_wig(k)]; if not _raw.has(of_): return null
	if _made.has(30000 + l): return _made[30000 + l]
	var a: Array = (_raw[of_] as Mesh).surface_get_arrays(0); _bend(a, l); var per: int = a[Mesh.ARRAY_BONES].size() / a[Mesh.ARRAY_VERTEX].size(); var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0); _made[30000 + l] = m; return m
static func _wig(k: int) -> int: var l := layer(k); return KIN[l][1] if KIN.has(l) and KIN[l][1] >= 0 else WIG.get(of(l), of(l))
## Short hair: how long in millimetres, and whether it curls. The scalp of his head six times over, drawn by locks.gdshader, for a man who is seen from near.
const DYE := [Color(0.056, 0.037, 0.026), Color(0.062, 0.031, 0.015), Color(0.124, 0.085, 0.059), Color(0.618, 0.469, 0.328), Color(0.023, 0.017, 0.011), Color(0.067, 0.034, 0.021), Color(0.096, 0.066, 0.049), Color(0.145, 0.081, 0.056), Color(0.061, 0.051, 0.039), Color(0.039, 0.023, 0.013), Color(0.090, 0.050, 0.029), Color(0.155, 0.095, 0.055), Color(0.074, 0.060, 0.042), Color(0.162, 0.101, 0.064), Color(0.237, 0.170, 0.111), Color(0.051, 0.027, 0.009), Color(0.042, 0.021, 0.012), Color(0.169, 0.111, 0.074), Color(0.114, 0.071, 0.047), Color(0.127, 0.113, 0.099), Color(0.087, 0.068, 0.054), Color(0.090, 0.063, 0.045), Color(0.117, 0.067, 0.038), Color(0.030, 0.021, 0.013), Color(0.060, 0.040, 0.030), Color(0.194, 0.120, 0.078), Color(0.007, 0.005, 0.003), Color(0.044, 0.020, 0.008), Color(0.062, 0.038, 0.025), Color(0.115, 0.071, 0.048), Color(0.037, 0.017, 0.005), Color(0.125, 0.110, 0.089), Color(0.044, 0.036, 0.028), Color(0.059, 0.042, 0.028), Color(0.062, 0.038, 0.023), Color(0.082, 0.047, 0.024), Color(0.060, 0.040, 0.030), Color(0.060, 0.040, 0.030), Color(0.021, 0.014, 0.010), Color(0.163, 0.098, 0.057)] ## the colour of his hair
const SHORT := {0: [7, 1], 1: [5, 0], 2: [3, 0], 23: [0, 0], 24: [0, 0], 26: [0, 0], 27: [0, 0], 28: [5, 1], 31: [0, 0], 33: [8, 1], 34: [5, 1], 36: [0, 0], 37: [0, 0], 39: [3, 0], 40: [5, 1], 41: [3, 1], 42: [10, 1], 43: [3, 1], 44: [9, 1], 45: [0, 0], 46: [5, 1], 47: [5, 0]}
static func fur(k: int) -> Mesh:
	_read(); var l := layer(k); var key := 10000 + l; if _made.has(key): return _made[key]
	if SHORT.get(l, [5, 0])[0] == 0: return null
	var a: Array = _raw["Head_%s_0" % HEADS[of(l)]].surface_get_arrays(0); _bend(a, l); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var x: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var on := PackedByteArray(); on.resize(v.size()); var ids := PackedInt32Array(); ids.resize(v.size()); ids.fill(-1); var take := PackedInt32Array(); var tri := PackedInt32Array()
	for i in v.size(): var p := v[i]; on[i] = int(p.y + maxf(0.0, 0.05 - p.z) * 0.6 > 1.700 or p.z < 0.01 and p.y > 1.60)
	for i in range(0, x.size(), 3):
		if on[x[i]] + on[x[i + 1]] + on[x[i + 2]] == 0: continue
		for j in 3: var q := x[i + j]; if ids[q] < 0: ids[q] = take.size(); take.append(q)
		for j in 3: tri.append(ids[x[i + j]])
	var per: int = a[Mesh.ARRAY_BONES].size() / v.size(); var o := []; o.resize(Mesh.ARRAY_MAX); var p_ := PackedVector3Array(); var n_ := PackedVector3Array(); var u_ := PackedVector2Array(); var c_ := PackedColorArray(); var b_ := PackedInt32Array(); var w_ := PackedFloat32Array(); var t_ := PackedInt32Array(); const MANY := 6
	for s in MANY:
		for q in take:
			p_.append(v[q]); n_.append(a[Mesh.ARRAY_NORMAL][q]); u_.append(a[Mesh.ARRAY_TEX_UV][q]); c_.append(Color(0, 0, 0, (s + 1.0) / MANY)); for j in per: b_.append(a[Mesh.ARRAY_BONES][q * per + j]); w_.append(a[Mesh.ARRAY_WEIGHTS][q * per + j])
		for q in tri: t_.append(q + s * take.size())
	o[Mesh.ARRAY_VERTEX] = p_; o[Mesh.ARRAY_NORMAL] = n_; o[Mesh.ARRAY_TEX_UV] = u_; o[Mesh.ARRAY_COLOR] = c_; o[Mesh.ARRAY_BONES] = b_; o[Mesh.ARRAY_WEIGHTS] = w_; o[Mesh.ARRAY_INDEX] = t_
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0); _made[key] = m; return m
static func down(k: int) -> ShaderMaterial:
	var l := layer(k); var m := ShaderMaterial.new(); m.shader = load("res://assets/men/locks.gdshader"); var q := _pictures(of(l)); m.set_shader_parameter("heads", q[0]); m.set_shader_parameter("heads_relief", q[1]); m.set_shader_parameter("head", float(q[2])); var s: Array = SHORT.get(l, [5, 0]); m.set_shader_parameter("long_", s[0] * 0.001); m.set_shader_parameter("curl", float(s[1])); m.set_shader_parameter("dye", DYE[of(l)]); return m
## The photograph of his head, its relief, and which of the sheet it is.
static func _pictures(l: int) -> Array: return [Pic.of("res://assets/men/heads_color.jpg"), Pic.of("res://assets/men/heads_normal.jpg"), l] if l < 24 else [Pic.of("res://assets/men/more_color.jpg"), Pic.of("res://assets/men/more_normal.jpg"), l - 24]

## His build: every bone carries its part of the body a little wider or slimmer. It costs nothing while he moves.
static func skin(kind: int) -> Skin:
	_read(); if _skins.has(kind): return _skins[kind]
	var b: Array = BUILDS[kind]; var s := Skin.new()
	for i in _skin.get_bind_count():
		var n := String(_skin.get_bind_name(i)).trim_prefix("Bip01 ").trim_prefix("L ").trim_prefix("R "); var g := _skin.get_bind_pose(i); var w := Vector3.ONE
		match n: # along the bone, deep, across
			"Head": w = Vector3.ONE * 0.945
			"Spine2", "ShoulderHalf": w = Vector3(1, b[1], b[0])
			"Spine1": w = Vector3(1, lerpf(b[1], b[2], 0.4), lerpf(b[0], b[2], 0.4))
			"Spine", "Pelvis": w = Vector3(1, b[2], b[2])
			"Thigh", "HipHalf": w = Vector3(1, b[3], b[3])
			"KneeHalf": w = Vector3(1, sqrt(b[3] * b[4]), sqrt(b[3] * b[4]))
			"Calf": w = Vector3(1, b[4], b[4])
			"UpperArm", "UpTwist", "ElbowHalf", "Forearm", "ForeTwist": var q: float = b[5] if n.begins_with("Up") else sqrt(b[5]); w = Vector3(1, q, q)
			"Clavicle": w = Vector3(1, sqrt(b[1]), sqrt(b[1]))
		s.add_named_bind(_skin.get_bind_name(i), Transform3D(Basis.from_scale(w)) * g)
	_skins[kind] = s; return s

static func coat(who: Dictionary, k: int, number: int) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://assets/men/man.gdshader"); var l := layer(k)
	var deep: float = KIN[l][2] if KIN.has(l) else 1.0; l = of(l); var his := _pictures(l); m.set_shader_parameter("deep", Vector3(deep, deep * lerpf(1.0, deep, 0.12), deep * lerpf(1.0, deep, 0.22))); m.set_shader_parameter("heads", his[0]); m.set_shader_parameter("heads_relief", his[1]); for q in [["kit", "athlete_color.png"], ["kit_relief", "athlete_relief.png"], ["weave", "weave.png"], ["badge", "print.png"]]: m.set_shader_parameter(q[0], Pic.of("res://assets/men/" + q[1]))
	m.set_shader_parameter("digits", Pic.of("res://assets/men/digits.png")); m.set_shader_parameter("head", float(his[2])); m.set_shader_parameter("number", number); m.set_shader_parameter("brown", 1.0 if l in BROWN else 0.0); m.set_shader_parameter("pores", Pic.of("res://assets/men/pores.png")); m.set_shader_parameter("step_", _faces(l > 23).step); m.set_shader_parameter("tone", (TONES[l] as Vector3) * Vector3(deep, deep * lerpf(1.0, deep, 0.12), deep * lerpf(1.0, deep, 0.22)))
	for q in ["shirt", "shorts", "socks", "boots"]: m.set_shader_parameter(q, who[q])
	for q in ["gloves", "palms", "strap"]: if who.has(q): m.set_shader_parameter(q, who[q])
	m.set_shader_parameter("second", who.get("second", who.shirt)); m.set_shader_parameter("trim", who.get("trim", who.get("print", Color(0.8, 0.8, 0.78)))); m.set_shader_parameter("print", who.get("print", Color(0.85, 0.85, 0.83))); m.set_shader_parameter("design", who.get("design", 0)); m.set_shader_parameter("worn", who.get("worn", 1.0)); return m
static func lock(k: int) -> ShaderMaterial:
	var out := []; for n in ["hair", "hair_soft"]: var m := ShaderMaterial.new(); m.shader = load("res://assets/men/%s.gdshader" % n); m.set_shader_parameter("locks", Pic.of("res://assets/men/heads_hair.png")); m.set_shader_parameter("head", float(_wig(k))); out.append(m)
	out[0].next_pass = out[1]; return out[0]
