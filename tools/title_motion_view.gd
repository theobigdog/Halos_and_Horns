# The title screen angel's motion (scripts/open_wings.gd) as pictures: a sheet of every angel, or frames for a loop.
#   tools\render_hidden.ps1 --fixed-fps 60 -s res://tools/title_motion_view.gd '--' --out=<folder> [options]
#   --who=all | SeasonSpring,LanternGuide      heads (the whole set is worn); a+b+c = head, upper and lower of three
#   '--at=2.6'  seconds into the motion ("idle": before it); more than one: '--at=idle,1.0,2.6'
#   --view=front (the title's own side, near) | wide (the title's framing) | side | back | left | near (the upper body);
#                   more than one: a sheet of each
#   --size=400x440  --cols=8  --tag=x     the sheet, <out>/sheetx_front.png: a cell each moment of each angel
#   --part=1/4      only the first quarter of them (render_hidden.ps1 stops a run after 5 minutes)
#   --loop          every 3rd frame of one whole loop of each, <out>/<who>_0000.png
#   --real          the game itself: its menu over it, from the demon's hiding to her wings folded again, and how long the
#                   frames took (--seconds=13, pictures only --from=4.6; --every=6 frames a picture, 0 none; --size=1920x1080).
#                   It shows this PC's own player name and room code: set $env:APPDATA to an empty folder first
#                   The chase's angel spreads hers about 17 s in: --from=16 --seconds=21
#   --cheer         with --real: the chase's angel throws her arms up, as she did until Dec 24 (title_chase.gd's spread_wings)
#   --without       with --real: she only stands there (to compare the frames' times)
#   --jobs=<file>   several of these in one start, a line each (a line's --tag goes into its pictures' names)
extends SceneTree

const Bodies = preload("res://scripts/bodies.gd")
const Characters = preload("res://scripts/characters.gd")
const Stage = preload("res://scripts/title_stage.gd")
const OpenWings = preload("res://scripts/open_wings.gd")

var args := {}
var vp: SubViewport
var stage: Node3D


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_go.call_deferred()


func _go() -> void:
	var out := str(args["out"])
	DirAccess.make_dir_recursive_absolute(out)
	var jobs := str(args.get("jobs", out + "/jobs.txt"))
	if FileAccess.file_exists(jobs):
		for line in FileAccess.get_file_as_string(jobs).split("\n", false):
			args = {"out": out}
			for a in line.strip_edges().split(" ", false):
				var kv := a.trim_prefix("--").split("=", true, 1)
				args[kv[0]] = kv[1] if kv.size() > 1 else "1"
			await _job()
			print("done: " + line)
	else:
		await _job()
	OS.kill(OS.get_process_id())


func _job() -> void:
	if vp != null:
		vp.queue_free()
		await process_frame
	vp = SubViewport.new()
	var wh := str(args.get("size", "1920x1080" if args.has("real") else "400x440")).split("x")
	vp.size = Vector2i(int(wh[0]), int(wh[1]))
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(vp)
	if args.has("real"):
		await _real()
	else:
		vp.own_world_3d = true
		stage = Stage.new()
		stage.still = true
		vp.add_child(stage)
		if not args.has("bare"):
			await stage.build_set()
		await _angels()


func _sets() -> Array:
	for v in (Characters as Script).get_script_constant_map().values():
		if v is Script and "force_owned" in v:
			v.force_owned = true
	var sets := {}
	for s in Characters.matching_sets("angel"):
		sets[s[1]["head"]] = s[1]
	if str(args.get("who", "all")) == "all":
		return sets.keys().map(func(k): return [k, sets[k]])
	return Array(str(args["who"]).split(",")).map(func(w):
		var p: PackedStringArray = w.split("+")
		if p.size() == 1:
			return [w, sets[w]]
		return [w, (sets[p[0]] as Dictionary).merged({"upper": p[1], "lower": p[2]}, true)])


func _angels() -> void:
	var cells := {}   # view -> pictures
	var views := str(args.get("view", "front")).split(",")
	var sets := _sets()
	if args.has("part"):
		var part := str(args["part"]).split("/")
		var each := ceili(sets.size() / float(part[1]))
		sets = sets.slice((int(part[0]) - 1) * each, int(part[0]) * each)
	for s in sets:
		var a := Bodies.make_now("angel", s[1])
		stage.put_bodies(a, Node3D.new())   # (it frees the ones before; he isn't in these pictures)
		_aim(views[0])
		for i in 40:
			if a._wm:
				a._wm._event_in = 1.0e9
			await process_frame
		while not OpenWings.prepare(a):
			await process_frame
		if args.has("loop"):
			await _loop(a, s[0])
			continue
		var t := 0.0
		var playing := false
		for m in str(args.get("at", "2.6")).split(","):
			if m != "idle":
				if not playing:
					playing = OpenWings.play(a)
				while t < float(m):
					await process_frame
					t += 1.0 / 60.0
			for v in views:   # (a frame apart: the motion goes on meanwhile)
				_aim(v)
				await process_frame
				if playing:
					t += 1.0 / 60.0
				await RenderingServer.frame_post_draw
				cells.get_or_add(v, []).append(vp.get_texture().get_image())
		print(s[0])
	for v in cells:
		var n: int = cells[v].size()
		var cols := mini(int(args.get("cols", "8")), n)
		var w: int = vp.size.x
		var h: int = vp.size.y
		var sheet := Image.create(w * cols, h * ceili(n / float(cols)), false, cells[v][0].get_format())
		for i in n:
			sheet.blit_rect(cells[v][i], Rect2i(0, 0, w, h), Vector2i(i % cols * w, i / cols * h))
		sheet.save_png("%s/sheet%s_%s.png" % [args["out"], args.get("tag", ""), v])


