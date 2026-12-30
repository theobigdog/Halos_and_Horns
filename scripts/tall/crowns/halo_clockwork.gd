# Clockwork: a brass ring with a big toothed rail turning inside it, and eleven cogs in gold, brass, copper and blued steel
# standing, leaning and lying round it, tooth in tooth, on pillars and bridges with rubies in them. One of them is the open
# drum with the mainspring in it; a gold balance wheel swings to and fro on its hairspring. Every wheel really turns: the
# teeth are all one size, so each cog's speed and the way its teeth stand at the start follow from the one that drives it.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "angel"
const CROWN := "halo_clockwork"
const CROWN_LABEL := "Clockwork"

# ---- the teeth, the same on every wheel (a wheel of n teeth has the pitch radius M * n / 2) ----
const M := 0.0036
const TIP := 0.9               # how far they stand out past the pitch circle, in M
const ROOT := 1.15             # and how deep the gaps go inside it
const FOOT_W := 0.295          # half a tooth's width at its foot, in teeth (0.5 would leave no gap)
const TIP_W := 0.125           # and at its tip
const RAIL_N := 72
const RP := 0.1296             # the rail's pitch radius (M * RAIL_N / 2)
const YP := 0.002              # how high on the rail the cogs' pitch circles touch it
const BEAT := 1.6              # teeth a second go by (12.5 s a turn for the big ones): 5760 an hour, which every wheel's teeth divide, so nothing jumps when TIME starts over
const TH := 0.0022             # half a cog's thickness
const PLATE := 0.0078          # how far out from a cog's middle its bridge begins
const BALANCE := [294.0, 0.041, 0.0300]      # where round the ring, how high, its radius

enum { BRASS, GOLD, COPPER, BLUE, STEEL, RUBY }
# Each cog: [teeth, the cog that drives it (-1 the rail), where: degrees round the ring for one on the rail (90 the front), else the
#  direction from its driver's middle (90 away from the rail), its lean (0 flat, 90 standing), metal, spokes (0 a full disc, -1 the spring's drum)]
const COGS := [
	[20, -1, 66.0, 90.0, GOLD, 5], [10, 0, 138.0, 0.0, COPPER, 0],
	[16, -1, 107.0, 42.0, BRASS, 5], [10, 2, 168.0, 0.0, BLUE, 0],
	[18, -1, 149.0, 84.0, COPPER, 4],
	[20, -1, 186.0, 16.0, GOLD, -1],
	[12, -1, 217.0, 55.0, BLUE, 4],
	[20, -1, 254.0, 80.0, BRASS, 6], [12, 7, 146.0, 0.0, GOLD, 4],
	[16, -1, 330.0, 24.0, COPPER, 5],
	[15, -1, 12.0, 50.0, GOLD, 4],
]

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var h := C.halo("ClockworkHalo", hull, 0.07, -0.12)
	if not _cache.has("code"):
		_cache["code"] = _motion() + LOOK
	C.put(h[1], "Works", _mesh(), C.mat("clockwork", _cache["code"], {"dark": "#1c0f05"})).extra_cull_margin = 0.02
	return h[0]


# ---------------- the gear train ----------------

# A wheel's own frame at angle a round the ring: x along the ring, y away from the rail, z its outer face.
static func _lean(a: float, lean: float) -> Basis:
	return Basis(-C.around(a), C.radial(a) * cos(lean) + Vector3.UP * sin(lean), C.radial(a) * sin(lean) - Vector3.UP * cos(lean))


# Every wheel, the rail first: n teeth, pitch radius r, frame f, speed w (radians a second about its z) and a0, where its
# first tooth stands at rest.
static func wheels() -> Array:
	var out := [{"n": RAIL_N, "r": RP, "f": Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3.ZERO), "w": TAU * BEAT / RAIL_N, "a0": 0.0}]
	for q: Array in COGS:
		var r: float = M * int(q[0]) * 0.5
		var by: Dictionary = out[int(q[1]) + 1]
		var ang := deg_to_rad(q[2])
		var ba: Basis
		var touch: Vector3
		var mid: Vector3
		if int(q[1]) < 0:
			ba = _lean(ang, deg_to_rad(q[3]))
			touch = C.radial(ang) * RP + Vector3.UP * YP
			# (a leaning one stands a hair off: the rail's teeth have square corners)
			mid = touch + ba.y * (r + 0.0016 * sin(2.0 * deg_to_rad(q[3])))
		else:
			# (in its driver's own plane, beside it)
			ba = (by["f"] as Transform3D).basis
			var to := ba.x * cos(ang) + ba.y * sin(ang)
			touch = (by["f"] as Transform3D).origin + to * float(by["r"])
			mid = touch + to * r
		var g := {"n": int(q[0]), "r": r, "f": Transform3D(ba, mid)}
		# where they touch their teeth run the same way at the same speed, one's tooth in the middle of the other's gap
		var a1 := _facing(by, touch)
		var a2 := _facing(g, touch)
		var way := signf(_runs(by, a1).dot(_runs(g, a2)))
		g["w"] = way * float(by["w"]) * int(by["n"]) / int(g["n"])
		g["a0"] = a2 + way * ((float(by["a0"]) - a1) * int(by["n"]) / TAU + 0.5) * TAU / int(g["n"])
		out.append(g)
	return out


static func _facing(g: Dictionary, p: Vector3) -> float:
	var q := (g["f"] as Transform3D).affine_inverse() * p
	return atan2(q.y, q.x)


static func _runs(g: Dictionary, a: float) -> Vector3:
	return (g["f"] as Transform3D).basis * Vector3(-sin(a), cos(a), 0)


