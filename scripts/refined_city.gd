# The city's last bought-in odds and ends, rebuilt (Ted, Dec 6: "the remaining KayKit city art at the newer detail
# level"). Same catalog size and footprint as the KayKit models; refined_models.gd routes the ids in BUILDERS here.
#
# ROADS (laid by the hundred): every piece is 9 x 9 m, 0.45 m tall. The asphalt is at 0.315 m, the kerb is the
# KayKit kerb exactly (0.45 m wide, flat on top for 0.315 m at 0.45 m, a 45-degree chamfer down to the asphalt), so
# pieces still join each other, curbs.gd and ground blocks. A straight is 36 triangles (KayKit: 58). Nothing is
# painted on in geometry: the lines, the zebra, gutters, drains, manhole covers and patch repairs are all drawn by
# ROAD_SHADER from the piece's own layout (`piece`), so nothing stands proud to snag a prop (what
# Models._flatten_paint was for) and a row of tiles costs no more than the old ones. The asphalt is the AI picture
# the asphalt ground kind uses (GroundBlock.AI), laid in world metres so it runs on across every join; the kerb is
# the AI concrete, tinted to the kerb's blue-grey (curbs.gd's colours) with a joint every 1.125 m.
#   Vertex colour r says what a face is: 1 asphalt, 0 kerb, 0.5 the cut sides and bottom.
# city/road_crossing_end paints its own zebra where models.gd's _add_crosswalk puts its stripes (same places), so
# it looks right whether or not models.gd still adds them.
extends RefCounted

const RM = preload("res://scripts/refined_models.gd")
const CP = preload("res://scripts/classic_props.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const Street = preload("res://scripts/finish_street.gd")   # (the black bag, Dec 23)

const BUILDERS := {
	"city/road_straight": "_road",
	"city/road_straight_crossing": "_road",
	"city/road_corner": "_road",
	"city/road_corner_curved": "_road",
	"city/road_junction": "_road",
	"city/road_tsplit": "_road",
	"city/road_crossing_end": "_road",
	"city/box_A": "_box_a",
	"city/box_B": "_box_b",
	"city/trash_A": "_trash",
	"city/trash_B": "_trash",
	"city/trafficlight_A": "_traffic",
	"city/trafficlight_B": "_traffic",
	"city/trafficlight_C": "_traffic",
}

# ================================================================ roads

const PIECES := {"city/road_straight": 0, "city/road_straight_crossing": 1, "city/road_corner": 2,
		"city/road_corner_curved": 3, "city/road_junction": 4, "city/road_tsplit": 5, "city/road_crossing_end": 6}
const HALF := 4.5        # half the tile
const EDGE := 4.05       # where the asphalt meets the kerb's chamfer (x or z)
const TOPE := 4.185      # where the chamfer meets the kerb's flat top
const ROAD_Y := 0.315    # the asphalt (Models._flatten_paint presses 0.305..0.345 to 0.31 in the collision, as before)
const KERB_Y := 0.45
const CH := 0.135        # the chamfer, across and down

static var _mats := {}


static func _road(root: Node3D, id: String) -> void:
	var k: int = PIECES[id]
	var mesh: ArrayMesh = RM._cached("city_road_%d" % k, func() -> Array: return [_road_mesh(k)])[0]
	var mi := RM._put(root, mesh, _road_mat(k))
	mi.name = "Road"
	# (no grime overlay: it seeds its stains per piece, so every join showed as a step in the dirt. The shader
	# draws its own stains and snow in world metres instead. Creative's Colour still works: Models.tint)
	mi.set_meta("no_grime", true)


# The kerb runs of each piece: [the road-edge line (at ROAD_Y), the top edge beside it (at KERB_Y), the corners that
# close the kerb's flat top off at the tile's edge]. (x across, y = z along.)
static func _runs(k: int) -> Array:
	var runs := []
	var side := func(sx: float) -> Array:   # a straight kerb down one whole side
		return [[Vector2(sx * EDGE, -HALF), Vector2(sx * EDGE, HALF)], [Vector2(sx * TOPE, -HALF), Vector2(sx * TOPE, HALF)],
				[Vector2(sx * HALF, HALF), Vector2(sx * HALF, -HALF)]]
	var post := func(s: Vector2) -> Array:   # the kerb's corner where two roads leave: a 0.45 m square
		return [[Vector2(s.x * HALF, s.y * EDGE), Vector2(s.x * EDGE, s.y * EDGE), Vector2(s.x * EDGE, s.y * HALF)],
				[Vector2(s.x * HALF, s.y * TOPE), Vector2(s.x * TOPE, s.y * TOPE), Vector2(s.x * TOPE, s.y * HALF)],
				[Vector2(s.x * HALF, s.y * HALF)]]
	match k:
		0, 1, 6:
			runs = [side.call(1.0), side.call(-1.0)]
		2, 3:
			# the outside of the bend: down the -x side, round, along the -z side (corner: r 1.203 round
			# (-2.847, -2.847); curved: r 6.08 round (2.03, 2.03), with the kerb's top filling the corner)
			var c := -2.847 if k == 2 else 2.03
			var r := 1.203 if k == 2 else 6.08
			var n := 10 if k == 2 else 24
			var e: Array = [Vector2(-EDGE, HALF)]
			var t: Array = [Vector2(-TOPE, HALF)]
			for i in n + 1:   # (from pointing -x round to pointing -z)
				var a := PI + PI * 0.5 * i / n
				var d := Vector2(cos(a), sin(a))
				e.append(Vector2(c, c) + d * r)
				t.append(Vector2(c, c) + d * (r + CH))
			e.append(Vector2(HALF, -EDGE))
			t.append(Vector2(HALF, -TOPE))
			runs = [[e, t, [Vector2(HALF, -HALF), Vector2(-HALF, -HALF), Vector2(-HALF, HALF)]], post.call(Vector2(1, 1))]
		4:
			for s: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]:
				runs.append(post.call(s))
		5:
			runs = [side.call(-1.0), post.call(Vector2(1, -1)), post.call(Vector2(1, 1))]
	return runs


# The asphalt's outline: the edge lines of the runs joined round the tile.
static func _asphalt(k: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	match k:
		0, 1, 6:
			pts = [Vector2(-EDGE, -HALF), Vector2(EDGE, -HALF), Vector2(EDGE, HALF), Vector2(-EDGE, HALF)]
		2, 3:
			var e: Array = _runs(k)[0][0]
			for p in e:
				pts.append(p)
			pts.append_array([Vector2(HALF, EDGE), Vector2(EDGE, EDGE), Vector2(EDGE, HALF)])
		4:
			pts = [Vector2(-EDGE, -HALF), Vector2(EDGE, -HALF), Vector2(EDGE, -EDGE), Vector2(HALF, -EDGE),
					Vector2(HALF, EDGE), Vector2(EDGE, EDGE), Vector2(EDGE, HALF), Vector2(-EDGE, HALF),
					Vector2(-EDGE, EDGE), Vector2(-HALF, EDGE), Vector2(-HALF, -EDGE), Vector2(-EDGE, -EDGE)]
		5:
			pts = [Vector2(-EDGE, -HALF), Vector2(EDGE, -HALF), Vector2(EDGE, -EDGE), Vector2(HALF, -EDGE),
					Vector2(HALF, EDGE), Vector2(EDGE, EDGE), Vector2(EDGE, HALF), Vector2(-EDGE, HALF)]
	return pts


# A flat-shaded triangle facing `out`, its normal written in (SurfaceTool.generate_normals would smooth it into any
# other face that shares a corner: the big asphalt triangles came out shaded in dark wedges).
static func _ftri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color, out: Vector3) -> void:
	var n := (b - a).cross(c - a)
	if n.dot(out) > 0.0:
		var t := b
		b = c
		c = t
	n = -(b - a).cross(c - a).normalized()
	for v in [a, b, c]:
		st.set_normal(n)
		st.set_color(col)
		st.add_vertex(v)


static func _fquad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, out: Vector3) -> void:
	_ftri(st, a, b, c, col, out)
	_ftri(st, a, c, d, col, out)


static func _flat(st: SurfaceTool, poly: PackedVector2Array, y: float, col: Color, tops: Array) -> void:
	var idx := Geometry2D.triangulate_polygon(poly)
	for i in range(0, idx.size(), 3):
		var a := Vector3(poly[idx[i]].x, y, poly[idx[i]].y)
		var b := Vector3(poly[idx[i + 1]].x, y, poly[idx[i + 1]].y)
		var c := Vector3(poly[idx[i + 2]].x, y, poly[idx[i + 2]].y)
		_ftri(st, a, b, c, col, Vector3.UP)
		tops.append([a, b, c])


