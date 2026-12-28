# Vehicles in a chunky, soft, toy-like style (Sara, Nov 27, with a sheet of example vehicles: "adjust the ones that
# already exist to something with a similar style and add any vehicles that were not already part of halos and
# horns"). Rebuilt Nov 29 (Ted: long bonnets and boots, squashed cabs, floating light bars, stick-on lettering):
# see "the second kit" below for how the bodies are made now. `soft_box`, `wheel` and `lamp` up here are the first
# kit; other files still use them (the wheelie bin, furniture, the kitchen), so they stay exactly as they were.
#   Existing (same ids, same footprints): sedan, hatchback, station wagon, taxi, police car.
#   New (catalog extras): pickup truck, motorcycle, bus, ambulance, fire truck.
# Fronts face +z, like the KayKit cars. refined_models.gd sends these ids here.
extends RefCounted

const CP = preload("res://scripts/classic_props.gd")
const RM = preload("res://scripts/refined_models.gd")

const BUILDERS := {
	"city/car_sedan": "_car", "city/car_hatchback": "_car", "city/car_stationwagon": "_car", "city/car_taxi": "_car",
	"city/car_police": "_car", "city/car_pickup": "_pickup", "city/car_motorcycle": "_motorcycle", "city/car_bus": "_bus",
	"city/car_ambulance": "_ambulance", "city/car_firetruck": "_firetruck",
	"city/car_bus_angel": "_bus", "city/car_bus_demon": "_bus",   # (Dec 7: the schools' own buses, school_buses.gd)
	"city/car_wreck_old": "_wreck", "city/car_wreck_front": "_wreck", "city/car_wreck_side": "_wreck", "city/car_wreck_burnt": "_wreck",
}

# id: [body length (bumpers add 0.14), bonnet, boot (under 0.3: square-backed), own colour, height,
#      how far the rear window leans, axles from the ends]
# Proportions (Nov 29): the bonnet about a quarter of the length, the cabin over half, the boot under a fifth; a
# body 1 : 2.2 tall to long; wheels a little over a third of the height, tucked under their arches.
const CARS := {
	"city/car_sedan": [4.08, 0.97, 0.76, Color(0.78, 0.22, 0.2), 1.85, 0.32, 0.78],
	"city/car_hatchback": [3.5, 0.8, 0.1, Color(0.2, 0.42, 0.85), 1.85, 0.34, 0.7],
	"city/car_stationwagon": [4.72, 1.02, 0.06, Color(0.28, 0.6, 0.3), 1.74, 0.3, 0.84],   # (Dec 1: long and low: see _car_meshes)
	"city/car_taxi": [4.08, 0.97, 0.76, Color(0.98, 0.78, 0.18), 1.85, 0.32, 0.78],
	"city/car_police": [4.08, 0.97, 0.76, Color(0.12, 0.25, 0.6), 1.85, 0.32, 0.78],
	# (the wrecks: vehicle_wrecks.gd knocks these about)
	"city/car_wreck_old": [4.08, 0.97, 0.76, Color(0.46, 0.53, 0.42), 1.85, 0.32, 0.78],
	"city/car_wreck_front": [4.08, 0.97, 0.76, Color(0.2, 0.36, 0.6), 1.85, 0.32, 0.78],
	"city/car_wreck_side": [4.08, 0.97, 0.76, Color(0.68, 0.15, 0.13), 1.85, 0.32, 0.78],
	"city/car_wreck_burnt": [4.08, 0.97, 0.76, Color(0.2, 0.18, 0.17), 1.85, 0.32, 0.78],
}

# Paints (Sara, Nov 28: "a preset list of different colors that appropriately color all parts"): Creative's
# Style repaints the bodywork only. Glass, tyres, chrome, bumpers, lamps and lettering stay as they are. 0 is
# the vehicle as it comes.
const PAINTS := [["Red", Color(0.78, 0.16, 0.14)], ["Blue", Color(0.16, 0.38, 0.82)], ["Green", Color(0.2, 0.55, 0.26)],
		["Yellow", Color(0.96, 0.78, 0.16)], ["Orange", Color(0.95, 0.5, 0.12)], ["Purple", Color(0.5, 0.26, 0.7)],
		["Pink", Color(0.95, 0.5, 0.68)], ["Teal", Color(0.1, 0.6, 0.62)], ["White", Color(0.94, 0.94, 0.93)],
		["Silver", Color(0.68, 0.7, 0.73)], ["Black", Color(0.1, 0.1, 0.11)], ["Brown", Color(0.42, 0.27, 0.16)]]


static func paint_names() -> Array:
	var out := ["As it comes"]
	for pt in PAINTS:
		out.append(pt[0])
	return out


# The vehicle's own colour, or the paint Creative's Style picked.
static func _paint(own: Color) -> Color:
	return own if RM.style <= 0 else PAINTS[(RM.style - 1) % PAINTS.size()][1]


# The inks of the lettered vehicles' names, crosses and stripes: its own first, then those for the paints that one can't
# be read on (the school buses' are school_buses.gd's `inks`).
const INKS := {
	"city/car_police": [Color(0.95, 0.95, 0.94), Color(0.1, 0.2, 0.55)],   # (the hood's; the doors are white: _car_meshes)
	"city/car_ambulance": [Color(0.85, 0.1, 0.1), Color(0.95, 0.95, 0.94), Color(0.55, 0.06, 0.05)],
	"city/car_firetruck": [Color(0.96, 0.8, 0.28), Color(0.95, 0.95, 0.94), Color(0.55, 0.06, 0.05)],
}
const READS := 3.0   # the least contrast() that lettering reads at


# The ink for lettering and stripes: the first of `inks` that reads on the paint under it, the last one if none does. A
# vehicle as it comes keeps its own, the first.
static func ink_on(paint: Color, inks: Array) -> Color:
	if RM.style > 0:
		for ink: Color in inks:
			if contrast(ink, paint) >= READS:
				return ink
		return inks[-1]
	return inks[0]


# How far apart in brightness two colors are, whatever their hues (so it holds for a color-blind player too): 1 the same,
# 21 black on white.
static func contrast(a: Color, b: Color) -> float:
	var la := a.srgb_to_linear().get_luminance() + 0.05
	var lb := b.srgb_to_linear().get_luminance() + 0.05
	return maxf(la, lb) / minf(la, lb)


static func _key(id: String) -> String:
	return "v_%s_%d%s" % [id, RM.style, "|blank" if custom_plate != "" else ""]


const GREY := Color(0.55, 0.56, 0.58)
const DARK := Color(0.12, 0.12, 0.13)
const CHROME := Color(0.82, 0.83, 0.85)


# ---------------------------------------------------------------- the soft box and friends

# A box with every edge and corner rounded (radius r), as a moulded shape: each face is a grid, its points pulled
# in to an inner box and pushed back out round the corners.
# `rake`: how far the top of its front (x) and of its back (y) lean in, in metres: a cabin with a sloping
# windscreen and rear window (Sara, Nov 28: "I don't like how the front windshields of the cars are completely
# vertical and not sloped"). The bottom stays where it is.
# `droop`: how far its top sinks toward the front end (x) and the back end (y), in metres, more and more the
# further along: a bonnet that slopes down to the nose and a boot that falls away, as on Sara's sheet of example
# vehicles (the bodies were flat-topped slabs).
static func soft_box(st: SurfaceTool, c: Vector3, s: Vector3, r: float, col: Color, bas := Basis(), n := 5, rake := Vector2.ZERO,
		droop := Vector2.ZERO) -> void:
	var h := s * 0.5
	r = minf(r, minf(h.x, minf(h.y, h.z)) - 0.001)
	var inner := h - Vector3.ONE * r
	var faces := [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.FORWARD], [Vector3.UP, Vector3.BACK, Vector3.RIGHT],
			[Vector3.DOWN, Vector3.FORWARD, Vector3.RIGHT], [Vector3.BACK, Vector3.UP, Vector3.LEFT], [Vector3.FORWARD, Vector3.UP, Vector3.RIGHT]]
	for f in faces:
		var nrm: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		var pts := []
		for i in n + 1:
			var row := []
			for j in n + 1:
				var p := (nrm + u * (2.0 * i / n - 1.0) + v * (2.0 * j / n - 1.0)) * h
				var q := p.clamp(-inner, inner)
				var d := p - q
				var at := q + (d.normalized() * r if d.length() > 0.0001 else Vector3.ZERO)
				if rake != Vector2.ZERO:
					var up := clampf((at.y + h.y) / (2.0 * h.y), 0.0, 1.0)
					at.z -= (rake.x if at.z > 0.0 else -rake.y) * up * absf(at.z) / h.z
				if droop != Vector2.ZERO and at.y > 0.0:
					var along := absf(at.z) / h.z
					at.y -= (droop.x if at.z > 0.0 else droop.y) * along * along * at.y / h.y
				row.append(at)
			pts.append(row)
		for i in n:
			for j in n:
				var a: Vector3 = pts[i][j]
				var b: Vector3 = pts[i + 1][j]
				var cc: Vector3 = pts[i + 1][j + 1]
				var d2: Vector3 = pts[i][j + 1]
				var out := bas * ((a + cc) * 0.5).normalized()
				CP._quad(st, c + bas * a, c + bas * b, c + bas * cc, c + bas * d2, col, out)


# A wheel (radius r, width w) at c, its outside facing along +x (side = +1) or -x: a chunky tyre and a grey hubcap.
static func wheel(st: SurfaceTool, c: Vector3, r: float, w: float, side: float, hub := GREY) -> void:
	var ax := Vector3(side, 0, 0)
	var n := 20
	var prof := [[r * 0.55, -w * 0.5], [r * 0.92, -w * 0.5], [r, -w * 0.35], [r, w * 0.35], [r * 0.92, w * 0.5], [r * 0.62, w * 0.5]]
	for k in n:
		var a0 := TAU * k / n
		var a1 := TAU * (k + 1) / n
		for m in prof.size() - 1:
			var r0: float = prof[m][0]
			var x0: float = prof[m][1]
			var r1: float = prof[m + 1][0]
			var x1: float = prof[m + 1][1]
			var q := [c + ax * x0 + Vector3(0, sin(a0), cos(a0)) * r0, c + ax * x1 + Vector3(0, sin(a0), cos(a0)) * r1,
					c + ax * x1 + Vector3(0, sin(a1), cos(a1)) * r1, c + ax * x0 + Vector3(0, sin(a1), cos(a1)) * r0]
			var am := (a0 + a1) * 0.5
			var out := Vector3(0, sin(am), cos(am)) * (r0 + r1) * 0.5 + ax * (x0 + x1) * 2.0
			var tread := DARK.lightened(0.05 * float(k % 2)) if m == 2 else DARK
			CP._quad(st, q[0], q[1], q[2], q[3], tread, out)
	# the hubcap: a shallow grey dome on the outside, a darker centre
	for k in n:
		var a0 := TAU * k / n
		var a1 := TAU * (k + 1) / n
		var rim0 := c + ax * w * 0.5 + Vector3(0, sin(a0), cos(a0)) * r * 0.62
		var rim1 := c + ax * w * 0.5 + Vector3(0, sin(a1), cos(a1)) * r * 0.62
		var mid0 := c + ax * (w * 0.5 + 0.04) + Vector3(0, sin(a0), cos(a0)) * r * 0.35
		var mid1 := c + ax * (w * 0.5 + 0.04) + Vector3(0, sin(a1), cos(a1)) * r * 0.35
		CP._quad(st, rim0, rim1, mid1, mid0, hub.lightened(0.1), ax + Vector3(0, sin(a0), cos(a0)) * 0.6)
		CP._tri(st, c + ax * (w * 0.5 + 0.06), mid0, mid1, hub.darkened(0.25), ax)


# A round lamp (radius r) on a face pointing along `n`, with a chrome ring; the lens goes in `lens`.
static func lamp(st: SurfaceTool, lens: SurfaceTool, c: Vector3, n: Vector3, r: float) -> void:
	var x := n.cross(Vector3.UP).normalized()
	if x.length() < 0.1:
		x = Vector3.RIGHT
	var y := x.cross(n).normalized()
	var k := 16
	for i in k:
		var a0 := TAU * i / k
		var a1 := TAU * (i + 1) / k
		var d0 := x * cos(a0) + y * sin(a0)
		var d1 := x * cos(a1) + y * sin(a1)
		CP._quad(st, c + d0 * r * 1.25, c + d1 * r * 1.25, c + d1 * r + n * 0.03, c + d0 * r + n * 0.03, CHROME, n + d0 * 0.5)
		CP._tri(lens, c + n * 0.05, c + d0 * r + n * 0.03, c + d1 * r + n * 0.03, Color.WHITE, n)


# Tinted blue-grey glass like the examples'. Its colour is in the mesh (GLASS), so darker shapes can be laid on
# it: the seat backs and steering wheel seen through the windows.
static func _toy_glass() -> StandardMaterial3D:
	if not RM._cache.has("toy_glass2"):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.metallic = 0.3
		m.roughness = 0.08
		m.clearcoat_enabled = true
		m.rim_enabled = true
		m.rim = 0.3
		RM._cache["toy_glass2"] = m
	return RM._cache["toy_glass2"]


# ================================================================ the second kit (Nov 29)
# Ted, Nov 29: "the vehicles are all turning out odd, with extended hoods and trunks, and compacted cabs". The
# example sheet is drawn three-quarter on, which foreshortens length: read straight off it, everything came out
# long and low. The toys there are TALL: a roomy cabin over most of the body, about 1 : 2.2 tall to long.
# Bodies are now "slabs": a side outline (wheel arches cut into it, bonnet and boot drawn in) pushed across the
# width with a rounded shoulder, a second slab leaning in for the cabin. Everything below writes its own
# normals, so a shape is smooth where it should be and crisp where it should be, in any bucket. Markings and
# lettering are flat pieces of the bodywork's own material laid a millimetre or two off the panel ("marks"):
# painted on, not stuck on.

const UNDER := Color(0.1, 0.1, 0.11)
const WELL := Color(0.07, 0.07, 0.08)
const AMBER := Color(1.0, 0.58, 0.1)
const BRASS := Color(0.84, 0.62, 0.22)
const ALU := Color(0.76, 0.78, 0.8)
const GLASS := Color(0.34, 0.46, 0.56)
const X := Vector3(1, 0, 0)
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
# (ember, gilt, halo: the school buses' glowing flames, gold and halo; mirror: the buses' mirror glass; flame: the
# demon bus's exhaust flames, moved in their shader; empty on everything else)
const BUCKETS := ["body", "glass", "trim", "tyres", "heads", "tails", "marks", "matte", "red", "blue", "ember", "gilt", "halo", "mirror", "flame"]


static func _buckets() -> Dictionary:
	var b := {}
	for k in BUCKETS:
		b[k] = CP._begin()
	return b


static func _done(st: SurfaceTool) -> ArrayMesh:
	var arr := st.commit_to_arrays()
	if arr.is_empty() or arr[Mesh.ARRAY_VERTEX] == null or (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
		return ArrayMesh.new()
	st.index()
	return st.commit()


static func _finish(b: Dictionary) -> Array:
	var out := []
	for k in BUCKETS:
		out.append(_done(b[k]))
	return out


# The parts in place: bodywork, glass, bright trim, tyres, lamp lenses, the paint's markings, matt black bits and
# the two halves of a light bar. Only the bodywork and the tyres are solid.
static func _place(root: Node3D, parts: Array, second := Color(0.12, 0.3, 1.0)) -> void:
	var mats := [RM._paint(Color.WHITE, 0.28, 0.2), _toy_glass(), RM._paint(Color.WHITE, 0.4, 0.55), RM._paint(Color.WHITE, 0.7, 0.05),
			RM._glow(Color(1.0, 0.97, 0.85), 0.5), RM._glow(Color(0.9, 0.12, 0.08), 0.5), RM._paint(Color.WHITE, 0.28, 0.2),
			RM._paint(Color.WHITE, 0.7, 0.05), RM._flasher(Color(1.0, 0.08, 0.06), 0.0), RM._flasher(second, 1.0)]
	if parts.size() > 10:
		var SB = load("res://scripts/school_buses.gd")
		mats.append_array([SB.ember_mat(), RM._paint(Color.WHITE, 0.3, 0.6), SB.halo_mat(), RM._paint(Color.WHITE, 0.04, 1.0), SB.flame_mat()])
	var names := ["Body", "Glass", "Trim", "Tyres", "Headlamps", "Taillamps", "Marks", "Matte", "FlashA", "FlashB", "Ember", "Gilt", "Halo", "Mirror", "Flame"]
	for i in parts.size():
		var mesh: ArrayMesh = parts[i]
		if i > 1 and mesh.get_surface_count() == 0:
			continue
		var mi := RM._put(root, mesh, mats[i], i == 0 or i == 3)
		mi.name = names[i]
		if names[i] == "Flame":   # (the shared flame's cards: no grime square over them, no shadow: flame_fx.gd)
			load("res://scripts/flame_fx.gd").dress(mi)
		if i == 4 or i == 5:   # (Models.car_lights finds every lamp from these)
			mi.set_meta("lamps", true)


static func _vx(st: SurfaceTool, p: Vector3, n: Vector3, col: Color) -> void:
	st.set_normal(n)
	st.set_color(col)
	st.add_vertex(p)


# A triangle with its own normals, wound to face the way they point.
static func _t(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, col: Color) -> void:
	if (b - a).cross(c - a).dot(na + nb + nc) > 0.0:
		_vx(st, a, na, col)
		_vx(st, c, nc, col)
		_vx(st, b, nb, col)
	else:
		_vx(st, a, na, col)
		_vx(st, b, nb, col)
		_vx(st, c, nc, col)


static func _q(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, na: Vector3, nb: Vector3, nc: Vector3, nd: Vector3, col: Color) -> void:
	_t(st, a, b, c, na, nb, nc, col)
	_t(st, a, c, d, na, nc, nd, col)


static func _fq(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color) -> void:
	_t(st, a, b, c, n, n, n, col)
	_t(st, a, c, d, n, n, n, col)


# A plain box, flat faces.
static func _bx(st: SurfaceTool, c: Vector3, s: Vector3, col: Color, bas := Basis()) -> void:
	var h := s * 0.5
	var ax := [bas.x.normalized(), bas.y.normalized(), bas.z.normalized()]
	for i in 3:
		for sg: float in [-1.0, 1.0]:
			var n: Vector3 = ax[i] * sg
			var a1: Vector3 = ax[(i + 1) % 3] * h[(i + 1) % 3]
			var a2: Vector3 = ax[(i + 2) % 3] * h[(i + 2) % 3]
			var fc: Vector3 = c + n * h[i]
			_fq(st, fc - a1 - a2, fc + a1 - a2, fc + a1 + a2, fc - a1 + a2, n, col)


const _SB_FACES := [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.FORWARD], [Vector3.UP, Vector3.BACK, Vector3.RIGHT],
		[Vector3.DOWN, Vector3.FORWARD, Vector3.RIGHT], [Vector3.BACK, Vector3.UP, Vector3.LEFT], [Vector3.FORWARD, Vector3.UP, Vector3.RIGHT]]


