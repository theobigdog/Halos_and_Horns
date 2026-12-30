# Mount Sock, the landmark of the map Lost & Found: a mountain of single lost socks, 8 m high. Kind "lf_mount" (lost_pieces.gd).
# Origin: the floor in its middle, north = -z. True size only.
#
# Three ridges to walk up (south-east, south-west, north-west; the other faces are steep) and a giant scarf up the south face, 46 degrees all the
# way (one stands on 50 at most: player.gd), a flat top, a tunnel from west to east through a chamber in its heart
# (one giant sock: its cuff in the west, a hole in its toes in the east; an angel has to crouch) and a burrow from the north foot to the
# chamber and out beside the slide (dark socks, demons only).
#
# Shape, socks and textures are worked out ahead: tools/make_sock_mountain.py, then tools/bake_sock_mountain.gd, into
# assets/lost_found. Here they are only loaded and get their surfaces. COLOR: r light and shade, g how much of the texture's first
# map (UV) against its second (UV2), b how faded the socks are there. No particles, no instance uniforms.
extends RefCounted

const SIZE := Vector3(20.4, 8.2, 20.6)
const DIR := "res://assets/lost_found/"
const PARTS := ["lm_heap", "lm_knit", "lm_socks"]
const SLAB := 0.07                      # m from the line the scarf is laid along to where feet stand: as thick as the scarf
const LAMP := Vector3(0.0, 1.95, 0.0)   # where the chamber's lamp hangs

const TILT := """
// the normal tilted by m, given in the frame of q as it lies on the surface
vec3 tilted(vec3 n, vec3 p, vec2 q, vec3 m) {
	vec3 px = dFdx(p); vec3 py = dFdy(p);
	vec2 qx = dFdx(q); vec2 qy = dFdy(q);
	vec3 a = cross(py, n); vec3 b = cross(n, px);
	vec3 t = a * qx.x + b * qy.x;
	vec3 u = a * qx.y + b * qy.y;
	float k = inversesqrt(max(max(dot(t, t), dot(u, u)), 1e-20)) * sign(dot(cross(px, py), n));
	return normalize(t * k * m.x + u * k * m.y + n * m.z);
}
// a color in its shade: shade in cloth is warm; dark wool is lifted, white stays white (most of the heap lies out of the sun)
vec3 cloth(vec3 c, float s) { return pow(max(c, vec3(0.0)), vec3(0.80)) * 1.06 * mix(vec3(0.27, 0.205, 0.22), vec3(1.0), clamp(s, 0.0, 1.0)); }
"""

