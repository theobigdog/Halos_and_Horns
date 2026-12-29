# Every Legendary piece as it moves: the same moments from close by (as in the Wardrobe) and from hunting distance, many pieces at once.
#   tools/render_hidden.ps1 --fixed-fps 30 -s res://tools/legend_view.gd '--' --crowns=all --from=4 --step=0.8 --count=8
#   (--fixed-fps 30 makes every frame a thirtieth of a second of the shaders' TIME, however slow the graphics card)
#   --crowns  crown ids, or all: every Legendary crown, on the head of the skin it comes with (else the team's plain one, or --worn)
#   --sets    outfits by their head's name, or all: every skin with a Legendary part, alive: breathing, wings moving, its aura on
#   --run     1: the outfits run instead of standing
#   --shots   crowns: front, three, side, back, above, macro, game; outfits: card, back, game. game is 8 m off, pixel for pixel as on a
#             1440p screen (200 x 200 of it)
#   --from    TIME of the first picture, --step seconds between two, --count how many
#   --tile    pixels a picture (300; game always 200)      --light day or night      --tag a word before the file names
#   --worn    a head for every crown       --low 1: as on Low       --cost 1: no pictures: triangles and meshes of each crown
#   --cards   crowns: their Wardrobe cards alone, as the baker draws them; --trails 1: the blessings and flames alone
#   --bench   crowns: what sixteen of each cost the graphics card
#   --still   1: the outfits' bones held still and no aura (a part worn alone has none), so only what is drawn by shaders moves
# Pictures: tools/previews/legend/<tag><id>_<shot>_000.png
extends SceneTree

const Bodies = preload("res://scripts/bodies.gd")
const Characters = preload("res://scripts/characters.gd")
const SetAuras = preload("res://scripts/set_auras.gd")
const PieceCache = preload("res://scripts/piece_cache.gd")
const Effects = preload("res://scripts/effects.gd")
const Tiers = preload("res://scripts/loot_tiers.gd")

# [yaw round it from the front, how high over it (a share of the distance), how far (0: it fills the picture), field of view, how far under it to look]
const SHOTS := {
	"front": [0.0, 0.1, 0.0, 30.0, 0.0], "three": [-0.6, 0.3, 0.0, 30.0, 0.0], "wide": [-0.6, 0.22, -1.7, 30.0, -0.3], "side": [-PI / 2, 0.1, 0.0, 30.0, 0.0], "back": [PI - 0.35, 0.3, 0.0, 30.0, 0.0],
	"above": [-0.4, 1.3, 0.0, 30.0, 0.0], "macro": [-0.35, 0.18, -0.55, 30.0, 0.0], "game": [-0.5, 0.06, 8.0, 12.2, 0.42], "gameback": [PI - 0.4, 0.06, 8.0, 12.2, 0.42],
}
const BODY_SHOTS := {"card": [-0.45, 0.06, 4.6, 30.0], "back": [PI - 0.45, 0.1, 4.6, 30.0], "game": [-0.5, 0.06, 8.0, 18.0], "face": [-0.4, 0.1, 1.7, 26.0], "portrait": [0.3, 0.04, 1.0, 24.0]}

var _light := "day"


func _initialize() -> void:
	_go.call_deferred()


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + name + "="):
			return a.substr(name.length() + 3)
	return def


func _legends(kinds: Array) -> Array:      # [[role, kind, name], ...]
	var out := []
	for id: String in Tiers.TIERS:
		var p := id.split(":")
		if int(Tiers.TIERS[id]) == 4 and p[1] in kinds:
			out.append([p[0], p[1], p[2]])
	return out


func _go() -> void:
	var out := ProjectSettings.globalize_path("res://tools/previews/legend")
	DirAccess.make_dir_recursive_absolute(out)
	PieceCache.dir = "user://body_cache_legend/"      # (never the game's own)
	PieceCache.use_shipped = false
	SetAuras.preview = true
	if _arg("low", "") != "":
		Effects.quality = 0
	_light = _arg("light", "day")
	var g: Node = load("res://scripts/graphics.gd").new()      # (the game's own sky, sun and bloom)
	get_root().add_child(g)
	if _arg("low", "") != "":
		g.apply(0)
	g.set_time_of_day(_light)
	g.env.background_mode = Environment.BG_COLOR
	g.env.background_color = Color(0.3, 0.36, 0.45) if _light == "day" else Color(0.03, 0.035, 0.06)
	if _arg("cards", "") != "":
		await _cards(out, Array(_arg("cards", "").split(",")))
	if _arg("trails", "") != "":
		await _trails(out)
	if _arg("bench", "") != "":
		await _bench(Array(_arg("bench", "").split(",")))
	if _arg("cards", "") + _arg("trails", "") + _arg("bench", "") != "":
		quit()
		return
	var views := []
	var x := 0.0
	var crowns := _arg("crowns", "")
	if crowns != "":
		for e in _legends(["crown"]) if crowns == "all" else Array(crowns.split(",")).map(func(c): return ["demon" if str(c).begins_with("horns") else "angel", "crown", c]):
			views.append_array(_crown(e[0], e[2], x))
			x += 14.0
	var sets := _arg("sets", "")
	if sets != "":
		var names := []
		if sets == "all":
			for e in _legends(["head", "upper", "lower", "body"]):
				if not e[2] in names:
					names.append(e[2])
		else:
			names = Array(sets.split(","))
		for n: String in names:
			views.append_array(await _skin(n, x))
			x += 14.0
	if _arg("cost", "") != "" or views.is_empty():
		OS.kill(OS.get_process_id())
		return
	var from := float(_arg("from", "4.0"))
	var step := float(_arg("step", "0.8"))
	var count := int(_arg("count", "8"))
	for i in 10:
		await process_frame
	var base := maxi(Engine.get_process_frames(), int(from * 30.0))
	print("first picture at %.2f s" % (base / 30.0))
	for f in count:
		while Engine.get_process_frames() < base + int(roundf(step * f * 30.0)):
			await process_frame
		await RenderingServer.frame_post_draw
		for v: Array in views:
			(v[0] as SubViewport).get_texture().get_image().save_png("%s/%s%s_%03d.png" % [out, _arg("tag", ""), v[1], f])
	print("%d pictures of %d views" % [views.size() * count, views.size()])
	OS.kill(OS.get_process_id())


