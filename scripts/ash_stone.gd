# The ash daylight pieces (Ted, Dec 22: the "bone swamp" picture "as-is" in 3D): a huge tree of stacked black stone, heaps
# and ledges of chunky grey slabs, a leaning rock pillar and low solid orange flame-grass. "building" kinds, not walk-in,
# origin the bottom middle. The pale flagstones with lava between them are the ground kind "lava_flags" (ground_block.gd).
#   stone_tree           fitted angular blocks round a dark core, embers in a few seams; a skirt of tumbled slabs and stone
#                        roots with four alcoves to hide in (hollows()), steps to climb between them; wide bare limbs
#   slab_mound_small/large    heaps of slabs; the large one climbs in steps and has a roofed hollow
#   slab_ledge_low/mid/high   flat tops of fitted slabs over ragged stacked fronts: made to butt together
#   stone_pillar_leaning      an overhanging, twisted stack
#   flame_grass, flame_grass_strip    grass made of flame: walked through (the body is only for clicking in Creative)
# How the stone is made: every stone is a small convex solid of flat faces (`_stone`: rings of points, bevelled rim, a cap).
# Fitted ones come from cutting a surface into angular pieces (`_shards`: the ground plan of a heap or a ledge, the trunk's
# skin unrolled), so neighbours always fit with a dark joint between. Colour is in the vertices: pale tops, dark sides, brown
# undersides; COLOR.a is 1 - how much it glows. UV.x is metres in from a face's edge (the worn edge line), UV.y a twig's
# radius and UV2 which way its skin lies from its middle (packed), so the shader can keep a far twig a pixel wide: it
# never breaks into shimmering dots.
# Collision: each heap stone is its own hull down to the ground, a ledge is a box, the trunk and pillar are stacked hulls;
# twigs and flame-grass have none. Every number is a first guess.
extends RefCounted

const Graphics = preload("res://scripts/graphics.gd")

const KINDS := {
	"stone_tree": "Great stone tree (ember seams)",
	"slab_mound_small": "Slab mound, small",
	"slab_mound_large": "Slab mound, large (climbable, hollow)",
	"slab_ledge_low": "Slab ledge, low",
	"slab_ledge_mid": "Slab ledge, middle",
	"slab_ledge_high": "Slab ledge, high",
	"stone_pillar_leaning": "Leaning rock pillar",
	"flame_grass": "Flame-grass (patch)",
	"flame_grass_strip": "Flame-grass (strip)",
}
const TREE_LOOKS := ["Black basalt", "Ash grey", "Rust-brown", "Cold (no embers)"]
const STONE_LOOKS := ["Black basalt", "Ash grey", "Rust-brown"]
const GRASS_LOOKS := ["Orange", "Deep ember", "Gold-tipped"]
const SIZES := {
	"stone_tree": Vector3(19.5, 13.0, 16.0), "slab_mound_small": Vector3(3.0, 0.9, 2.6), "slab_mound_large": Vector3(6.5, 2.2, 5.5),
	"slab_ledge_low": Vector3(5.0, 0.9, 3.5), "slab_ledge_mid": Vector3(5.0, 1.8, 3.5), "slab_ledge_high": Vector3(5.5, 3.4, 4.0),
	"stone_pillar_leaning": Vector3(3.0, 8.0, 3.0), "flame_grass": Vector3(1.6, 0.35, 1.6), "flame_grass_strip": Vector3(3.0, 0.35, 0.7),
}
const GRASS := ["flame_grass", "flame_grass_strip"]

# ---- colours as seen (sRGB), sampled from the picture and lifted a little: the light takes some off again
# top, side, underneath; then the tree's lit top, side, underneath
const PALS := [
	[Color("#706b6b"), Color("#393739"), Color("#33231e"), Color("#414147"), Color("#242428"), Color("#1f1b1b")],
	[Color("#98938f"), Color("#625e5d"), Color("#4a3d37"), Color("#7f7b79"), Color("#565251"), Color("#443a35")],
	[Color("#7e6458"), Color("#4a352d"), Color("#3a2019"), Color("#5f463b"), Color("#3d2a23"), Color("#331c15")],
	[Color("#706b6b"), Color("#393739"), Color("#302b2a"), Color("#414147"), Color("#242428"), Color("#1f1c1c")],
]
const PILLAR_LIFT := 0.94        # the pillar's stone beside the slabs'
const EMBER := Color("#ff6a2c")
const EMBER_GLOW := 1.45         # emission of a fully glowing point (the game's film curve takes less down to brick red)

# ---- the tree (metres)
const HOLLOW_AT := [48.0, 140.0, 230.0, 318.0]   # degrees from +x towards +z
const HOLLOW_W := 1.28           # how wide an alcove is (they are cut into the trunk's foot, between two roots)
const HOLLOW_IN := 1.12          # its back wall, from the trunk's middle
const HOLLOW_H := 2.04           # its lintel's underside
const HOLLOW_SPOT := 1.75         # where someone stands in it
const ROOT_OFF := 33.0           # degrees from an alcove's middle to the root on each side of it
const SKIRT_R := 4.25
const SKIRT_LOOSE := 26          # slabs lying loose round its edge
# height at each distance out: along a root, and in the rubble between roots (steps you can climb)
const RIDGE := [[1.2, 3.3], [1.7, 2.9], [2.1, 2.4], [2.5, 1.85], [2.95, 1.25], [3.4, 0.78], [3.9, 0.42], [4.3, 0.16]]
const RUBBLE := [[1.3, 2.5], [1.8, 1.9], [2.2, 1.4], [2.65, 0.95], [3.1, 0.58], [3.6, 0.34], [4.2, 0.12]]
const TRUNK := [[0.0, 1.85], [1.6, 1.85], [2.4, 1.82], [3.2, 1.66], [4.2, 1.56], [5.2, 1.6], [5.9, 1.68], [6.5, 1.5], [7.0, 1.2], [7.4, 0.9]]
const TRUNK_TOP := 7.3           # (hidden in the fork)
# where embers show: angle, height, how far round it they reach
const SEAMS := [[172.0, 5.1, 1.05], [10.0, 5.2, 0.95], [146.0, 3.8, 0.6], [68.0, 6.6, 0.4], [250.0, 4.2, 0.8], [112.0, 3.1, 0.45]]
# the limbs: points, thickness at the trunk
const LIMBS := [   # (six heavy ones, low and wide, as in the picture; open sky between them)
	[[Vector3(-0.7, 5.5, 0.1), Vector3(-2.5, 6.6, 0.3), Vector3(-4.3, 6.7, 0.7), Vector3(-6.1, 7.35, 0.3), Vector3(-7.9, 7.1, 0.9), Vector3(-9.7, 8.0, 0.5)], 0.92],
	[[Vector3(0.7, 5.6, 0.2), Vector3(2.2, 6.9, 0.4), Vector3(3.9, 7.9, 0.6), Vector3(5.9, 8.2, 0.1), Vector3(7.6, 9.1, 0.6), Vector3(9.7, 9.3, 0.3)], 0.96],
	[[Vector3(-0.4, 6.2, 0.0), Vector3(-1.4, 8.2, 0.1), Vector3(-2.7, 9.6, -0.4), Vector3(-3.7, 11.1, 0.1), Vector3(-5.4, 12.1, -0.2)], 0.8],
	[[Vector3(0.45, 6.2, -0.1), Vector3(1.2, 8.3, -0.5), Vector3(1.8, 10.0, -0.2), Vector3(3.3, 11.3, -0.6), Vector3(4.0, 12.9, -0.3)], 0.82],
	[[Vector3(0.1, 5.7, -0.7), Vector3(-0.6, 6.9, -2.4), Vector3(-1.3, 7.7, -4.1), Vector3(-0.7, 8.8, -5.9), Vector3(-1.6, 9.4, -7.9)], 0.76],
	[[Vector3(0.1, 5.9, 0.7), Vector3(0.9, 7.2, 2.2), Vector3(1.8, 8.5, 3.9), Vector3(1.2, 9.4, 5.7), Vector3(2.3, 10.2, 7.7)], 0.66],
]
const LIMB_SOLID := 0.2          # limbs thicker than this can be bumped into
const LIMB_CHUNK := 0.24         # ...and thicker than this they are made of blocks
const TWIG := 0.055              # branches thinner than this at their foot are twigs: no shadow
const TWIG_LEAST := 0.01         # a twig's own least half thickness
const TREE_LIGHTS := [[Vector3(-2.35, 5.1, 0.7), 0.7, 2.6]]   # where, energy, reach

static var _cache := {}
static var _mats := {}
static var _shaders := {}


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func looks(kind := "") -> Array:
	return TREE_LOOKS if kind == "stone_tree" else (GRASS_LOOKS if kind in GRASS else STONE_LOOKS)


static func size(kind := "stone_tree") -> Vector3:
	return SIZES.get(kind, Vector3.ONE)


# Creative's palette sections.
static func cats(kind: String) -> Array:
	return ["Hell garden", "Plants/landscaping"] if kind == "stone_tree" or kind in GRASS else ["Ground", "Hell garden"]


# Where someone can stand hidden (on the ground, the piece's own space).
static func hollows(kind := "stone_tree") -> Array:
	if kind == "stone_tree":
		return HOLLOW_AT.map(func(a: float) -> Vector3: return Vector3(cos(deg_to_rad(a)), 0, sin(deg_to_rad(a))) * HOLLOW_SPOT)
	return [Vector3(MOUND_HOLLOW.x, 0, MOUND_HOLLOW.y)] if kind == "slab_mound_large" else []


static func make(kind := "stone_tree", look := 0) -> Node3D:
	if not KINDS.has(kind):
		kind = "stone_tree"
	look = clampi(look, 0, looks(kind).size() - 1)
	var d := _data(kind, look)
	var root := Node3D.new()
	root.name = kind.to_pascal_case()
	var grass := kind in GRASS
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = d["mesh"]
	mi.material_override = material("grass_%d" % look if grass else "rock")
	root.add_child(mi)
	if grass:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		mi.set_meta("no_grime", true)
		mi.set_meta("no_collide", true)
		mi.extra_cull_margin = 0.1
	if d.has("twigs"):
		var tw := MeshInstance3D.new()
		tw.name = "Twigs"
		tw.mesh = d["twigs"]
		tw.material_override = material("rock")
		tw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tw.set_meta("no_collide", true)
		root.add_child(tw)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	if grass:   # (nothing to bump into in a game; Creative clicks it: plants.gd pickable)
		body.collision_layer = 0
		body.collision_mask = 0
		body.set_meta("pick_only", true)
	root.add_child(body)
	for s: Array in d["shapes"]:
		var cs := CollisionShape3D.new()
		cs.shape = s[0]
		cs.position = s[1]
		body.add_child(cs)
	if kind == "stone_tree":
		root.set_meta("hollows", hollows(kind))
		if look != 3:
			for spec: Array in TREE_LIGHTS:
				var l := OmniLight3D.new()
				l.name = "EmberGlow"
				l.light_color = Color(1.0, 0.45, 0.16)
				l.light_energy = spec[1]
				l.omni_range = spec[2]
				l.omni_attenuation = 1.4
				l.shadow_enabled = false
				l.light_specular = 0.0
				l.light_volumetric_fog_energy = 0.0
				l.position = spec[0]
				root.add_child(l)
	return root


