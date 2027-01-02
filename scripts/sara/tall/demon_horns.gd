# The owner-only demon's horns on the tall body: one a side, out and back over her head, a dip, the tip up again. Plates ring by
# ring, near-black at the root, violet and lit from inside over the arch with lilac edges, a smooth end that glows hot pink;
# every twelve seconds the plates lift one after the other. Three rose-gold bands on each, chains swagged between them and two
# long ones from horn to horn behind her head. A soft haze round them, embers rising off the tips. All of it moves on TIME in
# the shaders. About 15,000 triangles near by, 6,000 and 3,300 further away (lean_bag.gd).
#
# Haze and embers are points on the horns that only the shader opens and carries off: the crouch measures a crown by its
# meshes' boxes. Built in the figure's space, then put into the head bone's and fitted to the head that wears them.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const G = preload("res://scripts/tall/theo_demon_kit.gd")
const Lean = preload("res://scripts/sara/tall/lean_bag.gd")
const SD = preload("res://scripts/sara/tall/sara_demon_tall.gd")

# Her left horn (x mirrored for the right): root on the temple, out and back over the side of the head, a dip, the tip up again.
const PATH := [Vector3(0.05, 2.192, 0.05), Vector3(0.086, 2.238, 0.052), Vector3(0.127, 2.288, 0.028), Vector3(0.162, 2.313, -0.026),
		Vector3(0.179, 2.303, -0.09), Vector3(0.175, 2.276, -0.145), Vector3(0.16, 2.282, -0.195), Vector3(0.149, 2.326, -0.224),
		Vector3(0.157, 2.38, -0.236), Vector3(0.193, 2.438, -0.252)]
const RADII := [[0.0, 0.0345], [0.12, 0.0345], [0.3, 0.0335], [0.5, 0.0285], [0.65, 0.0234], [0.76, 0.0192], [0.88, 0.0122], [0.95, 0.0061], [1.0, 0.0005]]
const RIDGE := 0.92            # a plate's length, in radii
const END := 0.755             # where the plates stop and the smooth glowing end begins
const BANDS := [0.17, 0.535, 0.74]
const LINK := 0.0125           # a chain link's length (the bodice's is 0.0105, its wire 0.0016)
const WIRE := 0.0019
const SIDES := 12
const EMBERS := 11             # off each tip
const MOTES := 2               # and a few violet ones off each arch

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "SaraTallHorns"
	var hold := Node3D.new()
	hold.name = "Pair"
	n.add_child(hold)
	var a := _size(SD.hull())
	var b := _size(hull)
	var k := clampf(b.x / a.x, 0.5, 2.5) if a.x > 0.0 and b.x > 0.0 else 1.0
	hold.transform = Transform3D(Basis().scaled(Vector3.ONE * k), Vector3(0, b.y - a.y * k, 0) if b.x > 0.0 else Vector3.ZERO) * K.space("head")
	_put(hold, "Horns", _horns(), K.material("sara_horn", HORN), 0.03)
	_put(hold, "Metal", _metal(), K.material("sara_horn_metal", METAL, {"gold_col": Color(SD.PALETTE["gold"]), "gold_light_col": Color(SD.PALETTE["gold_light"])}), 0.05)
	_put(hold, "Lights", _lights(), K.material("sara_horn_light", LIGHT), 0.4).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


