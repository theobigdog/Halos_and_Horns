# Sapphire filigree: a fine gold tiara all the way round. Two rails with twisted wire woven between them, and fourteen pointed
# arches of curling wire on top, taller toward the front, each with an oval sapphire hanging free in it and a pearl on its
# point. Grains of gold sit where the wires meet. The sapphires swing a hair and flash slowly, one after another.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "angel"
const CROWN := "halo_filigree"
const CROWN_LABEL := "Sapphire filigree"

const R := 0.153
const N := 14
const UP := 0.0178             # the upper rail over the lower one
const FLARE := 0.17            # how much the wall leans outward as it goes up
const RAIL := 0.0027           # the rails' thickness (radius)

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var h := C.halo("FiligreeHalo", hull, 0.062, -0.17)
	var hooks := _hooks()
	var cols := {"deep": "#06125e", "mid": "#1540cc", "bright": "#5f96ff", "white": "#eef5ff", "dark": "#3a1f07"}
	C.put(h[1], "Gold", _mesh("gold"), C.mat("filigree", hooks + SWING + GOLD, cols)).extra_cull_margin = 0.01
	C.put(h[1], "Lace", _mesh("lace"), C.mat("filigree_lace", hooks + SWING + LACE, {"dark": "#3a1f07", "pearl": "#ece6de", "rose": "#e9b9b4", "sea": "#a9cbd3"},
			"diffuse_burley, cull_disabled, alpha_to_coverage")).extra_cull_margin = 0.01
	C.put(h[1], "GlowFlash", _mesh("glow"), C.mat("filigree_flash", hooks + SWING + C.GLOW.replace("mat3 inv", FLASH_AT + "\n\tmat3 inv").replace(
			"bright = vc.g * (1.0 - breathe + breathe * sin(TIME * 1.2 + vc.r * TAU));", "bright = vc.g * turn_of(k);"),
			{"tint": "#4f86ff", "core": "#f2f7ff", "breathe": 0.0}, "unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled")).extra_cull_margin = 0.05
	return h[0]


# ---------------- where things are ----------------

static func _angle(k: float) -> float:
	return PI * 0.5 + TAU * k / N


# How tall arch k is: the front one tallest.
static func _tall(k: float) -> float:
	return lerpf(0.052, 0.082, pow(0.5 + 0.5 * cos(TAU * k / N), 1.3))


# A point on the tiara's wall: x along it from arch k's middle, y up from the lower rail, `out` in front of it.
static func _at(k: float, x: float, y: float, out := 0.0) -> Vector3:
	var a := _angle(k) - x / R
	return C.radial(a) * (R + FLARE * y + out) + Vector3(0, y, 0)


# Where a sapphire hangs from, and how big it is.
static func _hook(k: int) -> Vector3:
	return _at(k, 0.0, UP + _tall(k) * 0.80)


static func _size(k: int) -> float:
	return lerpf(0.82, 1.12, (_tall(k) - 0.052) / 0.03)


static func _hooks() -> String:
	var s := []
	for k in N:
		var p := _hook(k)
		s.append("vec3(%.5f, %.5f, %.5f)" % [p.x, p.y, p.z])
	return "const vec3 HOOK[%d] = { %s };\n" % [N, ", ".join(s)]


static func _mesh(what: String) -> ArrayMesh:
	if not _cache.has(what):
		var b = C.bag()
		match what:
			"gold":
				C.torus(b, R, RAIL, 56, 5, Color.BLACK, 1.0)
				C.torus(b, R + FLARE * UP, RAIL, 56, 5, Color.BLACK, 2.0, 1.0, func(_a: float) -> Vector2: return Vector2(0, UP))
				for k in N:
					_arch(b, k)
					_stone(b, k)
			"lace":
				_lace(b)
				for k in N:
					_grains(b, k)
			"glow":
				for k in N:
					C.glow(b, _hook(k) + Vector3(0, -0.0205 * _size(k), 0) + C.radial(_angle(k)) * 0.006, 0.024, k / 16.0, 0.6)
		_cache[what] = b.commit_rigid()
	return _cache[what]


