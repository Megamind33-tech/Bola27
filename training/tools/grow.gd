# -- [matches] : a career on paper. How long from one skill to the next, when does he start, who rings, what does a bad spell cost; and does it all come back out of the file as it went in?
extends SceneTree
var m
func _init() -> void: go()
func line(c: Career, n: int) -> String: return "%3d:%d %s d%d %dk %dc" % [n, c.skill(), c.stands().left(5), c.division, c.fans / 1000, m.league.coins]
func lives(kind: String, place: int, many: int, join := true) -> void:
	seed(place * 7 + hash(kind)); var c: Career = m.career; c.dice.seed = 5 + place; m.league.coins = 0; m.fives.fit.book = {}; c.begin("TEST", 4, place); var d := RandomNumberGenerator.new(); d.seed = 11 + place; var at := {}; var said := []; var sat := 0; var calls := 0; var firms := 0; var n := 0; var titles := 0; var start_ := c.skill()
	while n < many:
		if c.ended: c.stay()
		if not c.plays_(): sat += 1; c.sit_out(); n += 1; continue
		var part := 1.0 if c.starts() else 0.5; var hard := c.level(c.rival()) - c.level(0); var q: float = {"good": 1.15, "plain": 0.75, "bad": 0.25}[kind]
		if kind == "plain" and n >= 60 and n < 75: q = 0.25 # a bad spell
		var t := {"goals": 0, "assists": 0, "shots": 0, "passes": 0, "won": 0, "lost": 0, "fouls": 0, "saves": 0, "reds": 0}
		for k in [["goals", 1.5 * [0, 0.4, 0.8, 1.4][place] * q], ["assists", 1.0 * q], ["shots", 3.0 * q], ["passes", 9.0 * (0.5 + 0.5 * q)], ["won", 12.0 * (0.4 + 0.6 * q)], ["lost", 8.0 * (1.5 - 0.5 * q)], ["saves", 6.0 * q]]: var v := 0; for i in 24: if d.randf() < k[1] * part / 24.0: v += 1
		for k in [["goals", 1.5 * [0, 0.4, 0.8, 1.4][place] * q], ["assists", 1.0 * q], ["shots", 3.0 * q], ["passes", 9.0 * (0.5 + 0.5 * q)], ["won", 12.0 * (0.4 + 0.6 * q)], ["lost", 8.0 * (1.5 - 0.5 * q)], ["saves", 6.0 * q]]:
			for i in 24: if d.randf() < k[1] * part / 24.0: t[k[0]] += 1
		var mine: int = t.goals + t.assists + (1 if d.randf() < 0.5 else 0); var theirs := d.randi_range(0, 4); var did := []; for i in c.can.size(): did.append(d.randf())
		c.played(t, did, mine, theirs, part, hard); c.finish(mine, theirs); n += 1
		if c.offers.size() > calls: calls = c.offers.size()
		if c.pitch: firms += 1; c.sign_up()
		if join and c.offers and Pyramid.tier(c.world, c.offers[0][0]) > c.division: c.join(0)
		for v in [60, 65, 70, 75, 80, 85, 90]: if c.skill() >= v and not at.has(v): at[v] = n
		if n in [1, 3, 5, 7, 10, 20, 30, 40, 59, 75, 100, 150, 200, 300, 400]: said.append(line(c, n))
	print("%s, place %d, from %d: %s\n   reached %s, sat out %d, firms %d, coins %d, mean mark %.1f, wage %d, peak %s can %s" % [kind, place, start_, "  ".join(said), at, sat, firms, m.league.coins, c.mean(c.all), c.wage, c.peak.map(func(v): return int(v)), c.able()])
func go() -> void:
	m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.league.file = ""; m.daily.list = []
	for p in [3, 1, 0]: lives("plain", p, 400)
	lives("good", 3, 400); lives("good", 2, 400); lives("bad", 3, 60)
	# out to the file and back
	var f := "user://grow_check.cfg"; m.league.file = f; lives("plain", 2, 33); m.league.store(); var was := {}; for k in Career.KEEPS: was[k] = var_to_str(m.career.get(k))
	var coins: int = m.league.coins; var n = Career.new(m); n.fetch(); var bad := []; for k in Career.KEEPS: if var_to_str(n.get(k)) != was[k]: bad.append("%s %s / %s" % [k, was[k].left(80), var_to_str(n.get(k)).left(80)])
	print("saved and read: ", "the same" if bad.is_empty() else "WRONG " + str(bad)); DirAccess.remove_absolute(ProjectSettings.globalize_path(f)); print("coins ", coins); quit()
