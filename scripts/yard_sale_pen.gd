# The pen the yard-sale structures (everything_must_go_pieces.gd) are drawn with: beach_pieces_kit.gd's, with prices (its alphabet has no figures),
# lapped siding with openings, a price tag, a shingled roof, and nylon that dances in a blower's wind. No random numbers but its own seeds.
extends "res://scripts/beach_pieces_kit.gd"

# What the neon alphabet (NS.ABC) lacks, drawn the same way: [width, [[closed, how round, [[u, v, own roundness?], ...]], ...]]
const FIGURES := {
	"0": [0.58, [[true, 0.29, [[0, 0], [0, 1], [0.58, 1], [0.58, 0]]]]],
	"1": [0.26, [[false, 0.02, [[0, 0.74], [0.22, 1], [0.22, 0]]]]],
	"2": [0.56, [[false, 0.2, [[0, 0.74], [0, 1, 0.27], [0.54, 1, 0.27], [0.54, 0.56, 0.2], [0, 0, 0.03], [0.56, 0]]]]],
	"3": [0.56, [[false, 0.2, [[0, 0.8], [0, 1, 0.24], [0.5, 1, 0.24], [0.5, 0.54, 0.2], [0.2, 0.54, 0.01], [0.55, 0.54, 0.24], [0.55, 0, 0.26], [0, 0, 0.26], [0, 0.2]]]]],
	"4": [0.62, [[false, 0.03, [[0.45, 0], [0.45, 1], [0, 0.28], [0.62, 0.28]]]]],
	"5": [0.56, [[false, 0.2, [[0.5, 1], [0.07, 1, 0.03], [0.04, 0.55, 0.03], [0.56, 0.62, 0.26], [0.56, 0, 0.28], [0, 0, 0.26], [0, 0.2]]]]],
	"6": [0.56, [[true, 0.27, [[0, 0], [0, 0.56], [0.56, 0.56], [0.56, 0]]], [false, 0.3, [[0, 0.3], [0.02, 0.86, 0.4], [0.46, 1]]]]],
	"7": [0.54, [[false, 0.03, [[0, 1], [0.54, 1], [0.16, 0]]]]],
	"8": [0.56, [[true, 0.22, [[0.05, 0.54], [0.05, 1], [0.51, 1], [0.51, 0.54]]], [true, 0.26, [[0, 0], [0, 0.54], [0.56, 0.54], [0.56, 0]]]]],
	"9": [0.56, [[true, 0.27, [[0, 0.44], [0, 1], [0.56, 1], [0.56, 0.44]]], [false, 0.3, [[0.56, 0.7], [0.54, 0.14, 0.4], [0.1, 0]]]]],
	",": [0.12, [[false, 0.0, [[0.1, 0.07], [0.0, -0.17]]]]], "/": [0.4, [[false, 0.0, [[0, -0.05], [0.4, 1.05]]]]],
	">": [0.46, [[false, 0.03, [[0, 0.84], [0.46, 0.46], [0, 0.08]]]]], "<": [0.46, [[false, 0.03, [[0.46, 0.84], [0, 0.46], [0.46, 0.08]]]]],
	"$": [0.58, [[false, 0.25, [[0.54, 0.77], [0.54, 1], [0, 1], [0, 0.52, 0.23], [0.58, 0.52, 0.23], [0.58, 0], [0, 0], [0, 0.23]]], [false, 0.0, [[0.29, 1.16], [0.29, -0.16]]]]]}

var roof := Buf.new()      # shingles: house_kit.gd's shader lays them out by itself
var nylon := Buf.new()     # the tube man (NYLON below)
var shingle := 402         # house_kit.gd SHAKES

static var _nylon: ShaderMaterial


static func glyph(ch: String) -> Array:
	return FIGURES[ch] if FIGURES.has(ch) else NS.ABC[ch]


