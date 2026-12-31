# Packs finished pieces tighter: part of tools/make_piece_pack.gd, which copies this file into a little project of its own whose only setting is a high
# zstd level (Godot reads that once, as it starts, and in the game's own project it would make every save slow). The game reads them as it reads any other.
#   -s res://squeeze_pieces.gd -- --in=<folder> --out=<folder> --part=<i>/<n>
extends SceneTree

const ZSTD := FileAccess.COMPRESSION_ZSTD
const MESH := 4   # (finished_ahead.gd's)


func _init() -> void:
	var a := {}
	for x in OS.get_cmdline_user_args():
		a[x.get_slice("=", 0)] = x.get_slice("=", 1)
	var part := int(str(a["--part"]).get_slice("/", 0))
	var of := int(str(a["--part"]).get_slice("/", 1))
	var files := Array(DirAccess.get_files_at(a["--in"])).filter(func(f): return f.ends_with(".done") or f.ends_with(".bulk"))
	for i in files.size():
		if i % of == part:
			var f := FileAccess.open(a["--out"].path_join(files[i]), FileAccess.WRITE)
			f.store_buffer(tight(FileAccess.get_file_as_bytes(a["--in"].path_join(files[i]))))
	quit()


# A file as finished_ahead.gd `store_file` writes it (how long it is, how long packed, that, and a sum of it), packed anew.
static func tight(b: PackedByteArray) -> PackedByteArray:
	var body := b.slice(16, b.size() - 16).decompress(b.decode_u64(0), ZSTD)
	var data: Array = bytes_to_var(body)
	_turn(data[0])
	if data[1] is Array:
		for r in data[1]:
			if r is Array and r[0] == MESH and r[4] != null:
				_turn(r[4])
	body = var_to_bytes(data)
	var small := body.compress(ZSTD)
	var h := HashingContext.new()
	h.start(HashingContext.HASH_MD5)
	h.update(small)
	var out := PackedByteArray()
	out.resize(16)
	out.encode_u64(0, body.size())
	out.encode_u64(8, small.size())
	return out + small + h.finish()


# A mesh's list of triangles: all the first bytes, then all the second... (finished_ahead.gd `_mesh` turns it back.) Half as big so.
static func _turn(e) -> void:
	if not e is Array or e.size() != 8 or not e[0] is Array:   # (a part that is something else)
		return
	for s in e[0]:
		if not s is Dictionary or not s.has("index_data") or s["primitive"] != Mesh.PRIMITIVE_TRIANGLES or s["index_count"] < 3:
			continue
		var row: int = s["index_data"].size() / s["index_count"] * 3
		var im := Image.create_from_data(row, s["index_data"].size() / row, false, Image.FORMAT_L8, s["index_data"])
		im.rotate_90(CLOCKWISE)
		s["index_data"] = im.get_data()
		s["turned"] = row
