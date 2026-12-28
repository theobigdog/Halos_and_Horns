# What the conveyor belt looks like (conveyor_belt.gd says where it runs, what is solid and what rides on it). A works in a long
# housing: a rolled rail with bolted joints, uprights, and between them plates that the shader presses and paints (mover_glsl.gd):
# by turns the works' sign, a guarded opening with its wheels turning behind, arrows the way it runs. The four looks are built
# differently, not only painted so:
#   Factory   a heavy machine: channel iron, bearing caps, a striped foot on steel feet, chequer plate with round grates between the lanes
#   Heavenly  an arcade in ivory and gold: fluted columns, arches of sky, a foot of cloud, marble with rose windows let into it
#   Hellish   wrought iron over a fire: lancets and horns with the coals behind them, claws for feet, a grate end to end
#   Rusty     the factory's after fifty years: plates that don't match, patches, mesh with a hole in it, planks, blocks under it
# All that turns (`works_mesh`) turns in the plates' own shader by their `travel` (conveyor_belt.gd pose): it stops when they stop.
extends RefCounted

const G = preload("res://scripts/mover_geo.gd")

enum {SIGN, WINDOW, ARROWS, ISLAND, PLINTH, PORT}     # (mover_glsl.gd BELT)
const SKIN := 0.036       # m the side's plates lie behind what is solid
const FOOT := 0.1         # the foot's height
const UNDER := 0.088      # the side ends this far below the top, behind the rail's lip
const PITCH := 1.16       # m between uprights, about
const MOST := 40          # uprights with everything on them at most: on a long loop the others are plain
const OPENINGS := 10      # openings at most
const TOOTH := 0.0083     # m of radius to a tooth: every wheel's teeth are alike

# per look: [the side (takes the "color"), the uprights, the rail, its finish, the foot, the wheels, their hubs, the hollow behind them]
const PALETTE := [
	[Color(0.2, 0.4, 0.55), Color(0.15, 0.27, 0.37), Color(0.95, 0.72, 0.14), G.PAINT, Color(0.1, 0.11, 0.125), Color(0.6, 0.62, 0.64), Color(0.93, 0.68, 0.12), Color(0.16, 0.17, 0.19)],
	[Color(0.97, 0.955, 0.91), Color(0.98, 0.97, 0.94), Color(0.97, 0.955, 0.92), G.PAINT, Color(0.62, 0.79, 0.96), Color(0.95, 0.78, 0.4), Color(0.99, 0.98, 0.95), Color(0.36, 0.52, 0.76)],
	[Color(0.17, 0.125, 0.13), Color(0.12, 0.09, 0.095), Color(0.2, 0.15, 0.15), G.IRON, Color(0.1, 0.08, 0.085), Color(0.16, 0.12, 0.125), Color(0.72, 0.42, 0.2), Color(0.16, 0.05, 0.03)],
	[Color(0.38, 0.52, 0.43), Color(0.42, 0.38, 0.33), Color(0.72, 0.58, 0.24), G.PAINT, Color(0.3, 0.27, 0.24), Color(0.42, 0.33, 0.27), Color(0.5, 0.42, 0.32), Color(0.15, 0.13, 0.12)],
]
const WEAR := [0.0, 0.0, 0.0, 0.72]
# the plates, per look: [plate, its worn edge, the line along either side, the sign, light in the joints (0..1), gloss]
const PLATES := [
	[Color(0.17, 0.175, 0.185), Color(0.36, 0.365, 0.38), Color(0.93, 0.7, 0.13), Color(0.95, 0.92, 0.82), 0.0, 0.1],
	[Color(0.83, 0.88, 0.95), Color(0.99, 0.985, 0.97), Color(0.9, 0.7, 0.3), Color(0.86, 0.62, 0.2), 0.0, 0.5],
	[Color(0.14, 0.12, 0.125), Color(0.3, 0.22, 0.2), Color(0.5, 0.3, 0.16), Color(0.86, 0.3, 0.1), 1.0, 0.3],
	[Color(0.27, 0.245, 0.22), Color(0.45, 0.4, 0.34), Color(0.66, 0.55, 0.26), Color(0.74, 0.68, 0.53), 0.0, 0.05],
]
const PLATE := 0.44       # m, about: the loop is cut into a whole number of them, a multiple of four

var b                     # the belt (conveyor_belt.gd)
var look := 0
var filled := false       # one floor between the lanes
var half := 0.7
var edge := 0.8
var h := 0.6
var scale_ := 1.0         # how far a low belt's works are drawn in
var _every := 1
var _bays: Array = []     # [s0, s1, inner, what, on a bend, number]


func _init(belt, look_: int, half_: float, edge_: float, island: float) -> void:
	b = belt
	look = look_
	half = half_
	edge = edge_
	h = b.top
	filled = (b.bend - edge) * 2.0 < island
	scale_ = clampf((h - UNDER - FOOT) / 0.41, 0.2, 1.0)
	_lay_out()


# Where the uprights stand and what is between them.
func _lay_out() -> void:
	var rooms := 0
	for inner: bool in ([false] if filled else [false, true]):
		var face := (edge - SKIN) * (-1.0 if inner else 1.0)
		var spans := [[0.0, b.run], [b.run, b.run + PI * b.bend], [b.run + PI * b.bend, 2.0 * b.run + PI * b.bend], [2.0 * b.run + PI * b.bend, b.loop()]]
		var count := 0
		for k in 4:
			var stretch: float = 1.0 if k % 2 == 0 else (b.bend + face) / b.bend
			var long: float = (float(spans[k][1]) - float(spans[k][0])) * stretch
			var n := maxi(1, roundi(long / PITCH))
			var step: float = (float(spans[k][1]) - float(spans[k][0])) / n
			for i in n:
				var what: int = [SIGN, WINDOW, ARROWS][count % 3]
				if n == 1 and k % 2 == 0:
					what = WINDOW
				if what == WINDOW and k % 2 == 1:
					what = PORT
				if what in [WINDOW, PORT] and (scale_ < 0.55 or inner and b.bend < 2.0):
					what = SIGN
				if what in [WINDOW, PORT]:
					rooms += 1
				_bays.append([float(spans[k][0]) + step * i, float(spans[k][0]) + step * (i + 1), inner, what, k % 2 == 1, _bays.size()])
				count += 1
	_every = ceili(float(_bays.size()) / MOST)
	if rooms > OPENINGS:   # (a very long one: every so many stay open)
		var i := 0
		for bay: Array in _bays:
			if bay[3] in [WINDOW, PORT]:
				if i * OPENINGS / rooms == (i - 1) * OPENINGS / rooms and i > 0:
					bay[3] = SIGN
				i += 1


