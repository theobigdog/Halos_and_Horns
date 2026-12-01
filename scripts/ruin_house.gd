# The Ruined House (hollow_buildings.gd kind "ruin"), worked over from scratch (Ted, Dec 1: "Go ahead and do a proper
# work-over of the Ruined House... It definitely still needed work"). It was four thin walls cut off at random and a
# scatter of boxes. Now: a two-storey stone farmhouse whose front right corner has come down. The gable end and its
# chimney still stand with a piece of the roof; a corner of the upper floor is still up there, and the rest of it
# has tipped down into the house in one slab that you can walk up (and hide under). A fireplace, peeling plaster and
# two wallpapers, windows with their frames hanging, the door off its top hinge, boards gone from the floor, the
# fallen corner spilled in and out in a mound you can climb, ivy over the gable, grass and a sapling come up inside.
#
# The same ground plan (9 x 7 m), door and lower windows as before, so maps that use it still work.
#   build()  Bld's part: everything solid, the walls, floors and beams, in this file's own materials (RUBBLE...)
#   dress()  what is too rough for boxes: rocks, ivy, grass, the sapling, shards, fallen slates
extends RefCounted

const Graphics = preload("res://scripts/graphics.gd")

# Bld materials (HollowBuildings._mat sends 200 and up here). BLOCK's and LEAF's colours are as seen, the others
# Bld's linear ones; FLAT is BLOCK for Bld.
enum { RUBBLE = 200, PAPER = 201, OLDWOOD = 202, SLATE = 203, BLOCK = 204, EARTH = 205, LEAF = 206 }

const W := 9.0
const D := 7.0
const TH := 0.38
const FLOOR := 0.15
const UP := 3.08          # the upper floor's top
const EAVES := 5.35
const RIDGE := 7.75
const WALLS := ["#a39c8e", "#b3a184", "#8e948c", "#958a88"]
const WOOD := Color(0.36, 0.31, 0.26)

