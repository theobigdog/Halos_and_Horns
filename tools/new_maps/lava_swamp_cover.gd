# More to hide behind, more to climb and more to be in the Lava Swamp (Ted, Dec 27): basalt columns in the lava, raised backbone roads,
# three shacks on stilts, three lava tubes, and about 160 more props. THE ROUGH VERSION: every new structure is plain blocks standing in
# for finished pieces, at the size and place those will have.
#   godot --headless --path . -s res://tools/new_maps/lava_swamp_cover.gd -- --base=C:/.../base.json --out=res://maps/lava_swamp.json [--routes=C:/.../routes.json]
# --base is the map as it was before (git show dde761fc:maps/lava_swamp.json): its pieces are all kept as they are, the new ones go after
# them. --routes writes the ways up, for a body to try. Afterwards swamp_field_swap.gd puts the finished structures in for their blocks. Every place and number is a first guess. Not used by the game.
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const PropLib = preload("res://scripts/prop_library.gd")

const LAVA := -0.55
const FOOT := -1.2                 # how deep things stand in the lava
const PITCH := 2.25                # m between the middles of two columns
const DECK := 3.5                  # how high the road's top is
const BASALT := ["#2c2c32", "#35343b", "#27272c"]
const BONE := ["#c6b189", "#b9a47c", "#d0bf97"]
const WOOD := ["#5d4532", "#4e3929", "#6b503a"]
const ROCK := ["#43362f", "#392e29", "#4d3f36"]
# cells of the honeycomb round a middle one, by name
const CELL := {"O": Vector2i(0, 0), "A": Vector2i(1, 0), "B": Vector2i(0, 1), "C": Vector2i(-1, 1), "D": Vector2i(-1, 0), "E": Vector2i(0, -1), "F": Vector2i(1, -1),
		"G": Vector2i(-2, 1), "H": Vector2i(-2, 0)}

var main: Node
var space: PhysicsDirectSpaceState3D
var rng := RandomNumberGenerator.new()
var made := []            # the new structures
var props := []           # the new props
var keep := []            # [where (x, z), how far round it stays free of props]
var routes := []          # [name, [points a body goes by, feet height]]
var said := []
var landings := []        # where one hops from a column on to a road: nothing sticks out of its side there


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	rng.seed = 2712
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	while main.graphics == null or main.world_root == null or main.player == null:
		await process_frame
	var base: Dictionary = MapData.clean(JSON.parse_string(FileAccess.get_file_as_string(args["base"])))
	# (the candle on the stump's ledge stood in the window, which is a way out now: it goes to the near end of the road)
	for p: Dictionary in base["pieces"]:
		if p.get("prop", "") == "halloween/skull_candle" and p["pos"][1] > 3.0:
			var a := deg_to_rad(28.0)
			p["pos"] = _r(Vector3(cos(a) * 6.2 + sin(a) * 0.86, 3.68, sin(a) * 6.2 - cos(a) * 0.86))
	await _load(base)
	_pylons()
	_roads()
	_shacks()
	_tubes()
	_against_old()
	var m := base.duplicate(true)
	m["pieces"] = base["pieces"] + made
	await _load(MapData.clean(m))
	_props(base)
	m["pieces"] = m["pieces"] + props
	var c := MapData.clean(m)
	if c["pieces"].size() != m["pieces"].size():
		said.append("%d pieces were thrown out" % (m["pieces"].size() - c["pieces"].size()))
	var f := FileAccess.open(args["out"], FileAccess.WRITE)
	f.store_string(MapData.to_text(c))
	f.close()
	if args.has("routes"):
		var r := FileAccess.open(args["routes"], FileAccess.WRITE)
		r.store_string(JSON.stringify(routes))
		r.close()
	print("%d pieces: %d as before, %d new blocks, %d new props (%d props in all)" % [c["pieces"].size(), base["pieces"].size(), made.size(), props.size(),
			c["pieces"].filter(func(p): return p["type"] == "prop").size()])
	for s in said:
		print("  ! ", s)
	OS.kill(OS.get_process_id())


func _load(m: Dictionary) -> void:
	await main.load_map(m)
	for i in 4:
		await physics_frame
	space = main.world_root.get_world_3d().direct_space_state


func land(x: float, z: float) -> float:
	return maxf(main.terrain_height(Vector2(x, z)), LAVA)


# ---------------------------------------------------------------- blocks

func _r(v: Vector3) -> Array:
	return [snappedf(v.x, 0.001), snappedf(v.y, 0.001), snappedf(v.z, 0.001)]


# A block by its middle; `turn` in degrees (x, y, z), as a map has it.
func box(at: Vector3, size: Vector3, turn: Vector3, color: String, what: String) -> void:
	made.append({"type": "block", "pos": _r(at), "size": _r(size), "rot": _r(turn), "color": color})
	made[-1]["group"] = what


func pick(colors: Array) -> String:
	return colors[rng.randi() % colors.size()]


# ---------------------------------------------------------------- 1. pylons

