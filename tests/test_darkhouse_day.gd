# The daytime Darkhouse (darkhouse_gloom.gd, darkhouse_walls.gd; Ted, Dec 22): its beam is a turning shaft of night, with
# a light touch of dusk round the tower.
#   godot --headless -s res://tests/test_darkhouse_day.gd
# The option is OFF unless a map says so (older maps stay exactly as they were) and survives cleaning, saving and
# copying; the beam's dark is exactly where hits() blinds, walls and all; it comes and goes softly as it sweeps; the dusk
# eases by distance, and by time after a jump; it is never black; it is the same for both teams and on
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
	_off_is_as_it_was()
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
	check(at_foot < 0.8 and at_foot > 0.5 and overhead < 0.85 and overhead > 0.5 and far_off > at_foot, "at its foot a touch of dusk, no more (ground %.2f, sky %.2f), and lighter further off (%.2f)" % [at_foot, overhead, far_off])
	check(bright(g.through(Vector3(0, 1.7, 40), Vector3(0, 9, -60), true)) < 0.9, "from out in the sun, the air round the tower is a little smoky too")
	await _the_beam(g, tower)
	g = tower.get_node("Gloom")

	# ---- never black, never purple ----
	var least := 1.0
	var red_first := true
	for ex in [0.0, 5.0, 12.0, 20.0, 40.0]:
		for ey in [1.7, 11.3]:
			for px in [-60.0, -20.0, -6.0, 0.5, 6.0, 20.0, 60.0]:
				for py in [0.0, 9.0, 40.0]:
					for is_sky in [false, true]:
						for tn in [0.0, 0.4, 2.7, PI]:   # (with the beam on it, and turned away)
							g.turn = tn
							var v: Vector3 = g.through(Vector3(ex, ey, 3), Vector3(px, py, -4), is_sky, 1.0, 0.0, 1.0)
							least = minf(least, bright(v))
							red_first = red_first and v.x >= v.y and v.y >= v.z
	check(least > 0.17, "never black, beam and pocket together: at the very least %.2f of the brightness is left, wherever you stand and look" % least)
	check(g.through(Vector3(0.9, 2.6, 1.0), Vector3(-1.2, 3.2, -0.6), false).y > 0.7 and g.through(Vector3(0.9, 2.6, 1.0), Vector3(-1.2, 3.2, -0.6), false).y < 1.0, "inside the tower (dark enough by itself) it takes hardly anything more")
	check(bright(g.through(Vector3(0.5, 1.7, 9.0), Vector3(0, 2.0, 0.5), false)) < 0.8, "...but seen from outside, its open door is as dark as its walls")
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
				["surf", "haze", "sky", "b_surf", "b_haze", "b_eye", "b_sky", "b_core", "b_reach", "b_tan", "limit"].map(func(u): return o.material_override.get_shader_parameter(u)),
				o.walls.AZ, o.walls.EL, tower.get_node("DarkBeam").reach])
	check(mats[0] == mats[1] and mats[1] == mats[2], "the very same dark on Low, Medium and High")
	g = tower.get_node("Gloom")
	var src := FileAccess.get_file_as_string("res://scripts/darkhouse_gloom.gd")
	src += FileAccess.get_file_as_string("res://scripts/darkhouse_walls.gd")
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
	check(Gloom.make().material_override.shader == Gloom.material().shader and DH.materials().has(Gloom.material()) and load("res://scripts/fx_warmup.gd").WARM_SCRIPTS.has("res://scripts/darkhouse_gloom.gd"), "drawn once behind the menus, like the rest (fx_warmup.gd)")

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


