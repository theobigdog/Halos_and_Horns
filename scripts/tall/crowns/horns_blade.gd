# Hot blades: a pair of curved swords for horns, edge outward. Dark hammered steel with a fuller down each flat, a ground bevel,
# and a saw of hooked teeth along the outer edge that is still hot from the forge: dull red where it leaves the steel, orange
# to yellow at the points. A small engraved gold guard, and a leather grip bound with gold wire that goes into the head.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "demon"
const CROWN := "horns_blade"
const CROWN_LABEL := "Hot blades"

# the sword's middle line, drawn flat (x outward, y up), and how far the whole of it is swung back round the upright
const LINE := [Vector3(-0.012, -0.020, 0), Vector3(0.010, 0.010, 0), Vector3(0.034, 0.040, 0), Vector3(0.063, 0.086, 0), Vector3(0.083, 0.146, 0),
		Vector3(0.083, 0.214, 0), Vector3(0.064, 0.275, 0), Vector3(0.036, 0.330, 0)]
const SWUNG := 0.5
const GUARD := 0.066           # how far along the line the guard sits (the grip is below it)
const TEETH := 13
const SAW := [0.030, 0.262]    # where the teeth begin and end, from the guard
# the blade's width and half its thickness, guard to point
const WIDE := [[0.0, 0.034], [0.12, 0.033], [0.45, 0.037], [0.66, 0.036], [0.82, 0.0275], [0.93, 0.0150], [1.0, 0.0008]]
const THICK := [[0.0, 0.0056], [0.5, 0.0046], [0.85, 0.0032], [1.0, 0.0005]]

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var n := C.pair("BladeHorns", hull, Vector3(0.55, 0.83, 0.06), 0.0135, _horn, C.mat("blade", HEAT + LOOK, {"leather": "#40200f", "seam": "#160a07"}))
	# the shine of the hot edge in the air round it
	for h: Node3D in n.get_children():
		C.put(h, "Shine", _shine(1.0 if h.name == "HornL" else -1.0), C.mat("blade_shine", HEAT + C.GLOW.replace("(1.0 - breathe + breathe * sin(TIME * 1.2 + vc.r * TAU))",
				"(0.25 + 0.75 * heat(vc.r * 0.4))"), {"tint": "#ff8a1e", "core": "#ffc060", "breathe": 0.0},
				"unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled")).extra_cull_margin = 0.04
	return n


# ---- where things are along the sword ----

static func _line() -> Array:
	if not _cache.has("line"):
		var path: Array = K.spline(LINE, 120)
		var acc := [0.0]
		for i in range(1, path.size()):
			acc.append(float(acc[i - 1]) + (path[i] as Vector3).distance_to(path[i - 1]))
		_cache["line"] = [path, acc]
	return _cache["line"]


static func _long() -> float:
	return float(_line()[1][-1]) - GUARD


# The frame at `s` along the line: x across the blade toward its edge, y along it, z out of its flat.
static func _at(s: float) -> Transform3D:
	var path: Array = _line()[0]
	var acc: Array = _line()[1]
	var i := 0
	while i < path.size() - 2 and float(acc[i + 1]) < s:
		i += 1
	var f := (s - float(acc[i])) / (float(acc[i + 1]) - float(acc[i]))
	var p: Vector3 = (path[i] as Vector3).lerp(path[i + 1], f)
	var t0: Vector3 = ((path[mini(i + 1, path.size() - 1)] as Vector3) - (path[maxi(i - 1, 0)] as Vector3)).normalized()
	var t1: Vector3 = ((path[mini(i + 2, path.size() - 1)] as Vector3) - (path[i] as Vector3)).normalized()
	var t := t0.lerp(t1, clampf(f, 0.0, 1.0)).normalized()
	return Transform3D(Basis(Vector3(t.y, -t.x, 0), t, Vector3.BACK), p)


