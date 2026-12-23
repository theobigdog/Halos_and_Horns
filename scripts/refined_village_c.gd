# The village's land, walls, fences, water plants, flags, a stone pile and the old ladder, rebuilt (Ted, Dec 6: the last
# of the bought-in medieval art looked "too cartoony" next to the newer work). Same catalog sizes and footprints, the
# same heights to stand on, so every map that placed the old ones plays as it did.
#
#   Hills and mountains   the old pieces are stacks of six-sided columns, boulders and pines. They're read from the
#                          old model itself (_survey: its columns' outlines and tops, its boulders' shapes, where its
#                          trees stand) and grown again as rock: rounded outlines kept inside the old ones, bedded
#                          strata that jut and recede, joints, a turf lip over a band of soil, scree at the foot,
#                          grass tufts on top, and the game's own conifers (refined_trees.gd) where the pines were.
#                          The tops are the old tops, to the centimetre: you land where you landed before.
#   Rocks                  each old boulder is the hull a new one is cut inside: a fine sphere pulled in to it,
#                          broken along a few fracture planes, weathered.
#   Walls                  the town wall's profile (walk at 5.4, parapet 6.0, merlons 6.6) swept along a straight
#                          or the corner pieces' arcs (measured off the old pieces: their ends meet a straight wall's
#                          end exactly); the gates' walk humps over the arch as the old one did.
#   Fences                 a dry-stone wall with a cope on edge; a palisade of sharpened stakes on two rails; their gates.
#   The rest               lily pads and water plants (flora.gd's kit), banners that swing in a vertex shader, a pile
#                          of quarried blocks, and the old ladder redone in ladders.gd's way (its marker as before).
# A model's box is held to its catalog box by a "Bounds" mesh (two zero-size triangles at its corners), so
# refined_models._stand never moves it off the old one's place.
extends RefCounted

