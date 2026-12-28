# The roads that leave a map, for the "Heavenly countryside" scenery to carry on (haven_scenery.gd, Dec 27): "When a road transitions
# from asphalt to gold, could you keep the width the same (so if it had a sidewalk on either side when it was asphalt, it should
# continue the same ...). If it only had one sidewalk, please keep it that way."
# `leaving(pieces, half)` reads them off the map's own pieces; `drawn_for(half)` are the three the scenery was drawn for, for a map
# whose roads all stay inside it. A road out is a Dictionary:
#   at    where the map's own last tile ends, the middle of the road (x, z)      dir   which way it goes on, one meter long
#   w     half its tiles' width (4.5 as they come)                               y, tall   how high its tiles stand, how much taller they are made
#   tint  its color, or null                                                    lane  which of the scenery's own lanes it goes on as, or -1
#   walks the sidewalks beside it, none, one or two: {off: its middle, from the road's (+ along `x`), wide, foot, high, end: how far
#         past `at` the map's own goes, kind: the ground kind, wear: its Appearance, tint}
#   x     across the road, always toward +x or +z                                 out   how far the outermost thing on either side reaches
# Only roads made of the city's road pieces are found, flat on the ground, at any angle to the edge up to 60 degrees or so.
extends RefCounted

const City = preload("res://scripts/refined_city.gd")
const GroundBlock = preload("res://scripts/ground_block.gd")
const Models = preload("res://scripts/models.gd")

const N := Vector2(0, -1)
const S := Vector2(0, 1)
const E := Vector2(1, 0)
const W := Vector2(-1, 0)
# which of a tile's own sides a road goes on from (refined_city.gd `_runs` has the kerbs)
const OPEN := {"city/road_straight": [N, S], "city/road_straight_crossing": [N, S], "city/road_crossing_end": [N, S], "city/road_crossing_plain": [N, S],
		"city/road_crossing_plain_end": [N, S], "city/road_corner": [E, S], "city/road_corner_curved": [E, S], "city/road_junction": [N, E, S, W],
		"city/road_tsplit": [N, E, S]}
const WALKED := ["sidewalk", "concrete", "paving", "crazy", "cobbles", "pavers", "marble", "granite"]   # (ground kinds a sidewalk is made of)
const MOST := 6            # roads carried on
const APART := 21.0        # their gates' middles are at least this far from each other: a pier's width and a bit
const SHORT := 1.5         # a road that stops this close to the edge still leaves
const MOST_TILES := 3000   # a map's road tiles looked at (a town over the whole of the largest map has 2,000)
const MOST_ENDS := 600     # ...and those of their ends that lie out at the edge


static func leaving(pieces: Array, half: float, ring: float) -> Array:
	var tiles := []      # [middle, its own x, its own z (as long as half the tile), tint, y, tall]
	var ends := []       # [the tile, where, which way, half the width]
	for p in pieces:
		if typeof(p) != TYPE_DICTIONARY or p.get("type", "") != "model" or not OPEN.has(p.get("model", "")):
			continue
		var pos := _v3(p.get("pos"), Vector3.ZERO)
		var rot := _v3(p.get("rot"), Vector3.ZERO)
		var sc := _v3(p.get("size"), Vector3.ONE)
		if absf(pos.y) > 0.5 or absf(angle_difference(0.0, deg_to_rad(rot.x))) > 0.02 or absf(angle_difference(0.0, deg_to_rad(rot.z))) > 0.02:
			continue   # (a bridge, or one tipped over)
		var turn := -deg_to_rad(rot.y)
		var step := Models.row_step(p["model"], sc)
		var step2 := Models.row_step2(p["model"], sc)
		var col = Color(str(p["color"])) if p.has("color") else null
		for i in maxi(int(p.get("repeat", 1)), 1):
			for j in maxi(int(p.get("repeat2", 1)), 1):
				if tiles.size() >= MOST_TILES:
					break
				var o := step * i + step2 * j
				var mid := Vector2(pos.x, pos.z) + Vector2(o.x, o.z).rotated(turn)
				var t := [mid, Vector2(City.HALF * sc.x, 0).rotated(turn), Vector2(0, City.HALF * sc.z).rotated(turn), col, pos.y, sc.y]
				tiles.append(t)
				for d: Vector2 in OPEN[p["model"]]:
					var arm: Vector2 = t[1] * d.x + t[2] * d.y
					if absf(d.x) > 0.5:
						ends.append([t, mid + arm, arm.normalized(), City.HALF * sc.z])
					else:
						ends.append([t, mid + arm, arm.normalized(), City.HALF * sc.x])
	var found := []
	var looked := 0
	for e: Array in ends:
		var at: Vector2 = e[1]
		var dir: Vector2 = e[2]
		var gone := _past(at, half)
		if gone < -SHORT or gone > ring - 8.0 or dir.dot(_wall(at)) < 0.5:
			continue
		looked += 1
		if looked > MOST_ENDS:
			break
		if tiles.any(func(t: Array) -> bool: return t[0] != e[0][0] and _on(t, at + dir)):
			continue   # (the next tile takes it on)
		if found.any(func(f: Dictionary) -> bool: return (f["at"] as Vector2).distance_to(at) < 2.0):
			continue
		var x := _across(dir)
		found.append({"at": at, "dir": dir, "x": x, "w": e[3], "y": e[0][4], "tall": e[0][5], "tint": e[0][3], "lane": -1})
	var told := drawn_for(half)
	for f: Dictionary in found:
		for l: Dictionary in told:
			if (f["dir"] as Vector2).dot(l["dir"]) > 0.998 and absf(((f["at"] as Vector2) - l["at"]).dot(l["x"])) < 4.0 * half / 52.0:
				f["lane"] = l["lane"]
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _order(a) < _order(b))
	var out := []
	for f: Dictionary in found:
		var g: Vector2 = f["at"] + f["dir"] * (ring - _past(f["at"], half)) / (f["dir"] as Vector2).dot(_wall(f["at"]))
		if out.size() < MOST and not out.any(func(o: Dictionary) -> bool: return g.distance_to(o["g"]) < APART):
			f["g"] = g
			f["walks"] = _walks(pieces, f["at"], f["dir"], f["x"], f["w"], half)
			out.append(finish(f))
	return out


