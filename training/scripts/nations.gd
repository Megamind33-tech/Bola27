class_name Nations extends RefCounted
## National sides: the names of countries, their flags (flag-icons, MIT) and the colours they are known for. The men are made up: given names that are common there, nobody's likeness, no federation's badge.
## code: [name, three letters, how good (as a rival: see Menu.LEVELS), shirt, shorts, faces to choose from, keeper / defence / midfield / attack]
const _RED := Color(0.43, 0.05, 0.05)
const _WHITE := Color(0.74, 0.74, 0.73)
const _BLACK := Color(0.05, 0.05, 0.055)
const _BLUE := Color(0.05, 0.14, 0.42)
const _GREEN := Color(0.02, 0.26, 0.10)
const _NAVY := Color(0.045, 0.07, 0.19)
const _GOLD := Color(0.72, 0.56, 0.03)
const ALL := {
	"br": ["BRAZIL", "BRA", 1.90, _GOLD, _BLUE, "b", ["TIAGO", "RAFA", "CAIO", "JUNIOR"]], "ar": ["ARGENTINA", "ARG", 1.85, Color(0.36, 0.56, 0.74), _NAVY, "s", ["FACUNDO", "TOMAS", "BAUTISTA", "LAUTI"]],
	"pt": ["PORTUGAL", "POR", 1.88, _RED, _GREEN, "s", ["DUARTE", "NUNO", "TIAGO", "GONCALO"]], "es": ["SPAIN", "ESP", 1.86, Color(0.50, 0.04, 0.05), _NAVY, "s", ["IKER", "ALVARO", "UNAI", "PABLO"]],
	"fr": ["FRANCE", "FRA", 1.80, _NAVY, _WHITE, "m", ["YANIS", "THEO", "ENZO", "MOUSSA"]], "it": ["ITALY", "ITA", 1.66, Color(0.05, 0.20, 0.50), _WHITE, "e", ["MATTEO", "NICOLO", "LUCA", "SANDRO"]],
	"gb-eng": ["ENGLAND", "ENG", 1.60, _WHITE, _NAVY, "m", ["CALLUM", "REECE", "OLLIE", "JAMAL"]], "de": ["GERMANY", "GER", 1.55, _WHITE, _BLACK, "m", ["LUKAS", "JONAS", "EMRE", "FINN"]],
	"nl": ["NETHERLANDS", "NED", 1.60, Color(0.68, 0.24, 0.03), _BLACK, "m", ["DAAN", "SEM", "BRAM", "LEVI"]], "be": ["BELGIUM", "BEL", 1.55, _RED, _BLACK, "m", ["ARNE", "JELLE", "NOAH", "KEVIN"]],
	"hr": ["CROATIA", "CRO", 1.62, _RED, _WHITE, "e", ["IVAN", "MARKO", "LUKA", "ANTE"]], "ua": ["UKRAINE", "UKR", 1.72, _GOLD, _BLUE, "e", ["ANDRIY", "TARAS", "BOHDAN", "DMYTRO"]],
	"ma": ["MOROCCO", "MAR", 1.82, _RED, _GREEN, "n", ["YASSINE", "HAMZA", "ANAS", "BILAL"]], "eg": ["EGYPT", "EGY", 1.45, _RED, _WHITE, "n", ["KARIM", "OMAR", "TAREK", "MOSTAFA"]],
	"ng": ["NIGERIA", "NGA", 1.45, _GREEN, _WHITE, "a", ["EMEKA", "TUNDE", "CHIDI", "FEMI"]], "gh": ["GHANA", "GHA", 1.40, _WHITE, _WHITE, "a", ["KOFI", "KWAME", "YAW", "KOJO"]],
	"sn": ["SENEGAL", "SEN", 1.48, _WHITE, _GREEN, "a", ["CHEIKH", "OUSMANE", "PAPE", "IBRAHIMA"]], "cm": ["CAMEROON", "CMR", 1.40, _GREEN, _RED, "a", ["SERGE", "ALAIN", "BLAISE", "YVES"]],
	"ao": ["ANGOLA", "ANG", 1.50, _RED, _BLACK, "a", ["DINHO", "MANUEL", "JOAO", "NELO"]], "zm": ["ZAMBIA", "ZAM", 1.38, Color(0.02, 0.30, 0.13), _BLACK, "a", ["MWAPE", "CHANDA", "BWALYA", "MULENGA"]],
	"za": ["SOUTH AFRICA", "RSA", 1.36, _GOLD, _GREEN, "a", ["SIPHO", "THABO", "LUNGA", "KAGISO"]], "ke": ["KENYA", "KEN", 1.25, _RED, _BLACK, "a", ["OTIENO", "KAMAU", "BARASA", "KIPTOO"]],
	"ir": ["IRAN", "IRN", 1.80, _WHITE, _WHITE, "n", ["REZA", "ALI", "HOSSEIN", "MEHDI"]], "kz": ["KAZAKHSTAN", "KAZ", 1.74, Color(0.03, 0.38, 0.45), Color(0.03, 0.38, 0.45), "k", ["DAUREN", "ARMAN", "NURLAN", "AIBEK"]],
	"jp": ["JAPAN", "JPN", 1.68, _NAVY, _NAVY, "k", ["HARUTO", "REN", "SHO", "DAIKI"]], "th": ["THAILAND", "THA", 1.58, _RED, _RED, "k", ["SOMCHAI", "ANAN", "KRIT", "NIRAN"]],
	"kr": ["SOUTH KOREA", "KOR", 1.36, _RED, _BLACK, "k", ["MINJUN", "JIHO", "HYUN", "SEOJUN"]], "sa": ["SAUDI ARABIA", "KSA", 1.30, _GREEN, _GREEN, "n", ["FAISAL", "NASSER", "SAAD", "TURKI"]],
	"us": ["UNITED STATES", "USA", 1.40, _WHITE, _NAVY, "m", ["TYLER", "MASON", "DIEGO", "JORDAN"]], "mx": ["MEXICO", "MEX", 1.42, _GREEN, _WHITE, "s", ["MEMO", "BETO", "PACO", "CHUY"]],
	"co": ["COLOMBIA", "COL", 1.66, _GOLD, _NAVY, "b", ["ANDRES", "YEISON", "CAMILO", "JHON"]], "py": ["PARAGUAY", "PAR", 1.68, _RED, _BLUE, "s", ["RODRIGO", "ARIEL", "DERLIS", "BLAS"]]}
