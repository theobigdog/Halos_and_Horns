# The game's look on its opening screens (Ted, Dec 10: "something incredible (and more up-to-date)" for the splash,
# the loading wait and the title screen). Shared by the boot splash renderer (tools/make_splash.gd), the loading
# screen (loading_screen.gd) and the title screen (title_screen.gd):
#   Logo         the wordmark (Dec 15 rebuild, as close as we can get to Ted's wife's mock-up): polished gold
#                copperplate "Halos" with acanthus swashes, a gold "&" in fire, thorned stone "HORNS" whose cracks
#                run with bright lava (the Dec 11-13 treatment she asked to have back) and sparks, horns on the H,
#                under a thick glossy gold halo with the chapel's star inside it. The shapes are
#                baked by tools/make_wordmark.py; everything you see of them is lit and animated here, on the GPU.
#   Motes        halos falling on the left, embers (on the loading screen little pitchforks) rising on the right (drawn by
#                hand: no particles).
#   menu_theme() buttons, panels and fields for the title menu.
# Fonts (assets/fonts, SIL Open Font License, licences beside them): New Rocker (lobby titles), Inter for the UI.
# (No class_name: use it through `const TitleArt = preload("res://scripts/title_art.gd")`.)
extends RefCounted

const LOGO_FONT_PATH := "res://assets/fonts/NewRocker-Regular.ttf"
const UI_FONT_PATH := "res://assets/fonts/Inter-SemiBold.otf"
const UI_FONT_LIGHT_PATH := "res://assets/fonts/Inter-Regular.otf"

# The opening pictures (assets/splash/splash*.png, tools/make_splash.gd) are framed at 16:9 and go on to both sides, for
# wider windows: SPLASH_ASPECT is the whole picture's. They always fill the window's height (splash_rect; the boot splash
# does the same, project.godot stretch_mode "Keep Height").
const TITLE_AT_NIGHT := true   # the main menu's scene, and what the loading screen before it ends in (false: dusk, and a sunrise)
const SPLASH_ASPECT := 2.4
# Where the logo sits in the 16:9 of them (fractions of it): the boot splash has it baked in here, and the loading
# screen draws the live one on the same spot, from the same moment on (SPLASH_LOGO_T, seconds on the Logo's clock), so the
# hand-over from one to the other doesn't jump.
const SPLASH_LOGO := Rect2(0.27, 0.0, 0.46, 0.6)
const SPLASH_LOGO_T := 3.2


# The whole picture's rect in a window this big...
static func splash_rect(window: Vector2) -> Rect2:
	return Rect2((window.x - window.y * SPLASH_ASPECT) * 0.5, 0.0, window.y * SPLASH_ASPECT, window.y)


# ...and the logo's, the picture being drawn in this one.
static func splash_logo(pic: Rect2) -> Rect2:
	var framed := Vector2(pic.size.y * 16.0 / 9.0, pic.size.y)
	return Rect2(pic.get_center() - framed * 0.5 + SPLASH_LOGO.position * framed, SPLASH_LOGO.size * framed)


const GOLD := Color(1.0, 0.82, 0.42)
const IVORY := Color(1.0, 0.96, 0.88)
const EMBER := Color(1.0, 0.42, 0.12)
const INK := Color(0.07, 0.03, 0.04)

static var _fonts := {}


static func font(path: String) -> Font:
	if not _fonts.has(path):
		var f: Font = load(path) if ResourceLoader.exists(path) else null
		if f == null:
			var sf := SystemFont.new()   # (only if the bundled font is somehow missing)
			sf.font_names = PackedStringArray(["Georgia", "Times New Roman"])
			f = sf
		_fonts[path] = f
	return _fonts[path]


static func logo_font() -> Font:
	return font(LOGO_FONT_PATH)


static func ui_font() -> Font:
	return font(UI_FONT_PATH)


static func spaced(base: Font, glyph_px: int) -> FontVariation:
	var v := FontVariation.new()
	v.base_font = base
	v.spacing_glyph = glyph_px
	return v


# The wordmark's shapes, baked by tools/make_wordmark.py (see its header for every channel): wordmark.png (base colour,
# coverage), wordmark_nrm.png (surface normal, distance to the edge), wordmark_fx.png (lava, gold, fire, horns),
# wordmark_flow.png (how far along its lava crack each crack pixel is: the sparks run down the cracks; read unfiltered).
const WORDMARK_PATH := "res://assets/splash/wordmark.png"
const WORDMARK_NRM_PATH := "res://assets/splash/wordmark_nrm.png"
const WORDMARK_FX_PATH := "res://assets/splash/wordmark_fx.png"
const WORDMARK_FLOW_PATH := "res://assets/splash/wordmark_flow.png"
const WORDMARK_ASPECT := 1600.0 / 1400.0
const HALO_C := Vector2(0.502, 0.082)  # the halo's centre and radius, as fractions of the picture's width / height
const HALO_RX := 0.129                 # (make_wordmark.py HALO_C / HALO_RX: keep the two in step)
const STAR := Color(1.0, 0.9, 0.62)    # the chapel's star colour
const HALO_EXTENT := Vector2(1.45, 0.82)   # the halo shader's rect, half size in ring radii (room for glow and star)

# Shared by both shaders: gold as a ramp from shadow to highlight (her mock-up's gold: deep amber shadows, yellow
# body, pale highlights), and the studio it reflects (a bright sky over a dark horizon, a key light up and left,
# a softer one up and right). Colours are written as seen (2D draws in sRGB). Vectors: x right, y DOWN, z at you.
const _GOLD_CODE := """
const vec3 KEY = vec3(-0.52, -0.62, 0.59);
vec3 gold_ramp(float t) {
	t = clamp(t, 0.0, 1.25);
	vec3 c = mix(vec3(0.13, 0.055, 0.01), vec3(0.42, 0.22, 0.04), smoothstep(0.0, 0.22, t));
	c = mix(c, vec3(0.68, 0.48, 0.2), smoothstep(0.18, 0.45, t));
	c = mix(c, vec3(0.9, 0.76, 0.44), smoothstep(0.4, 0.68, t));
	c = mix(c, vec3(1.0, 0.91, 0.6), smoothstep(0.64, 0.9, t));
	c = mix(c, vec3(1.0, 0.99, 0.9), smoothstep(0.88, 1.15, t));
	return c;
}
// how bright the world is in direction r (what a mirror facing that way shows)
float studio(vec3 r, float sweep) {
	vec3 k = normalize(KEY);
	float up = -r.y;
	float l = 0.34 + 0.36 * smoothstep(-0.5, 0.8, up) - 0.14 * r.x;
	l -= 0.2 * exp(-pow((r.y - 0.08) / 0.16, 2.0));                 // the horizon's dark band
	l += 0.85 * pow(max(dot(r, k), 0.0), 18.0);                       // the key light
	l += 0.3 * pow(max(dot(r, normalize(vec3(0.7, -0.45, 0.55))), 0.0), 8.0);
	vec3 s = normalize(vec3(cos(sweep) * 0.9, -0.25 + 0.2 * sin(sweep * 0.7), 0.42));
	l += 0.7 * pow(max(dot(r, s), 0.0), 60.0);                        // a light drifting slowly round: highlights glide
	return l;
}
"""

