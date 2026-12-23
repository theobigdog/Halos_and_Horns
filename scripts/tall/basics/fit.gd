# Settles a basic top over whatever is under it (Dec 22, RL #5): a node a top adds beside its meshes, over_fit.gd's
# measuring (Friskers' apron) with these differences:
#   - a tail is not measured (it comes out through the cloth, as every demon's does), nor is anything past MOST out: a horn
#     or a satchel hanging at one hip is not something a shirt is pulled over;
#   - most men's and women's trousers are legs only, their hips painted on their own upper. Under a basic top nothing would be
#     there, so where a lower has no hips this adds them: the body's own hips in the trousers' own material, each point
#     taking its paint from the nearest point at the top of the trouser legs;
#   - hair that lies on a chest or a back lies on the body's own skin: where a head's long hair would cut in and out of the
#     cloth, the cloth is drawn in under it as far as the body allows;
#   - a man's or woman's hands, neck and shins take the very skin colour the head's own shader was given (some heads pass it one
#     way, some another, and the same colour then shows lighter or darker: skin(), which a bottom uses too);
#   - a bottom's belt (its own mesh) is hidden where the upper worn over it covers it: a coat 8 mm off the hips has no room
#     for a buckle, and nobody would see it. A basic top never measures it;
#   - most uppers bring hips of their own, painted down to the crotch. Over a basic bottom they are inside its cloth when
#     standing, but a lifted knee opened them through the groin: those triangles are left out (a copy of the mesh, kept
#     per look; the shared one is never touched);
#   - it runs when every piece is on (characters.gd _build_tall calls fit_now, on the body builder's worker; a body put
#     together elsewhere is fitted as it enters the tree), so the piece itself changes nothing it did not add (the piece
#     cache). What it asks of the body's own shape comes from a table the piece carries (body_table.gd).
extends Node

const OF = preload("res://scripts/tall/over_fit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")
const Cut = preload("res://scripts/tall/basics/cut.gd")
const Table = preload("res://scripts/tall/basics/body_table.gd")
const HANG := 1.4
const MOST := 0.1
const TAIL_PART := 13.0          # (demon_body.gd's P_TAIL: the starters' tails are in one mesh with their legs)
const CYCLE_KEY := "#faf7fb"      # (skin_cycle.gd's KEY)
# Heads whose shader darkens its colour in blotches: how much of it a plain skin takes to go with them.
const TONE := {"Zombie": 0.74}

@export var prefix := ""
@export var fits := false          # a top: its cloth is fitted too
@export var torso := PackedVector3Array()      # (the body's table, body_table.gd)
@export var rims := {}
@export var hips0: ArrayMesh = null

const TUCK_Y := 1.42             # as high as a waistband comes (each body's own: jeans_top)
const TUCK_Y0 := 0.92
const TUCK_DY := 0.02

# Creatures' bare bodies, bulkier than the trousers are cut for: from the waistband down they are drawn in under the cloth.
const DRAW_IN := ["Frost_Upper", "Zombie_Upper"]

static var _cache := {}
static var _lock := Mutex.new()   # (_cache: the worker's and the main thread's; held only to look or to put in, never while fitting)
static var took := 0.0            # (tools: ms spent fitting so far)

var _done := false


# top: fit the cloth too (a bottom only matches its skin).
static func attach(sk: Skeleton3D, own_prefix: String, top := true) -> void:
	var f := new()
	f.name = own_prefix + "Fit"
	f.prefix = own_prefix
	f.fits = top
	Table.of(str(sk.get_meta("hh_body", "man"))).to_node(f, top, [] if top else _rim_ys(str(sk.get_meta("hh_body", "man"))))
	if not top:
		sk.add_child(f)
		return
	# (the hips it may need: filled in later, when the lower is known)
	var h := K.put(sk, own_prefix + "Hips", ArrayMesh.new(), null)
	h.visible = false
	sk.add_child(f)