# One six-sided column, `f` across its flats: three blocks through each other, their tops a finger apart (no two faces in one plane).
func _column(x: float, z: float, top: float, yaw: float, group: String) -> void:
	var f := PITCH - 0.55 + rng.randf_range(-0.04, 0.04)
	var color := pick(BASALT)
	for k in 3:
		var t := top - 0.012 * k
		box(Vector3(x, (t + FOOT) * 0.5, z), Vector3(f, t - FOOT, f / sqrt(3.0)), Vector3(0, yaw + 60.0 * k, 0), color, group)
	keep.append([Vector2(x, z), 1.3])


# cells: {name in CELL: how high}. Returns where each one's top is.
func _cluster(at: Vector2, yaw: float, cells: Dictionary, group: String) -> Dictionary:
	var tops := {}
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	for k: String in cells:
		var q: Vector2i = CELL[k]
		var p := b * Vector3((q.x + q.y * 0.5) * PITCH, 0, q.y * sqrt(3.0) * 0.5 * PITCH)
		tops[k] = Vector3(at.x + p.x, cells[k], at.y + p.z)
		_column(tops[k].x, tops[k].z, cells[k], yaw, group)
	# between them, where only a demon fits: in between A and B, round the middle one (or over the hollow), out on the other side
	var mid := func(names: String) -> Vector3:
		var sum := Vector3.ZERO
		for k in names:
			sum += tops[k]
		return Vector3(sum.x / names.length(), LAVA, sum.z / names.length())
	var o := Vector3(at.x, LAVA, at.y)
	var gaps := [mid.call("AB"), mid.call("ABO"), mid.call("BO"), mid.call("OBC"), mid.call("BC")] if tops.has("O") else [mid.call("AB"), o, mid.call("BC")]
	gaps.push_front(o + (gaps[0] - o) * 1.9)
	gaps.append(o + (gaps[-1] - o) * 1.9)
	routes.append(["demon: between the columns, " + group, gaps.map(func(v: Vector3): return [v.x, v.y, v.z])])
	return tops


func _way(name: String, tops: Dictionary, order: String, more := []) -> void:
	var first: Vector3 = tops[order[0]]
	var out: Vector3 = first - (tops["O"] if tops.has("O") else (tops["D"] + first) * 0.5)
	out.y = 0
	var from := first + out.normalized() * 2.0
	var line := [Vector3(from.x, land(from.x, from.z), from.z)]
	for c in order:
		line.append(tops[c])
	routes.append([name, (line + more).map(func(v: Vector3): return [v.x, v.y, v.z])])


func _pylons() -> void:
	# a peak of about 4 m, two ways to it
	var hill := {"A": 0.35, "B": 1.25, "F": 1.2, "O": 2.1, "C": 3.0, "E": 2.98, "D": 3.9}
	var a := _cluster(Vector2(-9.5, 20.0), 200.0, hill, "pylon_sw")
	_way("southwest pylons, one side", a, "ABOCD")
	_way("southwest pylons, the other side", a, "AFOED")
	# a ring with a hollow in it that only demons walk into
	var ring := {"A": 0.35, "B": 1.25, "C": 2.15, "D": 3.05, "E": 2.13, "F": 1.23}
	var r := _cluster(Vector2(-15.0, -21.0), 35.0, ring, "pylon_nw")
	_way("northwest ring, one side", r, "ABCD")
	_way("northwest ring, the other side", r, "AFED")
	# the tall one
	var tall := hill.duplicate()
	tall["G"] = 3.88
	tall["H"] = 4.8
	var t := _cluster(Vector2(1.0, -18.0), 100.0, tall, "pylon_n")
	_way("north pylons, one side", t, "ABOCGH")
	_way("north pylons, the other side", t, "AFOEDH")
	# the three the roads run by: the road lies on C and E, where D would be, and one more stands over it on its far side
	_by_the_road(Vector2(20.0, -5.0), Vector2(0.707, 0.707), "pylon_e", "east pylons")
	_by_the_road(Vector2(-20.0, 10.0), Vector2(0.0, -1.0), "pylon_w", "west pylons")
	_by_the_road(Vector2(12.0, 20.0), Vector2(0.44, 0.898), "pylon_s", "south pylons")


# `off`: from the road to the cluster's middle.
func _by_the_road(at: Vector2, off: Vector2, group: String, name: String) -> void:
	var yaw := rad_to_deg(atan2(-off.y, off.x))
	var low := DECK - 0.6 + 0.03
	var tops := _cluster(at + off * 0.55, yaw, {"A": 0.35, "B": 1.25, "F": 1.2, "O": 2.1, "C": low, "E": low - 0.015}, group)
	var on := Vector3(at.x - off.x * PITCH, DECK, at.y - off.y * PITCH)
	landings.append(tops["C"])
	landings.append(tops["E"])
	tops["H"] = Vector3(at.x - off.x * PITCH * 2.0, 4.4, at.y - off.y * PITCH * 2.0)
	_column(tops["H"].x, tops["H"].z, 4.4, yaw, group)
	var hop := func(k: String) -> Vector3:   # (straight across on to the road)
		return Vector3(tops[k].x - off.x * (0.55 + PITCH * 0.5), DECK, tops[k].z - off.y * (0.55 + PITCH * 0.5))
	_way(name + " up to the road", tops, "ABOC", [hop.call("C"), on, tops["H"]])
	_way(name + " up to the road, the other side", tops, "AFOE", [hop.call("E"), on])


