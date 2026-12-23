# Settles a basic top over whatever is under it (Dec 22, RL #5): a node a top adds beside its meshes, over_fit.gd's
# measuring (Friskers' apron) with these differences:
#   - a tail is not measured (it comes out through the cloth, as every demon's does), nor is a knob at one hip (a lantern, a
#     satchel: _no_knobs) something a shirt is pulled over; past MOST it gives up;
#   - most men's and women's trousers are legs only, their hips painted on their own upper. Under a basic top nothing would be
#     there, so where a lower has no hips this adds them: the body's own hips in the trousers' own material, each point
#     taking its paint from the nearest point at the top of the trouser legs;
#   - hair that lies on a chest or a back lies on the body's own skin: where a head's long hair would cut in and out of the
#     cloth, the cloth is drawn in under it as far as the body allows;
#     what is then still under the cloth (over the shoulders above all: a sleeve comes in over a woman's locks with her narrower
#     shoulders and as her arms hang) is lifted out over it, hair and all its thickness together (_over_cloth; a copy);
#   - a man's or woman's hands, neck and shins take the very skin colour the head's own shader was given (some heads pass it one
#     way, some another, and the same colour then shows lighter or darker: skin(), which a bottom uses too);
#   - a bottom's belt (its own mesh) is hidden where the upper worn over it covers it: a coat 8 mm off the hips has no room
#     for a buckle, and nobody would see it. A basic top never measures it;
#   - most uppers bring hips of their own, painted down to the crotch. Over a basic bottom they are inside its cloth when
#     standing, but a lifted knee opened them through the groin: those triangles are left out (a copy of the mesh, kept
#     per look; the shared one is never touched);
#   - another upper's coat or long shirt that hangs over a basic bottom is let out where the trousers would come through it
#     (_coats; a cropped jacket is none, whatever belt it brings along);
#   - what another set wears at the hip and a top hangs right over (a book, a pouch, a chain's links) is left out, as under a
#     shirt pulled over it (_no_links, _hip_props); a train that swings on the coat panels takes the hem along (_with_panels);
#   - it runs when every piece is on (characters.gd _build_tall calls fit_now, on the body builder's worker; a body put
#     together elsewhere is fitted as it enters the tree), so the piece itself changes nothing it did not add (the piece
#     cache). What it asks of the body's own shape comes from a table the piece carries (body_table.gd).
extends Node

const OF = preload("res://scripts/tall/over_fit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")
const Cut = preload("res://scripts/tall/basics/cut.gd")
const Table = preload("res://scripts/tall/basics/body_table.gd")
const HANG := 1.4
const MOST := 0.15
const TAIL_PART := 13.0          # (demon_body.gd's P_TAIL: the starters' tails are in one mesh with their legs)
const CYCLE_KEY := "#faf7fb"      # (skin_cycle.gd's KEY)
# Heads whose shader darkens its colour in blotches: how much of it a plain skin takes to go with them.
const TONE := {"Zombie": 0.74}
# Heads in a mask, whose own bare skin would be news: a tail in the leather of the rest of him; one of wood, in his bark.
const TAILS := {"Plague": "#2b2729", "Earth": "#5a4a38"}

@export var prefix := ""
@export var fits := false          # a top: its cloth is fitted too
@export var torso := PackedVector3Array()      # (the body's table, body_table.gd)
@export var rims := {}
@export var hips0: ArrayMesh = null

# Skirts that fly up behind with the leg in a sprint, further than a shirt does: how much more room its back leaves them.
# (Giving the shirt's back their weights instead tore it: two halves that go two ways.)
const FLY_UP := {"DeepLure_Bell": 0.022}
const PANELS := ["coat.fl", "coat.fr", "coat.bl", "coat.br"]      # (krampus.gd's CoatPanels: a train or a coat skirt swings on them)

const TUCK_Y := 1.42             # as high as a waistband comes (each body's own: jeans_top)
const TUCK_Y0 := 0.92
const TUCK_DY := 0.02

# Creatures' bare bodies, bulkier than the trousers are cut for: from the waistband down they are drawn in under the cloth.
const DRAW_IN := ["Frost_Upper", "Zombie_Upper", "Vixen_Body", "Imp_Body", "Earth_Upper", "VenomDemon_Body"]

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
		_coats(sk)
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
	var panels := PackedInt32Array()
	for n: String in PANELS:
		panels.append(sk.find_bone(n))
	var got: Array = _once(key, _work.bind(who, cloth, under, hair, float(sk.get_meta("tall_narrow", 0.0)), panels))
	if got[0] != null:
		cloth.mesh = got[0]
	_hip_props(sk, cloth.mesh)
	if got[1] != null:
		var mi := sk.get_node_or_null(prefix + "Hips") as MeshInstance3D
		if mi != null:
			mi.mesh = got[1]
			mi.material_override = (under[got[2]] as MeshInstance3D).material_override
			mi.visible = true
	for i: int in got[4]:
		(under[i] as MeshInstance3D).mesh = got[4][i]
	for i in hair.size():
		if got[3].has(i):
			(hair[i] as MeshInstance3D).mesh = got[3][i]


