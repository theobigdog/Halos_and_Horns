# The pieces of characters kept on disk (piece_cache.gd; Ted, Dec 10: "I want nearly instantaneous outfit changes"):
# scripts/piece_hashes.gd matches today's sources (else: run tools/make_piece_hashes.gd), a body built from kept
# pieces is the same as one built fresh (every node, mesh, material and setting), it is much quicker, and a changed
# source means the piece is built again. The same for pieces that come with the game (SHIPPED), also when they were built
# on a PC whose skeletons come out a hair different. Uses its own folder of kept pieces (wiped first).
#   godot --headless -s res://tests/test_piece_cache.gd
extends SceneTree

const Characters = preload("res://scripts/characters.gd")
const PieceCache = preload("res://scripts/piece_cache.gd")
const Squeeze = preload("res://tools/squeeze_bodies.gd")
const MakeHashes = preload("res://tools/make_piece_hashes.gd")

const SaraSet = preload("res://scripts/sara/sara_set.gd")
const BodyPack = preload("res://scripts/body_pack.gd")
const Pieces = preload("res://scripts/wardrobe_pieces.gd")

const LOOKS := [["demon", "Krampus"], ["angel", "TallKnightAmari"], ["angel", "SunPriestess"], ["demon", "DemonScamp"],
	["angel", "AngelHerald"], ["angel", "SaraAngel"], ["demon", "SaraDemon"]]

const SHIP := "user://body_shipped_test/"
const BESIDE := "--beside"                  # (this script again, as another game: _side_by_side)
const RACE := "user://body_race_test/"

var failures := 0
var _auto := RegEx.create_from_string("@(\\w+)@\\d+")
var _ids := RegEx.create_from_string("#-?\\d+")


func _initialize() -> void:
	if BESIDE in OS.get_cmdline_user_args():
		_beside()
		quit()
		return
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _run() -> void:
	PieceCache.dir = "user://body_cache_test/"   # (never the game's own)
	PieceCache.use_shipped = false   # (a checkout may have the real ones: tests/test_body_pack.gd looks at those)
	Characters.check_tall()
	var stale: Array = MakeHashes.stale_paths(MakeHashes.hashes())
	check(stale.is_empty(), "scripts/piece_hashes.gd matches today's sources%s" % ("" if stale.is_empty() else
			" (run tools/make_piece_hashes.gd: " + ", ".join(stale.slice(0, 6)) + ")"))
	_own_set()
	_wipe()
	_extra_crowns()
	for l in LOOKS:
		var o := Characters.default_outfit(l[0])
		for s in ["head", "upper", "lower"]:
			o[s] = l[1]
		var crown := str(Characters.tall_info(l[1])[2])
		if crown != "":
			o["crown"] = crown
		if SaraSet.accepts("head", l[1], l[0]):
			o = SaraSet.tall_outfit(l[0])   # (in its own skin, as it is worn)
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
	check(PieceCache._never.is_empty(), "every piece of these looks can be kept, wings too %s" % [PieceCache._never])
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
	_shipped("demon", "DemonScamp")
	_shipped("angel", "AngelHerald")
	_shipped("angel", "SaraAngel")
	_shipped("demon", "SaraDemon")
	_wipe()
	await _side_by_side()
	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	quit(0 if failures == 0 else 1)


# The owner-only set: kept like any other, its hash changes with any of its files, and it comes with the game whoever's PC makes the
# pack; but no other skin's hash has its files in it.
func _own_set() -> void:
	for role in SaraSet.TALL_PATHS:
		var p: String = SaraSet.TALL_PATHS[role]
		var files := {}
		Pieces._follow(p, files, true)
		var own: Array = files.keys().filter(func(f): return PieceCache.is_own_set(f))
		check(PieceCache.source_hash(p) != "" and own.size() > 3, "the owner-only set's %s is kept, by all %d of its files" % [role, own.size()])
		var all := own.size() > 0
		var was := PieceCache.live_hash(p)
		for f in own:
			var text: String = Pieces._text[f]
			Pieces._text[f] = text + "#"
			all = all and PieceCache.live_hash(p) != was
			Pieces._text[f] = text
		check(all, "...and a change in any of them makes it anew")
	var packs := []
	for mine in [false, true]:
		SaraSet.force_owned = mine
		packs.append(BodyPack.looks())
	SaraSet.force_owned = null
	check(packs[0] == packs[1] and packs[0].filter(func(l): return SaraSet.worn(l[1])) == [["angel", SaraSet.tall_outfit("angel")], ["demon", SaraSet.tall_outfit("demon")]],
			"...and it comes with the game, once for each team, whoever's PC makes the pack")
	var mixed := []
	for p in PieceCache.every_path():
		if p != "crowns" and not PieceCache.is_own_set(p):
			var files := {}
			Pieces._follow(p, files)
			if files.keys().any(func(f): return PieceCache.is_own_set(f)):
				mixed.append(p)
	check(mixed.is_empty(), "no other skin is hashed with its files %s" % str(mixed))


