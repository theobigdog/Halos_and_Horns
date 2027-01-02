# The stone of the map The Undercroft: archways, a crawl hole, columns, vaulted ceiling bays, the great stair, a great hearth,
# a wine rack, a candle niche, a long carpet. "building" kinds, structures you can't be. Shapes: undercroft_shapes.gd; materials:
# undercroft_shaders.gd (and the dungeon walls' own stone, refined_masonry.gd, wherever a piece stands in a row of those walls).
#
# Origin the bottom middle, front +z, but: uc_vault hangs up from its origin (the middle of the bay, at the height its corners
# spring from), and uc_niche's is its back's bottom middle, for a wall. What is solid is laid out here, by hand.
extends RefCounted

const Shapes = preload("res://scripts/undercroft_shapes.gd")
const Mats = preload("res://scripts/undercroft_shaders.gd")
const Lamp = preload("res://scripts/lamp.gd")

const KINDS := {
	"uc_arch": "Round archway in a wall", "uc_crawl": "Crawl hole in a wall (demons only)", "uc_column": "Stone column", "uc_column_tall": "Stone column, tall",
	"uc_vault": "Vaulted ceiling bay", "uc_stair": "Great stone stair", "uc_hearth": "Great hearth (burning)", "uc_wine_rack": "Wine rack",
	"uc_niche": "Candle niche (for a wall)", "uc_door_arch": "Stepped portal in a wall", "uc_runner": "Long carpet, faded red",
}
const SIZES := {
	"uc_arch": Vector3(3.0, 3.0, 0.86), "uc_crawl": Vector3(3.0, 3.0, 0.8), "uc_column": Vector3(1.15, 3.0, 1.15), "uc_column_tall": Vector3(1.4, 6.0, 1.4),
	"uc_vault": Vector3(4.0, 1.4, 4.0), "uc_stair": Vector3(5.6, 3.86, 5.5), "uc_hearth": Vector3(3.0, 2.9, 1.2), "uc_wine_rack": Vector3(2.4, 2.1, 0.55),
	"uc_niche": Vector3(0.8, 1.1, 0.3), "uc_door_arch": Vector3(3.0, 3.0, 1.04), "uc_runner": Vector3(1.6, 0.02, 3.0),
}
const LOOKS := {
	"uc_vault": ["Rosette boss", "Halo boss", "Horned boss"], "uc_stair": ["Bare stone", "Faded red runner"],
	"uc_wine_rack": ["Full", "Half empty"], "uc_niche": ["Three candles", "One candle, burnt low"],
	"uc_runner": ["Middle", "End, fringed"],   # (laid end to end every 3 m along z)
}
const LIGHTS := ["uc_niche"]   # (these take a lamp's Brightness: light_dim.gd)
# Their own light, holy_lights.gd's way: a small lamp that lights all but the piece, and a soft flat one for the piece itself.
const GLOWS := {
	"uc_niche#0": {"at": Vector3(0.0, 0.66, 0.5), "color": Color(1.0, 0.72, 0.4), "energy": 0.8, "range": 4.5, "fill": 0.75},
	"uc_niche#1": {"at": Vector3(0.0, 0.5, 0.45), "color": Color(1.0, 0.68, 0.36), "energy": 0.45, "range": 3.5, "fill": 0.45},
	"uc_hearth#0": {"at": Vector3(0.0, 0.7, 0.95), "color": Color(1.0, 0.55, 0.24), "energy": 1.5, "range": 7.0, "fill": 0.6},
}
const FIXTURE_LAYER := 1 << 18   # (holy_lights.gd's)

static var _built := {}    # kind#look -> [[name, mesh, material], ...]
static var _solids := {}   # kind -> [[shape, where], ...]


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func size(kind: String) -> Vector3:
	return SIZES[kind]


static func looks(kind: String) -> Array:
	return LOOKS.get(kind, [])


static func cats(kind: String) -> Array:
	match kind:
		"uc_hearth": return ["Dungeon", "Kitchen"]
		"uc_niche": return ["Dungeon", "Lighting"]
		"uc_wine_rack": return ["Dungeon", "Furniture"]
		"uc_runner": return ["Dungeon", "Decorations"]
	return ["Dungeon", "Fences/pillars/walls"]


# Every material a piece here may use (fx_warmup.gd draws each once behind the menus).
static func materials() -> Array:
	return Mats.materials()


