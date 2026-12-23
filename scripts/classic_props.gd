# The classic props, made properly (Ted, Nov 26: "the stack of books prop is still just a bunch of rectangles...
# go through ALL props, and anything that is still low-res like the books, upgrade them"; his wife: "apple, stack
# of books, and pot need to be refined to look more realistic", "the big floppy pickle still needs work", "make the
# crate more crate-like, with stickers or arrows or words on it"), and the new garden and street props she asked
# for (garbage cans, bushes that aren't in pots, flowers and plants).
#
# Everything is built in code from turned (lathe) and boxed shapes with vertex colours, over the shared surface
# textures (surfaces.gd), made once per type and shared. Real props and demons disguised as them must look exactly
# alike, so there's no randomness but seeded RandomNumberGenerators. Each fits its collision shape in
# prop_library.gd / extra_props.gd, standing on y = 0.
extends RefCounted

const Surfaces = preload("res://scripts/surfaces.gd")

static var _cache := {}


# ---------------------------------------------------------------- building blocks

static func _vmat(kind: String, rough := -1.0, metal := -1.0, two_sided := false) -> StandardMaterial3D:
	var key := "%s|%s|%s|%s" % [kind, rough, metal, two_sided]
	if _cache.has("m:" + key):
		return _cache["m:" + key]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	Surfaces.apply(m, kind)
	if rough >= 0.0:
		m.roughness = rough
	if metal >= 0.0:
		m.metallic = metal
	if two_sided:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_cache["m:" + key] = m
	return m


static func _add(root: Node3D, mesh: Mesh, m: Material, at := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = at
	root.add_child(mi)
	return mi


static func _begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _end(st: SurfaceTool, smooth: bool) -> ArrayMesh:
	if smooth:
		st.index()
	st.generate_normals()
	return st.commit()


# A triangle facing `out` (Godot's front faces wind clockwise seen from the front).
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color, out: Vector3) -> void:
	if (b - a).cross(c - a).dot(out) > 0.0:
		var t := b
		b = c
		c = t
	st.set_color(col)
	st.add_vertex(a)
	st.set_color(col)
	st.add_vertex(b)
	st.set_color(col)
	st.add_vertex(c)


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, out: Vector3) -> void:
	_tri(st, a, b, c, col, out)
	_tri(st, a, c, d, col, out)


# A box (centre, full size), turned by bas; `skip_bottom` leaves out the face nobody sees.
static func _box(st: SurfaceTool, c: Vector3, s: Vector3, col: Color, bas := Basis(), skip_bottom := false) -> void:
	var h := s * 0.5
	var ax := [bas.x.normalized(), bas.y.normalized(), bas.z.normalized()]
	for i in 3:
		for sg in [-1.0, 1.0]:
			if skip_bottom and i == 1 and sg < 0.0:
				continue
			var n: Vector3 = ax[i] * sg
			var a1: Vector3 = ax[(i + 1) % 3] * h[(i + 1) % 3]
			var a2: Vector3 = ax[(i + 2) % 3] * h[(i + 2) % 3]
			var fc: Vector3 = c + n * h[i]
			_quad(st, fc - a1 - a2, fc + a1 - a2, fc + a1 + a2, fc - a1 + a2, col, n)


# Turned on a lathe round the y axis at `at`: prof = [[radius, y], ...], traced up the outside and (for
# hollow things) back down the inside; each segment faces away from the side it was traced on. col(i, a)
# gives a ring's colour at angle a; rad(i, a) can bend the radius (ribs, staves, lumps).
static func _lathe(st: SurfaceTool, prof: Array, sides: int, col: Callable, at := Vector3.ZERO, rad := Callable()) -> void:
	for i in prof.size() - 1:
		var p0: Array = prof[i]
		var p1: Array = prof[i + 1]
		var dr: float = p1[0] - p0[0]
		var dy: float = p1[1] - p0[1]
		for j in sides:
			var a0 := TAU * j / sides
			var a1 := TAU * (j + 1) / sides
			var am := (a0 + a1) * 0.5
			var r00: float = p0[0] * (rad.call(i, a0) if rad.is_valid() else 1.0)
			var r01: float = p0[0] * (rad.call(i, a1) if rad.is_valid() else 1.0)
			var r10: float = p1[0] * (rad.call(i + 1, a0) if rad.is_valid() else 1.0)
			var r11: float = p1[0] * (rad.call(i + 1, a1) if rad.is_valid() else 1.0)
			var v00 := at + Vector3(cos(a0) * r00, p0[1], sin(a0) * r00)
			var v01 := at + Vector3(cos(a1) * r01, p0[1], sin(a1) * r01)
			var v10 := at + Vector3(cos(a0) * r10, p1[1], sin(a0) * r10)
			var v11 := at + Vector3(cos(a1) * r11, p1[1], sin(a1) * r11)
			var out := Vector3(cos(am), 0.0, sin(am)) * dy + Vector3.UP * -dr
			if out.length() < 0.0001:
				out = Vector3(cos(am), 0.0, sin(am))
			var c0: Color = col.call(i, a0)
			var c1: Color = col.call(i + 1, a0)
			var c2: Color = col.call(i + 1, a1)
			var c3: Color = col.call(i, a1)
			# (per-vertex colours, wound like _quad)
			var tris := [[v00, c0, v10, c1, v11, c2], [v00, c0, v11, c2, v01, c3]]
			for t in tris:
				var a: Vector3 = t[0]
				var b: Vector3 = t[2]
				var c: Vector3 = t[4]
				var ca: Color = t[1]
				var cb: Color = t[3]
				var cc: Color = t[5]
				if (b - a).cross(c - a).dot(out) > 0.0:
					var tv := b
					b = c
					c = tv
					var tc := cb
					cb = cc
					cc = tc
				st.set_color(ca)
				st.add_vertex(a)
				st.set_color(cb)
				st.add_vertex(b)
				st.set_color(cc)
				st.add_vertex(c)


static func _flat(c: Color) -> Callable:
	return func(_i: int, _a: float) -> Color: return c


# A ring (torus) round the y axis: radius R, tube radius r, at height y.
static func _ring(st: SurfaceTool, at: Vector3, big: float, small: float, col: Color, sides := 24, tube := 6) -> void:
	var prof := []
	for k in tube + 1:
		var t := TAU * k / tube - PI * 0.5
		prof.append([big + cos(t) * small, sin(t) * small])
	_lathe(st, prof, sides, _flat(col), at)


# A tube along pts with radius per point (stems, handles, branches).
static func _tube(st: SurfaceTool, pts: Array, radii: Array, col: Color, sides := 6) -> void:
	var n := pts.size()
	var rings := []
	var side := Vector3.RIGHT
	for i in n:
		var t: Vector3
		if i == 0:
			t = (pts[1] - pts[0]).normalized()
		elif i == n - 1:
			t = (pts[i] - pts[i - 1]).normalized()
		else:
			t = (pts[i + 1] - pts[i - 1]).normalized()
		side = (side - t * side.dot(t))
		if side.length() < 0.01:
			side = t.cross(Vector3.FORWARD)
		side = side.normalized()
		var up := t.cross(side)
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			ring.append(pts[i] + (side * cos(a) + up * sin(a)) * float(radii[i]))
		rings.append(ring)
	for i in n - 1:
		var mid: Vector3 = (pts[i] + pts[i + 1]) * 0.5
		for j in sides:
			var a: Vector3 = rings[i][j]
			var b: Vector3 = rings[i + 1][j]
			var c: Vector3 = rings[i + 1][(j + 1) % sides]
			var d: Vector3 = rings[i][(j + 1) % sides]
			_quad(st, a, b, c, d, col, (a + c) * 0.5 - mid)


static func _h(x: float) -> float:
	return fposmod(sin(x * 127.1 + 311.7) * 43758.5453, 1.0)


# ---------------------------------------------------------------- the classic props

static func make(type_name: String, root: Node3D) -> bool:
	match type_name:
		"barrel": _barrel(root)
		"crate": _crate(root)
		"lamp": _lamp(root)
		"pot": _pot(root)
		"bench": _bench(root)
		"books": _books(root)
		"apple": _apple(root)
		"pickle": _pickle(root)
		"trash_can": _trash_can(root)
		"wheelie_bin": _wheelie_bin(root)
		"bush": _bush(root, false)
		"bush_flowering": _bush(root, true)
		"flowers_daisies": load("res://scripts/flora.gd").daisies(root)
		"flowers_tulips": load("res://scripts/flora.gd").tulips(root)
		"fern": load("res://scripts/flora.gd").fern(root)
		# (Dec 23: finish_street.gd draws the snow, the coconut and the hive now; the first ones are still below)
		"snowball": _street().snowball(root, 0.35, true)
		"snowball_bare": _street().snowball(root, 0.35, false)
		"snowball_small": _street().snowball(root, 0.2, false)
		"snowball_big": _street().snowball(root, 0.58, true)
		"snowman": _street().snowman(root, "")
		"snowman_angel": _street().snowman(root, "angel")
		"snowman_demon": _street().snowman(root, "demon")
		"coconut": _street().coconut(root)
		"beehive":
			_street().beehive(root)
			root.set_meta("hive_centre", Vector3(0, 0.62, 0))
		_: return false
	return true


# ---------------------------------------------------------------- Nov 27: snow, a coconut, a beehive

# A packed, rolled snowball: lumpy, with the crust of a roll's spiral and a few bits of grass and leaf rolled up
# in it, a little flattened where it sits. Lit by the snow shader's soft sparkle (vertex colours, matte).
static func _snow_ball(st: SurfaceTool, at: Vector3, r: float, seed: int) -> void:
	var rings := 20
	var around := 32
	var lump := func(u: float, a: float) -> float:
		return 1.0 + 0.045 * sin(a * 5.0 + u * 9.0 + seed) + 0.03 * sin(a * 11.0 - u * 17.0 + seed * 2.0) \
				+ 0.02 * sin(u * 40.0 + a * 3.0)
	var pt := func(u: float, a: float) -> Vector3:
		var th := PI * u
		var rr: float = r * (1.0 + (lump.call(u, a) - 1.0) * sin(th))   # (no lumps at the poles: no pinch)
		var p := Vector3(sin(th) * cos(a), -cos(th), sin(th) * sin(a)) * rr
		if p.y < -r * 0.82:
			p.y = -r * 0.82 + (p.y + r * 0.82) * 0.25   # sat down: a flattened bottom
		return at + p + Vector3.UP * r * 0.82
	var col := func(u: float, a: float) -> Color:
		var c := Color(0.93, 0.95, 0.99).lerp(Color(0.8, 0.86, 0.95), 0.5 + 0.5 * sin(a * 7.0 + u * 23.0 + seed))
		if _h(floor(u * 31.0) * 7.0 + floor(a * 9.0) + seed) > 0.993:
			c = c.lerp(Color(0.45, 0.5, 0.32), 0.6)   # a bit of grass rolled up in it
		return c
	for i in rings:
		for j in around:
			var u0 := float(i) / rings
			var u1 := float(i + 1) / rings
			var a0 := TAU * j / around
			var a1 := TAU * (j + 1) / around
			var p00: Vector3 = pt.call(u0, a0)
			var p01: Vector3 = pt.call(u0, a1)
			var p10: Vector3 = pt.call(u1, a0)
			var p11: Vector3 = pt.call(u1, a1)
			# (a colour per corner, so the smoothing can blend them: no squares)
			for v in [[p00, u0, a0], [p11, u1, a1], [p10, u1, a0], [p00, u0, a0], [p01, u0, a1], [p11, u1, a1]]:
				st.set_color(col.call(v[1], fmod(v[2], TAU)))
				st.add_vertex(v[0])


static func _street() -> GDScript:
	return load("res://scripts/finish_street.gd")


# (collision: a cylinder as wide as the ball)
# `drift`: the little skirt of loose snow round its foot. The bare ones are just the lumpy ball (Sara, Nov 28:
# "a snowball and small snowball that do not have the puddle of snow beneath them").
static func _snowball(root: Node3D, r: float, drift := true) -> void:
	var fw = load("res://scripts/fine_ware.gd")
	fw.FK.build(root, "snowball_%s_%s" % [r, drift], func(k: Dictionary) -> void: fw.snowball(k, r, drift, fposmod(r * 3.7, 1.0)))


