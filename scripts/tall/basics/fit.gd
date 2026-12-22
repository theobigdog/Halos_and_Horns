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
#   - it runs when the whole body is in the tree, so the piece itself changes nothing it did not add (the piece cache).
extends Node

const OF = preload("res://scripts/tall/over_fit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")
const Cut = preload("res://scripts/tall/basics/cut.gd")
const HANG := 1.4
const MOST := 0.1
const TAIL_PART := 13.0          # (demon_body.gd's P_TAIL: the starters' tails are in one mesh with their legs)
const CYCLE_KEY := "#faf7fb"      # (skin_cycle.gd's KEY)
# Heads whose shader darkens its colour in blotches: how much of it a plain skin takes to go with them.
const TONE := {"Zombie": 0.74}

@export var prefix := ""
@export var fits := false          # a top: its cloth is fitted too

static var _cache := {}

var _done := false


# top: fit the cloth too (a bottom only matches its skin).
static func attach(sk: Skeleton3D, own_prefix: String, top := true) -> void:
	var f := new()
	f.name = own_prefix + "Fit"
	f.prefix = own_prefix
	f.fits = top
	if not top:
		sk.add_child(f)
		return
	# (the hips it may need: filled in later, when the lower is known)
	var h := K.put(sk, own_prefix + "Hips", ArrayMesh.new(), null)
	h.visible = false
	sk.add_child(f)


func _ready() -> void:
	var sk := get_parent() as Skeleton3D
	if sk == null or not OF.enabled or _done:
		return
	_done = true
	_skin(sk)
	if not fits:
		return
	var ms := OF._meshes(sk, PackedStringArray([prefix + "Cloth"]), prefix)
	if ms[0].is_empty():
		return
	var cloth: MeshInstance3D = ms[0][0]
	var under := []
	for mi: MeshInstance3D in ms[1]:
		if not str(mi.name).to_lower().contains("tail"):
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
	if not _cache.has(key):
		_cache[key] = _work(who, cloth, under, hair)
	var got: Array = _cache[key]
	if got[0] != null:
		cloth.mesh = got[0]
	if got[1] != null:
		var mi := sk.get_node_or_null(prefix + "Hips") as MeshInstance3D
		if mi != null:
			mi.mesh = got[1]
			mi.material_override = (under[got[2]] as MeshInstance3D).material_override
			mi.visible = true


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
	var pull := _under_hair(who, cloth, hair)
	if not pull.is_empty():
		if g.is_empty():
			g.resize(pull.size())
		for i in g.size():
			g[i] -= pull[i]
	if not g.is_empty():
		out[0] = OF._pushed_mesh(cloth.mesh, g)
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
	var c = Cut.of(who)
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
			var s: PackedFloat32Array = c.slice(yy)[0]
			var body := s[int(th / TAU * Cut.NTH) % Cut.NTH]
			room[i] = maxf(lo[i] - body - 0.0045, 0.0)
			if near[i] < INF and hi[i] > near[i] - 0.003:
				need[i] = minf(hi[i] - near[i] + 0.003, room[i])
				any = any or need[i] > 0.0
	if not any:
		return PackedFloat32Array()
	need = OF._blur(OF._dilate(need, ny, 2, 2), ny, 1, 1)
	for i in n:
		need[i] = minf(need[i], room[i])
	return OF._blur(need, ny, 1, 1)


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
	var c = Cut.of(who)
	var b := K.Bag.new()
	b.use(c.rule())
	b.group()
	c.hips(b, 0.0035, 1.36, 40)
	var near := []
	for i in v.size():
		if v[i].y > top - 0.2 and v[i].y < top + 0.001:
			near.append(i)
	var cl = arr[Mesh.ARRAY_COLOR]
	var u1 = arr[Mesh.ARRAY_TEX_UV]
	var u2 = arr[Mesh.ARRAY_TEX_UV2]
	var cu = arr[Mesh.ARRAY_CUSTOM0]
	for i in b.v.size():
		var p: Vector3 = b.v[i]
		p.y = minf(p.y, top - 0.03)
		var best := INF
		var bi := 0
		for k: int in near:
			var d := v[k].distance_squared_to(p)
			if d < best:
				best = d
				bi = k
		if cl is PackedColorArray:
			b.col[i] = cl[bi]
		if u1 is PackedVector2Array:
			b.uv[i] = u1[bi]
		if u2 is PackedVector2Array:
			b.uv2[i] = u2[bi]
		if cu is PackedFloat32Array:
			b.part[i] = cu[bi * 4 + 3]
	return b.commit()
