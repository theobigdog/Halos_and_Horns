# The halo of the old painted icons: a disc of hammered gold standing upright behind the head. In front, a wreath of burnished
# petals with punched dots round each, a ring of red enamel, a band of small blue glass tiles, and a gold rope for a rim with
# twelve blue and red stones set in it. The back is worked as well: twelve ribs from a rosette, a chased leaf between each two,
# and rivets. The gold leaf is worn through to its red clay in places.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "angel"
const CROWN := "halo_icon"
const CROWN_LABEL := "Gold icon disc"

# The disc stands in the xy plane, its front to +z. (Measures in meters, on a plain head; wide hair gets a bigger one.)
const ROPE := 0.187            # the rope's middle; it is 0.0078 thick
const TWISTS := 84             # its strands' turns round the rim
const DISH := 0.0125           # how far the rim stands forward of the middle
const THICK := 0.0044

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "IconHalo"
	n.set_meta("behind", true)   # (a head may need it further back: Characters.tilt_crown, crown_behind)
	var disc := Node3D.new()
	disc.name = "Disc"
	n.add_child(disc)
	# Its middle a little over the middle of the head, so it shows well over the top; wider for wide hair.
	var h := C.head(hull)
	var mid := h["centre"] as Vector3
	mid.y += 0.047
	var wide := 0.0
	for p in hull:
		if p.y > mid.y - 0.12:
			wide = maxf(wide, absf(p.x - mid.x))
	var s := clampf((wide + 0.078) / 0.195, 1.0, 1.13)
	# As close behind the head as its hair or hood lets it: every point of the head is asked how far back the disc has to be there.
	var back := INF
	for p in hull:
		var r := Vector2(p.x - mid.x, p.y - mid.y).length() / s
		if r < 0.205:
			back = minf(back, p.z - (front(r) + (0.012 if r > 0.17 else 0.004)) * s)
	if back == INF:
		back = -0.14
	back -= 0.013
	# A pointed hood goes straight up behind, and its tail hangs down the back where no point of the hull says so: room for it.
	var peak := 0.0
	for p in hull:
		if p.y > float(h["top"]) - 0.03:
			peak = minf(peak, p.z)
	if peak - back < 0.043:
		back -= 0.03
	disc.position = Vector3(mid.x, mid.y, back)
	disc.scale = Vector3.ONE * s
	C.put(disc, "Gold", _mesh("gold"), C.mat("icon_gold", GOLD, {"clay": "#8e3018", "dark": "#3a1e06", "red": "#c81226"}))
	C.put(disc, "Stones", _mesh("stones"), C.mat("icon_stones", STONES, {"red": "#d3102a", "red_deep": "#4a0210", "blue": "#1f6fe8", "blue_deep": "#07175c", "dark": "#3a1e06"}))
	return n


# How far forward the disc's face is, r from its middle: a shallow dish, open to the head.
static func front(r: float) -> float:
	return DISH * pow(r / ROPE, 2.0)


static func _out(a: float) -> Vector3:
	return Vector3(cos(a), sin(a), 0)


static func _mesh(what: String) -> ArrayMesh:
	if not _cache.has(what):
		var b = C.bag()
		if what == "gold":
			_faces(b)
			_rope(b)
			_back(b)
		else:
			for i in 12:
				_stone(b, i)
		_cache[what] = b.commit_rigid()
	return _cache[what]


# Rows of points round the disc: prof [r, z] from the middle outward or across a ridge, side 1 facing front, -1 back.
# UV.x round it (0 at his left, growing upward), UV2 [r, how far across].
static func _spun(b, prof: Array, segs: int, side: float) -> void:
	var rows := []
	var uvs := []
	var uv2s := []
	for i in prof.size():
		var row := []
		var uvr := []
		var u2r := []
		for j in segs + 1:
			row.append(_out(TAU * j / segs) * float(prof[i][0]) + Vector3(0, 0, prof[i][1]))
			uvr.append(Vector2(float(j) / segs, float(i) / (prof.size() - 1)))
			u2r.append(Vector2(prof[i][0], float(i) / (prof.size() - 1)))
		rows.append(row)
		uvs.append(uvr)
		uv2s.append(u2r)
	b.group()
	b.grid(rows, func(_p: Vector3) -> Vector3: return Vector3(0, 0, side), false, uvs, uv2s)


