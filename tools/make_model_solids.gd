# Writes assets/model_solids.res: a plain solid shape for every structure of the model lists whose drawn one is far too fine to be bumped
# into. A structure used to be solid triangle by triangle, just as drawn: a fire hydrant 7,484 of them (each bolt, each link of its
# chains) within one arm's reach, a stack of crates 8,995. Every step of the physics looks at all of them again and again for a body that
# touches it: up to 0.2 s for one step, and the game stood still that long (Ted, Dec 26: "awful jitter ... on most cars and the fire
# hydrant when we run around them"). So: what is hidden inside goes, bits smaller than a bolt go, and the rest is thinned as far as it stays
# within a couple of centimeters of what is drawn. Baked, so it is the same on every computer and costs nothing in play.
# Run it again after adding or reshaping a structure, and commit the file (tests/test_light_solids.gd says when it is out of date):
#   godot --headless -s res://tools/make_model_solids.gd            (all: a few minutes)
#   ... -- --only=city/firehydrant,city/car_taxi    (those again, the rest kept)      -- --missing    (what is new or changed)      -- --look    (only says what it would do)
# Each: "n" how many triangles it was made from, "v" + "i" the shape. What isn't in it is solid as drawn (models.gd _shape).
extends SceneTree

const Models = preload("res://scripts/models.gd")
const Fewer = preload("res://tools/mesh_fewer.gd")
const OUT := "res://assets/model_solids.res"
const CELL := 0.4            # m: a player's reach is looked at in cells this large (busiest)
const FINE := 220            # this many triangles within reach are too many...
const AIM := 150             # ...and this few are plenty
const SMALL := 0.09          # m, corner to corner: a loose bit smaller than this isn't solid (a bolt, a chain's link)
const OFF := 0.03            # m: how far the shape may lie off what is drawn (all but a few looks in a hundred)
const TOP := 0.036           # m: ...and from above
const NEAR := 0.03           # m: bits closer than this to each other may grow into one
const ERRS := [0.002, 0.003, 0.004, 0.006, 0.008, 0.011, 0.015, 0.02, 0.03]   # m: tried in turn
const ENOUGH := 300          # still more than this within reach: it may go on past OFF and TOP (thin rails and limbs)...
const SHARE := 0.1           # ...as long as no more than this share of the looks is over
const LOOKS := 2400          # ways it is looked at to tell


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var only: PackedStringArray = []
	var look := false
	var missing := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
		look = look or a == "--look"
		missing = missing or a == "--missing"
	var kinds := {}
	if (missing or not only.is_empty()) and ResourceLoader.exists(OUT):
		kinds = (load(OUT) as Resource).get_meta("kinds")
	for id: String in Models.ids():   # (props too: a map may stand one there as scenery)
		if not only.is_empty() and not id in only:
			continue
		var f := Models.faces(id)
		if missing and kinds.has(id) and int(kinds[id]["n"]) == f.size() / 3:
			continue
		var most := busiest(f)
		if most <= FINE:
			kinds.erase(id)
			continue
		var t := Time.get_ticks_msec()
		var made := bake(f)
		var off: Array = made.get("off", [])
		if made.is_empty():
			print("%-40s %6d triangles, %5d within reach: left as it is" % [id, f.size() / 3, most])
			continue
		print("%-40s %6d triangles, %5d within reach -> %4d, %4d (to %.1f cm; off %.1f cm, %.1f from above; %.1f%% of looks over) %d ms" % [id, f.size() / 3, most, made["i"].size() / 3, made["most"], made["err"] * 100.0,
				off[0] * 100.0, off[1] * 100.0, off[2] * 100.0, Time.get_ticks_msec() - t])
		kinds[id] = {"n": f.size() / 3, "v": made["v"], "i": made["i"]}
		if kinds.size() % 10 == 0 and not look:
			_save(kinds)   # (stopped halfway, --missing goes on from here)
	if not look:
		_save(kinds)
	quit()


func _save(kinds: Dictionary) -> void:
	var res := Resource.new()
	res.set_meta("kinds", kinds)
	var err := ResourceSaver.save(res, OUT, ResourceSaver.FLAG_COMPRESS)
	print("%d shapes, %d KB (%s)" % [kinds.size(), FileAccess.get_file_as_bytes(OUT).size() / 1024, error_string(err)])


# The most triangles any body of a person's size could have about it.
static func busiest(f: PackedVector3Array) -> int:
	var grid := {}
	var most := 0
	for i in range(0, f.size() - 2, 3):
		var lo := f[i].min(f[i + 1]).min(f[i + 2])
		var hi := f[i].max(f[i + 1]).max(f[i + 2])
		for x in range(floori((lo.x - 0.36) / CELL), floori((hi.x + 0.36) / CELL) + 1):
			for z in range(floori((lo.z - 0.36) / CELL), floori((hi.z + 0.36) / CELL) + 1):
				for y in range(floori((lo.y - 1.7) / CELL), floori(hi.y / CELL) + 1):
					var k := Vector3i(x, y, z)
					var n: int = grid.get(k, 0) + 1
					grid[k] = n
					most = maxi(most, n)
	return most


