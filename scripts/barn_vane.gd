# The barn's weathervane (Ted, Dec 10, T22: "Can the weather-vane on top of the barn get a topper. Something that used
# to be at least a little ornate, but has been a bit weathered like the rest of the structure"). Our own design:
# a crowing rooster cut from sheet copper, with a raised wing, a comb, wattles and a sickle tail curling into scrolls,
# standing over an arrow whose head is a pierced spade and whose tail is a pair of C-scrolls round a fishtail fin;
# below them the cardinal arms with cut letters on an iron rod. Years up on the ridge: the copper has gone to
# verdigris, streaked and pooled where the rain runs and sits, with old gilding left in flecks in the sheltered
# places; the iron is rusted; one tail fin is bent out of true, the west arm droops, the east letter is gone (a stub
# of its bracket left), and the whole rod leans a little off plumb.
# Drawn as one mesh with its own shader (VANE_SHADER): a vertex colour's alpha says which metal (1 copper, 0.5 iron).
# Looks only (no collision): it is 11.6 m up on the cupola.
extends RefCounted

const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")
const DK = preload("res://scripts/door_kit.gd")

const COPPER := Color(0.62, 0.36, 0.2, 1.0)
const IRON := Color(0.24, 0.17, 0.13, 0.5)

static var _mesh: ArrayMesh


# The vane on the cupola's peak: `base` is where the rod stands.
static func add(root: Node3D, base: Vector3) -> void:
	if _mesh == null:
		_mesh = _build()
	var mi := MeshInstance3D.new()
	mi.name = "Vane"
	mi.mesh = _mesh
	mi.position = base
	mi.set_meta("no_collide", true)
	root.add_child(mi)


static func _build() -> ArrayMesh:
	var st := P.begin()
	# the rod, leaning a little (the lean is the whole vane's: everything is placed through `lean`)
	var lean := Basis(Vector3(0.8, 0, 0.6).normalized(), 0.045)
	var at := func(p: Vector3) -> Vector3: return lean * p
	DK.tube(st, [at.call(Vector3(0, -0.02, 0)), at.call(Vector3(0, 1.02, 0))], 0.017, IRON, 8)
	P.blob(st, at.call(Vector3(0, 0.12, 0)), Vector3(0.075, 0.068, 0.075), COPPER, 0.04)
	P.blob(st, at.call(Vector3(0, 0.66, 0)), Vector3(0.052, 0.048, 0.052), COPPER, 0.05, 1.3)
	# a collar the rod passes through, under the arms
	P.blob(st, at.call(Vector3(0, 0.42, 0)), Vector3(0.035, 0.022, 0.035), IRON)
	_arms(st, lean)
	# the arrow turns on the rod at 0.95 (pointing a little off the ridge, as before), the rooster stands on it
	var turn := lean * Basis(Vector3.UP, 0.6)
	var o := lean * Vector3(0, 0.95, 0)
	_arrow(st, Transform3D(turn, o))
	P.blob(st, o + turn * Vector3(0, 0.01, 0), Vector3(0.03, 0.03, 0.03), COPPER)   # the hub
	_rooster(st, Transform3D(turn * Basis.from_scale(Vector3.ONE * 1.45), o + turn * Vector3(-0.02, 0.03, 0)))
	st.index()
	st.generate_normals()
	var mesh := st.commit()
	var m := ShaderMaterial.new()
	var sh: Shader = load("res://scripts/shader_ahead.gd").of(VANE_SHADER)
	m.shader = sh
	mesh.surface_set_material(0, m)
	return mesh