static func _road_mesh(k: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tops := []   # every upward face, for the cut sides round the tile
	var asph := Color(1, 0, 0)
	var kerb := Color(0, 0, 0)
	var side := Color(0.5, 0, 0)
	_flat(st, _asphalt(k), ROAD_Y, asph, tops)
	for run: Array in _runs(k):
		var e: Array = run[0]
		var t: Array = run[1]
		# the chamfer, one quad per step of the edge
		for i in e.size() - 1:
			var a := Vector3(e[i].x, ROAD_Y, e[i].y)
			var b := Vector3(e[i + 1].x, ROAD_Y, e[i + 1].y)
			var c := Vector3(t[i + 1].x, KERB_Y, t[i + 1].y)
			var d := Vector3(t[i].x, KERB_Y, t[i].y)
			var across: Vector2 = ((e[i] + e[i + 1]) - (t[i] + t[i + 1])).normalized()
			var out := Vector3(across.x, 1.0, across.y)
			_ftri(st, a, b, c, kerb, out)
			_ftri(st, a, c, d, kerb, out)
			tops.append([a, b, c])
			tops.append([a, c, d])
		# the flat top, closed off at the tile's edge
		var poly := PackedVector2Array()
		for p in t:
			poly.append(p)
		for p in run[2]:
			poly.append(p)
		_flat(st, poly, KERB_Y, kerb, tops)
	# the cut sides: every top edge lying on the tile's edge goes straight down to the ground
	for tri: Array in tops:
		for j in 3:
			var a: Vector3 = tri[j]
			var b: Vector3 = tri[(j + 1) % 3]
			var out := Vector3.ZERO
			if is_equal_approx(absf(a.x), HALF) and is_equal_approx(a.x, b.x):
				out = Vector3(signf(a.x), 0, 0)
			elif is_equal_approx(absf(a.z), HALF) and is_equal_approx(a.z, b.z):
				out = Vector3(0, 0, signf(a.z))
			if out == Vector3.ZERO or a.distance_to(b) < 0.0001:
				continue
			_fquad(st, a, b, Vector3(b.x, 0, b.z), Vector3(a.x, 0, a.z), side, out)
	_fquad(st, Vector3(-HALF, 0, -HALF), Vector3(HALF, 0, -HALF), Vector3(HALF, 0, HALF), Vector3(-HALF, 0, HALF), side, Vector3.DOWN)
	return st.commit()


static func _road_mat(k: int) -> ShaderMaterial:
	if not _mats.has(k):
		load("res://scripts/models.gd").grime_material()   # (registers the snow_cover / grime_amount globals)
		if not _mats.has("shader"):
			var sh := Shader.new()
			sh.code = ROAD_SHADER
			_mats["shader"] = sh
		var m := ShaderMaterial.new()
		m.shader = _mats["shader"]
		m.set_shader_parameter("piece", k)
		var gb = load("res://scripts/ground_block.gd")
		if gb.ai_textures:
			var dir: String = gb.AI_DIR
			m.set_shader_parameter("ai_col", load(dir + "asphalt.png"))
			m.set_shader_parameter("ai_h", load(dir + "asphalt_h.png"))
			m.set_shader_parameter("cc_col", load(dir + "concrete.png"))
			m.set_shader_parameter("cc_h", load(dir + "concrete_h.png"))
			m.set_shader_parameter("ai_tile", float(gb.AI["asphalt"][1]))
		_mats[k] = m
	return _mats[k]


const ROAD_SHADER := """
shader_type spatial;
render_mode cull_back;

uniform int piece = 0;          // 0 straight, 1 crossing, 2 corner, 3 curved corner, 4 junction, 5 T, 6 crossing end
// the asphalt ground kind's AI picture (GroundBlock.AI) and the AI concrete for the kerb; ai_tile = 0: none
uniform sampler2D ai_col : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ai_h : filter_linear_mipmap, repeat_enable;
uniform sampler2D cc_col : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cc_h : filter_linear_mipmap, repeat_enable;
uniform float ai_tile = 0.0;
global uniform float snow_cover;
global uniform float grime_amount;

varying vec3 wp;      // world position
varying vec3 op;      // the piece's own position (its paint layout is measured in it)
varying vec3 wn;      // world normal
varying float kind;   // 1 asphalt, 0 kerb, 0.5 cut sides and bottom
varying vec2 tile;    // where this tile stands (picks its drain and manhole cover)

vec3 lin(vec3 c) { return pow(c, vec3(2.2)); }
float h2(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float n2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	return (n2(p) * 0.5 + n2(p * 2.03 + vec2(5.2, 1.3)) * 0.25 + n2(p * 4.1 + vec2(1.7, 9.2)) * 0.125) / 0.875;
}

// ---- the paint layout: distances in metres (< 0 inside a mark) ----
float seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a, ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0));
}
// a quarter circle round c, in the quarter q points to from c
float qarc(vec2 p, vec2 c, float r, vec2 q) {
	vec2 d = p - c;
	if (d.x * q.x >= 0.0 && d.y * q.y >= 0.0) { return abs(length(d) - r); }
	return min(length(p - c - vec2(q.x * r, 0.0)), length(p - c - vec2(0.0, q.y * r)));
}
float boxd(vec2 p, vec2 c, vec2 hs) {
	vec2 d = abs(p - c) - hs;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}
// dashes along the line x = lx, from z0 to z1: half_len long each side of ph + k * per
// (Sara, Dec 13: "The road tsplit has a yellow dotted line that shouldn't be there". Past the last dash none of the
// three looked at was in the run, so the distance jumped to 1000 along a line across the T; the paint's smoothing
// width (fwidth) blew up there and smeared yellow and white into a thin dotted line. k is kept to the dashes that
// exist, so the distance runs on smoothly to the nearest end dash.)
float dashz(vec2 p, float lx, float z0, float z1, float half_len, float per, float ph) {
	float k = floor((p.y - ph) / per + 0.5);
	k = clamp(k, ceil((z0 - half_len - ph) / per), floor((z1 + half_len - ph) / per));
	float d = 1000.0;
	for (int i = -1; i <= 1; i++) {
		float c = ph + (k + float(i)) * per;
		float a = max(c - half_len, z0);
		float b = min(c + half_len, z1);
		if (b > a + 0.001) { d = min(d, seg(p, vec2(lx, a), vec2(lx, b))); }
	}
	return d;
}
float fillet(vec2 p, vec2 s) {   // the yellow line round the kerb's corner post at s * 4.05
	return min(qarc(p, s * 4.05, 1.35, -s), min(seg(p, vec2(s.x * 2.7, s.y * 4.05), vec2(s.x * 2.7, s.y * 4.5)),
			seg(p, vec2(s.x * 4.05, s.y * 2.7), vec2(s.x * 4.5, s.y * 2.7))));
}
float post(vec2 p, vec2 s) { return boxd(p, s * 4.275, vec2(0.225)); }
// the junction's and T's lane line on +x: solid, a stop line across, then short dashes
float side_lines(vec2 p) {
	return min(min(seg(p, vec2(2.7, -2.7), vec2(2.7, 0.0)), seg(p, vec2(2.7, 0.0), vec2(4.05, 0.0))),
			dashz(p, 2.7, 0.45, 2.7, 0.225, 0.9, 0.675));
}

// dw / dy: the white and yellow marks; kd: how far into the road from the kerb's foot (< 0 on the kerb);
// ka: along the nearest kerb (its joints)
void layout(vec2 p, out float dw, out float dy, out float kd, out float ka) {
	float W = 0.09;
	dw = 1000.0; dy = 1000.0; kd = 1000.0; ka = 0.5;   // (0.5: no joint on the little corner posts)
	if (piece == 0 || piece == 1 || piece == 6) {
		kd = 4.05 - abs(p.x);
		ka = p.y + 4.5;
		if (piece == 1) {
			dy = min(min(seg(p, vec2(-2.7, -4.5), vec2(-2.7, -1.95)), seg(p, vec2(2.7, -4.5), vec2(2.7, -1.95))),
					min(seg(p, vec2(-2.7, 1.95), vec2(-2.7, 4.5)), seg(p, vec2(2.7, 1.95), vec2(2.7, 4.5)))) - W;
			for (int i = 0; i < 6; i++) { dw = min(dw, boxd(p, vec2(-3.375 + 1.35 * float(i), 0.0), vec2(0.315, 1.35))); }
		} else {
			float lim = piece == 6 ? 0.84 : 4.5;
			dy = min(seg(p, vec2(-2.7, -4.5), vec2(-2.7, lim)), seg(p, vec2(2.7, -4.5), vec2(2.7, lim))) - W;
			dw = dashz(p, 0.0, -4.5, lim, 0.45, 1.8, 0.0) - W;
			if (piece == 6) {   // (where models.gd's _add_crosswalk puts its stripes)
				for (int i = 0; i < 6; i++) { dw = min(dw, boxd(p, vec2((float(i) - 2.5) * 1.323, 2.7), vec2(0.3375, 1.26))); }
			}
		}
	} else if (piece == 2 || piece == 3) {
		float c = piece == 2 ? -2.847 : 2.03;
		float r = piece == 2 ? 1.203 : 6.08;
		if (p.x < c && p.y < c) {
			vec2 d = p - vec2(c);
			kd = r - length(d);
			ka = atan(d.y, d.x) * (r - 0.2) * 1.0;
		} else if (p.x < p.y) {
			kd = p.x + 4.05;
			ka = p.y + 4.5;
		} else {
			kd = p.y + 4.05;
			ka = p.x + 4.5;
		}
		float pk = post(p, vec2(1.0));
		if (pk < kd) { kd = pk; }
		if (piece == 2) {
			dy = min(min(seg(p, vec2(-2.7, 4.5), vec2(-2.7, -1.35)), qarc(p, vec2(-1.35), 1.35, vec2(-1.0))),
					seg(p, vec2(-1.35, -2.7), vec2(4.5, -2.7)));
			dw = min(min(dashz(p, 0.0, 0.45, 4.5, 0.45, 1.8, 0.0), dashz(p.yx, 0.0, 0.45, 4.5, 0.45, 1.8, 0.0)),
					qarc(p, vec2(0.45), 0.45, vec2(-1.0)));
		} else {
			dy = min(min(seg(p, vec2(-2.7, 4.5), vec2(-2.7, 2.23)), qarc(p, vec2(2.23), 4.93, vec2(-1.0))),
					seg(p, vec2(2.23, -2.7), vec2(4.5, -2.7)));
			dw = min(min(dashz(p, 0.0, 2.25, 4.5, 0.45, 1.8, 0.0), dashz(p.yx, 0.0, 2.25, 4.5, 0.45, 1.8, 0.0)),
					min(qarc(p, vec2(1.8), 1.8, vec2(-1.0)), min(seg(p, vec2(0.0, 2.25), vec2(0.0, 1.8)), seg(p, vec2(2.25, 0.0), vec2(1.8, 0.0)))));
		}
		dy = min(dy, fillet(p, vec2(1.0))) - W;
		dw -= W;
	} else if (piece == 4) {
		kd = min(min(post(p, vec2(1.0, 1.0)), post(p, vec2(-1.0, 1.0))), min(post(p, vec2(-1.0, -1.0)), post(p, vec2(1.0, -1.0))));
		dy = min(min(fillet(p, vec2(1.0, 1.0)), fillet(p, vec2(-1.0, 1.0))), min(fillet(p, vec2(-1.0, -1.0)), fillet(p, vec2(1.0, -1.0)))) - W;
		dw = min(dashz(p, 0.0, -4.5, 4.5, 0.45, 1.8, 0.0), min(side_lines(p), side_lines(-p))) - W;
	} else {
		kd = min(p.x + 4.05, min(post(p, vec2(1.0, -1.0)), post(p, vec2(1.0, 1.0))));
		ka = p.y + 4.5;
		dy = min(seg(p, vec2(-2.7, -4.5), vec2(-2.7, 4.5)), min(fillet(p, vec2(1.0, -1.0)), fillet(p, vec2(1.0, 1.0)))) - W;
		dw = min(dashz(p, 0.0, -4.5, 4.5, 0.45, 1.8, 0.0), side_lines(p)) - W;
	}
}

// the asphalt (the asphalt ground kind's own colour and grain: ground_block.gd asphalt_col)
vec3 ai_c(vec2 p) { return texture(ai_col, p / ai_tile).rgb * (0.9 + 0.2 * fbm(p * 0.31 + 3.7)); }
vec3 asphalt_col(vec2 pw) {
	if (ai_tile > 0.0) { return ai_c(pw) * (1.0 - 0.1 * smoothstep(0.55, 0.8, fbm(pw * 1.3 + 17.0))); }
	vec3 c = lin(vec3(0.431, 0.463, 0.482)) * (0.8 + 0.2 * fbm(pw * 0.45));
	c *= 1.0 - 0.14 * smoothstep(0.55, 0.8, fbm(pw * 1.3 + 17.0));
	return c * (0.97 + 0.05 * h2(floor(pw * 90.0)));
}
float asphalt_h(vec2 pw) { return ai_tile > 0.0 ? texture(ai_h, pw / ai_tile).r : n2(pw * 40.0); }

// a cast-iron manhole cover as big as a metal bouncy pad (Sara, Dec 7: r 0.9 inside a frame to 1.05): a frame ring,
// a raised waffle of squares, rings, two lifting holes
void manhole(vec2 d, inout vec3 c, inout float h, inout float rough) {
	float r = length(d);
	if (r > 1.08) { return; }
	vec3 iron = lin(vec3(0.24, 0.23, 0.22)) * (0.85 + 0.3 * n2(d * 12.0));
	float frame = smoothstep(0.9, 0.906, r) * (1.0 - smoothstep(1.044, 1.05, r));
	float gap = smoothstep(0.886, 0.89, r) * (1.0 - smoothstep(0.9, 0.904, r));
	vec2 g = abs(fract(d / 0.07) - 0.5);
	float waffle = step(max(g.x, g.y), 0.32) * step(r, 0.82) * step(0.23, r);
	float ring = (1.0 - smoothstep(0.006, 0.011, abs(r - 0.21))) + (1.0 - smoothstep(0.006, 0.011, abs(r - 0.835)))
			+ (1.0 - smoothstep(0.005, 0.009, abs(r - 0.52)));
	float holes = 1.0 - smoothstep(0.022, 0.027, min(length(d - vec2(0.66, 0.0)), length(d + vec2(0.66, 0.0))));
	float shine = 0.5 + 0.5 * fbm(d * 3.5);   // (polished where the tyres run)
	vec3 cc = iron * (1.0 + 0.35 * waffle * shine + 0.25 * ring);
	cc = mix(cc, vec3(0.01), max(gap, holes));
	float inside = 1.0 - smoothstep(1.044, 1.05, r);
	c = mix(c, cc, inside);
	h = mix(h, 0.002 + 0.0015 * (waffle + ring) - 0.004 * max(gap, holes) + 0.001 * frame, inside);
	rough = mix(rough, 0.55, inside);
}

// a gutter drain grate against the kerb (q: across, from the kerb's foot; along), 0.36 x 0.8 m
void drain(vec2 q, inout vec3 c, inout float h, inout float rough) {
	if (q.x < 0.0 || q.x > 0.42 || abs(q.y) > 0.44) { return; }
	vec3 iron = lin(vec3(0.2, 0.19, 0.18)) * (0.85 + 0.3 * n2(q * 40.0));
	float frame = step(0.38, q.x) + step(0.4, abs(q.y));
	vec2 bq = vec2(q.x - 0.02, q.y);
	float bar = 1.0 - step(0.45, abs(fract(bq.y / 0.06) - 0.5) * 2.0);   // bars across, 3.3 cm of iron, gaps between
	float slot = (1.0 - frame) * (1.0 - bar) * step(0.03, q.x) * step(q.x, 0.37) * step(abs(q.y), 0.39);
	vec3 cc = mix(iron, iron * 1.25, bar * (1.0 - frame));
	cc = mix(cc, vec3(0.006, 0.006, 0.005), slot);
	c = cc;
	h = 0.0015 - 0.008 * slot;
	rough = 0.6;
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	op = VERTEX;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	kind = COLOR.r;
	tile = MODEL_MATRIX[3].xz;
}

void fragment() {
	vec3 c;
	float h = 0.0;
	float rough = 0.95;
	vec2 p = op.xz;
	float dw, dy, kd, ka;
	layout(p, dw, dy, kd, ka);
	float th = h2(floor(tile / 9.0 + 0.5) + vec2(3.1, 7.7));   // this tile's own dice
	float th2 = h2(floor(tile / 9.0 + 0.5) + vec2(11.4, 2.9));
	if (kind > 0.75) {
		// ---- the asphalt
		vec2 pw = wp.xz;
		c = asphalt_col(pw);
		float hn = asphalt_h(pw);
		h = hn * 0.003;
		// patch repairs: a darker, smoother rectangle with a tar-sealed seam (world cells, so they cross joins)
		vec2 cell = floor(pw / 5.0);
		float pr = h2(cell + 0.37);
		if (pr > 0.78) {
			vec2 hs = vec2(0.5 + 1.1 * h2(cell + 4.1), 0.45 + 1.0 * h2(cell + 8.3));
			vec2 pc = (cell + 0.5) * 5.0 + (vec2(h2(cell + 1.7), h2(cell + 5.9)) - 0.5) * 1.5;
			float bd = boxd(pw, pc, hs) + (n2(pw * 6.0) - 0.5) * 0.03;
			float inside = 1.0 - smoothstep(-0.02, 0.0, bd);
			c = mix(c, c * vec3(0.8, 0.81, 0.83), inside);
			h = mix(h, hn * 0.0016, inside);
			// the seam, run over with tar: a soft dark band, wider and thinner here and there
			float seal = (1.0 - smoothstep(0.015, 0.05 + 0.03 * n2(pw * 3.0), abs(bd))) * (0.55 + 0.45 * n2(pw * 9.0));
			c = mix(c, c * 0.5, seal * 0.8);
			h += seal * 0.0006;
			rough = mix(rough, 0.75, seal);
		}
		// tyre tracks along a straight road: a little darker and smoother where the wheels run
		if (piece == 0 || piece == 1 || piece == 6) {
			float ax = abs(p.x);
			float trk = (1.0 - smoothstep(0.18, 0.32, abs(ax - 0.62))) + (1.0 - smoothstep(0.18, 0.32, abs(ax - 2.08)));
			trk *= 0.6 + 0.4 * fbm(vec2(p.x * 3.0, wp.z * 0.4 + wp.x * 0.4));
			c *= 1.0 - 0.07 * trk;
			rough -= 0.08 * trk;
			// drips of oil down the middle of each lane
			float oil = smoothstep(0.55, 0.85, fbm(pw * 1.7 + 41.0)) * (1.0 - smoothstep(0.25, 0.6, abs(ax - 1.35)));
			c *= 1.0 - 0.18 * oil;
		}
		// the gutter: grime and grit gathered along the kerb's foot
		float gut = 1.0 - smoothstep(0.0, 0.32 + 0.12 * n2(vec2(ka * 2.0, 1.0)), kd);
		c *= 1.0 - 0.22 * gut * (0.6 + 0.4 * fbm(pw * 3.0));
		// paint: worn by traffic, missing down in the stone's pits
		float aa = min(max(fwidth(dw), fwidth(dy)) * 0.75, 0.05) + 0.002;   // (capped: see dashz)
		float mw = 1.0 - smoothstep(-aa, aa, dw);
		float my = 1.0 - smoothstep(-aa, aa, dy);
		// (mostly the stone's grain showing through: the paint lies on the tops of the stones, not down in the pits;
		// thinner in the wheel paths and here and there where it has flaked)
		float worn = smoothstep(0.04, 0.2, hn) * (0.8 + 0.2 * smoothstep(0.3, 0.65, fbm(pw * 1.1 + 5.0)));
		worn *= 1.0 - 0.6 * smoothstep(0.62, 0.8, n2(pw * 13.0)) * smoothstep(0.4, 0.7, fbm(pw * 2.2 + 9.0));
		if (piece == 0 || piece == 1 || piece == 6) {
			float ax = abs(p.x);
			worn *= 1.0 - 0.3 * ((1.0 - smoothstep(0.15, 0.3, abs(ax - 0.62))) + (1.0 - smoothstep(0.15, 0.3, abs(ax - 2.08))));
		}
		vec3 white = lin(vec3(0.86, 0.87, 0.84));
		vec3 yellow = lin(vec3(0.89, 0.67, 0.22));
		c = mix(c, white * (0.9 + 0.1 * hn), mw * worn);
		c = mix(c, yellow * (0.9 + 0.1 * hn), my * worn);
		h += max(mw, my) * worn * 0.0012;
		rough = mix(rough, 0.72, max(mw, my) * worn);
		// a drain in the gutter of some straights, a manhole cover in a lane of some tiles
		if ((piece == 0 || piece == 6) && th < 0.55) {
			float sx = th < 0.27 ? 1.0 : -1.0;
			drain(vec2(4.05 - sx * p.x, (p.y - 1.2 * sx) ), c, h, rough);
		}
		// (Sara, Dec 13: "Have the locational placement of manhole covers stay the same, but the frequency that they
		// show up on pieces be random and less frequent": a cover still sits where it always did on its tile, but only
		// a random half of those tiles keep one, from the tile's own third die: about one tile in five, was two in five)
		float th3 = h2(floor(tile / 9.0 + 0.5) + vec2(23.7, 5.3));
		if (th2 < 0.4 && th3 < 0.45 && piece != 1) {
			vec2 mc = piece == 4 ? vec2(1.5, -1.6) : (piece == 2 || piece == 3) ? vec2(1.6, 1.5) : vec2(th2 < 0.2 ? 1.35 : -1.35, -2.4 + th2 * 6.0);
			manhole(p - mc, c, h, rough);
		}
	} else if (kind < 0.25) {
		// ---- the kerb: cast concrete in the kerb's blue-grey, a joint every 1.125 m, grime low on the face
		vec2 uv = abs(wn.y) > 0.6 ? wp.xz : (abs(wn.x) > abs(wn.z) ? vec2(wp.z, wp.y) : vec2(wp.x, wp.y));
		vec3 cc = ai_tile > 0.0 ? texture(cc_col, uv / 2.0).rgb : vec3(0.76, 0.76, 0.74) * (0.94 + 0.12 * fbm(uv * 3.0));
		c = cc * vec3(0.375, 0.443, 0.509) * (0.93 + 0.14 * fbm(uv * 0.7 + 2.0));
		float hc = ai_tile > 0.0 ? texture(cc_h, uv / 2.0).r : n2(uv * 30.0);
		h = hc * 0.0025;
		if (wn.y < 0.6) { c *= 0.88; }
		float near_edge = 1.0 - smoothstep(-0.55, -0.45, kd);
		float j = abs(fract(ka / 1.125 + 0.5) - 0.5) * 1.125;
		float groove = (1.0 - smoothstep(0.003, 0.008, j)) * (1.0 - near_edge);
		c *= 1.0 - 0.5 * groove;
		h -= groove * 0.004;
		float low = 1.0 - smoothstep(0.0, 0.05, op.y - 0.315);   // dirt splashed up the foot
		c *= 1.0 - 0.3 * low * (0.5 + 0.5 * fbm(uv * 4.0));
		c *= 1.0 - 0.12 * smoothstep(0.6, 0.85, fbm(uv * 1.6 + 9.0));   // old stains
		rough = 0.9;
	} else {
		// ---- the cut sides and the bottom: the asphalt's layers over a gravel base
		c = op.y > 0.2 ? asphalt_col(wp.xz + wp.y) * 0.8 : lin(vec3(0.38, 0.36, 0.33)) * (0.8 + 0.35 * n2(vec2(wp.x + wp.z, wp.y) * 30.0));
		h = n2(vec2(wp.x + wp.z, wp.y) * 40.0) * 0.003;
	}
	// stains (as the grime overlay's, but in world metres, so they run on across the joins) and snow lying on top
	float blot = smoothstep(0.35, 0.8, fbm(wp.xz * 0.3 + wp.y + 13.0));
	c *= mix(vec3(1.0), vec3(0.62, 0.55, 0.47), blot * 0.3 * grime_amount);
	float sn = smoothstep(0.35, 0.75, wn.y + (n2(wp.xz * 2.5) - 0.5) * 0.35 - (1.0 - snow_cover) * 0.4) * clamp(snow_cover * 1.4, 0.0, 1.0);
	c = mix(c, vec3(0.85, 0.88, 0.95), sn);
	h *= 1.0 - sn;
	ALBEDO = c;
	ROUGHNESS = clamp(rough, 0.3, 1.0);
	SPECULAR = 0.3;
	// bump from the height (screen-space surface gradient, as ground_block.gd)
	vec3 dpdx = dFdx(VERTEX);
	vec3 dpdy = dFdy(VERTEX);
	float dhx = dFdx(h);
	float dhy = dFdy(h);
	vec3 r1 = cross(dpdy, NORMAL);
	vec3 r2 = cross(NORMAL, dpdx);
	float det = dot(dpdx, r1);
	vec3 grad = sign(det) * (dhx * r1 + dhy * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad);
	AO = clamp(0.55 + h * 30.0, 0.0, 1.0);
	AO_LIGHT_AFFECT = 0.3;
}
"""


# ================================================================ cardboard boxes
# Corrugated board in kraft brown, every edge a narrow bevel (folded board, not a sharp block), the top's two outer
# flaps meeting down the middle under packing tape that runs over the edge and down each end to a torn, zig-zag
# end. Printed marks (this way up, fragile, recycling, the maker's stamp) and paper labels are decals from
# assets/textures/city/box_marks.png (alpha-cut ink), a hair off the faces. Buckets: "card" (CARD_SHADER: vertex
# colour, mottled fibre, scuffs, grime low down), "tape" (glossy vertex colour), "marks" (the decal sheet).

const KRAFT := Color(0.73, 0.58, 0.41)
const KRAFT_IN := Color(0.62, 0.45, 0.28)     # the inside (unbleached, darker)
const CUT := Color(0.83, 0.7, 0.52)           # a cut edge (the fluting shows pale)
const TAPE := Color(0.72, 0.53, 0.3)
const MARKS := "res://assets/textures/city/box_marks.png"
# the decal sheet's pictures: [u0, v0, u1, v1]
const UP_ARROWS := [0.0, 0.0, 0.25, 0.5]
const GLASS := [0.25, 0.0, 0.5, 0.5]
const RECYCLE := [0.5, 0.0, 0.75, 0.5]
const STAMP := [0.75, 0.0, 1.0, 0.5]
const LABEL := [0.0, 0.508, 0.496, 0.992]
const SLIP := [0.504, 0.508, 1.0, 0.992]

const CARD_SHADER := """
shader_type spatial;
render_mode cull_back;
varying vec3 lp;
float h2(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float n2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() { lp = VERTEX; }
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	vec2 q = lp.xy * 1.3 + lp.zy * 1.7 + lp.xz * 1.1;
	float m = n2(q * 3.0) * 0.5 + n2(q * 23.0) * 0.3 + n2(q * 61.0) * 0.2;
	c *= 0.95 + 0.09 * m;                                                      // the board's uneven colour and fibre
	float scuff = smoothstep(0.8, 0.9, n2(q * 9.0 + 4.0)) * smoothstep(0.6, 0.75, n2(q * 2.3 + 8.0));
	c = mix(c, c * vec3(1.12, 1.1, 1.06), scuff);                            // the liner scraped pale
	float dn = n2(q * 1.6 + 21.0);
	c *= 1.0 - 0.1 * smoothstep(0.8, 0.86, dn) * (0.6 + 0.4 * (1.0 - smoothstep(0.0, 0.015, abs(dn - 0.83))));   // the odd damp mark
	c *= 1.0 - 0.28 * (1.0 - smoothstep(0.0, 0.1, lp.y)) * (0.6 + 0.4 * m);   // grime where it stands
	ALBEDO = c;
	ROUGHNESS = 0.93;
	SPECULAR = 0.25;
}
"""


static func _card_mat(m: String) -> Material:
	var key := "card_" + m
	if not _mats.has(key):
		match m:
			"card":
				var sh := Shader.new()
				sh.code = CARD_SHADER
				var sm := ShaderMaterial.new()
				sm.shader = sh
				_mats[key] = sm
			"tape":
				_mats[key] = RM._paint(Color.WHITE, 0.28, 0.0)
			"marks":
				var dm := StandardMaterial3D.new()
				dm.albedo_texture = load(MARKS)
				dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				dm.alpha_scissor_threshold = 0.5
				dm.roughness = 0.85
				dm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				_mats[key] = dm
	return _mats[key]


# A box with every edge bevelled b wide (crisp faces, a strip of light along each edge), centre c, size s.
static func _bevel_box(st: SurfaceTool, c: Vector3, s: Vector3, b: float, col: Color, bas := Basis(), skip_top := false) -> void:
	var h := s * 0.5
	var ax := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	var at := func(v: Vector3) -> Vector3: return c + bas * v
	for i in 3:
		var j := (i + 1) % 3
		var k := (i + 2) % 3
		for si: float in [-1.0, 1.0]:
			if skip_top and i == 1 and si > 0.0:
				continue
			var shade := col if i != 1 else (col.lightened(0.04) if si > 0.0 else col.darkened(0.2))
			var fc: Vector3 = ax[i] * h[i] * si
			var u: Vector3 = ax[j] * (h[j] - b)
			var v: Vector3 = ax[k] * (h[k] - b)
			P.grp(st)
			CP._quad(st, at.call(fc - u - v), at.call(fc + u - v), at.call(fc + u + v), at.call(fc - u + v), shade, bas * (ax[i] * si))
			# the bevel along each edge this face shares with face j (both signs), running along k
			for sj: float in [-1.0, 1.0]:
				var p0: Vector3 = ax[i] * h[i] * si + ax[j] * (h[j] - b) * sj
				var p1: Vector3 = ax[i] * (h[i] - b) * si + ax[j] * h[j] * sj
				var kk: Vector3 = ax[k] * (h[k] - b)
				P.grp(st)
				CP._quad(st, at.call(p0 - kk), at.call(p1 - kk), at.call(p1 + kk), at.call(p0 + kk), shade.lightened(0.05), bas * (ax[i] * si + ax[j] * sj))
	# the corners
	P.grp(st)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				if skip_top and sy > 0.0:
					continue
				var a := Vector3(sx * h.x, sy * (h.y - b), sz * (h.z - b))
				var bb := Vector3(sx * (h.x - b), sy * h.y, sz * (h.z - b))
				var cc := Vector3(sx * (h.x - b), sy * (h.y - b), sz * h.z)
				CP._tri(st, at.call(a), at.call(bb), at.call(cc), col.lightened(0.05), bas * Vector3(sx, sy, sz))
	P.grp0(st)


# A decal from the marks sheet: centre, which way it faces, its width and height (m), the picture, a twist.
static func _decal(st: SurfaceTool, c: Vector3, n: Vector3, w: float, ht: float, uv: Array, twist := 0.0) -> void:
	var up := Vector3.UP if absf(n.y) < 0.9 else Vector3.FORWARD
	up = up.rotated(n, twist)
	var right := up.cross(n).normalized()
	up = n.cross(right).normalized()
	var tl := c - right * w * 0.5 + up * ht * 0.5
	var tr := c + right * w * 0.5 + up * ht * 0.5
	var br := c + right * w * 0.5 - up * ht * 0.5
	var bl := c - right * w * 0.5 - up * ht * 0.5
	var uvs := [Vector2(uv[0], uv[1]), Vector2(uv[2], uv[1]), Vector2(uv[2], uv[3]), Vector2(uv[0], uv[3])]
	var pts := [tl, tr, br, bl]
	for t: Array in [[0, 1, 2], [0, 2, 3]]:
		for i: int in t:
			st.set_normal(n)
			st.set_uv(uvs[i])
			st.add_vertex(pts[i])


# Packing tape: a strip (centre line from a to b on a face facing n, width w), ending in a torn zig-zag at b if asked.
static func _tape(st: SurfaceTool, a: Vector3, b: Vector3, n: Vector3, w: float, col: Color, torn := false) -> void:
	var along := (b - a).normalized()
	var across := along.cross(n).normalized() * w * 0.5
	var lift := n * 0.0012
	var end := b - along * (0.012 if torn else 0.0)
	CP._quad(st, a + lift - across, a + lift + across, end + lift + across, end + lift - across, col, n)
	if torn:
		var teeth := 5
		for t in teeth:
			var x0 := -1.0 + 2.0 * t / teeth
			var x1 := -1.0 + 2.0 * (t + 1) / teeth
			var tip := end + lift + across * ((x0 + x1) * 0.5) + along * (0.008 + 0.008 * ((t * 7) % 3) / 2.0)
			CP._tri(st, end + lift + across * x0, end + lift + across * x1, tip, col.lightened(0.04), n)


static func _put_box(root: Node3D, parts: Array) -> void:
	for e: Array in parts:
		var mi := RM._put(root, e[1], _card_mat(e[0]))
		mi.name = str(e[0]).capitalize()
		if e[0] != "card":
			mi.set_meta("no_grime", true)   # (dirt blotches over paper labels and glossy tape turn them to mud)


# city/box_A: a closed, taped carton, 0.9 x 0.794 x 0.914 (the depth counts the front label, as KayKit's did).
static func _box_a(root: Node3D, _id: String) -> void:
	_put_box(root, RM._cached("city_box_a", func() -> Array:
		var card := P.begin()
		var tape := P.begin()
		var marks := SurfaceTool.new()
		marks.begin(Mesh.PRIMITIVE_TRIANGLES)
		var w := 0.899
		var d := 0.912
		var top := 0.791
		_bevel_box(card, Vector3(0, 0.389, 0), Vector3(w, 0.778, d), 0.01, KRAFT)
		# the two outer flaps, meeting down the middle with a crack between, each sagging a little to it
		for sx: float in [-1.0, 1.0]:
			var bas := Basis(Vector3.BACK, sx * 0.008)
			_bevel_box(card, Vector3(sx * 0.2265, top - 0.0065, 0), Vector3(0.447, 0.013, d), 0.004, KRAFT.lightened(0.02), bas)
		# the maker's glued joint up one corner
		_bevel_box(card, Vector3(-w * 0.5 + 0.0005, 0.389, d * 0.5 - 0.045), Vector3(0.002, 0.74, 0.07), 0.0005, KRAFT.darkened(0.06))
		# tape: over the seam, over both ends' edges and down to a torn end
		var tw := 0.072
		_tape(tape, Vector3(0, top + 0.0012, -d * 0.5), Vector3(0, top + 0.0012, d * 0.5), Vector3.UP, tw, TAPE)
		for sz: float in [-1.0, 1.0]:
			_tape(tape, Vector3(0, top - 0.004, sz * d * 0.5), Vector3(0, top - 0.15, sz * d * 0.5), Vector3(0, 0, sz), tw, TAPE, true)
			# (round the edge: a short slope from the top strip to the face strip)
			var e0 := Vector3(0, top + 0.0024, sz * (d * 0.5 - 0.004))
			var e1 := Vector3(0, top - 0.004, sz * (d * 0.5 + 0.0012))
			var acr := Vector3(tw * 0.5, 0, 0)
			CP._quad(tape, e0 - acr, e0 + acr, e1 + acr, e1 - acr, TAPE, Vector3(0, 1, sz))
		# printed marks and paper labels
		var f := d * 0.5 + 0.001
		_decal(marks, Vector3(0.262, 0.25, f), Vector3.BACK, 0.3, 0.15, LABEL, 0.03)
		_decal(marks, Vector3(-0.26, 0.6, f - 0.0004), Vector3.BACK, 0.15, 0.15, GLASS)
		_decal(marks, Vector3(0.28, 0.17, -f + 0.0004), Vector3.FORWARD, 0.12, 0.12, RECYCLE)
		_decal(marks, Vector3(-0.24, 0.2, -f + 0.0004), Vector3.FORWARD, 0.2, 0.2, STAMP)
		for sx: float in [-1.0, 1.0]:
			_decal(marks, Vector3(sx * (w * 0.5 + 0.0006), 0.63, -0.25 * sx), Vector3(sx, 0, 0), 0.16, 0.16, UP_ARROWS)
			_decal(marks, Vector3(sx * (w * 0.5 + 0.0006), 0.63, 0.22 * sx), Vector3(sx, 0, 0), 0.14, 0.14, GLASS)
		_decal(marks, Vector3(-0.25, top + 0.0025, -0.25), Vector3.UP, 0.26, 0.13, SLIP, 0.14)
		return [["card", CP._end(card, true)], ["tape", CP._end(tape, false)], ["marks", marks.commit()]]))


# city/box_B: the same carton opened: one outer flap shut, the other raised, the short flaps folded in and down the
# back, crumpled packing paper inside, the cut tape left on the ends. 0.684 x 0.763 x 0.695.
static func _box_b(root: Node3D, _id: String) -> void:
	_put_box(root, RM._cached("city_box_b", func() -> Array:
		var card := P.begin()
		var tape := P.begin()
		var marks := SurfaceTool.new()
		marks.begin(Mesh.PRIMITIVE_TRIANGLES)
		var w := 0.684
		var d := 0.6875   # (+ the back flap folded down outside it, + the label: 0.695)
		var hgt := 0.601
		var t := 0.006
		var zc := 0.0
		# the walls (board 6 mm thick, cut edges pale on top) and the floor
		for sx: float in [-1.0, 1.0]:
			_bevel_box(card, Vector3(sx * (w * 0.5 - t * 0.5), hgt * 0.5, zc), Vector3(t, hgt, d), 0.0015, KRAFT)
			_bevel_box(card, Vector3(0, hgt * 0.5, zc + sx * (d * 0.5 - t * 0.5)), Vector3(w - 2.0 * t, hgt, t), 0.0015, KRAFT)
		_bevel_box(card, Vector3(0, 0.003, zc), Vector3(w - 2.0 * t, 0.006, d - 2.0 * t), 0.001, KRAFT_IN)
		# (the inside faces darker: a thin lining just inside each wall)
		for sx: float in [-1.0, 1.0]:
			CP._quad(card, Vector3(sx * (w * 0.5 - t - 0.0005), 0.006, -d * 0.5 + t), Vector3(sx * (w * 0.5 - t - 0.0005), hgt - 0.002, -d * 0.5 + t),
					Vector3(sx * (w * 0.5 - t - 0.0005), hgt - 0.002, d * 0.5 - t), Vector3(sx * (w * 0.5 - t - 0.0005), 0.006, d * 0.5 - t), KRAFT_IN, Vector3(-sx, 0, 0))
			CP._quad(card, Vector3(-w * 0.5 + t, 0.006, sx * (d * 0.5 - t - 0.0005)), Vector3(-w * 0.5 + t, hgt - 0.002, sx * (d * 0.5 - t - 0.0005)),
					Vector3(w * 0.5 - t, hgt - 0.002, sx * (d * 0.5 - t - 0.0005)), Vector3(w * 0.5 - t, 0.006, sx * (d * 0.5 - t - 0.0005)), KRAFT_IN, Vector3(0, 0, -sx))
		# the right outer flap, shut
		_bevel_box(card, Vector3(w * 0.25, hgt + t * 0.5 + 0.0005, zc), Vector3(w * 0.5 - 0.004, t, d), 0.0015, KRAFT.lightened(0.02))
		# the front short flap folded in flat (under the shut flap and on across the open half); the back one folded
		# out and down the back wall
		_bevel_box(card, Vector3(0, hgt - t * 0.5 - 0.0005, zc + d * 0.25 - t * 0.5), Vector3(w - 2.0 * t - 0.004, t * 0.9, d * 0.5 - 0.012), 0.0015, KRAFT_IN)
		_bevel_box(card, Vector3(0, hgt - (d * 0.5 - 0.012) * 0.5, zc - d * 0.5 - t * 0.5), Vector3(w - 0.004, d * 0.5 - 0.012, t), 0.0015, KRAFT.darkened(0.03))
		# the left outer flap, raised (its tip is the box's highest point: 0.763)
		var lift := asin((0.7632 - hgt - t) / (w * 0.5))
		var lb := Basis(Vector3.BACK, lift)
		var lh := Vector3(-w * 0.5 + 0.002, hgt, zc)
		_bevel_box(card, lh + lb * Vector3(w * 0.25, t * 0.5, 0), Vector3(w * 0.5 - 0.002, t, d), 0.0015, KRAFT.lightened(0.02), lb)
		# crumpled packing paper inside, under the open flap
		var rng := RandomNumberGenerator.new()
		rng.seed = 7301
		for i in 4:
			var at := Vector3(rng.randf_range(-0.2, -0.08), hgt - 0.17 + rng.randf_range(0.0, 0.06), zc + rng.randf_range(-0.2, 0.05))
			P.grp(card)
			P.blob(card, at, Vector3(0.11, 0.09, 0.1) * rng.randf_range(0.8, 1.2), Color(0.86, 0.84, 0.79), 0.35, rng.randf() * 6.0, Color(0.93, 0.92, 0.88), 6)
		P.grp0(card)
		# the tape, cut along the seam when it was opened: a strip left on the shut flap and the ends' torn pieces
		var tw := 0.066
		_tape(tape, Vector3(0.018, hgt + t + 0.0006, -d * 0.5), Vector3(0.018, hgt + t + 0.0006, d * 0.5), Vector3.UP, 0.034, TAPE)
		for sz: float in [-1.0, 1.0]:
			var tz := sz * d * 0.5 if sz > 0.0 else -d * 0.5 - t   # (the back piece is on the flap folded down there)
			_tape(tape, Vector3(0, hgt + 0.004, tz), Vector3(0, hgt - 0.12, tz), Vector3(0, 0, sz), tw, TAPE, true)
		# marks: the shipping label on the front (as KayKit's), arrows on the sides, recycling on the back
		var f := d * 0.5 + 0.001
		_decal(marks, Vector3(-0.18, 0.445, f), Vector3.BACK, 0.22, 0.11, LABEL, -0.08)
		_decal(marks, Vector3(0.2, 0.42, f - 0.0004), Vector3.BACK, 0.12, 0.12, GLASS)
		_decal(marks, Vector3(0.0, 0.2, -f + 0.0004), Vector3.FORWARD, 0.1, 0.1, RECYCLE)
		_decal(marks, Vector3(0.16, 0.45, -f - t + 0.0004), Vector3.FORWARD, 0.15, 0.15, STAMP)
		for sx: float in [-1.0, 1.0]:
			_decal(marks, Vector3(sx * (w * 0.5 + 0.0006), 0.46, 0.0), Vector3(sx, 0, 0), 0.13, 0.13, UP_ARROWS)
		return [["card", CP._end(card, true)], ["tape", CP._end(tape, false)], ["marks", marks.commit()]]))


# ================================================================ rubbish bags
# (Sara, Dec 13: "Modify the existing garbage bags (both a and b) to look more like these", with a photo of a full
# black bin bag tied at the top and one of a white kitchen bag with red drawstring ties, both standing up; and "a
# prop that is a pile of full garbage bags": trash_pile, sundry_props.gd, made of the same bags.)
# A full bag standing on its bottom: a sack round its upright axis, slumped wide where it sits and flattened on the
# ground, its shoulders drawn in to a neck gathered in pleats. The plastic is stretched over what is inside: lumps
# pushing through, and long creases (narrow valleys along random lines, sharp in the gloss). trash_A: a big black bin
# bag twisted into a knot at the top, two tied ears flopping and a crumpled tuft above the knot. trash_B: a white
# kitchen bag pulled shut by its red drawstring, a ruffled rim at the neck and the two red ties knotted over it.
# Glossy plastic, vertex coloured; fitted to its box (BAG_A / BAG_B: the catalog's sizes, upright since Dec 13).
const BAG_A := Vector3(0.56, 0.78, 0.5)
const BAG_B := Vector3(0.36, 0.56, 0.32)
const BAG_BLACK := Color(0.07, 0.072, 0.08)
const BAG_WHITE := Color(0.88, 0.88, 0.86)
const BAG_RED := Color(0.78, 0.1, 0.09)


static func _trash(root: Node3D, id: String) -> void:
	var white := id == "city/trash_B"
	if Street != null:   # (rebuilt Dec 23; the first ones are below)
		var fine: Array = RM._cached("city_trash_B_fine" if white else "city_trash_A_fine", func() -> Array:
			var bt := Street.FK.begin()
			Street.bag(bt, Transform3D(), BAG_WHITE if white else BAG_BLACK, 4402 if white else 4401, 34, 60, white)
			return [_fit(CP._end(bt, true), BAG_B if white else BAG_A)])
		var bm := RM._put(root, fine[0], Street.material("s_bag"))
		bm.name = "Bag"
		bm.set_meta("clean", true)
		return
	var made: Array = RM._cached("city_" + id.get_slice("/", 1) + "_up", func() -> Array:
		var st := P.begin()
		var rng := RandomNumberGenerator.new()
		rng.seed = 4402 if white else 4401
		bag(st, Transform3D(), BAG_WHITE if white else BAG_BLACK, white, rng, 24, 32)
		return [_fit(CP._end(st, true), BAG_B if white else BAG_A)])
	var m := RM._put(root, made[0], bag_material(white))
	m.name = "Bag"


static func bag_material(white: bool) -> StandardMaterial3D:
	return RM._paint(Color.WHITE, 0.4 if white else 0.24, 0.0)


# One bag into st through xf, about 1 unit tall (0.62 across) before it is fitted: its bottom at y = 0, standing up.
# white: the drawstring kitchen bag (red ties), else the knotted bin bag. lat / lon: rings up it and steps round.
static func bag(st: SurfaceTool, xf: Transform3D, col: Color, white: bool, rng: RandomNumberGenerator, lat := 24, lon := 32) -> void:
	var neck_y := 0.86 if not white else 0.9
	var neck_r := 0.035 if not white else 0.075
	var ph := rng.randf() * TAU
	var bumps := []
	for i in 9:
		var ba := rng.randf() * TAU
		bumps.append([Vector3(cos(ba) * 0.3, rng.randf_range(0.12, 0.62), sin(ba) * 0.3), rng.randf_range(0.12, 0.22), rng.randf_range(0.025, 0.06)])
	var creases := []   # (a line on the bag: a plane through it, a width and a depth)
	for i in 11:
		var cn := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-0.7, 0.7), rng.randf_range(-1.0, 1.0)).normalized()
		creases.append([cn, rng.randf_range(-0.25, 0.25) + cn.y * 0.45, rng.randf_range(0.01, 0.022), rng.randf_range(0.008, 0.02)])
	var pt := func(i: int, j: int) -> Vector3:
		var t := float(i) / lat                 # 0 the middle of its bottom, 1 the neck
		var a := TAU * float(j % lon) / lon
		var y: float
		var r: float
		if t < 0.14:   # the bottom: flat on the ground, rounding up into the sides
			var u := t / 0.14
			r = 0.33 * sin(u * PI * 0.5) + 0.02
			y = 0.07 * (1.0 - cos(u * PI * 0.5))
		else:
			var u := (t - 0.14) / 0.86
			y = lerpf(0.07, neck_y, u)
			var sh := smoothstep(0.42, 1.0, u)                                       # the shoulders drawn in
			r = lerpf(0.33 + 0.06 * sin(u * PI * 0.9), neck_r, pow(sh, 1.15))
			r *= 1.0 + 0.1 * pow(1.0 - u, 3.0)                                     # slumped wide at the bottom
			var pleat := 0.5 + 0.5 * sin(a * (11.0 if white else 9.0) + ph + u * 2.0)   # gathered pleats to the neck
			r *= 1.0 - pleat * 0.28 * smoothstep(0.55, 0.97, u)
		r *= 1.0 + sin(a * 3.0 + ph) * 0.035 + sin(a * 2.0 - ph * 0.7 + t * 4.0) * 0.03
		var p := Vector3(cos(a) * r, y, sin(a) * r)
		if t > 0.1 and t < 0.92:
			var room := smoothstep(0.1, 0.3, t) * (1.0 - smoothstep(0.7, 0.92, t))
			for b: Array in bumps:                                                # what is inside pushing through
				var dd: float = (p - (b[0] as Vector3)).length()
				p += Vector3(p.x, 0.0, p.z).normalized() * float(b[2]) * exp(-dd * dd / (float(b[1]) * float(b[1]))) * room
			for c: Array in creases:                                              # long creases in the stretched plastic
				var off: float = (p.dot(c[0] as Vector3) - float(c[1])) / float(c[2])
				p -= Vector3(p.x, 0.0, p.z).normalized() * float(c[3]) * exp(-off * off) * room
		return p
	var put := func(p: Vector3) -> Vector3: return xf * p
	for i in lat:
		for j in lon:
			var v00: Vector3 = pt.call(i, j)
			var v01: Vector3 = pt.call(i, j + 1)
			var v10: Vector3 = pt.call(i + 1, j)
			var v11: Vector3 = pt.call(i + 1, j + 1)
			var shade := col.lerp(col.lightened(0.07), 0.5 + 0.5 * sin(TAU * j / lon * 9.0 + ph)) if i > lat * 0.6 else col
			var out := xf.basis * Vector3((v00 + v11).x, 0.0, (v00 + v11).z)
			if i == 0:
				CP._tri(st, put.call(v00), put.call(v10), put.call(v11), shade, xf.basis * Vector3.DOWN)
			else:
				CP._quad(st, put.call(v00), put.call(v10), put.call(v11), put.call(v01), shade, out if out.length() > 0.001 else xf.basis * Vector3.UP)
	var top := Vector3(0, neck_y, 0)
	# (the neck's mouth closed over, under the knot or the frill)
	var ring_top := []
	for j in lon:
		ring_top.append(pt.call(lat, j))
	P.grp(st)
	for j in lon:
		CP._tri(st, xf * (ring_top[j] as Vector3), xf * (ring_top[(j + 1) % lon] as Vector3), xf * Vector3(0, neck_y - 0.015, 0), col.darkened(0.3), xf.basis * Vector3.UP)
	if not white:
		# twisted into a knot: a lumpy knob, two tied ears flopping over, and the crumpled end sticking up out of it
		P.grp(st)
		P.into(st, xf, func(t: SurfaceTool) -> void:
			P.blob(t, top + Vector3(0, -0.02, 0), Vector3(0.055, 0.05, 0.05), col, 0.3, ph, col.lightened(0.06), 6)
			for e: float in [-1.0, 1.0]:
				P.grp(t)
				var base := top + Vector3(e * 0.02, 0.05, 0.0)
				var tip := base + Vector3(e * 0.13, 0.05, 0.05 * e)
				var mid := (base + tip) * 0.5 + Vector3(0, 0.05, 0)
				var side := Vector3(0, 0, 0.045)
				CP._quad(t, base - side * 0.5, mid - side, mid + side, base + side * 0.5, col, Vector3(-e * 0.3, 1, 0))
				CP._quad(t, mid - side, tip - side * 0.5 + Vector3(0, -0.04, 0), tip + side * 0.5 + Vector3(0, -0.04, 0), mid + side, col, Vector3(e * 0.4, 1, 0))
				CP._quad(t, base + side * 0.5, mid + side, mid - side, base - side * 0.5, col.darkened(0.2), Vector3(e * 0.3, -1, 0))
				CP._quad(t, mid + side, tip + side * 0.5 + Vector3(0, -0.04, 0), tip - side * 0.5 + Vector3(0, -0.04, 0), mid - side, col.darkened(0.2), Vector3(-e * 0.4, -1, 0))
			P.grp(t)
			for k in 5:   # the crumpled tuft: thin twisted flags of plastic
				var ka := ph + k * TAU / 5.0
				var b0 := top + Vector3(cos(ka) * 0.012, 0.045, sin(ka) * 0.012)
				var b1 := b0 + Vector3(cos(ka) * 0.035, 0.07 + 0.02 * (k % 2), sin(ka) * 0.035)
				var sd := Vector3(-sin(ka), 0.0, cos(ka)) * 0.018
				CP._quad(t, b0 - sd, b1 - sd * 0.3, b1 + sd * 0.3, b0 + sd, col.lightened(0.04), Vector3(cos(ka), 0.3, sin(ka)))
				CP._quad(t, b0 + sd, b1 + sd * 0.3, b1 - sd * 0.3, b0 - sd, col.darkened(0.15), -Vector3(cos(ka), 0.3, sin(ka)))
			P.grp0(t))
	else:
		# the drawstring: a ruffled rim of white plastic round the neck, and the red ties up out of it, knotted
		P.into(st, xf, func(t: SurfaceTool) -> void:
			P.grp(t)
			var n := 22
			for k in n:   # the rim: a frilled collar standing up
				var a0 := TAU * k / n
				var a1 := TAU * (k + 1) / n
				var f0 := 1.0 + 0.35 * float(k % 2)
				var f1 := 1.0 + 0.35 * float((k + 1) % 2)
				var q0 := top + Vector3(cos(a0) * neck_r, -0.01, sin(a0) * neck_r)
				var q1 := top + Vector3(cos(a1) * neck_r, -0.01, sin(a1) * neck_r)
				var q2 := top + Vector3(cos(a1) * neck_r * 1.5 * f1, 0.055, sin(a1) * neck_r * 1.5 * f1)
				var q3 := top + Vector3(cos(a0) * neck_r * 1.5 * f0, 0.055, sin(a0) * neck_r * 1.5 * f0)
				var o := Vector3(cos((a0 + a1) * 0.5), 0.4, sin((a0 + a1) * 0.5))
				CP._quad(t, q0, q1, q2, q3, col.lightened(0.03), o)
				CP._quad(t, q0, q3, q2, q1, col.darkened(0.12), -o)
			P.grp(t)
			# the red drawstring hem showing round the neck
			CP._quad(t, top + Vector3(-neck_r, -0.012, 0.0), top + Vector3(0.0, -0.012, neck_r), top + Vector3(0.0, 0.004, neck_r), top + Vector3(-neck_r, 0.004, 0.0), BAG_RED, Vector3(-1, 0, 1))
			CP._quad(t, top + Vector3(0.0, -0.012, neck_r), top + Vector3(neck_r, -0.012, 0.0), top + Vector3(neck_r, 0.004, 0.0), top + Vector3(0.0, 0.004, neck_r), BAG_RED, Vector3(1, 0, 1))
			for e: float in [-1.0, 1.0]:   # the two ties: flat red bands rising from each side, crossing into a knot
				var pts := [top + Vector3(e * neck_r, 0.0, 0.0), top + Vector3(e * neck_r * 1.3, 0.09, 0.01), top + Vector3(e * neck_r * 0.9, 0.17, 0.02),
						top + Vector3(e * 0.02, 0.23, 0.01), top + Vector3(-e * 0.02, 0.27, 0.0)]
				for q in pts.size() - 1:
					var p0: Vector3 = pts[q]
					var p1: Vector3 = pts[q + 1]
					var wv := Vector3(0, 0, 0.024 - 0.003 * q)
					var o := (p1 - p0).cross(wv).normalized()
					CP._quad(t, p0 - wv, p1 - wv, p1 + wv, p0 + wv, BAG_RED, o)
					CP._quad(t, p0 + wv, p1 + wv, p1 - wv, p0 - wv, BAG_RED.darkened(0.2), -o)
			P.grp(t)
			P.blob(t, top + Vector3(0, 0.215, 0.01), Vector3(0.024, 0.02, 0.022), BAG_RED, 0.2, ph, BAG_RED, 5)
			P.grp0(t))
	P.grp0(st)


