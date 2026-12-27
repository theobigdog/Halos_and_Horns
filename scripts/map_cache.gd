# The slow parts of map pieces, kept on disk once made (Dec 20: the freezes behind the loading screen, and a guest standing
# still while the host's map was built).
#
# Nearly every building, model and ground piece is made in code, and its script keeps what it made (meshes, collision
# shapes) in a static dictionary for the rest of the run: the first rubble heap takes 3 s, the second none. Here those
# dictionaries' new entries go to user://map_cache after a piece is made, and are put back before that piece is made in
# a later run. The scripts themselves know nothing of it and still put the piece together, materials and all, exactly as
# for a second copy; an entry that isn't there, can't be kept or can't be read is simply made as before.
#
#   var node := MapCache.piece(p, func(): return ...make it...)       (main._piece_node: every map piece goes through it)
#
# A file is one piece as the map asks for it (kind, look, size, colour...; not where it stands). Its name hashes that,
# the graphics settings the scripts look at, and `version()`: the scripts' own sources when run from source, the game file
# itself in a released game, so an update starts over. It ends with a checksum: a damaged or half-written file is
# dropped. Meshes are kept as the engine holds them (ArrayMesh "_surfaces"), so they come back bit for bit;
# tests/test_map_same.gd compares maps built fresh, on the worker and from disk, part by part.
# cache_guard.gd trims the folder (unused 30 days, over 256 MB).
extends RefCounted

const Graphics = preload("res://scripts/graphics.gd")
const Models = preload("res://scripts/models.gd")

const FORMAT := 1
const SLOW_MS := 8.0          # a piece made quicker than this isn't worth a file

# The dictionaries: script (without folder and .gd) -> its static vars. Only ones whose key says all
# that decides the value, and whose making leaves nothing else behind (models._cores does:
# town_buildings.gd `mark`; so does flora.gd: where the sunflowers' heads turn).
const STORES := {
	"refined_models": ["_cache"],
	"hollow_buildings": ["_cache"],
	"models": ["_faces", "_shapes"],
	"tavern": ["_cache"], "log_lodge": ["_cache"],
	"ground_block": ["_edge_cache", "_extras", "_meshes"],
	"privacy_fence": ["_cache"],
	"holy_houses": ["_meshes", "_slumped", "_thatch", "_orn"],
	"perf": ["_split_cache"],
	"trees": ["_cache"],
	"bakery": ["_cache"],
	"music_store": ["_cache"],
	"den_skull": ["_cache"],
	"disco": ["_cache"],
	"carousel": ["_figures"],
	"classic_props": ["_cache"],
	"lost_pieces": ["_cache"],                   # kind, look, size
	"lost_props": ["_cache"],                    # the prop's name
	"crooked_crypt": ["_cache", "_skull_cache", "_fine_cache"],
	"chapel_dress": ["_cache"],
}
# Of this one only what these make (what the key starts with): vehicles.gd notes where the plates go as it builds, which a
# kept mesh would skip. (home_, fb_, fl_: finish_home.gd, finish_banners.gd, finish_land.gd. What the hills write in their
# survey as they build, only that build reads.)
const REFINED := ["village_a:", "vb_", "s_", "m_", "d_", "f_", "k_", "watertower_", "home_", "fb_", "fl_"]
# The ruin's walls settle where its heap of stones lies, for its dressing and its other looks too (ruin_house.gd `heap`):
# kept alone, the stones drawn weren't the ones you bump into.
const NOT := ["ruin_"]
# Materials are never kept: an entry that holds one keeps its name, and the script is asked for it: [script, var, function].
const MATERIALS := [
	["house_kit", "_dmats", "dmat"],
	["refined_village_a", "_mats", "_mat"],
	["ground_block", "_edge_mats", "_edge_mat"],
	["holy_houses", "_mats", "_mat"],
	["holy_houses/lantern_kit", "_mats", "material"],
	["evil_flora", "_mats", "material"],
	["foam_bank", "_mats", "material"],
	["border_cottages", "_mats", "material"],
	["border_rough", "_mats", "material"],
	["privacy_fence", "_mats", "material"],
	["finish2_b16", "_edges", "edge_material"],
]
# ...or there is one of it, and a function that gives it.
const ONE_MATERIAL := [["ground_block", "_tufts_mat"], ["ground_block", "_plants_mat"], ["ground_block", "_flowers_mat"],
	["ground_block", "_stones_mat"], ["ground_block", "_clods_mat"], ["ground_block", "_timber_mat"], ["flora", "material"], ["edgings_holy", "material"], ["flora_meadow", "_tuft_mat"], ["trees", "_birch_bark"],
	["world_border", "material"], ["world_border_heaven", "material"], ["world_border_hell", "material"], ["cobweb", "material"], ["curbs", "mat"]]

