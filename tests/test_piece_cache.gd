# The pieces of characters kept on disk (piece_cache.gd; Ted, Dec 10: "I want nearly instantaneous outfit changes"):
# scripts/piece_hashes.gd matches today's sources (else: run tools/make_piece_hashes.gd), a body built from kept
# pieces is the same as one built fresh (every node, mesh, material and setting), it is much quicker, and a changed
# source means the piece is built again. Uses its own folder of kept pieces (wiped first).
#   godot --headless -s res://tests/test_piece_cache.gd
extends SceneTree

const Characters = preload("res://scripts/characters.gd")
const PieceCache = preload("res://scripts/piece_cache.gd")
const MakeHashes = preload("res://tools/make_piece_hashes.gd")

const LOOKS := [["demon", "Krampus"], ["angel", "TallKnightAmari"], ["angel", "SunPriestess"], ["demon", "DemonScamp"],
	["angel", "AngelHerald"]]

var failures := 0
var _auto := RegEx.create_from_string("@(\\w+)@\\d+")
var _ids := RegEx.create_from_string("#-?\\d+")


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _run() -> void:
	PieceCache.dir = "user://body_cache_test/"   # (never the game's own)
	Characters.check_tall()
	var stale: Array = MakeHashes.stale_paths(MakeHashes.hashes())
	check(stale.is_empty(), "scripts/piece_hashes.gd matches today's sources%s" % ("" if stale.is_empty() else
			" (run tools/make_piece_hashes.gd: " + ", ".join(stale.slice(0, 6)) + ")"))
	check(PieceCache.source_hash("res://scripts/sara/tall/sara_angel_tall.gd") == "", "the owner-only set is never kept")
	_wipe()
	for l in LOOKS:
		var o := Characters.default_outfit(l[0])
		for s in ["head", "upper", "lower"]:
			o[s] = l[1]
		var crown := str(Characters.tall_info(l[1])[2])
		if crown != "":
			o["crown"] = crown
		o = Characters.clean_outfit(o, l[0])
		# fresh: nothing kept, the skin script's own caches empty for this script (first build), then kept
		PieceCache.enabled = false
		var t := Time.get_ticks_usec()
		var a: Node3D = Characters.build(l[0], o, 1.0)
		var fresh_ms := (Time.get_ticks_usec() - t) / 1000.0
		var sa := _sig(a)
		a.free()
		PieceCache.enabled = true
		var b: Node3D = Characters.build(l[0], o, 1.0)   # (built again and kept)
		var sb := _sig(b)
		b.free()
		PieceCache._scenes.clear()   # (as a new run: from the files)
		var misses := PieceCache.misses
		t = Time.get_ticks_usec()
		var c: Node3D = Characters.build(l[0], o, 1.0)
		var kept_ms := (Time.get_ticks_usec() - t) / 1000.0
		var sc := _sig(c)
		c.free()
		check(sa == sb and sb == sc, "%s built from kept pieces is the same as built fresh%s" % [l[1], "" if sa == sc else _diff(sa, sc)])
		check(PieceCache.misses == misses, "%s: every piece came from disk the second time" % l[1])
		print("      %s: fresh %.0f ms, from kept pieces %.0f ms" % [l[1], fresh_ms, kept_ms])
	# a changed source is built again (its hash is in the key)
	var p := "res://scripts/tall/krampus.gd"
	var real := PieceCache.source_hash(p)
	PieceCache._hash[p] = "changed"
	PieceCache._scenes.clear()
	var misses := PieceCache.misses
	var o2 := Characters.default_outfit("demon")
	for s in ["head", "upper", "lower"]:
		o2[s] = "Krampus"
	var d: Node3D = Characters.build("demon", Characters.clean_outfit(o2, "demon"), 1.0)
	d.free()
	check(PieceCache.misses > misses, "a changed skin is built again, not taken from disk")
	PieceCache._hash[p] = real
	_wipe()
	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	quit(0 if failures == 0 else 1)


func _wipe() -> void:
	PieceCache.forget()
	var d := DirAccess.open(PieceCache.dir)
	if d != null:
		for f in d.get_files():
			d.remove(f)


func _diff(a: String, b: String) -> String:
	var x := a.split("\n")
	var y := b.split("\n")
	for i in min(x.size(), y.size()):
		if x[i] != y[i]:
			return "\n      was: %s\n      now: %s" % [x[i].left(240), y[i].left(240)]
	return " (%d vs %d nodes)" % [x.size(), y.size()]


func _sig(rig: Node) -> String:
	var lines := PackedStringArray()
	_walk(rig, rig, lines)
	return _auto.sub("\n".join(lines), "@$1@", true).replace("-0.000", "0.000")


func _walk(n: Node, root: Node, out: PackedStringArray) -> void:
	var l := "%s [%s]" % [root.get_path_to(n), n.get_class()]
	if n.get_script() != null:
		l += " " + (n.get_script() as Script).resource_path.get_file()
		for p in n.get_property_list():
			if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and not str(p["name"]) in ["_wait", "_rng"]:
				var v = n.get(p["name"])
				l += " %s=%s" % [p["name"], v.get_class() if v is Object else _ids.sub(str(v), "#", true).left(80)]
	if n is Node3D:
		l += " %s %s" % [n.visible, _xf(n.transform)]
	var metas := Array(n.get_meta_list()).map(func(m): return str(m))
	metas.sort()
	l += " %s" % [metas]
	if n is Skeleton3D:
		l += " bones=%d" % n.get_bone_count()
	if n is GeometryInstance3D:
		l += " shadow=%d %s %s" % [n.cast_shadow, _mat(n.material_override), _mat(n.material_overlay)]
	if n is MeshInstance3D:
		l += " skin=%d" % (n.skin.get_bind_count() if n.skin else -1)
		if n.mesh:
			for i in n.mesh.get_surface_count():
				var arr = n.mesh.surface_get_arrays(i)
				var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var sum := Vector3.ZERO
				for q in v:
					sum += q
				l += " s%d:%d,%s,%s,%d" % [i, v.size(), _v3(sum), _mat(n.mesh.surface_get_material(i)), n.mesh.surface_get_format(i)]
	out.append(l)
	for c in n.get_children():
		_walk(c, root, out)


func _xf(t: Transform3D) -> String:
	return "%s|%s|%s|%s" % [_v3(t.origin), _v3(t.basis.x), _v3(t.basis.y), _v3(t.basis.z)]


func _v3(v: Vector3) -> String:
	return "%.3f,%.3f,%.3f" % [v.x, v.y, v.z]


func _mat(m: Material) -> String:
	if m == null:
		return "-"
	var s := m.get_class()
	if m is ShaderMaterial and m.shader:
		s += ":" + m.shader.code.md5_text().left(8)
		var ps := []
		for p in m.shader.get_shader_uniform_list():
			var v = m.get_shader_parameter(p["name"])
			ps.append("%s=%s" % [p["name"], v.get_class() if v is Object else str(v)])
		s += str(ps).md5_text().left(8)
	elif m is StandardMaterial3D:
		s += ":%s" % m.albedo_color
	if m.next_pass:
		s += ">" + _mat(m.next_pass)
	return s
