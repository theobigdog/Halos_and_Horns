# The Water Elemental's head (elemental_water.gd is the body, the wings and the shaders that paint them all), and his
# build (bulk) that the body shares. An ORIGINAL design (tools/previews/concepts/beasts/elem_water_* were mood only):
# a deep-sea demon of living water, menacing with a glint of fun.
#   - a sleek, long creature head: the skull swept back into a low crest, a snout that narrows and slopes down, angry
#     brows slanting over big almond eyes that glow cyan-white (a slit pupil, a blink now and then: the shader's);
#   - a wide grin rising toward the jowls, a row of glassy needle teeth hanging from the upper lip; the lower jaw a
#     piece of its own on the head bone, hinged under the gill fans (scripts/mouth_rig.gd drops it now and then
#     standing about), with its own needles and a soft U of a chin;
#   - gill fans either side of the head where ears would be: spiny rays with a see-through membrane between
#     (elemental_water.gd's VEIL material), three gill slits painted on each side of the neck;
#   - water tendrils streaming back from the back of the skull, each ending in a drop; they sway in the vertex shader
#     (P_TENDRIL, UV2.x along: no helper bones), the root riding the head, the rest easing onto the chest;
#   - the crown (CROWN "horns_coral"): two big horns of living coral curling out and up like crescents, each with
#     branching twigs and glowing polyps, and a small orange starfish clinging to the left one.
# Model space at rest (tall_kit.gd). Part ids are shared with elemental_water.gd.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")

# Colours as seen (the shaders turn them linear).
const PALETTE := {
	"deep": "#072a33", "water": "#11586a", "shallow": "#2aaab0", "foam": "#bff6f0", "glow": "#3cf0ff",
	"glow_hot": "#eaffff", "claw": "#0a1b22", "tooth": "#e2f6f3", "coral": "#2a8f92", "coral_tip": "#c4f7e8",
	"fish": "#ff9420", "fish_hi": "#ffd889", "star": "#ff7438", "maw": "#021016",
}

# Part ids (CUSTOM0.w), the main shader
const P_BODY := 0.0
const P_SPINE := 1.0       # fin rays and spines (UV.y along: root 0 .. tip 1)
const P_CLAW := 2.0        # UV.y along
const P_EYE := 3.0
const P_TOOTH := 4.0
const P_HORN := 5.0        # UV2.x along the horn (0 root .. 1 tip)
const P_TENDRIL := 6.0     # UV2.x along (0 root .. 1 tip), UV2.y its own phase
const P_CORE := 7.0
const P_FISH := 8.0        # UV.x along it (0 nose .. 1 tail tip)
const P_BUBBLE := 9.0      # UV, UV2.x: the offset from the bubble's middle; UV2.y its phase
const P_HEAD := 10.0       # the head's skin (the face painted on it)
const P_STAR := 11.0
const P_RIM := 12.0        # the coral lip round the chest's window
# Part ids, the veil shader (see-through: fins, webs, the window)
const V_FIN := 0.0         # UV.x along the fin from its root, UV.y across its rays
const V_WEB := 1.0
const V_LENS := 2.0

# The head (from HEAD_C; not scaled)
const HEAD_C := Vector3(0.0, 2.072, 0.045)
const HEAD_R := Vector3(0.087, 0.088, 0.112)
const EYE_X := 0.045
const EYE_Y := 0.014
const EYE_SLANT := 0.32         # the eyes and brows rise toward the outside
const MOUTH_Y := -0.04          # the grin's middle line at the centre
const MOUTH_K := 2.4            # rising toward the corners
const MOUTH_W := 0.078          # its half width
const GAP := 0.004              # the jaw's top this far under the grin
const JAW_C := Vector3(0.0, -0.062, 0.014)
const JAW_R := Vector3(0.066, 0.022, 0.078)
const JAW_HINGE := HEAD_C + Vector3(0.0, -0.036, -0.05)
const JAW_OPEN := 0.36

static var _cache := {}


static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


static func g2(x: float, y: float, sx: float, sy: float) -> float:
	return exp(-(x / sx) * (x / sx) - (y / sy) * (y / sy))


static func grin(x: float) -> float:
	return MOUTH_Y + MOUTH_K * x * x


static func _ih(x: int, y: int, z: int) -> float:
	var h: int = x * 374761393 + y * 668265263 + z * 1274126177
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return float(h & 0xFFFFFF) / 16777215.0