static var enabled := DisplayServer.get_name() != "headless" and not ("-s" in OS.get_cmdline_args() or "--script" in OS.get_cmdline_args())
static var dir := "user://map_cache/"
static var hits := 0          # (this run) pieces put back from disk...
static var misses := 0        # ...and written to it
static var why := {}          # what couldn't be kept: "script._var: reason" -> how many
static var _tried := {}       # piece key -> true: read (or found missing) this run
static var _version := ""
static var _scripts := {}


static func piece(p: Dictionary, make: Callable) -> Variant:
	if not enabled:
		return make.call()
	var k := key(p)
	var was := {}
	if not _tried.has(k):
		_tried[k] = true
		was = _sizes()
		_read(k)
		var had := _sizes()
		var t := Time.get_ticks_usec()
		var node = make.call()
		if (Time.get_ticks_usec() - t) / 1000.0 >= SLOW_MS and _sizes() != had:   # (what was read is kept with what was missing, Dec 25: the file
			_keep(k, was)                                                        # used to hold the new alone, and the rest was made again next time)
		return node
	return make.call()


# What the piece is, wherever it stands.
static func key(p: Dictionary) -> String:
	var q := p.duplicate()
	for n in ["pos", "rot", "id", "group", "power", "by"]:
		q.erase(n)
	return JSON.stringify([q, Graphics.quality, Models.smooth_on, Models.grime_on, Models.festive], "", true)


static func version() -> String:
	if _version == "":
		var all := PackedStringArray([str(FORMAT), Engine.get_version_info()["string"]])
		if OS.has_feature("template"):
			var exe := OS.get_executable_path()
			all.append("%s %d %d" % [ProjectSettings.get_setting("application/config/version", ""), FileAccess.get_size(exe), FileAccess.get_modified_time(exe)])
		else:
			_sources("res://scripts", all)
		_version = "\n".join(all).sha1_text()
	return _version


static func _sources(d: String, into: PackedStringArray) -> void:
	for n in DirAccess.get_files_at(d):
		if n.ends_with(".gd"):
			into.append(n + FileAccess.get_md5(d.path_join(n)))
	for n in DirAccess.get_directories_at(d):
		if not n in ["tall", "sara", "auras"]:   # (characters)
			_sources(d.path_join(n), into)


static func _path(k: String) -> String:
	return dir + (version() + k).sha1_text() + ".piece"


static func _script(n: String) -> GDScript:
	if not _scripts.has(n):
		_scripts[n] = load("res://scripts/%s.gd" % n)
	return _scripts[n]


static func _sizes() -> Dictionary:
	var out := {}
	for n: String in STORES:
		for v: String in STORES[n]:
			out[n + "." + v] = (_script(n).get(v) as Dictionary).size()
	return out


# ---------------- writing ----------------

static func _keep(k: String, was: Dictionary) -> void:
	var w := {"res": [], "ids": {}}
	var entries := []
	for n: String in STORES:
		for v: String in STORES[n]:
			var d: Dictionary = _script(n).get(v)
			var from: int = was[n + "." + v]
			if d.size() <= from:
				continue
			for x in d.keys().slice(from):
				if d[x] is Material or d[x] == null:
					continue
				_entry(n, v, x, d, w, entries)
	if entries.is_empty():
		return
	if not DirAccess.dir_exists_absolute(dir) and DirAccess.make_dir_recursive_absolute(dir) != OK:
		return
	var body := var_to_bytes([entries, w["res"]])
	var packed := body.compress(FileAccess.COMPRESSION_ZSTD)
	var p := _path(k)
	var tmp := p + ".part%d" % OS.get_process_id()
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return
	f.store_64(body.size())
	f.store_64(packed.size())
	f.store_buffer(packed)
	f.store_buffer(_sum(packed))
	var ok := f.get_error() == OK
	f.close()
	if ok and DirAccess.rename_absolute(tmp, p) == OK:
		misses += 1
	else:
		DirAccess.remove_absolute(tmp)