# The crowns that belong to no skin (Characters.MORE_CROWNS) are built in every run, in a checkout as in a released game (why: Characters.
# _crown_source), so none may be slow to build: the acorn halo built the whole head it was made for, a second, only to fall back on its size.
func _extra_crowns() -> void:
	var kept := []
	var n := 0
	for role in Characters.MORE_CROWNS:
		for e in Characters.MORE_CROWNS[role]:
			n += 1
			if Characters._crown_source(e[0], role) != "":
				kept.append(e[0])
	check(n > 50 and kept.is_empty(), "the %d crowns that belong to no skin are never kept (kept: %s)" % [n, kept])
	check(Characters._crown_source(str(Characters.tall_info("Krampus")[2]), "demon") != "", "...and a skin's own crown is")
	var his: Script = load("res://scripts/tall/squirrel_angel_head.gd")
	var had: bool = his._cache.has("hull")
	var halo: Node3D = Characters._crown_for("acorn_halo", "angel", false, PieceCache.hull(Characters.tall_script("AngelHerald")))
	check(not had and not his._cache.has("hull") and halo.find_children("*", "MeshInstance3D", true, false).size() == 1,
			"the acorn halo is made without building the head it was made for")
	halo.free()


# Three games keep the same piece in the same folder at the same time, over and over (as the builders of tools/make_body_pack.gd may): the file is
# whole whenever anybody reads it. (All of them wrote into one half-made file: some twenty of 450 came out damaged, and once a release's build stopped.)
func _side_by_side() -> void:
	load("res://scripts/body_pack.gd").wipe(RACE)
	DirAccess.make_dir_recursive_absolute(RACE)
	var ids := []
	for i in 3:
		ids.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "-s",
				"res://tests/test_piece_cache.gd", "--", BESIDE]))
	var t := Time.get_ticks_msec()
	while ids.any(func(id): return OS.is_process_running(id)) and Time.get_ticks_msec() - t < 90000:
		await create_timer(0.1).timeout
	var read := 0
	var damaged := 0
	var notes := 0
	var left := []
	for f in DirAccess.get_files_at(RACE):
		if f.begins_with("note_"):
			var n: Array = str_to_var(FileAccess.get_file_as_string(RACE + f))
			read += n[0]
			damaged += n[1]
			notes += 1
		elif f.contains(".part"):
			left.append(f)
	check(notes == 3 and read > 150 and damaged == 0 and left.is_empty(), "three games keeping one piece at the same time never damage it (%d of %d damaged, %d games, half-made files left: %s)" % [
			damaged, read, notes, left])
	load("res://scripts/body_pack.gd").wipe(RACE)


func _beside() -> void:
	PieceCache.dir = RACE
	PieceCache.use_shipped = false
	var v := PackedVector3Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 30000:
		v.append(Vector3(rng.randf(), rng.randf(), rng.randf()))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	var root := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = ArrayMesh.new()
	mi.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	root.add_child(mi)
	mi.owner = root
	var ps := PackedScene.new()
	ps.pack(root)
	root.free()
	var mine := "user://body_race_%d.scn" % OS.get_process_id()
	var read := 0
	var damaged := 0
	for i in 150:
		PieceCache._save("side by side", ps)
		var bytes := FileAccess.get_file_as_bytes(PieceCache._path("side by side"))
		if bytes.is_empty():   # (Windows: just being changed for another's)
			continue
		read += 1
		var f := FileAccess.open(mine, FileAccess.WRITE)
		f.store_buffer(bytes)
		f.close()
		var got = ResourceLoader.load(mine, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE)
		if not (got is PackedScene) or not got.can_instantiate():
			damaged += 1
	DirAccess.remove_absolute(mine)
	FileAccess.open(RACE + "note_%d" % OS.get_process_id(), FileAccess.WRITE).store_string(var_to_str([read, damaged]))