# Swung back into place, and mirrored for his right side.
static func _place(b, side: float) -> void:
	var v: PackedVector3Array = b.v
	var turn := Basis(Vector3.UP, SWUNG)
	for i in v.size():
		var p: Vector3 = turn * v[i]
		v[i] = Vector3(p.x * side, p.y, p.z)
	b.v = v
	if side < 0.0:
		var x: PackedInt32Array = b.idx
		for i in range(0, x.size(), 3):
			var q := x[i + 1]
			x[i + 1] = x[i + 2]
			x[i + 2] = q
		b.idx = x


static func _horn(side: float) -> ArrayMesh:
	if not _cache.has(side):
		var b = C.bag()
		_grip(b)
		_guard(b)
		_blade(b, side)
		_place(b, side)
		_cache[side] = b.commit_rigid()
	return _cache[side]


# ---- the blade ----

# Its rows: [how far from the guard, how far the edge stands out past the valley line there, how far that point is hooked on
# toward the tip]. Every tooth is a long slope up to a point and a short drop behind it, no two quite the same size.
static func _rows(side: float) -> Array:
	var out := [[-0.004, 0.0, 0.0], [0.010, 0.0, 0.0], [0.022, 0.0, 0.0]]
	var at: float = SAW[0]
	var step: float = (float(SAW[1]) - at) / TEETH
	for k in TEETH:
		var big := (0.0108 if k % 3 == 1 else 0.0078) + 0.0024 * (K.hash1(k * 3.7 + side) - 0.5)
		big *= smoothstep(-1.5, 1.5, float(k)) * lerpf(1.0, 0.55, smoothstep(0.55, 1.0, k / float(TEETH - 1)))
		var p := at + step * (k + 0.12 * (K.hash1(k * 5.1 + 2.0 + side) - 0.5))
		out.append([p, 0.0, 0.0])
		out.append([p + step * 0.42, big * 0.40, step * 0.05])
		out.append([p + step * 0.74, big, step * 0.24])
	out.append([SAW[1], 0.0, 0.0])
	var end := _long()
	for f: float in [0.3, 0.55, 0.75, 0.9, 1.0]:
		out.append([lerpf(SAW[1], end, f), 0.0, 0.0])
	return out


# One row's points on the front flat, back to edge: [share of the width, thickness as a share of the half, which strip].
# The back, a flat, the hollow of the fuller, a flat, the bevel; every break between two strips is a crisp line.
const ACROSS := [[[0.0, 0.62], [0.05, 1.0]], [[0.05, 1.0], [0.18, 1.0]], [[0.18, 1.0], [0.215, 0.62], [0.305, 0.36], [0.395, 0.62], [0.43, 1.0]],
		[[0.43, 1.0], [0.6, 1.0]], [[0.6, 1.0], [0.86, 0.44], [1.0, 0.0]]]


static func _blade(b, side: float) -> void:
	var rows := _rows(side)
	var long := _long()
	var fr := []
	for r: Array in rows:
		fr.append(_at(GUARD + float(r[0])))
	# UV: x 0 on the bevel's upper line .. 1 on the cutting edge, y how far out past the valley line. UV2: along from the guard,
	# across from the back. Color: g the share of the width, b the hollow's own shade. All lengths in meters.
	var put := func(i: int, u: float, z: float, face: float) -> int:
		var s: float = rows[i][0]
		var t := clampf(s / long, 0.0, 1.0)
		var w: float = K.curve(WIDE, t)
		var th: float = K.curve(THICK, t)
		var hollow := smoothstep(0.03, 0.09, t) * smoothstep(0.80, 0.66, t)
		var zz := th * (z if u < 0.1 or u > 0.5 else lerpf(1.0, z, hollow))
		var valley := w * 0.94
		var x := u * w
		var on := 0.0
		if u > 0.99:
			x = valley + float(rows[i][1])
			on = rows[i][2]
		b.cur_col = Color(0.0, u, hollow if u > 0.1 and u < 0.5 else 0.0)
		# (the point is on the back's side: the back runs straight to it and the edge curves up)
		var p: Vector3 = (fr[i] as Transform3D) * Vector3(x - w * 0.42 - 0.004 * smoothstep(0.7, 1.0, t), on, zz * face)
		return b.add(p, Vector2(clampf((u - 0.6) / 0.4, 0.0, 1.0), x - valley), Vector2(s + on, x))
	b.paint(Color.WHITE, 0.0)
	for face: float in [1.0, -1.0]:
		for strip: Array in ACROSS:
			b.group()
			var last := []
			for i in rows.size():
				var row := []
				for q: Array in strip:
					row.append(put.call(i, q[0], q[1], face))
				if i > 0:
					var o: Vector3 = (fr[i] as Transform3D).basis * Vector3(-0.4 if float(strip[0][0]) < 0.01 else 0.0, 0, face)
					for j in row.size() - 1:
						b.tri(last[j], last[j + 1], row[j + 1], o)
						b.tri(last[j], row[j + 1], row[j], o)
				last = row
	# the back
	b.group()
	var was := []
	for i in rows.size():
		var now := [put.call(i, 0.0, 0.62, 1.0), put.call(i, 0.0, 0.62, -1.0)]
		if i > 0:
			var o: Vector3 = (fr[i] as Transform3D).basis * Vector3(-1, 0, 0)
			b.tri(was[0], was[1], now[1], o)
			b.tri(was[0], now[1], now[0], o)
		was = now


