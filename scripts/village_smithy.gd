# The village blacksmith's working parts (Dec 13, Ted's notes: the forge's coals "are just orange blobs", "the bellows
# are all wrong, and the coal and whatever those boards are - just doesn't look correct", "add a quenching trough",
# the weapon rack "right outside the front door" and its sword "garbage"). Called from refined_village_a.gd
# `_blacksmith`, writing into its buckets (k):
#   coal_bed   a bed of lumpy coal heaped on the hearth, embers glowing in the cracks and low down, ash at the edges
#   coal_heap  cold coal heaped in a bunker (the same lumps, no heat)
#   bellows    great bellows: two pear-shaped boards hinged at a nose block, pleated leather sides, an iron nozzle and
#              pipe into the hearth, on two trestles, worked by a rocker arm on a post and a chain down to the top board
#   trough     a dressed-stone quench trough with water in it
#   rack       a free-standing weapon rack with two swords hanging point-down (Armoury.g_sword: the armoury's own
#              blades, fuller, cross, wrapped grip, wheel pommel; built into "arm:<bucket>" buckets)
# The coals have their own shader ("coal" bucket, COAL_SHADER): vertex colour = the stone's colour, its alpha = heat.
# Embers glow in the cracks of each lump and on its underside, and swell and fade very slowly (one swell in ~12 s,
# each patch its own phase): never a flicker, and the brightest ember is kept under the glow threshold (0.95).
extends RefCounted