const LOGO_SHADER := """
shader_type canvas_item;
render_mode blend_premul_alpha;
uniform sampler2D nrm : filter_linear_mipmap;
uniform sampler2D fx : filter_linear_mipmap;
uniform sampler2D flow : filter_nearest, hint_default_black;
uniform float clock = 0.0;       // seconds (the Logo's own clock: the splash renderer picks its moment)
uniform float bed = 0.6;         // how dark the soft backing behind the lettering is
uniform vec2 px_size = vec2(1600.0, 1400.0);
varying vec4 vc;
void vertex() { vc = COLOR; }
#GOLD
uint uh(uint x) { x ^= x >> 16u; x *= 0x7feb352du; x ^= x >> 15u; x *= 0x846ca68bu; x ^= x >> 16u; return x; }
float h1(float n) { return float(uh(uint(int(floor(n)) + 100000)) & 65535u) / 65535.0; }
float h2(vec2 p) { return float(uh(uint(int(p.x) + 40000) * 7919u + uint(int(p.y) + 40000)) & 65535u) / 65535.0; }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), u.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) { return vnoise(p) * 0.55 + vnoise(p * 2.03 + 7.1) * 0.28 + vnoise(p * 4.1 + 3.3) * 0.17; }
vec3 lava_ramp(float t) {
	vec3 c = mix(vec3(0.35, 0.02, 0.0), vec3(0.85, 0.16, 0.01), smoothstep(0.0, 0.35, t));
	c = mix(c, vec3(1.0, 0.45, 0.04), smoothstep(0.3, 0.65, t));
	c = mix(c, vec3(1.0, 0.78, 0.3), smoothstep(0.6, 0.9, t));
	return mix(c, vec3(1.0, 0.96, 0.78), smoothstep(0.9, 1.2, t));
}
// the lettering's gold (Dec 16): polished bright gold, warm amber only in the deepest reflections, a rich yellow-gold
// body and near-white highlights (the halo keeps gold_ramp)
vec3 bright_gold(float t) {
	t = clamp(t, 0.0, 1.3);
	vec3 c = mix(vec3(0.3, 0.14, 0.02), vec3(0.64, 0.38, 0.07), smoothstep(0.0, 0.2, t));
	c = mix(c, vec3(0.9, 0.64, 0.17), smoothstep(0.15, 0.38, t));
	c = mix(c, vec3(0.99, 0.76, 0.26), smoothstep(0.34, 0.58, t));
	c = mix(c, vec3(1.0, 0.9, 0.52), smoothstep(0.56, 0.84, t));
	c = mix(c, vec3(1.0, 0.98, 0.84), smoothstep(0.82, 1.15, t));
	return c;
}
// sparks running down HORNS's lava cracks (Ted, Dec 11: "little sparks of fire going through them every here and
// there", the treatment his wife asked to have back on Dec 15): one head to a stretch of crack (FLOW_PERIOD 260 px,
// make_wordmark.py), each crack its own speed and start, a short hot tail behind it. Which ones burn drifts slowly
// (each crack fades in and out over seconds, never a flash). Returns (head, tail).
vec2 spark(vec2 uv) {
	vec4 f = texture(flow, uv);
	if (f.a < 0.5) return vec2(0.0);
	float u = (f.r * 65280.0 + f.g * 255.0) / 65535.0;
	float id = f.b * 255.0;
	float hk = h1(id * 7.0);
	float head = fract(clock * (0.32 + 0.3 * hk) + h1(id * 13.0));
	float dpx = fract(head - u) * 260.0;                     // px behind the head
	float amp = smoothstep(0.42, 0.7, vnoise(vec2(id * 1.37, clock * 0.16 + hk * 9.0)));
	float hd = exp(-dpx / 5.0) * smoothstep(0.0, 1.5, dpx + 1.5);
	float tl = dpx < 120.0 ? exp(-dpx / 34.0) : 0.0;
	return amp * vec2(hd, tl);
}
void fragment() {
	vec2 uv = UV;
	vec4 base = texture(TEXTURE, uv);
	vec4 nr = texture(nrm, uv);
	vec4 f = texture(fx, uv);
	vec3 n = vec3(nr.rg * 2.0 - 1.0, 0.0);
	n.z = sqrt(max(0.05, 1.0 - dot(n.xy, n.xy)));
	n = normalize(n);
	float sd = (nr.b - 0.5) * 32.0;                 // px inside the letter's edge (negative outside)
	float cov = base.a;
	float gold = clamp(f.g * 1.2, 0.0, 1.0);
	float horn = f.a;
	float stone = clamp(1.0 - gold - horn, 0.0, 1.0);
	vec3 k = normalize(KEY);
	vec3 r = reflect(vec3(0.0, 0.0, -1.0), n);
	float t = clock;
	// --- gold: polished, a V-cut down each stroke; a hair of dark at the very edge. (Dec 16, Ted's wife: "more
	// shiny/more bright golden than brown golden", the way it looks while the light first passes over it: the
	// lettering's own brighter ramp, lifted, with a sharp white-gold glint where the strokes catch the lights.)
	float lum = studio(r, t * 0.35);
	lum += 0.025 * (fbm(uv * px_size / vec2(3.0, 40.0)) - 0.5);           // a faint brushed grain
	float spec = pow(max(dot(r, k), 0.0), 60.0) + 0.6 * pow(max(dot(r, normalize(vec3(0.7, -0.45, 0.55))), 0.0), 40.0);
	vec3 g_col = bright_gold((lum - 0.3) * 1.5 + 0.44) + vec3(1.0, 0.95, 0.8) * spec * 0.45;
	g_col *= mix(0.45, 1.0, smoothstep(0.0, 1.6, sd));
	// --- stone: carved and rough, lit from up left, warmed from below by the lava
	vec4 lava_near = textureLod(fx, uv, 4.0);
	float dif = max(dot(n, k), 0.0);
	vec3 s_col = base.rgb * (0.2 + 1.05 * dif) + vec3(0.9, 0.85, 0.8) * pow(max(dot(r, k), 0.0), 14.0) * 0.12;
	s_col += vec3(1.0, 0.32, 0.05) * lava_near.r * (0.25 + 0.6 * max(n.y, 0.0)) * 0.55;
	s_col *= mix(0.45, 1.0, smoothstep(0.0, 2.0, sd));
	// the lava itself: it breathes (slowly) and shimmers as it flows
	float breathe = 0.85 + 0.15 * sin(t * 1.1 + uv.x * 5.0 + uv.y * 3.0);
	float flowing = 0.8 + 0.4 * fbm(uv * px_size / 26.0 + vec2(t * 0.25, -t * 0.12));
	float lv = f.r * breathe * flowing;
	s_col = mix(s_col, lava_ramp(lv * 0.82), clamp(f.r * 1.5, 0.0, 1.0));
	// --- horns: dark, polished, ridged
	vec3 h_col = base.rgb * (0.25 + 0.95 * dif) + vec3(1.0, 0.92, 0.85) * pow(max(dot(r, k), 0.0), 26.0) * 0.55
			+ vec3(1.0, 0.5, 0.3) * pow(1.0 - n.z, 3.0) * 0.12;
	// ... and cracked with the letters' lava (Dec 21), its light on the horn round it
	h_col += vec3(1.0, 0.3, 0.05) * lava_near.r * 0.3;
	h_col = mix(h_col, lava_ramp(lv * 0.82), clamp(f.r * 1.5, 0.0, 1.0));
	vec3 col = g_col * gold + s_col * stone + h_col * horn;
	// --- around it: a soft dark bed, lava glow, a little gold glow
	float bedA = clamp(textureLod(TEXTURE, uv, 5.5).a * 1.6, 0.0, 1.0) * bed;
	vec4 lg = textureLod(fx, uv, 3.0) * 0.5 + textureLod(fx, uv, 5.0) * 0.5;
	vec3 glow = vec3(1.0, 0.26, 0.03) * lg.r * 1.4 * (0.9 + 0.1 * breathe) + vec3(1.0, 0.75, 0.35) * lg.g * 0.1;
	vec4 P = vec4(glow, bedA);
	// --- the &'s fire: tongues licking up off its strokes (fx.b: how much fire is under a place), behind the gold
	if (f.b > 0.01) {
		vec2 px = uv * px_size;
		// (wisps: thin tongues, tall and narrow, swaying as they rise; a soft edge, never a hard cut)
		float sway = fbm(px / 70.0 + vec2(t * 0.3, t * 0.8)) - 0.5;
		vec2 q = vec2((px.x + sway * 40.0) / 11.0, px.y / 40.0 + t * 1.3);
		float nf = fbm(q) * 0.65 + fbm(q * 2.1 + vec2(5.0, t * 1.1)) * 0.35;
		nf = abs(nf * 2.0 - 1.0) * 1.3;                // (low along the noise's middle lines: thin separate tongues)
		float fi = f.b * 1.3 - nf * 1.0 + 0.05;
		float fa = smoothstep(0.02, 0.4, fi) * 0.88 * (1.0 - cov * gold);
		vec3 fc = lava_ramp(0.18 + fi * 0.75) * 1.15;
		P.rgb = P.rgb * (1.0 - fa) + fc * fa + vec3(1.0, 0.35, 0.05) * f.b * 0.12;
		P.a = fa + P.a * (1.0 - fa);
	}
	P.rgb = P.rgb * (1.0 - cov) + col * cov;
	P.a = cov + P.a * (1.0 - cov);
	// --- sparks down the lava cracks: a white-hot head, the crack glowing behind it, an orange flare round it (the
	// four neighbours a few texels out)
	vec2 sp = spark(uv);
	vec2 ox = vec2(4.0 / px_size.x, 0.0), oy = vec2(0.0, 4.0 / px_size.y);
	vec2 fl = spark(uv + ox) + spark(uv - ox) + spark(uv + oy) + spark(uv - oy);
	if (sp.x + sp.y + fl.x + fl.y > 0.001) {
		P.rgb += vec3(1.0, 0.95, 0.75) * sp.x * 2.2 + vec3(1.0, 0.7, 0.25) * sp.y * 0.9 + vec3(1.0, 0.5, 0.12) * (fl.x * 0.5 + fl.y * 0.12);
		P.a = max(P.a, clamp(fl.x * 0.4, 0.0, 1.0));
	}
	COLOR = P * vc.a;
}
"""

