class_name Clubs extends RefCounted
## The made-up clubs: where they come from, who plays for them, who is their best man and how they play. Nobody in here exists, and no name is a real player's with a letter changed.
## name: [home, [keeper, defence, midfield, attack], the star (1 to 3), [style, press, ball] as in Manager.ORDERS]
const ALL := {
	"RED CLAY": ["the old brickfields", ["ZUBEKI", "HADLO", "MWENTA", "TARIBO"], 3, [1, 1, 2]], "TIN ROOF": ["the market sheds", ["OSMERI", "KELDO", "BANTRE", "LIWANU"], 2, [0, 0, 1]],
	"BUS STOP BOYS": ["terminal nine", ["PRADIL", "NDOSSE", "CAVIRO", "JUMBARE"], 3, [2, 1, 1]], "CORNER SHOP": ["Bell Street", ["WENDRIK", "SAFARO", "OYEMBI", "DRAVEN"], 1, [0, 1, 0]], "DUST ROAD": ["the quarry side", ["MALUNGE", "ROKSAR", "TEVINHO", "ABEKWE"], 2, [2, 2, 2]],
	"MARKET LANE": ["the fish market", ["SALDERO", "IMBUYA", "KORVANE", "FELIZO"], 2, [1, 0, 0]], "RAILSIDE": ["the goods yard", ["BRENKO", "OKUMBA", "STELLIN", "RAMIDE"], 1, [0, 1, 2]],
	"NIGHT SHIFT": ["the bottling plant", ["GUNTARI", "MOSEBE", "VILCANO", "ZERROKI"], 3, [1, 2, 1]], "BRIDGE END": ["under the flyover", ["HOLVIK", "DIALARO", "PENGULA", "CASTRIN"], 2, [1, 1, 0]], "WATER TOWER": ["the north hill", ["TSHIMBE", "AUREDO", "LINDAKO", "BOUZARI"], 3, [2, 0, 2]],
	"ROOFTOP KINGS": ["block seventeen", ["FARDEEL", "KUMBANI", "ESTRILO", "NAKOMBE"], 3, [2, 1, 0]], "FLOODLIGHT": ["the night courts", ["ORLANSK", "BISSAWO", "TEMBARI", "VELOSCO"], 2, [1, 2, 0]],
	"COPPER LANE": ["the smelter gate", ["MUTOVA", "GRENDAL", "SIKAZWO", "ILUNDE"], 2, [1, 1, 1]], "SIXTH STREET": ["the tram depot", ["DELACRU", "WAMBOSI", "RUSTAMO", "PINHAR"], 3, [2, 2, 1]], "THE FOUNDRY": ["the iron works", ["HAMMERLO", "OTUNGE", "BALDRIK", "CHIKONDO"], 1, [0, 2, 2]],
	"CAGE MASTERS": ["the cage", ["ISKANDRO", "MBELUZI", "ZANETTO", "KARUMA"], 2, [1, 2, 0]], "IRON CURB": ["the south docks", ["VOLGRIN", "ADJEMBA", "TORREBO", "SENKORU"], 1, [0, 2, 1]],
	"GOLDEN HOUR": ["the sea wall", ["ROKANDEZ", "OMBAKU", "LUZARDE", "FANTINHO"], 3, [2, 1, 0]], "BLACK TARMAC": ["the ring road", ["DRAGOMI", "KABWITA", "NOSSERI", "JELLOVAR"], 3, [2, 2, 2]], "LAST BUS HOME": ["the end of the line", ["EKWUEZI", "SANDVARO", "MIRENGO", "AZARRI"], 2, [1, 1, 2]],
	"EMPTY LOT": ["behind the cinema", ["KOLWEZA", "RINDAL", "TSOMBE", "PAVICHO"], 3, [1, 1, 2]], "SIDE STREET": ["the bakery corner", ["BRODELL", "NGWARI", "SETTIMA", "DOLKAR"], 2, [1, 0, 0]], "BACKSTAIRS": ["the tenement yard", ["ULANDE", "CRISPEL", "MOYANGO", "TERVIK"], 1, [0, 1, 1]], "STONE STEPS": ["the old harbour steps", ["HESSOR", "LUBANGI", "CORDASO", "WEKESSA"], 3, [2, 1, 1]], "THE ORCHARD": ["the allotments", ["FJELDAR", "KATONDE", "BELLIRO", "NZUMBA"], 2, [1, 1, 0]], "TRAM STOP": ["line eleven", ["GASTRELL", "OMWANDA", "PILICHO", "SUNDERO"], 3, [2, 1, 2]], "CHALK LINE": ["the school wall", ["MARDOVIK", "CHIBESA", "ROSTIAGA", "LENGWE"], 2, [1, 2, 0]], "PAPER MILL": ["the mill race", ["TORGUNN", "SIMUKANO", "VASQUERO", "BADARA"], 1, [0, 1, 1]], "LOW BRIDGE": ["the canal arches", ["KREMSOR", "MUBITANA", "ALCAVER", "DIOMBARE"], 3, [1, 2, 1]], "SALT YARD": ["the salt pans", ["ESPERAK", "WANJIRO", "GALMEDO", "TCHAMBA"], 2, [1, 1, 0]], "RIVER BEND": ["the ferry landing", ["OSTROVAN", "LIKWASI", "MERENDEZ", "KOUASSE"], 3, [2, 2, 1]], "HARBOUR LIGHTS": ["pier nine", ["VANDERKO", "SIANGWE", "BRANCETTO", "ADEYOMBO"], 3, [2, 1, 0]], "GLASS WORKS": ["the glass furnace", ["LINDQVAR", "MAKONDA", "SALVATERO", "ZIMBORA"], 2, [1, 2, 0]], "NORTH GATE": ["the city wall", ["PETRUNOV", "CHANSOLE", "DI MERCANO", "OKORANTE"], 1, [0, 2, 1]], "OLD QUARRY": ["the chalk pit", ["GRANDIERS", "MULONGOTI", "RAVALDO", "ESSOMBRE"], 3, [2, 2, 2]]}
