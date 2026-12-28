# The surfaces of the rooms and the catwalk of the map Halo Works (halo_works_room.gd, halo_works_walk.gd): painted steel with rivets,
# brick with or without limewash, glazed tile, painted boards, chequered plate, clear window glass. One shader each with only its own
# substance in it, as museum_room_shaders.gd, whose helpers and plaster it uses: walls fill the screen.
# UV in meters unless a surface says otherwise; COLOR as seen, its alpha as each one says; UV2.y a number of its own.
# No textures, no particles, no instance uniforms.
extends RefCounted

const MS = preload("res://scripts/museum_room_shaders.gd")

# The same surface under a second name, drawn into a light's shadows as well (walls are not, what stands free in the sun is).
const CAST := {"hr_frame": "hr_steel", "hr_plate": "hr_plate", "hr_back": "hr_plaster", "hr_deck": "hr_board"}
const SAME := {"hr_plaster": "mr_plaster", "hr_gilt": "mr_gilt", "hr_paint": "mr_paint", "hr_opal": "mr_paint"}

# A thin line as a pixel p meters wide sees it: never narrower than the pixel, but fainter by as much, so far lines go gray together and
# don't swim. d: how far from its middle, w: half its width.
const THIN := """
float thin(float d, float w, float p) { float h = max(w, p * 0.75); float s = max(w * 0.35, p * 0.75); return (1.0 - smoothstep(h - s, h + s, d)) * w / h; }
"""

const GLASS := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled;
void fragment() {
	float f = pow(1.0 - clamp(abs(dot(normalize(NORMAL), VIEW)), 0.0, 1.0), 4.0);
	ALBEDO = vec3(1.0, 0.95, 0.84);
	ROUGHNESS = 0.1;
	ALPHA = 0.06 + 0.4 * f;
}
"""

const BODY := {
	# Painted steel. UV2.y: how wide this strip is, with a row of rivets down each edge (UV.x across it from its edge, UV.y along); 0: none.
	"hr_steel": """
	float big = fb2(UV * 2.3 + 5.0);
	col *= 0.9 + 0.17 * big;
	float up = smoothstep(-0.5, 0.9, (INV_VIEW_MATRIX * vec4(reflect(-VIEW, nn), 0.0)).y);
	if (sd > 0.0) {
		float s = u < sd * 0.5 ? 1.0 : -1.0;
		vec2 p = vec2(min(u, sd - u) - 0.042, (fract(v / 0.14) - 0.5) * 0.14);
		float r = length(p);
		float vis = seen(11.0, far);
		float on = (1.0 - smoothstep(0.0165, 0.0185, r)) * vis;
		nn = tip(nn, VERTEX, UV, vec2(-p.x * s, -p.y) * 62.0 * on);
		col *= 1.0 - 0.42 * vis * (1.0 - on) * (1.0 - smoothstep(0.017, 0.032, length(p + vec2(0.0, 0.004))));
		col *= 1.0 + 0.14 * on;
	}
	col *= 0.86 + 0.24 * up;
	rough = 0.46;
	spec = 0.45;
""",
	# Brick in running bond, 22 x 7.3 cm. COLOR: the brick; alpha: how much limewash is on it (0 none).
	"hr_brick": """
	vec2 q = UV / vec2(0.22, 0.073);
	float row = floor(q.y);
	q.x += 0.5 * mod(row, 2.0);
	vec2 id = vec2(floor(q.x), row);
	vec2 f = q - id;
	vec2 d = min(f, 1.0 - f) * vec2(0.22, 0.073);
	float h1 = h2(id + 3.7);
	float h3 = h2(id * 1.7 + 11.0);
	vec2 pix = fwidth(UV);
	float vis = min(seen(14.0, pix.y), seen(4.5, pix.x));
	float close = seen(110.0, far);
	float grit = mix(0.5, n2(UV * 90.0), seen(60.0, far));
	float big = fb2(UV * 0.9 + 2.0);
	float chip = (n2(UV * 60.0) - 0.5) * 0.004 * close;
	float joint = max(thin(d.y + chip, 0.0048, pix.y), thin(d.x + chip, 0.0048, pix.x));
	vec3 brick = col * (0.72 + 0.5 * h1) * (0.88 + 0.24 * grit);
	brick = mix(brick, brick * vec3(0.62, 0.6, 0.66), step(0.86, h3));
	vec3 mortar = mix(vec3(0.6, 0.55, 0.48), col, 0.3);
	brick = mix(mix(col * 0.93, brick, vis), mortar, joint);
	vec3 wash = vec3(0.9, 0.87, 0.8) * (0.9 + 0.12 * big) * (1.0 - 0.1 * joint);
	float worn = smoothstep(al - 0.16, al + 0.16, big * 0.7 + h1 * 0.3 * vis + 0.15 * (1.0 - vis));
	col = al < 0.02 ? brick : mix(wash, mix(brick, wash, 0.25), worn);
	col *= 0.9 + 0.16 * big;
	vec2 g = vec2(0.0);
	if (d.x < 0.007) { g.x = f.x < 0.5 ? 0.55 : -0.55; }
	if (d.y < 0.007) { g.y = f.y < 0.5 ? 0.55 : -0.55; }
	nn = tip(nn, VERTEX, UV, g * close);
	rough = 0.9;
	spec = 0.15;
