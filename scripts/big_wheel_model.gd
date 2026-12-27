# What the big wheel looks like (big_wheel.gd says where everything is, what is solid and what rides). The carving, gilding and
# open work are drawn by mover_glsl.gd on flat panels; the shapes here are what you see from the side. The four looks:
#   Fairground  gold scrolls on red and cream, twisted brass posts, buttoned seat backs, a striped canopy with scalloped edge, parquet
#   Heavenly    an arcade of sky, fluted columns, a canopy edged with cloud, stars overhead, marble underfoot, halos in the rim
#   Hellish     wrought iron: pointed windows with fire behind them, a roof of scales hung with points, a grate over coals
#   Rusty       the Fairground's grandfather: faded, patched, a post of odd timber, stays and lamps missing
# Triangles go where there is one of a thing; a cabin (there are ten to fourteen) and what repeats round the rim get by on few.
extends RefCounted

const G = preload("res://scripts/mover_geo.gd")

enum {WALL_OUT, WALL_IN, VALANCE, CEILING, FLOOR, ROOF, BRACKET, RING, FRET, LEG, APRON, MEDAL, FLANGE, ARCH}   # (mover_glsl.gd WHEEL)
const LAMPS := 8          # on the rim, to a cabin
const CELLS := 6          # of open work, to a cabin

# per look: [cabins (take the "color"), rings, legs, boards, medallion, stone]
const PALETTE := [
	[Color(0.8, 0.12, 0.11), Color(0.12, 0.27, 0.53), Color(0.95, 0.925, 0.86), Color(0.6, 0.42, 0.26), Color(0.13, 0.29, 0.58), Color(0.66, 0.63, 0.59)],
	[Color(0.56, 0.77, 0.97), Color(0.98, 0.965, 0.92), Color(0.97, 0.96, 0.94), Color(0.86, 0.8, 0.71), Color(0.5, 0.73, 0.97), Color(0.9, 0.89, 0.87)],
	[Color(0.27, 0.055, 0.05), Color(0.15, 0.115, 0.12), Color(0.15, 0.115, 0.12), Color(0.27, 0.17, 0.14), Color(0.3, 0.035, 0.03), Color(0.26, 0.23, 0.23)],
	[Color(0.3, 0.52, 0.5), Color(0.56, 0.43, 0.34), Color(0.6, 0.6, 0.55), Color(0.5, 0.43, 0.35), Color(0.42, 0.33, 0.27), Color(0.55, 0.53, 0.5)],
]
const WEAR := [0.0, 0.0, 0.0, 0.75]

var w                     # the wheel (big_wheel.gd)
var W: GDScript           # ...its measures
var look := 0
var pal: Array
var cab := Vector3.ZERO
var floor_y := 0.0


func _init(wheel, look_: int) -> void:
	w = wheel
	W = wheel.get_script()
	look = look_
	pal = PALETTE[look]
	cab = W.CABIN
	floor_y = -W.HANG


# Sides that keep something this big round: nowhere more than 2.5 mm off.
static func _sides(r: float) -> int:
	return ceili(PI / acos(1.0 - 0.0025 / r))


static func _face(at: Vector3, out: Vector3) -> Transform3D:   # x along, y up, z the way it looks
	return Transform3D(Basis(Vector3.UP.cross(out).normalized(), Vector3.UP, out), at)


static func _rod(g: G, a: Vector3, b: Vector3, r: float, sides: int, caps := false) -> void:
	g.tube(PackedVector3Array([a, b]), [r], sides, false, caps)


static func _on(r: float, a: float, z: float) -> Vector3:
	return Vector3(cos(a) * r, sin(a) * r, z)


# ---------------------------------------------------------------- a cabin (about its pin)

func cabin_mesh() -> ArrayMesh:
	var g := G.new("wheel", look)
	var hx := cab.x * 0.5
	var hz := cab.z * 0.5
	var f := floor_y
	var low := f - cab.y
	# the floor, a moulding round it (its lip a hair under the floor's edge, or the two flicker), and its belly
	g.paint(pal[3])
	g.carved(Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3(0, f, 0)), Vector2(hx - 0.012, hz - 0.012), FLOOR, 1.0)
	g.paint(Color.WHITE, G.BRASS, 0.0, G.GILT_ROPE if look < 2 else 1.0)
	g.rim([Vector2(-0.013, f - 0.0004), Vector2(-0.002, f), Vector2(0.009, f - 0.012), Vector2(0.009, f - 0.03), Vector2(-0.003, f - 0.042)], hx, hz, true)
	g.paint(pal[0], G.PAINT, 1.0, 0.92)
	g.rim([Vector2(-0.003, f - 0.04), Vector2(-0.004, f - 0.066), Vector2(-0.03, f - 0.096), Vector2(-0.12, low + 0.004)], hx, hz, look != 2)
	g.carved(Transform3D(Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), Vector3(0, low + 0.004, 0)), Vector2(hx - 0.12, hz - 0.12), CEILING, -1.0)
	# the two ends: carved outside, upholstered inside, a rolled rail on top; open work over it
	var wall_z := hz - 0.066
	for x in [-1.0, 1.0]:
		var side := Vector3(x, 0, 0)
		g.paint(pal[0], G.PAINT, 1.0, 1.0)
		g.carved(_face(Vector3(x * (hx - 0.005), f + 0.4, 0), side), Vector2(wall_z, 0.41), WALL_OUT, 3.0 + x)
		g.carved(_face(Vector3(x * (hx - 0.074), f + 0.405, 0), -side), Vector2(wall_z, 0.405), WALL_IN, 5.0 + x)
		var cx: float = x * (hx - 0.04)
		g.paint(Color.WHITE, G.BRASS, 0.0, G.GILT_ROPE if look == 0 else 1.0)
		if look == 3:
			g.paint(Color(0.5, 0.47, 0.43), G.STEEL)
		_rod(g, Vector3(cx, f + W.WALL - 0.035, -hz + 0.05), Vector3(cx, f + W.WALL - 0.035, hz - 0.05), 0.042, 10)
		g.paint(pal[2])
		g.carved(_face(Vector3(cx, f + W.HEAD - 0.2 + 0.002, 0), side), Vector2(hz - 0.07, 0.2), ARCH, 2.0, true)
		for z in [-1.0, 1.0]:
			_post(g, Vector3(cx, f, z * (hz - 0.04)), x * z)
			# ...and in the corners of the long sides
			g.paint(pal[2])
			var c := Vector3(x * (hx - 0.075), f + W.HEAD + 0.002, z * (hz - 0.04))
			g.finish = G.PANEL
			g.par = Vector4(0.2, 0.2, BRACKET, 3.0)
			for back in [1.0, -1.0]:
				g.quad_uv(c, c + Vector3(-x * 0.2, 0, 0), c + Vector3(-x * 0.2, -0.2, 0), c + Vector3(0, -0.2, 0), Vector3(0, 0, back),
						Vector2.ZERO, Vector2(0.2, 0), Vector2(0.2, 0.2), Vector2(0, 0.2))
	_canopy(g, f + W.HEAD)
	# the axle it hangs from, out to the rings
	g.paint(Color(0.6, 0.6, 0.6), G.STEEL)
	for z in [-1.0, 1.0]:
		_rod(g, Vector3(0, 0.0, z * (W.ROOF.z * 0.5 - 0.03)), Vector3(0, 0.0, z * (W.RING_Z - 0.03)), 0.045, 10)
	return g.commit()


