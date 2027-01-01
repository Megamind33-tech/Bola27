class_name Brand extends RefCounted
## The made-up firms on the boards and screens, and who of them wants a player. None of them exists.
## name: [what it sells, its line, ground, ink, from so many followers]
const ALL := {
	"KITE COLA": ["Drink", "COLD. ALWAYS.", Color(0.75, 0.05, 0.07), Color.WHITE, 250], "ZEBU NOODLES": ["Food", "THREE MINUTES", Color(0.95, 0.66, 0.06), Color(0.12, 0.05, 0.02), 250],
	"OKAPI BIKES": ["Bicycles", "GO YOUR OWN WAY", Color(0.02, 0.42, 0.30), Color.WHITE, 700], "TAMBO RADIO": ["Radio", "LOUD ON 97.7", Color(0.06, 0.07, 0.10), Color(1.0, 0.78, 0.1), 700],
	"LUMO PHONES": ["Phones", "SEE MORE", Color(0.10, 0.16, 0.62), Color(0.75, 0.95, 1.0), 2000], "FENNEC BOOTS": ["Boots", "QUICKER THAN YOU", Color(0.96, 0.33, 0.04), Color.WHITE, 2000],
	"NORDUK WATCHES": ["Watches", "EVERY SECOND", Color(0.03, 0.03, 0.04), Color(0.9, 0.78, 0.5), 7000], "SAVANNA AIR": ["Airline", "FIFTY CITIES", Color(0.90, 0.92, 0.95), Color(0.75, 0.10, 0.12), 7000],
	"ORYX MOTORS": ["Cars", "BUILT FOR THE ROAD", Color(0.30, 0.33, 0.38), Color.WHITE, 25000], "HALO SPORT": ["Sportswear", "NOTHING IN THE WAY", Color(0.02, 0.02, 0.025), Color(0.5, 1.0, 0.35), 25000]}
static func pay(fans: int) -> int: return roundi(pow(float(fans), 0.36) * 2.6 / 5.0) * 5 ## a match
