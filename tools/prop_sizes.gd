# The minimum prop size rule (Ted, Dec 6: "Key / keyring props are far too small"): how much of every prop a
# seeker can see, and which fall short of PropLib.MIN_SEEN.
#   godot --headless -s res://tools/prop_sizes.gd                (lists the props below the minimum)
#   godot --headless -s res://tools/prop_sizes.gd -- --all --out=C:/somewhere/sizes.tsv   (every prop, a table)
#   ... -- --only=dungeon/key,apple
# "Seen" = its silhouette from above plus its bigger one from the side (front or end), each counted "from across
# a room": the prop's own triangles are drawn onto a 1 cm grid, and only 5 cm squares at least half covered count,
# so thin rods and wire count for little. The classic apple, the smallest prop nobody has called too small, shows
# 0.10 m2 (PropLib.MIN_SEEN). Anything PropLib.MIN_LONG (1.5 m) long passes on its length. Measured as the prop is made, so a grown prop (PropLib.GROWN) is measured grown.
# Cheap: about a minute for every prop.
extends SceneTree

const PropLib = preload("res://scripts/prop_library.gd")


func _initialize() -> void:
	_go.call_deferred()


static func _tris(n: Node, xf: Transform3D, out: PackedVector3Array) -> void:
	var t := xf
	if n is Node3D:
		if not (n as Node3D).visible:
			return
		t = xf * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		for v in (n as MeshInstance3D).mesh.get_faces():
			out.append(t * v)
	elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
		var mm: MultiMesh = (n as MultiMeshInstance3D).multimesh
		if mm.mesh != null:
			var f := mm.mesh.get_faces()
			for i in mm.instance_count:
				var it := t * mm.get_instance_transform(i)
				for v in f:
					out.append(it * v)
	for c in n.get_children():
		_tris(c, t, out)


# [fine area, far area] of the triangles seen along the axis that isn't ax or ay.
static func _area(pts: PackedVector3Array, ax: int, ay: int, lo: Vector3) -> Array:
	const CELL := 0.01
	const PER := 5   # (a 5 cm square)
	var g := {}
	for i in range(0, pts.size(), 3):
		var a := Vector2(pts[i][ax] - lo[ax], pts[i][ay] - lo[ay]) / CELL
		var b := Vector2(pts[i + 1][ax] - lo[ax], pts[i + 1][ay] - lo[ay]) / CELL
		var c := Vector2(pts[i + 2][ax] - lo[ax], pts[i + 2][ay] - lo[ay]) / CELL
		var x0 := maxi(0, int(floor(minf(a.x, minf(b.x, c.x)))))
		var x1 := int(floor(maxf(a.x, maxf(b.x, c.x))))
		var y0 := maxi(0, int(floor(minf(a.y, minf(b.y, c.y)))))
		var y1 := int(floor(maxf(a.y, maxf(b.y, c.y))))
		var den := (b.y - c.y) * (a.x - c.x) + (c.x - b.x) * (a.y - c.y)
		for x in range(x0, x1 + 1):
			for y in range(y0, y1 + 1):
				var key := x * 100000 + y
				if g.has(key):
					continue
				var p := Vector2(x + 0.5, y + 0.5)
				var hit := false
				if absf(den) < 1e-9:
					hit = (x1 - x0 + 1) * (y1 - y0 + 1) <= 1
				else:
					var l1 := ((b.y - c.y) * (p.x - c.x) + (c.x - b.x) * (p.y - c.y)) / den
					var l2 := ((c.y - a.y) * (p.x - c.x) + (a.x - c.x) * (p.y - c.y)) / den
					hit = l1 >= -0.02 and l2 >= -0.02 and 1.0 - l1 - l2 >= -0.02
				if hit:
					g[key] = true
	var big := {}
	for key: int in g:
		var bk := (key / 100000) / PER * 100000 + (key % 100000) / PER
		big[bk] = int(big.get(bk, 0)) + 1
	var full := 0
	for bk in big:
		if big[bk] * 2 >= PER * PER:
			full += 1
	return [g.size() * CELL * CELL, full * CELL * CELL * PER * PER]


# {"top", "side", "seen" (far top + far side, m2), "fine" (the same, every cm counted), "size" (the visual's box)}
static func measure(type_name: String) -> Dictionary:
	var v := PropLib.make_visual(type_name)
	var pts := PackedVector3Array()
	_tris(v, Transform3D(), pts)
	v.free()
	if pts.is_empty():
		return {"top": 0.0, "side": 0.0, "seen": 0.0, "fine": 0.0, "size": Vector3.ZERO}
	var lo := pts[0]
	var hi := pts[0]
	for p in pts:
		lo = lo.min(p)
		hi = hi.max(p)
	var top := _area(pts, 0, 2, lo)
	var front := _area(pts, 0, 1, lo)
	var side := _area(pts, 2, 1, lo)
	var far_side := maxf(front[1], side[1])
	return {"top": top[1], "side": far_side, "seen": top[1] + far_side, "fine": top[0] + maxf(front[0], side[0]), "size": hi - lo}


func _go() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	var ids: Array = PropLib.type_names().filter(func(t): return not "#" in t and PropLib.in_palette(t))   # (what can be placed)
	if args.has("only"):
		ids = str(args["only"]).split(",")
	var rows := ["type\tlabel\tseen m2\ttop\tside\tfine\tsize\tgrown"]
	var short := []
	for t: String in ids:
		var m := measure(t)
		rows.append("%s\t%s\t%.3f\t%.3f\t%.3f\t%.3f\t%s\t%.2f" % [t, PropLib.label(t), m["seen"], m["top"], m["side"], m["fine"],
				str((m["size"] as Vector3).snapped(Vector3.ONE * 0.01)), PropLib.grown(t)])
		var sz: Vector3 = m["size"]
		if m["seen"] < PropLib.MIN_SEEN and maxf(sz.x, maxf(sz.y, sz.z)) < PropLib.MIN_LONG:
			short.append("%s (%.3f m2)" % [t, m["seen"]])
	if args.has("out"):
		var f := FileAccess.open(str(args["out"]), FileAccess.WRITE)
		f.store_string("\n".join(rows) + "\n")
		f.close()
	if args.has("all") and not args.has("out"):
		for r in rows:
			print(r)
	print("%d props measured; %d below the minimum (%.2f m2 seen): %s" % [ids.size(), short.size(), PropLib.MIN_SEEN, ", ".join(short)])
	quit()
