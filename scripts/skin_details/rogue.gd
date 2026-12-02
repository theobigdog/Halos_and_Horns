# Rogue details (rebuilt Dec 2, Ted's notes: "weird rectangles", knives that read as triangles, straps that "need to
# be detailed, badly", everything floating in front of the body pulled onto it).
#   head  - a tuft of white feathers tucked into the hair over the right ear, a gold star pinned flat in the hair.
#   upper - a stitched leather bandolier right round the body (over the right shoulder to the left hip) with a gold
#           buckle, three throwing knives in loops (bevelled blades, guards, wrapped grips, pommels), a glowing vial
#           of light and a flapped pouch; a sky-blue scarf knotted round the neck with two tails on the chest;
#           ivory wraps spiralling round both forearms; a gold star embroidered on the back of the cape; on the
#           belt (it is part of the body mesh, so it comes with this piece): a sun medallion on the pouch, a
#           dagger in a gold-tipped sheath tucked through the belt across the skirt, a flapped pouch at the side.
#   lower - laced boots with eyelets and a bow, turned-down stitched leather cuffs and gold toe caps.
# (Dec 2: the old horn-like gold peak on the hood, the box trim, the floating clasp, the gold rings round the boots and
# forearms are gone. Nothing here is horn-like: angels wear halos.)
# Nothing is placed by eye: every piece is laid on the KayKit meshes' own surfaces, found by casting rays at them
# (TriangleMesh, model space). Everything is model space (KayKit units, +Z front, +X the character's left) through
# space(), which undoes the bone's rest pose. Each slot is one merged mesh per bone with one material (the kind of
# surface rides in the vertex colour's alpha), built once and cached.
extends RefCounted

const GLB := "res://assets/kaykit_characters/adventurers/%s.glb"

# Colours as seen (the shader turns them linear).
const GOLD := Color(1.0, 0.78, 0.32)
const IVORY := Color(0.95, 0.91, 0.8)
const SKY := Color(0.52, 0.77, 0.98)
const LEATHER := Color(0.46, 0.28, 0.16)
const DARK_LEATHER := Color(0.3, 0.18, 0.11)
const STEEL := Color(0.82, 0.85, 0.9)
const LIGHT := Color(1.0, 0.9, 0.55)

# Surface kinds (vertex colour alpha), drawn by SHADER.
const CLOTH := 1.0      # cloth or plain leather: a fine grain
const STITCHED := 0.85  # leather strap: burnished edges and a row of stitches each side (UV.x along, UV.y across)
const STEELY := 0.7     # polished steel
const BRAID := 0.55     # gold braid (UV like STITCHED)
const GILT := 0.45      # gold
const GLOWING := 0.25   # light (ember(): hot core, dark rim)
const FEATHER := 0.05   # feather vane (UV.x along, UV.y across)

static var _cache := {}   # meshes, surfaces, the material (built once)

const SHADER := """
shader_type spatial;
varying vec3 lp;
void vertex() { lp = VERTEX; }
float rg_h(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float rg_n(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(rg_h(i), rg_h(i + vec3(1, 0, 0)), f.x), mix(rg_h(i + vec3(0, 1, 0)), rg_h(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(rg_h(i + vec3(0, 0, 1)), rg_h(i + vec3(1, 0, 1)), f.x), mix(rg_h(i + vec3(0, 1, 1)), rg_h(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
%s
void fragment() {
	vec3 c = pow(clamp(COLOR.rgb, 0.0, 1.0), vec3(2.2));
	float k = COLOR.a;
	float rough = 0.8;
	float metal = 0.0;
	vec3 em = vec3(0.0);
	if (k > 0.92) {
		c *= 0.88 + 0.24 * rg_n(lp * 140.0);
	} else if (k > 0.78) {
		float e = min(UV.y, 1.0 - UV.y);
		c *= mix(0.55, 1.0, smoothstep(0.02, 0.17, e));
		c *= 0.86 + 0.28 * rg_n(lp * 160.0);
		float row = 1.0 - smoothstep(0.03, 0.06, abs(e - 0.21));
		float dash = smoothstep(0.25, 0.33, fract(UV.x)) * (1.0 - smoothstep(0.72, 0.8, fract(UV.x)));
		c = mix(c * (1.0 - 0.35 * row), pow(vec3(0.92, 0.85, 0.66), vec3(2.2)), row * dash);
		rough = 0.62;
	} else if (k > 0.62) {
		float sheen = rg_n(lp * vec3(30.0, 400.0, 30.0));
		c *= 0.85 + 0.25 * sheen;
		metal = 0.45;
		rough = 0.2 + 0.12 * sheen;
		em = c * 0.12;
	} else if (k > 0.5) {
		float e = min(UV.y, 1.0 - UV.y);
		float tw = sin((UV.x * 1.0 + UV.y * 1.6) * 6.2832 * 2.0);
		c *= 0.72 + 0.28 * smoothstep(-0.6, 0.8, tw);
		c *= mix(0.65, 1.0, smoothstep(0.0, 0.15, e));
		metal = 0.5;
		rough = 0.35;
		em = c * 0.1;
	} else if (k > 0.35) {
		c *= 0.9 + 0.15 * rg_n(lp * 220.0);
		metal = 0.5;
		rough = 0.28;
		em = c * 0.12;
	} else if (k > 0.15) {
		vec3 ep = vec3(UV * 0.2, 0.0) + lp * 0.02;
		em = ember(c, ep, NORMAL, VIEW) * 2.2;
		c = em * 0.25;
		rough = 0.2;
	} else {
		float across = abs(UV.y - 0.5) * 2.0;
		float barb = sin((UV.x * 26.0 - across * 7.0) * 6.2832);
		c *= 0.86 + 0.14 * smoothstep(-0.2, 0.9, barb);
		c *= mix(0.78, 1.0, smoothstep(0.0, 0.12, across));
		rough = 0.85;
		em = c * 0.08;
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	METALLIC = metal;
	EMISSION = em;
}
"""


static func material() -> ShaderMaterial:
	if not _cache.has("material"):
		var sh := Shader.new()
		sh.code = SHADER % load("res://scripts/skin_details/ember_glsl.gd").GLSL
		var m := ShaderMaterial.new()
		m.shader = sh
		_cache["material"] = m
	return _cache["material"]


# ---------------- the kit: one SurfaceTool, shapes made of rings ----------------