# ---------------- wire ----------------

# n + 1 points along a curve through `pts`, close together where it bends.
static func _even(pts: Array, n: int) -> Array:
	var fine: Array = K.spline(pts, 90)
	var cost := [0.0]
	for i in range(1, fine.size()):
		var a: Vector3 = (fine[i] as Vector3) - (fine[i - 1] as Vector3)
		var c: Vector3 = (fine[mini(i + 1, fine.size() - 1)] as Vector3) - (fine[mini(i, fine.size() - 2)] as Vector3)
		cost.append(float(cost[i - 1]) + a.length() / 0.03 + a.angle_to(c) / 0.6)
	var out := []
	var j := 0
	for i in n + 1:
		while j < fine.size() - 1 and float(cost[j]) < float(cost[-1]) * i / n - 1e-6:
			j += 1
		out.append(fine[j])
	return out


# A wire through pts, open at its ends (they are buried in another wire or under a grain). UV.x round it; UV2 how far along
# (in meters) and how thick, which the shader needs to keep it from flickering far off.
static func _wire(b, pts: Array, n: int, r0: float, r1: float, up: Vector3, col: Color, part: float, closed := false) -> void:
	var path := _even(pts, n) if not closed else pts
	var fr: Array = K.frames(path, up)
	var rings := []
	var u2 := []
	var along := 0.0
	for i in path.size():
		var t := float(i) / (path.size() - 1)
		if i > 0:
			along += (path[i] as Vector3).distance_to(path[i - 1])
		var side: Vector3 = fr[i][0]
		var u: Vector3 = fr[i][1]
		if closed and (i == 0 or i == path.size() - 1):
			# (both ends of a closed wire turned the same way, so they meet)
			var tan := ((path[1] as Vector3) - (path[path.size() - 2] as Vector3)).normalized()
			u = (up - tan * up.dot(tan)).normalized()
			side = tan.cross(u)
		var r := lerpf(r0, r1, t)
		var ring := []
		# (the fine wires have three sides and more bends: a scroll that turns smoothly matters more than a round section)
		var sides := 3 if part == 3.0 else 4
		for j in sides:
			var a := TAU * (j + 0.5) / sides
			ring.append((path[i] as Vector3) + (side * cos(a) + u * sin(a)) * r * (1.15 if sides == 3 else 1.0))
		rings.append(ring)
		u2.append(Vector2(along, r))
	b.group()
	b.paint(col, part)
	b.tube(rings, false, u2, true)


static func _arch(b, k: int) -> void:
	var h := _tall(k)
	var w := PI * R / N * 1.03
	var up := C.radial(_angle(k))
	var col := Color(k / 16.0, 0, 0)
	var line := func(q: Array, sd: float, out := 0.0) -> Array:
		var pts := []
		for p: Vector2 in q:
			pts.append(_at(k, p.x * w * sd, UP + p.y * h, out))
		return pts
	for sd: float in [1.0, -1.0]:
		# the pointed arch itself
		_wire(b, line.call([Vector2(0.93, 0.0), Vector2(0.95, 0.15), Vector2(0.83, 0.34), Vector2(0.54, 0.51), Vector2(0.27, 0.68), Vector2(0.10, 0.85), Vector2(0.0, 1.02)], sd),
				7, 0.0020, 0.0016, up, col, 0.0)
		# the scroll inside it: up from the rail, out under the stone and round
		_wire(b, line.call([Vector2(0.03, 0.02), Vector2(0.22, 0.05), Vector2(0.50, 0.14), Vector2(0.66, 0.27), Vector2(0.58, 0.39), Vector2(0.42, 0.37), Vector2(0.38, 0.28), Vector2(0.47, 0.25)], sd),
				12, 0.0014, 0.0012, up, col, 3.0)
		# the scroll outside: off the arch's shoulder and curling in to face its neighbor's
		_wire(b, line.call([Vector2(0.36, 0.60), Vector2(0.52, 0.66), Vector2(0.74, 0.74), Vector2(0.92, 0.70), Vector2(0.94, 0.59), Vector2(0.82, 0.53), Vector2(0.72, 0.59)], sd),
				10, 0.0014, 0.0012, up, col, 3.0)
	# the pin between two arches, with a seed pearl on it
	_wire(b, [_at(k + 0.5, 0.0, UP), _at(k + 0.5, 0.0, UP + _tall(k + 0.5) * 0.36)], 1, 0.0015, 0.0012, up, col, 3.0)


