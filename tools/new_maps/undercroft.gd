# The Undercroft: the dungeon under a castle, all indoors, 56 m across, two floors. Writes the map file; "-- --ship" writes maps/undercroft.json.
#   godot --headless --path . -s res://tools/new_maps/undercroft.gd [-- --ship]
# A great hall two floors high with a gallery round it, a ring corridor round the hall, and a ring of rooms off that which also lead into
# each other, so nothing is a dead end. Everything stands on a grid of 3 m (a dungeon wall's length); what is no room is solid rock.
# Heights: floor 0.11, walls and gallery 3.11; stone vaults hang from there on their columns, crown at 4.2 (the hall: from 6.11, crown at 7.9);
# the cells, the kitchen, the store, the bunk room and the tunnel keep flat ceilings at 3.11. undercroft_cut is the same map with its
# ceilings and upper walls off, for a look from above. North is -z. Every place and number is a first guess. Not used by the game.
extends SceneTree

const F := 0.113                 # top of the floor tiles
const UP := 3.0                  # one floor to the next
const T := {"w": "wall", "h": "wall_half", "d": "wall_door", "D": "wall_door_double", "o": "wall_open_scaffold", "c": "wall_cell_door", "g": "wall_gated",
		"b": "wall_broken", "k": "wall_cracked", "v": "wall_window_open", "a": "wall_arched", "A": "wall_archedwindow_open", "G": "wall_archedwindow_gated",
		"s": "wall_shelves", "S": "wall_scaffold", "e": "wall_window_closed", "x": "wall_doorway"}   # (x: a shut door that is part of the stone, for where the
		# rock is behind it. A door or gate that opens (d, D, c) offers E there all the same)
const OWN := {"r": "uc_arch", "q": "uc_crawl", "P": "uc_door_arch"}   # (letters of the map's own pieces, as T above)
const LOW := 4.62                # top of the rock, over the vaults of the lower floor
const PROUD := 0.004             # how much higher a pier's top is than the walls' it stands between (level with them, the two flickered: Dec 26)
const SPRING := 3.0              # where those vaults spring from, over the floor
const TORCH := "#ff9a45"
const COLD := "#5f86ff"

var k: RefCounted
var open := []                   # the rooms (Rect2): what is not in one is rock
var ends := {}                   # where walls end or meet: "x,z" -> [runs along x, runs along z]


func _initialize() -> void:
	k = load("res://tools/new_maps/kit.gd").new("The Undercroft", 28.5, 7, {"time": "night", "weather": "clear", "backdrop": "none", "mood": "undercroft",
			"ceiling": 10, "ground_color": "#211e26", "wall_color": "#2a2730"})
	k.floors = func(_x: float, _z: float) -> float: return F
	_rooms()
	_walls()
	_vaults()
	_hall()
	_ring()
	_cellar()
	_treasury()
	_guard()
	_cells()
	_bunks()
	_entry()
	_store()
	_shrine()
	_kitchen()
	_tunnel()
	_more()
	_rock()
	k.shrine(0.0, 0.0, F)   # (in the middle of the great hall, under the chandelier)
	k.finished = true
	k.save("undercroft")
	if "--ship" in OS.get_cmdline_user_args():
		load("res://scripts/bg_tasks.gd").finish_all()
		quit()
		return
	var all: Array = k.pieces
	k.pieces = all.filter(func(p: Dictionary) -> bool: return p["type"] in ["light", "prop"] or float(p["pos"][1]) < (3.05 if p.get("model", "") == "dungeon/wall" else 3.105)).duplicate(true)
	for p: Dictionary in k.pieces:   # (the rock down to the walls' height)
		if p["type"] == "block" and float(p["size"][1]) > 4.0:
			p["pos"][1] = 1.545
			p["size"][1] = 3.09
	for x in [-19.0, 0.0, 19.0]:   # (a little work light over it, so the picture reads)
		for z in [-19.0, 0.0, 19.0]:
			k.light(x, 13.0, z, "#d0c6e6", 30.0, 7.0)
	k.said = []
	k.save("undercroft_cut")
	load("res://scripts/bg_tasks.gd").finish_all()
	quit()


# --- the shell

# A room's floor and ceiling. The ceiling is the same tile turned over.
func _room(x0: float, z0: float, x1: float, z1: float, floor_id: String, top_id := "floor_tile_large", y := 0.0, top := true) -> void:
	open.append(Rect2(x0, z0, x1 - x0, z1 - z0))
	_tiles(x0, z0, x1, z1, floor_id, y, false)
	if top:
		_tiles(x0, z0, x1, z1, top_id, F + UP + F, true)


func _tiles(x0: float, z0: float, x1: float, z1: float, id: String, y: float, flip: bool) -> void:
	var s := 1.5 if "small" in id else 3.0
	var nx := ceili((x1 - x0) / s - 0.01)
	var nz := ceili((z1 - z0) / s - 0.01)
	if absf(nx * s - (x1 - x0)) > 0.01 or absf(nz * s - (z1 - z0)) > 0.01:
		k.said.append("%s sticks out of the room at %.1f, %.1f" % [id, x0, z0])
	var p := {"type": "model", "model": "dungeon/" + id, "pos": [x0 + s * 0.5, snappedf(y, 0.001), (z0 + s * 0.5) if not flip else (z0 + s * (nz - 0.5))]}
	if flip:
		p["rot"] = [180, 0, 0]
	if nx > 1:
		p["repeat"] = nx
	if nz > 1:
		p["repeat2"] = nz
	k.pieces.append(p)