const SHADER := """
shader_type spatial;
render_mode diffuse_burley, CULL;
uniform int mode = 0;
uniform bool detail = true;
varying vec3 lp;
varying vec3 on;

float h21(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
// rough stones laid in courses: how far from the joint, and the stone's own number
vec2 rubble(vec2 p) {
	p += (vec2(vn(p * 2.3), vn(p * 2.3 + 9.0)) - 0.5) * 0.11;
	float row = floor(p.y / 0.25);
	float w = 0.3 + 0.2 * h21(vec2(row, 3.0));
	float x = p.x + row * 0.37;
	float i = floor(x / w);
	float cut = 0.5 + 0.3 * (h21(vec2(i, row) + 7.0) - 0.5);    // some stones are split in two, side by side or one on the other
	vec2 f = vec2(fract(x / w), fract(p.y / 0.25));
	float d = min(min(f.x, 1.0 - f.x) * w, min(f.y, 1.0 - f.y) * 0.25);
	float id = h21(vec2(i, row));
	float s = h21(vec2(i, row) + 21.0);
	if (s > 0.72) { d = min(d, abs(f.y - cut) * 0.25); id = fract(id + step(cut, f.y) * 0.37); }
	else if (s < 0.2) { d = min(d, abs(f.x - cut) * w); id = fract(id + step(cut, f.x) * 0.41); }
	return vec2(d, id);
}

void vertex() {
	lp = VERTEX;
	on = NORMAL;
	if (mode == 6) {   // leaves stir
		VERTEX += NORMAL * 0.012 * sin(TIME * 1.7 + VERTEX.x * 3.0 + VERTEX.y * 2.0) * COLOR.a;
	}
}

void fragment() {
	vec3 col = COLOR.rgb;
	if (mode < 4 || mode == 5) { col = pow(max(col, vec3(0.0)), vec3(1.0 / 2.2)); }
	float rough = 0.92;
	float height = 0.0;
	if (detail) {
		vec3 an = abs(on);
		vec2 q = an.y > 0.6 ? lp.xz : (an.x > an.z ? lp.zy : lp.xy);
		float n = vn(q * 1.6) * 0.6 + vn(q * 6.0) * 0.4;
		float fine = vn(q * 38.0);
		float moss = smoothstep(0.35, 0.75, on.y) * smoothstep(0.28, 0.55, vn(q * 2.6 + 4.0) + 0.2 * fine);
		moss = max(moss, smoothstep(0.75, 0.0, lp.y) * smoothstep(0.42, 0.62, vn(q * 3.1 + 13.0) + 0.18 * fine) * 0.8);
		vec3 mosscol = mix(vec3(0.2, 0.27, 0.09), vec3(0.36, 0.4, 0.14), fine);
		if (mode == 0 || mode == 1) {
			vec2 r = rubble(UV);
			float face = smoothstep(0.008, 0.026, r.x + (fine - 0.5) * 0.012);
			vec3 stone = (mode == 1 ? vec3(0.55, 0.51, 0.45) : col) * (0.72 + 0.5 * r.y) * (0.86 + 0.2 * fine) * (0.88 + 0.2 * n);
			stone = mix(stone, stone * vec3(1.1, 0.93, 0.74), step(0.7, fract(r.y * 7.3)) * 0.5);
			vec3 mortar = vec3(0.46, 0.43, 0.38) * (0.55 + 0.5 * fine);
			vec3 wall = mix(mortar, stone, face);
			height = face * 0.02 + smoothstep(0.02, 0.09, r.x) * 0.008 + fine * 0.004 * face;
			float lichen = smoothstep(0.7, 0.78, vn(q * 5.3 + 31.0) + 0.1 * fine) * face;
			wall = mix(wall, mix(vec3(0.62, 0.62, 0.52), vec3(0.66, 0.5, 0.2), step(0.72, vn(q * 1.1))), lichen * 0.6);
			wall = mix(wall, mosscol, moss * (mode == 0 ? 1.0 : 0.4));
			wall *= mix(0.62, 1.0, smoothstep(0.0, 1.1, lp.y + 0.5 * n));   // damp at the foot
			if (mode == 1 && an.y < 0.5) {
				// plaster, and what is left of the paper on it: striped below, sprigged upstairs
				float left = vn(UV * 1.1 + 3.0) * 0.55 + vn(UV * 3.7) * 0.3 + vn(UV * 13.0) * 0.15;
				left += 0.12 * smoothstep(0.2, 1.6, lp.y) - 0.1 * smoothstep(4.2, 5.3, lp.y);
				float pl = smoothstep(0.42, 0.45, left);
				float pa = smoothstep(0.52, 0.535, left + 0.05 * (vn(UV * 22.0) - 0.5));
				vec3 plaster = vec3(0.76, 0.71, 0.6) * (0.75 + 0.3 * n) * (0.94 + 0.1 * fine);
				vec3 paper;
				if (lp.y < 3.0) {
					float s = fract(UV.x * 4.2);
					paper = mix(vec3(0.5, 0.36, 0.3), vec3(0.62, 0.52, 0.4), step(0.5, s));
					paper = mix(paper, vec3(0.42, 0.22, 0.2), 1.0 - smoothstep(0.015, 0.03, abs(s - 0.25)));
				} else {
					vec2 g = vec2(UV.x * 3.4 + 0.5 * mod(floor(UV.y * 3.4), 2.0), UV.y * 3.4);
					vec2 f = fract(g) - 0.5;
					float a = atan(f.y, f.x);
					paper = vec3(0.5, 0.55, 0.5);
					paper = mix(paper, vec3(0.64, 0.42, 0.4), 1.0 - smoothstep(0.1, 0.13, length(f) * (1.0 + 0.35 * cos(a * 5.0))));
					paper = mix(paper, vec3(0.32, 0.4, 0.28), 1.0 - smoothstep(0.02, 0.035, max(abs(f.x - 0.1 * sin(f.y * 9.0)), abs(f.y + 0.24) - 0.12)));
				}
				paper *= (0.62 + 0.4 * n) * (0.92 + 0.1 * fine);
				float drip = smoothstep(0.5, 0.8, vn(vec2(UV.x * 3.0, UV.y * 0.35))) * 0.45;      // water has run down it
				paper *= 1.0 - drip * vec3(0.5, 0.6, 0.75);
				wall = mix(wall, plaster, pl);
				wall = mix(wall, paper, pa * pl);
				wall = mix(wall, vec3(0.14, 0.15, 0.11), smoothstep(0.6, 0.75, vn(UV * 2.1 + 40.0)) * smoothstep(1.4, 0.2, lp.y) * 0.7);   // mould
				float edge = pl * (1.0 - smoothstep(0.45, 0.49, left));
				wall *= 1.0 - 0.3 * edge;
				height = mix(height, 0.03, pl) + pa * 0.004;
			}
			col = wall;
		} else if (mode == 2) {
			// weathered boards and beams: silver-grey, the grain standing proud, split along it, green where wet
			float gr = vn(vec2(UV.x * 1.3, UV.y * 60.0)) * 0.6 + vn(vec2(UV.x * 5.0, UV.y * 160.0)) * 0.4;
			float knot = smoothstep(0.2, 0.0, length(fract(vec2(UV.x * 0.9, UV.y * 4.0) + 0.3) - 0.5) - 0.02) * step(0.7, h21(floor(vec2(UV.x * 0.9, UV.y * 4.0) + 0.3)));
			float split = smoothstep(0.035, 0.0, abs(vn(vec2(UV.x * 1.1, UV.y * 17.0)) - 0.5)) * smoothstep(0.45, 0.65, vn(UV * vec2(0.9, 6.0) + 5.0));
			col = mix(col, vec3(0.5, 0.48, 0.45), 0.35 + 0.3 * n) * (0.6 + 0.6 * gr);
			col *= (1.0 - 0.75 * split) * (1.0 - 0.4 * knot);
			col = mix(col, mosscol * 0.75, moss * 0.6 * smoothstep(0.5, 0.75, vn(q * 1.3 + 2.0) + 0.15 * fine));
			height = gr * 0.004 - split * 0.01;
		} else if (mode == 3) {
			col *= 0.75 + 0.4 * n + 0.12 * fine;
			float pale = smoothstep(0.3, 0.45, dot(col, vec3(0.333)));      // (dressed stone, not slate)
			col = mix(col, mosscol, smoothstep(0.5, 0.72, vn(q * 3.3 + 8.0)) * 0.75 * (1.0 - pale));
			col *= 1.0 - pale * 0.3 * smoothstep(0.45, 0.8, vn(q * 2.1) * 0.6 + fine * 0.4);
			col = mix(col, mosscol * 0.8, moss * pale * 0.7 * smoothstep(0.35, 0.7, fine + 0.3 * n));
			rough = mix(0.7, 0.92, pale);
			height = fine * 0.002 + n * 0.003;
		} else if (mode == 4) {
			float pit = smoothstep(0.6, 0.85, vn(q * 22.0));
			col *= (0.7 + 0.42 * n) * (0.88 + 0.2 * fine) * (1.0 - 0.25 * pit);
			col = mix(col, vec3(0.62, 0.62, 0.52), smoothstep(0.72, 0.8, vn(q * 7.0 + 31.0)) * 0.5);
			col = mix(col, mosscol * 0.85, moss * 0.8 * smoothstep(0.4, 0.7, vn(q * 1.9 + 6.0) + 0.2 * fine));
			height = n * 0.01 + fine * 0.004 - pit * 0.005;
		} else if (mode == 5) {
			float peb = smoothstep(0.62, 0.7, vn(q * 15.0));
			col *= 0.65 + 0.45 * n + 0.15 * fine;
			col = mix(col, vec3(0.5, 0.48, 0.44) * (0.7 + 0.5 * fine), peb * 0.7);
			col = mix(col, vec3(0.42, 0.27, 0.12) * (0.6 + 0.7 * h21(floor(q * 11.0))), smoothstep(0.66, 0.72, vn(q * 11.0 + 50.0)) * 0.8);   // dead leaves
			col = mix(col, mosscol, smoothstep(0.5, 0.7, vn(q * 1.7 + 20.0)) * 0.6);
			height = n * 0.015 + peb * 0.012 + fine * 0.004;
		} else {
			col *= 0.8 + 0.35 * vn(q * 14.0);
			rough = 0.75;
		}
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = 0.25;
	if (detail && height != 0.0) {
		vec3 dpx = dFdx(VERTEX);
		vec3 dpy = dFdy(VERTEX);
		vec3 r1 = cross(dpy, NORMAL);
		vec3 r2 = cross(NORMAL, dpx);
		float det = dot(dpx, r1);
		vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
		NORMAL = normalize(abs(det) * NORMAL - grad);
	}
	if (mode == 6) {
		BACKLIGHT = ALBEDO * 0.35;
	}
}
"""

static var _mats := {}
static var _cache := {}


