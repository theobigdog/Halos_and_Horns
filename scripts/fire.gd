# A demon's Hellfire: a fireball flies from the demon to where it aimed, then a
# patch of fire burns there for a few seconds. Angels standing in it are slowed
# and their blessing stamina burns away (main.gd checks `is_lit()` and `radius`).
# Every computer shows the same fire; positions come from the host.
#
# The look: in flight, a flaming comet (a hot core, a licking flame shell and a short
# tail of shrinking blobs along the arc). Where it lands, a roiling ball of hellfire
# the size of the burn area (Skills.FIRE_RADIUS), centred just above the surface and
# set along the surface normal so it sinks into slopes and walls the same way; it
# swells up on ignition, tongues of flame lick off the top, embers rise, a scorched
# ring with a glowing rim is projected onto the ground (a Decal, so it follows any
# surface), and it all dies down over the last second. Where the ground is not flat and open, the ball, its glow, the tongues
# and the embers follow it (fire_lay.gd): over a kink, down a stair, up to an edge or a wall and no further, and no higher
# than the floor above.
# Everything moves in shaders (TIME), no particles; meshes, materials and textures
# are made once and shared by every fire (per-fire differences are instance uniforms).
extends Node3D

const Skills = preload("res://scripts/skills.gd")
const Sfx = preload("res://scripts/sfx.gd")
const Effects = preload("res://scripts/effects.gd")
const Lay = preload("res://scripts/fire_lay.gd")


var from := Vector3.ZERO
var vel := Vector3.ZERO           # thrown from `from` with this velocity...
var to := Vector3.ZERO            # ...and lights here after `flight_time` seconds
var flight_time := 0.3
var _travel := 0.0
var _travel_time := 0.3
var radius := Skills.FIRE_RADIUS   # (Custom rules: pool size, and splash pools their own size)
var life_time := Skills.FIRE_LIFETIME
var _life := Skills.FIRE_LIFETIME
var _age := 0.0                   # seconds since it lit
var _seed := 0.0
var _ball: Node3D                 # the comet while it flies
var _trail: Array[MeshInstance3D] = []
var _dome: MeshInstance3D         # the ball of fire once lit
var _core: MeshInstance3D
var _body: MeshInstance3D         # ...and, where the ground is not flat and open, both of them and the flash in one (BODY_SHADER)
var _tongues: MeshInstance3D
var _embers: MeshInstance3D
var _flash: MeshInstance3D
var _scorch: Decal
var _mark: MeshInstance3D         # ...or, where the ground is not one open plane, a box it is drawn through
var lay: RefCounted               # what it lies on (fire_lay.gd), once lit
var _to_lay := false
var _mats := {}                   # its own materials, that know what it lies on
var _mats_made := false
var _up := Vector3.UP             # the surface normal where it landed
var _light: OmniLight3D
var _voice: AudioStreamPlayer3D
var _lit := false

const FireSounds = preload("res://scripts/fire_sounds.gd")
const SoftFlashes = preload("res://scripts/soft_flashes.gd")   # (the switch "Softer flashes")
var _burn_voice: AudioStreamPlayer3D
const BURN_DB := -16.0      # (Sara, Nov 25: too loud; was 0, then -5, then -10; Ted, Nov 26: "needs to drop more")
const WHOOSH_DB := -15.0    # (the throw and the landing FWOOMP; was -9)

const SQUASH := 0.85              # the ball of fire is a little lower than it is wide
const SINK := 0.12                # its centre sits this far (x radius) above the surface
const LAY_OUT := 1.3              # the ground is looked at this far out (x radius: the ball bulges past it)
const LAY_CELLS := 12
const BALL_OUT := 1.17            # how far out the ball goes itself (x radius)
const FLAMES_UP := 2.3            # how high the tongues go (x radius): any floor lower than that over it cuts them off
const TRAIL_STEP := 0.014         # seconds between the comet's tail blobs

const FEEL_FROM := 0.3            # seconds before it comes down its ground is felt out