# Soft lights along the teeth, each as bright as the edge is hot there.
static func _shine(side: float) -> ArrayMesh:
	var key := "shine%d" % int(side)
	if not _cache.has(key):
		var b = C.bag()
		for r: Array in _rows(side):
			if float(r[2]) > 0.003:
				var s := float(r[0]) + float(r[2])
				var w: float = K.curve(WIDE, s / _long())
				C.glow(b, _at(GUARD + float(r[0])) * Vector3(w * 0.52 + float(r[1]) * 0.4, float(r[2]), 0), 0.014 + 1.1 * float(r[1]), s / 0.4, 0.5)
		_place(b, side)
		_cache[key] = b.commit_rigid()
	return _cache[key]


# ---- the hilt ----

# An oval tube along the sword: rows of [how far along the line, half as wide as this across, and this through].
static func _oval(b, rows: Array, sides: int, part: float, caps := false) -> void:
	var rings := []
	var u2 := []
	for r: Array in rows:
		var f := _at(r[0])
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			ring.append(f * Vector3(cos(a) * float(r[1]), 0, sin(a) * float(r[2])))
		rings.append(ring)
		u2.append(Vector2(r[0], 0))
	b.group()
	b.paint(Color.WHITE, part)
	b.tube(rings, caps, u2, true)


static func _grip(b) -> void:
	# leather wound round it, every turn lapping over the one below
	var rings := []
	var u2 := []
	for i in 41:
		var s := lerpf(0.0, GUARD - 0.004, i / 40.0)
		var f := _at(s)
		var r := 0.0155 + 0.0035 * pow(sin(PI * clampf((s - 0.022) / 0.044, 0.0, 1.0)), 2.0)
		var ring := []
		for j in 14:
			var lap := fposmod(s / 0.0092 - j / 14.0, 1.0)
			var rr := r * (0.93 + 0.13 * smoothstep(0.0, 0.25, lap) * smoothstep(1.02, 0.45, lap))
			ring.append(f * Vector3(cos(TAU * j / 14.0) * rr, 0, sin(TAU * j / 14.0) * rr * 0.84))
		rings.append(ring)
		u2.append(Vector2(s, 0))
	b.group()
	b.paint(Color.WHITE, 1.0)
	b.tube(rings, false, u2, true)
	# a fat roll of leather where it meets the head, a gold ring on that
	_oval(b, [[0.012, 0.019, 0.017], [0.0145, 0.0232, 0.0205], [0.020, 0.0252, 0.0224], [0.0255, 0.0232, 0.0205], [0.0285, 0.0178, 0.0155]], 16, 2.0)
	_oval(b, [[0.0275, 0.0165, 0.0145], [0.0278, 0.0200, 0.0176], [0.0292, 0.0210, 0.0186], [0.0312, 0.0210, 0.0186], [0.0326, 0.0200, 0.0176], [0.0328, 0.0160, 0.014]], 16, 3.0)