# As the kit's own words(), figures and all; o: weight, gap, wide, first, bounce, cols, sub, raise, shadow, fit (the most metres the line may be long).
func words(text: String, on: Callable, height: float, col: Color, o := {}) -> float:
	var wt: float = o.get("weight", 0.2)
	var gap: float = o.get("gap", 0.2)
	var wide: float = o.get("wide", 1.0)
	var bounce: float = o.get("bounce", 0.0)
	var u := 0.0
	var set := []
	for i in text.length():
		var w: float = (0.1 if text[i] == "." else float(glyph(text[i])[0])) * wide
		set.append([text[i], u, w])
		u += w + (gap if i < text.length() - 1 else 0.0)
	if o.has("fit") and u * height > float(o["fit"]):
		height = float(o["fit"]) / u
	var cols: Array = o.get("cols", [col])
	var sub: int = o.get("sub", S.GLOSS)
	var passes := []
	if o.has("shadow"):
		passes.append([Vector2(o["shadow"][1], o["shadow"][2]), o["shadow"][0], 0.0, 0.0])
	passes.append([Vector2.ZERO, null, float(o.get("raise", 0.0)), 0.0016 if o.has("shadow") else 0.0])
	for ps: Array in passes:
		var nr := 0
		for i in set.size():
			var e: Array = set[i]
			if e[0] == " ":
				continue
			var cc: Color = ps[1] if ps[1] != null else cols[nr % cols.size()]
			nr += 1
			var tilt := bounce * (h(i, 7) - 0.5) * 0.24
			var lift := bounce * (h(i, 3) - 0.5) * 0.13
			var mid := Vector2(float(e[2]) * 0.5, 0.5)
			var sn := 0
			for s: Array in ([[true, 0.0, [[0.0, -0.02], [0.0, 0.1], [0.1, 0.1], [0.1, -0.02]]]] if e[0] == "." else glyph(e[0])[1]):
				var pts := []
				for q: Array in s[2]:
					var x := [float(q[0]) * wide, float(q[1])]
					if q.size() > 2:
						x.append(q[2])
					pts.append(x)
				var out := PackedVector2Array()
				for q in NS.thinned(NS.fillet(pts, s[0], s[1]), 0.012 if height > 0.3 else (0.02 if height > 0.13 else 0.03), s[0]):
					out.append((((q - mid).rotated(tilt) + mid) + Vector2(float(e[1]) - u * 0.5, lift)) * height + (ps[0] as Vector2))
				_stroke(out, s[0], wt * height * (0.55 if e[0] == "." else 1.0), ps[2], float(ps[3]) + sn * 0.0013, on, cc, sub)
				sn += 1
	return u * height


# The same, printed on cloth: in the cloth's own two-sided material, and as still as the place on it.
func printed(text: String, on: Callable, height: float, col: Color, o := {}) -> void:
	var was := solid
	var n := cloth.v.size()
	solid = cloth
	words(text, on, height, col, o)
	solid = was
	for i in range(n, cloth.v.size()):
		cloth.c[i].a = 0.0
		cloth.uv2[i] = Vector2.ONE


# ---------------------------------------------------------------- walls

# What is left of the rectangle u0..u1, y0..y1 once `holes` ([u0, u1, y0, y1], ...) are cut out: rectangles, side by side.
static func cut(u0: float, u1: float, y0: float, y1: float, holes: Array) -> Array:
	var ys := [y0, y1]
	for e: Array in holes:
		for y: float in [e[2], e[3]]:
			if y > y0 + 0.001 and y < y1 - 0.001 and not ys.has(y):
				ys.append(y)
	ys.sort()
	var out := []
	for i in ys.size() - 1:
		var my: float = (ys[i] + ys[i + 1]) * 0.5
		for r: Array in _spans(u0, u1, my, holes):
			out.append([r[0], r[1], ys[i], ys[i + 1]])
	return out


static func _spans(u0: float, u1: float, y: float, holes: Array) -> Array:
	var spans := [[u0, u1]]
	for e: Array in holes:
		if y <= e[2] or y >= e[3]:
			continue
		var next := []
		for s: Array in spans:
			if e[1] <= s[0] or e[0] >= s[1]:
				next.append(s)
				continue
			if e[0] > s[0] + 0.01:
				next.append([s[0], e[0]])
			if e[1] < s[1] - 0.01:
				next.append([e[1], s[1]])
		spans = next
	return spans


