# Close pictures of a few props or pieces in the game's own light, several views in one run (Dec 27: the pickle, rope, blankets, stickers,
# flowers). Through render_hidden.ps1:
#   -s res://tools/soft_props_view.gd -- --out=pickle "--set=pickle;med_rope" "--shots=a:25:30:2.4;b:200:15:1.6:1"
#   --set=    things side by side at real size, by ";": a prop's type (with its @scale, #state, ^color), "building:kind#look", or a map piece
#             as JSON in {}. "x@@1.5" after a thing's name puts it 1.5 m from the one before instead of by its size
#   --shots=  name:yaw:pitch:distance[:which thing it looks at, from 0; -1 the middle of all][:fov][:height it looks at]
#   --time= --weather= --quality=   as in the game;  --press=N, --wait=frames: E first
#   --job=    a file of several such pictures, JSON [{"out":, "set":, "shots":, ...}, ...], each with its own of the above
#   A blanket piece with "drop": true falls on what stands under it first.
extends SceneTree

const PropLib = preload("res://scripts/prop_library.gd")
const HB = preload("res://scripts/hollow_buildings.gd")
const Graphics = preload("res://scripts/graphics.gd")
const Effects = preload("res://scripts/effects.gd")
const Surfaces = preload("res://scripts/surfaces.gd")

var args := {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var q := int(args.get("quality", "2"))
	Graphics.quality = q
	Effects.quality = q
	_go.call_deferred()


func _thing(id: String) -> Array:   # [node, how wide]
	if id.begins_with("{"):
		var MD = load("res://scripts/map_data.gd")
		var got: Array = MD.clean({"size": 40, "pieces": [JSON.parse_string(id)]})["pieces"]
		if got.is_empty():
			push_error("no such piece: " + id)
			return [Node3D.new(), 1.0]
		if got[0]["type"] == "prop":
			var pt := PropLib.with_color(PropLib.scaled(PropLib.of_piece(got[0]), got[0].get("scale", 1.0)), str(got[0].get("color", "")))
			var pn: Node3D = PropLib.make_visual(pt)
			pn.position = MD.vec(got[0]["pos"])
			pn.rotation = MD.rot_rad(got[0])
			return [pn, 1.0]
		return [load("res://scripts/main.gd")._make_piece(got[0], {}), 1.0]
	if id.begins_with("building:"):
		var kind := id.substr(9)
		var n: Node3D = HB.make(kind.get_slice("#", 0), int(kind.get_slice("#", 1)) if "#" in kind else 0)
		return [n, HB.size(kind.get_slice("#", 0)).x]
	var t := id
	var base := PropLib.base_type(id)
	if "@" in id:
		t = PropLib.scaled(base, float(id.get_slice("@", 1).get_slice("#", 0).get_slice("^", 0)))
	if "#" in id:
		t = PropLib.with_state(t, int(id.get_slice("#", 1).get_slice("^", 0)))
	if "^" in id:
		t = PropLib.with_color(t, "#" + id.get_slice("^", 1))
	return [PropLib.make_visual(t), PropLib.dims(t).x]


func _go() -> void:
	if args.has("job"):
		for j: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(str(args["job"]))):
			args = j
			await _one()
	else:
		await _one()
	print("done")
	OS.kill(OS.get_process_id())   # (as contact_sheet.gd: quit() can hang a while)