# ---------------------------------------------------------------- 2. the high road

# A backbone laid flat along these points (y: how high its top is): one block a vertebra, a bar through each for what sticks out of its sides,
# something upright on every third, on one edge and then the other, and legs like ribs under every fourth.
func _road(name: String, group: String, pts: Array, legless := []) -> void:
	var c := Curve3D.new()
	c.bake_interval = 0.1
	for i in pts.size():
		var t: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)) / 6.0
		c.add_point(pts[i], -t if i > 0 else Vector3.ZERO, t if i < pts.size() - 1 else Vector3.ZERO)
	var n := roundi(c.get_baked_length() / 1.3)
	var step := c.get_baked_length() / n
	var line := []
	for i in n:
		var p := c.sample_baked((i + 0.5) * step, true)
		var d := (c.sample_baked(minf((i + 0.9) * step, c.get_baked_length()), true) - c.sample_baked((i + 0.1) * step, true)).normalized()
		var turn := Vector3(-rad_to_deg(asin(d.y)), rad_to_deg(atan2(d.x, d.z)), 0)
		var b := Basis.from_euler(Vector3(deg_to_rad(turn.x), deg_to_rad(turn.y), 0))
		line.append(p)
		keep.append([Vector2(p.x, p.z), 0.4 if p.y > 2.6 else 1.2])
		box(p - b.y * (0.3 + 0.006 * (i % 2)), Vector3(1.7, 0.6, step - 0.08), turn, pick(BONE), group)
		var clear := landings.any(func(l: Vector3) -> bool: return Vector2(p.x - l.x, p.z - l.z).length() < 2.6)
		if not clear:
			box(p - b.y * 0.33, Vector3(2.7 + 0.2 * (i % 2), 0.24, 0.36), turn, BONE[1], group)
		if i % 3 == 1 and i < n - 1 and not clear:
			var side := 1.0 if i % 6 == 1 else -1.0
			box(p + b.x * side * 0.71 + b.y * 0.42, Vector3(0.26, 1.05, 0.5), turn + Vector3(0, 0, -side * 6.0), BONE[2], group)
		if i % 4 == 2 and p.y > 2.2:
			for side: float in [-1.0, 1.0]:
				var foot := p + b.x * side * 1.35
				if legless.any(func(l: Vector3) -> bool: return Vector2(foot.x - l.x, foot.z - l.y).length() < l.z):
					continue
				var high := p.y - 0.45 - FOOT
				box(p + b.x * side * 0.98 + Vector3(0, -0.45 - high * 0.5, 0), Vector3(0.34, high / cos(deg_to_rad(9.0)), 0.4), Vector3(0, turn.y, side * 9.0), BONE[0], group)
	routes.append(["the road, " + name, line.map(func(v: Vector3): return [v.x, v.y, v.z])])
	said.append("%s: %.0f m, %d vertebrae" % [name, c.get_baked_length(), n])


# Fallen vertebrae to climb by: [x, z, top]
func _steps(name: String, group: String, list: Array, yaw: float, end: Vector3, colors := BONE, wide := 1.25) -> void:
	var line := []
	for i in list.size():
		var s: Array = list[i]
		var g := land(s[0], s[1])
		box(Vector3(s[0], (s[2] + g - 0.5) * 0.5, s[1]), Vector3(wide, s[2] - g + 0.5, wide), Vector3(0, yaw + (7.0 if i % 2 else -6.0), 0), pick(colors), group)
		keep.append([Vector2(s[0], s[1]), 1.2])
		line.append(Vector3(s[0], s[2], s[1]))
	var from := (line[0] as Vector3) + ((line[0] - line[1]) as Vector3).normalized() * Vector3(1, 0, 1) * 1.7
	line.push_front(Vector3(from.x, land(from.x, from.z), from.z))
	line.append(end)
	keep.append([Vector2(from.x, from.z), 0.8])
	routes.append([name, line.map(func(v: Vector3): return [v.x, v.y, v.z])])


