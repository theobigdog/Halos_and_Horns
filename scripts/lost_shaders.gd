# The surfaces of lost_barn.gd and lost_racks.gd: painted boards, sawn beams, planks, the warehouse's concrete floor with its painted
# lanes, noon seen through a pane. One shader each with only its own substance in it: these are walls and floors, and they fill the screen.
# UV in meters unless a surface says otherwise; COLOR as seen, its alpha as each one says; UV2.y a number of its own.
# No textures but the one with the marks painted on the floor (tools/make_lost_floor.py), no particles, no instance uniforms.
extends RefCounted

const WD = preload("res://scripts/well_done_shaders.gd")
const MS = preload("res://scripts/museum_room_shaders.gd")   # (its noise and its frame of a fragment shader)

# Surfaces that are the kits' own.
const SAME := {"lf_brass": "x_gilt", "lf_iron": "x_iron", "lf_lacquer": "x_lacquer", "lf_wood": "x_boards", "lf_canvas": "x_cloth", "lf_rope": "x_rope"}
const NO_SHADOW := ["lf_shell", "lf_sky", "lf_bulb", "lf_beam", "lf_floor", "lf_small"]
const BOTH := ["lf_paint", "lf_roof"]                         # (their backs are toward the sun: they throw a shadow from either side)