# Every material these use (fx_warmup.gd compiles them before a round).
static func materials() -> Array:
	var out := [material("rock")]
	for i in GRASS_LOOKS.size():
		out.append(material("grass_%d" % i))
	return out


static func material(name := "rock") -> ShaderMaterial:
	if _mats.has(name):
		return _mats[name]
	var grass := name.begins_with("grass")
	var sk := "grass" if grass else "rock"
	if not _shaders.has(sk):
		var sh := Shader.new()
		sh.code = GRASS_SHADER if grass else ROCK_SHADER
		_shaders[sk] = sh
	var m := ShaderMaterial.new()
	m.shader = _shaders[sk]
	if grass:
		var g: Array = GRASS_COLORS[clampi(int(name.get_slice("_", 1)), 0, GRASS_COLORS.size() - 1)]
		for i in 4:
			m.set_shader_parameter(["root", "body", "tip", "gold"][i], g[i])
	else:
		m.set_shader_parameter("ember", EMBER)
		m.set_shader_parameter("ember_glow", EMBER_GLOW)
	_mats[name] = m
	return m


static func _data(kind: String, look: int) -> Dictionary:
	var low: bool = Graphics.quality <= 0
	if kind in GRASS:   # (the same on every quality: it hides as much on Low; its colours are the material's)
		low = false
		look = 0
	var key := "%s_%d_%d" % [kind, look, int(low)]
	if not _cache.has(key):
		var d := {}
		match kind:
			"stone_tree": d = _tree(look, low)
			"slab_mound_small": d = _mound(false, look, low)
			"slab_mound_large": d = _mound(true, look, low)
			"stone_pillar_leaning": d = _pillar(look, low)
			"flame_grass": d = _flames(false)
			"flame_grass_strip": d = _flames(true)
			_: d = _ledge(kind, look, low)
		for at: Vector3 in PEGS.get(kind, []):
			_peg(d["shapes"], at)
		_cache[key] = d
	return _cache[key]


# ---------------------------------------------------------------- stones

class Bag:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()
	var low := false
	var pal := []      # top, side, under

	# What colour stone facing `nr` is: pale on top, brown underneath, `warm` 0..1 browner all round.
	func tone(nr: Vector3, warm: float) -> Color:
		var s: Color = (pal[1] as Color).lerp(pal[2], warm)
		return s.lerp(pal[0], smoothstep(0.3, 0.8, nr.y)) if nr.y > 0.0 else s.lerp(pal[2], smoothstep(0.1, 0.6, -nr.y))

	# One flat face, its points in order, turned to face away from `inside` (way 0) or as its order says (1, or -1 the other
	# way round). shade: per point [brightness, glow].
	func face(pts: PackedVector3Array, shade: PackedVector2Array, inside: Vector3, bright: float, warm: float, worn := false, way := 0) -> void:
		var nr := Vector3.ZERO
		var mid := Vector3.ZERO
		var k := pts.size()
		for i in k:
			var a := pts[i]
			var b := pts[(i + 1) % k]
			nr += Vector3((a.y - b.y) * (a.z + b.z), (a.z - b.z) * (a.x + b.x), (a.x - b.x) * (a.y + b.y))
			mid += a
		mid /= k
		if nr.length_squared() < 1e-9:
			return
		nr = nr.normalized()
		var flip := nr.dot(mid - inside) < 0.0 if way == 0 else way < 0
		if flip:
			nr = -nr
		var col := tone(nr, warm) * bright
		var at := v.size()
		var fan := worn and not low and k > 3
		var sm := Vector2.ZERO
		for i in k:
			v.append(pts[i])
			n.append(nr)
			var s := shade[i]
			sm += s
			c.append(Color(col.r * s.x, col.g * s.x, col.b * s.x, 1.0 - s.y))
			uv.append(Vector2(0.0 if fan else 9.0, 0.0))
			uv2.append(Vector2.ZERO)
		if fan:   # (round its middle, so the shader knows how far in from the edge a point is)
			sm /= k
			var r := 99.0
			for i in k:
				var a := pts[i]
				var e := (pts[(i + 1) % k] - a)
				if e.length_squared() > 1e-8:
					r = minf(r, e.normalized().cross(mid - a).length())
			v.append(mid)
			n.append(nr)
			c.append(Color(col.r * sm.x, col.g * sm.x, col.b * sm.x, 1.0 - sm.y))
			uv.append(Vector2(r, 0.0))
			uv2.append(Vector2.ZERO)
			for i in k:
				var j := (i + 1) % k
				idx.append_array([at + k, at + i, at + j] if flip else [at + k, at + j, at + i])
			return
		for i in range(1, k - 1):
			idx.append_array([at, at + i, at + i + 1] if flip else [at, at + i + 1, at + i])

	func mesh() -> ArrayMesh:
		var m := ArrayMesh.new()
		if v.is_empty():
			return m
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_TEX_UV2] = uv2
		arr[Mesh.ARRAY_INDEX] = idx
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m


# A solid from rings of points (all the same number, in step), foot to top, with a cap on the last ring and, if asked, a
# face under the first. shade: per ring [brightness, glow].
static func _stone(b: Bag, rings: Array, shade: Array, bright := 1.0, warm := 0.0, under := false, broken := false) -> void:
	var inside := Vector3.ZERO
	var k: int = rings[0].size()
	for r: PackedVector3Array in rings:
		for p in r:
			inside += p
	inside /= k * rings.size()
	# which way round its rings run, asked of the whole stone: a dented one has faces that would answer wrongly alone
	var turn := 0.0
	for i in rings.size() - 1:
		for j in k:
			var q := (j + 1) % k
			turn += (rings[i + 1][q] - rings[i][j]).cross(rings[i + 1][j] - rings[i][q]).dot((rings[i][j] + rings[i + 1][q]) * 0.5 - inside)
	var way := 1 if turn > 0.0 else -1
	for i in rings.size() - 1:
		var lo: PackedVector3Array = rings[i]
		var hi: PackedVector3Array = rings[i + 1]
		var sl: Vector2 = shade[i]
		var sh: Vector2 = shade[i + 1]
		for j in k:
			var q := (j + 1) % k
			var a := lo[j]
			var e := lo[q]
			var f := hi[q]
			var g := hi[j]
			var nr := (f - a).cross(e - a)
			if nr.length_squared() > 1e-10 and absf(nr.normalized().dot(g - a)) > 0.012:   # (a bent side: two facets)
				b.face(PackedVector3Array([a, e, f]), PackedVector2Array([sl, sl, sh]), inside, bright, warm, false, way)
				b.face(PackedVector3Array([a, f, g]), PackedVector2Array([sl, sh, sh]), inside, bright * 0.97, warm, false, way)
			else:
				b.face(PackedVector3Array([a, e, f, g]), PackedVector2Array([sl, sl, sh, sh]), inside, bright, warm, false, way)
	var sc := PackedVector2Array()
	sc.resize(k)
	sc.fill(shade[-1])
	if broken and k > 3:   # (its cap in two facets)
		var cp: PackedVector3Array = rings[-1]
		var h := k / 2
		var one := cp.slice(0, h + 1)
		var two := cp.slice(h)
		two.append(cp[0])
		b.face(one, sc.slice(0, one.size()), inside, bright, warm, false, way)
		b.face(two, sc.slice(0, two.size()), inside, bright * 1.05, warm, false, way)
	else:
		b.face(rings[-1], sc, inside, bright, warm, true, way)
	if under:
		sc.fill(shade[0])
		b.face(rings[0], sc, inside, bright, warm, false, -way)


# A loose slab: an uneven many-sided plate, both rims bevelled, half sizes h, where xf puts it. Returns its points.
static func _slab(b: Bag, xf: Transform3D, h: Vector3, rng: RandomNumberGenerator, bright := 1.0, warm := 0.0, sides := 0, wedge := 0.12) -> PackedVector3Array:
	var k := sides if sides > 0 else rng.randi_range(4, 6)
	var turn := rng.randf() * TAU
	var pl := PackedVector2Array()
	for i in k:
		var a := turn + (i + rng.randf_range(-0.36, 0.36)) * TAU / k
		var q := Vector2(cos(a), sin(a))
		q /= pow(pow(absf(q.x), 5.0) + pow(absf(q.y), 5.0), 0.2)   # (squarish rather than round)
		pl.append(q * rng.randf_range(0.8, 1.0))
	var bv := minf(h.y * 0.35, 0.09)
	var tl := Vector2(rng.randf_range(-wedge, wedge), rng.randf_range(-wedge, wedge))   # (thicker one side than the other)
	var rings := []
	for r: Array in [[-1.0, 0.88, 0.0], [-0.75, 0.98, 0.0], [1.0, 1.0, -bv], [1.0, 1.0, 0.0]]:
		var ring := PackedVector3Array()
		for q in pl:
			var s: float = r[1]
			if r[0] == 1.0 and r[2] == 0.0:
				s = 1.0 - bv * 1.3 / maxf(minf(h.x, h.z), 0.1)
			var x := q.x * h.x * s
			var z := q.y * h.z * s
			ring.append(xf * Vector3(x, r[0] * h.y + r[2] + ((x * tl.x + z * tl.y) if r[0] > 0.0 else 0.0), z))
		rings.append(ring)
	_stone(b, rings, [Vector2(0.7, 0), Vector2(0.85, 0), Vector2(1.0, 0), Vector2(1.0, 0)], bright, warm, true)
	var out := PackedVector3Array()
	for r: PackedVector3Array in rings:
		out.append_array(r)
	return out


static func _hull(shapes: Array, pts: PackedVector3Array) -> void:
	var s := ConvexPolygonShape3D.new()
	s.points = pts
	shapes.append([s, Vector3.ZERO])


# The solid of a stone standing or lying on others: what is drawn of its upper part, and straight on down to `low`, spreading
# a little on the way (`batter` m a metre). So whoever is between two of them is pushed up as well as aside, never down or only
# aside: a stone drawn in at the foot, or a loose slab with a gap under its edge, held an angel fast (Dec 22; unstick.gd).
const BATTER := 0.2

static func _standing(shapes: Array, top: PackedVector3Array, low: float, batter := BATTER) -> void:
	var mid := Vector2.ZERO
	for q in top:
		mid += Vector2(q.x, q.z) / top.size()
	var pts := top.duplicate()
	for q in top:
		var out := Vector2(q.x, q.z)
		out += (out - mid).normalized() * maxf(q.y - low, 0.0) * batter
		pts.append(Vector3(out.x, low, out.y))
	_hull(shapes, pts)


# Notches between stones that still held somebody (a body's feet hung there, out of reach of any floor): each is filled from
# below, to about a hand's width over where they hung, so there is something to stand on and walk off from. Solid only, not
# drawn, and never seen: no body gets further into the notch than that.
const PEGS := {
	"slab_mound_small": [Vector3(-0.56, 0.22, -1.24), Vector3(-0.94, 0.58, 0.01), Vector3(0.25, 0.51, -1.09)],
	"slab_mound_large": [Vector3(0.26, 0.72, -2.15), Vector3(-1.82, 0.36, -1.72), Vector3(-0.71, 0.85, 1.95), Vector3(2.74, 0.79, 0.54), Vector3(-2.48, 0.66, 0.47),
		Vector3(1.11, 0.42, -2.28), Vector3(-0.42, 1.86, -0.7), Vector3(-2.53, 0.57, -0.15)],
}
const PEG_UP := 0.07
const PEG_WIDE := 0.13