static func _vn(p: Vector3) -> float:
	var ix := floori(p.x)
	var iy := floori(p.y)
	var iz := floori(p.z)
	var f := p - Vector3(ix, iy, iz)
	f = f * f * (Vector3(3, 3, 3) - 2.0 * f)
	var x0 := lerpf(lerpf(_ih(ix, iy, iz), _ih(ix + 1, iy, iz), f.x), lerpf(_ih(ix, iy + 1, iz), _ih(ix + 1, iy + 1, iz), f.x), f.y)
	var x1 := lerpf(lerpf(_ih(ix, iy, iz + 1), _ih(ix + 1, iy, iz + 1), f.x), lerpf(_ih(ix, iy + 1, iz + 1), _ih(ix + 1, iy + 1, iz + 1), f.x), f.y)
	return lerpf(x0, x1, f.z)


# Rest normals in CUSTOM1 (the shaders read the body's own shape from them).
static func finish(m: ArrayMesh) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var c1 := PackedFloat32Array()
	c1.resize(nrm.size() * 4)
	for i in nrm.size():
		c1[i * 4] = nrm[i].x
		c1[i * 4 + 1] = nrm[i].y
		c1[i * 4 + 2] = nrm[i].z
		c1[i * 4 + 3] = 1.0
	arr[Mesh.ARRAY_CUSTOM1] = c1
	var fmt := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt)
	return out


# ---------------- his build (the body and the neck both go through it) ----------------
# The men's figure made lean and long-backed: a V from broad lats to a narrow waist, a pulled-in belly, a forward
# hunch of the neck (a predator's), slimmer upper arms over strong forearms; the chest's window a shallow
# flat-floored socket (elemental_water.gd puts the glass, the core and the fish in it).
const HUNCH := 0.032
const CORE_Y := 1.615
const CORE_W := 0.062           # the window's half width
const CORE_H := 0.08            # its half height
const SOCKET := 0.016           # how far its floor is sunk into the chest
const ARM_F := [[0.15, 1.0], [0.3, 1.02], [0.45, 0.94], [0.6, 0.94], [0.7, 1.08], [0.82, 1.1], [0.93, 1.0], [1.2, 1.0]]

static var _zct := PackedFloat32Array()


static func _zc(y: float) -> float:
	if _zct.is_empty():
		_zct.resize(121)
		for i in 121:
			var yy := clampf(0.9 + 0.01 * i, M.CROTCH_Y + 0.005, M.TOP_Y - 0.005)
			_zct[i] = 0.5 * (M.torso_point(yy, PI * 0.5).z + M.torso_point(yy, -PI * 0.5).z)
	var f := clampf((y - 0.9) / 0.01, 0.0, 119.999)
	var i := int(f)
	var zc := lerpf(_zct[i], _zct[i + 1], f - i)
	return lerpf(zc, M.neck_zc(clampf(y, 1.84, 2.04)), smoothstep(1.86, 1.95, y))


static func hunch(y: float) -> float:
	return HUNCH * smoothstep(1.45, 1.97, y)


static func _torso_f(p: Vector3) -> Vector3:
	var y := p.y
	var zc := _zc(y)
	var dz := p.z - zc
	var sx := 1.0 - 0.085 * g(y - 1.36, 0.11) + 0.085 * g(y - 1.73, 0.1)
	var sz := (1.0 + 0.05 * g(y - 1.67, 0.1) - 0.08 * g(y - 1.33, 0.1)) if dz > 0.0 else (1.0 + 0.07 * g(y - 1.7, 0.12))
	var keep := smoothstep(1.86, 1.95, y)
	sx = lerpf(sx, 1.0, keep)
	sz = lerpf(sz, 1.0, keep)
	var q := Vector3(p.x * sx, y, zc + dz * sz + hunch(y))
	# the window's socket: a flat floor, its sides sloping up to the chest
	if dz > 0.0:
		var e := Vector2(p.x / (CORE_W + 0.01), (y - CORE_Y) / (CORE_H + 0.01)).length()
		var w := smoothstep(1.12, 0.82, e)
		if w > 0.0:
			var floor_z := _floor_z()
			q.z = lerpf(q.z, minf(q.z, floor_z), w)
	return q


static func _floor_z() -> float:
	if not _cache.has("floor_z"):
		var p := M.torso_point(CORE_Y, PI * 0.5)
		var zc := _zc(CORE_Y)
		var sz := 1.0 + 0.05 * g(CORE_Y - 1.67, 0.1) - 0.08 * g(CORE_Y - 1.33, 0.1)
		_cache["floor_z"] = zc + (p.z - zc) * sz + hunch(CORE_Y) - SOCKET
	return _cache["floor_z"]


static func _arm_f(p: Vector3, side: float) -> Vector3:
	var ax := absf(p.x)
	var c := M.arm_center(side, clampf(ax, M.ARM_X0, 1.12))
	var d := p - c
	d.x = 0.0
	var f := K.curve(ARM_F, ax)
	if d.y < 0.0:
		f = lerpf(1.0 + (f - 1.0) * 0.4, f, smoothstep(0.3, 0.48, ax))
	var q := c + d * f
	q.x = p.x
	q.z += HUNCH * 0.8 * smoothstep(0.55, 0.28, ax)
	return q