# The halo: a gold torus ray-marched in its own shader (a true ring, smooth at any size, seen a little from above),
# its back half behind the star and its front half before it. Glossy: it reflects the same studio as the lettering, a
# glint runs slowly round it, and it glows.
# The star (Ted, Dec 16: "more like the stars we use all over the place for angel structures") is the chapel's:
# ChapelDress._starburst as the angel buildings hang it (turned 45 degrees in its own plane, Basis(BACK, PI / 4), with
# its needles), seen straight on, and lit the way its "star" bucket is (chapel_dress.gd PARTS mode 4). So: four long
# faceted rays in an X (one diagonal 1.2, the other 1.0), four stubby ones in a + between them (its eight corner rays,
# seen end-on), a faceted heart (the ray that points at you), and twelve hair-fine needles, upright, level and along
# the diagonals. It is light more than metal: warm white with the facets only a little apart, a slow breath, flashes
# running out along each ray in its own time, needles that flare from a faint gold line to white and die away, and a
# bloom. Every one of those is under 1 Hz and gentle (no strobing), slower than the chapel's own, since this one is big.
const HALO_SHADER := """
shader_type canvas_item;
render_mode blend_premul_alpha;
uniform float clock = 0.0;
uniform vec2 half_extent = vec2(1.45, 0.82);   // the drawn rect's half size, in ring radii (HALO_EXTENT)
uniform float tilt = 0.0;          // roll, radians
uniform float squash = 0.3;        // how far we see down onto it (sin of the angle)
uniform float tube = 0.095;        // the ring's thickness (radius), in ring radii
uniform float star_r = 0.4;           // the star's r (ChapelDress._starburst's), in ring radii
uniform vec3 star_col = vec3(1.0, 0.9, 0.62);
uniform float bed = 0.6;           // a soft dark backing round the ring (as the lettering's), for bright skies
varying vec4 vc;
void vertex() { vc = COLOR; }
#GOLD
float torus(vec3 q) { return length(vec2(length(q.xz) - 1.0, q.y)) - tube; }
// one faceted ray of the star: along d, `len` long, `w` half-wide at the heart; returns (coverage, facet light,
// how far in from its edge: 0 at the edge, 1 down the spine)
vec3 star_ray(vec2 p, vec2 d, float len, float w, float aa) {
	float a = dot(p, d);
	float b = dot(p, vec2(-d.y, d.x));
	float half_w = w * (1.0 - a / len);
	float cov = (a > -w && a < len) ? clamp((half_w - abs(b)) / aa + 0.5, 0.0, 1.0) : 0.0;
	// the two facets either side of the ray's spine catch the light differently
	vec3 fn = normalize(vec3(vec2(-d.y, d.x) * sign(b) * 0.9 + d * 0.25, 1.0));
	return vec3(cov, 0.5 + 0.55 * dot(fn, normalize(KEY)), clamp(1.0 - abs(b) / max(half_w, 1e-4), 0.0, 1.0));
}
void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * half_extent;
	float aa = fwidth(p.x) * 1.2;
	float t = clock;
	// the ring's frame: its axis leans toward us by `squash`, rolled by `tilt`
	float ce = sqrt(1.0 - squash * squash);
	vec3 X = vec3(cos(tilt), sin(tilt), 0.0);
	vec3 Y = vec3(ce * sin(tilt), -ce * cos(tilt), squash);   // the ring's axis (up on screen is -y)
	vec3 Z = cross(X, Y);
	vec3 o = vec3(p, 3.0);
	vec3 dir = vec3(0.0, 0.0, -1.0);
	vec3 oo = vec3(dot(o, X), dot(o, Y), dot(o, Z));
	vec3 dd = vec3(dot(dir, X), dot(dir, Y), dot(dir, Z));
	float tt = 0.0, md = 1e3, mt = 0.0;
	bool hit = false;
	for (int i = 0; i < 72; i++) {
		float d = torus(oo + dd * tt);
		if (d < md) { md = d; mt = tt; }
		if (d < 0.0004) { hit = true; break; }
		tt += d * 0.9;
		if (tt > 6.0) break;
	}
	vec3 q = oo + dd * (hit ? tt : mt);
	vec2 rr = normalize(q.xz);
	vec3 no = normalize(q - vec3(rr.x, 0.0, rr.y));
	vec3 n = normalize(X * no.x + Y * no.y + Z * no.z);
	float zv = 3.0 - (hit ? tt : mt);                     // > 0: in front of the ring's middle (and the star)
	vec3 r = reflect(vec3(0.0, 0.0, -1.0), n);
	float lum = studio(r, t * 0.35) * 1.05 + 0.08;
	// a glint running slowly round the ring
	float ang = atan(q.z, q.x);
	float ga = mod(t * 0.5, 6.2831853);
	float dg = abs(mod(ang - ga + 3.14159265, 6.2831853) - 3.14159265);
	lum += 0.9 * exp(-pow(dg / 0.16, 2.0)) * smoothstep(0.0, 0.6, -no.y * 0.5 + n.z * 0.7);
	float fres = pow(1.0 - max(n.z, 0.0), 3.0);
	vec3 ring = gold_ramp(lum) + vec3(1.0, 0.85, 0.5) * fres * 0.25;
	float ring_a = hit ? 1.0 : clamp(1.0 - md / aa, 0.0, 1.0);
	// the glow round it, and round the star (the star's bloom breathes with it)
	float sr = length(p) / star_r;
	float breath = 0.5 + 0.5 * sin(t * 1.1);
	vec3 glow = vec3(1.0, 0.78, 0.32) * (exp(-md / 0.05) * 0.45 + exp(-md / 0.2) * 0.3 + exp(-md / 0.5) * 0.1);
	glow += star_col * (exp(-sr / 0.35) * (0.32 + 0.1 * breath) + exp(-sr / 0.9) * 0.14);
	vec2 eu = abs(UV * 2.0 - 1.0);
	glow *= smoothstep(1.0, 0.72, eu.x) * smoothstep(1.0, 0.6, eu.y);   // nothing left at the rect's edges
	// the star, standing in the ring's middle (sp: in the star's r; y is down on screen)
	vec2 sp = p / star_r;
	float saa = aa / star_r;
	float scov = 0.0, slit = 0.0, sflash = 0.0, along = 0.0, soft = 0.0, sedge = 1.0;
	// the long rays, an X: up-left and down-right are the starburst's 1.2 (its own up), the other pair 1.0
	for (int k = 0; k < 4; k++) {
		float a = 0.78539816 + 1.57079633 * float(k);
		vec2 d = vec2(cos(a), sin(a));
		float len = (k % 2 == 0) ? 1.2 : 1.0;
		vec3 c = star_ray(sp, d, len, 0.2, saa);
		soft = max(soft, star_ray(sp, d, len * 1.04, 0.24, 0.12).x);
		if (c.x > scov) {
			slit = c.y;
			sedge = c.z;
			along = clamp(dot(sp, d) / len, 0.0, 1.0);
			// a flash running out from the heart to the tip, each ray in its own time (about one every 2.4 s)
			sflash = pow(0.5 + 0.5 * sin(t * 2.6 - along * 3.2 + float(k) * 1.9), 10.0);
		}
		scov = max(scov, c.x);
	}
	// the short rays, a + (the eight corner rays of the starburst, 0.56 long, coming half at you: 0.46 across the face)
	for (int k = 0; k < 4; k++) {
		float a = 1.57079633 * float(k);
		vec2 d = vec2(cos(a), sin(a));
		vec3 c = star_ray(sp, d, 0.46, 0.17, saa);
		soft = max(soft, star_ray(sp, d, 0.5, 0.21, 0.12).x);
		c.y = c.y * 0.8 + 0.22;              // (they lean toward you: more light on both facets)
		if (c.x > scov) { slit = c.y; sedge = 1.0; along = clamp(dot(sp, d) / 0.46, 0.0, 1.0); sflash = 0.0; }
		scov = max(scov, c.x);
	}
	// the heart: the ray pointing straight at you, a four-sided point seen from its tip (a square, corners on the X)
	float hm = max(abs(sp.x), abs(sp.y));
	float heart = clamp((0.141 - hm) / saa + 0.5, 0.0, 1.0);
	vec3 hn = abs(sp.x) > abs(sp.y) ? normalize(vec3(sign(sp.x) * 0.9, 0.0, 1.0)) : normalize(vec3(0.0, sign(sp.y) * 0.9, 1.0));
	if (heart > 0.0) { slit = mix(slit, 0.6 + 0.5 * dot(hn, normalize(KEY)), heart); sedge = mix(sedge, 1.0, heart); along = 0.0; }
	scov = max(scov, heart);
	// its light (PARTS mode 4: the star's colour lit mostly from within, `1.8 + breath + flashes`, through the tonemap)
	float e = 2.6 + 0.35 * sin(t * 1.7 + sp.y * 0.4) + 1.6 * sflash + 0.8 * heart;
	vec3 lin = mix(star_col, vec3(1.0), 0.55) * (e + 0.9 * (slit - 0.55));
	vec3 star = 1.0 - exp(-lin * 1.6);
	// gold slivers down the shaded facets and a hair round the edge (the chapel star's gold showing at its sides),
	// so it holds its shape against the glow
	float rim = 1.0 - smoothstep(0.3, 1.0, scov);
	float shade = smoothstep(0.62, 0.45, slit) * smoothstep(0.42, 0.12, sedge) * (1.0 - heart) * (1.0 - 0.7 * sflash);
	star = mix(star, vec3(0.74, 0.5, 0.14), clamp(rim * 0.9 + shade * 0.9, 0.0, 1.0));
	float star_a = scov;
	// twelve needles: + (upright and level) and two along each diagonal (the starburst's in-between needles, leaning
	// toward or away from you), each flaring in its own time (its blue, chapel_dress.gd _needles: j * 0.381)
	float nd = 0.0, nf = 0.0;
	for (int j = 0; j < 12; j++) {
		vec2 d;
		float len;
		if (j < 4) {
			float a = 1.57079633 * float(j);
			d = vec2(cos(a), sin(a));
			len = 1.45 + 0.4 * abs(sin(float(j) * 1.7 + 0.6));
		} else {
			float a = 0.78539816 + 1.57079633 * float(j % 4);
			d = vec2(cos(a), sin(a));
			len = (1.4 + 0.35 * abs(sin(float(j) * 1.7))) * 0.82;
		}
		float b = fract(float(j) * 0.381);
		float fl = pow(0.5 + 0.5 * sin(t * (0.9 + 1.4 * b) + b * 60.0), 7.0);
		vec3 c = star_ray(sp, d, len, 0.035, saa);
		float tip = smoothstep(len, len * 0.45, dot(sp, d));
		float v = c.x * tip * (0.65 + 0.35 * fl);
		if (v > nd) { nd = v; nf = fl; }
	}
	vec3 ncol = mix(vec3(0.62, 0.43, 0.12), vec3(1.0, 0.97, 0.88), smoothstep(0.1, 0.6, nf));
	glow += vec3(1.0, 0.95, 0.8) * nd * nf * 0.6;
	glow += vec3(1.0, 0.97, 0.9) * soft * (0.22 + 0.08 * breath);
	// back to front: glow, the ring behind the star, the star, the ring in front
	float bl = length(vec2(p.x, p.y / max(squash + 0.3, 0.3)));
	vec4 P = vec4(glow, bed * 0.5 * smoothstep(1.45, 0.5, bl) * smoothstep(1.0, 0.75, eu.x) * smoothstep(1.0, 0.7, eu.y));
	if (zv < 0.0) { P = vec4(ring, 1.0) * ring_a + P * (1.0 - ring_a); }
	P = vec4(ncol, 1.0) * nd * (1.0 - star_a) + P * (1.0 - nd * (1.0 - star_a));
	P = vec4(star, 1.0) * star_a + P * (1.0 - star_a);
	if (zv >= 0.0) { P = vec4(ring, 1.0) * ring_a + P * (1.0 - ring_a); }
	COLOR = P * vc.a;
}
"""


