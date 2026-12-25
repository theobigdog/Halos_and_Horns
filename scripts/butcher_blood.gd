# The blood in the hellish butcher shop (butcher_shop.gd, butcher_shop_inside.gd), Dec 24: one shader over one sheet of shapes
# (assets/textures/butcher/blood.png, painted by tools/make_blood_atlas.py). Each splash is a single quad lying GAP over what it
# is on, all of them one mesh, "Blood". The sheet says how far inside the edge a spot is, how thick the blood lies there and how
# its surface slopes; the shader does the rest: nearly black where it is thick, red and see-through where it is thin, a wet shine
# that breaks at the raised rim, the rim itself drying brown. It creeps along the joints between tiles, soaks into wood along the
# grain and into brick, and beads on steel.
# Splashes, pools, wiped and trodden smears and handprints only: no runs or drips, here or anywhere on the shop (Ted, Dec 19).
# It is drawn before everything else you can see through (`render_priority`), and it leaves its depth: the grime laid over a
# floor would take turns with it otherwise as the camera moves.
extends RefCounted

const SHEET := "res://assets/textures/butcher/blood.png"
const GAP := 0.0036   # over the surface (test_faces.gd wants 3 mm between two faces)
# The sheet's cells, four to a row
enum { POOL, POOL_B, DRAG, TRODDEN, BURST, WIPE, HAND, DROPS }
# Each cell's painted part, in half cells from its middle: [u from, v from, u to, v to]
const PAINTED := [[-0.68, -0.461, 0.945, 0.574], [-0.699, -0.551, 0.875, 0.598], [-0.895, -0.43, 0.578, 0.461], [-0.863, -0.316, 0.781, 0.641],
		[-0.496, -0.465, 0.898, 0.773], [-0.914, -0.883, 0.918, 0.824], [-0.418, -0.727, 0.762, 0.816], [-1.0, -1.0, 1.0, 1.0]]
# ...and each of the sixteen drops', round its own middle
const DROP_BOX := [[-0.17, -0.25, 0.17, 0.165], [-0.225, -0.25, 0.22, 0.25], [-0.18, -0.115, 0.2, 0.12], [-0.19, -0.145, 0.165, 0.135]]   # (by row)
# What it lies on
enum { TILE, WOOD, STEEL, BRICK }
const HAND_HALF := 0.13   # half the handprint's cell in metres, for a big hand...
const HAND_UP := 0.032  # ...and its middle over the palm's


# One splash. c: the cell's middle ON the surface; right and up: the way its u and v run along it (square to each other); half: half
# the cell in metres (or that along u and along v). opts: "dry" 0 fresh to 1 (0.25), "creep" 0 to 3, how far along the joints or the
# grain (2), "lift" 0 to 3, a redder, lighter red for something dark (0: a print on black tiles is lost without it), "clip" Rect2 in metres from c along right and up (nothing beyond it is drawn: a block's edge), "part" [column, row] of
# four by four (one of the DROPS), "flip" true mirrors it (right still says where u runs).
static func lay(st: SurfaceTool, cell: int, c: Vector3, right: Vector3, up: Vector3, half, on: int, opts := {}) -> void:
	right = right.normalized()
	up = up.normalized()
	var h: Vector2 = half if half is Vector2 else Vector2(half, half)
	var flip: bool = opts.get("flip", false)
	var n := right.cross(up) * (-1.0 if flip else 1.0)
	var box: Array = PAINTED[cell]
	var lo := Vector2(box[0], box[1])
	var hi := Vector2(box[2], box[3])
	var mid := Vector2.ZERO    # (in the cell, half cells)
	if opts.has("part"):
		mid = Vector2(-0.75 + 0.5 * int(opts["part"][0]), 0.75 - 0.5 * int(opts["part"][1]))
		var db: Array = DROP_BOX[opts["part"][1]]
		lo = mid + Vector2(db[0], db[1])
		hi = mid + Vector2(db[2], db[3])
	if opts.has("clip"):
		var r: Rect2 = opts["clip"]
		lo = lo.max(r.position / h + mid)
		hi = hi.min(r.end / h + mid)
	if hi.x <= lo.x or hi.y <= lo.y:
		return
	var col := Color((float(on + 8 * int(opts.get("creep", 2))) * 8.0 + 4.0) / 255.0, (roundf(clampf(opts.get("dry", 0.25), 0.0, 1.0) * 15.0) * 16.0 + int(opts.get("lift", 0)) * 4.0 + 2.0) / 255.0,
			fposmod(c.x * 3.7 + c.y * 5.3 + c.z * 2.9, 1.0), clampf(minf(h.x, h.y), 0.0, 1.0))
	var corners := [Vector2(lo.x, lo.y), Vector2(hi.x, lo.y), Vector2(hi.x, hi.y), Vector2(lo.x, hi.y)]
	var order := [0, 2, 1, 0, 3, 2] if not flip else [0, 1, 2, 0, 2, 3]   # (clockwise seen from outside: Godot's front)
	for i: int in order:
		var p: Vector2 = corners[i]
		var d := (p - mid) * h
		st.set_color(col)
		st.set_normal(n)
		st.set_tangent(Plane(right, -1.0 if flip else 1.0))
		st.set_uv(Vector2((cell % 4 + 0.5 + p.x * 0.5) / 4.0, (cell / 4 + 0.5 - p.y * 0.5) / 2.0))
		st.add_vertex(c + right * d.x + up * d.y + n * GAP)