static func _balance() -> Transform3D:
	var a := deg_to_rad(BALANCE[0])
	return Transform3D(_lean(a, PI * 0.5), C.radial(a) * RP + Vector3.UP * float(BALANCE[1]))


# The train as the shader needs it, written into its code. Number 0 is the rail, then the cogs, then the balance.
static func _motion() -> String:
	var at := []
	var ax := []
	var w := []
	var n := []
	for g: Dictionary in wheels() + [{"f": _balance(), "w": 0.0, "n": 1}]:
		var f: Transform3D = g["f"]
		at.append("vec3(%.7f, %.7f, %.7f)" % [f.origin.x, f.origin.y, f.origin.z])
		ax.append("vec3(%.7f, %.7f, %.7f)" % [f.basis.z.x, f.basis.z.y, f.basis.z.z])
		w.append("%.9f" % float(g["w"]))
		n.append("%.1f" % float(g["n"]))
	var s := at.size()
	return "const int BALANCE = %d;\nconst vec3 AT[%d] = { %s };\nconst vec3 AX[%d] = { %s };\nconst float SPEED[%d] = { %s };\nconst float TEETH[%d] = { %s };\n" % [
			s - 1, s, ", ".join(at), s, ", ".join(ax), s, ", ".join(w), s, ", ".join(n)]


# ---------------- shapes ----------------

# What a piece turns with (31 nothing), its metal, and which kind of face it is.
static func _who(id: int, metal: int, kind := 0) -> Color:
	return Color(id / 32.0, metal / 8.0, kind / 8.0)


static func _mesh() -> ArrayMesh:
	if not _cache.has("works"):
		var b = C.bag()
		var ws := wheels()
		_frame(b)
		_rail(b, ws[0])
		for i in COGS.size():
			_cog(b, i, ws[i + 1])
			_mount(b, i, ws)
		_swing(b)
		_cache["works"] = b.commit_rigid()
	return _cache["works"]


# Turned on a lathe about f's z: `prof` rows of (out, along), its outside on the right hand as it goes. Every step is a face of
# its own with crisp edges unless `soft`. UV.x round it, UV2 (out, along); a cap's UV2 is where on it, in meters.
static func _turned(b, f: Transform3D, prof: Array, sides: int, col: Color, part: float, soft := false, kinds := []) -> void:
	b.group()
	for i in prof.size() - 1:
		var p: Vector2 = prof[i]
		var q: Vector2 = prof[i + 1]
		if not soft:
			b.group()
		var c := col
		if i < kinds.size():
			c.b = int(kinds[i]) / 8.0
		b.paint(c, part)
		var cap := p.x == 0.0 or q.x == 0.0
		var o2 := Vector2(q.y - p.y, p.x - q.x)
		var v := []
		for j in sides + 1:
			var a := TAU * j / sides
			var d := Vector2(cos(a), sin(a))
			for e: Vector2 in [p, q]:
				v.append(b.add(f * Vector3(d.x * e.x, d.y * e.x, e.y), Vector2(float(j) / sides, i), d * e.x if cap else e))
		for j in sides:
			var m := TAU * (j + 0.5) / sides
			var out: Vector3 = f.basis * Vector3(cos(m) * o2.x, sin(m) * o2.x, o2.y)
			if p.x > 0.0:
				b.tri(v[j * 2], v[j * 2 + 2], v[j * 2 + 1] if q.x > 0.0 else v[j * 2 + 1], out)
			if q.x > 0.0:
				b.tri(v[j * 2 + 2], v[j * 2 + 3], v[j * 2 + 1], out)


static func _quad(b, p: Array, uv: Array, uv2: Array, out: Vector3) -> void:
	b.group()
	var v := []
	for i in 4:
		v.append(b.add(p[i], uv[i], uv2[i]))
	b.tri(v[0], v[1], v[2], out)
	b.tri(v[0], v[2], v[3], out)


# A flat strip of plate in f's xy plane from z0 to z1, following `path` ([x, y, half its width]); `bevel` cuts its outer
# edges at a slant, the way fine watch bridges are. UV (where across, half the width), UV2 (x, y).
static func _strip(b, f: Transform3D, z0: float, z1: float, path: Array, bevel: float, col: Color, ends := true) -> void:
	var n := path.size()
	var sd := []
	for i in n:
		var p0 := Vector2(path[maxi(i - 1, 0)][0], path[maxi(i - 1, 0)][1])
		var p1 := Vector2(path[mini(i + 1, n - 1)][0], path[mini(i + 1, n - 1)][1])
		var t := (p1 - p0).normalized()
		sd.append(Vector2(-t.y, t.x))
	var at := func(i: int, s: float, inset: float, z: float) -> Array:
		var w: float = path[i][2]
		var x := s * maxf(w - inset, 0.0002)
		var q := Vector2(path[i][0], path[i][1]) + (sd[i] as Vector2) * x
		return [f * Vector3(q.x, q.y, z), Vector2(x, w - inset), q]
	var z2 := z1 - bevel
	for i in n - 1:
		for q: Array in [[1.0, bevel, z1, -1.0, bevel, z1, Vector3.BACK, 0], [1.0, 0.0, z0, -1.0, 0.0, z0, Vector3.FORWARD, 0], [1.0, 0.0, z0, 1.0, 0.0, z2, Vector3.LEFT, 2],
				[-1.0, 0.0, z0, -1.0, 0.0, z2, Vector3.RIGHT, 2], [1.0, 0.0, z2, 1.0, bevel, z1, Vector3(-1, 0, 1), 1], [-1.0, 0.0, z2, -1.0, bevel, z1, Vector3(1, 0, 1), 1]]:
			if int(q[7]) == 1 and bevel <= 0.0:
				continue
			var e := [at.call(i, q[0], q[1], q[2]), at.call(i, q[3], q[4], q[5]), at.call(i + 1, q[3], q[4], q[5]), at.call(i + 1, q[0], q[1], q[2])]
			var o: Vector3 = q[6]
			var m := ((sd[i] as Vector2) + (sd[i + 1] as Vector2)) * 0.5
			var out: Vector3 = f.basis * Vector3(-m.x * o.x, -m.y * o.x, o.z)
			var c := col
			c.b = int(q[7]) / 8.0
			b.paint(c, 3.0)
			_quad(b, [e[0][0], e[1][0], e[2][0], e[3][0]], [e[0][1], e[1][1], e[2][1], e[3][1]], [e[0][2], e[1][2], e[2][2], e[3][2]], out)
	if ends:
		var c := col
		c.b = 2 / 8.0
		b.paint(c, 3.0)
		for i: int in [0, n - 1]:
			var e := [at.call(i, 1.0, 0.0, z0), at.call(i, -1.0, 0.0, z0), at.call(i, -1.0, bevel, z1), at.call(i, 1.0, bevel, z1)]
			var t := Vector2((sd[i] as Vector2).y, -(sd[i] as Vector2).x) * (-1.0 if i == 0 else 1.0)
			_quad(b, [e[0][0], e[1][0], e[2][0], e[3][0]], [e[0][1], e[1][1], e[2][1], e[3][1]], [e[0][2], e[1][2], e[2][2], e[3][2]], f.basis * Vector3(t.x, t.y, 0))