# A point of the figure (rest, model space) moved to where it is on him.
static func bulk(p: Vector3) -> Vector3:
	var ax := absf(p.x)
	var q := _torso_f(p)
	if p.y > 1.45:
		var wa := smoothstep(0.17, 0.32, ax) * lerpf(smoothstep(1.6, 1.72, p.y), 1.0, smoothstep(0.3, 0.42, ax))
		if wa > 0.0:
			q = q.lerp(_arm_f(p, 1.0 if p.x >= 0.0 else -1.0), wa)
	var wl := smoothstep(1.08, 0.94, p.y)
	if wl > 0.0:
		q = q.lerp(p, wl)
	return q


# ---------------- the head's surface ----------------

# The head the way `d` points (from HEAD_C).
static func _head_r(d: Vector3) -> Vector3:
	var n := 2.3
	var rx := HEAD_R.x * (1.1 if d.y < 0.0 else 1.0)
	var ry := HEAD_R.y * (1.0 if d.y > 0.0 else 0.92)
	var rz := HEAD_R.z * (1.0 + 0.24 * smoothstep(0.15, 0.95, d.z))
	var r := 1.0 / pow(pow(absf(d.x) / rx, n) + pow(absf(d.y) / ry, n) + pow(absf(d.z) / rz, n), 1.0 / n)
	# a low crest along the top of the skull, rising toward the back
	r += 0.012 * g(d.x, 0.16) * smoothstep(0.1, 0.7, d.y) * (0.6 + 0.4 * smoothstep(0.4, -0.6, d.z))
	var p := d * r
	var fz := smoothstep(0.0, 1.0, d.z)
	# the snout: narrower toward its end, its top sloping down to it
	p.x *= 1.0 - 0.3 * fz * fz
	if p.y > 0.0:
		p.y *= 1.0 - 0.36 * smoothstep(0.35, 1.0, d.z)
	# the skull swept back and up
	var back := smoothstep(0.0, 1.0, -d.z)
	p.z -= 0.026 * back * smoothstep(-0.1, 0.8, d.y)
	p.y += 0.016 * back * smoothstep(0.1, 0.9, d.y)
	# the face
	var f := smoothstep(0.1, 0.55, d.z)
	if f > 0.0:
		var x := p.x
		var y := p.y
		var ax := absf(x)
		var z := 0.0
		var yb := EYE_Y + 0.018 + EYE_SLANT * (ax - EYE_X)
		z += 0.015 * exp(-pow((y - yb) / 0.01, 2.0)) * smoothstep(0.095, 0.03, ax) * smoothstep(0.004, 0.02, ax)   # the brows
		z += 0.004 * g2(x, y - EYE_Y - 0.012, 0.012, 0.014)                                                       # between them
		var ey := y - EYE_Y - EYE_SLANT * (ax - EYE_X)
		z -= 0.016 * g2(ax - EYE_X, ey, 0.024, 0.0125)                                                            # the sockets
		z += 0.007 * g2(ax - 0.058, y + 0.014, 0.024, 0.011)                                                      # cheekbones
		z -= 0.004 * g2(ax - 0.016, y + 0.016, 0.006, 0.004) * smoothstep(0.6, 0.9, d.z)                          # nostrils
		var ym := grin(x)
		var inside := smoothstep(MOUTH_W + 0.016, MOUTH_W - 0.006, ax)
		z -= 0.05 * smoothstep(ym + 0.001, ym - 0.012, y) * inside                                                 # the maw
		z += 0.005 * exp(-pow((y - ym - 0.006) / 0.006, 2.0)) * inside                                             # the upper lip
		p.z += z * f
	# under the jaw's sides the head draws in (the jaw is the face's lower half)
	p.x *= 1.0 - 0.1 * smoothstep(-0.045, -0.085, p.y) * smoothstep(-0.03, 0.06, p.z)
	return p


# A closed surface round `c`, rows and columns closest together at the front (the face).
static func _shell(b, c: Vector3, lat: int, lon: int, surf: Callable) -> void:
	var rows := []
	for i in lat + 1:
		var w := -1.0 + 2.0 * i / lat
		var th := PI * 0.5 + PI * 0.5 * signf(w) * pow(absf(w), 1.25)
		var row := []
		for j in lon:
			var u := -1.0 + 2.0 * j / lon
			var ph := PI * signf(u) * pow(absf(u), 1.5)
			row.append(c + surf.call(Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph))))
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - c, true)


