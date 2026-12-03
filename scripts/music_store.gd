# The music store (Ted, Dec 1: "We have all these amazing instruments now, can we make an enterable music/instrument
# store? We would add the instruments, but having the base would be nice"). A corner shop for instruments with
# nothing in it that could be taken for a prop: raised display windows either side of the door, a stage with
# steps at the back, tiered stands in the middle of the floor, shelves, a slatted wall with rails to hang things
# on (Creative's hooks fit it), a counter. build() is the part you bump into, drawn with HollowBuildings' Bld;
# dress() adds what is too fine or too round for boxes: the treble clef over the door, the awning that is a
# piano's keyboard, a neon note, gold records, a stave running round the walls, the lamps.
extends RefCounted

const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")
const RM = preload("res://scripts/refined_models.gd")

const W := 11.0
const D := 9.0
const H := 4.4
const T := 0.25
const FLOOR := 0.15
const WALL := ["#7d3f36", "#34506a", "#5d4778", "#41604c"]
const CREAM := Color(0.92, 0.88, 0.78)
const GOLD := Color(0.94, 0.73, 0.28)
const EBONY := Color(0.045, 0.045, 0.05)
const IVORY := Color(0.95, 0.94, 0.89)
const DOOR_X := 0.4
const STAGE := 0.6      # the stage's top
const SHOW := 0.64      # the display windows' floors

# The store's own Bld materials (HollowBuildings._mat sends 300 and up here; Ted, Dec 1: "a pretty clean look, but at
# least some variability... an appropriate amount for a slightly aging building that has still been pretty well
# maintained"): brick that differs brick to brick, a cast concrete roof, plaster, painted woodwork, velvet.
enum { BRICKW = 300, SCREED = 301, PLASTERW = 302, PAINT = 303, VELVET = 304 }
const FRAME := ["#2f4d42", "#7c3a2e", "#40345a", "#70492b"]      # the window and door woodwork, by look
const G = preload("res://scripts/stone_glsl.gd")
const Graphics = preload("res://scripts/graphics.gd")