# Another upper's coat or long shirt over this bottom: most were cut for trousers thinner than these and hung a few mm off
# them, so the cloth came through in patches. Whatever hangs outside this bottom round the hips, or was meant to, is let out
# to clear it, low down a little more than at the waist (there the legs move under it).
func _coats(sk: Skeleton3D) -> void:
	var cl := sk.get_node_or_null(prefix + "Cloth") as MeshInstance3D
	if cl == null:
		return
	for n in sk.get_children():
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null or not mi.visible or mi.mesh.get_surface_count() == 0 or not mi.transform.is_equal_approx(Transform3D.IDENTITY):
			continue
		# (a high collar reaches as far up as a head's meshes do, but those don't come down here)
		var box := mi.mesh.get_aabb()
		if box.end.y < 1.3 or box.position.y > 1.28 or str(mi.name).to_lower().contains("tail") or str(mi.name).begins_with(prefix):
			continue
		var got: Array = _once("coat %d %d" % [cl.mesh.get_instance_id(), mi.mesh.get_instance_id()], _let_out.bind(str(sk.get_meta("hh_body", "man")), cl, mi))
		if got[0]:
			mi.set_meta("basics_coat", true)
		if got[1] != null:
			mi.mesh = got[1]


# [is it one, its mesh let out (null: it needs none)]
static func _let_out(who: String, cloth: MeshInstance3D, coat: MeshInstance3D) -> Array:
	var ny := OF._ny()
	var legs: PackedFloat32Array = _once("legs %d" % cloth.mesh.get_instance_id(), func() -> PackedFloat32Array: return OF._under_reach([cloth]))
	var out := OF._under_reach([coat])
	if _only_a_band(out):
		# (a cropped jacket with the belt of its own trousers in one mesh: the belt alone is no coat)
		var rest := _unbelted(who, coat.mesh)
		if rest != null:
			var tmp := MeshInstance3D.new()
			tmp.mesh = rest
			out = OF._under_reach([tmp])
			tmp.free()
	var near := 0
	var all := 0
	var gaps := []
	var hem := 0
	var hems := 0
	for a in OF.NA:
		var first := true
		for y in range(int((1.0 - OF.Y0) / OF.DY), int((1.3 - OF.Y0) / OF.DY)):
			var i := a * ny + y
			if out[i] > 0.0 and legs[i] > 0.0:
				all += 1
				near += int(out[i] > legs[i] - 0.003)
				if first and y < int((1.2 - OF.Y0) / OF.DY):
					hems += 1
					hem += int(out[i] > legs[i] - 0.003)
				first = false
				if y < int((1.2 - OF.Y0) / OF.DY):
					gaps.append(out[i] - legs[i])
	# (a vest or a tailcoat hangs clear at its hem and is tight at the waist)
	if all < 40 or (near < all * 0.6 and (hems < 12 or hem < hems * 0.8)):
		return [false, null]
	# (its own inside: what lies deeper than this in the trousers is something else, a shirt's tails or a lining nobody sees)
	var lo := PackedFloat32Array()
	lo.resize(out.size())
	lo.fill(INF)
	for s in coat.mesh.get_surface_count():
		for p: Vector3 in coat.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
			if p.y > 0.6 and p.y < 1.45 and absf(p.x) < 0.45:
				var b := OF._bin(p)
				var i := b.x * ny + b.y
				if OF._r(p) > out[i] - 0.007:
					lo[i] = minf(lo[i], OF._r(p))
	var need := PackedFloat32Array()
	need.resize(out.size())
	var any := false
	for a in OF.NA:
		for y in range(int((0.7 - OF.Y0) / OF.DY), int((1.42 - OF.Y0) / OF.DY)):
			var i := a * ny + y
			if out[i] > 0.0 and legs[i] > 0.0:
				var gap := lerpf(0.013, 0.005, smoothstep(1.1, 1.3, OF.Y0 + (y + 0.5) * OF.DY))
				need[i] = clampf(legs[i] + gap - minf(lo[i], out[i]), 0.0, 0.035)
				any = any or need[i] > 0.0005
	var m := coat.mesh
	if any:
		m = OF._pushed_mesh(m, OF._blur(OF._blur(OF._dilate(need, ny, 2, 2), ny, 1, 1), ny, 1, 1))
	gaps.sort()
	return [true, _with_legs(cloth.mesh, m) if not gaps.is_empty() and gaps[gaps.size() / 2] < TIGHT else (m if any else null)]


