class_name Pic extends RefCounted
## Every picture of the game comes through here. In the app they lie packed in res://packed (tools/pack.py), a third smaller and the same to the last dot; while the game is being made they are the ones Godot has imported.
## A packed one: what it is, whether it has smaller copies, and then either the photograph itself (J, W, N: jpg, webp, png) or (V) the length of Godot's own file and that file, packed with brotli.
static var _out := {} ## path -> the texture while somebody uses it
static func box(path: String) -> String: return "res://packed/" + path.trim_prefix("res://assets/").replace("/", "+") + ".pk"
static func of(path: String) -> Texture:
	if _out.has(path):
		var old: Texture = (_out[path] as WeakRef).get_ref()
		if old: return old
	var t: Texture
	if _soon.has(path): WorkerThreadPool.wait_for_task_completion(_soon[path][0]); var got: Array[Image] = _soon[path][1]; _soon.erase(path); t = made(got)
	elif FileAccess.file_exists(box(path)): t = made(unpack(FileAccess.get_file_as_bytes(box(path))))
	else: t = load(path)
	_out[path] = weakref(t); return t
## Unpacked beside the game, on the other cores, before they are wanted.
static var _soon := {} ## path -> [task, its pictures]
static func ahead(paths: Array) -> void:
	for p: String in paths:
		if _soon.has(p) or _out.has(p) and (_out[p] as WeakRef).get_ref() or not FileAccess.file_exists(box(p)): continue
		var got: Array[Image] = []; _soon[p] = [WorkerThreadPool.add_task(func(): got.append_array(unpack(FileAccess.get_file_as_bytes(box(p))))), got]
## What was unpacked and never used.
static func forget() -> void:
	for p in _soon: WorkerThreadPool.wait_for_task_completion(_soon[p][0])
	_soon.clear()
static func made(all: Array[Image]) -> Texture:
	if all.size() == 1: return ImageTexture.create_from_image(all[0])
	var a := Texture2DArray.new(); a.create_from_images(all); return a
static func unpack(b: PackedByteArray) -> Array[Image]:
	if b[0] == 86: return read(b.slice(6).decompress(b.decode_u32(2), FileAccess.COMPRESSION_BROTLI))
	return [decoded(b.slice(2), b[0], b[1] == 1)]
static func decoded(b: PackedByteArray, kind: int, small: bool) -> Image:
	var m := Image.new()
	if kind == 74: m.load_jpg_from_buffer(b)
	elif kind == 87: m.load_webp_from_buffer(b)
	else: m.load_png_from_buffer(b)
	if m.detect_alpha() != Image.ALPHA_NONE: m.fix_alpha_edges()
	if small: m.generate_mipmaps()
	return m
## Godot's file of a texture (.ctex, .ctexarray): one picture or several.
static func read(b: PackedByteArray) -> Array[Image]:
	var many := b.decode_u32(8) if b[3] == 76 else 1; var at := 36; var out: Array[Image] = [] # GSTL or GST2
	for i in many:
		var how := b.decode_u32(at); var w := b.decode_u16(at + 4); var h := b.decode_u16(at + 6); var mips := b.decode_u32(at + 8); var form := b.decode_u32(at + 12) as Image.Format; at += 16
		if how == 0:
			var size := 0; for k in mips + 1: size += _size(maxi(w >> k, 1), maxi(h >> k, 1), form)
			out.append(Image.create_from_data(w, h, mips > 0, form, b.slice(at, at + size))); at += size
		else:
			var data := PackedByteArray()
			for k in mips + 1:
				var n := b.decode_u32(at); at += 4; var m := Image.new(); var q := b.slice(at, at + n); at += n
				if q[0] == 82: m.load_webp_from_buffer(q)
				else: m.load_png_from_buffer(q)
				if m.get_format() != form: m.convert(form)
				data.append_array(m.get_data())
			out.append(Image.create_from_data(w, h, mips > 0, form, data))
	return out
static func _size(w: int, h: int, form: Image.Format) -> int: return Image.create_empty(w, h, false, form).get_data_size()
## What the people of the crowd do (folk_moves.bin): packed, it is what changes from one picture of a movement to the next. wide: numbers in a row, high: rows.
static func moves(path: String, wide: int, high: int) -> Image:
	if not FileAccess.file_exists(box(path)): return Image.create_from_data(wide, high, false, Image.FORMAT_RGBAH, FileAccess.get_file_as_bytes(path))
	var b := FileAccess.get_file_as_bytes(box(path)); b = b.slice(4).decompress(b.decode_u32(0), FileAccess.COMPRESSION_BROTLI)
	if ClassDB.class_exists("BodySettle"):
		var from := Image.create_from_data(wide * 4, high * 2, false, Image.FORMAT_R8, b); var to := Image.create_empty(wide, high, false, Image.FORMAT_RGBAH); var n: Object = ClassDB.instantiate("BodySettle"); n.call("unfold", from, to, wide, high); n.free(); return to
	return Image.create_from_data(wide, high, false, Image.FORMAT_RGBAH, unfold(b, wide, high))
static func unfold(b: PackedByteArray, wide: int, high: int) -> PackedByteArray: # the same as unfold() in native/body.cpp, and slower
	var o := PackedByteArray(); o.resize(b.size()); var half := wide * high * 4; var i := 0
	for c in 4: for x in wide:
		var was := 0; var at := (x * 4 + c) * 2
		for y in high:
			var v := b[i] | b[half + i] << 8; i += 1
			if c < 3: was = (was + ((v >> 1) ^ -(v & 1))) & 0xffff; var s := was - 65536 if was > 32767 else was; v = s if s >= 0 else ((-s - 1) | 0x8000)
			o.encode_u16(at, v); at += wide * 8
	return o