func _rooms() -> void:
	_room(-9, -12, 9, 12, "floor_tile_large", "", 0.0, false)                            # great hall
	_room(-12, -15, 12, -12, "floor_tile_large", "", 0.0, false)                         # ring corridor
	_room(-12, 12, 12, 15, "floor_tile_large", "", 0.0, false)
	_room(-12, -12, -9, 12, "floor_tile_large", "", 0.0, false)
	_room(9, -12, 12, 12, "floor_tile_large", "", 0.0, false)
	_room(-27, -27, -12, -12, "floor_dirt_large", "", 0.0, false)                        # wine cellar
	_room(-6, -27, 6, -15, "floor_tile_small", "", 0.0, false)                           # treasury
	_room(-12, -21, -6, -18, "floor_dirt_large", "", 0.0, false)                         # ...and its two side ways
	_room(6, -21, 12, -18, "floor_tile_large", "", 0.0, false)
	_room(12, -24, 27, -12, "floor_tile_large", "", 0.0, false)                          # guard room
	# (these two are no whole number of 3 m tiles wide: small ones, or a tile sticks out into the next room, level with what lies there. Dec 26)
	_room(12, -12, 19.5, 12, "floor_tile_small", "", 0.0, false)                         # lock-ups and the cells' passage
	_room(19.5, -12, 24, 12, "floor_tile_small", "floor_tile_small")                     # cells
	_room(24, -12, 27, 12, "floor_dirt_large", "floor_wood_large_dark")                  # the tunnel behind them
	_room(12, 12, 27, 21, "floor_wood_large", "floor_wood_large")                        # bunk room
	_room(-6, 15, 6, 27, "floor_tile_large", "", 0.0, false)                             # way in
	_room(-12, 18, -6, 21, "floor_tile_large", "", 0.0, false)
	_room(6, 18, 12, 21, "floor_tile_large", "", 0.0, false)
	_room(-24, 12, -12, 24, "floor_dirt_large", "floor_wood_large")                      # store
	_room(-24, 3, -12, 12, "floor_tile_large", "", 0.0, false)                           # chapel of the damned
	_room(-27, -12, -12, 3, "floor_tile_small", "floor_wood_large")                      # kitchen


# A run of wall from (x, z) along +x or +z, one letter a piece (T above; h is half as long, "_" leaves 3 m open, "." 1.5 m).
func _run(along: String, x: float, z: float, row: String, y := 0.0) -> void:
	var at := Vector2(x, z)
	var go := Vector2(1, 0) if along == "x" else Vector2(0, 1)
	var low := y - (0.0 if along == "x" else 0.003)   # (3 mm: where two walls cross, their tops were in one plane. Dec 26)
	for c in row:
		var long := 1.5 if c in "h." else 3.0
		var mid := at + go * long * 0.5
		if not c in "_.":
			if OWN.has(c):
				k.b(OWN[c], mid.x, mid.y, 0.0 if along == "x" else 90.0, {"loose": true, "y": low})
			else:
				k.m("dungeon/" + T[c], mid.x, mid.y, 0.0 if along == "x" else 90.0, {"loose": true, "y": low})
			if y == 0.0:
				if c in "doDcrqx":   # (nobody stands in a doorway)
					k.take(mid.x, mid.y, 2.4, 3.4, 0.0 if along == "x" else 90.0, "a doorway")
				k.take(mid.x, mid.y, long, 1.0, 0.0 if along == "x" else 90.0, "a wall")
				for e: Vector2 in [at, at + go * long]:
					var key := "%.1f,%.1f" % [e.x, e.y]
					if not ends.has(key):
						ends[key] = [0, 0, e]
					ends[key][0 if along == "x" else 1] += 1
		at += go * long


func _walls() -> void:
	# great hall
	_run("x", -9, -12, "wrwwrw")
	_run("x", -9, 12, "wwrrww")
	_run("z", -9, -12, "warwwraw")
	_run("z", 9, -12, "wrwaawrw")
	# ring corridor, and the rooms' walls on it
	_run("x", -12, -15, "wwkDgwkw")
	_run("x", -12, 15, "wkwrrwww")
	_run("z", -12, -15, "dwwdwwdwwd")
	_run("z", 12, -15, "dqwwrrwqwd")
	# wine cellar
	_run("x", -27, -27, "wswws")
	_run("z", -27, -27, "wwkww")
	_run("z", -12, -27, "wwqw")
	_run("x", -27, -12, "wwrww")
	# treasury
	_run("x", -6, -27, "wwww")
	_run("z", -6, -27, "wwdw")
	_run("z", 6, -27, "wwdw")
	_run("x", -12, -21, "ww")
	_run("x", -12, -18, "ww")
	_run("x", 6, -21, "ww")
	_run("x", 6, -18, "ww")
	# guard room (its south wall: the cell block's door in the middle of a half metre grid, and the tunnel's)
	_run("x", 12, -24, "wGwGw")
	_run("z", 12, -24, "wdw")
	_run("z", 27, -24, "wwww")
	_run("x", 12, -12, "hwdwhd")
	# cells: a passage, and off it four pairs of cells, each pair knocked into one at the back; a crawl hole from each pair to the next.
	# Behind them runs a tunnel that somebody dug: two of the pairs have a door on it, one a hole. West of the passage: two lock-ups
	# either side of the warder's lobby.
	_run("z", 24, -12, "wdwqkwdw")
	_run("z", 19.5, -12, "cccccccc")
	for i in range(1, 8):
		_run("x", 19.5, -12 + 3 * i, "w." if i % 2 == 1 else "qh")
	_run("z", 16.5, -12, "gcwrrwcg")
	_run("x", 12, -3, "dh")
	_run("x", 12, 3, "dh")
	_run("z", 27, -12, "wwkwwwkw")
	for z in [-6.0, 0.0, 6.0]:
		_run("x", 24, z, "o")
	# bunk room
	_run("x", 12, 12, "hwdwhd")
	_run("z", 27, 12, "www")
	_run("x", 12, 21, "wwkww")
	_run("z", 12, 15, "wd")
	# way in
	_run("z", -6, 15, "wdww")
	_run("z", 6, 15, "wdww")
	_run("x", -6, 27, "wxxw")
	_run("x", -12, 18, "ww")
	_run("x", -12, 21, "ww")
	_run("x", 6, 18, "ww")
	_run("x", 6, 21, "ww")
	# store
	_run("x", -24, 12, "wwrw")
	_run("z", -24, 12, "wkww")
	_run("x", -24, 24, "wssw")
	_run("z", -12, 15, "wdw")
	# chapel of the damned
	_run("z", -24, 3, "wGw")
	# kitchen
	_run("z", -27, -12, "wwwww")
	_run("x", -27, 3, "wwdww")
	# a pier wherever walls turn a corner
	for key: String in ends:
		var e: Array = ends[key]
		if e[0] > 0 and e[1] > 0:
			k.m("dungeon/pillar", e[2].x, e[2].y, 0, {"loose": true, "y": PROUD})
			k.take(e[2].x, e[2].y, 1.2, 1.2, 0, "a pier")


