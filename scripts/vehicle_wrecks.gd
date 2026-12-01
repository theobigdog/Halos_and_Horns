# Cars that have seen better days (Ted, Dec 1: "an older, beat-up car, as well as a couple that look to have been in
# an accident or two... having an option for a fucked up car or two would be fun too"). Each is one of vehicles.gd's
# own cars, taken apart into small triangles, knocked about, rusted and put back together:
#   city/car_wreck_old    an old banger: faded, rusted through at the sills and arches, one door off another car,
#                         dents all over, a flat tyre, a blind headlamp, a bag taped over a window
#   city/car_wreck_front  drove into something: the nose shoved in, bonnet buckled up, bumper hanging, glass starred
#   city/car_wreck_side   hit side on: both doors caved in, the roof pulled over, a wheel folded under
#   city/car_wreck_burnt  burnt out: bare scorched metal, no glass, no tyres, sat down on its rims
# Creative's Style paints them like any other car. Looks and shape only: solid as the others are.
extends RefCounted

const IDS := ["city/car_wreck_old", "city/car_wreck_front", "city/car_wreck_side", "city/car_wreck_burnt"]
const EDGE := 0.22       # m: the bodywork is cut up until no edge is longer (a dent needs something to bend)
const RUST := Color(0.36, 0.16, 0.07)
const RUST_L := Color(0.55, 0.28, 0.11)
const BARE := Color(0.42, 0.42, 0.43)
const SOOT := Color(0.045, 0.042, 0.042)


static var _fnl: FastNoiseLite


# 0 to 1, a lattice a metre across. (Native: with a noise of our own a wreck took six seconds to make.)
static func _noise(p: Vector3) -> float:
	if _fnl == null:
		_fnl = FastNoiseLite.new()
		_fnl.noise_type = FastNoiseLite.TYPE_VALUE
		_fnl.fractal_type = FastNoiseLite.FRACTAL_NONE
		_fnl.frequency = 1.0
		_fnl.seed = 7
	return clampf(_fnl.get_noise_3dv(p) * 0.5 + 0.5, 0.0, 1.0)


static func _fbm(p: Vector3) -> float:
	return _noise(p) * 0.55 + _noise(p * 2.3 + Vector3(5, 1, 9)) * 0.3 + _noise(p * 5.1 + Vector3(2, 7, 3)) * 0.15


# A mesh's triangles: [[a, b, c, colour a, b, c], ...], cut up until no edge is longer than `edge`.
static func _tris(mesh: ArrayMesh, edge: float) -> Array:
	var out := []
	for si in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(si)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var c: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		var idx = arr[Mesh.ARRAY_INDEX]
		var count: int = idx.size() if idx != null and not idx.is_empty() else v.size()
		for t in range(0, count - 2, 3):
			var k := [idx[t], idx[t + 1], idx[t + 2]] if idx != null and not idx.is_empty() else [t, t + 1, t + 2]
			var stack := [[v[k[0]], v[k[1]], v[k[2]], c[k[0]], c[k[1]], c[k[2]], n[k[0]], n[k[1]], n[k[2]]]]
			while not stack.is_empty():
				var q: Array = stack.pop_back()
				var l0: float = (q[0] as Vector3).distance_to(q[1])
				var l1: float = (q[1] as Vector3).distance_to(q[2])
				var l2: float = (q[2] as Vector3).distance_to(q[0])
				var most := maxf(l0, maxf(l1, l2))
				if most <= edge:
					out.append(q)
					continue
				# (always the longest edge, cut at its middle: the neighbour across it cuts it in the same place)
				var r := 0 if most == l0 else (1 if most == l1 else 2)
				var a := r
				var b := (r + 1) % 3
				var d := (r + 2) % 3
				var m: Vector3 = ((q[a] as Vector3) + q[b]) * 0.5
				var mc: Color = (q[3 + a] as Color).lerp(q[3 + b], 0.5)
				var mn: Vector3 = ((q[6 + a] as Vector3) + q[6 + b]).normalized()
				stack.append([q[a], m, q[d], q[3 + a], mc, q[3 + d], q[6 + a], mn, q[6 + d]])
				stack.append([m, q[b], q[d], mc, q[3 + b], q[3 + d], mn, q[6 + b], q[6 + d]])
	return out