# A handprint with its palm's middle at c (s: its size, 1 a big hand).
static func hand(st: SurfaceTool, c: Vector3, right: Vector3, up: Vector3, s: float, on: int, dry := 0.4, lift := 3) -> void:
	lay(st, HAND, c + up * HAND_UP * s, right, up, HAND_HALF * s, on, {"dry": dry, "creep": 0, "lift": lift})


# A drop r across its middle, one of sixteen: `i` which (0..3 round, 4..7 a crown of points, 8..11 thrown along right, 12..15 two run into one).
static func drop(st: SurfaceTool, c: Vector3, right: Vector3, up: Vector3, r: float, i: int, on: int, dry := 0.25) -> void:
	lay(st, DROPS, c, right, up, r / 0.125, on, {"part": [i % 4, i / 4], "dry": dry, "creep": 0})


const SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back, diffuse_burley, specular_schlick_ggx;
uniform sampler2D sheet : filter_linear_mipmap_anisotropic, repeat_disable, hint_default_black;
varying vec3 lp;
varying flat vec3 on_n;
varying float wet;         // fragment() to light()
varying flat vec4 what;   // r: what it lies on and how far it creeps, g: how dry and how much lighter, b: a number of its own, a: half the cell in metres

float hv(ivec2 p) {
	uint h = uint(p.x) * 374761393u + uint(p.y) * 668265263u;
	h = (h ^ (h >> 13u)) * 1274126177u;
	h = h ^ (h >> 16u);
	return float(h & 65535u) / 65535.0;
}
float vn(vec2 x) {
	ivec2 i = ivec2(floor(x));
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hv(i), hv(i + ivec2(1, 0)), f.x), mix(hv(i + ivec2(0, 1)), hv(i + ivec2(1, 1)), f.x), f.y);
}

void vertex() {
	lp = VERTEX;
	on_n = NORMAL;
	what = COLOR;
}

