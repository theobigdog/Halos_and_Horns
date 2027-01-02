# Small one-shot visual effects, shared by everything (hits, possessions, skills, blasts...).
#
# The look (Nov 24, to match fire.gd's Hellfire): no particle systems at all. Each effect is ONE mesh
# whose pieces a shader moves and shades: soft billowing lumps that swell, lift and get eaten away by
# noise (puff, smoke, dust, fireballs), streaking sparks with hot heads, chunky faceted bits that tumble,
# fall and bounce, twinkling four-point stars, flat or camera-facing shockwave rings, a glowing burn-away
# for dissolving props. A tween runs the effect's "age" from 0 to 1, then it frees itself.
# Meshes and materials are made once and shared by every effect; per-effect differences (colour, size,
# seed...) are instance uniforms, so lots of hits at once stay cheap. Variety comes from hashes of the
# position (never the shared random numbers: particle systems use those and shift seeded test maps).
# Heavenly things lean gold/white, hellish ones red/orange/black with smouldering edges.
extends RefCounted

static var quality := 1    # graphics quality (graphics.gd): 0 low, 1 medium, 2 high
static var _cache := {}


# --- shaders ---------------------------------------------------------------------------------

const NOISE := """
float hash3(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}
float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float fbm2(vec3 p) {
	return vnoise(p) * 0.65 + vnoise(p * 2.07 + vec3(7.1, 1.3, 4.7)) * 0.35;
}
// heat -> soot, crimson, red, orange, yellow-white (HDR, so the hot part blooms)
vec3 fire_ramp(float k) {
	vec3 c = mix(vec3(0.04, 0.012, 0.02), vec3(0.32, 0.03, 0.07), smoothstep(-0.25, 0.2, k));
	c = mix(c, vec3(1.6, 0.16, 0.03), smoothstep(0.15, 0.42, k));
	c = mix(c, vec3(2.6, 0.75, 0.08), smoothstep(0.42, 0.72, k));
	c = mix(c, vec3(3.2, 2.2, 0.8), smoothstep(0.78, 1.05, k));
	return c;
}
// the heavenly version: pale cloud, gold, white-hot
vec3 holy_ramp(float k) {
	vec3 c = mix(vec3(0.75, 0.68, 0.55), vec3(1.5, 1.1, 0.45), smoothstep(-0.1, 0.35, k));
	c = mix(c, vec3(2.6, 2.1, 1.1), smoothstep(0.4, 0.75, k));
	c = mix(c, vec3(3.2, 3.1, 2.7), smoothstep(0.8, 1.05, k));
	return c;
}
"""

# Billows: a mesh of sphere lumps (each vertex knows its lump's centre (COLOR.rgb), a random number
# (COLOR.a), its radius and start delay (UV2)). The lumps swell from small, move out (spread) and up
# (rise), wobble with noise, and the fragment shader eats them away from the rim inwards as they age.
const BILLOW_HEAD := """
instance uniform float age = 0.0;
instance uniform float seed = 0.0;
instance uniform vec4 tint : source_color = vec4(1.0);
instance uniform float spread = 0.5;
instance uniform float rise = 0.3;
instance uniform float glow = 0.0;     // billow: emission; fireball: starting heat
instance uniform float ember = 0.0;    // billow: smouldering edges; fireball: 1 = heavenly (gold)
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
varying vec3 vn;
varying float va;
varying float vs;
varying float valive;
NOISE
void vertex() {
	vec3 c = COLOR.rgb * 2.0 - 1.0;
	float s = COLOR.a;
	float delay = UV2.y;
	float a = clamp((age - delay) / max(1.0 - delay, 0.01), 0.0, 1.0);
	float e = 1.0 - (1.0 - a) * (1.0 - a) * (1.0 - a);
	vec3 n = normalize(VERTEX - c);
	float d = vnoise(n * 2.2 + vec3(s * 9.0 + seed, -TIME * 1.3 - s * 4.0, s * 3.0));
	float grow = mix(0.25, 1.0, e) * (0.78 + 0.44 * d);
	vec3 center = c * (1.0 + spread * e) + vec3(0.0, rise * e * (0.6 + 0.8 * s), 0.0);
	VERTEX = center + n * UV2.x * grow;
	NORMAL = n;
	vn = n;
	va = a;
	vs = s;
	valive = step(delay, age) * step(age, 0.999);
}
float soft_edge(vec2 suv, float dtex, vec3 vtx, mat4 ip, float dist) {
	vec4 v = ip * vec4(suv * 2.0 - 1.0, dtex, 1.0);
	return clamp((vtx.z - v.z / v.w) / dist, 0.0, 1.0);
}
"""

# Lit soft smoke / dust / magic puffs: shaded by the real lights (soft wrap), darker underneath,
# optional glow (bright colours) and smouldering ember edges (dark hellish smoke).
const BILLOW_SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_lambert_wrap, specular_disabled;
HEAD
void fragment() {
	float fres = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float n = fbm2(vn * 2.4 + vec3(vs * 7.0 + seed, -TIME * 0.9, vs * 2.0));
	float body = n * 0.55 + pow(fres, 0.8) * 0.75;
	float thr = 0.15 + va * 1.05;
	float m = smoothstep(thr, thr + 0.35, body);
	float band = smoothstep(thr - 0.02, thr + 0.03, body) * (1.0 - smoothstep(thr + 0.03, thr + 0.12, body));
	float shade = mix(0.55, 1.0, vn.y * 0.5 + 0.5) * (0.85 + 0.3 * n);
	ALBEDO = tint.rgb * shade;
	ROUGHNESS = 1.0;
	EMISSION = tint.rgb * glow * (1.0 - va) * (0.5 + 0.7 * fres)
			+ vec3(2.2, 0.45, 0.06) * ember * band * (1.0 - va) * (1.0 - va);
	ALPHA = clamp(tint.a * m * smoothstep(0.0, 0.45, fres) * valive
			* soft_edge(SCREEN_UV, texture(depth_tex, SCREEN_UV).r, VERTEX, INV_PROJECTION_MATRIX, 0.3), 0.0, 1.0);
}
"""

# Fireballs: the same billowing lumps, burning: white-hot where you look into them, crimson at the rim,
# cooling to soot as they age and lift (gold and white for heavenly ones).
const FIREBALL_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, fog_disabled;
HEAD
void fragment() {
	float fres = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float n = fbm2(vn * 2.6 + vec3(vs * 7.0 + seed, -TIME * 2.2, vs * 2.0));
	float k = fres * 0.8 + (n - 0.5) * 0.9 + glow - va * 1.3;
	ALBEDO = mix(fire_ramp(k), holy_ramp(k), ember) * tint.rgb;
	ALPHA = clamp(smoothstep(-0.4, -0.05, k) * smoothstep(0.0, 0.35, fres + (n - 0.5) * 0.4) * tint.a * valive
			* soft_edge(SCREEN_UV, texture(depth_tex, SCREEN_UV).r, VERTEX, INV_PROJECTION_MATRIX, 0.25), 0.0, 1.0);
}
"""

# Sparks: camera-facing streaks flying out of a point (each quad's random numbers in its COLOR),
# slowed by drag, pulled by gravity, stretched along their motion, white-hot heads cooling to the tint.
const SPARK_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, skip_vertex_transform, fog_disabled;
instance uniform float age = 0.0;
instance uniform float seed = 0.0;
instance uniform vec4 tint : source_color = vec4(1.0);
instance uniform float speed = 5.0;
instance uniform float life = 0.6;
instance uniform float grav = 2.0;
instance uniform float size = 0.05;
instance uniform float up = 0.25;
varying vec2 uvv;
varying float vf;
varying float vh;
void vertex() {
	vec4 r = fract(COLOR + vec4(seed * 0.618, seed * 0.382, seed * 0.271, seed * 0.159));
	float z = r.x * 2.0 - 1.0;
	float ph = r.y * 6.2831853;
	float rz = sqrt(1.0 - z * z);
	vec3 d = normalize(vec3(rz * cos(ph), z, rz * sin(ph)) + vec3(0.0, up, 0.0));
	float sp = speed * mix(0.35, 1.0, r.z);
	float lt = clamp(age / mix(0.45, 1.0, r.w), 0.0, 1.0);
	float t = age * life;
	float k = 3.0;
	float ek = exp(-k * t);
	vec3 p = d * sp * (1.0 - ek) / k - vec3(0.0, grav, 0.0) * (t / k - (1.0 - ek) / (k * k));
	vec3 v = d * sp * ek - vec3(0.0, grav, 0.0) * (1.0 - ek) / k;
	vec3 pv = (MODELVIEW_MATRIX * vec4(p, 1.0)).xyz;
	vec3 vv = (MODELVIEW_MATRIX * vec4(v, 0.0)).xyz;
	vec2 ax = length(vv.xy) > 0.001 ? normalize(vv.xy) : vec2(0.0, 1.0);
	vec2 px = vec2(-ax.y, ax.x);
	float fade = 1.0 - lt;
	float w = size * mix(0.35, 1.0, fade);
	float len = w * 1.5 + length(vv.xy) * 0.04;
	VERTEX = pv + vec3(ax * (UV.y - 1.0) * len + px * (UV.x - 0.5) * w * 2.0, 0.0);
	uvv = UV;
	vf = fade * step(lt, 0.999);
	vh = r.w;
}
void fragment() {
	float x = abs(uvv.x - 0.5) * 2.0;
	float a = (1.0 - x * x) * smoothstep(0.0, 0.7, uvv.y);
	float flick = 0.75 + 0.25 * sin(TIME * 40.0 + vh * 60.0);
	vec3 c = mix(tint.rgb * 2.2, vec3(3.0, 2.8, 2.4), vf * vf * 0.7 * uvv.y);
	ALBEDO = c * a * vf * flick * tint.a;
}
"""

# Stars: twinkling four-point stars (with a fainter diagonal cross), spread along `span` with a bit
# of jitter, popping in one after another (ripple). One big one is a hot flash.
const STAR_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, skip_vertex_transform, fog_disabled;
instance uniform float age = 0.0;
instance uniform float seed = 0.0;
instance uniform vec4 tint : source_color = vec4(1.0);
instance uniform vec3 span = vec3(0.0);
instance uniform float size = 0.2;
instance uniform float ripple = 0.0;
instance uniform float jitter = 0.0;
instance uniform float power = 1.0;
instance uniform float lift = 0.0;
varying vec2 uvv;
varying float vk;
varying float vtw;
void vertex() {
	vec4 r = COLOR;
	float local = clamp((age - r.r * ripple) / max(1.0 - ripple, 0.01), 0.0, 1.0);
	float env = smoothstep(0.0, 0.12, local) * (1.0 - smoothstep(0.25, 1.0, local));
	vec3 c = span * r.r + (fract(r.gba + seed * vec3(0.31, 0.17, 0.23)) - 0.5) * 2.0 * jitter + vec3(0.0, lift * local, 0.0);
	vec4 v = MODELVIEW_MATRIX * vec4(c, 1.0);
	float sz = size * mix(0.65, 1.2, r.b) * mix(0.4, 1.0, env);
	float ang = TIME * (r.g - 0.5) * 2.0 + r.a * 3.0;
	vec2 q = (UV - 0.5) * sz;
	q = vec2(q.x * cos(ang) - q.y * sin(ang), q.x * sin(ang) + q.y * cos(ang));
	VERTEX = v.xyz + vec3(q, 0.0);
	uvv = UV;
	vk = env * step(0.0001, local) * step(local, 0.999);
	vtw = 0.55 + 0.45 * sin(TIME * 21.0 + r.g * 40.0 + seed * 7.0);
}
void fragment() {
	vec2 p = (uvv - 0.5) * 2.0;
	float ax = abs(p.x);
	float ay = abs(p.y);
	float rays = exp(-ax * 16.0) * max(1.0 - ay, 0.0) + exp(-ay * 16.0) * max(1.0 - ax, 0.0);
	vec2 pd = vec2(p.x + p.y, p.x - p.y) * 0.7071;
	float rays2 = (exp(-abs(pd.x) * 20.0) * max(1.0 - abs(pd.y) * 1.6, 0.0) + exp(-abs(pd.y) * 20.0) * max(1.0 - abs(pd.x) * 1.6, 0.0)) * 0.4;
	float core = exp(-dot(p, p) * 22.0);
	float halo = exp(-dot(p, p) * 5.0) * 0.25;
	float i = (rays + rays2 + core * 1.6 + halo) * vk * vtw * power;
	ALBEDO = mix(tint.rgb, vec3(1.0), core * 0.7) * i * 1.8;
}
"""

# A shockwave: a bright ring rushing outwards, lying flat on the ground (face 0) or facing the camera.
const RING_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, skip_vertex_transform, fog_disabled;
instance uniform float age = 0.0;
instance uniform float seed = 0.0;
instance uniform vec4 tint : source_color = vec4(1.0);
instance uniform float radius = 3.0;
instance uniform float face = 0.0;
instance uniform float width = 0.1;
instance uniform float power = 1.5;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
varying vec2 rp;
NOISE
void vertex() {
	vec2 q = UV * 2.0 - 1.0;
	float R = radius * 1.1;
	vec3 o = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	if (face > 0.5) {
		VERTEX = o + vec3(q * R, 0.0);
	} else {
		VERTEX = (MODELVIEW_MATRIX * vec4(q.x * R, 0.0, q.y * R, 1.0)).xyz;
	}
	rp = q * 1.1;
}
void fragment() {
	float r = length(rp);
	float e = 1.0 - pow(max(1.0 - age, 0.0), 3.0);
	float rr = mix(0.06, 1.0, e);
	float w = width * (0.6 + age);
	float ring = exp(-pow(abs((r - rr) / w), 2.0));
	float ang = atan(rp.y, rp.x);
	float br = 0.65 + 0.7 * vnoise(vec3(cos(ang) * 3.0, sin(ang) * 3.0, seed * 5.0 + age * 3.0));
	float fade = 1.0 - age;
	vec3 c = mix(tint.rgb, vec3(1.0), ring * fade * 0.5);
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
	float soft = clamp((VERTEX.z - v.z / v.w) / 0.25, 0.0, 1.0);
	ALBEDO = c * ring * br * fade * fade * power * tint.a * mix(soft, 1.0, 1.0 - face);
}
"""

# Debris: faceted chunks (each vertex relative to its chunk's centre, the chunk's random numbers in
# COLOR) thrown in a cone around `dir_n`, falling, tumbling, bouncing once off `floor_y`, shrinking away.
# `hot` makes them glowing embers that cool down (blasts).
const DEBRIS_SHADER := """
shader_type spatial;
render_mode cull_back;
instance uniform float age = 0.0;
instance uniform float seed = 0.0;
instance uniform vec4 tint : source_color = vec4(1.0);
instance uniform vec3 dir_n = vec3(0.0, 1.0, 0.0);
instance uniform float speed = 3.0;
instance uniform float cone = 0.9;
instance uniform float life = 1.0;
instance uniform float floor_y = -100.0;
instance uniform float size = 0.08;
instance uniform float hot = 0.0;
varying float vr;
varying float vheat;
vec3 rot(vec3 v, vec3 ax, float a) {
	return v * cos(a) + cross(ax, v) * sin(a) + ax * dot(ax, v) * (1.0 - cos(a));
}
void vertex() {
	vec4 r = fract(COLOR + vec4(seed * 0.618, seed * 0.382, seed * 0.271, seed * 0.159));
	vec3 upv = normalize(dir_n);
	vec3 side = abs(upv.y) < 0.9 ? normalize(cross(upv, vec3(0.0, 1.0, 0.0))) : normalize(cross(upv, vec3(1.0, 0.0, 0.0)));
	vec3 side2 = cross(upv, side);
	float th = cone * sqrt(r.x);
	float ph = r.y * 6.2831853;
	vec3 d = upv * cos(th) + (side * cos(ph) + side2 * sin(ph)) * sin(th);
	vec3 v0 = d * speed * mix(0.45, 1.0, r.z);
	float G = 14.0;
	float t = age * life;
	float th_hit = (v0.y + sqrt(max(v0.y * v0.y - 2.0 * G * floor_y, 0.0))) / G;
	vec3 p;
	float spin_t;
	if (t < th_hit) {
		p = v0 * t + vec3(0.0, -0.5 * G * t * t, 0.0);
		spin_t = t;
	} else {
		vec3 ph_ = v0 * th_hit + vec3(0.0, -0.5 * G * th_hit * th_hit, 0.0);
		vec3 v1 = vec3(v0.x * 0.45, -(v0.y - G * th_hit) * 0.3, v0.z * 0.45);
		float u = t - th_hit;
		p = ph_ + v1 * u + vec3(0.0, -0.5 * G * u * u, 0.0);
		p.y = max(p.y, floor_y);
		spin_t = th_hit + u * 0.3;
	}
	vec3 ax = normalize(vec3(r.w - 0.5, r.x - 0.5, r.z - 0.5) + vec3(0.001));
	float ang = spin_t * mix(6.0, 16.0, r.w) + r.y * 6.0;
	float sc = size * (1.0 - smoothstep(0.7, 1.0, age));
	VERTEX = rot(VERTEX * sc, ax, ang) + p;
	NORMAL = rot(NORMAL, ax, ang);
	vr = r.w;
	vheat = hot * clamp(1.0 - age * 1.5 + r.z * 0.3, 0.0, 1.0);
}
void fragment() {
	float facet = 0.55 + 0.45 * fract(vr * 13.7 + dot(NORMAL, vec3(3.1, 5.7, 1.3)));
	ALBEDO = tint.rgb * (0.7 + 0.5 * vr);
	ROUGHNESS = 0.85;
	EMISSION = mix(vec3(1.4, 0.18, 0.02), vec3(2.4, 0.8, 0.1), vheat * vheat * vheat) * vheat * facet * 1.3;
}
"""

# Dissolving props: burnt away top-first in noisy patches, with a glowing edge eating through them.
const DISSOLVE_SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform bool use_tex = true;
uniform bool use_vc = false;
uniform bool scissor = false;
uniform float rough = 0.8;
instance uniform float burn = 0.0;
instance uniform vec4 edge : source_color = vec4(1.0, 0.42, 0.1, 1.0);
instance uniform vec3 origin = vec3(0.0);
instance uniform float height = 1.0;
varying vec3 wp;
NOISE
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec4 c = tint;
	if (use_tex) {
		c *= texture(tex, UV);
	}
	if (use_vc) {
		c *= COLOR;
	}
	if (scissor && c.a < 0.5) {
		discard;
	}
	float h = clamp((wp.y - origin.y) / max(height, 0.01), 0.0, 1.0);
	float n = fbm2(wp * 3.2);
	float v = n * 0.6 + (1.0 - h) * 0.4;
	float thr = burn * 1.12 - 0.08;
	if (v < thr) {
		discard;
	}
	float g = 1.0 - smoothstep(0.0, 0.07, v - thr);
	float charred = 1.0 - smoothstep(0.0, 0.2, v - thr);
	ALBEDO = c.rgb * mix(1.0, 0.12, charred * step(0.001, burn)) * (FRONT_FACING ? 1.0 : 0.25);
	ROUGHNESS = rough;
	EMISSION = edge.rgb * g * 4.0 * step(0.001, burn);
}
"""

