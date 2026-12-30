# Heavenly world-border pieces (Ted, Dec 15: "Will you please add a few more border options - 2-3 for 'heavenly' borders
# and 2-3 for 'hellish' borders"; the hedges interest him most). The hellish three are world_border_hell.gd's.
#
# The same kind of piece as world_border.gd's (read its header): a ground kind (GroundBlock.HEAVEN_BORDERS, which are
# BORDERS and EDGINGS too) sized per axis, the longer of x and z the run, the shorter how thick, y how tall; stretched by
# Creative's pull tabs and turned at corners the same way; one collision box; built from a seed of its kind and size;
# the +z side (before the piece is turned) faces the map. parts() returns what world_border.gd's parts() does.
#
#   hedge_tall_blossom  a clipped tall hedge in flower: world_border.gd's trimmed hedge (the same profile and square-cut
#       ends, so it meets a plain tall hedge or another of itself end to end and at corners), in a fresher, softer green,
#       the newest shoots tipped pale gold, covered in clusters of small white five-petalled blossom (like a may hedge)
#       with a faint warm glow at each flower's heart, and petals fallen at its foot. Every cluster is a low dome whose rim
#       is sunk into the hedge's body; every shoot is rooted inside it (Ted: leaves must never float).
#   border_clouds       a bank of piled, billowing cumulus sitting on the ground, too thick to see through: sunlit tops
#       with a soft gold-white rim, cooler shade down in the folds. Its top rises and falls along the run and eases back to
#       the plain height near each end (as the cliff's does); the ends are pressed flat at the piece's end plane, so two
#       banks meet as one cloud. Solid geometry with an opaque shader: no cards, no alpha, nothing additive, so nothing can
#       show a square or a fog box (map_fx v0.9.3-v0.9.6).
#   border_pearly       a low pearly-white marble plinth wall with a moulded coping, tall gilded railings on it (a rail low
#       down, a frieze of gold rings each holding a pearl at the top, spear finials, a small halo every few bars and a
#       winged halo in the middle of each section), marble piers every 3 m or so with gilt caps, and white climbing roses
#       up a few of the sections. The end piers stand inside the piece's box, so two pieces meet as a double pier.
#
# Budget: STRUCTURE_TRIANGLES (40,000) per 12 m of run, like world_border.gd's. Leaf, blossom and petal cards are in
# CHUNK-metre MultiMeshes that fade out with distance (world_border.gd's _cards); the blossom clusters fade further out
# than the leaves (BLOSSOM_END: they are cheap and they are what says "in flower").
# Materials: the clouds have CLOUD_SHADER, the blossom clusters BLOSSOM_SHADER, everything solid on the railing SHADER
# (marble, gilt, pearl: a vertex colour's alpha says which, as in world_border.gd); leaves, roses and petals are flora.gd's.
# Colours are written as seen and turned linear once at the end. Patterns are in world metres (the plinth's coursing and
# the marble's veins carry on across a join). No instance uniforms, no particles.
extends RefCounted

const WB = preload("res://scripts/world_border.gd")
const Flora = preload("res://scripts/flora.gd")

const BLOSSOM_END := 75.0    # m: blossom clusters fade out from here (leaves at WB.DETAIL_END)

# What a railing surface is made of: a vertex colour's alpha = (mode + 0.5) / 16
const ASHLAR := 0     # marble in courses of blocks (the plinth wall, the piers' shafts)
const MARBLE := 1     # one piece of marble, no joints (mouldings, coping, caps)
const GILT := 2
const PEARL := 3

const GOLD := Color(0.96, 0.78, 0.4)          # as seen
const PEARL_C := Color(0.97, 0.95, 0.93)

# An integer hash (never the sin hash: lattice noise built on it breaks along cell edges, CLAUDE.md v0.9.4)
const NOISE := """
uint ih(uint x) {
	x ^= x >> 16u;
	x *= 0x7feb352du;
	x ^= x >> 15u;
	x *= 0x846ca68bu;
	x ^= x >> 16u;
	return x;
}
float h3(vec3 p) {
	uvec3 q = uvec3(ivec3(floor(p)) + ivec3(32768));
	return float(ih(q.x * 1597334677u ^ ih(q.y * 3812015801u ^ ih(q.z)))) / 4294967295.0;
}
float h2(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p)) + ivec2(32768));
	return float(ih(q.x * 1597334677u ^ ih(q.y))) / 4294967295.0;
}
float n3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y);
	float b = mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y);
	return mix(a, b, f.z);
}
float fbm3(vec3 p) {
	float s = 0.0; float a = 0.5;
	for (int i = 0; i < 4; i++) { s += a * n3(p); p = p * 2.03 + 17.1; a *= 0.5; }
	return s / 0.9375;
}
// relief from a height (metres) without tangents: the surface gradient
vec3 bumped(vec3 nrm, vec3 vtx, float hgt) {
	vec3 dpx = dFdx(vtx);
	vec3 dpy = dFdy(vtx);
	vec3 r1 = cross(dpy, nrm);
	vec3 r2 = cross(nrm, dpx);
	float det = dot(dpx, r1);
	if (abs(det) < 1e-14) { return nrm; }
	vec3 grad = sign(det) * (dFdx(hgt) * r1 + dFdy(hgt) * r2);
	return normalize(abs(det) * nrm - grad);
}
"""

# The railing's marble, gilt and pearl.
const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
varying vec3 wp;
varying vec3 wn;
varying flat vec3 fn;
varying float ly;
varying flat float bmode;   // (flat and +0.5: world_border.gd's speckle lesson)
""" + NOISE + """
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	fn = wn;
	ly = wp.y - MODEL_MATRIX[3].y;
	bmode = floor(COLOR.a * 16.0) + 0.5;
}

void fragment() {
	vec3 n = normalize(wn);
	float px = length(fwidth(wp)) * 0.7 + 1e-5;
	float fine = 1.0 - smoothstep(0.004, 0.025, px);   // fine relief fades before it gets under a pixel
	vec3 base = COLOR.rgb;
	vec3 col = base;
	vec3 emit = vec3(0.0);
	float hgt = 0.0;
	float rough = 0.3;
	float spec = 0.55;
	float metal = 0.0;
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 3.0);
	int m = int(bmode);
	if (m <= 1) {
		// pearly marble: a soft cloud in the stone, thin grey-blue veins (a few touched with gold), all in world metres
		float cloud = fbm3(wp * 1.3);
		col = base * (0.93 + 0.1 * cloud);
		float w = fbm3(wp * 0.55 + 4.0);
		float v = abs(fract(dot(wp, vec3(0.43, 0.29, 0.31)) * 0.75 + w * 2.6) - 0.5);
		float vw = 0.018 + 0.03 * n3(wp * 2.2 + 9.0);
		float vein = (1.0 - smoothstep(0.0, vw, v)) * smoothstep(0.35, 0.65, fbm3(wp * 0.8 + 1.7));
		vein *= 1.0 - smoothstep(0.01, 0.05, px);
		float goldv = step(0.62, n3(wp * 0.7 + 21.0));
		col = mix(col, mix(col * vec3(0.76, 0.79, 0.86), vec3(0.86, 0.72, 0.44), goldv * 0.7), vein * 0.55);
		// a pearl's sheen edge-on: rose on one side of the colour, blue-green on the other
		vec3 irid = 0.5 + 0.5 * cos(6.2832 * (ndv * 1.2 + vec3(0.0, 0.33, 0.67)));
		col = mix(col, col * (0.9 + 0.2 * irid), fres * 0.6);
		if (m == 0 && n.y < 0.7) {
			// courses of blocks, measured from the piece's foot and along the face in world metres (joints carry on across a join)
			vec2 hz = vec2(-fn.z, fn.x);
			hz = length(hz) > 0.001 ? normalize(hz) : vec2(1.0, 0.0);
			float u = UV2.y > 0.5 ? UV2.x : dot(wp.xz, hz);   // (a bent run: metres along it, run_bend.gd)
			float ch = 0.24;
			float row = floor(ly / ch);
			float bw = 0.62 + 0.3 * h2(vec2(row, 3.7));
			float xs = u / bw + h2(vec2(row, 8.1)) * 7.0;
			vec2 f = vec2(fract(xs) * bw, fract(ly / ch) * ch);
			float edge = min(min(f.x, bw - f.x), min(f.y, ch - f.y));
			float joint = smoothstep(0.002, 0.007, edge);
			float id = h2(vec2(floor(xs), row) + 0.37);
			col *= 0.97 + 0.06 * id;
			col = mix(col * 0.8, col, mix(1.0, joint, fine));
			hgt = joint * 0.002 * fine;
		}
		rough = 0.26;
		spec = 0.6;
	} else if (m == 2) {
		// gilt: polished gold; its reflection faked from which way it faces (cloud_houses' gilt), a faint burnish
		vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		float sky = smoothstep(-0.3, 0.6, r.y);
		vec3 env = mix(vec3(0.3, 0.25, 0.18), vec3(1.15, 1.1, 1.0), sky);
		col = base * (0.94 + 0.1 * mix(0.5, n3(wp * 23.0), fine));
		emit = pow(max(col, vec3(0.0)), vec3(2.2)) * env * 0.3;
		col *= 0.74;   // (as seen; 0.55 once linear)
		metal = 0.4;
		rough = 0.24;
		spec = 0.8;
	} else {
		// pearl: milky, a soft rainbow sheen at its edge, a little light of its own
		vec3 irid = 0.5 + 0.5 * cos(6.2832 * (ndv * 1.6 + vec3(0.0, 0.33, 0.67)));
		col = base * (0.95 + 0.05 * n3(wp * 60.0));
		col = mix(col, col * (0.82 + 0.3 * irid), 0.2 + 0.5 * fres);
		emit = pow(max(col, vec3(0.0)), vec3(2.2)) * 0.05;
		rough = 0.16;
		spec = 0.7;
	}
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	EMISSION = emit;
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	if (hgt != 0.0) { NORMAL = bumped(NORMAL, VERTEX, hgt); }
}
"""

# The cloud bank. COLOR: the tint (as seen) and, in alpha, how open that spot is (1 out in the light, 0 deep in a fold
# between billows). Opaque: no alpha, nothing additive, no cards. The noise is broad (half a metre and up) so nothing fine
# shimmers; the finer billowing fades with distance.
const CLOUD_SHADER := """
shader_type spatial;
render_mode specular_disabled, cull_back, shadows_disabled, ambient_light_disabled;
// (the sky's light on it is the drifting clouds' own, cloud_bank.gd: the two look alike at every hour)
global uniform vec3 cloud_sky;
// (shadows_disabled: it still casts its shadow on the map, but doesn't take its own: the billows' shadows on each other
// came out as jagged steps on the round surfaces)
// The light and shade are mostly the cloud's own, from its shape (which way a spot faces, how high it is, how deep in a
// fold: COLOR.a), so it reads as a lit cumulus under any sky; light() adds the sun's warmth on the side facing it and a
// silver-gold lining on edges with the sun behind them.
varying vec3 wp;
varying vec3 wn;
varying float my;
""" + NOISE + """
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	my = VERTEX.y;
}
// The small round puffs the billows are heaped with (they sit at places in the world: one pattern along a whole row of banks).
// xyz: which way out of its own puff this spot lies, 0 in its middle to about 1 where it meets the next; w: how near that is
vec4 puffs(vec3 p) {
	vec3 i = floor(p - 0.5);
	vec3 off = vec3(0.0);
	float all = 0.0004;
	float most = 0.0;
	for (int k = 0; k < 8; k++) {
		vec3 c = i + vec3(float(k & 1), float((k >> 1) & 1), float((k >> 2) & 1));
		uvec3 q = uvec3(ivec3(c) + ivec3(32768));
		uint h = ih(q.x * 1597334677u ^ ih(q.y * 3812015801u ^ ih(q.z)));
		vec3 d = p - c - 0.27 - 0.46 * vec3(float(h & 1023u), float((h >> 10u) & 1023u), float((h >> 20u) & 1023u)) / 1023.0;
		float w = max(1.0 - dot(d, d) / 0.6, 0.0);      // (0 before the ring of cells not asked about begins)
		w *= w;
		off += d * w;
		all += w;
		most = max(most, w);
	}
	return vec4(off / all / 0.55, 1.0 - most / all);
}
// (turned off the axes: square to them the puffs lay in level rows)
const mat3 TURN1 = mat3(vec3(0.7071, 0.4082, 0.5774), vec3(-0.7071, 0.4082, 0.5774), vec3(0.0, -0.8165, 0.5774));
const mat3 TURN2 = mat3(vec3(0.3511, -0.7071, 0.6139), vec3(0.7979, 0.5792, 0.1674), vec3(-0.4900, 0.4056, 0.7713));