# A room's vaults: bays between the lines xs and zs, a column under every corner that stands free (thick: its width against the piece's own).
func _bays(xs: Array, zs: Array, look := 0, thick := 1.0) -> void:
	for i in xs.size() - 1:
		for j in zs.size() - 1:
			k.b("uc_vault", (xs[i] + xs[i + 1]) * 0.5, (zs[j] + zs[j + 1]) * 0.5, 0, {"loose": true, "y": SPRING, "look": look,
					"size": [(xs[i + 1] - xs[i]) / 4.0, 1.0, (zs[j + 1] - zs[j]) / 4.0]})
			if i > 0 and j > 0:
				k.b("uc_column", xs[i], zs[j], 0, {"size": [thick, 1.0, thick], "pad": 0.05})


# The half-round gaps between a vault's edge and the wall under it: the same masonry, half as big, on top of the wall.
func _over(along: String, x: float, z: float, long: float, off := 0.0, y := SPRING, unit := 1.5, up := 0.5) -> void:
	var n := roundi(long / unit)
	var at := Vector2(x + unit * 0.5, z + off) if along == "x" else Vector2(x + off, z + long - unit * 0.5)
	k.m("dungeon/wall", at.x, at.y, 0.0 if along == "x" else 90.0, {"loose": true, "y": y - (0.02 if along == "x" else 0.023), "size": [unit / 3.0, up, 0.3], "repeat": n})   # (3 mm, where two cross)


func _vaults() -> void:
	_bays([-27, -22, -17, -12], [-27, -22, -17, -12])                   # cellar
	_bays([-6, -2, 2, 6], [-27, -21, -15])                              # treasury
	_bays([12, 17, 22, 27], [-24, -18, -12])                            # guard room
	_bays([-6, -2, 2, 6], [15, 21, 27])                                 # way in
	_bays([-24, -20, -16, -12], [3, 6, 9, 12], 2, 0.72)                 # chapel
	for q: Array in [[-12, -15, 12, -12], [-12, 12, 12, 15], [-12, -12, -9, 12], [9, -12, 12, 12], [-12, -21, -6, -18], [6, -21, 12, -18],
			[-12, 18, -6, 21], [6, 18, 12, 21], [16.5, -12, 19.5, 12]]:   # ring, side ways, the cells' passage
		for i in roundi((q[2] - q[0]) / 3.0):
			for j in roundi((q[3] - q[1]) / 3.0):
				_bays([q[0] + 3.0 * i, q[0] + 3.0 * i + 3.0], [q[1] + 3.0 * j, q[1] + 3.0 * j + 3.0])
	for z in [-12.0, -7.5, 3.0, 7.5]:                                   # lock-ups, and the lobby between them
		_bays([12, 16.5], [z, z + 4.5], 2)
	_bays([12, 16.5], [-3, 3])
	for q: Array in [["x", -27, -27, 15], ["z", -27, -27, 15], ["x", -27, -12, 15], ["z", -12, -27, 42], ["x", -6, -27, 12], ["z", -6, -27, 12],
			["z", 6, -27, 12], ["x", -12, -21, 6], ["x", -12, -18, 6], ["x", 6, -21, 6], ["x", 6, -18, 6], ["x", -12, -15, 24], ["x", -12, 15, 24],
			["z", 12, -24, 39], ["x", 12, -24, 15], ["z", 27, -24, 12], ["x", 12, -12, 15], ["z", 16.5, -12, 24], ["z", 19.5, -12, 24], ["x", 12, -3, 4.5],
			["x", 12, 3, 4.5], ["x", 12, 12, 7.5], ["z", -6, 15, 12], ["z", 6, 15, 12], ["x", -6, 27, 12], ["x", -12, 18, 6], ["x", -12, 21, 6],
			["x", 6, 18, 6], ["x", 6, 21, 6], ["z", -12, 18, 3], ["z", 12, 18, 3], ["z", -24, 3, 9], ["x", -24, 3, 12], ["x", -24, 12, 12]]:
		_over(q[0], q[1], q[2], q[3])
	# (the ring against the hall: behind the hall's own upper walls, whose windows would show)
	_over("x", -9, -12, 18, -0.28)
	_over("x", -9, 12, 18, 0.28)
	_over("z", -9, -12, 24, -0.28)
	_over("z", 9, -12, 24, 0.28)
	# the great hall's, twice as high up and half as high again
	var xs := [-9.0, -3.2, 3.2, 9.0]
	var zs := [-12.0, -9.0, -2.6, 2.6, 9.0, 12.0]
	for i in 3:
		for j in 5:
			k.b("uc_vault", (xs[i] + xs[i + 1]) * 0.5, (zs[j] + zs[j + 1]) * 0.5, 0, {"loose": true, "y": SPRING * 2.0, "look": 2 if i == 1 and j == 2 else 1 if i == 1 else 0,
					"size": [(xs[i + 1] - xs[i]) / 4.0, 1.6, (zs[j + 1] - zs[j]) / 4.0]})
	for x in [-3.2, 3.2]:
		for z in [-9.0, -2.6, 2.6, 9.0]:
			k.b("uc_column_tall", x, z, 0, {"pad": 0.05})
	for z in [-12.0, 12.0]:
		_over("x", -9, z, 18, 0.0, SPRING * 2.0, 2.25, 0.76)
	for x in [-9.0, 9.0]:
		_over("z", x, -12, 24, 0.0, SPRING * 2.0, 2.4, 0.76)


# Everything that is no room, up over the vaults: solid rock, in as few blocks as a simple sweep finds.
func _rock() -> void:
	const S := 1.5
	var n := 38
	var o := -28.5
	var free := []
	for j in n:
		var row := []
		for i in n:
			var c := Vector2(o + (i + 0.5) * S, o + (j + 0.5) * S)
			row.append(not open.any(func(r: Rect2) -> bool: return r.has_point(c)))
		free.append(row)
	for j in n:
		for i in n:
			if not free[j][i]:
				continue
			var w := 1
			while i + w < n and free[j][i + w]:
				w += 1
			var d := 1
			while j + d < n and range(i, i + w).all(func(q: int) -> bool: return free[j + d][q]):
				d += 1
			for jj in range(j, j + d):
				for ii in range(i, i + w):
					free[jj][ii] = false
			k.pieces.append({"type": "block", "pos": [o + (i + w * 0.5) * S, LOW * 0.5, o + (j + d * 0.5) * S], "size": [w * S, LOW, d * S], "color": "#37333d"})


# --- small helpers

