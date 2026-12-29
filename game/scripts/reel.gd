## Recorded standing, waiting, talking and sitting, sampled without an animation tree. Built by art/extras.py.
const RATE := 15.0
const WIDE := 87               ## hip position, then 21 turns of 4 numbers
static var _list: Dictionary = {}
static var _all: PackedFloat32Array
static var _from: PackedInt32Array ## where the file keeps each bone of our skeleton

static func ready(sk: Skeleton3D) -> void:
	if not _list.is_empty(): return
	_list = (load("res://assets/athlete/moves.json") as JSON).data; _all = FileAccess.get_file_as_bytes("res://assets/athlete/moves.bin").to_float32_array()
	var names: Array = _list.bones; for i in 21: _from.append(names.find(sk.get_bone_name(i)))

static func of(i: int) -> int: return _from[i] ## place of our bone i in the recordings

static func seconds(n: String) -> float: return float(_list[n].n) / RATE

## Lays clip `n` at time `t` over the skeleton with weight `w`; `from` skips the bones before it.
static func lay(sk: Skeleton3D, n: String, t: float, w: float, from := 0) -> void:
	var c: Dictionary = _list[n]; var x := fposmod(t * RATE, float(c.n)); var a := (int(c.at) + int(x)) * WIDE; var b := (int(c.at) + (int(x) + 1) % int(c.n)) * WIDE; var k := x - floorf(x); var full := w >= 0.999
	if from == 0:
		var h := Vector3(_all[a], _all[a + 1], _all[a + 2]).lerp(Vector3(_all[b], _all[b + 1], _all[b + 2]), k); sk.set_bone_pose_position(0, h if full else sk.get_bone_pose_position(0).lerp(h, w))
	for i in range(from, 21):
		var o := 3 + _from[i] * 4; var p := a + o; var q := b + o
		var r := Quaternion(_all[p], _all[p + 1], _all[p + 2], _all[p + 3]).slerp(Quaternion(_all[q], _all[q + 1], _all[q + 2], _all[q + 3]), k); sk.set_bone_pose_rotation(i, r if full else sk.get_bone_pose_rotation(i).slerp(r, w))
