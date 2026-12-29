# The Griefer's crown, "horns_theo" (theo_demon.gd): a pair of ram's horns, brown-gray and ridged like stacked plates.
# Each grows out of his hair over the temple, arches up and back, comes down behind the ear and curls out and up beside
# it; from the back of its arch a second point rises, leaning in and then out. Both ends of each are smooth green horn
# lit from within (a soft light, no flames), and a few cracks between the plates glow faintly along the arch. They are half
# cat, like his company (MOOD, a round of 12 s from TIME): the rising points twitch and swivel like a cat's ears, the curled
# ends wind up and unwind like a tail that can't lie still, and now and then his hackles rise: a shiver runs up the horn,
# plate after plate stands on end, and the green light shows in the gaps between them. Built on his
# own head (theo_demon_head.gd: the roots sunk into his hair) and fitted to any other head the hull describes (scaled to
# its width, set on its top). Model space, then the head bone's space.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const G = preload("res://scripts/tall/theo_demon_kit.gd")
const H = preload("res://scripts/tall/theo_demon_head.gd")

# His left horn (x mirrored for the right): the way it runs, how thick it is along it (0 root .. 1 tip).
const MAIN := [Vector3(0.042, 2.205, 0.052), Vector3(0.074, 2.242, 0.084), Vector3(0.118, 2.297, 0.042), Vector3(0.165, 2.332, -0.036),
		Vector3(0.2, 2.304, -0.115), Vector3(0.205, 2.254, -0.15), Vector3(0.188, 2.206, -0.142), Vector3(0.191, 2.166, -0.093),
		Vector3(0.228, 2.178, -0.046), Vector3(0.283, 2.246, -0.03)]
const MAIN_R := [[0.0, 0.038], [0.12, 0.0385], [0.3, 0.034], [0.5, 0.0285], [0.68, 0.0228], [0.8, 0.0175], [0.9, 0.0108], [0.96, 0.0055], [1.0, 0.0006]]
const RISE := [Vector3(0.186, 2.292, -0.086), Vector3(0.166, 2.33, -0.134), Vector3(0.137, 2.363, -0.18), Vector3(0.118, 2.402, -0.2),
		Vector3(0.124, 2.443, -0.189), Vector3(0.151, 2.484, -0.154)]
const RISE_R := [[0.0, 0.026], [0.25, 0.0228], [0.45, 0.0192], [0.65, 0.0146], [0.85, 0.0078], [0.95, 0.0032], [1.0, 0.0005]]
const RIDGE := 0.86            # a plate's length, in radii
const MAIN_GREEN := 0.83        # where the horn goes over to green
const RISE_GREEN := 0.52
const ARC_C := Vector3(0.17, 2.24, -0.055)     # the middle of the arch

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "TheoHorns"
	var mi := MeshInstance3D.new()
	mi.name = "Horns"
	mi.mesh = horn_mesh()
	mi.material_override = material()
	mi.extra_cull_margin = 0.06
	n.set_meta("card_time", 1.55)
	var own := H.hull()
	var top0 := -INF
	var hs0 := 0.0
	for p in own:
		top0 = maxf(top0, p.y)
		hs0 = maxf(hs0, absf(p.x))
	var top := -INF
	var hs := 0.0
	for p in hull:
		top = maxf(top, p.y)
		hs = maxf(hs, absf(p.x))
	var k := clampf(hs / hs0, 0.5, 2.5) if hs0 > 0.0 and hs > 0.0 else 1.0
	mi.scale = Vector3.ONE * k
	mi.position = Vector3(0, top - top0 * k, 0) if top > -INF else Vector3.ZERO
	n.add_child(mi)
	return n


