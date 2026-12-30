# The Tree of Life and the Qliphoth (Dec 13, Drew's idea, Ted: "Yes, add to the 12"): a matched pair of great
# trees, "building" kinds, not walk-in. The diagrams they are named for are only a loose nod: ten lights hung in
# each crown, joined by faint threads. Same scale and silhouette, mirrored ideas:
#   tree_of_life  a broad holy tree about 11.5 m tall, crown about 10 m across. A braided trunk of pale bark whose
#                 grain glows softly (a slow swell up the wood), six great limbs and a leader under a dome of leafy
#                 clumps (classic_props' clumps and leaf sprays, the leaves faintly lit), eight roots spreading over a
#                 low mossy mound. Ten glowing orbs nestle in the crown, each under a little gold calyx on a gold
#                 stalk: one on top, three tiers of three below it, joined by gold threads of light that bow outward
#                 over the leaves, a bead of light running along each now and then. Golden motes drift up round it.
#                 Looks: Dawn gold, Silver moon, Spring blossom (green leaves, white and pink blossom), Winter white.
#   qliphoth      the same tree turned wicked: a black rope of four twisting, thorned strands with ember cracks
#                 running through the bark, six limbs and a leader that branch twice and end in hooks curling down
#                 like claws (bare; the blighted look keeps a few withered leaves), nine roots that arch up out of
#                 cracked, ember-veined ground and claw back down into it, broken slabs heaved up round them. Ten
#                 open husks hang from the hooks, dark outside, a dull red glow inside: the tiers mirrored (the lone
#                 one hangs lowest, at the front), joined by sagging threads of dull light. Ash drifts down out of
#                 the branches; a few embers rise from the cracks.
#                 Looks: Ember, Blight green, Bone-white dead, Frost-bitten.
# Everything is grown once per kind from a seeded RandomNumberGenerator (every screen grows the same tree); a look
# only changes the materials and the leaves. No particles: the motes are quads moved in their shader (MOTE_SHADER)
# from numbers baked into the mesh, the threads camera-facing ribbons (THREAD_SHADER).
# Flicker safety: every glow is under the glow threshold (0.95); the grain's swell, the orbs' and husks' breathing,
# the beads on the threads and the cracks' smoulder are all slow (0.07 to 0.15 a second) and smooth; the motes fade
# in and out over their whole 7 to 16 s lives. No faces share a plane (all grown surfaces; tools' coplanar check: 0).
# Light: one soft OmniLight (steady, no shadows, specular 0, fog 0) that skips the orbs, husks, threads and motes
# (holy_lights' FIXTURE_LAYER): warm gold under the holy crown, a low ember red at the Qliphoth's foot.
# Solid: capsules along the trunk, the big limbs and the roots (you stand on the low roots), the mound as one convex
# hull, the Qliphoth's slabs; the holy crown is classic_props' crown_collider (land on it, walk under it: its
# underside is over 4 m up). Leaves, twigs, orbs, husks and threads are not solid. Front +z, origin the foot.
extends RefCounted

const ClassicProps = preload("res://scripts/classic_props.gd")
const HL = preload("res://scripts/holy_lights.gd")
const Lamp = preload("res://scripts/lamp.gd")

const KINDS := {"tree_of_life": "Tree of Life (holy, glowing orbs)", "qliphoth": "Qliphoth (unholy tree, ember husks)"}
const LOOKS := {
	"tree_of_life": ["Dawn gold", "Silver moon", "Spring blossom", "Winter white"],
	"qliphoth": ["Ember", "Blight green", "Bone-white dead", "Frost-bitten"],
}

# Colours as seen (turned linear once, in the shaders). gs: how strongly the grain / cracks glow.
const HOLY := [
	{"bark": [Color(0.95, 0.91, 0.8), Color(0.8, 0.71, 0.53)], "glow": Color(1.0, 0.8, 0.42), "gs": 0.5, "accent": Color(0.95, 0.76, 0.36),
		"soil": [Color(0.6, 0.64, 0.34), Color(0.46, 0.5, 0.26)], "orb": Color(1.0, 0.86, 0.5), "thread": Color(1.0, 0.8, 0.42),
		"mote": Color(1.0, 0.84, 0.48), "light": Color(1.0, 0.85, 0.6), "snow": 0.0, "leafglow": 0.2,
		"leaves": [Color(1.0, 0.93, 0.66), Color(0.98, 0.85, 0.5), Color(1.0, 0.97, 0.84), Color(0.93, 0.79, 0.44)], "clump": Color(0.8, 0.67, 0.34)},
	{"bark": [Color(0.84, 0.86, 0.92), Color(0.56, 0.6, 0.7)], "glow": Color(0.72, 0.82, 1.0), "gs": 0.5, "accent": Color(0.85, 0.87, 0.92),
		"soil": [Color(0.3, 0.36, 0.44), Color(0.22, 0.26, 0.34)], "orb": Color(0.8, 0.88, 1.0), "thread": Color(0.72, 0.82, 1.0),
		"mote": Color(0.8, 0.88, 1.0), "light": Color(0.78, 0.84, 1.0), "snow": 0.0, "leafglow": 0.2,
		"leaves": [Color(0.8, 0.84, 0.97), Color(0.66, 0.7, 0.9), Color(0.9, 0.92, 1.0), Color(0.6, 0.62, 0.84)], "clump": Color(0.42, 0.46, 0.64)},
	{"bark": [Color(0.92, 0.88, 0.8), Color(0.74, 0.65, 0.54)], "glow": Color(1.0, 0.84, 0.56), "gs": 0.38, "accent": Color(0.95, 0.76, 0.36),
		"soil": [Color(0.38, 0.56, 0.22), Color(0.28, 0.44, 0.16)], "orb": Color(1.0, 0.9, 0.62), "thread": Color(1.0, 0.86, 0.55),
		"mote": Color(1.0, 0.9, 0.7), "light": Color(1.0, 0.88, 0.7), "snow": 0.0, "leafglow": 0.05,
		"leaves": [Color(0.42, 0.66, 0.22), Color(0.33, 0.58, 0.17), Color(0.52, 0.73, 0.28)], "clump": Color(0.22, 0.42, 0.11),
		"bloom": [Color(1.0, 0.8, 0.88), Color(1.0, 0.97, 0.97), Color(1.0, 0.88, 0.93)]},
	{"bark": [Color(0.96, 0.96, 0.97), Color(0.78, 0.8, 0.85)], "glow": Color(0.82, 0.9, 1.0), "gs": 0.42, "accent": Color(0.9, 0.9, 0.94),
		"soil": [Color(0.9, 0.92, 0.95), Color(0.78, 0.82, 0.88)], "orb": Color(0.85, 0.93, 1.0), "thread": Color(0.82, 0.9, 1.0),
		"mote": Color(0.9, 0.95, 1.0), "light": Color(0.86, 0.9, 1.0), "snow": 0.85, "leafglow": 0.1,
		"leaves": [Color(0.95, 0.97, 1.0), Color(0.84, 0.9, 0.97), Color(1.0, 1.0, 1.0), Color(0.78, 0.85, 0.94)], "clump": Color(0.66, 0.71, 0.8)},
]
const WICKED := [
	{"bark": [Color(0.13, 0.11, 0.1), Color(0.22, 0.17, 0.14)], "glow": Color(1.0, 0.38, 0.1), "gs": 0.62, "accent": Color(0.09, 0.07, 0.06),
		"soil": [Color(0.2, 0.16, 0.14), Color(0.12, 0.1, 0.09)], "husk": Color(0.24, 0.13, 0.09), "inner": Color(0.95, 0.24, 0.07),
		"thread": Color(0.85, 0.22, 0.06), "ash": Color(0.32, 0.3, 0.29), "ember": Color(1.0, 0.42, 0.12), "light": Color(1.0, 0.36, 0.12), "snow": 0.0},
	{"bark": [Color(0.13, 0.14, 0.1), Color(0.23, 0.25, 0.15)], "glow": Color(0.58, 0.95, 0.2), "gs": 0.55, "accent": Color(0.1, 0.1, 0.07),
		"soil": [Color(0.22, 0.24, 0.14), Color(0.14, 0.15, 0.1)], "husk": Color(0.22, 0.26, 0.11), "inner": Color(0.5, 0.88, 0.16),
		"thread": Color(0.5, 0.85, 0.18), "ash": Color(0.24, 0.27, 0.18), "ember": Color(0.6, 0.95, 0.25), "light": Color(0.58, 0.95, 0.32), "snow": 0.0,
		"leaves": [Color(0.2, 0.24, 0.08), Color(0.3, 0.31, 0.1), Color(0.15, 0.17, 0.07), Color(0.36, 0.32, 0.12)]},
	{"bark": [Color(0.86, 0.82, 0.72), Color(0.6, 0.55, 0.46)], "glow": Color(0.8, 0.16, 0.08), "gs": 0.5, "accent": Color(0.3, 0.26, 0.22),
		"soil": [Color(0.56, 0.52, 0.46), Color(0.42, 0.38, 0.33)], "husk": Color(0.78, 0.72, 0.6), "inner": Color(0.85, 0.18, 0.08),
		"thread": Color(0.8, 0.2, 0.1), "ash": Color(0.62, 0.6, 0.57), "ember": Color(0.95, 0.3, 0.12), "light": Color(0.95, 0.4, 0.26), "snow": 0.0},
	{"bark": [Color(0.13, 0.15, 0.21), Color(0.24, 0.28, 0.36)], "glow": Color(0.5, 0.78, 1.0), "gs": 0.5, "accent": Color(0.12, 0.13, 0.17),
		"soil": [Color(0.3, 0.33, 0.4), Color(0.2, 0.22, 0.28)], "husk": Color(0.26, 0.28, 0.36), "inner": Color(0.9, 0.22, 0.08),
		"thread": Color(0.85, 0.24, 0.1), "ash": Color(0.86, 0.9, 0.96), "ember": Color(0.6, 0.82, 1.0), "light": Color(0.62, 0.78, 1.0), "snow": 0.75},
]

