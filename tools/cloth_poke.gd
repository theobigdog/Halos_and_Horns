# How far what is under a piece of cloth comes out through it while the body moves: the game's own rig, stepped by hand,
# skinned here in numbers. Headless, seconds.
#   godot --headless -s res://tools/cloth_poke.gd -- --who=AngelNovice --cloth=Novice_Skirt --under=Novice_Lower [--moves=run,sprint,jump]
# For every frame and move: each point of a leg is looked at from the middle of that leg at the same height; cloth crossed on
# the way out lies inside the leg, so the leg shows. Prints the share of points that show, the worst and where (at rest).
extends SceneTree

const Bodies = preload("res://scripts/bodies.gd")
const Characters = preload("res://scripts/characters.gd")
const DT := 1.0 / 120.0
const M = preload("res://scripts/tall/tall_figure_m.gd")

var args := {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv := a.substr(2).split("=", true, 1)
			args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_go.call_deferred()


func _go() -> void:
	var who: String = args.get("who", "AngelNovice")
	var o := {"head": who, "upper": args.get("upper", who), "lower": args.get("lower", who), "crown": "", "skin": "natural", "trail": ""}
	var role: String = load(Characters.TALL[who]).ROLE
	o["crown"] = Characters.default_outfit(role)["crown"]
	for move: String in str(args.get("moves", "idle,walk,run,sprint,sneak,hop")).split(","):
		var b := Bodies.make(role, o)
		get_root().add_child(b)
		b.set_process(false)
		var ap: AnimationPlayer = b.find_children("*", "AnimationPlayer", true, false)[0]
		ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		var sk: Skeleton3D = b.find_children("*", "Skeleton3D", true, false)[0]
		sk.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
		await process_frame
		var cloth := _skin_of(sk, args.get("cloth", ""))
		var under := _skin_of(sk, args.get("under", ""))
		if cloth.is_empty() or under.is_empty():
			print("no such mesh; there are: ", sk.find_children("*", "MeshInstance3D", true, false).map(func(m): return str(m.name)))
			quit(1)
			return
		_measure(b, ap, sk, move, role, cloth, under)
		b.free()
	quit()


func _skin_of(sk: Skeleton3D, name: String) -> Dictionary:
	for mi: MeshInstance3D in sk.find_children("*", "MeshInstance3D", true, false):
		if str(mi.name) != name:
			continue
		var a := mi.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var per: int = (a[Mesh.ARRAY_BONES] as PackedInt32Array).size() / v.size()
		return {"v": v, "i": a[Mesh.ARRAY_INDEX], "b": a[Mesh.ARRAY_BONES], "w": a[Mesh.ARRAY_WEIGHTS], "per": per, "skin": mi.skin}
	return {}


func _posed(sk: Skeleton3D, m: Dictionary) -> PackedVector3Array:
	var skin: Skin = m["skin"]
	var t: Array[Transform3D] = []
	for j in skin.get_bind_count():
		var bi := skin.get_bind_bone(j)
		if bi < 0:
			bi = sk.find_bone(skin.get_bind_name(j))
		t.append(sk.get_bone_global_pose(bi) * skin.get_bind_pose(j))
	var out := PackedVector3Array()
	var v: PackedVector3Array = m["v"]
	out.resize(v.size())
	var per: int = m["per"]
	for i in v.size():
		var p := Vector3.ZERO
		for k in per:
			var w: float = m["w"][i * per + k]
			if w > 0.0:
				p += (t[m["b"][i * per + k]] * v[i]) * w
		out[i] = p
	return out


func _measure(b: Node3D, ap: AnimationPlayer, sk: Skeleton3D, move: String, role: String, cloth: Dictionary, under: Dictionary) -> void:
	var base_v := 6.0 if role == "angel" else 6.5
	var vel := {"run": Vector3(0, 0, -base_v), "sprint": Vector3(0, 0, -base_v * 1.6), "walk": Vector3(0, 0, -3), "sneak": Vector3(0, 0, -base_v * 0.45),
			"strafe": Vector3(base_v, 0, 0), "backpedal": Vector3(0, 0, base_v), "jump": Vector3(0, 0, -base_v)}.get(move, Vector3.ZERO) as Vector3
	b.crouching = move == "sneak"
	b._last = b.global_position
	var p := Vector3.ZERO
	var t := 0.0
	var worst := 0.0
	var where := Vector3.ZERO
	var when := 0.0
	var out_n := 0
	var seen := 0
	var next := 0.8
	var v0: PackedVector3Array = under["v"]
	# (only the legs, from the knee's underside up to the hip; not the tail, a sash, a lantern)
	var mine := PackedInt32Array()
	var heart := {"v": PackedVector3Array(), "b": PackedInt32Array(), "w": PackedFloat32Array(), "per": under["per"], "skin": under["skin"]}
	var used := {}
	for i in under["i"]:
		used[i] = true
	var lo := float(args.get("lo", "0.56"))
	for i in used:
		var q0 := v0[i]
		if q0.y < lo or q0.y > 1.12 or absf(q0.x) < 0.02:
			continue
		var c := M.leg_center(signf(q0.x), q0.y)
		if Vector2(q0.x - c.x, q0.z - c.z).length() > 0.13:
			continue
		mine.append(i)
		heart["v"].append(c)
		for k in under["per"]:
			heart["b"].append(under["b"][i * under["per"] + k])
			heart["w"].append(under["w"][i * under["per"] + k])
	while t < 2.0:
		p += vel * DT
		if move in ["jump", "hop"]:
			var at := fmod(t, 0.95)
			p.y = maxf(5.6 * at - 7.5 * at * at, 0.0)
		b.global_position = p
		ap.advance(DT)
		b._process(DT)
		sk.advance(DT)
		t += DT
		if t < next:
			continue
		next += 0.05
		var cv := _posed(sk, cloth)
		var uv := _posed(sk, under)
		var hv := _posed(sk, heart)
		# the cloth's triangles by height (4 cm steps)
		var idx: PackedInt32Array = cloth["i"]
		var tris := {}
		for k in idx.size() / 3:
			var ys := [cv[idx[k * 3]].y, cv[idx[k * 3 + 1]].y, cv[idx[k * 3 + 2]].y]
			for h in range(floori(ys.min() / 0.04), floori(ys.max() / 0.04) + 1):
				if not tris.has(h):
					tris[h] = []
				tris[h].append(k)
		for n in mine.size():
			var q := uv[mine[n]]
			seen += 1
			var far := 0.0
			for h in range(floori(minf(q.y, hv[n].y) / 0.04), floori(maxf(q.y, hv[n].y) / 0.04) + 1):
				for k: int in tris.get(h, []):
					var hit = Geometry3D.segment_intersects_triangle(hv[n], q, cv[idx[k * 3]], cv[idx[k * 3 + 1]], cv[idx[k * 3 + 2]])
					if hit != null:
						far = maxf(far, q.distance_to(hit))
			if far > 0.001:
				out_n += 1
				if far > worst:
					worst = far
					where = v0[mine[n]]
					when = t
	print("%-10s outside %5.2f %%   worst %4.1f cm at rest point %s, t %.2f" % [move, 100.0 * out_n / maxi(seen, 1), worst * 100.0, where.snapped(Vector3.ONE * 0.01), when])