func P(id: String, x: float, z: float, yaw := -1.0, y := 0.0, more := {}) -> void:
	k.prop(id, x, z, yaw, y, more)


func D(id: String, x: float, z: float, yaw := 0.0, more := {}) -> void:   # scenery from the dungeon set
	var q := {"loose": true}
	q.merge(more, true)
	k.m("dungeon/" + id if not "/" in id else id, x, z, yaw, q)
	if float(more.get("y", 0.0)) < 1.5:
		var s: Array = k.Models.entry("dungeon/" + id if not "/" in id else id).get("size", [1, 1, 1])
		k.take(x, z, s[0], s[2], yaw, id)


# A torch on a wall: its iron cage and a warm pool. The wall's face is 0.375 from the grid line; yaw is the way it looks into the room.
func torch(x: float, z: float, yaw: float, y := 1.75, reach := 8.0, energy := 2.2) -> void:
	k.b("sconce_medieval_torch", x, z, yaw, {"loose": true, "y": y, "size": [1.5, 1.5, 1.5]})
	var out := Vector2(0, 1).rotated(-deg_to_rad(yaw)) * 0.75
	# (the torch has a light of its own; this one carries it down the wall. Pulled in to three quarters, Dec 23: lights were 60% of the map's cost on Low)
	k.light(x + out.x, F + y + 1.0, z + out.y, TORCH, reach * 0.75, energy * 1.2)


# --- the rooms

# A length of the gallery's railing.
func _rail(x: float, z: float, yaw: float, long: float) -> void:
	k.m("dungeon/barrier", x, z, yaw, {"loose": true, "y": UP - 0.012, "size": [long / 3.0, 1.0, 1.0]})