func _one() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(int(args.get("w", "1600")), int(args.get("h", "1000")))
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	root.add_child(vp)
	var g := Graphics.new()
	vp.add_child(g)
	g.set_time_of_day(args.get("time", "day"))
	g.set_weather(args.get("weather", "clear"))
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(200, 200)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(str(args.get("floor", "8a8276")))
	gm.roughness = 0.9
	ground.material_override = gm
	ground.position.y = -0.002
	vp.add_child(ground)
	var floor_ := StaticBody3D.new()   # (for what is dropped)
	var fs := CollisionShape3D.new()
	fs.shape = WorldBoundaryShape3D.new()
	floor_.add_child(fs)
	vp.add_child(floor_)
	var x := 0.0
	var at := []
	if args.has("props"):   # (every color of the three flower props, a row each)
		args["set"] = _in_every_color()
	for id: String in str(args.get("set", "pickle")).split(";", false):
		var step := -1.0
		if "@@" in id:
			step = float(id.get_slice("@@", 1))
			id = id.get_slice("@@", 0)
		var t := _thing(id)
		var n: Node3D = t[0]
		x += float(t[1]) * 0.5 if step < 0.0 else step
		n.position = Vector3(x, 0, 0) + (n.position if id.begins_with("{") else Vector3.ZERO)
		if args.has("turn"):
			n.rotation.y = deg_to_rad(float(args["turn"]))
		vp.add_child(n)
		n.set_meta("view_id", id)
		at.append(n)
		if step < 0.0:
			x += float(t[1]) * 0.5 + 0.25
	for i in at.size():
		var n: Node3D = at[i]
		var js := str(n.get_meta("view_id"))
		if js.begins_with("{") and JSON.parse_string(js).get("drop", false):
			await _drop(vp, n, at)
	if args.has("press"):
		var PA = load("res://scripts/prop_anims.gd")
		for f in 5:
			await process_frame
		for n: Node3D in at:
			for k in int(args["press"]):
				PA.press(n, str(n.get_meta("view_id")), k + 1)
		for f in int(args.get("wait", "30")):
			await process_frame
	var cam := Camera3D.new()
	vp.add_child(cam)
	cam.current = true
	DirAccess.make_dir_recursive_absolute("res://tools/previews")
	for sh: String in str(args.get("shots", "a:25:25:3")).split(";", false):
		var s := sh.split(":")
		var which := int(s[4]) if s.size() > 4 and s[4] != "" else -1
		cam.fov = float(s[5]) if s.size() > 5 and s[5] != "" else 40.0
		var mid := Vector3.ZERO
		if which >= 0:
			mid = (at[which] as Node3D).position
		else:
			for n: Node3D in at:
				mid += n.position / at.size()
		mid.y += float(s[6]) if s.size() > 6 else 0.15
		var d := Basis(Vector3.UP, deg_to_rad(float(s[1]))) * Basis(Vector3.RIGHT, -deg_to_rad(float(s[2]))) * Vector3.BACK
		cam.position = mid + d * float(s[3])
		cam.look_at(mid)
		for i in 14:
			await process_frame
		vp.get_texture().get_image().save_png("res://tools/previews/%s_%s.png" % [args.get("out", "soft"), s[0]])
	vp.queue_free()
	await process_frame


# As blanket_props_rows.gd's drop(), without an editor.
func _drop(vp: SubViewport, n: Node3D, at: Array) -> void:
	var B := HB.Blankets
	var D = load("res://scripts/blanket_props_drape.gd")
	for f in 4:
		await physics_frame
	var d: Vector2 = B.cloth_size(n.scale)
	var place := Transform3D(Basis(Vector3.UP, n.rotation.y), n.global_position)
	var meshes := []
	var no := []
	for o: Node3D in at:
		if o == n:
			continue
		meshes.append_array(o.find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool: return m.mesh != null and m.is_visible_in_tree()))
		for b: CollisionObject3D in o.find_children("*", "CollisionObject3D", true, false):
			no.append(b.get_rid())
	var t0 := Time.get_ticks_msec()
	var q: PackedVector3Array = await D.fall(D.field(vp.find_world_3d().direct_space_state, place, d, no, meshes), d)
	print("dropped in %d ms" % (Time.get_ticks_msec() - t0))
	var low := INF
	for e in q:
		low = minf(low, e.y)
	for k in q.size():
		q[k].y -= low
	n.position.y += low - B.UNDER
	n.drape = D.pack(q, d)
	B.fit(n)


func _in_every_color() -> String:
	var FC = load("res://scripts/flower_colors.gd")
	var out := []
	var row := 0
	for t: String in ["flower_pot_geraniums", "flower_vase_roses", "flower_bucket_tulips"]:
		for i in FC.names(t).size():
			var p := {"type": "prop", "prop": t, "pos": [i * 0.5, 0, -row * 0.75]}
			if i > 0:
				p["color"] = FC.hex(t, i)
			out.append(JSON.stringify(p) + "@@0")
		row += 1
	return ";".join(out)
