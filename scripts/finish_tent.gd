# The tent (medieval/tent) at the finish of the best pieces: a pavilion of canvas gores on four ash poles, open on all sides.
# The first one, refined_village_a.gd `_tent`, was a striped pyramid with a paper edge.
#
#   roof       six gores a side sewn together, bellying between the hips, creased where the poles pull at it; corded hips, a
#              dagged cap and a turned finial. From inside: rafters, a boss, rails, and the sun through the cloth
#   edge       a valance of tongues, braided along the top and piped along its hem, a tassel on every other tongue
#   corners    a curtain at every pole, drawn back and tied with a cord; a guy rope with its runner, down to a peg
#
# "style" (Creative's chooser) is COLORS x CONDITIONS, the condition changing fastest, so 0 is the blue and cream one it always
# was, new. A new combination goes at the END of COLORS: maps keep the number.
#   new        bright and whole
#   weathered  bleached by the sun, streaked and ringed by rain, two patches and a mended rip, some tassels gone
#   tattered   rips you see the sky through, tongues torn off or hanging by a corner, ragged curtains, a guy rope snapped
# The condition is in the mesh (three of them), the colors in the material. Rips are holes in the MESH, so they are the same at
# every distance and on every graphics setting; and what is solid ("Solid", never drawn) is one shape for all of them.
#
# All of it is one mesh and one material. COLOR: r which dye (x 0.1), g what it is (x 0.1: CLOTH ... FRINGE), b its shade,
# a cloth: how worn through; cord: its thickness, m x 10. UV metres. UV2 cloth: metres from the gore's middle, half its width
# (a valance: metres up from its hem).
extends RefCounted

const RM = preload("res://scripts/refined_models.gd")
const FS = preload("res://scripts/fine_shaders.gd")
const WoodGrain = preload("res://scripts/wood_grain.gd")

const ID := "medieval/tent"
const BUILDERS := {ID: "_tent"}
const SIZE := Vector3(3.096, 3.096, 3.096)   # (the catalog's: maps have things standing round it and on it)

const CONDITIONS := ["New", "Weathered", "Tattered"]
# name, the gores' two dyes, braid and piping, cords and tassels
const COLORS := [
	["Blue and cream", Color(0.15, 0.27, 0.52), Color(0.90, 0.85, 0.73), Color(0.80, 0.60, 0.25), Color(0.86, 0.68, 0.32)],
	["Red and cream", Color(0.66, 0.11, 0.10), Color(0.91, 0.86, 0.74), Color(0.80, 0.60, 0.25), Color(0.86, 0.68, 0.32)],
	["Green and cream", Color(0.13, 0.36, 0.20), Color(0.90, 0.86, 0.73), Color(0.76, 0.58, 0.26), Color(0.82, 0.66, 0.34)],
	["Purple and gold", Color(0.33, 0.14, 0.44), Color(0.86, 0.63, 0.22), Color(0.92, 0.87, 0.76), Color(0.90, 0.72, 0.34)],
	["White and gold", Color(0.93, 0.92, 0.88), Color(0.87, 0.67, 0.29), Color(0.80, 0.58, 0.20), Color(0.90, 0.72, 0.34)],
	["Black and red", Color(0.115, 0.105, 0.11), Color(0.60, 0.075, 0.07), Color(0.82, 0.42, 0.12), Color(0.70, 0.12, 0.09)],
	["Yellow and white", Color(0.93, 0.70, 0.15), Color(0.94, 0.92, 0.86), Color(0.24, 0.42, 0.62), Color(0.95, 0.93, 0.86)],
	["Orange and plum", Color(0.86, 0.39, 0.09), Color(0.32, 0.13, 0.28), Color(0.95, 0.78, 0.38), Color(0.90, 0.60, 0.20)],
	["Pink and white", Color(0.87, 0.39, 0.53), Color(0.95, 0.92, 0.89), Color(0.62, 0.17, 0.32), Color(0.95, 0.90, 0.87)],
	["Teal and sand", Color(0.07, 0.42, 0.43), Color(0.87, 0.77, 0.57), Color(0.80, 0.36, 0.22), Color(0.90, 0.82, 0.64)],
	["Navy and silver", Color(0.09, 0.125, 0.25), Color(0.70, 0.73, 0.77), Color(0.88, 0.89, 0.92), Color(0.78, 0.80, 0.84)],
	["Plain canvas", Color(0.82, 0.75, 0.60), Color(0.77, 0.69, 0.53), Color(0.44, 0.29, 0.17), Color(0.62, 0.50, 0.34)],
]

enum { MAIN, SECOND, TRIM, CORD, ROPE, ASH, IRON, GILT }             # the dyes
enum { ROOF, VALANCE, CURTAIN, PATCH, ROPED, WOOD, METAL, GOLD, FRINGE }   # what a thing is

# (first guesses, all of them; metres)
const E := 1.53          # half the canopy, at the eave
const YE := 2.32         # the eave
const YP := 2.983        # the top of the cloth (the finial's tip is SIZE.y)
const PX := 1.33         # the poles
const PR := 0.038
const GORES := 6         # a side
const DROP := 0.30       # the valance
const TIE := 1.12        # where the curtains are tied


static func styles() -> Array:
	var out := []
	for c: Array in COLORS:
		for n: String in CONDITIONS:
			out.append("%s, %s" % [c[0], n.to_lower()])
	return out


# (Creative's chooser, editor.gd _style_parts)
static func parts_of() -> Array:
	return [["Colors", COLORS.map(func(c: Array) -> String: return c[0])], ["Condition", CONDITIONS.duplicate()]]


static func _tent(root: Node3D, _id: String) -> void:
	var style := clampi(RM.style, 0, COLORS.size() * CONDITIONS.size() - 1)
	var cond := style % CONDITIONS.size()
	var made: Array = RM._cached("tent_%d" % cond, func() -> Array: return [_draw(cond)])
	var mi := RM._put(root, made[0], material(style), false)
	mi.name = "Tent"
	mi.set_meta("clean", true)      # (no gray blotches on it unless a look is picked)
	mi.set_meta("keep_far", true)
	root.set_meta("stood", true)    # (built where it stands, the same for every condition: refined_models.gd _stand)
	var solid := RM._put(root, RM._cached("tent_solid", func() -> Array: return [_solid()])[0], null)
	solid.name = "Solid"
	solid.visible = false


# ---------------------------------------------------------------- a mesh being made

