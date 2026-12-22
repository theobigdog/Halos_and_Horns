# Renders the ash daylight pieces (ash_stone.gd and the ground kind "lava_flags") on a grey floor under a bright overcast
# sky, with a player-sized capsule for scale. Run hidden:
#   tools\render_hidden.ps1 -s res://tools/ash_pieces_view.gd '--' --shots=tree,roots --out=pieces
#   --look=1   another Appearance    --low   Low graphics    --t=2.5   seconds in when the picture is taken
# Pictures: tools/previews/<out>_<shot>.png (git-ignored). SHOTS lists the names; no --shots: all of them.
extends SceneTree

const HB = preload("res://scripts/hollow_buildings.gd")
const GroundBlock = preload("res://scripts/ground_block.gd")
const Graphics = preload("res://scripts/graphics.gd")
const Flame = preload("res://scripts/flame_fx.gd")
const SKY := Color("#cfccca")
# shot -> [camera, looks at, field of view]
const SHOTS := {
	"tree": [Vector3(0.5, 2.2, 21.5), Vector3(0, 5.9, 0), 48.0],
	"tree_side": [Vector3(18.5, 3.0, 11.5), Vector3(0, 5.9, 0), 48.0],
	"roots": [Vector3(3.6, 1.7, 7.0), Vector3(0.4, 1.7, 0), 60.0],
	"trunk": [Vector3(-1.5, 2.6, 7.0), Vector3(-0.1, 4.3, 0), 55.0],
	"slabs": [Vector3(0, 3.2, 9.5), Vector3(0, 0.6, 0), 50.0],
	"hollow": [Vector3(3.2, 1.7, 5.6), Vector3(1.6, 0.9, 0), 60.0],
	"ledges": [Vector3(1.0, 3.6, 9.5), Vector3(0, 1.0, 0), 55.0],
	"pillar": [Vector3(1.0, 1.8, 10.0), Vector3(0, 3.9, 0), 52.0],
	"flags": [Vector3(0, 3.6, 4.2), Vector3(0, 0, 0.2), 55.0],
	"flags_low": [Vector3(0, 1.6, 7.5), Vector3(0, 0.2, -1.0), 60.0],
	"grass": [Vector3(0, 1.6, 4.4), Vector3(0, 0.15, 0), 55.0],
	"fires": [Vector3(0, 1.6, 4.4), Vector3(0, 0.2, 0), 55.0],
	"scene": [Vector3(0.4, 1.9, 15.0), Vector3(0.6, 3.6, 0), 62.0],
}

var vp: SubViewport
var stage: Node3D
var look := 0
var ground := "lava_flags"   # (--ground=marble: another kind in its place, to compare)


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	look = int(args.get("look", "0"))
	ground = str(args.get("ground", ground))
	Graphics.quality = 0 if args.has("low") else 2
	DirAccess.make_dir_recursive_absolute("res://tools/previews")
	vp = SubViewport.new()
	vp.size = Vector2i(1600, 900)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_DISABLED if args.has("low") else Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(vp)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = SKY
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = SKY
	e.ambient_light_energy = 0.85
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC   # (as graphics.gd's)
	e.tonemap_exposure = 1.05
	e.tonemap_white = 6.0
	e.ssao_enabled = not args.has("low")
	e.ssao_radius = 1.2
	e.ssao_intensity = 1.6
	e.glow_enabled = true   # (as graphics.gd's: it shows up any point that comes out as no number at all)
	e.glow_intensity = 0.55
	e.glow_bloom = 0.04
	e.glow_hdr_threshold = 0.95
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	e.fog_enabled = true
	e.fog_light_color = SKY
	e.fog_density = 0.004
	we.environment = e
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 38, 0)
	sun.light_color = Color(1.0, 0.98, 0.95)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.shadow_blur = 2.5
	sun.directional_shadow_max_distance = 60.0
	vp.add_child(sun)
	var cam := Camera3D.new()
	vp.add_child(cam)
	cam.current = true
	stage = Node3D.new()
	vp.add_child(stage)
	var names: Array = str(args["shots"]).split(",") if args.has("shots") else SHOTS.keys()
	for s: String in names:
		if not SHOTS.has(s):
			print("no shot ", s)
			continue
		for c in stage.get_children():
			c.free()
		_floor(Color("#8d8988"))
		call("_set_" + {"tree_side": "tree", "roots": "tree", "trunk": "tree", "hollow": "slabs", "flags_low": "flags"}.get(s, s))
		cam.position = SHOTS[s][0]
		cam.fov = SHOTS[s][2]
		cam.look_at(SHOTS[s][1])
		if args.has("from"):   # (--from=x,y,z --at=x,y,z: a camera of your own)
			var pv := Array(str(args["from"]).split(",")).map(func(q): return float(q))
			var av := Array(str(args.get("at", "0,1,0")).split(",")).map(func(q): return float(q))
			cam.position = Vector3(pv[0], pv[1], pv[2])
			cam.look_at(Vector3(av[0], av[1], av[2]))
		var until := Time.get_ticks_msec() + int(float(args.get("t", "0.6")) * 1000.0)
		for f in 12:
			await process_frame
		while Time.get_ticks_msec() < until:
			await process_frame
		vp.get_texture().get_image().save_png("res://tools/previews/%s_%s.png" % [str(args.get("out", "pieces")), s])
		print("saved ", s)
	OS.kill(OS.get_process_id())   # (quit() can hang after drawing big models: make_thumbs.gd)


func _floor(c: Color) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(120, 120)
	mi.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	mi.material_override = m
	mi.position.y = -0.002
	stage.add_child(mi)


