# Writes assets/snow_caps.res: the snow lying on the roofs of the walk-in buildings on a snowy map (scripts/snow_caps.gd puts it on them).
# Each building is looked at from straight above on a 5 cm grid. What faces the open sky and is flat enough to hold snow becomes one soft
# blanket: 1 to 5 cm over the roof, with a rounded lip hanging over every eave, icicles under the low ones, bare rings round warm chimneys.
# The line for the string of lights under the eaves is measured on the same edges.
# Run it again after changing a building's roof, and commit what it writes (it says how high the snow stands and how many triangles):
#   godot --headless --fixed-fps 60 -s res://tools/make_snow_caps.gd          (-- --kinds=barn,cottage for only those; the others are kept)
# -- --where also prints every spot where the drawn roof comes through, and the lines of the lights. At most 12,000 triangles a kind (tests/test_snow_and_rain.gd).
# A new kind: add its name to KINDS in scripts/snow_caps.gd and, if it has a chimney, a door under an eave or a rail, a line in MORE below.
extends SceneTree

const Roofs = preload("res://tools/make_roof_solids.gd")
const SnowCaps = preload("res://scripts/snow_caps.gd")
const Shapes = preload("res://scripts/winter_shapes.gd")
const ORG := Vector3(300, 0, 300)
const DRAWN := 1 << 19
const CELL := 0.05
const LOW := 2.0          # m: lower than this it is a step, a sill or the ground
const FLAT := 0.44        # the least upward a roof may face and still hold snow
const NONE := -99.0
const EAVE := 0
const WALL := 1
const FADE := 2
const STEP := 0.27        # m: a step in the roof up to this high is snowed over; a higher one parts two sheets
const RISE := 0.012       # m: the least the snow stands over what is drawn...
const DEEP := 0.049       # ...and the most over what is solid (somebody lying flat up there must not vanish)
# warm: [x, z, radius] round a chimney, left bare. clear: [x0, x1, z0, z1] with no icicles (a door under the eave).
# gap: [x0, x1, z0, z1] where the string of lights stops (the barn's hay hood).
# round: [x, half the width, y] of something round lying along z and higher than y (the barrel): so far down its sides, in a soft line.
# bars: [from, to, width] of rails and ledges, the points in the middle of their tops, which get a strip of snow each.
# ledges: on the walls, [side, from, to, height, how far out], their walls "half" the width and depth from the middle.
# depth: [x0, x1, z0, z1, m] where the snow is this deep; with true after it, the steps there are filled out, over the rods and pegs on them (the cottage's ridge).
# lights: the line of the string of lights, if not the edge of the biggest sheet.
const MORE := {
	"tavern": {"half": Vector2(5.0, 4.0), "warm": [[4.45, 2.0, 0.85]], "round": [0.0, 1.9, 8.5], "bars": [
		[Vector3(-5.12, 7.95, -4.07), Vector3(5.12, 7.95, -4.07), 0.12], [Vector3(5.07, 7.962, -4.0), Vector3(5.07, 7.962, 4.0), 0.12],
		[Vector3(-5.07, 7.95, -4.0), Vector3(-5.07, 7.95, 4.0), 0.12], [Vector3(5.12, 7.962, 4.07), Vector3(2.65, 7.962, 4.07), 0.12],
		[Vector3(-2.65, 7.95, 4.07), Vector3(-5.12, 7.95, 4.07), 0.12], [Vector3(2.0, 6.95, 4.03), Vector3(-1.85, 6.95, 4.03), 0.24]],
		"ledges": [["front", -5.0, 5.0, 3.88, 0.05], ["back", -5.0, 5.0, 3.88, 0.05], ["left", -4.0, 4.0, 3.87, 0.05], ["right", -4.0, 4.0, 3.87, 0.05],
			["front", -3.42, -2.0, 3.08, 0.05], ["front", 2.62, 3.95, 3.08, 0.05], ["front", -0.5, 1.3, 3.18, 0.05], ["front", -2.88, -1.55, 6.04, 0.05], ["front", 2.05, 3.35, 6.04, 0.05],
			["back", -2.2, -1.05, 2.98, 0.05], ["back", 1.2, 2.6, 2.98, 0.05], ["back", -2.8, -1.65, 6.04, 0.05], ["back", 2.05, 3.35, 6.04, 0.05],
			["left", 2.35, 3.45, 2.98, 0.05], ["left", -3.25, -2.15, 6.04, 0.05], ["right", -3.25, -2.15, 2.98, 0.05], ["right", -2.65, -1.35, 6.04, 0.05]]},
	"barn": {"half": Vector2(5.5, 5.0), "gap": [-0.75, 0.75, 5.0, 7.0], "ledges": [["front", -4.5, 4.5, 4.42, 0.34], ["back", -1.12, 1.12, 3.52, 0.19],
			["left", -3.17, -1.83, 1.42, 0.19], ["left", 1.83, 3.17, 1.42, 0.19], ["right", -3.67, -2.33, 1.42, 0.19],
			["left", -3.12, -1.88, 2.54, 0.06], ["left", 1.88, 3.12, 2.54, 0.06], ["right", -3.62, -2.38, 2.54, 0.06]]},
	"cottage": {"half": Vector2(3.5, 3.0), "warm": [[2.725, -2.42, 0.72]], "clear": [[-2.3, -0.3, 3.0, 4.0]], "depth": [[-3.2, 3.2, -0.95, 0.95, 0.05, true]],
		"ledges": [["front", 0.85, 2.35, 2.34, 0.06], ["front", -2.25, -0.4, 2.66, 0.05], ["back", -0.82, 0.82, 2.34, 0.06], ["left", -0.72, 0.72, 2.34, 0.06], ["right", -0.42, 1.02, 2.34, 0.06]]},
	"log_lodge": {"warm": [[-4.6, 0.0, 1.12]], "clear": [[-0.75, 1.75, 5.2, 6.2], [0.55, 2.55, -4.7, -3.7]], "depth": [[4.2, 6.2, -3.2, 1.2, 0.03]],
		"lights": [Vector3(-4.8, 2.665, 5.672), Vector3(4.8, 2.665, 5.672)]},
}

var space: PhysicsDirectSpaceState3D
var ix0 := 0
var iz0 := 0
var nx := 0
var nz := 0
var high: PackedFloat32Array     # what is drawn, seen from above
var base: PackedFloat32Array     # the same without rails, finials and straws
var firm: PackedFloat32Array     # what is solid there
var up: PackedFloat32Array       # how far the base faces up
var label: PackedInt32Array
var noise := FastNoiseLite.new()
# the blanket being made
var V := PackedVector3Array()
var C := PackedColorArray()      # rgb: the way back into the roof (1 m wide, the middle is nothing); alpha: 1 snow, 0 ice
var T := PackedInt32Array()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	noise.seed = 1224
	noise.frequency = 1.0
	noise.fractal_type = FastNoiseLite.FRACTAL_NONE
	var only: Array = SnowCaps.KINDS.duplicate()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kinds="):
			only = Array(a.trim_prefix("--kinds=").split(","))
	var buildings: GDScript = load("res://scripts/hollow_buildings.gd")
	if buildings == null or not buildings.can_instantiate():
		print("SNOW nothing written: hollow_buildings.gd doesn't compile")
		quit(1)
		return
	await physics_frame
	space = root.get_world_3d().direct_space_state
	var pack := Resource.new()
	if ResourceLoader.exists(SnowCaps.FILE):
		pack = ResourceLoader.load(SnowCaps.FILE, "", ResourceLoader.CACHE_MODE_IGNORE)
	for kind: String in only:
		for m in pack.get_meta_list():
			if String(m) == kind or String(m).begins_with(kind + "__"):
				pack.remove_meta(m)
		_seen.clear()
		for look in 4:
			var t0 := Time.get_ticks_msec()
			var made := await _bake(kind, look)
			if made.has("same"):   # (look 0's needs no name of its own: snow_caps.gd falls back on it)
				if made["same"] > 0:
					for part: String in ["", "__lights"]:
						pack.set_meta("%s__%d%s" % [kind, look, part], pack.get_meta("%s__%d%s" % [kind, made["same"], part]))
				continue
			var name := kind if look == 0 else "%s__%d" % [kind, look]
			pack.set_meta(name, made["mesh"])
			pack.set_meta(name + "__lights", made["lights"])
			print("SNOW %s, look %d: %s (%.0f s)" % [kind, look, made["said"], (Time.get_ticks_msec() - t0) / 1000.0])
	var err := ResourceSaver.save(pack, SnowCaps.FILE, ResourceSaver.FLAG_COMPRESS)
	print("SNOW written: %s, %d kB" % [error_string(err), FileAccess.get_file_as_bytes(SnowCaps.FILE).size() / 1024])
	quit(0)