# Lapped boards up a wall: f(u, y, w) says where a place of the wall is (w out of it), `along` and `out` which way it runs and looks. Each board's
# foot stands off over the head of the one below. Its courses are `step` high from y0.
func siding(f: Callable, along: Vector3, out: Vector3, u0: float, u1: float, y0: float, y1: float, step: float, holes: Array, col: Color) -> void:
	var n := roundi((y1 - y0) / step)
	for i in n:
		var y := y0 + step * (i + 0.5)
		for s: Array in _spans(u0, u1, y, holes):
			var tilt := Basis(along, 0.055)
			if (tilt * Vector3.UP).dot(out) > 0.0:
				tilt = Basis(along, -0.055)
			var b := Basis(along, tilt * out, along.cross(tilt * out).normalized())
			var c: Color = col.darkened(0.05 * h(i, int(s[0] * 10.0) + 3))
			board(f.call((s[0] + s[1]) * 0.5, y, 0.012), Vector3(s[1] - s[0], 0.018, step + 0.012), b, c, S.PAINT, 0.004)


# ---------------------------------------------------------------- a price tag: card with its corners cut, an eyelet, a loop of string

# Lying in xf's x and y, its hole at the origin, hanging down; both sides say `text`. s: how wide.
func tag(text: String, xf: Transform3D, s: float, card: Color, ink: Color, string := 0.0) -> void:
	var o := PackedVector2Array([Vector2(-0.20, 0.16), Vector2(0.20, 0.16), Vector2(0.5, -0.10), Vector2(0.5, -0.86), Vector2(-0.5, -0.86), Vector2(-0.5, -0.10)])
	for i in o.size():
		o[i] *= s
	plate(o, 0.012, xf, card, S.GLOSS)
	for z: float in [1.0, -1.0]:
		var f := xf * Transform3D(Basis(Vector3.UP, 0.0 if z > 0 else PI), Vector3.ZERO)
		var ring := PackedVector2Array()
		for i in 10:
			ring.append(Vector2.from_angle(TAU * i / 10.0) * 0.062 * s)
		_stroke(ring, true, 0.045 * s, 0.0, 0.0, flat(f * Transform3D(Basis(), Vector3(0, 0, 0.0072))), Color(0.72, 0.42, 0.22), S.GLOSS)
		words(text, flat(f * Transform3D(Basis(), Vector3(0, -0.70 * s, 0.0072))), 0.46 * s, ink, {"weight": 0.23, "gap": 0.2, "bounce": 0.35, "fit": 0.82 * s})
	if string > 0.0:
		for sx: float in [-1.0, 1.0]:
			tube([xf * Vector3(0, 0, 0.004 * sx), xf * Vector3(0, string * 0.55, 0.012 * sx), xf * Vector3(0.0, string, 0.0)], 0.0035, 4, Color(0.86, 0.80, 0.66), S.ROPE, 0)


# ---------------------------------------------------------------- the roof

# A roof slab: its four top corners in order round it, `thick` down; the top is shingles, the rest painted board. Solid.
func slab(pts: Array, thick: float, col: Color, trim: Color) -> void:
	var nn: Vector3 = ((pts[1] as Vector3) - pts[0]).cross((pts[2] as Vector3) - pts[0]).normalized()
	if nn.y < 0.0:
		nn = -nn
	var ids := []
	for p: Vector3 in pts:
		ids.append(roof.add(at * p, (at.basis * nn).normalized(), a(col.srgb_to_linear(), 1.0), Vector2(p.x, p.z), Vector2.ZERO))
	roof.quad(ids[0], ids[1], ids[2], ids[3])
	var id := Vector2(S.WOOD, num())
	var low := []
	for p: Vector3 in pts:
		low.append(solid.add(at * (p - nn * thick), (at.basis * -nn).normalized(), a(Color(0.70, 0.58, 0.42), 1.0), Vector2(p.z, p.x), id))
	solid.quad(low[0], low[1], low[2], low[3])
	var all := []
	for i in 4:
		var p: Vector3 = pts[i]
		var q: Vector3 = pts[(i + 1) % 4]
		var out := (q - p).cross(nn).normalized()
		if out.dot((p + q) * 0.5 - ((pts[0] as Vector3) + pts[2]) * 0.5) < 0.0:
			out = -out
		var r := []
		for e: Array in [[p, 0.0], [q, 0.0], [q, thick], [p, thick]]:
			r.append(solid.add(at * ((e[0] as Vector3) - nn * float(e[1])), (at.basis * out).normalized(), a(trim, 1.0), Vector2(p.distance_to(e[0]), e[1]), Vector2(S.PAINT, id.y)))
		solid.quad(r[0], r[1], r[2], r[3])
		all.append_array([p, p - nn * thick])
	hull(all)