void fragment() {
	vec3 n = normalize(wn);
	// soft swells over the billows, and small puffs on their upper sides only. All of it lies down toward the silhouette:
	// a cloud's edge is light, not relief. (Many small lumps of one size with a crease round each read as crumpled paper)
	vec3 at = wp + 0.18 * vec3(sin(wp.y * 1.7 + wp.z), sin(wp.z * 1.5 + 2.0), sin(wp.x * 1.6 + wp.y * 0.7));
	vec4 p1 = puffs(TURN1 * at / 2.1);
	vec4 p2 = puffs(TURN2 * at / 0.85 + 9.3);
	float near = 1.0 - smoothstep(0.04, 0.2, length(fwidth(wp)));      // (the small ones are left out once they are a few dots across)
	float faces = smoothstep(0.1, 0.75, dot(normalize(NORMAL), VIEW));
	near *= smoothstep(0.05, 0.7, n.y) * faces;
	vec3 swell = (transpose(TURN1) * p1.xyz) * 0.24 * faces + (transpose(TURN2) * p2.xyz) * 0.2 * near;
	n = normalize(n + swell - n * dot(swell, n));
	float fold = smoothstep(0.2, 0.75, p1.w) * 0.7 * faces + smoothstep(0.2, 0.75, p2.w) * 0.3 * near;
	float open = clamp(COLOR.a, 0.0, 1.0) * (1.0 - 0.12 * fold);
	float broad = n3(wp * 0.33) * 0.6 + n3(wp * 0.8 + 5.0) * 0.4;
	float top = smoothstep(-0.75, 0.7, n.y);          // tops and sides face the sky; undersides do not
	float rise = smoothstep(0.5, 3.0, my);            // the flat base sits in its own shade
	float lit = smoothstep(0.05, 0.9, clamp(0.08 + 0.92 * top + 0.25 * (broad - 0.5), 0.0, 1.0) * mix(0.38, 1.0, smoothstep(0.0, 0.9, open)) * mix(0.55, 1.0, rise));
	vec3 shade = vec3(0.63, 0.735, 0.92);             // light blue underneath and in the folds
	vec3 mid = vec3(0.82, 0.875, 0.965);
	vec3 sun = vec3(0.985, 0.965, 0.925);               // warm white on the tops
	vec3 col = lit < 0.5 ? mix(shade, mid, lit * 2.0) : mix(mid, sun, lit * 2.0 - 1.0);
	// the foot dissolves into a pale ground mist
	float mist = (1.0 - smoothstep(0.0, 0.75, my)) * (0.6 + 0.4 * n3(wp * vec3(0.5, 1.6, 0.5) + 17.0));
	col = mix(col, vec3(0.85, 0.87, 0.93), mist * 0.75);
	col *= COLOR.rgb;
	vec3 lin = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	ALBEDO = lin * 0.8;
	BACKLIGHT = lin * 0.12;
	ROUGHNESS = 1.0;
	// (a cloud has no hard rim: where it turns away from you it thins into the light behind it)
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 2.0);
	ALBEDO = mix(ALBEDO, vec3(0.86, 0.89, 0.93), rim * 0.6);
	EMISSION = ALBEDO * cloud_sky * (0.85 + 0.3 * rim);
	NORMAL = normalize((VIEW_MATRIX * vec4(n + vec3(0.0, 0.3, 0.0), 0.0)).xyz);      // (leaning up: light is scattered into its undersides too)
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float wrap = clamp((ndl + 0.62) / 1.62, 0.0, 1.0);      // (light finds its way round and through a cloud: its far side is never dark)
	vec3 warm = mix(vec3(0.86, 0.91, 1.0), vec3(1.0, 0.97, 0.91), wrap);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * (0.14 + 0.86 * wrap * (0.45 + 0.55 * wrap)) * warm * 0.7 / PI;
	// silver-gold lining: edges turning away from you, brightest with the sun behind them
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float behind = clamp(dot(LIGHT, -VIEW) * 0.6 + 0.4, 0.0, 1.0);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * edge * behind * clamp(ndl + 0.6, 0.0, 1.0) * vec3(1.0, 0.87, 0.64) * 0.8 / PI;
}
"""

# A cluster of small white blossom on a low dome (UV 0..1 across it). COLOR: the petals' tint (the instance's) and, in
# alpha, a number of its own (which florets, how big, which are buds). Five rounded petals round a green-gold heart with
# gold stamens; the heart gives a faint warm light (under the glow threshold: it never blooms). Cut out by discard
# (opaque, no blending); far off the petals' notches fill in so the florets stay solid rather than sparkle.
const BLOSSOM_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
varying flat float seed;
""" + NOISE + """
void vertex() {
	seed = COLOR.a;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float far = smoothstep(0.1, 0.4, fwidth(p.x));   // (a cluster under ~20 px across: the florets merge, no sparkle)
	float sd = floor(seed * 997.0);
	float best = -1.0;
	vec2 bd = vec2(0.0);
	float br = 0.0;
	float bud = 0.0;
	float bsize = 1.0;
	float bk = 0.0;
	// up to eight florets: a ring of seven, then one in the middle on top
	for (int k = 0; k < 8; k++) {
		float fk = float(k);
		vec2 c;
		float rad;
		if (k < 7) {
			if (h2(vec2(sd, fk + 40.0)) < 0.12) { continue; }   // (a gap in the ring now and then)
			float a = 6.2832 * fk / 7.0 + h2(vec2(sd, 3.0)) * 6.2832 + (h2(vec2(sd, fk)) - 0.5) * 0.5;
			c = vec2(cos(a), sin(a)) * (0.5 + 0.12 * h2(vec2(sd, fk + 9.0)));
			rad = 0.3 + 0.08 * h2(vec2(sd, fk + 17.0));
		} else {
			c = (vec2(h2(vec2(sd, 51.0)), h2(vec2(sd, 52.0))) - 0.5) * 0.15;
			rad = 0.34;
		}
		float isbud = step(h2(vec2(sd, fk + 23.0)), 0.18);
		vec2 d = (p - c) / rad;
		float r = length(d);
		if (r > 1.1) { continue; }
		float ang = atan(d.y, d.x) + h2(vec2(sd, fk + 31.0)) * 6.2832;
		float lobe = pow(abs(cos(ang * 2.5)), 0.55);
		float outline = mix(mix(0.58, 0.97, lobe), 0.92, far);
		if (isbud > 0.5) { outline = 0.52; }
		float inside = outline - r;
		if (inside > 0.0) {
			best = inside;
			bd = d;
			br = r;
			bud = isbud;
			bsize = rad;
			bk = fk;
		}
	}
	if (best < 0.0) { discard; }
	vec3 tint = COLOR.rgb;
	vec3 col;
	vec3 emit = vec3(0.0);
	float hgt = 0.0;
	if (bud > 0.5) {
		// a bud: a closed white ball, blushed, shaded round
		float sh = sqrt(max(1.0 - pow(br / 0.52, 2.0), 0.0));
		col = mix(vec3(0.93, 0.84, 0.82), vec3(1.0, 0.98, 0.95), sh) * tint;
		hgt = sh * 0.004 * bsize;
	} else {
		float ang = atan(bd.y, bd.x);
		// petals: white, cupped a little darker toward the heart, faint veins running out
		float vein = 0.5 + 0.5 * cos(ang * 22.0);
		col = tint * (0.82 + 0.18 * smoothstep(0.2, 0.75, br)) * (0.96 + 0.04 * vein);
		hgt = br * br * 0.003 * bsize;
		// the heart: green-gold, a ring of gold-tipped stamens round it
		float heart = 1.0 - smoothstep(0.17, 0.24, br);
		col = mix(col, vec3(0.78, 0.8, 0.42), heart);
		float st = (1.0 - smoothstep(0.035, 0.07, length(vec2(br - 0.33, (fract(ang / 6.2832 * 14.0 + 0.5) - 0.5) * 2.07))));
		st *= 1.0 - far;
		col = mix(col, vec3(0.98, 0.78, 0.3), st);
		hgt += st * 0.0015 * bsize;
		// the warm light at its heart (as seen, then linear; at most ~0.3 linear: well under the glow threshold)
		float glow = (1.0 - smoothstep(0.0, 0.42, br)) * (0.75 + 0.25 * h2(vec2(sd, bk + 61.0)));
		emit = pow(vec3(1.0, 0.8, 0.46), vec3(2.2)) * glow * 0.3;
	}
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	EMISSION = emit;
	ROUGHNESS = 0.55;
	SPECULAR = 0.3;
	BACKLIGHT = ALBEDO * 0.55;
	if (!FRONT_FACING) { ALBEDO *= 0.6; }
	NORMAL = bumped(NORMAL, VERTEX, hgt);
}
"""

static var _mats := {}
static var _meshes := {}


static func _material(key: String, code: String) -> ShaderMaterial:
	if not _mats.has(key):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(code)
		var mat := ShaderMaterial.new()
		mat.shader = sh
		_mats[key] = mat
	return _mats[key]


static func material() -> ShaderMaterial:
	return _material("solid", SHADER)


static func cloud_material() -> ShaderMaterial:
	load("res://scripts/cloud_bank.gd").globals()   # (`cloud_sky`)
	return _material("cloud", CLOUD_SHADER)


static func blossom_material() -> ShaderMaterial:
	return _material("blossom", BLOSSOM_SHADER)


static func m(c: Color, mode: int) -> Color:
	return Color(c.r, c.g, c.b, (float(mode) + 0.5) / 16.0)


static func parts(kind: String, len: float, tall: float, thick: float, base: Color, own: bool, rng: RandomNumberGenerator, q: int, turn: Basis, shadow: int) -> Array:
	thick = minf(thick, 40.0)
	match kind:
		"border_clouds":
			return _clouds(len, tall, thick, base, rng, q, turn, shadow)
		"border_pearly":
			return _pearly(len, tall, thick, base, own, rng, q, turn, shadow)
	return _hedge(len, tall, thick, base, rng, q, turn, shadow)


# ---------------------------------------------------------------- the tall hedge in blossom