# A cute snowman: three snowballs, coal eyes and a coal smile, a carrot nose, a knitted scarf with fringed
# ends, stick arms with twiggy fingers, three coal buttons and a little top hat. (collision: 0.45 x 1.62)
# Packed snow (Sara, Nov 27: "refine coconut, snowball, and snowmen"): bright, with cool blue in the hollows, a
# fine crust, and tiny glints that sparkle as the light and your view move over it.
const SNOW_SHADER := """
shader_type spatial;
varying vec3 lp;
float h(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
void vertex() { lp = VERTEX; }
void fragment() {
	vec3 base = COLOR.rgb;
	float crust = h(floor(lp * 90.0)) * 0.08;
	vec3 c = base * (0.94 + crust);
	c = mix(c, vec3(0.78, 0.86, 1.0), 0.12);
	ALBEDO = c;
	ROUGHNESS = 0.7;
	// glints: a few tiny cells catch the light, depending on where you look from
	vec3 cell = floor(lp * 140.0);
	float g = step(0.985, h(cell + floor(dot(VIEW, vec3(3.0, 5.0, 7.0)) * 2.0)));
	SPECULAR = 0.5;
	EMISSION = vec3(1.0, 1.0, 1.05) * g * 0.6;
	BACKLIGHT = vec3(0.3, 0.35, 0.45);
}
"""


static func _snow_mat() -> ShaderMaterial:
	if not _cache.has("snow_mat"):
		var sh := Shader.new()
		sh.code = SNOW_SHADER
		var m := ShaderMaterial.new()
		m.shader = sh
		_cache["snow_mat"] = m
	return _cache["snow_mat"]


# A cute snowman (and his angel and demon cousins: Sara, Nov 27, "make a snowman angel and snowman demon"): three
# snowballs, coal eyes and a coal smile, a carrot nose, a knitted scarf with fringed ends, stick arms with twiggy
# fingers, three coal buttons. The plain one has a top hat and red mittens; the angel a gold halo, little feathered
# wings and a gold-and-white scarf; the demon red horns, small bat wings, glowing ember eyes, a wicked grin, a black
# and red scarf and a pitchfork. (collision: 0.45 x 1.62)
static func _snowman(root: Node3D, variant := "") -> void:
	var parts := _cached("snowman_" + variant, func() -> Array:
		var snow := _begin()
		_snow_ball(snow, Vector3.ZERO, 0.4, 11)
		_snow_ball(snow, Vector3(0, 0.6, 0), 0.29, 12)
		_snow_ball(snow, Vector3(0, 1.02, 0), 0.21, 13)
		var angel := variant == "angel"
		var demon := variant == "demon"
		var coal := _begin()
		var glow := _begin()
		var coal_c := Color(0.07, 0.07, 0.08)
		var head := Vector3(0, 1.02 + 0.21 * 0.82, 0)
		var face := func(yaw: float, pitch: float, rad: float) -> Vector3:
			return head + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * rad
		for s in [-1.0, 1.0]:   # eyes: shiny round coals (the demon's glow like embers)
			_lathe(glow if demon else coal, [[0.0, -0.028], [0.026, -0.012], [0.028, 0.0], [0.022, 0.016], [0.0, 0.024]], 10,
					func(_i, _a): return Color(1.0, 0.35, 0.05) if demon else coal_c, face.call(s * 0.32, 0.22, 0.2))
			if demon:   # angry brows
				_box(coal, face.call(s * 0.3, 0.36, 0.205), Vector3(0.09, 0.02, 0.02), coal_c, Basis(Vector3.BACK, s * 0.5) * Basis(Vector3.UP, s * 0.3))
		for k in 7:   # the smile (the demon's is a jagged grin)
			var a := lerpf(-0.55, 0.55, k / 6.0)
			var dip := 0.12 * cos(a * 2.6) + (0.05 * float(k % 2) if demon else 0.0)
			_lathe(coal, [[0.0, -0.014], [0.016, -0.006], [0.016, 0.006], [0.0, 0.014]], 8,
					func(_i, _a): return coal_c, face.call(a, -0.28 - dip, 0.205))
		var mid_c := Vector3(0, 0.6 + 0.29 * 0.82, 0)   # (the middle snowball's centre)
		for k in 3:   # buttons, down the front of the middle snowball
			var y: float = mid_c.y - 0.13 + 0.11 * k
			var bp := Vector3(0, y, sqrt(maxf(0.0, 0.29 * 0.29 - pow(y - mid_c.y, 2.0))) + 0.005)
			_lathe(coal, [[0.0, -0.03], [0.03, -0.012], [0.032, 0.0], [0.024, 0.02], [0.0, 0.028]], 10,
					func(_i, _a): return Color(0.85, 0.65, 0.2) if angel else coal_c, bp)
		# what's on top: a top hat with a red band, a gold halo, or two red horns
		var hat := _begin()
		if angel:
			_ring(glow, head + Vector3(0, 0.3, 0), 0.13, 0.018, Color(1.0, 0.85, 0.35), 24, 6)
		elif demon:
			for s in [-1.0, 1.0]:
				var root2: Vector3 = face.call(s * 0.75, 0.75, 0.19)
				_tube(hat, [root2, root2 + Vector3(s * 0.06, 0.08, 0.0), root2 + Vector3(s * 0.05, 0.17, -0.03), root2 + Vector3(s * 0.0, 0.22, -0.05)],
						[0.035, 0.026, 0.014, 0.002], Color(0.65, 0.08, 0.06), 8)
		else:
			var hat_c := Color(0.08, 0.08, 0.1)
			_lathe(hat, [[0.0, 0.0], [0.19, 0.0], [0.19, 0.018], [0.12, 0.022], [0.119, 0.06], [0.115, 0.17], [0.0, 0.175]], 20,
					func(i, _a): return Color(0.62, 0.1, 0.1) if i == 3 else hat_c, head + Vector3(0, 0.15, 0))
		# the carrot nose (pointing out of the face), with grooves
		var nose := _begin()
		var tip: Vector3 = face.call(0.0, 0.03, 0.42)
		var base: Vector3 = face.call(0.0, 0.03, 0.17)
		_tube(nose, [base, base.lerp(tip, 0.4), base.lerp(tip, 0.75), tip], [0.035, 0.026, 0.014, 0.002], Color(0.95, 0.45, 0.08), 8)
		for k in 4:   # the grooves round the carrot
			var at := base.lerp(tip, 0.15 + 0.18 * k)
			_ring(nose, at, 0.033 - 0.007 * k, 0.003, Color(0.8, 0.35, 0.05), 10, 3)
		# the scarf: a knitted band round the neck (ribbed stripes) and two ends hanging down the front, with fringes
		var scarf := _begin()
		var neck := Vector3(0, 0.6 + 0.29 * 0.82 + 0.25, 0)
		var col_a := Color(0.75, 0.12, 0.12)
		var col_b := Color(0.95, 0.9, 0.8)
		if angel:
			col_a = Color(0.95, 0.78, 0.25)
			col_b = Color(0.98, 0.97, 0.94)
		elif demon:
			col_a = Color(0.08, 0.07, 0.08)
			col_b = Color(0.7, 0.08, 0.06)
		var n := 28
		for k in n:
			var a0 := TAU * k / n
			var a1 := TAU * (k + 1) / n
			for band in 4:
				var y0 := -0.05 + band * 0.025
				var r0 := 0.2 + 0.006 * sin(band * PI * 0.5 + 0.5)
				var cc := col_a if (k / 3) % 3 != 0 else col_b
				cc = cc.darkened(0.08 * float(band % 2))
				var q0 := neck + Vector3(cos(a0) * r0, y0, sin(a0) * r0)
				var q1 := neck + Vector3(cos(a1) * r0, y0, sin(a1) * r0)
				var q2 := neck + Vector3(cos(a1) * r0, y0 + 0.025, sin(a1) * r0)
				var q3 := neck + Vector3(cos(a0) * r0, y0 + 0.025, sin(a0) * r0)
				_quad(scarf, q0, q1, q2, q3, cc, Vector3(cos((a0 + a1) * 0.5), 0, sin((a0 + a1) * 0.5)))
		# The two ends (Sara, Nov 28: they were stiff, upright pieces hanging in the air in front of him: "the ends
		# need to connect to the portion that goes around their necks. It should drape on their middle snowball"):
		# a knot on the band, and from it two striped tails lying down over the curve of the middle snowball to
		# its widest point, the longer one hanging a little way on from there; a fringe on each.
		var mid_ball := Vector3(0, 0.6 + 0.29 * 0.82, 0)
		var mid_ball_r := 0.322   # (the middle snowball, lumps and all, and a finger of room)
		var scarf_knot := Vector3(0.1, neck.y - 0.025, 0.2)
		_lathe(scarf, [[0.0, -0.04], [0.032, -0.03], [0.042, 0.0], [0.032, 0.03], [0.0, 0.04]], 10, func(_i, _a): return col_a, scarf_knot)
		var tail_phi0 := asin(clampf((scarf_knot.y - 0.02 - mid_ball.y) / mid_ball_r, -1.0, 1.0))   # how far up the ball the tails start
		for tail in [[0.065, 0.36, -0.035], [0.145, 0.27, 0.06]]:   # [x at the knot, how long, how far it splays]
			var tail_steps := 9
			var tail_pts := []
			for k in tail_steps + 1:
				var tail_f := float(k) / tail_steps
				var tail_x: float = tail[0] + tail[2] * tail_f
				var tail_phi: float = tail_phi0 - tail_f * tail[1] / mid_ball_r
				var tail_y := mid_ball.y + mid_ball_r * sin(maxf(tail_phi, 0.0)) + minf(tail_phi, 0.0) * mid_ball_r   # (past the widest point: straight down)
				var tail_reach := mid_ball_r * cos(maxf(tail_phi, 0.0))
				tail_pts.append(Vector3(tail_x, tail_y, sqrt(maxf(tail_reach * tail_reach - tail_x * tail_x, 0.0001))))
			for k in tail_steps:
				var tail_p0: Vector3 = tail_pts[k]
				var tail_p1: Vector3 = tail_pts[k + 1]
				var tail_along := (tail_p1 - tail_p0).normalized()
				var tail_nrm := Vector3(tail_p0.x, (tail_p0.y - mid_ball.y) if tail_p0.y > mid_ball.y else 0.0, tail_p0.z).normalized()
				var tail_across := tail_nrm.cross(tail_along).normalized() * 0.043
				var tail_col := (col_a if (k / 2) % 2 == 0 else col_b).darkened(0.07 * float(k % 2))
				var tail_lift := tail_nrm * 0.014
				_quad(scarf, tail_p0 - tail_across + tail_lift, tail_p0 + tail_across + tail_lift, tail_p1 + tail_across + tail_lift, tail_p1 - tail_across + tail_lift, tail_col, tail_nrm)
				for e: float in [-1.0, 1.0]:   # its edges, down to the snow
					_quad(scarf, tail_p0 + tail_across * e + tail_lift, tail_p1 + tail_across * e + tail_lift, tail_p1 + tail_across * e - tail_nrm * 0.004, tail_p0 + tail_across * e - tail_nrm * 0.004, tail_col.darkened(0.15), tail_across * e)
			var tail_tip: Vector3 = tail_pts[tail_steps]
			var tail_down := ((tail_pts[tail_steps] as Vector3) - (tail_pts[tail_steps - 1] as Vector3)).normalized()
			var tail_out := Vector3(tail_tip.x, 0.0, tail_tip.z).normalized()
			var tail_side := tail_out.cross(tail_down).normalized()
			for tail_f in 5:
				_box(scarf, tail_tip + tail_side * (-0.034 + tail_f * 0.017) + tail_down * 0.025 + tail_out * 0.01, Vector3(0.007, 0.05, 0.007), col_b,
						Basis(tail_side, tail_down, tail_side.cross(tail_down)))
		# stick arms with twiggy hands (mittens on the plain one; the demon holds a pitchfork)
		var sticks := _begin()
		var wood := Color(0.32, 0.21, 0.12)
		for side in [-1.0, 1.0]:
			var sh := Vector3(side * 0.24, 0.72, 0.0)
			var el := Vector3(side * 0.48, 0.86, 0.04)
			var hand := Vector3(side * 0.66, 1.05, 0.02)
			_tube(sticks, [sh, el, hand], [0.02, 0.016, 0.011], wood, 6)
			_tube(sticks, [el, el + Vector3(side * 0.05, -0.08, 0.02)], [0.009, 0.004], wood, 5)
			if variant == "":
				_lathe(scarf, [[0.0, -0.045], [0.035, -0.035], [0.04, 0.0], [0.032, 0.035], [0.0, 0.045]], 10, func(_i, _a): return col_a, hand)
				_lathe(scarf, [[0.0, -0.02], [0.015, -0.015], [0.016, 0.0], [0.0, 0.02]], 6, func(_i, _a): return col_a, hand + Vector3(-side * 0.03, 0.03, 0.02))
			else:
				for f in 3:
					var fdir := Vector3(side * (0.06 + 0.02 * f), 0.05 + 0.04 * (f - 1), 0.02 * (f - 1))
					_tube(sticks, [hand, hand + fdir], [0.008, 0.004], wood, 5)
		if demon:   # the pitchfork, held upright in the right hand
			var hp := Vector3(0.66, 1.05, 0.02)
			_tube(hat, [hp + Vector3(0, -0.6, 0), hp + Vector3(0, 0.45, 0)], [0.016, 0.016], Color(0.25, 0.08, 0.06), 6)
			_box(hat, hp + Vector3(0, 0.47, 0), Vector3(0.18, 0.025, 0.025), Color(0.3, 0.3, 0.32))
			for px in [-0.08, 0.0, 0.08]:
				_tube(hat, [hp + Vector3(px, 0.47, 0), hp + Vector3(px, 0.62, 0)], [0.012, 0.002], Color(0.3, 0.3, 0.32), 5)
		# wings on the back: little feathered ones, or bat wings
		var wings := _begin()
		for s in [-1.0, 1.0]:
			var root3 := mid_c + Vector3(s * 0.1, 0.12, -0.26)
			if angel:
				for f in 6:
					var a := 0.2 + f * 0.22
					var tipw: Vector3 = root3 + Vector3(s * cos(a) * 0.34, sin(a) * 0.28, -0.05)
					var side_v := Vector3(0, 0, 1).cross(tipw - root3).normalized() * 0.035
					_quad(wings, root3 - side_v, tipw - side_v * 0.4, tipw + side_v * 0.4, root3 + side_v, Color(0.98, 0.97, 0.93).darkened(0.04 * float(f % 2)), Vector3(0, 0, -1))
			elif demon:
				var elbow: Vector3 = root3 + Vector3(s * 0.2, 0.18, -0.04)
				var tips := [root3 + Vector3(s * 0.42, 0.2, -0.06), root3 + Vector3(s * 0.4, 0.0, -0.06), root3 + Vector3(s * 0.28, -0.12, -0.05)]
				_tube(wings, [root3, elbow, tips[0]], [0.012, 0.01, 0.004], Color(0.15, 0.05, 0.05), 5)
				var prev: Vector3 = root3
				for t in tips:
					_tube(wings, [elbow, t], [0.008, 0.003], Color(0.15, 0.05, 0.05), 4)
				for i in tips.size():
					var a2: Vector3 = tips[i]
					var b2: Vector3 = tips[i + 1] if i + 1 < tips.size() else root3 + Vector3(0, -0.1, 0)
					_tri(wings, elbow, a2, b2, Color(0.45, 0.06, 0.06), Vector3(0, 0, -1))
					_tri(wings, elbow, b2, a2, Color(0.35, 0.04, 0.04), Vector3(0, 0, 1))
		return [_end(snow, true), _end(coal, true), _end(hat, false), _end(nose, true), _end(scarf, false), _end(sticks, true),
				_end(glow, false), _end(wings, false)])
	_add(root, parts[0], _snow_mat())
	_add(root, parts[1], _vmat("stone", 0.35))
	_add(root, parts[2], _vmat("cloth", 0.7) if variant == "" else _vmat("metal", 0.4, 0.3))
	_add(root, parts[3], _vmat("plant", 0.6))
	_add(root, parts[4], _vmat("cloth", 0.95))
	_add(root, parts[5], _vmat("wood", 0.9))
	if variant != "":
		var g := StandardMaterial3D.new()
		g.vertex_color_use_as_albedo = true
		g.vertex_color_is_srgb = true
		g.emission_enabled = true
		g.emission = Color(1.0, 0.55, 0.15) if variant == "demon" else Color(1.0, 0.85, 0.4)
		g.emission_energy_multiplier = 1.6
		_add(root, parts[6], g)
		_add(root, parts[7], _vmat("cloth", 0.8, -1.0, true))


