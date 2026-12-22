# The daytime Darkhouse (darkhouse_gloom.gd; Ted, Dec 22): a darkhouse that drinks the daylight round it.
#   godot --headless -s res://tests/test_darkhouse_day.gd
# The option is OFF unless a map says so (older maps stay exactly as they were) and survives cleaning, saving and
# copying; the dark eases by distance, and by time after a jump; it is never black; it is the same for both teams and on
# every graphics setting; and walking about in it never touches the sky, sun or fog. (What the shader really draws is
# checked by eye: tools/darkhouse_day_view.gd. `through()` here is the same sum in GDScript.)
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const DH = preload("res://scripts/darkhouse.gd")
const Gloom = preload("res://scripts/darkhouse_gloom.gd")
const DarkBlind = preload("res://scripts/dark_blind.gd")
const HollowBuildings = preload("res://scripts/hollow_buildings.gd")

var main: Node
var failures := 0


func _initialize() -> void:
	seed(20261222)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func house(extra := {}) -> Dictionary:
	var p := {"type": "building", "kind": "darkhouse", "pos": [0, 0, 0]}
	p.merge(extra, true)
	return p


func cleaned(p: Dictionary) -> Dictionary:
	return MapData.clean({"pieces": [p]})["pieces"].filter(func(q): return q["type"] == "building")[0]


func glooms() -> Array:
	return get_nodes_in_group("darkhouse_gloom").filter(func(n): return main.world_root.is_ancestor_of(n))


# How bright (0..1, as the eye sees it, roughly) what comes through is.
func bright(v: Vector3) -> float:
	return pow(v.dot(Vector3(0.2126, 0.7152, 0.0722)), 1.0 / 2.2)


