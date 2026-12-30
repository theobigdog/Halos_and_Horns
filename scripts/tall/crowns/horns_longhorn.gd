# Longhorns: a steer's great horns, straight out over the ears and up at the ends. Ivory marbled with gray and brown smoke that
# winds round them and thickens to black at the points, ringed with growth ridges near the head, polished by years of hands.
# Wide tooled brass bands at the roots, a slim ring halfway, scalloped brass caps on the points, and real link chains swagged
# from one to the next with small brass drops. The chains sway. At most 0.75 m from side to side, however big the head.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "demon"
const CROWN := "horns_longhorn"
const CROWN_LABEL := "Longhorns"

# the middle of the horn (his left; x is mirrored for his right)
const PATH := [Vector3(-0.012, -0.011, 0.0), Vector3(0.022, 0.006, 0.003), Vector3(0.066, 0.018, 0.010), Vector3(0.112, 0.020, 0.017), Vector3(0.156, 0.032, 0.020), Vector3(0.192, 0.066, 0.016),
		Vector3(0.215, 0.118, 0.004), Vector3(0.223, 0.172, -0.012)]
const REACH := 0.240           # how far out the tip and its chain are from the root, and how far from his middle they may come when worn
const WIDEST := 0.372
const FAT := [[0.0, 0.0290], [0.12, 0.0280], [0.25, 0.0253], [0.42, 0.0217], [0.60, 0.0174], [0.75, 0.0139], [0.85, 0.0102], [0.93, 0.0068], [0.98, 0.0034], [1.0, 0.0008]]
const SIDES := 16
const MID := 0.4875            # the slim ring
const COLLAR := 0.897          # the ring on the tip's cap
const CAP_FROM := 0.860        # where the cap begins (its rows below are drawn for 0.796 to 1)
# the brass, as rows of [along, how far it stands off the horn, how much its edge is scalloped]
const BAND := [[0.045, 0.0005, 0], [0.047, 0.0040, 0], [0.055, 0.0064, 0], [0.065, 0.0070, 0], [0.075, 0.0063, 0], [0.083, 0.0040, 0], [0.087, 0.0032, 0], [0.118, 0.0034, 0], [0.150, 0.0034, 0],
		[0.181, 0.0032, 0], [0.185, 0.0040, 0], [0.192, 0.0064, 0], [0.201, 0.0070, 0], [0.210, 0.0062, 0], [0.216, 0.0036, 0], [0.217, -0.0012, 0]]
const RING := [[0.470, -0.0012, 0], [0.4715, 0.0026, 0], [0.479, 0.0044, 0], [0.4875, 0.0050, 0], [0.496, 0.0044, 0], [0.5035, 0.0026, 0], [0.505, -0.0012, 0]]
const CAP := [[0.796, -0.0010, 1.0], [0.798, 0.0015, 1.0], [0.812, 0.0019, 0.85], [0.832, 0.0017, 0.25], [0.840, 0.0020, 0], [0.843, 0.0040, 0], [0.850, 0.0051, 0], [0.857, 0.0041, 0], [0.861, 0.0019, 0], [0.885, 0.0023, 0],
		[0.915, 0.0022, 0], [0.943, 0.0018, 0], [0.955, 0.0016, 0], [0.959, 0.0032, 0], [0.966, 0.0038, 0], [0.973, 0.0030, 0], [0.977, 0.0012, 0], [0.989, 0.0008, 0], [1.0, -0.0003, 0]]
const WIRE := 0.00140          # how thick a link's wire is (its radius)

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var n := C.pair("Longhorns", hull, Vector3(0.66, 0.75, 0.05), 0.017, _horn, C.mat("longhorn", SHADER, {"ivory": "#e8d9b8", "honey": "#bd8a4c", "smoke": "#7b6b60", "black": "#17110f",
			"brass_dark": "#37220a", "brass": "#b98a34", "brass_light": "#f8e09a"}))
	for mi: MeshInstance3D in n.get_children():
		# (a big head would make them wider than a doorway)
		mi.scale = Vector3.ONE * minf(mi.scale.x, (WIDEST - absf(mi.position.x)) / REACH)
		mi.extra_cull_margin = 0.02
	n.set_meta("card_lift", 0.2)   # (its Wardrobe card seen from lower down, to show its face: outfit_thumbs.gd card_lift)
	return n


# ---------------- the horn's own space ----------------

