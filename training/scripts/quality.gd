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
	if _tried != 0: _try(fps, v); return
	if fps < 52.0:
		_good = 0
		if _since < 4: _top = maxf(s - 0.06, LOW) # that was too large: never again
		if s < 0.56 and not Runner.plain and Runner.sky.z + Runner.sky.w > 0.5: Runner.plain = true; Pitch.lamps(false) # before the picture gets blurred: what the rain and the lamps add
		elif s > LOW + 0.01: v.scaling_3d_scale = maxf(s * clampf(sqrt(fps / 58.0), 0.7, 0.94), LOW)
		elif _sun.shadow_enabled and fps < 40.0: _sun.shadow_enabled = false
		elif v.msaa_3d != Viewport.MSAA_DISABLED and fps < 40.0: v.msaa_3d = Viewport.MSAA_DISABLED
		else: _low += 1; _sum += fps; if _low == 4: _tried = 1; _small = _sum / 4.0; _low = 0; _sum = 0.0; v.scaling_3d_scale = STEPS[0]
		if s > LOW + 0.01: _low = 0; _sum = 0.0
	elif fps > 57.0:
		_good += 1; if _good > 4 and s < _top - 0.01: _good = 0; _since = 0; v.scaling_3d_scale = minf(s + 0.06, _top)

## As small as it gets and still slow: then it may not be the drawing that takes the time, and a blurred picture is given away for nothing. It is made sharper step by step for as long as that costs no pictures.
const STEPS := [0.55, 0.68, 0.8]
var _tried := 0 ## the step being tried, from 1; -1 = settled
var _low := 0
var _sum := 0.0
var _small := 0.0 ## pictures a second at the smallest size
func _try(fps: float, v: Viewport) -> void:
	if _tried < 0: # settled; if it gets much slower than it was, start again from small
		_low = _low + 1 if fps < _small * 0.8 else 0
		if _low > 5: _tried = 0; _low = 0; _sum = 0.0; v.scaling_3d_scale = LOW
		return
	_low += 1; if _low == 1: return # the first second after a change does not count
	_sum += fps; if _low < 5: return
	var now := _sum / 4.0; _low = 0; _sum = 0.0
	if now < _small * 0.95: v.scaling_3d_scale = LOW if _tried == 1 else STEPS[_tried - 2]; _tried = -1
	elif _tried == STEPS.size(): _tried = -1
	else: v.scaling_3d_scale = STEPS[_tried]; _tried += 1
