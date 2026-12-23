# Bone hands: two skeleton arms coming up out of the head, both forearm bones, the little wrist bones, every finger joint,
# the fingers half curled and reaching. They clutch very slowly. The left one still wears a gold ring with a red stone.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "demon"
const CROWN := "horns_hands"
const CROWN_LABEL := "Bone hands"

const WRIST := Vector3(0.034, 0.1, -0.004)
# index to little finger: [where it leaves the wrist, its knuckle, sideways lean, curl, the three joints' lengths]
const FINGERS := [
	[Vector3(-0.012, 0.02, 0.002), Vector3(-0.026, 0.066, 0.006), -0.34, 0.12, [0.039, 0.026, 0.02]],
	[Vector3(-0.004, 0.023, 0.003), Vector3(-0.008, 0.073, 0.01), -0.08, 0.02, [0.044, 0.03, 0.021]],
	[Vector3(0.005, 0.022, 0.003), Vector3(0.01, 0.069, 0.008), 0.18, 0.16, [0.041, 0.028, 0.021]],
	[Vector3(0.012, 0.018, 0.001), Vector3(0.027, 0.059, 0.001), 0.46, 0.3, [0.031, 0.021, 0.018]],
]

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	return C.pair("HandHorns", hull, Vector3(0.5, 0.86, 0.06), 0.022, _hand,
			C.mat("hands", SHADER, {"bone": "#e4d6b4", "old": "#8a6b41", "pit": "#3a2a1a"}))


# One bone: a slim shaft with a knob at either end (`tip`: the far end comes to a point instead).
static func _bone(b, p: Vector3, q: Vector3, shaft: float, knob: float, finger: float, tip := false, bow := Vector3.ZERO) -> void:
	var st := [[0.0, 0.45], [0.05, 0.95], [0.12, 1.0], [0.24, 0.2], [0.5, 0.0], [0.77, 0.15], [0.88, 0.9], [0.95, 0.95], [1.0, 0.45]]
	if tip:
		st = [[0.0, 0.45], [0.07, 0.95], [0.15, 1.0], [0.32, 0.1], [0.62, -0.25], [0.86, -0.55], [1.0, -0.9]]
	var path := []
	var rad := []
	for s: Array in st:
		path.append(p.lerp(q, s[0]) + bow * sin(PI * float(s[0])))
		rad.append(shaft + (knob - shaft) * float(s[1]) if float(s[1]) >= 0.0 else shaft * (1.0 + float(s[1])))
	b.group()
	b.paint(Color(finger, 0, 0), 0.0)
	b.round_tube(path, Vector3(0, 0, 1), 6, func(t: float) -> float: return rad[roundi(t * (rad.size() - 1))])


static func _hand(side: float) -> ArrayMesh:
	if _cache.has(side):
		return _cache[side]
	var b = C.bag()
	var m := func(p: Vector3) -> Vector3: return Vector3(p.x * side, p.y, p.z)
	# the forearm: two bones, bowed apart
	_bone(b, m.call(Vector3(-0.007, -0.03, 0.002)), m.call(WRIST + Vector3(-0.0075, 0.0078, 0.001)), 0.0066, 0.0122, 0.0, false, m.call(Vector3(-0.0075, 0, 0.005)))
	_bone(b, m.call(Vector3(0.009, -0.03, -0.004)), m.call(WRIST + Vector3(0.0098, 0.0052, -0.001)), 0.0054, 0.0096, 0.0, false, m.call(Vector3(0.0085, 0, -0.004)))
	# the wrist: two rows of small bones
	for i in 7:
		var top := i > 2
		var x := (float(i - 3) - 1.5) * 0.0083 if top else (float(i) - 1.0) * 0.0095
		var c: Vector3 = m.call(WRIST + Vector3(x, 0.0205 if top else 0.0122, 0.0018 * sin(i * 2.3)))
		var g := 0.0064 + 0.0012 * K.hash1(i * 3.1)
		b.group()
		b.paint(Color(0, 0, 0), 0.0)
		b.blob(c, 4, 6, func(d: Vector3) -> Vector3: return d * Vector3(g, g * 0.88, g * 1.05))
	for f in FINGERS.size():
		var fi: Array = FINGERS[f]
		var ph := 0.25 * (f + 1)
		var at: Vector3 = WRIST + (fi[1] as Vector3)
		_bone(b, m.call(WRIST + (fi[0] as Vector3)), m.call(at), 0.0042, 0.0068, ph)
		var bend := float(fi[3])
		for j in 3:
			var len: float = fi[4][j]
			var d := Vector3(sin(float(fi[2])) * (1.0 - 0.25 * j), cos(float(fi[2])), 0.0).normalized()
			d = (d * cos(bend) + Vector3(0, 0, 1) * sin(bend)).normalized()
			var to := at + d * len
			_bone(b, m.call(at), m.call(to), 0.0036 - 0.0004 * j, 0.0062 - 0.0008 * j, ph, j == 2)
			if side > 0.0 and f == 2 and j == 0:
				_ring(b, at.lerp(to, 0.42), d, ph)
			at = to
			bend += 0.42 + 0.06 * f
	# the thumb, on the side nearer the middle of the head
	var t0 := WRIST + Vector3(-0.015, 0.012, 0.004)
	var t1 := WRIST + Vector3(-0.038, 0.038, 0.018)
	var t2 := t1 + Vector3(-0.014, 0.026, 0.012)
	_bone(b, m.call(t0), m.call(t1), 0.0045, 0.0072, 0.1)
	_bone(b, m.call(t1), m.call(t2), 0.0038, 0.0063, 0.1)
	_bone(b, m.call(t2), m.call(t2 + Vector3(-0.002, 0.021, 0.013)), 0.0033, 0.0055, 0.1, true)
	_cache[side] = b.commit_rigid()
	return _cache[side]


