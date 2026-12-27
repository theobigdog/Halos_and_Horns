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
var gaps := []                   # openings: [along x?, the line, its middle on it, how wide the piece is, "opening" / "hatch" / "vent" / "beltgate"]
var Barn: GDScript = load("res://scripts/lost_barn.gd")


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
	k.take(-26.8, 9.4, 1.6, 7.0, 0.0, "the west stair")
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
	_deck(-28.0, -24.0, -25.6, 6.0)              # the gallery, west and north
	_deck(-25.6, -24.0, 11.0, -21.6)
	_deck(0.9, -21.6, 2.4, -20.1)                # (where the stair in Lost Way arrives)
	_deck(11.0, -24.0, 28.0, -6.0)               # the sorting room's roof
	B("lf_stair", -26.8, 8.7, 0)
	B("lf_stair", 5.1, -20.85, 90)
	_rail(false, -25.67, -21.6, 6.0)
	_rail(true, -21.67, -25.6, 0.9)
	_rail(true, -21.67, 2.4, 11.0)
	_rail(true, -20.17, 0.9, 2.4)
	_rail(false, 0.97, -21.6, -20.1)
	_rail(false, 11.07, -21.6, -7.6)             # (open at the corner: the umbrella road)
	_rail(true, -6.07, 12.6, 18.8)               # (and over the middle rack of Lost Battles, a jump away)
	_rail(true, -6.07, 20.4, 28.0)
	for p: Array in [[-25.76, -21.76, 0], [-25.76, -16.5, 90], [-25.76, -11.0, 90], [-25.76, -5.5, 90], [-25.76, 0.0, 90], [-25.76, 5.84, 90], [-20.0, -21.76, 0], [-14.5, -21.76, 0], [-9.0, -21.76, 0],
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


func _clutter() -> void:
	pass
