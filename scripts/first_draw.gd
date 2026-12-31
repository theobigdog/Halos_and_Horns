# Things drawn for the first time a few at a time (Dec 20: the 10-17 s "drawing" frames under the loading screens).
#
# The graphics card needs a pipeline for every mesh layout and shader it draws, ~100 ms each the first time on a PC (or
# after an update: later runs find them in the pipeline cache, cache_guard.gd). Godot starts making them in the
# background, on every core, as soon as a mesh is in a world that is being drawn, but a mesh DRAWN before its own are
# ready stops the frame until they are: a whole set shown at once waited for all of them in one frame.
# So: `hide(root)` as things go into a world that is already being drawn (a view with the same settings, even if there is
# nothing in it yet), then `await reveal(...)`: they are shown one after another, a frame ending as soon as one had to be waited for.
# Only the RenderingServer is told (instance_set_visible): no node's `visible` changes, nothing in the game can see it.
extends RefCounted

const BgTasks = preload("res://scripts/bg_tasks.gd")
const SLOW_MS := 60        # a frame longer than this, and three times the usual, had to wait for something...
const STALL_MS := 250      # ...and longer than this, for a new pipeline: one at a time from there on
const MOST := 8            # at most this many new things in one frame...
const MOST_COLD := 4       # ...while new pipelines are being made, after CALM frames in a row that had to wait for none...
const CALM := 4
const MOST_KNOWN := 48     # ...or of things this PC has drawn before (Dec 25: at 8, two frames each, a second went by on nothing)
const LONGEST_MS := 20000   # after this long the rest come 4 a frame, waits or no waits

static var fresh := false      # cache_guard.gd: this run began without the pipelines of the last one (or is a new version)
static var bare := false       # ...without any. (A new version has the old one's, and most of its shaders are the same: Dec 25, 347 looks of
                               # Battleground one at a time were 12.6 s of the first round after an update, and nothing had to be made)
static var _cold := false      # new pipelines are being made, not read from the cache on disk: one thing at a time
static var _calm := 0          # frames in a row that had to wait for nothing
static var _usual := 1000   # the quickest frame of late (msec): a PC busy with other things has long frames all the time


# The sets this PC has shown all of since it last began without pipelines: "title", "map <file>". `fresh` alone calls everything known from the
# second start on, also a title's set that the first one left for a round (or closed) before it stood: up to 48 new things went into one
# frame, which took 12 s (Dec 25). A line each.
const SHOWN := "user://drawn_sets.txt"
static var shown_file := SHOWN   # (a test has its own)

static func known(what: String) -> bool:
	return not fresh and _shown().has(_line(what))


static func now_known(what: String) -> void:
	var all := _shown()
	if all.has(_line(what)):
		return
	all.append(_line(what))
	var f := FileAccess.open(shown_file, FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(all.slice(-200)))


# (cache_guard.gd: this run began without the last one's pipelines)
static func forget_shown() -> void:
	if FileAccess.file_exists(shown_file):
		DirAccess.remove_absolute(shown_file)


static func _shown() -> PackedStringArray:
	return FileAccess.get_file_as_string(shown_file).split("\n", false) if FileAccess.file_exists(shown_file) else PackedStringArray()


# (other graphics settings, other pipelines)
static func _line(what: String) -> String:
	return "%s | %d" % [what, preload("res://scripts/graphics.gd").quality]


static func parts(root: Node) -> Array:
	var out := root.find_children("*", "GeometryInstance3D", true, false)
	if root is GeometryInstance3D:
		out.push_front(root)
	return out


# In the tree already. Not drawn until revealed.
static func hide(root: Node) -> void:
	for g: GeometryInstance3D in parts(root):
		RenderingServer.instance_set_visible(g.get_instance(), false)