static var _cache := {}
static var _felt_in := -1         # the last frame in which one of them felt out its ground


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
float fbm(vec3 p) {
	return vnoise(p) * 0.55 + vnoise(p * 2.03 + vec3(7.1, 1.3, 4.7)) * 0.3 + vnoise(p * 4.11 + vec3(3.3, 8.1, 2.2)) * 0.15;
}
// heat 0..1 -> smoke, violet-crimson, blood red, orange, yellow-white (HDR, so it blooms)
vec3 fire_ramp(float k) {
	vec3 c = mix(vec3(0.07, 0.015, 0.06), vec3(0.42, 0.02, 0.14), smoothstep(0.0, 0.28, k));
	c = mix(c, vec3(1.5, 0.14, 0.03), smoothstep(0.25, 0.48, k));
	c = mix(c, vec3(2.4, 0.62, 0.06), smoothstep(0.48, 0.74, k));
	c = mix(c, vec3(2.9, 1.8, 0.45), smoothstep(0.8, 1.05, k));
	return c;
}
"""

# What it lies on (fire_lay.gd): `lay` how high the ground is from the fire's middle (red) and the room above it (green), `lay_out` how far
# the ground goes to every side. The fire is drawn in to the ground it has and flattened under what is above it. `laid` 0: flat open
# ground, or still in the air, and none of this is looked at.
const LAID := """
uniform float laid = 0.0;
uniform sampler2D lay : filter_linear, repeat_disable;
uniform sampler2D lay_out : filter_linear, repeat_enable;
uniform vec3 lay_at;
uniform float lay_reach = 1.0;
uniform float lay_ball = 1.0;
uniform float lay_n = 2.0;
uniform float lay_sides = 24.0;
// How high something stands with so much room over it. (The ball's underside comes up to the ground: past an edge it would hang down in sight.)
float lay_under(float y, float room) {
	if (y <= 0.0) { return y * 0.08; }
	float q = y / max(room - 0.1, 0.1);
	q *= q;
	return y / sqrt(sqrt(1.0 + q * q));
}
// how high the ground is, so far from the middle, and the room above it
vec2 lay_ground(vec2 d) {
	vec2 u = clamp(d / lay_reach * 0.5 + 0.5, 0.0, 1.0);
	return textureLod(lay, (u * (lay_n - 1.0) + 0.5) / lay_n, 0.0).rg;
}
// Where a spot of the fire goes (x, y, z on the map); w: the room above the ground there.
vec4 lay_on(vec3 w) {
	vec2 d = w.xz - lay_at.xz + vec2(1e-5, 0.0);
	float out_to = textureLod(lay_out, vec2(atan(d.y, d.x) / 6.2831853 + 0.5 / lay_sides, 0.5), 0.0).r;
	d *= min(1.0, max(out_to, 0.2) / lay_ball);
	vec2 g = lay_ground(d);
	return vec4(lay_at.x + d.x, lay_at.y + g.r + lay_under(w.y - lay_at.y, g.g), lay_at.z + d.y, g.g);
}
// how much of a flame is left there: none behind a wall that ends the fire
float lay_in(vec2 d) {
	float out_to = textureLod(lay_out, vec2(atan(d.y, d.x) / 6.2831853 + 0.5 / lay_sides, 0.5), 0.0).r;
	return 1.0 - smoothstep(-0.12, 0.1, length(d) - out_to);
}
"""

# The roiling ball: a sphere pushed about by rising noise, its top stretched up into licks;
# hot where you look straight into it, dark crimson smoke at the rim, torn by noise up top.
const DOME_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled;
instance uniform float seed = 0.0;
instance uniform float fade = 0.0;     // 0 burning .. 1 gone
instance uniform float heat = 1.0;     // brightness (the ignition flash goes above 1)
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
varying vec3 obj;
NOISE
void vertex() {
	vec3 n = normalize(VERTEX);
	float t = TIME + seed * 13.0;
	float d = fbm(n * 2.6 + vec3(seed * 5.0, -t * 1.6, seed * 3.0));
	float up = max(n.y, 0.0);
	VERTEX += n * (d - 0.45) * 0.36;
	VERTEX.y += up * up * up * (d - 0.2) * 0.9 * (1.0 - fade);
	obj = VERTEX;
}
void fragment() {
	float fres = abs(dot(NORMAL, VIEW));
	float t = TIME + seed * 13.0;
	float f = fbm(obj * 2.4 + vec3(seed * 3.1, -t * 2.1, seed * 1.7));
	float f2 = vnoise(obj * 6.5 + vec3(seed, -t * 4.0, 0.0));
	float h = max(obj.y, 0.0);
	float k = pow(fres, 1.3) * 0.92 - h * 0.5 + (f - 0.5) * 1.15 + (f2 - 0.5) * 0.4 + 0.06 - fade * 0.7;
	// fade out softly where it meets the ground or a wall, instead of a hard cut
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
	float soft = clamp((VERTEX.z - v.z / v.w) / 0.4, 0.0, 1.0);
	ALBEDO = fire_ramp(k) * heat;
	ALPHA = clamp(smoothstep(0.02, 0.3, k) * (0.75 + 0.25 * smoothstep(0.3, 0.6, k)), 0.0, 1.0)
			* soft * (FRONT_FACING ? 1.0 : 0.4);
}
"""

# A hot glow inside the ball (added on top, so it lights up the middle).
const CORE_SHADER := """
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, blend_add, fog_disabled;
instance uniform float seed = 0.0;
instance uniform float power = 1.0;
varying vec3 obj;
NOISE
void vertex() {
	obj = VERTEX;
}
void fragment() {
	float fres = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float f = fbm(obj * 3.0 + vec3(seed, -(TIME + seed * 9.0) * 2.5, 0.0));
	vec3 c = mix(vec3(1.1, 0.12, 0.05), vec3(1.3, 0.55, 0.12), clamp(power * 0.5, 0.0, 1.0));
	ALBEDO = c * pow(fres, 2.0) * (0.5 + f) * power;
}
"""

