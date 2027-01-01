class_name Kit extends RefCounted
## What a team wears: {design, shirt, second, trim, shorts, socks, ink, font, chest} as numbers for the owner's club, as colours for all others.
const INKS := [Color(0.048, 0.095, 0.225), Color(0.03, 0.12, 0.50), Color(0.20, 0.44, 0.66), Color(0.02, 0.32, 0.36), Color(0.02, 0.24, 0.10), Color(0.24, 0.50, 0.04), Color(0.74, 0.64, 0.06), Color(0.66, 0.44, 0.03), Color(0.66, 0.23, 0.03), Color(0.56, 0.04, 0.04), Color(0.26, 0.02, 0.05), Color(0.70, 0.22, 0.36), Color(0.22, 0.05, 0.30), Color(0.42, 0.30, 0.62), Color(0.20, 0.09, 0.04), Color(0.50, 0.40, 0.26), Color(0.74, 0.74, 0.73), Color(0.42, 0.44, 0.47), Color(0.16, 0.17, 0.19), Color(0.045, 0.045, 0.05)]
const WORDS := ["NAVY", "ROYAL BLUE", "SKY", "TEAL", "GREEN", "LIME", "YELLOW", "GOLD", "ORANGE", "RED", "WINE", "PINK", "PURPLE", "LILAC", "BROWN", "SAND", "WHITE", "SILVER", "GREY", "BLACK"]
const DESIGNS := ["PLAIN", "STRIPES", "HOOPS", "SLEEVES", "SASH", "HALVES", "QUARTERS", "PINSTRIPES", "CHEST BAND", "CENTRE", "CHEVRON", "CHECKS", "FADE", "SLANTS", "CAMOUFLAGE", "ZIGZAG", "DIAMONDS", "SHOULDERS", "BRUSH", "LIGHTNING"]
const COST := [0, 0, 0, 0, 0, 0, 150, 0, 0, 150, 150, 250, 250, 250, 400, 250, 300, 150, 400, 500] ## in coins, once
const FONTS := ["BLOCK", "COLLEGE", "STENCIL"]
const START := {"design": 0, "shirt": 0, "second": 1, "trim": 16, "shorts": 0, "socks": 0, "ink": 16, "font": 0}
const MOST := {"design": 20, "shirt": 20, "second": 20, "trim": 20, "shorts": 20, "socks": 20, "ink": 20, "font": 3}
const CLUBS := {"DUST ROAD": [4, 15], "TIN ROOF": [7, 9], "BUS STOP BOYS": [3, 19], "CORNER SHOP": [8, 9], "RED CLAY": [12, 10], "MARKET LANE": [2, 10], "RAILSIDE": [1, 17], "NIGHT SHIFT": [17, 19], "BRIDGE END": [7, 17], "WATER TOWER": [15, 13], "ROOFTOP KINGS": [5, 10], "COPPER LANE": [3, 14], "FLOODLIGHT": [19, 19], "SIXTH STREET": [10, 5], "THE FOUNDRY": [6, 19], "CAGE MASTERS": [11, 10], "IRON CURB": [9, 18], "BLACK TARMAC": [18, 14], "GOLDEN HOUR": [12, 6], "LAST BUS HOME": [13, 13], "EMPTY LOT": [3, 19], "SIDE STREET": [8, 16], "BACKSTAIRS": [10, 7], "STONE STEPS": [7, 16], "THE ORCHARD": [2, 4], "TRAM STOP": [4, 1], "CHALK LINE": [1, 2], "PAPER MILL": [17, 14], "LOW BRIDGE": [12, 0], "SALT YARD": [5, 9], "RIVER BEND": [13, 16], "HARBOUR LIGHTS": [19, 7], "GLASS WORKS": [16, 2], "NORTH GATE": [6, 19], "OLD QUARRY": [18, 19]}
const NATIONS := {"ar": [1, 16], "hr": [11, 16], "py": [1, 16], "nl": [12, 8], "br": [17, 4], "de": [10, 19], "ng": [15, 5], "gh": [9, 7], "cm": [4, 9], "zm": [3, 8], "za": [17, 4], "ma": [9, 4], "it": [7, 0], "pt": [5, 10], "jp": [14, 1], "us": [4, 9], "gb-eng": [17, 9], "fr": [12, 1], "es": [7, 7], "sn": [9, 4], "ir": [3, 9], "co": [15, 6], "kr": [13, 10]}
static func ink(i: int) -> Color: return Club.bright(INKS[i])
static func near(c: Color) -> int:
	var o := 0; for i in INKS.size(): if Club._off(INKS[i], c) < Club._off(INKS[o], c): o = i
	return o