static func _line(side: float) -> Dictionary:
	var path: Array = K.spline(PATH.map(func(p: Vector3) -> Vector3: return Vector3(p.x * side, p.y, p.z)), 140)
	var acc := [0.0]
	for i in range(1, path.size()):
		acc.append(float(acc[i - 1]) + (path[i] as Vector3).distance_to(path[i - 1]))
	return {"path": path, "fr": K.frames(path, Vector3(0, 0, 1)), "acc": acc, "side": side}


# [middle, down and out (the outside of the curl), forward, along] at t.
static func _on(l: Dictionary, t: float) -> Array:
	var acc: Array = l["acc"]
	var want := clampf(t, 0.0, 1.0) * float(acc[-1])
	var i := 0
	while i < acc.size() - 2 and float(acc[i + 1]) < want:
		i += 1
	var f := clampf((want - float(acc[i])) / maxf(float(acc[i + 1]) - float(acc[i]), 1e-6), 0.0, 1.0)
	var fr: Array = l["fr"]
	return [(l["path"][i] as Vector3).lerp(l["path"][i + 1], f), (fr[i][0] as Vector3).lerp(fr[i + 1][0], f).normalized() * float(l["side"]),
			(fr[i][1] as Vector3).lerp(fr[i + 1][1], f).normalized(), (fr[i][2] as Vector3).lerp(fr[i + 1][2], f).normalized()]


# The horn's own surface: a little flattened, with long shallow flutes winding round it, growth ridges near the head.
static func _spot(l: Dictionary, t: float, a: float, lift := 0.0, bare := 1.0) -> Vector3:
	var side: float = l["side"]
	var m := _on(l, t)
	var r := K.curve(FAT, t)
	var wild := bare * smoothstep(0.20, 0.26, t) * smoothstep(0.86, 0.74, t)
	var s := 1.0 + wild * (0.026 * cos(a * 3.0 + t * 9.0 + side) + 0.020 * cos(a * 2.0 - t * 5.0) + 0.014 * sin(t * 23.0 + side * 2.0))
	var ridge := 0.5 + 0.5 * cos(TAU * (t * 19.0 + 0.7 * sin(t * 13.0) + 0.13 * sin(a + side) + 0.05 * sin(a * 2.0 + t * 20.0)))
	r = r * s + (ridge - 0.5) * 0.0017 * wild * smoothstep(0.62, 0.30, t) * (0.8 + 0.3 * sin(a + t * 17.0))
	return (m[0] as Vector3) + (m[1] as Vector3) * cos(a) * (r * 1.03 + lift) + (m[2] as Vector3) * sin(a) * (r * 0.94 + lift)


# Rows of points that go round (the last one the first again) joined into a skin; the color carries which way the length runs.
static func _skin(b, rows: Array, alongs: Array, part: float, side: float) -> void:
	var n: int = rows[0].size()
	var base: int = b.v.size()
	b.group()
	for i in rows.size():
		var w: Vector3 = (alongs[i] as Vector3) * 0.5 + Vector3.ONE * 0.5
		b.paint(Color(w.x, w.y, w.z, 1.0 if side > 0.0 else 0.0), part)
		for j in n:
			b.add(rows[i][j][0], Vector2(float(j) / (n - 1), float(i) / (rows.size() - 1)), rows[i][j][1])
	for i in rows.size() - 1:
		for j in n - 1:
			var p := base + i * n + j
			b.idx.append_array([p, p + 1, p + n, p + 1, p + n + 1, p + n] if side > 0.0 else [p, p + n, p + 1, p + 1, p + n, p + n + 1])


# ---------------- the meshes ----------------