func _ready() -> void:
	fit_now(get_parent() as Skeleton3D)


# Fits the piece to what is on this skeleton, once.
func fit_now(sk: Skeleton3D) -> void:
	if sk == null or not OF.enabled or _done:
		return
	_done = true
	var t := Time.get_ticks_usec()
	Table.of(str(sk.get_meta("hh_body", "man"))).from_node(self)
	_fit(sk)
	took += (Time.get_ticks_usec() - t) / 1000.0


# What was worked out before under this key, or `make`'s answer, kept.
static func _once(key: String, make: Callable):
	_lock.lock()
	var had := _cache.has(key)
	var got = _cache.get(key)
	_lock.unlock()
	if had:
		return got
	got = make.call()
	_lock.lock()
	_cache[key] = got
	_lock.unlock()
	return got


func _fit(sk: Skeleton3D) -> void:
	_skin(sk)
	if not fits:
		_belt(sk)
		_tuck(sk)
		return
	var ms := OF._meshes(sk, PackedStringArray([prefix + "Cloth"]), prefix)
	if ms[0].is_empty():
		return
	var cloth: MeshInstance3D = ms[0][0]
	var under := []
	for mi: MeshInstance3D in ms[1]:
		if not str(mi.name).to_lower().contains("tail") and not str(mi.name).ends_with("Belt"):
			under.append(mi)
	var hair := []
	for n in sk.get_children():
		var mi := n as MeshInstance3D
		if mi != null and mi.visible and mi.mesh != null and mi.mesh.get_surface_count() > 0 and not str(mi.name).begins_with(prefix):
			var box := mi.mesh.get_aabb()
			if box.end.y >= OF.HEAD_Y and box.position.y < 1.8:
				hair.append(mi)
	if under.is_empty() and hair.is_empty():
		return
	var who := str(sk.get_meta("hh_body", "man"))
	var key := who + " %d" % cloth.mesh.get_instance_id()
	for mi: MeshInstance3D in under + hair:
		key += " %d" % mi.mesh.get_instance_id()
	var got: Array = _once(key, _work.bind(who, cloth, under, hair))
	if got[0] != null:
		cloth.mesh = got[0]
	if got[1] != null:
		var mi := sk.get_node_or_null(prefix + "Hips") as MeshInstance3D
		if mi != null:
			mi.mesh = got[1]
			mi.material_override = (under[got[2]] as MeshInstance3D).material_override
			mi.visible = true


# The other upper's own hips that lie inside this bottom's cloth, left out.
func _tuck(sk: Skeleton3D) -> void:
	var who := str(sk.get_meta("hh_body", "man"))
	var belt := sk.get_node_or_null(prefix + "Belt") as MeshInstance3D
	var bare := belt != null and belt.visible
	var over: Array = OF._meshes(sk, PackedStringArray(), prefix)[1]
	for n: String in DRAW_IN:
		# (spiked shoulders reach as high as a head: over_fit.gd passes such a body over)
		var mi := sk.get_node_or_null(n) as MeshInstance3D
		if mi != null and mi.mesh != null and not mi in over:
			over.append(mi)
	for mi: MeshInstance3D in over:
		var box := mi.mesh.get_aabb()
		if box.end.y < 1.5 or box.position.y > (1.3 if bare else 1.17):
			continue
		# (where our belt shows, one of the upper's own round the hips would be a second one below it)
		var key := "tuck %s %d %d" % [who, mi.mesh.get_instance_id(), int(bare)]
		var m = _once(key, _tucked.bind(who, mi.mesh, bare, str(mi.name) in DRAW_IN))
		if m != null:
			mi.mesh = m


# The heights a bottom reads the body's outline at: every TUCK_DY for _tucked, and the belt's (_covered, _hip_belts).
static func _rim_ys(who: String) -> Array:
	var out := [1.2, Cut.of(who).jeans_top - 0.018]
	for i in int((TUCK_Y - TUCK_Y0) / TUCK_DY) + 2:
		out.append(TUCK_Y0 + i * TUCK_DY)
	return out


