extends RefCounted
## Hand-keyed football actions the recordings do not cover: tackles, headers, throw-ins, stumbles and goalkeeping.
## A pose gives the hips (position, rotation), chest and head rotation, and a direction for every limb bone.
## Limb directions are in the hips' frame (legs) and the chest's frame (arms). x is the player's left, y up, z forward.
## Keys: h hips x,y,z in metres | r hips pitch,yaw,roll | c chest | n head | tl sl tr sr legs | al fl ar fr arms | flat 1 = soles level | w weight over the running motion
const BASE := {h = Vector3(0, 0.895, 0), r = Vector3.ZERO, c = Vector3.ZERO, n = Vector3.ZERO, tl = Vector3(.08, -1, .02), sl = Vector3(.02, -1, -.06), tr = Vector3(-.08, -1, .02), sr = Vector3(-.02, -1, -.06), al = Vector3(.35, -1, .05), fl = Vector3(.15, -.9, .5), ar = Vector3(-.35, -1, .05), fr = Vector3(-.15, -.9, .5), flat = 1.0, w = 1.0}
## Each move: [seconds, pose] in order. `ground` false lets the feet leave the grass.
const CLIPS := {
	poke = [[0.0, {w = 0.0}],
		[0.16, {h = Vector3(0, .80, .05), r = Vector3(.12, 0, 0), c = Vector3(.10, .15, 0), tr = Vector3(-.10, -.75, .65), sr = Vector3(0, -1, -.35), tl = Vector3(.12, -1, -.15), sl = Vector3(0, -.85, -.55), al = Vector3(.85, -.6, .35), fl = Vector3(.5, -.3, .8), ar = Vector3(-.8, -.65, -.4), fr = Vector3(-.5, -.7, .3), flat = .4}],
		[0.27, {h = Vector3(0, .70, .12), r = Vector3(-.05, -.12, 0), c = Vector3(.22, .25, 0), tr = Vector3(-.08, -.62, .80), sr = Vector3(.10, -.72, .68), tl = Vector3(.18, -.92, .10), sl = Vector3(.05, -.62, -.78), al = Vector3(.9, -.35, .35), fl = Vector3(.6, -.1, .8), ar = Vector3(-.85, -.5, -.45), fr = Vector3(-.6, -.6, .3), flat = .5}],
		[0.42, {h = Vector3(0, .74, .08), r = Vector3(.10, 0, 0), c = Vector3(.15, .1, 0), tr = Vector3(-.08, -.8, .6), sr = Vector3(0, -1, 0), tl = Vector3(.15, -1, -.1), sl = Vector3(0, -.8, -.6), al = Vector3(.7, -.8, .1), fl = Vector3(.3, -.6, .8), ar = Vector3(-.7, -.8, -.2), fr = Vector3(-.3, -.7, .6)}],
		[0.62, {w = 0.0}]],
	slide = [[0.0, {w = 0.0}],
		[0.15, {h = Vector3(0, .62, 0), r = Vector3(-.25, 0, .15), c = Vector3(.25, 0, 0), tr = Vector3(-.1, -.5, .9), sr = Vector3(0, -.7, .5), tl = Vector3(.25, -.8, .5), sl = Vector3(-.1, -.4, -.9), al = Vector3(.9, -.5, -.1), fl = Vector3(.6, -.5, .6), ar = Vector3(-.9, -.3, -.3), fr = Vector3(-.6, -.2, .7), flat = .1}],
		[0.32, {h = Vector3(0, .17, 0), r = Vector3(-.72, 0, .28), c = Vector3(.30, 0, -.1), n = Vector3(.35, 0, 0), tr = Vector3(-.1, -.62, .78), sr = Vector3(0, -.60, .80), tl = Vector3(.55, -.35, .80), sl = Vector3(-.75, -.45, -.55), al = Vector3(.8, -.75, -.55), fl = Vector3(.3, -.9, -.2), ar = Vector3(-.95, .1, .1), fr = Vector3(-.5, .4, .8), flat = 0.0}],
		[0.85, {h = Vector3(0, .15, 0), r = Vector3(-.62, 0, .30), c = Vector3(.32, 0, -.1), n = Vector3(.35, 0, 0), tr = Vector3(-.1, -.62, .78), sr = Vector3(0, -.66, .74), tl = Vector3(.55, -.35, .80), sl = Vector3(-.75, -.45, -.55), al = Vector3(.8, -.75, -.55), fl = Vector3(.3, -.9, -.2), ar = Vector3(-.95, -.2, .2), fr = Vector3(-.5, .1, .9), flat = 0.0}],
		[1.10, {h = Vector3(0, .46, 0), r = Vector3(.25, 0, .10), c = Vector3(.30, 0, 0), tr = Vector3(-.12, -.25, .95), sr = Vector3(0, -1, -.25), tl = Vector3(.15, -1, 0), sl = Vector3(0, -.15, -1), al = Vector3(.5, -1, .2), fl = Vector3(.1, -1, .3), ar = Vector3(-.4, -.7, .6), fr = Vector3(.2, -.7, .7), flat = .6}],
		[1.42, {w = 0.0}]],
	stumble = [[0.0, {w = 0.0}],
		[0.14, {h = Vector3(0, .82, .05), r = Vector3(.32, .1, .08), c = Vector3(.20, -.2, 0), n = Vector3(-.25, 0, 0), tr = Vector3(-.1, -.8, .6), sr = Vector3(0, -.8, -.6), tl = Vector3(.1, -1, -.35), sl = Vector3(0, -.6, -.8), al = Vector3(.95, -.1, .5), fl = Vector3(.6, .1, .8), ar = Vector3(-.95, -.3, -.1), fr = Vector3(-.6, -.2, .7), flat = .3}],
		[0.34, {h = Vector3(0, .80, .05), r = Vector3(.36, -.1, -.06), c = Vector3(.15, .2, 0), n = Vector3(-.3, 0, 0), tl = Vector3(.1, -.75, .7), sl = Vector3(0, -.9, -.45), tr = Vector3(-.1, -1, -.3), sr = Vector3(0, -.7, -.7), al = Vector3(.9, -.4, .1), fl = Vector3(.5, -.3, .8), ar = Vector3(-.9, -.1, .5), fr = Vector3(-.5, .1, .8), flat = .3}],
		[0.62, {w = 0.0}]],
	fall = [[0.0, {w = 0.0}],
		[0.20, {h = Vector3(0, .62, .1), r = Vector3(.75, .1, .1), c = Vector3(.1, 0, 0), n = Vector3(-.4, 0, 0), tr = Vector3(-.1, -.9, -.2), sr = Vector3(0, -.6, -.8), tl = Vector3(.1, -.8, .3), sl = Vector3(0, -.6, -.8), al = Vector3(.5, -.3, .9), fl = Vector3(.2, 0, 1), ar = Vector3(-.5, -.3, .9), fr = Vector3(-.2, 0, 1), flat = 0.0}],
		[0.42, {h = Vector3(0, .17, .2), r = Vector3(1.42, .15, .2), c = Vector3(-.12, 0, 0), n = Vector3(-.5, .3, 0), tr = Vector3(-.15, -1, 0), sr = Vector3(0, -.9, -.45), tl = Vector3(.25, -.9, .25), sl = Vector3(0, -.8, -.6), al = Vector3(.8, .35, .35), fl = Vector3(-.2, .9, .3), ar = Vector3(-.8, .35, .35), fr = Vector3(.2, .9, .3), flat = 0.0}],
		[1.05, {h = Vector3(0, .17, .2), r = Vector3(1.42, .15, .2), c = Vector3(-.15, 0, 0), n = Vector3(-.5, .3, 0), tr = Vector3(-.15, -1, 0), sr = Vector3(0, -.9, -.45), tl = Vector3(.25, -.9, .25), sl = Vector3(0, -.8, -.6), al = Vector3(.8, .35, .35), fl = Vector3(-.2, .9, .3), ar = Vector3(-.8, .35, .35), fr = Vector3(.2, .9, .3), flat = 0.0}],
		[1.45, {h = Vector3(0, .48, 0), r = Vector3(.45, 0, 0), c = Vector3(.25, 0, 0), tr = Vector3(-.12, -.25, .95), sr = Vector3(0, -1, -.25), tl = Vector3(.15, -1, 0), sl = Vector3(0, -.15, -1), al = Vector3(.4, -1, .3), fl = Vector3(.1, -1, .3), ar = Vector3(-.4, -.7, .6), fr = Vector3(.2, -.7, .7), flat = .6}],
		[1.85, {w = 0.0}]],
	header = [[0.0, {w = 0.0}],
		[0.13, {h = Vector3(0, .74, 0), r = Vector3(.15, 0, 0), c = Vector3(.1, 0, 0), n = Vector3(-.4, 0, 0), tl = Vector3(.12, -.85, .5), sl = Vector3(0, -.85, -.5), tr = Vector3(-.12, -.85, .5), sr = Vector3(0, -.85, -.5), al = Vector3(.6, -.8, -.5), fl = Vector3(.3, -.8, .4), ar = Vector3(-.6, -.8, -.5), fr = Vector3(-.3, -.8, .4)}],
		[0.27, {h = Vector3(0, .95, 0), r = Vector3(-.12, 0, 0), c = Vector3(-.28, 0, 0), n = Vector3(-.15, 0, 0), tl = Vector3(.12, -1, -.2), sl = Vector3(0, -.6, -.8), tr = Vector3(-.12, -1, 0), sr = Vector3(0, -.7, -.7), al = Vector3(.9, -.05, .5), fl = Vector3(.3, -.1, 1), ar = Vector3(-.9, -.05, .5), fr = Vector3(-.3, -.1, 1), flat = 0.0}],
		[0.38, {h = Vector3(0, .95, 0), r = Vector3(.10, 0, 0), c = Vector3(.32, 0, 0), n = Vector3(.22, 0, 0), tl = Vector3(.12, -1, .35), sl = Vector3(0, -.9, -.3), tr = Vector3(-.12, -1, .25), sr = Vector3(0, -.9, -.3), al = Vector3(.8, -.5, -.4), fl = Vector3(.4, -.4, .7), ar = Vector3(-.8, -.5, -.4), fr = Vector3(-.4, -.4, .7), flat = 0.0}],
		[0.58, {h = Vector3(0, .78, 0), r = Vector3(.2, 0, 0), c = Vector3(.1, 0, 0), tl = Vector3(.12, -.85, .45), sl = Vector3(0, -.85, -.45), tr = Vector3(-.12, -.85, .45), sr = Vector3(0, -.85, -.45), al = Vector3(.8, -.6, .1), fl = Vector3(.4, -.4, .7), ar = Vector3(-.8, -.6, .1), fr = Vector3(-.4, -.4, .7)}],
		[0.80, {w = 0.0}]],
	throwin = [[0.0, {al = Vector3(.35, .8, .5), fl = Vector3(-.35, .9, -.1), ar = Vector3(-.35, .8, .5), fr = Vector3(.35, .9, -.1), tl = Vector3(.08, -1, .10), tr = Vector3(-.08, -1, -.08)}],
		[0.22, {h = Vector3(0, .86, -.04), r = Vector3(-.12, 0, 0), c = Vector3(-.36, 0, 0), n = Vector3(.15, 0, 0), al = Vector3(.40, .95, -.15), fl = Vector3(-.40, .35, -.95), ar = Vector3(-.40, .95, -.15), fr = Vector3(.40, .35, -.95), tl = Vector3(.08, -.95, .30), sl = Vector3(0, -1, -.35), tr = Vector3(-.08, -1, -.22), sr = Vector3(0, -.95, -.30)}],
		[0.40, {h = Vector3(0, .87, .05), r = Vector3(.14, 0, 0), c = Vector3(.24, 0, 0), n = Vector3(-.2, 0, 0), al = Vector3(.32, .75, .75), fl = Vector3(-.20, .65, .80), ar = Vector3(-.32, .75, .75), fr = Vector3(.20, .65, .80), tl = Vector3(.08, -.95, .28), sl = Vector3(0, -1, -.25), tr = Vector3(-.08, -1, -.35), sr = Vector3(0, -.95, -.40)}],
		[0.58, {h = Vector3(0, .86, .06), r = Vector3(.22, 0, 0), c = Vector3(.28, 0, 0), n = Vector3(-.3, 0, 0), al = Vector3(.35, -.1, .95), fl = Vector3(.05, -.1, 1), ar = Vector3(-.35, -.1, .95), fr = Vector3(-.05, -.1, 1), tl = Vector3(.08, -.95, .25), sl = Vector3(0, -1, -.25), tr = Vector3(-.08, -1, -.35), sr = Vector3(0, -.95, -.40)}],
		[0.90, {w = 0.0}]],
	# goalkeeper: set stance is made in guard(); catches end with the ball held at the chest
	gather = [[0.0, {w = 0.0}],
		[0.16, {h = Vector3(0, .78, 0), r = Vector3(.12, 0, 0), c = Vector3(.10, 0, 0), tl = Vector3(.22, -.9, .45), sl = Vector3(0, -.9, -.45), tr = Vector3(-.22, -.9, .45), sr = Vector3(0, -.9, -.45)}],
		[0.34, {h = Vector3(0, .80, -.03), r = Vector3(.18, 0, 0), c = Vector3(.22, 0, 0), n = Vector3(.25, 0, 0), tl = Vector3(.20, -.9, .42), sl = Vector3(0, -.9, -.42), tr = Vector3(-.20, -.9, .42), sr = Vector3(0, -.9, -.42)}],
		[0.70, {h = Vector3(0, .87, 0), c = Vector3(.10, 0, 0)}], [0.95, {w = 0.0}]],
	scoop = [[0.0, {w = 0.0}],
		[0.20, {h = Vector3(0, .50, 0), r = Vector3(.55, 0, 0), c = Vector3(.45, 0, 0), n = Vector3(-.1, 0, 0), tl = Vector3(.18, -.30, .95), sl = Vector3(0, -1, -.15), tr = Vector3(-.10, -.95, .15), sr = Vector3(.25, -.25, -.95), flat = .5}],
		[0.36, {h = Vector3(0, .50, 0), r = Vector3(.60, 0, 0), c = Vector3(.50, 0, 0), n = Vector3(-.1, 0, 0), tl = Vector3(.18, -.30, .95), sl = Vector3(0, -1, -.15), tr = Vector3(-.10, -.95, .15), sr = Vector3(.25, -.25, -.95), flat = .5}],
		[0.75, {h = Vector3(0, .62, 0), r = Vector3(.35, 0, 0), c = Vector3(.35, 0, 0), tl = Vector3(.18, -.55, .85), sl = Vector3(0, -1, -.35), tr = Vector3(-.12, -1, .25), sr = Vector3(0, -.6, -.8), flat = .7}],
		[1.15, {w = 0.0}]],
	claim = [[0.0, {w = 0.0}],
		[0.14, {h = Vector3(0, .72, 0), r = Vector3(.18, 0, 0), n = Vector3(-.4, 0, 0), tl = Vector3(.12, -.8, .55), sl = Vector3(0, -.8, -.55), tr = Vector3(-.12, -.8, .55), sr = Vector3(0, -.8, -.55)}],
		[0.34, {h = Vector3(0, .95, 0), r = Vector3(-.05, 0, 0), c = Vector3(-.10, 0, 0), n = Vector3(-.35, 0, 0), tl = Vector3(.10, -.35, .95), sl = Vector3(0, -1, -.2), tr = Vector3(-.10, -1, -.05), sr = Vector3(0, -1, -.15), flat = 0.0}],
		[0.62, {h = Vector3(0, .78, 0), r = Vector3(.18, 0, 0), c = Vector3(.12, 0, 0), tl = Vector3(.14, -.85, .5), sl = Vector3(0, -.85, -.5), tr = Vector3(-.14, -.85, .5), sr = Vector3(0, -.85, -.5)}],
		[0.95, {w = 0.0}]],
	roll = [[0.0, {w = 0.0}], # underarm to a defender
		[0.28, {h = Vector3(0, .80, 0), r = Vector3(.20, -.3, 0), c = Vector3(.10, -.35, 0), ar = Vector3(-.30, -.7, -.9), fr = Vector3(-.10, -.7, -.7), al = Vector3(.4, -.5, .8), fl = Vector3(.1, -.2, 1), tl = Vector3(.10, -.8, .6), sl = Vector3(0, -1, -.2), tr = Vector3(-.10, -1, -.2), sr = Vector3(0, -.8, -.6), flat = .7}],
		[0.50, {h = Vector3(0, .62, .1), r = Vector3(.45, .15, 0), c = Vector3(.35, .25, 0), n = Vector3(-.5, 0, 0), ar = Vector3(-.10, -.9, .6), fr = Vector3(0, -.6, .8), al = Vector3(.8, -.4, -.2), fl = Vector3(.5, -.4, .6), tl = Vector3(.12, -.55, .85), sl = Vector3(0, -1, -.35), tr = Vector3(-.10, -1, -.2), sr = Vector3(0, -.45, -.9), flat = .5}],
		[0.95, {w = 0.0}]]}
const LENGTH := {poke = .62, slide = 1.42, stumble = .62, fall = 1.85, header = .80, throwin = .90, gather = .95, scoop = 1.15, claim = .95, roll = .95}
const AIR := {header = [0.15, 0.55, 0.40], claim = [0.16, 0.58, 0.38]} ## take-off, landing, rise in metres

static func mix(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	var o := {}
	for n in BASE: o[n] = lerp(a.get(n, BASE[n]), b.get(n, BASE[n]), k)
	return o

static func at(clip: String, t: float) -> Dictionary:
	var c: Array = CLIPS[clip]; var i := 0
	while i < c.size() - 2 and t >= c[i + 1][0]: i += 1
	var a: Dictionary = c[i][1]; var b: Dictionary = c[i + 1][1]; var k := smoothstep(0.0, 1.0, clampf((t - c[i][0]) / (c[i + 1][0] - c[i][0]), 0.0, 1.0))
	if not a.has("tl") and a.get("w", 1.0) == 0.0: a = b.duplicate(); a.w = 0.0 # fade straight into the first real pose
	if not b.has("tl") and b.get("w", 1.0) == 0.0: b = a.duplicate(); b.w = 0.0
	return mix(a, b, k)