func _put(kind: String, at: Vector3, yaw := 0.0, sc := Vector3.ONE) -> Node3D:
	var n := HB.make(kind, look)
	n.position = at
	n.rotation_degrees.y = yaw
	n.scale = sc
	stage.add_child(n)
	return n


func _flag(at: Vector3, sz: Vector3, yaw := 0.0) -> void:
	var n := GroundBlock.make(ground, sz)
	n.position = at
	n.rotation_degrees.y = yaw
	stage.add_child(n)


# An angel's size: 0.35 m round, 1.8 m tall.
func _man(at: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var c := CapsuleMesh.new()
	c.radius = 0.35
	c.height = 1.8
	mi.mesh = c
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.35, 0.55, 0.85)
	mi.material_override = m
	mi.position = at + Vector3(0, 0.9, 0)
	stage.add_child(mi)


func _set_tree() -> void:
	_put("stone_tree", Vector3.ZERO)
	_man(Vector3(-3.2, 0, 4.2))
	_man(HB.AshStone.hollows()[0])


func _set_slabs() -> void:
	_put("slab_mound_small", Vector3(-4.0, 0, 0.6))
	_put("slab_mound_large", Vector3(1.4, 0, 0))
	_man(Vector3(-1.9, 0, 1.8))
	_man(Vector3(1.4, 0, 0) + (HB.AshStone.hollows("slab_mound_large")[0] as Vector3))


func _set_ledges() -> void:
	_put("slab_ledge_low", Vector3(-4.6, 0, 1.0))
	_put("slab_ledge_mid", Vector3(0.4, 0, 1.0))
	_put("slab_ledge_high", Vector3(5.65, 0, 0.75))
	_put("slab_ledge_low", Vector3(-4.6, 0, -2.5), 180)
	_man(Vector3(-4.6, 0.9, 1.0))
	_man(Vector3(-1.0, 0, 3.6))


func _set_pillar() -> void:
	_put("stone_pillar_leaning", Vector3.ZERO)
	_put("stone_pillar_leaning", Vector3(4.6, 0, -2), 150)
	_man(Vector3(-2.2, 0, 0.8))


func _set_flags() -> void:
	for i in 3:
		for j in 4:
			_flag(Vector3(i * 4 - 4, 0, j * 4 - 8), Vector3(4, 0.1, 4))
	if ground == "lava_flags":   # (a pool beside the path: do they join?)
		var n := GroundBlock.make("lava_pool", Vector3(4, 0.1, 6))
		n.position = Vector3(-5.6, -0.03, 1)
		stage.add_child(n)
	_man(Vector3(-1.6, 0.1, -1.0))


func _set_grass() -> void:
	_flag(Vector3(0, 0, 0), Vector3(8, 0.1, 6))
	_put("flame_grass", Vector3(-1.2, 0.1, 0.3))
	_put("flame_grass", Vector3(-0.3, 0.1, -0.5), 70)
	_put("flame_grass_strip", Vector3(1.6, 0.1, 0.6), 15)
	_put("flame_grass", Vector3(2.6, 0.1, -1.6), 200)
	_man(Vector3(-3.0, 0.1, -1.0))


# What there was before (is any of it the picture's grass?): cinder grass, the hellfire edging, a row of FlameFX.
func _set_fires() -> void:
	_flag(Vector3(0, 0, 0), Vector3(8, 0.1, 6))
	_put("evil_grass", Vector3(-2.0, 0.1, 0.3))
	_put("evil_grass_tall", Vector3(-1.0, 0.1, 0.0))
	var ed := GroundBlock.make("edge_hellfire", Vector3(2, 0.3, 0.4))
	ed.position = Vector3(0.6, 0.1, 0.4)
	stage.add_child(ed)
	var st := Flame.begin()
	Flame.bed(st, Vector3(2.6, 0.1, 0), 0.8, 0.8, 0.4, 0.3, {"n": 9})
	stage.add_child(Flame.commit(st, "hell"))


# The picture's foreground, put together roughly.
func _set_scene() -> void:
	for i in 5:
		_flag(Vector3(0.4 - i * 0.5, 0, 12 - i * 3.0), Vector3(3.4, 0.1, 3.0), 0)
	_put("stone_tree", Vector3(1.0, 0, -2.0))
	_put("stone_pillar_leaning", Vector3(7.2, 0, 5.0), 20)
	_put("slab_mound_small", Vector3(-2.9, 0, 9.2), 15)
	_put("slab_mound_large", Vector3(-7.0, 0, 3.0), 40)
	_put("slab_ledge_low", Vector3(5.0, 0, 9.0), 5)
	_put("slab_ledge_low", Vector3(5.6, 0, 3.6), -8)
	_put("slab_mound_small", Vector3(3.4, 0, 3.4), 100)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for p: Vector2 in [Vector2(-1.8, 5.6), Vector2(-2.8, 5.0), Vector2(-1.6, 7.0), Vector2(2.4, 6.4), Vector2(3.2, 6.0), Vector2(2.6, 11.0), Vector2(-3.6, 11.4), Vector2(-4.4, 7.0),
			Vector2(-0.2, 3.6), Vector2(-1.4, 3.2), Vector2(1.2, 3.8), Vector2(2.4, 9.8), Vector2(-5.2, 5.8), Vector2(5.6, 6.2), Vector2(-3.4, 2.4), Vector2(-4.4, 1.6), Vector2(6.0, 0.6), Vector2(7.2, 1.0)]:
		_put("flame_grass", Vector3(p.x, 0.02, p.y), rng.randf() * 360.0)
	_put("flame_grass_strip", Vector3(0.6, 0.1, 9.0), 80)
	_put("flame_grass_strip", Vector3(6.6, 0.9, 7.4), 10)
	_man(Vector3(-0.6, 0.1, 5.0))