func _view(name: String, at: Vector3, how: Array, far: float, tile: int) -> Array:
	var vp := SubViewport.new()
	vp.size = Vector2i(tile, tile)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_4X
	vp.world_3d = get_root().world_3d
	get_root().add_child(vp)
	var cam := Camera3D.new()
	vp.add_child(cam)
	cam.fov = how[3]
	cam.far = 13.0
	cam.position = at + Vector3(0, float(how[1]), -1.0).normalized().rotated(Vector3.UP, float(how[0])) * far
	cam.look_at(at)
	cam.current = true
	return [vp, name]


func _crown(role: String, id: String, x: float) -> Array:
	var who := _arg("worn", "")
	var info := {}
	if who == "":
		who = "AngelNovice" if role == "angel" else "DemonBrawler"
		for t in Characters.tall_names(role):
			if Characters.set_crown(t) == id:
				who = t
				break
	var o := Characters.default_outfit(role)
	for s in ["head", "upper", "lower"]:
		o[s] = who
	o["crown"] = id
	o["skin"] = "natural"
	o = Characters.clean_outfit(o, role)
	var b: Node3D = Bodies.make_now(role, o)
	get_root().add_child(b)
	b.position.x = x
	b.process_mode = Node.PROCESS_MODE_DISABLED
	var ap: AnimationPlayer = b.find_children("*", "AnimationPlayer", true, false)[0]
	ap.play("Idle", 0.0)
	ap.seek(0.0, true)
	var worn: Node3D = null
	for ba: BoneAttachment3D in b.find_children("*", "BoneAttachment3D", true, false):
		if ba.bone_name == "head" and ba.get_child_count() > 0:
			worn = ba.get_child(0)
	var box := AABB()
	var tris := 0
	var meshes := 0
	for mi: MeshInstance3D in worn.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		meshes += 1
		for s in mi.mesh.get_surface_count():
			var ar: Array = mi.mesh.surface_get_arrays(s)
			tris += (ar[Mesh.ARRAY_INDEX].size() if ar[Mesh.ARRAY_INDEX] != null else ar[Mesh.ARRAY_VERTEX].size()) / 3
		var gb := mi.global_transform * mi.mesh.get_aabb()
		box = gb if box.size == Vector3.ZERO else box.merge(gb)
	print("%s on %s: %d triangles, %d meshes, %.2f x %.2f x %.2f m" % [id, who, tris, meshes, box.size.x, box.size.y, box.size.z])
	var out := []
	for shot in _arg("shots", "three,game").split(","):
		var how: Array = SHOTS[shot]
		var at := box.get_center()
		var far := float(how[2])
		if far <= 0.0:
			var wide := maxf(box.size.y, maxf(box.size.x, box.size.z) * 0.95) * (1.12 if far == 0.0 else -far)
			far = wide * 0.5 / tan(deg_to_rad(float(how[3]) * 0.5)) + box.size.z * 0.35
			at.y -= float(how[4]) * box.size.y      # (wide: room over it for what it throws up)
		else:
			at.y -= float(how[4])
		out.append(_view("%s_%s" % [id, shot], at, how, far, 200 if shot.begins_with("game") else int(_arg("tile", "300"))))
	return out