func _post(g: G, foot: Vector3, which: float) -> void:
	var tall: float = W.HEAD
	var top := foot + Vector3.UP * (tall + 0.02)
	var was: Transform3D = g.xf
	g.xf = was * Transform3D(Basis.IDENTITY, foot)
	match look:
		0:
			g.paint(Color.WHITE, G.TWIST)
			g.lathe([Vector2(0.029, 0.0), Vector2(0.029, tall + 0.01)], 8)
			g.paint(Color.WHITE, G.BRASS)
			g.lathe([Vector2(0.03, W.WALL + 0.004), Vector2(0.041, W.WALL + 0.02), Vector2(0.03, W.WALL + 0.036)], 9)
			g.lathe([Vector2(0.03, tall - 0.09), Vector2(0.036, tall - 0.068), Vector2(0.046, tall - 0.012), Vector2(0.046, tall + 0.004)], 10)
		1:
			g.paint(Color(0.99, 0.98, 0.95), G.PAINT)
			g.lathe([Vector2(0.033, 0.0), Vector2(0.027, tall - 0.08)], 10)
			g.paint(Color.WHITE, G.BRASS)
			g.lathe([Vector2(0.034, W.WALL + 0.002), Vector2(0.041, W.WALL + 0.014), Vector2(0.033, W.WALL + 0.028)], 9)
			g.lathe([Vector2(0.027, tall - 0.1), Vector2(0.034, tall - 0.084), Vector2(0.029, tall - 0.066), Vector2(0.047, tall - 0.012), Vector2(0.047, tall + 0.004)], 10)
		2:
			# a square bar, twisted; copper collars
			g.paint(Color(0.16, 0.125, 0.13), G.IRON)
			var rows := []
			for i in 9:
				var row := PackedVector3Array()
				var t := i / 8.0
				var a := TAU * 0.75 * clampf((t - 0.15) / 0.75, 0.0, 1.0)
				for k in 4:
					row.append(Vector3(cos(a + PI * 0.5 * k + PI * 0.25) * 0.036, tall * t + 0.01 * t, -sin(a + PI * 0.5 * k + PI * 0.25) * 0.036))
				rows.append(row)
			for i in 8:
				for k in 4:
					var a: Vector3 = rows[i][k]
					var b: Vector3 = rows[i][(k + 1) % 4]
					var c: Vector3 = rows[i + 1][(k + 1) % 4]
					var d: Vector3 = rows[i + 1][k]
					var n := Vector3(a.x + b.x, 0, a.z + b.z).normalized()
					var m := Vector3(c.x + d.x, 0, c.z + d.z).normalized()
					g.tri(a, b, c, n, n, m)
					g.tri(a, c, d, n, m, m)
			g.paint(Color.WHITE, G.BRASS)
			for y in [W.WALL + 0.012, tall - 0.05]:
				g.lathe([Vector2(0.034, y - 0.014), Vector2(0.046, y), Vector2(0.034, y + 0.014)], 10)
		_:
			if which < 0.0 and foot.x > 0.0:   # (one was replaced by what was at hand, wired on)
				g.paint(Color(0.55, 0.45, 0.34), G.BOARD)
				g.board(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, tall * 0.5, 0)), Vector3(0.062, 0.062, tall + 0.01), 91.0)
				g.paint(Color(0.55, 0.53, 0.5), G.STEEL)
				for y in [0.16, 0.7, W.WALL + 0.07, tall - 0.1]:
					g.rim([Vector2(-0.004, y + 0.012), Vector2(0.004, y + 0.01), Vector2(0.004, y - 0.01), Vector2(-0.004, y - 0.012)], 0.031, 0.031)
			else:
				g.paint(Color(0.52, 0.5, 0.46), G.STEEL)
				g.lathe([Vector2(0.03, 0.0), Vector2(0.03, tall + 0.01)], 8)
				for y in [W.WALL + 0.02, tall - 0.045]:
					g.lathe([Vector2(0.031, y - 0.022), Vector2(0.041, y - 0.018), Vector2(0.041, y + 0.018), Vector2(0.031, y + 0.022)], 8)
	g.xf = was