# A soft box with true round edges (radius r, `seg` steps to each 45 degrees) and flat faces between them.
static func _sb(st: SurfaceTool, c: Vector3, s: Vector3, r: float, col: Color, bas := Basis(), seg := 2) -> void:
	var h := s * 0.5
	r = clampf(r, 0.0005, minf(h.x, minf(h.y, h.z)) - 0.0002)
	var inner := h - Vector3.ONE * r
	var ts: Array = [0.0, 1.0] if seg <= 1 else ([0.0, 0.4142, 1.0] if seg == 2 else [0.0, 0.2679, 0.5774, 1.0])
	for f in _SB_FACES:
		var nrm: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		var cu := _sb_coords(inner.dot(u.abs()), r, ts)
		var cv := _sb_coords(inner.dot(v.abs()), r, ts)
		var hn := h.dot(nrm.abs())
		var pts := []
		var nrms := []
		for i in cu.size():
			var row := []
			var nrow := []
			for j in cv.size():
				var p: Vector3 = nrm * hn + u * cu[i] + v * cv[j]
				var q := p.clamp(-inner, inner)
				var d := (p - q).normalized()
				row.append(c + bas * (q + d * r))
				nrow.append(bas * d)
			pts.append(row)
			nrms.append(nrow)
		for i in cu.size() - 1:
			if absf(cu[i + 1] - cu[i]) < 0.00002:
				continue
			for j in cv.size() - 1:
				if absf(cv[j + 1] - cv[j]) < 0.00002:
					continue
				_q(st, pts[i][j], pts[i + 1][j], pts[i + 1][j + 1], pts[i][j + 1], nrms[i][j], nrms[i + 1][j], nrms[i + 1][j + 1], nrms[i][j + 1], col)


