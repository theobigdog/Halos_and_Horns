# Lost & Found: heaven's lost-property warehouse at noon, all indoors, 56 x 48 m. Writes the map file; "-- --ship" writes
# maps/lost_and_found.json, "--rough" leaves the clutter out.
#   godot --headless --path . -s res://tools/new_maps/lost_and_found.gd [-- --ship]
# North is -z. In the middle, right under the round skylight, Mount Sock: climb it (three ridges, and the scarf from the south), go through it (a
# tunnel west to east for both teams, a burrow for demons). Round it the sections, named after sayings: Lost at Sea north-west with the
# shrine, Lost Way north, the sorting room north-east (the demons' start) with its roof a deck, Lost Youth west and Lost Battles east with three racks each,
# Lost Sleep, the claims desk (the angels' start) and Lost Appetite along the south wall.
# Up, 4 m: a gallery along the west and north walls, the sorting room's roof, and from its corner a road of open umbrellas over the
# mountain's top to the racks of Lost Youth.
# Hatches with brass and STAFF, and the two where the baggage loop runs through the wall: both teams. Dark steel vents, the space under every
# rack, the burrow and the gap in the counter: demons only.
# Claim tags hang on shelves and never on a thing: a tag would tell the real one from a disguise.
# lost_and_found_cut is the same map without the barn's roof, for a look from above. Every place and number is a first guess. Not used by the game.
extends SceneTree

const F := 0.02                  # top of the floor
const UP := 4.0                  # the gallery's floor, over it
const DECK := 3.7                # ...and its underside
const LEVEL := [0.87, 2.4, 4.0]  # a rack's shelves
const YOUTH := [-3.2, 1.8, 6.8]  # its racks' z (they run along x)
const FIGHT := [14.6, 19.6, 24.6]   # the racks of Lost Battles: x (they run along z)
const WARM := "#ffd59a"
const SEA := 4                   # signs
const LAMPS := [[16.5, -20.2], [22.5, -20.2], [17.5, -12.6], [24.6, -12.6], [-25.76, -16.5], [-25.76, -5.5], [-14.5, -21.76], [-3.5, -21.76]]   # the posts with a lamp on them
const BELT := 1                  # the baggage loop's link

var k: RefCounted
var missing := {}                # props that are not made yet: id -> how often they were asked for
var gaps := []                   # openings: [along x?, the line, its middle on it, how wide the piece is, "opening" / "hatch" / "vent" / "beltgate"]
var Barn: GDScript = load("res://scripts/lost_barn.gd")
var Racks: GDScript = load("res://scripts/lost_racks.gd")


func _initialize() -> void:
	k = load("res://tools/new_maps/kit.gd").new("Lost & Found", 28.6, 11, {"time": "day", "weather": "clear", "backdrop": "none", "mood": "lost_noon",
			"ceiling": 16, "ground_color": "#6f685c", "wall_color": "#8a7a62"})
	k.floors = func(_x: float, _z: float) -> float: return F
	_plan()
	_shell()
	_up()
	_mountain()
	_belt()
	_racks()
	_claims()
	_signs()
	_big_things()
	_lamps()
	if not "--rough" in OS.get_cmdline_user_args():
		_clutter()
	k.shrine(-19.0, -15.0, 0.03)
	k.finished = true
	k.save("lost_and_found")
	if not "--ship" in OS.get_cmdline_user_args():
		_cut()
	load("res://scripts/bg_tasks.gd").finish_all()
	quit()


func _cut() -> void:
	k.pieces = k.pieces.duplicate(true)
	for p: Dictionary in k.pieces:
		if p.get("kind", "") == "lf_barn":
			p["look"] = 1
	k.said = []
	k.save("lost_and_found_cut")


# --- small helpers

# The k-kit's b() that may stand against other things.
func B(kind: String, x: float, z: float, yaw := 0.0, more := {}) -> void:
	more["loose"] = true
	k.b(kind, x, z, yaw, more)


func S(id: String, x: float, z: float, yaw := 0.0, y := 0.0, more := {}) -> void:
	k.prop(id, x, z, fposmod(yaw + float(FRONT.get(id, 0.0)), 360.0), y, more)


func _gap(along_x: bool, line: float, mid: float, clear: float, what := "opening") -> void:
	gaps.append([along_x, line, mid, {"opening": clear + 1.2, "hatch": 2.4, "vent": 1.5, "beltgate": 6.0}[what], what])
	if what != "beltgate":
		var deep := 3.0 if what == "opening" else 2.2
		k.take(mid if along_x else line, line if along_x else mid, clear + 0.3 if along_x else deep, deep if along_x else clear + 0.3, 0.0, "a doorway" if what == "opening" else "a " + what)


# A partition from a to b along its line, h high, its openings cut.
func _wall(along_x: bool, line: float, a: float, b: float, h := 4.0) -> void:
	var q := gaps.filter(func(g: Array) -> bool: return g[0] == along_x and absf(float(g[1]) - line) < 0.01 and float(g[2]) > a and float(g[2]) < b)
	q.sort_custom(func(l: Array, r: Array) -> bool: return l[2] < r[2])
	var at := a
	for g: Array in q:
		var g0: float = float(g[2]) - float(g[3]) * 0.5
		if g0 < at - 0.01 or g0 + float(g[3]) > b + 0.01:
			k.said.append("an opening at %.1f on line %.1f does not fit between %.1f and %.1f" % [g[2], line, at, b])
		if g0 - at > 0.05:
			_piece("lf_wall", along_x, line, (at + g0) * 0.5, g0 - at, h)
		_piece("lf_" + str(g[4]), along_x, line, g[2], g[3], h)
		at = g0 + float(g[3])
	if b - at > 0.05:
		_piece("lf_wall", along_x, line, (at + b) * 0.5, b - at, h)


func _piece(kind: String, along_x: bool, line: float, mid: float, long: float, h: float) -> void:
	var unit: float = {"lf_vent": 1.5, "lf_beltgate": 6.0}.get(kind, 3.0)
	B(kind, mid if along_x else line, line if along_x else mid, 0.0 if along_x else 90.0, {"size": [snappedf(long / unit, 0.0001), snappedf(h / 4.0, 0.0001), 1.0]})
	if kind == "lf_wall":
		k.take(mid if along_x else line, line if along_x else mid, long if along_x else 0.34, 0.34 if along_x else long, 0.0, "a wall")


