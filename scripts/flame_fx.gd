# One flame look for every fire on props and structures (Ted, Dec 14: the hell brazier's fire "looks super fake in
# this, and many other cases": a flat orange tulip). Candles, lanterns, torches, braziers, hearths, campfires and
# the placeable fire effects all draw with THIS shader at their own size, so they match.
#
# A flame is one or two cards that turn to face the camera (upright about the node's own up, leaning toward you
# when seen from above, so a flat edge never shows). The shader draws the fire on them: soft layered tongues rising
# through whole-number-hash value noise (never the sin hash: CLAUDE.md), a pale hot core, orange body, deep red tips,
# fading to nothing at the top and the edges and softly where it meets what it burns on (scene depth). Small calm
# flames (candles) are a steady teardrop with a blue root; big ones lick and split. A few embers rise off big fires.
# Brightness only breathes slowly (+-8%, under 0.5 a second): the tongues move, the fire never flashes.
#
# Cost: no particles, no scripts per frame, no instance uniforms (Creative places these). A card is two triangles.
# Each card carries everything in its vertices:
#   VERTEX  the card's corner as if it faced +z (or +x: UV2.x < 0), so the mesh's bounds are about right
#   UV      x across 0..1, y up 0..1 (the card is 1.25 x the flame's height: room for embers)
#   UV2     the card's width (negative: laid along z) and height, metres
#   COLOR   r its own seed, g embers (0 none), b how wild (0 a candle, 1 a bonfire), a brightness
# The shader rebuilds the card's base from those, so a card must be written straight into its SurfaceTool in the
# model's own space (never through a helper that moves vertices after: P.into, a baked transform). A node's own
# transform (scale, turn, a lantern scaled to fit) is fine.
#
# Palettes are materials (`material(name)`, or `material_rgb()` for chosen colours): candle, fire, hell, holy, gold.
# fx_warmup.gd draws every one of them before a round.
extends RefCounted

const PALETTES := {
	# core, body, tip, root (blue at a calm flame's foot), root amount
	"candle": [Color(1.0, 0.95, 0.8), Color(1.0, 0.66, 0.22), Color(0.92, 0.26, 0.05), Color(0.3, 0.45, 1.0), 1.0],
	"fire": [Color(1.0, 0.9, 0.62), Color(1.0, 0.5, 0.1), Color(0.72, 0.11, 0.02), Color(0.3, 0.45, 1.0), 0.0],
	"hell": [Color(1.0, 0.8, 0.45), Color(1.0, 0.33, 0.05), Color(0.55, 0.03, 0.03), Color(0.5, 0.1, 0.4), 0.35],
	"holy": [Color(1.0, 0.98, 0.9), Color(1.0, 0.84, 0.5), Color(1.0, 0.58, 0.22), Color(0.55, 0.7, 1.0), 1.0],
	"gold": [Color(1.0, 0.97, 0.84), Color(1.0, 0.76, 0.28), Color(0.88, 0.42, 0.08), Color(0.55, 0.7, 1.0), 0.0],
}

static var _mats := {}
static var _shader: Shader
static var _meshes := {}


static func shader() -> Shader:
	if _shader == null:
		_shader = load("res://scripts/shader_ahead.gd").of(SHADER)
	return _shader


static func material(pal := "fire") -> ShaderMaterial:
	if not PALETTES.has(pal):
		pal = "fire"
	if not _mats.has(pal):
		var p: Array = PALETTES[pal]
		_mats[pal] = _new_mat(p[0], p[1], p[2], p[3], p[4])
	return _mats[pal]


# A fire in chosen colours (a placed effect's, a burning tree's): `core` the hottest, `tip` the coolest.
static func material_rgb(core: Color, body: Color, tip: Color) -> ShaderMaterial:
	var key := "rgb_%s_%s_%s" % [core.to_html(false), body.to_html(false), tip.to_html(false)]
	if not _mats.has(key):
		_mats[key] = _new_mat(core, body, tip, Color(0.3, 0.45, 1.0), 0.0)
	return _mats[key]