static func make(kind: String, look := 0) -> Node3D:
	look = clampi(look, 0, maxi(looks(kind).size() - 1, 0))
	var key := "%s#%d" % [kind, look]
	if not _built.has(key):
		_built[key] = Shapes.build(kind, look)
	var root := Node3D.new()
	root.name = kind.to_pascal_case()
	for e: Array in _built[key]:
		var mi := MeshInstance3D.new()
		mi.name = e[0]
		mi.mesh = e[1]
		mi.set_meta("no_collide", true)
		Mats.dress(mi, e[2])
		root.add_child(mi)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	if not _solids.has(kind):
		_solids[kind] = solids(kind)
	for s: Array in _solids[kind]:
		var cs := CollisionShape3D.new()
		cs.shape = s[0]
		cs.position = s[1]
		body.add_child(cs)
	root.add_child(body)
	if GLOWS.has(key):
		_lamp(root, GLOWS[key])
	return root


static func _lamp(root: Node3D, g: Dictionary) -> void:
	for c in root.get_children():
		if c is MeshInstance3D:
			c.layers = FIXTURE_LAYER
	var pair := []
	for i in 2:
		var l := OmniLight3D.new()
		l.name = ["Light", "Fill"][i]
		l.light_color = g["color"]
		l.light_energy = g["energy"] if i == 0 else g["fill"]
		l.omni_range = g["range"] if i == 0 else 4.0
		l.shadow_enabled = false
		l.light_specular = 0.0
		l.light_volumetric_fog_energy = 0.0
		l.light_cull_mask = 0xFFFFF & ~FIXTURE_LAYER if i == 0 else FIXTURE_LAYER
		pair.append(l)
	pair[1].omni_attenuation = 0.0
	pair[0].add_child(pair[1])
	var lamp := Lamp.new()
	lamp.name = "Lamp"
	lamp.position = g["at"]
	lamp.setup(pair[0], false, 0.0)
	root.add_child(lamp)


# ---------------------------------------------------------------- what is solid