# Scale and move a mesh so its box is exactly `size`, standing on the ground, centred.
static func _fit(mesh: ArrayMesh, size: Vector3) -> ArrayMesh:
	var box := mesh.get_aabb()
	var k := Vector3(size.x / box.size.x, size.y / box.size.y, size.z / box.size.z)
	var out := ArrayMesh.new()
	for si in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(si)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		for i in vs.size():
			var v := vs[i] - box.position
			vs[i] = Vector3(v.x * k.x - size.x * 0.5, v.y * k.y, v.z * k.z - size.z * 0.5)
			ns[i] = (ns[i] / k).normalized()
		arr[Mesh.ARRAY_VERTEX] = vs
		arr[Mesh.ARRAY_NORMAL] = ns
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return out


# ================================================================ traffic lights
# Galvanised poles on cast bases, yellow signal heads with tunnel visors over domed lenses and black backplates
# edged in yellow reflective tape, a pedestrian signal (hand and walking figure) and a push button. B carries a
# gooseneck street lamp, C a long mast arm with its head hung over the road. Poles, heads, lamps and extents are
# where KayKit's were (models.gd hangs the street-name signs on the pole: SIGN_HEIGHT, the pole found as the middle
# of everything under 0.6 m, so nothing low may stand off to one side).
# The working lamps: traffic_signal.gd lights discs over the red and green lamps that Models.lamp_spots finds by
# their colour on the model's texture. Each red and green lens here has a hidden fan of triangles ("LampMarks":
# invisible, no collision) textured with KayKit's own city texture, its UVs on a red or a green spot, so lamp_spots
# finds the lamps exactly as before and models.gd needs no change. The same hidden mesh holds two points that
# pin the model's box to the catalog size (so `_stand` leaves the pole where KayKit's was).

