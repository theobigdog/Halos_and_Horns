# Packs built pieces tighter: part of tools/make_body_pack.gd, which copies this file into a little project of its own whose
# only setting is a high zstd level (Godot reads that once, as it starts, and in the game's own project it would make
# every save slow). From half of Godot's own files' size, and read by Godot like any other scene file.
#   -s res://squeeze_bodies.gd -- --in=<folder> --out=<folder> --part=<i>/<n>
extends SceneTree


func _init() -> void:
	var a := {}
	for x in OS.get_cmdline_user_args():
		a[x.get_slice("=", 0)] = x.get_slice("=", 1)
	var part := int(str(a["--part"]).get_slice("/", 0))
	var of := int(str(a["--part"]).get_slice("/", 1))
	var files := Array(DirAccess.get_files_at(a["--in"])).filter(func(f): return f.ends_with(".scn") and not ".part." in f)
	for i in files.size():
		if i % of != part:
			continue
		var out := FileAccess.open(a["--out"].path_join(files[i]), FileAccess.WRITE)
		out.store_buffer(squeeze(FileAccess.get_file_as_bytes(a["--in"].path_join(files[i]))))
	quit()


# A compressed scene file as Godot writes it ("RSCC": 4 KB blocks, each compressed by itself), packed again as one block.
# Anything else comes back as it was.
static func squeeze(file: PackedByteArray) -> PackedByteArray:
	const ZSTD := FileAccess.COMPRESSION_ZSTD
	if file.size() < 20 or file.slice(0, 4).get_string_from_ascii() != "RSCC" or file.decode_u32(4) != ZSTD:
		return file
	var block := file.decode_u32(8)
	var size := file.decode_u32(12)
	var blocks := size / block + 1
	var at := 16 + 4 * blocks
	var raw := PackedByteArray()
	for i in blocks:
		var n := file.decode_u32(16 + 4 * i)
		var whole := block if i < blocks - 1 else size % block
		if whole > 0:
			raw.append_array(file.slice(at, at + n).decompress(whole, ZSTD))
		at += n
	if raw.size() != size:
		return file
	var small := raw.compress(ZSTD)
	var out := "RSCC".to_ascii_buffer()
	out.resize(20)
	for v in [[4, ZSTD], [8, size + 1], [12, size], [16, small.size()]]:   # (kind, block size, whole size, the block's size)
		out.encode_u32(v[0], v[1])
	out.append_array(small)
	out.append_array("RSCC".to_ascii_buffer())
	return out