# world_border.gd's trimmed tall hedge (the same profile, rounded shoulders and square-cut ends, so the two kinds meet
# cleanly), dressed in flower. Its body and shoots are built the same way here because the blossom needs the body's
# grid to root in.
static func _hedge(len: float, tall: float, thick: float, base: Color, rng: RandomNumberGenerator, q: int, turn: Basis, shadow: int) -> Array:
	var out := []
	var CP: GDScript = load("res://scripts/classic_props.gd")
	var w := thick * 0.5
	var r := minf(0.16, minf(w * 0.45, tall * 0.3))
	var batter := minf(0.06, 0.06 * tall / maxf(thick, 0.3))
	var noise := FastNoiseLite.new()
	noise.seed = rng.randi()
	noise.frequency = 1.0
	var lump_a := 0.013
	# the profile across the hedge (z, y) with its outward normals, foot to foot over the top
	var prof := []
	var wt := w * (1.0 - batter)
	var side_n := maxi(2, ceili((tall - r) / 0.3))
	var side_nrm := Vector2(-1.0, batter * w / tall).normalized()
	for i in side_n:
		var y := (tall - r) * i / side_n
		prof.append([Vector2(-lerpf(w, wt, y / tall), y), side_nrm])
	for i in 4:
		var a := PI - PI * 0.5 * i / 3.0
		prof.append([Vector2(-(wt - r) + cos(a) * r, tall - r + sin(a) * r), Vector2(cos(a), sin(a))])
	var top_n := maxi(1, ceili(2.0 * (wt - r) / 0.3))
	for i in range(1, top_n):
		prof.append([Vector2(-(wt - r) + 2.0 * (wt - r) * i / top_n, tall), Vector2(0, 1)])
	for i in 4:
		var a := PI * 0.5 - PI * 0.5 * i / 3.0
		prof.append([Vector2((wt - r) + cos(a) * r, tall - r + sin(a) * r), Vector2(cos(a), sin(a))])
	for i in range(side_n - 1, -1, -1):
		var y := (tall - r) * i / side_n
		prof.append([Vector2(lerpf(w, wt, y / tall), y), Vector2(-side_nrm.x, side_nrm.y)])
	var np := prof.size()
	var ec := minf(0.018, r * 0.2)
	var xs := [-len * 0.5]
	var inner_n := maxi(2, ceili((len - ec * 2.0) / 0.1))
	for i in inner_n + 1:
		xs.append(-len * 0.5 + ec + (len - ec * 2.0) * i / inner_n)
	xs.append(len * 0.5)
	var nr := xs.size()
	var grid := []
	var fresh := []   # [ring][k]: how much new growth there is (0..1): a lighter green, more gold tips, more blossom
	var grow_n := FastNoiseLite.new()
	grow_n.seed = noise.seed + 11
	grow_n.frequency = 0.6
	for ri in nr:
		var x: float = xs[ri]
		var pin := ec if (ri == 0 or ri == nr - 1) else 0.0
		var row := []
		var frow := []
		for k in np:
			var p: Vector2 = prof[k][0]
			var pn: Vector2 = prof[k][1]
			var off := 0.0
			if p.y > 0.001:
				off = lump_a * noise.get_noise_3d(x * 3.2, p.y * 3.2, p.x * 2.0)
				off += 0.006 * noise.get_noise_3d(x * 11.0, p.y * 11.0, p.x * 11.0 + 40.0)
			var v := Vector3(x, p.y + pn.y * off, p.x + pn.x * off)
			if pin > 0.0:
				v.z -= signf(v.z) * pin * smoothstep(0.0, 0.2, v.y)
				v.y -= pin * 0.6 * smoothstep(tall - r, tall, v.y)
			row.append(v)
			frow.append(clampf(0.5 + 0.9 * grow_n.get_noise_2d(x, p.y * 1.5 + p.x), 0.0, 1.0))
		grid.append(row)
		fresh.append(frow)
	var nrm := []
	for ri in nr:
		var row := []
		for k in np:
			var a: Vector3 = grid[mini(ri + 1, nr - 1)][k] - grid[maxi(ri - 1, 0)][k]
			var b: Vector3 = grid[ri][mini(k + 1, np - 1)] - grid[ri][maxi(k - 1, 0)]
			var nn := b.cross(a).normalized()
			var want := Vector3(0, (prof[k][1] as Vector2).y, (prof[k][1] as Vector2).x)
			if nn.dot(want) < 0.0:
				nn = -nn
			if nn == Vector3.ZERO:
				nn = want
			row.append(nn)
		nrm.append(row)
	var body_c := base.darkened(0.2)
	var young_c := base.lerp(Color(0.5, 0.62, 0.3), 0.4).darkened(0.1)
	var g := WB.G.new()
	for ri in nr - 1:
		for k in np - 1:
			var ix := [[ri, k], [ri, k + 1], [ri + 1, k + 1], [ri + 1, k]]
			var pts := []
			var ns := []
			var cs := []
			for c in ix:
				pts.append(grid[c[0]][c[1]])
				ns.append(nrm[c[0]][c[1]])
				cs.append(body_c.lerp(young_c, fresh[c[0]][c[1]] * 0.6))
			var face: Vector3 = (ns[0] as Vector3) + (ns[2] as Vector3)
			g.tri(pts[0], pts[1], pts[2], ns[0], ns[1], ns[2], cs[0], cs[1], cs[2], face)
			g.tri(pts[0], pts[2], pts[3], ns[0], ns[2], ns[3], cs[0], cs[2], cs[3], face)
	for ri in [0, nr - 1]:
		var sx := -1.0 if ri == 0 else 1.0
		var mid := Vector3(sx * len * 0.5, tall * 0.5, 0.0)
		var fnn := Vector3(sx, 0, 0)
		for k in np - 1:
			var a: Vector3 = grid[ri][k]
			var b: Vector3 = grid[ri][k + 1]
			g.tri(a, b, mid, (fnn * 2.0 + nrm[ri][k]).normalized(), (fnn * 2.0 + nrm[ri][k + 1]).normalized(), fnn, body_c, body_c, body_c, fnn)
		g.flat(grid[ri][0], grid[ri][np - 1], mid, body_c, fnn)
	WB._underside(g, grid, body_c)
	out.append([g.mesh(), CP.clump_mat(0.22, true), shadow, Transform3D(turn, Vector3.ZERO)])
	# a spot on the body picked by area: [where, normal, how fresh]; the ends' faces too, by their share
	var seg_len := []
	var total := 0.0
	for k in np - 1:
		total += ((prof[k + 1][0] as Vector2) - (prof[k][0] as Vector2)).length()
		seg_len.append(total)
	var area := len * total + 2.0 * thick * tall * 0.9
	var end_share := (2.0 * thick * tall * 0.9) / area
	var spot := func() -> Array:
		if rng.randf() < end_share:
			var sx := -1.0 if rng.randf() < 0.5 else 1.0
			var ri := 0 if sx < 0.0 else nr - 1
			var k := rng.randi_range(1, np - 3)
			var p: Vector3 = (grid[ri][k] as Vector3).lerp(grid[ri][k + 1], rng.randf())
			return [p.lerp(Vector3(sx * len * 0.5, tall * 0.5, 0.0), rng.randf() * 0.85), Vector3(sx, 0.15, 0.0).normalized(), fresh[ri][k]]
		var ri := rng.randi_range(0, nr - 2)
		var s := rng.randf() * total
		var k := 0
		while k < np - 2 and s > seg_len[k]:
			k += 1
		var t := rng.randf()
		var t2 := rng.randf()
		var a: Vector3 = (grid[ri][k] as Vector3).lerp(grid[ri][k + 1], t)
		var b: Vector3 = (grid[ri + 1][k] as Vector3).lerp(grid[ri + 1][k + 1], t)
		var nn: Vector3 = ((nrm[ri][k] as Vector3).lerp(nrm[ri][k + 1], t)).lerp((nrm[ri + 1][k] as Vector3).lerp(nrm[ri + 1][k + 1], t), t2).normalized()
		return [a.lerp(b, t2), nn, lerpf(fresh[ri][k], fresh[ri + 1][k], t2)]
	# shoots, rooted inside the body and lying along it; the freshest tipped pale gold
	var per_m2 := 110.0 * (0.4 if q == 0 else 1.0)
	var count := mini(int(area * per_m2), int(len * 600.0) + 360)
	var greens := [base, base.lightened(0.14), base.darkened(0.12), base.lerp(Color(0.52, 0.66, 0.28), 0.35), base.lerp(Color(0.2, 0.4, 0.18), 0.3)]
	var xf := []
	var cols := []
	var gxf := []
	var gcols := []
	for i in count:
		var sp: Array = spot.call()
		var at: Vector3 = sp[0]
		var nn: Vector3 = sp[1]
		var fr: float = sp[2]
		if at.y < 0.04:
			continue
		if rng.randf() < 0.1 + 0.28 * fr:
			# new growth: a little longer, standing out a little more, its last leaves pale gold
			gxf.append(WB._shoot_on(at, nn, rng, rng.randf_range(0.3, 0.6), rng.randf_range(0.95, 1.25), rng.randf_range(0.015, 0.03)))
			var v := rng.randf_range(0.88, 1.08)
			gcols.append(Color(v, v * rng.randf_range(0.97, 1.02), v * rng.randf_range(0.92, 1.0)))
			continue
		xf.append(WB._shoot_on(at, nn, rng, rng.randf_range(0.15, 0.45), rng.randf_range(0.8, 1.2), rng.randf_range(0.015, 0.035)))
		var c: Color = greens[rng.randi() % greens.size()]
		c = c.darkened(rng.randf_range(0.0, 0.12)).lightened(0.1 * maxf(nn.y, 0.0) + 0.08 * fr)
		cols.append(c)
	WB._cards(out, Flora.shoot(0.11), Flora.material(), shadow, xf, cols, len, turn)
	WB._cards(out, _gold_shoot(), Flora.material(), shadow, gxf, gcols, len, turn)
	# blossom: clusters all over, thicker where the hedge is in fresh growth; each a low dome sunk into the body at its rim
	var bxf := []
	var bcols := []
	var tints := [Color(1.0, 1.0, 0.98), Color(0.99, 0.97, 0.93), Color(1.0, 0.95, 0.94), Color(0.97, 0.97, 1.0)]
	var nb := mini(int(area * (20.0 if q > 0 else 9.0)), int(len * 100.0) + 40)   # (capped: a squat, wide one has a big top)
	for i in nb:
		var sp: Array = spot.call()
		var at: Vector3 = sp[0]
		var nn: Vector3 = sp[1]
		var fr: float = sp[2]
		if at.y < 0.25 or rng.randf() > 0.35 + 0.65 * fr:
			continue
		var tang := nn.cross(Vector3.UP if absf(nn.y) < 0.8 else Vector3.RIGHT).normalized().rotated(nn, rng.randf() * TAU)
		var sc := rng.randf_range(0.13, 0.2)
		var bas := Basis(tang, nn.cross(tang), nn).scaled(Vector3(sc, sc, sc * rng.randf_range(0.8, 1.2)))
		bxf.append(Transform3D(bas, at - nn * 0.014))
		var tc: Color = tints[rng.randi() % tints.size()]
		bcols.append(Color(tc.r, tc.g, tc.b, rng.randf()))
	_cards_far(out, _blossom_dome(), blossom_material(), shadow, bxf, bcols, len, turn, BLOSSOM_END)
	# petals fallen at its foot, both sides, thickest close in
	var pxf := []
	var pcols := []
	var npet := int(len * (16.0 if q == 0 else 40.0))
	for i in npet:
		var zs := -1.0 if rng.randf() < 0.5 else 1.0
		var at := Vector3(rng.randf_range(-len * 0.5 + 0.02, len * 0.5 - 0.02), 0.004 + rng.randf() * 0.006, zs * (w + 0.01 + pow(rng.randf(), 2.2) * 0.55))
		var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, -PI * 0.5 + rng.randf_range(-0.2, 0.2))
		pxf.append(Transform3D(b.scaled(Vector3.ONE * rng.randf_range(0.011, 0.017)), at))
		var tc: Color = tints[rng.randi() % tints.size()]
		pcols.append(tc.darkened(rng.randf_range(0.0, 0.12)))
	WB._cards(out, _petal(), Flora.material(), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, pxf, pcols, len, turn)
	return out