const TRUNK_TOP := 4.9      # where the holy trunk gives way to its limbs
const Q_TOP := 5.0          # the Qliphoth's
const MOUND_R := 4.3        # the holy mound (a dome, MOUND_H high)
const MOUND_H := 0.45
const GROUND_R := 4.1       # the Qliphoth's cracked ground
const GROUND_H := 0.24
const CROWN_C := Vector3(0, 7.6, 0)   # the middle of the holy crown (the orbs sit round it)
const Q_CROWN_C := Vector3(0, 8.3, 0)
const ORB_R := 0.36

static var _cache := {}


# ---------------------------------------------------------------- a mesh builder with its own normals and UVs

# Grown surfaces carry UV (x: round the wood 0..1, y: metres along it) for the grain, and a raw COLOR of numbers:
# r shade, g how much its seams glow, b 1 = the accent (gold stalks and calyxes, thorns), a a phase (orbs, husks).
class Geo:
	var pos := PackedVector3Array()
	var nrm := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()

	func vert(p: Vector3, n: Vector3, t: Vector2, c: Color, t2 := Vector2.ZERO) -> int:
		pos.append(p)
		nrm.append(n)
		uv.append(t)
		uv2.append(t2)
		col.append(c)
		return pos.size() - 1

	# A triangle facing `out` (Godot's front faces wind clockwise seen from the front).
	func tri(a: int, b: int, c: int, out: Vector3) -> void:
		if (pos[b] - pos[a]).cross(pos[c] - pos[a]).dot(out) > 0.0:
			idx.append(a)
			idx.append(c)
			idx.append(b)
		else:
			idx.append(a)
			idx.append(b)
			idx.append(c)

	func mesh() -> ArrayMesh:
		var m := ArrayMesh.new()
		if idx.is_empty():
			return m
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = pos
		arr[Mesh.ARRAY_NORMAL] = nrm
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_TEX_UV2] = uv2
		arr[Mesh.ARRAY_COLOR] = col
		arr[Mesh.ARRAY_INDEX] = idx
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m


# A grid of points (rows of the same length; `closed`: each row goes all the way round) as a smooth surface.
# cen[i] is a point the faces of row i look away from; cols[i][j] each point's numbers; vs[i] the row's UV y.
static func _grid(g: Geo, rows: Array, cen: Array, closed: bool, cols: Array, vs: Array) -> void:
	var nr := rows.size()
	var nc: int = (rows[0] as Array).size()
	var normals := []
	for i in nr:
		var row: Array = rows[i]
		var nrow := []
		for j in nc:
			var jm := (j - 1 + nc) % nc if closed else maxi(j - 1, 0)
			var jp := (j + 1) % nc if closed else mini(j + 1, nc - 1)
			var p: Vector3 = row[j]
			var du: Vector3 = (row[jp] as Vector3) - (row[jm] as Vector3)
			var dv: Vector3 = (rows[mini(i + 1, nr - 1)][j] as Vector3) - (rows[maxi(i - 1, 0)][j] as Vector3)
			var n := du.cross(dv)
			var out: Vector3 = p - (cen[i] as Vector3)
			if out.length_squared() < 1e-8:   # (a tip: away from the row before it)
				out = p - (cen[i - 1] if i > 0 else cen[mini(i + 1, nr - 1)])
			if n.length_squared() < 1e-10:
				n = out
			if n.dot(out) < 0.0:
				n = -n
			nrow.append(n.normalized() if n.length_squared() > 1e-12 else Vector3.UP)
		normals.append(nrow)
	var cols_n := nc + 1 if closed else nc
	var base := g.pos.size()
	for i in nr:
		for j in cols_n:
			var jj := j % nc
			var u := float(j) / nc if closed else float(j) / maxf(nc - 1, 1)
			g.vert(rows[i][jj], normals[i][jj], Vector2(u, vs[i]), cols[i][jj])
	for i in nr - 1:
		var c0: Vector3 = ((cen[i] as Vector3) + (cen[i + 1] as Vector3)) * 0.5
		for j in cols_n - 1:
			var a := base + i * cols_n + j
			var b := base + (i + 1) * cols_n + j
			var c := b + 1
			var d := a + 1
			var out: Vector3 = (g.pos[a] + g.pos[c]) * 0.5 - c0
			if out.length_squared() < 1e-10:
				out = g.nrm[a] + g.nrm[c]
			g.tri(a, b, c, out)
			g.tri(a, c, d, out)


# A tube along pts, radius per point. o: "lump" (knots and swellings), "twist" (spiral ridges), "seed".
static func _tube(g: Geo, pts: Array, radii: Array, sides: int, data: Color, o := {}) -> void:
	var lump: float = o.get("lump", 0.0)
	var twist: float = o.get("twist", 0.0)
	var seed: float = o.get("seed", 0.0)
	var n := pts.size()
	var rows := []
	var cols := []
	var vs := []
	var side := Vector3.RIGHT
	var along := 0.0
	for i in n:
		var t: Vector3
		if i == 0:
			t = ((pts[1] as Vector3) - (pts[0] as Vector3)).normalized()
		elif i == n - 1:
			t = ((pts[i] as Vector3) - (pts[i - 1] as Vector3)).normalized()
		else:
			t = ((pts[i + 1] as Vector3) - (pts[i - 1] as Vector3)).normalized()
		if i > 0:
			along += (pts[i] as Vector3).distance_to(pts[i - 1])
		side = side - t * side.dot(t)
		if side.length() < 0.01:
			side = t.cross(Vector3.FORWARD if absf(t.z) < 0.9 else Vector3.RIGHT)
		side = side.normalized()
		var up := t.cross(side)
		var row := []
		var crow := []
		for j in sides:
			var a := TAU * j / sides
			var bump := 0.55 * sin(a * 3.0 + seed + along * 1.3) + 0.35 * sin(a * 5.0 - seed * 1.7 + along * 2.9)
			var ridge := sin(a * 4.0 + along * 2.4 + seed)
			var r: float = float(radii[i]) * (1.0 + lump * bump) * (1.0 + twist * ridge)
			row.append((pts[i] as Vector3) + (side * cos(a) + up * sin(a)) * r)
			var sh := clampf(0.86 + 0.14 * bump + 0.12 * twist / maxf(twist, 0.001) * ridge * signf(twist), 0.6, 1.0)
			crow.append(Color(data.r * sh, data.g, data.b, data.a))
		rows.append(row)
		cols.append(crow)
		vs.append(along + seed * 3.0)
	_grid(g, rows, pts, true, cols, vs)


# A lathe round the axis `ax` through `at`: prof = [[radius, height], ...] from one end to the other.
static func _lathe(g: Geo, at: Vector3, ax: Vector3, prof: Array, sides: int, data: Color, rad := Callable()) -> void:
	ax = ax.normalized()
	var s := ax.cross(Vector3.RIGHT if absf(ax.x) < 0.9 else Vector3.BACK).normalized()
	var u := ax.cross(s)
	var rows := []
	var cen := []
	var cols := []
	var vs := []
	for i in prof.size():
		var r: float = prof[i][0]
		var h: float = prof[i][1]
		var row := []
		var crow := []
		for j in sides:
			var a := TAU * j / sides
			var rr := r * (float(rad.call(i, a)) if rad.is_valid() else 1.0)
			row.append(at + ax * h + (s * cos(a) + u * sin(a)) * rr)
			crow.append(data)
		rows.append(row)
		cols.append(crow)
		cen.append(at + ax * h)
		vs.append(h)
	_grid(g, rows, cen, true, cols, vs)


static func _bez(a: Vector3, b: Vector3, c: Vector3, d: Vector3, t: float) -> Vector3:
	var s := 1.0 - t
	return a * s * s * s + b * 3.0 * s * s * t + c * 3.0 * s * t * t + d * t * t * t