# The cardinal arms: four iron rods out of the collar, a ball at each end and a cut letter over it. West droops (bent),
# east has lost its letter (a bent stub of the bracket is left).
static func _arms(st: SurfaceTool, lean: Basis) -> void:
	var y := 0.45
	for i in 4:
		var d := Basis(Vector3.UP, PI * 0.5 * i) * Vector3(0, 0, 1)   # 0 south (+z), 1 east (+x), 2 north, 3 west
		var droop := -0.09 if i == 3 else 0.0
		var a := lean * Vector3(0, y, 0)
		var e := lean * (Vector3(0, y + droop, 0) + d * 0.42)
		DK.tube(st, [a, lean * (Vector3(0, y + droop * 0.2, 0) + d * 0.22), e], 0.009, IRON, 6)
		P.blob(st, e + (e - a).normalized() * 0.02, Vector3(0.024, 0.024, 0.024), COPPER)
		var side := Vector3.UP.cross(d).normalized()
		var lbase := e + lean * Vector3(0, 0.045, 0) - d * 0.06
		if i == 1:   # the lost letter: its bracket snapped and bent over
			DK.tube(st, [lbase - Vector3(0, 0.02, 0), lbase + Vector3(0, 0.035, 0), lbase + Vector3(0, 0.05, 0) + d * 0.03 + side * 0.01], 0.0045, IRON, 5)
			continue
		var fr := Basis(side, Vector3.UP, d)   # the letter faces along the arm: readable from outside
		if i == 3:
			fr = Basis(d.cross(Vector3.UP).normalized(), 0.16) * fr   # (the drooping arm tips its letter too)
		_letter(st, ["S", "E", "N", "W"][i], Transform3D(lean * fr, lbase))


# A cut letter 0.16 tall in strokes of copper bar, its foot at the origin, in the x-y plane.
static func _letter(st: SurfaceTool, ch: String, xf: Transform3D) -> void:
	var w := 0.055
	var h := 0.16
	var strokes := []
	match ch:
		"N": strokes = [[Vector2(-w, 0), Vector2(-w, h)], [Vector2(-w, h), Vector2(w, 0)], [Vector2(w, 0), Vector2(w, h)]]
		"W": strokes = [[Vector2(-w * 1.2, h), Vector2(-w * 0.6, 0)], [Vector2(-w * 0.6, 0), Vector2(0, h * 0.62)],
				[Vector2(0, h * 0.62), Vector2(w * 0.6, 0)], [Vector2(w * 0.6, 0), Vector2(w * 1.2, h)]]
		"S":   # an S of two arcs
			var pts := []
			for k in 10:
				var a := lerpf(0.15 * PI, 1.5 * PI, float(k) / 9.0)
				pts.append(Vector2(cos(a) * w, h * 0.75 + sin(a) * h * 0.25))
			for k in range(1, 10):
				var a := lerpf(0.5 * PI, -0.85 * PI, float(k) / 9.0)
				pts.append(Vector2(cos(a) * w, h * 0.25 + sin(a) * h * 0.25))
			for k in pts.size() - 1:
				strokes.append([pts[k], pts[k + 1]])
	DK.tube(st, [xf * Vector3(0, -0.045, 0), xf * Vector3(0, 0.01, 0)], 0.005, IRON, 5)   # its bracket
	for s: Array in strokes:
		var a: Vector2 = s[0]
		var b: Vector2 = s[1]
		DK.tube(st, [xf * Vector3(a.x, a.y, 0), xf * Vector3(b.x, b.y, 0)], 0.0075, COPPER, 6)


