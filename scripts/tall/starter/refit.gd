# The starter sets on the men's and the women's body (Ted, Dec 31: "Novice skins on both teams need to be interchangeable with the
# better skins"). They are built on a slim body of their own (angel_body.gd, demon_body.gd) and keep it among themselves. Worn with a
# piece of a man's or a woman's (Characters.worn_body, the skeleton's meta "hh_body") each of their pieces is moved onto that body
# here: every point goes as far, and the same way, as the skin under it is from the one body to the other, so cloth stays as far off
# the body as it was, and a neck, a waist or a wrist meets what it is worn with. What is rigid, and the weights, stay as they were.
#   Refit.wanted(script, sk)          does this piece have to be moved for the body this skeleton gets?
#   Refit.settle(nodes, sk)           moves what the piece just put on (new meshes: a set's own are shared)
#   Refit.shift(kind, body, p)        how far the skin at p goes (wings: characters.gd)
#   Refit.finish(sk, upper, lower)    once all of it is on: hips, for a lower that leaves those to its own upper
extends RefCounted

const Cut = preload("res://scripts/tall/basics/cut.gd")
const V := 1                     # goes into the piece cache's key: count up after changing anything here
const ROUND := 72                # directions round a limb or the torso
const DY := 0.02
const TORSO := Vector2(1.06, 1.9)
const ARM := Vector2(0.16, 0.96)
const LEG := Vector2(0.06, 1.2)
const BODIES := ["man", "woman"]

static var _tables := {}
static var _lock := Mutex.new()


# "angel_starter", "demon_starter" or "": whose body a script's pieces are made on.
static func made_on(s: Script) -> String:
	if not s.resource_path.contains("/tall/starter/"):
		return ""
	return "demon_starter" if s.resource_path.get_file().begins_with("demon") else "angel_starter"


static func wanted(s: Script, sk: Skeleton3D) -> bool:
	return str(sk.get_meta("hh_body", "")) in BODIES and made_on(s) != ""


static func settle(s: Script, nodes: Array, sk: Skeleton3D) -> void:
	var t := _table(made_on(s), str(sk.get_meta("hh_body")))
	sk.set_meta("starter_nodes", sk.get_meta("starter_nodes", []) + nodes.map(func(n): return n.name))   # (for finish)
	for n: Node in nodes:
		if n is MeshInstance3D and n.mesh != null:
			n.mesh = _moved(t, n.mesh)
		elif n is BoneAttachment3D:   # (something rigid on a bone: all of it goes as the skin under its middle does)
			for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
				mi.mesh = _moved(t, mi.mesh, true)


static func shift(from: String, to: String, p: Vector3) -> Vector3:
	return _shift(_table(from, to), p)