# A coconut: a slightly egg-shaped brown nut with coarse fibres streaking it lengthwise, three dark "eyes" at
# one end and ridges down its sides. (collision: 0.12 x 0.22)
static func _coconut(root: Node3D) -> void:
	var parts := _cached("coconut", func() -> Array:
		var st := _begin()
		var prof := [[0.0, 0.0], [0.05, 0.006], [0.085, 0.03], [0.108, 0.07], [0.115, 0.11], [0.108, 0.15],
				[0.085, 0.185], [0.05, 0.208], [0.02, 0.216], [0.0, 0.218]]
		var col := func(i: int, a: float) -> Color:
			var fib := 0.5 + 0.5 * sin(a * 41.0 + sin(a * 7.0 + i) * 2.0)
			var c := Color(0.36, 0.22, 0.12).lerp(Color(0.52, 0.35, 0.19), fib * 0.7)
			if _h(float(i) * 5.0 + floor(a * 30.0)) > 0.8:
				c = c.darkened(0.25)
			if i >= prof.size() - 3:   # the eyes end: three dark dimples
				for k in 3:
					var ea := TAU * k / 3.0
					if absf(wrapf(a - ea, -PI, PI)) < 0.32 and i == prof.size() - 3:
						c = Color(0.12, 0.07, 0.04)
			return c
		var ridge := func(i: int, a: float) -> float:
			return 1.0 + 0.04 * absf(sin(a * 1.5)) + 0.012 * sin(a * 41.0 + i)
		_lathe(st, prof, 30, col, Vector3.ZERO, ridge)
		# the three eyes: real sunken dimples, dark and a little shiny
		var eyes := _begin()
		for k in 3:
			var ea := TAU * k / 3.0
			var ep := Vector3(cos(ea) * 0.034, 0.207, sin(ea) * 0.034)
			_lathe(eyes, [[0.0, -0.006], [0.014, -0.002], [0.016, 0.003], [0.0, 0.004]], 10,
					func(_i, _a): return Color(0.1, 0.06, 0.035), ep)
		# shaggy husk fibres: short wiry strands lying along the shell, frayed out more near the ends
		var rng := RandomNumberGenerator.new()
		rng.seed = 4242
		for k in 150:
			var t := rng.randf_range(0.05, 0.95)
			var a := rng.randf() * TAU
			var y := 0.218 * t
			var rr := 0.115 * sin(PI * t) * 1.02 + 0.004
			var p0 := Vector3(cos(a) * rr, y, sin(a) * rr)
			var outw := Vector3(cos(a), 0.0, sin(a))
			var along := Vector3(0, 1, 0).rotated(outw, rng.randf_range(-0.5, 0.5))
			var fray := 0.25 + 0.75 * absf(t - 0.5) * 2.0
			var len := rng.randf_range(0.025, 0.05)
			var p1 := p0 + along * len * (1.0 if rng.randf() < 0.5 else -1.0) + outw * len * 0.45 * fray
			var fc := Color(0.5, 0.34, 0.18).lerp(Color(0.66, 0.5, 0.3), rng.randf())
			_tube(st, [p0, p1], [0.0035, 0.0012], fc, 3)
		return [_end(st, true), _end(eyes, true)])
	_add(root, parts[0], _vmat("wood", 0.92))
	_add(root, parts[1], _vmat("stone", 0.4))


# A beehive: an old straw skep (a dome of coiled straw rope, stitched), on a little wooden stand, with an
# entrance hole at the bottom and a landing board. E sets the bees swarming round it (prop_animator "swarm").
# (collision: 0.33 x 0.95)
static func _beehive(root: Node3D) -> void:
	var parts := _cached("beehive", func() -> Array:
		var straw := _begin()
		var coils := 13
		var base_y := 0.36
		var h := 0.56
		for k in coils:
			var t0 := float(k) / coils
			var t1 := float(k + 1) / coils
			var r0: float = 0.32 * sqrt(maxf(0.0, 1.0 - pow(t0, 1.6))) + 0.01
			var r1: float = 0.32 * sqrt(maxf(0.0, 1.0 - pow(t1, 1.6))) + 0.01
			var y0 := base_y + h * t0
			var y1 := base_y + h * t1
			var light := Color(0.86, 0.7, 0.38) if k % 2 == 0 else Color(0.78, 0.62, 0.3)
			# each coil is a rounded roll: three rings bulging out
			var prof := [[r0, y0], [lerpf(r0, r1, 0.5) * 1.05 + 0.012, (y0 + y1) * 0.5], [r1, y1]]
			var coil := k
			var straw_col := func(_i: int, a: float) -> Color:
				var c := light.lerp(Color(0.6, 0.45, 0.2), 0.35 * (0.5 + 0.5 * sin(a * 60.0 + coil)))
				if absf(sin(a * 6.0 + coil * 0.9)) > 0.985:
					c = Color(0.45, 0.33, 0.16)   # the stitching binding the coils
				return c
			var hole := func(_i: int, a: float) -> float:   # the entrance hole, at the front of the bottom coil
				return 1.0 if absf(wrapf(a - PI * 0.5, -PI, PI)) > 0.28 or coil > 0 else 0.55
			_lathe(straw, prof, 28, straw_col, Vector3.ZERO, hole)
		# the hole's dark inside
		var dark := _begin()
		_box(dark, Vector3(0, base_y + 0.035, 0.2), Vector3(0.15, 0.06, 0.04), Color(0.05, 0.035, 0.02))
		# the stand: a round board on four legs, a landing board out the front
		var stand := _begin()
		var wood := Color(0.45, 0.3, 0.17)
		_lathe(stand, [[0.0, base_y - 0.05], [0.36, base_y - 0.05], [0.36, base_y], [0.0, base_y]], 20, func(_i, _a): return wood)
		for k in 4:
			var a := TAU * k / 4.0 + PI / 4.0
			_box(stand, Vector3(cos(a) * 0.25, (base_y - 0.05) * 0.5, sin(a) * 0.25), Vector3(0.05, base_y - 0.05, 0.05), wood.darkened(0.1))
		_box(stand, Vector3(0, base_y - 0.02, 0.38), Vector3(0.2, 0.02, 0.1), wood.lightened(0.06))
		return [_end(straw, true), _end(dark, false), _end(stand, false)])
	_add(root, parts[0], _vmat("cloth", 0.95))
	_add(root, parts[1], _vmat("wood", 1.0))
	_add(root, parts[2], _vmat("wood", 0.85))
	root.set_meta("hive_centre", Vector3(0, 0.62, 0))


static func _cached(key: String, build: Callable) -> Array:
	if not _cache.has(key):
		_cache[key] = build.call()
	return _cache[key]


# A coopered barrel: bulging staves of slightly different woods, four iron hoops, a planked head set into the
# chime, and a bung in its side. (collision: cylinder r 0.45, h 1.0)
static func _barrel(root: Node3D) -> void:
	var parts := _cached("barrel", func() -> Array:
		var staves := 20
		var bulge := func(y: float) -> float: return 0.375 + 0.06 * sin(PI * clampf(y, 0.0, 1.0))
		var wood := _begin()
		for s in staves:
			var a0 := TAU * s / staves
			var a1 := TAU * (s + 1) / staves
			var am := (a0 + a1) * 0.5
			var tone := Color(0.56, 0.35, 0.18).lerp(Color(0.68, 0.45, 0.24), _h(float(s)))
			tone = tone.darkened(0.12 * _h(float(s) + 9.0))
			var rings := 12
			for k in rings:
				var y0 := float(k) / rings
				var y1 := float(k + 1) / rings
				var r0: float = bulge.call(y0)
				var r1: float = bulge.call(y1)
				# each stave a little narrower than its share: dark seams between them
				var g := 0.006 / r0
				var p00 := Vector3(cos(a0 + g) * r0, y0, sin(a0 + g) * r0)
				var p01 := Vector3(cos(a1 - g) * r0, y0, sin(a1 - g) * r0)
				var p10 := Vector3(cos(a0 + g) * r1, y1, sin(a0 + g) * r1)
				var p11 := Vector3(cos(a1 - g) * r1, y1, sin(a1 - g) * r1)
				_quad(wood, p00, p10, p11, p01, tone, Vector3(cos(am), 0.0, sin(am)))
		# the seams: a dark core just inside the staves
		_lathe(wood, [[0.0, 0.03], [0.37, 0.03], [0.37 + 0.055, 0.5], [0.37, 0.97], [0.0, 0.97]], 40,
				_flat(Color(0.12, 0.07, 0.04)), Vector3.ZERO, func(i: int, _a: float) -> float: return 0.985)
		# the chime (the staves' ends standing above the head) and the head, planked
		for top in [true, false]:
			var y := 0.955 if top else 0.045
			var planks := 5
			for p in planks:
				var x0 := -0.36 + 0.72 * p / planks
				var x1 := -0.36 + 0.72 * (p + 1) / planks - 0.004
				var tone := Color(0.6, 0.4, 0.22).lerp(Color(0.5, 0.31, 0.16), _h(float(p) + 3.0))
				for k in 4:
					var xa := lerpf(x0, x1, k / 4.0)
					var xb := lerpf(x0, x1, (k + 1) / 4.0)
					var za := sqrt(maxf(0.0, 0.37 * 0.37 - xa * xa))
					var zb := sqrt(maxf(0.0, 0.37 * 0.37 - xb * xb))
					_quad(wood, Vector3(xa, y, -za), Vector3(xb, y, -zb), Vector3(xb, y, zb), Vector3(xa, y, za), tone, Vector3.UP if top else Vector3.DOWN)
		var iron := _begin()
		for y in [0.07, 0.25, 0.75, 0.93]:
			var r: float = bulge.call(y) + 0.004
			_lathe(iron, [[r - 0.002, y - 0.028], [r + 0.008, y - 0.024], [r + 0.009, y + 0.024], [r - 0.002, y + 0.028]], 40, _flat(Color(0.2, 0.19, 0.18)))
		# rivets on each hoop
		for y in [0.25, 0.75]:
			for k in 6:
				var a := TAU * k / 6.0 + 0.3
				var r: float = bulge.call(y) + 0.014
				_box(iron, Vector3(cos(a) * r, y, sin(a) * r), Vector3(0.012, 0.012, 0.012), Color(0.28, 0.27, 0.25), Basis(Vector3.UP, -a))
		# the bung
		var bung := _begin()
		_lathe(bung, [[0.0, 0.0], [0.03, 0.0], [0.028, 0.025], [0.0, 0.027]], 10, _flat(Color(0.38, 0.24, 0.12)))
		var bm := _end(bung, true)
		return [_end(wood, false), _end(iron, false), bm])
	_add(root, parts[0], _vmat("wood"))
	_add(root, parts[1], _vmat("metal", 0.55, 0.6))
	var bung := _add(root, parts[2], _vmat("wood"))
	bung.position = Vector3(0.0, 0.5, 0.428)
	bung.rotation.x = PI * 0.5