# Waits, frame by frame, till the background has caught up with the pipelines asked for so far that a picture would wait for: a job of
# our own, with the same priority, gets its turn in the engine's thread pool once every one of them has at least been started (no time at
# all when the pipeline cache had them), and then a moment for the last. Not for the quicker versions the engine swaps in when they are
# done, which come last in that pool and nothing ever waits for: at the end of a new player's first Last Call that was 36 s more behind
# the loading screen (Dec 29). `view` isn't drawn meanwhile: drawing a world shares its
# work out over that same pool, and stood still behind the pipelines in it.
# `most_ms`: wait no longer than this (0: as long as it takes).
# `done`: not only started but finished, all of them (_all_made): where nobody is waiting for it. (Behind the loading screen of a map a
# few seconds' stop is over sooner: with everything a new PC makes there, this took 33 s more. Dec 26)
static func settle(view: SubViewport, most_ms := 0, done := false) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var none := view == null
	for i in 3:
		await tree.process_frame   # (what was just put in is asked for as it is first drawn round)
	if not none and not is_instance_valid(view):
		return
	var began := Time.get_ticks_msec()
	var id := BgTasks.add(func(): pass, "pipelines caught up", true)   # (which waits for it as the game closes: not here as well)
	if view != null:
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var enough := false
	while not enough and not WorkerThreadPool.is_task_completed(id):
		await tree.process_frame
		enough = most_ms > 0 and Time.get_ticks_msec() - began > most_ms
	if not enough and Time.get_ticks_msec() - began > 200:
		_cold = true
		await tree.create_timer(0.5).timeout
	if done and not enough:
		await _all_made(began + (most_ms if most_ms > 0 else MADE_MS))
	if is_instance_valid(view):
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS


# Waits till no pipeline is being made any more (till `until`, msec, at most). One of the ground's takes 8 to 13 s on a PC whose graphics
# driver never had it, and shown while it was still on its way the menu stood still for all that time (Dec 25 and 26: the 12 s freeze).
const MADE_MS := 30000

static func _all_made(until: int) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	while Time.get_ticks_msec() < until and not BgTasks.stopping and DisplayServer.get_name() != "headless":
		var out := [false]
		var id := BgTasks.add(BgTasks.look_round.bind(out), "pipelines made")
		while not WorkerThreadPool.is_task_completed(id):
			await tree.process_frame
		if out[0]:
			return
		_cold = true
		await tree.create_timer(0.1).timeout


# Shows what `hide` hid under `roots`, spread over frames. `view`: the one they are drawn in. `known`: this PC has drawn
# them before, so their pipelines come off the disk: no turn in the thread pool is waited for (at start-up that queue is full
# of sounds and bodies being made: 2 s). If one is missing after all, `pace` notices.
static func reveal(roots: Array, view: SubViewport, known := false, most_ms := 0, done := false) -> void:
	_cold = bare
	_calm = 0
	var none := view == null
	if known:
		for i in 3:
			await (Engine.get_main_loop() as SceneTree).process_frame
	else:
		await settle(view, most_ms, done)
	if not none and not is_instance_valid(view):
		return   # (its window was closed meanwhile)
	var seen := {}
	var firsts := []   # one of each look first: the rest share its pipelines and come at once after it
	var rest := []
	for root in roots:
		if not is_instance_valid(root):
			continue
		for g: GeometryInstance3D in parts(root):
			var k := _look(g)
			if seen.has(k):
				rest.append(g)
			else:
				seen[k] = true
				firsts.append(g)
	var n := [1]
	var at := 0
	var began := Time.get_ticks_msec()
	while at < firsts.size():
		for g in firsts.slice(at, at + n[0]):
			if is_instance_valid(g):
				_show(g)
		at += n[0]
		if Time.get_ticks_msec() - began > LONGEST_MS:
			n[0] = 4
			await (Engine.get_main_loop() as SceneTree).process_frame
		else:
			await pace(n, view, most_ms, MOST_KNOWN if known else MOST)
		if not none and not is_instance_valid(view):
			return
	# (they aren't all quite the same after all: one mirrored, one fading with distance is a pipeline more)
	for i in rest.size():
		if is_instance_valid(rest[i]):
			_show(rest[i])
		if i % 64 == 63:
			await (Engine.get_main_loop() as SceneTree).process_frame
	if _cold and (none or is_instance_valid(view)):
		await settle(view, most_ms)


