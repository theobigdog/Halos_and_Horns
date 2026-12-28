# How an umbrella folds up: the hand umbrellas and the big ones that hang in a hall (lost_props_shapes.gd), and the beach parasol
# (beach_pieces.gd). `u` is how open it is: 1 as it is built, 0 furled. Each draws itself again at KEYS stages on the way, with the same
# corners in the same order, and moving goes from one stage to the next (blend shapes; as yard_umbrella.gd does). At rest, open or furled, it
# is a plain mesh: what is drawn all day is what was drawn before it could fold.
extends RefCounted

const S = preload("res://scripts/winter_shapes.gd")   # (Bag)

const KEYS := 6
const HANG := Vector2(2.4, 0.5)      # degrees off straight down a furled rib leans: at the crown, at its tip
const TIED := 0.571                  # how far down the furled cloth its strap goes round


# One rib: `open` says where it is v (0 the crown .. 1 its tip) of the way out when it is open: (out from the pole, up). It is hinged at `hinge`.
class Rib:
	const N := 24
	var open: Callable
	var hinge := 0.04
	var u := 1.0
	var tied := TIED
	var _at := PackedVector2Array()

	func _init(open_: Callable, hinge_: float, u_: float, tied_ := TIED) -> void:
		tied = tied_
		open = open_
		hinge = hinge_
		u = u_
		if u >= 1.0:
			return
		_at.append(open.call(hinge))
		for i in N:
			var a: Vector2 = open.call(lerpf(hinge, 1.0, float(i) / N))
			var b: Vector2 = open.call(lerpf(hinge, 1.0, float(i + 1) / N))
			var lean := lerpf(deg_to_rad(lerpf(HANG.x, HANG.y, (i + 0.5) / N)), atan2(b.x - a.x, a.y - b.y), u)
			_at.append(_at[i] + Vector2(sin(lean), -cos(lean)) * a.distance_to(b))

	func at(v: float) -> Vector2:
		if u >= 1.0 or v <= hinge:
			return open.call(v)
		var x := minf((v - hinge) / (1.0 - hinge), 1.0) * N
		var i := mini(int(x), N - 1)
		return _at[i].lerp(_at[i + 1], x - i)

	# What lies `off` over the rib (up, when it is open) lies outside it when it is furled.
	func over(v: float, off: float) -> Vector2:
		return at(v) + Vector2(off * (1.0 - u), off * u)


# A corner of the cloth: f (-1..1) of the way from the rib at angle a0 to the next of n, v down it; `open` is where it is when open. Furled, the
# cloth there is between two ribs stands out in one fold, laid over the next. strap: how thick it is where it is tied. inner: how far inside.
static func cloth(r: Rib, n: int, a0: float, f: float, v: float, open: Vector3, strap: float, inner := 0.0) -> Vector3:
	if r.u >= 1.0:
		return open
	var q: Vector2 = r.open.call(v)
	var p := r.at(v)
	var ways := Vector2.from_angle(a0).lerp(Vector2.from_angle(a0 + TAU / n), f * 0.5 + 0.5)
	var off := open - Vector3(ways.x * q.x, q.y, ways.y * q.x)   # (its sag, its scalloped edge: open only)
	var half := sin(PI / n)
	var slack := sqrt(maxf(pow(q.x * half, 2.0) - pow(p.x * half, 2.0), 0.0)) * lerpf(0.16, 0.42, r.u)
	var tied := (1.0 - r.u) * exp(-pow((v - r.tied) / 0.06, 2.0))
	slack = lerpf(slack, maxf(strap - p.x, 0.002), tied)
	var hump := pow(maxf(1.0 - f * f, 0.0), 0.8)
	var d := ways.normalized().rotated(1.5 * (1.0 - r.u) * hump * slack / maxf(p.x + slack, 0.001))
	var out := d * (lerpf(p.x, ways.length() * p.x, r.u) + slack * hump - inner * (1.0 - r.u))
	return Vector3(out.x, p.y, out.y) + off * r.u