# The ball and its glow on ground that is not flat and open. A shell cannot be bent over a stair, an edge or under a ceiling without its own
# faces showing (sheets with straight sides), so there is none: a box round the whole of it, and for every pixel how much of the ball lies on
# the line of sight takes the place of how squarely one looks into it. That can be reckoned, without going along the line bit by bit (that cost
# three times as much): the ball stands on the plane that comes nearest to the ground there, and a slanted ball is a ball again seen slanted.
# Where walls, edges or something overhead end it, a few spots along the line tell how much of it is left, each stretch between two of them
# taken as a slope, so that no spot shows.
const BODY_SHADER := """
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, depth_test_disabled, blend_premul_alpha, fog_disabled, shadows_disabled;
instance uniform float seed = 0.0;
instance uniform float fade = 0.0;
instance uniform float heat = 1.0;
instance uniform float power = 1.0;
instance uniform vec3 ball = vec3(1.0, 0.85, 0.0);   // how wide and how high it is now (m), and how far its middle is off the ground
instance uniform vec2 flash = vec2(1.0, 0.0);        // the flash as it lights: how far (m), how bright
uniform int spots = 8;
uniform vec3 lean = vec3(0.0);     // how the ground rises along x and z, and how high its plane is under the middle
uniform float under = 0.1;         // so far below that plane the real ground goes
uniform float ends = 0.0;          // 1: walls or edges end it somewhere
uniform float roofs = 0.0;         // 1: something hangs in it
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
varying vec3 there;
NOISE
LAID
const float SOFT = 0.35;
// how much room is left at a spot: to the wall or the edge, and to what is overhead (none, or less than none: no fire)
float left_at(vec3 p) {
	vec2 d = p.xz - lay_at.xz + vec2(1e-5, 0.0);
	float s = SOFT;
	if (ends > 0.5) {
		s = textureLod(lay_out, vec2(atan(d.y, d.x) / 6.2831853 + 0.5 / lay_sides, 0.5), 0.0).r - length(d) + SOFT * 0.4;
	}
	if (roofs > 0.5) {
		vec2 g = lay_ground(d);
		s = min(s, g.r + g.g - (p.y - lay_at.y));
	}
	return s;
}
float upto(float s) {
	return s <= 0.0 ? 0.0 : s < SOFT ? s * s / (2.0 * SOFT) : s - SOFT * 0.5;
}
float between(float a, float b) {
	return abs(b - a) < 0.002 ? clamp((a + b) * 0.5 / SOFT, 0.0, 1.0) : (upto(b) - upto(a)) / (b - a);
}
void vertex() {
	there = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 way = normalize(there - eye);
	// the line of sight as the ball has it: from its middle, upright, and round
	vec3 size = vec3(ball.x, ball.y, ball.x);
	vec3 e = eye - lay_at;
	e.y -= lean.z + dot(lean.xy, e.xz) + ball.z;
	vec3 w = way;
	w.y -= dot(lean.xy, way.xz);
	vec3 eb = e / flash.x;
	vec3 wb = w / flash.x;
	e /= size;
	w /= size;
	float ww = dot(w, w);
	float mid = -dot(e, w) / ww;
	vec3 n = e + w * mid;
	float m2 = dot(n, n);
	n = normalize(n + vec3(1e-4));
	float up = max(n.y, 0.0);
	up *= up * up;
	float most = 1.34 + 0.8 * up;
	float mid_b = -dot(eb, wb) / dot(wb, wb);
	vec3 nb = eb + wb * mid_b;
	float mb = flash.y > 0.0 ? dot(nb, nb) : 9.0;
	if (m2 > most * most && mb > 1.0) {
		discard;
	}
	// its outline is pushed about by rising noise, and drawn up into licks
	float t = TIME + seed * 13.0;
	float d = fbm(n * 2.6 + vec3(seed * 5.0, -t * 1.6, seed * 3.0));
	float edge = 1.0 + (d - 0.45) * 0.36 + up * (d - 0.2) * 0.9 * (1.0 - fade);
	float rim = 1.12 * edge;
	float b2 = max(1.0 - m2 / (rim * rim), 0.0);
	if (b2 <= 0.0 && mb > 1.0) {
		discard;
	}
	// where it goes in and where it comes out, no lower than the ground
	float half_way = b2 > 0.0 ? sqrt((rim * rim - m2) / ww) : 0.0;
	if (mb < 1.0) {
		half_way = max(half_way, sqrt((1.0 - mb) / dot(wb, wb)));
	}
	float t0 = mid - half_way;
	float t1 = mid + half_way;
	float whole = max(t1 - t0, 0.001);
	float floor_y = -(ball.z + under) / ball.y;
	float cross_t = (floor_y - e.y) / (abs(w.y) > 1e-5 ? w.y : w.y < 0.0 ? -1e-5 : 1e-5);
	if (w.y < 0.0) {
		t1 = min(t1, cross_t);
	} else {
		t0 = max(t0, cross_t);
	}
	t0 = max(t0, 0.0);
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, textureLod(depth_tex, SCREEN_UV, 0.0).r, 1.0);
	float solid = length(v.xyz / v.w);
	if (t1 <= t0 || solid <= t0) {
		discard;
	}
	float much = t1 - t0;      // all of it on the line
	float seen = min(t1, solid) - t0;      // ...and before anything solid
	if (ends + roofs > 0.5) {
		much = 0.0;
		seen = 0.0;
		float bit = (t1 - t0) / float(spots - 1);
		float at = t0;
		float s0 = left_at(eye + way * t0);
		for (int i = 1; i < spots; i++) {
			float s1 = left_at(eye + way * (at + bit));
			much += between(s0, s1) * bit;
			float part = clamp((solid - at) / bit, 0.0, 1.0);
			seen += part > 0.0 ? between(s0, mix(s0, s1, part)) * bit * part : 0.0;
			at += bit;
			s0 = s1;
		}
		if (seen < 0.0001) {
			discard;
		}
	}
	float share = much / whole;
	float long = 1.0 / (sqrt(ww) * ball.x);      // (a stretch of the round ball, as much of its width)
	float m = sqrt(m2);
	float thick = 1.87 * edge * pow(b2, 0.72 + 0.9 * smoothstep(0.6, 1.1, m / edge)) * long * share;
	float hot = 0.82 * pow(max(1.0 - m2 / 0.5184, 0.0), 2.3) * long * share;
	// (its depth goes by the smooth lie of the ground, not by what is right behind it: every step of a stair would show in it as a straight
	// band. What stands before all of it hides it, what stands in it hides it over a few centimeters.)
	float deep = 1.0 - exp(-thick * 3.0);
	float shown = smoothstep(0.0, 0.14, seen / ball.x);
	vec3 at_n = e + w * max(mid, t0);
	float f = fbm(at_n * 2.4 + vec3(seed * 3.1, -t * 2.1, seed * 1.7));
	float f2 = vnoise(at_n * 6.5 + vec3(seed, -t * 4.0, 0.0));
	float high_up = max(e.y + w.y * clamp(mid, t0, t1), 0.0);
	float k = pow(max(1.0 - exp(-thick * 1.7), 0.0), 1.3) * 0.95 - high_up * 0.5 + (f - 0.5) * 1.15 + (f2 - 0.5) * 0.4 + 0.06 - fade * 0.7;
	ALPHA = clamp(smoothstep(0.02, 0.3, k) * (0.75 + 0.25 * smoothstep(0.3, 0.6, k)), 0.0, 1.0) * smoothstep(0.0, 0.45, deep) * shown;
	float glow = 1.0 - exp(-hot);
	vec3 c = mix(vec3(1.1, 0.12, 0.05), vec3(1.3, 0.55, 0.12), clamp(power * 0.5, 0.0, 1.0)) * glow * glow * power;
	if (mb < 1.0) {
		float blaze = 1.0 - exp(-1.4 * pow(max(1.0 - mb, 0.0), 1.3) * flash.x / ball.x * share * 1.6);
		c += mix(vec3(1.1, 0.12, 0.05), vec3(1.3, 0.55, 0.12), clamp(flash.y * 0.5, 0.0, 1.0)) * blaze * blaze * flash.y;
	}
	ALBEDO = fire_ramp(k) * heat * ALPHA + c * (0.5 + f) * shown;
	LIGHT_VERTEX = vec3(0.0, 0.0, 1e4);   // (out of reach of every decal: they drew the scorch on the box's own floor, over the flames)
}
"""

