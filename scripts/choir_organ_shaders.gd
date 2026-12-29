# The surfaces of choir_organ.gd that nothing else in the game is made of: burnished pipe metal, the deep evening behind the pipes with
# its gold stars, a halo that glows, a page of music. One shader each with only its own substance in it, as museum_room_shaders.gd's.
# UV in meters unless a surface says otherwise; COLOR as seen, its alpha as each one says; UV2.y a number of its own.
# No textures, no particles, no instance uniforms.
extends RefCounted

const MS = preload("res://scripts/museum_room_shaders.gd")

const BODY := {
	# A pipe. u: meters round it from the middle of its mouth, v: meters up from its lower lip (under it: less than 0). alpha: how far up
	# the body, 0 to 1 (so v / alpha is how long it is). UV2.y over 1: feathers gilded on it from the mouth up, and a band under its tip.
	"co_pipe": """
	vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, nn), 0.0)).xyz;
	float own = fract(sd) * 23.0;
	float bright = step(0.62, COLOR.b);                              // tin, or gold
	float drawn = mix(0.5, n2(vec2(u * 380.0, v * 2.6 + own)), seen(380.0, fwidth(u)));
	float cloud = fb2(vec2(u * 2.6 + own, v * 0.8 + own * 0.7));
	// the hall in it: dark at both edges, one long light, a softer one
	float az = atan(rv.x, rv.z);
	float up = smoothstep(-0.75, 0.75, rv.y);
	float lit = 0.5 + 0.2 * up;
	lit += 0.62 * exp(-pow(abs((az + 0.62 + 0.05 * (cloud - 0.5)) / 0.3), 2.0));
	lit += 0.3 * exp(-pow(abs((az - 1.35) / 0.42), 2.0));
	lit -= 0.2 * exp(-pow(abs((az - 0.42) / 0.36), 2.0));
	lit -= 0.26 * smoothstep(1.9, 3.0, abs(az));
	col *= (0.9 + 0.16 * cloud + 0.06 * (drawn - 0.5)) * lit * 1.12;
	col += mix(vec3(0.2, 0.13, 0.04), vec3(0.1, 0.12, 0.14), bright) * smoothstep(0.92, 1.3, lit);
	if (v < 0.0 && al > 0.4) {                                        // a lip, pressed flat: no long lights, a sheen that deepens to the slot
		float t = clamp((-0.1 - v) / 0.8, 0.0, 1.0);
		col = COLOR.rgb * (0.62 + 0.3 * smoothstep(0.0, 0.5, t) + 0.1 * t) * (0.84 + 0.2 * clamp(lit - 0.5, 0.0, 0.8)) * (0.92 + 0.14 * cloud);
	}
	if (sd >= 1.0 && v > 0.0) {
		float len = v / max(al, 0.004);
		vec3 leaf = mix(vec3(0.87, 0.88, 0.86), vec3(0.95, 0.69, 0.27), bright);
		float reach = min(1.9, len * 0.36);
		float aw = far / 0.07 + 0.004;
		float last = 2.0 * floor(reach / 0.164);
		if (v < reach + 0.2) {
			vec2 q = vec2(u / 0.07, v / 0.082);
			float row = floor(q.y);
			float fy = q.y - row;
			for (int i = 1; i >= 0; i--) {                              // (the row below lies over this one)
				float r1 = row - float(i);
				float x = q.x + 0.5 * mod(r1, 2.0);
				float cx = floor(x + 0.5);
				vec2 p = vec2(x - cx, fy + float(i));
				float t = clamp((p.y - 0.75) / 0.8, 0.0, 1.0);
				float hw = 0.5 * sqrt(1.0 - t * t);
				float keep = step(r1, last - 0.5) + step(abs(r1 - last), 0.1) * step(abs(mod(cx, 2.0)), 0.1);   // (every other one in the last row)
				float in1 = smoothstep(-aw, aw, hw - abs(p.x)) * keep * step(p.y, 1.55);
				if (in1 > 0.01) {
					float rim = 1.0 - smoothstep(0.035, 0.035 + aw * 1.4, hw - abs(p.x));
					float quill = 1.0 - smoothstep(0.018, 0.018 + aw * 1.4, abs(p.x));
					float barb = abs(fract((p.y - abs(p.x) * 1.1) * 7.0) - 0.5) * 2.0;
					float tone = mix(0.62, 1.12, smoothstep(0.1, 1.35, p.y)) * (1.0 - 0.16 * barb * seen(100.0, far));
					vec3 f = leaf * tone * (0.35 + 0.75 * lit);
					f = mix(f, leaf * vec3(0.34, 0.27, 0.2), max(rim * 0.75, quill * 0.55));
					col = mix(col, f, in1 * 0.94);
					break;
				}
			}
		}
		float down = len - v;                                       // from the tip
		if (down > 0.07 && down < 0.31) {
			float a1 = far * 0.8 + 0.0008;
			float ring = max(1.0 - smoothstep(0.004, 0.004 + a1, abs(down - 0.085)), 1.0 - smoothstep(0.004, 0.004 + a1, abs(down - 0.295)));
			vec2 p = abs(vec2(fract(u / 0.13 + 0.5) - 0.5, (down - 0.19) / 0.13)) * 2.0;
			float star = pow(max(p.x / 0.86, 0.0), 0.62) + pow(max(p.y / 1.3, 0.0), 0.62);
			star = 1.0 - smoothstep(1.0 - far * 9.0, 1.0 + far * 9.0, star);
			col = mix(col, leaf * (0.35 + 0.75 * lit), max(ring, star) * 0.95);
		}
	}
	float fres = pow(1.0 - clamp(dot(nn, VIEW), 0.0, 1.0), 4.0);
	col += vec3(1.0, 0.88, 0.7) * fres * 0.05;
	metal = 0.3;
	rough = 0.3 + 0.08 * cloud;
	spec = 0.55;
""",
	# The evening behind the pipes: deep green-blue, softly clouded, gold stars strewn over it (alpha: how many).
	"co_night": """
	float cl = fb2(UV * vec2(0.75, 1.1) + 7.0);
	col *= 0.66 + 0.62 * cl;
	float stars = 0.0;
	for (int i = 0; i < 2; i++) {
		float size = i == 0 ? 0.62 : 0.29;
		vec2 q = UV / size + float(i) * 5.3;
		vec2 id = floor(q);
		float r0 = h2(id + 3.0 + float(i) * 31.0);
		vec2 p = (q - id - 0.5 - (vec2(h2(id + 11.0), h2(id + 17.0)) - 0.5) * 0.5) * size;
		float big = i == 0 ? 0.05 + 0.045 * h2(id + 23.0) : 0.017 + 0.012 * h2(id + 23.0);
		float aw = far / big * 1.6;
		vec2 a = abs(p) / big;
		float s1 = pow(a.x, 0.6) + pow(a.y, 0.6);
		vec2 b = abs(vec2(p.x + p.y, p.x - p.y)) * 0.7071 / (big * 0.56);
		float s2 = pow(b.x, 0.6) + pow(b.y, 0.6);
		float on = 1.0 - smoothstep(1.0 - aw, 1.0 + aw, min(s1, s2));
		stars = max(stars, on * step(r0, al * (i == 0 ? 0.8 : 0.6)));
	}
	vec3 gold = vec3(0.95, 0.72, 0.33);
	col = mix(col, gold, stars * 0.92);
	glow = gold * stars * 0.34 + COLOR.rgb * 0.16 * cl;
	rough = mix(0.86, 0.45, stars);
	spec = mix(0.15, 0.5, stars);
""",
	# A halo: gold with light in it (alpha: how much).
	"co_halo": """
	float facing = clamp(dot(nn, VIEW), 0.0, 1.0);
	glow = mix(col, vec3(1.0, 0.95, 0.8), 0.12 + 0.36 * facing) * al * (0.72 + 0.28 * facing);
	col *= 0.55;
	metal = 0.2;
	rough = 0.3;
	spec = 0.6;
""",
	# A page of music, lines and dots (UV 0 to 1 across it and up it; alpha 1 the page, 0 its edges).
	"co_score": """
	float paper = fb2(UV * 9.0 + sd * 5.0);
	col *= 0.93 + 0.1 * paper;
	col *= mix(0.84, 1.0, smoothstep(0.0, 0.1, u));                  // (into the fold)
	if (al > 0.5 && u > 0.09 && u < 0.92 && v > 0.07 && v < 0.93) {
		float ink = 0.0;
		float y = (0.93 - v) / 0.86 * 7.0;
		float staff = floor(y);
		float t = (y - staff - 0.2) / 0.52;                         // 0 to 1 over the five lines
		float ay = fwidth(t) * 0.8 + 0.001;
		float show = 1.0 - smoothstep(0.05, 0.22, ay);
		float from = staff < 0.5 ? 0.16 : 0.09;
		if (t > -0.35 && t < 1.35 && u > from) {
			float l = abs(fract(t * 4.0 + 0.5) - 0.5) / 4.0;
			ink = (1.0 - smoothstep(0.012, 0.012 + ay, l)) * step(-0.02, t) * step(t, 1.02) * 0.6;
			float x = (u - from) * 21.0;
			float id = floor(x);
			float f = x - id - 0.5;
			float ax = fwidth(x) * 0.8 + 0.001;
			if (h2(vec2(id, staff + sd * 40.0)) > 0.16) {
				float place = 0.12 + 0.76 * n1(id * 0.45 + staff * 9.0 + sd * 30.0, 4.0);
				place = floor(place * 8.0 + 0.5) / 8.0;
				vec2 p = vec2(f * 1.0, (t - place) * 2.6);
				float d = length(vec2(p.x * 0.95 - p.y * 0.25, p.y));
				ink = max(ink, 1.0 - smoothstep(0.26, 0.26 + ax * 2.0, d));
				float sg = place > 0.5 ? -1.0 : 1.0;
				float stem = max(abs(f - 0.24 * sg) - 0.035, max(-(t - place) * sg, (t - place) * sg - 0.62));
				ink = max(ink, 1.0 - smoothstep(0.0, ax, stem));
			}
			ink = max(ink, (1.0 - smoothstep(0.02, 0.02 + ax, abs(fract(x / 5.0) - 0.02) * 5.0)) * step(-0.02, t) * step(t, 1.02));
		}
		col = mix(col, vec3(0.16, 0.12, 0.1), ink * mix(0.35, 0.92, show));
	}
	rough = 0.9;
	spec = 0.15;
""",
}