static func _sb_coords(e: float, r: float, ts: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for k in range(ts.size() - 1, -1, -1):
		out.append(-(e + r * float(ts[k])))
	for k in ts.size():
		out.append(e + r * float(ts[k]))
	return out


# Turned round an axis: rings of radius p.x at p.y along `ax` from c. Trace the outline with the outside on the
# right (going up the axis the surface faces outward; coming back in toward the axis it faces up it). `col` is
# one colour, one per segment, or a Callable(segment, step). `smooth` rounds across the outline too.
static func _spin(st: SurfaceTool, c: Vector3, ax: Vector3, prof: Array, n: int, col: Variant, smooth := false) -> void:
	ax = ax.normalized()
	var u := ax.cross(Vector3.UP)
	if u.length() < 0.01:
		u = ax.cross(Vector3.RIGHT)
	u = u.normalized()
	var v := ax.cross(u).normalized()
	var m := prof.size()
	var sn: Array[Vector2] = []
	for i in m - 1:
		var d: Vector2 = (prof[i + 1] as Vector2) - (prof[i] as Vector2)
		sn.append(Vector2(d.y, -d.x).normalized())
	for i in m - 1:
		var p0: Vector2 = prof[i]
		var p1: Vector2 = prof[i + 1]
		var n0 := sn[i]
		var n1 := sn[i]
		if smooth:
			if i > 0:
				n0 = (sn[i - 1] + sn[i]).normalized()
			if i < m - 2:
				n1 = (sn[i] + sn[i + 1]).normalized()
		for k in n:
			var a0 := TAU * k / n
			var a1 := TAU * (k + 1) / n
			var d0 := u * cos(a0) + v * sin(a0)
			var d1 := u * cos(a1) + v * sin(a1)
			var cc: Color
			if col is Callable:
				cc = (col as Callable).call(i, k)
			elif col is Array:
				cc = (col as Array)[i]
			else:
				cc = col
			var pa := c + ax * p0.y + d0 * p0.x
			var pb := c + ax * p1.y + d0 * p1.x
			var pc := c + ax * p1.y + d1 * p1.x
			var pd := c + ax * p0.y + d1 * p0.x
			var na := (ax * n0.y + d0 * n0.x).normalized()
			var nb := (ax * n1.y + d0 * n1.x).normalized()
			var nc := (ax * n1.y + d1 * n1.x).normalized()
			var nd := (ax * n0.y + d1 * n0.x).normalized()
			if p0.x < 0.00001:
				_t(st, pa, pb, pc, na, nb, nc, cc)
			elif p1.x < 0.00001:
				_t(st, pa, pb, pd, na, nb, nd, cc)
			else:
				_q(st, pa, pb, pc, pd, na, nb, nc, nd, cc)


# A tube along pts (one radius, or one per point), round and smooth, its ends closed.
static func _tb(st: SurfaceTool, pts: Array, rad: Variant, col: Color, sides := 8, caps := true) -> void:
	var n := pts.size()
	var rings := []
	var dirs := []
	var side := Vector3.RIGHT
	for i in n:
		var t: Vector3
		if i == 0:
			t = ((pts[1] as Vector3) - (pts[0] as Vector3)).normalized()
		elif i == n - 1:
			t = ((pts[i] as Vector3) - (pts[i - 1] as Vector3)).normalized()
		else:
			t = ((pts[i + 1] as Vector3) - (pts[i - 1] as Vector3)).normalized()
		side = side - t * side.dot(t)
		if side.length() < 0.01:
			side = t.cross(Vector3.FORWARD)
			if side.length() < 0.01:
				side = t.cross(Vector3.UP)
		side = side.normalized()
		var up := t.cross(side)
		var r: float = float((rad as Array)[i]) if rad is Array else float(rad)
		var ring := []
		var dring := []
		for j in sides:
			var a := TAU * j / sides
			var d := side * cos(a) + up * sin(a)
			ring.append((pts[i] as Vector3) + d * r)
			dring.append(d)
		rings.append(ring)
		dirs.append(dring)
	for i in n - 1:
		for j in sides:
			var j1 := (j + 1) % sides
			_q(st, rings[i][j], rings[i + 1][j], rings[i + 1][j1], rings[i][j1], dirs[i][j], dirs[i + 1][j], dirs[i + 1][j1], dirs[i][j1], col)
	if caps:
		for e in [0, n - 1]:
			var out: Vector3 = ((pts[0] as Vector3) - (pts[1] as Vector3)).normalized() if e == 0 else ((pts[n - 1] as Vector3) - (pts[n - 2] as Vector3)).normalized()
			for j in sides:
				_t(st, pts[e], rings[e][j], rings[e][(j + 1) % sides], out, out, out, col)


# ---- outlines

# A closed outline with its corners rounded: [[point, radius], ...] (radius 0 leaves a corner as it is).
static func _round(corners: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := corners.size()
	for i in n:
		var p: Vector2 = corners[i][0]
		var r: float = corners[i][1]
		var a: Vector2 = corners[(i - 1 + n) % n][0]
		var b: Vector2 = corners[(i + 1) % n][0]
		var u := a - p
		var v := b - p
		var lu := u.length()
		var lv := v.length()
		if r <= 0.0 or lu < 0.0001 or lv < 0.0001:
			_push(out, p)
			continue
		u /= lu
		v /= lv
		var ang := acos(clampf(u.dot(v), -1.0, 1.0))
		if ang > PI - 0.03 or ang < 0.05:
			_push(out, p)
			continue
		var t := minf(r / tan(ang * 0.5), minf(lu, lv) * 0.48)
		var rr := t * tan(ang * 0.5)
		var cen := p + (u + v).normalized() * (rr / sin(ang * 0.5))
		var a0 := (p + u * t - cen).angle()
		var sweep := wrapf((p + v * t - cen).angle() - a0, -PI, PI)
		var steps := maxi(2, int(ceil(absf(sweep) / deg_to_rad(15.0))))
		for k in steps + 1:
			_push(out, cen + Vector2.from_angle(a0 + sweep * k / steps) * rr)
	if out.size() > 1 and out[0].distance_to(out[out.size() - 1]) < 0.0002:
		out.remove_at(out.size() - 1)
	return out


static func _push(out: PackedVector2Array, p: Vector2) -> void:
	if out.is_empty() or out[out.size() - 1].distance_to(p) > 0.0002:
		out.append(p)


static func _rrect(c: Vector2, size: Vector2, r: float) -> PackedVector2Array:
	var h := size * 0.5
	return _round([[c + Vector2(-h.x, -h.y), r], [c + Vector2(h.x, -h.y), r], [c + Vector2(h.x, h.y), r], [c + Vector2(-h.x, h.y), r]])


static func _ring(c: Vector2, rx: float, ry: float, n := 16) -> Array:
	var out := []
	for k in n:
		out.append(c + Vector2(cos(TAU * k / n) * rx, sin(TAU * k / n) * ry))
	return out


# A plus sign, `s` across.
static func _plus(c: Vector2, s: float) -> PackedVector2Array:
	var a := s * 0.5
	var t := s * 0.16
	return PackedVector2Array([c + Vector2(-t, -a), c + Vector2(t, -a), c + Vector2(t, -t), c + Vector2(a, -t), c + Vector2(a, t), c + Vector2(t, t),
			c + Vector2(t, a), c + Vector2(-t, a), c + Vector2(-t, t), c + Vector2(-a, t), c + Vector2(-a, -t), c + Vector2(-t, -t)])


# The arch over a wheel, as outline points from its back end to its front end (the sill line cuts it off).
static func _arch_pts(az: float, ay: float, R: float, sill: float) -> Array:
	var out := []
	var phi := asin(clampf((sill - ay) / R, -1.0, 1.0))
	var steps := int(ceil((PI - 2.0 * phi) / deg_to_rad(11.0)))
	for k in steps + 1:
		var a := lerpf(PI - phi, phi, float(k) / steps)
		out.append([Vector2(az + cos(a) * R, ay + sin(a) * R), 0.0])
	return out


# The outline with a point added wherever it crosses z (so a colour or an opening can start exactly there).
static func _cut_z(prof: PackedVector2Array, z: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := prof.size()
	for i in n:
		var a := prof[i]
		var b := prof[(i + 1) % n]
		out.append(a)
		if (a.x - z) * (b.x - z) < -0.0000001:
			out.append(a.lerp(b, (z - a.x) / (b.x - a.x)))
	return out


# ---- the slab
# A side outline (points are (z, y), closed) pushed across the width: flat sides `hw` from the middle, the edge
# between side and outline rounded to radius r, the outline itself the bonnet, roof, tail and underside.
#   lean, yref   the sides lean in by `lean` metres per metre above yref (a cabin's tumblehome)
#   rf(p)        the edge radius at an outline point (arches and sills are tighter than shoulders)
#   cf(mid, n)   the colour of an outline segment (wheel wells, the underside, a two-tone)
#   open         [z0, z1, floor y, rim]: the top between z0 and z1 is an open tub (a pickup's bed)
#   holes_r/_l   [Rect2 (z, y), ...] bays let into the right (+x) / left side, hole_depth deep, hole_col inside
# Returns what laying markings on its sides needs: {"q": the flat part of the side, "hw", "lean", "yref"}.
static func _slab(st: SurfaceTool, prof: PackedVector2Array, hw: float, r: float, col: Color, opt := {}) -> Dictionary:
	var lean: float = opt.get("lean", 0.0)
	var yref: float = opt.get("yref", 0.0)
	var bev: int = opt.get("bevel", 4)
	var rf: Callable = opt.get("rf", Callable())
	var cf: Callable = opt.get("cf", Callable())
	var n := prof.size()
	var area := 0.0
	for i in n:
		area += prof[i].cross(prof[(i + 1) % n])
	var sgn := 1.0 if area > 0.0 else -1.0
	var en: Array[Vector2] = []
	for i in n:
		var d := (prof[(i + 1) % n] - prof[i]).normalized()
		en.append(Vector2(d.y, -d.x) * sgn)
	var vn: Array[Vector2] = []
	var crease: Array[bool] = []
	var dd: Array[Vector2] = []
	var qq := PackedVector2Array()
	var rr := PackedFloat32Array()
	for i in n:
		var e0 := en[(i - 1 + n) % n]
		var e1 := en[i]
		var m := e0 + e1
		m = m.normalized() if m.length() > 0.01 else e1
		var ri: float = rf.call(prof[i]) if rf.is_valid() else r
		var k := ri / maxf(m.dot(e1), 0.4)
		vn.append(m)
		crease.append(e0.dot(e1) < 0.76)
		dd.append(m * k)
		qq.append(prof[i] - m * k)
		rr.append(ri)
	var open: Array = opt.get("open", [])
	var ends := {}
	for i in n:
		var j := (i + 1) % n
		var c: Color = cf.call((prof[i] + prof[j]) * 0.5, en[i]) if cf.is_valid() else col
		var ni := en[i] if crease[i] else vn[i]
		var nj := en[i] if crease[j] else vn[j]
		if rr[i] > 0.0001 or rr[j] > 0.0001:
			for s: float in [-1.0, 1.0]:
				for k in bev:
					var a0 := PI * 0.5 * k / bev
					var a1 := PI * 0.5 * (k + 1) / bev
					_q(st, _sp(qq[i], dd[i], rr[i], a0, s, hw, lean, yref), _sp(qq[j], dd[j], rr[j], a0, s, hw, lean, yref),
							_sp(qq[j], dd[j], rr[j], a1, s, hw, lean, yref), _sp(qq[i], dd[i], rr[i], a1, s, hw, lean, yref),
							_sn(ni, a0, s, lean), _sn(nj, a0, s, lean), _sn(nj, a1, s, lean), _sn(ni, a1, s, lean), c)
		var p_i := prof[i]
		var p_j := prof[j]
		var xi := hw - lean * (p_i.y - yref) - rr[i]
		var xj := hw - lean * (p_j.y - yref) - rr[j]
		var n3i := Vector3(0, ni.y, ni.x)
		var n3j := Vector3(0, nj.y, nj.x)
		if open.size() == 4 and en[i].y > 0.7 and minf(p_i.x, p_j.x) > float(open[0]) - 0.0005 and maxf(p_i.x, p_j.x) < float(open[1]) + 0.0005:
			var fy: float = open[2]
			var ini := xi - float(open[3])
			var inj := xj - float(open[3])
			for s: float in [-1.0, 1.0]:
				_q(st, Vector3(s * xi, p_i.y, p_i.x), Vector3(s * ini, p_i.y, p_i.x), Vector3(s * inj, p_j.y, p_j.x), Vector3(s * xj, p_j.y, p_j.x), n3i, n3i, n3j, n3j, c)
				_fq(st, Vector3(s * ini, p_i.y, p_i.x), Vector3(s * inj, p_j.y, p_j.x), Vector3(s * inj, fy, p_j.x), Vector3(s * ini, fy, p_i.x), Vector3(-s, 0, 0), c.darkened(0.1))
			_fq(st, Vector3(-ini, fy, p_i.x), Vector3(ini, fy, p_i.x), Vector3(inj, fy, p_j.x), Vector3(-inj, fy, p_j.x), Vector3.UP, c.darkened(0.22))
			for p: Vector2 in [p_i, p_j]:
				for e in 2:
					if absf(p.x - float(open[e])) < 0.001:
						ends[e] = [p, ini, c]
		else:
			_q(st, Vector3(-xi, p_i.y, p_i.x), Vector3(xi, p_i.y, p_i.x), Vector3(xj, p_j.y, p_j.x), Vector3(-xj, p_j.y, p_j.x), n3i, n3i, n3j, n3j, c)
	for e in ends:
		var p: Vector2 = ends[e][0]
		var xin: float = ends[e][1]
		var fy: float = open[2]
		_fq(st, Vector3(-xin, fy, p.x), Vector3(xin, fy, p.x), Vector3(xin, p.y, p.x), Vector3(-xin, p.y, p.x), Vector3(0, 0, 1.0 if e == 0 else -1.0), (ends[e][2] as Color).darkened(0.1))
	# the flat sides (a bay let into one is cut out of it, and boxed in behind)
	var side_col: Color = opt.get("side", col)
	var depth: float = opt.get("hole_depth", 0.4)
	var hole_col: Color = opt.get("hole_col", Color(0.3, 0.3, 0.32))
	for s: float in [-1.0, 1.0]:
		var polys: Array = [qq]
		var holes: Array = opt.get("holes_r" if s > 0.0 else "holes_l", [])
		for hole in holes:
			var hr: Rect2 = hole
			var hp := PackedVector2Array([hr.position, Vector2(hr.end.x, hr.position.y), hr.end, Vector2(hr.position.x, hr.end.y)])
			var zc := hr.get_center().x
			var next: Array = []
			for pl in polys:
				for half in 2:
					var z0 := -1000.0 if half == 0 else zc
					var z1 := zc if half == 0 else 1000.0
					var hpoly := PackedVector2Array([Vector2(z0, -1000.0), Vector2(z1, -1000.0), Vector2(z1, 1000.0), Vector2(z0, 1000.0)])
					for part in Geometry2D.intersect_polygons(pl, hpoly):
						next.append_array(Geometry2D.clip_polygons(part, hp))
			polys = next
			var x0 := s * hw
			var x1 := s * (hw - depth)
			var za := hr.position.x
			var zb := hr.end.x
			var ya := hr.position.y
			var yb := hr.end.y
			_fq(st, Vector3(x0, ya, za), Vector3(x0, ya, zb), Vector3(x1, ya, zb), Vector3(x1, ya, za), Vector3.UP, hole_col)
			_fq(st, Vector3(x0, yb, za), Vector3(x0, yb, zb), Vector3(x1, yb, zb), Vector3(x1, yb, za), Vector3.DOWN, hole_col.darkened(0.2))
			_fq(st, Vector3(x0, ya, za), Vector3(x0, yb, za), Vector3(x1, yb, za), Vector3(x1, ya, za), Vector3(0, 0, 1), hole_col.darkened(0.1))
			_fq(st, Vector3(x0, ya, zb), Vector3(x0, yb, zb), Vector3(x1, yb, zb), Vector3(x1, ya, zb), Vector3(0, 0, -1), hole_col.darkened(0.1))
			_fq(st, Vector3(x1, ya, za), Vector3(x1, ya, zb), Vector3(x1, yb, zb), Vector3(x1, yb, za), Vector3(s, 0, 0), hole_col.darkened(0.3))
		var nrm := Vector3(s, lean, 0).normalized()
		for pl in polys:
			var poly: PackedVector2Array = pl
			var idx := Geometry2D.triangulate_polygon(poly)
			for t in range(0, idx.size() - 2, 3):
				var a := poly[idx[t]]
				var b := poly[idx[t + 1]]
				var cc := poly[idx[t + 2]]
				_t(st, Vector3(s * (hw - lean * (a.y - yref)), a.y, a.x), Vector3(s * (hw - lean * (b.y - yref)), b.y, b.x),
						Vector3(s * (hw - lean * (cc.y - yref)), cc.y, cc.x), nrm, nrm, nrm, side_col)
	return {"q": qq, "hw": hw, "lean": lean, "yref": yref}


static func _sp(q: Vector2, d: Vector2, r: float, a: float, s: float, hw: float, lean: float, yref: float) -> Vector3:
	var p := q + d * sin(a)
	return Vector3(s * (hw - lean * (p.y - yref) - r * (1.0 - cos(a))), p.y, p.x)


static func _sn(n2: Vector2, a: float, s: float, lean: float) -> Vector3:
	return Vector3(s * cos(a), n2.y * sin(a) + lean * cos(a), n2.x * sin(a)).normalized()


# ---- flat pieces laid on a surface
# A "frame" is where a flat drawing goes: [origin, x direction, y direction, the way it faces].

# A slab's side: drawings are in (z, y), as its outline is. `flip` turns x round so lettering reads from outside
# on the right-hand side (then x is -z).
static func _side(info: Dictionary, s: float, flip := false) -> Array:
	var lean: float = info["lean"]
	return [Vector3(s * (float(info["hw"]) + lean * float(info["yref"])), 0, 0), Vector3(0, 0, -1.0 if flip else 1.0), Vector3(-s * lean, 1, 0),
			Vector3(s, lean, 0).normalized()]


static func _at(fr: Array, p: Vector2, off: float) -> Vector3:
	return (fr[0] as Vector3) + (fr[1] as Vector3) * p.x + (fr[2] as Vector3) * p.y + (fr[3] as Vector3) * off


static func _poly(st: SurfaceTool, fr: Array, pts: PackedVector2Array, off: float, col: Color) -> void:
	var idx := Geometry2D.triangulate_polygon(pts)
	var n: Vector3 = fr[3]
	for t in range(0, idx.size() - 2, 3):
		_t(st, _at(fr, pts[idx[t]], off), _at(fr, pts[idx[t + 1]], off), _at(fr, pts[idx[t + 2]], off), n, n, n, col)


# Drawings cut off at the edge of a slab's flat side (a stripe that stops at a wheel arch).
static func _clipped(st: SurfaceTool, fr: Array, info: Dictionary, polys: Array, off: float, col: Color) -> void:
	for pl in polys:
		for part in Geometry2D.intersect_polygons(pl, info["q"]):
			_poly(st, fr, part, off, col)


static func _box2(z0: float, y0: float, z1: float, y1: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(z0, y0), Vector2(z1, y0), Vector2(z1, y1), Vector2(z0, y1)])


# A line w wide through pts.
static func _stroke(st: SurfaceTool, fr: Array, pts: Array, w: float, off: float, col: Color, closed := false) -> void:
	var n := pts.size()
	var n3: Vector3 = fr[3]
	for i in (n if closed else n - 1):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % n]
		var d := (b - a).normalized()
		var side := Vector2(-d.y, d.x) * w * 0.5
		a -= d * w * 0.5
		b += d * w * 0.5
		_fq(st, _at(fr, a - side, off), _at(fr, b - side, off), _at(fr, b + side, off), _at(fr, a + side, off), n3, col)


static var _glyphs := {}


# Lettering as flat shapes cut from the game's own font, h tall, centred on `at`. `bold` thickens the strokes by
# laying the letters down four times a little apart (the font's own emboldening breaks some glyphs: "4", "B").
static func _text(st: SurfaceTool, fr: Array, at: Vector2, txt: String, h: float, off: float, col: Color, slant := 0.0, bold := 0.9) -> void:
	if not _glyphs.has(txt):
		var tm := TextMesh.new()
		tm.text = txt
		tm.depth = 0.0
		tm.font_size = 64
		tm.curve_step = 3.5
		tm.font = ThemeDB.fallback_font
		var arr := tm.get_mesh_arrays()
		var flat := PackedVector2Array()
		if arr.size() > Mesh.ARRAY_INDEX and arr[Mesh.ARRAY_VERTEX] != null:
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var order := PackedInt32Array()
			if arr[Mesh.ARRAY_INDEX] != null:
				order = arr[Mesh.ARRAY_INDEX]
			if order.is_empty():
				for i in v.size():
					order.append(i)
			var lo := Vector2(INF, INF)
			var hi := Vector2(-INF, -INF)
			for i in order:
				lo = lo.min(Vector2(v[i].x, v[i].y))
				hi = hi.max(Vector2(v[i].x, v[i].y))
			for i in order:
				flat.append((Vector2(v[i].x, v[i].y) - (lo + hi) * 0.5) / maxf(hi.y - lo.y, 0.0001))
		_glyphs[txt] = flat
	var g: PackedVector2Array = _glyphs[txt]
	var n: Vector3 = fr[3]
	var e := bold * 0.03 * h
	var shifts: Array = [Vector2.ZERO] if e < 0.0001 else [Vector2(e, e), Vector2(-e, e), Vector2(e, -e), Vector2(-e, -e)]
	for sh: Vector2 in shifts:
		for i in range(0, g.size() - 2, 3):
			var a := at + sh + Vector2(g[i].x + g[i].y * slant, g[i].y) * h
			var b := at + sh + Vector2(g[i + 1].x + g[i + 1].y * slant, g[i + 1].y) * h
			var c := at + sh + Vector2(g[i + 2].x + g[i + 2].y * slant, g[i + 2].y) * h
			_t(st, _at(fr, a, off), _at(fr, b, off), _at(fr, c, off), n, n, n, col)


# A window: a dark rubber surround and the glass in it.
static func _window(b: Dictionary, fr: Array, corners: Array, glass := GLASS, rim := DARK, rim_b := "matte") -> PackedVector2Array:
	var pts := _round(corners)
	var grown := Geometry2D.offset_polygon(pts, 0.016)
	if not grown.is_empty():
		_poly(b[rim_b], fr, grown[0], 0.0012, rim)
	_poly(b["glass"], fr, pts, 0.003, glass)
	return pts


# ---- fittings

# A wheel: a fat tyre with round shoulders and tread blocks, a dished rim with a raised hub and five holes.
# Its outside faces along x (s = +1) or -x. `inner`: draw the inside wall too (a motorcycle's is two halves).
static func _wheel(st: SurfaceTool, c: Vector3, r: float, w: float, s: float, hub := GREY, inner := true) -> void:
	wheel_log.append([c.z, c.y, r, s])
	var n := 28 if r < 0.45 else 32
	var ax := Vector3(s, 0, 0)
	var tyre: Array = [Vector2(0.0, -0.5 * w), Vector2(0.86 * r, -0.5 * w), Vector2(0.95 * r, -0.43 * w), Vector2(0.99 * r, -0.32 * w)] if inner else []
	tyre.append_array([Vector2(r, -0.5 * w if not inner else -0.2 * w), Vector2(r, 0.2 * w), Vector2(0.99 * r, 0.32 * w), Vector2(0.95 * r, 0.43 * w),
			Vector2(0.86 * r, 0.5 * w), Vector2(0.66 * r, 0.5 * w)])
	var tread := tyre.size() - 6
	_spin(st, c, ax, tyre, n, func(i: int, k: int) -> Color: return DARK.lightened(0.07) if i == tread and k % 2 == 0 else DARK, true)
	var d := minf(0.14 * r, 0.42 * w)
	var e := 0.5 * w
	_spin(st, c, ax, [Vector2(0.66 * r, e), Vector2(0.61 * r, e - 0.2 * d), Vector2(0.57 * r, e - d), Vector2(0.24 * r, e - 0.6 * d), Vector2(0.21 * r, e - 0.05 * d),
			Vector2(0.0, e + 0.1 * d)], n, [hub.lightened(0.18), hub.darkened(0.3), hub, hub.darkened(0.12), hub.lightened(0.1)])
	for k in 5:
		var a := TAU * k / 5.0 + 0.3
		var hc := c + ax * (e - 0.8 * d + 0.004) + Vector3(0, sin(a), cos(a)) * 0.405 * r
		_spin(st, hc, ax, [Vector2(0.085 * r, 0.0), Vector2(0.0, 0.0)], 8, DARK)


# Every arch drawn, [z, y, radius, side x, sill], and every wheel, [z, y, radius, side]: `across_wheels` looks for
# anything laid across a wheel opening (Ted, Dec 14, the third time: "remove these silver vertical bars... that go
# through the wheel-well": the buses' bonnet shut line ran down through the front opening, in front of the tyre).
static var arch_log: Array = []
static var wheel_log: Array = []


# What a vehicle draws across its wheel openings, built afresh (not from the cache): ["bucket at z, side", ...].
# Anything within a wheel's own circle is the wheel's (the demon bus's spiked hubs); the tyres are skipped.
static func across_wheels(id: String) -> Array:
	var make: Callable
	match str(BUILDERS.get(id, "")):
		"_car": make = func() -> Array: return _car_meshes(id)
		"_pickup": make = func() -> Array: return _pickup_meshes()
		"_ambulance": make = func() -> Array: return _ambulance_meshes()
		"_firetruck": make = func() -> Array: return _firetruck_meshes()
		"_bus": make = func() -> Array: return _bus_meshes("angel" if id.ends_with("_angel") else ("demon" if id.ends_with("_demon") else ""))
		_: return []   # (the motorcycle has mudguards, not arches; the wrecks are cut from the cars)
	arch_log.clear()
	wheel_log.clear()
	var parts: Array = make.call()
	var out := {}
	for i in parts.size():
		var mesh := parts[i] as ArrayMesh
		if i == 3 or mesh == null or mesh.get_surface_count() == 0:
			continue
		var f := mesh.get_faces()
		for t in range(0, f.size(), 3):
			var box := AABB(f[t], Vector3.ZERO).expand(f[t + 1]).expand(f[t + 2])
			for ar: Array in arch_log:
				var xs: float = ar[3]
				var R: float = ar[2]
				if (xs > 0.0 and (box.end.x < xs - 0.12 or box.position.x > xs + 0.3)) or (xs < 0.0 and (box.position.x > xs + 0.12 or box.end.x < xs - 0.3)) \
						or box.end.y < float(ar[4]) or box.position.y > float(ar[1]) + R or box.end.z < float(ar[0]) - R or box.position.z > float(ar[0]) + R:
					continue
				var probes: Array[Vector3] = [(f[t] + f[t + 1] + f[t + 2]) / 3.0]
				for e in 3:
					for q in 9:
						probes.append(f[t + e].lerp(f[t + (e + 1) % 3], q / 8.0))
				var wheel_own := true
				var hit := false
				for p: Vector3 in probes:
					var on_wheel := false
					for wl: Array in wheel_log:
						if signf(wl[3]) == signf(p.x) and Vector2(p.z - float(wl[0]), p.y - float(wl[1])).length() < float(wl[2]) + 0.005:
							on_wheel = true
					wheel_own = wheel_own and on_wheel
					if absf(p.x) > absf(float(ar[3])) - 0.12 and absf(p.x) < absf(float(ar[3])) + 0.3 and signf(p.x) == signf(float(ar[3])) \
							and p.y > float(ar[4]) + 0.005 and Vector2(p.z - float(ar[0]), p.y - float(ar[1])).length() < float(ar[2]) - 0.02:
						hit = true
				if hit and not wheel_own:
					out["%s at z %.2f, side %+d" % [BUCKETS[i] if i < BUCKETS.size() else "extra", float(ar[0]), int(signf(float(ar[3])))]] = true
	return out.keys()


# The lip round a wheel arch: a soft half-round bead on the body side, over the wheel from sill to sill.
static func _arch_lip(st: SurfaceTool, az: float, ay: float, R: float, x: float, s: float, col: Color, sill: float, wid := 0.07, proud := 0.032) -> void:
	arch_log.append([az, ay, R, s * x, sill])
	var phi := asin(clampf((sill - ay) / R, -1.0, 1.0))
	var steps := 18
	var across := 5
	var mid := R + (wid - 0.012) * 0.5
	var half := (wid + 0.012) * 0.5
	var prev := []
	var prevn := []
	for k in steps + 1:
		var a := lerpf(PI - phi, phi, float(k) / steps)
		var dir := Vector3(0, sin(a), cos(a))
		var ring := []
		var nring := []
		for m in across + 1:
			var f := PI * m / across
			ring.append(Vector3(s * x, ay, az) + dir * (mid - half * cos(f)) + Vector3(s * proud * sin(f), 0, 0))
			nring.append((dir * (-cos(f) / half) + Vector3(s * sin(f) / proud, 0, 0)).normalized())
		if k > 0:
			for m in across:
				_q(st, prev[m], ring[m], ring[m + 1], prev[m + 1], prevn[m], nring[m], nring[m + 1], prevn[m + 1], col)
		if k == 0 or k == steps:
			var out := Vector3(0, -1, 0)
			for m in range(1, across):
				_t(st, ring[0], ring[m], ring[m + 1], out, out, out, col)
		prev = ring
		prevn = nring


const WELL_DEPTH := 0.37


# The back wall of a wheel arch (without it you see daylight through the gap round the tyre).
static func _well(st: SurfaceTool, az: float, ay: float, R: float, x: float, s: float, sill: float) -> void:
	var c := Vector3(s * x, ay, az)
	var n := Vector3(s, 0, 0)
	for k in 18:
		var a0 := TAU * k / 18.0
		var a1 := TAU * (k + 1) / 18.0
		var p0 := c + Vector3(0, sin(a0), cos(a0)) * (R + 0.03)
		var p1 := c + Vector3(0, sin(a1), cos(a1)) * (R + 0.03)
		p0.y = maxf(p0.y, sill)   # (cut off flat at the sill)
		p1.y = maxf(p1.y, sill)
		_t(st, Vector3(c.x, maxf(c.y, sill), c.z), p0, p1, n, n, n, WELL)


# A round lamp on a face pointing along n: a chrome shell and bezel, a domed lens (which goes in `lens`).
static func _lamp(b: Dictionary, lens: String, c: Vector3, n: Vector3, r: float, deep := 0.07) -> void:
	_spin(b["trim"], c, n, [Vector2(r * 1.22, -deep), Vector2(r * 1.22, 0.016), Vector2(r * 1.03, 0.03)], 20, CHROME)
	_spin(b[lens], c, n, [Vector2(r * 1.03, 0.03), Vector2(r * 0.7, 0.047), Vector2(0.0, 0.054)], 20, Color.WHITE, true)


static func _bumper(b: Dictionary, z: float, facing: float, hw: float, y: float, col := GREY, h := 0.2) -> void:
	_sb(b["trim"], Vector3(0, y, z - facing * 0.04), Vector3(hw * 2.0 + 0.05, h, 0.22), 0.07, col)


# A number plate on a face at c looking along z (facing = +1 front, -1 back).
# (Sara, Nov 29: "the cars should not all have the same license plate number", and gave the list.)
# (Dec 26: the taxi's is made up now, no real company's name.)
const PLATES := {"city/car_sedan": "D3M0N", "city/car_hatchback": "H4L0S", "city/car_stationwagon": "H0RNS", "city/car_taxi": "HAIL ME",
		"city/car_police": "FARVA", "city/car_pickup": "HH 4X4", "city/car_ambulance": "WIIU WIIU", "city/car_firetruck": "HOTSTUF",
		"city/car_wreck_old": "RUST 4U", "city/car_wreck_front": "OOPS", "city/car_wreck_side": "MY BAD", "city/car_wreck_burnt": "TOASTY",
		"city/car_bus": "SKWLBS", "city/car_motorcycle": "BACK OFF", "city/car_bus_angel": "BLESSED", "city/car_bus_demon": "DETENTN"}


static func _plate(b: Dictionary, c: Vector3, facing: float, txt := "HH 042") -> void:
	_sb(b["trim"], c, Vector3(0.46, 0.13, 0.02), 0.006, Color(0.96, 0.96, 0.92), Basis(), 1)
	_plate_text(b["trim"], c + Vector3(0, 0, facing * 0.0105), facing, txt, 0.07 if txt.length() <= 7 else 0.056, 0.42)


# ---- a plate's words chosen in Creative (Sara, Dec 13: "For all vehicle structures add a feature where you can
# change what the license plate says"). Piece key "plate" (MapData.clean: `clean_plate`). The vehicle is built (and
# cached) once with blank plates; the words are their own small mesh on top (`_put_plate`), cut from the same font
# as the stock plates, so a map full of different plates shares one body per vehicle and paint.

const PLATE_MAX := 9   # (the longest stock plate, WIIU WIIU)
const PLATE_INK := Color(0.1, 0.12, 0.3)

static var custom_plate := ""   # (the words for the vehicle being built now; "" = its stock plate)
static var _plate_log := []      # (while a blank-plated vehicle is built: [face centre, facing, letter height, widest])
static var _plate_spots := {}    # cache key -> that list


# Keyboard characters only, single spaces, at most PLATE_MAX of them.
static func clean_plate(t: String) -> String:
	var out := ""
	for ch in t.strip_edges().substr(0, 200):      # (no more of it is looked at)
		var u := ch.unicode_at(0)
		if u >= 32 and u <= 126:
			out += ch
	while out.contains("  "):
		out = out.replace("  ", " ")
	return out.substr(0, PLATE_MAX).strip_edges()


# Every vehicle with a number plate (Creative shows the Plate row for these). A wreck keeps its own.
static func has_plate(id: String) -> bool:
	return PLATES.has(id) and not id.begins_with("city/car_wreck")


# The plate's words on one plate face: the stock ones go in the vehicle's own trim; chosen ones are noted for later.
static func _plate_text(st: SurfaceTool, at: Vector3, facing: float, txt: String, h: float, widest: float) -> void:
	if custom_plate != "":
		_plate_log.append([at, facing, h, widest])
		return
	_text(st, [at, Vector3(facing, 0, 0), Y, Vector3(0, 0, facing)], Vector2.ZERO, txt, h, 0.0, PLATE_INK, 0.0, 0.5)


# Built (or from the cache) with blank plates when this piece has words of its own (TownFronts.piece is the map
# piece being built: Models.set_style puts it there for every piece, vehicles included).
static func _built(id: String, make: Callable) -> Array:
	var p: Dictionary = load("res://scripts/town_fronts.gd").piece
	var t := clean_plate(str(p.get("plate", ""))) if str(p.get("model", "")) == id and has_plate(id) else ""
	custom_plate = t if t != PLATES.get(id, "") else ""
	var key := _key(id)
	if not RM._cache.has(key) or not _plate_spots.has(key):   # (map_cache.gd puts both back)
		_plate_log = []
		RM._cache[key] = make.call()
		_plate_spots[key] = _plate_log
		_plate_log = []
	return RM._cache[key]


# The chosen words on every plate of a vehicle just placed by _built (nothing for a stock plate).
static func _put_plate(root: Node3D, id: String) -> void:
	if custom_plate == "":
		return
	var key := _key(id)
	var words := custom_plate
	custom_plate = ""
	var mk := "plate|%s|%s" % [key, words]
	if not RM._cache.has(mk):
		if not _glyphs.has(words):   # (cut the glyphs once, to measure them)
			_text(CP._begin(), [Vector3.ZERO, X, Y, Vector3.BACK], Vector2.ZERO, words, 1.0, 0.0, PLATE_INK, 0.0, 0.0)
		var lo := INF
		var hi := -INF
		for v: Vector2 in _glyphs[words]:
			lo = minf(lo, v.x)
			hi = maxf(hi, v.x)
		var st := CP._begin()
		for sp: Array in _plate_spots.get(key, []):
			var h := minf(float(sp[2]) if words.length() <= 7 else minf(float(sp[2]), 0.056), float(sp[3]) / maxf(hi - lo, 0.01))   # (wide words smaller, to fit)
			_text(st, [sp[0], Vector3(float(sp[1]), 0, 0), Y, Vector3(0, 0, float(sp[1]))], Vector2.ZERO, words, h, 0.0, PLATE_INK, 0.0, 0.5)
		RM._cache[mk] = _done(st)
	var mi := RM._put(root, RM._cache[mk], RM._paint(Color.WHITE, 0.4, 0.55), false)
	mi.name = "Plate"


static func _grille(b: Dictionary, c: Vector3, w: float, h: float, bars := 4, col := CHROME) -> void:
	_sb(b["trim"], c, Vector3(w, h, 0.07), 0.05, col)
	_sb(b["matte"], c + Vector3(0, 0, 0.012), Vector3(w - 0.07, h - 0.07, 0.07), 0.03, DARK, Basis(), 1)
	for k in bars:
		_bx(b["trim"], c + Vector3(0, (float(k) + 0.5) / bars * (h - 0.09) - (h - 0.09) * 0.5, 0.045), Vector3(w - 0.1, 0.014, 0.012), col)


static func _mirror(b: Dictionary, at: Vector3, s: float, col: Color, big := 1.0) -> void:
	_sb(b["matte"], at + Vector3(s * 0.04, 0, 0), Vector3(0.1, 0.035, 0.05), 0.012, DARK, Basis(), 1)
	_sb(b["marks"], at + Vector3(s * 0.135, 0.03 * big, 0), Vector3(0.15, 0.12 * big, 0.075), 0.03, col)
	_bx(b["trim"], at + Vector3(s * 0.135, 0.03 * big, -0.039), Vector3(0.115, 0.085 * big, 0.004), CHROME.lightened(0.3))


# A light bar standing on a roof at c (the roof's own surface): two feet, a dark housing, two lens domes with a
# speaker between them and a cap at each end. The domes go in the flashing buckets.
static func _lightbar(b: Dictionary, c: Vector3, w: float) -> void:
	for s: float in [-1.0, 1.0]:
		_sb(b["matte"], c + Vector3(s * w * 0.3, 0.012, 0), Vector3(0.13, 0.075, 0.2), 0.02, Color(0.2, 0.2, 0.22), Basis(), 1)
		_sb(b["matte"], c + Vector3(s * (w * 0.5 - 0.014), 0.15, 0), Vector3(0.04, 0.125, 0.25), 0.015, DARK, Basis(), 1)
		_sb(b["red" if s < 0.0 else "blue"], c + Vector3(s * (w * 0.25 + 0.028), 0.157, 0), Vector3(w * 0.5 - 0.105, 0.13, 0.225), 0.05, Color.WHITE)
		_bx(b["matte"], c + Vector3(s * (w * 0.25 + 0.028), 0.157, 0), Vector3(0.012, 0.134, 0.229), DARK)
	_sb(b["matte"], c + Vector3(0, 0.07, 0), Vector3(w, 0.06, 0.27), 0.022, DARK)
	_sb(b["trim"], c + Vector3(0, 0.155, 0), Vector3(0.15, 0.125, 0.24), 0.025, ALU)
	for k in 4:
		_bx(b["matte"], c + Vector3(0, 0.115 + k * 0.027, 0.121), Vector3(0.11, 0.012, 0.004), DARK)


# A single beacon standing on a surface at c: a chrome foot and a tall lens dome.
static func _beacon(b: Dictionary, lens: String, c: Vector3, r: float) -> void:
	_spin(b["trim"], c, Y, [Vector2(r * 1.25, -0.01), Vector2(r * 1.25, 0.035), Vector2(r * 1.02, 0.05)], 16, CHROME)
	_spin(b[lens], c, Y, [Vector2(r, 0.05), Vector2(r, 0.05 + r * 1.0), Vector2(r * 0.85, 0.05 + r * 1.5), Vector2(r * 0.5, 0.05 + r * 1.8), Vector2(0.0, 0.05 + r * 1.9)], 16,
			Color.WHITE, true)


# A door seam carried over a slab's rounded shoulder at z: from the flat side up to the top (top is the y of the
# outline there, r the shoulder's radius).
static func _shoulder_seam(st: SurfaceTool, s: float, hw: float, r: float, top: float, z: float, w: float, col: Color) -> void:
	var steps := 6
	for k in steps:
		var a0 := PI * 0.5 * k / steps
		var a1 := PI * 0.5 * (k + 1) / steps
		var n0 := Vector3(s * cos(a0), sin(a0), 0)
		var n1 := Vector3(s * cos(a1), sin(a1), 0)
		var p0 := Vector3(s * (hw - r), top - r, z) + n0 * (r + 0.0016)
		var p1 := Vector3(s * (hw - r), top - r, z) + n1 * (r + 0.0016)
		_q(st, p0 - Z * w * 0.5, p0 + Z * w * 0.5, p1 + Z * w * 0.5, p1 - Z * w * 0.5, n0, n0, n1, n1, col)


# A ladder from p0 to p1: two rails `half` apart either side (measured along `side`) and round rungs.
static func _ladder(st: SurfaceTool, p0: Vector3, p1: Vector3, side: Vector3, half: float, rail: Vector2, gap: float, col: Color) -> void:
	var dir := (p1 - p0).normalized()
	var up := dir.cross(side).normalized()
	var length := p0.distance_to(p1)
	var bas := Basis(side, up, dir)
	for e: float in [-1.0, 1.0]:
		_bx(st, (p0 + p1) * 0.5 + side * e * half, Vector3(rail.x, rail.y, length), col, bas)
	var k := int(floor((length - 0.16) / gap))
	for i in k + 1:
		var c := p0 + dir * (0.08 + (length - 0.16) * (float(i) / maxf(k, 1)))
		_tb(st, [c - side * half, c + side * half], 0.016, col.darkened(0.08), 6, false)


# Wound hose seen end on: rings of hose from r0 out to r1 round `ax`, facing along it.
static func _coil(st: SurfaceTool, c: Vector3, ax: Vector3, r0: float, r1: float, turns: int, col: Color, n := 18) -> void:
	var prof := [Vector2(r1, -0.03)]
	var step := (r1 - r0) / turns
	for k in turns:   # (traced inward: the face looks up the axis)
		var rc := r1 - step * (k + 0.5)
		for m in 4:
			var f := PI * m / 3.0
			prof.append(Vector2(rc + cos(f) * step * 0.5, sin(f) * step * 0.5))
	prof.append(Vector2(r0, -0.03))
	_spin(st, c, ax, prof, n, func(i: int, _k: int) -> Color: return col if (maxi(i - 1, 0) / 4) % 2 == 0 else col.darkened(0.12), true)


# ================================================================ cars

static func _car(root: Node3D, id: String) -> void:
	_place(root, _built(id, func() -> Array: return _car_meshes(id)))
	_put_plate(root, id)


# A car that has been in the wars (vehicle_wrecks.gd).
static func _wreck(root: Node3D, id: String) -> void:
	custom_plate = ""   # (a wreck keeps its own plate: its bodywork is bent after building, the lettering would float)
	_place(root, RM._cached(_key(id), func() -> Array: return load("res://scripts/vehicle_wrecks.gd").meshes(id, load("res://scripts/vehicles.gd"))))


static func _car_meshes(id: String) -> Array:
	var sp: Array = CARS[id]
	var L: float = sp[0]
	var bonnet: float = sp[1]
	var boot: float = sp[2]
	var paint: Color = _paint(sp[3])
	var H: float = sp[4]
	var rake_b: float = sp[5]
	var over: float = sp[6]
	var police := id == "city/car_police"
	var three_box := boot > 0.3
	var b := _buckets()
	var white := Color(0.95, 0.95, 0.94)
	var hw := 0.93
	var wr := 0.34
	var ww := 0.26
	var arch := wr + 0.075
	var sill := 0.3
	var belt := 1.02
	var zf := L * 0.5
	var zr := -zf
	var ax_f := zf - over
	var ax_r := zr + over
	var z_ws := zf - bonnet    # the foot of the windscreen
	var z_rb := zr + boot      # the foot of the rear window
	var rake_f := 0.46
	var nose_y := belt - 0.12
	var tail_y := belt - (0.05 if three_box else 0.0)
	var d_f := ax_f - arch - 0.07   # the doors: from behind the front arch to ahead of the rear one
	var d_r := ax_r + arch + 0.07
	var sh := 0.16                  # the shoulder's radius
	var d_w := maxf(ax_r + 0.14, z_rb + 0.2)   # (the police car's white doors: to the back of the back one)
	# ---- the lower body: one moulding from bumper to bumper, the arches cut into it
	var pts: Array = [[Vector2(zr, sill), 0.1]]
	pts.append_array(_arch_pts(ax_r, wr, arch, sill))
	pts.append_array(_arch_pts(ax_f, wr, arch, sill))
	pts.append_array([[Vector2(zf, sill), 0.1], [Vector2(zf, nose_y), 0.26], [Vector2(z_ws, belt), 0.6]])
	if three_box:
		pts.append([Vector2(z_rb, belt), 0.6])
	pts.append([Vector2(zr, tail_y), 0.24])
	var prof := _round(pts)
	if police:
		prof = _cut_z(_cut_z(prof, d_w), d_f)
	var arches := [Vector2(ax_r, wr), Vector2(ax_f, wr)]
	var rf := func(p: Vector2) -> float:
		for a: Vector2 in arches:
			if p.distance_to(a) < arch + 0.003:
				return 0.03
		return lerpf(0.04, sh, smoothstep(sill, sill + 0.3, p.y))
	var cf := func(mid: Vector2, nrm: Vector2) -> Color:
		for a: Vector2 in arches:
			if mid.distance_to(a) < arch + 0.003:
				return WELL
		if mid.y < sill + 0.02 and nrm.y < -0.5:
			return UNDER
		if police and mid.x > d_w and mid.x < d_f:
			return white
		return paint
	var low := _slab(b["body"], prof, hw, sh, paint, {"rf": rf, "cf": cf})
	var seam := paint.darkened(0.5)
	if police:   # (white doors, painted on)
		for s: float in [-1.0, 1.0]:
			_clipped(b["marks"], _side(low, s), low, [_box2(d_w, 0.0, d_f, 2.0)], 0.0012, white)
		seam = Color(0.32, 0.33, 0.36)
	# ---- the cabin: tall and roomy, its sides leaning in, sunk into the body so the joint is clean
	var ch := H - belt
	var kf := rake_f / ch
	var kb := rake_b / ch
	var y0 := belt - 0.22
	var cab_col := white if police else paint
	var lean := 0.14 / ch
	var cab_hw := hw - 0.06
	var cab := _slab(b["body"], _round([[Vector2(z_rb - kb * 0.22, y0), 0.0], [Vector2(z_ws + kf * 0.22, y0), 0.0], [Vector2(z_ws - rake_f, H), 0.24],
			[Vector2(z_rb + rake_b, H), 0.24]]), cab_hw, 0.12, cab_col, {"lean": lean, "yref": belt})
	# ---- glass: big side windows between thin pillars, windscreen and rear window, with the seats showing through
	var yb := belt + 0.045
	var yt := H - 0.18
	var fzb := z_ws - kf * (yb - belt) - 0.2
	var fzt := z_ws - kf * (yt - belt) - 0.2
	var rzb := z_rb + kb * (yb - belt) + 0.18
	var rzt := z_rb + kb * (yt - belt) + 0.18
	# The pillar between the doors. (Ted, Dec 1: all the regular cars "look like the backseat is bigger than the
	# front seat. This should be swapped for all of them too". The front window and door are the long ones now.)
	var wagon := id == "city/car_stationwagon"
	var two_door := id == "city/car_hatchback"
	var zb := lerpf(fzb, rzb, 0.43 if wagon else (0.6 if two_door else 0.565))
	# (the wagon's third pillar, over the back wheel: "There is not a car that has ever existed that looks like
	# the green station wagon thing... the back door is tiny! An ant couldn't fit in there." It was a 4 m body
	# 1.85 m tall with a 38 cm back door. Now: longer, lower, a full-size back door that comes down round the
	# wheel arch as a real one does, a long load bay window behind it, roof rails, a raked tailgate)
	var zc := ax_r + 0.16
	var long_tail := wagon
	var d_top := zc if wagon else maxf(ax_r + 0.14, rzb)   # the back of the back door, above the arch
	for s: float in [-1.0, 1.0]:
		var fr := _side(cab, s)
		_window(b, fr, [[Vector2(zb + 0.04, yb), 0.03], [Vector2(fzb, yb), 0.03], [Vector2(fzt, yt), 0.09], [Vector2(zb + 0.04, yt), 0.03]])
		if long_tail:
			_window(b, fr, [[Vector2(zc + 0.035, yb), 0.03], [Vector2(zb - 0.04, yb), 0.03], [Vector2(zb - 0.04, yt), 0.03], [Vector2(zc + 0.035, yt), 0.03]])
			_window(b, fr, [[Vector2(rzb, yb), 0.03], [Vector2(zc - 0.035, yb), 0.03], [Vector2(zc - 0.035, yt), 0.03], [Vector2(rzt, yt), 0.09]])
		else:
			_window(b, fr, [[Vector2(rzb, yb), 0.03], [Vector2(zb - 0.04, yb), 0.03], [Vector2(zb - 0.04, yt), 0.03], [Vector2(rzt, yt), 0.09]])
		_mirror(b, Vector3(s * (cab_hw - lean * 0.1), belt + 0.1, fzb + 0.07), s, cab_col)
	var ls := sqrt(ch * ch + rake_f * rake_f)
	var ws := [Vector3(0, belt, z_ws), X, Vector3(0, ch, -rake_f).normalized(), Vector3(0, rake_f, ch).normalized()]
	var t1 := ls - 0.2
	var w0 := cab_hw - 0.145 - lean * 0.06 * ch / ls
	var w1 := cab_hw - 0.145 - lean * t1 * ch / ls
	_window(b, ws, [[Vector2(-w0, 0.06), 0.05], [Vector2(w0, 0.06), 0.05], [Vector2(w1, t1), 0.08], [Vector2(-w1, t1), 0.08]])
	_stroke(b["matte"], ws, [Vector2(-0.1, 0.09), Vector2(0.42, 0.26)], 0.022, 0.007, DARK)   # wipers
	_stroke(b["matte"], ws, [Vector2(-0.62, 0.09), Vector2(-0.1, 0.26)], 0.022, 0.007, DARK)
	var lr := sqrt(ch * ch + rake_b * rake_b)
	var rw := [Vector3(0, belt, z_rb), X, Vector3(0, ch, rake_b).normalized(), Vector3(0, rake_b, -ch).normalized()]
	var t1r := lr - 0.2
	_window(b, rw, [[Vector2(-w0, 0.06), 0.05], [Vector2(w0, 0.06), 0.05], [Vector2(cab_hw - 0.145 - lean * t1r * ch / lr, t1r), 0.08],
			[Vector2(-(cab_hw - 0.145 - lean * t1r * ch / lr), t1r), 0.08]])
	# ---- seams, handles, the bonnet's and the boot's shut lines
	for s: float in [-1.0, 1.0]:
		var fr := _side(low, s)
		# (Sara, Nov 29: the hatchback's short rear door read as "a mini door with a handle": it is a two-door now,
		# one door and one handle a side)
		var d_back := zb if two_door else d_r
		if not two_door:
			# the back edge of the back door: down from the shoulder, then round the wheel arch to the sill
			var ar := arch + 0.075
			var dz := clampf((d_top - ax_r) / ar, -1.0, 1.0)
			var edge := [Vector2(d_top, belt - sh)]
			var a0 := acos(dz)
			var a1 := asin(clampf((sill + 0.08 - wr) / ar, -1.0, 1.0))
			for k in 9:
				var a := lerpf(a0, a1, k / 8.0)
				edge.append(Vector2(ax_r + cos(a) * ar, wr + sin(a) * ar))
			_stroke(b["marks"], fr, edge, 0.012, 0.0026, seam)
			_shoulder_seam(b["marks"], s, hw, sh, belt, d_top, 0.012, seam)
		for z: float in [d_f, zb]:
			if police and z == zb:   # (broken where the lettering is)
				_stroke(b["marks"], fr, [Vector2(z, sill + 0.08), Vector2(z, 0.5)], 0.012, 0.0026, seam)
				_stroke(b["marks"], fr, [Vector2(z, 0.8), Vector2(z, belt - sh)], 0.012, 0.0026, seam)
			else:
				_stroke(b["marks"], fr, [Vector2(z, sill + 0.08), Vector2(z, belt - sh)], 0.012, 0.0026, seam)
			_shoulder_seam(b["marks"], s, hw, sh, belt, z, 0.012, seam)
		_stroke(b["marks"], fr, [Vector2(d_back, sill + 0.08), Vector2(d_f, sill + 0.08)], 0.012, 0.0026, seam)
		for hz: float in ([zb + 0.17] if two_door else [zb + 0.17, d_top + 0.17]):
			_sb(b["trim"], Vector3(s * (hw + 0.012), belt - 0.25, hz), Vector3(0.03, 0.04, 0.16), 0.012, CHROME, Basis(), 1)
	var bl := Vector2(zf - z_ws, nose_y - belt).length()
	var bdir := Vector3(0, nose_y - belt, zf - z_ws).normalized()
	var bon := [Vector3(0, belt, z_ws), X, bdir, X.cross(bdir).normalized() * -1.0]
	if bon[3].y < 0.0:
		bon[3] = -bon[3]
	var lid := paint.darkened(0.5)
	_stroke(b["marks"], bon, [Vector2(-hw + 0.22, 0.07), Vector2(-hw + 0.22, bl - 0.3), Vector2(hw - 0.22, bl - 0.3), Vector2(hw - 0.22, 0.07)], 0.012, 0.002, lid)
	if three_box:
		var tl := Vector2(z_rb - zr, tail_y - belt).length()
		var tdir := Vector3(0, tail_y - belt, zr - z_rb).normalized()
		var deck := [Vector3(0, belt, z_rb), X, tdir, Y]
		_stroke(b["marks"], deck, [Vector2(-hw + 0.22, 0.07), Vector2(-hw + 0.22, tl - 0.27), Vector2(hw - 0.22, tl - 0.27), Vector2(hw - 0.22, 0.07)], 0.012, 0.002, lid)
	# ---- the nose: bumper, grille in a chrome surround, big round headlamps, amber indicators, a plate
	_bumper(b, zf, 1.0, hw, sill + 0.13)
	_plate(b, Vector3(0, sill + 0.13, zf + 0.078), 1.0, PLATES[id])
	_grille(b, Vector3(0, 0.67, zf - 0.012), 0.62, 0.2)
	for s: float in [-1.0, 1.0]:
		_lamp(b, "heads", Vector3(s * 0.62, 0.69, zf - 0.012), Z, 0.115)
		_sb(b["matte"], Vector3(s * 0.7, sill + 0.14, zf + 0.066), Vector3(0.16, 0.07, 0.02), 0.01, AMBER, Basis(), 1)
	# ---- the tail: bumper, round tail lamps, a plate, the exhaust
	_bumper(b, zr, -1.0, hw, sill + 0.13)
	_plate(b, Vector3(0, 0.64, zr - 0.009), -1.0, PLATES[id])
	for s: float in [-1.0, 1.0]:
		_lamp(b, "tails", Vector3(s * 0.66, 0.71, zr + 0.012), -Z, 0.09)
		_sb(b["matte"], Vector3(s * 0.66, 0.56, zr - 0.003), Vector3(0.16, 0.05, 0.02), 0.01, AMBER, Basis(), 1)
	_tb(b["trim"], [Vector3(-0.5, sill - 0.03, zr + 0.3), Vector3(-0.5, sill - 0.03, zr - 0.09)], 0.035, CHROME, 10)
	# ---- wheels tucked under their arches, a lip round each arch
	for s: float in [-1.0, 1.0]:
		for az: float in [ax_r, ax_f]:
			_wheel(b["tyres"], Vector3(s * (hw - 0.025 - ww * 0.5), wr, az), wr, ww, s)
			_arch_lip(b["marks"], az, wr, arch, hw, s, paint.darkened(0.08), sill)
			_well(b["matte"], az, wr, arch, hw - WELL_DEPTH, s, sill)
	for az: float in [ax_r, ax_f]:
		_tb(b["matte"], [Vector3(-hw + 0.3, wr, az), Vector3(hw - 0.3, wr, az)], 0.06, DARK, 8, false)
	# ---- the taxi's roof sign and checker band, the police car's light bar, lettering and push bar
	var roof_z := (z_ws - rake_f + z_rb + rake_b) * 0.5
	if id == "city/car_taxi":
		_sb(b["matte"], Vector3(0, H + 0.02, roof_z), Vector3(0.7, 0.07, 0.24), 0.02, DARK, Basis(), 1)
		var sign_col := Color(1.0, 0.93, 0.6)
		_sb(b["trim"], Vector3(0, H + 0.15, roof_z), Vector3(0.62, 0.21, 0.19), 0.05, sign_col)
		for e: float in [-1.0, 1.0]:
			_text(b["trim"], [Vector3(0, H + 0.15, roof_z + e * 0.0955), Vector3(e, 0, 0), Y, Vector3(0, 0, e)], Vector2.ZERO, "TAXI", 0.105, 0.0, DARK)
		var sq := 0.075
		var count := int(floor((d_f - d_r) / sq))
		var start := (d_f + d_r) * 0.5 - count * sq * 0.5
		for s: float in [-1.0, 1.0]:
			var fr := _side(low, s)
			for k in count:
				for row in 2:
					var z0 := start + k * sq
					var ya := 0.6 + row * sq
					_poly(b["marks"], fr, _box2(z0, ya, z0 + sq, ya + sq), 0.0016, DARK if (k + row) % 2 == 0 else white)
	if wagon:
		for s: float in [-1.0, 1.0]:   # (roof rails)
			var rx := s * (cab_hw - lean * ch - 0.17)
			var r0 := z_rb + rake_b + 0.22
			var r1 := z_ws - rake_f - 0.3
			_tb(b["trim"], [Vector3(rx, H - 0.01, r0), Vector3(rx, H + 0.06, r0 + 0.07), Vector3(rx, H + 0.06, r1 - 0.07), Vector3(rx, H - 0.01, r1)], 0.018, CHROME, 8)
	if police:
		_lightbar(b, Vector3(0, H, roof_z), 1.04)
		var inks: Array = INKS["city/car_police"]
		var ink := ink_on(white, [paint, inks[1]])   # (the doors are white whatever the paint)
		for s: float in [-1.0, 1.0]:
			_text(b["marks"], _side(low, s, s > 0.0), Vector2((zb + 0.02) * (-1.0 if s > 0.0 else 1.0), 0.65), "POLICE", 0.2, 0.0026, ink, 0.18)
		var on_bonnet := [Vector3(0, belt, z_ws) + bdir * (bl * 0.5 - 0.05), X, -bdir, bon[3]]
		_text(b["marks"], on_bonnet, Vector2.ZERO, "POLICE", 0.15, 0.002, ink_on(paint, inks), 0.18)
		for s: float in [-1.0, 1.0]:   # the push bar
			_sb(b["matte"], Vector3(s * 0.3, 0.56, zf + 0.13), Vector3(0.06, 0.46, 0.06), 0.02, Color(0.16, 0.16, 0.18), Basis(), 1)
			_sb(b["matte"], Vector3(s * 0.3, 0.42, zf + 0.09), Vector3(0.06, 0.06, 0.1), 0.02, Color(0.16, 0.16, 0.18), Basis(), 1)
		_sb(b["matte"], Vector3(0, 0.72, zf + 0.13), Vector3(0.72, 0.06, 0.06), 0.02, Color(0.16, 0.16, 0.18), Basis(), 1)
	return _finish(b)


# ================================================================ the bigger vehicles

# The edge radius along an outline: tight round the arches and under the sill, `sh` on the shoulders.
static func _rf(arches: Array, arch: float, sill: float, sh: float) -> Callable:
	return func(p: Vector2) -> float:
		for a: Vector2 in arches:
			if p.distance_to(a) < arch + 0.003:
				return 0.03
		return lerpf(0.04, sh, smoothstep(sill, sill + 0.3, p.y))


# The colours along an outline: dark wheel wells and underside, the paint everywhere else.
static func _cf(arches: Array, arch: float, sill: float, col: Color) -> Callable:
	return func(mid: Vector2, nrm: Vector2) -> Color:
		for a: Vector2 in arches:
			if mid.distance_to(a) < arch + 0.003:
				return WELL
		if mid.y < sill + 0.02 and nrm.y < -0.5:
			return UNDER
		return col


# A grab rail: a chrome tube from p0 to p1 standing `out` off the panel on two stubs.
static func _handrail(st: SurfaceTool, p0: Vector3, p1: Vector3, out: Vector3) -> void:
	_tb(st, [p0 + out, p1 + out], 0.018, CHROME, 8)
	for p: Vector3 in [p0.lerp(p1, 0.08), p0.lerp(p1, 0.92)]:
		_tb(st, [p, p + out], 0.014, CHROME, 6, false)


# A roll-up shutter door on a flat panel: a dark frame, ribbed aluminium slats, a bottom rail with a handle.
static func _shutter(b: Dictionary, fr: Array, rc: Rect2) -> void:
	_poly(b["matte"], fr, _rrect(rc.get_center(), rc.size + Vector2(0.06, 0.06), 0.02), 0.0012, Color(0.15, 0.15, 0.17))
	var n: Vector3 = fr[3]
	var uy: Vector3 = (fr[2] as Vector3).normalized()
	var rail := 0.09
	var count := maxi(3, int(round((rc.size.y - rail) / 0.075)))
	var slat := (rc.size.y - rail) / count
	var x0 := rc.position.x
	var x1 := rc.end.x
	for i in count:
		var ya := rc.position.y + rail + slat * i
		var ym := ya + slat * 0.5
		var yb := ya + slat
		var lo := (n * slat * 0.5 - uy * 0.007).normalized()
		var hi := (n * slat * 0.5 + uy * 0.007).normalized()
		_fq(b["trim"], _at(fr, Vector2(x0, ya), 0.002), _at(fr, Vector2(x1, ya), 0.002), _at(fr, Vector2(x1, ym), 0.009), _at(fr, Vector2(x0, ym), 0.009), lo, ALU)
		_fq(b["trim"], _at(fr, Vector2(x0, ym), 0.009), _at(fr, Vector2(x1, ym), 0.009), _at(fr, Vector2(x1, yb), 0.002), _at(fr, Vector2(x0, yb), 0.002), hi, ALU.lightened(0.06))
	var bas := Basis((fr[1] as Vector3).normalized(), uy, n)
	_sb(b["trim"], _at(fr, Vector2(rc.get_center().x, rc.position.y + rail * 0.5), 0.01), Vector3(rc.size.x, rail - 0.01, 0.03), 0.01, CHROME, bas, 1)
	_sb(b["matte"], _at(fr, Vector2(rc.get_center().x, rc.position.y + rail * 0.5), 0.03), Vector3(0.2, 0.03, 0.03), 0.01, DARK, bas, 1)


# A pressure gauge on a panel facing n: a chrome bezel, a white face, a red needle.
static func _gauge(b: Dictionary, c: Vector3, n: Vector3, r: float, turn: float) -> void:
	_spin(b["trim"], c, n, [Vector2(r * 1.18, 0.0), Vector2(r * 1.18, 0.02), Vector2(r, 0.028)], 16, CHROME)
	_spin(b["matte"], c, n, [Vector2(r, 0.022), Vector2(0.0, 0.022)], 16, Color(0.95, 0.95, 0.92))
	var bas := Basis(n, turn)
	_bx(b["matte"], c + n * 0.025 + bas * Vector3(0, r * 0.32, 0), Vector3(0.006, r * 0.7, 0.012).abs(), Color(0.85, 0.1, 0.08), bas)


# ---- pickup: lifted, chunky, a tall cab and an open bed
static func _pickup(root: Node3D, id: String) -> void:
	_place(root, _built(id, func() -> Array: return _pickup_meshes()))
	_put_plate(root, id)


static func _pickup_meshes() -> Array:
	var b := _buckets()
	var paint := _paint(Color(0.3, 0.55, 0.27))
	var hw := 1.0
	# (Sara, Nov 29: "looks squashed front to back. The cab should be about twice as long": a crew cab now, four
	# doors, 2.4 m where it was 1.5, and the truck that much longer)
	# (Ted, Dec 1: "still weird looking to me, can we just remove the backseat/door completely, one side window (on
	# each side lol), and just make the bed of the truck a little longer, keeping the cab the size it is right now?")
	var L := 6.2
	var zf := L * 0.5
	var zr := -zf
	var wr := 0.5
	var ww := 0.36
	var arch := wr + 0.1
	var sill := 0.62
	var belt := 1.3
	var H := 2.2
	var ax_f := zf - 0.92
	var ax_r := zr + 1.02
	var z_ws := zf - 1.2
	var z_cb := z_ws - 2.4   # the back of the cab
	var sh := 0.13
	var tub0 := zr + 0.16
	var tub1 := z_cb - 0.03
	var arches := [Vector2(ax_r, wr), Vector2(ax_f, wr)]
	var pts: Array = [[Vector2(zr, sill), 0.08]]
	pts.append_array(_arch_pts(ax_r, wr, arch, sill))
	pts.append_array(_arch_pts(ax_f, wr, arch, sill))
	pts.append_array([[Vector2(zf, sill), 0.08], [Vector2(zf, belt - 0.1), 0.24], [Vector2(z_ws, belt), 0.5], [Vector2(zr, belt), 0.2]])
	var low := _slab(b["body"], _cut_z(_cut_z(_round(pts), tub0), tub1), hw, sh, paint,
			{"rf": _rf(arches, arch, sill, sh), "cf": _cf(arches, arch, sill, paint), "open": [tub0, tub1, 0.86, 0.02]})
	var ch := H - belt
	var rake_f := 0.42
	var rake_b := 0.05
	var kf := rake_f / ch
	var kb := rake_b / ch
	var lean := 0.1 / ch
	var cab_hw := hw - 0.05
	var cab := _slab(b["body"], _round([[Vector2(z_cb - kb * 0.22, belt - 0.22), 0.0], [Vector2(z_ws + kf * 0.22, belt - 0.22), 0.0], [Vector2(z_ws - rake_f, H), 0.24],
			[Vector2(z_cb + rake_b, H), 0.2]]), cab_hw, 0.12, paint, {"lean": lean, "yref": belt})
	var yb := belt + 0.045
	var yt := H - 0.18
	var fzb := z_ws - kf * (yb - belt) - 0.2
	var fzt := z_ws - kf * (yt - belt) - 0.2
	var rzb := z_cb + 0.17
	var seam := paint.darkened(0.5)
	var d_f := ax_f - arch - 0.07
	var zb := lerpf(d_f, z_cb + 0.06, 0.72)   # the back of the one door
	for s: float in [-1.0, 1.0]:
		var fr := _side(cab, s)
		_window(b, fr, [[Vector2(zb + 0.05, yb), 0.05], [Vector2(fzb, yb), 0.03], [Vector2(fzt, yt), 0.09], [Vector2(zb + 0.05, yt), 0.08]])
		_mirror(b, Vector3(s * (cab_hw - lean * 0.1), belt + 0.12, fzb + 0.07), s, paint, 1.3)
		var lf := _side(low, s)
		for z: float in [d_f, zb]:
			_stroke(b["marks"], lf, [Vector2(z, sill + 0.08), Vector2(z, belt - sh)], 0.012, 0.002, seam)
			_shoulder_seam(b["marks"], s, hw, sh, belt, z, 0.012, seam)
		_stroke(b["marks"], lf, [Vector2(zb, sill + 0.08), Vector2(d_f, sill + 0.08)], 0.012, 0.002, seam)
		for hz: float in [zb + 0.17]:
			_sb(b["trim"], Vector3(s * (hw + 0.012), belt - 0.24, hz), Vector3(0.03, 0.045, 0.17), 0.012, CHROME, Basis(), 1)
		_sb(b["trim"], Vector3(s * (hw + 0.05), sill - 0.03, (ax_f + ax_r) * 0.5), Vector3(0.2, 0.055, ax_f - ax_r - 2.0 * arch - 0.16), 0.02, GREY)   # running board
		for az: float in [ax_r, ax_f]:
			_wheel(b["tyres"], Vector3(s * (hw - 0.02 - ww * 0.5), wr, az), wr, ww, s)
			_arch_lip(b["matte"], az, wr, arch, hw, s, Color(0.17, 0.17, 0.19), sill, 0.13, 0.085)   # dark flares
			_well(b["matte"], az, wr, arch, hw - WELL_DEPTH, s, sill)
		_lamp(b, "heads", Vector3(s * 0.72, 0.94, zf - 0.012), Z, 0.12)
		_sb(b["matte"], Vector3(s * 0.74, sill + 0.07, zf + 0.066), Vector3(0.18, 0.07, 0.02), 0.01, AMBER, Basis(), 1)
		_lamp(b, "tails", Vector3(s * 0.84, 0.86, zr + 0.012), -Z, 0.07)
		_sb(b["matte"], Vector3(s * 0.45, sill - 0.08, zf + 0.06), Vector3(0.07, 0.1, 0.12), 0.02, DARK, Basis(), 1)   # tow hooks
	var ls := sqrt(ch * ch + rake_f * rake_f)
	var ws := [Vector3(0, belt, z_ws), X, Vector3(0, ch, -rake_f).normalized(), Vector3(0, rake_f, ch).normalized()]
	var t1 := ls - 0.2
	_window(b, ws, [[Vector2(-(cab_hw - 0.15), 0.06), 0.05], [Vector2(cab_hw - 0.15, 0.06), 0.05], [Vector2(cab_hw - 0.15 - lean * t1 * ch / ls, t1), 0.08],
			[Vector2(-(cab_hw - 0.15 - lean * t1 * ch / ls), t1), 0.08]])
	_stroke(b["matte"], ws, [Vector2(-0.1, 0.09), Vector2(0.45, 0.26)], 0.022, 0.007, DARK)
	_stroke(b["matte"], ws, [Vector2(-0.66, 0.09), Vector2(-0.1, 0.26)], 0.022, 0.007, DARK)
	var rw := [Vector3(0, belt, z_cb), X, Vector3(0, ch, rake_b).normalized(), Vector3(0, rake_b, -ch).normalized()]
	_window(b, rw, [[Vector2(-0.6, 0.08), 0.05], [Vector2(0.6, 0.08), 0.05], [Vector2(0.56, ch - 0.24), 0.07], [Vector2(-0.56, ch - 0.24), 0.07]])
	var bdir := Vector3(0, -0.1, zf - z_ws).normalized()
	var bon := [Vector3(0, belt, z_ws), X, bdir, Vector3(0, zf - z_ws, 0.1).normalized()]
	_stroke(b["marks"], bon, [Vector2(-hw + 0.2, 0.07), Vector2(-hw + 0.2, 0.9), Vector2(hw - 0.2, 0.9), Vector2(hw - 0.2, 0.07)], 0.012, 0.002, seam)
	_bumper(b, zf, 1.0, hw + 0.02, sill + 0.06, GREY, 0.22)
	_plate(b, Vector3(0, sill + 0.06, zf + 0.078), 1.0, "HH 4X4")
	_grille(b, Vector3(0, 0.94, zf - 0.012), 0.92, 0.28, 5)
	_bumper(b, zr, -1.0, hw + 0.02, sill + 0.06, GREY, 0.22)
	_plate(b, Vector3(0, sill + 0.06, zr - 0.078), -1.0, "HH 4X4")
	var back := [Vector3(0, 0, zr), -X, Y, -Z]
	_stroke(b["marks"], back, [Vector2(-0.7, 0.8), Vector2(0.7, 0.8), Vector2(0.7, 1.12), Vector2(-0.7, 1.12)], 0.012, 0.002, seam, true)
	_sb(b["trim"], Vector3(0, 1.04, zr - 0.012), Vector3(0.22, 0.05, 0.03), 0.012, CHROME, Basis(), 1)
	_bx(b["matte"], Vector3(0, sill - 0.07, 0.0), Vector3(hw * 2.0 - 0.56, 0.2, L - 0.8), UNDER)   # chassis
	for az: float in [ax_r, ax_f]:
		_tb(b["matte"], [Vector3(-hw + 0.3, wr, az), Vector3(hw - 0.3, wr, az)], 0.07, DARK, 8, false)
	_bed_liner(b, hw - sh - 0.02, tub0, tub1, 0.86, belt, ax_r, wr, hw - 0.02 - ww)
	# a roll bar behind the cab
	var rz := z_cb - 0.3
	_tb(b["trim"], [Vector3(-0.8, belt - 0.05, rz), Vector3(-0.8, 1.88, rz), Vector3(-0.72, 1.97, rz), Vector3(0.72, 1.97, rz), Vector3(0.8, 1.88, rz), Vector3(0.8, belt - 0.05, rz)],
			0.04, CHROME, 10)
	_tb(b["trim"], [Vector3(-0.5, sill - 0.05, zr + 0.4), Vector3(-0.5, sill - 0.05, zr - 0.1)], 0.04, CHROME, 10)
	return _finish(b)


# The pickup's bed lined (Sara, Dec 13: "it is just shiny metal like the body and you can see the tires. There need to
# at least be tire covers and some sort of bed lining"): a rough black spray-on liner over the floor (ribbed), both
# sides, the front wall and the tailgate's inside, and a wheel tub over each back wheel. Inside the bed only: xin is
# the bed's inner wall, z0 / z1 its tailgate and front wall, fy the painted floor, top the rail, (az, wr) the back
# axle, wx the inside of the back tyres. Every liner panel stands off the paint by 4 mm or more (no flicker).
const LINER := Color(0.085, 0.085, 0.09)


static func _bed_liner(b: Dictionary, xin: float, z0: float, z1: float, fy: float, top: float, az: float, wr: float, wx: float) -> void:
	var st: SurfaceTool = b["matte"]
	var y0 := fy + 0.004             # (the liner's underside, just off the painted floor)
	var yf := y0 + 0.012             # the lined floor
	var yt := top - 0.07             # the walls are lined up to just under the rail
	var xi := xin - 0.016            # the side liners' inner faces
	var zm := (z0 + z1) * 0.5
	_bx(st, Vector3(0, (y0 + yf) * 0.5, zm), Vector3(xi * 2.0, yf - y0, z1 - z0 - 0.032), LINER)
	for s: float in [-1.0, 1.0]:
		_bx(st, Vector3(s * (xin - 0.01), (y0 + yt) * 0.5, zm), Vector3(0.012, yt - y0, z1 - z0 - 0.008), LINER)
	for zz: float in [z0 + 0.01, z1 - 0.01]:
		_bx(st, Vector3(0, (y0 + yt) * 0.5, zz), Vector3(xi * 2.0, yt - y0, 0.012), LINER)
	# ribs down the floor, between the tubs
	var rib := LINER.lightened(0.05)
	for i in 7:
		_bx(st, Vector3((i - 3) * 0.12, yf + 0.004, zm), Vector3(0.04, 0.012, z1 - z0 - 0.09), rib)
	# the tailgate's inside: two pressed ribs and the latch handle's dish
	for yy: float in [fy + 0.17, fy + 0.3]:
		_bx(st, Vector3(0, yy, z0 + 0.019), Vector3(xi * 1.5, 0.028, 0.008), rib)
	_bx(st, Vector3(0, yt - 0.06, z0 + 0.018), Vector3(0.24, 0.06, 0.006), DARK)
	# wheel tubs: a half-round hump over each back wheel, from the side liner in past the tyre
	var R := wr + 0.16
	var yb := yf - 0.002
	var a0 := asin(clampf((yb - wr) / R, -1.0, 1.0))
	var n := 14
	for s: float in [-1.0, 1.0]:
		var x_out := s * (xin - 0.01)
		var x_in := s * (wx - 0.07)
		var arc := []
		for k in n + 1:
			var a := lerpf(a0, PI - a0, float(k) / n)
			arc.append([Vector2(az + R * cos(a), wr + R * sin(a)), Vector3(0, sin(a), cos(a))])
		for k in n:
			var p: Vector2 = arc[k][0]
			var q: Vector2 = arc[k + 1][0]
			var np_: Vector3 = arc[k][1]
			var nq: Vector3 = arc[k + 1][1]
			_q(st, Vector3(x_in, p.y, p.x), Vector3(x_out, p.y, p.x), Vector3(x_out, q.y, q.x), Vector3(x_in, q.y, q.x), np_, np_, nq, nq, LINER)
			_t(st, Vector3(x_in, yb, az), Vector3(x_in, p.y, p.x), Vector3(x_in, q.y, q.x), Vector3(-s, 0, 0), Vector3(-s, 0, 0), Vector3(-s, 0, 0), LINER)


# ---- ambulance: a van nose and cab, a tall box behind; the red stripe runs under the glass line
static func _ambulance(root: Node3D, id: String) -> void:
	_place(root, _built(id, func() -> Array: return _ambulance_meshes()), Color(1.0, 1.0, 1.0))   # (Sara, Nov 29: "there should be a red and a white")
	_put_plate(root, id)


static func _ambulance_meshes() -> Array:
	var b := _buckets()
	var paint := _paint(Color(0.95, 0.95, 0.94))
	var redc := ink_on(paint, INKS["city/car_ambulance"])   # (red as it comes)
	var hw := 1.05
	var hwb := 1.12
	var L := 5.1
	var zf := L * 0.5
	var zr := -zf
	var wr := 0.42
	var ww := 0.3
	var arch := wr + 0.09
	var sill := 0.45
	var belt := 1.3
	var roof := 2.15
	var top := 2.75
	var ax_f := zf - 0.85
	var ax_r := zr + 1.3
	var z_ws := zf - 0.78
	var z_bf := z_ws - 1.25   # the front of the box
	var sh := 0.12
	var seam := paint.darkened(0.45)
	# the nose and the cab
	var fa := [Vector2(ax_f, wr)]
	var pts: Array = [[Vector2(z_bf - 0.15, sill), 0.0]]
	pts.append_array(_arch_pts(ax_f, wr, arch, sill))
	pts.append_array([[Vector2(zf, sill), 0.1], [Vector2(zf, belt - 0.14), 0.24], [Vector2(z_ws, belt), 0.5], [Vector2(z_bf - 0.15, belt), 0.0]])
	var low := _slab(b["body"], _round(pts), hw, sh, paint, {"rf": _rf(fa, arch, sill, sh), "cf": _cf(fa, arch, sill, paint)})
	var ch := roof - belt
	var rake_f := 0.5
	var kf := rake_f / ch
	var lean := 0.1 / ch
	var cab_hw := hw - 0.05
	var cab := _slab(b["body"], _round([[Vector2(z_bf - 0.15, belt - 0.22), 0.0], [Vector2(z_ws + kf * 0.22, belt - 0.22), 0.0], [Vector2(z_ws - rake_f, roof), 0.22],
			[Vector2(z_bf - 0.15, roof), 0.0]]), cab_hw, 0.12, paint, {"lean": lean, "yref": belt})
	# the box
	var ra := [Vector2(ax_r, wr)]
	var box_sill := 0.52
	var bp: Array = [[Vector2(zr, box_sill), 0.06]]
	bp.append_array(_arch_pts(ax_r, wr, arch, box_sill))
	bp.append_array([[Vector2(z_bf, box_sill), 0.06], [Vector2(z_bf, top), 0.16], [Vector2(zr, top), 0.16]])
	var box := _slab(b["body"], _round(bp), hwb, 0.1, paint, {"rf": _rf(ra, arch, box_sill, 0.1), "cf": _cf(ra, arch, box_sill, paint)})
	# glass
	var yb := belt + 0.045
	var yt := roof - 0.18
	var fzb := z_ws - kf * (yb - belt) - 0.2
	var fzt := z_ws - kf * (yt - belt) - 0.2
	for s: float in [-1.0, 1.0]:
		var fr := _side(cab, s)
		_window(b, fr, [[Vector2(z_bf + 0.12, yb), 0.03], [Vector2(fzb, yb), 0.03], [Vector2(fzt, yt), 0.09], [Vector2(z_bf + 0.12, yt), 0.05]])
		_mirror(b, Vector3(s * (cab_hw - lean * 0.1), belt + 0.12, fzb + 0.07), s, paint, 1.3)
	var ls := sqrt(ch * ch + rake_f * rake_f)
	var ws := [Vector3(0, belt, z_ws), X, Vector3(0, ch, -rake_f).normalized(), Vector3(0, rake_f, ch).normalized()]
	var t1 := ls - 0.2
	_window(b, ws, [[Vector2(-(cab_hw - 0.15), 0.06), 0.05], [Vector2(cab_hw - 0.15, 0.06), 0.05], [Vector2(cab_hw - 0.15 - lean * t1 * ch / ls, t1), 0.08],
			[Vector2(-(cab_hw - 0.15 - lean * t1 * ch / ls), t1), 0.08]])
	_stroke(b["matte"], ws, [Vector2(-0.1, 0.09), Vector2(0.45, 0.26)], 0.022, 0.007, DARK)
	_stroke(b["matte"], ws, [Vector2(-0.68, 0.09), Vector2(-0.1, 0.26)], 0.022, 0.007, DARK)
	# markings, painted on: the stripe runs below the glass line (the windows start at 1.345) and stops cleanly
	# at the arches; a cross on each side of the box, on the bonnet and on the back doors
	var s0 := 1.02
	var s1 := 1.16
	for s: float in [-1.0, 1.0]:
		var bf := _side(box, s)
		_clipped(b["marks"], bf, box, [_box2(zr - 1.0, s0, z_bf + 1.0, s1)], 0.0015, redc)
		_poly(b["marks"], bf, _plus(Vector2((zr + z_bf) * 0.5 - 0.1, 2.02), 0.7), 0.0015, redc)
		var lf := _side(low, s)
		_clipped(b["marks"], lf, low, [_box2(z_bf, s0, zf + 1.0, s1)], 0.0015, redc)
		# the cab door, its handle; the lockers along the box
		var d0 := z_bf + 0.05
		var d1 := z_ws - 0.12
		_stroke(b["marks"], lf, [Vector2(d0, sill + 0.08), Vector2(d0, belt - sh)], 0.012, 0.0026, seam)
		_stroke(b["marks"], lf, [Vector2(d1, 1.0), Vector2(d1, belt - sh)], 0.012, 0.0026, seam)
		_shoulder_seam(b["marks"], s, hw, sh, belt, d1, 0.012, seam)
		_sb(b["trim"], Vector3(s * (hw + 0.012), belt - 0.07, d0 + 0.2), Vector3(0.03, 0.045, 0.17), 0.012, CHROME, Basis(), 1)
		# (the locker behind the wheel: all four sides. Sara, Nov 29: "it's missing the top line")
		_stroke(b["marks"], bf, [Vector2(zr + 0.2, 1.36), Vector2(zr + 0.2, 0.68), Vector2(ax_r - arch - 0.12, 0.68), Vector2(ax_r - arch - 0.12, 1.36)], 0.012, 0.0026, seam, true)
		_sb(b["trim"], Vector3(s * (hwb + 0.012), 1.25, zr + 0.34), Vector3(0.03, 0.045, 0.14), 0.012, CHROME, Basis(), 1)
		_stroke(b["marks"], bf, [Vector2(z_bf - 0.95, 2.45), Vector2(z_bf - 0.95, 0.68), Vector2(z_bf - 0.14, 0.68), Vector2(z_bf - 0.14, 2.45)], 0.012, 0.0026, seam, true)
		_sb(b["trim"], Vector3(s * (hwb + 0.012), 1.32, z_bf - 0.82), Vector3(0.03, 0.17, 0.045), 0.012, CHROME, Basis(), 1)
		_wheel(b["tyres"], Vector3(s * (hw - 0.02 - ww * 0.5), wr, ax_f), wr, ww, s)
		_arch_lip(b["marks"], ax_f, wr, arch, hw, s, paint.darkened(0.08), sill)
		_well(b["matte"], ax_f, wr, arch, hw - WELL_DEPTH, s, sill)
		_wheel(b["tyres"], Vector3(s * (hwb - 0.02 - ww * 0.5), wr, ax_r), wr, ww, s)
		_arch_lip(b["marks"], ax_r, wr, arch, hwb, s, paint.darkened(0.08), box_sill)
		_well(b["matte"], ax_r, wr, arch, hwb - WELL_DEPTH, s, box_sill)
		_lamp(b, "heads", Vector3(s * 0.74, 0.84, zf - 0.012), Z, 0.115)
		_sb(b["matte"], Vector3(s * 0.76, sill + 0.13, zf + 0.066), Vector3(0.18, 0.07, 0.02), 0.01, AMBER, Basis(), 1)
		_lamp(b, "tails", Vector3(s * 0.9, 0.82, zr + 0.012), -Z, 0.08)
		_spin(b["matte"], Vector3(s * 0.9, 1.0, zr), -Z, [Vector2(0.05, 0.0), Vector2(0.05, 0.015), Vector2(0.0, 0.02)], 12, AMBER)
		_beacon(b, "red" if s < 0.0 else "blue", Vector3(s * 0.82, top, zr + 0.3), 0.075)
	var bdir := Vector3(0, -0.14, zf - z_ws).normalized()
	var bon := [Vector3(0, belt, z_ws), X, -bdir, Vector3(0, zf - z_ws, 0.14).normalized()]
	_poly(b["marks"], bon, _plus(Vector2(0, -0.26), 0.3), 0.002, redc)
	var back := [Vector3(0, 0, zr), -X, Y, -Z]
	_poly(b["marks"], back, _box2(-(hwb - 0.11), s0, hwb - 0.11, s1), 0.0015, redc)
	_stroke(b["marks"], back, [Vector2(0, 0.66), Vector2(0, 2.56)], 0.012, 0.0026, seam)
	_stroke(b["marks"], back, [Vector2(-0.92, 0.66), Vector2(0.92, 0.66), Vector2(0.92, 2.56), Vector2(-0.92, 2.56)], 0.012, 0.0026, seam, true)
	for sx: float in [-0.47, 0.47]:
		_window(b, back, [[Vector2(sx - 0.3, 1.9), 0.06], [Vector2(sx + 0.3, 1.9), 0.06], [Vector2(sx + 0.3, 2.4), 0.06], [Vector2(sx - 0.3, 2.4), 0.06]])
		_poly(b["marks"], back, _plus(Vector2(sx, 1.52), 0.36), 0.0015, redc)
		_sb(b["trim"], Vector3(sx * 0.2, 1.25, zr - 0.012), Vector3(0.045, 0.2, 0.03), 0.012, CHROME, Basis(), 1)
	# nose and tail fittings
	_bumper(b, zf, 1.0, hw, sill + 0.13)
	_plate(b, Vector3(0, sill + 0.13, zf + 0.078), 1.0, PLATES["city/car_ambulance"])
	_grille(b, Vector3(0, 0.82, zf - 0.012), 0.74, 0.22)
	_sb(b["trim"], Vector3(0, 0.5, zr - 0.1), Vector3(hwb * 2.0 - 0.1, 0.1, 0.34), 0.03, GREY)   # the step at the back
	_plate(b, Vector3(0, 0.82, zr - 0.009), -1.0, PLATES["city/car_ambulance"])
	# on the roofs: the light bar standing on the cab, a vent and marker lamps on the box
	_lightbar(b, Vector3(0, roof, z_bf + 0.3), 1.2)
	_sb(b["marks"], Vector3(0, top + 0.03, -0.6), Vector3(0.7, 0.12, 0.8), 0.04, paint.darkened(0.06))
	for k in 5:
		_sb(b["matte"], Vector3(-0.6 + k * 0.3, top - 0.22, z_bf + 0.004), Vector3(0.1, 0.045, 0.02), 0.01, AMBER, Basis(), 1)
	for az: float in [ax_r, ax_f]:
		_tb(b["matte"], [Vector3(-hw + 0.3, wr, az), Vector3(hw - 0.3, wr, az)], 0.06, DARK, 8, false)
	return _finish(b)


# ---- fire truck: a tall cab-over, a pump panel, lockers with roll-up shutters, an open bay with the hose reel,
# a ladder on its turntable and rests, a second ladder hung along one side and the suction hose along the other
static func _firetruck(root: Node3D, id: String) -> void:
	_place(root, _built(id, func() -> Array: return _firetruck_meshes()))
	_put_plate(root, id)


static func _firetruck_meshes() -> Array:
	var b := _buckets()
	var paint := _paint(Color(0.8, 0.1, 0.08))
	var gold := ink_on(paint, INKS["city/car_firetruck"])   # (gold as it comes)
	var hose := Color(0.9, 0.82, 0.56)
	var hw := 1.2
	var L := 6.86
	var zf := L * 0.5
	var zr := -zf
	var wr := 0.52
	var ww := 0.34
	var arch := wr + 0.1
	var sill := 0.6
	var roof := 2.85
	var top := 2.55
	var ax_f := zf - 1.25
	var ax_r := zr + 1.55
	var z_cb := zf - 2.25   # the back of the cab
	var sh := 0.13
	var seam := paint.darkened(0.5)
	# ---- the cab
	var fa := [Vector2(ax_f, wr)]
	var cp: Array = [[Vector2(z_cb, sill), 0.06]]
	cp.append_array(_arch_pts(ax_f, wr, arch, sill))
	cp.append_array([[Vector2(zf, sill), 0.1], [Vector2(zf, 1.75), 0.0], [Vector2(zf - 0.2, roof), 0.28], [Vector2(z_cb, roof), 0.2]])
	var cab := _slab(b["body"], _round(cp), hw, sh, paint, {"rf": _rf(fa, arch, sill, sh), "cf": _cf(fa, arch, sill, paint)})
	var ws := [Vector3(0, 1.75, zf), X, Vector3(0, 1.1, -0.2).normalized(), Vector3(0, 0.2, 1.1).normalized()]
	for s: float in [-1.0, 1.0]:
		_window(b, ws, [[Vector2(s * 0.03, 0.1), 0.04], [Vector2(s * 1.02, 0.1), 0.06], [Vector2(s * 1.02, 0.84), 0.1], [Vector2(s * 0.03, 0.84), 0.04]])
		_stroke(b["matte"], ws, [Vector2(s * 0.5, 0.12), Vector2(s * 0.5 + 0.38, 0.4)], 0.024, 0.007, DARK)
	var front := [Vector3(0, 0, zf), X, Y, Z]
	_poly(b["marks"], front, _box2(-1.06, 1.62, 1.06, 1.7), 0.0015, gold)
	for s: float in [-1.0, 1.0]:
		var fr := _side(cab, s)
		_window(b, fr, [[Vector2(zf - 1.34, 1.8), 0.04], [Vector2(zf - 0.22, 1.8), 0.04], [Vector2(zf - 0.37, 2.62), 0.1], [Vector2(zf - 1.34, 2.62), 0.04]])
		_window(b, fr, [[Vector2(z_cb + 0.2, 1.8), 0.04], [Vector2(zf - 1.5, 1.8), 0.04], [Vector2(zf - 1.5, 2.62), 0.04], [Vector2(z_cb + 0.2, 2.62), 0.08]])
		_clipped(b["marks"], fr, cab, [_box2(z_cb - 1.0, 1.62, zf + 1.0, 1.7)], 0.0015, gold)
		_stroke(b["marks"], fr, [Vector2(zf - 0.17, sill + 0.1), Vector2(zf - 0.17, 1.75), Vector2(zf - 0.36, 2.7)], 0.012, 0.0026, seam)
		_stroke(b["marks"], fr, [Vector2(zf - 1.42, 1.24), Vector2(zf - 1.42, 2.7)], 0.012, 0.0026, seam)
		_stroke(b["marks"], fr, [Vector2(z_cb + 0.1, sill + 0.1), Vector2(z_cb + 0.1, 2.7)], 0.012, 0.0026, seam)
		_text(b["marks"], _side(cab, s, s > 0.0), Vector2((zf - 0.8) * (-1.0 if s > 0.0 else 1.0), 1.45), "FIRE DEPT", 0.12, 0.0026, gold)
		_sb(b["trim"], Vector3(s * (hw + 0.012), 1.58, zf - 1.3), Vector3(0.03, 0.045, 0.17), 0.012, CHROME, Basis(), 1)
		_sb(b["trim"], Vector3(s * (hw + 0.012), 1.58, z_cb + 0.24), Vector3(0.03, 0.045, 0.17), 0.012, CHROME, Basis(), 1)
		_handrail(b["trim"], Vector3(s * hw, 1.8, zf - 1.42), Vector3(s * hw, 2.55, zf - 1.42), Vector3(s * 0.06, 0, 0))
		_sb(b["trim"], Vector3(s * (hw - 0.02), sill - 0.04, zf - 0.33), Vector3(0.28, 0.06, 0.5), 0.02, ALU)     # steps
		_sb(b["trim"], Vector3(s * (hw - 0.02), sill - 0.04, z_cb + 0.26), Vector3(0.28, 0.06, 0.44), 0.02, ALU)
		# mirrors on arms
		_tb(b["trim"], [Vector3(s * (hw - 0.02), 2.48, zf - 0.3), Vector3(s * (hw + 0.24), 2.5, zf - 0.12), Vector3(s * (hw + 0.24), 2.04, zf - 0.12)], 0.016, CHROME, 6)
		_sb(b["matte"], Vector3(s * (hw + 0.25), 2.24, zf - 0.12), Vector3(0.07, 0.38, 0.2), 0.025, DARK, Basis(), 1)
		_bx(b["trim"], Vector3(s * (hw + 0.25), 2.24, zf - 0.222), Vector3(0.05, 0.33, 0.004), CHROME.lightened(0.3))
		# lamp pods: a headlamp over the bumper, an amber indicator above it
		_sb(b["trim"], Vector3(s * 0.86, 1.3, zf - 0.03), Vector3(0.36, 0.56, 0.07), 0.08, CHROME.darkened(0.12))
		_lamp(b, "heads", Vector3(s * 0.86, 1.2, zf + 0.0), Z, 0.12, 0.03)
		_spin(b["matte"], Vector3(s * 0.86, 1.45, zf + 0.005), Z, [Vector2(0.07, 0.0), Vector2(0.07, 0.02), Vector2(0.0, 0.03)], 14, AMBER)
		# air horns on the roof
		_spin(b["trim"], Vector3(s * 0.8, roof + 0.07, zf - 1.5), Z, [Vector2(0.022, 0.0), Vector2(0.026, 0.3), Vector2(0.065, 0.44), Vector2(0.05, 0.44), Vector2(0.0, 0.3)], 12, CHROME)
		_sb(b["matte"], Vector3(s * 0.8, roof + 0.02, zf - 1.35), Vector3(0.05, 0.08, 0.05), 0.012, DARK, Basis(), 1)
		_wheel(b["tyres"], Vector3(s * (hw - 0.03 - ww * 0.5), wr, ax_f), wr, ww, s)
		_arch_lip(b["marks"], ax_f, wr, arch, hw, s, paint.darkened(0.1), sill, 0.09, 0.04)
		_well(b["matte"], ax_f, wr, arch, hw - WELL_DEPTH, s, sill)
	_sb(b["trim"], Vector3(0, 0.76, zf + 0.04), Vector3(hw * 2.0 + 0.08, 0.3, 0.3), 0.08, CHROME)   # the chrome bumper
	_plate(b, Vector3(0, 0.76, zf + 0.198), 1.0, PLATES["city/car_firetruck"])
	_grille(b, Vector3(0, 1.28, zf - 0.012), 0.94, 0.5, 7)
	_lightbar(b, Vector3(0, roof, zf - 0.8), 1.6)
	# ---- the body: lockers either side of the rear axle, an open bay on the right
	var ra := [Vector2(ax_r, wr)]
	var bs := sill + 0.05
	var bp: Array = [[Vector2(zr, bs), 0.06]]
	bp.append_array(_arch_pts(ax_r, wr, arch, bs))
	bp.append_array([[Vector2(z_cb, bs), 0.04], [Vector2(z_cb, top), 0.14], [Vector2(zr, top), 0.2]])
	var pz := z_cb - 0.385   # the middle of the pump panel
	var bay := Rect2(ax_r + arch + 0.12, 1.0, z_cb - 0.8 - (ax_r + arch + 0.12), 1.0)
	var body := _slab(b["body"], _round(bp), hw, 0.1, paint, {"rf": _rf(ra, arch, bs, 0.1), "cf": _cf(ra, arch, bs, paint), "holes_r": [bay], "hole_depth": 0.5,
			"hole_col": Color(0.42, 0.43, 0.45)})
	for s: float in [-1.0, 1.0]:
		var fr := _side(body, s)
		_shutter(b, fr, Rect2(ax_r - arch + 0.02, 1.36, 2.0 * arch - 0.04, 0.62))
		_shutter(b, fr, Rect2(zr + 0.25, 0.82, ax_r - arch - 0.1 - (zr + 0.25), 1.16))
		if s < 0.0:
			_shutter(b, fr, Rect2(bay.position.x, 0.82, bay.size.x * 0.5 - 0.03, 1.16))
			_shutter(b, fr, Rect2(bay.position.x + bay.size.x * 0.5 + 0.03, 0.82, bay.size.x * 0.5 - 0.03, 1.16))
		_clipped(b["marks"], fr, body, [_box2(zr - 1.0, 2.02, z_cb + 1.0, 2.06)], 0.0015, gold)
		# the pump panel: gauges, levers, brass outlets, a big capped intake
		var px := s * (hw + 0.014)
		var out := Vector3(s, 0, 0)
		_sb(b["trim"], Vector3(s * (hw + 0.004), 1.42, pz), Vector3(0.02, 1.16, 0.64), 0.008, ALU, Basis(), 1)
		for gz: float in [pz - 0.155, pz + 0.155]:
			_gauge(b, Vector3(px, 1.82, gz), out, 0.085, 0.6 if gz > pz else -0.9)
			_spin(b["trim"], Vector3(px, 1.14, gz), out, [Vector2(0.095, 0.0), Vector2(0.095, 0.025), Vector2(0.06, 0.025), Vector2(0.06, 0.1), Vector2(0.078, 0.1), Vector2(0.078, 0.15),
					Vector2(0.0, 0.16)], 14, BRASS)
		for k in 3:
			_gauge(b, Vector3(px, 1.62, pz - 0.205 + k * 0.205), out, 0.05, -0.8 + k * 0.9)
		for k in 4:
			var lz := pz - 0.225 + k * 0.15
			_tb(b["trim"], [Vector3(px, 1.42, lz), Vector3(px + s * 0.05, 1.42, lz)], 0.01, CHROME, 6, false)
			_sb(b["matte"], Vector3(px + s * 0.055, 1.42, lz), Vector3(0.03, 0.09, 0.035), 0.01, Color(0.85, 0.1, 0.08) if k % 2 == 0 else DARK, Basis(), 1)
		_spin(b["trim"], Vector3(px, 0.94, pz), out, [Vector2(0.12, 0.0), Vector2(0.12, 0.03), Vector2(0.09, 0.03), Vector2(0.09, 0.1), Vector2(0.105, 0.1), Vector2(0.105, 0.15),
				Vector2(0.0, 0.17)], 16, CHROME)
		# rear axle: two tyres a side, a mud flap behind them, a lip round the arch
		_wheel(b["tyres"], Vector3(s * (hw - 0.03 - ww * 0.5), wr, ax_r), wr, ww, s)
		_wheel(b["tyres"], Vector3(s * (hw - 0.07 - ww * 1.5), wr, ax_r), wr, ww, s)
		_arch_lip(b["marks"], ax_r, wr, arch, hw, s, paint.darkened(0.1), bs, 0.09, 0.04)
		_well(b["matte"], ax_r, wr, arch, hw - 0.8, s, bs)
		_bx(b["matte"], Vector3(s * (hw - 0.36), 0.42, ax_r - arch - 0.05), Vector3(0.66, 0.42, 0.02), DARK)
		_beacon(b, "red" if s < 0.0 else "blue", Vector3(s * 0.98, top, zr + 0.3), 0.075)
	# the open bay: the reel with its wound hose behind a spoked flange, the nozzle hung beside it, two rolled hoses
	var rc := Vector3(0.0, 1.5, bay.position.x + 0.5)
	_spin(b["matte"], Vector3(0.74, rc.y, rc.z), X, [Vector2(0.41, 0.0), Vector2(0.41, 0.3)], 24, func(_i: int, k: int) -> Color: return hose.darkened(0.1 + 0.08 * float(k % 2)))
	_coil(b["matte"], Vector3(1.05, rc.y, rc.z), X, 0.13, 0.41, 7, hose)
	_spin(b["marks"], Vector3(1.07, rc.y, rc.z), X, [Vector2(0.47, 0.0), Vector2(0.47, 0.04), Vector2(0.425, 0.04), Vector2(0.425, 0.0)], 24, paint)
	for k in 4:
		_bx(b["marks"], Vector3(1.09, rc.y, rc.z), Vector3(0.03, 0.88, 0.055), paint, Basis(X, PI * 0.25 * k))
	_spin(b["trim"], Vector3(1.09, rc.y, rc.z), X, [Vector2(0.1, 0.0), Vector2(0.1, 0.035), Vector2(0.0, 0.05)], 14, CHROME)
	_sb(b["matte"], Vector3(0.9, 1.03, rc.z), Vector3(0.36, 0.06, 0.5), 0.02, DARK, Basis(), 1)
	_tb(b["matte"], [Vector3(1.0, rc.y + 0.4, rc.z + 0.05), Vector3(1.04, rc.y + 0.42, rc.z + 0.4), Vector3(1.06, rc.y + 0.3, rc.z + 0.5), Vector3(1.06, rc.y + 0.1, rc.z + 0.52)], 0.035, hose, 8, false)
	_tb(b["trim"], [Vector3(1.06, rc.y + 0.1, rc.z + 0.52), Vector3(1.06, rc.y - 0.02, rc.z + 0.52), Vector3(1.06, rc.y - 0.2, rc.z + 0.52)], [0.04, 0.04, 0.02], BRASS, 10)
	for k in 2:
		var hc := Vector3(0.0, 1.24 + k * 0.46, bay.end.x - 0.26)
		var hcol: Color = hose if k == 0 else Color(0.86, 0.36, 0.2)
		_spin(b["matte"], Vector3(0.84, hc.y, hc.z), X, [Vector2(0.215, 0.0), Vector2(0.215, 0.2)], 20, hcol.darkened(0.15))
		_coil(b["matte"], Vector3(1.04, hc.y, hc.z), X, 0.05, 0.215, 5, hcol, 16)
		_spin(b["trim"], Vector3(1.04, hc.y, hc.z), X, [Vector2(0.05, 0.0), Vector2(0.05, 0.03), Vector2(0.0, 0.035)], 10, BRASS)
	# the suction hose along the right side, in three cradles, a brass coupling at each end
	var sx := hw + 0.11
	var sy := 2.27
	var ribs: Array = [Vector2(0.0, 0.0)]
	var slen := z_cb - 0.3 - (zr + 0.45)
	var rib := 0.1
	for k in int(slen / rib) + 1:
		ribs.append(Vector2(0.08 if k % 2 == 0 else 0.066, k * rib))
	ribs.append(Vector2(0.0, slen))
	_spin(b["matte"], Vector3(sx, sy, zr + 0.45), Z, ribs, 10, Color(0.13, 0.13, 0.14), true)
	for e: float in [-1.0, 1.0]:
		var ez := zr + 0.45 + (slen if e > 0.0 else 0.0)
		_spin(b["trim"], Vector3(sx, sy, ez - e * 0.14), Vector3(0, 0, e), [Vector2(0.098, 0.0), Vector2(0.098, 0.13), Vector2(0.075, 0.16), Vector2(0.0, 0.16)], 12, BRASS)
	for k in 3:
		var cz := zr + 0.9 + k * (slen - 0.9) * 0.5
		_sb(b["trim"], Vector3(hw + 0.07, sy - 0.1, cz), Vector3(0.2, 0.04, 0.09), 0.012, CHROME, Basis(), 1)
		_spin(b["trim"], Vector3(sx, sy, cz - 0.03), Z, [Vector2(0.09, 0.0), Vector2(0.09, 0.06)], 12, CHROME)
	# the side ladder, hung along the left side on three hooks
	_ladder(b["trim"], Vector3(-(hw + 0.07), 2.28, zr + 0.4), Vector3(-(hw + 0.07), 2.28, z_cb - 0.25), Y, 0.16, Vector2(0.045, 0.03), 0.3, ALU)
	for k in 3:
		_sb(b["trim"], Vector3(-(hw + 0.03), 2.28, zr + 0.8 + k * (z_cb - zr - 1.5) * 0.5), Vector3(0.07, 0.44, 0.05), 0.012, CHROME, Basis(), 1)
	# ---- the roof: the big ladder on its turntable and two rests, with truss handrails and a fly section
	var ly := 3.02
	_spin(b["trim"], Vector3(0, top, zr + 0.85), Y, [Vector2(0.44, -0.02), Vector2(0.44, 0.1), Vector2(0.38, 0.15), Vector2(0.0, 0.15)], 24, [GREY.darkened(0.2), GREY, GREY.darkened(0.1)])
	for s: float in [-1.0, 1.0]:
		_sb(b["marks"], Vector3(s * 0.44, top + 0.33, zr + 0.85), Vector3(0.06, 0.4, 0.42), 0.02, paint, Basis(), 1)
		_sb(b["trim"], Vector3(s * 0.42, (top + ly - 0.05) * 0.5, z_cb - 1.0), Vector3(0.06, ly - 0.05 - top, 0.08), 0.015, GREY, Basis(), 1)
		_tb(b["trim"], [Vector3(s * 0.37, ly + 0.3, zr + 0.5), Vector3(s * 0.37, ly + 0.3, zf - 1.3)], 0.02, ALU, 6)
		var prev := Vector3(s * 0.37, ly + 0.05, zr + 0.5)
		var n_str := 11
		for k in n_str:
			var zk := zr + 0.5 + (zf - 1.3 - (zr + 0.5)) * float(k + 1) / n_str
			var nxt := Vector3(s * 0.37, ly + (0.3 if k % 2 == 0 else 0.05), zk)
			_tb(b["trim"], [prev, nxt], 0.012, ALU.darkened(0.1), 5, false)
			prev = nxt
	_sb(b["trim"], Vector3(0, ly - 0.07, z_cb - 1.0), Vector3(0.9, 0.05, 0.08), 0.015, GREY, Basis(), 1)
	_sb(b["trim"], Vector3(0, (roof + ly - 0.05) * 0.5 - 0.005, z_cb + 0.6), Vector3(0.9, ly - 0.05 - roof + 0.03, 0.08), 0.015, GREY, Basis(), 1)
	_ladder(b["trim"], Vector3(0, ly, zr + 0.3), Vector3(0, ly, zf - 1.15), X, 0.37, Vector2(0.05, 0.1), 0.3, ALU)
	_ladder(b["trim"], Vector3(0, ly + 0.11, zr + 0.7), Vector3(0, ly + 0.11, zf - 1.55), X, 0.29, Vector2(0.04, 0.07), 0.3, ALU.darkened(0.08))
	# the deck gun, and a bed of folded hose
	var gun := Vector3(-0.8, top, z_cb - 0.4)
	_spin(b["marks"], gun, Y, [Vector2(0.14, -0.01), Vector2(0.14, 0.05), Vector2(0.075, 0.05), Vector2(0.075, 0.3)], 14, paint)
	_tb(b["marks"], [gun + Vector3(0, 0.28, 0), gun + Vector3(0, 0.43, 0.04), gun + Vector3(0, 0.53, 0.24), gun + Vector3(0, 0.62, 0.7)], [0.075, 0.075, 0.065, 0.05], paint, 10)
	_tb(b["trim"], [gun + Vector3(0, 0.62, 0.7), gun + Vector3(0, 0.655, 0.88)], [0.06, 0.04], CHROME, 10)
	_tb(b["trim"], [gun + Vector3(-0.2, 0.36, 0.0), gun + Vector3(0.2, 0.36, 0.0)], 0.015, CHROME, 6)
	for k in 3:
		_sb(b["matte"], Vector3(0.8, top + 0.03 + k * 0.055, z_cb - 1.6 + k * 0.04), Vector3(0.46, 0.055, 1.7 - k * 0.12), 0.02, hose.darkened(0.06 * k))
	_sb(b["matte"], Vector3(0.8, top + 0.1, z_cb - 1.6), Vector3(0.5, 0.2, 0.06), 0.01, Color(0.75, 0.1, 0.08), Basis(), 1)
	# ---- the back: a shutter over the pump, lamps, a step, grab rails
	var back := [Vector3(0, 0, zr), -X, Y, -Z]
	_shutter(b, back, Rect2(-0.72, 1.05, 1.44, 1.2))
	_sb(b["trim"], Vector3(0, 0.62, zr - 0.07), Vector3(hw * 2.0, 0.07, 0.3), 0.025, ALU)
	_plate(b, Vector3(0, 0.86, zr - 0.009), -1.0, PLATES["city/car_firetruck"])
	for s: float in [-1.0, 1.0]:
		_lamp(b, "tails", Vector3(s * 0.96, 0.95, zr + 0.012), -Z, 0.09)
		_spin(b["matte"], Vector3(s * 0.96, 1.17, zr), -Z, [Vector2(0.06, 0.0), Vector2(0.06, 0.02), Vector2(0.0, 0.03)], 12, AMBER)
		_handrail(b["trim"], Vector3(s * 0.9, 1.2, zr), Vector3(s * 0.9, 2.1, zr), Vector3(0, 0, -0.06))
	# ---- underneath: the chassis, an air tank and a fuel tank between the axles
	_bx(b["matte"], Vector3(0, sill - 0.05, -0.2), Vector3(hw * 2.0 - 0.7, 0.26, L - 1.0), UNDER)
	_spin(b["trim"], Vector3(0.92, 0.5, ax_r + arch + 0.15), Z, [Vector2(0.0, 0.0), Vector2(0.12, 0.01), Vector2(0.17, 0.06), Vector2(0.17, 0.94), Vector2(0.12, 0.99), Vector2(0.0, 1.0)], 14, CHROME, true)
	_sb(b["trim"], Vector3(-0.9, 0.5, ax_r + arch + 0.65), Vector3(0.36, 0.34, 1.0), 0.06, ALU.darkened(0.15))
	for az: float in [ax_r, ax_f]:
		_tb(b["matte"], [Vector3(-hw + 0.4, wr, az), Vector3(hw - 0.4, wr, az)], 0.08, DARK, 8, false)
	return _finish(b)


# ---- bus: yellow below the belt, cream above, a row of big windows, the door ahead of the front axle
# (Dec 7: the same body makes the angel and demon schools' buses; their colours, lettering and everything added on
# are school_buses.gd's, which also draws the school-bus details all three share.)
static func _bus(root: Node3D, id: String) -> void:
	var theme := "angel" if id.ends_with("_angel") else ("demon" if id.ends_with("_demon") else "")
	var parts: Array = _built(id, func() -> Array: return _bus_meshes(theme))
	_put_plate(root, id)
	_place(root, parts.slice(0, BUCKETS.size()))
	if parts.size() > BUCKETS.size():   # (the angel's sparkly relics: their own materials, school_buses.gd `_relics`)
		var mi := MeshInstance3D.new()
		mi.name = "Relics"
		mi.mesh = parts[BUCKETS.size()]
		mi.set_meta("no_collide", true)
		root.add_child(mi)


static func _bus_meshes(theme := "") -> Array:
	var SB = load("res://scripts/school_buses.gd")
	var th: Dictionary = SB.THEMES[theme]
	var b := _buckets()
	var yellow := _paint(th["body"])
	# (Sara, Nov 29: "School bus should be all yellow. It might look better if there was an engine compartment in
	# front (so the bus isn't so box shaped)": the body is one yellow, and the engine is out in front under a
	# bonnet, the front wheels under it. A metre longer for it.)
	var cream := yellow
	var hw := 1.25
	var L := 9.6
	var hood := 1.3
	var zf := L * 0.5
	var zr := -zf
	var wr := 0.5
	var ww := 0.34
	var arch := wr + 0.1
	var sill := 0.5
	var belt := 1.5
	var H := 3.15
	var ax_f := zf - 0.95
	var ax_r := zr + 2.0
	var uf := zf - hood    # the front of the body proper: the foot of the windscreen
	var nose := 1.22       # how high the bonnet's front edge is
	var sh := 0.12
	var seam := yellow.darkened(0.5) if yellow.get_luminance() > 0.2 else yellow.lightened(0.18)
	var glass: Color = th["glass"]
	var rim: Color = th["rim"]
	var rim_b: String = th["rim_b"]
	var arches := [Vector2(ax_r, wr), Vector2(ax_f, wr)]
	var pts: Array = [[Vector2(zr, sill), 0.1]]
	pts.append_array(_arch_pts(ax_r, wr, arch, sill))
	pts.append_array(_arch_pts(ax_f, wr, arch, sill))
	pts.append_array([[Vector2(zf, sill), 0.1], [Vector2(zf, nose), 0.2], [Vector2(uf + 0.12, belt), 0.5], [Vector2(zr, belt), 0.2]])
	var low := _slab(b["body"], _round(pts), hw, sh, yellow, {"rf": _rf(arches, arch, sill, sh), "cf": _cf(arches, arch, sill, yellow)})
	var uh := H - belt
	var lean := 0.08 / uh
	var up_hw := hw - 0.03
	var up := _slab(b["body"], _round([[Vector2(zr + 0.03, belt - 0.2), 0.0], [Vector2(uf - 0.03, belt - 0.2), 0.0], [Vector2(uf - 0.16, H), 0.4], [Vector2(zr + 0.1, H), 0.4]]),
			up_hw, 0.16, cream, {"lean": lean, "yref": belt})
	var yb := 1.72
	var yt := 2.58
	var side_windows := []   # [side, z0, z1] for the demon's bars
	for s: float in [-1.0, 1.0]:
		var fr := _side(up, s)
		for k in 7:
			var z0 := zr + 0.45 + k * 0.9
			_window(b, fr, [[Vector2(z0, yb), 0.06], [Vector2(z0 + 0.8, yb), 0.06], [Vector2(z0 + 0.8, yt), 0.06], [Vector2(z0, yt), 0.06]], glass, rim, rim_b)
			side_windows.append([s, z0, z0 + 0.8])
		var lf := _side(low, s)
		if s < 0.0:   # the door: two leaves, glass above and below (on -x, the bus's right: Ted, Dec 10)
			for z0: float in [uf - 1.46, uf - 0.96]:
				_window(b, fr, [[Vector2(z0, yb), 0.04], [Vector2(z0 + 0.46, yb), 0.04], [Vector2(z0 + 0.46, yt), 0.04], [Vector2(z0, yt), 0.04]], glass, rim, rim_b)
				_window(b, lf, [[Vector2(z0, 0.78), 0.04], [Vector2(z0 + 0.46, 0.78), 0.04], [Vector2(z0 + 0.46, 1.32), 0.04], [Vector2(z0, 1.32), 0.04]], glass, rim, rim_b)
			_stroke(b["marks"], lf, [Vector2(uf - 1.52, belt - sh), Vector2(uf - 1.52, sill + 0.08), Vector2(uf - 0.44, sill + 0.08), Vector2(uf - 0.44, belt - sh)], 0.014, 0.0025, seam)
			_stroke(b["marks"], fr, [Vector2(uf - 1.52, belt + 0.02), Vector2(uf - 1.52, yt + 0.07), Vector2(uf - 0.44, yt + 0.07), Vector2(uf - 0.44, belt + 0.02)], 0.014, 0.0025, seam)
		else:
			_window(b, fr, [[Vector2(uf - 1.46, yb), 0.06], [Vector2(uf - 0.5, yb), 0.06], [Vector2(uf - 0.5, yt), 0.06], [Vector2(uf - 1.46, yt), 0.06]], glass, rim, rim_b)
			side_windows.append([s, uf - 1.46, uf - 0.5])
		# (no bonnet shut line down the side: it stood 25 cm behind the front axle, so it ran down through the wheel
		# opening as a thin grey bar in front of the tyre. Ted, Dec 14, asking the third time: "Just remove them."
		# test_models checks nothing is laid across any vehicle's wheel openings: `across_wheels`.)
		for az: float in [ax_r, ax_f]:
			_wheel(b["tyres"], Vector3(s * (hw - 0.03 - ww * 0.5), wr, az), wr, ww, s, th["hub"])
			_arch_lip(b["marks"], az, wr, arch, hw, s, th["lip"] if th.has("lip") else yellow.darkened(0.1), sill, 0.09, 0.04)
			_well(b["matte"], az, wr, arch, hw - WELL_DEPTH, s, sill)
		_lamp(b, th["head_b"], Vector3(s * 0.9, 0.9, zf - 0.012), Z, 0.13)
		_sb(b["matte"], Vector3(s * 0.9, sill + 0.1, zf + 0.085), Vector3(0.2, 0.07, 0.02), 0.01, AMBER, Basis(), 1)
		_lamp(b, "tails", Vector3(s * 0.92, 1.0, zr + 0.012), -Z, 0.1)
		_spin(b["matte"], Vector3(s * 0.92, 1.24, zr + 0.004), -Z, [Vector2(0.055, 0.0), Vector2(0.055, 0.02), Vector2(0.0, 0.028)], 12, AMBER)
		# mirrors on arms, their glass facing back and turned a little in toward the driver (Ted, Dec 10: they faced
		# sideways, a sliver of chrome at the back), real mirror glass ("mirror": metallic, smooth)
		var mb := Basis(Y, s * 0.26)
		var mc := Vector3(s * (hw + 0.27), 2.24, uf + 0.02)
		_tb(b["matte"], [Vector3(s * (up_hw - 0.16), 2.5, uf - 0.22), Vector3(s * (hw + 0.18), 2.5, uf + 0.0), mc + Vector3(0, 0.17, 0)], 0.018, DARK, 6)
		_tb(b["matte"], [Vector3(s * (up_hw - 0.08), 2.0, uf - 0.18), Vector3(s * (hw + 0.2), 2.04, uf + 0.0), mc + Vector3(0, -0.17, 0)], 0.015, DARK, 6)
		_sb(b["matte"], mc, Vector3(0.24, 0.38, 0.07), 0.025, DARK, mb, 1)
		_bx(b["mirror"], mc + mb * Vector3(0, 0, -0.036), Vector3(0.2, 0.33, 0.004), Color(0.86, 0.89, 0.93), mb)
	# the windscreen (two panes) and the rear window; the destination board over the windscreen is school_buses.gd's
	var fz := uf - 0.03 - 0.13 * 0.2 / (uh + 0.2)
	var ws := [Vector3(0, belt, fz), X, Vector3(0, uh + 0.2, -0.13).normalized(), Vector3(0, 0.13, uh + 0.2).normalized()]
	for s: float in [-1.0, 1.0]:
		_window(b, ws, [[Vector2(s * 0.025, 0.2), 0.04], [Vector2(s * 1.02, 0.2), 0.07], [Vector2(s * 1.0, 0.98), 0.1], [Vector2(s * 0.025, 0.98), 0.04]], glass, rim, rim_b)
		# a wiper standing off the glass (Ted, Dec 10: "clearly drawn on"): spindle, arm, blade with its rubber
		var piv := Vector2(s * 0.42, 0.13)
		_spin(b["matte"], _at(ws, piv, 0.0), ws[3], [Vector2(0.035, -0.01), Vector2(0.035, 0.02), Vector2(0.02, 0.035), Vector2(0.0, 0.037)], 8, DARK)
		var b0 := Vector2(s * 0.36, 0.3)
		var b1 := Vector2(s * 0.92, 0.66)
		_tb(b["matte"], [_at(ws, piv, 0.03), _at(ws, piv.lerp((b0 + b1) * 0.5, 0.6), 0.04), _at(ws, (b0 + b1) * 0.5, 0.032)], 0.011, DARK, 5)
		_tb(b["matte"], [_at(ws, b0, 0.022), _at(ws, b1, 0.022)], 0.012, DARK.lightened(0.08), 4)
		_tb(b["matte"], [_at(ws, b0, 0.009), _at(ws, b1, 0.009)], 0.006, Color(0.05, 0.05, 0.05), 4)
	var rz := zr + 0.03 + 0.07 * 0.2 / (uh + 0.2)
	var rw := [Vector3(0, belt, rz), X, Vector3(0, uh + 0.2, 0.07).normalized(), Vector3(0, 0.07, -(uh + 0.2)).normalized()]
	_window(b, rw, [[Vector2(-0.9, 0.28), 0.07], [Vector2(0.9, 0.28), 0.07], [Vector2(0.88, 1.02), 0.1], [Vector2(-0.88, 1.02), 0.1]], glass, rim, rim_b)
	# nose and tail
	_bumper(b, zf, 1.0, hw, sill + 0.1, th["bumper"], 0.24)
	var plate_id := "city/car_bus" + ("" if theme == "" else "_" + theme)
	_plate(b, Vector3(0, sill + 0.1, zf + 0.078), 1.0, PLATES[plate_id])
	_grille(b, Vector3(0, 0.9, zf - 0.012), 1.0, 0.3, 5, th["grille"])
	# the bonnet: a raised spine down its middle, louvres either side of it
	var hdir := Vector3(0, nose - belt, zf - uf - 0.12).normalized()
	var hbon := [Vector3(0, belt, uf + 0.12), X, hdir, X.cross(hdir).normalized() * -1.0]
	if hbon[3].y < 0.0:
		hbon[3] = -hbon[3]
	_stroke(b["marks"], hbon, [Vector2(0, 0.1), Vector2(0, 1.02)], 0.05, 0.003, yellow.darkened(0.18) if yellow.get_luminance() > 0.2 else yellow.lightened(0.12))
	for sx: float in [-0.55, 0.55]:
		for k in 5:
			_stroke(b["marks"], hbon, [Vector2(sx - 0.2, 0.3 + k * 0.11), Vector2(sx + 0.2, 0.3 + k * 0.11)], 0.022, 0.003, seam)
	_bumper(b, zr, -1.0, hw, sill + 0.1, th["bumper"], 0.24)
	_plate(b, Vector3(0, 1.0, zr - 0.009), -1.0, PLATES[plate_id])
	var back := [Vector3(0, 0, zr), -X, Y, -Z]
	for k in 4:
		_stroke(b["marks"], back, [Vector2(-0.55, 0.74 + k * 0.05), Vector2(-0.3, 0.74 + k * 0.05)], 0.014, 0.002, seam)
		_stroke(b["marks"], back, [Vector2(0.3, 0.74 + k * 0.05), Vector2(0.55, 0.74 + k * 0.05)], 0.014, 0.002, seam)
	# roof hatches
	for hz: float in [-2.2, 1.0]:
		_sb(b["marks"], Vector3(0, H + 0.015, hz), Vector3(0.9, 0.09, 0.9), 0.035, cream.darkened(0.07) if cream.get_luminance() > 0.2 else cream.lightened(0.08))
	_bx(b["matte"], Vector3(0, sill - 0.04, 0.0), Vector3(hw * 2.0 - 0.7, 0.24, L - 1.0), UNDER)
	for az: float in [ax_r, ax_f]:
		_tb(b["matte"], [Vector3(-hw + 0.4, wr, az), Vector3(hw - 0.4, wr, az)], 0.08, DARK, 8, false)
	SB.dress(b, {"low": low, "up": up, "ws": ws, "rw": rw, "hbon": hbon, "back": back, "hw": hw, "up_hw": up_hw, "L": L, "zf": zf, "zr": zr,
			"uf": uf, "H": H, "belt": belt, "sill": sill, "nose": nose, "wr": wr, "ww": ww, "arch": arch, "ax_f": ax_f, "ax_r": ax_r, "yb": yb,
			"yt": yt, "body": yellow, "windows": side_windows}, theme)
	var out := _finish(b)
	if b.has("relics"):
		out.append(b["relics"])
	return out


# ---- motorcycle: fat tyres on orange rims, a round tank, a stepped seat, forks, bars and a big round headlamp
static func _motorcycle(root: Node3D, id: String) -> void:
	_place(root, _built(id, func() -> Array: return _motorcycle_meshes()))
	_put_plate(root, id)


# A mudguard: a curved strip w wide following a wheel (centre c, radius R) from angle a0 to a1 (0 = forward, up = 90).
static func _mudguard(st: SurfaceTool, c: Vector3, R: float, a0: float, a1: float, w: float, col: Color) -> void:
	var steps := 10
	var th := 0.025
	for k in steps:
		var f0 := deg_to_rad(lerpf(a0, a1, float(k) / steps))
		var f1 := deg_to_rad(lerpf(a0, a1, float(k + 1) / steps))
		var d0 := Vector3(0, sin(f0), cos(f0))
		var d1 := Vector3(0, sin(f1), cos(f1))
		for layer in 2:
			var rad := R + th * layer
			var sgn := 1.0 if layer == 1 else -1.0
			_q(st, c + d0 * rad - X * w * 0.5, c + d0 * rad + X * w * 0.5, c + d1 * rad + X * w * 0.5, c + d1 * rad - X * w * 0.5, d0 * sgn, d0 * sgn, d1 * sgn, d1 * sgn, col)
		for e: float in [-1.0, 1.0]:
			_fq(st, c + d0 * R + X * w * 0.5 * e, c + d0 * (R + th) + X * w * 0.5 * e, c + d1 * (R + th) + X * w * 0.5 * e, c + d1 * R + X * w * 0.5 * e, X * e, col)


static func _motorcycle_meshes() -> Array:
	var b := _buckets()
	var paint := _paint(Color(0.95, 0.5, 0.12))
	var r := 0.4
	var ww := 0.24
	var zw := 0.845
	var frame := Color(0.2, 0.2, 0.22)
	for wz: float in [-zw, zw]:
		for s: float in [-1.0, 1.0]:
			_wheel(b["tyres"], Vector3(s * ww * 0.25, r, wz), r, ww * 0.5, s, paint, false)
		_tb(b["trim"], [Vector3(-0.17, r, wz), Vector3(0.17, r, wz)], 0.03, CHROME, 8)
	# forks, yokes, bars, the headlamp
	var head := Vector3(0, 1.0, 0.4608)
	for s: float in [-1.0, 1.0]:
		_tb(b["trim"], [Vector3(s * 0.15, r, zw), Vector3(s * 0.15, 0.78, 0.6016), Vector3(s * 0.13, 1.08, 0.4224)], [0.036, 0.03, 0.028], CHROME, 8)
		_tb(b["matte"], [Vector3(s * 0.15, r, zw), Vector3(s * 0.15, 0.6, 0.7168)], 0.042, frame, 8)
		_tb(b["matte"], [Vector3(s * 0.2, 1.17, 0.3328), Vector3(s * 0.39, 1.19, 0.2816)], 0.027, DARK, 8)   # grips
		_tb(b["trim"], [Vector3(s * 0.3, 1.18, 0.3072), Vector3(s * 0.34, 1.34, 0.256)], 0.008, CHROME, 5, false)
		_spin(b["trim"], Vector3(s * 0.34, 1.37, 0.256), -Z, [Vector2(0.0, -0.012), Vector2(0.055, -0.012), Vector2(0.055, 0.004), Vector2(0.0, 0.004)], 12, [DARK, DARK, CHROME.lightened(0.3)])
		_tb(b["matte"], [Vector3(s * 0.13, 0.42, -0.0256), Vector3(s * 0.15, r, -zw)], 0.03, frame, 6)   # swing arm
		_tb(b["trim"], [Vector3(s * 0.15, 0.82, -0.5376), Vector3(s * 0.16, r + 0.04, -zw + 0.06)], [0.03, 0.022], CHROME, 8)   # shocks
		_tb(b["matte"], [Vector3(s * 0.12, 0.3, -0.064), Vector3(s * 0.26, 0.3, -0.064)], 0.02, DARK, 6)   # footpegs
		_spin(b["trim"], Vector3(s * 0.19, 0.47, 0.0768), Vector3(s, 0, 0), [Vector2(0.13, 0.0), Vector2(0.13, 0.02), Vector2(0.09, 0.045), Vector2(0.0, 0.05)], 14, GREY.lightened(0.1))
	_sb(b["trim"], Vector3(0, 1.07, 0.4288), Vector3(0.36, 0.035, 0.1024), 0.012, GREY, Basis(), 1)
	_sb(b["trim"], Vector3(0, 0.8, 0.5888), Vector3(0.36, 0.035, 0.1024), 0.012, GREY, Basis(), 1)
	_tb(b["trim"], [Vector3(-0.39, 1.19, 0.2816), Vector3(-0.16, 1.16, 0.3456), Vector3(0.0, 1.1, 0.4224), Vector3(0.16, 1.16, 0.3456), Vector3(0.39, 1.19, 0.2816)], 0.016, CHROME, 6)
	_spin(b["trim"], Vector3(0, 0.96, 0.5632), Z, [Vector2(0.0, -0.1), Vector2(0.09, -0.07), Vector2(0.13, 0.0)], 18, CHROME, true)
	_lamp(b, "heads", Vector3(0, 0.96, 0.6016), Z, 0.11, 0.03)
	# the frame, the engine with its fins, the exhaust
	_tb(b["matte"], [head, Vector3(0, 0.62, 0.4352), Vector3(0, 0.3, 0.256), Vector3(0, 0.27, -0.1536)], 0.028, frame, 6)
	_tb(b["matte"], [head, Vector3(0, 0.84, 0.0), Vector3(0, 0.8, -0.576), Vector3(0, 0.84, -1.088)], 0.028, frame, 6)
	_sb(b["trim"], Vector3(0, 0.42, 0.0768), Vector3(0.3, 0.26, 0.5376), 0.07, GREY.darkened(0.25))
	var tilt := Basis(X, -0.25)
	for k in 5:
		_sb(b["trim"], Vector3(0, 0.57 + k * 0.035, 0.2 - k * 0.012), Vector3(0.3, 0.018, 0.3072), 0.008, GREY.lightened(0.05), tilt, 1)
	_tb(b["trim"], [Vector3(0.1, 0.6, 0.3584), Vector3(0.17, 0.4, 0.4224), Vector3(0.2, 0.27, 0.192), Vector3(0.21, 0.27, -0.384)], 0.028, CHROME, 8)
	_tb(b["trim"], [Vector3(0.21, 0.27, -0.384), Vector3(0.22, 0.3, -0.576), Vector3(0.23, 0.42, -1.2544)], [0.03, 0.06, 0.065], CHROME, 10)
	# the tank, side panels, seat, tail and mudguards (bodywork: takes the paint)
	_sb(b["body"], Vector3(0, 0.9, 0.1024), Vector3(0.36, 0.28, 0.768), 0.13, paint, Basis(X, 0.08), 3)
	_spin(b["trim"], Vector3(0, 1.035, 0.1792), Y, [Vector2(0.045, 0.0), Vector2(0.045, 0.02), Vector2(0.0, 0.025)], 10, CHROME)
	_sb(b["body"], Vector3(0, 0.66, -0.3328), Vector3(0.33, 0.24, 0.4352), 0.09, paint.darkened(0.08))
	_sb(b["matte"], Vector3(0, 0.9, -0.4608), Vector3(0.31, 0.11, 0.7168), 0.05, DARK)
	_sb(b["matte"], Vector3(0, 0.96, -0.768), Vector3(0.29, 0.12, 0.3328), 0.05, DARK)
	_sb(b["body"], Vector3(0, 0.9, -1.024), Vector3(0.27, 0.13, 0.384), 0.06, paint)
	_mudguard(b["body"], Vector3(0, r, zw), r + 0.045, 25.0, 140.0, 0.26, paint)
	_mudguard(b["body"], Vector3(0, r, -zw), r + 0.045, 65.0, 175.0, 0.26, paint)
	_lamp(b, "tails", Vector3(0, 0.89, -1.2096), -Z, 0.045, 0.03)
	# its plate, on a bracket under the tail lamp (Sara, Nov 29: "BACK OFF")
	var pc := Vector3(0, 0.78, -1.28)
	_bx(b["matte"], Vector3(0, 0.83, -1.24), Vector3(0.05, 0.07, 0.06), DARK)
	_sb(b["trim"], pc, Vector3(0.3, 0.11, 0.016), 0.006, Color(0.96, 0.96, 0.92), Basis(), 1)
	_plate_text(b["trim"], pc + Vector3(0, 0, -0.0085), -1.0, PLATES["city/car_motorcycle"], 0.045, 0.27)
	_sb(b["trim"], Vector3(0, 0.7, -1.28), Vector3(0.22, 0.12, 0.012), 0.005, Color(0.96, 0.96, 0.92), Basis(X, -0.2), 1)
	_tb(b["matte"], [Vector3(-0.1, 0.3, -0.128), Vector3(-0.24, 0.02, -0.256)], 0.014, DARK, 5)   # side stand
	return _finish(b)
