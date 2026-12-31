# The graveyard's stone and iron structures, rebuilt by hand (Dec 9 night, Ted: "finish up the remaining props and
# structures"): the arch and the arch with a gate, the crypt, the fences (whole, broken, gate), the fence pillars
# (whole and broken), the iron railings (whole and broken), the tall pillar and the plaques (with and without candles).
#
# This is the second try. The first (refined_graveyard.gd, SHELVED) lost to KayKit side by side (Sara, Nov 28):
# lumpy, blotchy, tiny reliefs. So every piece keeps the KayKit model's shapes, proportions, openings and bold read
# (a square pier with a lozenge panel and a pyramid cap; a voussoir arch with a keystone; spear-topped railings;
# a pedimented crypt with a red tiled roof) and is built crisp, with real masonry and real ironwork:
#   * stone is the gravestones' own (flora_graves.gd: its material, `_slab`, `_border`, `_skull_relief`): weathered
#     limestone grain, rain streaks, lichen, moss on what faces up and creeping up from the ground, chipped arrises.
#     Mouldings are swept profiles round a square (`_moulded`): plinth, roll and hollow, die, weathered set-offs,
#     ovolo caps; panels are raised beads on the faces; blocks are laid in courses with real joints.
#   * iron is the Demon Den's forged iron (DemonDen.part_material("iron"): hammer marks, rust in the hollows):
#     square bars run through flat rails, cast spearheads on collars, dog bars, C-scrolls in a gate's top band,
#     strap hinges, a box lock, a drop bolt; leaded into the stone where they meet it.
#   * candles are the chapel's wax and flames (ChapelDress.material), sized up for big pillar candles.
# Same catalog sizes and footprints, and the same gaps: bars stand where KayKit's stood, broken pieces are open where
# KayKit's were open, gates shut the way. `live` is the switch (false = the KayKit models again).
extends RefCounted

const FG = preload("res://scripts/flora_graves.gd")
const Flora = preload("res://scripts/flora.gd")
const K = preload("res://scripts/demon_den.gd")
const CD = preload("res://scripts/chapel_dress.gd")
const Graphics = preload("res://scripts/graphics.gd")

static var live := true

const BUILDERS := {
	"halloween/fence_pillar": "_fence_pillar",
	"halloween/fence_pillar_broken": "_fence_pillar_broken",
	"halloween/pillar": "_pillar",
	"halloween/fence": "_fence",
	"halloween/fence_broken": "_fence_broken",
	"halloween/fence_gate": "_fence_gate",
	"halloween/fence_seperate": "_railing",
	"halloween/fence_seperate_broken": "_railing_broken",
	"halloween/arch": "_arch",
	"halloween/arch_gate": "_arch",
	"halloween/plaque": "_plaque",
	"halloween/plaque_candles": "_plaque",
	"halloween/crypt": "_crypt",
}

const STONE := FG.STONE
const STONE_DARK := FG.STONE_DARK
const IRON := Color(0.11, 0.105, 0.115, 1.0)   # (alpha 1: under 1 the Den's iron glows hot)
const TILE := Color(0.62, 0.33, 0.2)            # weathered terracotta
const TILE_DARK := Color(0.5, 0.26, 0.16)

static var _made := {}


# ---------------------------------------------------------------- the model's meshes

# Builds (once) and adds the model's parts: "Stone" (flora_graves' stone shader), "Rubble" (stone too, no collision),
# "Iron" (the Den's forged iron), "Wax" and "Flame" (the chapel's). build(b, rb, k, c, spots): b the stone Bag, rb the
# rubble Bag, k iron buckets, c candle buckets, spots the flames' places (meta "flame_spots").
static func _add(root: Node3D, id: String, build: Callable) -> void:
	var low := Graphics.quality <= 0
	var key := "%s_%d" % [id, int(low)]
	if not _made.has(key):
		var b := Flora.Bag.new()
		var rb := Flora.Bag.new()
		var k := {}
		var c := {}
		var spots := []
		build.call(b, rb, k, c, spots)
		for i in rb.v.size():   # (rubble lies on the ground, never under it: the model stands on its lowest point)
			rb.v[i].y = maxf(rb.v[i].y, 0.0)
		var parts := []
		if b.ix.size() > 0:
			parts.append(["Stone", b.mesh(), FG.material(), true, false])
		if rb.ix.size() > 0:
			parts.append(["Rubble", rb.mesh(), FG.material(), false, false])
		if k.has("iron"):
			parts.append(["Iron", _commit(k["iron"]), K.part_material("iron", low), true, false])
		if c.has("wax"):
			parts.append(["Wax", _commit(c["wax"]), CD.material("wax", low), true, true])
		if c.has("iron"):
			parts.append(["Wick", _commit(c["iron"]), CD.material("iron", low), false, true])
		if c.has("flame"):
			parts.append(["Flame", _commit(c["flame"]), CD.material("flame", low), false, true])
		_made[key] = [parts, spots]
	var made: Array = _made[key]
	for p: Array in made[0]:
		var mi := MeshInstance3D.new()
		mi.name = p[0]
		mi.mesh = p[1]
		mi.material_override = p[2]
		if not p[3]:
			mi.set_meta("no_collide", true)
		if p[4]:   # (wax and flames: no grime over the glow, and a chosen Colour leaves them alone)
			mi.set_meta("no_grime", true)
			mi.set_meta("extra", true)
		if p[0] == "Flame" or p[0] == "Wick":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	if not (made[1] as Array).is_empty():
		root.set_meta("flame_spots", (made[1] as Array).duplicate())


static func _commit(st: SurfaceTool) -> ArrayMesh:
	st.generate_normals()
	st.index()
	var mesh := ArrayMesh.new()
	st.commit(mesh)
	return mesh