# The roof: flat enough to stand on, a lit ceiling let up into it, its edge hung all round.
func _canopy(g: G, y: float) -> void:
	var hx: float = W.ROOF.x * 0.5
	var hz: float = W.ROOF.z * 0.5
	var top: float = y + W.ROOF.y
	# from inside: a frame, a cove, the ceiling, its lamp
	if look == 3:
		g.paint(Color(0.62, 0.55, 0.42), G.LIT)
	else:
		g.paint(Color.WHITE, G.BRASS, 0.0, G.GILT_LAMPLIT)
	g.rim([Vector2(0.0, y + 0.004), Vector2(-0.13, y + 0.004)], hx, hz)
	g.paint(pal[0], G.LIT, 1.0, 0.95)
	g.rim([Vector2(-0.13, y + 0.004), Vector2(-0.121, y + 0.05), Vector2(-0.133, y + 0.096), Vector2(-0.17, y + 0.12)], hx, hz, true)
	g.carved(Transform3D(Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), Vector3(0, y + 0.12, 0)), Vector2(hx - 0.168, hz - 0.168), CEILING, 1.0)
	_lamp(g, y + 0.12)
	# on top
	g.paint(pal[0], G.PAINT, 1.0, 1.0)
	g.carved(Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3(0, top, 0)), Vector2(hx - 0.02, hz - 0.02), ROOF, 1.0)
	g.paint(Color.WHITE, G.BRASS, 0.0, G.GILT_ROPE if look < 2 else 1.0)
	if look == 3:
		g.paint(Color(0.5, 0.47, 0.43), G.STEEL)
	g.rim([Vector2(-0.022, top), Vector2(-0.004, top + 0.004), Vector2(0.011, top - 0.008), Vector2(0.013, top - 0.024), Vector2(0.002, top - 0.036)], hx, hz, true)
	# the housing that takes in the axle
	g.paint(pal[0], G.PAINT, 1.0, 0.85)
	var line := [Vector2(-0.1, 0.0), Vector2(-0.096, 0.06), Vector2(-0.066, 0.1), Vector2(0.0, 0.118), Vector2(0.066, 0.1), Vector2(0.096, 0.06), Vector2(0.1, 0.0)]
	var end := hz - 0.012
	for i in line.size() - 1:
		var a: Vector2 = line[i]
		var b: Vector2 = line[i + 1]
		var na := _up_round(line, i)
		var nb := _up_round(line, i + 1)
		var p := [Vector3(a.x, top + a.y, -end), Vector3(b.x, top + b.y, -end), Vector3(b.x, top + b.y, end), Vector3(a.x, top + a.y, end)]
		g.tri(p[0], p[1], p[2], na, nb, nb)
		g.tri(p[0], p[2], p[3], na, nb, na)
		if i > 0:
			for z in [-1.0, 1.0]:
				var o := Vector3(line[0].x, top + line[0].y, z * end)
				g.tri(o, Vector3(a.x, top + a.y, z * end), Vector3(b.x, top + b.y, z * end), Vector3(0, 0, z), Vector3(0, 0, z), Vector3(0, 0, z))
	g.paint(Color.WHITE, G.BRASS)
	for z in [-1.0, 1.0]:
		g.turned(_face(Vector3(0, 0.0, z * end), Vector3(0, 0, z)), [Vector2(0.064, 0.0), Vector2(0.045, 0.014)], 12)
	# its edge, hung all round
	g.paint(pal[0], G.PAINT, 1.0, 1.0)
	var deep := 0.108
	for s: Vector3 in [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0)]:
		var long: float = (hx if s.x == 0.0 else hz) + 0.003
		var out: float = (hz if s.x == 0.0 else hx) + 0.003
		g.carved(_face(s * out + Vector3.UP * (top - 0.03 - deep), s), Vector2(long, deep), VALANCE, 7.0 + s.x + s.z * 2.0, true)
	# the corners
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			var c := Vector3(x * (hx - 0.045), top - 0.004, z * (hz - 0.045))
			match look:
				0, 1:
					g.paint(Color.WHITE, G.BRASS)
					g.lathe([Vector2(0.03, 0.0), Vector2(0.014, 0.013), Vector2(0.024, 0.03), Vector2(0.0, 0.05)], 8, c)
				2:
					g.paint(Color(0.1, 0.08, 0.085), G.PAINT)
					var d := Vector3(x, 0, z).normalized()
					var pts := []
					for p: Vector2 in [Vector2(-0.01, -0.02), Vector2(0.018, -0.012), Vector2(0.046, 0.004), Vector2(0.06, 0.028), Vector2(0.056, 0.05)]:
						pts.append(c + d * p.x + Vector3.UP * p.y)
					g.tube(PackedVector3Array(pts), [0.024, 0.023, 0.018, 0.01, 0.001], 5, false, false)


static func _up_round(line: Array, i: int) -> Vector3:
	var way: Vector2 = line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]
	return Vector3(-way.y, way.x, 0.0).normalized()


# What lights it, up in the ceiling (nobody's head reaches that high: it ends where the roof does).
func _lamp(g: G, y: float) -> void:
	var light: Color = G.COLORS["wheel"][look][4]
	var on := Vector3(0, y, 0)
	match look:
		0:
			g.paint(Color.WHITE, G.BRASS)
			g.lathe([Vector2(0.1, 0.0), Vector2(0.096, -0.014), Vector2(0.074, -0.024)], 14, on)
			g.paint(light, G.BULB)
			g.lathe([Vector2(0.076, -0.02), Vector2(0.083, -0.046), Vector2(0.066, -0.078), Vector2(0.034, -0.098), Vector2(0.0, -0.104)], 14, on)
		1:
			# a halo with a light in it
			g.paint(light, G.BULB)
			g.torus(0.115, 0.016, 0.0, 15, 4, on + Vector3.DOWN * 0.07)
			g.lathe([Vector2(0.046, -0.01), Vector2(0.05, -0.05), Vector2(0.03, -0.085), Vector2(0.0, -0.096)], 10, on)
			g.paint(Color.WHITE, G.BRASS)
			for i in 3:
				var a := TAU * i / 3.0
				_rod(g, on + Vector3(cos(a), 0, sin(a)) * 0.115, on + Vector3(cos(a), 0, sin(a)) * 0.115 + Vector3.DOWN * 0.06, 0.004, 4)
		2:
			# a lantern: glowing glass in an iron cage
			g.paint(light, G.BULB)
			g.lathe([Vector2(0.05, 0.0), Vector2(0.074, -0.05), Vector2(0.04, -0.094), Vector2(0.0, -0.1)], 6, on)
			g.paint(Color(0.12, 0.09, 0.1), G.IRON)
			g.lathe([Vector2(0.105, 0.0), Vector2(0.09, -0.012), Vector2(0.056, -0.016)], 12, on)
			for i in 6:
				var a := TAU * i / 6.0
				var d := Vector3(cos(a), 0, -sin(a))
				g.tube(PackedVector3Array([on + d * 0.056, on + d * 0.08 + Vector3.DOWN * 0.05, on + d * 0.045 + Vector3.DOWN * 0.096, on + Vector3.DOWN * 0.106]), [0.0065], 4, false, false)
		_:
			# a bare bulb in a tin shade, not quite straight
			var tilt := Transform3D(Basis(Vector3(1, 0, 0.6).normalized(), 0.16), on)
			var was: Transform3D = g.xf
			g.xf = was * tilt
			g.paint(Color(0.42, 0.46, 0.43), G.PAINT)
			g.lathe([Vector2(0.03, 0.004), Vector2(0.036, -0.02), Vector2(0.115, -0.05)], 16)
			g.lathe([Vector2(0.115, -0.051), Vector2(0.034, -0.022)], 16, Vector3.ZERO, 0.0, TAU, Vector3.DOWN)
			g.paint(light, G.BULB)
			g.lathe([Vector2(0.016, -0.02), Vector2(0.034, -0.058), Vector2(0.026, -0.086), Vector2(0.0, -0.097)], 10)
			g.xf = was


# ---------------------------------------------------------------- the wheel (about its axle)

