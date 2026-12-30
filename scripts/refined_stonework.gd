# The rest of the dungeon's building pieces, rebuilt (Dec 1; the walls are refined_masonry.gd): floors, grates, spikes,
# foundations, stairs, pillars, columns, barriers and rubble. The same sizes and, to the centimetre, the same heights
# to stand on as the KayKit ones (tools/_old_heights.gd compares them), so maps built with them play as they did.
#
# Floors are laid by the thousand, so a plain one is a box: its flagstones, boards or earth are the shader's work,
# and no two tiles side by side are alike (the pattern's tones come from where the tile stands).
extends RefCounted

const CP = preload("res://scripts/classic_props.gd")
const RM = preload("res://scripts/refined_models.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const M = preload("res://scripts/refined_masonry.gd")
const Rubble = preload("res://scripts/refined_rubble.gd")

static var live := true

const FLAG := Color(0.47, 0.44, 0.4)
const EARTH := Color(0.37, 0.295, 0.21)
const ROCK := Color(0.47, 0.43, 0.385)
const OAK := Color(0.4, 0.27, 0.16)
const OAK_D := Color(0.25, 0.165, 0.11)
const IRON := Color(0.16, 0.16, 0.17)
const TOP := 0.1125     # a tile's top
const DIRT := 0.09375   # ...and an earth floor's
# how a vertex of the "stone" material is drawn (its colour's alpha: refined_masonry.gd)
const ROWS := 0.75      # courses of blocks at every height
const SLAB := 0.5       # one piece of stone
const CUT := 0.0        # dressed, clean

const BUILDERS := {
	"dungeon/floor_tile_large": "_piece", "dungeon/floor_tile_large_rocks": "_piece", "dungeon/floor_tile_small": "_piece",
	"dungeon/floor_tile_small_broken_A": "_piece", "dungeon/floor_tile_small_broken_B": "_piece", "dungeon/floor_tile_small_corner": "_piece",
	"dungeon/floor_tile_small_decorated": "_piece", "dungeon/floor_tile_small_weeds_A": "_piece", "dungeon/floor_tile_small_weeds_B": "_piece",
	"dungeon/floor_tile_big_grate": "_piece", "dungeon/floor_tile_big_grate_open": "_piece", "dungeon/floor_tile_big_spikes": "_piece",
	"dungeon/floor_tile_extralarge_grates": "_piece", "dungeon/floor_tile_extralarge_grates_open": "_piece",
	"dungeon/floor_tile_grate": "_piece", "dungeon/floor_tile_grate_open": "_piece",
	"dungeon/floor_dirt_large": "_piece", "dungeon/floor_dirt_large_rocky": "_piece", "dungeon/floor_dirt_small_A": "_piece",
	"dungeon/floor_dirt_small_B": "_piece", "dungeon/floor_dirt_small_C": "_piece", "dungeon/floor_dirt_small_D": "_piece",
	"dungeon/floor_dirt_small_corner": "_piece", "dungeon/floor_dirt_small_weeds": "_piece",
	"dungeon/floor_wood_large": "_piece", "dungeon/floor_wood_large_dark": "_piece", "dungeon/floor_wood_small": "_piece", "dungeon/floor_wood_small_dark": "_piece",
	"dungeon/floor_foundation_allsides": "_piece", "dungeon/floor_foundation_corner": "_piece", "dungeon/floor_foundation_diagonal_corner": "_piece",
	"dungeon/floor_foundation_front": "_piece", "dungeon/floor_foundation_front_and_back": "_piece", "dungeon/floor_foundation_front_and_sides": "_piece",
	"dungeon/stairs": "_piece", "dungeon/stairs_narrow": "_piece", "dungeon/stairs_wide": "_piece", "dungeon/stairs_walled": "_piece",
	"dungeon/stairs_wall_left": "_piece", "dungeon/stairs_wall_right": "_piece", "dungeon/stairs_wood": "_piece", "dungeon/stairs_wood_decorated": "_piece",
	"dungeon/pillar": "_piece", "dungeon/pillar_decorated": "_piece", "dungeon/column": "_piece",
	"dungeon/barrier": "_piece", "dungeon/barrier_half": "_piece", "dungeon/barrier_column": "_piece", "dungeon/barrier_colum_half": "_piece", "dungeon/barrier_corner": "_piece",
	"dungeon/rubble_half": "_piece", "dungeon/rubble_large": "_piece",
	"dungeon/rubble_wood": "_piece", "dungeon/rubble_stone": "_piece", "dungeon/rubble_plaster": "_piece",
}

const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform int mode = 0;     // 0 flagstones, 1 earth, 2 boards (along x), 3 leaves
// Condition (note #25, Dec 18; as refined_village_a.gd's), flags and boards: 0 as they are; -1 pristine (no moss,
// cracks, scrapes or stains, polished); +1 decrepit (more broken flags, open joints, rot-grey boards, char patches)
uniform float cond = 0.0;
varying vec3 lp;
varying vec3 ln;
varying flat float org;   // (flat: a smooth one is rounded per pixel, and the dice below turned that into speckled boards and flags)
""" + M.G.LIB + M.MZ.LIB + """
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
float sn(vec2 p) { return vn(mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p) * 0.65 + vn(p * 2.3 + 11.0) * 0.35; }   // (turned, two sizes: no square blotches)
// decay (cond > 0, refined_village_a.gd): char in patches, crazed into blocks
float char_of(vec2 qs) { return smoothstep(0.6, 0.7, vn(qs * 0.55 + 40.0) * 0.75 + vn(qs * 3.0 + 41.0) * 0.25); }
vec3 charred(vec2 qs, float fine) {
	vec2 g = qs * vec2(11.0, 7.0);
	vec2 f = fract(g + vec2(0.5 * floor(g.y), 0.0));
	float seam = 1.0 - smoothstep(0.0, 0.1, min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)));
	return vec3(0.06, 0.055, 0.05) * (0.7 + 0.6 * fine) * (1.0 - 0.6 * seam) + vec3(0.05, 0.05, 0.055) * (1.0 - seam) * h21(floor(g) + 2.0);
}
// round spots on a jittered grid (pits, grit): value noise cut at a threshold makes blocky crosses that read as camouflage
float dots(vec2 p, float share, float r0, float r1) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float o = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = i + vec2(float(x), float(y));
			float h = h21(c + 17.0);
			if (h < share) {
				vec2 at = vec2(h21(c + 3.1), h21(c + 8.7)) + vec2(float(x), float(y));
				float r = mix(r0, r1, h21(c + 5.3));
				vec2 dd = (f - at) * vec2(1.0, 0.8 + 0.4 * h);
				o = max(o, smoothstep(r, r * 0.45, length(dd)));
			}
		}
	}
	return o;
}
void vertex() {
	lp = VERTEX;
	ln = NORMAL;
	org = floor(h21(floor(MODEL_MATRIX[3].xz * 2.0 + 0.5)) * 61.0);
}
void fragment() {
	vec3 col = COLOR.rgb;
	vec3 an = abs(ln);
	bool up = an.y > 0.6;
	vec2 q = up ? lp.xz : (an.x > an.z + 0.002 ? lp.zy : lp.xy);
	float n = vn(q * 1.9 + org) * 0.6 + vn(q * 6.3 + org) * 0.4;
	float px = max(fwidth(q.x), fwidth(q.y));
	float fine = mix(0.5, vn(q * 44.0), 1.0 - smoothstep(0.004, 0.012, px));   // (fades before it is pixel-sized: refined_masonry.gd)
	float tiny = 1.0 - smoothstep(0.007, 0.018, px);
	float fk = 1.0 - smoothstep(0.0015, 0.005, px);   // (sub-pixel relief sparkles in a low sun: refined_masonry.gd)
	float height = 0.0;
	float rough = 0.92;
	float spec = 0.28;
	float metal = 0.0;
	float cav = 0.0;                            // 1 down in a joint
	float pr = max(-cond, 0.0);                 // pristine (heaven)
	float dc = max(cond, 0.0);                  // decrepit (hell)
	float keep = 1.0 - step(cond, -0.01);       // 0 in heaven: no weather, no damage
	if (mode == 0) {
		// flags: a 75 cm grid, some cut in two one way or the other, some in four; worn round at the edges
		float face = 1.0;
		float id = 0.5;
		if (ln.y > 0.6) {
			vec2 c = q / 0.75;
			vec2 i = floor(c + 100.0);
			vec2 f = fract(c + 100.0);
			float s = h21(i + org + 3.0);
			vec2 e = min(f, 1.0 - f);
			float d = min(e.x, e.y);
			id = h21(i + org + 11.0);
			if (s < 0.3) { d = min(d, abs(f.x - 0.5)); id = fract(id + step(0.5, f.x) * 0.41); }
			else if (s < 0.6) { d = min(d, abs(f.y - 0.44)); id = fract(id + step(0.44, f.y) * 0.41); }
			else if (s < 0.72) { d = min(d, min(abs(f.x - 0.56), abs(f.y - 0.5))); id = fract(id + step(0.56, f.x) * 0.41 + step(0.5, f.y) * 0.29); }
			d *= 0.75;
			float chip = (fine - 0.5) * 0.008 + (vn(q * 9.0 + org) - 0.5) * 0.02;
			face = mix(smoothstep(0.006, 0.02 + px, d + chip), 0.9, smoothstep(0.01, 0.04, px));
			height += face * 0.012 + smoothstep(0.01, 0.12, d) * 0.006;
		}
		cav = 1.0 - face;
		// (Ted, Dec 6: "too cartoony": flags of one stone, a little warmer or cooler each, mottled, never a new colour)
		vec3 stone = col * (0.86 + 0.24 * id) * (0.82 + 0.28 * n) * (0.92 + 0.14 * fine);
		stone *= mix(vec3(1.0), vec3(0.95, 0.98, 1.03), smoothstep(0.55, 1.0, fract(id * 7.3)) * 0.7);
		stone *= mix(vec3(1.0), vec3(1.05, 1.0, 0.92), smoothstep(0.6, 1.0, fract(id * 13.7)) * 0.8);
		float mot = vn(q * 11.0 + id * 9.0) * 0.55 + vn(q * 23.0 + 4.0) * 0.45;
		stone *= 0.88 + 0.24 * mix(0.5, mot, 1.0 - smoothstep(0.004, 0.015, px));
		float tx = mix(0.5, vn(q * 13.0 + id * 7.3) * 0.4 + vn(q * 36.0 + org) * 0.35 + vn(q * 88.0) * 0.25, 1.0 - smoothstep(0.003, 0.012, px));   // (refined_masonry.gd; Dec 14: no castle texture)
		stone *= 0.88 + 0.24 * tx;
		height += (tx - 0.5) * 0.002 * face * (1.0 - smoothstep(0.004, 0.02, px));
		float pit = dots(q * 31.0, 0.06 + 0.3 * fract(id * 5.3), 0.12, 0.3) * (1.0 - smoothstep(0.004, 0.012, px));   // (at 23 a metre they read as camouflage blots)
		stone *= 1.0 - 0.14 * pit * keep;
		// (straight-edged, as on the walls: flags snapped across, and scrapes where things were dragged)
		float crk = 0.0;
		if (px < 0.03) {
			crk = step(0.8 - 0.35 * dc, fract(id * 23.7 + org * 0.13)) * st_crack(q + id * 9.0 + org, 2.6, 0.38, 0.007 + px * 0.5) * face * keep;
			vec2 ga = st_gash(q + org * 1.3) * face * (1.0 - smoothstep(0.006, 0.02, px)) * keep;
			stone *= 1.0 + 0.08 * ga.x * ga.y;
			height -= ga.x * 0.0015;
		}
		stone *= 1.0 - 0.42 * crk;
		col = mix(mix(col, vec3(0.56, 0.52, 0.45), 0.5) * 0.48 * (0.75 + 0.5 * fine), stone, face);   // (lime mortar, sunk)
		if (cond > 0.0) {
			col = mix(col, col * 0.35, (1.0 - face) * 0.6 * cond);   // (the joints open and dark)
			col = mix(col, charred(q, fine), char_of(q + org) * 0.75 * cond);
		}
		float moss = smoothstep(0.52 - 0.06 * dc, 0.68, sn(q * 2.3 + org + 5.0) + 0.14 * sn(q * 17.0 + 3.0)) * (0.25 + 0.75 * (1.0 - face)) * keep;
		float mh;   // (Dec 14: fuzzy, moss_glsl.gd)
		vec4 mz = moss_fuzz(q + org, moss, px, vec3(0.16, 0.2, 0.09), vec3(0.27, 0.3, 0.13), mh);
		col = mix(col, mz.rgb, mz.a * 0.55);
		height += mh * 0.55;
		float wear = smoothstep(0.55, 0.8, vn(q * 1.1 + org * 2.3));      // trodden smooth
		rough -= wear * 0.16 * face;
		rough = mix(rough, 0.5, pr);
		height += (fine * 0.0025 - pit * 0.003 * keep) * fk - crk * 0.006;
	} else if (mode == 1) {
		float peb = dots(q * 14.0 + org, 0.45, 0.18, 0.42) * tiny;
		float peb2 = dots(q * 41.0 + org, 0.5, 0.15, 0.38) * (1.0 - smoothstep(0.003, 0.008, px));
		col *= 0.66 + 0.45 * n + 0.22 * (fine - 0.5);
		col = mix(col, vec3(0.43, 0.39, 0.34) * (0.6 + 0.6 * h21(floor(q * 14.0) + org)), max(peb * 0.6, peb2 * 0.4));
		col = mix(col, col * 0.62, smoothstep(0.56, 0.75, vn(q * 2.7 + org + 8.0)) * 0.7);   // damp
		height = n * 0.012 + peb * 0.012 + (peb2 * 0.004 + fine * 0.004) * fk;
		float mh;   // (Dec 14: fuzzy, moss_glsl.gd)
		vec4 mz = moss_fuzz(q + org, smoothstep(0.55, 0.9, vn(q * 2.1 + org + 21.0) + 0.1 * fine) * keep, px, vec3(0.15, 0.19, 0.08), vec3(0.26, 0.29, 0.12), mh);
		col = mix(col, mz.rgb, mz.a * 0.6);
		height += mh * 0.6;
	} else if (mode == 2) {
		float bw = 0.1875;
		float row = floor(q.y / bw + 40.0);
		float fy = fract(q.y / bw + 40.0);
		float sx = q.x + 0.75 * h21(vec2(row, org)) - 0.4;
		float seg = floor(sx / 1.5 + 20.0);
		float fx = fract(sx / 1.5 + 20.0) * 1.5;
		float id = h21(vec2(row, seg) + org);
		vec2 g = vec2(q.x * 1.2 + id * 17.0, q.y * 1.0 + id * 5.0);
		float grain = mix(0.5, vn(vec2(g.x * 1.6, g.y * 55.0)), 1.0 - smoothstep(0.006, 0.016, px)) * 0.6 + mix(0.5, vn(vec2(g.x * 5.0, g.y * 150.0)), 1.0 - smoothstep(0.002, 0.006, px)) * 0.4;
		float knot = smoothstep(0.16, 0.02, length(vec2(fract(g.x * 0.8) - 0.5, (fy - 0.5) * 0.28) * vec2(1.0, 2.2))) * step(0.72, h21(vec2(floor(g.x * 0.8), row)));
		float d = min(min(fy, 1.0 - fy) * bw, min(fx, 1.5 - fx));
		float gap = mix(smoothstep(0.002, 0.007 + px, d), 0.95, smoothstep(0.008, 0.03, px));
		col *= (0.72 + 0.42 * id) * (0.7 + 0.5 * grain) * (1.0 - 0.45 * knot) * (0.9 + 0.2 * n);
		float nail = smoothstep(0.007, 0.004, length(vec2(min(fx, 1.5 - fx) - 0.04, (min(fy, 1.0 - fy) - 0.22) * bw)));
		col = mix(col, vec3(0.1, 0.095, 0.09), nail);
		col *= mix(0.22, 1.0, gap);
		col *= 1.0 - 0.3 * smoothstep(0.6, 0.8, vn(q * 1.7 + org + 4.0)) * keep;
		if (cond > 0.0) {
			// hell: rot greying the boards, dark wet stains, char in patches crazed into blocks
			float lum = dot(col, vec3(0.33));
			col = mix(col, vec3(0.42, 0.4, 0.37) * (0.55 + 0.9 * lum), 0.45 * cond);
			col *= 1.0 - 0.35 * smoothstep(0.55, 0.8, vn(q * vec2(0.8, 2.5) + org + 20.0)) * cond;
			col = mix(col, charred(vec2(q.x * 0.5, q.y * 1.6), grain), char_of(q + org) * 0.85 * cond);
		}
		height = gap * 0.008 + grain * 0.002 * fk + smoothstep(0.004, 0.03, d) * 0.002;
		cav = 1.0 - gap;
		rough = mix(0.78, 0.4, pr);
	} else {
		col *= 0.75 + 0.4 * vn(q * 16.0);
		rough = 0.75;
	}
	float dust = (mode == 0 && COLOR.a < 0.9) ? 1.0 : 0.0;   // (a broken flag's pieces down in its hole)
	col = mix(col, vec3(0.42, 0.37, 0.3) * (0.8 + 0.4 * n), dust * 0.3 * (0.5 + fine));
	rough = mix(rough, 1.0, dust);
	spec = 0.28 - 0.2 * dust;
#ifdef LOOK
	lk_wear(lk_lp, lk_ln, lk_at, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y, cav, px, col, height, rough, spec, metal);   // (moss, soot, ice, blood: look_layer.gd)
#endif
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	// (every pixel takes its slopes, the flat ones too: taken only where the height was not 0 they were rubbish along
	// the edge of every line, which broke up into dashes)
	{
		vec3 dpx = dFdx(VERTEX);
		vec3 dpy = dFdy(VERTEX);
		vec3 r1 = cross(dpy, NORMAL);
		vec3 r2 = cross(NORMAL, dpx);
		float det = dot(dpx, r1);
		vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
		grad *= min(1.0, abs(det) * 0.55 / max(length(grad), 1e-12));
		vec3 bent = abs(det) * NORMAL - grad * (1.0 - smoothstep(0.008, 0.035, px));
		NORMAL = dot(bent, bent) > 0.0 ? normalize(bent) : NORMAL;
	}
}
"""

static var _mats := {}


static func _mat(m: String) -> Material:
	if m in ["flag", "earth", "planks", "leaf"]:
		if not _mats.has(m):
			if not _mats.has("shader"):
				var sh: Shader = load("res://scripts/shader_ahead.gd").of(SHADER)
				_mats["shader"] = sh
			var sm := ShaderMaterial.new()
			sm.shader = _mats["shader"]
			sm.set_shader_parameter("mode", ["flag", "earth", "planks", "leaf"].find(m))
			_mats[m] = sm
		return _mats[m]
	if m in ["stone", "unseen"]:
		return M._mat("stone")
	if m == "lumber":
		return RM.lumber_mat()
	if m.begins_with("fb_") or m.begins_with("x_"):   # (pillar_decorated's banner and arms)
		return load("res://scripts/finish_banners.gd").mat(m.trim_prefix("fb_"))
	return RM.dungeon()._mat(m)


static func _s(k: Dictionary, m: String) -> SurfaceTool:
	if not k.has(m):
		k[m] = P.begin()
	return k[m]


static func _piece(root: Node3D, id: String) -> void:
	var made: Array = RM._cached("s_" + id, func() -> Array:
		var k := {}
		_build(k, id.get_slice("/", 1))
		var out := []
		for m: String in k:
			if k[m] is SurfaceTool:
				var mesh := CP._end(k[m], true)
				if mesh.get_surface_count() > 0:
					out.append([m, mesh])
		return out)
	for e: Array in made:
		var mi := RM._put(root, e[1], _mat(str(e[0]).get_slice(":", 0)), not str(e[0]) in ["leaf", "loose"])
		mi.name = "m_" + str(e[0]).replace(":", "_")
		mi.visible = str(e[0]) != "unseen"
		if str(e[0]).begins_with("x_"):
			load("res://scripts/fine_kit.gd").dress(mi, str(e[0]))


static func _c(col: Color, a: float) -> Color:
	return Color(col.r, col.g, col.b, a)


static func _q(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, out: Vector3) -> void:
	P.grp(st)
	CP._quad(st, a, b, c, d, col, out)


# A crisp box, every face its own, no matter how it is turned.
static func _bx(st: SurfaceTool, c: Vector3, s: Vector3, col: Color, bas := Basis(), bottom := true) -> void:
	var h := s * 0.5
	for i in 3:
		for sg: float in [-1.0, 1.0]:
			if i == 1 and sg < 0.0 and not bottom:
				continue
			var n: Vector3 = bas[i] * sg
			var a: Vector3 = bas[(i + 1) % 3] * h[(i + 1) % 3]
			var b: Vector3 = bas[(i + 2) % 3] * h[(i + 2) % 3]
			var f := c + n * h[i]
			_q(st, f - a - b, f + a - b, f + a + b, f - a + b, col, n)


# A prism: an outline in x and z, from y0 up to y1. `hole`: an outline cut out of its top (and its walls drawn down
# to `hole_y`, and a floor there unless hole_y is under y0).
static func _prism(st: SurfaceTool, pts: PackedVector2Array, y0: float, y1: float, col: Color, hole := PackedVector2Array(), hole_y := 0.0, hst: SurfaceTool = null, hcol := Color.WHITE, bottom := true) -> void:
	var c := Vector2.ZERO
	for p in pts:
		c += p / pts.size()
	var tops := [pts]
	if not hole.is_empty():
		tops = []
		var hc := 0.0
		for p in hole:
			hc += p.x / hole.size()
		for half in 2:
			var side := PackedVector2Array([Vector2(-50, -50), Vector2(hc, -50), Vector2(hc, 50), Vector2(-50, 50)]) if half == 0 \
					else PackedVector2Array([Vector2(hc, -50), Vector2(50, -50), Vector2(50, 50), Vector2(hc, 50)])
			for part: PackedVector2Array in Geometry2D.intersect_polygons(pts, side):
				tops.append_array(Geometry2D.clip_polygons(part, hole))
	for poly: PackedVector2Array in tops:
		var idx := Geometry2D.triangulate_polygon(poly)
		for t in range(0, idx.size() - 2, 3):
			P.grp(st)
			CP._tri(st, _v(poly[idx[t]], y1), _v(poly[idx[t + 1]], y1), _v(poly[idx[t + 2]], y1), col, Vector3.UP)
			if bottom:
				P.grp(st)
				CP._tri(st, _v(poly[idx[t]], y0), _v(poly[idx[t + 1]], y0), _v(poly[idx[t + 2]], y0), col.darkened(0.3), Vector3.DOWN)
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var out := Vector3((b - a).y, 0, -(b - a).x)
		if out.dot(_v((a + b) * 0.5 - c, 0.0)) < 0.0:
			out = -out
		_q(st, _v(a, y0), _v(b, y0), _v(b, y1), _v(a, y1), col.darkened(0.06), out)
	if hole.is_empty():
		return
	var h := Vector2.ZERO
	for p in hole:
		h += p / hole.size()
	for i in hole.size():
		var a := hole[i]
		var b := hole[(i + 1) % hole.size()]
		var inn := Vector3((b - a).y, 0, -(b - a).x)
		if inn.dot(_v(h - (a + b) * 0.5, 0.0)) < 0.0:
			inn = -inn
		_q(st, _v(a, hole_y), _v(b, hole_y), _v(b, y1), _v(a, y1), _c(Color(col.r, col.g, col.b).lerp(Color(0.3, 0.24, 0.17), 0.55).darkened(0.4), col.a), inn)   # (the broken edge: raw, dirty, in shadow)
		if hst != null:
			P.grp(hst)
			CP._tri(hst, _v(a, hole_y), _v(b, hole_y), _v(h, hole_y), hcol, Vector3.UP)


# What is left of a broken flag (Ted, Dec 6: "the bricks in the hole don't match the intact bricks"; they were little
# blocks of another stone). The hole is cut into wedges from a point off its middle, as a flag cracks under a blow;
# each wedge is a slab of the same flag material (so its face carries on the pattern round it), pulled in from the
# break, sunk and tipped down toward the middle. A: one wedge gone; B: two of five left out.
static func _shards(flag: SurfaceTool, hole: PackedVector2Array, a_kind: bool, rng: RandomNumberGenerator) -> void:
	var c0 := Vector2(0.06, -0.04) if a_kind else Vector2(-0.07, 0.05)
	var cuts: Array = [0, 2, 4, 6, 8, 10] if a_kind else [0, 2, 5, 7, 9]
	var gone: Array = [3] if a_kind else [1, 3]
	for w in cuts.size():
		if w in gone:
			continue
		var i0: int = cuts[w]
		var i1: int = cuts[(w + 1) % cuts.size()]
		if i1 <= i0:
			i1 += hole.size()
		var poly := PackedVector2Array([c0])
		for i in range(i0, i1 + 1):
			poly.append(hole[i % hole.size()])
		var mid := Vector2.ZERO
		for p in poly:
			mid += p / poly.size()
		for i in poly.size():   # (a gap along every break, and the pieces a little apart)
			poly[i] = mid + (poly[i] - mid) * (0.84 - 0.03 / maxf((poly[i] - mid).length(), 0.05))
		var outer := (hole[i0 % hole.size()] + hole[i1 % hole.size()]) * 0.5
		var axis := (hole[i1 % hole.size()] - hole[i0 % hole.size()]).normalized()
		var side := Vector2(-axis.y, axis.x)
		var reach := 0.05
		for p in poly:
			reach = maxf(reach, absf((p - outer).dot(side)))
		# the outer edge hangs just under the rim, the inner end is down on the earth floor (6 mm, the hole's floor); only
		# the top 4 cm of a flag broke away, so they tip well down
		var drop := rng.randf_range(0.012, 0.03)
		var tip := asin(clampf((TOP - drop - 0.04 - 0.008) / reach, 0.0, 0.5)) * rng.randf_range(0.85, 1.0)
		var piv := Vector3(outer.x, TOP, outer.y)
		var bas := Basis(Vector3(axis.x, 0, axis.y), tip if (mid - outer).dot(side) > 0.0 else -tip)
		var xf := Transform3D(bas, piv - bas * piv + Vector3(0, -drop, 0))
		var col := _c(FLAG.lerp(EARTH, 0.3).darkened(rng.randf_range(0.18, 0.3)), 0.8)   # (alpha 0.8: dusty, matt; with the flags' sheen, tipped toward you they read as glass)
		P.into(flag, xf, func(t: SurfaceTool): _prism(t, poly, TOP - 0.04, TOP, col, PackedVector2Array(), 0.0, null, Color.WHITE, false))


static func _v(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


static func _rect(w: float, d: float, at := Vector2.ZERO) -> PackedVector2Array:
	return PackedVector2Array([at + Vector2(-w, -d) * 0.5, at + Vector2(w, -d) * 0.5, at + Vector2(w, d) * 0.5, at + Vector2(-w, d) * 0.5])


# A rough stone: a box with its corners knocked about, each face bulging to a point.
static func _rock(st: SurfaceTool, at: Vector3, r: Vector3, col: Color, rng: RandomNumberGenerator, yaw := 9.0) -> void:
	at.y = maxf(at.y, r.y * 1.1 + minf(r.z * 0.27, 0.06))   # (never under the ground: the piece would be stood up on it)
	var bas := Basis(Vector3.UP, rng.randf() * TAU if yaw > 8.0 else yaw) * Basis(Vector3.RIGHT, rng.randf_range(-0.25, 0.25))
	var pts := []
	for c in 8:
		var s := Vector3(1 if c & 1 else -1, 1 if c & 2 else -1, 1 if c & 4 else -1)
		var tight := 0.74 if s.y > 0 else 0.96
		pts.append(at + bas * (Vector3(s.x * tight, s.y, s.z * tight) * r * Vector3(rng.randf_range(0.74, 1.05), rng.randf_range(0.78, 1.08), rng.randf_range(0.74, 1.05))))
	var tone := _c(col.darkened(rng.randf() * 0.25), SLAB)
	for f: Array in [[0, 1, 3, 2], [4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6], [0, 2, 6, 4], [1, 3, 7, 5]]:
		var mid: Vector3 = (pts[f[0]] + pts[f[1]] + pts[f[2]] + pts[f[3]]) * 0.25
		var out := mid - at
		mid += out * 0.12
		for j in 4:
			P.grp(st)
			CP._tri(st, pts[f[j]], pts[f[(j + 1) % 4]], mid, tone, out)


# A tuft of broad leaves.
static func _weed(k: Dictionary, at: Vector3, s: float, seed: int) -> void:
	var st := _s(k, "leaf")
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for j in 9:
		var a := TAU * j / 9.0 + rng.randf_range(-0.3, 0.3)
		var d := Vector3(cos(a), 0, sin(a))
		var side := d.cross(Vector3.UP) * s * rng.randf_range(0.14, 0.22)
		var lift := rng.randf_range(0.35, 1.0)
		var mid := at + d * s * 0.45 + Vector3.UP * s * 0.5 * lift
		var tip := at + d * s * 0.95 + Vector3.UP * s * 0.42 * lift
		var col := Color(0.17, 0.3, 0.09).lerp(Color(0.34, 0.42, 0.14), rng.randf())
		for face: float in [1.0, -1.0]:
			var out := (Vector3.UP + d * -0.4) * face
			for sg: float in [1.0, -1.0]:
				P.grp(st)
				CP._tri(st, at, mid + side * sg, mid + Vector3.DOWN * s * 0.06, col.darkened(0.15 if sg > 0.0 else 0.0), out)
				P.grp(st)
				CP._tri(st, mid + side * sg, tip, mid + Vector3.DOWN * s * 0.06, col.lightened(0.04), out)


static func _bars(k: Dictionary, x0: float, x1: float, z0: float, z1: float, y: float, gap := 0.19) -> void:
	var st := _s(k, "iron")
	var nx := maxi(2, int(round((x1 - x0) / gap)))
	var nz := maxi(2, int(round((z1 - z0) / gap)))
	for i in range(1, nx):
		var x := lerpf(x0, x1, float(i) / nx)
		_bx(st, Vector3(x, y - 0.02, (z0 + z1) * 0.5), Vector3(0.036, 0.04, z1 - z0 + 0.08), IRON)
	for i in range(1, nz):
		var z := lerpf(z0, z1, float(i) / nz)
		_bx(st, Vector3((x0 + x1) * 0.5, y - 0.032, z), Vector3(x1 - x0 + 0.08, 0.03, 0.044), IRON.lightened(0.04))


# A grating over a pit: the tile round it, the pit's walls down to the ground, its floor unless it is open.
static func _grate(k: Dictionary, size: Vector2, hole: PackedVector2Array, top: float, bar_y: float, open: bool, at := Vector2.ZERO) -> void:
	var st := _s(k, "flag")
	var thick := 0.1125
	var outer := _rect(size.x, size.y, at)
	var moved := PackedVector2Array()
	var wide := PackedVector2Array()
	var lo := Vector2.INF
	var hi := -Vector2.INF
	for p in hole:
		moved.append(p + at)
		wide.append(p * 1.06 + at)
		lo = lo.min(p + at)
		hi = hi.max(p + at)
	# (Dec 15: the pit's earth floor stood at y = 0, in the plane of the ground the tile is laid on, and z-fought it
	# through the bars: it is 6 mm up, as the broken flags' holes are; an open grate has none)
	_prism(st, outer, top - thick, top, _c(FLAG, 1.0), moved, 0.0 if open else 0.006, null if open else _s(k, "earth"), EARTH.darkened(0.35))
	var pit := _s(k, "stone")
	for i in wide.size():   # (the pit from outside: seen where the floor is raised)
		var a := wide[i]
		var b := wide[(i + 1) % wide.size()]
		var out := _v((a + b) * 0.5 - at, 0.0)
		_q(pit, _v(a, 0.0), _v(b, 0.0), _v(b, top - thick), _v(a, top - thick), _c(FLAG.darkened(0.25), ROWS), out)
	_bars(k, lo.x, hi.x, lo.y, hi.y, bar_y)
	if hole.size() == 4:   # (the long grates have always been solid to stand on: an unseen sheet at the bars' top)
		_bx(_s(k, "unseen"), Vector3((lo.x + hi.x) * 0.5, bar_y - 0.02, (lo.y + hi.y) * 0.5), Vector3(hi.x - lo.x, 0.04, hi.y - lo.y), Color.WHITE)
	# a worn kerb round the hole
	for i in moved.size():
		var a := moved[i]
		var b := moved[(i + 1) % moved.size()]
		var d := (b - a).normalized()
		var n := Vector2(d.y, -d.x)
		if n.dot((a + b) * 0.5 - at) < 0.0:
			n = -n
		_q(st, _v(a, top + 0.001), _v(b, top + 0.001), _v(b + n * 0.09, top + 0.001), _v(a + n * 0.09, top + 0.001), _c(FLAG.lightened(0.12), 1.0), Vector3.UP)


# Eight steps of 37.5 cm from z = 1.5 up to z = -1.5, x0 to x1, each cut from two or three blocks.
static func _steps(k: Dictionary, x0: float, x1: float, xf := Transform3D.IDENTITY) -> void:
	P.into(_s(k, "stone"), xf, func(st: SurfaceTool):
		var rise := 0.375
		# (Ted, Dec 6: "Stairs wall right" flickered. The bottom riser, the back and the underside lay in the planes of the
		# parapets' and walls' own ends and undersides; they stand 6 mm inside them now)
		const IN := 0.006
		for i in 8:
			var z1 := 1.5 - rise * i - (IN if i == 0 else 0.0)
			var y := rise * (i + 1) - (0.002 if i == 7 else 0.0)   # (the last tread: a wall's coping beside it ends at just that height and lies over its end. They flickered)
			var n := maxi(2, int(round((x1 - x0) / 1.1)))
			for j in n:
				var cut0 := 0.0 if j == 0 else 0.12 * sin(i * 2.3 + j * 1.7)
				var cut1 := 0.0 if j == n - 1 else 0.12 * sin(i * 2.3 + (j + 1) * 1.7)
				var a := lerpf(x0, x1, float(j) / n) + cut0
				var b := lerpf(x0, x1, float(j + 1) / n) + cut1
				var col := _c(M.STONE.darkened(0.16 * fposmod(sin(i * 12.9 + j * 78.2) * 43758.5, 1.0)), SLAB)
				var e := 0.0
				# tread, nosing (a small chamfer), riser
				_q(st, Vector3(a + e, y, z1 - rise), Vector3(b - e, y, z1 - rise), Vector3(b - e, y, z1 - 0.02), Vector3(a + e, y, z1 - 0.02), col, Vector3.UP)
				_q(st, Vector3(a + e, y, z1 - 0.02), Vector3(b - e, y, z1 - 0.02), Vector3(b - e, y - 0.02, z1), Vector3(a + e, y - 0.02, z1), col.lightened(0.1), Vector3(0, 1, 1))
				_q(st, Vector3(a + e, y - rise, z1), Vector3(b - e, y - rise, z1), Vector3(b - e, y - 0.02, z1), Vector3(a + e, y - 0.02, z1), col.darkened(0.12), Vector3.BACK)
		# the underside (Ted, Dec 2: a flight built up in the air showed the sky through it), the back, the ends
		_q(st, Vector3(x0, IN, -1.5 + IN), Vector3(x1, IN, -1.5 + IN), Vector3(x1, IN, 1.5 - IN), Vector3(x0, IN, 1.5 - IN), _c(M.STONE.darkened(0.2), ROWS), Vector3.DOWN)
		_q(st, Vector3(x0, IN, -1.5 + IN), Vector3(x1, IN, -1.5 + IN), Vector3(x1, 3, -1.5 + IN), Vector3(x0, 3, -1.5 + IN), _c(M.STONE, ROWS), Vector3.FORWARD)
		for i in 8:
			for sx: float in [-1.0, 1.0]:
				var x := x0 if sx < 0.0 else x1
				_q(st, Vector3(x, 0, 1.5 - rise * i), Vector3(x, 0, 1.5 - rise * (i + 1)), Vector3(x, rise * (i + 1), 1.5 - rise * (i + 1)), Vector3(x, rise * (i + 1), 1.5 - rise * i), _c(M.STONE, ROWS), Vector3(sx, 0, 0)))


# The sloping parapet beside a flight, its middle at x: a wall's plinth and waist, a raked top with a coping.
static func _parapet(k: Dictionary, x: float, xf := Transform3D.IDENTITY) -> void:
	P.into(_s(k, "stone"), xf, func(st: SurfaceTool):
		for i in M.FOOT.size() - 1:
			var p: Array = M.FOOT[i]
			var q: Array = M.FOOT[i + 1]
			for sg: float in [-1.0, 1.0]:
				_q(st, Vector3(x + sg * float(p[1]), p[0], -1.5), Vector3(x + sg * float(p[1]), p[0], 1.5), Vector3(x + sg * float(q[1]), q[0], 1.5), Vector3(x + sg * float(q[1]), q[0], -1.5), M.DARK, Vector3(sg, float(p[1]) - float(q[1]), 0))
				_q(st, Vector3(x - float(p[1]), p[0], sg * 1.5), Vector3(x + float(p[1]), p[0], sg * 1.5), Vector3(x + float(q[1]), q[0], sg * 1.5), Vector3(x - float(q[1]), q[0], sg * 1.5), M.DARK, Vector3(0, 0, sg))
		_q(st, Vector3(x - 0.375, 0, -1.5), Vector3(x + 0.375, 0, -1.5), Vector3(x + 0.375, 0, 1.5), Vector3(x - 0.375, 0, 1.5), _c(M.DARK.darkened(0.2), ROWS), Vector3.DOWN)
		var col := _c(M.STONE, ROWS)
		var lo := 0.825
		var hi := 3.825
		for sg: float in [-1.0, 1.0]:
			_q(st, Vector3(x + sg * 0.18, 0.38, 1.5), Vector3(x + sg * 0.18, 0.38, -1.5), Vector3(x + sg * 0.18, hi - 0.16, -1.5), Vector3(x + sg * 0.18, lo - 0.16, 1.5), col, Vector3(sg, 0, 0))
		# (its ends stop where the coping's own begin, 0.17 down: they stand in one plane, and a centimeter of both flickered)
		_q(st, Vector3(x - 0.18, 0.38, 1.5), Vector3(x + 0.18, 0.38, 1.5), Vector3(x + 0.18, lo - 0.17, 1.5), Vector3(x - 0.18, lo - 0.17, 1.5), col, Vector3.BACK)
		_q(st, Vector3(x - 0.18, 0.38, -1.5), Vector3(x + 0.18, 0.38, -1.5), Vector3(x + 0.18, hi - 0.17, -1.5), Vector3(x - 0.18, hi - 0.17, -1.5), col, Vector3.FORWARD)
		# the raked coping: four slabs end to end
		for j in 4:
			var t0 := j / 4.0
			var t1 := (j + 1) / 4.0
			var c0 := _c(M.DARK.lightened(0.05 * (j % 2)), SLAB)
			var a := Vector3(x, lerpf(lo, hi, t0), lerpf(1.5, -1.5, t0))
			var b := Vector3(x, lerpf(lo, hi, t1), lerpf(1.5, -1.5, t1))
			var w := Vector3(0.2, 0, 0)
			var down := Vector3(0, -0.17, 0)
			_q(st, a - w, a + w, b + w, b - w, c0.lightened(0.06), Vector3(0, 1, 1))
			for sg: float in [-1.0, 1.0]:
				_q(st, a + w * sg, b + w * sg, b + w * sg + down, a + w * sg + down, c0, Vector3(sg, 0, 0))
			# (its underside: it stands 2 cm out over the wall on both sides, and from below you saw through there)
			_q(st, a - w + down, a + w + down, b + w + down, b - w + down, c0, Vector3(0, -1, -1))
			if j == 0:
				_q(st, a - w, a + w, a + w + down, a - w + down, c0, Vector3.BACK)
			if j == 3:
				_q(st, b - w, b + w, b + w + down, b - w + down, c0, Vector3.FORWARD))


# A post of `sides` flat sides turned to the outline [[y, half width across the flats], ...].
static func _turned(st: SurfaceTool, prof: Array, sides: int, cols: Array, at := Vector3.ZERO, zfrom := false) -> void:
	var f := 1.0 / cos(PI / sides)
	for i in prof.size() - 1:
		var p: Array = prof[i]
		var q: Array = prof[i + 1]
		for j in sides:
			var a0 := TAU * (j - 0.5) / sides
			var a1 := TAU * (j + 0.5) / sides
			var d0 := Vector3(sin(a0), 0, cos(a0)) * f
			var d1 := Vector3(sin(a1), 0, cos(a1)) * f
			var out := Vector3(sin(TAU * j / sides), 0, cos(TAU * j / sides)) * (float(q[0]) - float(p[0])) + Vector3.UP * (float(p[1]) - float(q[1]))
			_q(st, at + d0 * float(p[1]) + Vector3.UP * float(p[0]), at + d1 * float(p[1]) + Vector3.UP * float(p[0]), at + d1 * float(q[1]) + Vector3.UP * float(q[0]), at + d0 * float(q[1]) + Vector3.UP * float(q[0]), cols[i], out)
	var top: Array = prof[prof.size() - 1]
	if float(top[1]) > 0.01:
		for j in sides:
			P.grp(st)
			CP._tri(st, at + Vector3.UP * float(top[0]), at + Vector3(sin(TAU * (j - 0.5) / sides), 0, cos(TAU * (j - 0.5) / sides)) * f * float(top[1]) + Vector3.UP * float(top[0]),
					at + Vector3(sin(TAU * (j + 0.5) / sides), 0, cos(TAU * (j + 0.5) / sides)) * f * float(top[1]) + Vector3.UP * float(top[0]), cols[cols.size() - 1], Vector3.UP)


static func _pillar(st: SurfaceTool) -> void:
	var d := _c(M.DARK, SLAB)
	var s := _c(M.STONE, SLAB)
	var prof := [[0.0, 0.5625], [0.19, 0.5625], [0.25, 0.52], [0.36, 0.385], [0.4, 0.4], [0.45, 0.385], [0.46, 0.35]]
	var cols := [d, d.lightened(0.05), d, s.lightened(0.1), s.lightened(0.1), s]
	for j in 5:   # five drums, a tight joint between each
		var y0 := 0.46 + j * 0.374
		prof.append([y0 + 0.006, 0.36])
		cols.append(s.darkened(0.35))
		prof.append([y0 + 0.368, 0.355])
		cols.append(s.darkened(0.12 * fposmod(j * 0.618, 1.0)))
		prof.append([y0 + 0.374, 0.35])
		cols.append(s.darkened(0.35))
	prof.append_array([[2.34, 0.385], [2.39, 0.4], [2.43, 0.385], [2.56, 0.52], [2.62, 0.5625], [2.95, 0.5625], [3.0, 0.53]])
	cols.append_array([s.lightened(0.1), s.lightened(0.1), d, d, d.lightened(0.05), d, d.lightened(0.05)])
	_turned(st, prof, 8, cols)


static func _column(st: SurfaceTool, half := 0.2625, at := Vector3.ZERO) -> void:
	var s := _c(M.STONE, SLAB)
	var l := s.lightened(0.12)
	_turned(st, [[0.0, half], [0.2, half], [0.25, half * 0.94], [0.36, half * 0.68], [0.38, half * 0.66], [0.6, half * 0.66], [0.62, half * 0.7], [0.72, half * 0.95], [0.77, half], [0.915, half], [0.93, half * 0.96], [1.05, 0.0]], 4,
			[s, l, s, l, s.darkened(0.05), l, s, l, s, l, l], at)


# A balustrade along x from x0 to x1: a plinth, a moulded rail, turned balusters.
static func _barrier(st: SurfaceTool, x0: float, x1: float, balusters: Array, xf := Transform3D.IDENTITY) -> void:
	P.into(st, xf, func(t: SurfaceTool):
		var s := _c(M.STONE, SLAB)
		# [y0, y1, half depth below, half depth above]
		for e: Array in [[0.0, 0.19, 0.1875, 0.1875, s.darkened(0.08)], [0.19, 0.24, 0.1875, 0.14, s], [0.56, 0.62, 0.13, 0.1875, s], [0.62, 0.785, 0.1875, 0.1875, s.lightened(0.05)], [0.785, 0.825, 0.1875, 0.15, s.lightened(0.12)]]:
			for sg: float in [-1.0, 1.0]:
				_q(t, Vector3(x0, e[0], sg * float(e[2])), Vector3(x1, e[0], sg * float(e[2])), Vector3(x1, e[1], sg * float(e[3])), Vector3(x0, e[1], sg * float(e[3])), e[4], Vector3(0, float(e[2]) - float(e[3]), sg * (float(e[1]) - float(e[0]))))
				var x := x0 if sg < 0.0 else x1
				_q(t, Vector3(x, e[0], -float(e[2])), Vector3(x, e[0], float(e[2])), Vector3(x, e[1], float(e[3])), Vector3(x, e[1], -float(e[3])), e[4], Vector3(sg, 0, 0))
		for e: Array in [[0.24, 0.14, Vector3.UP], [0.56, 0.13, Vector3.DOWN], [0.825, 0.15, Vector3.UP]]:
			_q(t, Vector3(x0, e[0], -float(e[1])), Vector3(x1, e[0], -float(e[1])), Vector3(x1, e[0], float(e[1])), Vector3(x0, e[0], float(e[1])), s.lightened(0.1), e[2])
		for x: float in balusters:
			_turned(t, [[0.24, 0.07], [0.275, 0.07], [0.285, 0.05], [0.35, 0.085], [0.42, 0.07], [0.5, 0.042], [0.515, 0.07], [0.56, 0.07]], 8,
					[s.lightened(0.1), s, s.lightened(0.08), s.lightened(0.08), s, s.lightened(0.1), s.lightened(0.1)], Vector3(x, 0, 0)))


# A foundation block, 1.5 square and 1.5 tall: a plinth and a lip standing 7.5 cm proud along `sides` ("f" +z, "b",
# "l" -x, "r"), plain where another block will stand against it.
static func _foundation(k: Dictionary, sides: String) -> void:
	var st := _s(k, "stone")
	var x0 := -0.825 if "l" in sides else -0.75
	var x1 := 0.825 if "r" in sides else 0.75
	var z0 := -0.825 if "b" in sides else -0.75
	var z1 := 0.825 if "f" in sides else 0.75
	var body := _c(M.STONE.darkened(0.14), ROWS)
	var dark := _c(M.DARK, SLAB)
	for e: Array in [[0.0, 0.16, 1.0, 1.0, dark], [0.16, 0.24, 1.0, 0.0, dark.lightened(0.06)], [0.24, 1.27, 0.0, 0.0, body], [1.27, 1.33, 0.0, 1.0, dark], [1.33, 1.5, 1.0, 1.0, dark.lightened(0.04)]]:
		var a := _ring(x0, x1, z0, z1, e[2])
		var b := _ring(x0, x1, z0, z1, e[3])
		for i in 4:
			var j := (i + 1) % 4
			var out := [Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT][i] as Vector3
			_q(st, _v(a[i], e[0]), _v(a[j], e[0]), _v(b[j], e[1]), _v(b[i], e[1]), e[4], out + Vector3.UP * (float(e[2]) - float(e[3])) * 0.8)
	var t := _ring(x0, x1, z0, z1, 1.0)
	_q(_s(k, "flag"), _v(t[0], 1.5), _v(t[1], 1.5), _v(t[2], 1.5), _v(t[3], 1.5), _c(FLAG.darkened(0.12), 1.0), Vector3.UP)


static func _ring(x0: float, x1: float, z0: float, z1: float, proud: float) -> Array:
	var a := lerpf(-0.75, x0, proud)
	var b := lerpf(0.75, x1, proud)
	var c := lerpf(-0.75, z0, proud)
	var d := lerpf(0.75, z1, proud)
	return [Vector2(a, c), Vector2(b, c), Vector2(b, d), Vector2(a, d)]



static func _wood_stairs(k: Dictionary) -> void:
	var st := _s(k, "wood")
	var w := 2.475
	for i in 8:
		var z1 := 2.25 - 0.5625 * i
		var y := 0.375 * (i + 1) + (0.0375 if i == 7 else 0.0)
		var ry := maxf(y - 0.22, 0.2)   # (the bottom riser stands on the ground)
		for j in 2:   # two boards to a tread
			_bx(st, Vector3(0, y - 0.035, z1 - 0.5625 * (j + 0.5) * 0.5), Vector3(w - 0.02 * ((i + j) % 2) if i > 0 else w, 0.07 - 0.004 * j, 0.2812), OAK.darkened(0.1 * ((i * 3 + j * 2) % 3)))
		_bx(st, Vector3(0, ry, z1 - 0.05), Vector3(w - 0.3, 0.4, 0.03), OAK_D.darkened(0.15))
	for sx: float in [-1.0, 1.0]:
		var x := sx * (w * 0.5 - 0.16)
		var a := Vector3(x, 0.17, 2.1)
		var b := Vector3(x, 2.82, -1.98)
		var d := (b - a).normalized()
		_bx(st, (a + b) * 0.5, Vector3(0.12, 0.26, a.distance_to(b)), OAK_D.lightened(0.06), Basis(Vector3.RIGHT, d.cross(Vector3.RIGHT) * -1.0, -d))
		for e: Array in [[-2.02, 2.9], [-0.7, 1.9], [0.75, 0.95]]:
			_bx(st, Vector3(x, float(e[1]) * 0.5, e[0]), Vector3(0.15, e[1], 0.15), OAK_D)
		var p := Vector3(x, 0.75, -1.95)
		var q := Vector3(x, 1.75, -0.75)
		var e2 := (q - p).normalized()
		_bx(st, (p + q) * 0.5, Vector3(0.08, 0.12, p.distance_to(q)), OAK_D.darkened(0.1), Basis(Vector3.RIGHT, e2.cross(Vector3.RIGHT) * -1.0, -e2))
	_bx(st, Vector3(0, 2.74, -2.1), Vector3(w - 0.1, 0.2, 0.14), OAK_D)
	_bx(st, Vector3(0, 0.4, -2.02), Vector3(w - 0.32, 0.12, 0.08), OAK_D.darkened(0.1))


static func _build(k: Dictionary, id: String) -> void:
	var st := _s(k, "stone")
	var flag := _s(k, "flag")
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	var half := PackedVector2Array([Vector2(-0.75, -0.75), Vector2(0.75, -0.75), Vector2(0.75, 0.75)])   # (a corner tile: x >= z)
	var fc := _c(FLAG, 1.0)
	match id:
		"floor_tile_large", "floor_tile_large_rocks", "floor_tile_big_spikes":
			_bx(flag, Vector3(0, TOP * 0.5, 0), Vector3(3, TOP, 3), fc)
			if id.ends_with("rocks"):
				for i in 22:
					var a := i * 2.4
					var d := 0.12 + 0.62 * sqrt(i / 22.0)
					var r := lerpf(0.23, 0.08, i / 22.0)
					_rock(st, Vector3(cos(a) * d - 0.05, TOP + r * 0.35, sin(a) * d + 0.1), Vector3(r * 1.25, r * 0.8, r), ROCK, rng)
			elif id.ends_with("spikes"):
				var steel := _s(k, "steel")
				for i in 9:
					var c := Vector3((i % 3 - 1) * 0.78, TOP, (i / 3 - 1) * 0.78)
					_bx(st, c + Vector3(0, 0.006, 0), Vector3(0.3, 0.012, 0.3), _c(Color(0.06, 0.06, 0.065), CUT))
					var h := 1.4625 - 0.09 * ((i * 5) % 3)
					P.lathe(steel, [[0.075, 0.0, Color(0.34, 0.35, 0.37)], [0.075, 0.1], [0.062, 0.12], [0.06, h * 0.6, Color(0.55, 0.56, 0.58)], [0.045, h * 0.72], [0.0, h]], c, 8)
					P.lathe(_s(k, "iron"), [[0.085, 0.08, IRON], [0.092, 0.1], [0.085, 0.13]], c, 8)
		"floor_tile_small", "floor_tile_small_decorated":
			_bx(flag, Vector3(0, TOP * 0.5, 0), Vector3(1.5, TOP, 1.5), fc)
			if id.ends_with("decorated"):
				var tallow := _s(k, "tallow")
				var wax := Color(0.94, 0.9, 0.78)
				for c: Array in [[0.14, 0.12, 0.1, 0.34], [-0.1, 0.14, 0.085, 0.27], [0.1, -0.12, 0.08, 0.42], [0.31, 0.0, 0.06, 0.16]]:
					var at := Vector3(c[0], TOP, c[1])
					var r: float = c[2]
					var h: float = c[3]
					P.lathe(tallow, [[r * 1.5, 0.0, wax.darkened(0.1)], [r * 1.15, 0.015], [r, 0.04, wax], [r * 0.96, h - 0.02], [r * 0.84, h, wax.lightened(0.05)], [r * 0.5, h - 0.012], [0.0, h - 0.016]], at, 12)
					P.tube(_s(k, "iron"), [at + Vector3(0, h - 0.02, 0), at + Vector3(0.004, h + 0.035, 0)], 0.008, Color(0.06, 0.06, 0.06), 5)
				for i in 6:
					var r := rng.randf_range(0.04, 0.09)
					_rock(st, Vector3(-0.45 + 0.17 * (i % 3), TOP + r * 0.3, -0.45 + 0.1 * i if i < 3 else 0.25 + 0.06 * i) + (Vector3(0.75, 0, 0) if i > 3 else Vector3.ZERO), Vector3(r * 1.2, r * 0.7, r), ROCK, rng)
		"floor_tile_small_corner":
			_prism(flag, half, 0.0, TOP, fc)
		"floor_tile_small_broken_A", "floor_tile_small_broken_B", "floor_tile_small_weeds_A", "floor_tile_small_weeds_B":
			var hole := PackedVector2Array()
			for i in 11:
				var a := TAU * i / 11.0
				var r := 0.42 * (1.0 + 0.16 * sin(a * 3.0 + (0.5 if id.ends_with("A") else 2.2)) + 0.09 * sin(a * 5.0))
				hole.append(Vector2(cos(a), sin(a)) * r)
			_prism(flag, _rect(1.5, 1.5), 0.0, TOP, fc, hole, 0.006, _s(k, "earth"), EARTH)
			_shards(flag, hole, id.ends_with("A"), rng)
			if "weeds" in id:
				_weed(k, Vector3(-0.28, 0.006, -0.3), 0.2, 3)
				_weed(k, Vector3(0.22, 0.006, 0.33), 0.16, 4)
				if id.ends_with("A"):
					_weed(k, Vector3(0.36, 0.006, -0.24), 0.12, 5)
				else:
					_weed(k, Vector3(0.5, 0.1, 0.02), 0.15, 6)
		"floor_tile_big_grate", "floor_tile_big_grate_open":
			var hole := PackedVector2Array([Vector2(-0.72, -1.2), Vector2(0.72, -1.2), Vector2(1.2, -0.72), Vector2(1.2, 0.72), Vector2(0.72, 1.2), Vector2(-0.72, 1.2), Vector2(-1.2, 0.72), Vector2(-1.2, -0.72)])
			_grate(k, Vector2(3, 3), hole, 0.7875, 0.68, id.ends_with("open"))
		"floor_tile_grate", "floor_tile_grate_open":
			_grate(k, Vector2(3, 1.5), _rect(2.5, 1.1), 0.7725, 0.67, id.ends_with("open"))
		"floor_tile_extralarge_grates", "floor_tile_extralarge_grates_open":
			var open := id.ends_with("open")
			for s: float in [-1.0, 1.0]:
				_grate(k, Vector2(3, 1.5), _rect(2.5, 1.1), 0.7725, 0.67, open, Vector2(0, s * 2.25))
				_grate(k, Vector2(1.5, 3), _rect(1.1, 2.5), 0.7725, 0.67, open, Vector2(s * 2.25, 0))
				for t: float in [-1.0, 1.0]:
					_bx(flag, Vector3(s * 2.25, 0.71625, t * 2.25), Vector3(1.5, 0.1125, 1.5), fc)
			_bx(flag, Vector3(0, 0.71625, 0), Vector3(3, 0.1125, 3), fc)
			# the middle: a raised boss of stone in eight sides, a ring of darker slabs round it
			var l := _c(FLAG.lightened(0.1), SLAB)
			_turned(st, [[0.772, 0.98], [0.79, 0.96], [0.79, 0.8], [0.772, 0.79], [0.772, 0.78], [0.83, 0.77], [0.8475, 0.74]], 8, [l, l, l.darkened(0.3), l.darkened(0.3), l, l.lightened(0.05)])
		"floor_dirt_large", "floor_dirt_large_rocky":
			_bx(_s(k, "earth"), Vector3(0, DIRT * 0.5, 0), Vector3(3, DIRT, 3), EARTH)
			for i in (9 if id.ends_with("large") else 20):
				var big := id.ends_with("rocky") and i < 5
				var r := rng.randf_range(0.1, 0.15) if big else rng.randf_range(0.03, 0.065)
				_rock(st, Vector3(rng.randf_range(-1.3, 1.3), DIRT + r * 0.1, rng.randf_range(-1.3, 1.3)), Vector3(r * 1.3, r * (0.8 if big else 0.6), r), ROCK, rng)
		"floor_dirt_small_A", "floor_dirt_small_B", "floor_dirt_small_C", "floor_dirt_small_D", "floor_dirt_small_weeds":
			_bx(_s(k, "earth"), Vector3(0, DIRT * 0.5, 0), Vector3(1.5, DIRT, 1.5), EARTH)
			for i in (1 if id.ends_with("D") else 4):
				var r := rng.randf_range(0.03, 0.06) if not id.ends_with("D") else 0.02
				_rock(st, Vector3(rng.randf_range(-0.6, 0.6), DIRT + r * 0.1, rng.randf_range(-0.6, 0.6)), Vector3(r * 1.3, r * 0.6, r), ROCK, rng)
			if id.ends_with("weeds"):
				_weed(k, Vector3(-0.15, DIRT, -0.2), 0.18, 8)
				_weed(k, Vector3(0.18, DIRT, 0.24), 0.14, 9)
		"floor_dirt_small_corner":
			_prism(flag, half, 0.0, TOP, fc)
			_prism(_s(k, "earth"), PackedVector2Array([Vector2(-0.75, -0.75), Vector2(0.75, 0.75), Vector2(-0.75, 0.75)]), 0.0, DIRT, EARTH)
		"floor_wood_large", "floor_wood_large_dark":
			_bx(_s(k, "planks"), Vector3(0, TOP * 0.5, 0), Vector3(3, TOP, 3), OAK_D if id.ends_with("dark") else OAK)
		"floor_wood_small", "floor_wood_small_dark":
			_bx(_s(k, "planks"), Vector3(0, TOP * 0.5, 0), Vector3(1.5, TOP, 1.5), OAK_D if id.ends_with("dark") else OAK)
		"floor_foundation_allsides": _foundation(k, "fblr")
		"floor_foundation_corner": _foundation(k, "fl")
		"floor_foundation_front": _foundation(k, "f")
		"floor_foundation_front_and_back": _foundation(k, "fb")
		"floor_foundation_front_and_sides": _foundation(k, "flr")
		"floor_foundation_diagonal_corner":
			var dark := _c(M.DARK, SLAB)
			for e: Array in [[0.0, 0.16, 1.0, 1.0, dark], [0.16, 0.24, 1.0, 0.0, dark.lightened(0.06)], [0.24, 1.27, 0.0, 0.0, _c(M.STONE.darkened(0.14), ROWS)], [1.27, 1.33, 0.0, 1.0, dark], [1.33, 1.5, 1.0, 1.0, dark.lightened(0.04)]]:
				var a := 0.075 * float(e[2])
				var b := 0.075 * float(e[3])
				# the slanting face, from (-x, -z) to (+x, +z), and the two plain ones behind it
				_q(st, Vector3(-0.75 - a, e[0], -0.75), Vector3(0.75, e[0], 0.75 + a), Vector3(0.75, e[1], 0.75 + b), Vector3(-0.75 - b, e[1], -0.75), e[4], Vector3(-1, (a - b) * 10.0, 1))
				_q(st, Vector3(-0.75 - a, e[0], -0.75), Vector3(0.75, e[0], -0.75), Vector3(0.75, e[1], -0.75), Vector3(-0.75 - b, e[1], -0.75), e[4], Vector3.FORWARD)
				_q(st, Vector3(0.75, e[0], -0.75), Vector3(0.75, e[0], 0.75 + a), Vector3(0.75, e[1], 0.75 + b), Vector3(0.75, e[1], -0.75), e[4], Vector3.RIGHT)
			P.grp(flag)
			CP._tri(flag, Vector3(-0.825, 1.5, -0.75), Vector3(0.75, 1.5, -0.75), Vector3(0.75, 1.5, 0.825), _c(FLAG.darkened(0.12), 1.0), Vector3.UP)
		"stairs", "stairs_narrow", "stairs_wide":
			var x: float = {"stairs": 1.5, "stairs_narrow": 1.125, "stairs_wide": 2.25}[id]
			_steps(k, -x + 0.18, x - 0.18)
			_parapet(k, -x)
			_parapet(k, x)
		"stairs_walled":
			_steps(k, -1.32, 1.32)
			for sx: float in [-1.0, 1.0]:
				P.into(st, Transform3D(Basis(), Vector3(sx * 1.5, 0, 0)), func(t: SurfaceTool): M._run(t, Vector3.BACK, -1.5, 1.5))
		"stairs_wall_left", "stairs_wall_right":
			var sg := 1.0 if id.ends_with("left") else -1.0
			var turn := Transform3D(Basis(Vector3.UP, sg * PI * 0.5), Vector3.ZERO)   # (the flight climbs toward -x, or +x)
			_steps(k, -1.32, 1.32, turn)
			_parapet(k, -1.5 if sg > 0.0 else 1.5, turn)
			P.into(st, Transform3D(Basis(), Vector3(0, 0, -1.5)), func(t: SurfaceTool): M._run(t, Vector3.RIGHT, -1.5, 1.5))
		"stairs_wood", "stairs_wood_decorated":
			_wood_stairs(k)
			if id.ends_with("decorated"):
				var rd = RM.dungeon()
				rd.g_barrel(k, Transform3D(Basis(), Vector3(-0.35, 0, -1.35)), 0.4, 1.0)
				rd.g_box(k, Transform3D(Basis(Vector3.UP, 0.3), Vector3(0.5, 0, -1.2)), 0.7)
				rd.g_box(k, Transform3D(Basis(Vector3.UP, -0.2), Vector3(0.15, 0, -0.35)), 0.45)
		"pillar": _pillar(st)
		"pillar_decorated":
			_pillar(st)
			load("res://scripts/finish_banners.gd").pillar(k)
		"column": _column(st)
		"barrier": _barrier(st, -1.5, 1.5, [-1.25, -0.75, -0.25, 0.25, 0.75, 1.25])
		"barrier_half": _barrier(st, 0.0, 1.5, [0.25, 0.75, 1.25])
		"barrier_column":
			_barrier(st, -1.5, 1.5, [-1.25, -0.75, 0.75, 1.25])
			_column(st)
		"barrier_colum_half":
			_barrier(st, 0.0, 1.5, [0.75, 1.25])
			_column(st)
		"barrier_corner":
			_barrier(st, -1.5, 0.0, [-1.25, -0.75])
			_barrier(st, -1.5, 0.0, [-1.25, -0.75], Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO))
			_column(st, 0.2962)
		# (Dec 6: grown piece by piece out of the walls' own stones, nothing through anything: refined_rubble.gd)
		"rubble_half":
			Rubble.build(k, "blocks", Vector3(3.0, 2.625, 2.25), [[0.0, 2.66], [1.2, 2.62], [2.1, 2.0], [3.0, 0.35]], 41, true)
		"rubble_large":
			Rubble.build(k, "blocks", Vector3(6.097, 2.622, 2.387), [[-3.05, 0.3], [-2.1, 2.3], [-0.9, 2.64], [0.6, 2.64], [1.7, 2.1], [2.5, 1.3], [3.05, 0.35]], 77)
		"rubble_wood":
			Rubble.build(k, "wood", Vector3(3.2, 1.3, 2.4), [[-1.6, 0.15], [-0.7, 1.0], [0.3, 1.15], [1.0, 0.8], [1.6, 0.15]], 23)
		"rubble_stone":
			Rubble.build(k, "rocks", Vector3(3.0, 1.6, 2.6), [[-1.5, 0.2], [-0.6, 1.4], [0.3, 1.5], [1.5, 0.25]], 57)
		"rubble_plaster":
			Rubble.build(k, "plaster", Vector3(2.6, 1.0, 2.2), [[-1.3, 0.12], [-0.4, 0.85], [0.5, 0.9], [1.3, 0.12]], 91)