func _roads() -> void:
	# where both begin: a broad one at the end of the limb outside the stump's window (28 degrees round from +x)
	var d := Vector3(cos(deg_to_rad(28.0)), 0, sin(deg_to_rad(28.0)))
	box(d * 7.0 + Vector3(0, 3.68 - 0.35, 0), Vector3(2.5, 0.7, 2.5), Vector3(0, -28.0, 0), BONE[2], "road_e")
	for side: float in [-0.8, 0.8]:
		var p := d * 7.2 + Vector3(-d.z, 0, d.x) * side
		box(Vector3(p.x, (3.2 + FOOT) * 0.5, p.z), Vector3(0.4, 3.2 - FOOT, 0.4), Vector3(0, -28.0, 0), BONE[0], "road_e")
	for e: Array in [["east", [Vector3(9.0, DECK, 2.4)]], ["west", [Vector3(6.2, DECK, 5.4), Vector3(5.4, DECK, 8.0)]]]:
		routes.append(["out of the stump's window, to the %s road" % e[0], ([d * 2.7 + Vector3(0, 3.7, 0), d * 5.0 + Vector3(0, 3.7, 0), d * 7.0 + Vector3(0, 3.68, 0)] + e[1]).map(func(v: Vector3): return [v.x, v.y, v.z])])
	var y := DECK
	_road("east", "road_e", [Vector3(7.4, 3.6, 2.9), Vector3(10.0, y, 1.6), Vector3(14.2, y, -2.2), Vector3(18.41, y, -6.59), Vector3(22.8, y, -11.2), Vector3(28.0, y, -14.4), Vector3(31.0, y, -17.8),
			Vector3(32.0, 3.1, -20.4), Vector3(32.0, land(32.0, -24.6) + 0.12, -24.6)])
	_road("west", "road_w", [Vector3(6.3, 3.6, 4.6), Vector3(5.6, y, 7.6), Vector3(2.4, y, 10.1), Vector3(-3.0, y, 11.0), Vector3(-9.0, y, 13.0), Vector3(-15.0, y, 12.9), Vector3(-20.0, y, 12.25), Vector3(-26.0, y, 11.8),
			Vector3(-33.5, y + 0.2, 10.95)], [Vector3(0.9, 10.0, 2.6)])
	_road("to the skull", "road_s", [Vector3(9.2, y, 18.9), Vector3(11.01, y, 17.98), Vector3(16.0, y, 15.7), Vector3(20.5, y, 14.5), Vector3(24.4, y - 0.05, 13.7)])
	_steps("fallen bones by the stump's front, to the west road", "road_w", [[-6.9, 9.1, 0.85], [-5.4, 9.1, 1.72], [-3.9, 9.1, 2.6]], 0.0, Vector3(-3.4, y, 11.1))
	_steps("fallen bones by the skull, to its road", "road_s", [[16.95, 12.9, 0.3], [18.3, 12.8, 1.15], [19.65, 12.8, 2.0], [21.0, 12.6, 2.8]], 0.0, Vector3(21.2, y, 14.3))


# ---------------------------------------------------------------- 3a. shacks

# Its front looks to its own +z; `plank`: how far the gangplank reaches. The floor lies level, everything else a few degrees off true.
func _shack(name: String, group: String, at: Vector2, yaw: float, plank: float) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	var o := Vector3(at.x, 0, at.y)
	var top := 0.85                 # the floor: 1.2 m to crawl in under it
	var put := func(p: Vector3, size: Vector3, turn: Vector3, color: String) -> void:
		box(o + b * p, size, turn + Vector3(0, yaw, 0), color, group)
	put.call(Vector3(0, top - 0.1, 0), Vector3(4.0, 0.2, 4.0), Vector3.ZERO, WOOD[0])
	for c: Array in [[-1.86, -1.86, 3.2], [1.86, -1.86, 3.3], [-1.86, 1.86, 3.05], [1.86, 1.86, 3.45]]:
		put.call(Vector3(c[0], (c[2] + FOOT) * 0.5, c[1]), Vector3(0.24, c[2] - FOOT, 0.24), Vector3(rng.randf_range(-1.5, 1.5), rng.randf_range(-9, 9), rng.randf_range(-1.5, 1.5)), WOOD[1])
	var wall := func(x: float, z: float, wide: float, from: float, to: float, side: bool) -> void:
		put.call(Vector3(x, top + (from + to) * 0.5, z), Vector3(0.12, to - from, wide) if side else Vector3(wide, to - from, 0.12),
				Vector3(rng.randf_range(-1.6, 1.6), 0, 0) if not side else Vector3(0, 0, rng.randf_range(-1.6, 1.6)), pick(WOOD))
	# front: an open doorway 1.1 m wide
	wall.call(-1.2, 1.88, 1.3, -0.12, 2.3, false)
	wall.call(1.2, 1.9, 1.3, -0.15, 2.35, false)
	wall.call(0.0, 1.95, 1.5, 2.12, 2.45, false)
	# back: a gap of 0.56 m only a demon fits
	wall.call(-0.45, -1.88, 2.8, -0.12, 2.2, false)
	wall.call(1.67, -1.9, 0.32, -0.14, 2.3, false)
	wall.call(1.2, -1.96, 0.9, 1.3, 2.25, false)
	put.call(Vector3(1.23, 0.16 - 0.6, -2.75), Vector3(0.95, 1.2, 0.9), Vector3(0, 8, 0), ROCK[0])   # (a stone to get up to it by)
	# left: a window (0.75 m high: a demon crouches through it)
	wall.call(-1.88, 0.0, 3.5, -0.13, 0.95, true)
	wall.call(-1.9, 0.0, 3.5, 1.7, 2.3, true)
	wall.call(-1.93, -1.2, 1.15, 0.9, 1.75, true)
	wall.call(-1.94, 1.2, 1.15, 0.88, 1.74, true)
	# right: no way through, shelves on it
	wall.call(1.9, 0.0, 3.55, -0.14, 2.4, true)
	for h: float in [0.78, 1.58]:
		put.call(Vector3(1.5, top + h - 0.04, 0.1), Vector3(0.62, 0.08, 2.7), Vector3.ZERO, WOOD[2])
		for z: float in [-1.1, 1.3]:
			put.call(Vector3(1.55, top + h - 0.2, z), Vector3(0.44, 0.24, 0.07), Vector3.ZERO, WOOD[1])
	# roof: two slopes that don't quite agree, too steep to stand on (over 50 degrees): there is no way up there but flying. And its gables
	var skew := rng.randf_range(-3.0, 3.0)
	put.call(Vector3(-1.2, top + 3.62, 0.05), Vector3(4.15, 0.14, 4.7), Vector3(1.2, skew, 53.0), WOOD[2])
	put.call(Vector3(1.16, top + 3.70, 0.0), Vector3(4.0, 0.14, 4.5), Vector3(-1.0, skew + 1.2, -55.0), WOOD[0])
	for z: float in [-1.86, 1.84]:
		wall.call(0.05, z, 2.55, 2.2, 3.15, false)
		wall.call(-0.05, z + 0.02, 1.35, 3.1, 4.0, false)
	# the gangplank
	var from := o + b * Vector3(0, top - 0.03, 1.95)
	var to := o + b * Vector3(0, 0, 1.95 + plank)
	to.y = land(to.x, to.z) + 0.05
	var d := (to - from)
	var l := d.length()
	d = d.normalized()
	box((from + to) * 0.5 - Vector3(0, 0.05, 0), Vector3(1.15, 0.1, l), Vector3(-rad_to_deg(asin(d.y)), rad_to_deg(atan2(d.x, d.z)), 0), WOOD[2], group)
	keep.append([Vector2(at.x, at.y), 2.9])
	for k in 5:
		var p := from.lerp(to, k / 3.0)
		keep.append([Vector2(p.x, p.z), 1.0])
	var on := to + d * Vector3(1, 0, 1) * 1.2
	routes.append(["into " + name, [on, to, from, o + b * Vector3(0, top, 0.6), o + b * Vector3(-0.6, top, -0.8)].map(func(v: Vector3): return [v.x, v.y, v.z])])
	routes.append(["demon: into %s by the back" % name, [o + b * Vector3(1.23, LAVA, -4.4), o + b * Vector3(1.23, 0.16, -2.75), o + b * Vector3(1.23, top, -1.5), o + b * Vector3(0.6, top, -0.6)].map(func(v: Vector3): return [v.x, v.y, v.z])])
	routes.append(["crawl: under " + name, [o + b * Vector3(-3.2, LAVA, 0.3), o + b * Vector3(3.2, LAVA, 0.3)].map(func(v: Vector3): return [v.x, v.y, v.z])])
	shack_at.append([name, o, b, top])