static func bake(f: PackedVector3Array) -> Dictionary:
	var real := TriangleMesh.new()
	if not real.create_from_faces(f):
		return {}
	# one point where several meet
	var at := {}
	var v := PackedVector3Array()
	var idx := PackedInt32Array()
	for p in f:
		var k := p.snapped(Vector3.ONE * 0.0005)
		if not at.has(k):
			at[k] = v.size()
			v.append(p)
		idx.append(at[k])
	# which bits hang together, and how large each is
	var up := PackedInt32Array(range(v.size()))
	for i in range(0, idx.size(), 3):
		var a := _root(up, idx[i])
		up[_root(up, idx[i + 1])] = a
		up[_root(up, idx[i + 2])] = a
	var bits := {}
	for i in v.size():
		var r := _root(up, i)
		bits[r] = (bits[r] as AABB).expand(v[i]) if bits.has(r) else AABB(v[i], Vector3.ZERO)
	var box := AABB(v[0], Vector3.ZERO)
	for p in v:
		box = box.expand(p)
	var outs := _ways(40)
	var far := box.size.length() * 1.5
	var kept := PackedInt32Array()
	for i in range(0, idx.size(), 3):
		if idx[i] == idx[i + 1] or idx[i + 1] == idx[i + 2] or idx[i] == idx[i + 2]:
			continue
		if (bits[_root(up, idx[i])] as AABB).size.length() < SMALL:
			continue
		var a := v[idx[i]]
		var b := v[idx[i + 1]]
		var c := v[idx[i + 2]]
		var n := (b - a).cross(c - a)
		if n.length() < 1e-9:
			continue
		n = n.normalized()
		# (seen from outside at all? From its middle and near each corner, on both sides: solids are felt from both)
		var seen := false
		var mid := (a + b + c) / 3.0
		for s: Vector3 in [mid, mid.lerp(a, 0.85), mid.lerp(b, 0.85), mid.lerp(c, 0.85)]:
			for d in outs:
				if real.intersect_segment(s + n * signf(d.dot(n)) * 0.002, s + d * far).is_empty():
					seen = true
					break
			if seen:
				break
		if seen:
			kept.append_array([idx[i], idx[i + 1], idx[i + 2]])
	if kept.is_empty():
		return {}
	var fewer = Fewer.new(v, kept, NEAR)
	var best := {}
	for err: float in ERRS:
		var g: PackedVector3Array = fewer.down_to(err, 60)
		var off := compare(real, g, box)
		if not best.is_empty() and (off.is_empty() or (off[0] > OFF or off[1] > TOP) and (best["most"] <= ENOUGH or off[2] > SHARE)):
			break
		best = {"g": g, "off": off, "most": busiest(g), "err": err}
		if best["most"] <= AIM:
			break
	if best.is_empty():
		return {}
	var out_v := PackedVector3Array()
	var out_i := PackedInt32Array()
	at.clear()
	for p: Vector3 in best["g"]:
		if not at.has(p):
			at[p] = out_v.size()
			out_v.append(p)
		out_i.append(at[p])
	return {"v": out_v, "i": out_i, "off": best["off"], "most": best["most"], "err": best["err"]}


static func _root(up: PackedInt32Array, i: int) -> int:
	while up[i] != i:
		up[i] = up[up[i]]
		i = up[i]
	return i


# n ways to look, evenly all round.
static func _ways(n: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	for k in n:
		var y := 1.0 - 2.0 * (k + 0.5) / n
		var a := k * 2.399963
		out.append(Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y)))
	return out


# How far it lies off what is drawn, looked at from all sides: [nearly everywhere (96 looks in 100), from above (96 in 100), what share of the looks is over]
static func compare(real: TriangleMesh, g: PackedVector3Array, box: AABB) -> Array:
	var thin := TriangleMesh.new()
	if g.size() < 3 or not thin.create_from_faces(g):
		return []
	var rng := RandomNumberGenerator.new()
	rng.seed = 26
	var r := box.size.length()
	var offs := []
	var tops := []
	var over := 0
	var ways := _ways(97)
	for k in LOOKS:
		var top := k % 3 == 0
		var d := Vector3.DOWN if top else ways[k % 97]
		var to := box.position + box.size * Vector3(rng.randf(), rng.randf(), rng.randf())
		var from := to - d * r
		var a := real.intersect_ray(from, d)
		var b := thin.intersect_ray(from, d)
		if a.is_empty() and b.is_empty():
			continue
		var off := 0.0
		if a.is_empty() != b.is_empty():
			off = 0.0 if _near_edge(real, thin, from, d) else 1.0
		else:
			off = absf(((a["position"] as Vector3) - (b["position"] as Vector3)).dot(d))
			if off > OFF and _near_edge(real, thin, from, d):
				off = 0.0
		if off > OFF:
			over += 1
		(tops if top else offs).append(off)
	offs.sort()
	tops.sort()
	return [offs[int(offs.size() * 0.96)] if not offs.is_empty() else 0.0, tops[int(tops.size() * 0.96)] if not tops.is_empty() else 0.0, float(over) / maxi(offs.size() + tops.size(), 1)]


# (beside an edge a hair to one side is a long way further: do the two agree 2 cm to some side of it?)
static func _near_edge(real: TriangleMesh, thin: TriangleMesh, from: Vector3, d: Vector3) -> bool:
	var s := d.cross(Vector3(d.y, d.z, d.x)).normalized()
	var u := d.cross(s)
	var a := real.intersect_ray(from, d)
	for o: Vector3 in [s, -s, u, -u]:
		var b := thin.intersect_ray(from + o * OFF, d)
		if a.is_empty() and b.is_empty():
			return true
		if not a.is_empty() and not b.is_empty() and absf(((a["position"] as Vector3) - (b["position"] as Vector3)).dot(d)) <= OFF:
			return true
	return false
