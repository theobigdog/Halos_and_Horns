# The Siren's jewels and gear (her character is scripts/tall/siren.gd): pearls on a string, the ribbed brass shell of her hip
# and collar, the chrome microphone in her left hand with its cord wound up her glove, and the song that leaves her mouth (rings
# of sound and a note or two, moved by their own shader).
# The builders put their shapes into a tall_kit.gd Bag; siren.gd's shader paints them by part (P_*). Model space at rest.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")

# Part ids (CUSTOM0.w), siren.gd's shader
const P_PEARL := 5.0
const P_BRASS := 6.0
const P_CHROME := 7.0     # COLOR.a 1 chrome, 0.5 black enamel, 0 the grille's cloth behind the ribs
const P_CORD := 8.0       # the cord and the satin piping


# A round cord along a path (joined up when its ends meet).
static func cord(b, path: Array, r: float, sides: int, taper := 0.0) -> void:
	var n := path.size()
	var closed: bool = (path[0] as Vector3).distance_to(path[-1]) < 1e-4
	var rings := []
	var up := Vector3.ZERO
	for i in n:
		var p: Vector3 = path[i]
		var a: Vector3 = path[i - 1] if i > 0 else (path[n - 2] if closed else p)
		var c: Vector3 = path[i + 1] if i < n - 1 else (path[1] if closed else p)
		var t := (c - a).normalized()
		if up == Vector3.ZERO:
			up = t.cross(Vector3.UP if absf(t.y) < 0.8 else Vector3.RIGHT).normalized()
		up = (up - t * up.dot(t)).normalized()
		var s := t.cross(up)
		var rr := r * (1.0 - taper * float(i) / (n - 1))
		var ring := []
		for j in sides:
			var ph := TAU * j / sides
			ring.append(p + (up * cos(ph) + s * sin(ph)) * rr)
		rings.append(ring)
	b.tube(rings, not closed)


# Pearls side by side along a path: each a small ball of `r`, r2 the last one's (they grade evenly from one to the other, and
# back again if `both`: largest in the middle).
static func pearls(b, pts: Array, r: float, r2 := -1.0, both := false, gap := 1.06, lat := 4, lon := 6) -> void:
	var path: Array = K.spline(pts, 160)
	var len := 0.0
	var at := [0.0]
	for i in range(1, path.size()):
		len += (path[i] as Vector3).distance_to(path[i - 1])
		at.append(len)
	var closed: bool = (path[0] as Vector3).distance_to(path[-1]) < 1e-3
	var mean := r if r2 < 0.0 else (r + r2) * 0.5
	var n := maxi(roundi(len / (2.0 * mean * gap)), 2)
	b.paint(Color(1, 1, 1), P_PEARL)
	# (each pearl's place: even steps of its own size)
	var sizes := []
	var sum := 0.0
	for i in n:
		var t := (i + 0.5) / n
		var k := 1.0 - absf(2.0 * t - 1.0) if both else 1.0 - t
		var s := r if r2 < 0.0 else lerpf(r2, r, k)
		sizes.append(s)
		sum += s * 2.0
	var x := 0.0
	var i0 := 0
	for i in n:
		var s: float = sizes[i]
		var mid := (x + s) / sum * len
		x += s * 2.0
		while i0 < path.size() - 2 and float(at[i0 + 1]) < mid:
			i0 += 1
		var f := (mid - float(at[i0])) / maxf(float(at[i0 + 1]) - float(at[i0]), 1e-6)
		var c := (path[i0] as Vector3).lerp(path[i0 + 1], f)
		# (plainer behind her)
		pearl(b, c, s, lat if c.z > -0.02 else 3, lon if c.z > -0.02 else 5)


static func pearl(b, c: Vector3, r: float, lat := 4, lon := 6) -> void:
	b.group()
	b.blob(c, lat, lon, func(d: Vector3) -> Vector3: return d * r)


# A drop hanging from p, `s` long.
static func drop(b, p: Vector3, s: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1), P_BRASS)
	b.blob(p, 3, 7, func(d: Vector3) -> Vector3: return d * s * 0.17)
	b.group()
	b.paint(Color(1, 1, 1), P_PEARL)
	b.blob(p - Vector3(0, s * 0.64, 0), 8, 10, func(d: Vector3) -> Vector3:
		var w := s * 0.3 * (1.0 - 0.45 * smoothstep(-0.1, 1.0, d.y))
		return Vector3(d.x * w, d.y * s * (0.52 if d.y > 0.0 else 0.34), d.z * w))