static func _peg(shapes: Array, at: Vector3) -> void:
	var pts := PackedVector3Array()
	var deep := minf(at.y + PEG_UP, 0.5)
	for k in 8:
		var d := Vector3(cos(k * TAU / 8), 0, sin(k * TAU / 8))
		pts.append(at + Vector3.UP * PEG_UP + d * PEG_WIDE)
		pts.append(at + Vector3.UP * (PEG_UP - deep) + d * (PEG_WIDE + deep * 0.3))
	_hull(shapes, pts)


static func _boxshape(shapes: Array, at: Vector3, sz: Vector3) -> void:
	var s := BoxShape3D.new()
	s.size = sz
	shapes.append([s, at])


# What is left of a convex outline on the near side of the line (dot(p, nr) = d).
static func _clip(poly: PackedVector2Array, nr: Vector2, d: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var da := a.dot(nr) - d
		var db := b.dot(nr) - d
		if da <= 0.0:
			out.append(a)
		if (da < 0.0 and db > 0.0) or (da > 0.0 and db < 0.0):
			out.append(a.lerp(b, da / (da - db)))
	return out


static func _area(poly: PackedVector2Array) -> float:
	var a := 0.0
	for i in poly.size():
		a += poly[i].cross(poly[(i + 1) % poly.size()])
	return absf(a) * 0.5


# About how wide an outline is at its narrowest.
static func _thin(poly: PackedVector2Array) -> float:
	var far := 0.01
	for a in poly:
		for c in poly:
			far = maxf(far, a.distance_to(c))
	return _area(poly) / far


# Break an outline into angular pieces of between `least` and `most` square metres: cut across its longer way again and
# again, each cut a little off true (`skew`, radians). `squash`: more than 1 on an axis makes the pieces shorter that way.
static func _shards(poly: PackedVector2Array, least: float, most: float, squash: Vector2, skew: float, rng: RandomNumberGenerator, out: Array) -> void:
	var want := least * pow(most / least, rng.randf())
	if _area(poly) < want * 1.5 or poly.size() < 3:
		if poly.size() >= 3:
			out.append(poly)
		return
	var lo := Vector2(INF, INF)
	var hi := -lo
	for q in poly:
		lo = lo.min(q * squash)
		hi = hi.max(q * squash)
	var ext := hi - lo
	var nr := (Vector2.RIGHT if ext.x > ext.y else Vector2.DOWN).rotated(rng.randf_range(-skew, skew))
	var at := _mid(poly) + (Vector2(ext.x / squash.x, 0) if ext.x > ext.y else Vector2(0, ext.y / squash.y)) * rng.randf_range(-0.16, 0.16)
	_shards(_clip(poly, nr, at.dot(nr)), least, most, squash, skew, rng, out)
	_shards(_clip(poly, -nr, at.dot(-nr)), least, most, squash, skew, rng, out)


# An outline with every side moved in by `g` (the joint).
static func _inset(poly: PackedVector2Array, g: float) -> PackedVector2Array:
	var out := poly
	var turn := 0.0
	for i in poly.size():
		turn += poly[i].cross(poly[(i + 1) % poly.size()])
	for i in poly.size():
		var e := poly[(i + 1) % poly.size()] - poly[i]
		if e.length() < 0.001:
			continue
		var nr := Vector2(e.y, -e.x).normalized() * (1.0 if turn > 0.0 else -1.0)
		out = _clip(out, nr, poly[i].dot(nr) - g)
		if out.size() < 3:
			return PackedVector2Array()
	return _tidy(out, 0.05)


# Blocks standing out of a surface: each outline in `polys` (u, v on the surface) a stone from `deep` inside it to somewhere
# between out.x and out.y in front, its face tipped its own way. to: Callable(u v, out) -> the place in space.
# hot: Callable(u v) -> 0..1, how much ember shows round it. bend: how far a face follows the surface instead of lying flat
# (0..1: then it is broken into two facets, a boulder rather than a cut block).
static func _skin(b: Bag, polys: Array, to: Callable, deep: float, out: Vector2, tip: float, gap: float, rng: RandomNumberGenerator, warm: Callable, hot := Callable(), bend := 0.0) -> void:
	for raw: PackedVector2Array in polys:
		var glow: float = hot.call(_mid(raw)) if hot.is_valid() else 0.0
		var poly := _inset(raw, gap + glow * 0.03)
		if poly.size() < 3:
			continue
		var m := _mid(poly)
		var o: Vector3 = to.call(m, 0.0)
		var side := ((to.call(m + Vector2(0.12, 0), 0.0) as Vector3) - (to.call(m - Vector2(0.12, 0), 0.0) as Vector3)).normalized()
		var up := ((to.call(m + Vector2(0, 0.12), 0.0) as Vector3) - (to.call(m - Vector2(0, 0.12), 0.0) as Vector3)).normalized()
		var nr := side.cross(up).normalized()
		if nr.dot((to.call(m, 0.1) as Vector3) - o) < 0.0:
			nr = -nr
		var off := lerpf(out.x, out.y, pow(rng.randf(), 1.3)) - glow * 0.05
		var t1 := rng.randf_range(-tip, tip)
		var t2 := rng.randf_range(-tip, tip * 1.2)
		var bv := minf(0.3 * sqrt(_area(poly)), 0.09)
		var foot := PackedVector3Array()
		var rim := PackedVector3Array()
		var cap := PackedVector3Array()
		for q in poly:
			var chip := rng.randf_range(0.25, 1.6)       # (each corner knocked off its own amount)
			if rng.randf() < 0.12:
				chip = 2.6
			var p: Vector3 = to.call(q, 0.0)
			var flat := p - nr * nr.dot(p - o)
			var tilt := (p - o).dot(side) * t1 + (p - o).dot(up) * t2
			var iq := m + (q - m) * (1.0 - minf(bv * chip / maxf(q.distance_to(m), 0.05), 0.45))
			var ip: Vector3 = to.call(iq, 0.0)
			ip -= nr * nr.dot(ip - o)
			var sag := nr.dot(p - o) * bend
			foot.append(to.call(q, -deep))
			rim.append(flat + nr * (off + tilt - bv * chip * 0.55 + sag))
			cap.append(ip + nr * (off + (ip - o).dot(side) * t1 + (ip - o).dot(up) * t2 + sag * 0.7))
		_stone(b, [foot, rim, cap], [Vector2(0.45, glow), Vector2(0.92, glow * glow * 0.3), Vector2(1, 0)], rng.randf_range(0.78, 1.22),
				clampf(float(warm.call(m)) + glow * 0.7 + rng.randf_range(-0.12, 0.16), 0.0, 1.0), true, bend > 0.0)


static func _tidy(poly: PackedVector2Array, least: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in poly:
		if out.is_empty() or out[-1].distance_to(q) > least:
			out.append(q)
	if out.size() > 3 and out[0].distance_to(out[-1]) < least:
		out.remove_at(out.size() - 1)
	return out if out.size() >= 3 else PackedVector2Array()


static func _mid(poly: PackedVector2Array) -> Vector2:
	var m := Vector2.ZERO
	for q in poly:
		m += q
	return m / poly.size()


static func _shrunk(poly: PackedVector2Array, by: float) -> PackedVector2Array:
	var m := _mid(poly)
	var out := PackedVector2Array()
	for q in poly:
		var l := q.distance_to(m)
		out.append(m + (q - m) * maxf(1.0 - by / maxf(l, 0.01), 0.3))
	return out


static func _at(poly: PackedVector2Array, y: float, tilt := Vector2.ZERO) -> PackedVector3Array:
	var m := _mid(poly)
	var out := PackedVector3Array()
	for q in poly:
		out.append(Vector3(q.x, y + tilt.dot(q - m), q.y))
	return out


static func _lerp_table(t: Array, x: float) -> float:
	if x <= t[0][0]:
		return t[0][1]
	for i in range(1, t.size()):
		if x <= t[i][0]:
			return lerpf(t[i - 1][1], t[i][1], (x - t[i - 1][0]) / (t[i][0] - t[i - 1][0]))
	return t[-1][1]


# A heap: the plan broken into pieces, each an angular slab whose top stands at `tall` (a Callable of the place), tipped its
# own way and leaning with the slope, its foot undercut and dark. clear: alcoves kept open ({at, dir, half, from, to}: from
# where, which way out, half the width, how far along); beside one the stone goes down in courses, a wall.
# dark: Callable(place) -> 0..1, how far its colours go over to `pal2`.
static func _heap(b: Bag, shapes: Array, polys: Array, tall: Callable, clear: Array, lean: float, tip: float, rng: RandomNumberGenerator,
		pal2 := [], dark := Callable()) -> void:
	var pal := b.pal
	for raw: PackedVector2Array in polys:
		var poly := raw
		var p := _mid(raw)
		var wall := false
		for w: Dictionary in clear:
			var ax: Vector2 = w["dir"]
			var sd := Vector2(-ax.y, ax.x)
			var at: Vector2 = w["at"]
			var near := false
			var over := false
			for q in poly:
				var along := (q - at).dot(ax)
				near = near or (along > w["from"] and along < w["to"])
				over = over or absf((q - at).dot(sd)) < float(w["half"]) + 0.12
			if poly.size() < 3 or not near or not over:
				continue
			wall = true
			var s := 1.0 if (p - at).dot(sd) > 0.0 else -1.0
			poly = _tidy(_clip(poly, sd * -s, at.dot(sd * -s) - float(w["half"])), 0.05)
		if poly.size() < 3 or _area(poly) < 0.025 or _thin(poly) < 0.12:   # (no needles)
			continue
		var m := _mid(poly)
		var h: float = tall.call(m)
		if h < 0.07:
			continue
		if dark.is_valid():
			var k: float = dark.call(m)
			b.pal = [(pal[0] as Color).lerp(pal2[0], k), (pal[1] as Color).lerp(pal2[1], k), (pal[2] as Color).lerp(pal2[2], k)]
		var g := Vector2(tall.call(m + Vector2(0.2, 0)) - tall.call(m - Vector2(0.2, 0)), tall.call(m + Vector2(0, 0.2)) - tall.call(m - Vector2(0, 0.2))) / 0.4
		var tilt := (g * lean).limit_length(0.45) + Vector2(rng.randf_range(-tip, tip), rng.randf_range(-tip, tip))
		if not wall:
			h = maxf(h + rng.randf_range(-0.09, 0.09), 0.1)
			var turn := Transform2D(rng.randf_range(-0.12, 0.12), Vector2.ZERO)
			var grow := rng.randf_range(0.98, 1.1)      # (they ride over each other a little)
			for i in poly.size():
				poly[i] = m + turn * (poly[i] - m) * grow
		else:
			poly = _inset(poly, 0.01)
			tilt *= 0.5
			if poly.size() < 3:
				continue
		var bright := rng.randf_range(0.8, 1.2)
		var warm := rng.randf_range(-0.1, 0.4)
		var bv := rng.randf_range(0.035, 0.08)
		var rim := PackedVector3Array()
		var cap := PackedVector3Array()
		var under := PackedVector3Array()
		var back := PackedVector3Array()
		var foot := PackedVector3Array()
		var th := rng.randf_range(0.26, 0.5)
		for q in poly:
			var chip := rng.randf_range(0.3, 1.5) if rng.randf() > 0.15 else 2.6
			var y := h + tilt.dot(q - m)
			var iq := m + (q - m) * (1.0 - minf(bv * chip / maxf(q.distance_to(m), 0.05), 0.45))
			var ry := maxf(y - bv * chip * 0.6, 0.05)
			rim.append(Vector3(q.x, ry, q.y))
			cap.append(Vector3(iq.x, maxf(h + tilt.dot(iq - m), 0.07), iq.y))
			var uy := maxf(ry - th, 0.0)
			var uq := m + (q - m) * 0.97
			var bq := m + (q - m) * (0.86 if uy > 0.05 else 0.97)
			under.append(Vector3(uq.x, uy, uq.y))
			back.append(Vector3(bq.x, maxf(uy + 0.03, -0.01), bq.y))
			foot.append(Vector3(bq.x, -0.02, bq.y))
		if wall:   # (its courses, each a little in or out; the top one is the slab itself)
			_stone(b, [under, rim, cap], [Vector2(0.6, 0), Vector2(0.95, 0), Vector2(1, 0)], bright, warm, true)
			var y := h - th - 0.02
			while y > 0.04:
				var t2 := rng.randf_range(0.3, 0.6)
				if y - t2 < 0.18:
					t2 = y + 0.02
				var s2 := rng.randf_range(0.86, 0.98)
				var a := PackedVector3Array()
				var c := PackedVector3Array()
				var d := PackedVector3Array()
				for q in poly:
					var o := m + (q - m) * s2
					var i2 := m + (q - m) * (s2 - 0.09 * rng.randf_range(0.4, 1.4))
					a.append(Vector3(o.x, y - t2, o.y))
					c.append(Vector3(o.x, y - 0.05 * rng.randf_range(0.5, 1.5), o.y))
					d.append(Vector3(i2.x, y, i2.y))
				_stone(b, [a, c, d], [Vector2(0.6, 0), Vector2(0.9, 0), Vector2(0.95, 0)], rng.randf_range(0.75, 1.1), warm + 0.25, y - t2 > 0.02)
				y -= t2 + 0.008
		elif h < th + 0.12:
			_stone(b, [foot, rim, cap], [Vector2(0.55, 0), Vector2(0.95, 0), Vector2(1, 0)], bright, warm)
		else:
			_stone(b, [under, rim, cap], [Vector2(0.6, 0), Vector2(0.95, 0), Vector2(1, 0)], bright, warm, true)
			_stone(b, [foot, back], [Vector2(0.4, 0), Vector2(0.4, 0)], bright, warm)
		_standing(shapes, rim + cap, 0.0, BATTER * (0.3 if wall else 1.0))
	b.pal = pal


# A round outline for a heap's plan, half sizes hx, hz.
static func _blob(hx: float, hz: float, n: int, rough: float, rng: RandomNumberGenerator) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		var a := i * TAU / n + 0.1
		out.append(Vector2(cos(a) * hx, sin(a) * hz) * rng.randf_range(1.0 - rough, 1.0))
	return out


# ---------------------------------------------------------------- mounds

const MOUND_HOLLOW := Vector2(0.55, 0.45)      # where someone stands in the large one's hollow...
const MOUND_OUT := Vector2(0.3, 1.0)           # ...and which way out of it is
const MOUND_HOLLOW_W := 1.36
const MOUND_BACK := 0.62                        # its back wall, from where they stand
# the large one's layers, each a step up: where its middle is, half how wide and deep, the height of its top
const MOUND_LAYERS := [[Vector2(0.0, 0.0), 3.12, 2.62, 0.42], [Vector2(0.14, 0.0), 2.62, 2.2, 0.92], [Vector2(0.28, 0.06), 2.16, 1.82, 1.42], [Vector2(0.4, 0.1), 1.74, 1.46, 1.9]]
const MOUND_LOOSE := 20

static func _mound(large: bool, look: int, low: bool) -> Dictionary:
	if large:
		return _stack(look, low)
	var b := Bag.new()
	b.low = low
	b.pal = PALS[look].slice(0, 3)
	var shapes := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 7312
	var sz: Vector3 = SIZES["slab_mound_small"]
	var hx := sz.x * 0.5 - 0.05
	var hz := sz.z * 0.5 - 0.05
	var top := sz.y
	var noise := FastNoiseLite.new()
	noise.seed = 77
	noise.frequency = 0.5
	var tall := func(p: Vector2) -> float:
		var e := Vector2(p.x / hx, p.y / hz).length()
		return clampf((top - 0.12) * (1.0 - smoothstep(0.1, 1.1, e)) + 0.12 + noise.get_noise_2dv(p * 2.0) * 0.3, 0.12, top - 0.12)
	var polys := []
	_shards(_blob(hx, hz, 13, 0.08, rng), 0.08, 0.36, Vector2.ONE, 0.5, rng, polys)
	_heap(b, shapes, polys, tall, [], 0.3, 0.24, rng)
	for i in 7:   # loose ones lying where they fell
		var a := rng.randf() * TAU
		var p := Vector2(cos(a) * hx, sin(a) * hz) * rng.randf_range(0.3, 0.84)
		var h := Vector3(rng.randf_range(0.2, 0.44), rng.randf_range(0.1, 0.2), rng.randf_range(0.18, 0.34)) * 0.85
		_standing(shapes, _slab(b, _tossed(p, minf(tall.call(p) + h.y * 0.6, top - h.y - 0.1), rng), h, rng, rng.randf_range(0.85, 1.15), rng.randf_range(0.0, 0.3)), 0.0)
	return {"mesh": b.mesh(), "shapes": shapes}


static func _tossed(p: Vector2, y: float, rng: RandomNumberGenerator, tip := 0.45) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(rng.randf_range(-tip, tip), rng.randf() * TAU, rng.randf_range(-tip, tip))), Vector3(p.x, y, p.y))