var shack_at := []
var tube_at := []


func _shacks() -> void:
	_shack("the north shack", "shack_n", Vector2(-1.8, -25.0), 180.0, 3.4)
	_shack("the east shack", "shack_e", Vector2(26.4, 0.2), 0.0, 3.0)
	_shack("the west shack", "shack_w", Vector2(-25.0, 16.0), -90.0, 3.6)


# ---------------------------------------------------------------- 3b. lava tubes

# 10 m long along its own z, 2.4 m wide and 2.2 m high inside. `gone`: which of its four stretches has fallen in. `out`: which side its steps are on.
func _tube(name: String, group: String, at: Vector2, yaw: float, gone: int, out: float) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	var o := Vector3(at.x, 0, at.y)
	var g := func(p: Vector3) -> float:
		var w := o + b * p
		return land(w.x, w.z)
	var put := func(p: Vector3, size: Vector3, turn: Vector3) -> void:
		box(o + b * p, size, turn + Vector3(0, yaw, 0), pick(ROCK), group)
	# the sides, three lengths each with a hole of 0.56 m between them
	for side: float in [-1.0, 1.0]:
		var z := -5.0
		for l: float in ([2.6, 3.5, 2.78] if side < 0 else [3.3, 2.7, 2.88]):
			var mid := z + l * 0.5
			var h: float = g.call(Vector3(side * 1.4, 0, mid))
			put.call(Vector3(side * 1.41, h + 0.45, mid), Vector3(0.42, 2.1 + rng.randf_range(-0.03, 0.03), l), Vector3(0, rng.randf_range(-0.7, 0.7), 0))
			z += l + 0.56
	# the haunches and the roof, stretch by stretch as the land goes
	var tops := []
	for i in 4:
		var mid := -3.75 + 2.5 * i
		var h := -9.0
		for x: float in [-1.8, -1.2, 0.0, 1.2, 1.8]:
			for dz: float in [-0.9, 0.9]:
				h = maxf(h, g.call(Vector3(x, 0, mid + dz)))
		var wob := rng.randf_range(-0.05, 0.05)
		tops.append(h + 2.75 + wob)
		for side: float in [-1.0, 1.0]:
			if i == gone and side == out:
				continue
			put.call(Vector3(side * 1.2, h + 1.88 + wob, mid), Vector3(0.36, 1.25, 2.46), Vector3(0, rng.randf_range(-1.2, 1.2), side * 38.0))
		if i != gone:
			put.call(Vector3(0, h + 2.57 + wob, mid), Vector3(2.0, 0.36, 2.47), Vector3(rng.randf_range(-1.5, 1.5), rng.randf_range(-2, 2), rng.randf_range(-2.5, 2.5)))
		else:
			# what fell: a slab leaning on the far side, and a lump
			put.call(Vector3(-out * 0.78, h + 0.62, mid - 0.45), Vector3(0.3, 1.7, 1.2), Vector3(0, 6, -out * 24.0))
			put.call(Vector3(out * 1.75, h + 0.2, mid + 0.3), Vector3(0.9, 0.9, 1.1), Vector3(12, 25, 8))
	# steps up to the roof, one lot by each mouth
	for e: Array in [[-1.0, 0], [1.0, 3]]:
		var list := []
		var foot := o + b * Vector3(out * 2.3, 0, e[0] * 7.2)
		var low := land(foot.x, foot.z)
		for k in 3:
			var w := o + b * Vector3(out * 2.3, 0, e[0] * (6.2 - 1.3 * k))
			list.append([w.x, w.z, lerpf(low, tops[e[1]], (k + 1) / 4.0)])
		var up := o + b * Vector3(0, 0, e[0] * 3.3)
		_steps("onto %s, %s end" % [name, "one" if e[0] < 0 else "the other"], group, list, yaw, Vector3(up.x, tops[e[1]], up.z), ROCK, 1.2)
	var a := o + b * Vector3(0, 0, -6.2)
	var z := o + b * Vector3(0, 0, 6.2)
	var bend := o + b * Vector3(out * 0.45, 0, -3.75 + 2.5 * gone)
	routes.append(["through " + name, [a, bend, z].map(func(v: Vector3): return [v.x, land(v.x, v.z), v.z])])
	for p: Vector3 in [a, z, bend]:
		keep.append([Vector2(p.x, p.z), 1.0])
	# (its holes: on the -x side after 2.6 and 6.66 m, on the +x side after 3.3 and 6.56)
	for hole: Array in [[-1.0, -5.0 + 2.6 + 0.28], [1.0, -5.0 + 3.3 + 0.28]]:
		var i := o + b * Vector3(hole[0] * 3.0, 0, hole[1])
		var j := o + b * Vector3(0, 0, hole[1])
		routes.append(["demon: a side hole of " + name, [i, j].map(func(v: Vector3): return [v.x, land(v.x, v.z), v.z])])
		keep.append([Vector2(i.x, i.z), 0.8])
	tube_at.append([name, o, b, gone, out])