# A gold ring round the finger bone at c (d along the bone), a red stone standing on the front of it.
static func _ring(b, c: Vector3, d: Vector3, ph: float) -> void:
	var u := d.cross(Vector3(0, 0, 1)).normalized()
	var w := u.cross(d).normalized()
	var path := []
	for i in 15:
		var a := TAU * i / 14.0
		path.append(c + (u * cos(a) + w * sin(a)) * 0.0062)
	b.group()
	b.paint(Color(ph, 0, 0), 1.0)
	b.round_tube(path, d, 5, func(_t: float) -> float: return 0.0016, false)
	b.group()
	b.paint(Color(ph, 0, 0), 2.0)
	b.blob(c + w * 0.0092, 4, 6, func(e: Vector3) -> Vector3: return e * 0.0042)


const SHADER := """
uniform vec3 bone; uniform vec3 old; uniform vec3 pit;
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	// a slow clutch: each finger a little after the last
	float h = max(rp.y - 0.155, 0.0);
	float s = 0.5 + 0.5 * sin(TIME * 0.9 - vc.r * 2.6);
	VERTEX.z += h * h * 3.4 * s;
	VERTEX.y -= h * h * 1.5 * s;
}
void fragment() {
	vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
	if (pt > 1.5) {
		vec3 c = mix(vec3(0.42, 0.0, 0.04), vec3(1.0, 0.16, 0.16), smoothstep(-0.3, 0.8, rr.y));
		ALBEDO = lin(c);
		ROUGHNESS = 0.1;
		SPECULAR = 0.8;
		EMISSION = lin(c) * 0.3;
	} else if (pt > 0.5) {
		ALBEDO = lin(gilt(rr));
		METALLIC = 0.35;
		ROUGHNESS = 0.28;
		EMISSION = ALBEDO * 0.12;
	} else {
		float n = n3(rp * 150.0) * 0.55 + n3(rp * 390.0) * 0.45;
		float big = n3(rp * 55.0);
		// browned at the joints and toward the head, pitted all over
		float joint = smoothstep(0.3, 0.02, min(UV.y, 1.0 - UV.y));
		vec3 c = mix(bone, old, clamp(joint * 0.5 + smoothstep(0.06, -0.01, rp.y) * 0.6 + (big - 0.5) * 0.5, 0.0, 1.0));
		float hole = smoothstep(0.3, 0.16, n);
		c = mix(c, pit, hole * 0.7);
		float crack = smoothstep(0.035, 0.0, abs(n3(vec3(rp.x * 160.0, rp.y * 38.0, rp.z * 160.0)) - 0.5)) * smoothstep(0.45, 0.7, big);
		c = mix(c, pit, crack * 0.65);
		NORMAL = relief(VERTEX, NORMAL, n * 0.0007 - hole * 0.0006 - crack * 0.0005);
		float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
		ALBEDO = lin(c * (1.0 - 0.25 * f));
		ROUGHNESS = 0.6;
		SPECULAR = 0.35;
		EMISSION = lin(c) * 0.06;
	}
}
"""