# The heap: hundreds of socks lying every way. A face lies in two flat maps of the texture; the higher sock of the two is seen.
const HEAP := """
varying vec3 at;
uniform sampler2D socks : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bumps : filter_linear_mipmap_anisotropic, repeat_enable;
vec3 h3(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.xxy + p.yxx) * p.zyx); }
// which drift a spot belongs to: rgb its wool, a how sure
vec4 drift(vec3 p) {
	vec3 c = floor(p); float d1 = 9.0; float d2 = 9.0; float id = 0.0;
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) for (int z = -1; z <= 1; z++) {
		vec3 q = c + vec3(float(x), float(y), float(z)); vec3 h = h3(q + 40.0);
		float d = distance(p, q + 0.15 + 0.7 * h);
		if (d < d1) { d2 = d1; d1 = d; id = fract(h.x * 7.0 + h.y * 3.0); } else if (d < d2) { d2 = d; }
	}
	vec3 w = id < 0.20 ? vec3(0.95, 0.88, 0.74) : id < 0.36 ? vec3(0.92, 0.20, 0.13) : id < 0.53 ? vec3(1.00, 0.62, 0.12) : id < 0.69 ? vec3(0.95, 0.38, 0.55)
		: id < 0.84 ? vec3(0.25, 0.52, 0.92) : id < 0.93 ? vec3(0.52, 0.40, 0.80) : vec3(0.16, 0.62, 0.56);
	return vec4(w, smoothstep(0.02, 0.16, d2 - d1));
}
void vertex() { at = VERTEX; }
void fragment() {
	vec4 a = texture(bumps, UV);
	vec4 b = texture(bumps, UV2);
	float w = COLOR.g;
	// (the heights a little blurred: whole socks lie on top of each other, not single stitches)
	float d = w > 0.995 ? 1.0 : (texture(bumps, UV, 3.0).b - texture(bumps, UV2, 3.0).b) * 0.7 * min(w, 1.0 - w) * 4.0 + (w - 0.5) * 2.0;
	float soft = max(fwidth(d), 0.02);
	float first = w > 0.995 ? 1.0 : smoothstep(-soft, soft, d);
	vec3 c = mix(texture(socks, UV2).rgb, texture(socks, UV).rgb, first);
	float seam = w > 0.995 ? 0.0 : exp(-abs(d) * 9.0) * smoothstep(0.0, 0.12, min(w, 1.0 - w));
	vec2 xa = a.rg * 2.0 - 1.0;
	vec2 xb = b.rg * 2.0 - 1.0;
	vec3 na = tilted(NORMAL, VERTEX, UV, vec3(xa, sqrt(max(1.0 - dot(xa, xa), 0.05))));
	vec3 nb = tilted(NORMAL, VERTEX, UV2, vec3(xb, sqrt(max(1.0 - dot(xb, xb), 0.05))));
	NORMAL = normalize(mix(nb, na, first));
	c = mix(c, dot(c, vec3(0.30, 0.55, 0.15)) * vec3(1.05, 1.0, 0.95), COLOR.b * 0.22);   // (drifts of faded ones)
	// the socks lie sorted a little, as they came in: from across the hall patches of one color, up close every sock its own
	vec4 dr = drift(at / 2.3 + (c - 0.4) * 0.22);
	float lum = dot(c, vec3(0.30, 0.55, 0.15));
	c = mix(c, dr.rgb * (0.34 + 1.35 * lum), 0.60 * dr.a);
	ALBEDO = cloth(c, COLOR.r * (1.0 - 0.55 * seam));
	ROUGHNESS = 0.96;
	SPECULAR = 0.18;
}
"""

# The socks lying on it and sticking out of it: thirty-two of them in one texture, cuff to toes.
const SOCKS := """
uniform sampler2D socks : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D bumps : filter_linear_mipmap_anisotropic, repeat_disable;
void fragment() {
	vec2 x = texture(bumps, UV).rg * 2.0 - 1.0;
	NORMAL = tilted(NORMAL, VERTEX, UV * vec2(5.0, 16.0), vec3(x, sqrt(max(1.0 - dot(x, x), 0.05))));
	ALBEDO = cloth(texture(socks, UV).rgb, COLOR.r);
	ROUGHNESS = 0.96;
	SPECULAR = 0.18;
}
"""

# Giant knitting: the scarf and the big socks around the ways through. UV in meters, across it and along it; UV2.x which of them it is
# (0 the scarf, 1 the tunnel's cuff, 2 its toes, 3 the burrow), UV2.y meters from the mouth (inside: below 0; a tassel: 100 or 101).
const KNIT := """
float h2(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
// a stitch: two fat strands leaning together. x: how high; y: which row it belongs to
vec2 stitch(vec2 p, float w, float rib) {
	float c = p.x / w;
	float x = fract(c) - 0.5;
	float r = p.y / (w * 0.82) + abs(x) * 1.1;
	float a = abs(x) * 4.0 - 1.0;
	float f = fract(r);
	float h = sqrt(max(1.0 - a * a * 0.96, 0.0)) * (0.40 + 0.60 * sqrt(max(4.0 * f * (1.0 - f), 0.0)));
	return vec2(h + rib * 0.8 * cos(c * 3.14159), floor(r));
}
void fragment() {
	float look = floor(UV2.x + 0.5);
	bool tassel = look < 0.5 && UV2.y > 50.0;
	float w = look < 0.5 ? 0.112 : (look < 2.5 ? 0.082 : 0.050);
	float deep = abs(UV2.y);
	float rib = look > 2.5 ? 0.6 : ((look > 0.5 && look < 1.5) ? 1.0 - step(0.62, deep) : 0.0);
	vec2 p = UV;
	float e = w * 0.05;
	vec2 s = stitch(p, w, rib);
	vec2 g = vec2(stitch(p + vec2(e, 0.0), w, rib).x - s.x, stitch(p + vec2(0.0, e), w, rib).x - s.x) / e * w * 0.24;
	float seen = 1.0 - smoothstep(0.22, 0.85, length(fwidth(p)) / w);
	float row = s.y * w * 0.82;                       // (a color changes at a stitch)
	float d = look < 0.5 ? row : (UV2.y < 0.0 ? -row : row);
	vec3 c;
	vec3 cream = vec3(0.953, 0.902, 0.800);
	if (look < 0.5) {
		float b = tassel ? (UV2.y > 100.5 ? 0.4 : 1.6) : mod(row, 2.7);
		c = b < 0.95 ? vec3(0.820, 0.240, 0.360) : (b < 1.35 ? cream : (b < 2.3 ? vec3(0.965, 0.755, 0.235) : cream));
	} else if (look < 2.5) {
		float end = look < 1.5 ? 0.62 : 1.05;
		c = d < end ? vec3(0.930, 0.665, 0.180) : (mod(d - end, 0.92) < 0.46 ? vec3(0.300, 0.610, 0.835) : cream);
	} else {
		c = mod(d + 0.1, 0.9) < 0.14 ? vec3(0.430, 0.355, 0.560) : vec3(0.265, 0.275, 0.325);
	}
	c *= 0.95 + 0.09 * h2(vec2(floor(p.x / w), s.y));
	float lit = mix(0.86, 0.50 + 0.52 * clamp(s.x, 0.0, 1.0), seen);
	if (tassel) {                                      // a twisted end
		float t = fract(UV.y * 22.0 + UV.x * 5.0);
		lit = 0.62 + 0.42 * sin(t * 3.14159);
	} else {
		NORMAL = tilted(NORMAL, VERTEX, UV, normalize(vec3(-g * seen, 1.0)));
	}
	ALBEDO = cloth(pow(max(c, vec3(0.0)), vec3(2.2)), COLOR.r * lit) * 0.92;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
"""