static func _rng(id: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash(id + "#gy_stone")
	return r


# ---------------------------------------------------------------- stone

# A swept moulding round a rectangle: `prof` = [[out, y, hard, alpha]...] from the foot up, `out` how far the surface
# stands outside the rectangle (hx, hz half sizes) round `c`. `hard` starts a crisp edge (else the normal is shared with
# the next band, so a roll or a hollow shades round). Mitred corners. `top` closes the last ring; `xsides` false
# leaves the two ends (x) open (they are buried in a pier). Normals explicit; turned by bas.
static func _moulded(b: Flora.Bag, c: Vector3, hx: float, hz: float, prof: Array, col: Color, top := true, xsides := true, bas := Basis(), square := false) -> void:
	b.sway0 = FG.M_STONE
	var n := prof.size()
	var segn := []   # each band's own (out, up) normal
	for i in n - 1:
		var p0: Array = prof[i]
		var p1: Array = prof[i + 1]
		segn.append(Vector2(float(p1[1]) - float(p0[1]), -(float(p1[0]) - float(p0[0]))).normalized())
	var sides := [[Vector3(0, 0, 1), Vector3(1, 0, 0), hz, hx], [Vector3(0, 0, -1), Vector3(-1, 0, 0), hz, hx],
			[Vector3(1, 0, 0), Vector3(0, 0, -1), hx, hz], [Vector3(-1, 0, 0), Vector3(0, 0, 1), hx, hz]]
	for si in 4:
		if si >= 2 and not xsides:
			continue
		var d: Vector3 = sides[si][0]
		var t: Vector3 = sides[si][1]
		var far: float = sides[si][2]
		var along: float = sides[si][3]
		for i in n - 1:
			var p0: Array = prof[i]
			var p1: Array = prof[i + 1]
			var o0: float = p0[0]
			var o1: float = p1[0]
			var y0: float = p0[1]
			var y1: float = p1[1]
			if absf(y1 - y0) < 1e-6 and absf(o1 - o0) < 1e-6:
				continue
			var na: Vector2 = segn[i]
			var nb: Vector2 = segn[i]
			if i > 0 and not (p0.size() > 2 and p0[2]):
				na = (segn[i - 1] + segn[i]).normalized()
			if i < n - 2 and not (p1.size() > 2 and p1[2]):
				nb = (segn[i] + segn[i + 1]).normalized()
			var c0 := col
			var c1 := col
			c0.a = float(p0[3]) if p0.size() > 3 else 1.0
			c1.a = float(p1[3]) if p1.size() > 3 else 1.0
			# (square: the ends stop flat at hx, no mitre: a broken wall's end is drawn on its own)
			var e0 := 0.0 if square else o0
			var e1 := 0.0 if square else o1
			var a0 := c + bas * (d * (far + o0) - t * (along + e0) + Vector3(0, y0, 0))
			var a1 := c + bas * (d * (far + o0) + t * (along + e0) + Vector3(0, y0, 0))
			var b0 := c + bas * (d * (far + o1) - t * (along + e1) + Vector3(0, y1, 0))
			var b1 := c + bas * (d * (far + o1) + t * (along + e1) + Vector3(0, y1, 0))
			var nA := (bas * (d * na.x + Vector3(0, na.y, 0))).normalized()
			var nB := (bas * (d * nb.x + Vector3(0, nb.y, 0))).normalized()
			var i0 := b.put(a0, nA, c0, Vector2.ZERO)
			var i1 := b.put(a1, nA, c0, Vector2.ZERO)
			var i2 := b.put(b1, nB, c1, Vector2.ZERO)
			var i3 := b.put(b0, nB, c1, Vector2.ZERO)
			if a0.distance_to(a1) > 1e-5:
				b.tri(i0, i1, i2)
			if b0.distance_to(b1) > 1e-5:
				b.tri(i0, i2, i3)
	if top:
		var pl: Array = prof[n - 1]
		var o: float = pl[0]
		var y: float = pl[1]
		if hx + o > 1e-4 and hz + o > 1e-4:
			var up := (bas * Vector3.UP).normalized()
			var cc := col
			cc.a = float(pl[3]) if pl.size() > 3 else 1.0
			var ox := 0.0 if square else o
			var q := [b.put(c + bas * Vector3(-hx - ox, y, -hz - o), up, cc, Vector2.ZERO), b.put(c + bas * Vector3(hx + ox, y, -hz - o), up, cc, Vector2.ZERO),
					b.put(c + bas * Vector3(hx + ox, y, hz + o), up, cc, Vector2.ZERO), b.put(c + bas * Vector3(-hx - ox, y, hz + o), up, cc, Vector2.ZERO)]
			b.tri(q[0], q[1], q[2])
			b.tri(q[0], q[2], q[3])


# The pier the KayKit pieces share (pillar, fence pillars, the fences' and arches' posts, the crypt's corners), at
# any size: half width W, profile unit u (the fence pier: W 0.1875, u 0.375), its foot at `at`, its top at at.y + h.
# A plinth with a weathered top, a hollow and a roll, a die, a set-off to the shaft (0.8 W), an ovolo under the cap.
# top: "pyramid" (cap block, then a pyramid to h with a small knob), "flat" (the cap is the top), "break" (snapped:
# the shaft stops at brk and a fracture stands on it, up to h).
static func _pier(b: Flora.Bag, at: Vector3, W: float, u: float, h: float, top := "pyramid", rng: RandomNumberGenerator = null, brk := 0.0, faces := [Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT], col := STONE) -> void:
	var S := W - 0.1 * u   # the shaft's half width
	var ycap1 := h - (0.4 * u if top == "pyramid" else 0.0)
	var ycap0 := ycap1 - 0.4 * u
	var prof := [[W, 0.0, true], [W, 0.355 * u, true], [W - 0.03 * u, 0.385 * u, true], [W - 0.07 * u, 0.395 * u, true],
			[W - 0.07 * u, 0.405 * u, true], [W - 0.09 * u, 0.43 * u, false, 0.8], [W - 0.1 * u, 0.46 * u, false, 0.7],
			[W - 0.075 * u, 0.5 * u, false], [W - 0.065 * u, 0.53 * u, false], [W - 0.08 * u, 0.565 * u, false, 0.8],
			[W - 0.11 * u, 0.59 * u, true, 0.7], [W - 0.11 * u, 0.6 * u, true, 0.75], [W - 0.012 * u, 0.6 * u, true],
			[W, 0.612 * u, true], [W, 0.988 * u, true], [W - 0.012 * u, u, true], [S, 1.06 * u, true]]
	var shaft_top := ycap0 - 0.07 * u
	if top == "break":
		prof.append([S, brk, true])
	else:
		prof.append_array([[S, shaft_top, true, 0.85], [S + 0.012 * u, shaft_top + 0.015 * u, false], [S + 0.04 * u, ycap0 - 0.03 * u, false],
				[S + 0.075 * u, ycap0 - 0.008 * u, true], [W - 0.012 * u, ycap0, true], [W, ycap0 + 0.012 * u, true],
				[W, ycap1 - 0.012 * u, true], [W - 0.012 * u, ycap1, true]])
		if top == "pyramid":
			prof.append_array([[W - 0.05 * u, ycap1, true], [W - 0.05 * u, ycap1 + 0.035 * u, true], [0.07 * u, h - 0.1 * u, true],
					[0.085 * u, h - 0.075 * u, false], [0.08 * u, h - 0.045 * u, false], [0.05 * u, h - 0.012 * u, false], [0.0, h, false]])
	_moulded(b, at, 0.0, 0.0, prof, col, top != "break")
	if top == "break":
		_fracture(b, at + Vector3(0, brk, 0), S, S, h - brk, rng, col)
	# a lozenge panel in a raised bead on the shaft's faces (KayKit's sunk lozenge); snapped, it stops at the break
	var y0 := at.y + 1.06 * u + 0.09 * u
	var y1 := at.y + shaft_top - 0.09 * u
	var lw := S * 0.5
	var lh := minf(lw * 2.0, (y1 - y0) * 0.3)
	for d: Vector3 in faces:
		var t := Vector3.UP.cross(d)
		var xf := Transform3D(Basis(t, Vector3.UP, d), Vector3(at.x, 0, at.z) + d * S)
		var path := [Vector2(0, y0), Vector2(lw, y0 + lh), Vector2(lw, y1 - lh), Vector2(0, y1), Vector2(-lw, y1 - lh), Vector2(-lw, y0 + lh)]
		var open := false
		if top == "break":
			var cut := at.y + brk - 0.04 * u
			if cut < y0 + lh * 1.3:
				continue
			if cut < y1:
				open = true
				var hi := minf(cut, y1 - lh)
				path = [Vector2(-lw, hi), Vector2(-lw, y0 + lh), Vector2(0, y0), Vector2(lw, y0 + lh), Vector2(lw, hi)]
				if cut > y1 - lh:
					var xc := lw * (y1 - cut) / lh
					path = [Vector2(-xc, cut)] + path + [Vector2(xc, cut)]
		FG._border(b, path, 0.13 * u, -0.002, 0.045 * u, col.lightened(0.02), xf, open)


# A fracture: a rough heightfield over a hx x hz rectangle at `c` (its foot), rising up to `rise` above it, with sides
# down to c.y. Flat-faced, jagged, higher at one corner (the way a shaft snaps).
static func _fracture(b: Flora.Bag, c: Vector3, hx: float, hz: float, rise: float, rng: RandomNumberGenerator, col: Color) -> void:
	b.sway0 = FG.M_STONE
	var n := 4
	var tilt := Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
	var hts := []
	for i in n + 1:
		for j in n + 1:
			var p := Vector2(lerpf(-hx, hx, float(i) / n), lerpf(-hz, hz, float(j) / n))
			var s := (p.dot(tilt) / maxf(hx, hz) + 1.0) * 0.5   # 0..1 across the slope
			var edge := i == 0 or j == 0 or i == n or j == n
			var y := rise * (0.25 + 0.6 * s * s) + rng.randf_range(-0.12, 0.12) * rise * (0.6 if edge else 1.0)
			hts.append(clampf(y, rise * 0.08, rise))
	var pt := func(i: int, j: int) -> Vector3:
		return c + Vector3(lerpf(-hx, hx, float(i) / n), float(hts[i * (n + 1) + j]), lerpf(-hz, hz, float(j) / n))
	var dark := col.darkened(0.04)
	dark.a = 0.9
	for i in n:
		for j in n:
			var q00: Vector3 = pt.call(i, j)
			var q10: Vector3 = pt.call(i + 1, j)
			var q11: Vector3 = pt.call(i + 1, j + 1)
			var q01: Vector3 = pt.call(i, j + 1)
			for tr: Array in [[q00, q01, q11], [q00, q11, q10]]:
				var nn: Vector3 = ((tr[1] - tr[0]) as Vector3).cross(tr[2] - tr[0]).normalized()
				if nn.y < 0.0:
					nn = -nn
				b.tri(b.put(tr[0], nn, dark, Vector2.ZERO), b.put(tr[1], nn, dark, Vector2.ZERO), b.put(tr[2], nn, dark, Vector2.ZERO))
	# the sides, from the shaft's top up to the broken edge
	var ring := []
	for i in n:
		ring.append([i, 0])
	for j in n:
		ring.append([n, j])
	for i in range(n, 0, -1):
		ring.append([i, n])
	for j in range(n, 0, -1):
		ring.append([0, j])
	for k in ring.size():
		var e0: Array = ring[k]
		var e1: Array = ring[(k + 1) % ring.size()]
		var t0: Vector3 = pt.call(e0[0], e0[1])
		var t1: Vector3 = pt.call(e1[0], e1[1])
		var f0 := Vector3(t0.x, c.y, t0.z)
		var f1 := Vector3(t1.x, c.y, t1.z)
		var out := Vector3(t0.x + t1.x - 2.0 * c.x, 0, t0.z + t1.z - 2.0 * c.z)
		out = Vector3(signf(out.x) if absf(out.x) > absf(out.z) else 0.0, 0, signf(out.z) if absf(out.z) >= absf(out.x) else 0.0)
		var i0 := b.put(f0, out, col, Vector2.ZERO)
		var i1 := b.put(f1, out, col, Vector2.ZERO)
		var i2 := b.put(t1, out, col, Vector2.ZERO)
		var i3 := b.put(t0, out, col, Vector2.ZERO)
		b.tri(i0, i1, i2)
		b.tri(i0, i2, i3)


# A rough stone lump (rubble, a fallen chip): an irregular outline extruded and bevelled, tumbled.
static func _lump(b: Flora.Bag, at: Vector3, s: float, rng: RandomNumberGenerator, col: Color) -> void:
	var pts := []
	var m := 6 + rng.randi() % 3
	for k in m:
		var a := TAU * k / m + rng.randf_range(-0.2, 0.2)
		pts.append(Vector2(cos(a), sin(a) * rng.randf_range(0.6, 0.9)) * s * rng.randf_range(0.7, 1.1))
	var th := s * rng.randf_range(0.5, 0.8)
	var bas := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, -PI * 0.5 + rng.randf_range(-0.35, 0.35))
	FG._slab(b, pts, -th * 0.5, th * 0.5, th * 0.18, col.darkened(rng.randf_range(0.0, 0.1)), Transform3D(bas, at + Vector3(0, th * 0.32, 0)))