# Is there no more round the hips (a metre up to the waistband) than a band 10 cm high?
static func _only_a_band(out: PackedFloat32Array) -> bool:
	var ny := OF._ny()
	var tall := []
	for a in OF.NA:
		var k := 0
		for y in range(int((1.0 - OF.Y0) / OF.DY), int((1.3 - OF.Y0) / OF.DY)):
			k += int(out[a * ny + y] > 0.0)
		if k > 0:
			tall.append(k)
	tall.sort()
	return tall.size() >= 40 and tall[tall.size() / 2] <= 5


# A mesh without its belt round the hips (null: it has none).
static func _unbelted(who: String, m: Mesh) -> ArrayMesh:
	var c = Cut.of(who)
	var out := ArrayMesh.new()
	var cut := false
	for s in m.get_surface_count():
		var arr := m.surface_get_arrays(s)
		if m.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES or arr[Mesh.ARRAY_INDEX] == null:
			return null
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var loose := _hip_belts(arr[Mesh.ARRAY_VERTEX], idx, c)
		var keep := PackedInt32Array()
		for t in range(0, idx.size(), 3):
			if loose[idx[t]] == 1:
				cut = true
			else:
				keep.append_array([idx[t], idx[t + 1], idx[t + 2]])
		if keep.is_empty():
			continue
		var bare := []
		bare.resize(Mesh.ARRAY_MAX)
		bare[Mesh.ARRAY_VERTEX] = arr[Mesh.ARRAY_VERTEX]
		bare[Mesh.ARRAY_INDEX] = keep
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, bare)
	return out if cut else null


# The coat's cloth over the seat and the tops of the thighs goes where the trousers under it go (a leg stretched back in a
# sprint came out through it): one cut close to them takes their weights there; lower down it swings as it did. (A full coat
# stands clear of the legs, and part of it going with them put a crease in its skirt.)
const TIGHT := 0.018             # (how far off the trousers, as it was made)
const NEAR := 0.08

# (`y1`, `y0`: from where on down, and from where on wholly; a coat's lets go of them again lower down)
static func _with_legs(cloth: Mesh, coat: Mesh, y1 := 1.24, y0 := 1.12) -> Mesh:
	var la := cloth.surface_get_arrays(0)
	var lv: PackedVector3Array = la[Mesh.ARRAY_VERTEX]
	var lb: PackedInt32Array = la[Mesh.ARRAY_BONES]
	var lw: PackedFloat32Array = la[Mesh.ARRAY_WEIGHTS]
	var cells := {}
	for i in range(0, lv.size(), 4):
		if lv[i].y > 0.75 and lv[i].y < 1.28:
			var k := Vector3i((lv[i] / NEAR).floor())
			if not cells.has(k):
				cells[k] = PackedInt32Array()
			cells[k].append(i)
	var out := ArrayMesh.new()
	for s in coat.get_surface_count():
		var arr := coat.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		if arr[Mesh.ARRAY_BONES] is PackedInt32Array and arr[Mesh.ARRAY_BONES].size() == v.size() * 4:
			var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var ws: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			for i in v.size():
				var p := v[i]
				var t := smoothstep(y1, y0, p.y) * (smoothstep(0.9, 1.04, p.y) if y0 == 1.12 else 1.0)
				if t <= 0.0 or absf(p.x) > 0.4:
					continue
				var k := Vector3i((p / NEAR).floor())
				var sum := {}
				var all := 0.0
				for dx in range(-1, 2):
					for dy in range(-1, 2):
						for dz in range(-1, 2):
							for j: int in cells.get(k + Vector3i(dx, dy, dz), PackedInt32Array()):
								var d := p.distance_to(lv[j])
								if d >= NEAR:
									continue
								var w := (1.0 - d / NEAR) * (1.0 - d / NEAR)
								all += w
								for q in 4:
									if lw[j * 4 + q] > 0.0:
										sum[lb[j * 4 + q]] = float(sum.get(lb[j * 4 + q], 0.0)) + w * lw[j * 4 + q]
				t *= smoothstep(0.0, 1.0, all)      # (smooth from point to point: a hem and its lining move as one)
				if all <= 0.0 or t <= 0.0:
					continue
				var mix := {}
				for b: int in sum:
					mix[b] = float(sum[b]) / all * t
				for q in 4:
					if ws[i * 4 + q] > 0.0:
						mix[bones[i * 4 + q]] = float(mix.get(bones[i * 4 + q], 0.0)) + ws[i * 4 + q] * (1.0 - t)
				var ks := mix.keys()
				if ks.size() > 4:
					ks.sort_custom(func(a: int, b: int) -> bool: return mix[a] > mix[b])
				var full := 0.0
				for q in mini(ks.size(), 4):
					full += float(mix[ks[q]])
				for q in 4:
					bones[i * 4 + q] = ks[q] if q < ks.size() else 0
					ws[i * 4 + q] = float(mix[ks[q]]) / full if q < ks.size() else 0.0
			arr[Mesh.ARRAY_BONES] = bones
			arr[Mesh.ARRAY_WEIGHTS] = ws
		out.add_surface_from_arrays(coat.surface_get_primitive_type(s), arr, [], {}, coat.surface_get_format(s) & (0xFFF << Mesh.ARRAY_FORMAT_CUSTOM_BASE))
		if coat.surface_get_material(s) != null:
			out.surface_set_material(s, coat.surface_get_material(s))
	return out


