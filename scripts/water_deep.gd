# Water with a depth, water one wades in, and water that lies completely still (map piece "water"; Dec 24). The thin sheet one
# walks on is still water_sheet.gd's, drawn as it always was; every other sheet is one of these.
#
# A piece's keys (map_data.gd):
#   "flow"   -1 completely still: a mirror, nothing in it moves (0 to 10 as in water_sheet.gd)
#   "depth"  how deep it is, LEAST to MOST metres; left out: the thin sheet (THIN). It grows UP from where the piece stands, as
#            a wall does: its underside stays put
#   "wade"   true: no solid surface. You sink to its bed and wade; left out: you walk on it, as always
#   "bare"   true: no bed of its own: whatever lies under it is its floor (a pool of the builder's own tiles)
#   "shore"  a sea with an island in its middle (Dec 29: The Last Resort): two numbers for each bearing, evenly round, first
#            toward +x, then toward +z: how many metres from its middle it is clear, and from where on it is the open sea, that
#            nobody sees into. It is drawn in one cheap pass (water_shaders.gd sea); everything else is as in any water.
#
# How it is drawn (water_shaders.gd). ONE material per setting (two passes), no per-instance values. What one piece alone needs is
# in its mesh: how far the water reaches each way (UV, UV2) and which body of water it belongs to (COLOR). It works out how far a
# line of sight goes through the water, from its own box and from what stands in it (the depth buffer, as the land's lakes do), and
# that gives its color and how clear it is. Nothing bends what is behind it, and it is the same on every graphics setting: whoever
# stands in it has to be as easy to see on Low as on High. Sheets of one level that touch are one body of water: no sides
# between them, and ripples run on from one into the next.
#
# Wading (player.gd, minion.gd). Nobody drowns and nobody is stuck. The bed holds you up; the water takes up to DRAG of your
# speed; hold Jump and you swim up; at the surface you float with your head out; press Jump again and you leap as high as
# somebody standing ON that water would, so wherever one gets out of walkable water one gets out of this. MOST is as deep as
# it is so that the host always finds the bed within the 2.5 m it counts as ground (net_game.gd _has_ground_below).
# Loose props lie on the bed as on any floor (knock.gd, prop_settle.gd): nothing floats.
#
# Ripples: water_ripples.gd, which also says what keeps them fair.
extends StaticBody3D

const Ripples = preload("res://scripts/water_ripples.gd")

const GROUP := &"deep_water"       # every one of these
const WADED := &"wade_water"       # ...the ones without a solid surface
const THIN := 0.06                 # m: the sheet as it always was
const LEAST := 0.1                 # m (the depths: first guesses, but see above for MOST)
const MOST := 2.5
const DOWN := 0.03                 # m: a sheet's underside is this far under its spot. (Its bed reaches from there up to the spot)
const INSET := 0.004               # m: its sides stand this far in, or they'd share a plane with the pool's walls
const SOLE := 0.008                # m: how far over its bed (or what lies under it) its own underside is drawn
const TOUCH := 0.03                # m: sheets no further apart than this are one water
const ENDLESS := 100000.0

# (first guesses, all of them)
const DRAG := 0.35                 # the share of your speed it takes, in up to the chest or deeper
const SINK := 3.0                  # m/s: how fast you go down in it, at most
const SWIM_UP := 3.2               # m/s: holding Jump
const FLOATS := 0.75               # you float with this much of you under...
const FLOATS_MOST := 1.2           # ...but no more than this, m

var size := Vector2.ONE            # x and z, whole
var depth := THIN
var wade := false
var bare := false
var shore := PackedFloat32Array()  # ("shore", see above; empty: none)
var plan = null                    # its outline when its corners are round (ground_outline.gd)
var body_no := 1                   # which body of water it belongs to
var _flow := 0
var _inv := Transform3D.IDENTITY
var _cuts := [[], [], [], []]      # per side (-z, +x, +z, -x): the stretches where more water stands against it, [from, to, how high its bed is]
var _mesh: MeshInstance3D
var bed: MeshInstance3D            # (null: it has none)
var surface: ShaderMaterial        # what draws its surface (water_ripples.gd tells it of the ripples)