# A point (and the radius there) a share t of the way along a path.
static func _along(pts: Array, t: float) -> Vector3:
	var f := clampf(t, 0.0, 1.0) * (pts.size() - 1)
	var k := mini(int(f), pts.size() - 2)
	return (pts[k] as Vector3).lerp(pts[k + 1], f - k)


static func _rad(radii: Array, t: float) -> float:
	var f := clampf(t, 0.0, 1.0) * (radii.size() - 1)
	var k := mini(int(f), radii.size() - 2)
	return lerpf(radii[k], radii[k + 1], f - k)


# Capsules along a trunk, limb or root (every `step` points), `k` of its radius, while it is at least `min_r`.
static func _bones(bones: Array, pts: Array, radii: Array, k: float, min_r: float, step := 2) -> void:
	var i := 0
	while i < pts.size() - 1:
		var j := mini(i + step, pts.size() - 1)
		var r := minf(radii[i], radii[j]) * k
		if r < min_r:
			return
		bones.append([pts[i], pts[j], r])
		i = j


# A thorn: a bent cone from `at` along `out`.
static func _thorn(g: Geo, at: Vector3, out: Vector3, length: float, r: float, bend: Vector3) -> void:
	_tube(g, [at - out * r * 0.6, at + out * length * 0.45 + bend * length * 0.12, at + out * length + bend * length * 0.35],
			[r, r * 0.45, 0.0], 5, Color(1, 0, 1, 1))


static func _mound_y(rr: float, r0: float, h: float) -> float:
	return h * (1.0 - pow(minf(rr / r0, 1.0), 2.0))


# A low dome of ground, rim just under 0 (holy: the mossy mound; unholy: the cracked ground).
static func _mound(g: Geo, r0: float, h: float, pts: PackedVector3Array) -> void:
	var rings := 10
	var sides := 56
	var rows := []
	var cen := []
	var cols := []
	var vs := []
	for i in rings + 1:
		var rr := r0 * (1.0 - float(i) / rings)
		var row := []
		var crow := []
		for j in sides:
			var a := TAU * j / sides
			var wob := 1.0 + 0.05 * sin(a * 3.0 + 1.0) + 0.03 * sin(a * 7.0 + 2.0)
			var p := Vector3(cos(a) * rr * wob, _mound_y(rr, r0, h) - 0.03 * (1.0 - float(i) / rings), sin(a) * rr * wob)
			row.append(p)
			crow.append(Color(0.9 + 0.1 * sin(a * 5.0 + i), 0, 0, 1))
			pts.append(p)
		rows.append(row)
		cols.append(crow)
		cen.append(Vector3(0, -30, 0))   # (faces look up)
		vs.append(0.0)
	_grid(g, rows, cen, true, cols, vs)


# ---------------------------------------------------------------- the holy tree

static func _build_holy() -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7311
	var bark := Geo.new()
	var glow := Geo.new()
	var ground := Geo.new()
	var bones := []
	var hulls := []
	# the trunk: a core and three strands braided round it
	var core := []
	var crad := []
	var N := 16
	for k in N + 1:
		var t := float(k) / N
		core.append(Vector3(0.16 * sin(t * 2.6), lerpf(-0.3, TRUNK_TOP, t), 0.12 * sin(t * 1.9 + 1.0)))
		crad.append(0.4 + 0.12 * (1.0 - t) + 0.5 * pow(1.0 - t, 5.0))
	_tube(bark, core, crad, 16, Color(1, 0.9, 0, 1), {"lump": 0.05, "seed": 1.0})
	_bones(bones, core, crad, 1.02, 0.1)
	for s in 3:
		var pts := []
		var rr := []
		for k in 29:
			var t := k / 28.0
			var c := _along(core, t)
			var r := _rad(crad, t)
			var phi := s * TAU / 3.0 + t * TAU * 0.85
			pts.append(c + Vector3(cos(phi), 0, sin(phi)) * r * 0.62 * (1.0 - 0.55 * smoothstep(0.82, 1.0, t)))
			rr.append(r * 0.5 * (1.0 - 0.4 * smoothstep(0.8, 1.0, t)))
		_tube(bark, pts, rr, 10, Color(1, 1, 0, 1), {"lump": 0.05, "seed": 3.0 + s * 2.0})
	# six great limbs and a leader
	var limbs := []   # [pts, radii]
	for k in 6:
		var a := k * TAU / 6.0 + 0.3 + rng.randf_range(-0.15, 0.15)
		var out := Vector3(cos(a), 0, sin(a))
		var start := _along(core, 0.84 + 0.03 * (k % 3))
		var end := out * 3.1 + Vector3.UP * (6.8 + rng.randf_range(-0.3, 0.4))
		var pts := []
		var rr := []
		for m in 12:
			var t := m / 11.0
			pts.append(_bez(start, start + out * 0.7 + Vector3.UP * 0.9, start + out * 1.9 + Vector3.UP * 1.8, end, t))
			rr.append(lerpf(0.32, 0.11, t))
		_tube(bark, pts, rr, 11, Color(0.95, 0.85, 0, 1), {"lump": 0.05, "seed": float(k)})
		_bones(bones, pts, rr, 0.92, 0.16)
		limbs.append([pts, rr])
	var lead := []
	var lrad := []
	var ls := _along(core, 0.96)
	var le := Vector3(0.15, 9.2, -0.1)
	for m in 12:
		var t := m / 11.0
		lead.append(_bez(ls, ls + Vector3.UP * 1.3, le - Vector3.UP * 1.1 + Vector3(0.2, 0, 0), le, t))
		lrad.append(lerpf(0.34, 0.1, t))
	_tube(bark, lead, lrad, 11, Color(0.95, 0.85, 0, 1), {"lump": 0.05, "seed": 9.0})
	_bones(bones, lead, lrad, 0.92, 0.16)
	limbs.append([lead, lrad])
	# the crown: a dome of leafy clumps, each on its own branch off the nearest limb
	var spots := [[Vector3(0, 9.7, 0), 1.55]]
	var rings := [[6, 2.3, 9.2, 1.45, 15.0], [9, 3.25, 8.1, 1.4, 0.0], [10, 3.4, 6.8, 1.25, 20.0], [7, 2.7, 5.8, 1.0, 30.0]]
	for ring: Array in rings:
		for k in int(ring[0]):
			var a := deg_to_rad(float(ring[4]) + 360.0 * k / float(ring[0]) + rng.randf_range(-6.0, 6.0))
			var rr: float = float(ring[1]) + rng.randf_range(-0.25, 0.25)
			spots.append([Vector3(cos(a) * rr, float(ring[2]) + rng.randf_range(-0.25, 0.25), sin(a) * rr), float(ring[3]) + rng.randf_range(-0.1, 0.1)])
	for sp: Array in spots:
		var c: Vector3 = sp[0]
		var best := [INF, Vector3.ZERO, 0.1]
		for lb: Array in limbs:
			var lp: Array = lb[0]
			for m in range(5, lp.size()):
				var d := (lp[m] as Vector3).distance_to(c)
				if d < float(best[0]):
					best = [d, lp[m], float(lb[1][m])]
		var at: Vector3 = best[1]
		var end: Vector3 = c - (c - at).normalized() * float(sp[1]) * 0.3
		var length := at.distance_to(end)
		var mid := at.lerp(end, 0.5) + Vector3.UP * length * 0.12
		var pts := []
		var rr := []
		for m in 8:
			var t := m / 7.0
			pts.append(at.lerp(mid, t).lerp(mid.lerp(end, t), t))
			rr.append(lerpf(minf(float(best[2]) * 0.8, 0.15), 0.035, t))
		_tube(bark, pts, rr, 7, Color(0.9, 0.6, 0, 1), {"lump": 0.04, "seed": c.x})
	# eight roots over the mound
	for k in 8:
		var a := k * TAU / 8.0 + 0.2 + rng.randf_range(-0.2, 0.2)
		var d := Vector3(cos(a), 0, sin(a))
		var side := d.cross(Vector3.UP)
		var reach := 3.45 + rng.randf_range(-0.3, 0.3)
		var pts := []
		var rr := []
		for m in 11:
			var t := m / 10.0
			var dist := lerpf(0.3, reach, t)
			var r := lerpf(0.36, 0.06, pow(t, 0.7))
			var y := _mound_y(dist, MOUND_R, MOUND_H) + r * 0.3 + 0.22 * (1.0 - t) * (1.0 - t) - 0.14 * smoothstep(0.8, 1.0, t)
			pts.append(d * dist + side * 0.28 * sin(t * 4.0 + k) * t + Vector3.UP * y)
			rr.append(r)
		_tube(bark, pts, rr, 9, Color(0.92, 0.75, 0, 1), {"lump": 0.07, "seed": 20.0 + k})
		_bones(bones, pts, rr, 0.85, 0.06)
	# the orbs: one on top, three tiers of three, nestled into the outside of the crown
	var slots := [[0.0, 90.0], [0.0, 45.0], [120.0, 45.0], [240.0, 45.0], [60.0, 8.0], [180.0, 8.0], [300.0, 8.0],
			[0.0, -32.0], [120.0, -32.0], [240.0, -32.0]]
	var orbs := []
	for sl: Array in slots:
		var az := deg_to_rad(float(sl[0]) + 90.0)   # (az 0 faces the front, +z)
		var el := deg_to_rad(float(sl[1]))
		var dir := Vector3(cos(el) * cos(az), sin(el), cos(el) * sin(az))
		var s := 7.0   # (from outside in: the crown is hollow, a shell of clumps)
		while s > 1.0:
			var p := CROWN_C + dir * s
			var clear := INF
			for sp: Array in spots:
				clear = minf(clear, p.distance_to(sp[0]) - float(sp[1]))
			if clear < 0.5:
				break
			s -= 0.05
		orbs.append(CROWN_C + dir * s)
	for i in orbs.size():
		var o: Vector3 = orbs[i]
		var prof := []
		for k in 13:
			var e := -PI * 0.5 + PI * k / 12.0
			prof.append([cos(e) * ORB_R, sin(e) * ORB_R])
		_lathe(glow, o, Vector3.UP, prof, 24, Color(1, 0, 0, float(i) / orbs.size()))
		# a gold calyx over it, and a gold stalk up into the leaves (the top one sits in its calyx like a cup)
		var top := i == 0
		_lathe(bark, o, Vector3.DOWN if top else Vector3.UP, [[0.258, 0.274], [0.218, 0.314], [0.134, 0.358], [0.036, 0.379]], 18, Color(1, 0, 1, 1),
				func(_i: int, a: float) -> float: return 1.0 + 0.1 * sin(a * 6.0) * (1.0 if _i == 0 else 0.3))
		if not top:
			var into := (CROWN_C - o).normalized()
			_tube(bark, [o + Vector3.UP * 0.35, o + Vector3.UP * 0.65 + into * 0.2, o + Vector3.UP * 0.95 + into * 0.8],
					[0.034, 0.026, 0.017], 6, Color(1, 0, 1, 1))
	# threads of light between them, bowing out over the leaves
	var links := [[0, 1], [0, 2], [0, 3], [1, 4], [2, 4], [2, 5], [3, 5], [3, 6], [1, 6],
			[4, 7], [4, 8], [5, 8], [5, 9], [6, 9], [6, 7], [1, 7], [2, 8], [3, 9]]
	var threads := Geo.new()
	for li in links.size():
		var a: Vector3 = orbs[links[li][0]]
		var b: Vector3 = orbs[links[li][1]]
		var da := (a - CROWN_C)
		var db := (b - CROWN_C)
		var pts := []
		for m in 25:
			var t := m / 24.0
			var dir := da.normalized().slerp(db.normalized(), t)
			pts.append(CROWN_C + dir * (lerpf(da.length(), db.length(), t) + 0.4 * sin(PI * t)))
		_ribbon(threads, pts, float(li) * 0.137)
	# the ground
	var mpts := PackedVector3Array()
	_mound(ground, MOUND_R, MOUND_H, mpts)
	hulls.append(mpts)
	# drifting golden motes, in and under the crown
	var motes := Geo.new()
	for i in 44:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 4.6
		var at := Vector3(cos(a) * r, rng.randf_range(0.4, 8.2), sin(a) * r)
		_mote(motes, at, rng.randf(), 1.0 / rng.randf_range(8.0, 15.0), rng.randf_range(1.2, 2.6) / 4.0, rng.randf_range(0.15, 0.4),
				rng.randf_range(0.55, 0.85), rng.randf_range(0.6, 1.0))
	return {"bark": bark.mesh(), "glow": glow.mesh(), "ground": ground.mesh(), "threads": threads.mesh(), "motes": motes.mesh(),
			"spots": spots, "bones": bones, "hulls": hulls, "light": Vector3(0, 5.2, 0)}