# ---------------------------------------------------------------- stages

# A bag that is filled the same way over and over: which way round each face went the first time holds for the others.
class Again extends S.Bag:
	var _says := PackedByteArray()
	var _i := -1                # (-1: this is the first time)

	func again() -> void:
		_i = 0
		for a in [v, n, c, u, w]:
			a.clear()

	func _so(now: bool) -> bool:
		if _i < 0:
			_says.append(1 if now else 0)
			return now
		_i += 1
		return _says[_i - 1] == 1

	func tri(a: Array, b: Array, d: Array) -> void:
		var turned := _so(((b[0] as Vector3) - a[0]).cross((d[0] as Vector3) - a[0]).dot((a[1] as Vector3) + b[1] + d[1]) > 0.0)
		for q: Array in ([a, d, b] if turned else [a, b, d]):
			v.append(q[0]); n.append(q[1]); c.append(q[2]); u.append(q[3]); w.append(q[4])

	func quad(a: Array, b: Array, d: Array, e: Array) -> void:
		var one := _so(not (a[0] as Vector3).is_equal_approx(b[0]) and not (b[0] as Vector3).is_equal_approx(d[0]))
		var two := _so(not (d[0] as Vector3).is_equal_approx(e[0]) and not (a[0] as Vector3).is_equal_approx(e[0]))
		if one:
			tri(a, b, d)
		if two:
			tri(a, d, e)


# The stages of one shape, which its other colors have too: name -> [[its corners, their normals] at each stage]. (Drawing them is most of the work.)
static var _drawn := {}
static var _guard := Mutex.new()


static func stages_of(name: String, draw: Callable) -> Array:   # draw(i) -> what there is at stage i
	_guard.lock()
	if not _drawn.has(name):
		_drawn[name] = range(1, KEYS + 1).map(draw)
	var out: Array = _drawn[name]
	_guard.unlock()
	return out


# [ArrayMesh furled, ArrayMesh that goes from open to furled] of what draw(bag, u) draws; strap(bag): what ties it up. name: its shape's.
static func of_bag(name: String, draw: Callable, strap: Callable) -> Array:
	var b := Again.new()
	draw.call(b, 1.0)
	var all := stages_of(name, func(i: int) -> Array:
		b.again()
		draw.call(b, 1.0 - float(i) / KEYS)
		return [b.v.duplicate(), b.n.duplicate()])
	b = Again.new()
	draw.call(b, 1.0)
	var one := _corners(name, b)
	var first: PackedInt32Array = one[0]
	var ix: PackedInt32Array = one[1]
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _those(b.v, first, PackedVector3Array())
	arr[Mesh.ARRAY_NORMAL] = _those(b.n, first, PackedVector3Array())
	arr[Mesh.ARRAY_COLOR] = _those(b.c, first, PackedColorArray())
	arr[Mesh.ARRAY_TEX_UV] = _those(b.u, first, PackedVector2Array())
	arr[Mesh.ARRAY_TEX_UV2] = _those(b.w, first, PackedVector2Array())
	arr[Mesh.ARRAY_INDEX] = ix
	var steps := all.map(func(e: Array) -> Array: return [_those(e[0], first, PackedVector3Array()), _those(e[1], first, PackedVector3Array())])
	var tie := S.Bag.new()
	strap.call(tie)
	var t := []
	t.resize(Mesh.ARRAY_MAX)
	t[Mesh.ARRAY_VERTEX] = tie.v
	t[Mesh.ARRAY_NORMAL] = tie.n
	t[Mesh.ARRAY_COLOR] = tie.c
	t[Mesh.ARRAY_TEX_UV] = tie.u
	t[Mesh.ARRAY_TEX_UV2] = tie.w
	t[Mesh.ARRAY_INDEX] = PackedInt32Array(range(tie.v.size()))
	return meshes([arr], [steps], {0: t})