static func _moved(t: Dictionary, mesh: Mesh, rigid := false) -> ArrayMesh:
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		if rigid:
			var all := _shift(t, mesh.get_aabb().get_center())
			for i in v.size():
				v[i] += all
		else:
			for i in v.size():
				v[i] += _shift(t, v[i])
		arr[Mesh.ARRAY_VERTEX] = v
		# (the flags that say what the custom channels hold, as they were)
		var flags: int = (mesh as ArrayMesh).surface_get_format(s) & ~((1 << Mesh.ARRAY_FORMAT_CUSTOM_BASE) - 1)
		out.add_surface_from_arrays(mesh.surface_get_primitive_type(s), arr, [], {}, flags & ~Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		out.surface_set_material(s, mesh.surface_get_material(s))
	return out


# How far the body's skin nearest to p moves: the torso's by height and direction, an arm's by how far out, a leg's by height; eased into
# each other where the arms and legs come out of it. Above the neck everything goes along as the neck's middle does.
static func _shift(t: Dictionary, p: Vector3) -> Vector3:
	var ax := absf(p.x)
	var arm := smoothstep(0.17, 0.26, ax) * smoothstep(1.48, 1.58, p.y) * smoothstep(1.98, 1.9, p.y)
	var leg := smoothstep(1.17, 1.07, p.y) * (1.0 - arm)
	var trunk := 1.0 - arm - leg
	var out := Vector3.ZERO
	if arm > 0.0:
		out += arm * _read(t["arm.l" if p.x > 0.0 else "arm.r"], (ax - ARM.x) / DY, p, true, 1)
	if leg > 0.0:
		var left := smoothstep(-0.06, 0.06, p.x)
		if left > 0.0:
			out += leg * left * _read(t["leg.l"], (p.y - LEG.x) / DY, p, false, -1)
		if left < 1.0:
			out += leg * (1.0 - left) * _read(t["leg.r"], (p.y - LEG.x) / DY, p, false, -1)
	if trunk > 0.0:
		var d := Vector3.ZERO
		var up := smoothstep(1.84, 1.88, p.y)
		if up < 1.0:
			d += (1.0 - up) * _read(t["torso"], (p.y - TORSO.x) / DY, p, false)
		if up > 0.0:
			d += up * _neck(t, p)
		out += trunk * d
	return out


static func _neck(t: Dictionary, p: Vector3) -> Vector3:
	var i := clampf((p.y - 1.84) / DY, 0.0, float(t["neck"].size()) - 1.001)
	var n: Vector3 = (t["neck"][int(i)] as Vector3).lerp(t["neck"][int(i) + 1], i - floorf(i))   # [grows by, its middle before, moves by]
	var off := Vector3(p.x, 0.0, p.z - n.y)
	var l := off.length()
	# (only what lies on the neck grows with it: not the jaw, and less the further off)
	var grow := n.x * smoothstep(2.0, 1.92, p.y) * smoothstep(0.16, 0.1, l)
	return Vector3(0.0, 0.0, n.z) + (off / l * grow if l > 1e-5 else Vector3.ZERO)


# rows: [[the middle there, [the way the skin goes, in ROUND directions], the mean of those]]. `end`: 1 a hand comes after the last, -1 a
# foot before the first: those go along whole.
static func _read(rows: Array, at: float, p: Vector3, along_x: bool, end := 0) -> Vector3:
	var i := clampf(at, 0.0, rows.size() - 1.001)
	var k := int(i)
	var a := _row(rows[k], p, along_x)
	var b := _row(rows[k + 1], p, along_x)
	var d := a.lerp(b, i - k)
	if end == 0:
		return d
	var past := smoothstep(rows.size() - 6.0, rows.size() - 1.0, at) if end > 0 else smoothstep(4.0, 0.0, at)
	return d.lerp((rows[k][2] as Vector3).lerp(rows[k + 1][2], i - k), past)


static func _row(row: Array, p: Vector3, along_x: bool) -> Vector3:
	var c: Vector3 = row[0]
	var g := (atan2(p.z - c.z, p.y - c.y) if along_x else atan2(p.z - c.z, p.x - c.x)) / TAU * ROUND
	g = fposmod(g, ROUND)
	var j := int(g) % ROUND
	return (row[1][j] as Vector3).lerp(row[1][(j + 1) % ROUND], g - floorf(g))


static func _table(from: String, to: String) -> Dictionary:
	_lock.lock()
	var key := from + ">" + to
	if not _tables.has(key):
		_tables[key] = _make(Cut.of(from), Cut.of(to))
	var t: Dictionary = _tables[key]
	_lock.unlock()
	return t


static func _make(a: RefCounted, b: RefCounted) -> Dictionary:
	var t := {"torso": [], "arm.l": [], "arm.r": [], "leg.l": [], "leg.r": [], "neck": []}
	for i in int(round((TORSO.y - TORSO.x) / DY)) + 1:
		var y := TORSO.x + i * DY
		t["torso"].append(_ring(func(u: float) -> Vector3: return a.torso(y, u), func(u: float) -> Vector3: return b.torso(y, u), false))
	for s: float in [-1.0, 1.0]:
		var sd := "l" if s > 0.0 else "r"
		for i in int(round((ARM.y - ARM.x) / DY)) + 1:
			var x := ARM.x + i * DY
			t["arm." + sd].append(_ring(func(u: float) -> Vector3: return a.arm(s, x, u), func(u: float) -> Vector3: return b.arm(s, x, u), true))
		for i in int(round((LEG.y - LEG.x) / DY)) + 1:
			var y := LEG.x + i * DY
			t["leg." + sd].append(_ring(func(u: float) -> Vector3: return a.leg_point(s, y, u), func(u: float) -> Vector3: return b.leg_point(s, y, u), false))
	for i in 11:
		var y := 1.84 + i * DY
		t["neck"].append(Vector3(b.neck_r(y) - a.neck_r(y), a.neck_zc(y), b.neck_zc(y) - a.neck_zc(y)))
	return t


static func _ring(a: Callable, b: Callable, along_x: bool) -> Array:
	var ps := []
	var c := Vector3.ZERO
	var mean := Vector3.ZERO
	for j in ROUND:
		var u := TAU * j / ROUND
		var p: Vector3 = a.call(u)
		var d: Vector3 = b.call(u) - p
		ps.append([p, d])
		c += p / ROUND
		mean += d / ROUND
	var at := []   # [direction, the way it goes], by direction
	for e in ps:
		var g := atan2(e[0].z - c.z, e[0].y - c.y) if along_x else atan2(e[0].z - c.z, e[0].x - c.x)
		at.append([fposmod(g, TAU), e[1]])
	at.sort_custom(func(x, y): return x[0] < y[0])
	var out := []
	var k := 0
	for j in ROUND:
		var g := TAU * j / ROUND
		while k < ROUND and at[k][0] < g:
			k += 1
		var lo: Array = at[posmod(k - 1, ROUND)]
		var hi: Array = at[k % ROUND]
		var span := fposmod(hi[0] - lo[0], TAU)
		out.append((lo[1] as Vector3).lerp(hi[1], fposmod(g - lo[0], TAU) / span if span > 1e-6 else 0.0))
	return [c, out, mean]


# Most men's and women's trousers are legs only, their hips painted on the upper of their set; an angel starter's upper ends at the
# waist. Under one the body's own hips are put in, in the trousers' material (basics/fit.gd does the same under a basic top).
static func finish(sk: Skeleton3D, upper: Script, lower: Script) -> void:
	if not wanted(upper, sk) or made_on(lower) != "" or lower.resource_path.contains("/basics/"):
		return
	if made_on(upper) != "angel_starter":
		_hide_hips(sk)
		return
	var who := str(sk.get_meta("hh_body"))
	var Fit = load("res://scripts/tall/basics/fit.gd")
	var found := _trousers(sk)
	var legs: MeshInstance3D = found[0]
	if legs == null:
		return
	var mi := MeshInstance3D.new()
	mi.name = "Starter_Hips"
	mi.mesh = Fit._once("starter hips %s %d" % [who, legs.mesh.get_instance_id()], func(): return _from(Fit._hips(who, legs), found[1]))
	mi.material_override = legs.material_override
	mi.skin = legs.skin
	sk.add_child(mi)
	mi.skeleton = NodePath("..")


# A demon starter's upper goes down to between his legs. Under a skirt, or trousers with hips of their own, that would come through at a
# run: what of it is below the other's waist goes.
static func _hide_hips(sk: Skeleton3D) -> void:
	var top: float = _trousers(sk)[2]
	if top < 1.15:
		return
	for n: StringName in sk.get_meta("starter_nodes", []):
		var mi := sk.get_node_or_null(NodePath(n)) as MeshInstance3D
		if mi != null and mi.mesh != null and mi.mesh.get_surface_count() == 1 and mi.mesh.get_aabb().position.y < top - 0.07:
			mi.mesh = load("res://scripts/tall/basics/fit.gd")._once("starter waist %d %.3f" % [mi.mesh.get_instance_id(), top], _from.bind(mi.mesh, top - 0.07))


# Only what is above `y` (a lower with hips of its own that stop short of an angel starter's hem: the rest would come through them).
static func _from(mesh: ArrayMesh, y: float) -> ArrayMesh:
	if y <= 1.0:
		return mesh
	var arr := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx := PackedInt32Array()
	var old := PackedInt32Array(range(v.size())) if arr[Mesh.ARRAY_INDEX] == null else arr[Mesh.ARRAY_INDEX] as PackedInt32Array
	for t in range(0, old.size(), 3):
		if maxf(v[old[t]].y, maxf(v[old[t + 1]].y, v[old[t + 2]].y)) > y:
			idx.append_array(old.slice(t, t + 3))
	arr[Mesh.ARRAY_INDEX] = idx
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, load("res://scripts/wing_fold.gd").custom_flags(mesh, 0, arr))
	out.surface_set_material(0, mesh.surface_get_material(0))
	return out