static func _shader(code: String) -> Shader:
	var sh: Shader = load("res://scripts/shader_ahead.gd").of(code.replace("#GOLD", _GOLD_CODE))
	return sh


class Logo extends Control:
	# 0..1: how far the logo has arrived (it fades and grows in, the halo drops on).
	var reveal := 1.0:
		set(v):
			reveal = v
			queue_redraw()
			if _fg != null:
				_fg.queue_redraw()
	var animate := true
	var longest_step := INF         # (seconds) a longer frame counts as this much: it pauses instead of leaping
	var align := 0.5                # where the picture sits across the rect (0 left, 0.5 centred)
	var bed := 0.6                  # the soft dark backing (the splash's sky is bright)
	var _t := 0.0
	var _fg: Control                # the halo, drawn over the lettering with its own shader
	var _xf := Transform2D.IDENTITY
	var _art := Rect2()
	var _tex: Texture2D             # (held here: a texture only loaded inside _draw is freed before it's drawn)
	var _white: Texture2D

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var ta = load("res://scripts/title_art.gd")
		var mat := ShaderMaterial.new()
		mat.shader = ta._shader(ta.LOGO_SHADER)
		for p in [["nrm", ta.WORDMARK_NRM_PATH], ["fx", ta.WORDMARK_FX_PATH], ["flow", ta.WORDMARK_FLOW_PATH]]:
			if ResourceLoader.exists(p[1]):
				mat.set_shader_parameter(p[0], load(p[1]))
		material = mat
		if ResourceLoader.exists(ta.WORDMARK_PATH):
			_tex = load(ta.WORDMARK_PATH)
		var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		_white = ImageTexture.create_from_image(img)
		_fg = Control.new()
		_fg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fg.set_anchors_preset(Control.PRESET_FULL_RECT)
		var hm := ShaderMaterial.new()
		hm.shader = ta._shader(ta.HALO_SHADER)
		hm.set_shader_parameter("half_extent", HALO_EXTENT)
		hm.set_shader_parameter("star_col", Vector3(STAR.r, STAR.g, STAR.b))
		_fg.material = hm
		add_child(_fg)
		_fg.draw.connect(_draw_fg)
		resized.connect(queue_redraw)
		_tick()

	func _process(delta: float) -> void:
		if animate and is_visible_in_tree():
			_t += minf(delta, longest_step)
			_tick()
			queue_redraw()
			_fg.queue_redraw()

	# the shaders' clocks (the Logo's own time, so a still can choose its moment) and the halo's sway
	func _tick() -> void:
		(material as ShaderMaterial).set_shader_parameter("clock", _t)
		(material as ShaderMaterial).set_shader_parameter("bed", bed)
		var hm := _fg.material as ShaderMaterial
		hm.set_shader_parameter("clock", _t)
		hm.set_shader_parameter("bed", bed)
		hm.set_shader_parameter("tilt", sin(_t * 0.8) * 0.045)
		hm.set_shader_parameter("squash", 0.29 + 0.02 * sin(_t * 0.6))

	func _layout() -> void:
		var h := minf(size.y, size.x / WORDMARK_ASPECT)
		var w := h * WORDMARK_ASPECT
		_art = Rect2(Vector2((size.x - w) * align, (size.y - h) * 0.5), Vector2(w, h))
		var e := 1.0 - pow(1.0 - clampf(reveal, 0.0, 1.0), 3.0)
		var grow := lerpf(0.86, 1.0, e)
		var pivot := _art.get_center()
		_xf = Transform2D(0.0, Vector2.ONE * grow, 0.0, pivot - pivot * grow + Vector2(0, (1.0 - e) * h * 0.06))

	func _draw() -> void:
		_layout()
		if _tex == null:
			return
		draw_set_transform_matrix(_xf)
		draw_texture_rect(_tex, _art, false, Color(1, 1, 1, clampf(reveal * 1.6, 0.0, 1.0)))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# the halo: dropped on as the logo arrives, then bobbing gently
	func _draw_fg() -> void:
		_layout()
		var r := clampf(reveal, 0.0, 1.0)
		var a := clampf(r * 1.6, 0.0, 1.0)
		var drop := clampf((r - 0.3) / 0.7, 0.0, 1.0)
		var bounce := 1.0 - pow(1.0 - drop, 3.0) * cos(drop * 9.0) if drop < 1.0 else 1.0
		a *= clampf(drop * 3.0, 0.0, 1.0)
		if a <= 0.0:
			return
		var c := _art.position + _art.size * HALO_C
		c.y += -(1.0 - bounce) * _art.size.y * 0.3 + sin(_t * 1.7) * _art.size.y * 0.006
		var rx := _art.size.x * HALO_RX
		var he := HALO_EXTENT
		_fg.draw_set_transform_matrix(_xf)
		_fg.draw_texture_rect(_white, Rect2(c - he * rx, he * rx * 2.0), false, Color(1, 1, 1, a))
		_fg.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# Halos falling from heaven on the left, embers rising from the ashes on the right. `density` scales how many.