static func material() -> ShaderMaterial:
	# where a horn bends, on his left side: the curl of the main one from three places on, the rising point from two. Each its
	# place and from how far along the horn it takes up the turn; and the way each of the two curls
	var to_bone := K.space("head")
	var joints := PackedVector4Array()
	for q: Array in [[MAIN, 0.66], [MAIN, 0.77], [MAIN, 0.87], [RISE, 0.3], [RISE, 0.62]]:
		var fine := G.along(K.spline(q[0], 160), 200)
		var p: Vector3 = to_bone * (fine[int((q[1] + 0.03) * 200.0)] as Vector3)
		joints.append(Vector4(p.x, p.y, p.z, q[1]))
	var n := MAIN.size()
	var curl: Vector3 = to_bone.basis * ((MAIN[n - 3] as Vector3) - MAIN[n - 4]).cross((MAIN[n - 1] as Vector3) - MAIN[n - 3]).normalized()
	return K.material("theo_horns", "shader_type spatial;\nrender_mode diffuse_burley;\n" + G.GLSL + MOOD + SHADER, {"joints": joints, "curl": curl})


static func horn_mesh() -> ArrayMesh:
	if _cache.has("horns"):
		return _cache["horns"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	for side: float in [-1.0, 1.0]:
		_horn(b, MAIN, MAIN_R, side, 0.0, MAIN_GREEN, 10)
		_horn(b, RISE, RISE_R, side, 1.0, RISE_GREEN, 9)
	_cache["horns"] = b.commit_rigid()
	return _cache["horns"]


# UV2 (how far along, 0 the main horn / 1 the rising point); COLOR.r the side, g the plate (0 its groove .. 1 its crest),
# b how green, a how far out of the arch it faces.
static func _horn(b, pts: Array, radii: Array, side: float, kind: float, green: float, sides: int) -> void:
	var to_bone := K.space("head")
	var fine := G.along(K.spline(G.mir(pts, side), 160), 200)
	var total := 0.0
	for i in 200:
		total += (fine[i] as Vector3).distance_to(fine[i + 1])
	# the plates, each as long as the horn is thick there: a groove, a sharp rise, a slow fall to the next
	var ts := []
	var hs := []
	var t := 0.0
	while t < green + 0.035:
		var dt := K.curve(radii, t) * RIDGE / total
		ts.append_array([t, t + dt * 0.24, t + dt * 0.8])
		hs.append_array([0.0, 1.0, 0.72])
		t += dt
	while t < 0.985:
		ts.append(t)
		hs.append(0.5)
		t += 0.045 if t < 0.86 else 0.028
	ts.append(1.0)
	hs.append(0.5)
	var path := []
	for q: float in ts:
		var f := clampf(q, 0.0, 1.0) * 200.0
		var k := mini(int(f), 199)
		path.append((fine[k] as Vector3).lerp(fine[k + 1], f - k))
	var fr: Array = K.frames(path, Vector3(0, 0, 1) if kind < 0.5 else Vector3(side, 0, 0))
	var rings := []
	var uv2s := []
	var cols := []
	var ac := Vector3(ARC_C.x * side, ARC_C.y, ARC_C.z)
	for i in path.size():
		var tt := clampf(ts[i], 0.0, 1.0)
		var gr := smoothstep(green - 0.2, green + 0.16, tt)
		var h: float = hs[i]
		var r := K.curve(radii, tt) * (1.0 + 0.17 * (h - 0.62) * (1.0 - smoothstep(green - 0.06, green + 0.04, tt)))
		var ring := []
		var out := ((path[i] as Vector3) - ac).normalized()
		for j in sides:
			var a := TAU * j / sides
			var d := (fr[i][0] as Vector3) * cos(a) + (fr[i][1] as Vector3) * sin(a)
			# (no two plates the same: each juts a little more here, a little less there)
			var jut := 1.0 + 0.05 * (K.noise2(a * 1.3 + 3.0 * kind, tt * 30.0 + side) - 0.5) * (1.0 - gr)
			ring.append(to_bone * ((path[i] as Vector3) + d * r * jut))
			cols.append(Color(0.5 + 0.5 * side, h, gr, clampf(0.5 + 0.5 * d.dot(out), 0.0, 1.0)))
		rings.append(ring)
		uv2s.append(Vector2(tt, kind))
	b.group()
	b.paint(Color.WHITE, 0.0)
	var base: int = b.v.size()
	b.tube(rings, true, uv2s)
	for i in cols.size():
		b.col[base + i] = cols[i]
	for i in range(base + cols.size(), b.v.size()):      # (the two caps)
		b.col[i] = Color(0.5 + 0.5 * side, 0.5, 1.0 if b.uv2[i].x > 0.5 else 0.0, 0.5)


const MOOD := """
uniform vec4 joints[5]; uniform vec3 curl;
float beat(float t, float a, float b, float c, float d) { return smoothstep(a, b, t) * (1.0 - smoothstep(c, d, t)); }
// an ear's twitch, begun at a: quickly there, slower back
float twitch(float t, float a) { return beat(t, a, a + 0.09, a + 0.13, a + 0.42); }
// how far the plates at `along` (0 root .. 1 tip) stand on end; `side` 0 his right, 1 his left
float hackles(float along, float side, float time) {
	float t = mod(time, 12.0) - 0.7 - 0.25 * side - along * 1.5;
	return beat(t, 0.0, 0.16, 0.3, 1.5) * (1.0 + 0.3 * sin(t * 42.0) * (1.0 - smoothstep(0.0, 1.0, t)));
}
void about(inout vec3 v, inout vec3 n, vec3 p, vec3 k, float a) {
	vec3 q = v - p;
	v = p + q * cos(a) + cross(k, q) * sin(a) + k * dot(k, q) * (1.0 - cos(a));
	n = n * cos(a) + cross(k, n) * sin(a) + k * dot(k, n) * (1.0 - cos(a));
}
"""

const SHADER := """
varying vec3 lp;
varying vec2 u2;
varying float ang;
varying vec4 vc;
varying float raised;
void vertex() {
	lp = VERTEX; u2 = UV2; ang = UV.x; vc = COLOR;
	float left = step(0.5, vc.r);
	float sd = left * 2.0 - 1.0;
	bool rising = u2.y > 0.5;
	// the hackles: every plate's crest stands out from the horn, its groove stays down
	raised = hackles(rising ? 0.45 + 0.4 * u2.x : u2.x, left, TIME) * (1.0 - smoothstep(0.1, 0.6, vc.b));
	vec3 v = vec3(VERTEX.x * sd, VERTEX.yz) + vec3(NORMAL.x * sd, NORMAL.yz) * 0.0105 * raised * (vc.g - 0.25);
	vec3 n = vec3(NORMAL.x * sd, NORMAL.yz);
	float t = mod(TIME, 12.0);
	if (rising) {
		// an ear: twice quickly, a slow turn to listen, once more
		float e = left > 0.5 ? twitch(t, 4.3) + 0.8 * twitch(t, 4.72) + 0.9 * twitch(t, 10.6) : twitch(t, 5.6) + 0.9 * twitch(t, 9.7) + 0.7 * twitch(t, 10.05);
		float listen = left > 0.5 ? beat(t, 6.6, 7.0, 8.6, 9.0) : -0.7 * beat(t, 2.6, 3.0, 4.6, 5.0);
		for (int j = 4; j > 2; j--) {
			float w = smoothstep(joints[j].w, joints[j].w + 0.22, u2.x);
			about(v, n, joints[j].xyz, vec3(0.0, 0.0, 1.0), w * (-0.42 * e + 0.08 * sin(TIME * TAU / 6.0 + left * 2.0)));
			about(v, n, joints[j].xyz, vec3(0.0, 1.0, 0.0), w * 0.7 * listen);
		}
	} else {
		// a tail: winding up slowly and letting go, with a flick at the end of it
		float turn_ = left > 0.5 ? 0.0 : 2.3;
		for (int j = 2; j >= 0; j--) {
			float w = smoothstep(joints[j].w, joints[j].w + 0.12, u2.x);
			float a = 0.38 * sin(TIME * TAU / 6.0 + turn_ - float(j) * 0.7) + 0.13 * sin(TIME * TAU / 2.4 + turn_ - float(j) * 1.1);
			about(v, n, joints[j].xyz, curl, w * a);
		}
	}
	VERTEX = vec3(v.x * sd, v.yz);
	NORMAL = normalize(vec3(n.x * sd, n.yz));
}
void fragment() {
	float g = vc.b;
	// old horn: brown-gray, paler on each plate's crest, near black in the grooves, streaked along its length
	float mot = fbm(lp * 34.0);
	float st = vn(vec3(ang * 46.0, u2.x * 26.0, vc.r * 5.0 + u2.y * 9.0));
	vec3 c = mix(vec3(0.13, 0.1, 0.095), vec3(0.41, 0.335, 0.305), 0.15 + 0.4 * mot + 0.35 * st);
	c *= mix(0.3, 1.08, smoothstep(0.0, 0.75, vc.g));
	c *= 0.78 + 0.32 * vc.a;
	// a few cracks along the arch's back, following the grooves: a faint green light in them
	vec2 cq = vec2(ang * 5.0, u2.x * (u2.y > 0.5 ? 10.0 : 24.0));
	vec2 cr = cracks(cq + vec2(0.35 * vn(lp * 90.0)), vc.r > 0.5 ? 11 : 23);
	float some = smoothstep(0.5, 0.64, vn(vec3(u2.x * 9.0 + 20.0 * u2.y, ang * 3.0, 4.0 + vc.r * 7.0)));
	float w = max(0.055, 0.75 * length(fwidth(cq)));
	float crack = (1.0 - smoothstep(0.02, w, cr.x)) * some * smoothstep(0.4, 0.62, vc.a) * smoothstep(0.1, 0.2, u2.x) * (1.0 - g);
	crack *= min(1.0, 0.055 / w + 0.25);
	// the green ends: clear horn over a light, paler cracks through it, deepest at the edges
	vec3 nv = normalize(NORMAL);
	float f = clamp(dot(nv, normalize(VIEW)), 0.0, 1.0);
	vec2 tq = vec2(ang * 4.0, u2.x * (u2.y > 0.5 ? 13.0 : 34.0));
	float vein = 1.0 - smoothstep(0.02, 0.16, cracks(tq, 5).x);
	vein *= 1.0 - smoothstep(0.5, 1.3, length(fwidth(tq)));
	// (clear horn: deep green through its middle, bright along its edges and toward the point)
	float tip = smoothstep(u2.y > 0.5 ? 0.55 : 0.82, 1.0, u2.x);
	vec3 green = mix(vec3(0.09, 0.4, 0.13), vec3(0.3, 0.86, 0.32), clamp(0.12 + 0.75 * (1.0 - f) + 0.3 * mot + 0.55 * tip, 0.0, 1.0));
	green = mix(green, vec3(0.66, 1.0, 0.6), vein * 0.4);
	// (a slow breath in the light: never dark, never bright)
	float breath = 0.94 + 0.06 * sin(TIME * 0.7 + vc.r * 2.0 + u2.y);
	float lit = smoothstep(0.15, 1.0, g);
	c = mix(c, green, smoothstep(0.05, 0.75, g));
	c = mix(c, vec3(0.42, 0.95, 0.38), crack * 0.85);
	// the ends' light on the horn next to them
	float near = smoothstep(0.0, 0.3, g) * (1.0 - lit);
	vec3 e = L(green) * lit * (0.4 + 0.5 * tip) * breath;
	e += L(vec3(0.36, 0.92, 0.32)) * crack * 0.6 * breath;
	e += L(vec3(0.2, 0.7, 0.2)) * near * 0.12;
	// (hackles up: his green light out of the gaps between the plates)
	float gap = smoothstep(0.55, 0.0, vc.g) * raised * (1.0 - g);
	c = mix(c, vec3(0.5, 1.0, 0.42), gap * 0.8);
	e += L(vec3(0.42, 1.0, 0.34)) * gap * 1.1;
	float h = (0.0007 * st + 0.0012 * mot) * (1.0 - g);
	NORMAL = bump(nv, VERTEX, h, 0.8);
	ALBEDO = L(clamp(c, 0.0, 1.0));
	AO = mix(0.55, 1.0, smoothstep(0.0, 0.6, vc.g));
	AO_LIGHT_AFFECT = 0.4;
	ROUGHNESS = mix(0.58, 0.26, g);
	SPECULAR = 0.42;
	RIM = 0.25;
	RIM_TINT = 0.6;
	EMISSION = e;
}
"""