func _hall() -> void:
	# the gallery: boards on beams on piers, a railing along its edge
	_tiles(-9, -12, 9, -9, "floor_wood_large", UP, false)
	_tiles(-9, 9, 9, 12, "floor_wood_large", UP, false)
	_tiles(-9, -9, -6, 9, "floor_wood_large", UP, false)
	_tiles(6, -9, 9, 9, "floor_wood_large", UP, false)
	_tiles(-9, -12, 9, -9, "floor_wood_large_dark", UP, true)
	_tiles(-9, 9, 9, 12, "floor_wood_large_dark", UP, true)
	_tiles(-9, -9, -6, 9, "floor_wood_large_dark", UP, true)
	_tiles(6, -9, 9, 9, "floor_wood_large_dark", UP, true)
	for s in [-1.0, 1.0]:
		k.pieces.append({"type": "block", "pos": [s * 6.1, 2.72, 0], "size": [0.4, 0.36, 18.6], "color": "#3d2a1e"})
		k.pieces.append({"type": "block", "pos": [0, 2.72, s * 9.1], "size": [11.8, 0.36, 0.4], "color": "#3d2a1e"})
		for z in [-9.3, -3.1, 3.1, 9.3]:
			D("pillar" if absf(z) > 5.0 else "pillar_decorated", s * 6.45, z, 90.0 if s < 0 else 270.0, {"y": -F})
	# the railing. The great stair comes up in the middle of the north side, a smaller one in the south-west
	for i in 6:
		_rail(6.2, -7.5 + 3 * i, 90, 3.0)
	for i in 4:
		_rail(-6.2, -7.5 + 3 * i, 90, 3.0)
	_rail(-6.2, 3.7, 90, 1.4)
	_rail(-6.2, 8.2, 90, 1.6)
	for s in [-1.0, 1.0]:
		_rail(s * 4.97, -9.2, 0, 2.45)
		_rail(s * 2.22, -9.2, 0, 1.04)   # (from the column to behind the stair's post: a gap beside it showed the floor below)
		_rail(s * 4.97, 9.2, 0, 2.45)
		_rail(s * 1.32, 9.2, 0, 2.64)
	for x in [-6.2, 6.2]:   # (posts where the railings turn)
		for z in [-9.2, 9.2]:
			k.m("dungeon/column", x, z, 0, {"loose": true, "y": UP - 0.012})
	for z in [4.4, 7.4]:
		k.m("dungeon/column", -6.2, z, 0, {"loose": true, "y": UP - 0.012})
	k.b("uc_stair", 0, -6.25, 0, {"look": 1, "loose": true})
	k.take(0, -6.25, 5.7, 5.6, 0, "the great stair")
	D("stairs_narrow", -4.5, 5.9, 90)
	# upper walls: barred windows with the moon in them, high over the hall; a portal that leads nowhere behind the throne
	_run("x", -9, -12, "wGh_hGw", UP)
	_run("x", -9, 12, "wGaaGw", UP)
	_run("z", -9, -12, "wwGwwGww", UP)
	_run("z", 9, -12, "wwGwwGww", UP)
	for q: Array in [[0, -12, 17.6, 0.3], [0, 12, 17.6, 0.3], [-9, 0, 0.3, 23.6], [9, 0, 0.3, 23.6]]:   # (behind the joint between the lower walls and these: no light through it)
		k.pieces.append({"type": "block", "pos": [q[0], UP + F, q[1]], "size": [q[2], 0.14, q[3]], "color": "#4a423c"})
	k.b("uc_door_arch", 0, -11.65, 0, {"loose": true, "y": UP})
	k.m("dungeon/wall", 0, -12.26, 0, {"loose": true, "y": UP, "size": [1, 1, 0.3]})
	for w: Array in [[-4.5, -12.12, 0], [4.5, -12.12, 0], [-4.5, 12.12, 0], [4.5, 12.12, 0], [-9.12, -4.5, 1], [-9.12, 4.5, 1], [9.12, -4.5, 1], [9.12, 4.5, 1]]:
		k.pieces.append({"type": "block", "pos": [w[0], 4.62, w[1]], "size": [2.4, 2.4, 0.05] if w[2] == 0 else [0.05, 2.4, 2.4], "color": "#1c2f6e"})
		k.light(w[0] * (0.8 if w[2] == 1 else 1.0), 4.9, w[1] * (0.85 if w[2] == 0 else 1.0), COLD, 4.6, 1.6)
	for c: Array in [[-9, -12], [9, -12], [-9, 12], [9, 12]]:
		k.m("dungeon/pillar", c[0], c[1], 0, {"loose": true, "y": UP + PROUD})
	for z in [-5.8, 0.0, 5.8]:
		k.b("hell_chandelier", 0, z, 0, {"loose": true, "y": 5.35, "size": [2.1, 2.1, 2.1]})
		k.light(0, 5.7, z, "#ffa450", 14.0, 2.6)
	for g: Array in [[-7.4, -7.0], [7.4, -7.0], [-7.4, 6.5], [7.4, 6.5], [2.0, 10.4]]:
		k.light(g[0], UP + 2.0, g[1], "#ffb060", 6.0, 1.8)
	# banners on the gallery's edge and either side of the portal
	for s in [-1.0, 1.0]:
		k.m("dungeon/banner_shield_red", s * 2.35, -11.5, 0, {"loose": true, "y": UP + 0.4})
		for z in [-6.2, 0.0, 6.2]:
			if s > 0 or z < 0:
				k.m("dungeon/banner_thin_red", s * 5.8, z, 270 if s > 0 else 90, {"loose": true, "y": 0.62})
	P("med_throne", 0, -10.35, 0, UP)
	for s in [-1.0, 1.0]:
		k.b("hell_brazier", s * 1.9, -10.6, 0, {"loose": true, "y": UP})
		k.light(s * 1.9, UP + 1.9, -10.2, TORCH, 6.0, 1.8)
	# the hall floor: a red runner from the south doors to the stair, two tables laid for a feast between the columns
	for i in 5:
		k.b("uc_runner", 0, -2.0 + i * 3.0, 0, {"loose": true, "look": 1 if i == 4 else 0})
	for s in [-1.0, 1.0]:
		D("table_long_decorated_A" if s < 0 else "table_long_decorated_C", s * 4.9, -1.5, 0)
		D("table_long_tablecloth_decorated_A", s * 4.9, 1.5, 0)
		P("dungeon/chair", s * 3.75, -0.7, 90 if s > 0 else 270)
		P("dungeon/chair", s * 3.75, 0.8, 90 if s > 0 else 270)
		P("dungeon/chair", s * 6.05, -1.4, 270 if s > 0 else 90)
	P("dungeon/stool", 6.05, 1.2)
	P("med_tankard", -4.9, 0.2, -1, 0.77)
	k.b("hell_brazier", 4.7, 6.4, 0, {"loose": true})
	k.take(4.7, 6.4, 1.2, 1.2)
	k.light(4.7, 1.9, 6.4, TORCH, 7.5, 2.2)
	for s in [-1.0, 1.0]:
		k.b("hell_brazier", s * 4.3, -6.4, 0, {"loose": true})
		k.take(s * 4.3, -6.4, 1.2, 1.2)
		k.light(s * 4.3, 1.9, -6.4, TORCH, 7.5, 2.2)
	# the hearth, under the west gallery
	k.b("uc_hearth", -8.0, 0, 90, {"loose": true})
	k.take(-8.0, 0, 3.0, 1.4, 90, "the hearth")
	k.light(-6.7, 1.3, 0, "#ff8c3d", 11.0, 2.4)
	# under the gallery
	for t: Array in [[-8.6, -10.5, 90], [8.6, -4.5, 270], [8.6, 4.5, 270], [6.0, 11.6, 180], [-6.0, 11.6, 180]]:
		torch(t[0], t[1], t[2], 1.6, 6.5, 1.7)
	for s in [-1.0, 1.0]:   # (candles in the wall either side of the stair)
		k.b("uc_niche", s * 2.45, -11.62, 0, {"loose": true, "y": 1.3})
	P("dungeon/barrel_small", 3.75, -4.55)
	P("dungeon/barrel_small", 4.65, -4.2)
	P("dungeon/keg", -4.3, -4.5, 200)
	P("dungeon/barrel_small", 7.6, -10.6)
	P("dungeon/barrel_small", 5.9, -10.6)
	P("medieval/weaponrack", -7.7, 2.6, 90)
	P("dungeon/trunk_large_A", 7.7, 0.2, 270)
	P("dungeon/table_medium", 7.45, 2.9, 0)
	P("dungeon/candle_triple", 7.45, 2.9, -1, 0.77)
	P("halloween/lantern_standing", -7.8, -2.6)
	P("dungeon/box_large", -7.6, 10.6, 0)
	P("dungeon/shelves", 3.6, 11.0, 180)
	# on the gallery
	for t: Array in [[-8.6, 0.0, 90], [8.6, 0.0, 270], [0.0, 11.6, 180]]:
		torch(t[0], t[1], t[2], UP + 1.3, 7.0, 1.8)
	P("bookcase_tall_hell", -4.6, 10.9, 180, UP)
	P("rocking_chair", 5.2, 10.5, 200, UP)
	P("med_lectern", -7.7, -10.3, 45, UP)
	P("med_candles", 7.7, -10.6, 0, UP)
	P("dungeon/trunk_medium_B", 7.7, -3.0, 270, UP)
	P("dungeon/chair", -7.8, -3.2, 90, UP)
	P("dungeon/table_small", -7.8, 3.4, 90, UP)
	P("painting", 7.9, 3.4, 270, UP)


func _ring() -> void:
	for t: Array in [[-7.5, -14.6, 0], [7.5, -12.4, 180], [-11.6, -4.5, 90], [-9.4, 6.0, 270], [11.6, -7.5, 270], [9.4, 9.0, 90], [-7.5, 12.4, 0], [7.5, 14.6, 180], [11.6, 7.5, 270], [-11.6, -10.5, 90]]:
		torch(t[0], t[1], t[2], 1.7, 7.5, 2.0)
	P("dungeon/barrel_small", -8.6, -13.75, 0)
	P("dungeon/trunk_small_A", 8.4, -13.8, 0)
	P("dungeon/box_small", -10.75, -1.0, 0)
	P("dungeon/barrel_small", 10.15, -9.4, 0)
	P("med_sack", -8.6, 13.1)
	for b: Array in [[0.0, -12.42, 180], [-9.42, -10.4, 270], [9.42, 10.4, 90]]:
		k.m("dungeon/banner_patternA_red", b[0], b[1], b[2], {"loose": true, "y": 0.5})