# Without the option the beam blinds exactly where it always did (the numbers from before Dec 22, written out again).
func _off_is_as_it_was() -> void:
	var bm: Node3D = get_nodes_in_group("darkhouse_beam").filter(func(n): return main.world_root.is_ancestor_of(n))[0]
	DH.preview_time = 3.1
	bm.rotation.y = DH.angle_at(3.1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var same := true
	var inn := 0
	for i in 4000:
		var p := Vector3(rng.randf_range(-45, 45), rng.randf_range(0, 14), rng.randf_range(-45, 45))
		var v := (p - bm.global_position).rotated(Vector3.UP, -bm.rotation.y)
		var a := v.dot(Vector3(cos(deg_to_rad(20)), -sin(deg_to_rad(20)), 0))
		var x := v.z / (a * tan(deg_to_rad(7)) + 0.35)
		var y := v.dot(Vector3(sin(deg_to_rad(20)), cos(deg_to_rad(20)), 0)) / (a * tan(deg_to_rad(12)) + 0.35)
		var was := a >= 1.5 and a <= 30.0 and x * x + y * y <= 1.0
		inn += int(was)
		same = same and was == bm.hits(p, null)
	check(same and inn > 20, "off: the beam reaches just what it did (30 m, 7 by 12 degrees; %d of 4000 points)" % inn)
	check(bm.get_node("BeamCone").layers == 1 and bm.get_node("BeamCone").material_override == DH.material("dk_beam_dark", 0), "...and is drawn as it was")
	DH.preview_time = -1.0


# ---- THE BEAM: a shaft of night, dark just where it blinds
func _the_beam(g, tower: Node) -> void:
	var bm: Node3D = tower.get_node("DarkBeam")
	var cone: MeshInstance3D = bm.get_node("BeamCone")
	check(bm.deep and cone.layers == 0, "on: the shaft of night takes the smoky cone's place")
	# a house in its way, and a prop (or a demon disguised as one)
	for e: Array in [[Vector3(20, 2, 0), Vector3(1, 4, 5), false], [Vector3(0, 1.5, 20), Vector3(5, 3, 1), true]]:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		cs.shape = BoxShape3D.new()
		cs.shape.size = e[1]
		body.add_child(cs)
		if e[2]:
			body.add_to_group("prop")
			body.set_meta("prop_type", "crate")
		main.world_root.add_child(body)
		body.global_position = e[0]
	await frames(3)
	var space: PhysicsDirectSpaceState3D = bm.get_world_3d().direct_space_state
	var t0 := Time.get_ticks_msec()
	g.walls.ask_all(bm, space)
	print("      (its walls: %d rays, %d ms)" % [g.walls.AZ * g.walls.EL, Time.get_ticks_msec() - t0])
	var rng := RandomNumberGenerator.new()
	rng.seed = 22
	var lies := 0      # dark, but it doesn't blind there
	var hidden := 0    # it blinds, well inside its outline, but isn't dark
	var in_it := 0
	var in_shade := 0
	for i in 12000:
		var ang := rng.randf() * TAU
		DH.preview_time = ang / TAU * DH.PERIOD
		bm.rotation.y = ang
		g.turn = ang
		var way := ang + rng.randf_range(-0.3, 0.3)
		var r := rng.randf_range(4.0, 46.0)
		var p := Vector3(cos(way) * r, rng.randf_range(0.6, 9.0), -sin(way) * r)
		var hit: bool = bm.hits(p, space)
		var dark: float = g.beam_at(p)
		var ins := DH.inside_deep(DH.turned(p - Vector3(0, DH.GAL + DH.HEART_Y, 0), ang))
		if dark > 0.05 and not hit and not bm.hits(p + (bm.global_position - p).normalized() * 0.6, space):   # (a wall's own face counts as in front of it)
			lies += 1
		if hit and ins < 0.7 and r > 6.0 and r < 32.0 and dark < 0.2:
			hidden += 1
		in_it += int(hit)
		in_shade += int(ins < 1.0 and not hit)
	check(in_it > 2000 and in_shade > 20 and lies <= in_it / 200 and hidden <= in_it / 200,
			"what is dark is what blinds: of %d points in the beam and %d in the shade of a wall, %d are dark but safe and %d blind but light (the edge of a wall, at most)" % [in_it, in_shade, lies, hidden])
	DH.preview_time = 0.0
	bm.rotation.y = 0.0
	g.turn = 0.0
	check(not bm.hits(Vector3(23, 1.6, 0), space) and g.beam_at(Vector3(23, 1.6, 0)) < 0.05 and g.beam_at(Vector3(19.45, 1.6, 0)) > 0.5, "behind a wall it is light and safe; the wall's own face goes dark")
	g.turn = PI * 1.5
	bm.rotation.y = PI * 1.5
	check(bm.hits(Vector3(0, 1.6, 23), space) and g.beam_at(Vector3(0, 1.6, 23)) > 0.5 and g.beam_at(Vector3(0, 0, 21)) > 0.5, "behind a prop it isn't: a disguise gives nobody away")
	# it is the star: far darker than the pocket, wherever you are
	var mid := bright(g.through(Vector3(-20, 1.7, 27), Vector3(0, 0, 27), false, 1.0, 0.0, 1.0))
	var band := bright(g.through(Vector3(-30, 12, 40), Vector3(0, 0, 28), false, 1.0, 0.0, 1.0))
	var foot_day := bright(g.through(Vector3(0, 1.7, 6), Vector3(1, 0, 5), false, 1.0, 0.0, 0.0))
	check(mid < 0.35 and band < 0.35 and foot_day > mid + 0.3, "a band of night on the ground (%.2f left), far darker than the tower's own foot (%.2f)" % [maxf(mid, band), foot_day])
	var bar := bright(g.through(Vector3(-38, 1.7, 26), Vector3(20, 9, 6), true, 1.0, 0.0, 1.0))
	check(bar < 0.45, "against the bright sky it is a black bar, seen from 40 m off (%.2f left)" % bar)
	# standing in its path: night passes over you, softly
	var eye := Vector3(0, 1.7, 28)
	var last := -1.0
	var least := 1.0
	var jump := 0.0
	var night := 0.0
	var ends := []
	for f in 121:   # (two seconds, 60 frames a second, the beam's middle over you at the 60th)
		g.turn = PI * 1.5 + (f - 60) / 60.0 / DH.PERIOD * TAU
		var b := bright(g.through(eye, Vector3(-12, 0, 34), false, 1.0, 0.0, 1.0))
		var sk := bright(g.through(eye, Vector3(-12, 30, 60), true, 1.0, 0.0, 1.0))
		if last >= 0.0:
			jump = maxf(jump, absf(b - last))
		last = b
		least = minf(least, minf(b, sk))
		night += 1.0 / 60.0 if b < 0.6 else 0.0
		if f in [0, 120]:
			ends.append(minf(b, sk))
	check(ends.min() > 0.9 and least < 0.4, "a second before it and a second after it is day (%.2f); in its middle it is night (%.2f)" % [ends.min(), least])
	check(jump < 0.06 and night > 0.3, "...and it comes and goes softly: at most %.1f%% a frame, dark for %.1f s" % [jump * 100.0, night])
	# the blinding on top of it
	var both := 1.0
	var alone := 1.0 - DarkBlind.deepest(0.0)
	for f in 121:
		g.turn = PI * 1.5 + (f - 60) / 60.0 / DH.PERIOD * TAU
		both = minf(both, (1.0 - DarkBlind.deepest(g.beam_at(eye))) * bright(g.through(eye, Vector3(-12, 0, 34), false, 1.0, 0.0, 1.0)))
	check(alone == 1.0 - DarkBlind.DEEP and both > 0.07, "blinded as it passes, you still make out where you are (%.2f left at the darkest; %.2f by the blinding alone)" % [both, alone])
	# from right round the clock, every screen the same
	check(is_equal_approx(DH.angle_at(1000.0), DH.angle_at(1000.0 + DH.PERIOD)), "it turns by the wall clock alone")
	# the flames
	DH.set_beam(tower, "flame")
	check(cone.layers == 1 and cone.material_override.render_priority > g.material_override.render_priority and cone.material_override.render_priority < 6 and cone.material_override.shader == DH.material("dk_beam_flame", 0).shader,
			"its flames burn on down the middle of the dark")
	check(DH.material("dk_beam_flame", 0).render_priority == 0, "...and a darkhouse without the option keeps its own")
	DH.set_beam(tower, "dark")
	# unticked again
	DH.set_gloom(tower, false)
	check(cone.layers == 1 and not bm.deep and bm.reach == DH.RANGE, "unticked, the old beam is back")
	DH.set_gloom(tower, true)
	DH.preview_time = -1.0


func _sky_state(gr) -> Array:
	var out := [gr.sun.light_energy, gr.sun.light_color, gr.sun.rotation, gr.env.ambient_light_energy, gr.env.fog_light_color, gr.env.fog_density, gr.env.tonemap_exposure]
	for u in ["top_color", "mid_color", "horizon_color", "ground_color", "cloud_color", "cloud_amount", "stars", "overcast"]:
		out.append(gr.sky_mat.get_shader_parameter(u))
	return out


func _done() -> void:
	DH.preview_time = -1.0
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "FAILED", failures])
	quit(1 if failures else 0)