void fragment() {
	int code = int(what.r * 255.0 / 8.0);
	int on = code - (code / 8) * 8;
	float creep = float(code / 8) * 0.5;
	int two = int(what.g * 255.0 + 0.5);
	float dry = float(two / 16) / 15.0;
	float lift = float((two - (two / 16) * 16) / 4) / 3.0;
	float half_m = max(what.a, 0.02);
	vec4 s = texture(sheet, UV);
	// along the surface in metres, the way house_kit.gd's tiles are laid out: the same joints
	vec3 n0 = normalize(on_n);
	vec3 t0 = abs(n0.y) > 0.995 ? vec3(1.0, 0.0, 0.0) : normalize(cross(vec3(0.0, 1.0, 0.0), n0));
	vec2 q = vec2(dot(lp, t0), dot(lp, cross(n0, t0)));
	float px = max(max(fwidth(q.x), fwidth(q.y)), 0.00002);
	float d = (s.r - 0.5) * 2.0 * 26.0 / 512.0 * 2.0 * half_m;   // metres inside the edge
	float thick = s.g;
	vec2 tilt = (s.ba - 128.0 / 255.0) * 2.0;
	float seed = what.b * 61.0;

	float joint = 0.0;
	vec2 dip = vec2(0.0);
	float soak = 0.0;
	if (on == 0) {
		// tiles, 30 cm: it creeps out along the joints, lies deeper in them and sags a little over them
		vec2 f = fract(q / 0.3);
		vec2 near = min(f, 1.0 - f) * 0.3;
		vec2 j = 1.0 - smoothstep(vec2(0.0018), vec2(0.0052), near);
		joint = max(j.x, j.y);
		float run = j.x > j.y ? q.y : q.x;
		d += joint * creep * (0.003 + 0.016 * vn(vec2(run * 23.0 + seed, floor(q.x / 0.3 + 0.5) + floor(q.y / 0.3 + 0.5) * 7.0)));
		vec2 side = sign(0.5 - f);
		dip = side * smoothstep(vec2(0.0), vec2(0.004), near) * (1.0 - smoothstep(vec2(0.004), vec2(0.009), near)) * 0.4 * (1.0 - 0.75 * thick);
	} else if (on == 1) {
		// wood: into the grain (it runs along z on the blocks)
		float g = vn(vec2(q.x * 330.0, q.y * 13.0) + seed) * 0.6 + vn(vec2(q.x * 120.0, q.y * 6.0) + seed) * 0.4;
		d += (g - 0.5) * 0.013 * creep;
		soak = 0.55 + 0.45 * g;
	} else if (on == 3) {
		float g = vn(q * 170.0 + seed) * 0.6 + vn(q * 420.0) * 0.4;
		d += (g - 0.5) * 0.007;
		soak = 0.8 * g + 0.25;
	}
	d += (vn(q * 240.0 + seed) - 0.5) * 0.0011;
	float w = max(fwidth(d) * 0.75, 0.00002);
	float cover = smoothstep(-w, w, d);
	if (cover < 0.012) { discard; }

	// dried: a brown line round the rim, thin smears first, in patches
	float patches = vn(q * 34.0 + seed) * 0.65 + vn(q * 95.0 + seed) * 0.35;
	float rim = 1.0 - smoothstep(0.0, 0.0022 + 0.006 * patches * min(half_m * 2.5, 1.0), d);
	thick = clamp(thick + joint * 0.4 * step(0.02, thick + d * 20.0), 0.0, 1.0);
	float dried = clamp(dry * 0.9 + 0.75 * rim * (0.35 + 0.65 * patches) + (1.0 - smoothstep(0.08, 0.34, thick)) * 0.35 - (1.0 - dry) * 0.18 * thick, 0.0, 1.0);
	dried = max(dried, soak * 0.7 * (1.0 - 0.6 * thick));

	vec3 thin_c = mix(vec3(0.205, 0.0060, 0.0050), vec3(0.46, 0.0100, 0.0085), lift);
	vec3 body_c = mix(vec3(0.090, 0.0018, 0.0026), vec3(0.30, 0.0050, 0.0060), lift);
	vec3 deep_c = mix(vec3(0.024, 0.0005, 0.0012), vec3(0.120, 0.0016, 0.0030), lift);
	vec3 dry_c = mix(vec3(0.055, 0.0065, 0.0048), vec3(0.200, 0.0120, 0.0080), lift);
	vec3 col = mix(thin_c, body_c, smoothstep(0.06, 0.46, thick));
	col = mix(col, deep_c, smoothstep(0.46, 0.98, thick) * (1.0 - 0.35 * soak));
	col = mix(col, dry_c, dried * (0.28 + 0.5 * rim));
	col *= 0.92 + 0.16 * patches;

	vec3 nrm = normalize(NORMAL + (TANGENT * tilt.x + BINORMAL * tilt.y) * 1.7 * (1.0 - 0.5 * soak));
	vec3 tv = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(t0, 0.0)).xyz);
	vec3 bv = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(cross(n0, t0), 0.0)).xyz);
	NORMAL = normalize(nrm + tv * dip.x + bv * dip.y);
	ALBEDO = col;
	// the lamps shine in it (light(), below); the sky hardly does: seen low it laid a gray skin over the red, and the pool on the
	// roof's block looked like water
	wet = (1.0 - 0.85 * dried) * (1.0 - 0.6 * soak) * mix(0.05, 1.0, smoothstep(0.1, 0.45, length(tilt) + 0.5 * length(dip)));
	ROUGHNESS = clamp(mix(0.2, 0.62, dried * 0.85) + soak * 0.15 + smoothstep(0.002, 0.02, px) * 0.1, 0.05, 0.9);
	SPECULAR = mix(0.85, 0.3, dried);
	RADIANCE = vec4(0.0, 0.0, 0.0, 0.82);
	ALPHA = cover * mix(0.44, 0.985, smoothstep(0.03, 0.42, thick + joint * 0.3)) * (on == 3 ? 0.72 + 0.28 * soak : 1.0);
}

// Its own shine: a building's lamps have no specular (light_specular 0: no orb mirrored in glossy things), and blood without one
// is paint. A sharp glint and a soft sheen, both on the sloped rim (`wet`) and hardly any on the flat of a pool: that is one mirror,
// and a neon lamp seen low along the floor turned all of it pink. Each lamp's share is held down for the same reason.
void light() {
	float nl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	DIFFUSE_LIGHT += nl * ATTENUATION * LIGHT_COLOR / PI;
	float nh = clamp(dot(NORMAL, normalize(VIEW + LIGHT)), 0.0001, 1.0);
	vec3 lit = nl * ATTENUATION * mix(LIGHT_COLOR, vec3(dot(LIGHT_COLOR, vec3(0.3, 0.5, 0.2))), 0.5);
	vec3 glint = lit * 0.4 * pow(nh, 160.0);
	vec3 sheen = lit * 0.04 * pow(nh, 20.0);
	SPECULAR_LIGHT += wet * (glint / (1.0 + 4.0 * max(glint.r, max(glint.g, glint.b))) + sheen / (1.0 + 25.0 * max(sheen.r, max(sheen.g, sheen.b))));
}
"""

static var _mat: ShaderMaterial


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = Shader.new()
		_mat.shader.code = SHADER
		_mat.set_shader_parameter("sheet", load(SHEET))
		_mat.render_priority = -2
	return _mat


static func bucket(k: Dictionary) -> SurfaceTool:
	if not k.has("blood"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		k["blood"] = st
	return k["blood"]