# Put back together: every corner moved by `bend`, coloured by `tone`, its normal remade from the bent faces round
# it (those that were one smooth surface before stay so). `lift`: pushed this far off what it lies on first.
# `keep`: which triangles survive (by their middle).
static func _remake(list: Array, bend: Callable, tone: Callable, lift := 0.0, keep := Callable()) -> ArrayMesh:
	var faces := {}
	var made := []
	var moved := {}   # (each place is worked out once, however many triangles meet there)
	var toned := {}
	for q: Array in list:
		var mid: Vector3 = ((q[0] as Vector3) + q[1] + q[2]) / 3.0
		if keep.is_valid() and not keep.call(mid):
			continue
		var p := []
		for k in 3:
			var at: Vector3 = (q[k] as Vector3) + (q[6 + k] as Vector3) * lift
			var mk := Vector3i((at * 4000.0).round())
			if not moved.has(mk):
				moved[mk] = bend.call(at)
			p.append(moved[mk])
		var fn: Vector3 = (p[2] - p[0]).cross(p[1] - p[0])
		made.append([p, fn, q])
		for k in 3:
			var key := Vector3i(((q[k] as Vector3) * 1500.0).round())
			if not faces.has(key):
				faces[key] = []
			faces[key].append([fn, q[6 + k]])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for e: Array in made:
		var q: Array = e[2]
		for k in 3:
			var n := Vector3.ZERO
			var own: Vector3 = q[6 + k]
			for f: Array in faces[Vector3i(((q[k] as Vector3) * 1500.0).round())]:
				if own.dot(f[1]) > 0.8:
					n += f[0]
			st.set_normal(n.normalized() if n.length() > 0.0000001 else own)
			var tk := [Vector3i(((q[k] as Vector3) * 2000.0).round()), (q[3 + k] as Color).to_rgba32()]
			if not toned.has(tk):
				toned[tk] = tone.call(q[k], q[3 + k])
			st.set_color(toned[tk])
			st.add_vertex(e[0][k])
	var mesh := ArrayMesh.new()
	if not made.is_empty():
		st.index()
		st.commit(mesh)
	return mesh


# A dent: a push along `d` (how deep is its length) at c, soft-edged, `r` across, a little uneven.
static func _dent(p: Vector3, c: Vector3, r: float, d: Vector3) -> Vector3:
	var k := p.distance_to(c) / r
	if k >= 1.0:
		return Vector3.ZERO
	return d * pow(1.0 - k * k, 1.6) * (0.8 + 0.4 * _noise(p * 9.0))


# Rust on bodywork at p: worst along the sills, round the arches and under the glass, in blotches anywhere.
static func _rusty(p: Vector3, col: Color, much: float, axles: Vector2) -> Color:
	var low := smoothstep(0.62, 0.28, p.y)
	var arch := maxf(smoothstep(0.62, 0.4, Vector2(p.z - axles.x, p.y - 0.34).length()), smoothstep(0.62, 0.4, Vector2(p.z - axles.y, p.y - 0.34).length()))
	var n := _fbm(p * 5.0)
	var k := smoothstep(0.62, 0.74, n + 0.34 * maxf(low, arch) * much + 0.12 * (much - 1.0))
	var deep := smoothstep(0.35, 0.7, _noise(p * 17.0))
	return col.lerp(RUST_L.lerp(RUST, deep), k)