# A ribbed brass shell on a surface: c its hinge, n the way it faces, up the way it fans, r its reach.
static func shell(b, c: Vector3, n: Vector3, up: Vector3, r: float, ribs := 9) -> void:
	n = n.normalized()
	up = (up - n * n.dot(up)).normalized()
	var sd := up.cross(n).normalized()
	b.group()
	b.paint(Color(1, 1, 1), P_BRASS)
	var cols := ribs * 3
	var rows := []
	var uvs := []
	for i in 7:
		var t := i / 6.0
		var row := []
		var ur := []
		for j in cols + 1:
			var a := lerpf(-1.32, 1.32, float(j) / cols)
			var rib := absf(cos((a / 2.64 + 0.5) * PI * ribs + PI * 0.5))
			var l := r * (1.0 - 0.13 * a * a) * (0.95 + 0.05 * rib)
			var lift := r * (0.34 * sin(PI * clampf(t * 0.82 + 0.1, 0.0, 1.0)) * cos(a * 0.85) + 0.055 * rib * t) - r * 0.06 * smoothstep(0.85, 1.0, t)
			row.append(c + (up * cos(a) + sd * sin(a)) * t * l + n * lift)
			ur.append(Vector2(float(j) / cols * ribs, t))
		rows.append(row)
		uvs.append(ur)
	b.grid(rows, func(_p: Vector3) -> Vector3: return n, false, uvs)
	# (its hinge: two little ears and a pearl)
	for s: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1), P_BRASS)
		b.blob(c + sd * s * r * 0.2 - up * r * 0.02 + n * r * 0.07, 4, 7, func(d: Vector3) -> Vector3:
			return sd * d.x * r * 0.17 + up * d.y * r * 0.09 + n * d.z * r * 0.08)
	b.paint(Color(1, 1, 1), P_PEARL)
	pearl(b, c - up * r * 0.03 + n * r * 0.2, r * 0.14, 6, 9)


# ================================================================ the microphone

const GRIP := Vector3(1.094, F.ARM_Y - 0.034, 0.0015)     # the middle of her left fist
const MIC_DIR := Vector3(-0.42, 0.06, 0.9)                # the way it points at rest (her arm down: forward and up)
const HANDLE := [-0.085, 0.085]                           # the handle, along that way from the grip
const HEAD_L := 0.15                                      # the head's length, half width and half depth
const HEAD_W := 0.05
const HEAD_D := 0.041


static func mic_axes() -> Array:
	var w := MIC_DIR.normalized()
	# (its broad face toward whoever looks at her from in front and above)
	var v := (Vector3(-1.0, 0.0, -0.45) - w * w.dot(Vector3(-1.0, 0.0, -0.45))).normalized()
	return [v.cross(w).normalized(), v, w]     # across, out of its face, along