# The low wall a fence's railing stands in: a base course, the wall, a weathered coping (top at 0.375). From x0 to x1;
# a broken end gets a ragged face and a coping knocked back.
const WALL_PROF := [[0.16, 0.0, true], [0.16, 0.135, true], [0.145, 0.15, true], [0.125, 0.152, true, 0.85], [0.125, 0.292, true, 0.8],
		[0.15, 0.296, true], [0.15, 0.33, true], [0.138, 0.336, true], [0.06, 0.366, true], [0.03, 0.375, true]]


const IN := 0.076   # (deeper than a ragged wall end is ever pushed in: 0.035 + 0.04)


static func _wall(b: Flora.Bag, x0: float, x1: float, rng: RandomNumberGenerator, broken0 := false, broken1 := false) -> void:
	# (a broken end's flat-ended sides stop at the ragged face's deepest point, IN: the face only ever stands out from them)
	var xa := x0 + (IN if broken0 else 0.0)
	var xb := x1 - (IN if broken1 else 0.0)
	var c := Vector3((xa + xb) * 0.5, 0, 0)
	_moulded(b, c, (xb - xa) * 0.5, 0.0, WALL_PROF, STONE_DARK.lightened(0.05), true, false, Basis(), broken0 or broken1)
	for e in 2:
		if not (broken0 if e == 0 else broken1):
			continue
		# the ragged end: the wall's section, pushed in and out
		var x := x0 if e == 0 else x1
		var sg := -1.0 if e == 0 else 1.0
		var sec := []
		for p: Array in WALL_PROF:
			sec.append(Vector2(float(p[0]), float(p[1])))
		var poly := []
		for p: Vector2 in sec:
			poly.append(p)
		for i in range(sec.size() - 1, -1, -1):
			poly.append(Vector2(-(sec[i] as Vector2).x, (sec[i] as Vector2).y))
		var tris := Geometry2D.triangulate_polygon(PackedVector2Array(poly))
		var ids := []
		var jags := []
		var dark := STONE_DARK.darkened(0.03)
		dark.a = 0.9
		for p: Vector2 in poly:
			var jag := rng.randf_range(-0.035, 0.035) + (0.04 if p.y > 0.3 else 0.0) * -1.0
			jags.append(jag)
			ids.append(b.put(Vector3(x + sg * jag, p.y, p.x), Vector3(sg, 0, 0), dark, Vector2.ZERO))
		for t in range(0, tris.size(), 3):
			b.tri(ids[tris[t]], ids[tris[t + 1]], ids[tris[t + 2]])
		# the ragged face joined to the wall's flat-ended sides all round (Dec 14: pushed in and out from where the sides
		# stopped, it left slits you saw the wall's inside through)
		var xi := x - sg * IN
		for i in poly.size():
			var j := (i + 1) % poly.size()
			var pa: Vector2 = poly[i]
			var pb: Vector2 = poly[j]
			var ed: Vector2 = pb - pa
			if ed.length() < 0.0001:
				continue
			var n2 := Vector2(ed.y, -ed.x).normalized()   # (the section runs anticlockwise: this is outward)
			var n3 := Vector3(0, n2.y, n2.x)
			var qa := b.put(Vector3(xi, pa.y, pa.x), n3, dark, Vector2.ZERO)
			var qb := b.put(Vector3(xi, pb.y, pb.x), n3, dark, Vector2.ZERO)
			var qc := b.put(Vector3(x + sg * float(jags[j]), pb.y, pb.x), n3, dark, Vector2.ZERO)
			var qd := b.put(Vector3(x + sg * float(jags[i]), pa.y, pa.x), n3, dark, Vector2.ZERO)
			b.tri(qa, qb, qc)
			b.tri(qa, qc, qd)


# ---------------------------------------------------------------- iron

static func _iron(k: Dictionary) -> SurfaceTool:
	return K._st(k, "iron")


# A square bar s thick from a to c (its faces square to `side`).
static func _rod(st: SurfaceTool, a: Vector3, c: Vector3, s: float, side := Vector3.BACK) -> void:
	var y := (c - a).normalized()
	var z := (side - y * side.dot(y)).normalized()
	var x := y.cross(z)
	K._block(st, a, Vector2(s, s) * 0.5, c, Vector2(s, s) * 0.5, IRON, Basis(x, y, z))


# A flat bar from a to c, w tall (in the fence's plane) and t thick.
static func _flat(st: SurfaceTool, a: Vector3, c: Vector3, w: float, t: float) -> void:
	var y := (c - a).normalized()
	var z := Vector3.BACK
	var x := y.cross(z).normalized()
	K._block(st, a, Vector2(w, t) * 0.5, c, Vector2(w, t) * 0.5, IRON, Basis(x, y, z))


# A cast spearhead on a collar, on top of a bar at `p`, pointing along `up` (the bar's s thick); its tip at p + up * len.
static func _spear(st: SurfaceTool, p: Vector3, up: Vector3, s: float, len := 0.15) -> void:
	up = up.normalized()
	var x := up.cross(Vector3.BACK).normalized() * -1.0
	var z := x.cross(up).normalized()
	K._block(st, p - up * 0.004, Vector2(s * 0.85, s * 0.85), p + up * 0.022, Vector2(s * 0.85, s * 0.85), IRON, Basis(x, up, z))
	K._block(st, p + up * 0.022, Vector2(s * 0.85, s * 0.85), p + up * 0.032, Vector2(s * 0.6, s * 0.6), IRON, Basis(x, up, z))
	var mid := p + up * (0.032 + len * 0.32)
	var ax := x * s * 1.05
	var az := z * s * 0.42
	K._point(st, mid, ax, az, p + up * 0.03, IRON, 4)
	K._point(st, mid, ax, az, p + up * len, IRON, 4)


# A C-scroll of square bar: a spiral round `c` in the fence's plane, from radius r at angle a0, `turns` round (sign = way).
static func _scroll(st: SurfaceTool, c: Vector3, r: float, a0: float, turns: float, s := 0.012) -> void:
	var pts := []
	var radii := []
	var n := 13
	for i in n:
		var t := float(i) / (n - 1)
		var a := a0 + turns * TAU * t
		var rr := r * (1.0 - 0.62 * t)
		pts.append(c + Vector3(cos(a), sin(a), 0) * rr)
		radii.append(s * (0.72 if i < n - 1 else 0.95))
	K._sweep(st, pts, radii, 4, IRON, {"hard": true, "side": Vector3.BACK})


# A railing panel's bars: at each x in `xs`, a bar from y0 to its top (`tops`, or `top`) with a spearhead.
static func _bars(st: SurfaceTool, xs: Array, y0: float, top: float, s: float, tops := []) -> void:
	for i in xs.size():
		var x: float = xs[i]
		var t: float = tops[i] if tops.size() > i else top
		_rod(st, Vector3(x, y0, 0), Vector3(x, t - 0.15, 0), s)
		_spear(st, Vector3(x, t - 0.15, 0), Vector3.UP, s)


# Dog bars: a short bar between each two main bars, from y0 to the rail at y1, with a little point at its top.
static func _dog_bars(st: SurfaceTool, xs: Array, y0: float, y1: float, s: float) -> void:
	for x: float in xs:
		_rod(st, Vector3(x, y0, 0), Vector3(x, y1, 0), s)


# ---------------------------------------------------------------- the pieces

const FENCE_W := 0.1875   # a fence pier's half width (and profile unit 0.375)
const FENCE_H := 1.65
const BAR := 0.044   # (bold: KayKit's bars are 11 cm; a true 3 cm bar vanishes at 10 m)


static func _fence_pillar(root: Node3D, id: String) -> void:
	_add(root, id, func(b: Flora.Bag, _rb, _k, _c, _sp) -> void:
		_pier(b, Vector3.ZERO, FENCE_W, 0.375, FENCE_H))


static func _fence_pillar_broken(root: Node3D, id: String) -> void:
	_add(root, id, func(b: Flora.Bag, _rb, _k, _c, _sp) -> void:
		var rng := _rng(id)
		_pier(b, Vector3.ZERO, FENCE_W, 0.375, 1.127, "break", rng, 0.86))


static func _pillar(root: Node3D, id: String) -> void:
	_add(root, id, func(b: Flora.Bag, _rb, _k, _c, _sp) -> void:
		_pier(b, Vector3.ZERO, 0.375, 0.75, 3.3)
		# a cross in the middle of the front and back panels
		for d: Vector3 in [Vector3.BACK, Vector3.FORWARD]:
			var xf := Transform3D(Basis(Vector3.UP.cross(d), Vector3.UP, d), d * 0.3)
			FG._cross_relief(b, 0.0, 1.78, 0.0, 0.42, STONE.lightened(0.04), xf))


# The fence's railing between the piers: bars standing in the coping, two flat rails, dog bars between.
const FENCE_XS := [-0.9375, -0.5625, -0.1875, 0.1875, 0.5625, 0.9375]


static func _fence_rails(st: SurfaceTool, x0: float, x1: float, y: float) -> void:
	_flat(st, Vector3(x0, y, 0), Vector3(x1, y, 0), 0.056, 0.02)