# ---------------- stones ----------------

# A cut oval stone lying in the plane of `s` (across) and `u` (up), its table toward `o`. Color: which arch, does it swing, the
# facet's own number. UV where on the stone (-1..1), UV2.x the kind of facet (0 table, 1 crown, 2 back).
static func _oval(b, mid: Vector3, s: Vector3, u: Vector3, o: Vector3, wide: float, tall: float, deep: float, n: int, k: int, swings: float, part: float, back := true) -> void:
	var ring := func(f: float, z: float, turn: float) -> Array:
		var out := []
		for j in n:
			var a := TAU * (j + turn) / n
			out.append([mid + s * cos(a) * wide * f + u * sin(a) * tall * f + o * z, Vector2(cos(a), sin(a)) * f])
		return out
	var table: Array = ring.call(0.6, deep, 0.5)
	var girdle: Array = ring.call(1.0, 0.0, 0.0)
	var facet := func(q: Array, kind: float) -> void:
		b.group()
		b.paint(Color(k / 16.0, swings, K.hash1(b.v.size() * 0.37 + k * 1.7)), part)
		var v := []
		var c := Vector3.ZERO
		for e: Array in q:
			v.append(b.add(e[0], e[1], Vector2(kind, 0)))
			c += (e[0] as Vector3) / q.size()
		for i in range(1, q.size() - 1):
			b.tri(v[0], v[i], v[i + 1], c - mid + o * (0.0 if kind > 1.5 else deep) * 0.5)
	facet.call(table, 0.0)
	for j in n:
		facet.call([girdle[j], girdle[(j + 1) % n], table[j]], 1.0)
		facet.call([table[j], girdle[(j + 1) % n], table[(j + 1) % n]], 1.0)
		if back:
			facet.call([girdle[j], girdle[(j + 1) % n], [mid - o * deep * 1.25, Vector2.ZERO]], 2.0)


static func _stone(b, k: int) -> void:
	var a := _angle(k)
	var s := -C.around(a)
	var o := C.radial(a)
	var u := Vector3.UP
	var m := _size(k)
	var hook := _hook(k)
	var mid := hook - u * 0.0218 * m
	_oval(b, mid, s, u, o, 0.0094 * m, 0.0126 * m, 0.0048 * m, 10, k, 1.0, 5.0)
	# its gold setting and the loop it hangs by
	var pts := []
	for i in 15:
		var g := TAU * i / 14.0 + PI * 0.5
		pts.append(mid + s * cos(g) * 0.0100 * m + u * sin(g) * 0.0132 * m)
	_wire(b, pts, 14, 0.0016, 0.0016, o, Color(k / 16.0, 1.0, 0), 3.0, true)
	_wire(b, [hook + u * 0.001, mid + u * 0.0133 * m], 1, 0.0013, 0.0013, o, Color(k / 16.0, 1.0, 0), 3.0)
	# the small stone on the band under it
	var y := UP * 0.5
	var lean := (o - u * FLARE).normalized()
	_oval(b, _at(k, 0.0, y, 0.0014), s, s.cross(lean) * -1.0, lean, 0.0056, 0.0056, 0.0030, 8, k, 0.0, 5.0, false)


# ---------------- lace and grains ----------------

# The strip between the rails; the shader cuts the twisted wires out of it. UV.x round the ring; UV2.x its height.
static func _lace(b) -> void:
	var rows := []
	var uvs := []
	for i in 2:
		var row := []
		var uvr := []
		for j in 57:
			row.append(C.radial(PI * 0.5 + TAU * j / 56.0) * (R + FLARE * UP * i) + Vector3(0, UP * i, 0))
			uvr.append(Vector2(j / 56.0, i))
		rows.append(row)
		uvs.append(uvr)
	b.group()
	b.paint(Color.BLACK, 0.0)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0, p.z), false, uvs)