func _deck(x0: float, z0: float, x1: float, z1: float) -> void:
	if x1 - x0 > 24.0:   # (a map keeps a scale of 10 at most: longer than 30 m comes back shorter)
		_deck(x0, z0, (x0 + x1) * 0.5, z1)
		_deck((x0 + x1) * 0.5, z0, x1, z1)
		return
	if z1 - z0 > 24.0:
		_deck(x0, z0, x1, (z0 + z1) * 0.5)
		_deck(x0, (z0 + z1) * 0.5, x1, z1)
		return
	B("lf_deck", (x0 + x1) * 0.5, (z0 + z1) * 0.5, 0, {"y": DECK, "size": [snappedf((x1 - x0) / 3.0, 0.0001), 1.0, snappedf((z1 - z0) / 3.0, 0.0001)]})


# A railing on the gallery from a to b.
func _rail(along_x: bool, line: float, a: float, b: float, up := 0.0) -> void:
	B("lf_rail", (a + b) * 0.5 if along_x else line, line if along_x else (a + b) * 0.5, 0.0 if along_x else 90.0, {"y": UP + up, "size": [snappedf((b - a) / 3.0, 0.0001), 1.0, 1.0]})


# --- the shell

func _plan() -> void:
	_gap(false, 11.0, -21.0, 1.8)                # sorting room to Lost Way
	_gap(false, 11.0, -16.0, 0.0, "beltgate")
	_gap(false, 11.0, -8.0, 0.55, "vent")
	_gap(true, -6.0, 19.6, 2.4)                  # ...and to Lost Battles
	_gap(true, 12.0, -25.0, 1.1, "hatch")        # Lost Youth to Lost Sleep
	_gap(true, 12.0, -17.6, 2.4)
	_gap(true, 12.0, 12.6, 0.55, "vent")         # Lost Battles to Lost Appetite
	_gap(true, 12.0, 17.5, 2.4)
	_gap(true, 12.0, 25.0, 1.1, "hatch")
	_gap(false, -10.0, 14.4, 0.55, "vent")       # Lost Sleep to the claims desk
	_gap(false, -10.0, 19.6, 2.4)
	_gap(false, 10.0, 19.6, 2.4)                 # ...and that to Lost Appetite
	k.take(4.2, -20.85, 8.6, 1.6, 0.0, "the stair in Lost Way")
	k.take(-26.8, 8.2, 1.6, 7.0, 0.0, "the west stair")
	k.take(14.8, -16.0, 18.8, 4.8, 0.0, "the baggage loop")


func _shell() -> void:
	B("lf_barn", 0, 0, 0, {"y": -F})
	_wall(false, 11.0, -24.0, -6.0, DECK)
	_wall(true, -6.0, 11.08, 28.0, DECK)
	_wall(true, 12.0, -28.0, -10.0)
	_wall(true, 12.0, 10.0, 28.0)
	_wall(false, -10.0, 12.08, 24.0)
	_wall(false, 10.0, 12.08, 24.0)
	B("lf_doors", 0, 23.88, 180)
	k.take(0, 23.6, 5.0, 0.8, 0.0, "the great doors")
	for x: float in Barn.POSTS:
		for z: float in [-12.0, 12.0]:
			k.take(x, z, 0.6, 0.6, 0.0, "a post")


func _up() -> void:
	_deck(-28.0, -24.0, -25.6, 4.8)              # the gallery, west and north
	_deck(-25.6, -24.0, 11.0, -21.6)
	_deck(0.9, -21.6, 2.4, -20.1)                # (where the stair in Lost Way arrives)
	_deck(11.0, -24.0, 28.0, -6.0)               # the sorting room's roof
	B("lf_stair", -26.8, 7.5, 0)
	B("lf_stair", 5.1, -20.85, 90)
	_rail(false, -25.67, -21.6, 4.8)
	_rail(true, -21.67, -25.6, 0.9)
	_rail(true, -21.67, 2.4, 11.0)
	_rail(true, -20.17, 0.9, 2.4, 0.004)         # (it lies over the next one's end: not in one plane with it)
	_rail(false, 0.97, -21.6, -20.1)
	_rail(false, 11.07, -21.6, -7.6)             # (open at the corner: the umbrella road)
	_rail(true, -6.07, 12.6, 18.8)               # (and over the middle rack of Lost Battles, a jump away)
	_rail(true, -6.07, 20.4, 28.0)
	for p: Array in [[-25.76, -21.76, 0], [-25.76, -16.5, 90], [-25.76, -11.0, 90], [-25.76, -5.5, 90], [-25.76, 0.0, 90], [-25.76, 4.64, 90], [-20.0, -21.76, 0], [-14.5, -21.76, 0], [-9.0, -21.76, 0],
			[-3.5, -21.76, 0], [1.06, -20.26, 0], [16.5, -20.2, 0], [22.5, -20.2, 0], [17.5, -12.6, 0], [24.6, -12.6, 0]]:
		B("lf_post", p[0], p[1], p[2], {"look": 1} if [p[0], p[1]] in LAMPS else {})
		k.take(p[0], p[1], 0.36, 0.36, 0.0, "a gallery post")


func _mountain() -> void:
	B("lf_mount", 0, -1.0)
	k.take(0, -1.0, 17.0, 16.0, 45.0, "Mount Sock")
	k.take(0, 5.8, 3.2, 7.4, 0.0, "the scarf's end")
	# the umbrella road: from the deck's corner to the top, and down to the middle rack of Lost Youth
	var at := [[9.35, -5.35, 4.85, 0], [7.1, -4.0, 5.7, 1], [4.95, -3.1, 6.55, 2], [2.75, -1.75, 7.35, 4], [-2.85, -0.9, 7.25, 3], [-5.4, -0.25, 6.45, 0], [-7.95, 0.5, 5.65, 1], [-10.45, 1.25, 4.85, 2]]
	for i in at.size():
		var a: Array = at[i]
		B("lf_umbrella", a[0], a[1], fposmod(i * 47.0, 360.0), {"look": a[3], "y": snappedf(float(a[2]) - 2.05, 0.01)})


func _belt() -> void:
	B("conveyor_belt", 14.8, -16.0, 0, {"size": [1.6034, 1.0, 1.0], "power": BELT})
	B("power_lever_wall_modern", 11.12, -11.6, 90, {"y": 1.1, "power": BELT})


func _racks() -> void:
	for i in 3:
		k.b("lf_rack", -18.5, YOUTH[i], 0, {"look": [0, 2, 1][i], "pad": 0.1})
		k.b("lf_rack", FIGHT[i], 3.0, 90, {"look": [1, 0, 2][i], "pad": 0.1})
	m_ladder(-11.62, 6.8, 270)
	m_ladder(19.6, 9.88, 180)


# A ladder leaning against a rack's end, its foot away from it: `yaw` is where one looks who climbs it... turned round.
func m_ladder(x: float, z: float, yaw: float) -> void:
	k.m("medieval/ladder_lean", x, z, yaw, {"loose": true})


