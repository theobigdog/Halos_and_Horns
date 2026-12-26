# The conveyor belt and the big wheel in a bare test room (Dec 25): the belt with goods on it and a wall across it, one hatch
# for both teams (front lane) and one for demons only (back lane), an angel-sized and a demon-sized figure for scale; and the
# wheel with its deck. Real props on both, riding by the rides' own code. Every picture in one go. Run hidden:
#   tools\render_hidden.ps1 -s res://tools/movers_view.gd '--' --shots=belt,lane,close,wheel,deck,cabin --look=0
# writes tools/previews/movers_<shot>_<look>.png, at the wall-clock moment --t=N (s, default 21).
#   --shots=all, or some of SHOTS   --look=0..3, or "all" (each look's own picture)   --color=#336699   --low (Low graphics)
#   --pos=x,y,z --at=x,y,z --fov=60 --only=belt|wheel|carousel --out=name   one picture from anywhere
#   --scale=x,y,z   the piece's size
#   --film=6        that many moments, 1/30 s apart, side by side, of --crop=x,y,w,h (in the 1600 x 1000 picture), three times as
#                   big: does anything sparkle as it moves? Prints how much a pixel changes from one to the next, at --msaa=0..2
#   --cost          no pictures: what the piece costs to draw from there, 1920 x 1080 (shown and hidden by turns, the middle
#                   one of many). Add --gpu-index 1 before -s for the built-in graphics; compare with --shots=car_near
extends SceneTree