# ---------------------------------------------------------------- looking

func _ray(a: Vector3, b: Vector3, mask := DRAWN) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(ORG + a, ORG + b, mask))


func _px(ix: int) -> float:
	return (ix0 + ix) * CELL + 0.0013


func _pz(iz: int) -> float:
	return (iz0 + iz) * CELL + 0.0017


func _scan(f: PackedVector3Array) -> void:
	var lo := Vector3(99, 0, 99)
	var hi := -lo
	for v in f:
		if v.y > LOW:
			lo = lo.min(v)
			hi = hi.max(v)
	ix0 = floori(lo.x / CELL) - 10
	iz0 = floori(lo.z / CELL) - 10
	nx = ceili(hi.x / CELL) + 10 - ix0
	nz = ceili(hi.z / CELL) + 10 - iz0
	high = _blank()
	firm = _blank()
	for iz in nz:
		for ix in nx:
			var x := _px(ix)
			var z := _pz(iz)
			var d := _ray(Vector3(x, 60, z), Vector3(x, LOW, z))
			if d.is_empty():
				continue
			var y: float = d["position"].y
			high[iz * nx + ix] = y
			var s := _ray(Vector3(x, y + 0.3, z), Vector3(x, y - 0.4, z), 1)
			if not s.is_empty():
				firm[iz * nx + ix] = s["position"].y
	# without what is thinner than 25 cm (rails, a weathervane, a finial): its low points, then the high points of those
	base = _window(_window(high, 2, false), 2, true)
	for i in nx * nz:
		if high[i] - base[i] < 0.16:
			base[i] = high[i]
	up = _blank()
	for iz in range(1, nz - 1):
		for ix in range(1, nx - 1):
			var i := iz * nx + ix
			if base[i] > LOW:
				var g := _slope(base, i)
				up[i] = 1.0 / sqrt(1.0 + g.length_squared())


func _blank(v := NONE) -> PackedFloat32Array:
	var a := PackedFloat32Array()
	a.resize(nx * nz)
	a.fill(v)
	return a


func _window(a: PackedFloat32Array, r: int, most: bool) -> PackedFloat32Array:
	for axis in 2:
		var out := _blank()
		var step := 1 if axis == 0 else nx
		for iz in range(r, nz - r):
			for ix in range(r, nx - r):
				var i := iz * nx + ix
				var v := a[i]
				for k in range(-r, r + 1):
					v = maxf(v, a[i + k * step]) if most else minf(v, a[i + k * step])
				out[i] = v
		a = out
	return a


# The slope at a cell from the neighbours that belong to the same surface.
func _slope(a: PackedFloat32Array, i: int) -> Vector2:
	var g := Vector2.ZERO
	for axis in 2:
		var s := 1 if axis == 0 else nx
		var n := 0
		var sum := 0.0
		for k in [-s, s]:
			var d := a[i + k] - a[i]
			if absf(d) < 0.16:
				sum += d * signf(k)
				n += 1
		if n > 0:
			g[axis] = sum / (n * CELL)
	return g


# The separate sheets of snow: cells next to each other at nearly the same height. Returns how many.
func _sheets(kind: String) -> int:
	var warm: Array = MORE.get(kind, {}).get("warm", [])
	var barrel: Array = MORE.get(kind, {}).get("round", [])
	var ok := PackedByteArray()
	ok.resize(nx * nz)
	for iz in nz:
		for ix in nx:
			var i := iz * nx + ix
			var x := _px(ix)
			var z := _pz(iz)
			var open := base[i] > LOW and up[i] > FLAT + 0.04 * noise.get_noise_2d(x * 0.8, z * 0.8)
			if not barrel.is_empty() and base[i] > barrel[2]:
				open = absf(x - barrel[0]) < barrel[1] + 0.07 * noise.get_noise_2d(z * 0.7, signf(x) * 9.0) + 0.03 * noise.get_noise_2d(z * 2.1, signf(x) * 5.0)
			for w: Array in warm:
				var a := atan2(z - w[1], x - w[0])
				if Vector2(x - w[0], z - w[1]).length() < w[2] * (1.0 + 0.22 * noise.get_noise_2d(cos(a) * 1.3 + 7.0, sin(a) * 1.3)):
					open = false
			ok[i] = int(open)
	for turn in 3:   # (ragged edges and pinholes smoothed off)
		var was := ok.duplicate()
		for iz in range(2, nz - 2):
			for ix in range(2, nx - 2):
				var i := iz * nx + ix
				if base[i] < LOW:
					continue
				var n := 0
				var of := 0
				for dz in range(-2, 3):
					for dx in range(-2, 3):
						var q := i + dz * nx + dx
						if absf(base[q] - base[i]) < 0.36:
							of += 1
							n += was[q]
				if n * 2 != of:
					ok[i] = int(n * 2 > of)
	label = PackedInt32Array()
	label.resize(nx * nz)
	var count := 0
	for start in nx * nz:
		if ok[start] == 0 or label[start] != 0:
			continue
		count += 1
		var list := [start]
		label[start] = count
		var at := 0
		while at < list.size():
			var i: int = list[at]
			at += 1
			for q in [i + 1, i - 1, i + nx, i - nx]:
				if ok[q] == 1 and label[q] == 0 and absf(base[q] - base[i]) < STEP:
					label[q] = count
					list.append(q)
		# (necks and slivers narrower than 30 cm fall off)
		var deep := {}
		for i: int in list:
			var full := true
			for dz in range(-3, 4):
				for dx in range(-3, 4):
					full = full and label[i + dz * nx + dx] == count
			if full:
				deep[i] = true
		for i: int in list:
			label[i] = -1
		var rest := 0
		for i: int in deep:
			for dz in range(-3, 4):
				for dx in range(-3, 4):
					var q := i + dz * nx + dx
					rest += int(label[q] == -1)
					if label[q] <= 0:
						label[q] = count
		if rest * CELL * CELL < 0.35:   # (a lantern's top)
			for i: int in list:
				label[i] = -1
	return count


# ---------------------------------------------------------------- the edge of a sheet

# Closed lines round a sheet: [[{p, out, type}, ...], ...], p to the millimetre where the roof really ends.
func _loops(id: int) -> Array:
	var next := {}
	var link := func(a: Vector3i, b: Vector3i) -> void:
		for e: Array in [[a, b], [b, a]]:
			if not next.has(e[0]):
				next[e[0]] = []
			next[e[0]].append(e[1])
	for iz in nz - 1:
		for ix in nx - 1:
			var i := iz * nx + ix
			var bits := int(label[i] == id) + 2 * int(label[i + 1] == id) + 4 * int(label[i + nx + 1] == id) + 8 * int(label[i + nx] == id)
			if bits == 0 or bits == 15:
				continue
			var e := [Vector3i(ix, iz, 0), Vector3i(ix + 1, iz, 1), Vector3i(ix, iz + 1, 0), Vector3i(ix, iz, 1)]
			if bits == 5 or bits == 10:
				link.call(e[0], e[3] if bits == 5 else e[1])
				link.call(e[2], e[1] if bits == 5 else e[3])
				continue
			var hit := []
			for k in 4:
				if ((bits >> k) & 1) != ((bits >> ((k + 1) % 4)) & 1):
					hit.append(e[k])
			link.call(hit[0], hit[1])
	var out := []
	var done := {}
	for k: Vector3i in next:
		if done.has(k):
			continue
		var loop := []
		var at := k
		while not done.has(at):
			done[at] = true
			loop.append(_crossing(at, id))
			var go: Array = next[at]
			at = go[0] if not done.has(go[0]) else go[1]
		if loop.size() > 8:
			out.append(_tidy(loop))
	return out