const SIGNAL_YELLOW := Color(0.93, 0.72, 0.12)
const BLACKISH := Color(0.07, 0.07, 0.075)
const GALV := Color(0.62, 0.64, 0.64)
const CAST := Color(0.24, 0.25, 0.26)
const CITYBITS := "res://assets/kaykit/city/citybits_texture.png"
const RED_UV := Vector2(0.5024, 0.3345)      # (a red and a green patch on it: lamp_spots' colours)
const GREEN_UV := Vector2(0.2524, 0.5024)
const DULL_UV := Vector2(0.01, 0.01)         # (a dark grey: neither)
const LAMP_STEP := 0.2805                     # lens centre to lens centre (KayKit's: red 3.057, green 2.496 on A)
const LENS_R := 0.105
const BOXES := {   # the catalog box, centred on x and z, from the ground up
	"city/trafficlight_A": Vector3(0.785, 3.283, 0.678),
	"city/trafficlight_B": Vector3(1.256, 4.32, 0.678),
	"city/trafficlight_C": Vector3(3.59, 4.363, 1.222),
}


static func _traffic(root: Node3D, id: String) -> void:
	var made: Array = RM._cached(id, func() -> Array:
		var k := {"metal": P.begin(), "paint": P.begin(), "lens": P.begin()}
		for m: String in k:   # (models.gd's _drop_blank_sign reads every mesh's UVs: give them some)
			(k[m] as SurfaceTool).set_uv(Vector2.ZERO)
		var marks := SurfaceTool.new()
		marks.begin(Mesh.PRIMITIVE_TRIANGLES)
		match id:
			"city/trafficlight_A", "city/trafficlight_B":
				var sx := 0.0 if id == "city/trafficlight_A" else 0.236
				var pz := -0.159
				var pole := Vector3(0.213 + sx, 0, pz)
				_pole(k, pole, 3.2 if id == "city/trafficlight_A" else 3.9)
				# two heads on the pole: one facing +z, one facing -x
				_head(k, marks, Vector3(pole.x, 2.7765, 0.18), Vector3.BACK)
				_bracket(k, pole, Vector3(pole.x, 0, -0.04), [2.5, 3.05])
				_head(k, marks, Vector3(-0.2 + sx, 2.7765, pz), Vector3.LEFT)
				_bracket(k, pole, Vector3(0.02 + sx, 0, pz), [2.5, 3.05], false)   # (the bands are the first one's)
				# the pedestrian signal (facing -x on a short arm) and the push button
				_walk(k, Vector3(-0.27 + sx, 1.555, pz), Vector3.LEFT)
				_bracket(k, pole, Vector3(-0.09 + sx, 0, pz), [1.555])
				_button(k, pole + Vector3(0, 1.08, 0), Vector3.BACK)
				if id == "city/trafficlight_B":
					_street_lamp(k, pole + Vector3(0, 3.9, 0))
			"city/trafficlight_C":
				var pp := Vector3(1.643, 0, 0.005)
				_pole(k, pp, 4.25, 4.363)
				_mast_arm(k, pp)
				_head(k, marks, Vector3(-1.345, 3.8565, 0.28), Vector3.BACK)
				# hung from the arm by a top bracket, steadied by a bottom one
				for y: float in [4.0, 3.45]:
					P.tube(k["metal"], [Vector3(-1.345, y, 0.0), Vector3(-1.345, y, 0.07)], 0.02, GALV.darkened(0.1), 8)
				P.tube(k["metal"], [Vector3(-1.345, 3.45, 0.0), Vector3(-1.345, 3.98, 0.0)], 0.016, GALV.darkened(0.1), 8)
				# pedestrian signals both ways and the push button
				_walk(k, Vector3(pp.x, 2.0, pp.z + 0.44), Vector3.BACK)
				_walk(k, Vector3(pp.x, 2.0, pp.z - 0.44), Vector3.FORWARD)
				_bracket(k, pp, pp + Vector3(0, 0, 0.27), [2.0])
				_bracket(k, pp, pp - Vector3(0, 0, 0.27), [2.0], false)
				_button(k, pp + Vector3(0, 1.08, 0), Vector3.RIGHT)
		# pin the box: two points on the catalog box's corners, above the pole's foot (models.gd's pole finder)
		var bx: Vector3 = BOXES[id]
		for corner: Vector3 in [Vector3(-bx.x * 0.5, 2.0, -bx.z * 0.5), Vector3(bx.x * 0.5, bx.y, bx.z * 0.5)]:
			for i in 3:
				marks.set_normal(Vector3.UP)
				marks.set_uv(DULL_UV)
				marks.add_vertex(corner)
		marks.set_material(_signal_mat("marks"))
		var out := []
		for m: String in ["metal", "paint", "lens"]:
			out.append([m, CP._end(k[m], true)])
		out.append(["marks", marks.commit()])
		return out)
	for e: Array in made:
		if e[0] == "marks":
			var mm := MeshInstance3D.new()
			mm.mesh = e[1]
			mm.name = "LampMarks"
			mm.visible = false
			mm.set_meta("no_collide", true)
			mm.set_meta("no_grime", true)
			root.add_child(mm)
			continue
		var mi := RM._put(root, e[1], _signal_mat(e[0]))
		mi.name = str(e[0]).capitalize()
		if e[0] == "lens":
			mi.set_meta("no_grime", true)