# The point of a shape fn(d) (offsets from its middle) whose x and y are (x, y), on its front (Newton on a direction).
static func _front_at(fn: Callable, x: float, y: float, r: Vector3) -> Vector3:
	var a := x / r.x
	var bb := y / r.y
	for it in 10:
		var p: Vector3 = fn.call(Vector3(a, bb, 1.0).normalized())
		var ex := x - p.x
		var ey := y - p.y
		if absf(ex) + absf(ey) < 1e-5:
			break
		var pa: Vector3 = fn.call(Vector3(a + 0.001, bb, 1.0).normalized())
		var pb: Vector3 = fn.call(Vector3(a, bb + 0.001, 1.0).normalized())
		var j00 := (pa.x - p.x) / 0.001
		var j10 := (pa.y - p.y) / 0.001
		var j01 := (pb.x - p.x) / 0.001
		var j11 := (pb.y - p.y) / 0.001
		var det := j00 * j11 - j01 * j10
		if absf(det) < 1e-8:
			break
		a += (j11 * ex - j01 * ey) / det
		bb += (-j10 * ex + j00 * ey) / det
	return fn.call(Vector3(a, bb, 1.0).normalized())


# A point on the face (x, y from HEAD_C), model space.
static func surface(x: float, y: float) -> Vector3:
	return HEAD_C + _front_at(_head_r, x, y, HEAD_R)


static func head_mesh() -> ArrayMesh:
	if _cache.has("head"):
		return _cache["head"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1, 1), P_HEAD)
	_shell(b, HEAD_C, 46, 72, _head_r)
	var pts := PackedVector3Array(b.v)
	_cache["head_pts"] = pts
	# the neck, thickening up into the jowls. Its foot flares out over the torso's sheath (a few mm outside it all the
	# way up to where the sheath dives in), so no lip of the sheath shows round it: the body's skin only meets it in
	# the hollow where the shoulders run up into it.
	b.group()
	b.use(M.rule())
	b.paint(Color(1, 1, 1, 1), P_BODY)
	var nr := []
	var nb: int = b.v.size()
	for i in 19:
		var y := lerpf(1.84, 2.05, float(i) / 18.0)
		var ring := []
		for j in 26:
			var a := TAU * j / 26.0
			var r := K.curve(M.NECK, y) + 0.016 * smoothstep(1.95, 2.04, y)
			r = maxf(r + 0.0125 * smoothstep(1.952, 1.914, y) * smoothstep(1.84, 1.87, y), M.neck_base_r(y) + 0.0045)
			ring.append(bulk(Vector3(cos(a) * r, y, sin(a) * r * 1.05 + M.neck_zc(y))))
		nr.append(ring)
	b.tube(nr, false)
	b.use(K.HEAD)
	# the eyes: big almonds in the sockets, slanting up toward the outside
	b.paint(Color(1, 1, 1, 1), P_EYE)
	for side: float in [-1.0, 1.0]:
		var c := surface(EYE_X * side, EYE_Y) + Vector3(0.0, 0.0, -0.0075)
		var ang := EYE_SLANT * side
		b.group()
		b.blob(c, 10, 16, func(d: Vector3) -> Vector3:
			var q := d * Vector3(0.0215, 0.0118, 0.011)
			q.y *= 1.0 - 0.25 * absf(d.x) * absf(d.x)
			return Vector3(q.x * cos(ang) - q.y * sin(ang), q.x * sin(ang) + q.y * cos(ang), q.z))
	_cache["head"] = finish(_soften_neck(b.commit(), nb, 19, 26))
	return _cache["head"]


# The neck's foot shaded as the body round it: its lowest rings' normals turned toward the torso's own normal there, so
# where the two surfaces meet the light runs on across the join (no line where a vertical tube meets a sloping chest).
static func _soften_neck(m: ArrayMesh, base: int, rings: int, segs: int) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var e := 0.003
	for i in rings:
		var y := lerpf(1.84, 2.05, float(i) / (rings - 1))
		var w := 0.9 * smoothstep(1.94, 1.88, y)
		if w <= 0.0:
			continue
		for j in segs:
			var a := TAU * j / segs
			var ty := minf(y, M.TOP_Y - e)
			var da := bulk(M.torso_point(ty, a + e)) - bulk(M.torso_point(ty, a - e))
			var dy := bulk(M.torso_point(ty + e, a)) - bulk(M.torso_point(ty - e, a))
			var tn := da.cross(dy).normalized()
			var k := base + i * segs + j
			if tn.dot(Vector3(cos(a), 0.0, sin(a))) < 0.0:
				tn = -tn
			nrm[k] = nrm[k].lerp(tn, w).normalized()
	arr[Mesh.ARRAY_NORMAL] = nrm
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return out