class Kit:
	var st := SurfaceTool.new()
	var g := 0
	var tris := 0

	func _init() -> void:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		grp()

	# A new smoothing group: normals are only averaged inside one.
	func grp() -> void:
		g += 1
		st.set_smooth_group(g)

	# One triangle, wound to face `out` (Godot's front faces are clockwise seen from outside).
	func tri(a: Vector3, b: Vector3, c: Vector3, col: Color, out: Vector3, ua := Vector2.ZERO, ub := Vector2.ZERO, uc := Vector2.ZERO) -> void:
		var cr := (b - a).cross(c - a)
		if cr.length_squared() < 1e-14:
			return
		if cr.dot(out) > 0.0:
			var t := b
			b = c
			c = t
			var tu := ub
			ub = uc
			uc = tu
		st.set_color(col)
		st.set_uv(ua)
		st.add_vertex(a)
		st.set_uv(ub)
		st.add_vertex(b)
		st.set_uv(uc)
		st.add_vertex(c)
		tris += 1

	# Rings of points (all the same count) joined into a skin. facet: each strip between two columns is its own
	# face (crisp edges, still smooth along the length). caps close both ends.
	func loft(rings: Array, col: Color, closed := true, facet := false, caps := true, uvs: Array = []) -> void:
		var n: int = (rings[0] as PackedVector3Array).size()
		var cen := []
		for r in rings:
			var s := Vector3.ZERO
			for p in r:
				s += p
			cen.append(s / float(n))
		var cols := n if closed else n - 1
		if not facet:
			grp()
		for j in cols:
			if facet:
				grp()
			var j2 := (j + 1) % n
			for i in rings.size() - 1:
				var a: Vector3 = rings[i][j]
				var b: Vector3 = rings[i][j2]
				var c: Vector3 = rings[i + 1][j2]
				var d: Vector3 = rings[i + 1][j]
				var out: Vector3 = (a + b + c + d) * 0.25 - (cen[i] + cen[i + 1]) * 0.5
				if uvs.is_empty():
					tri(a, b, c, col, out)
					tri(a, c, d, col, out)
				else:
					tri(a, b, c, col, out, uvs[i][j], uvs[i][j2], uvs[i + 1][j2])
					tri(a, c, d, col, out, uvs[i][j], uvs[i + 1][j2], uvs[i + 1][j])
		if caps:
			for e in [0, rings.size() - 1]:
				var o: int = 1 if e == 0 else rings.size() - 2
				var out: Vector3 = cen[e] - cen[o]
				if out.length_squared() < 1e-12:
					continue
				grp()
				for j in n:
					var uc := Vector2.ZERO
					if not uvs.is_empty():
						uc = uvs[e][j]
					tri(cen[e], rings[e][j], rings[e][(j + 1) % n], col, out, uc, uc, uc)
		grp()

	# A lathe round local +Y: prof is Vector2(radius, height), listed bottom to top.
	func lathe(xf: Transform3D, prof: Array, segs: int, col: Color, uv := Vector2.ZERO) -> void:
		var rings := []
		var uvs := []
		for p in prof:
			var r := PackedVector3Array()
			var u := []
			for s in segs:
				var a := TAU * s / segs
				r.append(xf * Vector3(cos(a) * p.x, p.y, sin(a) * p.x))
				u.append(uv + Vector2(cos(a), sin(a)))
			rings.append(r)
			uvs.append(u)
		loft(rings, col, true, false, true, uvs if uv != Vector2.ZERO else [])

	# A cross-section (x across, y up off the surface) carried along a path; ups[i] is the surface's normal there.
	# UV.x is the distance along / uv_len, UV.y across 0..1. scales (optional) narrow the section along the way.
	func sweep(path: Array, ups: Array, sec: PackedVector2Array, col: Color, closed := false, facet := true, scales: Array = [], uv_len := 0.03) -> void:
		var rings := []
		var uvs := []
		var w0 := INF
		var w1 := -INF
		for q in sec:
			w0 = minf(w0, q.x)
			w1 = maxf(w1, q.x)
		var dist := 0.0
		var m := path.size()
		for i in m:
			var p: Vector3 = path[i]
			var nx: Vector3 = path[(i + 1) % m] if closed or i < m - 1 else p
			var pv: Vector3 = path[(i - 1 + m) % m] if closed or i > 0 else p
			var t := (nx - pv).normalized()
			var up: Vector3 = ups[i]
			up = (up - t * up.dot(t)).normalized()
			var side := t.cross(up)
			if i > 0:
				dist += p.distance_to(path[i - 1])
			var kx: float = scales[i] if not scales.is_empty() else 1.0
			var ky := lerpf(1.0, kx, 0.5)
			var r := PackedVector3Array()
			var u := []
			for q in sec:
				r.append(p + side * q.x * kx + up * q.y * ky)
				u.append(Vector2(dist / uv_len, (q.x - w0) / (w1 - w0)))
			rings.append(r)
			uvs.append(u)
		if closed:
			rings.append(rings[0])
			var u2 := []
			for q in uvs[0]:
				u2.append(Vector2((dist + path[m - 1].distance_to(path[0])) / uv_len, q.y))
			uvs.append(u2)
		loft(rings, col, true, facet, not closed, uvs)

	func commit() -> ArrayMesh:
		st.generate_normals()
		return st.commit()


# Cross-sections for Kit.sweep. A flat strap with chamfered edges, its underside a little into the surface.
static func band(w: float, t: float) -> PackedVector2Array:
	var c := minf(t * 0.45, w * 0.2)
	var b := -t * 0.3
	return PackedVector2Array([Vector2(-w / 2, b), Vector2(w / 2, b), Vector2(w / 2, t - c),
		Vector2(w / 2 - c, t), Vector2(-w / 2 + c, t), Vector2(-w / 2, t - c)])


# A soft, puffed section (cloth), flat underneath.
static func puff(w: float, t: float, n := 8) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		var a := PI * i / (n - 1)
		out.append(Vector2(-cos(a) * w / 2, -t * 0.25 + sin(a) * t * 1.25))
	return out


static func circle(r: float, n := 6) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		out.append(Vector2(cos(a) * r, sin(a) * r + r * 0.6))
	return out


static func k(c: Color, kind: float) -> Color:
	return Color(c.r, c.g, c.b, kind)


# ---------------- surfaces of the KayKit meshes ----------------