const CP = preload("res://scripts/classic_props.gd")
const RM = preload("res://scripts/refined_models.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const G = preload("res://scripts/stone_glsl.gd")
const MossGL = preload("res://scripts/moss_glsl.gd")   # (Dec 14: fuzzy moss)

const BUILDERS := {
	"medieval/hill_single_A": "_land", "medieval/hill_single_B": "_land", "medieval/hill_single_C": "_land",
	"medieval/hills_A": "_land", "medieval/hills_B": "_land", "medieval/hills_C": "_land",
	"medieval/hills_A_trees": "_land", "medieval/hills_B_trees": "_land", "medieval/hills_C_trees": "_land",
	"medieval/mountain_A": "_land", "medieval/mountain_A_grass": "_land", "medieval/mountain_A_grass_trees": "_land",
	"medieval/mountain_B": "_land", "medieval/mountain_B_grass": "_land", "medieval/mountain_B_grass_trees": "_land",
	"medieval/mountain_C": "_land", "medieval/mountain_C_grass": "_land", "medieval/mountain_C_grass_trees": "_land",
	"medieval/rock_single_A": "_land", "medieval/rock_single_B": "_land", "medieval/rock_single_C": "_land",
	"medieval/rock_single_D": "_land", "medieval/rock_single_E": "_land",
	"medieval/wall_straight": "_wall", "medieval/wall_straight_gate": "_wall", "medieval/wall_corner_A_gate": "_wall",
	"medieval/wall_corner_A_inside": "_wall", "medieval/wall_corner_A_outside": "_wall",
	"medieval/wall_corner_B_inside": "_wall", "medieval/wall_corner_B_outside": "_wall",
	"medieval/fence_stone_straight": "_fence_stone", "medieval/fence_stone_straight_gate": "_fence_stone",
	"medieval/fence_wood_straight": "_fence_wood", "medieval/fence_wood_straight_gate": "_fence_wood",
	"medieval/waterlily_A": "_lily", "medieval/waterlily_B": "_lily",
	"medieval/waterplant_A": "_waterplant", "medieval/waterplant_B": "_waterplant", "medieval/waterplant_C": "_waterplant",
	"medieval/flag_blue": "_flag", "medieval/flag_green": "_flag", "medieval/flag_red": "_flag", "medieval/flag_yellow": "_flag",
	"medieval/resource_stone": "_stone_pile", "medieval/ladder": "_ladder",
}

static var _cache := {}


static func _models() -> GDScript:
	return load("res://scripts/models.gd")


# ---------------------------------------------------------------- shared

# Two triangles of no size at the catalog box's corners: refined_models._stand centres a model on the box of its
# meshes, and this keeps that box the old one's whatever the new shapes reach.
# Where a new shape reaches past the old box (a corner's plinth, run on square to its end), the box is grown the
# same way on the other side, so its middle stays put.
static func _bounds(root: Node3D, id: String) -> void:
	var s: Vector3 = _models().size(id)
	var ext := Vector2(s.x * 0.5, s.z * 0.5)
	for c in root.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh != null:
			var b: AABB = (c as MeshInstance3D).transform * (c as MeshInstance3D).mesh.get_aabb()
			ext = ext.max(Vector2(maxf(-b.position.x, b.end.x), maxf(-b.position.z, b.end.z)))
	var key := "bounds_%s_%s" % [s, ext]
	if not _cache.has(key):
		var lo := Vector3(-ext.x, 0.0, -ext.y)
		var hi := Vector3(ext.x, s.y, ext.y)
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = PackedVector3Array([lo, lo, lo, hi, hi, hi])
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		_cache[key] = m
	var mi := MeshInstance3D.new()
	mi.name = "Bounds"
	mi.mesh = _cache[key]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_collide", true)
	root.add_child(mi)


static func _s(k: Dictionary, m: String) -> SurfaceTool:
	if not k.has(m):
		k[m] = P.begin()
	return k[m]


# Every bucket of k made into a mesh once (cached under `key`) and put on root with its material.
static func _place(root: Node3D, key: String, make: Callable) -> void:
	var made: Array = RM._cached("vc_" + key, func() -> Array:
		var k := {}
		make.call(k)
		var out := []
		for m: String in k:
			if k[m] is SurfaceTool:
				var mesh: ArrayMesh = (k[m] as SurfaceTool).commit() if m.ends_with("!raw") else CP._end(k[m], not m.ends_with("!flat"))
				if mesh.get_surface_count() > 0:
					out.append([m, mesh])
		return out)
	for e: Array in made:
		var nm := str(e[0]).trim_suffix("!flat").trim_suffix("!raw")
		var mi := RM._put(root, e[1], _mat(nm))
		mi.name = "m_" + nm.replace(":", "_")


static var _mats := {}


static func _mat(m: String) -> Material:
	if _mats.has(m):
		return _mats[m]
	var out: Material
	match m:
		"land":
			var sh := Shader.new()
			sh.code = LAND_SHADER
			var sm := ShaderMaterial.new()
			sm.shader = sh
			out = sm
		"stone":
			out = load("res://scripts/refined_masonry.gd")._mat("stone")
		"wall":
			var sh := Shader.new()
			sh.code = WALL_SHADER
			var sm := ShaderMaterial.new()
			sm.shader = sh
			out = sm
		"lumber":
			out = RM.lumber_mat()
		"timber":
			out = load("res://scripts/refined_timber.gd").material()
		"pole":
			out = CP._vmat("wood", 0.75)
		"ladder":
			out = load("res://scripts/refined_masonry.gd")._mat("wood")
		"iron":
			out = RM._paint(Color.WHITE, 0.5, 0.55)
		"bark":
			out = CP._vmat("wood", 0.95)
		"boughs":
			out = CP._vmat("plant", 0.85, -1.0, true)
		_:
			out = CP._vmat("plaster", 0.85)
	_mats[m] = out
	return out


# ---------------------------------------------------------------- the land's material


# One shader for grass, soil, rock and scree; the vertex colour's ALPHA says which (1 grass, 0.7 soil, 0.4 rock,
# 0.15 scree) and its colour the tone. Everything is measured in the model's own metres, so every copy is alike.
const LAND_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
varying vec3 lp;
varying vec3 ln;
""" + G.LIB + MossGL.LIB + """
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) { return vn(p) * 0.5 + vn(mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 2.07 + 5.3) * 0.3 + vn(p * 4.3 + 1.7) * 0.2; }
// stones on a jittered grid: x = how far into a stone (0 edge .. 1 middle), y = which stone
vec2 cells(vec2 p, float fill) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float best = 0.0;
	float id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = i + vec2(float(x), float(y));
			vec2 at = vec2(h21(c + 3.1), h21(c + 8.7)) * 0.8 + 0.1 + vec2(float(x), float(y));
			float r = mix(0.3, 0.62, h21(c + 5.3)) * fill;
			float k = 1.0 - length((f - at) * vec2(1.0, 1.0 + 0.5 * h21(c + 1.9))) / r;
			if (k > best) { best = k; id = h21(c + 11.0); }
		}
	}
	return vec2(best, id);
}
// the same noise seen from the side a face looks to
float tri(vec3 p, vec3 w) { return vn(p.zy) * w.x + vn(p.xz) * w.y + vn(p.xy) * w.z; }
void vertex() {
	lp = VERTEX;
	ln = NORMAL;
}
void fragment() {
	vec3 base = COLOR.rgb;
	float a = COLOR.a;
	vec3 an = abs(ln);
	vec3 w = pow(an, vec3(4.0));
	w /= (w.x + w.y + w.z);
	vec2 side = an.x > an.z ? lp.zy : lp.xy;
	vec2 q = an.y > 0.7 ? lp.xz : side;
	float px = max(fwidth(q.x), fwidth(q.y));
	float fine_k = 1.0 - smoothstep(0.004, 0.014, px);
	float big = fbm(q * 0.35 + 3.0);
	float mid = fbm(q * 1.7);
	float fine = mix(0.5, vn(q * 23.0), fine_k);
	// which surface: a little noise on the line between them, so turf meets soil raggedly
	float edge = (fbm(q * 5.0) - 0.5) * 0.12;
	float wg = smoothstep(0.84, 0.9, a + edge);
	float ws = smoothstep(0.55, 0.62, a + edge) * (1.0 - wg);
	float wr = smoothstep(0.26, 0.32, a + edge) * (1.0 - wg - ws);
	float wc = 1.0 - wg - ws - wr;
	float height = 0.0;
	vec3 col = vec3(0.0);
	float rough = 0.92;
	// ---- grass: a lawn seen from walking height: patchy, blades, clover, a few flowers
	if (wg > 0.001) {
		vec3 g = base * (0.78 + 0.4 * big) * (0.86 + 0.24 * mid);
		g = mix(g, g * vec3(1.25, 1.12, 0.62), smoothstep(0.58, 0.8, fbm(q * 0.9 + 17.0)) * 0.55);   // dry, yellower patches
		g = mix(g, g * vec3(0.72, 0.9, 0.7), smoothstep(0.55, 0.75, fbm(q * 1.3 + 41.0)) * 0.5);     // lusher, darker
		float blades = mix(0.5, vn(vec2(q.x * 60.0, q.y * 14.0)) * 0.5 + vn(vec2(q.x * 14.0, q.y * 60.0)) * 0.5, fine_k);
		g *= 0.82 + 0.36 * blades;
		float clov = cells(q * 7.0, 0.7).x * fine_k;
		g = mix(g, g * vec3(0.85, 1.12, 0.9), smoothstep(0.0, 0.3, clov) * step(0.55, fbm(q * 0.7 + 8.0)) * 0.6);
		vec2 fl = cells(q * 3.1 + 7.0, 0.16);
		float flower = smoothstep(0.1, 0.4, fl.x) * step(0.72, fbm(q * 0.5 + 23.0)) * fine_k;
		g = mix(g, fl.y > 0.5 ? vec3(0.95, 0.93, 0.82) : vec3(0.95, 0.8, 0.25), flower * 0.85);
		height += blades * 0.004 + clov * 0.002;
		col += g * wg;
	}
	// ---- soil: dark loam, grit, a few pebbles and roots
	if (ws > 0.001) {
		vec3 s = base * (0.75 + 0.45 * mid) * (0.9 + 0.2 * fine);
		vec2 pb = cells(q * vec2(13.0, 16.0), 0.42);
		float peb = smoothstep(0.0, 0.3, pb.x) * fine_k * step(0.45, h21(vec2(pb.y * 91.0, 2.0))) * smoothstep(0.35, 0.6, fbm(q * 1.4 + 6.0));
		s = mix(s, mix(s, vec3(0.48, 0.45, 0.4) * (0.7 + 0.5 * pb.y), 0.6), peb);
		float root = smoothstep(0.035, 0.0, abs(vn(vec2(q.x * 3.0, q.y * 9.0)) - 0.5)) * fine_k;
		s = mix(s, s * 0.55, root * 0.6);
		height += peb * 0.01 - root * 0.003;
		col += s * ws;
	}
	// ---- rock: fine laminae in the beds, joints, lichen and moss
	if (wr > 0.001) {
		float by = lp.y + (fbm(lp.xz * 0.5) - 0.5) * 0.3;
		float bed = floor(by / 0.42);
		vec3 r = base * (0.86 + 0.26 * h21(vec2(bed, 3.0)));
		float lam = vn(vec2(by * 18.0, (lp.x + lp.z) * 0.6));
		r *= 0.9 + 0.18 * mix(0.5, lam, fine_k);
		r *= 0.82 + 0.3 * tri(lp * 1.3, w) * 0.6 + 0.3 * tri(lp * 4.7, w) * 0.4;
		float tx = mix(0.5, tri(lp * 2.9 + 3.0, w) * 0.55 + tri(lp * 8.3 + 1.0, w) * 0.45, fine_k);   // (Dec 14, Ted: the castle stone picture "is awful... completely removed from modeling": a fine grain of its own, no blotches)
		r *= 0.86 + 0.28 * tx;
		float part = smoothstep(0.03, 0.0, abs(fract(by / 0.42) - 0.04)) * 0.5;   // the parting under each bed
		r *= 1.0 - part * 0.45;
		float crk = 0.0;
		if (px < 0.03) {
			crk = st_crack(side * vec2(1.0, 0.45) + bed * 3.7, 1.1, 0.22, 0.009 + px * 0.4) * (1.0 - w.y);
			crk *= smoothstep(0.3, 0.55, fbm(side * 0.8 + bed));
			r *= 1.0 - 0.3 * crk;
		}
		// lichen: grey-green crusts, a few orange; moss where the rock looks up
		float lic = smoothstep(0.62, 0.72, fbm(q * 2.3 + 9.0) + 0.1 * fine);
		r = mix(r, vec3(0.62, 0.64, 0.55) * (0.9 + 0.2 * fine), lic * 0.55);
		float org = smoothstep(0.78, 0.84, fbm(q * 3.1 + 2.0)) * fine_k;
		r = mix(r, vec3(0.78, 0.5, 0.18), org * 0.6);
		float moss = smoothstep(0.45, 0.85, ln.y) * smoothstep(0.42, 0.62, fbm(q * 1.1 + 5.0));
		float mzh;   // (Dec 14: fuzzy, moss_glsl.gd)
		vec4 mzf = moss_fuzz(q, moss, px, vec3(0.17, 0.23, 0.09), vec3(0.27, 0.33, 0.13), mzh);
		r = mix(r, mzf.rgb, mzf.a * 0.75);
		height += mzh * 0.75 * wr;
		height += tx * 0.012 + lam * 0.004 * fine_k - crk * 0.02 - part * 0.01;
		rough = mix(rough, 0.84, wr);
		col += r * wr;
	}
	// ---- scree: loose stones and grit
	if (wc > 0.001) {
		vec2 st = cells(q * 6.0, 0.9);
		vec2 st2 = cells(q * 15.0 + 3.0, 0.8);
		float s1 = smoothstep(0.0, 0.18, st.x);
		float s2 = smoothstep(0.0, 0.2, st2.x) * fine_k;
		vec3 grit = base * 0.55 * (0.8 + 0.4 * fine);
		vec3 c = mix(grit, base * (0.75 + 0.5 * st2.y), s2 * 0.8);
		c = mix(c, base * (0.7 + 0.55 * st.y) * (0.9 + 0.2 * fine), s1);
		height += s1 * 0.02 * sqrt(max(st.x, 0.0)) + s2 * 0.006;
		col += c * wc;
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = 0.22;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	float gl = length(grad);
	grad *= min(1.0, abs(det) * 0.55 / max(gl, 1e-12));
	NORMAL = normalize(abs(det) * NORMAL - grad * (1.0 - smoothstep(0.008, 0.035, px)));
}
"""

const GRASS := Color(0.31, 0.43, 0.18, 1.0)
const SOIL := Color(0.36, 0.27, 0.19, 0.7)
const SANDSTONE := Color(0.62, 0.55, 0.45, 0.4)
const GRANITE := Color(0.55, 0.55, 0.54, 0.4)
const SCREE := Color(0.5, 0.48, 0.45, 0.15)


static func _c(col: Color, a: float) -> Color:
	return Color(col.r, col.g, col.b, a)


# ---------------------------------------------------------------- reading the old model

static func _class(c: Color) -> String:
	if c.s < 0.22:
		return "rock"
	var h := c.h
	if h > 0.2 and h < 0.45:
		return "leaf" if (h > 0.36 or c.v < 0.5) else "grass"
	if h < 0.11 or h > 0.9:
		return "dirt"
	if h < 0.2:
		return "grass"
	return "other"


# The old model's triangles in its standing frame: [[a, b, c, class], ...]
static func _old_tris(id: String) -> Array:
	var M := _models()
	var e: Dictionary = M.entry(id)
	var scene: PackedScene = M._scene(e["path"])
	var model: Node3D = scene.instantiate()
	var o: Array = e["offset"]
	model.scale = Vector3.ONE * float(e["scale"])
	model.position = Vector3(o[0], o[1], o[2])
	var holder := Node3D.new()
	holder.add_child(model)
	var out := []
	for mi: MeshInstance3D in holder.find_children("*", "MeshInstance3D", true, false):
		var xf: Transform3D = M._to_holder(mi, holder)
		for si in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var uv = arr[Mesh.ARRAY_TEX_UV]
			var idx = arr[Mesh.ARRAY_INDEX]
			var mat = mi.get_active_material(si)
			var img: Image = null
			var tint := Color.WHITE
			if mat is StandardMaterial3D:
				tint = mat.albedo_color
				if mat.albedo_texture != null:
					img = _image(mat.albedo_texture)
			var n: int = idx.size() if idx != null and idx.size() > 0 else v.size()
			for t in range(0, n, 3):
				var ii := [t, t + 1, t + 2]
				if idx != null and idx.size() > 0:
					ii = [idx[t], idx[t + 1], idx[t + 2]]
				var c := tint
				if img != null and uv != null and uv.size() > 0:
					var u: Vector2 = (uv[ii[0]] + uv[ii[1]] + uv[ii[2]]) / 3.0
					c = img.get_pixel(clampi(int(fposmod(u.x, 1.0) * img.get_width()), 0, img.get_width() - 1), clampi(int(fposmod(u.y, 1.0) * img.get_height()), 0, img.get_height() - 1)) * tint
				out.append([xf * v[ii[0]], xf * v[ii[1]], xf * v[ii[2]], _class(c)])
	holder.free()
	return out


static var _images := {}


static func _image(t: Texture2D) -> Image:
	if not _images.has(t):
		var img := t.get_image()
		if img != null and img.is_compressed():
			img.decompress()
		_images[t] = img
	return _images[t]


# Loose pieces of the old model (triangles welded by shared corners).
static func _islands(tris: Array) -> Array:
	var parent := PackedInt32Array()
	parent.resize(tris.size())
	for i in tris.size():
		parent[i] = i
	var seen := {}
	for t in tris.size():
		for k in 3:
			var key := Vector3i(((tris[t][k] as Vector3) * 200.0).round())
			if seen.has(key):
				var a := t
				while parent[a] != a:
					a = parent[a]
				var b: int = seen[key]
				while parent[b] != b:
					b = parent[b]
				if a != b:
					parent[a] = b
			else:
				seen[key] = t
	var groups := {}
	for t in tris.size():
		var r := t
		while parent[r] != r:
			r = parent[r]
		if not groups.has(r):
			groups[r] = []
		groups[r].append(tris[t])
	return groups.values()


static func _hull2(pts: Array) -> PackedVector2Array:
	var p2 := PackedVector2Array()
	for p: Vector3 in pts:
		p2.append(Vector2(p.x, p.z))
	var h := Geometry2D.convex_hull(p2)
	if h.size() > 1 and h[0].is_equal_approx(h[h.size() - 1]):
		h.remove_at(h.size() - 1)
	return h


# What the old model is made of: {"cols": [...], "rocks": [...], "trees": [...]} (see _land)
static func _survey(id: String) -> Dictionary:
	if _cache.has("survey_" + id):
		return _cache["survey_" + id]
	var cols := []
	var caps := []
	var rocks := []
	var trees := []
	for isl: Array in _islands(_old_tris(id)):
		var lo := Vector3.INF
		var hi := -Vector3.INF
		var count := {}
		var top_area := 0.0
		for t: Array in isl:
			for k in 3:
				lo = lo.min(t[k])
				hi = hi.max(t[k])
			count[t[3]] = count.get(t[3], 0) + 1
			var nrm := ((t[1] as Vector3) - (t[0] as Vector3)).cross((t[2] as Vector3) - (t[0] as Vector3))
			if nrm.length() > 0.0 and -nrm.normalized().y > 0.9:   # (Godot's front faces wind clockwise: the cross points in)
				top_area += nrm.length() * 0.5
		var pts := []
		for t: Array in isl:
			pts.append_array([t[0], t[1], t[2]])
		if count.get("leaf", 0) > 0:
			trees.append({"at": Vector3((lo.x + hi.x) * 0.5, lo.y, (lo.z + hi.z) * 0.5), "h": hi.y - lo.y, "w": minf(hi.x - lo.x, hi.z - lo.z)})
			continue
		var grassy: int = count.get("grass", 0)
		var foot := (hi.x - lo.x) * (hi.z - lo.z)
		if grassy > 0 and count.get("dirt", 0) == 0 and hi.y - lo.y < 2.0:
			caps.append({"lo": lo, "hi": hi, "tops": _tops(isl), "pts": pts})
			continue
		if grassy > 0 or (foot > 5.0 and top_area > 2.0):
			var bot := []
			var top := []
			for p: Vector3 in pts:
				if p.y < lo.y + 0.05:
					bot.append(p)
			for t: Array in _tops(isl):
				top.append_array(t)
			cols.append({"lo": lo, "hi": hi, "bot": _hull2(bot), "top": _hull2(top), "tops": _tops(isl), "grass": grassy > 0, "hill": count.get("dirt", 0) > 0})
		else:
			rocks.append({"lo": lo, "hi": hi, "tris": isl})
	# a mountain's grass caps sit on its columns: the cap's top is the column's top
	for cap: Dictionary in caps:
		var c := ((cap["lo"] as Vector3) + (cap["hi"] as Vector3)) * 0.5
		# (the column whose own top is nearest under the cap's middle: a tilted column's highest corner can stand
		# above a lower neighbour's cap, so its box says little)
		var best: Dictionary = {}
		var gap := 0.8
		for col: Dictionary in cols:
			if Geometry2D.is_point_in_polygon(Vector2(c.x, c.z), col["top"]):
				var g := absf(_top_at(col["tops"], c.x, c.z) - float(cap["lo"].y))
				if g < gap:
					gap = g
					best = col
		if best.is_empty():
			continue
		best["grass"] = true
		var tops: Array = (cap["tops"] as Array).duplicate()
		tops.append_array(best["tops"])
		best["tops"] = tops
		best["hi"] = (best["hi"] as Vector3).max(cap["hi"])
		var top := []
		for t: Array in tops:
			top.append_array(t)
		best["top"] = _hull2(top)
	var out := {"cols": cols, "rocks": rocks, "trees": trees}
	_cache["survey_" + id] = out
	return out


# The upward faces of a piece (its top), as [a, b, c].
static func _tops(isl: Array) -> Array:
	var out := []
	var hi := -INF
	for t: Array in isl:
		hi = maxf(hi, maxf((t[0] as Vector3).y, maxf((t[1] as Vector3).y, (t[2] as Vector3).y)))
	for t: Array in isl:
		var nrm := ((t[1] as Vector3) - (t[0] as Vector3)).cross((t[2] as Vector3) - (t[0] as Vector3))
		if nrm.length() > 0.0 and -nrm.normalized().y > 0.6 and minf((t[0] as Vector3).y, minf((t[1] as Vector3).y, (t[2] as Vector3).y)) > hi - 1.2:
			out.append([t[0], t[1], t[2]])
	return out


# How high a piece's top is at (x, z): its upward faces, or the nearest of them off their edge.
static func _top_at(tops: Array, x: float, z: float) -> float:
	var best := -INF
	for t: Array in tops:
		var hit = Geometry3D.ray_intersects_triangle(Vector3(x, 50, z), Vector3.DOWN, t[0], t[1], t[2])
		if hit == null:
			hit = Geometry3D.ray_intersects_triangle(Vector3(x, 50, z), Vector3.DOWN, t[0], t[2], t[1])
		if hit != null:
			best = maxf(best, (hit as Vector3).y)
	if best > -INF:
		return best
	var d := INF
	for t: Array in tops:
		for k in 3:
			var p: Vector3 = t[k]
			var dd := Vector2(p.x - x, p.z - z).length()
			if dd < d:
				d = dd
				best = p.y
	return best


# ---------------------------------------------------------------- columns of rock

# How far out a convex outline reaches from c along direction a.
static func _reach(poly: PackedVector2Array, c: Vector2, a: float) -> float:
	var d := Vector2(cos(a), sin(a))
	var best := 0.0
	for i in poly.size():
		var p0 := poly[i] - c
		var p1 := poly[(i + 1) % poly.size()] - c
		var e := p1 - p0
		var den := d.x * e.y - d.y * e.x
		if absf(den) < 1e-9:
			continue
		var t := (p0.x * e.y - p0.y * e.x) / den
		var u := (p0.x * d.y - p0.y * d.x) / den
		if t > 0.0 and u >= -0.001 and u <= 1.001:
			best = maxf(best, t)
	return best


# An outline's reach round c at n angles, its corners rounded off (never further out than the outline itself).
static func _radii(poly: PackedVector2Array, c: Vector2, n: int, round_k: int) -> PackedFloat32Array:
	var raw := PackedFloat32Array()
	for i in n:
		raw.append(_reach(poly, c, TAU * i / n))
	var out := PackedFloat32Array()
	for i in n:
		var s := 0.0
		var wsum := 0.0
		for j in range(-round_k, round_k + 1):
			var wt := 1.0 - absf(j) / float(round_k + 1)
			s += raw[(i + j + n) % n] * wt
			wsum += wt
		out.append(minf(s / wsum, raw[i]) - 0.01)
	return out


class Strata:
	var beds := []   # [y0, y1, inset, tone]

	func at(y: float) -> Array:
		for b: Array in beds:
			if y <= float(b[1]):
				return b
		return beds[beds.size() - 1]


static func _strata(y0: float, y1: float, rng: RandomNumberGenerator, deep: float) -> Strata:
	var s := Strata.new()
	var y := y0
	while y < y1:
		var t := rng.randf_range(0.28, 0.7)
		if y1 - (y + t) < 0.2:
			t = y1 - y
		s.beds.append([y, y + t, rng.randf_range(0.0, deep), rng.randf_range(0.88, 1.12)])
		y += t
	return s


# One column of land: rock in beds from its foot to a turf lip, scree round the foot, a grassy (or bare) top at the
# old top's heights. col: from _survey.
static func _column(k: Dictionary, col: Dictionary, seed: int, others: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var noise := FastNoiseLite.new()
	noise.seed = seed
	noise.frequency = 1.0
	var top_poly: PackedVector2Array = col["top"]
	var bot_poly: PackedVector2Array = col["bot"]
	if top_poly.size() < 3:
		return
	if bot_poly.size() < 3:
		bot_poly = top_poly
	var c := Vector2.ZERO
	for p in top_poly:
		c += p / top_poly.size()
	var hill: bool = col["hill"]
	var grass: bool = col["grass"]
	var rock_col: Color = SANDSTONE if hill else GRANITE
	var lo: Vector3 = col["lo"]
	var tops: Array = col["tops"]
	var perim := 0.0
	for i in bot_poly.size():
		perim += bot_poly[i].distance_to(bot_poly[(i + 1) % bot_poly.size()])
	var n := clampi(int(perim / 0.32), 36, 80)
	var r_top := _radii(top_poly, c, n, maxi(2, n / 14))
	var r_bot := _radii(bot_poly, c, n, maxi(2, n / 14))
	# the top's height round its rim, and the lowest of it
	var rim_h := PackedFloat32Array()
	var ymin := INF
	for i in n:
		var a := TAU * i / n
		var p := c + Vector2(cos(a), sin(a)) * r_top[i] * 0.97
		var h := _top_at(tops, p.x, p.y)
		rim_h.append(h)
		ymin = minf(ymin, h)
	var foot := lo.y
	var scree_h := minf(rng.randf_range(0.25, 0.45), (ymin - foot) * 0.25)
	var lip := 0.42 if grass else 0.0         # turf and soil under it
	var rock_top := ymin - lip
	var st := _strata(foot + scree_h, maxf(rock_top, foot + scree_h + 0.3), rng, 0.24 if hill else 0.3)
	# rows: [y, fraction of the way from the outline at the foot to the one at the top, kind]
	var rows := []
	rows.append([foot + scree_h, "rock_foot"])
	for b: Array in st.beds:
		rows.append([float(b[0]) + 0.025, "rock"])
		var mid := (float(b[0]) + float(b[1])) * 0.5
		if float(b[1]) - float(b[0]) > 0.45:
			rows.append([mid, "rock"])
		rows.append([float(b[1]) - 0.02, "rock"])
	var ring := []   # per row: [points (Vector3) round, colour]
	var row_ys := []
	for rw: Array in rows:
		row_ys.append(rw[0])
	# lip rows follow the top's own height (a tilted mountain top): offsets under it
	var lip_rows: Array = [[0.4, 0.06, SOIL], [0.24, 0.07, SOIL], [0.1, 0.05, GRASS], [0.03, 0.015, GRASS], [0.0, 0.0, GRASS]] if grass \
			else [[0.06, 0.05, rock_col], [0.0, 0.0, rock_col]]
	var all_rows := []
	# scree: from the outline at the foot, up to the rock's foot set in from it
	var scree_ring := []
	var foot_ring := []
	for i in n:
		var a := TAU * i / n
		var d := Vector2(cos(a), sin(a))
		scree_ring.append(Vector3(c.x + d.x * r_bot[i], foot, c.y + d.y * r_bot[i]))
	all_rows.append([scree_ring, SCREE])
	for ri in rows.size():
		var y: float = rows[ri][0]
		if y > rock_top + 0.001 and ri > 0:
			continue
		var bed: Array = st.at(y)
		var pts := []
		for i in n:
			var a := TAU * i / n
			var d := Vector2(cos(a), sin(a))
			var f := clampf((y - foot) / maxf(ymin - foot, 0.01), 0.0, 1.0)
			var r := lerpf(r_bot[i], r_top[i], f)
			# set in by the bed, by noise along it, and by the odd joint; never out past the old outline
			var ang := a * r_top[i]
			var inset: float = float(bed[2]) * (0.6 + 0.4 * noise.get_noise_2d(ang * 0.4, float(bed[0]) * 7.0))
			inset += 0.1 * (noise.get_noise_2d(ang * 1.3, y * 1.6) * 0.5 + 0.5)
			var jt := absf(noise.get_noise_2d(ang * 0.55 + 40.0, float(bed[0]) * 3.0))
			inset += 0.12 * smoothstep(0.08, 0.0, jt)
			if ri == 0:
				inset += 0.15
			r = maxf(r - 0.05 - inset, 0.3)
			pts.append(Vector3(c.x + d.x * r, y, c.y + d.y * r))
		var tone: float = bed[3]
		all_rows.append([pts, Color(rock_col.r * tone, rock_col.g * tone, rock_col.b * tone, rock_col.a)])
	for lr: Array in lip_rows:
		var pts := []
		for i in n:
			var a := TAU * i / n
			var d := Vector2(cos(a), sin(a))
			var y: float = rim_h[i] - float(lr[0])
			var r: float = r_top[i] - 0.02 - float(lr[1]) - 0.05 * (noise.get_noise_2d(a * r_top[i] * 0.9, 77.0) * 0.5 + 0.5)
			pts.append(Vector3(c.x + d.x * r, y, c.y + d.y * r))
		all_rows.append([pts, lr[2]])
	var side: SurfaceTool = _s(k, "land")
	P.grp0(side)
	for ri in all_rows.size() - 1:
		var A: Array = all_rows[ri][0]
		var B: Array = all_rows[ri + 1][0]
		var ca: Color = all_rows[ri][1]
		var cb: Color = all_rows[ri + 1][1]
		for i in n:
			var j := (i + 1) % n
			var mid := ((A[i] as Vector3) + (B[j] as Vector3)) * 0.5
			var out := Vector3(mid.x - c.x, 0.0, mid.z - c.y)
			_quad_c(side, A[i], A[j], B[j], B[i], ca, ca, cb, cb, out)
	# the top: the last ring and points inside it, at the old top's heights
	var last: Array = all_rows[all_rows.size() - 1][0]
	var ring2 := PackedVector2Array()
	for p: Vector3 in last:
		ring2.append(Vector2(p.x, p.z))
	var flat := PackedVector2Array(ring2)
	var inner := []
	for p in ring2:
		inner.append(p)
	var gstep := 0.9
	var bx0 := INF
	var bx1 := -INF
	var bz0 := INF
	var bz1 := -INF
	for p in ring2:
		bx0 = minf(bx0, p.x); bx1 = maxf(bx1, p.x); bz0 = minf(bz0, p.y); bz1 = maxf(bz1, p.y)
	var gx := bx0 + gstep * 0.5
	while gx < bx1:
		var gz := bz0 + gstep * 0.5
		while gz < bz1:
			var q := Vector2(gx + rng.randf_range(-0.2, 0.2), gz + rng.randf_range(-0.2, 0.2))
			if Geometry2D.is_point_in_polygon(q, ring2) and _edge_dist(ring2, q) > 0.35:
				flat.append(q)
			gz += gstep
		gx += gstep
	var tri_idx := Geometry2D.triangulate_delaunay(flat)
	var topc := _c(GRASS, 1.0) if grass else rock_col
	var topst: SurfaceTool = _s(k, "land")
	P.grp(topst)
	for t in range(0, tri_idx.size(), 3):
		var a2 := flat[tri_idx[t]]
		var b2 := flat[tri_idx[t + 1]]
		var c2 := flat[tri_idx[t + 2]]
		if not Geometry2D.is_point_in_polygon((a2 + b2 + c2) / 3.0, ring2):
			continue
		var pa := Vector3(a2.x, _rim_or_top(last, tri_idx[t], tops, a2), a2.y)
		var pb := Vector3(b2.x, _rim_or_top(last, tri_idx[t + 1], tops, b2), b2.y)
		var pc := Vector3(c2.x, _rim_or_top(last, tri_idx[t + 2], tops, c2), c2.y)
		CP._tri(topst, pa, pb, pc, topc, Vector3.UP)
	P.grp0(topst)
	col["ring"] = ring2
	col["rim"] = last


static func _rim_or_top(last: Array, i: int, tops: Array, p: Vector2) -> float:
	if i < last.size():
		return (last[i] as Vector3).y
	return _top_at(tops, p.x, p.y)


static func _edge_dist(poly: PackedVector2Array, q: Vector2) -> float:
	var d := INF
	for i in poly.size():
		d = minf(d, Geometry2D.get_closest_point_to_segment(q, poly[i], poly[(i + 1) % poly.size()]).distance_to(q))
	return d


# A quad with a colour per corner, facing `out`.
static func _quad_c(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ca: Color, cb: Color, cc: Color, cd: Color, out: Vector3) -> void:
	for t: Array in [[a, ca, b, cb, c, cc], [a, ca, c, cc, d, cd]]:
		var p0: Vector3 = t[0]
		var p1: Vector3 = t[2]
		var p2: Vector3 = t[4]
		var c0: Color = t[1]
		var c1: Color = t[3]
		var c2: Color = t[5]
		if (p1 - p0).cross(p2 - p0).dot(out) > 0.0:
			var tp := p1
			p1 = p2
			p2 = tp
			var tc := c1
			c1 = c2
			c2 = tc
		st.set_color(c0)
		st.add_vertex(p0)
		st.set_color(c1)
		st.add_vertex(p1)
		st.set_color(c2)
		st.add_vertex(p2)


# ---------------------------------------------------------------- boulders

static var _sphere := {}


# A unit icosphere, subdivided `level` times: [verts, tris (index triples)].
static func _ico(level: int) -> Array:
	if _sphere.has(level):
		return _sphere[level]
	var t := (1.0 + sqrt(5.0)) / 2.0
	var v := [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0), Vector3(0, -1, t), Vector3(0, 1, t),
			Vector3(0, -1, -t), Vector3(0, 1, -t), Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]
	for i in v.size():
		v[i] = (v[i] as Vector3).normalized()
	var f := [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8],
			[3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]
	for l in level:
		var mids := {}
		var nf := []
		for tri: Array in f:
			var m := []
			for e in 3:
				var a: int = tri[e]
				var b: int = tri[(e + 1) % 3]
				var key := Vector2i(mini(a, b), maxi(a, b))
				if not mids.has(key):
					v.append(((v[a] as Vector3) + (v[b] as Vector3)).normalized())
					mids[key] = v.size() - 1
				m.append(mids[key])
			nf.append([tri[0], m[0], m[2]])
			nf.append([tri[1], m[1], m[0]])
			nf.append([tri[2], m[2], m[1]])
			nf.append([m[0], m[1], m[2]])
		f = nf
	_sphere[level] = [v, f]
	return _sphere[level]


# A boulder cut inside the old one's shape (its triangles): a sphere pulled in to that hull, broken along a few
# planes, weathered by noise; its foot pressed flat where it meets the ground.
static func _boulder(st: SurfaceTool, tris: Array, lo: Vector3, hi: Vector3, seed: int, col: Color) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var noise := FastNoiseLite.new()
	noise.seed = seed
	noise.frequency = 1.6
	var ctr := Vector3.ZERO
	var cnt := 0
	for t: Array in tris:
		for k in 3:
			ctr += t[k]
			cnt += 1
	ctr /= cnt
	ctr.y = lerpf(lo.y, hi.y, 0.42)
	var size := hi - lo
	var level := 3 if maxf(size.x, size.z) > 1.2 else 2
	var ico := _ico(level)
	var verts: Array = ico[0]
	var cuts := []
	for i in rng.randi_range(4, 7):
		var nrm := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.3, 1.0), rng.randf_range(-1, 1)).normalized()
		cuts.append([nrm, rng.randf_range(0.8, 0.94) * _hull_reach(tris, ctr, nrm)])
	var pts := []
	for d: Vector3 in verts:
		var r := 0.0
		for t: Array in tris:
			var hit = Geometry3D.ray_intersects_triangle(ctr, d, t[0], t[1], t[2])
			if hit == null:
				hit = Geometry3D.ray_intersects_triangle(ctr, d, t[0], t[2], t[1])
			if hit != null:
				r = maxf(r, ctr.distance_to(hit))
		if r <= 0.0:
			r = minf(size.x, size.z) * 0.4
		var nz := noise.get_noise_3dv(d * 1.3 + Vector3(seed % 17, 0, 0)) * 0.5 + 0.5
		var nz2 := noise.get_noise_3dv(d * 4.0 + Vector3(0, 9, seed % 13)) * 0.5 + 0.5
		var p := ctr + d * r * (0.97 - 0.08 * nz - 0.03 * nz2)
		for cut: Array in cuts:
			var cn: Vector3 = cut[0]
			var over := (p - ctr).dot(cn) - float(cut[1])   # (the plane: a share of the hull's reach that way)
			if over > 0.0:
				p -= cn * over
		if p.y < lo.y + 0.03:
			p.y = lo.y
		pts.append(p)
	var f: Array = ico[1]
	for tri: Array in f:
		var a: Vector3 = pts[tri[0]]
		var b: Vector3 = pts[tri[1]]
		var c: Vector3 = pts[tri[2]]
		if a.y <= lo.y + 0.001 and b.y <= lo.y + 0.001 and c.y <= lo.y + 0.001 and lo.y < 0.05:
			continue   # (the flat underside on the ground: never seen)
		var out := (a + b + c) / 3.0 - ctr
		var tone := 0.92 + 0.16 * (noise.get_noise_3dv(out * 0.7 + Vector3(5, 5, 5)) * 0.5 + 0.5)
		CP._tri(st, a, b, c, Color(col.r * tone, col.g * tone, col.b * tone, col.a), out)


static var _reach_cache := {}


static func _hull_reach(tris: Array, ctr: Vector3, d: Vector3) -> float:
	var r := 0.0
	for t: Array in tris:
		var hit = Geometry3D.ray_intersects_triangle(ctr, d, t[0], t[1], t[2])
		if hit == null:
			hit = Geometry3D.ray_intersects_triangle(ctr, d, t[0], t[2], t[1])
		if hit != null:
			r = maxf(r, ctr.distance_to(hit))
	return r if r > 0.0 else 0.5


# ---------------------------------------------------------------- hills, mountains, rocks

static func _land(root: Node3D, id: String) -> void:
	var sv := _survey(id)
	var seed := hash(id) % 100000
	_place(root, id, func(k: Dictionary) -> void:
		var cols: Array = sv["cols"]
		for i in cols.size():
			_column(k, cols[i], seed + i * 101, cols)
		var stone: SurfaceTool = _s(k, "land")
		var rocks: Array = sv["rocks"]
		for i in rocks.size():
			var r: Dictionary = rocks[i]
			var tint: Color = GRANITE if not id.contains("hill") else Color(0.6, 0.57, 0.52, 0.4)
			_boulder(stone, r["tris"], r["lo"], r["hi"], seed + 7 + i * 13, tint)
		var trees: Array = sv["trees"]
		if not trees.is_empty():
			var Trees = load("res://scripts/refined_trees.gd")
			var trunk := _s(k, "bark")
			var boughs := _s(k, "boughs")
			var spots := []
			for i in trees.size():
				var t: Dictionary = trees[i]
				Trees._conifer(trunk, boughs, t["at"], float(t["h"]) * 0.97, float(t["w"]) * 0.88, "green", seed + i * 31, spots, false)
		)
	var trees: Array = sv["trees"]
	if not trees.is_empty():
		var spots: Array = _tree_spots(id, sv)
		var Trees = load("res://scripts/refined_trees.gd")
		CP._foliage(root, "vc_needles_" + id, spots, spots.size(), 0.34, Trees.NEEDLES["green"], seed % 997, "sprig")
		for c in root.get_children():
			if c is MultiMeshInstance3D:
				c.set_meta("no_collide", true)
				c.remove_meta("crown")   # (a hill's trees are far apart: one hull round all their crowns would be a wall of nothing)
	_tufts(root, id, sv)
	_bounds(root, id)


static func _tree_spots(id: String, sv: Dictionary) -> Array:
	if _cache.has("spots_" + id):
		return _cache["spots_" + id]
	var Trees = load("res://scripts/refined_trees.gd")
	var seed := hash(id) % 100000
	var spots := []
	var scratch := P.begin()
	var scratch2 := P.begin()
	var trees: Array = sv["trees"]
	for i in trees.size():
		var t: Dictionary = trees[i]
		Trees._conifer(scratch, scratch2, t["at"], float(t["h"]) * 0.97, float(t["w"]) * 0.88, "green", seed + i * 31, spots, false)
	_cache["spots_" + id] = spots
	return spots


# Grass tufts over the grassy tops (nature_look.gd's tuft and its shader), not where a higher column stands.
static func _tufts(root: Node3D, id: String, sv: Dictionary) -> void:
	var NL = load("res://scripts/nature_look.gd")
	if NL._quality() < 1:
		return
	if not _cache.has("tufts_" + id):
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(id) + 5
		var xfs := []
		var cols: Array = sv["cols"]
		for col: Dictionary in cols:
			if not col["grass"] or not col.has("ring"):
				continue
			var ring: PackedVector2Array = col["ring"]
			var area := absf(_area(ring))
			var n := int(area * 3.5)
			for i in n:
				var lo := Vector2(INF, INF)
				var hi := -lo
				for p in ring:
					lo = lo.min(p)
					hi = hi.max(p)
				var q := Vector2(rng.randf_range(lo.x, hi.x), rng.randf_range(lo.y, hi.y))
				if not Geometry2D.is_point_in_polygon(q, ring) or _edge_dist(ring, q) < 0.08:
					continue
				var y := _top_at(col["tops"], q.x, q.y)
				var covered := false
				for o: Dictionary in cols:
					if o != col and o.has("ring") and Geometry2D.is_point_in_polygon(q, o["ring"]) and float((o["hi"] as Vector3).y) > y + 0.1:
						covered = true
				if covered:
					continue
				var s := rng.randf_range(0.8, 1.4)
				xfs.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.8, 1.4), s)), Vector3(q.x, y - 0.01, q.y)), rng.randf_range(0.8, 1.15)])
		var mm: MultiMesh = null
		if not xfs.is_empty():
			mm = MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = NL._tuft()
			mm.instance_count = xfs.size()
			for i in xfs.size():
				mm.set_instance_transform(i, xfs[i][0])
				var sh: float = xfs[i][1]
				mm.set_instance_color(i, Color(sh * rng.randf_range(0.95, 1.1), sh, sh * rng.randf_range(0.8, 1.0), 1.0))
		_cache["tufts_" + id] = mm
	var mm2: MultiMesh = _cache["tufts_" + id]
	if mm2 == null:
		return
	if not _mats.has("tuft"):
		var sm := ShaderMaterial.new()
		var sh2 := Shader.new()
		sh2.code = NL.TUFT_SHADER
		sm.shader = sh2
		sm.set_shader_parameter("base_col", Color(0.3, 0.42, 0.16))
		_mats["tuft"] = sm
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Tufts"
	mmi.multimesh = mm2
	mmi.material_override = _mats["tuft"]
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.set_meta("no_collide", true)
	root.add_child(mmi)


static func _area(poly: PackedVector2Array) -> float:
	var a := 0.0
	for i in poly.size():
		var p := poly[i]
		var q := poly[(i + 1) % poly.size()]
		a += p.x * q.y - q.x * p.y
	return a * 0.5


# ---------------------------------------------------------------- town walls

# The wall's stone: ashlar in courses, each block its own tone, worn arrises, sunk lime mortar, damp and moss at the
# foot, streaks under the coping. Unlike the dungeon's walls it's laid out in the wall's own UV (metres along the
# wall, metres up), so the bond runs round a curve without a seam. The colour's alpha says what is drawn:
# 1 coursed ashlar, 0.92 paving, 0.75 long single stones (plinth, string course, coping), 0.45 one stone, 0.1 dark.
const WALL_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
varying vec3 lp;
varying vec3 ln;
""" + G.LIB + MossGL.LIB + """
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
float sn(vec2 p) { return vn(mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p) * 0.65 + vn(p * 2.3 + 11.0) * 0.35; }
void vertex() {
	lp = VERTEX;
	ln = NORMAL;
}
void fragment() {
	vec3 col = COLOR.rgb;
	float a = COLOR.a;
	vec2 q = UV;
	float px = max(fwidth(q.x), fwidth(q.y));
	float fk = 1.0 - smoothstep(0.0015, 0.006, px);
	float fine = mix(0.5, vn(q * 37.0), 1.0 - smoothstep(0.004, 0.012, px));
	float n = sn(q * 1.3) * 0.6 + vn(q * 5.1) * 0.4;
	float height = fine * 0.003 * fk;
	if (a > 0.3) {
		// the blocks: courses (or rows of flags) of stones of a few lengths, some split; long stones only part
		// across; a single stone not at all
		bool pave = a > 0.85 && a < 0.97;
		bool longs = a > 0.6 && a < 0.85;
		bool one = a < 0.6;
		float ch = pave ? 0.62 : (longs ? 40.0 : 0.43);
		vec2 p = q + (vec2(vn(q * 2.7), vn(q * 2.7 + 7.0)) - 0.5) * 0.03;
		float row = floor(p.y / ch);
		float w = longs ? 1.15 + 0.35 * h21(vec2(row, 4.0)) : (pave ? 0.55 + 0.3 * step(0.5, h21(vec2(row, 2.0))) : 0.62 + 0.3 * step(0.45, h21(vec2(row, 2.0))));
		float x = p.x / w + 0.5 * mod(row, 2.0) + h21(vec2(row, 9.0));
		float i = floor(x);
		vec2 f = vec2(fract(x), fract(p.y / ch));
		float d = min(f.x, 1.0 - f.x) * w;
		if (!longs) { d = min(d, min(f.y, 1.0 - f.y) * ch); }
		float id = h21(vec2(i, row) + 3.0);
		float s = h21(vec2(i, row) + 19.0);
		if (!longs && s > 0.82) { d = min(d, abs(f.y - 0.5) * ch); id = fract(id + step(0.5, f.y) * 0.37); }
		else if (!longs && s < 0.12) { d = min(d, abs(f.x - 0.45) * w); id = fract(id + step(0.45, f.x) * 0.41); }
		if (one) { d = 1.0; id = 0.35 + 0.3 * h21(floor(lp.xz * 2.0)); }
		float chip = (fine - 0.5) * 0.01 + (vn(q * 11.0) - 0.5) * 0.016;
		float face = mix(smoothstep(0.005, 0.02 + px, d + chip), 0.9, smoothstep(0.01, 0.04, px));
		vec3 stone = col * (0.84 + 0.26 * id) * (0.84 + 0.26 * n) * (0.93 + 0.13 * fine);
		stone *= mix(vec3(1.0), vec3(1.05, 1.0, 0.93), smoothstep(0.55, 1.0, fract(id * 7.7)) * 0.6);
		stone *= mix(vec3(1.0), vec3(0.94, 0.98, 1.04), smoothstep(0.6, 1.0, fract(id * 13.1)) * 0.6);
		float mot = vn(q * 9.0 + id * 9.0) * 0.55 + vn(q * 21.0 + 4.0) * 0.45;
		stone *= 0.88 + 0.24 * mix(0.5, mot, 1.0 - smoothstep(0.004, 0.015, px));
		stone *= 1.0 - 0.1 * (1.0 - smoothstep(0.0, 0.1, d)) * (one ? 0.0 : 1.0);
		float tx = mix(0.5, vn(q * 13.0 + id * 7.3) * 0.4 + vn(q * 36.0 + s * 5.1) * 0.35 + vn(q * 88.0) * 0.25, 1.0 - smoothstep(0.003, 0.012, px));   // (Dec 14, Ted: the castle stone picture "is awful... completely removed from modeling": a fine grain of its own, no blotches)
		stone *= 0.88 + 0.24 * tx;
		height += (tx - 0.5) * 0.004 * face * (1.0 - smoothstep(0.004, 0.02, px));
		col = mix(mix(col, vec3(0.6, 0.56, 0.48), 0.55) * 0.55 * (0.8 + 0.4 * fine), stone, face);
		height += face * 0.02 + smoothstep(0.01, 0.08, d) * 0.006;
		// a few stones cracked right through; scrapes
		float ch3 = h21(vec2(id * 91.0, s * 37.0));
		if (ch3 > 0.85 && px < 0.03) {
			float crk = st_crack(q + ch3 * 40.0, one ? 1.4 : 3.2, 0.35, 0.007 + px * 0.5) * face;
			col *= 1.0 - 0.4 * crk;
			height -= crk * 0.01;
		}
		vec2 ga = st_gash(q + 4.0) * face * (1.0 - smoothstep(0.006, 0.02, px));
		col *= 1.0 + 0.08 * ga.x * (ga.y > 0.0 ? 1.0 : -0.9);
		height -= ga.x * 0.002;
		// a corner knocked off here and there
		if (!longs && !one) {
			vec2 cr = vec2(min(f.x, 1.0 - f.x) * w, min(f.y, 1.0 - f.y) * ch);
			float cut = 0.08 * step(0.6, fract(ch3 * 7.3 + (f.x > 0.5 ? 0.5 : 0.0) + (f.y > 0.5 ? 0.27 : 0.0))) - (cr.x + cr.y * 1.2) + (fine - 0.5) * 0.014;
			float nb = smoothstep(0.0, 0.004 + px, cut) * face;
			col *= 1.0 - 0.28 * nb;
			height -= nb * 0.014 * fk;
		}
	} else {
		col *= 0.35 * (0.8 + 0.3 * n);
	}
	// weather: damp and moss at the foot and on what faces up, lichen, streaks run down from every ledge
	float low = smoothstep(1.1, 0.0, lp.y + 0.4 * (n - 0.5));
	col *= 1.0 - 0.3 * low;
	float moss = smoothstep(0.55, 0.72, sn(q * 3.1 + 5.0) + 0.15 * sn(q * 15.0 + 3.0)) * low * 0.9;
	if (ln.y > 0.6) { moss = max(moss, smoothstep(0.62, 0.78, sn(q * 2.3 + 9.0) + 0.14 * sn(q * 15.0 + 3.0)) * 0.4); }
	float mzh;   // (Dec 14: fuzzy, moss_glsl.gd)
	vec4 mzf = moss_fuzz(q, moss, px, vec3(0.17, 0.22, 0.09), vec3(0.3, 0.33, 0.14), mzh);
	height += mzh * 0.8;
	col = mix(col, mzf.rgb, mzf.a * 0.8);
	float lic = smoothstep(0.66, 0.74, sn(q * 4.1 + 2.0) + 0.1 * fine) * (1.0 - low);
	col = mix(col, vec3(0.7, 0.71, 0.64) * (0.9 + 0.2 * fine), lic * 0.3);
	float org = smoothstep(0.78, 0.84, sn(q * 5.3 + 21.0)) * fk * step(lp.y, 9.0);
	col = mix(col, vec3(0.74, 0.5, 0.2), org * 0.45);
	if (abs(ln.y) < 0.5) {
		float stk = vn(vec2(q.x * 5.0, q.y * 0.25)) * 0.6 + mix(0.5, vn(vec2(q.x * 15.0, q.y * 0.5 + 2.0)), 1.0 - smoothstep(0.01, 0.03, px)) * 0.4;
		col *= 0.86 + 0.24 * stk;
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.9;
	SPECULAR = 0.25;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	float gl = length(grad);
	grad *= min(1.0, abs(det) * 0.55 / max(gl, 1e-12));
	NORMAL = normalize(abs(det) * NORMAL - grad * (1.0 - smoothstep(0.008, 0.035, px)));
}
"""

const WALL_STONE := Color(0.7, 0.695, 0.67)
const K_ASHLAR := 1.0
const K_PAVE := 0.92
const K_LONG := 0.75
const K_ONE := 0.45
const K_DARK := 0.1
const OAK := Color(0.42, 0.3, 0.2)
const IRON := Color(0.17, 0.17, 0.18)

# The pieces' lines, measured off the old ones (a straight wall's end meets each corner's ends exactly). u runs
# across the wall toward the parapet; on a corner the wall bends round c at radius rc, from angle t0 to t1.
const WALLS := {
	"medieval/wall_straight": {"arc": false, "dz": 0.0, "merlons": [-3.0, 3.0]},
	"medieval/wall_straight_gate": {"arc": false, "dz": -0.287, "gate": true},
	"medieval/wall_corner_A_inside": {"arc": true, "c": Vector2(-5.535, -8.54), "rc": 10.362, "t0": 30.0, "t1": 90.0, "sg": -1.0, "merlons": [-3.0, 3.0]},
	"medieval/wall_corner_A_outside": {"arc": true, "c": Vector2(-5.26, -8.261), "rc": 10.33, "t0": 30.0, "t1": 90.0, "sg": 1.0, "merlons": [-3.0, 3.0]},
	"medieval/wall_corner_A_gate": {"arc": true, "c": Vector2(-5.26, -8.548), "rc": 10.33, "t0": 30.0, "t1": 90.0, "sg": 1.0, "gate": true},
	"medieval/wall_corner_B_inside": {"arc": true, "c": Vector2(-2.886, -1.461), "rc": 3.428, "t0": -30.0, "t1": 90.0, "sg": -1.0, "merlons": [0.0], "mw": 1.25},
	"medieval/wall_corner_B_outside": {"arc": true, "c": Vector2(-2.891, -1.413), "rc": 3.419, "t0": -30.0, "t1": 90.0, "sg": 1.0, "merlons": [-3.0, 3.0], "mw": 0.65},
}

# The wall's section: [u, y, what the face from here to the next point is, lift (0 stays, 1 rises with the walk on a
# gate, 2 with the parapet too)], anticlockwise. Walk 5.4, parapet 6.0 as the old ones.
const SECTION := [
	[-2.05, 0.0, K_ONE, 0], [2.15, 0.0, K_LONG, 0], [2.15, 0.5, K_LONG, 0], [1.8, 1.15, K_ASHLAR, 0],
	[1.8, 4.3, K_LONG, 1], [1.9, 4.38, K_LONG, 1], [1.9, 4.52, K_LONG, 1], [1.8, 4.6, K_ASHLAR, 1],
	[1.8, 5.66, K_LONG, 2], [1.86, 5.7, K_LONG, 2], [1.86, 5.78, K_LONG, 2], [1.5, 6.0, K_LONG, 2],
	[0.54, 6.0, K_LONG, 2], [0.54, 5.88, K_LONG, 2], [0.6, 5.86, K_ASHLAR, 2], [0.6, 5.4, K_PAVE, 1],
	[-2.4, 5.4, K_LONG, 1], [-2.4, 5.02, K_LONG, 1], [-1.8, 5.02, K_ASHLAR, 1], [-1.8, 0.75, K_LONG, 0],
	[-2.05, 0.5, K_LONG, 0],
]
# a gate's walk humps over its arch (old heights, x from the middle)
const HUMP := [[0.0, 6.9], [1.0, 6.78], [2.0, 6.56], [3.0, 6.2], [3.5, 5.98], [4.0, 5.7]]
const JAMB := 2.8      # half the gateway's width
const SPRING := 4.45   # where its arch springs
const CROWN := 5.04
const FRONT := 0.65    # how far the gate's front stands out of the wall


static func _pa(id: String) -> Dictionary:
	var pa: Dictionary = (WALLS[id] as Dictionary).duplicate()
	if pa["arc"]:
		pa["half"] = deg_to_rad(float(pa["t1"]) - float(pa["t0"])) * 0.5
		pa["thm"] = deg_to_rad(float(pa["t1"]) + float(pa["t0"])) * 0.5
		pa["k"] = float(pa["rc"]) * float(pa["half"]) / 6.0
	else:
		pa["k"] = 1.0
	return pa


# Angle off the middle at x (design units: -6..6 end to end) for a point u across the wall. Round a gate the
# lines of equal x are kept parallel to its axis (its jambs stand square), elsewhere they run to the centre.
static func _dth(pa: Dictionary, x: float, u: float) -> float:
	var d: float = x / 6.0 * float(pa["half"])
	if pa.get("gate", false):
		var r: float = pa["rc"] + pa["sg"] * u
		d = lerpf(x * float(pa["k"]) / r, d, smoothstep(3.2, 4.6, absf(x)))
	return d


static func _at(pa: Dictionary, x: float, u: float, y: float) -> Vector3:
	if pa.get("swap", false):
		return Vector3(u, y, x)
	if not pa["arc"]:
		return Vector3(x, y, u + float(pa["dz"]))
	var r: float = pa["rc"] + pa["sg"] * u
	var th: float = pa["thm"] + _dth(pa, x, u)
	var c: Vector2 = pa["c"]
	return Vector3(c.x + r * cos(th), y, c.y + r * sin(th))


static func _along(pa: Dictionary, x: float, u: float) -> float:
	if not pa["arc"]:
		return x
	return _dth(pa, x, u) * (float(pa["rc"]) + float(pa["sg"]) * u)


# Whether a sweep's quads must be wound the other way (the arc's frame turned over).
static func _flip(pa: Dictionary) -> bool:
	var o := _at(pa, 0.0, 0.0, 0.0)
	var tx := _at(pa, 0.01, 0.0, 0.0) - o
	var tu := _at(pa, 0.0, 0.01, 0.0) - o
	return tx.dot(Vector3.UP.cross(tu)) < 0.0


# x stations from x0 to x1, close enough on a curve that it stays round (and every `extra` x in between).
static func _xs(pa: Dictionary, x0: float, x1: float, extra := []) -> Array:
	var out := [x0, x1]
	if pa["arc"]:
		var n := maxi(1, ceili(absf(x1 - x0) / 6.0 * rad_to_deg(float(pa["half"])) / 2.5))
		for i in range(1, n):
			out.append(lerpf(x0, x1, float(i) / n))
	for e: float in extra:
		if e > minf(x0, x1) + 0.001 and e < maxf(x0, x1) - 0.001:
			out.append(e)
	out.sort()
	var clean := []
	for x: float in out:
		if clean.is_empty() or absf(x - float(clean[-1])) > 0.03:
			clean.append(x)
	return clean


static func _v(st: SurfaceTool, p: Vector3, uv: Vector2, col: Color) -> void:
	st.set_color(col)
	st.set_uv(uv)
	st.add_vertex(p)


static func _tri3(st: SurfaceTool, ps: Array, uvs: Array, col: Color, rev: bool) -> void:
	var a: Vector3 = ps[0]
	var b: Vector3 = ps[1]
	var c: Vector3 = ps[2]
	if (b - a).cross(c - a).length_squared() < 1e-12:
		return
	if rev:
		_v(st, a, uvs[0], col)
		_v(st, c, uvs[2], col)
		_v(st, b, uvs[1], col)
	else:
		_v(st, a, uvs[0], col)
		_v(st, b, uvs[1], col)
		_v(st, c, uvs[2], col)


# A solid swept along the wall's line: stations = [[x, section], ...], every section the same number of [u, y, kind]
# points, anticlockwise. Two stations at one x make a step (a face across the wall). Ends capped if asked.
static func _sweep(st: SurfaceTool, pa: Dictionary, stations: Array, cap0 := true, cap1 := true, tint := WALL_STONE) -> void:
	var flip := _flip(pa)
	var n: int = (stations[0][1] as Array).size()
	for e in n:
		for s in stations.size() - 1:
			var xa: float = stations[s][0]
			var xb: float = stations[s + 1][0]
			var step := absf(xb - xa) < 1e-5
			if s == 0 or step or absf(xa - float(stations[s - 1][0])) < 1e-5:
				P.grp(st)
			var a0: Array = stations[s][1][e]
			var a1: Array = stations[s][1][(e + 1) % n]
			var b0: Array = stations[s + 1][1][e]
			var b1: Array = stations[s + 1][1][(e + 1) % n]
			var col := Color(tint.r, tint.g, tint.b, float(a0[2]))
			var ps := [_at(pa, xa, a0[0], a0[1]), _at(pa, xa, a1[0], a1[1]), _at(pa, xb, b1[0], b1[1]), _at(pa, xb, b0[0], b0[1])]
			var uvs := []
			var flat := absf(float(a1[1]) - float(a0[1])) < absf(float(a1[0]) - float(a0[0])) * 0.7
			for v: Array in [[xa, a0], [xa, a1], [xb, b1], [xb, b0]]:
				var pt: Array = v[1]
				if step:
					uvs.append(Vector2(float(pt[0]) * float(pa["sg"]) if pa["arc"] else float(pt[0]), pt[1]))
				else:
					uvs.append(Vector2(_along(pa, v[0], pt[0]), float(pt[0]) if flat else float(pt[1])))
			_tri3(st, [ps[0], ps[1], ps[2]], [uvs[0], uvs[1], uvs[2]], col, flip)
			_tri3(st, [ps[0], ps[2], ps[3]], [uvs[0], uvs[2], uvs[3]], col, flip)
	for c: Array in [[0, cap0, -1.0], [stations.size() - 1, cap1, 1.0]]:
		if not c[1]:
			continue
		P.grp(st)
		var x: float = stations[c[0]][0]
		var sec: Array = stations[c[0]][1]
		var poly := PackedVector2Array()
		for p: Array in sec:
			poly.append(Vector2(p[0], p[1]))
		var idx := Geometry2D.triangulate_polygon(poly)
		for i in range(0, idx.size(), 3):
			var ps := []
			var uvs := []
			for j in 3:
				var p: Array = sec[idx[i + j]]
				ps.append(_at(pa, x, p[0], p[1]))
				uvs.append(Vector2(p[0], p[1]))
			var out: Vector3 = (_at(pa, x + 0.01 * c[2], 0.0, 0.0) - _at(pa, x, 0.0, 0.0))
			var nrm: Vector3 = ((ps[1] as Vector3) - ps[0]).cross((ps[2] as Vector3) - ps[0])
			var p0: Array = sec[idx[i]]
			_tri3(st, ps, uvs, Color(tint.r, tint.g, tint.b, float(p0[2]) if float(p0[2]) > 0.3 else K_ASHLAR), nrm.dot(out) > 0.0)
	P.grp0(st)


# The same section at every station from x0 to x1.
static func _run(st: SurfaceTool, pa: Dictionary, x0: float, x1: float, sec: Array) -> void:
	var stations := []
	for x: float in _xs(pa, x0, x1):
		stations.append([x, sec])
	_sweep(st, pa, stations)


# A flat block (an outline in x metres along the middle line and y) from u0 to u1 through the wall: voussoirs,
# slits. Convex outlines only.
static func _prism(st: SurfaceTool, pa: Dictionary, pts: PackedVector2Array, u0: float, u1: float, kind: float, tint := WALL_STONE) -> void:
	var k: float = pa["k"]
	var ctr := Vector3.ZERO
	var all := []
	for u: float in [u0, u1]:
		for p in pts:
			var v := _at(pa, p.x / k, u, p.y)
			all.append(v)
			ctr += v
	ctr /= all.size()
	var n := pts.size()
	var col := Color(tint.r, tint.g, tint.b, kind)
	P.grp(st)
	for side in 2:
		for i in range(1, n - 1):
			var ps := [all[side * n], all[side * n + i], all[side * n + i + 1]]
			var uvs := [pts[0], pts[i], pts[i + 1]]
			var nrm: Vector3 = ((ps[1] as Vector3) - ps[0]).cross((ps[2] as Vector3) - ps[0])
			_tri3(st, ps, uvs, col, nrm.dot((ps[0] as Vector3) - ctr) > 0.0)
	for i in n:
		P.grp(st)
		var j := (i + 1) % n
		var ps := [all[i], all[j], all[n + j], all[n + i]]
		var w := pts[i].distance_to(pts[j])
		var uvs := [Vector2(pts[i].x, pts[i].y), Vector2(pts[i].x + w, pts[i].y), Vector2(pts[i].x + w, pts[i].y + u1 - u0), Vector2(pts[i].x, pts[i].y + u1 - u0)]
		var mid: Vector3 = ((ps[0] as Vector3) + ps[1] + ps[2] + ps[3]) * 0.25
		var nrm: Vector3 = ((ps[1] as Vector3) - ps[0]).cross((ps[2] as Vector3) - ps[0])
		var rev := nrm.dot(mid - ctr) > 0.0
		_tri3(st, [ps[0], ps[1], ps[2]], [uvs[0], uvs[1], uvs[2]], col, rev)
		_tri3(st, [ps[0], ps[2], ps[3]], [uvs[0], uvs[2], uvs[3]], col, rev)
	P.grp0(st)


static func _hump(x: float) -> float:
	var ax := absf(x)
	if ax >= 4.0:
		return 5.7
	for i in HUMP.size() - 1:
		var a: Array = HUMP[i]
		var b: Array = HUMP[i + 1]
		if ax <= float(b[0]):
			var t := (ax - float(a[0])) / (float(b[0]) - float(a[0]))
			return lerpf(float(a[1]), float(b[1]), t * t * (3.0 - 2.0 * t) * 0.5 + t * 0.5)
	return 5.7


# The arch over the gateway: a segment of a circle through both springings and the crown (xl: metres from the middle).
static func _arch_r() -> float:
	var rise := CROWN - SPRING
	return (JAMB * JAMB + rise * rise) / (2.0 * rise)


static func _arch(xl: float) -> float:
	var r := _arch_r()
	return CROWN - r + sqrt(maxf(r * r - xl * xl, 0.0))


# The section at x: lifted over a gate's hump, its parapet higher and front brought out between the towers.
static func _section(pa: Dictionary, x: float, inner: bool, pts: Array = SECTION) -> Array:
	var gate: bool = pa.get("gate", false)
	var off := (_hump(x) - 5.4) if gate else 0.0
	var extra := 0.6 if gate and inner else 0.0
	var fs := FRONT if gate and inner else 0.0
	var out := []
	for i in pts.size():
		var p: Array = pts[i]
		var lift: int = p[3]
		var u: float = p[0]
		var y: float = p[1]
		if lift >= 1:
			y += off
		if lift == 2:
			y += extra
		if i >= 1 and i <= 11:
			u += fs
		out.append([u, y, p[2]])
	return out


static func _wall(root: Node3D, id: String) -> void:
	var pa := _pa(id)
	_place(root, id, func(k: Dictionary) -> void:
		var st := _s(k, "wall")
		if pa.get("gate", false):
			_gate(k, pa)
		else:
			_run(st, pa, -6.0, 6.0, SECTION)
			for m: float in pa["merlons"]:
				_merlon(st, pa, m)
		_corbels(st, pa))
	_bounds(root, id)


# A merlon on the parapet, corbelled out over the face, an arrow slit through it, and the buttress under it.
static func _merlon(st: SurfaceTool, pa: Dictionary, xm: float) -> void:
	var k: float = pa["k"]
	var mw: float = pa.get("mw", 1.0)
	var hw := mw / k
	var sec := [[0.5, 5.4, K_ONE], [1.78, 5.4, K_ONE], [1.78, 4.55, K_LONG], [2.02, 4.55, K_LONG], [2.02, 4.75, K_LONG],
		[2.2, 4.75, K_LONG], [2.2, 4.95, K_LONG], [2.36, 4.95, K_ASHLAR], [2.36, 6.45, K_LONG], [2.26, 6.6, K_LONG],
		[0.6, 6.6, K_LONG], [0.5, 6.5, K_ASHLAR]]
	_run(st, pa, xm - hw, xm + hw, sec)
	var bh := (mw - 0.18) / k
	_run(st, pa, xm - bh, xm + bh, [[1.78, 0.0, K_ONE], [2.36, 0.0, K_LONG], [2.36, 0.55, K_LONG], [2.2, 0.75, K_ASHLAR],
		[2.2, 4.3, K_LONG], [2.0, 4.56, K_ONE], [1.78, 4.56, K_ONE]])
	_slit(st, pa, xm * k, 5.2, 6.25, 2.36)


# An arrow slit in a face at u (outward along +u): a dark slot in a dressed surround.
static func _slit(st: SurfaceTool, pa: Dictionary, xl: float, y0: float, y1: float, u: float) -> void:
	_prism(st, pa, PackedVector2Array([Vector2(xl - 0.05, y0), Vector2(xl + 0.05, y0), Vector2(xl + 0.05, y1), Vector2(xl - 0.05, y1)]), u - 0.05, u + 0.012, K_DARK)
	for e: float in [-1.0, 1.0]:
		_prism(st, pa, PackedVector2Array([Vector2(xl + e * 0.05, y0 - 0.08), Vector2(xl + e * 0.2, y0 - 0.08), Vector2(xl + e * 0.2, y1 + 0.08), Vector2(xl + e * 0.05, y1 + 0.08)]), u - 0.05, u + 0.03, K_ONE)
	for yy: Array in [[y0 - 0.16, y0 - 0.08], [y1 + 0.08, y1 + 0.16]]:
		_prism(st, pa, PackedVector2Array([Vector2(xl - 0.2, yy[0]), Vector2(xl + 0.2, yy[0]), Vector2(xl + 0.2, yy[1]), Vector2(xl - 0.2, yy[1])]), u - 0.05, u + 0.03, K_ONE)


# Corbels under the walk's overhang on the town side, a metre apart.
static func _corbels(st: SurfaceTool, pa: Dictionary) -> void:
	var k: float = pa["k"]
	var len := 12.0 * k
	var n := int(floor(len / 1.0))
	for i in n:
		var xl := (i + 0.5) * len / n - len * 0.5
		var x := xl / k
		var off := (_hump(x) - 5.4) if pa.get("gate", false) else 0.0
		var sec := [[-1.78, 4.4, K_ONE], [-1.78, 5.03, K_ONE], [-2.32, 5.03, K_LONG], [-2.32, 4.82, K_LONG], [-2.12, 4.68, K_LONG],
			[-2.12, 4.55, K_LONG], [-1.95, 4.4, K_LONG]]
		for p: Array in sec:
			p[1] = float(p[1]) + off
		_sweep(st, pa, [[x - 0.17 / k, sec], [x + 0.17 / k, sec]])


# A gateway: the walk humps over a segmental arch, the front stands out between two corbelled turrets, closed oak
# doors on a paved threshold.
static func _gate(k: Dictionary, pa: Dictionary) -> void:
	var st := _s(k, "wall")
	var kk: float = pa["k"]
	var jx := JAMB / kk
	var hump := []
	var x := -4.2
	while x <= 4.2:
		hump.append(x)
		x += 0.25
	for e: float in [-1.0, 1.0]:
		for xl: float in [JAMB, 2.4, 1.8, 1.2, 0.6]:
			hump.append(e * xl / kk)
	hump.append(0.0)
	# above the springing: one body end to end, its underside the arch in the gateway
	var upper := []
	for xs: float in _xs(pa, -6.0, 6.0, hump + [-4.0, 4.0]):
		var yb := _arch(xs * kk) if absf(xs * kk) < JAMB else SPRING
		for inner: bool in ([false, true] if is_equal_approx(xs, -4.0) else ([true, false] if is_equal_approx(xs, 4.0) else [absf(xs) < 4.0])):
			var full := _section(pa, xs, inner)
			var sec := [[-1.8, yb, K_ASHLAR], [float(full[3][0]), yb, K_ASHLAR]]
			for i in range(4, 19):
				sec.append(full[i])
			upper.append([xs, sec])
	_sweep(st, pa, upper)
	# below it, the two sides of the gateway (their ends are its jambs)
	for e: float in [-1.0, 1.0]:
		var lower := []
		var xs_all: Array = _xs(pa, minf(e * 6.0, e * jx), maxf(e * 6.0, e * jx), [e * 4.0])
		for xs: float in xs_all:
			var on := [absf(xs) < 4.0]
			if is_equal_approx(absf(xs), 4.0):
				on = [false, true] if xs < 0.0 else [true, false]
			for inner: bool in on:
				var full := _section(pa, xs, inner)
				lower.append([xs, [full[0], full[1], full[2], full[3], [float(full[3][0]), SPRING, K_ONE], [-1.8, SPRING, K_ASHLAR], full[19], full[20]]])
		_sweep(st, pa, lower)
	# voussoirs round the arch, both faces, a keystone
	var r := _arch_r()
	var yc := CROWN - r
	var fs := asin(clampf((SPRING - yc) / r, -1.0, 1.0))
	var n := 13
	for face: float in [1.8 + FRONT, -1.8]:
		for i in n:
			var a0 := lerpf(fs, PI - fs, float(i) / n) + 0.004
			var a1 := lerpf(fs, PI - fs, float(i + 1) / n) - 0.004
			var dep := 0.62 if i == n / 2 else 0.48
			var r0 := r - (0.0 if i != n / 2 else 0.04)
			var pts := PackedVector2Array([Vector2(cos(a0), sin(a0)) * r0, Vector2(cos(a0), sin(a0)) * (r + dep), Vector2(cos(a1), sin(a1)) * (r + dep), Vector2(cos(a1), sin(a1)) * r0])
			for j in 4:
				pts[j] = Vector2(-pts[j].x, pts[j].y + yc)
			var pr := 0.07 if i == n / 2 else 0.04
			if face > 0.0:
				_prism(st, pa, pts, face - 0.06, face + pr, K_ONE)
			else:
				_prism(st, pa, pts, face - pr, face + 0.06, K_ONE)
	# the turrets either side over the arch
	for e: float in [-1.0, 1.0]:
		var tst := []
		for xs: float in _xs(pa, e * 1.4 / kk, e * 2.75 / kk, [e * 1.7 / kk, e * 2.1 / kk, e * 2.45 / kk]):
			var hx := _hump(xs)
			tst.append([xs, [[0.5, hx, K_ONE], [2.43, 5.75, K_ONE], [2.43, 5.95, K_LONG], [2.62, 5.95, K_LONG], [2.62, 6.15, K_LONG],
				[2.8, 6.15, K_LONG], [2.8, 6.35, K_LONG], [2.945, 6.35, K_ASHLAR], [2.945, 8.3, K_LONG], [2.85, 8.45, K_LONG],
				[0.6, 8.45, K_LONG], [0.5, 8.35, K_ASHLAR]]])
		# (stations in _xs's rising order for both turrets: reversed, the -x one was swept inside out, Dec 14)
		_sweep(st, pa, tst)
		_slit(st, pa, e * 2.075, 6.95, 7.9, 2.945)
	# the threshold: paving with a ramp each way
	var thr := []
	for xs: float in _xs(pa, -3.0 / kk, 3.0 / kk):
		thr.append([xs, [[-2.4, 0.0, K_ONE], [2.9, 0.0, K_LONG], [2.9, 0.03, K_PAVE], [1.6, 0.42, K_PAVE], [-1.5, 0.42, K_PAVE], [-2.4, 0.03, K_LONG]]])
	_sweep(st, pa, thr)
	_doors(k, pa)


# Two oak leaves closed in the gateway: upright planks cut under the arch, ledges on the town side, iron straps and
# ring handles on the outside.
static func _doors(k: Dictionary, pa: Dictionary) -> void:
	var wood := _s(k, "lumber!raw")
	var iron := _s(k, "iron")
	var ud := -0.15
	var o := _at(pa, 0.0, ud, 0.0)
	var t := (_at(pa, 0.01, ud, 0.0) - o).normalized()
	var u := (_at(pa, 0.0, ud + 0.01, 0.0) - o).normalized()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4021
	var w := 0.28
	for e: float in [-1.0, 1.0]:
		for i in 10:
			var xa := e * (0.006 + i * w)
			var xb := e * (0.006 + (i + 1) * w - 0.008)
			var y0 := 0.43
			var y1 := minf(_arch(xa), _arch(xb)) - 0.012
			var c := o + t * (xa + xb) * 0.5 + Vector3.UP * (y0 + y1) * 0.5
			var b := Basis(Vector3.UP, u, t)
			if b.determinant() < 0.0:
				b = Basis(Vector3.UP, -u, t)
			RM._board(wood, Transform3D(b, c), y1 - y0, absf(xb - xa), 0.07, OAK.darkened(rng.randf_range(-0.05, 0.12)), rng.randf() * 50.0)
		for yy: float in [1.0, 2.6, 4.0]:
			var c := o + t * e * 1.4 - u * 0.075 + Vector3.UP * yy
			var b := Basis(t, u, Vector3.UP)
			if b.determinant() < 0.0:
				b = Basis(t, -u, Vector3.UP)
			RM._board(wood, Transform3D(b, c), 2.6, 0.2, 0.08, OAK.darkened(0.15), rng.randf() * 50.0)
			P.hbox(iron, o + t * e * 1.38 + u * 0.042 + Vector3.UP * yy, Vector3(2.5, 0.08, 0.014), IRON, Basis(t, Vector3.UP, u))
			for s in 6:
				P.hbox(iron, o + t * e * (0.3 + s * 0.44) + u * 0.052 + Vector3.UP * yy, Vector3(0.03, 0.03, 0.01), IRON.lightened(0.08), Basis(t, Vector3.UP, u))
		var hc := o + t * e * 0.4 + u * 0.06 + Vector3.UP * 2.25
		var ring := []
		for j in 17:
			var a := TAU * j / 16.0
			ring.append(hc + t * cos(a) * 0.1 + Vector3.UP * (sin(a) * 0.1 - 0.1) + u * 0.02)
		P.tube(iron, ring, 0.013, IRON, 6)
		P.hbox(iron, hc + u * 0.0, Vector3(0.09, 0.09, 0.03), IRON, Basis(t, Vector3.UP, u))


# ---------------------------------------------------------------- fences

const FENCE_L := 3.464   # half a fence's length (they run along z)


# Boards and the like lie along a fence: a basis whose x is `len_axis`, z `wide_axis` and y the third, right-handed.
static func _basis(len_axis: Vector3, thick_axis: Vector3, wide_axis: Vector3) -> Basis:
	var b := Basis(len_axis, thick_axis, wide_axis)
	if b.determinant() < 0.0:
		b = Basis(len_axis, -thick_axis, wide_axis)
	return b


# A dry-stone field wall: two battered faces of flat stones in rough courses on a hearting of rubble, a through-stone
# now and then, and a cope of stones set on edge along the top. The gate: a plank gate hung between two piers.
static func _fence_stone(root: Node3D, id: String) -> void:
	var gate := id.ends_with("_gate")
	_place(root, id, func(k: Dictionary) -> void:
		var st := _s(k, "stone")
		var R = load("res://scripts/refined_rubble.gd")
		var rng := RandomNumberGenerator.new()
		rng.seed = 2207 + (5 if gate else 0)
		var pa := {"arc": false, "dz": 0.0, "swap": true, "k": 1.0, "sg": 1.0}
		var top := 1.27
		var foot := 0.42
		var head := 0.25
		var segs := [[-FENCE_L, -1.14], [1.14, FENCE_L]] if gate else [[-FENCE_L, FENCE_L]]
		for sg: Array in segs:
			var z0: float = sg[0]
			var z1: float = sg[1]
			_sweep(st, pa, [[z0, [[-foot, 0.0, 0.5], [foot, 0.0, 0.5], [head, top, 0.5], [-head, top, 0.5]]],
				[z1, [[-foot, 0.0, 0.5], [foot, 0.0, 0.5], [head, top, 0.5], [-head, top, 0.5]]]], true, true, Color(0.27, 0.26, 0.24))
			var batter := atan((foot - head) / top)
			for side: float in [-1.0, 1.0]:
				var y := 0.0
				var row := 0
				while y < top - 0.08:
					var h := rng.randf_range(0.13, 0.21) * (1.25 if row == 0 else 1.0)
					h = minf(h, top - y)
					var z := z0 + rng.randf_range(0.0, 0.2) * (row % 2)
					while z < z1 - 0.06:
						var ln := minf(rng.randf_range(0.24, 0.5), z1 - z)
						var through := side > 0.0 and absf(y + h * 0.5 - 0.68) < 0.12 and rng.randf() < 0.18
						var dep := 0.9 if through else rng.randf_range(0.22, 0.3)
						var xf := lerpf(foot, head, (y + h * 0.5) / top)
						var b := Basis(Vector3.FORWARD, side * batter) * Basis(Vector3.UP, rng.randf_range(-0.07, 0.07)) * Basis(Vector3.RIGHT, rng.randf_range(-0.05, 0.05))
						var c := Vector3(side * (xf - dep * 0.5 + (0.06 if through else 0.035)), y + h * 0.5, z + ln * 0.5)
						if through:
							c.x = 0.0
							dep = 2.0 * xf + 0.12
						var tone := Color(0.62, 0.6, 0.55).darkened(rng.randf_range(-0.06, 0.18))
						tone = tone.lerp(Color(0.6, 0.54, 0.44), rng.randf() * 0.4)
						R._stone(st, Transform3D(b, c), Vector3(dep, h - 0.012, ln - 0.02), Color(tone.r, tone.g, tone.b, 0.5), rng, 0.035, 0.015)
						z += ln
					y += h
					row += 1
			# the cope: stones on edge, leaning a little, their tops ragged
			var z := z0 + 0.04
			while z < z1 - 0.05:
				var t := minf(rng.randf_range(0.09, 0.15), z1 - z - 0.01)
				var hh := rng.randf_range(0.24, minf(0.34, 1.605 - top))
				var b := Basis(Vector3.RIGHT, rng.randf_range(-0.1, 0.1)) * Basis(Vector3.UP, rng.randf_range(-0.06, 0.06))
				var tone := Color(0.6, 0.58, 0.54).darkened(rng.randf_range(-0.04, 0.2))
				R._stone(st, Transform3D(b, Vector3(rng.randf_range(-0.02, 0.02), top + hh * 0.5 - 0.03, z + t * 0.5)), Vector3(rng.randf_range(0.5, 0.58), hh, t), Color(tone.r, tone.g, tone.b, 0.5), rng, 0.03, 0.01)
				z += t + 0.012
		if gate:
			for e: float in [-1.0, 1.0]:   # the piers: big squared stones
				var y := 0.0
				for i in 4:
					var h := [0.5, 0.42, 0.42, 0.34][i] as float
					var w := 0.62 - i * 0.03
					R._stone(st, Transform3D(Basis(Vector3.UP, rng.randf_range(-0.04, 0.04)), Vector3(0, y + h * 0.5, e * (1.14 + 0.2))), Vector3(w, h - 0.01, 0.42), Color(0.64, 0.62, 0.57, 0.5), rng, 0.025, 0.01)
					y += h
			_plank_gate(k, 1.12, 0.0, func(z: float) -> float: return 1.5 + 0.27 * cos(clampf(z / 1.12, -1.0, 1.0) * PI * 0.5), 0.07))
	_bounds(root, id)


# A gate of upright planks from z -half..half, x across it; top(z) its height. Ledges and a brace on the -x side,
# iron straps and a ring on the +x side.
static func _plank_gate(k: Dictionary, half: float, x: float, top: Callable, thick: float) -> void:
	var wood := _s(k, "lumber!raw")
	var iron := _s(k, "iron")
	var rng := RandomNumberGenerator.new()
	rng.seed = 911
	var n := int(round(half * 2.0 / 0.2))
	var w := half * 2.0 / n
	for i in n:
		var za := -half + i * w + 0.004
		var zb := -half + (i + 1) * w - 0.004
		var y0 := 0.06
		var y1: float = minf(top.call(za), top.call(zb))
		RM._board(wood, Transform3D(_basis(Vector3.UP, Vector3.RIGHT, Vector3.BACK), Vector3(x, (y0 + y1) * 0.5, (za + zb) * 0.5)), y1 - y0, zb - za, thick, OAK.lightened(0.05).darkened(rng.randf_range(-0.05, 0.12)), rng.randf() * 50.0)
	var ys := [0.42, 1.12]
	for yy: float in ys:
		RM._board(wood, Transform3D(_basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP), Vector3(x - thick * 0.5 - 0.03, yy, 0.0)), half * 2.0 - 0.06, 0.16, 0.06, OAK.darkened(0.12), rng.randf() * 50.0)
		P.hbox(iron, Vector3(x + thick * 0.5 + 0.006, yy, -half * 0.25), Vector3(0.012, 0.07, half * 1.5), IRON)
		for s in 5:
			P.hbox(iron, Vector3(x + thick * 0.5 + 0.014, yy, -half + 0.12 + s * half * 0.3), Vector3(0.008, 0.026, 0.026), IRON.lightened(0.08))
	var d := Vector3(0, ys[1] - ys[0] - 0.16, half * 2.0 - 0.2)
	RM._board(wood, Transform3D(_basis(d.normalized(), Vector3.RIGHT, Vector3.RIGHT.cross(d.normalized())), Vector3(x - thick * 0.5 - 0.03, (ys[0] + ys[1]) * 0.5, 0.0)), d.length() - 0.1, 0.14, 0.05, OAK.darkened(0.15), rng.randf() * 50.0)
	var hc := Vector3(x + thick * 0.5 + 0.02, 0.85, half * 0.72)
	var ring := []
	for j in 17:
		var a := TAU * j / 16.0
		ring.append(hc + Vector3(0.012, sin(a) * 0.06 - 0.06, cos(a) * 0.06))
	P.tube(iron, ring, 0.008, IRON, 6)


