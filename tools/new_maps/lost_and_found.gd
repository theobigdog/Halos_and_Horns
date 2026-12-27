# Lost & Found: heaven's lost-property warehouse at noon, all indoors, 56 x 48 m. Writes the map file; "-- --ship" writes
# maps/lost_and_found.json, "--rough" leaves the clutter out.
#   godot --headless --path . -s res://tools/new_maps/lost_and_found.gd [-- --ship]
# North is -z. In the middle, right under the round skylight, Mount Sock: climb it (three ridges), slide down it (south), go through it (a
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
	k.prop(id, x, z, fposmod(yaw, 360.0), y, more)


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
func _rail(along_x: bool, line: float, a: float, b: float) -> void:
	B("lf_rail", (a + b) * 0.5 if along_x else line, line if along_x else (a + b) * 0.5, 0.0 if along_x else 90.0, {"y": UP, "size": [snappedf((b - a) / 3.0, 0.0001), 1.0, 1.0]})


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
	_rail(true, -20.17, 0.9, 2.4)
	_rail(false, 0.97, -21.6, -20.1)
	_rail(false, 11.07, -21.6, -7.6)             # (open at the corner: the umbrella road)
	_rail(true, -6.07, 12.6, 18.8)               # (and over the middle rack of Lost Battles, a jump away)
	_rail(true, -6.07, 20.4, 28.0)
	for p: Array in [[-25.76, -21.76, 0], [-25.76, -16.5, 90], [-25.76, -11.0, 90], [-25.76, -5.5, 90], [-25.76, 0.0, 90], [-25.76, 4.64, 90], [-20.0, -21.76, 0], [-14.5, -21.76, 0], [-9.0, -21.76, 0],
			[-3.5, -21.76, 0], [1.06, -20.26, 0], [16.5, -20.2, 0], [22.5, -20.2, 0], [17.5, -12.6, 0], [24.6, -12.6, 0]]:
		B("lf_post", p[0], p[1], p[2])
		k.take(p[0], p[1], 0.36, 0.36, 0.0, "a gallery post")


func _mountain() -> void:
	B("lf_mount", 0, -1.0)
	k.take(0, -1.0, 17.0, 16.0, 45.0, "Mount Sock")
	k.take(0, 5.0, 3.2, 6.0, 0.0, "the slide's end")
	# the umbrella road: from the deck's corner to the top, and down to the middle rack of Lost Youth
	var at := [[9.35, -5.35, 4.85, 0], [7.1, -4.0, 5.7, 1], [4.95, -3.1, 6.55, 2], [2.75, -1.75, 7.35, 4], [-3.35, -0.3, 7.15, 3], [-6.5, 0.45, 6.15, 0], [-9.55, 1.15, 5.1, 1]]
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
	k.b("rowing_boat", -23.4, -9.2, 62)
	k.b("lifeguard_tower", -14.2, -9.3, 200)
	k.b("surf_rack", -23.6, -18.6, 90)
	# a wood of road signs
	var kinds := ["sign_stop", "sign_yield", "sign_noentry", "sign_oneway", "sign_deadend", "sign_crossing", "sign_railroad", "sign_noparking", "sign_demons", "sign_speed"]
	var spots := [[-9.6, -19.6], [-7.4, -17.6], [-9.9, -16.2], [-5.2, -19.2], [-6.7, -14.9], [-3.4, -17.0], [-1.3, -19.4], [-4.0, -14.0], [-0.9, -15.6], [1.1, -17.7], [2.0, -14.6], [3.6, -18.4], [-9.0, -13.4], [4.4, -15.6], [-1.6, -12.9], [-2.2, -21.0], [-7.6, -20.8]]
	for i in spots.size():
		k.b(kinds[i % 10], spots[i][0], spots[i][1], fposmod(i * 137.5, 360.0), {"look": i % 4 if kinds[i % 10] != "sign_speed" else i % 3, "pad": 0.2})