# A slatted shipping crate: a frame of boards round every face, slats with gaps between them (the dark inside
# shows through), a diagonal brace, stencilled "FRAGILE" and "THIS WAY UP" arrows, and a shipping label.
# (collision: box 0.9)
static func _crate(root: Node3D) -> void:
	var parts := _cached("crate", func() -> Array:
		var st := _begin()
		var hs := 0.45
		_box(st, Vector3(0, hs, 0), Vector3(0.84, 0.84, 0.84), Color(0.16, 0.1, 0.06), Basis(), true)   # the dark inside
		var pine := func(k: float) -> Color: return Color(0.8, 0.62, 0.38).lerp(Color(0.66, 0.48, 0.27), _h(k))
		# four sides: slats, then the brace, then the frame on top
		for f in 4:
			var yaw := PI * 0.5 * f
			var bas := Basis(Vector3.UP, yaw)
			var n := bas * Vector3.BACK
			var across := bas * Vector3.RIGHT
			for s in 4:
				var y := 0.1 + 0.07 + s * 0.2
				var c := n * (hs - 0.022) + Vector3.UP * y
				_box(st, c, Vector3(0.8, 0.165, 0.024), pine.call(f * 10.0 + s), bas)
			var dlen := sqrt(0.66 * 0.66 + 0.66 * 0.66)
			_box(st, n * (hs - 0.006) + Vector3.UP * hs, Vector3(dlen, 0.09, 0.022), pine.call(f + 40.0).darkened(0.06),
					bas * Basis(Vector3.BACK, PI * 0.25 * (1.0 if f % 2 == 0 else -1.0)))
			var fz := hs + 0.008
			for side in [-1.0, 1.0]:   # uprights (at the corners) and rails (top and bottom)
				_box(st, n * (fz - 0.015) + across * side * (hs - 0.045) + Vector3.UP * hs, Vector3(0.09, 0.9, 0.03 + 0.002 * f), pine.call(f + 60.0 + side), bas)
				_box(st, n * (fz - 0.013) + Vector3.UP * (hs + side * (hs - 0.045)), Vector3(0.72, 0.09, 0.026), pine.call(f + 70.0 + side), bas)
		# the lid: boards across, with two battens
		for k in 5:
			var x := -0.36 + 0.18 * k
			_box(st, Vector3(x, 0.9 - 0.012, 0), Vector3(0.172, 0.024, 0.86), pine.call(k + 90.0))
		for z in [-0.3, 0.3]:
			_box(st, Vector3(0, 0.9 + 0.012, z), Vector3(0.84, 0.024, 0.09), pine.call(z * 7.0 + 95.0).darkened(0.05))
		# nail heads on the frame
		var nails := _begin()
		for f in 4:
			var bas := Basis(Vector3.UP, PI * 0.5 * f)
			for side in [-1.0, 1.0]:
				for y in [0.17, 0.45, 0.73]:
					_box(nails, bas * Vector3(side * (hs - 0.045), y, hs + 0.024), Vector3(0.014, 0.014, 0.006), Color(0.25, 0.24, 0.24), bas)
		return [_end(st, false), _end(nails, false)])
	_add(root, parts[0], _vmat("wood"))
	_add(root, parts[1], _vmat("metal", 0.6, 0.5))
	# stencils and a shipping label (the same on every crate)
	var red := Color(0.62, 0.09, 0.07)
	var black := Color(0.08, 0.07, 0.06)
	for f in [0, 2]:
		var bas := Basis(Vector3.UP, PI * 0.5 * f)
		_label(root, "FRAGILE", red, bas, bas * Vector3(0.0, 0.4, 0.462), 52, 0.0019)
		_arrows(root, bas, bas * Vector3(0.0, 0.62, 0.462), black)
	for f in [1, 3]:
		var bas := Basis(Vector3.UP, PI * 0.5 * f)
		_label(root, "THIS WAY UP", black, bas, bas * Vector3(0.0, 0.26, 0.462), 40, 0.0016)
		_arrows(root, bas, bas * Vector3(0.0, 0.55, 0.462), black)
	var lb := Basis(Vector3.UP, PI * 0.5)
	var sticker := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.2, 0.13)
	sticker.mesh = qm
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color(0.93, 0.9, 0.8)
	paper.roughness = 0.9
	sticker.material_override = paper
	sticker.basis = lb
	sticker.position = lb * Vector3(-0.2, 0.75, 0.463)
	root.add_child(sticker)
	_label(root, "HEAVENLY\nFREIGHT CO.", black, lb, lb * Vector3(-0.2, 0.775, 0.465), 22, 0.0011)
	var bars := _begin()
	for k in 14:
		var w := 0.003 + 0.004 * _h(float(k) + 5.0)
		_box(bars, lb * Vector3(-0.27 + k * 0.0105, 0.72, 0.4645), Vector3(w, 0.035, 0.001), black, lb)
	_add(root, _end(bars, false), _vmat(""))


static func _label(root: Node3D, text: String, col: Color, bas: Basis, at: Vector3, size: int, px: float) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = px
	l.modulate = col
	l.outline_size = 0
	l.double_sided = false
	l.shaded = true
	l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.basis = bas
	l.position = at
	root.add_child(l)


# Two stencilled "this way up" arrows.
static func _arrows(root: Node3D, bas: Basis, at: Vector3, col: Color) -> void:
	var st := _begin()
	var n := bas * Vector3.BACK
	var x := bas * Vector3.RIGHT
	for side in [-1.0, 1.0]:
		var c: Vector3 = at + x * side * 0.07
		_quad(st, c + x * -0.012, c + x * 0.012, c + x * 0.012 + Vector3.UP * 0.07, c + x * -0.012 + Vector3.UP * 0.07, col, n)
		_tri(st, c + x * -0.035 + Vector3.UP * 0.07, c + x * 0.035 + Vector3.UP * 0.07, c + Vector3.UP * 0.11, col, n)
	_add(root, _end(st, false), _vmat("", 0.9))


# A floor lamp: a weighted base, a turned brass stem with collars, a pleated fabric shade with braid at both
# edges, a finial, and a pull chain. Its shade glows when it's on (prop_animator.gd's classic lamp).
# (collision: cylinder r 0.3, h 1.75)
static func _lamp(root: Node3D) -> void:
	var parts := _cached("lamp", func() -> Array:
		var brass := _begin()
		var b := Color(0.72, 0.56, 0.28)
		_lathe(brass, [[0.0, 0.0], [0.23, 0.0], [0.245, 0.012], [0.24, 0.035], [0.2, 0.05], [0.12, 0.065], [0.06, 0.09],
				[0.03, 0.12], [0.02, 0.15], [0.017, 0.5], [0.026, 0.51], [0.026, 0.54], [0.017, 0.55], [0.016, 1.0],
				[0.025, 1.01], [0.025, 1.04], [0.016, 1.05], [0.015, 1.33], [0.03, 1.35], [0.03, 1.39], [0.0, 1.4]], 20, _flat(b))
		# the harp holding the shade, and the finial on top
		for side in [-1.0, 1.0]:
			_tube(brass, [Vector3(side * 0.02, 1.38, 0), Vector3(side * 0.09, 1.5, 0), Vector3(side * 0.03, 1.69, 0)], [0.006, 0.006, 0.006], b, 5)
		_lathe(brass, [[0.0, 1.69], [0.02, 1.695], [0.025, 1.715], [0.012, 1.735], [0.0, 1.745]], 10, _flat(b), Vector3.ZERO)
		# pull chain
		for k in 8:
			_box(brass, Vector3(0.07, 1.42 - k * 0.022, 0.0), Vector3(0.008, 0.012, 0.008), b.darkened(0.15))
		var bulb := _begin()
		_lathe(bulb, [[0.0, 1.4], [0.018, 1.405], [0.04, 1.44], [0.045, 1.47], [0.035, 1.5], [0.0, 1.515]], 14, _flat(Color(1.0, 0.97, 0.88)))
		var shade := _begin()
		var cloth := Color(0.96, 0.88, 0.66)
		var pleat := func(_i: int, a: float) -> float: return 1.0 + 0.025 * cos(a * 36.0)
		_lathe(shade, [[0.285, 1.37], [0.155, 1.69]], 72, func(_i: int, a: float) -> Color: return cloth.darkened(0.08 * (0.5 + 0.5 * cos(a * 36.0))), Vector3.ZERO, pleat)
		var trim := _begin()
		_ring(trim, Vector3(0, 1.37, 0), 0.29, 0.01, Color(0.72, 0.5, 0.2), 36, 5)
		_ring(trim, Vector3(0, 1.69, 0), 0.158, 0.008, Color(0.72, 0.5, 0.2), 36, 5)
		return [_end(brass, true), _end(bulb, true), _end(shade, true), _end(trim, true)])
	_add(root, parts[0], _vmat("metal", 0.3, 0.85))
	_add(root, parts[1], _vmat("glossy", 0.2))
	# (each lamp its own shade material: switching one on mustn't light them all)
	var sm := StandardMaterial3D.new()
	sm.vertex_color_use_as_albedo = true
	sm.vertex_color_is_srgb = true
	Surfaces.apply(sm, "cloth")
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	sm.emission_enabled = true
	sm.emission = Color(1.0, 0.82, 0.5)
	sm.emission_energy_multiplier = 0.7
	_add(root, parts[2], sm)
	_add(root, parts[3], _vmat("cloth", 0.8))


# A cast-iron cooking pot: rounded belly, rolled rim, two loop handles, a lid with a knob, sitting a little
# askew so a sliver of the dark inside shows. (collision: cylinder r 0.35, h 0.6)
static func _pot(root: Node3D) -> void:
	var parts := _cached("pot", func() -> Array:
		var st := _begin()
		var iron := Color(0.2, 0.2, 0.21)
		var col := func(i: int, a: float) -> Color:
			return iron.lerp(Color(0.3, 0.22, 0.16), 0.25 * _h(float(i) * 3.1 + floor(a * 4.0)))   # a little rust
		_lathe(st, [[0.0, 0.0], [0.17, 0.0], [0.22, 0.015], [0.26, 0.06], [0.285, 0.14], [0.29, 0.25], [0.284, 0.36],
				[0.276, 0.42], [0.285, 0.435], [0.29, 0.45], [0.283, 0.462], [0.268, 0.46], [0.262, 0.42],
				[0.27, 0.3], [0.25, 0.12], [0.18, 0.04], [0.0, 0.035]], 40, col)
		# feet
		for k in 3:
			var a := TAU * k / 3.0
			_box(st, Vector3(cos(a) * 0.17, 0.0, sin(a) * 0.17), Vector3(0.06, 0.03, 0.06), iron.darkened(0.1), Basis(Vector3.UP, -a))
		# handles: loops on two sides
		for side in [-1.0, 1.0]:
			var pts := []
			var rad := []
			for k in 9:
				var t := PI * k / 8.0
				pts.append(Vector3(side * (0.28 + 0.06 * sin(t)), 0.36 + 0.06 * cos(t), 0.0))
				rad.append(0.013)
			_tube(st, pts, rad, iron, 6)
		# the lid, domed, set slightly askew
		var lid := _begin()
		_lathe(lid, [[0.0, 0.0], [0.27, 0.0], [0.278, 0.012], [0.26, 0.03], [0.2, 0.06], [0.1, 0.08], [0.035, 0.085],
				[0.035, 0.11], [0.05, 0.12], [0.045, 0.135], [0.0, 0.14]], 40, col)
		return [_end(st, true), _end(lid, true)])
	_add(root, parts[0], _vmat("metal", 0.6, 0.55))
	var lid := _add(root, parts[1], _vmat("metal", 0.55, 0.55))
	lid.position = Vector3(0.025, 0.452, 0.0)
	lid.rotation.z = -0.06


