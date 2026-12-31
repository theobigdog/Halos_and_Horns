# Frame cost on weaker PCs (Dec 9 night; Ted: "my siblings were freezing and crashing a lot... make sure everything
# is as efficient as possible"). The audit on Muffy's Town (Medium) found the sun's shadows drawing 1,492 things
# (2.7M triangles; off = -27% GPU), Low still casting everything to 70 m, 738 casters under 1 m, and the walk-in
# buildings' insides (40-71k triangles each) drawn from across the map. What this does about it:
#   - the sun's shadows reach SHADOW_DIST m (Low 38, Medium 55, High 70 as before);
#   - everything the map builds ("World" in main.gd) is tuned as it enters the tree (`_tune`): a thing under SMALL m
#     across fades out past SMALL_END m, and on Low casts no sun shadow; MultiMeshes of small pieces (leaf cards,
#     tufts, edging stones, pickets) cast none on Low;
#   - a walk-in building's inside is its own mesh ("<name>Inside", `split_inside`, called by HollowBuildings.make):
#     it fades out past INSIDE_END m and casts no sun shadow on Low. The shell (walls, floors, stairs: "Mesh") is
#     never split, so a window seen from far off still shows a room, only without its furniture;
#   - a render scale (FSR 1.0 upscaling) for Settings (`set_render_scale`), saved as [options] render_scale.
# Left alone: anything outside "World" (props, players, disguises: a real prop and a demon copying it must look
# the same at every distance), and map pieces with a script or in the "portal" / "map_effect" groups (the shrine,
# bouncy pads, portals, effects, lamps, trails: things you look for from afar), the backdrop, and Label3D signs.
# graphics.gd calls `apply(self, quality)` at the end of its own apply(); nothing else needs calling.
# Perf.enabled = false puts every number back as it was (for measuring).
#
# Dec 14 (Ted: "make sure that everyone can play it smoothly", potatoes and beasts alike). Measured in hidden 1080p
# windows on this PC's integrated Radeon (2 compute units: a real potato) on copies of the shared maps, one setting
# switched off at a time (tools/_perf/, untracked). On Muffy's Town at Low the costs were, per frame: the grime overlay
# ~26 ms of 74 (its noise runs even where it can't show), the surface shaders ~20, sun shadows ~7, glow ~5, the map's
# 164 lamps ~7 near them, FXAA ~3; at Medium SSAO ~35 of 110, sun shadows ~20, MSAA ~15. The sky was ~10 ms of 27 on an
# empty map. What changed here and in graphics.gd:
#   - the sky's soft part is drawn at a quarter (Low) or half (Medium, High) resolution: ~1 ms (graphics.gd);
#   - a Potato preset below Low (Graphics.PRESET_NAMES): no sun shadows, no glow;
#   - a map's lamps fade out past LIGHT_END (`_tune_light`; the same rules as the pieces they belong to);
#   - a first launch picks a preset and render scale for the graphics card (`detect`, `first_preset`), and while the
#     player hasn't picked one by hand the first rounds are watched and it steps down if they run slow (`_process`);
#   - the day/night cycle re-lights the sky twice a second, not every frame (graphics.gd CYCLE_STEP).
# The rest is in other files (surface shaders, lamps, LODs): recommendations in the Dec 14 audit report to the lead.
extends Node

const SHADOW_DIST := [38.0, 55.0, 70.0]   # the sun's shadow reach by quality (first guesses; was 70 on all three)
const OLD_SHADOW_DIST := 70.0
const SMALL := 1.0           # m: longest side under this is a "small" thing
const SMALL_END := 40.0      # ...which fades out from here
const SMALL_PIECE := 1.5     # m: a MultiMesh whose one piece is under this is "small pieces" (leaves, tufts, stones)
const INSIDE_END := 60.0     # a walk-in building's inside fades out from here (measured to the inside's middle; lead: 60, not 40, so a disguise by the furniture doesn't stand alone at mid range; a first guess)
const FADE := 6.0            # over this many metres (dithered, so nothing pops)
const LIGHT_END := [45.0, 70.0, 0.0]   # a map's lamps, candles and glows fade out from here by quality (0: never)
const LIGHT_FADE := 12.0     # ...over this many metres (Dec 14; first guesses: their pools are small and the fog is thick by then)
const RENDER_SCALES := [1.0, 0.85, 0.75, 0.67, 0.5]

