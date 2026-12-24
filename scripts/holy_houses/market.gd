# Heavenly / Hellish Market (base medieval/building_market_blue: refined_village_a.gd `_market`, a framed shop with a
# striped awning on two poles over its counter, produce bins on three trestles in front, a roof terrace with a hipped
# pavilion and its trestle table, a ladder up the left, a shingled stall on the right with bins stacked before it).
# Third pass (note #25, Dec 18), rebuilt from an empty file. Ted: "The market has fresh fruit at the demon market (why?)
# and the heavenly market has normal fresh human fruit as well." So the base's ordinary produce (its "fruit" bucket)
# is taken away (adjust) and each market sells its own:
#   heaven: the market where nobody pays. Golden apples that glow softly, pomegranates (some split, their seeds gold),
#     star fruit, bunches of pearl grapes, floury manna loaves, puffs of cloud-bread, honeycomb, a second bin of golden
#     apples. The counter: manna loaves on a board, honey jars, a vase of white lilies, a polished brass balance with a
#     golden apple in its pan. The stall: milk and honey (white jugs, a comb on a platter, cloud-bread); pearl grapes
#     hanging from its beam. A golden vine climbs the pavilion's front posts and hangs pearl grapes from its eave; a
#     white cloth on the angels' table with a bowl of pomegranates. A cream sign with a gilt frame and a golden apple
#     on the parapet; pails of white lilies by the door; a brass lantern on a bracket off the awning pole; window boxes
#     of white flowers at the back; doves on the parapet rail and one pecking crumbs by the bread. The awning
#     re-striped sky blue and cream (Morning) or white and gold (Gilded), clean.
#   hell: the market of what's gone off, run by demons for demons. Blackened, mould-furred apples crawling with
#     maggots, bunches of eyeball grapes (and a crate of loose eyeballs), ember-glowing peppers, gourds with glowing
#     carved faces, charred loaves, withered plums gone white with mould; clouds of flies (dark specks) over the worst.
#     The counter: charred loaves, a cleaver stuck in a stained block, a jar with eyeballs peeping out, a rusty scale
#     dragged down by a skull. Gourds and charred bread on the stall, ristras of ember peppers hanging from its beam
#     and from the pavilion's eave. A charred sign hanging off one nail with a worm-eaten apple core on it; a sickly
#     green lantern askew on a bent bracket; the back windows boarded; rotten apples spilled and a puddle of black rot
#     under the bins, rats at them; fallen shingles and rubble by the stall, broken crate boards; cobwebs; crows on the
#     parapet and the awning rail. The awning re-striped oxblood and soot (Charred) or ash and crimson (Hellstone),
#     grimed.
# Everything is placed in the builder's own (raw) coordinates and mapped onto the fitted model by F(). Produce that is
# turned (_rev) goes into own buckets fed only by _t3 (colour per corner, no UVs); Kit-made pieces go into others.
extends RefCounted

const LK = preload("res://scripts/holy_houses/lantern_kit.gd")
const CW = preload("res://scripts/cobweb.gd")
const HH = preload("res://scripts/holy_houses.gd")
const RM = preload("res://scripts/refined_models.gd")
const RF = preload("res://scripts/holy_houses/rotten_food.gd")
const DP = preload("res://scripts/display_produce.gd")   # (heaven's produce: Dec 23)

const GOLD := Color(0.96, 0.8, 0.42)

# _fit's scale and shift for this model (measured on the built model)
const SX := 0.997022
const SY := 0.992742
const SZ := 0.997768
const OX := -0.009094
const OY := 0.019632
const OZ := 0.024118

# the builder's numbers (raw)
const ZF := 0.45          # the front wall's plaster (timbers 3 cm proud)
const ZB := -3.9          # the back wall's
const CY := 1.13          # the counter's top (z 0.39..0.81, x -1.6..1.9)
const PAR_Z := 0.49       # the terrace parapet's front face (y 3.44..3.8), its rail y 3.8..3.88 (z 0.41..0.53)
const RAIL_Y := 3.88
const PAV_Z := 0.23       # the pavilion's front posts (x -0.4, 1.0, 2.4; 0.14 square; y 3.44..4.87)
const PAV_BEAM := 4.72    # its front eave beam's underside (z 0.16..0.30)
const POLE_X := 2.85      # the awning's poles (r 0.055, z 2.18, to y 2.7); its front rail y 2.64 z 2.18
const POLE_Z := 2.18
const STALL_TOP := 0.85   # the stall's trestle: x 3.65..4.35, z -2.65..-0.05
const STALL_BEAM := 2.11  # the stall's front beam's underside (z 0.14..0.26, x 3.1..5.3)


# bin kinds: [item radius, grid across, extra on top, mound shade]
const KINDS := {
	"gold_apple": [0.064, 4, 5, Color(0.8, 0.55, 0.14)],
	"pomegranate": [0.078, 3, 4, Color(0.5, 0.07, 0.09)],
	"starfruit": [0.055, 4, 3, Color(0.8, 0.64, 0.18)],
	"pearl": [0.035, 3, 1, Color(0.72, 0.7, 0.66)],
	"manna": [0.082, 3, 3, Color(0.72, 0.56, 0.34)],
	"cloudbread": [0.092, 3, 1, Color(0.86, 0.82, 0.74)],
}
const HEAVEN_BINS := ["gold_apple", "pomegranate", "starfruit", "pearl", "manna", "cloudbread", "honeycomb", "gold_apple"]
# (hell's are rotten_food.gd's: a trestle of fruit, one of peppers and pumpkins, one of fish and meat, crates of eyes and
# pumpkins)
const HELL_BINS := ["apple", "plum", "pepper", "gourd", "fish", "meat", "eye", "gourd"]


static func F(p: Vector3) -> Vector3:
	return Vector3(p.x * SX + OX, p.y * SY + OY, p.z * SZ + OZ)


static var _own := {}
static func material(bucket: String) -> Material:
	if _own.has(bucket):
		return _own[bucket]
	var m: Material
	match bucket:
		"own_goods":
			m = DP.material()
		"own_fruit":
			m = RM._paint(Color.WHITE, 0.55, 0.0)
		"own_rot", "own_gourd":
			m = RF.material(bucket)
		"own_jar":
			m = _vc(0.12, 0.0, Color(1.0, 0.6, 0.1), 0.1)
		"own_ooze":
			m = RM._paint(Color.WHITE, 0.36, 0.0)   # (smoother than this it mirrors the sky and goes lilac)
		"own_lamp_holy":
			m = RM._glow(Color(1.0, 0.84, 0.58), 1.3)
		"own_lamp_hell":
			m = RM._glow(Color(0.6, 0.95, 0.28), 1.6)
		"own_fly":
			m = RM._paint(Color.WHITE, 0.75, 0.0)
		"own_oak_hell":
			m = HH.cond_mat(load("res://scripts/refined_village_a.gd")._mat("oak"), 1.0)
		_:
			m = RM._paint(Color.WHITE, 0.8, 0.0)
	_own[bucket] = m
	return m