static func _signal_mat(m: String) -> Material:
	match m:
		"metal": return RM._paint(Color.WHITE, 0.42, 0.45)
		"paint": return RM._paint(Color.WHITE, 0.4, 0.0)
		"lens": return RM._paint(Color.WHITE, 0.08, 0.0)
	if not _mats.has("lampmarks"):
		var sm := StandardMaterial3D.new()
		sm.albedo_texture = load(CITYBITS)
		_mats["lampmarks"] = sm
	return _mats["lampmarks"]


# The pole: a concrete pad, a cast base with anchor nuts and an access door, a tapered galvanised shaft, a cap
# (or C's finial).
static func _pole(k: Dictionary, at: Vector3, top: float, finial := -1.0) -> void:
	var m: SurfaceTool = k["metal"]
	P.lathe(m, [[0.0, 0.0, Color(0.6, 0.59, 0.56)], [0.15, 0.0], [0.15, 0.022], [0.143, 0.03], [0.0, 0.03]], at, 20)
	P.lathe(m, [[0.127, 0.03, CAST], [0.127, 0.065], [0.12, 0.09], [0.118, 0.12], [0.11, 0.55], [0.1, 0.84], [0.108, 0.87],
			[0.108, 0.9], [0.088, 0.935], [0.088, 0.955], [0.062, 0.97], [0.0, 0.97]], at, 20)
	for i in 4:
		var a := PI * 0.25 + PI * 0.5 * i
		var nut := at + Vector3(cos(a), 0, sin(a)) * 0.135
		P.lathe(m, [[0.012, 0.03, Color(0.45, 0.45, 0.43)], [0.012, 0.048], [0.0, 0.048]], nut, 6)
		P.lathe(m, [[0.0055, 0.048, Color(0.5, 0.5, 0.48)], [0.0055, 0.064], [0.0, 0.068]], nut, 6)
	# the access door: a raised panel with two screws, on the +x side
	var door := at + Vector3(0.103, 0.72, 0)
	P.hbox(m, door, Vector3(0.012, 0.18, 0.09), CAST.lightened(0.06))
	for dy: float in [-0.065, 0.065]:
		P.hbox(m, door + Vector3(0.008, dy, 0), Vector3(0.005, 0.012, 0.012), Color(0.42, 0.42, 0.4))
	# the shaft
	var cap := top + 0.06 if finial < 0.0 else finial - 0.04
	P.lathe(m, [[0.0, 0.96, GALV.darkened(0.02)], [0.056, 0.96, GALV], [0.047, top], [0.051, top], [0.051, top + 0.02], [0.03, top + 0.05], [0.0, minf(cap, top + 0.06)]], at, 18)
	if finial > 0.0:
		P.lathe(m, [[0.022, top + 0.04, GALV.darkened(0.1)], [0.022, top + 0.075], [0.034, top + 0.087], [0.02, finial - 0.004],
				[0.0, finial]], at, 12)