# A palisade: sharpened stakes, a few still in their bark, bound to two rails on the inside. The gate: two big posts
# and a leaf of staves with ledges and a brace behind, iron straps in front.
static func _fence_wood(root: Node3D, id: String) -> void:
	var gate := id.ends_with("_gate")
	_place(root, id, func(k: Dictionary) -> void:
		var T = load("res://scripts/refined_timber.gd")
		var wood := _s(k, "timber!raw")
		var rng := RandomNumberGenerator.new()
		rng.seed = 3301 + (7 if gate else 0)
		var stake := func(z: float, r: float, h: float, x: float) -> void:
			var bark := rng.randf() < 0.3
			var col := Color(0.42, 0.33, 0.24, 1.0) if bark else Color(0.56, 0.5, 0.43, 0.5)
			var lean := Vector3(rng.randf_range(-0.02, 0.02), 0, rng.randf_range(-0.03, 0.03))
			var b := Vector3(x, -0.06, z)
			var pts := [b, b + Vector3(0, h * 0.5, 0) + lean * 0.5, b + Vector3(0, h - 0.36, 0) + lean * (h - 0.36) / h, b + Vector3(0, h - 0.16, 0) + lean, b + Vector3(0, h + 0.06, 0) + lean]
			T.trunk(wood, pts, [r, r * 0.98, r * 0.95, r * 0.5, 0.0], col, rng.randf() * 50.0, 9, 0.0, 5, 0.06)   # (sharpened to a point: a 12 mm tip was an open ring, Dec 14)
		var rails := [0.78, 2.28]
		if gate:
			for e: float in [-1.0, 1.0]:
				stake.call(e * 1.22, 0.195, 3.83, 0.0)
				var z := e * 1.56
				while absf(z) < FENCE_L - 0.1:
					var r := rng.randf_range(0.13, 0.155)
					stake.call(z, r, rng.randf_range(2.95, 3.22), 0.0)
					z += e * rng.randf_range(0.3, 0.34)
			# the leaf: staves cut to an arch, on ledges
			var nst := 7
			for i in nst:
				var z := lerpf(-0.88, 0.88, float(i) / (nst - 1))
				stake.call(z, 0.125, 2.9 + 0.26 * cos(z / 0.95 * PI * 0.5), 0.0)
			var lum := _s(k, "lumber!raw")
			var iron := _s(k, "iron")
			for yy: float in [0.8, 2.3]:
				RM._board(lum, Transform3D(_basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP), Vector3(-0.17, yy, 0.0)), 2.06, 0.2, 0.07, OAK.darkened(0.1), rng.randf() * 50.0)
				P.hbox(iron, Vector3(0.132, yy, -0.25), Vector3(0.012, 0.08, 1.9), IRON)
				for s in 6:
					P.hbox(iron, Vector3(0.14, yy, -1.0 + s * 0.3), Vector3(0.01, 0.03, 0.03), IRON.lightened(0.08))
			var d := Vector3(0, 1.3, 1.7)
			RM._board(lum, Transform3D(_basis(d.normalized(), Vector3.RIGHT, Vector3.RIGHT.cross(d.normalized())), Vector3(-0.17, 1.55, 0.0)), d.length(), 0.17, 0.06, OAK.darkened(0.14), rng.randf() * 50.0)
			for e: float in [-1.0, 1.0]:   # rails each side, from inside the post out to the end
				for yy: float in rails:
					var pts := [Vector3(-0.23, yy, e * 1.2), Vector3(-0.23, yy, e * FENCE_L)]
					var last: Array = T.trunk(wood, pts, [0.07, 0.07], Color(0.5, 0.44, 0.37, 0.5), rng.randf() * 50.0, 8, 0.0, 5, 0.04)
					var first: Array = T.first_ring.duplicate()
					T.cap(wood, pts[1], Vector3(0, 0, e), last, Color(0.5, 0.44, 0.37), 3.0 + e)
					# (and where it goes into the post: the rail stands out past the post's side there, Dec 14)
					T.cap(wood, pts[0], Vector3(0, 0, -e), first, Color(0.5, 0.44, 0.37), 5.0 + e)
		else:
			var n := 21
			for i in n:
				var z := lerpf(-FENCE_L + 0.17, FENCE_L - 0.17, float(i) / (n - 1)) + rng.randf_range(-0.02, 0.02)
				stake.call(z, rng.randf_range(0.135, 0.16), rng.randf_range(2.98, 3.24), 0.0)
			for yy: float in rails:
				var pts := [Vector3(-0.23, yy, -FENCE_L), Vector3(-0.23, yy, FENCE_L)]
				var last: Array = T.trunk(wood, pts, [0.07, 0.07], Color(0.5, 0.44, 0.37, 0.5), rng.randf() * 50.0, 8, 0.0, 5, 0.04)
				var first: Array = T.first_ring.duplicate()
				T.cap(wood, pts[1], Vector3.BACK, last, Color(0.5, 0.44, 0.37), 3.0)
				T.cap(wood, pts[0], Vector3.FORWARD, first, Color(0.5, 0.44, 0.37), 4.0)
		)
	_bounds(root, id)


