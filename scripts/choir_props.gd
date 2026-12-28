# The opera house's things to be (the map Choir Practice, Dec 26 2026): a music stand, a gilt chair, a harp, an instrument case and a
# hat box. Laid out as winter_props.gd; the shapes are in choir_props_shapes.gd. Gold, iron, wood and leather are fine_kit.gd's, the
# velvet is well_done_shaders.gd's; paper, printed or plain (the music, the stickers, the striped box), and the case's cloth are the
# shader below.
# Everything faces +z. Nothing here reads where it stands.
extends RefCounted

const FS = preload("res://scripts/fine_shaders.gd")
const WD = preload("res://scripts/well_done_shaders.gd")
const HarpStrings = preload("res://scripts/harp_strings.gd")

# id: [label, size (measured: built_size()), its palette sections, whatever more its type says]
# own_map: only where a map places it, never strewn about at random (prop_library.gd scatter_groups).
const SPECS := {
	"choir_music_stand": ["Music stand", Vector3(0.554, 1.25, 0.427), ["Music", "Furniture"], {"own_map": true}],
	"choir_chair": ["Gilt chair", Vector3(0.467, 0.918, 0.485), ["Furniture", "Music"], {"own_map": true}],
	"choir_harp": ["Harp", Vector3(0.93, 1.778, 0.537), ["Music"], {"own_map": true}],
	"choir_case": ["Instrument case", Vector3(0.452, 1.254, 0.35), ["Music", "Decorations"], {"own_map": true}],
	"choir_hat_box": ["Hat box", Vector3(0.517, 0.392, 0.501), ["Decorations"], {"own_map": true, "shape": "cylinder", "radius": 0.25, "height": 0.392}],
}

static var _cache := {}   # id -> [[[bucket, mesh], ...], how it is moved to stand on the ground, size]


static func has(t: String) -> bool:
	return SPECS.has(t)


static func cats(id: String) -> Array:
	return (SPECS[id][2] as Array).duplicate() if SPECS.has(id) else []


static func types() -> Dictionary:
	var out := {}
	for id: String in SPECS:
		var s: Vector3 = SPECS[id][1]
		var k := pow(s.x * s.y * s.z, 1.0 / 3.0)   # (health, speed and weight as every model prop's: prop_library.gd _by_size)
		var d := {"shape": "box", "size": s, "label": SPECS[id][0], "cat": SPECS[id][2][0], "hp": int(clampf(20.0 + 100.0 * k, 30.0, 220.0)),
				"speed": snappedf(clampf(8.2 - 3.0 * k, 4.0, 8.0), 0.1), "mass": snappedf(clampf(2.3 * k, 0.3, 4.0), 0.1)}
		d.merge(SPECS[id][3], true)
		if d["shape"] == "cylinder":
			d.erase("size")
		out[id] = d
	return out


static func make(id: String) -> Node3D:
	if not _cache.has(id):
		_cache[id] = _put_together(id)
	var root := Node3D.new()
	for e: Array in _cache[id][0]:
		var mi := MeshInstance3D.new()
		mi.name = "m_" + str(e[0])
		mi.mesh = e[1]
		mi.position = _cache[id][1]
		mi.material_override = material(e[0])
		mi.set_meta("clean", true)   # (no dirt over gold and velvet; snow still settles)
		root.add_child(mi)
	if id == "choir_harp":   # (it plays in the band: band.gd GUESTS, band_player.gd)
		root.set_meta("band_parts", {"strings": Vector3.ZERO})
		root.set_meta("band_notes", Vector3(0.05, 1.45, 0.0))
	return root


static func _put_together(id: String) -> Array:
	var k := {}
	load("res://scripts/choir_props_shapes.gd").build(id, k)
	var out := []
	var box := AABB()
	for b: String in k:
		var st: SurfaceTool = k[b]
		st.index()
		st.generate_normals()
		var mesh := st.commit()
		box = mesh.get_aabb() if out.is_empty() else box.merge(mesh.get_aabb())
		out.append([b, mesh])
	var mid := box.get_center() if id != "choir_hat_box" else Vector3.ZERO   # (that one is round: its bow may lean, its box may not)
	return [out, -Vector3(mid.x, box.position.y, mid.z), box.size]


static func built_size(id: String) -> Vector3:
	make(id).free()
	return _cache[id][2]


# ---------------------------------------------------------------- paper