static func _vc(rough: float, metal: float, emit: Color, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = rough
	m.metallic = metal
	m.emission_enabled = true
	m.emission = emit
	m.emission_energy_multiplier = e
	return m


static func build(k, hv: bool, look: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2525 + (0 if hv else 70) + look * 11
	var bins := _bins()
	for i in bins.size():
		if hv:
			_heap(k, bins[i], HEAVEN_BINS[i], rng)
		else:
			RF.fill(k, HELL_BINS[i], bins[i][0], bins[i][1], bins[i][2], bins[i][3], rng)
	if hv:
		_heaven(k, look, rng)
	else:
		_hell(k, look, rng)


# ================================================================ small parts

# A triangle in raw space, a colour per corner, wound to face `out` (only into _t3-fed buckets).
static func _t3(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color, out: Vector3) -> void:
	var A := F(a)
	var B := F(b)
	var C := F(c)
	if (B - A).cross(C - A).dot(out) > 0.0:
		var t := B
		B = C
		C = t
		var tc := cb
		cb = cc
		cc = tc
	st.set_color(ca)
	st.add_vertex(A)
	st.set_color(cb)
	st.add_vertex(B)
	st.set_color(cc)
	st.add_vertex(C)


# A turned shape in raw space: prof = [[radius, height], ...] bottom up in units of r and h, n sides, through xf (its
# local +y the axis). colf(t, a): each corner's colour (t = the profile point's index / last, a round it); shape(t, a):
# an optional multiplier on the radius (lumps, ribs, wrinkles).
static func _rev(k, st: SurfaceTool, xf: Transform3D, prof: Array, r: float, h: float, n: int, colf: Callable, shape := Callable()) -> void:
	k.grp(st)
	var last := prof.size() - 1
	var pt := func(i: int, a: float) -> Vector3:
		var rr: float = float(prof[i][0]) * r
		if shape.is_valid():
			rr *= float(shape.call(float(i) / last, a))
		return xf * Vector3(cos(a) * rr, float(prof[i][1]) * h, sin(a) * rr)
	for i in last:
		var r0: float = prof[i][0]
		var r1: float = prof[i + 1][0]
		var t0 := float(i) / last
		var t1 := float(i + 1) / last
		for j in n:
			var a0 := TAU * j / n
			var a1 := TAU * (j + 1) / n
			var am := (a0 + a1) * 0.5
			var ol := Vector3(cos(am), 0.0, sin(am)) * (float(prof[i + 1][1]) - float(prof[i][1])) * h - Vector3.UP * (r1 - r0) * r
			if ol.length() < 0.0000001:
				continue
			var o := xf.basis * ol
			var v00: Vector3 = pt.call(i, a0)
			var v01: Vector3 = pt.call(i, a1)
			var v10: Vector3 = pt.call(i + 1, a0)
			var v11: Vector3 = pt.call(i + 1, a1)
			var c00: Color = colf.call(t0, a0)
			var c01: Color = colf.call(t0, a1)
			var c10: Color = colf.call(t1, a0)
			var c11: Color = colf.call(t1, a1)
			if r0 < 0.00001:
				_t3(st, v00, v10, v11, c00, c10, c11, o)
			elif r1 < 0.00001:
				_t3(st, v00, v10, v01, c00, c10, c01, o)
			else:
				_t3(st, v00, v10, v11, c00, c10, c11, o)
				_t3(st, v00, v11, v01, c00, c11, c01, o)


# A Basis whose y is `ax`.
static func _axis(ax: Vector3) -> Basis:
	ax = ax.normalized()
	var x := ax.cross(Vector3.FORWARD if absf(ax.z) < 0.9 else Vector3.RIGHT).normalized()
	return Basis(x, ax, x.cross(ax))


# A cheap hash noise 0..1 of a few numbers.
static func _hn(a: float, b: float, c := 0.0) -> float:
	var v := sin(a * 12.9898 + b * 78.233 + c * 37.719) * 43758.5453
	return v - floor(v)


static func _box(k, st: SurfaceTool, c: Vector3, sz: Vector3, col: Color, bas := Basis(), ch := 0.003) -> void:
	k.cbox(st, F(c), sz, ch, col, bas)


static func _bar(k, st: SurfaceTool, a: Vector3, b: Vector3, r: float, col: Color, n := 6) -> void:
	k.bar(st, F(a), F(b), r, col, n)


static func _tube(k, st: SurfaceTool, pts: Array, r: float, col: Color, n := 5) -> void:
	k.tube(st, pts.map(func(p: Vector3) -> Vector3: return F(p)), r, col, n)


static func _lathe(k, st: SurfaceTool, prof: Array, n: int, at: Vector3, bas := Basis()) -> void:
	k.lathe(st, prof, n, F(at), Callable(), bas)


# A leaf (Kit tris, both sides): from root along dir, its face nrm.
static func _leaf(k, st: SurfaceTool, root: Vector3, dir: Vector3, nrm: Vector3, len: float, wid: float, col: Color) -> void:
	dir = dir.normalized()
	var w := nrm.cross(dir).normalized()
	nrm = dir.cross(w).normalized()
	var tip := F(root + dir * len)
	var a := F(root + dir * len * 0.4 + w * wid * 0.5)
	var b := F(root + dir * len * 0.4 - w * wid * 0.5)
	var R := F(root)
	# (Dec 20: the back sheet on the front's own corners, each in its own smoothing group: a closed card,
	# no open rim to see past; an offset back let rays slip past its edge onto the front's back)
	k.grp(st)
	k.tri(st, R, a, tip, col, nrm)
	k.tri(st, R, tip, b, col, nrm)
	k.grp(st)
	k.tri(st, R, a, tip, col.darkened(0.15), -nrm)
	k.tri(st, R, tip, b, col.darkened(0.15), -nrm)


# A flat slab from a 2D outline (may be concave) at o in the plane u, v, th thick (Kit, into st).
static func _slab(k, st: SurfaceTool, outline: Array, T: Transform3D, th: float, col: Color) -> void:
	var idx := Geometry2D.triangulate_polygon(PackedVector2Array(outline))
	var f := []
	var b := []
	for p: Vector2 in outline:
		f.append(F(T * Vector3(p.x, p.y, th * 0.5)))
		b.append(F(T * Vector3(p.x, p.y, -th * 0.5)))
	var n := T.basis.z.normalized()
	k.grp(st)
	for t in range(0, idx.size(), 3):
		k.tri(st, f[idx[t]], f[idx[t + 1]], f[idx[t + 2]], col, n)
	k.grp(st)
	for t in range(0, idx.size(), 3):
		k.tri(st, b[idx[t]], b[idx[t + 1]], b[idx[t + 2]], col.darkened(0.1), -n)
	for i in outline.size():
		var i1 := (i + 1) % outline.size()
		var e: Vector2 = (outline[i1] as Vector2) - (outline[i] as Vector2)
		k.grp(st)
		k.quad(st, f[i], f[i1], b[i1], b[i], col.darkened(0.06), T.basis * Vector3(e.y, -e.x, 0))


# ================================================================ the bins

# The base's bins: [floor middle (raw), yaw, inner size, side height] (refined_village_a.gd _market / _crate).
static func _bins() -> Array:
	var out := []
	for e: Array in [[-1.95, 3.38, 0.1], [0.05, 3.48, -0.04], [2.05, 3.33, -0.12]]:
		var yaw: float = e[2]
		for s: float in [-1.0, 1.0]:
			var c := Vector3(float(e[0]), 0, float(e[1])) + Basis(Vector3.UP, yaw) * Vector3(s * 0.38, 0.5, 0)
			out.append([c + Vector3.UP * 0.022, yaw, Vector2(0.646, 0.646), 0.238])
	out.append([Vector3(3.8, 0.642, 1.6), -0.05, Vector2(0.846, 0.746), 0.528])
	out.append([Vector3(4.85, 0.022, 2.0), 0.4, Vector2(0.696, 0.646), 0.478])
	return out


# Heap one bin: a mound in the produce's shade and the produce on it (a jittered grid, a few more on top). Returns the
# heap's top middle (raw), for flies.
static func _heap(k, bin: Array, kind: String, rng: RandomNumberGenerator) -> Vector3:
	var fm: Vector3 = bin[0]
	var yaw: float = bin[1]
	var inner: Vector2 = bin[2]
	var hgt: float = bin[3]
	var b := Basis(Vector3.UP, yaw)
	if kind == "honeycomb":
		_comb_bin(k, fm, b, inner, hgt, rng)
		return fm + Vector3.UP * hgt
	var spec: Array = KINDS[kind]
	var r: float = spec[0]
	var shade: Color = spec[3]
	var base := maxf(hgt - r * 1.6, hgt * 0.3)
	var mound := func(u: float, v: float) -> float:
		return base + r * 1.2 * (1.0 - u * u) * (1.0 - v * v)
	DP.bed(_goods(k), MAP, fm, b, inner, mound, shade, r)
	var h := DP.over_bed(fm, b, inner, mound)
	var hl: float = {"starfruit": 0.07, "pearl": 0.07}.get(kind, r)
	var sp := minf(0.86, 1.0 - (hl + 0.012) / (minf(inner.x, inner.y) * 0.5))
	var n: int = spec[1]
	var nx := n if inner.x >= inner.y else maxi(2, int(round(n * inner.x / inner.y)))
	var nz := n if inner.y >= inner.x else maxi(2, int(round(n * inner.y / inner.x)))
	var spots := []
	for i in nx:
		for j in nz:
			spots.append(Vector3((((i + 0.5) / nx * 2.0 - 1.0) + rng.randf_range(-0.05, 0.05)) * sp, (((j + 0.5) / nz * 2.0 - 1.0) + rng.randf_range(-0.05, 0.05)) * sp, 0.0))
	for i in int(spec[2]):
		spots.append(Vector3(rng.randf_range(-0.5, 0.5) * sp, rng.randf_range(-0.5, 0.5) * sp, 1.0))
	for s: Vector3 in spots:
		var lift := r * (0.5 if s.z < 0.5 else 1.2)
		var at: Vector3 = fm + b * Vector3(s.x * inner.x * 0.5, float(mound.call(s.x, s.y)) + lift, s.y * inner.y * 0.5)
		var inw := b * Vector3(-s.x + rng.randf_range(-0.3, 0.3), -0.3, -s.y + rng.randf_range(-0.3, 0.3))
		match kind:
			"gold_apple": DP.apple(h, at, r, rng, "gold", DP.pose(rng, 0.6), 9 if fm.y > 0.3 else 8)   # (the crate on the ground: farther from the eye)
			"pomegranate": DP.pomegranate(h, at, r, rng, rng.randf() < 0.3)
			"starfruit": DP.star_fruit(h, at, r, rng)
			"pearl": DP.pearls(h, at + Vector3.UP * 0.03, (inw.normalized() + Vector3.UP * 0.1).normalized(), r * 1.06, [[3, 0.2, 1.15], [2, 0.55, 0.95], [1, 0.86, 0.0]], r * 4.2, rng)
			"manna": DP.manna(h, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.3, 0.3)), at - Vector3.UP * r * 0.42), r, rng)
			"cloudbread": DP.cloud_bread(h, at, r, rng)
	if kind == "starfruit":
		for i in 4:
			var sc := fm + b * Vector3(rng.randf_range(-0.5, 0.5) * sp * inner.x * 0.5, base + r * 2.5 + i * 0.004, rng.randf_range(-0.5, 0.5) * sp * inner.y * 0.5)
			DP.star_slice(h, sc, r * 1.05, Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.35, 0.35)), rng)
	h.emit(_goods(k), MAP)
	return fm + Vector3.UP * (base + r * 2.0)