# A walk-in kind's inside, building space: [x from, x to, z from, z to, wall top]: the inner faces of its outer
# walls plus 5 cm (each kind's W / 2 - T, D / 2 - T; the angel school's front wall is at FZ 3.5, its portico in
# front), up to its eaves. The ruin is open to the sky: not split. Checked on renders (Dec 9): only rooms seen through windows and doors change.
const INSIDE := {
	"cottage": [-3.3, 3.3, -2.8, 2.8, 3.1], "townhouse": [-3.8, 3.8, -3.3, 3.3, 6.7], "shop": [-4.8, 4.8, -3.8, 3.8, 4.3],
	"music": [-5.3, 5.3, -4.3, 4.3, 4.4], "bakery": [-6.3, 6.3, -5.8, 5.8, 4.2], "tavern": [-4.7, 4.7, -3.7, 3.7, 6.5], "log_lodge": [-4.04, 4.04, -3.04, 3.04, 6.5], "computer_shop": [-4.8, 4.8, -3.8, 3.8, 3.9], "pawn_shop": [-4.8, 4.8, -3.8, 3.8, 4.2], "forge": [-6.15, 3.95, -3.55, 4.0, 4.3], "laundromat": [-4.3, 4.3, -5.3, 5.3, 3.8], "crooked_crypt": [-2.14, 2.24, -3.54, 0.84, 5.6], "cloister": [-3.8, 3.8, -10.3, -4.95, 4.8], "lighthouse": [-1.35, 1.35, -1.35, 1.35, 12.6], "darkhouse": [-1.35, 1.35, -1.35, 1.35, 9.4], "halo_cafe": [-3.8, 3.8, -4.3, 4.3, 3.7], "butcher_shop": [-5.8, 5.8, -5.3, 5.3, 4.0], "classroom": [-5.8, 5.8, -4.8, 3.3, 7.2],
	"demon_school": [-5.8, 5.8, -4.8, 4.8, 7.0], "demon_store": [-5.3, 5.3, -4.3, 4.3, 4.6], "barn": [-5.3, 5.3, -4.8, 4.8, 5.0],
	"chapel": [-3.3, 3.3, -5.8, 5.8, 4.4], "den": [-3.8, 3.8, -4.8, 4.8, 3.8],
}

static var enabled := true
static var quality := 1
static var render_scale := 1.0
static var _cfg: ConfigFile
static var _node: Node
static var _split_cache := {}   # Mesh instance id -> [outside mesh, inside mesh] (the dressings are cached per look)

var _queue: Array = []
var _flush_queued := false


# graphics.gd: after every quality change (and once at start).
static func apply(g: Node, q: int) -> void:
	quality = q
	reach(g)
	if _cfg != null:
		render_scale = float(_cfg.get_value("options", "render_scale", render_scale))
	_set_scale(g.get_viewport())
	if _node == null or not is_instance_valid(_node):
		_node = load("res://scripts/perf.gd").new()
		_node.name = "Perf"
		g.add_child(_node)
	elif _node.is_inside_tree():
		_node.call("_retune")


# How far the sun's shadows go: by quality, and at least as far as the map's mood asks for (map_moods.gd "reach").
static func reach(g: Node) -> void:
	if g.sun:
		g.sun.directional_shadow_max_distance = maxf(SHADOW_DIST[clampi(g.quality, 0, 2)] if enabled else OLD_SHADOW_DIST, float(g.shadow_reach))