static func over(c: Color) -> Color: return Color(0.05, 0.05, 0.06) if c.get_luminance() > 0.3 else Color(0.85, 0.85, 0.83) ## a number that can be read on it
static func sound(d) -> bool: return d is Dictionary and MOST.keys().all(func(k): return d.has(k) and d[k] is int and d[k] >= 0 and d[k] < MOST[k])
## The owner's numbers as colours.
static func of(d: Dictionary, name_: String, emblem: Dictionary) -> Dictionary:
	var o := {"design": d.design, "font": d.font, "chest": name_, "emblem": emblem}; for k in ["shirt", "second", "trim", "shorts", "socks", "ink"]: o[k] = INKS[d[k]]
	if Club._off(o.ink, o.shirt) < 0.35: o.ink = over(o.shirt) # nobody could read it
	return o
static func plain(shirt: Color, shorts: Color) -> Dictionary: return {"design": 0, "font": 0, "chest": "", "emblem": {}, "shirt": shirt, "second": shirt, "trim": over(shirt), "shorts": shorts, "socks": shirt, "ink": over(shirt)}
## Another club's, by its name; in their own shirt or in another one.
static func club(name_: String, shirt: Color, shorts: Color) -> Dictionary:
	var o := plain(shirt, shorts); var q: Array = CLUBS.get(name_, [0, 16]); o.design = q[0]; o.second = INKS[q[1]]; if Club._off(o.second, shirt) < 0.08: o.second = INKS[19] if Club._off(INKS[19], shirt) > 0.2 else INKS[18]
	if q[0] in [1, 2, 5, 6, 11] and q[1] != 17: o.trim = o.second
	o.font = absi(name_.hash()) % 3; o.chest = name_; o.emblem = Emblem.of(name_, shirt); return o
static func nation(k: String, shirt: Color, shorts: Color) -> Dictionary:
	var o := plain(shirt, shorts); var own: bool = shirt == Nations.ALL[k][3]; o.flag = k; if own and NATIONS.has(k): o.design = NATIONS[k][0]; o.second = INKS[NATIONS[k][1]]
	return o
## Any side that is described by a dictionary: name, shirt, shorts, perhaps nation or kit.
static func side(r: Dictionary) -> Dictionary:
	if r.has("kit"): return r.kit
	return nation(r.nation, r.shirt, r.shorts) if r.get("nation", "") else club(r.name, r.shirt, r.shorts)
## Keepers keep their own colours, with the club's emblem and name on them.
static func keeper(r: Runner, k: Dictionary) -> void:
	var t := Emblem.cloth(r, k.emblem, k.chest, k.get("flag", "")); r.paint({"own": true, "font": k.font} if t == null else {"own": true, "font": k.font, "crest": t})
static func paint(on: Node, k: Dictionary) -> Dictionary: # for a man's coat
	var o := {"shirt": k.shirt, "second": k.second, "trim": k.trim, "shorts": k.shorts, "socks": k.socks, "print": k.ink, "design": k.design, "font": k.font, "own": true}; var t := Emblem.cloth(on, k.emblem, k.chest, k.get("flag", "")); if t: o.crest = t
	return o