# (Ted, Dec 11: "remove the star from those" so they read as halos, "and make them fall from the sky (heaven), while
# the embers still rise": each halo is a plain gold ring, tumbling a little as it drifts down, back half dimmer.)
# With `forks` the embers are little glowing pitchforks (Dec 28, the loading screen's): as many, where and when they were.
class Motes extends Control:
	var density := 1.0
	var speed := 1.0
	var forks := false
	var longest_step := INF   # (as the Logo's)
	var _p: Array = []      # [pos, vel, age, life, kind, size, phase]
	var _rng := RandomNumberGenerator.new()
	var _spawn := 0.0
	var _t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_rng.seed = 7
		for i in int(60 * density):
			_add(true)

	func _add(anywhere: bool) -> void:
		var ember := _rng.randf() < 0.5
		var x := _rng.randf_range(0.52, 1.0) if ember else _rng.randf_range(0.0, 0.48)
		var y := _rng.randf_range(0.0, 1.0) if anywhere else (1.03 if ember else -0.03)
		var life := _rng.randf_range(5.0, 11.0) if ember else _rng.randf_range(9.0, 16.0)
		var vel := Vector2(_rng.randf_range(-0.01, 0.01), -_rng.randf_range(0.05, 0.12) * 1.5) if ember \
				else Vector2(_rng.randf_range(-0.006, 0.006), _rng.randf_range(0.045, 0.09))
		_p.append([Vector2(x, y), vel, _rng.randf_range(0.0, life * 0.8) if anywhere else 0.0, life,
				1 if ember else 0, _rng.randf_range(0.6, 1.4), _rng.randf() * TAU])

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		delta = minf(delta, longest_step) * speed
		_t += delta
		_spawn += delta * 9.0 * density
		while _spawn >= 1.0:
			_spawn -= 1.0
			_add(false)
		var keep: Array = []
		for p in _p:
			p[2] += delta
			var sway := sin(_t * (1.3 if p[4] == 1 else 0.6) + p[6]) * (0.02 if p[4] == 1 else 0.016)
			p[0] += (p[1] + Vector2(sway, 0.0)) * delta
			if p[2] < p[3] and p[0].y > -0.05 and p[0].y < 1.06:
				keep.append(p)
		_p = keep
		queue_redraw()

	func _draw() -> void:
		var s := size
		var unit := s.y / 1080.0
		for p in _p:
			var life_a := clampf(p[2] / 0.8, 0.0, 1.0) * clampf((p[3] - p[2]) / 1.5, 0.0, 1.0)
			var at := Vector2(p[0].x * s.x, p[0].y * s.y)
			if p[4] == 1 and forks:
				# swaying as it goes up, turned a little to one side and the other, glowing and fading like a coal
				var hot := 0.82 + 0.18 * sin(_t * 3.1 + p[6] * 5.0)
				var high: float = FORK_HIGH * p[5] * unit
				var at_fork := Transform2D(sin(_t * 0.8 + p[6]) * 0.3, Vector2(high * (0.86 + 0.14 * sin(_t * 0.7 + p[6] * 2.0)), high), 0.0, at)
				draw_mesh(fork_mesh(), null, at_fork, Color(1.0, hot, hot, life_a))
			elif p[4] == 1:
				var fl := 0.6 + 0.4 * sin(_t * 11.0 + p[6] * 5.0)
				var r: float = 2.6 * p[5] * unit
				draw_circle(at, r * 3.2, Color(1.0, 0.35, 0.05, 0.12 * life_a * fl))
				draw_circle(at, r, Color(1.0, 0.62 + 0.2 * fl, 0.25, 0.85 * life_a))
			else:
				# a halo seen a little from above, rocking as it falls (the squash breathes, the ring tilts)
				var tw := 0.5 + 0.5 * sin(_t * 2.3 + p[6] * 3.0)
				var r: float = 8.0 * p[5] * unit
				var squash := 0.3 + 0.12 * sin(_t * 1.1 + p[6] * 2.0)
				var tilt := sin(_t * 0.9 + p[6]) * 0.35
				var a := life_a * (0.75 + 0.25 * tw)
				var w: float = 2.0 * unit * p[5]
				draw_set_transform(at, tilt, Vector2(1.0, squash))
				draw_arc(Vector2.ZERO, r, 0.0, TAU, 28, Color(1.0, 0.8, 0.4, 0.16 * a), w * 3.2, true)
				draw_arc(Vector2.ZERO, r, 0.0, TAU, 28, Color(0.45, 0.26, 0.06, 0.45 * a), w * 1.9, true)   # (a dark edge: reads on a bright sky)
				draw_arc(Vector2.ZERO, r, PI, TAU, 16, Color(0.85, 0.6, 0.25, 0.6 * a), w, true)
				draw_arc(Vector2.ZERO, r, 0.0, PI, 16, Color(1.0, 0.9, 0.55, 0.95 * a), w * 1.15, true)
				draw_arc(Vector2.ZERO, r, PI * 0.2, PI * 0.8, 10, Color(1.0, 1.0, 0.9, 0.7 * a * tw), w * 0.45, true)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# The little pitchfork: one flat mesh for all of them, a unit high, its middle at the origin, tines up. The two outer
	# tines are curved like horns, the middle one is a barbed spearhead, and there is a ball on the end of the shaft. Around it a dark
	# edge (it reads on the morning sky too) and a red glow. Every edge fades out over about a pixel, so it needs no smoothing.
	const FORK_HIGH := 46.0    # (pixels of a 1080 high screen, times 0.6 to 1.4)
	static var _fork: ArrayMesh

	static func fork_mesh() -> ArrayMesh:
		if _fork != null:
			return _fork
		var parts := [PackedVector2Array([Vector2(-0.026, -0.1), Vector2(0.026, -0.1), Vector2(0.03, 0.46), Vector2(-0.03, 0.46)]),   # the shaft
				PackedVector2Array([Vector2(-0.027, -0.05), Vector2(-0.027, -0.34), Vector2(-0.075, -0.315), Vector2(0.0, -0.5), Vector2(0.075, -0.315),
				Vector2(0.027, -0.34), Vector2(0.027, -0.05)]),   # the spearhead
				PackedVector2Array([Vector2(-0.06, -0.075), Vector2(0.06, -0.075), Vector2(0.06, -0.025), Vector2(-0.06, -0.025)])]   # the collar
		var ball := PackedVector2Array()
		for i in 10:
			ball.append(Vector2(0.0, 0.455) + Vector2.from_angle(TAU * i / 10.0) * 0.045)
		parts.append(ball)
		for side: float in [-1.0, 1.0]:   # the horns: out from the collar, up, and the points a little outward again
			var out := PackedVector2Array()
			var back := PackedVector2Array()
			for i in 13:
				var u := i / 12.0
				var c := Vector2(0.0, -0.05).bezier_interpolate(Vector2(0.23, -0.02), Vector2(0.19, -0.2), Vector2(0.215, -0.42), u)
				var n := Vector2(0.0, -0.05).bezier_derivative(Vector2(0.23, -0.02), Vector2(0.19, -0.2), Vector2(0.215, -0.42), u).normalized().orthogonal()
				var w := lerpf(0.036, 0.004, u * u)
				out.append((c + n * w) * Vector2(side, 1.0))
				back.append((c - n * w) * Vector2(side, 1.0))
			back.reverse()
			out.append_array(back)
			parts.append(out)
		var whole: PackedVector2Array = parts[0]
		for i in range(1, parts.size()):
			whole = Geometry2D.merge_polygons(whole, parts[i])[0]   # (each of them touches what is there: the first is the outline)
		var v := PackedVector2Array()
		var col := PackedColorArray()
		# [how far out, its color there, how far out it is gone]: the glow, the dark edge, the fork itself
		for layer: Array in [[0.0, Color(1.0, 0.25, 0.04, 0.3), 0.16], [0.018, Color(0.2, 0.03, 0.0, 0.7), 0.045], [0.0, Color.TRANSPARENT, 0.022]]:
			var from: PackedVector2Array = whole if layer[0] == 0.0 else Geometry2D.offset_polygon(whole, layer[0])[0]
			var shade := func(p: Vector2, a: float) -> Color:
				if layer[1] != Color.TRANSPARENT:
					return Color(layer[1], layer[1].a * a)
				var heat := smoothstep(0.5, -0.5, p.y)   # (hottest at the points)
				return Color(Color(0.86, 0.17, 0.05).lerp(Color(1.0, 0.55, 0.16), minf(heat * 1.7, 1.0)).lerp(Color(1.0, 0.9, 0.55), maxf(heat * 1.7 - 1.0, 0.0)), a)
			if layer[2] < 0.1:   # (the glow is only round it: under it nothing would show)
				for i in Geometry2D.triangulate_polygon(from):
					v.append(from[i])
					col.append(shade.call(from[i], 1.0))
			var n := from.size()
			var turn := -1.0 if Geometry2D.is_polygon_clockwise(from) else 1.0
			var off := []
			for i in n:
				var a := (from[i] - from[(i + n - 1) % n]).normalized().orthogonal()
				var b := (from[(i + 1) % n] - from[i]).normalized().orthogonal()
				off.append(from[i] + (a + b).normalized() * float(layer[2]) * turn)
			for i in n:
				var j := (i + 1) % n
				for q: Array in [[from[i], 1.0], [from[j], 1.0], [off[j], 0.0], [from[i], 1.0], [off[j], 0.0], [off[i], 0.0]]:
					v.append(q[0])
					col.append(shade.call(q[0], q[1]))
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_COLOR] = col
		_fork = ArrayMesh.new()
		_fork.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return _fork


