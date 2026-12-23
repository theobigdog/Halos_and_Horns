# Every tall character's pieces are sound (Dec 20: a change to the Trash-Talk Imp's ears left the lower half of the Sysop
# Seraph's with no position at all, and nothing noticed): each script's head, upper, lower and wings (open, and a demon's
# shut shape) and every crown, built straight from the script (so the ones out of the Wardrobe too, which an outfit would
# swap for another): each point and normal a real number, each mesh a sane size near the body and not collapsed. Pieces
# come from the piece cache when they were built before; the first run builds them (minutes). And the imp's own face (gloat_face.gd): its shader swaps still find sysop_head.gd's lines, its grin has no triangle turned
# edge-on (one flips and leaves a hole), he stays under the triangle limit, and the Seraph's head has none of it.
#   godot --headless -s res://tests/test_heads.gd
extends SceneTree

const Characters = preload("res://scripts/characters.gd")
const PieceCache = preload("res://scripts/piece_cache.gd")
const WingMotion = preload("res://scripts/wing_motion.gd")
const H = preload("res://scripts/tall/sysop_head.gd")
const GF = preload("res://scripts/tall/gloat_face.gd")

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


var bad := []        # what is wrong, by piece
var meshes := 0
var seen := {}


# Everything under `n`: [triangles]. what: the piece's name for the report.
func sound(n: Node, what: String) -> int:
	var tris := 0
	var all: Array = n.find_children("*", "MeshInstance3D", true, false)
	if n is MeshInstance3D:
		all.append(n)
	for mi: MeshInstance3D in all:
		if mi.mesh == null:
			continue
		var id := mi.mesh.get_instance_id()
		var box := AABB()
		var any := false
		var cards := false
		for f in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(f)
			var ix = a[Mesh.ARRAY_INDEX]
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var count: int = (ix.size() if ix != null else v.size()) / 3
			tris += count
			if seen.has(id):
				continue
			var sets := [["points", v], ["normals", a[Mesh.ARRAY_NORMAL]]]
			if mi.mesh is ArrayMesh and (mi.mesh as ArrayMesh).get_blend_shape_count() > 0:
				for bs: Array in mi.mesh.surface_get_blend_shape_arrays(f):
					sets.append(["shut points", bs[Mesh.ARRAY_VERTEX]])
					sets.append(["shut normals", bs[Mesh.ARRAY_NORMAL]])
			for e: Array in sets:
				if e[1] == null:
					continue
				var wrong := 0
				var small := 0
				for p: Vector3 in e[1]:
					if not p.is_finite():
						wrong += 1
					elif p.length_squared() < 0.25 and str(e[0]).ends_with("normals"):
						small += 1
				if wrong > 0:
					bad.append("%s %s: %d of %d %s aren't numbers" % [what, mi.name, wrong, e[1].size(), e[0]])
				if small > e[1].size() / 50:
					bad.append("%s %s: %d of %d %s are nothing" % [what, mi.name, small, e[1].size(), e[0]])
			# collapsed: a good part of it triangles of no size (all of it is a set of cards its shader spreads: flames, smoke)
			# (a mesh may mix the two: a crown's pearls and lights are squares, their four corners in one place, each knowing its
			# corner by its UV and its size by its UV2: those are meant)
			var flat := 0
			var squares := 0
			var uv = a[Mesh.ARRAY_TEX_UV]
			var uv2 = a[Mesh.ARRAY_TEX_UV2]
			for t in range(0, count * 3, 3):
				var i0: int = ix[t] if ix != null else t
				var i1: int = ix[t + 1] if ix != null else t + 1
				var i2: int = ix[t + 2] if ix != null else t + 2
				if v[i0] == v[i1] and v[i1] == v[i2] and uv != null and uv2 != null and uv2[i0].x > 0.0 \
						and [i0, i1, i2].all(func(i): return uv[i] == uv[i].round()) and uv[i0] != uv[i1] and uv[i1] != uv[i2] and uv[i0] != uv[i2]:
					squares += 1
				elif v[i0] == v[i1] or v[i1] == v[i2] or v[i0] == v[i2]:
					flat += 1
			cards = cards or flat + squares == count
			if flat > count * 0.35 and flat + squares < count:
				bad.append("%s %s: %d of %d triangles collapsed" % [what, mi.name, flat, count])
			var b := AABB(v[0], Vector3.ZERO) if v.size() > 0 else AABB()
			for p in v:
				b = b.expand(p)
			box = box.merge(b) if any else b
			any = true
		if any and not seen.has(id):
			meshes += 1
			var big := maxf(box.size.x, maxf(box.size.y, box.size.z))
			if (big < 0.004 and not cards) or big > 5.0 or box.get_center().length() > 5.0:
				bad.append("%s %s: its box is %s" % [what, mi.name, box])
		seen[id] = mi.mesh     # (held, so no other mesh gets its id)
	return tris