# Two frames (what was just put in or shown is drawn in between), and how many may go together next, in n[0]: twice as
# many while the frames are quick, one again after a slow one, and then the background gets to catch up.
static func pace(n: Array, view: SubViewport, most_ms := 0, most := MOST) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var none := view == null
	await tree.process_frame
	var t := Time.get_ticks_msec()
	await tree.process_frame
	var took := Time.get_ticks_msec() - t
	_usual = mini(_usual + 1, maxi(took, 4))
	if took <= maxi(SLOW_MS, _usual * 3):
		_calm += 1
		n[0] = 1 if _cold and _calm < CALM else mini(n[0] * 2, MOST_COLD if _cold else most)   # (some still have to be made as they are drawn, 0.3-1 s each)
		return
	n[0] = 1
	_calm = 0
	if took > STALL_MS:
		_cold = true
		if none or is_instance_valid(view):
			await settle(view, most_ms)


static func _show(g: GeometryInstance3D) -> void:
	if g.is_inside_tree():
		RenderingServer.instance_set_visible(g.get_instance(), g.is_visible_in_tree())


# What decides the pipelines: the shaders and the vertex layouts (not the textures or colours).
static func _look(g: GeometryInstance3D) -> String:
	var k := PackedStringArray([g.get_class(), str(g.cast_shadow), _mat(g.material_override), _mat(g.material_overlay)])
	var mesh: Mesh = null
	if g is MeshInstance3D:
		mesh = g.mesh
	elif g is MultiMeshInstance3D and g.multimesh != null:
		mesh = g.multimesh.mesh
		k.append("%s%s" % [g.multimesh.use_colors, g.multimesh.use_custom_data])
	if mesh != null:
		for i in mesh.get_surface_count():
			var m: Material = g.get_active_material(i) if g is MeshInstance3D else mesh.surface_get_material(i)
			k.append("%d %s" % [mesh.surface_get_format(i) if mesh is ArrayMesh else 0, _mat(m)])
	return "|".join(k)


static func _mat(m: Material) -> String:
	if m == null:
		return "-"
	return "%s>%s" % [m.get_rid() if m.get_class() != "ShaderMaterial" or m.shader == null else m.shader.get_rid(), _mat(m.next_pass)]


# ---- every pipeline of a map asked for at once and made in the background, on all cores, while the loading screen moves (main._prepare_graphics).
# That takes our own engine (engine/README.md): the official one waits for each as it is drawn. There all of this is left out.
static func can_ask() -> bool:
	return RenderingServer.has_method("set_scene_pipelines_wait")


# Off: what isn't ready is left out of the picture and made in the background.
static func wait(on: bool) -> void:
	RenderingServer.call("set_scene_pipelines_wait", on)


static func made() -> int:
	return RenderingServer.call("get_scene_pipelines_compiled")


static func asked() -> int:
	var n := 0
	for i in [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE,
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION]:
		n += RenderingServer.get_rendering_info(i)
	return n


# Everything under `roots` drawn in `view`, till nothing new is asked for two frames in a row.
static func ask_all(roots: Array, view: SubViewport) -> void:
	for root in roots:
		if is_instance_valid(root):
			for g: GeometryInstance3D in parts(root):
				_show(g)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var calm := 0
	for i in 30:
		var before := asked()
		await (Engine.get_main_loop() as SceneTree).process_frame
		calm = calm + 1 if asked() == before and i > 1 else 0
		if calm >= 2 or not is_instance_valid(view):
			return
