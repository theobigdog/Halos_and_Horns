# Maps with one of everything a map can be built from, for those who have to go through all of it: the release's list of looks (make_shader_pack.gd: so that a map
# somebody built themselves is made ready in the menu as well), and the test that a piece off the disk is the one its script builds (tests/test_map_same.gd -- --all).
extends RefCounted

const MapData = preload("res://scripts/map_data.gd")
const LightDim = preload("res://scripts/light_dim.gd")
const LOT := 150        # on one map
const APART := 4.0
const MOST_LOOKS := 64


# Every kind of building and small thing with each look it has, every model in its own colours and in the last of the four Appearances. `also`: the kinds of ground,
# the props and all the simple pieces too.
static func pieces(main: Node, also := false) -> Array:
	var out := []
	for k: String in main.HollowBuildings.KINDS:
		_looks(out, {"type": "building", "kind": k, "size": [1, 1, 1]})
	for id: String in main.Models.ids():
		for look in [0, 3]:
			out.append({"type": "model", "model": id, "look": look, "size": [1, 1, 1]})
	if also:
		for i in main.GroundBlock.KINDS.size():
			out.append({"type": "ground", "look": i, "size": [3, 0.3, 3]})
		for k: String in main.PropLib.type_names():
			out.append({"type": "prop", "prop": k})
		for t: String in ["window", "bouncy", "bouncy_once", "bouncy_super"]:
			_looks(out, {"type": t, "size": [1, 1, 1]})
		for t: String in ["block", "cylinder", "sidewalk", "ice", "water", "light", "portal"]:
			out.append({"type": t, "size": [2, 0.3, 2]})
		out.append_array(_choices(main, out))
	return out


# What a builder can choose beside the look, where it takes another shader (Dec 31: every piece tried with every choice there is, on every setting; nothing else
# did): a lamp's own brightness, an Appearance on paving, a row gone to seed, the darkhouse's flames, a pool deep enough to swim in, water that is deep, waded in or still.
static func _choices(main: Node, them: Array) -> Array:
	var out := []
	for p: Dictionary in them:
		if LightDim.takes(p):
			out.append(p.merged({"bright": 3}))
		elif p["type"] == "ground":
			var kind: String = main.GroundBlock.KINDS.keys()[p["look"]]
			if main.GroundBlock.takes_wear(kind):
				out.append(p.merged({"wear": 1}))
			if main.GroundBlock.takes_rough(kind):
				out.append(p.merged({"rough": true}))
	out.append({"type": "building", "kind": "darkhouse", "beam": "flame"})
	for look in 2:
		out.append({"type": "building", "kind": "resort_pool", "look": look, "size": [1, 4, 1]})
	for w: Dictionary in [{"depth": 2.0}, {"flow": -1}, {"flow": -1, "depth": 2.0}, {"depth": 2.0, "wade": true}]:
		out.append(w.merged({"type": "water", "size": [3, 0.06, 3]}))
	return out


# One of each look: a number too high is taken down to the last one there is as a map is read.
static func _looks(out: Array, p: Dictionary) -> void:
	var had := {}
	for look in MOST_LOOKS:
		var one := p.duplicate(true)
		one["look"] = look
		var m := MapData.empty_map("one")
		m["pieces"].append(_put(one.duplicate(true), 0))
		var its: Array = MapData.clean(m)["pieces"].filter(func(q): return q["type"] == p["type"])
		var is_now: int = its[0].get("look", 0) if not its.is_empty() else 0
		if had.has(is_now):
			return
		had[is_now] = true
		out.append(one)


static func _put(p: Dictionary, i: int) -> Dictionary:
	p["pos"] = [(i % 13) * APART - 24.0, 0.0, (i / 13) * APART - 24.0]
	p["rot"] = [0, 0, 0]
	return p


# Written as map files `<start>0.json` and so on -> their names. `also`: each with other surroundings, all there are among them.
static func files(main: Node, start: String, also := false) -> Array:
	var them := pieces(main, also)
	var out := []
	while not them.is_empty():
		var m := MapData.empty_map("Catalog %d" % out.size())
		if also:
			m["backdrop"] = MapData.BACKDROPS[-1 - out.size() % MapData.BACKDROPS.size()]   # (the last ones first: a trial may have only a few of these maps)
		for i in mini(LOT, them.size()):
			m["pieces"].append(_put(them.pop_back(), i))
		var to := "%s%d.json" % [start, out.size()]
		DirAccess.make_dir_recursive_absolute(to.get_base_dir())
		var f := FileAccess.open(to, FileAccess.WRITE)
		f.store_string(JSON.stringify(m))
		f.close()
		out.append(to)
	return out
