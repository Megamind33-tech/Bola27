class_name Quality extends Node
## Keeps a phone smooth: the picture (never the buttons) is drawn a little smaller when frames come too slowly, larger again while there is room.
const LOW := 0.42
const HIGH := 0.85
var _sun: Light3D
var _since := 99 ## seconds since the picture was made larger
var _t := -2.5 ## the first moments, while everything loads, do not count
var _n := 0
var _good := 0
var _top := HIGH

func _init(sun: Light3D) -> void: _sun = sun
func _ready() -> void: get_viewport().scaling_3d_scale = 0.62

func _process(dt: float) -> void:
	_t += dt; if _t <= 0.0: return
	_n += 1; if _t < 1.0: return
	var fps := _n / _t; _t = 0.0; _n = 0; var v := get_viewport(); var s := v.scaling_3d_scale; _since += 1
	if fps < 56.0: Runner.thrift = true
	if fps < 52.0:
		_good = 0
		if _since < 4: _top = maxf(s - 0.06, LOW) # that was too large: never again
		if s > LOW + 0.01: v.scaling_3d_scale = maxf(s * clampf(sqrt(fps / 58.0), 0.7, 0.94), LOW)
		elif _sun.shadow_enabled and fps < 40.0: _sun.shadow_enabled = false
		elif v.msaa_3d != Viewport.MSAA_DISABLED and fps < 40.0: v.msaa_3d = Viewport.MSAA_DISABLED
	elif fps > 57.0:
		_good += 1; if _good > 4 and s < _top - 0.01: _good = 0; _since = 0; v.scaling_3d_scale = minf(s + 0.06, _top)