func _run() -> void:
	await frames(5)
	# ---- the map format ----
	check(not cleaned(house()).has("gloom"), "a darkhouse doesn't darken the day unless it is ticked (older maps say nothing, and stay as they were)")
	check(cleaned(house({"gloom": true})).get("gloom") == true, "a map keeps the option")
	check(not cleaned(house({"gloom": false})).has("gloom") and not cleaned(house({"gloom": "yes"})).has("gloom") and not cleaned(house({"gloom": 1})).has("gloom")
			and not cleaned(house({"gloom": [true]})).has("gloom"), "...and drops anything that isn't a plain yes")
	check(not cleaned({"type": "building", "kind": "lighthouse", "pos": [0, 0, 0], "gloom": true}).has("gloom"), "...or that isn't a darkhouse's")
	var both := cleaned(house({"gloom": true, "beam": "flame", "look": 2}))
	check(both.get("gloom") == true and both.get("beam") == "flame" and int(both.get("look")) == 2, "it goes together with the flames and the looks")
	var m := MapData.clean({"pieces": [house({"gloom": true})]})
	var again := MapData.from_text(MapData.to_text(m))
	check(again["pieces"].filter(func(q): return q.get("gloom") == true).size() == 1 and again["pieces"].size() == m["pieces"].size(), "saved and opened again, it is still there")
	var test_map: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/darkhouse_day_map.json"))
	check(not MapData.clean(test_map).is_empty() and float(MapData.clean(test_map)["size"]) * 2.0 < 100.0, "the test map loads, and is under 100 m across")

	# ---- built in a map ----
	main.load_map(MapData.clean({"pieces": [house()]}))
	await frames(2)
	check(glooms().is_empty(), "off: nothing is added to the map's darkhouse")
	main.load_map(MapData.clean({"pieces": [house({"gloom": true})]}))
	await frames(2)
	var gs := glooms()
	check(gs.size() == 1, "on: one pocket of dark (%d)" % gs.size())
	if gs.is_empty():
		_done()
		return
	var g = gs[0]
	var tower: Node = g.get_parent()
	DH.set_gloom(tower, true)
	check(glooms().size() == 1, "...never two on one tower")
	check(g.has_meta("keep_far") and g.visibility_range_end == 0.0, "it never fades with distance (perf.gd leaves it alone)")
	check(g.find_children("*", "CollisionObject3D", true, false).is_empty() and g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "nothing to bump into, no shadow of its own")

	# ---- by distance ----
	var foot := Vector3(0, 1.7, 6.0)
	var last := 2.0
	var steady := true
	var steepest := 0.0
	for i in 371:   # (to 3 m: the tower's wall)
		var d := 40.0 - i * 0.1
		var b := bright(g.through(Vector3(0, 1.7, d + 0.01), Vector3(0, 0, d), false))
		steady = steady and b <= last + 0.0001
		if last <= 1.0:
			steepest = maxf(steepest, last - b)
		last = b
	check(steady and steepest < 0.012, "the ground darkens step by step all the way in, with no edge anywhere (at most %.1f%% in 10 cm)" % (steepest * 100.0))
	var plain: Vector3 = g.through(Vector3(0, 1.7, 40), Vector3(20, 0, 38), false)
	check(plain == Vector3.ONE and g.through(Vector3(0, 1.7, 40), Vector3(0, 60, 100), true) == Vector3.ONE, "40 m off, the day is untouched")
	var at_foot := bright(g.through(foot, Vector3(1, 0, 5), false))
	var overhead := bright(g.through(foot, Vector3(20, 40, 20), true))
	var far_off := bright(g.through(foot, Vector3(-5, 0, 60), false))
	check(at_foot < 0.5 and overhead < 0.5 and far_off > at_foot + 0.15, "at its foot the ground (%.2f) and sky (%.2f) are dusk, the world outside still day (%.2f)" % [at_foot, overhead, far_off])
	check(bright(g.through(Vector3(0, 1.7, 40), Vector3(0, 9, -60), true)) < 0.75, "from out in the sun, the air round the tower is dark too")

	# ---- never black, never purple ----
	var least := 1.0
	var red_first := true
	for ex in [0.0, 5.0, 12.0, 20.0, 40.0]:
		for ey in [1.7, 11.3]:
			for px in [-60.0, -20.0, -6.0, 0.5, 6.0, 20.0, 60.0]:
				for py in [0.0, 9.0, 40.0]:
					for is_sky in [false, true]:
						var v: Vector3 = g.through(Vector3(ex, ey, 3), Vector3(px, py, -4), is_sky)
						least = minf(least, bright(v))
						red_first = red_first and v.x >= v.y and v.y >= v.z
	check(least > 0.25, "never black: at the very least %.2f of the brightness is left, wherever you stand and look" % least)
	check(least * (1.0 - DarkBlind.DEEP) > 0.03 and DarkBlind.DEEP < 1.0, "...and the beam's blinding on top of it still isn't quite black")
	check(g.through(Vector3(0.9, 2.6, 1.0), Vector3(-1.2, 3.2, -0.6), false).y > 0.7 and g.through(Vector3(0.9, 2.6, 1.0), Vector3(-1.2, 3.2, -0.6), false).y < 1.0, "inside the tower (dark enough by itself) it takes hardly anything more")
	check(bright(g.through(Vector3(0.5, 1.7, 9.0), Vector3(0, 2.0, 0.5), false)) < 0.5, "...but seen from outside, its open door is as dark as its walls")
	check(red_first, "what is left is ember red, never purple")
	check(Gloom.EMBER.x > 0.0 and Gloom.EMBER.x < 0.1, "a little ember light in the dark, and only a little")

	# ---- by time, after a jump ----
	g._felt = -1.0
	g.step(0.0, 1.0 / 60.0)
	var most := 0.0
	var was: float = g._power
	g.step(1.0, 1.0 / 60.0)   # (a portal: from the sun straight to its foot)
	check(g._power < 0.1, "jumping in, it is still day at first")
	var n := 0
	while g._power < 0.999 and n < 600:
		was = g._power
		g.step(1.0, 1.0 / 60.0)
		most = maxf(most, g._power - was)
		n += 1
	check(most < 0.03 and n > 30 and n < 90, "...and the dark gathers over %.1f s (at most %.1f%% a frame)" % [n / 60.0, most * 100.0])
	g.step(0.0, 1.0 / 60.0)
	check(g._carry > 0.9 and g._power == g._shown_day, "jumping out, the dark is still on the screen at first")
	n = 0
	while g._carry > 0.0 and n < 600:
		g.step(0.0, 1.0 / 60.0)
		n += 1
	check(n > 30 and n < 90, "...and lifts off over %.1f s: no flash of daylight" % (n / 60.0))
	var clings := false
	g._felt = -1.0
	for i in 400:   # (running straight through the middle and out, faster than anyone can)
		g.step(g.depth_at(Vector3(0, 1.7, -40.0 + i * 12.0 / 60.0)), 1.0 / 60.0)
		clings = clings or g._carry > 0.0 or g._power < g._shown_day - 0.001
	check(not clings, "running through it at 12 m/s, it is by distance alone")

	# ---- what the sky is doing ----
	var gr = main.graphics
	var day := {}
	for t: String in ["day", "dusk", "night"]:
		for w: String in ["clear", "sunny_cloudy", "cloudy", "fog", "snow", "rain"]:
			for hell in [false, true]:
				day[[t, w, hell]] = Gloom.day_of(gr.TIMES[t], gr.WEATHER[w], hell)
	check(day[["day", "clear", false]] == 1.0 and day[["day", "sunny_cloudy", false]] == 1.0, "a bright day: all of it")
	check(day.values().all(func(v): return v >= Gloom.NIGHT_KEEP and v <= 1.0) and day[["night", "clear", false]] < 0.35
			and day[["dusk", "clear", false]] < 1.0 and day[["day", "rain", false]] < 1.0 and day[["day", "clear", true]] < 1.0, "less of it as the map darkens by itself (dusk %.2f, rain %.2f, hell %.2f, night %.2f)" % [
			day[["dusk", "clear", false]], day[["day", "rain", false]], day[["day", "clear", true]], day[["night", "clear", false]]])
	gr.set_time_of_day("night")
	check(Gloom._day < 0.35, "the map's own look sets it")
	g._shown_day = 1.0
	var d0: float = g._shown_day
	g.step(0.0, 1.0 / 60.0)
	check(d0 - g._shown_day < 0.01, "...and it follows gently (a day cycle never makes it jump)")
	gr.set_time_of_day("day")
	check(Gloom._day == 1.0, "back to day")

	# ---- cheap: walking in it never touches the sky (that would redraw the sky's light on everything) ----
	var before := _sky_state(gr)
	g._felt = -1.0
	for i in 200:
		g.step(g.depth_at(Vector3(0, 1.7, 40.0 - i * 0.2)), 1.0 / 60.0)
	check(_sky_state(gr) == before, "walking to its foot changes nothing of the sky, sun, ambient light or fog")
	g.step(0.0, 0.1)
	g._felt = -1.0
	g.step(0.0, 0.1)
	var held: float = g._power
	g.step(0.0, 0.1)
	check(g._power == held and g._carry == 0.0, "standing still changes nothing at all")

	# ---- fair ----
	var mats := []
	for q in [0, 1, 2]:
		gr.apply(q)
		DH.set_gloom(tower, false)
		check(not tower.has_node("Gloom"), "unticked, it is gone")
		DH.set_gloom(tower, true)
		var o = tower.get_node("Gloom")
		mats.append([o.material_override.shader.code, o.material_override.next_pass.shader.code, o.scale, o.multimesh.mesh.radius,
				o.material_override.get_shader_parameter("surf"), o.material_override.get_shader_parameter("haze"), o.material_override.get_shader_parameter("sky")])
	check(mats[0] == mats[1] and mats[1] == mats[2], "the very same dark on Low, Medium and High")
	g = tower.get_node("Gloom")
	var src := FileAccess.get_file_as_string("res://scripts/darkhouse_gloom.gd")
	check(not src.contains(".role") and not src.contains("quality <") and not src.contains("quality >") and not src.contains("possessed"), "it knows nothing of teams, disguises or graphics settings")
	check(g.material_override.render_priority < 5, "names and signs are drawn after it: as easy to read inside it as out")
	# two towers side by side share one dark
	var one: float = g._share()
	main.load_map(MapData.clean({"size": 45, "pieces": [house({"gloom": true, "pos": [0, 0, -40]}), house({"gloom": true, "pos": [1, 0, -40]}), house({"gloom": true, "pos": [0, 0, 40]})]}))
	await frames(2)
	gs = glooms()
	var shares := gs.map(func(x): return x._share())
	shares.sort()
	check(one == 1.0 and gs.size() == 3 and shares[0] > 0.49 and shares[1] < 0.56 and shares[2] == 1.0, "two towers side by side share one dark; one far away keeps its own (%s)" % str(shares))

	# ---- the shaders are ready before a round ----
	check(DH.materials().has(Gloom.material()) and load("res://scripts/fx_warmup.gd").WARM_SCRIPTS.has("res://scripts/darkhouse_gloom.gd"), "drawn once behind the menus, like the rest (fx_warmup.gd)")

	# ---- Creative ----
	main.open_editor()
	await frames(5)
	DH.preview_time = 0.0   # (the beam held still: it counts in the size Creative measures)
	var ed = main.editor
	ed.enter(MapData.clean({"name": "One", "pieces": []}))
	var i: int = ed.place("building:darkhouse", Vector3(0, 0, 0))
	ed.placing = ""
	ed.select(i)
	await frames(2)
	check(ed._gloom_check.is_visible_in_tree() and not ed._gloom_check.button_pressed, "Creative: a darkhouse has the box, unticked")
	var wide: float = ed._inspector.size.x
	var needs: float = ed._motion_row.get_combined_minimum_size().x
	var box: AABB = ed._local_box(ed.nodes[i])
	ed._gloom_check.button_pressed = true
	await frames(2)
	check(ed.piece(i).get("gloom") == true and ed.nodes[i].find_children("Gloom", "", true, false).size() == 1, "...ticked, it darkens there and then")
	check(ed._local_box(ed.nodes[i]).is_equal_approx(box), "...and the piece is no bigger to select or place by")
	check(ed.piece(i).get("beam", "dark") == "dark", "...the flames box is its own")
	var j: int = ed.duplicate_selected()
	check(j >= 0 and ed.piece(j).get("gloom") == true, "a copy keeps it")
	ed.select(i)
	ed._gloom_check.button_pressed = false
	await frames(2)
	check(not ed._cleaned_piece(ed.piece(i)).has("gloom") and ed.nodes[i].find_children("Gloom", "", true, false).is_empty(), "unticked: plain day again")
	ed.undo()
	await frames(2)
	check(ed.piece(i).get("gloom") == true, "undo brings it back")
	var k: int = ed.place("building:carousel", Vector3(20, 0, 0))
	ed.placing = ""
	ed.select(k)
	await frames(2)
	check(not ed._gloom_check.visible and ed._motion_check.visible, "a carousel has only its own Turning box")
	await frames(2)
	check(needs <= ed._inspector.size.x + 0.5 and wide <= ed._inspector.size.x + 0.5, "the two boxes fit in the panel (%d of %d pixels; it is %d wide for a carousel)" % [needs, wide, ed._inspector.size.x])
	_done()


func _sky_state(gr) -> Array:
	var out := [gr.sun.light_energy, gr.sun.light_color, gr.sun.rotation, gr.env.ambient_light_energy, gr.env.fog_light_color, gr.env.fog_density, gr.env.tonemap_exposure]
	for u in ["top_color", "mid_color", "horizon_color", "ground_color", "cloud_color", "cloud_amount", "stars", "overcast"]:
		out.append(gr.sky_mat.get_shader_parameter(u))
	return out


func _done() -> void:
	DH.preview_time = -1.0
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "FAILED", failures])
	quit(1 if failures else 0)