static func meshes(id: String, V) -> Array:
	var parts: Array = V._car_meshes(id)
	var sp: Array = V.CARS[id]
	var L: float = sp[0]
	var axles := Vector2(L * 0.5 - float(sp[6]), -L * 0.5 + float(sp[6]))
	var bend := Callable()
	var tone := Callable()
	var kind := id.get_slice("car_wreck_", 1)
	var seed_at := Vector3(hash(kind) % 97, 3, 11)
	var nose := L * 0.5 - float(sp[1])       # the foot of the windscreen
	match kind:
		"old":
			var dents := [[Vector3(0.93, 0.72, 0.1), 0.42, Vector3(-0.075, 0, 0)], [Vector3(-0.93, 0.66, -0.75), 0.36, Vector3(0.07, 0.01, 0)], [Vector3(-0.9, 0.8, 1.5), 0.4, Vector3(0.08, -0.02, -0.03)],
					[Vector3(0.6, 0.98, 1.55), 0.34, Vector3(0, -0.05, 0)], [Vector3(0.75, 0.6, -2.0), 0.4, Vector3(-0.03, 0, 0.1)], [Vector3(-0.2, 1.85, -0.2), 0.4, Vector3(0, -0.06, 0)], [Vector3(0.5, 0.65, 2.0), 0.32, Vector3(0, 0, -0.07)]]
			bend = func(p: Vector3) -> Vector3:
				var q := p
				for d: Array in dents:
					q += _dent(p, d[0], d[1], d[2])
				# it sits down on its flat tyre (the back left), nose a little high
				q.y -= 0.055 * clampf(-p.x * 0.6 + 0.4, 0.0, 1.0) * clampf(-p.z / 2.0 + 0.4, 0.0, 1.0)
				return q
			tone = func(p: Vector3, c: Color) -> Color:
				var f := c.lerp(Color(0.6, 0.58, 0.54), 0.3 + 0.22 * _fbm(p * 2.1 + seed_at) + 0.16 * smoothstep(0.9, 1.1, p.y))
				# the front right door is off another car
				if p.x > 0.72 and p.y < 1.02 and p.y > 0.34 and p.z < axles.x - 0.48 and p.z > -0.2:
					f = Color(0.35, 0.4, 0.43)
				return _rusty(p + seed_at, f, 1.25, axles) if p.x > 99.0 else _rusty(p, f, 1.2, axles)
		"front":
			bend = func(p: Vector3) -> Vector3:
				var q := p
				var t := clampf((p.z - (nose - 0.3)) / (L * 0.5 - nose + 0.3), 0.0, 1.0)
				# shoved in, worse on the left; what is shoved in has to go somewhere: up and out, in folds
				var side := 0.62 + 0.38 * clampf(-p.x, -1.0, 1.0)
				var high := smoothstep(0.35, 1.0, p.y)
				q.z -= t * t * 0.62 * side * (0.75 + 0.25 * high) * (0.85 + 0.3 * _noise(p * 4.0))
				q.y += high * sin(t * PI) * 0.27 * side * (0.75 + 0.5 * _noise(Vector3(p.x * 2.2, 0, p.z * 3.0)))
				q.y += high * 0.05 * t * sin(p.z * 15.0 + p.x * 3.0)
				q.x += signf(p.x) * t * (1.0 - t * 0.4) * 0.12 * smoothstep(0.3, 0.8, absf(p.x)) * (0.5 + _noise(p * 5.0)) * (1.0 if p.y < 1.0 else 0.4)
				q.y -= t * 0.07 * (1.0 - high)
				q += _dent(p, Vector3(-0.85, 0.75, 0.55), 0.5, Vector3(0.07, 0, -0.05))
				return q
			tone = func(p: Vector3, c: Color) -> Color:
				var t := smoothstep(nose - 0.1, L * 0.5, p.z)
				# paint cracked off along the folds
				var off := smoothstep(0.58, 0.7, _fbm(Vector3(p.x * 5.0, p.y * 5.0, p.z * 12.0))) * t
				return c.darkened(0.06 * _fbm(p * 3.0)).lerp(BARE, off * 0.85)
		"side":
			bend = func(p: Vector3) -> Vector3:
				var q := p
				var z := exp(-pow((p.z + 0.1) / 0.85, 2.0))
				var sd := smoothstep(-0.1, 0.95, p.x)
				var low := 1.0 - smoothstep(1.0, 1.75, p.y) * 0.45
				q.x -= 0.46 * z * sd * low * (0.85 + 0.3 * _noise(p * 4.5))
				q.x += 0.035 * z * sd * sin(p.y * 13.0 + p.z * 4.0)
				q.z += (0.1 * sd * z) * signf(p.z + 0.1) * smoothstep(0.0, 0.5, absf(p.z + 0.1)) * -1.0
				# the roof pulled over and buckled
				var up := smoothstep(1.05, 1.8, p.y)
				q.y -= up * 0.14 * z * sd + up * 0.04 * z * sin(p.x * 11.0)
				q.y += 0.05 * z * sd * smoothstep(0.9, 1.1, p.y) * (1.0 - up)
				q += _dent(p, Vector3(-0.93, 0.7, 0.9), 0.4, Vector3(0.05, 0, 0))
				q += _dent(p, Vector3(0.85, 0.7, -1.75), 0.4, Vector3(-0.09, 0, 0.03))
				return q
			tone = func(p: Vector3, c: Color) -> Color:
				var z := exp(-pow((p.z + 0.1) / 0.8, 2.0)) * smoothstep(0.2, 0.9, p.x)
				var off := smoothstep(0.52, 0.66, _fbm(Vector3(p.x * 3.0, p.y * 11.0, p.z * 4.0))) * z
				var k := c.darkened(0.06 * _fbm(p * 3.0)).lerp(BARE, off * 0.9)
				# the other car's paint along it
				return k.lerp(Color(0.86, 0.84, 0.8), smoothstep(0.62, 0.7, _noise(Vector3(2.0, p.y * 26.0, p.z * 2.5))) * z * 0.8)
		"burnt":
			bend = func(p: Vector3) -> Vector3:
				var q := p
				q.y -= 0.095   # (down on its rims)
				var up := smoothstep(1.1, 1.8, p.y)
				q.y -= up * 0.11 * exp(-pow((p.z + 0.2) / 0.7, 2.0)) * (1.0 - 0.5 * absf(p.x)) * (0.8 + 0.4 * _noise(p * 4.0))
				var bon := smoothstep(nose, nose + 0.3, p.z) * smoothstep(0.8, 1.0, p.y)
				q.y += bon * 0.035 * sin(p.x * 6.0 + p.z * 4.0)
				q += (Vector3(_noise(p * 4.0), _noise(p * 4.0 + Vector3(7, 0, 0)), _noise(p * 4.0 + Vector3(0, 9, 0))) - Vector3.ONE * 0.5) * 0.035
				return q
			tone = func(p: Vector3, _c: Color) -> Color:
				var n := _fbm(p * 3.2)
				var k := Color(0.13, 0.11, 0.105).lerp(Color(0.34, 0.29, 0.27), smoothstep(0.5, 0.7, n))            # ash-grey where it burned hottest
				k = k.lerp(RUST_L.lerp(RUST, _noise(p * 14.0)), smoothstep(0.5, 0.68, _fbm(p * 4.0 + Vector3(9, 2, 4))) * 0.9)
				return k.lerp(SOOT, smoothstep(0.5, 0.72, _fbm(p * 2.4 + Vector3(1, 8, 2))) * 0.85)
	var plain := func(p: Vector3, c: Color) -> Color: return c
	var dull := func(p: Vector3, c: Color) -> Color:
		return c.lerp(RUST, 0.75 * smoothstep(0.5, 0.66, _fbm(p * 7.0))).darkened(0.12) if kind in ["old", "burnt"] else c.darkened(0.1)
	var burn := func(p: Vector3, c: Color) -> Color: return SOOT.lerp(RUST, smoothstep(0.45, 0.6, _fbm(p * 6.0)) * 0.8)
	var out := []
	for i in parts.size():
		var list := _tris(parts[i], [EDGE, 0.2, 0.5, 10.0, 10.0, 10.0, 0.22, 0.4][i] if i < 8 else 10.0)
		match i:
			0: out.append(_remake(list, bend, tone))
			1:   # glass: gone (and the dark inside shows) or starred
				var glass := func(p: Vector3, c: Color) -> Color:
					if kind == "burnt":
						return SOOT
					if kind == "side" and p.x > 0.5 and absf(p.z + 0.1) < 1.1:
						return Color(0.03, 0.03, 0.035) if _noise(p * 7.0) > 0.28 else c.lightened(0.3)
					if kind == "old":
						return c.darkened(0.15).lerp(Color(0.5, 0.45, 0.36), 0.25 + 0.3 * _fbm(p * 5.0))   # (grime)
					return c
				out.append(_remake(list, bend, glass, 0.014))
			2:
				# bumpers: the old one's front hangs off one end, the crashed one's is folded
				var tb := func(p: Vector3) -> Vector3:
					var q: Vector3 = bend.call(p)
					if kind == "old" and p.y < 0.6 and p.z < -L * 0.5 + 0.12 and absf(p.y - 0.43) < 0.16:
						q.y -= 0.15 * clampf((p.x + 0.9) / 1.8, 0.0, 1.0)
						q.z -= 0.07 * clampf((p.x + 0.9) / 1.8, 0.0, 1.0)
					if kind == "front" and p.z > L * 0.5 - 0.14 and p.y < 0.6:
						q.y -= 0.24 * smoothstep(-0.2, 0.95, p.x)
						q.z += 0.16 * smoothstep(0.1, 0.95, p.x)
					return q
				out.append(_remake(list, tb, burn if kind == "burnt" else dull, 0.002))
			3:
				var wheels := func(p: Vector3) -> Vector3:
					var q := p
					var left_back := p.x < 0.0 and p.z < 0.0
					if kind == "old" and left_back:   # flat
						q.y -= 0.05
						if q.y < 0.1:
							q.x += signf(p.x) * 0.045 * (1.0 - q.y / 0.1) * (1.0 if absf(p.x) > 0.78 else -0.6)
							q.y = maxf(q.y, 0.0)
					elif kind == "front" and p.z > 0.0:
						q.z -= 0.1 if p.x < 0.0 else 0.05
						if p.x < 0.0:   # splayed out
							q = Vector3(p.x, p.y, q.z) + Vector3(-(p.y - 0.34) * -0.24, 0.0, (p.x + 0.8) * 0.5)
					elif kind == "side" and p.x > 0.0 and p.z < 0.0:
						q.x -= 0.05 - (p.y - 0.34) * 0.3   # folded under
						q.y += absf(p.x - 0.78) * 0.06
					elif kind == "burnt":
						var c := Vector3(p.x, 0.34, axles.x if p.z > 0.0 else axles.y)
						var r := Vector2(p.y - c.y, p.z - c.z).length()
						if r > 0.235:   # (no rubber: what stuck out past the rim is drawn in to it)
							var k := 0.235 / r
							q.y = c.y + (p.y - c.y) * k
							q.z = c.z + (p.z - c.z) * k
						q.y -= 0.105
						q.y = maxf(q.y, 0.0)
					return q
				out.append(_remake(list, wheels, burn if kind == "burnt" else (dull if kind == "old" else plain)))
			4, 5:   # lamps: some are out
				var lit := func(m: Vector3) -> bool:
					match kind:
						"old": return not (i == 4 and m.x > 0.0)
						"front": return not (i == 4)
						"side": return not (i == 5 and m.x > 0.0)
						"burnt": return false
					return true
				out.append(_remake(list, bend, plain, 0.0, lit))
			6: out.append(_remake(list, bend, func(p: Vector3, c: Color) -> Color: return tone.call(p, c).darkened(0.1) if kind != "burnt" else SOOT, 0.0035))
			7: out.append(_remake(list, bend, plain if kind != "burnt" else burn, 0.002))
			_: out.append(parts[i])
	# what is not bent metal: cracks in the glass, tape, a hanging lamp, what has run out underneath
	var b: Dictionary = V._buckets()
	var ch: float = float(sp[4]) - 1.02
	var screen := [Vector3(0, 1.02, nose), Vector3(1, 0, 0), Vector3(0, ch, -0.46).normalized(), Vector3(0, 0.46, ch).normalized()]
	if kind in ["old", "front", "side"]:
		var hit := {"old": Vector2(0.42, 0.28), "front": Vector2(-0.3, 0.42), "side": Vector2(0.5, 0.45)}[kind] as Vector2
		_star(b["trim"], V, screen, hit, 0.3 if kind == "old" else 0.52, 9 if kind == "old" else 15, bend, hash(kind))
	# (a dark hole where a lamp has gone)
	for sx: float in [-1.0, 1.0]:
		if kind == "front" or kind == "burnt" or (kind == "old" and sx > 0.0):
			V._spin(b["matte"], bend.call(Vector3(sx * 0.62, 0.69, L * 0.5 + 0.012)) as Vector3, Vector3(0, 0, 1), [Vector2(0.115, 0.0), Vector2(0.0, 0.0)], 18, Color(0.03, 0.03, 0.03))
	if kind == "front":
		_star(b["trim"], V, screen, Vector2(0.38, 0.3), 0.3, 9, bend, 7)
		# a headlamp out of its socket, hanging by its wire
		var eye := Vector3(0.6, 0.5, L * 0.5 - 0.36)
		V._tb(b["matte"], [Vector3(0.6, 0.66, L * 0.5 - 0.42), Vector3(0.64, 0.6, L * 0.5 - 0.28), eye], 0.011, Color(0.06, 0.06, 0.06), 6, false)
		V._lamp(b, "heads", eye + Vector3(0, -0.06, 0.02), Vector3(0.1, -0.55, 0.8).normalized(), 0.1)
	if kind == "old":
		# a bin bag taped over the back left window, and a strip over the blind headlamp
		var fr := [Vector3(-0.872, 1.02, 0), Vector3(0, 0, 1), Vector3(0.14 / ch, 1, 0).normalized(), Vector3(-1, 0.14 / ch, 0).normalized()]
		V._poly(b["trim"], fr, PackedVector2Array([Vector2(-1.04, 0.05), Vector2(-0.22, 0.05), Vector2(-0.22, 0.63), Vector2(-0.83, 0.63)]), 0.02, Color(0.07, 0.07, 0.08))
		for e: Array in [[Vector2(-0.87, 0.62), Vector2(-0.18, 0.64)], [Vector2(-1.08, 0.06), Vector2(-0.18, 0.04)], [Vector2(-1.06, 0.02), Vector2(-0.83, 0.66)], [Vector2(-0.22, 0.02), Vector2(-0.21, 0.66)], [Vector2(-0.95, 0.12), Vector2(-0.3, 0.58)]]:
			V._stroke(b["trim"], fr, e, 0.055, 0.024, Color(0.62, 0.63, 0.65))
		var nose_fr := [Vector3(0.62, 0.69, L * 0.5 + 0.05), Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)]
		V._stroke(b["trim"], nose_fr, [Vector2(-0.17, 0.08), Vector2(0.17, -0.08)], 0.06, 0.0, Color(0.62, 0.63, 0.65))
		V._stroke(b["trim"], nose_fr, [Vector2(-0.17, -0.08), Vector2(0.17, 0.08)], 0.06, 0.002, Color(0.66, 0.67, 0.69))
		# a string tying the boot shut
		V._tb(b["matte"], [Vector3(0.1, 0.9, -L * 0.5 - 0.012), Vector3(0.06, 0.7, -L * 0.5 - 0.02), Vector3(0.1, 0.5, -L * 0.5 - 0.09)], 0.008, Color(0.75, 0.66, 0.45), 5, false)
	if kind in ["front", "side", "burnt"]:
		# on the road under it: a stain, and bits
		var at := {"front": Vector3(-0.2, 0.0, L * 0.5 - 0.75), "side": Vector3(0.5, 0.0, 0.2), "burnt": Vector3(0, 0, 0.2)}[kind] as Vector3
		var pts := PackedVector2Array()
		for k in 22:
			var a := TAU * k / 22.0
			var r := (0.62 if kind != "burnt" else 1.5) * (0.8 + 0.35 * _noise(Vector3(cos(a) * 1.6 + 4.0, sin(a) * 1.6, hash(kind) % 31)))
			pts.append(Vector2(cos(a) * r * (0.75 if kind == "burnt" else 1.0), sin(a) * r * (1.35 if kind == "burnt" else 1.0)))
		V._poly(b["trim"], [at + Vector3(0, 0.006, 0), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)], pts, 0.0, Color(0.03, 0.028, 0.026))
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(kind)
		for k in 26:
			var q := at + Vector3(rng.randf_range(-1.1, 1.1), 0.0, rng.randf_range(-0.9, 1.1))
			var s := rng.randf_range(0.015, 0.055)
			V._bx(b["trim"], q + Vector3(0, 0.012, 0), Vector3(s, 0.006, s * rng.randf_range(0.5, 1.6)), Color(0.66, 0.76, 0.8) if k % 2 == 0 else Color(0.12, 0.12, 0.13), Basis(Vector3.UP, rng.randf() * TAU))
	var more: Array = V._finish(b)
	for i in out.size():
		if (more[i] as ArrayMesh).get_surface_count() > 0:
			out[i] = _join(out[i], more[i])
	return out


