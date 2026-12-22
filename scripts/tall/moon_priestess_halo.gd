# The Moon Priestess's crown (moon_priestess.gd's CROWN "moon_phase_halo", "Moon-phase halo"): a polished silver ring lying
# level over her head and carrying the moon's whole month round it, each phase a small upright medallion facing outward
# (a silver rim, a domed moonstone face lit as far as its phase, the rest midnight enamel): from the front the great
# crescent, horns up and cut clean through, then on each side the thin crescent, the half moon and the gibbous, and the full
# moon behind. A finer ring runs inside, small stars sit between the moons. The moonstone breathes very slowly (one
# breath in about eleven seconds, a small one); nothing else moves.
# Built in its own frame (the ring in the xz plane round the origin, +Z her front), placed over the head from the hull like
# the other halos (doom_herald_halo.gd's crown()).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")

const R := 0.165               # the ring's radius (head-bone units, before the holder's scale)
const CLEAR := 0.06            # the ring over the top of the head
const TILT := -0.12            # leaning back a little, so the crescent stands up over her brow
# The phases round the ring from her front: [angle from the front toward her left, radius, how much is lit 0..1]
# (0.0 marks the great crescent, built as itself). Her left waxes, her right wanes, the full moon behind.
const PHASES := [[0.0, 0.084, 0.0], [0.82, 0.03, 0.26], [1.57, 0.034, 0.5], [2.36, 0.034, 0.77], [PI, 0.04, 1.0],
		[-0.82, 0.03, -0.26], [-1.57, 0.034, -0.5], [-2.36, 0.034, -0.77]]

# Part ids (CUSTOM0.w)
const P_SILVER := 0.0
const P_MOON := 1.0            # a medallion's face: UV -1..1 across it, COLOR.r the lit share (0.5 + 0.5 * signed)
const P_GLOW := 2.0            # moonstone all over: the crescent's inlay

static var _cache := {}


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "MoonHalo"
	var top := -INF
	var rx := 0.0
	var z0 := INF
	var z1 := -INF
	for p in hull_pts:
		top = maxf(top, p.y)
	for p in hull_pts:
		if p.y > top - 0.08:
			rx = maxf(rx, absf(p.x))
			z0 = minf(z0, p.z)
			z1 = maxf(z1, p.z)
	if hull_pts.is_empty() or rx == 0.0:
		top = 0.38
		rx = 0.12
		z0 = 0.0
		z1 = 0.0
	var k := clampf(rx / 0.13, 0.6, 2.2)
	var holder := Node3D.new()
	holder.name = "Ring"
	holder.position = Vector3(0, top + CLEAR * k, (z0 + z1) * 0.5 - 0.01 * k)
	holder.rotation.x = TILT
	holder.scale = Vector3.ONE * k
	n.add_child(holder)
	var mi := MeshInstance3D.new()
	mi.name = "Halo"
	mi.mesh = _mesh()
	mi.material_override = K.material("moon_priestess_halo", SHADER, {"silver_col": Color("#d6ddeb"), "silver_dark_col": Color("#7f8bb0"),
			"silver_hi_col": Color("#ffffff"), "moon_col": Color("#e3ebff"), "sea_col": Color("#b4c4ee"), "night_col": Color("#46558c")})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(mi)
	return n


# A ring round the upright: radius rr, tube radius r.
static func _torus(b, rr: float, r: float, segs: int, sides: int, y := 0.0) -> void:
	var rows := []
	for i in sides + 1:
		var a := TAU * i / sides
		var row := []
		for j in segs:
			var ph := TAU * j / segs
			row.append(Vector3(cos(ph), 0.0, sin(ph)) * (rr + cos(a) * r) + Vector3(0, y + sin(a) * r, 0))
		rows.append(row)
	b.group()
	b.grid(rows, func(p: Vector3) -> Vector3: return p - (Vector3(p.x, 0.0, p.z).normalized() * rr + Vector3(0, y, 0)), true)