# ---------------------------------------------------------------- the Qliphoth

const HOOK := [0.15, 0.45, 0.7]   # how hard each order of branch curls down at its end


static func _claw(g: Geo, rng: RandomNumberGenerator, start: Vector3, dir: Vector3, length: float, r0: float, depth: int,
		tips: Array, bones: Array) -> void:
	var n: int = [9, 7, 6][depth]
	var pts := [start]
	var radii := [r0]
	var d := dir.normalized()
	var p := start
	var r_end: float = [r0 * 0.3, r0 * 0.2, 0.008][depth]
	for k in n:
		var t := float(k + 1) / n
		var hook := smoothstep(0.45, 1.0, t)
		d = (d + Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(-0.06, 0.06), rng.randf_range(-0.2, 0.2)) + Vector3.DOWN * hook * float(HOOK[depth])).normalized()
		p += d * length / n
		pts.append(p)
		radii.append(lerpf(r0, r_end, pow(t, 0.9)))
	_tube(g, pts, radii, [10, 7, 5][depth], Color(0.85, 0.9 if depth < 2 else 0.45, 0, 1), {"lump": 0.07, "twist": 0.08 if depth < 2 else 0.0, "seed": rng.randf() * 10.0})
	if depth == 0:
		_bones(bones, pts, radii, 0.9, 0.14)
	if depth < 2:   # thorns, hooked back toward the trunk
		var count := int(length * (3.0 if depth == 0 else 2.2))
		for i in count:
			var t := (i + 0.5) / count * 0.85
			var at := _along(pts, t)
			var tang := (_along(pts, t + 0.02) - _along(pts, maxf(t - 0.02, 0.0))).normalized()
			var out := tang.cross(Vector3.UP if absf(tang.y) < 0.9 else Vector3.RIGHT).normalized().rotated(tang, i * 2.4 + rng.randf())
			var r := _rad(radii, t)
			_thorn(g, at + out * r * 0.8, (out - tang * 0.35).normalized(), rng.randf_range(0.1, 0.2) * (1.0 if depth == 0 else 0.7), maxf(r * 0.35, 0.02), -tang)
		var kids := 3
		for c in kids:
			var t := 0.35 + 0.45 * (c + rng.randf_range(0.1, 0.9)) / kids
			var at := _along(pts, t)
			var tang := (_along(pts, t + 0.03) - _along(pts, t - 0.03)).normalized()
			var side := tang.cross(Vector3.UP)
			if side.length() < 0.1:
				side = Vector3.RIGHT
			side = side.normalized().rotated(tang, rng.randf_range(-0.6, 0.6)) * (1.0 if c % 2 == 0 else -1.0)
			var cdir := (tang * 0.55 + side * 0.8 + Vector3.UP * 0.6).normalized()
			_claw(g, rng, at, cdir, length * rng.randf_range(0.45, 0.6), _rad(radii, t) * 0.72, depth + 1, tips, bones)
	if depth >= 1:
		tips.append([pts[pts.size() - 1], ((pts[pts.size() - 1] as Vector3) - (pts[pts.size() - 2] as Vector3)).normalized(), depth])


