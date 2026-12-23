# Glazed doughnut: a fat golden dough ring with the pale belt a fried one has round its middle, thick pink icing that
# runs down in rounded drips inside and out, and rainbow sprinkles pressed into it at every angle. It turns very slowly.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "angel"
const CROWN := "halo_doughnut"
const CROWN_LABEL := "Glazed doughnut"

const R := 0.152               # the ring's radius
const T := 0.058               # the dough's thickness (radius of its section)
const SQ := 0.84               # a little flatter than round
const SPRINKLES := 84
const COLS := ["#ffd23e", "#39b6ff", "#ffffff", "#5fd35a", "#ff5a3c", "#8a5cff"]

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var h := C.halo("DoughnutHalo", hull, 0.112, -0.24)
	C.put(h[1], "Dough", _mesh("dough"), C.mat("doughnut", DOUGH, {"crust": "#b8692a", "deep": "#7d3f16", "belt": "#edc585"}))
	C.put(h[1], "Icing", _mesh("icing"), C.mat("doughnut_icing", ICING, {"pink": "#ff7fb8", "deep": "#e0508f", "light": "#ffc4de"}))
	return h[0]


static func _mesh(what: String) -> ArrayMesh:
	if not _cache.has(what):
		var b = C.bag()
		if what == "dough":
			# (only a little of it goes under the icing: nobody sees the rest)
			C.torus(b, R, T, 48, 12, Color.WHITE, 0.0, SQ)
		else:
			_icing(b)
			_sprinkles(b)
		_cache[what] = b.commit_rigid()
	return _cache[what]


# How far down the side the icing runs at `ph` (radians below the level of the ring's middle): a wavy hem with drips.
static func _hem(ph: float, outer: bool) -> float:
	var s := 11.0 if outer else 7.0
	var x := ph / TAU * s
	var i := floorf(x)
	var f := x - i - 0.5
	var seed := i + (0.0 if outer else 40.0)
	var long := lerpf(0.16, 0.86, K.hash1(seed * 3.7 + 1.0)) if outer else lerpf(0.1, 0.5, K.hash1(seed * 3.7 + 1.0))
	var w := lerpf(0.2, 0.3, K.hash1(seed * 5.1 + 2.0))
	var c := (K.hash1(seed * 7.3 + 3.0) - 0.5) * 0.22
	var d := clampf(1.0 - pow(absf(f - c) / w, 2.0), 0.0, 1.0)
	return -0.12 + 0.05 * sin(ph * 5.0 + 1.0) + long * d * d * (3.0 - 2.0 * d)


static func _at(ph: float, a: float, out: float) -> Vector3:
	return C.radial(ph) * (R + cos(a) * (T + out)) + Vector3(0, sin(a) * (T * SQ + out), 0)


static func _icing(b) -> void:
	var segs := 112
	# stations across it, from the inner hem over the top to the outer one: close together where the edge rounds over
	var st := [0.0, 0.012, 0.04, 0.09, 0.2, 0.36, 0.62, 0.8, 0.91, 0.96, 0.988, 1.0]
	var rows := []
	var uvs := []
	for s: float in st:
		var row := []
		var uvr := []
		for j in segs + 1:
			var ph := TAU * (j % segs) / segs
			var ho := _hem(ph, true)
			var hi := _hem(ph, false)
			var a := lerpf(PI + hi, -ho, s)
			var e := minf(s, 1.0 - s)
			var thick := 0.0085 * sqrt(clampf(e / 0.05, 0.0, 1.0)) - 0.0012
			# a drip carries a bead at its end
			var run := ho if s > 0.5 else hi
			thick += 0.0045 * smoothstep(0.1, 0.6, run) * smoothstep(0.0, 0.03, e) * smoothstep(0.2, 0.07, e)
			thick += 0.0016 * sin(ph * 9.0 + s * 7.0) * smoothstep(0.1, 0.3, e)
			row.append(_at(ph, a, thick))
			uvr.append(Vector2(float(j) / segs, s))
		rows.append(row)
		uvs.append(uvr)
	b.group()
	b.paint(Color.WHITE, 0.0)
	b.grid(rows, func(p: Vector3) -> Vector3:
		var ph := atan2(p.z, p.x)
		return p - C.radial(ph) * R, false, uvs)


static func _sprinkles(b) -> void:
	for i in SPRINKLES:
		# spread by the golden angle, nudged; none too near the hem
		var ph := fposmod(i * 2.39996 + 0.5 * K.hash1(i * 1.7), TAU)
		var a := lerpf(0.28, PI - 0.42, fposmod(i * 0.754877 + 0.13 * K.hash1(i * 2.9), 1.0))
		var c := _at(ph, a, 0.0092)
		var n := (C.radial(ph) * cos(a) + Vector3(0, sin(a), 0)).normalized()
		var t := C.around(ph)
		var w := n.cross(t)
		var spin := K.hash1(i * 4.3 + 5.0) * PI
		var d := (t * cos(spin) + w * sin(spin) + n * (K.hash1(i * 6.1) - 0.5) * 0.35).normalized()
		var l := lerpf(0.0085, 0.0125, K.hash1(i * 8.9))
		b.group()
		b.paint(Color(COLS[i % COLS.size()]), 1.0)
		b.round_tube([c - d * l, c - d * l * 0.72, c + d * l * 0.72, c + d * l], n, 5, func(t2: float) -> float:
			return 0.0032 if t2 > 0.1 and t2 < 0.9 else 0.0017)


const TURN := """
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	spin(VERTEX, NORMAL, TIME * 0.12);
}
"""

const DOUGH := """
uniform vec3 crust; uniform vec3 deep; uniform vec3 belt;
""" + TURN + """
void fragment() {
	float up = rp.y / 0.0487;
	float n = n3(rp * 60.0) * 0.6 + n3(rp * 170.0) * 0.4;
	float side = smoothstep(0.42, 0.06, abs(up + 0.12 + (n - 0.5) * 0.3));
	vec3 c = mix(crust, deep, smoothstep(-0.35, -1.0, up) * 0.65 + 0.35 * smoothstep(0.55, 0.9, n));
	c = mix(c, belt, side * 0.85);
	c *= 0.9 + 0.2 * n3(rp * 320.0);
	NORMAL = relief(VERTEX, NORMAL, (n * 0.0016 + n3(rp * 420.0) * 0.0004));
	ALBEDO = lin(c);
	ROUGHNESS = 0.62;
	SPECULAR = 0.35;
	EMISSION = lin(c) * 0.06;
}
"""

const ICING := """
uniform vec3 pink; uniform vec3 deep; uniform vec3 light;
""" + TURN + """
void fragment() {
	vec3 c = pink;
	if (pt > 0.5) {
		c = vc;
		ROUGHNESS = 0.42;
		SPECULAR = 0.4;
		EMISSION = lin(c) * 0.1;
	} else {
		float e = min(UV.y, 1.0 - UV.y);
		c = mix(deep, pink, smoothstep(0.0, 0.07, e));
		float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		c = mix(c, light, 0.45 * f * f + 0.18 * n3(rp * 26.0));
		// the sky lying in the glaze
		vec3 rr = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		c = mix(c, vec3(1.0, 0.96, 0.98), 0.5 * smoothstep(0.86, 0.95, rr.y));
		NORMAL = relief(VERTEX, NORMAL, n3(rp * 34.0) * 0.0011);
		ROUGHNESS = 0.16;
		SPECULAR = 0.6;
		EMISSION = lin(c) * 0.1;
	}
	ALBEDO = lin(c);
}
"""