# The named parts of one KayKit character as a TriangleMesh in model space (rest pose).
static func surface(c: String, parts: Array) -> TriangleMesh:
	var key := "tm:%s:%s" % [c, ",".join(parts)]
	if _cache.has(key):
		return _cache[key]
	var faces := PackedVector3Array()
	var root := (load(GLB % c) as PackedScene).instantiate()
	var sk: Skeleton3D = root.find_children("*", "Skeleton3D", true, false)[0]
	for ch in sk.get_children():
		var list := []
		if ch is MeshInstance3D:
			list.append([ch, ch.transform])
		elif ch is BoneAttachment3D:
			var rest := sk.get_bone_global_rest(sk.find_bone(ch.bone_name))
			for m in ch.get_children():
				if m is MeshInstance3D:
					list.append([m, rest * m.transform])
		for e in list:
			var mi: MeshInstance3D = e[0]
			var ok := false
			for p in parts:
				if String(mi.name).ends_with(p):
					ok = true
			if not ok:
				continue
			var xf: Transform3D = e[1]
			for v in mi.mesh.get_faces():
				faces.append(xf * v)
	root.free()
	var tm := TriangleMesh.new()
	tm.create_from_faces(faces)
	_cache[key] = tm
	return tm


# The first surface a ray meets: [point, normal facing the ray], or [] for a miss.
static func hit(tm: TriangleMesh, from: Vector3, dir: Vector3) -> Array:
	dir = dir.normalized()
	var r := tm.intersect_ray(from, dir)
	if r.is_empty():
		return []
	var n: Vector3 = (r["normal"] as Vector3).normalized()
	if n.dot(dir) > 0.0:
		n = -n
	return [r["position"], n]


# Where the surface is seen from `centre + dir * 2` looking back at `centre`.
static func onto(tm: TriangleMesh, centre: Vector3, dir: Vector3) -> Array:
	return hit(tm, centre + dir.normalized() * 2.0, -dir)


# A path of [point, normal] pairs evened out to steps of about `step`, normals smoothed. Points sit on the surface.
static func even(pts: Array, ns: Array, step: float, closed: bool) -> Array:
	var tot := 0.0
	var seg := []
	var m := pts.size()
	var last := m if closed else m - 1
	for i in last:
		var l: float = (pts[(i + 1) % m] - pts[i]).length()
		seg.append(l)
		tot += l
	var count := maxi(int(round(tot / step)), 2)
	var op := []
	var on := []
	var at := 0
	var acc := 0.0
	var total_pts := count if closed else count + 1
	for s in total_pts:
		var want := tot * s / count
		while at < seg.size() - 1 and acc + seg[at] < want:
			acc += seg[at]
			at += 1
		var f := clampf((want - acc) / maxf(seg[at], 1e-6), 0.0, 1.0)
		op.append((pts[at] as Vector3).lerp(pts[(at + 1) % m], f))
		on.append((ns[at] as Vector3).lerp(ns[(at + 1) % m], f).normalized())
	for it in 3:
		var sm := []
		for i in on.size():
			var a: Vector3 = on[(i - 1 + on.size()) % on.size()] if closed or i > 0 else on[i]
			var b: Vector3 = on[(i + 1) % on.size()] if closed or i < on.size() - 1 else on[i]
			sm.append((a + on[i] * 2.0 + b).normalized())
		on = sm
	return [op, on]


# Strap points bridged over hollows a little (stiff leather), never inside the surface.
static func stiffen(tm: TriangleMesh, pts: Array, ns: Array, closed: bool) -> Array:
	var out := []
	for i in pts.size():
		var a: Vector3 = pts[(i - 1 + pts.size()) % pts.size()] if closed or i > 0 else pts[i]
		var b: Vector3 = pts[(i + 1) % pts.size()] if closed or i < pts.size() - 1 else pts[i]
		var p: Vector3 = (a + pts[i] * 2.0 + b) * 0.25
		var n: Vector3 = ns[i]
		var h := hit(tm, p + n * 0.3, -n)
		if not h.is_empty() and (h[0] - p).dot(n) > 0.0:
			p = h[0]
		out.append(p)
	return out


# A plate lying on a surface (a star, a disc, a ring): `outline` (2D, in the frame x/y) laid onto tm around `o`
# seen along `n`, standing `h` proud plus `dome` at the middle; its edge sinks into the surface. inner > 0 makes a
# ring (the outline scaled by `inner` is the hole).
static func plate(kt: Kit, tm: TriangleMesh, o: Vector3, n: Vector3, xdir: Vector3, outline: PackedVector2Array, h: float, dome: float, col: Color, inner := 0.0, steps := 2) -> void:
	n = n.normalized()
	var x := (xdir - n * xdir.dot(n)).normalized()
	var y := n.cross(x)
	var tops := []
	var sunk := []
	var uvs := []
	for s in steps + 1:
		var f := lerpf(inner, 1.0, float(s) / steps)
		var ring := PackedVector3Array()
		var low := PackedVector3Array()
		var u := []
		for q in outline:
			var q2: Vector2 = q * f
			var base := o + x * q2.x + y * q2.y
			var hh := hit(tm, base + n * 0.3, -n)
			var sp: Vector3 = hh[0] if not hh.is_empty() else base
			var sn: Vector3 = hh[1] if not hh.is_empty() else n
			var d := 1.0 - f * f if inner <= 0.0 else sin(PI * (float(s) / steps))
			ring.append(sp + sn * (h + dome * d))
			low.append(sp - sn * 0.006)
			u.append(Vector2(atan2(q.y, q.x) / TAU * 8.0, float(s) / steps))
		tops.append(ring)
		sunk.append(low)
		uvs.append(u)
	var m := outline.size()
	kt.grp()
	for s in steps:
		for j in m:
			var j2 := (j + 1) % m
			kt.tri(tops[s][j], tops[s][j2], tops[s + 1][j2], col, n, uvs[s][j], uvs[s][j2], uvs[s + 1][j2])
			kt.tri(tops[s][j], tops[s + 1][j2], tops[s + 1][j], col, n, uvs[s][j], uvs[s + 1][j2], uvs[s + 1][j])
	var edges := [steps] if inner <= 0.0 else [steps, 0]
	for e in edges:
		kt.grp()
		for j in m:
			var j2 := (j + 1) % m
			var mid: Vector3 = (tops[e][j] + tops[e][j2]) * 0.5
			var out := (mid - o) - n * (mid - o).dot(n)
			if e == 0:
				out = -out
			kt.tri(tops[e][j], tops[e][j2], sunk[e][j2], col, out)
			kt.tri(tops[e][j], sunk[e][j2], sunk[e][j], col, out)
	kt.grp()