# The scenery's own lanes first, in their order, then round the map: the same on every screen, whatever order the pieces are in.
static func _order(f: Dictionary) -> float:
	return float(f["lane"]) if f["lane"] >= 0 else 100.0 + snappedf(fposmod((f["at"] as Vector2).angle(), TAU), 0.0001)


static func finish(f: Dictionary) -> Dictionary:
	f["out"] = f["w"]
	for w: Dictionary in f["walks"]:
		f["out"] = maxf(f["out"], absf(w["off"]) + float(w["wide"]) * 0.5)
	return f


# The three roads of the map it was drawn for (places on a map of half-size 52, moved in or out with the map's size).
static func drawn_for(half: float) -> Array:
	var k := half / 52.0
	var tint := Color("#c1bbbb")
	var slabs := {"wide": 1.75, "foot": 0.08, "high": 0.24, "kind": "sidewalk", "wear": 0, "tint": Color.WHITE}
	return [
		finish({"at": Vector2(-15.265 * k, -(half + 11.51)), "dir": N, "x": E, "w": 4.5, "y": 0.0, "tall": 1.0, "tint": tint, "lane": 0,
				"walks": [_with(slabs, {"off": -5.375, "end": 0.2}), _with(slabs, {"off": 5.37, "end": 0.44})]}),
		finish({"at": Vector2(-(half + 12.41), -23.015 * k), "dir": W, "x": S, "w": 4.5, "y": 0.0, "tall": 1.0, "tint": tint, "lane": 1,
				"walks": [_with(slabs, {"off": -5.365, "end": 0.01})]}),
		finish({"at": Vector2(-(half + 12.77), 21.99 * k), "dir": W, "x": S, "w": 4.5, "y": 0.0, "tall": 1.0, "tint": tint, "lane": 2,
				"walks": [{"off": -5.31, "wide": 1.88, "foot": 0.2, "high": 0.11, "end": -0.07, "kind": "crazy", "wear": 1, "tint": Color.WHITE}]})]


static func _with(a: Dictionary, b: Dictionary) -> Dictionary:
	var c := a.duplicate()
	c.merge(b, true)
	return c