# The other upper's own hips that lie inside this bottom's cloth, left out.
func _tuck(sk: Skeleton3D) -> void:
	var who := str(sk.get_meta("hh_body", "man"))
	var belt := sk.get_node_or_null(prefix + "Belt") as MeshInstance3D
	var bare := belt == null or belt.visible
	var over: Array = OF._meshes(sk, PackedStringArray(), prefix)[1]
	for n: String in DRAW_IN:
		# (spiked shoulders reach as high as a head: over_fit.gd passes such a body over)
		var mi := sk.get_node_or_null(n) as MeshInstance3D
		if mi != null and mi.mesh != null and not mi in over:
			over.append(mi)
	for mi: MeshInstance3D in over:
		var box := mi.mesh.get_aabb()
		if box.end.y < 1.5 or box.position.y > (1.3 if bare else 1.17) or mi.has_meta("basics_coat"):
			continue
		# (where our belt shows, one of the upper's own round the hips would be a second one below it; round a bottom that has
		# none it would stand off like a hoop: it was made for other trousers)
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
	var up := _joined(v, idx)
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
		ok[r] = b.position.y > 1.06 and b.end.y < c.jeans_top - 0.012 and maxf(absf(b.position.x), absf(b.end.x)) < most + 0.04
		round = round or (ok[r] and b.size.x > 0.25 and b.size.z > 0.16 and b.size.y < 0.1)
	if round:
		for i in v.size():
			out[i] = int(ok[_root(up, i)])
	return out


# Which points hang together, by triangles and by lying in one place: each one's way to its piece's first point (_root).
static func _joined(v: PackedVector3Array, idx: PackedInt32Array) -> PackedInt32Array:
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
	return up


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
	var all: Array = OF._meshes(sk, PackedStringArray(), prefix)[1]
	for n in sk.get_children():
		if n.has_meta("basics_coat") and not n in all:
			all.append(n)
	for mi: MeshInstance3D in all:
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
	var tail = null
	for k: String in TAILS:
		if head.begins_with(k):
			tail = Color(TAILS[k])
	if not (want is Color or want is Vector3):
		want = null
	for mi: MeshInstance3D in mine:
		# (a skin whose colour moves is driven from outside, skin_cycle.gd: left alone)
		var now = (mi.material_override as ShaderMaterial).get_shader_parameter("skin_col")
		if now is Color and (now as Color).is_equal_approx(Color(CYCLE_KEY)):
			continue
		var col = tail if tail != null and str(mi.name).ends_with("Tail") else want
		if col != null:
			mi.material_override = Cut.skin_mat_of(str(mi.get_meta("basics_skin")), col)


# Marks the heights (2 cm each, from 1 m up: before him 1.., behind him -1..) at which this triangle lies over his middle line.
# Often a column of points stands right on the line, so touching it will do; trouser legs alone only touch between the thighs.
static func _hip_rows(rows: Dictionary, a: Vector3, b: Vector3, c: Vector3) -> void:
	var x0 := minf(a.x, minf(b.x, c.x))
	var x1 := maxf(a.x, maxf(b.x, c.x))
	if x0 < 0.0005 and x1 > -0.0005 and x1 - x0 > 0.004:
		var side := 1 if a.z > Cut.AXIS_Z else -1
		for k in range(maxi(int((minf(a.y, minf(b.y, c.y)) - 1.0) / 0.02), 0), mini(int((maxf(a.y, maxf(b.y, c.y)) - 1.0) / 0.02), 8) + 1):
			rows[side * (k + 1)] = true


