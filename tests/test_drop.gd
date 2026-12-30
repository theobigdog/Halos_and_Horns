# Props letting go (Ted, Dec 21: tools leaning by a house "should tip over and rest against the building next to them (or
# the ground if nothing were next to them)"; a paintbrush dropped on a shelf; "If the placed-prop is clipped into another
# item... turning on the physics should make the prop separate"; a cheese "floats above the plate"). prop_settle.gd, which
# Creative's Drop and the round's settling both use, against a floor, a wall and a shelf of plain blocks. Run:
#   godot --headless -s res://tests/test_drop.gd
extends SceneTree

const Settle = preload("res://scripts/prop_settle.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const Faces = preload("res://tools/make_roof_solids.gd")
const WALL_X := 4.5      # (the wall's face; the wall is on the +x side of it)
const SHELF_Y := 1.325   # (the shelf's top, against the wall at z -10)
const FLOOR_HALF := 20.0  # (the floor is 40 m across; the map's wall stands on its +x edge, as a round builds one)

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func block(size: Vector3, at: Vector3) -> void:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = size
	cs.shape = bx
	b.add_child(cs)
	b.position = at
	root.add_child(b)


# Lets these go ([type, position, rotation in degrees, may it move]) and gives back where each is: {i: Transform3D}.
func drop(items: Array, round_start := false, edge := 0.0) -> Dictionary:
	var s: RefCounted = Settle.new(root.get_world_3d(), self)
	s.edge = edge
	for i in items.size():
		var it: Array = items[i]
		s.add(i, it[0], Transform3D(Basis.from_euler(it[2] * PI / 180.0), it[1]), RID(), it.size() < 4 or it[3])
	await s.run(not round_start)
	var out := {}
	for i in items.size():
		var it: Array = items[i]
		out[i] = s.moved[i]["to"] if s.moved.has(i) else Transform3D(Basis.from_euler(it[2] * PI / 180.0), it[1])
		if s.moved.has(i):
			_watch_floor(it[0], out[i])
	return out


# Nothing ever ends under the floor (or off it): every prop that moved, in every test here.
var under := []
func _watch_floor(type_name: String, xf: Transform3D) -> void:
	var box := span(corners(type_name, xf))
	var mid := xf * (Settle.kind(type_name)["com"] as Vector3)
	if box.position.y < -0.05 or mid.y < 0.0 or absf(mid.x) > FLOOR_HALF or absf(mid.z) > FLOOR_HALF:
		under.append("%s at %s (lowest %.2f)" % [type_name, xf.origin, box.position.y])


static func corners(type_name: String, xf: Transform3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	for p: Vector3 in Settle.kind(type_name)["points"]:
		out.append(xf * p)
	return out


static func span(pts: PackedVector3Array) -> AABB:
	var box := AABB(pts[0], Vector3.ZERO)
	for p in pts:
		box = box.expand(p)
	return box


# The visible gap between what is drawn of a prop and what is drawn of the one under it (negative: sunk in).
static func gap(top_type: String, top: Transform3D, under_type: String, under: Transform3D) -> float:
	var a := PackedVector3Array()
	var v := PropLib.make_visual(top_type)
	Faces.faces(v, top, a)
	v.free()
	var b := PackedVector3Array()
	var w := PropLib.make_visual(under_type)
	Faces.faces(w, under, b)
	w.free()
	var tm := TriangleMesh.new()
	tm.create_from_faces(b)
	var least := INF
	for p in a:
		var hit := tm.intersect_ray(p + Vector3.UP * 0.3, Vector3.DOWN)
		if not hit.is_empty():
			least = minf(least, p.y - (hit["position"] as Vector3).y)
	return least


func _run() -> void:
	block(Vector3(40, 1, 40), Vector3(0, -0.5, 0))                       # the floor
	block(Vector3(1, 4, 6), Vector3(WALL_X + 0.5, 2, 0))                  # a wall, its face at x 4.5, z -3..3
	block(Vector3(1, 4, 6), Vector3(WALL_X + 0.5, 2, -10))                # another, with a shelf on it
	block(Vector3(0.6, 0.05, 1.2), Vector3(WALL_X - 0.3, SHELF_Y - 0.025, -10))
	block(Vector3(1, 4, 2 * FLOOR_HALF), Vector3(FLOOR_HALF, 2, 0))       # the map's wall, its inner face at x 19.5
	await physics_frame
	await physics_frame

	# ---- a long tool stood leaning: on the wall beside it, or flat without one ----
	for t: String in ["tool_pickaxe", "tool_hammer_sledge"]:
		var lean := Vector3(0, 0, 72) if t == "tool_pickaxe" else Vector3(0, 0, -110)   # (its top toward the wall)
		var by: Dictionary = await drop([[t, Vector3(WALL_X - 0.75, 0.4, 0), lean]])
		var box := span(corners(t, by[0]))
		check(absf(box.position.y) < 0.006 and box.end.x > WALL_X - 0.015 and box.end.x < WALL_X + 0.004 and box.end.y > 0.3,
				"a %s stood leaning by a wall tips onto it and rests on the wall and the floor (lowest %.3f, nearest the wall %.3f, top %.2f)" % [t, box.position.y, box.end.x - WALL_X, box.end.y])
		var open: Dictionary = await drop([[t, Vector3(-WALL_X - 0.75, 0.4, 0), lean]])
		var ob := span(corners(t, open[0]))
		check(absf(ob.position.y) < 0.006 and ob.end.y < 0.35, "...and without a wall, ends lying on the floor (lowest %.3f, top %.2f)" % [ob.position.y, ob.end.y])

	# ---- stuck into a wall: out on its own side ----
	var sw: Dictionary = await drop([["weapon_sword", Vector3(WALL_X - 0.2, 0.3, 1.0), Vector3.ZERO], ["weapon_sword", Vector3(WALL_X + 0.6, 0.3, -1.0), Vector3(0, 180, 0)]])
	var s0 := span(corners("weapon_sword", sw[0]))
	check(s0.end.x <= WALL_X + 0.004 and absf(s0.position.y) < 0.006 and (sw[0].origin - Vector3(WALL_X - 0.2, 0.3, 1.0)).length() < 0.8,
			"a sword stuck half into a wall comes out on its own side and lies on the floor near by (%s)" % sw[0].origin.snapped(Vector3.ONE * 0.01))
	var s1 := span(corners("weapon_sword", sw[1]))
	check(s1.end.x <= WALL_X + 0.004 or s1.position.x >= WALL_X + 0.996, "...one mostly through comes out whole, not left in it (%s)" % s1)
	var deep: Dictionary = await drop([["crate", Vector3(WALL_X + 0.1, 0.0, 2.0), Vector3.ZERO]])
	check(span(corners("crate", deep[0])).end.x <= WALL_X + 0.004 and deep[0].origin.y < 0.01 and deep[0].origin.y > -0.01,
			"a crate set a little into the wall slides out the short way, not up and over (%s)" % deep[0].origin.snapped(Vector3.ONE * 0.001))

	# ---- the paintbrush on the shelf, its handle in the wall ----
	for t: String in ["tool_brush", "tool_brush_medieval"]:
		var br: Dictionary = await drop([[t, Vector3(WALL_X - 0.3, SHELF_Y + 0.03, -10.0), Vector3.ZERO]])
		var bb := span(corners(t, br[0]))
		# (Ted's picture is of the round-headed one: it lies on its round head, so its handle tips down onto the shelf; the
		# flat one lies on its metal band, as it is drawn)
		var tips := t == "tool_brush_medieval"
		check(bb.end.x <= WALL_X + 0.004 and br[0].origin.y > SHELF_Y - 0.1 and (absf(br[0].basis.x.y) > 0.02 or not tips),
				"a %s dropped on a shelf with its handle in the wall comes out of it and lies on the shelf%s (%.3f off the wall, tipped %.0f degrees)" % [t, ", tipped onto its handle" if tips else "", WALL_X - bb.end.x, rad_to_deg(asin(absf(br[0].basis.x.y)))])

	# ---- two props in each other part ----
	var two: Dictionary = await drop([["crate", Vector3(-8, 0, 0), Vector3(0, 20, 0)], ["barrel", Vector3(-7.6, 0, 0.2), Vector3.ZERO]])
	var s := Settle.new(root.get_world_3d(), self)
	s.add(0, "crate", two[0], RID(), false)
	s.add(1, "barrel", two[1], RID(), true)
	check(not s._stuck(Settle.kind("barrel"), two[1], s._without(s._bodies[1], []), Settle.STUCK_DROP, s._bodies[1]["rid"]) and two[0].origin.distance_to(Vector3(-8, 0, 0)) < 0.8 and two[1].origin.distance_to(Vector3(-7.6, 0, 0.2)) < 0.8,
			"a barrel set half into a crate: they come apart, and stay near (%s, %s)" % [two[0].origin.snapped(Vector3.ONE * 0.01), two[1].origin.snapped(Vector3.ONE * 0.01)])

	# ---- the cheese and the plate ----
	var cheese := PropLib.scaled("restaurant/food_ingredient_cheese", 0.4)
	var dish: Dictionary = await drop([["dungeon/plate", Vector3(-8, 0.4, 8), Vector3.ZERO], [cheese, Vector3(-8, 0.8, 8), Vector3(0, 30, 0)]])
	var g := gap(cheese, dish[1], "dungeon/plate", dish[0])
	check(g < 0.01 and g > -0.012, "a cheese dropped on a plate lies in it, not over its rim (%.1f cm between them)" % (g * 100.0))
	for t: String in ["dungeon/plate", "restaurant/bowl", "restaurant/pan_A", "restaurant/pan_B", "bread_basket", "med_cauldron"]:
		if PropLib.TYPES.has(t):
			check(Settle.kind(t)["skin"][0] is ConcavePolygonShape3D, "%s has its hollow, for things to lie in" % t)

	# ---- on a table: a hair above it, flush, a few mm into it: it stays up there ----
	# (Dec 29: a tankard at 0.65 fell through the table and tipped it over. The table counted as something lying in the tankard's hollow, and
	# so wasn't there for it: 400 kinds of props did it at one size or another, Creative's Drop and the start of a round alike)
	var through := []
	var tried := 0
	for t: String in ["med_tankard", "pot", "books", "crate", "wheelie_bin", "cupcake_giant", "dungeon/bottle_A_brown", "furniture/chair_A", "restaurant/bowl"]:
		for k: float in [1.0, 0.65, 0.4]:
			var small: String = t if k == 1.0 else PropLib.scaled(t, k)
			for lift: float in [-0.005, -0.002, 0.0, 0.001, 0.003]:
				for start: bool in [false, true]:
					var on: Dictionary = await drop([["dungeon/table_small", Vector3(-8, 0, -8), Vector3.ZERO], [small, Vector3(-8, PropLib.height("dungeon/table_small") + lift, -8), Vector3.ZERO]], start)
					tried += 1
					if absf(on[1].origin.y - PropLib.height("dungeon/table_small")) > 0.03 or on[0].origin.distance_to(Vector3(-8, 0, -8)) > 0.01:
						through.append("%s %+.3f %s: %.2f" % [small, lift, "round" if start else "drop", on[1].origin.y])
	check(through.is_empty(), "nine kinds of props at three sizes, put down on a small table: none falls through it or tips it over (%d of %d did: %s)" % [through.size(), tried, through.slice(0, 5)])
	var foot := PropLib.scaled("med_tankard", 0.65)
	check(absf(Settle.offset_of(foot, Basis())) < 0.0005, "a small tankard's foot is where it is drawn, not below it (%.4f)" % Settle.offset_of(foot, Basis()))

	# ---- a full crate on an open one just as big: on its rim, never down inside it (Dec 29: it could sink 40 cm) ----
	var sank := []
	var open_one := PropLib.scaled("restaurant/crate", 0.75)
	for f: String in ["lettuce", "tomatoes", "cheese"]:
		var full := PropLib.scaled("restaurant/crate_" + f, 0.75)
		for deg: float in [0.0, 92.0]:
			for gap_: float in [0.0, 0.004]:
				for start: bool in [false, true]:
					var st: Dictionary = await drop([[open_one, Vector3(0, 0, 0), Vector3(0, deg, 0)], [open_one, Vector3(0, PropLib.height(open_one) + gap_, 0), Vector3(0, deg, 0)],
							[full, Vector3(0, 2.0 * (PropLib.height(open_one) + gap_), 0), Vector3(0, deg, 0)]], start)
					if st[2].origin.y < 2.0 * PropLib.height(open_one) - 0.045:
						sank.append("%s %.0f deg %s: %.2f" % [f, deg, "round" if start else "drop", st[2].origin.y])
	check(sank.is_empty(), "a full crate stacked on an open one of its size stays on its rim %s" % [sank])

	# ---- fixed in place: never moved, and what falls lands on it ----
	var fx: Dictionary = await drop([["crate", Vector3(10, 2, 10), Vector3(0, 0, 12), false], ["crate", Vector3(10, 5, 10), Vector3.ZERO]])
	check(fx[0].origin == Vector3(10, 2, 10) and fx[1].origin.y > 2.2, "a prop fixed in place stays as it is, leaning in mid-air, and what falls lands on it (%.2f)" % fx[1].origin.y)

	# ---- as a round starts: what stands as it was built, a little sunk in, stays ----
	var sunk: Dictionary = await drop([["crate", Vector3(14, -0.03, 0), Vector3.ZERO], ["barrel", Vector3(16, 0.02, 0), Vector3.ZERO], ["tool_brush", Vector3(18, 0.0, 0), Vector3.ZERO]], true)
	check(sunk[0].origin == Vector3(14, -0.03, 0) and sunk[1].origin == Vector3(16, 0.02, 0) and sunk[2].origin == Vector3(18, 0, 0),
			"as a round starts, props sunk a few cm into the floor, or a hair above it, stay as they were built %s" % [sunk.values().map(func(x): return x.origin)])
	var hung: Dictionary = await drop([["crate", Vector3(14, 1.0, 4), Vector3.ZERO], ["tool_pickaxe", Vector3(WALL_X - 0.75, 0.4, 2), Vector3(0, 0, 72)]], true)
	check(hung[0].origin.y < 0.01 and span(corners("tool_pickaxe", hung[1])).end.x > WALL_X - 0.015, "...one in mid-air comes down, and a leaning one tips onto the wall")

	# ---- in the map's wall (it stands on the floor's very edge): in off it first, never out under it and down ----
	# (Dec 21: a lamp laid nearly flat in it went out under the wall and fell 27 m, a little differently each time)
	var in_wall: Dictionary = await drop([["lamp", Vector3(FLOOR_HALF, 0, 5), Vector3(80, 0, 0)], ["crate", Vector3(FLOOR_HALF - 0.6, 1.0, 8), Vector3.ZERO], ["crate", Vector3(FLOOR_HALF - 0.6, 0, 14), Vector3.ZERO]], true, FLOOR_HALF - 0.5)
	var lb := span(corners("lamp", in_wall[0]))
	var cb := span(corners("crate", in_wall[1]))
	check(in_wall[0].basis.y.y < 0.3 and absf(lb.position.y) < 0.01 and lb.end.x <= FLOOR_HALF - 0.5 + 0.004 and cb.end.x <= FLOOR_HALF - 0.5 + 0.004 and absf(cb.position.y) < 0.01,
			"a lamp laid in the map's wall as a round starts, and a crate in mid-air half in it, come in off it and lie on the floor (lamp %s, crate %s)" % [lb, cb])
	check(in_wall[2].origin == Vector3(FLOOR_HALF - 0.6, 0, 14), "...but one standing on the floor half in it stays as it was built (%s)" % in_wall[2].origin)
	var no_walls: Dictionary = await drop([["lamp", Vector3(FLOOR_HALF, 0, 5), Vector3(80, 0, 0)]], true)
	check(no_walls[0].origin.y > -0.01, "...and not told where the map's walls are, it stays as it was built rather than go out under it (%s)" % no_walls[0].origin)
	var dropped_in: Dictionary = await drop([["crate", Vector3(FLOOR_HALF - 0.3, 0, 11), Vector3(0, 30, 0)]], false, FLOOR_HALF - 0.5)
	check(span(corners("crate", dropped_in[0])).end.x <= FLOOR_HALF - 0.5 + 0.004 and absf(dropped_in[0].origin.y) < 0.01, "a crate dropped half in the map's wall comes in off it (%s)" % dropped_in[0].origin)

	# ---- the same every time ----
	var heap := []
	for i in 24:
		heap.append([["crate", "barrel", "tool_pickaxe", "books", "furniture/chair_A", "dungeon/plate"][i % 6], Vector3(-14 + (i % 4) * 0.5, 0.6 + i * 0.35, 12 + (i / 4) * 0.4), Vector3(i * 17 % 90, i * 41 % 360, i * 29 % 90)])
	var first: Dictionary = await drop(heap)
	var again: Dictionary = await drop(heap)
	check(range(heap.size()).all(func(i): return first[i] == again[i]), "the same props let go the same way give exactly the same result twice")
	var still: Dictionary = await drop(heap.map(func(e): return [e[0], first[heap.find(e)].origin, first[heap.find(e)].basis.get_euler() * 180.0 / PI]))
	var stirred := range(heap.size()).filter(func(i): return still[i].origin.distance_to(first[i].origin) > 0.01)
	print("  (a heap of %d thrown together anyhow, dropped again where it came to rest: %d shifted)" % [heap.size(), stirred.size()])
	# (props each let fall on their own, tumbling, then dropped again where they came to rest: they stay)
	var apart := []
	for i in 24:
		apart.append([["crate", "barrel", "tool_pickaxe", "books", "furniture/chair_A", "dungeon/plate", "tool_brush", "lamp"][i % 8], Vector3(-14 + (i % 6) * 2.5, 0.8, 4 + (i / 6) * 2.5), Vector3(i * 23 % 90, i * 41 % 360, i * 37 % 90)])
	var landed: Dictionary = await drop(apart)
	var twice: Dictionary = await drop(apart.map(func(e): return [e[0], landed[apart.find(e)].origin, landed[apart.find(e)].basis.get_euler() * 180.0 / PI]))
	var moved_again := range(apart.size()).filter(func(i): return twice[i].origin.distance_to(landed[i].origin) > 0.01)
	for i in moved_again:
		print("    moved again: %s %.3f m" % [apart[i][0], twice[i].origin.distance_to(landed[i].origin)])
	check(moved_again.size() <= 1, "props let fall anyhow, dropped again where they came to rest, stay (%d of %d moved)" % [moved_again.size(), apart.size()])

	# ---- a hundred and twenty at once, a little each frame ----
	var crowd: RefCounted = Settle.new(root.get_world_3d(), self)
	var kinds := ["crate", "barrel", "tool_pickaxe", "books", "restaurant/bowl", "dungeon/plate", "furniture/chair_A", "tool_brush", "lamp", "pumpkin"]
	for i in 120:
		crowd.add(i, kinds[i % kinds.size()], Transform3D(Basis.from_euler(Vector3(i * 7 % 60, i * 37 % 360, i * 13 % 60) * PI / 180.0), Vector3(-15 + (i % 12) * 1.1, 0.3 + (i / 12) * 0.25, -15 + (i % 7) * 1.2)), RID(), true)
	crowd.budget_ms = 8.0
	var longest := [0.0]
	var t0 := Time.get_ticks_usec()
	var last := [t0]
	var watch := func():
		var now := Time.get_ticks_usec()
		longest[0] = maxf(longest[0], (now - last[0]) / 1000.0)
		last[0] = now
	process_frame.connect(watch)
	await crowd.run(true)
	for i in crowd.moved:
		_watch_floor(kinds[i % kinds.size()], crowd.moved[i]["to"])
	process_frame.disconnect(watch)
	var secs := (Time.get_ticks_usec() - t0) / 1000000.0
	print("  120 props: %.1f s in all, the longest frame %.0f ms, %d steps" % [secs, longest[0], crowd.steps])
	check(crowd.moved.size() > 100 and longest[0] < 40.0 and secs < 30.0, "a hundred and twenty props dropped at once settle a little each frame (%d moved, %.1f s, longest frame %.0f ms)" % [crowd.moved.size(), secs, longest[0]])

	# ---- every prop's true shape is baked, for the size it is ----
	var stale := []
	for t: String in PropLib.type_names():
		if "#" in t:
			continue
		var sd: Dictionary = Settle.solid_of(t)
		if sd.is_empty() or not (sd["size"] as Vector3).is_equal_approx(PropLib.dims(t)):
			stale.append(t)
	check(stale.is_empty(), "every prop has its true shape baked (tools/bake_prop_solids.gd -- --missing; out of date: %s)" % [stale.slice(0, 8)])

	check(under.is_empty(), "no prop let go anywhere in all of this ends under the floor, or off it %s" % [under.slice(0, 6)])

	print("ALL PASSED" if failures == 0 else "FAILED: %d failure(s)" % failures)
	quit(1 if failures > 0 else 0)