# A garden bench: three seat slats with gaps, a rounded front, trestle legs splayed out with a stretcher between.
# (collision: box 1.6 x 0.5 x 0.5)
static func _bench(root: Node3D) -> void:
	var parts := _cached("bench", func() -> Array:
		var st := _begin()
		var tone := func(k: float) -> Color: return Color(0.55, 0.34, 0.19).lerp(Color(0.46, 0.28, 0.15), _h(k))
		for s in 3:
			var z := -0.16 + 0.16 * s
			_box(st, Vector3(0, 0.455, z), Vector3(1.58, 0.045, 0.145), tone.call(float(s)))
			_box(st, Vector3(0, 0.432, z), Vector3(1.56, 0.003, 0.13), tone.call(float(s)).darkened(0.3))
		for side in [-1.0, 1.0]:
			var x: float = side * 0.62
			for lz in [-1.0, 1.0]:   # two legs each end, splayed
				var top := Vector3(x, 0.42, lz * 0.13)
				var foot := Vector3(x, 0.0, lz * 0.21)
				var d := (top - foot)
				var bas := Basis(Vector3.RIGHT, -atan2(d.z, d.y))
				_box(st, (top + foot) * 0.5, Vector3(0.06, d.length(), 0.07), tone.call(x * 3.0 + lz), bas)
			_box(st, Vector3(x, 0.415, 0), Vector3(0.07, 0.05, 0.46), tone.call(x + 20.0).darkened(0.05))   # cleat under the seat
			_box(st, Vector3(x, 0.12, 0), Vector3(0.05, 0.05, 0.38), tone.call(x + 30.0))                    # foot rail
		_box(st, Vector3(0, 0.15, 0), Vector3(1.2, 0.06, 0.05), tone.call(50.0))   # stretcher
		var bolts := _begin()
		for side in [-1.0, 1.0]:
			for z in [-0.16, 0.0, 0.16]:
				_box(bolts, Vector3(side * 0.62, 0.478, z), Vector3(0.016, 0.004, 0.016), Color(0.2, 0.2, 0.2))
		return [_end(st, false), _end(bolts, false)])
	_add(root, parts[0], _vmat("wood"))
	_add(root, parts[1], _vmat("metal", 0.5, 0.6))


# A stack of four old books: hard covers a little bigger than the pages, rounded spines with gilt bands and
# a gilt title panel, page edges in fine lines, each book turned a little on the one below.
# (collision: box 0.45 x 0.35 x 0.3)
static func _books(root: Node3D) -> void:
	var parts := _cached("books", func() -> Array:
		var covers := _begin()
		var pages := _begin()
		var gilt := _begin()
		var books := [
			[0.42, 0.075, 0.29, Color(0.48, 0.1, 0.1), 0.0, Vector2(0.0, 0.0)],
			[0.39, 0.06, 0.27, Color(0.12, 0.2, 0.4), 0.1, Vector2(0.015, -0.005)],
			[0.4, 0.085, 0.28, Color(0.16, 0.32, 0.18), -0.07, Vector2(-0.01, 0.01)],
			[0.33, 0.05, 0.24, Color(0.42, 0.27, 0.14), 0.18, Vector2(0.02, 0.0)],
		]
		var y := 0.0
		for bk in books:
			var w: float = bk[0]
			var th: float = bk[1]
			var dp: float = bk[2]
			var cc: Color = bk[3]
			var bas := Basis(Vector3.UP, bk[4])
			var off: Vector2 = bk[5]
			var c := Vector3(off.x, y + th * 0.5, off.y)
			var board := 0.007
			for s in [-1.0, 1.0]:   # the boards
				_box(covers, c + bas * Vector3(0.0, s * (th * 0.5 - board * 0.5), 0.003), Vector3(w, board, dp), cc, bas)
			_box(pages, c + bas * Vector3(0.0, 0.0, 0.006), Vector3(w - 0.012, th - board * 2.0 + 0.001, dp - 0.02), Color(0.93, 0.89, 0.78), bas)
			# the spine: a half-round along the back edge
			var r := th * 0.5
			var spine := []
			for k in 9:
				var t := -PI * 0.5 + PI * k / 8.0
				spine.append([cos(t), sin(t)])
			for k in 8:
				var p0: Array = spine[k]
				var p1: Array = spine[k + 1]
				var a0 := c + bas * Vector3(-w * 0.5, p0[1] * r, -dp * 0.5 + 0.003 - p0[0] * r * 0.55)
				var a1 := c + bas * Vector3(-w * 0.5, p1[1] * r, -dp * 0.5 + 0.003 - p1[0] * r * 0.55)
				var b0 := c + bas * Vector3(w * 0.5, p0[1] * r, -dp * 0.5 + 0.003 - p0[0] * r * 0.55)
				var b1 := c + bas * Vector3(w * 0.5, p1[1] * r, -dp * 0.5 + 0.003 - p1[0] * r * 0.55)
				var out := bas * Vector3(0.0, (p0[1] + p1[1]) * 0.5, -(p0[0] + p1[0]) * 0.5)
				_quad(covers, a0, b0, b1, a1, cc.darkened(0.08), out)
				# gilt bands round the spine
				for bx in [-0.36, -0.3, 0.3, 0.36]:
					var gx: float = bx * w
					var g0 := c + bas * Vector3(gx - 0.004, p0[1] * r * 1.03, -dp * 0.5 + 0.003 - p0[0] * r * 0.58)
					var g1 := c + bas * Vector3(gx - 0.004, p1[1] * r * 1.03, -dp * 0.5 + 0.003 - p1[0] * r * 0.58)
					var g2 := c + bas * Vector3(gx + 0.004, p1[1] * r * 1.03, -dp * 0.5 + 0.003 - p1[0] * r * 0.58)
					var g3 := c + bas * Vector3(gx + 0.004, p0[1] * r * 1.03, -dp * 0.5 + 0.003 - p0[0] * r * 0.58)
					_quad(gilt, g0, g1, g2, g3, Color(0.85, 0.66, 0.25), out)
			# the spine's ends, and a gilt title panel
			for s in [-1.0, 1.0]:
				for k in 8:
					var p0: Array = spine[k]
					var p1: Array = spine[k + 1]
					_tri(covers, c + bas * Vector3(s * w * 0.5, 0.0, -dp * 0.5 + 0.003),
							c + bas * Vector3(s * w * 0.5, p0[1] * r, -dp * 0.5 + 0.003 - p0[0] * r * 0.55),
							c + bas * Vector3(s * w * 0.5, p1[1] * r, -dp * 0.5 + 0.003 - p1[0] * r * 0.55), cc.darkened(0.15), bas * Vector3(s, 0, 0))
			_box(gilt, c + bas * Vector3(0.0, 0.0, -dp * 0.5 + 0.003 - r * 0.57), Vector3(w * 0.34, r * 0.8, 0.003), Color(0.8, 0.6, 0.22), bas)
			y += th
		return [_end(covers, false), _end(pages, false), _end(gilt, false)])
	_add(root, parts[0], _vmat("leather"))
	_add(root, parts[1], _page_mat())
	_add(root, parts[2], _vmat("metal", 0.35, 0.8))


static func _page_mat() -> StandardMaterial3D:
	if _cache.has("pages"):
		return _cache["pages"]
	var img := Image.create(4, 64, false, Image.FORMAT_RGB8)
	for y in 64:
		var v := 0.93 - 0.18 * float(y % 3 == 0) - 0.06 * _h(float(y))
		for x in 4:
			img.set_pixel(x, y, Color(v, v * 0.96, v * 0.86))
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(4.0, 4.0, 4.0)
	m.roughness = 0.95
	_cache["pages"] = m
	return m


# An apple: a proper apple shape (dimples top and bottom, a little lopsided), red streaked over a yellow-green
# blush, a speckle of lenticels, a curved stem and a leaf. (collision: box 0.26 x 0.28 x 0.26)
static func _apple(root: Node3D) -> void:
	var fw = load("res://scripts/fine_ware.gd")   # (it builds on this file: loaded when first asked for)
	fw.FK.build(root, "apple", func(k: Dictionary) -> void: fw.apple(k))


# The big floppy pickle (Ted's wife: "still needs work"): a fat, slightly bent dill pickle lying on its side,
# rounded at both ends, with real warty bumps raised out of its skin (not stuck on), dark green with paler
# bumps and speckles, a yellowish cut end, and a wet brine shine. (collision: box 0.5 x 0.42 x 1.5)
static func _pickle(root: Node3D) -> void:
	var parts := _cached("pickle", func() -> Array:
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var bumps := []
		for k in 58:
			bumps.append([rng.randf_range(0.08, 0.92), rng.randf() * TAU, rng.randf_range(0.4, 1.0)])
		var rings := 56
		var around := 36
		var rmax := 0.19
		var center := func(u: float) -> Vector3:
			return Vector3(0.07 * sin(PI * u) - 0.035 + 0.02 * sin(u * 9.0), rmax + 0.012 * sin(PI * u), -0.72 + 1.44 * u)
		var radius := func(u: float, a: float) -> float:
			var end := pow(sin(PI * clampf(u, 0.0, 1.0)), 0.42)
			var r := rmax * end * (1.0 + 0.035 * sin(u * 23.0 + a * 2.0) + 0.02 * sin(a * 5.0 + u * 7.0))
			for b in bumps:
				var du: float = (u - b[0]) * 1.44
				var da := wrapf(a - b[1], -PI, PI) * rmax
				var d2 := du * du + da * da
				r += 0.016 * float(b[2]) * exp(-d2 / 0.0006) * end
			return r
		var st := _begin()
		var grid := []
		for i in rings + 1:
			var u := float(i) / rings
			var row := []
			for j in around + 1:
				var a := TAU * j / around
				var r: float = radius.call(u, a)
				var c: Vector3 = center.call(u)
				var p := c + Vector3(cos(a), sin(a), 0.0) * r
				# colour: dark green, paler on the bumps, faint stripes, speckles, yellowish towards the ends
				var bump := 0.0
				for b in bumps:
					var du: float = (u - b[0]) * 1.44
					var da := wrapf(a - b[1], -PI, PI) * rmax
					bump = maxf(bump, exp(-(du * du + da * da) / 0.0005))
				var col := Color(0.16, 0.29, 0.07).lerp(Color(0.3, 0.45, 0.12), 0.35 + 0.3 * pow(0.5 + 0.5 * cos(a * 8.0 + u * 3.0), 3.0))
				col = col.lerp(Color(0.3, 0.44, 0.14), bump * 0.5)
				if _h(float(i * 41 + j)) > 0.92:
					col = col.lightened(0.18)
				col = col.lerp(Color(0.56, 0.55, 0.2), 0.45 * pow(absf(u - 0.5) * 2.0, 6.0))
				row.append([p, col])
			grid.append(row)
		for i in rings:
			for j in around:
				var q := [grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1]]
				var mid: Vector3 = center.call((i + 0.5) / rings)
				var out: Vector3 = (q[0][0] + q[2][0]) * 0.5 - mid
				for t in [[0, 1, 2], [0, 2, 3]]:
					var a: Array = q[t[0]]
					var b: Array = q[t[1]]
					var c: Array = q[t[2]]
					var pa: Vector3 = a[0]
					var pb: Vector3 = b[0]
					var pc: Vector3 = c[0]
					var cb: Color = b[1]
					var cc: Color = c[1]
					if (pb - pa).cross(pc - pa).dot(out) > 0.0:
						var tp := pb
						pb = pc
						pc = tp
						var tc := cb
						cb = cc
						cc = tc
					st.set_color(a[1])
					st.add_vertex(pa)
					st.set_color(cb)
					st.add_vertex(pb)
					st.set_color(cc)
					st.add_vertex(pc)
		# real warts (Sara, Nov 27, with two example pickles: "needs warts"): round nubs standing out of the skin,
		# each a little dome sunk half its height into it (so none floats). (Ted, Dec 1: "the bumps all over look
		# like warts, can we make them a little smaller and smoother, and not such a big color difference": half
		# the size, low, round, a shade paler than the skin and no shinier)
		var warts := _begin()
		for b in bumps:
			var u: float = b[0]
			var a: float = b[1]
			var n := Vector3(cos(a), sin(a), 0.0)
			var p: Vector3 = center.call(u) + n * (radius.call(u, a) as float)
			var r := 0.011 + 0.008 * float(b[2])
			var tone := Color(0.21, 0.36, 0.09).lerp(Color(0.28, 0.43, 0.13), _h(u * 31.0 + a))
			_dome(warts, p - n * r * 0.3, n, r, r * 0.62, tone)
		return [_end(st, true), _end(warts, true)])
	_add(root, parts[0], _vmat("glossy", 0.42))   # (Sara, Nov 29: "slightly less shiny")
	_add(root, parts[1], _vmat("glossy", 0.42))


