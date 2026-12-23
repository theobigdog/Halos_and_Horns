# What the scripts that write the new built-in maps share (Dec 23 2026): put pieces down, keep them clear of each other and of
# the edge, scatter props to hide as, and save. One script per map sits beside this one:
#   godot --headless -s res://tools/new_maps/<map>.gd [-- --out=res://maps/<map>.json]
# North is -z. A yaw is degrees; a building's front looks to its own +z. Every place and number is a first guess. Not used by the game.
extends RefCounted

const MapData = preload("res://scripts/map_data.gd")
const MapEdge = preload("res://scripts/map_edge.gd")
const HB = preload("res://scripts/hollow_buildings.gd")
const Models = preload("res://scripts/models.gd")
const GroundBlock = preload("res://scripts/ground_block.gd")
const PropLib = preload("res://scripts/prop_library.gd")

var map := {}
var pieces := []
var taken := []                 # [middle (x, z), half size (x, z), yaw in radians, what]
var edge: RefCounted
var rng := RandomNumberGenerator.new()
var said := []                  # what went wrong, printed by save()
var floors: Callable            # optional: func(x, z) -> float, how high the floor is there (terraces); left out: 0


# `more` is any other map key: time, weather, backdrop, ceiling, ground_color, wall_color, outline...
func _init(name: String, half: float, seed: int, more := {}) -> void:
	map = {"format": 1, "name": name, "author": "Halos & Horns", "size": half, "ceiling": 26, "ground_color": "#6b625e", "wall_color": "#7d726c",
			"random_props": 0, "time": "day", "weather": "clear", "backdrop": "none", "cycle": 0}
	map.merge(more, true)
	edge = MapEdge.of(MapData.clean(map))
	rng.seed = seed


func floor_at(x: float, z: float) -> float:
	return float(floors.call(x, z)) if floors.is_valid() else 0.0


func _yaw_vec(yaw: float) -> Array:
	return [0, snappedf(yaw, 0.1), 0]


func _at(x: float, y: float, z: float) -> Array:
	return [snappedf(x, 0.001), snappedf(y, 0.001), snappedf(z, 0.001)]


# Speaks for a turned box of floor. Pieces put down with check = true complain when they run into it.
func take(x: float, z: float, w: float, d: float, yaw := 0.0, what := "") -> void:
	taken.append([Vector2(x, z), Vector2(w, d) * 0.5, deg_to_rad(yaw), what])


# Metres from a point to the nearest spoken-for box (0 inside one).
func room_at(x: float, z: float) -> float:
	var best := 99.0
	for t: Array in taken:
		best = minf(best, _off(t, Vector2(x, z)))
	return best


func _off(t: Array, p: Vector2) -> float:
	var q: Vector2 = (p - (t[0] as Vector2)).rotated(t[2])   # (a yaw about +y turns x toward -z)
	var d := Vector2(maxf(absf(q.x) - t[1].x, 0.0), maxf(absf(q.y) - t[1].y, 0.0))
	return d.length()


func _clash(x: float, z: float, w: float, d: float, yaw: float, what: String) -> void:
	for ix in 5:
		for iz in 5:
			var p := Vector2(x, z) + Vector2((ix / 4.0 - 0.5) * w, (iz / 4.0 - 0.5) * d).rotated(-deg_to_rad(yaw))
			for t: Array in taken:
				if _off(t, p) <= 0.0:
					said.append("%s at %.1f, %.1f runs into %s" % [what, x, z, t[3]])
					return
			if not edge.within(p.x, p.y, 0.3):
				said.append("%s at %.1f, %.1f goes over the edge" % [what, x, z])
				return


# A building kind. more: look, scale (even), size ([x, y, z] scales), y (over the floor), pad (m kept clear round it, default 0.3), loose = true
# (may touch others, speaks for no floor), or any other map key of the piece ("still", "sign", "dry"...).
func b(kind: String, x: float, z: float, yaw := 0.0, more := {}) -> void:
	if not kind in HB.KINDS:
		said.append("no building kind '%s'" % kind)
		return
	var p := {"type": "building", "kind": kind, "look": int(more.get("look", 0)), "pos": _at(x, floor_at(x, z) + float(more.get("y", 0.0)), z), "rot": _yaw_vec(yaw)}
	var k: Array = more.get("size", [more.get("scale", 1.0), more.get("scale", 1.0), more.get("scale", 1.0)])
	if k != [1.0, 1.0, 1.0]:
		p["size"] = k
	_rest(p, more, HB.size(kind) * MapData.vec(k), x, z, yaw, kind)