# The large mound: broken layers of thick slabs, each smaller than the one under it (steps to climb), with a passage cut
# into them to a hollow in the middle and great slabs laid over that.
static func _stack(look: int, low: bool) -> Dictionary:
	var b := Bag.new()
	b.low = low
	b.pal = PALS[look].slice(0, 3)
	var shapes := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 7741
	var ax := MOUND_OUT.normalized()
	var sd := Vector2(-ax.y, ax.x)
	var half := MOUND_HOLLOW_W * 0.5
	var outlines := []
	var y0 := 0.0
	for l: Array in MOUND_LAYERS:
		var plan := _blob(l[1], l[2], 11, 0.09, rng)
		for i in plan.size():
			plan[i] += l[0]
		outlines.append(plan)
		var y1: float = l[3]
		# either side of the passage, and what is behind it
		var s0 := MOUND_HOLLOW.dot(sd)
		var back := MOUND_HOLLOW.dot(ax) - MOUND_BACK
		for part: PackedVector2Array in [_clip(plan, -sd, -s0 - half), _clip(plan, sd, s0 - half), _clip(_clip(_clip(plan, -sd, -s0 + half), sd, s0 + half), ax, back)]:
			var polys := []
			_shards(part, 0.16, 0.8, Vector2.ONE, 0.5, rng, polys)
			for raw: PackedVector2Array in polys:
				var poly := _inset(raw, 0.008)
				if poly.size() < 3 or _thin(poly) < 0.13:
					continue
				var m := _mid(poly)
				var rel := m - MOUND_HOLLOW
				var by := absf(rel.dot(sd)) < half + 0.6 and rel.dot(ax) > -MOUND_BACK - 0.5   # (beside the passage: kept true)
				var top := y1 + (rng.randf_range(-0.05, 0.02) if by else rng.randf_range(-0.16, 0.1))
				var tilt := Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * (0.05 if by else 0.2)
				var move := Vector2.ZERO if by else (m - (l[0] as Vector2)).normalized() * rng.randf_range(-0.1, 0.07)
				var bv := rng.randf_range(0.035, 0.085)
				var tuck := rng.randf_range(0.86, 0.97)
				var rings := [PackedVector3Array(), PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
				for q in poly:
					var chip := rng.randf_range(0.3, 1.5) if rng.randf() > 0.15 else 2.6
					var iq := m + (q - m) * (1.0 - minf(bv * chip / maxf(q.distance_to(m), 0.05), 0.45))
					var fq := m + (q - m) * tuck
					var y := top + tilt.dot(q - m)
					var low_y := maxf(y0 - 0.12, -0.02)
					rings[0].append(Vector3(fq.x + move.x, low_y, fq.y + move.y))
					rings[1].append(Vector3(lerpf(fq.x, q.x, 0.85) + move.x, lerpf(low_y, y, rng.randf_range(0.25, 0.4)), lerpf(fq.y, q.y, 0.85) + move.y))
					rings[2].append(Vector3(q.x + move.x, y - bv * chip * 0.6, q.y + move.y))
					rings[3].append(Vector3(iq.x + move.x, top + tilt.dot(iq - m), iq.y + move.y))
				_stone(b, rings, [Vector2(0.45, 0), Vector2(0.8, 0), Vector2(0.97, 0), Vector2(1, 0)], rng.randf_range(0.8, 1.2), rng.randf_range(-0.1, 0.45))
				_standing(shapes, rings[2] + rings[3], maxf(y0 - 0.12, -0.02), BATTER * (0.3 if by else 1.0))
		y0 = y1
	# its roof: great slabs side by side across the passage, resting on its walls
	var turn := atan2(ax.x, ax.y)
	for l: Array in [[0.44, Vector3(1.22, 0.17, 0.5), 0.1, 0.02], [-0.46, Vector3(1.3, 0.14, 0.52), -0.14, -0.03]]:
		var hh: Vector3 = l[1]
		var c := MOUND_HOLLOW + ax * float(l[0]) + sd * rng.randf_range(-0.1, 0.1)
		var y: float = MOUND_LAYERS[-1][3] + hh.y - 0.03
		_hull(shapes, _slab(b, Transform3D(Basis(Vector3.UP, turn + float(l[2])) * Basis(Vector3.BACK, float(l[3])), Vector3(c.x, y, c.y)), hh, rng, 1.0, 0.0, 7, 0.03))
	# loose ones lying on the steps and round the foot, never in the way in
	for i in MOUND_LOOSE:
		var a := i * TAU / MOUND_LOOSE + rng.randf_range(-0.2, 0.2)
		var p := Vector2(cos(a) * 3.0, sin(a) * 2.5) * rng.randf_range(0.6, 0.95)
		var rel := p - MOUND_HOLLOW
		if absf(rel.dot(sd)) < half + 0.5 and rel.dot(ax) > -0.4:
			continue
		var y := 0.0
		for k in outlines.size():   # (well onto the step, or it would hang in the air)
			if [Vector2(0.28, 0), Vector2(-0.28, 0), Vector2(0, 0.28), Vector2(0, -0.28)].all(func(e: Vector2) -> bool: return Geometry2D.is_point_in_polygon(p + e, outlines[k])):
				y = MOUND_LAYERS[k][3]
		var h := Vector3(rng.randf_range(0.24, 0.5), rng.randf_range(0.11, 0.22), rng.randf_range(0.2, 0.38))
		_standing(shapes, _slab(b, _tossed(p, y + h.y * 0.8, rng, 0.35), h, rng, rng.randf_range(0.85, 1.15), rng.randf_range(0.0, 0.3)), maxf(y - 0.1, 0.0))
	return {"mesh": b.mesh(), "shapes": shapes}


# ---------------------------------------------------------------- ledges

const LEDGE_FACE := 0.2       # how far in from the piece's edge the front's blocks start...
const LEDGE_OUT := 0.17       # ...and how far out they may stand

static func _ledge(kind: String, look: int, low: bool) -> Dictionary:
	var b := Bag.new()
	b.low = low
	b.pal = PALS[look].slice(0, 3)
	var rng := RandomNumberGenerator.new()
	rng.seed = {"slab_ledge_low": 41, "slab_ledge_mid": 52, "slab_ledge_high": 63}[kind]
	var sz: Vector3 = SIZES[kind]
	var hx := sz.x * 0.5
	var hz := sz.z * 0.5
	# the top: fitted slabs, near enough level to walk on, their edges of every thickness
	var plan := PackedVector2Array([Vector2(-hx, -hz), Vector2(hx, -hz), Vector2(hx, hz), Vector2(-hx, hz)])
	for s: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]:   # (corners knocked off)
		var nr := (s * Vector2(rng.randf_range(0.5, 1.6), 1.0)).normalized()
		plan = _clip(plan, nr, (s * Vector2(hx, hz)).dot(nr) - rng.randf_range(0.08, 0.22))
	var polys := []
	_shards(plan, 0.35, 1.3, Vector2.ONE, 0.42, rng, polys)
	for raw: PackedVector2Array in polys:
		var poly := _inset(raw, 0.014)
		if poly.size() < 3:
			continue
		var edge := false
		var jut := rng.randf_range(0.0, 0.1)
		for i in poly.size():
			var q := poly[i]
			if absf(q.x) > hx - 0.05:
				edge = true
				poly[i].x -= signf(q.x) * (jut + rng.randf_range(0.0, 0.05))
			if absf(q.y) > hz - 0.05:
				edge = true
				poly[i].y -= signf(q.y) * (jut + rng.randf_range(0.0, 0.05))
		edge = edge or _mid(poly).abs().x > hx - 0.7 or _mid(poly).abs().y > hz - 0.7
		var m := _mid(poly)
		var th := minf(rng.randf_range(0.2, 0.52), sz.y * 0.5)
		var y := sz.y + rng.randf_range(-0.03, 0.0)
		var tilt := Vector2(rng.randf_range(-0.025, 0.025), rng.randf_range(-0.025, 0.025))
		var foot := PackedVector3Array()
		var rim := PackedVector3Array()
		var cap := PackedVector3Array()
		for q in poly:
			var chip := rng.randf_range(0.4, 1.4) if rng.randf() > 0.14 else 2.4
			var iq := m + (q - m) * (1.0 - minf(0.045 * chip / maxf(q.distance_to(m), 0.05), 0.4))
			var fq := m + (q - m) * rng.randf_range(0.9, 0.99)
			foot.append(Vector3(fq.x, y - th + rng.randf_range(-0.04, 0.04), fq.y))
			rim.append(Vector3(q.x, y - 0.028 * chip + tilt.dot(q - m), q.y))
			cap.append(Vector3(iq.x, y + tilt.dot(iq - m), iq.y))
		_stone(b, [foot, rim, cap], [Vector2(0.55, 0), Vector2(0.95, 0), Vector2(1, 0)], rng.randf_range(0.82, 1.18), rng.randf_range(-0.1, 0.3), edge)
	# the four fronts: broken blocks of every size, some standing out, brown towards the foot
	var fx := hx - LEDGE_FACE
	var fz := hz - LEDGE_FACE
	var tall := sz.y - 0.16
	var warm := func(q: Vector2) -> float: return clampf(0.75 - q.y / sz.y * 0.55, 0.1, 0.8)
	for f: Array in [[Vector3(-fx, 0, fz), Vector3.RIGHT, Vector3.BACK, fx * 2.0], [Vector3(fx, 0, fz), Vector3.FORWARD, Vector3.RIGHT, fz * 2.0],
			[Vector3(fx, 0, -fz), Vector3.LEFT, Vector3.FORWARD, fx * 2.0], [Vector3(-fx, 0, -fz), Vector3.BACK, Vector3.LEFT, fz * 2.0]]:
		var ln: float = f[3]
		var face := []
		_shards(PackedVector2Array([Vector2(0, -0.03), Vector2(ln, -0.03), Vector2(ln, tall), Vector2(0, tall)]), 0.13, 0.85, Vector2(1.0, 1.4), 0.24, rng, face)
		var from: Vector3 = f[0]
		var along: Vector3 = f[1]
		var away: Vector3 = f[2]
		_skin(b, face, func(q: Vector2, o: float) -> Vector3: return from + along * q.x + Vector3(0, q.y, 0) + away * o, 0.3, Vector2(-0.12, LEDGE_OUT), 0.1, 0.008, rng, warm)
	# the corners: a pile of rough blocks up each, one long one way, the next the other
	var turned := false
	for s: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]:
		var y := 0.0
		while y < tall - 0.05:
			var th := rng.randf_range(0.24, 0.62)
			if y + th > tall - 0.2:
				th = tall - y
			var h := Vector3(rng.randf_range(0.4, 0.62), th * 0.5, rng.randf_range(0.26, 0.36))
			if turned:
				h = Vector3(h.z, h.y, h.x)
			turned = not turned
			var at := s * (Vector2(hx, hz) - Vector2(h.x, h.z) * 0.95 - Vector2(rng.randf_range(0.03, 0.12), rng.randf_range(0.03, 0.12)))
			_slab(b, Transform3D(Basis(Vector3.UP, rng.randf_range(-0.1, 0.1)), Vector3(at.x, y + th * 0.5, at.y)), h, rng, rng.randf_range(0.8, 1.2), warm.call(Vector2(0, y)), 6)
			y += th - 0.01
	# the dark inside, behind the joints
	var sq := PackedVector2Array([Vector2(-fx, -fz) + Vector2.ONE * 0.2, Vector2(fx - 0.2, -fz + 0.2), Vector2(fx, fz) - Vector2.ONE * 0.2, Vector2(-fx + 0.2, fz - 0.2)])
	_stone(b, [_at(sq, 0.0), _at(sq, sz.y - 0.1)], [Vector2(0.15, 0), Vector2(0.15, 0)], 1.0, 0.0, true)
	var shapes := []
	_boxshape(shapes, Vector3(0, sz.y * 0.5 - 0.008, 0), Vector3(sz.x - 0.14, sz.y - 0.016, sz.z - 0.14))
	return {"mesh": b.mesh(), "shapes": shapes}