# A medallion of radius r at c, facing n: its rim a rounded silver ring, its two faces domed (the back plain silver).
static func _medal(b, c: Vector3, n: Vector3, up: Vector3, r: float, lit: float) -> void:
	var ax := up.cross(n).normalized()
	var ay := n.cross(ax).normalized()
	var at := func(a: float, rad: float, h: float) -> Vector3:
		return c + (ax * cos(a) + ay * sin(a)) * rad + n * h
	var segs := 15
	b.group()
	b.paint(Color(1, 1, 1), P_SILVER)
	var rim := []
	for e in [[0.86, 0.10], [0.93, 0.19], [1.04, 0.17], [1.1, 0.0], [1.04, -0.17], [0.9, -0.2]]:
		var ring := []
		for j in segs:
			ring.append(at.call(TAU * j / segs, r * float(e[0]), r * float(e[1])))
		rim.append(ring)
	b.tube(rim, false)
	for side: float in [1.0, -1.0]:
		b.group()
		b.paint(Color(0.5 + 0.5 * lit, 0, 0) if side > 0.0 else Color(1, 1, 1), P_MOON)
		var base: int = b.v.size()
		var prof := [[0.9, 0.09], [0.66, 0.2], [0.36, 0.27], [0.0, 0.3]]
		for e in prof:
			for j in segs:
				var a := TAU * j / segs
				b.add(at.call(a, r * float(e[0]), side * r * float(e[1])), Vector2(cos(a) * side, sin(a)) * float(e[0]))
		for i in prof.size() - 1:
			for j in segs:
				var j2 := (j + 1) % segs
				b.tri(base + i * segs + j, base + i * segs + j2, base + (i + 1) * segs + j2, n * side)
				b.tri(base + i * segs + j, base + (i + 1) * segs + j2, base + (i + 1) * segs + j, n * side)


# The great crescent: its middle at c, horns up and leaning a little, r its outer radius: a thick silver body with a moonstone
# inlay down its face and its back.
static func _crescent(b, c: Vector3, n: Vector3, r: float) -> void:
	var ax := Vector3.UP.cross(n).normalized()
	var ay := n.cross(ax).normalized()
	var m := 26
	var lean := 0.0
	for layer in 3:
		b.group()
		b.paint(Color(1, 1, 1), P_SILVER if layer == 0 else P_GLOW)
		var rings := []
		var sgn := 1.0 if layer == 1 else -1.0
		for i in m + 1:
			var t := -1.0 + 2.0 * i / m
			var a := -PI * 0.5 + lean + t * 2.5
			var od := ax * cos(a) + ay * sin(a)
			var w := r * (0.205 * pow(maxf(1.0 - t * t, 0.0), 0.72) + 0.006)
			var mid := c + od * (r - w)
			var ring := []
			if layer == 0:
				for j in 10:
					var ph := TAU * j / 10.0
					ring.append(mid + od * cos(ph) * w + n * sin(ph) * (0.0035 + w * 0.42))
			else:
				# (a slim lens lying proud of the silver, stopping short of the horns)
				var w2 := w * 0.56 * smoothstep(0.0, 0.25, 1.0 - absf(t))
				var h := (0.0035 + w * 0.42) * 0.8
				for j in 6:
					var ph := TAU * j / 6.0
					ring.append(mid + od * cos(ph) * w2 + n * sgn * (h + (0.0032 if sin(ph) * sgn > 0.01 else 0.0) * smoothstep(0.0, 0.25, 1.0 - absf(t)) + 0.0004))
			rings.append(ring)
		b.tube(rings, true)


# A small four-pointed star standing on the ring, its long points up and down.
static func _star(b, c: Vector3, n: Vector3, r: float) -> void:
	var ax := Vector3.UP.cross(n).normalized()
	b.group()
	b.paint(Color(1, 1, 1), P_SILVER)
	var pts := []
	for k in 8:
		var a := TAU * k / 8.0
		var rad := r * (0.26 if k % 2 == 1 else (1.0 if k % 4 == 2 else 0.62))
		pts.append(c + (ax * cos(a) + Vector3.UP * sin(a)) * rad)
	for s: float in [1.0, -1.0]:
		var peak := c + n * r * 0.26 * s
		for k in 8:
			b.group()
			var q0: Vector3 = pts[k]
			var q1: Vector3 = pts[(k + 1) % 8]
			b.tri(b.add(q0), b.add(q1), b.add(peak), n * s + ((q0 + q1) * 0.5 - c))


