# The shapes of the lost things (lost_props.gd): umbrellas left open, suitcases, backpacks, rolled-up pairs of socks, a box of marbles.
# Each is one bag of triangles of one material (lost_props_shaders.gd). Meters, front +z, up y.
# big_umbrella() is the same umbrella made big and upright, for the ones that hang in the hall.
extends RefCounted

const S = preload("res://scripts/winter_shapes.gd")   # (Bag, skin, tube, turn, egg, smooth)
const M = preload("res://scripts/lost_props_shaders.gd")
const FK = preload("res://scripts/fine_kit.gd")

const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK

const STEEL := Color(0.62, 0.64, 0.68)
const BRASS := Color(0.95, 0.72, 0.34)

# cloth, handle, metal
const UMBRELLAS := {
	"red": [Color(0.8, 0.11, 0.1), Color(0.5, 0.27, 0.12), BRASS],
	"yellow": [Color(0.97, 0.72, 0.12), Color(0.66, 0.42, 0.2), STEEL],
	"blue": [Color(0.13, 0.36, 0.7), Color(0.42, 0.24, 0.13), STEEL],
	"green": [Color(0.12, 0.45, 0.25), Color(0.58, 0.34, 0.16), BRASS],
	"pink": [Color(0.94, 0.45, 0.6), Color(0.72, 0.5, 0.28), BRASS],
}


# ---------------------------------------------------------------- the umbrella

const RIBS := 8
const REACH := 0.55       # a rib's length, seen from above


# Upright, the foot of its crook at y 0 on the axis of its shaft, scaled by k. tall: from there to its crown; dome: how far its rim hangs
# below that. rows, cols: how finely a panel is cut.
static func _umbrella(b: S.Bag, xf: Transform3D, k: float, look: int, tall: float, dome: float, rows: int, cols: int) -> void:
	var u: Array = UMBRELLAS.values()[look]
	var cloth := M.ink("canopy", u[0])
	var steel := M.ink("metal", Color(0.3, 0.31, 0.34))
	var bright := M.ink("metal", u[2])
	var wood := M.ink("wood", u[1])
	var t := xf * Transform3D(Basis().scaled(Vector3.ONE * k), Vector3.ZERO)
	var rib := func(v: float) -> Vector2: return Vector2(REACH * v, tall - dome * v * v)
	var on := func(a0: float, f: float, v: float, down: float) -> Vector3:   # f -1..1 across the panel between the ribs at a0 and the next
		var e := 1.0 - f * f
		var s := v * (1.0 - 0.075 * e * v * v)
		var p: Vector2 = rib.call(s)
		var a1 := a0 + TAU / RIBS
		var q := Vector3(cos(a0) * p.x, p.y, sin(a0) * p.x).lerp(Vector3(cos(a1) * p.x, p.y, sin(a1) * p.x), f * 0.5 + 0.5)
		var am := (a0 + a1) * 0.5
		var into := Vector3(cos(am) * -0.4, -0.92, sin(am) * -0.4)
		return q + into * (0.016 * e * sin(PI * pow(v, 0.8) * 0.86) + down)
	for i in RIBS:
		var a0 := TAU * (i + 0.5) / RIBS
		var skins := []
		for inside: int in [0, 1]:
			var g := []
			for r in rows + 1:
				var v := float(r) / rows
				var row := []
				for c in cols + 1:
					var f := 2.0 * c / cols - 1.0
					row.append([t * (on.call(a0, f, v, 0.0025 * inside) as Vector3), cloth, Vector2(f * v * sin(PI / RIBS) + 10.0 * look, v * (1.0 - 0.075 * (1.0 - f * f) * v * v) + 10.0 * inside), Vector2(0, REACH * k)])
				g.append(row)
			S.skin(b, g, inside == 1)
			skins.append(g[rows])
		var out := Vector3(cos(a0 + PI / RIBS), -0.5, sin(a0 + PI / RIBS)).normalized()
		out = (xf.basis * out).normalized()
		for c in cols:
			var q := []
			for e: Array in [skins[0][c], skins[0][c + 1], skins[1][c + 1], skins[1][c]]:
				q.append([e[0], out, e[1], e[2], e[3]])
			b.quad(q[0], q[1], q[2], q[3])
		# its rib, the little cap on the rib's end, the stretcher that holds it up
		var d := Vector3(cos(a0), 0, sin(a0))
		var pts := []
		for r in 7:
			var p: Vector2 = rib.call(lerpf(0.035, 1.0, r / 6.0))
			pts.append(t * (d * p.x + Y * (p.y - 0.0062)))
		S.tube(b, pts, 0.0029 * k, steel, 4, Vector2.ZERO)
		var p0: Vector2 = rib.call(0.975)
		var p1: Vector2 = rib.call(1.0)
		var dir := (d * (p1.x - p0.x) + Y * (p1.y - p0.y)).normalized()
		var at := d * p1.x + Y * (p1.y - 0.003)
		S.tube(b, [t * (at - dir * 0.013), t * (at + dir * 0.004), t * (at + dir * 0.011), t * (at + dir * 0.0165)], [0.0052 * k, 0.0075 * k, 0.0068 * k, 0.0], bright, 6, Vector2.ZERO)
		var m: Vector2 = rib.call(0.52)
		var joint := d * m.x + Y * (m.y - 0.011)
		S.tube(b, [t * (d * 0.014 + Y * (tall - dome * 0.93)), t * joint], 0.0026 * k, steel, 4, Vector2.ZERO)
		var along: Vector2 = (rib.call(0.55) as Vector2) - m
		var w := (d * along.x + Y * along.y).normalized() * 0.011
		S.tube(b, [t * (joint - w), t * (joint + w)], 0.0062 * k, steel, 4, Vector2.ZERO)
	# up the shaft
	S.tube(b, [t * Vector3(0, 0.25, 0), t * Vector3(0, tall - 0.004, 0)], 0.0068 * k, bright, 9, Vector2.ZERO)
	S.turn(b, t, [[0.0068, tall - dome - 0.045], [0.0115, tall - dome - 0.043], [0.0115, tall - dome * 0.93 - 0.012], [0.0185, tall - dome * 0.93 - 0.007], [0.0185, tall - dome * 0.93 + 0.007], [0.0068, tall - dome * 0.93 + 0.009]], 10, steel, Vector2.ZERO)
	S.turn(b, t, [[0.0068, tall - 0.024], [0.023, tall - 0.02], [0.023, tall - 0.007], [0.0068, tall - 0.004]], 10, steel, Vector2.ZERO)
	S.turn(b, t, [[0.036, tall - 0.004], [0.031, tall + 0.003], [0.013, tall + 0.008], [0.0095, tall + 0.013]], 12, cloth, Vector2(0, REACH * k))
	S.turn(b, t, [[0.0118, tall + 0.008], [0.0118, tall + 0.016], [0.0085, tall + 0.02], [0.0066, tall + 0.062], [0.0045, tall + 0.068], [0.0, tall + 0.069]], 9, bright, Vector2.ZERO)
	# the crook
	const BEND := 0.047
	const THICK := 0.0125
	var hook := [Vector3(0, 0.262, 0), Vector3(0, 0.17, 0), Vector3(0, BEND + THICK, 0)]
	for i in range(1, 9):
		var a := PI * 1.08 * i / 8.0
		hook.append(Vector3(BEND - cos(a) * BEND, BEND + THICK - sin(a) * BEND, 0))
	hook.append((hook[-1] as Vector3) + Vector3(-0.002, 0.018, 0))
	hook.append((hook[-1] as Vector3) + Vector3(0, 0.006, 0))
	hook.append((hook[-1] as Vector3) + Vector3(0, 0.003, 0))
	var thick := []
	for i in hook.size():
		thick.append(THICK * k)
	thick[0] = 0.0098 * k
	thick[-2] = THICK * 0.78 * k
	thick[-1] = 0.0
	S.tube(b, hook.map(func(p: Vector3) -> Vector3: return t * p), thick, wood, 9, Vector2(0, 0.3))
	S.turn(b, t, [[0.0098, 0.246], [0.0126, 0.249], [0.0126, 0.266], [0.0104, 0.271], [0.0068, 0.273]], 10, bright, Vector2.ZERO)