static func star_outline(r: float, points := 5, inner := 0.45, spin := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in points * 2:
		var a := PI * 0.5 + spin + TAU * i / (points * 2)
		var rr := r if i % 2 == 0 else r * inner
		out.append(Vector2(cos(a), sin(a)) * rr)
	return out


static func disc_outline(r: float, n := 12) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		out.append(Vector2(cos(a), sin(a)) * r)
	return out


# A frame on a surface: x across, y "up" along the surface, z out of it.
static func frame(o: Vector3, n: Vector3, up: Vector3) -> Transform3D:
	n = n.normalized()
	var y := (up - n * up.dot(n)).normalized()
	var x := y.cross(n)
	return Transform3D(Basis(x, y, n), o)


# ---------------- things (each made standing in its own frame, then placed) ----------------

# A throwing knife: tip down at y = -blade, the guard at 0, the grip up to `grip`, the flat of the blade facing +z.
static func knife(kt: Kit, xf: Transform3D, blade := 0.15, w := 0.024, grip := 0.07, guard_col := GOLD) -> void:
	var steel := k(STEEL, STEELY)
	# the blade: a flat middle and a bevel down to each edge, leaf-shaped, to a point (facets = crisp bevels)
	var rings := []
	var n := 7
	for i in n + 1:
		var u := float(i) / n
		var hw := w * 0.5 * (1.0 - pow(u, 2.3)) * (1.0 + 0.22 * sin(u * PI))
		if i == 0:
			hw = w * 0.42
		var th := 0.0055 * (1.0 - u * 0.75)
		var yy := -u * blade
		var r := PackedVector3Array([Vector3(-hw, yy, 0), Vector3(-hw * 0.4, yy, th), Vector3(hw * 0.4, yy, th),
			Vector3(hw, yy, 0), Vector3(hw * 0.4, yy, -th), Vector3(-hw * 0.4, yy, -th)])
		for j in r.size():
			r[j] = xf * r[j]
		rings.append(r)
	kt.loft(rings, steel, true, true, true)
	# the guard: a short bar across with knobbed ends
	var gx := xf * Transform3D(Basis(Vector3(0, 1, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1)), Vector3(0, 0.004, 0))
	kt.lathe(gx, [Vector2(0.0, -0.036), Vector2(0.007, -0.034), Vector2(0.009, -0.028), Vector2(0.0065, -0.018),
		Vector2(0.0075, 0.0), Vector2(0.0065, 0.018), Vector2(0.009, 0.028), Vector2(0.007, 0.034), Vector2(0.0, 0.036)],
		6, k(guard_col, GILT))
	# the grip: a cord wrapped round it (ridged)
	var prof := [Vector2(0.0085, 0.008)]
	var wraps := 5
	for j in wraps * 2 + 1:
		var yy := lerpf(0.012, grip - 0.004, float(j) / (wraps * 2))
		prof.append(Vector2(0.0105 if j % 2 == 0 else 0.0125, yy))
	prof.append(Vector2(0.0085, grip))
	kt.lathe(xf, prof, 6, k(DARK_LEATHER, CLOTH))
	# the pommel: a neck and a ball
	kt.lathe(xf, [Vector2(0.0, grip - 0.002), Vector2(0.008, grip), Vector2(0.006, grip + 0.006), Vector2(0.012, grip + 0.012),
		Vector2(0.014, grip + 0.019), Vector2(0.011, grip + 0.027), Vector2(0.0, grip + 0.031)], 6, k(guard_col, GILT))


# A leather loop round something `r` thick at local height y (in the thing's frame), flat side against the strap.
static func loop(kt: Kit, xf: Transform3D, y: float, rx: float, rz: float, w: float, col: Color) -> void:
	var path := []
	var ups := []
	for i in 8:
		var a := TAU * i / 8
		var p := Vector3(cos(a) * rx, y, sin(a) * rz - rz * 0.15)
		path.append(xf * p)
		ups.append((xf.basis * Vector3(cos(a) / rx, 0, sin(a) / rz)).normalized())
	# (the band's width runs along the knife: sweep's side is tangent x up)
	kt.sweep(path, ups, band(w, 0.006), col, true, true)


# A frame for a long straight thing lying on a surface: its line runs along `up` (from y0 to y1 in its own y)
# through `o`, and it is lifted along n until it rests on the highest point under it, `clear` above that.
static func rest_on(tm: TriangleMesh, o: Vector3, n: Vector3, up: Vector3, y0: float, y1: float, clear: float) -> Transform3D:
	var f := frame(o, n, up)
	var top := -INF
	var y := y0
	while y <= y1 + 0.001:
		for x in [-0.02, 0.0, 0.02]:
			var p := f * Vector3(x, y, 0)
			var h := hit(tm, p + f.basis.z * 0.4, -f.basis.z)
			if not h.is_empty():
				top = maxf(top, (h[0] - o).dot(f.basis.z))
		y += 0.015
	if top > -INF:
		f.origin = o + f.basis.z * (top + clear)
	return f


# A soft leather pouch with a flap and a gold stud: its back on the frame's xy plane, the front toward +z.
static func pouch(kt: Kit, px: Transform3D, w := 0.116, ht := 0.1, d := 0.06) -> void:
	var rings := []
	for i in 7:
		var u := float(i) / 6
		var yy := lerpf(ht / 2, -ht / 2, u)
		var bul := 1.0 + 0.12 * sin(u * PI)
		var low := 1.0 if u < 0.7 else 1.0 - (u - 0.7) * 1.1
		var r := PackedVector3Array()
		for j in 10:
			var a := TAU * j / 10
			var q := Vector2(cos(a), sin(a))
			var sq := Vector2(signf(q.x) * pow(absf(q.x), 0.6), signf(q.y) * pow(absf(q.y), 0.6))
			r.append(px * Vector3(sq.x * w / 2 * bul * low, yy, d / 2 + sq.y * d / 2 * bul * low))
		rings.append(r)
	kt.loft(rings, k(LEATHER, CLOTH), true, false, true)
	# the flap: from the back over the top and down the front
	var flap := []
	var fups := []
	var fsc := []
	var t := ht / 2
	for q in [Vector2(t, 0.004), Vector2(t + 0.008, d * 0.33), Vector2(t + 0.009, d * 0.7), Vector2(t + 0.002, d * 1.03),
			Vector2(t - 0.016, d * 1.13), Vector2(t - 0.038, d * 1.13), Vector2(t - 0.056, d * 1.1)]:
		flap.append(px * Vector3(0, q.x, q.y))
		fups.append((px.basis * Vector3(0, q.x - t + 0.02, q.y - d / 2)).normalized())
		fsc.append(1.0 if q.x > t - 0.05 else 0.8)
	kt.sweep(flap, fups, band(w + 0.008, 0.008), k(LEATHER, STITCHED), false, true, fsc)
	stud(kt, px, Vector3(0, t - 0.038, d * 1.13 + 0.004), 0.01)


# A cut sky-blue stone facing +z of xf, set in a thin gold bezel: flat facets.
static func gem(kt: Kit, xf: Transform3D, r: float) -> void:
	var rings := []
	for q in [Vector2(r * 1.12, -0.004), Vector2(r * 1.12, 0.002), Vector2(r, 0.004), Vector2(r * 0.85, r * 0.45), Vector2(r * 0.45, r * 0.7)]:
		var ring := PackedVector3Array()
		for j in 8:
			var a := TAU * (j + 0.5) / 8
			ring.append(xf * Vector3(cos(a) * q.x, sin(a) * q.x, q.y))
		rings.append(ring)
	kt.loft(rings.slice(0, 3), k(GOLD, GILT), true, false, false)
	kt.loft(rings.slice(2), k(SKY, STEELY), true, true, true)


# A small gold stud facing +z of xf at local p.
static func stud(kt: Kit, xf: Transform3D, p: Vector3, r := 0.009) -> void:
	var sx := xf * Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0)), p)
	kt.lathe(sx, [Vector2(r, -0.002), Vector2(r, 0.002), Vector2(r * 0.75, r * 0.5), Vector2(0.0, r * 0.7)], 6, k(GOLD, GILT))


