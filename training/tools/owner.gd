# -- [seasons] : a club on paper, and files from before the pyramid. Does the money last, do men grow, and is nothing lost on the way to the file and back?
extends SceneTree
var m
func _init() -> void: go()
func back(c, f: String) -> Array:
	var was := {}; for k in c.KEEPS: was[k] = var_to_str(c.get(k))
	m.league.file = f; m.league.store(); var n = c.get_script().new(m); var bad := []; for k in c.KEEPS: if var_to_str(n.get(k)) != was[k] and JSON.stringify(n.get(k), "", true, false) != JSON.stringify(c.get(k), "", true, false): bad.append("%s %s / %s" % [k, was[k].left(90), var_to_str(n.get(k)).left(90)])
	return bad
func go() -> void:
	seed(4); m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.set_process(false); m.league.file = ""; m.daily.list = []; var o: Manager = m.manager; o.dice.seed = 3; o.begin(); var d := RandomNumberGenerator.new(); d.seed = 8
	for s in 8:
		var bought := 0; var sold := 0
		for r in Season.ROUNDS:
			var by: float = o.as_level() - o.level(o.rival()); var a := 0; var b := 0; for i in 12: a += int(d.randf() < 0.22 + 0.12 * by); b += int(d.randf() < 0.20 - 0.12 * by)
			var did := {}; for k in o.plays: did[k] = range(5).map(func(_i): return d.randf())
			if not o.ready_(): o._best_()
			o.played(did, a, b); o.finish(a, b)
			for q in o.market.duplicate(): # a better man than the weakest, if he can be paid
				var weak: Dictionary = o.of(o.plays[0]); for k in o.plays: if Manager.worth(o.of(k)) < Manager.worth(weak): weak = o.of(k)
				if Manager.worth(q) > Manager.worth(weak) + 2 and q.spot == weak.spot and Manager.price(q) < o.money:
					if o.buy(q.face) != "": bought += 1
					if o.squad.size() > 6 and weak.face not in o.plays: o.sell(weak.face); sold += 1
					o._best_(); break
		print("season %d: %s, %s, team %d, squad %d, funds %d, coins %d, bought %d sold %d, offers for his men %d" % [s + 1, o.title(), Manager.TH[o.place_() - 1], o.team_skill(), o.squad.size(), o.money, m.league.coins, bought, sold, o.bids.size()]); o.next_()
	var f := "user://owner_check.cfg"; var bad := back(o, f); print("owner saved and read: ", "the same" if bad.is_empty() else "WRONG %s" % [bad])
	# a file as 0.57.0 wrote it
	var c := ConfigFile.new(); var rows := [[1, 0, 0, 3, 1], [0, 0, 1, 1, 3], [0, 0, 0, 0, 0], [0, 0, 0, 0, 0], [0, 0, 0, 0, 0], [0, 0, 0, 0, 0]]
	var old := {"on": true, "name_": "ZIGGY", "face": 4, "place": 3, "can": [78.2, 76.0, 74.5, 75.1, 72.0], "division": 1, "club": 2, "trust": 60.0, "season": 3, "round_": 1, "rows": rows, "task": "goals", "now": {"matches": 1, "goals": 2, "assists": 0, "marks": 7.5}, "all": {"matches": 11, "goals": 14, "assists": 6, "marks": 77.0, "titles": 1, "awards": 0}, "past": [], "ended": false, "offers": [], "said": "", "mark": 7.5}
	for k in old: c.set_value("career", k, old[k])
	var boss := {"on": true, "name_": "ANNA", "home": ["RED CLAY", Color.RED, Color.WHITE], "division": 1, "club": 2, "season": 2, "round_": 1, "rows": rows, "ended": false, "squad": o.squad, "plays": o.plays, "market": [], "money": 340, "trust": 55.0, "wants": 3, "plan": {"style": 1, "press": 1, "ball": 1}, "work": 0, "said": "", "offers": [], "all": {}, "past": [], "gone": false}
	for k in boss: c.set_value("manager", k, boss[k])
	c.set_value("league", "stars", 37); c.set_value("league", "rows", rows); c.set_value("league", "round_", 1); c.set_value("league", "results", []); c.set_value("league", "sore", []); c.set_value("league", "division", 1); c.set_value("league", "season", 2); c.set_value("league", "titles", 1); c.save(f); m.league.file = f; m.league.coins = 0; m.league.fetch(); var ca := Career.new(m); var ma := Manager.new(m)
	print("old file: coins ", m.league.coins, "; player ", ca.on, " ", ca.name_, " ", ca.skill(), " ", ca.title(), " ", ca.own(), " goals ", ca.all.goals, "; club ", ma.on, " ", ma.title(), " funds ", ma.money, " team ", ma.team_skill() if ma.on else 0)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(f)); quit()