static func _sum(b: PackedByteArray) -> PackedByteArray:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_MD5)
	h.update(b)
	return h.finish()


static func _entry(n: String, v: String, x, d: Dictionary, w: Dictionary, entries: Array) -> bool:
	for e in entries:
		if e[0] == n and e[1] == v and typeof(e[3]) == typeof(x) and e[3] == x:
			return true
	if n == "refined_models" and not REFINED.any(func(s): return str(x).begins_with(s)) \
			or n == "hollow_buildings" and NOT.any(func(s): return str(x).begins_with(s)):
		return false
	# (a key that is a mesh's instance id, alone or leading a string, means nothing in another run: it is kept as "that mesh")
	var id := _id_in(x)
	var kk = x
	if id != 0:
		var at := _where(instance_from_id(id))
		if at.is_empty() or not _entry(at[0], at[1], at[2], _script(at[0]).get(at[1]), w, entries) or not w["ids"].has(id):
			_no(n, v, "about a mesh kept nowhere")
			return false
		kk = {"@id": w["ids"][id], "rest": str(x).substr(str(id).length()) if x is String else null}
	var had: int = w["res"].size()
	var val = _enc(d[x], w)
	if val is Dictionary and val.has("@no"):
		w["res"].resize(had)
		for i in w["ids"].keys():
			if w["ids"][i] >= had:
				w["ids"].erase(i)
		_no(n, v, val["@no"])
		return false
	entries.append([n, v, kk, x, val])
	return true


static func _no(n: String, v: String, because) -> void:
	var s := "%s.%s: %s" % [n, v, because]
	why[s] = why.get(s, 0) + 1


static func _id_in(x) -> int:
	var s := str(x)
	if not (x is int or x is String) or s.length() < 16:
		return 0
	var i := 1 if s.begins_with("-") else 0
	while i < s.length() and s[i] >= "0" and s[i] <= "9":
		i += 1
	if i < 16:
		return 0
	var id := s.left(i).to_int()
	return id if is_instance_id_valid(id) else 0


# The kept dictionary entry that holds this mesh: [script, var, key], or [].
static func _where(o: Object) -> Array:
	for n: String in STORES:
		for v: String in STORES[n]:
			var d: Dictionary = _script(n).get(v)
			for x in d:
				if _holds(d[x], o):
					return [n, v, x]
	return []


static func _holds(v, o: Object) -> bool:
	if v is Object:
		return v == o
	if v is Array:
		for x in v:
			if (x is Object or x is Array or x is Dictionary) and _holds(x, o):
				return true
	elif v is Dictionary:
		for x in v.values():
			if (x is Object or x is Array or x is Dictionary) and _holds(x, o):
				return true
	return false


# A value as plain data: resources go in w["res"] once each and are pointed at by number. {"@no": why} if it can't be kept.
static func _enc(v, w: Dictionary):
	match typeof(v):
		TYPE_OBJECT:
			if v == null:
				return null
			return _enc_res(v, w)
		TYPE_ARRAY:
			var out := []
			for x in v:
				var e = _enc(x, w)
				if e is Dictionary and e.has("@no"):
					return e
				out.append(e)
			return {"@a": out, "t": (v as Array).get_typed_builtin()} if (v as Array).is_typed() else out
		TYPE_DICTIONARY:
			var out := {}
			for x in v:
				if x is Object:
					return {"@no": "keyed by an object"}
				var e = _enc(v[x], w)
				if e is Dictionary and e.has("@no"):
					return e
				out[x] = e
			return {"@d": out}
		TYPE_CALLABLE, TYPE_SIGNAL, TYPE_RID:
			return {"@no": "a %s" % type_string(typeof(v))}
	return v