const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform int mode = 0;
uniform bool detail = true;
varying vec3 lp;
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
""" + G.LIB + """
void vertex() { lp = VERTEX; }
void fragment() {
	vec3 col = pow(max(COLOR.rgb, vec3(0.0)), vec3(1.0 / 2.2));
	float rough = 0.88;
	float height = 0.0;
	float px = max(fwidth(UV.x), fwidth(UV.y));
	if (detail) {
		vec2 q = UV;
		float n = vn(q * 1.3) * 0.6 + vn(q * 5.0) * 0.4;
		float fine = vn(q * 60.0) * 0.6 + vn(q * 140.0) * 0.4;
		if (mode == 0) {
			// brick: each one its own firing: most red, some darker, a few nearly black or pale, small chips, here and
			// there one cracked across, one with its face blown off; tooled mortar; a little soot under the cornice
			vec2 b = q / vec2(0.3, 0.1);
			float row = floor(b.y);
			b.x += 0.5 * mod(row, 2.0);
			vec2 id = vec2(floor(b.x), row);
			vec2 fr = fract(b);
			float wob = (vn(q * 30.0) - 0.5) * 0.0035;
			float d = min(min(fr.x, 1.0 - fr.x) * 0.3, min(fr.y, 1.0 - fr.y) * 0.1) + wob;
			float h = h21(id);
			float g = h21(id + 41.0);
			float k = h21(id + 87.0);
			vec3 br = col * (0.78 + 0.4 * h);
			br = mix(br, br * vec3(0.68, 0.62, 0.65), step(0.8, g) * (0.3 + 0.6 * k));
			br = mix(br, br * vec3(1.16, 1.04, 0.86), step(0.82, k) * 0.8);
			br = mix(br, br * vec3(0.9, 1.0, 1.06), step(g, 0.1) * 0.5);
			br *= 0.84 + 0.18 * vn(q * vec2(26.0, 40.0)) + 0.16 * fine;
			float pit = smoothstep(0.74, 0.84, vn(q * 75.0));
			br *= 1.0 - 0.12 * pit;
			float face = smoothstep(0.0045, 0.0075 + px, d);
			// a corner chipped
			vec2 cr = vec2(min(fr.x, 1.0 - fr.x) * 0.3, min(fr.y, 1.0 - fr.y) * 0.1);
			float cut = 0.03 * step(0.9, fract(k * 5.3 + (fr.x > 0.5 ? 0.5 : 0.0) + (fr.y > 0.5 ? 0.27 : 0.0))) - cr.x - cr.y + (fine - 0.5) * 0.01;
			float nb = smoothstep(0.0, 0.003, cut);
			br = mix(br, col * vec3(1.1, 0.9, 0.78) * 0.85, nb * 0.7);
			height = face * 0.004 - pit * 0.0012 - nb * 0.004 + fine * 0.001;
			if (h > 0.955 && px < 0.02) {
				float c = st_crack(q + id * 3.1, 7.0, 0.5, 0.004 + px * 0.4);
				br *= 1.0 - 0.6 * c * face;
				height -= c * 0.004;
			}
			float spall = step(0.975, g) * smoothstep(0.35, 0.5, vn(q * 22.0)) * face;
			br = mix(br, col * vec3(1.12, 0.86, 0.72) * (0.6 + 0.5 * vn(q * 45.0)), spall);
			height -= spall * 0.004;
			vec3 mortar = vec3(0.7, 0.67, 0.61) * (0.72 + 0.32 * fine) * (0.85 + 0.2 * n);
			mortar *= 0.72 + 0.28 * smoothstep(0.0, 0.005, abs(d));
			col = mix(mortar, br, face);
			col *= 0.88 + 0.16 * n;
			float run = smoothstep(0.55, 0.85, vn(vec2(q.x * 3.1, q.y * 0.35))) * smoothstep(2.6, 4.2, lp.y);
			col *= 1.0 - 0.2 * run;
			col = mix(col, col * vec3(0.8, 0.82, 0.76), smoothstep(1.1, 0.5, lp.y + 0.3 * n) * 0.6);
			// a bloom of salts, faint
			col = mix(col, vec3(0.75, 0.72, 0.68), smoothstep(0.7, 0.85, vn(q * 0.8 + 17.0)) * smoothstep(0.4, 0.7, fine) * 0.25 * face);
		} else if (mode == 1) {
			// the roof: cast concrete in bays, trowelled, stained where water stands, with cracks and tarred repairs
			vec2 bay = abs(fract(q / 2.6 + vec2(0.0, 0.5)) - 0.5);
			float jn = min(0.5 - bay.x, 0.5 - bay.y) * 2.6;
			float bid = h21(floor(q / 2.6 + vec2(0.0, 0.5)));
			float agg = smoothstep(0.68, 0.78, vn(q * 48.0));
			col *= (0.86 + 0.1 * bid) * (0.82 + 0.28 * n) * (0.92 + 0.12 * fine);
			col = mix(col, col * 1.18, agg * 0.4);
			float pond = smoothstep(0.52, 0.72, vn(q * 0.55 + 5.0) + 0.12 * (n - 0.5));
			float rim = pond * (1.0 - smoothstep(0.72, 0.95, vn(q * 0.55 + 5.0) + 0.12 * (n - 0.5) + 0.1));
			col *= mix(vec3(1.0), vec3(0.74, 0.73, 0.7), pond * 0.7);
			col = mix(col, vec3(0.42, 0.42, 0.34), rim * 0.15);
			col = mix(col, vec3(0.3, 0.33, 0.2), smoothstep(0.62, 0.8, vn(q * 2.3 + 40.0)) * smoothstep(0.25, 0.02, jn) * 0.5);
			float c = st_crack(q, 0.55, 0.3, 0.008 + px * 0.5);
			float tar = step(0.55, vn(q * 0.35 + 70.0));
			float tarred = st_crack(q, 0.55, 0.3, 0.03 + 0.012 * fine) * tar;
			col *= 1.0 - 0.55 * c;
			col = mix(col, vec3(0.13, 0.13, 0.135) * (0.8 + 0.4 * fine), tarred * 0.85);
			rough = mix(0.93, 0.5, tarred);
			float j = 1.0 - smoothstep(0.008, 0.014 + px, jn);
			col = mix(col, vec3(0.16, 0.155, 0.15), j);
			height = fine * 0.0016 + agg * 0.0015 - c * 0.006 - j * 0.008 + tarred * 0.003;
		} else if (mode == 2) {
			// plaster: trowel marks, hair cracks from the corners, a scuffed band where shoulders and cases rub, faint damp
			float tr = vn(q * vec2(3.0, 7.0) + vn(q * 2.0) * 2.0);
			col *= 0.95 + 0.05 * tr + 0.03 * n;
			float c = st_crack(q + 3.0, 0.8, 0.28, 0.0025 + px * 0.45) * smoothstep(0.5, 0.62, vn(q * 0.6 + 12.0));
			col *= 1.0 - 0.4 * c;
			float scuff = smoothstep(1.75, 1.0, lp.y) * smoothstep(0.55, 0.75, vn(vec2(q.x * 2.0, q.y * 7.0) + 3.0));
			col *= 1.0 - 0.09 * scuff;
			float damp = smoothstep(0.6, 0.8, vn(q * vec2(0.8, 0.5) + 30.0)) * smoothstep(2.6, 4.0, lp.y);
			float tide = damp * (1.0 - smoothstep(0.0, 0.5, damp)) * 1.6;
			col = mix(col, col * vec3(0.9, 0.84, 0.7), damp * 0.35 + tide * 0.3);
			// the odd patch, a shade off
			vec2 pc = floor(q / 1.7);
			vec2 pl = (fract(q / 1.7) - 0.25 - 0.5 * st_h2(pc)) * 1.7;
			float pr = 0.16 + 0.08 * h21(pc + 5.0);
			col *= 1.0 + 0.035 * step(0.72, h21(pc)) * (1.0 - smoothstep(pr - 0.03, pr, length(pl) + 0.05 * (n - 0.5)));
			height = tr * 0.0012 + fine * 0.0004 - c * 0.002;
			rough = 0.95;
		} else if (mode == 3) {
			// painted woodwork: the grain telegraphs through, brush marks along it, worn through at a few spots
			float gr = vn(vec2(q.x * 1.6, q.y * 70.0)) * 0.6 + vn(vec2(q.x * 5.0, q.y * 190.0)) * 0.4;
			float chip = smoothstep(0.78, 0.81, vn(q * vec2(7.0, 19.0)) * 0.75 + fine * 0.25) * smoothstep(0.58, 0.74, vn(q * 1.3 + 8.0));
			float line = smoothstep(0.03, 0.0, abs(vn(vec2(q.x * 0.8, q.y * 24.0) + 5.0) - 0.5)) * smoothstep(0.55, 0.7, vn(q * vec2(0.7, 5.0) + 2.0));
			col *= (0.9 + 0.14 * gr) * (0.92 + 0.12 * n);
			col *= 1.0 - 0.28 * line;
			col = mix(col, vec3(0.42, 0.33, 0.24) * (0.7 + 0.5 * gr), chip * 0.85);
			col = mix(col, col * vec3(0.85, 0.83, 0.78), smoothstep(0.55, 0.85, vn(q * vec2(0.8, 3.0) + 21.0)) * 0.4);
			rough = mix(0.55, 0.9, chip);
			height = gr * 0.0011 - chip * 0.0012 - line * 0.0018;
		} else {
			// velvet: dark seen straight on, a soft bright bloom where it turns away; brushed patches; a fine nap
			vec3 p3 = lp * 1.0;
			float nap = vn(q * 5.0 + vn(q * 2.1) * 1.6);
			float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
			float sheen = pow(1.0 - facing, 2.2);
			col *= 0.72 + 0.34 * nap + 0.16 * (fine - 0.5);
			col += col * sheen * 1.5 + vec3(0.22, 0.05, 0.06) * sheen;
			col *= 1.0 + 0.16 * smoothstep(0.55, 0.65, vn(q * vec2(1.6, 3.4) + 9.0));
			rough = 1.0;
			height = fine * 0.0008;
		}
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = 0.25;
	if (detail && height != 0.0) {
		vec3 dpx = dFdx(VERTEX);
		vec3 dpy = dFdy(VERTEX);
		vec3 r1 = cross(dpy, NORMAL);
		vec3 r2 = cross(NORMAL, dpx);
		float det = dot(dpx, r1);
		vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
		NORMAL = normalize(abs(det) * NORMAL - grad * (1.0 - smoothstep(0.008, 0.03, px)));
	}
}
"""

# A gold (silver, platinum) record on black velvet behind glass: UV -1..1 on the mount, the metal in the colour.
# Grooves in bands, each turning the light round with your head: that is what makes a pressed disc flash.
const DISC := """
shader_type spatial;
render_mode diffuse_burley;
void fragment() {
	vec2 p = UV;
	float r = length(p);
	float px = fwidth(r);
	vec3 metal = pow(max(COLOR.rgb, vec3(0.0)), vec3(1.0 / 2.2));
	vec3 col = vec3(0.035, 0.03, 0.04);
	float shine = 0.0;
	vec3 glow = vec3(0.0);
	if (r > 1.0) { discard; }
	if (r < 1.0) {
		// where the light would streak across concentric grooves: along the line of your reflected view
		vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		vec2 dir = normalize(vec2(rv.x + 0.35, rv.y + 0.6) + 0.001);
		vec2 pd = p / max(r, 0.001);
		float s1 = pow(abs(dot(pd, dir)), 26.0);
		vec2 d2 = vec2(dir.x * 0.6 - dir.y * 0.8, dir.x * 0.8 + dir.y * 0.6);
		float s2 = pow(abs(dot(pd, d2)), 40.0);
		float groove = 0.5 + 0.5 * sin(r * 330.0);
		groove = mix(0.5, groove, 1.0 - smoothstep(0.004, 0.012, px));
		float band = smoothstep(0.012, 0.0, abs(fract(r * 7.0 + 0.1) - 0.5) / 7.0 - 0.001);   // the gaps between tracks
		col = metal * (0.42 + 0.16 * groove + 0.2 * band);
		shine = (0.75 * s1 + 0.4 * s2) * (0.55 + 0.45 * groove) + 0.12 * band;
		col += metal * shine * 0.6;
		glow = (metal * 0.75 + 0.25) * shine * 0.95;
		if (r > 0.965) { col = metal * 0.8; glow += metal * 0.1; }
		if (r < 0.4) {
			float a = atan(p.y, p.x);
			vec3 lab = r > 0.36 ? metal * 0.9 : (mod(COLOR.a * 10.0, 2.0) < 1.0 ? vec3(0.55, 0.07, 0.09) : vec3(0.07, 0.14, 0.4));
			// a five-line stave and a star on the label
			float st = abs(fract(p.y * 22.0) - 0.5) * step(abs(p.y), 0.115) ;
			lab = mix(lab, metal, step(0.4, st) * step(abs(p.x), 0.3) * step(0.09, r));
			float lim = 0.12 * (0.45 + 0.55 * pow(abs(cos(a * 2.5 + 0.8)), 3.0));
			lab = mix(lab, vec3(0.97, 0.9, 0.6), 1.0 - smoothstep(lim - 0.02, lim, length(p - vec2(0.0, 0.23))));
			col = lab * (0.8 + 0.5 * s1);
			glow = lab * s1 * 0.3;
		}
		if (r < 0.03) { col = vec3(0.02); glow = vec3(0.0); }
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	EMISSION = pow(max(glow, vec3(0.0)), vec3(2.2)) + pow(max(col, vec3(0.0)), vec3(2.2)) * 0.12;
	ROUGHNESS = 0.3;
	METALLIC = r < 1.0 ? 0.35 : 0.0;
	SPECULAR = 0.5;
}
"""

# The awning's valance: heavy cotton, its folds in the mesh, the weave here. Lit from both sides.
const CLOTH := """
shader_type spatial;
render_mode diffuse_burley, cull_disabled;
varying vec3 lp;
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() { lp = VERTEX; VERTEX.z += 0.012 * COLOR.a * sin(TIME * 1.3 + VERTEX.x * 2.1) ; }
void fragment() {
	vec3 col = pow(max(COLOR.rgb, vec3(0.0)), vec3(1.0 / 2.2));
	vec2 q = vec2(lp.x + lp.z, lp.y);
	float px = fwidth(q.x) + fwidth(q.y);
	float weave = (0.5 + 0.5 * sin(q.x * 900.0)) * (0.5 + 0.5 * sin(q.y * 900.0));
	weave = mix(weave, 0.25, smoothstep(0.001, 0.004, px));
	col *= 0.84 + 0.2 * weave + 0.14 * vn(q * vec2(18.0, 60.0));
	col *= 0.9 + 0.16 * vn(q * 1.4);
	// sun-faded toward the top, a little dirt along the hem
	col = mix(col, col * 1.12 + 0.03, smoothstep(3.0, 3.22, lp.y) * 0.5);
	col *= 1.0 - 0.14 * smoothstep(2.96, 2.86, lp.y + 0.05 * vn(q * 9.0));
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	BACKLIGHT = ALBEDO * 0.25;
}
"""

static var _cache := {}
static var _mats := {}


static func material(m: int, low: bool) -> ShaderMaterial:
	var key := m * 2 + int(low)
	if not _mats.has(key):
		if not _mats.has("sh"):
			var sh := Shader.new()
			sh.code = SHADER
			_mats["sh"] = sh
		var sm := ShaderMaterial.new()
		sm.shader = _mats["sh"]
		sm.set_shader_parameter("mode", m - BRICKW)
		sm.set_shader_parameter("detail", not low)
		_mats[key] = sm
	return _mats[key]


static func _own(code: String, key: String) -> ShaderMaterial:
	if not _mats.has(key):
		var sh := Shader.new()
		sh.code = code
		var sm := ShaderMaterial.new()
		sm.shader = sh
		_mats[key] = sm
	return _mats[key]


static func build(b, look: int, HB) -> void:
	var wall := Color(WALL[look])
	var trim := CREAM
	var wood := Color("#8a5a34")
	var dark := Color("#4a2f1e")
	var hw := W * 0.5
	var hd := D * 0.5
	var ops := {
		"front": [HB._op(-3.05, 3.7, 0.72, 3.05, "win"), HB._op(DOOR_X, 1.9, FLOOR, 2.9, "door"), HB._op(3.45, 2.7, 0.72, 3.05, "win")],
		"right": [HB._op(-2.6, 1.5, 1.0, 2.6, "win")],
		"left": [HB._op(3.0, 1.3, 1.0, 2.6, "win")],
		"back": [HB._op(3.9, 1.6, FLOOR, 2.65, "door")],
	}
	var holes := {}
	for side: String in ops:
		holes[side] = (ops[side] as Array).map(func(o: Dictionary) -> Dictionary:
			var o2 := o.duplicate()
			o2["k"] = "hole"
			return o2)
	b.shell(BRICKW, W, D, 0.0, H, holes, wall, trim, null, true, T, true, HB.TRIM)
	_frames(b, ops, Color(FRAME[look]))
	b.shell(HB.STONE, W + 0.12, D + 0.12, 0.0, 0.55, ops, Color("#8d8982"), trim, null, false, T + 0.02, false)   # (it stops inside the wall: it came through and showed under the wainscot)
	# flat roof, cornice, parapet, and a stepped front to carry the clef
	var stone := Color("#a29f98")
	b.ab(SCREED, Vector3(-hw + T, H - 0.25, -hd + T), Vector3(hw - T, H - 0.05, hd - T), stone)
	b.shell(PAINT, W + 0.3, D + 0.3, H - 0.3, H + 0.05, {}, trim, trim, null, false, T + 0.15, false)
	b.shell(BRICKW, W, D, H + 0.05, H + 0.55, {}, wall, trim)
	b.shell(PAINT, W + 0.12, D + 0.12, H + 0.55, H + 0.67, {}, trim, trim, null, false, T + 0.12, false)
	b.ab(BRICKW, Vector3(DOOR_X - 1.78, H + 0.67, hd - T - 0.02), Vector3(DOOR_X + 1.78, H + 1.62, hd + 0.02), wall)
	b.ab(PAINT, Vector3(DOOR_X - 1.87, H + 1.62, hd - T - 0.1), Vector3(DOOR_X + 1.87, H + 1.74, hd + 0.1), trim, false)
	for sx: float in [-1.0, 1.0]:
		b.ab(PAINT, Vector3(DOOR_X + sx * 1.87, H + 0.68, hd - T - 0.06), Vector3(DOOR_X + sx * 1.7, H + 1.6, hd + 0.07), trim, false)
	# brick piers between the openings, stone-capped
	for px: float in [-hw + 0.22, -0.88, 1.72, hw - 0.22]:
		b.ab(BRICKW, Vector3(px - 0.2, 0.56, hd + 0.005), Vector3(px + 0.2, H - 0.42, hd + 0.11), wall.darkened(0.14), false)
		b.ab(PAINT, Vector3(px - 0.25, H - 0.42, hd), Vector3(px + 0.25, H - 0.31, hd + 0.17), trim, false)
		b.ab(HB.STONE, Vector3(px - 0.24, 0.0, hd + 0.02), Vector3(px + 0.24, 0.56, hd + 0.15), Color("#97938b"), false)
	HB._floor(b, W, D, HB.PLANKS, Color("#8f6238"))
	HB._step(b, DOOR_X, hd, 2.4, stone)
	# the awning: the keys are dress()'s; this is what they lie on, and what you land on
	var out := 1.35
	var hi := 3.62
	var lo := 3.2
	var slope := Vector3(0, lo - hi, out)
	var nrm := Vector3.RIGHT.cross(slope.normalized())
	if nrm.y < 0.0:
		nrm = -nrm
	var bas := Basis(Vector3.RIGHT, nrm, Vector3.RIGHT.cross(nrm))
	b.box(HB.TRIM, Vector3(0, (hi + lo) * 0.5, hd + out * 0.5), Vector3(W - 0.3, 0.05, slope.length()), EBONY, true, bas)
	b.ab(PAINT, Vector3(-hw + 0.16, lo - 0.03, hd + out - 0.02), Vector3(hw - 0.16, lo + 0.02, hd + out + 0.02), Color(FRAME[look]), false)   # (the rail the valance hangs from: the cloth is dress()'s)
	# the raised floors in the two display windows
	for sh: Array in [[-hw + T, -1.12], [2.02, hw - T]]:
		b.ab(HB.PLANKS, Vector3(sh[0], FLOOR, hd - T - 1.15), Vector3(sh[1], SHOW, hd - T), wood.lightened(0.12))
		b.ab(HB.TIMBER, Vector3(float(sh[0]) + 0.01, SHOW - 0.1, hd - T - 1.19), Vector3(float(sh[1]) - 0.01, SHOW + 0.008, hd - T - 1.13), dark, false)
	# the stage at the back left: boards, a nosing, two steps, a slatted wall behind
	b.ab(HB.PLANKS, Vector3(-hw + T, FLOOR, -hd + T), Vector3(-0.2, STAGE, -1.25), wood)
	b.ab(HB.TIMBER, Vector3(-hw + T + 0.01, STAGE - 0.09, -1.28), Vector3(-0.21, STAGE + 0.008, -1.2), dark, false)
	b.ab(HB.TIMBER, Vector3(-0.23, STAGE - 0.09, -hd + T + 0.01), Vector3(-0.15, STAGE + 0.0085, -1.29), dark, false)
	b.ab(HB.PLANKS, Vector3(-3.4, FLOOR, -1.25), Vector3(-2.0, 0.38, -0.85), wood.darkened(0.1))
	var n := 26
	for i in n:
		var x := lerpf(-hw + T + 0.16, -0.36, float(i) / (n - 1))
		b.ab(HB.TIMBER, Vector3(x - 0.055, STAGE, -hd + T - 0.05), Vector3(x + 0.055, 3.55, -hd + T + 0.075 + 0.03 * (i % 2)), dark.lightened(0.08 * (i % 3)), false)
	# tiered stands in the middle of the floor, carpeted
	for s: Array in [[Vector3(-1.75, 0, 0.75), Vector2(1.5, 1.0)], [Vector3(1.75, 0, 0.75), Vector2(1.3, 1.0)]]:
		var c: Vector3 = s[0]
		var e: Vector2 = s[1]
		b.ab(VELVET, Vector3(c.x - e.x * 0.5, FLOOR, c.z - e.y * 0.5), Vector3(c.x + e.x * 0.5, 0.55, c.z + e.y * 0.5), Color("#6e1d22"))
		b.ab(VELVET, Vector3(c.x - e.x * 0.28, 0.55, c.z - e.y * 0.28), Vector3(c.x + e.x * 0.28, 0.92, c.z + e.y * 0.28), Color("#57161b"))
		b.ab(HB.TIMBER, Vector3(c.x - e.x * 0.5 - 0.02, 0.5, c.z - e.y * 0.5 - 0.02), Vector3(c.x + e.x * 0.5 + 0.02, 0.525, c.z + e.y * 0.5 + 0.02), dark, false)
	# the counter, at the back right
	b.ab(HB.BOARDS, Vector3(1.3, FLOOR, -1.95), Vector3(3.0, 1.08, -1.35), wood)
	b.ab(HB.BOARDS, Vector3(1.3, FLOOR, -3.2), Vector3(1.85, 1.08, -1.95), wood)
	b.ab(HB.TIMBER, Vector3(1.22, 1.08, -2.02), Vector3(3.08, 1.15, -1.27), dark, false)
	b.ab(HB.TIMBER, Vector3(1.23, 1.08, -3.24), Vector3(1.93, 1.142, -2.03), dark, false)
	# shelves along the right wall
	var rx := hw - T
	for y: float in [0.5, 1.15, 1.85, 2.5]:
		b.ab(HB.TIMBER, Vector3(rx - 0.44, y - 0.05, -1.57), Vector3(rx, y, 2.93), dark.lightened(0.12), false)
	for z: float in [-1.55, 0.65, 2.84]:
		b.ab(HB.TIMBER, Vector3(rx - 0.42, FLOOR, z), Vector3(rx - 0.005, 2.54, z + 0.07), dark, false)
	for y: float in [0.5, 1.15, 1.85, 2.5]:
		b.cbox(Vector3(rx - 0.22, y - 0.025, 0.68), Vector3(0.44, 0.05, 4.46))
	# the slatted wall on the left, with two rails to hang things from
	for i in 13:
		b.ab(HB.TIMBER, Vector3(-hw + T - 0.03, 1.02 + i * 0.165, -1.1), Vector3(-hw + T + 0.065, 1.02 + i * 0.165 + 0.12, 2.15), wood.darkened(0.12 + 0.07 * (i % 3)), false)
	for y: float in [1.5, 2.7]:
		b.ab(HB.IRON, Vector3(-hw + T + 0.075, y, -1.15), Vector3(-hw + T + 0.11, y + 0.045, 2.2), Color(0.16, 0.16, 0.17), false)
	# inside: cream plaster over a dark wainscot, a boarded ceiling
	# (each lining is cut back a little further round the openings than the last: no two edges in one plane)
	b.shell(PLASTERW, W - T * 2.0 + 0.012, D - T * 2.0 + 0.012, FLOOR + 0.01, H - 0.27, _wider(ops, 0.06), Color("#e6d9ba"), trim, null, false, 0.012, false)
	b.shell(HB.BOARDS, W - T * 2.0 + 0.03, D - T * 2.0 + 0.03, FLOOR - 0.02, 0.98, _wider(ops, 0.1), dark.lightened(0.1), trim, null, false, 0.036, false)
	b.ab(HB.PLANKS, Vector3(-hw + T + 0.05, H - 0.29, -hd + T + 0.05), Vector3(hw - T - 0.05, H - 0.255, hd - T - 0.05), wood.lightened(0.25), false)
	# ceiling beams. (Ted, Dec 1: "a little more support for the ceiling beams, where they meet the walls. Would a place
	# like this need any internal support?" It would: ten and a half metres is a long way for timber. Each end sits
	# on a stone corbel and a knee brace; cast-iron columns (dress()) stand under them, on either side of the way in,
	# and a timber pad spreads each column's load.)
	for z: float in [-2.3, 0.0, 2.3]:
		b.ab(HB.TIMBER, Vector3(-hw + T, H - 0.47, z - 0.1), Vector3(hw - T, H - 0.24, z + 0.1), dark, false)
		b.solid(Vector3(-hw + T, H - 0.47, z - 0.1), Vector3(hw - T, H - 0.24, z + 0.1))   # (Dec 3: props hide up there)
		for sx: float in [-1.0, 1.0]:
			HB._knee(b, Vector3(sx * (hw - T), H - 0.474, z), Vector3(-sx, 0, 0), dark.lightened(0.04), Color("#b3ab9b"), 0.5, 0, HB.CARVED)
	# (two girders run front to back under the beams, each on a column in the middle of the floor)
	for c: Vector3 in COLUMNS:
		b.ab(HB.TIMBER, Vector3(c.x - 0.085, H - GIRDER, -hd + T), Vector3(c.x + 0.085, H - 0.474, hd - T), dark.darkened(0.12), false)
		b.solid(Vector3(c.x - 0.085, H - GIRDER, -hd + T), Vector3(c.x + 0.085, H - 0.474, hd - T))
		for sz: float in [-1.0, 1.0]:
			HB._knee(b, Vector3(c.x, H - GIRDER - 0.004, sz * (hd - T)), Vector3(0, 0, -sz), dark.lightened(0.02), Color("#b3ab9b"), 0.34, 0, HB.CARVED)
		b.ab(HB.TIMBER, Vector3(c.x - 0.1, H - GIRDER - 0.09, c.z - 0.36), Vector3(c.x + 0.1, H - GIRDER - 0.004, c.z + 0.36), dark.darkened(0.2), false)
		b.cbox(Vector3(c.x, (c.y + H - GIRDER) * 0.5, c.z), Vector3(0.12, H - GIRDER - c.y, 0.12))


# Where the columns stand.
const COLUMNS := [Vector3(-0.905, FLOOR, -0.02), Vector3(2.42, FLOOR, -0.02)]
const GIRDER := 0.67   # how far down from the top the girders' undersides are


# The windows' and doors' woodwork (Ted, Dec 1: the insides of the frames were "a little funky where the 2 x 4's...
# meet up"). Joined as a carpenter would: a lining through the wall; on each face two uprights, a head lying across
# the top of both, a stool they stand on, an apron under it. Nothing crosses anything.
static func _frames(b, ops: Dictionary, col: Color) -> void:
	for side: String in ops:
		var axis := 0 if side in ["front", "back"] else 1
		var sg := 1.0 if side in ["front", "right"] else -1.0
		var c := sg * ((D if axis == 0 else W) * 0.5 - T * 0.5)
		var put := func(off0: float, off1: float, u0: float, u1: float, y0: float, y1: float, tone: Color) -> void:
			var p0 := c + sg * off0
			var p1 := c + sg * off1
			if axis == 0:
				b.ab(PAINT, Vector3(u0, y0, p0), Vector3(u1, y1, p1), tone, false, Vector3.ZERO)
			else:
				b.ab(PAINT, Vector3(p0, y0, u0), Vector3(p1, y1, u1), tone, false, Vector3.ZERO)
		for o: Dictionary in ops[side]:
			var u0: float = float(o["u"]) - float(o["w"]) * 0.5
			var u1: float = float(o["u"]) + float(o["w"]) * 0.5
			var y0: float = o["b"]
			var y1: float = o["t"]
			var win: bool = o["k"] == "win"
			var th := T * 0.5 + 0.012
			# the lining: head over the jambs, the jambs down to the sill board
			put.call(-th, th, u0 - 0.01, u1 + 0.01, y1 - 0.034, y1 + 0.01, col.darkened(0.06))
			var foot := y0 + (0.034 if win else -0.007)
			if not win:   # a worn stone threshold
				var d0 := c - sg * (T * 0.5 + 0.02)
				var d1 := c + sg * (T * 0.5 + 0.02)
				b.ab(SCREED, Vector3(u0 + 0.006, y0 - 0.06, d0) if axis == 0 else Vector3(d0, y0 - 0.06, u0 + 0.006), Vector3(u1 - 0.006, y0 + 0.011, d1) if axis == 0 else Vector3(d1, y0 + 0.011, u1 - 0.006), Color("#8f8b83"), false, Vector3.ZERO)
			put.call(-th, th, u0 - 0.01, u0 + 0.034, foot, y1 - 0.034, col.darkened(0.06))
			put.call(-th, th, u1 - 0.034, u1 + 0.01, foot, y1 - 0.034, col.darkened(0.06))
			if win:
				put.call(-th, th, u0 - 0.01, u1 + 0.01, y0 - 0.01, foot, col.darkened(0.1))
			for f: float in [1.0, -1.0]:
				var a0 := f * T * 0.5 - f * 0.034
				var wide := 0.13
				var cf := u0 + 0.018
				var cg := u1 - 0.018
				var thick := 0.045 if f > 0.0 else 0.055
				put.call(a0, f * (T * 0.5 + thick), cf - wide, cf, y0 + 0.016 if win else y0, y1 - 0.018, col)
				put.call(a0, f * (T * 0.5 + thick), cg, cg + wide, y0 + 0.016 if win else y0, y1 - 0.018, col)
				put.call(a0, f * (T * 0.5 + thick + 0.014), cf - wide - 0.03, cg + wide + 0.03, y1 - 0.018, y1 + 0.13, col)
				put.call(a0, f * (T * 0.5 + thick + 0.034), cf - wide - 0.05, cg + wide + 0.05, y1 + 0.13, y1 + 0.165, col.lightened(0.06))   # its cap
				if win:
					put.call(a0, f * (T * 0.5 + thick + 0.08), cf - wide - 0.05, cg + wide + 0.05, y0 - 0.04, y0 + 0.016, col.lightened(0.06))
					put.call(a0, f * (T * 0.5 + thick + 0.0155), cf - wide, cg + wide, y0 - 0.15, y0 - 0.04, col.darkened(0.04))


static func _wider(ops: Dictionary, by: float) -> Dictionary:
	var res := {}
	for side: String in ops:
		var list := []
		for o: Dictionary in ops[side]:
			var o2 := o.duplicate()
			o2["w"] += by
			o2["t"] += by * 0.5
			if o2["k"] == "door":   # (a band is cut back further still from a door's frame: Bld.shell)
				o2["k"] = "hole"
			if o2["k"] == "win":
				o2["b"] -= by * 0.5
			list.append(o2)
		res[side] = list
	return res


# ---------------------------------------------------------------- the fine work

static func _s(k: Dictionary, m: String) -> SurfaceTool:
	if not k.has(m):
		k[m] = P.begin()
	return k[m]


static func _mat(m: String) -> Material:
	match m:
		"gold": return RM._paint(Color.WHITE, 0.24, 0.75)
		"key": return RM._paint(Color.WHITE, 0.2, 0.0)
		"paint": return RM._paint(Color.WHITE, 0.6, 0.0)
		"iron": return RM._paint(Color.WHITE, 0.45, 0.5)
		"neon": return RM._glow(Color(1.0, 0.32, 0.6), 2.4)
		"neon2": return RM._glow(Color(0.35, 0.8, 1.0), 2.4)
		"bulb": return RM._glow(Color(1.0, 0.86, 0.6), 2.0)
	return RM._paint(Color.WHITE, 0.5, 0.0)


static func dress(root: Node3D) -> void:
	if not _cache.has("mesh"):
		var k := {}
		_awning(k)
		_clef(k, Vector3(DOOR_X, H + 1.16, D * 0.5 + 0.12), 1.0)
		_neon(k)
		_records(k)
		_stave(k)
		_lamps(k)
		_columns(k)
		var mesh := ArrayMesh.new()
		for m: String in k:
			var st: SurfaceTool = k[m]
			st.index()
			st.generate_normals()
			st.commit(mesh)
			mesh.surface_set_material(mesh.get_surface_count() - 1, _mat(m))
		_cache["mesh"] = mesh
		_cache["discs"] = _discs()
		_cache["cloth"] = _valance()
	var mi := MeshInstance3D.new()
	mi.name = "Dressing"
	mi.mesh = _cache["mesh"]
	root.add_child(mi)
	var discs := MeshInstance3D.new()
	discs.name = "Records"
	discs.mesh = _cache["discs"]
	discs.material_override = _own(DISC, "disc")
	root.add_child(discs)
	var cloth := MeshInstance3D.new()
	cloth.name = "Valance"
	cloth.mesh = _cache["cloth"]
	cloth.material_override = _own(CLOTH, "cloth")
	root.add_child(cloth)
	for at: Vector3 in [Vector3(-2.6, 3.0, 0.0), Vector3(2.4, 3.0, 0.0)]:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.86, 0.64)
		l.light_energy = 0.8
		l.omni_range = 5.0
		l.light_specular = 0.0
		l.light_volumetric_fog_energy = 0.0
		l.position = at
		root.add_child(l)


# The awning is a keyboard: white keys with gaps between them, the black ones in their twos and threes, a red felt.
static func _awning(k: Dictionary) -> void:
	var st := _s(k, "key")
	var z0 := D * 0.5
	var hi := 3.62
	var lo := 3.2
	var out := 1.35
	var ang := atan2(hi - lo, out)
	var bas := Basis(Vector3.RIGHT, ang)
	var L := sqrt(out * out + (hi - lo) * (hi - lo))
	var n := 35
	var kw := (W - 0.36) / n
	var top := bas * Vector3.UP
	var along := bas * Vector3.BACK
	var root := Vector3(0, hi, z0) + top * 0.028
	for i in n:
		var x := -(W - 0.36) * 0.5 + kw * (i + 0.5)
		P.sb(st, root + Vector3(x, 0, 0) + along * (L * 0.5 + 0.05) + top * 0.024, Vector3(kw - 0.016, 0.05, L - 0.06), 0.012, IVORY, bas, 2)
		if i % 7 in [0, 1, 3, 4, 5] and i < n - 1:
			P.sb(st, root + Vector3(x + kw * 0.5, 0, 0) + along * (L * 0.33 + 0.05) + top * 0.075, Vector3(kw * 0.56, 0.075, L * 0.6), 0.016, EBONY, bas, 2)
	P.sb(_s(k, "paint"), root + along * 0.035 + top * 0.03, Vector3(W - 0.34, 0.07, 0.06), 0.02, Color(0.62, 0.08, 0.1), bas, 2)


# A treble clef, `s` tall-ish, its middle at c, standing off the wall on two pins: one drawn line thick and thin.
static func _clef(k: Dictionary, c: Vector3, s: float) -> void:
	var st := _s(k, "gold")
	var pts := [Vector2(0.02, -0.06), Vector2(0.1, 0.0), Vector2(0.13, -0.11), Vector2(0.03, -0.2), Vector2(-0.12, -0.15), Vector2(-0.18, 0.0), Vector2(-0.1, 0.18), Vector2(0.06, 0.36),
			Vector2(0.14, 0.54), Vector2(0.1, 0.68), Vector2(0.02, 0.62), Vector2(-0.03, 0.44), Vector2(0.0, 0.1), Vector2(0.06, -0.3), Vector2(0.06, -0.46), Vector2(-0.03, -0.55), Vector2(-0.12, -0.48)]
	var rad := [0.012, 0.022, 0.03, 0.034, 0.036, 0.036, 0.032, 0.028, 0.026, 0.02, 0.022, 0.026, 0.026, 0.024, 0.022, 0.022, 0.034]
	var line := []
	var r := []
	for i in pts.size() - 1:
		var a: Vector2 = pts[maxi(i - 1, 0)]
		var b: Vector2 = pts[i]
		var d: Vector2 = pts[i + 1]
		var e: Vector2 = pts[mini(i + 2, pts.size() - 1)]
		for j in 5:
			var q := b.cubic_interpolate(d, a, e, j / 5.0)
			line.append(c + Vector3(q.x, q.y - 0.06, 0.0) * s)
			r.append(lerpf(rad[i], rad[i + 1], j / 5.0) * s)
	line.append(c + Vector3(pts[-1].x, (pts[-1] as Vector2).y - 0.06, 0.0) * s)
	r.append(0.03 * s)
	CP._tube(st, line, r, GOLD, 10)
	P.blob(st, (line[-1] as Vector3) - Vector3(0, 0.045, 0) * s, Vector3(0.05, 0.045, 0.034) * s, GOLD, 0.0, 0.0, Color(-1, 0, 0), 7)
	# a note either side of it, on the same stone
	for sx: float in [-1.0, 1.0]:
		_note(st, c + Vector3(sx * 0.92, -0.2, 0), 0.62 * s, GOLD, sx > 0.0, 0.034)
	for p: Vector3 in [Vector3(0, 0.3, -0.06), Vector3(0.03, -0.3, -0.06)]:
		CP._tube(st, [c + p, c + p + Vector3(0, 0, -0.07)], [0.014, 0.014], GOLD.darkened(0.3), 6)


# A note (or two joined): its head's middle at c, `h` tall.
static func _note(st: SurfaceTool, c: Vector3, h: float, col: Color, pair: bool, deep: float) -> void:
	var heads := [Vector3.ZERO] if not pair else [Vector3(-h * 0.22, 0, 0), Vector3(h * 0.26, h * 0.06, 0)]
	for p: Vector3 in heads:
		P.into(st, Transform3D(Basis(Vector3.BACK, 0.42), c + p), func(t: SurfaceTool):
			P.blob(t, Vector3(0, -h * 0.11, 0), Vector3(h * 0.17, h * 0.11, deep), col, 0.0, 0.0, Color(-1, 0, 0), 7))
		P.sb(st, c + p + Vector3(h * 0.145, h * 0.42, 0), Vector3(h * 0.05, h * 0.84, deep * 1.1), 0.006, col, Basis(), 1)
	if pair:
		var a: Vector3 = heads[0] + Vector3(h * 0.145, h * 0.79, 0)
		var b: Vector3 = heads[1] + Vector3(h * 0.145, h * 0.79, 0)
		P.sb(st, c + (a + b) * 0.5, Vector3(a.distance_to(b) + h * 0.05, h * 0.13, deep * 1.15), 0.008, col, Basis(Vector3.BACK, (b - a).angle_to(Vector3.RIGHT)), 1)
	else:
		CP._tube(st, [c + Vector3(h * 0.16, h * 0.83, 0), c + Vector3(h * 0.26, h * 0.66, 0), c + Vector3(h * 0.4, h * 0.52, 0), c + Vector3(h * 0.36, h * 0.28, 0)],
				[h * 0.05, h * 0.055, h * 0.04, h * 0.008], col, 8)


# Neon over the stage: a guitar's outline in pink, a stave with notes in blue.
static func _neon(k: Dictionary) -> void:
	var z := -D * 0.5 + T + 0.13
	var c := Vector3(-2.85, 2.55, z)
	# (Ted, Dec 1: turned 45 degrees counter-clockwise)
	var turn := func(p: Vector3) -> Vector3: return c + Basis(Vector3.BACK, PI * 0.25) * (p - c)
	var body := []
	for i in 41:
		var a := TAU * i / 40.0
		var r := 0.34 + 0.07 * cos(2.0 * a) - 0.06 * cos(a) - 0.05 * exp(-pow(wrapf(a - 1.45, -PI, PI) / 0.4, 2.0)) - 0.05 * exp(-pow(wrapf(a + 1.45, -PI, PI) / 0.4, 2.0))
		body.append(c + Vector3(cos(a) * r - 0.5, sin(a) * r, 0))
	P.tube(_s(k, "neon"), body.map(turn), 0.014, Color.WHITE, 6)
	P.tube(_s(k, "neon"), [c + Vector3(-0.2, 0.035, 0), c + Vector3(0.62, 0.035, 0), c + Vector3(0.68, 0.085, 0), c + Vector3(0.9, 0.07, 0), c + Vector3(0.9, -0.07, 0), c + Vector3(0.68, -0.085, 0), c + Vector3(0.62, -0.035, 0), c + Vector3(-0.2, -0.035, 0)].map(turn), 0.012, Color.WHITE, 6)
	P.tube(_s(k, "neon2"), P.arc(c + Vector3(-0.4, 0, 0), Vector3.RIGHT, Vector3.UP, 0.1, 0.0, TAU, 20).map(turn), 0.011, Color.WHITE, 6)
	for j in 3:
		P.tube(_s(k, "neon2"), [c + Vector3(-0.72, 0.02 * (j - 1), 0.02), c + Vector3(0.66, 0.02 * (j - 1), 0.02)].map(turn), 0.004, Color.WHITE, 4)
	_note(_s(k, "neon2"), c + Vector3(1.4, 0.12, 0), 0.34, Color.WHITE, true, 0.014)
	_note(_s(k, "neon"), c + Vector3(-1.45, 0.1, 0), 0.34, Color.WHITE, false, 0.014)


# Where the six framed records hang, up on the back wall behind the counter: [middle, metal].
static func _discs_at() -> Array:
	var out := []
	var plat := Color(0.82, 0.86, 0.92)
	var silver := Color(0.72, 0.73, 0.75)
	var metals := [GOLD, plat, GOLD, silver, GOLD, plat]
	for i in 6:
		out.append([Vector3(0.34 + (i % 3) * 0.78, 2.2 + (i / 3) * 0.84, -D * 0.5 + T + 0.05), metals[i]])
	return out


# Gold, silver and platinum records (Ted, Dec 1: "a little more detailed and shiny"): a moulded frame, gilt inside and
# out, a mount, the disc (DISC draws it: grooves that flash as you walk past), an engraved plate on two pins.
static func _records(k: Dictionary) -> void:
	for e: Array in _discs_at():
		var c: Vector3 = e[0]
		var metal: Color = e[1]
		var hw := 0.33
		var hh := 0.37
		for s: Array in [[Vector3(0, hh, 0), Vector3(hw * 2.0 + 0.07, 0.07, 0.05)], [Vector3(0, -hh, 0), Vector3(hw * 2.0 + 0.07, 0.07, 0.05)], [Vector3(hw, 0, 0), Vector3(0.07, hh * 2.0 + 0.068, 0.048)], [Vector3(-hw, 0, 0), Vector3(0.07, hh * 2.0 + 0.068, 0.048)]]:
			P.sb(_s(k, "key"), c + s[0], s[1], 0.012, Color(0.06, 0.045, 0.04), Basis(), 2)
		for q: Array in [[hw - 0.04, hh - 0.04, 0.02, 0.011], [hw + 0.03, hh + 0.03, 0.012, 0.008]]:
			var x: float = q[0]
			var y: float = q[1]
			var pts := [c + Vector3(-x, -y, q[2]), c + Vector3(x, -y, q[2]), c + Vector3(x, y, q[2]), c + Vector3(-x, y, q[2])]
			for i in 4:
				P.tube(_s(k, "gold"), [pts[i], pts[(i + 1) % 4]], q[3], GOLD, 6)
		P.hbox(_s(k, "paint"), c + Vector3(0, 0, -0.012), Vector3(hw * 2.0 - 0.04, hh * 2.0 - 0.04, 0.012), Color(0.06, 0.05, 0.07))
		P.sb(_s(k, "gold"), c + Vector3(0, -0.262, 0.0), Vector3(0.26, 0.07, 0.014), 0.004, metal, Basis(), 2)
		for j in 3:   # (what is engraved on it)
			P.hbox(_s(k, "paint"), c + Vector3(0, -0.242 - j * 0.02, 0.0075), Vector3(0.19 - 0.05 * absf(j - 0.6), 0.006, 0.001), Color(0.2, 0.13, 0.05))
		for sx: float in [-1.0, 1.0]:
			P.blob(_s(k, "gold"), c + Vector3(sx * 0.115, -0.262, 0.007), Vector3(0.007, 0.007, 0.005), metal.darkened(0.2), 0.0, 0.0, Color(-1, 0, 0), 5)


static func _discs() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var i := 0
	for e: Array in _discs_at():
		var c: Vector3 = (e[0] as Vector3) + Vector3(0, 0.045, 0.004)
		var r := 0.225
		var col: Color = (e[1] as Color).srgb_to_linear()
		col.a = (i % 2) * 0.1 + 0.05
		for v: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1)]:
			st.set_normal(Vector3.BACK)
			st.set_uv(v * 1.06)
			st.set_color(col)
			st.add_vertex(c + Vector3(v.x, v.y, 0) * r * 1.06)
		i += 1
	return st.commit()


# The cloth along the front of the awning (Ted, Dec 1: "more like fabric. It's super thick now"): one thin sheet gathered
# in soft folds, its hem cut in scallops, a braid and a fringe in gold; short returns at both ends.
static func _valance() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var red := Color(0.6, 0.085, 0.1)
	var z := D * 0.5 + 1.35 + 0.035
	var hw := W * 0.5 - 0.17
	var n := 264
	var scal := 24.0
	var at := func(i: int, v: float) -> Vector3:
		var t := float(i) / n
		var x := lerpf(-hw, hw, t)
		var s := absf(sin(PI * t * scal))
		var drop := 0.215 + 0.062 * pow(s, 0.65)
		var fold := (sin(x * 17.0) * 0.5 + sin(x * 7.3 + 1.0) * 0.35) * 0.042 * v + 0.02 * v
		return Vector3(x, 3.19 - drop * v, z + fold)
	var bands := [[0.0, 0.04, GOLD], [0.04, 0.78, red], [0.78, 0.85, GOLD], [0.85, 0.94, red], [0.94, 1.0, GOLD.darkened(0.1)]]
	for i in n:
		for e: Array in bands:
			var cuts := 3 if e[1] - e[0] > 0.5 else 1
			for j in cuts:
				var v0 := lerpf(e[0], e[1], float(j) / cuts)
				var v1 := lerpf(e[0], e[1], float(j + 1) / cuts)
				var tone: Color = e[2]
				if e[0] > 0.9 and i % 2 == 0:
					tone = tone.darkened(0.25)
				for p: Array in [[i, v0], [i + 1, v0], [i + 1, v1], [i, v0], [i + 1, v1], [i, v1]]:
					var px := lerpf(-hw, hw, float(p[0]) / n)
					var c := tone.darkened(0.26 * (0.5 - 0.5 * sin(px * 17.0)) * float(p[1])).srgb_to_linear()
					c.a = p[1]
					st.set_color(c)
					st.add_vertex(at.call(p[0], p[1]))
	for sx: float in [-1.0, 1.0]:   # (the ends: a tapering piece down the awning's edge)
		var m := 10
		for i in m:
			var zz := func(k2: int) -> float: return lerpf(D * 0.5 + 0.1, z, float(k2) / m)
			var yy := func(k2: int) -> float: return lerpf(3.57, 3.19, float(k2) / m)
			var dr := func(k2: int) -> float: return lerpf(0.16, 0.24, float(k2) / m) + 0.03 * absf(sin(PI * k2 / m * 3.0))
			var xx := func(k2: int, v: float) -> float: return sx * (hw + 0.012 + 0.008 * v * sin(k2 * 1.9))
			for e: Array in [[0.0, 0.8, red], [0.8, 0.88, GOLD], [0.88, 1.0, red]]:
				for p: Array in [[i, e[0]], [i + 1, e[0]], [i + 1, e[1]], [i, e[0]], [i + 1, e[1]], [i, e[1]]]:
					var c := (e[2] as Color).srgb_to_linear()
					c.a = 0.0
					st.set_color(c)
					st.add_vertex(Vector3(xx.call(p[0], p[1]), yy.call(p[0]) - dr.call(p[0]) * float(p[1]), zz.call(p[0])))
	st.index()
	st.generate_normals()
	return st.commit()


# Cast-iron columns: a moulded foot, a fluted-looking shaft with a collar, a bell capital under the timber pad.
static func _columns(k: Dictionary) -> void:
	var st := _s(k, "iron")
	var col := Color(0.24, 0.27, 0.25)
	for c: Vector3 in COLUMNS:
		var h := H - GIRDER - 0.094 - c.y
		P.sb(st, c + Vector3(0, 0.03, 0), Vector3(0.24, 0.06, 0.24), 0.012, col, Basis(), 2)
		P.lathe(st, [[0.11, 0.06, col], [0.112, 0.1], [0.085, 0.13], [0.09, 0.16], [0.054, 0.2], [0.05, 0.9], [0.046, h - 0.62], [0.046, h - 0.4]], c, 18)
		P.lathe(st, [[0.046, h - 0.43, GOLD.darkened(0.15)], [0.075, h - 0.42], [0.08, h - 0.4], [0.075, h - 0.38], [0.056, h - 0.37]], c, 18)
		P.lathe(st, [[0.056, h - 0.38, col], [0.06, h - 0.25], [0.078, h - 0.12], [0.115, h - 0.05], [0.12, h - 0.035]], c, 18)
		P.sb(st, c + Vector3(0, h - 0.018, 0), Vector3(0.2, 0.036, 0.26), 0.008, col, Basis(), 2)
		for j in 8:   # ribs up the shaft
			var a := TAU * j / 8.0
			P.tube(st, [c + Vector3(cos(a) * 0.051, 0.24, sin(a) * 0.051), c + Vector3(cos(a) * 0.045, h - 0.45, sin(a) * 0.045)], 0.0075, col.lightened(0.05), 5)


# Five lines of music painted round the top of the walls, with a tune on them.
static func _stave(k: Dictionary) -> void:
	var st := _s(k, "paint")
	var ink := Color(0.24, 0.1, 0.1)
	var tune := [0, 2, 4, 5, 4, 2, 3, 1, 0, 4, 6, 5, 3, 4, 2, 0]
	for side: Array in [[Vector3(-W * 0.5 + T + 0.046, 3.4, 0), Vector3.BACK, Vector3.RIGHT, D - 2.0 * T - 0.1], [Vector3(W * 0.5 - T - 0.046, 3.4, 0), Vector3.FORWARD, Vector3.LEFT, D - 2.0 * T - 0.1]]:
		var c: Vector3 = side[0]
		var u: Vector3 = side[1] * -1.0
		var n: Vector3 = side[2]
		var L: float = side[3]
		var bas := Basis(u, Vector3.UP, u.cross(Vector3.UP))
		for j in 5:
			P.hbox(st, c + Vector3.UP * (j - 2) * 0.085, Vector3(L, 0.009, 0.006), ink, bas)
		for i in tune.size():
			var along: float = -L * 0.5 + 0.45 + i * (L - 0.9) / (tune.size() - 1)
			if absf(along) < 0.3 or absf(absf(along) - 2.3) < 0.3:   # (a ceiling beam's corbel and brace stand here)
				continue
			var at := c + u * (-L * 0.5 + 0.45 + i * (L - 0.9) / (tune.size() - 1)) + Vector3.UP * (int(tune[i]) - 4) * 0.0425
			P.into(st, Transform3D(Basis(u, Vector3.UP, u.cross(Vector3.UP)), at + n * 0.004), func(t: SurfaceTool):
				_note(t, Vector3.ZERO, 0.3, ink, false, 0.006) if i % 4 != 3 else _note(t, Vector3.ZERO, 0.28, ink, true, 0.006))


# Hanging lamps: brass shades like the bells of trumpets.
static func _lamps(k: Dictionary) -> void:
	for at: Vector3 in [Vector3(-2.6, H - 0.47, 0.0), Vector3(2.4, H - 0.47, 0.0), Vector3(DOOR_X, H - 0.47, 2.3), Vector3(-2.85, H - 0.47, -2.3)]:
		P.tube(_s(k, "iron"), [at, at + Vector3(0, -0.5, 0)], 0.008, Color(0.1, 0.1, 0.1), 6)
		P.lathe(_s(k, "gold"), [[0.03, -0.5, GOLD], [0.036, -0.58], [0.05, -0.66], [0.085, -0.73], [0.15, -0.78], [0.2, -0.795], [0.2, -0.805], [0.14, -0.79], [0.075, -0.74], [0.04, -0.66]], at, 24)
		P.blob(_s(k, "bulb"), at + Vector3(0, -0.8, 0), Vector3.ONE * 0.045, Color.WHITE, 0.0, 0.0, Color(-1, 0, 0), 6)