const WAYS := [["They hold back", "They play it evenly", "They attack"], ["wait for you", "stay with you", "press high"], ["pass short", "pass as it comes", "play it long"]]
## What a club is known for: [its name, how to play against it, the orders that go with it (-1: the club's own)]. It counts on the court, see Fives.
const HABITS := {
	"wings": ["DOWN THE LINE", "They run down the side and look for the far post. Keep somebody there.", [-1, -1, 1]], "wall": ["GIVE AND GO", "He who has passed runs on for the return. Follow him, not the ball.", [-1, -1, 0]],
	"break": ["THE BREAK", "The moment they win it, all of them are away. Lose no ball in the middle.", [0, 0, 2]], "solo": ["ONE MAN SHOW", "Every ball goes to %s. Shut him out and they have nothing.", [-1, -1, 1]],
	"far": ["FROM FAR OUT", "They shoot from anywhere. Do not give them a clear view.", [-1, -1, 1]], "hunt": ["THE HUNT", "Lose the ball and they all come at once. Play it away early.", [-1, 2, -1]],
	"lock": ["THE LOCK", "They stand deep and close together. Be patient, or try from a distance.", [0, 0, -1]], "hard": ["NO MERCY", "They go to ground often, and not always in time. Let go of the ball early.", [-1, 2, -1]]}

## What a club sends out: its men, always the same ones, none of whom looks like one of these (they play for the other side).
static func fill(f: Dictionary, taken := []) -> Dictionary:
	var c: Array = ALL.get(f.name, []); var names := ALL.keys(); var at := names.find(f.name); if c.is_empty(): at = absi(hash(f.name)) % 20
	var fs := []; var d := RandomNumberGenerator.new(); d.seed = 77 + at
	for i in 4:
		var all: Array = Career.KEEPERS if i == 0 else Career.FACES; var k := (at + d.randi() % 3) % all.size() if i == 0 else d.randi() % all.size(); var free := range(all.size()).map(func(n): return all[(k + n) % all.size()]).filter(func(v): return v not in fs and v not in taken); fs.append(free[0] if free else all[k])
	var his: Dictionary = Globe.now.get("street", {}).get(f.name, {}) if f.name in ALL else {} # the men of the world
	f.faces = fs; if c: f.names = c[1]; f.home = c[0]; f.star = c[2]; f.plan = {"style": c[3][0], "press": c[3][1], "ball": c[3][2]}
	else: f.plan = {"style": d.randi() % 3, "press": d.randi() % 3, "ball": d.randi() % 3}
	if his:
		f.names = his.names; f.ids = his.ids; f.star = his.star; fs = []
		for i in 4: var k: int = his.faces[i]; fs.append(k if k not in taken and k not in fs else (Career.KEEPERS if i == 0 else Career.FACES).filter(func(v): return v not in taken and v not in fs and v not in his.faces)[0])
		f.faces = fs
	f.habit = HABITS.keys()[at * 3 % HABITS.size()]; var o: Array = HABITS[f.habit][2]; var i := 0
	for k in ["style", "press", "ball"]:
		if o[i] >= 0: f.plan[k] = o[i]
		i += 1
	return f
## What they are known for, and what helps against it.
static func known(f: Dictionary) -> Array:
	if not HABITS.has(f.get("habit", "")): return []
	var h: Array = HABITS[f.habit]; var who: String = str(f.names[f.star]).capitalize() if f.has("star") and f.has("names") else "their best man"; return [h[0], h[1] % who if "%s" in h[1] else h[1]]
static func told(f: Dictionary) -> String: # one line for who is about to meet them
	if not f.has("star"): return ""
	return "%s, %s and %s. Watch %s." % [WAYS[0][f.plan.style], WAYS[1][f.plan.press], WAYS[2][f.plan.ball], str(f.names[f.star]).capitalize()]