static func material(m: int, low: bool) -> ShaderMaterial:
	var key := m * 2 + int(low)
	if not _mats.has(key):
		var sk := "two" if m == LEAF else "one"
		if not _mats.has(sk):
			var sh := Shader.new()
			sh.code = SHADER.replace("CULL", "cull_disabled" if m == LEAF else "cull_back")
			_mats[sk] = sh
		var sm := ShaderMaterial.new()
		sm.shader = _mats[sk]
		sm.set_shader_parameter("mode", m - RUBBLE)
		sm.set_shader_parameter("detail", not low)
		_mats[key] = sm
	return _mats[key]


# How high each wall still stands, `u` along it (x for the front and back, z for the sides).
static func top_of(side: String, u: float) -> float:
	var pts: Array
	match side:
		"left":   # the gable, whole but for its front foot
			var g := EAVES + (RIDGE - EAVES) * (1.0 - absf(u) / (D * 0.5))
			pts = [[-3.5, 99.0], [0.9, 99.0], [1.5, 5.6], [2.1, 4.9], [2.7, 4.2], [3.5, 3.6]]
			return minf(g, _along(pts, u))
		"back":
			pts = [[-4.5, EAVES], [-1.0, EAVES], [-0.5, 5.0], [0.2, 4.1], [0.9, 3.3], [1.6, 2.9], [2.7, 2.6], [3.3, 1.7], [4.0, 2.3], [4.5, 2.6]]
		"front":
			pts = [[-4.5, 4.4], [-3.8, 4.9], [-2.9, 4.4], [-2.2, 3.5], [-0.4, 3.2], [0.6, 2.7], [1.4, 2.5], [2.9, 1.5], [3.5, 0.7], [4.5, 0.35]]
		_:
			pts = [[-3.5, 2.5], [-2.6, 1.9], [-1.6, 0.75], [-0.6, 0.35], [1.2, 0.2], [2.4, 0.4], [3.5, 0.35]]
	return _along(pts, u)


static func _along(pts: Array, u: float) -> float:
	for i in pts.size() - 1:
		if u >= float(pts[i][0]) and u <= float(pts[i + 1][0]):
			return lerpf(pts[i][1], pts[i + 1][1], (u - float(pts[i][0])) / (float(pts[i + 1][0]) - float(pts[i][0])))
	return float(pts[-1][1]) if u > float(pts[-1][0]) else float(pts[0][1])


# [side, axis, the wall's middle plane, from, to, openings [u, w, bottom, top, kind]]
static func _walls() -> Array:
	var hw := W * 0.5 - TH * 0.5
	var hd := D * 0.5 - TH * 0.5
	var e := D * 0.5 - TH
	return [
		["front", 0, hd, -W * 0.5, W * 0.5, [[-1.5, 1.7, FLOOR, 2.6, "door"], [2.2, 1.2, 1.0, 2.2, "win"]]],
		["back", 0, -hd, -W * 0.5, W * 0.5, [[-1.5, 1.2, 1.0, 2.2, "win"], [2.0, 1.2, 1.0, 2.2, "win"], [-2.7, 1.0, 3.85, 4.95, "win"]]],
		["left", 1, -hw, -e, e, [[1.95, 1.0, 1.0, 2.2, "win"]]],
		["right", 1, hw, -e, e, []],
	]


# The heaps of fallen stone: [middle, size, turn] of what is solid in them.
static func mounds() -> Array:
	return [
		[Vector3(3.9, 0.36, 1.35), Vector3(2.3, 0.72, 2.6), 0.2],
		[Vector3(4.0, 0.72, 1.6), Vector3(1.4, 0.7, 1.6), 0.5],
		[Vector3(5.0, 0.2, 1.2), Vector3(1.5, 0.4, 2.2), -0.2],
		[Vector3(2.9, 0.26, 2.45), Vector3(1.6, 0.5, 1.2), 0.3],
		[Vector3(3.2, 0.15, 3.95), Vector3(2.2, 0.36, 1.1), 0.1],
	]


# A timber from a to c, `wide` across (the way `across` points, or level) and `thick` the other way, its grain along it.
static func _board(b, a: Vector3, c: Vector3, wide: float, thick: float, col: Color, solid := false, across := Vector3.ZERO) -> void:
	var dir := (c - a).normalized()
	var x := across
	if x == Vector3.ZERO:
		x = Vector3.UP.cross(dir)
		if x.length() < 0.01:
			x = Vector3.RIGHT
	x = (x - dir * x.dot(dir)).normalized()
	b.grain = dir
	b.grain_off = Vector2(fposmod(a.x * 3.7 + c.z * 5.1, 9.0), fposmod(a.z * 4.3 + c.y * 2.9, 9.0))
	b.box(OLDWOOD, (a + c) * 0.5, Vector3(wide, thick, a.distance_to(c)), col, solid, Basis(x, dir.cross(x), dir))
	b.grain = Vector3.ZERO


