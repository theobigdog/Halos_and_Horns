# Skies a map asks for by name (map key "sky", bright_days.gd; Dec 23): kept, checked and sent on; the day changes and nothing else does; Creative's
# Sky row, its undo and building together. And the floating island goes round a map that isn't square (backdrop.gd), a square one as before.
#   godot --headless --fixed-fps 60 -s res://tests/test_bright_days.gd
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const MapEdge = preload("res://scripts/map_edge.gd")
const Backdrop = preload("res://scripts/backdrop.gd")
const BrightDays = preload("res://scripts/bright_days.gd")

var main: Node
var ed: Node
var fails := 0
var passes := 0


func check(ok: bool, what: String) -> void:
	if ok:
		passes += 1
	else:
		fails += 1
		print("FAIL: ", what)


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	_key()
	_round_island()
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	while main.world_root == null or main.player == null:
		await process_frame
	_day_only()
	main.open_editor()
	await process_frame
	ed = main.editor
	_creative()
	load("res://scripts/bg_tasks.gd").finish_all()
	print("%d passed, %d failed" % [passes, fails])
	print("ALL PASSED" if fails == 0 else "FAILED")
	quit(1 if fails > 0 else 0)


func _key() -> void:
	check(MapData.SKIES == BrightDays.LOOKS.keys() and MapData.SKIES == BrightDays.NAMES.keys(), "every sky a map may ask for has its colors and its name")
	for s: String in MapData.SKIES:
		var m: Dictionary = MapData.clean({"name": "x", "sky": s, "pieces": []})
		check(m.get("sky") == s and MapData.clean(m).get("sky") == s and MapData.from_text(MapData.to_text(m)).get("sky") == s, "a map keeps its sky (%s), saved and loaded" % s)
		check(MapData.clean_setting("sky", s) == s, "...and so does the setting on its own")
	for bad in ["purple", "", 3, null, ["high_noon"], {}]:
		check(not MapData.clean({"name": "x", "sky": bad, "pieces": []}).has("sky") and MapData.clean_setting("sky", bad) == "", "%s is no sky" % [bad])
	check(not MapData.clean({"name": "x", "pieces": []}).has("sky") and "sky" in MapData.SETTING_KEYS, "a map that says nothing has the usual one")


# What the sky and the light are right now.
func _now() -> Array:
	var g = main.graphics
	var out := [g.sun.rotation, g.sun.light_color, g.sun.light_energy, g.fill.light_color, g.fill.light_energy, g.fill.light_specular, g.env.ambient_light_energy, g.env.fog_light_color,
			g.env.fog_density, g.env.tonemap_exposure, g.env.adjustment_saturation, g.env.volumetric_fog_albedo]
	for k in ["cumulus", "top_color", "mid_color", "horizon_color", "ground_color", "cloud_color", "stars", "cloud_amount", "overcast", "puffy"]:
		out.append(g.sky_mat.get_shader_parameter(k))
	return out


func _light(sky: String, time: String, weather := "sunny_cloudy") -> Array:
	main.graphics.sky = sky
	main.graphics.set_time_of_day(time)
	main.graphics.set_weather(weather)
	return _now()


func _day_only() -> void:
	var g = main.graphics
	var was := [g.sky, g.time_of_day, g.weather, g.day_cycle]
	g.set_day_cycle(0.0)
	var plain := _light("", "day")
	check(g.sky_mat.get_shader_parameter("cumulus") == 0.0, "the usual day has none of the heaped clouds")
	for s: String in MapData.SKIES:
		var own := _light(s, "day")
		check(own != plain and g.sky_mat.get_shader_parameter("cumulus") > 0.5 and g.sun.light_color.is_equal_approx(BrightDays.LOOKS[s]["day"]["sun_color"]), "%s: a day of its own" % s)
		for t in ["dusk", "night"]:
			check(_light(s, t) == _light("", t), "...its %s is everybody's" % t)
		check(_light("", "day") == plain, "...and the next map's day is the usual one again")
		check(_light(s, "day", "rain") != own and g.sky_mat.get_shader_parameter("cumulus") < 0.4, "...rain hides its clouds")
	check(_light("no such sky", "day") == plain, "a name it doesn't know changes nothing")
	# a map with a light of its own as well (key "mood", map_moods.gd): the sky by day, the mood the rest of the time
	for m: String in ["harvest_moon", "undercroft", "well_done", "closing_time", "funfair_dusk", "office_hours", "morning_shift", "intermission", "lost_noon"]:
		for t in ["day", "dusk", "night"]:
			for e: String in ["fog", "clear"]:
				g.mood = "" if t == "day" else m
				var want := _light("high_noon" if t == "day" else "", t, e)
				g.mood = m
				check(_light("high_noon", t, e) == want, "both keys, %s, %s, %s: %s" % [m, t, e, "the sky" if t == "day" else "the mood"])
		g.mood = ""
	# where the scenery or the snow brings a sky of its own, that one stays
	for e: Array in [["scenery_hell", "sunny_cloudy"], ["scenery_ash", "sunny_cloudy"], ["snowed", "snow"]]:
		g.set(e[0], true)
		check(_light("gold_morning", "day", e[1]) == _light("", "day", e[1]), "%s goes before it" % e[0])
		g.set(e[0], false)
	check(_light("", "day") == plain, "(all put back)")
	g.set_day_cycle(was[3])
	_light(was[0], was[1], was[2])