static func _box(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> Array:
	var b := BoxShape3D.new()
	b.size = Vector3(x1 - x0, y1 - y0, z1 - z0)
	return [b, Vector3(x0 + x1, y0 + y1, z0 + z1) * 0.5]


static func _hull(pts: Array) -> Array:
	var c := ConvexPolygonShape3D.new()
	c.points = PackedVector3Array(pts)
	return [c, Vector3.ZERO]


# An outline in x, y, from z = -half to half.
static func _prism(outline: Array, half: float) -> Array:
	var pts := []
	for p: Vector2 in outline:
		pts.append(Vector3(p.x, p.y, -half))
		pts.append(Vector3(p.x, p.y, half))
	return _hull(pts)


static func _drum(r0: float, r1: float, y0: float, y1: float, at := Vector3.ZERO, n := 16) -> Array:
	var pts := []
	for i in n:
		var a := TAU * (i + 0.5) / n
		var d := Vector3(cos(a), 0, sin(a)) / cos(PI / n) * 0.99
		pts.append(at + d * r0 + Vector3.UP * y0)
		pts.append(at + d * r1 + Vector3.UP * y1)
	return _hull(pts)


static func solids(kind: String) -> Array:
	match kind:
		"uc_arch": return _opening(Shapes.ARCH, 0.385)
		"uc_crawl": return _opening(Shapes.CRAWL, 0.385)
		"uc_door_arch": return _portal()
		"uc_column": return _column(3.0, 0.575)
		"uc_column_tall": return _column(6.0, 0.7)
		"uc_vault": return _vault()
		"uc_stair": return _stair()
		"uc_hearth":
			return [_box(-1.5, -0.98, 0.0, 1.32, -0.6, 0.44), _box(0.98, 1.5, 0.0, 1.32, -0.6, 0.44),
				_box(-0.98, 0.98, 0.0, 1.32, -0.6, 0.3),   # (the fire box, shut: nobody stands in the fire)
				_box(-0.98, 0.98, 0.0, 0.07, 0.3, 0.6),
				_box(-1.5, 1.5, 1.32, 1.7, -0.6, 0.58),
				_hull([Vector3(-1.36, 1.7, -0.6), Vector3(1.36, 1.7, -0.6), Vector3(1.36, 1.7, 0.42), Vector3(-1.36, 1.7, 0.42),
					Vector3(-0.72, 2.9, -0.6), Vector3(0.72, 2.9, -0.6), Vector3(0.72, 2.9, 0.06), Vector3(-0.72, 2.9, 0.06)])]
		"uc_runner": return [_box(-0.8, 0.8, 0.0, 0.01, -1.5, 1.5)]
		"uc_wine_rack": return [_box(-1.2, 1.2, 0.0, 2.1, -0.275, 0.275)]
		"uc_niche":
			return [_box(-0.4, 0.4, 0.26, 1.1, 0.0, 0.28), _hull([Vector3(-0.38, 0.26, 0), Vector3(0.38, 0.26, 0), Vector3(0.38, 0.26, 0.28), Vector3(-0.38, 0.26, 0.28),
					Vector3(-0.12, 0.0, 0), Vector3(0.12, 0.0, 0), Vector3(0.12, 0.0, 0.06), Vector3(-0.12, 0.0, 0.06)])]
	return []


# A wall with an opening (Shapes.ARCH, CRAWL): the ring and its jambs as deep as the plinth, the wall's waist, the coping.
static func _opening(o: Dictionary, half: float) -> Array:
	var r: float = o["r"]            # half the opening
	var out := [_box(-1.5, -r, 0.0, 0.3, -0.375, 0.375), _box(r, 1.5, 0.0, 0.3, -0.375, 0.375)]
	var edge: float = minf(r + float(o["ring"]), 1.5)
	var top: float = float(o["spring"]) + float(o["rise"])
	for s: float in [-1.0, 1.0]:
		out.append(_box(minf(s * r, s * edge), maxf(s * r, s * edge), 0.3, o["spring"], -half, half))   # the jamb
		out.append(_box(minf(s * r, s * 1.5), maxf(s * r, s * 1.5), 0.3, 2.4, -0.18, 0.18))             # the waist beside it
	var n := 8
	for i in n:
		var a: Vector2 = Shapes.on_arch(o, PI * i / n, 0.0)
		var b: Vector2 = Shapes.on_arch(o, PI * (i + 1) / n, 0.0)
		var a1: Vector2 = Shapes.on_arch(o, PI * i / n, o["ring"])
		var b1: Vector2 = Shapes.on_arch(o, PI * (i + 1) / n, o["ring"])
		out.append(_prism([a, b, b1, a1], half))
		if maxf(a.y, b.y) < 2.3:   # (the waist over it)
			out.append(_prism([a, b, Vector2(b.x, 2.4), Vector2(a.x, 2.4)], 0.18))
	var gap := 0.0
	if top > 2.4:   # (the opening reaches up into the coping)
		gap = r * sqrt(maxf(1.0 - pow((2.4 - float(o["spring"])) / float(o["rise"]), 2.0), 0.0)) + 0.01
		out.append(_box(-gap, gap, top + 0.01, 3.0, -0.375, 0.375))
		out.append(_box(-1.5, -gap, 2.42, 3.0, -0.375, 0.375))
		out.append(_box(gap, 1.5, 2.42, 3.0, -0.375, 0.375))
	else:
		out.append(_box(-1.5, 1.5, 2.42, 3.0, -0.375, 0.375))
	return out


# The stepped portal: three rings, each wider and thicker than the one inside it, on jambs of the same steps.
static func _portal() -> Array:
	var p: Dictionary = Shapes.PORTAL
	var out := []
	var n := 6
	for q: Array in p["orders"]:   # [inner radius, outer radius, half depth]
		for s: float in [-1.0, 1.0]:
			out.append(_box(minf(s * float(q[0]), s * float(q[1])), maxf(s * float(q[0]), s * float(q[1])), 0.0, p["spring"], -float(q[2]), float(q[2])))
		for i in n:
			var o := {"r": q[0], "spring": p["spring"], "rise": q[0]}
			var th: float = float(q[1]) - float(q[0])
			out.append(_prism([Shapes.on_arch(o, PI * i / n, 0.0), Shapes.on_arch(o, PI * (i + 1) / n, 0.0), Shapes.on_arch(o, PI * (i + 1) / n, th), Shapes.on_arch(o, PI * i / n, th)], q[2]))
	var e: float = p["orders"][2][1]
	for s: float in [-1.0, 1.0]:
		out.append(_box(minf(s * e, s * 1.5), maxf(s * e, s * 1.5), 0.0, 0.3, -0.375, 0.375))
		out.append(_box(minf(s * 1.0, s * 1.5), maxf(s * 1.0, s * 1.5), 0.3, 2.4, -0.18, 0.18))
		out.append(_box(minf(s * 0.7, s * 1.5), maxf(s * 0.7, s * 1.5), 2.42, 3.0, -0.375, 0.375))
	out.append(_box(-0.7, 0.7, 2.6, 3.0, -0.375, 0.375))
	return out


# (The tall one carries the hall's vault, six meters up, and nobody stands on what that leaves of its top: a slope from the rim up into the stone, steeper
# than anybody stays on. Jan 1 2027: a demon hung in mid-air beside it, by the edge of its round foot.)
static func _column(h: float, r: float) -> Array:
	var c: Dictionary = Shapes.column_plan(h, r)
	var top := [_drum(r * 0.975, 0.02, h - 0.02, h + r * 1.8)] if h > 4.0 else []
	return top + [_drum(r, r, 0.0, c["foot"] * 0.62), _drum(r * 0.93, c["shaft"], c["foot"] * 0.62, c["foot"]), _drum(c["shaft"], c["neck"], c["foot"], c["cap"]),
			_drum(c["neck"], r * 0.97, c["cap"], h - 0.16), _drum(r * 0.97, r * 0.97, h - 0.16, h)]


# The vault: a slab from edge to edge, and down each corner a stack of blocks that follows the groins (cut at each height, what is
# solid in a corner is a square: Shapes.vault_in says how far in from the bay's middle it begins).
const FOOT := 0.51   # m (times the size of the vault)

static func _vault() -> Array:
	const LOW := 0.08   # (halfway down the ribs, so a head stops between the web and the ribs)
	var top: float = Shapes.VAULT_CROWN
	var out := [_box(-2.0, 2.0, top - LOW, Shapes.VAULT_TOP, -2.0, 2.0)]
	var cuts := [0.0, 0.3, 0.62, 0.88, top - LOW + 0.01]
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			for i in cuts.size() - 1:
				var pts := []
				for y: float in [cuts[i], cuts[i + 1]]:
					var g: float = minf(Shapes.vault_in(minf(y + LOW * 0.6, top)) - LOW * 0.6, 1.74)
					for p: Vector2 in [Vector2(g, g), Vector2(2, g), Vector2(2, 2), Vector2(g, 2)]:
						pts.append(Vector3(p.x * sx, y, p.y * sz))
				out.append(_hull(pts))
	out.append(_drum(0.2, 0.32, top - 0.25, top, Vector3.ZERO, 10))   # the boss
	# Round each foot nobody stands. What the vault leaves of the top of a column under it is too narrow for anybody: a round-footed body hung on its very
	# edge, in mid-air beside it. This reaches as far as a cellar column's rim, and a body it holds off that far slides down. (Jan 1 2027; the hall's: _column)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var pts := []
			for y: float in [0.02, 0.72]:
				pts.append(Vector3(2.0 * sx, y, 2.0 * sz))
				for i in 5:
					var a := PI * 0.5 * i / 4.0
					pts.append(Vector3((2.0 - cos(a) * FOOT) * sx, y, (2.0 - sin(a) * FOOT) * sz))
			out.append(_hull(pts))
	return out


# The stair: a ramp over the front edges of the steps, in slices that follow the flare; the balustrades; the newels. A recess is
# left open in each side.
static func _stair() -> Array:
	var out := []
	var rc: Dictionary = Shapes.RECESS
	var zs := [2.84, 2.1, 1.3, 0.4, rc["z1"], rc["z0"], Shapes.STAIR_TOP_Z, -2.75]
	for i in zs.size() - 1:
		var za: float = zs[i]
		var zb: float = zs[i + 1]
		var ya: float = Shapes.stair_line(za)
		var yb: float = Shapes.stair_line(zb)
		var wa: float = Shapes.stair_half(za) - (0.4 if i == 0 else 0.02)
		var wb: float = Shapes.stair_half(zb) - (0.4 if i == 0 else 0.02)
		var hole: bool = i == 4
		var y0: float = rc["h"] if hole else 0.0
		out.append(_hull([Vector3(-wa, y0, za), Vector3(wa, y0, za), Vector3(-wa, ya, za), Vector3(wa, ya, za), Vector3(-wb, y0, zb), Vector3(wb, y0, zb), Vector3(-wb, yb, zb), Vector3(wb, yb, zb)]))
		if hole:
			var c: float = Shapes.stair_half(zb) - float(rc["d"])
			out.append(_box(-c, c, 0.0, rc["h"], zb, za))
	for s: float in [-1.0, 1.0]:
		var bz := [2.3, 1.8, 1.2, 0.5, Shapes.STAIR_TOP_Z, -2.75]
		for i in bz.size() - 1:
			var pts := []
			for z: float in [bz[i], bz[i + 1]]:
				var y: float = Shapes.stair_line(z)
				var w: float = Shapes.stair_half(z)
				for x: float in [w - Shapes.BAL_W, w]:
					pts.append(Vector3(s * x, maxf(y - 0.35, 0.0), z))
					pts.append(Vector3(s * x, y + Shapes.BAL_H, z))
			out.append(_hull(pts))
		out.append(_drum(0.28, 0.28, 0.0, 1.64, Vector3(s * Shapes.NEWEL.x, 0, Shapes.NEWEL.y), 12))
	return out
