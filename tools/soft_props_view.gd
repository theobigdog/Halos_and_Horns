# Close pictures of a few props or pieces in the game's own light, several views in one run (Dec 27: the pickle, rope, blankets, stickers,
# flowers). Through render_hidden.ps1:
#   -s res://tools/soft_props_view.gd -- --out=pickle "--set=pickle;med_rope" "--shots=a:25:30:2.4;b:200:15:1.6:1"
#   --set=    things side by side at real size, by ";": a prop's type (with its @scale, #state, ^color), "building:kind#look", or a map piece
#             as JSON in {}. "x@@1.5" after a thing's name puts it 1.5 m from the one before instead of by its size
#   --shots=  name:yaw:pitch:distance[:which thing it looks at, from 0; -1 the middle of all][:fov][:height it looks at]
#   --time= --weather= --quality=   as in the game;  --press=N, --wait=frames: E first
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
		var p: Dictionary = MD.clean_piece(JSON.parse_string(id))
		if p.is_empty():
			push_error("no such piece: " + id)
			return [Node3D.new(), 1.0]
		var ed: Node = load("res://scripts/editor.gd").new()
		var n: Node3D = ed._make_node(p)
		ed.free()
		return [n, 1.0]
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
	var x := 0.0
	var at := []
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
	print("done")
	OS.kill(OS.get_process_id())   # (as contact_sheet.gd: quit() can hang a while)