func wheel_mesh() -> ArrayMesh:
	var g := G.new("wheel", look)
	var r: float = w.radius
	var count: int = w.count
	var rz: float = W.RING_Z
	var r1: float = r + W.RING.x * 0.5
	var r0: float = r - W.RING.x * 0.5
	var t: float = W.RING.y * 0.5
	var hoop := r - 0.75
	var tie := r - 2.4       # (nothing goes across between the rings any further out: the cabins swing through there)
	var fin := G.IRON if look == 2 else G.PAINT
	for z in [-rz, rz]:
		var out := signf(z)
		var n := _sides(r1)
		# the ring: ornament with its lamps outside, plain within
		g.paint(pal[1])
		_annulus(g, r0, r1, z + out * t, out, n, RING, Vector2(PI * r / (count * LAMPS), W.RING.x * 0.5), r)
		g.paint(pal[1], fin)
		_annulus(g, r0, r1, z - out * t, -out, n)
		g.paint(pal[1], G.BRASS, 0.0, G.GILT_EDGES)
		_band(g, r1, z, t, n, 1.0)
		_band(g, r0, z, t, n, -1.0)
		# the open work under it, and the hoop that closes it
		g.paint(pal[2])
		var mid := (r0 + hoop) * 0.5
		var h := (r0 - hoop) * 0.5
		for side in [1.0, -1.0]:
			_annulus(g, hoop - 0.004, r0 + 0.004, z, side, n, FRET, Vector2(PI * mid / (count * CELLS), h), mid)
		g.paint(pal[1], fin)
		var m := _sides(hoop)
		_band(g, hoop - 0.05, z, 0.034, m, -1.0)
		for side in [1.0, -1.0]:      # (a wedge: from its broad side to the open work)
			_cone(g, hoop - 0.05, z + side * 0.034, hoop + 0.016, z, m)
		# a pin's two spokes, stays from spoke to spoke, a plate where they meet
		for i in count:
			var a := TAU * i / count - PI * 0.5
			g.paint(pal[2], fin)
			for s in [-1.0, 1.0]:
				_rod(g, _on(0.78, a + s * 0.24, z), _on(hoop - 0.046, a + s * 0.035, z), 0.031, 8)
			var here := _spokes_at(a, tie, hoop)
			var next := _spokes_at(TAU * (i + 1) / count - PI * 0.5, tie, hoop)
			if look != 3 or fposmod(sin(i * 7.1 + z) * 437.5, 1.0) < 0.85:
				_rod(g, Vector3(here[1].x, here[1].y, z), Vector3(next[0].x, next[0].y, z), 0.018, 6)
			_rod(g, Vector3(here[0].x, here[0].y, z), Vector3(here[1].x, here[1].y, z), 0.018, 6)
			g.paint(Color.WHITE, G.BRASS)
			for p: Vector2 in here:
				g.turned(_face(Vector3(p.x, p.y, z + out * 0.02), Vector3(0, 0, out)), [Vector2(0.0, -0.021), Vector2(0.047, -0.02), Vector2(0.047, 0.018), Vector2(0.0, 0.034)], 10)
			# the boss over the cabin's pin
			_boss(g, _face(_on(r, a, z + out * t), Vector3(0, 0, out)))
	g.paint(pal[2], fin)
	for i in count:   # across, from ring to ring
		for p: Vector2 in _spokes_at(TAU * i / count - PI * 0.5, tie, hoop):
			_rod(g, Vector3(p.x, p.y, -rz), Vector3(p.x, p.y, rz), 0.024, 7)
	_hub(g, rz)
	return g.commit()


# Where a pin's two spokes are at this distance from the axle.
static func _spokes_at(a: float, r: float, hoop: float) -> Array:
	var out := []
	for s in [-1.0, 1.0]:
		var p := _on(0.78, a + s * 0.24, 0.0)
		var q := _on(hoop - 0.046, a + s * 0.035, 0.0)
		var lo := 0.0
		var hi := 1.0
		for i in 14:
			var m := (lo + hi) * 0.5
			if p.lerp(q, m).length() < r:
				lo = m
			else:
				hi = m
		var at := p.lerp(q, lo)
		out.append(Vector2(at.x, at.y))
	return out


# A flat ring facing `out` (+-z). With a design: one of the shader's panels, u metres along it at `mid`, v outward from there.
func _annulus(g: G, ra: float, rb: float, z: float, out: float, n: int, design := -1, half := Vector2.ZERO, mid := 0.0) -> void:
	var nn := Vector3(0, 0, out)
	if design >= 0:
		g.finish = G.PANEL
		g.par = Vector4(half.x, half.y, design, 4.0)
	for i in n:
		var a := TAU * i / n - PI * 0.5
		var b := TAU * (i + 1) / n - PI * 0.5
		var ua := (a + PI * 0.5) * mid
		var ub := (b + PI * 0.5) * mid
		g.quad_uv(_on(ra, a, z), _on(ra, b, z), _on(rb, b, z), _on(rb, a, z), nn, Vector2(ua, ra - mid), Vector2(ub, ra - mid), Vector2(ub, rb - mid), Vector2(ua, rb - mid))


# From one circle to a wider one: half of a hoop's sloping outside.
func _cone(g: G, ra: float, za: float, rb: float, zb: float, n: int) -> void:
	var lean := (rb - ra) / absf(za - zb)
	var up := signf(za - zb) * lean
	for i in n:
		var a := TAU * i / n - PI * 0.5
		var b := TAU * (i + 1) / n - PI * 0.5
		var na := Vector3(cos(a), sin(a), up).normalized()
		var nb := Vector3(cos(b), sin(b), up).normalized()
		g.tri(_on(ra, a, za), _on(ra, b, za), _on(rb, b, zb), na, nb, nb)
		g.tri(_on(ra, a, za), _on(rb, b, zb), _on(rb, a, zb), na, nb, na)


# The side of a ring, `t` to either side of z, looking outward (or inward: -1).
func _band(g: G, r: float, z: float, t: float, n: int, way: float) -> void:
	for i in n:
		var a := TAU * i / n - PI * 0.5
		var b := TAU * (i + 1) / n - PI * 0.5
		var na := _on(way, a, 0.0)
		var nb := _on(way, b, 0.0)
		g.tri(_on(r, a, z - t), _on(r, b, z - t), _on(r, b, z + t), na, nb, nb, Vector2(0, a * r), Vector2(0, b * r), Vector2(1, b * r))
		g.tri(_on(r, a, z - t), _on(r, b, z + t), _on(r, a, z + t), na, nb, na, Vector2(0, a * r), Vector2(1, b * r), Vector2(1, a * r))


func _boss(g: G, on: Transform3D) -> void:
	g.paint(Color.WHITE, G.BRASS)
	match look:
		2:
			g.turned(on, [Vector2(0.118, -0.002), Vector2(0.118, 0.02), Vector2(0.07, 0.036)], 16)
			g.paint(Color(0.12, 0.09, 0.1), G.IRON)
			g.turned(on, [Vector2(0.074, 0.026), Vector2(0.05, 0.075), Vector2(0.0, 0.11)], 6)
		3:
			g.paint(Color(0.45, 0.42, 0.38), G.STEEL)
			g.turned(on, [Vector2(0.118, -0.002), Vector2(0.118, 0.014), Vector2(0.0, 0.016)], 16)
			g.bolt(on.translated_local(Vector3(0, 0, 0.012)), 0.062)
		_:
			g.turned(on, [Vector2(0.118, -0.002), Vector2(0.112, 0.03), Vector2(0.084, 0.022)], 16)
			# a cut stone in a gilt setting (its corners lie under the setting's lip)
			g.paint(pal[0], G.JEWEL, 1.0, 1.0)
			for i in 6:
				var a := Vector3(cos(TAU * i / 6.0), sin(TAU * i / 6.0), 0.0)
				var b := Vector3(cos(TAU * (i + 1) / 6.0), sin(TAU * (i + 1) / 6.0), 0.0)
				var up := Vector3(0, 0, 0.018)
				var table := Vector3(0, 0, 0.06)
				g.quad(on * (a * 0.099 + up), on * (b * 0.099 + up), on * (b * 0.052 + table), on * (a * 0.052 + table), (on.basis * (a + b + Vector3(0, 0, 1.6))).normalized())
				g.tri(on * table, on * (a * 0.052 + table), on * (b * 0.052 + table), on.basis.z, on.basis.z, on.basis.z)