static func _work(who: String, cloth: MeshInstance3D, under: Array, hair: Array, narrow: float, panels: PackedInt32Array) -> Array:
	var tmp := []
	var most := 0
	var at := -1
	var rows := {}
	for i in under.size():
		var pts := _points(under[i], who == "demon_starter")
		var legs := 0
		for t in range(0, pts.size(), 3):
			var p: Vector3 = (pts[t] + pts[t + 1] + pts[t + 2]) / 3.0
			if p.y > 0.94 and p.y < 1.2:
				if absf(p.x) > 0.05 and Vector2(p.x, p.z).length() < 0.26:
					legs += 1
			# (what comes to his middle line there, before and behind: _hip_rows)
			if p.y > 1.0 and p.y < 1.18 and absf(p.z - Cut.AXIS_Z) > 0.05:
				_hip_rows(rows, pts[t], pts[t + 1], pts[t + 2])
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
	# (hips, or a skirt, close his middle all the way down, before and behind; an apron or a coat's back only one of them)
	var middle := rows.keys().filter(func(k: int) -> bool: return k > 0).size() >= 6 and rows.keys().filter(func(k: int) -> bool: return k < 0).size() >= 6
	var out := [null, null, at, {}, {}]
	var inner := OF._inner([cloth])
	var want := OF._wanted(inner, HANG)
	var reach := OF._under_reach(tmp, want)
	var level := _no_knobs(reach)
	var knobs := false
	for i in reach.size():
		knobs = knobs or reach[i] > level[i] + 0.004
	if not middle and at >= 0:
		# (the hips added below count too, just cleared: in front they came through a hem's second layer)
		var body_t = Table.of(who)
		body_t.need_hips()
		var hips := MeshInstance3D.new()
		hips.mesh = body_t.hips
		var more := OF._under_reach([hips], want)
		hips.free()
		for i in level.size():
			if more[i] > 0.0:
				level[i] = maxf(level[i], more[i] - OF.MARGIN + 0.005)
	for mi: MeshInstance3D in under:
		if FLY_UP.has(str(mi.name)):
			var ny := OF._ny()
			for a in OF.NA:
				var room := float(FLY_UP[str(mi.name)]) * smoothstep(0.1, 0.8, -cos(TAU * (a + 0.5) / OF.NA))
				for y in ny:
					if level[a * ny + y] > 0.0:
						level[a * ny + y] += room * smoothstep(1.34, 1.2, OF.Y0 + (y + 0.5) * OF.DY)
	var g := OF._push([cloth], level, HANG, OF.MARGIN, inner)
	for mi: MeshInstance3D in tmp:
		mi.free()
	for i in g.size():
		g[i] = minf(g[i], MOST)
	if not g.is_empty():
		out[0] = OF._pushed_mesh(cloth.mesh, g)
	for i in under.size():
		var m := _with_panels(under[i], out[0] if out[0] != null else cloth.mesh, panels)
		if m != null:
			out[0] = m
	if knobs:
		var hang := _hang_of(out[0] if out[0] != null else cloth.mesh)
		for i in under.size():
			var m := _no_links((under[i] as MeshInstance3D).mesh, hang)
			if m != null:
				out[4][i] = m
	var pull := _under_hair(who, cloth, hair)
	if not pull.is_empty():
		out[0] = _drawn_in(who, out[0] if out[0] != null else cloth.mesh, pull, hair)
	if not middle and at >= 0:
		out[1] = _hips(who, under[at])
	out[3] = _over_cloth(out[0] if out[0] != null else cloth.mesh, hair, narrow)
	return out


# A train or a skirt that swings on the coat panels' bones lifts off the hips in a sprint and came out through the hem over it:
# the hem goes with it, as far as what lies under it there does. (null: nothing here swings)
static func _with_panels(mi: MeshInstance3D, cloth: Mesh, panels: PackedInt32Array) -> Mesh:
	var under := mi.mesh
	var hem := cloth.get_aabb().position.y
	if hem < 0.75 or hem > 1.28:
		return null
	if panels[0] < 0:
		return null
	var ua := under.surface_get_arrays(0)
	if not (ua[Mesh.ARRAY_BONES] is PackedInt32Array):
		return null
	var uv: PackedVector3Array = ua[Mesh.ARRAY_VERTEX]
	var ub: PackedInt32Array = ua[Mesh.ARRAY_BONES]
	var uw: PackedFloat32Array = ua[Mesh.ARRAY_WEIGHTS]
	if ub.size() != uv.size() * 4:
		return null
	var swings := false
	for i in range(0, uv.size(), 3):
		if uv[i].y > hem - 0.02 and uv[i].y < hem + 0.1:
			for q in 4:
				swings = swings or (uw[i * 4 + q] > 0.1 and panels.has(ub[i * 4 + q]))
		if swings:
			break
	return _with_legs(under, cloth, hem + 0.16, hem + 0.02) if swings else null


# How low a top's cloth hangs at each angle (0..NA) and, after that, how far out it reaches (over_fit.gd's bins).
static func _hang_of(cloth: Mesh) -> Array:
	var ny := OF._ny()
	var low := PackedFloat32Array()
	low.resize(OF.NA)
	low.fill(INF)
	var mi := MeshInstance3D.new()
	mi.mesh = cloth
	var reach := OF._under_reach([mi])
	mi.free()
	for a in OF.NA:
		for y in range(ny - 1, -1, -1):
			if reach[a * ny + y] > 0.0:
				low[a] = OF.Y0 + y * OF.DY
	return [low, reach]


# Does this box (a prop at the hip) hang wholly behind the cloth or through it, clear above its hem?
static func _behind(b: AABB, hang: Array, clear: float) -> bool:
	if b.position.y < 0.9 or b.position.y > 1.35 or b.end.y > 1.6:
		return false
	var bin := OF._bin(b.get_center())
	return b.position.y > hang[0][bin.x] + 0.005 and OF._r(b.get_center()) < hang[1][bin.x * OF._ny() + mini(bin.y, OF._ny() - 1)] + clear