static func _upright(p: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), p)


# The brass ring: a lip the rail runs on, and the broad engraved band that carries everything.
static func _frame(b) -> void:
	var prof := [Vector2(0.1195, -0.0088), Vector2(0.1372, -0.0106), Vector2(0.1392, -0.0130), Vector2(0.1556, -0.0130), Vector2(0.1568, -0.0117), Vector2(0.1568, -0.0042),
			Vector2(0.1554, -0.0025), Vector2(0.1358, -0.0025), Vector2(0.1345, -0.0062), Vector2(0.1195, -0.0062), Vector2(0.1195, -0.0088)]
	_turned(b, _upright(Vector3.ZERO), prof, 48, _who(31, BRASS), 0.0, false, [4, 0, 4, 0, 2, 0, 1, 0, 3, 3])


# The rail: a toothed wheel with nothing in its middle. Its teeth taper outward and upward both, so a flat cog meshes with
# them from outside and a standing one from above.
static func _rail(b, g: Dictionary) -> void:
	var f: Transform3D = g["f"]
	var ri := RP - ROOT * M
	var ro := RP + TIP * M
	var top := YP + TIP * M
	var low := YP - 1.7 * M
	var r0 := 0.1203
	var y1 := top + 0.0007
	var y0 := low - 0.0014
	var at := func(r: float, u: float, y: float) -> Vector3: return f * Vector3(r * cos(u * TAU / RAIL_N), r * sin(u * TAU / RAIL_N), y)
	for k in RAIL_N:
		# half its width at its four corners: foot low, tip low, foot high, tip high
		var w := [FOOT_W, 0.17, 0.165, TIP_W * 0.9]
		var p := {}
		for s: float in [-1.0, 1.0]:
			p[s] = [at.call(ri - 0.0004, k + s * float(w[0]), low), at.call(ro, k + s * float(w[1]), low), at.call(ri - 0.0004, k + s * float(w[2]), top), at.call(ro, k + s * float(w[3]), top)]
		var a: Array = p[-1.0]
		var c: Array = p[1.0]
		var rad: Vector3 = (at.call(1.0, k, 0.0) as Vector3)
		var run: Vector3 = (at.call(1.0, k + RAIL_N * 0.25, 0.0) as Vector3)
		var u4 := [Vector2(-1, 0), Vector2(-1, 1), Vector2(1, 1), Vector2(1, 0)]
		b.paint(_who(0, STEEL, 1), 1.0)
		var flat_ := [Vector2(ri, top), Vector2(ro, top), Vector2(ro, top), Vector2(ri, top)]
		_quad(b, [a[2], a[3], c[3], c[2]], u4, flat_, Vector3.UP)
		_quad(b, [a[1], a[3], c[3], c[1]], u4, [Vector2(ro, low), Vector2(ro, top), Vector2(ro, top), Vector2(ro, low)], rad)
		_quad(b, [a[0], a[1], a[3], a[2]], u4, [Vector2(ri, low), Vector2(ro, low), Vector2(ro, top), Vector2(ri, top)], -run)
		_quad(b, [c[0], c[1], c[3], c[2]], u4, [Vector2(ri, low), Vector2(ro, low), Vector2(ro, top), Vector2(ri, top)], run)
	_turned(b, f, [Vector2(ri, y0), Vector2(ri, y1), Vector2(r0 + 0.0008, y1), Vector2(r0, y1 - 0.0008), Vector2(r0, y0)], 48, _who(0, STEEL), 1.0, false, [2, 3, 0, 4])