# A small dome (radius r, height h) standing on `at`, facing along `n`.
static func _dome(st: SurfaceTool, at: Vector3, n: Vector3, r: float, h: float, col: Color) -> void:
	var y := n.normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	var rings := 4
	var sides := 10
	var pt := func(i: int, j: int) -> Vector3:
		var t := float(i) / rings           # 0 base .. 1 top
		var ang := TAU * j / sides
		var rr := r * cos(t * PI * 0.5)
		return at + (x * cos(ang) + z * sin(ang)) * rr + y * h * sin(t * PI * 0.5)
	for i in rings:
		for j in sides:
			var a: Vector3 = pt.call(i, j)
			var b: Vector3 = pt.call(i, j + 1)
			var c: Vector3 = pt.call(i + 1, j + 1)
			var d: Vector3 = pt.call(i + 1, j)
			var out := ((a + c) * 0.5 - at).normalized()
			var shade := col.lightened(0.12 * float(i) / rings)
			_tri(st, a, b, c, shade, out)
			if i < rings - 1:
				_tri(st, a, c, d, shade, out)


# ---------------------------------------------------------------- new street and garden props

# A galvanised steel garbage can: ribbed sides, a rolled rim, a domed lid with a handle, side handles.
# (collision: cylinder r 0.3, h 0.85)
static func _trash_can(root: Node3D) -> void:
	var parts := _cached("trash_can2", func() -> Array:
		var st := _begin()
		var zinc := Color(0.64, 0.66, 0.66)
		# galvanised spangle: patches of slightly different grey, plus a darker grime band near the foot
		var col := func(i: int, a: float) -> Color:
			var sp := _h(floor(a * 9.0) * 3.1 + floor(float(i) * 0.5) * 1.7)
			var cc := zinc.lerp(Color(0.52, 0.54, 0.55), sp * 0.4)
			return cc.darkened(0.12) if i < 6 else cc
		# a foot ring, the body with its corrugated ribs, and a rolled top rim
		var prof := [[0.0, 0.0], [0.225, 0.0], [0.235, 0.006], [0.24, 0.02], [0.236, 0.035], [0.243, 0.05]]
		prof.append([0.25, 0.07])
		for k in 7:   # pressed ribs: narrow raised bands with plain wall between
			var y := 0.11 + k * 0.095
			prof.append([0.25, y - 0.02])
			prof.append([0.257, y - 0.01])
			prof.append([0.259, y])
			prof.append([0.257, y + 0.01])
			prof.append([0.25, y + 0.02])
		prof.append_array([[0.25, 0.75], [0.258, 0.758], [0.268, 0.766], [0.272, 0.776], [0.266, 0.786], [0.254, 0.784], [0.24, 0.776], [0.0, 0.776]])
		# a couple of knocks in it (it has had a life)
		var dent := func(i: int, a: float) -> float:
			var d := 0.0
			for dd in [[2.2, 0.35, 0.03], [4.6, 0.62, 0.02]]:
				var da := absf(wrapf(a - dd[0], -PI, PI))
				var dy := absf(float(i) / prof.size() - dd[1])
				d += dd[2] * maxf(0.0, 1.0 - da / 0.35) * maxf(0.0, 1.0 - dy / 0.15)
			return 1.0 - d
		_lathe(st, prof, 48, col, Vector3.ZERO, dent)
		# side handles: riveted bracket plates and a round bar between them
		var trim := _begin()
		for side in [-1.0, 1.0]:
			for z in [-0.075, 0.075]:
				_box(trim, Vector3(side * 0.262, 0.6, z), Vector3(0.012, 0.06, 0.035), zinc.darkened(0.08))
				_lathe(trim, [[0.0, 0.0], [0.007, 0.0], [0.006, 0.004], [0.0, 0.006]], 6, func(_i, _a): return zinc.darkened(0.2),
						Vector3(side * 0.269, 0.6, z))
			var pts := []
			var rad := []
			for k in 9:
				var t := PI * k / 8.0
				pts.append(Vector3(side * (0.268 + 0.045 * sin(t)), 0.6 - 0.02 * sin(t), -0.075 + 0.15 * k / 8.0))
				rad.append(0.011)
			_tube(trim, pts, rad, zinc.darkened(0.05), 8)
		# the lid: a lip that fits over the rim, a shallow dome with ribs, and an arched handle on two feet
		var lid := [[0.0, 0.77], [0.285, 0.77], [0.292, 0.778], [0.293, 0.8], [0.285, 0.81], [0.26, 0.816], [0.2, 0.836],
				[0.19, 0.84], [0.17, 0.838], [0.12, 0.852], [0.06, 0.86], [0.0, 0.862]]
		_lathe(st, lid, 48, col)
		for k in 8:   # pressed ribs radiating on the dome
			var ra := TAU * k / 8.0 + 0.2
			var d := Vector3(cos(ra), 0, sin(ra))
			_tube(trim, [d * 0.08 + Vector3.UP * 0.857, d * 0.17 + Vector3.UP * 0.842, d * 0.255 + Vector3.UP * 0.82], [0.006, 0.006, 0.004], zinc, 5)
		var hp := []
		var hr := []
		for k in 11:
			var t := PI * k / 10.0
			hp.append(Vector3(-0.09 * cos(t), 0.862 + 0.055 * sin(t), 0.0))
			hr.append(0.012)
		_tube(trim, hp, hr, zinc.darkened(0.12), 8)
		for s in [-1.0, 1.0]:
			_lathe(trim, [[0.0, 0.0], [0.022, 0.0], [0.016, 0.012], [0.0, 0.014]], 10, func(_i, _a): return zinc.darkened(0.15), Vector3(s * 0.09, 0.856, 0))
		return [_end(st, true), _end(trim, true)])
	_add(root, parts[0], _vmat("metal", 0.5, 0.7))
	_add(root, parts[1], _vmat("metal", 0.4, 0.75))


# A rounded-rectangle loft: rows of [y, half_x, half_z, corner_radius], each a rounded rectangle round the y axis
# (centred on x = 0, z = zc), joined into a smooth moulded shell (for plastic bins and the like).
static func _rrect_loft(st: SurfaceTool, rows: Array, col: Callable, seg := 4, zc := 0.0) -> void:
	var rings := []
	for r in rows:
		var y: float = r[0]
		var hx: float = r[1]
		var hz: float = r[2]
		var rc: float = minf(r[3], minf(hx, hz) - 0.001)
		var ring := []
		for q in 4:
			var cx := (hx - rc) * (1.0 if q == 0 or q == 3 else -1.0)
			var cz := (hz - rc) * (1.0 if q < 2 else -1.0)
			for k in seg + 1:
				var a := PI * 0.5 * q + PI * 0.5 * k / seg
				ring.append(Vector3(cx + cos(a) * rc, y, zc + cz + sin(a) * rc))
		rings.append(ring)
	for i in rings.size() - 1:
		var r0: Array = rings[i]
		var r1: Array = rings[i + 1]
		for k in r0.size():
			var k1 := (k + 1) % r0.size()
			var a: Vector3 = r0[k]
			var b: Vector3 = r0[k1]
			var cc: Vector3 = r1[k1]
			var d: Vector3 = r1[k]
			var mid := (a + b + cc + d) * 0.25
			var out := Vector3(mid.x, 0.0, mid.z - zc)
			if out.length() < 0.001:
				out = Vector3.UP if a.y > rows[0][0] else Vector3.DOWN
			if (a - b).length() < 0.0001 and (cc - d).length() < 0.0001:
				continue
			_quad(st, a, b, cc, d, col.call(i, mid), out)


# A wheelie bin: a moulded body (rounded corners, a stacking rim round the top, ribs down the sides and front, a
# recessed front panel with a little label), a hinged lid with a lip and a finger grip, a handle bar across the
# back, an axle housing and two chunky wheels. (collision: box 0.6 x 1.05 x 0.72)
static func _wheelie_bin(root: Node3D) -> void:
	var parts := _cached("wheelie_bin2", func() -> Array:
		var Vehicles = load("res://scripts/vehicles.gd")
		var st := _begin()
		var green := Color(0.15, 0.38, 0.2)
		var shade := func(i: int, p: Vector3) -> Color:
			return green.darkened(0.08 if i == 0 else 0.0).lerp(Color(0.12, 0.3, 0.16), 0.15 * (0.5 + 0.5 * sin(p.y * 40.0)) * 0.0)
		# body: closed rounded bottom, tapered walls, a thickened stacking rim
		_rrect_loft(st, [[0.06, 0.001, 0.001, 0.0], [0.06, 0.2, 0.21, 0.05], [0.075, 0.24, 0.25, 0.06], [0.11, 0.252, 0.262, 0.065],
				[0.86, 0.285, 0.31, 0.07], [0.88, 0.3, 0.325, 0.075], [0.93, 0.3, 0.325, 0.075], [0.94, 0.29, 0.315, 0.07],
				[0.94, 0.001, 0.001, 0.0]], shade, 5)
		var trim := _begin()
		# moulded ribs down each side and the front, following the taper
		for side in [-1.0, 1.0]:
			for z in [-0.14, 0.0, 0.14]:
				var p0 := Vector3(side * 0.254, 0.16, z)
				var p1 := Vector3(side * 0.283, 0.82, z * 1.15)
				Vehicles.soft_box(trim, (p0 + p1) * 0.5, Vector3(0.026, p0.distance_to(p1), 0.035), 0.01, green.lightened(0.04),
						Basis(Vector3.BACK, side * atan2(p1.x - p0.x, p1.y - p0.y) * -1.0), 3)
		for x in [-0.17, 0.17]:
			var p0 := Vector3(x, 0.16, 0.264)
			var p1 := Vector3(x * 1.1, 0.82, 0.308)
			Vehicles.soft_box(trim, (p0 + p1) * 0.5, Vector3(0.035, p0.distance_to(p1), 0.026), 0.01, green.lightened(0.04),
					Basis(Vector3.RIGHT, -atan2(p1.z - p0.z, p1.y - p0.y)), 3)
		# a white label on the front panel
		var tilt := Basis(Vector3.RIGHT, -atan2(0.044, 0.66))
		Vehicles.soft_box(trim, Vector3(0, 0.62, 0.297), Vector3(0.16, 0.11, 0.006), 0.002, Color(0.92, 0.92, 0.88), tilt, 2)
		Vehicles.soft_box(trim, Vector3(0, 0.635, 0.3), Vector3(0.1, 0.018, 0.004), 0.001, Color(0.2, 0.45, 0.25), tilt, 1)
		Vehicles.soft_box(trim, Vector3(0, 0.605, 0.3), Vector3(0.07, 0.012, 0.004), 0.001, Color(0.4, 0.42, 0.42), tilt, 1)
		# the lid: overhangs a little, a lip at the front with a finger grip, ribs across the top, hinge knuckles
		var lid := green.lightened(0.05)
		Vehicles.soft_box(trim, Vector3(0, 0.965, -0.005), Vector3(0.63, 0.05, 0.69), 0.02, lid, Basis(), 4)
		Vehicles.soft_box(trim, Vector3(0, 0.95, 0.345), Vector3(0.6, 0.08, 0.03), 0.012, lid, Basis(), 3)
		Vehicles.soft_box(trim, Vector3(0, 0.915, 0.36), Vector3(0.24, 0.02, 0.04), 0.008, lid.darkened(0.1), Basis(), 2)
		for z in [-0.16, 0.0, 0.16]:
			Vehicles.soft_box(trim, Vector3(0, 0.993, z), Vector3(0.5, 0.012, 0.04), 0.005, lid.lightened(0.03), Basis(), 2)
		var dark := _begin()
		var black := Color(0.1, 0.1, 0.11)
		for x in [-0.22, -0.07, 0.07, 0.22]:
			_tube(dark, [Vector3(x - 0.05, 0.955, -0.345), Vector3(x + 0.05, 0.955, -0.345)], [0.022, 0.022], green.darkened(0.15), 8)
		# the handle bar across the back, on two moulded brackets
		for x in [-0.24, 0.24]:
			Vehicles.soft_box(trim, Vector3(x, 0.89, -0.335), Vector3(0.05, 0.08, 0.06), 0.015, green.darkened(0.05), Basis(), 3)
		_tube(dark, [Vector3(-0.27, 0.9, -0.37), Vector3(0.27, 0.9, -0.37)], [0.02, 0.02], black, 10)
		# axle housing and wheels at the back bottom
		Vehicles.soft_box(trim, Vector3(0, 0.13, -0.27), Vector3(0.5, 0.1, 0.09), 0.025, green.darkened(0.1), Basis(), 3)
		_tube(dark, [Vector3(-0.3, 0.1, -0.29), Vector3(0.3, 0.1, -0.29)], [0.014, 0.014], Color(0.35, 0.35, 0.36), 8)
		var wheels := _begin()
		for side in [-1.0, 1.0]:
			Vehicles.wheel(wheels, Vector3(side * 0.285, 0.1, -0.29), 0.1, 0.05, side)
		# two little feet at the front
		for x in [-0.15, 0.15]:
			Vehicles.soft_box(dark, Vector3(x, 0.035, 0.18), Vector3(0.07, 0.07, 0.05), 0.015, black, Basis(), 2)
		return [_end(st, true), _end(trim, true), _end(dark, true), _end(wheels, true)])
	_add(root, parts[0], _vmat("glossy", 0.55))
	_add(root, parts[1], _vmat("glossy", 0.55))
	_add(root, parts[2], _vmat("", 0.75))
	_add(root, parts[3], _vmat("", 0.8))