# ---------------------------------------------------------------- heaven's produce (display_produce.gd's, one at a time)

const MAP := Transform3D(Basis(Vector3(SX, 0, 0), Vector3(0, SY, 0), Vector3(0, 0, SZ)), Vector3(OX, OY, OZ))   # (F as a transform)


# The bucket it all goes into (UV and UV2 from its first corner on).
static func _goods(k) -> SurfaceTool:
	if not k.sts.has("own_goods"):
		k.sts["own_goods"] = DP.FK.begin()
	return k.st("own_goods")


# Things lying on a counter or a table, or hanging (from_above false: seen from below too): make(heap).
static func _lay(k, make: Callable, from_above := true) -> void:
	var h := DP.Heap.new()
	make.call(h)
	h.emit(_goods(k), MAP, from_above)


static func _gold_apple(k, at: Vector3, r: float, rng: RandomNumberGenerator) -> void:
	_lay(k, func(h: DP.Heap) -> void: DP.apple(h, at, r, rng, "gold", Basis(), 14), false)


# A bunch hanging from `top` along `axis`: rows of 4, 3, 2, 1 pearls (heaven) or eyeballs (hell), on a stem.
static func _bunch(k, top: Vector3, axis: Vector3, pr: float, rng: RandomNumberGenerator, eyes: bool) -> void:
	var rows := [[4, 0.18, 1.45], [3, 0.42, 1.2], [2, 0.66, 0.95], [1, 0.86, 0.0]]
	var L := pr * 6.0
	if not eyes:
		_lay(k, func(h: DP.Heap) -> void: DP.pearls(h, top, axis, pr, rows, L, rng, 8 if top.y < 3.0 else 6), false)   # (rounder where you can stand by them)
		return
	var u := axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
	var w := axis.cross(u).normalized()
	_tube(k, k.st("paint"), [top - axis * pr * 1.2, top, top + axis * L * 0.7], pr * 0.16, Color(0.42, 0.08, 0.07), 4)
	for row: Array in rows:
		var cnt: int = row[0]
		var off := rng.randf() * TAU
		for i in cnt:
			var a := off + TAU * i / cnt
			var c: Vector3 = top + axis * L * float(row[1]) + (u * cos(a) + w * sin(a)) * pr * float(row[2])
			var rr := pr * rng.randf_range(0.9, 1.08)
			var look := ((c - (top + axis * L * float(row[1]))) + Vector3(rng.randf_range(-0.5, 0.5), 0.6, rng.randf_range(-0.2, 0.8)) * pr).normalized()
			if cnt == 1:
				look = (axis + Vector3(0, 0, 0.5)).normalized()
			RF.eye(k, c, rr, look, rng)


# (at: its foot)
static func _manna(k, at: Vector3, r: float, rng: RandomNumberGenerator) -> void:
	_lay(k, func(h: DP.Heap) -> void: DP.manna(h, Transform3D(Basis(), at), r, rng, 14))


static func _comb_bin(k, fm: Vector3, b: Basis, inner: Vector2, hgt: float, rng: RandomNumberGenerator) -> void:
	# loose comb filling the bottom, five slabs stood in it on edge, leaning a little
	var y := hgt * 0.75
	DP.bed(_goods(k), MAP, fm, b, inner, func(_u: float, _v: float) -> float: return y - 0.02, Color(0.6, 0.36, 0.08), 0.05, 2)
	_lay(k, func(h: DP.Heap) -> void:
		for i in 2:
			for j in 2:
				DP.comb(h, Transform3D(b * Basis(Vector3.UP, rng.randf_range(-0.12, 0.12)) * Basis(Vector3.RIGHT, -PI * 0.5 + rng.randf_range(-0.05, 0.05)), fm + b * Vector3((i - 0.5) * inner.x * 0.49, y + 0.002 * (i + j * 2), (j - 0.5) * inner.y * 0.49)), inner.x * 0.47, inner.y * 0.47, 0.036, rng)
		for i in 5:
			var x := (i - 2) * 0.155
			var sb := b * Basis(Vector3.UP, PI * 0.5 + rng.randf_range(-0.1, 0.1)) * Basis(Vector3.RIGHT, rng.randf_range(-0.2, 0.2))
			DP.comb(h, Transform3D(sb, fm + b * Vector3(x, y + 0.1, rng.randf_range(-0.05, 0.05))), 0.42, 0.21, 0.036, rng))


# ---------------------------------------------------------------- hell's produce

# Flies sitting on a level top round c, within rad (x, z).
static func _flies(k, c: Vector3, rad: Vector2, n: int, rng: RandomNumberGenerator) -> void:
	for i in n:
		RF.fly(k, c + Vector3(rng.randf_range(-1, 1) * rad.x, 0, rng.randf_range(-1, 1) * rad.y), Vector3.UP, rng)


# ================================================================ shared dressing

# A bird (dove or crow) standing at feet, facing `face` (level); peck: its head down to the ground.
static func _bird(k, feet: Vector3, face: Vector3, sc: float, col: Color, beak: Color, crow: bool, peck := false) -> void:
	var CH: GDScript = load("res://scripts/cloud_houses.gd")
	var st: SurfaceTool = k.st("paint")
	var f := Vector3(face.x, 0, face.z).normalized()
	var s := Vector3.UP.cross(f).normalized()
	var tilt := -0.35 if peck else 0.25
	var bf := (f * cos(tilt) + Vector3.UP * sin(tilt)).normalized()
	var bu := bf.cross(s).normalized()
	if bu.y < 0.0:
		bu = -bu
	var c := feet + Vector3.UP * 0.085 * sc
	CH._ell(k, st, F(c), Basis(bf, bu, s), Vector3(0.11, 0.068, 0.064) * sc, col, 4, 8)
	var head := c + f * 0.1 * sc + Vector3.UP * (0.07 if not peck else -0.035) * sc
	k.blob(st, F(head), Vector3.ONE * (0.05 if crow else 0.045) * sc, col, 4, 7)
	var bd := (f + Vector3.DOWN * (0.15 if not peck else 0.9)).normalized()
	_lathe(k, st, [[0.0, -0.004, beak], [0.016 * sc, 0.0], [0.0, (0.08 if crow else 0.045) * sc]], 6, head + bd * 0.036 * sc, _axis(bd))
	for sg: float in [-1.0, 1.0]:
		k.blob(st, F(head + f * 0.022 * sc + s * sg * 0.039 * sc + Vector3.UP * 0.012 * sc), Vector3.ONE * 0.008 * sc, Color(0.02, 0.02, 0.02) if not crow else Color(0.5, 0.42, 0.2), 2, 4)
	var td := (-f * cos(0.3) - Vector3.UP * sin(0.3)).normalized()
	if peck:
		td = (-f * cos(0.3) + Vector3.UP * sin(0.5)).normalized()
	CH._ell(k, st, F(c + td * 0.14 * sc), Basis(td, td.cross(s).normalized(), s), Vector3(0.1, 0.012, 0.042) * sc, col.darkened(0.08), 2, 6)
	for sg: float in [-1.0, 1.0]:
		var wd := (bf * cos(0.2) - Vector3.UP * sin(0.2)).normalized()
		var ws := s * sg
		CH._ell(k, st, F(c + ws * 0.046 * sc + Vector3.UP * 0.01 * sc - bf * 0.03 * sc), Basis(wd, wd.cross(ws).normalized(), ws), Vector3(0.11, 0.045, 0.016) * sc, col.darkened(0.1), 3, 6)
		_bar(k, st, c - Vector3.UP * 0.05 * sc + s * sg * 0.022 * sc, feet + s * sg * 0.022 * sc + Vector3.UP * 0.004, 0.006 * sc, Color(0.75, 0.4, 0.42) if not crow else Color(0.08, 0.07, 0.06), 4)


# A lantern hanging from top, swung by tilt about z (Kit), in brass or iron; hell's has a pane out.
static func _lantern(k, top: Vector3, tilt: float, hv: bool) -> void:
	LK.hang(k, F(top), Basis(Vector3.BACK, tilt * 0.35), "holy" if hv else "hell")