func _claims() -> void:
	B("lf_counter", 0, 15.7, 180)
	k.take(0, 15.7, 7.4, 1.4, 0.0, "the counter")
	B("power_button_bell", -1.55, 15.6, 180, {"y": 1.1})        # "Ring for service." It rings. Nobody comes.
	k.b("lf_rack", -6.6, 23.0, 0, {"look": 3, "size": [snappedf(4.32 / 13.0, 0.0001), 1.0, 1.0], "pad": 0.05})
	k.b("lf_rack", 6.6, 23.0, 0, {"look": 0, "size": [snappedf(4.32 / 13.0, 0.0001), 1.0, 1.0], "pad": 0.05})
	k.starts(Vector2(2.0, 20.0), Vector2(21.0, -10.6))


# A section's name on chains: board's foot at y, hung from what is over it.
func _sign(look: int, x: float, z: float, yaw: float, y: float, to: float) -> void:
	B("lf_sign", x, z, yaw, {"look": look, "y": y - F, "size": [1.0, snappedf((to - y) / 2.0, 0.0001), 1.0]})


func _signs() -> void:
	var r := func(z: float) -> float: return Barn.roof_y(z) - 0.02
	_sign(0, -17.6, 13.4, 0, 4.7, r.call(13.4))
	_sign(1, 17.5, 13.4, 0, 4.7, r.call(13.4))
	_sign(6, 0.0, 14.2, 0, 4.3, r.call(14.2))
	_sign(2, -14.0, -0.7, 90, 5.0, 9.03)
	_sign(3, 14.0, 3.0, 90, 5.0, 9.03)
	_sign(4, -18.0, -12.9, 0, 4.6, r.call(12.9))
	_sign(5, 0.0, -12.9, 0, 4.6, r.call(12.9))
	_sign(8, 14.0, -9.6, 90, 6.6, 9.03)
	_sign(7, 16.4, -5.4, 0, 4.9 - 0.75, 5.35)


func _big_things() -> void:
	k.prop("rowboat_red", -22.6, -9.6, 78)
	k.b("lifeguard_tower", -13.6, -8.6, 205)
	k.b("surf_rack", -12.5, -19.6, 90)
	B("lf_deck", -18.2, -7.55, 0, {"size": [1.5, 1.0, 0.45]})                    # a pier, out into the painted sea
	k.b("beach_parasol", -14.7, -14.6, 0, {"look": 1, "loose": true})
	k.b("sand_pile", -14.0, -17.9, 30, {"size": [0.46, 0.5, 0.46], "loose": true})
	# the queue at the claims desk
	k.b("queue_rope", -6.7, 12.75, 0, {"loose": true})
	k.b("queue_rope", -4.6, 12.75, 0, {"loose": true})
	# two sorting tables
	k.b("folding_table", 18.9, -19.6, 0, {"loose": true})
	k.b("folding_table", 26.9, -16.5, 90, {"look": 7, "loose": true})
	# rugs: whatever was lost with a floor under it. Fixed, much larger than the ones one can be
	rug("rug_oval_A", 0.0, 17.45, 0, 8, 2.7, 1.05)                    # the clerk's runner
	rug("rug_oval_A", 7.5, 17.0, 0, 9, 1.35, 1.5)                                  # ...and the corner to wait in
	rug("rug_oval_B", -21.7, 17.9, 0, 7, 1.6, 1.75)                                # Lost Sleep: ghost stories round a lantern
	rug("rug_oval_A", -13.9, 17.9, 0, 2, 1.9, 1.95)                          # the pillow fight
	rug("rug_oval_A", -26.4, 17.4, 90, 4, 1.1, 1.2)                                # the reading corner
	rug("rug_oval_B", -23.3, -19.6, 12, 1, 1.75, 1.95)                         # Lost at Sea: a living room adrift
	rug("rug_oval_B", 7.6, -21.9, 0, 4, 1.1, 0.9)                                  # Lost Way: somebody settled down here
	rug("rug_oval_B", 22.1, 3.0, 90, 3, 3.0, 1.3)                            # Lost Battles: the battlefield
	rug("rug_oval_B", 11.6, 17.3, 90, 9, 1.35, 1.15)                            # Lost Appetite: the corner for afterwards
	# a wood of road signs
	var kinds := ["sign_stop", "sign_yield", "sign_noentry", "sign_oneway", "sign_deadend", "sign_crossing", "sign_railroad", "sign_noparking", "sign_demons", "sign_speed"]
	var spots := [[-9.6, -19.3], [-7.4, -17.8], [-10.0, -16.4], [-4.9, -19.6], [-6.7, -14.9], [-3.2, -16.6], [-1.5, -19.6], [-3.6, -14.0], [-1.1, -15.4], [1.3, -17.7], [2.2, -14.6], [4.0, -18.4], [-9.4, -13.2], [4.6, -15.6], [-1.9, -12.9], [-2.2, -21.6], [-7.6, -21.0]]
	for i in spots.size():
		k.b(kinds[i % 10], spots[i][0], spots[i][1], fposmod(i * 137.5, 360.0), {"look": i % 4 if kinds[i % 10] != "sign_speed" else i % 3, "pad": 0.2})


func rug(id: String, x: float, z: float, yaw: float, style: int, wide: float, deep: float) -> void:
	k.m("furniture/" + id, x, z, yaw, {"size": [wide, 0.7, deep], "style": style, "loose": true})


func _lamps() -> void:
	k.light(0.0, 1.9, -1.0, "#ffb765", 6.5, 1.3)             # the heart of the mountain
	for i in LAMPS.size():   # the lamps on the posts: four in the sorting room, under its deck, and four along the gallery
		var west: bool = LAMPS[i][0] < -25.0
		k.light(LAMPS[i][0] + (0.45 if west else 0.0), 2.5, LAMPS[i][1] + (0.0 if west else 0.45), WARM, 8.5 if i < 4 else 6.5, 1.4 if i < 4 else 0.9)


# --- loose things. Two thirds of a section belong there, one third has strayed, so that nothing is ever suspicious for being in the wrong place.
# Under 70 kinds in all, and the light models for the many: every kind is another model in memory.

# Which way a model looks when it is not turned, where that is not south (+z): so in every list here 0 is a thing that looks south, 90 east,
# 180 north, 270 west (a bed looks toward its foot).
const FRONT := {"sport_tricycle": 270.0}
const TOP := 0.76                # on a table or a bedside cabinet
const SORT := 0.8                # on a folding table

# What lies on a rack. A rack is [x, z, yaw, look, width]; its bays count along its own x; `side` 1 is its front half, -1 its back half, 0 the middle.
# An id may carry "*1.2" (a scale) and "@90" (turned).
const YOUTH_RACKS := [[-18.5, -3.2, 0, 0, 13.0], [-18.5, 1.8, 0, 2, 13.0], [-18.5, 6.8, 0, 1, 13.0]]
const FIGHT_RACKS := [[14.6, 3.0, 90, 1, 13.0], [19.6, 3.0, 90, 0, 13.0], [24.6, 3.0, 90, 2, 13.0]]
const CLAIM_RACKS := [[-6.6, 23.0, 0, 3, 4.32], [6.6, 23.0, 0, 0, 4.32]]