# A plain egg inside the head that throws its shadow (the head itself casts none: its snout, jaw and fans broke the
# shadow on his chest into a black blot), so he still has a head on the ground and a soft shade under his chin.
static func shadow_mesh() -> ArrayMesh:
	if _cache.has("shadow"):
		return _cache["shadow"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1, 1), P_HEAD)
	b.blob(HEAD_C + Vector3(0.0, 0.006, 0.0), 8, 12, func(d: Vector3) -> Vector3: return d * HEAD_R * 0.86)
	_cache["shadow"] = finish(b.commit())
	return _cache["shadow"]


# What hangs and sticks off the head (teeth, gill and crest rays, tendrils): its own mesh, so it casts no shadow (on his
# chest those shadows broke up into a black blot under the neck).
static func bits_mesh() -> ArrayMesh:
	if _cache.has("bits"):
		return _cache["bits"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	# needle teeth down from the upper lip (the two either side of the middle longest)
	b.paint(Color(1, 1, 1, 1), P_TOOTH)
	for k in 12:
		var u := lerpf(-1.0, 1.0, (k + 0.5) / 12.0)
		var x := u * (MOUTH_W - 0.01)
		var root := surface(x, grin(x) + 0.004) + Vector3(0.0, 0.0, -0.006)
		var ln := 0.012 + 0.008 * g(absf(x) - 0.03, 0.012) - 0.004 * absf(u)
		_needle(b, root, Vector3(0.0, -1.0, 0.25).normalized(), ln, 0.0032)
	b.paint(Color(1, 1, 1, 1), P_SPINE)
	for side: float in [-1.0, 1.0]:
		_rays(b, _gill_ray_pts(side))
	_rays(b, _crest_pts())
	_tendrils(b)
	_cache["bits"] = finish(b.commit())
	return _cache["bits"]


# A needle tooth from root along dir (round, curving back a little, to a point).
static func _needle(b, root: Vector3, dir: Vector3, ln: float, r: float) -> void:
	var path := K.spline([root - dir * 0.003, root + dir * ln * 0.5, root + dir * ln + Vector3(0.0, 0.0, -0.003)], 4)
	b.group()
	b.round_tube(path, Vector3.FORWARD if absf(dir.y) > 0.5 else Vector3.UP, 5, func(t: float) -> float:
		return r * (1.0 - 0.92 * pow(t, 0.9)), true)


# His head's points in head-bone space (horns and halos sit on them): the top of the skull.
static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	head_mesh()
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for p: Vector3 in (_cache["head_pts"] as PackedVector3Array):
		if p.y > HEAD_C.y + 0.015:
			out.append(to_bone * p)
	_cache["hull"] = out
	return out


# ---------------- gill fans ----------------

# The rays of a gill fan (side +1 his left): from a short line on the side of the head behind the eye, fanning back
# and out. [root, tip, mid] each.
static func _gill_ray_pts(side: float) -> Array:
	var key := "gill%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var out := []
	for k in 5:
		var t := float(k) / 4.0
		var d := Vector3(side, lerpf(-0.42, 0.28, t), lerpf(-0.2, -0.42, t)).normalized()
		var root := HEAD_C + _head_r(d) - d * 0.004
		var dir := Vector3(side * 0.72, lerpf(-0.55, 0.5, t), -0.62).normalized()
		var ln := lerpf(0.05, 0.072, sin(PI * t)) + 0.012 * t
		var tip := root + dir * ln + Vector3(0.0, 0.0, -0.01 * t)
		var mid := root.lerp(tip, 0.5) + Vector3(side * 0.006, 0.0, 0.0)
		out.append([root, tip, mid])
	_cache[key] = out
	return out


static func _rays(b, rays: Array) -> void:
	for r: Array in rays:
		var path := K.spline([r[0], r[2], r[1]], 7)
		b.group()
		b.round_tube(path, Vector3.UP, 5, func(t: float) -> float: return lerpf(0.0042, 0.0011, t), true)


# The gill fans' membranes and anything else see-through on the head (the veil material).
static func veil_mesh() -> ArrayMesh:
	if _cache.has("veil"):
		return _cache["veil"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1, 1), V_FIN)
	for side: float in [-1.0, 1.0]:
		_membrane(b, _gill_ray_pts(side), Vector3(side, 0.0, 0.0))
	_membrane(b, _crest_pts(), Vector3.RIGHT)
	_cache["veil"] = finish(b.commit())
	return _cache["veil"]