func _hub(g: G, rz: float) -> void:
	var n := _sides(0.5)
	g.paint(pal[1], G.IRON if look == 2 else G.PAINT)
	g.turned(Transform3D.IDENTITY, [Vector2(0.42, -rz + 0.04), Vector2(0.5, -0.8), Vector2(0.5, 0.8), Vector2(0.42, rz - 0.04)], n)
	g.paint(Color.WHITE, G.BRASS, 0.0, G.GILT_ROPE if look < 2 else 1.0)
	for z in [-0.72, 0.0, 0.72]:
		g.turned(Transform3D(Basis.IDENTITY, Vector3(0, 0, z)), [Vector2(0.499, -0.034), Vector2(0.526, 0.0), Vector2(0.499, 0.034)], n)
	var m := _sides(0.88)
	for z in [-rz, rz]:
		var out := signf(z)
		g.paint(pal[2])
		_disc(g, _face(Vector3(0, 0, z + out * 0.045), Vector3(0, 0, out)), 0.86, m, FLANGE, 2.0)
		g.paint(pal[2], G.IRON if look == 2 else G.PAINT)
		_disc(g, _face(Vector3(0, 0, z - out * 0.045), Vector3(0, 0, -out)), 0.86, m)
		g.paint(Color.WHITE, G.BRASS)
		if look == 3:
			g.paint(pal[2], G.PAINT)
		g.turned(Transform3D(Basis.IDENTITY, Vector3(0, 0, z)), [Vector2(0.86, -0.045), Vector2(0.88, -0.025), Vector2(0.88, 0.025), Vector2(0.86, 0.045)], m)
	g.paint(Color(0.6, 0.6, 0.6), G.STEEL)
	var axle: float = W.TOP_Z + 0.2
	for z in [-1.0, 1.0]:
		g.turned(Transform3D.IDENTITY, [Vector2(0.14, z * (rz + 0.03)), Vector2(0.14, z * axle)], 17)


# A flat disc, z of `on` out of it: one of the shader's panels, or plain.
func _disc(g: G, on: Transform3D, r: float, n: int, design := -1, seed_ := 0.0) -> void:
	if design >= 0:
		g.finish = G.PANEL
		g.par = Vector4(r, r, design, seed_)
	var z := on.basis.z
	for i in n:
		var a := Vector2(cos(TAU * i / n), sin(TAU * i / n)) * r
		var b := Vector2(cos(TAU * (i + 1) / n), sin(TAU * (i + 1) / n)) * r
		g.tri(on.origin, on * Vector3(a.x, a.y, 0), on * Vector3(b.x, b.y, 0), z, z, z, Vector2.ZERO, a, b)


# ---------------------------------------------------------------- what stands still

func base_mesh() -> ArrayMesh:
	var g := G.new("wheel", look)
	var axle: float = w.axle()
	var beams: Array = w._beams()
	for i in beams.size():
		_leg(g, beams[i][0], beams[i][1], beams[i][2], float(i))
	_joints(g, beams)
	for z in [-1.0, 1.0]:
		g.paint(pal[1], G.IRON if look == 2 else G.PAINT)   # the axle's bearing
		g.turned(_face(Vector3(0, axle, z * W.TOP_Z), Vector3(0, 0, z)), [Vector2(0.15, -0.19), Vector2(0.35, -0.17), Vector2(0.4, -0.13), Vector2(0.4, 0.13), Vector2(0.37, 0.16)], 28)
		g.paint(Color.WHITE, G.BRASS)
		g.turned(_face(Vector3(0, axle, z * W.TOP_Z), Vector3(0, 0, z)), [Vector2(0.399, -0.05), Vector2(0.42, 0.0), Vector2(0.399, 0.05)], 28)
		for x in [-1.0, 1.0]:
			_foot(g, Vector3(x * W.FOOT_X, 0.0, z * W.FOOT_Z), w._along(Vector3(0, axle, z * W.TOP_Z) - Vector3(x * W.FOOT_X, 0.2, z * W.FOOT_Z)))
		_medallion(g, _face(Vector3(0, axle, z * (W.TOP_Z + 0.24)), Vector3(0, 0, z)))   # (on the legs, not the wheel: it stays upright)
	_deck(g)
	var stands := {}
	for r: Array in w._rails():
		_rails(g, r[0], r[1])
		for e: Vector3 in r:
			if not stands.has(e):      # (where two of them meet there is one post)
				stands[e] = true
				_newel(g, e)
	_stairs(g)
	return g.commit()


# A leg: four panelled faces, its long edges taken off.
func _leg(g: G, a: Vector3, b: Vector3, thick: float, seed_: float) -> void:
	var f: Basis = w._along(b - a)
	var long := a.distance_to(b)
	var h := thick * 0.5
	var e := thick * 0.1
	var flat := h - e
	for i in 4:
		var turned := Basis(f.y, PI * 0.5 * i)
		var out := turned * f.z
		var side := f.y.cross(out).normalized()
		g.paint(pal[2])
		g.finish = G.PANEL
		g.par = Vector4(flat, long * 0.5, LEG, seed_)
		var p := a + out * h
		var q := b + out * h
		g.quad_uv(p - side * flat, p + side * flat, q + side * flat, q - side * flat, out, Vector2(-flat, 0), Vector2(flat, 0), Vector2(flat, long), Vector2(-flat, long))
		g.paint(Color.WHITE, G.BRASS, 0.0, G.GILT_FLAT)
		if look >= 2:
			g.paint(pal[2], G.IRON if look == 2 else G.PAINT)
		var c := out * h + side * flat
		var d := out * flat + side * h
		g.quad(a + c, a + d, b + d, b + c, (out + side).normalized())
	g.paint(pal[2], G.IRON if look == 2 else G.PAINT)
	for end: Array in [[b, 1.0], [a, -1.0]]:
		var m: Vector3 = end[0]
		g.quad(m - f.x * flat - f.z * h, m + f.x * flat - f.z * h, m + f.x * flat + f.z * h, m - f.x * flat + f.z * h, f.y * float(end[1]))