# A round grain or pearl: one square that always faces you, shaded as a ball.
static func _ball(b, p: Vector3, r: float, part: float, k: int, swings := 0.0) -> void:
	b.group()
	b.paint(Color(k / 16.0, swings, K.hash1(b.v.size() * 0.73)), part)
	var v := []
	for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
		v.append(b.add(p, c, Vector2(r, 0)))
	b.idx.append_array([v[0], v[1], v[2], v[0], v[2], v[3]])


static func _grains(b, k: int) -> void:
	var h := _tall(k)
	var w := PI * R / N * 1.03
	var m := _size(k)
	var at := func(x: float, y: float) -> Vector3: return _at(k, x * w, UP + y * h)
	# pearls: on the point (over a gold collar), and a seed pearl on the pin beside
	_ball(b, at.call(0.0, 1.0), 0.0031, 1.0, k)
	_ball(b, at.call(0.0, 1.0) + Vector3(0, 0.0066, 0), 0.0058 * lerpf(0.9, 1.08, (m - 0.82) / 0.3), 2.0, k)
	_ball(b, _at(k + 0.5, 0.0, UP + _tall(k + 0.5) * 0.36 + 0.0024), 0.0035, 2.0, k)
	# gold: where the arch's sides meet over the hook, at every scroll's heart and where scrolls leave their wire
	_ball(b, at.call(0.0, 0.83), 0.0030, 1.0, k)
	_ball(b, at.call(0.0, 0.035), 0.0028, 1.0, k)
	for sd: float in [1.0, -1.0]:
		_ball(b, at.call(0.47 * sd, 0.265), 0.0023, 1.0, k)
		_ball(b, at.call(0.735 * sd, 0.60), 0.0023, 1.0, k)
		_ball(b, at.call(0.37 * sd, 0.605), 0.0024, 1.0, k)
		_ball(b, at.call(0.945 * sd, 0.02), 0.0026, 1.0, k)
	# on the stone's setting: four claws and the drop under it
	var hook := _hook(k)
	var s := -C.around(_angle(k))
	var mid := hook - Vector3(0, 0.0218 * m, 0)
	for g: float in [0.7, PI - 0.7, PI + 0.7, -0.7]:
		_ball(b, mid + s * cos(g) * 0.0098 * m + Vector3(0, sin(g) * 0.0130 * m, 0) + C.radial(_angle(k)) * 0.0012, 0.0019, 1.0, k, 1.0)
	_ball(b, mid - Vector3(0, 0.0158 * m, 0), 0.0027, 1.0, k, 1.0)
	# a ring of grains round the small stone on the band
	var lean := (C.radial(_angle(k)) - Vector3(0, FLARE, 0)).normalized()
	var u := (Vector3.UP - lean * lean.y).normalized()
	for i in 10:
		var g := TAU * i / 10.0
		_ball(b, _at(k, 0.0, UP * 0.5, 0.0014) + (s * cos(g) + u * sin(g)) * 0.0066, 0.0015, 1.0, k)
	# and one between every two of them
	_ball(b, _at(k + 0.5, 0.0, UP * 0.5, 0.001), 0.0028, 2.0, k)


# ---------------- shaders ----------------

# How the stones hang: each swings a hair from its hook. And whose turn it is to flash (0..1).
const SWING := """
vec3 turn(vec3 v, vec3 ax, float a) { return v * cos(a) + cross(ax, v) * sin(a) + ax * dot(ax, v) * (1.0 - cos(a)); }
void swing(inout vec3 v, inout vec3 n, int k) {
	float a = 1.5707963 + TAU * float(k) / 14.0;
	vec3 o = vec3(cos(a), 0.0, sin(a));
	vec3 s = vec3(-sin(a), 0.0, cos(a));
	float p = rnd(ivec3(k, 3, 1)) * TAU;
	float a1 = 0.05 * sin(TIME * TAU / 4.8 + p);
	float a2 = 0.085 * sin(TIME * TAU / (k % 2 == 0 ? 6.0 : 7.2) + p * 2.0);
	v = HOOK[k] + turn(turn(v - HOOK[k], s, a1), o, a2);
	n = turn(turn(n, s, a1), o, a2);
}
float turn_of(int k) {
	// (five steps on each time, so the flashes hop round the ring)
	float x = fract(TIME / 15.0 - float((k * 5) % 14) / 14.0);
	return smoothstep(0.0, 0.07, x) * smoothstep(0.2, 0.07, x);
}
// how big one pixel is out there, in this crown's own units
float pixel(vec3 v, mat4 mv, mat4 proj, vec2 view) { return -(mv * vec4(v, 1.0)).z * 2.0 / (proj[1][1] * view.y * length(mv[0].xyz)); }
"""

