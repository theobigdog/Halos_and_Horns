# The surfaces of the map Well Done that nothing else in the game is made of: limewashed brick, pressed metal sheet, an insulated
# panel with frost on it, glowing firebrick, velvet, a slate board with chalk dust, lamps. One shader, one material per surface
# (`mode`); every other substance comes from fine_kit.gd ("x_..."). UV in meters; COLOR as seen, its alpha as each mode says.
# No textures, no particles, no instance uniforms.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const FS = preload("res://scripts/fine_shaders.gd")

const MODES := {"w_brick": 0, "w_tin": 1, "w_frost": 2, "w_fire": 3, "w_velvet": 4, "w_slate": 5, "w_lit": 6}

const CODE := """
shader_type spatial;
render_mode diffuse_burley, CULL;
uniform int mode = 0;
varying vec3 lp;
varying vec3 ln;
NOISE
void vertex() { lp = VERTEX; ln = NORMAL; }
float seen(float f, float w) { return 1.0 - smoothstep(0.25, 0.9, f * w); }
// the normal tilted by the slope g of a height drawn over q (both in meters)
vec3 tip(vec3 nn, vec3 p, vec2 q, vec2 g) {
	vec3 px = dFdx(p); vec3 py = dFdy(p);
	vec2 qx = dFdx(q); vec2 qy = dFdy(q);
	float d = qx.x * qy.y - qx.y * qy.x;
	if (abs(d) < 1e-14) { return nn; }
	vec3 t = (px * qy.y - py * qx.y) / d;
	vec3 b = (py * qx.x - px * qy.x) / d;
	return normalize(nn - normalize(t) * g.x - normalize(b) * g.y);
}
float room(vec3 rv, float blur) {
	float up = smoothstep(-0.15 - blur, 0.55 + blur, rv.y);
	float hor = exp(-pow(abs((rv.y - 0.02) / (0.16 + blur)), 2.0));
	float az = atan(rv.x, rv.z);
	float win = exp(-pow(abs((az + 0.75) / (0.16 + blur * 0.8)), 2.0)) * smoothstep(-0.1, 0.25, rv.y);
	return mix(0.42, 1.0, up) - 0.34 * hor + 0.55 * win;
}
// how high a pressed panel stands at p, a square 1 across: a sunk border, a raised field, a rosette of eight petals, a boss
float pressed(vec2 p) {
	vec2 q = abs(p - 0.5);
	float e = max(q.x, q.y);
	float h = smoothstep(0.492, 0.47, e) * 0.35;
	h += 0.65 * (smoothstep(0.43, 0.4, e) - smoothstep(0.375, 0.35, e));
	float r = length(q);
	float a = atan(q.y, q.x);
	float leaf = 0.2 + 0.075 * abs(cos(a * 4.0));
	h += 0.8 * smoothstep(leaf, leaf - 0.05, r) * (0.55 + 0.45 * abs(cos(a * 4.0)));
	h -= 0.5 * smoothstep(0.085, 0.07, r);
	h += 0.75 * smoothstep(0.06, 0.02, r);
	vec2 c = q - vec2(0.3);   // a small quarter flower in each corner of the field
	h += 0.6 * smoothstep(0.055, 0.03, length(c)) * step(e, 0.36);
	return h;
}
void fragment() {
	float u = UV.x;
	float v = UV.y;
	float sd = UV2.y;
	vec3 nn = normalize(NORMAL);
	float w = max(length(dFdx(lp)), length(dFdy(lp)));
	vec3 col = COLOR.rgb;
	float al = COLOR.a;
	float fres = pow(1.0 - clamp(dot(nn, VIEW), 0.0, 1.0), 4.0);
	vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, nn), 0.0)).xyz;
	float rough = 0.8;
	float spec = 0.3;
	float metal = 0.0;
	vec3 glow = vec3(0.0);
	if (mode == 0) {                       // limewashed brick (alpha 1: the wash whole; toward 0 the brick shows)
		vec2 t = vec2(u / 0.225, v / 0.0775);
		float row = floor(t.y);
		t.x += 0.5 * mod(row, 2.0);
		vec2 id = vec2(floor(t.x), row);
		vec2 f = fract(t);
		vec2 d = vec2(min(f.x, 1.0 - f.x) * 0.225, min(f.y, 1.0 - f.y) * 0.0775);
		float h1 = h3(vec3(id, 3.0));
		float h2 = h3(vec3(id, 9.0));
		float wob = (n3(vec3(u * 40.0, v * 40.0, 1.0)) - 0.5) * 0.004;
		float cd = min(d.x, d.y) + wob;
		float far = max(fwidth(u), fwidth(v));
		float joint = 1.0 - smoothstep(0.003 - far * 0.4, 0.0075 + far * 0.6, cd);
		float grit = n3(vec3(u * 170.0, v * 170.0, 2.0)) * seen(170.0, w);
		float big = fb(vec3(u * 1.1, v * 1.6, 5.0));
		vec3 brick = mix(vec3(0.44, 0.2, 0.135), vec3(0.3, 0.145, 0.11), h1) * (0.85 + 0.3 * grit);
		vec3 wash = col * (0.86 + 0.14 * h2) * (0.92 + 0.12 * fb(vec3(u * 6.0, v * 9.0, h1 * 8.0)));
		float worn = fb(vec3(u * 2.1, v * 2.6, 3.0)) * 0.78 + h2 * 0.24 + (1.0 - al) * 0.5 + (n3(vec3(u * 34.0, v * 34.0, 7.0)) - 0.5) * 0.2;
		worn = smoothstep(0.52, 0.8, worn);
		col = mix(wash, mix(brick, wash, 0.22), worn * (0.85 - joint * 0.5));
		col *= 1.0 - 0.3 * joint;
		col *= mix(0.74, 1.0, smoothstep(0.0, 0.5, v + 0.12 * big));   // boots and mops
		rough = 0.92;
		spec = 0.15;
		vec2 g = vec2(0.0);
		float edge = 1.0 - smoothstep(0.002, 0.011, cd);
		if (d.x < d.y) { g.x = edge * (f.x < 0.5 ? 1.0 : -1.0); } else { g.y = edge * (f.y < 0.5 ? 1.0 : -1.0); }
		float near = seen(50.0, w);
		g = g * 0.45 * near + vec2(h1 - 0.5, h2 - 0.5) * 0.1 * near;
		nn = tip(nn, VERTEX, UV, g);
	} else if (mode == 1) {                // pressed metal sheet, panels 0.6 m across (alpha: how well it is kept)
		vec2 q = UV / 0.6;
		vec2 id = floor(q);
		vec2 p = fract(q);
		float wq = max(fwidth(q.x), fwidth(q.y));
		float e = max(0.004, wq * 0.5);
		float h0 = pressed(p);
		float near = 1.0 - smoothstep(0.02, 0.13, wq);
		vec2 g = vec2(0.0);
		if (near > 0.0) { g = vec2(pressed(p + vec2(e, 0.0)) - h0, pressed(p + vec2(0.0, e)) - h0) / e; }
		nn = tip(nn, VERTEX, UV, clamp(g * 0.045, vec2(-0.7), vec2(0.7)) * near + (vec2(h3(vec3(id, 1.0)), h3(vec3(id, 2.0))) - 0.5) * 0.05);
		rv = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, nn), 0.0)).xyz;
		float stain = fb(vec3(UV * 1.3, 2.0));
		float tarn = smoothstep(0.4, 0.75, stain + (1.0 - al) * 0.35 - 0.25 * h0);
		col *= 0.8 + 0.28 * h3(vec3(id, 5.0)) * 0.6 + 0.12 * h0;
		col *= mix(0.62, 1.0, smoothstep(0.0, 0.35, h0)) ;
		col = mix(col, col * vec3(0.42, 0.36, 0.33), tarn * 0.65);
		col = mix(col, vec3(0.2, 0.36, 0.3), smoothstep(0.66, 0.82, fb(vec3(UV * 3.1, 7.0))) * 0.35 * (1.0 - h0) * (1.2 - al));
		col *= mix(1.0, room(rv, 0.3), 0.55);
		col += vec3(1.0, 0.86, 0.7) * fres * 0.1;
		metal = 0.25;
		rough = 0.36 + 0.35 * tarn;
		spec = 0.6;
	} else if (mode == 2) {                // a cold store's panel, frost on it (alpha: how much)
		float a1 = n3(vec3(u * 7.0, v * 7.0, 1.0 + sd));
		float vein = 0.0;
		for (int i = 0; i < 3; i++) {     // ferns: ridged noise at three sizes, each across the last
			float s1 = 9.0 * pow(2.3, float(i));
			vein += (1.0 - abs(n3(vec3(u * s1 + a1 * 4.0, v * s1 - a1 * 3.0, float(i) * 7.0)) * 2.0 - 1.0)) * (0.5 - 0.13 * float(i));
		}
		float cover = smoothstep(0.92, 0.5, vein * 0.55 + (1.0 - al) * 0.95 - 0.12 * a1);
		float fine1 = n3(vec3(UV * 240.0, 3.0)) * seen(240.0, w);
		col *= 0.93 + 0.07 * n3(vec3(UV * 3.0, 8.0));
		vec3 rime = vec3(0.86, 0.94, 1.0) * (0.86 + 0.16 * fine1);
		col = mix(col, rime, cover * 0.85);
		float spark = smoothstep(0.93, 0.985, h3(floor(vec3(UV * 260.0, 1.0)))) * seen(130.0, w) * cover;
		glow = vec3(0.6, 0.8, 1.0) * (0.035 * cover + spark * 0.35 * pow(clamp(n3(vec3(UV * 40.0, 0.0) + rv * 5.0), 0.0, 1.0), 3.0) * 4.0);
		float f1 = n3(vec3(UV * 34.0, 1.0));      // (soft lumps: the slope of one height, not two noises that know nothing of each other)
		vec2 g = vec2(n3(vec3(UV * 34.0 + vec2(0.35, 0.0), 1.0)) - f1, n3(vec3(UV * 34.0 + vec2(0.0, 0.35), 1.0)) - f1) * cover * seen(34.0, w);
		nn = tip(nn, VERTEX, UV, g * 0.6);
		rough = mix(0.22, 0.75, cover);
		spec = 0.5;
	} else if (mode == 3) {                // firebrick that glows (alpha: how hot)
		vec2 t = vec2(u / 0.23, v / 0.115);
		float row = floor(t.y);
		t.x += 0.5 * mod(row, 2.0);
		vec2 id = vec2(floor(t.x), row);
		vec2 f = fract(t);
		float cd = min(min(f.x, 1.0 - f.x) * 0.23, min(f.y, 1.0 - f.y) * 0.115);
		float far = max(fwidth(u), fwidth(v));
		float joint = 1.0 - smoothstep(0.003, 0.007 + far, cd);
		float h1 = h3(vec3(id, 3.0));
		float cloud = fb(vec3(u * 3.0, v * 3.0, h1 * 3.0));
		float heat = clamp(al * (0.72 + 0.5 * cloud + 0.16 * (h1 - 0.5)) + 0.18 * joint * al, 0.0, 1.0);
		float pulse = 0.94 + 0.06 * sin(TIME * 1.3 + cloud * 9.0);
		vec3 hot = mix(vec3(0.42, 0.035, 0.01), vec3(1.0, 0.42, 0.09), smoothstep(0.25, 1.0, heat));
		vec3 body = mix(vec3(0.36, 0.2, 0.14), vec3(0.2, 0.12, 0.1), h1) * (0.8 + 0.3 * cloud);
		col = mix(body * (1.0 - 0.3 * joint), hot * 0.5, heat * 0.6);
		glow = hot * heat * heat * 0.85 * pulse;
		rough = 0.95;
		spec = 0.1;
	} else if (mode == 4) {                // velvet: dark where you look into the pile, light where it turns away
		float pile = n3(vec3(u * 420.0, v * 420.0, sd)) * seen(420.0, w);
		float brushed = fb(vec3(u * 2.6, v * 1.4, sd + 2.0));
		float facing = clamp(dot(nn, VIEW), 0.0, 1.0);
		float rim = pow(1.0 - facing, 1.6);
		col *= 0.55 + 0.35 * brushed + 0.08 * pile + 0.95 * rim;
		glow = col * rim * 0.05;
		rough = 0.98;
		spec = 0.05;
	} else if (mode == 5) {                // a slate board, chalk rubbed off it many times
		float smear = fb(vec3(u * 2.2 + v * 3.0, v * 7.0 - u, 4.0));
		float fine1 = n3(vec3(u * 90.0 + v * 60.0, v * 200.0, 2.0)) * seen(200.0, w);
		col *= 0.9 + 0.2 * n3(vec3(UV * 30.0, 1.0));
		col = mix(col, vec3(0.62, 0.62, 0.6), smoothstep(0.42, 0.85, smear) * (0.12 + 0.12 * fine1));
		rough = 0.9;
		spec = 0.12;
	} else {                               // something lit (alpha: how brightly)
		float edge = 0.75 + 0.25 * clamp(dot(nn, VIEW), 0.0, 1.0);
		glow = col * al * 1.6 * edge;
		col *= 0.35;
		rough = 0.35;
	}
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	EMISSION = pow(clamp(glow, vec3(0.0), vec3(2.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	NORMAL = nn;
}
"""