# Where the sheet's edge crosses from one cell to the next, and what is beyond it: a drop, something higher, or more of the same.
func _crossing(k: Vector3i, id: int) -> Dictionary:
	var a := k.y * nx + k.x
	var b := a + (1 if k.z == 0 else nx)
	var pa := Vector2(_px(k.x), _pz(k.y))
	var pb := pa + (Vector2(CELL, 0) if k.z == 0 else Vector2(0, CELL))
	if label[a] != id:
		var t := a
		a = b
		b = t
		var pt := pa
		pa = pb
		pb = pt
	var dir := (pb - pa) / CELL
	var g := _slope(base, a)
	var y := base[a]
	var y2 := y + g.dot(pb - pa)
	var type := FADE
	var m := 0.5
	if base[b] < y2 - 0.2:
		type = EAVE
		var lo := 0.0
		var hi := 1.0
		for i in 6:
			m = (lo + hi) * 0.5
			var p := pa.lerp(pb, m)
			var e := lerpf(y, y2, m)
			if _ray(Vector3(p.x, e + 0.14, p.y), Vector3(p.x, e - 0.09, p.y)).is_empty():
				hi = m
			else:
				lo = m
		var on := 0
		var end := pa.lerp(pb, m)
		for i in range(1, 20):   # (a board standing off the roof's end by a finger is its end too)
			var p := end + dir * i * 0.005
			var e := y + g.dot(p - pa)
			on = on + 1 if not _ray(Vector3(p.x, e + 0.14, p.y), Vector3(p.x, e - 0.09, p.y)).is_empty() else 0
			if on >= 3:
				m = p.distance_to(pa) / CELL
	elif base[b] > y2 + 0.2:
		var d := _ray(Vector3(pa.x, y + 0.09, pa.y), Vector3(pb.x, y2 + 0.09, pb.y) + Vector3(dir.x, 0, dir.y) * 0.06)
		if not d.is_empty():   # (nothing there: only something hanging over it, a barrel's belly)
			type = WALL
			m = clampf(Vector2(d["position"].x - ORG.x, d["position"].z - ORG.z).distance_to(pa) / CELL, 0.0, 1.0)
	return {"p": pa.lerp(pb, m), "out": dir, "type": type}


func _tidy(loop: Array) -> Array:
	var n := loop.size()
	# what most of its neighbours are
	var types := []
	for i in n:
		var c := [0, 0, 0]
		for k in range(-3, 4):
			c[loop[posmod(i + k, n)]["type"]] += 1
		types.append(c.find(c.max()))
	for i in n:
		loop[i]["type"] = types[i]
	for turn in 36:   # (an edge of ours, not the roof's: rounded off)
		var was := []
		for e: Dictionary in loop:
			was.append(e["p"])
		for i in n:
			if types[i] == FADE:
				loop[i]["p"] = (was[i] as Vector2).lerp((was[posmod(i - 1, n)] + was[(i + 1) % n]) * 0.5, 0.6)
	var side := 0.0
	for i in n:
		var t: Vector2 = loop[(i + 1) % n]["p"] - loop[posmod(i - 1, n)]["p"]
		side += Vector2(t.y, -t.x).dot(loop[i]["out"])
	# the fewest points that keep its shape
	var far := 0
	for i in n:
		if (loop[i]["p"] as Vector2).distance_squared_to(loop[0]["p"]) > (loop[far]["p"] as Vector2).distance_squared_to(loop[0]["p"]):
			far = i
	var keep := {0: true, far: true}
	for i in n:
		if types[i] != types[(i + 1) % n]:
			keep[i] = true
	var marks := keep.keys()
	marks.sort()
	for i in marks.size():
		_fewer(loop, marks[i], marks[i + 1] if i + 1 < marks.size() else n, keep)
	marks = []
	for i in n:
		if keep.has(i) and (marks.is_empty() or (loop[marks[-1]]["p"] as Vector2).distance_to(loop[i]["p"]) > 0.045):
			marks.append(i)
	var pts := []
	for i in marks.size():
		var a: Dictionary = loop[marks[i]]
		var b: Dictionary = loop[marks[(i + 1) % marks.size()]]
		var parts := maxi(1, ceili((a["p"] as Vector2).distance_to(b["p"]) / (0.34 if a["type"] == EAVE else 0.4 if a["type"] == WALL else 0.24)))
		for k in parts:
			pts.append({"p": (a["p"] as Vector2).lerp(b["p"], float(k) / parts), "type": a["type"] if k * 2 < parts or k == 0 else b["type"]})
	if (pts[0]["p"] as Vector2).distance_to(pts[-1]["p"]) < 0.045:
		pts.pop_back()
	var i := 0
	while i < pts.size() and pts.size() > 8:   # (where it doubles back on itself, between two slabs that end a finger apart)
		var a: Vector2 = pts[posmod(i - 1, pts.size())]["p"]
		var m: Vector2 = pts[i]["p"]
		var b: Vector2 = pts[(i + 1) % pts.size()]["p"]
		if (m - a).normalized().dot((b - m).normalized()) < -0.5:
			pts.remove_at(i)
			i = maxi(i - 2, 0)
		else:
			i += 1
	_outward(pts, signf(side))
	return pts


func _fewer(loop: Array, a: int, b: int, keep: Dictionary) -> void:
	if b - a < 2:
		return
	var pa: Vector2 = loop[a]["p"]
	var pb: Vector2 = loop[b % loop.size()]["p"]
	var worst := -1
	var far := 0.013
	for i in range(a + 1, b):
		var p: Vector2 = loop[i]["p"]
		var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, pa, pb))
		if d > far:
			far = d
			worst = i
	if worst > 0:
		keep[worst] = true
		_fewer(loop, a, worst, keep)
		_fewer(loop, worst, b, keep)


# Which way is out at every point, a little longer at the corners so the lip keeps its width round them.
func _outward(pts: Array, side: float) -> void:
	var n := pts.size()
	for i in n:
		var a: Vector2 = (pts[i]["p"] - pts[posmod(i - 1, n)]["p"]).normalized()
		var b: Vector2 = (pts[(i + 1) % n]["p"] - pts[i]["p"]).normalized()
		var na := Vector2(a.y, -a.x) * side
		var nb := Vector2(b.y, -b.x) * side
		var m := (na + nb).normalized()
		pts[i]["out"] = m * minf(1.0 / maxf(m.dot(na), 0.3), 1.35)
		pts[i]["side"] = side


# ---------------------------------------------------------------- the blanket

var bed: PackedFloat32Array     # the roof under one sheet, evened out and run on past its edge
var depth := []                 # (MORE)
var rim := []                   # the sheet's loops
var segs := []                  # [a, b, type, box] of every piece of them


func _bed(id: int) -> void:
	bed = _blank()
	var cells := []
	for i in nx * nz:
		if label[i] == id:
			bed[i] = base[i]
			cells.append(i)
	var edge := cells
	for ring in 7:
		var fresh := {}
		for i: int in edge:
			for q in [i + 1, i - 1, i + nx, i - nx, i + nx + 1, i + nx - 1, i - nx + 1, i - nx - 1]:
				if bed[q] == NONE and q > nx * 2 and q < nx * (nz - 2):
					fresh[q] = true
		var vals := {}
		for q: int in fresh:   # (each neighbour's own slope, carried on)
			var sum := 0.0
			var n := 0.0
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					var i := q + dz * nx + dx
					if bed[i] == NONE:
						continue
					var g := Vector2.ZERO
					for axis in 2:
						var s := 1 if axis == 0 else nx
						var back := signi(dx if axis == 0 else dz)
						for reach: int in [3, 2, 1]:   # (away from the edge)
							if back != 0 and bed[i + s * back * reach] != NONE and absf(bed[i + s * back * reach] - bed[i]) < 0.13 * reach:
								g[axis] = (bed[i + s * back * reach] - bed[i]) / (reach * CELL * back)
								break
							if back == 0 and bed[i + s] != NONE and bed[i - s] != NONE:
								g[axis] = (bed[i + s] - bed[i - s]) / (2.0 * CELL)
								break
					sum += bed[i] - g.x * dx * CELL - g.y * dz * CELL
					n += 1.0
			vals[q] = sum / n
		for q: int in vals:
			bed[q] = vals[q]
		edge = vals.keys()
		cells.append_array(edge)
	for turn in 2:
		for axis in 2:
			var s := 1 if axis == 0 else nx
			var was := bed.duplicate()
			for i: int in cells:
				if was[i + s] != NONE and was[i - s] != NONE and was[i + 2 * s] != NONE and was[i - 2 * s] != NONE:
					bed[i] = (was[i] * 6.0 + (was[i + s] + was[i - s]) * 4.0 + was[i + 2 * s] + was[i - 2 * s]) / 16.0