func _creative() -> void:
	ed.enter(MapData.clean({"name": "Blue", "sky": "gold_morning", "pieces": []}))
	var g = main.graphics
	var picked := func() -> int: return ed._sky_pick.selected
	check(g.sky == "gold_morning" and picked.call() == 1, "Creative opens a map with its sky, and its Sky row says so")
	ed.set_setting("sky", "high_noon")
	check(ed.map.get("sky") == "high_noon" and g.sky == "high_noon", "another one picked shows at once")
	ed._change_tag = ""   # (quick changes of one setting are one step to undo)
	ed.set_setting("sky", "")
	check(not ed.map.has("sky") and g.sky == "", "...and the usual one again")
	ed.undo()
	check(ed.map.get("sky") == "high_noon" and g.sky == "high_noon" and picked.call() == 2, "undone")
	ed.undo()
	check(ed.map.get("sky") == "gold_morning" and g.sky == "gold_morning" and picked.call() == 1, "...twice")
	ed.redo()
	ed.redo()
	check(not ed.map.has("sky") and g.sky == "" and picked.call() == 0, "redone, twice")
	check(ed._shared_view(ed.map)["settings"]["sky"] == "", "someone building along hears that it has none")
	ed._synced = ed._shared_view(ed.map)
	ed.apply_remote([{"o": "set", "k": "sky", "v": "high_noon"}])
	check(ed.map.get("sky") == "high_noon" and g.sky == "high_noon" and ed._diff_ops().is_empty(), "another builder's sky: the same here")
	ed.apply_remote([{"o": "set", "k": "sky", "v": "green"}])
	check(not ed.map.has("sky") and g.sky == "", "...nonsense is the usual sky")
	ed.apply_remote([{"o": "set", "k": "sky", "v": "gold_morning"}])
	ed.apply_remote([{"o": "set", "k": "sky", "v": ""}])
	check(not ed.map.has("sky") and g.sky == "" and ed._diff_ops().is_empty(), "...and taken away by them")
	ed.new_map()
	check(not ed.map.has("sky") and g.sky == "", "a new map starts with the usual sky")


func _round_island() -> void:
	for half: float in [20.0, 36.0, 48.0]:
		var share := []
		for i in 96:
			share.append(0.96)
		var e = MapEdge.of(MapData.clean({"name": "x", "size": half, "outline": share, "pieces": []}))
		var near := INF
		var far := 0.0
		var rim: PackedFloat32Array = Backdrop.island_outline(half, 77, 240, e)
		for i in rim.size():
			var past: float = rim[i] - e.reach(Vector2.from_angle(TAU * i / rim.size()))
			near = minf(near, past)
			far = maxf(far, past)
		check(near >= Backdrop.ISLAND_MIN_RIM + 0.9 and far < 14.0, "the island goes round a round map: %.1f to %.1f m past its wall (half %d)" % [near, far, half])
	var sq = MapEdge.of(MapData.clean({"name": "x", "size": 30.0, "pieces": []}))
	check(is_equal_approx(sq.reach(Vector2.RIGHT), 30.5) and is_equal_approx(sq.reach(Vector2(1, 1).normalized()), 30.5 * sqrt(2.0)), "a square map's wall is where it was")
	check(Backdrop.takes_edge("island", 0.0) and not Backdrop.takes_edge("island", 30.0) and not Backdrop.takes_edge("ocean", 0.0), "only on a flat map, and only the scenery that can")
	var top := func(n: Node3D) -> AABB: return (n.get_node("IslandTop") as MeshInstance3D).mesh.get_aabb()
	var small := []
	for i in 96:
		small.append(0.7)
	var round_map = MapEdge.of(MapData.clean({"name": "x", "size": 30.0, "outline": small, "pieces": []}))
	var a: Node3D = Backdrop.make("island", 30.0, "x", 0.0, Color.WHITE, round_map)
	var b: Node3D = Backdrop.make("island", 30.0, "x", 0.0, Color.WHITE, sq)
	var c: Node3D = Backdrop.make("island", 30.0, "x", 0.0, Color.WHITE)
	check(top.call(a).size.x < top.call(b).size.x - 12.0 and top.call(b) == top.call(c), "a small round map has a small round island; a square one the island it always had")
	for n: Node3D in [a, b, c]:
		n.free()