# [the mesh that is the trousers if hips are wanted over it (or null), from how high up, how high its own hips come (0: none)]: nothing on this body closes the middle between
# the legs, before and behind, or what does stops below HEM.
const HEM := 1.3

static func _trousers(sk: Skeleton3D) -> Array:
	var best: MeshInstance3D = null
	var most := 0
	var rows := {}
	var high := {1: 0.0, -1: 0.0}   # how far up what closes the middle comes, before and behind
	for n in sk.get_children():
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null or not mi.visible or mi.mesh.get_surface_count() == 0 or str(mi.name).to_lower().contains("tail") or sk.get_meta("starter_nodes", []).has(mi.name):
			continue
		var box := mi.mesh.get_aabb()
		if box.position.y > 1.2 or box.end.y < 0.94:
			continue
		var pts := mi.mesh.get_faces()
		var legs := 0
		for t in range(0, pts.size(), 3):
			var p := (pts[t] + pts[t + 1] + pts[t + 2]) / 3.0
			if p.y > 0.94 and p.y < 1.2 and absf(p.x) > 0.05 and Vector2(p.x, p.z).length() < 0.26:
				legs += 1
			if p.y > 1.0 and p.y < 1.18 and absf(p.z - Cut.AXIS_Z) > 0.05:
				load("res://scripts/tall/basics/fit.gd")._hip_rows(rows, pts[t], pts[t + 1], pts[t + 2])
			if p.y > 1.1 and p.y < 1.45 and absf(p.x) < 0.03 and absf(p.z - Cut.AXIS_Z) > 0.05:
				var at := 1 if p.z > Cut.AXIS_Z else -1
				high[at] = maxf(high[at], maxf(pts[t].y, maxf(pts[t + 1].y, pts[t + 2].y)))
		if legs > most:
			most = legs
			best = mi
	if rows.keys().filter(func(k: int) -> bool: return k > 0).size() >= 6 and rows.keys().filter(func(k: int) -> bool: return k < 0).size() >= 6:
		var top := minf(high[1], high[-1])
		return [best, top - 0.035, top] if top < HEM else [null, 0.0, top]
	return [best, 0.0, 0.0]