static func _box(bg: Color, border: Color, bw: int, radius: int, pad := Vector2(14, 8)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad.x
	sb.content_margin_right = pad.x
	sb.content_margin_top = pad.y
	sb.content_margin_bottom = pad.y
	sb.anti_aliasing = true
	return sb


# The title menu's look: dark glass panels edged in gold, buttons that warm to ember when hovered.
static func menu_theme() -> Theme:
	var th := Theme.new()
	th.default_font = ui_font()
	th.default_font_size = 17
	var panel := _box(Color(0.055, 0.04, 0.06, 0.86), Color(1.0, 0.8, 0.45, 0.45), 2, 18, Vector2(6, 6))
	panel.shadow_color = Color(0, 0, 0, 0.45)
	panel.shadow_size = 26
	panel.shadow_offset = Vector2(0, 8)
	th.set_stylebox("panel", "PanelContainer", panel)
	var normal := _box(Color(0.13, 0.095, 0.12, 0.92), Color(1.0, 0.8, 0.45, 0.28), 1, 11)
	var hover := _box(Color(0.24, 0.12, 0.1, 0.96), Color(1.0, 0.7, 0.35, 0.95), 2, 11)
	hover.shadow_color = Color(1.0, 0.45, 0.12, 0.28)
	hover.shadow_size = 10
	var pressed := _box(Color(0.42, 0.13, 0.07, 1.0), Color(1.0, 0.82, 0.5, 1.0), 2, 11)
	var disabled := _box(Color(0.1, 0.09, 0.1, 0.7), Color(1, 1, 1, 0.08), 1, 11)
	var focus := _box(Color(0, 0, 0, 0), Color(1.0, 0.88, 0.55, 0.9), 2, 11)
	for kind in ["Button", "OptionButton"]:
		th.set_stylebox("normal", kind, normal)
		th.set_stylebox("hover", kind, hover)
		th.set_stylebox("pressed", kind, pressed)
		th.set_stylebox("hover_pressed", kind, pressed)
		th.set_stylebox("disabled", kind, disabled)
		th.set_stylebox("focus", kind, focus)
		th.set_color("font_color", kind, IVORY)
		th.set_color("font_hover_color", kind, Color(1.0, 0.9, 0.62))
		th.set_color("font_pressed_color", kind, Color(1, 1, 1))
		th.set_color("font_focus_color", kind, IVORY)
		th.set_color("font_disabled_color", kind, Color(1, 1, 1, 0.35))
	var field := _box(Color(0.03, 0.02, 0.035, 0.9), Color(1.0, 0.8, 0.45, 0.25), 1, 9, Vector2(12, 7))
	var field_focus := _box(Color(0.05, 0.03, 0.05, 0.95), Color(1.0, 0.82, 0.5, 0.9), 2, 9, Vector2(12, 7))
	th.set_stylebox("normal", "LineEdit", field)
	th.set_stylebox("focus", "LineEdit", field_focus)
	th.set_stylebox("read_only", "LineEdit", field)
	th.set_color("font_uneditable_color", "LineEdit", Color(IVORY, 0.7))
	th.set_color("font_color", "LineEdit", IVORY)
	th.set_color("font_placeholder_color", "LineEdit", Color(1, 0.9, 0.8, 0.35))
	th.set_color("caret_color", "LineEdit", GOLD)
	th.set_color("font_color", "Label", Color(1.0, 0.93, 0.84))
	var sep := StyleBoxLine.new()
	sep.color = Color(1.0, 0.75, 0.4, 0.3)
	sep.thickness = 1
	sep.grow_begin = -8
	sep.grow_end = -8
	th.set_stylebox("separator", "HSeparator", sep)
	th.set_constant("separation", "HSeparator", 14)
	var pop := _box(Color(0.08, 0.055, 0.075, 0.98), Color(1.0, 0.8, 0.45, 0.4), 1, 10, Vector2(6, 6))
	th.set_stylebox("panel", "PopupMenu", pop)
	th.set_stylebox("hover", "PopupMenu", _box(Color(0.35, 0.14, 0.08, 1.0), Color(0, 0, 0, 0), 0, 7))
	th.set_color("font_color", "PopupMenu", IVORY)
	th.set_color("font_hover_color", "PopupMenu", Color(1.0, 0.9, 0.62))
	return th


# The update button stands out: gold, dark lettering (main._refresh_update_row shows it when a newer version is out).
static func style_update_button(b: Button) -> void:
	var n := _box(Color(0.98, 0.76, 0.32), Color(1.0, 0.95, 0.75), 2, 12, Vector2(16, 10))
	n.shadow_color = Color(1.0, 0.7, 0.2, 0.35)
	n.shadow_size = 14
	var h := _box(Color(1.0, 0.85, 0.45), Color(1, 1, 1), 2, 12, Vector2(16, 10))
	h.shadow_color = Color(1.0, 0.75, 0.25, 0.6)
	h.shadow_size = 20
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", h)
	b.add_theme_stylebox_override("focus", _box(Color(0, 0, 0, 0), Color(1, 1, 1, 0.9), 2, 12))
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, Color(0.2, 0.08, 0.03))
	b.add_theme_font_size_override("font_size", 18)


