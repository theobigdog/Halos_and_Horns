# A body's surface as fit.gd needs it, worked out once: asking the figure itself costs 0.1 to 0.2 ms a point (tall_figure.gd's
# torso with its folds and its bust), and settling one hoodie under long hair asked 70,000 times (Dec 22: 16 s). A basic
# piece makes its body's table when it is built and carries it (`to_node` / `from_node`: fit.gd's exported variables), so
# the piece cache keeps it, and a piece that comes from there never asks the figure at all.
#   pts     the torso's skin (Cut.torso(y, a, 0)): NY rows of NA points from Y0 up, DY apart (a top's)
#   nrm     its normals, by the differences between neighbours
#   rims    Cut.slice(y)[0], the outline at a height, by roundi(y * 2000) (a bottom's; a top reads its own off pts)
#   hips    the hips a pair of trouser legs is given under a top, unpainted (a top's)
extends RefCounted

const Cut = preload("res://scripts/tall/basics/cut.gd")
const K = preload("res://scripts/tall/tall_kit.gd")
const Y0 := 1.14
const DY := 0.01
const NY := 74
const NA := 72

static var _all := {}         # body kind -> its table

var who := "man"
var pts := PackedVector3Array()
var nrm := PackedVector3Array()
var rims := {}
var hips: ArrayMesh = null


static func of(kind: String) -> RefCounted:
	if not _all.has(kind):
		var t = load("res://scripts/tall/basics/body_table.gd").new()
		t.who = kind
		_all[kind] = t
	return _all[kind]


# What a piece's node carries: a top the torso and the hips, a bottom the outlines it cuts another top's hips by.
func to_node(f: Node, top: bool, ys: Array) -> void:
	if top:
		need_torso()
		need_hips()
		f.torso = pts
		f.hips0 = hips
	else:
		for y: float in ys:
			rim(y)
		f.rims = rims.duplicate()


func from_node(f: Node) -> void:
	if pts.is_empty() and f.torso.size() == NY * NA:
		pts = f.torso
		_normals()
	if hips == null and f.hips0 != null:
		hips = f.hips0
	for k: int in f.rims:
		if not rims.has(k):
			rims[k] = f.rims[k]


func need_torso() -> void:
	if not pts.is_empty():
		return
	var c = Cut.of(who)
	pts.resize(NY * NA)
	for i in NY:
		for j in NA:
			pts[i * NA + j] = c.torso(Y0 + i * DY, TAU * j / NA)
	_normals()


func _normals() -> void:
	nrm.resize(NY * NA)
	for i in NY:
		var up := mini(i + 1, NY - 1) * NA
		var dn := maxi(i - 1, 0) * NA
		for j in NA:
			var n := (pts[i * NA + (j + 1) % NA] - pts[i * NA + (j + NA - 1) % NA]).cross(pts[up + j] - pts[dn + j]).normalized()
			var p := pts[i * NA + j]
			nrm[i * NA + j] = -n if n.x * p.x + n.z * (p.z - Cut.AXIS_Z) < 0.0 else n


# The outline at y as radii round the axis (Cut.slice's first).
func rim(y: float) -> PackedFloat32Array:
	var k := roundi(y * 2000.0)
	if rims.has(k):
		return rims[k]
	var row := roundi((y - Y0) / DY)
	if y >= 1.2 and row < NY and not pts.is_empty() and absf(Y0 + row * DY - y) < 0.0002:
		var ring := PackedVector2Array()
		for j in NA:
			var p := pts[row * NA + j]
			ring.append(Vector2(p.x, p.z - Cut.AXIS_Z))
		rims[k] = Cut._rays([ring])
	else:
		rims[k] = Cut.of(who).slice(y)[0]
	return rims[k]


# The skin's normal at height y, angle a.
func normal(y: float, a: float) -> Vector3:
	var fy := clampf((y - Y0) / DY, 0.0, NY - 1.001)
	var i := int(fy) * NA
	var fa := fposmod(a, TAU) / TAU * NA
	var j := int(fa) % NA
	var j2 := (j + 1) % NA
	var ta := fa - floorf(fa)
	return nrm[i + j].lerp(nrm[i + j2], ta).lerp(nrm[i + NA + j].lerp(nrm[i + NA + j2], ta), fy - int(fy)).normalized()


# Where p stands on the body: [the point on the skin below it, the skin's normal there, how far off it p is].
func foot(p: Vector3) -> Array:
	var y := p.y
	var a := atan2(p.z - Cut.AXIS_Z, p.x)
	var n := Vector3.ZERO
	var e := 0.0
	for s in 4:
		var fy := clampf((y - Y0) / DY, 0.0, NY - 1.001)
		var i := int(fy) * NA
		var fa := fposmod(a, TAU) / TAU * NA
		var j := int(fa) % NA
		var j2 := (j + 1) % NA
		var ta := fa - floorf(fa)
		var ty := fy - int(fy)
		n = nrm[i + j].lerp(nrm[i + j2], ta).lerp(nrm[i + NA + j].lerp(nrm[i + NA + j2], ta), ty).normalized()
		var t := pts[i + j].lerp(pts[i + j2], ta).lerp(pts[i + NA + j].lerp(pts[i + NA + j2], ta), ty)
		e = (p - t).dot(n)
		var q := p - n * e
		y = clampf(y + (q.y - t.y) * 0.8, 1.6, 1.86)
		a = atan2(q.z - Cut.AXIS_Z, q.x)
	return [p - n * e, n, e]


# The body's hips, 3.5 mm off it. (Lowest down they stand off further, and lap over the thighs in one clean fold, as
# cloth.gd's own do.)
func need_hips() -> void:
	if hips != null:
		return
	var c = Cut.of(who)
	var b := K.Bag.new()
	b.use(c.rule())
	b.group()
	c.hips(b, 0.0035, 1.36, 40)
	for i in b.v.size():
		var p: Vector3 = b.v[i]
		var r := Vector2(p.x, p.z - Cut.AXIS_Z)
		r += r.normalized() * minf(r.length() * 0.2, 0.0055) * smoothstep(1.13, 1.03, p.y)
		b.v[i] = Vector3(r.x, p.y, r.y + Cut.AXIS_Z)
	hips = b.commit()