static func _fence(root: Node3D, id: String) -> void:
	_add(root, id, func(b: Flora.Bag, _rb, k: Dictionary, _c, _sp) -> void:
		var rng := _rng(id)
		for sx: float in [-1.0, 1.0]:
			_pier(b, Vector3(sx * 1.3125, 0, 0), FENCE_W, 0.375, FENCE_H)
		_wall(b, -1.2, 1.2, rng)
		var st := _iron(k)
		_bars(st, FENCE_XS, 0.36, 1.5, BAR)
		for x: float in [-1.125, -0.75, -0.375, 0.0, 0.375, 0.75, 1.125]:   # dog bars between, up to the lower rail
			_rod(st, Vector3(x, 0.36, 0), Vector3(x, 0.675, 0), BAR * 0.75)
			_spear(st, Vector3(x, 0.675, 0), Vector3.UP, BAR * 0.6, 0.09)
		for y: float in [0.675, 1.05]:
			_fence_rails(st, -1.2, 1.2, y))


static func _fence_broken(root: Node3D, id: String) -> void:
	_add(root, id, func(b: Flora.Bag, rb: Flora.Bag, k: Dictionary, _c, _sp) -> void:
		var rng := _rng(id)
		for sx: float in [-1.0, 1.0]:
			_pier(b, Vector3(sx * 1.3125, 0, 0), FENCE_W, 0.375, FENCE_H)
		# the wall broken through in the middle (as KayKit's: open from -0.38 to 0.45)
		_wall(b, -1.2, -0.42, rng, false, true)
		_wall(b, 0.47, 1.2, rng, true, false)
		# its stones lying in the gap and round it (no collision: they must not snag anyone walking through)
		for i in 7:
			var x := lerpf(-0.36, 0.42, rng.randf())
			_lump(rb, Vector3(x, 0, rng.randf_range(-0.09, 0.09)), rng.randf_range(0.04, 0.08), rng, STONE_DARK.lightened(0.05))
		var st := _iron(k)
		# left bay: a bar still standing, one pulled over, the top rail sagging into the gap
		_bars(st, [-0.9375], 0.36, 1.5, BAR)
		var lean_a := Vector3(-0.72, 0.36, 0)
		var lean_b := Vector3(-1.0, 1.32, 0.03)
		_rod(st, lean_a, lean_b, BAR)
		_spear(st, lean_b, lean_b - lean_a, BAR)
		_flat(st, Vector3(-1.2, 1.05, 0), Vector3(-0.62, 1.02, 0), 0.056, 0.02)
		_flat(st, Vector3(-0.62, 1.02, 0), Vector3(-0.17, 0.92, 0.04), 0.056, 0.02)
		_flat(st, Vector3(-1.2, 0.675, 0), Vector3(-0.78, 0.66, 0), 0.056, 0.02)
		for x: float in [-1.125, -0.75]:
			_rod(st, Vector3(x, 0.36, 0), Vector3(x, 0.66, 0), BAR * 0.75)
		_spear(st, Vector3(-1.125, 0.66, 0), Vector3.UP, BAR * 0.6, 0.09)
		# in the gap: a bar knocked out, standing on the ground and leaning on the wall end; a bent stub
		var ga := Vector3(-0.3, 0.0, 0.06)
		var gb := Vector3(-0.5, 1.32, -0.02)
		_rod(st, ga, gb, BAR)
		_spear(st, gb, gb - ga, BAR)
		K._sweep(st, [Vector3(0.31, 0.0, 0.0), Vector3(0.33, 0.35, 0.0), Vector3(0.38, 0.6, 0.02), Vector3(0.47, 0.77, 0.05)], [BAR * 0.5, BAR * 0.5, BAR * 0.5, BAR * 0.45], 4, IRON, {"hard": true, "side": Vector3.BACK})
		# the lower rail fallen across the rubble
		_flat(st, Vector3(-0.72, 0.1, 0.12), Vector3(0.74, 0.27, -0.08), 0.056, 0.02)
		# right bay: one bar bowed outward, one straight, the top rail and a stub of the lower one
		var pts := []
		var rr := []
		for i in 6:
			var t := float(i) / 5.0
			pts.append(Vector3(0.55 + 0.2 * t * t, 0.36 + (1.33 - 0.36) * t, 0.06 * sin(PI * t)))
			rr.append(BAR * 0.5)
		K._sweep(st, pts, rr, 4, IRON, {"hard": true, "side": Vector3.BACK})
		_spear(st, pts[5], (pts[5] as Vector3) - (pts[4] as Vector3), BAR)
		_bars(st, [0.9375], 0.36, 1.5, BAR)
		_flat(st, Vector3(0.41, 1.05, 0), Vector3(1.2, 1.05, 0), 0.056, 0.02)
		_flat(st, Vector3(0.82, 0.675, 0), Vector3(1.2, 0.675, 0), 0.056, 0.02)
		_rod(st, Vector3(1.125, 0.36, 0), Vector3(1.125, 0.675, 0), BAR * 0.75)
		_spear(st, Vector3(1.125, 0.675, 0), Vector3.UP, BAR * 0.6, 0.09)
		_rod(st, Vector3(0.75, 0.36, 0), Vector3(0.75, 0.6, 0.01), BAR * 0.75))


# The double gate of the fence and the arch (KayKit put the same bars in both): two leaves meeting in the middle, bars
# where KayKit's were, an arched top rail, C-scrolls in the band under it, dog bars at the foot, strap hinges into the
# posts, a box lock and a drop bolt. Shut: it closes the way, as before.
static func _gate_top(x: float) -> float:   # the spear tips' curve (KayKit's: 2.25 in the middle to 1.875 at the ends)
	return 2.25 - 0.375 * pow(absf(x) / 1.0125, 2.0)


static func _gate_rail(x: float) -> float:   # the arched top rail
	return 1.5 + 0.26 * (1.0 - pow(absf(x) / 1.04, 2.0))


static func _gate(st: SurfaceTool) -> void:
	var s := 0.042
	for sx: float in [-1.0, 1.0]:
		# stiles: the hinge stile by the post, the meeting stile in the middle
		var hx := sx * 1.03
		var mx := sx * 0.024
		_rod(st, Vector3(hx, 0.03, 0), Vector3(hx, _gate_top(1.0125) - 0.15, 0), 0.046)
		_spear(st, Vector3(hx, _gate_top(1.0125) - 0.15, 0), Vector3.UP, 0.046, 0.16)
		_rod(st, Vector3(mx, 0.03, 0), Vector3(mx, _gate_rail(0.0) + 0.03, 0), 0.04)
		K._blob(st, Vector3(mx, _gate_rail(0.0) + 0.055, 0), Vector3(0.026, 0.03, 0.026), IRON, {"lat": 5, "lon": 8})
		# the bars, with their spearheads
		var xs := [sx * 0.1125, sx * 0.4125, sx * 0.7125]
		for x: float in xs:
			_rod(st, Vector3(x, 0.08, 0), Vector3(x, _gate_top(x) - 0.15, 0), s)
			_spear(st, Vector3(x, _gate_top(x) - 0.15, 0), Vector3.UP, s)
		# rails: foot, lower (KayKit's 0.3), middle (1.05), and the arched top rail in pieces along its curve
		var x_in := sx * 0.024
		var x_out := sx * 1.03
		for y: float in [0.1, 0.3, 1.05]:
			_flat(st, Vector3(x_in, y, 0), Vector3(x_out, y, 0), 0.052, 0.02)
		var segs := 7
		for i in segs:
			var xa := lerpf(0.024, 1.03, float(i) / segs) * sx
			var xb := lerpf(0.024, 1.03, float(i + 1) / segs) * sx
			_flat(st, Vector3(xa, _gate_rail(xa), 0), Vector3(xb, _gate_rail(xb), 0), 0.05, 0.018)
		# dog bars between the foot rails
		for x: float in [sx * 0.26, sx * 0.56, sx * 0.86]:
			_rod(st, Vector3(x, 0.1, 0), Vector3(x, 0.3, 0), s * 0.75)
		# C-scrolls back to back in each bay of the top band
		var bays := [[0.024, 0.1125], [0.1125, 0.4125], [0.4125, 0.7125], [0.7125, 1.03]]
		for bay: Array in bays:
			var a: float = bay[0]
			var c: float = bay[1]
			if c - a < 0.2:
				continue
			var xm := (a + c) * 0.5 * sx
			var top := minf(_gate_rail(a), _gate_rail(c))
			var ym := (1.05 + top) * 0.5
			var r := minf((c - a) * 0.25, (top - 1.05) * 0.3)
			for side: float in [-1.0, 1.0]:
				var cc := Vector3(xm + side * r * 1.02, ym, 0)
				_scroll(st, cc, r, PI * 0.5 if side < 0.0 else PI * 0.5, side * -1.15)
				_scroll(st, cc - Vector3(0, r * 0.05, 0), r * 0.98, -PI * 0.5, side * 1.15)
		# strap hinges round the hinge stile, pinned into the post
		for y: float in [0.35, 1.3]:
			_flat(st, Vector3(hx + sx * 0.05, y, 0.0), Vector3(hx - sx * 0.3, y, 0.0), 0.05, 0.03)
			K._blob(st, Vector3(hx - sx * 0.3, y, 0.0), Vector3(0.028, 0.028, 0.018), IRON, {"lat": 4, "lon": 6})
			_rod(st, Vector3(hx + sx * 0.03, y - 0.06, 0), Vector3(hx + sx * 0.03, y + 0.06, 0), 0.03)
			_rod(st, Vector3(hx + sx * 0.03, y, 0), Vector3(sx * 1.16, y, 0), 0.03)
	# the lock: a box on the right leaf's meeting stile, a ring handle on the left, a keyhole
	K._box(st, Vector3(0.09, 1.0, 0.03), Vector3(0.12, 0.17, 0.03), IRON)
	K._box(st, Vector3(0.09, 1.0, -0.03), Vector3(0.12, 0.17, 0.03), IRON)
	K._ring(st, Vector3(-0.07, 0.98, 0.04), Vector3.UP, Vector3.RIGHT, 0.045, 0.007, IRON, 12, 4)
	K._box(st, Vector3(-0.07, 1.03, 0.032), Vector3(0.03, 0.03, 0.02), IRON)
	K._box(st, Vector3(0.09, 0.985, 0.047), Vector3(0.012, 0.03, 0.006), Color(0.02, 0.02, 0.02, 1.0))
	# the drop bolt on the left leaf, down into the ground
	_rod(st, Vector3(-0.07, 0.0, 0.03), Vector3(-0.07, 0.42, 0.03), 0.018)
	K._box(st, Vector3(-0.07, 0.3, 0.025), Vector3(0.05, 0.03, 0.02), IRON)
	K._box(st, Vector3(-0.07, 0.12, 0.025), Vector3(0.05, 0.03, 0.02), IRON)
	_rod(st, Vector3(-0.07, 0.4, 0.03), Vector3(-0.0, 0.4, 0.05), 0.016)


