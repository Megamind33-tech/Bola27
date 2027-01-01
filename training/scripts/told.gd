class_name Told extends RefCounted
## What has been said and shown already, so that it does not come again before everything else has had its turn. Kept beside the league.
static var used := {} ## key -> which of its lines have been said, the newest last
static var when_ := {} ## key -> at which match it came last
static var form := {} ## competition -> the last results, "WWDL"
static var n := 0 ## matches so far
static var bold := -1 ## how he answered the last time: 0 modest, 1 proud, 2 sharp
static var _file := ""
static func open_(file: String) -> void:
	_file = file.replace("league", "told"); used = {}; when_ = {}; form = {}; n = 0; bold = -1; var c := ConfigFile.new()
	if _file == "" or c.load(_file) != OK: return
	for k in ["used", "when_", "form"]: var v = c.get_value("told", k, {}); if v is Dictionary: (Told as Script).set(k, v)
	n = int(c.get_value("told", "n", 0)); bold = int(c.get_value("told", "bold", -1))
static func store() -> void:
	if _file == "": return
	var c := ConfigFile.new(); for q in [["used", used], ["when_", when_], ["form", form], ["n", n], ["bold", bold]]: c.set_value("told", q[0], q[1])
	c.save(_file)
## Which of so many ways to say it: the one not heard for the longest time.
static func pick(k: String, many: int) -> int:
	if not used.get(k) is Array: used[k] = []
	var u: Array = used[k]; var left := range(many).filter(func(i): return i not in u); var i: int = left.pick_random() if left else u[0]; u.erase(i); u.append(i); when_[k] = n; return i
static func ago(k: String) -> int: return n - int(when_.get(k, -99)) ## matches since it came last
static func result(what: String, mine: int, theirs: int) -> void: n += 1; form[what] = (str(form.get(what, "")) + ("W" if mine > theirs else "D" if mine == theirs else "L")).right(8)
static func streak(what: String, sort: String) -> int: ## how many of these in a row, up to now
	var f := str(form.get(what, "")); var o := 0
	while o < f.length() and f[f.length() - 1 - o] in sort: o += 1
	return o