# An angel's swing: a crescent slash sweeping round in front of them, its outer edge white-hot gold.
const SWING_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
instance uniform float age = 0.0;
instance uniform vec4 tint : source_color = vec4(1.0);
varying vec2 uvv;
NOISE
void vertex() {
	uvv = UV;
}
void fragment() {
	float head = 1.3 * (1.0 - pow(abs(1.0 - age), 2.0));
	float behind = head - uvv.x;
	float tail = behind >= 0.0 ? exp(-behind * 3.0) : exp(behind * 30.0);
	float radial = smoothstep(0.0, 0.5, uvv.y) * (0.2 + 0.8 * pow(max(uvv.y, 0.0), 3.0)) * (1.0 - smoothstep(0.9, 1.0, uvv.y));
	float streak = vnoise(vec3(uvv.x * 6.0 - age * 4.0, uvv.y * 14.0, 0.0));
	float ends = smoothstep(0.0, 0.08, uvv.x) * smoothstep(1.0, 0.85, uvv.x);
	float i = tail * radial * (0.6 + 0.8 * streak) * (1.0 - age * age) * ends;
	ALBEDO = mix(tint.rgb, vec3(1.0), pow(max(uvv.y, 0.0), 5.0)) * i * 2.6;
}
"""

# A flying demon's flames (rebuilt Dec 6; Ted: they looked "low-res"). They were a jet quad plus 6 to 14 little
# low-poly spheres, each its own draw, with a hard-cut alpha and flat tint shading, shed as separate dots. Now a
# flier's whole fire is ONE MultiMesh of quads (FlyFlames below) drawn by this shader, every look maths in here:
#   the jet   (kind 1) licking down from under the flier along its own axis (bent back by its speed): three
#             octaves of turbulence scrolling down it, ragged tongues at its sides, a white-hot root;
#   flames    (kind 0) shed into the world: teardrops whose tips lick about on noise rising through them, white-hot
#             at the heart while young, cooling through the colour to its deep shade and breaking up as they die;
#             a dark trail colour ("Black Smoke") makes billowing puffs with an ember glow in them instead;
#   embers    (kind 0.5) little sparks drifting up off the fire, twinkling (kept at least ~2 px wide far off,
#             and dimmed to match, so they never shimmer).
# Premultiplied blending: the hot parts add light (they bloom), the cooler fringes and smoke cover what's
# behind, so a flame keeps its colour against a bright sky. Everything melts into whatever it touches (scene
# depth), so no hard line where the jet meets the ground or the flier's legs.
# COLOR = the trail colour (MultiMesh colours); INSTANCE_CUSTOM = (age, or the jet's power; seed; heart 0/1; kind).
# Sizes come from each instance's transform (the jet's: x its width, y its length along -y).
# "sara_hearts" is this shader with HEARTS on (Sara's set's demon trail, scripts/sara/): violet-rose fire, and now
# and then a flame that curls into a little heart as it rises, with glittering sparks.
# Dec 8 (Ted: flames named for the outfits that warrant one), LOOK 1 "magma_fire" (the Magma Golem's): molten rock,
# orange-yellow lava under a dark crust that cools into plates with glowing cracks, gobs of it and embers dripping
# off; LOOK 2 "abyss_fire" (the Deep Lure's): the deep sea's glow, bioluminescent teal-cyan light like its lantern,
# soft glowing bells of it drifting up, motes of light wandering round them.
# Dec 9, LOOK 3 "prismatic_fire" (the Prismatic Fiend's, Ted's note 5): rainbow fire, as his crest and the torn edges
# of his wings burn (the pair's one rainbow, `spectrum`): the jet white-gold at his feet running red, orange, yellow,
# green, blue to violet at its tip, the colours flowing down it; each flame it sheds burns from warm at its foot to
# violet at its point and cools through the rainbow as it rises, so the trail behind him runs red to violet; dark
# coloured fringes, not black; sparks of every colour twinkling about it as four-pointed glints.
# Dec 11 (Ted: "The demons do not have enough options for Flames"), shared by type, not one per outfit:
# LOOK 4 "coin_fire" (Coin Toss, the Foxfire Swindler's): a gold flame tossing out spinning gold coins that fall,
# and now and then a fluttering banknote, gold glints about it; LOOK 5 "bubble_fire" (Bubbles & Spray, the Water
# Elemental's): a gush of streaky water, bubbles wobbling up off it, spray drops falling; LOOK 6 "swamp_fire" (Swamp
# Gas, the Bog Brute's and the Skunk Diva's): murky green clouds rolling off it with a sickly glow inside; LOOK 7
# "frost_fire" (Frostfire, the Frost Demon's): ice-blue fire with splintered edges, snowflakes drifting down;
# LOOK 8 "venom_fire" (Venom, the Poison Arrow Demon's): toxic green-yellow fire with dark blisters bubbling in it,
# glossy droplets of venom dripping off it and falling (Dec 17); LOOK 9 "ghost_fire" (Ghostfire, the Lantern
# Ghost's): pale see-through wisps swaying up; LOOK 10 "chroma_fire" (Chroma Cycle): the whole fire turning
# through every colour, each flame keeping the colour it was born in, so the trail behind runs in bands; LOOK 11
# "aurora_fire" (Aurora): flames born green that turn teal, blue and violet as they rise, shimmering in curtains.
# LOOK 13 "griefer_fire" (Dec 25, The Griefer's own): two fires in one, a deep violet one and a sour green one that
# weaves round it, each darting past the other; now and then a flame curls its tip over, smug; grapes drop out of it.
# LOOK 14 "overdrive_fire" (Dec 26, the demon synth cadet's own): a fire turned up until it clips: the jet and the roots are
# short columns in three steps, violet, hot magenta, orange, cut off flat like a square wave, the steps standing a while and then
# sliding to a new height; it sheds small stepped blocks and a few square sparks.
# LOOK 15 "curse_fire" (Dec 31, the Cursed Djinn's): cobalt smoke that folds over as it goes, violet light inside it, his powder
# glittering out of it; LOOK 16 "siren_fire" (Dec 31, the Siren's): sea-blue fire with rings of sound running down it and
# opening behind her, and bubbles.
const FLY_FIRE_SHADER := """
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, world_vertex_coords;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
const bool HEARTS = false;
const int LOOK = 0;
const float ROOT_PAD = 0.22;
varying vec2 uvv;
varying vec4 dat;
varying vec3 tnt;
varying float vdim;
varying float vsz;
varying flat float vkey;     // (a whole number of its own)
varying flat float vlong;    // (the jet: how many times its half width it is long)
NOISE
// heat -> the trail colour's own deep shade, the colour, white-hot (HDR, so the hot part blooms)
vec3 flame_ramp(float h, vec3 t) {
	vec3 deep = t * t * 0.85 + vec3(0.015);
	// (the body stays under ~1.5: brighter, the tone mapping bleaches it pale; only the core goes past to bloom)
	vec3 c = mix(deep * 0.6, deep * 1.15, smoothstep(0.0, 0.3, h));
	c = mix(c, t * 1.45, smoothstep(0.28, 0.62, h));
	return mix(c, mix(t, vec3(1.0, 0.93, 0.72), 0.55) * 2.6, smoothstep(0.7, 1.05, h));
}
vec3 heart_ramp(float k, float rosy) {
	vec3 c = mix(vec3(0.25, 0.04, 0.5), vec3(0.5, 0.12, 1.2), smoothstep(0.0, 0.3, k));
	c = mix(c, vec3(1.4, 0.16, 0.66), smoothstep(0.32, 0.68, k) * (0.55 + 0.45 * rosy));
	return mix(c, vec3(2.4, 1.1, 1.8), smoothstep(0.7, 1.05, k));
}
vec3 magma_ramp(float k) {
	vec3 c = mix(vec3(0.12, 0.012, 0.004), vec3(0.75, 0.07, 0.005), smoothstep(0.0, 0.3, k));
	c = mix(c, vec3(1.9, 0.42, 0.03), smoothstep(0.28, 0.6, k));
	c = mix(c, vec3(2.6, 1.45, 0.3), smoothstep(0.6, 0.9, k));
	return mix(c, vec3(3.0, 2.5, 1.2), smoothstep(0.92, 1.15, k));
}
// the Prismatic pair's rainbow (prismatic_fiend_head.gd rainbow_code()), as seen: 0 red .. 1 violet
vec3 spectrum(float t) {
	float h = clamp(t, 0.0, 1.0) * 0.8;
	return clamp(abs(fract(h + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
}
// heat -> rainbow fire of hue `hu`: a dark shade of that colour at the fringes, the colour, white-hot at the heart
vec3 prism_ramp(float k, float hu) {
	vec3 s = pow(spectrum(hu), vec3(2.2));
	s *= 0.75 / (0.35 + dot(s, vec3(0.3, 0.59, 0.11)));   // (every colour about as bright: yellow doesn't bleach, blue doesn't sink)
	vec3 c = mix(s * 0.12 + vec3(0.02, 0.0, 0.04), s * 0.75 + vec3(0.02), smoothstep(0.0, 0.3, k));
	c = mix(c, s * 1.5 + vec3(0.03), smoothstep(0.28, 0.62, k));
	return mix(c, mix(s, vec3(1.0, 0.95, 0.88), 0.45) * 2.5, smoothstep(0.84, 1.15, k));
}
vec3 abyss_ramp(float k) {
	vec3 c = mix(vec3(0.03, 0.05, 0.28), vec3(0.01, 0.36, 0.48), smoothstep(0.0, 0.35, k));
	c = mix(c, vec3(0.04, 1.0, 1.05), smoothstep(0.35, 0.72, k));
	c = mix(c, vec3(0.7, 2.1, 2.1), smoothstep(0.8, 1.15, k));
	return c + vec3(0.2, 0.06, 0.45) * (1.0 - smoothstep(0.0, 0.4, k));   // (a touch of violet at the fringes)
}
vec3 gold_ramp(float k) {
	vec3 c = mix(vec3(0.16, 0.05, 0.0), vec3(0.95, 0.42, 0.02), smoothstep(0.0, 0.3, k));
	c = mix(c, vec3(1.75, 1.05, 0.12), smoothstep(0.3, 0.65, k));
	return mix(c, vec3(2.6, 2.2, 1.1), smoothstep(0.75, 1.1, k));
}
vec3 water_ramp(float k) {
	vec3 c = mix(vec3(0.01, 0.06, 0.25), vec3(0.06, 0.38, 0.95), smoothstep(0.0, 0.35, k));
	c = mix(c, vec3(0.45, 1.05, 1.6), smoothstep(0.35, 0.7, k));
	return mix(c, vec3(1.9, 2.15, 2.3), smoothstep(0.75, 1.1, k));
}
vec3 swamp_ramp(float k) {
	vec3 c = mix(vec3(0.03, 0.05, 0.015), vec3(0.12, 0.3, 0.04), smoothstep(0.0, 0.4, k));
	c = mix(c, vec3(0.45, 1.0, 0.1), smoothstep(0.4, 0.75, k));
	return mix(c, vec3(1.3, 1.9, 0.45), smoothstep(0.8, 1.15, k));
}
vec3 frost_ramp(float k) {
	vec3 c = mix(vec3(0.04, 0.08, 0.32), vec3(0.15, 0.5, 1.2), smoothstep(0.0, 0.35, k));
	c = mix(c, vec3(0.65, 1.35, 1.9), smoothstep(0.35, 0.7, k));
	return mix(c, vec3(2.1, 2.4, 2.6), smoothstep(0.75, 1.05, k));
}
vec3 venom_ramp(float k) {
	vec3 c = mix(vec3(0.1, 0.01, 0.14), vec3(0.08, 0.45, 0.04), smoothstep(0.05, 0.35, k));
	c = mix(c, vec3(0.45, 1.5, 0.05), smoothstep(0.35, 0.65, k));
	c = mix(c, vec3(1.7, 1.9, 0.12), smoothstep(0.65, 0.9, k));
	return mix(c, vec3(2.4, 2.5, 1.2), smoothstep(0.95, 1.2, k));
}
vec3 ghost_ramp(float k) {
	vec3 c = mix(vec3(0.02, 0.07, 0.1), vec3(0.08, 0.5, 0.5), smoothstep(0.0, 0.4, k));
	c = mix(c, vec3(0.3, 1.3, 1.05), smoothstep(0.4, 0.8, k));
	return mix(c, vec3(1.5, 2.3, 2.0), smoothstep(0.9, 1.25, k));
}
// (Dec 31, the Cursed Djinn's: LOOK 15) heat -> his cobalt smoke, and where the curse glows in it violet, then a cold pale blue
vec3 curse_ramp(float k) {
	vec3 c = mix(vec3(0.006, 0.01, 0.05), vec3(0.025, 0.06, 0.34), smoothstep(0.0, 0.4, k));
	c = mix(c, vec3(0.3, 0.1, 1.15), smoothstep(0.5, 0.78, k));
	return mix(c, vec3(0.5, 1.15, 1.9), smoothstep(0.84, 1.1, k));
}
// (Dec 31, the Siren's: LOOK 16) heat -> night blue, her blue, sea-bright cyan, foam
vec3 siren_ramp(float k) {
	vec3 c = mix(vec3(0.01, 0.02, 0.16), vec3(0.03, 0.17, 0.85), smoothstep(0.0, 0.36, k));
	c = mix(c, vec3(0.08, 0.72, 1.35), smoothstep(0.36, 0.72, k));
	return mix(c, vec3(1.0, 1.8, 1.9), smoothstep(0.85, 1.15, k));
}
// heat -> fire of any hue round the colour wheel (0..1 and on round again), every colour about as bright
vec3 cyc_ramp(float k, float hu) {
	vec3 s = pow(clamp(abs(fract(hu + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0), vec3(2.2));
	s *= 0.75 / (0.35 + dot(s, vec3(0.3, 0.59, 0.11)));
	vec3 c = mix(s * 0.12 + vec3(0.02, 0.0, 0.04), s * 0.75 + vec3(0.02), smoothstep(0.0, 0.3, k));
	c = mix(c, s * 1.5 + vec3(0.03), smoothstep(0.28, 0.62, k));
	return mix(c, mix(s, vec3(1.0, 0.95, 0.88), 0.45) * 2.5, smoothstep(0.84, 1.15, k));
}
// (Dec 16, the Infernal Dragon's own: LOOK 12) heat -> soot, his hide's crimson (#94201e), his ember seams' orange
// (#ff4a0c), a white-gold heart (#ffc548): the colours of infernal_dragon_head.gd PALETTE
vec3 dragon_ramp(float k) {
	vec3 c = mix(vec3(0.018, 0.004, 0.006), vec3(0.3, 0.014, 0.016), smoothstep(0.0, 0.3, k));
	c = mix(c, vec3(1.0, 0.05, 0.03), smoothstep(0.25, 0.62, k));
	c = mix(c, vec3(1.9, 0.38, 0.04), smoothstep(0.74, 0.98, k));
	return mix(c, vec3(2.3, 1.45, 0.35), smoothstep(1.02, 1.25, k));
}
// (Dec 25, the Griefer's own: LOOK 13) heat -> his violet fire, and his sour green one
vec3 grape_ramp(float k) {
	vec3 c = mix(vec3(0.018, 0.001, 0.05), vec3(0.085, 0.004, 0.24), smoothstep(0.0, 0.35, k));
	c = mix(c, vec3(0.34, 0.018, 0.95), smoothstep(0.35, 0.75, k));
	return mix(c, vec3(0.95, 0.16, 2.1), smoothstep(0.85, 1.25, k));
}
vec3 sour_ramp(float k) {
	vec3 c = mix(vec3(0.012, 0.09, 0.004), vec3(0.1, 0.55, 0.012), smoothstep(0.0, 0.3, k));
	c = mix(c, vec3(0.42, 1.45, 0.02), smoothstep(0.3, 0.65, k));
	return mix(c, vec3(1.25, 2.2, 0.16), smoothstep(0.85, 1.2, k));
}
// (Dec 26, the synth cadet's own: LOOK 14) heat -> a violet rim, orange, hot magenta, pale pink: cadet_look.gd's demon lights
vec3 drive_ramp(float k) {
	vec3 c = mix(vec3(0.05, 0.008, 0.16), vec3(0.3, 0.05, 0.62), smoothstep(-0.05, 0.14, k));
	c = mix(c, vec3(1.4, 0.33, 0.02), smoothstep(0.1, 0.24, k));
	c = mix(c, vec3(1.35, 0.07, 0.12), smoothstep(0.36, 0.52, k));
	c = mix(c, vec3(1.15, 0.025, 0.3), smoothstep(0.54, 0.74, k));
	return mix(c, vec3(1.6, 0.26, 0.62), smoothstep(0.92, 1.1, k));
}
const float BLOCK_SIZE = 0.58;   // how much of the jet's and the roots' room its columns take: solid blocks light more than ragged
// flames do, and at 0.9 a disguise showed a quarter more lit area than with the first fire (measured)
float whole_hash(vec2 c) {
	uvec2 q = uvec2(ivec2(floor(c)) + 32768);
	uint u = q.x * 1597334677u ^ q.y * 3812015801u;
	u = (u ^ (u >> 15u)) * 2246822519u;
	return float((u ^ (u >> 13u)) & 65535u) / 65535.0;
}
// how high each of a shed block's four columns stands, one pose after another, round and round. (Always stairs, up
// or down from one side to the other, in the middle of a slide too: an inner column higher than those beside it makes a rude hand of
// it, a lower one horns. So keep these and their order: tests/test_effects.gd walks the whole ring)
const vec4 STAIRS[8] = vec4[8](
	vec4(0.32, 0.66, 0.84, 1.00), vec4(1.00, 0.66, 0.48, 0.32), vec4(1.00, 0.84, 0.50, 0.32), vec4(0.32, 0.48, 0.82, 1.00),
	vec4(0.50, 0.60, 0.90, 1.00), vec4(1.00, 0.90, 0.60, 0.50), vec4(1.00, 0.72, 0.60, 0.32), vec4(0.32, 0.60, 0.72, 1.00));
float soft_min(float p, float q, float k) {
	float m = clamp(0.5 + 0.5 * (q - p) / k, 0.0, 1.0);
	return mix(q, p, m) - k * m * (1.0 - m);
}
// how deep inside a shed block a point is (0 at its edge, in half widths): four columns grown together, cut off flat, that stand a
// moment, then ease past each other. (One solid outline, no lines between them: those made fingers.) `p`: x -1..1 across it, y from
// its foot (0) on, in half widths; `wide` how wide it is; `tall` how long it can be; `t`, `key`: its poses
float skyline(vec2 p, float wide, float tall, float t, float key) {
	int i = int(floor(t)) + int(key);
	vec4 top = tall * mix(STAIRS[i % 8], STAIRS[(i + 1) % 8], smoothstep(0.25, 1.0, fract(t)));
	float hw = wide * 0.25;
	float d = wide - abs(p.x);
	for (int c = 0; c < 4; c++) {
		float dx = max(abs(p.x - (float(c) * 2.0 - 3.0) * hw) - hw, 0.0);
		float dy = top[c] - p.y;
		d = soft_min(d, dx > 0.0 ? length(vec2(dx, max(dy, 0.0))) : dy, 0.12);
	}
	return d;
}
// a level that stands a while, then slides to another, 0..1
float level(float t, float key) {
	float i = floor(t);
	return mix(whole_hash(vec2(i, key)), whole_hash(vec2(i + 1.0, key)), smoothstep(0.35, 1.0, fract(t)));
}
// a column hanging from its root in three steps, each narrower than the last, the end cut off flat and more than half as wide as
// the root; the steps of its two sides stand at different heights and slide. `p`, `wide`, `tall` as skyline()'s.
// x: how deep inside it a point is, y: which step it is on, 0 the root's, 1, 2 the flat end's
vec2 column(vec2 p, float wide, float tall, float t, float key) {
	float r = smoothstep(-0.05, 0.05, p.x);
	float top = tall * (0.7 + 0.3 * level(t, key));
	float s1 = top * (0.3 + 0.18 * mix(level(t * 0.8, key + 5.0), level(t * 0.9 + 3.3, key + 9.0), r));
	float s2 = top * (0.66 + 0.18 * mix(level(t * 0.9 + 1.7, key + 13.0), level(t * 0.8 + 5.1, key + 17.0), r));
	float ax = abs(p.x);
	float v = soft_min(wide - ax, s1 - p.y, 0.2);
	v = max(v, soft_min(wide * 0.79 - ax, s2 - p.y, 0.2));
	v = max(v, soft_min(wide * 0.58 - ax, top - p.y, 0.2));
	return vec2(v, smoothstep(-0.07, 0.07, p.y - s1) + smoothstep(-0.07, 0.07, p.y - s2));
}
// (levels, not a slope: the heat of it in flat bands, soft between)
float banded(float k) {
	float s = k * 5.0;
	return (floor(s) + smoothstep(0.25, 0.75, fract(s))) / 5.0;
}
// a flame whose tip curls over into a coil: x how far inside it (0 at its edge, 1 deep in), y 0 at its foot .. 1 at the
// coil's very end. `wind`: how far it has wound itself up, 0..1
vec2 curl_flame(vec2 p, float wind) {
	const vec2 C = vec2(0.1, 0.24);
	const float R = 0.5;
	// the stem, drawn out to a point behind it, up to the coil's left side
	float s = clamp((p.y + 0.92) / (C.y + 0.92), 0.0, 1.0);
	float mid = mix(0.16, C.x - R, s * s * (3.0 - 2.0 * s));
	float w = 0.26 * smoothstep(0.0, 0.55, s) * (1.0 - 0.27 * s * s);
	vec2 best = vec2(p.y < C.y ? (w - abs(p.x - mid)) / 0.24 : -9.0, s * 0.45);
	// the coil: over the top to the right, down and in, thinner and thinner
	vec2 d = p - C;
	float r = length(d);
	float an = atan(d.y, -d.x);                 // 0 at its left, growing over the top
	an = an < 0.0 ? an + 6.28318 : an;
	float top = mix(1.7, 8.6, wind);
	for (int i = 0; i < 2; i++) {
		float u = (an + 6.28318 * float(i)) / top;
		if (u < 1.0) {
			float rr = R * (1.0 - 0.8 * u * mix(0.35, 1.0, wind));
			float v = (0.19 * pow(max(1.0 - u, 0.0), 0.65) - abs(r - rr)) / 0.24;
			best = v > best.x ? vec2(v, 0.45 + 0.55 * u) : best;
		}
	}
	return best;
}
// crust plates: x how far from the nearest crack between them (0 on one), y the plate's own number 0..1
vec2 cells(vec2 q) {
	vec2 i = floor(q);
	vec2 f = fract(q);
	float d1 = 9.0;
	float d2 = 9.0;
	float id = 0.0;
	for (int yy = -1; yy <= 1; yy++) {
		for (int xx = -1; xx <= 1; xx++) {
			vec2 g = vec2(float(xx), float(yy));
			vec2 o = vec2(hash3(vec3(i + g, 1.7)), hash3(vec3(i + g, 4.1))) * 0.8 + 0.1;
			float d = length(g + o - f);
			if (d < d1) {
				d2 = d1;
				d1 = d;
				id = hash3(vec3(i + g, 9.3));
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return vec2(d2 - d1, id);
}
float sd_heart(vec2 p) {
	// a heart, point down, about 1.2 across, centred (iq's)
	p.x = abs(p.x);
	p.y += 0.55;
	if (p.y + p.x > 1.0) {
		return length(p - vec2(0.25, 0.75)) - 0.35355;
	}
	return sqrt(min(dot(p - vec2(0.0, 1.0), p - vec2(0.0, 1.0)), dot(p - 0.5 * max(p.x + p.y, 0.0), p - 0.5 * max(p.x + p.y, 0.0)))) * sign(p.x - p.y);
}
void vertex() {
	dat = INSTANCE_CUSTOM;
	tnt = COLOR.rgb;
	uvv = UV;
	vkey = floor(dat.y * 997.0 + 0.5);
	vlong = 1.0;
	vec3 wc = MODEL_MATRIX[3].xyz;
	float sx = length(MODEL_MATRIX[0].xyz);
	vec3 to_cam = INV_VIEW_MATRIX[3].xyz - wc;
	float dist = max(length(to_cam), 0.01);
	to_cam /= dist;
	vec2 o = UV - 0.5;
	vec3 wp;
	if (dat.w > 0.75) {
		// the jet: along its axis, turned to the camera about it; seen end-on it's shorter, never a sliver
		float len = length(MODEL_MATRIX[1].xyz);
		vec3 ax = -MODEL_MATRIX[1].xyz / max(len, 1e-5);
		vec3 along = ax - to_cam * dot(ax, to_cam);
		float s = length(along);
		along = s > 1e-3 ? along / s : -normalize(INV_VIEW_MATRIX[1].xyz);
		vec3 side = normalize(cross(along, to_cam));
		float l = max(len * s, sx * 0.9);
		if (LOOK == 14) {
			// (blocks, not blades: never much more than twice as long as they are wide)
			float room = l * sx * BLOCK_SIZE;
			sx = sqrt(room / 2.3);
			l = room / max(sx, 1e-4);
		}
		uvv.y = UV.y * (1.0 + ROOT_PAD) - ROOT_PAD;     // (some of the quad stands above the root: room to lick up there)
		wp = wc + side * (o.x * sx) + along * (uvv.y * l);
		vsz = sx;
		vlong = 2.0 * l / max(sx, 1e-4);
		vdim = 1.0;
	} else {
		// a flame, a puff or an ember: facing the camera, standing upright, a flame leaning a little as it goes
		vec3 up = vec3(0.0, 1.0, 0.0) - to_cam * to_cam.y;
		up = length(up) > 1e-3 ? normalize(up) : normalize(INV_VIEW_MATRIX[1].xyz);
		vec3 right = normalize(cross(up, to_cam));
		float px = 2.0 * dist / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);   // a pixel, in metres, there
		float sz = sx > 0.0 ? max(sx, px * 2.5) : 0.0;
		vdim = sx > 0.0 ? (sx * sx) / (sz * sz) : 0.0;
		float lean = ((dat.y - 0.5) * 0.7 + sin(TIME * 3.1 + dat.y * 20.0) * 0.2) * step(dat.w, 0.25) * (1.0 - dat.z);
		lean *= LOOK == 14 ? 0.25 : 1.0;   // (a square wave stands level)
		o = vec2(o.x * cos(lean) - o.y * sin(lean), o.x * sin(lean) + o.y * cos(lean));
		wp = wc + (right * o.x - up * o.y) * sz;
		vsz = sz;
	}
	VERTEX = wp;
}
void fragment() {
	vec3 t = tnt;
	float smoky = (HEARTS || LOOK != 0) ? 0.0 : 1.0 - smoothstep(0.25, 0.4, max(t.r, max(t.g, t.b)));
	float tm = TIME;
	float a = 0.0;
	float h = 0.0;        // heat
	float lit = 0.5;      // smoke: how pale this bit of it is
	float rosy = 0.5;     // hearts: how far a flame has curled into a heart
	float crust = 0.0;    // magma: cooled rock here
	float hu = 0.0;       // prismatic: where on the rainbow this bit of fire is
	float bill = 0.0;     // coin toss: a banknote, not a coin
	float drop = 0.0;     // venom: a droplet of venom (its own colour, dcol, and glow, dglow), not fire
	vec3 dcol = vec3(0.0);
	float dglow = 0.0;
	float sour = 0.0;     // the Griefer's: 0 his violet fire .. 1 his sour green one
	float soft = 0.35;    // how softly a shed flame's edge fades
	if (dat.w > 0.75) {
		// one big tongue of flame hanging from the flier: round at its root, licking out into ragged forks
		// downstream, the noise rushing down through it; its reach breathes
		float pw = dat.x;
		float reach = (0.55 + 0.45 * pw) * (0.82 + 0.18 * vnoise(vec3(tm * 7.0, 0.0, 5.0)));
		float little = 1.0 - step(0.95, dat.w);    // (one of the small flames rooted on the body, not the big one)
		float x = (uvv.x - 0.5) * 2.0;
		float sd = little * dat.y * 40.0;
		// Its root (Ted, Dec 20: "can we do better than the straight line cutoff"): no edge anywhere. It thickens
		// out of nothing over the first stretch, narrower there (dat.z, how wide it starts), and starts higher
		// here and lower there, the heights licking up and down, never a level line.
		float lick = (vnoise(vec3(x * 2.6 + sd, tm * 3.1, 11.0)) - 0.5) * 0.3 + (vnoise(vec3(x * 6.5 + sd, tm * 6.3, 17.0)) - 0.5) * 0.14;
		float y = (uvv.y + lick * (1.0 - smoothstep(0.0, 0.5, uvv.y))) / reach;      // 0 at the flier, 1 at the far tip
		float n1 = vnoise(vec3(x * 1.8 + sd, uvv.y * 3.2 - tm * 5.2, 0.0));
		float n2 = vnoise(vec3(x * 4.0 + 4.0 + sd, uvv.y * 6.5 - tm * 8.5, 1.7));
		float n3 = vnoise(vec3(x * 8.0 + 9.0 + sd, uvv.y * 13.0 - tm * 13.0, 3.1));
		float wx = x * 1.15 + (n1 - 0.5) * 1.1 * y;   // it sways and twists more toward its tip
		float w = 0.95 * pow(max(sin(3.14159 * pow(clamp(y, 0.0, 1.0), 0.55)), 0.0), 0.75) * mix(dat.z, 1.0, smoothstep(0.0, 0.38, y));
		float v = 1.0 - abs(wx) / max(w, 0.02) - (n2 - 0.35) * 1.3 * y - (n3 - 0.5) * 0.4;
		a = smoothstep(0.0, 0.35, v) * pw;
		// (white-hot only in a narrow core near the root, the colour round it, its deep shade at the ragged sides)
		h = v * 0.7 + (1.0 - y) * 0.38 + 0.0 + (n3 - 0.5) * 0.22;
		lit = n1 * 0.6 + n2 * 0.4;
		if (LOOK == 1) {
			// lava pouring down, plates of crust riding on it toward the tip, glowing cracks between them
			vec2 cc = cells(vec2(x * 4.0 + 3.0, uvv.y * 7.0 - tm * 2.4));
			crust = smoothstep(0.4, 0.95, y + (cc.y - 0.5) * 0.5) * smoothstep(0.04, 0.12, cc.x) * smoothstep(0.05, 0.3, v);
			h += 0.12;
		} else if (LOOK == 2) {
			// a soft column of light, ripples of brightness running down it
			float rip = 0.5 + 0.5 * sin(uvv.y * 16.0 - tm * 8.0 + n1 * 3.0);
			v = 1.0 - abs(x * 1.1 + (n1 - 0.5) * 0.5 * y) / max(w, 0.02) - (n2 - 0.4) * 0.6 * y;
			a = smoothstep(0.0, 0.6, v) * pw * 0.9;
			h = v * 0.55 + (1.0 - y) * 0.4 + rip * 0.18;
		} else if (LOOK == 3) {
			// the rainbow down the jet from his feet to its tip, bands of it flowing down, wavering with the flame
			hu = 0.02 + 0.98 * pow(clamp(y, 0.0, 1.0), 0.9) + (n1 - 0.5) * 0.14 + 0.05 * sin(uvv.y * 9.0 - tm * 6.0);
			h += 0.04;
		} else if (LOOK == 4) {
			h += 0.08;   // (gold fire, a little hotter)
		} else if (LOOK == 5) {
			// a gush of water: streaks of spray rushing down it, white foam at its root and its ragged edges
			float st = vnoise(vec3(x * 11.0, uvv.y * 2.5 - tm * 14.0, 6.0));
			v = 1.0 - abs(x * 1.05 + (n1 - 0.5) * 0.35 * y) / max(w * (0.75 + 0.35 * y), 0.02) - (n2 - 0.4) * 0.8 * y;
			a = smoothstep(0.0, 0.3, v) * pw * (0.55 + 0.45 * st);
			h = 0.35 + st * 0.35 + (1.0 - y) * 0.3 + (1.0 - smoothstep(0.0, 0.25, v)) * 0.25;
		} else if (LOOK == 6) {
			// a murky gush of gas, billowing out wider toward its tip
			v = 1.0 - abs(x * 0.9 + (n1 - 0.5) * 0.8 * y) / max(w * (0.8 + 0.5 * y), 0.02) - (n2 - 0.4) * 0.9 * y;
			a = smoothstep(0.0, 0.55, v) * pw * 0.85;
			h = v * 0.45 + (1.0 - y) * 0.35 + (n2 - 0.5) * 0.3;
		} else if (LOOK == 7) {
			// splintered like ice: the noise stepped, so its edges break into shards
			float nq = floor(n2 * 5.0) / 5.0;
			v = 1.0 - abs(wx) / max(w, 0.02) - (nq - 0.35) * 1.3 * y - (n3 - 0.5) * 0.25;
			a = smoothstep(0.0, 0.12, v) * pw;
			h = v * 0.7 + (1.0 - y) * 0.38 + (n3 - 0.5) * 0.18;
		} else if (LOOK == 8) {
			// bubbling poison: darker blisters rising through the flame
			h -= smoothstep(0.58, 0.72, vnoise(vec3(x * 5.0, uvv.y * 5.0 - tm * 3.0, 8.0))) * 0.3 - 0.05;
		} else if (LOOK == 9) {
			a *= 0.75;   // (pale, see-through)
			h = h * 0.9 + 0.05;
		} else if (LOOK == 10) {
			hu = tm * 0.3 - y * 0.06 + (n1 - 0.5) * 0.05;   // (the whole fire turning round the colour wheel)
			h += 0.04;
		} else if (LOOK == 11) {
			hu = 0.33 + 0.5 * clamp(y, 0.0, 1.0) + (n1 - 0.5) * 0.1;   // green at his feet, teal, blue, violet at its tip
			a *= 0.7 + 0.3 * vnoise(vec3(x * 9.0, tm * 1.6, 2.0));
			h += 0.04;
		} else if (LOOK == 12) {
			// a dragon's breath: a white-gold throat at its root, crimson, its ragged edges burning out to soot
			h += 0.08 - (1.0 - smoothstep(0.0, 0.3, v)) * 0.3;
		} else if (LOOK == 13) {
			// two tongues wound round each other: the green one swings across the violet one and past it, quickly
			// (it hangs at a side, then snaps over), and licks out beyond its tip
			float sw = sin(uvv.y * 6.5 - tm * 6.0 + sd);
			sw = sw / sqrt(sw * sw + 0.12);
			float gx = wx - sw * 0.36 * smoothstep(0.03, 0.45, y);
			float gw = 0.43 * pow(max(sin(3.14159 * pow(clamp(y * 0.9, 0.0, 1.0), 0.6)), 0.0), 0.7) * mix(dat.z, 1.0, smoothstep(0.0, 0.3, y));
			float gv = 1.0 - abs(gx) / max(gw, 0.02) - (n3 - 0.4) * 0.9 * y - (n2 - 0.5) * 0.5;
			gv -= smoothstep(0.7, 0.96, uvv.y) * 1.2 + smoothstep(0.7, 1.0, abs(x)) * 1.2;   // (never as far as the quad's own edge)
			sour = smoothstep(0.1, 0.24, gv);
			h += 0.06 - 0.22 * sour * (1.0 - smoothstep(0.1, 0.5, gv));   // (the green one's edge is darker, so it stands off the violet)
			h = mix(h, max(h, gv * 0.6 + 0.35 + (n3 - 0.5) * 0.25), sour);
			a = max(a, smoothstep(0.0, 0.25, gv) * pw) * (1.0 - smoothstep(0.84, 0.98, y));
		} else if (LOOK == 14) {
			// a column in three clear steps, a color to each: violet at the root, hot magenta, orange round the flat end. (Its quad is
			// short and wide: see vertex())
			y = uvv.y - 0.03 + lick * 0.22 * (1.0 - smoothstep(0.0, 0.5, uvv.y));
			vec2 cl = column(vec2(x, y * vlong), 0.9, vlong * (0.55 + 0.45 * pw) * 0.95, tm * 1.3, vkey);
			v = cl.x;
			a = smoothstep(0.0, 0.14, v) * pw;
			h = min(v * 1.7, 0.82 - 0.4 * smoothstep(1.0, 2.0, cl.y));
			hu = 1.0 - smoothstep(0.0, 1.0, cl.y);
		} else if (LOOK == 15) {
			// smoke under pressure: thick and dark at its sides, folding over as it goes, the curse's light down its middle
			h = v * 0.55 + (1.0 - y) * 0.34 + (n2 - 0.5) * 0.5 - 0.02;
			a *= 0.94;
		} else if (LOOK == 16) {
			// a note held: blue fire, and rings of sound running down it, bowed like ripples, closer together toward its tip
			float s = uvv.y * (5.0 + 2.5 * uvv.y) - x * x * 0.55 - tm * 2.6;
			float ring = smoothstep(0.55, 0.95, sin(s * 6.2832));
			h = h * 0.82 - 0.02 + 0.42 * ring * smoothstep(0.05, 0.35, v);
			a *= 0.8 + 0.2 * ring;
		}
		a *= smoothstep(0.0, mix(LOOK == 14 ? 0.18 : 0.3, 0.16, little), y);
	} else {
		vec2 p = vec2(uvv.x - 0.5, 0.5 - uvv.y) * 2.0;     // -1..1, up is up
		float age = dat.x;
		float rnd = dat.y;
		float box = 1.0 - smoothstep(0.8, 0.98, max(abs(p.x), abs(p.y)));
		if (dat.w > 0.25) {
			// an ember: a hot point in a soft glow, twinkling (a star of glitter for the hearts)
			float r2 = dot(p, p);
			float tw = 0.6 + 0.4 * sin(tm * (16.0 + rnd * 14.0) + rnd * 40.0);
			a = exp(-r2 * 7.0) * 0.45 + exp(-r2 * 32.0);
			if (LOOK == 1) {
				// a drip of lava falling, drawn out above
				float r3 = p.x * p.x + p.y * p.y * (p.y > 0.0 ? 0.2 : 1.0);
				a = exp(-r3 * 7.0) * 0.4 + exp(-r3 * 30.0);
				tw = 0.85 + 0.15 * tw;
			} else if (LOOK == 2) {
				// a mote of light wandering, slowly pulsing
				tw = 0.5 + 0.5 * sin(tm * (2.5 + rnd * 3.0) + rnd * 40.0);
				a = exp(-r2 * 5.0) * 0.55 + exp(-r2 * 26.0);
			} else if (LOOK == 3) {
				// a spark of one colour of the rainbow, a four-pointed glint twinkling
				a = exp(-r2 * 9.0) * 0.4 + exp(-r2 * 40.0) + (exp(-abs(p.x) * 18.0 - abs(p.y) * 2.4) + exp(-abs(p.y) * 18.0 - abs(p.x) * 2.4)) * 0.75;
				tw = 0.45 + 0.55 * sin(tm * (9.0 + rnd * 8.0) + rnd * 40.0) * sin(tm * (9.0 + rnd * 8.0) + rnd * 40.0);
				hu = rnd;
			} else if (LOOK == 4) {
				// a glint of gold, four-pointed
				a = exp(-r2 * 9.0) * 0.35 + exp(-r2 * 40.0) + (exp(-abs(p.x) * 18.0 - abs(p.y) * 2.4) + exp(-abs(p.y) * 18.0 - abs(p.x) * 2.4)) * 0.7;
				tw = 0.45 + 0.55 * tw * tw;
			} else if (LOOK == 8) {
				// (Dec 17, Ted: "Please add little properly-colored droplets of venom coming from the Venom flame")
				// a droplet of venom dripping off the fire and falling: a glossy teardrop, round below and drawn up to
				// a point above (more as it speeds up), in the venom's own toxic yellow-green (#a8e01c), darker round
				// its rim and down its far side, brighter where the light gathers low in it, a bright highlight up its
				// near side and a little one low on the other; a faint toxic glow round it. It doesn't twinkle: it
				// just fades as it falls. (Sizes first guesses, by eye.)
				drop = 1.0;
				float st = 1.0 + 0.7 * smoothstep(0.0, 0.5, age);
				vec2 q = vec2(p.x, p.y + 0.3);
				float r0 = 0.4;
				float tip = r0 * (1.1 + 0.9 * st);
				float d = length(q) - r0;
				if (q.y > 0.0) {
					float w = r0 * pow(clamp(1.0 - q.y / tip, 0.0, 1.0), 1.25);
					d = q.y < tip ? (abs(q.x) - w) / sqrt(1.0 + pow(1.25 * r0 / tip, 2.0)) : length(q - vec2(0.0, tip));
				}
				float aa = max(fwidth(d), 0.01);
				float body = 1.0 - smoothstep(-aa, aa, d);
				float inner = clamp(-d / r0, 0.0, 1.0);                                      // 0 at its rim .. 1 deep in it
				float low = exp(-dot(q - vec2(0.08, -0.14), q - vec2(0.08, -0.14)) * 14.0);   // (light gathering low in it)
				vec2 hq = (q - vec2(-0.15, 0.06)) * vec2(1.6, 0.9);
				float hl = max(exp(-dot(hq, hq) * 160.0), exp(-dot(q - vec2(0.16, -0.22), q - vec2(0.16, -0.22)) * 320.0) * 0.5);
				vec3 venom = vec3(0.4, 0.75, 0.008);                                          // (#a8e01c, linear)
				vec3 c = mix(vec3(0.05, 0.12, 0.0), venom * 0.8, smoothstep(0.0, 0.5, inner));
				c = mix(c, venom * 0.45, smoothstep(-0.1, 0.5, q.x + q.y * 0.4) * 0.45 * (1.0 - low));
				c += venom * low * 0.55;
				c = mix(c, vec3(1.9, 2.1, 1.2), hl);
				float halo = exp(-max(d, 0.0) * 16.0) * 0.16 * (1.0 - body);
				a = body + halo;
				dcol = mix(venom, c, body / max(a, 0.001));
				dglow = mix(1.0, 0.08 + 0.25 * low + 0.7 * hl, body / max(a, 0.001));
				tw = 1.0;
			} else if (LOOK == 5) {
				// a drop falling (spray), drawn out above
				float r3 = p.x * p.x + p.y * p.y * (p.y > 0.0 ? 0.3 : 1.0);
				a = exp(-r3 * 8.0) * 0.35 + exp(-r3 * 30.0);
				tw = 0.85 + 0.15 * tw;
			} else if (LOOK == 6 || LOOK == 9) {
				// a fleck of glowing gas, a wisp: slowly pulsing
				tw = 0.5 + 0.5 * sin(tm * (2.5 + rnd * 3.0) + rnd * 40.0);
				a = exp(-r2 * 5.0) * 0.55 + exp(-r2 * 26.0);
			} else if (LOOK == 7) {
				// a snowflake: six fine arms, turning
				float ang = tm * (0.8 + rnd) + rnd * 6.0;
				a = exp(-r2 * 30.0) * 0.6;
				for (int i = 0; i < 3; i++) {
					vec2 d = vec2(cos(ang + float(i) * 1.0472), sin(ang + float(i) * 1.0472));
					a += exp(-abs(dot(p, vec2(-d.y, d.x))) * 22.0 - abs(dot(p, d)) * 2.2) * 0.8;
				}
				tw = 0.8 + 0.2 * tw;
			} else if (LOOK == 10) {
				hu = (tm - age * 1.5) * 0.3 + rnd * 0.1;
			} else if (LOOK == 11) {
				hu = 0.33 + 0.5 * rnd;
			} else if (LOOK == 12) {
				// a scale shed from his hide: a dark almond-shaped plate, its edge glowing, tilted its own way and
				// turning over as it falls (hu carries the edge: the heat line below reads it)
				float sp = tm * (1.6 + rnd * 2.0) + rnd * 30.0;
				float tl = rnd * 6.2832;
				vec2 q = vec2(p.x * cos(tl) - p.y * sin(tl), p.x * sin(tl) + p.y * cos(tl)) / 0.62;
				q.x /= max(abs(cos(sp)), 0.16);
				float ds = max(length(q - vec2(0.5, 0.0)), length(q + vec2(0.5, 0.0))) - 0.95;
				hu = smoothstep(-0.2, -0.04, ds);
				a = (1.0 - smoothstep(-0.03, 0.02, ds)) * (0.75 + 0.25 * hu);
				tw = 0.8 + 0.2 * pow(abs(cos(sp)), 4.0);
			} else if (LOOK == 13) {
				tw = 1.0;
				if (rnd < 0.62) {
					// a grape dropping off it: round and glossy, a dusty bloom on it, lit green from the fire above
					drop = 1.0;
					vec2 q = (p + vec2(0.0, 0.12)) / 0.5;
					float d = length(q);
					float stem = (1.0 - smoothstep(0.09, 0.15, abs(q.x - 0.22 * (q.y - 0.9)))) * smoothstep(0.85, 0.95, q.y) * (1.0 - smoothstep(1.35, 1.45, q.y));
					float nz = sqrt(max(1.0 - d * d, 0.0));
					float body = 1.0 - smoothstep(0.93, 1.0, d);
					float dust = vnoise(vec3(q * 2.2 + rnd * 40.0, 3.0));
					float key = clamp(dot(vec3(q, nz), vec3(-0.45, 0.6, 0.66)), 0.0, 1.0);
					vec3 c = mix(vec3(0.025, 0.003, 0.06), vec3(0.3, 0.035, 0.62), key);
					c = mix(c, vec3(0.42, 0.26, 0.75), smoothstep(0.35, 0.8, dust) * key * 0.4);
					c += vec3(0.32, 1.0, 0.03) * pow(1.0 - nz, 2.5) * smoothstep(-0.2, 0.9, q.y) * 1.1;
					float hl = exp(-dot(q - vec2(-0.32, 0.4), q - vec2(-0.32, 0.4)) * 26.0);
					c += vec3(1.7, 1.6, 2.0) * hl;
					float halo = exp(-max(d - 1.0, 0.0) * 5.0) * 0.22 * (1.0 - body);
					c = mix(vec3(0.16, 0.42, 0.02), c, body);
					body = max(body, stem);
					a = body + halo * (1.0 - stem);
					dcol = mix(vec3(0.42, 0.06, 1.0), c, body / max(a, 0.001));
					dglow = mix(1.0, 0.1 + 0.6 * hl, body / max(a, 0.001));
				} else {
					// a green pip, spat out hot
					float r3 = p.x * p.x + p.y * p.y * (p.y > 0.0 ? 0.35 : 1.0);
					sour = 1.0;
					a = exp(-r3 * 13.0) * 0.4 + exp(-r3 * 45.0);
				}
			} else if (LOOK == 14) {
				// a small square spark, level, its corners a little soft; it doesn't twinkle. (Only some of them: a few are plenty)
				drop = 1.0;
				vec2 q = abs(p) - 0.36;
				float d = length(max(q + 0.1, vec2(0.0))) + min(max(q.x, q.y) + 0.1, 0.0) - 0.1;
				float body = 1.0 - smoothstep(-0.05, 0.05, d);
				a = (body + exp(-max(d, 0.0) * 8.0) * 0.3 * (1.0 - body)) * step(rnd, 0.6) * smoothstep(0.0, 0.25, age);
				dcol = mix(vec3(1.5, 0.4, 0.04), vec3(1.5, 0.06, 0.45), smoothstep(0.25, 0.35, rnd));
				dcol = mix(dcol, vec3(1.8, 0.9, 1.1), body * smoothstep(0.05, 0.25, -d) * 0.6);
				dglow = 0.45;
				tw = 1.0;
			} else if (LOOK == 15) {
				// a grain of his powder: a tiny turning flake, violet or ice blue, that catches the light now and then
				drop = 1.0;
				float turn = tm * (1.5 + rnd * 2.0) + rnd * 30.0;
				vec2 q = vec2(p.x * cos(turn) - p.y * sin(turn), p.x * sin(turn) + p.y * cos(turn));
				float face = 0.25 + 0.75 * abs(sin(turn * 1.7));
				float d = abs(q.x) / face + abs(q.y) - 0.34;
				float body = 1.0 - smoothstep(-0.05, 0.05, d);
				a = body + exp(-r2 * 9.0) * 0.28 * (1.0 - body);
				dcol = mix(vec3(0.55, 0.16, 1.5), vec3(0.3, 1.0, 1.6), step(0.5, fract(rnd * 7.0)));
				dcol = mix(dcol, vec3(1.7, 1.9, 2.1), body * smoothstep(0.75, 1.0, face));
				dglow = 0.55;
				tw = 1.0;
			} else if (LOOK == 16) {
				// a bubble: a thin bright skin, a glint high on one side, nothing inside
				drop = 1.0;
				float r1 = sqrt(r2);
				float skin = exp(-pow(abs((r1 - 0.7) * 10.0), 2.0));
				float glint = exp(-dot(p - vec2(-0.24, 0.28), p - vec2(-0.24, 0.28)) * 70.0);
				a = skin * 0.85 + glint + 0.1 * (1.0 - smoothstep(0.6, 0.72, r1));
				dcol = mix(vec3(0.08, 0.5, 1.2), vec3(0.5, 1.4, 1.5), 0.5 + 0.5 * p.y) + vec3(1.0) * glint;
				dglow = 0.6;
				tw = 1.0;
			}
			if (HEARTS) {
				a += (exp(-abs(p.x) * 16.0 - abs(p.y) * 2.6) + exp(-abs(p.y) * 16.0 - abs(p.x) * 2.6)) * 0.7;
			}
			a *= tw * (1.0 - smoothstep(0.55, 1.0, age)) * smoothstep(0.0, 0.05, age) * box;
			h = LOOK == 12 ? 0.32 + 0.62 * hu - age * 0.3 : ((LOOK == 3 || LOOK >= 10) ? 0.66 - age * 0.2 + exp(-r2 * 40.0) * 0.35 : 1.0 - age * 0.5);
			lit = 1.0;
		} else {
			float fade = smoothstep(0.0, 0.07, age) * (1.0 - smoothstep(0.5, 1.0, age));
			float tt = tm * (1.1 + 0.6 * rnd);
			if (LOOK == 1) {
				// a gob of lava, a little drawn out above (it drips), its skin cooling into dark plates of crust one by one,
				// the cracks between them glowing
				vec2 q = vec2(p.x * 1.15, p.y * (p.y > 0.0 ? 0.75 : 1.15));
				float wob = (vnoise(vec3(p * 2.2 + rnd * 9.0, tt * 1.5)) - 0.5) * 0.35;
				float v = 1.0 - length(q) / (0.8 * (1.0 - 0.25 * age)) + wob;
				vec2 cc = cells(p * 2.4 + rnd * 17.0);
				crust = smoothstep(0.3, 0.85, age * 1.25 + (cc.y - 0.5) * 0.6) * smoothstep(0.05, 0.14 + 0.08 * age, cc.x) * smoothstep(0.0, 0.25, v);
				h = v * 0.75 + 0.42 - age * 0.45 + (wob) * 0.4;
				lit = cc.y;
				a = smoothstep(0.0, 0.18, v) * smoothstep(0.0, 0.07, age) * (1.0 - smoothstep(0.75, 1.0, age)) * box;
			} else if (LOOK == 2) {
				// a soft glowing bell of the deep's light drifting up: a bright heart, a paler rim that pulses
				float pulse = 0.5 + 0.5 * sin(tm * 5.0 + rnd * 30.0);
				float n1 = vnoise(vec3(p * 1.8 + rnd * 11.0, tt * 1.2));
				vec2 q = vec2(p.x, p.y * (p.y > 0.0 ? 1.0 : 0.8));
				float r = length(q) + (n1 - 0.5) * 0.25;
				float sz = 0.72 * (1.0 - 0.2 * age);
				float v = 1.0 - r / sz;
				float ring = exp(-pow(abs((r - sz * 0.72) * 7.0), 2.0)) * (0.4 + 0.6 * pulse);
				h = v * 1.0 + ring * 0.25 - age * 0.35 + 0.05;
				a = (smoothstep(0.0, 0.7, v) * 0.85 + ring * 0.25) * fade * box;
				lit = pulse;
			} else if (LOOK == 4) {
				if (rnd < 0.22) {
					// now and then a banknote, fluttering as it tumbles: a border, a darker oval in the middle
					bill = 1.0;
					float fl = sin(tt * 7.0 + rnd * 40.0);
					float ang = rnd * 28.0 + tt * (rnd - 0.1) * 2.0;
					vec2 q = vec2(p.x * cos(ang) - p.y * sin(ang), p.x * sin(ang) + p.y * cos(ang));
					q.y /= max(abs(fl), 0.2);
					float inner = (1.0 - smoothstep(0.5, 0.55, abs(q.x))) * (1.0 - smoothstep(0.2, 0.24, abs(q.y)));
					float oval = 1.0 - smoothstep(0.12, 0.16, length(q * vec2(1.0, 1.6)));
					a = (1.0 - smoothstep(0.62, 0.67, abs(q.x))) * (1.0 - smoothstep(0.3, 0.35, abs(q.y))) * fade * box;
					lit = clamp(0.35 + 0.35 * inner - 0.3 * oval + 0.3 * fl, 0.0, 1.0);
				} else {
					// a gold coin spinning end over end: a raised rim and a mark in the middle, flashing as its face turns to you
					float sp = tt * (5.0 + rnd * 5.0) + rnd * 20.0;
					float cx = max(abs(cos(sp)), 0.12);
					float r = length(vec2(p.x / cx, p.y)) / 0.6;
					float rim = smoothstep(0.72, 0.8, r) * (1.0 - smoothstep(0.9, 0.98, r));
					float mark = 1.0 - smoothstep(0.3, 0.38, r);
					float flash = pow(abs(cos(sp)), 8.0);
					a = (1.0 - smoothstep(0.92, 1.0, r)) * fade * box;
					h = 0.46 + rim * 0.22 + mark * 0.12 + flash * 0.45 + p.y * 0.1;
				}
			} else if (LOOK == 5) {
				// a bubble: a thin bright skin, all but clear inside, a highlight up one side; it wobbles as it rises
				float wb = sin(tt * 6.0 + rnd * 30.0) * 0.06;
				vec2 q = vec2(p.x * (1.0 + wb), p.y * (1.0 - wb));
				float r = length(q);
				float rim = exp(-pow(abs((r - 0.62) * 10.0), 2.0));
				float hl = exp(-dot(q - vec2(-0.24, 0.26), q - vec2(-0.24, 0.26)) * 45.0);
				float fill = (1.0 - smoothstep(0.58, 0.62, r)) * 0.12;
				a = (rim * 0.75 + fill + hl * 0.9) * smoothstep(0.0, 0.07, age) * (1.0 - smoothstep(0.85, 1.0, age)) * box;
				h = 0.45 + rim * 0.3 + hl * 0.6;
			} else if (LOOK == 6) {
				// a cloud of swamp gas rolling over itself, a sickly glow deep in it
				float sp = rnd * 6.2832 + tt * 0.35 * (rnd - 0.5);
				vec2 q = vec2(p.x * cos(sp) - p.y * sin(sp), p.x * sin(sp) + p.y * cos(sp));
				float b1 = vnoise(vec3(q * 1.8 + rnd * 20.0, tt * 0.45 + rnd * 3.0)) * 0.62
						+ vnoise(vec3(q * 4.0 + 7.0, tt * 0.7 + rnd * 5.0)) * 0.38;
				float edge = length(p) * 1.4 + (b1 - 0.5) * 0.9;
				a = (1.0 - smoothstep(0.2, 0.95, edge)) * fade * box * 0.85;
				h = (0.78 - age * 0.7) * (1.0 - smoothstep(0.0, 0.95, edge)) + (b1 - 0.5) * 0.2 + 0.08;
				lit = b1;
			} else if (smoky > 0.5) {
				// a puff of black smoke, billows turning slowly, a dull ember glow in it while it's young
				float sp = rnd * 6.2832 + tt * 0.4 * (rnd - 0.5);
				vec2 q = vec2(p.x * cos(sp) - p.y * sin(sp), p.x * sin(sp) + p.y * cos(sp));
				float b1 = vnoise(vec3(q * 1.9 + rnd * 20.0, tt * 0.5 + rnd * 3.0)) * 0.62
						+ vnoise(vec3(q * 4.1 + 7.0, tt * 0.8 + rnd * 5.0)) * 0.38;
				float edge = length(p) * 1.45 + (b1 - 0.5) * 0.85;
				a = (1.0 - smoothstep(0.22, 0.95, edge)) * fade * box;
				h = (1.1 - age * 2.4) * (1.0 - smoothstep(0.0, 0.75, edge)) + (b1 - 0.5) * 0.3;
				lit = b1;
			} else {
				// a tongue of flame: round at its base, drawn up into a point that licks about on noise rising
				// through it, thinning and breaking up as it burns out
				float y = (p.y + 0.9) / 1.75;          // 0 at its base, 1 at its tip
				float n1 = vnoise(vec3(p.x * 1.6 + rnd * 13.0, p.y * 1.4 - tt * 3.2, rnd * 5.0));
				float n2 = vnoise(vec3(p.x * 3.6 - rnd * 7.0, p.y * 3.0 - tt * 5.4, 2.0 + rnd * 3.0));
				float n3 = vnoise(vec3(p.x * 7.5 + rnd * 3.0, p.y * 6.0 - tt * 8.5, 4.0 + rnd));
				float x = p.x * 1.55 + (n1 - 0.5) * 0.9 * y;
				float w = 0.75 * pow(max(sin(3.14159 * pow(clamp(y, 0.0, 1.0), 0.6)), 0.0), 0.8) * (1.0 - 0.15 * age);
				float v = 1.0 - abs(x) / max(w, 0.02) - (n2 - 0.35) * 1.2 * y - (n3 - 0.5) * 0.35 - age * 0.3;
				h = v * 0.7 + (1.0 - y) * 0.35 + 0.05 - age * 0.8 + (n3 - 0.5) * 0.2;
				if (HEARTS) {
					float hk = dat.z * smoothstep(0.08, 0.42, age);   // a heart-to-be curls into one as it rises
					float vh = -sd_heart(p * 1.3 + vec2(0.0, 0.04)) / 1.3 * 2.6 - (n2 - 0.5) * 0.15 - age * 0.25;
					v = mix(v, vh, hk);
					h = mix(h, vh * 0.8 + 0.45 - age * 0.4, hk);
					rosy = hk;
				}
				if (LOOK == 3) {
					// warm at its foot, violet at its point, cooling along the rainbow as it rises and burns out
					hu = 0.55 * clamp(y, 0.0, 1.0) + 0.5 * age * age + (rnd - 0.5) * 0.14 + (n1 - 0.5) * 0.1;
					h += 0.04 + 0.16 * age;   // (it keeps its colour as it goes instead of darkening to soot)
				} else if (LOOK == 7) {
					// splintered like ice: its edges stepped into shards, crisp, not soft
					v = 1.0 - abs(x) / max(w, 0.02) - (floor(n2 * 5.0) / 5.0 - 0.35) * 1.2 * y - (n3 - 0.5) * 0.2 - age * 0.3;
					h = v * 0.7 + (1.0 - y) * 0.35 + 0.1 - age * 0.7;
					soft = 0.1;
				} else if (LOOK == 8) {
					// darker blisters bubbling up through the poison
					h -= smoothstep(0.6, 0.75, vnoise(vec3(p * 3.0 + rnd * 7.0, tt * 1.5))) * 0.35 * (1.0 - 0.5 * y) - 0.06;
				} else if (LOOK == 9) {
					// a wisp: drawn tall and thin, swaying slowly, see-through, cooling to nothing
					float y2 = (p.y + 0.95) / 1.9;
					float sw = sin(tt * 2.2 + y2 * 4.0 + rnd * 9.0) * 0.35 * y2;
					float w9 = 0.5 * pow(max(sin(3.14159 * pow(clamp(y2, 0.0, 1.0), 0.5)), 0.0), 1.2) * (1.0 - 0.3 * age);
					v = 1.0 - abs(p.x * 1.4 + sw + (n1 - 0.5) * 0.5 * y2) / max(w9, 0.02) - (n2 - 0.4) * 0.8 * y2 - age * 0.35;
					h = v * 0.6 + (1.0 - y2) * 0.3 + 0.15 - age * 0.45;
					soft = 0.5;
				} else if (LOOK == 10) {
					// the colour it was born in (the fire turns round the wheel; each flame keeps its own as it goes)
					hu = (tm - age * 0.75) * 0.3 + (n1 - 0.5) * 0.06;
					h += 0.04 + 0.16 * age;
				} else if (LOOK == 11) {
					// born green, turning teal, blue and violet as it rises, shimmering in curtains
					hu = 0.33 + 0.55 * clamp(age * 1.1 + y * 0.2, 0.0, 1.0) + (n1 - 0.5) * 0.06;
					h += 0.04 + 0.16 * age;
					v *= 0.75 + 0.35 * vnoise(vec3(p.x * 8.0 + rnd * 5.0, tt * 1.5, 3.0));
				} else if (LOOK == 12) {
					// forked at its tip, and burning out to soot as it rises
					v -= smoothstep(0.5, 0.95, y) * (1.0 - smoothstep(0.0, 0.2, abs(x))) * 0.8;
					h = v * 0.75 + (1.0 - y) * 0.42 - age * 0.75 + (n3 - 0.5) * 0.2;
				} else if (LOOK == 13) {
					float kind = fract(rnd * 7.31);             // (which of the two it is born as)
					if (rnd < 0.09) {
						// a smug one: its tip curls over and winds itself up as it goes
						vec2 q = vec2(p.x * (fract(rnd * 97.0) < 0.5 ? 1.0 : -1.0), p.y) + (vec2(n2, n3) - 0.5) * vec2(0.13, 0.09);
						vec2 k = curl_flame(q, smoothstep(0.0, 0.55, age));
						v = k.x * (1.0 - 0.3 * age) - age * 0.12;
						h = 0.26 + v * 0.78 - age * 0.25 + (n3 - 0.5) * 0.2;
						sour = smoothstep(0.2, 0.34, k.y + (n2 - 0.5) * 0.2);
						soft = 0.14;
					} else {
						// a slim tongue snaking as it goes, born one color; the other shoots up through it and past
						x = p.x * 1.85 + (n1 - 0.5) * 1.1 * y + sin(y * 4.6 - tt * 5.0 + rnd * 20.0) * 0.26 * y;
						v = 1.0 - abs(x) / max(w, 0.02) - (n2 - 0.35) * 0.9 * y - (n3 - 0.5) * 0.22 - age * 0.3;
						float at = age * 3.4 - 0.55 + (n2 - 0.5) * 0.7 - abs(x) * 0.5;
						float past = smoothstep(y - 0.05, y + 0.07, at);
						// (the green always keeps a violet edge: that is what shows it against grass and leaves)
						sour = (kind < 0.45 ? past : 1.0 - past) * smoothstep(0.1, 0.22, v);
						h = v * 0.72 + (1.0 - y) * 0.33 + 0.1 - age * 0.45 + (n3 - 0.5) * 0.2;
						h -= 0.18 * exp(-pow(abs((at - y) * 9.0), 2.0));   // (a dark seam where they pass)
					}
				} else if (LOOK == 14) {
					// a small equalizer: four columns side by side, uneven as stairs, easing up and down past each other, all of them lower as
					// it burns out; its foot melts away. Soft while it is still in the jet, sharper as it leaves, violet as it goes
					const float W = 0.55;
					vec2 q = vec2(p.x, p.y + 0.9) / W;
					v = skyline(q, 1.0 - 0.2 * age, 1.3 / W * (1.0 - 0.42 * age), tt * 0.9, vkey);
					h = banded(min(v * 1.7, 0.95 - 0.26 * q.y / (1.0 - 0.42 * age)) - 0.4 * smoothstep(0.35, 1.0, age));
					soft = mix(0.45, 0.15, smoothstep(0.0, 0.3, age)) / max(smoothstep(0.0, 0.9, q.y), 0.05);
				} else if (LOOK == 15) {
					// a rolling puff, folding in on itself; while it is young the curse's light shows in its folds, then it is only smoke
					float sp = rnd * 6.2832 + tt * 0.7 * (rnd < 0.5 ? 1.0 : -1.0);
					vec2 q = vec2(p.x * cos(sp) - p.y * sin(sp), p.x * sin(sp) + p.y * cos(sp));
					float b1 = vnoise(vec3(q * 2.1 + rnd * 20.0, tt * 0.5 + rnd * 3.0)) * 0.62 + n3 * 0.38;
					float edge = length(p) * 1.5 + (b1 - 0.5) * 0.95;
					v = 0.9 - edge;
					float fold = pow(1.0 - smoothstep(0.0, 0.24, abs(b1 - 0.52 + 0.05 * sin(tt * 2.0 + rnd * 9.0))), 1.6);
					h = 0.5 - age * 0.55 - edge * 0.18 + fold * 0.5 * (1.0 - smoothstep(0.15, 0.6, age)) * smoothstep(0.95, 0.35, edge);
					soft = 0.45;
				} else if (LOOK == 16) {
					if (fract(rnd * 7.31) < 0.28) {
						// a ring of sound let go: it opens as it rises and thins away
						float rr = mix(0.22, 0.74, smoothstep(0.0, 0.8, age));
						float d = abs(length(p * vec2(1.0, 1.55)) - rr);
						v = (mix(0.13, 0.05, age) - d) * 4.5;
						h = 0.86 - age * 0.45;
						soft = 0.3;
					} else {
						h += 0.06 + 0.14 * age;
					}
				}
				a = smoothstep(0.0, soft, v) * fade * box * (LOOK == 9 ? 0.8 : 1.0);
			}
		}
	}
	vec3 col;
	float glow;           // the share of it that adds light rather than covering what's behind
	if (HEARTS) {
		col = heart_ramp(h, rosy);
		glow = 0.55 + 0.4 * smoothstep(0.3, 1.0, h);   // (mostly added: overlapping flames brighten, never outline each other)
	} else if (LOOK == 1) {
		col = mix(magma_ramp(h), mix(vec3(0.022, 0.016, 0.014), vec3(0.09, 0.07, 0.062), lit), crust);
		glow = (0.5 + 0.45 * smoothstep(0.3, 1.0, h)) * (1.0 - crust);
	} else if (LOOK == 3) {
		col = prism_ramp(h, hu);
		glow = 0.55 + 0.4 * smoothstep(0.3, 1.0, h);
	} else if (LOOK == 2) {
		col = abyss_ramp(h);
		glow = 0.5 + 0.35 * smoothstep(0.3, 1.0, h);   // (mostly light, but its deep fringes cover a little, so it reads on a bright sky)
	} else if (LOOK == 4) {
		// (coins are metal: mostly solid, their flash blooms; the notes are paper)
		col = bill > 0.5 ? mix(vec3(0.03, 0.1, 0.03), vec3(0.32, 0.62, 0.26), lit) : gold_ramp(h);
		glow = bill > 0.5 ? 0.04 : 0.3 + 0.6 * smoothstep(0.5, 1.0, h);
	} else if (LOOK == 5) {
		col = water_ramp(h);
		glow = 0.45 + 0.45 * smoothstep(0.4, 1.0, h);
	} else if (LOOK == 6) {
		col = swamp_ramp(h);
		glow = 0.15 + 0.6 * smoothstep(0.45, 1.0, h);   // (murky clouds that cover, glowing where it's thick)
	} else if (LOOK == 7) {
		col = frost_ramp(h);
		glow = 0.5 + 0.4 * smoothstep(0.3, 1.0, h);
	} else if (LOOK == 8) {
		col = drop > 0.5 ? dcol : venom_ramp(h);
		glow = drop > 0.5 ? dglow : 0.5 + 0.4 * smoothstep(0.3, 1.0, h);
	} else if (LOOK == 9) {
		col = ghost_ramp(h);
		glow = 0.7 + 0.25 * smoothstep(0.3, 1.0, h);
	} else if (LOOK == 12) {
		col = dragon_ramp(h);
		glow = 0.3 + 0.62 * smoothstep(0.5, 1.1, h);   // (its crimson and sooty fringes cover: deep red against a bright sky)
	} else if (LOOK == 13) {
		// (both mostly cover: added up, the two of them would wash each other out to a pale grey)
		col = drop > 0.5 ? dcol : mix(grape_ramp(h), sour_ramp(h), sour);
		glow = drop > 0.5 ? dglow : mix(0.05 + 0.33 * smoothstep(0.65, 1.25, h), 0.2 + 0.58 * smoothstep(0.45, 1.1, h), sour);
	} else if (LOOK == 14) {
		// (it mostly covers: added up, magenta and orange wash out to a pale pink)
		col = drop > 0.5 ? dcol : mix(drive_ramp(h), mix(vec3(0.2, 0.02, 0.6), vec3(0.42, 0.05, 1.25), smoothstep(0.1, 0.5, h)), hu);
		glow = drop > 0.5 ? dglow : 0.1 + 0.3 * smoothstep(0.5, 1.1, h);
	} else if (LOOK == 15) {
		// (smoke covers; only the curse's own light adds)
		col = drop > 0.5 ? dcol : curse_ramp(h);
		glow = drop > 0.5 ? dglow : 0.04 + 0.6 * smoothstep(0.5, 1.0, h);
	} else if (LOOK == 16) {
		col = drop > 0.5 ? dcol : siren_ramp(h);
		glow = drop > 0.5 ? dglow : 0.4 + 0.45 * smoothstep(0.4, 1.0, h);
	} else if (LOOK >= 10) {
		col = cyc_ramp(h, hu);
		glow = 0.55 + 0.4 * smoothstep(0.3, 1.0, h);
	} else if (smoky > 0.5) {
		float ember = smoothstep(0.62, 1.05, h - (dat.w > 0.75 ? 0.15 : 0.0));   // (the jet: a glow at its root)
		col = mix(t * 0.16 + vec3(0.004), t * 0.65 + vec3(0.015), lit) + vec3(2.0, 0.42, 0.06) * ember * 1.3;
		glow = ember * 0.7;
		a = min(a * 1.25, 1.0);
	} else {
		col = flame_ramp(h, t);
		glow = 0.55 + 0.4 * smoothstep(0.3, 1.0, h);
	}
	// melting into whatever it touches
	vec4 sv = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
	a *= clamp((-sv.z / sv.w + VERTEX.z) / max(0.35 * vsz, 0.03), 0.0, 1.0);
	a = clamp(a * vdim, 0.0, 1.0);
	ALBEDO = col * a;
	ALPHA = a * (1.0 - glow);
}
"""

const SHADERS := {
	"billow": [BILLOW_SHADER, 0], "fireball": [FIREBALL_SHADER, 1], "spark": [SPARK_SHADER, 2],
	"star": [STAR_SHADER, 3], "flash": [STAR_SHADER, 3], "ring": [RING_SHADER, 1], "debris": [DEBRIS_SHADER, 0],
	"swing": [SWING_SHADER, 2], "fly_fire": [FLY_FIRE_SHADER, 1], "sara_hearts": [FLY_FIRE_SHADER, 1],
	"magma_fire": [FLY_FIRE_SHADER, 1], "abyss_fire": [FLY_FIRE_SHADER, 1], "prismatic_fire": [FLY_FIRE_SHADER, 1],
	"coin_fire": [FLY_FIRE_SHADER, 1], "bubble_fire": [FLY_FIRE_SHADER, 1], "swamp_fire": [FLY_FIRE_SHADER, 1],
	"frost_fire": [FLY_FIRE_SHADER, 1], "venom_fire": [FLY_FIRE_SHADER, 1], "ghost_fire": [FLY_FIRE_SHADER, 1],
	"chroma_fire": [FLY_FIRE_SHADER, 1], "aurora_fire": [FLY_FIRE_SHADER, 1], "dragon_fire": [FLY_FIRE_SHADER, 1],
	"griefer_fire": [FLY_FIRE_SHADER, 1], "overdrive_fire": [FLY_FIRE_SHADER, 1],
	"curse_fire": [FLY_FIRE_SHADER, 1], "siren_fire": [FLY_FIRE_SHADER, 1],
}
# (Dec 11, the type-shared flames: their LOOK in FLY_FIRE_SHADER; Dec 16: the Infernal Dragon's "dragonfire", 12;
# Dec 25: The Griefer's own, 13; Dec 26: the demon synth cadet's, 14; Dec 31: the Cursed Djinn's, 15, and the Siren's, 16)
const NEW_FLAME_LOOK := {"coin_fire": 4, "bubble_fire": 5, "swamp_fire": 6, "frost_fire": 7, "venom_fire": 8,
	"ghost_fire": 9, "chroma_fire": 10, "aurora_fire": 11, "dragon_fire": 12, "griefer_fire": 13, "overdrive_fire": 14,
	"curse_fire": 15, "siren_fire": 16}
# Flame kinds with a look of their own -> their material (FLY_FIRE_SHADER variants). The demon's wardrobe ids
# (Characters.TRAILS["demon"]) for the outfits' own flames, plus the owner-only set's.
const FLAME_LOOKS := {"magma": "magma_fire", "abyss_glow": "abyss_fire", "prismatic_flame": "prismatic_fire",
	"sara_hearts": "sara_hearts",
	"coin_toss": "coin_fire", "bubble_spray": "bubble_fire", "swamp_gas": "swamp_fire", "frostfire": "frost_fire",
	"venom_flame": "venom_fire", "ghostfire": "ghost_fire", "chroma_cycle": "chroma_fire", "aurora_flame": "aurora_fire",
	"dragonfire": "dragon_fire", "griefer_flame": "griefer_fire", "overdrive_flame": "overdrive_fire",
	"curse_smoke": "curse_fire", "siren_song": "siren_fire"}


static func _mat(key: String) -> ShaderMaterial:
	if not _cache.has(key):
		var code: String = (SHADERS[key][0] as String).replace("HEAD", BILLOW_HEAD).replace("NOISE", NOISE)
		if key == "flash":    # a flash shines over everything, it isn't cut off by the ground
			code = code.replace("fog_disabled;", "fog_disabled, depth_test_disabled;")
		elif key == "sara_hearts":
			code = code.replace("const bool HEARTS = false;", "const bool HEARTS = true;")
		elif key in ["magma_fire", "abyss_fire", "prismatic_fire"]:
			code = code.replace("const int LOOK = 0;", "const int LOOK = %d;" % {"magma_fire": 1, "abyss_fire": 2, "prismatic_fire": 3}[key])
		elif NEW_FLAME_LOOK.has(key):
			code = code.replace("const int LOOK = 0;", "const int LOOK = %d;" % NEW_FLAME_LOOK[key])
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(code)
		var m := ShaderMaterial.new()
		m.shader = sh
		m.render_priority = SHADERS[key][1]
		_cache[key] = m
	return _cache[key]


# --- shared meshes ---------------------------------------------------------------------------

static func _q() -> int:
	return clampi(quality, 0, 2)


# How many pieces to actually make at this graphics quality.
static func _count(n: int) -> int:
	return maxi(1, int(n * [0.4, 1.0, 1.6][_q()]))


# A number 0..1 from a position: the same on every screen, no shared random numbers.
static func hash01(v: Vector3) -> float:
	return fposmod(sin(v.dot(Vector3(12.9898, 78.233, 37.719))) * 43758.5453, 1.0)


static func _q8(x: float) -> float:
	return roundf(clampf(x, 0.0, 1.0) * 255.0) / 255.0


# A mesh of sphere lumps for the billow shaders. lumps: [centre (inside -1..1), radius, delay, random].
static func _lumps_mesh(key: String, lumps: Array) -> ArrayMesh:
	key += str(_q())
	if _cache.has(key):
		return _cache[key]
	var seg: int = [8, 10, 14][_q()]
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = seg
	sm.rings = seg / 2
	var src := sm.get_mesh_arrays()
	var sv: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
	var si: PackedInt32Array = src[Mesh.ARRAY_INDEX]
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()
	for l in lumps:
		var c: Vector3 = l[0]
		var cc := Color(_q8(c.x * 0.5 + 0.5), _q8(c.y * 0.5 + 0.5), _q8(c.z * 0.5 + 0.5), _q8(l[3]))
		var cq := Vector3(cc.r, cc.g, cc.b) * 2.0 - Vector3.ONE
		var base := verts.size()
		for v in sv:
			var n := v.normalized()
			verts.append(cq + n * float(l[1]))
			normals.append(n)
			colors.append(cc)
			uv2.append(Vector2(l[1], l[2]))
		for i in si:
			idx.append(base + i)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_COLOR] = colors
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.custom_aabb = AABB(Vector3(-3.5, -2.0, -3.5), Vector3(7.0, 7.0, 7.0))
	_cache[key] = m
	return m


# A cluster of lumps: a big one in the middle, smaller ones round it (puffs, fireballs), or a
# taller stack whose upper lumps start later (smoke).
static func _cluster(kind: String, n: int) -> ArrayMesh:
	var key := "%s%d" % [kind, n]
	if _cache.has(key + str(_q())):
		return _cache[key + str(_q())]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var lumps := []
	var tall := kind == "smoke"
	var fire := kind == "fire"
	lumps.append([Vector3(0, 0.05 if tall else 0.0, 0), 0.5 if tall else 0.55, 0.0, 0.5])
	for i in n - 1:
		var a := TAU * (i + rng.randf() * 0.6) / (n - 1)
		var k := float(i) / maxf(n - 2, 1)
		var y := rng.randf_range(-0.2, 0.3)
		var rad := rng.randf_range(0.28, 0.45)
		var delay := rng.randf_range(0.0, 0.08)
		if tall:
			y = lerpf(-0.1, 0.75, k) + rng.randf_range(-0.1, 0.1)
			rad = rng.randf_range(0.3, 0.5)
			delay = k * 0.3 + rng.randf() * 0.05
		if fire:
			rad = rng.randf_range(0.22, 0.38)
		lumps.append([Vector3(cos(a) * rad, y, sin(a) * rad), rng.randf_range(0.42, 0.56) if fire else rng.randf_range(0.36, 0.5), delay, rng.randf()])
	return _lumps_mesh(key, lumps)


# Lumps round a ring of radius 1 on the ground (dust kicked up round a point).
static func _ring_lumps(n: int) -> ArrayMesh:
	var key := "dust%d" % n
	if _cache.has(key + str(_q())):
		return _cache[key + str(_q())]
	var rng := RandomNumberGenerator.new()
	rng.seed = 9100 + n
	var lumps := []
	for i in n:
		var a := TAU * (i + rng.randf_range(-0.3, 0.3)) / n
		var r := rng.randf_range(0.75, 0.95)
		lumps.append([Vector3(cos(a) * r, rng.randf_range(0.0, 0.1), sin(a) * r), rng.randf_range(0.26, 0.36), rng.randf() * 0.12, rng.randf()])
	return _lumps_mesh(key, lumps)


# n quads the shaders place themselves; each quad's random numbers in its colour (r = i / (n - 1)
# when `ordered`, for things laid out along a line).
static func _quads(key: String, n: int, ordered := false) -> ArrayMesh:
	key = "%s%d" % [key, n]
	if _cache.has(key):
		return _cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var first := float(i) / maxf(n - 1, 1) if ordered else (i + rng.randf()) / n
		var c := Color(first, rng.randf(), rng.randf(), rng.randf())
		for uv in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			st.set_color(c)
			st.set_uv(uv)
			st.add_vertex(Vector3(uv.x - 0.5, uv.y - 0.5, 0.0))
	var m := st.commit()
	m.custom_aabb = AABB(Vector3(-16, -16, -16), Vector3(32, 32, 32))
	_cache[key] = m
	return m


# n chunky faceted bits (jittered boxes, flat-shaded), all built at the origin: the shader throws them.
static func _chunks(n: int) -> ArrayMesh:
	var key := "chunks%d" % n
	if _cache.has(key):
		return _cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = 4400 + n
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quads := [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]
	for i in n:
		var c := Color((i + rng.randf()) / n, rng.randf(), rng.randf(), rng.randf())
		var s := Vector3(rng.randf_range(0.7, 1.4), rng.randf_range(0.5, 1.1), rng.randf_range(0.7, 1.3))
		var corners := []
		for k in 8:
			var p := Vector3(-0.5 if k & 1 == 0 else 0.5, -0.5 if k & 2 == 0 else 0.5, -0.5 if k & 4 == 0 else 0.5)
			corners.append(p * s + Vector3(rng.randf_range(-0.15, 0.15), rng.randf_range(-0.15, 0.15), rng.randf_range(-0.15, 0.15)))
		for q in quads:
			for tri in [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]:
				var a: Vector3 = corners[tri[0]]
				var b: Vector3 = corners[tri[1]]
				var d: Vector3 = corners[tri[2]]
				var nrm := (b - a).cross(d - a).normalized()
				var mid := (a + b + d) / 3.0
				if nrm.dot(mid) < 0.0:
					nrm = -nrm
				else:          # Godot's front faces wind clockwise
					var t := b
					b = d
					d = t
				for v in [a, b, d]:
					st.set_color(c)
					st.set_normal(nrm)
					st.add_vertex(v)
	var m := st.commit()
	m.custom_aabb = AABB(Vector3(-12, -12, -12), Vector3(24, 24, 24))
	_cache[key] = m
	return m


# --- spawning --------------------------------------------------------------------------------

# One effect mesh at `pos`, its age run from 0 to 1 over `life` seconds (after `delay`), then freed.
static func _spawn(parent: Node, mesh: Mesh, mat: Material, pos: Vector3, life: float, params := {}, delay := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_instance_shader_parameter("seed", hash01(pos) * 10.0)
	for k in params:
		mi.set_instance_shader_parameter(k, params[k])
	parent.add_child(mi)
	mi.global_position = pos
	var tw := mi.create_tween()
	if delay > 0.0:
		mi.visible = false
		tw.tween_interval(delay)
		tw.tween_callback(mi.show)
	tw.tween_method(func(v: float) -> void: mi.set_instance_shader_parameter("age", v), 0.0, 1.0, life)
	tw.tween_callback(mi.queue_free)
	return mi


# How much a colour should glow (bright warm colours glow, dark ones don't) and smoulder (dark reds).
static func _glow_of(c: Color) -> float:
	var hi := maxf(c.r, maxf(c.g, c.b))
	var lo := minf(c.r, minf(c.g, c.b))
	return clampf((hi - 0.55) * 1.6, 0.0, 1.0) * (0.35 + 0.65 * (hi - lo))


static func _ember_of(c: Color) -> float:
	var hi := maxf(c.r, maxf(c.g, c.b))
	if c.r < c.b * 1.2 or c.r < c.g:
		return 0.0
	return 1.0 - smoothstep(0.2, 0.5, hi)


# --- the effects -----------------------------------------------------------------------------

# A quick soft billow that swells and thins away, plus a few motes: hits, possessions, skills.
static func puff(parent: Node, pos: Vector3, color: Color, size: float = 1.0) -> void:
	var mi := _spawn(parent, _cluster("puff", [4, 6, 8][_q()]), _mat("billow"), pos, 0.55 + 0.05 * size, {
		"tint": color, "spread": 0.35, "rise": 0.3, "glow": _glow_of(color), "ember": _ember_of(color)})
	mi.scale = Vector3.ONE * 0.55 * size
	mi.rotation.y = hash01(pos + Vector3(3, 1, 7)) * TAU
	if _glow_of(color) > 0.2:
		flash(parent, pos, color.lightened(0.4), 0.9 * size, 0.2, 0.8)
	var mote := color
	if maxf(color.r, maxf(color.g, color.b)) < 0.4:     # dark smoke: embers (hellish) or pale sparks
		mote = Color(1.0, 0.4, 0.1) if _ember_of(color) > 0.2 else color.lightened(0.55)
	burst(parent, pos, mote, int(4 + 4 * size), 1.4 + size * 1.2, 0.5)


# A demon changing into a prop or back (Ted, Dec 13: the old puff was "a very basic boring sphere"): smoke wound round
# it, a pop, embers, a puff ring on the ground, a faint sigil and a little horned cloud (scripts/transform_fx.gd).
# `feet` = where it stands, `height` = how tall the thing changing is (m), `width` 0 = from the height.
static func transform_poof(parent: Node, feet: Vector3, height := 1.1, width := 0.0) -> void:
	load("res://scripts/transform_fx.gd").poof(parent, feet, height, width, quality)


# A flying demon's flames (Ted, Nov 18): hellfire licking down from under it and trailing behind as it goes.
# Continuous: switch it on and off with `emitting`. Add it as a child of the flier, at its feet.
# (It's a CPUParticles3D only so the players' code keeps working; it never draws or emits anything itself:
# it stays hidden, so it never touches the shared random numbers. The flames are a FlyFlames node it
# hands to its parent, which watches `emitting` and runs the fire: FLY_FIRE_SHADER on one MultiMesh.)
static func fly_flames() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 1
	p.emitting = false
	p.visible = false
	if "use_fixed_seed" in p:
		p.set("use_fixed_seed", true)
	var fx := FlyFlames.new()
	fx.src = p
	fx.mat = _mat("fly_fire")
	fx.q = _q()
	p.set_meta("fx", fx)
	p.add_child(fx)
	return p


# What the fire burns from: `body_of` gives [the body or disguise as drawn, the disguise's name ("" for a body)], asked
# as it burns, so a new disguise is followed at once. Without it the fire starts at the flier's own place.
static func flame_body(p: CPUParticles3D, body_of: Callable) -> void:
	if p and p.has_meta("fx") and is_instance_valid(p.get_meta("fx")):
		p.get_meta("fx").body_of = body_of


# Flying flames in another colour (a demon's wardrobe choice). A dark colour ("Black Smoke") burns as smoke.
static func tint_flames(p: CPUParticles3D, c: Color) -> void:
	if p and p.has_meta("fx"):
		var fx = p.get_meta("fx")
		if is_instance_valid(fx):
			fx.set_tint(c)
		flame_kind(p, _kind_of_tint(c))


# Flame kinds with a look of their own (not just a colour): "" the usual fire, "sara_hearts" Sara's hearts, "magma"
# the Magma Golem's, "abyss_glow" the Deep Lure's, "prismatic_flame" the Prismatic Fiend's (FLAME_LOOKS). The players'
# code only tints its flames (Characters.trail_color), so a kind is also picked from its trail's own colour
# (Characters.TRAILS, SaraSet.TRAIL_COLOURS) in tint_flames; calling this directly works too.
static func flame_kind(p: CPUParticles3D, kind: String) -> void:
	if p == null or not p.has_meta("fx"):
		return
	var fx = p.get_meta("fx")
	if is_instance_valid(fx):
		var k := kind if FLAME_LOOKS.has(kind) else ""
		fx.set_look(k, _mat(FLAME_LOOKS[k] if k != "" else "fly_fire"))


static func _kind_of_tint(c: Color) -> String:
	const SARA_SET := "res://scripts/sara/sara_set.gd"
	if ResourceLoader.exists(SARA_SET):
		var hex: String = load(SARA_SET).trail_hex("sara_hearts")
		if hex != "" and c.is_equal_approx(Color(hex)):
			return "sara_hearts"
	# (loaded here, not preloaded: characters.gd is a big script and some of what it loads loads this one)
	for t in load("res://scripts/characters.gd").TRAILS.get("demon", []):
		if FLAME_LOOKS.has(t[0]) and c.is_equal_approx(Color(t[2])):
			return t[0]
	return ""


# One flier's fire: ONE MultiMesh of quads (FLY_FIRE_SHADER): instance 0 the jet, then the flames it sheds into
# the world, then the embers. Flames and embers are moved here each frame (world positions, so the flier leaves
# them behind), from its own random numbers (never the shared ones). Asleep (hidden, nothing per frame but a
# check) once the flier has landed and the last flame has burnt out.
class FlyFlames extends Node3D:
	const FlameRoots = preload("res://scripts/flame_roots.gd")
	var src: CPUParticles3D
	var mat: Material
	var q := 1
	var tint := Color(1.0, 0.45, 0.1)
	var hearts := false
	var look := ""            # a flame kind with a look of its own (Effects.FLAME_LOOKS), "" the usual fire
	var _mm: MultiMesh
	var _mmi: MultiMeshInstance3D
	var _flames := []         # [age, world position, velocity, seed, life, size, heart 0/1]
	var _embers := []         # [age, world position, velocity, seed, life, size]
	var _nf := 0
	var _ne := 0
	var _tf := 0.0
	var _te := 0.0
	var _power := 0.0
	var _last := Vector3.INF
	var _vel := Vector3.ZERO  # the flier's own speed (smoothed): bends the jet back as it goes
	var _alive := 0
	var body_of := Callable()    # -> [the body or disguise this fire burns from, the disguise's name ("" = a body)]
	var _roots := FlameRoots.new()
	var _nt := 0
	var _spread := 0.0
	var _trim := 1.0
	var _rng := RandomNumberGenerator.new()
	const LIFE := 0.55          # a flame's life, seconds
	const SMOKE_LIFE := 1.2     # a puff's (black smoke)
	const HEART_LIFE := 1.15
	const HEART_SHARE := 0.28   # how many of the hearts trail's flames curl into hearts
	const CURLS := 0.09         # how many of The Griefer's curl their tips over (the shader has the same number: LOOK 13)
	const EMBER_LIFE := 1.1
	const JET_LEN := 1.15       # metres
	const JET_WIDE := 0.62
	const LEAN := 0.1           # how far the jet bends back per m/s of flight
	const FastFlight = preload("res://scripts/fast_flight.gd")
	const MORE := 1.7              # at a run (fast_flight.gd): as many flames more, each this much longer-lived and bigger...
	const MORE_LIFE := 1.25
	const MORE_BIG := 1.3
	const MORE_JET := Vector2(1.25, 1.6)   # ...and the jet so much wider and longer. First guesses
	const MORE_LEAN := 0.16        # ...bent further back
	var _hot := 0.0                # how much of that shows now
	var _is_fast := false
	const FLAMES := [10, 18, 26]   # by graphics quality
	const EMBERS := [4, 8, 12]
	const TONGUES := [4, 6, 8]     # little flames taking root on the body itself, at most
	const TONGUE_LEN := 0.62
	const TONGUE_AREA := 0.36      # m² shared out among them (as much fire however many there are)
	const FEET_LEN := 0.85         # ...and when they are all there is (a table's four feet: no jet in the middle)
	const FEET_AREA := 0.8
	const NONE := Transform3D(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO)
	# (Dec 11, the type-shared flames) look -> [flame life x, ember life x, flame rise (m/s², negative falls),
	# ember fall (m/s², 0: they float up and wander), shed speed x, ember size x, ember speed x]
	const MOTION := {
		"coin_toss": [1.7, 1.2, -6.0, 0.0, 1.0, 1.8, 0.8],      # coins tossed out, falling; gold glints
		"bubble_spray": [2.0, 0.9, 1.0, 5.0, 0.45, 1.0, 1.5],    # bubbles drifting up; spray drops falling
		"swamp_gas": [2.6, 2.0, 0.5, 0.0, 0.4, 1.5, 0.45],      # lazy clouds; glowing flecks
		"frostfire": [1.2, 2.2, 1.6, 0.7, 0.8, 2.2, 0.5],       # snowflakes drifting down
		"venom_flame": [1.1, 0.9, 2.4, 6.0, 1.0, 2.4, 0.6],     # droplets of venom dripping off, falling (Dec 17: bigger, 1.4 was)
		"ghostfire": [1.8, 2.0, 1.2, 0.0, 0.6, 1.6, 0.45],      # slow wisps
		"chroma_cycle": [1.3, 1.5, 2.2, 0.0, 1.0, 2.0, 1.0],
		"aurora_flame": [1.6, 1.6, 1.8, 0.0, 0.8, 1.6, 0.7],
		"dragonfire": [1.25, 1.6, 2.0, 1.6, 1.05, 3.2, 0.75],   # (Dec 16) forked crimson tongues; shed scales fluttering down
		"griefer_flame": [1.45, 1.2, 2.1, 4.0, 1.0, 2.7, 1.1],  # (Dec 25) two-colored tongues, some curling; falling grapes
		"overdrive_flame": [1.35, 1.4, 2.0, 0.0, 0.9, 1.35, 0.8],  # (Dec 26) tongues clipped flat; a few square sparks
		"curse_smoke": [1.9, 1.9, 1.1, 0.8, 0.6, 1.45, 0.6],      # (Dec 31) rolling smoke; powder that hangs and sinks
		"siren_song": [1.6, 1.8, 1.5, 0.0, 0.8, 1.45, 0.55],    # (Dec 31) blue fire and rings of sound; bubbles
	}

	func _ready() -> void:
		_rng.seed = 7171
		_adopt.call_deferred()

	# Move out from under the hidden particles node, next to it.
	func _adopt() -> void:
		if not is_instance_valid(src):
			queue_free()
			return
		if src.get_parent() == null:
			_adopt.call_deferred()
			return
		reparent(src.get_parent(), false)
		var nf := roundi(FLAMES[clampi(q, 0, 2)] * MORE)
		var ne: int = EMBERS[clampi(q, 0, 2)]
		_mm = MultiMesh.new()
		_mm.transform_format = MultiMesh.TRANSFORM_3D
		_mm.use_colors = true
		_mm.use_custom_data = true
		_mm.mesh = QuadMesh.new()
		_nt = TONGUES[clampi(q, 0, 2)]
		_mm.instance_count = 1 + nf + ne + _nt
		for i in _mm.instance_count:
			_mm.set_instance_transform(i, NONE)
			_mm.set_instance_custom_data(i, Color(1.0, 0.37, 0.0, 1.0 if i == 0 else (0.85 if i > nf + ne else (0.5 if i > nf else 0.0))))
		for i in nf:
			_flames.append([1.0, Vector3.ZERO, Vector3.ZERO, 0.0, LIFE, 1.0, 0.0])
		for i in ne:
			_embers.append([1.0, Vector3.ZERO, Vector3.ZERO, 0.0, EMBER_LIFE, 0.04])
		_mmi = MultiMeshInstance3D.new()
		_mmi.multimesh = _mm
		_mmi.material_override = mat
		_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_mmi.custom_aabb = AABB(Vector3(-9, -9, -9), Vector3(18, 18, 18))
		_mmi.visible = false
		add_child(_mmi)
		set_tint(tint)

	func set_tint(c: Color) -> void:
		tint = c
		if _mm:
			for i in _mm.instance_count:
				_mm.set_instance_color(i, Color(c.r, c.g, c.b, 1.0))

	func set_look(kind: String, m: Material) -> void:
		look = kind
		hearts = kind == "sara_hearts"
		mat = m
		if _mmi:
			_mmi.material_override = m

	func _smoky() -> bool:
		return not hearts and look == "" and maxf(tint.r, maxf(tint.g, tint.b)) < 0.33

	func _process(delta: float) -> void:
		if not is_instance_valid(src):
			queue_free()
			return
		if _mm == null:
			return
		position = src.position
		var on := src.emitting
		var gp := global_position
		var prev := gp             # where it was last frame (flames due in between are shed along the way)
		if _last != Vector3.INF and delta > 0.0:
			var step := (gp - _last) / delta
			if step.length() < 40.0:   # (not a teleport or a respawn)
				_vel = _vel.lerp(step, minf(delta * 10.0, 1.0))
				prev = _last
		_last = gp
		if not on and _power <= 0.0 and _alive == 0:
			if _mmi.visible:
				_mmi.visible = false
			return
		_mmi.visible = true
		_power = move_toward(_power, 1.0 if on else 0.0, delta * 6.0)
		var over := Vector2(_vel.x, _vel.z).length()
		_is_fast = on and over > (FastFlight.OUT if _is_fast else FastFlight.IN)
		_hot = move_toward(_hot, 1.0 if _is_fast else 0.0, delta * 4.0)
		_find_roots(delta)
		var at := gp                  # where the fire starts: the middle of what hangs lowest
		if _roots.ok:
			at = _roots.centre + Vector3.UP * 0.05   # (a little inside it)
			prev += at - gp
		var smoky := _smoky()
		var axis := (Vector3.DOWN - Vector3(_vel.x, 0.0, _vel.z) * lerpf(LEAN, MORE_LEAN, _hot)).normalized()
		var inv := global_transform.affine_inverse()
		var nf := _flames.size()
		var ne := _embers.size()
		if on:
			# (as many as are due, up to 4 a frame, so a slow frame doesn't leave gaps in the trail)
			var every := (SMOKE_LIFE if smoky else LIFE * _life_x()) / (nf * lerpf(1.0 / MORE, 1.0 / MORE_LIFE, _hot))
			_tf -= delta
			var k := 0
			while _tf <= 0.0 and k < 4:
				_shed(_flames[_nf], at.lerp(prev, clampf(-_tf / maxf(delta, 0.001), 0.0, 1.0)), axis, smoky)
				_flames[_nf][4] *= lerpf(1.0, MORE_LIFE, _hot)
				_flames[_nf][5] *= lerpf(1.0, MORE_BIG, _hot)
				_nf = (_nf + 1) % nf
				_tf += every
				k += 1
			_tf = maxf(_tf, 0.0)
			_te -= delta
			if _te <= 0.0:
				_te = EMBER_LIFE * _ember_x() / ne * _rng.randf_range(0.6, 1.4) * (2.0 if smoky else 1.0)
				var e: Array = _embers[_ne]
				_ne = (_ne + 1) % ne
				e[0] = 0.0
				e[1] = (_roots.spots[_rng.randi() % mini(_tongue_count(), _roots.spots.size())] if _roots.ok and _roots.hollow else at) + axis * _rng.randf_range(0.15, 0.7) + Vector3(_rng.randf_range(-0.12, 0.12), 0.0, _rng.randf_range(-0.12, 0.12))
				e[2] = Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-0.5, 0.4), _rng.randf_range(-1.0, 1.0)) * 1.3 + axis * 0.6
				e[3] = _rng.randf()
				e[4] = EMBER_LIFE * _ember_x() * _rng.randf_range(0.7, 1.3)
				e[5] = _rng.randf_range(0.035, 0.06)
				if look == "magma":
					e[2] *= 0.6   # (drips: they fall from it)
					e[5] *= 1.5
				elif look == "abyss_glow":
					e[2] *= 0.45  # (motes: they wander)
					e[5] *= 1.7
				elif look == "prismatic_flame":
					e[5] *= 2.0   # (glints of every colour: big enough to read their four points)
				elif MOTION.has(look):
					e[2] *= MOTION[look][6]
					e[5] *= MOTION[look][5]
		# the jet (its tip where it always was, however high it starts)
		var turned := Basis(Quaternion(Vector3.DOWN, axis))
		var hollow := _roots.ok and _roots.hollow
		var long := clampf(at.y - gp.y + JET_LEN * 0.88, 0.8, 1.35) * lerpf(1.0, MORE_JET.y, _hot)
		_mm.set_instance_transform(0, inv * Transform3D(turned * Basis.from_scale(Vector3(JET_WIDE * lerpf(1.0, 0.8, _spread) * _trim * lerpf(1.0, MORE_JET.x, _hot), long, JET_WIDE)), at) if _power > 0.01 and not hollow else NONE)
		_mm.set_instance_custom_data(0, Color(_power, 0.37, clampf(_roots.wide / JET_WIDE, 0.3, 1.0) if _roots.ok else 0.6, 1.0))
		# ...and the little flames that feed it, each rooted on the body itself, all leaning in to join it
		var nt := _tongue_count()
		var join := at + axis * long * 0.75
		var t_len := FEET_LEN if hollow else TONGUE_LEN
		var t_wide := clampf((FEET_AREA if hollow else TONGUE_AREA) * lerpf(1.0, 0.75 if hollow else 0.5, _spread) / (t_len * maxi(nt, 1)), minf(0.15, 0.9 / maxi(nt, 1)), 0.42 if hollow else 0.3) * _trim
		for i in _nt:
			var here := _roots.ok and i < nt and _power > 0.01
			if here:
				var from := _roots.spots[i] - axis * 0.05
				var way := ((join - from).normalized() + axis * (4.0 if hollow else 1.1)).normalized()
				var sway := 0.85 + 0.3 * fposmod(i * 0.618, 1.0)
				var tb := Basis(Quaternion(Vector3.DOWN, way)) * Basis.from_scale(Vector3(t_wide, t_len * sway, t_wide))
				_mm.set_instance_transform(1 + nf + ne + i, inv * Transform3D(tb, from))
			else:
				_mm.set_instance_transform(1 + nf + ne + i, NONE)
			_mm.set_instance_custom_data(1 + nf + ne + i, Color(_power, fposmod(0.13 + i * 0.618, 1.0), 0.6 if hollow else 0.35, 0.85))
		_alive = 0
		var ex := exp(-3.5 * delta)
		for i in nf:
			var f: Array = _flames[i]
			if f[0] >= 1.0:
				continue
			f[0] = minf(f[0] + delta / f[4], 1.0)
			if f[0] >= 1.0:
				_mm.set_instance_transform(i + 1, NONE)
				continue
			_alive += 1
			var age: float = f[0]
			var v: Vector3 = f[2] * ex
			v.y += (1.4 if f[6] > 0.5 else (1.2 if smoky else _rise())) * delta   # flames rise (smoke and hearts drift; lava drips)
			f[2] = v
			f[1] += v * delta
			var size: float
			if smoky:
				size = 0.46 * f[5] * (0.5 + 1.1 * age)
			elif f[6] > 0.5:
				size = (0.15 + 0.13 * sin(PI * minf(age * 1.3, 1.0))) * f[5]
			elif look == "magma":
				size = 0.24 * f[5] * (0.6 + 0.4 * smoothstep(0.0, 0.15, age)) * (1.1 - 0.4 * age)
			elif look == "abyss_glow":
				size = 0.36 * f[5] * (0.55 + 0.45 * smoothstep(0.0, 0.3, age)) * (1.05 - 0.3 * age)
			elif look == "coin_toss":
				size = 0.17 * f[5]
			elif look == "bubble_spray":
				size = 0.22 * f[5] * (0.45 + 0.55 * smoothstep(0.0, 0.3, age))
			elif look == "swamp_gas":
				size = 0.42 * f[5] * (0.5 + 1.1 * age)
			elif look == "griefer_flame" and f[3] < CURLS:
				size = 0.52 * f[5] * (0.55 + 0.45 * smoothstep(0.0, 0.25, age))
			else:
				size = 0.5 * f[5] * (0.6 + 0.4 * smoothstep(0.0, 0.2, age)) * (1.15 - 0.55 * age)
			_mm.set_instance_transform(i + 1, inv * Transform3D(Basis.from_scale(Vector3.ONE * size), f[1]))
			_mm.set_instance_custom_data(i + 1, Color(age, f[3], f[6], 0.0))
		var ee := exp(-2.0 * delta)
		for i in ne:
			var e: Array = _embers[i]
			if e[0] >= 1.0:
				continue
			e[0] = minf(e[0] + delta / e[4], 1.0)
			if e[0] >= 1.0:
				_mm.set_instance_transform(1 + nf + i, NONE)
				continue
			_alive += 1
			var v: Vector3 = e[2] * ee
			var fall: float = MOTION[look][3] if MOTION.has(look) else 0.0
			if look == "magma" or fall > 1.0:
				v.y -= (6.0 if look == "magma" else fall) * delta   # (lava drips, spray and poison fall)
			else:
				var wander := 0.8 if look == "abyss_glow" or fall > 0.0 else 2.0
				v.y += (-fall if fall > 0.0 else (0.35 if look == "abyss_glow" else 1.3)) * delta   # (snowflakes drift down)
				v.x += sin(e[0] * 9.0 + e[3] * 30.0) * wander * delta   # (they wander as they float up)
				v.z += cos(e[0] * 7.0 + e[3] * 20.0) * wander * delta
			e[2] = v
			e[1] += v * delta
			# (embers shrink as they die; a droplet of venom keeps its size and only fades)
			_mm.set_instance_transform(1 + nf + i, inv * Transform3D(Basis.from_scale(Vector3.ONE * (e[5] * (1.0 - (0.0 if look == "venom_flame" else 0.4) * e[0]))), e[1]))
			_mm.set_instance_custom_data(1 + nf + i, Color(e[0], e[3], 0.0, 0.5))

	# What it burns from now, and where on it (scripts/flame_roots.gd).
	func _find_roots(delta: float) -> void:
		if not body_of.is_valid():
			return
		var b: Array = body_of.call()
		_roots.follow(b[0] if is_instance_valid(b[0]) else null, b[1])
		_roots.update(delta, _nt, global_position - Vector3.UP * 0.1)
		# (spread out under a wide thing the same fire would show more of itself than in one heap: less of it there, so
		# a big disguise is no easier to see flying than it was)
		_spread = smoothstep(0.3, 1.3, _roots.wide) if _roots.ok else 0.0
		_trim = _roots.trim if _roots.ok else 1.0   # (a disguise shows no more fire than it did: flame_roots.gd _trim)
		if _roots.ok and str(b[1]) != "" and q >= 2:
			_trim *= 0.94   # (High sheds more flames, all in the open now)

	func _tongue_count() -> int:
		return clampi(_roots.many, 1, _nt)

	# How long a flame lasts, an ember lasts, and how fast flames rise, for this look.
	func _life_x() -> float:
		if MOTION.has(look):
			return MOTION[look][0]
		return 1.5 if look == "magma" else (1.7 if look == "abyss_glow" else (1.3 if look == "prismatic_flame" else 1.0))

	func _ember_x() -> float:
		if MOTION.has(look):
			return MOTION[look][1]
		return 0.8 if look == "magma" else (2.0 if look == "abyss_glow" else (1.5 if look == "prismatic_flame" else 1.0))

	func _rise() -> float:
		if MOTION.has(look):
			return MOTION[look][2]
		return -3.5 if look == "magma" else (0.9 if look == "abyss_glow" else (2.2 if look == "prismatic_flame" else 2.6))

	# A new flame from somewhere down the jet, thrown down (along it) and out a little.
	func _shed(f: Array, gp: Vector3, axis: Vector3, smoky: bool) -> void:
		var heart := hearts and _rng.randf() < HEART_SHARE
		f[0] = 0.0
		var from := gp + axis * _rng.randf_range(0.05, 0.45)
		if _roots.ok and (_rng.randf() < 0.5 or _roots.hollow):   # (half of them straight off the body)
			from = gp + _roots.spots[_rng.randi() % mini(_tongue_count(), _roots.spots.size())] - _roots.centre + axis * _rng.randf_range(0.0, 0.2)
		f[1] = from + Vector3(_rng.randf_range(-0.1, 0.1), 0.0, _rng.randf_range(-0.1, 0.1))
		f[2] = axis * _rng.randf_range(1.0, 2.2) + Vector3(_rng.randf_range(-0.45, 0.45), 0.0, _rng.randf_range(-0.45, 0.45))
		if heart:
			f[2] *= 0.5
		f[3] = _rng.randf()
		if look == "abyss_glow":
			f[2] *= 0.55
		elif look == "coin_toss":
			# (coins tossed up and out, to fall away)
			f[2] = axis * 0.3 + Vector3(_rng.randf_range(-1.8, 1.8), _rng.randf_range(1.4, 3.0), _rng.randf_range(-1.8, 1.8))
		elif MOTION.has(look):
			f[2] *= MOTION[look][4]
		if look == "griefer_flame" and f[3] < CURLS:
			# (a curling one steps out to a side, where its curl can be seen, and takes its time)
			var out := Vector3(_rng.randf_range(-1.0, 1.0), 0.0, _rng.randf_range(-1.0, 1.0)).normalized()
			f[1] += out * 0.14
			f[2] = out * 1.5 + axis * 0.5
		f[4] = HEART_LIFE if heart else (SMOKE_LIFE if smoky else LIFE * _life_x()) * _rng.randf_range(0.85, 1.15)
		# (smaller under a disguise that used to hide them, but not once it is leaving them behind it, where nothing did)
		var trail := smoothstep(1.5, 6.0, Vector2(_vel.x, _vel.z).length())
		f[5] = _rng.randf_range(0.85, 1.2) * lerpf(lerpf(0.95, 0.7, _spread) * _trim, 0.9, trail)
		f[6] = 1.0 if heart else 0.0


# Glowing sparks bursting out from a point, streaking, slowing and drifting a little up as they fade.
# (gravity: how hard they fall, metres/s²; negative floats them up)
static func burst(parent: Node, pos: Vector3, color: Color, amount: int, speed: float, lifetime: float, gravity := -0.6, size := 0.05) -> void:
	var n := clampi(_count(amount), 2, 96)
	n = (n + 3) / 4 * 4
	_spawn(parent, _quads("sparks", n), _mat("spark"), pos, lifetime, {
		"tint": Color(color.r, color.g, color.b, 1.0), "speed": speed, "life": lifetime, "grav": gravity, "size": size})


# Chips and splinters knocked off a surface: chunky little bits that fly out, tumble, fall and shrink away.
# (floor: where the ground is, metres below `pos`, if they should bounce on it; hot: glowing embers)
static func debris(parent: Node, pos: Vector3, normal: Vector3, color: Color, amount := 8, floor_drop := 100.0,
		hot := 0.0, speed := 4.0, size := 0.07, life := 0.9) -> void:
	var n := clampi(_count(amount), 2, 48)
	_spawn(parent, _chunks(n), _mat("debris"), pos + normal * 0.05, life, {
		"tint": color, "dir_n": normal if normal.length() > 0.01 else Vector3.UP, "speed": speed,
		"cone": 0.95, "life": life, "floor_y": -floor_drop, "size": size, "hot": hot})


# A ring of dust kicked up round a point on the ground (landings, stomps, props falling over).
static func dust(parent: Node, pos: Vector3, radius: float, amount := 14) -> void:
	var n := clampi(int(_count(amount) * 0.7), 8, 22)
	var mi := _spawn(parent, _ring_lumps(n), _mat("billow"), pos + Vector3.UP * 0.05, 1.0, {
		"tint": Color(0.66, 0.6, 0.5, 0.55), "spread": 0.55, "rise": 0.35, "glow": 0.0, "ember": 0.0})
	var r := maxf(radius, 0.35)
	mi.scale = Vector3(r, minf(r, 1.2), r)
	mi.rotation.y = hash01(pos) * TAU


# A soft billowing smoke puff (demon things: possessing, teleporting, minions), rising as it thins.
static func smoke(parent: Node, pos: Vector3, color: Color, size := 1.0, life := 1.4, delay := 0.0) -> void:
	var mi := _spawn(parent, _cluster("smoke", [5, 8, 11][_q()]), _mat("billow"), pos, life, {
		"tint": Color(color.r, color.g, color.b, 0.8), "spread": 0.55, "rise": 1.1, "glow": _glow_of(color) * 0.5,
		"ember": _ember_of(color) * 0.7}, delay)
	mi.scale = Vector3.ONE * 0.6 * size
	mi.rotation.y = hash01(pos + Vector3(5, 2, 1)) * TAU


# A ball of fire swelling up, rolling upwards and burning out into soot (heavenly: gold and white light).
static func fireball(parent: Node, pos: Vector3, size := 1.0, life := 0.9, heat := 0.45, holy := false, delay := 0.0) -> MeshInstance3D:
	var mi := _spawn(parent, _cluster("fire", [5, 7, 9][_q()]), _mat("fireball"), pos, life, {
		"tint": Color.WHITE, "spread": 0.4, "rise": 0.7, "glow": heat, "ember": 1.0 if holy else 0.0}, delay)
	mi.scale = Vector3.ONE * size
	mi.rotation.y = hash01(pos + Vector3(1, 9, 4)) * TAU
	return mi


# A hot flash: a bright four-point star that pops and fades.
static func flash(parent: Node, pos: Vector3, color: Color, size := 1.5, life := 0.2, power := 1.5) -> void:
	_spawn(parent, _quads("flash", 1, true), _mat("flash"), pos, life, {"tint": color, "size": size, "power": power})


# A shockwave ring rushing out: flat on the ground, or (facing) a ring facing the camera.
static func shockwave(parent: Node, pos: Vector3, color: Color, radius := 3.0, life := 0.4, facing := false, power := 1.5) -> void:
	_spawn(parent, _quads("ring", 1, true), _mat("ring"), pos, life, {
		"tint": color, "radius": radius, "face": 1.0 if facing else 0.0, "width": 0.08 if facing else 0.06, "power": power})


# A scorched patch on the ground, fading over `life` seconds (a Decal, so it follows any surface).
static func scorch(parent: Node, pos: Vector3, radius := 2.0, life := 2.5) -> void:
	var d := Decal.new()
	d.texture_albedo = _scorch_tex()
	d.size = Vector3(radius * 2.0, 1.2, radius * 2.0)
	d.upper_fade = 0.3
	d.lower_fade = 0.3
	d.normal_fade = 0.4
	d.cull_mask = 1
	parent.add_child(d)
	d.global_position = pos
	d.rotation.y = hash01(pos) * TAU
	var tw := d.create_tween()
	tw.tween_interval(life * 0.4)
	tw.tween_property(d, "modulate:a", 0.0, life * 0.6)
	tw.tween_callback(d.queue_free)


static func _scorch_tex() -> ImageTexture:
	if _cache.has("scorch"):
		return _cache["scorch"]
	var n := 96
	var rng := RandomNumberGenerator.new()
	rng.seed = 3131
	var lat := PackedFloat32Array()
	for i in 12 * 12:
		lat.append(rng.randf())
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var px := (x + 0.5) / n * 2.0 - 1.0
			var py := (y + 0.5) / n * 2.0 - 1.0
			var ang := atan2(py, px)
			var r := sqrt(px * px + py * py)
			var gx := (x / 8.0)
			var gy := (y / 8.0)
			var xi := int(gx)
			var yi := int(gy)
			var fx := gx - xi
			var fy := gy - yi
			var nz := lerpf(lerpf(lat[(yi % 12) * 12 + xi % 12], lat[(yi % 12) * 12 + (xi + 1) % 12], fx),
					lerpf(lat[((yi + 1) % 12) * 12 + xi % 12], lat[((yi + 1) % 12) * 12 + (xi + 1) % 12], fx), fy)
			var rays := 0.5 + 0.5 * sin(ang * 9.0 + nz * 4.0)
			var edge := 0.62 + 0.25 * nz + 0.12 * rays
			var a := (1.0 - smoothstep(edge * 0.55, edge, r)) * (0.6 + 0.4 * nz)
			var dark := lerpf(0.03, 0.1, nz)
			img.set_pixel(x, y, Color(dark * 1.1, dark * 0.7, dark * 0.65, clampf(a, 0.0, 0.92)))
	img.generate_mipmaps()
	_cache["scorch"] = ImageTexture.create_from_image(img)
	return _cache["scorch"]


# The faint trail between two props when a demon possesses from one to the next.
# Deliberately subtle: a ripple of tiny, dim violet stars twinkling from one to the other.
static func sparkle_trail(parent: Node, from: Vector3, to: Vector3) -> void:
	var n: int = [6, 10, 14][_q()]
	_spawn(parent, _quads("trail", n, true), _mat("star"), from + Vector3.UP * 0.5, 0.85, {
		"tint": Color(0.75, 0.5, 1.0), "span": to - from, "size": 0.16, "ripple": 0.45, "jitter": 0.1,
		"power": 0.55, "lift": 0.15})


# Slowly burn a node away (an abandoned possessed prop), then remove it: it disintegrates top-first in
# noisy patches behind a glowing edge (hellish orange unless told otherwise).
static func dissolve(node: Node3D, seconds: float, glow := Color(1.0, 0.42, 0.1)) -> void:
	var geos := []
	var others := []
	_fade_prepare(node, geos, others)
	var box := AABB()
	var first := true
	for g in geos:
		var b: AABB = (g as MeshInstance3D).global_transform * (g as MeshInstance3D).get_aabb()
		box = b if first else box.merge(b)
		first = false
	for g in geos:
		g.set_instance_shader_parameter("origin", box.position)
		g.set_instance_shader_parameter("height", maxf(box.size.y, 0.2))
		g.set_instance_shader_parameter("edge", glow)
	var tw := node.create_tween()
	tw.tween_method(func(v: float) -> void: _burn(v, geos, others), 0.0, 1.0, seconds)
	tw.tween_callback(node.queue_free)


static func _burn(v: float, geos: Array, others: Array) -> void:
	for g in geos:
		if is_instance_valid(g):
			g.set_instance_shader_parameter("burn", v)
	for o in others:
		if is_instance_valid(o):
			o.visible = v < 0.4


static func _fade_prepare(node: Node, geos: Array, others: Array) -> void:
	for child in node.get_children():
		if child is MeshInstance3D and child.mesh and child.material_override is BaseMaterial3D:
			# (Its own material stays, see-through, with its alpha down: the burning copy is its next pass.)
			var mi: MeshInstance3D = child
			var base: BaseMaterial3D = mi.material_override.duplicate()
			base.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			base.albedo_color.a = 0.0
			base.next_pass = _dissolve_mat(mi.material_override)
			mi.material_override = base
			mi.material_overlay = null
			geos.append(mi)
		elif child is MeshInstance3D and child.mesh:
			var mi: MeshInstance3D = child
			for si in mi.mesh.get_surface_count():
				mi.set_surface_override_material(si, _dissolve_mat(mi.get_active_material(si)))
			mi.material_override = null
			mi.material_overlay = null
			geos.append(mi)
		elif child is GeometryInstance3D:
			others.append(child)
		_fade_prepare(child, geos, others)


static func _dissolve_mat(src: Material) -> ShaderMaterial:
	var key = src if src else "dissolve_none"
	if _cache.has(key):
		return _cache[key]
	if not _cache.has("dissolve_shader"):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(DISSOLVE_SHADER.replace("NOISE", NOISE))
		_cache["dissolve_shader"] = sh
	var m := ShaderMaterial.new()
	m.shader = _cache["dissolve_shader"]
	var tex: Texture2D = null
	var tint := Color(0.7, 0.7, 0.7)
	if src is BaseMaterial3D:
		var b: BaseMaterial3D = src
		tex = b.albedo_texture
		tint = b.albedo_color
		m.set_shader_parameter("use_vc", b.vertex_color_use_as_albedo)
		m.set_shader_parameter("scissor", b.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED)
		m.set_shader_parameter("rough", b.roughness)
	elif src is ShaderMaterial:
		var t = (src as ShaderMaterial).get_shader_parameter("tex")
		if t is Texture2D:
			tex = t
			tint = Color.WHITE
		var c = (src as ShaderMaterial).get_shader_parameter("tint")
		if c is Color:
			tint = c
		if src.has_meta("vc"):   # (its color is the mesh's own, like a crate's wood: board_grain.gd; without this it burned gray)
			tint = Color.WHITE
			m.set_shader_parameter("use_vc", true)
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("use_tex", tex != null)
	if tex:
		m.set_shader_parameter("tex", tex)
	if src == null or src.resource_path != "":   # (one made in code may be that prop's alone: kept, it would stay for good)
		_cache[key] = m
	return m


# An angel's melee swing: a quick golden crescent slashing round in front of them.
static func swing(parent: Node, pos: Vector3, forward: Vector3) -> void:
	var f := Vector3(forward.x, 0.0, forward.z)
	if f.length() < 0.01:
		f = Vector3.FORWARD
	var mi := _spawn(parent, _arc_mesh(), _mat("swing"), pos, 0.22, {"tint": Color(1.0, 0.85, 0.45)})
	mi.basis = Basis.looking_at(f.normalized(), Vector3.UP) * Basis(Vector3.FORWARD, -0.3)
	mi.position.y += forward.y * 0.5


static func _arc_mesh() -> ArrayMesh:
	if _cache.has("arc"):
		return _cache["arc"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 20
	var a0 := -1.25
	var a1 := 1.25
	for i in seg:
		var u0 := float(i) / seg
		var u1 := float(i + 1) / seg
		var p := []
		for u in [u0, u1]:
			var a: float = lerpf(a1, a0, u)     # sweeps from the right to the left
			var d := Vector3(sin(a), 0.0, -cos(a))
			p.append([d * 0.6 + Vector3(0, 0.05, 0), d * 1.35, u])
		for v in [[p[0][0], 0.0, p[0][2]], [p[1][0], 0.0, p[1][2]], [p[1][1], 1.0, p[1][2]],
				[p[0][0], 0.0, p[0][2]], [p[1][1], 1.0, p[1][2]], [p[0][1], 1.0, p[0][2]]]:
			st.set_uv(Vector2(v[2], v[1]))
			st.add_vertex(v[0])
	var m := st.commit()
	_cache["arc"] = m
	return m