# A feather along local +Y (base at 0), the vane facing +z, with a slight curl back.
static func plume(kt: Kit, xf: Transform3D, length: float, width: float, col: Color) -> void:
	var path := []
	var ups := []
	var scales := []
	var n := 9
	for i in n + 1:
		var u := float(i) / n
		var curl := 0.16 * length * u * u
		path.append(xf * Vector3(0.0, u * length, -curl))
		ups.append(xf.basis * Vector3(0, -0.3 * u, 1).normalized())
		scales.append(maxf(sin(PI * pow(u, 0.75)) * (1.0 - 0.2 * u), 0.04))
	var sec := PackedVector2Array([Vector2(-width / 2, 0), Vector2(0, width * 0.06), Vector2(width / 2, 0), Vector2(0, -width * 0.06)])
	kt.sweep(path, ups, sec, k(col, FEATHER), false, true, scales, length)
	# the quill
	var q := []
	var qu := []
	for i in 4:
		var u := float(i) / 3.0 * 0.75
		q.append(xf * Vector3(0.0, -0.03 + u * length, -0.16 * length * u * u + width * 0.03))
		qu.append(xf.basis * Vector3(0, 0, 1))
	kt.sweep(q, qu, circle(0.005, 5), k(Color(0.98, 0.95, 0.85), CLOTH), false, false, [1.0, 0.9, 0.6, 0.3])


# A tuft of three feathers bound with gold, base at the origin of xf, growing along its +Y.
static func tuft(kt: Kit, xf: Transform3D, size := 1.0) -> void:
	var s := xf.scaled_local(Vector3.ONE * size)
	plume(kt, s * Transform3D(Basis.from_euler(Vector3(0, 0, deg_to_rad(6))), Vector3.ZERO), 0.46, 0.17, Color(1, 1, 0.97))
	plume(kt, s * Transform3D(Basis.from_euler(Vector3(deg_to_rad(-8), deg_to_rad(25), deg_to_rad(-24))), Vector3(0.015, 0, -0.015)), 0.36, 0.15, Color(1, 1, 0.97))
	plume(kt, s * Transform3D(Basis.from_euler(Vector3(deg_to_rad(8), deg_to_rad(-20), deg_to_rad(30))), Vector3(-0.015, 0, 0.015)), 0.29, 0.13, SKY)
	kt.lathe(s, [Vector2(0.0, -0.03), Vector2(0.026, -0.028), Vector2(0.03, -0.01), Vector2(0.027, 0.02), Vector2(0.022, 0.035), Vector2(0.0, 0.038)], 10, k(GOLD, GILT))


# ---------------- attaching ----------------

# A node under `parent` (a BoneAttachment3D for `bone`) in which coordinates are model-space.
static func space(sk: Skeleton3D, parent: Node3D, bone: String) -> Node3D:
	var n := Node3D.new()
	var i := sk.find_bone(bone)
	if i >= 0:
		n.transform = sk.get_bone_global_rest(i).affine_inverse()
	parent.add_child(n)
	return n


# A new attachment on `bone`, returning its model-space node.
static func limb(sk: Skeleton3D, bone: String) -> Node3D:
	var att := BoneAttachment3D.new()
	att.name = "Details_" + bone.replace(".", "_")
	att.bone_name = bone
	sk.add_child(att)
	return space(sk, att, bone)


# Puts the cached meshes of one slot on their bones: `built` is bone -> ArrayMesh; the slot's own bone uses att.
static func attach(sk: Skeleton3D, att: BoneAttachment3D, built: Dictionary) -> void:
	for bone in built:
		var s := space(sk, att, bone) if bone == att.bone_name else limb(sk, bone)
		var mi := MeshInstance3D.new()
		mi.name = "Rogue_" + String(bone).replace(".", "_")
		mi.mesh = built[bone]
		mi.material_override = material()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s.add_child(mi)


static func _commit(kits: Dictionary) -> Dictionary:
	var out := {}
	for bone in kits:
		var kt: Kit = kits[bone]
		if kt.tris > 0:
			out[bone] = kt.commit()
	return out


# ---------------- the Rogue ----------------