# ---------------------------------------------------------------- the pillar

# height, half width, how far its middle has leaned (x, z): a narrow waist low down, the great overhang above it
const PILLAR := [[0.0, 0.98, 0.42, 0.05], [0.7, 0.92, 0.42, 0.05], [1.5, 0.74, 0.42, 0.06], [2.3, 0.64, 0.38, 0.08], [2.9, 0.72, 0.26, 0.08], [3.3, 0.98, 0.02, 0.03],
		[4.0, 1.16, -0.18, -0.02], [4.9, 1.1, -0.14, -0.04], [5.4, 0.94, 0.0, -0.02], [6.0, 1.16, -0.12, 0.0], [6.8, 1.22, -0.12, 0.03], [7.5, 0.98, 0.04, 0.06], [8.0, 0.66, 0.14, 0.06]]
const PILLAR_OUT := 0.17         # how far a block may stand out of it
const PILLAR_DIP := 0.3          # how far its layers slope, one side to the other

static func _pillar_p(q: Vector2, out: float, noise: FastNoiseLite) -> Vector3:
	var a := q.x + q.y * 0.16       # (it twists as it climbs)
	var c := cos(a)
	var s := sin(a)
	var r := _pillar_at(1, q.y) / pow(pow(absf(c), 2.5) + pow(absf(s), 2.5), 0.4)   # (a little squarish, not a turned column)
	r = r * (1.0 + noise.get_noise_3d(c * 1.2, q.y * 0.9, s * 1.2) * 0.34) + out
	var y := q.y + PILLAR_DIP * cos(q.x - 0.7) * smoothstep(0.0, 1.2, q.y) * (1.0 - smoothstep(6.6, 7.8, q.y))
	return Vector3(clampf(_pillar_at(2, q.y) + cos(q.x) * r, -1.49, 1.49), y, clampf(_pillar_at(3, q.y) + sin(q.x) * r, -1.49, 1.49))


static func _pillar(look: int, low: bool) -> Dictionary:
	var b := Bag.new()
	b.low = low
	b.pal = PALS[look].slice(0, 3).map(func(c: Color) -> Color: return c * PILLAR_LIFT)
	var shapes := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	var noise := FastNoiseLite.new()
	noise.seed = 12
	noise.frequency = 1.0
	# layers of broken blocks, thick and thin, each layer's joints somewhere else: u is the angle
	var polys := []
	var y := -0.02
	while y < 7.85:
		var y2 := y + rng.randf_range(0.42, 1.35)
		if y2 > 7.5:
			y2 = 7.85
		var from := rng.randf() * TAU
		# (no block goes round more than about a seventh of it: a wider one would have to bend)
		var n := rng.randi_range(6, 8)
		var j0 := []
		for i in n:
			j0.append([from + (i + rng.randf_range(-0.2, 0.2)) * TAU / n, rng.randf_range(-0.12, 0.12)])
		j0.append([j0[0][0] + TAU, j0[0][1]])
		for i in n:
			_shards(PackedVector2Array([Vector2(j0[i][0] - j0[i][1], y), Vector2(j0[i + 1][0] - j0[i + 1][1], y), Vector2(j0[i + 1][0] + j0[i + 1][1], y2), Vector2(j0[i][0] + j0[i][1], y2)]),
					0.3, 1.1, Vector2(1.0, 1.3), 0.26, rng, polys)
		y = y2
	var to := func(q: Vector2, o: float) -> Vector3: return _pillar_p(q, o, noise)
	_skin(b, polys, to, 0.28, Vector2(-0.05, PILLAR_OUT), 0.1, 0.008, rng, func(q: Vector2) -> float: return clampf(0.75 - absf(q.y - 1.6) * 0.27, 0.0, 0.7), Callable(), 0.75)
	# its top: a few slabs lying across
	for l: Array in [[Vector3(0.0, 7.7, 0.05), Vector3(0.68, 0.17, 0.62)], [Vector3(-0.12, 7.86, 0.12), Vector3(0.42, 0.12, 0.4)]]:
		_slab(b, Transform3D(Basis.from_euler(Vector3(0.06, rng.randf() * TAU, -0.08)), l[0]), l[1], rng, 1.05, 0.0, 6)
	# its dark core, and what you bump into: eleven solid slices of it
	var cuts := [0.0, 0.7, 1.5, 2.3, 2.9, 3.5, 4.2, 5.0, 5.7, 6.4, 7.2, 7.95]
	var was := PackedVector3Array()
	for i in cuts.size():
		var ring := PackedVector3Array()
		for k in 12:
			ring.append(_pillar_p(Vector2(k * TAU / 12, cuts[i]), -0.2, noise))
		if i > 0:
			_stone(b, [was, ring], [Vector2(0.15, 0), Vector2(0.15, 0)])
			var pts := PackedVector3Array()
			for j in [i - 1, i]:
				for k in 12:
					pts.append(_pillar_p(Vector2(k * TAU / 12, cuts[j]), 0.08, noise))
			_hull(shapes, pts)
		was = ring
	return {"mesh": b.mesh(), "shapes": shapes}