static func _cog(b, i: int, g: Dictionary) -> void:
	var f: Transform3D = g["f"]
	var n: int = g["n"]
	var metal: int = COGS[i][4]
	var spokes: int = COGS[i][5]
	var id := i + 1
	var ri: float = float(g["r"]) - ROOT * M
	var ro: float = float(g["r"]) + TIP * M
	var rin := ri - (0.0040 if n > 14 else 0.0032)
	var a0: float = g["a0"]
	var put := func(r: float, u: float, z: float) -> int:
		var a := u * TAU / n
		return b.add(f * Vector3(r * cos(a + a0), r * sin(a + a0), z), Vector2(u, z), Vector2(r * cos(a), r * sin(a)))
	# its two faces: rim and teeth in one
	for s: float in [1.0, -1.0]:
		var out: Vector3 = f.basis.z * s
		b.group()
		b.paint(_who(id, metal, 0), 2.0)
		var v := []
		for k in n + 1:
			v.append([put.call(rin, k, TH * s), put.call(ri, k - FOOT_W, TH * s), put.call(ro, k - TIP_W, TH * s), put.call(ro, k + TIP_W, TH * s), put.call(ri, k + FOOT_W, TH * s)])
		for k in n:
			var q: Array = v[k]
			var q2: Array = v[k + 1]
			for t: Array in [[q[1], q[2], q[3]], [q[1], q[3], q[4]], [q[0], q[1], q[4]], [q[0], q[4], q2[0]], [q2[0], q[4], q2[1]]]:
				b.tri(t[0], t[1], t[2], out)
	# the flanks, tips and gaps
	b.paint(_who(id, metal, 1), 2.0)
	for k in n:
		var o := [[ri, k - FOOT_W], [ro, k - TIP_W], [ro, k + TIP_W], [ri, k + FOOT_W], [ri, k + 1 - FOOT_W]]
		for e in 4:
			b.group()
			var p: Array = o[e]
			var q: Array = o[e + 1]
			var u := [put.call(p[0], p[1], -TH), put.call(p[0], p[1], TH), put.call(q[0], q[1], TH), put.call(q[0], q[1], -TH)]
			var d: Vector3 = ((b.v[u[3]] as Vector3) - b.v[u[0]]).cross(f.basis.z)
			b.tri(u[0], u[1], u[2], d)
			b.tri(u[0], u[2], u[3], d)
	# inside the rim
	_turned(b, f, [Vector2(rin, TH), Vector2(rin, -TH)], n, _who(id, metal, 1), 4.0)
	var hub := 0.0042 if n < 11 else (0.0050 if n < 20 else 0.0060)
	if spokes == 0:
		_turned(b, f, [Vector2(hub * 0.8, -0.0010), Vector2(rin + 0.0002, -0.0010)], n, _who(id, metal, 3), 4.0)
		_turned(b, f, [Vector2(rin + 0.0002, 0.0010), Vector2(hub * 0.8, 0.0010)], n, _who(id, metal, 3), 4.0)
	elif spokes < 0:
		_drum(b, f, id, rin)
	else:
		for k in spokes:
			var path := []
			for t: float in ([0.0, 0.3, 0.65, 1.0] if n == 20 else [0.0, 1.0]):
				var r := lerpf(hub * 0.7, rin + 0.0006, t)
				var a := a0 + TAU * k / spokes + (0.5 * t * (1.6 - 0.6 * t) if n == 20 else 0.0)
				path.append([r * cos(a), r * sin(a), lerpf(0.0024, 0.0014, t) if n > 14 else lerpf(0.0021, 0.0015, t)])
			_strip(b, f, -0.0015, 0.0015, path, 0.0, _who(id, metal), false)
	# the hub: a collar each side, a blued screw on the inner one, the arbor going out to its bearing
	_turned(b, f, [Vector2(0, -0.0052), Vector2(hub * 0.5, -0.0052), Vector2(hub * 0.56, -0.0038)], 7, _who(id, GOLD if metal == BLUE else BLUE), 4.0, false, [2, 1])
	_turned(b, f, [Vector2(hub * 0.5, -0.0038), Vector2(hub, -0.0036), Vector2(hub, 0.0036), Vector2(0.0015, 0.0036)], 7, _who(id, BRASS if metal != BRASS else GOLD), 4.0, false, [3, 1, 3])
	_turned(b, f, [Vector2(0.0015, 0.0034), Vector2(0.0015, PLATE + 0.0004)], 5, _who(id, STEEL, 1), 4.0, true)


# The spring's drum: a floor, and the long steel spring coiled up on it.
static func _drum(b, f: Transform3D, id: int, rin: float) -> void:
	_turned(b, f, [Vector2(0.0, 0.0004), Vector2(rin + 0.0002, 0.0004)], 18, _who(id, BRASS, 4), 4.0)
	_turned(b, f, [Vector2(rin + 0.0002, 0.0016), Vector2(0.004, 0.0016)], 18, _who(id, BRASS, 5), 4.0)
	var turns := 4.4
	var n := int(turns * 13.0)
	b.paint(_who(id, STEEL, 0), 5.0)
	var rows := []
	for j in n + 1:
		var t := float(j) / n
		var a := t * turns * TAU
		# (wound tight at the core, looser outward)
		var r := lerpf(0.0072, rin - 0.0004, pow(t, 1.15))
		var d := Vector2(cos(a), sin(a))
		var row := []
		for q: Vector2 in [Vector2(-0.00065, 0.0006), Vector2(-0.00065, -0.0019), Vector2(0.00065, -0.0019), Vector2(0.00065, 0.0006)]:
			row.append(f * Vector3(d.x * (r + q.x), d.y * (r + q.x), q.y))
		rows.append([row, d, r])
	for j in n:
		var d: Vector2 = rows[j][1]
		var r3 := f.basis * Vector3(d.x, d.y, 0)
		for e in 3:
			var q := [rows[j][0][e], rows[j][0][e + 1], rows[j + 1][0][e + 1], rows[j + 1][0][e]]
			_quad(b, q, [Vector2(-1, e), Vector2(1, e), Vector2(1, e), Vector2(-1, e)], [Vector2(rows[j][2], 0), Vector2(rows[j][2], 0), Vector2(rows[j + 1][2], 0), Vector2(rows[j + 1][2], 0)], [-r3, -f.basis.z, r3][e])