# Plates bolted over the places where a tie meets a leg.
func _joints(g: G, beams: Array) -> void:
	for i in beams.size():
		var thick: float = beams[i][2]
		if thick > 0.2:
			continue
		for e in 2:
			var c: Vector3 = beams[i][e]
			var s := signf(c.x)
			var leg: Vector3 = Vector3(0, w.axle(), signf(c.z) * W.TOP_Z) - Vector3(s * W.FOOT_X, 0.2, signf(c.z) * W.FOOT_Z)
			var up: Vector3 = leg.normalized()
			for out in [1.0, -1.0]:
				var z := (Vector3(0, 0, out) - up * up.dot(Vector3(0, 0, out))).normalized()
				var on := Transform3D(Basis(up.cross(z), up, z), c + z * 0.119)
				g.paint(pal[1] if look != 3 else Color(0.5, 0.47, 0.43), G.IRON if look == 2 else (G.STEEL if look == 3 else G.PAINT))
				g.plate(on, Vector3(0.27, 0.36, 0.016), 0.005, true)
				g.paint(Color.WHITE, G.BRASS)
				if look == 3:
					g.paint(Color(0.55, 0.5, 0.45), G.STEEL)
				for p: Vector2 in [Vector2(-0.09, 0.13), Vector2(0.09, 0.13), Vector2(-0.09, -0.13), Vector2(0.09, -0.13)]:
					g.bolt(on.translated_local(Vector3(p.x, p.y, 0.014)), 0.019)


func _foot(g: G, at: Vector3, up: Basis) -> void:
	var was: Transform3D = g.xf
	g.xf = was * Transform3D(Basis.IDENTITY, at)
	g.paint(pal[5], G.STONE)
	g.rim([Vector2(-0.028, 0.22), Vector2(-0.002, 0.196), Vector2(0.0, 0.0)], 0.45, 0.35)
	g.quad(Vector3(-0.422, 0.22, -0.322), Vector3(0.422, 0.22, -0.322), Vector3(0.422, 0.22, 0.322), Vector3(-0.422, 0.22, 0.322), Vector3.UP)
	# a cast shoe round the leg, bolted down
	g.paint(pal[1] if look != 3 else Color(0.5, 0.45, 0.4), G.IRON if look == 2 else G.PAINT)
	g.plate(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.219, 0)), Vector3(0.52, 0.48, 0.026), 0.006)
	g.xf = was * Transform3D(up, at + Vector3.UP * 0.2)
	g.rim([Vector2(-0.03, 0.17), Vector2(0.018, 0.16), Vector2(0.022, 0.05), Vector2(0.034, 0.02), Vector2(0.034, -0.035)], 0.12, 0.12)
	g.xf = was * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), at + Vector3.UP * 0.244)
	g.paint(Color.WHITE, G.BRASS)
	if look == 3:
		g.paint(Color(0.55, 0.5, 0.45), G.STEEL)
	for x in [-1.0, 1.0]:
		for y in [-1.0, 1.0]:
			if look != 3 or x * y > 0.0 or at.x * at.z < 0.0:
				g.bolt(Transform3D(Basis.IDENTITY, Vector3(x * 0.215, y * 0.195, 0.0)), 0.026)
	g.xf = was


# The face before the hub, seen from all over the map: the game's sign on a disc, rays round it.
func _medallion(g: G, on: Transform3D) -> void:
	var n := _sides(0.72)
	g.paint(pal[4])
	_disc(g, on.translated_local(Vector3(0, 0, 0.1)), 0.67, n, MEDAL, 1.0)
	g.paint(pal[4], G.IRON if look == 2 else G.PAINT)
	_disc(g, Transform3D(on.basis * Basis(Vector3.UP, PI), on * Vector3(0, 0, -0.03)), 0.7, n)
	g.paint(Color.WHITE, G.BRASS, 0.0, G.GILT_BEADS if look < 2 else 1.0)
	g.turned(on, [Vector2(0.7, -0.03), Vector2(0.732, 0.0), Vector2(0.732, 0.085), Vector2(0.695, 0.124), Vector2(0.65, 0.099)], n)
	# the rays
	g.paint(Color.WHITE, G.BRASS, 0.0, G.GILT_FLAT)
	var rays: int = [24, 32, 18, 24][look]
	for i in rays:
		var luck := fposmod(sin(i * 12.9898 + 4.0) * 43758.5453, 1.0)
		if look == 3 and luck > 0.84:
			continue
		var long: float = [[1.12, 0.96], [1.12, 0.92], [1.1, 0.95], [1.1, 0.96]][look][i % 2] - (0.12 * luck if look == 3 else 0.0)
		var a := TAU * i / rays + PI * 0.5
		var bend := 0.0 if look < 2 else (0.16 if look == 2 else (0.08 * (luck - 0.5)))
		var wide: float = [0.088, 0.045, 0.1, 0.085][look]
		var foot := Vector3(cos(a), sin(a), 0)
		var way := Vector3(-sin(a), cos(a), 0)
		var steps := 3 if look == 2 else 1
		for k in steps:   # (a flame bends over)
			var k0 := float(k) / steps
			var k1 := float(k + 1) / steps
			var p0 := foot * lerpf(0.7, long, k0) + way * bend * k0 * k0
			var p1 := foot * lerpf(0.7, long, k1) + way * bend * k1 * k1
			var w0 := wide * (1.0 - k0)
			var w1 := wide * (1.0 - k1)
			var z0 := 0.075 - 0.045 * k0
			var z1 := 0.075 - 0.045 * k1
			for s in [-1.0, 1.0]:
				var nn: Vector3 = (way * s * 0.75 + Vector3.BACK).normalized()
				g.quad(on * (p0 + Vector3(0, 0, z0)), on * (p0 + way * s * w0 + Vector3(0, 0, 0.025)), on * (p1 + way * s * w1 + Vector3(0, 0, 0.025)), on * (p1 + Vector3(0, 0, z1)), on.basis * nn)
			g.quad(on * (p0 - way * w0 + Vector3(0, 0, 0.025)), on * (p0 + way * w0 + Vector3(0, 0, 0.025)), on * (p1 + way * w1 + Vector3(0, 0, 0.025)), on * (p1 - way * w1 + Vector3(0, 0, 0.025)), -on.basis.z)
	g.paint(Color.WHITE, G.BRASS)
	if look == 3:
		g.paint(Color(0.86, 0.79, 0.6), G.PAINT)
	g.sign_shape(on.translated_local(Vector3(0, 0.012, 0.105)), 0.45, 0.072, 8)


# ---- the deck, its posts, its stairs

