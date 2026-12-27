# The graveyard's headstones and markers, rebuilt (Ted, Dec 6: "gravestones/markers look low-res: more detail
# (carved lettering, weathering, moss, chips)").
#
# Sara's lesson from Nov 28 (refined_graveyard.gd's header): the first hand-built stones were lumpy and blotchy with
# tiny reliefs, and the KayKit ones beat them with crisp carved stone and bold skulls. So these keep the KayKit
# pieces' shapes, sizes and bold carving (a round-topped stone with a raised border, a big skull, a tablet; a pointed
# one with a cross; two wooden crosses) and add what Ted asked for:
#   * crisp bevelled stone with true curves (a round top is 26 facets), chips knocked out of its edges;
#   * the skull is the Demon Den's anatomical skull (den_skull.gd) cut in relief, rising out of the panel;
#   * real carved inscriptions: V-cut Roman capitals in a height map (assets/textures/flora/grave_letters.png,
#     drawn by a tool from strokes, not a font), each stone its own epitaph, the cuts darkened and weathered;
#   * a weathered limestone surface (a grain picture made from spectral noise, flora/grave_stone.png), streaks run
#     down from the tops, lichen crusts, moss on what faces up and creeping up from the ground;
#   * the wooden crosses: silvered timber (flora/grave_wood.png, grain along y), splits, nails, a rope lashing, R.I.P.
# Same catalog sizes and footprints as the models they replace. `live` is the switch: false puts the KayKit stones
# back (refined_models.gd asks BUILDERS / live, as it does the other rebuilt sets).
extends RefCounted

const MossGL = preload("res://scripts/moss_glsl.gd")   # (Dec 14: fuzzy moss)
const Flora = preload("res://scripts/flora.gd")
const FloraBones = preload("res://scripts/flora_bones.gd")

static var live := true

const BUILDERS := {
	"halloween/gravestone": "_gravestone",
	"halloween/grave_A": "_grave_a",
	"halloween/grave_A_destroyed": "_grave_a_broken",
	"halloween/grave_B": "_grave_b",
	"halloween/gravemarker_A": "_marker_a",
	"halloween/gravemarker_B": "_marker_b",
}

const STONE := Color(0.6, 0.6, 0.57)
const STONE_DARK := Color(0.5, 0.5, 0.48)
const WOOD := Color(0.52, 0.47, 0.4)
const IRON := Color(0.16, 0.14, 0.13)
const ROPE := Color(0.55, 0.47, 0.34)

# UV2.x: what it is made of (the shader's `mat`); UV2.y: 1 = this face carries an inscription (UV = the atlas).
const M_STONE := 0.0
const M_WOOD := 1.0
const M_IRON := 2.0
const M_ROPE := 3.0