# The arrow, along +x in xf (its head at +x): a round shaft, a pierced spade of a head, and at the tail a fishtail fin
# between two pairs of C-scrolls; the lower fin is bent out of true.
static func _arrow(st: SurfaceTool, xf: Transform3D) -> void:
	DK.tube(st, [xf * Vector3(-0.66, 0, 0), xf * Vector3(0.58, 0, 0)], 0.011, COPPER, 7)
	# the head: a spade with a cusp either side (its middle pierced by a three-lobed hole, as two plates round it)
	var head := [Vector2(0.56, 0.0), Vector2(0.6, 0.075), Vector2(0.66, 0.06), Vector2(0.72, 0.085), Vector2(0.84, 0.0),
			Vector2(0.72, -0.085), Vector2(0.66, -0.06), Vector2(0.6, -0.075)]
	_plate(st, head, xf, 0.008, COPPER)
	P.blob(st, xf * Vector3(0.575, 0, 0), Vector3(0.022, 0.022, 0.022), COPPER)
	# the tail: a fishtail fin, two plates (upper and lower), the lower one bent
	var fin_up := [Vector2(-0.66, 0.0), Vector2(-0.5, 0.012), Vector2(-0.6, 0.15), Vector2(-0.72, 0.19), Vector2(-0.69, 0.1)]
	_plate(st, fin_up, xf, 0.008, COPPER)
	var bent := xf * Transform3D(Basis(Vector3.RIGHT, 0.42), Vector3.ZERO)
	var fin_lo := [Vector2(-0.66, 0.0), Vector2(-0.69, -0.1), Vector2(-0.72, -0.19), Vector2(-0.6, -0.15), Vector2(-0.5, -0.012)]
	_plate(st, fin_lo, bent, 0.008, COPPER)
	# C-scrolls on the shaft ahead of the fin, curling away from it, top and bottom
	for sy: float in [1.0, -1.0]:
		for k in 2:
			var x0 := -0.46 + 0.13 * k
			_scroll(st, xf, Vector2(x0, 0.0), sy, 0.065 - 0.012 * k, 0.006)


# A C-scroll of bar: from the shaft at `from` out and round in a curling spiral, above (sy 1) or below (sy -1).
static func _scroll(st: SurfaceTool, xf: Transform3D, from: Vector2, sy: float, r: float, rad: float) -> void:
	var c := from + Vector2(0, sy * r)
	var pts := []
	for k in 16:
		var t := float(k) / 15.0
		var a := -PI * 0.5 + t * PI * 1.75
		var rr := r * (1.0 - 0.55 * t)
		pts.append(xf * Vector3(c.x + cos(a) * rr, c.y + sy * sin(a) * rr, 0))
	DK.tube(st, pts, rad, COPPER, 6)
	P.blob(st, pts[-1], Vector3.ONE * rad * 1.5, COPPER)


