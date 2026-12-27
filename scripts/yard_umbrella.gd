# The beach umbrella (yard_props.gd): a pole in a round weighted foot, eight ribs hinged at the crown, eight stretchers from a
# collar that slides on the pole, and a scalloped canopy. `u` is how open it is: 1 open, 0 furled.
# Its cloth and frame bend, so they are worked out at KEYS + 1 stages of folding, all with the same corners, and moving goes from
# one stage to the next (blend shapes). At rest, open or furled, it is a plain mesh of its own: what is caught, drawn and cached.
# All our own shape. Metres, the ground at y = 0.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
# (read when first asked for, not before the menu: it only makes shapes. Dec 25)
static var MS: GDScript:
	get:
		if MS == null:
			MS = load("res://scripts/medieval_shapes.gd")
		return MS

const KEYS := 6
const N := 8             # ribs, and panels between them
const TOP := 2.12        # where the ribs are hinged
const LONG := 1.1        # a rib
const HUB := 0.03        # ...and how far from the pole's middle it starts
const JOINT := 0.42      # how far along the rib its stretcher holds it
const STRETCH := 0.5     # a stretcher
const VAL := 0.13        # the valance, at the middle of a scallop
const STRAP := 0.62      # how far down the furled cloth its strap is tied
const STRAP_R := 0.074

const WHITE := Color(0.95, 0.94, 0.9, 0.12)
# [the panels' colors, in turn round it; the valance's edge]
const LOOKS := {
	"red": [[Color(0.84, 0.09, 0.08, 0.12), WHITE], WHITE],
	"blue": [[Color(0.06, 0.33, 0.68, 0.12), WHITE], WHITE],
	"yellow": [[Color(0.98, 0.76, 0.1, 0.12), WHITE], WHITE],
	"rainbow": [[Color(0.86, 0.12, 0.12, 0.12), Color(0.97, 0.47, 0.08, 0.12), Color(0.98, 0.82, 0.12, 0.12), Color(0.45, 0.74, 0.16, 0.12),
			Color(0.08, 0.6, 0.38, 0.12), Color(0.08, 0.55, 0.8, 0.12), Color(0.2, 0.28, 0.72, 0.12), Color(0.55, 0.2, 0.62, 0.12)], WHITE],
}


# The parts that don't move, into k's buckets; the strap (there when it is furled); and the two that bend: k["~Canopy"], k["~Frame"].
static func build(k: Dictionary, look: String) -> void:
	var st: SurfaceTool = MS._s(k, "x_plastic")
	var grey := Color(0.3, 0.32, 0.35, 0.3)
	FK.turn(st, [[0.0, 0.0, grey], [0.25, 0.0], [0.26, 0.012], [0.257, 0.034], [0.235, 0.056], [0.13, 0.076], [0.062, 0.086], [0.044, 0.1], [0.041, 0.235], [0.036, 0.243], [0.0, 0.243]], 40)
	FK.sweep(st, [Vector3(0.034, 0.19, 0), Vector3(0.066, 0.19, 0)], [0.007, 0.007], grey.darkened(0.3), 8)   # (the screw that holds the pole)
	FK.into(st, Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(0.064, 0.19, 0)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.0, 0.0, grey.darkened(0.3)], [0.021, 0.0], [0.024, 0.005], [0.024, 0.013], [0.019, 0.018], [0.0, 0.018]], 10, 0.2))
	var pole: SurfaceTool = MS._s(k, "x_enamel")
	FK.turn(pole, [[0.0, 0.2, WHITE], [0.0235, 0.2], [0.0235, 0.985], [0.022, 0.99], [0.0, 0.99]], 16)
	FK.turn(pole, [[0.0, 0.9, WHITE], [0.018, 0.9], [0.018, TOP + 0.03], [0.0, TOP + 0.03]], 16)
	var steel: SurfaceTool = MS._s(k, "x_steel")
	FK.turn(steel, [[0.0235, 0.955, Color(0.66, 0.68, 0.7, 0.6)], [0.029, 0.957], [0.0305, 0.963], [0.0305, 1.0], [0.028, 1.006], [0.0175, 1.008]], 18)
	FK.turn(steel, [[0.017, TOP - 0.03, Color(0.66, 0.68, 0.7, 0.6)], [0.034, TOP - 0.028], [0.036, TOP - 0.022], [0.036, TOP + 0.004], [0.03, TOP + 0.01], [0.0, TOP + 0.012]], 18)
	var c: Color = LOOKS[look][0][0]   # (its knob)
	FK.turn(MS._s(k, "x_enamel"), FK.curve([[0.0, TOP + 0.018, c], [0.03, TOP + 0.019], [0.033, TOP + 0.027], [0.016, TOP + 0.036], [0.013, TOP + 0.05], [0.026, TOP + 0.068], [0.027, TOP + 0.085], [0.014, TOP + 0.104], [0.0, TOP + 0.108]], 2), 16)
	k["!Strap"] = true
	k["@Strap"] = Vector3(0, TOP - LONG * STRAP + 0.004, 0)
	FK.turn(MS._s(k, "x_towel", "Strap"), [[STRAP_R - 0.004, -0.017, (c if look != "rainbow" else WHITE).darkened(0.22)], [STRAP_R + 0.003, -0.017], [STRAP_R + 0.0045, 0.0], [STRAP_R + 0.003, 0.017], [STRAP_R - 0.004, 0.017]], 24)
	FK.chunk(MS._s(k, "x_enamel", "Strap"), Vector3(0, 0, STRAP_R + 0.006), Vector3(0.026, 0.024, 0.008), 0.003, WHITE)
	k["~Canopy"] = ["x_cloth", _stages(func(u: float) -> Array: return _canopy(u, look))]
	k["~Frame"] = ["x_enamel", _stages(func(u: float) -> Array: return _frame(u))]