func _deck(g: G) -> void:
	var y: float = W.FLOOR_Y
	var d: Rect2 = W.DECK
	var mid := d.get_center().y
	var hx := d.size.x * 0.5
	var lie := Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT)     # a board lying along x
	var rows := 14
	var wide := d.size.y / rows
	for i in rows:
		var z := d.position.y + wide * (i + 0.5)
		var cut: float = [-0.72, 0.72, 0.0][i % 3]               # (its two boards meet over a joist)
		for part: Array in [[-hx + 0.003, cut], [cut, hx - 0.003]]:
			var long: float = float(part[1]) - float(part[0]) - 0.004
			var own := fposmod(sin((i * 2.0 + float(part[0])) * 12.9898) * 43758.5453, 1.0)
			var c: Color = pal[3]
			if look == 3 and own > 0.86:
				c = Color(0.74, 0.6, 0.42)
			g.paint(c, G.BOARD)
			g.board(Transform3D(lie, Vector3((float(part[0]) + float(part[1])) * 0.5, y - 0.024 - (0.004 * own if look == 3 else 0.0), z)), Vector3(wide - 0.009, 0.048, long), own * 90.0 + i, 0.05, 0.005)
	# what carries it
	g.paint(pal[3], G.BOARD)
	for x in [d.position.x + 0.12, -0.72, 0.0, 0.72, d.end.x - 0.12]:
		g.board(Transform3D(Basis.IDENTITY, Vector3(x, y - 0.095, mid)), Vector3(0.09, 0.094, d.size.y - 0.03), x * 7.0)
	for z in [d.position.y + 0.12, d.end.y - 0.12]:
		g.board(Transform3D(lie, Vector3(0, y - 0.16, z)), Vector3(0.12, 0.1, d.size.x - 0.03), z * 5.0)
	# its edge: a nosing, carved boards under it
	g.paint(Color.WHITE, G.BRASS)
	if look == 3:
		g.paint(Color(0.5, 0.47, 0.43), G.STEEL)
	g.xf = Transform3D(Basis.IDENTITY, Vector3(0, 0, mid))
	g.rim([Vector2(-0.016, y - 0.007), Vector2(0.008, y - 0.007), Vector2(0.014, y - 0.02), Vector2(0.008, y - 0.034), Vector2(-0.016, y - 0.036)], hx, d.size.y * 0.5, true)
	g.xf = Transform3D.IDENTITY
	g.paint(pal[1] if look != 3 else pal[0])
	for s: Vector3 in [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0)]:
		var long := hx if s.x == 0.0 else d.size.y * 0.5
		var out := d.size.y * 0.5 if s.x == 0.0 else hx
		g.carved(_face(Vector3(0, y - 0.036 - 0.094, mid) + s * (out + 0.003), s), Vector2(long + 0.003, 0.094), APRON, 1.0, true)
	for p: Vector2 in w._posts():
		_leg(g, Vector3(p.x, 0.0, p.y), Vector3(p.x, y - 0.2, p.y), 0.14, 9.0)
		g.xf = Transform3D(Basis.IDENTITY, Vector3(p.x, 0, p.y))
		g.paint(pal[1], G.IRON if look == 2 else G.PAINT)
		g.rim([Vector2(-0.02, 0.14), Vector2(0.018, 0.126), Vector2(0.022, 0.03), Vector2(0.03, 0.02), Vector2(0.03, 0.0)], 0.07, 0.07)
		g.paint(Color.WHITE, G.BRASS)
		if look == 3:
			g.paint(Color(0.5, 0.47, 0.43), G.STEEL)
		g.rim([Vector2(-0.03, y - 0.204), Vector2(0.026, y - 0.204), Vector2(0.026, y - 0.222), Vector2(0.008, y - 0.25), Vector2(0.008, y - 0.27), Vector2(-0.02, y - 0.276)], 0.07, 0.07)
		g.xf = Transform3D.IDENTITY
		# a small bracket either way, over everybody's head
		g.paint(pal[2])
		g.finish = G.PANEL
		g.par = Vector4(0.2, 0.2, BRACKET, 5.0)
		for way: Vector3 in [Vector3(-signf(p.x), 0, 0), Vector3(0, 0, 1.0 if p.y < mid else -1.0)]:
			var c := Vector3(p.x, y - 0.209, p.y) + way * 0.07
			var n := way.cross(Vector3.UP)
			for back in [1.0, -1.0]:
				g.quad_uv(c, c + way * 0.2, c + way * 0.2 + Vector3.DOWN * 0.2, c + Vector3.DOWN * 0.2, n * float(back), Vector2.ZERO, Vector2(0.2, 0), Vector2(0.2, 0.2), Vector2(0, 0.2))


func _newel(g: G, e: Vector3) -> void:
	var up := Vector3.UP
	match look:
		0:
			g.paint(pal[2], G.PAINT)
			g.lathe([Vector2(0.044, -0.01), Vector2(0.044, 0.05), Vector2(0.027, 0.075), Vector2(0.035, 0.26), Vector2(0.026, 0.46), Vector2(0.035, 0.5), Vector2(0.026, 0.54), Vector2(0.035, 0.74), Vector2(0.026, 0.92), Vector2(0.036, 0.952)], 10, e)
			g.paint(Color.WHITE, G.BRASS)
			g.lathe([Vector2(0.034, 0.948), Vector2(0.045, 0.962), Vector2(0.047, 0.996), Vector2(0.038, 1.024), Vector2(0.02, 1.043), Vector2(0.0, 1.048)], 10, e)
		1:
			g.paint(pal[2], G.PAINT)
			g.lathe([Vector2(0.046, -0.01), Vector2(0.046, 0.03), Vector2(0.033, 0.05), Vector2(0.028, 0.91), Vector2(0.045, 0.95), Vector2(0.045, 1.015), Vector2(0.0, 1.022)], 10, e)
			g.paint(Color.WHITE, G.BRASS)
			g.torus(0.036, 0.012, 0.0, 12, 6, e + up * 1.04)
		2:
			g.paint(pal[2], G.IRON)
			_square(g, e, 0.034, -0.01, 1.01)
			g.paint(Color.WHITE, G.BRASS)
			for y in [0.03, 0.5]:
				_square(g, e, 0.044, y - 0.022, y + 0.022)
			g.lathe([Vector2(0.03, 0.94), Vector2(0.047, 0.955), Vector2(0.047, 1.004), Vector2(0.026, 1.016), Vector2(0.0, 1.056)], 10, e)
		_:
			g.paint(pal[2], G.PAINT)
			g.lathe([Vector2(0.034, -0.01), Vector2(0.034, 1.02)], 9, e)
			g.lathe([Vector2(0.034, 1.02), Vector2(0.0, 1.026)], 9, e)
			g.paint(Color(0.5, 0.47, 0.43), G.STEEL)
			g.lathe([Vector2(0.05, -0.01), Vector2(0.05, 0.014), Vector2(0.03, 0.018)], 10, e)
			g.lathe([Vector2(0.03, 0.47), Vector2(0.044, 0.474), Vector2(0.044, 0.526), Vector2(0.03, 0.53)], 10, e)


# Between two posts: a round rail on top, one half way.
func _rails(g: G, a: Vector3, b: Vector3) -> void:
	g.paint(Color.WHITE, G.BRASS)
	if look == 3:
		g.paint(Color(0.52, 0.49, 0.45), G.STEEL)
	_rod(g, a + Vector3.UP * 0.985, b + Vector3.UP * 0.985, 0.032, 9)
	if look == 2:
		g.paint(pal[2], G.IRON)
	elif look == 1:
		g.paint(pal[2], G.PAINT)
	_rod(g, a + Vector3.UP * 0.5, b + Vector3.UP * 0.5, 0.022, 7)


# A square bar round an upright, closed on top and below.
static func _square(g: G, foot: Vector3, h: float, y0: float, y1: float) -> void:
	g.box(Transform3D(Basis.IDENTITY, foot + Vector3.UP * (y0 + y1) * 0.5), Vector3(h * 2.0, y1 - y0, h * 2.0))