func shelf(rack: Array, level: int, bay: int, side: int, ids: Array) -> void:
	var w: float = rack[4]
	var n: int = Racks.bays(w)
	var bw := (w - 0.12) / n
	if level < 2 and Racks.filled(rack[3], level, bay) != ".":
		k.said.append("bay %d, shelf %d of the rack at %.1f, %.1f is not an open one" % [bay, level, rack[0], rack[1]])
	var each := (bw - 0.16) / ids.size()
	for j in ids.size():
		var id: String = str(ids[j]).get_slice("@", 0).get_slice("*", 0)
		if not k.PropLib.TYPES.has(id):
			missing[id] = int(missing.get(id, 0)) + 1
			continue
		var size := float(str(ids[j]).get_slice("@", 0).get_slice("*", 1)) if "*" in ids[j] else 1.0
		var s: Vector3 = k.size_of(id) * size
		var turn := float(str(ids[j]).get_slice("@", 1)) if "@" in ids[j] else 0.0
		var deep := 1.5 if side == 0 else 0.76
		if turn == 0.0 and s.z > deep and s.x <= deep:
			turn = 90.0
		var c := Vector2(s.x, s.z) if fmod(absf(turn), 180.0) < 45.0 or fmod(absf(turn), 180.0) > 135.0 else Vector2(s.z, s.x)
		if c.x > each + 0.09 or c.y > deep + 0.08 or (level < 2 and s.y > LEVEL[level + 1] - LEVEL[level] - 0.12):
			k.said.append("%s does not fit on shelf %d, bay %d of the rack at %.1f, %.1f" % [id, level, bay, rack[0], rack[1]])
		var at := Vector2(-w * 0.5 + 0.06 + bw * bay + 0.08 + each * (j + 0.5), side * 0.41 + 0.02 * ((j * 2 + bay + level) % 3 - 1)).rotated(-deg_to_rad(rack[2]))
		var yaw: float = rack[2] + (180.0 if side < 0 else 0.0) + turn + [0.0, 6.0, -8.0, 3.0, -4.0][(j * 2 + bay + level * 3) % 5]
		S(id, rack[0] + at.x, rack[1] + at.y, yaw, LEVEL[level], {"scale": size} if size != 1.0 else {})


# A group: each [what, x, z, yaw] or [what, x, z, yaw, y] or [what, x, z, yaw, y, how large], y over `base`.
func group(them: Array, base := 0.0) -> void:
	var up := func(e: Array) -> bool: return e.size() > 4 and float(e[4]) > 0.3
	# (What stands on a table comes before the table: whoever takes them over one by one has the box before the table goes from under it.)
	for e: Array in them.filter(up) + them.filter(func(e: Array) -> bool: return not up.call(e)):
		if not k.PropLib.TYPES.has(e[0]):
			missing[e[0]] = int(missing.get(e[0], 0)) + 1
			continue
		var askew: bool = e.size() > 5 and e[5] is Array   # (its whole turn, not only the way it looks)
		S(e[0], e[1], e[2], e[3], base + (float(e[4]) if e.size() > 4 else 0.0), {"scale": e[5]} if e.size() > 5 and not askew else {})
		if askew:
			k.pieces[-1]["rot"] = e[5]


# A row: these things from one spot to another, all looking the same way but for a few degrees, as somebody sets things down who means to come back.
func row(ids: Array, x0: float, z0: float, x1: float, z1: float, yaw: float, y := 0.0) -> void:
	for i in ids.size():
		if ids[i] == "":
			continue
		var t := float(i) / maxi(ids.size() - 1, 1)
		group([[ids[i], snappedf(lerpf(x0, x1, t), 0.01), snappedf(lerpf(z0, z1, t), 0.01), yaw + [0.0, 7.0, -5.0, 3.0, -9.0, 4.0][(i * 5 + absi(roundi(x0 * 3.0))) % 6], y]])


func _clutter() -> void:
	_c_sleep()
	_c_appetite()
	_c_youth()
	_c_battles()
	_c_sea()
	_c_way()
	_c_sorting()
	_c_claims()
	_c_chord()
	_c_gallery()
	var kinds := {}
	var n := 0
	for p: Dictionary in k.pieces:
		if p["type"] == "prop":
			n += 1
			kinds[p["prop"]] = int(kinds.get(p["prop"], 0)) + 1
	print("%d loose things of %d kinds; not made yet: %s" % [n, kinds.size(), missing])


# Lost Sleep: a ward of beds nobody sleeps in, numbered, heads to the walls. In the middle nobody sleeps either.
func _c_sleep() -> void:
	for x: float in [-26.8, -24.0, -21.2, -18.4, -11.9]:
		group([["furniture/bed_single_B", x, 22.6, 180]])
	group([["furniture/bed_double_A", -15.0, 22.6, 180]])
	for x: float in [-22.9, -20.5, -14.9, -12.4]:
		group([["furniture/bed_single_B", x, 13.45, 0]])
	for x: float in [-25.4, -19.8, -13.2]:
		group([["furniture/cabinet_small", x, 23.4, 180], ["furniture/lamp_table", x, 23.4, 180, TOP]])
	for x: float in [-21.7, -13.65]:
		group([["furniture/cabinet_small", x, 12.6, 0], ["furniture/lamp_table", x, 12.6, 0, TOP]])
	group([
		# tucked in: a surfboard's worth of ducks, somebody's accordion, a knight's shield
		["plush_raccoon", -26.8, 21.1, 190], ["pool_ducky_yellow", -15.45, 21.1, 175], ["pool_ducky_yellow", -14.7, 21.05, 185], ["band_accordion", -20.5, 15.1, 20],
		# socks beside the beds, where they were taken off
		["lost_socks_stripes", -25.6, 21.4, 40], ["lost_socks_argyle", -17.2, 21.6, 120], ["lost_socks_argyle", -21.7, 14.4, 10], ["lost_socks_stripes", -13.7, 14.5, 80],
		# ghost stories: a lantern on the rug, everybody round it, a pillow each
		["halloween/lantern_standing", -21.7, 17.9, 0], ["plush_raccoon", -22.9, 17.2, 60], ["sarge_penguin", -21.7, 16.8, 0], ["pool_ducky_yellow", -20.5, 17.2, 300], ["plush_raccoon", -20.3, 18.4, 245], ["lost_backpack_purple", -22.9, 18.8, 120],
		["furniture/pillow_A", -21.0, 19.2, 200], ["furniture/pillow_A", -22.2, 19.2, 160], ["lost_socks_stripes", -21.2, 18.7, 20],
		# the pillow fight: one bed on the rug, pillows everywhere but on it
		["furniture/bed_single_B", -13.9, 17.8, 90], ["furniture/pillow_A", -15.6, 17.0, 20], ["furniture/pillow_A", -15.3, 18.9, 75], ["furniture/pillow_A", -12.6, 16.9, 310], ["furniture/pillow_A", -13.3, 18.9, 200], ["furniture/pillow_A", -16.6, 18.1, 140],
		# somebody waits up in the corner
		["rocking_chair", -26.5, 17.5, 70], ["furniture/lamp_standing", -27.3, 16.1, 90], ["furniture/cabinet_small", -27.4, 18.9, 90], ["restaurant/plate_dirty", -27.4, 18.9, 0, TOP],
		# strayed: luggage at the foot of a bed, a board that needed a rest, a tricycle that was here first
		["dungeon/trunk_medium_A", -24.0, 20.6, 182], ["lost_suitcase_teal", -22.6, 21.9, 175], ["lost_umbrella_yellow", -27.0, 20.3, 60], ["sport_tricycle", -19.3, 15.7, 35], ["beach_surfboard", -10.6, 17.35, 270], ["weapon_shield_heater", -11.9, 21.1, 0],
		["furniture/armchair", -11.2, 16.0, 250],
	])