# The walls, the ceilings and all that is large get a shader each. fine_kit.gd's holds some hundred and fifty substances one after
# another: a small thing can afford that, a wall across the whole screen on a built-in graphics chip cannot. The text is the same,
# with every other substance cut out of it.
const LARGE := ["x_room", "x_damask", "x_stave", "x_lacquer", "x_boards", "x_glaze", "x_gilt", "x_steel"]

static var _mats := {}


static func owns(b: String) -> bool:
	return MODES.has(b)


static func material(b: String) -> Material:
	if FK.owns(b) and not b in LARGE:
		return FK.material(b)
	if not _mats.has(b):
		var two := b == "w_velvet" or b in FK.THIN
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/shader_ahead.gd").of(_alone(CODE if MODES.has(b) else FS.SOLID, int(MODES[b] if MODES.has(b) else FK.MODES[b])) \
				.replace("NOISE", FS.NOISE).replace("CULL", "cull_disabled" if two else "cull_back"))
		_mats[b] = m
	return _mats[b]


# A shader of many modes with one of them left in: `mode` a constant, the other modes' branches empty.
static func _alone(code: String, mode: int) -> String:
	var branch := RegEx.create_from_string("^\\t(?:\\} else )?if \\(mode == (\\d+)\\) \\{$")
	var out := PackedStringArray()
	var drop := false
	for line: String in code.replace("uniform int mode = 0;", "const int mode = %d;" % mode).split("\n"):
		if line.begins_with("\t}") or line.begins_with("\tif ("):
			var m := branch.search(line.get_slice("//", 0).strip_edges(false, true))
			drop = m != null and int(m.get_string(1)) != mode
			out.append(line)
		elif not drop:
			out.append(line)
	return "\n".join(out)


static func dress(mi: MeshInstance3D, b: String) -> void:
	mi.material_override = material(b)
	if FK.owns(b):
		FK.dress(mi, b)
	else:
		mi.set_meta("no_grime", true)
	if b in ["x_room", "x_damask", "w_brick", "w_frost", "w_tin", "w_lit", "w_slate"]:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# (fx_warmup.gd: one of each shader made here)
static func materials() -> Array:
	return (MODES.keys() + LARGE).map(material)