# Tongues of flame licking up off the ball: quads stood on its upper surface, turned to face
# the camera around the vertical, each growing, swaying and shrinking on its own cycle.
const TONGUE_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled;
instance uniform float seed = 0.0;
instance uniform float fade = 0.0;
varying vec2 uvv;
varying float sd;
varying float ph;
varying vec2 from_mid;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
NOISE
LAID
void vertex() {
	float s = COLOR.r;
	float ang = COLOR.g * 6.2831853;
	float el = COLOR.b * 1.5707963;
	float p = fract(TIME * (0.7 + s * 0.6) + s * 7.31 + seed);
	vec3 dir = vec3(cos(ang) * cos(el), sin(el), sin(ang) * cos(el));
	vec3 right = transpose(mat3(MODEL_MATRIX)) * INV_VIEW_MATRIX[0].xyz;
	right.y = 0.0;
	right = normalize(right + vec3(1e-4, 0.0, 0.0));
	float grow = sin(3.14159 * p);
	float hgt = (0.75 + s * 0.7) * grow * (1.0 - fade * 0.85);
	float wid = (0.5 + s * 0.3) * (0.6 + 0.4 * grow);
	float y = UV.y;
	float sway = sin(TIME * 6.0 + s * 40.0 + y * 3.0) * 0.1 * y;
	VERTEX = dir * 0.6 + right * ((UV.x - 0.5) * wid + sway) + vec3(0.0, y * hgt + p * 0.3, 0.0);
	uvv = UV;
	sd = s;
	ph = p;
	if (laid > 0.5) {
		// (its foot where the ball is there, the flame straight up from it and no higher than there is room)
		vec3 foot = (MODEL_MATRIX * vec4(dir * 0.6, 1.0)).xyz;
		vec4 put = lay_on(foot);
		float up = length(MODEL_MATRIX[1].xyz);
		float at = foot.y - lay_at.y;
		float high = (VERTEX.y - dir.y * 0.6) * up;
		vec3 off = vec3(VERTEX.x - dir.x * 0.6, 0.0, VERTEX.z - dir.z * 0.6);
		VERTEX = (inverse(MODEL_MATRIX) * vec4(put.xyz, 1.0)).xyz + off;
		VERTEX.y += (lay_under(at + high, put.w) - lay_under(at, put.w)) / up;
		from_mid = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz - lay_at.xz;
	}
}
void fragment() {
	float y = uvv.y;
	float prof = pow(max(1.0 - y, 0.0), 1.1) * (0.55 + 0.45 * smoothstep(0.0, 0.3, y));
	float f = vnoise(vec3(uvv.x * 4.0, y * 3.0 - TIME * 4.5, sd * 17.0));
	float f2 = vnoise(vec3(uvv.x * 9.0, y * 7.0 - TIME * 7.0, sd * 5.0));
	float d = abs(uvv.x - 0.5 + (f - 0.5) * 0.25 * y) * 2.0 / max(prof, 0.001);
	float k = (1.0 - d) + (f2 - 0.5) * 0.45 - y * 0.15 - fade * 0.5;
	ALBEDO = fire_ramp(0.35 + k * 0.55 - y * 0.15 - ph * 0.15);
	ALPHA = smoothstep(0.0, 0.45, k) * (1.0 - smoothstep(0.55, 1.0, ph) * 0.6) * smoothstep(0.0, 0.3, y);
	if (laid > 0.5) {   // (no straight cut where it stands into a wall)
		vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, textureLod(depth_tex, SCREEN_UV, 0.0).r, 1.0);
		ALPHA *= clamp((VERTEX.z - v.z / v.w) / 0.2, 0.0, 1.0) * lay_in(from_mid);
	}
}
"""

# Embers drifting up out of the fire: tiny camera-facing dots.
const EMBER_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, skip_vertex_transform, fog_disabled;
instance uniform float seed = 0.0;
instance uniform float fade = 0.0;
varying vec2 uvv;
varying float ph;
LAID
void vertex() {
	float s = COLOR.r;
	float ang = COLOR.g * 6.2831853;
	float p = fract(TIME * (0.3 + s * 0.35) + s * 5.17 + seed);
	float r = 0.15 + COLOR.b * 0.75;
	vec3 c = vec3(cos(ang) * r, 0.3 + p * 2.6, sin(ang) * r);
	c.x += sin(TIME * 2.1 + s * 31.0) * 0.25 * p;
	c.z += cos(TIME * 1.7 + s * 23.0) * 0.25 * p;
	float sz = 0.07 * (1.0 - p * 0.7) * (1.0 - fade);
	if (laid > 0.5) {
		c = (inverse(MODEL_MATRIX) * vec4(lay_on((MODEL_MATRIX * vec4(c, 1.0)).xyz).xyz, 1.0)).xyz;
	}
	vec4 v = MODELVIEW_MATRIX * vec4(c, 1.0);
	VERTEX = v.xyz + vec3((UV - 0.5) * sz, 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
	uvv = UV;
	ph = p;
}
void fragment() {
	float d = length(uvv - 0.5) * 2.0;
	float twinkle = 0.6 + 0.4 * sin(TIME * 17.0 + ph * 50.0);
	ALBEDO = mix(vec3(3.0, 1.6, 0.4), vec3(1.6, 0.1, 0.05), ph) * max(1.0 - d, 0.0) * twinkle * (1.0 - ph);
}
"""