# Pieces that come with the game: a pack of this one look, made as tools/make_body_pack.gd makes them.
func _shipped(role: String, name: String) -> void:
	var o := Characters.default_outfit(role)
	for s in ["head", "upper", "lower"]:
		o[s] = name
	if SaraSet.accepts("head", name, role):
		o = SaraSet.tall_outfit(role)
	o = Characters.clean_outfit(o, role)
	_wipe()
	PieceCache.enabled = false
	var fresh := _look(role, o)
	PieceCache.enabled = true
	PieceCache.asked = {}
	PieceCache.skeletons = {}
	_look(role, o)
	var asked: Dictionary = PieceCache.asked
	var skeletons: Dictionary = PieceCache.skeletons
	PieceCache.asked = null
	var files := {}
	for k in asked:
		files[k] = Squeeze.squeeze(FileAccess.get_file_as_bytes(PieceCache.dir + asked[k]))
	PieceCache.shipped = SHIP
	PieceCache.use_shipped = true
	# as it is here; then as if built where every rest came out a little different (another sig); then a really different one
	for t: Array in [["", 0.0, true], ["x", 0.00005, true], ["x", 0.01, false]]:
		var skels := {}
		for sig in skeletons:
			var nums: PackedFloat32Array = skeletons[sig][1].duplicate()
			for i in range(1, nums.size()):
				nums[i] += t[1] * (1 if i % 2 else -1)
			skels[t[0] + sig] = [skeletons[sig][0], nums]
		_ship(files, skels, skeletons.keys(), t[0])
		var misses := PieceCache.misses
		var now := _look(role, o)
		var built := PieceCache.misses - misses
		if t[2]:
			check(built == 0 and DirAccess.get_files_at(PieceCache.dir).is_empty(), "%s: all of it comes with the game%s: nothing built, nothing written (%d built)" % [name,
					", from a PC whose skeleton is a hair different" if t[0] != "" else "", built])
			check(now == fresh, "%s from the game's own pieces is the same as built fresh%s" % [name, "" if now == fresh else _diff(fresh, now)])
		else:
			check(built > 0 and now == fresh, "%s: pieces made on another skeleton aren't used (%d built)" % [name, built])
	# its source changed since: only its own pieces are built, and rightly
	_ship(files, skeletons, [], "")
	var p: String = Characters.tall_script(name).resource_path
	var real := PieceCache.source_hash(p)
	PieceCache._hash[p] = "changed"
	var misses := PieceCache.misses
	var was := PieceCache.from_shipped
	var same := _look(role, o) == fresh
	var anew := PieceCache.misses - misses
	if PieceCache.is_own_set(p):   # (its crown is its own too)
		check(same and anew == 5 and PieceCache.from_shipped == was, "%s changed: all its pieces are built again, crown and wings too (%d)" % [name, anew])
	else:
		check(same and anew > 0 and PieceCache.from_shipped > was, "%s changed: its pieces are built again (%d), the shared crown still comes with the game" % [name, anew])
	PieceCache._hash[p] = real
	PieceCache.use_shipped = false
	PieceCache.shipped = PieceCache.SHIPPED
	load("res://scripts/body_pack.gd").wipe(SHIP)


func _ship(files: Dictionary, skeletons: Dictionary, sigs: Array, mark: String) -> void:
	load("res://scripts/body_pack.gd").wipe(SHIP)
	DirAccess.make_dir_recursive_absolute(SHIP)
	_wipe()
	for k in files:
		var key: String = k
		for sig in sigs:
			key = key.replace(sig, mark + sig)
		var ext: String = "hull" if key.begins_with("hull|") else "scn"
		FileAccess.open(SHIP + key.sha1_text() + "." + ext, FileAccess.WRITE).store_buffer(files[k])
	FileAccess.open(SHIP + PieceCache.SHIPPED_INDEX, FileAccess.WRITE).store_var({"version": PieceCache.VERSION, "skeletons": skeletons})


func _look(role: String, o: Dictionary) -> String:
	var rig: Node3D = Characters.build(role, o, 1.0)
	var out := _sig(rig)
	rig.free()
	return out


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