static func _new_mat(core: Color, body: Color, tip: Color, root: Color, root_amt: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader()
	m.set_shader_parameter("c_core", core)
	m.set_shader_parameter("c_body", body)
	m.set_shader_parameter("c_tip", tip)
	m.set_shader_parameter("c_root", root)
	m.set_shader_parameter("root_amt", root_amt)
	return m


# Every palette's material (fx_warmup.gd).
static func materials() -> Array:
	var out := []
	for p in PALETTES:
		out.append(material(p))
	return out


# How wild a flame of this height is when nobody says: a candle's 4 cm is calm, a 60 cm fire roars.
static func wild_for(h: float) -> float:
	return clampf((h - 0.05) / 0.5, 0.0, 1.0)


# One flame standing at `base` (where it leaves the wick or the fuel), `h` tall, `r` at its widest, into `st`.
# opts: "seed" 0..1 (its own clock), "embers" 0..1, "wild" 0..1 (default by height), "bright" 0..1, "cards" 1 or 2
# (default: 2 from 8 cm up, layered tongues; a candle is one).
static func add(st: SurfaceTool, base: Vector3, h: float, r: float, opts := {}) -> void:
	var sd: float = fposmod(float(opts.get("seed", 0.0)), 1.0)
	var wild: float = float(opts.get("wild", wild_for(h)))
	var emb: float = float(opts.get("embers", 0.0))
	var br: float = float(opts.get("bright", 1.0))
	var cards: int = int(opts.get("cards", 2 if h >= 0.08 else 1))
	_card(st, base, r * 3.8, h * 1.25, Color(sd, emb, wild, br), false)
	if cards > 1:
		# a second, narrower layer on its own clock: the tongues of the two cross and part
		_card(st, base, r * 3.1, h * 1.12, Color(fposmod(sd + 0.37, 1.0), 0.0, minf(wild + 0.15, 1.0), br * 0.6), true)


static func _card(st: SurfaceTool, base: Vector3, w: float, ch: float, col: Color, along_z: bool) -> void:
	var ax := Vector3(0, 0, w) if along_z else Vector3(w, 0, 0)
	var uv2 := Vector2(-w if along_z else w, ch)
	var corners := [[0.0, 0.0], [1.0, 0.0], [1.0, 1.0], [0.0, 0.0], [1.0, 1.0], [0.0, 1.0]]
	for c: Array in corners:
		st.set_color(col)
		st.set_normal(Vector3.RIGHT if along_z else Vector3.BACK)
		st.set_uv(Vector2(c[0], c[1]))
		st.set_uv2(uv2)
		st.add_vertex(base + ax * (float(c[0]) - 0.5) + Vector3(0, float(c[1]) * ch, 0))


# A fire spread over an oval bed (a brazier's bowl, a campfire): centre at its foot, `rx` / `rz` the bed's half
# sizes, `h` the tallest tongue. The middle burns tallest; `n` flames (default by size), each its own seed from
# `seed` (the same fire on every screen).
static func bed(st: SurfaceTool, centre: Vector3, rx: float, rz: float, h: float, sd := 0.0, opts := {}) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3(centre.x, centre.z, sd))
	var area := maxf(rx * rz, 0.0001)
	var n: int = int(opts.get("n", clampi(int(round(area / 0.012)) + 2, 3, 9)))
	var wild: float = float(opts.get("wild", wild_for(h)))
	var emb: float = float(opts.get("embers", 0.6))
	var br: float = float(opts.get("bright", 1.0))
	var cards: int = int(opts.get("cards", 2))
	# the tall middle one, then the rest round it on a sunflower spiral, shorter toward the rim
	add(st, centre, h, maxf(minf(rx, rz) * 0.55, h * 0.16), {"seed": sd, "wild": wild, "embers": emb, "bright": br, "cards": cards})
	for i in range(1, n):
		var t := sqrt((float(i) + 0.3) / float(n))
		var a := float(i) * 2.39996 + rng.randf() * 0.4
		var p := centre + Vector3(cos(a) * rx * t * 0.8, 0.0, sin(a) * rz * t * 0.8)
		var hh := h * lerpf(0.9, 0.5, t) * rng.randf_range(0.8, 1.1)
		add(st, p, hh, maxf(minf(rx, rz) * 0.4, hh * 0.18), {"seed": sd + 0.13 * i + rng.randf() * 0.05, "wild": wild,
				"embers": 0.0, "bright": br * 0.85, "cards": 1 if i % 2 == 0 else cards})