static func build(b, look: int) -> void:
	var wall := Color(WALLS[look])
	var cut := Color(WALLS[look]).lightened(0.14)      # dressed stone
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var hw := W * 0.5
	var hd := D * 0.5
	_masonry(b, wall, cut)
	# ---- the ground floor: earth and joists, boards over the left of it (some gone), flags over the right
	b.ab(EARTH, Vector3(-hw + TH, 0.0, -hd + TH), Vector3(hw - TH, FLOOR - 0.06, hd - TH), Color(0.3, 0.24, 0.17), false, Vector3.ZERO)
	b.cbox(Vector3(0, FLOOR * 0.5, 0), Vector3(W - TH * 2.0, FLOOR, D - TH * 2.0))
	var gone := [3, 4, 11, 17, 18, 27]
	var i := 0
	var z := -hd + TH + 0.02
	while z < hd - TH - 0.1:
		if not i in gone:
			var x1 := 0.35 + rng.randf_range(-0.5, 0.25)
			if i % 7 == 2:   # (broken off short)
				x1 -= rng.randf_range(0.9, 1.8)
			_board(b, Vector3(-hw + TH + 0.01, FLOOR - 0.02, z + 0.1), Vector3(x1, FLOOR - 0.02, z + 0.1), 0.185, 0.036, WOOD.lightened(rng.randf_range(-0.1, 0.12)))
		z += 0.2
		i += 1
	for jx: float in [-3.6, -2.5, -1.4, -0.4]:
		_board(b, Vector3(jx, FLOOR - 0.07, -hd + TH + 0.012), Vector3(jx, FLOOR - 0.07, hd - TH - 0.012), 0.09, 0.06, WOOD.darkened(0.25))
	_hearth(b, wall)
	_upstairs(b, rng)
	_roof(b)
	# ---- fallen timbers: one propped on the mound, one leaning on the back wall, one across the door side
	_board(b, Vector3(1.0, FLOOR + 0.1, 2.35), Vector3(3.6, 1.0, 1.15), 0.2, 0.2, WOOD.darkened(0.1), true)
	_board(b, Vector3(3.35, FLOOR + 0.08, -1.0), Vector3(3.5, 1.45, -hd + TH + 0.1), 0.18, 0.18, WOOD.darkened(0.16), true)
	_board(b, Vector3(-3.2, FLOOR + 0.06, 2.6), Vector3(-2.5, FLOOR + 0.06, 0.4), 0.14, 0.12, WOOD, true)
	# the fallen corner: a mound you can climb (what it looks like is dress()'s rocks)
	for m: Array in mounds():
		b.cbox(m[0], m[1], Basis(Vector3.UP, m[2]))
	# the door, off its top hinge, leaning back against the wall inside
	var dc := Vector3(0.02, FLOOR + 1.1, hd - TH - 0.2)
	var db := Basis(Vector3.UP, 0.06) * Basis(Vector3.RIGHT, -0.12) * Basis(Vector3.BACK, 0.07)
	for k in 5:
		var off := db * Vector3((k - 2) * 0.178, 0, 0)
		_board(b, dc + off - db.y * 1.08, dc + off + db.y * (1.08 if k != 3 else 0.7), 0.17, 0.05, Color(0.24, 0.34, 0.3).lightened(0.04 * (k % 3)), false, db.x)
	for y: float in [-0.75, 0.0, 0.72]:
		_board(b, dc + db * Vector3(-0.43, y, -0.042), dc + db * Vector3(0.43, y, -0.042), 0.13, 0.035, Color(0.22, 0.31, 0.28), false, db.y)
	b.cbox(dc, Vector3(0.9, 2.16, 0.1), db)
	b.hi.y = maxf(b.hi.y, RIDGE + 1.05)


# The walls, course by course: each course runs as far as the wall still stands, ragged at its end, the outer part
# rubble and the inner skin (where plaster is left) papered. Lintels, sills, quoins.
static func _masonry(b, wall: Color, cut: Color) -> void:
	var hw := W * 0.5
	var hd := D * 0.5
	var course := 0.25
	for w: Array in _walls():
		var side: String = w[0]
		var axis: int = w[1]
		var c: float = w[2]
		var inn := -signf(c)
		var row := 0
		while row * course < RIDGE:
			var y0 := row * course
			var y1 := y0 + course
			var mid := y0 + course * 0.5
			var runs := []
			var from := NAN
			var step := 0.1
			var n := int(round((float(w[4]) - float(w[3])) / step))
			for i in n + 1:
				var u := float(w[3]) + (i + 0.5) * step
				var stands := i < n and top_of(side, u) >= mid + 0.07 * sin(row * 5.1 + floorf(u * 2.6) * 2.3)
				for op: Array in w[5]:
					if absf(u - float(op[0])) < float(op[1]) * 0.5 and mid > float(op[2]) and mid < float(op[3]):
						stands = false
				if stands and is_nan(from):
					from = float(w[3]) + i * step
				if not stands and not is_nan(from):
					runs.append([from, float(w[3]) + i * step])
					from = NAN
			for r: Array in runs:
				var a := float(r[0])
				var d := float(r[1])
				# (cut exactly at an opening's jamb; anywhere else the end is a stone's own)
				for op: Array in w[5]:
					if mid > float(op[2]) and mid < float(op[3]):
						if absf(a - (float(op[0]) + float(op[1]) * 0.5)) < 0.11:
							a = float(op[0]) + float(op[1]) * 0.5
						if absf(d - (float(op[0]) - float(op[1]) * 0.5)) < 0.11:
							d = float(op[0]) - float(op[1]) * 0.5
				if d - a < 0.12:
					continue
				b.wl(RUBBLE, axis, c - inn * 0.06, a, d, y0, y1, TH - 0.12, wall)
				var a2 := a
				var d2 := d
				if axis == 0:   # (the inner skin stops at the side walls' own)
					a2 = maxf(a, -hw + TH - 0.12)
					d2 = minf(d, hw - TH + 0.12)
				b.wl(PAPER, axis, c + inn * (TH * 0.5 - 0.06), a2, d2, y0, y1, 0.12, wall)
				if axis == 0:
					b.wl(RUBBLE, axis, c + inn * (TH * 0.5 - 0.06), a, minf(d, a2), y0, y1, 0.12, wall)
					b.wl(RUBBLE, axis, c + inn * (TH * 0.5 - 0.06), maxf(a, d2), d, y0, y1, 0.12, wall)
			row += 1
		for op: Array in w[5]:
			var ou := float(op[0])
			var ow := float(op[1])
			if minf(top_of(side, ou - ow * 0.5), top_of(side, ou + ow * 0.5)) > float(op[3]) + 0.1:
				b.wl(SLATE, axis, c - inn * 0.04, ou - ow * 0.5 - 0.2, ou + ow * 0.5 + 0.2, float(op[3]) - 0.02, float(op[3]) + 0.2, TH + 0.05, cut, false)
			if op[4] == "win" and top_of(side, ou) > float(op[2]) - 0.1:
				b.wl(SLATE, axis, c - inn * 0.05, ou - ow * 0.5 - 0.1, ou + ow * 0.5 + 0.1, float(op[2]) - 0.1, float(op[2]) + 0.012, TH + 0.12, cut, false)
	# quoins up the corners that stand
	for q: Array in [[-hw, -hd, EAVES], [-hw, hd, 3.4], [hw, -hd, 2.3]]:
		var y := 0.0
		var k := 0
		while y + 0.3 < float(q[2]):
			var sx := -signf(q[0])
			var sz := -signf(q[1])
			b.ab(SLATE, Vector3(float(q[0]) - sx * 0.03, y + 0.012, float(q[1]) - sz * 0.03),
					Vector3(float(q[0]) + sx * (0.5 if k % 2 == 0 else 0.3), y + 0.288, float(q[1]) + sz * (0.3 if k % 2 == 0 else 0.5)), cut, false)
			y += 0.3
			k += 1