# ---------------------------------------------------------------- how it folds

# A rib when it is `u` open: [out from the pole, up] at `n` + 1 even places along it.
static func rib(u: float, n := 24) -> PackedVector2Array:
	var out := PackedVector2Array([Vector2(HUB, TOP)])
	var at := out[0]
	for i in n:
		var a := _lean((i + 0.5) / n, u)
		at += Vector2(sin(a), -cos(a)) * LONG / n
		out.append(at)
	return out


static func _lean(s: float, u: float) -> float:   # (from hanging straight down; open, the cloth bends the ribs)
	return lerpf(deg_to_rad(lerpf(2.6, 0.4, s)), deg_to_rad(lerpf(84.0, 52.0, s)), u)


static func _along(r: PackedVector2Array, s: float) -> Vector2:
	var x := clampf(s, 0.0, 1.0) * (r.size() - 1)
	var i := mini(int(x), r.size() - 2)
	return r[i].lerp(r[i + 1], x - i)


# How high the sliding collar is.
static func collar(u: float) -> float:
	var j := _along(rib(u), JOINT)
	return j.y - sqrt(STRETCH * STRETCH - pow(j.x - HUB, 2.0))


# The cloth of panel j, `v` across it (0..1, rib to rib) and `s` down it (0 the crown, 1 the rib's end, on to 2 the valance's hem).
static func _cloth(r: PackedVector2Array, open: PackedVector2Array, j: int, v: float, s: float, u: float) -> Vector3:
	var p := _along(r, minf(s, 1.0))
	var wide := 2.0 * _along(open, minf(s, 1.0)).x * sin(PI / N)     # (as much cloth as there is when it's open)
	var now := 2.0 * p.x * sin(PI / N)
	var slack := sqrt(maxf(wide * wide - now * now, 0.0)) * 0.5 * lerpf(0.145, 0.42, u)
	var hump := pow(sin(PI * v), 0.85)
	var tied := (1.0 - u) * exp(-pow((s - STRAP) / 0.085, 2.0))
	if tied > 0.0:
		slack = lerpf(slack, maxf(STRAP_R - p.x - 0.004, 0.005), tied)
	var a0 := TAU * j / N
	var flat := Vector2.from_angle(a0).lerp(Vector2.from_angle(a0 + TAU / N), v) * p.x
	var turn := 1.5 * (1.0 - u) * hump * slack / (p.x + slack)       # (each fold laid over the next)
	var d := flat.normalized().rotated(turn)
	var at := d * lerpf(p.x, flat.length(), u) + d * slack * hump
	var y := p.y - 0.022 * u * minf(s, 1.0) * 4.0 * v * (1.0 - v)
	if s > 1.0:
		var hang := (s - 1.0) * VAL * (0.52 + 0.48 * pow(absf(sin(TAU * v)), 0.75))
		var lean := deg_to_rad(lerpf(0.5, 9.0, u))
		at += d * sin(lean) * hang
		y -= cos(lean) * hang
	return Vector3(at.x, y, at.y)


