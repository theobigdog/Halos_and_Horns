# The pieces of tall characters, kept on disk once built (Ted, Dec 10: "the preview image on the left still takes way too
# long to load... almost 10 seconds for one of them... closed the game. Re-opened, and I had to wait all over again...
# I want nearly instantaneous outfit changes").
#
# A character is made in code from its skin scripts (scripts/tall/): a head alone takes 0.05 to 7 s on one core (the
# women's faces, curls, plaits), a whole body up to ~9 s, and nothing of it outlived the game. Measured Dec 10 (4090
# PC): every head, upper and lower of every skin built cold = 114 s; the same pieces saved as scenes load and set up in
# 5-32 ms each. So each piece a skin script `add`s to a skeleton (and the head's hull, a crown, the wings) is packed as
# a PackedScene into user://body_cache/ the first time it is built, and loaded from there every time after, this run
# and every run after it. A body is then three loads and the rig's set-up.
#
# The key says everything the piece came from: the script, slot, team, skin colour, the skeleton it was built on
# (every bone's rest, the women's narrowed shoulders), and a hash of the script's source and everything it loads
# (`source_hash`). A changed skin is built again; nothing has to be cleared by hand. The released game has no .gd
# sources to read (scripts export as tokens), so it takes the hashes from scripts/piece_hashes.gd, which
# tools/make_piece_hashes.gd writes (tests/test_piece_cache.gd fails when it is stale). A script with neither is
# built every time, as before.
#
# A piece is only kept when it can be put back exactly: its add() only ADDED nodes under the skeleton (it left the
# bones, their rests and every node already there as they were) and set no meta on the skeleton but the shared skin
# (or plain values, kept with it). Scripted nodes keep their script's variables (a scene saves only exported ones):
# plain values, resources, and nodes inside the piece (as paths). Anything else: built every time, as before.
# Shaders made in code are shared by their code (`_one_shader`), loaded or built, so a loaded body asks the graphics
# card for no pipelines a built one wouldn't.
#
# The stock sets come ready built with the game (Dec 22: on a new PC the others in a round stayed unseen for up to a minute
# and a half while their bodies were built). tools/make_body_pack.gd builds every set's pieces into SHIPPED, one file each
# under the same key, and a release carries them; a piece is looked for there first, then in the player's own folder, and
# built only if it is in neither. The source's hash is in the key, so a changed skin misses only its own pieces, and an old
# file is never used. Nothing shipped is copied to the player's disk.
#
# Thread: called under Characters.build_lock (the worker, or a tool on the main thread). cache_guard.gd trims the
# folder (unused 30 days, over 512 MB).
extends RefCounted

const VERSION := 1
# (headless runs, the tests and tools, keep theirs apart from the game's, as settings_headless.cfg; a test may set its own)
static var dir := "user://body_cache_headless/" if DisplayServer.get_name() == "headless" else "user://body_cache/"
const SHIPPED := "res://assets/bodies/"
const SHIPPED_INDEX := "index.bodies"
static var shipped := SHIPPED     # (a test may set its own)
static var use_shipped := not OS.has_environment("HH_NO_SHIPPED_BODIES")
static var from_shipped := 0      # pieces that came with the game (this run)
static var asked = null           # a Dictionary while tools/make_body_pack.gd builds: every key asked for -> its file
static var skeletons := {}        # ...and every skeleton pieces were built on: its sig -> skeleton_numbers()
const HASHES_PATH := "res://scripts/piece_hashes.gd"
const WP_PATH := "res://scripts/wardrobe_pieces.gd"

static var enabled := not OS.has_environment("HH_NO_PIECE_CACHE")
static var _scenes := {}     # key -> PackedScene (this run)
static var _files := {}      # key -> the file it can be read from again
static var _never := {}      # key -> true: can't be kept (built every time)
static var _hash := {}       # script path -> source hash ("" = unknown)
static var _table = null     # piece_hashes.gd's HASHES
static var _shaders := {}    # code -> Shader (made in code)
static var _dir_ok := false
static var why := ""          # (why the last piece couldn't be packed)
static var hits := 0         # pieces loaded (this run)
static var misses := 0       # ...built (and kept)
static var kept_ms := 0.0    # time spent loading kept pieces
static var built_ms := 0.0   # ...and building the rest


# ---------------- what the body builder calls ----------------