# One corner for each that is different, as the open one has them: [which they are, where each corner of each face finds its own]. (Another color of
# the same shape shares the same ones, unless it says otherwise.)
static func _corners(name: String, b: Again) -> Array:
	_guard.lock()
	var had: Array = _drawn.get(name + " corners", [])
	_guard.unlock()
	if not had.is_empty() and had[1].size() == b.v.size():
		var fits := true
		for i in b.v.size():
			var k: int = had[0][had[1][i]]
			if k != i and (b.c[k] != b.c[i] or b.u[k] != b.u[i] or b.w[k] != b.w[i]):
				fits = false
				break
		if fits:
			return had
	var ix := PackedInt32Array()
	var first := PackedInt32Array()
	var seen := {}
	for i in b.v.size():
		var key := [b.v[i], b.n[i], b.c[i], b.u[i], b.w[i]]
		if not seen.has(key):
			seen[key] = first.size()
			first.append(i)
		ix.append(seen[key])
	_guard.lock()
	_drawn[name + " corners"] = [first, ix]
	_guard.unlock()
	return [first, ix]


static func _those(from, which: PackedInt32Array, to):
	to.resize(which.size())
	for i in which.size():
		to[i] = from[which[i]]
	return to


# open: the arrays of each surface as it is open. steps: for each, [its corners, their normals] at each stage. more: what only the furled one
# has (its strap): as open, a surface it goes into (arrays with their own indices).
static func meshes(open: Array, steps: Array, more := {}) -> Array:
	var shut := ArrayMesh.new()
	var move := ArrayMesh.new()
	move.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	for i in range(1, KEYS + 1):
		move.add_blend_shape("fold%d" % i)
	var box := AABB(steps[0][0][0][0], Vector3.ZERO)
	for s in open.size():
		var a: Array = (open[s] as Array).duplicate()
		var shapes: Array[Array] = []
		for e: Array in steps[s]:
			var one := []
			one.resize(Mesh.ARRAY_MAX)
			one[Mesh.ARRAY_VERTEX] = e[0]
			one[Mesh.ARRAY_NORMAL] = e[1]
			shapes.append(one)
		move.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, shapes)
		for i in shapes.size() + 1:
			for p: Vector3 in (a[Mesh.ARRAY_VERTEX] if i == 0 else shapes[i - 1][Mesh.ARRAY_VERTEX]):
				box = box.expand(p)
		a[Mesh.ARRAY_VERTEX] = steps[s][-1][0]
		a[Mesh.ARRAY_NORMAL] = steps[s][-1][1]
		if more.has(s):
			a = _both(a, more[s])
		shut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	move.custom_aabb = box.grow(0.02)
	return [shut, move]


static func _both(a: Array, b: Array) -> Array:
	var from: int = a[Mesh.ARRAY_VERTEX].size()
	for i in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		a[i] = a[i] + b[i]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX].duplicate()
	for i: int in b[Mesh.ARRAY_INDEX]:
		ix.append(from + i)
	a[Mesh.ARRAY_INDEX] = ix
	return a


# How much of each stage there is at u.
static func weights(u: float) -> PackedFloat32Array:
	var w := PackedFloat32Array()
	w.resize(KEYS)
	var x := (1.0 - u) * KEYS
	for i in KEYS:
		w[i] = maxf(1.0 - absf(x - (i + 1)), 0.0)
	return w


# The mesh instance shows the umbrella u open. stages: [open, furled, between].
static func show(mi: MeshInstance3D, stages: Array, u: float) -> void:
	var m: ArrayMesh = stages[0] if u >= 1.0 else (stages[1] if u <= 0.0 else stages[2])
	if mi.mesh != m:
		mi.mesh = m
	if m == stages[2]:
		var w := weights(u)
		for i in KEYS:
			mi.set_blend_shape_value(i, w[i])


# How far it has come, x (0..1) of the way through its time: it goes up slowly and snaps out, and comes down evenly.
static func ease_of(opening: bool, x: float) -> float:
	if opening:
		return lerpf(0.42 * smoothstep(0.0, 0.62, x), 1.0, smoothstep(0.42, 0.92, x))
	return smoothstep(0.0, 1.0, x)