# A band round the pole and an arm out to the back of what it carries, at each height in ys. `band` false: only the arm
# (a second arm at a height that already has its band: two bands in one place were test_faces' "flipped").
static func _bracket(k: Dictionary, pole: Vector3, back: Vector3, ys: Array, band := true) -> void:
	for y: float in ys:
		var r := lerpf(0.056, 0.047, clampf((y - 0.96) / 3.0, 0.0, 1.0)) + 0.007
		if band:   # (closed underneath too: Dec 15, test_faces)
			P.lathe(k["metal"], [[0.0, y - 0.035, GALV.darkened(0.17)], [r, y - 0.035, GALV.darkened(0.15)], [r, y + 0.035], [0.0, y + 0.035]],
					Vector3(pole.x, 0, pole.z), 14)
		P.tube(k["metal"], [Vector3(pole.x, y, pole.z), Vector3(back.x, y, back.z)], 0.02, GALV.darkened(0.1), 8)


# A three-lamp signal head: c = the middle lens's face, f = which way it faces.
static func _head(k: Dictionary, marks: SurfaceTool, c: Vector3, f: Vector3) -> void:
	var right := Vector3.UP.cross(f).normalized()
	var bas := Basis(right, Vector3.UP, f)
	var paint: SurfaceTool = k["paint"]
	# the housing, its back 0.22 behind the lenses
	P.sb(paint, c - f * 0.11, Vector3(0.28, 0.9, 0.22), 0.035, SIGNAL_YELLOW, bas, 3)
	# the backplate, a black board edged in yellow reflective tape
	var bp := c - f * 0.07
	P.hbox(paint, bp, Vector3(0.34, 1.0, 0.012), BLACKISH, bas)
	for e: Array in [[Vector3(0, 0.485, 0), Vector3(0.34, 0.03, 0.003)], [Vector3(0, -0.485, 0), Vector3(0.34, 0.03, 0.003)],
			[Vector3(0.155, 0, 0), Vector3(0.03, 0.94, 0.003)], [Vector3(-0.155, 0, 0), Vector3(0.03, 0.94, 0.003)]]:
		P.hbox(paint, bp + bas * ((e[0] as Vector3) + Vector3(0, 0, 0.0075)), e[1], Color(0.95, 0.78, 0.16), bas)
	# a hinge pair down one side and the door's latch on the other
	for y: float in [-0.3, 0.3]:
		P.hbox(paint, c - f * 0.03 - right * 0.142 + Vector3.UP * y, Vector3(0.012, 0.06, 0.02), SIGNAL_YELLOW.darkened(0.25), bas)
	P.hbox(paint, c - f * 0.03 + right * 0.142, Vector3(0.012, 0.03, 0.03), SIGNAL_YELLOW.darkened(0.25), bas)
	var lens_cols := [Color(0.1, 0.3, 0.17), Color(0.42, 0.27, 0.05), Color(0.4, 0.05, 0.04)]   # green, amber, red
	for i in 3:
		var lc := c + Vector3.UP * LAMP_STEP * (i - 1)
		var xf := Transform3D(Basis(right, f, right.cross(f)), lc)   # (a lathe's y along f)
		P.into(k["lens"], xf, func(st: SurfaceTool) -> void:
			P.lathe(st, [[LENS_R, -0.005, lens_cols[i]], [LENS_R, 0.006], [LENS_R * 0.72, 0.02], [0.0, 0.026]], Vector3.ZERO, 22))
		P.into(paint, xf, func(st: SurfaceTool) -> void:
			P.lathe(st, [[LENS_R + 0.024, -0.006, BLACKISH.lightened(0.08)], [LENS_R + 0.024, 0.004], [LENS_R + 0.002, 0.009],
					[LENS_R + 0.002, -0.006, BLACKISH.lightened(0.06)], [LENS_R + 0.024, -0.006]], Vector3.ZERO, 22))   # (back closed: Dec 15)
		_visor(paint, lc, right, f, LENS_R + 0.02, 0.15, BLACKISH.lightened(0.04))
		if i != 1:
			_lamp_mark(marks, lc + f * 0.01, right, f, RED_UV if i == 2 else GREEN_UV)