# ---------------------------------------------------------------- along the loop

# Where to cut the loop between s0 and s1: the straights' ends, and as often in a bend as keeps `r` round (2.5 mm).
func _stations(s0: float, s1: float, r: float) -> PackedFloat32Array:
	var out := PackedFloat32Array([s0])
	var n := ceili(PI / (2.0 * acos(1.0 - 0.0025 / maxf(r, 0.05))))
	for lap in [0.0, b.loop()]:
		for end: float in [b.run, 2.0 * b.run + PI * b.bend]:
			for i in n + 1:
				var m: float = lap + end + PI * b.bend * i / n
				if m > s0 + 0.004 and m < s1 - 0.004:
					out.append(m)
	out.append(s1)
	return out


# A moulding along the belt from s0 to s1: `prof` its points [d, y], its outside on the left as you go through them (`other`:
# on the right). `soft`: rounded from strip to strip. UV: 0..1 across it (or metres), metres along.
func _sweep(g: G, prof: Array, s0: float, s1: float, other := false, soft := false, metres := false) -> void:
	var far := 0.0
	for p: Vector2 in prof:
		far = maxf(far, p.x)
	var st := _stations(s0, s1, b.bend + far)
	var n := prof.size()
	var ns := []
	for i in n - 1:
		var way: Vector2 = prof[i + 1] - prof[i]
		ns.append(Vector2(-way.y, way.x).normalized() * (-1.0 if other else 1.0))
	var v := 0.0
	for i in n - 1:
		var p: Vector2 = prof[i]
		var q: Vector2 = prof[i + 1]
		var np: Vector2 = ns[i]
		var nq: Vector2 = ns[i]
		if soft:
			np = ((ns[i] as Vector2) + (ns[maxi(i - 1, 0)] as Vector2)).normalized()
			nq = ((ns[i] as Vector2) + (ns[mini(i + 1, n - 2)] as Vector2)).normalized()
		var v1 := v + p.distance_to(q)
		var u0 := v if metres else float(i) / (n - 1)
		var u1 := v1 if metres else float(i + 1) / (n - 1)
		for j in st.size() - 1:
			var c := st[j]
			var e := st[j + 1]
			var oc: Vector3 = b._stand(c).z
			var oe: Vector3 = b._stand(e).z
			var pc := oc * np.x + Vector3.UP * np.y
			var pe := oe * np.x + Vector3.UP * np.y
			var qc := oc * nq.x + Vector3.UP * nq.y
			var qe := oe * nq.x + Vector3.UP * nq.y
			g.tri(b.at(c, p.x, p.y), b.at(e, p.x, p.y), b.at(e, q.x, q.y), pc, pe, qe, Vector2(u0, c), Vector2(u0, e), Vector2(u1, e))
			g.tri(b.at(c, p.x, p.y), b.at(e, q.x, q.y), b.at(c, q.x, q.y), pc, qe, qc, Vector2(u0, c), Vector2(u1, e), Vector2(u1, c))
		v = v1


# One of the shader's panels bent along the side: from s0 to s1, y0 to y1, at d; its UV metres from its middle, along the face.
func _sheet(g: G, s0: float, s1: float, d: float, y0: float, y1: float, design: int, seed_: float, inner: bool) -> void:
	var bent: bool = not is_zero_approx(fposmod(b.yaw((s0 + s1) * 0.5), PI))
	var stretch: float = (b.bend + d) / b.bend if bent else 1.0
	var q := -1.0 if inner else 1.0
	var mid := (s0 + s1) * 0.5
	var hy := (y1 - y0) * 0.5
	g.finish = G.PANEL
	g.par = Vector4((s1 - s0) * 0.5 * stretch, hy, design, seed_)
	var st := _stations(s0, s1, b.bend + d)
	for j in st.size() - 1:
		var c := st[j]
		var e := st[j + 1]
		var nc: Vector3 = b._stand(c).z * q
		var ne: Vector3 = b._stand(e).z * q
		var uc := (c - mid) * stretch * q
		var ue := (e - mid) * stretch * q
		g.tri(b.at(c, d, y0), b.at(e, d, y0), b.at(e, d, y1), nc, ne, ne, Vector2(uc, -hy), Vector2(ue, -hy), Vector2(ue, hy))
		g.tri(b.at(c, d, y0), b.at(e, d, y1), b.at(c, d, y1), nc, ne, nc, Vector2(uc, -hy), Vector2(ue, hy), Vector2(uc, hy))


# A place on the side to put something against: x along the face, y up, z out of it, `off` behind what is solid.
func _on_side(s: float, off: float, y: float, inner: bool) -> Transform3D:
	var stand: Basis = b._stand(s)
	return Transform3D(stand if not inner else stand * Basis(Vector3.UP, PI), b.at(s, (edge - off) * (-1.0 if inner else 1.0), y))


# ---------------------------------------------------------------- what stands still

func frame_mesh() -> ArrayMesh:
	var pal: Array = PALETTE[look]
	var g := G.new("belt", look)
	for inner: bool in [false, true]:
		var q := -1.0 if inner else 1.0
		_rail(g, pal, q, inner)
		if not (inner and filled):
			_foot(g, pal, q, inner)
	for bay: Array in _bays:
		_bay(g, pal, bay)
	if filled:
		_island(g, pal)
	return g.commit()