static func _guard(b) -> void:
	# a gold ring under it and a collar on the blade over it
	_oval(b, [[GUARD - 0.0105, 0.0150, 0.0130], [GUARD - 0.0100, 0.0185, 0.0160], [GUARD - 0.0082, 0.0196, 0.0170], [GUARD - 0.0050, 0.0196, 0.0170], [GUARD - 0.0030, 0.0180, 0.0150]], 16, 3.0)
	_oval(b, [[GUARD + 0.002, 0.0220, 0.0125], [GUARD + 0.0052, 0.0212, 0.0112], [GUARD + 0.0062, 0.0196, 0.0098], [GUARD + 0.0100, 0.0186, 0.0088], [GUARD + 0.0112, 0.0190, 0.0092], [GUARD + 0.0128, 0.0190, 0.0092],
			[GUARD + 0.0136, 0.0180, 0.0070], [GUARD + 0.0130, 0.0150, 0.0040]], 18, 3.0)
	# the guard itself: a bar across, thick in the middle, both ends curling up to a bud
	var pts := []
	for q: Vector2 in [Vector2(-0.0405, 0.0165), Vector2(-0.0385, 0.0085), Vector2(-0.0300, 0.0020), Vector2(-0.015, 0.0), Vector2(0.0, -0.0004), Vector2(0.018, 0.0), Vector2(0.0360, 0.0022),
			Vector2(0.0465, 0.0095), Vector2(0.0490, 0.0190)]:
		pts.append(_at(GUARD) * Vector3(q.x + 0.001, q.y, 0))
	var path: Array = K.spline(pts, 30)
	var fr: Array = K.frames(path, Vector3.BACK)
	var rings := []
	var u2 := []
	for i in path.size():
		var t := i / float(path.size() - 1)
		var m := absf(t * 2.0 - 1.0)
		var r: float = K.curve([[0.0, 0.0056], [0.3, 0.0050], [0.62, 0.0036], [0.80, 0.0034], [0.86, 0.0050], [0.92, 0.0060], [0.97, 0.0046], [1.0, 0.0008]], m)
		var deep: float = K.curve([[0.0, 0.0165], [0.25, 0.0140], [0.5, 0.0062], [0.65, 0.0040], [0.80, 0.0036], [0.86, 0.0050], [0.92, 0.0060], [0.97, 0.0046], [1.0, 0.0008]], m)
		var ring := []
		for j in 10:
			var a := TAU * j / 10.0
			ring.append((path[i] as Vector3) + (fr[i][0] as Vector3) * cos(a) * r + (fr[i][1] as Vector3) * sin(a) * deep)
		rings.append(ring)
		u2.append(Vector2(t, 0))
	b.group()
	b.paint(Color.WHITE, 4.0)
	b.tube(rings, true, u2, true)


# ---------------- shaders ----------------

# How hot the edge is `s` from the guard, 0..1: slow waves that wander along it, never the same two at once.
# (Every period goes evenly into the hour after which TIME starts over.)
const HEAT := """
float heat(float s) {
	float w = 0.5 * sin(s * 31.0 - TIME * TAU / 12.0) + 0.32 * sin(s * 67.0 + TIME * TAU / 18.0 + 1.7) + 0.18 * sin(s * 13.0 - TIME * TAU / 30.0 + 4.0);
	return clamp(0.56 + 0.52 * w, 0.0, 1.0);
}
"""