# Lost Appetite: a canteen where everybody got up and left. A birthday nobody came to, a queue of plates, the kitchen along the wall.
func _c_appetite() -> void:
	# (dinner for eight, two of them never sat down)
	for t: Array in [[15.4, 15.6], [15.5, 19.3]]:
		group([["restaurant/kitchentable_A_large", t[0], t[1], 0], ["restaurant/chair_B", t[0] - 0.6, t[1] - 1.1, 4], ["restaurant/chair_B", t[0] - 0.7, t[1] + 1.15, 172], ["restaurant/chair_B", t[0] + 0.8, t[1] + 1.35, 205],
				["restaurant/food_burger", t[0] - 0.62, t[1] - 0.34, 0, TOP], ["restaurant/plate_dirty", t[0] + 0.6, t[1] - 0.34, 0, TOP], ["restaurant/plate_dirty", t[0] - 0.6, t[1] + 0.36, 0, TOP]])
	group([
		["restaurant/chair_B", 16.1, 14.4, 350], ["restaurant/food_burger", 16.0, 15.95, 180, TOP],
		# the birthday: a cake, the presents, and the guests that did come
		["restaurant/kitchentable_A_large", 22.0, 15.6, 0], ["cake_layer", 22.0, 15.6, 0, TOP], ["restaurant/plate_dirty", 21.2, 15.9, 0, TOP], ["restaurant/plate_dirty", 22.8, 15.3, 0, TOP],
		["restaurant/chair_B", 21.4, 14.5, 0], ["sarge_penguin", 22.7, 14.4, 350], ["restaurant/chair_B", 21.4, 16.75, 180], ["plush_raccoon", 22.7, 16.7, 190], ["restaurant/chair_B", 23.6, 15.6, 270],
		["winter_present_box", 19.9, 14.9, 20], ["winter_present_box", 19.7, 15.7, 80], ["winter_present_box", 19.725, 15.263, 0, 0.656, [18.7, 52.6, -16.3]],   # (askew on the others' bows, as it comes to rest: put there upright it tipped over as the hunt began)
		# seconds: everything that had wheels or a handle got in line for the oven
		["restaurant/kitchentable_A_large", 22.0, 19.6, 0], ["restaurant/plate_dirty", 21.25, 19.2, 0, TOP], ["restaurant/plate_dirty", 21.75, 19.3, 30, TOP], ["restaurant/plate_dirty", 21.35, 19.75, 60, TOP], ["restaurant/food_burger", 22.6, 19.8, 20, TOP], ["restaurant/chair_B", 21.5, 20.8, 176],
		["restaurant/fridge_B", 26.2, 23.3, 180], ["restaurant/fridge_B", 25.1, 23.3, 180], ["restaurant/kitchentable_sink", 23.5, 23.0, 180], ["restaurant/oven", 21.8, 22.9, 180], ["restaurant/oven", 20.1, 22.9, 180], ["restaurant/fridge_B", 11.2, 23.3, 180],
		["furniture/cabinet_small", 18.6, 23.4, 180], ["cake_layer", 18.6, 23.4, 180, TOP], ["wheelie_bin", 16.2, 23.4, 180], ["wheelie_bin", 15.4, 23.4, 176],
		# picnic things that never got to the picnic
		["beach_cooler", 13.8, 23.3, 180], ["lost_umbrella_yellow", 13.4, 21.9, 30],
		# deliveries that came too late
		["crate", 27.2, 13.4, 90], ["crate", 27.2, 14.4, 88], ["crate", 27.2, 13.9, 92, 0.91], ["barrel", 27.2, 15.6, 0], ["barrel", 27.1, 16.65, 40], ["city/box_A", 27.2, 18.0, 90],
		# the corner for afterwards
		["furniture/armchair", 11.3, 16.6, 95], ["furniture/armchair", 11.4, 18.0, 80], ["furniture/lamp_standing", 11.0, 15.4, 90],
		# strayed
		["weapon_shield_round", 13.9, 13.0, 45], ["beach_ring", 24.6, 18.2, 0], ["lost_suitcase_burgundy", 22.9, 12.9, 170], ["dungeon/trunk_medium_A", 11.2, 21.6, 90],
	])