# The rooster: a crowing cockerel cut from sheet, facing +x, feet at the origin, about 0.36 long and 0.37 high before
# xf's scale; a raised wing plate each side, an eye boss, its sickle feathers ending in scrolls (the top one's tip bent).
static func _rooster(st: SurfaceTool, xf: Transform3D) -> void:
	var body := [Vector2(0.01, 0.0), Vector2(0.055, 0.0), Vector2(0.06, 0.008), Vector2(0.035, 0.012), Vector2(0.04, 0.06),
		Vector2(0.075, 0.11), Vector2(0.115, 0.15), Vector2(0.15, 0.2), Vector2(0.165, 0.25), Vector2(0.16, 0.29),
		Vector2(0.168, 0.315), Vector2(0.185, 0.3), Vector2(0.196, 0.322), Vector2(0.188, 0.348), Vector2(0.205, 0.36),
		Vector2(0.245, 0.37), Vector2(0.208, 0.378), Vector2(0.196, 0.393), Vector2(0.2, 0.41), Vector2(0.186, 0.428),
		Vector2(0.176, 0.414), Vector2(0.165, 0.437), Vector2(0.15, 0.418), Vector2(0.137, 0.436), Vector2(0.126, 0.41),
		Vector2(0.11, 0.388), Vector2(0.095, 0.34), Vector2(0.07, 0.29), Vector2(0.035, 0.245), Vector2(-0.02, 0.225),
		Vector2(-0.05, 0.26), Vector2(-0.072, 0.31), Vector2(-0.09, 0.36), Vector2(-0.112, 0.4), Vector2(-0.142, 0.428),
		Vector2(-0.177, 0.437), Vector2(-0.207, 0.424), Vector2(-0.228, 0.396), Vector2(-0.212, 0.383), Vector2(-0.232, 0.36),
		Vector2(-0.25, 0.322), Vector2(-0.232, 0.312), Vector2(-0.254, 0.282), Vector2(-0.264, 0.24), Vector2(-0.243, 0.235),
		Vector2(-0.25, 0.205), Vector2(-0.236, 0.168), Vector2(-0.205, 0.172), Vector2(-0.17, 0.17),
		Vector2(-0.12, 0.17), Vector2(-0.07, 0.13), Vector2(-0.02, 0.1), Vector2(0.0, 0.06), Vector2(0.018, 0.012)]
	_plate(st, body, xf, 0.006, COPPER)
	# the wing, raised a little off each side: a plate with three feather steps along its trailing edge
	var wing := [Vector2(0.09, 0.2), Vector2(0.12, 0.235), Vector2(0.1, 0.26), Vector2(0.04, 0.265), Vector2(-0.02, 0.25),
		Vector2(-0.08, 0.215), Vector2(-0.07, 0.195), Vector2(-0.045, 0.19), Vector2(-0.04, 0.172), Vector2(-0.01, 0.17),
		Vector2(0.0, 0.155), Vector2(0.04, 0.16)]
	for sz: float in [1.0, -1.0]:
		_plate(st, wing, xf * Transform3D(Basis(), Vector3(0, 0, sz * 0.0055)), 0.004, COPPER)
		P.blob(st, xf * Vector3(0.188, 0.395, sz * 0.0042), Vector3(0.008, 0.008, 0.003), COPPER)   # the eye
	# the sickle feathers' tips curl into scrolls (in the sheet's plane); the top one is bent sideways
	var tips := [[Vector2(-0.226, 0.392), 0.022, 0.5], [Vector2(-0.262, 0.243), 0.017, 0.0], [Vector2(-0.236, 0.172), 0.015, 0.0]]
	for tp: Array in tips:
		var c: Vector2 = tp[0]
		var r: float = tp[1]
		var pts := []
		for k in 12:
			var t := float(k) / 11.0
			var a := lerpf(0.0, PI * 1.7, t)
			var rr := r * (1.0 - 0.6 * t)
			pts.append(Vector3(c.x - rr * sin(a) * 0.9, c.y - r + rr * cos(a), float(tp[2]) * 0.03 * t * t))
		var w := []
		for p: Vector3 in pts:
			w.append(xf * p)
		DK.tube(st, w, 0.0045, COPPER, 5)
	# legs: the feet are part of the sheet; a spur on the back of each
	P.blob(st, xf * Vector3(0.02, 0.035, 0), Vector3(0.006, 0.006, 0.006), COPPER)


# A plate cut from sheet: outline `pts` (x, y in xf's plane, any shape that doesn't cross itself), `th` thick along
# xf's z, both faces and every edge (closed all round: two faces back to back showed their insides in the face sweep).
static func _plate(st: SurfaceTool, pts: Array, xf: Transform3D, th: float, col: Color) -> void:
	var poly := PackedVector2Array(pts)
	var ix := Geometry2D.triangulate_polygon(poly)
	if ix.is_empty():
		push_error("barn_vane: an outline didn't triangulate (%d points)" % pts.size())
		return
	var n := (xf.basis * Vector3.BACK).normalized()
	for f: float in [1.0, -1.0]:
		P.grp(st)
		for i in range(0, ix.size(), 3):
			var a := xf * Vector3(poly[ix[i]].x, poly[ix[i]].y, f * th * 0.5)
			var b := xf * Vector3(poly[ix[i + 1]].x, poly[ix[i + 1]].y, f * th * 0.5)
			var c := xf * Vector3(poly[ix[i + 2]].x, poly[ix[i + 2]].y, f * th * 0.5)
			CP._tri(st, a, b, c, col, n * f)
	# the edges: each its own smoothing group (a hard edge); the outward side found from the outline's winding
	var wind := 0.0
	for i in poly.size():
		wind += poly[i].cross(poly[(i + 1) % poly.size()])
	for i in poly.size():
		var p0: Vector2 = poly[i]
		var p1: Vector2 = poly[(i + 1) % poly.size()]
		var e := p1 - p0
		var out2 := Vector2(e.y, -e.x) * (1.0 if wind > 0.0 else -1.0)
		var out := (xf.basis * Vector3(out2.x, out2.y, 0)).normalized()
		P.grp(st)
		CP._quad(st, xf * Vector3(p0.x, p0.y, -th * 0.5), xf * Vector3(p1.x, p1.y, -th * 0.5), xf * Vector3(p1.x, p1.y, th * 0.5),
				xf * Vector3(p0.x, p0.y, th * 0.5), col.darkened(0.06), out)
	P.grp0(st)