static func _tucked(who: String, m: Mesh, belts: bool, draw_in: bool) -> Mesh:
	var c = Cut.of(who)
	# (the hips' outline every 2 cm, and how far off it their cloth stands)
	var y0 := TUCK_Y0
	var dy := TUCK_DY
	var body_t = Table.of(who)
	var tab := []
	for i in int((TUCK_Y - y0) / dy) + 2:
		tab.append(body_t.rim(y0 + i * dy))
	var out := ArrayMesh.new()
	var cut := 0
	for s in m.get_surface_count():
		var arr := m.surface_get_arrays(s)
		if m.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES or arr[Mesh.ARRAY_INDEX] == null:
			return null
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var inside := PackedByteArray()
		inside.resize(v.size())
		var loose := _hip_belts(v, idx, c) if belts else PackedByteArray()
		for i in v.size():
			var p := v[i]
			if p.y > c.jeans_top + (0.07 if draw_in else -0.02) or p.y > TUCK_Y or p.y < y0 or absf(p.x) > 0.3:
				continue
			var r := Vector2(p.x, p.z - Cut.AXIS_Z)
			var k := int(fposmod(atan2(r.x, r.y), TAU) / TAU * Cut.NTH + 0.5) % Cut.NTH
			var f := (p.y - y0) / dy
			var t := int(f)
			var body := lerpf(tab[t][k], tab[t + 1][k], f - t)
			if draw_in and r.length() < body + 0.13:
				var most: float = lerpf(r.length(), minf(r.length(), body + c.jeans_d - 0.0015), smoothstep(c.jeans_top + 0.07, c.jeans_top, p.y))
				r *= most / maxf(r.length(), 0.001)
				v[i] = Vector3(r.x, p.y, r.y + Cut.AXIS_Z)
				if p.y > c.jeans_top - 0.02:
					continue
			inside[i] = int(r.length() < body + c.jeans_d - 0.0004 + 0.005 * smoothstep(1.12, 1.02, p.y))
		var keep := PackedInt32Array()
		for t in idx.size() / 3:
			if inside[idx[t * 3]] + inside[idx[t * 3 + 1]] + inside[idx[t * 3 + 2]] == 3 or (belts and loose[idx[t * 3]] == 1):
				cut += 1
			else:
				keep.append_array([idx[t * 3], idx[t * 3 + 1], idx[t * 3 + 2]])
		if keep.is_empty():
			continue
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_INDEX] = keep
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, m.surface_get_format(s) & (0xFFF << Mesh.ARRAY_FORMAT_CUSTOM_BASE))
		if m.surface_get_material(s) != null:
			out.surface_set_material(out.get_surface_count() - 1, m.surface_get_material(s))
	return out if cut > 0 and out.get_surface_count() > 0 else null


# Which points belong to a belt round the hips: pieces of the mesh joined to nothing else, lying wholly below our waistband's
# top and close to the body (the strap itself, its buckle, its studs), if one of them goes all the way round.
static func _hip_belts(v: PackedVector3Array, idx: PackedInt32Array, c) -> PackedByteArray:
	var up := PackedInt32Array()
	up.resize(v.size())
	var at := {}
	for i in v.size():
		var k := Vector3i((v[i] * 5000.0).round())
		up[i] = at.get_or_add(k, i)
	for t in range(0, idx.size(), 3):
		var a := _root(up, idx[t])
		for q in [idx[t + 1], idx[t + 2]]:
			var e := _root(up, q)
			if e != a:
				up[maxi(a, e)] = mini(a, e)
				a = mini(a, e)
	var boxes := {}
	for i in v.size():
		var r := _root(up, i)
		boxes[r] = (boxes[r] as AABB).expand(v[i]) if boxes.has(r) else AABB(v[i], Vector3.ZERO)
	var out := PackedByteArray()
	out.resize(v.size())
	var round := false
	var ok := {}
	var wide: PackedFloat32Array = Table.of(c.kind).rim(1.2)
	var most := 0.0
	for w: float in wide:
		most = maxf(most, w)
	for r: int in boxes:
		var b: AABB = boxes[r]
		ok[r] = b.position.y > 1.1 and b.end.y < c.jeans_top - 0.012 and maxf(absf(b.position.x), absf(b.end.x)) < most + 0.04
		round = round or (ok[r] and b.size.x > 0.25 and b.size.z > 0.16 and b.size.y < 0.1)
	if round:
		for i in v.size():
			out[i] = int(ok[_root(up, i)])
	return out