# Lost Youth: three racks of toys, a second-hand shop of every birthday there ever was.
func _c_youth() -> void:
	var a: Array = YOUTH_RACKS[0]
	shelf(a, 0, 1, 1, ["sandbox_excavator", "sandbox_pail"])
	shelf(a, 0, 3, 1, ["plush_raccoon", "sarge_penguin", "plush_raccoon"])
	shelf(a, 0, 3, -1, ["lost_marbles", "sport_basketball"])
	shelf(a, 1, 0, 0, ["sport_tricycle", "sport_beachball"])
	shelf(a, 1, 2, 1, ["band_xylophone", "sport_basketball"])
	shelf(a, 2, 0, 0, ["winter_sled@0", "sport_beachball"])
	shelf(a, 2, 2, 0, ["dungeon/trunk_medium_A", "winter_present_box"])
	shelf(a, 2, 4, 0, ["winter_sled@0", "winter_sled@0"])
	var b: Array = YOUTH_RACKS[1]
	shelf(b, 0, 0, 1, ["sport_basketball", "sport_basketball", "sport_basketball"])
	shelf(b, 0, 1, 1, ["sarge_penguin", "sandbox_pail"])
	shelf(b, 0, 4, 1, ["lost_marbles", "plush_raccoon"])
	shelf(b, 1, 0, 0, ["winter_present_box", "winter_present_box", "winter_present_box"])
	shelf(b, 1, 2, 0, ["weapon_shield_heater@0", "sport_beachball"])
	shelf(b, 1, 4, 0, ["band_bassdrum"])
	shelf(b, 2, 2, 0, ["sport_bicycle"])
	shelf(b, 2, 4, 0, ["lost_umbrella_blue"])
	var c: Array = YOUTH_RACKS[2]
	shelf(c, 0, 0, 1, ["pool_ducky_yellow", "sandbox_excavator"])
	shelf(c, 0, 3, 1, ["sport_basketball", "sarge_penguin"])
	shelf(c, 0, 4, 1, ["cake_layer", "lost_marbles"])
	shelf(c, 1, 1, 0, ["sport_tricycle", "sport_beachball"])
	shelf(c, 1, 3, 0, ["winter_present_box"])
	shelf(c, 2, 1, 0, ["furniture/armchair"])
	shelf(c, 2, 3, 0, ["pool_mattress_blue"])
	shelf(c, 2, 5, 0, ["city/box_B"])
	# parked between the lines along the partition
	group([
		["sport_tricycle", -23.2, 11.4, 180], ["sport_tricycle", -21.7, 11.4, 186], ["pool_ducky_yellow", -20.2, 11.4, 180], ["sport_tricycle", -15.7, 11.4, 174], ["winter_sled", -14.75, 11.2, 180],
		["dungeon/trunk_large_A", -12.3, 11.0, 180], ["pteranodon_father_sky", -26.6, -2.2, 90],
		# the road for small wheels: a digger, a digger, a hold-up
		["sandbox_excavator", -21.6, 0.05, 262], ["sandbox_excavator", -18.4, -0.35, 170], ["sport_tricycle", -20.3, -1.5, 90], ["sarge_penguin", -22.6, -0.7, 0], ["sandbox_pail", -20.7, -0.7, 0], ["sandbox_pail", -20.1, -0.7, 60],
		# hopscotch: somebody is about to jump, the others look on
		["plush_raccoon", -12.9, 4.3, 270], ["sport_basketball", -14.7, 3.1, 0], ["sport_basketball", -16.2, 5.5, 0], ["lost_backpack_purple", -17.6, 3.1, 180], ["lost_marbles", -18.6, 5.5, 20], ["lost_socks_argyle", -15.4, 5.5, 60],
		["city/box_A", -27.3, -5.0, 90], ["city/box_B", -27.3, -4.1, 82], ["sport_beachball", -27.3, 1.8, 0], ["restaurant/chair_B", -27.2, 3.4, 90],
	])


# Lost Battles: arms, flags, and what is left when somebody has lost.
func _c_battles() -> void:
	var a: Array = FIGHT_RACKS[0]
	shelf(a, 0, 0, 1, ["weapon_mace", "weapon_mace"])
	shelf(a, 0, 0, -1, ["weapon_sword"])
	shelf(a, 0, 3, 1, ["weapon_shield_heater@0", "weapon_shield_heater@0"])
	shelf(a, 0, 4, 1, ["weapon_quiver", "weapon_quiver"])
	shelf(a, 1, 2, 1, ["weapon_sword"])
	shelf(a, 1, 2, -1, ["furniture/pillow_A", "furniture/pillow_A"])
	shelf(a, 1, 3, 0, ["dungeon/trunk_large_A"])
	shelf(a, 1, 5, 0, ["lost_suitcase_brown"])
	shelf(a, 2, 0, 0, ["crate", "barrel"])
	shelf(a, 2, 4, 0, ["barrel"])
	var b: Array = FIGHT_RACKS[1]
	shelf(b, 0, 1, 1, ["weapon_shield_heater@0", "weapon_quiver"])
	shelf(b, 0, 3, 1, ["weapon_sword"])
	shelf(b, 0, 5, 1, ["weapon_mace", "weapon_quiver"])
	shelf(b, 0, 5, -1, ["lost_backpack_purple"])
	shelf(b, 1, 0, 0, ["weapon_shield_round", "weapon_shield_round"])
	shelf(b, 1, 2, 1, ["weapon_sword"])
	shelf(b, 1, 3, 0, ["crate", "winter_present_box"])
	shelf(b, 2, 1, 0, ["dungeon/trunk_medium_A", "weapon_shield_round"])
	shelf(b, 2, 3, 0, ["furniture/armchair"])
	shelf(b, 2, 5, 0, ["crate"])
	var c: Array = FIGHT_RACKS[2]
	shelf(c, 0, 0, 1, ["weapon_sword"])
	shelf(c, 0, 1, 1, ["weapon_quiver", "weapon_quiver", "weapon_quiver"])
	shelf(c, 0, 1, -1, ["plush_raccoon"])
	shelf(c, 0, 4, 1, ["weapon_shield_heater@0", "weapon_mace"])
	shelf(c, 1, 0, 0, ["weapon_shield_round"])
	shelf(c, 1, 2, 0, ["dungeon/trunk_large_A"])
	shelf(c, 2, 1, 0, ["barrel", "barrel"])
	shelf(c, 2, 3, 0, ["dungeon/trunk_medium_A"])
	shelf(c, 2, 5, 0, ["winter_sled@90"])
	group([   # the standards along the east wall, the yard to practise in at the south end
		["medieval/flag_red", 27.3, -2.9, 270], ["medieval/flag_blue", 27.3, -0.9, 270], ["medieval/flag_red", 27.3, 1.1, 270], ["medieval/flag_blue", 27.3, 3.1, 270], ["weaponrack_armed", 27.3, 5.0, 270], ["weaponrack_armed", 27.3, 6.6, 270], ["med_dummy", 27.2, 8.6, 262],
		["medieval/target", 21.2, 11.1, 180], ["medieval/target", 22.9, 11.1, 176], ["med_dummy", 14.6, 11.0, 190], ["weapon_quiver", 22.1, 11.2, 180],
		# the great battle on the rug: nine ducks against two penguins and a raccoon. It has been going on for years
		["pool_ducky_yellow", 21.5, 4.6, 180], ["pool_ducky_yellow", 22.1, 4.5, 180], ["pool_ducky_yellow", 22.7, 4.6, 180], ["pool_ducky_yellow", 21.8, 5.3, 176], ["pool_ducky_yellow", 22.4, 5.3, 184], ["pool_ducky_yellow", 22.1, 6.1, 180, 0.0, 1.5],
		["sarge_penguin", 21.6, 0.8, 0], ["sarge_penguin", 22.6, 0.8, 0], ["plush_raccoon", 22.1, 0.2, 0], ["weapon_shield_round", 22.1, 1.5, 0],
		# those who crossed the line, and were asked to wait here
		["city/bench", 23.4, -5.35, 0], ["lost_suitcase_brown", 24.8, -5.4, 8], ["lost_backpack_purple", 22.0, -5.4, 20], ["sport_beachball", 15.9, -4.9, 0], ["barrel", 27.2, -5.0, 200], ["crate", 13.4, -5.2, 6],
	])


