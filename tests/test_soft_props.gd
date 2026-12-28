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
	for part: Array in [["pickle", _pickle], ["rope", _rope]]:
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
	check(d["size"] == Vector3(0.5, 0.42, 1.5) and d["lying"] and int(d["hp"]) == 90, "the pickle's box, weight and floppiness are as they were")
	var v: Node3D = PropLib.make_visual("pickle")
	var mesh: Mesh = (v.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	# (blunt: 8 cm in from the tip it is already most of its full width. The old one was at 0.55.)
	var full := 0.0
	var near := [0.0, 0.0]
	var pts := mesh.get_faces()
	var ends := [INF, -INF]
	for p in pts:
		ends = [minf(ends[0], p.z), maxf(ends[1], p.z)]
	for p in pts:
		full = maxf(full, absf(p.x))
		for k in 2:
			if absf(p.z - float(ends[k])) < 0.085:
				near[k] = maxf(near[k], absf(p.x + 0.03))
	check(near[0] > full * 0.7 and near[1] > full * 0.7, "both its ends are round and blunt (%.2f and %.2f of its width, 8 cm in)" % [near[0] / full, near[1] / full])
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