func _skin(who: String, x: float) -> Array:
	var role := "angel"
	for t in Characters.tall_names("demon"):
		if t == who:
			role = "demon"
	var o := Characters.default_outfit(role)
	for s in ["head", "upper", "lower"]:
		o[s] = who
	o["crown"] = Characters.set_crown(who)
	o["skin"] = "natural"
	for e in Characters.matching_sets(role):
		if Characters.body_piece(str((e[1] as Dictionary)["head"])) == who:
			o = (e[1] as Dictionary).duplicate()
	var b: Node3D = Characters._build(role, o, Bodies.BODY_HEIGHT)
	b.scale = Vector3.ONE * Bodies.scale_for(role)
	var mover := Node3D.new()
	get_root().add_child(mover)
	mover.position.x = x
	mover.add_child(b)
	Characters.finish(b)
	if b.get("wings_open") != null and _arg("run", "") == "":
		b.wings_open = true
	await process_frame
	var ap: AnimationPlayer = b.find_children("*", "AnimationPlayer", true, false)[0]
	if _arg("still", "") != "":
		if b.has_node("SetAura"):
			b.get_node("SetAura").free()
		b.process_mode = Node.PROCESS_MODE_DISABLED
		ap.play("Idle", 0.0)
		ap.seek(0.0, true)
	var out := []
	for shot in _arg("shots", "card,game").split(","):
		var how: Array = BODY_SHOTS[shot]
		var at := Vector3(x, 1.1 * Bodies.scale_for(role), 0.0)
		if shot in ["face", "portrait"]:
			for ba: BoneAttachment3D in b.find_children("*", "BoneAttachment3D", true, false):
				if ba.bone_name == "head":
					at = Vector3(x, ba.global_position.y + 0.12, 0.0)
		out.append(_view("%s_%s" % [who, shot], at, how, how[2], 300 if shot == "game" else int(_arg("tile", "300"))))
	return out


# These crowns' Wardrobe cards, drawn as tools/bake_wardrobe.gd draws them, and written beside the films.
func _cards(out: String, ids: Array) -> void:
	var Pieces = load("res://scripts/wardrobe_pieces.gd")
	var thumbs = load("res://scripts/outfit_thumbs.gd").new()
	thumbs.use_disk = false
	get_root().add_child(thumbs)
	await process_frame
	for id: String in ids:
		var show := "head" if Characters.TALL.has(id) else "crown"
		var role := "demon" if id.begins_with("horns") or id in Characters.tall_names("demon") else "angel"
		var o: Dictionary = Pieces.swap_outfit(role, "head", id) if show == "head" else Pieces.piece_outfit(role, "crown", id)
		var model: Node3D = Pieces.build(role, o, "all")
		Pieces.show_only(model, show)
		var img: Image = await thumbs.shoot_card(model, show, o)
		if img == null or img.is_empty():
			print("NO CARD %s" % id)
		else:
			img.save_png(out + "/%scard_%s.png" % [_arg("tag", ""), id])


# Every Legendary blessing and flame as its Wardrobe card shows it live (BlessingPreview), its clock stepped by hand.
func _trails(out: String) -> void:
	var Blessing = load("res://scripts/blessing_preview.gd")
	for e: Array in _legends(["trail"]):
		var vp: SubViewport = Blessing.new(e[2], "demon", Characters.trail_color(e[0], {"trail": e[2]})) if e[0] == "demon" else Blessing.new(e[2])
		get_root().add_child(vp)
		vp.size = Vector2i(300, 300)
		vp.transparent_bg = false
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		for c in vp.get_children():
			if c is WorldEnvironment:
				c.environment.background_mode = Environment.BG_COLOR
				c.environment.background_color = Color("#0d0b1c")
		vp.set_process(false)
		for i in 12:
			for s in 8 if i > 0 else 70:
				await process_frame
				vp._process(1.0 / 60.0)
			await RenderingServer.frame_post_draw
			vp.get_texture().get_image().save_png(out + "/trail_%s_card_%03d.png" % [e[2], i])
		vp.queue_free()
		await process_frame


# What sixteen of a crown cost the graphics card, close enough to fill a 1920 x 1080 picture (four rows, 1.5 m to 4 m off): the
# middle of 240 frames' milliseconds, the empty scene's taken off. Run it on both versions and compare; the numbers alone say little.
func _bench(ids: Array) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var vp := SubViewport.new()
	vp.size = Vector2i(1920, 1080)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(vp)
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 35, 0)
	sun.shadow_enabled = true
	vp.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 60
	vp.add_child(cam)
	cam.current = true
	var bare := 0.0
	for id: String in [""] + ids:
		var all := Node3D.new()
		vp.add_child(all)
		if id != "":
			var role := "demon" if id.begins_with("horns") else "angel"
			var hull: PackedVector3Array = Characters.crown_hull(id, role, Characters.tall_script("DemonBrawler" if role == "demon" else "AngelNovice"))
			for i in 16:
				var c: Node3D = Characters._crown_for(id, role, false, hull)
				all.add_child(c)
				var off := 1.5 + 0.8 * float(i / 4)
				c.position += Vector3((i % 4 - 1.5) * off * 0.42, (0.36 - 0.24 * float(i / 4)) * off - 0.2, -off)
		var ms := []
		for i in 300:
			await process_frame
			if i >= 60:
				ms.append(RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid()))
		ms.sort()
		var mid: float = ms[ms.size() / 2]
		if id == "":
			bare = mid
		print("BENCH %s %.3f ms" % [id if id != "" else "(empty)", mid - (bare if id != "" else 0.0)])
		all.free()
	vp.queue_free()