# What is worn at the hip under a top (a pouch, a chain's links) and comes out through its cloth, wholly above the hem: left
# out, as under a shirt pulled over it. Of what hangs down below the hem only the chain above it goes. (null: there is none)
static func _no_links(m: Mesh, hang: Array) -> ArrayMesh:
	var ny := OF._ny()
	var out := ArrayMesh.new()
	var cut := false
	for s in m.get_surface_count():
		var arr := m.surface_get_arrays(s)
		if m.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES or arr[Mesh.ARRAY_INDEX] == null:
			return null
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var up := _joined(v, idx)
		var boxes := {}
		var out_of := {}      # (which pieces come out through the cloth)
		for i in v.size():
			var r := _root(up, i)
			boxes[r] = (boxes[r] as AABB).expand(v[i]) if boxes.has(r) else AABB(v[i], Vector3.ZERO)
			if v[i].y > 0.95 and v[i].y < 1.4 and absf(v[i].x) < 0.4:
				var bin := OF._bin(v[i])
				if OF._r(v[i]) > hang[1][bin.x * ny + bin.y] - 0.002:
					out_of[r] = true
		# (pieces that touch are one thing: a pouch, its flap and its stud)
		var small := boxes.keys().filter(func(r: int) -> bool:
			var b: AABB = boxes[r]
			return b.position.y > 0.6 and b.end.y > 0.95 and b.position.y < 1.4 and maxf(b.size.x, b.size.z) < 0.2)
		var one := {}
		for r: int in small:
			one[r] = r
		if small.size() <= 250:
			for i in small.size():
				for j in i:
					if one[small[i]] != one[small[j]] and (boxes[small[i]] as AABB).grow(0.002).intersects(boxes[small[j]]):
						var from: int = one[small[i]]
						for r: int in small:
							if one[r] == from:
								one[r] = one[small[j]]
		var things := {}
		var shows := {}
		for r: int in small:
			things[one[r]] = (things[one[r]] as AABB).merge(boxes[r]) if things.has(one[r]) else boxes[r]
			if out_of.has(r):
				shows[one[r]] = true
		var gone := {}
		for r: int in small:
			var t: AABB = things[one[r]]
			if (shows.has(one[r]) and maxf(t.size.x, t.size.z) < 0.24 and _behind(t, hang, 0.05)) \
					or ((boxes[r] as AABB).get_longest_axis_size() < 0.03 and _behind(boxes[r], hang, 0.02)):
				gone[r] = true
		var keep := PackedInt32Array()
		if not gone.is_empty():
			for t in range(0, idx.size(), 3):
				if gone.has(_root(up, idx[t])):
					cut = true
				else:
					keep.append_array([idx[t], idx[t + 1], idx[t + 2]])
			if keep.is_empty():
				return null
			arr[Mesh.ARRAY_INDEX] = keep
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, m.surface_get_format(s) & (0xFFF << Mesh.ARRAY_FORMAT_CUSTOM_BASE))
		if m.surface_get_material(s) != null:
			out.surface_set_material(s, m.surface_get_material(s))
	return out if cut else null


# Rigid things hung on the hips by a bone of their own (tall_kit.gd's hang: a book, a little pumpkin, built in model space):
# hidden where the top hangs over all of them.
func _hip_props(sk: Skeleton3D, cloth: Mesh) -> void:
	for n in sk.get_children():
		var att := n as BoneAttachment3D
		if att == null or att.bone_name != "hips" or att.get_child_count() == 0:
			continue
		var mi := att.get_child(0) as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var hang: Array = _once("hang %d" % cloth.get_instance_id(), _hang_of.bind(cloth))
		if _behind(mi.mesh.get_aabb(), hang, 0.06):
			att.visible = false


# What sticks out alone at one place round the hips (a lantern on its hook, a satchel) counts for a little of it only: the
# shirt hangs behind it, not over it.
static func _no_knobs(reach: PackedFloat32Array) -> PackedFloat32Array:
	var ny := OF._ny()
	var wide := reach.duplicate()
	for take_max in [false, true]:
		var was := wide.duplicate()
		for a in OF.NA:
			for y in ny:
				var m := was[a * ny + y]
				for d in range(-2, 3):
					var r := was[posmod(a + d, OF.NA) * ny + y]
					m = maxf(m, r) if take_max else minf(m, r)
				wide[a * ny + y] = m
	var out := reach.duplicate()
	for i in out.size():
		if wide[i] > 0.0:
			out[i] = minf(out[i], wide[i] + 0.02)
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


