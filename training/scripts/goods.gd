class_name Goods extends RefCounted
## What gold coins buy, besides players and shirts: it changes how things look, never how good anybody is.
## sort: [what the shelf is called, {name: [colour, coins]}, what it is for]
const ALL := {
	"boots": ["BOOTS", {"OWN": [Color(0, 0, 0), 0], "WHITE": [Color(0.75, 0.75, 0.73), 150], "BLACK": [Color(0.03, 0.03, 0.035), 150], "YELLOW": [Color(0.72, 0.62, 0.03), 200], "RED": [Color(0.6, 0.04, 0.04), 200], "MINT": [Color(0.15, 0.62, 0.45), 300], "SKY": [Color(0.16, 0.48, 0.80), 300], "PINK": [Color(0.80, 0.14, 0.42), 450], "ORANGE": [Color(0.85, 0.26, 0.02), 450], "GOLD": [Color(0.46, 0.28, 0.045), 2500]}, "Every man of yours wears them"],
	"ball": ["BALLS", {"CLASSIC": [Color(1, 1, 1), 0], "SUNSET": [Color(1.0, 0.56, 0.24), 250], "LIME": [Color(0.74, 1.0, 0.25), 250], "ICE": [Color(0.55, 0.86, 1.0), 400], "ROSE": [Color(1.0, 0.50, 0.66), 400], "NIGHT": [Color(0.26, 0.27, 0.36), 700], "GOLD": [Color(1.0, 0.74, 0.25), 3000]}, "It is played with in all your matches"],
	"trail": ["SHOT TRAILS", {"WHITE": [Color(1.0, 0.97, 0.88), 0], "FIRE": [Color(1.0, 0.42, 0.08), 400], "ICE": [Color(0.40, 0.80, 1.0), 400], "VENOM": [Color(0.45, 1.0, 0.25), 600], "ROYAL": [Color(0.72, 0.36, 1.0), 600], "GOLD": [Color(1.0, 0.76, 0.18), 1800]}, "What a special shot leaves behind it"],
	"joy": ["CELEBRATIONS", {"HIS OWN": [Color(0.5, 0.5, 0.5), 0], "ARMS UP": [Color(0.30, 0.55, 0.95), 200], "FIST PUMP": [Color(0.95, 0.35, 0.25), 200], "ARMS WIDE": [Color(0.25, 0.75, 0.50), 350], "THE LEAP": [Color(0.95, 0.70, 0.15), 600]}, "What your scorer does before the camera"],
	"band": ["WRISTBANDS", {"NONE": [Color(0.3, 0.3, 0.3), 0], "WHITE": [Color(0.78, 0.78, 0.76), 100], "BLACK": [Color(0.03, 0.03, 0.035), 100], "RED": [Color(0.62, 0.04, 0.05), 150], "GREEN": [Color(0.03, 0.40, 0.16), 150], "GOLD": [Color(0.80, 0.55, 0.12), 900]}, "On both wrists, over the hand"]}
const JOYS := {"ARMS UP": "warm_joy_up", "FIST PUMP": "warm_joy_pump", "ARMS WIDE": "warm_joy_wide", "THE LEAP": "warm_joy_leap"}
static func first(k: String) -> String: return ALL[k][1].keys()[0]