# A long strip of paving along the road's kerb that goes as far as the road does: the farthest out on either side, else the nearest.
static func _walks(pieces: Array, at: Vector2, dir: Vector2, x: Vector2, w: float, half: float) -> Array:
	var best := {}
	for p in pieces:
		if typeof(p) != TYPE_DICTIONARY or p.get("type", "") != "ground":
			continue
		var keys := GroundBlock.KINDS.keys()
		var kind: String = keys[clampi(int(p.get("look", 0)), 0, keys.size() - 1)]
		if not kind in WALKED:
			continue
		var pos := _v3(p.get("pos"), Vector3.ZERO)
		var size := _v3(p.get("size"), Vector3(4, 0.3, 4))
		var turn := -deg_to_rad(_v3(p.get("rot"), Vector3.ZERO).y)
		var along := size.z * 0.5
		var wide := size.x
		var a := absf(Vector2(0, 1).rotated(turn).dot(dir))
		if a < 0.7:
			a = absf(Vector2(1, 0).rotated(turn).dot(dir))
			along = size.x * 0.5
			wide = size.z
		var top := pos.y + size.y
		if a < 0.9986 or wide < 0.6 or wide > 5.0 or top < 0.05 or top > 0.8 or pos.y > 0.4:   # (within 3 degrees of the road's own way)
			continue
		var from := Vector2(pos.x, pos.z) - at
		var off := from.dot(x)
		var gap := absf(off) - wide * 0.5 - w
		var end := from.dot(dir) + along
		if gap < -0.3 or gap > 0.8 or (end < -2.5 and _past(at + dir * end + x * off, half) < -SHORT) or end - along * 2.0 > 1.0:
			continue
		var side := signf(off)
		if not best.has(side) or end > float(best[side]["end"]) + 0.5 or (absf(end - float(best[side]["end"])) <= 0.5 and gap < float(best[side]["gap"])):
			best[side] = {"off": off, "wide": wide, "foot": pos.y, "high": size.y, "end": end, "kind": kind, "gap": gap,
					"wear": int(p.get("wear", 0)), "tint": Color(str(p.get("color", "#ffffff")))}
	var out := []
	for side: float in [-1.0, 1.0]:
		if best.has(side):
			best[side].erase("gap")
			out.append(best[side])
	return out


static func _v3(a, other: Vector3) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2])) if a is Array and a.size() >= 3 else other


static func _across(dir: Vector2) -> Vector2:
	var x := Vector2(-dir.y, dir.x)
	return x if x.x + x.y > 0.0 else -x


static func _past(p: Vector2, half: float) -> float:
	return maxf(absf(p.x), absf(p.y)) - half


# Out of the map by the nearest wall.
static func _wall(p: Vector2) -> Vector2:
	return Vector2(signf(p.x), 0) if absf(p.x) > absf(p.y) else Vector2(0, signf(p.y))


static func _on(tile: Array, p: Vector2) -> bool:
	var d: Vector2 = p - tile[0]
	return absf(d.dot(tile[1])) < (tile[1] as Vector2).length_squared() * 0.98 and absf(d.dot(tile[2])) < (tile[2] as Vector2).length_squared() * 0.98


# How far along `dir` from `at` the line reaches `far` past the edge.
static func to_past(at: Vector2, dir: Vector2, half: float, far: float) -> float:
	var n := _wall(at)
	return (half + far - at.dot(n)) / dir.dot(n)


# `mesh`, standing at `xf`, without what lies nearer than `far` past the wall that `at` leaves by (a road that goes out at a slant is
# cut to the edge: nothing of the scenery comes inside, for it can't be walked on).
static func trimmed(mesh: Mesh, xf: Transform3D, at: Vector2, half: float, far: float) -> ArrayMesh:
	var n2 := _wall(at)
	var n := Vector3(n2.x, 0, n2.y)
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx = arr[Mesh.ARRAY_INDEX]
		var order: PackedInt32Array = idx if idx != null and idx.size() > 0 else PackedInt32Array(range(v.size()))
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(0, order.size(), 3):
			var poly := []   # of [corner, weight of each of the three]
			for q in 3:
				var a := v[order[i + q]]
				var b := v[order[i + (q + 1) % 3]]
				var da := (xf * a).dot(n) - half - far
				var db := (xf * b).dot(n) - half - far
				var wa := Vector3.ZERO
				var wb := Vector3.ZERO
				wa[q] = 1.0
				wb[(q + 1) % 3] = 1.0
				if da >= 0.0:
					poly.append(wa)
				if (da >= 0.0) != (db >= 0.0):
					poly.append(wa.lerp(wb, da / (da - db)))
			for q in range(1, poly.size() - 1):
				for w: Vector3 in [poly[0], poly[q], poly[q + 1]]:
					for part: Array in [[Mesh.ARRAY_NORMAL, "set_normal"], [Mesh.ARRAY_COLOR, "set_color"], [Mesh.ARRAY_TEX_UV, "set_uv"], [Mesh.ARRAY_TEX_UV2, "set_uv2"]]:
						var src = arr[part[0]]
						if src != null and src.size() == v.size():
							st.call(part[1], src[order[i]] * w.x + src[order[i + 1]] * w.y + src[order[i + 2]] * w.z)
					st.add_vertex(v[order[i]] * w.x + v[order[i + 1]] * w.y + v[order[i + 2]] * w.z)
		st.commit(out)
	return out