static func _join(a: ArrayMesh, c: ArrayMesh) -> ArrayMesh:
	var st := SurfaceTool.new()
	for m: ArrayMesh in [a, c]:
		for s in m.get_surface_count():
			st.append_from(m, s, Transform3D.IDENTITY)
	return st.commit()


# A star of cracks in a pane: long jagged legs out from where it was hit, rings of short ones between them.
static func _star(st: SurfaceTool, V, fr: Array, c: Vector2, r: float, legs: int, bend: Callable, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var pale := Color(0.84, 0.88, 0.9)
	var place := func(p: Vector2) -> Vector3: return bend.call((fr[0] as Vector3) + (fr[1] as Vector3) * p.x + (fr[2] as Vector3) * p.y) + (fr[3] as Vector3) * 0.024
	var line := func(a: Vector2, d: Vector2, w: float) -> void:
		var n := Vector2(-(d - a).y, (d - a).x).normalized() * w
		V._fq(st, place.call(a - n), place.call(d - n * 0.5), place.call(d + n * 0.5), place.call(a + n), fr[3], pale)
	var inside := func(p: Vector2) -> Vector2: return Vector2(clampf(p.x, -0.7, 0.7), clampf(p.y, 0.1, 0.7))
	var ends := []
	for k in legs:
		var a := TAU * (k + rng.randf_range(-0.25, 0.25)) / legs
		var p := c
		var len := r * rng.randf_range(0.6, 1.15)
		var steps := 4
		var trail := [p]
		for j in steps:
			var q: Vector2 = inside.call(c + Vector2.from_angle(a + rng.randf_range(-0.14, 0.14)) * len * (j + 1) / steps)
			line.call(p, q, 0.0032 * (1.0 - 0.6 * j / steps))
			p = q
			trail.append(q)
		ends.append(trail)
	for k in legs:
		for j: int in [1, 2]:
			if rng.randf() < 0.75:
				line.call(ends[k][j], ends[(k + 1) % legs][j], 0.0018)