# The fireplace: a breast on the gable wall, a deep hearth under an oak lintel, the flue running up it; and the stack
# outside, broken off at its head.
static func _hearth(b, wall: Color) -> void:
	var hw := W * 0.5
	var fx := -hw + TH
	for sz: float in [-1.0, 1.0]:
		b.ab(RUBBLE, Vector3(fx, FLOOR, sz * 0.62), Vector3(fx + 0.6, 1.35, sz * 1.0), wall.darkened(0.06))
	b.ab(RUBBLE, Vector3(fx, 1.55, -0.96), Vector3(fx + 0.55, UP - 0.22, 0.96), wall.darkened(0.04))
	b.ab(RUBBLE, Vector3(fx, UP - 0.22, -0.66), Vector3(fx + 0.4, 6.8, 0.66), wall.darkened(0.04))
	_board(b, Vector3(fx + 0.345, 1.45, -1.15), Vector3(fx + 0.345, 1.45, 1.15), 0.66, 0.22, WOOD.darkened(0.2), true)
	b.ab(SLATE, Vector3(fx, FLOOR - 0.02, -0.6), Vector3(fx + 0.95, FLOOR + 0.05, 0.6), wall.darkened(0.3), false)
	b.ab(SLATE, Vector3(fx, FLOOR + 0.06, -0.6), Vector3(fx + 0.04, 1.33, 0.6), Color(0.07, 0.06, 0.055), false)
	var sc := wall.darkened(0.08)
	b.ab(RUBBLE, Vector3(-hw - 0.42, 0.0, -0.85), Vector3(-hw + 0.02, 3.07, 0.87), sc)
	b.ab(RUBBLE, Vector3(-hw - 0.36, 3.07, -0.6), Vector3(-hw + 0.02, RIDGE - 0.3, 0.6), sc)
	b.ab(RUBBLE, Vector3(-hw - 0.34, RIDGE - 0.3, -0.56), Vector3(-hw + 0.5, RIDGE + 0.5, 0.56), sc)
	b.ab(RUBBLE, Vector3(-hw - 0.31, RIDGE + 0.5, -0.1), Vector3(-hw + 0.46, RIDGE + 0.82, 0.52), sc)
	b.ab(RUBBLE, Vector3(-hw - 0.28, RIDGE + 0.82, 0.2), Vector3(-hw + 0.2, RIDGE + 1.05, 0.49), sc)


# The upper floor that is left: joists from the back wall to a girder, boards, a ragged edge. The rest of it has
# tipped down into the house in one piece, its head still lodged on that edge and its foot on the flags: you can
# walk up it, and under it is a place to hide.
static func _upstairs(b, rng: RandomNumberGenerator) -> void:
	var hw := W * 0.5
	var hd := D * 0.5
	var ux1 := -0.75
	var uz1 := 0.35
	for jx: float in [-3.75, -3.0, -2.25, -1.5, -0.87]:
		_board(b, Vector3(jx, UP - 0.14, -hd + TH * 0.4), Vector3(jx, UP - 0.14, uz1 + (0.16 if jx < -0.9 else 0.42)), 0.11, 0.2, WOOD.darkened(0.12))
	_board(b, Vector3(-hw + TH * 0.5, UP - 0.36, uz1), Vector3(ux1 + 0.05, UP - 0.36, uz1), 0.22, 0.24, WOOD.darkened(0.18), true)
	_board(b, Vector3(ux1 - 0.14, FLOOR, uz1), Vector3(ux1 - 0.14, UP - 0.48, uz1), 0.2, 0.2, WOOD.darkened(0.15), true)
	_board(b, Vector3(ux1 - 0.16, UP - 1.2, uz1), Vector3(ux1 - 0.78, UP - 0.46, uz1), 0.12, 0.12, WOOD.darkened(0.1))   # its brace
	b.ab(SLATE, Vector3(ux1 - 0.32, FLOOR - 0.01, uz1 - 0.18), Vector3(ux1 + 0.04, FLOOR + 0.09, uz1 + 0.18), Color(WALLS[0]).darkened(0.15), false)
	var z := -hd + TH + 0.01
	while z < uz1 + 0.1:
		var x1 := ux1 + rng.randf_range(-0.16, 0.12)
		if z > -0.3:
			x1 -= 0.5 * rng.randf()
		_board(b, Vector3(-hw + TH + 0.01, UP - 0.02, z + 0.1), Vector3(x1, UP - 0.02, z + 0.1), 0.188, 0.04, WOOD.lightened(rng.randf_range(-0.08, 0.14)))
		z += 0.2
	b.cbox(Vector3((-hw + TH + ux1) * 0.5, UP - 0.1, (-hd + TH + uz1 + 0.1) * 0.5), Vector3(ux1 + hw - TH, 0.2, uz1 + 0.1 + hd - TH))
	var head := Vector3(ux1 - 0.05, UP, 0.0)
	var foot := Vector3(2.75, FLOOR, 0.0)
	var dir := (foot - head).normalized()
	var nrm := Vector3(-dir.y, dir.x, 0.0)
	var L := head.distance_to(foot)
	var rz0 := -hd + TH + 0.12
	var rz1 := -1.15
	for k in 3:
		var jz := Vector3(0, 0, lerpf(rz0 + 0.137, rz1 - 0.197, k / 2.0))
		_board(b, head + jz + dir * 0.2 - nrm * 0.14, foot + jz - dir * 0.3 - nrm * 0.1, 0.1, 0.17, WOOD.darkened(0.14))
	var t := 0.06
	while t < L - 0.1:
		var za := rz0 + rng.randf_range(0.0, 0.07)
		var zb := rz1 + rng.randf_range(-0.2, 0.06)
		if rng.randf() > 0.07:
			var at := head + dir * (t + 0.09) - nrm * 0.02
			_board(b, Vector3(at.x, at.y, za), Vector3(at.x, at.y, zb), 0.172, 0.036, WOOD.lightened(rng.randf_range(-0.1, 0.12)), false, dir)
		t += 0.19
	b.cbox((head + foot) * 0.5 + Vector3(0, 0, (rz0 + rz1) * 0.5) - nrm * 0.06, Vector3(L, 0.12, rz1 - rz0), Basis(dir, nrm, dir.cross(nrm)))