static func _root(up: PackedInt32Array, i: int) -> int:
	while up[i] != i:
		up[i] = up[up[i]]
		i = up[i]
	return i


# The belt shows if the upper leaves the waistband bare.
func _belt(sk: Skeleton3D) -> void:
	var belt := sk.get_node_or_null(prefix + "Belt") as MeshInstance3D
	if belt == null:
		return
	var who := str(sk.get_meta("hh_body", "man"))
	# (a basic top always hangs over it)
	for n in sk.get_children():
		if n != self and n.get_script() == get_script() and n.fits:
			var cl := sk.get_node_or_null(n.prefix + "Cloth") as MeshInstance3D
			if cl != null and cl.mesh.get_aabb().position.y < 1.2:
				belt.visible = false
				return
	var over := []
	var key := "belt " + who
	for mi: MeshInstance3D in OF._meshes(sk, PackedStringArray(), prefix)[1]:
		var box := mi.mesh.get_aabb()
		if box.end.y > 1.5 and box.position.y < 1.39:
			over.append(mi)
			key += " %d" % mi.mesh.get_instance_id()
	if over.is_empty():
		return
	belt.visible = not _once(key, _covered.bind(who, over))


static func _covered(who: String, over: Array) -> bool:
	var c = Cut.of(who)
	var ny := OF._ny()
	var y0 := int((c.jeans_top - 0.03 - OF.Y0) / OF.DY)
	var y1 := int((c.jeans_top - 0.006 - OF.Y0) / OF.DY)
	var want := PackedByteArray()
	want.resize(OF.NA * ny)
	for a in OF.NA:
		for y in range(y0, y1 + 1):
			want[a * ny + y] = 1
	var reach := OF._under_reach(over, want)
	var hid := 0
	var tight := 0
	var s: PackedFloat32Array = Table.of(who).rim(c.jeans_top - 0.018)
	for a in OF.NA:
		var r := -1.0
		for y in range(y0, y1 + 1):
			r = maxf(r, reach[a * ny + y])
		var band: float = s[int((a + 0.5) / OF.NA * Cut.NTH) % Cut.NTH] + c.jeans_d + c.waist_out
		hid += int(r > band - 0.001)
		tight += int(r > band - 0.001 and r < band + 0.01)
	return hid > OF.NA * 0.6 or tight > OF.NA * 0.2


# The head's own skin colour, as its material holds it, given to this piece's bare skin.
func _skin(sk: Skeleton3D) -> void:
	var who := str(sk.get_meta("hh_body", "man"))
	if not who in ["man", "woman"]:
		return
	var mine := []
	var want = null
	var head := ""
	for n in sk.get_children():
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		if str(mi.name).begins_with(prefix):
			if mi.has_meta("basics_skin"):
				mine.append(mi)
		elif want == null and mi.mesh.get_surface_count() > 0 and mi.mesh.get_aabb().end.y >= OF.HEAD_Y:
			var m := mi.material_override as ShaderMaterial
			if m != null:
				want = m.get_shader_parameter("skin_col")
				head = str(mi.name)
	for k: String in TONE:
		if want is Vector3 and head.begins_with(k):
			want = want * float(TONE[k])
	if want == null or not (want is Color or want is Vector3):
		return
	for mi: MeshInstance3D in mine:
		# (a skin whose colour moves is driven from outside, skin_cycle.gd: left alone)
		var now = (mi.material_override as ShaderMaterial).get_shader_parameter("skin_col")
		if now is Color and (now as Color).is_equal_approx(Color(CYCLE_KEY)):
			continue
		mi.material_override = Cut.skin_mat_of(str(mi.get_meta("basics_skin")), want)