static func _fence_gate(root: Node3D, id: String) -> void:
	_add(root, id, func(b: Flora.Bag, _rb, k: Dictionary, _c, _sp) -> void:
		for sx: float in [-1.0, 1.0]:
			_pier(b, Vector3(sx * 1.3125, 0, 0), FENCE_W, 0.375, FENCE_H)
		_gate(_iron(k)))


# The railing on its own (fence_seperate): eight bars from the ground, two rails running the whole 3 m so a row of
# them is one railing, dog bars between.
const RAIL_XS := [-1.3125, -0.9375, -0.5625, -0.1875, 0.1875, 0.5625, 0.9375, 1.3125]


# Each main bar stands in a cast foot (a shoe spread front and back: it is what holds a railing up on its own).
static func _feet(st: SurfaceTool, xs: Array) -> void:
	for x: float in xs:
		K._block(st, Vector3(x, 0.0, 0), Vector2(0.03, 0.0635), Vector3(x, 0.018, 0), Vector2(0.022, 0.05), IRON)
		K._block(st, Vector3(x, 0.018, 0), Vector2(0.022, 0.05), Vector3(x, 0.05, 0), Vector2(BAR * 0.6, BAR * 0.6), IRON)


static func _railing(root: Node3D, id: String) -> void:
	_add(root, id, func(_b, _rb, k: Dictionary, _c, _sp) -> void:
		var st := _iron(k)
		_bars(st, RAIL_XS, 0.0, 1.5, BAR)
		_feet(st, RAIL_XS)
		for i in range(1, 8):
			var x := -1.5 + 0.375 * i
			_rod(st, Vector3(x, 0.0, 0), Vector3(x, 0.3, 0), BAR * 0.75)
			_spear(st, Vector3(x, 0.3, 0), Vector3.UP, BAR * 0.6, 0.09)
		for y: float in [0.3, 1.05]:
			_flat(st, Vector3(-1.5, y, 0), Vector3(1.5, y, 0), 0.056, 0.02))


static func _railing_broken(root: Node3D, id: String) -> void:
	_add(root, id, func(_b, _rb, k: Dictionary, _c, _sp) -> void:
		var st := _iron(k)
		_bars(st, [-1.3125, -0.9375, 0.5625, 0.9375, 1.3125], 0.0, 1.5, BAR)
		_feet(st, RAIL_XS)
		# two bars bent (KayKit's at -0.72..-0.53 and -0.24..-0.08), one snapped at 0.87
		for bend: Array in [[-0.5625, -0.68, 0.042, 1.33], [-0.1875, -0.1, -0.038, 1.49]]:
			var pts := []
			var rr := []
			for i in 7:
				var t := float(i) / 6.0
				var x: float = lerpf(bend[0], bend[1], smoothstep(0.25, 1.0, t))
				pts.append(Vector3(x, float(bend[3]) * t - 0.15 * t, float(bend[2]) * sin(PI * t * 0.8)))
				rr.append(BAR * 0.5)
			K._sweep(st, pts, rr, 4, IRON, {"hard": true, "side": Vector3.BACK})
			_spear(st, pts[6], (pts[6] as Vector3) - (pts[5] as Vector3), BAR)
		K._sweep(st, [Vector3(0.1875, 0.0, 0), Vector3(0.1875, 0.6, 0), Vector3(0.195, 0.8, 0.01), Vector3(0.21, 0.87, 0.02)], [BAR * 0.5, BAR * 0.5, BAR * 0.5, BAR * 0.4], 4, IRON, {"hard": true, "side": Vector3.BACK})
		for x: float in [-1.125, -0.75, -0.375, 0.0, 0.375, 0.75, 1.125]:
			_rod(st, Vector3(x, 0.0, 0), Vector3(x, 0.3, 0), BAR * 0.75)
			if absf(x) > 0.1:
				_spear(st, Vector3(x, 0.3, 0), Vector3.UP, BAR * 0.6, 0.09)
		_flat(st, Vector3(-1.5, 0.3, 0), Vector3(1.5, 0.3, 0), 0.056, 0.02)
		# the top rail snapped: the left piece sags, the right holds
		_flat(st, Vector3(-1.5, 1.05, 0), Vector3(-0.7, 1.04, 0), 0.056, 0.02)
		_flat(st, Vector3(-0.7, 1.04, 0), Vector3(-0.01, 0.92, 0.03), 0.056, 0.02)
		_flat(st, Vector3(0.41, 1.05, 0), Vector3(1.5, 1.05, 0), 0.056, 0.02))


# The arch: the fence's piers, an impost on each, an elliptical arch of voussoirs (KayKit's opening: 2.25 wide from
# 1.875, 2.74 under the keystone) and a keystone carved with a skull, standing proud front and back.
static func _arch(root: Node3D, id: String) -> void:
	_add(root, id, func(b: Flora.Bag, _rb, k: Dictionary, _c, _sp) -> void:
		var rng := _rng("halloween/arch")
		for sx: float in [-1.0, 1.0]:
			var at := Vector3(sx * 1.3125, 0, 0)
			_pier(b, at, FENCE_W, 0.375, 1.5, "flat")
			# the impost: a necking, a moulded block wider than the pier
			_moulded(b, at, 0.0, 0.0, [[0.17, 1.5, true], [0.17, 1.52, true], [0.2, 1.54, false], [0.235, 1.56, false], [0.255, 1.575, true],
					[0.255, 1.59, true], [0.27, 1.6, true], [0.27, 1.785, true], [0.258, 1.8, true]], STONE.lightened(0.02))
		# the arch ring
		var spring := 1.8
		var rxi := 1.125
		var ryi := 0.94
		var rxo := 1.5
		var ryo := 1.33
		var n := 11
		for i in n:
			var key := i == n / 2
			var a0 := PI * i / n
			var a1 := PI * (i + 1) / n
			var pts := []
			var m := 4
			for j in m + 1:   # the outer edge, then the inner, round
				var a := lerpf(a0, a1, float(j) / m)
				pts.append(Vector2(cos(a) * rxo, spring + sin(a) * ryo))
			for j in range(m, -1, -1):
				var a := lerpf(a0, a1, float(j) / m)
				pts.append(Vector2(cos(a) * rxi, spring + sin(a) * ryi))
			if key:   # the keystone runs up past the ring to the top (3.31) and hangs a little below it
				pts = []
				var ka0 := a0 - 0.02
				var ka1 := a1 + 0.02
				pts.append(Vector2(cos(ka0) * rxo * 1.0, 3.31))
				pts.append(Vector2(cos(ka1) * rxo * 1.0, 3.31))
				for j in range(m, -1, -1):
					var a := lerpf(ka0, ka1, float(j) / m)
					pts.append(Vector2(cos(a) * rxi * 0.98, spring + sin(a) * ryi - 0.035))
				pts.reverse()
			# the outline must run anticlockwise seen from the front
			if _area(pts) < 0.0:
				pts.reverse()
			var zd := 0.255 if key else 0.188
			FG._slab(b, FG._chip(pts, rng, 1 if not key else 0, 0.012), -zd, zd, 0.016, STONE.darkened(0.03 * (i % 3)).lightened(0.04 if key else 0.0))
		# a skull carved on the keystone, front and back
		for d: float in [1.0, -1.0]:
			FG._skull_relief(b, 0.0, 2.98, 0.0, 1.05, 0.045, 1, STONE.lightened(0.05), Transform3D(Basis(Vector3.UP, 0.0 if d > 0.0 else PI), Vector3(0, 0, 0.287 * d)))
		if id.ends_with("gate"):
			_gate(_iron(k)))


static func _ccw(pts: Array) -> Array:
	var out := pts.duplicate()
	if _area(out) < 0.0:
		out.reverse()
	return out


static func _area(pts: Array) -> float:
	var a := 0.0
	for i in pts.size():
		var p: Vector2 = pts[i]
		var q: Vector2 = pts[(i + 1) % pts.size()]
		a += p.x * q.y - q.x * p.y
	return a * 0.5