# ---- leaves and flowers: small cards with a cut-out leaf, many of them (MultiMesh), round lumpy clumps ----

static func _leaf_mat(kind: String, sway := 1.0) -> Material:
	var key := "leafmat:%s:%.1f" % [kind, sway]
	if _cache.has(key):
		return _cache[key]
	if _cache.has("leaftex:" + kind):
		return _leaf_shaded(key, _cache["leaftex:" + kind], sway)
	var px := 128 if kind in ["spray", "sprig", "maple"] else 64
	var img := Image.create(px, px, false, Image.FORMAT_RGBA8)
	for y in px:
		for x in px:
			var u := (x + 0.5) / px - 0.5
			var v := (y + 0.5) / px
			var a := 0.0
			var c := Color(1, 1, 1)
			match kind:
				"spray":   # a leafy shoot: a twig (from the bottom of the card) with leaves either side and one at the tip
					var tv := 1.0 - v
					if absf(u) < 0.012 and tv < 0.8:
						a = 1.0
						c = Color(0.5, 0.46, 0.36)
					for k in 7:
						var joins := 0.06 + 0.115 * k
						var ang := (1.0 - 0.07 * k) * (-1.0 if k % 2 == 0 else 1.0)
						var leaf_len := 0.33
						if k == 6:
							joins = 0.74
							ang = 0.0
							leaf_len = 0.25
						var d := Vector2(sin(ang), cos(ang))
						var rel := Vector2(u, tv - joins)
						var along := rel.dot(d) / leaf_len
						var across := (rel.x * d.y - rel.y * d.x) / leaf_len
						if along > 0.0 and along < 1.0:
							var w := 0.25 * sin(PI * along) * (1.0 - 0.3 * along)
							if absf(across) < w:
								a = 1.0
								c = Color(1, 1, 1).darkened(0.1 * (k % 3) + 0.12 * (1.0 - absf(across) / maxf(w, 0.01)))
								if absf(across) < 0.018:
									c = Color(0.82, 0.88, 0.7)
				"maple":   # one big maple leaf: five pointed lobes on a stalk (Sara's maple pictures, Nov 28)
					var tv := 1.0 - v
					var mid := Vector2(0.0, 0.42)
					var rel := Vector2(u, tv) - mid
					var ang := atan2(rel.x, rel.y)   # 0 = up the card
					var reach := 0.13
					for lobe in [[0.0, 0.55], [0.95, 0.47], [-0.95, 0.47], [1.95, 0.3], [-1.95, 0.3]]:
						var off := absf(wrapf(ang - float(lobe[0]), -PI, PI))
						if off < 0.62:
							# (a pointed lobe with a tooth either side of it)
							reach = maxf(reach, 0.13 + (float(lobe[1]) - 0.13) * pow(cos(off * 2.53), 1.4) * (0.82 + 0.18 * cos(off * 17.0)))
					if rel.length() < reach:
						a = 1.0
						c = Color(1, 1, 1).darkened(0.16 * rel.length() / 0.5)
						for lobe in [0.0, 0.95, -0.95, 1.95, -1.95]:
							if absf(wrapf(ang - float(lobe), -PI, PI)) < 0.035 and rel.length() > 0.03:
								c = Color(0.86, 0.9, 0.74)   # a vein up each lobe
					if absf(u) < 0.014 and tv < 0.42:
						a = 1.0
						c = Color(0.6, 0.5, 0.36)
				"sprig":   # a conifer sprig: a twig thick with needles sweeping forward, narrowing to the tip
					var tv := 1.0 - v
					var half := 0.42 * (1.0 - 0.55 * tv) * smoothstep(0.0, 0.07, tv)
					# (more needle than gap, so the sprig stays whole when it's small on screen)
					if absf(u) < half and fposmod(tv * 22.0 - absf(u) * 9.0, 1.0) < 0.62:
						a = 1.0
						c = Color(1, 1, 1).darkened(0.35 * (1.0 - absf(u) / 0.42))
					if absf(u) < 0.03 and tv < 0.93:
						a = 1.0
						c = Color(0.62, 0.52, 0.4)
				"leaf":    # a pointed oval leaf with a midrib
					var w := 0.42 * sin(PI * v) * (1.0 - 0.35 * v)
					a = 1.0 if absf(u) < w else 0.0
					c = Color(1, 1, 1).darkened(0.25 * (1.0 - absf(u) / maxf(w, 0.01)) * 0.4)
					if absf(u) < 0.025:
						c = Color(0.82, 0.88, 0.7)
				"petal":   # five rounded petals round a centre (white: tinted per flower)
					var p := Vector2(u, v - 0.5)
					var ang := atan2(p.y, p.x)
					var r := p.length()
					var edge := 0.28 + 0.16 * absf(cos(ang * 2.5))
					a = 1.0 if r < edge else 0.0
					if r < 0.1:
						c = Color(1.0, 0.78, 0.15)
					else:
						c = Color(1, 1, 1).darkened(0.18 * r)
			img.set_pixel(x, y, Color(c.r, c.g, c.b, a))
	img.generate_mipmaps()
	_cache["leaftex:" + kind] = ImageTexture.create_from_image(img)
	return _leaf_shaded(key, _cache["leaftex:" + kind], sway)