# Lost at Sea: a beach, and the sea painted on the floor. A row of ducks sets off, a living room is already far out.
func _c_sea() -> void:
	group([
		["pool_ducky_yellow", -20.6, -11.3, 278, 0.0, 1.5], ["pool_ducky_yellow", -19.6, -11.15, 276], ["pool_ducky_yellow", -18.9, -11.05, 272], ["pool_ducky_yellow", -18.2, -11.05, 268], ["pool_ducky_yellow", -17.4, -11.2, 262], ["pool_ducky_yellow", -16.4, -11.4, 262], ["sarge_penguin", -15.2, -11.7, 262],
		# at the pier: what somebody meant to take along
		["dungeon/trunk_medium_A", -16.8, -7.6, 90, 0.3], ["lost_suitcase_brown", -17.9, -7.35, 0, 0.3], ["halloween/lantern_standing", -20.1, -7.2, 0, 0.3],
		# under the parasol
		["beach_lounger", -14.0, -13.3, 280], ["beach_lounger", -14.0, -15.7, 272], ["beach_cooler", -12.7, -14.5, 270], ["lost_backpack_purple", -12.5, -13.0, 260], ["lost_socks_stripes", -12.7, -15.9, 200],
		# the sand castle's building site
		["sandbox_pail", -15.4, -18.4, 60], ["sandbox_pail", -12.8, -17.6, 0], ["sandbox_excavator", -15.3, -17.4, 100], ["sport_beachball", -12.4, -21.9, 0],
		# adrift: somebody's evening at home
		["furniture/armchair", -23.9, -19.7, 100], ["furniture/lamp_standing", -24.4, -18.6, 0], ["furniture/cabinet_small", -22.6, -20.3, 10], ["restaurant/plate_dirty", -22.6, -20.3, 0, TOP], ["plush_raccoon", -22.4, -18.9, 280],
		["pool_mattress_blue", -25.9, -15.6, 70], ["beach_ring", -20.7, -21.9, 0], ["beach_ring", -26.5, -10.9, 0], ["weapon_shield_round", -26.6, -21.9, 0],
		["barrel", -27.2, -6.9, 0], ["barrel", -26.15, -7.0, 40], ["dungeon/trunk_large_A", -16.0, -23.0, 0], ["beach_cooler", -22.6, -23.1, 10],
	])
	row(["beach_surfboard", "beach_surfboard"], -27.4, -12.6, -27.4, -13.8, 90)


# Lost Way: what people carried when they took the wrong turn, and the one who gave up and moved in.
func _c_way() -> void:
	group([
		# the camp under the gallery, by the stair: a bed, a light, everything one needs
		["furniture/bed_single_B", 6.6, -22.9, 90], ["halloween/lantern_standing", 8.6, -21.9, 0], ["dungeon/trunk_large_A", 9.1, -23.3, 0], ["lost_socks_argyle", 8.0, -22.5, 40], ["lost_backpack_purple", 5.2, -22.2, 160], ["outhouse_prop", 9.9, -19.8, 200],
		# along the dashed path, each a little more lost than the last
		["sport_bicycle", -9.5, -14.7, 20], ["halloween/lantern_standing", -7.9, -16.0, 0], ["lost_suitcase_teal", -4.4, -18.0, 70], ["dungeon/trunk_medium_A", -7.7, -19.3, 20], ["lost_umbrella_red", -5.6, -21.4, 200],
		["halloween/lantern_standing", 0.3, -19.5, 40], ["lost_suitcase_burgundy", 0.8, -16.6, 340], ["lost_suitcase_brown", 4.2, -17.0, 70], ["halloween/lantern_standing", -2.5, -15.0, 80], ["lost_backpack_purple", 1.6, -13.5, 200],
		# those who sat down to wait for somebody who knows the way
		["city/bench", 8.6, -12.8, 180], ["furniture/lamp_standing", 7.2, -12.7, 0], ["sarge_penguin", 9.9, -12.9, 180],
		["sport_tricycle", -10.2, -17.9, 60], ["crate", -10.2, -22.9, 95], ["winter_sled", -4.4, -23.0, 85], ["wheelie_bin", 10.3, -23.3, 180],
	])


# The sorting room: what came in last night, on the loop, on the tables, and in the bays where it belongs, more or less.
func _c_sorting() -> void:
	for e: Array in [["lost_suitcase_brown", 9.0, -14.5, 0], ["dungeon/trunk_medium_A", 12.6, -14.5, 0], ["lost_backpack_purple", 15.2, -14.5, 90], ["city/box_B", 17.6, -14.5, 0], ["lost_suitcase_teal", 20.4, -14.5, 10], ["lost_suitcase_burgundy", 18.2, -17.5, 0],
			["lost_suitcase_teal", 15.6, -17.5, 80], ["city/box_B", 13.2, -17.5, 0], ["lost_suitcase_brown", 7.6, -17.5, 5]]:
		group([[e[0], e[1], e[2], e[3], 0.6]])
	group([
		# NOT MINE
		["city/box_A", 13.0, -7.0, 0], ["city/box_B", 14.1, -6.9, 6], ["crate", 13.0, -8.2, 4], ["dungeon/trunk_medium_A", 14.2, -8.1, 172],
		# MAYBE MINE
		["lost_suitcase_teal", 15.7, -6.75, 0], ["lost_suitcase_burgundy", 16.5, -6.75, 4], ["lost_suitcase_brown", 17.2, -7.2, 80], ["lost_backpack_purple", 15.8, -7.9, 20], ["lost_umbrella_blue", 16.8, -8.1, 200],
		# MISC
		["furniture/armchair", 22.7, -7.0, 180], ["furniture/lamp_standing", 23.9, -6.8, 0], ["sport_beachball", 23.8, -8.2, 0], ["barrel", 22.5, -8.3, 0],
		# OTHER MISC (the same again)
		["furniture/armchair", 25.5, -7.0, 180], ["furniture/lamp_standing", 26.7, -6.8, 0], ["sport_beachball", 26.6, -8.2, 0], ["barrel", 25.3, -8.3, 0],
		# TODAY, TOMORROW, NEVER
		["city/box_B", 13.6, -22.9, 8],
		["crate", 17.6, -23.1, 0], ["crate", 18.5, -23.1, 5], ["barrel", 19.5, -23.1, 0], ["lost_suitcase_teal", 20.4, -22.7, 10],
		["dungeon/trunk_large_A", 22.6, -23.1, 0], ["dungeon/trunk_medium_A", 22.6, -23.1, 3, 0.76], ["dungeon/trunk_large_A", 24.1, -23.1, 4], ["crate", 25.4, -23.1, 0], ["crate", 26.25, -23.2, 6], ["crate", 25.9, -23.1, 3, 0.91], ["city/box_A", 27.3, -23.2, 0], ["city/box_B", 27.0, -22.3, 90], ["lost_suitcase_burgundy", 23.9, -22.3, 175],
		# the tables: one full of odd socks somebody pairs up, one for whatever rattles
		["lost_socks_argyle", 18.2, -19.6, 0, SORT], ["lost_socks_stripes", 18.8, -19.55, 60, SORT], ["lost_socks_argyle", 19.4, -19.65, 130, SORT], ["restaurant/chair_B", 18.9, -18.75, 180],
		["lost_marbles", 26.9, -17.0, 90, SORT], ["lost_marbles", 26.8, -16.52, 100, SORT], ["furniture/lamp_table", 27.0, -15.9, 270, SORT], ["restaurant/chair_B", 25.8, -16.5, 90],
		["wheelie_bin", 27.4, -12.9, 270], ["wheelie_bin", 27.4, -11.9, 274],
		["restaurant/kitchentable_A_large", 16.4, -11.2, 0], ["city/box_B", 15.8, -11.2, 4, TOP], ["lost_suitcase_burgundy", 16.9, -11.2, 5, TOP], ["restaurant/chair_B", 16.2, -12.3, 0],
	])