static func _enc_res(o: Object, w: Dictionary):
	var id := o.get_instance_id()
	if w["ids"].has(id):
		return {"@r": w["ids"][id]}
	var e = null
	if o is Material:
		e = _material_name(o)
		if e == null:
			return {"@no": "a material of its own (%s)" % (o.shader.code.md5_text().left(6) if o is ShaderMaterial else o.get_class())}
	elif o.get_script() != null or not o is Resource:
		return {"@no": "a %s" % o.get_class()}
	elif o is ArrayMesh:
		if o.get_blend_shape_count() > 0:
			return {"@no": "blend shapes"}
		var surfaces := []
		for s: Dictionary in o.get("_surfaces"):
			var c := s.duplicate()
			var m = c.get("material")
			c.erase("material")
			var me = null
			if m != null:   # (a walk-in's surface is named after its material: "m12")
				var num := str(c.get("name", ""))
				if num.begins_with("m") and num.substr(1).is_valid_int() and _script("hollow_buildings")._mat(int(num.substr(1)), Graphics.quality <= 0) == m:
					me = {"hb": int(num.substr(1))}
				else:
					me = _enc(m, w)
			if me is Dictionary and me.has("@no"):
				return me
			surfaces.append([c, me])
		e = {"mesh": surfaces, "name": o.resource_name}
	elif o is MultiMesh:
		var me = _enc(o.mesh, w)
		if me is Dictionary and me.has("@no"):
			return me
		e = {"multi": [o.transform_format, o.use_colors, o.use_custom_data, o.instance_count, o.visible_instance_count, o.custom_aabb, o.buffer], "of": me}
	elif o is Shape3D or o is PrimitiveMesh:
		var vals := {}
		for p in o.get_property_list():
			if p["usage"] & PROPERTY_USAGE_STORAGE and not p["name"] in ["resource_path", "resource_name", "resource_local_to_scene", "resource_scene_unique_id", "script"]:
				var x = _enc(o.get(p["name"]), w)
				if x is Dictionary and x.has("@no"):
					return x
				vals[p["name"]] = x
		e = {"plain": o.get_class(), "vals": vals}
	else:
		return {"@no": "a %s" % o.get_class()}
	w["ids"][id] = w["res"].size()
	w["res"].append(e)
	return {"@r": w["ids"][id]}


static func _material_name(o: Material):
	if o.resource_path.begins_with("res://"):
		return {"file": o.resource_path}
	for m: Array in MATERIALS:
		var d: Dictionary = _script(m[0]).get(m[1])
		var x = d.find_key(o)
		if x != null and _script(m[0]).call(m[2], x) == o:
			return {"mat": [m[0], m[2], x]}
	if o is ShaderMaterial and o.get_shader_parameter("leaf") != null and o.get_shader_parameter("solid") != null:
		var args := [float(o.get_shader_parameter("leaf")), bool(o.get_shader_parameter("solid"))]
		if _script("classic_props").clump_mat(args[0], args[1]) == o:   # (a leafy mass)
			return {"args": ["classic_props", "clump_mat", args]}
	if o is StandardMaterial3D and o.vertex_color_use_as_albedo:
		var args := [Color.WHITE, float("%.4f" % o.roughness), float("%.4f" % o.metallic)]
		if _script("refined_models")._cache.has("paint_%s_%s_%s" % [args[0].to_html(), args[1], args[2]]) and _script("refined_models")._paint(args[0], args[1], args[2]) == o:
			return {"args": ["refined_models", "_paint", args]}
	for m: Array in ONE_MATERIAL:
		if _script(m[0]).call(m[1]) == o:
			return {"one": m}
	return null


# ---------------- reading ----------------