func _lamps() -> void:
	k.light(0.0, 1.9, -1.0, "#ffb765", 6.5, 1.3)             # the heart of the mountain
	for p: Array in [[16.5, -21.5], [23.5, -17.0], [16.0, -9.6], [24.5, -9.6]]:   # the sorting room, under its deck
		k.light(p[0], 3.1, p[1], WARM, 8.0, 1.3)
	for p: Array in [[-26.6, -14.0], [-26.6, -3.0], [-18.0, -22.7], [-7.0, -22.7]]:   # under the gallery
		k.light(p[0], 3.0, p[1], WARM, 6.5, 0.9)


# --- loose things. Two thirds of a section belong there, one third has strayed, so that nothing is ever suspicious for being in the wrong place.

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
	for e: Array in them:
		if not k.PropLib.TYPES.has(e[0]):
			missing[e[0]] = int(missing.get(e[0], 0)) + 1
			continue
		S(e[0], e[1], e[2], e[3], base + (float(e[4]) if e.size() > 4 else 0.0), {"scale": e[5]} if e.size() > 5 else {})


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
	var n: int = k.pieces.filter(func(p: Dictionary) -> bool: return p["type"] == "prop").size()
	var kinds := {}
	for p: Dictionary in k.pieces:
		if p["type"] == "prop":
			kinds[p["prop"]] = int(kinds.get(p["prop"], 0)) + 1
	print("%d loose things of %d kinds; not made yet: %s" % [n, kinds.size(), missing])


# Lost Sleep: a ward of beds nobody sleeps in, heads to the walls, a lamp between every two. A coffin has got into the row.
func _c_sleep() -> void:
	group([
		["furniture/bed_single_A", -26.9, 22.4, 180], ["furniture/bed_double_A", -23.6, 22.4, 180], ["furniture/bed_single_B", -20.4, 22.4, 180], ["halloween/coffin", -18.2, 22.5, 180], ["furniture/bed_double_B", -15.0, 22.4, 180], ["furniture/bed_single_A", -11.8, 22.4, 180],
		["furniture/cabinet_small", -25.5, 23.4, 180], ["furniture/lamp_table", -25.5, 23.4, 180, 0.8], ["furniture/cabinet_small", -21.7, 23.4, 180], ["books", -21.7, 23.4, 170, 0.8], ["furniture/table_small", -13.1, 23.4, 180], ["furniture/lamp_table", -13.1, 23.4, 180, 0.8],
		["furniture/bed_single_B", -22.6, 14.0, 0], ["furniture/bed_single_A", -20.3, 14.0, 0], ["furniture/bed_single_A", -14.2, 14.0, 0], ["furniture/bed_single_B", -11.9, 14.6, 90],
		["furniture/cabinet_small", -21.45, 13.0, 0], ["furniture/lamp_table", -21.45, 13.0, 0, 0.8], ["furniture/lamp_standing", -15.6, 13.0, 0],
		# what lies on the beds
		["plush_raccoon", -26.8, 22.5, 200, 0.62], ["pool_ducky_yellow", -23.1, 21.7, 160, 0.62], ["band_accordion", -14.5, 21.8, 170, 0.62],
		# somebody waits up in the corner
		["rocking_chair", -26.7, 16.3, 60], ["furniture/lamp_standing", -27.2, 15.0, 0], ["furniture/table_small", -26.9, 17.7, 90], ["halloween/candle_triple", -26.9, 17.7, 0, 0.8],
		# pillows: a heap of them where the fight was
		["furniture/pillow_A", -17.3, 17.7, 20], ["furniture/pillow_B", -16.6, 18.1, 75], ["furniture/pillow_A", -17.0, 18.6, 130], ["furniture/pillow_B", -17.9, 18.4, 310],
		# strayed
		["beach_surfboard", -10.55, 17.6, 270], ["dungeon/trunk_medium_A", -23.6, 20.4, 182], ["fire_extinguisher", -10.4, 21.6, 270], ["sport_tricycle", -20.4, 18.0, 35], ["dungeon/keg", -27.2, 19.4, 80],
	])