static func _faces(b) -> void:
	var f := []
	var g := []
	for r: float in [0.0005, 0.06, 0.1, 0.13, 0.157, 0.182]:
		f.append([r, front(r)])
	for r: float in [0.004, 0.045, 0.085, 0.12, 0.152, 0.182]:
		g.append([r, front(r) - THICK])
	b.paint(Color.WHITE, 0.0)
	_spun(b, f, 66, 1.0)
	b.paint(Color.WHITE, 1.0)
	_spun(b, g, 66, -1.0)
	# the red enamel ring: a rounded ridge
	b.paint(Color.WHITE, 2.0)
	var ridge := []
	for i in 5:
		var a := PI * i / 4.0
		ridge.append([0.1462 - cos(a) * 0.0036, front(0.1462) - 0.0006 + sin(a) * 0.0036])
	_spun(b, ridge, 72, 1.0)


# The rope: its points lie along the strands, one on each strand's back and one in each crease, so its outline is a rope's too.
static func _rope(b) -> void:
	var segs := TWISTS * 2
	var sides := 7
	var c := Vector3(0, 0, front(ROPE) - THICK * 0.5)
	var rows := []
	var uvs := []
	for i in sides + 1:
		var q := TAU * i / sides
		var row := []
		var uvr := []
		for j in segs + 1:
			var u := float(j) / segs + 3.0 * i / sides / TWISTS
			var rad := 0.0078 * (1.09 if j % 2 == 0 else 0.86)
			row.append(c + _out(TAU * u) * (ROPE + cos(q) * rad) + Vector3(0, 0, sin(q) * rad))
			uvr.append(Vector2(u, float(i) / sides))
		rows.append(row)
		uvs.append(uvr)
	b.group()
	b.paint(Color.WHITE, 3.0)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - c - Vector3(p.x, p.y, 0).normalized() * ROPE, false, uvs)


static func _back(b) -> void:
	# twelve ribs, one to each stone, from the rosette to the rim
	for k in 12:
		var a := TAU * (k + 0.0) / 12.0
		var o := _out(a)
		var t := Vector3(-o.y, o.x, 0)
		var rows := []
		var uvs := []
		var uv2s := []
		for i in 6:
			var r := lerpf(0.024, 0.181, i / 5.0)
			var w := lerpf(0.0062, 0.0036, i / 5.0)
			var row := []
			var uvr := []
			var u2r := []
			for j in 5:
				var q := PI * j / 4.0
				row.append(o * r - t * cos(q) * w + Vector3(0, 0, front(r) - THICK + 0.0005 - sin(q) * w * 0.95))
				uvr.append(Vector2(a / TAU - cos(q) * w / (TAU * r), j / 4.0))
				u2r.append(Vector2(r, j / 4.0))
			rows.append(row)
			uvs.append(uvr)
			uv2s.append(u2r)
		b.group()
		b.paint(Color.WHITE, 4.0)
		b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(0, 0, -1) + (p - o * p.dot(o)) * 20.0, false, uvs, uv2s)
	# a ring over them, halfway
	b.paint(Color.WHITE, 5.0)
	var ridge := []
	for i in 5:
		var q := PI * i / 4.0
		ridge.append([0.106 - cos(q) * 0.0042, front(0.106) - THICK + 0.0005 - sin(q) * 0.0058])
	_spun(b, ridge, 60, -1.0)
	# rivets: on every crossing, and two between each pair of ribs along the rim
	b.paint(Color.WHITE, 6.0)
	for k in 12:
		_dome(b, _out(TAU * k / 12.0) * 0.106 + Vector3(0, 0, front(0.106) - THICK - 0.0045), 0.0064, 0.0042, 8)
	for k in 24:
		var a := TAU * (floorf(k / 2.0) + (0.34 if k % 2 == 0 else 0.66)) / 12.0
		_dome(b, _out(a) * 0.1715 + Vector3(0, 0, front(0.1715) - THICK + 0.0004), 0.0044, 0.0034, 7)
	# the rosette in the middle
	b.paint(Color.WHITE, 7.0)
	_spun(b, [[0.0332, -THICK + 0.001], [0.0322, -THICK - 0.0034], [0.027, -THICK - 0.0062], [0.0155, -THICK - 0.0096], [0.0105, -THICK - 0.0098], [0.0085, -THICK - 0.0135], [0.0012, -THICK - 0.0162]], 32, -1.0)


