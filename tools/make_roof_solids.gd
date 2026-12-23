# Writes scripts/roof_solids.gd: what a building draws outside and overhead (eaves, cornices, ledges, awnings, parapet
# caps, ridge boards) that nothing solid stood behind, as thin solid pieces. (Ted, Dec 20: "Props are held up by the same
# things demons are, overhangs included.") Every building is looked at from above on a 5 cm grid, its drawn surfaces
# against its solid ones; what is flat enough to stand on, out of doors, over 2 m up and more than 4 cm above anything
# solid is gathered into sloped rectangles. Run it again after changing a building's roof, and commit what it writes:
#   godot --headless --fixed-fps 60 -s res://tools/make_roof_solids.gd          (-- --kinds=barn,shop for only those)
# Then always run tools/free_roof_solids.gd (same --kinds): it takes out the few pieces that would shut someone in.
# tests/test_eaves.gd says when it is out of date.
extends SceneTree

const ORG := Vector3(300, 0, 300)
const DRAWN := 1 << 19
const CELL := 0.05
const LOW := 2.0         # m: lower than this it is a sill or a step, left as it is
const GAP := 0.13        # m: closer to something solid than this is fine (lapped slates, a moulding)...
const FUSSY := {"tavern": 0.06, "cloister": 0.07, "computer_shop": 0.06}   # ...but for these (the great barrel, tiles laid well clear)
const FLAT := 0.6        # the least upward a surface may face and still be stood on
const SLACK := 0.05     # m: how far a rectangle may be from what is drawn (slates lap by this much)
const KINDS := ["cottage", "townhouse", "shop", "music", "bakery", "classroom", "demon_school", "demon_store", "barn", "tavern", "log_lodge",
		"computer_shop", "pawn_shop", "forge", "laundromat", "crooked_crypt", "cloister", "lighthouse", "darkhouse", "halo_cafe",
		"butcher_shop", "chapel", "den", "ruin",
		"cloud_cottage", "cloud_villa", "cloud_tower", "pearly_gates", "hell_gate",
		"holy_home_a", "hell_home_a", "holy_home_b", "hell_home_b", "holy_blacksmith", "hell_blacksmith", "holy_tavern", "hell_tavern",
		"holy_archery", "hell_archery", "holy_lumbermill", "hell_lumbermill", "holy_barracks", "hell_barracks", "holy_castle", "hell_castle",
		"holy_church", "hell_church", "holy_market", "hell_market", "holy_windmill", "hell_windmill", "holy_watermill", "hell_watermill",
		"holy_well", "hell_well", "holy_cottage", "hell_cottage", "holy_townhouse", "hell_townhouse", "holy_town_a", "hell_town_a",
		"holy_town_c", "hell_town_c", "holy_town_e", "hell_town_e"]

var space: PhysicsDirectSpaceState3D


func _initialize() -> void:
	_run.call_deferred()


# What's drawn (not what moves by a script, or is only light and smoke).
static func faces(n: Node, xf: Transform3D, out: PackedVector3Array) -> void:
	if n is Node3D:
		if not (n as Node3D).visible or n.get_script() != null:
			return
		xf = xf * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		var mi := n as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			var m := mi.get_active_material(s)
			if m is ShaderMaterial and (m as ShaderMaterial).shader != null and ("blend_add" in (m as ShaderMaterial).shader.code or "unshaded" in (m as ShaderMaterial).shader.code):
				continue
			if m is BaseMaterial3D and (m as BaseMaterial3D).shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
				continue
			var a := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			if a[Mesh.ARRAY_INDEX] != null:
				for i: int in a[Mesh.ARRAY_INDEX]:
					out.append(xf * v[i])
			else:
				for p in v:
					out.append(xf * p)
	for c in n.get_children():
		faces(c, xf, out)


func _ray(from: Vector3, to: Vector3, mask: int) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, mask))