static func _work(who: String, cloth: MeshInstance3D, under: Array, hair: Array) -> Array:
	var tmp := []
	var most := 0
	var at := -1
	var middle := false
	for i in under.size():
		var pts := _points(under[i], who == "demon_starter")
		var legs := 0
		for t in range(0, pts.size(), 3):
			var p: Vector3 = (pts[t] + pts[t + 1] + pts[t + 2]) / 3.0
			if p.y > 0.94 and p.y < 1.2:
				if absf(p.x) > 0.05 and Vector2(p.x, p.z).length() < 0.26:
					legs += 1
			# (anything that crosses his middle line there: a hip, a skirt. Trouser legs alone never do)
			if p.y > 0.98 and p.y < 1.26 and minf(pts[t].x, minf(pts[t + 1].x, pts[t + 2].x)) < -0.001 and maxf(pts[t].x, maxf(pts[t + 1].x, pts[t + 2].x)) > 0.001:
				middle = true
		if legs > most:
			most = legs
			at = i
		var m := ArrayMesh.new()
		if pts.size() > 0:
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = pts
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			var mi := MeshInstance3D.new()
			mi.mesh = m
			tmp.append(mi)
	var out := [null, null, at]
	var inner := OF._inner([cloth])
	var g := OF._push([cloth], OF._under_reach(tmp, OF._wanted(inner, HANG)), HANG, OF.MARGIN, inner)
	for mi: MeshInstance3D in tmp:
		mi.free()
	for i in g.size():
		g[i] = minf(g[i], MOST)
	if not g.is_empty():
		out[0] = OF._pushed_mesh(cloth.mesh, g)
	var pull := _under_hair(who, cloth, hair)
	if not pull.is_empty():
		out[0] = _drawn_in(who, out[0] if out[0] != null else cloth.mesh, pull, hair)
	if not middle and at >= 0:
		out[1] = _hips(who, under[at])
	return out


# How far in the cloth goes per bin (over_fit.gd's) to lie under a head's long hair; empty if none reaches it.
static func _under_hair(who: String, cloth: MeshInstance3D, hair: Array) -> PackedFloat32Array:
	if hair.is_empty():
		return PackedFloat32Array()
	var ny := OF._ny()
	var n := OF.NA * ny
	var near := PackedFloat32Array()
	var far := PackedFloat32Array()
	var lo := PackedFloat32Array()
	var hi := PackedFloat32Array()
	near.resize(n)
	near.fill(INF)
	lo.resize(n)
	lo.fill(INF)
	far.resize(n)
	far.fill(-1.0)
	hi.resize(n)
	hi.fill(-1.0)
	for mi: MeshInstance3D in hair:
		var pts := _points(mi, false)
		for t in range(0, pts.size(), 3):
			var m := (pts[t] + pts[t + 1] + pts[t + 2]) / 3.0
			for p: Vector3 in [pts[t], pts[t + 1], pts[t + 2], m]:
				if p.y < 1.2 or p.y > 1.835 or absf(p.x) > 0.24:
					continue
				var b := OF._bin(p)
				var i := b.x * ny + b.y
				near[i] = minf(near[i], OF._r(p))
				far[i] = maxf(far[i], OF._r(p))
	for p in _points(cloth, false):
		if p.y < 1.2 or p.y > 1.835 or absf(p.x) > 0.21:
			continue
		var b := OF._bin(p)
		var i := b.x * ny + b.y
		lo[i] = minf(lo[i], OF._r(p))
		hi[i] = maxf(hi[i], OF._r(p))
	var body_t = Table.of(who)
	body_t.need_torso()
	var need := PackedFloat32Array()
	var room := PackedFloat32Array()
	need.resize(n)
	room.resize(n)
	var any := false
	for a in OF.NA:
		var th := TAU * (a + 0.5) / OF.NA
		for y in ny:
			var i := a * ny + y
			var yy := OF.Y0 + (y + 0.5) * OF.DY
			if lo[i] == INF or yy < 1.2 or (yy > 1.7 and absf(sin(th)) > 0.96):
				continue
			var s: PackedFloat32Array = body_t.rim(yy)
			var body := s[int(th / TAU * Cut.NTH) % Cut.NTH]
			# (below the collar no skin is drawn under a top: there it may go in a little further)
			room[i] = maxf(lo[i] - body - 0.0045 + 0.008 * smoothstep(1.79, 1.74, yy), 0.0)
			if near[i] < INF and hi[i] > near[i] - 0.003:
				need[i] = minf(hi[i] - near[i] + 0.003, room[i])
				any = any or need[i] > 0.0
	if not any:
		return PackedFloat32Array()
	need = OF._blur(OF._dilate(need, ny, 2, 2), ny, 1, 1)
	for i in n:
		need[i] = minf(need[i], room[i])
	return OF._blur(need, ny, 1, 1)