# Lost Appetite: a canteen where everybody got up and left. Two long tables, plates half full, the kitchen along the wall.
func _c_appetite() -> void:
	var top := 0.8
	group([
		["restaurant/kitchentable_A_large", 15.0, 17.6, 0], ["restaurant/kitchentable_A_large", 22.0, 17.6, 0],
		["restaurant/chair_A", 14.4, 16.5, 0], ["restaurant/chair_A", 15.7, 16.4, 12], ["restaurant/chair_B", 14.3, 18.7, 180], ["restaurant/chair_A", 15.9, 18.9, 150],
		["restaurant/chair_B", 21.4, 16.4, 350], ["restaurant/chair_A", 22.7, 16.5, 0], ["restaurant/chair_A", 21.3, 18.8, 188], ["restaurant/chair_B", 23.6, 18.9, 215],
		["restaurant/food_dinner", 14.4, 17.3, 0, top], ["restaurant/plate_dirty", 15.6, 17.25, 0, top], ["restaurant/food_burger", 14.35, 18.0, 180, top], ["restaurant/bowl", 15.7, 18.0, 0, top], ["restaurant/ketchup", 15.0, 17.6, 0, top],
		["restaurant/food_stew", 21.4, 17.3, 0, top], ["restaurant/food_burger", 22.6, 17.25, 0, top], ["restaurant/plate", 21.35, 18.0, 0, top], ["restaurant/food_dinner", 22.65, 18.0, 180, top], ["restaurant/mustard", 22.0, 17.65, 0, top],
		# the kitchen
		["restaurant/fridge_A", 26.9, 22.9, 180], ["restaurant/fridge_B", 25.2, 22.9, 180], ["restaurant/kitchentable_sink", 23.4, 23.1, 180], ["restaurant/kitchentable_B", 21.85, 23.1, 180], ["restaurant/oven", 20.1, 22.95, 180], ["restaurant/fridge_A_decorated", 12.1, 22.9, 180],
		["cake_tiered", 21.85, 23.0, 180, top], ["dungeon/plate_stack", 23.1, 23.2, 180, top],
		["furniture/cabinet_medium", 17.7, 23.4, 180], ["bakery_loaf", 17.35, 23.4, 180, top], ["donut_tower", 18.1, 23.4, 180, top],
		["furniture/cabinet_medium", 15.4, 23.4, 180], ["pie_cherry", 15.1, 23.4, 180, top], ["honey_pot", 15.85, 23.4, 180, top],
		# deliveries that came too late
		["restaurant/crate_tomatoes", 27.1, 14.0, 90], ["restaurant/crate_buns", 27.1, 15.7, 88], ["fruit_crate", 26.9, 17.2, 95], ["med_sack", 27.2, 18.4, 70], ["fruit_watermelon_giant", 27.1, 19.6, 40], ["barrel", 27.3, 20.8, 0],
		["town_bin", 19.9, 12.7, 0], ["beach_cooler", 13.7, 13.0, 0], ["fruit_banana_giant", 14.6, 13.0, 90],
		# strayed
		["furniture/armchair", 20.6, 20.6, 200], ["weapon_shield_round", 11.0, 13.2, 45], ["furniture/bed_single_B", 11.5, 16.2, 90], ["pool_ring_donut", 16.0, 20.8, 0], ["dungeon/trunk_small_B", 23.9, 20.9, 170], ["winter_present_box", 11.0, 21.4, 90],
	])