# Closed stairs: treads and risers between two strings, the strings carved like the legs.
func _stairs(g: G) -> void:
	var y: float = W.FLOOR_Y
	var z0: float = W.STAIR_Z[0]
	var z1: float = W.STAIR_Z[1]
	var steps: int = W.STEPS
	var tread: float = W.TREAD
	var x0: float = W.DECK.position.x
	var rise := y / steps
	var across := z1 - z0
	for i in steps:
		var s: Vector3 = w._step(i)
		if i < steps - 1:
			var own := fposmod(sin(i * 78.233 + 1.0) * 43758.5453, 1.0)
			g.paint(Color(0.74, 0.6, 0.42) if look == 3 and own > 0.86 else pal[3], G.BOARD)
			g.board(Transform3D(Basis.IDENTITY, Vector3(s.x - 0.008, s.y - 0.021, (z0 + z1) * 0.5)), Vector3(tread + 0.03, 0.042, across - 0.09), own * 80.0, 0.06, 0.007)
			g.paint(Color.WHITE, G.BRASS)       # a strip let into its nose
			if look == 3:
				g.paint(Color(0.5, 0.47, 0.43), G.STEEL)
			g.quad(Vector3(s.x - tread * 0.5 + 0.004, s.y + 0.0012, z0 + 0.06), Vector3(s.x - tread * 0.5 + 0.034, s.y + 0.0012, z0 + 0.06), Vector3(s.x - tread * 0.5 + 0.034, s.y + 0.0012, z1 - 0.06), Vector3(s.x - tread * 0.5 + 0.004, s.y + 0.0012, z1 - 0.06), Vector3.UP)
		# the riser over it (the deck's, over the highest)
		var x := s.x + tread * 0.5 - 0.004
		var top := s.y + rise - 0.04
		if i == steps - 1:
			break
		g.paint(pal[1] if look < 2 else pal[3], G.PAINT if look < 2 else G.BOARD)
		g.par = Vector4(rise, across * 0.5, i * 3.0, 0.0)
		for back in [-1.0, 1.0]:
			var xx: float = x + (0.012 if back > 0.0 else 0.0)
			g.quad_uv(Vector3(xx, s.y - 0.03, z0 + 0.03), Vector3(xx, s.y - 0.03, z1 - 0.03), Vector3(xx, top, z1 - 0.03), Vector3(xx, top, z0 + 0.03), Vector3(back, 0, 0),
					Vector2(-0.1, -across * 0.5), Vector2(-0.1, across * 0.5), Vector2(0.1, across * 0.5), Vector2(0.1, -across * 0.5))
	# (the lowest riser, down to the ground)
	var last: Vector3 = w._step(steps - 2)
	for back in [-1.0, 1.0]:
		var xx: float = last.x - tread * 0.5 + (0.004 if back < 0.0 else 0.016)
		g.quad_uv(Vector3(xx, 0.0, z0 + 0.03), Vector3(xx, 0.0, z1 - 0.03), Vector3(xx, last.y - 0.03, z1 - 0.03), Vector3(xx, last.y - 0.03, z0 + 0.03), Vector3(back, 0, 0),
				Vector2(-0.1, -across * 0.5), Vector2(-0.1, across * 0.5), Vector2(0.1, across * 0.5), Vector2(0.1, -across * 0.5))
	# the strings: a little over the noses, plumb at foot and head
	var slope := rise / tread
	var front := x0 - tread * (steps - 1) - 0.018
	var line := func(x: float, off: float) -> float: return y + slope * (x - x0) + off
	var over := 0.03
	var under := -0.31
	var pts := [Vector2(front, 0.0), Vector2(front, line.call(front, over)), Vector2(x0 - over / slope, y), Vector2(x0 - 0.002, y), Vector2(x0 - 0.002, line.call(x0, under)), Vector2(x0 - (y + under) / slope, 0.0)]
	var way := Vector2(1.0, slope).normalized()
	var up := Vector2(-way.y, way.x)
	var deep := (over - under) * way.x
	var org := Vector2(front, line.call(front, (over + under) * 0.5))
	for z in [z0, z1]:
		var inner := 1.0 if z == z0 else -1.0
		for face in [0, 1]:
			var zz: float = z + inner * (0.002 if face == 0 else 0.046)
			var n := Vector3(0, 0, -inner if face == 0 else inner)
			g.paint(pal[2])
			g.finish = G.PANEL
			g.par = Vector4(deep * 0.5, 2.0, LEG, 6.0)
			for i in range(1, pts.size() - 1):
				var uv := []
				var ps := []
				for p: Vector2 in [pts[0], pts[i], pts[i + 1]]:
					ps.append(Vector3(p.x, p.y, zz))
					uv.append(Vector2((p - org).dot(up), (p - org).dot(way) + 0.05))
				g.tri(ps[0], ps[1], ps[2], n, n, n, uv[0], uv[1], uv[2])
		g.paint(Color.WHITE, G.BRASS, 0.0, G.GILT_FLAT)
		if look >= 2:
			g.paint(pal[2], G.IRON if look == 2 else G.PAINT)
		for i in pts.size():
			var p: Vector2 = pts[i]
			var q: Vector2 = pts[(i + 1) % pts.size()]
			var d := (q - p).normalized()
			if i == pts.size() - 1:
				continue     # (it stands on the ground)
			g.quad(Vector3(p.x, p.y, z + inner * 0.002), Vector3(q.x, q.y, z + inner * 0.002), Vector3(q.x, q.y, z + inner * 0.046), Vector3(p.x, p.y, z + inner * 0.046), Vector3(-d.y, d.x, 0))


# ---------------------------------------------------------------- the lamps
# Round both rings and up the spokes, chasing (rides.gd's clock): [where, when it is lit (-1: never again), how big].
func lamps() -> Array:
	var out := []
	var r: float = w.radius
	var count: int = w.count
	for z in [-1.0, 1.0]:
		var n := count * LAMPS
		for i in n:
			var dead := look == 3 and fposmod(sin(i * 12.9898 + z) * 43758.5453, 1.0) > 0.72
			out.append([_on(r, TAU * (i + 0.5) / n - PI * 0.5, z * (W.RING_Z + W.RING.y * 0.5 + 0.018)), -1.0 if dead else 4.0 * i / n, 1.0])
		var hoop := r - 0.75
		for i in count:
			for s in 2:
				for k in 4:
					var t := (k + 0.7) / 4.4
					var p: Vector2 = _spokes_at(TAU * i / count - PI * 0.5, lerpf(1.0, hoop - 0.25, t), hoop)[s]
					var dead := look == 3 and fposmod(sin(i * 3.7 + k * 9.1 + s + z) * 43758.5453, 1.0) > 0.66
					out.append([Vector3(p.x, p.y, z * (W.RING_Z + 0.045)), -1.0 if dead else t * 1.5, 0.8])
	return out