# cell -> [[y, normal, how far down to something solid], ...] for everything drawn that could be stood on out of doors.
func gaps(f: PackedVector3Array) -> Dictionary:
	var box := AABB(f[0], Vector3.ZERO)
	for v in f:
		box = box.expand(v)
	var out := {}
	var x0 := maxf(box.position.x, -16.0)
	var z0 := maxf(box.position.z, -16.0)
	for ix in range(floori(x0 / CELL), ceili(minf(box.end.x, 16.0) / CELL) + 1):
		for iz in range(floori(z0 / CELL), ceili(minf(box.end.z, 16.0) / CELL) + 1):
			var at := ORG + Vector3(ix * CELL + 0.0013, 60.0, iz * CELL + 0.0017)
			for layer in 3:
				var d := _ray(at, Vector3(at.x, LOW, at.z), DRAWN)
				if d.is_empty():
					break
				var p: Vector3 = d["position"]
				at.y = p.y - 0.5
				if (d["normal"] as Vector3).y < FLAT:
					continue
				var s := _ray(p + Vector3.UP * 0.12, p + Vector3.DOWN * 80.0, 1)
				var g: float = p.y - (s["position"] as Vector3).y if not s.is_empty() else 99.0
				if layer > 0:   # (under something: only if it's out of doors)
					var free := 0
					for k in 16:
						var u := Vector3(cos(TAU * k / 16.0), 0.0, sin(TAU * k / 16.0))
						if _ray(p + Vector3.UP * 0.25, p + Vector3.UP * 0.25 + u * 25.0, DRAWN).is_empty():
							free += 1
					if free < 6:
						continue
				var key := Vector2i(ix, iz)
				if not out.has(key):
					out[key] = []
				out[key].append([p.y, d["normal"], g])
	return out