# How deep the cloth goes in at p (`pull`: per bin, measured level, straight out from the axis), and which way: along the
# body's own normal. High on the chest the cloth lies nearly flat: moved level it slid over itself there, and its faces
# turned over in dark specks.
static func _depth(pull: PackedFloat32Array, n: Vector3, p: Vector3) -> float:
	var ny := OF._ny()
	var d := Vector2(p.x, p.z) - OF.AXIS
	var fa := fposmod(atan2(d.x, d.y), TAU) / TAU * OF.NA - 0.5
	var fy := clampf((p.y - OF.Y0) / OF.DY - 0.5, 0.0, ny - 1.001)
	var a0 := int(floor(fa))
	var y0 := int(fy)
	var i := posmod(a0, OF.NA) * ny + y0
	var j := posmod(a0 + 1, OF.NA) * ny + y0
	var k := smoothstep(1.84, 1.79, p.y) * smoothstep(0.25, 0.2, absf(p.x))
	return lerpf(lerpf(pull[i], pull[i + 1], fy - y0), lerpf(pull[j], pull[j + 1], fy - y0), fa - a0) * k * maxf(n.dot(Vector3(d.x, 0.0, d.y).normalized()), 0.0)


const HOOD_OFF := 0.014         # what stands further off the body than this, up by the neck, is a hood (or a big collar)
const LINING := 1.002           # UV2.y of a hood's lining (cloth.gd's _hood marks it so; to the shader it's 1)

# The points of a top's hood, lining, lip and horns, each with its foot on the body: the pieces of the mesh that lie wholly
# up by the neck (the body of the top, its sleeves and its cords all reach lower).
static func _hood_feet(body_t, arr: Array) -> Dictionary:
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var feet := {}
	if arr[Mesh.ARRAY_INDEX] == null:
		return feet
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var up := PackedInt32Array(range(v.size()))
	for t in range(0, idx.size(), 3):
		var a := _root(up, idx[t])
		for q in [idx[t + 1], idx[t + 2]]:
			var e := _root(up, q)
			if e != a:
				up[maxi(a, e)] = mini(a, e)
				a = mini(a, e)
	var low := {}
	for i in v.size():
		var r := _root(up, i)
		# (an arm, held straight out, is as high up: too far aside)
		low[r] = minf(float(low.get(r, INF)), v[i].y if absf(v[i].x) < 0.27 else 0.0)
	var off := {}
	for i in v.size():
		var r := _root(up, i)
		if float(low[r]) > 1.62:
			feet[i] = body_t.foot(v[i])
			off[r] = maxf(float(off.get(r, 0.0)), feet[i][2])
	for i: int in feet.keys():
		# (a flat collar isn't one)
		if float(off[_root(up, i)]) < HOOD_OFF + 0.004:
			feet.erase(i)
	return feet


