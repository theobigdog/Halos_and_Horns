# Gilded kudu: tall horns in two open turns like a corkscrew, a keel running up the outside of the curl, dark ridged brown
# at the root clearing to polished ivory at the tip, with five engraved gold cuffs.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "demon"
const CROWN := "horns_kudu"
const CROWN_LABEL := "Gilded kudu"

const CUFFS := [[0.045, 0.115], [0.215, 0.255], [0.375, 0.43], [0.565, 0.6], [0.735, 0.775]]

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	return C.pair("KuduHorns", hull, Vector3(0.52, 0.84, 0.08), 0.018, _horn,
			C.mat("kudu", SHADER, {"dark": "#2c1a12", "mid": "#7b5030", "ivory": "#f1e4c6"}))


static func _r(t: float) -> float:
	return 0.0275 * pow(1.0 - t, 0.72) + 0.0008


# the keel: a blunt ridge up one side, and a lesser one across from it
static func _keel(_t: float, a: float) -> float:
	return 1.0 + 0.24 * pow(maxf(cos(a - 0.9), 0.0), 6.0) + 0.08 * pow(maxf(cos(a - 3.6), 0.0), 4.0)


static func _horn(side: float) -> ArrayMesh:
	if _cache.has(side):
		return _cache[side]
	var b = C.bag()
	var pts := []
	for i in 21:
		var t := i / 20.0
		var a := -0.5 + t * TAU * 1.75
		var w := 0.041 * smoothstep(0.0, 0.2, t) * (1.0 - 0.5 * t)
		pts.append(Vector3((0.088 * t + cos(a) * w) * side, 0.315 * t, sin(a) * w - 0.035 * t))
	var path: Array = C.stem(b, pts, 60, 12, _r, Color.WHITE, 0.0, _keel)
	for c: Array in CUFFS:
		C.cuff(b, path, c[0], c[1], 0.0026, 12, _r, Color.WHITE, 1.0, _keel)
	_cache[side] = b.commit_rigid()
	return _cache[side]


const SHADER := """
uniform vec3 dark; uniform vec3 mid; uniform vec3 ivory;
void fragment() {
	float t = UV2.x;
	vec2 cs = vec2(cos(UV.x * TAU), sin(UV.x * TAU));
	vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
	if (pt > 0.5) {
		// the cuffs: a beaded rim each side, a chased zigzag between
		float v = UV.y;
		float bead = smoothstep(0.45, 0.1, length(vec2(fract(UV.x * 22.0) - 0.5, (min(v, 1.0 - v) - 0.27) * 7.0)));
		float zig = smoothstep(0.09, 0.03, abs(abs(fract(UV.x * 11.0) - 0.5) - 0.25 - (v - 0.5) * 0.9)) * step(0.36, v) * step(v, 0.64);
		NORMAL = relief(VERTEX, NORMAL, bead * 0.0011 - zig * 0.0007);
		rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		vec3 g = gilt(rr) * (1.0 - 0.45 * zig);
		ALBEDO = lin(g);
		METALLIC = 0.35;
		ROUGHNESS = 0.3;
		EMISSION = lin(g) * 0.12;
	} else {
		float fibre = n3(vec3(cs * 5.0, t * 9.0)) * 0.6 + n3(vec3(cs * 14.0, t * 14.0)) * 0.4;
		float wob = n3(vec3(cs * 1.6, t * 20.0));
		float ph = t * 210.0 + wob * 3.0;
		float ridge = pow(0.5 + 0.5 * sin(ph), 1.6);
		float rough = smoothstep(0.72, 0.1, t);
		float turn = t + (fibre - 0.5) * 0.16;
		vec3 c = mix(dark, mid, smoothstep(0.12, 0.55, turn));
		c = mix(c, ivory, smoothstep(0.5, 0.86, turn));
		// the furrows hold the dark, the keel is rubbed pale
		c = mix(c, dark, (1.0 - ridge) * 0.55 * rough);
		float keel = pow(max(cos(UV.x * TAU - 0.9), 0.0), 10.0);
		c = mix(c, mix(mid, ivory, 0.35 + 0.65 * t), keel * 0.5);
		c *= 0.82 + 0.36 * fibre;
		NORMAL = relief(VERTEX, NORMAL, ridge * 0.0016 * rough + fibre * 0.0012);
		float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
		c += f * 0.1;
		ALBEDO = lin(c);
		ROUGHNESS = mix(0.5, 0.26, smoothstep(0.3, 0.9, t));
		SPECULAR = 0.5;
		EMISSION = lin(c) * 0.05;
	}
}
"""
