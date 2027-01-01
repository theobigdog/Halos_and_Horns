# "Brass Sirens", the Siren's crown (siren.gd): her horns ARE horns. Two brass loudspeakers grown like sea shells: each winds once
# and a half round itself out of her hair, ribbed as a whelk is, the grooves gone green, then rises and opens into a fluted
# bell of eight petals, turned forward and out. Inside the bell: dark blue enamel, and rings of light going out through it (the
# sound), off the clock. A ring of pearls where each comes out of her hair.
# Head-bone space; a horn is built with its root at the origin for her left side, mirrored for the right (crown_kit.gd).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const CK = preload("res://scripts/tall/crowns/crown_kit.gd")

const CROWN := "horns_siren"
const CROWN_LABEL := "Brass Sirens"
const ROLE := "demon"

const P_BRASS := 0.0      # UV.x round, UV2.x along (its length over GROWTH: one rib each)
const P_BELL := 1.0       # the bell's outside (UV.y 0 its neck .. 1 its rim)
const P_INSIDE := 2.0     # ...and its inside
const P_RIM := 3.0
const P_PEARL := 4.0

const TURNS := 1.25
const AXIS := Vector3(0.8, 0.1, 0.6)     # what it winds round (from her left side, turned to the front so the coil is seen)
const C := Vector3(0.012, 0.042, 0.0)     # the coil's middle
const FACE := Vector3(0.42, 0.26, 0.87)  # where the bell looks
const PETALS := 8.0

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var mat := CK.mat("siren_horns", SHADER, {"brass": "#d9a441", "brass_dark": "#6e4216", "brass_hi": "#fff0b8", "patina": "#3f9a8c", "enamel": "#101a55",
			"enamel_hi": "#3c5be0", "sound": "#6fe0ff", "pearl": "#f6eff2"}, "diffuse_burley, cull_disabled")
	return CK.pair("SirenHorns", hull, Vector3(0.56, 0.8, 0.02), 0.012, mesh, mat)


static func mesh(side: float) -> ArrayMesh:
	var key := "horn%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var b = CK.bag()
	# the way it goes: round its axis from the bottom, forward and up, widening; then up out of the coil, over, into the bell
	var n := AXIS.normalized()
	var up := (Vector3.UP - n * n.y).normalized()
	var fw := n.cross(up).normalized()
	if fw.z < 0.0:
		fw = -fw
	var pts := []
	var rads := []
	var steps := 46
	for i in steps + 1:
		var f := float(i) / steps
		var ph := TAU * TURNS * f
		var rho := lerpf(0.013, 0.061, pow(f, 0.95))
		pts.append(C + up * -cos(ph) * rho + fw * sin(ph) * rho + n * lerpf(0.014, 0.0, f))
		rads.append(lerpf(0.0065, 0.0225, pow(f, 0.9)))
	var end: Vector3 = pts[-1]
	var face := FACE.normalized()
	var neck := [end, end + up * 0.022 + Vector3(0.006, 0, -0.004), end + up * 0.042 + Vector3(0.016, 0, -0.002), end + up * 0.056 + Vector3(0.028, 0.0, 0.012), end + up * 0.06 + Vector3(0.028, 0, 0.012) + face * 0.02]
	var bend: Array = K.spline([pts[-4], pts[-1]] + neck.slice(1), 26)
	var from := 0
	while (bend[from] as Vector3).distance_to(pts[-4]) < (end - (pts[-4] as Vector3)).length() * 1.02:
		from += 1
	for i in range(from, bend.size()):
		pts.append(bend[i])
		rads.append(0.0225 - 0.004 * float(i - from) / maxi(bend.size() - 1 - from, 1))
	for p in pts.size():
		pts[p] = (pts[p] as Vector3) * Vector3(side, 1, 1)
	# ribs by length, closer where it is young, each a soft ridge
	var acc := [0.0]
	for i in range(1, pts.size()):
		acc.append(float(acc[i - 1]) + (pts[i] as Vector3).distance_to(pts[i - 1]) / (rads[i] * 0.95))
	var fine := []
	var frad := []
	var ful := []
	var total: float = acc[-1]
	var cnt := int(total * 3.0)
	var k := 0
	for i in cnt + 1:
		var want := total * i / cnt
		while k < pts.size() - 2 and float(acc[k + 1]) < want:
			k += 1
		var f := clampf((want - float(acc[k])) / maxf(float(acc[k + 1]) - float(acc[k]), 1e-6), 0.0, 1.0)
		fine.append((pts[k] as Vector3).lerp(pts[k + 1], f))
		frad.append(lerpf(rads[k], rads[k + 1], f))
		ful.append(want)
	# (smoothed: the two curves' join)
	for pass_n in 3:
		var src := fine.duplicate()
		for i in range(1, fine.size() - 1):
			fine[i] = ((src[i - 1] as Vector3) + (src[i] as Vector3) * 2.0 + (src[i + 1] as Vector3)) * 0.25
	var fr: Array = K.frames(fine, n * Vector3(side, 1, 1))
	var rings := []
	var uv2s := []
	for i in fine.size():
		var rib := 0.5 - 0.5 * cos(TAU * float(ful[i]))
		var fade := smoothstep(0.0, 2.0, total - float(ful[i]))
		var ring := []
		for j in 11:
			var a := TAU * j / 11.0
			ring.append((fine[i] as Vector3) + ((fr[i][0] as Vector3) * cos(a) + (fr[i][1] as Vector3) * sin(a)) * float(frad[i]) * (1.0 + 0.13 * (rib - 0.4) * fade))
		rings.append(ring)
		uv2s.append(Vector2(ful[i], 0.0))
	b.group()
	b.paint(Color(1, 1, 1), P_BRASS)
	b.tube(rings, true, uv2s, true)
	_bell(b, fine[-1], ((fine[-1] as Vector3) - (fine[-3] as Vector3)).normalized(), frad[-1], side)
	# a ring of pearls round the foot of the coil
	var root_r := 0.036
	for i in 9:
		var a := TAU * i / 9.0
		b.group()
		b.paint(Color(1, 1, 1), P_PEARL)
		b.blob(Vector3((cos(a) * root_r * 0.72 + 0.004) * side, 0.0035 - 0.012 * cos(a), sin(a) * root_r * 1.1), 4, 6, func(d: Vector3) -> Vector3: return d * 0.0078)
	_cache[key] = b.commit_rigid()
	return _cache[key]