# The rail that takes in the plates' edges: flat on top a finger under them, its outer side the look's own.
func _rail(g: G, pal: Array, q: float, inner: bool) -> void:
	var low := h - 0.007
	var lip := [Vector2(q * (half + 0.002), h - 0.05), Vector2(q * (half + 0.002), h - 0.015), Vector2(q * (half + 0.01), low)]
	g.paint(pal[2], pal[3])
	if inner and filled:   # (the island's floor comes up to it)
		_sweep(g, lip + [Vector2(q * (edge - 0.006), low), Vector2(q * edge, h - 0.013), Vector2(q * edge, h - 0.03)], 0.0, b.loop(), true)
		if look == 1:
			_bead(g, q * (half + 0.05), h - 0.0085, 0.014, true)
		return
	match look:
		1:
			_sweep(g, lip + [Vector2(q * (edge - 0.03), low), Vector2(q * (edge - 0.03), h - 0.02)], 0.0, b.loop(), inner)
			_sweep(g, [Vector2(q * (edge - 0.02), h - 0.05), Vector2(q * (edge - 0.004), h - 0.062), Vector2(q * (edge - 0.012), h - 0.078), Vector2(q * (edge - 0.045), h - 0.092)], 0.0, b.loop(), inner, true)
			g.paint(pal[2], G.BRASS, 0.0, G.GILT_ROPE)
			_tube_along(g, q * (edge - 0.021), h - 0.029, 0.021, inner)
		2:
			_sweep(g, lip + [Vector2(q * (edge - 0.012), low), Vector2(q * edge, h - 0.016), Vector2(q * edge, h - 0.056), Vector2(q * (edge - 0.02), h - 0.06)], 0.0, b.loop(), inner)
			g.paint(pal[2], G.BRASS)
			_sweep(g, [Vector2(q * (edge - 0.02), h - 0.056), Vector2(q * (edge - 0.006), h - 0.061), Vector2(q * (edge - 0.003), h - 0.07), Vector2(q * (edge - 0.01), h - 0.08), Vector2(q * (edge - 0.045), h - 0.092)], 0.0, b.loop(), inner, true)
		_:
			_sweep(g, lip + [Vector2(q * (edge - 0.018), low), Vector2(q * (edge - 0.005), h - 0.0125), Vector2(q * edge, h - 0.026), Vector2(q * edge, h - 0.068), Vector2(q * (edge - 0.005), h - 0.08), Vector2(q * (edge - 0.018), h - 0.0865), Vector2(q * (edge - 0.045), h - 0.0865)], 0.0, b.loop(), inner, true)


# Half a round bead lying along the belt, at d, `y` its foot.
func _bead(g: G, d: float, y: float, r: float, other := false) -> void:
	g.paint(Color.WHITE, G.BRASS)
	var prof := []
	for i in 5:
		var a := PI * i / 4.0
		prof.append(Vector2(d + cos(a) * r * (1.0 if other else -1.0), y + sin(a) * r * 0.5))
	_sweep(g, prof, 0.0, b.loop(), other, true)


# A round cord along the belt, seen from outside: three quarters of it.
func _tube_along(g: G, d: float, y: float, r: float, inner: bool) -> void:
	var prof := []
	for i in 8:
		var a := deg_to_rad(lerpf(160.0, -125.0, i / 7.0))
		prof.append(Vector2(d + cos(a) * r * (-1.0 if inner else 1.0), y + sin(a) * r))
	_sweep(g, prof, 0.0, b.loop(), inner, true)


func _foot(g: G, pal: Array, q: float, inner: bool) -> void:
	var out := 0.01 if look != 3 else 0.014
	var y0 := 0.04 if look in [0, 2] else 0.0     # (these two stand on feet)
	g.paint(pal[4], G.PAINT if look != 2 else G.IRON)
	_sweep(g, [Vector2(q * (edge - SKIN - 0.004), FOOT + 0.012), Vector2(q * (edge - out - 0.004), FOOT + 0.002), Vector2(q * (edge - out), FOOT - 0.004)], 0.0, b.loop(), inner)
	# (the shader's panel round it, from upright to upright)
	for bay: Array in _bays:
		if bay[2] == inner:
			g.paint(pal[4], G.PAINT)
			_sheet(g, bay[0], bay[1], q * (edge - out), y0, FOOT - 0.004, PLINTH, float(bay[5]), inner)
	if y0 > 0.0:
		g.paint(Color(0.04, 0.04, 0.045), G.MATTE)
		_sweep(g, [Vector2(q * (edge - out), y0), Vector2(q * (edge - 0.055), y0 + 0.001), Vector2(q * (edge - 0.055), 0.0)], 0.0, b.loop(), inner)


# From one upright to the next: the upright at its beginning, the plate, what is behind it.
func _bay(g: G, pal: Array, bay: Array) -> void:
	var s0: float = bay[0]
	var s1: float = bay[1]
	var inner: bool = bay[2]
	var what: int = bay[3]
	var q := -1.0 if inner else 1.0
	var y0 := FOOT + 0.004
	var y1 := h - UNDER + 0.004
	var own := fposmod(sin(float(bay[5]) * 12.9898) * 43758.5453, 1.0)
	g.paint(pal[0], G.PAINT, 1.0, 1.0)
	_sheet(g, s0, s1, q * (edge - SKIN), y0, y1, what, own, inner)
	_upright(g, pal, s0, inner, int(bay[5]), own)
	if what in [WINDOW, PORT]:
		_hollow(g, pal, bay)


# The hollow behind an opening: five walls, darker the deeper.
func _hollow(g: G, pal: Array, bay: Array) -> void:
	var on := _on_side((float(bay[0]) + float(bay[1])) * 0.5, 0.0, 0.0, bay[2])
	var wide: float = _half_width(bay) - 0.05 if bay[3] == WINDOW else 0.26
	var y0 := FOOT + 0.012
	var y1 := h - UNDER - 0.004
	var z0 := -SKIN - (0.004 if bay[3] == WINDOW or bay[2] else 0.0165)
	var z1 := -0.3
	var c := [Vector2(-wide, y0), Vector2(wide, y0), Vector2(wide, y1), Vector2(-wide, y1)]
	for i in 4:
		var a: Vector2 = c[i]
		var e: Vector2 = c[(i + 1) % 4]
		var n := on.basis * Vector3(-(a.x + e.x), y0 + y1 - a.y - e.y, 0.0).normalized()
		g.paint(pal[7], G.DARK, 0.0, 0.45)
		var upright := i % 2 == 1      # (par: a fire climbs it, that high; UV: along it, up it)
		g.par = Vector4(1.0 if upright else 0.0, y1 - y0, 0, 0)
		var u0 := Vector2(z0, a.y - y0) if upright else Vector2(a.x, z0)
		var u1 := Vector2(z0, e.y - y0) if upright else Vector2(e.x, z0)
		var deep := Vector2(z1 - z0, 0.0) if upright else Vector2(0.0, z1 - z0)
		g.quad_uv(on * Vector3(a.x, a.y, z0), on * Vector3(e.x, e.y, z0), on * Vector3(e.x, e.y, z1), on * Vector3(a.x, a.y, z1), n, u0, u1, u1 + deep, u0 + deep)
	g.paint(pal[7], G.DARK, 0.0, 0.7)
	g.par = Vector4(1.0, y1 - y0, 0, 0)
	g.quad_uv(on * Vector3(-wide, y0, z1), on * Vector3(wide, y0, z1), on * Vector3(wide, y1, z1), on * Vector3(-wide, y1, z1), on.basis.z,
			Vector2(-wide, 0), Vector2(wide, 0), Vector2(wide, y1 - y0), Vector2(-wide, y1 - y0))