# A ruby bearing in its gold collar, at z on f's axis.
static func _jewel(b, f: Transform3D, z: float, s: float) -> void:
	_turned(b, f, [Vector2(s * 1.6, z - 0.0004), Vector2(s * 1.45, z + 0.0010), Vector2(s * 0.96, z + 0.0008)], 8, _who(31, GOLD, 1), 4.0)
	_turned(b, f, [Vector2(s, z + 0.0003), Vector2(s * 0.7, z + 0.0015), Vector2(0, z + 0.0018)], 8, _who(31, RUBY, 0), 6.0, true)


# The round boss of a bridge over a bearing, and the ruby in it: r its radius, s the ruby's.
static func _boss(b, f: Transform3D, r: float, s: float, metal: int) -> void:
	_turned(b, f, [Vector2(0, PLATE - 0.0003), Vector2(r, PLATE - 0.0003), Vector2(r, PLATE + 0.0025), Vector2(r - 0.0009, PLATE + 0.0034), Vector2(0, PLATE + 0.0034)], 11, _who(31, metal, 1), 4.0, false, [0, 1, 6, 7])
	_jewel(b, f, PLATE + 0.0034, s)


# What holds cog i up: a bridge plate for one that stands, a turned pillar for one that leans; and a bridge on to the cog it drives.
static func _mount(b, i: int, ws: Array) -> void:
	if int(COGS[i][1]) >= 0:
		return
	var g: Dictionary = ws[i + 1]
	var f: Transform3D = g["f"]
	var r: float = g["r"]
	var next := -1
	for j in COGS.size():
		if int(COGS[j][1]) == i:
			next = j
	var stands: bool = float(COGS[i][3]) > 70.0
	var path := []
	if stands:
		path = _foot(b, f, r + 0.0052, deg_to_rad(COGS[i][2]))
	var steel := _who(31, STEEL)
	if stands:
		path.append([0, 0, 0.0036])
		_strip(b, f, PLATE, PLATE + 0.0028, path, 0.0008, steel)
	if stands or next >= 0:
		_boss(b, f, 0.0078, 0.0029, STEEL)
	if next >= 0:
		var a := deg_to_rad(COGS[next][2])
		var to := Vector2(cos(a), sin(a))
		var far: float = r + float(ws[next + 1]["r"])
		path = []
		for q: Array in [[0.004, 0.0044], [far * 0.42, 0.0030], [far, 0.0032]]:
			path.append([to.x * float(q[0]), to.y * float(q[0]), q[1]])
		_strip(b, f, PLATE + 0.0001, PLATE + 0.0027, path, 0.0008, steel)
		_boss(b, f * Transform3D(Basis(), Vector3(to.x, to.y, 0) * far), 0.0061, 0.0022, STEEL)
	if not stands:
		# the pillar, up to a round knob over the arbor's end; past the band's edge it stands on a drum of its own
		var q := f * Vector3(0, 0, PLATE + 0.0016)
		var rad := Vector2(q.x, q.z).length()
		var y0 := -0.0027 if rad < 0.149 else -0.0126
		var base := _upright(Vector3(q.x, 0, q.z))
		var prof := [Vector2(0.0074, y0), Vector2(0.0074, -0.0014), Vector2(0.0062, -0.0006), Vector2(0.0036, 0.0002)]
		if y0 < -0.01:
			prof.push_front(Vector2(0, y0))
		if q.y > 0.009:
			prof.append(Vector2(0.0027, lerpf(0.0, q.y - 0.004, 0.55)))
		_turned(b, base, prof, 9, _who(31, BRASS, 1), 4.0)
		_turned(b, base, [prof[-1], Vector2(0.0040, q.y - 0.0022), Vector2(0.0046, q.y), Vector2(0.0036, q.y + 0.0026), Vector2(0, q.y + 0.0040)], 8, _who(31, GOLD, 1), 4.0, true)


# A bridge's foot: a flange screwed down on the band. Gives back the path of the plate rising from it, as far as the boss.
static func _foot(b, f: Transform3D, down: float, a: float) -> Array:
	var fl := Transform3D(Basis(-C.around(a), C.radial(a), Vector3.UP), Vector3.ZERO)
	_strip(b, fl, -0.0030, -0.0006, [[0, 0.1350, 0.0112], [0, 0.1475, 0.0112], [0, 0.1512, 0.0080]], 0.0006, _who(31, STEEL))
	for s: float in [-0.0068, 0.0068]:
		_turned(b, fl * Transform3D(Basis(), Vector3(s, 0.1448, 0)), [Vector2(0.0026, -0.0008), Vector2(0.0024, 0.0006), Vector2(0, 0.0006)], 7, _who(31, BLUE), 4.0, false, [1, 2])
	return [[0, -down, 0.0104], [0, -down + 0.0060, 0.0096], [0, -down + 0.0105, 0.0062], [0, -down * 0.5, 0.0036], [0, minf(-0.0085, -down * 0.3), 0.0036]]