# Lost Youth: three racks of toys.
func _c_youth() -> void:
	var a: Array = YOUTH_RACKS[0]
	shelf(a, 0, 1, 1, ["sandbox_dump_truck", "sandbox_excavator"])
	shelf(a, 0, 1, -1, ["sandbox_pail", "sandbox_funnel", "sandbox_pail"])
	shelf(a, 0, 3, 1, ["plush_raccoon", "sarge_penguin", "plush_raccoon"])
	shelf(a, 0, 3, -1, ["sandbox_sandcastle", "sport_basketball", "furniture/pillow_A"])
	shelf(a, 0, 5, 1, ["pool_ducky_yellow", "pool_ducky_angel", "pool_ducky_devil"])
	shelf(a, 0, 5, -1, ["winter_present_box", "winter_present_round"])
	shelf(a, 1, 0, 1, ["sport_tricycle", "sport_volleyball_color"])
	shelf(a, 1, 0, -1, ["city/box_B"])
	shelf(a, 1, 2, 1, ["band_xylophone"])
	shelf(a, 1, 2, -1, ["band_snare", "restaurant/food_burger"])
	shelf(a, 1, 3, 0, ["sport_beachball", "winter_present_tall", "sport_basketball"])
	shelf(a, 1, 5, 0, ["pteranodon_jessique@0", "party_disco_ball"])
	shelf(a, 2, 0, 0, ["winter_sled@0", "sport_beachball"])
	shelf(a, 2, 2, 1, ["dungeon/trunk_medium_B"])
	shelf(a, 2, 4, 0, ["pool_float_pink@0"])
	var b: Array = YOUTH_RACKS[1]
	shelf(b, 0, 0, 1, ["sport_basketball", "sport_volleyball", "sport_basketball"])
	shelf(b, 0, 0, -1, ["marbles", "sport_racket_bag"])
	shelf(b, 0, 1, 1, ["sarge_penguin", "sandbox_pail", "pool_ducky_yellow"])
	shelf(b, 0, 1, -1, ["furniture/pillow_B", "restaurant/plate_dirty"])
	shelf(b, 0, 4, 1, ["marbles", "plush_raccoon", "marbles"])
	shelf(b, 0, 4, -1, ["sandbox_excavator", "sandbox_sifter"])
	shelf(b, 1, 0, 0, ["winter_present_flat", "winter_present_box"])
	shelf(b, 1, 2, 1, ["weapon_shield_heater@0", "sport_beachball"])
	shelf(b, 1, 2, -1, ["dungeon/trunk_small_A", "sandbox_sandcastle"])
	shelf(b, 1, 4, 0, ["band_bassdrum", "winter_present_round"])
	shelf(b, 2, 0, 0, ["city/box_A", "pool_ball_sunset"])
	shelf(b, 2, 2, 0, ["sport_bicycle"])
	var c: Array = YOUTH_RACKS[2]
	shelf(c, 0, 0, 1, ["pool_ducky_yellow", "sandbox_dump_truck"])
	shelf(c, 0, 0, -1, ["sport_volleyball", "sandbox_pail", "sock_a"])
	shelf(c, 0, 3, 1, ["sport_basketball", "plush_raccoon", "sandbox_funnel"])
	shelf(c, 0, 3, -1, ["winter_present_box", "sarge_penguin"])
	shelf(c, 0, 4, 1, ["cake_layer", "marbles"])
	shelf(c, 0, 4, -1, ["dungeon/trunk_small_C", "furniture/book_set", "sport_basketball"])
	shelf(c, 1, 1, 0, ["sport_tricycle", "sport_beachball"])
	shelf(c, 1, 2, 1, ["pool_ball_ocean", "dungeon/barrel_small"])
	shelf(c, 1, 3, -1, ["plush_raccoon", "sandbox_excavator"])
	shelf(c, 1, 5, 0, ["winter_present_tall", "winter_present_flat"])
	shelf(c, 2, 1, 0, ["furniture/armchair"])
	shelf(c, 2, 3, 0, ["pool_mattress_rainbow"])
	shelf(c, 2, 5, -1, ["city/box_B"])
	group([   # parked along the partition, and by the west wall under the gallery
		["sport_tricycle", -22.9, 11.35, 200], ["sport_tricycle", -21.8, 11.3, 175], ["sport_bicycle", -20.4, 11.45, 0], ["winter_sled", -15.4, 11.2, 8], ["sport_tricycle", -14.3, 11.3, 160], ["dungeon/trunk_large_B", -12.4, 11.0, 180],
		["city/box_A", -27.2, -4.6, 90], ["city/box_B", -27.2, -3.6, 80], ["pteranodon_father_sky", -26.7, -1.5, 90], ["yard_birdhouse_barn", -27.4, 0.6, 90], ["yard_birdhouse_cottage", -27.4, 1.4, 90], ["yard_birdhouse_cedar", -27.4, 2.2, 90], ["furniture/chair_C", -27.2, 3.6, 90], ["winter_present_flat", -27.1, 4.8, 85],
	])