const BODY := {
	# Boards standing up, painted: u across them, v up. Alpha: how much of the paint is still there (1 all of it).
	"lf_paint": """
	float bi = floor(u / 0.19);
	float bf = fract(u / 0.19);
	float own = h2(vec2(bi, 7.0 + sd));
	float edge = min(bf, 1.0 - bf) * 0.19;
	float near = seen(5.0, far);
	vec2 q = vec2(u * 24.0 + bi * 3.7, v * 1.7 + own * 40.0);
	float grain = n2(q + n2(q * 0.31) * 1.8);
	float fine = n2(vec2(u * 170.0, v * 5.0 + own * 9.0));
	float patch_ = fb2(vec2(u * 2.6 + own * 5.0, v * 1.1 + own * 17.0));
	float foot = 1.0 - smoothstep(0.05, 0.75, v);
	float bare = smoothstep(0.62, 0.8, patch_ * 0.62 + grain * 0.3 + foot * 0.16 + (1.0 - al) * 0.5 + 0.12 * (1.0 - smoothstep(0.0, 0.02, edge)));
	vec3 wood = vec3(0.56, 0.455, 0.335) * (0.8 + 0.3 * grain + 0.14 * (fine - 0.5) * seen(170.0, far));
	vec3 paint = col * (0.93 + 0.1 * own) * (0.965 + 0.07 * (grain - 0.5) * seen(24.0, far) + 0.07 * (fb2(vec2(u, v) * 0.45) - 0.5));
	paint *= 1.0 - 0.13 * foot * fb2(vec2(u * 1.7, v * 6.0));
	col = mix(paint, wood, bare * near * 0.85);
	float gap = 1.0 - smoothstep(0.0025, 0.0055 + far, edge);
	col *= 1.0 - 0.5 * gap * seen(9.0, far);
	vec2 nail = vec2(abs(bf - 0.5) * 0.19 - 0.055, (fract(v / 1.15 + 0.3) - 0.5) * 1.15);
	float head = 1.0 - smoothstep(0.0035, 0.0055, length(nail));
	col = mix(col, vec3(0.3, 0.24, 0.2), head * 0.6 * seen(60.0, far));
	nn = tip(nn, VERTEX, UV, vec2((bf < 0.5 ? -1.0 : 1.0) * (1.0 - smoothstep(0.003, 0.012, edge)) * 0.5 + (own - 0.5) * 0.035, (grain - 0.5) * 0.05) * near);
	rough = mix(0.72, 0.9, bare);
	spec = mix(0.32, 0.15, bare);
""",
	# A sawn beam (finish_kitchen_fittings.gd's board(): u along the grain, past 50 an end; alpha 1 the wood, 0 a rubbed edge).
	"lf_timber": """
	if (u > 50.0) {
		vec2 c = vec2(u - 100.0, v) * 60.0;
		float ring = sin(length(c + (sd - 0.5) * 6.0) * 3.4 + n2(c * 0.4 + sd * 9.0) * 3.0);
		col *= 0.72 + 0.09 * ring * seen(30.0, far) + 0.12 * n2(c * 0.7 + sd * 5.0);
	} else {
		vec2 q = vec2(u * 1.5, v * 23.0) + sd * 37.0;
		float bend_ = n2(q * vec2(0.55, 0.12)) * 3.4;
		float grain = n2(q + vec2(0.0, bend_));
		float fine = n2(vec2(u * 6.0, v * 190.0) + sd * 11.0);
		float big = fb2(vec2(u * 0.55, v * 2.6) + sd * 19.0);
		col *= 0.8 + 0.27 * big + 0.24 * (grain - 0.5) * seen(23.0, far) + 0.13 * (fine - 0.5) * seen(190.0, far);
		float cell = floor(u / 1.7 + sd * 3.0);
		float along = fract(u / 1.7 + sd * 3.0);
		float line_ = abs(v - (h2(vec2(cell, 3.0 + sd * 50.0)) - 0.5) * 0.16 - 0.012 * sin(u * 2.3 + cell));
		float wide = 0.0035 * smoothstep(0.0, 0.3, along) * smoothstep(1.0, 0.6, along) * step(0.45, h2(vec2(cell, 9.0 + sd * 31.0)));
		float crack = (1.0 - smoothstep(wide * 0.5, wide + 0.001 + far, line_)) * step(0.0005, wide);
		col *= 1.0 - 0.42 * crack * seen(45.0, far);
		nn = tip(nn, VERTEX, UV, vec2(0.0, (grain - 0.5) * 0.12) * seen(23.0, far));
	}
	col = mix(col * 1.16 + 0.035, col, smoothstep(0.0, 0.8, al));
	rough = mix(0.62, 0.8, al);
	spec = 0.22;
""",
	# Old brown board, or paper pasted on it: u along its flutes, v across them. Alpha: 1 whole, 0 rubbed pale at an edge.
	"lf_card": """
	vec2 q = vec2(u, v) + sd * 7.0;
	float big = fb2(q * 5.0);
	float flute = cos(v * 1496.0);
	float fiber = n2(q * vec2(70.0, 260.0));
	float speck = smoothstep(0.86, 0.96, n2(q * vec2(120.0, 190.0) + 20.0));
	col *= 0.86 + 0.24 * big + 0.035 * flute * seen(238.0, far) + 0.1 * (fiber - 0.5) * seen(260.0, far) - 0.12 * speck * seen(190.0, far);
	float bare = (1.0 - al) * smoothstep(0.3, 0.75, n2(q * 43.0) * 0.7 + (1.0 - al) * 0.45);
	col = mix(col, vec3(0.75, 0.6, 0.42) * (0.88 + 0.2 * fiber), bare * 0.7);
	nn = tip(nn, VERTEX, UV, vec2(0.0, sin(v * 1496.0) * 0.12) * seen(238.0, far));
	rough = 0.92;
	spec = 0.14;
""",
	# A lit bulb.
	"lf_bulb": """
	glow = col * 1.7;
	rough = 0.3;
""",
	# Planks lying side by side, u along them. Alpha 1: a floor walked on for ages; 0: the inside of the roof.
	"lf_roof": """
	float w_ = mix(0.2, 0.24, al);
	float bi = floor(v / w_);
	float bf = fract(v / w_);
	float long_ = 3.6 + 1.3 * h2(vec2(bi, 2.0));
	float at = u / long_ + h2(vec2(bi, 5.0));
	float cut = floor(at);
	float own = h2(vec2(bi, cut + 11.0));
	float edge = min(min(bf, 1.0 - bf) * w_, min(fract(at), 1.0 - fract(at)) * long_);
	vec2 q = vec2(u * 1.3 + own * 31.0, v * 25.0 + own * 17.0);
	float grain = n2(q + vec2(0.0, n2(q * vec2(0.6, 0.13)) * 3.0));
	float fine = n2(vec2(u * 6.0 + own * 7.0, v * 180.0));
	col *= (0.8 + 0.3 * own) * (0.95 + 0.26 * (grain - 0.5) * seen(25.0, far) + 0.12 * (fine - 0.5) * seen(180.0, far));
	col *= 0.93 + 0.14 * fb2(UV * 0.5 + 4.0);
	float worn = al * smoothstep(0.42, 0.75, fb2(UV * vec2(0.7, 0.9) + 9.0));
	col = mix(col, vec3(dot(col, vec3(0.34))) * vec3(1.13, 1.06, 0.95) + 0.05, worn * 0.5);
	col *= 1.0 - 0.5 * (1.0 - smoothstep(0.002, 0.005 + far, edge)) * seen(9.0, far);
	nn = tip(nn, VERTEX, UV, vec2(0.0, (bf < 0.5 ? -1.0 : 1.0) * (1.0 - smoothstep(0.002, 0.012, min(bf, 1.0 - bf) * w_)) * 0.45 + (own - 0.5) * 0.03 + (grain - 0.5) * 0.08) * seen(7.0, far));
	rough = 0.78 - 0.16 * worn;
	spec = 0.22;
""",
	# The warehouse floor: old concrete in slabs, polished by feet, with painted lanes and arrows. UV is the place in the hall.
	"lf_floor": """
	vec2 p = UV;
	vec2 slab = vec2(4.0, 4.0);
	vec2 si = floor(p / slab);
	vec2 sf = abs(fract(p / slab) - 0.5) * slab;
	float joint = min(slab.x * 0.5 - sf.x, slab.y * 0.5 - sf.y);
	float big = fb2(p * 0.33 + 5.0);
	float mid_ = fb2(p * 1.9 + h2(si) * 30.0);
	float grit = n2(p * 95.0);
	float dots_ = n2(p * 41.0 + 7.0);
	col *= 0.86 + 0.17 * big + 0.12 * (mid_ - 0.5) + 0.05 * (h2(si + 3.0) - 0.5) + 0.07 * (grit - 0.5) * seen(95.0, far) + 0.035 * (smoothstep(0.66, 0.86, dots_) - 0.1) * seen(41.0, far);
	float stain = smoothstep(0.6, 0.78, fb2(p * 0.85 + 21.0));
	col *= 1.0 - 0.13 * stain;
	float shine = smoothstep(0.35, 0.7, fb2(p * vec2(0.5, 0.55) + 13.0));
	// cracks: where two slow noises meet
	float cn = n2(p * 0.62 + n2(p * 2.1) * 0.55 + 40.0);
	float cs = fwidth(cn) / max(far, 0.00001);   // (how steep: where the noise lies flat a crack would be a puddle)
	float cr = abs(cn - 0.5) / max(cs, 0.3);
	col *= 1.0 - 0.22 * (1.0 - smoothstep(0.001, 0.0025 + far * 0.8, cr)) * smoothstep(0.3, 0.6, cs) * smoothstep(0.6, 0.66, n2(p * 0.21 + 3.0)) * seen(30.0, far);
	// the sea of Lost at Sea, rolled on in two blues, its beach, and dry land round the shrine; a worn linoleum in Lost Appetite
	float wob = 0.42 * sin(p.y * 0.8 + 1.0) + 0.17 * sin(p.y * 2.1);
	float sea = max(p.x + 16.1 + wob, p.y + 6.75 + 0.2 * sin(p.x * 1.3));
	vec2 isle = p - vec2(-19.0, -15.0);
	sea = max(sea, 2.35 + 0.13 * sin(atan(isle.y, isle.x) * 5.0) - length(isle));
	float edge = 0.006 + far * 0.7;
	float worn = smoothstep(0.24, 0.4, fb2(p * 2.3 + 90.0) * 0.72 + grit * 0.16 + 0.1);
	float wet = (1.0 - smoothstep(-edge, edge, sea)) * worn;
	float roll_ = n2(vec2(p.x * 0.9, p.y * 7.0) + 3.0);
	vec3 water = mix(vec3(0.33, 0.62, 0.66), vec3(0.2, 0.43, 0.56), smoothstep(-0.95 - edge, -0.95 + edge, -sea - 1.9 - 0.3 * sin(p.y * 1.1 + p.x * 0.7))) * (0.88 + 0.2 * roll_);
	col = mix(col, water, wet * 0.8);
	float sand = max(max(p.x + 11.35 + 0.12 * sin(p.y * 1.7), p.y + 6.75), -sea);
	col = mix(col, vec3(0.8, 0.66, 0.42) * (0.86 + 0.2 * mid_ + 0.12 * grit), (1.0 - smoothstep(-edge, edge, sand)) * worn * 0.62);
	vec2 lp = p - vec2(19.3, 17.7);
	float lino = max(abs(lp.x) - 6.9, abs(lp.y) - 4.5);
	vec2 li = floor(lp / 0.6);
	vec2 lf = abs(fract(lp / 0.6) - 0.5) * 0.6;
	float tile = lino > -0.3 ? 2.0 : mod(li.x + li.y, 2.0);
	float there = (1.0 - smoothstep(-edge, edge, lino)) * step(h2(li + 4.0), 0.972);
	vec3 lc = tile > 1.5 ? vec3(0.42, 0.13, 0.1) : (tile > 0.5 ? vec3(0.66, 0.25, 0.16) : vec3(0.83, 0.78, 0.66));
	lc *= (0.9 + 0.14 * h2(li + 9.0)) * (0.84 + 0.2 * big + 0.1 * mid_) * (1.0 - 0.3 * (1.0 - smoothstep(0.0, 0.004 + far * 0.6, 0.3 - max(lf.x, lf.y))) * seen(8.0, far));
	col = mix(col, lc, there * 0.93);
	shine = max(shine, there * 0.8);
	// lanes, and arrows on them that never agree
	float lane = 9.0;
	lane = min(lane, max(abs(p.y - 10.75) - 0.045, abs(p.x) - 27.4));
	lane = min(lane, max(abs(abs(p.x) - 10.75) - 0.045, abs(p.y - 2.5) - 8.25));
	lane = min(lane, max(abs(p.y + 11.6) - 0.045, abs(p.x + 0.05) - 10.65));
	float ring_ = abs(length((p - vec2(0.0, -1.0)) * vec2(1.0, 1.06)) - 12.6) - 0.045;
	ring_ = max(ring_, abs(p.x) - 10.7);
	lane = min(lane, max(ring_, p.y - 10.7));
	float arrow = 9.0;
	for (int i = 0; i < 9; i++) {
		vec3 a = vec3[](vec3(-10.05, 9.4, 1.5708), vec3(-12.2, -11.6, 3.1416), vec3(17.0, 11.35, 3.1416), vec3(24.0, 11.35, 0.0), vec3(-8.9, 11.35, 3.1416), vec3(4.0, 13.2, -1.5708),
			vec3(-10.05, 6.0, 1.5708), vec3(10.05, 3.0, -1.5708), vec3(10.05, -4.2, 1.5708))[i];
		vec2 q = p - a.xy;
		q = vec2(q.x * cos(a.z) + q.y * sin(a.z), -q.x * sin(a.z) + q.y * cos(a.z));
		float shaft = max(abs(q.x + 0.3) - 0.5, abs(q.y) - 0.07);
		float tip_ = max(-(q.x - 0.2), abs(q.y) + (q.x - 0.72) * 0.55);
		arrow = min(arrow, min(shaft, tip_));
	}
	float mark = min(lane, arrow);
	vec2 told = texture(marks, p / vec2(56.0, 48.0) + 0.5).rg;   // (how far inside the paint, and which paint)
	float stencil = (0.5 - told.r) * 0.24;
	float kept = smoothstep(0.32, 0.46, fb2(p * 3.1 + 60.0) * 0.7 + grit * 0.18 + 0.12);
	float on_ = (1.0 - smoothstep(-far * 0.5, 0.004 + far * 0.7, mark)) * kept;
	col = mix(col, mix(vec3(0.87, 0.66, 0.16), vec3(0.88, 0.86, 0.79), step(arrow, lane)) * (0.92 + 0.12 * mid_), on_ * 0.82);
	float ink = floor(told.g * 3.0 + 0.5);
	vec3 ic = ink < 0.5 ? vec3(0.87, 0.66, 0.16) : (ink < 1.5 ? vec3(0.9, 0.88, 0.81) : (ink < 2.5 ? vec3(0.3, 0.52, 0.72) : vec3(0.68, 0.17, 0.12)));
	col = mix(col, ic * (0.92 + 0.12 * mid_), (1.0 - smoothstep(-far * 0.4, 0.003 + far * 0.6, stencil)) * mix(kept, 1.0, 0.45) * 0.88);
	float g_ = 1.0 - smoothstep(0.004, 0.008 + far * 0.8, joint);
	col *= 1.0 - 0.36 * g_ * seen(12.0, far);
	nn = tip(nn, VERTEX, UV, vec2(n2(p * 30.0 + 1.7) - n2(p * 30.0), n2(p * 30.0 + vec2(5.1, 1.2)) - n2(p * 30.0 + 3.0)) * 0.02 * seen(30.0, far));
	rough = mix(0.72, 0.42, shine * (1.0 - stain * 0.5));
	spec = 0.34;
""",
}

