# Scratch tool (headless): how high each model stands on a grid, old (KayKit) and new (rebuilt in code), so a rebuilt
# floor or stair puts feet and props where the old one did.
#   godot --headless -s res://tools/_old_heights.gd -- --set=dungeon --match=floor,stairs --n=8
#   --both   old and new side by side: prints only how far apart they are
extends SceneTree


static func faces(M, id: String) -> PackedVector3Array:
	var f := PackedVector3Array()
	var h: Node3D = M._raw(id)
	for mi in h.find_children("*", "MeshInstance3D", true, false):
		if (mi as Node).get_meta("no_collide", false):
			continue
		var xf: Transform3D = M._to_holder(mi, h)
		for v in (mi as MeshInstance3D).mesh.get_faces():
			f.append(xf * v)
	h.free()
	return f


static func top(f: PackedVector3Array, x: float, z: float) -> float:
	var best := -9.0
	for t in range(0, f.size() - 2, 3):
		var a := f[t]
		var b := f[t + 1]
		var c := f[t + 2]
		if x < minf(a.x, minf(b.x, c.x)) or x > maxf(a.x, maxf(b.x, c.x)) or z < minf(a.z, minf(b.z, c.z)) or z > maxf(a.z, maxf(b.z, c.z)):
			continue
		var hit = Geometry3D.ray_intersects_triangle(Vector3(x, 20, z), Vector3.DOWN, a, b, c)
		if hit != null:
			best = maxf(best, (hit as Vector3).y)
	return best


func _initialize() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	var M = load("res://scripts/models.gd")
	var R = load("res://scripts/refined_models.gd")
	var match_list: Array = Array(str(args.get("match", "")).split(",", false))
	var n := int(args.get("n", "8"))
	for id: String in M.ids():
		if not id.begins_with(str(args.get("set", "dungeon")) + "/") or not match_list.any(func(m): return m in id):
			continue
		R.disabled = not args.has("both") or true
		var old := faces(M, id)
		R.disabled = false
		var now := PackedVector3Array()
		if args.has("both"):
			if not R.has(id):
				continue
			now = faces(M, id)
		elif R.has(id):
			continue
		var lo := Vector3.INF
		var hi := -Vector3.INF
		for v in old:
			lo = lo.min(v)
			hi = hi.max(v)
		var worst := 0.0
		var sum := 0.0
		var rows := []
		for r in n:
			var line := ""
			for c in n:
				var x := lerpf(lo.x, hi.x, (c + 0.47) / n)
				var z := lerpf(lo.z, hi.z, (r + 0.47) / n)
				var y := top(old, x, z)
				if args.has("both"):
					var d := top(now, x, z) - y
					if absf(d) < 5.0:
						worst = maxf(worst, absf(d))
						sum += absf(d)
					line += "%6s" % ("OPEN" if d < -5.0 else ("SHUT" if d > 5.0 else "%.2f" % d))
				else:
					line += "%6s" % ("." if y < -5.0 else "%.2f" % y)
			rows.append(line)
		if args.has("both"):
			var nlo := Vector3.INF
			var nhi := -Vector3.INF
			for v in now:
				nlo = nlo.min(v)
				nhi = nhi.max(v)
			print("%s  tris %d -> %d  worst %.2f mean %.3f  size %s -> %s" % [id, old.size() / 3, now.size() / 3, worst, sum / (n * n), (hi - lo).snappedf(0.01), (nhi - nlo).snappedf(0.01)])
			if worst > 0.15 or args.has("grid"):
				for l in rows:
					print("   ", l)
		else:
			print("%s  tris %d  size %s  from %s" % [id, old.size() / 3, (hi - lo).snappedf(0.001), lo.snappedf(0.001)])
			for l in rows:
				print("   ", l)
	quit()