func _tubes() -> void:
	_tube("the west tube", "tube_w", Vector2(-34.4, 12.2), 0.0, 2, 1.0)
	_tube("the east tube", "tube_e", Vector2(34.4, 21.5), 0.0, 2, -1.0)
	_tube("the north tube", "tube_n", Vector2(24.0, -33.6), 90.0, 2, 1.0)


# ---------------------------------------------------------------- what the new blocks run into

func _against_old() -> void:
	var q := PhysicsShapeQueryParameters3D.new()
	q.collision_mask = 1
	var hits := {}
	for p: Dictionary in made:
		var s := BoxShape3D.new()
		s.size = MapData.vec(p["size"])
		q.shape = s
		q.transform = Transform3D(Basis.from_euler(MapData.rot_rad(p)), MapData.vec(p["pos"]))
		for h in space.intersect_shape(q, 8):
			var n: Node = h["collider"]
			while n.get_parent() != main.world_root:
				n = n.get_parent()
			if n.find_child("Land", true, false) != null or "Wall" in str(n.name) or "Floor" in str(n.name):
				continue
			var k := "%s runs into %s at %s" % [p["group"], n.name, (n as Node3D).position.snapped(Vector3.ONE * 0.1)]
			if not hits.has(k):
				hits[k] = []
			hits[k].append(MapData.vec(p["pos"]).snapped(Vector3.ONE * 0.1))
	for k in hits:
		said.append("%s: %s" % [k, hits[k].slice(0, 4)])


# ---------------------------------------------------------------- 4. props

const CAMP := ["crate", "barrel", "dungeon/stool", "bench", "med_bucket", "med_sack", "dungeon/barrel_small", "tool_sawhorse", "crate", "tool_axe_block"]
const GRAVES := ["halloween/gravestone", "halloween/grave_A", "halloween/gravemarker_A", "halloween/grave_B", "acre_cross", "halloween/gravemarker_B", "halloween/coffin", "halloween/gravestone", "acre_obelisk", "halloween/skull"]
const BARRELS := ["dungeon/barrel_large", "barrel", "dungeon/barrel_small", "dungeon/keg", "powder_keg", "barrel", "dungeon/barrel_small", "crate", "powder_keg"]
const BONES := ["halloween/skull", "halloween/bone_C", "med_bucket", "halloween/skull", "crate", "med_sack", "halloween/ribcage", "dungeon/stool", "med_cage"]
# [middle, what sort, how many]
const LOTS := [[Vector2(-31.5, 18.5), CAMP, 8], [Vector2(-31, -19), GRAVES, 8], [Vector2(-20, -31.5), BARRELS, 8], [Vector2(5, -34), BONES, 8], [Vector2(26, -29), GRAVES, 8], [Vector2(32.5, -19), CAMP, 8],
		[Vector2(33, 9.5), GRAVES, 8], [Vector2(30, 19), CAMP, 8], [Vector2(25, 31), BARRELS, 8], [Vector2(8, 33.5), CAMP, 8], [Vector2(-8, 32.5), BARRELS, 8], [Vector2(-24, 32.5), GRAVES, 8], [Vector2(-32, 29), BONES, 8],
		[Vector2(9.5, 7), BARRELS, 8], [Vector2(-8, -7.5), CAMP, 8], [Vector2(-29.5, -1.5), BONES, 8]]