# The lobby in the title menu's style (Ted, Dec 11: "can we make it look nicer/fancier like the main menu?"): the
# themed panel with a gold inner frame and corner scrolls, its heading in the logo's lettering over a gold rule with
# the little halo-over-horns mark, and a soft vignette over the live map behind it (shown only while the panel is).
# Looks only: nothing is added to or moved in the panel's box, so every control and its path stay as they were.
static func dress_lobby(panel: PanelContainer, title: Label) -> void:
	if DisplayServer.get_name() == "headless":
		return
	panel.theme = menu_theme()
	title.add_theme_font_override("font", logo_font())
	title.add_theme_font_size_override("font_size", 46)
	title.add_theme_color_override("font_color", Color(1.0, 0.84, 0.48))
	title.add_theme_color_override("font_outline_color", Color(0.14, 0.05, 0.02))
	title.add_theme_constant_override("outline_size", 8)
	title.add_theme_color_override("font_shadow_color", Color(1.0, 0.5, 0.12, 0.35))
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 0)
	title.add_theme_constant_override("shadow_outline_size", 18)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	title.custom_minimum_size.y = 76
	var rule := Control.new()
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.set_anchors_preset(Control.PRESET_FULL_RECT)
	title.add_child(rule)
	rule.draw.connect(func(): _lobby_rule(rule))
	var frame := Control.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(frame)
	frame.draw.connect(func(): _lobby_frame(frame))
	var vig := TextureRect.new()
	var vg := Gradient.new()
	vg.set_color(0, Color(0.03, 0.01, 0.02, 0.05))
	vg.set_color(1, Color(0.03, 0.01, 0.02, 0.62))
	vg.set_offset(0, 0.35)
	var vt := GradientTexture2D.new()
	vt.gradient = vg
	vt.fill = GradientTexture2D.FILL_RADIAL
	vt.fill_from = Vector2(0.5, 0.5)
	vt.fill_to = Vector2(1.08, 1.08)
	vig.texture = vt
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.stretch_mode = TextureRect.STRETCH_SCALE
	vig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var host := panel.get_parent()
	host.add_child(vig)
	host.move_child(vig, panel.get_index())
	vig.visible = panel.visible
	panel.visibility_changed.connect(func(): vig.visible = panel.visible)


