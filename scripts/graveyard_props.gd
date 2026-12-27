# The graveyard's benches, coffins, shrines and candles, rebuilt by hand (Dec 9 night: the last KayKit pieces in the
# graveyard set). The second try: on Nov 28 the first hand-built graveyard "made each piece look way worse and
# rudimentary" next to KayKit (Sara), so these start from scratch, keep each KayKit piece's shape, size and read
# (the trestle bench, the six-sided coffin with its nails working loose, the skeleton in the open one, the pillar
# shrine with its niche and pyramid roof, the dark candle block, the fat church candles in their iron cups) and draw
# them in the materials the rebuilt graveyard already uses:
#   * stone: the gravestones' own limestone (flora_graves.gd's material and slab kit: bevelled, chipped, lichen,
#     moss, streaks), so a shrine stands beside a headstone as the same stone. Shafts are coursed blocks with real
#     joints; niches have round heads and a cross in relief;
#   * candles: wax in the lanterns' wax and flame (lanterns.gd SOLID): a melted hollow round a charred wick, a soft
#     rim run down on one side (the melted ones slump right over), fat runs of wax down the sides ending in beads,
#     a skirt of it where they stand on stone; lit, the wax glows near the top;
#   * timber: the shared wood grain (wood_grain.gd) in this file's own shader, weathered grey on top, grime and moss
#     low down; wrought iron (nails, handles, candle cups) is the lanterns' black iron;
#   * bone: the Demon Den's skull and skeleton (den_skull.gd, den_skeleton.gd), in the Den's own bone material.
#
# Same catalog sizes and footprints as the KayKit models (refined_models.build stands them on the ground, centred).
# E actions (prop_anims.gd): every candle-bearing piece is a "light". The root carries "flame_spots" (the light goes
# there); each candle's flame is a mesh marked "own_flame" (prop_animator shows and hides those instead of adding
# flame cards; its colour is kept off the animator's flame test, and its bounds are just the wick, so it never
# counts in the piece's size); the wax swaps "lit_mat" / "unlit_mat" so it glows round a burning wick. The decorated
# bench's lantern is lanterns.gd's own (Lanterns.put). Meshes are named after their bucket, the same on every copy.
# BUILDERS: catalog id -> static func name(root: Node3D, id: String). live: the switch for the whole file.
extends RefCounted