const SHELF := ["books", "med_tankard", "dungeon/bottle_A_brown", "dungeon/candle_triple", "dungeon/bottle_B_green", "books", "dungeon/stool"]
# the middles of the ways across the lava stay clear (tools/swamp_starter.gd WAYS)
const WAYS := [[Vector2(0.5, 13), Vector2(1.6, 21), Vector2(-0.5, 31)], [Vector2(-13, -1), Vector2(-21, -4.5), Vector2(-31, -3)], [Vector2(-6, -12), Vector2(-10.5, -20), Vector2(-9, -31)], [Vector2(13, 3), Vector2(20, 6.5), Vector2(31, 5)]]

var ground_rid: RID


# Set down for good: a body where it stands, so the next ones keep off it.
func _stand(id: String, at: Vector3, yaw: float) -> void:
	props.append({"type": "prop", "prop": id, "pos": [snappedf(at.x, 0.01), snappedf(at.y, 0.01), snappedf(at.z, 0.01)], "rot": [0, snappedf(yaw, 1.0), 0]})
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = PropLib.make_shape(id)
	cs.position.y = PropLib.height(id) * 0.5
	body.add_child(cs)
	body.position = at
	body.rotation.y = deg_to_rad(yaw)
	main.world_root.add_child(body)
	PhysicsServer3D.body_set_state(body.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, body.global_transform)


# Is there room for it there, `clear` m round it? (Not looking at the land, which it stands on.)
func _room(id: String, at: Vector3, yaw: float, clear: float) -> bool:
	var s := PropLib.dims_of(PropLib.TYPES[id])
	var q := PhysicsShapeQueryParameters3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(s.x + clear * 2.0, s.y, s.z + clear * 2.0)
	q.shape = bs
	q.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at + Vector3(0, s.y * 0.5 + 0.05, 0))
	q.collision_mask = 1
	q.exclude = [ground_rid] if ground_rid.is_valid() else []
	return space.intersect_shape(q, 1).is_empty()


func _on_land(id: String, mid: Vector2, wide: float) -> bool:
	var s := PropLib.dims_of(PropLib.TYPES[id])
	for tries in 160:
		var a := rng.randf() * TAU
		var p := mid + Vector2(cos(a), sin(a)) * wide * sqrt(rng.randf()) * (0.55 + 0.45 * minf(tries / 60.0, 1.0))
		var half := Vector2(s.x, s.z).length() * 0.5
		if not main.EDGE.within(p.x, p.y, half + 0.35):
			continue
		if keep.any(func(k: Array) -> bool: return (k[0] as Vector2).distance_to(p) < float(k[1]) + half * 0.8):
			continue
		var y := land(p.x, p.y)
		var lo := y
		var hi := y
		for c in 8:
			var e := land(p.x + cos(c * TAU / 8.0) * half * 0.8, p.y + sin(c * TAU / 8.0) * half * 0.8)
			lo = minf(lo, e)
			hi = maxf(hi, e)
		if lo < LAVA + 0.3 or hi - lo > 0.13 + half * 0.12:
			continue
		var yaw := rng.randf() * 360.0
		var at := Vector3(p.x, y, p.y)
		if _room(id, at, yaw, 0.16):
			_stand(id, at, yaw)
			return true
	return false


