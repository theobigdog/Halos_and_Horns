# Ash Island with a dead forest on it (a draft: it writes a map file of its own, the one in maps/ stays as it is).
#   godot --headless -s res://tools/new_maps/ash_forest.gd        maps/ash_island.json -> tools/new_maps/ash_island_forest.json
# Everything the map has stays where it is, but some of the flame grass turns into cinder grass: whatever doesn't grow by
# the lava. In GROVES it puts dead trees, fallen trunks, stumps and burnt undergrowth, clear of the paths, the starts, the props
# and one another (GAP, so nobody is held between two of them), always the same ones (its dice have a seed).
# Every number is a first guess.
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const FROM := "res://maps/ash_island.json"
const TO := "res://tools/new_maps/ash_island_forest.json"

# (Dec 24: the trees are Ash Island's own burnt ones, ash_wood.gd; the first draft borrowed the lava swamp's)
# where a grove is, how far it reaches, and what stands in it: tall snags, split hollow trunks, leaning trees, stumps, fallen trunks
const GROVES := [
	["behind the demons' start", Vector2(9.0, -31.6), 6.5, [1, 1, 2, 1, 1]],
	["between the Darkhouse and the path", Vector2(-10.0, -19.8), 6.4, [1, 2, 1, 1, 1]],
	["inside the west ring", Vector2(-19.0, 1.6), 8.6, [2, 1, 2, 1, 1]],
	["the graveyard's edge", Vector2(-19.5, 16.6), 6.4, [1, 1, 1, 1, 0]],
	["the smithy", Vector2(-11.0, 19.2), 5.0, [1, 1, 0, 1, 0]],
	["the stone tree's court", Vector2(-0.6, 8.6), 5.2, [0, 0, 0, 2, 1]],
	["the east court", Vector2(19.0, -8.0), 6.6, [1, 1, 2, 1, 1]],
	["the north-east shelf", Vector2(25.0, -10.0), 5.4, [1, 0, 1, 1, 0]],
	["south-east", Vector2(28.0, 15.0), 6.4, [1, 0, 1, 1, 0]],
	["by the angels' start", Vector2(7.0, 25.0), 6.4, [1, 1, 1, 1, 1]],
	["the west shoulder", Vector2(-29.0, -9.0), 5.4, [1, 0, 0, 1, 0]],
	["the north path", Vector2(14.0, -26.6), 6.0, [1, 0, 1, 1, 0]],
]
# how much room each takes: [kind, how far its trunk and the high part of its roots reach (m), smallest and largest size, Appearances]
const TREES := [["charred_snag", 0.85, 0.85, 1.12, [0, 0, 1]], ["charred_hollow", 1.1, 0.92, 1.08, [0, 0, 1]], ["charred_leaning", 0.7, 0.85, 1.2, [0, 0, 1]],
		["charred_stump", 0.75, 0.7, 1.05, [0, 1, 2]], ["charred_fallen", 0.42, 0.85, 1.05, [0, 1]]]
const GAP := 1.0            # between any two things that stop you
const OFF_PATH := 0.5       # from the path and the lava
const OFF_EDGE := 1.3        # from the island's edge
const OFF_START := 5.0
const OFF_PROP := 0.9
const LOG := [-2.6, 3.1]     # a fallen trunk along its own x, at size 1: its root plate, its snapped end
const PLATE := 1.05          # ...and how far the roots stand out to its sides
const HALF := 42.0

var rng := RandomNumberGenerator.new()
var map := {}
var path := []               # cells of the path, of the lava, of the island
var lava := []
var land := []
var solids := []             # [where, how far it reaches, how it's turned]: boxes and rounds
var props := []
var starts := []
var added := []


