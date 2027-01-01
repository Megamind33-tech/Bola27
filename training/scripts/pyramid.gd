class_name Pyramid extends RefCounted
## Six leagues of six clubs, one on top of the other. At the end of every season the first two of each go up and the last two go down, in all of them at once. All names are made up; "@" is the owner's own club.
const TIERS := ["BACKYARD LEAGUE", "STREET LEAGUE", "DISTRICT LEAGUE", "CITY LEAGUE", "NATIONAL LEAGUE", "CROWN LEAGUE"]
const LEVEL := [0.90, 1.05, 1.22, 1.42, 1.64, 1.86] ## how good they are in each
const BEGIN := [
	["@", "EMPTY LOT", "SIDE STREET", "BACKSTAIRS", "STONE STEPS", "THE ORCHARD"], ["RED CLAY", "TIN ROOF", "BUS STOP BOYS", "CORNER SHOP", "DUST ROAD", "TRAM STOP"],
	["MARKET LANE", "RAILSIDE", "NIGHT SHIFT", "BRIDGE END", "WATER TOWER", "CHALK LINE"], ["ROOFTOP KINGS", "FLOODLIGHT", "COPPER LANE", "SIXTH STREET", "THE FOUNDRY", "PAPER MILL"],
	["CAGE MASTERS", "IRON CURB", "GOLDEN HOUR", "LOW BRIDGE", "SALT YARD", "RIVER BEND"], ["BLACK TARMAC", "LAST BUS HOME", "HARBOUR LIGHTS", "GLASS WORKS", "NORTH GATE", "OLD QUARRY"]]
## Shirt and shorts of those who are not in League.TEAMS, as places in Kit.INKS.
const INK := {"EMPTY LOT": [7, 19], "SIDE STREET": [3, 16], "BACKSTAIRS": [12, 12], "STONE STEPS": [18, 19], "THE ORCHARD": [5, 16], "TRAM STOP": [6, 1], "CHALK LINE": [16, 2], "PAPER MILL": [15, 14], "LOW BRIDGE": [2, 0], "SALT YARD": [16, 9], "RIVER BEND": [1, 16], "HARBOUR LIGHTS": [0, 7], "GLASS WORKS": [3, 0], "NORTH GATE": [9, 19], "OLD QUARRY": [8, 14]}
static func fresh() -> Array: return BEGIN.duplicate(true)
static func colours(id: String) -> Array:
	if id == "@": return Club.KITS.BLUE
	for t in League.TEAMS: var i: int = t.find(id); if i >= 0: return League.SHIRTS[i]
	var q: Array = INK.get(id, [0, 16]); return [Kit.INKS[q[0]], Kit.INKS[q[1]]]
## Some of a league are a little better than the others, always the same ones.
static func level(id: String, tier: int) -> float: return LEVEL[tier] + 0.035 * (absi(hash(id)) % 5 - 2)
## On the scale of what a man can do: 60 in the backyards, 90 at the very top.
static func good(v: float) -> int: return roundi(good_(v))
static func good_(v: float) -> float: return 60.0 + (v - 0.90) / 0.96 * 30.0
static func as_level(g: float) -> float: return clampf(0.90 + (g - 60.0) / 30.0 * 0.96, 0.6, 2.0)
static func tier(world: Array, id: String) -> int:
	for t in world.size(): if id in world[t]: return t
	return -1
static func sound(w) -> bool: return w is Array and w.size() == 6 and w.all(func(t): return t is Array and t.size() == 6) and BEGIN.all(func(t): return t.all(func(k): return tier(w, k) >= 0))
## A season has gone by: done = [which league, its clubs in the order they finished]. The others are drawn by how good they are.
static func turn(world: Array, done: Array, dice: RandomNumberGenerator) -> Array:
	var o := []
	for t in 6:
		if t == done[0]: o.append(done[1].duplicate()); continue
		var luck := {}; for k in world[t]: luck[k] = level(k, t) + dice.randfn(0.0, 0.09)
		var q: Array = world[t].duplicate(); q.sort_custom(func(a, b): return luck[a] > luck[b]); o.append(q)
	var w := []
	for t in 6: w.append((o[t - 1].slice(0, 2) if t > 0 else []) + o[t].slice(2 if t < 5 else 0, 4 if t > 0 else 6) + (o[t + 1].slice(4) if t < 5 else []))
	return w