# The balance: a heavy gold rim on two arms with timing screws round it, its blued hairspring, and the bridge over them.
static func _swing(b) -> void:
	var f := _balance()
	var id := COGS.size() + 1
	var r: float = BALANCE[2]
	_turned(b, f, [Vector2(r - 0.0030, -0.0017), Vector2(r, -0.0017), Vector2(r, 0.0017), Vector2(r - 0.0030, 0.0017), Vector2(r - 0.0030, -0.0017)], 28, _who(id, GOLD, 1), 4.0, false, [3, 1, 3, 1])
	_strip(b, f, -0.0012, 0.0012, [[-r + 0.0014, 0, 0.0015], [-0.006, 0, 0.0021], [0, 0, 0.0046], [0.006, 0, 0.0021], [r - 0.0014, 0, 0.0015]], 0.0, _who(id, GOLD), false)
	for j in 8:
		var a := TAU * (j + 0.5) / 8.0
		var d := f.basis * Vector3(cos(a), sin(a), 0)
		_turned(b, Transform3D(Basis(f.basis.z, d.cross(f.basis.z), d), f.origin), [Vector2(0.0016, r - 0.0003), Vector2(0.0016, r + 0.0024), Vector2(0, r + 0.0024)], 5, _who(id, BLUE if j % 4 == 0 else BRASS, 1), 4.0)
	_turned(b, f, [Vector2(0, -0.0046), Vector2(0.0026, -0.0046), Vector2(0.0034, -0.0010)], 8, _who(id, BLUE), 4.0, false, [2, 1])
	_turned(b, f, [Vector2(0.0036, 0.0010), Vector2(0.0030, 0.0052), Vector2(0.0014, 0.0052), Vector2(0.0014, PLATE + 0.0004)], 8, _who(id, BRASS, 1), 4.0)
	# the hairspring: flat, three turns and a half
	var n := 50
	b.paint(_who(id, BLUE, 1), 5.0)
	var v := []
	b.group()
	for s: float in [1.0, -1.0]:
		for j in n + 1:
			var t := float(j) / n
			var a := t * 3.4 * TAU
			for w: float in [-0.0006, 0.0006]:
				var q := lerpf(0.0034, 0.0205, t) + w
				v.append(b.add(f * Vector3(cos(a) * q, sin(a) * q, 0.0044), Vector2(signf(w), t), Vector2(q, t)))
		var o := v.size() - (n + 1) * 2
		for j in n:
			b.tri(v[o + j * 2], v[o + j * 2 + 1], v[o + j * 2 + 3], f.basis.z * s)
			b.tri(v[o + j * 2], v[o + j * 2 + 3], v[o + j * 2 + 2], f.basis.z * s)
		b.group()
	var path := _foot(b, f, float(BALANCE[1]) + 0.0034, deg_to_rad(BALANCE[0]))
	path.append([0, 0, 0.0036])
	_strip(b, f, PLATE, PLATE + 0.0028, path, 0.0008, _who(31, STEEL))
	_boss(b, f, 0.0092, 0.0036, STEEL)


# ---------------- shader ----------------