func _read(a: PackedFloat32Array, p: Vector2, id := 0, about := NONE) -> float:
	var fx := (p.x - 0.0013) / CELL - ix0
	var fz := (p.y - 0.0017) / CELL - iz0
	var x := floori(fx)
	var z := floori(fz)
	var sum := 0.0
	var w := 0.0
	for dz in 2:
		for dx in 2:
			var i := (z + dz) * nx + x + dx
			if i < 0 or i >= nx * nz or a[i] == NONE or (id > 0 and label[i] != id) or (about != NONE and absf(a[i] - about) > 0.15):
				continue
			var k := (1.0 - absf(fx - x - dx)) * (1.0 - absf(fz - z - dz)) + 1e-5
			sum += a[i] * k
			w += k
	return sum / w if w > 0.0 else NONE


func _tilt(p: Vector2) -> Vector2:
	var h := CELL
	return Vector2(_read(bed, p + Vector2(h, 0)) - _read(bed, p - Vector2(h, 0)), _read(bed, p + Vector2(0, h)) - _read(bed, p - Vector2(0, h))) / (2.0 * h)


# How far to the edge that drops away, and to the other edges.
func _to_edge(p: Vector2) -> Vector2:
	var d := Vector2(9, 9)
	for s: Array in segs:
		var k := 0 if s[2] == EAVE else 1
		if absf(p.x - s[3].x) > s[4] + d[k] or absf(p.y - s[3].y) > s[4] + d[k]:
			continue
		d[k] = minf(d[k], p.distance_to(Geometry2D.get_closest_point_to_segment(p, s[0], s[1])))
	return d


# The top of the snow. x: its height, y: how far it stands over the roof (up, not out).
func _top(p: Vector2, id: int, at_edge := -1) -> Vector2:
	var b := _read(bed, p)
	var g := _tilt(p)
	var steep := sqrt(1.0 + g.length_squared())
	var t := 0.034 + 0.009 * noise.get_noise_2d(p.x * 0.9, p.y * 0.9) + 0.005 * noise.get_noise_2d(p.x * 2.6 + 40.0, p.y * 2.6)
	for q: Array in depth:
		if p.x > q[0] and p.x < q[1] and p.y > q[2] and p.y < q[3]:
			t = q[4]
	var d := _to_edge(p)
	if at_edge >= 0:
		d = Vector2(0, 9) if at_edge == EAVE else Vector2(9, 0)
	t *= lerpf(0.8, 1.0, 1.0 - pow(1.0 - minf(d.x / 0.16, 1.0), 2.0))
	t = lerpf(0.016, t, 1.0 - pow(1.0 - minf(d.y / 0.11, 1.0), 2.0))
	var real := _read(base, p, id)
	if real == NONE:
		real = b
	elif absf(real - b) > 0.15:
		b = real
	var solid := _read(firm, p, id)
	if solid == NONE or absf(solid - real) > 0.15:
		solid = real
	var lo := real + maxf(RISE, t * 0.92) * steep   # (as good as all of it over a ridge too)
	var y := clampf(b + t * steep, lo, maxf(solid + DEEP * steep, lo))
	return Vector2(y, y - real)


func _root(way: Vector3, ice := false) -> Color:
	return Color(clampf(way.x + 0.5, 0, 1), clampf(way.y + 0.5, 0, 1), clampf(way.z + 0.5, 0, 1), 0.0 if ice else 1.0)


func _add(p: Vector3, way: Vector3, ice := false) -> int:
	V.append(p)
	C.append(_root(way, ice))
	return V.size() - 1


func _inside(p: Vector2) -> bool:
	var odd := false
	for s: Array in segs:
		var a: Vector2 = s[0]
		var b: Vector2 = s[1]
		if (a.y > p.y) != (b.y > p.y) and p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x:
			odd = not odd
	return odd


# One sheet: its top, then the lip round it. Returns the loops with their points' places (for the icicles and the lights).
func _blanket(id: int, rng: RandomNumberGenerator) -> Array:
	rim = _loops(id)
	if rim.is_empty():
		return []
	_bed(id)
	segs = []
	for l: Array in rim:
		for i in l.size():
			var a: Vector2 = l[i]["p"]
			var b: Vector2 = l[(i + 1) % l.size()]["p"]
			segs.append([a, b, l[i]["type"], (a + b) * 0.5, a.distance_to(b) * 0.5])
	var pts := _points(id, rng)
	var best := PackedInt32Array()
	var least := 9999
	for tries in 4:
		var all := pts.duplicate()   # (points outside too, or the triangles stop short of a straight edge)
		for l: Array in rim:
			for e: Dictionary in l:
				for far: float in [0.16, 1.5]:
					var p: Vector2 = e["p"] + (e["out"] as Vector2) * far
					var d := _to_edge(p)
					if minf(d.x, d.y) > 0.1 and not _inside(p):
						all.append(p)
		var shaken := PackedVector2Array()   # (by a millimetre, larger than life: it stumbles over many points in one line)
		for p in all:
			shaken.append((p + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * 0.0012) * 50.0)
		var made := _along_rim(Geometry2D.triangulate_delaunay(shaken), all)
		if made[1] < least:
			least = made[1]
			best = made[0]
		if least == 0:
			break
	if least > 0:
		print("   sheet %d: %d edges still crossed" % [id, least])
	_lay(id, pts, best)
	return rim


# The triangles turned until every piece of the rim is an edge of some. Returns them, and how many pieces are still crossed.
func _along_rim(tri: PackedInt32Array, pts: PackedVector2Array) -> Array:
	var tris := []
	var of := {}   # an edge, one way round -> its triangle
	var put := func(t: int, a: int, b: int, c: int) -> void:
		tris[t] = [a, b, c]
		of[Vector2i(a, b)] = t
		of[Vector2i(b, c)] = t
		of[Vector2i(c, a)] = t
	for i in range(0, tri.size(), 3):
		tris.append(null)
		var turn := (pts[tri[i + 1]] - pts[tri[i]]).cross(pts[tri[i + 2]] - pts[tri[i]]) < 0.0
		put.call(tris.size() - 1, tri[i], tri[i + 2] if turn else tri[i + 1], tri[i + 1] if turn else tri[i + 2])
	var crossed := 0
	var at := 0
	for l: Array in rim:
		for i in l.size():
			var a := at + i
			var b := at + (i + 1) % l.size()
			for turn in 60:
				if of.has(Vector2i(a, b)) or of.has(Vector2i(b, a)):
					break
				var flipped := false
				for e: Vector2i in of.keys():
					if e.x > e.y or e.x in [a, b] or e.y in [a, b] or not of.has(Vector2i(e.y, e.x)):
						continue
					var u := pts[e.x]
					var v := pts[e.y]
					if absf(u.x - pts[a].x) > 3.0 or absf(u.y - pts[a].y) > 3.0:
						continue
					if (pts[b] - pts[a]).cross(u - pts[a]) * (pts[b] - pts[a]).cross(v - pts[a]) >= 0.0 or (v - u).cross(pts[a] - u) * (v - u).cross(pts[b] - u) >= 0.0:
						continue
					var t1: int = of[e]
					var t2: int = of[Vector2i(e.y, e.x)]
					var p: int = tris[t1][0] + tris[t1][1] + tris[t1][2] - e.x - e.y
					var q: int = tris[t2][0] + tris[t2][1] + tris[t2][2] - e.x - e.y
					if (pts[q] - pts[p]).cross(u - pts[p]) * (pts[q] - pts[p]).cross(v - pts[p]) >= 0.0:
						continue   # (not a shape that can be cut the other way yet)
					of.erase(e)
					of.erase(Vector2i(e.y, e.x))
					put.call(t1, e.x, q, p)
					put.call(t2, q, e.y, p)
					flipped = true
					break
				if not flipped:
					break
			crossed += int(not of.has(Vector2i(a, b)) and not of.has(Vector2i(b, a)))
		at += l.size()
	var out := PackedInt32Array()
	for t: Array in tris:
		out.append_array(t)
	return [out, crossed]