# The claims desk: things have got in line on the painted feet themselves. Behind it the clerk's corner, and what nobody ever asked for.
func _c_claims() -> void:
	var l: Array = CLAIM_RACKS[0]
	var r: Array = CLAIM_RACKS[1]
	shelf(l, 0, 1, 1, ["restaurant/plate_dirty", "restaurant/plate_dirty"])
	shelf(l, 1, 0, 1, ["restaurant/plate_dirty", "lost_marbles"])
	shelf(l, 1, 1, 1, ["restaurant/plate_dirty", "restaurant/plate_dirty"])
	shelf(l, 2, 0, 0, ["dungeon/trunk_medium_A", "city/box_B"])
	shelf(r, 0, 1, 1, ["lost_marbles", "lost_marbles", "lost_marbles"])
	shelf(r, 1, 0, 0, ["lost_socks_stripes@180", "lost_socks_argyle@180", "lost_socks_stripes@180"])
	shelf(r, 2, 1, 0, ["lost_umbrella_blue@180"])
	group([
		["lost_suitcase_burgundy", -1.55, 14.25, 0], ["sarge_penguin", -2.95, 13.75, 70], ["furniture/lamp_standing", -4.4, 13.6, 90], ["plush_raccoon", -5.85, 13.6, 90], ["barrel", -7.3, 13.6, 0],
		["city/bench", 7.6, 13.0, 0], ["lost_umbrella_blue", 6.0, 13.0, 200], ["city/bench", -8.8, 16.3, 90],
		["restaurant/chair_B", -0.4, 17.1, 180], ["lost_backpack_purple", 2.5, 15.7, 180, 1.1], ["lost_socks_argyle", 0.9, 15.8, 185, 1.1],
		# the clerk's corner
		["furniture/armchair", 8.3, 16.6, 235], ["rocking_chair", 6.7, 17.3, 110], ["furniture/cabinet_small", 9.4, 17.8, 270], ["furniture/lamp_table", 9.4, 17.8, 270, TOP], ["lost_socks_stripes", 7.5, 17.4, 20],
		# nobody ever asked for these
		["dungeon/trunk_large_A", -9.2, 22.6, 90], ["lost_suitcase_brown", -9.3, 21.5, 90], ["sport_bicycle", -4.6, 16.95, 85],
		# KEEP CLEAR
		["dungeon/trunk_large_A", -1.0, 22.4, 8], ["crate", 0.7, 22.7, 3], ["lost_suitcase_teal", 1.8, 22.2, 200],
		["wheelie_bin", 9.4, 23.3, 200], ["barrel", 3.4, 23.3, 0],
	])


# Lost Chord, up on the sorting room's roof: an orchestra's things, set out for a concert.
func _c_chord() -> void:
	group([
		["band_harpsichord", 17.2, -16.4, 160], ["band_bassdrum", 22.0, -17.4, 190], ["band_snare", 23.4, -16.6, 205], ["band_bassdrum", 24.6, -15.4, 230], ["band_accordion", 18.6, -13.6, 170], ["band_snare", 20.4, -17.6, 185], ["band_xylophone", 21.9, -12.9, 190],
		["restaurant/chair_B", 18.5, -14.6, 0], ["restaurant/chair_B", 20.3, -14.4, 4], ["restaurant/chair_B", 22.1, -14.6, 10], ["restaurant/chair_B", 20.2, -18.7, 5], ["furniture/armchair", 12.9, -15.6, 100], ["furniture/lamp_standing", 12.4, -14.2, 90], ["furniture/lamp_standing", 25.6, -13.2, 0],
		["dungeon/trunk_large_A", 26.8, -22.4, 270], ["dungeon/trunk_medium_A", 25.2, -23.2, 0], ["winter_sled", 14.4, -23.0, 90], ["barrel", 27.3, -8.0, 0], ["beach_surfboard", 27.4, -12.0, 270],
		["sarge_penguin", 13.0, -9.6, 60],
	], UP)


# The gallery: overflow, along the walls.
func _c_gallery() -> void:
	group([
		["city/box_A", -27.3, 3.6, 90], ["dungeon/trunk_large_A", -27.2, 0.6, 90], ["restaurant/chair_B", -27.3, -2.4, 90], ["dungeon/trunk_medium_A", -27.4, -3.6, 84], ["barrel", -27.4, -6.6, 0], ["winter_present_box", -27.4, -10.6, 80], ["lost_suitcase_teal", -27.5, -11.7, 90],
		["furniture/lamp_standing", -27.3, -15.2, 90], ["rocking_chair", -27.0, -16.5, 70], ["city/box_A", -27.3, -23.2, 0], ["outhouse_prop", -19.6, -23.1, 0], ["crate", -15.8, -23.3, 0],
		["lost_umbrella_yellow", -7.4, -23.1, 20], ["lost_suitcase_brown", -5.4, -23.5, 0], ["dungeon/trunk_medium_A", -3.0, -23.4, 4], ["city/box_B", 6.0, -23.4, 0], ["furniture/bed_single_B", 8.8, -23.3, 90],
	], UP)