static func make(sz: Vector3, flow := 0, how_deep := THIN, wades := false, no_bed := false, outline = null, shore_line := []) -> StaticBody3D:
	var w: StaticBody3D = load("res://scripts/water_deep.gd").new()
	w.shore = PackedFloat32Array(shore_line)
	w._build(Vector2(sz.x, sz.z), clampi(flow, -1, 10), clampf(how_deep, THIN, MOST), wades, no_bed, outline)
	return w


func top() -> float:
	return depth - DOWN


func has_bed() -> bool:
	return not bare and depth > THIN + 0.001


func _build(sz: Vector2, flow: int, how_deep: float, wades: bool, no_bed: bool, outline) -> void:
	size = sz
	_flow = flow
	depth = how_deep
	wade = wades
	bare = no_bed
	plan = outline if outline != null and outline.rounded else null
	add_to_group(GROUP)
	if wade:
		add_to_group(WADED)
		if not bare:
			_solid(self, -DOWN, 0.0)
		# (nothing bumps into this one in a game; Creative clicks on it: plants.gd pickable)
		var pick := StaticBody3D.new()
		pick.name = "Pick"
		pick.collision_layer = 0
		pick.collision_mask = 0
		pick.set_meta("pick_only", true)
		pick.set_meta("soft", true)   # (...and what is placed or dropped there goes through, down to the bed: editor.gd _is_soft)
		_solid(pick, -DOWN, top())
		add_child(pick)
	else:
		_solid(self, -DOWN, top())
	_mesh = MeshInstance3D.new()
	_mesh.name = "Water"
	_mesh.material_override = material(_flow, depth, wade, has_bed()) if shore.is_empty() else shore_material()
	surface = _mesh.material_override.next_pass if _mesh.material_override.next_pass != null else _mesh.material_override
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mesh.mesh = _water_mesh()
	add_child(_mesh)
	if not shore.is_empty():
		var open := MeshInstance3D.new()
		open.name = "OpenSea"
		open.mesh = _shore_mesh(true)
		open.material_override = shore_material(true)
		open.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(open)
	if has_bed():
		bed = MeshInstance3D.new()
		bed.name = "Bed"
		bed.mesh = _bed_mesh()
		bed.material_override = bed_material(_flow < 0)
		bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(bed)
	set_notify_transform(true)
	process_priority = 100   # (after everybody has been put where they are drawn)


func _solid(to: StaticBody3D, y0: float, y1: float) -> void:
	if plan != null:
		for cs in load("res://scripts/ground_outline.gd").shapes([plan.poly], y0, y1):
			to.add_child(cs)
		return
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, y1 - y0, size.y)
	cs.shape = box
	cs.position.y = (y0 + y1) * 0.5
	to.add_child(cs)


func _process(delta: float) -> void:
	if wade:
		Ripples.tick(get_tree(), delta)
	_weather(get_viewport())


# How thick the weather's fog is, for what the water swallows (water_shaders.gd SWALLOW): a look at it twice a second.
static var _looked := -1000
static var _haze := 0.0

static func _weather(vp: Viewport) -> void:
	if Time.get_ticks_msec() - _looked < 500 or vp == null:
		return
	_looked = Time.get_ticks_msec()
	var w := vp.find_world_3d()
	var env: Environment = w.environment if w != null else null
	var now := env.fog_density if env != null and env.fog_enabled else 0.0
	if now != _haze:
		_haze = now
		for m: ShaderMaterial in _mats.values():
			if m.next_pass != null:
				m.set_shader_parameter("haze", now)


# ---------------------------------------------------------------- the mesh

func _outline(inset: float) -> PackedVector2Array:   # (clockwise, seen from above)
	if plan != null:
		var out := PackedVector2Array()
		var pts: PackedVector2Array = plan.poly
		for i in pts.size():
			var a := (pts[i] - pts[i - 1]).normalized()
			var b := (pts[(i + 1) % pts.size()] - pts[i]).normalized()
			var n := (Vector2(a.y, -a.x) + Vector2(b.y, -b.x))
			out.append(pts[i] - (n.normalized() * inset if n.length() > 0.01 else Vector2.ZERO))
		return out
	# (right up to the edge where it goes on in the next one, or a line of what lies below shows between the two)
	var i: Array = range(4).map(func(k: int) -> float: return 0.0 if _goes_on(k) else inset)
	var h := size * 0.5
	return PackedVector2Array([Vector2(-h.x + i[3], -h.y + i[0]), Vector2(h.x - i[1], -h.y + i[0]), Vector2(h.x - i[1], h.y - i[2]), Vector2(-h.x + i[3], h.y - i[2])])