static func _put(hold: Node3D, what: String, mesh: Mesh, mat: Material, margin: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = what
	mi.mesh = mesh
	mi.material_override = mat
	mi.extra_cull_margin = margin
	hold.add_child(mi)
	return mi


# (half width, top) of a head
static func _size(h: PackedVector3Array) -> Vector2:
	var o := Vector2(0.0, -INF)
	for p in h:
		o = Vector2(maxf(o.x, absf(p.x)), maxf(o.y, p.y))
	return o


static func _fine(side: float) -> Array:
	return G.along(K.spline(G.mir(PATH, side), 200), 400)


static func _at(fine: Array, t: float) -> Vector3:
	var f := clampf(t, 0.0, 1.0) * 400.0
	var k := mini(int(f), 399)
	return (fine[k] as Vector3).lerp(fine[k + 1], f - k)


# At t along the horn: [middle, out (the outside of its bend: forward at the root, up and outward over the arch), across, tangent]
static func _frame(fine: Array, t: float, side: float) -> Array:
	var key := "frames%d" % int(side)
	if not _cache.has(key):
		_cache[key] = K.frames(fine, Vector3(0, 0, 1))
	var f: Array = _cache[key][clampi(int(round(t * 400.0)), 1, 399)]
	return [_at(fine, t), f[1], (f[2] as Vector3).cross(f[1]).normalized(), f[2]]


# ---------------- the horns ----------------

# UV (round the horn, along it in plates), UV2 (how far along, how free the plates are to lift); COLOR.r the plate's height
# (0 its groove, 1 its edge), g along the plate (0 at its edge .. 1 under the next; the rise to the edge has 0 at the groove
# too), b the smooth end, a 0 / 0.5 the right / left horn, + 0.25 on the rise. CUSTOM0.xyz: straight out of the horn.
static func _horns() -> ArrayMesh:
	if _cache.has("horns"):
		return _cache["horns"]
	var b := Lean.Bag.new()
	b.use(SD._rigid)
	for side: float in [-1.0, 1.0]:
		var fine := _fine(side)
		var total := 0.0
		for i in 400:
			total += (fine[i] as Vector3).distance_to(fine[i + 1])
		var t := 0.0
		var num := 0
		while t < END:
			var dt := K.curve(RADII, t) * RIDGE / total
			if t + dt * 1.5 > END:
				dt = END - t
			var tilt := (K.hash1(num * 3.1 + side) - 0.5) * 0.12
			var tall := 1.0 + 0.05 * (K.hash1(num * 7.7 + side * 2.0) - 0.5)
			# the rise to this plate's edge, then its slow fall to the next one's groove: apart, so the edge stays sharp
			_rings(b, fine, side, num, [[t, 0.93 if num > 0 else 1.0, 0.0, 0.0], [t + dt * 0.05, 1.085 * tall, 1.0, 0.0]], 0.25, tilt, [[1, 2], [1, 3]])
			_rings(b, fine, side, num, [[t + dt * 0.05, 1.085 * tall, 1.0, 0.0], [t + dt * 0.3, 1.06 * tall, 0.8, 0.27],
					[t + dt * 0.65, 1.0, 0.4, 0.63], [t + dt, 0.93, 0.0, 1.0]], 0.0, tilt, [[2, 2], [3, 3]])
			t += dt
			num += 1
		var end := [[END, 0.93, 0.0, 0.0], [END + 0.012, 1.0, 0.5, 0.0]]
		var q := END + 0.035
		while q < 0.985:
			end.append([q, 1.0, 0.5, 0.0])
			q += 0.024 if q < 0.9 else 0.016
		end.append([1.0, 1.0, 0.5, 0.0])
		_rings(b, fine, side, 99, end, 0.0, 0.0, [[2, 2], [4, 3]])
	_cache["horns"] = b.finish(0.0014, 0.0045)
	return _cache["horns"]


# rows: [how far along, times as thick, COLOR.r, COLOR.g]
static func _rings(b: Lean.Bag, fine: Array, side: float, num: int, rows: Array, rise: float, tilt: float, thin: Array) -> void:
	b.group()
	var base: int = b.v.size()
	var mids := []
	for i in rows.size():
		var t: float = rows[i][0]
		var end := smoothstep(END - 0.03, END + 0.03, t)
		var stand := lerpf(0.4, 1.0, smoothstep(0.08, 0.24, t))
		var fr := _frame(fine, t, side)
		mids.append(fr[0])
		var r := K.curve(RADII, t)
		# (no plate lifts against a band)
		var free := 1.0
		for bt: float in BANDS:
			free *= smoothstep(0.022, 0.05, absf(t - bt))
		for j in SIDES + 1:
			var a := TAU * float(j % SIDES) / SIDES
			var d := (fr[1] as Vector3) * cos(a) + (fr[2] as Vector3) * sin(a)
			# a blunt keel along the outside, the edges bowed toward the root there, no plate quite straight
			var keel := 1.0 + 0.05 * pow(maxf(cos(a), 0.0), 3.0) * (1.0 - end) - 0.03 * absf(sin(2.0 * a)) * (1.0 - end)
			var h: float = rows[i][2]
			var bow := (-0.3 * pow(maxf(cos(a), 0.0), 2.0) + 0.1) * r * (1.0 - end) * smoothstep(0.08, 0.2, t)
			bow += tilt * sin(a + num * 1.7) * r * h * (1.0 - end) * smoothstep(0.08, 0.2, t)
			var jut := 1.0 + 0.07 * (K.noise2(a * 1.6 + num * 5.0, num * 3.0 + side) - 0.5) * h * (1.0 - end)
			b.paint(Color(h, rows[i][3], end, (0.5 if side > 0.0 else 0.0) + rise), 0.0)
			b.own0.append(d)
			b.add((fr[0] as Vector3) + d * r * (1.0 + (float(rows[i][1]) - 1.0) * stand) * keel * jut + (fr[3] as Vector3) * bow,
					Vector2(float(j) / SIDES, float(num)), Vector2(t, free))
	var w := SIDES + 1
	for i in rows.size() - 1:
		var mid: Vector3 = ((mids[i] as Vector3) + mids[i + 1]) * 0.5
		var back: Vector3 = ((mids[i] as Vector3) - mids[i + 1]).normalized() * 0.02 if rise > 0.0 else Vector3.ZERO
		for j in SIDES:
			var p: int = base + i * w + j
			var o: Vector3 = (b.v[p] + b.v[p + w + 1]) * 0.5 - mid + back
			b.tri(p, p + 1, p + w + 1, o)
			b.tri(p, p + w + 1, p + w, o)
	b.net(base, rows.size(), w, false, thin)


# ---------------- the bands and the chains ----------------

# COLOR.a: how far a link hangs from the chain's ends (it swings that much, about the line through them).
static func _metal() -> ArrayMesh:
	if _cache.has("metal"):
		return _cache["metal"]
	var b := Lean.Bag.new()
	b.use(SD._rigid)
	b.moves = true
	var ends := {}
	for side: float in [-1.0, 1.0]:
		var fine := _fine(side)
		for n in 3:
			_band(b, fine, side, BANDS[n], [0.0074, 0.0063, 0.0054][n], [0.0032, 0.0028, 0.0025][n])
			# the little rings the chains hang from: under the band, toward the outside; and one at the back, toward her middle
			var fr := _frame(fine, BANDS[n], side)
			var r := K.curve(RADII, BANDS[n]) * 1.13 + 0.003
			for w: Array in [["out", Vector3(side * 0.85, -0.6, 0.0)], ["in", Vector3(-side * 0.55, -0.75, -0.35)]]:
				if n == 0 and w[0] == "in":
					continue
				var d: Vector3 = w[1]
				d = (d - (fr[3] as Vector3) * d.dot(fr[3])).normalized()
				var p: Vector3 = (fr[0] as Vector3) + d * (r + 0.004)
				b.loop(p, d, fr[3], 0.0055, 0.0055, 0.0017, 8, 4, [[2, 2], [2, 2]])
				ends["%s%d%d" % [w[0], n, int(side)]] = p + d * 0.004
		_swag(b, ends["out0%d" % int(side)], ends["out1%d" % int(side)], 0.056, Vector3(side, 0, 0), 0.014, 0.1 + 0.2 * side)
		_swag(b, ends["out1%d" % int(side)], ends["out2%d" % int(side)], 0.046, Vector3(side, 0, 0), 0.008, 0.5 + 0.2 * side)
	# and the two long ones from horn to horn, behind her head
	_swag(b, ends["in1-1"], ends["in11"], 0.045, Vector3(0, 0, -1), 0.03, 0.2)
	_swag(b, ends["in2-1"], ends["in21"], 0.135, Vector3(0, 0, -1), 0.0, 0.75)
	_cache["metal"] = b.finish(0.0016, 0.0045)
	return _cache["metal"]


static func _band(b: Lean.Bag, fine: Array, side: float, t: float, half: float, wire: float) -> void:
	var fr := _frame(fine, t, side)
	var rows := []
	var tg: Vector3 = fr[3]
	b.paint(Color(1, 1, 1, 0), 0.0)
	for e: float in [-1.0, 1.0]:
		var r := K.curve(RADII, t + e * half / 0.52) * 1.09 + 0.0012
		b.loop((fr[0] as Vector3) + tg * e * half, fr[1], fr[2], r * 1.035, r, wire, 24, 6, [[2, 2], [3, 2]])
		var row := []
		for j in 24:
			var a := TAU * j / 24.0
			row.append((fr[0] as Vector3) + tg * e * half + ((fr[1] as Vector3) * cos(a) * 1.035 + (fr[2] as Vector3) * sin(a)) * (r + wire * 0.15))
		rows.append(row)
	b.group()
	var base := b.v.size()
	b.grid(rows, func(p: Vector3) -> Vector3: return p - (fr[0] as Vector3), true)
	b.net(base, 2, 24, true, [[1, 2], [1, 3]])


# A chain from a to e, hanging `sag` below the line between them, `belly` out toward `out` in its middle.
static func _swag(b: Lean.Bag, a: Vector3, e: Vector3, sag: float, out: Vector3, belly: float, phase: float) -> void:
	var pts := []
	for i in 13:
		var t := i / 12.0
		var c := 4.0 * t * (1.0 - t)
		pts.append(a.lerp(e, t) + Vector3.DOWN * sag * c + out * belly * c)
	var path := G.along(K.spline(pts, 160), 200)
	var total := 0.0
	for i in 200:
		total += (path[i] as Vector3).distance_to(path[i + 1])
	b.hinge(a, SD._swing_axis(a, e, pts[6], out), 1.0, 1, clampf(phase, 0.0, 0.95))
	var nl := int(round(total / LINK))
	for li in nl:
		var s := (li + 0.5) / nl
		var k := clampi(int(s * 200.0), 0, 199)
		var c := (path[k] as Vector3).lerp(path[k + 1], s * 200.0 - k)
		var tg := ((path[k + 1] as Vector3) - (path[k] as Vector3)).normalized()
		var o := (out - tg * out.dot(tg)).normalized()
		var sd := tg.cross(o).normalized()
		# (each link a quarter turn on from the last, both of them half turned to the eye, so none is only a line)
		var q := (o + sd if li % 2 == 0 else o - sd).normalized()
		b.paint(Color(1, 1, 1, sin(PI * s)), 0.0)
		b.loop(c, tg, q, LINK * 0.66, LINK * 0.4, WIRE, 8, 4, [[2, 1], [2, 2]])
	b.still()
	b.paint(Color(1, 1, 1, 0), 0.0)


# ---------------- light: the haze, the embers ----------------

# Each a triangle turned to the eye by its shader; part 0 haze, 1 an ember. UV2 (size, a number of its own); COLOR.r how far
# toward the tip's color, g how bright.
static func _lights() -> ArrayMesh:
	if _cache.has("lights"):
		return _cache["lights"]
	var b := Lean.Bag.new()
	b.use(SD._rigid)
	for side: float in [-1.0, 1.0]:
		var fine := _fine(side)
		for q: Array in [[0.3, 0.085, 0.0, 0.7], [0.44, 0.1, 0.0, 1.0], [0.58, 0.1, 0.0, 1.0], [0.72, 0.09, 0.1, 0.9], [0.86, 0.085, 0.5, 0.9], [0.97, 0.07, 1.0, 0.9]]:
			b.paint(Color(q[2], q[3], 0), 0.0)
			b.spark(_at(fine, q[0]), q[1], K.hash1(q[0] * 9.0 + side))
		b.paint(Color(1, 1, 0), 1.0)
		for i in EMBERS:
			var h := K.hash1(i * 5.3 + side * 3.0)
			b.spark(_at(fine, 0.985 - 0.26 * h * h), lerpf(0.003, 0.0056, K.hash1(i * 2.9 + side)), (i + 0.5 + 0.4 * side) / EMBERS * 0.98)
		b.paint(Color(0, 0.8, 0), 1.0)
		for i in MOTES:
			var fr := _frame(fine, 0.36 + 0.2 * i, side)
			b.spark((fr[0] as Vector3) + (fr[1] as Vector3) * 0.03, 0.0036, 0.31 + 0.45 * i + 0.1 * side)
	_cache["lights"] = b.finish()
	return _cache["lights"]


const HORN := "shader_type spatial;\nrender_mode diffuse_burley;\n" + G.GLSL + """
const vec3 tip_deep = vec3(0.42, 0.0085, 0.3424);     // where the smooth end begins
const vec3 tip_hot = vec3(1.0, 0.0732, 0.5382);           // and its point
varying vec3 lp;
varying vec2 u2;
varying vec2 u1;
varying vec4 vc;
varying float raised;
float beat(float t, float a, float b, float c, float d) { return smoothstep(a, b, t) * (1.0 - smoothstep(c, d, t)); }
// the plates lifting one after the other, from the root to the end: once in 12 s, half a second up, a second down
float hackles(float along, float side, float time) {
	float t = mod(time, 12.0) - 2.2 - 0.4 * side - along * 2.6;
	return beat(t, 0.0, 0.7, 0.8, 2.1);
}
void vertex() {
	lp = VERTEX; u1 = UV; u2 = UV2; vc = COLOR;
	raised = hackles(u2.x, step(0.5, vc.a), TIME) * (1.0 - vc.b) * u2.y;
	VERTEX += CUSTOM0.xyz * 0.006 * raised * vc.r;
}
void fragment() {
	float t = u2.x; float h = vc.r; float q = vc.g; float end = vc.b;
	float left = step(0.45, vc.a);
	float rise = smoothstep(0.1, 0.2, vc.a - 0.5 * left);
	float mot = fbm(lp * 42.0);
	float st = vn(vec3(u1.x * 34.0, u1.y * 2.3 + q * 0.9, 3.0 + left * 7.0));
	float st2 = vn(vec3(u1.x * 80.0, u1.y * 2.3 + q * 1.4, 9.0 + left * 7.0));
	// how violet: nearly black at the root, richest over the arch, deeper again before the end
	float vio = smoothstep(0.1, 0.36, t) * (1.0 - 0.42 * smoothstep(0.52, 0.68, t));
	// the light in them, blown on from the root to the tip: slow, never dark
	float wave = 0.5 + 0.5 * sin(TIME * 1.0472 - t * 5.2 + left * 0.5);
	float coal = fbm(lp * 26.0 + vec3(0.0, -TIME * 0.02, 0.0));
	float breath = mix(0.62, 1.3, wave * wave * (3.0 - 2.0 * wave)) * (0.72 + 0.56 * coal);
	vec3 violet = mix(vec3(0.27, 0.05, 0.45), vec3(0.56, 0.19, 0.78), clamp(0.2 + 0.5 * mot + 0.35 * st, 0.0, 1.0));
	vec3 lilac = vec3(0.88, 0.62, 0.98);
	vec3 c = mix(vec3(0.05, 0.035, 0.075) * (0.7 + 0.7 * st), violet, vio);
	// (its back catches the light, its belly is in shadow)
	float back = 0.5 + 0.5 * cos(u1.x * 6.2832);
	c *= mix(0.42, 1.12, smoothstep(0.05, 0.8, back + 0.25 * (mot - 0.5)));
	// each plate: a thin bright edge that runs out in streaks along it, then into the dark under the next one
	float thin = (1.0 - smoothstep(0.025, 0.085, q)) * (1.0 - rise);
	float runs = (1.0 - smoothstep(0.03, 0.12 + 0.75 * st * st2, q)) * (1.0 - rise);
	float edge = max(thin * (0.6 + 0.4 * st), runs * 0.5) * mix(0.45, 1.0, back);
	float under = smoothstep(0.45, 1.0, q);
	c *= 1.0 - 0.72 * under * (1.0 - end);
	c = mix(c, mix(violet, lilac, 0.3 + 0.7 * vio), edge * mix(0.2, 0.8, vio));
	// (the light inside: strongest in each plate's middle, breathing)
	float inner = smoothstep(0.0, 0.3, q) * (1.0 - under);
	vec3 e = L(mix(violet, vec3(0.68, 0.16, 0.86), 0.5)) * vio * (0.08 + 0.4 * inner) * mix(0.5, 1.0, back) * breath;
	e += L(lilac) * edge * mix(0.015, 0.2, vio) * breath;
	// the step up to the edge: a little of the light out of the gap
	c = mix(c, violet * 0.7, rise * vio);
	e += L(vec3(0.56, 0.16, 0.92)) * rise * mix(0.02, 0.32, vio) * breath;
	// (plates lifted: more of it)
	float gap = max(rise * 0.8, smoothstep(0.68, 1.0, q)) * raised;
	e += L(vec3(0.78, 0.3, 0.98)) * gap * mix(0.2, 0.42, vio);
	// the end: clear and smooth, a light inside it, hottest at the point; faint growth lines across it
	vec3 nv = normalize(NORMAL);
	float f = clamp(dot(nv, normalize(VIEW)), 0.0, 1.0);
	float k = smoothstep(0.75, 1.0, t);
	float lines = smoothstep(0.55, 1.0, sin((t - 0.75) * 210.0 + 1.2 * sin(u1.x * 6.2832) + 2.0 * vn(vec3(u1.x * 5.0, t * 9.0, 2.0)))) * (1.0 - smoothstep(0.86, 0.97, t));
	vec3 hot = mix(tip_deep, tip_hot, clamp(k * 1.25 + 0.25 * f + 0.2 * (mot - 0.5), 0.0, 1.0));
	hot = mix(mix(violet, tip_deep, smoothstep(0.745, 0.82, t)), hot, smoothstep(0.76, 0.86, t));
	hot = mix(hot, vec3(1.0, 0.82, 0.84), 0.3 * smoothstep(0.75, 1.0, k) * f);
	hot *= 1.0 - 0.24 * lines;
	hot *= mix(0.72, 1.0, smoothstep(0.1, 0.75, f));
	float glow = 0.9 + 0.14 * sin(TIME * 1.0472 - t * 5.2 + left * 0.5);
	c = mix(c, hot * 0.8, end);
	e = mix(e, L(hot) * (0.3 + 0.95 * k) * glow, end);
	NORMAL = bump(nv, VERTEX, (0.0006 * st + 0.0003 * st2 + 0.0008 * mot) * (1.0 - end), 0.6);
	ALBEDO = L(clamp(c, 0.0, 1.0));
	AO = mix(0.5, 1.0, smoothstep(1.0, 0.6, q));
	AO_LIGHT_AFFECT = 0.4;
	ROUGHNESS = mix(0.36 + 0.2 * mot, 0.42, end);
	SPECULAR = mix(0.5, 0.3, end);
	RIM = 0.3;
	RIM_TINT = 0.6;
	EMISSION = e;
}
"""

# The bodice's rose gold (sara_demon_tall.gd BITS_SHADER), swinging about its hinge.
const METAL := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 gold_col; uniform vec3 gold_light_col;
vec3 turned(vec3 v, vec3 a, float g) { return v * cos(g) + cross(a, v) * sin(g) + a * dot(a, v) * (1.0 - cos(g)); }
void vertex() {
	if (CUSTOM2.w > 0.99) {
		float g = COLOR.a * (0.11 + 0.09 * sin(TIME * 1.5 + fract(CUSTOM2.w) * 10.0));
		VERTEX = CUSTOM1.xyz + turned(VERTEX - CUSTOM1.xyz, CUSTOM2.xyz, g);
		NORMAL = turned(NORMAL, CUSTOM2.xyz, g);
	}
}
void fragment() {
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float sky = smoothstep(-0.3, 0.8, reflect(-wv, wn).y);
	vec3 c = gold_col * (0.72 + 0.38 * sky) + gold_light_col * pow(sky, 6.0) * 0.35;
	ALBEDO = pow(clamp(c, vec3(0.0), vec3(1.0)), vec3(2.2));
	METALLIC = 0.6;
	ROUGHNESS = 0.24;
	SPECULAR = 0.6;
	RIM = 0.2;
	RIM_TINT = 0.6;
	EMISSION = pow(gold_col * 0.08, vec3(2.2));
}
"""

const LIGHT := "shader_type spatial;\nrender_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;\n" + G.GLSL + """
const vec3 tip_hot = vec3(1.0, 0.0732, 0.5382);
varying vec2 u;
varying vec4 vc;
varying float num;
varying float part;
varying float life;
varying float thin;
void vertex() {
	u = (UV - 0.5) * 2.0; vc = COLOR; num = UV2.y; part = CUSTOM0.w;
	if (part < 0.5) {
		float s = length(MODELVIEW_MATRIX[0].xyz);
		vec4 p = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
		// (behind the horn it belongs to, so nothing cuts it)
		p.xyz += normalize(p.xyz) * 0.045 * s;
		p.xy += u * UV2.x * s;
		POSITION = PROJECTION_MATRIX * p;
	} else {
		float n = num;
		float h1 = fract(n * 17.31); float h2 = fract(n * 41.77 + 0.3); float h3 = fract(n * 73.19 + 0.6);
		// one rise in 2 or 3 s, each begun at its own moment
		float len = h1 > 0.5 ? 3.0 : 2.0;
		float a = fract(TIME / len + n);
		life = smoothstep(0.0, 0.28, a) * (1.0 - smoothstep(0.55, 1.0, a));
		vec3 p = VERTEX;
		p.y += (0.05 + 0.13 * h2) * a * (0.6 + 0.4 * a) * (vc.r > 0.5 ? 1.0 : 0.7);
		p.x += (h3 - 0.5) * 0.26 * a + 0.007 * sin(a * 7.0 + n * 40.0) * a;
		p.z += (fract(h1 * 7.0) - 0.6) * 0.18 * a + 0.007 * cos(a * 6.0 + n * 23.0) * a;
		float s = length(MODELVIEW_MATRIX[0].xyz);
		vec4 q = MODELVIEW_MATRIX * vec4(p, 1.0);
		float size = UV2.x * (1.0 - 0.45 * a) * 2.4;
		// (never thinner than about two pixels, and fainter for it)
		float px = 2.0 * -q.z / (VIEWPORT_SIZE.y * PROJECTION_MATRIX[1][1]) * 1.6;
		thin = clamp(size * s / px, 0.0, 1.0);
		q.xy += u * max(size * s, min(px, 0.02));
		POSITION = PROJECTION_MATRIX * q;
	}
}
void fragment() {
	float r = length(u);
	vec3 lit;
	if (part < 0.5) {
		float a = pow(max(1.0 - r, 0.0), 2.0);
		float w = fbm(vec3(u * 2.2 + vec2(0.0, -TIME * 0.12), num * 40.0 + TIME * 0.09));
		a *= 0.45 + 1.0 * smoothstep(0.25, 0.8, w);
		a *= 0.92 + 0.08 * sin(TIME * 1.0472 + num * 6.0);
		vec3 c = mix(vec3(0.4, 0.075, 0.66), L(tip_hot) * 0.8, vc.r);
		lit = c * a * vc.g * 0.27;
	} else {
		float core = 1.0 - smoothstep(0.12, 0.42, r);
		float halo = pow(max(1.0 - r, 0.0), 2.5);
		vec3 c = mix(vec3(0.62, 0.3, 1.0), tip_hot, vc.r);
		vec3 e = L(mix(c, vec3(1.0, 0.8, 0.75), 0.35)) * core * 1.1 + L(c) * halo * 0.8;
		lit = e * life * vc.g * mix(0.45, 1.0, thin);
	}
	// there is as much of it as it shows: with nothing behind it, in the Wardrobe, it stood there black (the light it adds is lit, whatever ALPHA is)
	ALPHA = pow(clamp(max(lit.r, max(lit.g, lit.b)), 0.000001, 1.0), 0.227);
	ALBEDO = lit / ALPHA;
}
"""