# Under the lobby's heading: gold rules running out from a tiny halo over a pair of horns.
static func _lobby_rule(c: Control) -> void:
	var y := c.size.y - 14.0
	var mid := c.size.x * 0.5
	var reach := minf(c.size.x * 0.42, 190.0)
	for s in [-1.0, 1.0]:
		var col := Color(1.0, 0.84, 0.5, 0.85) if s < 0 else Color(1.0, 0.55, 0.25, 0.85)
		c.draw_colored_polygon(PackedVector2Array([Vector2(mid + s * 22, y - 1.5), Vector2(mid + s * reach, y),
				Vector2(mid + s * 22, y + 1.5)]), col)
		var e := Vector2(mid + s * (reach + 6), y)
		c.draw_colored_polygon(PackedVector2Array([e + Vector2(-4, 0), e + Vector2(0, -4), e + Vector2(4, 0), e + Vector2(0, 4)]), col)
		c.draw_colored_polygon(PackedVector2Array([Vector2(mid + s * 3, y + 5), Vector2(mid + s * 13, y - 3),
				Vector2(mid + s * 9, y + 6)]), Color(1.0, 0.45, 0.15))
	c.draw_set_transform(Vector2(mid, y - 6), 0.0, Vector2(1, 0.35))
	c.draw_arc(Vector2.ZERO, 9.0, 0, TAU, 28, Color(1.0, 0.85, 0.45), 3.0, true)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# A thin gold frame inside the panel's edge, with a scroll curling at each corner.
static func _lobby_frame(c: Control) -> void:
	var r := Rect2(Vector2(7, 7), c.size - Vector2(14, 14))
	if r.size.x < 40 or r.size.y < 40:
		return
	var col := Color(1.0, 0.8, 0.45, 0.32)
	c.draw_rect(r.grow(-1), col, false, 1.0, true)
	for k in 4:
		var corner := Vector2(r.position.x if k % 2 == 0 else r.end.x, r.position.y if k < 2 else r.end.y)
		var sx := 1.0 if k % 2 == 0 else -1.0
		var sy := 1.0 if k < 2 else -1.0
		var pts := PackedVector2Array()
		for i in 25:
			var t := float(i) / 24.0
			var ang := t * PI * 1.6
			var rad := 11.0 * (1.0 - 0.6 * t)
			pts.append(corner + Vector2(sx, sy) * (Vector2(12, 12) + Vector2(-cos(ang), -sin(ang)) * rad))
		c.draw_polyline(pts, Color(1.0, 0.82, 0.48, 0.75), 2.0, true)
		c.draw_line(corner + Vector2(sx * 24, sy * 1), corner + Vector2(sx * 60, sy * 1), Color(1.0, 0.82, 0.48, 0.6), 2.0, true)
		c.draw_line(corner + Vector2(sx * 1, sy * 24), corner + Vector2(sx * 1, sy * 60), Color(1.0, 0.82, 0.48, 0.6), 2.0, true)