class Make:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()
	var rims := []      # where cloth was cut away: [from, to, into the hole, its color]
	var rng := RandomNumberGenerator.new()

	func put(at: Vector3, nr: Vector3, col: Color, u: Vector2, u2 := Vector2.ZERO) -> int:
		v.append(at)
		n.append(nr)
		c.append(col)
		uv.append(u)
		uv2.append(u2)
		return v.size() - 1

	func tri(a: int, b: int, d: int) -> void:
		var x := (v[b] - v[a]).cross(v[d] - v[a])
		if x.length_squared() < 1e-14:
			return
		if x.dot(n[a] + n[b] + n[d]) > 0.0:   # (front faces wind clockwise)
			idx.append_array(PackedInt32Array([a, d, b]))
		else:
			idx.append_array(PackedInt32Array([a, b, d]))

	func quad(a: int, b: int, d: int, e: int) -> void:
		tri(a, b, d)
		tri(a, d, e)

	func between(a: int, b: int, t: float) -> int:
		return put(v[a].lerp(v[b], t), n[a].lerp(n[b], t).normalized(), c[a].lerp(c[b], t), uv[a].lerp(uv[b], t), uv2[a].lerp(uv2[b], t))

	# A triangle with only what has `d` over 0 left of it.
	func cut(a: int, b: int, e: int, da: float, db: float, de: float) -> void:
		if da > 0.0 and db > 0.0 and de > 0.0:
			tri(a, b, e)
			return
		if da <= 0.0 and db <= 0.0 and de <= 0.0:
			return
		var ids := [a, b, e]
		var ds := [da, db, de]
		var keep := []
		var edge := []
		for i in 3:
			var j := (i + 1) % 3
			if ds[i] > 0.0:
				keep.append(ids[i])
			if (ds[i] > 0.0) != (ds[j] > 0.0):
				var lo := i if ids[i] < ids[j] else j   # (the same place, whichever side asks)
				var hi := j if lo == i else i
				var q := between(ids[lo], ids[hi], ds[lo] / (ds[lo] - ds[hi]))
				keep.append(q)
				edge.append(q)
		for i in range(1, keep.size() - 1):
			tri(keep[0], keep[i], keep[i + 1])
		if edge.size() == 2:
			var mid := (v[a] + v[b] + v[e]) / 3.0
			var on := (v[edge[0]] + v[edge[1]]) * 0.5
			var inner := Vector3.ZERO
			for q: int in keep:
				inner += v[q] / keep.size()
			var into := (on - inner).normalized()
			if into == Vector3.ZERO:
				into = (on - mid).normalized()
			rims.append([v[edge[0]], v[edge[1]], into, c[edge[0]]])

	# A tube through pts, r thick (or one r a point). `kind` ROPED: uv once round and metres along.
	func tube(pts: Array, r, col: Color, sides := 6, caps := true) -> void:
		var m := pts.size()
		var side := Vector3.ZERO
		var along := rng.randf() * 3.0
		var last := []
		for i in m:
			var t: Vector3 = (pts[mini(i + 1, m - 1)] - pts[maxi(i - 1, 0)]).normalized()
			if side == Vector3.ZERO:
				side = t.cross(Vector3.UP if absf(t.y) < 0.9 else Vector3.RIGHT).normalized()
			side = (side - t * side.dot(t)).normalized()
			var up := t.cross(side)
			var rad: float = r[i] if r is Array else r
			if i > 0:
				along += (pts[i] as Vector3).distance_to(pts[i - 1])
			var ring := []
			for j in sides + 1:
				var a := TAU * j / sides
				var d := side * cos(a) + up * sin(a)
				ring.append(put(pts[i] + d * rad, d, col, Vector2(float(j) / sides, along) if col.g < 0.45 else Vector2(along, a * rad)))
			if i > 0:
				for j in sides:
					quad(last[j], last[j + 1], ring[j + 1], ring[j])
			if caps and (i == 0 or i == m - 1):
				var o := -t if i == 0 else t
				var hub := put(pts[i], o, col, Vector2(along, 0.0))
				var rim := []
				for j in sides + 1:
					rim.append(put(v[ring[j]], o, col, Vector2(along, 0.01)))
				for j in sides:
					tri(hub, rim[j], rim[j + 1])
			last = ring

	# Turned about an axis: prof is [radius, how far along], once from one end to the other; both ends on the axis. A repeated
	# point makes an edge there.
	func turned(prof: Array, xf: Transform3D, col: Color, sides := 12) -> void:
		var last := []
		var along := 0.0
		for i in prof.size():
			var p := Vector2(prof[i][0], prof[i][1])
			var a := Vector2(prof[i - 1][0], prof[i - 1][1]) if i > 0 else p
			var b := Vector2(prof[i + 1][0], prof[i + 1][1]) if i < prof.size() - 1 else p
			if a.is_equal_approx(p) and i > 1:
				a = p
			var w := (b - a)
			if a.is_equal_approx(p):
				w = b - p
			elif b.is_equal_approx(p):
				w = p - a
			var nr := Vector2(w.y, -w.x).normalized()   # (out, for a profile going up)
			if i > 0:
				along += p.distance_to(a) if not a.is_equal_approx(p) else 0.0
			var ring := []
			for j in sides + 1:
				var an := TAU * j / sides
				var d := Vector3(cos(an), 0, sin(an))
				ring.append(put(xf * (d * p.x + Vector3.UP * p.y), (xf.basis * (d * nr.x + Vector3.UP * nr.y)).normalized(), col, Vector2(p.y, an * maxf(p.x, 0.01)) if col.g < 0.65 or col.g > 0.75 else Vector2(p.y, an * 0.05)))
			if i > 0 and not p.is_equal_approx(Vector2(prof[i - 1][0], prof[i - 1][1])):
				for j in sides:
					quad(last[j], last[j + 1], ring[j + 1], ring[j])
			last = ring

	func mesh() -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_TEX_UV2] = uv2
		a[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		return m


static func _is(dye: int, kind: int, shade := 1.0, more := 0.0) -> Color:
	return Color(dye * 0.1, kind * 0.1, shade, more)


static func _h(i: float, s := 0.0) -> float:   # (a number 0..1 of its own for each i)
	return fposmod(sin(i * 12.9898 + s * 78.233 + 0.7) * 43758.547, 1.0)


static func _wave(x: float, s := 0.0) -> float:   # (smooth, -1..1, never quite the same again)
	var i := floorf(x)
	var f := x - i
	f = f * f * (3.0 - 2.0 * f)
	return lerpf(_h(i, s), _h(i + 1.0, s), f) * 2.0 - 1.0


# ---------------------------------------------------------------- the shape of the cloth

# A side's frame: its corner to the left (seen from inside), the way along its eave, the way out.
static func _side(f: int) -> Basis:
	return Basis(Vector3.UP, f * PI * 0.5)   # x along the eave, z out


# The roof on side f, s along the eave (0..1), t up to the top (0..1). `plain`: no creases (what is solid).
static func roof(f: int, s: float, t: float, cond := 0, plain := false) -> Vector3:
	var x := (s * 2.0 - 1.0) * E * (1.0 - t)
	var z := E * (1.0 - t)
	var y := lerpf(YE, YP, t)
	var mid := sin(PI * s)
	var sag := 0.052 * mid * sin(PI * minf(t * 1.3, 1.0)) * (1.0 - t) + 0.024 * mid * (1.0 - t) * exp(-t * 6.0)
	if not plain:
		var slack := 1.0 + 0.45 * cond
		var g := fposmod(s * GORES, 1.0) * 2.0 - 1.0
		sag += 0.019 * slack * (1.0 - g * g) * pow(1.0 - t, 0.8) * smoothstep(0.0, 0.12, t + 0.04)       # each gore bellies between its seams
		# creases running out from the two poles, and along the eave between them
		for side: float in [-1.0, 1.0]:
			var d := Vector2(x - side * PX * 0.98, (t - 0.12) * 1.66)
			var r := d.length()
			var a := atan2(d.y, -side * d.x)
			sag += 0.0115 * slack * sin(a * 11.0 + side + f + 0.8 * _wave(r * 3.0 + f, side)) * smoothstep(0.04, 0.3, r) * exp(-r * 1.35)
		sag += 0.0065 * slack * _wave(s * 17.0 + f * 5.3, 2.0) * exp(-t * 6.0)
		sag += 0.006 * slack * _wave(s * 9.0 + t * 7.0 + f * 3.1, 4.0) * (1.0 - t)
		sag += 0.0034 * slack * sin((s * 2.0 - 1.0) * 26.0 / (1.15 - t) + f) * smoothstep(0.55, 0.95, t) * (1.0 - t) * 4.0   # gathered under the cap
	return _side(f) * Vector3(x, y - sag, z - sag * 0.15)


static func _roof_normal(f: int, s: float, t: float, cond: int) -> Vector3:
	t = minf(t, 0.97)
	var e := 0.006
	var ds := roof(f, s + e, t, cond) - roof(f, s - e, t, cond)
	var dt := roof(f, s, t + e, cond) - roof(f, s, t - e, cond)
	var nr := ds.cross(dt).normalized()
	return nr if nr.y > 0.0 else -nr


# The rips in the roof (tattered): [side, along the eave from its middle, up the slope, half as long, half as wide, how it lies
# (radians off straight up)], metres.
const RIPS := [
	[0, -0.40, 0.62, 0.34, 0.105, 0.14], [0, 0.93, 0.20, 0.27, 0.075, -0.45],
	[1, 0.28, 0.50, 0.42, 0.13, -0.12], [1, -0.72, 0.34, 0.12, 0.055, 0.7],
	[2, 0.52, 0.42, 0.30, 0.12, 0.35], [2, -0.13, 0.98, 0.20, 0.05, 0.0],
	[3, -0.30, 0.28, 0.33, 0.085, -0.3], [3, 0.34, 0.86, 0.17, 0.07, 0.25],
]
const SLOPE := 1.668     # up a side, eave to top


# How far (about, metres) a place on side f is from the nearest rip: under 0 inside one.
static func _whole(f: int, x: float, y: float) -> float:
	var best := 1.0
	for i in RIPS.size():
		var r: Array = RIPS[i]
		if r[0] != f:
			continue
		var q := Vector2(x - r[1], y - r[2]).rotated(r[5])
		var u: float = q.y / r[3]
		if absf(u) > 1.5:
			continue
		var wide: float = r[4] * pow(maxf(1.0 - u * u, 0.0), 0.75)
		var side := signf(q.x)
		wide *= 0.86 + 0.34 * _wave(q.y * 21.0 + i * 7.0, side) + 0.2 * _wave(q.y * 55.0 + i, side + 3.0)
		var d := absf(q.x) - wide
		if absf(u) > 1.0:
			d = maxf(d, (absf(u) - 1.0) * r[3])
		best = minf(best, d)
	return best


# ---------------------------------------------------------------- drawing it

static func _draw(cond: int) -> ArrayMesh:
	var m := Make.new()
	m.rng.seed = 7741 + cond
	for f in 4:
		_roof(m, f, cond)
		_valance(m, f, cond)
	if cond > 0:
		_mends(m, cond)
	_hips_and_cap(m, cond)
	_frame(m, cond)
	for f in 4:
		_curtain(m, f, cond)
		_guy(m, f, cond)
	_fray(m)
	for i in m.v.size():   # (nothing past the catalog's box: maps have things standing close by)
		var p := m.v[i]
		m.v[i] = Vector3(clampf(p.x, -SIZE.x * 0.5, SIZE.x * 0.5), clampf(p.y, 0.0, SIZE.y), clampf(p.z, -SIZE.z * 0.5, SIZE.z * 0.5))
	return m.mesh()


static func _roof(m: Make, f: int, cond: int) -> void:
	var rough := []       # how far up it is cut
	for j in 13:
		rough.append(pow(j / 12.0, 1.08))
	for g in GORES:
		# finer where there is a rip (its seams stay as its neighbors have them)
		var ss := []
		var ts := rough.duplicate()
		for i in 8:
			ss.append((g + i / 7.0) / GORES)
		for r: Array in RIPS if cond == 2 else []:
			var t0: float = r[2] / SLOPE
			var mid: float = float(r[1]) / (E * (1.0 - t0)) * 0.5 + 0.5
			var wide: float = (r[4] * 1.35 + r[3] * absf(sin(r[5]))) / (E * (1.0 - t0)) * 0.5
			if r[0] != f or mid + wide < ss[0] or mid - wide > ss[7]:
				continue
			for i in range(-5, 6):
				ts.append(clampf((r[2] + i / 5.0 * r[3] * 1.05) / SLOPE, 0.0, 1.0))
				ss.append(clampf(mid + i / 5.0 * wide, ss[0], ss[7]))
		ss.sort()
		ts.sort()
		ss = _apart(ss, 0.006, GORES)
		ts = _apart(ts, 0.011, 1)
		var ids := []
		var ds := []
		var last := ss.size() - 1
		for t: float in ts:
			var a := []
			var b := []
			var hw: float = E / GORES * (1.0 - t)
			var k := 0
			while k < rough.size() - 2 and rough[k + 1] <= t:
				k += 1
			for i in last + 1:
				var x: float = (ss[i] * 2.0 - 1.0) * E * (1.0 - t)
				var d := _whole(f, x, t * SLOPE) if cond == 2 else 1.0
				var gx: float = (ss[i] * GORES - g) * 2.0 - 1.0
				var at := roof(f, ss[i], t, cond)
				if i == 0 or i == last:
					at = roof(f, ss[i], rough[k], cond).lerp(roof(f, ss[i], rough[k + 1], cond), (t - rough[k]) / (rough[k + 1] - rough[k]))
				a.append(m.put(at, _roof_normal(f, ss[i], t, cond), _is(MAIN if g % 2 == 0 else SECOND, ROOF, 1.0 - 0.3 * pow(absf(gx), 5.0), clampf(1.0 - d / 0.05, 0.0, 1.0)), Vector2(x, t * SLOPE), Vector2(gx * hw, hw)))
				b.append(d)
			ids.append(a)
			ds.append(b)
		for j in ts.size() - 1:
			for i in last:
				m.cut(ids[j][i], ids[j][i + 1], ids[j + 1][i + 1], ds[j][i], ds[j][i + 1], ds[j + 1][i + 1])
				m.cut(ids[j][i], ids[j + 1][i + 1], ids[j + 1][i], ds[j][i], ds[j + 1][i + 1], ds[j + 1][i])


# Sorted numbers with none closer than `gap` to the next, those on a k-th kept.
static func _apart(l: Array, gap: float, k: int) -> Array:
	var out := []
	for x: float in l:
		var fixed := absf(x * k - roundf(x * k)) < 0.0001
		if out.is_empty() or x - float(out[-1]) >= gap:
			out.append(x)
		elif fixed:
			var was: float = out[-1]
			if absf(was * k - roundf(was * k)) >= 0.0001:
				out[-1] = x
	return out


# What became of each tongue of the valance: 0 whole, 1 its tip torn off, 2 torn away, 3 hanging by one corner.
static func _tongue(f: int, g: int, cond: int) -> int:
	if cond < 2:
		return 0
	return [[0, 1, 0, 2, 3, 0], [1, 0, 2, 2, 0, 1], [3, 0, 1, 0, 0, 2], [0, 2, 0, 1, 3, 1]][f][g]


# Where a place on the valance hangs: s along the eave, `down` metres under it.
static func _hang(f: int, s: float, down: float, cond: int) -> Vector3:
	var out := 0.003 + 0.010 * down / DROP + 0.011 * (1.0 + 0.4 * cond) * sin(s * TAU * 9.0 + f * 1.7 + 0.8 * _wave(s * 7.0 + f)) * (down / DROP) * minf(1.0, sin(PI * s) * 6.0)
	var p := roof(f, s, 0.0, cond)
	return p + _side(f) * Vector3(lerpf(-1.0, 1.0, s) * out, -down, out)


static func _tongue_drop(u: float) -> float:   # (u -1..1 across it)
	return DROP - 0.125 * pow(absf(u), 2.5)


static func _valance(m: Make, f: int, cond: int) -> void:
	var rows := 4
	for g in GORES:
		var state := _tongue(f, g, cond)
		var dye := SECOND if g % 2 == 0 else MAIN     # (the other way about from the gore over it)
		var cols := 14 if state in [0, 3] else 18
		var ids := []
		var hem := []
		for i in cols + 1:
			var u := float(i) / cols * 2.0 - 1.0
			var s := (g + float(i) / cols) / GORES
			var full := _tongue_drop(u)
			var low := full
			if cond == 1:
				low -= 0.006 * maxf(_wave(s * 90.0 + f * 3.0), 0.0)
			if state == 1:
				low = minf(full, 0.155 + 0.05 * u * (1.0 if (f + g) % 2 == 0 else -1.0) + 0.028 * _wave(u * 5.0 + g + f * 7.0) + 0.02 * _wave(u * 14.0 + g))
			elif state == 2:
				low = minf(full, 0.052 + 0.022 * _wave(u * 4.0 + g * 3.0 + f) + 0.018 * _wave(u * 13.0 + g + f))
			var col := []
			for j in rows + 1:
				var y := low * j / rows
				var at := _hang(f, s, y, cond)
				if state == 3:
					at = _loose(f, g, u, y, cond)
				col.append([at, y, low - y, u, low < full - 0.004])
			ids.append(col)
			hem.append(col[rows][0])
		var out := _side(f) * Vector3(0, 0, 1)
		var put := []
		for i in cols + 1:
			var a := []
			for j in rows + 1:
				var q: Array = ids[i][j]
				var dx: Vector3 = ids[mini(i + 1, cols)][j][0] - ids[maxi(i - 1, 0)][j][0]
				var dy: Vector3 = ids[i][mini(j + 1, rows)][0] - ids[i][maxi(j - 1, 0)][0]
				var nr := dx.cross(dy).normalized()
				if nr.dot(out) < 0.0:
					nr = -nr
				a.append(m.put(q[0], nr, _is(dye, VALANCE, 1.0, clampf(1.0 - q[2] / 0.04, 0.0, 1.0) if q[4] else 0.0), Vector2((float(i) / cols + g) * 2.0 * E / GORES, q[1]), Vector2(q[3], q[2])))
			put.append(a)
		for i in cols:
			for j in rows:
				m.quad(put[i][j], put[i + 1][j], put[i + 1][j + 1], put[i][j + 1])
			if state in [1, 2]:
				m.rims.append([hem[i], hem[i + 1], Vector3.DOWN, _is(dye, VALANCE)])
		# piping along the hem
		if state in [0, 3]:
			m.tube(hem, 0.0044, _is(TRIM, ROPED, 1.0, 0.042), 4)
			var tip: Vector3 = hem[cols / 2]
			if g % 2 == 1 and not (cond > 0 and _h(f * 7.0 + g, 5.0) < 0.3 * cond):
				_tassel(m, tip + Vector3.DOWN * 0.002, 0.075)
	# the braid along the eave
	var pts := []
	for i in 37:
		pts.append(_hang(f, i / 36.0, 0.004, cond) + _side(f) * Vector3(0, 0.004, 0.004))
	m.tube(pts, 0.0085, _is(CORD, ROPED, 1.0, 0.085), 6, false)


# A tongue that has come off but for one top corner, and hangs from it.
static func _loose(f: int, g: int, u: float, y: float, cond: int) -> Vector3:
	var b := _side(f)
	var hw := E / GORES
	var pivot := _hang(f, (g + 0.02) / GORES, 0.02, cond) + b * Vector3(0, 0, 0.006)
	var q := Vector2((u + 0.96) * hw, -y).rotated(-1.12)
	var curl := 0.035 * sin(q.y * 9.0 + 1.0) * smoothstep(0.05, 0.4, -q.y)
	return pivot + b * Vector3(q.x * 0.86 + 0.02 * sin(q.y * 14.0), q.y, -0.01 + curl * 0.3 - absf(curl) * 0.4)


static func _tassel(m: Make, at: Vector3, long: float) -> void:
	var k := long / 0.075
	m.turned([[0.0, -0.022 * k], [0.0072 * k, -0.018 * k], [0.0085 * k, -0.011 * k], [0.006 * k, -0.002 * k], [0.0, 0.001]], Transform3D(Basis(), at), _is(CORD, ROPED, 1.0, 0.03), 7)
	m.turned([[0.0, -0.075 * k], [0.0115 * k, -0.075 * k], [0.0115 * k, -0.075 * k], [0.0078 * k, -0.03 * k], [0.0068 * k, -0.02 * k], [0.0, -0.019 * k]], Transform3D(Basis(), at), _is(CORD, FRINGE), 8)


# Threads left hanging out of every torn edge.
static func _fray(m: Make) -> void:
	for r: Array in m.rims:
		var a: Vector3 = r[0]
		var b: Vector3 = r[1]
		var col: Color = r[3]
		col.a = 1.0
		var len := a.distance_to(b)
		var many := len / 0.0128
		var n := int(many) + (1 if m.rng.randf() < fposmod(many, 1.0) else 0)
		for i in n:
			var p := a.lerp(b, m.rng.randf())
			var into: Vector3 = r[2]
			var long := 0.008 + 0.045 * pow(m.rng.randf(), 3.0)
			var way := (into + Vector3(m.rng.randf_range(-0.5, 0.5), m.rng.randf_range(-0.5, 0.2), m.rng.randf_range(-0.5, 0.5))).normalized()
			var mid := p + way * long * 0.55
			var end := mid + (way + Vector3.DOWN * 0.8).normalized() * long * 0.5
			var flat := way.cross(Vector3(0.3, 0.2, 1.0)).normalized() * 0.0011
			var nr := way.cross(flat).normalized()
			if nr.y < 0.0:
				nr = -nr
			p -= way * 0.004
			var q := [m.put(p - flat, nr, col, Vector2(p.x + p.z, p.y)), m.put(p + flat, nr, col, Vector2(p.x + p.z, p.y)), m.put(mid + flat, nr, col, Vector2(p.x, p.y)), m.put(mid - flat, nr, col, Vector2(p.x, p.y)), m.put(end, nr, col, Vector2(p.x, p.y))]
			m.quad(q[0], q[1], q[2], q[3])
			m.tri(q[3], q[2], q[4])


# ---- mended: patches sewn on and a rip drawn together

static func _on(f: int, x: float, y: float, cond: int, lift := 0.0) -> Vector3:   # (x from the middle of side f, y up its slope)
	var t := y / SLOPE
	var s := x / (E * (1.0 - t)) * 0.5 + 0.5
	return roof(f, s, t, cond) + _roof_normal(f, s, t, cond) * lift


static func _mends(m: Make, cond: int) -> void:
	# side, where, half its size, its turn, its cloth
	var patches := [[0, 0.30, 0.46, Vector2(0.135, 0.115), 0.12, SECOND], [1, -0.33, 0.88, Vector2(0.10, 0.12), -0.2, MAIN], [2, -0.52, 0.40, Vector2(0.15, 0.12), -0.08, CORD],
			[3, 0.62, 0.34, Vector2(0.12, 0.13), 0.22, SECOND], [0, -0.78, 0.30, Vector2(0.10, 0.09), -0.15, TRIM]]
	if cond == 2:
		patches = [[0, 0.30, 0.46, Vector2(0.135, 0.115), 0.12, SECOND], [1, -0.22, 1.02, Vector2(0.09, 0.10), -0.2, CORD], [2, -0.62, 0.36, Vector2(0.15, 0.12), -0.08, TRIM]]
	for e: Array in patches:
		var half: Vector2 = e[3]
		var ids := []
		for j in 7:
			var row := []
			for i in 7:
				var l := Vector2(i / 3.0 - 1.0, j / 3.0 - 1.0)
				# (cut by eye: no side quite straight)
				var q := Vector2(l.x * half.x * (1.0 + 0.06 * _wave(l.y * 2.0 + e[1] * 9.0)), l.y * half.y * (1.0 + 0.07 * _wave(l.x * 2.0 + e[2] * 9.0))).rotated(e[4])
				var edge := maxf(absf(l.x), absf(l.y))
				var x: float = e[1] + q.x
				var y: float = e[2] + q.y
				var at := _on(e[0], x, y, cond, 0.0058 + 0.0035 * (1.0 - pow(edge, 4.0)) * (0.6 + 0.4 * _wave(l.x * 3.0 + l.y * 2.0)))
				row.append(m.put(at, _roof_normal(e[0], x / (E * (1.0 - y / SLOPE)) * 0.5 + 0.5, y / SLOPE, cond), _is(e[5], PATCH), l * half, Vector2(half.x - absf(l.x) * half.x, half.y - absf(l.y) * half.y)))
			ids.append(row)
		for j in 6:
			for i in 6:
				m.quad(ids[j][i], ids[j][i + 1], ids[j + 1][i + 1], ids[j + 1][i])
		# its stitches: over the edge, all the way round
		var round := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
		for k in 4:
			var a: Vector2 = round[k] * half
			var b: Vector2 = round[(k + 1) % 4] * half
			var n := roundi(a.distance_to(b) / 0.027)
			var into := Vector2(-(b - a).y, (b - a).x).normalized()
			for i in n:
				var c := a.lerp(b, (i + 0.5 + 0.2 * _wave(i * 3.3 + k)) / n)
				var lean := (b - a).normalized() * 0.004
				_stitch(m, e[0], (c + into * 0.011 + lean).rotated(e[4]) + Vector2(e[1], e[2]), (c - into * 0.008 - lean).rotated(e[4]) + Vector2(e[1], e[2]), cond)
	# a rip drawn together with crossed stitches
	var line := []
	for i in 13:
		line.append(Vector2(0.10 + 0.03 * sin(i * 0.9), 0.55 + i * 0.042) if cond == 1 else Vector2(0.62 + 0.02 * sin(i * 0.9), 0.62 + i * 0.030))
	var pts := []
	for q: Vector2 in line:
		pts.append(_on(3 if cond == 1 else 0, q.x, q.y, cond, 0.0015))
	m.tube(pts, 0.0038, _is(MAIN, ROPED, 0.55, 0.03), 5)
	for i in line.size() - 1:
		for lean: float in [-1.0, 1.0]:
			var c: Vector2 = (line[i] + line[i + 1]) * 0.5
			_stitch(m, 3 if cond == 1 else 0, c + Vector2(-0.019, -0.013 * lean), c + Vector2(0.019, 0.013 * lean), cond)


static func _stitch(m: Make, f: int, a: Vector2, b: Vector2, cond: int) -> void:
	m.tube([_on(f, a.x, a.y, cond, 0.001), _on(f, (a.x + b.x) * 0.5, (a.y + b.y) * 0.5, cond, 0.0085), _on(f, b.x, b.y, cond, 0.001)], 0.0019, _is(ROPE, ROPED, 1.1, 0.019), 4, false)


# ---- the hips' cords, the cap and the finial

static func _hips_and_cap(m: Make, cond: int) -> void:
	for f in 4:
		var pts := []
		for i in 15:
			pts.append(roof(f, 1.0, i / 14.0 * 0.95, cond) + Vector3.UP * 0.0105)
		m.tube(pts, 0.0095, _is(TRIM, ROPED, 1.0, 0.095), 6)
		# a leather corner where the pole comes through, with a brass eye
		var way := _side(f) * Vector3(1, 0, 1)
		var top := roof(f, 1.0, 1.0 - PX / E, cond)
		var up := (Vector3.UP * E + way.normalized() * 0.3).normalized()
		var side := up.cross(way).normalized()
		m.turned([[0.0, -0.002], [0.066, -0.002], [0.069, 0.006], [0.069, 0.006], [0.058, 0.0145], [0.058, 0.0145], [0.047, 0.0165], [0.0, 0.0175]], Transform3D(Basis(side, up, side.cross(up)), top), _is(ASH, WOOD, 0.45), 16)
		m.tube(range(17).map(func(i: int) -> Vector3: return top + up * 0.0165 + (side * cos(i * TAU / 16.0) + side.cross(up) * sin(i * TAU / 16.0)) * 0.046), 0.0055, _is(GILT, GOLD), 6, false)
	# the cap: eight tongues over the top of the cloth
	var n := 48
	var rings := []
	for j in 5:
		var row := []
		for i in n + 1:
			var a := TAU * i / n
			var u := fposmod(a / TAU * 8.0, 1.0) * 2.0 - 1.0
			var r := (0.245 - 0.085 * pow(absf(u), 2.2)) * j / 4.0
			row.append(_cap(a, maxf(r, 0.004), j / 4.0, cond))
		rings.append(row)
	var ids := []
	for j in 5:
		var row := []
		for i in n + 1:
			var dx: Vector3 = rings[j][(i + 1) % n] - rings[j][(i + n - 1) % n]
			var dy: Vector3 = rings[mini(j + 1, 4)][i] - rings[maxi(j - 1, 0)][i]
			var nr := dx.cross(dy).normalized()
			row.append(m.put(rings[j][i], nr if nr.y > 0.0 else -nr, _is(TRIM, PATCH), Vector2(i * 0.03, j * 0.06), Vector2(0.5, 0.5)))
		ids.append(row)
	for j in 4:
		for i in n:
			m.quad(ids[j][i], ids[j][i + 1], ids[j + 1][i + 1], ids[j + 1][i])
	m.tube(rings[4], 0.0052, _is(CORD, ROPED, 1.0, 0.052), 5, false)
	# the finial: a turned stem and an onion, gilt
	var y0 := YP - 0.035
	m.turned([[0.0, 0.0], [0.05, 0.0], [0.052, 0.012], [0.04, 0.024], [0.027, 0.03], [0.022, 0.042], [0.03, 0.05], [0.031, 0.055], [0.021, 0.062], [0.024, 0.07], [0.036, 0.083],
			[0.041, 0.097], [0.037, 0.112], [0.022, 0.126], [0.009, 0.134], [0.0055, 0.142], [0.0, 0.148]], Transform3D(Basis(), Vector3(0, y0, 0)), _is(GILT, GOLD), 18)


static func _cap(a: float, r: float, j: float, cond: int) -> Vector3:
	var x := cos(a) * r
	var z := sin(a) * r
	var f := 0                 # (whose side it is over)
	if absf(x) > absf(z):
		f = 1 if x > 0.0 else 3
	elif z < 0.0:
		f = 2
	var q := _side(f).inverse() * Vector3(x, 0, z)
	var t := 1.0 - q.z / E
	var under := roof(f, clampf(q.x / q.z, -1.0, 1.0) * 0.5 + 0.5, t, cond).y
	return Vector3(x, under + 0.0085 + (0.0045 + 0.0035 * sin(a * 16.0)) * j + 0.006 * (1.0 - j), z)


# ---- poles, rails, rafters, the boss

static func _frame(m: Make, _cond: int) -> void:
	var ash := _is(ASH, WOOD)
	for f in 4:
		var b := _side(f)
		var at := b * Vector3(PX, 0, PX)
		var top := roof(f, 1.0, 1.0 - PX / E).y
		# (an iron shoe, the pole a little thinner to the top, a turned knob over the cloth)
		m.turned([[0.0, 0.0], [PR + 0.006, 0.0], [PR + 0.006, 0.0], [PR + 0.006, 0.12], [PR + 0.006, 0.12], [PR + 0.001, 0.125], [0.0, 0.126]], Transform3D(Basis(), at), _is(IRON, METAL), 14)
		m.turned([[PR, 0.12], [PR + 0.001, 0.8], [PR - 0.003, 1.6], [PR - 0.006, top + 0.02]], Transform3D(Basis(), at), ash, 14)
		m.turned([[0.0, 0.0], [0.034, 0.0], [0.041, 0.008], [0.041, 0.014], [0.028, 0.022], [0.021, 0.032], [0.024, 0.04], [0.036, 0.054], [0.040, 0.07], [0.035, 0.088], [0.02, 0.101], [0.0, 0.106]], Transform3D(Basis(), at + Vector3.UP * (top + 0.017)), _is(GILT, GOLD), 14)
		# the rail to the next pole, and the rafter up under the hip
		var y := YE - 0.075
		m.tube([b * Vector3(-PX, y, PX), b * Vector3(PX, y, PX)], 0.019, ash, 8, false)
		m.tube([at + Vector3.UP * (top - 0.055), Vector3(0, YP - 0.075, 0) + at.normalized() * 0.05], 0.018, ash, 8, false)
		# both lashed to the pole
		for e: Array in [[y, 0.045], [top - 0.05, 0.03]]:
			for q in 3:
				var c: Vector3 = at + Vector3.UP * (e[0] - e[1] * 0.5 + q * 0.013)
				m.tube(range(11).map(func(i: int) -> Vector3: return c + Vector3(cos(i * TAU / 10.0), 0.12 * sin(i * TAU / 10.0 + f), sin(i * TAU / 10.0)) * (PR + 0.004)), 0.0062, _is(ROPE, ROPED, 1.0, 0.062), 4, false)
	m.turned([[0.0, -0.075], [0.012, -0.068], [0.018, -0.055], [0.010, -0.042], [0.022, -0.034], [0.055, -0.03], [0.075, -0.015], [0.078, 0.01], [0.070, 0.03], [0.0, 0.034]], Transform3D(Basis(), Vector3(0, YP - 0.085, 0)), ash, 16)


# ---- a curtain drawn back to its pole

static func _drape(f: int, q: float, y: float, cond: int) -> Vector3:
	var b := _side(f)
	# along the rail each way from the pole, round its outer side (x, z from the pole, out +)
	var reach := 0.40 if y > TIE else 0.20
	var off := 0.048 if y > TIE else 0.062
	var w := (q * 2.0 - 1.0)
	var flat := Vector2(off - maxf(w, 0.0) * 0.0, off)
	var run := (absf(w) - 0.16) / 0.84
	if run > 0.0:
		flat = Vector2(off - run * (reach + off), off) if w < 0.0 else Vector2(off, off - run * (reach + off))
	else:   # (round the corner)
		var a := PI * 0.25 + (w / 0.16) * -PI * 0.25
		flat = Vector2(off, off) + Vector2(cos(a) - 0.7, sin(a) - 0.7) * 0.02
	var an := PI * 0.25 - w * PI * 0.80
	var tied := Vector2(cos(an), sin(an)) * 0.058
	var k := pow(clampf((y - TIE) / (YE - 0.06 - TIE), 0.0, 1.0), 1.35) if y > TIE else pow(clampf((TIE - y) / TIE, 0.0, 1.0), 0.8)
	var at := tied.lerp(flat, k)
	var e := 0.01
	# the pleats: across the way it runs
	var way := (tied.lerp(flat, k)).normalized() if absf(w) < 0.16 else (Vector2(0, 1) if w < 0.0 else Vector2(1, 0))
	way = Vector2(cos(an), sin(an)).lerp(way, k).normalized()
	var deep := lerpf(0.012, 0.019 if y > TIE else 0.025, k) * (0.8 + 0.35 * _wave(q * 9.0 + f * 3.0, 1.0))
	at += way * deep * sin(q * TAU * 9.5 + 0.5 * sin(y * 2.3 + q * 7.0) + f + e)
	at += way * 0.02 * sin(clampf((TIE - y) / 0.5, 0.0, 1.0) * PI) * (1.0 + 0.3 * cond)   # (full just under the tie)
	return b * Vector3(PX + at.x, y, PX + at.y)


static func _curtain(m: Make, f: int, cond: int) -> void:
	var cols := 50
	var ys := [YE - 0.07, 2.08, 1.88, 1.68, 1.5, 1.34, 1.23, TIE + 0.02, TIE - 0.03, 1.02, 0.88, 0.7, 0.52, 0.34, 0.18]
	var ids := []
	var hem := []
	for i in cols + 1:
		var q := float(i) / cols
		var low := 0.012 + 0.012 * absf(_wave(q * 12.0 + f))
		if cond == 1:
			low += 0.018 * absf(_wave(q * 31.0 + f, 2.0))
		elif cond == 2:   # (ragged, one of them torn off at the knee)
			low = [0.10, 0.46, 0.06, 0.20][f] + 0.16 * absf(_wave(q * 6.0 + f * 5.0, 4.0)) + 0.09 * absf(_wave(q * 19.0 + f, 2.0))
		var col := []
		for y: float in ys + [0.0]:
			col.append(_drape(f, q, maxf(y, low) if y < 0.2 or y < low else y, cond))
		hem.append(_drape(f, q, low, cond))
		col[-1] = hem[-1]
		ids.append(col)
	var rows := ys.size()
	var pole := _side(f) * Vector3(PX, 0, PX)
	var put := []
	for i in cols + 1:
		var a := []
		for j in rows + 1:
			var dx: Vector3 = ids[mini(i + 1, cols)][j] - ids[maxi(i - 1, 0)][j]
			var dy: Vector3 = ids[i][maxi(j - 1, 0)] - ids[i][mini(j + 1, rows)]
			var nr := dy.cross(dx).normalized()   # (out, all the way round the pole)
			var p: Vector3 = ids[i][j]
			var depth := sin(float(i) / cols * TAU * 9.5 + f)
			a.append(m.put(p, nr, _is(MAIN, CURTAIN, 0.72 + 0.28 * depth, clampf(1.0 - (p.y - (hem[i] as Vector3).y) / 0.05, 0.0, 1.0) if cond == 2 else 0.0), Vector2(float(i) / cols * 1.5, p.y), Vector2(0.0, p.y - (hem[i] as Vector3).y)))
		put.append(a)
	for i in cols:
		for j in rows:
			m.quad(put[i][j], put[i + 1][j], put[i + 1][j + 1], put[i][j + 1])
		if cond == 2:
			m.rims.append([hem[i], hem[i + 1], Vector3.DOWN, _is(MAIN, CURTAIN)])
	if cond < 2:
		m.tube(hem.map(func(p: Vector3) -> Vector3: return p + Vector3.UP * 0.004), 0.0045, _is(TRIM, ROPED, 1.0, 0.045), 4)
	# its cord: twice round, knotted outside, a tassel on each end
	var o := (_side(f) * Vector3(1, 0, 1)).normalized()
	var side := o.cross(Vector3.UP)
	for q in 2:
		m.tube(range(17).map(func(i: int) -> Vector3: return pole + Vector3.UP * (TIE + 0.004 + q * 0.017) + (o * cos(i * TAU / 16.0) + side * sin(i * TAU / 16.0)) * 0.073), 0.0095, _is(CORD, ROPED, 1.0, 0.095), 6, false)
	var knot := pole + o * 0.083 + Vector3.UP * (TIE + 0.01)
	m.turned([[0.0, -0.017], [0.013, -0.012], [0.018, 0.0], [0.013, 0.012], [0.0, 0.017]], Transform3D(Basis(), knot), _is(CORD, ROPED, 0.9, 0.095), 8)
	for sx: float in [-1.0, 1.0]:
		if cond == 2 and sx > 0.0 and f != 1:
			continue
		var end := knot + side * sx * 0.03 + o * 0.012 + Vector3.DOWN * (0.13 + 0.025 * sx)
		m.tube([knot, knot + side * sx * 0.022 + o * 0.016 + Vector3.DOWN * 0.03, end], 0.0055, _is(CORD, ROPED, 1.0, 0.055), 5)
		_tassel(m, end, 0.10)


# ---- a guy rope

static func _guy(m: Make, f: int, cond: int) -> void:
	var b := _side(f)
	var top := b * Vector3(PX + 0.078, YE - 0.075, PX + 0.078)
	var foot := b * Vector3(1.512, 0.075, 1.512)
	var rope := _is(ROPE, ROPED, 1.0, 0.062)
	var out := (b * Vector3(1, 0, 1)).normalized()
	# its loop round the pole's head
	m.tube([b * Vector3(PX - 0.03, YE - 0.07, PX + 0.045), top, b * Vector3(PX + 0.045, YE - 0.07, PX - 0.03)], 0.0062, rope, 5)
	var snapped := cond == 2 and f == 1
	if snapped:
		var pts := []
		for i in 8:
			pts.append(top + out * (0.012 + 0.015 * sin(i * 0.9)) + Vector3.DOWN * i * 0.085)
		m.tube(pts, 0.0062, rope, 6)
		var tail: Vector3 = pts[-1]
		for i in 7:
			var w := Vector3(m.rng.randf_range(-1, 1), -2.2, m.rng.randf_range(-1, 1)).normalized()
			m.tube([tail, tail + w * 0.03, tail + w * 0.045 + Vector3.DOWN * 0.012], 0.0013, _is(ROPE, ROPED, 1.05, 0.013), 3, false)
		m.tube([foot, foot + Vector3.UP * 0.02 - out * 0.05, Vector3(foot.x, 0.012, foot.z) - out * 0.12 + out.cross(Vector3.UP) * 0.05, Vector3(foot.x, 0.008, foot.z) - out * 0.19 + out.cross(Vector3.UP) * 0.02], 0.0062, rope, 5)
	else:
		m.tube([top, top.lerp(foot, 0.5) - out * 0.004 * (1 + cond * 3), foot], 0.0062, rope, 6)
		# the runner that draws it tight, the rope doubled through it down to the peg
		var way := (foot - top).normalized()
		var at := top.lerp(foot, 0.66)
		var flat := way.cross(out).normalized()
		_block(m, at, Vector3(0.020, 0.085, 0.011), Basis(flat, -way, flat.cross(-way)), _is(ASH, WOOD, 0.9))
		m.tube([at + way * 0.035 + flat * 0.004, at.lerp(foot, 0.5) + flat * 0.017, foot + flat * 0.006], 0.0056, rope, 5)
	# the peg, driven in leaning away
	var lean := (Vector3.UP * 1.0 + out * (0.10 if not snapped else 0.02)).normalized()
	var s := lean.cross(out).normalized()
	var peg := Transform3D(Basis(s, lean, s.cross(lean)), Vector3(foot.x, 0.0, foot.z) - out * 0.008)
	m.turned([[0.0, 0.0], [0.0145, 0.0], [0.0145, 0.0], [0.0165, 0.066], [0.0125, 0.071], [0.0125, 0.082], [0.0165, 0.087], [0.0175, 0.112], [0.0175, 0.112], [0.0145, 0.12], [0.0, 0.122]], peg, _is(ASH, WOOD, 0.75), 9)
	for q in 2:
		m.tube(range(9).map(func(i: int) -> Vector3: return peg * (Vector3(cos(i * TAU / 8.0) * 0.0165, 0.073 + q * 0.008, sin(i * TAU / 8.0) * 0.0165))), 0.0052, rope, 5, false)


# A small block with its edges taken off.
static func _block(m: Make, at: Vector3, s: Vector3, b: Basis, col: Color) -> void:
	var c := minf(0.003, minf(s.x, minf(s.y, s.z)) * 0.3)   # (its bevels: never more than there is of it)
	var h := s * 0.5
	for ax in 3:
		for sg: float in [-1.0, 1.0]:
			var nr := Vector3.ZERO
			nr[ax] = sg
			var u := (ax + 1) % 3
			var w := (ax + 2) % 3
			var ids := []
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var p := Vector3.ZERO
				p[ax] = sg * h[ax]
				p[u] = q.x * (h[u] - c)
				p[w] = q.y * (h[w] - c)
				var soft := nr
				soft[u] = q.x * 0.35
				soft[w] = q.y * 0.35
				ids.append(m.put(at + b * p, (b * soft).normalized(), col, Vector2(p.y, p.x + p.z)))
			m.quad(ids[0], ids[1], ids[2], ids[3])
	# (the bevels: every edge)
	for ax in 3:
		var u := (ax + 1) % 3
		var w := (ax + 2) % 3
		for su: float in [-1.0, 1.0]:
			for sw: float in [-1.0, 1.0]:
				var ids := []
				for e: Array in [[-1.0, 0], [1.0, 0], [1.0, 1], [-1.0, 1]]:
					var p := Vector3.ZERO
					p[ax] = e[0] * (h[ax] - c)
					p[u] = su * (h[u] - (c if e[1] == 1 else 0.0))
					p[w] = sw * (h[w] - (0.0 if e[1] == 1 else c))
					var nr := Vector3.ZERO
					nr[u] = su
					nr[w] = sw
					ids.append(m.put(at + b * p, (b * nr).normalized(), col, Vector2(p.y, p.x + p.z)))
				m.quad(ids[0], ids[1], ids[2], ids[3])
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var sg := Vector3(sx, sy, sz)
				var ids := []
				for ax in 3:
					var p := sg * (h - Vector3.ONE * c)
					p[ax] = sg[ax] * h[ax]
					ids.append(m.put(at + b * p, (b * sg).normalized(), col, Vector2(p.y, p.x)))
				m.tri(ids[0], ids[1], ids[2])


# ---------------------------------------------------------------- what is solid (never drawn; the same for every condition)

static func _solid() -> ArrayMesh:
	var m := Make.new()
	for f in 4:
		var ids := []
		for j in 7:
			var row := []
			for i in 9:
				row.append(m.put(roof(f, i / 8.0, j / 6.0, 0, true), Vector3.UP, Color.WHITE, Vector2.ZERO))
			ids.append(row)
		for j in 6:
			for i in 8:
				m.quad(ids[j][i], ids[j][i + 1], ids[j + 1][i + 1], ids[j + 1][i])
		var b := _side(f)
		for i in 6:
			var e := []
			for s: float in [i / 6.0, (i + 1) / 6.0]:
				for y: float in [0.0, 0.26]:
					e.append(m.put(_hang(f, s, y, 0), b * Vector3(0, 0, 1), Color.WHITE, Vector2.ZERO))
			m.quad(e[0], e[1], e[3], e[2])
		# the pole and the curtain gathered round it
		m.turned([[0.0, 0.0], [0.135, 0.0], [0.115, 0.4], [0.078, TIE], [0.10, 1.75], [0.12, 2.25], [0.05, 2.36], [0.036, 2.52], [0.0, 2.53]], Transform3D(Basis(), b * Vector3(PX, 0, PX)), Color.WHITE, 8)
	m.turned([[0.0, YP - 0.04], [0.05, YP - 0.04], [0.03, YP + 0.03], [0.04, YP + 0.062], [0.0, YP + 0.113]], Transform3D(), Color.WHITE, 8)
	for i in m.v.size():
		m.v[i] = Vector3(clampf(m.v[i].x, -SIZE.x * 0.5, SIZE.x * 0.5), minf(m.v[i].y, SIZE.y), clampf(m.v[i].z, -SIZE.z * 0.5, SIZE.z * 0.5))
	return m.mesh()


# ---------------------------------------------------------------- the substances

const SHADER := """
shader_type spatial;
render_mode diffuse_burley, cull_disabled;
uniform vec3 dyes[8];
uniform int cond = 0;                 // 0 new, 1 weathered, 2 tattered
varying vec3 lp;
varying vec3 ln;
""" + FS.NOISE + WoodGrain.GLSL + """
void vertex() { lp = VERTEX; ln = NORMAL; }
float seen(float f, float w) { return 1.0 - smoothstep(0.25, 0.9, f * w); }
float line(float x, float w) { return 1.0 - smoothstep(w * 0.4, w, abs(x)); }
vec3 bump(vec3 nn, vec3 v, float h) {
	vec3 dx = dFdx(v); vec3 dy = dFdy(v);
	vec3 r1 = cross(dy, nn); vec3 r2 = cross(nn, dx);
	float det = dot(dx, r1);
	return normalize(abs(det) * nn - sign(det) * (dFdx(h) * r1 + dFdy(h) * r2));
}
// something bright for gold to show, as fine_shaders.gd has it
float room(vec3 rv) {
	float up = smoothstep(-0.3, 0.7, rv.y);
	float hor = exp(-pow(abs((rv.y - 0.02) / 0.3), 2.0));
	float win = exp(-pow(abs((atan(rv.x, rv.z) + 0.75) / 0.3), 2.0)) * smoothstep(-0.1, 0.25, rv.y);
	return mix(0.42, 1.0, up) - 0.34 * hor + 0.55 * win;
}
void fragment() {
	int what = int(COLOR.g * 10.0 + 0.5);
	vec3 col = dyes[int(COLOR.r * 10.0 + 0.5)];
	float worn = COLOR.a;
	float u = UV.x; float v = UV.y;
	float w = max(fwidth(u), fwidth(v)) + 1e-6;
	float hh = 0.0; float rough = 0.93; float spec = 0.12; float metal = 0.0;
	vec3 back = vec3(0.0);
	float old = cond == 0 ? 0.0 : (cond == 1 ? 0.75 : 1.0);
	float grey = dot(col, vec3(0.3, 0.55, 0.15));
	if (what <= 3) {                        // ---- canvas
		float k = seen(420.0, w);
		float over = sin(u * 2300.0) * sin(v * 2300.0) * k;
		float slub = n3(vec3(u * 18.0, v * 240.0, 1.0)) * 0.5 + n3(vec3(u * 240.0, v * 18.0, 5.0)) * 0.5;
		slub = mix(0.5, slub, seen(120.0, w));
		float broad = fb(vec3(u * 2.1, v * 1.4, 3.0 + float(what)));
		float fine = seen(90.0, w);
		// what the weather did to it, before anything is sewn over
		float sun = what == 0 ? 1.0 : 0.62;
		if (!FRONT_FACING) { sun *= 0.45; }
		float bleach = old * sun * (0.24 + 0.42 * smoothstep(0.25, 0.75, fb(vec3(u * 1.1, v * 0.8, 9.0))));
		col = mix(col, mix(vec3(grey), vec3(0.80, 0.76, 0.66), 0.55) * (0.78 + 0.3 * grey), bleach);
		float streak = n3(vec3(u * 17.0, v * 1.1, 3.0)) * 0.6 + n3(vec3(u * 51.0, v * 2.6, 6.0)) * 0.4;
		col *= 1.0 - old * 0.34 * smoothstep(0.48, 0.8, streak);
		float pool = fb(vec3(u * 1.9, v * 1.7, 14.0));
		float wob = (n3(vec3(u * 14.0, v * 14.0, 11.0)) - 0.5) * 0.045;
		float ring = (line(pool + wob - 0.545, 0.013) + 0.7 * line(pool + wob - 0.60, 0.010)) * (0.35 + 0.65 * smoothstep(0.3, 0.7, n3(vec3(u * 5.0, v * 5.0, 31.0))));
		col = mix(col, col * vec3(0.66, 0.54, 0.38), clamp(ring, 0.0, 1.0) * 0.30 * old);
		col = mix(col, col * vec3(0.88, 0.80, 0.65), smoothstep(0.47, 0.62, pool + wob) * 0.75 * old);
		float damp = what == 0 ? smoothstep(0.75, 0.0, v) : (what == 1 ? 0.7 : smoothstep(1.0, 0.0, lp.y));
		float cloud = smoothstep(0.44, 0.74, fb(vec3(u * 3.4, v * 3.4, 21.0)));
		float dots = smoothstep(0.52, 0.86, n3(vec3(mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * UV * 210.0, 2.0)) * 0.5 + n3(vec3(mat2(vec2(0.45, 0.89), vec2(-0.89, 0.45)) * UV * 118.0, 8.0)) * 0.5);
		float mould = cloud * mix(0.24, 0.12 + 0.8 * dots, seen(150.0, w));
		col = mix(col, vec3(0.20, 0.215, 0.16), mould * (0.22 + 0.5 * damp) * old);
		if (cond == 2) {
			float soot = smoothstep(0.4, 0.75, fb(vec3(u * 1.5 + 4.0, v * 1.2, 33.0)));
			col = mix(col, col * vec3(0.50, 0.46, 0.41), soot * 0.72);
		}
		if (what == 2 || what == 1) {       // (mud up from the ground, grime along a hem)
			float mud = smoothstep(0.50, 0.0, lp.y + (n3(vec3(u * 9.0, v * 5.0, 8.0)) - 0.5) * 0.35);
			col = mix(col, vec3(0.31, 0.24, 0.16) * (0.75 + 0.5 * slub), mud * (0.10 + 0.55 * old));
		}
		// the cloth itself
		col *= 0.70 + 0.20 * slub + 0.20 * broad + 0.05 * over;
		hh = over * 0.00022 + slub * 0.0004 * fine + broad * 0.0016;
		if (what == 0) {                    // a flat-felled seam down one side of every gore, two rows of stitches
			float d = UV2.y - UV2.x;
			float aw = fwidth(UV2.x) + 1e-6;
			float vis = 1.0 - smoothstep(0.004, 0.016, aw);
			float lap = 1.0 - smoothstep(0.0165, 0.0165 + max(aw, 0.0012), d);
			float edge = line(d - 0.0172, 0.0022 + aw) ;
			float dash = smoothstep(0.18, 0.34, abs(fract(v * 118.0) - 0.5) * 2.0 * 0.9);
			float th = (line(d - 0.0038, 0.0013 + aw * 0.6) + line(d - 0.0128, 0.0013 + aw * 0.6)) * dash;
			col *= 1.0 - 0.30 * edge * mix(0.4, 1.0, vis);
			col = mix(col, mix(col, vec3(0.86, 0.80, 0.66), 0.6), clamp(th, 0.0, 1.0) * vis * 0.85);
			hh += (lap * 0.0011 + th * 0.0005) * vis;
			col *= 1.0 - 0.10 * smoothstep(0.03, 0.0, UV2.y - abs(UV2.x)) * (1.0 - lap);
		} else if (what == 1) {             // the valance: a braid along the top of it, a turned hem
			float aw = fwidth(v) + 1e-6;
			float vis = 1.0 - smoothstep(0.004, 0.016, aw);
			float band = 1.0 - smoothstep(0.030, 0.030 + max(aw, 0.001), v);
			float zz = abs(fract(u * 32.0) - 0.5) * 2.0;
			float chev = smoothstep(0.35, 0.5, abs(fract(v * 58.0 + zz * 0.85) - 0.5) * 2.0);
			vec3 gal = mix(dyes[2] * 0.62, dyes[2] * 1.12, mix(0.6, chev, vis));
			gal = mix(gal, mix(vec3(dot(gal, vec3(0.33))), gal, 0.45) * 0.85, old * 0.8);
			gal *= 1.0 - 0.35 * line(v - 0.0285, 0.0025 + aw) - 0.2 * line(v - 0.015, 0.002 + aw) * vis;
			col = mix(col, gal, band);
			hh += band * (0.0012 + 0.0007 * chev * vis);
			float hem = UV2.y;
			float st = line(hem - 0.0125, 0.0012 + aw * 0.6) * smoothstep(0.2, 0.4, abs(fract(u * 120.0) - 0.5) * 2.0) * (1.0 - step(0.001, worn));
			col = mix(col, mix(col, vec3(0.86, 0.80, 0.66), 0.6), st * vis * 0.8);
			hh += (1.0 - smoothstep(0.014, 0.016, hem)) * 0.0007 * vis;
		} else if (what == 3) {             // a patch: another cloth, turned under all round
			float d = min(UV2.x, UV2.y);
			col *= 0.88 + 0.14 * n3(vec3(u * 30.0, v * 30.0, 4.0));
			col *= 1.0 - 0.34 * (1.0 - smoothstep(0.0, 0.005, d));
			hh += smoothstep(0.0, 0.004, d) * 0.0012 - line(d - 0.012, 0.003) * 0.0006;
		} else {
			col *= 1.0;
		}
		// worn through at the edge of a rip: pale, its threads apart
		float bare = worn * worn;
		col = mix(col, mix(vec3(grey) * 0.75 + 0.18, col, 0.45) * (0.8 + 0.4 * n3(vec3(u * 420.0, v * 30.0, 2.0))), bare * 0.75);
		hh += bare * n3(vec3(u * 210.0, v * 210.0, 7.0)) * 0.0008 * fine;
		col *= mix(0.45, 1.0, COLOR.b);
		back = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(1.6)) * 0.66;
	} else if (what == 4) {                 // ---- cord and rope
		float th = max(worn * 0.42, 0.012);
		float lay = u * 3.0 + v / th;
		float t = fract(lay);
		float k = 1.0 - smoothstep(0.12, 0.45, fwidth(lay));
		float ply = sqrt(max(sin(t * 3.14159), 0.0));
		float fib = n3(vec3(t * 9.0, v * 160.0, 3.0)) * seen(160.0, w);
		col = mix(col, mix(vec3(grey), vec3(0.62, 0.58, 0.50), 0.4) * 0.9, old * 0.55);
		col *= mix(0.84, 0.34 + 0.72 * ply, k) + 0.14 * fib;
		col *= COLOR.b;
		hh = ply * worn * 0.014 * k + fib * 0.0002;
		rough = 0.82; spec = 0.2;
	} else if (what == 5) {                 // ---- ash, oiled once
		vec2 g = vec2(u, v) + vec2(lp.x + lp.z, lp.z * 0.7) * 3.0;
		vec3 wg = wood_grain(g, 0.25 + 0.6 * old);
		float por = smoothstep(0.62, 0.8, n3(vec3(g.x * 26.0, g.y * 420.0, 2.0))) * seen(300.0, w);
		col = mix(col, vec3(0.50, 0.47, 0.42), old * 0.6);
		col *= (0.35 + 0.72 * wg.x) * (1.0 - 0.28 * por) * COLOR.b;
		col = mix(col, vec3(0.28, 0.23, 0.17), smoothstep(0.55, 0.12, lp.y) * (0.25 + 0.3 * old));
		hh = wg.y * 0.5 - por * 0.0002;
		rough = mix(0.55, 0.85, old); spec = 0.35;
	} else if (what == 6) {                 // ---- forged iron
		float n = fb(lp * 60.0);
		col *= 0.7 + 0.6 * n;
		float rust = smoothstep(0.62 - 0.22 * old, 0.75, fb(lp * 23.0 + 4.0));
		col = mix(col, vec3(0.36, 0.19, 0.10) * (0.7 + 0.5 * n), rust * (0.35 + 0.5 * old));
		metal = 0.5 * (1.0 - rust); rough = 0.55 + 0.3 * rust; spec = 0.5;
		hh = n * 0.0006;
	} else if (what == 7) {                 // ---- gilded wood
		vec3 rv = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz);
		float n = fb(lp * 45.0);
		float gone = smoothstep(0.80 - 0.22 * old, 0.85 - 0.22 * old, fb(lp * 62.0 + 8.0)) * step(0.5, float(cond));
		float rm = room(rv);
		col *= 0.18 + 1.05 * rm * rm;
		col = mix(col, vec3(1.0, 0.93, 0.74), smoothstep(1.05, 1.5, rm) * 0.7);
		col = mix(col, vec3(0.42, 0.16, 0.09) * (0.7 + 0.5 * n), gone * 0.85);   // (the red ground under the leaf)
		metal = 0.45 * (1.0 - gone); rough = mix(0.30 + 0.14 * n + 0.2 * old, 0.8, gone); spec = 0.6;
		hh = n * 0.0002 - gone * 0.0003;
	} else {                                // ---- a tassel's skirt
		float k = seen(60.0 / 0.05, w);
		float t = n3(vec3(v * 900.0, u * 12.0, 1.0));
		col = mix(col, mix(vec3(grey), vec3(0.60, 0.55, 0.45), 0.4) * 0.9, old * 0.55);
		col *= mix(0.8, 0.45 + 0.75 * t, k);
		hh = t * 0.0006 * k;
		rough = 0.7; spec = 0.25;
	}
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	BACKLIGHT = back;
	// (from behind, the sun through the cloth: whether it is in the shade is asked just over the cloth, or it shades itself in specks)
	if (what <= 3 && !FRONT_FACING) { LIGHT_VERTEX = VERTEX - NORMAL * 0.035; }
	NORMAL = bump(NORMAL, VERTEX, hh);
}
"""

static var _shader: Shader
static var _mats := {}      # style -> its material


static func material(style: int) -> ShaderMaterial:
	if not _mats.has(style):
		if _shader == null:
			_shader = load("res://scripts/shader_ahead.gd").of(SHADER)
		var c: Array = COLORS[style / CONDITIONS.size()]
		var dyes := []
		for d: Color in [c[1], c[2], c[3], c[4], Color(0.70, 0.60, 0.43), Color(0.70, 0.54, 0.36), Color(0.23, 0.22, 0.215), Color(0.86, 0.62, 0.25)]:
			dyes.append(Vector3(d.r, d.g, d.b))   # (as seen: a vector is left as it is)
		var m := ShaderMaterial.new()
		m.shader = _shader
		m.set_shader_parameter("dyes", PackedVector3Array(dyes))
		m.set_shader_parameter("cond", style % CONDITIONS.size())
		_mats[style] = m
	return _mats[style]