# Does more water stand against most of this side?
func _goes_on(side: int) -> bool:
	var long := size.x if side % 2 == 0 else size.y
	var met := 0.0
	for c: Array in _cuts[side]:
		met += minf(c[1], long) - maxf(c[0], 0.0)
	return met > long * 0.5


class Sheet:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var ix := PackedInt32Array()

	# An outline in triangles, clockwise seen from above: a fan, or cut up if it has a bay in it (a kidney: resort_hotel_pool.gd).
	static func fan(pts: PackedVector2Array) -> PackedInt32Array:
		var out := PackedInt32Array()
		var bay := false
		for i in pts.size():
			bay = bay or (pts[i] - pts[i - 1]).cross(pts[(i + 1) % pts.size()] - pts[i]) < -1e-6
		if bay:
			out = Geometry2D.triangulate_polygon(pts)
			for i in range(0, out.size(), 3):
				if (pts[out[i + 1]] - pts[out[i]]).cross(pts[out[i + 2]] - pts[out[i]]) < 0.0:
					var k := out[i + 1]
					out[i + 1] = out[i + 2]
					out[i + 2] = k
		if out.is_empty():
			for i in range(1, pts.size() - 1):
				out.append_array([0, i, i + 1])
		return out

	func lid(pts: PackedVector2Array, y: float) -> void:
		var o := v.size()
		for p in pts:
			v.append(Vector3(p.x, y, p.y))
			n.append(Vector3.UP)
		for i in fan(pts):
			ix.append(o + i)

	func sole(pts: PackedVector2Array, y: float) -> void:   # (it faces down)
		var o := v.size()
		for p in pts:
			v.append(Vector3(p.x, y, p.y))
			n.append(Vector3.DOWN)
		var f := fan(pts)
		for i in range(0, f.size(), 3):
			ix.append_array([o + f[i], o + f[i + 2], o + f[i + 1]])

	func side(p: Vector2, q: Vector2, y0: float, y1: float) -> void:   # (p to q clockwise seen from above; it faces out)
		if y1 - y0 < 0.0005 or p.distance_to(q) < 0.0005:
			return
		var d := (q - p).normalized()
		var o := v.size()
		v.append_array([Vector3(q.x, y1, q.y), Vector3(p.x, y1, p.y), Vector3(p.x, y0, p.y), Vector3(q.x, y0, q.y)])
		for i in 4:
			n.append(Vector3(d.y, 0.0, -d.x))
		ix.append_array([o, o + 1, o + 2, o, o + 2, o + 3])

	func done(uv := Vector2.ZERO, uv2 := Vector2.ZERO, col := Color.BLACK) -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_INDEX] = ix
		var u := PackedVector2Array()
		var w := PackedVector2Array()
		var c := PackedColorArray()
		u.resize(v.size())
		w.resize(v.size())
		c.resize(v.size())
		u.fill(uv)
		w.fill(uv2)
		c.fill(col)
		a[Mesh.ARRAY_TEX_UV] = u
		a[Mesh.ARRAY_TEX_UV2] = w
		a[Mesh.ARRAY_COLOR] = c
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		return m


func _water_mesh() -> ArrayMesh:
	if not shore.is_empty():
		return _shore_mesh()
	var s := Sheet.new()
	var foot := 0.0 if has_bed() else -DOWN
	s.lid(_outline(0.0), top())
	if depth > THIN + 0.001:
		s.sole(_outline(0.0), foot + SOLE)   # (only there for an eye under water: what lies below is as blue as the sides then)
	var pts := _outline(INSET)
	var ends := [size.y * 0.5, size.x * 0.5, size.y * 0.5, size.x * 0.5]   # how far it reaches to each side
	if plan != null:
		for i in pts.size():
			s.side(pts[i], pts[(i + 1) % pts.size()], foot, top())
	else:
		for i in 4:
			var p := pts[i]
			var q := pts[(i + 1) % 4]
			var way := (q - p).normalized()
			var from := 0.0
			var all := p.distance_to(q)
			for c: Array in _cuts[i]:
				var a := clampf(c[0], 0.0, all)
				var b := clampf(c[1], 0.0, all)
				if b <= from:
					continue
				a = maxf(a, from)
				s.side(p + way * from, p + way * a, foot, top())
				s.side(p + way * a, p + way * b, foot, clampf(c[2], foot, top()))
				from = b
			s.side(p + way * from, q, foot, top())
			if _goes_on(i):
				ends[i] = ENDLESS   # (it goes on in the next one)
	return s.done(Vector2(ends[3], ends[0]), Vector2(ends[1], ends[2]), Color(body_no / 255.0, 0.0, 0.0))