func _loop(a: Node3D, who: String) -> void:
	var n := 0
	OpenWings.play(a)
	for f in int((OpenWings.LENGTH + 1.2) * 60.0):
		await process_frame
		if f % 3 == 0:
			await RenderingServer.frame_post_draw
			vp.get_texture().get_image().save_png("%s/%s%s_%04d.png" % [args["out"], who, args.get("tag", ""), n])
			n += 1
	print("%s: %d pictures" % [who, n])


func _real() -> void:
	load("res://scripts/title_chase.gd").spread_wings = not args.has("cheer")
	var main: Node = load("res://main.tscn").instantiate()
	vp.add_child(main)
	var title: Node = null
	for i in 6000:
		await process_frame
		for c in main.get_children():
			if c.get_script() != null and (c.get_script() as Script).resource_path.ends_with("title_screen.gd"):
				title = c
		if title != null and title.stage != null:
			title.stage._gag_at = 1.0e9   # (he hides when it is asked for below: two at once would get in each other's way)
		if title != null and title.built() and title.showing() and title.stage._built(title.stage.angel) and main.get("loading") == null:
			break
	var st: Node3D = title.stage
	if args.has("who"):
		main.outfits["angel"] = _sets()[0][1]
		title._refresh_bodies()
	for i in 200:
		await process_frame
	st._gag_at = st._t + 0.8
	var every := int(args.get("every", "6"))
	var n := 0
	var ms := []        # how long each frame took
	var begins := []    # the frames she starts in
	var was := ""
	var doing := []     # what went on in each frame
	var chase: Node = null
	for c in st.get_children() + title.get_children() + title._vp.get_children():
		if c.get_script() != null and (c.get_script() as Script).resource_path.ends_with("title_chase.gd"):
			chase = c
	if args.has("without"):
		for k in OpenWings._made:
			OpenWings._made[k] = null
		if st.angel.anim.has_animation_library(OpenWings.LIBRARY):
			st.angel.anim.remove_animation_library(OpenWings.LIBRARY)
	for f in int(float(args.get("seconds", "13")) * 60.0):
		var from := Time.get_ticks_usec()
		await process_frame
		ms.append((Time.get_ticks_usec() - from) / 1000.0)
		doing.append("she %s, he %s%s" % [st.angel._playing, "away" if st._demon_away else st.demon._playing, "" if chase == null else
				", the chase %s" % ("warming up (%d)" % chase._warm if chase._warm >= 0 else "runs, at %.1f s" % chase._pt if chase._running else "waits")])
		if st.angel._playing != was:
			was = st.angel._playing
			if was == OpenWings.CLIP:
				begins.append(f)
		if every > 0 and f % every == 0 and f >= float(args.get("from", "0")) * 60.0:
			await RenderingServer.frame_post_draw
			vp.get_texture().get_image().save_png("%s/real%s_%04d.png" % [args["out"], args.get("tag", ""), n])
			n += 1
	var usual := ms.duplicate()
	usual.sort()
	print("real: %d pictures; a frame takes %.1f ms, the longest %.1f ms" % [n, usual[usual.size() / 2], usual[-1]])
	var long := range(ms.size()).filter(func(f): return ms[f] > 40.0)
	print("   %d frames over 40 ms:" % long.size())
	for f in long.slice(0, 25):
		print("   frame %d, %.0f ms: %s" % [f, ms[f], doing[f]])
	for f in begins:
		print("   she starts in frame %d: the longest frame from 2 before to 290 after is %.1f ms, the 10 round the start %s" % [f,
				ms.slice(maxi(f - 2, 0), f + 290).max(), str(ms.slice(maxi(f - 3, 0), f + 7).map(func(x): return snappedf(x, 0.1)))])


func _aim(view: String) -> void:
	var cam: Camera3D = stage.cam
	var at: Vector3 = Stage.ANGEL_SPOT + Vector3(0.0, 1.15, 0.0)
	stage._place_cam(0.0)
	cam.fov = 52.0
	var face := deg_to_rad(180.0 + 30.0)
	var fwd := -Basis(Vector3.UP, face).z
	var right := Basis(Vector3.UP, face).x
	match view:
		"wide":
			return
		"front":
			cam.look_at(at)
			cam.fov = 26.0
			return
		"near":
			cam.position = at + fwd * 5.0 + Vector3.UP * 0.1
			at += Vector3(0.0, -0.05, 0.0)
			cam.fov = 17.0
		"side":
			cam.position = at + right * 5.6 + fwd * 1.0 + Vector3.UP * 0.2
		"left":
			cam.position = at - right * 5.6 + fwd * 1.0 + Vector3.UP * 0.2
		"back":
			cam.position = at - fwd * 5.6 + right * 1.0 + Vector3.UP * 0.6
	if view != "near":
		cam.fov = 28.0
	cam.look_at(at)
