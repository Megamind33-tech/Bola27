# For tools/pack.py. -- plain folder : the pictures whose own file (jpg, webp, png) gives the very dots Godot would show, as that file; and the scenes unpacked, for the app packs them better itself
# -- check folder part parts : every packed thing, opened the way the game opens it, against what Godot imported, byte for byte
extends SceneTree
func _all(at: String) -> Array:
	var out := []
	for f in DirAccess.get_files_at(at): if f.ends_with(".import") and not f in ["kit_color.png.import", "kit_normal.png.import"]: out.append(at + "/" + f.trim_suffix(".import"))
	for d in DirAccess.get_directories_at(at): out.append_array(_all(at + "/" + d))
	return out
func _phone(path: String) -> String: # the file of it that goes into the app
	var c := ConfigFile.new(); c.load(path + ".import"); if not str(c.get_value("remap", "type", "")).begins_with("CompressedTexture2D"): return ""
	for k in ["path.etc2", "path.astc", "path"]: if c.has_section_key("remap", k): return c.get_value("remap", k)
	return ""
func _same(a: Image, b: Image) -> bool: return a.get_size() == b.get_size() and a.get_format() == b.get_format() and a.has_mipmaps() == b.has_mipmaps() and a.get_data() == b.get_data()
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var to := a[1]; var n := 0; var bad := 0
	if a[0] == "plain":
		for path: String in _all("res://assets"):
			var f := _phone(path)
			if path.ends_with(".glb"): ResourceSaver.save(ResourceLoader.load(path, "", 0), to + "/" + (ResourceUID.ensure_path(path)).get_file() + ".scn", 0); continue
			if f == "" or not f.ends_with(".ctex"): continue
			var c := ConfigFile.new(); c.load(path + ".import"); if int(c.get_value("params", "compress/mode", 2)) != 0: continue
			var b := FileAccess.get_file_as_bytes(path); var kind: int = {0xff: 74, 0x52: 87, 0x89: 78}.get(b[0], 0); var it := Pic.read(FileAccess.get_file_as_bytes(f))[0]
			if kind and b.size() < FileAccess.get_file_as_bytes(f).size() and _same(Pic.decoded(b, kind, it.has_mipmaps()), it):
				var o := FileAccess.open(to + "/" + Pic.box(path).get_file(), FileAccess.WRITE); o.store_buffer(PackedByteArray([kind, int(it.has_mipmaps())])); o.store_buffer(b); n += 1
		print("plain ", n)
	else:
		var all := _all("res://assets"); var i := 0
		for path: String in all:
			var f := _phone(path); if f == "" or path.ends_with("ui/poster.png"): continue
			i += 1; if i % int(a[3]) != int(a[2]): continue
			var b := FileAccess.get_file_as_bytes(to + "/" + Pic.box(path).get_file()); if b.is_empty(): print("MISSING ", path); bad += 1; continue
			var mine := Pic.unpack(b); var theirs: Array[Image] = []; n += 1
			if f.ends_with("array"): # without a screen Godot does not give layers back: the file itself, then, and it has to be used up to its end
				var raw := FileAccess.get_file_as_bytes(f); theirs = Pic.read(raw); var used := 36; for m in theirs: used += 16 + m.get_data_size()
				if used != raw.size() or theirs.size() != raw.decode_u32(8) or b.slice(6).decompress(b.decode_u32(2), FileAccess.COMPRESSION_BROTLI) != raw: print("NOT THE SAME ", path, " ", used, " ", raw.size()); bad += 1
			else: var t := CompressedTexture2D.new(); t.load(f); theirs = [t.get_image()]
			if mine.size() != theirs.size(): print("NOT AS MANY ", path); bad += 1; continue
			for k in mine.size(): if not _same(mine[k], theirs[k]): print("NOT THE SAME ", path, " ", k, " ", mine[k].get_format(), " ", theirs[k].get_format()); bad += 1
		if a[2] == "0":
			var q := FileAccess.open("res://assets/folk/folk.bin", FileAccess.READ); var many := q.get_32(); var wide := q.get_32() * 4; var high := ceili(many / 4.0) * q.get_32(); var raw := FileAccess.get_file_as_bytes("res://assets/folk/folk_moves.bin"); var b := FileAccess.get_file_as_bytes(to + "/folk+folk_moves.bin.pk"); b = b.slice(4).decompress(b.decode_u32(0), FileAccess.COMPRESSION_BROTLI)
			var from := Image.create_from_data(wide * 4, high * 2, false, Image.FORMAT_R8, b); var out := Image.create_empty(wide, high, false, Image.FORMAT_RGBAH); var s: Object = ClassDB.instantiate("BodySettle"); var t := Time.get_ticks_msec(); s.call("unfold", from, out, wide, high); print("movements in %d ms" % (Time.get_ticks_msec() - t)); s.free(); n += 1
			if out.get_data() != raw: print("NOT THE SAME: the movements"); bad += 1
			t = Time.get_ticks_msec(); if Pic.unfold(b, wide, high) != raw: print("NOT THE SAME: the movements, by script"); bad += 1
			print("by script in %d ms" % (Time.get_ticks_msec() - t))
		print("PACK %d the same, %d WRONG" % [n, bad])
	quit()