static func _nearest_scale(s: float) -> float:
	var best: float = RENDER_SCALES[0]
	for r: float in RENDER_SCALES:
		if absf(r - s) < absf(best - s):
			best = r
	return best


static func _set_scale(vp: Viewport) -> void:
	if vp == null:
		return
	var s := _nearest_scale(render_scale) if enabled else 1.0
	vp.scaling_3d_scale = s
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if s >= 0.999 else Viewport.SCALING_3D_MODE_FSR
	vp.fsr_sharpness = 0.2


# main.gd, before it reads its settings: the render scale lives in its settings file ([options] render_scale), and so do the
# notes this keeps for itself (graphics_auto, potato).
static func use(cfg: ConfigFile) -> void:
	_cfg = cfg


# Picked in Settings (settings_pages.gd): the 3D world drawn at a lower resolution and sharpened back up (AMD FSR 1.0).
static func set_render_scale(s: float, vp: Viewport) -> void:
	render_scale = _nearest_scale(s)
	if _cfg != null:
		_cfg.set_value("options", "render_scale", render_scale)
	_set_scale(vp)


# Is the graphics setting still the game's own choice?
static func by_itself() -> bool:
	return _cfg != null and bool(_cfg.get_value("options", "graphics_auto", false))


# ---- Starting settings for this PC, and a check in the first rounds (Dec 14; Ted: "make sure that everyone can play it
# smoothly", potatoes included) ----
# A first launch (no Graphics saved) starts from what the graphics card is: integrated graphics (Intel UHD/Iris, AMD
# "Radeon Graphics"/Vega, the shared-memory kind in most laptops) on Low at 75% render scale, Potato at 67% when the PC
# also has 8 GB or less, a software renderer on Potato at 50%; anything else on Medium as before. Then, while the
# player hasn't picked a Graphics setting by hand ([options] graphics_auto), the first rounds are watched: after
# AUTO_SETTLE s of hunting, AUTO_SAMPLE s of frames; a median under AUTO_FPS steps down one notch (Medium > Low >
# Low 75% > Potato 67%), applied when the round is over (a change of anti-aliasing recompiles shaders: never mid-round),
# with a note saying so. Stops when a round runs smoothly or at the bottom. Numbers are first guesses.
const AUTO_SETTLE := 8.0
const AUTO_SAMPLE := 20.0
const AUTO_FPS := 40.0
const HIDING := 1                # (main.gd's State: LOBBY, HIDING, HUNTING, ENDED)
const HUNTING := 2
const INTEGRATED := ["intel(r) uhd", "intel(r) hd", "intel(r) iris", "iris(r) xe", "intel(r) graphics", "intel(r) arc(tm) graphics",
	"radeon(tm) graphics", "radeon graphics", "radeon(tm) vega", "radeon vega", "radeon(tm) 610m", "radeon(tm) 660m", "radeon(tm) 680m",
	"radeon(tm) 740m", "radeon(tm) 760m", "radeon(tm) 780m", "radeon(tm) 880m", "radeon(tm) 890m", "adreno", "mali", "apple m"]
const SOFTWARE := ["llvmpipe", "swiftshader", "basic render", "lavapipe", "softpipe"]

static var _auto_frames := PackedFloat32Array()
static var _auto_gpu := PackedFloat32Array()
static var _auto_clock := 0.0
static var _auto_step := -1      # preset to step down to once the round is over (-1: none)
static var _auto_scale := 0.0