# The scorch on ground that is not one open plane: the decal's own pictures, drawn onto what is seen there (fire_lay.gd ONTO). (The decal itself
# would go on behind a wall, and run up the front of a step.) Soot only takes light away, the glow is added.
const MARK_SHADER := """
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, depth_test_disabled, blend_premul_alpha, fog_disabled, shadows_disabled;
uniform sampler2D soot : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D glow : source_color, filter_linear_mipmap, repeat_disable;
uniform float across = 1.0;      // of the ground felt out, how much the picture covers
instance uniform float power = 1.0;
instance uniform float fade = 0.0;
ONTO
void fragment() {
	vec3 p = lay_seen(SCREEN_UV, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	vec2 d = p.xz - lay_at.xz;
	float y = p.y - lay_at.y;
	vec2 u = d / lay_reach / across * 0.5 + 0.5;
	vec4 c = lay_cell(d);
	if (max(abs(u.x - 0.5), abs(u.y - 0.5)) > 0.5 || y > c.y + 0.09 || y < c.x - 0.06) {
		discard;
	}
	float shown = 1.0 - fade;
	if (lay_steps > 0.5 || abs(y - c.x) > 0.02) {
		shown *= smoothstep(0.4, 0.75, lay_faces(p, SCREEN_UV, 1.0 / VIEWPORT_SIZE, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX).y);
	}
	float r = length(d);
	if (r > lay_least - 0.12) {
		shown *= 1.0 - smoothstep(0.0, 0.14, r - lay_way(d));
	}
	ALBEDO = textureLod(glow, u, 0.0).rgb * power * shown;
	ALPHA = textureLod(soot, u, 0.0).a * shown * 0.92;
	LIGHT_VERTEX = vec3(0.0, 0.0, 1e4);
}
"""


static func _shader(key: String, code: String) -> ShaderMaterial:
	if not _cache.has(key):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(code.replace("NOISE", NOISE).replace("LAID", LAID).replace("ONTO", Lay.ONTO))
		var m := ShaderMaterial.new()
		m.shader = sh
		m.render_priority = {"mark": -1, "tongue": 1, "ember": 2}.get(key, 0)
		_cache[key] = m
	return _cache[key]


static func mark_material() -> ShaderMaterial:
	var m := _shader("mark", MARK_SHADER)
	if m.get_shader_parameter("soot") == null:
		var tex := _scorch_textures()
		m.set_shader_parameter("soot", tex[0])
		m.set_shader_parameter("glow", tex[1])
		m.set_shader_parameter("across", 128.0 / 124.0 / LAY_OUT)
	return m


# This fire's own copy of one of the materials, told what it lies on.
func _on_ground(m: ShaderMaterial, tex: Texture2D, sides: Texture2D) -> ShaderMaterial:
	var out: ShaderMaterial = m.duplicate()
	out.render_priority = m.render_priority
	for e: Array in [["laid", 1.0], ["lay", tex], ["lay_at", lay.at], ["lay_reach", lay.reach],
			["lay_n", lay.texels()], ["lay_out", sides], ["lay_sides", float(Lay.ALL_SIDES)], ["lay_ball", radius * BALL_OUT]]:
		out.set_shader_parameter(e[0], e[1])
	return out


# What is under the spot it comes down on is felt out while it flies, and one fire a frame: the splashes of a Hellfire come down all at once.
func _feel_out(now := false) -> void:
	# (the title draws its fires small, on a stage of its own: radius under half a meter)
	if radius < 0.5 or not global_basis.get_scale().is_equal_approx(Vector3.ONE):
		return
	if not now and _felt_in == Engine.get_process_frames():
		return
	if lay == null:
		_felt_in = Engine.get_process_frames()
		lay = Lay.of(get_world_3d(), to, radius * LAY_OUT, -0.5, 1.5, radius * FLAMES_UP, LAY_CELLS)
	elif not _mats_made:
		_felt_in = Engine.get_process_frames()
		_make_mats()


# Its own copies of the materials, told what it lies on.
func _make_mats() -> void:
	_mats_made = true
	if not lay.bumpy():
		return
	var tex: ImageTexture = lay.texture()
	var sides: ImageTexture = lay.sides()
	for key: String in ["body", "tongue", "ember"]:
		_mats[key] = _on_ground(_shader(key, {"body": BODY_SHADER, "tongue": TONGUE_SHADER, "ember": EMBER_SHADER}[key]), tex, sides)
	var ground: Array = lay.near_plane()
	_mats["body"].set_shader_parameter("spots", [6, 8, 10][clampi(Effects.quality, 0, 2)])
	_mats["body"].set_shader_parameter("lean", ground[0])
	_mats["body"].set_shader_parameter("under", ground[1])
	_mats["body"].set_shader_parameter("ends", 1.0 if lay.least_way() < radius * BALL_OUT * 1.2 else 0.0)
	_mats["body"].set_shader_parameter("roofs", 1.0 if lay.roof() < lay.tall else 0.0)
	if not lay.plane:
		_mats["mark"] = lay.lay_down(mark_material())