# How much of its height a hood keeps, per step round the neck, to lie under the hair that falls over it there.
static func _hood_room(body_t, v: PackedVector3Array, feet: Dictionary, hair: Array) -> PackedFloat32Array:
	var n := OF.NA
	var hood := PackedFloat32Array()
	var lock := PackedFloat32Array()
	hood.resize(n)
	lock.resize(n)
	lock.fill(INF)
	if feet.is_empty():      # (no hood)
		hood.fill(1.0)
		return hood
	for i: int in feet:
		var f: Array = feet[i]
		if (f[0] as Vector3).y > 1.74:
			var b := OF._bin(f[0]).x
			hood[b] = maxf(hood[b], f[2])
	for mi: MeshInstance3D in hair:
		for s in mi.mesh.get_surface_count():
			for p: Vector3 in mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				if p.y < 1.72 or p.y > 1.9 or absf(p.x) > 0.24:
					continue
				var f: Array = body_t.foot(p)
				if (f[0] as Vector3).y > 1.74 and f[2] < 0.08:
					var b := OF._bin(f[0]).x
					lock[b] = minf(lock[b], f[2])
	var keep := PackedFloat32Array()
	keep.resize(n)
	for i in n:
		keep[i] = 1.0
		for d in range(-1, 2):
			var k := posmod(i + d, n)
			if hood[k] > HOOD_OFF + 0.002 and lock[k] < hood[k] + 0.003:
				keep[i] = minf(keep[i], clampf((lock[k] - 0.003 - HOOD_OFF) / (hood[k] - HOOD_OFF), 0.15, 1.0))
	for r in 2:
		var was := keep.duplicate()
		for i in n:
			keep[i] = (was[posmod(i - 1, n)] + was[i] * 2.0 + was[(i + 1) % n]) * 0.25
	return keep


static func _drawn_in(who: String, m: Mesh, pull: PackedFloat32Array, hair: Array) -> Mesh:
	var body_t = Table.of(who)
	body_t.need_torso()
	var out := ArrayMesh.new()
	var h := 0.004
	var ny := OF._ny()
	var near := OF._dilate(pull, ny, 2, 2)      # (0: nothing is drawn in thereabouts)
	for s in m.get_surface_count():
		var arr := m.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var nv: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var feet := _hood_feet(body_t, arr)
		var lined = arr[Mesh.ARRAY_TEX_UV2]
		var keep := _hood_room(body_t, v, feet, hair)
		for i in v.size():
			var p := v[i]
			if feet.has(i):
				# (a hood: its layers go in together, by what the cloth below them does, and it's pressed flat under a lock)
				var f: Array = feet[i]
				var fa := fposmod(atan2(f[0].x - OF.AXIS.x, f[0].z - OF.AXIS.y), TAU) / TAU * OF.NA - 0.5
				var a0 := int(floor(fa))
				var k := lerpf(keep[posmod(a0, OF.NA)], keep[posmod(a0 + 1, OF.NA)], fa - a0)
				var fn: Vector3 = f[1]
				# (its lining sinks out of sight there: pressed as flat as that, the two would show through each other)
				var sink := 0.005 * smoothstep(0.95, 0.6, k) if lined != null and absf(lined[i].y - LINING) < 0.0005 else 0.0
				v[i] = p - fn * (sink + maxf(f[2] - HOOD_OFF, 0.0) * (1.0 - k) + _depth(pull, fn, f[0] + fn * 0.008))
				if f[2] > HOOD_OFF:
					nv[i] = (nv[i] + fn * nv[i].dot(fn) * (1.0 / k - 1.0)).normalized()
				continue
			if p.y < 1.15 or p.y > 1.84 or absf(p.x) > 0.25:
				continue
			var bin := OF._bin(p)
			if near[bin.x * ny + mini(bin.y, ny - 1)] <= 0.0:
				continue
			var n: Vector3 = body_t.normal(p.y, atan2(p.z - Cut.AXIS_Z, p.x))
			var d := _depth(pull, n, p)
			var grad := Vector3(_depth(pull, n, p + Vector3(h, 0, 0)), _depth(pull, n, p + Vector3(0, h, 0)), _depth(pull, n, p + Vector3(0, 0, h))) - Vector3(d, d, d)
			if d <= 0.0 and grad == Vector3.ZERO:
				continue
			v[i] = p - n * d
			grad /= h
			nv[i] = (nv[i] + (grad - nv[i] * grad.dot(nv[i])).limit_length(0.8)).normalized()
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = nv
		out.add_surface_from_arrays(m.surface_get_primitive_type(s), arr, [], {}, m.surface_get_format(s) & (0xFFF << Mesh.ARRAY_FORMAT_CUSTOM_BASE))
		if m.surface_get_material(s) != null:
			out.surface_set_material(s, m.surface_get_material(s))
	return out