# The old chrome kind: a rounded head ribbed all round, three bars down each face, a dark blue cloth behind; a black handle
# with chrome rings.
static func mic(b) -> void:
	var ax := mic_axes()
	var u: Vector3 = ax[0]
	var v: Vector3 = ax[1]
	var w: Vector3 = ax[2]
	var h1: float = HANDLE[1]
	# the handle: [along, radius, kind]
	var prof := [[-0.09, 0.004, 1.0], [-0.088, 0.013, 1.0], [-0.076, 0.0165, 1.0], [-0.064, 0.0165, 1.0], [-0.063, 0.0145, 0.5], [0.05, 0.0165, 0.5],
			[0.051, 0.02, 1.0], [0.06, 0.0215, 1.0], [0.064, 0.0185, 1.0], [0.072, 0.0185, 1.0], [0.076, 0.024, 1.0], [0.084, 0.0265, 1.0], [0.094, 0.024, 1.0]]
	for k in range(1, prof.size()):
		b.group()
		b.paint(Color(1, 1, 1, minf(prof[k - 1][2], prof[k][2])), P_CHROME)
		var rings := []
		for e: Array in [prof[k - 1], prof[k]]:
			var ring := []
			for j in 14:
				var a := TAU * j / 14.0
				ring.append(GRIP + w * float(e[0]) + (u * cos(a) + v * sin(a)) * float(e[1]))
			rings.append(ring)
		b.tube(rings, false)
	# the head: a rounded block, its outline drawn in at both ends
	var c := GRIP + w * (h1 + 0.004)
	var at := func(t: float, a: float, d: float) -> Vector3:
		var e := pow(maxf(1.0 - pow(absf(2.0 * t - 1.0), 3.2), 0.0), 0.42)
		var ca := cos(a)
		var sa := sin(a)
		var q := Vector2(signf(ca) * pow(absf(ca), 0.72), signf(sa) * pow(absf(sa), 0.72))
		return c + w * HEAD_L * t + u * q.x * (HEAD_W * e + d) + v * q.y * (HEAD_D * e + d)
	# (the cloth inside)
	b.group()
	b.paint(Color(1, 1, 1, 0.0), P_CHROME)
	var inner := []
	for i in 11:
		var ring := []
		for j in 14:
			ring.append(at.call(lerpf(0.03, 0.97, i / 10.0), TAU * j / 14.0, -0.006))
		inner.append(ring)
	b.tube(inner, true)
	# (the ribs: nine rounded hoops round it)
	for k in 9:
		var t0 := lerpf(0.13, 0.87, k / 8.0)
		b.group()
		b.paint(Color(1, 1, 1, 1), P_CHROME)
		var rings := []
		for e: Array in [[-0.022, -0.006], [-0.02, 0.002], [0.0, 0.0052], [0.02, 0.002], [0.022, -0.006]]:
			var ring := []
			for j in 14:
				ring.append(at.call(t0 + float(e[0]), TAU * j / 14.0, float(e[1])))
			rings.append(ring)
		b.tube(rings, false)
	# (its crown and foot)
	for e2: Array in [[0.9, 1.0, 1.0], [0.1, 0.0, -1.0]]:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_CHROME)
		var rings := []
		for i in 6:
			var ring := []
			for j in 14:
				ring.append(at.call(lerpf(float(e2[0]), float(e2[1]) - 0.004 * float(e2[2]), i / 5.0), TAU * j / 14.0, 0.004))
			rings.append(ring)
		b.tube(rings, true)
	# (the bars: one broad down the middle of each face, and one down each side)
	for a: float in [PI * 0.5, -PI * 0.5, 0.0, PI]:
		var half := 0.0085 if absf(sin(a)) > 0.5 else 0.006
		var rows := []
		for i in 13:
			var t := lerpf(0.05, 0.95, i / 12.0)
			var p: Vector3 = at.call(t, a, 0.004)
			var o := (v if absf(sin(a)) > 0.5 else u) * (signf(sin(a)) if absf(sin(a)) > 0.5 else signf(cos(a)))
			var s := o.cross(w)
			rows.append([p - s * half - o * 0.004, p - s * half * 0.85 + o * 0.0035, p + o * 0.005, p + s * half * 0.85 + o * 0.0035, p + s * half - o * 0.004])
		b.group()
		b.paint(Color(1, 1, 1, 1), P_CHROME)
		b.grid(rows, func(p: Vector3) -> Vector3: return p - c - w * w.dot(p - c), false)


# The cord: out of the handle's end, a slack loop under her wrist, then wound up her glove in even waves to the elbow, where its
# end is tucked under the glove's rolled top.
static func mic_cord(b) -> void:
	var w := MIC_DIR.normalized()
	var p0 := GRIP + w * -0.088
	var pts := [p0, p0 - w * 0.03 + Vector3(0.004, -0.004, 0), p0 - w * 0.052 + Vector3(-0.03, -0.012, 0.0)]
	var turns := 4.5
	var n := 34
	for i in n + 1:
		var t := float(i) / n
		var x := lerpf(0.93, 0.6, t)
		var phi := PI * 1.28 + TAU * turns * t
		x += 0.012 * sin(phi * 2.0)
		pts.append(F.arm_point(1.0, x, phi, 0.0105))
	b.group()
	b.paint(Color(1, 1, 1), P_CORD)
	cord(b, K.spline(pts, 58), 0.0046, 5)