static func _horn(side: float) -> ArrayMesh:
	if _cache.has(side):
		return _cache[side]
	var b = C.bag()
	var l := _line(side)
	var ts := [0.0, 0.05]
	for i in 24:
		ts.append(lerpf(0.205, 0.485, i / 23.0))
	for i in range(1, 11):
		ts.append(lerpf(0.485, 0.880, i / 10.0))
	var rows := []
	var alongs := []
	for t: float in ts:
		var row := []
		for j in SIDES + 1:
			row.append([_spot(l, t, TAU * (j % SIDES) / SIDES), Vector2(t, 0)])
		rows.append(row)
		alongs.append(_on(l, t)[3])
	_skin(b, rows, alongs, 0.0, side)
	_metal(b, l, BAND, 1.0, 18)
	_metal(b, l, RING, 2.0, 16)
	_metal(b, l, CAP, 3.0, 18)
	# the chains: from the band to the ring to the cap's collar
	var eyes := []
	for q: Array in [[0.2015, 0.0066], [MID, 0.0046], [COLLAR, 0.0047]]:
		var m := _on(l, q[0])
		var p: Vector3 = _spot(l, q[0], 0.0, float(q[1]) + 0.0024, 0.0)
		b.paint(Color(0, 0, 0), 4.0)
		_link(b, p, m[1], m[3], 0.0040, 0.0036, 0.0012)
		eyes.append(p + (m[1] as Vector3) * 0.0022)
	_swag(b, eyes[0], eyes[1], 0.031, 0.10 + 0.13 * side)
	_swag(b, eyes[1], eyes[2], 0.036, 0.45 + 0.13 * side)
	_pendant(b, (eyes[1] as Vector3) + Vector3(0, -0.0015, 0), 0.0, 1.12, true, 0.80 + 0.13 * side)
	_pendant(b, (eyes[2] as Vector3) + Vector3(0, -0.0015, 0), 0.0, 0.88, false, 0.30 + 0.13 * side)
	_cache[side] = b.commit_rigid()
	return _cache[side]


# A band, ring or cap round the horn from its rows.
static func _metal(b, l: Dictionary, prof: Array, part: float, sides: int) -> void:
	var rows := []
	var alongs := []
	for q: Array in prof:
		var row := []
		for j in sides + 1:
			var a := TAU * (j % sides) / sides
			# (the cap's edge: six round tongues lying down along the horn)
			var t := float(q[0]) - 0.030 * float(q[2]) * pow(absf(cos(a * 3.0)), 0.8)
			var at := t if part < 2.5 else lerpf(CAP_FROM, 1.0, (t - 0.796) / 0.204)
			row.append([_spot(l, at, a, q[1], 0.0), Vector2(t, float(q[1]))])
		rows.append(row)
		alongs.append(_on(l, float(q[0]) if part < 2.5 else lerpf(CAP_FROM, 1.0, (float(q[0]) - 0.796) / 0.204))[3])
	_skin(b, rows, alongs, part, l["side"])


# One link: a long loop round `p`, its length along `t`, its width along `w`; the color says how far it swings, when, and how late.
static func _link(b, p: Vector3, t: Vector3, w: Vector3, half: float, wide: float, r: float) -> void:
	t = t.normalized()
	w = (w - t * w.dot(t)).normalized()
	var n := t.cross(w)
	var base: int = b.v.size()
	b.group()
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		# (straight sides, round ends)
		var long := half - wide
		var q := Vector2(cos(a) * wide + signf(cos(a)) * long, sin(a) * wide)
		var out := t * cos(a) + w * sin(a)
		for j in 3:
			var g := TAU * j / 3.0
			b.add(p + t * q.x + w * q.y + (out * cos(g) + n * sin(g)) * r, Vector2(i / 8.0, j / 3.0), Vector2(cos(g), 0))
	for i in 8:
		for j in 3:
			var v0 := base + i * 3 + j
			var v1 := base + i * 3 + (j + 1) % 3
			var u0 := base + (i + 1) % 8 * 3 + j
			var u1 := base + (i + 1) % 8 * 3 + (j + 1) % 3
			b.idx.append_array([v0, v1, u0, v1, u1, u0])


# A chain hanging from p to q, `sag` deep in its middle, with a drop there.
static func _swag(b, p: Vector3, q: Vector3, sag: float, phase: float) -> void:
	var fine := []
	var acc := [0.0]
	for i in 61:
		var s := i / 60.0
		fine.append(p.lerp(q, s) + Vector3(0, -sag * 4.0 * s * (1.0 - s), 0))
		if i > 0:
			acc.append(float(acc[i - 1]) + (fine[i] as Vector3).distance_to(fine[i - 1]))
	var n := roundi(float(acc[-1]) / 0.0102)
	if n % 2 == 0:
		n += 1                                      # (a middle link to hang the drop from)
	var step := float(acc[-1]) / n
	var k := 0
	for i in n:
		var want := (i + 0.5) * step
		while k < 59 and float(acc[k + 1]) < want:
			k += 1
		var f := (want - float(acc[k])) / (float(acc[k + 1]) - float(acc[k]))
		var at: Vector3 = (fine[k] as Vector3).lerp(fine[k + 1], f)
		var t: Vector3 = ((fine[k + 1] as Vector3) - fine[k]).normalized()
		var s := (k + f) / 60.0
		b.paint(Color(sag * 4.0 * s * (1.0 - s) / 0.1, phase, 0.0), 4.0)
		var flat: Vector3 = t.cross(Vector3(0, 0, 1)).normalized()
		_link(b, at, t, (flat if i % 2 == 0 else Vector3(0, 0, 1)) + flat * 0.25, step * 0.5 + WIRE, 0.0037, WIRE)
	_pendant(b, p.lerp(q, 0.5) + Vector3(0, -sag - 0.0022, 0), sag, 1.0, false, phase)