# world_border.gd's _cards with its own fade-out distance
static func _cards_far(out: Array, mesh: Mesh, mat: Material, shadow: int, xf: Array, cols: Array, len: float, turn: Basis, end: float) -> void:
	var from := out.size()
	WB._cards(out, mesh, mat, shadow, xf, cols, len, turn)
	for i in range(from, out.size()):
		(out[i] as Array)[3] = end


# A shoot of new growth (flora.gd's shoot card, kind 4), green at the twig and the older leaves, pale gold at the tip.
static func _gold_shoot() -> ArrayMesh:
	return Flora.cached("hb_gold_shoot", func(b: Flora.Bag) -> void:
		b.sway = 1.6
		var len := 0.12
		# (through a light, fresh green to a pale cream-gold: a straight mix of the two went through khaki and read as dead leaves)
		var rows := [[0.0, Color(0.36, 0.53, 0.25)], [0.5, Color(0.6, 0.76, 0.34)], [1.0, Color(1.0, 0.95, 0.66)]]
		var ids := []
		for rw in rows:
			var t: float = rw[0]
			var c: Color = rw[1]
			ids.append([b.put(Vector3(-len * 0.5, t * len, 0), Vector3.BACK, c, Vector2(8.0, t), b.sway * t),
					b.put(Vector3(len * 0.5, t * len, 0), Vector3.BACK, c, Vector2(9.0, t), b.sway * t)])
		for i in 2:
			b.tri(ids[i][0], ids[i][1], ids[i + 1][1])
			b.tri(ids[i][0], ids[i + 1][1], ids[i + 1][0]))


# A fallen petal (flora.gd's rounded petal, kind 2), 1 long, lying in its own xy plane facing +z.
static func _petal() -> ArrayMesh:
	return Flora.cached("hb_petal", func(b: Flora.Bag) -> void:
		b.leaf(Vector3.ZERO, Vector3.UP, Vector3.BACK, 1.0, 0.9, 2, Color(0.9, 0.88, 0.85), Color(1.0, 1.0, 1.0), 1, 0.0, 0.3, 1))