# What wants holding up as sloped rectangles, each run on over its neighbours as far as it lies along what is drawn (a
# whole slope of slates in one, not a step at every course: steps stopped anyone going up a roof): [x0, z0, x1, z1, y at (x0,z0), (x1,z0), (x1,z1), (x0,z1), thickness].
func pieces(g: Dictionary, gap_ok := GAP) -> Array:
	var out := []
	var keys := g.keys()
	keys.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x < b.x or (a.x == b.x and a.y < b.y))
	var used := {}
	var find := func(c: Vector2i, y: float, wanting := false) -> int:
		if g.has(c):
			for i in (g[c] as Array).size():
				if absf(float(g[c][i][0]) - y) < SLACK and (not wanting or float(g[c][i][2]) > gap_ok):
					return i
		return -1
	for c: Vector2i in keys:
		for li in (g[c] as Array).size():
			if float(g[c][li][2]) <= gap_ok or used.has(Vector3i(c.x, c.y, li)):
				continue
			var best := []
			# (the slope from the surface itself, or from its neighbours: slates each lie a little flatter than the roof)
			var n: Vector3 = g[c][li][1]
			# (one long even slope over a whole roof of slates or tiles, never a step at each course: those stopped anyone
			# going up it)
			var slopes := [Vector2.ZERO, Vector2(-n.x / n.y, -n.z / n.y)]
			for reach in [48, 36, 24, 16, 8]:
				var sl := _slope(g, c, float(g[c][li][0]), reach)
				if not sl in slopes:
					slopes.append(sl)
			for go in 2:   # (run on over its neighbours; or if that's mostly what is fine already, only what wants it)
				best = []
				for slope: Vector2 in slopes:
					var y0: float = g[c][li][0]
					var a := c
					var b := c
					var grew := true
					# (on the level only what wants it: a board laid over a good floor is a lip to trip on)
					var strict: bool = go == 1 or slope.length() < 0.2
					while grew:
						grew = false
						for side in 4:
							var line := []
							if side == 0:
								for z in range(a.y, b.y + 1): line.append(Vector2i(b.x + 1, z))
							elif side == 1:
								for x in range(a.x, b.x + 1): line.append(Vector2i(x, b.y + 1))
							elif side == 2:
								for z in range(a.y, b.y + 1): line.append(Vector2i(a.x - 1, z))
							else:
								for x in range(a.x, b.x + 1): line.append(Vector2i(x, a.y - 1))
							var ok := true
							for q: Vector2i in line:
								if find.call(q, y0 + (q.x - c.x) * CELL * slope.x + (q.y - c.y) * CELL * slope.y, strict) < 0:
									ok = false
									break
							if ok:
								grew = true
								match side:
									0: b.x += 1
									1: b.y += 1
									2: a.x -= 1
									3: a.y -= 1
					var cells := (b.x - a.x + 1) * (b.y - a.y + 1)   # (the roomiest)
					if best.is_empty() or cells > best[0]:
						best = [cells, a, b, slope, y0]
				var fresh := 0
				for x in range(best[1].x, best[2].x + 1):
					for z in range(best[1].y, best[2].y + 1):
						var fi: int = find.call(Vector2i(x, z), best[4] + (x - c.x) * CELL * best[3].x + (z - c.y) * CELL * best[3].y, true)
						fresh += int(fi >= 0 and not used.has(Vector3i(x, z, fi)))
				if fresh > int(best[0]) * 0.3:
					break
			var a: Vector2i = best[1]
			var b: Vector2i = best[2]
			var slope: Vector2 = best[3]
			var deep := 0.0
			var open := false
			var rail := 0
			var held := 0
			for x in range(a.x, b.x + 1):
				for z in range(a.y, b.y + 1):
					var y: float = best[4] + (x - c.x) * CELL * slope.x + (z - c.y) * CELL * slope.y
					var i: int = find.call(Vector2i(x, z), y)
					if i >= 0:
						used[Vector3i(x, z, i)] = true
						var d: float = g[Vector2i(x, z)][i][2]
						held += 1
						if d > 0.6:
							open = true
							rail += int(d < 1.6)
						else:
							deep = maxf(deep, d)
			var w := Vector2((b.x - a.x + 1) * CELL, (b.y - a.y + 1) * CELL)
			if w.x * w.y < 0.02 or maxf(w.x, w.y) < 0.2:
				continue   # (a finial's knob, a bolt)
			var h := CELL * 0.5
			var r := [a.x * CELL - h, a.y * CELL - h, b.x * CELL + h, b.y * CELL + h]
			for k: Vector2 in [Vector2(r[0], r[1]), Vector2(r[2], r[1]), Vector2(r[2], r[3]), Vector2(r[0], r[3])]:
				r.append(float(best[4]) + (k.x - c.x * CELL) * slope.x + (k.y - c.y * CELL) * slope.y)
			if rail > held * 0.7 and not _joined(r):
				continue   # (waist high over a floor or a roof, on its own: a railing, a fan. Solid, it would pen in whoever is up there)
			# (down onto what's solid under it, with no crack for a flat thing to jam in; or a thin board over nothing)
			# ...and never hanging down where a head might be going by
			var under: float = minf(minf(r[4], r[5]), minf(r[6], r[7])) - 1.95
			r.append(maxf(minf(clampf(deep + 0.03, 0.1, 0.2), under), 0.04) if open else clampf(deep + 0.03, 0.1, 0.6))
			out.append(r)
	return out


# Does a rectangle run into something solid at its own height, as an eave runs into its wall?
func _joined(r: Array) -> bool:
	for side in 4:
		var a := Vector3(r[[0, 2, 2, 0][side]], r[4 + side], r[[1, 1, 3, 3][side]])
		var k := (side + 1) % 4
		var b := Vector3(r[[0, 2, 2, 0][k]], r[4 + k], r[[1, 1, 3, 3][k]])
		var out := (b - a).cross(Vector3.UP).normalized()
		var mid := (Vector3(r[0], r[4], r[1]) + Vector3(r[2], r[6], r[3])) * 0.5
		if out.dot((a + b) * 0.5 - mid) < 0.0:
			out = -out
		for t in [0.1, 0.3, 0.5, 0.7, 0.9]:
			for down: float in [0.04, 0.12, 0.22]:   # (a cornice may cap the wall it stands out from)
				var p := ORG + a.lerp(b, t) + Vector3.DOWN * down - out * 0.03
				if not _ray(p, p + out * 0.2, 1).is_empty():
					return true
	return false