const LOOK := """
uniform vec3 dark;
varying float wheel;
vec3 turn(vec3 v, vec3 ax, float a) { return v * cos(a) + cross(ax, v) * sin(a) + ax * dot(ax, v) * (1.0 - cos(a)); }
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	wheel = floor(vc.r * 32.0 + 0.5);
	int id = int(wheel);
	if (id <= BALANCE) {
		float a = SPEED[id] * TIME;
		if (id == BALANCE) {
			// to and fro, once in three seconds; the hairspring winds and unwinds with it, held at its outer end
			a = 1.75 * sin(TIME * TAU / 3.0);
			if (pt > 4.5) { a *= 1.0 - UV2.y; }
		}
		VERTEX = turn(VERTEX - AT[id], AX[id], a) + AT[id];
		NORMAL = turn(NORMAL, AX[id], a);
	}
}
// a line cut at distance d, w wide, where one pixel is e across
float cut(float d, float w, float e) { e = max(e, 0.00004); return (1.0 - smoothstep(w - e * 0.5, w + e, abs(d))) * clamp(2.2 * w / e, 0.2, 1.0); }
float marks(float u, float n, float r) { return (fract(u * n + 0.5) - 0.5) * TAU * r / n; }
// the bow of light on a face brushed in circles: t the way the brush went
float brushed(vec3 t, vec3 view, vec3 light, float sharp) {
	float a = dot(t, normalize(light + view));
	return pow(sqrt(max(1.0 - a * a, 0.0)), sharp);
}
void fragment() {
	float mt = floor(vc.g * 8.0 + 0.5);
	float kind = floor(vc.b * 8.0 + 0.5);
	float gr = 0.0;                // how deep in a cut
	float h = 0.0;                 // relief
	float edge = 0.0;              // a polished edge
	float shade = 1.0;             // where little light gets in
	float bow = 0.0;
	float below = 0.0;             // light thrown back up from under
	float x = UV2.x;
	float y = UV2.y;
	float px = length(fwidth(VERTEX)) * 0.7;
	vec3 light = normalize((VIEW_MATRIX * vec4(0.35, 0.8, 0.45, 0.0)).xyz);
	if (pt < 0.5) {
		// the brass ring
		float u = UV.x;
		float eu = fwidth(u) * TAU * 0.15;
		if (kind > 0.5 && kind < 1.5) {
			// its top: two waves plaited between lines, and a scale at the outer edge
			float ex = fwidth(x);
			float m = x - 0.1440;
			gr = max(cut(abs(m) - 0.0066, 0.00028, ex), cut(x - 0.1522, 0.0002, ex));
			float s = sin(u * TAU * 48.0) * 0.0046;
			float sl = 1.0 / sqrt(1.0 + pow(abs(cos(u * TAU * 48.0) * 0.0046 * 48.0 / 0.144), 2.0));
			gr = max(gr, max(cut((m - s) * sl, 0.0005, px), cut((m + s) * sl, 0.0005, px)) * step(abs(m), 0.006) * clamp(1.75 - px / 0.0007, 0.35, 1.0));
			gr = max(gr, cut(marks(u, 120.0, 0.153), 0.00035, eu) * step(0.1522, x));
			gr = max(gr, cut(marks(u, 24.0, 0.153), 0.0007, eu) * step(0.1522, x));
			edge = smoothstep(0.0013, 0.0, min(x - 0.1358, 0.1554 - x));
		} else if (kind > 1.5 && kind < 2.5) {
			// its outer side: reeded like a coin between two plain lines
			float ey = fwidth(y);
			float m = y + 0.0080;
			float n = u * 216.0;
			float far = clamp(1.5 - fwidth(n) * 2.2, 0.0, 1.0);
			float c1 = 0.5 + 0.5 * cos(n * TAU);
			float in_ = smoothstep(0.0024, 0.0021, abs(m));
			h = c1 * 0.0007 * far * in_;
			gr = in_ * mix(0.4, pow(max(1.0 - c1, 0.0), 1.5) * 0.85, far);
			gr = max(gr, cut(abs(m) - 0.0028, 0.0003, ey));
			edge = smoothstep(0.0030, 0.0036, abs(m));
		} else if (kind > 2.5 && kind < 3.5) {
			shade = 0.5;
		} else if (kind > 3.5) {
			// below: brushed round, with long rays engraved in it
			float ex = fwidth(x);
			gr = max(cut(x - 0.1412, 0.00025, ex), cut(x - 0.1540, 0.00025, ex));
			gr = max(gr, cut(marks(u, 72.0, x), 0.0009 * smoothstep(0.154, 0.1412, x), eu) * step(0.1412, x) * step(x, 0.154));
			gr = max(gr, cut(marks(u, 90.0, x), 0.00035, eu) * step(x, 0.137) * step(0.1225, x) * 0.8);
			// (seen from in front of him more than its top is: the rays polished, the ground between them dull)
			float ray = smoothstep(-eu, eu, 0.0058 * smoothstep(0.1545, 0.1405, x) - abs(marks(u + 0.5 / 72.0, 72.0, x))) * step(0.1412, x) * step(x, 0.154);
			below = 0.55;
			edge = 0.75 * ray;
		} else { edge = 0.7; }
	} else if (pt < 1.5) {
		// the rail
		if (kind > 0.5 && kind < 1.5) {
			edge = smoothstep(0.72, 1.0, abs(UV.x)) * 0.6;
			shade = mix(0.5, 1.0, smoothstep(0.1255, 0.1305, x) * 0.6 + 0.4 * smoothstep(-0.004, 0.0045, y));
		} else if (kind > 1.5 && kind < 2.5) {
			shade = 0.36;
		} else if (kind > 2.5 && kind < 3.5) {
			gr = cut(x - 0.1224, 0.0003, fwidth(x));
		} else if (kind > 3.5) {
			// inside: a minute track, every fifth mark long
			float eu = fwidth(UV.x) * TAU * 0.12;
			float ey = fwidth(y);
			gr = max(cut(y - 0.0036, 0.00022, ey), cut(y + 0.0036, 0.00022, ey));
			gr = max(gr, cut(marks(UV.x, 120.0, 0.12), 0.00035, eu) * step(0.0004, y) * step(y, 0.0036));
			gr = max(gr, cut(marks(UV.x, 24.0, 0.12), 0.0007, eu) * step(-0.0036, y) * step(y, 0.0036));
		} else { edge = 0.6; }
	} else if (pt < 2.5) {
		// a cog's faces and teeth: how far this spot is from the edge of the metal
		int id = int(wheel + 0.5);
		float n = TEETH[id];
		float r = length(UV2);
		float rp0 = 0.0036 * n * 0.5;
		float ri = rp0 - 1.15 * 0.0036;
		float rim = n > 14.5 ? 0.0040 : 0.0032;
		if (kind < 0.5) {
			float u = abs(fract(atan(UV2.y, UV2.x) / TAU * n + 0.5) - 0.5);
			float w = mix(0.295, 0.125, clamp((r - ri) / (2.05 * 0.0036), 0.0, 1.0));
			float side = (w - u) * TAU * r / n;
			float d = min(rp0 + 0.9 * 0.0036 - r, max(side, ri - r));
			d = min(d, r - (ri - rim));
			float bev = clamp(1.4 - px / 0.0007, 0.0, 1.0);
			edge = smoothstep(0.0008, 0.0002, d) * bev;
			h = -0.0006 * (1.0 - smoothstep(0.0, 0.0008, d)) * bev;
			gr = max(cut(r - (ri - 0.0006), 0.00026, px), rim > 0.0035 ? cut(r - (ri - 0.0027), 0.00022, px) : 0.0);
			vec3 t = dFdx(VERTEX) * dFdy(r) - dFdy(VERTEX) * dFdx(r);
			bow = brushed(normalize(t + vec3(1e-9)), VIEW, light, 26.0) * (0.75 + 0.5 * n3(vec3(r * 5200.0, wheel, 0.0)));
		} else {
			shade = mix(0.5, 1.0, smoothstep(ri, rp0 + 0.002, r));
			edge = 0.25 * smoothstep(0.0013, 0.0021, abs(UV.y));
		}
	} else if (pt < 3.5) {
		// spokes and bridges
		if (kind < 0.5) {
			float d = UV.y - abs(UV.x);
			if (wheel > 30.5) {
				// broad stripes ground across the bridges, each catching the light on one side
				float s = (UV2.x * 0.8 + UV2.y * 0.6) / 0.0034;
				float f = fract(s);
				shade = mix(0.93, 0.80 + 0.26 * f, clamp(1.4 - fwidth(s) * 2.0, 0.0, 1.0));
			} else {
				edge = smoothstep(0.0006, 0.0001, d) * clamp(1.4 - px / 0.0006, 0.0, 1.0);
			}
		} else if (kind < 1.5) { edge = 1.0; }
		else { shade = 0.8; }
	} else if (pt < 4.5) {
		// turned parts
		float r = length(UV2);
		if (kind > 1.5 && kind < 2.5) {
			// a screw head: the slot filed across it
			float s = cut(UV2.x * 0.8 + UV2.y * 0.6, 0.00042, px);
			gr = s;
			edge = 0.35 + cut(abs(UV2.x * 0.8 + UV2.y * 0.6) - 0.0007, 0.0002, px) * 0.6;
		} else if (kind > 2.5 && kind < 3.5) {
			gr = max(cut(x - 0.0088, 0.00025, px), cut(x - 0.0066, 0.00025, px)) * 0.8;
			float r2 = x;
			vec3 t = dFdx(VERTEX) * dFdy(r2) - dFdy(VERTEX) * dFdx(r2);
			bow = brushed(normalize(t + vec3(1e-9)), VIEW, light, 26.0) * 0.8;
		} else if (kind > 3.5 && kind < 4.5) {
			shade = 0.42 + 0.2 * smoothstep(0.02, 0.0, r);
		} else if (kind > 4.5 && kind < 5.5) {
			// the drum's lid: a rosette of petals cut in it
			float a = UV.x;
			float n = 12.0;
			float p = abs(fract(a * n) - 0.5) * 2.0;
			float q = (x - 0.008) / 0.019;
			float petal = p - sqrt(max(1.0 - pow(abs(q * 2.0 - 1.0), 2.0), 0.0)) * 0.86;
			gr = cut(petal * x * PI / n, 0.0004, px) * step(0.0, q) * step(q, 1.0);
			gr = max(gr, max(cut(x - 0.0075, 0.0003, px), cut(x - 0.0278, 0.0003, px)));
			edge = 0.4 * smoothstep(0.0, -0.3, petal) * step(0.0, q) * step(q, 1.0);
		} else if (kind > 5.5) {
			// (a boss: its cut edge and its top, the light going round it)
			edge = kind > 6.5 ? 0.0 : 1.0;
		} else { edge = 0.3; }
	} else if (pt < 5.5) {
		// springs
		edge = kind > 0.5 ? 0.5 : (UV.y > 0.5 && UV.y < 1.5 ? 0.9 : 0.0);
		shade = kind > 0.5 || (UV.y > 0.5 && UV.y < 1.5) ? 1.0 : 0.55;
	}
	NORMAL = relief(VERTEX, NORMAL, h - gr * 0.0004);
	vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
	float old = n3(rp * 46.0) * 0.55 + n3(rp * 150.0) * 0.45;
	vec3 c;
	vec3 hot;
	vec3 stain;
	if (mt < 0.5) { c = metal(vec3(0.26, 0.145, 0.04), vec3(0.70, 0.45, 0.145), vec3(0.98, 0.83, 0.46), rr); hot = vec3(1.0, 0.89, 0.58); stain = vec3(0.26, 0.17, 0.06); }
	else if (mt < 1.5) { c = gilt(rr); hot = vec3(1.0, 0.96, 0.74); stain = vec3(0.45, 0.26, 0.07); }
	else if (mt < 2.5) { c = metal(vec3(0.27, 0.075, 0.03), vec3(0.80, 0.36, 0.19), vec3(1.0, 0.76, 0.6), rr); hot = vec3(1.0, 0.82, 0.68); stain = vec3(0.24, 0.10, 0.07); }
	else if (mt < 3.5) { c = metal(vec3(0.015, 0.03, 0.17), vec3(0.06, 0.2, 0.68), vec3(0.42, 0.68, 1.0), rr); hot = vec3(0.62, 0.84, 1.0); stain = vec3(0.17, 0.09, 0.36); }
	else { c = silver(rr); hot = vec3(1.0); stain = vec3(0.25, 0.25, 0.3); }
	if (mt > 3.5 && pt < 1.5) { c = mix(c, c * vec3(1.05, 0.98, 0.86), 0.7); }
	c = mix(c, stain, smoothstep(0.55, 0.28, old) * 0.42 * (1.0 - edge));
	c = mix(c, hot, clamp(bow * 0.42 + edge * 0.38, 0.0, 0.8) * (0.55 + 0.45 * smoothstep(-0.5, 0.5, rr.y)));
	c = mix(c, vec3(0.80, 0.55, 0.22), below * smoothstep(0.1, -0.5, rr.y) * (0.55 + 0.45 * edge));
	c *= shade;
	c = mix(c, dark, gr * (pt < 0.5 ? 0.62 : 0.8));
	float met = 0.36 * (1.0 - gr);
	float rough = mix(0.46, 0.27, edge);
	float glow = 0.17 * shade + 0.34 * below;
	SPECULAR = 0.5;
	if (pt > 5.5) {
		// a ruby: deep at its rim, light gathered low on the side away from the sky, one hard shine
		float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		c = mix(vec3(0.32, 0.0, 0.05), vec3(0.86, 0.03, 0.12), smoothstep(0.3, 0.95, face));
		c = mix(c, vec3(1.0, 0.36, 0.38), 0.7 * smoothstep(0.2, -0.6, rr.y));
		c = mix(c, vec3(1.0, 0.93, 0.93), smoothstep(0.80, 0.93, rr.y));
		met = 0.0;
		rough = 0.1;
		glow = 0.4;
	}
	ALBEDO = lin(c);
	METALLIC = met;
	ROUGHNESS = rough;
	EMISSION = lin(c) * glow;
}
"""