static func head(sk: Skeleton3D, att: BoneAttachment3D, role: String, bare: bool) -> void:
	if not _cache.has("head"):
		var kt := Kit.new()
		var hair := surface("Rogue", ["_Head"])
		var centre := Vector3(0, 1.72, 0.0)
		# white feathers tucked into the hair over the right ear (character's right = -X): the binding sunk in
		var h := onto(hair, centre, Vector3(-0.85, 0.5, -0.15))
		if not h.is_empty():
			var n: Vector3 = h[1]
			var up := Vector3(-0.5, 1.0, -0.25).normalized()
			var f := frame(h[0] - n * 0.02, n, up)
			# grow out along the hair, leaning off it a little
			var lean := Transform3D(Basis(f.basis.x, (f.basis.y * 0.85 + n * 0.35).normalized(), f.basis.z).orthonormalized(), f.origin)
			tuft(kt, lean, 0.95)
		# a gold star pinned flat in the hair on the other side of the parting, a sky stone in its middle
		var s := onto(hair, centre, Vector3(0.55, 0.62, 0.55))
		if not s.is_empty():
			plate(kt, hair, s[0], s[1], Vector3(1, 0.3, -0.4), star_outline(0.075, 5, 0.46), 0.008, 0.014, k(GOLD, GILT))
			gem(kt, frame(s[0] + s[1] * 0.017, s[1], Vector3.UP), 0.021)
		_cache["head"] = _commit({"head": kt})
	attach(sk, att, _cache["head"])


# The bandolier's path right round the body: [points, normals], hip side first, up the front, over the right
# shoulder and down the back.
static func bandolier_path() -> Array:
	if _cache.has("band_path"):
		return _cache["band_path"]
	var body := surface("Rogue", ["_Body"])
	var top := Vector3(-0.13, 1.25, 0.0)
	var bot := Vector3(0.36, 0.68, 0.0)
	var c := (top + bot) * 0.5
	var u := (bot - top).normalized()
	var pts := []
	var ns := []
	for i in 96:
		var a := TAU * i / 96
		var d := u * cos(a) + Vector3(0, 0, 1) * sin(a)
		var h := onto(body, c, d)
		if not h.is_empty():
			pts.append(h[0])
			ns.append(h[1])
	var ev := even(pts, ns, 0.035, true)
	var p := stiffen(body, ev[0], ev[1], true)
	p = stiffen(body, p, ev[1], true)
	_cache["band_path"] = [p, ev[1]]
	return _cache["band_path"]


# The strap's frame at the front point nearest height y: [point on the strap's face, normal, along (toward the
# hip), across (upward side)].
static func strap_at(path: Array, y: float, t: float) -> Array:
	var pts: Array = path[0]
	var ns: Array = path[1]
	var best := 0
	var bd := INF
	for i in pts.size():
		var p: Vector3 = pts[i]
		if p.z > 0.15 and absf(p.y - y) < bd:
			bd = absf(p.y - y)
			best = i
	var m := pts.size()
	var along: Vector3 = (pts[(best - 1 + m) % m] - pts[(best + 1) % m]).normalized()
	var n: Vector3 = ns[best]
	along = (along - n * along.dot(n)).normalized()
	var across := along.cross(n)
	if across.y < 0.0:
		across = -across
	return [pts[best] + n * t, n, along, across]