func _half_width(bay: Array) -> float:
	return (float(bay[1]) - float(bay[0])) * 0.5


func _upright(g: G, pal: Array, s: float, inner: bool, i: int, own: float) -> void:
	var y0 := FOOT + 0.002
	var y1 := h - UNDER + 0.002
	var mid := (y0 + y1) * 0.5
	var tall := y1 - y0
	var on := _on_side(s, SKIN, mid, inner)
	if i % _every != 0:
		g.paint(pal[1], G.IRON if look == 2 else G.PAINT)
		g.plate(on, Vector3(0.07 if look == 1 else 0.09, tall, SKIN - 0.01), 0.008)
		return
	i /= _every
	match look:
		0:
			g.paint(pal[1], G.PAINT)
			g.plate(on, Vector3(0.1, tall, SKIN - 0.008), 0.008)
			var face := on.translated_local(Vector3(0, 0, SKIN - 0.008))
			if i % 2 == 0 and tall > 0.2:   # a bearing's cap, its grease cup on top (steel: nobody should take it for a button)
				g.paint(pal[5], G.STEEL)
				g.turned(face, [Vector2(0.041, 0.0), Vector2(0.041, 0.01), Vector2(0.034, 0.016), Vector2(0.0, 0.02)], 12)
				g.turned(face * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.036, 0.011)), [Vector2(0.007, 0.0), Vector2(0.007, 0.014), Vector2(0.0125, 0.017), Vector2(0.0125, 0.03), Vector2(0.0, 0.034)], 8)
			g.paint(pal[5], G.STEEL)
			for y in [-0.36, 0.36]:
				g.bolt(face.translated_local(Vector3(0, y * tall, 0)), 0.013)
			_foot_pad(g, pal, s, inner)
			if i % 2 == 0:   # the rail's joint: a strap over it
				g.paint(pal[5], G.STEEL)
				var strap := _on_side(s, 0.0, h - 0.047, inner)
				g.plate(strap, Vector3(0.17, 0.036, 0.007), 0.003)
				for x in [-0.055, 0.055]:
					g.bolt(strap.translated_local(Vector3(x, 0, 0.007)), 0.009)
		1:
			# half a fluted column, a gilt foot and head
			var r := 0.03
			g.paint(pal[1], G.PAINT, 0.0, 1.0)
			var low := -tall * 0.5 + 0.045
			var high := tall * 0.5 - 0.055
			_half_turned(g, on, [Vector2(r, low), Vector2(r * 0.86, high)], 8, G.GILT_FLUTES)
			g.paint(pal[1], G.BRASS)
			_half_turned(g, on, [Vector2(r + 0.004, -tall * 0.5), Vector2(r + 0.004, low - 0.018), Vector2(r - 0.003, low - 0.01), Vector2(r + 0.002, low - 0.003), Vector2(r - 0.002, low + 0.004)], 8)
			_half_turned(g, on, [Vector2(r * 0.86, high - 0.006), Vector2(r + 0.001, high + 0.002), Vector2(r * 0.84, high + 0.012), Vector2(r + 0.004, high + 0.036), Vector2(r + 0.004, tall * 0.5)], 8)
		2:
			# an iron rib, a horn curling out of it
			g.paint(pal[1], G.IRON)
			g.plate(on, Vector3(0.085, tall, SKIN - 0.01), 0.012)
			var face := on.translated_local(Vector3(0, 0, SKIN - 0.012))
			g.paint(pal[6], G.BRASS)
			for y in [-0.4, 0.02]:
				g.bolt(face.translated_local(Vector3(0, y * tall, 0.002)), 0.014, 8)
			if tall > 0.2:
				g.turned(face.translated_local(Vector3(0, tall * 0.2, 0)), [Vector2(0.03, -0.004), Vector2(0.03, 0.007), Vector2(0.024, 0.011)], 10)
				g.paint(Color(0.09, 0.07, 0.075), G.PAINT)
				var pts := []
				for p: Vector2 in [Vector2(0.0, 0.0), Vector2(0.028, 0.006), Vector2(0.046, 0.034), Vector2(0.044, 0.072), Vector2(0.03, 0.1)]:
					pts.append(face * Vector3(0, tall * 0.2 + p.y - 0.004, p.x))
				g.tube(G.spline(pts, 2), G.spline_radii([0.022, 0.0205, 0.016, 0.0095, 0.001], 2), 7, false, false)
			_claw(g, pal, s, inner)
		_:
			# angle iron, bolts that don't match, here and there a timber instead
			if own > 0.8:
				g.paint(Color(0.5, 0.41, 0.32), G.BOARD)
				g.board(on * Transform3D(Basis(Vector3.RIGHT, PI * 0.5).rotated(Vector3.BACK, 0.03), Vector3(0, 0, 0.0)) , Vector3(0.1, 0.05, tall), own * 50.0, 0.05, 0.006)
			else:
				g.paint(pal[1] if own > 0.3 else Color(0.5, 0.45, 0.4), G.PAINT)
				g.plate(on * Transform3D(Basis(Vector3.BACK, (own - 0.4) * 0.06), Vector3.ZERO), Vector3(0.075, tall + 0.004, 0.012), 0.004)
				g.plate(on.translated_local(Vector3(-0.034, 0, 0)), Vector3(0.012, tall, SKIN - 0.008), 0.003)
				g.paint(pal[5], G.STEEL)
				for y in [-0.37, -0.02, 0.35]:
					if fposmod(own * 7.0 + y * 3.0, 1.0) > 0.25:
						g.bolt(on * Transform3D(Basis(Vector3.BACK, own * 3.0 + y * 5.0), Vector3(0.008, y * tall, 0.012)), 0.0125)
			if i % 3 == 0:
				g.paint(Color(0.45, 0.37, 0.29), G.BOARD)
				g.board(_on_side(s, 0.045, 0.024, inner) * Transform3D(Basis(Vector3.UP, 0.12 * (own - 0.5)), Vector3.ZERO), Vector3(0.2, 0.048, 0.1), own * 20.0)
			if i % 2 == 0:
				g.paint(pal[5], G.STEEL)
				var strap := _on_side(s, 0.0, h - 0.047, inner) * Transform3D(Basis(Vector3.BACK, (own - 0.5) * 0.1), Vector3.ZERO)
				g.plate(strap, Vector3(0.17, 0.036, 0.006), 0.003)
				g.bolt(strap.translated_local(Vector3(-0.055, 0, 0.006)), 0.009)