# What is left of the roof, over that corner: a ridge beam out of the gable, rafters, battens, slates.
static func _roof(b) -> void:
	var hw := W * 0.5
	var hd := D * 0.5
	var foot := Vector3(0, EAVES + 0.06, -hd + TH * 0.5)
	var peak := Vector3(0, RIDGE - 0.14, -0.05)
	var slope := (peak - foot).normalized()
	var up := Vector3(0, slope.z, -slope.y)            # (out of the slope: up and to the back)
	if up.y < 0.0:
		up = -up
	_board(b, Vector3(-hw + 0.1, RIDGE - 0.3, 0), Vector3(-1.35, RIDGE - 0.3, 0), 0.146, 0.22, WOOD.darkened(0.15), true)
	_board(b, Vector3(-hw + 0.02, EAVES - 0.02, -hd + TH * 0.5), Vector3(-0.85, EAVES - 0.02, -hd + TH * 0.5), 0.2, 0.12, WOOD.darkened(0.1))   # the wall plate
	for k in 5:
		var x := Vector3(-3.95 + k * 0.6, 0, 0)
		var lo := foot + x - slope * 0.4
		var hi := peak + x
		if k == 4:   # (snapped)
			hi = lo.lerp(hi, 0.55)
		_board(b, lo, hi, 0.09, 0.13, WOOD.darkened(0.05 * k))
	for k in 2:   # the front slope's, broken off
		var hi := Vector3(-3.95 + k * 0.6, RIDGE - 0.14, 0.05)
		_board(b, hi, hi.lerp(Vector3(hi.x, foot.y, -foot.z), 0.5 - 0.2 * k), 0.09, 0.13, WOOD.darkened(0.05))
	for r in 9:
		var at := foot - slope * 0.3 + slope * (0.1 + r * 0.43) + up * 0.085
		_board(b, Vector3(-4.2, at.y, at.z), Vector3(-1.35 - 0.12 * ((r * 3) % 4), at.y, at.z), 0.05, 0.03, WOOD, false, slope)
		if r == 8:
			break
		var x := -4.42 + 0.147 * (r % 2)      # (each row breaks the joints of the one under it)
		var s := 0
		while x < -1.75 + 0.35 * sin(r * 2.3) - 0.14 * r:
			if not (r * 7 + s * 5) % 13 == 4:
				var tone := Color(0.25, 0.27, 0.31).lightened(0.12 * fposmod(sin((r * 31 + s) * 12.9898) * 43758.5453, 1.0))
				var slip := 0.07 if (r + s * 3) % 11 == 5 else 0.0
				var bas := Basis(Vector3.RIGHT, up, Vector3.RIGHT.cross(up)) * Basis(Vector3.RIGHT, 0.05 if Vector3.RIGHT.cross(up).dot(slope) < 0.0 else -0.05)
				b.box(SLATE, Vector3(x + 0.15, at.y, at.z) + slope * (0.17 - slip) + up * (0.04 + 0.0042 * ((r * 2 + s) % 5) + (0.017 if slip > 0.0 else 0.0)), Vector3(0.292, 0.016, 0.58), tone, false, bas * Basis(Vector3.UP, 0.1 if slip > 0.0 else 0.0) * Basis(Vector3.RIGHT, -0.06 if slip > 0.0 else 0.0))
			x += 0.3
			s += 1
	# (the roof that is left holds you up: one sloped slab to bump into)
	b.cbox(Vector3(-2.95, 0, 0) + (foot + peak) * 0.5 + up * 0.04, Vector3(2.7, 0.16, foot.distance_to(peak)), Basis(Vector3.RIGHT, up, Vector3.RIGHT.cross(up)))


# ---------------------------------------------------------------- the rough work

static func dress(root: Node3D, look: int) -> void:
	var low := Graphics.quality <= 0
	var key := "%d_%d" % [look, int(low)]
	if not _cache.has(key):
		_cache[key] = _dressing(look, low)
	var mi := MeshInstance3D.new()
	mi.name = "Dressing"
	mi.mesh = _cache[key]
	root.add_child(mi)


static func _dressing(look: int, low: bool) -> ArrayMesh:
	var K = load("res://scripts/demon_den.gd")
	var k := {}
	var wall := Color(WALLS[look])
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	var stone: SurfaceTool = K._st(k, "block")
	# the mounds: rocks heaped over each solid piece, big ones low and small ones on top, spilling round its foot
	for m: Array in mounds():
		var c: Vector3 = m[0]
		var s: Vector3 = m[1]
		var bas := Basis(Vector3.UP, m[2])
		for i in int(s.x * s.z * 17.0):
			var u := Vector2(rng.randf_range(-0.62, 0.62), rng.randf_range(-0.62, 0.62))
			var edge := clampf(maxf(absf(u.x), absf(u.y)) / 0.5, 0.0, 1.3)
			var y := (c.y + s.y * 0.5) * (1.0 - smoothstep(0.72, 1.28, edge)) * rng.randf_range(0.75, 1.04)
			var big := rng.randf_range(0.13, 0.27) * (1.25 - 0.4 * edge)
			_rock(K, stone, Vector3(c.x, 0, c.z) + bas * Vector3(u.x * s.x, maxf(y - big * 0.25, 0.03), u.y * s.z), big, wall, rng)
	# stones lying about the floor and out on the grass, and along the top of every broken wall
	for i in 46:
		var p := Vector3(rng.randf_range(-3.9, 4.0), FLOOR, rng.randf_range(-2.9, 2.9)) if i < 26 else Vector3(rng.randf_range(2.0, 6.2), 0.02, rng.randf_range(-3.0, 5.0))
		_rock(K, stone, p, rng.randf_range(0.04, 0.12), wall, rng)
	for w: Array in _walls():
		var u := float(w[3]) + 0.15
		while u < float(w[4]):
			var t := top_of(w[0], u)
			var open := false
			for op: Array in w[5]:
				if absf(u - float(op[0])) < float(op[1]) * 0.5 + 0.1 and t < float(op[3]) + 0.3:
					open = true
			if t < EAVES - 0.05 and not open and (w[0] != "left" or u > 0.9):
				var y := floorf(t / 0.25) * 0.25
				var p := Vector3(u, y, w[2]) if w[1] == 0 else Vector3(w[2], y, u)
				for j in 2:
					_rock(K, stone, p + Vector3(rng.randf_range(-0.12, 0.12), 0.02, rng.randf_range(-0.12, 0.12)), rng.randf_range(0.1, 0.18), wall, rng)
			u += 0.21
	# flags over the right of the floor: uneven slabs, grass between
	var fx := 0.75
	while fx < 3.6:
		var fz := -2.95
		while fz < 2.7:
			if rng.randf() > 0.12:
				K._box(stone, Vector3(fx + 0.28, FLOOR - 0.035 + rng.randf_range(-0.012, 0.006), fz + 0.28), Vector3(rng.randf_range(0.5, 0.6), 0.07, rng.randf_range(0.48, 0.58)), wall.darkened(0.1 + rng.randf() * 0.15),
						Basis(Vector3.UP, rng.randf_range(-0.05, 0.05)) * Basis(Vector3.RIGHT, rng.randf_range(-0.025, 0.025)))
			fz += 0.6
		fx += 0.62
	_windows(K, k, rng)
	# slates and bits of board where the roof came down
	for i in 34:
		var p := Vector3(rng.randf_range(-4.0, 4.2), FLOOR + 0.012, rng.randf_range(-0.2, 2.9))
		if rng.randf() < 0.4:
			p = Vector3(rng.randf_range(-4.0, 1.0), 0.015, rng.randf_range(-5.2, -3.8))
		K._box(stone, p, Vector3(rng.randf_range(0.1, 0.28), 0.016, rng.randf_range(0.12, 0.36)), Color(0.25, 0.27, 0.31).lightened(rng.randf() * 0.12),
				Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.12, 0.12)))
	for i in 40:
		var p := Vector3(rng.randf_range(-3.9, 3.6), FLOOR + 0.02, rng.randf_range(-1.0, 2.9))
		var d := Vector3(cos(i * 2.4), 0.0, sin(i * 2.4)) * rng.randf_range(0.1, 0.4)
		_stick(K, stone, p - d * 0.5, p + d * 0.5 + Vector3(0, rng.randf_range(0.0, 0.05), 0), rng.randf_range(0.008, 0.026), WOOD.lightened(0.12 + rng.randf() * 0.2))
	# an iron crane in the hearth
	_stick(K, stone, Vector3(-3.95, 0.3, -0.5), Vector3(-3.95, 1.2, -0.5), 0.014, Color(0.1, 0.095, 0.09))
	_stick(K, stone, Vector3(-3.95, 1.1, -0.5), Vector3(-3.7, 1.1, 0.15), 0.012, Color(0.1, 0.095, 0.09))
	# ---- what has grown
	if not low:
		_ivy(K, k, rng)
	_grass(K, k, rng)
	_sapling(K, k, Vector3(1.5, FLOOR - 0.03, 1.5), rng)
	var mesh := ArrayMesh.new()
	for m: String in ["block", "leaf"]:
		var st: SurfaceTool = k[m]
		st.index()
		st.generate_normals()
		st.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, material(BLOCK if m == "block" else LEAF, low))
	return mesh