# Noon, seen through a pane by the way one looks: no picture on the glass, so it lies far behind it. UV counts panes.
const SKY := """
void fragment() {
	vec3 at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 d = normalize(at - CAMERA_POSITION_WORLD);
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float face = abs(dot(d, n));
	if (!FRONT_FACING) { d = reflect(d, n); }
	vec2 id = floor(UV);
	vec2 f = UV - id;
	vec2 lean = vec2(h2(id + 1.0), h2(id + 13.0)) - 0.5;
	d = normalize(d + vec3(lean.x, lean.y * 0.6, lean.x * lean.y) * 0.05);   // (no two panes sit quite alike)
	float y = max(d.y, 0.0);
	vec3 c = mix(vec3(0.83, 0.9, 0.95), vec3(0.47, 0.69, 0.92), smoothstep(0.0, 0.42, y));
	c = mix(c, vec3(0.25, 0.5, 0.85), smoothstep(0.4, 1.0, y));
	vec2 p = d.xz / (y + 0.22) * 1.25;
	float a = fb2(p * 1.1 + 4.0) * 0.72 + fb2(p * 3.3 + n2(p * 1.7) * 1.4) * 0.28;
	float puff = smoothstep(0.5, 0.66, a);
	float lit = smoothstep(0.5, 0.86, a + 0.09 * n2(p * 7.0));
	c = mix(c, mix(vec3(0.78, 0.84, 0.91), vec3(1.0, 0.995, 0.97), lit), puff * smoothstep(0.02, 0.2, y + 0.04));
	c = mix(c, vec3(0.7, 0.79, 0.72), (1.0 - smoothstep(-0.12, 0.0, d.y)) * 0.55);
	c += vec3(1.0, 0.93, 0.75) * pow(max(dot(d, normalize(vec3(0.12, 0.97, 0.21))), 0.0), 60.0) * 0.6;
	// the glass: a little dusty at its edges, old and wavy
	float rim = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
	c = mix(c, vec3(0.86, 0.85, 0.78), (1.0 - smoothstep(0.0, 0.2, rim)) * 0.4 * COLOR.a + 0.05);
	c *= 0.94 + 0.1 * h2(id + 21.0);
	c = c * COLOR.rgb + vec3(0.5, 0.5, 0.45) * pow(max(1.0 - face, 0.0), 3.0) * 0.25;
	ALBEDO = pow(clamp(c, vec3(0.0), vec3(1.0)), vec3(2.2)) * 1.5;   // (the brightest thing in the hall)
}
"""