const KEEPERS := {"a": [0, 46], "b": [5, 36, 0], "n": [36, 5], "m": [0, 11, 24, 36], "s": [36, 11, 5], "e": [24, 11], "k": [19, 8]}
## a: Africa, all of them black men. n: the north of Africa and the Gulf. b: Brazil and its neighbours, of every colour. s: the south of Europe. m: countries where people come from everywhere. e, k: the east of Europe, and of Asia.
const FIELD := {"a": [28, 41, 45, 34, 40, 43, 47, 44, 42, 37], "b": [9, 6, 33, 41, 30, 4, 18, 26, 2, 47], "n": [9, 30, 33, 32, 35, 2, 10], "m": [14, 28, 45, 7, 30, 42, 39, 6, 3, 9, 25, 12, 34, 2], "s": [9, 30, 18, 33, 2, 32, 21, 35, 10, 13, 20], "e": [12, 27, 7, 25, 17, 39, 14, 29, 20, 3, 13, 21], "k": [15, 8, 19, 18, 10]}
## How many of its people in the stands are brown or black (see tone.gdshaderinc).
const OF := {"a": 0.97, "b": 0.55, "n": 0.40, "m": 0.30, "s": 0.10, "e": 0.02, "k": 0.03}
static func tan(k: String) -> float: return 0.88 if k == "za" else 0.35 if k == "" else OF[ALL[k][5]]
static func list() -> Array: var a := ALL.keys(); a.sort_custom(func(x, y): return ALL[x][0] < ALL[y][0]); return a
static func name_of(k: String) -> String: return ALL[k][0]
static func good(k: String) -> int: return League.skill(ALL[k][2])
static var _flags := {} ## kept, or what is drawn with them loses them
static func flag(k: String) -> Texture2D:
	if not _flags.has(k): _flags[k] = Pic.of("res://assets/ui/flags/%s.png" % k)
	return _flags[k]