const CP = preload("res://scripts/classic_props.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const Armoury = preload("res://scripts/armoury.gd")

const IRON := Color(0.15, 0.145, 0.14)
const LEATHER := Color(0.25, 0.15, 0.09)
const BOARD := Color(0.47, 0.35, 0.23, 0.8)
const COAL := Color(0.085, 0.08, 0.075)
const EMBER_COAL := Color(0.2, 0.075, 0.045)
const ASH := Color(0.46, 0.45, 0.43)

const COAL_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
varying vec3 lp;
float hv(vec2 p) {
	ivec2 i = ivec2(floor(p));
	uint n = uint(i.x) * 1597334673u ^ uint(i.y) * 3812015801u;
	n = (n ^ (n >> 15u)) * 2246822519u;
	n ^= n >> 13u;
	return float(n & 65535u) / 65535.0;
}
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hv(i), hv(i + vec2(1.0, 0.0)), f.x), mix(hv(i + vec2(0.0, 1.0)), hv(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	lp = VERTEX;
}
void fragment() {
	vec3 base = pow(clamp(COLOR.rgb, 0.0, 1.0), vec3(2.2));
	float heat = clamp(COLOR.a, 0.0, 1.0);
	vec2 q = lp.xz * 31.0 + vec2(lp.y * 23.0, -lp.y * 17.0);
	float px = fwidth(q.x) + fwidth(q.y);
	float n1 = vn(q) * 0.65 + vn(q * 2.3 + 7.1) * 0.35;
	float crack = 1.0 - smoothstep(0.015, 0.07, abs(n1 - 0.5));
	crack = mix(crack, 0.3, smoothstep(0.4, 1.2, px));   // (finer than a pixel: an even glow, never a shimmer)
	float patch = vn(lp.xz * 4.0 + 3.3);
	float breath = 0.82 + 0.18 * sin(TIME * 0.5 + patch * 6.2832);   // (a slow swell, ~12 s, each patch its own)
	float h = heat * mix(heat * heat * 0.45, 1.0, crack) * breath;   // (cool faces stay black: the glow lives in the cracks)
	// ember colours as seen: deep red, orange, a hot yellow-orange heart; linear once
	vec3 ember = mix(vec3(0.62, 0.12, 0.03), vec3(0.97, 0.5, 0.13), smoothstep(0.25, 0.75, h));
	ember = mix(ember, vec3(1.0, 0.72, 0.32), smoothstep(0.8, 1.0, h));
	ALBEDO = base * (1.0 - 0.7 * heat);
	EMISSION = pow(ember, vec3(2.2)) * h * 0.85;   // (red tops out at 0.85: under the glow threshold)
	ROUGHNESS = mix(0.72, 0.9, heat);
	SPECULAR = 0.25;
}
"""

static var _coal_mat: ShaderMaterial
static var _rva: GDScript


static func _v() -> GDScript:
	if _rva == null:
		_rva = load("res://scripts/refined_village_a.gd")
	return _rva


static func coal_mat() -> ShaderMaterial:
	if _coal_mat == null:
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(COAL_SHADER)
		_coal_mat = ShaderMaterial.new()
		_coal_mat.shader = sh
	return _coal_mat


# A triangle with a colour per corner, facing `out` (Godot's fronts wind clockwise).
static func _tri3(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color, out: Vector3) -> void:
	if (b - a).cross(c - a).dot(out) > 0.0:
		var t := b
		b = c
		c = t
		var tc := cb
		cb = cc
		cc = tc
	st.set_color(ca)
	st.add_vertex(a)
	st.set_color(cb)
	st.add_vertex(b)
	st.set_color(cc)
	st.add_vertex(c)


const _T := 1.618034
const ICO_V := [Vector3(-1, _T, 0), Vector3(1, _T, 0), Vector3(-1, -_T, 0), Vector3(1, -_T, 0), Vector3(0, -1, _T), Vector3(0, 1, _T),
		Vector3(0, -1, -_T), Vector3(0, 1, -_T), Vector3(_T, 0, -1), Vector3(_T, 0, 1), Vector3(-_T, 0, -1), Vector3(-_T, 0, 1)]
const ICO_F := [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8],
		[3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]


# One angular lump (coal, ash, a stone): a jittered icosahedron, r across, squashed to `sq` of that in height, its
# colour and heat running from lo (underneath) to hi (on top). Flat facets.
static func lump(st: SurfaceTool, c: Vector3, r: float, sq: float, lo: Color, hi: Color, rng: RandomNumberGenerator) -> void:
	var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.3, 0.3))
	var pts := []
	for v: Vector3 in ICO_V:
		var p: Vector3 = b * (v.normalized() * r * rng.randf_range(0.74, 1.12))
		p.y *= sq
		pts.append(c + p)
	var cols := []
	for p: Vector3 in pts:
		cols.append(lo.lerp(hi, clampf((p.y - c.y) / (2.0 * r * sq) + 0.5, 0.0, 1.0)))
	for f: Array in ICO_F:
		var a: Vector3 = pts[f[0]]
		var bb: Vector3 = pts[f[1]]
		var cc: Vector3 = pts[f[2]]
		P.grp(st)
		_tri3(st, a, bb, cc, cols[f[0]], cols[f[1]], cols[f[2]], (a + bb + cc) / 3.0 - c)
	P.grp0(st)


# The fire: a bed of coal on the hearth at c (its floor), rx by rz, heaped to `heap` in the middle. A glowing floor
# under the lumps shows between them; the middle lumps are hot underneath, the outer ones dull, the rim ash.
static func coal_bed(k: Dictionary, c: Vector3, rx: float, rz: float, heap: float, rng: RandomNumberGenerator, n := 56) -> void:
	var st: SurfaceTool = _v()._s(k, "coal")
	# the floor of embers: hot in the middle, ashy at the rim (a fan, rings at 0.55 and 1.0)
	var ring := []
	var mid := []
	var NR := 16
	for i in NR:
		var a := TAU * i / NR
		ring.append(c + Vector3(cos(a) * rx, 0.004, sin(a) * rz))
		mid.append(c + Vector3(cos(a) * rx * 0.55, 0.004 + heap * 0.35, sin(a) * rz * 0.55))
	var hot := Color(EMBER_COAL.r, EMBER_COAL.g, EMBER_COAL.b, 1.0)
	var warm := Color(0.16, 0.08, 0.06, 0.75)
	var ash := Color(ASH.r * 0.62, ASH.g * 0.6, ASH.b * 0.58, 0.0)
	var top := c + Vector3(0, 0.004 + heap * 0.55, 0)
	P.grp(st)
	for i in NR:
		var j := (i + 1) % NR
		_tri3(st, top, mid[i], mid[j], hot, warm, warm, Vector3.UP)
		_tri3(st, mid[i], ring[i], ring[j], warm, ash, ash, Vector3.UP)
		_tri3(st, mid[i], ring[j], mid[j], warm, ash, warm, Vector3.UP)
	P.grp0(st)
	# the lumps: two layers, the second piled on the middle
	for i in n:
		var d := 0.0
		var a := 0.0
		if i < n * 0.7:
			d = sqrt(rng.randf()) * 0.98
		else:
			d = sqrt(rng.randf()) * 0.6
		a = rng.randf() * TAU
		var x := cos(a) * d * rx
		var z := sin(a) * d * rz
		var y := heap * (1.0 - d * d) * (0.55 if i < n * 0.7 else 1.0)
		if d > 0.82:   # ash and burnt-out cinders at the rim
			var r := rng.randf_range(0.02, 0.034)
			var g := rng.randf_range(0.0, 0.2)
			lump(st, c + Vector3(x, y + r * 0.2, z), r, 0.5, Color(ASH.r - g, ASH.g - g, ASH.b - g, 0.0), Color(ASH.r - g * 0.5, ASH.g - g * 0.5, ASH.b - g * 0.5, 0.0), rng)
		else:
			var r := rng.randf_range(0.032, 0.052)
			var heat := clampf(1.15 - d * 1.05 + rng.randf_range(-0.15, 0.1), 0.15, 1.0)
			var dull := rng.randf_range(0.0, 0.25)
			var lo := Color(EMBER_COAL.r, EMBER_COAL.g, EMBER_COAL.b, heat * 0.75)
			var hi := Color(COAL.r + dull * 0.1, COAL.g + dull * 0.1, COAL.b + dull * 0.1, heat * 0.22)
			lump(st, c + Vector3(x, y + r * 0.35, z), r, rng.randf_range(0.55, 0.8), lo, hi, rng)


# Cold coal heaped from y0 over a w x d patch (x, z), up to `h` in its middle: a mound, lumps over it.
static func coal_heap(k: Dictionary, c: Vector3, w: float, d: float, h: float, rng: RandomNumberGenerator, n := 34) -> void:
	var st: SurfaceTool = _v()._s(k, "coal")
	var dark := Color(COAL.r * 0.8, COAL.g * 0.8, COAL.b * 0.8, 0.0)
	var NX := 6
	var NZ := 5
	var pt := func(i: int, j: int) -> Vector3:
		var u := float(i) / NX * 2.0 - 1.0
		var v := float(j) / NZ * 2.0 - 1.0
		var e := clampf(1.0 - maxf(absf(u), absf(v)), 0.0, 1.0)
		return c + Vector3(u * w * 0.5, 0.004 + h * (1.0 - pow(1.0 - e, 2.0)) * (1.0 - 0.35 * absf(u)), v * d * 0.5)
	P.grp(st)
	for i in NX:
		for j in NZ:
			var a: Vector3 = pt.call(i, j)
			var b: Vector3 = pt.call(i + 1, j)
			var cc: Vector3 = pt.call(i + 1, j + 1)
			var dd: Vector3 = pt.call(i, j + 1)
			_tri3(st, a, b, cc, dark, dark, dark, Vector3.UP)
			_tri3(st, a, cc, dd, dark, dark, dark, Vector3.UP)
	P.grp0(st)
	for i in n:
		var u := rng.randf_range(-0.85, 0.85)
		var v := rng.randf_range(-0.85, 0.85)
		var e := clampf(1.0 - maxf(absf(u), absf(v)), 0.0, 1.0)
		var y := h * (1.0 - pow(1.0 - e, 2.0)) * (1.0 - 0.35 * absf(u))
		var r := rng.randf_range(0.035, 0.065)
		var g := rng.randf_range(0.0, 0.05)
		lump(st, c + Vector3(u * w * 0.5, y + r * 0.3, v * d * 0.5), r, rng.randf_range(0.6, 0.85), Color(COAL.r * 0.7, COAL.g * 0.7, COAL.b * 0.7, 0.0), Color(COAL.r + g, COAL.g + g, COAL.b + g * 1.2, 0.0), rng)


# A loop of chain link, along `along`, its flat facing `flat`.
static func _link(st: SurfaceTool, c: Vector3, along: Vector3, flat: Vector3, len: float, wid: float, r: float) -> void:
	var side := along.cross(flat).normalized()
	var pts := []
	for i in 10:
		var a := TAU * i / 10.0
		pts.append(c + along * cos(a) * len * 0.5 + side * sin(a) * wid * 0.5)
	pts.append(pts[0])
	P.tube(st, pts, r, IRON, 5)


# Great bellows lying along +x from `tip` (the front of its nose block; y = the bottom board's top), its nozzle and pipe
# going into the hearth at `into`. A rocker arm on a post behind (-z) works it by a chain to the top board's tail.
static func bellows(k: Dictionary, tip: Vector3, into: Vector3, rng: RandomNumberGenerator) -> void:
	var V := _v()
	var pl: SurfaceTool = V._s(k, "planks")
	var ir: SurfaceTool = V._s(k, "iron")
	var y0 := tip.y
	var LB := 0.82        # (the boards' straight part, then a round tail of radius WT)
	var WT := 0.32
	var HINGE := 0.13     # (the nose block: the top board is hinged at its back)
	var OPEN := 0.27      # (how far the top board's tail stands open)
	var TH := 0.045
	var full := LB + WT
	var SL := OPEN / (full - HINGE)
	var wfn := func(u: float) -> float: return 0.07 + (WT - 0.07) * (1.0 - pow(1.0 - clampf(u / LB, 0.0, 1.0), 2.0))
	var yb := func(u: float) -> float: return y0 + 0.055 + maxf(u - HINGE, 0.0) * SL   # (the top board's underside)
	# the outline: right side out to the tail, round it, back up the left side ([u, v] pairs)
	var right := []
	for i in 9:
		var u := LB * i / 8.0
		right.append(Vector2(u, wfn.call(u)))
	var tail := []
	for j in range(1, 8):
		var th := PI * 0.5 - PI * j / 8.0
		tail.append(Vector2(LB + cos(th) * WT, sin(th) * WT))
	var outline := right.duplicate()
	outline.append_array(tail)
	for i in range(8, -1, -1):
		outline.append(Vector2((right[i] as Vector2).x, -(right[i] as Vector2).y))
	var at := func(p: Vector2, y: float) -> Vector3: return Vector3(tip.x + p.x, y, tip.z + p.y)
	# the bottom board
	V._sheet(pl, outline.map(func(p: Vector2) -> Vector3: return at.call(p, y0)), TH, BOARD, Vector3.UP)
	# the top board: the outline from the hinge back, tilted open
	var upper := [Vector2(HINGE, wfn.call(HINGE))]
	for p: Vector2 in outline:
		if p.x > HINGE + 0.01 and p.y > 0.0:
			upper.append(p)
	var upper_l := []
	for p: Vector2 in outline:
		if p.x > HINGE + 0.01 and p.y <= 0.0:
			upper_l.append(p)
	upper.append_array(upper_l)
	upper.append(Vector2(HINGE, -wfn.call(HINGE)))
	V._sheet(pl, upper.map(func(p: Vector2) -> Vector3: return at.call(p, yb.call(p.x) + TH)), TH, BOARD.darkened(0.04), Vector3.UP)
	# the nose block the boards are nailed to, an iron band round it, the hinge strap
	P.hbox(pl, Vector3(tip.x + HINGE * 0.5, y0 + 0.02, tip.z), Vector3(HINGE, 0.13, 0.16), Color(0.42, 0.31, 0.21, 0.2))
	P.hbox(ir, Vector3(tip.x + 0.035, y0 + 0.02, tip.z), Vector3(0.035, 0.142, 0.172), IRON)
	var ang := atan(SL)
	for u: float in [HINGE + 0.04, 0.45, 0.88]:
		var w: float = wfn.call(minf(u, LB)) if u <= LB else WT
		P.hbox(ir, at.call(Vector2(u, 0.0), yb.call(u) + TH + 0.004), Vector3(0.04, 0.008, w * 2.0 - 0.02), IRON.lightened(0.05), Basis(Vector3.BACK, ang))
	# the leather: pleated sides between the boards, folds standing out more where the gap is wider
	var lp := []
	for p: Vector2 in upper:
		var q := p
		var r := maxf(absf(q.y) - 0.014, 0.01)
		if q.x > LB:
			var rel := q - Vector2(LB, 0.0)
			q = Vector2(LB, 0.0) + rel.normalized() * (rel.length() - 0.014)
		else:
			q.y = signf(q.y) * r
		lp.append(q)
	var nrm := []
	for i in lp.size():
		var a: Vector2 = lp[maxi(i - 1, 0)]
		var b: Vector2 = lp[mini(i + 1, lp.size() - 1)]
		var t := (b - a).normalized()
		var n := Vector2(t.y, -t.x)
		if n.dot((lp[i] as Vector2) - Vector2(LB * 0.6, 0.0)) < 0.0:
			n = -n
		nrm.append(n)
	var NF := 6
	var lv := func(i: int, j: int) -> Vector3:
		var p: Vector2 = lp[i]
		var gap: float = yb.call(p.x) - y0
		var puff := (0.006 + 0.13 * gap) if j % 2 == 1 else -0.004
		var q: Vector2 = p + (nrm[i] as Vector2) * puff
		return at.call(q, y0 + gap * float(j) / NF)
	var fold := LEATHER.darkened(0.3)
	var lt: SurfaceTool = V._s(k, "paint")
	for j in NF:
		P.grp(lt)
		var c0 := LEATHER if j % 2 == 1 else fold
		var c1 := LEATHER if (j + 1) % 2 == 1 else fold
		for i in lp.size() - 1:
			var a: Vector3 = lv.call(i, j)
			var b: Vector3 = lv.call(i + 1, j)
			var c: Vector3 = lv.call(i + 1, j + 1)
			var d: Vector3 = lv.call(i, j + 1)
			var o2: Vector2 = (nrm[i] as Vector2) + (nrm[i + 1] as Vector2)
			var o := Vector3(o2.x, 0.0, o2.y)
			_tri3(lt, a, b, c, c0, c0, c1, o)
			_tri3(lt, a, c, d, c0, c1, c1, o)
	# its front, against the nose block: the leather is wider than the block, and either side of it you looked into the
	# bellows (Dec 14)
	P.grp(lt)
	var last := lp.size() - 1
	for j in NF:
		var c0 := LEATHER if j % 2 == 1 else fold
		var c1 := LEATHER if (j + 1) % 2 == 1 else fold
		_tri3(lt, lv.call(0, j), lv.call(last, j), lv.call(last, j + 1), c0, c0, c1, Vector3.LEFT)
		_tri3(lt, lv.call(0, j), lv.call(last, j + 1), lv.call(0, j + 1), c0, c1, c1, Vector3.LEFT)
	P.grp0(lt)
	# the iron nozzle out of the nose, a pipe into the hearth
	var ny := y0 + 0.02
	P.into(ir, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(tip.x, ny, tip.z)), func(t: SurfaceTool) -> void:
		P.lathe(t, [[0.0, -0.002, IRON], [0.052, -0.002], [0.05, 0.03], [0.03, 0.17], [0.026, 0.21], [0.0, 0.21]], Vector3.ZERO, 12))
	var p0 := Vector3(tip.x - 0.19, ny, tip.z)
	P.tube(ir, [p0, p0 + Vector3(-0.07, 0.01, -0.04), Vector3(into.x + 0.02, into.y - 0.01, lerpf(p0.z, into.z, 0.6)), into], 0.024, IRON.lightened(0.04), 8)
	# the stand: two trestles
	for u: float in [0.32, 0.98]:
		var x := tip.x + u
		for s: float in [-1.0, 1.0]:
			V._beam(k, Vector3(x, 0.0, tip.z + s * 0.3), Vector3(x, y0 - 0.06, tip.z + s * 0.15), 0.07, 0.06, Vector3.RIGHT, Color(0.37, 0.28, 0.2), 200.0 + u + s)
		V._beam(k, Vector3(x, y0 - 0.075, tip.z - 0.26), Vector3(x, y0 - 0.075, tip.z + 0.26), 0.065, 0.06, Vector3.UP, Color(0.33, 0.25, 0.18), 202.0 + u)
		V._beam(k, Vector3(x, 0.18, tip.z - 0.27), Vector3(x, 0.18, tip.z + 0.27), 0.05, 0.045, Vector3.RIGHT, Color(0.33, 0.25, 0.18), 204.0 + u)
	# the rocker: a post behind, a bracket over the bellows, the arm along it, a handle at the forge end, the chain
	var PX := tip.x + 0.62
	var PZ := tip.z - 0.52
	V._beam(k, Vector3(PX, 0.0, PZ), Vector3(PX, 2.2, PZ), 0.13, 0.13, Vector3.BACK, Color(0.37, 0.28, 0.2), 210.0)
	V._beam(k, Vector3(PX, 2.13, PZ - 0.06), Vector3(PX, 2.13, tip.z + 0.08), 0.1, 0.09, Vector3.UP, Color(0.33, 0.25, 0.18), 211.0)
	V._beam(k, Vector3(PX, 1.62, PZ + 0.05), Vector3(PX, 2.08, tip.z - 0.02), 0.08, 0.07, Vector3.RIGHT, Color(0.37, 0.28, 0.2), 212.0)
	var arm_a := Vector3(tip.x - 0.3, 2.0, tip.z)     # (the handle end, over the forge)
	var arm_b := Vector3(tip.x + 1.06, 1.88, tip.z)   # (the chain end, over the tail)
	var piv := arm_a.lerp(arm_b, (PX - arm_a.x) / (arm_b.x - arm_a.x))
	V._beam(k, arm_a, arm_b, 0.085, 0.075, Vector3.BACK, Color(0.4, 0.3, 0.21), 213.0)
	P.hbox(ir, piv + Vector3(0, 0.07, 0), Vector3(0.05, 0.2, 0.11), IRON)
	V._rod(ir, piv - Vector3(0, 0, 0.07), piv + Vector3(0, 0, 0.07), 0.012, IRON, 8)
	V._rod(pl, arm_a + Vector3(0.05, -0.02, 0), arm_a + Vector3(0.05, -0.3, 0), 0.024, Color(0.5, 0.38, 0.26, 0.8), 8)
	V._rod(pl, arm_a + Vector3(0.05, -0.28, -0.09), arm_a + Vector3(0.05, -0.28, 0.09), 0.02, Color(0.5, 0.38, 0.26, 0.8), 8)
	P.tube(ir, P.arc(arm_b + Vector3(-0.04, -0.04, 0), Vector3.RIGHT, Vector3.DOWN, 0.035, 0.0, PI, 6), 0.008, IRON, 5)
	var ux := arm_b.x - 0.04 - tip.x
	var eye: Vector3 = at.call(Vector2(ux, 0.0), yb.call(ux) + TH + 0.006)
	P.tube(ir, P.arc(eye, Vector3.RIGHT, Vector3.UP, 0.03, 0.0, PI, 6), 0.008, IRON, 5)
	var ch_top := arm_b + Vector3(-0.04, -0.08, 0)
	var ch_bot: Vector3 = eye + Vector3(0, 0.03, 0)
	var nl := int(ceil((ch_top.y - ch_bot.y) / 0.048))
	for i in nl:
		var c := ch_top.lerp(ch_bot, (i + 0.5) / nl)
		_link(ir, c, Vector3.UP, Vector3.BACK if i % 2 == 0 else Vector3.RIGHT, 0.07, 0.036, 0.0065)


# A quench trough of dressed stone, its foot's middle at c, long along x: a plinth, four walls, water.
static func trough(k: Dictionary, c: Vector3, len: float, wid: float, h: float) -> void:
	var V := _v()
	var st: SurfaceTool = V._s(k, "stone")
	var dr := Color(0.6, 0.58, 0.54, 0.2)
	var t := 0.09
	V._prism(st, [Vector2(c.x - len * 0.5 - 0.03, c.z - wid * 0.5 - 0.03), Vector2(c.x + len * 0.5 + 0.03, c.z - wid * 0.5 - 0.03),
			Vector2(c.x + len * 0.5 + 0.03, c.z + wid * 0.5 + 0.03), Vector2(c.x - len * 0.5 - 0.03, c.z + wid * 0.5 + 0.03)], c.y, c.y + 0.08, dr.darkened(0.06), false)
	for s: float in [-1.0, 1.0]:
		P.hbox(st, c + Vector3(0, 0.08 + (h - 0.08) * 0.5, s * (wid * 0.5 - t * 0.5)), Vector3(len, h - 0.08, t), dr)
		P.hbox(st, c + Vector3(s * (len * 0.5 - t * 0.5), 0.08 + (h - 0.08) * 0.5 - 0.004, 0), Vector3(t, h - 0.088, wid - t * 2.0 - 0.004), dr.darkened(0.04))
	P.hbox(st, c + Vector3(0, 0.1, 0), Vector3(len - t * 2.0, 0.04, wid - t * 2.0), Color(0.3, 0.29, 0.27, 0.6))
	V._poly(V._s(k, "water"), [c + Vector3(-len * 0.5 + t, h - 0.1, -wid * 0.5 + t), c + Vector3(len * 0.5 - t, h - 0.1, -wid * 0.5 + t),
			c + Vector3(len * 0.5 - t, h - 0.1, wid * 0.5 - t), c + Vector3(-len * 0.5 + t, h - 0.1, wid * 0.5 - t)], Color(0.07, 0.09, 0.09), Vector3.UP)


# A free-standing weapon rack at c (its foot's middle), running along z, its front to +x: two posts on feet, a top rail
# the swords hang from by their crosses, a slotted board their points stand in. Two swords from the armoury.
static func rack(k: Dictionary, c: Vector3, rng: RandomNumberGenerator) -> void:
	var V := _v()
	var oak := Color(0.37, 0.28, 0.2)
	var L := 1.0
	for s: float in [-1.0, 1.0]:
		var z := c.z + s * L * 0.5
		V._beam(k, Vector3(c.x, 0.0, z), Vector3(c.x, 1.42, z), 0.09, 0.09, Vector3.RIGHT, oak, 220.0 + s)
		V._beam(k, Vector3(c.x - 0.26, 0.04, z), Vector3(c.x + 0.26, 0.04, z), 0.08, 0.08, Vector3.UP, oak.darkened(0.1), 222.0 + s)
		for e: float in [-1.0, 1.0]:   # little braces from the feet to the posts
			V._beam(k, Vector3(c.x + e * 0.2, 0.08, z), Vector3(c.x + e * 0.03, 0.32, z), 0.05, 0.045, Vector3.BACK, oak, 224.0 + s + e)
	V._beam(k, Vector3(c.x, 1.28, c.z - L * 0.5 - 0.05), Vector3(c.x, 1.28, c.z + L * 0.5 + 0.05), 0.07, 0.11, Vector3.UP, oak.darkened(0.05), 226.0)
	V._beam(k, Vector3(c.x, 0.5, c.z - L * 0.5 + 0.045), Vector3(c.x, 0.5, c.z + L * 0.5 - 0.045), 0.05, 0.12, Vector3.UP, oak.darkened(0.08), 227.0)
	# the swords: pommel up, crosses on the top rail, points down at the board
	var ka := {}
	var swords := [[c.z - 0.2, 1.0, "wheel"], [c.z + 0.2, 0.97, "stopper"]]
	for e: Array in swords:
		var len: float = e[1]
		var top := 1.335 + 0.018 + 0.214   # (the cross, 0.214 below the pommel, sits on the rail's top)
		var xf := Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, -1, 0), Vector3(1, 0, 0)), Vector3(c.x, top, float(e[0])))
		Armoury.g_sword(ka, xf, len, 0.15, 0.029, 0.21, "iron", false, e[2])
	for m: String in ka:
		k["arm:" + m] = ka[m]