static func _pillar_at(col: int, y: float) -> float:
	return _lerp_table(PILLAR.map(func(p: Array) -> Array: return [p[0], p[col]]), y)


# ---------------------------------------------------------------- the tree

static func _axis(y: float) -> Vector3:
	return Vector3(0.13 * sin(y * 0.7), y, 0.09 * sin(y * 0.9 + 1.0))


static func _trunk_r(a: float, y: float) -> float:
	var r := _lerp_table(TRUNK, y) * (1.0 + 0.06 * cos(a * 5.0 + 0.6) + 0.05 * cos(a * 3.0 - y * 0.5))
	for l: Array in LIMBS:   # (it swells where a limb leaves it)
		var p: Vector3 = l[0][0]
		var to: Vector3 = l[0][1]
		var da := absf(angle_difference(a, atan2(to.z, to.x)))
		r += 0.42 * float(l[1]) * exp(-da * da * 4.0) * exp(-pow((y - p.y - 0.15) / 0.6, 2.0))
	return r


static func _trunk_p(a: float, y: float, out := 0.0) -> Vector3:
	return _axis(y) + Vector3(cos(a), 0, sin(a)) * (_trunk_r(a, y) + out)


# How near an ember seam a place on the trunk is, 0..1.
static func _hot(a: float, y: float) -> float:
	var best := 0.0
	for s: Array in SEAMS:
		var d := Vector2(angle_difference(a, deg_to_rad(s[0])) * _lerp_table(TRUNK, y), y - s[1]).length() / float(s[2])
		best = maxf(best, 1.0 - smoothstep(0.35, 1.0, d))
	return best


static func _tree(look: int, low: bool) -> Dictionary:
	var b := Bag.new()
	b.low = low
	b.pal = PALS[look].slice(3, 6)
	var shapes := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 66601
	var embers := look != 3
	_trunk(b, shapes, rng, embers)
	b.pal = PALS[look].slice(0, 3)
	_skirt(b, shapes, rng, PALS[look].slice(3, 6))
	b.pal = PALS[look].slice(3, 6)
	var tw := Bag.new()
	tw.low = low
	tw.pal = b.pal
	for l: Array in LIMBS:
		_limb(b, tw, shapes, _crooked(l[0], rng), l[1], 0, low, rng.randi())
	return {"mesh": b.mesh(), "twigs": tw.mesh(), "shapes": shapes}


# How far across an alcove a place on the trunk is (0 its middle, 1 its side), 9 when none is near.
static func _niche(a: float) -> float:
	var best := 9.0
	for h: float in HOLLOW_AT:
		var d := absf(angle_difference(a, deg_to_rad(h)))
		if d < 1.3:
			best = minf(best, sin(d) * 1.8 / (HOLLOW_W * 0.5))
	return best


static func _trunk(b: Bag, shapes: Array, rng: RandomNumberGenerator, embers: bool) -> void:
	# the skin unrolled (x metres round at a middling girth, y up) and broken into blocks: broad ones low down, tall ones above
	var girth := TAU * 1.6
	var polys := []
	for band: Array in [[1.55, 2.9, 0.16, 0.5, Vector2(1.0, 1.3)], [2.9, 6.0, 0.17, 0.85, Vector2(1.3, 1.0)], [6.0, TRUNK_TOP, 0.2, 0.6, Vector2(1.5, 1.0)]]:
		_shards(PackedVector2Array([Vector2(0, band[0]), Vector2(girth, band[0]), Vector2(girth, band[1]), Vector2(0, band[1])]), band[2], band[3], band[4], 0.27, rng, polys)
	polys = polys.filter(func(p: PackedVector2Array) -> bool:   # (none standing in an alcove)
		return _mid(p).y > HOLLOW_H + 0.12 or Array(p).all(func(q: Vector2) -> bool: return q.y > HOLLOW_H or _niche(q.x / girth * TAU + PI * 1.5) > 1.15))
	var to := func(q: Vector2, o: float) -> Vector3: return _trunk_p(q.x / girth * TAU + PI * 1.5, q.y, o)   # (its join at the back)
	var hot := func(q: Vector2) -> float: return _hot(q.x / girth * TAU + PI * 1.5, q.y) if embers else 0.0
	# (here and there a browner one, as if scorched)
	_skin(b, polys, to, 0.34, Vector2(-0.07, 0.2), 0.18, 0.011, rng, func(q: Vector2) -> float: return 0.3 if absi(int(q.x * 71.0 + q.y * 37.0)) % 9 == 0 else 0.0, hot)
	# the alcoves' back walls: the trunk's heart, laid the same way
	var back := []
	var bg := TAU * HOLLOW_IN
	_shards(PackedVector2Array([Vector2(0, -0.02), Vector2(bg, -0.02), Vector2(bg, HOLLOW_H + 0.3), Vector2(0, HOLLOW_H + 0.3)]), 0.12, 0.4, Vector2(1, 1.2), 0.25, rng, back)
	back = back.filter(func(p: PackedVector2Array) -> bool: return _niche(_mid(p).x / HOLLOW_IN) < 1.5)
	_skin(b, back, func(q: Vector2, o: float) -> Vector3: return Vector3(cos(q.x / HOLLOW_IN) * (HOLLOW_IN - 0.06 + o), q.y, sin(q.x / HOLLOW_IN) * (HOLLOW_IN - 0.06 + o)),
			0.25, Vector2(-0.05, 0.06), 0.08, 0.01, rng, func(_q: Vector2) -> float: return 0.4)
	# the dark core the joints look into, glowing by the seams
	var ny := 16
	var na := 20
	var prev := []
	for j in ny + 1:
		var yy := TRUNK_TOP * j / ny
		var ring := []
		for i in na + 1:
			var a := i * TAU / na
			var p := _trunk_p(a, yy, -0.2) if yy > HOLLOW_H + 0.1 else Vector3(cos(a), 0, sin(a)) * (HOLLOW_IN - 0.24) + Vector3(0, yy, 0)
			ring.append([p, Vector2(0.12, smoothstep(0.1, 0.7, _hot(a, yy)) if embers else 0.0)])
		if j > 0:
			for i in na:
				var q := [prev[i], prev[i + 1], ring[i + 1], ring[i]]
				b.face(PackedVector3Array(q.map(func(e: Array) -> Vector3: return e[0])), PackedVector2Array(q.map(func(e: Array) -> Vector2: return e[1])), _axis(yy - 0.2), 1.0, 0.0)
		prev = ring
	# the fork's own floor, between the limbs
	for s: Array in [[Vector3(0.0, TRUNK_TOP - 0.12, 0.0), Vector3(1.0, 0.24, 0.95), 7], [Vector3(0.15, TRUNK_TOP + 0.12, -0.1), Vector3(0.6, 0.2, 0.55), 5]]:
		_slab(b, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), s[0]), s[1], rng, 0.9, 0.0, s[2])
	var foot := PackedVector3Array()
	for k in 16:
		for yy: float in [0.0, HOLLOW_H + 0.1]:
			foot.append(Vector3(cos(k * TAU / 16) * HOLLOW_IN, yy, sin(k * TAU / 16) * HOLLOW_IN))
	_hull(shapes, foot)
	var cuts := [HOLLOW_H + 0.08, 3.0, 3.9, 4.8, 5.6, 6.3, 6.8, TRUNK_TOP]
	for i in cuts.size() - 1:
		var pts := PackedVector3Array()
		for yy: float in [cuts[i], cuts[i + 1]]:
			for k in 14:
				pts.append(_trunk_p(k * TAU / 14, yy, 0.05))
		_hull(shapes, pts)


static func _roots() -> Array:
	var out := []
	for a: float in HOLLOW_AT:
		out.append(deg_to_rad(a - ROOT_OFF))
		out.append(deg_to_rad(a + ROOT_OFF))
	return out


static func _skirt(b: Bag, shapes: Array, rng: RandomNumberGenerator, black: Array) -> void:
	var roots := _roots()
	var noise := FastNoiseLite.new()
	noise.seed = 31
	noise.frequency = 0.9
	var tall := func(p: Vector2) -> float:
		var r := p.length()
		var w := 0.0
		for t: float in roots:
			w = maxf(w, exp(-pow(angle_difference(p.angle(), t) * r / 0.36, 2.0)))
		var h := lerpf(_lerp_table(RUBBLE, r), _lerp_table(RIDGE, r), w) + noise.get_noise_2dv(p) * 0.2
		if r > 1.1 and r < 2.45:   # (an alcove's sides stand up to its lintel: no window between them)
			for t: float in HOLLOW_AT:
				var d := absf(sin(angle_difference(p.angle(), deg_to_rad(t)))) * r
				if d < HOLLOW_W * 0.5 + 0.45 and p.dot(Vector2.from_angle(deg_to_rad(t))) > 0.0:
					h = maxf(h, HOLLOW_H + 0.04)
		return maxf(h, 0.09)
	var clear := []
	for a: float in HOLLOW_AT:
		clear.append({"at": Vector2.ZERO, "dir": Vector2.from_angle(deg_to_rad(a)), "half": HOLLOW_W * 0.5, "from": HOLLOW_IN - 0.3, "to": 4.5})
	# ring by ring, so the pieces are small by the trunk and none reaches across under it
	var polys := []
	var rings := [0.95, 1.95, 2.8, 3.55, SKIRT_R]
	var edge := []
	for i in 14:
		edge.append(rng.randf_range(0.87, 1.04))
	for j in rings.size() - 1:
		var n: int = [8, 10, 12, 14][j]
		for i in n:
			var a0 := (i + j * 0.37) * TAU / n
			var a1 := a0 + TAU / n
			var q := PackedVector2Array([Vector2.from_angle(a0) * rings[j], Vector2.from_angle(a0) * rings[j + 1], Vector2.from_angle(a1) * rings[j + 1], Vector2.from_angle(a1) * rings[j]])
			if j == 3:   # (its outer edge ragged, never a drawn circle)
				q[1] *= edge[i]
				q[2] *= edge[(i + 1) % n]
			_shards(q, 0.12, [0.4, 0.45, 0.5, 0.45][j], Vector2.ONE, 0.5, rng, polys)
	_heap(b, shapes, polys, tall, clear, 0.42, 0.16, rng, black, func(p: Vector2) -> float: return 1.0 - smoothstep(2.0, 3.9, p.length()))
	# the roots' backs: long slabs shingled down from the trunk to the ground, black at the trunk, greyer as they go
	var grey := b.pal
	for t: float in roots:
		var at := t + rng.randf_range(-0.05, 0.05)
		var r := 1.75
		while r < 4.05:
			var ln := lerpf(0.62, 0.4, (r - 1.75) / 2.4) * rng.randf_range(0.9, 1.15)
			at += rng.randf_range(-0.07, 0.07)
			var p := Vector2.from_angle(at) * r
			var slope := atan2(_lerp_table(RIDGE, r + 0.3) - _lerp_table(RIDGE, r - 0.3), 0.6)
			var h := Vector3(ln, rng.randf_range(0.15, 0.26), rng.randf_range(0.2, 0.4) * lerpf(1.1, 0.8, (r - 1.5) / 2.4))
			var bs := Basis(Vector3.UP, -at + rng.randf_range(-0.45, 0.45)) * Basis(Vector3.BACK, slope * 0.85 + rng.randf_range(-0.15, 0.15)) * Basis(Vector3.RIGHT, rng.randf_range(-0.5, 0.5))
			var k := 1.0 - smoothstep(2.0, 3.9, r)
			b.pal = [(grey[0] as Color).lerp(black[0], k), (grey[1] as Color).lerp(black[1], k), (grey[2] as Color).lerp(black[2], k)]
			_hull(shapes, _slab(b, Transform3D(bs, Vector3(p.x, _lerp_table(RIDGE, r) - 0.03, p.y)), h, rng, rng.randf_range(0.7, 1.08), rng.randf_range(0.0, 0.25), rng.randi_range(4, 5)))
			r += ln * 1.05
	b.pal = grey
	# and what rolled off, lying round its foot
	for i in SKIRT_LOOSE:
		var t := i * TAU / SKIRT_LOOSE + rng.randf_range(-0.1, 0.1)
		var r := SKIRT_R * rng.randf_range(0.88, 1.06)
		var h := Vector3(rng.randf_range(0.2, 0.42), rng.randf_range(0.09, 0.2), rng.randf_range(0.17, 0.3))
		var bs := Basis.from_euler(Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, rng.randf_range(-0.3, 0.3)))
		var free := true
		for a: float in HOLLOW_AT:
			var d := angle_difference(t, deg_to_rad(a))
			free = free and absf(sin(d)) * r * signf(cos(d)) > HOLLOW_W * 0.5 + 0.42 or free and cos(d) < 0.0
		if free:
			_hull(shapes, _slab(b, Transform3D(bs, Vector3(cos(t) * r, h.y * 0.75, sin(t) * r)), h, rng, rng.randf_range(0.85, 1.15), rng.randf_range(0.0, 0.3)))
	b.pal = black
	# between the alcoves, solid dark: nothing shows through the joints from one to the next
	for i in HOLLOW_AT.size():
		var a0 := deg_to_rad(HOLLOW_AT[i])
		var a1 := deg_to_rad(HOLLOW_AT[(i + 1) % HOLLOW_AT.size()])
		var span := fposmod(a1 - a0, TAU)
		var pl := PackedVector2Array([Vector2.ZERO])
		for k in 6:
			pl.append(Vector2.from_angle(a0 + span * k / 5.0) * 1.98)
		var d0 := Vector2.from_angle(a0)
		var d1 := Vector2.from_angle(a1)
		pl = _clip(pl, Vector2(d0.y, -d0.x), -HOLLOW_W * 0.5 - 0.07)
		pl = _tidy(_clip(pl, Vector2(-d1.y, d1.x), -HOLLOW_W * 0.5 - 0.07), 0.02)
		_stone(b, [_at(pl, 0.0), _at(pl, HOLLOW_H + 0.12)], [Vector2(0.3, 0), Vector2(0.3, 0)])
	# each alcove's roof: a slab across from root to root, another over it against the trunk
	for a: float in HOLLOW_AT:
		var t := deg_to_rad(a)
		var bs := Basis(Vector3.UP, -t + PI * 0.5)
		for l: Array in [[2.04, HOLLOW_H + 0.15, Vector3(1.05, 0.14, 0.44), 0.0], [1.84, HOLLOW_H + 0.5, Vector3(0.78, 0.2, 0.36), 0.2]]:
			var p := Vector2.from_angle(t + rng.randf_range(-0.03, 0.03)) * float(l[0])
			_hull(shapes, _slab(b, Transform3D(bs * Basis(Vector3.UP, rng.randf_range(-0.12, 0.12)) * Basis(Vector3.RIGHT, float(l[3])), Vector3(p.x, l[1], p.y)), l[2], rng, 1.0, 0.1, 6))