# Lost Battles: arms, flags, and every match that was ever lost by somebody (rackets, pillows).
func _c_battles() -> void:
	var a: Array = FIGHT_RACKS[0]
	shelf(a, 0, 0, 1, ["weapon_shield_round", "weapon_mace"])
	shelf(a, 0, 0, -1, ["weapon_sword"])
	shelf(a, 0, 3, 1, ["weapon_warhammer", "weapon_shield_heater@0"])
	shelf(a, 0, 3, -1, ["sport_racket_tennis", "sport_racket_tennis@90", "sport_basketball"])
	shelf(a, 0, 4, 1, ["weapon_hatchet", "med_bucket"])
	shelf(a, 0, 4, -1, ["weapon_quiver", "weapon_quiver", "weapon_shield_heater@0"])
	shelf(a, 1, 1, 0, ["weapon_shield_round", "weapon_shield_round"])
	shelf(a, 1, 2, 1, ["weapon_longsword"])
	shelf(a, 1, 2, -1, ["furniture/pillow_A", "furniture/pillow_B", "furniture/pillow_A"])
	shelf(a, 1, 3, 0, ["dungeon/chest"])
	shelf(a, 1, 5, 1, ["dungeon/trunk_small_A", "weapon_club"])
	shelf(a, 2, 0, 0, ["dungeon/trunk_large_A"])
	shelf(a, 2, 2, 0, ["weapon_scythe"])
	shelf(a, 2, 4, 0, ["barrel"])
	var b: Array = FIGHT_RACKS[1]
	shelf(b, 0, 1, 1, ["weapon_shield_heater@0", "weapon_dagger"])
	shelf(b, 0, 1, -1, ["weapon_dagger", "weapon_flail"])
	shelf(b, 0, 3, 1, ["weapon_greatsword"])
	shelf(b, 0, 3, -1, ["pool_ducky_devil", "weapon_shield_round"])
	shelf(b, 0, 5, 1, ["weapon_mace", "weapon_morningstar"])
	shelf(b, 0, 5, -1, ["sport_paddle_pickle*1.2", "sport_racket_badminton", "sport_paddle_pickle*1.2"])
	shelf(b, 1, 0, 0, ["weapon_shield_heater@0", "weapon_shield_heater@0"])
	shelf(b, 1, 2, 1, ["weapon_angel_sword"])
	shelf(b, 1, 2, -1, ["weapon_demon_blade"])
	shelf(b, 1, 3, 0, ["med_cauldron", "med_bucket"])
	shelf(b, 1, 5, 0, ["restaurant/plate_dirty", "weapon_hatchet", "weapon_hatchet"])
	shelf(b, 2, 1, 0, ["dungeon/trunk_medium_C", "weapon_shield_round"])
	shelf(b, 2, 3, 0, ["med_throne"])
	var c: Array = FIGHT_RACKS[2]
	shelf(c, 0, 0, 1, ["weapon_sword"])
	shelf(c, 0, 0, -1, ["weapon_shield_round", "weapon_club"])
	shelf(c, 0, 1, 1, ["weapon_quiver", "weapon_warhammer"])
	shelf(c, 0, 1, -1, ["plush_raccoon", "weapon_hatchet"])
	shelf(c, 0, 4, 1, ["weapon_shield_heater@0", "weapon_shield_heater@0"])
	shelf(c, 0, 4, -1, ["weapon_flail", "sport_basketball"])
	shelf(c, 1, 0, 0, ["weapon_poleaxe"])
	shelf(c, 1, 2, 0, ["dungeon/chest"])
	shelf(c, 1, 4, 0, ["weapon_crossbow", "med_tankard"])
	shelf(c, 2, 1, 0, ["weapon_poleaxe"])
	shelf(c, 2, 3, 0, ["dungeon/trunk_medium_A", "weapon_shield_round"])
	shelf(c, 2, 5, 0, ["furniture/armchair"])
	group([   # the standards along the east wall, the yard to practise in at the south end
		["medieval/flag_red", 27.3, -2.6, 270], ["medieval/flag_blue", 27.3, -0.8, 270], ["medieval/flag_yellow", 27.3, 1.0, 270], ["medieval/flag_green", 27.3, 2.8, 270], ["weaponrack_armed", 27.3, 4.9, 270], ["weaponrack_armed", 27.3, 6.5, 270], ["med_dummy", 27.2, 8.4, 262],
		["medieval/target", 21.2, 11.1, 180], ["medieval/target", 22.8, 11.1, 176], ["med_dummy", 14.4, 11.0, 190], ["barrel", 11.9, 11.2, 0], ["dungeon/barrel_small", 11.0, 11.3, 0],
		["med_wheel", 26.9, -5.0, 200], ["med_banner", 25.2, -5.4, 0], ["medieval/projectile_catapult", 14.9, -5.2, 40], ["dungeon/barrel_small", 13.4, -5.3, 0], ["sport_court_bench", 22.6, -5.35, 0], ["sport_tennis_ball", 21.4, -5.0, 0], ["furniture/pillow_B", 23.4, -4.6, 200],
	])