""",
	# Glazed tiles, 15 cm square, each with a glaze of its own. COLOR: the glaze.
	"hr_tile": """
	vec2 q = UV / 0.15;
	vec2 id = floor(q);
	vec2 f = q - id;
	vec2 d = min(f, 1.0 - f) * 0.15;
	vec2 pix = fwidth(UV);
	float vis = seen(7.0, far);
	float close = seen(90.0, far);
	float h1 = h2(id + 9.1);
	float joint = max(thin(d.x, 0.0026, pix.x), thin(d.y, 0.0026, pix.y));
	col *= 0.93 + 0.1 * h1 * vis + 0.05 * n2(UV * 5.0);
	vec2 tilt = (vec2(h1, h2(id * 2.3)) - 0.5) * 0.03;
	vec2 rim = vec2(d.x < 0.009 ? (f.x < 0.5 ? 0.25 : -0.25) : 0.0, d.y < 0.009 ? (f.y < 0.5 ? 0.25 : -0.25) : 0.0);
	nn = tip(nn, VERTEX, UV, tilt * vis + rim * close);
	float up = smoothstep(-0.4, 0.8, (INV_VIEW_MATRIX * vec4(reflect(-VIEW, nn), 0.0)).y);
	col *= 0.86 + 0.22 * up;
	col += vec3(1.0, 0.95, 0.85) * pow(1.0 - clamp(dot(nn, VIEW), 0.0, 1.0), 4.0) * 0.14;
	col = mix(col, vec3(0.62, 0.6, 0.56), joint * 0.7);
	rough = mix(0.4, 0.85, joint);
	spec = 0.5;
""",
	# Painted boards, 14 cm wide, run along UV.x.
	"hr_board": """
	float n = floor(v / 0.14);
	float y = fract(v / 0.14);
	float d = min(y, 1.0 - y) * 0.14;
	float vis = seen(7.0, far);
	float h1 = h2(vec2(n, 4.0));
	float grain = n2(vec2(u * 2.2 + h1 * 40.0, v * 95.0)) * seen(140.0, far);
	col *= 0.9 + 0.12 * h1 * vis + 0.07 * grain;
	col *= 1.0 - 0.5 * thin(d, 0.0034, fwidth(v));
	rough = 0.8;
""",
	# Chequered plate: short raised bars, every other one turned; the paint is gone from their backs.
	"hr_plate": """
	vec2 q = UV / 0.052;
	vec2 id = floor(q);
	vec2 f = (q - id - 0.5) * 0.052;
	float t = mod(id.x + id.y, 2.0) < 0.5 ? 1.0 : -1.0;
	vec2 p = vec2(f.x + f.y * t, f.y - f.x * t) * 0.7071;
	float vis = seen(24.0, far);
	float e = length(vec2(p.x / 0.021, p.y / 0.0062));
	float on = (1.0 - smoothstep(0.75, 1.0, e)) * vis;
	float big = fb2(UV * 0.8);
	col *= 0.86 + 0.22 * big;
	float bare = smoothstep(0.36, 0.7, fb2(UV * 1.3 + 7.0));
	col = mix(col, mix(col * 1.18, vec3(0.62, 0.62, 0.6), bare), max(on, 0.22 * (1.0 - vis)));
	col *= 1.0 - 0.2 * vis * (smoothstep(1.0, 1.1, e) - smoothstep(1.1, 1.7, e));
	vec2 gq = vec2(p.x / (0.021 * 0.021), p.y / (0.0062 * 0.0062)) * 0.0024 * step(0.55, e) * step(e, 1.0);
	nn = tip(nn, VERTEX, UV, -vec2(gq.x - gq.y * t, gq.x * t + gq.y) * 0.7071 * vis);
	rough = 0.5;
	spec = 0.45;
""",
}

static var _mats := {}


static func owns(b: String) -> bool:
	return b.begins_with("hr_") or MS.owns(b)


static func material(b: String) -> Material:
	b = CAST.get(b, b)
	b = SAME.get(b, b)
	if MS.owns(b):
		return MS.material(b)
	if not _mats.has(b):
		var m := ShaderMaterial.new()
		var code := GLASS
		if b == "hr_glass":
			m.render_priority = 1
		else:
			code = "shader_type spatial;\nrender_mode diffuse_burley, cull_back;\n" + MS.FUNCS + THIN + MS.FRAG.replace("BODY", BODY[b])
		m.shader = load("res://scripts/shader_ahead.gd").of(code)
		_mats[b] = m
	return _mats[b]


static func dress(mi: MeshInstance3D, b: String) -> void:
	if MS.owns(b):
		MS.dress(mi, b)
	elif not CAST.has(b):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# (fx_warmup.gd: one of each shader made here)
static func materials() -> Array:
	return (BODY.keys() + ["hr_glass", "hr_plaster", "hr_gilt", "hr_paint"]).map(material)