# A blossom cluster's dome: 1 across in x and y, its rim at z 0 and its middle 0.28 up, facing +z. 3 x 3 corners.
static func _blossom_dome() -> ArrayMesh:
	if _meshes.has("dome"):
		return _meshes["dome"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := []
	for j in 3:
		for i in 3:
			var u := i / 2.0
			var v := j / 2.0
			var x := u - 0.5
			var y := v - 0.5
			var hgt := 0.28 * (1.0 - minf(1.0, (x * x + y * y) * 2.0))
			pts.append([Vector3(x, y, hgt), Vector2(u, v), Vector3(x * 0.9, y * 0.9, 1.0).normalized()])
	for j in 2:
		for i in 2:
			var a: int = j * 3 + i
			for t in [[a, a + 1, a + 4], [a, a + 4, a + 3]]:
				# (front faces wind clockwise seen from +z)
				for k in [t[0], t[2], t[1]]:
					st.set_color(Color.WHITE)
					st.set_uv(pts[k][1])
					st.set_normal(pts[k][2])
					st.add_vertex(pts[k][0])
	_meshes["dome"] = st.commit()
	return _meshes["dome"]


# ---------------------------------------------------------------- the cloud bank

# A distance field (CloudField: a plain core loaf, round billows joined to it and each other with a smooth minimum, a
# flat base) drawn as one smooth skin by surface nets on a grid of about 0.2 m, its normals taken from the field's
# gradient: no facets, soft folds where billows meet, overhangs where they bulge. Big heads tower to different heights
# along the top (some well above the nominal height, some dipping; a tall one stands on a second billow), broad swells
# over the faces, middling billows on the big ones' shoulders and small ones on those, so the eye reads a few big masses
# first. Every random billow keeps clear of the end planes, so near the ends only the core and the end billows are left:
# the same few billows, centred on each end plane, in every bank of this height and thickness, so two banks meet in one
# billow. Past each end plane the field is pulled in: a free end closes in a rounded cumulus end, and at a join that cap
# lies inside the next bank. Each corner's alpha says how open it is (deep folds are shaded deeper). A bank's mesh is
# kept per size (`_cloud_cache`): building one takes about a second.
static var _cloud_cache := {}


class CloudField:
	var sph := PackedFloat32Array()   # per billow: cx, cy, cz, r, ky (vertical squash), k (blend)
	var cells: Array = []             # a PackedInt32Array of billows per 1 m (x, y) cell
	var cx0 := 0.0
	var cy0 := 0.0
	var ncx := 1
	var ncy := 1
	var w0 := 1.0      # the core loaf in (z, y): half width, middle, half height, corner radius
	var cyc := 1.0
	var chh := 1.0
	var rr := 0.5
	var e := 6.0       # the end planes, x = +-e
	var pull := true   # (off: the field without the pull past the end planes)
	var bk := 0.3      # how soft the base's edge is

	func add(c: Vector3, r: float, ky: float, k: float) -> void:
		sph.append_array([c.x, c.y, c.z, r, ky, k])

	func count() -> int:
		return sph.size() / 6

	func bucket(x0: float, x1: float, y0: float, y1: float, pad: float) -> void:
		cx0 = floorf(x0) - 1.0
		cy0 = floorf(y0) - 1.0
		ncx = int(ceilf(x1 - cx0)) + 2
		ncy = int(ceilf(y1 - cy0)) + 2
		cells.resize(ncx * ncy)
		for i in cells.size():
			cells[i] = PackedInt32Array()
		for s in count():
			var o := s * 6
			var reach: float = sph[o + 3] + sph[o + 5] + pad
			var ya: float = reach / sph[o + 4]
			for ix in range(maxi(0, int(floorf(sph[o] - reach - cx0))), mini(ncx - 1, int(floorf(sph[o] + reach - cx0))) + 1):
				for iy in range(maxi(0, int(floorf(sph[o + 1] - ya - cy0))), mini(ncy - 1, int(floorf(sph[o + 1] + ya - cy0))) + 1):
					var lst: PackedInt32Array = cells[ix + ncx * iy]
					lst.append(s)
					cells[ix + ncx * iy] = lst

	var puff: FastNoiseLite        # (Dec 24: soft swells on the billows, so none is a plain ball)
	var puff_a := 0.0

	func at(x: float, y: float, z: float) -> float:
		var qz := absf(z) - (w0 - rr)
		var qy := absf(y - cyc) - (chh - rr)
		var mz := maxf(qz, 0.0)
		var my := maxf(qy, 0.0)
		var d := sqrt(mz * mz + my * my) + minf(maxf(qz, qy), 0.0) - rr
		var ix := int(floorf(x - cx0))
		var iy := int(floorf(y - cy0))
		if ix >= 0 and ix < ncx and iy >= 0 and iy < ncy:
			var lst: PackedInt32Array = cells[ix + ncx * iy]
			for s in lst:
				var o := s * 6
				var dx := x - sph[o]
				var dy := (y - sph[o + 1]) * sph[o + 4]
				var dz := z - sph[o + 2]
				var ds := sqrt(dx * dx + dy * dy + dz * dz) - sph[o + 3]
				var k: float = sph[o + 5]
				var hh := maxf(k - absf(d - ds), 0.0) / k
				d = minf(d, ds) - hh * hh * k * 0.25
		# the flat base: a smooth maximum with the ground's plane
		var hb := maxf(bk - absf(d + y), 0.0) / bk
		d = maxf(d, -y) + hb * hb * bk * 0.25
		if puff_a > 0.0 and absf(d) < 1.2:
			# (measured from the nearer end, so two banks that meet carry one pattern on across the join; the two answers melt
			# into each other round a bank's middle)
			var w := smoothstep(-1.4, 1.4, x)
			var c := 0.0
			if w < 1.0:
				c += (1.0 - w) * _heap(x + e, y, z)
			if w > 0.0:
				c += w * _heap(x - e, y, z)
			d -= puff_a * (c - 0.4) * smoothstep(-0.2, 0.7, y)
		# past the end planes, pulled in
		var t := absf(x) - e if pull else 0.0
		if t > 0.0:
			d += t * (0.3 + 0.8 * t)
		return d

	# How high a swell stands here, 0 between two to 1 on its crown (level at both, so no crease runs between them).
	func _heap(x: float, y: float, z: float) -> float:
		var f := minf((puff.get_noise_3d(x, y, z) + 1.0) * 1.2, 1.0)
		var v := 1.0 - f * f
		return v * v * (3.0 - 2.0 * v)


static func _clouds(len: float, tall: float, thick: float, base: Color, rng: RandomNumberGenerator, q: int, turn: Basis, shadow: int) -> Array:
	var key := "%.3f|%.3f|%.3f|%d|%s" % [len, tall, thick, q, base.to_html()]
	var mesh: ArrayMesh = _cloud_cache.get(key)
	if mesh == null:
		mesh = _cloud_mesh(len, tall, thick, base, rng, q)
		if _cloud_cache.size() >= 24:
			_cloud_cache.clear()
		_cloud_cache[key] = mesh
	return [[mesh, cloud_material(), shadow, Transform3D(turn, Vector3.ZERO)]]


static func _cloud_mesh(len: float, tall: float, thick: float, base: Color, rng: RandomNumberGenerator, q: int) -> ArrayMesh:
	var hz := thick * 0.5
	var e := len * 0.5
	var sz := clampf(minf(thick, tall * 0.7) / 5.0, 0.25, 1.6)    # (billows scale with the bank)
	var F := CloudField.new()
	F.e = e
	F.w0 = hz * 0.62
	var core_top := tall * 0.55
	F.cyc = (core_top - 0.3) * 0.5
	F.chh = (core_top + 0.3) * 0.5
	F.rr = minf(F.w0 * 0.9, F.chh * 0.9)
	F.bk = 0.35 * sz
	F.puff = FastNoiseLite.new()
	F.puff.seed = 1612
	F.puff.noise_type = FastNoiseLite.TYPE_CELLULAR
	F.puff.cellular_distance_function = FastNoiseLite.DISTANCE_EUCLIDEAN
	F.puff.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
	F.puff.cellular_jitter = 0.95
	F.puff.fractal_type = FastNoiseLite.FRACTAL_NONE
	F.puff.frequency = 1.0 / (2.7 * sz)
	F.puff_a = 0.42 * sz
	var fits := func(x: float, r: float) -> bool:   # (clear of the end planes, blend and all)
		return absf(x) + r * 1.3 <= e - 0.12
	# the end billows: the same at both ends of every bank this size, centred on the end planes
	for b in [[0.14, 0.6, 1.4, 1.1], [0.1, -0.5, 1.0, 1.15], [0.28, 0.78, 0.8, 1.0], [0.36, -0.5, 1.55, 1.0], [0.5, 0.55, 1.2, 1.0], [0.64, 0.1, 1.85, 1.0], [0.84, -0.22, 1.05, 1.0]]:
		var r := minf(float(b[2]) * sz, hz * 0.9)
		for sd in [-1.0, 1.0]:
			F.add(Vector3(sd * e, float(b[0]) * tall, float(b[1]) * hz), r, b[3], 0.45 * r)
	# (small puffs on their upper sides, the same at both ends too: [how far past the end plane, height, across, radius])
	for b in [[0.55, 0.74, 0.42, 0.62], [-0.7, 0.66, 0.5, 0.75], [0.15, 0.95, -0.1, 0.6], [-0.5, 0.92, -0.42, 0.5], [0.75, 0.42, 0.86, 0.55], [-0.45, 0.4, 0.95, 0.5]]:
		for sd in [-1.0, 1.0]:
			var r := float(b[3]) * sz
			F.add(Vector3(sd * e + float(b[0]) * sz, float(b[1]) * tall, float(b[2]) * hz), r, 1.0, 0.45 * r)
	var big := []   # [middle, radius, side it leans to]
	# the skyline: big heads at different heights, easing back toward the end billows' height near the ends
	var x := -e + rng.randf_range(0.5, 1.2) * sz
	while x < e:
		var R := minf(minf(rng.randf_range(1.8, 2.9) * sz, hz * 1.15), (e - absf(x) - 0.12) / 1.3)
		if R > 0.7 * sz:
			var ease := smoothstep(0.6, 3.0 * sz, e - absf(x))
			var top_t := lerpf(tall * 0.9, rng.randf_range(tall * 0.78, tall * 1.32), ease)
			var cy := maxf(top_t - R * 0.95, core_top - R * 0.3)
			var c := Vector3(x, cy, rng.randf_range(-0.35, 0.4) * hz)
			F.add(c, R, rng.randf_range(0.88, 1.0), 0.45 * R)
			big.append([c, R, 1.0 if c.z >= 0.0 else -1.0])
			if cy - R * 0.6 > core_top:   # (a tall head stands on a billow of its own)
				var r2 := R * 0.85
				var c2 := Vector3(x + rng.randf_range(-0.3, 0.3) * R, (cy + core_top) * 0.5, c.z * 0.7)
				if fits.call(c2.x, r2):
					F.add(c2, r2, 0.95, 0.3 * r2)
		x += maxf(R, 0.8 * sz) * rng.randf_range(0.85, 1.2)
	# broad swells over the faces (fuller on the map's side)
	for side in [1.0, -1.0]:
		var n := int(len / (2.4 * sz) * (1.0 if side > 0.0 else 0.65))
		for i in n:
			var sx := rng.randf_range(-e, e)
			var r := minf(minf(rng.randf_range(1.2, 2.0) * sz, hz * 0.85), (e - absf(sx) - 0.12) / 1.3)
			if r < 0.6 * sz:
				continue
			var sy := rng.randf_range(r * 0.7, maxf(r * 0.75, core_top - r * 0.1))
			var c := Vector3(sx, sy, side * (hz * 1.02 - r * rng.randf_range(0.95, 1.1)))
			F.add(c, r, rng.randf_range(1.0, 1.12), 0.45 * r)
			big.append([c, r, side])
	# middling billows on the big ones' shoulders, then small ones on those
	var mids := []
	for p in big:
		var pc: Vector3 = p[0]
		var pr: float = p[1]
		for i in rng.randi_range(3, 5):   # (on their upper sides: lower down a cloud's faces are broad and smooth)
			var side: float = p[2] if rng.randf() < 0.8 else -float(p[2])
			var dir := Vector3(rng.randf_range(-0.9, 0.9), rng.randf_range(0.35, 1.0), side * rng.randf_range(0.1, 0.9)).normalized()
			var r := maxf(pr * rng.randf_range(0.26, 0.5), 0.55 * sz)
			var c := pc + dir * (pr - r * 0.12)
			c.y = minf(c.y, tall * 1.22 - r)
			if not fits.call(c.x, r) or absf(c.z) + r > hz * 1.25:
				continue
			F.add(c, r, 1.0, 0.42 * r)
			mids.append([c, r, dir])
	for p in mids:
		if rng.randf() > 0.5:
			continue
		var pc: Vector3 = p[0]
		var pr: float = p[1]
		for i in rng.randi_range(1, 2):
			var dir := ((p[2] as Vector3) + Vector3(rng.randf_range(-0.6, 0.6), 0.3, rng.randf_range(-0.6, 0.6))).normalized()
			var r := maxf(pr * rng.randf_range(0.45, 0.6), 0.42 * sz)
			var c := pc + dir * (pr - r * 0.12)
			c.y = minf(c.y, tall * 1.22 - r)
			if not fits.call(c.x, r) or absf(c.z) + r > hz * 1.3:
				continue
			F.add(c, r, 1.0, 0.42 * r)
	# the grid: x lined up on the end planes; past them as far as the pulled-in ends reach
	var area := (2.0 * len * tall + len * thick + 2.0 * tall * thick) * 1.6
	var h := clampf(sqrt(2.0 * area / (28000.0 if q > 0 else 14000.0)), 0.12, 0.6)
	var hx := len / maxf(1.0, roundf(len / h))
	var reach := maxf(F.w0, 1.8 * sz) + 0.3
	var cap := (-0.3 + sqrt(0.09 + 3.2 * reach)) / 1.6 + h
	var ytop := core_top + 0.3
	var zmax := F.w0 + 0.2
	for s in F.count():
		var o := s * 6
		ytop = maxf(ytop, F.sph[o + 1] + F.sph[o + 3] / F.sph[o + 4])
		zmax = maxf(zmax, absf(F.sph[o + 2]) + F.sph[o + 3])
	var m0 := int(ceilf(cap / hx))
	var gx0 := -e - m0 * hx
	var nx := 3 * int(ceilf((2.0 * (e + m0 * hx)) / hx / 3.0)) + 1
	var gy0 := -0.3
	var ny := 3 * int(ceilf((ytop + h * 2.0 - gy0) / h / 3.0)) + 1
	var gz0 := -(zmax + h * 2.0)
	var nz := 3 * int(ceilf(-2.0 * gz0 / h / 3.0)) + 1
	F.bucket(gx0, gx0 + nx * hx, gy0, gy0 + ny * h, h * 2.0)
	var nxy := nx * ny
	var vals := PackedFloat32Array()
	vals.resize(nxy * nz)
	var done := PackedByteArray()
	done.resize(nxy * nz)
	# coarse samples every third point; the fine grid only where the surface can be
	var mx := (nx - 1) / 3 + 1
	var my := (ny - 1) / 3 + 1
	var mz := (nz - 1) / 3 + 1
	var cv := PackedFloat32Array()
	cv.resize(mx * my * mz)
	for k in mz:
		for j in my:
			for i in mx:
				var v := F.at(gx0 + i * 3 * hx, gy0 + j * 3 * h, gz0 + k * 3 * h)
				cv[i + mx * (j + my * k)] = v
				var fi := i * 3 + nx * (j * 3 + ny * k * 3)
				vals[fi] = v
				done[fi] = 1
	var diag := sqrt(9.0 * hx * hx + 18.0 * h * h)
	var refined := PackedByteArray()
	refined.resize((mx - 1) * (my - 1) * (mz - 1))
	for k in mz - 1:
		for j in my - 1:
			for i in mx - 1:
				var lo := INF
				for c in 8:
					lo = minf(lo, absf(cv[(i + (c & 1)) + mx * ((j + ((c >> 1) & 1)) + my * (k + ((c >> 2) & 1)))]))
				var xa := gx0 + i * 3 * hx
				var inside := xa >= -e and xa + 3 * hx <= e
				if lo < diag * (1.3 if inside else 3.2):
					refined[i + (mx - 1) * (j + (my - 1) * k)] = 1
					for kk in 4:
						for jj in 4:
							for ii in 4:
								var fi := (i * 3 + ii) + nx * ((j * 3 + jj) + ny * (k * 3 + kk))
								if done[fi] == 0:
									vals[fi] = F.at(gx0 + (i * 3 + ii) * hx, gy0 + (j * 3 + jj) * h, gz0 + (k * 3 + kk) * h)
									done[fi] = 1
	# the rest from the coarse samples (far from the surface: only their sign and rough size matter)
	for k in mz - 1:
		for j in my - 1:
			for i in mx - 1:
				if refined[i + (mx - 1) * (j + (my - 1) * k)] == 1:
					continue
				for kk in 4:
					for jj in 4:
						for ii in 4:
							var fi := (i * 3 + ii) + nx * ((j * 3 + jj) + ny * (k * 3 + kk))
							if done[fi] == 1:
								continue
							var u := ii / 3.0
							var v := jj / 3.0
							var w := kk / 3.0
							var acc := 0.0
							for c in 8:
								var cu := u if (c & 1) != 0 else 1.0 - u
								var cvv := v if (c & 2) != 0 else 1.0 - v
								var cw := w if (c & 4) != 0 else 1.0 - w
								acc += cv[(i + (c & 1)) + mx * ((j + ((c >> 1) & 1)) + my * (k + ((c >> 2) & 1)))] * cu * cvv * cw
							vals[fi] = acc
							done[fi] = 1
	F.pull = false   # (from here on the field is only probed for normals and openness: both must match across a join)
	# surface nets: a corner in each cell the surface passes through, at the mean of where it crosses the cell's edges
	var cnx := nx - 1
	var cny := ny - 1
	var cell_v := PackedInt32Array()
	cell_v.resize(cnx * cny * (nz - 1))
	cell_v.fill(-1)
	var pos := PackedVector3Array()
	var nrm := PackedVector3Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var offs := PackedInt32Array([0, 1, nx, nx + 1, nxy, nxy + 1, nxy + nx, nxy + nx + 1])
	var crn := [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(1, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 1), Vector3(0, 1, 1), Vector3(1, 1, 1)]
	var edges := [[0, 1], [2, 3], [4, 5], [6, 7], [0, 2], [1, 3], [4, 6], [5, 7], [0, 4], [1, 5], [2, 6], [3, 7]]
	var cvs := PackedFloat32Array()
	cvs.resize(8)
	var cell_list := PackedInt32Array()
	for k in mz - 1:
		for j in my - 1:
			for i in mx - 1:
				if refined[i + (mx - 1) * (j + (my - 1) * k)] == 0:
					continue
				for kk in 3:
					for jj in 3:
						for ii in 3:
							var ci := i * 3 + ii
							var cj := j * 3 + jj
							var ck := k * 3 + kk
							var p0 := ci + nx * (cj + ny * ck)
							var mask := 0
							for c in 8:
								cvs[c] = vals[p0 + offs[c]]
								if cvs[c] < 0.0:
									mask |= 1 << c
							if mask == 0 or mask == 255:
								continue
							var acc := Vector3.ZERO
							var cnt := 0
							for ed in edges:
								var a: int = ed[0]
								var b: int = ed[1]
								if ((mask >> a) & 1) != ((mask >> b) & 1):
									var t := cvs[a] / (cvs[a] - cvs[b])
									acc += (crn[a] as Vector3).lerp(crn[b], t)
									cnt += 1
							var f := acc / cnt
							var pp := Vector3(gx0 + (ci + f.x) * hx, gy0 + (cj + f.y) * h, gz0 + (ck + f.z) * h)
							# the normal: the grid's central-difference gradient, blended over the cell's corners
							var gr := Vector3.ZERO
							for c in 8:
								var pi := p0 + offs[c]
								var gi := ci + (c & 1)
								var gj := cj + ((c >> 1) & 1)
								var gk := ck + ((c >> 2) & 1)
								var gxv := (vals[pi + (1 if gi < nx - 1 else 0)] - vals[pi - (1 if gi > 0 else 0)]) / hx
								var gyv := vals[pi + (nx if gj < ny - 1 else 0)] - vals[pi - (nx if gj > 0 else 0)]
								var gzv := vals[pi + (nxy if gk < nz - 1 else 0)] - vals[pi - (nxy if gk > 0 else 0)]
								var wgt := (f.x if (c & 1) != 0 else 1.0 - f.x) * (f.y if (c & 2) != 0 else 1.0 - f.y) * (f.z if (c & 4) != 0 else 1.0 - f.z)
								gr += Vector3(gxv, gyv / h, gzv / h) * wgt
							var nn := gr.normalized() if gr.length_squared() > 1e-12 else Vector3.UP
							if absf(pp.x) > e - 3.0 * hx and absf(pp.x) <= e + 0.5 * hx:
								# (by the end planes: the field's own gradient without the pull past them, so the two banks' normals
								# match where they meet and no light line shows along the join)
								var ex := 0.25 * h
								var gg := Vector3(F.at(pp.x + ex, pp.y, pp.z) - F.at(pp.x - ex, pp.y, pp.z), F.at(pp.x, pp.y + ex, pp.z) - F.at(pp.x, pp.y - ex, pp.z),
										F.at(pp.x, pp.y, pp.z + ex) - F.at(pp.x, pp.y, pp.z - ex))
								if gg.length_squared() > 1e-12:
									nn = gg.normalized()
							# how open: how far the field rises along the normal (low down in a fold it hardly does)
							var s1 := 0.5 * sz
							var o := clampf(F.at(pp.x + nn.x * s1, pp.y + nn.y * s1, pp.z + nn.z * s1) / s1, 0.0, 1.0)
							if q > 0:
								var s2 := 1.4 * sz
								o = 0.45 * o + 0.55 * clampf(F.at(pp.x + nn.x * s2, pp.y + nn.y * s2, pp.z + nn.z * s2) / s2, 0.0, 1.0)
							cell_v[ci + cnx * (cj + cny * ck)] = pos.size()
							pos.append(pp)
							nrm.append(nn)
							cols.append(Color(base.r, base.g, base.b, o))
							cell_list.append(ci + cnx * (cj + cny * ck))
	# a quad across every grid edge the surface crosses, joining the corners of the four cells round it
	for cell in cell_list:
		var ci := cell % cnx
		var cj := (cell / cnx) % cny
		var ck := cell / (cnx * cny)
		var p0 := ci + nx * (cj + ny * ck)
		var in0 := vals[p0] < 0.0
		for ax in 3:
			if (ax != 0 and ci == 0) or (ax != 1 and cj == 0) or (ax != 2 and ck == 0):
				continue
			var step: int = [1, nx, nxy][ax]
			if (vals[p0 + step] < 0.0) == in0:
				continue
			var du: int = [cnx, 1, 1][ax]               # the other two axes, in cells
			var dv: int = [cnx * cny, cnx * cny, cnx][ax]
			var va := cell_v[cell]
			var vb := cell_v[cell - du]
			var vc := cell_v[cell - du - dv]
			var vd := cell_v[cell - dv]
			if va < 0 or vb < 0 or vc < 0 or vd < 0:
				continue
			var face := Vector3.ZERO
			face[ax] = 1.0 if in0 else -1.0
			if pos[va].distance_squared_to(pos[vc]) <= pos[vb].distance_squared_to(pos[vd]):
				_cloud_tri(idx, pos, va, vb, vc, face)
				_cloud_tri(idx, pos, va, vc, vd, face)
			else:
				_cloud_tri(idx, pos, va, vb, vd, face)
				_cloud_tri(idx, pos, vb, vc, vd, face)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pos
	arrays[Mesh.ARRAY_NORMAL] = nrm
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


# one triangle facing `face` (Godot's front faces wind clockwise seen from the front)
static func _cloud_tri(idx: PackedInt32Array, pos: PackedVector3Array, a: int, b: int, c: int, face: Vector3) -> void:
	if (pos[b] - pos[a]).cross(pos[c] - pos[a]).dot(face) > 0.0:
		idx.append_array([a, c, b])
	else:
		idx.append_array([a, b, c])


# ---------------------------------------------------------------- the pearl and gold railing

static func _pearly(len: float, tall: float, thick: float, base: Color, own: bool, rng: RandomNumberGenerator, q: int, turn: Basis, shadow: int) -> Array:
	var out := []
	var g := WB.G.new()
	var s := clampf(tall / 3.4, 0.3, 3.0)    # heights scale with the piece
	var hz := thick * 0.5
	var kz := clampf(thick / 0.6, 0.4, 3.0)  # so do depths (first guesses for a 0.6 m piece)
	var ash := m(base, ASHLAR)
	var mar := m(base.lightened(0.04), MARBLE)
	var gilt := m(GOLD, GILT)
	var pearl := m(PEARL_C, PEARL)
	var hi := q > 0
	# piers: one flush inside each end, more between, about 3 m apart
	var pw := minf(0.6, len * 0.5)            # a pier's cap, along the run
	var piers := []
	if len >= 1.4:
		var n := maxi(1, roundi((len - pw) / 3.0))
		for i in n + 1:
			piers.append(-len * 0.5 + pw * 0.5 + (len - pw) * i / n)
	var x0: float = piers[0] if not piers.is_empty() else -len * 0.5
	var x1: float = piers[piers.size() - 1] if not piers.is_empty() else len * 0.5
	# the plinth wall: a base course, the wall in courses of marble, a moulded coping
	var y_base := 0.16 * s
	var y_wall := 0.8 * s
	var y_cope := 0.98 * s
	var bw := 0.23 * kz
	var ww := 0.19 * kz
	var cw := minf(0.24 * kz, hz * 0.8)   # (inside the piers' shafts, 0.84 of the depth)
	g.prism(x0, x1, [Vector2(-bw, 0.0), Vector2(bw, 0.0), Vector2(bw, y_base - 0.03 * s), Vector2(ww + 0.006, y_base), Vector2(-ww - 0.006, y_base), Vector2(-bw, y_base - 0.03 * s)], ash)
	g.prism(x0, x1, [Vector2(-ww, y_base - 0.02 * s), Vector2(ww, y_base - 0.02 * s), Vector2(ww, y_wall + 0.02 * s), Vector2(-ww, y_wall + 0.02 * s)], ash)
	var cope := [Vector2(-ww + 0.01, y_wall)]
	for sd in [1.0, -1.0]:
		var side := []
		side.append(Vector2(ww + 0.025 * kz, y_wall))           # a fillet
		side.append(Vector2(ww + 0.025 * kz, y_wall + 0.02 * s))
		for i in 4:                                              # an ovolo rolling out to the nose
			var a := PI * 0.5 * (i + 1) / 4.0
			side.append(Vector2(ww + 0.025 * kz + (cw - ww - 0.025 * kz) * sin(a), y_wall + 0.02 * s + 0.06 * s * (1.0 - cos(a))))
		side.append(Vector2(cw, y_wall + 0.12 * s))              # the nose
		side.append(Vector2(cw - 0.03 * kz, y_wall + 0.14 * s))  # weathered back to the ridge
		if sd < 0.0:
			side.reverse()
		for p in side:
			cope.append(Vector2((p as Vector2).x * sd, (p as Vector2).y))
		if sd > 0.0:
			cope.append(Vector2(0.0, y_cope))
	g.prism(x0, x1, cope, mar)
	# the piers
	for px in piers:
		_pier(g, px, pw, hz, s, kz, ash, mar, gilt, hi, -1.0 if px == piers[0] else (1.0 if px == piers[piers.size() - 1] else 0.0))
	# the railing, section by section between the piers
	var shaft := pw * 0.8
	var sections := []
	if piers.size() >= 2:
		for i in piers.size() - 1:
			sections.append([float(piers[i]) + shaft * 0.5, float(piers[i + 1]) - shaft * 0.5])
	elif piers.is_empty():
		sections.append([-len * 0.5, len * 0.5])
	var y_rail := 1.12 * s
	var y_f0 := 2.58 * s
	var y_f1 := 2.72 * s
	var y_top := 2.86 * s
	var br := 0.013
	var bar_sides := 6 if hi else 5
	var roses := []
	for si in sections.size():
		var xa: float = sections[si][0]
		var xb: float = sections[si][1]
		var nb := maxi(2, roundi((xb - xa) / 0.125))
		var pitch := (xb - xa) / nb
		# rails: a flat bar low down and two at the frieze, running into the piers
		for y in [y_rail, y_f0, y_f1]:
			g.box(Vector3((xa + xb) * 0.5, y, 0.0), Vector3(xb - xa + 0.04, 0.035, 0.026), gilt)
		var mid := nb / 2
		for b in nb:
			var bx := xa + pitch * (b + 0.5)
			g.cyl(Vector3(bx, y_cope - 0.03, 0.0), Vector3(bx, y_top, 0.0), br, br * 0.9, bar_sides, gilt)
			# the frieze: a gold ring between this bar and the next, a pearl set in it
			if b < nb - 1:
				var rx := bx + pitch * 0.5
				var ry := (y_f0 + y_f1) * 0.5
				var rr := minf(pitch * 0.5 - br, (y_f1 - y_f0) * 0.5 - 0.0175)
				var tube := minf(0.0065, rr * 0.18)
				_ring(g, Vector3(rx, ry, 0.0), Vector3.RIGHT, Vector3.UP, rr, tube, 10 if hi else 7, 4, gilt)
				_ball(g, Vector3(rx, ry, 0.0), Vector3.ONE * (rr - tube * 0.6), 6 if hi else 5, 4 if hi else 3, pearl)
			# the finial
			var tip := Vector3(bx, y_top, 0.0)
			if b == mid:
				_winged_halo(g, tip, 1.0, gilt, pearl, hi)
			elif (b - mid) % 4 == 2 or (b - mid) % 4 == -2:
				_halo_finial(g, tip, 0.75, gilt, hi)
			else:
				_spear(g, tip, gilt, hi)
		# a few sections have white climbing roses
		if xb - xa > 0.8 and (rng.randf() < 0.42 or (si == sections.size() / 2 and roses.is_empty() and sections.size() >= 2)):
			roses.append([xa, xb])
	out.append([g.mesh(), material(), shadow, Transform3D(turn, Vector3.ZERO)])
	if not roses.is_empty():
		_roses(out, roses, len, hz, bw, ww, cw, y_wall, y_cope, y_top, s, rng, q, turn, shadow)
	return out


# A marble pier at x: a moulded base, a shaft in courses with a raised panel on each face (a gilt halo in the map side's),
# a cornice, and a gilt cap: a low dome, a neck and an orb with a spike. Everything inside the piece's box, so two pieces'
# end piers stand side by side as one double pier. `end` (-1, +1) for an end pier: its shaft is carried out to the end plane
# (the base and cap are already flush with it), so two pieces' end piers make one solid double pier, no slit between.
static func _pier(g: WB.G, x: float, pw: float, hz: float, s: float, kz: float, ash: Color, mar: Color, gilt: Color, hi: bool, end: float) -> void:
	var hx := pw * 0.5
	var sx := hx * 0.84
	var sz := hz * 0.84
	var y_b := 0.35 * s
	var y_s := 2.93 * s
	# base: a plinth block, then a splayed moulding up to the shaft
	g.box(Vector3(x, y_b * 0.33, 0.0), Vector3(pw - 0.004, y_b * 0.66, hz * 2.0 - 0.004), mar)
	_frustum(g, Vector3(x, y_b * 0.66, 0.0), Vector2(hx - 0.002, hz - 0.002), y_b, Vector2(sx + 0.015, sz + 0.015), mar)
	# the shaft
	# (an end pier's shaft runs out to 1 mm short of the end plane)
	var sa := x - sx if end >= 0.0 else x - hx + 0.001
	var sb := x + sx if end <= 0.0 else x + hx - 0.001
	g.box(Vector3((sa + sb) * 0.5, (y_b + y_s) * 0.5, 0.0), Vector3(sb - sa, y_s - y_b + 0.02, sz * 2.0), ash)
	# raised panels: a frame of marble on each wide face; the map side's holds a gilt halo
	var p0 := y_b + 0.35 * s
	var p1 := y_s - 0.3 * s
	var fw := 0.03
	for sd in [1.0, -1.0]:
		var zf: float = sd * (sz + 0.006)
		g.box(Vector3(x - sx + 0.07, (p0 + p1) * 0.5, zf), Vector3(fw, p1 - p0, 0.014), mar)
		g.box(Vector3(x + sx - 0.07, (p0 + p1) * 0.5, zf), Vector3(fw, p1 - p0, 0.014), mar)
		g.box(Vector3(x, p0, zf), Vector3(sx * 2.0 - 0.14 + fw, fw, 0.014), mar)
		g.box(Vector3(x, p1, zf), Vector3(sx * 2.0 - 0.14 + fw, fw, 0.014), mar)
		if sd > 0.0:
			var hc := Vector3(x, p1 - 0.32 * s, sz + 0.012)
			var hr := minf(sx - 0.12, 0.13)
			_ring(g, hc, Vector3.RIGHT, Vector3.UP, hr, 0.012, 16 if hi else 10, 4, gilt)
			for i in 12:   # rays standing off the ring
				var a := TAU * i / 12.0
				var d := Vector3(cos(a), sin(a), 0.0)
				g.cyl(hc + d * (hr + 0.01), hc + d * (hr + (0.05 if i % 2 == 0 else 0.032)), 0.007, 0.001, 3, gilt)
			_ball(g, hc, Vector3(0.035, 0.035, 0.012), 8 if hi else 6, 3, gilt)
	# a gilt band round the top of the shaft, then the cornice: a splay out, a slab, a weathered top
	g.box(Vector3(x, y_s - 0.05 * s, 0.0), Vector3(sx * 2.0 + 0.016, 0.03 * s, sz * 2.0 + 0.016), gilt)
	_frustum(g, Vector3(x, y_s, 0.0), Vector2(sx + 0.004, sz + 0.004), y_s + 0.1 * s, Vector2(hx - 0.002, hz - 0.002), mar)
	g.box(Vector3(x, y_s + 0.13 * s, 0.0), Vector3(pw - 0.004, 0.06 * s, hz * 2.0 - 0.004), mar)
	_frustum(g, Vector3(x, y_s + 0.16 * s, 0.0), Vector2(hx - 0.002, hz - 0.002), y_s + 0.22 * s, Vector2(hx * 0.62, minf(hz * 0.62, hx * 0.62)), mar)
	# the gilt cap
	var y_c := y_s + 0.22 * s
	var dr := minf(hx * 0.6, hz * 0.6)
	var prof := []
	for i in 5:
		var a := PI * 0.5 * i / 4.0
		prof.append(Vector2(dr * cos(a), y_c + dr * 0.55 * sin(a)))
	_lathe(g, Vector3(x, 0.0, 0.0), prof, 12 if hi else 8, gilt)
	var y_o := y_c + dr * 0.55
	_lathe(g, Vector3(x, 0.0, 0.0), [Vector2(0.03, y_o - 0.01), Vector2(0.022, y_o + 0.03), Vector2(0.04, y_o + 0.05)], 8, gilt)
	_ball(g, Vector3(x, y_o + 0.1, 0.0), Vector3.ONE * 0.06, 10 if hi else 7, 6 if hi else 4, gilt)
	g.cyl(Vector3(x, y_o + 0.15, 0.0), Vector3(x, y_o + 0.26, 0.0), 0.012, 0.0, 6, gilt)


# A spear finial on a bar's tip: a collar and a pointed head.
static func _spear(g: WB.G, at: Vector3, gilt: Color, hi: bool) -> void:
	var n := 6 if hi else 4
	_lathe(g, at, [Vector2(0.019, -0.01), Vector2(0.011, 0.02), Vector2(0.022, 0.05), Vector2(0.0, 0.11)], n, gilt)


# A halo finial: an orb on the bar's tip, a gold ring standing round it facing the map, rays out from the ring.
static func _halo_finial(g: WB.G, at: Vector3, k: float, gilt: Color, hi: bool) -> void:
	var c := at + Vector3(0, 0.075 * k, 0)
	var r := 0.055 * k
	_lathe(g, at, [Vector2(0.018, -0.01), Vector2(0.02, 0.005), Vector2(0.01, 0.02)], 6 if hi else 4, gilt)
	g.cyl(at + Vector3(0, 0.015, 0), c - Vector3(0, r - 0.004, 0), 0.006, 0.006, 4, gilt)   # (the stem holding the ring)
	_ring(g, c, Vector3.RIGHT, Vector3.UP, r, 0.0065 * k, 16 if hi else 10, 4, gilt)
	_ball(g, c, Vector3.ONE * 0.022 * k, 6 if hi else 5, 4 if hi else 3, gilt)
	g.cyl(c - Vector3(0, 0.022 * k, 0), c - Vector3(0, r - 0.004, 0), 0.004, 0.004, 3, gilt)
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		if sin(a) < -0.5:
			continue   # (none down into the stem)
		var d := Vector3(cos(a), sin(a), 0.0)
		g.cyl(c + d * (r + 0.004), c + d * (r + 0.028 * k), 0.005 * k, 0.0, 3, gilt)


# The middle bar's finial: a halo with a pearl at its heart, a gold wing spread to either side.
static func _winged_halo(g: WB.G, at: Vector3, k: float, gilt: Color, pearl: Color, hi: bool) -> void:
	_halo_finial(g, at, 1.15 * k, gilt, hi)
	var c := at + Vector3(0, 0.075 * 1.15 * k, 0)
	_ball(g, c + Vector3(0, 0, 0.004), Vector3.ONE * 0.026 * k, 7 if hi else 5, 4, pearl)
	for sd in [1.0, -1.0]:
		_wing(g, at + Vector3(sd * 0.012, 0.03 * k, 0.0), sd, 0.17 * k, 5.0, 0.0, gilt)
		for zs in [1.0, -1.0]:   # (the coverts: a shorter layer over the flight feathers, on each face)
			_wing(g, at + Vector3(sd * 0.012, 0.036 * k, 0.0), sd, 0.095 * k, 3.0, zs * 0.0055, gilt)


# One wing in the railing's plane (dz off it), rooted at `root`, spreading out to side `sd` (+1 right) and up: a fan of
# `feathers` feathers whose tips scallop the trailing edge. A flat plate 7 mm thick (fanned from the root: star-shaped from
# there by construction).
static func _wing(g: WB.G, root: Vector3, sd: float, size: float, feathers: float, dz: float, gilt: Color) -> void:
	var pts := []
	var n := 18
	var a0 := -0.35
	var a1 := 1.45
	for i in n + 1:
		var t := float(i) / n
		var a := lerpf(a0, a1, t)
		var notch := pow(absf(sin(t * feathers * PI)), 0.6)
		var rr := size * (1.0 - 0.5 * t * t) * (1.0 - 0.15 * (1.0 - notch) * (1.0 - 0.6 * t))
		pts.append(Vector3(cos(a) * rr * sd, sin(a) * rr, 0.0))
	var hz := Vector3(0, 0, 0.0035)
	var o := root + Vector3(0, 0, dz)
	for i in n:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		g.flat(o + hz, o + a + hz, o + b + hz, gilt, Vector3.BACK)
		g.flat(o - hz, o + a - hz, o + b - hz, gilt, Vector3.FORWARD)
		var out := (a + b).normalized()
		g.quad(o + a - hz, o + b - hz, o + b + hz, o + a + hz, gilt, out)


# A square frustum (four sloped sides and a top) from half-sizes h0 at c.y up to h1 at y1.
static func _frustum(g: WB.G, c: Vector3, h0: Vector2, y1: float, h1: Vector2, col: Color) -> void:
	var lo := [Vector3(-h0.x, 0, -h0.y), Vector3(h0.x, 0, -h0.y), Vector3(h0.x, 0, h0.y), Vector3(-h0.x, 0, h0.y)]
	var up := [Vector3(-h1.x, 0, -h1.y), Vector3(h1.x, 0, -h1.y), Vector3(h1.x, 0, h1.y), Vector3(-h1.x, 0, h1.y)]
	var b := Vector3(c.x, c.y, c.z)
	var t := Vector3(c.x, y1, c.z)
	for i in 4:
		var j := (i + 1) % 4
		var a0: Vector3 = b + lo[i]
		var a1: Vector3 = b + lo[j]
		var b1: Vector3 = t + up[j]
		var b0: Vector3 = t + up[i]
		var outw := ((lo[i] as Vector3) + (lo[j] as Vector3)).normalized()
		var nn := (a1 - a0).cross(b0 - a0).normalized()
		if nn.dot(outw) < 0.0:
			nn = -nn
		g.quad(a0, a1, b1, b0, col, nn)
	g.quad(t + up[0], t + up[1], t + up[2], t + up[3], col, Vector3.UP)


# A ring (torus) round c in the plane of u and v: radius R, tube r, smooth.
static func _ring(g: WB.G, c: Vector3, u: Vector3, v: Vector3, R: float, r: float, seg: int, sides: int, col: Color) -> void:
	var w := u.cross(v).normalized()
	var pts := []
	var ns := []
	for i in seg:
		var a := TAU * i / seg
		var d := u * cos(a) + v * sin(a)
		var row := []
		var nrow := []
		for j in sides:
			var b := TAU * j / sides + PI / sides
			var nn := d * cos(b) + w * sin(b)
			row.append(c + d * R + nn * r)
			nrow.append(nn)
		pts.append(row)
		ns.append(nrow)
	for i in seg:
		var i2 := (i + 1) % seg
		for j in sides:
			var j2 := (j + 1) % sides
			var f: Vector3 = (ns[i][j] as Vector3) + (ns[i2][j2] as Vector3)
			g.tri(pts[i][j], pts[i2][j], pts[i2][j2], ns[i][j], ns[i2][j], ns[i2][j2], col, col, col, f)
			g.tri(pts[i][j], pts[i2][j2], pts[i][j2], ns[i][j], ns[i2][j2], ns[i][j2], col, col, col, f)


# An ellipsoid round c (half-sizes r), smooth.
static func _ball(g: WB.G, c: Vector3, r: Vector3, sides: int, rings: int, col: Color) -> void:
	var pts := []
	var ns := []
	for i in rings + 1:
		var t := -PI * 0.5 + PI * i / rings
		var row := []
		var nrow := []
		for j in sides:
			var a := TAU * j / sides
			var d := Vector3(cos(t) * cos(a), sin(t), cos(t) * sin(a))
			row.append(c + d * r)
			nrow.append(Vector3(d.x / r.x, d.y / r.y, d.z / r.z).normalized())
		pts.append(row)
		ns.append(nrow)
	for i in rings:
		for j in sides:
			var j2 := (j + 1) % sides
			if i > 0:
				g.tri(pts[i][j], pts[i][j2], pts[i + 1][j2], ns[i][j], ns[i][j2], ns[i + 1][j2], col, col, col, (ns[i][j] as Vector3) + (ns[i + 1][j2] as Vector3))
			if i < rings - 1:
				g.tri(pts[i][j], pts[i + 1][j2], pts[i + 1][j], ns[i][j], ns[i + 1][j2], ns[i + 1][j], col, col, col, (ns[i][j] as Vector3) + (ns[i + 1][j2] as Vector3))


# A turned shape round the vertical through c: prof is [Vector2(radius, y)] from the bottom up; a radius of 0 closes it.
static func _lathe(g: WB.G, c: Vector3, prof: Array, sides: int, col: Color) -> void:
	var nprof := []
	for i in prof.size():
		var a: Vector2 = prof[maxi(i - 1, 0)]
		var b: Vector2 = prof[mini(i + 1, prof.size() - 1)]
		var tg := (b - a).normalized()
		nprof.append(Vector2(tg.y, -tg.x))   # (outward: the profile runs up)
	for i in prof.size() - 1:
		var p0: Vector2 = prof[i]
		var p1: Vector2 = prof[i + 1]
		var n0: Vector2 = nprof[i]
		var n1: Vector2 = nprof[i + 1]
		for j in sides:
			var a0 := TAU * j / sides
			var a1 := TAU * (j + 1) / sides
			var d0 := Vector3(cos(a0), 0, sin(a0))
			var d1 := Vector3(cos(a1), 0, sin(a1))
			var v00 := c + d0 * p0.x + Vector3(0, p0.y, 0)
			var v01 := c + d1 * p0.x + Vector3(0, p0.y, 0)
			var v10 := c + d0 * p1.x + Vector3(0, p1.y, 0)
			var v11 := c + d1 * p1.x + Vector3(0, p1.y, 0)
			var m00 := (d0 * n0.x + Vector3(0, n0.y, 0)).normalized()
			var m01 := (d1 * n0.x + Vector3(0, n0.y, 0)).normalized()
			var m10 := (d0 * n1.x + Vector3(0, n1.y, 0)).normalized()
			var m11 := (d1 * n1.x + Vector3(0, n1.y, 0)).normalized()
			var f := m00 + m11
			if p0.x > 0.0001:
				g.tri(v00, v01, v11, m00, m01, m11, col, col, col, f)
			if p1.x > 0.0001:
				g.tri(v00, v11, v10, m00, m11, m10, col, col, col, f)
	var first: Vector2 = prof[0]
	if first.x > 0.0001:   # (the bottom closed)
		for j in sides:
			var a0 := TAU * j / sides
			var a1 := TAU * (j + 1) / sides
			g.flat(c + Vector3(0, first.y, 0), c + Vector3(cos(a0) * first.x, first.y, sin(a0) * first.x), c + Vector3(cos(a1) * first.x, first.y, sin(a1) * first.x), col, Vector3.DOWN)


# White climbing roses on some sections: canes rooted in the ground at the wall's foot on the map side, up its face, over
# the coping and up through the bars, wandering; compound leaves and blooms along them (cards: chunked, fading).
static func _roses(out: Array, sections: Array, len: float, hz: float, bw: float, ww: float, cw: float, y_wall: float, y_cope: float, y_top: float, s: float, rng: RandomNumberGenerator, q: int, turn: Basis, shadow: int) -> void:
	var b := Flora.Bag.new()
	b.sway = 0.0
	var lxf := []
	var lcols := []
	var fxf := []
	var fcols := []
	var leaf_greens := [Color(0.22, 0.4, 0.16), Color(0.26, 0.45, 0.18), Color(0.18, 0.34, 0.13), Color(0.3, 0.48, 0.2)]
	var whites := [Color(1.0, 1.0, 0.98), Color(1.0, 0.97, 0.92), Color(0.99, 0.96, 0.95), Color(0.97, 0.97, 1.0)]
	for sec in sections:
		var xa: float = sec[0] + 0.08
		var xb: float = sec[1] - 0.08
		var canes := rng.randi_range(2, 3)
		for ci in canes:
			var x := lerpf(xa, xb, (ci + rng.randf_range(0.2, 0.8)) / canes)
			var top := rng.randf_range(0.72, 0.95) * (y_top - 0.15 * s)
			var pts := []
			# up the wall's face (just off it), over the coping's nose, then up in front of the bars, wandering
			var zw := ww + 0.03
			var zc := cw + 0.025
			var zb := 0.021   # (in front of the bars, touching them)
			pts.append(Vector3(x, -0.05, bw + 0.03))
			pts.append(Vector3(x + rng.randf_range(-0.05, 0.05), 0.25 * s, zw))
			pts.append(Vector3(x + rng.randf_range(-0.08, 0.08), 0.55 * s, zw))
			pts.append(Vector3(x + rng.randf_range(-0.08, 0.08), y_wall + 0.06 * s, zc))
			pts.append(Vector3(x + rng.randf_range(-0.06, 0.06), y_cope - 0.012, (zc + zb) * 0.5 + 0.02))
			var ph := rng.randf() * TAU
			var amp := rng.randf_range(0.12, 0.3)
			var y := y_cope + 0.14
			while y < top:
				var wx := clampf(x + sin(ph + y * 2.6) * amp, xa, xb)
				pts.append(Vector3(wx, y, zb + 0.008 * sin(y * 7.0 + ph)))
				y += 0.16
			var radii := []
			for i in pts.size():
				radii.append(lerpf(0.011, 0.005, float(i) / (pts.size() - 1)))
			b.tube(pts, radii, Color(0.3, 0.38, 0.2), 4 if q > 0 else 3, 6)
			# a side shoot from partway up, along the bars
			var from_i := rng.randi_range(5, maxi(5, pts.size() - 3))
			var sides_pts := []
			if from_i < pts.size():
				var p0: Vector3 = pts[from_i]
				var dir := -1.0 if p0.x > (xa + xb) * 0.5 else 1.0
				sides_pts = [p0, p0 + Vector3(dir * 0.18, 0.1, 0.004), p0 + Vector3(dir * 0.36, 0.14, 0.0), p0 + Vector3(dir * 0.5, 0.26, 0.004)]
				for i in sides_pts.size():
					var sp: Vector3 = sides_pts[i]
					sides_pts[i] = Vector3(clampf(sp.x, xa, xb), sp.y, sp.z)
				b.tube(sides_pts, [0.006, 0.005, 0.0042, 0.0035], Color(0.3, 0.38, 0.2), 3, 6)
			# leaves and blooms along both
			for path in [pts, sides_pts]:
				var pa: Array = path
				if pa.size() < 2:
					continue
				for i in pa.size() - 1:
					var a: Vector3 = pa[i]
					var c2: Vector3 = pa[i + 1]
					var seg := c2 - a
					var sl := seg.length()
					var nl := int(sl / 0.05) + 1
					for k in nl:
						var t := (k + rng.randf()) / nl
						var at := a + seg * t
						if at.y < 0.18 * s:
							continue
						var tg := seg / maxf(sl, 0.001)
						var sdir := Vector3(1.0 if rng.randf() < 0.5 else -1.0, 0, 0)
						var along := (tg * 0.5 + sdir * 0.8 + Vector3(0, 0.25, 0)).normalized()
						var face := Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(0.0, 0.5), 1.0).normalized()
						var xax := along.cross(face).normalized()
						face = xax.cross(along).normalized()
						var sc := rng.randf_range(1.25, 1.75)
						lxf.append(Transform3D(Basis(xax, along, face).scaled(Vector3.ONE * sc), at))
						lcols.append((leaf_greens[rng.randi() % leaf_greens.size()] as Color).lightened(rng.randf_range(0.0, 0.1)))
					# blooms, mostly up on the railing, facing the map
					if a.y > 0.45 * s and rng.randf() < 0.88:
						var at := a + seg * rng.randf()
						var face := Vector3(rng.randf_range(-0.55, 0.55), rng.randf_range(-0.1, 0.55), 1.0).normalized()
						if rng.randf() < 0.12:
							face.z = -face.z * 0.6   # (the odd one turned to the back)
							face = face.normalized()
						var xax := face.cross(Vector3.UP).normalized()
						if xax == Vector3.ZERO:
							xax = Vector3.RIGHT
						var zax := xax.cross(face).normalized()
						var sc := rng.randf_range(1.2, 1.6)
						fxf.append(Transform3D(Basis(xax, face, zax).scaled(Vector3.ONE * sc), at))
						var wc: Color = whites[rng.randi() % whites.size()]
						fcols.append(wc)
	out.append([b.mesh(), Flora.material(), shadow, Transform3D(turn, Vector3.ZERO)])
	WB._cards(out, _rose_leaf(), Flora.material(), shadow, lxf, lcols, len, turn)
	WB._cards(out, _rose_bloom(), Flora.material(), shadow, fxf, fcols, len, turn)