# A rivet's round head on the back.
static func _dome(b, c: Vector3, r: float, tall: float, sides: int) -> void:
	var rows := []
	for q: Array in [[1.0, 0.0], [0.78, 0.66], [0.06, 1.0]]:
		var row := []
		for j in sides + 1:
			row.append(c + _out(TAU * j / sides) * r * float(q[0]) - Vector3(0, 0, tall * float(q[1])))
		rows.append(row)
	b.group()
	b.grid(rows, func(p: Vector3) -> Vector3: return p - c + Vector3(0, 0, 0.002))


# A round stone set right through the rim in a gold collar, so it shows from both sides. Blue and red by turns.
static func _stone(b, i: int) -> void:
	var c := _out(TAU * i / 12.0) * (ROPE + 0.0012) + Vector3(0, 0, front(ROPE) - THICK * 0.5)
	var big := 1.18 if i % 3 == 0 else 1.0
	b.group()
	b.paint(Color(i % 2, K.hash1(i * 3.7), 0), 0.0)
	b.blob(c, 6, 10, func(d: Vector3) -> Vector3: return d * Vector3(0.0099, 0.0099, 0.0126) * big)
	var rows := []
	var uvs := []
	for q: Array in [[0.0086, 0.0088], [0.0104, 0.0097], [0.0132, 0.006], [0.0132, -0.006], [0.0104, -0.0097], [0.0086, -0.0088]]:
		var row := []
		var uvr := []
		for j in 13:
			row.append(c + (_out(TAU * j / 12.0) * float(q[0]) + Vector3(0, 0, q[1])) * big)
			uvr.append(Vector2(j / 12.0, float(q[1]) / 0.0097))
		rows.append(row)
		uvs.append(uvr)
	b.group()
	b.paint(Color(0, K.hash1(i * 3.7), 0), 1.0)
	b.grid(rows, func(p: Vector3) -> Vector3:
		var o := p - c
		return Vector3(o.x, o.y, 0).normalized() * 0.6 + Vector3(0, 0, signf(o.z) * maxf(absf(o.z) - 0.0065 * big, 0.0) * 300.0), false, uvs)


# ---------------- shaders ----------------

const COMMON := """
// a line at distance d, w wide, where one pixel is e across
float cut(float d, float w, float e) { e = max(e, 0.00004); return (1.0 - smoothstep(w - e * 0.5, w + e, abs(d))) * clamp(2.2 * w / e, 0.2, 1.0); }
float marks(float u, float n, float r) { return (fract(u * n + 0.5) - 0.5) * TAU * r / n; }
"""

