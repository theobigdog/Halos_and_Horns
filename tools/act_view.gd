# What E does to a prop, moment by moment and from any side, on one picture: a column a moment, a row a side. From underneath too (a
# negative pitch takes the floor away), which is where holes hide. Run it through render_hidden.ps1:
#   tools\render_hidden.ps1 -s res://tools/act_view.gd '--' --id=sandbox_sandcastle '--at=0,0.3,0.6,1' '--views=30:-50,30:20' --out=E:/x/castle.png
#   --id=     a prop's type, or "building:<kind>#<look>" (still)
#   --at=     seconds into what E does (3.0@2: at the second press, for what isn't the same each time); for one that stays as it is left (a toggle): how far from 1 (as built) to 0 (0..1, as "1-u")
#   --views=  yaw:pitch in degrees, :zoom if wanted (1: the whole prop), :x:y:z a point to look at (m)
#   --more=building:dc_track#1@3,0,0,-22.5|...   more of them beside it: where, and how far turned (degrees)
#   --cell=360x320   --k=1 (its scale)   --fov=30   --size=x,y,z (what to frame, if E makes it bigger)   --dark   --lay=x,y,z (turned over, degrees)
extends SceneTree

const PropLib = preload("res://scripts/prop_library.gd")
const PropAnims = preload("res://scripts/prop_anims.gd")


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	var id := str(args.get("id", "sandbox_sandcastle"))
	var nth := Array(str(args.get("at", "0")).split(",")).map(func(s): return int(s.get_slice("@", 1)) if "@" in s else 1)
	var times := Array(str(args.get("at", "0")).split(",")).map(func(s): return float(s.get_slice("@", 0)))
	var views := Array(str(args.get("views", "30:20")).split(",")).map(func(s): return Array(s.split(":")).map(func(q): return float(q)))
	var cell := Vector2i(int(str(args.get("cell", "360x320")).get_slice("x", 0)), int(str(args.get("cell", "360x320")).get_slice("x", 1)))
	var vp := SubViewport.new()
	vp.size = cell
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	get_root().add_child(vp)
	var root := Node3D.new()
	vp.add_child(root)
	var dark := args.has("dark")
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.05, 0.05, 0.1) if dark else Color(0.45, 0.6, 0.8)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.8, 0.85)
	env.environment.ambient_light_energy = 0.2 if dark else 0.6
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 35, 0)
	sun.shadow_enabled = true
	sun.light_energy = 0.15 if dark else 1.0
	root.add_child(sun)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	floor_mi.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.42, 0.44, 0.46)
	floor_mi.material_override = fm
	floor_mi.position.y = -0.003
	root.add_child(floor_mi)
	var s := Vector3.ONE
	var n: Node3D
	if id.begins_with("building:"):
		var HB: GDScript = load("res://scripts/hollow_buildings.gd")
		var bk := id.substr(9).get_slice("#", 0)
		n = HB.make(bk, int(id.get_slice("#", 1)) if "#" in id else 0)
		s = HB.size(bk)
	else:
		n = PropLib.make_visual(id)
		s = PropLib.dims_of(PropLib.TYPES[id])
	if args.has("size"):
		var f := str(args["size"]).split(",")
		s = Vector3(float(f[0]), float(f[1]), float(f[2]))
	var turned := Node3D.new()
	if args.has("lay"):
		var f := str(args["lay"]).split(",")
		turned.basis = Basis.from_euler(Vector3(deg_to_rad(float(f[0])), deg_to_rad(float(f[1])), deg_to_rad(float(f[2]))))
	turned.scale = Vector3.ONE * float(args.get("k", "1"))
	root.add_child(turned)
	turned.add_child(n)
	for m: String in str(args.get("more", "")).split("|", false):
		var bk := m.get_slice("@", 0).trim_prefix("building:")
		var o: Node3D = load("res://scripts/hollow_buildings.gd").make(bk.get_slice("#", 0), int(bk.get_slice("#", 1))) if m.begins_with("building:") else PropLib.make_visual(bk)
		var f := str(m.get_slice("@", 1)).split(",")
		o.position = Vector3(float(f[0]), float(f[1]), float(f[2]))
		o.rotation.y = deg_to_rad(float(f[3])) if f.size() > 3 else 0.0
		turned.add_child(o)
	var cam := Camera3D.new()
	cam.fov = float(args.get("fov", "30"))
	cam.near = 0.02
	root.add_child(cam)
	cam.current = true
	for f in 4:
		await process_frame
	var an: Node3D = null
	var stays := PropAnims.has_state(id)
	if PropAnims.can_animate(id):
		PropAnims.press(n, id, 1)
		an = n.get_node_or_null("PropAnim")
		for t: Tween in an._tw.values():
			t.kill()
	var sheet := Image.create(cell.x * times.size(), cell.y * views.size(), false, Image.FORMAT_RGBA8)
	var folds := n.get_node_or_null("Fold")   # (a parasol: parasol_fold.gd, Dec 28)
	for i in times.size():
		if folds != null:
			folds.set_physics_process(false)
			folds._pose(times[i])
		if an != null:
			if not an.has_method("_tool_act_at") or not (stays or an._tool_kit().TIME.has(PropAnims.kind(id))):
				pass   # (its trick is not one of the kits: only how it stands)
			elif stays:
				an._toggle_to(1.0 - times[i])
			else:
				(an._p["acts"]["Body"] as Node3D).set_meta("n", nth[i])
				an._tool_act_at(times[i])
		for j in views.size():
			var v: Array = views[j]
			var yaw := deg_to_rad(v[0])
			var pitch := deg_to_rad(v[1])
			var to := Vector3(0, s.y * 0.5, 0) if v.size() < 6 else Vector3(v[3], v[4], v[5])
			var far: float = s.length() * 0.62 / tan(deg_to_rad(cam.fov * 0.5)) / (v[2] if v.size() > 2 else 1.0)
			cam.position = to + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * far
			cam.look_at(to, Vector3.UP if absf(v[1]) < 88.0 else Vector3.FORWARD)
			floor_mi.visible = v[1] >= 0.0
			for f in 3:
				await process_frame
			await RenderingServer.frame_post_draw
			var img := vp.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			sheet.blit_rect(img, Rect2i(Vector2i.ZERO, cell), Vector2i(i * cell.x, j * cell.y))
	var out := str(args.get("out", "res://tools/previews/_act.png"))
	print("act_view %s: %s" % [out, error_string(sheet.save_png(out))])
	OS.kill(OS.get_process_id())   # (quit() can hang for minutes after drawing: contact_sheet.gd)