# ---------------------------------------------------------------- the big ones that hang in the hall

const BIG := 2.3636       # 2.6 m across
const BIG_TALL := 0.9035  # its crown at 2.14 m, its ferrule's tip at 2.3
const BIG_DOME := 0.2115


# Upright, y 0 the foot of its crook, its shaft on the axis. look: the colors in the order of UMBRELLAS.
static func big_umbrella(k: Dictionary, look: int) -> void:
	var b := S.Bag.new()
	_umbrella(b, Transform3D(), BIG, clampi(look, 0, UMBRELLAS.size() - 1), BIG_TALL, BIG_DOME, 9, 8)
	pour(b, FK.s(k, "lp_thing"))


static func big_umbrella_solids() -> Array:
	var out := []
	var top := BIG_TALL * BIG
	var pts := PackedVector3Array([Vector3(0, top, 0)])
	for v: float in [0.3, 0.55, 0.8, 1.0]:
		for i in RIBS:
			var a := TAU * (i + 0.5) / RIBS
			var r := REACH * BIG * v
			pts.append(Vector3(cos(a) * r, top - BIG_DOME * BIG * v * v, sin(a) * r))
	for i in RIBS:   # (its underside, a hand higher than its rim)
		var a := TAU * (i + 0.5) / RIBS
		pts.append(Vector3(cos(a) * 1.05, top - BIG_DOME * BIG * 0.98, sin(a) * 1.05))
	var c := ConvexPolygonShape3D.new()
	c.points = pts
	out.append([c, Vector3.ZERO])
	var shaft := CylinderShape3D.new()
	shaft.radius = 0.03
	shaft.height = top - BIG_DOME * BIG - 0.14
	out.append([shaft, Vector3(0, 0.14 + shaft.height * 0.5, 0)])
	var crook := BoxShape3D.new()
	crook.size = Vector3(0.28, 0.24, 0.06)
	out.append([crook, Vector3(0.11, 0.12, 0)])
	return out


# A bag into one of a kind's buckets, whose normals are worked out again from its smoothing groups: corners that share a place and a normal
# share a group. (Kept in UV2.x too, where fine_kit.gd's place() looks for it: no substance of the umbrella reads that.)
static func pour(b: S.Bag, st: SurfaceTool) -> void:
	for i in b.v.size():
		var n := (b.n[i] * 24.0).round()
		var g := (int(n.x) + 40) * 6561 + (int(n.y) + 40) * 81 + int(n.z) + 40
		st.set_smooth_group(g)
		st.set_normal(b.n[i])
		st.set_uv2(Vector2(g, b.w[i].y))
		st.set_uv(b.u[i])
		st.set_color(b.c[i])
		st.add_vertex(b.v[i])