const STONES := COMMON + """
uniform vec3 red; uniform vec3 red_deep; uniform vec3 blue; uniform vec3 blue_deep; uniform vec3 dark;
void fragment() {
	vec3 c;
	float met = 0.0;
	float rough = 0.06;
	float glow = 0.2;
	if (pt < 0.5) {
		// a polished stone: dark where the light goes in, lit from inside on the far side of it, a small sharp window of sky
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		vec3 nw = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
		float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		vec3 lo = mix(blue_deep, red_deep, vc.r);
		vec3 hi = mix(blue, red, vc.r);
		float in_ = smoothstep(0.55, -0.75, nw.y + 0.25 * nw.x);
		c = mix(lo, hi, 0.25 + 0.75 * in_);
		c = mix(c, hi * 1.25 + 0.12, 0.5 * in_ * in_ * face);
		c *= 0.86 + 0.28 * n3(rp * 420.0);
		float sky = smoothstep(0.74, 0.86, rr.y + 0.12 * rr.x) + 0.35 * smoothstep(0.1, 0.55, rr.y) * (1.0 - face);
		c = mix(c, vec3(0.97, 0.98, 1.0), clamp(sky, 0.0, 1.0) * 0.8);
		glow = 0.22 + 0.3 * in_;
	} else {
		// its collar: a row of small beads round the edge, burnished
		float side = abs(UV.y);
		float bead = abs(fract(UV.x * 14.0) - 0.5) * 2.0;
		float on = smoothstep(0.42, 0.6, side) * (1.0 - smoothstep(0.97, 1.0, side));
		float e = fwidth(UV.x) * 14.0;
		float calm = clamp(1.5 - e * 1.6, 0.0, 1.0);
		NORMAL = relief(VERTEX, NORMAL, on * sqrt(max(1.0 - bead * bead, 0.0)) * 0.0009 * calm);
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		c = gilt(rr) * 0.98;
		c = mix(c, dark, on * smoothstep(0.72, 1.0, bead) * 0.7 * calm);
		c = mix(c, dark, 0.55 * smoothstep(0.05, 0.0, abs(side - 0.4)));
		met = 0.4;
		rough = 0.34;
		glow = 0.13;
	}
	ALBEDO = lin(c);
	METALLIC = met;
	ROUGHNESS = rough;
	SPECULAR = 0.6;
	EMISSION = lin(c) * glow;
}
"""

