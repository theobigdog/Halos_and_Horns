# The camouflage demons (scripts/tall/camo/camo_body.gd) in the game's own daylight, each standing at a real wall of the
# game: its matching one, or a wrong one. Run hidden:
#   tools\render_hidden.ps1 -s res://tools/camo_view.gd '--' --shots=stone:man:stone:1:4,... --out=c1
#   a shot: <look>:<man|woman>:<wall>:<level 0-2>:<metres away>[:back|side|three][:low][:night|dusk][:none][:nofig]
#   --w= --h=  the picture's size (default 700 x 900)   --fov= (default 40; the game's own view is about 75)
# Writes tools/previews/camo_<out>_<n>.png
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const GroundBlock = preload("res://scripts/ground_block.gd")
const Characters = preload("res://scripts/characters.gd")
const Bodies = preload("res://scripts/bodies.gd")
const TallRig = preload("res://scripts/tall_rig.gd")
const CB = preload("res://scripts/tall/camo/camo_body.gd")

# look -> [the wall (a ground kind standing up, or "b:<building>:<look>:<depth to its wall>"), the ground at its foot]
const WALLS := {
	"stone": ["border_wall", "paving"], "wood": ["border_palisade", "earth"], "moss": ["hedge_tall", "grass"],
	"brick": ["border_houses", "pavers"], "soot": ["border_obsidian", "hell_cinders"], "sand": ["border_cliff", "sand"],
	"plaster": ["border_cottages", "sidewalk"],
}
const GAP := 24.0
const STAND := 1.5     # how far in front of the wall's middle line it stands

var main: Node
var graphics: Node
var vp: SubViewport
var cam: Camera3D
var args := {}
var body: Node3D
var made := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	_go.call_deferred()


func _map() -> Dictionary:
	var kinds := GroundBlock.KINDS.keys()
	var pieces := [{"type": "angel_spawn", "pos": [0, 0.1, 70]}, {"type": "demon_spawn", "pos": [4, 0.1, 70]}]
	var i := 0
	for k in WALLS:
		var x := (i - 3) * GAP
		pieces.append({"type": "ground", "look": kinds.find(WALLS[k][0]), "pos": [x, 0, 0], "size": [20, 4, 1.2], "rot": [0, 0, 0]})
		pieces.append({"type": "ground", "look": kinds.find(WALLS[k][1]), "pos": [x, 0.02, 12], "size": [22, 0.1, 24], "rot": [0, 0, 0]})
		i += 1
	return {"format": 1, "name": "camo", "author": "tools", "size": 95, "ceiling": 30, "random_props": 0, "ground_color": "#6f8f4e",
			"wall_color": "#5a5148", "time": "day", "weather": "sunny_cloudy", "cycle": 0, "backdrop": "none", "pieces": pieces}


func _go() -> void:
	vp = SubViewport.new()
	vp.size = Vector2i(int(args.get("w", "700")), int(args.get("h", "900")))
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	root.add_child(vp)
	main = load("res://main.tscn").instantiate()
	vp.add_child(main)
	while main.graphics == null or main.world_root == null:
		await process_frame
	main.load_map(MapData.clean(_map()))
	graphics = main.graphics
	var world: Node = main.world_root
	for n: Node in [graphics, world]:
		n.reparent(vp)
	main.free()
	vp.disable_3d = false
	cam = Camera3D.new()
	cam.far = 400.0
	vp.add_child(cam)
	cam.current = true
	print("map built at %d ms" % Time.get_ticks_msec())
	var n := 0
	for s: String in str(args.get("shots", "stone:man:stone:1:4")).split(","):
		await _shot(s, n)
		n += 1
	OS.kill(OS.get_process_id())


func _shot(s: String, n: int) -> void:
	var m := s.split(":")
	graphics.set_time_of_day("night" if "night" in m else "dusk" if "dusk" in m else "day")
	graphics.set_weather("clear" if "clear" in m else "sunny_cloudy")
	graphics.apply(0 if "low" in m else 2)
	if made != ":".join([m[0], m[1], m[3]]):
		made = ":".join([m[0], m[1], m[3]])
		if body:
			body.free()
		CB.level = int(m[3])
		body = make_body(m[0], m[1] == "woman")
		vp.add_child(body)
	body.visible = not "nofig" in m
	var x := (WALLS.keys().find(m[2]) - 3) * GAP
	var far := float(m[4])
	var at := Vector3(x + float(args.get("dx", "0")), 0.12, float(args.get("stand", str(STAND))))
	body.position = at
	body.rotation.y = PI + (PI if "back" in m else PI / 2 if "side" in m else 0.6 if "three" in m else 0.0)
	cam.fov = float(args.get("fov", "40"))
	cam.position = at + Vector3(far * 0.12, 1.45, far)
	cam.look_at(at + Vector3(0, 0.95, 0))
	for f in 20:
		await process_frame
	var path := "res://tools/previews/camo_%s_%d.png" % [str(args.get("out", "x")), n]
	vp.get_texture().get_image().save_png(path)
	print("saved %s %s at %d ms" % [path.get_file(), s, Time.get_ticks_msec()])


# A whole one, straight from the builder (Characters._build_tall's steps), whether or not it is registered yet.
static func make_body(look: String, woman: bool) -> Node3D:
	var rig: Node3D = load("res://scripts/character_rig.gd").new()
	var base := (load(Characters.DIR + Characters.SOURCES["Knight"] + ".glb") as PackedScene).instantiate() as Node3D
	var sk: Skeleton3D = base.find_children("*", "Skeleton3D", true, false)[0]
	for ch in sk.get_children():
		ch.free()
	base.scale = Vector3.ONE * (Bodies.BODY_HEIGHT / Characters.MODEL_HEIGHT)
	base.rotation.y = PI
	rig.add_child(base)
	TallRig.apply(base, TallRig.WOMAN_IN if woman else 0.0)
	Characters._helper_bones(sk)
	base.scale *= Characters.TALL_SIZE
	for slot in ["head", "upper", "lower"]:
		var t0 := Time.get_ticks_msec()
		CB.add(look, woman, sk, slot)
		print("  %s %s: %d ms" % [look, slot, Time.get_ticks_msec() - t0])
	var att := BoneAttachment3D.new()
	att.bone_name = "head"
	sk.add_child(att)
	att.add_child(CB.crown(look, CB.hull(look, woman)))
	var wings: Node3D = CB.wings(look)
	Characters._mount_wings(sk, base, wings)
	rig.tall = true
	rig.tall_body = CB
	rig.setup(base.find_children("*", "AnimationPlayer", true, false)[0], wings, "demon")
	rig.scale = Vector3.ONE * Bodies.scale_for("demon")
	return rig