# A model id from the catalog (walls, floors, cars...). more: as b(), and repeat (copies in a row along its own x).
func m(id: String, x: float, z: float, yaw := 0.0, more := {}) -> void:
	if not Models.has(id):
		said.append("no model '%s'" % id)
		return
	var p := {"type": "model", "model": id, "pos": _at(x, floor_at(x, z) + float(more.get("y", 0.0)), z), "rot": _yaw_vec(yaw)}
	var k: Array = more.get("size", [more.get("scale", 1.0), more.get("scale", 1.0), more.get("scale", 1.0)])
	if k != [1.0, 1.0, 1.0]:
		p["size"] = k
	if int(more.get("look", 0)) > 0:
		p["look"] = int(more["look"])
	var s: Array = Models.entry(id).get("size", [1, 1, 1])
	# (a row starts with its first copy centered on the point and runs on along its longer side: its floor is taken where it really is)
	var run := Models.row_step(id, MapData.vec(k)) * (int(more.get("repeat", 1)) - 1)
	var mid := Vector2(x, z) + Vector2(run.x, run.z).rotated(-deg_to_rad(yaw)) * 0.5
	_rest(p, more, Vector3(s[0] * k[0] + absf(run.x), s[1] * k[1], s[2] * k[2] + absf(run.z)), mid.x, mid.y, yaw, id)


func _rest(p: Dictionary, more: Dictionary, s: Vector3, x: float, z: float, yaw: float, what: String) -> void:
	for key in more:
		if not key in ["look", "scale", "size", "y", "pad", "loose"]:
			p[key] = more[key]
	if not more.get("loose", false):
		var pad := float(more.get("pad", 0.3))
		_clash(x, z, s.x, s.z, yaw, what)
		take(x, z, s.x + pad * 2.0, s.z + pad * 2.0, yaw, what)
	pieces.append(p)


# A ground block by its name in GroundBlock.KINDS. y is its underside; top = y + thick. Speaks for no floor.
func g(kind: String, x: float, z: float, w: float, d: float, more := {}) -> void:
	var at := GroundBlock.KINDS.keys().find(kind)
	if at < 0:
		said.append("no ground kind '%s'" % kind)
		return
	var p := {"type": "ground", "look": at, "pos": _at(x, float(more.get("y", 0.0)), z), "rot": _yaw_vec(float(more.get("yaw", 0.0))), "size": [w, float(more.get("thick", 0.12)), d]}
	for key in more:
		if not key in ["y", "yaw", "thick"]:
			p[key] = more[key]
	pieces.append(p)


# Something to hide as, at one spot. y over the floor there. more: scale, state, fixed...
func prop(id: String, x: float, z: float, yaw := -1.0, y := 0.0, more := {}) -> void:
	if not PropLib.TYPES.has(id):
		said.append("no prop '%s'" % id)
		return
	if not edge.within(x, z, 0.8):
		said.append("prop %s at %.1f, %.1f is past the edge" % [id, x, z])
		return
	var p := {"type": "prop", "prop": id, "pos": _at(x, floor_at(x, z) + y, z), "rot": _yaw_vec(yaw if yaw >= 0.0 else rng.randf() * 360.0)}
	p.merge(more)
	pieces.append(p)
	take(x, z, 0.8, 0.8, 0.0, id)


# Each of these once, somewhere between r0 and r1 metres of a spot, clear of everything spoken for.
func around(ids: Array, x: float, z: float, r0: float, r1: float, clear := 0.45) -> void:
	for id: String in ids:
		var done := false
		for tries in 60:
			var q := Vector2(x, z) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(r0, r1)
			if edge.within(q.x, q.y, 1.3) and room_at(q.x, q.y) >= clear:
				prop(id, q.x, q.y)
				done = true
				break
		if not done:
			said.append("no room for %s round %.1f, %.1f" % [id, x, z])


func light(x: float, y: float, z: float, color := "#ffd9a0", reach := 9.0, energy := 1.6, always := true) -> void:
	pieces.append({"type": "light", "pos": _at(x, y, z), "color": color, "range": reach, "energy": energy, "always": always})


func fx(kind: String, x: float, y: float, z: float, more := {}) -> void:
	var p := {"type": "effect", "kind": kind, "pos": _at(x, y, z)}
	p.merge(more)
	pieces.append(p)


# Ice, water, bouncy pads, blocks, the shrine: any other piece as the map stores it.
func other(p: Dictionary) -> void:
	pieces.append(p)


func starts(angel: Vector2, demon: Vector2) -> void:
	for e: Array in [["angel_spawn", angel], ["demon_spawn", demon]]:
		pieces.append({"type": e[0], "pos": _at(e[1].x, floor_at(e[1].x, e[1].y) + 0.12, e[1].y)})
		take(e[1].x, e[1].y, 5.0, 5.0, 0.0, e[0])


# Cleans it as the game would, says what is wrong, and writes it. Default: tools/previews/<file>.json (not in git).
func save(file: String) -> void:
	var out := "res://tools/previews/%s.json" % file
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	map["pieces"] = pieces
	var c: Dictionary = MapData.clean(map)
	if c["pieces"].size() != pieces.size():
		said.append("the game threw away %d of %d pieces" % [pieces.size() - c["pieces"].size(), pieces.size()])
	if MapData.clean(c) != c:
		said.append("cleaning it twice changes it")
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(MapData.to_text(c))
	f.close()
	var n := {}
	for p: Dictionary in c["pieces"]:
		n[p["type"]] = int(n.get(p["type"], 0)) + 1
	print("wrote %s, %d m across: %s" % [out, roundi(float(map["size"]) * 2.0), n])
	for s: String in said:
		print("  ! " + s)
	print("%d things to look at" % said.size())