## Four faces of this side, none of those that the other side has already.
static func faces(k: String, but := []) -> Array:
	var kind: String = ALL[k][5]; var n: int = ALL.keys().find(k); var out := []
	for i in KEEPERS[kind].size(): var q: int = KEEPERS[kind][(n + i) % KEEPERS[kind].size()]; if q not in but: out.append(q); break
	if out.is_empty(): out.append(([0, 46, 5] if kind in ["a", "b", "n"] else [8, 19, 11] if kind == "k" else [0, 5, 11, 24]).filter(func(q): return q not in but)[0])
	var four: Array = Globe.now.get("land", {}).get(k, {}).get("faces", []) # the men of the world; where the other side has somebody with the same head already, another one
	if four: out = []; for i in 4: out.append(four[i] if four[i] not in but else -1)
	if four and out[0] < 0: out[0] = (KEEPERS[kind] + KEEPERS.m + [0, 5, 8, 11, 19, 24, 36, 46]).filter(func(q): return q not in but and q not in out)[0]
	var pool: Array = FIELD[kind]
	for i in range(1, out.size()): if out[i] < 0: var left: Array = (pool + FIELD.m + FIELD.b + FIELD.a + FIELD.e).filter(func(q): return q not in but and q not in out); out[i] = left[0]
	if four: return out
	for i in pool.size(): var q: int = pool[(n + n / 10 + i * (3 if pool.size() % 3 else 1)) % pool.size()]; if q not in but and q not in out and out.size() < 4: out.append(q)
	for q in ([6, 26, 1, 16] if kind == "a" else [2, 9, 26, 32, 18, 10] if kind in ["b", "n"] else [2, 7, 12, 18, 20, 21, 10, 13, 17, 3]): if out.size() < 4 and q not in but and q not in out: out.append(q)
	return out
## Who they are: the best four its men in the world make (see Universe), or the names it has always had.
static func names(k: String) -> Array: return Globe.now.get("land", {}).get(k, {}).get("names", ALL[k][6])
## What one of its men can do: as good as his country, each a little stronger in what his place asks for.
static func can(k: String, i: int) -> Array:
	var g := good(k); var n: int = ALL.keys().find(k) * 7 + i * 13; var out := []; var more: Array = [[0, 1, 1, -2], [0, -4, 0, -1, 5], [-1, -1, 4, 3, -4], [3, 5, -2, 1, -4]][i]
	for q in more.size(): out.append(clampi(g + more[q] + (n + q * 5) % 5 - 2, 60, 97))
	return out
## Two sides whose shirts are too much alike: the guests play in the other of these.
static func away(a: Color, b: Color) -> Color:
	if Club._off(a, b) > 0.42: return b
	return _WHITE if Club._off(a, _WHITE) > 0.5 else _NAVY if Club._off(a, _NAVY) > 0.5 else _RED
## As a rival (see Fives.rival).
static func side(k: String, ours: Color, but := [], more := 0.0) -> Dictionary: var q: Array = ALL[k]; var c := away(ours, q[3]); return {"name": q[0], "short": q[1], "shirt": c, "shorts": q[4] if c == q[3] else (_NAVY if c == _WHITE else _WHITE), "level": clampf(q[2] + more, 0.0, 2.0), "faces": faces(k, but), "names": names(k), "ids": Globe.now.get("land", {}).get(k, {}).get("ids", []), "nation": k}