func body(narrow: float) -> Array:
	var base: Node3D = Characters._new_base()
	var sk: Skeleton3D = Characters._skeleton_of(base)
	Characters.TallRig.apply(base, narrow)
	Characters._helper_bones(sk)
	return [base, sk]


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	var n := 0
	var imp_tris := 0
	var crowns := {}
	var a_hull := PackedVector3Array()
	Characters.build_lock.lock()
	for k: String in Characters.TALL:
		var s: Script = load(Characters.TALL[k])
		var role: String = s.ROLE
		var made := body(Characters.TallRig.WOMAN_IN if Characters.body_kind(k) == "woman" else 0.0)
		var sk: Skeleton3D = made[1]
		var tris := 0
		for slot: String in Characters.BODY_SLOTS:
			var before := sk.get_children()
			PieceCache.add(s, sk, slot, role, "")
			for c in sk.get_children():
				if not c in before:
					tris += sound(c, "%s %s" % [k, slot])
		var h: PackedVector3Array = PieceCache.hull(s)
		for p in h:
			if not p.is_finite():
				bad.append("%s: its hull has a point that isn't a number" % k)
				break
		if a_hull.is_empty():
			a_hull = h
		if s.CROWN != "":
			crowns["%s|%s" % [role, s.CROWN]] = h
		var wings: Node3D = PieceCache.node("wings|%s|%s" % [s.resource_path, "natural"], PieceCache.source_hash(s.resource_path),
				func(): return s.wings("natural"), s)
		tris += sound(wings, k + " wings")
		# jointed as they are on the first frame in the game: a demon's get their shut shape
		var rig = load("res://scripts/character_rig.gd").new()
		rig.role = role
		(made[0] as Node3D).add_child(wings)
		var wm = WingMotion.new(rig, wings)
		wm._make_joints()
		sound(wings, k + " wings jointed")
		if k == "GloatImp":
			imp_tris = tris
		n += 1
		rig.free()
		(made[0] as Node).free()
	for role: String in ["angel", "demon"]:
		for o in Characters.options("crown", role):
			if not crowns.has("%s|%s" % [role, o[0]]) and str(o[0]) != "none":
				crowns["%s|%s" % [role, o[0]]] = a_hull
	for c: String in crowns:
		var made: Node3D = Characters._crown_for(c.get_slice("|", 1), c.get_slice("|", 0), false, crowns[c])
		imp_tris += sound(made, "crown " + c) if c == "demon|horns_gloat" else sound(made, "crown " + c) * 0
		made.free()
	# Crowns that lie on a head all round are fitted over its hair where its hull leaves that out (worn_hull), and a disc
	# behind the head stands back from what sticks out there (crown_behind). (Dec 22: a band was buried in the Camo hair.)
	var over := []
	var room := []
	for k: String in Characters.TALL:
		var s: Script = load(Characters.TALL[k])
		if s.has_method("worn_hull"):
			over.append(k)
			for c: String in ["horns_king", "horns_rhino"]:
				var worn: PackedVector3Array = Characters.crown_hull(c, "demon", s)
				if worn.size() < 50 or worn == PieceCache.hull(s) or worn != s.worn_hull():
					bad.append("%s: %s isn't fitted to its worn_hull" % [k, c])
				var made: Node3D = Characters._crown_for(c, "demon", false, worn)
				sound(made, "crown %s on %s" % [c, k])
				made.free()
			if Characters.crown_hull("horns", "demon", s) != PieceCache.hull(s):
				bad.append("%s: other horns moved with its worn_hull" % k)
		if s.has_method("crown_behind"):
			room.append(k)
			var made: Node3D = Characters._crown_for("halo_icon", "angel", false, PieceCache.hull(s))
			var z := made.position.z
			Characters.tilt_crown(made, s)
			if absf(z - made.position.z - float(s.crown_behind())) > 0.0001 or float(s.crown_behind()) <= 0.0:
				bad.append("%s: the icon disc didn't move back by its crown_behind" % k)
			made.free()
	check(over.size() >= 17 and room.size() >= 6, "%d heads hand over their hair to a band or pad, %d ask for room behind (%s)" % [over.size(), room.size(), ", ".join(room)])
	Characters.build_lock.unlock()
	print("  %d characters, %d crowns, %d meshes in %.1f s (%d pieces from the cache, %d built)" % [n, crowns.size(), meshes,
			(Time.get_ticks_msec() - t0) / 1000.0, PieceCache.hits, PieceCache.misses])
	check(n > 60 and crowns.size() > 20 and bad.is_empty(), "every piece of %d characters and %d crowns has real points and normals, and none is collapsed (%d wrong)" % [n, crowns.size(), bad.size()])
	for e in bad:
		print("      " + e)
	check(imp_tris > 0 and imp_tris < 70000, "the Trash-Talk Imp: %d triangles (under 70,000)" % imp_tris)
	for pick: String in GF.P:
		GF.pick = pick
		H._cache.clear()
		H._v = "smug"
		var a: Array = H._skin_mesh().surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var edge := 0
		for t in range(0, ix.size(), 3):
			var o := v[ix[t]] - H.HEAD_C
			if absf(o.x) < 0.09 and o.z > 0.08 and o.y > -0.12 and o.y < 0.05:
				var c := (v[ix[t + 2]] - v[ix[t]]).cross(v[ix[t + 1]] - v[ix[t]]).normalized()
				if c.dot(o.normalized()) < 0.1:
					edge += 1
		check(edge == 0, "grin %s: no triangle of the face turned edge-on (%d)" % [pick, edge])
		var code: String = H._code()
		check(code.contains("float ring(") and code.contains("const float COCK") and code.contains("vec3 tooth") and code.contains("bool ear_skin")
				and code.contains("lid_up(float t, float side)") and not code.contains("lid_up(t);"), "grin %s: its paint is in the shader, every swap made" % pick)
	H._cache.clear()
	H._v = "kind"
	var kind: String = H._code()
	check(not kind.contains("ring(") and not kind.contains("tooth") and not kind.contains("ear_skin"), "the Sysop Seraph's face has none of it")
	print("\n%s" % ("ALL PASSED" if failures == 0 else "%d FAILED" % failures))
	quit(1 if failures > 0 else 0)