# ---------------------------------------------------------------- corners

# [ArrayMesh at rest open, ArrayMesh at rest furled, ArrayMesh that goes from one to the other]
static func _stages(at: Callable) -> Array:
	var all := []
	for i in KEYS + 1:
		all.append(at.call(1.0 - float(i) / KEYS))
	var first: Array = all[0]
	var out := []
	for e: Array in [first, all[KEYS]]:
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, e)
		out.append(m)
	var move := ArrayMesh.new()
	move.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var shapes: Array[Array] = []
	for i in range(1, KEYS + 1):
		move.add_blend_shape("fold%d" % i)
		var s := []
		s.resize(Mesh.ARRAY_MAX)
		s[Mesh.ARRAY_VERTEX] = all[i][Mesh.ARRAY_VERTEX]
		s[Mesh.ARRAY_NORMAL] = all[i][Mesh.ARRAY_NORMAL]
		shapes.append(s)
	move.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, first, shapes)
	move.custom_aabb = AABB(Vector3(-1.2, 0.7, -1.2), Vector3(2.4, 1.6, 2.4))
	out.append(move)
	return out


# How much of each stage there is at u.
static func weights(u: float) -> PackedFloat32Array:
	var w := PackedFloat32Array()
	w.resize(KEYS)
	var x := (1.0 - u) * KEYS
	for i in KEYS:
		w[i] = maxf(1.0 - absf(x - (i + 1)), 0.0)
	return w


static func _begin() -> Array:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array()
	a[Mesh.ARRAY_NORMAL] = PackedVector3Array()
	a[Mesh.ARRAY_COLOR] = PackedColorArray()
	a[Mesh.ARRAY_TEX_UV] = PackedVector2Array()
	a[Mesh.ARRAY_TEX_UV2] = PackedVector2Array()
	a[Mesh.ARRAY_INDEX] = PackedInt32Array()
	return a


# A sheet of (rows + 1) x (cols + 1) corners at(i, j) -> Vector3, look(i, j) -> [color, uv]; rows x cols of it seen from its
# (down the rows) x (along the columns) side, or the other way with `flip`. `ring`: its last column is its first again.
static func _grid(a: Array, rows: int, cols: int, at: Callable, look: Callable, seed: float, flip := false, ring := false) -> void:
	var p := []
	for i in rows + 1:
		var row := PackedVector3Array()
		for j in cols + 1:
			row.append(at.call(i, j))
		p.append(row)
	var base: int = a[Mesh.ARRAY_VERTEX].size()
	var group := float(base % 997) + 1.0
	for i in rows + 1:
		for j in cols + 1:
			var di: Vector3 = p[mini(i + 1, rows)][j] - p[maxi(i - 1, 0)][j]
			var dj: Vector3 = (p[i][(j + 1) % cols] - p[i][posmod(j - 1, cols)]) if ring else (p[i][mini(j + 1, cols)] - p[i][maxi(j - 1, 0)])
			if dj.length() < 1e-5:   # (all in one point, at the crown: as the next row down)
				var i2 := i + 1 if i < rows else i - 1
				dj = p[i2][mini(j + 1, cols)] - p[i2][maxi(j - 1, 0)]
			var n := di.cross(dj).normalized() * (-1.0 if flip else 1.0)
			var l: Array = look.call(i, j)
			a[Mesh.ARRAY_VERTEX].append(p[i][j])
			a[Mesh.ARRAY_NORMAL].append(n)
			a[Mesh.ARRAY_COLOR].append(l[0])
			a[Mesh.ARRAY_TEX_UV].append(l[1])
			a[Mesh.ARRAY_TEX_UV2].append(Vector2(group, seed))
	for i in rows:
		for j in cols:
			var q := base + i * (cols + 1) + j
			var r := q + cols + 1
			for t: Array in [[q, q + 1, r], [q + 1, r + 1, r]]:   # (Godot's front faces wind clockwise)
				a[Mesh.ARRAY_INDEX].append_array(PackedInt32Array([t[0], t[2], t[1]] if flip else t))


