# The dungeon's walls, rebuilt (Ted, Dec 1, on the bought-in art: "It may be a big job, but it needs to be done, either
# way"). The first lot of what was still KayKit: every straight, corner, window, door, barred, scaffolded and broken
# wall. Same sizes, same profile (a plinth, a waist, a coping), same openings, so old maps fit and play as they did.
#
# Walls are laid by the hundred, so the stone is the shader's work, not triangles: random ashlar in courses, each
# block its own tone, chipped edges, sunk mortar, damp and moss low down. Modelled: the plinth and coping with their
# chamfers, dressed stones round the openings, doors, bars, shutters, scaffolds.
#
#   _walls(k, arms)   wall along each arm out from the middle: [direction, length]
#   _panel(...)       one side of a stretch of wall with openings cut out of it, and their reveals
# The rest of the dungeon's building pieces are refined_stonework.gd's.
extends RefCounted

const CP = preload("res://scripts/classic_props.gd")
const RM = preload("res://scripts/refined_models.gd")
const P = preload("res://scripts/kitchen_parts.gd")

static var live := true

const STONE := Color(0.5, 0.5, 0.5)
const DARK := Color(0.33, 0.335, 0.35)
const OAK := Color(0.38, 0.25, 0.15)
const IRON := Color(0.16, 0.16, 0.17)
const HALF := 0.18
const LO := 0.38
const HI := 2.4
# the wall's outline: [height, half depth]
const FOOT := [[0.0, 0.375], [0.19, 0.375], [0.24, 0.345], [0.38, 0.18]]
const COPE := [[2.4, 0.18], [2.53, 0.345], [2.58, 0.375], [2.95, 0.375], [3.0, 0.34]]

const BUILDERS := {
	"dungeon/wall": "_piece", "dungeon/wall_half": "_piece", "dungeon/wall_endcap": "_piece", "dungeon/wall_half_endcap": "_piece",
	"dungeon/wall_corner": "_piece", "dungeon/wall_corner_small": "_piece", "dungeon/wall_Tsplit": "_piece", "dungeon/wall_crossing": "_piece",
	"dungeon/wall_doorway": "_piece", "dungeon/wall_doorway_scaffold": "_piece", "dungeon/wall_arched": "_piece",
	"dungeon/wall_archedwindow_open": "_piece", "dungeon/wall_archedwindow_gated": "_piece", "dungeon/wall_archedwindow_gated_scaffold": "_piece",
	"dungeon/wall_window_open": "_piece", "dungeon/wall_window_open_scaffold": "_piece", "dungeon/wall_window_closed": "_piece",
	"dungeon/wall_window_closed_scaffold": "_piece", "dungeon/wall_gated": "_piece", "dungeon/wall_scaffold": "_piece",
	"dungeon/wall_corner_scaffold": "_piece", "dungeon/wall_cracked": "_piece", "dungeon/wall_broken": "_piece",
	"dungeon/wall_pillar": "_piece", "dungeon/wall_shelves": "_piece", "dungeon/wall_sloped": "_piece", "dungeon/wall_half_endcap_sloped": "_piece",
	"dungeon/wall_Tsplit_sloped": "_piece", "dungeon/wall_corner_gated": "_piece", "dungeon/wall_open_scaffold": "_piece",
	"dungeon/wall_doorway_sides": "_piece", "dungeon/wall_doorway_Tsplit": "_piece",
}