# A small brass drop on a link of its own, hung at p, which is itself `down` below what the chain swings from.
static func _pendant(b, p: Vector3, down: float, k: float, beads: bool, phase: float) -> void:
	b.paint(Color((down + 0.004) / 0.1, phase, 0.25), 4.0)
	_link(b, p + Vector3(0, -0.0030, 0), Vector3(0, -1, 0), Vector3(1, 0, 0.4), 0.0044, 0.0028, 0.0011)
	var prof := [[0.0, 0.0010], [0.0016, 0.0024], [0.0032, 0.0014], [0.0060, 0.0030], [0.0098, 0.0050], [0.0128, 0.0050], [0.0155, 0.0032], [0.0168, 0.0004]]
	if beads:
		prof = [[0.0, 0.0008], [0.0024, 0.0031], [0.0048, 0.0009], [0.0070, 0.0034], [0.0094, 0.0009]] + prof.map(func(q: Array) -> Array: return [float(q[0]) + 0.0098, q[1]]).slice(1)
	var base: int = b.v.size()
	var top := p + Vector3(0, -0.0062, 0)
	b.group()
	for i in prof.size():
		var y := float(prof[i][0]) * k
		b.paint(Color((down + 0.0062 + y) / 0.1, phase, 0.45), 5.0)
		for j in 7:
			b.add(top + C.radial(TAU * j / 7.0) * float(prof[i][1]) * k + Vector3(0, -y, 0), Vector2(j / 7.0, float(i) / (prof.size() - 1)), Vector2(float(prof[i][1]) / 0.005, 0))
	for i in prof.size() - 1:
		for j in 7:
			var v0 := base + i * 7 + j
			var v1 := base + i * 7 + (j + 1) % 7
			b.idx.append_array([v0, v0 + 7, v1, v1, v0 + 7, v1 + 7])


# ---------------- the shader ----------------