# A fire burning along a line (a hearth's log, a trough): flames every ~`gap` from a to b, `depth` deep.
static func row(st: SurfaceTool, a: Vector3, b: Vector3, h: float, sd := 0.0, opts := {}) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3(a.x + b.x, a.z + b.z, sd))
	var ln := a.distance_to(b)
	var gap: float = float(opts.get("gap", maxf(h * 0.32, 0.05)))
	var n := maxi(int(round(ln / gap)) + 1, 2)
	var depth: float = float(opts.get("depth", 0.0))
	var along := (b - a).normalized() if ln > 0.0001 else Vector3.RIGHT
	var across := along.cross(Vector3.UP).normalized()
	var wild: float = float(opts.get("wild", wild_for(h)))
	var br: float = float(opts.get("bright", 1.0))
	for i in n:
		var t := float(i) / float(n - 1)
		var mid := 1.0 - absf(t - 0.5) * 2.0   # (tallest in the middle of the run)
		var p := a.lerp(b, t) + across * depth * rng.randf_range(-0.5, 0.5)
		var hh := h * lerpf(0.55, 1.0, sqrt(mid)) * rng.randf_range(0.75, 1.05)
		add(st, p, hh, maxf(gap * 0.7, hh * 0.17), {"seed": sd + 0.211 * i + rng.randf() * 0.05, "wild": wild,
				"embers": float(opts.get("embers", 0.5)) if i % 3 == 1 else 0.0, "bright": br, "cards": 1 if i % 2 == 1 else 2})


# A whole MeshInstance3D of one flame (cached by size and seed: a prop's lit candle, a torch): base at its origin.
static func flame_node(h: float, r: float, sd: float, pal := "candle", opts := {}) -> MeshInstance3D:
	var key := "%.3f_%.3f_%d_%s_%s" % [h, r, int(sd * 8.0) % 8, pal, str(opts)]
	if not _meshes.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var o := opts.duplicate()
		o["seed"] = float(int(sd * 8.0) % 8) / 8.0 + 0.05
		add(st, Vector3.ZERO, h, r, o)
		_meshes[key] = st.commit()
	var mi := MeshInstance3D.new()
	mi.name = "Flame"
	mi.mesh = _meshes[key]
	mi.material_override = material(pal)
	dress(mi)
	return mi


# What every flame's MeshInstance3D needs: no shadow, no grime or tint laid over it (the overlay would draw the
# card's whole square), and a little room round its bounds (the cards turn and lean).
static func dress(mi: MeshInstance3D) -> void:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mi.set_meta("no_grime", true)
	mi.set_meta("extra", true)
	mi.set_meta("no_collide", true)   # (a card standing in the fire is nothing to bump into)
	if mi.mesh != null:
		mi.extra_cull_margin = maxf(mi.mesh.get_aabb().size.y * 0.5, 0.12)


# A MeshInstance3D from a SurfaceTool filled with add / bed / row (nothing in it: null).
static func commit(st: SurfaceTool, pal := "fire", nm := "Flames") -> MeshInstance3D:
	var mesh := st.commit()
	if mesh.get_surface_count() == 0:
		return null
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = mesh
	mi.material_override = material(pal)
	dress(mi)
	return mi


static func begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


