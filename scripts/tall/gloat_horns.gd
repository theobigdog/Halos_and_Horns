# The Trash-Talk Imp's crown, "horns_gloat" (gloat_imp.gd): two short glossy horns up through his headset's band,
# each growing from a ring of rainbow light (the same slow hue cycle as his gear: colour moving, never flashing). Black
# at the root warming to a deep red at the tips, ringed as they grow, sweeping up, a little out and back with the tips
# turned forward a touch (cocky). Built on his own head (sysop_head.gd, "smug": the roots sunk in his hair just in
# front of the band) and fitted to any other head the hull describes (scaled to its width, set on its top), as
# fallen_paladin_head.gd's horns are. Model space, then the head bone's space (the crown rides a BoneAttachment3D).
# Everything is a game to him (TOSS, a round of 10 s from TIME): the horns waggle, nyah nyah, and then both rings of light shoot up
# off them, somersault past each other over his head and land on the other horn, with a bounce; a little later they go back.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const H = preload("res://scripts/tall/sysop_head.gd")

const ROOT_DIR := Vector3(0.5, 0.86, 0.06)      # where each horn grows from, from HEAD_C (his left)
# the horn's line from its root (his left; x mirrored): up, a little out and back, the tip turned forward
const LINE := [Vector3(0.0, 0.0, 0.0), Vector3(0.012, 0.03, -0.004), Vector3(0.026, 0.062, -0.012), Vector3(0.038, 0.094, -0.014),
		Vector3(0.044, 0.122, -0.006), Vector3(0.044, 0.142, 0.008)]
const R0 := 0.019

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "GloatHorns"
	var mi := MeshInstance3D.new()
	mi.name = "Horns"
	mi.mesh = horn_mesh()
	H.hull("smug")
	var to_bone := K.space("head")
	var d := ROOT_DIR.normalized()
	var surf: Vector3 = H.HEAD_C + maxf(H._cap_r(d).length(), H._head_r(d).length()) * d
	var way := PackedVector3Array([to_bone * (surf + d * 0.002)])
	for q: Vector3 in LINE.slice(1):
		way.append(to_bone * (surf - d * 0.012 + q))
	mi.material_override = K.material("gloat_horns", SHADER, {"way": way, "lie": (to_bone.basis * d).normalized()})
	mi.extra_cull_margin = 0.15
	n.set_meta("card_time", 2.79)      # (the rings half way up)
	var own := H.hull("smug")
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


# Part ids (CUSTOM0.w): 0 the horn (UV.y along it 0 root .. 1 tip), 1 the light ring (UV.x round it).
static func horn_mesh() -> ArrayMesh:
	if _cache.has("horns"):
		return _cache["horns"]
	H.hull("smug")
	var b := K.Bag.new()
	b.use(K.HEAD)
	var to_bone := K.space("head")
	for side: float in [-1.0, 1.0]:
		var d := Vector3(ROOT_DIR.x * side, ROOT_DIR.y, ROOT_DIR.z).normalized()
		var surf: Vector3 = H.HEAD_C + maxf(H._cap_r(d).length(), H._head_r(d).length()) * d
		var root := surf - d * 0.012
		var pts := []
		for q: Vector3 in LINE:
			pts.append(to_bone * (root + Vector3(q.x * side, q.y, q.z)))
		var path := K.spline(pts, 28)
		var cnt := path.size()
		b.group()
		b.paint(Color(1, 1, 1, 1), 0.0)
		var fr: Array = K.frames(path, to_bone.basis * Vector3.BACK)
		var rings := []
		for i in cnt:
			var t := float(i) / (cnt - 1)
			var ring := []
			for j in 12:
				var a := TAU * j / 12.0
				var rg := 1.0 + 0.07 * pow(absf(sin(t * 30.0)), 0.7) * (1.0 - t)
				var r := lerpf(R0, 0.0022, pow(t, 0.9)) * rg
				ring.append((path[i] as Vector3) + ((fr[i][0] as Vector3) * cos(a) + (fr[i][1] as Vector3) * sin(a)) * r)
			rings.append(ring)
		var uv2s := []
		for i in cnt:
			uv2s.append(Vector2(float(i) / (cnt - 1), 0.0))
		b.tube(rings, true, uv2s)
		# the ring of light round its root, standing just proud of the hair
		var c: Vector3 = to_bone * (surf + d * 0.002)
		var nn: Vector3 = (to_bone.basis * d).normalized()
		var xa := nn.cross(Vector3.UP if absf(nn.y) < 0.9 else Vector3.RIGHT).normalized()
		var ya := nn.cross(xa)
		var rws := []
		var uvs := []
		for i in 25:
			var a := TAU * float(i) / 24.0
			var q: Vector3 = c + (xa * cos(a) + ya * sin(a)) * (R0 + 0.0035)
			var dd := (q - c).normalized()
			var row := []
			var urow := []
			for j in 9:
				var bb := TAU * float(j) / 8.0
				row.append(q + dd * cos(bb) * 0.0034 + nn * sin(bb) * 0.0034)
				urow.append(Vector2(float(i) / 24.0, 0.0))
			rws.append(row)
			uvs.append(urow)
		b.group()
		b.paint(Color(1, 1, 1, 1), 1.0)
		b.grid(rws, func(p: Vector3) -> Vector3:
			var f := p - c
			var fp := f - nn * f.dot(nn)
			return p - (c + fp.normalized() * (R0 + 0.0035)), false, uvs)
	_cache["horns"] = b.commit_rigid()
	return _cache["horns"]