const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D stone_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D wood_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D letters : filter_linear_mipmap, repeat_disable;
uniform float clean = 0.0;   // the Clean look: no streaks, lichen or moss, new stone and timber
uniform bool still = true;   // false: a prop, which moves about: its pattern is its kind's, not its place's (stay_put.gd)
uniform vec3 own_seed = vec3(0.0);
varying vec3 lp;
varying vec3 ln;
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) { return vn(p) * 0.55 + vn(p * 2.3 + 7.1) * 0.3 + vn(p * 5.1 + 3.7) * 0.15; }
float tri(sampler2D t, vec3 p, vec3 n) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= (w.x + w.y + w.z);
	return texture(t, p.zy).r * w.x + texture(t, p.xz).r * w.y + texture(t, p.xy).r * w.z;
}
""" + MossGL.LIB + """
void vertex() {
	lp = VERTEX;
	ln = NORMAL;
}
void fragment() {
	float mat = UV2.x;
	vec3 col = COLOR.rgb;
	float rough = 0.9;
	float h = 0.0;
	vec3 seed = still ? MODEL_MATRIX[3].xyz : own_seed;
	vec2 sk = seed.xz * 0.37;
	float dirty = 1.0 - clean;
	float cav = 0.0;                            // 1 down in a cut or a split
	if (mat < 0.5) {
		// limestone: its grain, then the weather on it
		float g = tri(stone_tex, lp * 0.9 + seed * 0.13, ln);
		float g2 = tri(stone_tex, lp * 3.1 + 0.4, ln);
		col *= 0.62 + 0.5 * g * (0.85 + 0.3 * g2);
		h = g * 0.0016 + g2 * 0.0007;
		float up = ln.y;
		// dark water streaks running down the faces from the top
		float sx = lp.x * 7.0 + lp.z * 7.0 + sk.x + vn(lp.xy * vec2(3.0, 1.5)) * 1.5;
		float streak = smoothstep(0.55, 0.9, vn(vec2(sx, lp.y * 1.2))) * smoothstep(0.35, 0.75, fbm(vec2(sx * 0.4, lp.y * 2.0) + sk));
		col *= 1.0 - 0.22 * streak * (1.0 - abs(up)) * dirty;
		// grime gathered low down and in the hollows (COLOR's alpha: 1 open, less in a recess)
		col *= mix(mix(0.62, 0.8, clean), 1.0, COLOR.a) * mix(0.82 + 0.18 * smoothstep(0.0, 0.35, lp.y), 1.0, clean);
		cav = 1.0 - COLOR.a;
		// lichen: grey-green crusts, the odd orange one, more of them high up and on the tops
		float lv = fbm(lp.xy * 7.0 + lp.z * 5.0 + sk * 3.0);
		float lich = smoothstep(0.68, 0.72, lv) * (0.4 + 0.6 * smoothstep(0.3, 1.1, lp.y));
		float spots = smoothstep(0.84, 0.87, vn(lp.xy * 70.0 + lp.z * 40.0)) * smoothstep(0.5, 0.64, lv);
		vec3 lc = mix(vec3(0.66, 0.68, 0.6), vec3(0.78, 0.6, 0.36), step(0.9, vn(floor(lp.xy * 4.0) + sk)));
		col = mix(col, lc * (0.8 + 0.3 * vn(lp.xy * 120.0)), max(lich * 0.65, spots * 0.5) * dirty);
		h += lich * 0.0012 * dirty;
		// moss: on what faces up, and creeping up from the ground
		float mn = fbm(lp.xz * 9.0 + lp.y * 6.0 + sk * 2.0);
		float moss = smoothstep(0.55, 0.95, up) * smoothstep(0.56, 0.74, mn) + smoothstep(0.16, 0.0, lp.y) * smoothstep(0.5, 0.72, mn + 0.12 * (1.0 - abs(up)));
		moss = clamp(moss, 0.0, 1.0) * dirty;
		vec2 mq = moss_q(lp, ln);   // (Dec 14: fuzzy, moss_glsl.gd; it had its own tufts, now the shared fuzz)
		float mzh;
		vec4 mzf = moss_fuzz(mq, moss, max(fwidth(mq.x), fwidth(mq.y)), vec3(0.15, 0.2, 0.07), vec3(0.3, 0.37, 0.13), mzh);
		moss = mzf.a;
		col = mix(col, mzf.rgb, moss * 0.9);
		h += mzh * 0.9;
		rough = mix(0.88, 1.0, moss);
		// the inscription: V-cut letters, dark with dirt in the cut, a little worn
		if (UV2.y > 0.5) {
			float cut = texture(letters, UV).r;
			float worn = 0.75 + 0.25 * vn(UV * 90.0);
			cut *= worn;
			col *= 1.0 - 0.55 * smoothstep(0.0, 0.7, cut);
			col = mix(col, vec3(0.2, 0.24, 0.12), smoothstep(0.5, 0.9, cut) * smoothstep(0.55, 0.75, fbm(UV * 40.0)) * 0.6 * dirty);
			h -= cut * 0.006;
			cav = max(cav, cut);
		}
	} else if (mat < 1.5) {
		// silvered timber: grain along its length (UV in metres: x across, y along), splits, the odd knot
		vec2 wuv = UV2.y > 0.5 ? vec2(lp.y, lp.x) : UV;
		float g = texture(wood_tex, vec2(wuv.x * 1.6 + seed.x, wuv.y * 0.45)).r;
		float g2 = texture(wood_tex, vec2(wuv.x * 4.0 + 0.3, wuv.y * 1.3 + seed.z)).r;
		col *= 0.55 + 0.55 * g * (0.8 + 0.3 * g2);
		float split = smoothstep(0.475, 0.49, abs(fract(wuv.x * 9.0 + vn(vec2(wuv.y * 3.0, wuv.x * 4.0)) * 0.4) - 0.5));
		split *= smoothstep(0.55, 0.7, vn(vec2(wuv.x * 9.0, wuv.y * 2.0) + seed.xz));
		col *= 1.0 - 0.6 * split;
		h = g * 0.002 - split * 0.002;
		col *= mix(0.6, 1.0, COLOR.a);
		float moss = smoothstep(0.15, 0.0, lp.y) * smoothstep(0.45, 0.7, fbm(lp.xz * 12.0 + lp.y * 8.0)) * dirty;
		vec2 mq = moss_q(lp, ln);   // (Dec 14: fuzzy, moss_glsl.gd)
		float mzh;
		vec4 mzf = moss_fuzz(mq, moss, max(fwidth(mq.x), fwidth(mq.y)), vec3(0.16, 0.22, 0.07), vec3(0.24, 0.32, 0.11), mzh);
		col = mix(col, mzf.rgb, mzf.a * 0.85);
		h += mzh * 0.85;
		if (UV2.y > 0.5) {
			float cut = texture(letters, UV).r * (0.8 + 0.2 * vn(UV * 120.0));
			col *= 1.0 - 0.6 * smoothstep(0.0, 0.6, cut);
			h -= cut * 0.004;
		}
		rough = 0.92;
	} else if (mat < 2.5) {
		// iron: nail heads, rusted
		float r = fbm(lp.xy * 200.0 + lp.z * 150.0);
		col = mix(col, vec3(0.36, 0.17, 0.08), smoothstep(0.4, 0.7, r) * 0.8 * dirty);
		rough = 0.75;
		h = r * 0.0004;
	} else {
		// rope: twisted strands round it (UV.x round, UV.y along)
		float tw = 0.5 + 0.5 * sin((UV.x * 6.28318 * 3.0 + UV.y * 260.0));
		col *= 0.7 + 0.35 * tw;
		h = tw * 0.0008;
		rough = 1.0;
	}
	float spec = 0.3;
	float metal = 0.0;
#ifdef LOOK
	lk_wear(lk_lp, lk_ln, lk_at, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y, cav, max(length(dFdx(lp)), length(dFdy(lp))), col, h, rough, spec, metal);   // (moss, soot, ice, blood: look_layer.gd)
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
		vec3 grad = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
		vec3 bent = abs(det) * NORMAL - grad;
		NORMAL = dot(bent, bent) > 0.0 ? normalize(bent) : NORMAL;
	}
}
"""

static var _mat: ShaderMaterial
static var _meshes := {}


static func material() -> ShaderMaterial:
	if _mat == null:
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(SHADER)
		_mat = ShaderMaterial.new()
		_mat.shader = sh
		_mat.set_shader_parameter("stone_tex", load("res://assets/textures/flora/grave_stone.png"))
		_mat.set_shader_parameter("wood_tex", load("res://assets/textures/flora/grave_wood.png"))
		_mat.set_shader_parameter("letters", load("res://assets/textures/flora/grave_letters.png"))
	return _mat


static func _add(root: Node3D, id: String, build: Callable) -> void:
	if not _meshes.has(id):
		var b := Flora.Bag.new()
		build.call(b)
		_meshes[id] = b.mesh()
	var mi := MeshInstance3D.new()
	mi.name = "Stone"
	mi.mesh = _meshes[id]
	mi.material_override = material()
	root.add_child(mi)


# ---------------------------------------------------------------- outlines (x, y; counter-clockwise seen from the front)

# A round-topped stone `w` wide and `h` high (its foot at y = 0), drawn `inset` in from its edge.
static func _round_top(w: float, h: float, inset := 0.0, n := 26) -> Array:
	var r := w * 0.5 - inset
	var cy := h - w * 0.5
	var out := [Vector2(-r, inset), Vector2(r, inset)]
	for k in n + 1:
		var a := PI * k / n
		out.append(Vector2(cos(a) * r, cy + sin(a) * r))
	return out


# A stone with a pointed (lancet) top: two arcs meeting at the apex.
static func _pointed_top(w: float, h: float, inset := 0.0, n := 13) -> Array:
	var R := w * 0.85
	var c := R - w * 0.5                  # each arc is centred this far across the middle, on the far side
	var cy := h - R * sin(acos(c / R))    # where the sides stop and the arcs begin
	var ri := R - inset
	var ai := acos(clampf(c / ri, -1.0, 1.0))
	var out := [Vector2(-w * 0.5 + inset, inset), Vector2(w * 0.5 - inset, inset)]
	for k in n + 1:
		var a := ai * k / n
		out.append(Vector2(-c + cos(a) * ri, cy + sin(a) * ri))
	for k in range(1, n + 1):
		var a := lerpf(PI - ai, PI, float(k) / n)
		out.append(Vector2(c + cos(a) * ri, cy + sin(a) * ri))
	return out


static func _rect(w: float, h: float, y0 := 0.0) -> Array:
	return [Vector2(-w * 0.5, y0), Vector2(w * 0.5, y0), Vector2(w * 0.5, y0 + h), Vector2(-w * 0.5, y0 + h)]


# Knock chips out of an outline: at a few points along it, pull the edge in by up to `deep` over a short stretch.
static func _chip(pts: Array, rng: RandomNumberGenerator, n: int, deep: float) -> Array:
	var out := pts.duplicate()
	var m := out.size()
	var ctr := Vector2.ZERO
	for p: Vector2 in out:
		ctr += p
	ctr /= m
	for c in n:
		var i := rng.randi() % m
		var d := deep * rng.randf_range(0.4, 1.0)
		for k in [-1, 0, 1]:
			var j: int = posmod(i + k, m)
			var p: Vector2 = out[j]
			out[j] = p + (ctr - p).normalized() * d * (1.0 if k == 0 else 0.45)
	return out


# ---------------------------------------------------------------- solids

# A slab: the outline (x, y) pushed through z0..z1, every edge bevelled by `bev`, standing in `xf`. Its front (+z) face
# can carry an inscription: `ins` = the atlas rectangle [u0, v0, u1, v1] the front's own box maps to.
static func _slab(b: Flora.Bag, pts: Array, z0: float, z1: float, bev: float, col: Color, xf := Transform3D(), ins := [], mat := M_STONE) -> void:
	var from := b.v.size()
	var m := pts.size()
	var ctr := Vector2.ZERO
	var lo := Vector2(1e9, 1e9)
	var hi := -lo
	for p: Vector2 in pts:
		ctr += p
		lo = lo.min(p)
		hi = hi.max(p)
	ctr /= m
	# each corner pulled in by the bevel along its own mitre
	var inner := []
	var nrm := []   # the outward normal of edge i (i to i + 1)
	for i in m:
		var a: Vector2 = pts[i]
		var c: Vector2 = pts[(i + 1) % m]
		var e := (c - a).normalized()
		nrm.append(Vector2(e.y, -e.x))
	for i in m:
		var n0: Vector2 = nrm[(i - 1 + m) % m]
		var n1: Vector2 = nrm[i]
		var mit := (n0 + n1).normalized()
		var k := bev / maxf(mit.dot(n1), 0.35)
		inner.append((pts[i] as Vector2) - mit * k)
	b.sway0 = mat
	# front and back faces (concave outlines are fine)
	var tris := Geometry2D.triangulate_polygon(PackedVector2Array(inner))
	if tris.is_empty():
		push_error("flora_graves: a slab outline crosses itself (no front or back faces)")
	for e in 2:
		var z := z1 if e == 0 else z0
		var n := Vector3(0, 0, 1 if e == 0 else -1)
		var ids := []
		for p: Vector2 in inner:
			var uv := Vector2.ZERO
			if e == 0 and ins.size() == 4:
				var t := (p - lo) / (hi - lo)
				uv = Vector2(lerpf(ins[0], ins[2], t.x), lerpf(ins[3], ins[1], t.y))
			b.glow = 1.0 if (e == 0 and ins.size() == 4) else 0.0
			ids.append(b.put(Vector3(p.x, p.y, z), n, col, uv if ins.size() == 4 else Vector2(p.x, p.y)))
		for t in range(0, tris.size(), 3):
			b.tri(ids[tris[t]], ids[tris[t + 1]], ids[tris[t + 2]])
	b.glow = 0.0
	# the bevels and the sides: per edge, flat
	for i in m:
		var j := (i + 1) % m
		var a: Vector2 = pts[i]
		var c: Vector2 = pts[j]
		var ia: Vector2 = inner[i]
		var ic: Vector2 = inner[j]
		var en: Vector2 = nrm[i]
		var side := Vector3(en.x, en.y, 0)
		var along := a.distance_to(c)
		var rings := [[ia, z1, (side + Vector3(0, 0, 1)).normalized()], [a, z1 - bev, side], [a, z0 + bev, side], [ia, z0, (side - Vector3(0, 0, 1)).normalized()]]
		var rings_c := [[ic, z1], [c, z1 - bev], [c, z0 + bev], [ic, z0]]
		for r in 3:
			var nn: Vector3 = rings[r][2] if r != 1 else side
			if r == 0:
				nn = (side + Vector3(0, 0, 1)).normalized()
			elif r == 2:
				nn = (side - Vector3(0, 0, 1)).normalized()
			var pa: Vector2 = rings[r][0]
			var pb: Vector2 = rings[r + 1][0]
			var qa: Vector2 = rings_c[r][0]
			var qb: Vector2 = rings_c[r + 1][0]
			var sh := col.darkened(0.04 * absf(en.y) if en.y < 0.0 else 0.0)
			var i0 := b.put(Vector3(pa.x, pa.y, rings[r][1]), nn, sh, Vector2(0.0, 0.0))
			var i1 := b.put(Vector3(qa.x, qa.y, rings_c[r][1]), nn, sh, Vector2(along, 0.0))
			var i2 := b.put(Vector3(qb.x, qb.y, rings_c[r + 1][1]), nn, sh, Vector2(along, 0.1))
			var i3 := b.put(Vector3(pb.x, pb.y, rings[r + 1][1]), nn, sh, Vector2(0.0, 0.1))
			b.tri(i0, i1, i2)
			b.tri(i0, i2, i3)
	b.sway0 = 0.0
	_move(b, from, xf)


# A raised border following an outline `inset` in from it, `wide` across, standing `tall` proud of z, bevelled on
# both edges. `skip` = how many points at the start of the path to leave out (open at the bottom), `open`: a path,
# not a loop.
static func _border(b: Flora.Bag, path: Array, wide: float, z: float, tall: float, col: Color, xf := Transform3D(), open := false) -> void:
	var from := b.v.size()
	var m := path.size()
	b.sway0 = M_STONE
	var outer := []
	var inn := []
	var count := m if not open else m - 1
	for i in m:
		var prev: Vector2 = path[(i - 1 + m) % m] if (not open or i > 0) else (path[i] as Vector2) * 2.0 - (path[i + 1] as Vector2)
		var next: Vector2 = path[(i + 1) % m] if (not open or i < m - 1) else (path[i] as Vector2) * 2.0 - (path[i - 1] as Vector2)
		var e0 := ((path[i] as Vector2) - prev).normalized()
		var e1 := (next - (path[i] as Vector2)).normalized()
		var n0 := Vector2(e0.y, -e0.x)
		var n1 := Vector2(e1.y, -e1.x)
		var mit := (n0 + n1).normalized()
		var k := 1.0 / maxf(mit.dot(n1), 0.35)
		outer.append(path[i])
		inn.append((path[i] as Vector2) - mit * wide * k)
	var ch := tall * 0.55   # (the chamfer on each edge)
	for i in count:
		var j := (i + 1) % m
		# the section: outer foot, outer shoulder, inner shoulder, inner foot
		var oa: Vector2 = outer[i]
		var ob: Vector2 = outer[j]
		var ia: Vector2 = inn[i]
		var ib: Vector2 = inn[j]
		var sa: Vector2 = oa.lerp(ia, ch / wide)
		var sb: Vector2 = ob.lerp(ib, ch / wide)
		var ta: Vector2 = ia.lerp(oa, ch / wide)
		var tb: Vector2 = ib.lerp(ob, ch / wide)
		var e := (ob - oa).normalized()
		var outn := Vector3(e.y, -e.x, 0)
		var faces := [[oa, ob, sb, sa, z, z, z + tall, z + tall, (outn + Vector3(0, 0, 1)).normalized(), 1.0],
				[sa, sb, tb, ta, z + tall, z + tall, z + tall, z + tall, Vector3(0, 0, 1), 1.0],
				[ta, tb, ib, ia, z + tall, z + tall, z, z, (-outn + Vector3(0, 0, 1)).normalized(), 0.8]]
		for f: Array in faces:
			var nn: Vector3 = f[8]
			var c := col
			c.a = f[9]
			var i0 := b.put(Vector3(f[0].x, f[0].y, f[4]), nn, c, Vector2.ZERO)
			var i1 := b.put(Vector3(f[1].x, f[1].y, f[5]), nn, c, Vector2.ZERO)
			var i2 := b.put(Vector3(f[2].x, f[2].y, f[6]), nn, c, Vector2.ZERO)
			var i3 := b.put(Vector3(f[3].x, f[3].y, f[7]), nn, c, Vector2.ZERO)
			b.tri(i0, i1, i2)
			b.tri(i0, i2, i3)
	if open:   # end caps, the section's own shape (a full rectangle stood out past both chamfers: its corners showed their backs, Dec 14)
		for e in 2:
			var i := 0 if e == 0 else m - 1
			var o: Vector2 = outer[i]
			var n: Vector2 = inn[i]
			var dir := ((path[1] as Vector2) - (path[0] as Vector2)).normalized() * -1.0 if e == 0 else ((path[m - 1] as Vector2) - (path[m - 2] as Vector2)).normalized()
			var nn := Vector3(dir.x, dir.y, 0)
			var s: Vector2 = o.lerp(n, ch / wide)
			var t: Vector2 = n.lerp(o, ch / wide)
			var i0 := b.put(Vector3(o.x, o.y, z), nn, col, Vector2.ZERO)
			var i1 := b.put(Vector3(s.x, s.y, z + tall), nn, col, Vector2.ZERO)
			var i2 := b.put(Vector3(t.x, t.y, z + tall), nn, col, Vector2.ZERO)
			var i3 := b.put(Vector3(n.x, n.y, z), nn, col, Vector2.ZERO)
			b.tri(i0, i1, i2)
			b.tri(i0, i2, i3)
	b.sway0 = 0.0
	_move(b, from, xf)


static func _move(b: Flora.Bag, from: int, xf: Transform3D) -> void:
	if xf == Transform3D.IDENTITY:
		return
	var nb := xf.basis.inverse().transposed()
	for i in range(from, b.v.size()):
		b.v[i] = xf * b.v[i]
		b.n[i] = (nb * b.n[i]).normalized()


# A skull cut in relief (the Den's skull, flattened front to back), its face at `face_z`, its middle at (x, y).
static func _skull_relief(b: Flora.Bag, x: float, y: float, face_z: float, s: float, depth: float, variant: int, col: Color, xf := Transform3D()) -> void:
	var from := b.v.size()
	var sb := Flora.Bag.new()
	FloraBones.skull(sb, Transform3D(), 1.0, variant)
	var front := -1e9
	var back := 1e9
	for p in sb.v:
		front = maxf(front, p.z)
		back = minf(back, p.z)
	var dz := depth / maxf(front - back, 0.001)   # (depth: how far it stands out, in metres, at its deepest)
	var base := b.v.size()
	for i in sb.v.size():
		var p := sb.v[i]
		var q := Vector3(x + p.x * s, y + p.y * s, face_z + (p.z - front) * dz)
		var lum := sb.c[i].get_luminance()
		var c := col.darkened(clampf(0.75 - lum, 0.0, 0.7) * 0.9)
		c.a = clampf(lum * 1.3, 0.35, 1.0)
		var nn := Vector3(sb.n[i].x * dz, sb.n[i].y * dz, sb.n[i].z * s).normalized()
		b.v.append(q)
		b.n.append(nn)
		b.c.append(c)
		b.uv.append(Vector2.ZERO)
		b.uv2.append(Vector2(M_STONE, 0.0))
	for i in sb.ix:
		b.ix.append(base + i)
	_move(b, from, xf)


# A raised Latin cross on a face (bevelled), its crossing at (x, y).
static func _cross_relief(b: Flora.Bag, x: float, y: float, z: float, s: float, col: Color, xf := Transform3D()) -> void:
	var t := 0.075 * s
	var pts := [Vector2(-t, -0.42 * s), Vector2(t, -0.42 * s), Vector2(t, -t), Vector2(0.21 * s, -t), Vector2(0.21 * s, t), Vector2(t, t), Vector2(t, 0.2 * s),
			Vector2(-t, 0.2 * s), Vector2(-t, t), Vector2(-0.21 * s, t), Vector2(-0.21 * s, -t), Vector2(-t, -t)]
	var moved := []
	for p: Vector2 in pts:
		moved.append(p + Vector2(x, y))
	_slab(b, moved, z - 0.01, z + 0.028, 0.012, col, xf)


# ---------------------------------------------------------------- timber

# A plank from a to c (w across along `across`, d deep), its edges eased, UV in metres (x across, y along).
static func _plank(b: Flora.Bag, a: Vector3, c: Vector3, w: float, d: float, col: Color, across: Vector3, ins := []) -> void:
	var ax := (c - a)
	var len := ax.length()
	ax = ax.normalized()
	var x := (across - ax * across.dot(ax)).normalized()
	var z := ax.cross(x).normalized()
	var e := minf(w, d) * 0.12
	# the section, round from +x: eight corners (a box with its edges cut off)
	var sec := [Vector2(w * 0.5, -d * 0.5 + e), Vector2(w * 0.5, d * 0.5 - e), Vector2(w * 0.5 - e, d * 0.5), Vector2(-w * 0.5 + e, d * 0.5),
			Vector2(-w * 0.5, d * 0.5 - e), Vector2(-w * 0.5, -d * 0.5 + e), Vector2(-w * 0.5 + e, -d * 0.5), Vector2(w * 0.5 - e, -d * 0.5)]
	b.sway0 = M_WOOD
	for i in 8:
		var p: Vector2 = sec[i]
		var q: Vector2 = sec[(i + 1) % 8]
		var en := Vector2(q.y - p.y, -(q.x - p.x)).normalized()   # (outward: the section runs anticlockwise)
		var nn := (x * en.x + z * en.y).normalized()
		var tag := (ins.size() == 4 and i == 2)   # (the +z face: carved)
		var u0 := 0.0
		var u1 := p.distance_to(q)
		var c0 := col
		c0.a = 0.9 + 0.1 * float(i % 2)
		b.glow = 1.0 if tag else 0.0
		var pa := a + x * p.x + z * p.y
		var pb := a + x * q.x + z * q.y
		var uv := [Vector2(u0 + i * 0.05, 0.0), Vector2(u1 + i * 0.05, 0.0), Vector2(u1 + i * 0.05, len), Vector2(u0 + i * 0.05, len)]
		if tag:   # the face's own box onto the atlas: across = x (along the bar), up = the face's v
			uv = [Vector2(ins[0], ins[3]), Vector2(ins[0], ins[1]), Vector2(ins[2], ins[1]), Vector2(ins[2], ins[3])]
		var i0 := b.put(pa, nn, c0, uv[0])
		var i1 := b.put(pb, nn, c0, uv[1])
		var i2 := b.put(pb + ax * len, nn, c0, uv[2])
		var i3 := b.put(pa + ax * len, nn, c0, uv[3])
		b.tri(i0, i1, i2)
		b.tri(i0, i2, i3)
	for e2 in 2:   # end grain
		var o := a if e2 == 0 else c
		var nn := -ax if e2 == 0 else ax
		var ids := []
		for i in 8:
			var p: Vector2 = sec[i]
			ids.append(b.put(o + x * p.x + z * p.y, nn, col.darkened(0.2), Vector2(p.x, p.y)))
		for i in range(1, 7):
			b.tri(ids[0], ids[i], ids[i + 1])
	b.glow = 0.0
	b.sway0 = 0.0


# ---------------------------------------------------------------- the pieces

const INS := [  # the atlas's cells: [u0, v0, u1, v1] (two across, four down)
	[0.0, 0.0, 0.5, 0.25], [0.5, 0.0, 1.0, 0.25], [0.0, 0.25, 0.5, 0.5], [0.5, 0.25, 1.0, 0.5],
	[0.0, 0.5, 0.5, 0.75], [0.5, 0.5, 1.0, 0.75], [0.0, 0.75, 0.5, 1.0], [0.5, 0.75, 1.0, 1.0]]


static func _rng(id: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash(id)
	return r


# A round-topped headstone (1.05 x 1.2 x 0.3, no plinth): a raised border round it, a big skull in relief, a tablet
# with an epitaph under it.
static func _gravestone(root: Node3D, id: String) -> void:
	_add(root, id, func(b: Flora.Bag) -> void:
		_headstone(b, _rng(id), Transform3D(Basis(), Vector3(0, 0, -0.02)), 1.05, 1.2, 0.24, 0, 2.9, 0.655))


# Its body: slab, border, skull, tablet. `ins` = which epitaph; the skull at `skull_y` of the height, scale `ss`.
static func _headstone(b: Flora.Bag, rng: RandomNumberGenerator, xf: Transform3D, w: float, h: float, t: float, ins: int, ss: float, skull_y: float, top := "round") -> void:
	var outline := _round_top(w, h) if top == "round" else _pointed_top(w, h)
	var z1 := t * 0.5
	_slab(b, _chip(outline, rng, 4, 0.018), -t * 0.5, z1, 0.022, STONE, xf)
	var inset := 0.045
	var path := _round_top(w, h, inset) if top == "round" else _pointed_top(w, h, inset)
	_border(b, path, 0.07, z1 - 0.002, 0.032, STONE.lightened(0.02), xf)
	if top == "round":
		_skull_relief(b, 0.0, h * skull_y, z1 + 0.05, ss, 0.09, 0, STONE.lightened(0.03), xf)
		var tw := w * 0.58
		var th := h * 0.2
		_slab(b, _chip(_rect(tw, th, h * 0.13), rng, 2, 0.006), z1 - 0.004, z1 + 0.016, 0.008, STONE.lightened(0.05), xf, INS[ins])
	else:
		_cross_relief(b, 0.0, h * skull_y, z1, ss, STONE.lightened(0.04), xf)
		var tw := w * 0.56
		var th := h * 0.17
		_slab(b, _chip(_rect(tw, th, h * 0.11), rng, 2, 0.006), z1 - 0.004, z1 + 0.016, 0.008, STONE.lightened(0.05), xf, INS[ins])


# The plinth graves stand on: a low ledger slab with a step at the back for the stone. Chipped; one corner broken.
static func _plinth(b: Flora.Bag, rng: RandomNumberGenerator, broken: bool) -> void:
	var lay := Basis(Vector3.RIGHT, -PI * 0.5)   # (outlines drawn in x, y laid flat: y becomes -z)
	var low := [Vector2(-0.75, -0.375), Vector2(0.75, -0.375), Vector2(0.75, 0.375), Vector2(-0.75, 0.375)]
	var cut := []
	for p: Vector2 in low:
		cut.append(p)
	# a corner knocked off the front right
	cut[1] = Vector2(0.6, -0.375)
	cut.insert(2, Vector2(0.75, -0.24))
	cut.insert(2, Vector2(0.66, -0.3))
	if broken:
		# the back left corner knocked off too, its points in outline order (Ted, Dec 10: the plinth had no top or
		# underside: (-0.69, -0.31) went in after (-0.62, -0.375), the outline crossed itself and the triangulation
		# of its faces came back empty, leaving only the sides)
		cut.append(Vector2(-0.75, -0.2))
		cut.append(Vector2(-0.69, -0.31))
		cut[0] = Vector2(-0.62, -0.375)
	_slab(b, _chip(cut, rng, 6, 0.02), 0.0, 0.12, 0.015, STONE_DARK, Transform3D(lay, Vector3.ZERO))
	_slab(b, _chip([Vector2(-0.62, 0.02), Vector2(0.62, 0.02), Vector2(0.62, 0.36), Vector2(-0.62, 0.36)], rng, 3, 0.015), 0.12, 0.2, 0.012, STONE_DARK.lightened(0.04), Transform3D(lay, Vector3.ZERO))


# Grave A: the plinth, a round-topped stone on it with its border, a smaller skull and a longer epitaph.
static func _grave_a(root: Node3D, id: String) -> void:
	_add(root, id, func(b: Flora.Bag) -> void:
		var rng := _rng(id)
		_plinth(b, rng, false)
		_headstone(b, rng, Transform3D(Basis(), Vector3(0, 0.2, -0.19)), 1.05, 1.39, 0.24, 2, 2.7, 0.64))


# Grave A, broken: the stone snapped across, its top fallen back against the stub, pieces on the plinth.
static func _grave_a_broken(root: Node3D, id: String) -> void:
	_add(root, id, func(b: Flora.Bag) -> void:
		var rng := _rng(id)
		_plinth(b, rng, true)
		var w := 1.05
		var h := 1.39
		var t := 0.24
		var break_pts := [Vector2(w * 0.5, 0.62), Vector2(0.34, 0.66), Vector2(0.18, 0.6), Vector2(0.04, 0.71), Vector2(-0.12, 0.65), Vector2(-0.3, 0.74), Vector2(-w * 0.5, 0.7)]
		var full := _round_top(w, h)
		# the stub: its foot and its sides up to the break
		var stub := [Vector2(-w * 0.5, 0.0), Vector2(w * 0.5, 0.0)]
		stub.append_array(break_pts)
		var stand := Transform3D(Basis(), Vector3(0, 0.2, -0.19))
		_slab(b, _chip(stub, rng, 3, 0.015), -t * 0.5, t * 0.5, 0.014, STONE, stand)
		_border(b, [Vector2(w * 0.5 - 0.045, 0.6), Vector2(w * 0.5 - 0.045, 0.045), Vector2(-w * 0.5 + 0.045, 0.045), Vector2(-w * 0.5 + 0.045, 0.68)], 0.07, t * 0.5 - 0.002, 0.024, STONE.lightened(0.02), stand, true)
		_slab(b, _rect(w * 0.58, h * 0.2, h * 0.13), t * 0.5 - 0.004, t * 0.5 + 0.016, 0.008, STONE.lightened(0.05), stand, INS[4])
		# the top: the rest of the outline above the break, slipped sideways and tipped on the stub
		var top := []
		for k in range(2, full.size()):
			top.append(full[k])
		for k in range(break_pts.size() - 1, -1, -1):
			top.append(break_pts[k])
		var lean := Transform3D(Basis(Vector3.BACK, 0.11) * Basis(Vector3.RIGHT, 0.07), Vector3(-0.07, 0.2 + 0.64, -0.17)) * Transform3D(Basis(), Vector3(0, -0.66, 0))
		_slab(b, _chip(top, rng, 4, 0.02), -t * 0.5, t * 0.5, 0.014, STONE, lean)
		var arc := []
		for p: Vector2 in _round_top(w, h, 0.045):
			if p.y > 0.76:
				arc.append(p)
		_border(b, arc, 0.07, t * 0.5 - 0.002, 0.024, STONE.lightened(0.02), lean, true)
		_skull_relief(b, 0.0, h * 0.71, t * 0.5 + 0.05, 2.5, 0.09, 3, STONE.lightened(0.03), lean)
		# broken pieces lying on the plinth
		for k in 5:
			var s := rng.randf_range(0.04, 0.09)
			var shard := [Vector2(-s, -s * 0.6), Vector2(s * 0.8, -s * 0.7), Vector2(s, s * 0.3), Vector2(0.1 * s, s * 0.8), Vector2(-s * 0.9, s * 0.4)]
			var at := Vector3(rng.randf_range(-0.6, 0.6), 0.12 + s * 0.3, rng.randf_range(0.08, 0.3))
			_slab(b, shard, -s * 0.35, s * 0.35, s * 0.15, STONE.darkened(0.05), Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, -PI * 0.5 + rng.randf_range(-0.3, 0.3)), at)))


# Grave B: the plinth, a pointed stone with a cross in relief and a short epitaph.
static func _grave_b(root: Node3D, id: String) -> void:
	_add(root, id, func(b: Flora.Bag) -> void:
		var rng := _rng(id)
		_plinth(b, rng, false)
		_headstone(b, rng, Transform3D(Basis(), Vector3(0, 0.2, -0.19)), 0.95, 1.45, 0.24, 5, 1.05, 0.62, "pointed"))


# A wooden cross: a post and a crossbar halved into it, two nails, R.I.P. cut into the bar. `lean` tips it.
static func _wood_cross(b: Flora.Bag, rng: RandomNumberGenerator, xf: Transform3D, rope: bool) -> void:
	var from := b.v.size()
	var pw := 0.085
	var pd := 0.065
	_plank(b, Vector3(0, -0.06, 0), Vector3(0, 0.9, 0), pw, pd, WOOD, Vector3.RIGHT)
	var by := 0.6
	var bw := 0.6
	# R.I.P. cut into the bar's front face, toward its left end: the atlas's R.I.P. cell stretched along the whole
	# face so the letters come out 22 cm long (past the cell's edge the atlas is blank)
	_plank(b, Vector3(-bw * 0.5, by, pd * 0.5 + 0.024), Vector3(bw * 0.5, by, pd * 0.5 + 0.024), 0.08, 0.048, WOOD, Vector3.UP, [0.526, 0.453, 1.535, 0.327])
	for e: float in [-1.0, 1.0]:   # two nails through the bar
		var p := Vector3(e * 0.018, by + 0.022 * e, pd * 0.5 + 0.05)
		b.sway0 = M_IRON
		b.ball(p - Vector3(0, 0, 0.002), Vector3(0.0075, 0.0035, 0.0075), IRON, 8, 2, 6, Color(-1, 0, 0), Basis(Vector3.RIGHT, PI * 0.5), 0.5, 1.0)
		b.sway0 = 0.0
	if rope:   # a lashing round the joint: turns crossing over the bar's face corner to corner, behind the post
		b.sway0 = M_ROPE
		var zf := pd * 0.5 + 0.048 + 0.006   # (just over the bar's face)
		var zb := -pd * 0.5 - 0.005          # (just behind the post)
		var zc := (zf + zb) * 0.5
		var zr := (zf - zb) * 0.5
		for k in 4:
			var diag := Vector3(0.707, 0.707 if k < 2 else -0.707, 0)
			var shift := Vector3(-diag.y, diag.x, 0) * (0.008 * (k % 2) - 0.004)
			var pts := []
			var radii := []
			for m in 13:
				var a := TAU * m / 12.0
				pts.append(Vector3(0, by, zc) + shift + diag * cos(a) * 0.078 + Vector3(0, 0, zr) * sin(a))
				radii.append(0.0048)
			b.tube(pts, radii, ROPE.darkened(0.04 * k), 6, 0, Color(-1, 0, 0), true, false)
		b.sway0 = 0.0
	_move(b, from, xf)


static func _marker_a(root: Node3D, id: String) -> void:
	_add(root, id, func(b: Flora.Bag) -> void:
		var rng := _rng(id)
		_wood_cross(b, rng, Transform3D(Basis(Vector3.BACK, -0.12) * Basis(Vector3.RIGHT, 0.06), Vector3(0.0, 0.0, 0.0)), false))


# A wooden cross wedged upright with stones round its foot, lashed with rope.
static func _marker_b(root: Node3D, id: String) -> void:
	_add(root, id, func(b: Flora.Bag) -> void:
		var rng := _rng(id)
		_wood_cross(b, rng, Transform3D(Basis(Vector3.BACK, 0.03), Vector3(0, -0.02, -0.04)), true)
		for k in 7:   # the stones heaped round its foot
			var a := k * 2.4 + 0.3
			var s := rng.randf_range(0.05, 0.085)
			var at := Vector3(cos(a) * rng.randf_range(0.07, 0.13), s * 0.4, sin(a) * rng.randf_range(0.06, 0.11) + 0.04)
			var pts := []
			for m in 7:
				var ma := TAU * m / 7.0
				pts.append(Vector2(cos(ma), sin(ma)) * s * rng.randf_range(0.75, 1.1))
			_slab(b, pts, -s * 0.45, s * 0.45, s * 0.25, STONE_DARK.darkened(rng.randf_range(0.0, 0.15)), Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-1.8, -1.2)), at)))