static func _canopy(u: float, look: String) -> Array:
	var a := _begin()
	var r := rib(u)
	var open := rib(1.0)
	var cols := 12
	var downs := [0.0, 0.08, 0.2, 0.34, 0.48, 0.56, 0.62, 0.68, 0.76, 0.88, 1.0]
	var paint: Array = LOOKS[look][0]
	for j in N:
		var c: Color = paint[j % paint.size()]
		var shade := func(i: int, v: int) -> Array:
			var s: float = downs[i]
			return [c.darkened(0.1 if i == downs.size() - 1 or v == 0 or v == cols else 0.0), Vector2((v / float(cols) - 0.5) * 0.8 * s, s * LONG)]
		_grid(a, downs.size() - 1, cols, func(i: int, v: int) -> Vector3: return _cloth(r, open, j, float(v) / cols, downs[i], u), shade, 0.1 * j, true)
		# the valance: the other color, its hem bound in white
		var d: Color = paint[(j + 1) % paint.size()] if paint.size() == 2 else c.darkened(0.08)
		for part: Array in [[[1.0, 1.42, 1.82], d], [[1.82, 2.0], LOOKS[look][1] if d != LOOKS[look][1] else paint[0]]]:
			var ss: Array = part[0]
			var pc: Color = part[1]
			_grid(a, ss.size() - 1, cols, func(i: int, v: int) -> Vector3: return _cloth(r, open, j, float(v) / cols, ss[i], u),
					func(i: int, v: int) -> Array: return [pc, Vector2((v / float(cols) - 0.5) * 0.8, LONG + (ss[i] - 1.0) * VAL)], 0.1 * j + 0.05, true)
	return a


static func _frame(u: float) -> Array:
	var a := _begin()
	var r := rib(u)
	var y := collar(u)
	var metal := Color(0.62, 0.64, 0.67, 0.5)
	for j in N:
		var d := Vector3(cos(TAU * j / N), 0, sin(TAU * j / N))
		var side := Vector3.UP.cross(d)
		# (just under the cloth: square to the rib, on the pole's side)
		var on := func(s: float) -> Array:
			var p := _along(r, s)
			var q := _along(r, minf(s + 0.02, 1.0)) - _along(r, maxf(s - 0.02, 0.0))
			var way := (d * q.x + Vector3.UP * q.y).normalized()
			var inn := way.cross(side)
			if inn.dot(d) > 0.0:
				inn = -inn
			return [d * p.x + Vector3.UP * p.y + inn * 0.0085, inn]
		_tube(a, 9, func(i: int) -> Array:
			var o: Array = on.call(0.985 * i / 9.0)
			return [o[0], side, o[1], 0.0065], metal, 0.1 * j)
		var to: Array = on.call(JOINT)
		var from := d * HUB + Vector3.UP * y
		var dir := ((to[0] as Vector3) - from).normalized()
		_tube(a, 1, func(i: int) -> Array: return [from if i == 0 else to[0] + to[1] * 0.004, side, dir.cross(side), 0.0055], metal, 0.1 * j + 0.05)
	# the collar
	var prof := [[0.019, -0.05], [0.031, -0.048], [0.033, -0.04], [0.033, 0.006], [0.036, 0.01], [0.036, 0.02], [0.031, 0.024], [0.019, 0.025]]
	_grid(a, prof.size() - 1, 16, func(i: int, v: int) -> Vector3: return Vector3(cos(TAU * v / 16.0) * prof[i][0], y + prof[i][1], sin(TAU * v / 16.0) * prof[i][0]),
			func(_i: int, v: int) -> Array: return [Color(0.32, 0.34, 0.37, 0.4), Vector2(v / 16.0, 0)], 0.9, false, true)
	return a


# A round rod through at(i) -> [place, one way across, the other way across, radius], i from 0 to n.
static func _tube(a: Array, n: int, at: Callable, c: Color, seed: float) -> void:
	var sides := 6
	var way := 1.0
	var p0: Array = at.call(0)
	var p1: Array = at.call(1)
	way = ((p1[0] as Vector3) - p0[0]).dot((p0[1] as Vector3).cross(p0[2]))
	_grid(a, n, sides, func(i: int, j: int) -> Vector3:
		var o: Array = at.call(i)
		var t := TAU * j / sides
		return o[0] + ((o[1] as Vector3) * cos(t) + (o[2] as Vector3) * sin(t)) * float(o[3]), func(i: int, j: int) -> Array: return [c, Vector2(j / float(sides), i * 0.1)], seed, way > 0.0, true)