const GOLD := COMMON + """
uniform vec3 clay; uniform vec3 dark; uniform vec3 red;
varying vec3 along;
void vertex() {
	rp = CUSTOM0.xyz; pt = CUSTOM0.w; vc = COLOR.rgb;
	along = MODELVIEW_NORMAL_MATRIX * normalize(vec3(-rp.y, rp.x, 0.0001));
}
// hammer marks: shallow round hollows meeting in soft edges. x how deep in one, y its own number
vec2 hammer(vec2 p) {
	ivec2 i = ivec2(floor(p));
	vec2 f = fract(p);
	float near = 9.0;
	float next = 9.0;
	float who = 0.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		ivec2 g = ivec2(x, y);
		vec2 o = vec2(g) + vec2(rnd(ivec3(i + g, 1)), rnd(ivec3(i + g, 2))) * 0.8 + 0.1 - f;
		float d = dot(o, o);
		if (d < near) { next = near; near = d; who = rnd(ivec3(i + g, 3)); }
		else if (d < next) { next = d; }
	}
	return vec2(min(next - near, 0.6), who);
}
// a row of punched dots along a line: d from the line, s along it
float punch(float d, float s, float step_, float size, float e) {
	float q = (fract(s / step_) - 0.5) * step_;
	return (1.0 - smoothstep(size - e * 0.4, size + e, length(vec2(d, q)))) * clamp(1.7 * size / e, 0.0, 1.0);
}
void fragment() {
	vec2 p = rp.xy;
	float r = length(p);
	float u = UV.x;
	float e = max(length(fwidth(p)) * 0.7, 0.00004);
	float fine = clamp(1.7 - e * 900.0, 0.0, 1.0);                  // (small marks fade out far off)
	float high = 0.0;           // relief, in meters
	float hollow = 0.0;         // how dark it lies in a cut or a punch mark
	float polish = 0.0;         // burnished smooth, or left matt
	float gem = 0.0;            // glass or enamel, not gold
	vec3 glass = vec3(0.0);
	vec2 ham = hammer(p * (pt < 0.5 ? 118.0 : 84.0));
	float beat = smoothstep(0.0, 0.45, ham.x);
	if (pt < 0.5) {
		if (r < 0.1428) {
			// the wreath: 24 burnished petals with round ends, a thin dart between each two, on ground pricked all over
			float ds = marks(u, 24.0, r);
			float w = r * TAU / 48.0 * 0.76;
			float cap = 0.1235 * TAU / 48.0 * 0.76;
			float petal = r < 0.1235 ? abs(ds) - w : length(vec2(ds, (r - 0.1235) * 0.92)) - cap;
			float s = r < 0.1235 ? r : 0.1235 + atan((r - 0.1235) * 0.92, abs(ds)) * cap;
			float on = 1.0 - smoothstep(-0.0004 - e * 0.5, 0.0004 + e * 0.5, petal);
			polish = on;
			high += 0.0009 * smoothstep(0.0006, -0.0032, petal);
			hollow = max(hollow, 0.55 * (1.0 - smoothstep(0.0003, 0.0008 + e, abs(petal - 0.0003))));
			float dots = punch(petal + 0.0026, s, 0.0036, 0.00095, e);
			dots = max(dots, punch(ds, r, 0.0052, 0.0012 * smoothstep(0.04, 0.13, r), e) * step(r, 0.128));
			vec3 hx = hexes(p / 0.0029);
			dots = max(dots, (1.0 - on) * smoothstep(0.0009, 0.0018, petal) * smoothstep(0.2, 0.34, hx.z) * 0.85 * fine);
			hollow = max(hollow, dots * 0.75);
			high -= dots * 0.0006 * fine;
		} else if (r > 0.1515 && r < 0.1695) {
			// the tiles: twelve panels of two rows, each tile its own blue and set a little crooked; between the panels a punched flower
			float ds = marks(u + 1.0 / 24.0, 12.0, r);
			float half_ = 0.0322 * r / 0.1605;
			float edge = max(abs(ds) - half_, abs(r - 0.1605) - 0.0083);
			vec2 g = vec2((ds / half_ * 0.5 + 0.5) * 8.0, (r - 0.1522) / 0.0083);
			vec2 id = floor(g);
			float who = floor(fract(u + 1.0 / 24.0) * 12.0);
			ivec3 c3_ = ivec3(int(id.x), int(id.y), int(who) + 40);
			vec2 f = fract(g) - 0.5;
			float gap = max(abs(f.x + f.y * 0.12 * (rnd(c3_ + 7) - 0.5)), abs(f.y));
			float tile = (1.0 - smoothstep(0.405, 0.405 + e * 90.0, gap)) * (1.0 - smoothstep(-e * 0.4, e * 0.6, edge));
			float n = rnd(c3_);
			glass = mix(vec3(0.03, 0.10, 0.42), vec3(0.09, 0.29, 0.80), smoothstep(0.1, 0.65, n));
			glass = mix(glass, vec3(0.16, 0.55, 0.88), step(0.74, n));
			glass = mix(glass, vec3(0.27, 0.77, 0.80), step(0.91, n));
			glass *= 0.86 + 0.3 * n3(vec3(p * 420.0, 6.0));
			gem = tile;
			high += tile * (0.0008 + (f.x * (rnd(c3_ + 3) - 0.5) + f.y * (rnd(c3_ + 5) - 0.5)) * 0.0022 * fine);
			hollow = max(hollow, (1.0 - tile) * step(edge, 0.0) * 0.35);
			// the flower on the gold between
			vec2 q = vec2(marks(u, 12.0, r), r - 0.1605);
			float an = atan(q.y, q.x);
			float fl = length(q) - 0.0052 * (0.72 + 0.28 * cos(an * 6.0));
			float in_ = 1.0 - smoothstep(-e * 0.5, e * 0.5, fl);
			high += 0.0008 * smoothstep(0.0, -0.002, fl);
			hollow = max(hollow, cut(fl - 0.0006, 0.0004, e) * 0.7);
			hollow = max(hollow, (1.0 - smoothstep(0.0011, 0.0011 + e, length(q))) * 0.7);
			polish = in_;
		} else {
			// beads round the tiles, inside the rope
			float b = marks(u, 216.0, r) / (TAU * r / 216.0) * 2.0;
			float d = (r - 0.1738) / 0.0024;
			float ball = 1.0 - clamp(b * b * 1.1 + d * d, 0.0, 1.0);
			high += sqrt(ball) * 0.0016 * fine;
			hollow = max(hollow, (1.0 - smoothstep(0.0, 0.35, ball)) * step(abs(d), 1.35) * 0.7);
			polish = step(0.05, ball);
		}
		high += beat * 0.00016 * mix(1.0, 0.7, polish) * (1.0 - gem) * fine;
	} else if (pt < 1.5) {
		// the back: hammered, a leaf chased in each panel between two ribs, a line round the panel
		float ds = marks(u + 1.0 / 24.0, 12.0, r);
		float inner = step(r, 0.106);
		float t = inner > 0.5 ? clamp((r - 0.036) / 0.06, 0.0, 1.0) : clamp((r - 0.114) / 0.05, 0.0, 1.0);
		float full = inner > 0.5 ? 0.0135 : 0.0215;
		float w = full * pow(max(sin(PI * pow(t, inner > 0.5 ? 1.35 : 0.72)), 0.0), 0.85);
		float leaf = abs(ds) - w;
		float inside = step(0.001, t) * step(t, 0.999);
		high += 0.0019 * smoothstep(0.0005, -0.0075, leaf) * inside;
		float vein = abs(ds) - 0.0006;
		float side = fract((r * 1.0 - abs(ds) * 0.75) * 135.0);
		hollow = max(hollow, cut(leaf, 0.00055, e) * inside * 0.8);
		hollow = max(hollow, cut(ds, 0.0004, e) * inside * step(leaf, -0.001) * 0.7);
		hollow = max(hollow, smoothstep(0.16, 0.05, abs(side - 0.5)) * inside * step(leaf, -0.002) * smoothstep(0.0008, 0.002, abs(ds)) * 0.45 * fine);
		hollow = max(hollow, punch(leaf - 0.0032, r, 0.0042, 0.0009, e) * inside * 0.7);
		float rib = abs(marks(u, 12.0, r));
		hollow = max(hollow, 0.6 * smoothstep(0.0115, 0.005, rib));
		hollow = max(hollow, 0.6 * smoothstep(0.0105, 0.0035, abs(r - 0.106)));
		polish = smoothstep(0.0, -0.004, leaf) * inside * 0.8;
		high += beat * 0.00026 * fine;
		high -= hollow * 0.0003 * fine;
	} else if (pt < 2.5) {
		gem = 1.0;
		glass = red * (0.72 + 0.4 * n3(rp * 170.0));
	} else if (pt < 3.5) {
		// the rope's strands, each with a few threads in it
		float ph = fract(u * 84.0 - UV.y * 3.0) * 2.0 - 1.0;
		hollow = smoothstep(0.62, 0.98, abs(ph)) * 0.85;
		float thread = abs(fract(ph * 2.5) - 0.5);
		hollow = max(hollow, smoothstep(0.36, 0.5, thread) * 0.4 * fine);
		high += sqrt(max(1.0 - ph * ph, 0.0)) * 0.0016;
		polish = 0.7;
	} else if (pt < 5.5) {
		// ribs: a bright round back with a line cut along each side
		float v = UV.y;
		float len = pt < 4.5 ? r : u * TAU * 0.106;
		hollow = smoothstep(0.24, 0.05, min(v, 1.0 - v)) * 0.6;
		hollow = max(hollow, cut(abs(v - 0.5) - 0.2, 0.03, fwidth(v)) * 0.5);
		high += (n3(vec3(len * 160.0, v * 3.0, 3.0)) - 0.5) * 0.0004 * fine;
		polish = 0.8;
	} else if (pt < 6.5) {
		polish = 1.0;
		high += beat * 0.0001 * fine;
	} else {
		// the rosette: twelve petals round a button
		float pe = marks(u + 1.0 / 24.0, 12.0, r);
		float w = r * TAU / 24.0;
		float ring_ = smoothstep(0.0095, 0.0125, r) * smoothstep(0.0335, 0.0325, r);
		float tip = length(vec2(pe, max(r - 0.0262, 0.0))) - w * 0.9;
		high += smoothstep(0.0, -0.0035, tip) * 0.0016 * ring_;
		hollow = smoothstep(-0.0008, 0.0002, tip) * ring_ * 0.8;
		hollow = max(hollow, cut(r - 0.0103, 0.0007, e) * 0.8);
		polish = 0.7;
	}
	NORMAL = relief(VERTEX, NORMAL, high);
	vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
	// gold leaf: burnished gold goes from deep amber to pale as it tips, matt gold stays an even warm yellow; each hammer mark a shade of its own
	vec3 g = gilt(vec3(rr.x, rr.y * 0.8 + 0.1 + (ham.y - 0.5) * 0.34 * fine, rr.z));
	g = mix(g, mix(vec3(0.72, 0.48, 0.13), vec3(0.93, 0.72, 0.31), smoothstep(-0.5, 0.6, rr.y)), 0.5 * (1.0 - polish));
	g *= 0.95 + 0.1 * ham.y;
	// the slide of light over a disc that was turned and hammered: two bright fans, opposite each other, that swing as you
	// move round it (and a little by themselves)
	vec3 sun = normalize((VIEW_MATRIX * vec4(0.45 + 0.4 * sin(TIME * 0.22), 0.8, 0.35 * sin(TIME * 0.17), 0.0)).xyz);
	float th = dot(normalize(along), normalize(VIEW + sun));
	float fan = pow(max(1.0 - th * th, 0.0), 14.0) * 0.8 + 0.3 * pow(max(1.0 - th * th, 0.0), 90.0);
	float flat_ = pt < 1.5 ? 1.0 : 0.35;
	g = mix(g, vec3(1.0, 0.89, 0.55), clamp(fan * (0.55 + 0.15 * polish) * flat_, 0.0, 0.7));
	// the sheets of leaf overlap in faint straight seams, and are rubbed through to the red clay on the high places
	vec2 lf = mat2(vec2(0.966, 0.259), vec2(-0.259, 0.966)) * p / 0.047 + 0.2;
	lf.y += 0.37 * floor(lf.x);
	vec2 lq = abs(fract(lf) - 0.5);
	float seam = (0.5 - max(lq.x, lq.y)) * 0.047 + 0.0005 * n3(vec3(p * 300.0, 4.0));
	float sheet = rnd(ivec3(ivec2(floor(lf)), 77));
	g *= pt < 1.5 ? 0.96 + 0.08 * sheet : 1.0;
	float wear = n3(vec3(p * 34.0, pt * 3.0 + 2.0)) * 0.42 + n3(vec3(p * 120.0, pt + 9.0)) * 0.3 + n3(vec3(p * 420.0, 5.0)) * 0.28;
	wear += 0.13 * smoothstep(0.0016, 0.0, seam) * step(pt, 1.5);
	float bare = smoothstep(0.67, 0.73, wear) * 0.62 * fine;
	g = mix(g, g * vec3(0.93, 0.74, 0.55), smoothstep(0.52, 0.68, wear) * 0.6);
	g = mix(g, clay * (0.8 + 0.5 * n3(vec3(p * 500.0, 2.0))), bare);
	g = mix(g, dark, (1.0 - smoothstep(0.0001, 0.0004 + e, seam)) * 0.3 * step(pt, 1.5) * fine);
	g = mix(g, dark, clamp(hollow, 0.0, 1.0) * 0.8);
	// glass and enamel: deep color, a wet gleam
	float gleam = smoothstep(0.35, 0.8, rr.y) * 0.4 + clamp(fan, 0.0, 1.0) * 0.28;
	glass = mix(glass, vec3(0.9, 0.95, 1.0), clamp(gleam, 0.0, 0.65));
	vec3 c = mix(g, glass, gem);
	ALBEDO = lin(c);
	METALLIC = 0.25 * (1.0 - gem) * (1.0 - bare) * (1.0 - hollow);
	ROUGHNESS = mix(mix(0.58, 0.46, polish), 0.16, gem);
	SPECULAR = mix(0.32, 0.5, gem);
	EMISSION = lin(c) * mix(0.13, 0.2, gem);
}
"""