# Her left hand closed round the handle (tall_figure.gd hand's palm, the fingers wrapped round).
static func fist(b) -> void:
	var z0 := K.curve(F.ARM_ZS, 1.0) + 0.004
	var rings := []
	for i in 8:
		var t := float(i) / 7.0
		var x := lerpf(0.972, 1.094, t)
		var hw := lerpf(0.033, 0.039, smoothstep(0.0, 0.5, t))
		var hh := lerpf(0.0245, 0.0135, smoothstep(0.0, 0.7, t)) * (1.0 if i < 7 else 0.72)
		var ring := []
		for j in 14:
			var a := TAU * j / 14.0
			ring.append(Vector3(x, F.ARM_Y + sin(a) * hh - 0.002, z0 + cos(a) * hw))
		rings.append(ring)
	b.tube(rings, true)
	var tilt := MIC_DIR.normalized().x / MIC_DIR.normalized().z
	for f in 4:
		var z := z0 + lerpf(0.029, -0.028, f / 3.0)
		# (each finger goes round the handle where it passes: it leans, so the fist does)
		var gx := GRIP.x + (z - GRIP.z) * tilt
		var gy := GRIP.y
		var r := 0.0098 if f < 3 else 0.0086
		var rr := 0.0158 + r * 0.82
		var pts := [Vector3(1.066, F.ARM_Y - 0.003, z)]
		for k in 7:
			var a := lerpf(1.35, -2.5, k / 6.0)
			pts.append(Vector3(maxf(gx, 1.082) + cos(a) * rr, gy + sin(a) * rr, z))
		b.round_tube(K.spline(pts, 9), Vector3.BACK, 6, func(t: float) -> float: return r * (1.0 - 0.14 * t) * sqrt(maxf(1.0 - pow(smoothstep(0.86, 1.0, t), 2.0) * 0.8, 0.0)))
	var tz := z0 + 0.046
	var tx := GRIP.x + (tz - GRIP.z) * tilt
	b.round_tube(K.spline([Vector3(0.992, F.ARM_Y - 0.006, z0 + 0.026), Vector3(1.022, F.ARM_Y - 0.018, z0 + 0.044), Vector3(tx - 0.018, GRIP.y - 0.014, tz + 0.002),
			Vector3(tx + 0.006, GRIP.y - 0.026, tz - 0.006), Vector3(tx + 0.022, GRIP.y - 0.018, tz - 0.01)], 9), Vector3.UP, 7,
			func(t: float) -> float: return 0.0118 * (1.0 - 0.25 * t) * sqrt(maxf(1.0 - pow(smoothstep(0.84, 1.0, t), 2.0) * 0.85, 0.0)))


# ================================================================ her song

static var _cache := {}
const RINGS := 4
const NOTES := 3


# Rings of sound and a few notes leaving her mouth, on her head bone. (Their shader sets every
# place by the clock; the mesh is them standing still.)
static func put_song(sk: Skeleton3D, mouth: Vector3) -> void:
	if not _cache.has("song"):
		var b := K.Bag.new()
		b.use(K.HEAD)
		for k in RINGS:
			b.group()
			b.paint(Color(float(k) / RINGS, 0, 0), 0.0)
			var n := 30
			var base: int = b.v.size()
			for j in n + 1:
				for e in 2:
					b.add(mouth + Vector3(cos(TAU * j / n) * (0.05 + 0.004 * e), sin(TAU * j / n) * (0.05 + 0.004 * e), 0.08 + 0.06 * k), Vector2(float(j) / n, e))
			for j in n:
				var a := base + j * 2
				b.idx.append_array([a, a + 1, a + 3, a, a + 3, a + 2])
		for k in NOTES:
			b.group()
			b.paint(Color(float(k) / NOTES, 0, 0), 1.0)
			var q := []
			for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				q.append(b.add(mouth + Vector3(0.1 * (k - 1) + c.x * 0.03, 0.03 + c.y * 0.03, 0.14), c))
			b.idx.append_array([q[0], q[1], q[2], q[0], q[2], q[3]])
		_cache["song"] = b.commit_rigid()
	var att := K.hang(sk, "head", "Siren_Song", _cache["song"], K.material("siren_song", SONG, {"mouth": mouth}))
	var mi := att.get_child(0) as MeshInstance3D
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 0.5