# The plaque: a ledger stone. A broad base slab with a corner broken out of it (KayKit's notch), a raised top slab with a
# moulded border, an epitaph cut in a sunk tablet and a cross above it. With candles: big pillar candles burning on it,
# one on the base slab.
static func _plaque(root: Node3D, id: String) -> void:
	_add(root, id, func(b: Flora.Bag, rb: Flora.Bag, _k, c: Dictionary, spots: Array) -> void:
		var rng := _rng("halloween/plaque")
		var lay := Basis(Vector3.RIGHT, -PI * 0.5)   # (outlines in x, y laid flat: y becomes -z, the face looks up)
		# the base slab, its front right corner broken off (outline y = -z: y -0.75 is the front)
		var base := [Vector2(-0.75, -0.75), Vector2(0.38, -0.75), Vector2(0.44, -0.66), Vector2(0.55, -0.69), Vector2(0.6, -0.6),
				Vector2(0.75, -0.6), Vector2(0.75, 0.75), Vector2(-0.75, 0.75)]
		FG._slab(b, FG._chip(base, rng, 5, 0.018), 0.0, 0.14, 0.03, STONE_DARK, Transform3D(lay, Vector3.ZERO))
		# the top slab
		var top := [Vector2(-0.45, -0.45), Vector2(0.45, -0.45), Vector2(0.45, 0.45), Vector2(-0.45, 0.45)]
		FG._slab(b, FG._chip(top, rng, 3, 0.012), 0.138, 0.272, 0.035, STONE, Transform3D(lay, Vector3.ZERO))
		var y_top := 0.272
		var flat := Transform3D(lay, Vector3(0, 0, 0))
		# a moulded border round its face, an epitaph and a cross
		var bd := [Vector2(-0.39, -0.39), Vector2(0.39, -0.39), Vector2(0.39, 0.39), Vector2(-0.39, 0.39)]
		FG._border(b, bd, 0.045, y_top - 0.002, 0.018, STONE.lightened(0.03), flat)
		FG._slab(b, [Vector2(-0.27, -0.33), Vector2(0.27, -0.33), Vector2(0.27, -0.06), Vector2(-0.27, -0.06)], y_top - 0.006, y_top + 0.004, 0.004, STONE.lightened(0.05), flat, FG.INS[2])
		if not id.ends_with("candles"):
			FG._cross_relief(b, 0.0, 0.17, y_top, 0.42, STONE.lightened(0.04), flat)
		else:
			# [x, z, radius, height, standing on]: KayKit's cluster, moved back so the epitaph still shows
			for cd: Array in [[-0.57, 0.16, 0.075, 0.46, 0.14], [-0.2, -0.17, 0.13, 0.45, 0.272], [0.11, -0.22, 0.1, 0.38, 0.272],
					[0.3, -0.02, 0.06, 0.32, 0.272], [0.31, -0.27, 0.06, 0.57, 0.272]]:
				var foot := Vector3(cd[0], cd[4], cd[1])
				spots.append(_candle(c, foot, cd[3], cd[2], foot.x * 7.0 + foot.z * 3.0)))


# A big pillar candle (KayKit's are 12-28 cm across): its rim melted down round a deep hollow, the wax run over it and
# frozen in beads, a puddle round its foot. The flame is the chapel's. Returns where the flame is.
static func _candle(c: Dictionary, foot: Vector3, h: float, r: float, seed: float) -> Vector3:
	var wax := K._st(c, "wax")
	var sc := r / 0.03
	var n := maxi(12, int(ceil(PI / acos(1.0 - 0.0022 / r))))   # (round: within 2.2 mm of the true circle)
	var lean := Vector3(sin(seed * 2.1), 0, cos(seed * 1.3)) * r * 0.06
	var pts := []
	var radii := []
	for q: Array in [[0.0, 1.06], [0.03, 1.02], [0.08, 1.0], [0.5, 0.985], [0.9, 0.99], [1.0, 0.95]]:
		var t: float = q[0]
		pts.append(foot + Vector3(0, (h - 0.012 * sc) * t, 0) + lean * t * t)
		radii.append(r * float(q[1]))
	K._sweep(wax, pts, radii, n, CD.WAX, {"col": func(t: float) -> Color: return Color(CD.WAX.r, CD.WAX.g, CD.WAX.b, t * 0.85)})
	var top: Vector3 = pts[pts.size() - 1] + Vector3(0, 0.012 * sc, 0)
	var low := seed * 1.7
	K._grp(wax)
	var lit := Color(CD.WAX.r, CD.WAX.g, CD.WAX.b, 1.0)
	var hollow := 0.02 * sc
	for j in n:
		var a0 := TAU * j / n
		var a1 := TAU * (j + 1) / n
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var dip0 := (0.008 * (0.5 + 0.5 * cos(a0 - low)) + 0.003 * sin(a0 * 3.0 + seed)) * sc
		var dip1 := (0.008 * (0.5 + 0.5 * cos(a1 - low)) + 0.003 * sin(a1 * 3.0 + seed)) * sc
		var o0 := top + d0 * r * 0.95 + Vector3(0, -dip0, 0)
		var o1 := top + d1 * r * 0.95 + Vector3(0, -dip1, 0)
		var i0 := top + d0 * r * 0.72 + Vector3(0, -dip0 * 0.5 - 0.004 * sc, 0)
		var i1 := top + d1 * r * 0.72 + Vector3(0, -dip1 * 0.5 - 0.004 * sc, 0)
		var w0 := top + d0 * r * 0.55 + Vector3(0, -hollow, 0)
		var w1 := top + d1 * r * 0.55 + Vector3(0, -hollow, 0)
		K._q(wax, o0, o1, i1, i0, lit, Vector3.UP)
		K._q(wax, i0, i1, w1, w0, lit, Vector3.UP - (d0 + d1) * 0.3)
		K._t(wax, w0, w1, top + Vector3(0, -hollow - 0.004 * sc, 0), lit, Vector3.UP)
		var f0 := top + d0 * r * 0.9 + Vector3(0, -0.016 * sc, 0)
		var f1 := top + d1 * r * 0.9 + Vector3(0, -0.016 * sc, 0)
		K._q(wax, f0, f1, o1, o0, lit, (d0 + d1))
	# wax run over the lip, frozen in beads down the side
	for j in 5:
		var a := low + (j - 2.0) * 0.75 + 0.3 * sin(seed + j * 2.0)
		var d := Vector3(cos(a), 0, sin(a))
		var ln := (0.025 + 0.05 * absf(sin(seed * 3.1 + j * 1.7))) * sc * 0.8
		var start := top + d * (r * 0.92) + Vector3(0, -(0.006 + 0.008 * (0.5 + 0.5 * cos(a - low))) * sc, 0)
		var run := []
		var rr := []
		for q: Array in [[0.0, 0.004], [0.3, 0.0055], [0.7, 0.0052], [0.9, 0.0072], [1.0, 0.004]]:
			var t: float = q[0]
			run.append(start + Vector3(0, -ln * t, 0) + d * (r * 0.06 * t))
			rr.append(float(q[1]) * sc * 0.8)
		var uu := 1.0 - ln / h
		K._sweep(wax, run, rr, 6, CD.WAX, {"side": d.cross(Vector3.UP), "squash": Vector2(1.35, 0.75),
				"col": func(t: float) -> Color: return Color(CD.WAX.r, CD.WAX.g, CD.WAX.b, lerpf(1.0, uu, t))})
	# a puddle round its foot
	K._blob(wax, foot + Vector3(0, 0.002, 0), Vector3(r * 1.25, 0.008, r * 1.2), Color(CD.WAX.r, CD.WAX.g, CD.WAX.b, 0.0), {"lat": 3, "lon": n})
	var at := top + Vector3(0, -hollow - 0.004 * sc, 0)
	CD._flame(c, at, 1.5)
	return at + Vector3(0, 0.05, 0)


# ---------------------------------------------------------------- the crypt
# A plinth paved with flagstones, coursed ashlar walls, the pier at each corner, an entablature, a pediment at each end
# (skull roundel, acroterion), a terracotta roof of pans and rolls, the doorway with its iron doors, an inscribed tablet.

const CRYPT_D := 2.25     # the body's half depth (z) and half width (x 1.5)


static func _crypt(root: Node3D, id: String) -> void:
	_add(root, id, func(b: Flora.Bag, _rb, k: Dictionary, _c, _sp) -> void:
		var rng := _rng(id)
		_crypt_base(b, rng)
		_crypt_walls(b, rng)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				_pier(b, Vector3(sx * 1.5, 0.3, sz * CRYPT_D), 0.53, 0.75, 3.0, "flat", null, 0.0, [Vector3(sx, 0, 0), Vector3(0, 0, sz)])
		_crypt_entablature(b)
		for sz: float in [1.0, -1.0]:
			_pediment(b, rng, sz)
		_crypt_roof(b, rng)
		_crypt_door(b, _iron(k)))