# The windows: what is left of their frames, and their glass.
static func _windows(K, k: Dictionary, rng: RandomNumberGenerator) -> void:
	var old: SurfaceTool = K._st(k, "block")
	for w: Array in _walls():
		for op: Array in w[5]:
			if op[4] != "win" or top_of(w[0], op[0]) < float(op[3]) - 0.3:
				continue
			var c := (Vector3(op[0], 0, w[2]) if w[1] == 0 else Vector3(w[2], 0, op[0]))
			var ux := Vector3.RIGHT if w[1] == 0 else Vector3.BACK
			var hw := float(op[1]) * 0.5
			var y0 := float(op[2])
			var y1 := float(op[3])
			var wood := Color(0.42, 0.39, 0.34)
			for sx: float in [-1.0, 1.0]:
				_stick(K, old, c + ux * sx * (hw - 0.035) + Vector3.UP * y0, c + ux * sx * (hw - 0.035) + Vector3.UP * y1, 0.035, wood)
			_stick(K, old, c - ux * hw + Vector3.UP * (y1 - 0.035), c + ux * hw + Vector3.UP * (y1 - 0.035), 0.035, wood)
			_stick(K, old, c + Vector3.UP * (y1 - 0.02), c + ux * rng.randf_range(-0.05, 0.05) + Vector3.UP * lerpf(y0, y1, rng.randf_range(0.25, 0.6)), 0.022, wood)
			_stick(K, old, c - ux * hw + Vector3.UP * lerpf(y0, y1, 0.5), c - ux * hw * rng.randf_range(-0.2, 0.5) + Vector3.UP * lerpf(y0, y1, 0.5 - 0.08 * rng.randf()), 0.022, wood)
			for j in 7:   # shards in the rebate
				var sg := 1.0 if j % 2 == 0 else -1.0
				var at := c + ux * (hw - 0.07) * sg + Vector3.UP * lerpf(y0 + 0.05, y1 - 0.12, rng.randf())
				var n := ux.cross(Vector3.UP)
				var p1 := at + Vector3.UP * rng.randf_range(0.08, 0.2)
				var p2 := at - ux * sg * rng.randf_range(0.06, 0.16) + Vector3.UP * 0.05
				K._flat(old)
				K._t(old, at, p1, p2, Color(0.5, 0.58, 0.58), n)
				K._t(old, at, p1, p2, Color(0.5, 0.58, 0.58), -n)


# A rough stone of about radius r: a box with its corners knocked about and each face bulging to a point of its own.
static func _rock(K, st: SurfaceTool, at: Vector3, r: float, col: Color, rng: RandomNumberGenerator) -> void:
	var size := Vector3(r * rng.randf_range(0.85, 1.35), r * rng.randf_range(0.55, 0.85), r * rng.randf_range(0.85, 1.2))
	var bas := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.35, 0.35))
	var pts := []
	for c in 8:
		var s := Vector3(1 if c & 1 else -1, 1 if c & 2 else -1, 1 if c & 4 else -1)
		var tight := 0.72 if s.y > 0 else 0.95
		pts.append(at + bas * (Vector3(s.x * tight, s.y, s.z * tight) * size * Vector3(rng.randf_range(0.72, 1.05), rng.randf_range(0.75, 1.1), rng.randf_range(0.72, 1.05))))
	var tone := col.darkened(rng.randf() * 0.3).lerp(Color(0.55, 0.46, 0.34), 0.25 * rng.randf())
	K._flat(st)
	for f: Array in [[0, 1, 3, 2], [4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6], [0, 2, 6, 4], [1, 3, 7, 5]]:
		var mid: Vector3 = (pts[f[0]] + pts[f[1]] + pts[f[2]] + pts[f[3]]) * 0.25
		var out := mid - at
		mid += out * 0.14
		for j in 4:
			K._t(st, pts[f[j]], pts[f[(j + 1) % 4]], mid, tone, out)


static func _stick(K, st: SurfaceTool, a: Vector3, c: Vector3, r: float, col: Color) -> void:
	var dir := (c - a).normalized()
	var x := dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT).normalized()
	K._block(st, a, Vector2(r, r), c, Vector2(r, r), col, Basis(x, dir, x.cross(dir)))


