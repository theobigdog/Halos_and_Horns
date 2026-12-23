# Crowns up close, one sheet each: from the front, three-quarter, side and back, from above, on two other heads, in the dark,
# at game distance and right up close.
#   powershell -NoProfile -ExecutionPolicy Bypass -File tools/render_hidden.ps1 -s res://tools/crown_view.gd '--' --only=halo_koi,horns_kudu --out=E:/.../built
#   --only   crown ids (default: every crown in Characters.MORE_CROWNS)
#   --out    a folder (default tools/previews/crowns)      --big   only the large close-up (<id>_close.png), no sheet
#   --time   seconds to let it move before the pictures (default 0.4)
extends SceneTree

const Characters = preload("res://scripts/characters.gd")
const Bodies = preload("res://scripts/bodies.gd")

# the heads a crown is tried on: his team's plain man first, then a woman with big hair, then a hood or helmet
const HEADS := {"angel": ["AngelNovice", "PrismaticSeraph", "TallRogueHooded"], "demon": ["DemonBrawler", "HellReceptionist", "TallSkeletonWarrior"]}
const TILE := 480

# [name, which head, body yaw, camera distance, height over the head's bone, look-at height, fov, dark]; a camera distance of
# 0 frames the head and the crown whatever their size, -1 the crown alone (the height is then a share of the distance)
const SHOTS := [
	["front", 0, 0.0, 0.0, 0.05, 0.0, 30.0, false], ["three", 0, -0.65, 0.0, 0.16, 0.0, 30.0, false],
	["side", 0, -PI / 2, 0.0, 0.05, 0.0, 30.0, false], ["back", 0, PI + 0.45, 0.0, 0.14, 0.0, 30.0, false],
	["above", 0, -0.4, 0.0, 0.7, 0.0, 30.0, false], ["head2", 1, -0.4, 0.0, 0.1, 0.0, 30.0, false],
	["head3", 2, -0.4, 0.0, 0.1, 0.0, 30.0, false], ["dark", 0, -0.4, 0.0, 0.1, 0.0, 30.0, true],
	["game", 0, -0.5, 7.0, 0.6, -0.55, 24.0, false], ["close", 0, -0.5, -1.0, 0.3, 0.0, 30.0, false],
]


func _initialize() -> void:
	_go.call_deferred()


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + name + "="):
			return a.get_slice("=", 1)
		if a == "--" + name:
			return "1"
	return def


func _go() -> void:
	var out := _arg("out", ProjectSettings.globalize_path("res://tools/previews/crowns"))
	DirAccess.make_dir_recursive_absolute(out)
	var only := _arg("only", "")
	var big := _arg("big", "") != ""
	var vp := SubViewport.new()
	vp.size = Vector2i(TILE, TILE)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_4X
	vp.own_world_3d = true
	get_root().add_child(vp)
	var root := Node3D.new()
	vp.add_child(root)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sky.sky_material = sm
	e.background_mode = Environment.BG_COLOR
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.4
	env.environment = e
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 160, 0)
	sun.shadow_enabled = true
	root.add_child(sun)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.current = true
	for role in ["angel", "demon"]:
		for c in Characters.MORE_CROWNS[role]:
			var id := str(c[0])
			if only != "" and not id in only.split(","):
				continue
			var bodies := []
			for h in HEADS[role]:
				var o := Characters.default_outfit(role)
				for s in ["head", "upper", "lower"]:
					o[s] = h
				o["crown"] = id
				o["skin"] = "natural"
				var b: Node3D = Bodies.make(role, o)
				root.add_child(b)
				b.set_process(false)
				b.visible = false
				var ap: AnimationPlayer = b.find_children("*", "AnimationPlayer", true, false)[0]
				ap.play("Idle", 0.0)
				ap.seek(0.0, true)
				ap.pause()
				bodies.append(b)
			var tris := 0
			var made: Node3D = load(c[2]).crown(PackedVector3Array())
			for mi in made.find_children("*", "MeshInstance3D", true, false):
				for s in (mi as MeshInstance3D).mesh.get_surface_count():
					tris += (mi as MeshInstance3D).mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX].size() / 3
			var crown_name := str(made.name)
			made.free()
			await create_timer(float(_arg("time", "0.4"))).timeout
			for closeup: bool in ([true] if big else [false, true]):
				vp.size = Vector2i(1000, 1000) if closeup else Vector2i(TILE, TILE)
				var tiles := []
				for shot: Array in SHOTS:
					if closeup and shot[0] != "close":
						continue
					var b: Node3D = bodies[shot[1]]
					for o2: Node3D in bodies:
						o2.visible = o2 == b
					b.rotation.y = shot[2]
					var dark: bool = shot[7]
					e.background_color = Color(0.02, 0.022, 0.035) if dark else Color(0.33, 0.36, 0.42)
					e.ambient_light_energy = 0.12 if dark else 0.8
					sun.light_energy = 0.05 if dark else 1.1
					await process_frame
					var at := Vector3(0, 1.55, 0)
					for ba in b.find_children("*", "BoneAttachment3D", true, false):
						if (ba as BoneAttachment3D).bone_name == "head":
							at = (ba as Node3D).global_position
					at.x = 0.0
					at.z = 0.0
					cam.fov = shot[6]
					cam.position = at + Vector3(0, shot[4], -float(shot[3]))
					cam.look_at(at + Vector3(0, shot[5], 0))
					var worn: Node3D = b.find_child(crown_name, true, false)
					if float(shot[3]) <= 0.0 and worn != null:
						var box := AABB()
						for mi: MeshInstance3D in worn.find_children("*", "MeshInstance3D", true, false):
							var g := mi.global_transform * mi.mesh.get_aabb()
							box = g if box.size == Vector3.ZERO else box.merge(g)
						if float(shot[3]) == 0.0:
							box = box.expand(at + Vector3(0, 0.02, 0))
						var mid := box.get_center()
						var wide := maxf(box.size.y, maxf(box.size.x, box.size.z) * 0.95) * 1.16
						if float(shot[3]) < 0.0:
							wide = maxf(box.size.y * 1.12, maxf(box.size.x, box.size.z) * 0.82)
						var far := wide * 0.5 / tan(deg_to_rad(float(shot[6]) * 0.5)) + box.size.z * 0.3
						cam.position = mid + Vector3(0, shot[4], -1.0).normalized() * far
						cam.look_at(mid)
					for f in 4:
						await process_frame
					await RenderingServer.frame_post_draw
					tiles.append(vp.get_texture().get_image())
				var w: int = vp.size.x
				var cols := 1 if closeup else 5
				var sheet := Image.create(w * cols, w * int(ceil(float(tiles.size()) / cols)), false, tiles[0].get_format())
				for i in tiles.size():
					sheet.blit_rect(tiles[i], Rect2i(0, 0, w, w), Vector2i(i % cols * w, i / cols * w))
				sheet.save_png("%s/%s%s.png" % [out, id, "_close" if closeup else ""])
			print("%s  %d triangles" % [id, tris])
			for b: Node3D in bodies:
				b.queue_free()
			await process_frame
	OS.kill(OS.get_process_id())