const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 way[6];      // up the middle of his left horn, from the ring's own place to the tip
uniform vec3 lie;         // which way the ring looks there
varying float part;
varying vec2 u2;
varying float flies;
float beat(float t, float a, float b, float c, float d) { return smoothstep(a, b, t) * (1.0 - smoothstep(c, d, t)); }
// a place on the horn, 0 the ring's own .. 1 the tip and on past it
vec3 on_horn(float s) {
	float x = clamp(s, 0.0, 1.0) * 5.0;
	int i = min(int(x), 4);
	return mix(way[i], way[i + 1], x - float(i)) + (way[5] - way[4]) * 5.0 * max(s - 1.0, 0.0);
}
vec3 horn_way(float s) {
	float x = clamp(s, 0.0, 1.0) * 5.0;
	int i = min(int(x), 4);
	return normalize(mix(lie, way[i + 1] - way[i], smoothstep(0.0, 0.25, s)));
}
// one throw, begun at 0: up the horn, over, down the other, a bounce or two; done at 1.75 s
void toss(float t, float high, out vec3 at, out vec3 up, out float air) {
	float lift = smoothstep(0.0, 0.26, t);
	float f = clamp((t - 0.22) / 0.95, 0.0, 1.0);
	float s = lift * lift * 1.25;
	at = on_horn(s);
	up = horn_way(s);
	if (f > 0.0) {
		vec3 from = on_horn(1.25);
		vec3 to = vec3(-from.x, from.yz);
		at = mix(from, to, f) + vec3(0.0, high * 4.0 * f * (1.0 - f), 0.0);
		vec3 u = horn_way(1.0);
		float a = mix(atan(u.x, u.y), -atan(u.x, u.y) - TAU, smoothstep(0.0, 1.0, f));
		up = normalize(vec3(sin(a) * length(u.xy), cos(a) * length(u.xy), u.z));
	}
	if (f >= 1.0) {
		float g = t - 1.17;
		float down = 1.25 * max(1.0 - g * g * 26.0, 0.0);
		down += 0.42 * beat(g, 0.2, 0.3, 0.3, 0.41) + 0.15 * beat(g, 0.41, 0.47, 0.47, 0.55);
		at = on_horn(down) * vec3(-1.0, 1.0, 1.0);
		up = horn_way(down) * vec3(-1.0, 1.0, 1.0);
	}
	air = beat(t, 0.1, 0.3, 1.1, 1.36);
}
void vertex() {
	part = CUSTOM0.w;
	u2 = UV2;
	flies = 0.0;
	float sd = VERTEX.x < 0.0 ? -1.0 : 1.0;
	float t = mod(TIME, 10.0);
	if (part > 0.5) {
		// (the second throw starts from the other horn)
		bool second = t > 5.0;
		float t2 = second ? t - 7.4 : t - 2.6;
		vec3 at;
		vec3 up;
		toss(max(t2, 0.0), (sd > 0.0) == second ? 0.075 : 0.145, at, up, flies);
		float start = second ? -sd : sd;
		vec3 q = vec3(VERTEX.x * sd, VERTEX.yz) - way[0];
		vec3 n = vec3(NORMAL.x * sd, NORMAL.yz);
		vec3 k = cross(lie, up);
		float sn = length(k);
		float cs = dot(lie, up);
		if (sn < 0.001) {
			k = vec3(0.0, 0.0, 1.0);
		} else {
			k /= sn;
		}
		q = q * cs + cross(k, q) * sn + k * dot(k, q) * (1.0 - cs);
		n = n * cs + cross(k, n) * sn + k * dot(k, n) * (1.0 - cs);
		q = q * (1.0 + 0.65 * flies) + n * 0.0022 * flies;
		VERTEX = vec3((at.x + q.x) * start, at.yz + q.yz);
		NORMAL = vec3(n.x * start, n.yz);
	} else {
		// the horns: nyah nyah, a whip as the ring leaves, a nod as one lands
		float w = 0.021 * beat(t, 1.0, 1.25, 2.3, 2.6) * sin(TAU * 2.0 * (t - 1.0));
		for (int i = 0; i < 2; i++) {
			float g = t - (i == 0 ? 2.6 : 7.4);
			w += sd * 0.016 * smoothstep(0.1, 0.24, g) * exp(-max(g - 0.24, 0.0) * 6.0) * cos(max(g - 0.24, 0.0) * 24.0);
			w += sd * 0.014 * smoothstep(1.2, 1.3, g) * exp(-max(g - 1.3, 0.0) * 6.0) * cos(max(g - 1.3, 0.0) * 24.0);
		}
		VERTEX.x += w * u2.x * u2.x * 1.4;
		VERTEX.y -= abs(w) * 0.25 * u2.x * u2.x;
	}
}
vec3 hue(float h) { return clamp(abs(fract(h + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0); }
void fragment() {
	if (part < 0.5) {
		float t = u2.x;
		vec3 c = mix(vec3(0.05, 0.035, 0.05), vec3(0.55, 0.06, 0.12), smoothstep(0.35, 1.0, t));
		// the growth rings, a little darker in their grooves (faded where they would shimmer)
		float rg = pow(abs(sin(t * 30.0)), 0.7);
		rg = mix(rg, 0.6, smoothstep(0.3, 1.0, fwidth(t * 30.0) / 3.0));
		c *= 0.75 + 0.3 * rg;
		ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
		ROUGHNESS = mix(0.35, 0.15, t);
		SPECULAR = 0.65;
	} else {
		vec3 rgb = hue(fract(UV.x - TIME * 0.075));
		ALBEDO = pow(rgb * 0.6, vec3(2.2));
		ROUGHNESS = 0.3;
		EMISSION = pow(max(mix(rgb, vec3(1.0), 0.15 * flies), vec3(0.0)), vec3(2.2)) * (0.9 + 0.9 * flies);
	}
}
"""
