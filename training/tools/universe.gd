# universe.gd -- seed seasons : the one football world, played season after season: does everything say the same (Universe.wrong)? Then it is put away, read again, and both go on for 60 days: are they still the same world?
extends SceneTree
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var bad := 0; var u := Universe.new(); var t0 := Time.get_ticks_msec(); var own := 0; u.begin(int(a[0])); print("  made in %d ms: %d clubs, %d men, %d competitions" % [Time.get_ticks_msec() - t0, u.clubs.size(), u.who.size(), u.comps.size()])
	for y in int(a[1]):
		t0 = Time.get_ticks_msec(); var s := u.season; var worst := 0; own = 0; var w := []
		while u.season == s:
			if u.day() in [120, 250] or u.day() == 363: w += u.wrong()
			if u.day() == 363:
				for c in u.comps: for x in c.ties: if x.s.is_empty() and x.d > u.t: w.append("%s: a match after the end of the season" % c.name)
				for c in u.comps: if c.kind != "league" and c.won == Universe.GONE: w.append(c.name + " has no winner")
				var n := 0; var g := 0; var ap := 0; for c in u.comps: n += c.ties.size(); for x in c.ties: if x.s: g += x.s[0] + x.s[1]
				var l := u._get_comp("English League"); var k := Universe.ranking(l); var top: Array = u.scorers(l, 1, 1)[0]; for m in u.who.values(): ap = maxi(ap, int(m.sum(0)))
				print("  %d: %d matches, %.2f goals each, %d men, most matches of one man %d; %s with %d points, last %d; best %s %d; free %d" % [s + 1, n, g / float(n), u.who.size(), ap, u.clubs[k[0]].name, l.table[k[0]][6], l.table[k[-1]][6], u.who[top[0]].name, top[1], u.free.size()])
			var q := Time.get_ticks_usec(); u.advance(); q = Time.get_ticks_usec() - q; own += q; worst = maxi(worst, q)
		w += u.wrong(); bad += w.size(); for x in w.slice(0, 8): print("WRONG  ", x)
		print("        %d ms, the longest day %d ms, moves %d" % [own / 1000, worst / 1000, u.moves.size()])
	var ages := 0.0; var all := 0.0; for m in u.who.values(): ages += m.age; all += m.all
	print("  mean age %.1f, mean strength %.1f, power of the best %.1f, cash from %.0f to %.0f" % [ages / u.who.size(), all / u.who.size(), u.clubs[u.ranked(range(u.clubs.size()))[0]].power, u.clubs.map(func(c): return c.cash).min(), u.clubs.map(func(c): return c.cash).max()])
	for i in 100: u.advance()
	t0 = Time.get_ticks_msec(); var f := "user://universe_%s.sav" % a[0]; u.save(f); var t1 := Time.get_ticks_msec(); var v := Universe.new(); var ok := v.fetch(f); var t2 := Time.get_ticks_msec(); print("  put away in %d ms, %d KB, read in %d ms" % [t1 - t0, FileAccess.open(f, FileAccess.READ).get_length() / 1024, t2 - t1]); DirAccess.remove_absolute(f)
	if not ok or var_to_bytes(u.pack()) != var_to_bytes(v.pack()): bad += 1; print("WRONG  what was read is not what was put away")
	for i in 60: u.advance(); v.advance()
	if var_to_bytes(u.pack()) != var_to_bytes(v.pack()): bad += 1; print("WRONG  sixty days later they are two worlds")
	print("UNIVERSE ", "all right" if bad == 0 else "%d WRONG" % bad); quit(int(bad > 0))