# Lost at Sea: a beach without a sea. A row of ducks sets off for the boat.
func _c_sea() -> void:
	group([
		["pool_ducky_yellow", -21.2, -9.0, 285, 0.0, 1.5], ["pool_ducky_yellow", -20.3, -8.8, 280], ["pool_ducky_yellow", -19.6, -8.65, 278], ["pool_ducky_yellow", -18.9, -8.6, 272], ["pool_ducky_yellow", -18.2, -8.7, 262], ["sarge_penguin", -17.4, -8.9, 255],
		["beach_lounger", -13.6, -13.4, 300], ["beach_lounger", -13.2, -15.8, 292], ["beach_cooler", -12.3, -14.6, 290], ["beach_towels", -14.4, -17.3, 300], ["beach_basket", -12.1, -17.2, 260],
		["beach_ring", -26.6, -12.4, 0], ["pool_ring_candy", -26.5, -13.8, 0], ["beach_surfboard", -27.4, -15.4, 90], ["beach_surfboard", -27.4, -16.3, 90], ["beach_surfboard", -27.4, -17.2, 90], ["pool_mattress_blue", -26.7, -20.2, 0], ["pool_mattress_lime", -25.9, -20.4, 6], ["pool_float_yellow", -22.4, -22.6, 20],
		["pool_float_pink", -16.2, -22.4, 340], ["sport_beachball", -20.3, -22.0, 0], ["pool_ball_sunset", -17.7, -19.4, 0], ["pool_ball_ocean", -22.0, -13.0, 0], ["sandbox_sandcastle", -16.2, -11.0, 20], ["sandbox_pail", -15.4, -10.8, 200], ["sandbox_shovel", -16.0, -12.0, 60],
		["barrel", -27.3, -6.9, 0], ["barrel", -26.4, -6.6, 40], ["med_rope", -26.9, -7.9, 0], ["dungeon/bottle_C_green", -21.9, -11.6, 0], ["dungeon/chest", -13.0, -20.6, 270], ["pool_noodles", -12.2, -22.9, 0], ["med_casks", -27.0, -10.6, 90],
		# strayed: somebody's evening at home
		["furniture/armchair_pillows", -18.6, -20.6, 20], ["furniture/lamp_standing", -19.8, -20.4, 0], ["furniture/pictureframe_standing_A", -14.1, -20.0, 200], ["med_lectern", -12.2, -11.4, 270], ["tool_box", -25.0, -12.0, 40],
	])


# Lost Way: what people carried when they took the wrong turn.
func _c_way() -> void:
	group([
		["sport_bicycle", -8.4, -18.9, 30], ["backpack_a", -5.9, -17.1, 40], ["backpack_b", -2.6, -18.3, 200], ["winter_sled", 0.3, -20.6, 70], ["halloween/lantern_standing", -7.2, -16.1, 0], ["halloween/lantern_standing", -2.7, -15.0, 40], ["halloween/lantern_standing", 0.6, -16.4, 80],
		["med_handcart", -9.3, -21.9, 95], ["med_wheel", -10.4, -17.6, 90], ["dungeon/trunk_medium_B", -4.9, -15.6, 20], ["suitcase_a", 2.9, -16.8, 70], ["suitcase_b", 3.2, -13.3, 340], ["dungeon/trunk_small_A", -6.2, -21.9, 175], ["umbrella_red", 1.3, -13.2, 30],
		["med_scarecrow", -8.0, -14.6, 160], ["furniture/bed_single_A", -4.6, -22.7, 90], ["sport_tricycle", -10.2, -14.6, 60], ["beach_cooler", 6.9, -22.9, 0], ["city/bench", 9.6, -12.7, 180], ["wheelie_bin", 10.4, -23.3, 0], ["outhouse_prop", 9.2, -20.0, 200], ["halloween/lantern_standing", 7.4, -12.6, 0],
	])