# Copies of the museum's surfaces, drawn from both sides: pipes, carvings and keys are open where they stand against something, and who
# looks from above or from behind would see through them. Its own surfaces are as well.
const BOTH := {"co_gilt": "mr_gilt", "co_lustro": "mr_lustro", "co_paint": "mr_paint", "co_wood": "mr_wood", "co_brass": "mr_brass"}

static var _mats := {}


static func owns(b: String) -> bool:
	return BODY.has(b) or BOTH.has(b)


# What is built, out of the museum's buckets into the copies.
static func both_sides(k: Dictionary) -> void:
	for b: String in BOTH:
		if k.has(BOTH[b]):
			k[b] = k[BOTH[b]]
			k.erase(BOTH[b])


static func material(b: String) -> Material:
	if not _mats.has(b):
		var m: ShaderMaterial = MS.material(BOTH[b]).duplicate() if BOTH.has(b) else ShaderMaterial.new()
		var code: String = m.shader.code.replace("cull_back", "cull_disabled") if BOTH.has(b) else \
				"shader_type spatial;\nrender_mode diffuse_burley, cull_disabled;\n" + MS.FUNCS + MS.FRAG.replace("BODY", BODY[b])
		m.shader = load("res://scripts/shader_ahead.gd").of(code)
		_mats[b] = m
	return _mats[b]


# (fx_warmup.gd: one of each shader made here)
static func materials() -> Array:
	return (BODY.keys() + BOTH.keys()).map(material)


static func dress(mi: MeshInstance3D, _b: String) -> void:
	mi.set_meta("no_grime", true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