# A leaf: two halves folded a little along its middle.
static func _leaf(K, st: SurfaceTool, at: Vector3, along: Vector3, out: Vector3, s: float, col: Color, stir := 0.6) -> void:
	var side := along.cross(out).normalized() * s * 0.42
	var c := Color(col.r, col.g, col.b, stir)
	var root := Color(col.r * 0.75, col.g * 0.75, col.b * 0.75, 0.0)
	K._flat(st)
	for sg: float in [1.0, -1.0]:
		K._t(st, at, at + along * s * 0.5 + side * sg - out * s * 0.1, at + along * s, root, out, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, c, c)


# Ivy: stems wandering up a wall, leaves hanging off them thicker toward the top.
static func _ivy(K, k: Dictionary, rng: RandomNumberGenerator) -> void:
	var st: SurfaceTool = K._st(k, "leaf")
	var wood: SurfaceTool = K._st(k, "block")
	# [side, where it starts along it, how high it gets, how many stems, outside (1) or inside (-1)]
	for patch: Array in [["left", 2.2, 4.6, 5, 1.0], ["left", -2.6, 6.2, 7, 1.0], ["back", -3.4, 5.2, 6, 1.0], ["back", 3.7, 2.4, 4, 1.0], ["front", -4.0, 4.3, 5, 1.0], ["back", 0.6, 3.2, 3, -1.0], ["right", -2.8, 2.0, 4, 1.0]]:
		var w: Array = []
		for x: Array in _walls():
			if x[0] == patch[0]:
				w = x
		var out := signf(w[2]) * float(patch[4])
		for s in int(patch[3]):
			var u := float(patch[1]) + rng.randf_range(-0.6, 0.6)
			var lean := rng.randf_range(-0.5, 0.5)
			var y := 0.0
			var prev := Vector3.ZERO
			var reach := float(patch[2]) * rng.randf_range(0.6, 1.0)
			while y < reach:
				u = clampf(u + (lean + rng.randf_range(-0.6, 0.6)) * 0.14, float(w[3]) + 0.05, float(w[4]) - 0.05)
				y += 0.14
				if y > top_of(w[0], u) + 0.08:
					break
				var face := float(w[2]) + out * (TH * 0.5 + 0.015)
				var p := Vector3(u, y, face) if w[1] == 0 else Vector3(face, y, u)
				var n := Vector3(0, 0, out) if w[1] == 0 else Vector3(out, 0, 0)
				var blocked := false
				for op: Array in w[5]:
					if absf(u - float(op[0])) < float(op[1]) * 0.5 - 0.06 and y > float(op[2]) and y < float(op[3]):
						blocked = true
				if prev != Vector3.ZERO and not blocked:
					_stick(K, wood, prev, p, 0.009 * (1.2 - y / 7.0), Color(0.24, 0.19, 0.13))
				prev = p
				if blocked:
					continue
				var side := Vector3.UP.cross(n)
				for j in int(lerpf(2.0, 5.0, y / 6.0)):
					var at := p + side * rng.randf_range(-0.14, 0.14) + Vector3.UP * rng.randf_range(-0.07, 0.07) + n * rng.randf_range(0.012, 0.06)
					var al := (Vector3.DOWN * rng.randf_range(0.4, 1.0) + side * rng.randf_range(-0.8, 0.8) + n * 0.25).normalized()
					_leaf(K, st, at, al, (n + Vector3.UP * 0.4).normalized(), rng.randf_range(0.08, 0.15), Color(0.13, 0.27, 0.07).lerp(Color(0.3, 0.42, 0.12), rng.randf() * rng.randf()))


static func _grass(K, k: Dictionary, rng: RandomNumberGenerator) -> void:
	var st: SurfaceTool = K._st(k, "leaf")
	for i in 120:
		var p: Vector3
		if i < 44:
			p = Vector3(rng.randf_range(0.6, 4.1), FLOOR - 0.04, rng.randf_range(-2.9, 3.0))
		elif i < 64:
			p = Vector3(rng.randf_range(-4.0, 0.4), FLOOR - 0.06, rng.randf_range(0.6, 3.0))
		else:   # along the foot of the walls outside
			var a := rng.randf_range(-1.0, 1.0)
			p = [Vector3(a * 4.5, 0, -3.55 - rng.randf() * 0.25), Vector3(-4.6 - rng.randf() * 0.25, 0, a * 3.5), Vector3(a * 4.5, 0, 3.6 + rng.randf() * 0.4)][i % 3]
			if absf(p.x + 1.5) < 1.1 and p.z > 3.4:
				continue
		for j in 7:
			var yaw := rng.randf() * TAU
			var d := Vector3(cos(yaw), 0, sin(yaw))
			_leaf(K, st, p + d * 0.02, (Vector3.UP + d * rng.randf_range(0.15, 0.7)).normalized(), d, rng.randf_range(0.09, 0.26), Color(0.26, 0.36, 0.1).lerp(Color(0.5, 0.48, 0.2), rng.randf()), 1.0)


# A young tree come up through the floor.
static func _sapling(K, k: Dictionary, at: Vector3, rng: RandomNumberGenerator) -> void:
	var st: SurfaceTool = K._st(k, "leaf")
	var wood: SurfaceTool = K._st(k, "block")
	var trunk := [at, at + Vector3(0.05, 0.7, -0.02), at + Vector3(0.0, 1.4, 0.06), at + Vector3(0.1, 2.1, 0.1), at + Vector3(0.12, 2.8, 0.06)]
	K._sweep(wood, trunk, [0.05, 0.042, 0.034, 0.024, 0.01], 7, Color(0.36, 0.31, 0.25))
	for i in 13:
		var t := lerpf(0.35, 1.0, i / 12.0) * 3.99
		var o: Vector3 = (trunk[int(t)] as Vector3).lerp(trunk[int(t) + 1], t - int(t))
		var d := (Vector3(cos(i * 2.4), 0.55, sin(i * 2.4))).normalized()
		var tip := o + d * lerpf(0.85, 0.35, i / 12.0)
		K._sweep(wood, [o, o.lerp(tip, 0.5) + Vector3(0, 0.04, 0), tip], [0.016, 0.01, 0.003], 5, Color(0.34, 0.29, 0.22))
		for j in 22:
			var q := o.lerp(tip, rng.randf_range(0.3, 1.05)) + Vector3(rng.randf_range(-0.13, 0.13), rng.randf_range(-0.08, 0.12), rng.randf_range(-0.13, 0.13))
			var a := rng.randf() * TAU
			_leaf(K, st, q, Vector3(cos(a), rng.randf_range(-0.5, 0.3), sin(a)).normalized(), Vector3.UP, rng.randf_range(0.09, 0.15), Color(0.24, 0.4, 0.1).lerp(Color(0.5, 0.56, 0.18), rng.randf() * 0.8), 1.0)