# Everything of it laid on that ground.
func _lay_down() -> void:
	_to_lay = false
	if not _mats_made:
		_make_mats()
	_tongues.material_override = _mats["tongue"]
	if _embers:
		_embers.material_override = _mats["ember"]
	_body = _mesh(_box(), _mats["body"])
	var high: Vector2 = lay.heights()
	var out := radius * BALL_OUT * 1.2
	_body.scale = Vector3(out * 2.0, high.y - high.x + radius * 1.9 + 0.1, out * 2.0)
	_body.position.y = high.x - 0.1 + _body.scale.y * 0.5
	add_child(_body)
	for mi: MeshInstance3D in [_dome, _core, _flash]:
		mi.visible = false
	for mi: MeshInstance3D in [_tongues, _embers]:
		if mi != null:
			mi.extra_cull_margin = 1.5
	if _mats.has("mark"):
		_mark = _mesh(_box(), _mats["mark"])
		_mark.scale = Vector3(radius * 2.1, high.y - high.x + 0.3, radius * 2.1)
		_mark.position.y = (high.x + high.y) * 0.5
		add_child(_mark)


# Do feet there burn? (main.gd, on top of how far and how high it reaches: not behind a wall, nor on the floor above.)
func burns(feet: Vector3) -> bool:
	return lay == null or lay.burns(feet)


static func _box() -> BoxMesh:
	if not _cache.has("box"):
		_cache["box"] = BoxMesh.new()
	return _cache["box"]


static func _sphere(segments: int) -> SphereMesh:
	var key := "sphere%d" % segments
	if not _cache.has(key):
		var s := SphereMesh.new()
		s.radius = 1.0
		s.height = 2.0
		s.radial_segments = segments
		s.rings = segments / 2
		_cache[key] = s
	return _cache[key]


# n quads whose positions the shader works out; each quad's random numbers go in its colour.
static func _quads(key: String, n: int, rng_seed: int, aabb: AABB) -> ArrayMesh:
	if not _cache.has(key):
		var rng := RandomNumberGenerator.new()
		rng.seed = rng_seed
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in n:
			var c := Color(rng.randf(), (i + rng.randf() * 0.6) / n, rng.randf_range(0.2, 0.9), 1.0)
			var corners := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]
			for uv in corners:
				st.set_color(c)
				st.set_uv(uv)
				st.add_vertex(Vector3(uv.x - 0.5, uv.y, 0.0))
		var m := st.commit()
		m.custom_aabb = aabb
		_cache[key] = m
	return _cache[key]