func _points(id: int, rng: RandomNumberGenerator) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for l: Array in rim:
		for e: Dictionary in l:
			pts.append(e["p"])
	var near := {}
	var put := func(p: Vector2, r: float) -> bool:
		var c := Vector2i(floori(p.x / 0.45), floori(p.y / 0.45))
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				for q: Vector2 in near.get(c + Vector2i(dx, dz), []):
					if q.distance_squared_to(p) < r * r:
						return false
		if not near.has(c):
			near[c] = []
		near[c].append(p)
		pts.append(p)
		return true
	# a row just inside the edge, where the top starts to round over
	for l: Array in rim:
		for e: Dictionary in l:
			var p: Vector2 = e["p"] - (e["out"] as Vector2) * 0.07
			var d := _to_edge(p)
			if minf(d.x, d.y) > 0.05 and _inside(p):
				put.call(p, 0.22)
	var cells := []
	for i in nx * nz:
		if label[i] == id:
			cells.append(i)
	for i in range(cells.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: int = cells[i]
		cells[i] = cells[j]
		cells[j] = t
	for i: int in cells:
		var bend := 0.0
		for s: int in [2, 2 * nx]:
			if bed[i + s] != NONE and bed[i - s] != NONE:
				bend = maxf(bend, absf(bed[i + s] + bed[i - s] - 2.0 * bed[i]))
		var r := lerpf(0.42, 0.16, clampf((bend - 0.004) / 0.05, 0.0, 1.0))
		var p := Vector2(_px(i % nx), _pz(i / nx))
		var d := _to_edge(p)
		if minf(d.x, d.y) > maxf(0.09, r * 0.5):
			put.call(p, r)
	return pts


func _lay(id: int, pts: PackedVector2Array, tri: PackedInt32Array) -> void:
	var first := V.size()
	var types := []
	for l: Array in rim:
		for e: Dictionary in l:
			types.append(e["type"])
	var y := PackedFloat32Array()
	var over := PackedFloat32Array()
	for i in pts.size():
		var t := _top(pts[i], id, types[i] if i < types.size() else -1)
		y.append(t.x)
		over.append(t.y)
	var good := PackedInt32Array()
	for i in range(0, tri.size(), 3):
		if maxi(tri[i], maxi(tri[i + 1], tri[i + 2])) < pts.size() and _inside((pts[tri[i]] + pts[tri[i + 1]] + pts[tri[i + 2]]) / 3.0):
			good.append_array([tri[i], tri[i + 1], tri[i + 2]])
	# nothing drawn may come through it: raise what is too low between the points (on a flat roof a small step counts for the cells beside it)
	var over_step := {}
	for i in nx * nz:
		if label[i] != id:
			continue
		var g := _slope(base, i)
		var most := base[i]
		for q: Array in [[1, Vector2(CELL, 0)], [-1, Vector2(-CELL, 0)], [nx, Vector2(0, CELL)], [-nx, Vector2(0, -CELL)]]:
			var k: int = i + q[0]
			if up[i] > 0.95 and up[k] > 0.95 and label[k] == id and base[k] - base[i] - g.dot(q[1]) > 0.05:
				most = maxf(most, base[k])
		for q: Array in depth:
			if q.size() > 5 and _px(i % nx) > q[0] and _px(i % nx) < q[1] and _pz(i / nx) > q[2] and _pz(i / nx) < q[3]:
				for d: int in [0, 1, -1, nx, -nx]:
					if absf(base[i + d] - base[i]) < STEP + 0.05:
						most = maxf(most, lerpf(base[i], base[i + d], 0.6))
		over_step[i] = most
	var lifted := PackedFloat32Array()
	var under := {}   # the cells a triangle lies over
	var beside := []   # [cell, a, b, how far from a to b] of the rest, right at the rim: its nearest piece
	lifted.resize(pts.size())
	for turn in 30:
		var need := PackedFloat32Array()
		need.resize(pts.size())
		var low := 0
		for i in range(0, good.size(), 3):
			var a := pts[good[i]]
			var b := pts[good[i + 1]]
			var c := pts[good[i + 2]]
			var area := (b - a).cross(c - a)
			if absf(area) < 1e-7:
				continue
			for iz in range(ceili((minf(a.y, minf(b.y, c.y)) - 0.0017) / CELL) - iz0, floori((maxf(a.y, maxf(b.y, c.y)) - 0.0017) / CELL) - iz0 + 1):
				for ix in range(ceili((minf(a.x, minf(b.x, c.x)) - 0.0013) / CELL) - ix0, floori((maxf(a.x, maxf(b.x, c.x)) - 0.0013) / CELL) - ix0 + 1):
					var k := iz * nx + ix
					if label[k] != id and (base[k] == NONE or bed[k] == NONE or absf(base[k] - bed[k]) > 0.12):
						continue
					var p := Vector2(_px(ix), _pz(iz))
					var wa := (b - p).cross(c - p) / area
					var wb := (c - p).cross(a - p) / area
					var wc := 1.0 - wa - wb
					if minf(wa, minf(wb, wc)) < -0.001:
						continue
					under[k] = true
					var short: float = over_step.get(k, base[k]) + 0.0085 / maxf(up[k], 0.3) - (wa * y[good[i]] + wb * y[good[i + 1]] + wc * y[good[i + 2]])
					if short > 0.0005:
						low += 1
						var ws := [wa, wb, wc]
						for j in 3:
							need[good[i + j]] = maxf(need[good[i + j]], short * ws[j] / (wa * wa + wb * wb + wc * wc))
		if turn == 0:
			var at_rim := 0
			for l: Array in rim:
				for i in l.size():
					var a := pts[at_rim + i]
					var b := pts[at_rim + (i + 1) % l.size()]
					for iz in range(roundi(minf(a.y, b.y) / CELL) - iz0 - 1, roundi(maxf(a.y, b.y) / CELL) - iz0 + 2):
						for ix in range(roundi(minf(a.x, b.x) / CELL) - ix0 - 1, roundi(maxf(a.x, b.x) / CELL) - ix0 + 2):
							var k := iz * nx + ix
							if k < 0 or k >= label.size() or label[k] != id or under.has(k):
								continue
							var p := Vector2(_px(ix), _pz(iz))
							if p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)) < 0.03:
								beside.append([k, at_rim + i, at_rim + (i + 1) % l.size(), clampf((p - a).dot(b - a) / maxf(a.distance_squared_to(b), 1e-6), 0.0, 1.0)])
				at_rim += l.size()
		for e: Array in beside:
			var short: float = over_step[e[0]] + 0.0085 / maxf(up[e[0]], 0.3) - lerpf(y[e[1]], y[e[2]], e[3])
			if short > 0.0005:
				low += 1
				var whole: float = e[3] * e[3] + (1.0 - e[3]) * (1.0 - e[3])
				need[e[1]] = maxf(need[e[1]], short * (1.0 - e[3]) / whole)
				need[e[2]] = maxf(need[e[2]], short * e[3] / whole)
		if low == 0:
			break
		for i in pts.size():
			y[i] += minf(need[i], maxf(0.0, 0.3 - lifted[i]))
			lifted[i] += need[i]
	for i in pts.size():
		if lifted[i] > 0.25:
			print("   raised %.2f m at %.2v" % [lifted[i], Vector3(pts[i].x, y[i], pts[i].y)])
		_add(Vector3(pts[i].x, y[i], pts[i].y), Vector3(0, -over[i], 0))
	for i in range(0, good.size(), 3):
		var a := first + good[i]
		var b := first + good[i + 1]
		var c := first + good[i + 2]
		if (V[c] - V[a]).cross(V[b] - V[a]).y < 0.0:
			var t := b
			b = c
			c = t
		T.append_array([a, b, c])
	var at := first
	for l: Array in rim:
		_lip(l, at, id)
		at += l.size()