const FLASH_AT := """
	int k = int(vc.r * 16.0 + 0.5);
	vec3 nn = vec3(0.0, 1.0, 0.0);
	swing(VERTEX, nn, k);
"""

const GOLD := """
uniform vec3 deep; uniform vec3 mid; uniform vec3 bright; uniform vec3 white; uniform vec3 dark;
varying vec3 look;
varying float flash;
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	int k = int(vc.r * 16.0 + 0.5);
	flash = turn_of(k);
	if (vc.g > 0.5) { swing(VERTEX, NORMAL, k); }
	look = vec3(0.0);
	if (pt > 4.5) {
		// from the stone to the eye: across it, up it, out of it
		float a = 1.5707963 + TAU * float(k) / 14.0;
		vec3 e = normalize((inverse(MODEL_MATRIX) * INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz - VERTEX);
		look = vec3(dot(e, vec3(sin(a), 0.0, -cos(a))), e.y, dot(e, vec3(cos(a), 0.0, sin(a))));
	} else {
		// far off a wire is never thinner than most of a pixel: that is what makes fine wire flicker
		float r = pt > 0.5 && pt < 2.5 ? 0.0027 : UV2.y;
		VERTEX += NORMAL * clamp(0.42 * pixel(VERTEX, MODELVIEW_MATRIX, PROJECTION_MATRIX, VIEWPORT_SIZE) - r, 0.0, 0.0014);
	}
}
void fragment() {
	vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
	if (pt > 4.5) {
		// a sapphire. What you see in it is its back facets, which slide as you move: kites round the middle, each
		// showing its own piece of the room.
		vec2 q = UV - look.xy / max(abs(look.z), 0.45) * 0.34 * (1.0 - UV2.x * 0.3);
		float n = 10.0;
		float ang = atan(q.y, q.x) / TAU * n + 0.25;
		float tri = abs(fract(ang) - 0.5) * 2.0;
		float d = length(q);
		float zone = step(0.26 + 0.2 * tri, d) + step(0.52 + 0.24 * (1.0 - tri), d);
		float sect = floor(zone > 0.5 && zone < 1.5 ? ang + 0.5 : ang);
		int k = int(vc.r * 16.0 + 0.5);
		float id = rnd(ivec3(int(sect) + 20, int(zone), k * 3 + int(UV2.x + 0.5)));
		float room = 0.5 + 0.5 * sin(id * 40.0 + dot(look, vec3(6.0, 7.0, 4.0)) + TIME * TAU / 20.0 + (UV.x + UV.y) * 0.8);
		// the facet's own surface, over that
		float top = n3(rr * 2.4 + vc.b * 17.0);
		float lit = room * 0.62 + top * 0.38;
		vec3 c = mix(deep, mid, smoothstep(0.14, 0.52, lit));
		c = mix(c, bright, smoothstep(0.58, 0.8, lit));
		c = mix(c, white, 0.9 * smoothstep(0.8, 0.93, lit));
		// paler where the light comes through low down in it
		c = mix(c, bright, 0.28 * smoothstep(0.2, -0.9, UV.y) * (1.0 - smoothstep(0.7, 1.0, length(UV))));
		float sky = pow(clamp(rr.y, 0.0, 1.0), 3.0);
		c = mix(c, white, 0.45 * sky);
		float hit = flash * smoothstep(0.25, 0.8, room);
		ALBEDO = lin(c) * 0.62;
		EMISSION = lin(c) * 0.34 + lin(mix(bright, white, room)) * hit * 0.42;
		METALLIC = 0.0;
		ROUGHNESS = 0.12;
		SPECULAR = 0.6;
	} else {
		float h = 0.0;
		float gr = 0.0;
		float hi = 0.0;
		if (pt < 0.5) {
			// the arches: two strands twisted together
			float tw = UV2.x / 0.0052 + UV.x;
			float far = clamp(1.6 - fwidth(tw) * 2.4, 0.0, 1.0);
			float cord = abs(sin(tw * PI));
			h = cord * 0.0006 * far;
			gr = mix(0.14, pow(abs(1.0 - cord), 2.0) * 0.55, far);
			hi = cord * 0.2 * far;
		} else if (pt < 1.5) {
			// the lower rail: a rope of three
			float tw = UV.x * 150.0 + UV.y * 3.0;
			float far = clamp(1.6 - fwidth(tw) * 2.2, 0.0, 1.0);
			float cord = abs(sin(tw * PI));
			h = cord * 0.0010 * far;
			gr = mix(0.2, pow(max(1.0 - cord, 0.0), 1.6) * 0.75, far);
		} else if (pt < 2.5) {
			// the upper rail: a row of beads on its outside and its inside, plain between
			float bk = UV.x * 260.0;
			float far = clamp(1.6 - fwidth(bk) * 2.2, 0.0, 1.0);
			float ph = abs(fract(UV.y * 2.0 + 0.5) - 0.5) * 4.0;
			vec2 e = vec2((fract(bk) - 0.5) * 2.1, ph * 1.05);
			float bead = sqrt(max(1.0 - dot(e, e), 0.0));
			h = bead * 0.0011 * far;
			gr = mix(0.15, smoothstep(1.35, 0.9, ph) * (1.0 - smoothstep(0.0, 0.5, bead)) * 0.85, far);
			hi = bead * 0.25 * far;
		} else {
			// scrolls and settings: drawn wire, lightly planished
			h = n3(rp * 420.0) * 0.00025;
			hi = 0.12;
		}
		NORMAL = relief(VERTEX, NORMAL, h);
		rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		float old = n3(rp * 55.0) * 0.55 + n3(rp * 150.0) * 0.45;
		vec3 c = gilt(rr);
		c = mix(c, vec3(0.62, 0.36, 0.10), 0.35 * smoothstep(0.52, 0.32, old));
		c = mix(c, vec3(1.0, 0.95, 0.72), hi);
		c = mix(c, dark, gr * 0.75);
		ALBEDO = lin(c);
		METALLIC = 0.35 * (1.0 - gr);
		ROUGHNESS = 0.30;
		EMISSION = lin(c) * 0.15;
	}
}
"""