# Smooth value noise for the scorch texture (a fixed-seed lattice, bilinear).
static func _lattice(size: int, rng_seed: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var a := PackedFloat32Array()
	a.resize(size * size)
	for i in a.size():
		a[i] = rng.randf()
	return a


static func _sample(lat: PackedFloat32Array, size: int, x: float, y: float) -> float:
	var xi := int(floor(x))
	var yi := int(floor(y))
	var fx := x - xi
	var fy := y - yi
	fx = fx * fx * (3.0 - 2.0 * fx)
	fy = fy * fy * (3.0 - 2.0 * fy)
	var a := lat[posmod(yi, size) * size + posmod(xi, size)]
	var b := lat[posmod(yi, size) * size + posmod(xi + 1, size)]
	var c := lat[posmod(yi + 1, size) * size + posmod(xi, size)]
	var d := lat[posmod(yi + 1, size) * size + posmod(xi + 1, size)]
	return lerpf(lerpf(a, b, fx), lerpf(c, d, fx), fy)


# The scorch mark: charred soot fading out to a sharp burnt ring at exactly the burn radius,
# and (emission) a glowing rim plus smouldering cracks inside.
static func _scorch_textures() -> Array:
	if _cache.has("scorch"):
		return _cache["scorch"]
	var n := 128
	var lat := _lattice(16, 666)
	var lat2 := _lattice(16, 1313)
	var alb := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var emi := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var edge := 1.0 - 4.0 / n      # the decal is a hair wider than the burn circle
	for y in n:
		for x in n:
			var px := (x + 0.5) / n * 2.0 - 1.0
			var py := (y + 0.5) / n * 2.0 - 1.0
			var r := sqrt(px * px + py * py) / edge
			var nz := _sample(lat, 16, x / 8.0, y / 8.0) * 0.65 + _sample(lat, 16, x / 3.0 + 5.0, y / 3.0) * 0.35
			var nz2 := _sample(lat2, 16, x / 5.0, y / 5.0)
			var soot := (1.0 - smoothstep(0.55, 1.0, r - (nz - 0.5) * 0.3)) * 0.8
			var rim := exp(-pow((r - 0.975) / 0.03, 2.0))
			var a := clampf(maxf(soot, rim * 0.95), 0.0, 1.0) * (1.0 - smoothstep(1.0, 1.02, r))
			var dark := lerpf(0.05, 0.12, nz)
			alb.set_pixel(x, y, Color(dark * 1.1, dark * 0.45, dark * 0.5, a))
			var crack := smoothstep(0.035, 0.0, absf(nz2 - 0.5)) * (1.0 - smoothstep(0.5, 0.95, r)) * 0.8
			var glow := clampf(rim + crack, 0.0, 1.0) * (1.0 - smoothstep(1.0, 1.02, r))
			emi.set_pixel(x, y, Color(1.0 * glow, 0.28 * glow * glow, 0.05 * glow, 1.0))
	alb.generate_mipmaps()
	emi.generate_mipmaps()
	_cache["scorch"] = [ImageTexture.create_from_image(alb), ImageTexture.create_from_image(emi)]
	return _cache["scorch"]


static func _hash(v: Vector3) -> float:
	return fposmod(sin(v.dot(Vector3(12.9898, 78.233, 37.719))) * 43758.5453, 1.0)


func _mesh(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_instance_shader_parameter("seed", _seed)
	return mi


# Its flames and sparks have a mesh of their own kind, unlike all the rest of it: both once, tiny (fx_warmup.gd).
static func warm_node() -> Node3D:
	var n := Node3D.new()
	for e: Array in [["tongues5", 5, "tongue", TONGUE_SHADER], ["embers10", 10, "ember", EMBER_SHADER]]:
		var mi := MeshInstance3D.new()
		mi.mesh = _quads(e[0], e[1], 4242 if e[1] == 5 else 777, AABB(Vector3(-1.4, -0.2, -1.4), Vector3(2.8, 2.8, 2.8)) if e[1] == 5 else AABB(Vector3(-1.4, 0.0, -1.4), Vector3(2.8, 3.4, 2.8)))
		mi.material_override = _shader(e[2], e[3])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi)
	n.scale = Vector3.ONE * 0.002
	return n


# --- life ------------------------------------------------------------------------------------

func _ready() -> void:
	_life = life_time
	_travel_time = maxf(flight_time, 0.05)
	global_position = from
	_seed = _hash(to + from * 0.37) * 10.0
	var q := Effects.quality
	var seg: int = [12, 16, 20][clampi(q, 0, 2)]
	# Make the burning shaders now, while it flies, so lighting up doesn't hitch.
	_shader("tongue", TONGUE_SHADER)
	_shader("ember", EMBER_SHADER)
	_shader("body", BODY_SHADER)

	# The comet: a flame shell round a hot core, and a tail of shrinking blobs along its arc.
	_ball = Node3D.new()
	add_child(_ball)
	var shell := _mesh(_sphere(seg), _shader("dome", DOME_SHADER))
	shell.scale = Vector3.ONE * 0.3
	_ball.add_child(shell)
	var core := _mesh(_sphere(seg), _shader("core", CORE_SHADER))
	core.scale = Vector3.ONE * 0.24
	core.set_instance_shader_parameter("power", 2.5)
	_ball.add_child(core)
	for i in [4, 7, 9][clampi(q, 0, 2)]:
		var k := float(i + 1) / float([4, 7, 9][clampi(q, 0, 2)])
		var b := _mesh(_sphere(seg), _shader("dome", DOME_SHADER) if k < 0.6 else _shader("core", CORE_SHADER))
		b.scale = Vector3.ONE * lerpf(0.28, 0.1, k)
		b.set_instance_shader_parameter("fade", lerpf(0.0, 0.4, k))
		b.set_instance_shader_parameter("power", lerpf(2.2, 0.5, k))
		b.set_instance_shader_parameter("seed", _seed + i * 1.7)
		add_child(b)
		b.top_level = true
		_trail.append(b)

	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.45, 0.15)
	_light.omni_range = 5.0
	_light.light_energy = 1.5
	_light.shadow_enabled = false
	add_child(_light)

	_voice = AudioStreamPlayer3D.new()
	_voice.bus = Sfx.BUS
	_voice.unit_size = 7.0
	_voice.max_distance = 70.0
	_voice.volume_db = WHOOSH_DB
	add_child(_voice)
	Sfx.put(_voice, FireSounds.whoosh())
	_voice.play()
	_burn_voice = AudioStreamPlayer3D.new()
	_burn_voice.bus = Sfx.BUS
	_burn_voice.unit_size = 7.0
	_burn_voice.max_distance = 70.0
	add_child(_burn_voice)
	_place_comet(0.0)


func is_lit() -> bool:
	return _lit


func _arc(ft: float) -> Vector3:
	return from + vel * ft + Vector3.DOWN * 0.5 * Skills.FIRE_GRAVITY * ft * ft


func _place_comet(ft: float) -> void:
	for i in _trail.size():
		var t := ft - (i + 1) * TRAIL_STEP
		_trail[i].visible = t > 0.0
		_trail[i].global_position = _arc(maxf(t, 0.0))


# Which way the surface under the landing spot faces (up if there's nothing to find).
func _surface_normal() -> Vector3:
	if not is_inside_tree():
		return Vector3.UP
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(to + Vector3.UP * 0.6, to + Vector3.DOWN * 0.8)
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return Vector3.UP
	var n: Vector3 = hit["normal"]
	return n.normalized() if n.y > 0.2 else Vector3.UP