# A tunnel visor over a lens: a curved hood open underneath, its sides cut back.
static func _visor(st: SurfaceTool, lc: Vector3, right: Vector3, f: Vector3, r: float, ln: float, col: Color) -> void:
	var n := 14
	var a0 := deg_to_rad(-25.0)
	var a1 := deg_to_rad(205.0)
	var t := 0.004
	var dir := func(a: float) -> Vector3: return Vector3.UP * sin(a) + right * cos(a)
	var len := func(a: float) -> float: return ln * (0.45 + 0.55 * clampf(sin(a), 0.0, 1.0))
	for side in 3:   # outside, inside, the cut edge: each its own smoothing group
		P.grp(st)
		for i in n:
			var aa := lerpf(a0, a1, float(i) / n)
			var ab := lerpf(a0, a1, float(i + 1) / n)
			var da: Vector3 = dir.call(aa)
			var db: Vector3 = dir.call(ab)
			var la: float = len.call(aa)
			var lb: float = len.call(ab)
			var mid := (da + db) * 0.5
			match side:
				0: CP._quad(st, lc + da * (r + t), lc + db * (r + t), lc + db * (r + t) + f * lb, lc + da * (r + t) + f * la, col, mid)
				1: CP._quad(st, lc + da * r, lc + db * r, lc + db * r + f * lb, lc + da * r + f * la, col.darkened(0.5), -mid)
				2: CP._quad(st, lc + da * (r + t) + f * la, lc + db * (r + t) + f * lb, lc + db * r + f * lb, lc + da * r + f * la, col, f)
	for e: float in [a0, a1]:
		var d: Vector3 = dir.call(e)
		var l: float = len.call(e)
		CP._quad(st, lc + d * r, lc + d * (r + t), lc + d * (r + t) + f * l, lc + d * r + f * l, col, d.cross(f) * (1.0 if e == a0 else -1.0))
	# (and its foot, inside the lens rim: Dec 15, test_faces found the hood's back edge open)
	P.grp(st)
	for i in n:
		var da: Vector3 = dir.call(lerpf(a0, a1, float(i) / n))
		var db: Vector3 = dir.call(lerpf(a0, a1, float(i + 1) / n))
		CP._quad(st, lc + da * r, lc + db * r, lc + db * (r + t), lc + da * (r + t), col, -f)
	P.grp0(st)