# What this PC looks like to the game: {"preset": 0..3, "scale": render scale, "why": text for the log}.
static func detect() -> Dictionary:
	var name := RenderingServer.get_video_adapter_name().to_lower()
	var type := RenderingServer.get_video_adapter_type()
	var ram_gb := float(OS.get_memory_info().get("physical", 0)) / 1073741824.0
	var why := "%s (type %d), %.0f GB, %d threads" % [RenderingServer.get_video_adapter_name(), type, ram_gb, OS.get_processor_count()]
	var soft := type == RenderingDevice.DEVICE_TYPE_CPU
	for s: String in SOFTWARE:
		soft = soft or name.contains(s)
	if soft:
		return {"preset": 0, "scale": 0.5, "why": why}
	var shared := type == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU
	for s: String in INTEGRATED:
		shared = shared or name.contains(s)
	if shared:
		if ram_gb > 0.5 and ram_gb <= 8.5 or OS.get_processor_count() <= 4:
			return {"preset": 0, "scale": 0.67, "why": why}
		return {"preset": 1, "scale": 0.75, "why": why}
	if ram_gb > 0.5 and ram_gb <= 6.5:
		return {"preset": 1, "scale": 1.0, "why": why}
	return {"preset": 2, "scale": 1.0, "why": why}


# What this PC starts with, and what "Reset this page" in Settings goes back to.
static func suits() -> Dictionary:
	if DisplayServer.get_name() == "headless" or RenderingServer.get_rendering_device() == null:
		return {"preset": 2, "scale": 1.0, "why": "nothing is drawn"}
	return detect()


# main.gd (through Graphics.first_preset) when it reads its settings: the saved preset, or a first pick.
static func first_preset(cfg: ConfigFile) -> int:
	if cfg.has_section_key("options", "graphics"):
		var q := clampi(int(cfg.get_value("options", "graphics", 1)), 0, 2)
		return 0 if q == 0 and bool(cfg.get_value("options", "potato", false)) else q + 1
	if DisplayServer.get_name() == "headless" or RenderingServer.get_rendering_device() == null:
		return 2   # (tests and bots: Medium, as always)
	var d := suits()
	print("[perf] first launch on %s: starting at %s, render scale %d%%" % [d["why"], Graphics.PRESET_NAMES[d["preset"]], roundi(d["scale"] * 100.0)])
	if not cfg.has_section_key("options", "render_scale"):
		render_scale = d["scale"]
		cfg.set_value("options", "render_scale", render_scale)
	cfg.set_value("options", "graphics_auto", true)
	return d["preset"]


# Graphics.apply_preset: remember Potato, and stop adjusting once the player has picked one.
static func preset_applied(i: int, by_hand: bool) -> void:
	if _cfg == null:
		return
	_cfg.set_value("options", "potato", i == 0)
	if by_hand:
		_cfg.set_value("options", "graphics_auto", false)
		_auto_step = -1


func _process(delta: float) -> void:
	if _cfg == null or not bool(_cfg.get_value("options", "graphics_auto", false)):
		return
	var main := get_tree().root.get_node_or_null("Main")
	if main == null or not ("state" in main):
		return
	var hunting: bool = int(main.state) == HUNTING and main.mode != "menu" and main.mode != "editor"
	if _auto_step >= 0:
		if not hunting and int(main.state) != HIDING and main.FirstDraw.halt():
			_step_down(main)
			main.FirstDraw.halted = false
		return
	if not hunting or not get_window().has_focus() or main.PlainFirst.at_it():   # (the graphics driver is at it: that says nothing about this PC)
		_auto_clock = 0.0
		return
	_auto_clock += delta
	if _auto_clock < AUTO_SETTLE:
		return
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	_auto_frames.append(delta)
	_auto_gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp) / 1000.0)
	if _auto_clock < AUTO_SETTLE + AUTO_SAMPLE:
		return
	RenderingServer.viewport_set_measure_render_time(vp, false)
	var f := _auto_frames.duplicate()
	f.sort()
	var med := f[f.size() / 2]
	var g := _auto_gpu.duplicate()
	g.sort()
	var gmed := g[g.size() / 2]
	_auto_frames.clear()
	_auto_gpu.clear()
	_auto_clock = -1e9   # (one sample a round)
	var fps := 1.0 / maxf(med, 0.0001)
	var preset := Graphics.preset_index()
	print("[perf] auto check: %.0f fps (graphics card %.1f ms of %.1f ms), %s at %d%%" % [fps, gmed * 1000.0, med * 1000.0, Graphics.PRESET_NAMES[preset], roundi(render_scale * 100.0)])
	if fps >= AUTO_FPS:
		_cfg.set_value("options", "graphics_auto", false)   # (smooth: done for good)
		return
	if gmed < med * 0.6:
		return   # (the graphics card isn't what holds it back: lower settings wouldn't help much; look again next round)
	if preset >= 2:
		_auto_step = preset - 1
		_auto_scale = render_scale
	elif preset == 1 and render_scale > 0.8:
		_auto_step = 1
		_auto_scale = 0.75
	elif preset == 1 or render_scale > 0.7:
		_auto_step = 0
		_auto_scale = minf(render_scale, 0.67)
	else:
		_cfg.set_value("options", "graphics_auto", false)   # (as low as it goes)