# The bell from the neck's end c along `dir`: a long throat opening fast at its lip into eight petals, fluted between them.
static func _bell(b, c: Vector3, dir: Vector3, r0: float, _side: float) -> void:
	var x := dir.cross(Vector3.UP).normalized()
	var y := x.cross(dir).normalized()
	var at := func(t: float, a: float, d: float) -> Vector3:
		var r := r0 + 0.006 * t + 0.049 * pow(t, 2.6)
		var flute := cos(a * PETALS)
		var petal := pow(absf(cos(a * PETALS * 0.5)), 0.6)
		var rr := r * (1.0 + 0.035 * flute * smoothstep(0.15, 0.7, t)) + 0.0085 * (petal - 0.5) * smoothstep(0.7, 1.0, t)
		var z := 0.068 * (t - 0.12 * pow(t, 5.0)) + 0.004 * flute * smoothstep(0.5, 1.0, t)
		return c + (x * cos(a) + y * sin(a)) * (rr + d) + dir * (z - 0.001 - absf(d) * 0.3)
	var n := 32
	for inside: bool in [false, true]:
		var rows := []
		var uvs := []
		for i in 8:
			var t := i / 7.0
			if inside:
				t = lerpf(0.06, 1.0, t)
			var row := []
			var ur := []
			for j in n + 1:
				var a := TAU * (j % n) / n
				row.append(at.call(t, a, -0.0022 if inside else 0.0))
				ur.append(Vector2(float(j) / n, t))
			rows.append(row)
			uvs.append(ur)
		b.group()
		b.paint(Color(1, 1, 1), P_INSIDE if inside else P_BELL)
		var s := -1.0 if inside else 1.0
		b.grid(rows, func(p: Vector3) -> Vector3:
			var q := p - c
			return (q - dir * q.dot(dir)) * s + dir * (0.5 if inside else -0.5) * 0.02, false, uvs)
	# the rolled rim
	var lip := []
	for j in n + 1:
		lip.append(at.call(1.0, TAU * (j % n) / n, -0.0008))
	var ring := []
	var uv := []
	for i in 5:
		var ph := TAU * i / 4.0
		var row := []
		var ur := []
		for j in n + 1:
			var a := TAU * (j % n) / n
			row.append((lip[j] as Vector3) + ((x * cos(a) + y * sin(a)) * cos(ph) + dir * sin(ph)) * 0.0027)
			ur.append(Vector2(float(j) / n, i / 4.0))
		ring.append(row)
		uv.append(ur)
	b.group()
	b.paint(Color(1, 1, 1), P_RIM)
	b.grid(ring, func(p: Vector3) -> Vector3:
		var best: Vector3 = lip[0]
		for q: Vector3 in lip:
			if q.distance_squared_to(p) < best.distance_squared_to(p):
				best = q
		return p - best, false, uv)
	# the throat's end: a dark cap with a small bright heart
	b.group()
	b.paint(Color(0, 1, 1), P_INSIDE)
	b.blob(c + dir * 0.006, 5, 12, func(d: Vector3) -> Vector3: return d * r0 * 0.92)