# A limb's points with a kink between each two (never a smooth curve: these are stone).
static func _crooked(pts: Array, rng: RandomNumberGenerator) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		out.append(a)
		out.append(a.lerp(b, rng.randf_range(0.42, 0.58)) + _any(rng) * a.distance_to(b) * 0.09)
	out.append(pts[-1])
	return out


static func _any(rng: RandomNumberGenerator) -> Vector3:
	return Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).limit_length(1.0)


# A branch along pts, thinning from r0 to a point, and what grows from it. b: the thick ones; tw: the twigs.
# (Each branch has its own dice, and its skin others again: Low leaves the finest out, and everything else stays put.)
static func _limb(b: Bag, tw: Bag, shapes: Array, pts: PackedVector3Array, r0: float, depth: int, low: bool, dice: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = dice
	var skin := RandomNumberGenerator.new()
	skin.seed = dice + 1
	var twig := r0 < TWIG
	var n := pts.size()
	var k := 3 if twig else (4 if r0 < 0.14 or low else (5 if r0 < 0.3 else 6))
	var rad := PackedFloat32Array()
	for i in n:
		var t := float(i) / (n - 1)
		rad.append(r0 * lerpf(1.0, 0.1 if r0 > 0.2 else 0.3, pow(t, 0.7)) if i < n - 1 else 0.0)
	var side := Vector3.UP.cross(pts[1] - pts[0])
	side = side.normalized() if side.length() > 0.01 else Vector3.RIGHT
	var was := []
	var bright := rng.randf_range(0.8, 1.15)
	for i in n:
		var dir := (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		side = (side - dir * side.dot(dir)).normalized()
		var up := dir.cross(side)
		var ring := []
		for j in k:
			var a := (j + (0.0 if twig else skin.randf_range(-0.2, 0.2))) * TAU / k
			var d := side * cos(a) + up * sin(a)
			ring.append([pts[i] + d * rad[i] * (1.0 if twig else skin.randf_range(0.8, 1.16)), d])
		if i > 0 and not twig and rad[i - 1] > LIMB_CHUNK:
			_chunk(b, pts[i - 1], pts[i], rad[i - 1], rad[i], side, skin)
		elif i > 0:
			if not twig and (i == 1 or rad[i - 2] > LIMB_CHUNK):   # (its open end, where it leaves something thicker)
				var end := PackedVector2Array()
				end.resize(k)
				end.fill(Vector2(0.8, 0))
				b.face(PackedVector3Array(was.map(func(e: Array) -> Vector3: return e[0])), end, pts[i], bright, 0.0)
			for j in k:
				var q := (j + 1) % k
				if twig:
					_twig_face(tw, [was[j], was[q], ring[q], ring[j]], [rad[i - 1], rad[i - 1], rad[i], rad[i]], bright)
				else:
					var inside := (pts[i] + pts[i - 1]) * 0.5
					var one := PackedVector2Array([Vector2(1, 0), Vector2(1, 0), Vector2(1, 0)])
					var br := bright * skin.randf_range(0.85, 1.15)
					b.face(PackedVector3Array([was[j][0], was[q][0], ring[q][0]]), one, inside, br, 0.0)
					if i < n - 1:
						b.face(PackedVector3Array([was[j][0], ring[q][0], ring[j][0]]), one, inside, br * 0.93, 0.0)
		if i > 0 and rad[i - 1] > LIMB_SOLID:
			var h := PackedVector3Array()
			for e: int in [i - 1, i]:   # (the same on every quality, whatever its skin)
				for j in 6:
					h.append(pts[e] + (side * cos(j * TAU / 6) + up * sin(j * TAU / 6)) * maxf(rad[e], 0.02))
			_hull(shapes, h)
		was = ring
	# what grows from it
	if depth >= (2 if low else 3):
		return
	var length := 0.0
	for i in n - 1:
		length += pts[i].distance_to(pts[i + 1])
	var turn := rng.randf() * TAU
	for i in range(3 if depth == 0 else 1, n - 1):
		if (depth == 0 and i % 2 == 0 and rng.randf() < 0.6) or (depth == 1 and rng.randf() < 0.22) or (depth == 2 and rng.randf() < 0.5):   # (few of them: clear sky between)
			rng.randi()
			continue
		turn += 2.4 + rng.randf_range(-0.5, 0.5)
		var dir := (pts[i + 1] - pts[i]).normalized()
		var s := dir.cross(Vector3.UP)
		s = s.normalized() if s.length() > 0.05 else Vector3.RIGHT
		var u := s.cross(dir)
		var out := (s * cos(turn) + u * sin(turn) + Vector3(0, 0.3, 0)).normalized()
		var far := Vector3(pts[i].x, 0, pts[i].z).normalized()      # (away from the trunk, not back into the crown)
		var go := (dir * rng.randf_range(0.5, 0.85) + out * rng.randf_range(0.75, 1.0) + far * 0.35).normalized()
		var ln: float = clampf(length * (1.0 - float(i) / (n - 1)) * rng.randf_range(0.5, 0.8) + [1.0, 0.5, 0.3][depth], 0.4, [4.0, 2.0, 0.9][depth])
		var r := clampf(rad[i] * rng.randf_range(0.5, 0.72), TWIG_LEAST * [3.4, 2.2, 1.4][depth], 0.3)
		_limb(b, tw, shapes, _sprig(pts[i], go, ln, [6, 4, 2][depth], rng), r, depth + 1, low, rng.randi())


# A thick limb is stone laid end to end: one many-sided block a length, its ends knocked off, a step at every joint.
static func _chunk(b: Bag, from: Vector3, to: Vector3, r0: float, r1: float, side: Vector3, rng: RandomNumberGenerator) -> void:
	var dir := (to - from).normalized()
	side = (side - dir * side.dot(dir)).normalized()
	var up := dir.cross(side)
	var k := 6 if b.low else 7
	var fat := rng.randf_range(0.94, 1.12)
	var turn := rng.randf() * TAU
	var lap := r0 * 0.3
	var rings := [PackedVector3Array(), PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
	for j in k:
		var a := turn + (j + rng.randf_range(-0.25, 0.25)) * TAU / k
		var d := side * cos(a) + up * sin(a)
		var j0 := rng.randf_range(0.86, 1.1) * fat
		var e0 := rng.randf_range(0.03, 0.16)
		var e1 := rng.randf_range(0.03, 0.16)
		rings[0].append(from - dir * lap + d * r0 * j0 * 0.8)
		rings[1].append(from - dir * (lap - e0) + d * r0 * j0)
		rings[2].append(to + dir * (lap * 0.5 - e1) + d * maxf(r1, r0 * 0.6) * j0)
		rings[3].append(to + dir * lap * 0.5 + d * maxf(r1, r0 * 0.6) * j0 * 0.78)
	_stone(b, rings, [Vector2(0.7, 0), Vector2(0.95, 0), Vector2(1, 0), Vector2(0.8, 0)], rng.randf_range(0.85, 1.15), rng.randf_range(-0.05, 0.12), true)


# A branch growing its own way: straight bits with a turn at each joint, drawn a little upwards. Kept in the piece's box.
static func _sprig(from: Vector3, dir: Vector3, length: float, bits: int, rng: RandomNumberGenerator) -> PackedVector3Array:
	var out := PackedVector3Array([from])
	var p := from
	for i in bits:
		dir = (dir + _any(rng) * 0.72 + Vector3(0, 0.06, 0)).normalized()
		var go := dir * length / bits * rng.randf_range(0.8, 1.2)
		for c in 3:   # (it turns back at the edge of the piece's box)
			if (p + go)[c] > [9.7, 12.95, 7.95][c] or (p + go)[c] < [-9.7, 3.4, -7.95][c]:
				go[c] = -go[c]
				dir[c] = -dir[c]
		p += go
		out.append(p)
	return out


# A side of a twig, each corner carrying its radius and which way out of the twig it lies.
static func _twig_face(bag: Bag, q: Array, r: Array, bright: float) -> void:
	var at := bag.v.size()
	var nr := ((q[0][1] as Vector3) + (q[1][1] as Vector3)).normalized()
	var col := bag.tone(nr, 0.0) * bright
	for i in 4:
		bag.v.append(q[i][0])
		bag.n.append(nr)
		bag.c.append(Color(col.r, col.g, col.b, 1.0))
		bag.uv.append(Vector2(9.0, maxf(r[i], TWIG_LEAST * 0.5)))
		bag.uv2.append(_oct(q[i][1]))
	# (which way round it winds depends on how its ring was turned)
	var fl := ((q[1][0] - q[0][0]) as Vector3).cross((q[2][1] as Vector3) * 0.001 + q[2][0] - q[0][0]).dot(nr) > 0.0
	bag.idx.append_array([at, at + 2, at + 1] if fl else [at, at + 1, at + 2])
	if r[3] > 0.0:   # (at the tip the two far corners are one point: only one triangle)
		bag.idx.append_array([at, at + 3, at + 2] if fl else [at, at + 2, at + 3])


static func _oct(d: Vector3) -> Vector2:
	d /= absf(d.x) + absf(d.y) + absf(d.z)
	if d.z < 0.0:
		return Vector2((1.0 - absf(d.y)) * (1.0 if d.x >= 0.0 else -1.0), (1.0 - absf(d.x)) * (1.0 if d.y >= 0.0 else -1.0))
	return Vector2(d.x, d.y)


# ---------------------------------------------------------------- flame-grass

# root, body, tip, the odd paler lick (as seen)
const GRASS_COLORS := [
	[Color("#c23414"), Color("#f64a1e"), Color("#ff5c26"), Color("#ff9636")],
	[Color("#9c3417"), Color("#d94c22"), Color("#f0652e"), Color("#f98a3c")],
	[Color("#d2521c"), Color("#f97a2c"), Color("#ffa040"), Color("#ffc65a")],
]
const BLADES := 170            # licks in a patch
const BLADES_STRIP := 200
const BLADE_W := 0.075         # a lick's width at its foot

# Tongues standing thick on a low ragged mat of the same orange, so no ground shows through the middle of a patch.
static func _flames(strip: bool) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 909 if strip else 808
	var sz: Vector3 = SIZES["flame_grass_strip" if strip else "flame_grass"]
	var hx := sz.x * 0.5
	var hz := sz.z * 0.5
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()     # r its own number, g how pale a lick, b unused, a 1
	var uv := PackedVector2Array()  # x across, y how far up its lick (0 the mat)
	var idx := PackedInt32Array()
	# the mat
	var k := 26 if strip else 18
	v.append(Vector3(0, 0.05, 0))
	n.append(Vector3.UP)
	c.append(Color(0.5, 0, 0))
	uv.append(Vector2(0.5, 0.25))
	for ring in 2:
		for i in k:
			var a := i * TAU / k
			var e := Vector2(cos(a), sin(a))
			if strip:   # (long and square-ended rather than an oval)
				e /= pow(pow(absf(e.x), 4.0) + pow(absf(e.y), 4.0), 0.25)
			var r := 0.5 if ring == 0 else rng.randf_range(0.5, 0.84)
			v.append(Vector3(e.x * hx * r, 0.045 if ring == 0 else 0.006, e.y * hz * r))
			n.append(Vector3.UP)
			c.append(Color(rng.randf(), 0, 0))
			uv.append(Vector2(0.5, 0.2 if ring == 0 else 0.0))
	for i in k:
		var j := (i + 1) % k
		idx.append_array([0, 1 + i, 1 + j, 1 + i, 1 + k + i, 1 + k + j, 1 + i, 1 + k + j, 1 + j])
	for i in (BLADES_STRIP if strip else BLADES):
		var p := Vector2.ZERO
		if strip:
			p = Vector2(rng.randf_range(-0.94, 0.94) * hx, rng.randf_range(-0.8, 0.8) * hz)
		else:
			p = Vector2.from_angle(i * 2.39996 + rng.randf_range(-0.3, 0.3)) * sqrt((i + 0.5) / BLADES) * hx * 0.93
		var e := absf(p.y) / hz if strip else p.length() / hx
		var tall := lerpf(0.31, 0.13, e * e) * rng.randf_range(0.6, 1.08)
		var w := BLADE_W * rng.randf_range(0.7, 1.35)
		var yaw := rng.randf() * TAU
		var ax := Vector3(cos(yaw), 0, sin(yaw))
		var lean := Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)) * tall * 0.4
		var own := rng.randf()
		var pale := 1.0 if rng.randf() < 0.07 else rng.randf() * 0.3
		var at := v.size()
		var foot := Vector3(p.x, 0.0, p.y)
		for q: Array in [[-0.5, 0.0], [0.5, 0.0], [-0.42, 0.42], [0.36, 0.5], [0.0, 1.0]]:
			var h: float = q[1]
			var at_p := foot + ax * w * float(q[0]) + Vector3(0, tall * h, 0) + lean * h * h
			v.append(Vector3(clampf(at_p.x, -hx, hx), at_p.y, clampf(at_p.z, -hz, hz)))
			n.append(Vector3.UP)
			c.append(Color(own, pale, 0))
			uv.append(Vector2(float(q[0]) + 0.5, 0.12 + 0.88 * h))
		idx.append_array([at, at + 1, at + 3, at, at + 3, at + 2, at + 2, at + 3, at + 4])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var shapes := []
	_boxshape(shapes, Vector3(0, sz.y * 0.4, 0), Vector3(sz.x * 0.9, sz.y * 0.8, sz.z * 0.9))
	return {"mesh": m, "shapes": shapes}


# ---------------------------------------------------------------- shaders

const NOISE := """
float h3(vec3 p) {
	uvec3 q = uvec3(ivec3(floor(p)) + ivec3(32768));
	uint h = q.x * 1597334677u ^ q.y * 3812015801u ^ q.z * 2798796415u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	return float(h ^ (h >> 13u)) / 4294967295.0;
}
float n3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(h3(i), h3(i + vec3(1.0, 0.0, 0.0)), f.x), mix(h3(i + vec3(0.0, 1.0, 0.0)), h3(i + vec3(1.0, 1.0, 0.0)), f.x), f.y);
	float b = mix(mix(h3(i + vec3(0.0, 0.0, 1.0)), h3(i + vec3(1.0, 0.0, 1.0)), f.x), mix(h3(i + vec3(0.0, 1.0, 1.0)), h3(i + vec3(1.0, 1.0, 1.0)), f.x), f.y);
	return mix(a, b, f.z);
}
"""

# Stone: the vertices' own colour, a broad brushy mottle, worn pale edges on the caps, embers where COLOR.a says.
const ROCK_SHADER := """
shader_type spatial;
render_mode cull_back;
uniform vec3 ember : source_color = vec3(1.0, 0.4, 0.17);
uniform float ember_glow = 0.95;
global uniform float snow_cover;
varying vec3 op;
varying float upw;
""" + NOISE + """
vec3 unpack(vec2 e) {
	vec3 d = vec3(e, 1.0 - abs(e.x) - abs(e.y));
	if (d.z < 0.0) {
		d.xy = (1.0 - abs(d.yx)) * vec2(d.x >= 0.0 ? 1.0 : -1.0, d.y >= 0.0 ? 1.0 : -1.0);
	}
	return normalize(d);
}
void vertex() {
	op = VERTEX;
	upw = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
	if (UV.y > 0.0) {   // a twig: never thinner than about a pixel, so it doesn't break into dots far away
		float away = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
		float px = away * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
		VERTEX += unpack(UV2) * max(0.0, px * 0.62 - UV.y);
	}
}
void fragment() {
	vec3 c = pow(clamp(COLOR.rgb, 0.0, 1.0), vec3(2.2));   // (clamped: at a sliver's edge a smoothed value can come out below 0, and pow of that is no number at all)
	float px = max(length(dFdx(op)), length(dFdy(op)));
	float broad = n3(op * 1.9 + 4.0);
	float brush = n3(op * vec3(7.0, 11.0, 7.0));
	float fine = mix(n3(op * 34.0), 0.5, smoothstep(0.008, 0.03, px));
	c *= 0.84 + 0.2 * broad + 0.12 * brush + 0.08 * fine;
	// the worn line round a face, broken here and there; gone once it is thinner than a pixel
	float w = 0.012 + 0.014 * brush;
	float line = (1.0 - smoothstep(w * 0.4, w + px, UV.x)) * smoothstep(0.3, 0.6, n3(op * 5.0 + 9.0)) * clamp(w / max(px, 0.0001), 0.0, 1.0);
	c = mix(c, c * 1.35 + 0.006, line * 0.5);
	float hot = clamp(1.0 - COLOR.a, 0.0, 1.0);
	float sn = smoothstep(0.45, 0.8, upw + (broad - 0.5) * 0.4 - (1.0 - snow_cover) * 0.4) * clamp(snow_cover * 1.4, 0.0, 1.0);
	c = mix(c, vec3(0.85, 0.88, 0.95), sn);
	ALBEDO = c;
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
	float breath = 0.94 + 0.06 * sin(TIME * 0.6 + op.y * 0.8 + op.x);
	float heat = hot * (0.7 + 0.5 * n3(op * 6.0 + vec3(0.0, TIME * 0.05, 0.0)));
	EMISSION = mix(ember * vec3(0.75, 0.45, 0.4), ember, smoothstep(0.2, 0.8, heat)) * min(heat, 1.0) * ember_glow * breath;
}
"""

# Solid licks of orange: no see-through and nothing added to what is behind, so they read in daylight, on pale stone too.
const GRASS_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform vec3 root : source_color;
uniform vec3 body : source_color;
uniform vec3 tip : source_color;
uniform vec3 gold : source_color;
const float GAIN = 1.4;   // (the game's film curve takes the brightest orange down to clay: this brings it back)
varying vec3 wp;
""" + NOISE + """
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float up = UV.y * UV.y;
	float t = TIME * 0.9;
	vec2 sway = vec2(n3(vec3(w.xz * 1.6, t)), n3(vec3(w.zx * 1.6 + 7.0, t))) - 0.5;
	vec2 lick = vec2(n3(vec3(COLOR.r * 40.0, 2.0, t * 1.7)), n3(vec3(COLOR.r * 40.0, 8.0, t * 1.7))) - 0.5;
	w.xz += (sway * 0.1 + lick * 0.07) * up;
	w.y += (n3(vec3(COLOR.r * 40.0, 5.0, t * 1.3)) - 0.5) * 0.06 * up;
	// (two patches laid over each other: their mats never lie in one plane)
	w.y += (n3(vec3(w.xz * 3.0, MODEL_MATRIX[3].x * 1.7 + MODEL_MATRIX[3].z * 2.3)) * 0.02 + 0.004) * step(UV.y, 0.3);
	wp = w;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}
void fragment() {
	float n = n3(vec3(wp.xz * 5.0, wp.y * 4.0 - TIME * 0.35));
	vec3 c = mix(root, body, smoothstep(0.0, 0.34, UV.y + (n - 0.5) * 0.3));
	c = mix(c, tip, smoothstep(0.5, 1.0, UV.y) * 0.8);
	c = mix(c, gold, COLOR.g * smoothstep(0.25, 0.8, UV.y));
	c *= 0.9 + 0.18 * fract(COLOR.r * 7.0);
	ALBEDO = c * GAIN;
}
"""