func _cellar() -> void:   # wine: tuns along the walls, kegs on their sides, racks across the middle
	for x in [-24.4, -21.6, -18.8]:
		D("keg_decorated", x, -25.7, 0)
	for z in [-20.2, -17.4]:
		D("keg_decorated", -25.7, z, 90)
	D("barrel_large_decorated", -13.6, -25.4)
	for z in [-20.75, -18.25]:   # (racks back to back down the middle)
		k.b("uc_wine_rack", -19.2, z, 90, {"look": 0 if z < -20 else 1, "loose": true})
		k.b("uc_wine_rack", -19.8, z, 270, {"look": 1 if z < -20 else 0, "loose": true})
	k.take(-19.5, -19.5, 1.2, 5.0, 0, "the wine racks")
	k.b("uc_wine_rack", -12.68, -16.5, 270, {"loose": true})
	k.b("uc_wine_rack", -12.68, -22.7, 270, {"look": 1, "loose": true})
	k.b("uc_wine_rack", -14.6, -12.68, 180, {"look": 1, "loose": true})
	for q: Array in [[-12.9, -16.5, 0.8, 2.6], [-12.9, -22.7, 0.8, 2.6], [-14.6, -12.9, 2.6, 0.8]]:
		k.take(q[0], q[1], q[2], q[3], 0, "a wine rack")
	P("dungeon/keg", -15.6, -25.4, 0)
	P("dungeon/keg", -25.4, -23.4, 90)
	P("dungeon/barrel_large", -14.4, -19.0)
	P("dungeon/barrel_large", -25.3, -14.0)
	P("dungeon/barrel_large", -21.2, -15.3)
	P("dungeon/barrel_small", -23.6, -13.7)
	P("dungeon/barrel_small", -18.0, -22.6)
	P("dungeon/table_medium", -16.9, -14.6, 0)
	P("dungeon/bottle_A_green", -17.2, -14.4, -1, 0.77)
	P("dungeon/bottle_C_brown", -16.5, -14.9, -1, 0.77)
	for t: Array in [[-22.5, -12.4, 180], [-26.6, -21.5, 90], [-12.4, -24.9, 270], [-17.4, -26.6, 0]]:
		torch(t[0], t[1], t[2], 1.75, 8.5, 2.2)
	for q: Array in [[-24.5, -24.5], [-14.5, -20.0], [-22.0, -15.0]]:
		k.light(q[0], 2.6, q[1], "#ffb468", 8.0, 1.8)
	k.light(-18.0, 2.6, -19.5, "#ffb468", 7.0, 1.6)
	P("dungeon/box_small", -9.6, -19.5)   # (in the crawl to the treasury)
	k.light(-8.5, 1.8, -19.5, COLD, 5.0, 1.2)


func _treasury() -> void:
	D("coin_hoard", -2.6, -24.1, 20)
	D("coin_heap", 4.1, -25.2, 140)
	D("coin_heap", -3.9, -17.1, 60)
	D("coin_stack_large", 3.7, -20.1, 30)
	D("coin_stack_medium", 0.9, -20.3, 10)
	D("coin_stack_medium", -2.7, -19.9, 80)
	D("coin_stack_small", 2.9, -18.7, 80)
	D("sword_shield_gold", 1.5, -26.6, 0, {"y": 1.7})
	D("sword_shield_gold", 3.9, -26.6, 0, {"y": 1.7})
	P("dungeon/chest_gold", 1.9, -25.4, 0)
	P("dungeon/chest_gold", 4.6, -22.0, 270)
	P("dungeon/chest", 4.5, -16.5, 270)
	P("dungeon/chest_gold", -4.6, -21.3, 80)
	P("weapon_shield_heater", 1.5, -18.0)
	P("dungeon/trunk_large_C", 2.4, -16.4, 180)
	P("med_candles", -1.0, -18.9)
	P("weapon_angel_sword", -0.4, -17.4)
	for t: Array in [[-3.0, -26.6, 0], [5.6, -24.0, 270], [-5.6, -22.6, 90], [4.6, -15.4, 180]]:
		torch(t[0], t[1], t[2], 1.75, 8.0, 2.2)
	k.light(0, 2.3, -22.0, "#ffcf5a", 8.5, 2.2)
	torch(9.0, -20.6, 0, 1.7, 6.0, 1.6)


func _guard() -> void:
	D("table_long", 19.5, -17.9, 90)
	D("crates_stacked", 13.8, -22.2, 0)
	D("barrel_small_stack", 23.4, -22.9, 0)
	D("table_medium_broken", 14.4, -18.0, 20)
	P("dungeon/plate_food_B", 18.9, -17.8, -1, 0.77)
	P("med_tankard", 20.2, -18.1, -1, 0.77)
	for c: Array in [[18.6, -16.6, 180], [20.4, -16.6, 180], [18.7, -19.2, 0], [20.5, -19.2, 0]]:
		P("dungeon/chair", c[0], c[1], c[2])
	P("weaponrack_armed", 18.0, -22.9, 0)
	P("weaponrack_armed", 25.7, -20.4, 270)
	P("medieval/weaponrack", 25.7, -17.0, 270)
	P("weaponrack_armed", 20.9, -22.9, 0)
	P("med_dummy", 14.6, -14.4, 60)
	P("medieval/target", 22.4, -13.6, 330)
	P("weapon_quiver", 21.0, -13.7)
	P("dungeon/barrel_large", 25.4, -22.4, 0)
	D("sword_shield", 21.0, -12.42, 180, {"y": 1.8, "loose": true})
	for t: Array in [[16.5, -23.6, 0], [26.6, -18.6, 270], [12.4, -16.5, 90], [22.6, -12.4, 180]]:
		torch(t[0], t[1], t[2], 1.75, 8.5, 2.2)
	k.light(19.5, 2.4, -18.0, "#ffb468", 8.0, 1.6)
	for x in [16.5, 22.5]:   # (the moon in the two barred windows)
		k.pieces.append({"type": "block", "pos": [x, 1.6, -24.13], "size": [2.4, 2.4, 0.05], "color": "#1c2f6e"})
		k.light(x, 2.2, -23.0, COLD, 5.0, 1.2)