static func _step_down(main: Node) -> void:
	var to := _auto_step
	_auto_step = -1
	_auto_clock = 0.0
	render_scale = _auto_scale
	_cfg.set_value("options", "render_scale", render_scale)
	main.graphics.apply_preset(to)
	main.PlainFirst.other_settings(main)
	if main.has_method("settings_told"):
		main.settings_told()
	if main.has_method("_save_settings"):
		main.call("_save_settings")
	if main.has_method("_toast"):
		main.call("_toast", "Graphics lowered to %s (render scale %d%%) to keep things smooth.\nSettings & controls can change it back." % [Graphics.PRESET_NAMES[to], roundi(render_scale * 100.0)], 6.0)
	print("[perf] auto: stepped down to %s at %d%%" % [Graphics.PRESET_NAMES[to], roundi(render_scale * 100.0)])


func _ready() -> void:
	get_tree().node_added.connect(_on_added)
	_retune()


func _on_added(n: Node) -> void:
	if not enabled or not (n is GeometryInstance3D or n is Light3D and not (n is DirectionalLight3D)):
		return
	_queue.append(n)
	if not _flush_queued:
		_flush_queued = true
		_flush.call_deferred()


func _flush() -> void:
	_flush_queued = false
	var q := _queue
	_queue = []
	for n in q:
		if is_instance_valid(n) and (n as Node).is_inside_tree():
			if n is Light3D:
				_tune_light(n as Light3D)
			else:
				_tune(n as GeometryInstance3D)


# Every quality change: shadows on Low differ, so go over what the map has built.
func _retune() -> void:
	var world := get_tree().root.get_node_or_null("Main/World")
	if world == null:
		return
	for gi in world.find_children("*", "GeometryInstance3D", true, false):
		_tune(gi as GeometryInstance3D)
	for l in world.find_children("*", "Light3D", true, false):
		_tune_light(l as Light3D)


# The map piece a node belongs to (a child of main's "World"), or null if it isn't the map's.
static func _piece_of(n: Node) -> Node:
	var p := n
	while p != null:
		var up := p.get_parent()
		if up == null:
			return null
		if up.name == "World" and up.get_parent() != null and up.get_parent().get_parent() == up.get_tree().root:
			return p
		p = up
	return null


static func _shadow(gi: GeometryInstance3D, cast: bool) -> void:
	# (the builder's own choice is kept in a meta the first time, so going back up from Low restores it)
	if not gi.has_meta("perf_cast"):
		gi.set_meta("perf_cast", gi.cast_shadow)
	var own: int = gi.get_meta("perf_cast")
	gi.cast_shadow = own if cast or own == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _fade(gi: GeometryInstance3D, end: float) -> void:
	gi.visibility_range_end = end
	gi.visibility_range_end_margin = FADE
	gi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF


# A map's own lights (lamps, candles, building glows: Muffy's Town has 175) fade out past LIGHT_END: every light in
# view costs each pixel it reaches, and one 50 m off adds next to nothing through the haze. Scripted pieces' lights too
# (lamp.gd only sets their brightness); the builder's own fade, if any, is kept in a meta and wins when it is nearer.
static func _tune_light(l: Light3D) -> void:
	if not enabled or l is DirectionalLight3D:
		return
	var piece := _piece_of(l)
	if piece == null or piece.name == "Backdrop" or piece.is_in_group("portal") or piece.is_in_group("map_effect"):
		return
	if not l.has_meta("perf_fade"):
		l.set_meta("perf_fade", [l.distance_fade_enabled, l.distance_fade_begin, l.distance_fade_length])
	var own: Array = l.get_meta("perf_fade")
	var end: float = LIGHT_END[quality]
	if end > 0.0 and not (own[0] and own[1] + own[2] <= end + LIGHT_FADE):
		l.distance_fade_enabled = true
		l.distance_fade_begin = end
		l.distance_fade_length = LIGHT_FADE
	else:
		l.distance_fade_enabled = own[0]
		l.distance_fade_begin = own[1]
		l.distance_fade_length = own[2]


static func _tune(gi: GeometryInstance3D) -> void:
	if not enabled or gi is Label3D or gi.has_meta("keep_far"):   # (foam and clouds hide things: Dec 21)
		return
	var piece := _piece_of(gi)
	if piece == null or piece.name == "Backdrop" or piece.get_script() != null or piece.is_in_group("portal") or piece.is_in_group("map_effect"):
		return
	if gi.has_meta("inside"):
		_shadow(gi, quality > 0)   # (_fade was set by split_inside)
		return
	if gi is MultiMeshInstance3D:
		var mm := (gi as MultiMeshInstance3D).multimesh
		if mm != null and mm.mesh != null:
			var one := mm.mesh.get_aabb().size * gi.global_transform.basis.get_scale()
			if maxf(one.x, maxf(one.y, one.z)) < SMALL_PIECE:
				_shadow(gi, quality > 0)
		return
	var box: AABB = gi.global_transform * gi.get_aabb()
	if box.size == Vector3.ZERO or maxf(box.size.x, maxf(box.size.y, box.size.z)) >= SMALL:
		return
	if gi.visibility_range_end <= 0.0:
		_fade(gi, SMALL_END)
	_shadow(gi, quality > 0)


# HollowBuildings.make: split each dressing mesh (every MeshInstance3D child but the shell "Mesh") into what is
# outside (kept in the node, same name) and what is wholly inside the outer walls ("<name>Inside", meta "inside").
# Whole triangles only, by their corners, so nothing is cut; vertices are compacted per part. ~50 ms a dressing the
# first time a kind and look is built (cached with the dressing).
static func split_inside(root: Node3D, kind: String) -> void:
	if not enabled or not INSIDE.has(kind):
		return
	var box: Array = INSIDE[kind]
	if load("res://scripts/house_kit.gd").shut_all:
		box = box.duplicate()   # (a solid house loses its inside, not its shut front door: the leaf hangs on the wall's inner side)
		box[3] -= 0.35
	for c in root.get_children():
		if not (c is MeshInstance3D) or c.name == "Mesh" or not ((c as MeshInstance3D).mesh is ArrayMesh):
			continue
		var mi := c as MeshInstance3D
		if mi.transform != Transform3D.IDENTITY:
			continue
		var key := mi.mesh.get_instance_id()
		if not _split_cache.has(key):
			_split_cache[key] = _split(mi.mesh as ArrayMesh, box)
		var parts: Array = _split_cache[key]
		if parts[1] == null:
			continue
		var inner := MeshInstance3D.new()
		inner.name = String(mi.name) + "Inside"
		inner.mesh = parts[1]
		inner.set_meta("inside", true)
		for m in mi.get_meta_list():
			inner.set_meta(m, mi.get_meta(m))
		inner.cast_shadow = mi.cast_shadow
		inner.material_override = mi.material_override
		_fade(inner, INSIDE_END)
		if Graphics.quality <= 0:
			_shadow(inner, false)
		if parts[0] != null:
			mi.mesh = parts[0]
		else:
			mi.visible = false   # (all of it inside: keep the node, its name may be looked for)
		root.add_child(inner)