# The bracket off the left awning pole that the lantern hangs from (hell: bent down, the lantern askew).
static func _pole_lantern(k, hv: bool) -> void:
	var ms: SurfaceTool = k.st("gilt") if hv else k.st("iron")
	var col := GOLD if hv else Color(0.26, 0.13, 0.07)
	var px := -POLE_X - 0.05
	var end := Vector3(-3.2, 2.47 if hv else 2.36, POLE_Z)
	_bar(k, ms, Vector3(px + 0.004, 2.47, POLE_Z), end, 0.011, col)
	_bar(k, ms, Vector3(px + 0.004, 2.27, POLE_Z), Vector3(-3.05, 2.46 if hv else 2.4, POLE_Z), 0.008, col)
	# the band round the pole
	k.torus(ms, F(Vector3(-POLE_X, 2.47, POLE_Z)), Vector3.UP, 0.062, 0.008, col, 10, 4)
	k.torus(ms, F(Vector3(-POLE_X, 2.27, POLE_Z)), Vector3.UP, 0.062, 0.008, col, 10, 4)
	if hv:
		k.blob(ms, F(end + Vector3(-0.012, 0, 0)), Vector3.ONE * 0.018, col, 4, 6)
	_lantern(k, end + Vector3(0.0, -0.012, 0), 0.0 if hv else 0.28, hv)


# The sign on the terrace parapet over the shop (heaven: cream, gilt frame, a golden apple; hell: charred, hanging
# off its one nail, a worm-eaten apple core on it, a broken end).
static func _sign(k, hv: bool, look: int, rng: RandomNumberGenerator) -> void:
	var cx := 0.6
	var cy := 3.62
	var z := PAR_Z + 0.03
	if hv:
		_box(k, k.st("paint"), Vector3(cx, cy, z), Vector3(1.6, 0.3, 0.025), Color(0.55, 0.72, 0.9))
		var g: SurfaceTool = k.st("gilt")
		for e: Array in [[Vector3(cx, cy + 0.14, z + 0.02), Vector3(1.6, 0.022, 0.016)], [Vector3(cx, cy - 0.14, z + 0.02), Vector3(1.6, 0.022, 0.016)], [Vector3(cx - 0.789, cy, z + 0.02), Vector3(0.022, 0.258, 0.016)], [Vector3(cx + 0.789, cy, z + 0.02), Vector3(0.022, 0.258, 0.016)]]:
			_box(k, g, e[0], e[1], GOLD)
		_gold_apple(k, Vector3(cx, cy - 0.025, z + 0.05), 0.1, rng)
		_bar(k, g, Vector3(cx, cy + 0.07, z + 0.06), Vector3(cx + 0.015, cy + 0.115, z + 0.06), 0.008, GOLD, 5)
		_leaf(k, g, Vector3(cx + 0.01, cy + 0.095, z + 0.06), Vector3(1, 0.45, 0), Vector3.BACK, 0.1, 0.05, GOLD)
		for sx: float in [-1.0, 1.0]:
			# a bunch of pearl grapes either side, hung from a gilt knot
			k.blob(g, F(Vector3(cx + sx * 0.5, cy + 0.1, z + 0.03)), Vector3(0.022, 0.016, 0.012), GOLD, 4, 8)
			_bunch(k, Vector3(cx + sx * 0.5, cy + 0.08, z + 0.045), Vector3.DOWN, 0.019, rng, false)
			_leaf(k, g, Vector3(cx + sx * 0.5, cy + 0.1, z + 0.035), Vector3(sx, 0.3, 0), Vector3.BACK, 0.09, 0.045, GOLD)
		return
	var piv := Vector3(cx - 0.58, cy + 0.1, z)
	var T := Transform3D(Basis(Vector3.BACK, -0.21), piv) * Transform3D(Basis(), Vector3(cx, cy, z) - piv)
	var col := Color(0.17, 0.11, 0.08) if look == 0 else Color(0.32, 0.28, 0.25)
	_slab(k, k.st("paint"), [Vector2(-0.65, -0.13), Vector2(0.36, -0.13), Vector2(0.43, -0.07), Vector2(0.37, -0.02), Vector2(0.48, 0.04), Vector2(0.41, 0.09), Vector2(0.45, 0.13), Vector2(-0.65, 0.13)], T, 0.025, col)
	# the nail it hangs from, and the empty hole the other went through
	var ir: SurfaceTool = k.st("iron")
	k.lathe(ir, [[0.0, -0.01, Color(0.3, 0.16, 0.08)], [0.012, -0.01], [0.012, 0.004], [0.0, 0.008]], 6, F(piv + Vector3(0, 0, 0.014)), Callable(), _axis(Vector3.BACK))
	_bar(k, ir, Vector3(cx + 0.58, cy + 0.11, PAR_Z + 0.006), Vector3(cx + 0.6, cy + 0.07, PAR_Z + 0.05), 0.005, Color(0.3, 0.16, 0.08), 4)
	# the apple core on it, a worm out of it
	var cc := T * Vector3(-0.12, 0.0, 0.035)
	var up := T.basis.y
	var cb := Basis(T.basis.x, up, T.basis.z)
	_rev(k, k.st("own_fruit"), Transform3D(cb, cc - up * 0.1), [[0.0, 0.0], [0.5, 0.05], [0.8, 0.2], [0.34, 0.4], [0.3, 0.6], [0.75, 0.82], [0.45, 0.96], [0.0, 1.0]], 0.095, 0.24, 7, func(t: float, a: float) -> Color:
		if t < 0.15 or t > 0.85:
			return Color(0.25, 0.08, 0.05)
		return Color(0.8, 0.62, 0.3).darkened(0.45 * absf(sin(a * 2.0))))
	_bar(k, k.st("paint"), cc + up * 0.13, cc + up * 0.18 + T.basis.x * 0.02, 0.007, Color(0.2, 0.14, 0.08), 4)
	_tube(k, k.st("paint"), [cc + T.basis.z * 0.02, cc + T.basis.z * 0.06 + T.basis.x * 0.04 + up * 0.03, cc + T.basis.z * 0.07 + T.basis.x * 0.09 + up * 0.0, cc + T.basis.z * 0.06 + T.basis.x * 0.12 - up * 0.03], 0.011, Color(0.92, 0.75, 0.68), 6)


# ================================================================ heaven

static func _heaven(k, look: int, rng: RandomNumberGenerator) -> void:
	_sign(k, true, look, rng)
	_pole_lantern(k, true)
	_counter_heaven(k, rng)
	_stall_heaven(k, rng)
	_pavilion_heaven(k, rng)
	for x: float in [-2.83, -1.6]:
		_lily_pail(k, Vector3(x, 0, ZF + 0.3), rng)
	for x: float in [1.65, -1.65]:
		_window_box(k, x, rng)
	_bird(k, Vector3(-2.35, RAIL_Y, 0.47), Vector3(0.3, 0, 1), 1.0, Color(0.96, 0.96, 0.94), Color(0.85, 0.6, 0.55), false)
	_bird(k, Vector3(-2.0, RAIL_Y, 0.47), Vector3(-0.6, 0, 1), 1.0, Color(0.94, 0.94, 0.93), Color(0.85, 0.6, 0.55), false)
	_bird(k, Vector3(-0.95, 0.0, 4.15), Vector3(1, 0, 0.3), 1.0, Color(0.96, 0.96, 0.94), Color(0.85, 0.6, 0.55), false, true)
	var st: SurfaceTool = k.st("paint")
	for i in 4:
		k.blob(st, F(Vector3(-0.82 + rng.randf_range(-0.06, 0.12), 0.006, 4.18 + rng.randf_range(-0.08, 0.08))), Vector3(0.008, 0.005, 0.007), Color(0.96, 0.9, 0.75), 3, 5)