# Something turned about an upright axis standing against the side: its front half.
func _half_turned(g: G, on: Transform3D, prof: Array, sides: int, moulding := 1.0) -> void:
	var was: Transform3D = g.xf
	if moulding != 1.0:
		g.finish = G.PAINT
	g.xf = was * on
	g.lathe(prof, sides, Vector3.ZERO, PI, TAU)
	g.xf = was


func _foot_pad(g: G, pal: Array, s: float, inner: bool) -> void:
	var on := _on_side(s, 0.045, 0.0, inner)
	g.paint(pal[5], G.STEEL)
	var was: Transform3D = g.xf
	g.xf = was * on
	g.lathe([Vector2(0.042, 0.0), Vector2(0.042, 0.01), Vector2(0.017, 0.018), Vector2(0.017, 0.042)], 12)
	g.xf = was


# An iron paw: three toes, a copper nail on each.
func _claw(g: G, pal: Array, s: float, inner: bool) -> void:
	var on := _on_side(s, 0.03, 0.0, inner)
	for x in [-1.0, 0.0, 1.0]:
		var d := Vector3(x * 0.4, 0, 1.0).normalized()
		g.paint(pal[1], G.IRON)
		g.tube(PackedVector3Array([on * Vector3(x * 0.018, 0.046, -0.02), on * (Vector3(x * 0.03, 0.03, 0.004) + d * 0.004), on * (Vector3(x * 0.034, 0.012, 0.012) + d * 0.012)]), [0.02, 0.018, 0.011], 6)
		g.paint(pal[6], G.BRASS)
		g.tube(PackedVector3Array([on * (Vector3(x * 0.034, 0.013, 0.012) + d * 0.01), on * (Vector3(x * 0.036, 0.003, 0.02) + d * 0.022)]), [0.008, 0.001], 5, false, false)


# The floor between the lanes, and a well under each of its grates.
func _island(g: G, pal: Array) -> void:
	var gap: float = b.bend - edge
	var y := h - 0.013
	g.paint(pal[0] if look != 2 else pal[1], G.PAINT)
	if look == 0:
		g.paint(Color(0.36, 0.385, 0.41), G.PAINT)
	elif look == 3:
		g.paint(Color(0.4, 0.45, 0.4), G.PAINT)
	g.finish = G.PANEL
	g.par = Vector4(b.run * 0.5, gap, ISLAND, 0.0)
	var up := Vector3.UP
	var ring := []
	for s: float in _stations(0.0, b.loop(), gap + 0.0):
		var p: Vector3 = b.at(s, -edge, y)
		if ring.is_empty() or p.distance_to(ring[-1]) > 0.001:
			ring.append(p)
	# (two halves of a circle and what is between them: strips from the front edge to the back)
	var front := ring.filter(func(p: Vector3): return p.z > 0.0001)
	var ends := []
	for p: Vector3 in front:
		ends.append(p)
	ends.sort_custom(func(p: Vector3, q: Vector3): return p.x < q.x)
	var tips := [Vector3(-b.run * 0.5 - gap, y, 0), Vector3(b.run * 0.5 + gap, y, 0)]
	for i in ends.size() + 1:
		var a: Vector3 = tips[0] if i == 0 else ends[i - 1]
		var e: Vector3 = tips[1] if i == ends.size() else ends[i]
		var a2 := Vector3(a.x, y, -a.z)
		var e2 := Vector3(e.x, y, -e.z)
		var pts := [a, e, e2, a2]
		g.quad_uv(a, e, e2, a2, up, Vector2(a.x, a.z), Vector2(e.x, e.z), Vector2(e2.x, e2.z), Vector2(a2.x, a2.z))
	for w: Array in wells():
		var c: Vector3 = w[0]
		var r: float = w[1] + 0.02
		g.paint(pal[7], G.DARK, 0.0, 0.5)
		var at := Vector3(c.x, 0.0, c.z)
		g.par = Vector4(1.0, 0.17, 0, 0)
		var low := up * (y - 0.17)
		var high := up * (y - 0.002)
		for i in 24:
			var a := TAU * i / 24.0
			var e := TAU * (i + 1) / 24.0
			var pa := Vector3(cos(a), 0, sin(a))
			var pe := Vector3(cos(e), 0, sin(e))
			g.tri(at + pa * r + high, at + pe * r + high, at + pe * r + low, -pa, -pe, -pe, Vector2(a * r, 0.17), Vector2(e * r, 0.17), Vector2(e * r, 0))
			g.tri(at + pa * r + high, at + pe * r + low, at + pa * r + low, -pa, -pe, -pa, Vector2(a * r, 0.17), Vector2(e * r, 0), Vector2(a * r, 0))
		g.paint(pal[7], G.DARK, 0.0, 0.8)
		g.par = Vector4.ZERO
		for i in 24:
			var a := Vector2.from_angle(TAU * i / 24.0) * r
			var e := Vector2.from_angle(TAU * (i + 1) / 24.0) * r
			g.tri(at + low, at + low + Vector3(a.x, 0, a.y), at + low + Vector3(e.x, 0, e.y), up, up, up, Vector2.ZERO, a, e)


# The island's round grates: [middle, radius] (mover_glsl.gd ISLAND cuts them where this says).
func wells() -> Array:
	var gap: float = b.bend - edge
	if not filled or gap < 0.42 or h < 0.28:
		return []
	var n := maxi(1, floori((b.run + 0.6) / 2.3))
	var out := []
	for i in n:
		out.append([Vector3(-b.run * 0.5 + b.run * (i + 0.5) / n, 0.0, 0.0), minf(0.43, gap - 0.16)])
	return out


# ---------------------------------------------------------------- what turns
# A corner says about which axle it turns (CUSTOM0: a point on it, and how often in one lap of the belt; UV2: which way it
# points), UV: where it is on the wheel's face, COLOR.a: how big the wheel is.

