# Tentacles: two octopus arms on each side of the head, a thick one that rises and curls in and a thinner one that curls out:
# wet mottled skin from plum at the root to crimson at the tip, with small bumps, and two neat rows of pale cupped suckers
# down the inside of each. Only the ends move, curling and uncurling slowly. (Nothing on them glows or changes color.)
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "demon"
const CROWN := "horns_tentacle"
const CROWN_LABEL := "Tentacles"

# Each arm bends in one plane: from `at` it sets out along `to` and turns toward `cup`, the side its suckers are on, by the angle
# turn.x t + turn.y t^3 + turn.z t^6 at a share t of its length, and comes `out` of the head there; `drift` carries the curl sideways so its rounds don't meet.
const ARMS := [
	{"at": Vector3(-0.014, -0.028, -0.006), "to": Vector3(0.72, 0.68, -0.08), "cup": Vector3(-0.68, 0.45, 0.62), "len": 0.43, "r": 0.0268, "turn": Vector3(0.35, 2.9, 6.6), "drift": 0.022,
			"rings": 40, "sides": 12, "out": 0.075},
	{"at": Vector3(0.0, -0.046, 0.014), "to": Vector3(0.84, 0.3, 0.46), "cup": Vector3(0.45, -0.7, 0.55), "len": 0.325, "r": 0.0178, "turn": Vector3(-2.6, 3.2, 7.4), "drift": -0.02,
			"rings": 34, "sides": 9, "out": 0.135},
]
const ROW := 0.5               # how far to each side of the middle a row of suckers sits (radians round the arm)
# the parts, as the shader knows them
const SKIN := 0.0
const CUP := 1.0

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var n: Node3D = C.pair("TentacleHorns", hull, Vector3(0.5, 0.86, 0.02), 0.0, _arms, C.mat("tentacle", _table() + SHADER,
			{"plum": "#451445", "crimson": "#960f1a", "ink": "#260a26", "pale": "#e6a79c", "cream": "#f6dccb", "hollow": "#8c3f52", "bloom": "#a9343a"}))
	for mi: MeshInstance3D in n.get_children():
		mi.extra_cull_margin = 0.05
	n.set_meta("card_lift", 0.25)   # (its Wardrobe card seen from lower down, to show its face: outfit_thumbs.gd card_lift)
	return n


# An arm's axes: along its start, toward its suckers, across.
static func _axes(arm: Dictionary) -> Array:
	var t := (arm["to"] as Vector3).normalized()
	var c: Vector3 = arm["cup"]
	c = (c - t * c.dot(t)).normalized()
	return [t, c, t.cross(c)]


# The arms as the shader reads them.
static func _table() -> String:
	var rows := {"AT": [], "TO": [], "CUPS": [], "TURN": []}
	for arm: Dictionary in ARMS:
		var ax := _axes(arm)
		for q: Array in [["AT", arm["at"], arm["drift"]], ["TO", ax[0], arm["len"]], ["CUPS", ax[1], 0.0], ["TURN", arm["turn"], 0.0]]:
			var v: Vector3 = q[1]
			rows[q[0]].append("vec4(%.6f, %.6f, %.6f, %.6f)" % [v.x, v.y, v.z, q[2]])
	var out := "\n"
	for k: String in rows:
		out += "const vec4 %s[2] = {%s};\n" % [k, ", ".join(rows[k])]
	return out


static func _turn(arm: Dictionary, t: float) -> float:
	var q: Vector3 = arm["turn"]
	return q.x * t + q.y * pow(t, 3.0) + q.z * pow(t, 6.0)


static func _thick(arm: Dictionary, t: float) -> float:
	return float(arm["r"]) * (pow(1.0 - t, 0.78) * 0.96 + 0.035 * (1.0 - t) + 0.02) * (1.0 + 0.3 * exp(-pow(maxf(t - float(arm["out"]), 0.0) * 22.0, 1.3)))


# How far out the skin stands there: flatter on the suckers' side, with a soft ridge along either edge of it.
static func _round(a: float) -> float:
	var w := absf(wrapf(a, -PI, PI))
	return 1.0 - 0.15 * exp(-pow(w / 0.75, 2.0)) + 0.05 * exp(-pow((w - 1.15) / 0.32, 2.0))