const HollowBuildings = preload("res://scripts/hollow_buildings.gd")
const Rides = preload("res://scripts/rides.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const Graphics = preload("res://scripts/graphics.gd")

# name: [which piece, camera, looking at, fov, the cabin those two are measured from (its pin)]
const SHOTS := {
	"belt": ["belt", Vector3(-2.2, 3.1, 10.2), Vector3(0.1, 0.9, 0), 50],
	"side": ["belt", Vector3(-1.2, 1.15, 5.6), Vector3(-1.0, 0.55, 0), 50],
	"lane": ["belt", Vector3(-2.4, 1.6, 1.9), Vector3(2.0, 0.95, 1.4), 60],
	"small": ["belt", Vector3(-2.6, 1.8, -1.9), Vector3(2.0, 0.95, -1.45), 60],
	"close": ["belt", Vector3(-1.6, 1.45, 2.75), Vector3(-0.75, 0.55, 1.45), 48],
	"bend": ["belt", Vector3(6.6, 2.3, 3.4), Vector3(3.9, 0.5, 0.2), 50],
	"top": ["belt", Vector3(0, 13.0, 0.01), Vector3(0, 0, 0), 50],
	"beside": ["belt", Vector3(-2.3, 1.62, 3.35), Vector3(-1.7, 0.6, 1.5), 62],        # (somebody standing next to it)
	"six": ["belt", Vector3(-3.2, 1.62, 8.3), Vector3(-1.4, 0.5, 1.5), 34],             # (...and from 6 m away)
	"panel": ["belt", Vector3(-1.95, 0.62, 3.75), Vector3(-1.45, 0.3, 2.3), 52],
	"panel2": ["belt", Vector3(0.15, 0.5, 3.3), Vector3(-0.25, 0.3, 2.3), 52],
	"round": ["belt", Vector3(-5.9, 0.85, 2.3), Vector3(-4.6, 0.3, 0.9), 56],
	"island": ["belt", Vector3(-1.9, 2.1, 0.35), Vector3(-0.2, 0.55, -0.1), 62],
	"wheel": ["wheel", Vector3(-11.0, 5.0, 22.5), Vector3(-0.4, 8.6, 0), 55],
	"front": ["wheel", Vector3(0, 7.5, 27.0), Vector3(0, 9.0, 0), 45],
	"deck": ["wheel", Vector3(-4.6, 4.6, 8.6), Vector3(-0.3, 3.1, 1.2), 55],
	"cabin": ["wheel", Vector3(0.82, -0.72, 0.72), Vector3(-0.75, -1.75, -0.55), 85, 2],
	"cabin_out": ["wheel", Vector3(1.6, 4.2, 4.3), Vector3(0, 3.8, 0), 45],
	"under": ["wheel", Vector3(6.4, 1.7, 5.2), Vector3(0, 2.3, 0), 60],
	"hub": ["wheel", Vector3(-3.0, 10.6, 7.5), Vector3(0, 11.65, 0.8), 45],
	"ceiling": ["wheel", Vector3(0.55, -1.0, 0.6), Vector3(-0.25, -0.05, -0.25), 80, 2],
	"floor": ["wheel", Vector3(0.6, -0.55, 0.5), Vector3(-0.15, -2.25, -0.2), 75, 2],
	"end": ["wheel", Vector3(-2.35, -1.0, 1.1), Vector3(-0.8, -1.45, 0.05), 50, 1],       # (a cabin's end wall, close)
	"edge": ["wheel", Vector3(-0.9, 0.2, 2.6), Vector3(0, -0.25, 0.6), 55, 1],             # (its canopy and pin)
	"rim": ["wheel", Vector3(-1.4, 0.9, 2.4), Vector3(-0.1, 0.1, 1.0), 50, 3],
	"stairs": ["wheel", Vector3(-7.4, 1.65, 5.4), Vector3(-3.4, 1.35, 2.7), 58],
	"boards": ["wheel", Vector3(1.5, 4.2, 3.1), Vector3(-0.4, 2.6, 1.7), 62],
	"beneath": ["wheel", Vector3(1.7, 1.6, 4.4), Vector3(-0.5, 2.5, 1.6), 68],
	"foot": ["wheel", Vector3(5.6, 1.3, 3.9), Vector3(4.0, 0.7, 1.9), 52],
	"forty": ["wheel", Vector3(-17.0, 1.7, 36.5), Vector3(0, 9.0, 0), 34],
	"car_near": ["carousel", Vector3(-2.6, 1.9, 7.2), Vector3(-0.6, 2.4, 3.4), 58],     # (what these two are measured against)
	"car_board": ["carousel", Vector3(-1.2, 2.3, 6.9), Vector3(0.0, 3.9, 4.6), 42],
	"car_deck": ["carousel", Vector3(0.3, 2.1, 4.4), Vector3(-1.6, 2.9, 0.4), 72],
}

var _room: Node3D
var _cam: Camera3D


func _initialize() -> void:
	_go.call_deferred()


func _v3(s: String) -> Vector3:
	var p := s.split(",")
	return Vector3(float(p[0]), float(p[1]), float(p[2]))


func _mat(c: Color, rough := 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


func _solid(c: Vector3, s: Vector3, col: Color) -> void:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	cs.shape.size = s
	b.add_child(cs)
	var mi := MeshInstance3D.new()
	mi.mesh = BoxMesh.new()
	mi.mesh.size = s
	mi.material_override = _mat(col)
	b.add_child(mi)
	b.position = c
	_room.add_child(b)


# A loose prop, as main.gd _spawn_prop makes one: rides.gd finds it and takes it along.
var _n := 0
func _goods(kind: String, at: Vector3, turned: float) -> void:
	var b := StaticBody3D.new()
	b.add_to_group("prop")
	b.set_meta("prop_type", kind)
	b.set_meta("prop_index", _n)
	_n += 1
	b.add_child(PropLib.make_visual(kind))
	var cs := CollisionShape3D.new()
	cs.shape = PropLib.make_shape(kind)
	cs.position.y = PropLib.height(kind) * 0.5
	b.add_child(cs)
	b.position = at
	b.rotation.y = turned
	_room.add_child(b)


# A shop dummy, `tall` high, with a halo or horns: only for scale.
func _dummy(at: Vector3, tall: float, angel: bool, turned := 0.0) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = turned
	n.scale = Vector3.ONE * tall / 1.7
	var skin := _mat(Color(0.86, 0.84, 0.8) if angel else Color(0.62, 0.22, 0.2))
	var gold := _mat(Color(0.95, 0.78, 0.35) if angel else Color(0.2, 0.15, 0.15), 0.35)
	var part := func(mesh: Mesh, p: Vector3, r := Vector3.ZERO, m: Material = skin) -> void:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = m
		mi.position = p
		mi.rotation = r
		n.add_child(mi)
	var limb := func(rad: float, long: float) -> CapsuleMesh:
		var c := CapsuleMesh.new()
		c.radius = rad
		c.height = long
		return c
	var head := SphereMesh.new()
	head.radius = 0.12
	head.height = 0.27
	part.call(head, Vector3(0, 1.56, 0))
	part.call(limb.call(0.16, 0.62), Vector3(0, 1.14, 0))
	for s in [-1.0, 1.0]:
		part.call(limb.call(0.075, 0.86), Vector3(s * 0.1, 0.43, 0))
		part.call(limb.call(0.05, 0.62), Vector3(s * 0.25, 1.08, 0), Vector3(0, 0, s * 0.16))
		if not angel:
			var horn := CylinderMesh.new()
			horn.top_radius = 0.004
			horn.bottom_radius = 0.032
			horn.height = 0.16
			part.call(horn, Vector3(s * 0.075, 1.7, 0), Vector3(0, 0, -s * 0.35), gold)
	if angel:
		var ring := TorusMesh.new()
		ring.inner_radius = 0.11
		ring.outer_radius = 0.14
		part.call(ring, Vector3(0, 1.8, 0), Vector3(0.12, 0, 0), gold)
	_room.add_child(n)


func _belt_room(look: int, args: Dictionary) -> void:
	var r: Node3D = HollowBuildings.make("conveyor_belt", look)
	if args.has("scale"):
		r.scale = _v3(args["scale"])
	if args.has("color"):
		Rides.recolor(r, Color(args["color"]))
	Rides.set_still(r, true)   # (all of it where it is put: a belt that has always run has long had its big things at a wall)
	_room.add_child(r)
	var p = r.path
	if not args.has("scale"):
		var c := Color(0.78, 0.74, 0.68)
		# a wall across it at x = 2, 1.1 m wide by 1.3 m clear in front, 0.55 m wide at the back
		var h := 3.2
		var t := 0.2
		var front: float = p.bend
		var top: float = p.top
		_solid(Vector3(2, h * 0.5, front + 0.55 + 1.6), Vector3(t, h, 3.2), c)
		_solid(Vector3(2, h * 0.5, 0.5 * (front - 0.55 - front + 0.275)), Vector3(t, h, 2.0 * front - 0.55 - 0.275), c)
		_solid(Vector3(2, h * 0.5, -front - 0.275 - 1.6), Vector3(t, h, 3.2), c)
		_solid(Vector3(2, (top + 1.3 + h) * 0.5, front), Vector3(t, h - top - 1.3, 1.1), c)
		_solid(Vector3(2, (top + 1.3 + h) * 0.5, -front), Vector3(t, h - top - 1.3, 0.55), c)
	for g: Array in [["barrel", 23.0, -0.05, 0.0], ["apple", 2.9, 0.35, 0.0], ["crate", 5.5, 0.0, 0.0], ["bench", 8.9, 0.0, 0.0], ["barrel", 12.4, 0.0, 0.0], ["apple", 13.2, 0.0, 0.0],
			["crate", 18.9, 0.05, 0.25], ["bench", 21.0, 0.0, 0.0]]:
		_goods(g[0], p.at(g[1], g[2], p.top), p.yaw(g[1]) + float(g[3]))
	_dummy(Vector3(-3.9, 0, 3.5), 1.7, true, 0.4)
	_dummy(p.at(14.5, 0.0, p.top), 1.7 * 0.66, false, -PI * 0.5)
	_dummy(Vector3(-4.6, 0, 3.3), 1.7 * 0.66, false, 0.4)


func _wheel_room(look: int, args: Dictionary) -> void:
	var r: Node3D = HollowBuildings.make("big_wheel", look)
	if args.has("scale"):
		r.scale = _v3(args["scale"])
	if args.has("color"):
		Rides.recolor(r, Color(args["color"]))
	_room.add_child(r)
	var p = r.path
	for g: Array in [[0, "crate", Vector3(-0.35, 0, -0.2)], [2, "barrel", Vector3(-0.35, 0, -0.2)], [1, "barrel", Vector3(0.3, 0, 0.1)], [3, "bench", Vector3(0, 0, -0.2)], [9, "barrel", Vector3(-0.3, 0, 0)], [6, "crate", Vector3(0.2, 0, 0)]]:
		if int(g[0]) < p.count:
			_goods(g[1], p.pin(g[0], 0.0) + (g[2] as Vector3) + Vector3.DOWN * 2.25, 0.0)
	_dummy(Vector3(-1.2, 2.6, 2.3), 1.7, true, 2.4)
	_dummy(Vector3(3.9, 0, 3.6), 1.7, true, 0.3)
	_dummy(Vector3(4.7, 0, 3.4), 1.7 * 0.66, false, 0.3)


func _carousel_room(look: int) -> void:
	_room.add_child(HollowBuildings.make("carousel", look))


func _tris(n: Node) -> int:
	var t := 0
	for c in n.find_children("*", "GeometryInstance3D", true, false):
		if c is MeshInstance3D and c.mesh != null:
			t += c.mesh.get_faces().size() / 3
		elif c is MultiMeshInstance3D:
			t += c.multimesh.mesh.get_faces().size() / 3 * c.multimesh.instance_count
	return t


func _film(vp: SubViewport, many: int, crop: Rect2i, file: String) -> void:
	var t0 := Rides.preview_time
	var strip := Image.create_empty(crop.size.x * 3 * mini(many, 3), crop.size.y * 3 * ceili(many / 3.0), false, Image.FORMAT_RGB8)
	var last: Image = null
	var change := 0.0
	for i in many:
		Rides.preview_time = t0 + i / 30.0
		for f in 4:
			await process_frame
		var img := vp.get_texture().get_image().get_region(crop)
		img.convert(Image.FORMAT_RGB8)
		if last != null:
			var a := img.get_data()
			var b := last.get_data()
			var sum := 0
			for k in a.size():
				sum += absi(a[k] - b[k])
			change += float(sum) / a.size()
		last = img
		var big: Image = img.duplicate()
		big.resize(crop.size.x * 3, crop.size.y * 3, Image.INTERPOLATE_NEAREST)
		strip.blit_rect(big, Rect2i(Vector2i.ZERO, big.get_size()), Vector2i(i % 3, i / 3) * big.get_size())
	Rides.preview_time = t0
	strip.save_png(file)
	print("change from one moment to the next: %.2f of 255; wrote %s" % [change / maxi(many - 1, 1), file])


func _cost(vp: SubViewport, what: String) -> void:
	var piece: Node3D = _room.get_child(0)
	var took := [[], []]
	for turn in 10:
		piece.visible = turn % 2 == 0
		for f in 26:
			await process_frame
			if f > 5:   # (the card answers a few frames late)
				took[turn % 2].append(RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid()))
	piece.visible = true
	for t: Array in took:
		t.sort()
	var on: float = took[0][took[0].size() / 2]
	var off: float = took[1][took[1].size() / 2]
	print("cost of %s: %.2f ms (%.2f with it, %.2f without)" % [what, on - off, on, off])


func _go() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	if args.has("low"):
		Graphics.quality = 0
	Rides.preview_time = 1766700000.0 + float(args.get("t", "21"))
	var vp := SubViewport.new()
	vp.size = Vector2i(1600, 1000)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][int(args.get("msaa", "2"))]
	get_root().add_child(vp)
	if args.has("cost"):
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		vp.size = Vector2i(1920, 1080)
		RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
	var stage := Node3D.new()
	vp.add_child(stage)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	var e := env.environment
	e.background_mode = Environment.BG_SKY
	e.sky = Sky.new()
	e.sky.sky_material = ProceduralSkyMaterial.new()
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.9
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.4
	e.ssao_enabled = true
	stage.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.shadow_enabled = true
	sun.light_energy = 1.1
	stage.add_child(sun)
	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	ground.mesh.size = Vector2(200, 200)
	ground.material_override = _mat(Color(0.55, 0.54, 0.52))
	ground.position.y = -0.004
	stage.add_child(ground)
	_cam = Camera3D.new()
	_cam.near = 0.05
	stage.add_child(_cam)
	_cam.current = true
	var shots := []
	if args.has("pos"):
		shots.append([str(args.get("out", "own")), [str(args.get("only", "belt")), _v3(args["pos"]), _v3(args.get("at", "0,1,0")), float(args.get("fov", "60"))]])
	else:
		for nm: String in (SHOTS.keys().filter(func(k): return not k.begins_with("car_")) if args.get("shots", "all") == "all" else Array(str(args["shots"]).split(","))):
			if SHOTS.has(nm):
				shots.append([nm, SHOTS[nm]])
	var looks: Array = range(4) if args.get("look", "0") == "all" else [int(args.get("look", "0"))]
	for look: int in looks:
		var built := ""
		for s: Array in shots:
			var shot: Array = s[1]
			if built != shot[0]:
				built = shot[0]
				if _room != null:
					_room.free()
				_room = Node3D.new()
				stage.add_child(_room)
				_n = 0
				var t0 := Time.get_ticks_msec()
				if built == "belt":
					_belt_room(look, args)
				elif built == "carousel":
					_carousel_room(look)
				else:
					_wheel_room(look, args)
				print("%s, look %d: %d triangles, %d ms" % [built, look, _tris(_room.get_child(0)), Time.get_ticks_msec() - t0])
				for f in 12:   # (its goods find their places, its shaders are made)
					await process_frame
			var from := Vector3.ZERO
			if shot.size() > 4:
				from = _room.get_child(0).path.pin(shot[4], _room.get_child(0).own(Rides.now()))
			_cam.fov = shot[3]
			_cam.position = from + shot[1]
			_cam.look_at(from + shot[2], Vector3.FORWARD if absf((shot[2] - shot[1] as Vector3).normalized().y) > 0.99 else Vector3.UP)
			for f in 14:
				await process_frame
			if args.has("cost"):
				await _cost(vp, "%s, look %d" % [s[0], look])
				continue
			if args.has("film"):
				var r: PackedStringArray = str(args.get("crop", "600,300,260,170")).split(",")
				await _film(vp, int(args["film"]), Rect2i(int(r[0]), int(r[1]), int(r[2]), int(r[3])), "res://tools/previews/movers_film_%s_%d.png" % [str(args.get("out", s[0])), look])
				continue
			var file := "res://tools/previews/movers_%s_%d.png" % [s[0], look]
			vp.get_texture().get_image().save_png(file)
			print("wrote " + file)
	quit()