# The sea round an island, seen from above only: rings round its middle, how clear it is in COLOR.g. `open`: the rest of it, from where
# nobody sees into it any more (the two share the corners of that line, so nothing shows between them).
func _shore_mesh(open := false) -> ArrayMesh:
	var n := shore.size() / 2
	var h := size * 0.5
	var v := PackedVector3Array([Vector3(0.0, top(), 0.0)])
	var c := PackedColorArray([Color(body_no / 255.0, 1.0, 0.0)])
	var ix := PackedInt32Array()
	for i in n:
		var d := Vector2.from_angle(TAU * i / n)
		var end := minf(h.x / maxf(absf(d.x), 1e-6), h.y / maxf(absf(d.y), 1e-6))
		for e: Array in [[shore[i * 2], 1.0], [shore[i * 2 + 1], 0.0], [end, 0.0]]:
			var p := d * minf(e[0], end)
			v.append(Vector3(p.x, top(), p.y))
			c.append(Color(body_no / 255.0, e[1], 0.0))
	for i in n:
		var a := 1 + i * 3
		var b := 1 + (i + 1) % n * 3
		if not open:
			ix.append_array([0, a, b])
		for k: int in [1] if open else [0]:
			ix.append_array([a + k, a + k + 1, b + k + 1, a + k, b + k + 1, b + k])
		var p := v[a + 2]
		var q := v[b + 2]
		if open and absf(p.x - q.x) > 1e-3 and absf(p.z - q.z) > 1e-3:   # (round a corner of the sheet)
			v.append(Vector3(signf(p.x + q.x) * h.x, top(), signf(p.z + q.z) * h.y))
			c.append(Color(body_no / 255.0, 0.0, 0.0))
			ix.append_array([a + 2, v.size() - 1, b + 2])
	var up := PackedVector3Array()
	up.resize(v.size())
	up.fill(Vector3.UP)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = up
	arrays[Mesh.ARRAY_COLOR] = c
	arrays[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


# How far a spot is from where one could stand in it: 0 in it, more on the island (for a sea: water_ripples.gd _near).
func inland(p: Vector3) -> float:
	var q := _inv * p
	var n := shore.size() / 2
	if n == 0:
		return 0.0
	return maxf(shore[int(roundf(fposmod(atan2(q.z, q.x), TAU) / TAU * n)) % n * 2] - Vector2(q.x, q.z).length(), 0.0)


func _bed_mesh() -> ArrayMesh:
	var s := Sheet.new()
	var pts := _outline(INSET * 2.0)
	s.lid(pts, 0.0)
	for i in pts.size():
		s.side(pts[i], pts[(i + 1) % pts.size()], -DOWN, 0.0)
	return s.done()


# ---------------------------------------------------------------- which sheets are one water

func _enter_tree() -> void:
	_inv = global_transform.affine_inverse()
	_again(get_tree())


func _exit_tree() -> void:
	if wade:
		Ripples.clear()   # (another map, or Creative's test is over)
	_again(get_tree())


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED and is_inside_tree():
		_inv = global_transform.affine_inverse()
		_again(get_tree())
	elif (what == NOTIFICATION_DISABLED or what == NOTIFICATION_ENABLED) and is_inside_tree():
		_again(get_tree())


static var _asked := false

static func _again(tree: SceneTree) -> void:
	if _asked or tree == null:
		return
	_asked = true
	(func() -> void:
		_asked = false
		if is_instance_valid(tree):
			join_up(tree)).call_deferred()


# Finds out which sheets touch, numbers the bodies of water they make, and draws again those it changes something for.
static func join_up(tree: SceneTree) -> void:
	var all := tree.get_nodes_in_group(GROUP).filter(func(w: Node) -> bool: return w.is_inside_tree() and w.can_process() and not w.is_queued_for_deletion())
	var no := []
	var cuts := []
	for i in all.size():
		no.append(i)
		cuts.append([[], [], [], []])
	var rad := []
	for w in all:
		rad.append((w.size as Vector2).length() * 0.5)
	for i in all.size():
		var a = all[i]
		var at: Transform3D = a.global_transform
		for j in range(i + 1, all.size()):
			var b = all[j]
			var to: Transform3D = b.global_transform
			if absf((at.origin.y + a.top()) - (to.origin.y + b.top())) > 0.015:
				continue
			var off := Vector2(to.origin.x - at.origin.x, to.origin.z - at.origin.z)
			if off.length() > rad[i] + rad[j] + TOUCH * 2.0 or not _touch(a, b):
				continue
			var n: int = no[i]
			for k in no.size():
				if no[k] == n:
					no[k] = no[j]
			_cut(a, b, cuts[i])
			_cut(b, a, cuts[j])
	var names := {}
	for i in all.size():
		if not names.has(no[i]):
			names[no[i]] = names.size() % 255 + 1
		var sides: Array = cuts[i]
		for s: Array in sides:
			s.sort()
		if all[i].body_no != names[no[i]] or all[i]._cuts != sides:
			all[i].body_no = names[no[i]]
			all[i]._cuts = sides
			all[i]._mesh.mesh = all[i]._water_mesh()
			if all[i].bed != null:
				all[i].bed.mesh = all[i]._bed_mesh()


static func _corners(w, from: Transform3D) -> PackedVector2Array:
	var out := PackedVector2Array()
	var h: Vector2 = w.size * 0.5
	for c: Vector2 in [Vector2(-h.x, -h.y), Vector2(h.x, -h.y), Vector2(h.x, h.y), Vector2(-h.x, h.y)]:
		var q: Vector3 = from * (w.global_transform * Vector3(c.x, 0.0, c.y))
		out.append(Vector2(q.x, q.z))
	return out


# Do two sheets touch? (their whole rectangles: no side of either has the other wholly beyond it)
static func _touch(a, b) -> bool:
	for e: Array in [[a, b], [b, a]]:
		var h: Vector2 = e[0].size * 0.5 + Vector2.ONE * TOUCH
		var lo := Vector2(INF, INF)
		var hi := -lo
		for q in _corners(e[1], e[0]._inv):
			lo = lo.min(q)
			hi = hi.max(q)
		if lo.x > h.x or hi.x < -h.x or lo.y > h.y or hi.y < -h.y:
			return false
	return true


# Where `b` stands against the sides of `a`: only square-cornered sheets that lie the same way.
static func _cut(a, b, sides: Array) -> void:
	if a.plan != null or b.plan != null:
		return
	var t: Transform3D = a._inv * b.global_transform
	if minf(absf(t.basis.x.x), absf(t.basis.x.z)) > 0.01 or t.basis.y.y < 0.9999:
		return
	var lo := Vector2(INF, INF)
	var hi := -lo
	for q in _corners(b, a._inv):
		lo = lo.min(q)
		hi = hi.max(q)
	var h: Vector2 = a.size * 0.5
	var bed: float = t.origin.y + (0.0 if b.has_bed() else -DOWN)
	var e := TOUCH
	# (each side runs clockwise from its own first corner: as _outline has them)
	if lo.y < -h.y - e and hi.y > -h.y - e:
		sides[0].append([lo.x + h.x, hi.x + h.x, bed])
	if lo.x < h.x + e and hi.x > h.x + e:
		sides[1].append([lo.y + h.y, hi.y + h.y, bed])
	if lo.y < h.y + e and hi.y > h.y + e:
		sides[2].append([h.x - hi.x, h.x - lo.x, bed])
	if lo.x < -h.x - e and hi.x > -h.x - e:
		sides[3].append([h.y - hi.y, h.y - lo.y, bed])
	for s: Array in sides:
		for i in range(s.size() - 1, -1, -1):
			if s[i][1] <= 0.0 or s[i][1] - s[i][0] < 0.01:
				s.remove_at(i)


# ---------------------------------------------------------------- who stands in it

# How far under this one's surface a spot is (0 or less: it isn't in it).
func under(p: Vector3) -> float:
	var q := _inv * p
	if absf(q.x) > size.x * 0.5 or absf(q.z) > size.y * 0.5 or q.y > top() or q.y < -DOWN - 0.2:
		return 0.0
	if plan != null and plan.out(q.x, q.z) > 0.0:
		return 0.0
	return top() - q.y


# ...under the surface of any water one wades in: how deep somebody with their feet there stands in it.
static func depth_at(tree: SceneTree, feet: Vector3) -> float:
	var most := 0.0
	if tree != null and tree.has_group(WADED):
		for w in waded(tree):
			most = maxf(most, w.under(feet))
	return most


# All the water one wades in. (Not Creative's own copy of the map, asleep while it is being tested: editor.gd _awake)
static func waded(tree: SceneTree) -> Array:
	return tree.get_nodes_in_group(WADED).filter(func(w: Node) -> bool: return w.can_process())


# How deep in the water something this tall floats.
static func floats_at(tall: float) -> float:
	return minf(tall * FLOATS, FLOATS_MOST)


# The share of their speed it takes from something this tall that stands this deep in it. (Never more than DRAG: slower
# only, so the host's speed check has nothing to say about it.)
static func loss(deep: float, tall: float) -> float:
	return DRAG * pow(clampf(deep / maxf(tall * 0.7, 0.3), 0.0, 1.0), 0.8) if deep > 0.0 else 0.0


# The speed somebody leaves the water with who would leave the ground with `v`, standing or floating `deep` in it: as high
# over the surface as from the ground. (`pull`: what brings them down, m/s2)
static func leap(v: float, deep: float, pull: float) -> float:
	return sqrt(v * v + 2.0 * pull * maxf(deep, 0.0))


# ---------------------------------------------------------------- the materials

static var _mats := {}
static var _shader: Shader
static var _swallow_shader: Shader
static var _bed_shader: Shader


static func material(flow: int, how_deep: float, wades: bool, bedded: bool) -> ShaderMaterial:
	var key := "%d|%.2f|%s|%s" % [flow, how_deep, wades, bedded]
	if not _mats.has(key):
		if _shader == null:
			_shader = load("res://scripts/shader_ahead.gd").of(load("res://scripts/water_shaders.gd").SURFACE)
		var m := ShaderMaterial.new()
		m.shader = _shader
		m.set_shader_parameter("flow", maxi(flow, 0) / 10.0)
		m.set_shader_parameter("calm", 1.0 if flow < 0 else 0.0)
		m.set_shader_parameter("top_y", how_deep - DOWN)
		m.set_shader_parameter("bed_y", 0.0 if bedded else -DOWN)
		m.set_shader_parameter("thin", 1.0 if how_deep <= THIN + 0.001 else 0.0)
		m.set_shader_parameter("rings", 0)
		if how_deep > THIN + 0.001:
			if _swallow_shader == null:
				_swallow_shader = load("res://scripts/shader_ahead.gd").of(load("res://scripts/water_shaders.gd").SWALLOW)
			var first := ShaderMaterial.new()
			first.shader = _swallow_shader
			first.render_priority = -1
			first.set_shader_parameter("top_y", how_deep - DOWN)
			first.set_shader_parameter("bed_y", 0.0 if bedded else -DOWN)
			first.set_shader_parameter("haze", _haze)
			first.next_pass = m
			m = first
		_mats[key] = m
	return _mats[key]


static func shore_material(open := false) -> ShaderMaterial:
	var key := "open sea" if open else "shore"
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/shader_ahead.gd").of(load("res://scripts/water_shaders.gd").sea(open))
		if not open:
			m.set_shader_parameter("rings", 0)
		_mats[key] = m
	return _mats[key]


static func bed_material(calm: bool) -> ShaderMaterial:
	var key := "bed|%s" % calm
	if not _mats.has(key):
		if _bed_shader == null:
			_bed_shader = load("res://scripts/shader_ahead.gd").of(load("res://scripts/water_shaders.gd").BED)
		var m := ShaderMaterial.new()
		m.shader = _bed_shader
		m.set_shader_parameter("calm", 1.0 if calm else 0.0)
		_mats[key] = m
	return _mats[key]


# (fx_warmup.gd draws each once behind the menus)
static func materials() -> Array:
	return [material(-1, 1.0, true, true), bed_material(true), shore_material(), shore_material(true)]