# A leaf card that moves in the wind (Ted, Dec 2: "The Grass block has a slight animation of the blades of grass
# waving in the wind. Can a similar animation be added to other greenery?"): its tip sways, its stalk stays put,
# each card on its own beat (from where it is). sway 0: still (leaves lying on the ground).
const LEAF_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float sway = 1.0;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float tip = 1.0 - UV.y;
	float s = sin(TIME * 1.6 + w.x * 0.7 + w.z * 0.5 + w.y * 1.3) * 0.6 + sin(TIME * 2.9 + w.x * 1.9 + w.z * 1.1) * 0.3;
	VERTEX.x += s * 0.07 * tip * sway;
	VERTEX.z += s * 0.05 * tip * sway;
}
void fragment() {
	vec4 t = texture(tex, UV);
	if (t.a < 0.5) { discard; }
	ALBEDO = t.rgb * pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.75;
	BACKLIGHT = vec3(0.05, 0.075, 0.013);
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
"""


static func _leaf_shaded(key: String, tex: Texture2D, sway: float) -> ShaderMaterial:
	if not _cache.has("leaf_shader"):
		var sh := Shader.new()
		sh.code = LEAF_SHADER
		_cache["leaf_shader"] = sh
	var m := ShaderMaterial.new()
	m.shader = _cache["leaf_shader"]
	m.set_shader_parameter("tex", tex)
	m.set_shader_parameter("sway", sway)
	_cache[key] = m
	return m


static func _card(len: float, wide := 0.7) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(len * wide, len)
	q.center_offset = Vector3(0, len * 0.5, 0)
	return q


# Many leaf (or flower) cards over lumpy clumps: spots = [[centre, radius], ...].
# Kinds: "leaf" one small leaf standing out from the clump, and "petal" a flower: for bushes and blossom.
# Trees use the next two (Ted, Nov 28: "the leaves just kinda float near the branches"): a tree's clumps are
# big, so single leaves were a thin fuzz hovering off dark balls.
#   "spray": a shoot of seven leaves, rooted INSIDE the clump and growing out and along its surface, facing
#     outward, so the shoots overlap like a real crown and nothing hangs in the air;
#   "sprig": a conifer sprig. Its spots carry a third thing, the way their bough runs ([centre, radius, along]),
#     and the sprigs lie along the bough, fanning out to the sides and drooping at the tip.
static func _foliage(root: Node3D, key: String, spots: Array, count: int, size: float, cols: Array, seed: int, kind := "leaf") -> void:
	var mm: MultiMesh
	if _cache.has("mm:" + key):
		mm = _cache["mm:" + key]
	else:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed
		mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = load("res://scripts/flora.gd").bush_blossom() if kind == "blossom" else _card(size, 1.0 if kind in ["spray", "maple"] else (0.62 if kind == "sprig" else 0.7))
		mm.instance_count = count
		for i in count:
			var s: Array = spots[i % spots.size()]
			var c: Vector3 = s[0]
			var r: float = s[1]
			var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.35, 1), rng.randf_range(-1, 1)).normalized()
			var at := c + dir * r * rng.randf_range(0.9, 1.06)
			# the card points outward (a little upward), turned any way round that
			var yax := (dir + Vector3.UP * 0.4).normalized()
			var ref := Vector3.UP if absf(yax.y) < 0.9 else Vector3.RIGHT
			var xax := yax.cross(ref).normalized().rotated(yax, rng.randf() * TAU)
			if kind == "spray" or kind == "maple":
				at = c + dir * r * rng.randf_range(0.7, 0.88)
				var tang := dir.cross(Vector3.UP)
				if tang.length() < 0.1:
					tang = Vector3.RIGHT
				tang = tang.normalized().rotated(dir, rng.randf() * TAU)
				yax = (dir * rng.randf_range(0.45, 0.85) + tang + Vector3.DOWN * rng.randf_range(0.0, 0.25)).normalized()
				xax = yax.cross(dir).normalized().rotated(yax, rng.randf_range(-0.6, 0.6))
			elif kind == "sprig":
				var along: Vector3 = s[2] if s.size() > 2 else Vector3(dir.x, 0.0, dir.z).normalized()
				var side := along.cross(Vector3.UP).normalized()
				var out := rng.randf_range(-1.0, 1.0)      # which side of the bough, and how far out
				at = c + along * r * rng.randf_range(-1.0, 0.8) + side * out * r * 0.55 + Vector3.UP * 0.02
				yax = (along + side * out * 0.9 + Vector3.DOWN * rng.randf_range(0.1, 0.4)).normalized()
				xax = yax.cross(Vector3.UP).normalized().rotated(yax, rng.randf_range(-0.5, 0.5))
			if kind == "blossom":   # (a little flower of real petals, looking out: flora.gd)
				yax = (dir + Vector3.UP * 0.25).normalized()
				xax = yax.cross(ref).normalized().rotated(yax, rng.randf() * TAU)
				at = c + dir * r * rng.randf_range(1.0, 1.1)
			var b := Basis(xax, yax, xax.cross(yax)).scaled(Vector3.ONE * rng.randf_range(0.75, 1.2) * (size if kind == "blossom" else 1.0))
			mm.set_instance_transform(i, Transform3D(b, at))
			var col: Color = cols[rng.randi() % cols.size()]
			mm.set_instance_color(i, col.darkened(rng.randf_range(0.0, 0.2)).lightened(0.12 * maxf(dir.y, 0.0)))
		_cache["mm:" + key] = mm
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _leaf_mat(kind) if kind != "blossom" and not key.begins_with("bush") else load("res://scripts/flora.gd").material()
	if key.begins_with("bush") and kind == "spray":   # (a bush's shoots are drawn in the shader, crisp at any size)
		mmi.multimesh.mesh = load("res://scripts/flora.gd").shoot(size)
	mmi.set_meta("crown", spots)   # (crown_collider: the leafy mass you can land on)
	root.add_child(mmi)


# Something solid where a tree's leaves are (Ted, Dec 6: "Can we make it so that we can land on top of the bushy
# part of the tree?"). Leaves are cards with nothing to stand on, and only the trunk was solid. This is one convex
# shape round the leaf clumps high up in the crown (holder space), its underside kept above head height so you
# still walk under a tree as before. Null for anything without leaves up there (bushes, hedges, flowers).
const CROWN_LOW := 2.2
static func crown_collider(node: Node, holder: Node3D) -> CollisionShape3D:
	var pts := PackedVector3Array()
	var dirs := [Vector3.UP, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK, Vector3.DOWN]
	for a in [-1.0, 1.0]:
		for b in [-1.0, 1.0]:
			dirs.append(Vector3(a, 0.6, b).normalized())
			dirs.append(Vector3(a, -0.5, b).normalized())
	for mmi in node.find_children("*", "MultiMeshInstance3D", true, false):
		if not mmi.has_meta("crown"):
			continue
		var xf: Transform3D = holder.global_transform.affine_inverse() * (mmi as Node3D).global_transform if (mmi as Node3D).is_inside_tree() and holder.is_inside_tree() else _rel(mmi, holder)
		for sp: Array in mmi.get_meta("crown"):
			var c: Vector3 = xf * (sp[0] as Vector3)
			# (a conifer's needles are many little sprigs: each counts for at least a quarter metre)
			var r: float = maxf(float(sp[1]) * xf.basis.get_scale().x * 0.85, 0.25)
			if c.y < CROWN_LOW + 0.4:
				continue
			for d: Vector3 in dirs:
				var q := c + d * r
				q.y = maxf(q.y, CROWN_LOW)
				pts.append(q)
	if pts.size() < 8:
		return null
	var shape := ConvexPolygonShape3D.new()
	shape.points = pts
	var cs := CollisionShape3D.new()
	cs.name = "Crown"
	cs.shape = shape
	return cs


static func _rel(n: Node, holder: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var cur: Node = n
	while cur != null and cur != holder:
		if cur is Node3D:
			xf = (cur as Node3D).transform * xf
		cur = cur.get_parent()
	return xf


# What the mass inside a crown or a bush is made of (Ted, Nov 29: "the tree bodies, under the leaves, are just
# bulbous blobs", then "the bushes, and anything else that needs it"). It was a smooth dark lump. Its surface
# is drawn as leaves now: two layers of pointed leaves, each its own shade and lie, a pale midrib down each.
# Every leaf tilts the light its own way, which is what stops it shading like a ball. Its colour is the
# clump's own, from the mesh. On the walk-in trees (trees.gd) the gaps between the leaves are cut right out,
# so you see through the crown. Anything Models dresses (grime, snow, a chosen Colour: an overlay drawn over
# the whole mesh, holes and all) is `solid`: its gaps are deep shade instead.
const CLUMP_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform float leaf = 1.0;     // how big its leaves are (1: a tree's, about 20 cm)
uniform bool solid = false;   // no holes: the gaps are deep shade instead (see clump_mat)
varying vec3 lp;
varying vec3 ln;

float h21(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void vertex() {
	lp = VERTEX;
	ln = NORMAL;
}

void fragment() {
	vec3 an = abs(ln);
	vec2 p = (an.y > an.x && an.y > an.z) ? lp.xz : (an.x > an.z ? lp.zy : lp.xy);
	float top = -1.0;      // the leaf on top here (by its own number), -1: a gap
	float shade = 1.0;
	float rib = 0.0;
	vec2 lie = vec2(0.0);
	for (int layer = 0; layer < 2; layer++) {
		vec2 q = p * (layer == 0 ? 5.6 : 7.9) / leaf + float(layer) * 17.3;
		vec2 id = floor(q);
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec2 g = id + vec2(float(x), float(y));
				float hh = h21(g + float(layer) * 5.0);
				vec2 c = g + vec2(h21(g + 3.1), h21(g + 7.7));
				float a = h21(g + 11.3) * 6.28318;
				vec2 d = q - c;
				vec2 r = vec2(d.x * cos(a) + d.y * sin(a), -d.x * sin(a) + d.y * cos(a));
				float along = r.x / 0.66;
				if (abs(along) < 1.0) {
					float w = 0.3 * (1.0 - along * along) * (1.0 - 0.25 * along);
					float rank = hh + (layer == 0 ? 1.0 : 0.0);
					if (abs(r.y) < w && rank > top) {
						top = rank;
						shade = (0.62 + 0.6 * hh) * (layer == 0 ? 1.0 : 0.62) * (0.85 + 0.15 * (1.0 - abs(r.y) / w));
						rib = 1.0 - smoothstep(0.012, 0.03, abs(r.y));
						lie = vec2(cos(a), sin(a)) * (h21(g + 19.0) - 0.5) + vec2(-sin(a), cos(a)) * sign(r.y) * 0.25;
					}
				}
			}
		}
	}
	if (top < 0.0) {
		if (!solid) {
			discard;
		}
		shade = 0.16 + 0.1 * h21(floor(p * 23.0 / leaf));
	}
	vec3 col = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)) * 1.5 * shade;   // (the mesh can carry a channel just under 0)
	col = mix(col, col * 1.5 + 0.01, rib * 0.5);
	if (!FRONT_FACING) {
		col *= 0.45;
	}
	ALBEDO = col;
	ROUGHNESS = 0.75;
	SPECULAR = 0.25;
	NORMAL = normalize(NORMAL + vec3(lie, 0.0) * 0.9);   // (no tangents on this mesh: tilted in view space)
}
"""




static func clump_mat(leaf := 1.0, solid := false) -> ShaderMaterial:
	var key := "clump_mat_%.2f_%d" % [leaf, int(solid)]
	if not _cache.has(key):
		if not _cache.has("clump_shader"):
			var sh := Shader.new()
			sh.code = CLUMP_SHADER
			_cache["clump_shader"] = sh
		var sm := ShaderMaterial.new()
		sm.shader = _cache["clump_shader"]
		sm.set_shader_parameter("leaf", leaf)
		sm.set_shader_parameter("solid", solid)
		_cache[key] = sm
	return _cache[key]


# Lumpy round clumps (the leafy mass under the cards). `sides` round and `rings` up and down: 14 x 8 for a bush
# you stand next to; crowns high overhead and whole groves use far fewer, since the leaf cards cover them (a
# grove's clumps alone were 57,000 triangles at full detail: Nov 27 audit).
static func _clumps(spots: Array, col: Color, seed: int, sides := 14, rings := 8) -> ArrayMesh:
	var st := _begin()
	for s in spots:
		var c: Vector3 = s[0]
		var r: float = s[1]
		var prof := []
		for k in rings + 1:
			var t := -PI * 0.5 + PI * k / float(rings)
			prof.append([cos(t) * r * 0.92, sin(t) * r * 0.85])
		var ph := float(seed) + c.x * 7.0 + c.z * 3.0
		_lathe(st, prof, sides, func(i: int, a: float) -> Color: return col.darkened(0.35 * (1.0 - float(i) / rings)).lightened(0.1 * sin(a * 3.0 + ph)),
				c, func(i: int, a: float) -> float: return 1.0 + 0.12 * sin(a * 4.0 + ph + float(i) * 8.0 / rings) * sin(PI * i / float(rings)))
	return _end(st, true)


# A garden bush, growing straight from the ground (not in a pot): a few leafy clumps over short woody stems,
# covered in leaves; the flowering one is dotted with pink and white blossom. (collision: cylinder r 0.7 / 0.6)
static func _bush(root: Node3D, flowering: bool) -> void:
	var key := "bush_f" if flowering else "bush"
	var k := 0.85 if flowering else 1.0
	var spots := [[Vector3(0, 0.48, 0) * k, 0.46 * k], [Vector3(0.3, 0.38, 0.12) * k, 0.33 * k], [Vector3(-0.26, 0.36, 0.2) * k, 0.32 * k],
			[Vector3(0.05, 0.36, -0.3) * k, 0.33 * k], [Vector3(-0.2, 0.62, -0.1) * k, 0.3 * k], [Vector3(0.18, 0.66, -0.05) * k, 0.28 * k]]
	var parts := _cached(key, func() -> Array:
		var stems := _begin()
		for i in 5:
			var a := TAU * i / 5.0 + 0.4
			_tube(stems, [Vector3(0, 0, 0), Vector3(cos(a) * 0.08, 0.15, sin(a) * 0.08) * k, Vector3(cos(a) * 0.2, 0.32, sin(a) * 0.2) * k], [0.03, 0.022, 0.012], Color(0.3, 0.2, 0.12), 5)
		return [_clumps(spots.map(func(sp): return [sp[0], sp[1] * 0.84]), Color(0.15, 0.31, 0.1) if not flowering else Color(0.14, 0.28, 0.11), 11 if flowering else 5), _end(stems, true)])
	_add(root, parts[0], clump_mat(0.42, true))
	_add(root, parts[1], _vmat("wood", 0.9))
	# (Sara's bush picture, Nov 28: a mound of dense pointed leaves, light and dark. Single leaves were a fuzz
	# floating off dark balls, as on the trees: these are shoots rooted inside the clumps.)
	_foliage(root, key, spots, 520 if not flowering else 420, 0.3 * k, [Color(0.17, 0.36, 0.1), Color(0.13, 0.29, 0.08), Color(0.22, 0.42, 0.12), Color(0.3, 0.5, 0.15), Color(0.4, 0.58, 0.2)], 21 if flowering else 17, "spray")
	if flowering:
		_foliage(root, key + "_bloom", spots, 120, 0.052, [Color(1.0, 0.62, 0.78), Color(1.0, 0.95, 0.96), Color(0.98, 0.45, 0.62)], 33, "blossom")


# ---------------------------------------------------------------- Dec 13: for the snowmen's E actions (prop_animator.gd)

# A thrown snowball (the snow demon's), its middle at the origin, ~14 cm across.
static func little_snowball() -> Mesh:
	return _cached("little_snowball", func() -> Array:
		var st := _begin()
		_snow_ball(st, Vector3(0, -0.07 * 0.82, 0), 0.07, 5)
		return [_end(st, true)])[0]


# A musical note floating over the snow angel's head, in the xy plane (its material faces it to the camera), about
# 17 cm tall, standing on its head at the origin: an eighth note with its flag, or (pair) two eighths beamed together.
# A little depth (8 mm) so it catches the light.
static func note_mesh(pair: bool) -> Mesh:
	return _cached("note_%s" % pair, func() -> Array:
		var st := _begin()
		var c := Color.WHITE
		var heads: Array = [Vector3(-0.045, 0.0, 0.0), Vector3(0.055, 0.025, 0.0)] if pair else [Vector3.ZERO]
		var tops := []
		for h: Vector3 in heads:
			# the head: a tilted oval disc
			var n := 16
			for k in n:
				var a0 := TAU * k / n
				var a1 := TAU * (k + 1) / n
				var e := func(a: float) -> Vector3:
					var p := Vector2(cos(a) * 0.034, sin(a) * 0.024).rotated(0.45)
					return h + Vector3(p.x, p.y, 0.0)
				var p0: Vector3 = e.call(a0)
				var p1: Vector3 = e.call(a1)
				_tri(st, h + Vector3(0, 0, 0.004), p0 + Vector3(0, 0, 0.004), p1 + Vector3(0, 0, 0.004), c, Vector3.BACK)
				_tri(st, h - Vector3(0, 0, 0.004), p1 - Vector3(0, 0, 0.004), p0 - Vector3(0, 0, 0.004), c, Vector3.FORWARD)
				_quad(st, p0 - Vector3(0, 0, 0.004), p1 - Vector3(0, 0, 0.004), p1 + Vector3(0, 0, 0.004), p0 + Vector3(0, 0, 0.004), c, p0 + p1 - h * 2.0)
			# the stem, up from the head's right side
			var s0 := h + Vector3(0.03, 0.008, 0.0)
			var s1 := s0 + Vector3(0.0, 0.15, 0.0)
			_box(st, (s0 + s1) * 0.5, Vector3(0.008, 0.15, 0.008), c)
			tops.append(s1)
		if pair:   # the beam across the two stems' tops
			var a: Vector3 = tops[0]
			var b: Vector3 = tops[1]
			_box(st, (a + b) * 0.5 + Vector3(0, -0.012, 0), Vector3((b - a).length() + 0.008, 0.026, 0.008), c, Basis(Vector3.BACK, atan2(b.y - a.y, b.x - a.x)))
		else:      # the flag, curling down off the stem's top
			var t: Vector3 = tops[0]
			var pts := [t, t + Vector3(0.022, -0.022, 0), t + Vector3(0.036, -0.05, 0), t + Vector3(0.03, -0.08, 0)]
			for k in pts.size() - 1:
				var p0: Vector3 = pts[k]
				var p1: Vector3 = pts[k + 1]
				var w := Vector3(-0.012, 0, 0) * (1.0 - 0.25 * k)
				_quad(st, p0 + Vector3(0, 0, 0.004), p1 + Vector3(0, 0, 0.004), p1 + w + Vector3(0, 0, 0.004), p0 + w + Vector3(0, 0, 0.004), c, Vector3.BACK)
				_quad(st, p0 - Vector3(0, 0, 0.004), p1 - Vector3(0, 0, 0.004), p1 + w - Vector3(0, 0, 0.004), p0 + w - Vector3(0, 0, 0.004), c, Vector3.FORWARD)
		return [_end(st, false)])[0]
