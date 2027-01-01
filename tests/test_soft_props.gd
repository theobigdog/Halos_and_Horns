# The soft things and the small ones of Dec 27: the pickle made anew, the coil of laid rope, blankets of any size, stickers with your own
# words, flowers in other colors. Budgets, sizes, faces the right way out, a disguise the same as the real one. Headless:
#   godot --headless -s res://tests/test_soft_props.gd        (-- --only=pickle for one part)
extends SceneTree

const PropLib = preload("res://scripts/prop_library.gd")
const PropAnims = preload("res://scripts/prop_anims.gd")
const MapData = preload("res://scripts/map_data.gd")

var failures := 0


func check(ok: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		failures += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7)
	for part: Array in [["pickle", _pickle], ["rope", _rope], ["blankets", _blankets], ["drape", _drape], ["stickers", _stickers], ["strangers", _strangers], ["flowers", _flowers], ["creative", _creative]]:
		if only == "" or only == part[0]:
			await (part[1] as Callable).call()
	print("ALL PASS" if failures == 0 else "%d FAILED" % failures)
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if failures > 0 else 0)


# ---------------------------------------------------------------- what they have in common

func _to(n: Node3D, top: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var c: Node = n
	while c != top:
		xf = (c as Node3D).transform * xf
		c = c.get_parent()
	return xf


# [triangles, the box round what shows, how many triangles face against their own normals]
func _measure(v: Node3D) -> Array:
	var tris := 0
	var box := AABB()
	var first := true
	var wrong := 0
	for mi: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
		if not mi.visible:
			continue
		var xf := _to(mi, v)
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			var p: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var n = arr[Mesh.ARRAY_NORMAL]
			var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(p.size()))
			for i in range(0, ix.size(), 3):
				tris += 1
				var c := (p[ix[i + 1]] - p[ix[i]]).cross(p[ix[i + 2]] - p[ix[i]])   # (seen from its front this points away: Godot's fronts run clockwise)
				if n != null and c.length() > 1e-9 and c.normalized().dot((n[ix[i]] + n[ix[i + 1]] + n[ix[i + 2]]).normalized()) > 0.05:
					wrong += 1
					if OS.get_environment("WHERE") != "":
						print("   at ", xf * p[ix[i]], xf * p[ix[i + 1]], xf * p[ix[i + 2]])
			for q in p:
				var w: Vector3 = xf * q
				box = AABB(w, Vector3.ZERO) if first else box.expand(w)
				first = false
	return [tris, box, wrong]


# Everything it shows: each shape, where it is, and what its material is told.
func _shown(v: Node3D) -> Array:
	var out := []
	for mi: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
		if mi.is_visible_in_tree() or (mi.visible and not mi.is_inside_tree()):
			out.append([str(mi.name), mi.mesh.get_instance_id(), mi.material_override.get_instance_id() if mi.material_override != null else 0, _to(mi, v)])
	return out


func _prop(t: String, slack := 0.012, twosided := false) -> Array:
	var a: Node3D = PropLib.make_visual(t)
	var b: Node3D = PropLib.make_visual(t)
	var m := _measure(a)
	var box: AABB = m[1]
	var size: Vector3 = PropLib.dims(t)
	check(m[0] < 14000 and m[0] > 200, "%s: %d triangles" % [t, m[0]])
	check(box.position.y > -0.002 and box.position.y < 0.004 + slack and box.size.x < size.x + slack and box.size.y < size.y + slack and box.size.z < size.z + slack
			and box.size.x > size.x * 0.8 and box.size.y > size.y * 0.8 and box.size.z > size.z * 0.8,
			"%s: it stands on the ground and fills its box (%s, the box %s, from %s)" % [t, box.size, size, box.position])
	check(m[2] == 0 or twosided, "%s: every face looks the way its light says (%d don't)" % [t, m[2]])
	check(_shown(a) == _shown(b), "%s: a disguise and the real one are the same" % t)
	a.free()
	b.free()
	return m


# ---------------------------------------------------------------- 1. the pickle