# Long hair over a top, measured round the shoulders' own line: across by x, and along by the way over the chest, round the
# shoulder's top and down the back (a sheet wrapped round a bar at LIFT_Y); how far out is how far from that bar or from the
# flat sheet under it. So a chest, a shoulder and an arm's root are one surface with no edge on it.
const LIFT_Y := 1.74
const LIFT_R := 0.1              # (the bar's round, unrolled at this radius)
const LIFT_D := 0.012            # a cell
const LIFT_NU := 44
const LIFT_NV := 112
const LIFT_DOWN := 0.5           # how far below the bar it's measured, before and behind
const LIFT_MOST := 0.055
const LIFT_GAP := 0.006
# An arm hanging at her side, turned about its joint (her left's; the right one mirrored): her sleeve as it is worn.
const ARM_DOWN := Basis(Vector3(0.3219, -0.881, -0.3447), Vector3(0.9316, 0.2343, 0.2675), Vector3(-0.1538, -0.4095, 0.8965))
const ARM_JOINT := Vector3(0.2544, 1.8213, 0.0)
# A head's hair, by its mesh's name (its skin, neck and hats stay where they are).
const HAIR := ["fall", "hair", "ribbon", "lock", "braid", "pony"]


# [how far across, how far along (both in cells), how far out]
static func _wrap(p: Vector3) -> Vector3:
	var z := p.z - Cut.AXIS_Z
	var u := p.x / LIFT_D + LIFT_NU * 0.5
	if p.y >= LIFT_Y:
		return Vector3(u, (LIFT_DOWN + LIFT_R * atan2(p.y - LIFT_Y, z)) / LIFT_D, Vector2(z, p.y - LIFT_Y).length())
	if z >= 0.0:
		return Vector3(u, (LIFT_DOWN + p.y - LIFT_Y) / LIFT_D, z)
	return Vector3(u, (LIFT_DOWN + LIFT_R * PI + LIFT_Y - p.y) / LIFT_D, -z)


# The hair's meshes that would still be under the cloth, lifted out over it: index in `hair` -> its mesh.
static func _over_cloth(cloth: Mesh, hair: Array, narrow: float) -> Dictionary:
	var out := {}
	var n := LIFT_NU * LIFT_NV
	var lo := PackedFloat32Array()        # (the hair's own depth per cell)
	var hi := PackedFloat32Array()
	lo.resize(n)
	lo.fill(INF)
	hi.resize(n)
	hi.fill(-1.0)
	var mine := []
	for i in hair.size():
		var nm := str(hair[i].name).to_lower()
		if not HAIR.any(func(h: String) -> bool: return nm.contains(h)):
			continue
		var pts := _points(hair[i], false)
		var used := false
		for t in range(0, pts.size(), 3):
			var a := pts[t]
			var b := pts[t + 1]
			var c := pts[t + 2]
			if minf(a.y, minf(b.y, c.y)) > 1.93 or a.y < 1.25 or absf(a.x) > 0.25:
				continue
			for p: Vector3 in [a, b, c, (a + b + c) / 3.0]:
				var w := _wrap(p)
				var u := int(w.x)
				var v := int(w.y)
				if u < 0 or u >= LIFT_NU or v < 0 or v >= LIFT_NV:
					continue
				var k := v * LIFT_NU + u
				lo[k] = minf(lo[k], w.z)
				hi[k] = maxf(hi[k], w.z)
				used = true
		if used:
			mine.append(i)
	if mine.is_empty():
		return out
	var over := _worn_reach(cloth, narrow, hi)
	var need := PackedFloat32Array()
	need.resize(n)
	var any := false
	for k in n:
		if hi[k] >= 0.0 and over[k] >= 0.0:
			# (a thick lock needn't be clear of the cloth all through)
			need[k] = clampf(over[k] + LIFT_GAP - maxf(lo[k], hi[k] - 0.012), 0.0, LIFT_MOST)
			any = any or need[k] > 0.0005
	if not any:
		return out
	need = _smooth(_smooth(_smooth(need, 2, true), 2, false), 1, false)
	for i: int in mine:
		var m: Mesh = hair[i].mesh
		var done := ArrayMesh.new()
		var moved := false
		for s in m.get_surface_count():
			var arr := m.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var nv = arr[Mesh.ARRAY_NORMAL]
			for j in v.size():
				var p := v[j]
				if p.y > 1.97 or p.y < 1.22 or absf(p.x) > 0.26:
					continue
				var d := _lift(need, p)
				if d <= 0.0:
					continue
				var w := Vector3(0.0, maxf(p.y - LIFT_Y, 0.0), p.z - Cut.AXIS_Z).normalized()
				v[j] = p + w * d
				moved = true
				if nv is PackedVector3Array:
					var h := 0.004
					var grad := Vector3(_lift(need, p + Vector3(h, 0, 0)) - d, _lift(need, p + Vector3(0, h, 0)) - d, _lift(need, p + Vector3(0, 0, h)) - d) / h
					nv[j] = (nv[j] - (grad * nv[j].dot(w)).limit_length(0.7)).normalized()
			arr[Mesh.ARRAY_VERTEX] = v
			arr[Mesh.ARRAY_NORMAL] = nv
			done.add_surface_from_arrays(m.surface_get_primitive_type(s), arr, [], {}, m.surface_get_format(s) & (0xFFF << Mesh.ARRAY_FORMAT_CUSTOM_BASE))
			if m.surface_get_material(s) != null:
				done.surface_set_material(s, m.surface_get_material(s))
		if moved:
			out[i] = done
	return out