# A rose's compound leaf: a stalk up +y, a leaflet at its tip and two pairs below, facing +z (flora.gd's oval leaf).
static func _rose_leaf() -> ArrayMesh:
	return Flora.cached("hb_rose_leaf", func(b: Flora.Bag) -> void:
		b.sway = 0.5
		b.tube([Vector3.ZERO, Vector3(0, 0.095, 0.0)], [0.0022, 0.0012], Color(0.3, 0.4, 0.2), 3, 8, Color(-1, 0, 0), false, false)
		b.leaf(Vector3(0, 0.09, 0), Vector3(0, 1, 0.1), Vector3.BACK, 0.045, 0.03, 0, Color(0.85, 0.85, 0.85), Color(1.05, 1.05, 1.0), 1)
		for pr in [[0.045, 0.036], [0.072, 0.034]]:
			for sd in [-1.0, 1.0]:
				b.leaf(Vector3(0, float(pr[0]), 0), Vector3(sd * 0.9, 0.45, 0.1).normalized(), Vector3.BACK, float(pr[1]), 0.024, 0, Color(0.85, 0.85, 0.85), Color(1.05, 1.05, 1.0), 1))


# A white rose in bloom on a short stalk: the stalk from the origin up +y, the flower facing +y. Petals in three rings,
# tight in the middle, opening and turning back outside; green sepals under it. (The instance colour is the petals'.)
static func _rose_bloom() -> ArrayMesh:
	return Flora.cached("hb_rose_bloom", func(b: Flora.Bag) -> void:
		b.sway = 0.4
		var up := Vector3.UP
		b.tube([Vector3.ZERO, Vector3(0, 0.02, 0.003), Vector3(0, 0.035, 0.0)], [0.0028, 0.0024, 0.003], Color.WHITE, 3, 8, Color(-1, 0, 0), false, false)
		var top := Vector3(0, 0.04, 0)
		var f1 := Vector3.RIGHT
		var f2 := Vector3.BACK
		var rings := [[3, 0.2, 0.026, 0.022, Color(0.86, 0.82, 0.7), Color(0.98, 0.95, 0.86)], [5, 0.75, 0.036, 0.03, Color(0.84, 0.82, 0.78), Color(1.0, 1.0, 0.98)],
				[5, 1.2, 0.042, 0.036, Color(0.8, 0.8, 0.78), Color(1.0, 1.0, 1.0)]]
		for ri in rings.size():
			var ring: Array = rings[ri]
			for i in int(ring[0]):
				var a := TAU * (i + 0.37 * ri) / float(ring[0]) + 0.3 * ri
				var d := f1 * cos(a) + f2 * sin(a)
				var op: float = ring[1]
				var along := (up * cos(op) + d * sin(op)).normalized()
				var outv := (-d * cos(op) + up * sin(op)).normalized()
				b.leaf(top + d * 0.004 * ri - up * 0.006, along, outv, float(ring[2]), float(ring[3]), 2, ring[4], ring[5], 2, -0.25 + 0.45 * ri, 0.7 - 0.2 * ri, 1)
		for i in 5:   # sepals
			var a := TAU * i / 5.0 + 0.5
			b.leaf(top - up * 0.008, (f1 * cos(a) + f2 * sin(a) - up * 0.35).normalized(), up, 0.022, 0.008, 9, Color.WHITE, Color.WHITE, 1, 0.3))