static func _crypt_base(b: Flora.Bag, rng: RandomNumberGenerator) -> void:
	_moulded(b, Vector3.ZERO, 2.1, 2.85, [[0.15, 0.0, true], [0.15, 0.2, true], [0.13, 0.215, true], [0.04, 0.262, true], [0.02, 0.27, true]], STONE_DARK, true)
	# the paving of its top: flagstones, each its own, with joints between
	var lay := Basis(Vector3.RIGHT, -PI * 0.5)
	var xs := [-2.12, -1.0, 0.0, 1.0, 2.12]
	var zs := [-2.87, -1.7, -0.5, 0.75, 1.95, 2.87]
	for i in xs.size() - 1:
		for j in zs.size() - 1:
			var x0: float = xs[i] + 0.004
			var x1: float = xs[i + 1] - 0.004
			var z0: float = zs[j] + 0.004
			var z1: float = zs[j + 1] - 0.004
			var pts := [Vector2(x0, -z1), Vector2(x1, -z1), Vector2(x1, -z0), Vector2(x0, -z0)]
			FG._slab(b, FG._chip(pts, rng, 2, 0.012), 0.262, 0.3, 0.008, STONE_DARK.lightened(rng.randf_range(0.0, 0.06)), Transform3D(lay, Vector3.ZERO))


# Coursed ashlar between the corner piers: courses 0.375 high, blocks breaking joint, each block its own bevelled stone.
static func _crypt_walls(b: Flora.Bag, rng: RandomNumberGenerator) -> void:
	var y0 := 0.3
	var courses := 8
	var ch := 3.0 / courses
	# [the face's outward direction, its middle, its half length, a door to leave open]
	for f: Array in [[Vector3.BACK, Vector3(0, 0, CRYPT_D), 1.07, true], [Vector3.FORWARD, Vector3(0, 0, -CRYPT_D), 1.07, false],
			[Vector3.RIGHT, Vector3(1.5, 0, 0), 1.82, false], [Vector3.LEFT, Vector3(-1.5, 0, 0), 1.82, false]]:
		var d: Vector3 = f[0]
		var t := Vector3.UP.cross(d)
		var xf := Transform3D(Basis(t, Vector3.UP, d), f[1])
		var half: float = f[2]
		var door: bool = f[3]
		var depth := 0.42 if door else 0.3
		for c in courses:
			var yb := y0 + c * ch
			var yt := yb + ch
			var x := -half - (0.0 if c % 2 == 0 else 0.3)
			while x < half:
				var w := rng.randf_range(0.55, 0.8)
				var xa := maxf(x, -half)
				var xb := minf(x + w, half)
				if half - xb < 0.25:
					xb = half
				x = xb
				if door and yt <= 2.56:
					# beside the doorway: cut the block back to the opening (0.825 each side, to 2.55)
					if xb <= -0.825 or xa >= 0.825:
						pass
					elif xa < -0.825:
						xb = -0.825
					elif xb > 0.825:
						xa = 0.825
					else:
						continue
				var col := STONE.darkened(rng.randf_range(0.0, 0.06))
				FG._slab(b, [Vector2(xa + 0.003, yb + 0.003), Vector2(xb - 0.003, yb + 0.003), Vector2(xb - 0.003, yt - 0.003), Vector2(xa + 0.003, yt - 0.003)],
						-depth, 0.0, 0.012, col, xf)
				# the blocks that cross the door's line in the courses above it are whole (the lintel course)
	# behind the faces: a core, so nothing shows through a joint
	_moulded(b, Vector3(0, 0, 0), 1.18, 1.78, [[0.0, 0.28, true], [0.0, 3.32, true]], STONE_DARK.darkened(0.3), true)


# The entablature over the walls: architrave, frieze, a cornice with a drip. Its underside is closed back over the
# walls (Ted, Dec 14: from below, between the piers, you looked up into the hollow entablature and out through the
# roof, whose deck has no underside).
static func _crypt_entablature(b: Flora.Bag) -> void:
	_moulded(b, Vector3(0, 0, 0), 1.6, 2.35, [[-0.45, 3.3, true], [0.43, 3.3, true], [0.43, 3.42, true], [0.45, 3.43, true], [0.45, 3.55, true], [0.47, 3.57, false],
			[0.52, 3.62, false], [0.58, 3.66, false], [0.62, 3.69, true], [0.65, 3.7, true], [0.65, 3.8, true], [0.635, 3.825, true]], STONE.lightened(0.02), true)


# A pediment over each end (sz = 1 the front): a tympanum, raking cornices with a weathered top, a roundel carved with
# a skull, an acroterion on the apex. The roof's ridge is below its copings, as KayKit's.
const PED_Y := 3.825
const PED_APEX := 5.62


static func _pediment(b: Flora.Bag, rng: RandomNumberGenerator, sz: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, 0.0 if sz > 0.0 else PI), Vector3.ZERO)
	var hw := 2.25
	var tri := [Vector2(-hw + 0.05, PED_Y), Vector2(hw - 0.05, PED_Y), Vector2(0, PED_APEX - 0.05)]
	FG._slab(b, tri, 2.45, 2.86, 0.02, STONE, xf)
	# raking cornices: a band down each slope, standing 0.14 proud of the tympanum (their backs 1 cm in front of the
	# tympanum's: in one plane the two fought where the pediment's back shows over the roof)
	var slope := (PED_APEX - PED_Y) / hw
	var bw := 0.26
	for s: float in [-1.0, 1.0]:
		var pts := [Vector2(s * hw, PED_Y), Vector2(0, PED_APEX), Vector2(0, PED_APEX - bw * 1.25), Vector2(s * (hw - bw * 1.25 / slope), PED_Y)]
		if _area(pts) < 0.0:
			pts.reverse()
		FG._slab(b, FG._chip(pts, rng, 2, 0.015), 2.46, 3.0, 0.022, STONE.lightened(0.03), xf)
	# the roundel and its skull
	var ring := []
	for i in 28:
		var a := TAU * i / 28.0
		ring.append(Vector2(cos(a) * 0.36, 4.42 + sin(a) * 0.36))
	FG._border(b, ring, 0.06, 2.86, 0.035, STONE.lightened(0.04), xf)
	FG._skull_relief(b, 0.0, 4.43, 2.86 + 0.04, 1.6, 0.06, 0, STONE.lightened(0.05), xf)
	# the acroterion: a pedestal block on the apex (KayKit's: up to 6 m), with a little ball on it
	var ac := xf * Vector3(0, 0, 2.63)
	# (its foot closed: it overhangs the pediment's back over the roof, and from the roof you looked up into it)
	_moulded(b, Vector3(ac.x, 0, ac.z), 0.0, 0.0, [[0.0, PED_APEX - 0.25, true], [0.29, PED_APEX - 0.25, true], [0.29, 5.78, true], [0.27, 5.8, true], [0.22, 5.81, true],
			[0.22, 5.84, true], [0.28, 5.86, true], [0.29, 5.87, true], [0.29, 5.91, true], [0.27, 5.925, true]], STONE.lightened(0.02), true)
	b.ball(Vector3(ac.x, 5.958, ac.z), Vector3(0.09, 0.042, 0.09), STONE.lightened(0.03), 14, 5, 0)
	b.sway0 = FG.M_STONE


# The roof: pans laid in courses up each slope, rolls over their joints, a ridge roll, between the two pediments.
static func _crypt_roof(b: Flora.Bag, rng: RandomNumberGenerator) -> void:
	b.sway0 = FG.M_STONE
	var z0 := -2.47
	var z1 := 2.47
	var eave_x := 2.12
	var eave_y := 3.82
	var ridge_y := 5.3
	var run := Vector2(-eave_x, ridge_y - eave_y)   # from the eave to the ridge (x toward 0)
	var slen := run.length()
	var courses := 5
	for s: float in [-1.0, 1.0]:
		var dn := Vector3(s * eave_x, -(ridge_y - eave_y), 0).normalized()   # down the slope
		var nrm := Vector3(s * (ridge_y - eave_y), eave_x, 0).normalized()
		var at := func(t: float, z: float, lift: float) -> Vector3:   # t: 0 at the ridge, 1 at the eave
			return Vector3(s * eave_x * t, ridge_y - (ridge_y - eave_y) * t, z) + nrm * lift
		# the deck (pans): each course a tilted slab whose foot stands proud of the one below
		for ci in courses:
			var ta := float(ci) / courses
			var tb := float(ci + 1) / courses + 0.03
			var p := [at.call(ta, z0, 0.0), at.call(tb, z0, 0.03), at.call(tb, z1, 0.03), at.call(ta, z1, 0.0)]
			var nn := ((p[1] - p[0]) as Vector3).cross(p[3] - p[0]).normalized()
			if nn.y < 0.0:
				nn = -nn
			var col := TILE.darkened(0.06 * (ci % 2))
			b.tri(b.put(p[0], nn, col, Vector2.ZERO), b.put(p[1], nn, col, Vector2.ZERO), b.put(p[2], nn, col, Vector2.ZERO))
			b.tri(b.put(p[0], nn, col, Vector2.ZERO), b.put(p[2], nn, col, Vector2.ZERO), b.put(p[3], nn, col, Vector2.ZERO))
			# the course's foot
			var f := [at.call(tb, z0, 0.03), at.call(tb, z0, -0.02), at.call(tb, z1, -0.02), at.call(tb, z1, 0.03)]
			var fd := dn
			var dc := col.darkened(0.15)
			b.tri(b.put(f[0], fd, dc, Vector2.ZERO), b.put(f[1], fd, dc, Vector2.ZERO), b.put(f[2], fd, dc, Vector2.ZERO))
			b.tri(b.put(f[0], fd, dc, Vector2.ZERO), b.put(f[2], fd, dc, Vector2.ZERO), b.put(f[3], fd, dc, Vector2.ZERO))
		# rolls over the joints, running up the slope, a course at a time (each tapering up under the next)
		var nroll := 14
		for ri in nroll + 1:
			var z := lerpf(z0 + 0.05, z1 - 0.05, float(ri) / nroll)
			var col := TILE.lightened(rng.randf_range(-0.04, 0.05))
			for ci in courses:
				var ta := float(ci) / courses
				var tb := float(ci + 1) / courses + 0.03
				var lift := 0.03 * (tb - ta)
				var pts := []
				var radii := []
				for q in 3:   # (its closed end 8 mm past the course's foot: in the foot's plane the two fought)
					var t: float = lerpf(ta - 0.02, tb + 0.003, q / 2.0)
					pts.append(at.call(t, z, 0.012 + lift * q / 2.0))
					radii.append(lerpf(0.052, 0.064, q / 2.0))
				_half_roll(b, pts, radii, nrm, col)
		# antefixes at the eave: a small upright palmette tile closing each roll's end
		for ri in nroll + 1:
			var z := lerpf(z0 + 0.05, z1 - 0.05, float(ri) / nroll)
			var foot: Vector3 = at.call(1.03, z, 0.02)
			var pts := [Vector2(-0.07, 0.0), Vector2(0.07, 0.0), Vector2(0.065, 0.07), Vector2(0.04, 0.12), Vector2(0.0, 0.15), Vector2(-0.04, 0.12), Vector2(-0.065, 0.07)]
			var bas := Basis(Vector3(0, 0, -s), Vector3.UP, Vector3(s, 0, 0))
			FG._slab(b, pts, -0.02, 0.0, 0.006, TILE.darkened(0.05), Transform3D(bas, foot))
	# the ridge roll
	var rp := []
	var rr := []
	for i in 5:
		rp.append(Vector3(0, ridge_y + 0.02, lerpf(z0, z1, i / 4.0)))
		rr.append(0.1)
	_half_roll(b, rp, rr, Vector3.UP, TILE_DARK.lightened(0.05))