static func _read(k: String) -> void:
	var p := _path(k)
	if not FileAccess.file_exists(p):
		return
	var data = _load(p)
	if data == null:
		DirAccess.remove_absolute(p)   # (damaged: made again)
		return
	hits += 1
	var live := []        # the file's resources, as they are in this run
	live.resize((data[1] as Array).size())
	for e: Array in data[0]:
		var d: Dictionary = _script(e[0]).get(e[1])
		var x = e[2]
		if x is Dictionary and x.has("@id"):
			var o = _live(int(x["@id"]), data[1], live)
			if o == null:
				continue
			x = o.get_instance_id() if x["rest"] == null else str(o.get_instance_id()) + str(x["rest"])
		if d.has(x):
			_match(d[x], e[4], live)   # (made or read already: the entries about its meshes are about those)
			continue
		var v = _dec(e[4], data[1], live)
		if v is Dictionary and v.has("@no"):
			continue
		d[x] = v


static func _load(p: String):
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null or f.get_length() < 32:
		return null
	var size := f.get_64()
	var packed_size := f.get_64()
	if packed_size != f.get_length() - 32 or size <= 0 or size > 1 << 30:
		return null
	var packed := f.get_buffer(packed_size)
	if f.get_buffer(16) != _sum(packed):
		return null
	var data = bytes_to_var(packed.decompress(size, FileAccess.COMPRESSION_ZSTD))
	return data if data is Array and data.size() == 2 else null


static func _match(v, e, live: Array) -> void:
	if e is Dictionary:
		if e.has("@r"):
			if v is Object:
				live[int(e["@r"])] = v
		elif e.has("@d") and v is Dictionary:
			for x in e["@d"]:
				if v.has(x):
					_match(v[x], e["@d"][x], live)
		elif e.has("@a") and v is Array:
			_match(v, e["@a"], live)
	elif e is Array and v is Array and e.size() == v.size():
		for i in e.size():
			_match(v[i], e[i], live)


static func _dec(e, res: Array, live: Array):
	if e is Array:
		var out := []
		for x in e:
			var v = _dec(x, res, live)
			if v is Dictionary and v.has("@no"):
				return v
			out.append(v)
		return out
	if e is Dictionary:
		if e.has("@r"):
			var o = _live(int(e["@r"]), res, live)
			return o if o != null else {"@no": true}
		if e.has("@d"):
			var out := {}
			for x in e["@d"]:
				var v = _dec(e["@d"][x], res, live)
				if v is Dictionary and v.has("@no"):
					return v
				out[x] = v
			return out
		if e.has("@a"):
			var v = _dec(e["@a"], res, live)
			return Array(v, e["t"], &"", null) if v is Array else v
	return e


static func _live(i: int, res: Array, live: Array):
	if live[i] != null:
		return live[i]
	var e: Dictionary = res[i]
	var o = null
	if e.has("file"):
		o = load(e["file"])
	elif e.has("mat"):
		o = _script(e["mat"][0]).call(e["mat"][1], e["mat"][2])
	elif e.has("args"):
		o = _script(e["args"][0]).callv(e["args"][1], e["args"][2])
	elif e.has("one"):
		o = _script(e["one"][0]).call(e["one"][1])
	elif e.has("mesh"):
		var surfaces := []
		for s: Array in e["mesh"]:
			var c: Dictionary = s[0]
			if s[1] != null:
				c["material"] = _script("hollow_buildings")._mat(int(s[1]["hb"]), Graphics.quality <= 0) if s[1].has("hb") else _dec(s[1], res, live)
				if not c["material"] is Material:
					return null
			surfaces.append(c)
		o = ArrayMesh.new()
		o.set("_surfaces", surfaces)
		o.resource_name = e["name"]
	elif e.has("multi"):
		var mesh = _dec(e["of"], res, live) if e["of"] != null else null
		if mesh is Dictionary:
			return null
		var m: Array = e["multi"]
		o = MultiMesh.new()
		o.transform_format = m[0]
		o.use_colors = m[1]
		o.use_custom_data = m[2]
		o.mesh = mesh
		o.instance_count = m[3]
		o.visible_instance_count = m[4]
		o.custom_aabb = m[5]
		if m[3] > 0:
			o.buffer = m[6]
	elif e.has("plain"):
		o = ClassDB.instantiate(e["plain"])
		for n in e["vals"]:
			var v = _dec(e["vals"][n], res, live)
			if v is Dictionary and v.has("@no"):
				return null
			o.set(n, v)
	live[i] = o
	return o