static func _arms(side: float) -> ArrayMesh:
	if _cache.has(side):
		return _cache[side]
	var b = C.bag()
	var m := func(p: Vector3) -> Vector3: return Vector3(p.x * side, p.y, p.z)
	for k in ARMS.size():
		var arm: Dictionary = ARMS[k]
		var ax := _axes(arm)
		var long: float = arm["len"]
		# its middle line, in small steps
		var line := [Vector2.ZERO]
		for i in 400:
			var a := _turn(arm, (i + 0.5) / 400.0)
			line.append((line[-1] as Vector2) + Vector2(cos(a), sin(a)) * long / 400.0)
		# at t: [middle, along, toward the suckers, across]
		var at := func(t: float) -> Array:
			var f := clampf(t, 0.0, 1.0) * 400.0
			var i := mini(int(f), 399)
			var q: Vector2 = (line[i] as Vector2).lerp(line[i + 1], f - i)
			var a := _turn(arm, t)
			return [(arm["at"] as Vector3) + (ax[0] as Vector3) * q.x + (ax[1] as Vector3) * q.y + (ax[2] as Vector3) * float(arm["drift"]) * t * t * t,
					(ax[0] as Vector3) * cos(a) + (ax[1] as Vector3) * sin(a), (ax[1] as Vector3) * cos(a) - (ax[0] as Vector3) * sin(a), ax[2]]
		var col := Color(0.0 if side > 0.0 else 1.0, k, 0.0)
		var rings := []
		var u2 := []
		var n: int = arm["rings"]
		var sides: int = arm["sides"]
		for i in n + 1:
			# (closer together where it curls)
			var t := float(i) / n
			t = lerpf(t, 1.0 - pow(1.0 - t, 1.5), 0.55)
			var q: Array = at.call(t)
			var r := _thick(arm, t) * (1.0 if i < n else 0.55)
			var ring := []
			for j in sides:
				var a := TAU * j / sides
				ring.append(m.call((q[0] as Vector3) + ((q[2] as Vector3) * cos(a) + (q[3] as Vector3) * sin(a)) * r * _round(a)))
			rings.append(ring)
			u2.append(Vector2(t, 0.0))
		b.group()
		b.paint(col, SKIN)
		b.tube(rings, true, u2, true)
		# the suckers: two rows, set like bricks, each a cup with a thick rim
		for row in 2:
			var t: float = arm["out"] + 0.024
			var i := 0
			while t < 0.93:
				var r := _thick(arm, t)
				var step := (1.16 + 0.2 * smoothstep(0.4, 0.8, t)) * r / long
				var u := t + step * 0.5 * row
				if u < 0.94:
					var q: Array = at.call(u)
					var a := ROW * (1.0 if row == 0 else -1.0)
					var ru := _thick(arm, u)
					var out: Vector3 = (q[2] as Vector3) * cos(a) + (q[3] as Vector3) * sin(a)
					var c: Vector3 = (q[0] as Vector3) + out * ru * _round(a)
					var x: Vector3 = q[1]
					var y := out.cross(x)
					var s := ru * 0.47 * (0.94 + 0.12 * K.hash1(i * 3.3 + row * 7.0 + k))
					var big := ru > 0.0132
					var shape := [[-0.35, 0.8], [0.3, 1.0], [0.4, 0.72], [0.06, 0.34]] if big else ([[-0.3, 0.85], [0.36, 0.94], [0.12, 0.42]] if ru > 0.0068 else [[-0.2, 0.95], [0.34, 0.72]])
					_cup(b, m, c, out, x, y, s, shape, (10 if ru > 0.02 else 8) if big else (7 if ru > 0.0085 else 6 if ru > 0.0068 else (5 if ru > 0.0045 else 4)), Color(col.r, col.g, K.hash1(i * 5.1 + row)), u, side)
				t += step
				i += 1
	_cache[side] = b.commit_rigid()
	return _cache[side]


# One sucker at `c` facing `out`: rings [how high, how wide] and a floor. UV.x round it, UV.y 0 outside at its foot .. 1 its middle.
static func _cup(b, m: Callable, c: Vector3, out: Vector3, x: Vector3, y: Vector3, s: float, shape: Array, n: int, col: Color, t: float, side: float) -> void:
	b.group()
	b.paint(col, CUP)
	var base: int = b.v.size()
	var rows := shape.size()
	for i in rows:
		for j in n + 1:
			var a := TAU * j / n
			b.add(m.call(c + out * s * float(shape[i][0]) + (x * cos(a) + y * sin(a)) * s * float(shape[i][1])), Vector2(float(j) / n, 1.0 - float(shape[i][1]) * (1.0 if i > 0 else 0.0) if i != 0 else -0.2), Vector2(t, 0.0))
	var mid: int = b.add(m.call(c + out * s * (float(shape[-1][0]) - (0.12 if rows > 2 else 0.3))), Vector2(0.5, 1.0), Vector2(t, 0.0))
	for i in rows:
		for j in n:
			var q := base + i * (n + 1) + j
			var tri := [q, q + 1, mid] if i == rows - 1 else [q, q + 1, q + n + 2, q, q + n + 2, q + n + 1]
			for k in range(0, tri.size(), 3):
				b.idx.append_array([tri[k], tri[k + 1], tri[k + 2]] if side < 0.0 else [tri[k], tri[k + 2], tri[k + 1]])