static func _lift(need: PackedFloat32Array, p: Vector3) -> float:
	var w := _wrap(p)
	var u := clampf(w.x - 0.5, 0.0, LIFT_NU - 1.001)
	var v := clampf(w.y - 0.5, 0.0, LIFT_NV - 1.001)
	var k := int(v) * LIFT_NU + int(u)
	var tu := u - int(u)
	return lerpf(lerpf(need[k], need[k + 1], tu), lerpf(need[k + LIFT_NU], need[k + LIFT_NU + 1], tu), v - int(v)) * smoothstep(1.97, 1.92, p.y)


# How far out the cloth comes per cell as it's worn, near where hair is (`hair`: per cell, -1 for none).
static func _worn_reach(cloth: Mesh, narrow: float, hair: PackedFloat32Array) -> PackedFloat32Array:
	var near := _smooth(hair, 2, true)
	var out := PackedFloat32Array()
	out.resize(near.size())
	out.fill(-1.0)
	var arms := []
	for s: float in [1.0, -1.0]:
		var r := ARM_DOWN if s > 0.0 else Basis(ARM_DOWN.x * Vector3(1, -1, -1), ARM_DOWN.y * Vector3(-1, 1, 1), ARM_DOWN.z * Vector3(-1, 1, 1))
		var j := ARM_JOINT * Vector3(s, 1, 1)
		arms.append(Transform3D(r, j - r * j - Vector3(narrow * s, 0, 0)))
	var al := K.bone_index("upperarm.l")
	var ar := K.bone_index("upperarm.r")
	for s in cloth.get_surface_count():
		var arr := cloth.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var bones = arr[Mesh.ARRAY_BONES]
		var ws = arr[Mesh.ARRAY_WEIGHTS]
		var ok := PackedByteArray()
		ok.resize(v.size())
		for i in v.size():
			var p := v[i]
			if p.y < 1.22 or absf(p.x) > 0.36:
				continue
			var arm := 0.0
			if bones is PackedInt32Array and absf(p.x) > 0.09:
				var side := 0 if p.x > 0.0 else 1
				for k in 4:
					if bones[i * 4 + k] == (al if side == 0 else ar):
						arm = ws[i * 4 + k]
				if arm > 0.0:
					p = p.lerp((arms[side] as Transform3D) * p, arm)
					v[i] = p
			# (down her back, hair past the shoulder's round goes in behind the arm, it doesn't lie on it)
			ok[i] = int(arm < 0.6 or absf(p.x) < (0.24 if p.z > 0.0 else 0.2))
		for t in range(0, idx.size(), 3):
			if ok[idx[t]] + ok[idx[t + 1]] + ok[idx[t + 2]] < 3:
				continue
			var a := v[idx[t]]
			var b := v[idx[t + 1]]
			var c := v[idx[t + 2]]
			var w := _wrap((a + b + c) / 3.0)
			var u0 := int(w.x)
			var v0 := int(w.y)
			if u0 < 0 or u0 >= LIFT_NU or v0 < 0 or v0 >= LIFT_NV or near[v0 * LIFT_NU + u0] < 0.0:
				continue
			for p: Vector3 in [a, b, c, (a + b) * 0.5, (b + c) * 0.5, (c + a) * 0.5]:
				var q := _wrap(p)
				var u := int(q.x)
				var y := int(q.y)
				if u >= 0 and u < LIFT_NU and y >= 0 and y < LIFT_NV:
					out[y * LIFT_NU + u] = maxf(out[y * LIFT_NU + u], q.z)
			out[v0 * LIFT_NU + u0] = maxf(out[v0 * LIFT_NU + u0], w.z)
	return out


# A box filter over the cells, both ways: the most in it, or the mean.
static func _smooth(g: PackedFloat32Array, r: int, take_max: bool) -> PackedFloat32Array:
	for way in 2:
		var out := PackedFloat32Array()
		out.resize(g.size())
		for v in LIFT_NV:
			for u in LIFT_NU:
				var m := -1.0 if take_max else 0.0
				for d in range(-r, r + 1):
					var x := g[v * LIFT_NU + clampi(u + d, 0, LIFT_NU - 1)] if way == 0 else g[clampi(v + d, 0, LIFT_NV - 1) * LIFT_NU + u]
					m = maxf(m, x) if take_max else m + x
				out[v * LIFT_NU + u] = m if take_max else m / (2 * r + 1)
		g = out
	return g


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