# How far the lip hangs at a point of an eave: longer in some places than others, less up a gable.
func _hang(p: Vector2, along: float) -> float:
	var n := 0.5 + 0.55 * noise.get_noise_2d(p.x * 1.5 + 11.0, p.y * 1.5) + 0.4 * noise.get_noise_2d(p.x * 4.1, p.y * 4.1 + 9.0)
	return lerpf(0.1, 0.145, clampf(n, 0.0, 1.0)) * lerpf(1.0, 0.92, clampf(along * 2.0, 0.0, 1.0))


func _lip(l: Array, first: int, id: int) -> void:
	var n := l.size()
	var rows := []
	var kinds := []
	for i in n:   # (from one sort of edge to the next over a few points)
		var w := Vector3.ZERO
		for k in range(-1, 2):
			w[l[posmod(i + k, n)]["type"]] += 1.0
		w[l[i]["type"]] += 1.0
		kinds.append(w / 4.0)
	for i in n:
		var p: Vector2 = l[i]["p"]
		var out: Vector2 = l[i]["out"]
		var top := V[first + i].y
		var prev: Vector2 = l[posmod(i - 1, n)]["p"]
		var next: Vector2 = l[(i + 1) % n]["p"]
		var g := _tilt(p)
		var edge := top - _top(p, id, l[i]["type"]).y   # (the roof's own edge)
		var along := absf(g.dot((next - prev).normalized()))
		var h := _hang(p, along)
		var fat := 1.0 + 0.25 * noise.get_noise_2d(p.x * 2.2 - 30.0, p.y * 2.2)
		l[i]["hang"] = h
		l[i]["edge"] = edge
		l[i]["along"] = along
		var fall := g.dot(out.normalized())
		var eave := [[0.050 * fat, 0.020 + fall * 0.04], [0.088 * fat, -h * 0.35], [0.074 * fat, -h * 0.88], [0.026, -h], [-0.035, -0.035]]
		var wall := [[0.03, 0.012], [0.055, -0.004], [0.075, -0.03]]
		var fade := [[0.022, 0.010], [0.040, -0.004], [0.055, -0.035]]
		var row := []
		for k in 5:
			var a := Vector2(eave[k][0], eave[k][1])
			var b := Vector2(wall[mini(k, 2)][0], wall[mini(k, 2)][1])
			var c := Vector2(fade[mini(k, 2)][0], fade[mini(k, 2)][1])
			b.y += fall * b.x
			var there := p + out * c.x
			var real := _read(base, there, 0, edge)
			c.y += (real - edge) if real != NONE and absf(real - edge - fall * c.x) < 0.1 else fall * c.x
			var w: Vector3 = kinds[i]
			var q := a * w.x + b * w.y + c * w.z
			row.append(Vector3(p.x + out.x * q.x, edge + q.y, p.y + out.y * q.x))
		var into := Vector3(p.x - out.x * 0.03, edge - 0.03, p.y - out.y * 0.03)
		var ids := [first + i]
		for v: Vector3 in row:
			ids.append(_add(v, into - v))
		rows.append(ids)
	for i in n:
		var a: Array = rows[i]
		var b: Array = rows[(i + 1) % n]
		for k in 5:
			_quad(a[k], b[k], b[k + 1], a[k + 1], l[i]["side"])


func _quad(a: int, b: int, c: int, d: int, side: float) -> void:
	for t: Array in [[a, b, c], [a, c, d]]:
		if (V[t[1]] - V[t[0]]).cross(V[t[2]] - V[t[0]]).length_squared() < 1e-10:
			continue
		T.append_array(t if side < 0.0 else [t[0], t[2], t[1]])


# A strip of snow on a rail or a ledge, where there is one under it. wall: the way to the wall a ledge is on.
func _bar(a: Vector3, b: Vector3, wide: float, wall := Vector3.ZERO) -> void:
	var n := maxi(3, ceili(a.distance_to(b) / 0.55))
	var run := PackedVector3Array()
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		var q := a.lerp(b, clampf(float(i) / n, 0.004, 0.996))
		var d := _ray(q + Vector3.UP * 0.07, q + Vector3.DOWN * 0.07)
		if d.is_empty():
			_strip(run, wide, wall)
			run.clear()
		else:
			run.append(Vector3(p.x, d["position"].y, p.z))
	_strip(run, wide, wall)


func _strip(run: PackedVector3Array, wide: float, wall: Vector3) -> void:
	if run.size() < 2:
		return
	var a := run[0]
	var b := run[-1]
	var side := (b - a).normalized().cross(Vector3.UP).normalized()
	var half := wide * 0.5
	var last := []
	for i in run.size():
		var p := run[i]
		var end := 0.0 if i == 0 or i == run.size() - 1 else 1.0
		var t := (0.036 + 0.012 * noise.get_noise_2d(p.x * 1.9 + 3.0, p.z * 1.9)) * lerpf(0.72, 1.0, clampf((wide - 0.05) / 0.07, 0.0, 1.0)) * lerpf(0.5, 1.0, end)
		var row := []
		for s: float in [-1.0, 1.0]:
			if wall.dot(side) * s > 0.5:
				row.append(p + side * s * half + Vector3.UP * t)
				continue
			var h := minf(wide * 0.24, 0.075) * (0.7 + 0.45 * noise.get_noise_2d(p.x * 3.1 + s * 8.0, p.z * 3.1 - s * 5.0)) * lerpf(0.4, 1.0, end)
			var o := (0.012 + 0.03 * minf(wide, 0.3)) * lerpf(0.5, 1.0, end)
			var line := [[half - minf(0.02, half * 0.4), -0.012], [half + o, -h]]
			line.append([half * 0.8, t] if wall == Vector3.ZERO else [half + o * 0.5, t * 0.35])
			if s > 0.0:
				line.reverse()
			for e: Array in line:
				row.append(p + side * s * float(e[0]) + Vector3.UP * float(e[1]))
		var ids := []
		for v: Vector3 in row:
			ids.append(_add(v, p - Vector3.UP * 0.015 - v))
		if not last.is_empty():
			for j in ids.size() - 1:
				_face(last[j], ids[j], ids[j + 1], last[j + 1])
		if i == 0 or i == run.size() - 1:
			for j in range(1, ids.size() - 1):
				T.append_array([ids[0], ids[j], ids[j + 1]] if i == 0 else [ids[0], ids[j + 1], ids[j]])
		last = ids


func _face(a: int, b: int, c: int, d: int) -> void:
	T.append_array([a, b, c, a, c, d])


# Small tapered icicles in groups under the level eaves.
func _icicles(l: Array, clear: Array, rng: RandomNumberGenerator) -> int:
	var made := 0
	var n := l.size()
	var wait := rng.randf_range(0.2, 0.9)
	var left := 0
	var big := 0.0
	for i in n:
		var a: Dictionary = l[i]
		var b: Dictionary = l[(i + 1) % n]
		var pa: Vector2 = a["p"]
		var ln := pa.distance_to(b["p"])
		if a["type"] != EAVE or b["type"] != EAVE or a["along"] > 0.12:
			continue
		while wait < ln:
			var k := wait / ln
			var p := pa.lerp(b["p"], k)
			var out: Vector2 = (a["out"] as Vector2).lerp(b["out"], k)
			if left <= 0:
				left = rng.randi_range(3, 7)
				big = rng.randf_range(0.14, 0.24)
			left -= 1
			wait += rng.randf_range(0.05, 0.11) if left > 0 else rng.randf_range(0.7, 1.9)
			var open := true
			for c: Array in clear:
				open = open and not (p.x > c[0] and p.x < c[1] and p.y > c[2] and p.y < c[3])
			if not open:
				continue
			var y: float = lerpf(a["edge"] - a["hang"], b["edge"] - b["hang"], k) + 0.018
			p += out * rng.randf_range(0.035, 0.06)
			_icicle(Vector3(p.x, y, p.y), big * rng.randf_range(0.35, 1.0), rng, Vector3(out.x, 0, out.y))
			made += 1
		wait -= ln
	return made