const SHADER := """
uniform vec3 ivory; uniform vec3 honey; uniform vec3 smoke; uniform vec3 black; uniform vec3 brass_dark; uniform vec3 brass; uniform vec3 brass_light;
varying mat3 to_view;
varying float hand;
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	hand = COLOR.a * 2.0 - 1.0;
	to_view = mat3(MODELVIEW_MATRIX);
	if (pt > 3.5) {
		// the chains swing from their ends: the lower a link hangs, the farther it goes, and a drop comes after its chain
		float low = vc.r * 0.1;
		float a = vc.g * TAU;
		// (speeds that come round whole times in an hour, when TIME starts over)
		float w = 0.17 * sin(TIME * 1.549852 + a - vc.b * 2.0) * (0.65 + 0.35 * sin(TIME * 0.370010 + a * 2.0));
		VERTEX.z += low * w;
		VERTEX.x += low * 0.07 * sin(TIME * 1.150172 + a * 1.7 - vc.b * 2.0);
		VERTEX.y += low * w * w * 0.5;
	}
}
// long grain, hair-fine cracks near the band, small dents of a long life
float grain(float t, float a, float calm) {
	vec2 cs = vec2(cos(a), sin(a)) + hand * 5.0;
	float raw = smoothstep(0.80, 0.25, t);
	float h = n3(vec3(cs * 10.0, t * 7.0)) * 0.00011 * (0.4 + 0.6 * raw) + n3(vec3(cs * 27.0, t * 14.0)) * 0.00006 * calm * raw;
	h += n3(vec3(cs * 2.2, t * 95.0)) * 0.00015 * calm * raw;
	float cr = n3(vec3(cs * 7.0, t * 5.0 + 20.0));
	h -= pow(max(1.0 - abs(cr * 2.0 - 1.0), 0.0), 14.0) * 0.00060 * smoothstep(0.40, 0.23, t) * calm;
	return h;
}
// the tooled band: p in one panel (0,0 its middle, 1 wide and high): a scroll, a flower at each side of it; x height, y ground
vec2 tool(vec2 p) {
	float r = length(p);
	float th = atan(p.y, p.x) / TAU;
	float arm = abs(fract(r / 0.155 - th + 0.5) - 0.5) * 0.155;
	float line = smoothstep(0.056, 0.030, arm) * smoothstep(0.395, 0.355, r) * smoothstep(0.02, 0.06, r + 0.03);
	float eye = smoothstep(0.075, 0.045, r);
	vec2 q = vec2(abs(p.x) - 0.5, p.y);
	float rq = length(q);
	float an = atan(q.y, q.x);
	float petal = 0.21 * (0.62 + 0.38 * abs(cos(an * 3.0)));
	float flower = smoothstep(petal, petal - 0.05, rq) * (0.55 + 0.45 * smoothstep(0.02, 0.10, abs(rq - 0.075)));
	// little leaves filling the corners
	vec2 k = vec2(abs(p.x) - 0.33, abs(p.y) - 0.385);
	float leaf = smoothstep(1.0, 0.7, length(vec2(k.x * 0.8 + k.y * 0.6, (k.y * 0.8 - k.x * 0.6) * 2.4)) / 0.125);
	float h = max(max(line, eye), max(flower, leaf * 0.85));
	return vec2(h, 1.0 - smoothstep(0.1, 0.5, h));
}
void fragment() {
	vec3 c;
	float px = length(fwidth(rp));
	float calm = clamp(1.7 - px * 650.0, 0.0, 1.0);
	float t = UV2.x;
	float a = UV.x * TAU;
	vec3 along = normalize(to_view * (vc * 2.0 - 1.0));
	vec3 round_ = normalize(cross(along, NORMAL)) * -hand;
	if (pt < 0.5) {
		float h0 = grain(t, a, calm);
		float rad = 0.032 * (1.0 - 0.8 * t) + 0.002;
		NORMAL = normalize(NORMAL - along * (grain(t + 0.0015, a, calm) - h0) / (0.0015 * 0.35) - round_ * (grain(t, a + 0.02, calm) - h0) / (0.02 * rad));
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		// smoke wound round and along it, folded into itself, thicker toward the point
		float tw = a + t * 5.5 * hand;
		vec2 cs = vec2(cos(tw), sin(tw)) + hand * 5.0;
		float warp = n3(vec3(cs * 1.5, t * 5.0));
		float m1 = n3(vec3(cs * 1.9 + warp * 1.6, t * 4.2 + warp * 1.8));
		float m2 = n3(vec3(cs * 5.2 + warp * 2.0, t * 8.5 + m1 * 2.0));
		float hair = n3(vec3(cs * 17.0, t * 7.0)) * 0.6 + n3(vec3(cs * 34.0, t * 16.0)) * 0.4;
		float sm = m1 * 0.66 + m2 * 0.27 + hair * 0.07;
		c = mix(ivory, honey, 0.30 * smoothstep(0.35, 0.75, m2) + 0.16 * smoothstep(0.55, 0.25, t));
		c *= 0.93 + 0.12 * hair;
		float deep = smoothstep(0.24, 0.88, t);
		c = mix(c, smoke, smoothstep(0.46 - 0.24 * deep, 0.70 - 0.19 * deep, sm) * 0.85);
		c = mix(c, honey * 0.62, smoothstep(0.05, 0.0, abs(sm - (0.52 - 0.27 * deep))) * 0.40);
		c = mix(c, black, smoothstep(0.78 - 0.50 * deep, 0.98 - 0.46 * deep, sm) * 0.92);
		c = mix(c, black, smoothstep(0.62, 0.82, t + (sm - 0.5) * 0.40) * 0.96);
		// dirt in the furrows between the ridges, in the cracks, and up against the brass
		c = mix(c, honey * 0.42, clamp((0.00004 - h0) * 2500.0, 0.0, 0.5) * smoothstep(0.7, 0.3, t));
		float by = min(abs(t - 0.217), min(abs(t - 0.4685), abs(t - 0.5065)));
		c *= 1.0 - 0.5 * smoothstep(0.022, 0.0, by);
		// polish: the sky on its upper side, a soft window, light coming through at the edges
		float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		c = mix(c, vec3(1.0, 0.97, 0.90), 0.26 * smoothstep(0.45, 0.95, rr.y) + 0.20 * smoothstep(0.62, 0.72, rr.y) * smoothstep(0.92, 0.84, rr.y));
		c = mix(c, honey, 0.32 * pow(1.0 - face, 2.5) * (1.0 - deep));
		ROUGHNESS = mix(0.30, 0.24, deep);
		SPECULAR = 0.5;
		EMISSION = lin(c) * 0.05;
		c *= 0.93;
	} else {
		float gr = 0.0;                                             // how deep in the ground
		float hi = 0.0;                                             // rubbed bright
		if (pt < 1.5) {
			float lo = smoothstep(0.0855, 0.0835, t) + smoothstep(0.1825, 0.1845, t);
			if (lo > 0.5) {
				// the two edges: a thick cord
				float tw = UV.x * 26.0 + t * 26.0 * (t > 0.13 ? -1.0 : 1.0);
				float far = clamp(1.5 - fwidth(UV.x) * 26.0 * 2.0, 0.0, 1.0);
				float s = sin(tw * PI);
				float cord = mix(0.65, sqrt(max(abs(s), 0.0)), far);
				float g = far * cos(tw * PI) * sign(s) / max(sqrt(max(abs(s), 0.0)), 0.35);
				NORMAL = normalize(NORMAL - (round_ * 0.62 + along * 0.30 * (t > 0.13 ? -1.0 : 1.0)) * g * 0.62);
				gr = (1.0 - cord) * 0.85;
				hi = cord * 0.25;
			} else {
				vec2 p = vec2(fract(UV.x * 6.0) - 0.5, (t - 0.134) / 0.098);
				float st = 0.012;
				float flip = mod(floor(UV.x * 6.0), 2.0) * 2.0 - 1.0;
				p.y *= flip;
				float far = clamp(1.6 - fwidth(UV.x) * 6.0 * 14.0, 0.0, 1.0);
				vec2 q = tool(p);
				float gx = (tool(p + vec2(st, 0.0)).x - tool(p - vec2(st, 0.0)).x) / (2.0 * st);
				float gy = (tool(p + vec2(0.0, st)).x - tool(p - vec2(0.0, st)).x) / (2.0 * st) * flip;
				NORMAL = normalize(NORMAL - (round_ * gx + along * gy) * 0.040 * far);
				// (the ground is punched all over with a fine point)
				float dot_ = n3(vec3(UV.x * 330.0, t * 620.0, 1.0));
				gr = q.y * (0.62 + 0.30 * dot_) * mix(0.6, 1.0, far);
				hi = q.x * 0.35 * far;
				gr = max(gr, 0.8 * smoothstep(0.004, 0.001, abs(abs(t - 0.134) - 0.0462)));
			}
		} else if (pt < 2.5) {
			// the slim ring: a groove either side of its crown
			gr = 0.7 * smoothstep(0.0032, 0.0012, abs(abs(t - 0.4875) - 0.0072));
			hi = 0.3 * smoothstep(0.006, 0.0, abs(t - 0.4875));
		} else if (pt < 3.5) {
			// the cap: a line inside its scalloped edge, a row of small dots over it, then plain and polished
			float edge = t - (0.797 - 0.030 * pow(abs(cos(a * 3.0)), 0.8));
			gr = 0.8 * smoothstep(0.0022, 0.0010, abs(edge - 0.0075)) * step(t, 0.84);
			gr = max(gr, 0.75 * smoothstep(0.0030, 0.0010, min(min(abs(t - 0.8405), abs(t - 0.8605)), min(abs(t - 0.9565), abs(t - 0.9775)))));
			hi = 0.35 * smoothstep(0.86, 0.95, t);
		} else if (pt < 4.5) {
			gr = 0.42 * smoothstep(0.2, -0.7, UV2.x);
		} else {
			gr = 0.55 * smoothstep(0.55, 0.2, UV2.x);
			hi = 0.2 * smoothstep(0.8, 1.0, UV2.x);
		}
		float old = n3(rp * 55.0) * 0.55 + n3(rp * 190.0) * 0.45;
		if (pt < 3.5) { NORMAL = relief(VERTEX, NORMAL, old * (pt < 1.5 ? 0.0009 : 0.0004) * calm); }
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		c = metal(brass_dark, brass, brass_light, rr);
		c = mix(c, vec3(0.42, 0.33, 0.14), 0.40 * smoothstep(0.58, 0.32, old));
		c = mix(c, min(c * 1.22, vec3(1.0)), hi);
		c = mix(c, brass_dark * 0.75, gr * 0.86);
		ROUGHNESS = mix(0.29, 0.5, max(gr, smoothstep(0.55, 0.3, old) * 0.7));
		METALLIC = 0.35 * (1.0 - gr);
		EMISSION = lin(c) * 0.11;
	}
	ALBEDO = lin(c);
}
"""