# The sorting room: what came in last night, on the loop, in heaps and on the tables.
func _c_sorting() -> void:
	for e: Array in [["suitcase_a", 9.0, -14.5, 0], ["dungeon/trunk_medium_A", 12.6, -14.5, 0], ["backpack_a", 15.2, -14.5, 90], ["city/box_B", 17.6, -14.5, 0], ["suitcase_b", 20.4, -14.5, 10], ["sport_racket_bag", 21.0, -17.5, 90], ["suitcase_c", 18.2, -17.5, 0], ["dungeon/trunk_small_B", 15.6, -17.5, 80], ["crate", 13.2, -17.5, 0], ["suitcase_a", 9.6, -17.5, 5]]:
		group([[e[0], e[1], e[2], e[3], 0.6]])
	group([
		["suitcase_b", 26.9, -23.2, 90], ["suitcase_a", 26.9, -22.2, 86], ["suitcase_c", 26.9, -21.2, 95], ["dungeon/trunk_large_A", 25.4, -23.2, 180], ["dungeon/trunk_large_C", 24.0, -23.2, 176], ["dungeon/trunk_medium_C", 25.2, -23.1, 185, 0.8], ["city/box_A", 22.4, -23.3, 0], ["city/box_B", 21.4, -23.3, 8], ["city/box_A", 20.3, -23.2, 0], ["city/box_B", 20.4, -23.2, 12, 0.8],
		["crate", 13.0, -23.3, 0], ["crate", 14.0, -23.3, 4], ["crate", 13.4, -23.3, 0, 0.92], ["barrel", 15.2, -23.2, 0],
		["furniture/table_medium_long", 17.6, -20.6, 0], ["furniture/cactus_medium_A", 16.9, -20.6, 0, 0.8], ["party_disco_ball", 17.7, -20.7, 0, 0.8], ["sock_b", 18.4, -20.5, 40, 0.8],
		["furniture/table_medium_long", 26.8, -16.0, 90], ["furniture/book_set", 26.8, -16.6, 90, 0.8], ["printer_hp", 26.8, -15.4, 270, 0.8], ["furniture/chair_C", 25.3, -16.0, 90],
		["wheelie_bin", 27.4, -12.6, 270], ["wheelie_bin", 27.4, -11.6, 270], ["trash_bag_pile", 27.0, -9.8, 270], ["med_handcart", 25.6, -7.4, 180], ["dungeon/trunk_large_B", 27.0, -7.2, 200],
		["dungeon/barrel_small", 11.8, -9.6, 0], ["city/box_A", 12.0, -6.9, 0], ["winter_present_box", 13.1, -6.9, 0], ["winter_present_flat", 14.2, -6.7, 0], ["furniture/lamp_standing", 15.6, -6.7, 0], ["backpack_b", 16.4, -6.6, 180], ["furniture/couch", 23.0, -6.9, 180],
		["med_cage", 22.6, -20.8, 200], ["yard_birdhouse_cedar", 11.6, -19.5, 90],
	])