func _pickle() -> void:
	_prop("pickle")
	var d: Dictionary = PropLib.TYPES["pickle"]
	check(d["size"] == Vector3(0.54, 0.42, 1.5) and d["lying"] and int(d["hp"]) == 90, "the pickle's box, weight and floppiness are what they should be")
	var v: Node3D = PropLib.make_visual("pickle")
	var mesh: Mesh = (v.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	# (blunt: 8 cm in from the tip it is already most of its full width. The one before Dec 27 was at 0.55.)
	var pts := mesh.get_faces()
	var ends := [INF, -INF]
	for p in pts:
		ends = [minf(ends[0], p.z), maxf(ends[1], p.z)]
	var wide := []   # how wide it is in its middle and just short of each tip, and where the middle of that is
	for at: Array in [[-0.05, 0.05], [float(ends[0]), float(ends[0]) + 0.085], [float(ends[1]) - 0.085, float(ends[1])]]:
		var lo := INF
		var hi := -INF
		for p in pts:
			if p.z >= at[0] and p.z <= at[1]:
				lo = minf(lo, p.x)
				hi = maxf(hi, p.x)
		wide.append([hi - lo, (hi + lo) * 0.5])
	check(wide[1][0] > wide[0][0] * 0.65 and wide[2][0] > wide[0][0] * 0.65, "both its ends are round and blunt (%.2f and %.2f of its width, 8 cm in)" % [wide[1][0] / wide[0][0], wide[2][0] / wide[0][0]])
	var bend: float = wide[0][1] - (float(wide[1][1]) + float(wide[2][1])) * 0.5
	check(bend > 0.06 and bend < 0.14, "...and it is bent, gently (its middle %.0f mm to the side of its ends)" % (bend * 1000.0))
	v.free()


# ---------------------------------------------------------------- 2. the coil of rope

func _rope() -> void:
	_prop("med_rope", 0.013)
	var M = load("res://scripts/medieval_props.gd")
	check(PropLib.dims("med_rope") == Vector3(0.93, 0.27, 1.01) and M.act("med_rope") == "m_uncoil", "the coil's box and what E does are as they were")
	# E: only the loose end moves, and it comes back exactly
	var v: Node3D = PropLib.make_visual("med_rope")
	var acts := {}
	for n: Node3D in v.find_children("Act_*", "Node3D", true, false):
		n.set_meta("rest", n.transform)
		n.set_meta("shown", n.visible)
		acts[str(n.name).trim_prefix("Act_")] = n
	var rest := _shown(v)
	var low := INF
	var moved := false
	for i in 40:
		M.pose("med_rope", acts, 1.5 * i / 39.0)
		moved = moved or _shown(v) != rest
		low = minf(low, (_measure(v)[1] as AABB).position.y)
	M.pose("med_rope", acts, 1.5)
	check(acts.size() == 2 and moved and _shown(v) == rest, "E flicks its end and it lies down again exactly as it was")
	check(low > -0.03, "...without going through the floor (%.3f m at the lowest)" % low)
	v.free()


# ---------------------------------------------------------------- 3. blankets

const HB = preload("res://scripts/hollow_buildings.gd")


func _cloth(n: Node3D) -> MeshInstance3D:
	return n.get_node("Cloth") as MeshInstance3D


func _blankets() -> void:
	var B := HB.Blankets
	var names: Array = HB.Blankets.looks("blanket")
	check(HB.KINDS.has("blanket") and HB.scalable("blanket") and names.size() == B.Looks.LOOKS.size() and names.size() >= 6, "the blanket is in Creative, any size, in %d patterns" % names.size())
	for word in ["gingham", "flowers", "sheet", "plaid", "stripes", "quilt"]:
		check(names.any(func(n: String) -> bool: return n.to_lower().contains(word)), "...%s among them" % word)
	var most := 0
	for look in names.size():
		for lie: String in B.LIES:
			var n: Node3D = HB.make("blanket", look)
			B.set_up(n, {"lie": lie})
			var m := _measure(n)
			most = maxi(most, m[0])
			if not (m[2] == 0 and m[1].position.y >= 0.0 and m[1].end.y < (0.06 if lie == "" else 0.025) and absf(m[1].size.x - 2.0) < 0.05 and absf(m[1].size.z - 1.6) < 0.05):
				check(false, "%s, %s: lies on the floor at its size, faces up (%s, %d wrong)" % [names[look], lie, m[1], m[2]])
			if lie == "" and m[1].end.y < 0.02:
				check(false, "%s has wrinkles" % names[look])
			n.free()
	check(most < 14000, "all of them, flat and wrinkled: on the floor, facing up; %d triangles at the most" % most)
	# a bigger one has more of its pattern, never a bigger one
	for at: Vector3 in [Vector3(1, 1, 1), Vector3(3, 1, 2), Vector3(0.4, 2.0, 0.4), Vector3(10, 10, 10)]:
		var n: Node3D = HB.make("blanket", 0)
		n.scale = at
		root.add_child(n)
		var mi := _cloth(n)
		var arr := mi.mesh.surface_get_arrays(0)
		var p: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		var off := 0.0
		for i in p.size():
			var w := mi.global_transform * p[i]
			off = maxf(off, Vector2(w.x, w.z).distance_to(uv[i]))
		var tris := (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		check(off < 0.05 and tris < 18000 and absf((mi.global_transform * mi.mesh.get_aabb()).size.x - 2.0 * at.x) < 0.06,
				"at %s its pattern is as large as ever (nothing of it more than %.1f cm from where it was printed), %d triangles" % [at, off * 100.0, tris])
		n.free()
	# what a map keeps of it, and nothing else
	var c: Dictionary = MapData.clean({"size": 40, "pieces": [
		{"type": "building", "kind": "blanket", "pos": [0, 0, 0], "look": 11, "lie": "flat", "size": [2.0, 1.0, 1.5]},
		{"type": "building", "kind": "blanket", "pos": [0, 0, 0], "look": 99, "lie": "upside down"},
		{"type": "building", "kind": "oak", "pos": [0, 0, 0], "lie": "flat"}]})
	var got: Array = c["pieces"]
	check(got[0]["look"] == 11 and got[0]["lie"] == "flat" and got[0]["size"] == [2.0, 1.0, 1.5], "a map keeps its pattern, how it lies and its size")
	check(got[1]["look"] == names.size() - 1 and not got[1].has("lie") and not got[2].has("lie"), "...and nothing that isn't so")
	# nobody bumps into it
	var solid := 0
	var bl: Node3D = HB.make("blanket", 0)
	for b: StaticBody3D in bl.find_children("*", "StaticBody3D", true, false):
		solid += b.collision_layer
	check(solid == 0, "in a round nothing bumps into it")
	HB.Plants.pickable(bl)
	bl.scale = Vector3(2, 1, 2)
	B.fit(bl)
	check((bl.get_node("Body") as StaticBody3D).collision_layer == 1, "...in Creative the mouse feels it, resized too")
	bl.free()


# ---------------------------------------------------------------- ...and Drop

func _solid(size: Vector3, at: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = size
	cs.shape = bx
	b.add_child(cs)
	b.position = at
	root.add_child(b)
	return b


func _drape() -> void:
	var D = load("res://scripts/blanket_props_drape.gd")
	var B := HB.Blankets
	var floor_ := _solid(Vector3(20, 1, 20), Vector3(0, -0.5, 0))
	var table := _solid(Vector3(0.9, 0.7, 0.6), Vector3(0.1, 0.35, 0.0))
	for i in 3:
		await physics_frame
	var d: Vector2 = B.cloth_size(Vector3.ONE)
	var place := Transform3D(Basis(Vector3.UP, 0.4), Vector3(0.1, 0.7, 0.0))
	var t0 := Time.get_ticks_usec()
	var f = D.field(root.get_world_3d().direct_space_state, place, d, [], [])
	var t1 := Time.get_ticks_usec()
	var at: PackedVector3Array = await D.fall(f, d)
	var t2 := Time.get_ticks_usec()
	print("      looked under it in %.0f ms, it fell in %.0f ms" % [(t1 - t0) / 1000.0, (t2 - t1) / 1000.0])
	var n: Vector2i = D.points(d)
	check(at.size() == n.x * n.y, "a blanket is let go over a table: %d x %d points" % [n.x, n.y])
	var inside := 0
	var under := 0
	var on := 0
	var low := INF
	for q in at:
		var w := place * q
		low = minf(low, w.y)
		if w.y < -0.001:
			under += 1
		var l := w - Vector3(0.1, 0.35, 0.0)
		if absf(l.x) < 0.445 and absf(l.y) < 0.345 and absf(l.z) < 0.295:
			inside += 1
	check(inside == 0 and under == 0, "...nothing of it is in the table or under the floor (%d, %d)" % [inside, under])
	var room := 0.9 * 0.6 / (d.x * d.y) * at.size()      # (as many as the table's top has room for, laid flat)
	var high := 0.0
	for q in at:
		var w := place * q - Vector3(0.1, 0.7, 0.0)
		if absf(w.x) < 0.45 and absf(w.z) < 0.3:
			on += 1
			high += w.y
	high /= maxi(on, 1)
	check(on > room * 0.85 and on < room * 1.15 and high < 0.035 and low < 0.35, "...it lies on the top (%d points, there is room for %.0f; %.0f mm over it, a soft rim) and hangs down the sides (to %.2f m)" % [on, room, high * 1000.0, low])
	var worst := 0.0
	for j in n.y:
		for i in n.x - 1:
			worst = maxf(worst, at[j * n.x + i].distance_to(at[j * n.x + i + 1]) / (d.x / (n.x - 1)))
	check(worst < 1.35, "...as cloth it doesn't stretch much (%.2f times at the most)" % worst)
	# ...nor does an edge of the table come through between two of its points
	var hung: ArrayMesh = D.mesh(at, d, 0.007)[0]
	var feel := hung.generate_triangle_mesh()
	var through := 0
	for ix in 45:
		for iz in 30:
			var top := place.affine_inverse() * Vector3(0.1 - 0.449 + 0.898 * ix / 44.0, 0.7, -0.299 + 0.598 * iz / 29.0)
			if feel.intersect_segment(top + Vector3.UP * 0.0005, top + Vector3.UP * 2.0).is_empty():
				through += 1
	check(through == 0, "...and all of the table's top is under it (%d of 1350 spots are not)" % through)
	await _drape_shapes(D, d)
	# text and back
	var words: String = D.pack(at, d)
	var again: PackedVector3Array = D.unpack(words, d)
	var off := 0.0
	for i in at.size():
		off = maxf(off, at[i].distance_to(again[i]))
	check(off < 0.006 and JSON.parse_string(JSON.stringify({"a": words}))["a"] == words, "kept as %d letters, it comes back within %.1f mm" % [words.length(), off * 1000.0])
	var piece := {"type": "building", "kind": "blanket", "pos": [0.1, 0.7, 0.0], "look": 0, "drape": words}
	var kept: Dictionary = MapData.clean({"size": 40, "pieces": [piece, piece.merged({"size": [1.5, 1.0, 1.0]}), piece.merged({"drape": words.substr(3)}, true), piece.merged({"drape": 5}, true), piece.merged({"drape": words.replace(words[20], "\u00e9")}, true)]})
	check(kept["pieces"][0].get("drape") == words, "a map keeps how it hangs")
	check(range(1, 5).all(func(i: int) -> bool: return not kept["pieces"][i].has("drape")), "...but not of a cloth of another size, nor anything that isn't one")
	var a: Node3D = load("res://scripts/main.gd")._make_piece(kept["pieces"][0], {})
	var b: Node3D = load("res://scripts/main.gd")._make_piece(MapData.clean(JSON.parse_string(JSON.stringify(kept)))["pieces"][0], {})
	var m := _measure(a)
	check(m[0] < 14000 and m[2] == 0 and (m[1] as AABB).size.y > 0.4 and _cloth(a).mesh.surface_get_arrays(0) == _cloth(b).mesh.surface_get_arrays(0), "in a round it hangs the same on every screen (%d triangles, %d the wrong way out, %.2f m high)" % [m[0], m[2], (m[1] as AABB).size.y])
	a.free()
	b.free()
	# the grass under one stays down, till it is taken away
	var gm: ShaderMaterial = load("res://scripts/ground_block.gd")._tufts_mat()
	var c: Node3D = HB.make("blanket", 0)
	c.position = Vector3(3, 0, 4)
	root.add_child(c)
	await process_frame
	await process_frame
	check(gm.get_shader_parameter("cloths") == 1 and gm.get_shader_parameter("cloth_at")[0].is_equal_approx(Vector4(3, 0, 4, 0)) and is_equal_approx(gm.get_shader_parameter("cloth_way")[0].z, 1.0), "no grass comes up through a blanket on a lawn")
	c.free()
	await process_frame
	await process_frame
	check(gm.get_shader_parameter("cloths") == 0, "...and it is back when the blanket is gone")
	floor_.free()
	table.free()


# ---------------------------------------------------------------- 4. stickers

func _stickers() -> void:
	var S := HB.Stickers
	check(HB.KINDS.has("sticker") and HB.scalable("sticker") and S.SHAPES.size() == 4 and S.STAMPS.size() == S.STAMP_NAMES.size(), "stickers are in Creative, any size, in %d shapes" % S.SHAPES.size())
	check(S.WORDS[0].contains("\u00a2") and ThemeDB.fallback_font.has_char(0xa2), "the font has a cent sign")
	# nothing sticks out over its paper, whatever is on it
	var out := []
	var most := 0
	var says := ["25\u00a2", "$2", "MOVING SALE today", "W", "one|two|three", "\u00a1Rebajas!", "", "1234567890abcdefgh"]
	for look in 4:
		for words: String in says:
			for stamp: String in ["", "star", "horns"]:
				for at: Vector3 in [Vector3.ONE, Vector3(2.5, 0.6, 1)]:
					var n: Node3D = HB.make("sticker", look)
					n.scale = at
					S.set_up(n, {"look": look, "sign": words, "stamp": stamp})
					var mi := n.get_node("Paper") as MeshInstance3D
					var h: Vector2 = S.SIZES[look] * Vector2(at.x, at.y) * 0.5
					var a := mi.mesh.surface_get_arrays(0)
					var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
					var u: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
					most = maxi(most, p.size() / 3)
					for i in p.size():
						var over := absf(p[i].x) > h.x + 0.0001 or absf(p[i].y) > h.y + 0.0001
						if look == 0 and u[i].x >= 1.0:
							over = over or (Vector2(p[i].x, p[i].y) / h).length() > 0.99
						if u[i].y < 0.5 and (over or p[i].z < 0.0015 or p[i].z > 0.004):
							out.append([look, words, stamp, at])
							break
					if (_measure(n)[2] as int) > 0:
						out.append(["faces the wrong way", look, words, stamp])
					n.free()
	check(out.is_empty(), "words and pictures stay on the paper, flat on it %s" % [out.slice(0, 5)])
	check(most < 14000, "%d triangles at the most" % most)
	var blank: Node3D = HB.make("sticker", 1)
	for stamp: String in S.STAMPS:
		S.set_up(blank, {"look": 1, "sign": "", "stamp": stamp})
		var many: int = (blank.get_node("Paper") as MeshInstance3D).mesh.surface_get_array_len(0)
		if stamp != "" and many < 60:
			check(false, "the picture %s is drawn" % stamp)
	blank.free()
	# what a map keeps
	var c: Array = MapData.clean({"size": 40, "pieces": [
		{"type": "building", "kind": "sticker", "pos": [0, 1, 0], "rot": [0, 90, 0], "look": 3, "sign": "SALE|today", "color": "#ff0000", "stamp": "heart", "size": [2, 2, 1]},
		{"type": "building", "kind": "sticker", "pos": [0, 1, 0], "look": 9, "sign": "{x}\\\n" + "long ".repeat(40), "color": "red-ish", "stamp": "dragon"},
		{"type": "building", "kind": "sticker", "pos": [0, 1, 0]}]})["pieces"]
	check(c[0]["sign"] == "SALE|today" and c[0]["color"] == "#ff0000" and c[0]["stamp"] == "heart" and c[0]["look"] == 3, "a map keeps its shape, words, color and picture")
	check(c[1]["look"] == 3 and c[1]["sign"].length() <= _sign_max() and not "{" in c[1]["sign"] and not c[1].has("color") and not c[1].has("stamp") and S.words_of(c[2]) == S.WORDS[0], "...and nothing else (it says \"%s\")" % c[1]["sign"])
	# where it sticks: on what one sees, whatever way that faces
	var R = load("res://scripts/sticker_props_rows.gd")
	for n: Vector3 in [Vector3.UP, Vector3.DOWN, Vector3.RIGHT, Vector3(0.3, 0.2, -1).normalized(), Vector3(0.01, 1, 0).normalized()]:
		var b: Basis = R.facing(n, Vector3(0.2, -0.6, -0.8).normalized())
		check(b.z.is_equal_approx(n) and b.determinant() > 0.99 and (absf(n.y) > 0.86 or b.y.y > 0.5), "stuck on something that faces %s it lies flat on it, the right way up" % n)
	# nobody bumps into it
	var st: Node3D = HB.make("sticker", 0)
	check((st.get_node("Body") as StaticBody3D).collision_layer == 0, "in a round nothing bumps into it")
	st.free()


func _sign_max() -> int:
	return load("res://scripts/town_fronts.gd").SIGN_MAX


# ---------------------------------------------------------------- what a stranger's map, or a friend building along, may say of them

func _lying_flat(D: GDScript, d: Vector2) -> String:
	var n: Vector2i = D.points(d)
	var at := PackedVector3Array()
	for j in n.y:
		for i in n.x:
			at.append(Vector3(d.x * (float(i) / (n.x - 1) - 0.5), 0.0, d.y * (float(j) / (n.y - 1) - 0.5)))
	return D.pack(at, d)


func _said(kind: String, more: Dictionary) -> Dictionary:
	return MapData.clean_piece({"type": "building", "kind": kind, "pos": [0, 1, 0]}.merged(more))


func _strangers() -> void:
	var D = load("res://scripts/blanket_props_drape.gd")
	var S := HB.Stickers
	var d: Vector2 = HB.Blankets.cloth_size(Vector3.ONE)
	var good := _lying_flat(D, d)
	var head: String = D._head(d)
	var many := good.length() - head.length()
	check(_said("blanket", {"drape": good}).get("drape") == good, "a cloth that hangs as one can is kept (%d letters)" % good.length())
	# as many letters as there should be, but not ours: out at once
	var t0 := Time.get_ticks_msec()
	var kept := []
	for c: int in [0xe9, 0x6f22, 0x200f, 0xffff, 0x1f600]:
		if _said("blanket", {"drape": head + char(c).repeat(many)}).has("drape") or _said("blanket", {"drape": good.substr(0, good.length() - 1) + char(c)}).has("drape"):
			kept.append(c)
	var took := Time.get_ticks_msec() - t0
	check(kept.is_empty() and took < 1500, "letters that aren't of its alphabet are no cloth, and are found out at once (%d ms, kept %s)" % [took, kept])
	# one blown up: every step as far as a letter can say
	kept = []
	for way: Vector3i in [Vector3i(0, 0, 0), Vector3i(89, 89, 89), Vector3i(45, 89, 45), Vector3i(89, 45, 0)]:
		var step := char(D._letter(way.x)) + char(D._letter(way.y)) + char(D._letter(way.z))
		if _said("blanket", {"drape": head + good.substr(head.length(), 6) + step.repeat((many - 6) / 3)}).has("drape"):
			kept.append(way)
	if _said("blanket", {"drape": head + "}".repeat(6) + good.substr(head.length() + 6)}).has("drape"):
		kept.append("its first point far away")
	check(kept.is_empty(), "nor is one blown up past what a cloth of its size can reach, or far from its place %s" % [kept])
	# (and a very long, narrow one, which has the most points of all, is still kept)
	var runner := _lying_flat(D, HB.Blankets.cloth_size(Vector3(10, 1, 0.1)))
	check(_said("blanket", {"size": [10, 1, 0.1], "drape": runner}).get("drape") == runner, "a runner 20 m long keeps how it hangs (%d letters)" % runner.length())
	# the wrong sort of thing, and numbers that are none
	var ok := true
	for v in [null, 5, -1.5, true, [], {}, [good], {"a": good}, NAN, INF, -INF, 1e300, "", head, good + "!", good.substr(1)]:
		var a := _said("blanket", {"drape": v, "lie": v, "look": v, "size": v, "pos": v, "rot": v})
		var b := _said("sticker", {"sign": v, "stamp": v, "color": v, "look": v, "size": [v, v, v], "pos": [v, 0, v]})
		ok = ok and a.get("kind") == "blanket" and not a.has("drape") and not a.has("lie") and a["look"] >= 0 and a["look"] < HB.Blankets.looks("blanket").size() and MapData.vec(a["pos"]).is_finite()
		ok = ok and b.get("kind") == "sticker" and not b.has("stamp") and not b.has("color") and b["look"] >= 0 and b["look"] < 4 and MapData.vec(b["pos"]).is_finite() and str(b.get("sign", "")).length() <= _sign_max()
		if b.has("size"):
			ok = ok and MapData.vec(b["size"]).is_finite() and b["size"].max() <= 10.0
	check(ok, "words where a number goes, numbers where words go, no number at all: a blanket and a sticker all the same")
	# a book where a few words go
	var TF = load("res://scripts/town_fronts.gd")
	var HS = load("res://scripts/house_shop.gd")
	var VH = load("res://scripts/vehicles.gd")
	var book := "x y ".repeat(75000)
	t0 = Time.get_ticks_msec()
	var says: String = _said("sticker", {"sign": book})["sign"]
	ok = says == "x y x y x y x y x" and TF.clean_streets(book + "|" + book) != "" and HS.clean_sign(book) != "" and VH.clean_plate(book) != ""
	took = Time.get_ticks_msec() - t0
	check(ok and took < 1500, "a whole book on a sticker, a shop, a street sign, a number plate: only its first letters are read (%d ms)" % took)
	# letters nobody can cut out of paper, and marks that show nothing
	var face := char(0x1f600)
	check(_said("sticker", {"sign": "hi " + face.repeat(9) + " you"})["sign"] == "hi  you" and _said("sticker", {"sign": face.repeat(18)})["sign"] == "", "a phone's little faces are left off, the words stay")
	var bad := []
	for words: String in ["|||||", "| |", "\u200b\u200e\u202e", "\u0301\u0301", "\ufffd", "a b c d e f g h i", "\u6f22\u5b57 \u6f22", "\ufdfa\ufdfa\ufdfa\ufdfa\ufdfa\ufdfa\ufdfa\ufdfa\ufdfa"]:
		for look in 4:
			var n: Node3D = HB.make("sticker", look)
			n.scale = Vector3(10, 0.1, 1) if look % 2 == 0 else Vector3(0.1, 10, 1)
			S.set_up(n, _said("sticker", {"look": look, "sign": words, "stamp": "paw"}))
			var p: PackedVector3Array = (n.get_node("Paper") as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			var far := 0.0
			for q in p:
				far = maxf(far, q.length()) if q.is_finite() else INF
			if p.is_empty() or p.size() > 14000 * 3 or far > 3.0:
				bad.append([words, look, p.size() / 3, far])
			n.free()
	check(bad.is_empty(), "odd marks and foreign letters make a small flat sticker like any other %s" % [bad])


# ...and over other shapes: nothing shows through, no thread much longer than it is
func _drape_shapes(D: GDScript, d: Vector2) -> void:
	for it: Array in [["a crate, turned", 1.35, [[Vector3(0.8, 0.8, 0.8), Vector3(8, 0.4, 0)]]], ["a small one off its middle", 1.35, [[Vector3(0.6, 0.6, 0.6), Vector3(8.35, 0.3, 0.2)]]],
			["a chair", 1.4, [[Vector3(0.5, 0.45, 0.5), Vector3(8, 0.225, 0)], [Vector3(0.5, 1.05, 0.06), Vector3(8, 0.525, -0.25)]]], ["a thin post", 1.6, [[Vector3(0.12, 1.1, 0.12), Vector3(8, 0.55, 0)]]],
			["two at once", 1.35, [[Vector3(0.4, 0.5, 0.4), Vector3(7.5, 0.25, 0)], [Vector3(0.4, 0.8, 0.4), Vector3(8.45, 0.4, 0.1)]]]]:
		var bodies := []
		var up := 0.0
		for b: Array in it[2]:
			bodies.append(_solid(b[0], b[1]))
			up = maxf(up, b[1].y + b[0].y * 0.5)
		for i in 3:
			await physics_frame
		var place := Transform3D(Basis(Vector3.UP, 0.4), Vector3(8, up, 0))
		var at: PackedVector3Array = await D.fall(D.field(root.get_world_3d().direct_space_state, place, d, [], []), d)
		var n: Vector2i = D.points(d)
		var worst := 0.0
		for j in n.y:
			for i in n.x:
				var k := j * n.x + i
				if i < n.x - 1:
					worst = maxf(worst, at[k].distance_to(at[k + 1]) / (d.x / (n.x - 1)))
				if j < n.y - 1:
					worst = maxf(worst, at[k].distance_to(at[k + n.x]) / (d.y / (n.y - 1)))
		var feel := (D.mesh(at, d, 0.007)[0] as ArrayMesh).generate_triangle_mesh()
		var bare := 0
		for b: Array in it[2]:
			for ix in 25:
				for iz in 25:
					var top: Vector3 = place.affine_inverse() * (b[1] + Vector3(b[0].x * 0.998 * (ix / 24.0 - 0.5), b[0].y * 0.5, b[0].z * 0.998 * (iz / 24.0 - 0.5)))
					if absf(top.x) < d.x * 0.42 and absf(top.z) < d.y * 0.42 and feel.intersect_segment(top + Vector3.UP * 0.0005, top + Vector3.UP * 2.0).is_empty():
						bare += 1
		var puffed := 0.0
		for q in at:
			var w := place * q
			for b: Array in it[2]:
				if b[0].x > 0.3 and b[1].y + b[0].y * 0.5 > up - 0.01 and absf(w.x - b[1].x) < b[0].x * 0.5 and absf(w.z - b[1].z) < b[0].z * 0.5:
					puffed = maxf(puffed, w.y - up)
		check(bare < 4 and worst < it[1] and puffed < 0.07, "...over %s: %d of 625 spots bare, %.2f times its length at the most, %.0f mm over it at the most" % [it[0], bare, worst, puffed * 1000.0])
		for b: Node in bodies:
			b.free()


# ---------------------------------------------------------------- 5. flowers in other colors

func _colors_of(n: Node3D) -> PackedColorArray:
	var out := PackedColorArray()
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if m.name == "Plant":
			out.append_array(m.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR])
	for m: MultiMeshInstance3D in n.find_children("*", "MultiMeshInstance3D", true, false):
		for i in m.multimesh.instance_count:
			out.append(m.multimesh.get_instance_color(i))
	return out


func _flowers() -> void:
	var FC = load("res://scripts/flower_colors.gd")
	# (the headless renderer keeps no colors of a MultiMesh, so for these two only the lists are compared here: look at a picture)
	var by_picture := ["bush_flowering"]
	var plants: Array = HB.PLANTS.filter(func(k: String) -> bool: return FC.has(k))
	check(HB.PLANTS.filter(func(k: String) -> bool: return (k.begins_with("flowers_") or k == "bush_flowering") and not FC.has(k)).is_empty() and plants.size() >= 18, "every flower that grows comes in several colors (%d kinds)" % plants.size())
	for k: String in plants:
		var names: Array = FC.names(k)
		check(HB.look_names(k) == names and names.size() >= 5, "%s: %s" % [k, ", ".join(names)])
		var seen := {}
		var many := -1
		var same := true
		for look in names.size():
			var piece: Dictionary = MapData.clean({"size": 40, "pieces": [{"type": "building", "kind": k, "pos": [0, 0, 0], "look": look}]})["pieces"][0]
			same = same and piece["look"] == look
			var n: Node3D = HB.make(k, look)
			var c := _colors_of(n)
			seen[hash([c, FC.pick(k, look)] if by_picture.has(k) else c)] = true
			same = same and (many < 0 or c.size() == many)
			many = c.size()
			n.free()
		check(seen.size() == names.size() and same, "...each its own, the same plant every time, and a map keeps which (%d of %d)" % [seen.size(), names.size()])
	for t: String in ["flower_pot_geraniums", "flower_vase_roses", "flower_bucket_tulips"]:
		var names: Array = FC.names(t)
		var seen := {}
		var ok := true
		for look in names.size():
			var p := {"type": "prop", "prop": t, "pos": [0, 0, 0], "color": FC.hex(t, look)}
			if look == 0:
				p.erase("color")
			var kept: Dictionary = MapData.clean({"size": 40, "pieces": [p]})["pieces"][0]
			var type := PropLib.placed(kept)
			ok = ok and FC.look_of(t, str(kept.get("color", ""))) == look and (look == 0) == (type == t) and PropLib.TYPES[type]["hp"] == PropLib.TYPES[t]["hp"] and PropLib.dims(type) == PropLib.dims(t)
			var n: Node3D = PropLib.make_visual(type)
			var twin: Node3D = PropLib.make_visual(type)
			var c := _colors_of(n)
			seen[hash(c)] = true
			ok = ok and c == _colors_of(twin) and not c.is_empty()
			n.free()
			twin.free()
			var big: Node3D = PropLib.make_visual(PropLib.with_fixed(PropLib.with_color(PropLib.scaled(t, 1.5), FC.hex(t, look)), true))
			ok = ok and _colors_of(big) == c
			big.free()
		check(ok and seen.size() == names.size() and names.size() >= 6, "%s: %s; whoever copies one is its color too" % [PropLib.TYPES[t]["label"], ", ".join(names)])
		check(PropLib.with_color(t, "#123456") == t and PropLib.with_color(t, "#ffffff") == t, "...and no color that isn't one of its own")
	# the flowerbed
	var GB = load("res://scripts/ground_block.gd")
	var beds := {}
	var spots := {}
	for i in GB.styles("flowerbed").size():
		var g: Dictionary = MapData.clean({"size": 40, "pieces": [{"type": "ground", "look": GB.KINDS.keys().find("flowerbed"), "pos": [0, 0, 0], "size": [4, 0.3, 3], "style": i}]})["pieces"][0]
		var v: int = GB._variant_of(g, "flowerbed")
		var cols := [FC.pick("flowerbed", v)]
		var at := 0
		for e: Array in GB._get_extras("flowerbed", Vector3(4, 0.3, 3), 2, v):
			if e[0] is MultiMesh:
				at += e[0].instance_count
				for c in e[0].instance_count:
					cols.append(e[0].get_instance_color(c))
		beds[hash(cols)] = true
		spots[at] = true
	check(beds.size() == GB.styles("flowerbed").size() and spots.size() == 1, "the flowerbed: %s" % ", ".join(GB.styles("flowerbed")))


# ---------------------------------------------------------------- all of it in Creative itself

func _creative() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	for i in 5:
		await physics_frame
	main.open_editor()
	for i in 5:
		await physics_frame
	var ed = main.editor
	ed.enter(MapData.clean({"name": "Soft", "pieces": []}))
	# a blanket over a crate
	var crate: int = ed.place("prop:crate", Vector3(4, 0, 4))
	ed.set_value(crate, "fixed", true)
	var b: int = ed.place("building:blanket", Vector3(4, 1.4, 4))
	ed.placing = ""
	ed.set_value(b, "look", 3)
	ed.set_value(b, "lie", "flat")
	check(ed.piece(b).get("look") == 3 and ed.piece(b).get("lie") == "flat" and not ed.piece(b).has("drape"), "Creative puts down a blanket, and its pattern and folds can be chosen")
	ed.select(b)
	for i in 3:
		await physics_frame
	await ed.settle_selected()
	var hung: String = str(ed.piece(b).get("drape", ""))
	check(hung.length() > 500 and ed.piece(b)["pos"][1] < 0.9 and ed.piece(crate)["pos"][1] == 0.0, "Drop drapes it over the crate (its lowest point at %.2f m), and the crate stays put" % ed.piece(b)["pos"][1])
	ed.undo()
	check(not ed.piece(b).has("drape") and is_equal_approx(ed.piece(b)["pos"][1], 1.4), "...one Ctrl+Z spreads it out again")
	ed.redo()
	check(ed.piece(b).get("drape") == hung, "...and redo hangs it back")
	ed.select(b)
	ed.members = []
	ed.clip_copy()
	ed.clip_paste()
	ed._put_copy(Vector3(-4, 0, -4))
	var twin: Dictionary = ed.piece(ed.selected)
	check(ed.selected != b and twin.get("drape") == hung and twin.get("look") == 3, "copied and pasted it hangs the same")
	var saved: Dictionary = MapData.clean(JSON.parse_string(JSON.stringify(ed.map)))
	check(saved["pieces"][b].get("drape") == hung, "a saved map keeps it")
	ed.set_value(b, "size", [1.5, 1.0, 1.0])
	check(not ed.piece(b).has("drape"), "resized, it is spread out again")
	# a sticker on the crate's side, by what one sees of it
	ed.set_locked(false)
	var from := Vector3(4.05, 0.45, 14.0)
	var at: Vector3 = ed._sticker_rows.spot(ed, from, Vector3.FORWARD)
	check(at.z > 4.2 and at.z < 4.6 and absf(at.x - 4.05) < 0.01, "the mouse on the crate's front finds its boards (z %.3f)" % at.z)
	ed.place_yaw = 0.0
	var s: int = ed.place("building:sticker", at)
	ed.placing = ""
	var facing: Vector3 = (ed.nodes[s] as Node3D).global_transform.basis.z
	check(facing.dot(Vector3.BACK) > 0.98, "a sticker put there lies flat on it, facing out (%s)" % facing)
	ed.set_value(s, "sign", "25c", "sign")
	ed.set_value(s, "look", 1)
	ed.set_value(s, "stamp", "star")
	ed._sync_inspector()
	check(ed._sticker_rows._row.visible and ed._sticker_rows._edit.text == "25c" and not ed._blanket_rows._row.visible, "its words can be typed")
	ed.select(s)
	ed._surface = true
	ed.drag = "move"
	ed.axis = ""
	ed._drag_piece = ed.piece(s).duplicate(true)
	ed.drag_update(Vector3(20, 0.4, 4.0), Vector3.LEFT, Vector2.ZERO)
	ed.drag = ""
	facing = (ed.nodes[s] as Node3D).global_transform.basis.z
	check(facing.dot(Vector3.RIGHT) > 0.98 and ed.piece(s)["pos"][0] > 4.2 and ed.piece(s)["pos"][0] < 4.7, "dragged round the corner it lies flat on the other side (x %.3f)" % ed.piece(s)["pos"][0])
	# from somebody building along: what isn't a cloth comes in as a plain blanket, a real one hangs here too
	var D = load("res://scripts/blanket_props_drape.gd")
	var size: Vector2 = HB.Blankets.cloth_size(Vector3.ONE)
	var many: int = ed.map["pieces"].size()
	ed._synced = ed._shared_view(ed.map)      # (as when building together starts)
	var t0 := Time.get_ticks_msec()
	ed.apply_remote([{"o": "put", "id": "far1", "p": {"id": "far1", "type": "building", "kind": "blanket", "pos": [8, 0, 8], "drape": D._head(size) + "\u6f22".repeat(hung.length() - D._head(size).length())}},
			{"o": "put", "id": "far2", "p": {"id": "far2", "type": "building", "kind": "blanket", "pos": [-8, 0, 8], "drape": hung}},
			{"o": "put", "id": "far3", "p": {"id": "far3", "type": "building", "kind": "sticker", "pos": [-8, 1, 8], "sign": "x".repeat(150000), "look": "one", "stamp": 7}}])
	var took := Time.get_ticks_msec() - t0
	check(ed.map["pieces"].size() == many + 3 and not ed.piece(many).has("drape") and ed.piece(many + 1).get("drape") == hung and ed.piece(many + 2)["sign"].length() == _sign_max() and took < 1500,
			"a friend's edits are read the same way, without a halt (%d ms)" % took)
	# a flower prop's color
	var pot: int = ed.place("prop:flower_pot_geraniums", Vector3(-2, 0, 2))
	ed.placing = ""
	ed.select(pot)
	check(ed._flower_row._row.visible and not ed._rows["color"].visible, "a pot of geraniums has its own list of colors, not the color wheel")
	ed._flower_row._pick.item_selected.emit(3)
	var FC = load("res://scripts/flower_colors.gd")
	check(FC.look_of("flower_pot_geraniums", str(ed.piece(pot).get("color", ""))) == 3 and PropLib.placed(ed.piece(pot)).contains("^"), "...the fourth is chosen")
	ed._flower_row._pick.item_selected.emit(0)
	check(PropLib.placed(ed.piece(pot)) == "flower_pot_geraniums", "...and the first is the pot as it always was")
	ed.sleep()
	main.queue_free()
	await process_frame