static func _build_wicked() -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6613
	var bark := Geo.new()
	var glow := Geo.new()
	var ground := Geo.new()
	var bones := []
	var hulls := []
	# the trunk: four strands twisting tightly round a core, thorned
	var core := []
	var crad := []
	var N := 18
	for k in N + 1:
		var t := float(k) / N
		core.append(Vector3(0.28 * sin(t * 3.1), lerpf(-0.3, Q_TOP, t), 0.2 * sin(t * 2.3 + 2.0)))
		crad.append(0.36 + 0.1 * (1.0 - t) + 0.5 * pow(1.0 - t, 5.0))
	_tube(bark, core, crad.map(func(r: float) -> float: return r * 0.72), 14, Color(0.8, 1, 0, 1), {"lump": 0.1, "seed": 2.0})
	_bones(bones, core, crad, 0.95, 0.1)
	for s in 4:
		var pts := []
		var rr := []
		for k in 33:
			var t := k / 32.0
			var c := _along(core, t)
			var r := _rad(crad, t)
			var phi := s * TAU / 4.0 + t * TAU * 1.5 + 0.35 * sin(t * 7.0 + s)
			pts.append(c + Vector3(cos(phi), 0, sin(phi)) * r * 0.64 * (1.0 - 0.5 * smoothstep(0.85, 1.0, t)))
			rr.append(r * 0.4 * (1.0 - 0.3 * smoothstep(0.8, 1.0, t)))
		_tube(bark, pts, rr, 10, Color(0.85, 1, 0, 1), {"lump": 0.08, "twist": 0.1, "seed": 5.0 + s * 2.0})
		for k in 9:
			var t := 0.12 + 0.8 * (k + rng.randf()) / 9.0
			var at := _along(pts, t)
			var out := at - _along(core, t)
			out.y = 0.0
			out = out.normalized()
			_thorn(bark, at + out * _rad(rr, t) * 0.7, (out + Vector3.DOWN * rng.randf_range(-0.3, 0.4)).normalized(), rng.randf_range(0.14, 0.26),
					0.045, Vector3.UP)
	# six limbs and a leader, each branching twice and ending in hooks
	var tips := []
	for k in 6:
		var a := k * TAU / 6.0 + 0.5 + rng.randf_range(-0.15, 0.15)
		var out := Vector3(cos(a), 0, sin(a))
		_claw(bark, rng, _along(core, 0.78 + 0.05 * (k % 3)), out * 1.1 + Vector3.UP * 0.85, 5.3, 0.28, 0, tips, bones)
	_claw(bark, rng, _along(core, 0.97), Vector3(0.1, 1, -0.05), 5.4, 0.3, 0, tips, bones)
	# nine roots arching out of the ground and clawing back into it
	for k in 9:
		var a := k * TAU / 9.0 + rng.randf_range(-0.18, 0.18)
		var d := Vector3(cos(a), 0, sin(a))
		var side := d.cross(Vector3.UP)
		var reach := 3.35 + rng.randf_range(-0.25, 0.3)
		var pts := []
		var rr := []
		for m in 13:
			var t := m / 12.0
			var dist := lerpf(0.25, reach, t)
			var r := lerpf(0.3, 0.02, pow(t, 0.8))
			var arch := 0.62 * sin(PI * minf(t / 0.8, 1.0)) * (1.0 - 0.45 * t)
			var y := _mound_y(dist, GROUND_R, GROUND_H) + arch + r * 0.2 - 0.35 * smoothstep(0.75, 1.0, t)
			pts.append(d * dist + side * 0.22 * sin(t * 5.0 + k * 1.7) * t + Vector3.UP * y)
			rr.append(r)
		_tube(bark, pts, rr, 9, Color(0.85, 0.8, 0, 1), {"lump": 0.12, "twist": 0.06, "seed": 30.0 + k})
		_bones(bones, pts, rr, 0.85, 0.05)
		for i in 3:   # a few thorns on the knuckles
			var t := 0.22 + 0.18 * i + rng.randf_range(0.0, 0.06)
			var at := _along(pts, t)
			_thorn(bark, at + Vector3.UP * _rad(rr, t) * 0.7, (Vector3.UP + side * rng.randf_range(-0.6, 0.6) - d * 0.3).normalized(),
					rng.randf_range(0.1, 0.17), 0.035, -d)
	# the husks: ten open pods hanging from hook tips, the tiers mirrored (the lone one lowest, at the front)
	var slots := [[0.0, -55.0, 4.8], [0.0, -25.0, 4.9], [120.0, -25.0, 4.9], [240.0, -25.0, 4.9], [60.0, 8.0, 4.8], [180.0, 8.0, 4.8],
			[300.0, 8.0, 4.8], [0.0, 40.0, 4.0], [120.0, 40.0, 4.0], [240.0, 40.0, 4.0]]
	var husks := []
	var used := {}
	for sl: Array in slots:
		var az := deg_to_rad(float(sl[0]) + 90.0)
		var el := deg_to_rad(float(sl[1]))
		var want := Q_CROWN_C + Vector3(cos(el) * cos(az), sin(el), cos(el) * sin(az)) * float(sl[2])
		var best := -1
		var bd := INF
		for i in tips.size():
			var tp: Vector3 = tips[i][0]
			if used.has(i) or tp.y < 5.0 or (tips[i][1] as Vector3).y > -0.2:
				continue
			var dd := tp.distance_to(want)
			if dd < bd:
				bd = dd
				best = i
		if best >= 0:
			used[best] = true
			husks.append(tips[best][0])
	for i in husks.size():
		_husk(glow, husks[i], float(i) / husks.size(), rng)
	var links := [[0, 1], [0, 2], [0, 3], [1, 4], [2, 4], [2, 5], [3, 5], [3, 6], [1, 6],
			[4, 7], [4, 8], [5, 8], [5, 9], [6, 9], [6, 7], [1, 7], [2, 8], [3, 9]]
	var threads := Geo.new()
	for li in links.size():
		if int(links[li][1]) >= husks.size():
			continue
		var a: Vector3 = (husks[links[li][0]] as Vector3) + Vector3.DOWN * 0.62
		var b: Vector3 = (husks[links[li][1]] as Vector3) + Vector3.DOWN * 0.62
		var pts := []
		var sag := 0.18 * a.distance_to(b)
		for m in 25:
			var t := m / 24.0
			pts.append(a.lerp(b, t) + Vector3.DOWN * sag * sin(PI * t))
		_ribbon(threads, pts, float(li) * 0.137)
	# the cracked ground, and slabs heaved up round the roots
	var gpts := PackedVector3Array()
	_mound(ground, GROUND_R, GROUND_H, gpts)
	hulls.append(gpts)
	for i in 13:
		var a := i * TAU / 13.0 + rng.randf_range(0.0, 0.4)
		var dist := rng.randf_range(1.5, 3.6)
		var c := Vector3(cos(a) * dist, _mound_y(dist, GROUND_R, GROUND_H) - 0.02, sin(a) * dist)
		var w := rng.randf_range(0.45, 0.8)
		var tilt := Basis(Vector3(-sin(a), 0, cos(a)), deg_to_rad(rng.randf_range(10.0, 24.0))).rotated(Vector3.UP, rng.randf() * 0.3)
		hulls.append(_slab(ground, c, w, rng.randf_range(0.09, 0.14), tilt, rng))
	# ash falling out of the branches, embers rising from the cracks
	var ash := Geo.new()
	for i in 48:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 4.4
		var at := Vector3(cos(a) * r, rng.randf_range(0.8, 4.0), sin(a) * r)
		_mote(ash, at, rng.randf(), 1.0 / rng.randf_range(10.0, 16.0), rng.randf_range(2.8, 3.9) / 4.0, rng.randf_range(0.25, 0.6),
				rng.randf_range(0.35, 0.55), rng.randf_range(0.55, 0.9))
	var embers := Geo.new()
	for i in 16:
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.8, 3.4)
		var at := Vector3(cos(a) * r, _mound_y(r, GROUND_R, GROUND_H) + 0.05, sin(a) * r)
		_mote(embers, at, rng.randf(), 1.0 / rng.randf_range(7.0, 12.0), rng.randf_range(1.4, 2.8) / 4.0, rng.randf_range(0.1, 0.3),
				rng.randf_range(0.3, 0.45), rng.randf_range(0.6, 1.0))
	# (the blighted look's withered leaves: at the hook tips)
	var leaf_spots := []
	for tp: Array in tips:
		if int(tp[2]) == 2:
			leaf_spots.append([(tp[0] as Vector3) - (tp[1] as Vector3) * 0.25, 0.32])
	return {"bark": bark.mesh(), "glow": glow.mesh(), "ground": ground.mesh(), "threads": threads.mesh(), "motes": ash.mesh(),
			"embers": embers.mesh(), "spots": leaf_spots, "bones": bones, "hulls": hulls, "light": Vector3(0, 2.4, 0), "husks": husks}


# An open husk hanging from `top`: a solid cap, then five petals parting toward the mouth at the bottom, flared a
# little and curled; dark outside, its inside glowing (ORB_SHADER, husk: the back faces). COLOR r: how deep inside.
static func _husk(g: Geo, top: Vector3, phase: float, rng: RandomNumberGenerator) -> void:
	var L := 0.86
	var turn := rng.randf() * TAU
	var shape := func(s: float) -> float: return 0.33 * sin(PI * (0.06 + 0.8 * s)) + 0.02
	# the cap: s 0 .. 0.22, all the way round
	var prof := []
	for k in 5:
		var s := 0.22 * k / 4.0
		prof.append([shape.call(s) if k > 0 else 0.015, -s * L])
	var rows := []
	var cen := []
	var cols := []
	var vs := []
	for i in prof.size():
		var row := []
		var crow := []
		for j in 16:
			var a := TAU * j / 16.0 + turn
			row.append(top + Vector3(cos(a) * float(prof[i][0]), float(prof[i][1]), sin(a) * float(prof[i][0])))
			crow.append(Color(1.0, 0, 0, phase))
		rows.append(row)
		cols.append(crow)
		cen.append(top + Vector3(0, float(prof[i][1]), 0))
		vs.append(-float(prof[i][1]))
	_grid(g, rows, cen, true, cols, vs)
	# the petals
	for p in 5:
		var a0 := TAU * p / 5.0 + turn
		var rows2 := []
		var cen2 := []
		var cols2 := []
		var vs2 := []
		for i in 9:
			var s := 0.22 + 0.78 * i / 8.0
			var open := 0.62 * smoothstep(0.22, 1.0, s)   # (the gap between petals widens toward the mouth)
			var half := PI / 5.0 * (1.0 - open)
			var flare := 1.0 + 0.9 * pow((s - 0.22) / 0.78, 1.6)
			var r: float = float(shape.call(s)) * flare
			var row := []
			var crow := []
			for j in 5:
				var a := a0 - half + 2.0 * half * j / 4.0
				var curl := 0.05 * sin(PI * j / 4.0) * (s - 0.22)   # (each petal cupped)
				row.append(top + Vector3(cos(a) * (r + curl), -s * L, sin(a) * (r + curl)))
				crow.append(Color(clampf(1.15 - s, 0.25, 1.0), 0, 0, phase))
			rows2.append(row)
			cols2.append(crow)
			cen2.append(top + Vector3(0, -s * L, 0))
			vs2.append(s * L)
		_grid(g, rows2, cen2, false, cols2, vs2)