# ---------------------------------------------------------------- nylon in the wind

const NYLON := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// The tube man: he hangs in a blower's wind, by the clock and by where he stands, and never by who is near. UV.y: how high an arm's
// shoulder is.
// UV2: x how far out along an arm (0: the body), y which arm.
varying vec3 lp;
float ph(mat4 m) { return m[3].x * 1.7 + m[3].z * 2.3; }
vec2 sway(float y, float t) {
	float k = max(y - 0.55, 0.0);
	float gust = 0.72 + 0.28 * sin(t * 0.43);
	return vec2((0.62 * sin(t * 1.9 - y * 0.78) + 0.38 * sin(t * 3.3 - y * 1.45 + 1.0)) * 0.052 * k * k * gust, 0.030 * k * k * sin(t * 1.45 - y * 0.62 + 1.7));
}
void vertex() {
	lp = VERTEX;
	float round_him = atan(VERTEX.x, VERTEX.z + 0.0001);
	float t = TIME * 1.15 + ph(MODEL_MATRIX);
	vec3 p = VERTEX;
	float s = UV2.x;
	float lift = 0.0; float slope = 0.0;
	if (s > 0.0) {   // an arm, thrown up and down from its shoulder, the hand late
		float w = 0.75 * sin(t * 2.7 - s * 1.5 + UV2.y * 1.3) + 0.35;
		lift = pow(max(s, 0.0), 1.25) * w;
		p.y += lift;
		p.x -= UV2.y * 0.22 * lift * lift / (s + 0.3);
	}
	float base = s > 0.0 ? UV.y : VERTEX.y;
	vec2 d = sway(base, t);
	vec2 e = (sway(base + 0.05, t) - d) / 0.05;
	p.x += d.x; p.z += d.y;
	p.y -= 0.42 * dot(d, d) / max(base, 1.0);
	float flap = 0.014 * sin(t * 13.0 - base * 7.0 + round_him * 2.0) * smoothstep(0.4, 1.4, base);
	p += NORMAL * flap;
	NORMAL = normalize(vec3(NORMAL.x, NORMAL.y - NORMAL.x * e.x - NORMAL.z * e.y, NORMAL.z));
	VERTEX = p;
}
void fragment() {
	vec3 c = COLOR.rgb;
	float crease = 0.5 + 0.5 * sin(lp.y * 31.0 + 2.0 * sin(lp.x * 15.0 + lp.y * 3.0));
	c *= 0.93 + 0.09 * crease * COLOR.a;
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2)) * mix(0.72, 0.64, smoothstep(0.45, 0.85, min(c.r, min(c.g, c.b))));   // (white nylon in the sun must not glow; at an edge a colour can come in a hair under 0, whose power is no number)
	BACKLIGHT = ALBEDO * 0.12;
	ROUGHNESS = 0.7; SPECULAR = 0.2;
}
"""


static func nylon_material() -> ShaderMaterial:
	if _nylon == null:
		_nylon = ShaderMaterial.new()
		_nylon.shader = load("res://scripts/shader_ahead.gd").of(NYLON)
	return _nylon


func mesh() -> ArrayMesh:
	var m := super.mesh()
	if not roof.ix.is_empty():
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, roof.arrays())
		m.surface_set_material(m.get_surface_count() - 1, load("res://scripts/house_kit.gd").material(shingle, load("res://scripts/graphics.gd").quality <= 0))
	if not nylon.ix.is_empty():
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, nylon.arrays())
		m.surface_set_material(m.get_surface_count() - 1, nylon_material())
		m.custom_aabb = m.get_aabb().grow(2.2)
	return m