const LOOK := """
uniform vec3 leather; uniform vec3 seam;
float cut(float d, float w, float e) { e = max(e, 0.00004); return (1.0 - smoothstep(w - e * 0.5, w + e, abs(d))) * clamp(2.2 * w / e, 0.25, 1.0); }
// which way a number climbs over the surface: bumps are given as slopes along this, so that they stay smooth from near and far
vec3 climb(vec3 vtx, vec3 nrm, float f) {
	vec3 px = dFdx(vtx);
	vec3 py = dFdy(vtx);
	vec3 r1 = cross(py, nrm);
	vec3 r2 = cross(nrm, px);
	float det = dot(px, r1);
	return (dFdx(f) * r1 + dFdy(f) * r2) * sign(det) / max(abs(det), 1e-12);
}
// hammer marks: shallow bowls side by side. xy the slope, z how near a bowl's edge
vec3 dents(vec2 p) {
	ivec2 i = ivec2(floor(p));
	float d1 = 9.0;
	float d2 = 9.0;
	vec2 to = vec2(0.0);
	for (int k = 0; k < 9; k++) {
		ivec2 c = i + ivec2(k % 3 - 1, k / 3 - 1);
		vec2 q = vec2(c) + 0.5 + (vec2(rnd(ivec3(c, 3)), rnd(ivec3(c, 17))) - 0.5) * 0.8 - p;
		float d = dot(q, q);
		if (d < d1) { d2 = d1; d1 = d; to = q; } else if (d < d2) { d2 = d; }
	}
	float edge = sqrt(d2) - sqrt(d1);
	return vec3(-to * smoothstep(0.0, 0.3, edge), 1.0 - smoothstep(0.0, 0.3, edge));
}
// hot iron: from the first dull red to yellow
vec3 fire(float x) {
	vec3 c = mix(vec3(0.20, 0.03, 0.02), vec3(0.66, 0.07, 0.02), smoothstep(0.05, 0.3, x));
	c = mix(c, vec3(1.0, 0.30, 0.03), smoothstep(0.28, 0.58, x));
	c = mix(c, vec3(1.0, 0.62, 0.10), smoothstep(0.58, 0.82, x));
	return mix(c, vec3(1.0, 0.86, 0.40), smoothstep(0.84, 1.05, x));
}
void fragment() {
	float px = length(fwidth(rp));
	float near = clamp(1.6 - px / 0.0016, 0.0, 1.0);
	if (pt < 0.5) {
		float s = UV2.x;
		float x = UV2.y;
		float u = vc.g;
		float e = UV.y;
		float bevel = smoothstep(0.0, 0.03, UV.x);
		float grain = n3(vec3(x * 210.0, s * 90.0, 1.0)) * 0.6 + n3(vec3(x * 640.0, s * 300.0, 4.0)) * 0.4;
		float patch_ = n3(vec3(x * 95.0, s * 48.0, 9.0)) * 0.65 + n3(vec3(x * 260.0, s * 170.0, 2.0)) * 0.35;
		// the flats: hammered, black with scale where it hasn't flaked away
		vec3 dn = dents(vec2(x, s * 0.9) / 0.0066 + vec2(n3(vec3(x * 90.0, s * 90.0, 3.0)), n3(vec3(x * 90.0, s * 90.0, 8.0))) * 0.5);
		float ham = (1.0 - bevel) * near;
		vec3 gx = climb(VERTEX, NORMAL, x);
		vec3 gs = climb(VERTEX, NORMAL, s);
		NORMAL = normalize(NORMAL - (gx * dn.x + gs * dn.y) * 0.20 * ham);
		// the bevel: ground across in fine strokes
		float strokes = n3(vec3(s * 1500.0 + x * 160.0, x * 40.0, 7.0));
		NORMAL = normalize(NORMAL - gs * (strokes - 0.5) * 0.12 * bevel * near);
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		vec3 bright = metal(vec3(0.15, 0.165, 0.2), vec3(0.47, 0.5, 0.57), vec3(0.95, 0.97, 1.0), rr);
		vec3 black = metal(vec3(0.055, 0.058, 0.078), vec3(0.17, 0.18, 0.225), vec3(0.50, 0.54, 0.63), rr);
		float scale_ = smoothstep(0.34, 0.50, patch_ + 0.16 * vc.b);
		vec3 c = mix(bright * 0.72, black, scale_ * 0.92);
		// (a pale line where a flake of scale has broken off)
		c = mix(c, bright, 0.35 * near * smoothstep(0.05, 0.0, abs(patch_ + 0.16 * vc.b - 0.40)));
		c = mix(c, bright * (0.92 + 0.16 * strokes), bevel);
		c *= 0.84 + 0.32 * grain;
		c *= 1.0 - 0.55 * smoothstep(0.17, 0.27, u) * smoothstep(0.44, 0.34, u) * smoothstep(0.03, 0.06, s) * smoothstep(0.235, 0.20, s);
		// rubbed bright along the lines: the fuller's two lips, the bevel's upper line, the back
		float ew = fwidth(u);
		float lips = max(cut(u - 0.18, 0.012, ew), cut(u - 0.43, 0.012, ew)) * step(0.02, vc.b + 0.02);
		lips = max(lips, max(cut(u - 0.6, 0.012, ew), cut(u - 0.045, 0.014, ew)));
		c = mix(c, bright * 1.15 + 0.05, lips * 0.55);
		// the heat: the teeth, and how far it has crept up the bevel
		float h = heat(s) * smoothstep(0.012, 0.045, s) * (1.0 - 0.35 * smoothstep(0.24, 0.30, s));
		float mott = (patch_ - 0.5) * 0.5 + (grain - 0.5) * 0.22;
		float reach = mix(0.0085, 0.0165, h);
		float hot = clamp(1.0 + e / reach, 0.0, 1.0);
		hot = hot * hot * (3.0 - 2.0 * hot) * mix(0.50, 0.74, h) + smoothstep(-0.001, 0.009, e) * 0.30 + pow(max(UV.x, 0.0), 7.0) * 0.12 * h;
		hot = clamp(hot + mott * 0.36 * smoothstep(0.0, 0.25, hot), 0.0, 1.1) * smoothstep(0.012, 0.035, s) * smoothstep(0.0, 0.1, UV.x + 0.02);
		// the colors steel takes beside it: straw, purple, blue
		float tint = -e / reach - 0.86 + mott * 0.5;
		vec3 temper = mix(vec3(0.66, 0.45, 0.17), vec3(0.42, 0.15, 0.40), smoothstep(0.0, 0.28, tint));
		temper = mix(temper, vec3(0.13, 0.27, 0.66), smoothstep(0.22, 0.55, tint));
		float band = smoothstep(-0.12, 0.05, tint) * smoothstep(1.15, 0.5, tint) * mix(0.6, 1.0, bevel) * smoothstep(0.012, 0.04, s);
		c = mix(c, temper * (0.40 + 1.5 * dot(c, vec3(0.33))), band * 0.60);
		float g = smoothstep(0.03, 0.26, hot);
		// (flakes of scale still lie on the hot iron, darker than it)
		float flake = smoothstep(0.60, 0.70, n3(vec3(x * 330.0, s * 210.0, 12.0)) * 0.6 + n3(vec3(x * 800.0, s * 560.0, 15.0)) * 0.4) * near;
		hot -= flake * 0.30 * smoothstep(1.05, 0.55, hot);
		vec3 f = fire(hot);
		c = mix(c, f * 0.62, g);
		// (its light on the steel beside it)
		vec3 lit = vec3(1.0, 0.28, 0.05) * exp(min(e + 0.006, 0.0) / 0.007) * (0.06 + 0.16 * h) * (1.0 - g) * smoothstep(0.012, 0.04, s);
		ALBEDO = lin(c) * mix(1.0, 0.45, g);
		METALLIC = 0.42 * (1.0 - g);
		ROUGHNESS = mix(mix(0.36, 0.52, scale_ * (1.0 - bevel)), 0.8, g);
		SPECULAR = 0.5 * (1.0 - 0.8 * g);
		EMISSION = lin(c) * 0.09 * (1.0 - g) + lin(f) * g * (0.72 + 0.55 * h) + lit;
	} else if (pt < 2.5) {
		// leather: grain and creases, dark in the seams, rubbed pale on the laps; gold wire lies in every seam of the grip
		float s = UV2.x;
		vec3 q = rp * 330.0;
		float g1 = n3(q) * 0.6 + n3(q * 2.3 + 5.0) * 0.4;
		float old = n3(rp * 70.0);
		float lap = pt < 1.5 ? fract(s / 0.0092 - UV.x) : 0.5;
		float ew = max(fwidth(s) / 0.0092, 0.02);
		float wire = pt < 1.5 ? 1.0 - smoothstep(0.075, 0.075 + ew, min(lap, 1.0 - lap)) : 0.0;
		float folds = pt < 1.5 ? 0.0 : pow(0.5 + 0.5 * cos(UV.x * TAU * 14.0 + 0.5 * n3(rp * 90.0) * TAU), 3.0);
		NORMAL = relief(VERTEX, NORMAL, ((g1 - 0.5) * 0.00035 - folds * 0.0004) * near * (1.0 - wire));
		vec3 c = leather * (0.62 + 0.75 * g1) * mix(0.8, 1.15, old);
		c = mix(c, leather * 1.9 + 0.06, 0.45 * smoothstep(0.35, 0.6, lap) * smoothstep(0.9, 0.6, lap) * (0.4 + 0.6 * old));
		c = mix(c, seam, 0.8 * max(smoothstep(0.24, 0.08, min(lap, 1.0 - lap)), folds * 0.35));
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		float tw = 0.5 + 0.5 * sin((UV.x * 60.0 + s * 420.0) * TAU);
		vec3 gold = gilt(rr) * mix(0.82, 0.55 + 0.55 * tw, near);
		c = mix(c, gold, wire);
		ALBEDO = lin(c);
		METALLIC = 0.35 * wire;
		ROUGHNESS = mix(0.58, 0.32, wire);
		SPECULAR = 0.4;
		EMISSION = lin(c) * mix(0.05, 0.12, wire);
	} else {
		// gold: leaves cut along the bar, a wave and beads round the rings
		float gr = 0.0;
		float h = 0.0;
		if (pt < 3.5) {
			float a = UV.x * 18.0;
			float ea = fwidth(a);
			float v = UV.y;
			float ev = fwidth(v);
			float q = fract(a) - 0.5;
			float bead = smoothstep(0.42, 0.12, length(vec2(q, (v - 0.5) * 3.4)));
			h = bead * 0.0009 * near;
			gr = max(cut(v - 0.27, 0.025, ev), cut(v - 0.73, 0.025, ev)) + (1.0 - smoothstep(0.02, 0.5, bead)) * step(0.3, v) * step(v, 0.7) * 0.6 * near;
		} else {
			// (t along it, both ways from its middle; leaves in pairs swept outward)
			float t = abs(UV2.x - 0.5) * 2.0;
			float et = fwidth(UV2.x) * 2.0;
			float v = abs(fract(UV.x * 2.0) - 0.5) * 2.0 / 0.62;           // 0 along the middle of its front and its back, past 1 on its edges
			float n = t * 11.0 - v * 0.9;
			float f = fract(n);
			float leaf = sqrt(max(1.0 - pow(abs(2.0 * f - 1.0), 2.0), 0.0)) * smoothstep(1.05, 0.8, v) * smoothstep(0.0, 0.13, v);
			float on = step(t, 0.78) * step(0.16, t);
			float disc = length(vec2(t * 3.1, v * 0.9));
			float ed = et * 3.1;
			gr = on * (1.0 - smoothstep(0.08, 0.5, leaf)) * 0.8 * near;
			gr = max(gr, max(cut(disc - 0.44, 0.03, ed), cut(disc - 0.34, 0.02, ed)) * step(t, 0.2));
			float petals = 0.20 + 0.06 * cos(atan(v * 0.9, t * 3.1 + 0.0001) * 8.0);
			gr = max(gr, cut(disc - petals, 0.022, ed));
			gr = max(gr, max(cut(t - 0.80, 0.010, et), cut(t - 0.84, 0.008, et)));
			h = on * leaf * 0.0006 * near;
		}
		gr = clamp(gr, 0.0, 1.0);
		NORMAL = relief(VERTEX, NORMAL, h - gr * 0.0003);
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		vec3 c = gilt(rr);
		c = mix(c, vec3(0.40, 0.22, 0.06), smoothstep(0.55, 0.3, n3(rp * 110.0)) * 0.35);
		c = mix(c, vec3(0.17, 0.09, 0.03), gr * 0.78);
		ALBEDO = lin(c);
		METALLIC = 0.36 * (1.0 - gr);
		ROUGHNESS = 0.33;
		EMISSION = lin(c) * 0.12;
	}
}
"""