static func upper(sk: Skeleton3D, att: BoneAttachment3D, role: String, bare: bool) -> void:
	var key := "upper_%s" % bare
	if not _cache.has(key):
		var kt := Kit.new()
		var body := surface("Rogue", ["_Body"])
		var leather := k(LEATHER, STITCHED)
		var plain := k(LEATHER, CLOTH)
		var dark := k(DARK_LEATHER, CLOTH)
		var gold := k(GOLD, GILT)
		# --- the bandolier
		var bp := bandolier_path()
		var bw := 0.1
		var bt := 0.016
		kt.sweep(bp[0], bp[1], band(bw, bt), leather, true, true)
		# a gold buckle high on the chest: a rounded frame, its bar and prong, the strap's end tucked under it
		var b := strap_at(bp, 1.045, bt)
		var bx := Transform3D(Basis(b[3], -b[2], b[1]), b[0])   # (x across the strap, y toward the shoulder)
		var frame_path := []
		var frame_ups := []
		for i in 20:
			var a := TAU * i / 20
			var q := Vector2(cos(a), sin(a))
			var sq := Vector2(signf(q.x) * pow(absf(q.x), 0.55), signf(q.y) * pow(absf(q.y), 0.55))
			frame_path.append(bx * Vector3(sq.x * 0.068, sq.y * 0.048, 0.006))
			frame_ups.append(b[1])
		kt.sweep(frame_path, frame_ups, circle(0.0075, 6), gold, true, false)
		kt.lathe(bx * Transform3D(Basis(Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)), Vector3(0, -0.012, 0.008)),
			[Vector2(0.0, -0.07), Vector2(0.006, -0.068), Vector2(0.006, 0.068), Vector2(0.0, 0.07)], 6, gold)
		kt.sweep([bx * Vector3(0, -0.012, 0.012), bx * Vector3(0, 0.02, 0.012), bx * Vector3(0, 0.05, 0.005)],
			[b[1], b[1], b[1]], circle(0.004, 5), gold, false, false, [1.0, 1.0, 0.8])
		# the strap's tongue end lying over it, with two holes punched (dark studs)
		var tongue := []
		var tups := []
		for i in 6:
			tongue.append(bx * Vector3(0, -0.012 + 0.024 * i, 0.003 + 0.002 * i))
			tups.append(b[1])
		kt.sweep(tongue, tups, band(bw * 0.86, bt * 0.8), leather, false, true, [1.0, 1.0, 1.0, 1.0, 0.95, 0.7])
		# --- three throwing knives below the buckle, across the strap, grips up: a loop round each grip and one
		# round each blade just under the guard hold them, the bevelled blades bare
		for ky in [0.95, 0.875, 0.8]:
			var s := strap_at(bp, ky, bt)
			var kn := Transform3D(Basis(s[3].cross(s[1]), s[3], s[1]), s[0] + s[1] * 0.0125 + s[3] * 0.02)
			knife(kt, kn, 0.145, 0.034, 0.062)
			loop(kt, kn, 0.032, 0.017, 0.0155, 0.016, dark)
			loop(kt, kn, -0.03, 0.024, 0.011, 0.014, dark)
			stud(kt, kn, Vector3(0, 0.032, 0.017), 0.0055)
		# --- the vial of light, upright in its own loop near the shoulder
		var v := strap_at(bp, 1.14, bt)
		var vx := frame(v[0] + v[1] * 0.022, v[1], Vector3.UP)
		kt.lathe(vx, [Vector2(0.0, -0.06), Vector2(0.014, -0.058), Vector2(0.022, -0.05), Vector2(0.024, -0.02),
			Vector2(0.021, 0.012), Vector2(0.011, 0.024), Vector2(0.0095, 0.034)], 10, k(LIGHT, GLOWING), Vector2(0.01, 0.01))
		kt.lathe(vx, [Vector2(0.0, 0.03), Vector2(0.012, 0.03), Vector2(0.013, 0.05), Vector2(0.0, 0.052)], 8, k(Color(0.6, 0.42, 0.25), CLOTH))
		kt.lathe(vx, [Vector2(0.0, 0.022), Vector2(0.014, 0.022), Vector2(0.015, 0.03), Vector2(0.012, 0.036), Vector2(0.0, 0.036)], 8, gold)
		loop(kt, vx, -0.022, 0.027, 0.025, 0.016, dark)
		# --- the scarf: a soft band right round the neck, knotted at the left, two tails on the chest
		var sp := []
		var sn := []
		for i in 40:
			var a := TAU * i / 40
			var d := Vector3(sin(a), -0.15, cos(a))
			var h := onto(body, Vector3(0, 1.2, 0.0), d)
			if not h.is_empty():
				sp.append(h[0])
				sn.append(h[1])
		var se := even(sp, sn, 0.04, true)
		var scarf := k(SKY, CLOTH)
		kt.sweep(se[0], se[1], puff(0.085, 0.03, 6), scarf, true, false)
		var kn_h := onto(body, Vector3(0, 1.17, 0.0), Vector3(0.55, -0.1, 0.8))
		if not kn_h.is_empty():
			var kp: Vector3 = kn_h[0] + kn_h[1] * 0.03
			var kx := frame(kp, kn_h[1], Vector3.UP)
			kt.lathe(kx * Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0)).scaled(Vector3(1.0, 0.75, 1.0)), Vector3.ZERO),
				[Vector2(0.0, -0.03), Vector2(0.03, -0.025), Vector2(0.042, -0.005), Vector2(0.038, 0.016), Vector2(0.022, 0.03), Vector2(0.0, 0.034)], 10, scarf)
			# two tails hanging down the chest, lying on it
			for tail in [[0.035, 0.98, 0.1], [-0.01, 1.03, -0.12]]:
				var tp := []
				var tn := []
				var sc := []
				for i in 6:
					var u := float(i) / 5
					var x: float = kp.x + tail[0] * u + 0.012 * sin(u * 5.0)
					var yy := lerpf(kp.y - 0.015, tail[1], u)
					var hh := hit(body, Vector3(x, yy, 1.5), Vector3(0, 0, -1))
					if hh.is_empty():
						continue
					tp.append(hh[0] + hh[1] * 0.004)
					tn.append(hh[1])
					sc.append(lerpf(0.75, 1.0, sin(u * PI * 0.5)) * (1.0 - 0.25 * u * u))
				if tp.size() > 2:
					kt.sweep(tp, tn, puff(0.072, 0.014, 7), scarf, false, false, sc)
		# --- ivory wraps spiralling round both forearms (the T-pose arm runs along X)
		var kits := {"chest": kt}
		for side in [1.0, -1.0]:
			var arm := surface("Rogue", ["_ArmLeft" if side > 0.0 else "_ArmRight"])
			var wk := Kit.new()
			var wp := []
			var wn := []
			var steps := 24
			for i in steps + 1:
				var u := float(i) / steps
				var x: float = side * lerpf(0.49, 0.585, u)
				var a: float = u * TAU * 2.6 * side
				var d := Vector3(0, cos(a), sin(a))
				var h := onto(arm, Vector3(x, 1.105, 0.0), d)
				if not h.is_empty():
					wp.append(h[0])
					wn.append(h[1])
			wk.sweep(wp, wn, band(0.034, 0.009), k(IVORY, CLOTH), false, true)
			kits["lowerarm.l" if side > 0.0 else "lowerarm.r"] = wk
		# --- a gold star embroidered on the back of the cape, in a braided ring
		if not bare:
			var cape := surface("Rogue", ["_Cape"])
			var ch := hit(cape, Vector3(0, 0.5, -2.0), Vector3(0, 0, 1))
			if not ch.is_empty():
				var ck: Kit = kits["chest"]
				plate(ck, cape, ch[0], ch[1], Vector3(-1, 0, 0), star_outline(0.085, 5, 0.45), 0.005, 0.01, gold)
				plate(ck, cape, ch[0], ch[1], Vector3(-1, 0, 0), disc_outline(0.125, 28), 0.006, 0.004, k(GOLD, BRAID), 0.86, 1)
		# --- on the belt and the skirt: a sun medallion, a dagger tucked through the belt, a pouch
		var hk := Kit.new()
		belt(hk)
		kits["hips"] = hk
		_cache[key] = _commit(kits)
	attach(sk, att, _cache[key])


# Things on the Rogue's belt and tunic skirt (the body mesh, so they come with the upper piece, on the hips bone).
static func belt(kt: Kit) -> void:
	var body := surface("Rogue", ["_Body"])
	var gold := k(GOLD, GILT)
	var leather := k(LEATHER, STITCHED)
	var plain := k(LEATHER, CLOTH)
	# a sun medallion on the flap of the belt pouch (the KayKit one, on the right hip), a sky stone in it
	var m := hit(body, Vector3(-0.238, 0.565, 1.5), Vector3(0, 0, -1))
	if not m.is_empty():
		var mn: Vector3 = (m[1] + Vector3(0, 0, 1)).normalized()
		plate(kt, body, m[0], mn, Vector3(1, 0, 0), star_outline(0.045, 8, 0.62, PI / 8.0), 0.006, 0.01, gold)
		gem(kt, frame(m[0] + mn * 0.012, mn, Vector3.UP), 0.015)
	# a dagger in its sheath tucked through the belt on the left, lying across the front of the tunic: the
	# hilt up and in over the belt (for a cross draw), the sheath down and out over the skirt
	var dh := hit(body, Vector3(0.25, 0.565, 1.5), Vector3(0, 0, -1))
	if not dh.is_empty():
		var dx := rest_on(body, dh[0], dh[1], Vector3(-0.75, 1.0, 0.0), -0.2, 0.1, 0.017)
		knife(kt, dx, 0.16, 0.036, 0.07)
		# the sheath: leather over the blade, a gold throat and a gold chape at the tip
		var rings := []
		for i in 9:
			var u := float(i) / 8
			var yy := lerpf(-0.004, -0.175, u)
			var hw := 0.031 * (1.0 - 0.55 * pow(u, 1.8))
			var ht := 0.015 * (1.0 - 0.3 * u)
			var r := PackedVector3Array()
			for j in 8:
				var a := TAU * j / 8
				r.append(dx * Vector3(cos(a) * hw, yy, sin(a) * ht))
			rings.append(r)
		kt.loft(rings, plain, true, false, true)
		var thr := dx * Transform3D(Basis().scaled(Vector3(1, 1, 0.5)), Vector3.ZERO)
		kt.lathe(thr, [Vector2(0.03, -0.03), Vector2(0.034, -0.027), Vector2(0.034, -0.004), Vector2(0.03, 0.0)], 8, gold)
		var chape := dx * Transform3D(Basis().scaled(Vector3(1, 1, 0.5)), Vector3(0, -0.175, 0))
		kt.lathe(chape, [Vector2(0.0, -0.012), Vector2(0.009, -0.006), Vector2(0.016, 0.012), Vector2(0.0155, 0.04), Vector2(0.0, 0.04)], 8, gold)
		# a stitched leather frog round the sheath's mouth, buckled round the belt
		loop(kt, dx, -0.05, 0.036, 0.02, 0.028, leather)
		stud(kt, dx, Vector3(0, -0.05, 0.021), 0.007)
	# a flapped pouch hanging on the belt at the left side
	var ph := hit(body, Vector3(1.5, 0.585, 0.02), Vector3(-1, 0, 0))
	if not ph.is_empty():
		var px := frame(ph[0] - ph[1] * 0.004, ph[1], Vector3.UP)
		px.origin -= px.basis.y * 0.035
		pouch(kt, px, 0.11, 0.1, 0.055)