const SHADER := """
uniform vec3 brass; uniform vec3 brass_dark; uniform vec3 brass_hi; uniform vec3 patina; uniform vec3 enamel; uniform vec3 enamel_hi;
uniform vec3 sound; uniform vec3 pearl;
void fragment() {
	vec3 refl = mirror(INV_VIEW_MATRIX, VIEW, normalize(NORMAL));
	float ndv = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 3.0);
	vec3 c;
	vec3 em = vec3(0.0);
	ROUGHNESS = 0.26; SPECULAR = 0.6; METALLIC = 0.35;
	if (pt > 1.5 && pt < 2.5) {
		// the bell's inside: enamel, deeper down the throat, a fine brass line down each fold; the sound going out through it
		float t = UV.y;
		if (vc.r < 0.5) {
			c = enamel * 0.4;
			em = lin(sound) * 0.25;
		} else {
			c = mix(enamel * 0.35, enamel, smoothstep(0.1, 0.7, t));
			c = mix(c, enamel_hi, 0.55 * smoothstep(0.0, 0.8, refl.y) * smoothstep(0.3, 0.9, t));
			float lineq = abs(fract(UV.x * 8.0 + 0.5) - 0.5);
			c = mix(c, brass, (1.0 - smoothstep(0.02, 0.05 + fwidth(UV.x) * 8.0, lineq)) * smoothstep(0.45, 0.6, t) * 0.9);
			float w = 0.0;
			for (int i = 0; i < 3; i++) {
				float a = fract(TIME * 0.42 + float(i) / 3.0);
				float d = t - mix(0.1, 1.05, a);
				w += exp(-d * d * 420.0) * sin(3.1416 * a);
			}
			c = mix(c, sound, 0.55 * w);
			em = lin(sound) * (0.75 * w + 0.16 * smoothstep(0.5, 0.05, t));
		}
		ROUGHNESS = 0.3; METALLIC = 0.0;
	} else if (pt > 3.5) {
		c = mix(pearl * vec3(0.66, 0.68, 0.8), pearl, smoothstep(-0.7, 0.35, refl.y));
		c = mix(c, vec3(0.7, 0.94, 0.98), 0.4 * fres);
		em = lin(c) * 0.1;
		ROUGHNESS = 0.16; METALLIC = 0.0;
	} else {
		c = metal(brass_dark, brass, brass_hi, refl);
		float green = 0.0;
		float n = n3(rp * 130.0) * 0.6 + n3(rp * 290.0) * 0.4;
		if (pt < 0.5) {
			// down in the grooves between the ribs: dark, and gone green in places
			float g = abs(fract(UV2.x + 0.5) - 0.5) * 2.0;          // (0 in the groove .. 1 on the ridge)
			c = mix(c, brass_dark * 0.7, 0.65 * (1.0 - smoothstep(0.0, 0.4, g)));
			green = (1.0 - smoothstep(0.1, 0.6, g)) * smoothstep(0.42, 0.62, n);
		} else if (pt < 1.5) {
			float fold = 0.5 - 0.5 * cos(UV.x * 6.2832 * 8.0);
			c = mix(c, brass_dark * 0.8, 0.5 * smoothstep(0.55, 1.0, fold) * smoothstep(0.2, 0.7, UV.y));
			green = smoothstep(0.6, 1.0, fold) * smoothstep(0.45, 0.65, n) * 0.8;
			if (!FRONT_FACING) { c = enamel; }
		}
		c = mix(c, patina * (0.75 + 0.4 * n), green * 0.75);
		ROUGHNESS = mix(0.26, 0.7, green);
		METALLIC = mix(0.35, 0.0, green);
		em = lin(c) * 0.05;
	}
	ALBEDO = lin(c);
	EMISSION = em;
}
"""