func _slope(g: Dictionary, c: Vector2i, y: float, reach: int) -> Vector2:
	var s := Vector2.ZERO
	for ax in 2:
		for n in [reach, -reach]:
			var q := c + (Vector2i(n, 0) if ax == 0 else Vector2i(0, n))
			if g.has(q):
				var t: float = (float(g[q][0][0]) - y) / (n * CELL)
				if absf(t) < 1.4:
					s[ax] = t
					break
	return s


static func unpack(data: String) -> Array:
	var b := Marshalls.base64_to_raw(data)
	var list := []
	for i in range(0, b.size() - 17, 18):
		var r := []
		for k in 9:
			r.append(b.decode_s16(i + k * 2) / 400.0)
		list.append(r)
	return list


static func pack(list: Array) -> String:
	if list.is_empty():
		return ""
	var b := PackedByteArray()
	b.resize(list.size() * 18)
	for i in list.size():
		for k in 9:
			b.encode_s16(i * 18 + k * 2, clampi(roundi(float(list[i][k]) * 400.0), -32767, 32767))
	return Marshalls.raw_to_base64(b)


func _run() -> void:
	var HB = load("res://scripts/hollow_buildings.gd")
	var RS = load("res://scripts/roof_solids.gd")
	RS.off = true   # (looked at without what this made last time)
	var only := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kinds="):
			only = Array(a.trim_prefix("--kinds=").split(","))
	await physics_frame
	space = root.get_world_3d().direct_space_state
	var data: Dictionary = RS.DATA.duplicate()
	for kind: String in KINDS:
		if not only.is_empty() and not kind in only:
			continue
		var packs := []
		var counts := []
		var seen := {}   # (a look that only changes the colours needs no second look)
		for look in 4:
			var b: Node3D = HB.make(kind, look)
			root.add_child(b)
			b.global_position = ORG
			var f := PackedVector3Array()
			for ch in b.get_children():
				faces(ch, Transform3D.IDENTITY, f)
			var sum := hash(f)
			if seen.has(sum):
				packs.append(packs[seen[sum]])
				counts.append(counts[seen[sum]])
				b.queue_free()
				await physics_frame
				continue
			seen[sum] = look
			var db := StaticBody3D.new()
			db.collision_layer = DRAWN
			var dcs := CollisionShape3D.new()
			var sh := ConcavePolygonShape3D.new()
			sh.set_faces(f)
			sh.backface_collision = true
			dcs.shape = sh
			db.add_child(dcs)
			root.add_child(db)
			db.global_position = ORG
			for i in 2:
				await physics_frame
			var list := pieces(gaps(f), FUSSY.get(kind, GAP))
			packs.append(pack(list))
			counts.append(list.size())
			b.queue_free()
			db.queue_free()
			for i in 2:
				await physics_frame
		for k: String in data.keys():
			if k.get_slice(":", 0) == kind:
				data.erase(k)
		if packs[0] == packs[1] and packs[1] == packs[2] and packs[2] == packs[3]:
			data[kind] = packs[0]
		else:
			for look in 4:
				data["%s:%d" % [kind, look]] = packs[look]
		print("ROOF %s: %s pieces" % [kind, counts])
	write(data)
	quit(0)


static func write(data: Dictionary) -> void:
	var src := FileAccess.get_file_as_string("res://scripts/roof_solids.gd").replace("\r\n", "\n")
	var out := src.substr(0, src.find("const DATA := {")) + "const DATA := {\n"
	var names := data.keys()
	names.sort()
	for k: String in names:
		out += "\t\"%s\": \"%s\",\n" % [k, data[k]]
	out += "}\n"
	var fa := FileAccess.open("res://scripts/roof_solids.gd", FileAccess.WRITE)
	fa.store_string(out)
	fa.close()
	print("ROOF written: %d kB" % (out.length() / 1024))