# A half-round roll along pts (radii), lying on its flat side facing `nrm`; its last end closed.
static func _half_roll(b: Flora.Bag, pts: Array, radii: Array, nrm: Vector3, col: Color) -> void:
	var n := pts.size()
	var tg := ((pts[n - 1] as Vector3) - (pts[0] as Vector3)).normalized()
	var side := nrm.cross(tg).normalized()
	var seg := 7
	var rows := []
	for i in n:
		var row := []
		for j in seg + 1:
			var a := PI * j / seg
			var dir := side * cos(a) + nrm * sin(a)
			row.append(b.put((pts[i] as Vector3) + dir * float(radii[i]), dir, col, Vector2.ZERO))
		rows.append(row)
	for i in n - 1:
		for j in seg:
			b.tri(rows[i][j], rows[i + 1][j], rows[i + 1][j + 1])
			b.tri(rows[i][j], rows[i + 1][j + 1], rows[i][j + 1])
	var dc := col.darkened(0.25)
	var e := []
	for j in seg + 1:
		var a := PI * j / seg
		e.append(b.put((pts[n - 1] as Vector3) + (side * cos(a) + nrm * sin(a)) * float(radii[n - 1]), tg, dc, Vector2.ZERO))
	var mid := b.put(pts[n - 1], tg, dc, Vector2.ZERO)
	for j in seg:
		b.tri(mid, e[j], e[j + 1])


# The doorway: a moulded architrave round the opening, reveals back to a pair of iron doors (panels, studs, ring pulls,
# a keyhole), a threshold, and a tablet over it: REQUIESCAT IN PACE.
static func _crypt_door(b: Flora.Bag, st: SurfaceTool) -> void:
	var fz := CRYPT_D
	var xf := Transform3D(Basis(), Vector3(0, 0, fz))
	# the architrave: a band round the opening standing 4 cm proud, with "ears" at the head
	var ow := 0.825
	var oh := 2.55
	var bw := 0.15
	var frame := [Vector2(-ow - bw, 0.3), Vector2(-ow, 0.3), Vector2(-ow, oh), Vector2(ow, oh), Vector2(ow, 0.3), Vector2(ow + bw, 0.3),
			Vector2(ow + bw, oh + bw - 0.04), Vector2(ow + bw + 0.05, oh + bw - 0.04), Vector2(ow + bw + 0.05, oh + bw), Vector2(-ow - bw - 0.05, oh + bw),
			Vector2(-ow - bw - 0.05, oh + bw - 0.04), Vector2(-ow - bw, oh + bw - 0.04)]
	FG._slab(b, _ccw(frame), -0.02, 0.045, 0.012, STONE.lightened(0.04), xf)
	# the stop the doors close against: a rebated frame, 0.6 each side, to 2.33
	var dz := -0.4
	var stop := [Vector2(-ow + 0.05, 0.3), Vector2(-0.6, 0.3), Vector2(-0.6, 2.33), Vector2(0.6, 2.33), Vector2(0.6, 0.3), Vector2(ow - 0.05, 0.3),
			Vector2(ow - 0.05, oh - 0.05), Vector2(-ow + 0.05, oh - 0.05)]
	FG._slab(b, _ccw(stop), dz - 0.05, dz + 0.04, 0.01, STONE.darkened(0.02), xf)
	# the threshold
	FG._slab(b, [Vector2(-ow, 0.26), Vector2(ow, 0.26), Vector2(ow, 0.33), Vector2(-ow, 0.33)], -0.42, 0.06, 0.012, STONE_DARK.lightened(0.04), xf)
	# the doors: two iron leaves, each a frame with two sunk panels, studs, a ring pull, a cross on the upper panels
	var zd := fz + dz - 0.01
	for sx: float in [-1.0, 1.0]:
		var x0 := sx * 0.004
		var x1 := sx * 0.598
		var xm := (x0 + x1) * 0.5
		var lw := absf(x1 - x0)
		K._box(st, Vector3(xm, (0.33 + 2.33) * 0.5, zd - 0.025), Vector3(lw, 2.0, 0.03), IRON)
		# stiles and rails standing proud, panels between
		for xs: float in [x0 + sx * 0.04, x1 - sx * 0.04]:
			K._box(st, Vector3(xs, 1.33, zd), Vector3(0.08, 2.0, 0.025), IRON)
		for y: float in [0.38, 1.25, 2.28]:
			K._box(st, Vector3(xm, y, zd), Vector3(lw - 0.16, 0.1, 0.025), IRON)
		for pr: Array in [[0.43, 1.2], [1.3, 2.23]]:
			var py0: float = pr[0]
			var py1: float = pr[1]
			var pc := Vector3(xm, (py0 + py1) * 0.5, zd - 0.004)
			K._block(st, pc + Vector3(0, -(py1 - py0) * 0.5, 0), Vector2((lw - 0.16) * 0.5, 0.012), pc + Vector3(0, (py1 - py0) * 0.5, 0), Vector2((lw - 0.16) * 0.5, 0.012), IRON)
			# a raised field in the panel, bevelled
			K._block(st, pc + Vector3(0, -(py1 - py0) * 0.5 + 0.06, 0.008), Vector2((lw - 0.16) * 0.5 - 0.06, 0.006), pc + Vector3(0, (py1 - py0) * 0.5 - 0.06, 0.008), Vector2((lw - 0.16) * 0.5 - 0.06, 0.006), IRON)
		# a cross on the upper panel
		K._box(st, Vector3(xm, 1.78, zd + 0.018), Vector3(0.05, 0.5, 0.016), IRON)
		K._box(st, Vector3(xm, 1.88, zd + 0.018), Vector3(0.26, 0.05, 0.016), IRON)
		# studs along the stiles and rails
		for i in 6:
			for xs: float in [x0 + sx * 0.04, x1 - sx * 0.04]:
				K._blob(st, Vector3(xs, 0.5 + i * 0.33, zd + 0.016), Vector3(0.012, 0.012, 0.008), IRON, {"lat": 3, "lon": 5})
		# a ring pull on a rose
		var rp := Vector3(x0 + sx * 0.12, 1.15, zd + 0.02)
		K._blob(st, rp, Vector3(0.035, 0.035, 0.012), IRON, {"lat": 3, "lon": 8})
		K._ring(st, rp + Vector3(0, -0.075, 0.02), Vector3.UP, Vector3.RIGHT, 0.065, 0.009, IRON, 14, 4)
	# a keyhole plate on the right leaf
	K._box(st, Vector3(0.12, 1.32, zd + 0.016), Vector3(0.06, 0.12, 0.008), IRON)
	K._box(st, Vector3(0.12, 1.31, zd + 0.021), Vector3(0.012, 0.04, 0.004), Color(0.015, 0.015, 0.015, 1.0))
	# the tablet over the doorway: a moulded border round a sunk panel with the epitaph
	var tw := 0.74
	var th := 0.37
	var ty := 2.93
	FG._slab(b, [Vector2(-tw * 0.5 - 0.08, ty - th * 0.5 - 0.06), Vector2(tw * 0.5 + 0.08, ty - th * 0.5 - 0.06), Vector2(tw * 0.5 + 0.08, ty + th * 0.5 + 0.06),
			Vector2(-tw * 0.5 - 0.08, ty + th * 0.5 + 0.06)], -0.02, 0.03, 0.012, STONE.lightened(0.05), xf)
	FG._slab(b, [Vector2(-tw * 0.5, ty - th * 0.5), Vector2(tw * 0.5, ty - th * 0.5), Vector2(tw * 0.5, ty + th * 0.5), Vector2(-tw * 0.5, ty + th * 0.5)],
			0.0, 0.034, 0.004, STONE.lightened(0.07), xf, FG.INS[7])