static func _mesh() -> ArrayMesh:
	if _cache.has("mesh"):
		return _cache["mesh"]
	var b := K.Bag.new()
	b.use(["head"])
	b.paint(Color(1, 1, 1), P_SILVER)
	_torus(b, R, 0.0062, 48, 6)
	_torus(b, R - 0.019, 0.003, 40, 4)
	for e: Array in PHASES:
		var az: float = e[0]
		var n := Vector3(sin(az), 0.0, cos(az))
		var r: float = e[1]
		if e[2] == 0.0:
			_crescent(b, n * (R + 0.004) + Vector3.UP * (r * 0.62), n, r)
		else:
			_medal(b, n * R + Vector3.UP * r * 0.25, n, Vector3.UP, r, e[2])
	# little stars between them, and one held in the crescent's arms
	for az: float in [0.47, 1.2, 1.97, 2.75, -0.47, -1.2, -1.97, -2.75]:
		var n := Vector3(sin(az), 0.0, cos(az))
		_star(b, n * R + Vector3.UP * 0.004, n, 0.0165)
	_star(b, Vector3(0, 0.084 * 0.86, R + 0.004), Vector3(0, 0, 1), 0.03)
	_cache["mesh"] = b.commit_rigid()
	return _cache["mesh"]


const SHADER := """
shader_type spatial;
render_mode diffuse_burley, cull_disabled;
uniform vec3 silver_col; uniform vec3 silver_dark_col; uniform vec3 silver_hi_col;
uniform vec3 moon_col; uniform vec3 sea_col; uniform vec3 night_col;
varying float part;
varying vec4 vc;

void vertex() {
	part = CUSTOM0.w;
	vc = COLOR;
}

float hh(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hh(i), hh(i + vec2(1, 0)), f.x), mix(hh(i + vec2(0, 1)), hh(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	// (a thin blade seen edge-on can arrive with no normal at all: normalized, that is NaN, and one NaN pixel blooms white)
	NORMAL = dot(NORMAL, NORMAL) > 1e-12 ? normalize(NORMAL) : vec3(0.0, 0.0, 1.0);
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float ry = reflect(-wv, wn).y;
	// polished silver: its reflections painted (a bright sky over a dusk-blue ground), so it never goes the flat grey-brown
	// a real mirror here would
	vec3 c = mix(silver_dark_col, silver_col, smoothstep(-0.75, 0.05, ry));
	c = mix(c, silver_hi_col, smoothstep(0.0, 0.65, ry) * 0.75);
	vec3 emit = silver_col * 0.2;
	float rough = 0.24;
	float metal = 0.3;
	float breath = 0.93 + 0.07 * sin(TIME * 0.57);
	if (part > 0.5) {
		float lit = 1.0;
		float seas = smoothstep(0.42, 0.72, vn(UV * 2.3 + 4.0) * 0.65 + vn(UV * 5.1 + 9.0) * 0.35);
		if (part < 1.5) {
			// lit as far as its phase: the terminator is half an ellipse whose width goes with the share lit
			float ph = vc.r * 2.0 - 1.0;
			float x = UV.x * (ph < 0.0 ? -1.0 : 1.0);
			float edge = cos(abs(ph) * 3.14159) * sqrt(max(1.0 - UV.y * UV.y, 0.0));
			float fw = max(fwidth(UV.x), 0.02);
			lit = abs(ph) > 0.99 ? 1.0 : smoothstep(edge - fw, edge + fw, x);
		} else {
			seas *= 0.0;
		}
		vec3 m = mix(moon_col, sea_col, seas * 0.75);
		c = mix(night_col, m, lit);
		emit = mix(night_col * 0.35, m * 0.62 * breath, lit);
		rough = 0.35;
		metal = 0.0;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = 0.5;
	METALLIC = metal;
	EMISSION = pow(clamp(emit, 0.0, 1.0), vec3(2.2));
}
"""