const LACE := """
uniform vec3 dark; uniform vec3 pearl; uniform vec3 rose; uniform vec3 sea;
varying vec3 along;
varying vec3 upward;
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	along = vec3(1.0, 0.0, 0.0);
	upward = vec3(0.0, 1.0, 0.0);
	if (pt < 0.5) {
		along = MODELVIEW_NORMAL_MATRIX * normalize(vec3(-rp.z, 0.0, rp.x));
		upward = MODELVIEW_NORMAL_MATRIX * vec3(0.0, 1.0, 0.0);
	} else {
		vec3 nn = vec3(0.0, 1.0, 0.0);
		if (vc.g > 0.5) { swing(VERTEX, nn, int(vc.r * 16.0 + 0.5)); }
		mat3 inv = inverse(mat3(MODEL_MATRIX));
		vec3 right = normalize(inv * INV_VIEW_MATRIX[0].xyz);
		vec3 up = normalize(inv * INV_VIEW_MATRIX[1].xyz);
		vec3 eye = normalize((inverse(MODEL_MATRIX) * INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz - VERTEX);
		float r = max(UV2.x, 0.45 * pixel(VERTEX, MODELVIEW_MATRIX, PROJECTION_MATRIX, VIEWPORT_SIZE));
		VERTEX += (right * (UV.x - 0.5) + up * (UV.y - 0.5)) * 2.2 * r + eye * r * 0.9;
		NORMAL = eye;
	}
}
void fragment() {
	float cover = 1.0;
	vec3 c;
	float gr = 0.0;
	ROUGHNESS = 0.30;
	METALLIC = 0.35;
	if (pt < 0.5) {
		// two wires wound round each other all the way round, a third running straight through the eyes they make
		float x = UV.x * TAU * 0.1545;
		float y = (UV.y - 0.5) * 0.0178;
		float w = TAU * 0.1545 / 42.0;
		float ph = UV.x * 42.0 * TAU;
		vec2 px = vec2(fwidth(x), fwidth(y));
		float one = max(length(px) * 0.75, 0.00001);
		float best = -9.0;
		float over = 1.0;
		vec2 lean = vec2(0.0);
		for (int i = 0; i < 3; i++) {
			float sg = i == 0 ? 1.0 : -1.0;
			float hw = i == 2 ? 0.0008 : 0.00125;
			float amp = i == 2 ? 0.0 : 0.0052;
			float slope = sg * amp * cos(ph) * TAU / w;
			float cs = 1.0 / sqrt(1.0 + slope * slope);
			float d = (y - sg * amp * sin(ph)) * cs;
			float q = d / hw;
			float on = clamp((hw - abs(d)) / one + 0.5, 0.0, 1.0) * clamp(2.0 * hw / one, 0.4, 1.0);
			float z = sqrt(max(1.0 - q * q, 0.0)) + (i == 2 ? -0.6 : sg * 0.8 * cos(ph));
			if (on > 0.02 && z > best) {
				best = z;
				lean = vec2(-slope, 1.0) * cs * clamp(q, -0.95, 0.95);
			}
			over = min(over, 1.0 - on);
		}
		cover = 1.0 - over;
		vec3 base = normalize(NORMAL);
		NORMAL = normalize(base * sqrt(max(1.0 - dot(lean, lean), 0.05)) + normalize(along) * lean.x + normalize(upward) * lean.y);
		gr = 0.45 * smoothstep(0.5, 1.0, length(lean));
		c = mix(gilt(mirror(INV_VIEW_MATRIX, VIEW, NORMAL)), dark, gr);
	} else {
		vec2 e = (UV - 0.5) * 2.2;
		float d = length(e);
		cover = clamp((1.0 - d) / max(fwidth(d), 0.0001) + 0.5, 0.0, 1.0);
		vec3 n = normalize(vec3(e, sqrt(max(1.0 - d * d, 0.02))));
		NORMAL = n;
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, n);
		if (pt < 1.5) {
			c = gilt(rr);
			c = mix(c, vec3(1.0, 0.95, 0.72), 0.12);
			c = mix(c, dark, 0.5 * smoothstep(0.72, 1.0, d));
		} else {
			// a pearl: cream, rose toward one side and sea-green toward the other, a soft window of sky and a dim band under it
			vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
			c = pearl * (0.70 + 0.24 * smoothstep(-0.8, 0.7, wn.y));
			c = mix(c, rose, 0.6 * smoothstep(0.35, 0.95, d) * smoothstep(-0.2, 0.7, n.x + 0.3 * vc.b));
			c = mix(c, sea, 0.6 * smoothstep(0.35, 0.95, d) * smoothstep(-0.2, 0.7, -n.x));
			c *= 1.0 - 0.09 * smoothstep(0.55, 0.0, abs(rr.y + 0.15));
			c = mix(c, vec3(1.0), 0.7 * smoothstep(0.7, 0.92, rr.y));
			METALLIC = 0.0;
			ROUGHNESS = 0.26;
		}
	}
	ALBEDO = lin(c) * (pt > 1.5 ? 0.86 : 1.0);
	EMISSION = lin(c) * (pt > 1.5 ? 0.10 : 0.15);
	ALPHA = cover;
	ALPHA_SCISSOR_THRESHOLD = 0.02;
	ALPHA_ANTIALIASING_EDGE = 0.5;
	ALPHA_TEXTURE_COORDINATE = UV * 0.001;
}
"""