const SONG := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform vec3 mouth;
varying flat float kind;
varying flat float seed;
varying flat float age;
varying flat float turn;
varying float off_face;     // 0 where it would be drawn over her own face, whoever looks from wherever
float hi(int n) { uint x = uint(n) * 2654435769u; x ^= x >> 15u; x *= 2246822519u; x ^= x >> 13u; return float(x & 65535u) / 65535.0; }
void vertex() {
	kind = CUSTOM0.w;
	seed = COLOR.r;
	if (kind < 0.5) {
		// a ring, opening like a horn's mouth as it goes
		float t = TIME * 0.42 + seed;
		age = fract(t);
		float r = 0.02 + 0.115 * pow(age, 0.85);
		float thick = 0.0024 + 0.0042 * age;
		float a = UV.x * 6.2832;
		float wob = 1.0 + 0.035 * sin(a * 6.0 + TIME * 5.0) * age;
		float rr = (r + (UV.y - 0.5) * thick) * wob;
		VERTEX = mouth + vec3(cos(a) * rr, sin(a) * rr - 0.008 - 0.03 * age, 0.06 + 0.36 * age);
		turn = 0.0;
	} else {
		float t = TIME * 0.21 + seed;
		age = fract(t);
		float h = hi(int(floor(t)) * 7 + int(seed * 9.0));
		float s = mix(0.017, 0.034, smoothstep(0.0, 0.3, age));
		float sd = h < 0.5 ? -1.0 : 1.0;
		vec3 at = mouth + vec3(sd * (0.085 + (0.1 + 0.09 * h) * age) + 0.014 * sin(age * 9.0 + h * 6.0), -0.02 + 0.26 * age * age, 0.05 + 0.3 * age);
		mat3 inv = inverse(mat3(MODEL_MATRIX));
		vec3 right = normalize(inv * INV_VIEW_MATRIX[0].xyz);
		vec3 up = normalize(inv * INV_VIEW_MATRIX[1].xyz);
		float w = 0.25 * sin(age * 8.0 + h * 9.0);
		VERTEX = at + ((right * cos(w) + up * sin(w)) * UV.x + (up * cos(w) - right * sin(w)) * UV.y) * s;
		turn = h;
	}
	vec4 her = MODELVIEW_MATRIX * vec4(mouth + vec3(0.0, 0.055, -0.1), 1.0);
	vec4 it = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	float sc = length(MODEL_MATRIX[1].xyz);
	vec2 d = (it.xy - her.xy) / sc;
	off_face = smoothstep(kind < 0.5 ? 0.075 : 0.1, kind < 0.5 ? 0.12 : 0.15, length(d * vec2(1.0, 0.8)));
}
float seg(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a; vec2 ba = b - a; return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)); }
void fragment() {
	vec3 c = mix(vec3(0.16, 0.62, 1.0), vec3(0.75, 0.97, 1.0), 0.5 + 0.5 * sin(seed * 20.0));
	float a;
	if (kind < 0.5) {
		// (held to 0: seen edge-on, a corner of a pixel can lie outside the ring)
		a = max(1.0 - pow(abs(UV.y * 2.0 - 1.0), 2.0), 0.0) * smoothstep(0.1, 0.38, age) * pow(1.0 - age, 1.2) * 0.62;
	} else {
		// a note: a slanted oval head, its stem, a flag (or two heads under a beam)
		vec2 p = UV;
		vec2 q = p - vec2(-0.3, -0.55);
		q = vec2(q.x * 0.92 + q.y * 0.39, -q.x * 0.39 + q.y * 0.92);
		float d = (length(q / vec2(0.3, 0.22)) - 1.0) * 0.22;
		d = min(d, seg(p, vec2(-0.04, -0.5), vec2(-0.04, 0.7)) - 0.05);
		if (turn < 0.5) {
			d = min(d, seg(p, vec2(-0.04, 0.68), vec2(0.34, 0.3)) - 0.075 * (1.0 - smoothstep(0.0, 0.5, p.x)));
			d = min(d, seg(p, vec2(0.32, 0.32), vec2(0.34, 0.02)) - 0.035);
		} else {
			vec2 q2 = p - vec2(0.34, -0.4);
			q2 = vec2(q2.x * 0.92 + q2.y * 0.39, -q2.x * 0.39 + q2.y * 0.92);
			d = min(d, (length(q2 / vec2(0.3, 0.22)) - 1.0) * 0.22);
			d = min(d, seg(p, vec2(0.6, -0.35), vec2(0.6, 0.85)) - 0.05);
			d = min(d, seg(p, vec2(-0.04, 0.66), vec2(0.6, 0.81)) - 0.1);
		}
		float fw = max(fwidth(d), 0.01);
		a = 1.0 - smoothstep(-fw, fw, d);
		a = max(a, 0.35 * exp(-max(d, 0.0) * 9.0) * (1.0 - smoothstep(0.7, 1.0, max(abs(UV.x), abs(UV.y)))));
		a *= smoothstep(0.05, 0.3, age) * (1.0 - smoothstep(0.6, 1.0, age)) * 0.95;
		c = mix(c, vec3(1.0, 0.86, 0.5), step(0.66, fract(seed * 1.7 + 0.1)));
	}
	// (gone before it is in the camera's face)
	a *= smoothstep(0.35, 0.8, -VERTEX.z) * off_face;
	ALBEDO = pow(c, vec3(2.2)) * 1.15;
	ALPHA = clamp(a, 0.0, 1.0);
}
"""