static func _counter_heaven(k, rng: RandomNumberGenerator) -> void:
	var z := 0.64
	# manna loaves on a board
	_box(k, k.st("paint"), Vector3(-1.15, CY + 0.016, z), Vector3(0.52, 0.026, 0.24), Color(0.8, 0.64, 0.42))
	for x: float in [-1.32, -1.15, -0.98]:
		_manna(k, Vector3(x, CY + 0.029, z), 0.07, rng)
	# honey jars and a dipper
	var jar: SurfaceTool = k.st("own_jar")
	for e: Array in [[-0.6, 1.0], [-0.44, 0.85]]:
		var s: float = e[1]
		var x: float = e[0]
		k.lathe(jar, [[0.0, 0.0, Color(0.9, 0.56, 0.1)], [0.042 * s, 0.0], [0.05 * s, 0.02 * s], [0.05 * s, 0.09 * s], [0.036 * s, 0.11 * s], [0.0, 0.11 * s]], 10, F(Vector3(x, CY + 0.004, z + 0.02)))
		k.lathe(k.st("paint"), [[0.0, 0.0, Color(0.97, 0.95, 0.9)], [0.048 * s, 0.0], [0.05 * s, 0.025 * s], [0.0, 0.03 * s]], 10, F(Vector3(x, CY + 0.004 + 0.104 * s, z + 0.02)))
		_bar(k, k.st("gilt"), Vector3(x - 0.04 * s, CY + 0.12 * s, z + 0.02), Vector3(x + 0.04 * s, CY + 0.12 * s, z + 0.02), 0.003, GOLD, 4)
	_bar(k, k.st("paint"), Vector3(-0.32, CY + 0.012, z - 0.04), Vector3(-0.22, CY + 0.012, z + 0.08), 0.006, Color(0.75, 0.58, 0.36), 5)
	_lathe(k, k.st("own_jar"), [[0.0, -0.02, Color(0.9, 0.6, 0.15)], [0.016, -0.015], [0.016, 0.015], [0.0, 0.02]], 6, Vector3(-0.32, CY + 0.018, z - 0.04), _axis(Vector3(-0.1, 0, -0.12)))
	# a vase of white lilies
	var vx := 0.25
	_lathe(k, k.st("paint"), [[0.0, 0.0, Color(0.95, 0.96, 0.98)], [0.05, 0.0], [0.065, 0.06], [0.045, 0.17], [0.04, 0.2], [0.052, 0.22], [0.0, 0.215]], 10, Vector3(vx, CY + 0.003, z))
	for i in 3:
		var a := TAU * i / 3.0 + 0.4
		_lily(k, Vector3(vx, CY + 0.2, z), Vector3(cos(a) * 0.35, 1.0, sin(a) * 0.35 + 0.15).normalized(), rng.randf_range(0.22, 0.32), rng)
	# the brass balance, a golden apple in one pan and three gold weights in the other
	var bx := 1.35
	var g: SurfaceTool = k.st("gilt")
	_lathe(k, g, [[0.0, 0.0, GOLD], [0.07, 0.0], [0.07, 0.015], [0.03, 0.03], [0.015, 0.04], [0.0, 0.04]], 12, Vector3(bx, CY + 0.003, z))
	_bar(k, g, Vector3(bx, CY + 0.04, z), Vector3(bx, CY + 0.4, z), 0.01, GOLD, 6)
	_bar(k, g, Vector3(bx - 0.2, CY + 0.4, z), Vector3(bx + 0.2, CY + 0.4, z), 0.008, GOLD, 6)
	k.blob(g, F(Vector3(bx, CY + 0.42, z)), Vector3.ONE * 0.016, GOLD, 4, 8)
	for sx: float in [-1.0, 1.0]:
		var pc := Vector3(bx + sx * 0.2, CY + 0.17, z)
		k.lathe(g, [[0.0, 0.0, GOLD], [0.07, 0.025], [0.075, 0.03], [0.065, 0.032], [0.0, 0.01]], 12, F(pc))
		for i in 3:
			var a := TAU * i / 3.0 + 0.5
			_bar(k, g, pc + Vector3(cos(a) * 0.068, 0.028, sin(a) * 0.068), Vector3(bx + sx * 0.2, CY + 0.395, z), 0.0025, GOLD, 3)
	_gold_apple(k, Vector3(bx - 0.2, CY + 0.17 + 0.012 + 0.055 * 0.8, z), 0.055, rng)
	for i in 3:
		_lathe(k, g, [[0.0, 0.0, GOLD], [0.02, 0.0], [0.02, 0.02], [0.008, 0.026], [0.0, 0.03]], 8, Vector3(bx + 0.2 + (i - 1) * 0.03, CY + 0.17 + 0.012, z + (0.02 if i == 1 else -0.01)))


# A white lily: a stem from base along dir, a trumpet flower at its end, two leaves.
static func _lily(k, base: Vector3, dir: Vector3, len: float, rng: RandomNumberGenerator) -> void:
	var st: SurfaceTool = k.st("paint")
	var tip := base + dir * len
	var bend := tip + (dir + Vector3(rng.randf_range(-0.3, 0.3), -0.5, rng.randf_range(0.0, 0.5))).normalized() * 0.03
	_tube(k, st, [base, base + dir * len * 0.5, tip, bend], 0.004, Color(0.3, 0.52, 0.2), 4)
	var fd := (bend - tip).normalized()
	var fb := _axis(fd)
	# (Dec 20: closed: the trumpet starts from a point and its lip folds back in to a point inside the throat; it was
	# open at both ends, and its open mouth showed the petals' backs)
	_lathe(k, st, [[0.0, 0.0, Color(0.9, 0.95, 0.8)], [0.012, 0.03, Color(0.98, 0.98, 0.95)], [0.035, 0.075, Color(1, 1, 0.98)], [0.05, 0.085], [0.046, 0.087], [0.0, 0.045]], 6, bend, fb)
	k.blob(k.st("gilt"), F(bend + fd * 0.06), Vector3.ONE * 0.007, GOLD, 3, 4)
	for sg: float in [-1.0, 1.0]:
		var r := base + dir * len * rng.randf_range(0.2, 0.45)
		_leaf(k, st, r, (dir + Vector3(sg * 0.6, 0.1, 0.2)).normalized(), Vector3(0, 0, 1), 0.12, 0.025, Color(0.3, 0.55, 0.22))


static func _lily_pail(k, at: Vector3, rng: RandomNumberGenerator) -> void:
	_lathe(k, k.st("zinc"), [[0.0, 0.0, Color(0.72, 0.74, 0.76)], [0.11, 0.0], [0.13, 0.26], [0.14, 0.27], [0.125, 0.27], [0.11, 0.02], [0.0, 0.02]], 16, at)
	k.torus(k.st("zinc"), F(at + Vector3.UP * 0.1), Vector3.UP, 0.118, 0.006, Color(0.62, 0.64, 0.66), 12, 3)
	_lathe(k, k.st("soil"), [[0.0, 0.0, Color(0.3, 0.22, 0.14)], [0.118, 0.0], [0.0, 0.01]], 16, at + Vector3.UP * 0.22)
	for i in 3:
		var a := TAU * i / 3.0 + rng.randf() * 0.5
		_lily(k, at + Vector3(cos(a) * 0.05, 0.23, sin(a) * 0.05), Vector3(cos(a) * 0.3, 1.0, sin(a) * 0.3).normalized(), rng.randf_range(0.42, 0.62), rng)


# A window box under a back window (x: the window's middle): painted planks on brass brackets, white flowers.
static func _window_box(k, x: float, rng: RandomNumberGenerator) -> void:
	var z := ZB - 0.035 - 0.1
	var y := 1.2
	var pc := Color(0.55, 0.72, 0.9)
	var st: SurfaceTool = k.st("paint")
	_box(k, st, Vector3(x, y, z), Vector3(0.86, 0.16, 0.18), pc)
	_box(k, k.st("soil"), Vector3(x, y + 0.072, z), Vector3(0.82, 0.006, 0.14), Color(0.3, 0.21, 0.14))
	for sx: float in [-1.0, 1.0]:
		_box(k, k.st("gilt"), Vector3(x + sx * 0.3, y - 0.09, ZB - 0.035 - 0.06), Vector3(0.02, 0.04, 0.12), GOLD)
	for i in 7:
		var p := Vector3(x + (i - 3) * 0.11 + rng.randf_range(-0.02, 0.02), y + 0.08 + rng.randf_range(0.04, 0.12), z + rng.randf_range(-0.04, 0.04))
		_bar(k, st, Vector3(p.x, y + 0.076, p.z), p, 0.004, Color(0.3, 0.5, 0.2), 4)
		k.blob(st, F(p + Vector3.UP * 0.012), Vector3(0.03, 0.02, 0.03), Color(0.99, 0.98, 0.95), 3, 6, 0.3)
		if i % 2 == 0:
			_leaf(k, st, Vector3(p.x, y + 0.085, p.z), Vector3(rng.randf_range(-1, 1), 0.6, -0.8), Vector3(0, 0.3, 1), 0.07, 0.03, Color(0.3, 0.55, 0.22))


static func _stall_heaven(k, rng: RandomNumberGenerator) -> void:
	var x := 4.0
	# milk: two white jugs
	for e: Array in [[-2.38, 1.0], [-2.12, 0.8]]:
		var s: float = e[1]
		var p := Vector3(x + 0.05, STALL_TOP + 0.004, float(e[0]))
		_lathe(k, k.st("paint"), [[0.0, 0.0, Color(0.95, 0.95, 0.96)], [0.07 * s, 0.0], [0.09 * s, 0.08 * s], [0.065 * s, 0.2 * s], [0.05 * s, 0.23 * s], [0.06 * s, 0.26 * s], [0.0, 0.25 * s, Color(0.99, 0.99, 0.98)]], 10, p)
		_tube(k, k.st("paint"), [p + Vector3(0.06 * s, 0.2 * s, 0), p + Vector3(0.13 * s, 0.18 * s, 0), p + Vector3(0.11 * s, 0.07 * s, 0), p + Vector3(0.075 * s, 0.06 * s, 0)], 0.009, Color(0.95, 0.95, 0.96), 5)
	# honey: a comb on a platter
	_lathe(k, k.st("gilt"), [[0.0, 0.0, GOLD], [0.15, 0.0], [0.17, 0.02], [0.16, 0.022], [0.0, 0.008]], 14, Vector3(x, STALL_TOP + 0.003, -1.65))
	_lay(k, func(h: DP.Heap) -> void: DP.comb(h, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5) * Basis(Vector3.BACK, 0.3), Vector3(x, STALL_TOP + 0.031, -1.65)), 0.22, 0.16, 0.035, rng))
	# cloud-bread on a board
	_box(k, k.st("paint"), Vector3(x, STALL_TOP + 0.016, -0.7), Vector3(0.42, 0.026, 0.7), Color(0.8, 0.64, 0.42))
	for z: float in [-0.92, -0.68, -0.44]:
		_lay(k, func(h: DP.Heap) -> void: DP.cloud_bread(h, Vector3(x + rng.randf_range(-0.05, 0.05), STALL_TOP + 0.03 + 0.05, z), 0.085, rng, 10))
	# pearl grapes hanging from its front beam
	for bx: float in [3.7, 4.7]:
		var top := Vector3(bx, STALL_BEAM - 0.005, 0.2)
		_bar(k, k.st("gilt"), top, top - Vector3.UP * 0.03, 0.004, GOLD, 4)
		_bunch(k, top - Vector3.UP * 0.03, Vector3.DOWN, 0.02, rng, false)