func works_mesh() -> ArrayMesh:
	var pal: Array = PALETTE[look]
	var g := G.new("belt", look)
	for bay: Array in _bays:
		if not bay[3] in [WINDOW, PORT]:
			continue
		var on := _on_side((float(bay[0]) + float(bay[1])) * 0.5, 0.0, (FOOT + h - UNDER) * 0.5, bay[2])
		var out: float = b.yaw((float(bay[0]) + float(bay[1])) * 0.5) + (PI if bay[2] else 0.0)
		# a train of wheels, their teeth in one another's gaps
		var k := scale_
		var train := [[-0.2656, 0.0, 16, -0.125], [-0.0664, 0.0, 8, -0.125], [0.0996, 0.0, 12, -0.125], [0.3320, 0.0, 16, -0.125]] if bay[3] == WINDOW else [[-0.052, -0.012, 16, -0.12], [0.1395, 0.0428, 8, -0.12]]
		var at_ := 0.0
		for i in train.size():
			var t: Array = train[i]
			if i > 0:
				at_ = _meshed(train[i - 1], t, at_)
			_wheel(g, pal, on, Vector3(t[0], t[1], t[3]) * Vector3(k, k, 1.0), t[2], at_, -1.0 if i % 2 == 0 else 1.0, out, k, i)
		if bay[3] == WINDOW and k > 0.8:   # the rollers the plates run on
			for i in 4:
				_roller(g, pal, on, Vector3((i - 1.5) * 0.24, (h - UNDER - FOOT) * 0.5 - 0.045, -0.2), out, 1.0 if bay[2] else -1.0)
	for w: Array in wells():
		var on := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(w[0].x, h - 0.013, w[0].z))
		var teeth := roundi((float(w[1]) - 0.08) / 0.0133)
		_wheel(g, pal, on, Vector3(0, 0, -0.09), teeth, 0.0, -1.0, INF, 1.6, 0)
	return g.commit() if g.triangles() > 0 else null


# How far a wheel is turned for its teeth to fit those of the one before it.
static func _meshed(a: Array, c: Array, was: float) -> float:
	var ra: float = a[2] * TOOTH
	var rc: float = c[2] * TOOTH
	var to := atan2(float(c[1]) - float(a[1]), float(c[0]) - float(a[0]))
	var pitch := TAU / int(a[2])
	var off := fposmod(was - to + pitch * 0.5, pitch) - pitch * 0.5      # the nearest tooth of a, from the line between them
	return to + PI - (off * ra + PI * TOOTH) / rc


# A toothed wheel: `c` its middle on `on`, z out of its face.
func _wheel(g: G, pal: Array, on: Transform3D, c: Vector3, teeth: int, at_: float, way: float, yaw_: float, k: float, i: int) -> void:
	var tooth := TOOTH * k
	var r := teeth * tooth
	var pitch := TAU * TOOTH
	var laps: float = maxf(1.0, roundf(b.loop() / pitch / 48.0)) * 48.0 / teeth if yaw_ != INF else maxf(1.0, roundf(b.loop() / (TAU * r) * 0.5))
	var o := on * c
	g.par = Vector4(o.x, o.y, o.z, way * laps)
	var tag := Vector2(6.0, 0.0) if yaw_ == INF else Vector2(5.0, yaw_)
	var thick := 0.034
	var col: Color = pal[5] if i % 2 == 0 else pal[5].lerp(pal[6], 0.75)
	g.col = col
	g.finish = r
	g.tag = tag
	var rim_ := []
	for t in teeth:
		var a := at_ + TAU * t / teeth
		var w := TAU / teeth
		for p: Array in [[-0.29, -1.15], [-0.13, 1.0], [0.13, 1.0], [0.29, -1.15]]:
			var rr := r + float(p[1]) * tooth
			rim_.append(Vector2(cos(a + float(p[0]) * w), sin(a + float(p[0]) * w)) * rr)
	var n := on.basis.z.normalized()
	for j in rim_.size():
		var p: Vector2 = rim_[j]
		var q: Vector2 = rim_[(j + 1) % rim_.size()]
		g.tri(on * (c + Vector3(p.x, p.y, 0)), on * (c + Vector3(q.x, q.y, 0)), on * c, n, n, n, p, q, Vector2.ZERO)
		var way2 := q - p
		var out := (on.basis * Vector3(way2.y, -way2.x, 0)).normalized()
		var far := Vector2(9, 9)
		var back := Vector3(0, 0, -thick)
		g.tri(on * (c + Vector3(p.x, p.y, 0)), on * (c + Vector3(q.x, q.y, 0)), on * (c + Vector3(q.x, q.y, 0) + back), out, out, out, far, far, far)
		g.tri(on * (c + Vector3(p.x, p.y, 0)), on * (c + Vector3(q.x, q.y, 0) + back), on * (c + Vector3(p.x, p.y, 0) + back), out, out, out, far, far, far)
	# its hub, a nut on the axle
	g.col = pal[6] if i % 2 == 0 else pal[5]
	g.finish = 0.0
	var hub := clampf(r * 0.24, 0.018, 0.06)
	g.turned(on.translated_local(c), [Vector2(hub, -0.001), Vector2(hub, 0.012), Vector2(hub * 0.8, 0.016), Vector2(hub * 0.45, 0.016)], 12)
	g.bolt(on.translated_local(c + Vector3(0, 0, 0.014)), hub * 0.55)


func _roller(g: G, pal: Array, on: Transform3D, c: Vector3, yaw_: float, way: float) -> void:
	var o := on * c
	var r := 0.036
	g.par = Vector4(o.x, o.y, o.z, way * roundf(b.loop() / (TAU * r)))
	g.tag = Vector2(5.0, yaw_)
	g.finish = 0.0
	g.col = pal[5]
	g.turned(on.translated_local(c), [Vector2(r, -0.05), Vector2(r, 0.0), Vector2(r * 0.86, 0.006), Vector2(r * 0.5, 0.006), Vector2(r * 0.4, 0.0), Vector2(0.0, 0.0)], 12)
	g.col = pal[6]
	g.bolt(on.translated_local(c + Vector3(0, 0, -0.001)), r * 0.3)


# ---------------------------------------------------------------- the plates
# One flat strip, its edges tucked in under the rails. (All that is drawn on it: the shader below.)
func plates_mesh() -> ArrayMesh:
	var g := G.new("belt", look)
	_sweep(g, [Vector2(-half - 0.008, h - 0.035), Vector2(-half + 0.012, h - 0.004), Vector2(-half + 0.024, h),
			Vector2(half - 0.024, h), Vector2(half - 0.012, h - 0.004), Vector2(half + 0.008, h - 0.035)], 0.0, b.loop())
	return g.commit()