# (a starter set's piece worn on a man's or a woman's body: moved onto it. Loaded only then, it brings all four figures along)
const REFIT := "res://scripts/tall/starter/refit.gd"


# A skin script's piece on this skeleton, from the cache if it was built before (else built, and kept).
static func add(s: Script, sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var src := _src(s)
	var refit = load(REFIT) if s.resource_path.contains("/tall/starter/") and str(sk.get_meta("hh_body", "")) in ["man", "woman"] else null
	if not enabled or src == "":
		var had := sk.get_children()
		s.add(sk, slot, role, skin_hex)
		if refit != null:
			refit.settle(s, sk.get_children().filter(func(c): return not c in had), sk)
		return
	var sig := _skeleton_sig(sk)
	var k := "piece|%s|%s|%s|%s|%s|%s" % [s.resource_path, slot, role, skin_hex, sig, src]
	if s.resource_path.contains("/basics/"):
		k += "|" + str(sk.get_meta("hh_body", ""))   # (a basic piece is cut for the body it goes on)
	if refit != null:
		k += "|%s %d %s" % [sk.get_meta("hh_body"), refit.V, source_hash(REFIT)]
	var t := Time.get_ticks_usec()
	if asked != null and not skeletons.has(sig):
		skeletons[sig] = skeleton_numbers(sk)
	var ps := _kept(k, k.replace(sig, _shipped_sig(sk, sig)))
	if ps != null:
		_attach(ps, sk)
		hits += 1
		kept_ms += (Time.get_ticks_usec() - t) / 1000.0
		return
	var kids := sk.get_children()
	if _never.has(k):
		s.add(sk, slot, role, skin_hex)
		if refit != null:
			refit.settle(s, sk.get_children().filter(func(c): return not c in kids), sk)
		return
	var before := _state(sk)
	var metas := {}
	for m in sk.get_meta_list():
		var v = sk.get_meta(m)
		metas[m] = v.duplicate(true) if (v is Array or v is Dictionary) else v   # (an Array a piece appends to)
	_scan(s)
	s.add(sk, slot, role, skin_hex)
	built_ms += (Time.get_ticks_usec() - t) / 1000.0
	var added: Array = sk.get_children().filter(func(c): return not c in kids)
	if refit != null:
		refit.settle(s, added, sk)
	for c in added:
		_one_shaders(c)
	var after := _state(sk, kids)
	if after != before:
		_never[k] = "changed what was there: " + _first_diff(before, after)   # (the bones, or nodes already on it)
		return
	var keep := _pack(added, sk, metas)
	if keep == null:
		_never[k] = "can't pack: " + why
		return
	_save(k, keep)
	misses += 1


# The head's hull (where a crown sits), kept like a piece: some heads make it from their whole head mesh. `which`: "hull",
# or "worn_hull" for a crown that lies on the head (Characters.crown_hull).
static func hull(s: Script, which := "hull") -> PackedVector3Array:
	var src := _src(s)
	if not enabled or src == "":
		return s.call(which)
	var k := "%s|%s|%s" % [which, s.resource_path, src]
	var p := _path(k, "hull")
	if asked != null:
		asked[k] = p.get_file()
	if _scenes.has(k):
		return _scenes[k]
	for at in [_shipped_path(k, "hull"), p]:
		if at == "" or not FileAccess.file_exists(at):
			continue
		var f := FileAccess.open(at, FileAccess.READ)
		var v = f.get_var() if f != null else null
		if v is PackedVector3Array:
			_scenes[k] = v
			_files[k] = at
			return v
	var h: PackedVector3Array = s.call(which)
	_scenes[k] = h
	if _dir():
		var f := FileAccess.open(p, FileAccess.WRITE)
		if f != null and f.store_var(h):
			_files[k] = p
	return h


# A crown or a pair of wings (whatever `make` returns), kept under `what` (the things that decide it) and the sources
# that draw it (`src`, from source_hash / crown_hash). Returns a new node either way.
static func node(what: String, src: String, make: Callable, hint: Script = null) -> Node3D:
	if not enabled or src == "":
		return make.call()
	var k := "node|%s|%s" % [what, src]
	var t := Time.get_ticks_usec()
	var ps := _kept(k)
	if ps != null:
		var n := ps.instantiate() as Node3D
		_restore(n)
		_one_shaders(n)
		hits += 1
		kept_ms += (Time.get_ticks_usec() - t) / 1000.0
		return n
	if hint != null:
		_scan(hint)
	var made = make.call()
	built_ms += (Time.get_ticks_usec() - t) / 1000.0
	if not (made is Node3D):
		return made
	_one_shaders(made)
	if not _never.has(k):
		var keep := _pack_root(made)
		if keep == null:
			_never[k] = true
		else:
			_save(k, keep)
			misses += 1
	return made


# The hash a skin script's pieces are kept under: its source and everything it loads ("" = not known: don't keep).
static func source_hash(path: String) -> String:
	if _hash.has(path):
		return _hash[path]
	var h := live_hash(path)
	if h == "":
		h = str(_hashes().get(path, ""))
	_hash[path] = h
	return h


# The hash of the crowns characters.gd builds itself (halos, the team horns): its crown code and horn_crowns.gd.
static func crown_hash() -> String:
	return source_hash("crowns")


# ---------------- hashes ----------------

# Worked out from the sources ("" in a released game, where there are none to read).
static func live_hash(path: String) -> String:
	var WP = load(WP_PATH)
	var files := {}
	var code := PackedStringArray()
	if path == "crowns":
		if not FileAccess.file_exists(WP.CHARACTERS_PATH):
			return ""
		var chars: String = WP._source(WP.CHARACTERS_PATH)
		for c in WP.CROWN_CODE:
			code.append(WP._chunk(chars, c))
		WP._follow(WP.HORNS_PATH, files)
	else:
		if path == "" or not FileAccess.file_exists(path):
			return ""
		WP._follow(path, files, is_own_set(path))
		if files.is_empty():
			return ""   # (a path _follow won't read)
	var names := files.keys()
	names.sort()
	var all := PackedStringArray(["piece cache %d" % VERSION, Engine.get_version_info()["string"]])
	for n in names:
		all.append(n)
		all.append(WP._source(n))
	all.append_array(code)
	return "\n".join(all).sha1_text()


# The owner-only set's scripts: their pieces come with the game and are kept like any other (body_pack.gd own_looks), but no other
# skin is hashed with them, and they are never baked.
static func is_own_set(path: String) -> bool:
	return path.begins_with(load(WP_PATH).OWN_SET)


# Every path whose pieces may be kept: each tall skin's script, those of the horns on the Horn Mill, and "crowns" (what
# tools/make_piece_hashes writes, and tests/test_piece_cache.gd compares).
static func every_path() -> Array:
	var Characters = load("res://scripts/characters.gd")
	Characters.check_tall()
	var out := ["crowns"]
	for n in Characters.TALL:
		var p := str(Characters.TALL[n])
		if p != "" and not p in out and source_hash(p) != "":
			out.append(p)
	var Horns = load("res://scripts/horn_mill_horns.gd")
	for kind in Horns.KINDS:
		if source_hash(Horns.source(kind)) != "":
			out.append(Horns.source(kind))
	return out


static func _hashes() -> Dictionary:
	if _table == null:
		_table = load(HASHES_PATH).HASHES if ResourceLoader.exists(HASHES_PATH) else {}
	return _table


static func _src(s: Script) -> String:
	return source_hash(s.resource_path) if s != null and s.resource_path != "" else ""


# ---------------- keeping a piece ----------------

# The skeleton as a piece is built on: every bone's name, parent and rest, and the women's narrowed shoulders.
static func _skeleton_sig(sk: Skeleton3D) -> String:
	var parts := PackedStringArray([str(sk.get_meta("tall_narrow", 0.0))])
	for i in sk.get_bone_count():
		var r := sk.get_bone_rest(i)
		parts.append("%s>%d %s %s %s %s" % [sk.get_bone_name(i), sk.get_bone_parent(i), _v(r.origin), _v(r.basis.x),
				_v(r.basis.y), _v(r.basis.z)])
	return "\n".join(parts).md5_text()



# The same skeleton as numbers: [names and parents, the narrowing and every rest].
static func skeleton_numbers(sk: Skeleton3D) -> Array:
	var names := PackedStringArray()
	var nums := PackedFloat32Array([sk.get_meta("tall_narrow", 0.0)])
	for i in sk.get_bone_count():
		names.append("%s>%d" % [sk.get_bone_name(i), sk.get_bone_parent(i)])
		var r := sk.get_bone_rest(i)
		for v in [r.origin, r.basis.x, r.basis.y, r.basis.z]:
			nums.append_array(PackedFloat32Array([v.x, v.y, v.z]))
	return ["\n".join(names), nums]


static func _v(v: Vector3) -> String:
	return "%.4f,%.4f,%.4f" % [v.x, v.y, v.z]


# What a piece must leave alone: the bones and everything already on the skeleton.
static func _state(sk: Skeleton3D, only = null) -> String:
	var parts := PackedStringArray([_skeleton_sig(sk)])
	var kids: Array = only if only != null else sk.get_children()
	for c in kids:
		_node_state(c, parts)
	return "\n".join(parts)


static func _node_state(n: Node, parts: PackedStringArray) -> void:
	var line := "%s %d" % [n.name, n.get_child_count()]
	if n is Node3D:
		line += " %s %s" % [n.visible, n.transform]
	if n is MeshInstance3D:
		line += " %d %d %d" % [n.mesh.get_instance_id() if n.mesh else 0,
				n.material_override.get_instance_id() if n.material_override else 0, n.skin.get_instance_id() if n.skin else 0]
	parts.append(line)
	for c in n.get_children():
		_node_state(c, parts)


static func _first_diff(a: String, b: String) -> String:
	var x := a.split("\n")
	var y := b.split("\n")
	for i in min(x.size(), y.size()):
		if x[i] != y[i]:
			return "%s -> %s" % [x[i].left(160), y[i].left(160)]
	return "%d vs %d lines" % [x.size(), y.size()]


# The nodes a piece added, as a scene (null: can't be kept). The nodes go back where they were.
static func _pack(added: Array, sk: Skeleton3D, metas_before: Dictionary) -> PackedScene:
	var root := Node3D.new()
	root.name = "Piece"
	var skin = (sk.get_meta("tall_skin") if sk.has_meta("tall_skin") else null)
	var metas := {}
	for m in sk.get_meta_list():
		if m == &"tall_skin":
			continue
		var v = sk.get_meta(m)
		var was = metas_before.get(m)
		if metas_before.has(m) and typeof(was) == typeof(v) and was == v:
			continue
		var keep = v
		if v is Array and was is Array and v.size() > was.size() and v.slice(0, was.size()) == was:
			keep = {"@append": v.slice(was.size())}   # (added to a list an earlier piece started: the mouth's parts)
		var enc = _enc(keep, roots_of(added))
		if enc is Dictionary and enc.has("@fail"):
			why = "skeleton meta %s: %s" % [m, enc["@fail"]]
			return null
		metas[m] = enc
	root.set_meta("pc_metas", metas)
	root.set_meta("pc_new_skin", not metas_before.has(&"tall_skin") and skin != null)
	var ok := true
	var owners := {}
	for c in added:
		sk.remove_child(c)
		root.add_child(c)
	for n in root.find_children("*", "", true, false):
		owners[n] = n.owner
		n.owner = root
		if n is MeshInstance3D and skin != null and n.skin == skin:
			n.set_meta("pc_ts", true)
		if not _keep_vars(n, root):
			ok = false
			why = "script variables of %s: %s" % [n.name, why]
		if n.scene_file_path != "":
			ok = false
			why = "%s is an instanced scene" % n.name
	var ps: PackedScene = null
	if ok:
		_stamp(root)
		ps = PackedScene.new()
		if ps.pack(root) != OK:
			ps = null
			_unstamp()
	for n in owners:
		n.owner = owners[n]
		if n.has_meta("pc_ts"):
			n.remove_meta("pc_ts")
		if n.has_meta("pc_vars"):
			n.remove_meta("pc_vars")
		if n.has_meta("pc_inner"):
			n.remove_meta("pc_inner")
	for c in root.get_children():
		root.remove_child(c)
		sk.add_child(c)
	root.free()
	return ps


# A crown or wings as a scene (its own root).
static func _pack_root(n: Node3D) -> PackedScene:
	var all: Array = [n] + n.find_children("*", "", true, false)
	var owners := {}
	var ok := true
	for x in all:
		if x == n:
			continue
		owners[x] = x.owner
		x.owner = n
	for x in all:
		if not _keep_vars(x, n) or (x != n and x.scene_file_path != ""):
			ok = false
	var ps: PackedScene = null
	if ok:
		_stamp(n)
		ps = PackedScene.new()
		if ps.pack(n) != OK:
			ps = null
			_unstamp()
	for x in owners:
		x.owner = owners[x]
	for x in all:
		if x.has_meta("pc_vars"):
			x.remove_meta("pc_vars")
		if x.has_meta("pc_inner"):
			x.remove_meta("pc_inner")
	return ps


# A scripted node's script variables (a scene keeps only exported ones), into a meta; false if one can't be kept. A
# script made inside another (a skin's inner `class Sway`) can't be saved in a scene: which one it was is kept instead.
static func _keep_vars(n: Node, root: Node) -> bool:
	var s: Script = n.get_script()
	if s == null:
		return true
	if s.resource_path == "":
		if not _inner.has(s):
			why = "%s's script is made in code and not found in its skin script" % n.name
			return false
		n.set_meta("pc_inner", _inner[s])
	var vars := {}
	for p in n.get_property_list():
		if not (p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE) or (p["usage"] & PROPERTY_USAGE_STORAGE):
			continue
		var enc = _enc(n.get(p["name"]), [root])
		if enc is Dictionary and enc.has("@fail"):
			why = "%s: %s" % [p["name"], enc["@fail"]]
			return false
		vars[p["name"]] = enc
	if not vars.is_empty():
		n.set_meta("pc_vars", vars)
	return true


static func roots_of(added: Array) -> Array:
	return added


# A value as a scene can keep it: nodes inside the piece as {"@node": path from the piece}, random number generators by
# seed and state; {"@fail": why} for anything else that isn't a resource.
static func _enc(v, roots: Array):
	if v is Node:
		for r in roots:
			if v == r or (r as Node).is_ancestor_of(v):
				return {"@node": [roots.find(r), str((r as Node).get_path_to(v))]}
		return {"@fail": "a node outside the piece (%s)" % v.name}
	if v is RandomNumberGenerator:
		return {"@rng": [v.seed, v.state]}
	if v is Object:
		return v if v is Resource or v == null else {"@fail": "a %s" % v.get_class()}
	if v is Array:
		var out := []
		for x in v:
			var e = _enc(x, roots)
			if e is Dictionary and e.has("@fail"):
				return e
			out.append(e)
		return out
	if v is Dictionary:
		var out := {}
		for k in v:
			var e = _enc(v[k], roots)
			if e is Dictionary and e.has("@fail"):
				return e
			out[k] = e
		return out
	return v


static func _dec(v, roots: Array):
	if v is Dictionary:
		if v.has("@node") and v.size() == 1:
			var r: Node = roots[int(v["@node"][0])] if int(v["@node"][0]) < roots.size() else null
			return r.get_node_or_null(NodePath(str(v["@node"][1]))) if r != null else null
		if v.has("@rng") and v.size() == 1:
			var g := RandomNumberGenerator.new()
			g.seed = v["@rng"][0]
			g.state = v["@rng"][1]
			return g
		var out := {}
		for k in v:
			out[k] = _dec(v[k], roots)
		return out
	if v is Array:
		return (v as Array).map(func(x): return _dec(x, roots))
	return v


static func _restore(root: Node) -> void:
	for n in [root] + root.find_children("*", "", true, false):
		if n.has_meta("pc_inner"):
			var inner := _inner_script(n.get_meta("pc_inner"))
			n.remove_meta("pc_inner")
			if inner != null:
				n.set_script(inner)
		if n.has_meta("pc_vars"):
			var vars: Dictionary = n.get_meta("pc_vars")
			n.remove_meta("pc_vars")
			for name in vars:
				var v = _dec(vars[name], [root])
				var cur = n.get(name)
				if cur is Array and v is Array and (cur as Array).is_typed():
					(cur as Array).assign(v)
				elif cur is Dictionary and v is Dictionary and (cur as Dictionary).is_typed():
					(cur as Dictionary).assign(v)
				else:
					n.set(name, v)


# ---------------- scripts made inside skin scripts ----------------

static var _inner := {}   # an inner class -> [its outer script's path, [constant names down to it]]


# Notes every inner class of a script and of the scripts it holds as constants (two levels), so a node running one
# can be put back.
static func _scan(s: Script, depth := 0, path := "", chain := [], seen := {}) -> void:
	if s == null or depth > 3:
		return
	if path == "":
		path = s.resource_path
		if path == "" or int(seen.get(path, 9)) <= depth:   # (met before, but further down: what it holds wasn't looked at then)
			return
		seen[path] = depth
	var cm: Dictionary = s.get_script_constant_map()
	for name in cm:
		var v = cm[name]
		if not (v is GDScript):
			continue
		if (v as GDScript).resource_path == "":
			if not _inner.has(v):
				_inner[v] = [path, chain + [name]]
			_scan(v, depth + 1, path, chain + [name], seen)
		elif depth < 2:
			_scan(v, depth + 1, "", [], seen)


static func _inner_script(e: Array) -> Script:
	var s = load(str(e[0]))
	for name in e[1]:
		if s == null:
			return null
		s = (s as Script).get_script_constant_map().get(name)
	return s as Script


# A kept piece put on a skeleton.
static func _attach(ps: PackedScene, sk: Skeleton3D) -> void:
	var root := ps.instantiate()
	_restore(root)
	_one_shaders(root)
	var metas: Dictionary = root.get_meta("pc_metas", {})
	for m in metas:
		var v = _dec(metas[m], root.get_children())
		if v is Dictionary and v.has("@append") and v.size() == 1:
			if sk.has_meta(m) and sk.get_meta(m) is Array:
				(sk.get_meta(m) as Array).append_array(v["@append"])   # (the same list, as the pieces after it expect)
			else:
				sk.set_meta(m, v["@append"])
		else:
			sk.set_meta(m, v)
	var skin = (sk.get_meta("tall_skin") if sk.has_meta("tall_skin") else null)
	for n in root.find_children("*", "MeshInstance3D", true, false):
		if n.has_meta("pc_ts"):
			n.remove_meta("pc_ts")
			if skin == null:
				skin = n.skin
				sk.set_meta("tall_skin", skin)
			n.skin = skin
	for c in root.get_children():
		root.remove_child(c)
		c.owner = null
		sk.add_child(c)
		for d in c.find_children("*", "", true, false):
			d.owner = null
	root.free()


# Shaders made in code: one Shader per code, whoever made it (a loaded piece brings its own copy).
static func _one_shaders(root: Node) -> void:
	for n in [root] + root.find_children("*", "GeometryInstance3D", true, false):
		if not (n is GeometryInstance3D):
			continue
		_one_mat(n.material_override)
		_one_mat(n.material_overlay)
		if n is MeshInstance3D:
			_unpath(n.mesh)
			_unpath(n.skin)
			for i in n.get_surface_override_material_count():
				_one_mat(n.get_surface_override_material(i))
			if n.mesh != null:
				for i in n.mesh.get_surface_count():
					_one_mat(n.mesh.surface_get_material(i))
		elif n is MultiMeshInstance3D and n.multimesh != null and n.multimesh.mesh != null:
			for i in n.multimesh.mesh.get_surface_count():
				_one_mat(n.multimesh.mesh.surface_get_material(i))


static func _one_mat(m: Material, depth := 0) -> void:
	if m == null or depth > 4:
		return
	_unstamp_one(m)   # (a loaded one: its values back from the meta)
	_unpath(m)
	if m is ShaderMaterial:
		_unpath(m.shader)
		for u in (uniforms(m.shader) if m.shader != null else []):
			var t = m.get_shader_parameter(u["name"])
			if t is Resource:
				_unpath(t)
	if m is ShaderMaterial and m.shader != null and m.shader.resource_path == "":
		var code: String = m.shader.code
		var one: Shader = _shaders.get(code)
		if one == null:
			_shaders[code] = m.shader
		elif one != m.shader:
			# (a new shader drops the material's values: carried across)
			var vals := {}
			for u in uniforms(m.shader):
				vals[u["name"]] = m.get_shader_parameter(u["name"])
			m.shader = one
			for n in vals:
				if vals[n] != null:
					m.set_shader_parameter(n, vals[n])
	_one_mat(m.next_pass, depth + 1)


# A shader's uniforms, asked of the RenderingServer once per shader and code. The answer comes from the main thread, so
# from the body builder's thread every ask waits for the next frame of the main loop (Dec 17: 6.9 ms an ask at 144 Hz;
# a body's pieces asked once or twice per material: a few hundred asks, seconds of waiting).
static var _uniforms := {}   # shader instance id -> [code hash, the list]
static var _uniforms_mx := Mutex.new()


static func uniforms(sh: Shader) -> Array:
	if sh == null:
		return []
	var id := sh.get_instance_id()
	var h := sh.code.hash()
	_uniforms_mx.lock()
	var e = _uniforms.get(id)
	_uniforms_mx.unlock()
	if e != null and e[0] == h:
		return e[1]
	var list := sh.get_shader_uniform_list()
	_uniforms_mx.lock()
	_uniforms[id] = [h, list]
	_uniforms_mx.unlock()
	return list


# A resource loaded from a kept piece is named after its file ("user://body_cache/....scn::id"); a piece built later
# that shares it (the mouth's material, a leg cut from a loaded body) would then be saved pointing into that file.
static func _unpath(r: Resource) -> void:
	if r != null and (r.resource_path.begins_with("user://") or r.resource_path.begins_with(shipped)):
		r.resource_path = ""


# ---------------- on disk ----------------

static func _path(k: String, ext := "scn") -> String:
	return dir + k.sha1_text() + "." + ext


static func _dir() -> bool:
	if not _dir_ok:
		_dir_ok = DirAccess.make_dir_recursive_absolute(dir) == OK or DirAccess.dir_exists_absolute(dir)
	return _dir_ok


# (`ship`: the key it was shipped under, where that differs)
static func _kept(k: String, ship := "") -> PackedScene:
	var p := _path(k)
	if asked != null:
		asked[k] = p.get_file()
	if _scenes.has(k):
		return _scenes[k]
	var sp := _shipped_path(ship if ship != "" else k)
	if sp != "":
		var got = ResourceLoader.load(sp, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE)
		if got is PackedScene and got.can_instantiate():
			_scenes[k] = got
			_files[k] = sp
			from_shipped += 1
			return got
	if not FileAccess.file_exists(p):
		return null
	var ps = ResourceLoader.load(p, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE)
	if not (ps is PackedScene) or not ps.can_instantiate():
		DirAccess.remove_absolute(p)
		return null
	_scenes[k] = ps
	_files[k] = p
	return ps


# Lets go of what was kept in memory since `had` (a copy of _scenes) and can be read from its file again: after a look
# built only to have its pieces on disk (body_builder.gd `_warm_up`), which would sit in video memory until the game closes.
static func let_go(had: Dictionary) -> void:
	for k in _scenes.keys():
		if not had.has(k) and FileAccess.file_exists(_files.get(k, "")):
			_scenes.erase(k)


# ---------------- the pieces that come with the game ----------------

static var _ship_index = null     # {"skeletons": sig -> skeleton_numbers()}, {} when none came with this game
static var _ship_sigs := {}       # a skeleton's sig here -> its sig where the pieces were built


# The shipped file for this key, or "".
static func _shipped_path(k: String, ext := "scn") -> String:
	if not use_shipped or _index().is_empty():
		return ""
	var p := shipped + k.sha1_text() + "." + ext
	return p if FileAccess.file_exists(p) else ""


static func _index() -> Dictionary:
	if _ship_index == null:
		_ship_index = {}
		if FileAccess.file_exists(shipped + SHIPPED_INDEX):
			var f := FileAccess.open(shipped + SHIPPED_INDEX, FileAccess.READ)
			var v = f.get_var() if f != null else null
			if v is Dictionary and int(v.get("version", 0)) == VERSION:
				_ship_index = v
	return _ship_index


# The skeleton's sig is its rests written with four decimals. The release is built on Linux and mostly played on Windows,
# where a rest may come out a hair different (or as -0.0000): a skeleton within SAME of a shipped one is that one.
const SAME := 0.0002

static func _shipped_sig(sk: Skeleton3D, sig: String) -> String:
	if not use_shipped:
		return sig
	if _ship_sigs.has(sig):
		return _ship_sigs[sig]
	var out := sig
	var known: Dictionary = _index().get("skeletons", {})
	if not known.is_empty() and not known.has(sig):
		var mine := skeleton_numbers(sk)
		for s in known:
			if known[s][0] == mine[0] and _near(known[s][1], mine[1]):
				out = s
				break
	_ship_sigs[sig] = out
	return out


static func _near(a: PackedFloat32Array, b: PackedFloat32Array) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if absf(a[i] - b[i]) > SAME:
			return false
	return true


static var saved_keys := []   # (this run: for tools)

static func _save(k: String, ps: PackedScene) -> void:
	saved_keys.append(k.left(120))
	_scenes[k] = ps
	if not _dir():
		return
	var p := _path(k)
	# (this game's own half-made file: the builders of tools/make_body_pack.gd share a folder, and two of them at the same piece wrote
	# into one file, which came out damaged. Dec 30)
	var tmp := p + ".%d.part.scn" % OS.get_process_id()
	var ok := ResourceSaver.save(ps, tmp, ResourceSaver.FLAG_COMPRESS) == OK
	_unstamp()
	if ok and DirAccess.rename_absolute(tmp, p) == OK:
		_files[k] = p
	else:
		DirAccess.remove_absolute(tmp)


# Godot's scene saver drops some shader values as it saves (a Color given to a vec3 uniform, Dec 10: from the file AND
# from the material itself, so a body built fresh lost its skin colour the moment it was kept). Each material's values
# ride along in a meta, and are put back after saving and after loading.
static var _stamped := []


static func _stamp(root: Node) -> void:
	_stamped.clear()
	for m in _materials(root):
		if not (m is ShaderMaterial) or m.shader == null:
			continue
		var vals := {}
		for u in uniforms(m.shader):
			var v = m.get_shader_parameter(u["name"])
			if v != null:
				vals[u["name"]] = v
		m.set_meta("pc_params", vals)
		_stamped.append(m)


static func _unstamp() -> void:
	for m in _stamped:
		_unstamp_one(m)
	_stamped.clear()


static func _unstamp_one(m: Material) -> void:
	if m == null or not m.has_meta("pc_params"):
		return
	var vals: Dictionary = m.get_meta("pc_params")
	m.remove_meta("pc_params")
	for n in vals:
		m.set_shader_parameter(n, vals[n])


# Every material a piece draws with (overrides, overlays, surfaces, next passes).
static func _materials(root: Node) -> Array:
	var out := []
	for n in [root] + root.find_children("*", "GeometryInstance3D", true, false):
		if not (n is GeometryInstance3D):
			continue
		var ms := [n.material_override, n.material_overlay]
		if n is MeshInstance3D:
			for i in n.get_surface_override_material_count():
				ms.append(n.get_surface_override_material(i))
			if n.mesh != null:
				for i in n.mesh.get_surface_count():
					ms.append(n.mesh.surface_get_material(i))
		elif n is MultiMeshInstance3D and n.multimesh != null and n.multimesh.mesh != null:
			for i in n.multimesh.mesh.get_surface_count():
				ms.append(n.multimesh.mesh.surface_get_material(i))
		while not ms.is_empty():
			var m = ms.pop_back()
			if m != null and not m in out:
				out.append(m)
				if m.next_pass != null:
					ms.append(m.next_pass)
	return out


# ---------------- warm looks (body_builder.gd `warm`) ----------------

const WARM_FILE := "warm.txt"
static var _warm = null   # look key -> true, for the skins' sources as they are now
static var _warm_sig := ""


# Has this look been built with every piece kept, for the skins' sources as they are now?
static func is_warm(k: String) -> bool:
	_read_warm()
	return _warm.has(k)


static func set_warm(k: String) -> void:
	_read_warm()
	if _warm.has(k) or not _dir():
		return
	_warm[k] = true
	var fresh := not FileAccess.file_exists(dir + WARM_FILE)
	var f := FileAccess.open(dir + WARM_FILE, FileAccess.WRITE if fresh else FileAccess.READ_WRITE)
	if f == null:
		return
	if fresh:
		f.store_line(_warm_sig)
	f.seek_end()
	f.store_line(k.c_escape())


static func _read_warm() -> void:
	if _warm != null:
		return
	_warm = {}
	var all := PackedStringArray()
	for p in every_path():
		all.append("%s=%s" % [p, source_hash(p)])
	_warm_sig = ("%d " % VERSION) + "\n".join(all).md5_text()
	if FileAccess.file_exists(dir + WARM_FILE):
		var lines := FileAccess.get_file_as_string(dir + WARM_FILE).split("\n", false)
		if not lines.is_empty() and lines[0] == _warm_sig:
			for i in range(1, lines.size()):
				_warm[lines[i].c_unescape()] = true
			return
		DirAccess.remove_absolute(dir + WARM_FILE)   # (sources changed since: start again)


# Forget this run's kept pieces (a test, or a tool that changed sources).
static func forget() -> void:
	_scenes.clear()
	_files.clear()
	_never.clear()
	_hash.clear()
	_table = null
	_warm = null
	_dir_ok = false
	_ship_index = null
	_ship_sigs.clear()