# The membrane between rays ([root, tip, mid] each): the edge sags back toward the roots between two rays. UV.x along
# from the roots, UV.y across the rays.
static func _membrane(b, rays: Array, outv: Vector3) -> void:
	var rows := []
	var uvs := []
	var nu := 7
	var paths := []
	for r: Array in rays:
		paths.append(K.spline([r[0], r[2], r[1]], nu))
	for i in nu + 1:
		var t := float(i) / nu
		var row := []
		var urow := []
		for k in rays.size():
			var p: Vector3 = paths[k][i]
			row.append(p)
			urow.append(Vector2(t, float(k) / (rays.size() - 1)))
			if k < rays.size() - 1:
				var p2: Vector3 = paths[k + 1][i]
				var sag := 1.0 - 0.28 * smoothstep(0.5, 1.0, t)
				var root_mid: Vector3 = ((paths[k][0] as Vector3) + (paths[k + 1][0] as Vector3)) * 0.5
				var m := (p + p2) * 0.5
				row.append(root_mid.lerp(m, sag) if t > 0.0 else m)
				urow.append(Vector2(t * sag, (k + 0.5) / (rays.size() - 1)))
		rows.append(row)
		uvs.append(urow)
	b.group()
	b.grid(rows, func(_p: Vector3) -> Vector3: return outv, false, uvs)


# The crest: a low fin along the top of the skull, from the brow back, tallest behind the crown. [root, tip, mid] each.
static func _crest_pts() -> Array:
	if _cache.has("crest"):
		return _cache["crest"]
	var out := []
	for k in 7:
		var t := float(k) / 6.0
		var th := lerpf(0.5, -1.05, t)
		var d := Vector3(0.0, cos(th), sin(th))
		var root := HEAD_C + _head_r(d) - d * 0.005
		var dir := (d + Vector3(0.0, 0.25, -0.75)).normalized()
		var ln := lerpf(0.022, 0.058, sin(PI * clampf(0.12 + 0.75 * t, 0.0, 1.0))) * (1.0 - 0.35 * smoothstep(0.8, 1.0, t))
		var tip := root + dir * ln
		out.append([root, tip, root.lerp(tip, 0.5) + Vector3(0.0, 0.004, 0.0)])
	_cache["crest"] = out
	return out


# ---------------- tendrils ----------------

const TENDRILS := 5


static func _tendril_path(k: int) -> Array:
	var kk := (k - 2) / 2.0
	var d := Vector3(0.62 * kk, 0.32 - 0.12 * absf(kk), -1.0).normalized()
	var root := HEAD_C + _head_r(d) - d * 0.006
	var ln := 1.0 - 0.14 * absf(kk)
	var sx := kk * 1.0
	var pts := [root, root + Vector3(0.03 * sx, -0.02, -0.05) * ln, root + Vector3(0.06 * sx, -0.07, -0.09) * ln,
			root + Vector3(0.085 * sx, -0.12, -0.11) * ln, root + Vector3(0.1 * sx, -0.155, -0.105) * ln,
			root + Vector3(0.112 * sx, -0.17, -0.08) * ln]
	return K.spline(pts, 30)


static func _tendril_r(t: float) -> float:
	# thinning to a neck, then a drop on the end
	var r := lerpf(0.0135, 0.004, pow(t, 0.75)) * (1.0 + 0.1 * sin(t * 19.0) * smoothstep(0.1, 0.4, t))
	var drop := 0.0085 * sqrt(maxf(0.0, 1.0 - pow((t - 0.93) / 0.07, 2.0))) if t > 0.86 else 0.0
	return maxf(r * (1.0 - smoothstep(0.84, 0.9, t) * 0.5), drop) * (1.0 - pow(smoothstep(0.985, 1.0, t), 2.0) * 0.9)


static func _tendril_weights(t: float) -> Dictionary:
	var s := 0.65 * smoothstep(0.12, 0.75, t)
	return {"head": 1.0 - s, "chest": s}


static func _tendrils(b) -> void:
	b.paint(Color(1, 1, 1, 1), P_TENDRIL)
	for k in TENDRILS:
		var path := _tendril_path(k)
		var cnt := path.size()
		var ph := float(k) * 1.37
		var rings := []
		var fr: Array = K.frames(path, Vector3.UP)
		for i in cnt:
			var t := float(i) / (cnt - 1)
			var r := _tendril_r(t)
			var ring := []
			for j in 9:
				var a := TAU * j / 9.0
				ring.append((path[i] as Vector3) + ((fr[i][0] as Vector3) * cos(a) + (fr[i][1] as Vector3) * sin(a)) * r)
			rings.append(ring)
		# (weights by how far along the tendril the nearest point of its path is)
		b.group()
		var u2 := []
		for i in cnt:
			u2.append(Vector2(float(i) / (cnt - 1), ph))
		b.use(func(p: Vector3) -> Dictionary:
			var best := INF
			var tt := 0.0
			for i2 in cnt:
				var dd := p.distance_squared_to(path[i2])
				if dd < best:
					best = dd
					tt = float(i2) / (cnt - 1)
			return _tendril_weights(tt))
		b.tube(rings, true, u2)
	b.use(K.HEAD)