# A heaved-up slab of cracked ground: an irregular six-sided plate `th` thick, tilted. Returns its hull points.
static func _slab(g: Geo, c: Vector3, w: float, th: float, bas: Basis, rng: RandomNumberGenerator) -> PackedVector3Array:
	var top := []
	for k in 6:
		var a := TAU * k / 6.0 + rng.randf_range(-0.25, 0.25)
		top.append(c + bas * (Vector3(cos(a), 0, sin(a)) * w * rng.randf_range(0.6, 1.0)))
	var down := bas.y * -th
	var hull := PackedVector3Array()
	var data := Color(0.85, 0, 0, 1)
	var cen := c + down * 0.5
	# top
	var up := bas.y
	var tc := g.vert(c + up * 0.01, up, Vector2.ZERO, data)
	var tops := []
	for k in 6:
		tops.append(g.vert(top[k], up, Vector2.ZERO, data))
		hull.append(top[k])
		hull.append((top[k] as Vector3) + down)
	for k in 6:
		g.tri(tc, tops[k], tops[(k + 1) % 6], up)
	# sides
	for k in 6:
		var a: Vector3 = top[k]
		var b: Vector3 = top[(k + 1) % 6]
		var n := (b - a).cross(down).normalized()
		if n.dot((a + b) * 0.5 - cen) < 0.0:
			n = -n
		var i0 := g.vert(a, n, Vector2.ZERO, data)
		var i1 := g.vert(b, n, Vector2.ZERO, data)
		var i2 := g.vert(b + down, n, Vector2.ZERO, data)
		var i3 := g.vert(a + down, n, Vector2.ZERO, data)
		g.tri(i0, i1, i2, n)
		g.tri(i0, i2, i3, n)
	return hull