# ---------------------------------------------------------------- flags

# A banner on a turned pole. The cloth swings in the vertex shader, each flag in its own time (by where it stands),
# more the further out from the pole. UV: metres out from the pole, metres down from the top; UV2: (its length
# there, its depth).
const FLAG_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
varying vec2 m;
varying vec2 dims;
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float ph = o.x * 0.73 + o.z * 1.31;
	float d = UV.x;
	float k = smoothstep(0.0, 0.45, d);
	float a1 = TIME * 2.3 - d * 4.2 + ph;
	float a2 = TIME * 3.7 - d * 7.0 + UV.y * 2.5 + ph * 1.7;
	VERTEX.x += (sin(a1) * 0.05 + sin(a2) * 0.016) * k;
	VERTEX.y -= d * d * 0.025;
	float dw = (cos(a1) * -4.2 * 0.05 + cos(a2) * -7.0 * 0.016) * k;
	NORMAL = normalize(vec3(1.0, 0.0, dw));
	m = UV;
	dims = UV2;
}
void fragment() {
	vec3 base = COLOR.rgb;
	vec3 col = base;
	float px = max(fwidth(m.x), fwidth(m.y));
	// a band of a darker dye along the top and bottom and at the hoist, a pale disc with a ring round it
	float band = max(step(m.y, 0.055), step(dims.y - 0.055, m.y));
	band = max(band, step(m.x, 0.07));
	col = mix(col, base * 0.45, band * 0.85);
	vec2 dc = (m - vec2(0.5, dims.y * 0.5)) / 0.16;
	float r = length(dc);
	vec3 pale = mix(vec3(0.92, 0.88, 0.74), base, 0.15);
	col = mix(col, pale, 1.0 - smoothstep(0.62, 0.62 + px * 8.0, r));
	col = mix(col, pale, (1.0 - smoothstep(0.05, 0.05 + px * 8.0, abs(r - 0.9))));
	// the weave, the wear, a little grime toward the tail
	float fk = 1.0 - smoothstep(0.0015, 0.004, px);
	float weave = (sin(m.x * 1100.0) * sin(m.y * 1100.0)) * 0.5 + 0.5;
	col *= 0.95 + 0.07 * mix(0.5, weave, fk);
	col *= 0.9 + 0.14 * vn(m * 9.0);
	col *= 1.0 - 0.18 * smoothstep(0.7, 1.0, m.x / max(dims.x, 0.01)) * vn(m * 4.0 + 3.0);
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	BACKLIGHT = ALBEDO * 0.45;
	ROUGHNESS = 0.88;
	SPECULAR = 0.2;
}
"""
const FLAG_COLS := {
	"medieval/flag_blue": Color(0.16, 0.26, 0.56), "medieval/flag_green": Color(0.2, 0.42, 0.2),
	"medieval/flag_red": Color(0.64, 0.13, 0.1), "medieval/flag_yellow": Color(0.86, 0.66, 0.16),
}


static func _flag(root: Node3D, id: String) -> void:
	var fine = load("res://scripts/finish_banners.gd")
	if fine.live:
		fine.flag(root, id)
		_bounds(root, id)
		return
	var col: Color = FLAG_COLS[id]
	_place(root, "flagpole", func(k: Dictionary) -> void:
		var pole := _s(k, "pole")
		var wood := Color(0.48, 0.34, 0.22)
		P.lathe(pole, [[0.0, 0.0, wood.darkened(0.2)], [0.1, 0.0], [0.1, 0.04], [0.082, 0.1, wood], [0.066, 0.24], [0.056, 0.9], [0.05, 1.56],
			[0.056, 1.575], [0.056, 1.59], [0.03, 1.6], [0.04, 1.62], [0.045, 1.635], [0.036, 1.655], [0.0, 1.665]], Vector3(0, 0, 0.66), 12)
		var iron := _s(k, "iron")
		P.lathe(iron, [[0.084, 0.06, IRON], [0.088, 0.065], [0.088, 0.115], [0.084, 0.12]], Vector3(0, 0, 0.66), 14)
		P.lathe(iron, [[0.084, 0.12, IRON], [0.07, 0.12]], Vector3(0, 0, 0.66), 14)   # (the band's top stands off the tapering pole: closed in to it; its foot is buried)
		for y: float in [0.98, 1.27, 1.53]:
			var ring := []
			for j in 13:
				var a := TAU * j / 12.0
				ring.append(Vector3(cos(a) * 0.062, y, 0.66 + sin(a) * 0.062))
			P.tube(iron, ring, 0.008, IRON.lightened(0.1), 5))
	var key := "flagcloth_" + id
	if not _cache.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var top := 1.565
		var hgt := 0.65
		var len := 1.385
		var notch := 0.24
		var nx := 18
		var ny := 8
		var rows := []
		for j in ny + 1:
			var v := float(j) / ny
			var end := len - notch * (1.0 - absf(v * 2.0 - 1.0))
			var row := []
			for i in nx + 1:
				var d := end * float(i) / nx
				row.append([Vector3(0, top - v * hgt, 0.6 - d), Vector2(d, v * hgt), Vector2(end, hgt)])
			rows.append(row)
		for j in ny:
			for i in nx:
				for c: Array in [[j, i], [j, i + 1], [j + 1, i + 1], [j, i], [j + 1, i + 1], [j + 1, i]]:
					var e: Array = rows[c[0]][c[1]]
					st.set_color(col)
					st.set_normal(Vector3.RIGHT)
					st.set_uv(e[1])
					st.set_uv2(e[2])
					st.add_vertex(e[0])
		_cache[key] = st.commit()
	if not _mats.has("flag"):
		var sh := Shader.new()
		sh.code = FLAG_SHADER
		var sm := ShaderMaterial.new()
		sm.shader = sh
		_mats["flag"] = sm
	var mi := RM._put(root, _cache[key], _mats["flag"])
	mi.name = "Cloth"
	_bounds(root, id)


# ---------------------------------------------------------------- a stone pile

# Quarried blocks, three and two, as they came from the quarry: dressed, chisel-marked, an iron dog holding the
# top pair, a wooden wedge or two still in a joint.
static func _stone_pile(root: Node3D, id: String) -> void:
	_place(root, id, func(k: Dictionary) -> void:
		var st := _s(k, "wall")
		var rng := RandomNumberGenerator.new()
		rng.seed = 6113
		var pa := {"arc": false, "dz": 0.0, "k": 1.0, "sg": 1.0}
		var block := func(cx: float, y0: float, w: float, h: float, z0: float, z1: float) -> void:
			var c := 0.035
			var pts := PackedVector2Array([Vector2(cx - w * 0.5 + c, y0), Vector2(cx + w * 0.5 - c, y0), Vector2(cx + w * 0.5, y0 + c), Vector2(cx + w * 0.5, y0 + h - c),
				Vector2(cx + w * 0.5 - c, y0 + h), Vector2(cx - w * 0.5 + c, y0 + h), Vector2(cx - w * 0.5, y0 + h - c), Vector2(cx - w * 0.5, y0 + c)])
			var tone := Color(0.76, 0.74, 0.68).darkened(rng.randf_range(-0.03, 0.08))
			_prism(st, pa, pts, z0, z1, K_ONE, tone)
		for i in 3:
			var ln := rng.randf_range(1.96, 2.06)
			var zc := rng.randf_range(-0.03, 0.03)
			block.call(-0.835 + i * 0.835, 0.0, 0.815, 0.826, zc - ln * 0.5, zc + ln * 0.5)
		for i in 2:
			var ln := rng.randf_range(1.9, 1.98)
			var zc := rng.randf_range(-0.04, 0.04)
			block.call(-0.42 + i * 0.84, 0.828, 0.8, 0.82, zc - ln * 0.5, zc + ln * 0.5)
		var iron := _s(k, "iron")
		for z: float in [-0.55, 0.6]:
			P.hbox(iron, Vector3(0, 1.66, z), Vector3(0.36, 0.02, 0.05), IRON)
			for e: float in [-1.0, 1.0]:
				P.hbox(iron, Vector3(e * 0.17, 1.62, z), Vector3(0.025, 0.08, 0.05), IRON)
		var wood := _s(k, "lumber!raw")
		for w: Array in [[Vector3(-0.42, 0.83, 0.98), 0.1], [Vector3(0.418, 0.4, -1.0), -0.15]]:
			RM._board(wood, Transform3D(_basis(Vector3.FORWARD, Vector3.UP, Vector3.RIGHT).rotated(Vector3.RIGHT, w[1]), w[0]), 0.16, 0.07, 0.03, OAK.lightened(0.1), rng.randf() * 50.0))
	_bounds(root, id)


# ---------------------------------------------------------------- the old ladder

# A broad farm ladder in ladders.gd's way (its rails and wedged round rungs), at the old one's size.
static func _ladder(root: Node3D, id: String) -> void:
	var L = load("res://scripts/ladders.gd")
	_place(root, id, func(k: Dictionary) -> void:
		var wood := _s(k, "ladder")
		var oak := Color(0.5, 0.36, 0.22)
		for sx: float in [-1.0, 1.0]:
			var x := sx * 0.655
			L._post(wood, x - 0.036, x + 0.036, 0.055, 0.0, 0.0, 4.62, 0.0, oak.darkened(0.05 if sx > 0.0 else 0.0))
		var rung := oak.lightened(0.08)
		for i in 15:
			L._rung(wood, 0.6915, 0.15 + i * 0.3, 0.0, 0.024, rung.darkened(0.04 * (i % 3)))
		var iron := _s(k, "iron")
		for y: float in [0.05, 4.55]:
			for sx: float in [-1.0, 1.0]:
				P.hbox(iron, Vector3(sx * 0.655, y, 0.0), Vector3(0.082, 0.04, 0.12), IRON))
	_bounds(root, id)


# ---------------------------------------------------------------- water plants

const PAD_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	// UV.x: round the pad from one side of its notch (0..1), UV.y: out from its middle (0..1); COLOR the pad's green
	vec3 g = COLOR.rgb;
	float px = fwidth(UV.x) * 20.0 + fwidth(UV.y);
	float c = abs(fract(UV.x * 26.0) - 0.5) * 2.0;
	float vein = (1.0 - smoothstep(0.0, 0.14 + px * 3.0, c)) * smoothstep(0.06, 0.25, UV.y) * (1.0 - smoothstep(0.9, 1.0, UV.y));
	vein = max(vein, (1.0 - smoothstep(0.0, 0.03 + px, abs(UV.y - 0.5 * UV.y))) * 0.0);
	vec3 col = g * (0.85 + 0.25 * vn(lp.xz * 14.0)) * (0.9 + 0.18 * vn(lp.xz * 40.0));
	col = mix(col, g * 1.35 + vec3(0.03, 0.04, 0.0), vein * 0.5);
	col = mix(col, vec3(0.42, 0.2, 0.1), smoothstep(0.9, 0.99, UV.y) * 0.75);
	col = mix(col, col * vec3(1.2, 0.85, 0.6), smoothstep(0.6, 0.85, vn(lp.xz * 6.0 + 4.0)) * 0.4);
	if (!FRONT_FACING) { col = vec3(0.36, 0.13, 0.15) * (0.8 + 0.3 * vn(lp.xz * 20.0)); }
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = FRONT_FACING ? 0.32 : 0.8;
	SPECULAR = 0.55;
}
"""