const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
varying vec3 lp;
varying vec3 ln;
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() { lp = VERTEX; ln = NORMAL; }
void fragment() {
	vec3 col = COLOR.rgb;
	vec3 an = abs(ln);
	bool flatp = an.y > 0.75;
	vec2 q = flatp ? lp.xz : (an.x > an.z ? lp.zy : lp.xy);
	float n = vn(q * 1.7) * 0.6 + vn(q * 6.3) * 0.4;
	float fine = vn(q * 42.0);
	float px = max(fwidth(q.x), fwidth(q.y));
	float height = fine * 0.003;
	if (COLOR.a > 0.3) {
		// (the colour's alpha: 1 a wall; 0.75 courses at every height; 0.5 one piece of stone: refined_stonework.gd)
		bool wallk = COLOR.a > 0.9;
		bool rows = COLOR.a > 0.6;
		// courses of cut blocks, some split in two; on the plinth and the coping long single ones
		bool big = wallk && (lp.y < 0.385 || lp.y > 2.39);
		float ch = big ? 10.0 : 0.2525;
		float yy = big ? 0.5 : (q.y - 0.38) / ch;
		vec2 p = q + (vec2(vn(q * 3.1), vn(q * 3.1 + 7.0)) - 0.5) * 0.02;
		float row = big ? (lp.y < 1.0 ? 31.0 : 47.0) : floor(yy);
		float w = big ? 0.75 : 0.375 + 0.125 * step(0.5, h21(vec2(row, 2.0)));
		float x = p.x / w + (big ? 0.0 : 0.5 * mod(row, 2.0));
		float i = floor(x);
		vec2 f = vec2(fract(x), big ? 0.5 : fract((p.y - 0.38) / ch));
		float d = min(f.x, 1.0 - f.x) * w;
		if (!big) { d = min(d, min(f.y, 1.0 - f.y) * ch); }
		float id = h21(vec2(i, row) + 3.0);
		float s = h21(vec2(i, row) + 19.0);
		if (!big && s > 0.8) { d = min(d, abs(f.y - 0.5) * ch); id = fract(id + step(0.5, f.y) * 0.37); }
		else if (!big && s < 0.14) { d = min(d, abs(f.x - 0.45) * w); id = fract(id + step(0.45, f.x) * 0.41); }
		if (!rows) { d = 1.0; id = 0.2; }
		float chip = (fine - 0.5) * 0.008 + (vn(q * 13.0) - 0.5) * 0.012;
		float face = smoothstep(0.004, 0.016 + px, d + chip);
		vec3 stone = col * (0.74 + 0.42 * id) * (0.84 + 0.24 * n) * (0.92 + 0.14 * fine);
		stone = mix(stone, stone * vec3(1.1, 1.0, 0.86), step(0.72, fract(id * 7.7)) * 0.7);
		stone = mix(stone, stone * vec3(0.88, 0.95, 1.04), step(0.75, fract(id * 13.1)) * 0.6);
		float pit = smoothstep(0.7, 0.85, vn(q * 24.0));
		stone *= 1.0 - 0.22 * pit;
		col = mix(col * 0.42 * (0.8 + 0.4 * fine), stone, face);
		height += face * 0.016 + smoothstep(0.01, 0.07, d) * 0.005 - pit * 0.004 * face;
		float crk = 1.0 - smoothstep(0.0, 0.02 + px, abs(vn(q * 2.7 + 11.0) - 0.5));
		crk *= smoothstep(0.62, 0.74, vn(q * 1.1 + 31.0)) * face;
		col *= 1.0 - 0.5 * crk;
		float low = smoothstep(0.9, 0.0, lp.y + 0.35 * (n - 0.5));
		col *= 1.0 - 0.28 * low;                                                       // damp
		float moss = smoothstep(0.56, 0.74, vn(q * 3.7 + 5.0) + 0.16 * fine) * (0.6 * low + 0.45 * (1.0 - face) * smoothstep(1.6, 0.4, lp.y));
		if (ln.y > 0.6) { moss = max(moss, smoothstep(0.52, 0.74, vn(q * 2.9 + 9.0) + 0.14 * fine) * 0.5); }
		col = mix(col, mix(vec3(0.16, 0.21, 0.09), vec3(0.27, 0.31, 0.13), fine), moss * 0.8);
		float run = smoothstep(0.62, 0.85, vn(vec2(q.x * 4.0, q.y * 0.4))) * smoothstep(1.2, 2.4, lp.y) * step(lp.y, 2.41) * (wallk ? 1.0 : 0.0);
		col *= 1.0 - 0.25 * run;                                                       // what has run down from the coping
	} else {
		col *= (0.8 + 0.3 * n) * (0.9 + 0.16 * fine);
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.92;
	SPECULAR = 0.25;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad * (1.0 - smoothstep(0.02, 0.06, px)));
}
"""

static var _mats := {}


static func _mat(m: String) -> Material:
	match m:
		"stone": pass
		"wood": return CP._vmat("wood", 0.8)
		"iron": return RM._paint(Color.WHITE, 0.5, 0.55)
		_: return RM.dungeon()._mat(m)   # (what stands on the shelves)
	if not _mats.has("stone"):
		var sh := Shader.new()
		sh.code = SHADER
		var sm := ShaderMaterial.new()
		sm.shader = sh
		_mats["stone"] = sm
	return _mats["stone"]


static func _s(k: Dictionary, m: String) -> SurfaceTool:
	if not k.has(m):
		k[m] = P.begin()
	return k[m]


static func _piece(root: Node3D, id: String) -> void:
	var made: Array = RM._cached("m_" + id, func() -> Array:
		var k := {}
		_build(k, id.get_slice("/", 1))
		var out := []
		for m: String in k:
			if k[m] is SurfaceTool:
				var mesh := CP._end(k[m], true)
				if mesh.get_surface_count() > 0:
					out.append([m, mesh])
		return out)
	for e: Array in made:
		var mi := RM._put(root, e[1], _mat(e[0]))
		mi.name = "m_" + str(e[0]).replace(":", "_")


# ---------------------------------------------------------------- walls

# A stretch of wall from `a` to `b` metres along `d` (out from the middle): plinth, coping, and unless `bare` the
# waist between them. Ends are closed.
static func _run(st: SurfaceTool, d: Vector3, a: float, b: float, bare := false, foot := true) -> void:
	var n := d.cross(Vector3.UP)
	for part: Array in ([FOOT, COPE] if foot else [COPE]):
		var col := DARK
		for i in part.size() - 1:
			var p: Array = part[i]
			var q: Array = part[i + 1]
			for sg: float in [-1.0, 1.0]:
				P.grp(st)
				CP._quad(st, d * a + Vector3.UP * float(p[0]) + n * sg * float(p[1]), d * b + Vector3.UP * float(p[0]) + n * sg * float(p[1]),
						d * b + Vector3.UP * float(q[0]) + n * sg * float(q[1]), d * a + Vector3.UP * float(q[0]) + n * sg * float(q[1]), col, n * sg * (float(q[0]) - float(p[0])) + Vector3.UP * (float(p[1]) - float(q[1])))
			for e: Array in [[a, -d], [b, d]]:
				P.grp(st)
				var o: Vector3 = d * float(e[0])
				CP._quad(st, o + Vector3.UP * float(p[0]) - n * float(p[1]), o + Vector3.UP * float(p[0]) + n * float(p[1]), o + Vector3.UP * float(q[0]) + n * float(q[1]), o + Vector3.UP * float(q[0]) - n * float(q[1]), col, e[1])
		var top: Array = part[part.size() - 1]
		if part == COPE:
			P.grp(st)
			CP._quad(st, d * a + Vector3.UP * 3.0 - n * float(top[1]), d * b + Vector3.UP * 3.0 - n * float(top[1]), d * b + Vector3.UP * 3.0 + n * float(top[1]), d * a + Vector3.UP * 3.0 + n * float(top[1]), col.lightened(0.05), Vector3.UP)
			if bare:
				P.grp(st)
				CP._quad(st, d * a + Vector3.UP * HI - n * HALF, d * b + Vector3.UP * HI - n * HALF, d * b + Vector3.UP * HI + n * HALF, d * a + Vector3.UP * HI + n * HALF, col, Vector3.DOWN)
		elif bare:
			P.grp(st)
			CP._quad(st, d * a + Vector3.UP * LO - n * HALF, d * b + Vector3.UP * LO - n * HALF, d * b + Vector3.UP * LO + n * HALF, d * a + Vector3.UP * LO + n * HALF, col, Vector3.UP)
	if not bare:
		for sg: float in [-1.0, 1.0]:
			P.grp(st)
			CP._quad(st, d * a + Vector3.UP * LO + n * sg * HALF, d * b + Vector3.UP * LO + n * sg * HALF, d * b + Vector3.UP * HI + n * sg * HALF, d * a + Vector3.UP * HI + n * sg * HALF, STONE, n * sg)
		_end_face(st, d, a, -d)
		_end_face(st, d, b, d)


static func _end_face(st: SurfaceTool, d: Vector3, at: float, out: Vector3, y0 := LO, y1 := HI) -> void:
	var n := d.cross(Vector3.UP)
	P.grp(st)
	CP._quad(st, d * at + Vector3.UP * y0 - n * HALF, d * at + Vector3.UP * y0 + n * HALF, d * at + Vector3.UP * y1 + n * HALF, d * at + Vector3.UP * y1 - n * HALF, STONE, out)


# The square post where arms meet at an angle: the same outline turned through four sides.
static func _post(st: SurfaceTool) -> void:
	var all: Array = [FOOT, [[LO, HALF], [HI, HALF]], COPE]
	for j in all.size():
		var part: Array = all[j]
		for i in part.size() - 1:
			var p: Array = part[i]
			var q: Array = part[i + 1]
			for s in 4:
				var o := Basis(Vector3.UP, PI * 0.5 * s)
				P.grp(st)
				CP._quad(st, o * Vector3(-float(p[1]), p[0], p[1]), o * Vector3(float(p[1]), p[0], p[1]), o * Vector3(float(q[1]), q[0], q[1]), o * Vector3(-float(q[1]), q[0], q[1]),
						STONE if j == 1 else DARK, o * Vector3(0, float(p[1]) - float(q[1]), float(q[0]) - float(p[0])))
	P.grp(st)
	CP._quad(st, Vector3(-0.34, 3.0, -0.34), Vector3(0.34, 3.0, -0.34), Vector3(0.34, 3.0, 0.34), Vector3(-0.34, 3.0, 0.34), DARK.lightened(0.05), Vector3.UP)


# Just the post's plinth and coping (a barred corner).
static func _post_bare(st: SurfaceTool) -> void:
	for part: Array in [FOOT, COPE]:
		for i in part.size() - 1:
			var p: Array = part[i]
			var q: Array = part[i + 1]
			for s in 4:
				var o := Basis(Vector3.UP, PI * 0.5 * s)
				P.grp(st)
				CP._quad(st, o * Vector3(-float(p[1]), p[0], p[1]), o * Vector3(float(p[1]), p[0], p[1]), o * Vector3(float(q[1]), q[0], q[1]), o * Vector3(-float(q[1]), q[0], q[1]), DARK, o * Vector3(0, float(p[1]) - float(q[1]), float(q[0]) - float(p[0])))
		var y := LO if part == FOOT else HI
		P.grp(st)
		CP._quad(st, Vector3(-HALF, y, -HALF), Vector3(HALF, y, -HALF), Vector3(HALF, y, HALF), Vector3(-HALF, y, HALF), DARK, Vector3.UP if part == FOOT else Vector3.DOWN)
	P.grp(st)
	CP._quad(st, Vector3(-0.34, 3.0, -0.34), Vector3(0.34, 3.0, -0.34), Vector3(0.34, 3.0, 0.34), Vector3(-0.34, 3.0, 0.34), DARK.lightened(0.05), Vector3.UP)


# The waist of a straight wall from x0 to x1 with a hole (an outline in x, y; it may run off the bottom) cut
# through it: both faces, and the reveal all round.
static func _pierced(st: SurfaceTool, x0: float, x1: float, hole: PackedVector2Array, y0 := LO) -> void:
	var c := 0.0
	for p in hole:
		c += p.x / hole.size()
	for half in 2:
		var side := PackedVector2Array([Vector2(x0 if half == 0 else c, y0), Vector2(c if half == 0 else x1, y0), Vector2(c if half == 0 else x1, HI), Vector2(x0 if half == 0 else c, HI)])
		for poly: PackedVector2Array in Geometry2D.clip_polygons(side, hole):
			var idx := Geometry2D.triangulate_polygon(poly)
			for sg: float in [-1.0, 1.0]:
				P.grp(st)
				for t in range(0, idx.size() - 2, 3):
					var a := poly[idx[t]]
					var b := poly[idx[t + 1]]
					var d := poly[idx[t + 2]]
					CP._tri(st, Vector3(a.x, a.y, sg * HALF), Vector3(b.x, b.y, sg * HALF), Vector3(d.x, d.y, sg * HALF), STONE, Vector3(0, 0, sg))
	_end_face(st, Vector3.RIGHT, x0, Vector3.LEFT, y0)
	_end_face(st, Vector3.RIGHT, x1, Vector3.RIGHT, y0)
	var cy := 0.0
	for p in hole:
		cy += p.y / hole.size()
	for i in hole.size():
		var a := hole[i]
		var b := hole[(i + 1) % hole.size()]
		if maxf(a.y, b.y) <= y0 + 0.001:
			continue
		var e := b - a
		var inn := Vector2(-e.y, e.x)
		if inn.dot(Vector2(c, cy) - (a + b) * 0.5) < 0.0:
			inn = -inn
		P.grp(st)
		CP._quad(st, Vector3(a.x, maxf(a.y, y0), -HALF), Vector3(b.x, maxf(b.y, y0), -HALF), Vector3(b.x, maxf(b.y, y0), HALF), Vector3(a.x, maxf(a.y, y0), HALF), STONE.darkened(0.08), Vector3(inn.x, inn.y, 0))


# An opening's outline: w wide from y0, round-headed if `arch` (its top at y1).
static func _outline(w: float, y0: float, y1: float, arch: bool) -> PackedVector2Array:
	var r := w * 0.5
	var out := PackedVector2Array([Vector2(-r, y0), Vector2(r, y0)])
	if not arch:
		out.append_array([Vector2(r, y1), Vector2(-r, y1)])
		return out
	var rise := minf(r, 0.5)
	for i in 13:
		var a := PI * i / 12.0
		out.append(Vector2(cos(a) * r, y1 - rise + sin(a) * rise))
	return out


# Dressed stones round an opening, both faces: jamb blocks long and short, wedge stones round the head, a sill.
static func _dressed(st: SurfaceTool, w: float, y0: float, y1: float, arch: bool, sill: bool) -> void:
	var r := w * 0.5
	var rise := minf(r, 0.5)
	var spring := y1 - rise if arch else y1
	var col := STONE.lightened(0.14)
	for sx: float in [-1.0, 1.0]:
		var n := maxi(2, int(round((spring - y0) / 0.26)))
		for i in n:
			var h := (spring - y0) / n
			var bw := 0.2 if i % 2 == 0 else 0.13
			P.sb(st, Vector3(sx * (r + bw * 0.5 - 0.015), y0 + h * (i + 0.5), 0), Vector3(bw, h - 0.012, HALF * 2.0 + 0.05), 0.012, Color(col.darkened(0.06 * (i % 3)), 0.0), Basis(), 1)
	if arch:
		var m := 9
		for i in m:
			var a := PI * (i + 0.5) / m
			var at := Vector3(cos(a) * (r + 0.075), spring + sin(a) * (rise + 0.075), 0)
			var dir := Vector2(cos(a) / r, sin(a) / rise).normalized()
			var len := PI * (r + rise) * 0.5 / m
			P.sb(st, at, Vector3(0.18 if i != m / 2 else 0.25, len * 1.16, HALF * 2.0 + (0.05 if i != m / 2 else 0.09)), 0.012, Color(col.darkened(0.06 * (i % 3)), 0.0), Basis(Vector3.BACK, dir.angle()), 1)
	else:
		P.sb(st, Vector3(0, y1 + 0.09, 0), Vector3(w + 0.4, 0.2, HALF * 2.0 + 0.06), 0.014, Color(col, 0.0), Basis(), 1)
	if sill:
		P.sb(st, Vector3(0, y0 - 0.04, 0), Vector3(w + 0.3, 0.1, HALF * 2.0 + 0.14), 0.014, Color(col.lightened(0.05), 0.0), Basis(), 1)


static func _bars(k: Dictionary, w: float, y0: float, y1: float, cols: int, rows: int) -> void:
	var st := _s(k, "iron")
	for i in cols:
		var x := lerpf(-w * 0.5, w * 0.5, (i + 1.0) / (cols + 1.0))
		P.tube(st, [Vector3(x, y0 - 0.04, 0), Vector3(x, y1 + 0.04, 0)], 0.021, IRON, 8)
	for j in rows:
		var y := lerpf(y0, y1, (j + 1.0) / (rows + 1.0))
		P.sb(st, Vector3(0, y, 0), Vector3(w + 0.06, 0.045, 0.05), 0.008, IRON.lightened(0.04), Basis(), 1)
		for i in cols:
			var x := lerpf(-w * 0.5, w * 0.5, (i + 1.0) / (cols + 1.0))
			P.sb(st, Vector3(x, y, 0), Vector3(0.066, 0.066, 0.066), 0.01, IRON.darkened(0.12), Basis(), 1)


# An oak door filling an arched opening: planks cut to the arch, straps, studs, a ring on both faces.
static func _door(k: Dictionary, w: float, y1: float) -> void:
	var wood := _s(k, "wood")
	var iron := _s(k, "iron")
	var r := w * 0.5
	var rise := minf(r, 0.5)
	var n := 6
	for i in n:
		var xa := -r + w * i / n + 0.006
		var xb := -r + w * (i + 1) / n - 0.006
		var ya := y1 - rise + rise * sqrt(maxf(1.0 - pow(xa / r, 2.0), 0.0))
		var yb := y1 - rise + rise * sqrt(maxf(1.0 - pow(xb / r, 2.0), 0.0))
		var col := OAK.darkened(0.09 * (i * 2 % 3))
		for sg: float in [-1.0, 1.0]:
			P.grp(wood)
			CP._quad(wood, Vector3(xa, 0.03, sg * 0.055), Vector3(xb, 0.03, sg * 0.055), Vector3(xb, yb, sg * 0.055), Vector3(xa, ya, sg * 0.055), col, Vector3(0, 0, sg))
			P.grp(wood)
			CP._quad(wood, Vector3(xa, 0.03, 0.055), Vector3(xa, 0.03, -0.055), Vector3(xa, ya, -0.055), Vector3(xa, ya, 0.055), col.darkened(0.5), Vector3.LEFT)
			P.grp(wood)
			CP._quad(wood, Vector3(xb, 0.03, 0.055), Vector3(xb, 0.03, -0.055), Vector3(xb, yb, -0.055), Vector3(xb, yb, 0.055), col.darkened(0.5), Vector3.RIGHT)
	P.hbox(wood, Vector3(0, y1 * 0.42, 0), Vector3(w - 0.06, y1 * 0.8, 0.07), OAK.darkened(0.55))
	for sg: float in [-1.0, 1.0]:
		for y: float in [0.42, 1.48]:
			P.sb(iron, Vector3(-0.08, y, sg * 0.062), Vector3(w - 0.2, 0.085, 0.018), 0.006, IRON, Basis(), 1)
			for i in 5:
				P.sb(iron, Vector3(-r + 0.14 + i * (w - 0.4) / 4.0, y, sg * 0.074), Vector3(0.03, 0.03, 0.012), 0.0, IRON.lightened(0.1), Basis(Vector3.BACK, PI * 0.25), 1)
		P.sb(iron, Vector3(r - 0.16, 1.0, sg * 0.06), Vector3(0.12, 0.2, 0.014), 0.006, IRON, Basis(), 1)
		P.tube(iron, P.arc(Vector3(r - 0.16, 0.97, sg * 0.085), Vector3.RIGHT, Vector3.UP, 0.075, 0.0, TAU, 12), 0.012, IRON.lightened(0.12), 5)


# A timber frame against the wall: posts, a head beam, braces, pegs.
static func _scaffold(k: Dictionary, x0 := -1.5, x1 := 1.5, xf := Transform3D.IDENTITY) -> void:
	P.into(_s(k, "wood"), xf, func(t: SurfaceTool):
		for sg: float in [-1.0, 1.0]:
			var z := sg * 0.25
			for x: float in [x0 + 0.1, x1 - 0.1]:
				P.sb(t, Vector3(x, 1.4, z), Vector3(0.15, 2.0, 0.14), 0.012, OAK.lightened(0.04), Basis(), 1)
			P.sb(t, Vector3((x0 + x1) * 0.5, 2.31, z), Vector3(x1 - x0 - 0.02, 0.16, 0.13), 0.012, OAK, Basis(), 1)
			for e: float in [1.0, -1.0]:
				var at: float = x0 + 0.1 if e > 0.0 else x1 - 0.1
				P.sb(t, Vector3(at + e * 0.26, 1.98, z), Vector3(0.11, 0.78, 0.09), 0.01, OAK.darkened(0.12), Basis(Vector3.BACK, -e * 0.72), 1))


static func _shutter(k: Dictionary, w: float, y0: float, y1: float) -> void:
	var st := _s(k, "wood")
	for sg: float in [-1.0, 1.0]:
		for i in 6:
			P.sb(st, Vector3(-w * 0.5 + w * (i + 0.5) / 6.0, (y0 + y1) * 0.5, sg * 0.12), Vector3(w / 6.0 - 0.012, y1 - y0, 0.05), 0.008, OAK.darkened(0.08 * (i % 3)), Basis(), 1)
		for y: float in [y0 + 0.18, y1 - 0.18]:
			P.sb(st, Vector3(0, y, sg * 0.16), Vector3(w + 0.16, 0.13, 0.05), 0.01, OAK.lightened(0.06), Basis(), 1)
		P.sb(st, Vector3(0, (y0 + y1) * 0.5, sg * 0.15), Vector3(0.1, sqrt(w * w + 0.4), 0.03), 0.008, OAK.lightened(0.02), Basis(Vector3.BACK, sg * 0.95), 1)
		for x: float in [-w * 0.4, w * 0.4]:
			P.sb(_s(k, "iron"), Vector3(x, (y0 + y1) * 0.5, sg * 0.152), Vector3(0.06, 0.3, 0.02), 0.006, IRON, Basis(), 1)


# A straight 3 m wall with an opening in its waist.
static func _opened(k: Dictionary, w: float, y0: float, y1: float, arch: bool, sill := true) -> void:
	var st := _s(k, "stone")
	_run(st, Vector3.RIGHT, -1.5, 1.5, true)
	_pierced(st, -1.5, 1.5, _outline(w, y0, y1, arch))
	_dressed(st, w, y0, y1, arch, sill)


# A wall that falls away: along d from a to b, its top raking from y0 down to y1 (the plinth runs on to `end`).
static func _raked(st: SurfaceTool, d: Vector3, a: float, b: float, y0: float, y1: float, end: float) -> void:
	var n := d.cross(Vector3.UP)
	for i in FOOT.size() - 1:
		var p: Array = FOOT[i]
		var q: Array = FOOT[i + 1]
		for sg: float in [-1.0, 1.0]:
			P.grp(st)
			CP._quad(st, d * a + Vector3.UP * float(p[0]) + n * sg * float(p[1]), d * end + Vector3.UP * float(p[0]) + n * sg * float(p[1]), d * end + Vector3.UP * float(q[0]) + n * sg * float(q[1]), d * a + Vector3.UP * float(q[0]) + n * sg * float(q[1]), DARK, n * sg + Vector3.UP * (float(p[1]) - float(q[1])))
		P.grp(st)
		CP._quad(st, d * end + Vector3.UP * float(p[0]) - n * float(p[1]), d * end + Vector3.UP * float(p[0]) + n * float(p[1]), d * end + Vector3.UP * float(q[0]) + n * float(q[1]), d * end + Vector3.UP * float(q[0]) - n * float(q[1]), DARK, d)
	P.grp(st)
	CP._quad(st, d * a + Vector3.UP * LO - n * HALF, d * end + Vector3.UP * LO - n * HALF, d * end + Vector3.UP * LO + n * HALF, d * a + Vector3.UP * LO + n * HALF, DARK.lightened(0.05), Vector3.UP)
	for sg: float in [-1.0, 1.0]:
		P.grp(st)
		CP._quad(st, d * a + Vector3.UP * LO + n * sg * HALF, d * b + Vector3.UP * LO + n * sg * HALF, d * b + Vector3.UP * y1 + n * sg * HALF, d * a + Vector3.UP * y0 + n * sg * HALF, STONE, n * sg)
	P.grp(st)
	CP._quad(st, d * a + Vector3.UP * y0 - n * HALF, d * a + Vector3.UP * y0 + n * HALF, d * b + Vector3.UP * y1 + n * HALF, d * b + Vector3.UP * y1 - n * HALF, Color(DARK.lightened(0.12), 0.5), Vector3.UP + d * 0.5)
	if y1 > LO + 0.01:
		_end_face(st, d, b, d, LO, y1)


# An open arched doorway through a straight wall, x0 to x1.
static func _archway(st: SurfaceTool, x0: float, x1: float, w := 1.5, top := 2.1) -> void:
	_run(st, -Vector3.RIGHT, w * 0.5, -x0, true)
	_run(st, Vector3.RIGHT, w * 0.5, x1, true)
	_run(st, Vector3.RIGHT, -w * 0.5, w * 0.5, true, false)
	_pierced(st, x0, x1, _outline(w, 0.0, top, true))
	_dressed(st, w, 0.0, top, true, false)


static func _build(k: Dictionary, id: String) -> void:
	var st := _s(k, "stone")
	var r := Vector3.RIGHT
	var z := Vector3.BACK
	var base := id.replace("_scaffold", "")
	match base:
		"wall", "wall_cracked":
			_run(st, r, -1.5, 1.5)
			if base == "wall_cracked":   # a great crack right across, stones shaken out of it, weeds in it
				for sg: float in [-1.0, 1.0]:
					var pts := [Vector2(-1.4, 1.1), Vector2(-1.0, 1.28), Vector2(-0.62, 1.2), Vector2(-0.2, 1.46), Vector2(0.18, 1.3), Vector2(0.5, 1.62), Vector2(0.92, 1.7), Vector2(1.4, 2.16)]
					for i in pts.size() - 1:
						var a: Vector2 = pts[i]
						var b: Vector2 = pts[i + 1]
						var w := 0.012 + 0.03 * sin(PI * (i + 0.5) / 7.0)
						P.grp(st)
						CP._quad(st, Vector3(a.x, a.y - w, sg * 0.1835), Vector3(b.x, b.y - w, sg * 0.1835), Vector3(b.x, b.y + w, sg * 0.1835), Vector3(a.x, a.y + w, sg * 0.1835), Color(0.05, 0.05, 0.05, 0.0), Vector3(0, 0, sg))
				for i in 16:
					var sx := fposmod(sin(i * 91.7) * 4375.5, 1.0)
					var sg := 1.0 if i % 2 == 0 else -1.0
					P.sb(st, Vector3(lerpf(-1.2, 1.2, sx), 0.045, sg * (0.38 + 0.03 * fposmod(sx * 7.0, 1.0))), Vector3.ONE * (0.03 + 0.04 * fposmod(sx * 13.0, 1.0)), 0.01, Color(STONE, 0.0), Basis(Vector3(1, 1, 0).normalized(), i * 1.3), 1)
		"wall_half": _run(st, r, 0.0, 1.5)
		"wall_half_endcap": _run(st, r, -1.5, 0.0)
		"wall_endcap": _run(st, r, 0.0, 0.8)
		"wall_corner", "wall_corner_small", "wall_Tsplit", "wall_crossing":
			var len := 0.75 if base == "wall_corner_small" else 1.5
			_post(st)
			_run(st, -r, 0.0, len)
			_run(st, z, 0.0, len)
			if base in ["wall_Tsplit", "wall_crossing"]:
				_run(st, r, 0.0, len)
			if base == "wall_crossing":
				_run(st, -z, 0.0, len)
		"wall_doorway":
			var hole := _outline(1.5, 0.0, 2.1, true)
			_run(st, -r, 0.75, 1.5, true)
			_run(st, r, 0.75, 1.5, true)
			_run(st, r, -0.75, 0.75, true, false)
			_pierced(st, -1.5, 1.5, hole)
			_dressed(st, 1.5, 0.0, 2.1, true, false)
			_door(k, 1.5, 2.1)
		"wall_arched":   # a blind arch: a niche let into each face
			_run(st, r, -1.5, 1.5)
			_dressed(st, 2.0, 0.4, 2.12, true, false)
		"wall_archedwindow_open": _opened(k, 1.5, 0.78, 2.02, true)
		"wall_archedwindow_gated":
			_opened(k, 1.1, 0.78, 2.02, true)
			_bars(k, 1.1, 0.78, 2.02, 4, 3)
		"wall_window_open": _opened(k, 1.0, 1.0, 2.0, false)
		"wall_window_closed":
			_opened(k, 1.0, 1.0, 2.0, false)
			_shutter(k, 1.12, 0.96, 2.04)
		"wall_gated":
			_opened(k, 2.2, 0.5, 2.3, false, false)
			_bars(k, 2.2, 0.45, 2.3, 7, 4)
		"wall_broken":
			_run(st, r, -1.5, 1.5, true)
			var hole := PackedVector2Array([Vector2(-0.42, 1.02), Vector2(0.1, 0.96), Vector2(0.62, 1.06), Vector2(0.72, 1.28), Vector2(0.86, 1.5), Vector2(0.6, 1.66), Vector2(0.22, 1.72), Vector2(0.02, 1.86), Vector2(-0.24, 1.7), Vector2(-0.46, 1.58), Vector2(-0.58, 1.3)])
			_pierced(st, -1.5, 1.5, hole)
			for i in hole.size():   # the broken stones round it, and what fell
				var p := hole[i]
				P.sb(st, Vector3(p.x, p.y, 0) + (Vector3(p.x - 0.14, p.y - 1.4, 0)).normalized() * 0.12, Vector3(0.22, 0.17, HALF * 2.0 + 0.04 + 0.02 * (i % 3)), 0.02, Color(STONE.darkened(0.06 * (i % 3)), 0.0), Basis(Vector3.BACK, 0.25 * sin(i * 2.3)), 1)
			for i in 12:
				var sx := fposmod(sin(i * 37.1) * 9137.5, 1.0)
				P.sb(st, Vector3(lerpf(-0.6, 0.8, sx), 0.3, (0.31 if i % 2 == 0 else -0.31)), Vector3.ONE * (0.07 + 0.07 * fposmod(sx * 13.0, 1.0)), 0.015, Color(STONE.darkened(0.1), 0.0), Basis(Vector3(1, 1, 0).normalized(), i * 1.3), 1)
		"wall_pillar":
			_run(st, r, -1.5, 1.5)
			load("res://scripts/refined_stonework.gd")._pillar(st)
		"wall_sloped":
			_run(st, r, -1.5, -0.75)
			_raked(st, r, -0.75, 1.27, 2.27, 0.38, 1.5)
		"wall_half_endcap_sloped":
			_run(st, r, -1.5, -0.75)
			_raked(st, r, -0.75, -0.17, 1.6, 1.02, 0.0)
		"wall_Tsplit_sloped":
			_post(st)
			_run(st, r, 0.0, 1.5)
			_run(st, -r, 0.0, 1.5)
			_run(st, z, 0.0, 0.75)
			_raked(st, z, 0.75, 1.3, 1.6, 1.02, 1.5)
		"wall_corner_gated":
			# both arms barred: bars right round the corner, an iron post where they meet, stone at the far ends
			_post_bare(st)
			for d: Vector3 in [-r, z]:
				_run(st, d, 0.0, 1.5, true)
				var n := d.cross(Vector3.UP)
				for sg: float in [-1.0, 1.0]:
					P.grp(st)
					CP._quad(st, d * 1.2 + Vector3.UP * LO + n * sg * HALF, d * 1.5 + Vector3.UP * LO + n * sg * HALF, d * 1.5 + Vector3.UP * HI + n * sg * HALF, d * 1.2 + Vector3.UP * HI + n * sg * HALF, STONE, n * sg)
				_end_face(st, d, 1.5, d)
				_end_face(st, d, 1.2, -d)
				var iron := _s(k, "iron")
				for i in 4:
					P.tube(iron, [d * (0.24 + 0.25 * i) + Vector3.UP * (LO - 0.04), d * (0.24 + 0.25 * i) + Vector3.UP * (HI + 0.04)], 0.021, IRON, 8)
				for j in 4:
					P.sb(iron, d * 0.62 + Vector3.UP * lerpf(LO, HI, (j + 1) / 5.0), Vector3(1.26, 0.045, 0.05) if absf(d.x) > 0.5 else Vector3(0.05, 0.045, 1.26), 0.008, IRON.lightened(0.04), Basis(), 1)
			P.sb(_s(k, "iron"), Vector3(0, (LO + HI) * 0.5, 0), Vector3(0.075, HI - LO + 0.06, 0.075), 0.01, IRON, Basis(), 1)
		"wall_open":   # (an opening left in a wall, framed in timber: only its coping and the frame)
			_run(st, r, -1.5, 1.5, true, false)
			var wood := _s(k, "wood")
			for sx: float in [-1.0, 1.0]:
				P.sb(wood, Vector3(sx * 1.4, 1.18, 0), Vector3(0.2, 2.36, 0.44), 0.014, OAK.lightened(0.04), Basis(), 1)
				P.sb(wood, Vector3(sx * 1.1, 1.98, 0), Vector3(0.12, 0.84, 0.2), 0.01, OAK.darkened(0.12), Basis(Vector3.BACK, sx * 0.76), 1)
			P.sb(wood, Vector3(0, 2.3, 0), Vector3(2.98, 0.22, 0.46), 0.014, OAK, Basis(), 1)
			return
		"wall_doorway_sides":
			_archway(st, -1.5, 1.5)
			for sx: float in [-1.0, 1.0]:
				P.into(st, Transform3D(Basis(), Vector3(sx * 1.5, 0, 0)), func(t: SurfaceTool): _run(t, z, -1.5, 1.5))
		"wall_doorway_Tsplit":
			_archway(st, -3.0, 3.0)
			for sx: float in [-1.0, 1.0]:
				P.into(st, Transform3D(Basis(), Vector3(sx * 1.5, 0, 0)), func(t: SurfaceTool): _run(t, z, 0.0, 1.5))
		"wall_shelves":
			_run(st, r, -1.5, 1.5)
			var rd = RM.dungeon()
			for y: float in [0.98, 1.72]:
				rd.g_shelf(k, Transform3D(Basis(), Vector3(0, y - 0.27, HALF + 0.235)), 1.5, 0.46)
			# a row of books, leaning; a small trunk; bottles
			var books := _s(k, "paper")
			for e: Array in [[-0.62, 1.72, 7], [0.2, 0.98, 6]]:
				for i in int(e[2]):
					var h := 0.24 + 0.07 * fposmod(i * 0.618, 1.0)
					var col: Color = [Color(0.45, 0.13, 0.11), Color(0.17, 0.26, 0.36), Color(0.34, 0.26, 0.14), Color(0.2, 0.31, 0.2)][(i * 3 + int(e[0] > 0.0)) % 4]
					var at := Vector3(float(e[0]) + i * 0.075, float(e[1]) + 0.03 + h * 0.5, HALF + 0.22)
					var lean := Basis(Vector3.BACK, 0.22 if i == int(e[2]) - 1 else 0.0)
					P.sb(books, at, Vector3(0.062, h, 0.24), 0.008, col, lean, 1)
					P.hbox(books, at + lean * Vector3(0, 0.004, -0.025), Vector3(0.046, h, 0.2), Color(0.84, 0.79, 0.66), lean)
			rd.g_bottle(k, Transform3D(Basis(), Vector3(0.2, 1.75, HALF + 0.24)), "B", "green")
			rd.g_bottle(k, Transform3D(Basis(), Vector3(0.48, 1.75, HALF + 0.22)), "A", "brown")
			rd.g_trunk(k, Transform3D(Basis(), Vector3(-0.38, 1.01, HALF + 0.24)), 0.52, 0.34, 0.34)
	if id.ends_with("_scaffold"):
		if base == "wall_corner":
			_scaffold(k, -1.5, 0.2)
			_scaffold(k, -1.5, 0.2, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO))
		else:
			_scaffold(k)