# ---------------- the jaw ----------------

static func _jaw_r(d: Vector3) -> Vector3:
	var n := 2.3
	var rz := JAW_R.z * (1.0 if d.z > 0.0 else 0.8)
	var r := 1.0 / pow(pow(absf(d.x) / JAW_R.x, n) + pow(absf(d.y) / JAW_R.y, n) + pow(absf(d.z) / rz, n), 1.0 / n)
	var p := d * r
	var fz := smoothstep(0.0, 1.0, d.z)
	p.x *= 1.0 - 0.3 * fz * fz
	# the chin: a soft U, a little full and forward
	p.y -= 0.006 * smoothstep(0.4, 1.0, d.z) * smoothstep(0.0, -0.6, d.y)
	var top := grin(p.x) - GAP - JAW_C.y
	if p.y > top:
		p.y = top + (p.y - top) * 0.1
	return p


static func jaw_mesh() -> ArrayMesh:
	if _cache.has("jaw"):
		return _cache["jaw"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var c := HEAD_C + JAW_C
	b.paint(Color(1, 1, 1, 0.5), P_HEAD)
	_shell(b, c, 22, 40, _jaw_r)
	# the lower needles, up from the jaw's front edge
	b.paint(Color(1, 1, 1, 1), P_TOOTH)
	for k in 10:
		var u := lerpf(-1.0, 1.0, (k + 0.5) / 10.0)
		var x := u * (MOUTH_W - 0.016)
		var top := grin(x) - GAP - JAW_C.y
		var p := _front_at(_jaw_r, x, top - 0.003, JAW_R)
		var root := c + p + Vector3(0.0, 0.0, -0.005)
		var ln := 0.0105 + 0.006 * g(absf(x) - 0.024, 0.012) - 0.003 * absf(u)
		_needle(b, root, Vector3(0.0, 1.0, 0.2).normalized(), ln, 0.003)
	_cache["jaw"] = finish(b.commit_rigid())
	return _cache["jaw"]


# ---------------- the crown: coral horns ----------------

# Two horns of living coral from the top of his head, sweeping out, back and up into crescents, each with branching
# twigs, knobbly with polyps (the shader lights them); a small orange starfish clings to the left one. Fitted to
# whatever head the hull describes (scaled to its width, set on its top), as the Magma Golem's are.
static func crown(hull_pts: PackedVector3Array, mat: Material) -> Node3D:
	var n := Node3D.new()
	n.name = "CoralHorns"
	var mi := MeshInstance3D.new()
	mi.name = "Horns"
	mi.mesh = _horn_mesh()
	mi.material_override = mat
	var own := hull()
	var top0 := -INF
	var hs0 := 0.0
	for p in own:
		top0 = maxf(top0, p.y)
		hs0 = maxf(hs0, absf(p.x))
	var top := -INF
	var hs := 0.0
	for p in hull_pts:
		top = maxf(top, p.y)
		hs = maxf(hs, absf(p.x))
	var k := hs / hs0 if hs0 > 0.0 and hs > 0.0 else 1.0
	mi.scale = Vector3.ONE * k
	mi.position = Vector3(0, top - top0 * k, 0) if top > -INF else Vector3.ZERO
	n.add_child(mi)
	return n


# The main horn (his left; the right mirrors it): out from the top of the head, round in a big crescent that rises and
# turns in at the top, its point aimed back toward the other's.
const HORN := [Vector3(0.04, 0.062, 0.008), Vector3(0.075, 0.085, -0.004), Vector3(0.12, 0.1, -0.022), Vector3(0.165, 0.128, -0.034),
		Vector3(0.198, 0.172, -0.034), Vector3(0.212, 0.226, -0.022), Vector3(0.204, 0.278, -0.004), Vector3(0.18, 0.318, 0.012),
		Vector3(0.146, 0.34, 0.018), Vector3(0.118, 0.343, 0.014)]


# One branch of coral along pts, radius r0 to r1, knobbly; blunt: a rounded end (a coral twig), else a point.
static func _horn_branch(b, to_bone: Transform3D, pts: Array, r0: float, r1: float, t0: float, t1: float, seed: float, blunt := false) -> void:
	var path := K.spline(pts, maxi(10, pts.size() * 6))
	var cnt := path.size()
	var mpts := []
	for p: Vector3 in path:
		mpts.append(to_bone * p)
	b.group()
	var base: int = b.v.size()
	b.sweep(mpts, to_bone.basis * Vector3.BACK, 10, func(i: int, j: int) -> Vector2:
		var t := float(i) / (cnt - 1)
		var a := TAU * j / 10.0
		var r := lerpf(r0, r1, pow(t, 0.7 if blunt else 0.95))
		# knobbly coral: polyp lumps along it, gentler toward the point
		var lump := 1.0 + (0.14 * (_vn(Vector3(t * 12.0 + seed, a * 1.3, seed)) - 0.5) + 0.07 * pow(absf(sin(t * 27.0 + a * 2.0)), 4.0)) * (1.0 - 0.6 * t)
		var end := sqrt(maxf(1.0 - pow(smoothstep(0.8 if blunt else 0.92, 1.0, t), 2.0), 0.0)) if blunt else 1.0 - 0.7 * smoothstep(0.9, 1.0, t)
		return Vector2(cos(a), sin(a)) * r * lump * maxf(end, 0.02), true)
	for i in range(base, b.v.size()):
		var t := float((i - base) / 10) / (cnt - 1) if i - base < cnt * 10 else (0.0 if i == b.v.size() - 2 else 1.0)
		b.uv2[i] = Vector2(lerpf(t0, t1, clampf(t, 0.0, 1.0)), seed)


static func _horn_mesh() -> ArrayMesh:
	if _cache.has("horns"):
		return _cache["horns"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1, 1), P_HORN)
	var to_bone := K.space("head")
	for side: float in [-1.0, 1.0]:
		var sx := Vector3(side, 1.0, 1.0)
		var pts := []
		for q: Vector3 in HORN:
			pts.append(HEAD_C + q * sx)
		_horn_branch(b, to_bone, pts, 0.025, 0.0035, 0.0, 1.0, 1.0 + side)
		var main := K.spline(pts, 54)
		# coral nubs, short and blunt, out off the crescent's back
		var twigs := [[0.24, Vector3(0.006, 0.02, 0.008), Vector3(0.01, 0.034, 0.012), 0.009],
				[0.36, Vector3(0.016, 0.018, -0.012), Vector3(0.022, 0.032, -0.02), 0.0105],
				[0.48, Vector3(0.022, -0.004, -0.014), Vector3(0.036, 0.002, -0.026), 0.0075],
				[0.6, Vector3(0.026, 0.008, -0.004), Vector3(0.04, 0.022, -0.002), 0.0085],
				[0.76, Vector3(0.018, 0.012, 0.006), Vector3(0.028, 0.024, 0.008), 0.006]]
		for tw in twigs:
			var i := int(float(tw[0]) * 54.0)
			var root: Vector3 = main[i]
			var a: Vector3 = tw[1]
			var e: Vector3 = tw[2]
			var bp := [root - a * 0.15 * sx, root + a * 0.5 * sx, root + a * sx, root + e * sx]
			_horn_branch(b, to_bone, bp, tw[3], tw[3] * 0.55, float(tw[0]) * 0.8, 0.95, 5.0 + side + float(tw[0]), true)
		if side > 0.0:
			var at: Vector3 = main[15]
			var ax: Vector3 = (main[16] as Vector3) - (main[14] as Vector3)
			_starfish(b, to_bone, at, Vector3(0.3, 0.15, 1.0), ax, 0.0185)
	_cache["horns"] = finish(b.commit_rigid())
	return _cache["horns"]