# A lily pad of radius r round `at` (on the water), its notch toward `face` (an angle): a thin sheet a little cupped,
# its rim turned up.
static func _pad(st: SurfaceTool, at: Vector3, r: float, face: float, col: Color, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var gap := 0.2
	var na := 34
	var rings := [0.0, 0.2, 0.45, 0.7, 0.88, 0.97, 1.0]
	var pts := []
	var wob := []
	for i in na + 1:
		wob.append(1.0 + rng.randf_range(-0.025, 0.025))
	for j in rings.size():
		var row := []
		for i in na + 1:
			var a := face + gap + (TAU - 2.0 * gap) * float(i) / na
			var t: float = rings[j]
			var rr: float = r * t * (wob[i] if j > 0 else 1.0)
			var lift := 0.012 * t + (0.012 if j == rings.size() - 1 else 0.0) + 0.004 * sin(a * 3.0 + seed)
			row.append([at + Vector3(cos(a) * rr, lift, sin(a) * rr), Vector2(float(i) / na, t)])
		pts.append(row)
	for j in rings.size() - 1:
		for i in na:
			for c: Array in [[j, i], [j + 1, i], [j + 1, i + 1], [j, i], [j + 1, i + 1], [j, i + 1]]:
				var e: Array = pts[c[0]][c[1]]
				st.set_color(col)
				st.set_uv(e[1])
				st.add_vertex(e[0])


static func _lily(root: Node3D, id: String) -> void:
	var big := id.ends_with("_B")
	var key := "lily_" + id
	if not _cache.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var green := Color(0.22, 0.38, 0.13)
		if big:
			_pad(st, Vector3(0.08, 0.0, 0.05), 0.5, 2.3, green, 11)
			_pad(st, Vector3(-0.42, 0.006, -0.38), 0.19, 0.7, green.lightened(0.06), 12)
			_pad(st, Vector3(0.42, 0.012, -0.47), 0.13, 4.0, green.lightened(0.1), 13)
		else:
			_pad(st, Vector3(-0.04, 0.0, 0.04), 0.39, 0.9, green, 21)
			_pad(st, Vector3(0.3, 0.008, -0.31), 0.12, 3.4, green.lightened(0.08), 22)
		st.generate_normals()
		_cache[key] = st.commit()
	if not _mats.has("pad"):
		var sh := Shader.new()
		sh.code = PAD_SHADER
		var sm := ShaderMaterial.new()
		sm.shader = sh
		_mats["pad"] = sm
	var mi := RM._put(root, _cache[key], _mats["pad"])
	mi.name = "Pads"
	var Flora = load("res://scripts/flora.gd")
	var build := func(b) -> void:
		if big:
			# a flower open on the water: pointed petals in two rings, white flushing pink at the tips, a gold heart
			var at := Vector3(-0.3, 0.02, 0.3)
			for ring in 2:
				var n := 9
				for i in n:
					var a := TAU * (i + 0.5 * ring) / n
					var d := Vector3(cos(a), 0, sin(a))
					b.sway = 0.05
					b.leaf(at + d * 0.015, (d * (1.0 - ring * 0.45) + Vector3.UP * (0.3 + ring * 0.55)).normalized(), Vector3.UP, 0.11 - ring * 0.015, 0.045, 3, Color(0.97, 0.95, 0.92), Color(0.95, 0.66, 0.74), 2, -0.3, 0.3, 2)
			b.ball(at + Vector3(0, 0.022, 0), Vector3(0.028, 0.018, 0.028), Color(0.95, 0.72, 0.18), 8, 4, 6)
		else:
			# a bud still closed, held just above the water
			var at := Vector3(0.12, 0.0, -0.1)
			b.tube([at + Vector3(0, -0.02, 0), at + Vector3(0, 0.03, 0)], [0.008, 0.007], Color(0.26, 0.3, 0.12), 5, 8)
			b.ball(at + Vector3(0, 0.05, 0), Vector3(0.022, 0.032, 0.022), Color(0.4, 0.45, 0.2), 8, 5, 6, Color(0.92, 0.62, 0.7))
	Flora.add(root, "vc_" + id, build, "Flower")
	_bounds(root, id)


# Water plants: the broad-leaved one, and bulrushes with their brown heads among long blades.
static func _waterplant(root: Node3D, id: String) -> void:
	var Flora = load("res://scripts/flora.gd")
	var kind := id.right(1)
	Flora.add(root, "vc_" + id, func(b) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 5150 + kind.unicode_at(0)
		var green := Color(0.2, 0.38, 0.13)
		var pale := Color(0.4, 0.56, 0.22)
		var reach := Vector2(0.55, 0.6) if kind != "B" else Vector2(0.44, 0.28)
		# long blades from the crown, arching out
		var nb := 14 if kind != "A" else 6
		for i in nb:
			var a := TAU * i / nb + rng.randf_range(-0.3, 0.3)
			var d := Vector3(cos(a) * reach.x, 0, sin(a) * reach.y).normalized()
			var h := rng.randf_range(0.55, 1.05) if kind != "A" else rng.randf_range(0.55, 0.8)
			b.sway = 0.6
			b.leaf(Vector3(rng.randf_range(-0.04, 0.04), -0.02, rng.randf_range(-0.04, 0.04)), (Vector3.UP * 2.2 + d * 0.5).normalized(), d, h, 0.075, 1, green.darkened(0.1), pale, 6, rng.randf_range(0.7, 1.3), 0.35, 2)
		if kind != "B":
			# broad leaves held up on stalks, their tips turned down
			var nl := 8 if kind == "A" else 4
			for i in nl:
				var a := TAU * i / nl + rng.randf_range(-0.2, 0.2) + 0.3
				var d := Vector3(cos(a), 0, sin(a))
				var stalk := rng.randf_range(0.3, 0.52) * (1.0 if kind == "A" else 0.7)
				var top := d * rng.randf_range(0.12, 0.2) + Vector3.UP * stalk
				b.sway = 0.4
				b.tube([Vector3.ZERO, d * 0.04 + Vector3.UP * stalk * 0.6, top], [0.009, 0.008, 0.006], green.darkened(0.15), 5, 6, green)
				var ln := rng.randf_range(0.4, 0.52) if kind == "A" else rng.randf_range(0.32, 0.4)
				b.leaf(top, (d + Vector3.UP * 1.1).normalized(), (Vector3.UP - d * 0.6).normalized(), ln, ln * 0.55, 0, green, pale.darkened(0.1), 5, 1.1, 0.3, 2)
		if kind != "A":
			var heads := [[Vector3(0.02, 0, 0.0), 1.36]] if kind == "B" else [[Vector3(0.06, 0, 0.05), 1.33], [Vector3(-0.1, 0, -0.06), 1.12]]
			for hd: Array in heads:
				var base: Vector3 = hd[0]
				var h: float = hd[1]
				var lean := Vector3(rng.randf_range(-0.05, 0.05), 0, rng.randf_range(-0.04, 0.04))
				b.sway = 0.35
				b.tube([base, base + Vector3.UP * h * 0.5 + lean * 0.4, base + Vector3.UP * (h - 0.28) + lean], [0.014, 0.012, 0.01], green.darkened(0.1), 6, 6, green)
				var hc: Vector3 = base + Vector3.UP * (h - 0.15) + lean * 1.1
				b.ball(hc, Vector3(0.045, 0.14, 0.045), Color(0.3, 0.19, 0.1), 10, 6, 6, Color(0.36, 0.23, 0.12), Basis(), 0.0, 1.0, 0.04)
				b.tube([hc + Vector3.UP * 0.13, hc + Vector3.UP * 0.3 + lean * 0.2], [0.006, 0.002], Color(0.45, 0.42, 0.25), 5, 6))
	_bounds(root, id)
