class_name Able extends RefCounted
## What he can do, 0..1, and what he is like: see Trait, which gives every man his own.
var foot := 1 ## his strong foot: 0 left, 1 right
var can := {"weak_foot": 0.6}
# --- what he is like
var shot := "" ## his own special shot, one of Trait.SHOTS
var stars := 3 ## tricks, 1 to 5
var lungs := 1.0 ## how fast he tires: more is worse
var temper := 1.0 ## how easily he fouls, and is booked for it
var brittle := 1.0 ## how easily he is hurt
var air := 0.0 ## better or worse at a high ball
# --- how he is at this moment: see Fit
var wind := 1.0 ## 1 fresh, 0 finished: the whole match
var breath := 1.0 ## and the last half minute
var mood := 1.0 ## how he feels: see Career
var hurt := 0.0 ## seconds he still limps; INF: he has to come off
func of(what: String) -> float: return can.get(what, 0.78) * mood * (1.0 if wind > 0.6 else lerpf(0.84, 1.0, wind / 0.6)) * (1.0 if hurt <= 0.0 else 0.9) # a tired man's feet are heavy
## What is left of his speed.
func legs() -> float: return lerpf(0.85, 1.0, smoothstep(0.0, 0.7, wind)) * lerpf(0.93, 1.0, smoothstep(0.0, 0.35, breath)) * (1.0 if hurt <= 0.0 else 0.55 if hurt == INF else 0.84)
## Spread of a strike in radians when everything is right.
func spread(what: String) -> float: return deg_to_rad(lerpf(5.5, 0.9, pow(of(what), 0.8)))