func _icicle(p: Vector3, ln: float, rng: RandomNumberGenerator, out: Vector3) -> void:
	var r := lerpf(0.009, 0.021, ln / 0.24)
	var lean := Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)) * 0.035
	var turn := rng.randf() * TAU
	var home := p - out * 0.06 + Vector3.UP * 0.06
	var last := []
	for e: Array in [[0.0, 1.25], [0.5, 0.66]]:
		var ids := []
		for j in 4:
			var a := turn + TAU * j / 4.0
			var v: Vector3 = p + (Vector3.DOWN + lean) * ln * float(e[0]) + Vector3(cos(a), 0, sin(a)) * r * float(e[1])
			ids.append(_add(v, home - v, true))
		if not last.is_empty():
			for j in 4:
				_face(last[j], ids[j], ids[(j + 1) % 4], last[(j + 1) % 4])
		last = ids
	var v := p + (Vector3.DOWN + lean) * ln
	var tip := _add(v, home - v, true)
	for j in 4:
		T.append_array([last[j], tip, last[(j + 1) % 4]])


# The lines the strings of lights follow: along the biggest sheet's eaves and gables, just under the lip, a hook every metre or so.
func _light_lines(l: Array, gap: Array) -> Array:
	var n := l.size()
	var ok := []
	for e: Dictionary in l:
		var p: Vector2 = e["p"]
		ok.append(e["type"] == EAVE and (gap.is_empty() or not (p.x > gap[0] and p.x < gap[1] and p.y > gap[2] and p.y < gap[3])))
	var from := ok.find(false)
	var runs := []
	var run := PackedVector3Array()
	for i in n + 1:
		var e: Dictionary = l[(maxi(from, 0) + i) % n]
		var out: Vector2 = (e["out"] as Vector2) * 0.035
		var here := Vector3(e["p"].x + out.x, e["edge"] - lerpf(0.155, 0.145, clampf(e["along"] * 2.0, 0.0, 1.0)), e["p"].y + out.y)
		if ok[(maxi(from, 0) + i) % n]:
			run.append(here)
		if not run.is_empty() and (i == n or not ok[(maxi(from, 0) + i) % n]):
			runs.append(run)
			run = PackedVector3Array()
	var lines := []
	for r: PackedVector3Array in runs:
		var keep := {0: true, r.size() - 1: true}
		var far := 0
		for i in r.size():
			if r[i].distance_to(r[0]) > r[far].distance_to(r[0]):
				far = i
		if r[far].distance_to(r[0]) < 0.3:
			continue
		keep[far] = true
		var stack := [[0, far], [far, r.size() - 1]]
		while not stack.is_empty():
			var s: Array = stack.pop_back()
			var worst := -1
			var off := 0.05
			for i in range(s[0] + 1, s[1]):
				var d := r[i].distance_to(Geometry3D.get_closest_point_to_segment(r[i], r[s[0]], r[s[1]]))
				if d > off:
					off = d
					worst = i
			if worst > 0:
				keep[worst] = true
				stack.append([s[0], worst])
				stack.append([worst, s[1]])
		var marks := keep.keys()
		marks.sort()
		var line := PackedVector3Array()
		for i in marks:
			line.append(r[i])
		lines.append(line)
	# past a chimney, or under the tavern's barrel, a string runs on along the same edge
	var on := func(a: PackedVector3Array, b: PackedVector3Array) -> bool:
		var way := (b[0] - a[-1]).normalized()
		return a[-1].distance_to(b[0]) < 6.0 and way.dot((a[-1] - a[-2]).normalized()) > 0.97 and way.dot((b[1] - b[0]).normalized()) > 0.97
	var i := 0
	while i < lines.size() and lines.size() > 1:
		var k := (i + 1) % lines.size()
		if on.call(lines[i], lines[k]):
			lines[i] = (lines[i] as PackedVector3Array).slice(0, -1) + (lines[k] as PackedVector3Array).slice(1)
			lines.remove_at(k)
			i = 0
		else:
			i += 1
	if lines.size() == 1 and on.call(lines[0], lines[0]):
		lines[0] = lines[0] + PackedVector3Array([lines[0][0]])
	lines = lines.filter(func(q: PackedVector3Array) -> bool: return q.size() > 2 or q[0].distance_to(q[-1]) > 0.8)
	if "--where" in OS.get_cmdline_user_args():
		for line: PackedVector3Array in lines:
			print("      lights ", line)
	return lines


# The strings themselves, as winter_pieces.gd's string_along makes them and for the same shader, with bulbs of half its corners
# (a barn takes 53 m of it, and gets them a little further apart).
func _strings(lines: Array, look: int) -> ArrayMesh:
	var b := Shapes.Bag.new()
	var dice := Shapes.Dice.new(17)
	var cols: Array = Shapes.BULBS[look]
	var made := 0
	var whole := 0.0
	for l: PackedVector3Array in lines:
		for i in l.size() - 1:
			whole += l[i].distance_to(l[i + 1])
	for l: PackedVector3Array in lines:
		var path := PackedVector3Array()
		for i in l.size() - 1:
			var hooks := maxi(1, roundi(l[i].distance_to(l[i + 1]) / 1.4))
			for k in hooks:
				var p := l[i].lerp(l[i + 1], float(k) / hooks)
				var q := l[i].lerp(l[i + 1], float(k + 1) / hooks)
				var parts := 3 if p.distance_to(q) > 0.6 else 1
				for j in parts:
					var t := float(j) / parts
					path.append(p.lerp(q, t) + Vector3.DOWN * 0.2 * t * (1.0 - t))
		path.append(l[-1])
		Shapes._wire(b, path, 0.0036, Shapes.WIRE)
		var ln := 0.0
		for i in path.size() - 1:
			ln += path[i].distance_to(path[i + 1])
		var step := ln / roundi(ln / (0.28 if whole < 40.0 else 0.34))
		var at := step * 0.5
		for i in path.size() - 1:
			var stretch := path[i].distance_to(path[i + 1])
			while at < stretch:
				_light(b, path[i].lerp(path[i + 1], at / stretch), Vector3(dice.r(-0.16, 0.16), -1.0, dice.r(-0.16, 0.16)).normalized(), cols[made % cols.size()], dice.f(), dice.f() * TAU)
				made += 1
				at += step
			at -= stretch
	var st := SurfaceTool.new()
	st.create_from(b.mesh(), 0)
	st.optimize_indices_for_cache()
	return st.commit(null, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)


func _light(b: Shapes.Bag, at: Vector3, down: Vector3, col: Color, beat: float, turn: float) -> void:
	var x := down.cross(Vector3.FORWARD).normalized().rotated(down, turn)
	var z := x.cross(down)
	var ring := func(sides: int, r: float, y: float, n: Vector2, part: float, uy: float, c: Color) -> Array:   # (n: the way it faces, out and down)
		var out := []
		for j in sides + 1:
			var o := x * cos(TAU * (j % sides) / sides) + z * sin(TAU * (j % sides) / sides)
			out.append([at + o * r + down * y, (o * n.x + down * n.y).normalized(), c, Vector2(part, uy), Vector2(beat, 0.0)])
		return out
	for e: Array in [[4, [0.0098, -0.003, Vector2(1, -0.4), 1.0, 0.0], [0.0108, 0.021, Vector2(1, 0.2), 1.0, 1.0], Shapes.SOCKET],
			[5, [0.0092, 0.018, Vector2(1, -0.35), 2.0, 0.0], [0.0178, 0.036, Vector2(1, 0.05), 2.0, 0.4], col],
			[5, [0.0178, 0.036, Vector2(1, 0.05), 2.0, 0.4], [0.0128, 0.062, Vector2(1, 0.55), 2.0, 0.75], col], [5, [0.0128, 0.062, Vector2(1, 0.55), 2.0, 0.75], [0.0, 0.0795, Vector2(0, 1), 2.0, 1.0], col]]:
		var a: Array = ring.call(e[0], e[1][0], e[1][1], e[1][2], e[1][3], e[1][4], e[3])
		var c: Array = ring.call(e[0], e[2][0], e[2][1], e[2][2], e[2][3], e[2][4], e[3])
		for j: int in e[0]:
			b.quad(a[j], c[j], c[j + 1], a[j + 1])