func _light_up() -> void:
	_lit = true
	global_position = to
	_ball.queue_free()
	_ball = null
	for b in _trail:
		b.queue_free()
	_trail.clear()
	_up = _surface_normal()
	_feel_out(true)
	if lay != null and lay.found:
		_up = lay.normal
	var bumpy: bool = lay != null and lay.bumpy()
	var q := Effects.quality
	var seg: int = [16, 24, 32][clampi(q, 0, 2)]
	var center := (Vector3.UP if bumpy else _up) * radius * SINK

	_dome = _mesh(_sphere(seg), _shader("dome", DOME_SHADER))
	_dome.position = center
	add_child(_dome)
	_core = _mesh(_sphere(16), _shader("core", CORE_SHADER))
	_core.position = center
	add_child(_core)
	var tongues: int = [5, 8, 11][clampi(q, 0, 2)]
	_tongues = _mesh(_quads("tongues%d" % tongues, tongues, 4242, AABB(Vector3(-1.4, -0.2, -1.4), Vector3(2.8, 2.8, 2.8))),
			_shader("tongue", TONGUE_SHADER))
	_tongues.position = center
	add_child(_tongues)
	if q > 0:
		var embers: int = [0, 10, 18][clampi(q, 0, 2)]
		_embers = _mesh(_quads("embers%d" % embers, embers, 777, AABB(Vector3(-1.4, 0.0, -1.4), Vector3(2.8, 3.4, 2.8))),
				_shader("ember", EMBER_SHADER))
		_embers.position = center
		add_child(_embers)
	# A flash of heat as it bursts into flame.
	_flash = _mesh(_sphere(16), _shader("core", CORE_SHADER))
	_flash.position = center
	add_child(_flash)
	_to_lay = bumpy

	# Scorched ground with a glowing rim at exactly the burn radius, on whatever it landed on.
	var tex := _scorch_textures()
	_scorch = Decal.new()
	var r := radius
	_scorch.size = Vector3(r * 2.0 * 128.0 / 124.0, 1.6, r * 2.0 * 128.0 / 124.0)
	_scorch.texture_albedo = tex[0]
	_scorch.texture_emission = tex[1]
	_scorch.emission_energy = 2.5
	_scorch.upper_fade = 0.25
	_scorch.lower_fade = 0.25
	_scorch.normal_fade = 0.5
	add_child(_scorch)
	_scorch.basis = _basis_up(_up)
	if bumpy and not lay.plane:
		_scorch.queue_free()
		_scorch = null

	_light.position = center + Vector3.UP * 0.9
	_light.omni_range = 6.0
	Sfx.put(_voice, FireSounds.ignite())
	_voice.play()
	Sfx.put(_burn_voice, FireSounds.burn())
	_burn_voice.volume_db = BURN_DB
	_burn_voice.play()
	_update_fire()


static func _basis_up(up: Vector3) -> Basis:
	var side := Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
	var x := up.cross(side).normalized()
	var z := x.cross(up).normalized()
	return Basis(x, up, z)


func _update_fire() -> void:
	var r := radius
	# Swell from small to a little too big, then settle (ease out with an overshoot).
	var g := clampf(_age / 0.4, 0.0, 1.0)
	var swell := 1.0 + 2.2 * pow(g - 1.0, 3.0) + 1.2 * pow(g - 1.0, 2.0)
	var dying := clampf(1.0 - _life, 0.0, 1.0)
	var size := r * swell * (1.0 - dying * 0.35)
	var flat := SQUASH * (1.0 - dying * 0.55)
	var heat := 1.0 + 0.5 * maxf(0.0, 1.0 - _age / 0.5)
	_dome.scale = Vector3(size, size * flat, size)
	_dome.set_instance_shader_parameter("fade", dying)
	_dome.set_instance_shader_parameter("heat", heat)
	_core.scale = Vector3(size, size * flat, size) * 0.72
	_core.set_instance_shader_parameter("power", (1.0 - dying) * heat)
	_tongues.scale = Vector3(size, size, size)
	_tongues.position = _dome.position + Vector3.UP * size * (flat - 1.0) * 0.8
	_tongues.set_instance_shader_parameter("fade", dying)
	if _embers:
		_embers.scale = Vector3(size, size, size) / r
		_embers.set_instance_shader_parameter("fade", dying)
	var ft := clampf(_age / 0.45, 0.0, 1.0)
	if _body:
		_body.set_instance_shader_parameter("fade", dying)
		_body.set_instance_shader_parameter("heat", heat)
		_body.set_instance_shader_parameter("power", (1.0 - dying) * heat)
		_body.set_instance_shader_parameter("ball", Vector3(size, size * flat, _dome.position.y))
		_body.set_instance_shader_parameter("flash", Vector2(r * lerpf(0.4, 1.5, sqrt(ft)), 2.5 * SoftFlashes.pop(ft)))
	_flash.visible = ft < 1.0 and _body == null
	if _flash.visible:
		_flash.scale = Vector3.ONE * r * lerpf(0.4, 1.5, sqrt(ft))
		_flash.set_instance_shader_parameter("power", 2.5 * SoftFlashes.pop(ft))
	# (Ted, Dec 19: "There is a lingering circle when hellfire dissipates... get rid of it": the glowing rim and the soot
	# held on at the full burn radius while the flames shrank away inside it. They go out with the flames now, gone by
	# halfway through the last second.)
	var out := 1.0 - smoothstep(0.0, 0.5, dying)
	var glow := 2.0 + 2.0 * maxf(0.0, 1.0 - _age)
	if _scorch == null and _mark == null:
		pass   # (the next frame)
	elif _mark:
		_mark.set_instance_shader_parameter("power", glow)
		_mark.set_instance_shader_parameter("fade", 1.0 - out)
		_mark.visible = out > 0.0
	else:
		_scorch.emission_energy = glow * out
		_scorch.modulate = Color(1, 1, 1, out)
		_scorch.visible = out > 0.0
	# Flicker from a few out-of-step waves (no randomness: the same on every screen).
	var t := Time.get_ticks_msec() * 0.001 + _seed
	var flicker := sin(t * 9.0) * 0.18 + sin(t * 23.0 + 1.3) * 0.1 + sin(t * 41.0 + 4.1) * 0.06
	_light.light_energy = (1.8 + SoftFlashes.beat(flicker)) * heat * (1.0 - dying)


func _process(delta: float) -> void:
	if not _lit:
		_travel += delta
		var t := minf(_travel / _travel_time, 1.0)
		var ft := t * _travel_time
		global_position = from + vel * ft + Vector3.DOWN * 0.5 * Skills.FIRE_GRAVITY * ft * ft
		_place_comet(ft)
		if t >= 1.0:
			_light_up()
		elif _travel_time - _travel < FEEL_FROM:
			_feel_out()
		return
	if _to_lay:
		_lay_down()
	_life -= delta
	_age += delta
	if _life < 1.0:
		_burn_voice.volume_db = BURN_DB + linear_to_db(maxf(_life, 0.01))
	if _life <= 0.0:
		queue_free()
		return
	_update_fire()