static var _mats := {}


static func meshes() -> Array:
	return PARTS.map(func(b: String) -> Array: return [b, load(DIR + "mount_%s.res" % b.trim_prefix("lm_"))])


static func solids() -> Array:
	return [[load(DIR + "mount_solid.res"), Vector3.ZERO], [_under_scarf(), Vector3.ZERO]]


# What the scarf lies on, all in one piece. (The heap's solid is made of triangles, and where two of them meet the engine takes the edge
# for up to 5 degrees steeper than both: on a slope this near to the 50 one stands on, that was a wall, and whoever crossed one of those
# edges stood still there for good. A slab has no edges on its way up.) The line is slide_y in tools/make_sock_mountain.py; it dives into
# the heap where the scarf runs out at its foot, and to both sides.
static func _under_scarf() -> ConvexPolygonShape3D:
	var pts := PackedVector3Array()
	for z: float in [0.3, 0.9, 1.05, 1.2, 1.35, 1.5, 8.7]:
		var bend := clampf((z - 0.9) / 0.6, 0.0, 1.0)
		var steep := 1.027 * bend
		var y := 8.0 - 1.027 * (0.3 * bend * bend + maxf(z - 1.5, 0.0)) + SLAB * sqrt(1.0 + steep * steep)
		for side: float in [-1.0, 1.0]:
			pts.append(Vector3(0.7 * side, y, z))
			pts.append(Vector3(0.95 * side, y - 0.06, z))
			pts.append(Vector3(0.95 * side, y - 0.5, z))
	var c := ConvexPolygonShape3D.new()
	c.points = pts
	return c


static func owns(b: String) -> bool:
	return b.begins_with("lm_")


static func material(b: String) -> Material:
	if not _mats.has(b):
		var m := ShaderMaterial.new()
		# (from both sides: a sock's edge can lift off the heap, and a camera that dips into it still sees socks)
		m.shader = load("res://scripts/shader_ahead.gd").of("shader_type spatial;\nrender_mode diffuse_burley, cull_disabled;\n" + TILT + {"lm_heap": HEAP, "lm_socks": SOCKS, "lm_knit": KNIT}[b])
		if b != "lm_knit":
			var f := "sock_heap" if b == "lm_heap" else "socks"
			m.set_shader_parameter("socks", load(DIR + f + ".webp"))
			m.set_shader_parameter("bumps", load(DIR + f + "_n.webp"))
		_mats[b] = m
	return _mats[b]


# (fx_warmup.gd: one of each shader made here)
static func materials() -> Array:
	return PARTS.map(material)


static func dress(_mi: MeshInstance3D, _b: String) -> void:
	pass