func _cells() -> void:
	# four pairs of cells: the pallets against the wall that is left between the two of each
	# (What is loose stays out of the doors' way, here and in every room: a door stops at it, and shoves. test_builtin_maps.gd swings them all.)
	D("bed_frame", 21.25, -9.95, 90)
	D("bed_floor", 21.25, -2.05, 90)
	D("bed_floor", 21.25, 3.95, 90)
	D("bed_frame", 21.25, 9.95, 90)
	for q: Array in [["med_bucket", 22.9, -11.1], ["dungeon/stool", 21.7, -8.3], ["halloween/skull", 22.8, -5.0], ["dungeon/box_small", 22.5, -0.85],
			["halloween/ribcage", 22.9, 0.9], ["halloween/bone_C", 22.9, 5.0], ["dungeon/barrel_small", 21.7, 8.2], ["dungeon/chair", 22.9, 11.0]]:
		P(q[0], q[1], q[2])
	# lock-ups: a cage and stocks
	k.b("pillory_cage", 14.0, -9.6, 90, {"loose": true, "look": 3})
	k.take(14.0, -9.6, 1.2, 2.4)
	k.b("stocks", 14.2, 9.0, 90, {"loose": true, "look": 3})
	k.take(14.2, 9.0, 1.4, 2.6)
	P("dungeon/bed_frame", 15.65, 4.45, 0)
	P("med_cage", 13.7, -5.6)
	P("tool_tongs_rack", 15.2, 11.0, 180)
	# the warder's lobby
	D("table_medium", 14.2, 1.4)
	P("dungeon/chair", 13.1, 0.5, 90)
	P("dungeon/keyring", 14.2, 1.4, -1, 0.77)
	P("dungeon/trunk_medium_C", 15.75, 0.0, 270)
	for t: Array in [[18.93, 0.0, 270], [16.9, -4.6, 90], [16.9, 4.6, 90], [18.93, 9.0, 270], [18.93, -9.0, 270], [12.4, -6.0, 90], [12.4, 7.5, 90]]:
		torch(t[0], t[1], t[2], 1.75, 6.5, 1.8)
	for z in [-9.0, -3.0, 3.0, 9.0]:
		k.light(22.0, 2.4, z, COLD, 5.0, 1.5)


func _tunnel() -> void:   # dug from the cells by hand and never found: props of raw timber, spoil, a cart
	D("rubble_half", 26.2, -9.3, 270)
	D("rubble_stone", 26.4, 9.2, 270, {"size": [0.7, 0.6, 0.6]})
	P("tool_pickaxe_medieval", 25.4, -3.3, -1.0, 0.05)
	P("med_bucket", 24.9, -5.0)
	P("halloween/lantern_standing", 26.1, -4.9)
	P("med_sack", 26.1, 1.0)
	P("crate", 25.9, 2.2)
	P("dungeon/barrel_small", 25.0, 4.9)
	P("med_rope", 25.9, 6.8)
	for z in [-8.4, -1.6, 4.4, 10.6]:
		torch(26.6, z, 270, 1.6, 5.5, 1.5)


# More to hide as, so that few things stand there as the only one of their kind: along the corridors and in the emptier corners.
func _more() -> void:
	for q: Array in [["dungeon/barrel_small", -1.9, -12.95], ["dungeon/box_small", 3.6, -14.15, 0], ["med_sack", 11.1, 4.6], ["dungeon/trunk_medium_A", -11.15, 1.4, 90],
			["crate", -9.95, -7.4, 0], ["halloween/lantern_standing", 8.4, 14.2], ["dungeon/stool", -9.95, 1.8], ["dungeon/trunk_small_B", 5.0, 12.8, 0],
			["dungeon/barrel_large", 4.8, 16.2], ["med_sack", -5.1, 17.2], ["crate", 4.9, 23.4, 0], ["dungeon/barrel_small", -23.4, -19.4], ["dungeon/barrel_small", -15.6, -20.6],
			["dungeon/trunk_large_B", 25.7, -14.9, 270], ["dungeon/stool", 24.0, -18.4], ["dungeon/chair", 15.0, -20.6], ["dungeon/box_small", -20.4, 16.2, 0],
			["crate", -16.9, 20.3, 0], ["dungeon/barrel_large", -14.0, 16.4], ["med_candles", -21.6, 10.9], ["halloween/coffin", -18.0, 10.6, 90], ["dungeon/stool", 21.0, 14.0],
			["dungeon/barrel_small", 26.0, 20.0], ["dungeon/box_small", 13.2, 17.2, 0], ["halloween/skull", 13.2, 11.0],
			["dungeon/barrel_small", 13.1, -7.5], ["med_candles", 15.4, -10.9], ["restaurant/crate_tomatoes", -15.4, -9.0, 0]]:
		var wide: float = maxf(k.size_of(q[0]).x, k.size_of(q[0]).z) * 0.5
		if k.room_at(q[1], q[2]) < wide - 0.1 and q[0] != "halloween/coffin":
			k.said.append("%s at %.1f, %.1f has %.2f m of room, wants %.2f" % [q[0], q[1], q[2], k.room_at(q[1], q[2]), wide])
		P(q[0], q[1], q[2], q[3] if q.size() > 3 else -1.0)
	for q: Array in [["dungeon/chair", 7.7, 7.3, 270], ["dungeon/box_small", -7.8, 9.9, 0], ["med_candles", 7.8, 10.8], ["dungeon/trunk_medium_C", 5.3, -11.0, 0]]:
		P(q[0], q[1], q[2], q[3] if q.size() > 3 else -1.0, UP)


func _bunks() -> void:
	for x in [15.4, 18.4, 21.4, 24.4]:
		# (pillows to the wall; the one with a table beside it is set over, so that its bed stands in the row and clear of the trunk)
		D("bed_frame" if x != 21.4 else "bed_decorated", x if x != 21.4 else 20.56, 19.2, 180)
	D("bed_frame", 22.6, 14.1, 0)
	P("dungeon/bed_frame", 14.6, 14.3, 0)
	P("dungeon/trunk_large_A", 16.9, 19.7, 180)
	P("dungeon/trunk_large_B", 23.0, 19.7, 180)
	P("dungeon/trunk_medium_A", 14.3, 19.8, 180)
	D("table_medium_tablecloth", 18.4, 15.6)
	P("dungeon/candle_triple", 18.4, 15.6, -1, 0.77)
	P("dungeon/chair", 17.1, 15.9, 90)
	P("dungeon/chair", 19.7, 15.2, 270)
	P("dungeon/table_small", 23.65, 13.6, 0)
	P("halloween/lantern_standing", 23.65, 13.6, -1, 0.77)
	k.m("furniture/rug_rectangle_B", 21.2, 16.6, 90, {"loose": true, "size": [1.3, 1, 1.3]})
	for t: Array in [[19.9, 20.6, 180], [26.6, 16.5, 270], [12.4, 16.5, 90], [21.0, 12.4, 0]]:
		torch(t[0], t[1], t[2], 1.75, 8.5, 2.3)
	k.light(18.4, 1.6, 15.6, "#ffb468", 9.5, 2.6)