# Overlapping plates, like a baggage carousel's: each lies with its rear edge over the next one's front, a bevel and a shadow at
# the joint, scuffs of its own, the sign on every fourth, drawn long because one sees it at a slant. `travel` (m) is this belt's
# own, written by pose(): so every belt has a material to itself, and no instance uniform. Where a pixel is on the loop is
# worked out here from where it is (as conveyor_belt.gd `along` does): by vertices it would bend at the triangles' seams.
# UV2.x > 4: not a plate but a part of the works: turned about its axle by how far the plates have gone.
const SHADER := """
uniform float travel = 0.0;
uniform float run = 7.0;
uniform float bend = 1.5;
uniform float half_width = 0.7;
uniform float plates = 52.0;
uniform vec3 plate = vec3(0.2);
uniform vec3 edge = vec3(0.34);
uniform vec3 line = vec3(0.9, 0.68, 0.14);
uniform vec3 mark = vec3(0.9);
uniform float ember = 0.0;
uniform float gloss = 0.1;
uniform float use_wear = 0.0;

varying flat float works;
varying flat float big;

// metres along the middle line, and out from it
vec2 along(vec2 p) {
	float hr = run * 0.5;
	if (abs(p.x) <= hr) {
		return p.y >= 0.0 ? vec2(p.x + hr, p.y - bend) : vec2(run + PI * bend + hr - p.x, -p.y - bend);
	}
	float side = sign(p.x);
	vec2 c = vec2(abs(p.x) - hr, side * p.y);
	return vec2((side > 0.0 ? run : 2.0 * run + PI * bend) + atan(c.x, c.y) * bend, length(c) - bend);
}

void vertex() {
	works = UV2.x;
	big = COLOR.a;
	if (UV2.x > 4.0) {
		vec3 ax = UV2.x > 5.5 ? vec3(0.0, 1.0, 0.0) : vec3(sin(UV2.y), 0.0, cos(UV2.y));
		float a = TAU * fract(CUSTOM0.w * travel / (2.0 * run + TAU * bend));
		vec3 v = VERTEX - CUSTOM0.xyz;
		VERTEX = CUSTOM0.xyz + v * cos(a) + cross(ax, v) * sin(a) + ax * dot(ax, v) * (1.0 - cos(a));
		NORMAL = NORMAL * cos(a) + cross(ax, NORMAL) * sin(a) + ax * dot(ax, NORMAL) * (1.0 - cos(a));
	}
	lp = VERTEX;
}

void of_the_works(inout Surf s, vec3 col, vec2 uv, float aa, float fine) {
	s.c = col;
	s.metal = 0.5;
	s.rough = 0.42;
	float r = length(uv);
	if (r < 5.0 && big > 0.01) {     // a wheel's face: a sunk web with holes in it, a turned rim
		float web = max(r - big * 0.76, big * 0.36 - r);
		sunk(s, web, 0.006, aa);
		float n = big > 0.2 ? 8.0 : 5.0;
		float a = mod(atan(uv.y, uv.x), TAU / n) - TAU * 0.5 / n;
		float hole = length(vec2(cos(a), sin(a)) * r - vec2(big * 0.56, 0.0)) - big * 0.13;
		inlay(s, hole, vec3(0.03), aa);
		groove(s, r - big * 0.84, 0.002, 0.001, aa);
	}
#if LOOK == 2
	s.glow = vec3(1.0, 0.2, 0.02) * 0.012;
#elif LOOK == 1
	s.glow = lin(s.c) * 0.12;
	s.metal = 0.35;
#else
	s.glow = lin(s.c) * 0.05;
#endif
	if (use_wear > 0.0) {
		worn(s, vec3(uv * 1.5, big * 9.0), 0.02, 0.8);
	}
}

void fragment() {
	Surf s;
	s.c = plate;
	s.gold = 0.0;
	s.h = 0.0;
	s.sh = 1.0;
	s.rough = 0.5;
	s.metal = 0.0;
	s.glow = vec3(0.0);
	s.cut = -1.0;
	// (a pixel's size here, taken from where it is: s itself jumps where the loop closes)
	float px = max(length(dFdx(lp)), length(dFdy(lp)));
	float aa = 0.6 * px + 0.0003;
	float fine = smoothstep(0.008, 0.002, px);
	float glint = 0.0;
	vec2 sd = along(lp.xz);
	if (works > 4.0) {
		of_the_works(s, COLOR.rgb, UV, aa, fine);
	} else {
		float len = (2.0 * run + 2.0 * PI * bend) / plates;
		float x = sd.y / half_width;
#if LOOK == 1
		float bow = 0.05 * (1.0 - x * x) + 0.032 * abs(cos(x * 4.712));       // scalloped, like a cloud's edge
#elif LOOK == 2
		float bow = 0.115 * (1.0 - pow(abs(x), 1.35));                         // pointed, like a scale
#else
		float bow = 0.085 * (1.0 - x * x);
#endif
		float u = (sd.x - travel - bow) / len;
		float k = floor(u);
		float id = mod(k, plates);
		float f = fract(u) * len;          // m from this plate's rear edge
		float luck = hh(vec3(id, 3.0, 1.0));
		vec2 own = vec2(f + id * 7.31, sd.y + id * 3.17);
		float grain = n3(vec3(own * 130.0, 1.0));
		float cloud = n3(vec3(own * 5.0, 2.0)) * 0.6 + n3(vec3(own * 13.0, 5.0)) * 0.4;
		float scuff = smoothstep(0.62, 0.86, n3(vec3(own.x * 6.0, own.y * 46.0, 3.0))) * smoothstep(0.35, 0.7, cloud);
		s.rough = mix(0.84, 0.34, gloss) + (cloud - 0.5) * 0.18;
		s.c *= 0.9 + 0.12 * luck + 0.14 * (cloud - 0.5);
		vec2 q = vec2(f - len * 0.5, sd.y);
		bool signed_ = mod(id, 4.0) < 0.5;
		// the sign: seen from outside, upright; drawn long across the belt, like what is painted on a road
		vec2 ep = vec2(sd.x - travel - (k + 0.5) * len - (LOOK == 1 ? 0.08 : (LOOK == 2 ? 0.1 : 0.083)), -sd.y - 0.045) / vec2(0.186, 0.33);
		float sg = signed_ && abs(ep.x) < 1.1 && abs(ep.y) < 1.1 ? emblem(ep) * 0.186 : 9.0;
#if LOOK == 0
		// rubber faced: ribs across it for grip, steel at its ends
		float ribs = abs(mod(f, 0.0375) - 0.01875) - 0.0085;
		float field = max(abs(sd.y) - (half_width - 0.15), max(0.05 - f, 0.05 - len + f));
		float rib = max(max(ribs, field), 0.03 - sg);
		s.h += 0.0022 * smoothstep(0.002, -0.002, rib) * fine;
		s.c *= mix(1.0, 1.0 + 0.3 * smoothstep(aa, -aa, rib) - 0.1, fine);
		rivet(s, vec2(abs(sd.y) - half_width + 0.045, abs(q.x) - len * 0.28), 0.011, aa);
#elif LOOK == 1
		// enamel, a gilt line following the edge, a feather to either side (not beside the sign)
		float rear = abs(f - 0.034) - 0.006;
		raised(s, max(rear, abs(sd.y) - half_width + 0.05), 0.0015, 0.006, aa);
		float fe = 9.0;
		for (int i = 0; i < 3; i++) {
			fe = min(fe, leaf(vec2(abs(sd.y) - 0.34, q.x * 1.0 + 0.045 - 0.045 * float(i)), 0.42 - 0.24 * float(i), 0.2 - 0.03 * float(i), 0.018));
		}
		fe = signed_ ? 9.0 : fe;
		inlay(s, fe, mix(plate, edge, 0.8), aa);
		inlay(s, abs(fe) - 0.002, line, aa);
#elif LOOK == 2
		// a scale of hammered iron, riveted
		iron(s, vec3(own, id), fine);
		s.metal = 0.35;
		groove(s, f - 0.05, 0.004, 0.0015, aa);
		rivet(s, vec2(abs(abs(sd.y) - 0.42) - 0.16, f - 0.085), 0.0135, aa);
#else
		// some of them have been replaced
		if (luck > 0.8) {
			s.c = vec3(0.46, 0.44, 0.42) * (0.85 + 0.2 * n3(vec3(own * vec2(8.0, 60.0), 1.0)));
			s.metal = 0.45;
			s.rough = 0.5;
		} else if (luck < 0.16) {
			s.c = vec3(0.37, 0.28, 0.21) * (0.85 + 0.3 * cloud);
		}
		s.h += 0.004 * n3(vec3(own * 4.0, 9.0));      // (dented)
		rivet(s, vec2(abs(sd.y) - half_width + 0.045, abs(q.x) - len * 0.28), hh(vec3(id, sign(q.x), sign(sd.y))) > 0.75 ? 0.004 : 0.011, aa);
#endif
		s.c = mix(s.c, edge, scuff * (0.22 + 0.35 * use_wear));
		// the line along either side, worn through here and there
		float side = abs(abs(sd.y) - (half_width - 0.095)) - 0.0145;
		float wornat = LOOK == 1 ? 0.0 : smoothstep(0.62 - 0.3 * use_wear, 0.8 - 0.3 * use_wear, n3(vec3(own * vec2(11.0, 40.0), 4.0)));
		s.c = mix(s.c, line, smoothstep(aa, -aa, side) * (1.0 - wornat) * (LOOK == 3 && luck > 0.8 ? 0.0 : 1.0));
		if (sg < 5.0) {
			float kk = smoothstep(aa, -aa, sg);
			s.sh *= 1.0 - 0.35 * smoothstep(0.012, 0.0, sg) * (1.0 - kk);
			float gone = use_wear > 0.0 ? 0.8 * smoothstep(0.54, 0.8, n3(vec3(own * vec2(40.0, 26.0), 6.0))) : 0.25 * scuff;
			s.c = mix(s.c, mark, kk * (1.0 - gone));
			s.metal *= 1.0 - kk;
			s.h += 0.0012 * smoothstep(0.0, 0.008, -sg);
#if LOOK == 1
			glint = kk;
#elif LOOK == 2
			s.glow += vec3(1.0, 0.2, 0.03) * 0.55 * kk * (1.0 - gone);
#endif
		}
		// the joint: this plate's rear edge catches the light, the one before it lies in its shade
		float rim = smoothstep(0.02 + px, 0.004, f);
		float shade = smoothstep(0.05 + px, 0.0, len - f);
		float gap = smoothstep(0.006 + px, 0.001, len - f);
		s.c = mix(s.c, edge, rim * 0.8);
		s.sh *= 1.0 - shade * (LOOK == 1 ? 0.3 : 0.5);
		s.sh *= 1.0 - 0.72 * gap;
		s.sh *= 1.0 - 0.4 * smoothstep(half_width - 0.04, half_width, abs(sd.y));
		s.h += 0.004 * smoothstep(0.0, 0.016, f) - 0.004 * smoothstep(0.012, 0.0, f) - 0.02 * f;
		s.rough += (grain - 0.5) * 0.12 * fine;
		s.glow += vec3(1.0, 0.22, 0.03) * ember * smoothstep(0.034 + px, 0.0, len - f) * (0.5 + 0.7 * n3(vec3(sd.y * 7.0, id * 5.0, 1.0)));
		if (use_wear > 0.0) {
			worn(s, vec3(own * 0.8, 3.0), min(f, len - f), 0.5);
		}
	}
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	float hx = dFdx(s.h);
	float hy = dFdy(s.h);
	{
		// (a step in height from plate to plate is a line, not a wall)
		float most = px * 1.2;
		hx = clamp(hx, -most, most);
		hy = clamp(hy, -most, most);
		vec3 r1 = cross(dpy, NORMAL);
		vec3 r2 = cross(NORMAL, dpx);
		float det = dot(dpx, r1);
		vec3 bn = abs(det) * NORMAL - sign(det) * (hx * r1 + hy * r2) * mix(0.35, 1.0, fine);
		if (dot(bn, bn) > 1e-24) {
			NORMAL = normalize(bn);
		}
	}
	float g = max(s.gold, glint);
	ALBEDO = lin(mix(s.c, line, s.gold)) * s.sh;
	ROUGHNESS = clamp(mix(s.rough, 0.36, g), 0.05, 1.0);
	METALLIC = mix(s.metal, 0.55, g);
	SPECULAR = 0.45;
	EMISSION = s.glow + lin(mix(s.c, line, s.gold)) * 0.14 * g;
}
"""


func plates_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = plates_shader(look)
	m.set_shader_parameter("run", b.run)
	m.set_shader_parameter("bend", b.bend)
	m.set_shader_parameter("half_width", half)
	m.set_shader_parameter("plates", float(maxi(8, roundi(b.loop() / PLATE / 4.0) * 4)))
	var p: Array = PLATES[look]
	var names := ["plate", "edge", "line", "mark"]
	for i in 4:
		m.set_shader_parameter(names[i], G.seen(p[i]))
	m.set_shader_parameter("ember", p[4])
	m.set_shader_parameter("gloss", p[5])
	m.set_shader_parameter("use_wear", WEAR[look])
	return m


static func plates_shader(look_: int) -> Shader:
	return G.shader_of("plates|%d" % look_, G.Glsl.HEAD.replace("%LOOK%", str(look_)) + SHADER)


# For fx_warmup.gd.
static func materials() -> Array:
	var out := []
	for l in 4:
		var m := ShaderMaterial.new()
		m.shader = plates_shader(l)
		out.append(m)
	return out