static func _pavilion_heaven(k, rng: RandomNumberGenerator) -> void:
	var st: SurfaceTool = k.st("paint")
	var vine := Color(0.42, 0.32, 0.16)
	var leaf := Color(0.42, 0.6, 0.2)
	# the golden vine up both front posts and along the eave beam's front
	for px: float in [-0.4, 2.4]:
		var pts := []
		var turns := 2.25
		var n := 22
		var a0 := PI * 0.5
		for i in n + 1:
			var t := float(i) / n
			var a := a0 + TAU * turns * t
			pts.append(Vector3(px + cos(a) * 0.112, 3.46 + t * 1.22, PAV_Z + sin(a) * 0.112))
		var inward := 1.0 if px < 1.0 else -1.0
		pts.append(Vector3(px + inward * 0.15, PAV_BEAM - 0.04, 0.33))
		pts.append(Vector3(px + inward * 0.5, PAV_BEAM - 0.03, 0.325))
		pts.append(Vector3(px + inward * 0.95, PAV_BEAM - 0.06, 0.33))
		# (Dec 20: a bend point between the spiral's top and the beam: the sharp turn there turned a stretch of the tube
		# inside out. The leaves keep their places on the old points.)
		var bent := pts.duplicate()
		var hd := ((pts[n] as Vector3) - (pts[n - 1] as Vector3)).normalized() + ((pts[n + 1] as Vector3) - (pts[n] as Vector3)).normalized()
		bent.insert(n + 1, (pts[n] as Vector3) + hd.normalized() * 0.05)
		_tube(k, st, bent, 0.011, vine, 5)
		for i in range(2, pts.size(), 3):
			var p: Vector3 = pts[i]
			var out := Vector3(p.x - px, 0, p.z - PAV_Z).normalized()
			if i > n:
				out = Vector3(0, -0.3, 1).normalized()
			_leaf(k, st, p + out * 0.01, (out + Vector3.UP * 0.4 + Vector3(rng.randf_range(-0.3, 0.3), 0, 0)).normalized(), Vector3.UP.cross(out).normalized() if absf(out.y) < 0.9 else Vector3.RIGHT, 0.11, 0.08, leaf.lerp(Color(0.85, 0.75, 0.3), rng.randf_range(0.0, 0.4)))
	for bx: float in [0.4, 1.6]:
		var top := Vector3(bx, PAV_BEAM - 0.07, 0.33)
		_bunch(k, top, Vector3(0, -1, 0.05).normalized(), 0.019, rng, false)
	# the angels' table: a white cloth, a bowl of pomegranates, a jug, two loaves
	var tx := 1.0
	var tz := -1.75
	var ty := 4.19
	var cl := Color(0.98, 0.98, 0.96)
	_box(k, st, Vector3(tx, ty + 0.004, tz), Vector3(0.88, 0.006, 1.98), cl, Basis(), 0.002)
	for sx: float in [-1.0, 1.0]:
		_box(k, st, Vector3(tx + sx * 0.446, ty - 0.07, tz), Vector3(0.006, 0.15, 1.98), cl, Basis(), 0.002)
	for sz: float in [-1.0, 1.0]:
		_box(k, st, Vector3(tx, ty - 0.07, tz + sz * 0.996), Vector3(0.898, 0.15, 0.006), cl, Basis(), 0.002)
	_lathe(k, k.st("gilt"), [[0.0, 0.0, GOLD], [0.06, 0.0], [0.06, 0.02], [0.03, 0.03], [0.14, 0.09], [0.15, 0.1], [0.13, 0.1], [0.0, 0.05]], 14, Vector3(tx, ty + 0.007, tz + 0.3))
	_lay(k, func(h: DP.Heap) -> void:
		for i in 5:
			var a := TAU * i / 5.0
			DP.pomegranate(h, Vector3(tx + cos(a) * 0.065, ty + 0.12, tz + 0.3 + sin(a) * 0.065), 0.05, rng)
		DP.pomegranate(h, Vector3(tx, ty + 0.17, tz + 0.3), 0.05, rng))
	_lathe(k, st, [[0.0, 0.0, Color(0.95, 0.95, 0.96)], [0.06, 0.0], [0.08, 0.07], [0.055, 0.18], [0.045, 0.2], [0.055, 0.23], [0.0, 0.22]], 10, Vector3(tx + 0.15, ty + 0.007, tz - 0.4))
	for z: float in [-0.25, -0.05]:
		_manna(k, Vector3(tx - 0.15, ty + 0.006, tz + z), 0.075, rng)


# ================================================================ hell

static func _hell(k, look: int, rng: RandomNumberGenerator) -> void:
	_sign(k, false, look, rng)
	_pole_lantern(k, false)
	_counter_hell(k, rng)
	_stall_hell(k, rng)
	_pavilion_hell(k, rng)
	for x: float in [1.65, -1.65]:
		_boarded(k, x, look, rng)
	_ground_hell(k, look, rng)
	var crow := Color(0.06, 0.06, 0.07)
	var cb := Color(0.1, 0.09, 0.08)
	_bird(k, Vector3(2.75, RAIL_Y, 0.47), Vector3(-0.3, 0, 1), 1.05, crow, cb, true)
	_bird(k, Vector3(-2.25, RAIL_Y, 0.47), Vector3(0.8, 0, 0.6), 1.0, crow, cb, true)
	_bird(k, Vector3(1.0, 2.68, POLE_Z), Vector3(0.2, 0, 1), 1.0, crow, cb, true, true)


static func _counter_hell(k, rng: RandomNumberGenerator) -> void:
	var z := 0.64
	# charred loaves on a scorched board
	_box(k, k.st("paint"), Vector3(-1.15, CY + 0.016, z), Vector3(0.52, 0.026, 0.24), Color(0.16, 0.1, 0.06))
	for x: float in [-1.3, -1.1]:
		RF.loaf(k, Vector3(x, CY + 0.064, z), 0.074, rng, Basis(Vector3.UP, PI * 0.5 + rng.randf_range(-0.3, 0.3)))
	# a chopping block with a cleaver stuck in it, a stain, flies
	var bx := -0.45
	_lathe(k, k.st("paint"), [[0.0, 0.0, Color(0.28, 0.18, 0.11)], [0.12, 0.0], [0.125, 0.14], [0.0, 0.14, Color(0.22, 0.08, 0.06)]], 10, Vector3(bx, CY + 0.003, z))
	var ir: SurfaceTool = k.st("iron")
	var cb := Basis(Vector3.UP, 0.4) * Basis(Vector3.BACK, 0.25)
	_box(k, ir, Vector3(bx, CY + 0.143 + 0.05, z), Vector3(0.2, 0.12, 0.006), Color(0.35, 0.22, 0.14), cb, 0.002)
	_bar(k, k.st("paint"), Vector3(bx, CY + 0.143 + 0.05, z) + cb * Vector3(0.09, 0.03, 0), Vector3(bx, CY + 0.143 + 0.05, z) + cb * Vector3(0.22, 0.05, 0), 0.014, Color(0.18, 0.12, 0.08), 6)
	_flies(k, Vector3(bx, CY + 0.143, z + 0.05), Vector2(0.07, 0.03), 3, rng)
	RF.fish(k, Vector3(-0.27, CY + 0.034, z + 0.02), Vector3(1, 0, 0.1), Vector3(0, 0, 1), 0.36, rng, true)
	# a jar with eyeballs peeping out of its mouth
	var jx := 0.25
	_lathe(k, k.st("own_ooze"), [[0.0, 0.0, Color(0.2, 0.24, 0.12)], [0.06, 0.0], [0.07, 0.03], [0.07, 0.16], [0.05, 0.19], [0.05, 0.21], [0.044, 0.21], [0.044, 0.18], [0.0, 0.18]], 10, Vector3(jx, CY + 0.003, z))
	for e: Array in [[Vector3(-0.015, 0.205, 0.0), Vector3(0, 1, 0.6)], [Vector3(0.02, 0.2, 0.012), Vector3(0.5, 1, 0.8)], [Vector3(0.0, 0.23, -0.012), Vector3(-0.3, 1, 0.9)]]:
		RF.eye(k, Vector3(jx, CY, z) + (e[0] as Vector3), 0.026, (e[1] as Vector3).normalized(), rng)
	# the rusty scale, dragged down on one side by a skull
	var sx := 1.35
	var rust := Color(0.3, 0.15, 0.08)
	_lathe(k, ir, [[0.0, 0.0, rust], [0.07, 0.0], [0.07, 0.015], [0.03, 0.03], [0.015, 0.04], [0.0, 0.04]], 10, Vector3(sx, CY + 0.003, z))
	_bar(k, ir, Vector3(sx, CY + 0.04, z), Vector3(sx, CY + 0.4, z), 0.01, rust, 6)
	var tilt := 0.42
	var bd := Vector3(cos(tilt), -sin(tilt), 0)
	var piv := Vector3(sx, CY + 0.4, z)
	_bar(k, ir, piv - bd * 0.2, piv + bd * 0.2, 0.008, rust, 6)
	var lo := piv + bd * 0.2
	var hi := piv - bd * 0.2
	# the low pan rests on the counter, the high one swings free
	var lp := Vector3(lo.x, CY + 0.004, z)
	k.lathe(ir, [[0.0, 0.0, rust], [0.07, 0.025], [0.075, 0.03], [0.065, 0.032], [0.0, 0.01]], 10, F(lp))
	var hp := Vector3(hi.x, hi.y - 0.22, z)
	k.lathe(ir, [[0.0, 0.0, rust], [0.07, 0.025], [0.075, 0.03], [0.065, 0.032], [0.0, 0.01]], 10, F(hp))
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		_bar(k, ir, lp + Vector3(cos(a) * 0.068, 0.028, sin(a) * 0.068), lo, 0.0025, rust, 3)
		_bar(k, ir, hp + Vector3(cos(a) * 0.068, 0.028, sin(a) * 0.068), hi, 0.0025, rust, 3)
	_skull(k, lp + Vector3(0, 0.03, 0), Vector3(0, 0, 1), 0.85)