const Graphics = preload("res://scripts/graphics.gd")


static func _split(mesh: ArrayMesh, box: Array) -> Array:
	var x0: float = box[0]
	var x1: float = box[1]
	var z0: float = box[2]
	var z1: float = box[3]
	var top: float = box[4]
	var outm := ArrayMesh.new()
	var inm := ArrayMesh.new()
	for s in mesh.get_surface_count():
		if mesh.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
			_copy_surface(mesh, s, outm)
			continue
		var arr := mesh.surface_get_arrays(s)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null and (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() > 0 \
				else PackedInt32Array(range(vs.size()))
		var inside := PackedByteArray()
		inside.resize(vs.size())
		for i in vs.size():
			var p := vs[i]
			inside[i] = 1 if p.x >= x0 and p.x <= x1 and p.z >= z0 and p.z <= z1 and p.y <= top and p.y >= -0.3 else 0
		var a := PackedInt32Array()
		var b := PackedInt32Array()
		for t in range(0, idx.size() - 2, 3):
			var i0 := idx[t]
			var i1 := idx[t + 1]
			var i2 := idx[t + 2]
			var into := b if inside[i0] & inside[i1] & inside[i2] else a
			into.append(i0)
			into.append(i1)
			into.append(i2)
		if b.is_empty():
			_copy_surface(mesh, s, outm)
			continue
		if a.is_empty():
			_copy_surface(mesh, s, inm)
			continue
		_add_part(mesh, s, arr, vs.size(), a, outm)
		_add_part(mesh, s, arr, vs.size(), b, inm)
	return [outm if outm.get_surface_count() > 0 else null, inm if inm.get_surface_count() > 0 else null]


static func _copy_surface(mesh: ArrayMesh, s: int, into: ArrayMesh) -> void:
	into.add_surface_from_arrays(mesh.surface_get_primitive_type(s), mesh.surface_get_arrays(s), [], {}, _flags(mesh, s))
	into.surface_set_material(into.get_surface_count() - 1, mesh.surface_get_material(s))
	into.surface_set_name(into.get_surface_count() - 1, mesh.surface_get_name(s))


static func _flags(mesh: ArrayMesh, s: int) -> int:
	# (keeps the custom channels' formats; drops the bits that say which arrays are there)
	return mesh.surface_get_format(s) & ~((1 << Mesh.ARRAY_MAX) - 1)


static func _add_part(mesh: ArrayMesh, s: int, arr: Array, nv: int, ids: PackedInt32Array, into: ArrayMesh) -> void:
	var remap := PackedInt32Array()
	remap.resize(nv)
	remap.fill(-1)
	var order := PackedInt32Array()
	for k in ids.size():
		var v := ids[k]
		if remap[v] < 0:
			remap[v] = order.size()
			order.append(v)
		ids[k] = remap[v]
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	for c in Mesh.ARRAY_MAX:
		if c != Mesh.ARRAY_INDEX and arr[c] != null:
			out[c] = _pick_from(arr[c], order, nv)
	out[Mesh.ARRAY_INDEX] = ids
	into.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], {}, _flags(mesh, s))
	into.surface_set_material(into.get_surface_count() - 1, mesh.surface_get_material(s))
	into.surface_set_name(into.get_surface_count() - 1, mesh.surface_get_name(s))


static func _pick_from(src, order: PackedInt32Array, nv: int):
	var n := order.size()
	if src is PackedVector3Array or src is PackedVector2Array or src is PackedColorArray:
		var o = src.duplicate()
		o.resize(n)
		for k in n:
			o[k] = src[order[k]]
		return o
	# flat arrays (tangents, custom channels, bones, weights): so many values a vertex
	var per: int = src.size() / maxi(nv, 1)
	var o2 = src.duplicate()
	o2.resize(n * per)
	for k in n:
		var from := order[k] * per
		for j in per:
			o2[k * per + j] = src[from + j]
	return o2