func _initialize() -> void:
	rng.seed = 160
	map = JSON.parse_string(FileAccess.get_file_as_string(FROM))
	for p: Dictionary in map["pieces"]:
		match p["type"]:
			"ground":
				var rows: PackedStringArray = str(p["cells"]).split("/")
				if int(p["look"]) == 63:
					path = rows
				elif int(p["look"]) == 64:
					lava = rows
				else:
					land = rows
			"prop":
				props.append(_xz(p))
			"angel_spawn", "demon_spawn":
				starts.append(_xz(p))
			"building":
				_note(p)
	var grass := _grass()
	var count := {}
	for k: int in [4, 0, 1, 2, 3]:      # (in every grove what needs the most room goes first: the fallen trunks)
		var named: String = TREES[k][0]
		for g: Array in GROVES:
			for i in g[3][k]:
				if _stand(g, k):
					count[named] = int(count.get(named, 0)) + 1
				else:
					print("no room for %s: %s" % [named, g[0]])
	var plants := _undergrowth()
	map["name"] = "Ash Island (dead forest, draft)"
	map["pieces"].append_array(added)
	FileAccess.open(TO, FileAccess.WRITE).store_string(JSON.stringify(map))
	print("%s; flame grass turned into cinder grass: %d, kept: %d; undergrowth %s; %d pieces in all" % [count, grass[0], grass[1], plants, map["pieces"].size()])
	quit()


func _xz(p: Dictionary) -> Vector2:
	return Vector2(p["pos"][0], p["pos"][2])


func _note(p: Dictionary) -> void:
	var size := {"slab_mound_small": Vector2(3.0, 2.6), "slab_mound_large": Vector2(6.5, 5.5), "slab_ledge_low": Vector2(5, 3.5), "slab_ledge_mid": Vector2(5, 3.5),
			"slab_ledge_high": Vector2(5.5, 4), "stone_pillar_leaning": Vector2(3, 3), "stone_tree": Vector2(9, 9), "darkhouse": Vector2(17.5, 15.5)}
	if not size.has(p["kind"]):
		return
	var s: float = p["size"][0] if p.has("size") else 1.0
	solids.append([_xz(p), size[p["kind"]] * 0.5 * s, deg_to_rad(p["rot"][1]) if p.has("rot") else 0.0, 0.0])


# How far a spot is from the nearest thing that stops you.
func _room(at: Vector2) -> float:
	var best := 99.0
	for s: Array in solids:
		var q := (at - (s[0] as Vector2)).rotated(float(s[2]))
		var d := q.abs() - (s[1] as Vector2)
		best = minf(best, Vector2(maxf(d.x, 0), maxf(d.y, 0)).length() + minf(maxf(d.x, d.y), 0.0) - float(s[3]))
	return best


func _cell(rows: Array, at: Vector2) -> bool:
	var i := int((at.x + HALF) * 2.0)
	var j := int((at.y + HALF) * 2.0)
	return j >= 0 and j < rows.size() and i >= 0 and i < str(rows[j]).length() and str(rows[j])[i] != "0"


# Whether any cell within `r` of a spot is (or, with `want` false, isn't) one of these.
func _near(rows: Array, at: Vector2, r: float, want := true) -> bool:
	var n := int(ceilf(r / 0.4))
	for i in range(-n, n + 1):
		for j in range(-n, n + 1):
			var o := Vector2(i, j) * 0.4
			if o.length() <= r and _cell(rows, at + o) == want:
				return true
	return false


func _clear(at: Vector2, reach: float, gap := GAP) -> bool:
	if _near(land, at, reach + OFF_EDGE, false) or _near(path, at, reach + OFF_PATH) or _near(lava, at, reach + 0.3):
		return false
	for s: Vector2 in starts:
		if s.distance_to(at) < reach + OFF_START:
			return false
	for p: Vector2 in props:
		if p.distance_to(at) < reach + OFF_PROP:
			return false
	return _room(at) > reach + gap


func _piece(kind: String, at: Vector2, y: float, rot: Vector3, size: float, look := 0) -> void:
	added.append({"type": "building", "kind": kind, "look": look, "pos": [snappedf(at.x, 0.001), snappedf(y, 0.001), snappedf(at.y, 0.001)], "rot": [snappedf(rot.x, 0.1), snappedf(rot.y, 0.1), snappedf(rot.z, 0.1)],
			"size": [snappedf(size, 0.001), snappedf(size, 0.001), snappedf(size, 0.001)]})