# UV2.y: a number of its own. COLOR as seen; its alpha says what is printed on it: 1 nothing, 0 a page of music (UV meters from the
# page's foot, its left corner), 0.25 a star, 0.5 a cloud, 0.75 a halo (round stickers: UV -1..1 across them), 0.93 no paper but the
# pebbled cloth on the instrument case.
const PAPER := """
shader_type spatial;
render_mode diffuse_burley, cull_disabled;
varying vec3 lp;
NOISE
void vertex() { lp = VERTEX; }
// how much of a pixel w wide is covered by a line of half width hw, its middle d away
float ink(float d, float hw, float w) { return max(0.0, min(d + w * 0.5, hw) - max(d - w * 0.5, -hw)) / w; }
float fill(float d, float w) { return clamp(0.5 - d / w, 0.0, 1.0); }
// how high the note in slot c of line r sits, in half steps between the lines
float tune(float c, float r, float sd) { return floor(3.6 + 3.0 * sin(c * 0.83 + r * 2.3 + sd * 9.0) + 2.6 * (h3(vec3(c, r, sd * 31.0)) - 0.5)); }
float music(vec2 p, float sd, float w) {
	const float GAP = 0.0047;      // between two lines
	const float LINE = 0.0505;     // from one row of music to the next
	const float SLOT = 0.0122;
	float r = floor((p.y - 0.014) / LINE);
	float x = p.x - 0.014;
	if (r < 0.0 || r > 4.0 || x < 0.0 || p.x > 0.198) { return 0.0; }
	float y = p.y - 0.014 - r * LINE - 0.014;   // (0: the lowest line)
	float close = clamp(floor(y / GAP + 0.5), 0.0, 4.0);
	float away = smoothstep(0.35, 0.9, w / GAP);
	float k = mix(ink(y - close * GAP, 0.00032, w), 0.14 * step(-0.002, y) * step(y, GAP * 4.0 + 0.002), away) * 0.8;
	float bar = mod(x + 0.0001, SLOT * 5.0);
	k = max(k, ink(min(bar, SLOT * 5.0 - bar), 0.0005, w) * step(0.0, y) * step(y, GAP * 4.0) * 0.85);
	float c = floor(x / SLOT);
	if (c > 14.0) { return k; }
	float a = c - mod(c, 2.0);
	float na = tune(a, r, sd) * GAP * 0.5;
	float nb = tune(a + 1.0, r, sd) * GAP * 0.5;
	float up = na + nb < GAP * 4.0 ? 1.0 : -1.0;
	float me = c - a < 0.5 ? na : nb;
	vec2 q = vec2(x - (c + 0.5) * SLOT, y - me);
	float there = step(0.12, h3(vec3(c + 40.0, r, sd * 17.0)));
	float tall = q.y * up;
	k = max(k, ink(q.x - up * 0.0028, 0.00042, w) * step(0.0, tall) * step(tall, 0.0155) * there * 0.9);
	vec2 e = vec2(q.x * 0.94 + q.y * 0.34, q.y * 0.94 - q.x * 0.34) / vec2(0.0034, 0.0024);
	k = max(k, fill((length(e) - 1.0) * 0.0024, w) * there);
	// a beam over a pair of them
	float f = (x - (a + 0.5) * SLOT - up * 0.0028) / SLOT;
	float both = step(0.12, h3(vec3(a + 40.0, r, sd * 17.0))) * step(0.12, h3(vec3(a + 41.0, r, sd * 17.0))) * step(0.3, h3(vec3(a, r, sd * 5.0)));
	return max(k, ink(y - mix(na, nb, f) - up * 0.0148, 0.0011, w) * step(0.0, f) * step(f, 1.0) * both);
}
void fragment() {
	vec3 col = COLOR.rgb;
	float w = max(length(dFdx(lp)), length(dFdy(lp))) + 1e-6;
	float uw = max(length(dFdx(UV)), length(dFdy(UV))) + 1e-6;
	float sd = UV2.y;
	float fib = mix(n3(lp * vec3(420.0, 300.0, 420.0) + sd * 40.0), 0.5, smoothstep(0.2, 0.8, w * 400.0));
	float age = fb(lp * 13.0 + sd * 20.0);
	float rough = 0.86;
	if (COLOR.a < 0.1) {
		float edge = min(min(UV.x, 0.212 - UV.x), min(UV.y, 0.285 - UV.y));
		col *= mix(vec3(0.9, 0.84, 0.72), vec3(1.0), smoothstep(-0.004, 0.022, edge + 0.012 * (age - 0.5)));
		col = mix(col, vec3(0.1, 0.075, 0.07), music(UV, sd, uw) * 0.92);
		// a small halo at the head of the page
		vec2 h = (UV - vec2(0.106, 0.273)) * vec2(1.0, 2.1);
		col = mix(col, vec3(0.72, 0.5, 0.16), ink(length(h) - 0.0115, 0.0011, uw * 1.6));
	} else if (COLOR.a < 0.9) {
		vec2 p = UV;
		float r = length(p);
		vec3 pale = vec3(0.93, 0.89, 0.78);
		vec3 gold = vec3(0.95, 0.72, 0.28);
		col = mix(pale, col, fill(r - 0.8, uw));
		col = mix(col, gold, ink(r - 0.8, 0.035, uw));
		if (COLOR.a < 0.4) {
			float an = 0.62832;
			float a = mod(atan(p.x, p.y) + an, 2.0 * an) - an;
			vec2 q = r * vec2(cos(a), abs(sin(a)));
			vec2 tip = vec2(0.62, 0.0);
			vec2 d = normalize(0.27 * vec2(cos(an), sin(an)) - tip);
			col = mix(col, gold, fill(dot(q - tip, vec2(d.y, -d.x)), uw));
		} else if (COLOR.a < 0.6) {
			float d = min(min(length(p - vec2(-0.3, -0.06)) - 0.2, length(p - vec2(-0.02, 0.1)) - 0.29), length(p - vec2(0.32, -0.03)) - 0.22);
			vec2 b = abs(p - vec2(0.01, -0.16)) - vec2(0.36, 0.05);
			d = min(d, length(max(b, 0.0)) + min(max(b.x, b.y), 0.0) - 0.06);
			col = mix(col, vec3(0.97, 0.96, 0.92), fill(d, uw));
			col = mix(col, vec3(0.62, 0.74, 0.76), fill(d + 0.03, uw) * smoothstep(-0.05, -0.2, p.y) * 0.7);
		} else {
			vec2 q = (p - vec2(0.0, 0.05)) * vec2(1.0, 2.2);
			col = mix(col, gold, ink(length(q) - 0.5, 0.08, uw * 1.6));
		}
		float worn = smoothstep(0.62, 0.72, n3(lp * 60.0 + sd * 30.0) * 0.6 + n3(lp * 190.0 + sd * 9.0) * 0.4 + 0.2 * smoothstep(0.75, 1.0, r));
		col = mix(col, vec3(0.5, 0.45, 0.36), worn * 0.8);
		rough = 0.55;
	} else if (COLOR.a < 0.96) {
		// pebbled cloth over a hard shell: rubbed paler here and there, a scratch or two
		float near = 1.0 - smoothstep(0.25, 0.9, w * 330.0);
		float peb = mix(0.5, n3(lp * 430.0) * 0.65 + n3(lp * 910.0 + 7.0) * 0.35, near);
		float rub = smoothstep(0.56, 0.8, age) * 0.35;
		vec3 sp = lp * vec3(26.0, 9.0, 26.0) + vec3(lp.y * 31.0, 0.0, lp.x * 11.0);
		float nick = (1.0 - smoothstep(0.0, 0.012 + w * 20.0, abs(n3(sp) - 0.5))) * smoothstep(0.6, 0.72, n3(lp * 15.0 + 3.0)) * near;
		col *= 0.8 + 0.4 * peb;
		col = mix(col, vec3(0.36, 0.44, 0.38), rub * 0.4 + nick * 0.16);
		rough = 0.5 + 0.22 * peb + 0.2 * rub;
		vec3 dx = dFdx(VERTEX);
		vec3 dy = dFdy(VERTEX);
		vec3 r1 = cross(dy, NORMAL);
		vec3 r2 = cross(NORMAL, dx);
		float det = dot(dx, r1);
		float hh = peb * 0.00035 * near;
		NORMAL = normalize(abs(det) * NORMAL - sign(det) * (dFdx(hh) * r1 + dFdy(hh) * r2));
	}
	col *= 0.93 + 0.07 * fib + 0.05 * (age - 0.5);
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = 0.25;
	METALLIC = 0.0;
}
"""

static var _paper: ShaderMaterial


static func material(bucket: String) -> Material:
	if bucket == "strings__harp":
		return HarpStrings.material()
	if bucket != "cp_paper":
		return WD.material(bucket)
	if _paper == null:
		_paper = ShaderMaterial.new()
		_paper.shader = load("res://scripts/shader_ahead.gd").of(PAPER.replace("NOISE", FS.NOISE))
	return _paper


# (fx_warmup.gd: what is made here)
static func materials() -> Array:
	return [material("cp_paper"), HarpStrings.material()]