const K = preload("res://scripts/demon_den.gd")
const FlameFX = preload("res://scripts/flame_fx.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const Flora = preload("res://scripts/flora.gd")
const FG = preload("res://scripts/flora_graves.gd")
const WoodGrain = preload("res://scripts/wood_grain.gd")

static var live := true

const BUILDERS := {
	"halloween/candle": "_candle_prop",
	"halloween/candle_melted": "_candle_prop",
	"halloween/candle_thin": "_candle_prop",
	"halloween/candle_triple": "_candle_prop",
	"halloween/shrine": "_shrine",
	"halloween/shrine_candles": "_shrine_candles",
	"halloween/bench": "_bench",
	"halloween/bench_decorated": "_bench",
	"halloween/coffin": "_coffin",
	"halloween/coffin_decorated": "_coffin",
}

const WAX := Color(0.94, 0.91, 0.82)       # (old church candles: ivory, a little yellowed)
const WAX_OLD := Color(0.84, 0.8, 0.68)    # (the grimy foot of an old one)
const FLAME := Color(1.0, 1.0, 1.0)        # (the lanterns' flame shader colours it itself; white keeps it off the
                                           # animator's flame-colour test, which would lift it out as a "native" flame)
const W := Color(1, 1, 1)
const SHADE := Color(0.72, 0.72, 0.72)     # (iron: hollows)
const STONE_DARK := Color(0.42, 0.43, 0.45)
const OAK := Color(0.5, 0.4, 0.31)         # (the bench: old oak gone grey-brown)
const COFFIN := Color(0.4, 0.27, 0.19)     # (stained elm)
const VELVET := Color(0.33, 0.05, 0.075)

static var _cache := {}


static func _rng(id: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash(id) & 0x7fffffff
	return r


# ---------------------------------------------------------------- putting a piece together

# Builds `id` once (make(k) fills the buckets of k and returns its flame spots), then adds one MeshInstance per
# bucket to root, each named after its bucket and dressed in its material. A bucket "skel_x" is bone drawn at life
# size and moved into place by k["@skel"] (the coffin's skeleton).
static func _make(root: Node3D, id: String, make: Callable) -> void:
	if not _cache.has(id):
		var k := {}
		var spots: Array = make.call(k)
		var meshes := {}
		var names: Array = k.keys()
		names.sort()
		for b: String in names:
			if b.begins_with("@"):
				continue
			if k[b] is Flora.Bag:
				meshes[b] = (k[b] as Flora.Bag).mesh()
				continue
			var mesh := ArrayMesh.new()
			var st: SurfaceTool = k[b] if k[b] is SurfaceTool else null   # (or a mesh's arrays: the skeleton's)
			if st != null:
				st.index()
				st.generate_normals()
			if b.begins_with("skel_"):
				var arr: Array = k[b]
				var xf: Transform3D = k["@skel"]
				var vv: PackedVector3Array = (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()   # (the bones keep theirs: `sleeper`)
				var nn: PackedVector3Array = (arr[Mesh.ARRAY_NORMAL] as PackedVector3Array).duplicate()
				for i in vv.size():
					vv[i] = xf * vv[i]
					nn[i] = (xf.basis * nn[i]).normalized()
				arr[Mesh.ARRAY_VERTEX] = vv
				arr[Mesh.ARRAY_NORMAL] = nn
				mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			else:
				st.commit(mesh)
			if mesh.get_surface_count() == 0:
				continue
			if b == "flame":   # (its bounds: the wicks only, so a flame never makes the piece taller)
				var wb := AABB()
				for i in spots.size():
					wb = AABB(spots[i], Vector3.ZERO) if i == 0 else wb.expand(spots[i])
				mesh.custom_aabb = wb.grow(0.002)
			meshes[b] = mesh
		_cache[id] = [meshes, spots]
	var made: Array = _cache[id]
	var L: GDScript = load("res://scripts/lanterns.gd")
	for b: String in made[0]:
		var mi := MeshInstance3D.new()
		mi.name = b.capitalize().replace(" ", "")
		mi.mesh = made[0][b]
		root.add_child(mi)
		match b:
			"wax":
				mi.material_override = L.solid_mat("wax")
				mi.set_meta("lit_mat", L.solid_mat("wax_lit"))
				mi.set_meta("unlit_mat", L.solid_mat("wax"))
				mi.set_meta("extra", true)
				mi.set_meta("no_grime", true)
			"flame":
				mi.material_override = FlameFX.material("candle")
				FlameFX.dress(mi)
				mi.set_meta("own_flame", true)
				mi.set_meta("no_collide", true)
				mi.set_meta("extra", true)
				mi.set_meta("no_grime", true)
				mi.visible = false
			"soot":
				mi.material_override = L.solid_mat("soot")
				mi.set_meta("no_collide", true)
			"iron":
				mi.material_override = L.metal_mat(0)
			"stone":
				mi.material_override = FG.material()
			"bone", "tooth", "skel_bone", "skel_tooth":
				mi.material_override = K.part_material(b.trim_prefix("skel_"), false)
			_:
				mi.material_override = material(b)
	if not (made[1] as Array).is_empty():
		root.set_meta("flame_spots", (made[1] as Array).duplicate())


# ---------------------------------------------------------------- materials (this file's own: timber, velvet)

const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform int mode = 0;   // 0 timber (UV: metres along the grain, across it), 1 velvet
uniform float wood_age = 0.75;
varying vec3 lp;
uniform bool still = true;   // false: a prop, which moves about: its pattern is its kind's, not its place's (stay_put.gd)
uniform vec3 own_seed = vec3(0.0);
varying vec3 wn;
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() {
	lp = VERTEX;
	wn = NORMAL;
}
void fragment() {
	vec3 col = COLOR.rgb;
	float rough = 0.8;
	float spec = 0.35;
	float height = 0.0;
	vec3 seed = still ? MODEL_MATRIX[3].xyz : own_seed;
	if (mode == 0) {
		// old timber: the shared grain along each board, silvered by the weather on what faces up and at the
		// arrises, darker with grime low down and in the joints (the vertex colour's alpha: 1 open, less tucked in),
		// a green stain of algae and moss creeping up from the ground
		vec3 wg = wood_grain(UV + vec2(seed.x * 1.7 + seed.z * 0.9, 0.0), wood_age);
		col *= wg.x;
		height = wg.y;
		rough = wg.z;
		float up = clamp(normalize(wn).y, 0.0, 1.0);
		float weather = clamp(smoothstep(0.35, 0.8, n3(lp * 6.0 + seed) * 0.6 + n3(lp * 27.0) * 0.4) * (0.45 + 0.55 * up), 0.0, 1.0);
		vec3 grey = vec3(dot(col, vec3(0.3, 0.45, 0.25))) * vec3(1.06, 1.03, 0.97) * 1.2;
		col = mix(col, grey, weather * 0.5 * wood_age);
		col *= mix(0.5, 1.0, COLOR.a);
		float green = smoothstep(0.22, 0.0, lp.y) * smoothstep(0.42, 0.75, n3(lp * 11.0 + seed * 0.3) * 0.7 + n3(lp * 43.0) * 0.3);
		col = mix(col, vec3(0.2, 0.26, 0.09) * (0.8 + 0.4 * n3(lp * 160.0)), green * 0.75 * wood_age);
		float lich = smoothstep(0.83, 0.9, n3(lp * 19.0 + seed * 1.3)) * up;
		col = mix(col, vec3(0.5, 0.53, 0.44), lich * 0.35);
		height += lich * 0.0006 + green * n3(lp * 200.0) * 0.001;
	} else {
		// velvet, old and faded: dark in the folds, a soft sheen at a glancing angle, a fine crushed pile,
		// worn pale and dusty on the high spots
		vec3 nn = normalize(NORMAL);
		float facing = clamp(dot(nn, normalize(VIEW)), 0.0, 1.0);
		float pile = n3(lp * 700.0);
		float crush = n3(lp * 24.0);
		col *= 0.78 + 0.12 * pile + 0.18 * crush;
		col += col * 1.3 * pow(1.0 - facing, 2.2);
		col *= mix(0.4, 1.0, COLOR.a);
		col = mix(col, vec3(0.42, 0.36, 0.33), smoothstep(0.6, 0.9, n3(lp * 9.0 + 3.0)) * 0.35);
		rough = 0.95;
		spec = 0.18;
		height = pile * 0.0002 + crush * 0.0004;
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.04, 1.0);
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
		vec3 bent = abs(det) * NORMAL - grad;
		NORMAL = dot(bent, bent) > 0.0 ? normalize(bent) : NORMAL;
	}
}
"""
const MODES := {"wood": 0, "cloth": 1}
static var _shader: Shader
static var _mats := {}


# This file's own materials, one per bucket: material("wood"), material("cloth"). Cached, no per-instance values.
static func material(bucket: String) -> ShaderMaterial:
	if not _mats.has(bucket):
		if _shader == null:
			_shader = load("res://scripts/shader_ahead.gd").of(SHADER.replace("void fragment() {", WoodGrain.GLSL + "\nvoid fragment() {"))
		var m := ShaderMaterial.new()
		m.shader = _shader
		m.set_shader_parameter("mode", MODES.get(bucket, 0))
		_mats[bucket] = m
	return _mats[bucket]


# ---------------------------------------------------------------- the timber kit

# UV for the grain shader: x along the grain `g`, y across it, from where the corner is.
static func _wuv(p: Vector3, g: Vector3, off: Vector2) -> Vector2:
	var h1 := g.cross(Vector3.UP if absf(g.y) < 0.9 else Vector3.RIGHT).normalized()
	var h2 := g.cross(h1)
	return Vector2(p.dot(g), p.dot(h1) + p.dot(h2) * 0.7) + off


# A quad of timber facing `out`, grain along g.
static func _wq(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, out: Vector3, g: Vector3, off: Vector2) -> void:
	K._t(st, a, b, c, col, out, _wuv(a, g, off), _wuv(b, g, off), _wuv(c, g, off))
	K._t(st, a, c, d, col, out, _wuv(a, g, off), _wuv(c, g, off), _wuv(d, g, off))


static func _off(seed: float) -> Vector2:
	return Vector2(fmod(absf(seed) * 13.7, 40.0), fmod(absf(seed) * 3.1, 3.0))


# A board or beam: centre c, `ax` along it (len), `aw` across (w), `an` the way its face looks (t thick); its long
# edges eased by e. Faces that look down are grimy (alpha). Each face is its own smoothing group (crisp arrises).
static func _board(st: SurfaceTool, c: Vector3, ax: Vector3, aw: Vector3, an: Vector3, len: float, w: float, t: float, col: Color, seed: float, e := 0.007) -> void:
	var sec := [Vector2(w * 0.5, -t * 0.5 + e), Vector2(w * 0.5, t * 0.5 - e), Vector2(w * 0.5 - e, t * 0.5), Vector2(-w * 0.5 + e, t * 0.5),
			Vector2(-w * 0.5, t * 0.5 - e), Vector2(-w * 0.5, -t * 0.5 + e), Vector2(-w * 0.5 + e, -t * 0.5), Vector2(w * 0.5 - e, -t * 0.5)]
	var off := _off(seed)
	var a0 := c - ax * len * 0.5
	var a1 := c + ax * len * 0.5
	for i in 8:
		var p: Vector2 = sec[i]
		var q: Vector2 = sec[(i + 1) % 8]
		var pa := aw * p.x + an * p.y
		var qa := aw * q.x + an * q.y
		var out := (pa + qa).normalized()
		var cc := col
		cc.a = 0.55 if out.y < -0.5 else (0.8 if out.y < 0.3 else 1.0)
		K._grp(st)
		_wq(st, a0 + pa, a1 + pa, a1 + qa, a0 + qa, cc, out, ax, off)
	for s: float in [-1.0, 1.0]:   # end grain: darker
		var o := c + ax * len * 0.5 * s
		K._grp(st)
		var ec := col.darkened(0.25)
		ec.a = 0.8
		for i in range(1, 7):
			var p0: Vector2 = sec[0]
			var p1: Vector2 = sec[i]
			var p2: Vector2 = sec[i + 1]
			K._t(st, o + aw * p0.x + an * p0.y, o + aw * p1.x + an * p1.y, o + aw * p2.x + an * p2.y, ec, ax * s,
					Vector2(p0.x * 3.0, p0.y * 9.0) + off, Vector2(p1.x * 3.0, p1.y * 9.0) + off, Vector2(p2.x * 3.0, p2.y * 9.0) + off)


# A slab of timber cut to an outline (u, v) in the plane of U and V, `t` thick along N from `o` (its back face at o).
# Grain along g. Front and back flat, edges square.
static func _cut(st: SurfaceTool, pts: Array, o: Vector3, U: Vector3, V: Vector3, N: Vector3, t: float, col: Color, g: Vector3, seed: float) -> void:
	var off := _off(seed)
	var tris := Geometry2D.triangulate_polygon(PackedVector2Array(pts))
	for s in 2:
		var z := t if s == 1 else 0.0
		var out := N if s == 1 else -N
		K._grp(st)
		for i in range(0, tris.size(), 3):
			var a: Vector2 = pts[tris[i]]
			var b: Vector2 = pts[tris[i + 1]]
			var c: Vector2 = pts[tris[i + 2]]
			var pa := o + U * a.x + V * a.y + N * z
			var pb := o + U * b.x + V * b.y + N * z
			var pc := o + U * c.x + V * c.y + N * z
			K._t(st, pa, pb, pc, col, out, _wuv(pa, g, off), _wuv(pb, g, off), _wuv(pc, g, off))
	var m := pts.size()
	var ctr := Vector2.ZERO
	for p: Vector2 in pts:
		ctr += p
	ctr /= m
	for i in m:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % m]
		var e := (b - a).normalized()
		var n2 := Vector2(e.y, -e.x)
		if n2.dot((a + b) * 0.5 - ctr) < 0.0:
			n2 = -n2
		var out := (U * n2.x + V * n2.y).normalized()
		var cc := col
		cc.a = 0.55 if out.y < -0.5 else 0.85
		var pa := o + U * a.x + V * a.y
		var pb := o + U * b.x + V * b.y
		K._grp(st)
		_wq(st, pa, pb, pb + N * t, pa + N * t, cc, out, g, off)


# An outline (x, z, convex) moved out by d (in, if d is negative), each corner along its mitre.
static func _grow(pts: Array, d: float) -> Array:
	var m := pts.size()
	var ctr := Vector2.ZERO
	for p: Vector2 in pts:
		ctr += p
	ctr /= m
	var nrm := []
	for i in m:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % m]
		var e := (b - a).normalized()
		var n2 := Vector2(e.y, -e.x)
		if n2.dot((a + b) * 0.5 - ctr) < 0.0:
			n2 = -n2
		nrm.append(n2)
	var out := []
	for i in m:
		var n0: Vector2 = nrm[(i - 1 + m) % m]
		var n1: Vector2 = nrm[i]
		var mit := (n0 + n1).normalized()
		out.append((pts[i] as Vector2) + mit * d / maxf(mit.dot(n1), 0.3))
	return out


static func _v3(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


# A flat-topped slab to an outline (x, z): sides from y0 up to y1 - ch, then a chamfer in to the top. Grain along g.
static func _plate(st: SurfaceTool, pts: Array, y0: float, y1: float, ch: float, col: Color, g: Vector3, seed: float, bottom := false) -> void:
	var off := _off(seed)
	var inn := _grow(pts, -ch)
	var m := pts.size()
	var ctr := Vector3.ZERO
	for p: Vector2 in inn:
		ctr += _v3(p, y1)
	ctr /= m
	K._grp(st)
	for i in m:
		var a := _v3(inn[i], y1)
		var b := _v3(inn[(i + 1) % m], y1)
		K._t(st, ctr, a, b, col, Vector3.UP, _wuv(ctr, g, off), _wuv(a, g, off), _wuv(b, g, off))
	for i in m:
		var j := (i + 1) % m
		var out := _v3(((pts[i] as Vector2) + (pts[j] as Vector2)) * 0.5 - Vector2(ctr.x, ctr.z), 0.0).normalized()
		if ch > 0.0:
			K._grp(st)
			_wq(st, _v3(pts[i], y1 - ch), _v3(pts[j], y1 - ch), _v3(inn[j], y1), _v3(inn[i], y1), col, (out + Vector3.UP).normalized(), g, off)
		K._grp(st)
		var cc := col
		cc.a = 0.8
		_wq(st, _v3(pts[i], y0), _v3(pts[j], y0), _v3(pts[j], y1 - ch), _v3(pts[i], y1 - ch), cc, out, g, off)
	if bottom:
		K._grp(st)
		var bc := col
		bc.a = 0.5
		for i in range(1, m - 1):
			K._t(st, _v3(pts[0], y0), _v3(pts[i], y0), _v3(pts[i + 1], y0), bc, Vector3.DOWN)


# A course of boards round an outline (x, z): each side a board th thick from y0 to y1, mitred at the corners, its
# outer arrises eased by e (so courses read as separate boards). `inner`: draw its inside face too.
static func _course(st: SurfaceTool, pts: Array, y0: float, y1: float, th: float, col: Color, seed: float, e := 0.008, inner := true) -> void:
	var m := pts.size()
	var ins := _grow(pts, -th)
	var ine := _grow(pts, -e)
	for i in m:
		var j := (i + 1) % m
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[j]
		var g := _v3(b - a, 0.0).normalized()
		var out := Vector3(g.z, 0, -g.x)
		var mid := (a + b) * 0.5
		var into := _v3((ins[i] as Vector2 + ins[j] as Vector2) * 0.5 - mid, 0.0)
		if out.dot(into) > 0.0:
			out = -out
		var off := _off(seed + i * 7.3)
		var c := col.darkened(0.06 * float((i * 5 + int(seed)) % 3))
		K._grp(st)
		_wq(st, _v3(a, y0 + e), _v3(b, y0 + e), _v3(b, y1 - e), _v3(a, y1 - e), c, out, g, off)
		K._grp(st)
		_wq(st, _v3(a, y1 - e), _v3(b, y1 - e), _v3(ine[j], y1), _v3(ine[i], y1), c, (out + Vector3.UP).normalized(), g, off)
		K._grp(st)
		var cl := c
		cl.a = 0.6
		_wq(st, _v3(ine[i], y0), _v3(ine[j], y0), _v3(b, y0 + e), _v3(a, y0 + e), cl, (out - Vector3.UP).normalized(), g, off)
		K._grp(st)
		_wq(st, _v3(ine[i], y1), _v3(ine[j], y1), _v3(ins[j], y1), _v3(ins[i], y1), c, Vector3.UP, g, off)
		K._grp(st)
		_wq(st, _v3(ins[i], y0), _v3(ins[j], y0), _v3(ine[j], y0), _v3(ine[i], y0), cl, Vector3.DOWN, g, off)
		if inner:
			K._grp(st)
			var ci := c
			ci.a = 0.7
			_wq(st, _v3(ins[i], y0), _v3(ins[j], y0), _v3(ins[j], y1), _v3(ins[i], y1), ci, -out, g, off)


# ---------------------------------------------------------------- iron bits

# A wrought nail: a square shank from `foot` up along `dir` (its exposed length), a hammered round head on top.
static func _nail(st: SurfaceTool, foot: Vector3, dir: Vector3, len: float, s := 1.0, bend := Vector3.ZERO) -> void:
	var pts := [foot - dir * 0.01, foot + dir * len * 0.5 + bend * 0.4, foot + dir * len + bend]
	if len > 0.002:
		K._sweep(st, pts, [0.0055 * s, 0.006 * s, 0.0068 * s], 4, SHADE, {"hard": true, "twist": 0.0})
	var top: Vector3 = pts[2]
	var d := (top - (pts[1] as Vector3)).normalized() if len > 0.002 else dir
	var bas := Basis(d.cross(Vector3.FORWARD if absf(d.z) < 0.9 else Vector3.RIGHT).normalized(), d, Vector3.ZERO)
	bas.z = bas.x.cross(bas.y).normalized()
	K._lathe(st, [[0.0, -0.001], [0.019 * s, 0.0], [0.021 * s, 0.004 * s], [0.016 * s, 0.009 * s], [0.0, 0.011 * s]], top, 10, W, bas)


# ---------------------------------------------------------------- candles

# A church candle standing on `foot`, h tall to its rim, r its radius; `melt` 0..1 how far gone (more runs, a
# deeper hollow, its top slumped down one side); `pool`: a skirt of wax round its foot (standing on stone).
# Returns where its flame sits (the top of the wick).
static func _candle(k: Dictionary, foot: Vector3, h: float, r: float, seed: float, melt := 0.3, pool := 0.0) -> Vector3:
	var wax := K._st(k, "wax")
	var n := clampi(P.sides(r) + 4, 14, 30)
	var lean := Vector3(sin(seed * 2.1), 0, cos(seed * 1.3)) * r * 0.06
	var low_a := seed * 1.7   # (which way it has run down)
	var tilt := r * 0.9 * melt * melt   # (how far the top has slumped on that side)
	var secf := func(a: float, u: float) -> float:
		return 1.0 + 0.022 * sin(a * 3.0 + seed * 5.0 + u * 4.0) + 0.012 * sin(a * 7.0 - seed) + 0.05 * u * u * maxf(0.0, cos(a - low_a))
	var drop := func(a: float) -> float:
		return tilt * (0.5 + 0.5 * cos(a - low_a)) + r * (0.05 + 0.35 * melt) * pow(maxf(0.0, cos(a - low_a)), 4.0) + r * 0.025 * sin(a * 4.0 + seed)
	var at := func(a: float, u: float, out := 0.0) -> Vector3:
		var d := Vector3(cos(a), 0, sin(a))
		return foot + lean * u * u + d * (r * float(secf.call(a, u)) + out) + Vector3(0, h * u - float(drop.call(a)) * pow(u, 7.0), 0)
	# the body: a little uneven round, swelling where the wax ran down, grimier low down, its top slumped
	var rows := 12
	var grid := []
	for i in rows + 1:
		var u := float(i) / rows
		var row := []
		for j in n:
			row.append(at.call(TAU * j / n, u))
		grid.append(row)
	K._grp(wax)
	for i in rows:
		var u0 := float(i) / rows
		var u1 := float(i + 1) / rows
		var c0 := WAX_OLD.lerp(WAX, smoothstep(0.0, 0.45, u0))
		var c1 := WAX_OLD.lerp(WAX, smoothstep(0.0, 0.45, u1))
		c0.a = u0
		c1.a = u1
		for j in n:
			var j1 := (j + 1) % n
			var a: Vector3 = grid[i][j]
			var b: Vector3 = grid[i][j1]
			var c: Vector3 = grid[i + 1][j1]
			var d: Vector3 = grid[i + 1][j]
			var out := (a + c) * 0.5 - (foot + Vector3(0, (a.y + c.y) * 0.5 - foot.y, 0))
			K._t(wax, a, b, c, c0, out, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, c0, c1)
			K._t(wax, a, c, d, c0, out, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, c1, c1)
	# the top: a soft raised rim (lower where it ran over), a hollow inside round the wick
	var mean := 0.0
	for j in n:
		mean += float(drop.call(TAU * j / n))
	mean /= n
	var dish := r * (0.1 + 0.16 * melt)
	var centre: Vector3 = foot + lean + Vector3(0, h - mean - dish - tilt * 0.3, 0)
	var lit := Color(WAX.r, WAX.g, WAX.b, 1.0)
	K._grp(wax)
	for j in n:
		var j1 := (j + 1) % n
		var ring := []
		for jj: int in [j, j1]:
			var a := TAU * jj / n
			var t: Vector3 = grid[rows][jj]
			var d := Vector3(cos(a), 0, sin(a))
			var low := maxf(0.0, cos(a - low_a))
			var rim := t + d * -r * 0.09 + Vector3(0, r * 0.05 * (1.0 - low), 0)
			var mid: Vector3 = rim.lerp(centre, 0.45) + Vector3(0, r * 0.01, 0)
			ring.append([t, rim, mid, rim.lerp(centre, 0.8)])
		for q in 3:
			K._q(wax, ring[0][q], ring[1][q], ring[1][q + 1], ring[0][q + 1], lit, Vector3.UP)
		K._t(wax, ring[0][3], ring[1][3], centre, lit, Vector3.UP)
	# wax run over the rim and down the side: fat runs half sunk in the body, each ending in a bead, most of
	# them on the side it ran down
	var rng := RandomNumberGenerator.new()
	rng.seed = int(seed * 1000.0) + 7
	var runs := 3 + int(melt * 5.0)
	for j in runs:
		var a := low_a + rng.randf_range(-1.1, 1.1) * (0.7 + melt * 0.6)
		if j == runs - 1:
			a = low_a + PI + rng.randf_range(-1.0, 1.0)   # (one round the far side)
		var near := maxf(0.0, cos(a - low_a))
		var len := rng.randf_range(0.1, 0.28 + 0.4 * melt) * (1.0 + 0.6 * near)
		var w := r * rng.randf_range(0.09, 0.14) * (1.0 + 0.3 * melt)
		var pts := []
		var rr := []
		var top_u := 1.0 - float(drop.call(a)) / h - 0.004 / h
		for q: Array in [[0.0, 0.55], [0.12, 0.85], [0.45, 0.8], [0.75, 0.92], [0.9, 1.3], [1.0, 0.75]]:
			var t: float = q[0]
			var u := clampf(top_u - len * t, 0.02, 1.0)
			pts.append(at.call(a, u, w * 0.3))
			rr.append(w * float(q[1]))
		pts[0] = (pts[0] as Vector3) + Vector3(0, w * 0.4, 0) - Vector3(cos(a), 0, sin(a)) * w * 0.5
		var uu := clampf(top_u - len, 0.0, 1.0)
		K._sweep(wax, pts, rr, 7, WAX, {"side": Vector3(-sin(a), 0, cos(a)), "squash": Vector2(1.35, 0.7),
				"col": func(t: float) -> Color: return Color(WAX.r, WAX.g, WAX.b, lerpf(1.0, uu, t))})
	# a skirt of wax where it stands (on stone)
	if pool > 0.0:
		var pr := r * (1.25 + 0.35 * melt) * pool
		var m := clampi(P.sides(pr) + 4, 16, 32)
		K._grp(wax)
		var skirt := Color(WAX_OLD.r, WAX_OLD.g, WAX_OLD.b, 0.05)
		var rims := []
		for j in m:
			var a := TAU * j / m
			var g := 1.0 + 0.14 * sin(a * 3.0 + seed * 2.0) + 0.07 * sin(a * 7.0 + seed)
			var d := Vector3(cos(a), 0, sin(a))
			rims.append([foot + d * pr * g + Vector3(0, -0.003, 0), foot + d * lerpf(pr * g, r, 0.4) + Vector3(0, r * 0.07, 0), foot + d * r * 0.97 + Vector3(0, r * 0.22, 0)])
		for j in m:
			var j1 := (j + 1) % m
			for q in 2:
				K._q(wax, rims[j][q], rims[j1][q], rims[j1][q + 1], rims[j][q + 1], skirt, (rims[j][q] as Vector3) - foot + Vector3(0, r, 0))
	# the wick: charred, curled over at its tip
	var ws := clampf(r / 0.045, 1.0, 2.0)
	var wick := centre + Vector3(0, -0.006, 0)
	var tip := wick + Vector3(0.006 * ws, 0.03 * ws, 0.002)
	K._sweep(K._st(k, "soot"), [wick + Vector3(0, -0.012, 0), wick + Vector3(0, 0.016 * ws, 0), wick + Vector3(0.002 * ws, 0.026 * ws, 0), tip], [0.0034 * ws, 0.003 * ws, 0.0026 * ws, 0.0018 * ws], 6, W)
	# the flame (its own mesh: shown when lit)
	var fs := 0.75 + 0.35 * ws
	# the shared flame (flame_fx.gd, Dec 14): a card that turns to the camera, drawn by its shader
	FlameFX.add(K._st(k, "flame"), wick + Vector3(0, 0.004 * fs, 0), 0.085 * fs, 0.012 * fs, {"seed": fposmod(centre.x * 7.3 + centre.z * 3.1, 1.0)})
	return tip


# A wrought-iron cup a candle stands in: a flange on the ground, a short socket with a rolled lip. Returns the
# height the candle stands at inside it.
static func _cup(k: Dictionary, foot: Vector3, r: float, h: float) -> float:
	var st := K._st(k, "iron")
	var n := clampi(P.sides(r * 1.3) + 4, 16, 32)
	K._lathe(st, [[0.0, 0.0], [r * 1.28, 0.0, true], [r * 1.3, 0.008], [r * 1.22, 0.014, true], [r * 1.1, 0.02], [r * 1.08, h * 0.5],
			[r * 1.12, h - 0.008, true], [r * 1.16, h - 0.002], [r * 1.12, h + 0.004], [r * 1.04, h], [r * 1.02, h - 0.01]], foot, n, W)
	return h - 0.02


static func _candle_prop(root: Node3D, id: String) -> void:
	_make(root, id, func(k: Dictionary) -> Array:
		if id == "halloween/candle":
			var y := _cup(k, Vector3.ZERO, 0.087, 0.07)
			return [_candle(k, Vector3(0, y, 0), 0.5, 0.087, 1.3, 0.3)]
		if id == "halloween/candle_melted":
			var y := _cup(k, Vector3.ZERO, 0.087, 0.07)
			return [_candle(k, Vector3(0, y, 0), 0.42, 0.087, 2.2, 1.0)]
		if id == "halloween/candle_thin":
			var y := _cup(k, Vector3.ZERO, 0.05, 0.065)
			return [_candle(k, Vector3(0, y, 0), 0.5, 0.05, 3.1, 0.25)]
		var spots := []
		for c: Array in [[Vector3(-0.088, 0, 0.025), 0.072, 0.37, 4.0, 0.95], [Vector3(0.08, 0, -0.045), 0.055, 0.5, 5.2, 0.2], [Vector3(0.07, 0, 0.075), 0.05, 0.3, 6.4, 0.5]]:
			var y := _cup(k, c[0], c[1], 0.06)
			spots.append(_candle(k, (c[0] as Vector3) + Vector3(0, y, 0), c[2], c[1], c[3], c[4]))
		return spots)


# ---------------------------------------------------------------- stone (the gravestones' kit)

# A box of stone, its middle at c, size s, bevelled; its outline (front face) chipped here and there.
static func _block(b: Flora.Bag, rng: RandomNumberGenerator, c: Vector3, s: Vector3, bev: float, col: Color, chips := 2) -> void:
	var pts := []
	var corners := [Vector2(-s.x * 0.5, -s.y * 0.5), Vector2(s.x * 0.5, -s.y * 0.5), Vector2(s.x * 0.5, s.y * 0.5), Vector2(-s.x * 0.5, s.y * 0.5)]
	for i in 4:
		var a: Vector2 = corners[i]
		var e: Vector2 = corners[(i + 1) % 4]
		var cuts := maxi(2, int((e - a).length() / 0.08))
		for j in cuts:
			pts.append(a.lerp(e, float(j) / cuts))
	if chips > 0:
		# (never deeper than what the bevel leaves of a thin block: a chip past it crossed the outline over and the
		# block lost its front and back faces, e.g. the candle shrine's 7 cm cap)
		pts = FG._chip(pts, rng, chips, minf(minf(bev * 0.9, 0.015), maxf(0.0, (minf(s.x, s.y) * 0.5 - bev) * 0.5)))
	FG._slab(b, pts, -s.z * 0.5, s.z * 0.5, bev, col, Transform3D(Basis(), c))


# An outline (x, y) cut from stone, z0..z1 (an arch-headed piece).
static func _piece(b: Flora.Bag, pts: Array, z0: float, z1: float, bev: float, col: Color) -> void:
	FG._slab(b, pts, z0, z1, bev, col)


# A splayed wash: a square frustum from half-width a at y0 to c at y1.
static func _wash(b: Flora.Bag, y0: float, y1: float, a: float, c: float, col: Color) -> void:
	var lo := [Vector3(-a, y0, -a), Vector3(a, y0, -a), Vector3(a, y0, a), Vector3(-a, y0, a)]
	var hi := [Vector3(-c, y1, -c), Vector3(c, y1, -c), Vector3(c, y1, c), Vector3(-c, y1, c)]
	for i in 4:
		var j := (i + 1) % 4
		var mid: Vector3 = ((lo[i] as Vector3) + (lo[j] as Vector3)) * 0.5
		var out := Vector3(mid.x, 0, mid.z).normalized() * (y1 - y0) + Vector3.UP * (a - c)
		out = out.normalized()
		var i0 := b.put(lo[i], out, col, Vector2.ZERO)
		var i1 := b.put(lo[j], out, col, Vector2.ZERO)
		var i2 := b.put(hi[j], out, col, Vector2.ZERO)
		var i3 := b.put(hi[i], out, col, Vector2.ZERO)
		b.tri(i0, i1, i2)
		b.tri(i0, i2, i3)
	var t := []
	for p: Vector3 in hi:
		t.append(b.put(p, Vector3.UP, col, Vector2.ZERO))
	b.tri(t[0], t[1], t[2])
	b.tri(t[0], t[2], t[3])


# A hipped stone roof: four sloping faces from half-width a at y0 to a point at y1, a rounded ridge down each hip.
static func _roof(b: Flora.Bag, y0: float, y1: float, a: float, col: Color) -> void:
	var lo := [Vector3(-a, y0, -a), Vector3(a, y0, -a), Vector3(a, y0, a), Vector3(-a, y0, a)]
	var apex := Vector3(0, y1, 0)
	for i in 4:
		var j := (i + 1) % 4
		var mid: Vector3 = ((lo[i] as Vector3) + (lo[j] as Vector3)) * 0.5
		var out := (Vector3(mid.x, 0, mid.z).normalized() * (y1 - y0) + Vector3.UP * a).normalized()
		# (each face in a few strips, so the shader's moss and streaks have corners to work from)
		var rows := 4
		var ids := []
		for rr in rows + 1:
			var t := float(rr) / rows
			ids.append([b.put((lo[i] as Vector3).lerp(apex, t), out, col, Vector2.ZERO), b.put((lo[j] as Vector3).lerp(apex, t), out, col, Vector2.ZERO)])
		for rr in rows:
			b.tri(ids[rr][0], ids[rr][1], ids[rr + 1][1])
			b.tri(ids[rr][0], ids[rr + 1][1], ids[rr + 1][0])
	for i in 4:
		var c: Vector3 = lo[i]
		var up := Vector3(0, 0.012, 0)
		b.tube([c + up + Vector3(c.x, 0, c.z).normalized() * 0.004, (c + apex) * 0.5 + up, apex + up * 0.6], [0.02, 0.018, 0.016], col.lightened(0.03), 7, 0)


# A coursed square shaft (half-width hw, from y0 up through `courses`) with a round-headed niche in its front:
# niche half-width nw, from sill y to its springing at spring (the arch's radius nw), `deep` into the shaft. Blocks
# split by vertical joints that break from course to course.
static func _shaft(b: Flora.Bag, rng: RandomNumberGenerator, hw: float, courses: Array, nw: float, sill: float, spring: float, deep: float, col: Color) -> void:
	var zb := hw - deep   # (the niche's back)
	var head := spring + nw
	var inside := Color(col.r, col.g, col.b, 0.55)
	for ci in courses.size() - 1:
		var y0: float = courses[ci]
		var y1: float = courses[ci + 1]
		var cy := (y0 + y1) * 0.5
		var hy := y1 - y0
		var c := col.darkened(rng.randf_range(0.0, 0.07))
		if y1 <= sill + 0.001 or y0 >= head - 0.001:
			# a whole course: two blocks, the joint somewhere along it (and round the corner on the sides)
			var split := rng.randf_range(-0.4, 0.4) * hw
			_block(b, rng, Vector3((-hw + split) * 0.5, cy, 0), Vector3(hw + split, hy, hw * 2.0), 0.012, c, 2)
			_block(b, rng, Vector3((hw + split) * 0.5, cy, 0), Vector3(hw - split, hy, hw * 2.0), 0.012, c.darkened(0.03), 2)
			continue
		# a course the niche goes through: the two jambs, the block behind the niche, and (where the arch is)
		# the head piece cut round it
		_block(b, rng, Vector3(-(hw + nw) * 0.5, cy, 0), Vector3(hw - nw, hy, hw * 2.0), 0.012, c, 1)
		_block(b, rng, Vector3((hw + nw) * 0.5, cy, 0), Vector3(hw - nw, hy, hw * 2.0), 0.012, c.darkened(0.02), 1)
		_block(b, rng, Vector3(0, cy, (zb - hw) * 0.5), Vector3(nw * 2.0, hy, zb + hw), 0.006, Color(c.r, c.g, c.b, 0.6), 0)
		if y1 > spring:
			# (the arch's curve meets the jambs' straight faces tangentially: an outline running down the side and
			# straight back up the curve has a zero-angle point there, and the bevel's mitre crossed the outline over,
			# so the piece had no front or back faces. It starts one facet up the curve, on the jamb's line.)
			var arc := 14
			var y_s := spring + sin(PI / arc) * nw
			var pts := [Vector2(-nw, y_s)]
			for j in range(2, arc - 1):
				var a := PI - PI * j / arc
				pts.append(Vector2(cos(a) * nw, spring + sin(a) * nw))
			pts.append(Vector2(nw, y_s))
			pts.append(Vector2(nw, y1))
			pts.append(Vector2(-nw, y1))
			_piece(b, pts, zb, hw, 0.003, c)
			if y0 < spring:   # (the bit of the jambs' inner faces under the springing is the jambs' own)
				pass
	# the niche is darker inside: a thin dark lining on its floor and back where the weather never reaches
	var floor_pts := [Vector2(-nw + 0.002, zb), Vector2(nw - 0.002, zb), Vector2(nw - 0.002, hw - 0.01), Vector2(-nw + 0.002, hw - 0.01)]
	var ids := []
	for p: Vector2 in floor_pts:
		ids.append(b.put(Vector3(p.x, sill + 0.001, p.y), Vector3.UP, inside, Vector2.ZERO))
	b.tri(ids[0], ids[1], ids[2])
	b.tri(ids[0], ids[2], ids[3])


# The shrine: a stepped plinth, a coursed shaft with a round-headed niche (a cross carved in its back), a cap
# stone and a hipped roof with a knob on top.
static func _shrine(root: Node3D, id: String) -> void:
	_make(root, id, func(k: Dictionary) -> Array:
		var b := Flora.Bag.new()
		k["stone"] = b
		var rng := _rng(id)
		var S := FG.STONE
		_block(b, rng, Vector3(0, 0.06, 0), Vector3(0.824, 0.12, 0.824), 0.016, S.darkened(0.08), 4)
		_block(b, rng, Vector3(0, 0.17, 0), Vector3(0.68, 0.1, 0.68), 0.014, S.darkened(0.05), 3)
		_wash(b, 0.22, 0.3, 0.3, 0.25, S.darkened(0.03))
		_shaft(b, rng, 0.25, [0.3, 0.62, 0.88, 1.2, 1.42], 0.1, 0.62, 1.02, 0.13, S)
		FG._cross_relief(b, 0.0, 0.86, 0.12, 0.5, S.lightened(0.04))
		_block(b, rng, Vector3(0, 1.46, 0), Vector3(0.64, 0.08, 0.64), 0.018, S.lightened(0.02), 4)
		_roof(b, 1.5, 1.73, 0.3, S.darkened(0.04))
		b.tube([Vector3(0, 1.72, 0), Vector3(0, 1.745, 0)], [0.022, 0.016], S, 10, 0)
		b.ball(Vector3(0, 1.768, 0), Vector3(0.032, 0.032, 0.032), S.lightened(0.03), 12, 8, 0)
		return [])


# The candle block: a dark stone plinth and block, a niche with a candle in it, three candles burnt down on top
# (their wax pooled on the stone).
static func _shrine_candles(root: Node3D, id: String) -> void:
	_make(root, id, func(k: Dictionary) -> Array:
		var b := Flora.Bag.new()
		k["stone"] = b
		var rng := _rng(id)
		var S := STONE_DARK
		_block(b, rng, Vector3(0, 0.07, 0), Vector3(0.824, 0.14, 0.824), 0.018, S.darkened(0.06), 4)
		_block(b, rng, Vector3(0, 0.18, 0), Vector3(0.74, 0.08, 0.74), 0.016, S.darkened(0.03), 3)
		_wash(b, 0.22, 0.29, 0.35, 0.3, S)
		_shaft(b, rng, 0.3, [0.29, 0.36, 0.55, 0.8], 0.115, 0.36, 0.55, 0.2, S)
		_block(b, rng, Vector3(0, 0.835, 0), Vector3(0.64, 0.07, 0.64), 0.03, S.lightened(0.03), 4)
		var spots := []
		spots.append(_candle(k, Vector3(0.0, 0.36, 0.2), 0.2, 0.06, 7.7, 0.45, 0.9))
		spots.append(_candle(k, Vector3(-0.07, 0.87, -0.02), 0.3, 0.085, 8.3, 1.0, 1.0))
		spots.append(_candle(k, Vector3(0.1, 0.87, -0.1), 0.44, 0.045, 9.1, 0.25, 1.0))
		spots.append(_candle(k, Vector3(0.09, 0.87, 0.1), 0.28, 0.05, 10.2, 0.5, 1.0))
		return spots)


# ---------------------------------------------------------------- the bench

# A trestle bench of old oak: two thick boards on two splayed slab legs, their tenons wedged through the top, a
# stretcher through both legs held by pegs. Decorated: a lantern at one end and a skull with three candles burnt
# down on its crown at the other.
static func _bench(root: Node3D, id: String) -> void:
	var deco := id.ends_with("decorated")
	_make(root, id, func(k: Dictionary) -> Array:
		var st := K._st(k, "wood")
		var top := 0.375
		var t := 0.085
		for s: float in [-1.0, 1.0]:   # the two top boards (one a little shorter and set back)
			var w := 0.272
			var len := 1.5 if s < 0.0 else 1.482
			_board(st, Vector3(0.0 if s < 0.0 else -0.009, top - t * 0.5, s * (w * 0.5 + 0.007)), Vector3.RIGHT, Vector3.BACK, Vector3.UP, len, w, t, OAK.darkened(0.04 if s > 0.0 else 0.0), 11.0 + s, 0.012)
		for sx: float in [-1.0, 1.0]:
			var x := sx * 0.56
			# the leg: a thick slab, wider at its feet, an arch cut between them
			var legh := top - t
			var pts := [Vector2(-0.245, 0.0), Vector2(-0.14, 0.0), Vector2(-0.1, 0.05), Vector2(-0.04, 0.072), Vector2(0.04, 0.072), Vector2(0.1, 0.05), Vector2(0.14, 0.0),
					Vector2(0.245, 0.0), Vector2(0.205, legh), Vector2(-0.205, legh)]
			_cut(st, pts, Vector3(x - 0.045, 0, 0), Vector3.BACK, Vector3.UP, Vector3.RIGHT, 0.09, OAK.darkened(0.08), Vector3.UP, 20.0 + sx)
			# its two tenons up through the top boards, wedged (the wedge a darker sliver across the end grain)
			for sz: float in [-1.0, 1.0]:
				_board(st, Vector3(x, top - 0.036, sz * 0.13), Vector3.UP, Vector3.RIGHT, Vector3.BACK, 0.082, 0.07, 0.06, OAK.darkened(0.15), 30.0 + sx * 3.0 + sz, 0.004)
				_board(st, Vector3(x, top + 0.002, sz * 0.13), Vector3.UP, Vector3.RIGHT, Vector3.BACK, 0.008, 0.074, 0.012, OAK.darkened(0.35), 31.0 + sz, 0.002)
			# the stretcher's peg outside the leg
			_board(st, Vector3(x + sx * 0.075, 0.15, 0), Vector3.UP, Vector3.RIGHT, Vector3.BACK, 0.12, 0.022, 0.03, OAK.darkened(0.2), 40.0 + sx, 0.004)
		# the stretcher, through both legs
		_board(st, Vector3(0, 0.15, 0), Vector3.RIGHT, Vector3.BACK, Vector3.UP, 1.36, 0.055, 0.075, OAK.darkened(0.06), 50.0, 0.01)
		# nails in the boards' ends
		var iron := K._st(k, "iron")
		for sx: float in [-1.0, 1.0]:
			for z: float in [-0.21, -0.07, 0.07, 0.21]:
				_nail(iron, Vector3(sx * 0.56 + (0.026 if z > 0.0 else -0.026), top - 0.002, z), Vector3.UP, 0.0, 0.7)
		if not deco:
			return []
		var spots := []
		# the skull: the Den's, big (the KayKit one is a giant's), turned toward the lantern, three candles burnt
		# down on its crown in a puddle of their own wax, runs of it down the skull. Sized to the KayKit piece's
		# depth (a turned skull is deeper than a straight one) and stood on its teeth and the back of its head.
		var DenSkull: GDScript = load("res://scripts/den_skull.gd")
		var variant := 2
		var turn := Basis(Vector3.UP, -0.62) * Basis(Vector3.RIGHT, -0.08)
		var probe := {}
		DenSkull.skull(probe, Transform3D(turn, Vector3.ZERO), 1.0, variant)
		var pb := AABB()
		var first := true
		for pbk: String in probe:
			for v: Vector3 in (probe[pbk] as SurfaceTool).commit_to_arrays()[Mesh.ARRAY_VERTEX]:
				pb = AABB(v, Vector3.ZERO) if first else pb.expand(v)
				first = false
		var s := minf(0.745 / pb.size.z, 0.645 / pb.size.y)
		var at := Vector3(0.36, top - pb.position.y * s - 0.006, -pb.get_center().z * s)
		var sxf := Transform3D(turn, at)
		DenSkull.skull(k, sxf, s, variant)
		var lift := 1.258 - 0.033   # (the tallest wick's tip is the KayKit model's top)
		for c: Array in [[Vector3(-0.25, 1, -0.15), 0.06, 0.62, 12.1, 0.6], [Vector3(0.18, 1, -0.3), 0.045, 1.0, 13.3, 0.2], [Vector3(0.05, 1, 0.25), 0.05, 0.42, 14.2, 0.85]]:
			var p: Vector3 = sxf * (DenSkull.on_surface(c[0], variant) * s) + Vector3(0, -0.012, 0)
			var h := maxf(0.08, (lift - p.y) * float(c[2]))
			spots.append(_candle(k, p, h, c[1], c[3], c[4], 1.2))
		return spots)
	if deco:   # (lanterns.gd's own iron lantern: its flame and glass light with the bench's E action)
		var L: GDScript = load("res://scripts/lanterns.gd")
		var f: Vector3 = L.put(root, 0, Vector3(-0.42, 0.375, 0.0), 0.6, 0.33, false, false)
		var spots: Array = root.get_meta("flame_spots", [])
		spots.append(f)
		root.set_meta("flame_spots", spots)


# ---------------------------------------------------------------- the coffin

# The six-sided outline (x, z): narrow at the head (-z), widest at the shoulders, tapering to the foot.
static func _coffin_outline(grow := 0.0) -> Array:
	var pts := [Vector2(-0.43, -1.09), Vector2(0.43, -1.09), Vector2(0.72, -0.4), Vector2(0.43, 1.09), Vector2(-0.43, 1.09), Vector2(-0.72, -0.4)]
	return pts if grow == 0.0 else _grow(pts, grow)


# The coffin: boards of stained elm round the six-sided outline on a moulded plinth, iron handles hanging on its
# sides. Shut: a moulded lid with a raised panel and a cross, its nails half drawn (something inside wants out).
# Open (decorated): no lid, a faded velvet lining and pillow, and its owner lying in it, head raised on the pillow.
static func _coffin(root: Node3D, id: String) -> void:
	var open := id.ends_with("decorated")
	_make(root, id, func(k: Dictionary) -> Array:
		var st := K._st(k, "wood")
		var rng := _rng(id)
		var body := _coffin_outline()
		var top := 0.47 if open else 0.74
		_plate(st, _coffin_outline(0.03), 0.0, 0.085, 0.018, COFFIN.darkened(0.2), Vector3.BACK, 60.0, true)
		var ys := [0.085, 0.215, 0.345, 0.47] if open else [0.085, 0.3, 0.52, 0.74]
		for i in ys.size() - 1:
			_course(st, body, ys[i], ys[i + 1], 0.05, COFFIN.darkened(0.04 * (i % 2)), 70.0 + i * 11.0, 0.009, not open)
		if open:   # the rim: a capping moulding round the top of the walls
			_course(st, _coffin_outline(0.015), 0.47, 0.5, 0.075, COFFIN.darkened(0.1), 90.0, 0.008, true)
		else:
			_plate(st, _coffin_outline(0.018), 0.72, 0.76, 0.012, COFFIN.darkened(0.12), Vector3.BACK, 91.0)
		# the floor (inside)
		var fl := _grow(body, -0.05)
		# handles: iron bails on lugs, two down each long side, one on each shoulder
		var iron := K._st(k, "iron")
		var hy := 0.33 if open else 0.45
		for e: Array in [[2, 3, 0.33], [2, 3, 0.7], [5, 4, 0.33], [5, 4, 0.7], [1, 2, 0.55], [0, 5, 0.55]]:
			var a: Vector2 = body[e[0]]
			var c: Vector2 = body[e[1]]
			var p := a.lerp(c, e[2])
			var g := _v3(c - a, 0.0).normalized()
			var out := Vector3(g.z, 0, -g.x)
			if out.dot(_v3(p, 0.0)) < 0.0:
				out = -out
			var o := _v3(p, hy)
			for s: float in [-1.0, 1.0]:
				P.sb(iron, o + g * s * 0.085 + out * 0.008, Vector3(0.05, 0.075, 0.016), 0.004, W, Basis(g, Vector3.UP, out), 2)
			var bar := []
			for j in 9:
				var t := float(j) / 8.0
				var sag := sin(PI * t)
				bar.append(o + g * (t - 0.5) * 0.17 + out * (0.028 + 0.012 * sag) + Vector3(0, -0.012 - 0.045 * sag, 0))
			K._sweep(iron, bar, [0.009, 0.009, 0.009, 0.009, 0.009, 0.009, 0.009, 0.009, 0.009], 8, W)
		if not open:
			# the lid: a moulded board on top, a raised and fielded panel, a cross; its nails, some drawn out
			_plate(st, _coffin_outline(0.035), 0.76, 0.815, 0.016, COFFIN.lightened(0.03), Vector3.BACK, 100.0, true)
			_plate(st, _coffin_outline(-0.12), 0.815, 0.862, 0.04, COFFIN.lightened(0.06), Vector3.BACK, 101.0)
			_board(st, Vector3(0, 0.875, -0.12), Vector3.BACK, Vector3.RIGHT, Vector3.UP, 1.16, 0.12, 0.026, COFFIN.darkened(0.08), 102.0, 0.006)
			_board(st, Vector3(0, 0.875, -0.47), Vector3.RIGHT, Vector3.BACK, Vector3.UP, 0.56, 0.12, 0.0262, COFFIN.darkened(0.1), 103.0, 0.006)
			var rim := _grow(_coffin_outline(0.035), -0.06)
			var drawn := {1: [0.13, Vector3(0.02, 0, 0.01)], 4: [0.172, Vector3(-0.03, 0, 0.0)], 9: [0.08, Vector3(0.0, 0, 0.03)]}
			for i in 12:
				var a: Vector2 = rim[i / 2]
				var c: Vector2 = rim[(i / 2 + 1) % 6]
				var p := a.lerp(c, 0.3 if i % 2 == 0 else 0.72)
				var d: Array = drawn.get(i, [0.0, Vector3.ZERO])
				_nail(iron, _v3(p, 0.815), Vector3(rng.randf_range(-0.08, 0.08), 1, rng.randf_range(-0.08, 0.08)).normalized(), d[0], 1.25, d[1])
			return []
		# open: the lining (pleated velvet up the inside of the walls), the quilted floor, the pillow, the skeleton
		var cloth := K._st(k, "cloth")
		var lin := _grow(body, -0.052)
		var m := lin.size()
		for i in m:
			var a: Vector2 = lin[i]
			var c: Vector2 = lin[(i + 1) % m]
			var len := a.distance_to(c)
			var pleats := maxi(3, int(len / 0.07))
			var g := _v3(c - a, 0.0).normalized()
			var inw := -Vector3(g.z, 0, -g.x)
			if inw.dot(_v3((a + c) * 0.5, 0.0)) > 0.0:
				inw = -inw
			K._grp(cloth)
			for j in pleats * 2:
				var t0 := float(j) / (pleats * 2)
				var t1 := float(j + 1) / (pleats * 2)
				var d0 := 0.012 * absf(sin(PI * t0 * pleats))
				var d1 := 0.012 * absf(sin(PI * t1 * pleats))
				var p0 := _v3(a.lerp(c, t0), 0.0) + inw * d0
				var p1 := _v3(a.lerp(c, t1), 0.0) + inw * d1
				var lo := Color(VELVET.r, VELVET.g, VELVET.b, 0.5)
				var hi := Color(VELVET.r, VELVET.g, VELVET.b, 0.95)
				K._t(cloth, p0 + Vector3(0, 0.1, 0), p1 + Vector3(0, 0.1, 0), p1 + Vector3(0, 0.455, 0), lo, inw, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, lo, hi)
				K._t(cloth, p0 + Vector3(0, 0.1, 0), p1 + Vector3(0, 0.455, 0), p0 + Vector3(0, 0.455, 0), lo, inw, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, hi, hi)
				# (the ruched edge rolled over the top)
				K._t(cloth, p0 + Vector3(0, 0.455, 0), p1 + Vector3(0, 0.455, 0), p1 - inw * 0.02 + Vector3(0, 0.468, 0), hi, Vector3.UP + inw, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, hi, hi)
				K._t(cloth, p0 + Vector3(0, 0.455, 0), p1 - inw * 0.02 + Vector3(0, 0.468, 0), p0 - inw * 0.02 + Vector3(0, 0.468, 0), hi, Vector3.UP + inw, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, hi, hi)
		# the floor: buttoned quilting
		K._grp(cloth)
		var fc := Vector3(0, 0.1, -0.05)
		var steps := 6
		var flr := Color(VELVET.r, VELVET.g, VELVET.b, 0.6)
		for i in m:
			var a: Vector2 = lin[i]
			var c: Vector2 = lin[(i + 1) % m]
			for j in steps:
				var t0 := float(j) / steps
				var t1 := float(j + 1) / steps
				var q0 := _v3(a.lerp(c, t0), 0.1)
				var q1 := _v3(a.lerp(c, t1), 0.1)
				var m0 := fc.lerp(q0, 0.5) + Vector3(0, 0.018 + 0.008 * sin(t0 * 9.0 + i), 0)
				var m1 := fc.lerp(q1, 0.5) + Vector3(0, 0.018 + 0.008 * sin(t1 * 9.0 + i), 0)
				K._t(cloth, q0, q1, m1, flr, Vector3.UP, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, flr, VELVET)
				K._t(cloth, q0, m1, m0, flr, Vector3.UP, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, VELVET, VELVET)
				K._t(cloth, m0, m1, fc + Vector3(0, 0.004, 0), VELVET, Vector3.UP, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, VELVET, flr)
		# the skeleton, at a little over life size, lying on its back with its head raised on the pillow
		# (drawn bone by bone, so it can get up: coffin_dance.gd; what lies there is all of them in one mesh. Dec 26)
		var sk := {}
		var head := _skeleton(sk)
		var parts := {}
		for part: String in sk:
			var pt: SurfaceTool = sk[part]
			pt.index()
			pt.generate_normals()
			parts[part] = pt.commit_to_arrays()
		var bones: Array = parts.keys()
		bones.erase("teeth")
		k["skel_bone"] = _joined(bones.map(func(b: String) -> Array: return parts[b]))
		k["skel_tooth"] = _joined([parts["teeth"]])
		# (where it lands: its back on the floor and pillow, its skull near the head boards, the upper body raised
		# just so far that the crown of the skull is the KayKit model's top: 0.677)
		var s := 1.12
		var vb: PackedVector3Array = k["skel_bone"][Mesh.ARRAY_VERTEX]
		var xf := Transform3D()
		for step in 31:
			var lie := Basis(Vector3.RIGHT, 0.3 - step * 0.01) * Basis(Vector3.RIGHT, -PI * 0.5)
			xf = Transform3D(lie.scaled(Vector3.ONE * s), Vector3.ZERO)
			var lo := Vector3(1e9, 1e9, 1e9)
			var hi := -lo
			for v in vb:
				var w := xf * v
				lo = lo.min(w)
				hi = hi.max(w)
			xf.origin = Vector3(-(lo.x + hi.x) * 0.5, 0.105 - lo.y, -0.99 - lo.z)
			if hi.y - lo.y + 0.105 <= 0.677:
				break
		k["@skel"] = xf
		sleeper = {"lies": xf, "parts": parts}
		var hp: Vector3 = xf * head
		# the pillow under the skull
		var ph := maxf(0.06, hp.y - 0.09 - 0.1) * 0.5
		K._blob(cloth, Vector3(0, 0.1 + ph, hp.z + 0.03), Vector3(0.3, ph, 0.17), VELVET.lightened(0.05), {"lat": 6, "lon": 14, "lump": 0.06, "seed": 2.0,
				"def": func(d: Vector3) -> float: return pow(pow(absf(d.x), 3.0) + pow(absf(d.y), 2.0) + pow(absf(d.z), 3.0), -0.3)})
		return [])


# Several meshes' arrays as one.
static func _joined(list: Array) -> Array:
	var out: Array = (list[0] as Array).duplicate()
	for i in range(1, list.size()):
		var more: Array = list[i]
		var base: int = (out[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		for w in Mesh.ARRAY_MAX:
			if out[w] == null:
				continue
			if w != Mesh.ARRAY_INDEX:
				out[w] = out[w] + more[w]
				continue
			var ix: PackedInt32Array = (more[w] as PackedInt32Array).duplicate()   # (not the bone's own)
			for j in ix.size():
				ix[j] += base
			out[w] = out[w] + ix
	return out


# Where the bones of a skeleton hang together, standing (_skeleton draws them there, coffin_dance.gd bends them there). Two of a
# kind: the one at +x (its left) first.
const HIP := [Vector3(0.1, 0.95, 0.004), Vector3(-0.1, 0.95, 0.004)]
const KNEE := [Vector3(0.118, 0.5, 0.035), Vector3(-0.116, 0.5, 0.035)]
const ANKLE := [Vector3(0.13, 0.075, -0.005), Vector3(-0.125, 0.075, -0.005)]
const SHOULDER := [Vector3(0.168, 1.47, -0.035), Vector3(-0.168, 1.47, -0.035)]
const ELBOW := [Vector3(0.21, 1.17, 0.0), Vector3(-0.21, 1.17, 0.0)]
const WRIST := [Vector3(-0.05, 1.2, 0.12), Vector3(0.05, 1.24, 0.145)]
const LOIN := [Vector3(0, 1.068, -0.048), Vector3(0, 1.235, -0.07)]     # (the small of its back: from the pelvis to the ribs)
const NECK := [Vector3(0, 1.519, -0.07), Vector3(0, 1.605, -0.05)]      # (from the ribs to the skull)
const SPINE := 5        # vertebrae in each of those two

static var sleeper := {}   # {"lies": how the one in the coffin lies (standing at life size -> the coffin), "parts": {part: its mesh's arrays, standing}}


# A skeleton standing at life size (y up, facing +z, its feet at y = 0) built with the Den's bones; its hands
# crossed on its breast, its head bowed (lying down, that is the head raised on a pillow). Returns the skull's middle.
# k gets a bucket a part, all of bone but "teeth": hips, loin0..4, chest, neck0..4, skull, and thigh, shin, foot, arm, fore, hand + 0 / 1.
static func _skeleton(k: Dictionary) -> Vector3:
	var DS: GDScript = load("res://scripts/den_skeleton.gd")
	var DenSkull: GDScript = load("res://scripts/den_skull.gd")
	DS.K = K
	var pf := Transform3D(Basis(), Vector3(0, 0.95, 0))
	DS._pelvis(K._st(k, "hips"), pf)
	var rb := Basis()
	var lt := Vector3(0, 1.235, -0.07)
	var rf: Transform3D = Transform3D(rb, lt - rb * Vector3(0, 0, DS._zs(0.0)))
	var st: SurfaceTool = K._st(k, "chest")
	DS._thorax(st, rf)
	var run := func(part: String, a: Vector3, ta: Vector3, b: Vector3, tb: Vector3, r0: float, r1: float, proc: float, droop: float, wings: float) -> void:
		var sts := range(SPINE).map(func(i: int) -> SurfaceTool: return K._st(k, "%s%d" % [part, i]))
		DS._run(sts[0], a, ta, b, tb, rb.x, SPINE, r0, r1, proc, droop, wings, sts)
	run.call("loin", pf * Vector3(0, 0.118, -0.048), Vector3(0, 1, -0.15).normalized(), lt, rb.y, 0.0215, 0.0195, 0.026, 0.006, 0.016)
	for j in 10:
		var y: float = DS.TH * (1.0 - (j + 0.5) / 10.0)
		var up: Vector3 = (rb * Vector3(0, 1, -0.018 * PI / DS.TH * cos(PI * y / DS.TH))).normalized()
		DS._vert(st, rf * Vector3(0, y, DS._zs(y)), up, up.cross(rb.x), lerpf(0.0125, 0.018, j / 9.0), DS.TH / 10.0 * 0.8, 0.03, 0.02, 0.0, false)
	var neck := Vector3(0, 1.605, -0.05)
	var nod := Basis(Vector3.RIGHT, 0.42)
	run.call("neck", rf * Vector3(0, DS.TH + 0.004, DS._zs(DS.TH)), rb.y, neck, (nod.y + nod.z * 0.3).normalized(), 0.0115, 0.0105, 0.014, 0.004, 0.0)
	var variant := 3
	var seat: Vector3 = DenSkull.on_surface(Vector3(0, -1, -0.3), variant)
	var sxf := Transform3D(nod, neck - nod * seat * 0.94)
	DenSkull.skull(k, sxf, 1.0, variant)
	k["skull"] = k["bone"]
	k["teeth"] = k["tooth"]
	k.erase("bone")
	k.erase("tooth")
	# legs, a little apart, the feet fallen outward
	for i in 2:
		DS._leg(K._st(k, "thigh%d" % i), HIP[i], KNEE[i], ANKLE[i], 1.0 - 2.0 * i, 0.75 + 0.05 * i, K._st(k, "shin%d" % i), K._st(k, "foot%d" % i))
	# arms: elbows at the sides, forearms crossed on the breast, the left over the right
	for i in 2:
		var el: Vector3 = ELBOW[i]
		var wr: Vector3 = WRIST[i]
		DS._arm(K._st(k, "arm%d" % i), SHOULDER[i], el, wr, Vector3.UP, true, false, K._st(k, "fore%d" % i))
		var d := (wr - el).normalized()
		var hy := -d
		var hz := (Vector3.BACK - d * d.z).normalized()
		var hx := hy.cross(hz).normalized()
		DS._hand(K._st(k, "hand%d" % i), Transform3D(Basis(hx, hy, hz), wr), 0.8, 1.0 if hx.y > 0.0 else -1.0)
	DS.K = null
	return sxf.origin