func _props(base: Dictionary) -> void:
	for n: Node in main.world_root.find_children("Land", "CollisionShape3D", true, false):
		ground_rid = (n.get_parent() as CollisionObject3D).get_rid()
	for p: Dictionary in base["pieces"]:
		var at := Vector2(p["pos"][0], p["pos"][2])
		if p["type"] == "prop":
			keep.append([at, 0.75])
			if not _room(p["prop"], MapData.vec(p["pos"]), float(p.get("rot", [0, 0, 0])[1]), -0.02) and p["pos"][1] < 0.16 or p["pos"][1] > 3.0:
				said.append("does %s at %s stand clear?" % [p["prop"], p["pos"]])
			var was := props.size()
			_stand(p["prop"], MapData.vec(p["pos"]), float(p.get("rot", [0, 0, 0])[1]))
			props.resize(was)   # (only its body: it is on the map already)
		elif p["type"] in ["angel_spawn", "demon_spawn"]:
			keep.append([at, 4.2])
		elif p["type"] == "shrine":
			keep.append([at, 2.8])
	for w: Array in WAYS:
		for k in 13:
			keep.append([(w[0] as Vector2).lerp(w[1], k / 12.0), 0.55])
			keep.append([(w[1] as Vector2).lerp(w[2], k / 12.0), 0.55])
	for lot: Array in LOTS:
		var got := 0
		for i in (lot[1] as Array).size():
			if got < int(lot[2]):
				got += 1 if _on_land(lot[1][i], lot[0], 3.1) else 0
		for more in 12:   # (whatever still fits, small ones)
			if got < int(lot[2]):
				got += 1 if _on_land(["dungeon/barrel_small", "med_bucket", "crate", "halloween/skull", "dungeon/stool"][more % 5], lot[0], 4.0) else 0
		if got < int(lot[2]):
			said.append("only %d of %d props round %s" % [got, lot[2], lot[0]])
	# in the shacks: three on the shelves, two on the floor
	for i in shack_at.size():
		var o: Vector3 = shack_at[i][1]
		var b: Basis = shack_at[i][2]
		var top: float = shack_at[i][3]
		for e: Array in [[SHELF[(i * 3) % 7], Vector3(1.47, top + 0.78, -0.6)], [SHELF[(i * 3 + 1) % 7], Vector3(1.47, top + 0.78, 0.75)], [SHELF[(i * 3 + 2) % 7], Vector3(1.47, top + 1.58, 0.15)],
				[["dungeon/barrel_small", "crate", "med_bucket"][i], Vector3(-1.2, top, 0.95)], [["med_sack", "powder_keg", "dungeon/barrel_small"][i], Vector3(-1.2, top, -1.1)]]:
			var at := o + b * (e[1] as Vector3)
			var yaw := rad_to_deg(b.get_euler().y) + (90.0 if e[1].x > 0 else rng.randf_range(-20, 20))
			if _room(e[0], at, yaw, 0.05):
				_stand(e[0], at, yaw)
			else:
				said.append("no room for %s in %s" % [e[0], shack_at[i][0]])
	# in the tubes: three each, along the walls: anything loose in the way through gets kicked along until it jams
	for i in tube_at.size():
		for e: Array in [["dungeon/barrel_small", -0.72, -4.1], [["halloween/skull", "powder_keg", "med_bucket"][i], 0.74, -3.1], ["med_sack", -0.75, 4.3]]:
			var ok := false
			for nudge: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5]:
				var at: Vector3 = tube_at[i][1] + (tube_at[i][2] as Basis) * Vector3(e[1], 0, e[2] + nudge)
				at.y = land(at.x, at.z)
				if not ok and _room(e[0], at, 0.0, 0.07):
					_stand(e[0], at, 0.0)
					ok = true
			if not ok:
				said.append("no room for %s in %s" % [e[0], tube_at[i][0]])
	# up high: on columns and along the edge of the roads
	for e: Array in [["med_bucket", "pylon_sw", 3.9], ["halloween/skull", "pylon_nw", 3.05], ["dungeon/stool", "pylon_n", 4.8], ["med_bucket", "pylon_n", 3.0], ["dungeon/stool", "pylon_e", 4.4], ["halloween/skull", "pylon_w", 4.4], ["med_bucket", "pylon_s", 4.4]]:
		var c: Array = made.filter(func(p: Dictionary) -> bool: return p["group"] == e[1] and absf(p["pos"][1] + p["size"][1] * 0.5 - e[2]) < 0.003)
		if c.is_empty():
			said.append("no column %s in %s" % [e[2], e[1]])
			continue
		var all: Array = made.filter(func(p: Dictionary) -> bool: return p["group"] == e[1])
		var mid := Vector2.ZERO
		for p: Dictionary in all:
			mid += Vector2(p["pos"][0], p["pos"][2]) / all.size()
		var far := (Vector2(c[0]["pos"][0], c[0]["pos"][2]) - mid).normalized() * 0.42
		var at := Vector3(c[0]["pos"][0] + far.x, e[2], c[0]["pos"][2] + far.y)
		if _room(e[0], at, 20.0, 0.05):
			_stand(e[0], at, 20.0)
		else:
			said.append("no room for %s on %s" % [e[0], e[1]])
	for r: Array in routes:
		if not str(r[0]).begins_with("the road"):
			continue
		var line: Array = r[1]
		for k: int in ([5, 21] if line.size() > 20 else [6]):
			var a := Vector3(line[k][0], line[k][1], line[k][2])
			var along := (Vector3(line[k + 1][0], 0, line[k + 1][2]) - Vector3(a.x, 0, a.z)).normalized()
			var done := false
			for side: float in [0.56, -0.56]:
				var at := a + Vector3(-along.z, 0, along.x) * side
				var id := "dungeon/stool" if k == 5 else "med_bucket"
				if not done and _room(id, at, rad_to_deg(atan2(along.x, along.z)), 0.03):
					_stand(id, at, rad_to_deg(atan2(along.x, along.z)))
					done = true
			if not done:
				said.append("no room on %s at %s" % [r[0], a])