# The column of noon under the round skylight (lost_barn.gd _beam): brighter where one looks through more of it, dust turning slowly in it.
const BEAM := """
void fragment() {
	vec3 at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float through = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float a = UV.x * 6.2832;
	float dust = fb2(vec2(cos(a), sin(a)) * 2.6 + vec2(at.y * 0.35, at.y * 0.2 - TIME * 0.045));
	float s = pow(through, 1.7) * smoothstep(0.0, 0.55, UV.y) * (1.0 - 0.45 * smoothstep(0.75, 1.0, UV.y)) * (0.62 + 0.76 * dust);
	s *= FRONT_FACING ? 1.25 : 0.4;   // (from inside, on the mountain's top, one sees only the far side: hardly any of it)
	s *= smoothstep(0.6, 2.4, length(VERTEX));   // (not a sheet in one's face)
	ALBEDO = vec3(1.0, 0.86, 0.6) * s * 0.17;
}
"""

const MARKS := "uniform sampler2D marks : filter_linear_mipmap_anisotropic, repeat_disable;\n"

static var _mats := {}


static func owns(b: String) -> bool:
	return b.begins_with("lf_")


static func material(b: String) -> Material:
	b = b.trim_suffix("_small")
	if b == "lf_shell":   # (the barn's outside: painted boards that throw no shadow)
		b = "lf_paint"
	if SAME.has(b):
		return WD.material(SAME[b])
	if not _mats.has(b):
		var bare := {"lf_sky": [SKY, "unshaded, cull_disabled, shadows_disabled"], "lf_beam": [BEAM, "unshaded, cull_disabled, shadows_disabled, blend_add, depth_draw_never, fog_disabled"]}
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/shader_ahead.gd").of("shader_type spatial;\nrender_mode %s;\n" % (bare[b][1] if bare.has(b) else "diffuse_burley, cull_back") + (MARKS if b == "lf_floor" else "") + MS.FUNCS + (bare[b][0] if bare.has(b) else MS.FRAG.replace("BODY", BODY[b])))
		if b == "lf_floor":
			m.set_shader_parameter("marks", load("res://assets/lost_found/floor_marks.res"))
		_mats[b] = m
	return _mats[b]


# "_small" after a name: the same surface on things too little to throw a shadow worth drawing.
static func dress(mi: MeshInstance3D, b: String) -> void:
	if b in NO_SHADOW or b.ends_with("_small"):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	elif b in BOTH:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED


# (fx_warmup.gd: one of each shader made here)
static func materials() -> Array:
	return (BODY.keys() + ["lf_sky", "lf_beam"] + SAME.keys()).map(material)