# A small skull (the one bone accent): cranium, face, eye holes, jaw.
static func _skull(k, base: Vector3, face: Vector3, sc: float) -> void:
	var st: SurfaceTool = k.st("bone")
	var bone := Color(0.78, 0.72, 0.58)
	var f := face.normalized()
	var s := Vector3.UP.cross(f).normalized()
	var c := base + Vector3.UP * 0.055 * sc
	k.blob(st, F(c), Vector3(0.05, 0.048, 0.058) * sc, bone, 6, 10)
	k.cbox(st, F(c + f * 0.035 * sc - Vector3.UP * 0.03 * sc), Vector3(0.062, 0.04, 0.04) * sc, 0.008 * sc, bone.darkened(0.05), Basis(s, Vector3.UP, f))
	var dark := Color(0.05, 0.03, 0.03)
	for sg: float in [-1.0, 1.0]:
		k.blob(st, F(c + f * 0.048 * sc + s * sg * 0.019 * sc - Vector3.UP * 0.004 * sc), Vector3(0.014, 0.012, 0.008) * sc, dark, 3, 6)
	k.blob(st, F(c + f * 0.056 * sc - Vector3.UP * 0.026 * sc), Vector3(0.006, 0.009, 0.004) * sc, dark, 3, 5)


static func _stall_hell(k, rng: RandomNumberGenerator) -> void:
	var x := 4.0
	for z: float in [-2.2]:
		RF.gourd(k, Vector3(x + rng.randf_range(-0.05, 0.05), STALL_TOP + 0.002, z), 0.16, rng, Vector3(1, 0, 0.6).normalized())
	RF.gourd(k, Vector3(x + 0.12, STALL_TOP + 0.002, -1.62), 0.11, rng, Vector3(1, 0, -0.2).normalized())
	_box(k, k.st("paint"), Vector3(x, STALL_TOP + 0.016, -0.8), Vector3(0.42, 0.026, 0.8), Color(0.16, 0.1, 0.06))
	for i in 4:
		RF.loaf(k, Vector3(x + rng.randf_range(-0.04, 0.04), STALL_TOP + 0.066 + (0.075 if i == 3 else 0.0), -1.06 + i * 0.26 if i < 3 else -0.92), 0.08, rng, Basis(Vector3.UP, PI * 0.5 + rng.randf_range(-0.25, 0.25)))
	_flies(k, Vector3(x + 0.17, STALL_TOP + 0.029, -0.8), Vector2(0.03, 0.35), 4, rng)
	for bx: float in [3.6, 4.85]:
		_ristra(k, Vector3(bx, STALL_BEAM - 0.005, 0.2), rng.randf_range(0.45, 0.65), rng)
	CW.web(k, F(Vector3(5.15 - 0.075, STALL_BEAM - 0.005, 0.2)), Vector3.LEFT, Vector3.DOWN, 0.34, 0.36)


# A ristra: ember peppers tied up a string, hanging from top.
static func _ristra(k, top: Vector3, len: float, rng: RandomNumberGenerator) -> void:
	_bar(k, k.st("paint"), top, top - Vector3.UP * len, 0.004, Color(0.4, 0.33, 0.22), 4)
	var n := int(len / 0.105)
	for i in n:
		var y := 0.07 + i * (len - 0.08) / n
		var a := i * 2.4 + rng.randf_range(-0.3, 0.3)
		var out := Vector3(cos(a), 0, sin(a))
		var p := top - Vector3.UP * y + out * 0.012
		RF.pepper(k, p + (out * 0.6 + Vector3.DOWN).normalized() * 0.066, 0.024, rng, (out * 0.6 + Vector3.DOWN).normalized(), 5)


static func _pavilion_hell(k, rng: RandomNumberGenerator) -> void:
	for bx: float in [0.1, 1.0 - 0.3, 1.9]:
		_ristra(k, Vector3(bx, PAV_BEAM - 0.005, PAV_Z), rng.randf_range(0.35, 0.5), rng)
	CW.web(k, F(Vector3(-0.4 + 0.075, PAV_BEAM - 0.005, PAV_Z)), Vector3.RIGHT, Vector3.DOWN, 0.36, 0.34)
	CW.web(k, F(Vector3(2.4 - 0.075, PAV_BEAM - 0.005, PAV_Z)), Vector3.LEFT, Vector3.DOWN, 0.3, 0.34)
	# the demons' table: a gourd lantern and a tipped goblet, a slick of black under it
	RF.gourd(k, Vector3(1.0, 4.19 + 0.002, -1.2), 0.12, rng, Vector3(0, 0, 1))
	var ir: SurfaceTool = k.st("iron")
	_lathe(k, ir, [[0.0, 0.0, Color(0.3, 0.15, 0.08)], [0.03, 0.0], [0.03, 0.01], [0.008, 0.02], [0.008, 0.07], [0.04, 0.12], [0.035, 0.12], [0.0, 0.08]], 8, Vector3(1.05, 4.19 + 0.041, -1.65), Basis(Vector3.BACK, PI * 0.5) * Basis(Vector3.UP, 0.0))
	_puddle(k, Vector3(0.95, 4.19 + 0.003, -1.65), 0.14, rng)


# The back windows boarded up: planks nailed across, each in its own layer off the wall so none clip.
static func _boarded(k, x: float, look: int, rng: RandomNumberGenerator) -> void:
	var st: SurfaceTool = k.st("own_oak_hell")
	var col := Color(0.32, 0.27, 0.22) if look == 0 else Color(0.38, 0.32, 0.27)
	var ir: SurfaceTool = k.st("iron")
	var planks := [[1.48, 0.06], [1.72, -0.05], [1.97, 0.08]]
	var layer := 0
	for p: Array in planks:
		var zc := ZB - 0.035 - 0.015 - layer * 0.03
		var bas := Basis(Vector3.BACK, float(p[1]))
		k.board(st, F(Vector3(x, float(p[0]), zc)), Vector3(0.98, 0.17, 0.024), col.darkened(rng.randf_range(0.0, 0.15)), bas, 0.004)
		for sx: float in [-1.0, 1.0]:
			var np := Vector3(x, float(p[0]), zc) + bas * Vector3(sx * 0.42, 0, 0) + Vector3(0, 0, -0.013)
			k.lathe(ir, [[0.0, 0.0, Color(0.28, 0.14, 0.07)], [0.008, 0.0], [0.008, 0.003], [0.0, 0.005]], 6, F(np), Callable(), _axis(Vector3.FORWARD))
		layer = 1 - layer
	# one long plank across the lot, nailed over them
	var zc2 := ZB - 0.035 - 0.015 - 2 * 0.03
	var bas2 := Basis(Vector3.BACK, 0.6 * (1.0 if x > 0.0 else -1.0))
	k.board(st, F(Vector3(x, 1.75, zc2)), Vector3(1.05, 0.14, 0.024), col.darkened(0.2), bas2, 0.004)


# A slick of black rot on the ground (or a table): a wobbly disc.
static func _puddle(k, c: Vector3, r: float, rng: RandomNumberGenerator) -> void:
	var st: SurfaceTool = k.st("own_slick")   # (matte: lying flat, any gloss is all sky)
	var n := 24
	var col := Color(0.24, 0.18, 0.04)
	var rim := []
	var ph := rng.randf() * TAU
	for i in n:
		var a := TAU * i / n
		rim.append(Vector3(cos(a), 0, sin(a)) * r * (0.78 + 0.16 * sin(a * 3.0 + ph) + 0.07 * sin(a * 7.0 + ph * 2.0)))
	k.grp(st)
	var up := Vector3.UP * 0.005   # (a fat edge: it stands up off the ground)
	for i in n:
		var p: Vector3 = rim[i]
		var q: Vector3 = rim[(i + 1) % n]
		_t3(st, c + up, c + up + p * 0.93, c + up + q * 0.93, Color(0.1, 0.07, 0.02), col.darkened(0.3), col.darkened(0.3), Vector3.UP)
		_t3(st, c + up + p * 0.93, c + p, c + q, col.darkened(0.3), col, col, Vector3.UP)
		_t3(st, c + up + p * 0.93, c + q, c + up + q * 0.93, col.darkened(0.3), col, col.darkened(0.3), Vector3.UP)