# ---------------------------------------------------------------- one building

var _seen := {}   # what a roof looks like -> the look that has it


# Snow blows a little way in under what hangs over a flat roof (the tavern's barrel): cell -> its height there and how far it faces up, for one sheet.
func _blown(id: int) -> Dictionary:
	var out := {}
	var edge := []
	for i in nx * nz:
		if label[i] == id and up[i] > 0.9:
			for q in [i + 1, i - 1, i + nx, i - nx]:
				if base[q] > base[i] + 0.5:
					edge.append([i, base[i], 0, up[i]])
					break
	var at := 0
	while at < edge.size():
		var e: Array = edge[at]
		at += 1
		for q: int in [e[0] + 1, e[0] - 1, e[0] + nx, e[0] - nx]:
			if out.has(q) or label[q] == id or base[q] < e[1] + 0.5:
				continue
			var a := Vector3(_px(e[0] % nx), e[1] + 0.12, _pz(e[0] / nx))
			var b := Vector3(_px(q % nx), e[1] + 0.12, _pz(q / nx))
			if e[2] >= 7.0 + 5.0 * noise.get_noise_2d(b.x * 1.3, b.z * 1.3) or not _ray(a, b).is_empty() or not _ray(b, b + Vector3.UP * 0.25).is_empty():
				continue
			var d := _ray(b, b + Vector3.DOWN * 0.2)
			if d.is_empty() or absf(d["position"].y - e[1]) > 0.04:
				continue
			out[q] = Vector2(d["position"].y, e[3])
			edge.append([q, out[q].x, e[2] + 1, e[3]])
	return out


func _bake(kind: String, look: int) -> Dictionary:
	V = PackedVector3Array()
	C = PackedColorArray()
	T = PackedInt32Array()
	var b: Node3D = load("res://scripts/hollow_buildings.gd").make(kind, look)
	root.add_child(b)
	b.global_position = ORG
	var f := PackedVector3Array()
	for c in b.get_children():
		if c.name != "FestiveSnow":
			Roofs.faces(c, Transform3D.IDENTITY, f)
	var sb := StaticBody3D.new()
	sb.collision_layer = DRAWN
	var cs := CollisionShape3D.new()
	var sh := ConcavePolygonShape3D.new()
	sh.set_faces(f)
	sh.backface_collision = true
	cs.shape = sh
	sb.add_child(cs)
	root.add_child(sb)
	sb.global_position = ORG
	for i in 2:
		await physics_frame
	_scan(f)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2512
	var more: Dictionary = MORE.get(kind, {})
	depth = more.get("depth", [])
	var count := _sheets(kind)
	var snowy := PackedFloat32Array()
	for i in nx * nz:
		if label[i] > 0:
			snowy.append_array([i, snappedf(base[i], 0.002)])
	var sum := hash(snowy)
	if _seen.has(sum):
		b.queue_free()
		sb.queue_free()
		await physics_frame
		return {"same": _seen[sum]}
	_seen[sum] = look
	var lights := []
	var most := 0
	var said := []
	var loops := []
	for id in range(1, count + 1):
		var cells := label.count(id)
		if cells == 0:
			continue
		var blown := _blown(id)
		var was := [label.duplicate(), base.duplicate(), up.duplicate(), firm.duplicate()]
		for i: int in blown:
			label[i] = id
			base[i] = blown[i].x
			firm[i] = blown[i].x
			up[i] = blown[i].y
		var ls := _blanket(id, rng)
		label = was[0]
		base = was[1]
		up = was[2]
		firm = was[3]
		said.append("%.1f m2" % (cells * CELL * CELL))
		if cells > most and not ls.is_empty():
			most = cells
			var big: Array = ls[0]
			for l: Array in ls:
				if l.size() > big.size():
					big = l
			lights = _light_lines(big, more.get("gap", []))
		loops.append_array(ls)
	if more.has("lights"):
		lights = [PackedVector3Array(more["lights"])]
	for r: Array in more.get("bars", []):
		_bar(r[0], r[1], r[2])
	for r: Array in more.get("ledges", []):
		var half: Vector2 = more["half"]
		var o: float = r[4] * 0.5 + (half.y if r[0] in ["front", "back"] else half.x)
		match r[0]:
			"front": _bar(Vector3(r[1], r[3], o), Vector3(r[2], r[3], o), r[4], Vector3.FORWARD)
			"back": _bar(Vector3(r[1], r[3], -o), Vector3(r[2], r[3], -o), r[4], Vector3.BACK)
			"left": _bar(Vector3(-o, r[3], r[1]), Vector3(-o, r[3], r[2]), r[4], Vector3.RIGHT)
			"right": _bar(Vector3(o, r[3], r[1]), Vector3(o, r[3], r[2]), r[4], Vector3.LEFT)
	var snow := T.size() / 3
	var ice := 0
	for l: Array in loops:
		ice += _icicles(l, more.get("clear", []), rng)
	var check := _check()
	var string := _strings(lights, SnowCaps.LIGHTS.get(kind, 0))
	var wires := string.surface_get_array_index_len(0) / 3
	b.queue_free()
	sb.queue_free()
	for i in 2:
		await physics_frame
	return {"mesh": _mesh(), "lights": string, "said": "%d sheets (%s), %d triangles: %d + %d of ice + %d of lights, %d icicles, %s" % [said.size(), ", ".join(said),
			T.size() / 3 + wires, snow, T.size() / 3 - snow, wires, ice, check]}


# How high the snow stands over the drawn and the solid roof (square to it), looked at from above.
func _check() -> String:
	var f := PackedVector3Array()
	for i in T:
		if C[i].a > 0.5:
			f.append(V[i])
	var tm := TriangleMesh.new()
	tm.create_from_faces(f)
	var least := 9.0
	var low := Vector3.ZERO
	var over := []
	var bare := 0
	var through := 0   # cells where the drawn roof shows
	for iz in nz:
		for ix in nx:
			var i := iz * nx + ix
			if label[i] <= 0:
				continue
			var x := _px(ix)
			var z := _pz(iz)
			var d := tm.intersect_ray(Vector3(x, base[i] + 0.3, z), Vector3.DOWN)
			if d.is_empty() or d["position"].y < base[i] - 0.3:
				bare += 1
				continue
			var y: float = d["position"].y
			var u := maxf(up[i], 0.3)
			if (y - base[i]) * u < least:
				least = (y - base[i]) * u
				low = Vector3(x, y, z)
			if (y - base[i]) * u < 0.003:
				through += 1
				if "--where" in OS.get_cmdline_user_args():
					print("      through by %.1f cm at %.2v" % [(base[i] - y) * u * 100.0, Vector3(x, base[i], z)])
			if firm[i] != NONE and absf(firm[i] - base[i]) < 0.15:
				over.append((y - firm[i]) * u * 100.0)
	over.sort()
	var at := func(k: float) -> float: return over[int((over.size() - 1) * k)] if not over.is_empty() else 0.0
	return "over the drawn roof at least %.1f cm (at %.2v), over the solid %.1f cm in the middle, 90%% under %.1f, 99%% under %.1f, most %.1f, %d cells bare, %d through" % [
			least * 100.0, low, at.call(0.5), at.call(0.9), at.call(0.99), at.call(1.0), bare, through]


func _mesh() -> ArrayMesh:
	var nrm := PackedVector3Array()
	nrm.resize(V.size())
	for i in range(0, T.size(), 3):
		for k in 3:
			var a := V[T[i + k]]
			var u := V[T[i + (k + 1) % 3]] - a
			var w := V[T[i + (k + 2) % 3]] - a
			nrm[T[i + k]] += w.cross(u).normalized() * u.angle_to(w)
	for i in nrm.size():
		nrm[i] = nrm[i].normalized() if nrm[i].length_squared() > 1e-8 else Vector3.UP
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = V
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_COLOR] = C
	arr[Mesh.ARRAY_INDEX] = T
	var st := SurfaceTool.new()
	st.create_from_arrays(arr)
	st.optimize_indices_for_cache()
	return st.commit(null, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