# A thread: a strip along pts whose two edges sit on the line itself; THREAD_SHADER spreads them across the view.
# NORMAL carries the way the thread runs, UV.x the side (-1, 1), UV.y how far along, UV2.x its own phase.
static func _ribbon(g: Geo, pts: Array, phase: float) -> void:
	var n := pts.size()
	var base := g.pos.size()
	for i in n:
		var t: Vector3 = ((pts[mini(i + 1, n - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		for sd: float in [-1.0, 1.0]:
			g.vert(pts[i], t, Vector2(sd, float(i) / (n - 1)), Color(1, 1, 1, 1), Vector2(phase, 0))
	for i in n - 1:
		var a := base + i * 2
		g.idx.append_array(PackedInt32Array([a, a + 1, a + 3, a, a + 3, a + 2]))


# A mote: four corners at one spot, moved and spread in MOTE_SHADER. UV2 = (phase, lives a second);
# COLOR = (rise / 4 m, sway, size / 10 cm, brightness).
static func _mote(g: Geo, at: Vector3, phase: float, rate: float, rise: float, sway: float, size: float, bright: float) -> void:
	var base := g.pos.size()
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		g.vert(at, Vector3.UP, c, Color(rise, sway, size, bright), Vector2(phase, rate))
	g.idx.append_array(PackedInt32Array([base, base + 1, base + 2, base, base + 2, base + 3]))


# ---------------------------------------------------------------- the pieces

static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func looks(kind := "tree_of_life") -> Array:
	return LOOKS.get(kind, LOOKS["tree_of_life"])


static func _data(kind: String) -> Dictionary:
	if not _cache.has(kind):
		_cache[kind] = _build_holy() if kind == "tree_of_life" else _build_wicked()
	return _cache[kind]


static func size(kind: String) -> Vector3:
	if not KINDS.has(kind):
		kind = "tree_of_life"
	var key := "size_" + kind
	if not _cache.has(key):
		var d := _data(kind)
		var box: AABB = (d["bark"] as ArrayMesh).get_aabb().merge((d["ground"] as ArrayMesh).get_aabb()).merge((d["glow"] as ArrayMesh).get_aabb())
		for sp: Array in d["spots"]:
			var r: float = float(sp[1]) + 0.35   # (the leaves reach past a clump)
			if kind == "tree_of_life":
				box = box.merge(AABB((sp[0] as Vector3) - Vector3.ONE * r, Vector3.ONE * r * 2.0))
		var hx := maxf(absf(box.position.x), absf(box.end.x))
		var hz := maxf(absf(box.position.z), absf(box.end.z))
		_cache[key] = Vector3(hx * 2.0, box.end.y, hz * 2.0)
	return _cache[key]


static func make(kind: String, look := 0) -> Node3D:
	if not KINDS.has(kind):
		kind = "tree_of_life"
	look = clampi(look, 0, 3)
	var holy := kind == "tree_of_life"
	var d := _data(kind)
	var spec: Dictionary = HOLY[look] if holy else WICKED[look]
	var root := Node3D.new()
	root.name = "TreeOfLife" if holy else "Qliphoth"
	_part(root, "Bark", d["bark"], _mat("bark", holy, look), false)
	_part(root, "Ground", d["ground"], _mat("ground", holy, look), false)
	var lights := _part(root, "Orbs" if holy else "Husks", d["glow"], _mat("glow", holy, look), true)
	lights.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if not holy else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var span := AABB(Vector3(-6, -0.5, -6), Vector3(12, 13.5, 12))   # (the threads and motes move in their shaders)
	var th := _part(root, "Threads", d["threads"], _mat("thread", holy, look), true)
	th.custom_aabb = span
	var mo := _part(root, "Motes" if holy else "Ash", d["motes"], _mat("mote", holy, look), true)
	mo.custom_aabb = span
	if not holy:
		var em := _part(root, "Embers", d["embers"], _mat("ember", holy, look), true)
		em.custom_aabb = span
	var spots: Array = d["spots"]
	if holy:
		var key := "clumps_%d" % look
		if not _cache.has(key):
			_cache[key] = ClassicProps._clumps(spots, spec["clump"], 41 + look, 10, 5)   # (under the leaves: coarse is plenty)
		var cl := MeshInstance3D.new()
		cl.name = "Clumps"
		cl.mesh = _cache[key]
		cl.material_override = _clump_glow(float(spec["leafglow"]))
		root.add_child(cl)
		var before := root.get_child_count()
		ClassicProps._foliage(root, "tol_leaves_%d" % look, spots, spots.size() * (64 if look == 3 else 78), 0.56, spec["leaves"], 700 + look * 13, "spray")
		(root.get_child(before) as GeometryInstance3D).material_override = _leaf_glow(float(spec["leafglow"]))
		if spec.has("bloom"):
			ClassicProps._foliage(root, "tol_bloom", spots, spots.size() * 44, 0.24, spec["bloom"], 919, "petal")
	elif spec.has("leaves"):
		ClassicProps._foliage(root, "qli_leaves_%d" % look, spots, spots.size() * 9, 0.24, spec["leaves"], 613, "leaf")
	# what is solid
	var body := StaticBody3D.new()
	body.name = "Solid"
	body.collision_layer = 1
	for bn: Array in d["bones"]:
		var a: Vector3 = bn[0]
		var c: Vector3 = bn[1]
		var r: float = bn[2]
		var cs := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = r
		cap.height = maxf(a.distance_to(c) + r * 2.0, r * 2.0 + 0.01)
		cs.shape = cap
		var ax := (c - a).normalized()
		var side := ax.cross(Vector3.RIGHT if absf(ax.x) < 0.9 else Vector3.BACK).normalized()
		cs.transform = Transform3D(Basis(side, ax, side.cross(ax)), (a + c) * 0.5)
		body.add_child(cs)
	for h: PackedVector3Array in d["hulls"]:
		var cs := CollisionShape3D.new()
		var hull := ConvexPolygonShape3D.new()
		hull.points = h
		cs.shape = hull
		body.add_child(cs)
	if holy:
		var crown := ClassicProps.crown_collider(root, root)
		if crown != null:
			body.add_child(crown)
	root.add_child(body)
	# one soft light
	var l := OmniLight3D.new()
	l.name = "Light"
	l.light_color = spec["light"]
	l.light_energy = 1.5 if holy else 0.9
	l.omni_range = 10.0 if holy else 6.5
	l.shadow_enabled = false
	l.light_specular = 0.0
	l.light_volumetric_fog_energy = 0.0
	l.light_cull_mask = 0xFFFFF & ~HL.FIXTURE_LAYER
	var lamp := Lamp.new()
	lamp.name = "Lamp"
	lamp.position = d["light"]
	lamp.setup(l, false, 0.0)
	root.add_child(lamp)
	return root


static func _part(root: Node3D, nm: String, mesh: Mesh, m: Material, fixture: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = mesh
	mi.material_override = m
	if fixture:   # (the glows: kept out of its own light, no grime or tint over them, no shadows)
		mi.layers = HL.FIXTURE_LAYER
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("no_grime", true)
		mi.set_meta("extra", true)
	root.add_child(mi)
	return mi


# ---------------------------------------------------------------- materials

# Every material the pair uses (fx_warmup.gd can compile them before a round).
static func materials() -> Array:
	var out := []
	for holy: bool in [true, false]:
		for look in 4:
			for part in ["bark", "ground", "glow", "thread", "mote"]:
				out.append(_mat(part, holy, look))
			if not holy:
				out.append(_mat("ember", holy, look))
	for g in [0.05, 0.1, 0.2]:
		out.append(_leaf_glow(g))
	for g in [0.05, 0.1, 0.2]:
		out.append(_clump_glow(g))
	out.append(ClassicProps._leaf_mat("petal"))
	out.append(ClassicProps._leaf_mat("leaf"))
	return out


static func _v(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)   # (as seen: each shader turns it linear once)


static func _shader(key: String, code: String) -> Shader:
	if not _cache.has("sh_" + key):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(code)
		_cache["sh_" + key] = sh
	return _cache["sh_" + key]


static func _mat(part: String, holy: bool, look: int) -> ShaderMaterial:
	var key := "m_%s_%d_%d" % [part, int(holy), look]
	if _cache.has(key):
		return _cache[key]
	var spec: Dictionary = HOLY[look] if holy else WICKED[look]
	var m := ShaderMaterial.new()
	match part:
		"bark":
			m.shader = _shader("bark", NOISE.replace("//BODY", BARK_SHADER))
			m.set_shader_parameter("bark_a", _v(spec["bark"][0]))
			m.set_shader_parameter("bark_b", _v(spec["bark"][1]))
			m.set_shader_parameter("accent", _v(spec["accent"]))
			m.set_shader_parameter("accent_metal", 0.85 if holy else 0.0)
			m.set_shader_parameter("glow_col", _v(spec["glow"]))
			m.set_shader_parameter("glow", spec["gs"])
			m.set_shader_parameter("wicked", 0.0 if holy else 1.0)
			m.set_shader_parameter("snow", spec["snow"])
		"ground":
			m.shader = _shader("ground", NOISE.replace("//BODY", GROUND_SHADER))
			m.set_shader_parameter("soil_a", _v(spec["soil"][0]))
			m.set_shader_parameter("soil_b", _v(spec["soil"][1]))
			m.set_shader_parameter("glow_col", _v(spec["glow"]))
			m.set_shader_parameter("glow", float(spec["gs"]) * (0.5 if holy else 1.0))
			m.set_shader_parameter("wicked", 0.0 if holy else 1.0)
			m.set_shader_parameter("snow", minf(float(spec["snow"]), 0.6))
		"glow":
			m.shader = _shader("orb", NOISE.replace("//BODY", ORB_SHADER))
			m.set_shader_parameter("shell", _v(spec["orb"] if holy else spec["husk"]))
			m.set_shader_parameter("glow_col", _v(spec["orb"] if holy else spec["inner"]))
			m.set_shader_parameter("glow", 0.62 if holy else 0.55)
			m.set_shader_parameter("husk", not holy)
			m.set_shader_parameter("snow", spec["snow"])
		"thread":
			m.shader = _shader("thread", THREAD_SHADER)
			m.set_shader_parameter("col", _v(spec["thread"]))
			m.set_shader_parameter("bright", 0.3 if holy else 0.26)
			m.set_shader_parameter("cover", 0.15 if holy else 0.6)
			m.set_shader_parameter("width", 0.035 if holy else 0.026)
		"mote":
			if holy:
				m.shader = _shader("mote_add", MOTE_SHADER)
				m.set_shader_parameter("col", _v(spec["mote"]))
				m.set_shader_parameter("bright", 0.55)
			else:
				m.shader = _shader("mote_mix", MOTE_SHADER.replace("blend_add", "blend_mix").replace("fog_disabled, ", ""))
				m.set_shader_parameter("col", _v(spec["ash"]))
				m.set_shader_parameter("bright", 1.0)
				m.set_shader_parameter("fall", 1.0)
		"ember":
			m.shader = _shader("mote_add", MOTE_SHADER)
			m.set_shader_parameter("col", _v(spec["ember"]))
			m.set_shader_parameter("bright", 0.5)
	_cache[key] = m
	return m


# The holy leaves: classic_props' leaf spray, lit a little from within.
static func _leaf_glow(g: float) -> ShaderMaterial:
	var key := "leafglow_%.2f" % g
	if not _cache.has(key):
		var code: String = ClassicProps.LEAF_SHADER.replace("uniform float sway = 1.0;", "uniform float sway = 1.0;\nuniform float glow = 0.0;") \
				.replace("ROUGHNESS = 0.75;", "ROUGHNESS = 0.75;\n\tEMISSION = ALBEDO * glow;")
		var m := ShaderMaterial.new()
		m.shader = _shader("leafglow", code)
		m.set_shader_parameter("tex", (ClassicProps._leaf_mat("spray") as ShaderMaterial).get_shader_parameter("tex"))
		m.set_shader_parameter("sway", 1.0)
		m.set_shader_parameter("glow", g)
		_cache[key] = m
	return _cache[key]


# ...and the leafy mass under them (classic_props' clump shader, holes cut through), lit the same way.
static func _clump_glow(g: float) -> ShaderMaterial:
	var key := "clumpglow_%.2f" % g
	if not _cache.has(key):
		var code: String = ClassicProps.CLUMP_SHADER.replace("uniform bool solid = false;", "uniform bool solid = false;\nuniform float glow = 0.0;") \
				.replace("ALBEDO = col;", "ALBEDO = col;\n\tEMISSION = col * glow;")
		var m := ShaderMaterial.new()
		m.shader = _shader("clumpglow", code)
		m.set_shader_parameter("leaf", 1.0)
		m.set_shader_parameter("solid", false)
		m.set_shader_parameter("glow", g)
		_cache[key] = m
	return _cache[key]


# Integer-hash lattice noise (no sin hash), shared by the bark, ground and husk shaders.
const NOISE := """
shader_type spatial;
float ih(ivec3 c) {
	uint h = (uint(c.x) * 73856093u) ^ (uint(c.y) * 19349663u) ^ (uint(c.z) * 83492791u);
	h = (h ^ (h >> 16u)) * 73244475u;
	h = (h ^ (h >> 16u)) * 73244475u;
	h = h ^ (h >> 16u);
	return float(h & 65535u) / 65535.0;
}
float vn(vec3 x) {
	ivec3 i = ivec3(floor(x));
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(ih(i), ih(i + ivec3(1, 0, 0)), f.x), mix(ih(i + ivec3(0, 1, 0)), ih(i + ivec3(1, 1, 0)), f.x), f.y),
			mix(mix(ih(i + ivec3(0, 0, 1)), ih(i + ivec3(1, 0, 1)), f.x), mix(ih(i + ivec3(0, 1, 1)), ih(i + ivec3(1, 1, 1)), f.x), f.y), f.z);
}
//BODY
"""

# The bark. Holy: pale streaky grain whose seams glow softly, a slow swell running up the wood (about one every ten
# seconds). Wicked: dark, with a network of cracks glowing like embers. The accent (b): gold, or thorn black.
const BARK_SHADER := """
render_mode diffuse_burley;
uniform vec3 bark_a = vec3(0.9);
uniform vec3 bark_b = vec3(0.7);
uniform vec3 accent = vec3(0.9, 0.7, 0.3);
uniform float accent_metal = 0.0;
uniform vec3 glow_col = vec3(1.0, 0.8, 0.4);
uniform float glow = 0.4;
uniform float wicked = 0.0;
uniform float snow = 0.0;
varying vec3 dat;
varying vec3 wn;
void vertex() {
	dat = COLOR.rgb;
	wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}
void fragment() {
	float ang = UV.x * 6.2831853;
	vec2 ring = vec2(cos(ang), sin(ang));
	float warp = vn(vec3(ring * 1.2, UV.y * 0.6) + 11.0);
	float n1 = vn(vec3(ring * 3.4, UV.y * 0.5 + warp * 1.6));     // long streaks along the wood
	float n2 = vn(vec3(ring * 10.0, UV.y * 2.6) + 5.0);             // fine texture
	vec3 col = mix(pow(bark_b, vec3(2.2)), pow(bark_a, vec3(2.2)), smoothstep(0.25, 0.75, n1)) * (0.82 + 0.3 * n2) * dat.r;
	float line;
	if (wicked > 0.5) {
		float cr = vn(vec3(ring * 2.0, UV.y * 0.8 + warp * 2.6) + 3.0);
		line = (1.0 - smoothstep(0.0, 0.028, abs(cr - 0.5))) * smoothstep(0.42, 0.62, vn(vec3(ring * 1.1, UV.y * 0.35) + 21.0));
		col *= 1.0 - 0.8 * line;
	} else {
		line = 1.0 - smoothstep(0.0, 0.06, abs(n1 - 0.5));     // the grain's seams
		col *= 1.0 - 0.12 * line;
	}
	float breathe = 0.8 + 0.2 * sin(TIME * 0.6 - UV.y * 0.8);
	vec3 em = pow(glow_col, vec3(2.2)) * glow * line * dat.g * breathe;
	float rough = mix(0.72, 0.93, wicked);
	float metal = 0.0;
	if (dat.b > 0.5) {
		col = pow(accent, vec3(2.2)) * (0.85 + 0.25 * n2);
		em = vec3(0.0);
		metal = accent_metal;
		rough = mix(0.32, 0.6, wicked);
	}
	float s = snow * smoothstep(0.3, 0.75, normalize(wn).y) * (0.6 + 0.4 * n2);
	col = mix(col, vec3(0.86, 0.9, 0.96), s);
	ALBEDO = col;
	EMISSION = em * (1.0 - s);
	ROUGHNESS = rough;
	METALLIC = metal;
}
"""

# The ground. Holy: soft moss with a few pale glints. Wicked: dark soil split by glowing cracks (cell edges), their
# smoulder drifting slowly across it.
const GROUND_SHADER := """
render_mode diffuse_burley;
uniform vec3 soil_a = vec3(0.5);
uniform vec3 soil_b = vec3(0.4);
uniform vec3 glow_col = vec3(1.0, 0.4, 0.1);
uniform float glow = 0.3;
uniform float wicked = 0.0;
uniform float snow = 0.0;
varying vec3 op;
varying vec3 dat;
varying vec3 wn;
vec2 cells(vec2 p) {
	ivec2 i = ivec2(floor(p));
	vec2 f = fract(p);
	float d1 = 9.0;
	float d2 = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			ivec2 g = i + ivec2(x, y);
			vec2 o = vec2(ih(ivec3(g, 7)), ih(ivec3(g, 13)));
			float d = length(vec2(float(x), float(y)) + o - f);
			if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
		}
	}
	return vec2(d1, d2);
}
void vertex() {
	op = VERTEX;
	dat = COLOR.rgb;
	wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}
void fragment() {
	float n1 = vn(op * 1.7);
	float n2 = vn(op * 7.0 + 3.0);
	vec3 col = mix(pow(soil_b, vec3(2.2)), pow(soil_a, vec3(2.2)), smoothstep(0.3, 0.7, n1)) * (0.82 + 0.3 * n2) * dat.r;
	vec3 gl = pow(glow_col, vec3(2.2));
	vec3 em = vec3(0.0);
	if (wicked > 0.5) {
		vec2 c = cells(op.xz * 1.15 + vec2(n1, n2) * 0.5);
		float crack = 1.0 - smoothstep(0.02, 0.08, c.y - c.x);
		col *= 1.0 - 0.8 * crack;
		em = gl * glow * crack * (0.75 + 0.25 * sin(TIME * 0.45 + op.x * 0.8 + op.z * 0.6));
	} else {
		float fleck = smoothstep(0.8, 0.9, vn(op * 9.0 + 17.0));
		col = mix(col, gl * 0.7, fleck * 0.3);
		em = gl * glow * fleck * 0.4;
	}
	float s = snow * smoothstep(0.5, 0.9, normalize(wn).y) * (0.7 + 0.3 * n2);
	col = mix(col, vec3(0.86, 0.9, 0.96), s);
	ALBEDO = col;
	EMISSION = em * (1.0 - s);
	ROUGHNESS = 0.95;
}
"""

# Orbs (holy): a glassy shell, its middle brighter than its rim, breathing slowly, each on its own beat (COLOR.a).
# Husks (wicked): two-sided. Outside dark and veined; inside (the back faces) a dull glow, deepest at the top.
const ORB_SHADER := """
render_mode cull_disabled, diffuse_burley;
uniform vec3 shell = vec3(1.0);
uniform vec3 glow_col = vec3(1.0, 0.85, 0.5);
uniform float glow = 0.6;
uniform bool husk = false;
uniform float snow = 0.0;
varying vec4 dat;
varying vec3 op;
void vertex() {
	dat = COLOR;
	op = VERTEX;
}
void fragment() {
	vec3 gc = pow(glow_col, vec3(2.2));
	vec3 sc = pow(shell, vec3(2.2));
	float pulse = 0.86 + 0.14 * sin(TIME * 0.8 + dat.a * 6.2831853);
	if (!husk) {
		float f = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
		ALBEDO = sc * 0.35;
		EMISSION = gc * glow * (1.0 - 0.5 * f * f) * pulse;
		ROUGHNESS = 0.18;
	} else {
		float v = vn(op * vec3(14.0, 5.0, 14.0));
		float vein = 1.0 - smoothstep(0.0, 0.06, abs(v - 0.5));
		if (FRONT_FACING) {
			ALBEDO = sc * (0.6 + 0.4 * vn(op * 22.0)) * (1.0 - 0.5 * vein);
			EMISSION = gc * glow * 0.25 * vein * dat.r * pulse;
			ROUGHNESS = 0.85;
		} else {
			NORMAL = -NORMAL;
			ALBEDO = sc * 0.12;
			EMISSION = gc * glow * (0.3 + 0.7 * dat.r) * pulse;
			ROUGHNESS = 0.9;
		}
	}
}
"""

# A thread of light: a ribbon turned to face the camera, soft at its edges, a bead of light running along it about
# once every eight seconds (each thread at its own moment). Premultiplied (fog_disabled), as map_fx's: `cover` 0 is
# pure light (the holy gold), more covers what is behind (the Qliphoth's dull red reads red by day, not pink).
const THREAD_SHADER := """
shader_type spatial;
render_mode blend_premul_alpha, unshaded, cull_disabled, depth_draw_never, fog_disabled, skip_vertex_transform, shadows_disabled;
uniform vec3 col = vec3(1.0, 0.8, 0.4);
uniform float bright = 0.3;
uniform float cover = 0.0;
uniform float width = 0.035;
varying float across;
varying float along;
varying float ph;
void vertex() {
	vec3 p = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 t = (MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec3 side = cross(t, p);
	side = side / max(length(side), 0.0001);
	float sc = length(MODEL_MATRIX[0].xyz);
	VERTEX = p + side * UV.x * width * sc * (1.0 + 0.004 * length(p));   // (a touch wider far off: no shimmer)
	NORMAL = vec3(0.0, 0.0, 1.0);
	across = UV.x;
	along = UV.y;
	ph = UV2.x;
}
void fragment() {
	float soft = 1.0 - across * across;
	float bead = 1.0 - smoothstep(0.0, 0.1, abs(fract(TIME * 0.12 + ph) * 1.4 - 0.2 - along));
	float a = soft * smoothstep(0.0, 0.04, along) * smoothstep(1.0, 0.96, along);
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2)) * bright * (1.0 + 1.2 * bead) * a;
	ALPHA = a * cover;
}
"""

# Motes, moved by hand (Godot's particle systems draw from the shared random numbers: shrine.gd's note). Each is
# a soft dot on a quad turned to the camera; it rises (or, `fall`, sinks) its own height over its own life,
# swaying, fading in and out, so it never pops.
const MOTE_SHADER := """
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, fog_disabled, skip_vertex_transform, shadows_disabled;
uniform vec3 col = vec3(1.0, 0.85, 0.5);
uniform float bright = 0.5;
uniform float fall = 0.0;
varying vec2 cr;
varying float fade;
void vertex() {
	float life = fract(TIME * UV2.y + UV2.x);
	vec3 c = VERTEX;
	c.y += mix(life, 1.0 - life, fall) * COLOR.r * 4.0;
	c.x += sin(TIME * 0.31 + UV2.x * 37.0) * COLOR.g;
	c.z += cos(TIME * 0.27 + UV2.x * 23.0) * COLOR.g;
	float sc = length(MODEL_MATRIX[0].xyz);
	vec3 p = (MODELVIEW_MATRIX * vec4(c, 1.0)).xyz;
	VERTEX = p + vec3(UV, 0.0) * COLOR.b * 0.1 * sc;
	NORMAL = vec3(0.0, 0.0, 1.0);
	fade = sin(3.14159 * life) * COLOR.a;
	cr = UV;
}
void fragment() {
	float d = length(cr);
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2)) * bright;
	ALPHA = (1.0 - smoothstep(0.2, 1.0, d)) * fade;
}
"""