static func _ground_hell(k, look: int, rng: RandomNumberGenerator) -> void:
	# spilled rotten apples under the first trestle, some trodden flat, a slick of rot, flies, rats
	_puddle(k, Vector3(-1.95, 0.006, 3.4), 0.42, rng)
	for i in 5:
		var p := Vector3(-1.95 + rng.randf_range(-0.6, 0.6), 0.0, 3.85 + rng.randf_range(0.0, 0.45))
		var sq := 1.0 if i % 3 != 0 else 0.45
		RF.apple(k, p + Vector3.UP * (0.068 * 1.75 * sq * 0.5 + 0.004), 0.068, rng, Vector3(0, 0.9, 0.6), sq)
	_flies(k, Vector3(-1.95, 0.011, 3.5), Vector2(0.22, 0.16), 5, rng)
	_rat(k, Vector3(-1.35, 0, 4.25), Vector3(-1, 0, 0.4), look)
	_rat(k, Vector3(3.3, 0, 2.55), Vector3(0.3, 0, -1), look)
	# fallen shingles and rubble round the stall, broken crate boards
	var sh: SurfaceTool = k.st("paint")
	var shc := Color(0.2, 0.17, 0.14) if look == 0 else Color(0.32, 0.14, 0.1)
	for i in 6:
		var p := Vector3(5.45 + rng.randf_range(-0.12, 0.15), 0.012 + i * 0.002, -1.6 + rng.randf_range(-1.2, 1.4))
		_box(k, sh, p, Vector3(0.14, 0.012, 0.32), shc.darkened(rng.randf_range(0.0, 0.2)), Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.12, 0.12)), 0.002)
	var rub := Color(0.3, 0.27, 0.25) if look == 0 else Color(0.5, 0.22, 0.17)
	for i in 7:
		var a := rng.randf() * TAU
		var d := rng.randf_range(0.0, 0.3)
		var s := rng.randf_range(0.05, 0.11)
		k.blob(sh, F(Vector3(5.2 + cos(a) * d, s * 0.4, -3.2 + sin(a) * d * 0.6)), Vector3(s * 1.2, s * 0.7, s), rub.darkened(rng.randf_range(0.0, 0.3)), 4, 7, 0.25)
	var bc := Color(0.33, 0.25, 0.17)
	_box(k, sh, Vector3(4.3, 0.013, 2.75), Vector3(0.65, 0.022, 0.08), bc, Basis(Vector3.UP, 0.5), 0.003)
	_box(k, sh, Vector3(3.3, 0.013, 2.6), Vector3(0.45, 0.022, 0.08), bc.darkened(0.1), Basis(Vector3.UP, -0.9), 0.003)
	_box(k, sh, Vector3(4.33, 0.035, 2.72), Vector3(0.4, 0.022, 0.08), bc.darkened(0.2), Basis(Vector3.UP, -0.3) * Basis(Vector3.RIGHT, 0.1), 0.003)


static func _rat(k, at: Vector3, face: Vector3, look: int) -> void:
	var CH: GDScript = load("res://scripts/cloud_houses.gd")
	var st: SurfaceTool = k.st("paint")
	var col := Color(0.2, 0.17, 0.15)
	var f := face.normalized()
	var s := Vector3.UP.cross(f).normalized()
	var c := at + Vector3.UP * 0.045
	CH._ell(k, st, F(c), Basis(f, Vector3.UP, s), Vector3(0.085, 0.045, 0.045), col, 4, 8)
	var hd := c + f * 0.085 + Vector3.UP * 0.005
	CH._ell(k, st, F(hd), Basis(f, Vector3.UP, s), Vector3(0.045, 0.028, 0.028), col, 4, 8)
	for sg: float in [-1.0, 1.0]:
		k.blob(st, F(hd - f * 0.015 + s * sg * 0.022 + Vector3.UP * 0.025), Vector3(0.012, 0.014, 0.005), Color(0.45, 0.3, 0.3), 3, 5)
		k.blob(st, F(hd + f * 0.012 + s * sg * 0.017 + Vector3.UP * 0.01), Vector3.ONE * 0.005, Color(0.6, 0.05, 0.03), 2, 4)
	k.blob(st, F(hd + f * 0.045), Vector3.ONE * 0.007, Color(0.4, 0.25, 0.25), 2, 4)
	_tube(k, st, [c - f * 0.08, c - f * 0.15 - Vector3.UP * 0.035, c - f * 0.22 + s * 0.06 - Vector3.UP * 0.04, c - f * 0.27 + s * 0.12 - Vector3.UP * 0.04], 0.005, Color(0.42, 0.3, 0.28), 4)


# ================================================================ adjust: the base's own produce, the awning

static var _cache := {}
static func adjust(root: Node3D, hv: bool, look: int) -> void:
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		match String(mi.name):
			"Fruit":
				mi.mesh = null   # (its ordinary apples, carrots and cabbages: each market brings its own, build())
			"Canvas":
				if mi.mesh is ArrayMesh:
					mi.mesh = _canvas(mi.mesh, hv, look)


# The awning re-striped (each triangle by its stripe, from its middle's x): heaven sky blue and cream / white and gold,
# clean; hell oxblood and soot / ash and crimson, grimed in blotches and darker toward its edges.
static func _canvas(src: ArrayMesh, hv: bool, look: int) -> ArrayMesh:
	var key := "%d:%s:%d" % [src.get_instance_id(), hv, look]
	if _cache.has(key):
		return _cache[key]
	var pair: Array
	if hv:
		pair = [[Color(0.5, 0.68, 0.88), Color(0.98, 0.95, 0.86)], [Color(0.98, 0.97, 0.94), Color(0.93, 0.75, 0.36)]][look]
	else:
		pair = [[Color(0.36, 0.07, 0.05), Color(0.38, 0.34, 0.29)], [Color(0.44, 0.41, 0.39), Color(0.45, 0.1, 0.07)]][look]
	var out := ArrayMesh.new()
	var w := 6.1 / 12.0
	for si in src.get_surface_count():
		var arrays := src.surface_get_arrays(si)
		var vs: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var ix := PackedInt32Array()
		if arrays[Mesh.ARRAY_INDEX] != null and (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() > 0:
			ix = arrays[Mesh.ARRAY_INDEX]
		else:
			for i in vs.size():
				ix.append(i)
		var nv := vs.size()
		# de-index every per-vertex array so each triangle can take its own stripe's colour
		var na := []
		na.resize(Mesh.ARRAY_MAX)
		for slot in Mesh.ARRAY_MAX:
			if slot == Mesh.ARRAY_INDEX:
				continue
			var a = arrays[slot]
			if a == null:
				continue
			var sz: int = a.size()
			if sz == 0 or sz % nv != 0:
				continue
			var stride: int = sz / nv
			var b = a.duplicate()
			b.resize(ix.size() * stride)
			for t in ix.size():
				for e in stride:
					b[t * stride + e] = a[ix[t] * stride + e]
			na[slot] = b
		var cols := PackedColorArray()
		cols.resize(ix.size())
		var old := PackedColorArray()
		if arrays[Mesh.ARRAY_COLOR] != null:
			old = arrays[Mesh.ARRAY_COLOR]
		for t in range(0, ix.size(), 3):
			var c := (vs[ix[t]] + vs[ix[t + 1]] + vs[ix[t + 2]]) / 3.0
			var stripe := clampi(int(floor((c.x + 3.05) / w)), 0, 11)
			var col: Color = pair[stripe % 2]
			if c.z > 2.215:
				col = col.darkened(0.06)   # (the valance)
			for e in 3:
				var p := vs[ix[t + e]]
				var cc := col
				if not hv:
					var g := _hn(floor(p.x * 3.0), floor(p.z * 3.0), 0.0) * 0.35 + smoothstep(1.6, 2.25, p.z) * 0.25
					cc = cc.lerp(Color(0.08, 0.06, 0.05), g)
				if old.size() == nv:
					cc.a = old[ix[t + e]].a
				cols[t + e] = cc
		na[Mesh.ARRAY_COLOR] = cols
		var fmt := src.surface_get_format(si)
		var flags := 0
		for ch in 4:
			var sh := Mesh.ARRAY_FORMAT_CUSTOM_BASE + ch * Mesh.ARRAY_FORMAT_CUSTOM_BITS
			flags |= ((fmt >> sh) & Mesh.ARRAY_FORMAT_CUSTOM_MASK) << sh
		out.add_surface_from_arrays(src.surface_get_primitive_type(si), na, [], {}, flags)
		out.surface_set_material(si, src.surface_get_material(si))
		out.surface_set_name(si, src.surface_get_name(si))
	_cache[key] = out
	return out
