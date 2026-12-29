extends RefCounted
## What each invented player is good at (0..100) and how he likes to play. Order: pace, stamina, passing, shooting, dribbling, tackling, strength.
const KEYS := ["pace", "stamina", "passing", "shooting", "dribbling", "tackling", "strength"]
const TEAMS := [
	[[62, 70, 66, 30, 40, 40, 82, "keeper"], [84, 90, 74, 55, 74, 76, 68, "overlap"], [70, 76, 70, 40, 56, 86, 88, "stopper"], [74, 78, 80, 48, 66, 82, 80, "builder"], [80, 84, 72, 50, 70, 80, 74, "home"],
	[78, 94, 82, 74, 79, 74, 76, "box"], [70, 86, 78, 60, 70, 88, 84, "anchor"], [72, 80, 90, 72, 86, 60, 62, "playmaker"], [93, 80, 74, 76, 89, 42, 58, "touchline"], [86, 76, 68, 89, 80, 36, 78, "poacher"], [88, 82, 80, 83, 87, 44, 64, "inside"]],
	[[60, 70, 68, 30, 40, 40, 84, "keeper"], [80, 84, 70, 48, 68, 80, 72, "home"], [68, 74, 66, 40, 52, 87, 90, "stopper"], [72, 78, 78, 46, 62, 83, 82, "builder"], [86, 90, 76, 54, 76, 74, 66, "overlap"],
	[74, 82, 88, 74, 84, 62, 64, "playmaker"], [72, 88, 76, 58, 68, 89, 85, "anchor"], [80, 93, 80, 76, 78, 76, 78, "box"], [90, 82, 78, 82, 88, 45, 62, "inside"], [76, 74, 74, 86, 72, 40, 91, "target"], [91, 80, 76, 74, 87, 42, 58, "touchline"]]]
const STYLES := {keeper = "Goalkeeper", overlap = "Overlapping full-back", home = "Defensive full-back", stopper = "Stopper", builder = "Ball-playing defender", box = "Box-to-box midfielder", anchor = "Holding midfielder", playmaker = "Deep playmaker", touchline = "Touchline winger", inside = "Inside winger", poacher = "Penalty-box striker", target = "Target forward"}

static func give(p) -> void:
	var row: Array = TEAMS[p.side][p.slot]
	for i in KEYS.size(): p.can[KEYS[i]] = float(row[i])
	p.style = row[7]

## Spread of a kick in radians. A set, fresh player facing his target is nearly true; turning his back, haste, a man at his shoulder and tired legs all cost him.
static func spread(skill: float, turn: float, crowd: float, haste: float, tired: float) -> float:
	return deg_to_rad((100.0 - skill) * 0.022 + (3.6 * smoothstep(0.7, 2.8, turn) + 2.0 * crowd + 1.5 * haste + 1.4 * tired) * (1.5 - skill / 100.0))

## Where a style wants to be while his side attacks: change to his post in metres, x towards goal, z out to his own flank.
static func roam(style: String, beat: float, near_side: bool, deep: float) -> Vector2:
	match style:
		"overlap": return Vector2(16.0 * maxf(beat, 0.0) if near_side and deep < 20.0 else 3.0, 4.0)
		"home": return Vector2(-3.0, 0.0)
		"builder": return Vector2(4.0, 0.0)
		"box": return Vector2(14.0 * maxf(beat, 0.0), -3.0)
		"playmaker": return Vector2(-3.0, -2.0)
		"anchor", "stopper": return Vector2(-3.0, 0.0)
		"touchline": return Vector2(2.0, 8.0)
		"inside": return Vector2(5.0 * maxf(beat, 0.0), -9.0 * maxf(beat, 0.0) + 1.0)
		"poacher": return Vector2(6.0, 0.0)
		"target": return Vector2(-5.0 * maxf(-beat, 0.0), 0.0)
	return Vector2.ZERO