const SHADER := """
uniform vec3 plum; uniform vec3 crimson; uniform vec3 ink; uniform vec3 pale; uniform vec3 cream; uniform vec3 hollow; uniform vec3 bloom;
float turn(int k, float t) { float c = t * t * t; return TURN[k].x * t + TURN[k].y * c + TURN[k].z * c * c; }
// how far an arm is curled in or out of its rest there: nothing up to the middle, most at the very tip, which comes last
// (the speeds go round a whole number of times in the hour after which TIME starts over, so nothing jumps then)
float curl(int k, float t, float ph) {
	float w = smoothstep(0.42, 1.0, t);
	return w * w * (0.85 * sin(TIME * 0.499164 + ph - t * 1.6) + 0.35 * sin(TIME * 0.289725 + ph * 2.3));
}
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	float sd = vc.r < 0.5 ? 1.0 : -1.0;
	int k = vc.g < 0.5 ? 0 : 1;
	float t = UV2.x;
	float ph = float(k) * 2.4 + vc.r * 1.1;
	if (t > 0.42) {
		vec3 to = TO[k].xyz;
		vec3 cup = CUPS[k].xyz;
		vec3 across = cross(to, cup);
		float len = TO[k].w;
		// the middle line at rest and as it lies now, summed up along the arm
		vec2 a = vec2(0.0);
		vec2 b = vec2(0.0);
		for (int i = 0; i < 28; i++) {
			float s = (float(i) + 0.5) / 28.0 * t;
			float g = turn(k, s);
			float h = g + curl(k, s, ph);
			a += vec2(cos(g), sin(g));
			b += vec2(cos(h), sin(h));
		}
		a *= t * len / 28.0;
		b *= t * len / 28.0;
		vec3 mid = AT[k].xyz + to * a.x + cup * a.y + across * AT[k].w * t * t * t;
		vec3 p = vec3(rp.x * sd, rp.yz) - mid;
		vec3 n = vec3(NORMAL.x * sd, NORMAL.yz);
		float d = curl(k, t, ph);
		float c = cos(d);
		float s = sin(d);
		p = across * dot(p, across) + (p - across * dot(p, across)) * c + cross(across, p) * s;
		n = across * dot(n, across) + (n - across * dot(n, across)) * c + cross(across, n) * s;
		float w = smoothstep(0.42, 1.0, t);
		p += mid + to * (b.x - a.x) + cup * (b.y - a.y) + across * 0.009 * w * w * sin(TIME * 0.37001 + ph * 1.7 - t);
		VERTEX = vec3(p.x * sd, p.yz);
		NORMAL = vec3(n.x * sd, n.yz);
	}
}
// the normal, turned by a height whose slopes along the two numbers in uv are g (relief() goes by screen pixels and breaks into specks)
vec3 carve(vec3 p, vec3 n, vec2 uv, vec2 g) {
	vec3 px = dFdx(p);
	vec3 py = dFdy(p);
	vec3 a = cross(py, n);
	vec3 b = cross(n, px);
	float det = dot(px, a);
	return normalize(n - (a * dot(dFdx(uv), g) + b * dot(dFdy(uv), g)) * sign(det) / (abs(det) + 1e-12));
}
// noise on a tilted grid, so its squares never line up with the arm
float nz(vec3 p) { return n3(mat3(vec3(0.36, 0.48, -0.8), vec3(-0.8, 0.6, 0.0), vec3(0.48, 0.64, 0.6)) * p); }
// a place on an arm (round it, along it) in measures of its own thickness there, so its bumps and spots grow smaller to the tip
vec3 on_arm(vec2 w, float arm) { return vec3(cos(w.x * TAU), sin(w.x * TAU), 72.0 * (1.0 - pow(max(1.0 - w.y, 0.0), 0.22)) + arm * 11.0); }
float back(float a) { return smoothstep(0.3, 0.62, abs(fract(a + 0.5) - 0.5) * 2.0); }        // 0 by the suckers .. 1 the back
float warts(vec2 w, float arm) { return smoothstep(0.5, 0.88, nz(on_arm(w, arm) * 3.1)) * back(w.x); }
float folds(vec2 w, float arm) {
	vec3 q = on_arm(w, arm);
	return 0.5 + 0.5 * sin(q.z * 8.5 + 2.6 * n3(q * vec3(1.6, 1.6, 0.9)));
}
float skin_h(vec2 w, float arm) { return warts(w, arm) + 0.34 * folds(w, arm) * (1.0 - 0.55 * back(w.x)) + 0.1 * nz(on_arm(w, arm) * 6.0); }
void fragment() {
	float t = UV2.x;
	vec3 c;
	float wet = 1.0;
	vec3 smooth_ = NORMAL;
	float arm = vc.g * 9.0 + vc.r * 3.0;
	float big = n3(rp * 58.0 + arm);
	float mid = n3(rp * 150.0 + arm);
	vec3 skin = mix(plum, crimson, smoothstep(0.1, 0.86, t + 0.2 * (big - 0.5)));
	if (pt < 0.5) {
		vec2 w = vec2(UV.x, t);
		float a = abs(fract(UV.x + 0.5) - 0.5) * 2.0;              // 0 between the suckers .. 1 the back
		vec3 q = on_arm(w, arm);
		float px = length(fwidth(q));
		float near = clamp(1.6 - px * 2.4, 0.0, 1.0);
		// clouds of darker and lighter skin, and round color spots of two sizes
		float cloud = nz(q * 0.75 + 4.0) * 0.65 + nz(q * 1.9) * 0.35;
		c = mix(skin, ink, 0.6 * smoothstep(0.5, 0.72, cloud) * smoothstep(0.24, 0.6, a));
		c = mix(c, bloom, 0.38 * smoothstep(0.46, 0.26, cloud) * smoothstep(0.25, 0.7, a));
		c = mix(c, ink, 0.55 * smoothstep(0.62, 0.8, nz(q * 4.6 + 3.0)) * near * smoothstep(0.2, 0.5, a));
		float fleck = 0.6 * smoothstep(0.68, 0.9, nz(q * 7.5 + 8.0)) * near;
		c = mix(c, pale, 0.32 * fleck * smoothstep(0.35, 0.8, a));
		// pale underneath, where the suckers stand
		float under = smoothstep(0.42, 0.24, a + 0.07 * (cloud - 0.5));
		c = mix(c, mix(pale, skin, 0.38 + 0.34 * mid), under * 0.86);
		// bumps on the back, soft folds across the arm on its inner side
		float ea = 0.006;
		float et = 0.0022 * max(1.0 - t, 0.08);
		float h = skin_h(w, arm);
		vec2 g = vec2(skin_h(w + vec2(ea, 0.0), arm) - h, skin_h(w + vec2(0.0, et), arm) - h) / vec2(ea, et);
		NORMAL = carve(VERTEX, NORMAL, w, g * 0.00095 * (0.18 + 0.82 * pow(max(1.0 - t, 0.0), 0.78)) * near);
		c = mix(c, bloom, 0.34 * warts(w, arm) * near);
		c *= 1.0 - 0.16 * (1.0 - folds(w, arm)) * near * (1.0 - 0.6 * back(w.x));
		// shade beside the suckers
		c *= 1.0 - 0.25 * smoothstep(0.17, 0.24, a) * smoothstep(0.42, 0.3, a);
		// where it comes out of the head
		c *= 0.5 + 0.5 * smoothstep(0.05, 0.17, t - 0.06 * vc.g);
	} else {
		// a sucker: a plump cream rim with fine spokes, a rosy cup, dark in the middle
		float r = UV.y;
		vec3 rim = mix(cream, pale, 0.25 + 0.5 * vc.b * 0.7);
		rim = mix(rim, mix(pale, crimson, 0.35), smoothstep(0.45, 1.0, t) * 0.5);
		c = mix(mix(pale, skin, 0.45), rim, smoothstep(-0.15, 0.0, r));
		float spoke = 0.5 + 0.5 * cos(UV.x * TAU * 14.0);
		c = mix(c, hollow, smoothstep(0.22, 0.44, r) * (0.6 + 0.2 * spoke));
		c = mix(c, ink, 0.6 * smoothstep(0.68, 0.95, r));
		c *= 0.9 + 0.14 * mid;
		wet = 0.75;
	}
	// wet: the sky in long soft streaks, a low window of light, a cold edge
	vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, normalize(mix(smooth_, NORMAL, 0.45)));
	float f = 1.0 - clamp(dot(smooth_, VIEW), 0.0, 1.0);
	c += (mix(vec3(0.14, 0.12, 0.17), vec3(0.12, 0.09, 0.09), smoothstep(0.2, 0.8, UV2.x)) + 0.2 * c) * smoothstep(0.5, 0.92, rr.y) * wet;
	c += vec3(0.42, 0.4, 0.41) * smoothstep(0.9, 0.975, rr.y) * wet;
	c += vec3(0.16, 0.1, 0.2) * f * f * f * wet;
	ALBEDO = lin(c);
	ROUGHNESS = 0.3;
	SPECULAR = 0.5;
}
"""