const SHADER := """
shader_type spatial;
// premultiplied: the fire adds its light and hides a little of what is behind its dense middle. fog_disabled: with
// premultiplied alpha the map's fog would be laid over each card's whole square (map_fx.gd learned it in v0.9.6).
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 c_core : source_color = vec3(1.0, 0.9, 0.62);
uniform vec3 c_body : source_color = vec3(1.0, 0.5, 0.1);
uniform vec3 c_tip : source_color = vec3(0.72, 0.11, 0.02);
uniform vec3 c_root : source_color = vec3(0.3, 0.45, 1.0);
uniform float root_amt = 0.0;
uniform float glow = 0.92;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
varying vec4 fc;      // seed, embers, wild, brightness
varying vec2 fsz;     // the card's width and height in metres, as drawn

void vertex() {
	float w = abs(UV2.x);
	float h = UV2.y;
	vec3 off = UV2.x < 0.0 ? vec3(0.0, UV.y * h, (UV.x - 0.5) * w) : vec3((UV.x - 0.5) * w, UV.y * h, 0.0);
	vec3 bw = (MODEL_MATRIX * vec4(VERTEX - off, 1.0)).xyz;
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	vec3 up = MODEL_MATRIX[1].xyz / max(sy, 1e-6);
	vec3 tc = CAMERA_POSITION_WORLD - bw;
	vec3 tn = normalize(tc + vec3(1e-6));
	vec3 side = cross(up, tn);
	if (dot(side, side) < 1e-6) {
		side = INV_VIEW_MATRIX[0].xyz;
	}
	side = normalize(side);
	// upright about its own up; seen from above it leans toward you, so it never shows an edge
	vec3 face_up = normalize(cross(tn, side));
	vec3 v_ax = normalize(mix(up, face_up, 0.55 * smoothstep(0.35, 0.95, abs(dot(up, tn)))));
	vec3 wp = bw + side * (UV.x - 0.5) * w * sx + v_ax * UV.y * h * sy;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
	fc = COLOR;
	fsz = vec2(w * sx, h * sy);
}

float h3(vec3 p) {
	uvec3 q = uvec3(ivec3(floor(p)) + ivec3(32768));
	uint h = q.x * 1597334677u ^ q.y * 3812015801u ^ q.z * 2798796415u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	return float(h ^ (h >> 13u)) / 4294967295.0;
}
float n3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(h3(i), h3(i + vec3(1.0, 0.0, 0.0)), f.x), mix(h3(i + vec3(0.0, 1.0, 0.0)), h3(i + vec3(1.0, 1.0, 0.0)), f.x), f.y);
	float b = mix(mix(h3(i + vec3(0.0, 0.0, 1.0)), h3(i + vec3(1.0, 0.0, 1.0)), f.x), mix(h3(i + vec3(0.0, 1.0, 1.0)), h3(i + vec3(1.0, 1.0, 1.0)), f.x), f.y);
	return mix(a, b, f.z);
}

void fragment() {
	float seed = fc.x * 97.0;
	float wild = fc.z;
	float t = TIME;
	float x0 = UV.x * 2.0 - 1.0;      // across the card, -1..1
	float f = UV.y * 1.25;            // up the flame: 0 its root, 1 its top (the card goes on above, for embers)
	// the whole flame sways slowly (a draught), a calm one hardly at all
	float sw = n3(vec3(t * 0.42, seed, 1.7)) * 2.0 - 1.0;
	float sw2 = n3(vec3(t * 1.05, seed + 9.0, 4.2)) * 2.0 - 1.0;
	float x = x0 - (sw * mix(0.1, 0.26, wild) + sw2 * mix(0.05, 0.12, wild)) * f * f;
	// noise rising through it: two octaves, the fine one faster
	float rise = t * mix(0.75, 1.6, wild);
	vec3 q = vec3(x * mix(1.3, 2.4, wild), f * mix(1.4, 2.9, wild) - rise, seed + t * 0.27);
	float n = n3(q) * 0.62 + n3(vec3(q.x * 2.1 + 5.2, q.y * 2.2 - rise * 0.9, q.z * 1.7 + 2.7)) * 0.38;
	// tongues lick sideways, more on the way up
	x += (n - 0.5) * mix(0.18, 0.95, wild) * f;
	// the outline: round at the root, widest a third of the way up, drawn out to a tip
	// (a calm flame is a fuller teardrop: a thin one read as a match head at a few metres)
	float wdt = mix(1.5, 1.16, wild) * pow(max(f + 0.015, 0.0), 0.42) * pow(max(1.0 - f, 0.0), mix(0.85, 0.55, wild));
	float d = abs(x) / max(wdt, 0.001);
	float dens = 1.0 - smoothstep(mix(0.45, 0.3, wild), 1.0, d);
	// the noise eats it away from the top and the sides: a calm flame stays whole, a big one splits into tongues
	float bite = (1.0 - n) * mix(0.25, 1.0, wild) * (0.2 + f);
	dens = clamp(dens * 1.3 - bite * (0.55 + 0.7 * d), 0.0, 1.0);
	dens *= smoothstep(0.0, mix(0.05, 0.12, wild), f) * (1.0 - smoothstep(mix(0.82, 0.62, wild), 1.0, f));
	// how hot: dense and low is hottest; a pale core in the lower middle
	float core = (1.0 - smoothstep(0.0, 0.6, d)) * (1.0 - smoothstep(0.1, mix(0.55, 0.42, wild), f));
	float temp = clamp(dens * (1.05 - 0.55 * f) + core * 0.45 - (1.0 - dens) * 0.2, 0.0, 1.0);
	vec3 col = mix(c_tip, c_body, smoothstep(0.12, 0.55, temp));
	col = mix(col, c_core, smoothstep(0.62, 0.95, temp));
	// blue at a calm flame's root
	float rootb = root_amt * (1.0 - wild) * (1.0 - smoothstep(0.04, 0.2, f)) * smoothstep(0.1, 0.8, dens);
	col = mix(col, c_root, rootb * 0.75);
	float a = smoothstep(0.03, 0.55, dens);
	float breath = 0.92 + 0.16 * (n3(vec3(t * 0.38, seed * 3.1, 8.0)) - 0.5);
	// (the cool tips give little light and fade first: added over a pale sky, a strong red tip read as pink haze)
	float heat = smoothstep(0.02, 0.5, temp);
	vec3 em = col * a * (0.22 + 0.78 * heat) * glow * fc.w * breath;
	float cover = a * mix(0.08, 0.7, temp) * fc.w;
	// embers: a few sparks drifting up off a big fire, each fading as it climbs
	if (fc.y > 0.01) {
		float px = max(fwidth(f) * fsz.y / 1.25, 0.0005);
		for (int i = 0; i < 4; i++) {
			float fi = float(i);
			float per = 1.4 + 0.43 * fi;
			float ph = t / per + h3(vec3(seed, fi, 3.0));
			float k = fract(ph);
			float cyc = floor(ph);
			if (h3(vec3(seed, fi, cyc + 0.5)) < 0.3) {
				continue;
			}
			float ex = (h3(vec3(seed, fi, cyc)) - 0.5) * 0.9 + sin(k * 4.0 + fi * 2.0) * 0.14 * k;
			float ey = 0.3 + k * 0.95;
			vec2 dd = vec2((x0 - ex) * fsz.x * 0.5, (f - ey) * fsz.y / 1.25);
			float rr = max(0.004 + fsz.y * 0.006, px * 1.2);
			float shown = (0.004 + fsz.y * 0.006) / rr;
			float g = 1.0 - smoothstep(rr * 0.3, rr, length(dd));
			float life = smoothstep(0.0, 0.08, k) * (1.0 - k) * shown * shown;
			em += mix(c_core, c_body, k) * g * life * fc.y * 0.9;
		}
	}
	// a faint warm glow round a small flame (light only: it covers nothing), so a candle reads from across a room
	float hd = length(vec2(x0 * 1.1, (f - 0.38) * 1.5));
	em += c_body * (1.0 - smoothstep(0.0, 0.9, hd)) * (1.0 - smoothstep(0.0, 0.6, hd)) * 0.16 * (1.0 - wild) * fc.w * breath;
	// soft where it meets what it burns on
	float zs = texture(depth_tex, SCREEN_UV).r;
	vec4 sv = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, zs, 1.0);
	float scene = -sv.z / sv.w;
	float sf = clamp((scene + VERTEX.z) / max(0.1 * fsz.y, 0.006), 0.0, 1.0);
	ALBEDO = em * sf;
	ALPHA = clamp(cover * sf, 0.0, 1.0);
}
"""
