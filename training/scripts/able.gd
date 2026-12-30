class_name Able extends RefCounted
## What he can do, 0..1. For now everyone is the same good all-round man; later each player gets his own.
var foot := 1 ## his strong foot: 0 left, 1 right
var can := {"weak_foot": 0.6}
func of(what: String) -> float: return can.get(what, 0.78)
## Spread of a strike in radians when everything is right.
func spread(what: String) -> float: return deg_to_rad(lerpf(5.5, 0.9, pow(of(what), 0.8)))