# The claims desk, the shelves behind it, and the bench where one waits.
func _c_claims() -> void:
	var l: Array = CLAIM_RACKS[0]
	var r: Array = CLAIM_RACKS[1]
	shelf(l, 0, 1, 1, ["dungeon/plate_stack", "restaurant/plate_dirty"])
	shelf(l, 1, 0, 1, ["restaurant/bowl", "restaurant/plate_dirty"])
	shelf(l, 1, 1, 1, ["restaurant/bowl_dirty", "dungeon/plate_stack"])
	shelf(l, 2, 0, 0, ["dungeon/trunk_medium_B"])
	shelf(r, 0, 1, 1, ["marbles", "restaurant/jar_A_large", "marbles"])
	shelf(r, 1, 0, 0, ["dungeon/keyring", "dungeon/key"])
	shelf(r, 2, 1, 0, ["city/box_A"])
	group([
		["furniture/chair_stool", -0.4, 17.0, 180], ["printer_hp", 2.6, 15.7, 180, 1.1], ["books", 1.7, 15.9, 185, 1.1], ["furniture/book_set", 0.6, 15.95, 178, 1.1], ["furniture/cactus_small_A", -2.9, 15.75, 0, 1.1], ["umbrella_blue", -4.4, 16.8, 30],
		["city/bench", -8.6, 13.6, 60], ["city/bench", 8.6, 13.6, 300], ["furniture/chair_A", -7.0, 12.9, 0], ["med_lectern", 4.6, 13.8, 0], ["town_bin", 9.1, 15.6, 270], ["flower_pot_geraniums", -9.3, 12.8, 0, 0.0, 1.5], ["flower_pot_geraniums", 9.3, 12.4, 0, 0.0, 1.5],
		["suitcase_c", -8.9, 16.4, 80], ["wheelie_bin", 9.4, 23.3, 200], ["dungeon/trunk_large_C", -9.2, 22.2, 90], ["med_candles", 3.6, 23.3, 180], ["fire_extinguisher", -3.6, 23.6, 180],
	])


# Lost Chord, up on the sorting room's roof: an orchestra's things, set out for a concert.
func _c_chord() -> void:
	group([
		["band_harpsichord", 17.2, -16.4, 160], ["band_tuba", 20.0, -17.6, 185], ["band_bassdrum", 22.0, -17.4, 190], ["band_snare", 23.4, -16.6, 205], ["band_bass", 24.6, -15.4, 230], ["band_accordion", 18.6, -13.6, 170], ["band_violin", 20.4, -13.0, 180], ["band_trumpet", 22.0, -13.6, 195],
		["yard_chair_black", 18.6, -14.4, 350], ["yard_chair_black", 20.4, -14.4, 0], ["yard_chair_black", 22.2, -14.6, 10], ["yard_chair_black", 20.2, -18.6, 5], ["med_lectern", 20.3, -10.6, 0], ["furniture/armchair", 13.4, -12.4, 60], ["furniture/lamp_standing", 12.6, -13.8, 0],
		["dungeon/trunk_large_A", 26.6, -22.6, 200], ["dungeon/trunk_medium_B", 25.2, -23.0, 170], ["city/box_A", 27.2, -20.8, 90], ["winter_sled", 14.4, -22.7, 80], ["barrel", 27.3, -8.0, 0], ["dungeon/barrel_small", 27.2, -9.2, 0], ["beach_surfboard", 27.4, -12.4, 270],
	], UP)


# The gallery: overflow, along the walls.
func _c_gallery() -> void:
	group([
		["city/box_A", -27.3, 4.6, 90], ["city/box_B", -27.4, 3.6, 95], ["dungeon/trunk_large_B", -27.2, 1.0, 90], ["furniture/chair_A", -27.3, -2.4, 90], ["dungeon/trunk_medium_A", -27.4, -3.6, 84], ["barrel", -27.4, -6.6, 0], ["med_bucket", -27.4, -7.6, 30], ["winter_present_box", -27.4, -10.6, 80], ["suitcase_b", -27.4, -11.6, 90],
		["furniture/lamp_standing", -27.3, -15.2, 0], ["rocking_chair", -27.0, -16.4, 60], ["dungeon/trunk_small_A", -27.3, -17.6, 80], ["city/box_A", -27.3, -23.2, 0], ["dungeon/barrel_small", -23.0, -23.4, 0], ["outhouse_prop", -19.6, -23.1, 0], ["med_stall", -15.8, -23.1, 0], ["crate", -12.6, -23.4, 0], ["backpack_a", -11.4, -23.4, 10],
		["umbrella_yellow", -7.4, -23.2, 20], ["furniture/pictureframe_standing_B", -5.4, -23.4, 0], ["dungeon/trunk_medium_C", -3.0, -23.4, 4], ["sport_beachball", 4.4, -23.3, 0], ["city/box_B", 6.0, -23.4, 0], ["furniture/bed_single_B", 8.8, -23.3, 90],
	], UP)
