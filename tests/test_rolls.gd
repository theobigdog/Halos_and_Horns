# Round things roll when they are shoved, knocked over or on a slope, they turn by as much as they go, and they roll on the ground: not in it, not over it
# (Jan 1). The same for a real one, a practice bot and a player who look like it.
#   godot --headless --fixed-fps 60 -s res://tests/test_rolls.gd        (-- --table: only the numbers; --only=turn,slope,over,walk)
extends "res://tests/test_shoves.gd"

const Settle = preload("res://scripts/prop_settle.gd")
const BALLS := ["pumpkin", "snowball_big", "coconut", "fruit_coconut_green", "halloween/pumpkin_orange_jackolantern", "medieval/projectile_catapult", "restaurant/food_ingredient_onion", "dungeon/coin"]
const TUBES := ["barrel", "powder_keg", "trash_can", "lamp", "dungeon/barrel_large", "dungeon/barrel_small", "dungeon/bottle_A_brown", "restaurant/jar_A_large", "restaurant/ketchup", "tool_paint_red"]
const SIDE := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN)   # lying, its length along z
const Player = preload("res://scripts/player.gd")
var table := false
var _looks := {}


func _run() -> void:
	await frames(5)
	table = "--table" in OS.get_cmdline_user_args()
	var only := ["turn", "slope", "over", "walk"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = Array(a.trim_prefix("--only=").split(","))
	if "turn" in only:
		await _turn()
	if "slope" in only:
		await _slope()
	if "over" in only:
		await _over()
	if "walk" in only:
		await _walk()
	print("%d passed, %d failed" % [passes, failures])
	print("ALL PASSED" if failures == 0 else "SOME FAILED")
	quit(1 if failures > 0 else 0)


func _laid(t: String, at: Vector3, lies: bool) -> Node3D:
	var b := SIDE if lies else Basis()
	main._spawn_prop(t, at + Vector3.UP * PropLib.origin_height(t, b), b.get_euler())
	return main.props[-1]


# How low its look reaches, turned like that.
func _under(t: String, xf: Transform3D) -> float:
	var up := Vector3.UP * PropLib.height(t) * 0.5
	var low := INF
	if not _looks.has(t):
		var v := PropLib.make_visual(t)
		_looks[t] = _verts(v)
		v.free()
	for p: Vector3 in _looks[t]:
		low = minf(low, (xf.basis * (p - up)).y)
	return xf.origin.y + low


func _verts(v: Node3D) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for mi: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.visible:
			continue
		var xf := mi.transform
		var up := mi.get_parent() as Node3D
		while up != null and up != v:
			xf = up.transform * xf
			up = up.get_parent() as Node3D
		for s in mi.mesh.get_surface_count():
			pts.append_array(v.transform * xf * (mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array))
	return pts


# [how far it went along the ground, how far it turned about the axis it should roll on (radians), the deepest and the highest its lowest point came, and how far that is off the ground or in it
# on average]
func _sum(t: String, way: Array, from := 0) -> Array:
	var went := 0.0
	var turned := 0.0
	var low := INF
	var high := -INF
	var off := 0.0
	for i in range(from + 1, way.size()):
		var d: Vector3 = way[i].origin - way[i - 1].origin
		d.y = 0.0
		went += d.length()
		if d.length() > 0.0005:
			var q: Quaternion = (way[i].basis * way[i - 1].basis.inverse()).get_rotation_quaternion()
			if q.w < 0.0:
				q = -q
			turned += q.get_angle() * q.get_axis().dot(Vector3.UP.cross(d.normalized())) if q.get_angle() > 0.00001 else 0.0
		if d.length() < 0.0005:
			continue
		var y := _under(t, way[i])
		off += absf(y) * d.length()
		low = minf(low, y)
		high = maxf(high, y)
	return [went, turned, low, high, off / maxf(went, 0.001)]


func _turn() -> void:
	for t: String in BALLS + TUBES:
		var lies := t in TUBES
		await start({"size": 60, "pieces": []})
		var it := _laid(t, Vector3.ZERO, lies)
		await frames(3)
		main.knock_prop(int(it.get_meta("prop_index")), Vector3(4, 0, 0) * PropLib.shove_mass(t))
		var way: Array = (await watch([it], 240))[0]
		var s := _sum(t, way)
		var r := PropLib.half_width(t)
		print("%-42s went %5.2f m, turned %6.1f of %5.1f rad; its foot %6.1f to %5.1f cm, %.1f off on average" % [t, s[0], s[1], s[0] / r, s[2] * 100.0, s[3] * 100.0, s[4] * 100.0])
		if table:
			continue
		check(s[0] > 4.0 and absf(s[1] * r - s[0]) < 0.15, "%s rolls when it is shoved, and turns as far as it goes (%.2f m along, %.2f m round)" % [t, s[0], s[1] * r])
		check(s[4] < 0.005 + 0.04 * r * 2.0, "...on the ground all the way (%.1f cm off on average, %.1f to %.1f)" % [s[4] * 100.0, s[2] * 100.0, s[3] * 100.0])
	if not table:
		for t: String in ["plate", "crate", "med_cauldron"]:
			check(not Settle.rolls(t), "%s doesn't roll" % t)


# A slope of `deg` degrees down toward +x from x = 0
func _hill(deg: float) -> Dictionary:
	var a := deg_to_rad(deg)
	var mid := Vector3(cos(a), -sin(a), 0) * 10.0 - Vector3(sin(a), cos(a), 0) * 0.2
	return {"size": 60, "pieces": [{"type": "block", "pos": [mid.x, mid.y + 20.0 * sin(a), 0], "size": [20.0, 0.4, 24.0], "rot": [0.0, 0.0, -deg]}]}


func _slope() -> void:
	for deg: float in [4.0, 10.0, 20.0, 30.0] if table else [4.0, 20.0]:
		for t: String in ["pumpkin", "snowball_big", "sport_basketball", "barrel", "dungeon/barrel_large", "crate"]:
			var out := []
			var ends := []
			for push: float in [0.0, 0.5, -3.0]:
				await start(_hill(deg))
				var a := deg_to_rad(deg)
				var x := 4.0
				var it := _laid(t, Vector3(x, (20.0 - x / cos(a)) * sin(a) + 0.02, 0), t in TUBES)
				await frames(3)
				main.knock_prop(int(it.get_meta("prop_index")), Vector3(push, 0, 0) * PropLib.shove_mass(t))
				var way: Array = (await watch([it], 180))[0]
				var v: Vector3 = (way[-1].origin - way[-2].origin) * 60.0
				ends.append(way[-1].origin.x - way[0].origin.x)
				out.append("%+.1f: %5.2f m, %.1f m/s" % [push, ends[-1], v.length()])
			print("%2.0f deg %-26s in 3 s %s" % [deg, t, out])
			if table:
				continue
			if t == "crate" or deg < 8.0:
				check(absf(ends[1]) < 0.2 and ends[2] < 0.0, "%.0f degrees: %s stops where it was shoved to (%.2f m, %.2f m)" % [deg, t, ends[1], ends[2]])
			else:
				check(ends[1] > 5.0 and ends[2] > 2.0, "%.0f degrees: %s rolls on down, and back down when it is shoved up it (%.2f m, %.2f m in 3 s)" % [deg, t, ends[1], ends[2]])
	if table:
		return
	for t: String in ["pumpkin", "barrel", "dungeon/barrel_large"]:
		await start(_hill(20.0))
		var a := deg_to_rad(20.0)
		var up := Vector3(4.0, (20.0 - 4.0 / cos(a)) * sin(a), 0)
		await _alike(t, up, 5.0, Vector3(1.0 if t == "pumpkin" else 5.0, 0, 0), 150, "down a slope")


# A real one, a bot and a player side by side (`gap` m), all shoved alike: the same way?
func _alike(t: String, at: Vector3, gap: float, push: Vector3, steps: int, what: String) -> void:
	var them := [real(t, at + Vector3(0, 0, -gap)), bot(t, at)]
	await hide_as(t, at + Vector3(0, 0, gap))
	them.append(player)
	await frames(20)
	push *= PropLib.shove_mass(t)
	var watching := watch.bind(them, steps)
	main.knock_prop(int(them[0].get_meta("prop_index")), push)
	main._shove_disguise(them[1], push)
	main._shove_disguise(them[2], push)
	var ways: Array = await watching.call()
	for i in [1, 2]:
		# (0.13: a player is drawn a step later, and it gets to 7 m/s. From where each was put, not from where it stood: on a slope a player's body rests on its edge, a hand higher)
		var off := 0.0
		var turn := 0.0
		for n in range(40, ways[0].size()):
			off = maxf(off, (ways[i][n].origin - ways[0][n].origin - Vector3(0, 0, gap * i)).length())
			turn = maxf(turn, ways[i][n].basis.get_rotation_quaternion().angle_to(ways[0][n].basis.get_rotation_quaternion()))
		print("%s %s, %s: off by %.3f m, %.2f rad; went %.2v" % [t, what, ["", "the bot", "the player"][i], off, turn, ways[i][-1].origin - ways[i][0].origin])
		check(off < 0.13 and turn < 0.2, "%s %s: %s goes as the real one does (%.2f m, %.2f rad apart at worst)" % [t, what, ["", "the bot", "the player"][i], off, turn])


func _over() -> void:
	for t: String in TUBES:
		for fast: float in [3.0, 6.0]:
			await start({"size": 60, "pieces": []})
			var it := _laid(t, Vector3.ZERO, false)
			await frames(3)
			main.knock_prop(int(it.get_meta("prop_index")), Vector3(fast, 0, 0) * PropLib.shove_mass(t))
			var way: Array = (await watch([it], 240))[0]
			var fell := 0
			while fell < way.size() and way[fell].basis.y.y > 0.1:
				fell += 1
			if fell >= way.size():
				print("%-42s %.0f m/s: stays up, %.2f m" % [t, fast, way[-1].origin.distance_to(way[0].origin)])
				continue
			var s := _sum(t, way, mini(fell + 2, way.size() - 2))
			print("%-42s %.0f m/s: lies after %.2f s, then %.2f m, turned %.2f rad; ends %.2v" % [t, fast, fell / 60.0, s[0], s[1], way[-1].origin - way[0].origin])
			if not table:
				check(s[0] > 0.25 and s[1] > 0.3, "%s knocked over at %.0f m/s rolls off a little (%.2f m, %.2f rad)" % [t, fast, s[0], s[1]])
	if table:
		return
	# one that has rolled, and falls as the host worked it out later, still looks the way it had rolled
	for t: String in ["barrel", "pumpkin"]:
		await start({"size": 60, "pieces": []})
		var it := _laid(t, Vector3.ZERO, t == "barrel")
		await frames(3)
		main.knock_prop(int(it.get_meta("prop_index")), Vector3(2.0, 0, 0) * PropLib.shove_mass(t))
		await frames(150)
		var was: Quaternion = drawn(it).basis.get_rotation_quaternion()
		var xf := it.global_transform
		main._prop_fall_here(int(it.get_meta("prop_index")), Settle.pack([[0.0, xf], [0.2, xf.translated(Vector3(0.05, 0, 0))]]), it.get_meta("ground_offset"))
		await frames(60)
		var off: float = was.angle_to(drawn(it).basis.get_rotation_quaternion())
		check(off < 0.05, "%s that has rolled doesn't jump back as it is moved after (%.2f rad)" % [t, off])
	for t: String in ["barrel", "dungeon/barrel_large", "restaurant/jar_A_large"]:
		await start({"size": 60, "pieces": []})
		await _alike(t, Vector3.ZERO, 6.0, Vector3(4.0, 0, 0), 240, "knocked over")


# Somebody walks about as one that lies on its side, slowly: it rolls right round.
func _walk() -> void:
	for t: String in ["barrel", "dungeon/barrel_large", "restaurant/jar_A_large", "pumpkin"]:
		for fast: float in [0.8, 3.0]:
			var b: Basis = Basis() if t == "pumpkin" else SIDE
			var way := [Transform3D(b, Vector3.ZERO)]
			for i in 300:
				b = Player.goes_on(t, b, Vector3(fast / 60.0, 0, 0), 0.0, true, 1.0 / 60.0)
				way.append(Transform3D(b, way[-1].origin + Vector3(fast / 60.0, 0, 0)))
			var s := _sum(t, way)
			var r := PropLib.half_width(t)
			print("%s, walked at %.1f m/s: %.2f m along, %.2f m round" % [t, fast, s[0], s[1] * r])
			if not table:
				check(absf(s[1] * r - s[0]) < 0.1, "%s, walked about at %.1f m/s, turns as far as it goes (%.2f m, %.2f m)" % [t, fast, s[0], s[1] * r])