static func lower(sk: Skeleton3D, att: BoneAttachment3D, role: String, bare: bool) -> void:
	if not _cache.has("lower"):
		var gold := k(GOLD, GILT)
		var leather := k(LEATHER, STITCHED)
		var kits := {}
		# boots: gold toe caps, eyelets and crossed laces up the front, a turned-down leather cuff at the top
		for side in [1.0, -1.0]:
			var leg := surface("Rogue", ["_LegLeft" if side > 0.0 else "_LegRight"])
			var sfx := ".l" if side > 0.0 else ".r"
			var cx: float = side * 0.17
			var fk := Kit.new()
			var lk := Kit.new()
			# toe cap: a shell over the toe
			var toe := hit(leg, Vector3(cx, 0.06, 1.5), Vector3(0, 0, -1))
			if not toe.is_empty():
				var ring := PackedVector2Array()
				for i in 14:
					var a := TAU * i / 14
					ring.append(Vector2(cos(a) * 0.092, sin(a) * 0.052))
				plate(fk, leg, toe[0] + Vector3(0, 0.008, 0), Vector3(0, 0.35, 1), Vector3(1, 0, 0), ring, 0.006, 0.012, gold, 0.0, 3)
			# laces: eyelets either side of the front from the instep up to the cuff
			var eyes := []
			for j in 4:
				var yy := 0.12 + j * 0.034
				var row := []
				for s in [-1.0, 1.0]:
					var hh := hit(leg, Vector3(cx + s * 0.04, yy, 1.5), Vector3(0, 0, -1))
					if not hh.is_empty():
						row.append(hh)
						var ex := frame(hh[0], hh[1], Vector3.UP)
						lk.lathe(ex * Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0)), Vector3.ZERO),
							[Vector2(0.0075, -0.002), Vector2(0.011, 0.001), Vector2(0.0085, 0.004), Vector2(0.0055, 0.002)], 6, gold)
				if row.size() == 2:
					eyes.append(row)
			var cord := k(IVORY, CLOTH)
			for j in eyes.size() - 1:
				for s in 2:
					var a0: Vector3 = eyes[j][s][0]
					var a1: Vector3 = eyes[j + 1][1 - s][0]
					var cp := []
					var cn := []
					for i in 5:
						var f := float(i) / 4
						var q := a0.lerp(a1, f)
						var hh := hit(leg, Vector3(q.x, q.y, 1.5), Vector3(0, 0, -1))
						if not hh.is_empty():
							cp.append(hh[0] + hh[1] * (0.004 + 0.004 * s))
							cn.append(hh[1])
					if cp.size() > 1:
						lk.sweep(cp, cn, circle(0.007, 5), cord, false, false)
			# a little bow at the top
			if not eyes.is_empty():
				var top: Array = eyes[eyes.size() - 1]
				var mid: Vector3 = (top[0][0] + top[1][0]) * 0.5
				var bn: Vector3 = ((top[0][1] + top[1][1]) * 0.5).normalized()
				var bx := frame(mid + bn * 0.008, bn, Vector3.UP)
				for s in [-1.0, 1.0]:
					var lp := []
					var ln := []
					for i in 9:
						var a := TAU * i / 8
						lp.append(bx * Vector3(s * (0.022 + 0.02 * cos(a + PI)) , 0.012 * sin(a) + 0.006, 0.003))
						ln.append(bn)
					lk.sweep(lp, ln, circle(0.005, 5), cord, false, false)
					lk.sweep([bx * Vector3(0, 0, 0.004), bx * Vector3(s * 0.015, -0.03, 0.004), bx * Vector3(s * 0.02, -0.05, 0.002)],
						[bn, bn, bn], circle(0.005, 5), cord, false, false, [1.0, 0.9, 0.7])
				lk.lathe(bx * Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0)), Vector3(0, 0, 0.004)),
					[Vector2(0.0, -0.004), Vector2(0.009, 0.0), Vector2(0.007, 0.007), Vector2(0.0, 0.009)], 8, cord)
			# the cuff: a band of leather turned down round the boot's top
			var up := []
			var un := []
			for i in 28:
				var a := TAU * i / 28
				var d := Vector3(cos(a), -0.35, sin(a))
				var hh := onto(leg, Vector3(cx, 0.3, 0.0), d)
				if not hh.is_empty():
					up.append(hh[0] - Vector3(0, 0.025, 0))
					un.append(Vector3(hh[1].x, 0.0, hh[1].z).normalized())
			if up.size() > 8:
				var ce := even(up, un, 0.025, true)
				lk.sweep(ce[0], ce[1], band(0.06, 0.016), leather, true, true)
			kits["foot" + sfx] = fk
			kits["lowerleg" + sfx] = lk
		_cache["lower"] = _commit(kits)
	attach(sk, att, _cache["lower"])