# Weathered copper and rusted iron. Copper: a brown-bronze ground going to pale blue-green verdigris, most where the
# face looks up and in runs streaking down from there, a few flecks of the old gilding left in sheltered spots. Iron:
# rust, darker in pits, orange where it is flaking. Patterns are in the vane's own space (integer-hash noise), so it
# is the same on every screen. Colours as seen, made linear once at the end.
const VANE_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
varying vec3 lp;
varying vec3 ln;
float hh(vec3 p) {
	uvec3 q = uvec3(ivec3(floor(p)) + 32768);
	uint h = q.x * 1597334677u ^ q.y * 3812015801u ^ q.z * 2654435761u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	return float(h ^ (h >> 13u)) / 4294967295.0;
}
float vn(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hh(i), hh(i + vec3(1, 0, 0)), f.x), mix(hh(i + vec3(0, 1, 0)), hh(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hh(i + vec3(0, 0, 1)), hh(i + vec3(1, 0, 1)), f.x), mix(hh(i + vec3(0, 1, 1)), hh(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() {
	lp = VERTEX;
	ln = NORMAL;
}
void fragment() {
	float n0 = vn(lp * 13.0 + 31.0);   // broad patches
	float n1 = vn(lp * 38.0);
	float n2 = vn(lp * 110.0 + 7.0);
	float n3 = vn(vec3(lp.x * 60.0, lp.y * 7.0, lp.z * 60.0) + 3.0);   // stretched up and down: rain runs
	vec3 col;
	float rough;
	float metal;
	if (COLOR.a > 0.75) {
		// copper: bronze ground, darker in places, verdigris over most of it
		vec3 bronze = mix(vec3(0.28, 0.16, 0.1), vec3(0.5, 0.3, 0.17), n2 * 0.6 + n0 * 0.4);
		vec3 verd = mix(vec3(0.25, 0.42, 0.36), vec3(0.45, 0.6, 0.52), n2 * 0.6 + n1 * 0.4);
		float up = clamp(ln.y * 0.5 + 0.5, 0.0, 1.0);
		float g = smoothstep(0.3, 0.72, n0 * 0.4 + n1 * 0.22 + n3 * 0.2 + up * 0.28);
		col = mix(bronze, verd, g);
		// streaks of brighter green running down
		col = mix(col, vec3(0.36, 0.56, 0.47), smoothstep(0.72, 0.9, n3) * 0.45);
		// the old gilding: small flecks where nothing scoured it
		float gilt = smoothstep(0.8, 0.86, vn(lp * 75.0 + 19.0)) * (1.0 - g * 0.6);
		col = mix(col, vec3(0.86, 0.66, 0.28), gilt);
		rough = mix(0.5, 0.88, g) - gilt * 0.3;
		metal = mix(0.45, 0.0, g) + gilt * 0.4;
	} else {
		// iron: rust, pitted dark, flaking orange
		vec3 rust = mix(vec3(0.2, 0.11, 0.07), vec3(0.42, 0.2, 0.09), n2);
		col = mix(rust, vec3(0.6, 0.3, 0.12), smoothstep(0.62, 0.8, n1) * 0.7);
		col *= 0.75 + 0.35 * n3;
		rough = 0.9;
		metal = 0.15;
	}
	ALBEDO = pow(clamp(col, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = 0.4;
}
"""