# A mesh's triangles as loose points, without a starter's tail.
static func _points(mi: MeshInstance3D, starter: bool) -> PackedVector3Array:
	var out := PackedVector3Array()
	for s in mi.mesh.get_surface_count():
		if mi.mesh.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
			continue
		var arr := mi.mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var custom = arr[Mesh.ARRAY_CUSTOM0]
		if arr[Mesh.ARRAY_INDEX] == null:
			out.append_array(v)
			continue
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		for i in idx:
			if starter and custom is PackedFloat32Array and custom.size() > i * 4 + 3 and absf(custom[i * 4 + 3] - TAIL_PART) < 0.5:
				continue
			out.append(v[i])
	return out


# The body's hips, painted as the top of these trouser legs is.
static func _hips(who: String, legs: MeshInstance3D) -> ArrayMesh:
	var arr := legs.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var top := -INF
	for p in v:
		if absf(p.x) > 0.05 and p.y < 1.25:
			top = maxf(top, p.y)
	var body_t = Table.of(who)
	body_t.need_hips()
	var h: Array = body_t.hips.surface_get_arrays(0)
	var hv: PackedVector3Array = h[Mesh.ARRAY_VERTEX]
	var hc: PackedColorArray = h[Mesh.ARRAY_COLOR]
	var h1: PackedVector2Array = h[Mesh.ARRAY_TEX_UV]
	var h2: PackedVector2Array = h[Mesh.ARRAY_TEX_UV2]
	var hp: PackedFloat32Array = h[Mesh.ARRAY_CUSTOM0]
	var near := []
	for i in v.size():
		if v[i].y > top - 0.2 and v[i].y < top + 0.001:
			near.append(i)
	var cl = arr[Mesh.ARRAY_COLOR]
	var u1 = arr[Mesh.ARRAY_TEX_UV]
	var u2 = arr[Mesh.ARRAY_TEX_UV2]
	var cu = arr[Mesh.ARRAY_CUSTOM0]
	for i in hv.size():
		var p := hv[i]
		p.y = minf(p.y, top - 0.03)
		var best := INF
		var bi := 0
		for k: int in near:
			var d := v[k].distance_squared_to(p)
			if d < best:
				best = d
				bi = k
		if cl is PackedColorArray:
			hc[i] = cl[bi]
		if u1 is PackedVector2Array:
			h1[i] = u1[bi]
		if u2 is PackedVector2Array:
			h2[i] = u2[bi]
		if cu is PackedFloat32Array:
			hp[i * 4 + 3] = cu[bi * 4 + 3]
	h[Mesh.ARRAY_COLOR] = hc
	h[Mesh.ARRAY_TEX_UV] = h1
	h[Mesh.ARRAY_TEX_UV2] = h2
	h[Mesh.ARRAY_CUSTOM0] = hp
	return Cut.packed(h)