func _stand(g: Array, k: int) -> bool:
	var t: Array = TREES[k]
	for tries in 4000:
		var at: Vector2 = g[1] + Vector2.from_angle(rng.randf() * TAU) * float(g[2]) * sqrt(rng.randf())
		var size := rng.randf_range(t[2], t[3])
		var reach := float(t[1]) * size
		var look: int = t[4][rng.randi() % t[4].size()]
		var turn := rng.randf() * TAU
		if k < 4:
			if not _clear(at, reach):
				continue
			_piece(t[0], at, -0.02, Vector3(0, rad_to_deg(turn), 0), size, look)
			solids.append([at, Vector2.ZERO, 0.0, reach])
			return true
		# a fallen one: its middle at `at`, its snapped end along `d`
		var d := Vector2.from_angle(turn)
		var fits := _clear(at + d * LOG[0] * size, PLATE * size)
		for i in 7:
			fits = fits and _clear(at + d * lerpf(LOG[0], LOG[1], i / 6.0) * size, reach)
		if not fits:
			continue
		_piece(t[0], at, -0.02, Vector3(0, -rad_to_deg(turn), 0), size, look)
		solids.append([at + d * LOG[0] * size, Vector2.ZERO, 0.0, PLATE * size])
		for i in 7:
			solids.append([at + d * lerpf(LOG[0], LOG[1], i / 6.0) * size, Vector2.ZERO, 0.0, reach])
		return true
	return false


# The flame grass that isn't by the lava turns into clumps of cinder grass: [how many turned, how many stayed].
func _grass() -> Array:
	var out := [0, 0]
	var keep := []
	for p: Dictionary in map["pieces"]:
		if not str(p.get("kind", "")).begins_with("flame_grass"):
			keep.append(p)
			continue
		var at := _xz(p)
		var by := 0
		for i in 25:
			by += int(_cell(lava, at + Vector2(i % 5 - 2, i / 5 - 2) * 0.45))
		if by >= 10:
			keep.append(p)
			out[1] += 1
			continue
		out[0] += 1
		var long: float = 1.2 if p["kind"] == "flame_grass_strip" else 0.6
		var a: float = deg_to_rad(p["rot"][1]) if p.has("rot") else 0.0
		for i in 4:
			var o := Vector2(rng.randf_range(-long, long), rng.randf_range(-0.45, 0.45)).rotated(-a)
			if _room(at + o) < 0.05:   # (inside a rock)
				continue
			_piece("evil_grass_tall" if i == 0 else "evil_grass", at + o, -0.02, Vector3(0, rng.randf() * 360.0, 0), rng.randf_range(1.2, 1.75))
	map["pieces"] = keep
	return out


# Burnt undergrowth: cinder grass thick in the groves and at the trees' feet, reeds and creepers here and there.
func _undergrowth() -> Dictionary:
	var out := {}
	var spots := []
	for g: Array in GROVES:
		var n := int(float(g[2]) * 3.4)
		for i in n:
			spots.append(g[1] + Vector2.from_angle(rng.randf() * TAU) * float(g[2]) * 1.15 * pow(rng.randf(), 0.6))
	for p: Dictionary in added.duplicate():
		if str(p["kind"]).begins_with("charred"):
			for i in 3:
				spots.append(_xz(p) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.7, 1.7))
	for at: Vector2 in spots:
		if _near(land, at, 0.7, false) or _near(path, at, 0.45) or _near(lava, at, 0.2) or _room(at) < 0.12:
			continue
		var ok := true
		for p: Vector2 in props:
			ok = ok and p.distance_to(at) > 0.75
		for p: Vector2 in starts:
			ok = ok and p.distance_to(at) > 3.0
		if not ok:
			continue
		var dice := rng.randf()
		var kind := "evil_grass"
		if dice > 0.965:
			kind = "evil_bush_small"
		elif dice > 0.93:
			kind = "evil_weed"
		elif dice > 0.90:
			kind = "evil_fingers"
		elif dice > 0.87:
			kind = "evil_grass_giant"
		elif dice > 0.76:
			kind = "evil_grass_tall"
		var n := 1 if kind in ["evil_bush_small", "evil_weed", "evil_fingers"] else 2
		for i in n:
			_piece(kind, at + Vector2(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3)) * i, -0.02, Vector3(0, rng.randf() * 360.0, 0), rng.randf_range(1.05, 1.7))
			out[kind] = int(out.get(kind, 0)) + 1
	return out