# The hidden fan lamp_spots reads: 12 triangles round the lens centre, every one sampling `uv` on the city texture.
static func _lamp_mark(st: SurfaceTool, c: Vector3, right: Vector3, f: Vector3, uv: Vector2) -> void:
	var up := f.cross(right)
	var n := 12
	for i in n:
		var pa := c + (right * cos(TAU * i / n) + up * sin(TAU * i / n)) * 0.115
		var pb := c + (right * cos(TAU * (i + 1) / n) + up * sin(TAU * (i + 1) / n)) * 0.115
		# (Godot's front faces wind clockwise seen from the front: lamp_spots takes the facing from the winding)
		var tri := [c, pa, pb]
		if (pb - c).cross(pa - c).dot(f) < 0.0:
			tri = [c, pb, pa]
		for v: Vector3 in tri:
			st.set_normal(f)
			st.set_uv(uv)
			st.add_vertex(v)


# A pedestrian signal: a yellow box, a hooded black face with the raised hand (orange) and the walking figure (white).
static func _walk(k: Dictionary, c: Vector3, f: Vector3) -> void:
	var right := Vector3.UP.cross(f).normalized()
	var bas := Basis(right, Vector3.UP, f)
	var paint: SurfaceTool = k["paint"]
	P.sb(paint, c - f * 0.09, Vector3(0.3, 0.3, 0.18), 0.02, SIGNAL_YELLOW, bas, 2)
	P.hbox(paint, c + f * 0.002, Vector3(0.26, 0.26, 0.004), BLACKISH, bas)
	# the hood: a top and two sides
	P.hbox(paint, c + Vector3.UP * 0.146 + f * 0.05, Vector3(0.3, 0.008, 0.1), BLACKISH.lightened(0.05), bas)
	for s: float in [-1.0, 1.0]:
		P.hbox(paint, c + right * s * 0.146 + f * 0.04 + Vector3.UP * 0.02, Vector3(0.008, 0.24, 0.08), BLACKISH.lightened(0.05), bas)
	var lens: SurfaceTool = k["lens"]
	var at := func(x: float, y: float) -> Vector3: return c + right * x + Vector3.UP * y + f * 0.0045
	var hand := Color(0.6, 0.3, 0.08)
	var walk := Color(0.62, 0.64, 0.62)
	var rect := func(x0: float, y0: float, x1: float, y1: float, col: Color) -> void:
		CP._quad(lens, at.call(x0, y0), at.call(x1, y0), at.call(x1, y1), at.call(x0, y1), col, f)
	# the hand (left half): palm, four fingers, thumb
	rect.call(-0.105, -0.06, -0.045, 0.0, hand)
	for i in 4:
		var fx := -0.103 + i * 0.0155
		rect.call(fx, 0.0, fx + 0.011, 0.04 + (0.008 if i == 1 or i == 2 else 0.0), hand)
	CP._quad(lens, at.call(-0.045, -0.035), at.call(-0.028, -0.01), at.call(-0.034, -0.002), at.call(-0.045, -0.015), hand, f)
	# the walking figure (right half)
	rect.call(0.06, 0.05, 0.078, 0.068, walk)
	CP._quad(lens, at.call(0.058, 0.04), at.call(0.078, 0.04), at.call(0.072, -0.01), at.call(0.054, -0.01), walk, f)
	CP._quad(lens, at.call(0.054, -0.01), at.call(0.064, -0.01), at.call(0.05, -0.07), at.call(0.04, -0.07), walk, f)
	CP._quad(lens, at.call(0.064, -0.01), at.call(0.072, -0.01), at.call(0.094, -0.07), at.call(0.084, -0.07), walk, f)
	CP._quad(lens, at.call(0.06, 0.035), at.call(0.066, 0.03), at.call(0.046, 0.0), at.call(0.04, 0.005), walk, f)
	CP._quad(lens, at.call(0.072, 0.035), at.call(0.078, 0.03), at.call(0.098, 0.005), at.call(0.092, 0.0), walk, f)


# The push button for the crossing: a little yellow box on the pole, a big round button and an arrow plate.
static func _button(k: Dictionary, pole: Vector3, f: Vector3) -> void:
	var right := Vector3.UP.cross(f).normalized()
	var bas := Basis(right, Vector3.UP, f)
	var c := pole + f * 0.085
	var paint: SurfaceTool = k["paint"]
	P.sb(paint, c, Vector3(0.1, 0.17, 0.06), 0.012, SIGNAL_YELLOW, bas, 2)
	var xf := Transform3D(Basis(right, f, right.cross(f)), c + f * 0.03 - Vector3.UP * 0.035)
	P.into(k["metal"], xf, func(st: SurfaceTool) -> void:
		P.lathe(st, [[0.03, -0.002, Color(0.3, 0.3, 0.3)], [0.03, 0.004], [0.022, 0.004, Color(0.75, 0.75, 0.72)], [0.022, 0.01],
				[0.012, 0.014], [0.0, 0.015]], Vector3.ZERO, 16))
	P.hbox(paint, c + f * 0.031 + Vector3.UP * 0.045, Vector3(0.085, 0.05, 0.003), Color(0.92, 0.92, 0.9), bas)
	var lens: SurfaceTool = k["lens"]
	var p := c + f * 0.0335 + Vector3.UP * 0.045
	CP._quad(lens, p - right * 0.03 - Vector3.UP * 0.006, p + right * 0.012 - Vector3.UP * 0.006, p + right * 0.012 + Vector3.UP * 0.006,
			p - right * 0.03 + Vector3.UP * 0.006, BLACKISH, f)
	CP._tri(lens, p + right * 0.012 + Vector3.UP * 0.016, p + right * 0.034, p + right * 0.012 - Vector3.UP * 0.016, BLACKISH, f)


# B's street lamp: the pole bends over toward -x into a cobra-head lamp with a glass bowl underneath.
static func _street_lamp(k: Dictionary, top: Vector3) -> void:
	var pts := []
	for i in 11:
		var t := i / 10.0
		var a := t * PI * 0.5
		pts.append(top + Vector3(-0.3 * (1.0 - cos(a)) - 0.44 * t * t, 0.32 * sin(a), 0))
	P.tube(k["metal"], pts, 0.042, GALV, 12)
	var end: Vector3 = pts[pts.size() - 1]
	var hc := end + Vector3(-0.15, -0.02, 0)
	var hb := Basis(Vector3.BACK, 0.05)
	P.sb(k["paint"], hc, Vector3(0.34, 0.1, 0.24), 0.045, Color(0.52, 0.54, 0.55), hb, 3)
	P.sb(k["lens"], hc + hb * Vector3(-0.015, -0.052, 0), Vector3(0.26, 0.03, 0.18), 0.012, Color(0.88, 0.87, 0.8), hb, 2)


# Closes the last end of a ClassicProps._tube (pts, sides as given to it) with a flat disc on its own end ring: the
# rings are turned the way _tube turns them, so the disc shares the tube's corners (Dec 15, test_faces: the mast arm's
# end stood open under its cap).
static func _tube_end(st: SurfaceTool, pts: Array, r: float, col: Color, sides: int) -> void:
	var n := pts.size()
	var side := Vector3.RIGHT
	var t := Vector3.ZERO
	for i in n:
		if i == 0:
			t = (pts[1] - pts[0]).normalized()
		elif i == n - 1:
			t = (pts[i] - pts[i - 1]).normalized()
		else:
			t = (pts[i + 1] - pts[i - 1]).normalized()
		side = (side - t * side.dot(t))
		if side.length() < 0.01:
			side = t.cross(Vector3.FORWARD)
		side = side.normalized()
	var up := t.cross(side)
	var end: Vector3 = pts[n - 1]
	P.grp(st)
	for j in sides:
		var a0 := TAU * j / sides
		var a1 := TAU * (j + 1) / sides
		CP._tri(st, end, end + (side * cos(a0) + up * sin(a0)) * r, end + (side * cos(a1) + up * sin(a1)) * r, col, t)
	P.grp0(st)


# C's mast arm: from the pole out over the road (toward -x) at 4 m, tapering, with an end cap and a tie rod.
static func _mast_arm(k: Dictionary, pp: Vector3) -> void:
	var m: SurfaceTool = k["metal"]
	var y := 4.0
	var radii := []
	var pts := []
	for i in 7:
		var t := i / 6.0
		pts.append(Vector3(lerpf(pp.x, -1.76, t), y + 0.05 * t, pp.z))
		radii.append(lerpf(0.06, 0.035, t))
	CP._tube(m, pts, radii, GALV, 14)
	_tube_end(m, pts, radii[radii.size() - 1], GALV, 14)
	var xf := Transform3D(Basis(Vector3.DOWN, Vector3.LEFT, Vector3.FORWARD), Vector3(-1.76, y + 0.05, pp.z))
	P.into(m, xf, func(st: SurfaceTool) -> void:
		P.lathe(st, [[0.0, 0.0, GALV.darkened(0.12)], [0.038, 0.0, GALV.darkened(0.1)], [0.038, 0.01], [0.025, 0.018], [0.0, 0.02]], Vector3.ZERO, 12))
	# the clamp on the pole and a tie rod from higher up the pole
	P.lathe(m, [[0.0, y - 0.13, GALV.darkened(0.17)], [0.072, y - 0.13, GALV.darkened(0.15)], [0.072, y + 0.13], [0.0, y + 0.13]], Vector3(pp.x, 0, pp.z), 16)
	P.tube(m, [Vector3(pp.x - 0.04, y + 0.2, pp.z), Vector3(-0.3, y + 0.07, pp.z)], 0.011, GALV.darkened(0.05), 6)
	P.lathe(m, [[0.0, y + 0.17, GALV.darkened(0.17)], [0.058, y + 0.17, GALV.darkened(0.15)], [0.058, y + 0.23], [0.0, y + 0.23]], Vector3(pp.x, 0, pp.z), 14)