# A small five-armed starfish clinging to the horn at `at` (a point on its axis, radius R there, running along `axis`),
# on the side facing `out`, its arms wrapped round the horn.
static func _starfish(b, to_bone: Transform3D, at: Vector3, out: Vector3, axis: Vector3, R: float) -> void:
	var ax := axis.normalized()
	var nrm := (out - ax * out.dot(ax)).normalized()
	var upv := nrm.cross(ax).normalized()
	b.group()
	b.paint(Color(1, 1, 1, 1), P_STAR)
	var wrap := func(x: float, w: float, h: float) -> Vector3:
		var an := w / R
		return to_bone * (at + nrm * (R + h) * cos(an) + upv * (R + h) * sin(an) + ax * x)
	var rows := []
	for i in 7:
		var th := PI * 0.5 * float(i) / 6.0        # 0 the middle of its back .. PI/2 its rim
		var row := []
		for j in 40:
			var ph := TAU * j / 40.0 + 0.3
			var arm := pow(absf(cos(2.5 * ph)), 3.0)
			var rr := 0.005 + 0.015 * arm
			var h := 0.005 * (0.5 + 0.5 * arm)
			var s := sin(th)
			row.append(wrap.call(cos(ph) * rr * s, sin(ph) * rr * s, h * cos(th) + 0.0005))
		rows.append(row)
	# its underside, against the horn
	var under := []
	for j in 40:
		under.append(wrap.call(0.0, 0.0, -0.003))
	rows.append(under)
	var cin := to_bone * at
	b.grid(rows, func(p: Vector3) -> Vector3: return p - cin, true)