func _entry() -> void:   # the steps down from the castle, its doors shut behind the angels
	for x in [-3.6, 3.6]:
		k.b("hell_brazier", x, 25.2, 0, {"loose": true})
		k.take(x, 25.2, 1.3, 1.3)
		k.light(x, 2.0, 25.0, TORCH, 8.0, 2.4)
	k.starts(Vector2(0, 24.3), Vector2(0, -18.2))
	P("dungeon/barrel_small", -4.8, 16.4)
	P("med_handcart", -4.6, 23.6, 90)
	for t: Array in [[-5.6, 22.5, 90], [5.6, 22.5, 270], [-3.2, 15.4, 0], [3.2, 15.4, 0], [-9.0, 18.4, 0], [9.0, 20.6, 180]]:
		torch(t[0], t[1], t[2], 1.75, 7.0, 1.8)
	k.m("dungeon/banner_patternB_red", 0, 26.55, 180, {"loose": true, "y": 0.55})
	P("dungeon/box_small", -8.0, 19.85, 0)


func _store() -> void:
	D("crates_stacked", -22.3, 22.0, 0)
	D("box_stacked", -21.6, 14.4, 90)
	D("shelves", -18.0, 17.4, 0)
	D("shelves", -18.0, 17.9, 180)
	D("barrel_small_stack", -14.2, 22.6, 0)
	P("dungeon/box_large", -20.2, 22.0)
	P("crate", -22.4, 19.0)
	P("crate", -20.9, 18.3)
	P("dungeon/barrel_large", -13.9, 13.9)
	P("med_sack", -15.6, 17.5)
	P("hay", -17.4, 22.2)
	P("med_rope", -22.3, 16.9)
	P("restaurant/crate_potatoes", -19.2, 20.3)
	for t: Array in [[-18.0, 12.4, 0], [-23.6, 16.6, 90], [-16.4, 23.6, 180], [-12.4, 22.5, 270]]:
		torch(t[0], t[1], t[2], 1.75, 8.0, 2.1)
	k.light(-18.0, 1.6, 19.8, "#ffb468", 9.5, 2.6)
	k.light(-18.0, 1.6, 15.2, "#ffb468", 9.0, 2.2)


func _shrine() -> void:   # an altar to the horned one: iron, embers, cold window
	k.m("furniture/rug_rectangle_A", -18.6, 7.5, 0, {"loose": true, "color": "#4a1016", "size": [2.0, 1, 0.8]})
	k.b("wayside_shrine", -22.6, 7.5, 90, {"loose": true, "look": 2})
	k.take(-22.6, 7.5, 1.6, 1.6)
	for z in [5.0, 10.0]:
		k.b("hell_brazier", -22.4, z, 90, {"loose": true})
		k.take(-22.4, z, 1.2, 1.2)
		k.light(-22.2, 2.0, z, "#ff6a30", 7.0, 2.0)
	for z in [5.7, 9.3]:
		P("halloween/bench", -18.1, z, 90)
		P("bench", -14.4, z, 90)
	P("halloween/skull_candle", -20.9, 5.2)
	P("med_candles", -20.8, 9.9)
	P("bookshelf_low_hell", -14.0, 10.9, 180)
	P("med_lectern", -20.6, 7.5, 270)
	for t: Array in [[-14.0, 3.4, 0], [-12.4, 7.5, 270]]:
		torch(t[0], t[1], t[2], 1.75, 7.0, 1.8)
	k.pieces.append({"type": "block", "pos": [-24.13, 1.6, 7.5], "size": [0.05, 2.4, 2.4], "color": "#5a1420"})
	for z in [4.5, 10.5]:
		k.b("uc_niche", -23.6, z, 90, {"loose": true, "y": 1.35, "look": 0 if z < 6 else 1})

	k.light(-23.2, 2.4, 7.5, "#ff3a30", 5.0, 1.5)


func _kitchen() -> void:
	k.m("medieval/resource_lumber", -25.2, -8.9, 90, {"loose": true, "size": [0.6, 0.8, 0.8]})
	k.take(-25.2, -8.9, 1.8, 2.6)
	D("barrel_large", -13.7, -8.0)
	D("barrel_small_stack", -14.0, 1.8, 180)
	D("table_medium_decorated_A", -16.6, -4.6, 0)
	k.b("uc_hearth", -26.0, -4.5, 90, {"loose": true})
	k.take(-26.0, -4.5, 3.0, 1.4, 90, "the hearth")
	k.light(-24.7, 1.3, -4.5, "#ff8c3d", 11.0, 2.4)
	D("table_long_decorated_C", -20.6, -6.4, 0)
	D("table_long", -20.6, -2.2, 0)
	D("table_medium", -13.9, -1.9, 0)
	P("med_cauldron", -24.6, -2.6)
	P("restaurant/pot_large", -24.7, -6.8)
	P("restaurant/food_ingredient_ham", -20.6, -2.9, 40, 0.77)
	P("bread_basket", -20.6, -1.4, 90, 0.77)
	P("dungeon/plate_stack", -13.9, -1.9, -1, 0.77)
	P("dungeon/shelves", -16.0, -11.0, 0)
	P("dungeon/shelves", -25.0, -11.0, 0)
	P("restaurant/crate_carrots", -14.0, -10.4, 0)
	P("restaurant/crate_cheese", -23.0, 1.4, 180)
	P("restaurant/crate_onions", -25.4, 1.4, 180)
	P("med_churn", -18.2, 1.8)
	P("med_sack", -16.6, 1.9)
	P("dungeon/barrel_small", -22.9, -10.7, 0)
	P("med_apples", -17.2, -7.9)
	for z in [-7.6, -1.0]:
		k.b("hook_rail", -26.62, z, 90, {"loose": true, "y": 1.9, "size": [1.6, 1.6, 1.6]})
	for t: Array in [[-17.8, 2.6, 180], [-12.4, -4.5, 270], [-21.0, -11.6, 0], [-14.8, -11.6, 0]]:
		torch(t[0], t[1], t[2], 1.75, 8.5, 2.1)
	k.light(-18.5, 1.6, -4.5, "#ffb468", 10.0, 2.8)
