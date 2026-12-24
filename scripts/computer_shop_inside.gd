# The computer shop's inside (computer_shop.gd is the building; its header says what the shop is). build() gives the
# fixtures their boxes (collision and the flicker check see them), dress() their fine work: screens, LEDs, glass,
# posters, lettering, the look's ornaments. Plan (x right, +z to the street; walls' inner faces at x +-4.75,
# z +-3.75, fixtures' backs 7.5 cm off them):
#   back left   the server wall: two racks built into a surround behind glass (fixtures; the floor in front is left
#               for the server-rack prop), "the cloud" on top in heaven, horns in hell, a cable tray otherwise;
#   back        the counter (bare top), and behind it on the back wall the feature: a sky screen (heaven), the
#               firewall aflame (hell), a hide-and-seek cartoon on a big screen (plain; computer_shop.gd scene 6);
#   back right  the repair bench (an anti-static mat let into its top), a bare pegboard and shelf over it;
#   left        three gaming pods between dividers, each a built-in desk and a screen on a wall arm;
#   right       the trophy shelf (bare: trophies are props) under its plaque;
#   by the window  "the sandbox": a glass case on a pedestal, a tiny sandbox and a rubber duck in it.
# Posters: the shop's own style and jokes, per look (POSTERS).
extends RefCounted

const K = preload("res://scripts/house_kit.gd")
const DG = preload("res://scripts/display_goods.gd")
const DC = preload("res://scripts/display_curios.gd")
const MS = preload("res://scripts/music_store.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")
const DK = preload("res://scripts/door_kit.gd")

const FLOOR := 0.15
const XI := 4.675        # where a fixture's back stands (x)
const ZI := 3.675        # ...and on the back wall (z)
const WALL_X := 4.724    # the linings' finished faces
const WALL_Z := 3.724
const CEIL := 3.7
const COUNTER := [-1.7, 1.3, -2.45, -1.85]    # x0, x1, z0 (the staff's side), z1 (the customers')
const COUNTER_TOP := 1.1
const SERVER := [-4.675, -3.2, -3.675, -2.75, 2.55]   # the server wall's surround: x0, x1, z0, z1, top
const RACKS := [[-4.6, -3.955], [-3.92, -3.275]]      # each rack's x from, to
const RACK_TOP := 2.27
const RACK_FRONT := -2.8
const DIVIDERS := [-1.15, 0.21, 1.57, 2.93]   # the pods' dividers (z)
const DESK_TOP := 0.92
const DESK_FRONT := -3.955
const BENCH := [3.955, -3.675, -1.3, 1.0]     # the repair bench: x front, z from, to, top
const TROPHY := [0.2, 2.4, [1.55, 2.05]]      # the trophy shelf: z from, to, shelf heights
const PEDESTAL := Vector3(-1.2, 0.0, 2.95)    # the sandbox's pedestal (its middle)
const FEATURE := [-1.45, 1.05, 1.5, 3.0]      # behind the counter: x from, to, y from, to

# Posters per look: [wall ("left" / "right" / "back" / "front"), u along the wall, middle height, width, height, lines,
# picture: "halo" / "horns" / "power" / "duck" / "pad" / "none"]
const POSTERS := [
	[["left", -0.47, 2.45, 0.7, 0.95, ["BLESSED", "ARE THE", "BACKED UP"], "halo"],
		["left", 0.89, 2.45, 0.7, 0.95, ["ASCEND", "TO 144", "FRAMES"], "pad"],
		["left", 2.25, 2.45, 0.7, 0.95, ["GOOD GAME,", "GOOD SOUL"], "halo"],
		["right", -0.55, 1.85, 0.66, 0.9, ["THOU SHALT", "NOT CLICK", "THE LINK"], "none"],
		["back", -2.4, 1.95, 0.66, 0.9, ["UPTIME", "IS A", "VIRTUE"], "halo"],
		["front", 1.1, 1.75, 0.6, 0.85, ["SWITCH OFF.", "BREATHE.", "SWITCH ON.", "AMEN."], "power"]],
	[["left", -0.47, 2.45, 0.7, 0.95, ["ABANDON", "ALL PING", "YE WHO LAG"], "horns"],
		["left", 0.89, 2.45, 0.7, 0.95, ["GG EZ", "(REPAIRS", "EXTRA)"], "pad"],
		["left", 2.25, 2.45, 0.7, 0.95, ["RAGE QUIT?", "WE FIX", "THAT TOO"], "horns"],
		["right", -0.55, 1.85, 0.66, 0.9, ["PC", "POSSESSED?", "EXORCISMS", "WHILE U WAIT"], "none"],
		["back", -2.4, 1.95, 0.66, 0.9, ["BURN-IN", "TESTED.", "LITERALLY."], "horns"],
		["front", 1.1, 1.75, 0.6, 0.85, ["CTRL", "+ ALT +", "DAMNATION"], "power"]],
	[["left", -0.47, 2.45, 0.7, 0.95, ["BACK UP", "YOUR", "SAVES"], "pad"],
		["left", 0.89, 2.45, 0.7, 0.95, ["LAG IS", "A STATE", "OF MIND"], "pad"],
		["left", 2.25, 2.45, 0.7, 0.95, ["GG. NOW", "UPDATE YOUR", "DRIVERS."], "power"],
		["right", -0.55, 1.85, 0.66, 0.9, ["WE FIX WHAT", "YOU BROKE", "(NO JUDGING)"], "none"],
		["back", -2.4, 1.95, 0.66, 0.9, ["TRY IT IN", "THE SANDBOX", "FIRST"], "duck"],
		["front", 1.1, 1.75, 0.6, 0.85, ["OFF.", "WAIT.", "ON.", "(WE CHARGE", "FOR THE WAIT)"], "power"]],
]
const TROPHY_TITLE := ["HALL OF GOOD GAMES", "HALL OF GLOAT", "HALL OF FAME", "HALL OF FAME"]
const FEATURE_TITLE := ["THE CLOUD: ALWAYS UP", "FIREWALL", "NOW PLAYING: HIDE & SEEK", "NOW PLAYING: HIDE & SEEK"]
const SERVER_TITLE := ["HEAVENLY HOSTS", "UNHOLY HOSTS", "HOSTS", "HOSTS"]


# ---------------------------------------------------------------- the boxes

static func build(b, look: int, HB) -> void:
	var CS = load("res://scripts/computer_shop.gd")
	var c: Dictionary = CS.pal(look, HB)
	var fix: Color = c["fix"]
	var edge: Color = c["edge"]
	# ---- the counter: a body, a plinth set back, a top with an overhang to the customers
	var x0: float = COUNTER[0]
	var x1: float = COUNTER[1]
	var z0: float = COUNTER[2]
	var z1: float = COUNTER[3]
	b.ab(MS.PAINT_CLEAN, Vector3(x0 + 0.03, FLOOR + 0.1, z0 + 0.02), Vector3(x1 - 0.03, COUNTER_TOP - 0.05, z1), fix)
	b.ab(MS.PAINT_CLEAN, Vector3(x0 + 0.08, FLOOR, z0 + 0.06), Vector3(x1 - 0.08, FLOOR + 0.1, z1 - 0.05), Color(fix).darkened(0.35), false)
	b.ab(c["top_m"], Vector3(x0, COUNTER_TOP - 0.05, z0 - 0.02), Vector3(x1, COUNTER_TOP, z1 + 0.09), c["top"])
	# an accent band round the customers' face
	b.ab(MS.PAINT_CLEAN, Vector3(x0 + 0.02, COUNTER_TOP - 0.16, z1 - 0.01), Vector3(x1 - 0.02, COUNTER_TOP - 0.11, z1 + 0.012), edge, false)
	# ---- the server wall's surround: two cheeks, a header, a kick; the racks inside it
	var s: Array = SERVER
	b.ab(MS.PAINT_CLEAN, Vector3(s[0], FLOOR, s[2]), Vector3(s[0] + 0.06, s[4], s[3]), fix)
	b.ab(MS.PAINT_CLEAN, Vector3(s[1] - 0.06, FLOOR, s[2]), Vector3(s[1], s[4], s[3]), fix)
	b.ab(MS.PAINT_CLEAN, Vector3(s[0] + 0.06, RACK_TOP + 0.03, s[2]), Vector3(s[1] - 0.06, s[4], s[3] - 0.01), Color(fix).darkened(0.05))
	b.ab(MS.PAINT_CLEAN, Vector3(s[0] + 0.06, FLOOR, RACK_FRONT + 0.005), Vector3(s[1] - 0.06, FLOOR + 0.07, s[3] - 0.03), Color(fix).darkened(0.4))
	for r: Array in RACKS:
		b.ab(HB.IRON, Vector3(r[0], FLOOR + 0.07, s[2] + 0.02), Vector3(r[1], RACK_TOP, RACK_FRONT), Color(0.16, 0.17, 0.18))
	# ---- the pods: dividers, desks between them, an apron under each desk's front
	for dz: float in DIVIDERS:
		b.ab(MS.PAINT_CLEAN, Vector3(-XI, FLOOR, dz - 0.025), Vector3(-3.875, 1.75, dz + 0.025), fix)
	for i in DIVIDERS.size() - 1:
		var za: float = DIVIDERS[i] + 0.025
		var zb: float = DIVIDERS[i + 1] - 0.025
		b.ab(c["top_m"], Vector3(-XI, DESK_TOP - 0.04, za), Vector3(DESK_FRONT, DESK_TOP, zb), c["top"])
		b.ab(MS.PAINT_CLEAN, Vector3(-XI + 0.02, DESK_TOP - 0.12, za + 0.012), Vector3(DESK_FRONT - 0.03, DESK_TOP - 0.04, zb - 0.012), Color(fix).darkened(0.12), false)
	# ---- the repair bench: top, legs, a shelf under it; the pegboard and a shelf on the wall over it
	var bx: float = BENCH[0]
	var bz0: float = BENCH[1]
	var bz1: float = BENCH[2]
	var bt: float = BENCH[3]
	b.ab(HB.TIMBER, Vector3(bx, bt - 0.05, bz0), Vector3(XI, bt, bz1), c["top"])
	for lp: Vector2 in [Vector2(bx + 0.04, bz0 + 0.04), Vector2(bx + 0.04, bz1 - 0.04), Vector2(XI - 0.04, bz0 + 0.04), Vector2(XI - 0.04, bz1 - 0.04)]:
		b.ab(MS.PAINT_CLEAN, Vector3(lp.x - 0.03, FLOOR, lp.y - 0.03), Vector3(lp.x + 0.03, bt - 0.05, lp.y + 0.03), Color(fix).darkened(0.3))
	b.ab(MS.PAINT_CLEAN, Vector3(bx + 0.072, 0.36, bz0 + 0.072), Vector3(XI - 0.072, 0.39, bz1 - 0.072), Color(fix).darkened(0.1))
	b.ab(MS.PAINT_CLEAN, Vector3(XI - 0.025, 1.15, bz0 + 0.08), Vector3(XI + 0.005, 2.15, bz1 - 0.08), Color(c["accent"]).lerp(Color.WHITE, 0.55) if look != 1 else Color("#3a2522"))
	b.ab(HB.TIMBER, Vector3(XI - 0.3, 2.3, bz0 + 0.06), Vector3(XI + 0.01, 2.335, bz1 - 0.06), c["top"])
	# ---- the trophy shelf: a back panel in the look's accent, two shelves
	b.ab(MS.PAINT_CLEAN, Vector3(XI - 0.03, 1.25, TROPHY[0]), Vector3(XI + 0.01, 2.6, TROPHY[1]), Color(c["accent"]).darkened(0.1))
	for sy: float in TROPHY[2]:
		b.ab(c["top_m"], Vector3(XI - 0.34, sy - 0.035, TROPHY[0] + 0.06), Vector3(XI - 0.03, sy, TROPHY[1] - 0.06), c["top"])
	# ---- the sandbox's pedestal: a plinth, a column, a cap the case stands on
	var pc := PEDESTAL
	b.ab(MS.PAINT_CLEAN, Vector3(pc.x - 0.34, FLOOR, pc.z - 0.3), Vector3(pc.x + 0.34, FLOOR + 0.08, pc.z + 0.3), Color(fix).darkened(0.2))
	b.ab(MS.PAINT_CLEAN, Vector3(pc.x - 0.27, FLOOR + 0.08, pc.z - 0.23), Vector3(pc.x + 0.27, 0.95, pc.z + 0.23), fix)
	b.ab(c["top_m"], Vector3(pc.x - 0.33, 0.95, pc.z - 0.29), Vector3(pc.x + 0.33, 1.0, pc.z + 0.29), c["top"])
	# ---- the feature behind the counter: a brick firewall (hell), else a frame for the big screen
	if look == 1:
		b.ab(MS.BRICK_CLEAN, Vector3(FEATURE[0] - 0.12, FLOOR, -ZI - 0.05), Vector3(FEATURE[1] + 0.12, 3.3, -ZI + 0.1), Color("#4a1e18"))
		b.ab(HB.IRON, Vector3(FEATURE[0] + 0.05, 1.18, -ZI + 0.1), Vector3(FEATURE[1] - 0.05, 1.32, -ZI + 0.32), Color(0.13, 0.12, 0.11))
	else:
		b.ab(MS.PAINT_CLEAN, Vector3(FEATURE[0] - 0.07, FEATURE[2] - 0.07, -ZI - 0.05), Vector3(FEATURE[1] + 0.07, FEATURE[3] + 0.07, -ZI + 0.04),
				Color(c["edge"]) if look == 0 else Color(0.1, 0.1, 0.11))


# ---------------------------------------------------------------- the fine work

static func dress(k: Dictionary, look: int, c: Dictionary) -> void:
	var CS = load("res://scripts/computer_shop.gd")
	_pods(k, look, c, CS)
	_server(k, look, c, CS)
	_feature(k, look, c, CS)
	_counter(k, look, c, CS)
	_bench(k, look, c, CS)
	_trophy(k, look, c, CS)
	_sandbox(k, look, c, CS)
	_lamps(k, look, c, CS)
	for ps: Array in POSTERS[mini(look, 2)]:
		_poster(k, look, c, CS, ps)


# A screen: a monitor body (gloss), its picture (cs_screen) 1.5 mm proud of the bezel's face, facing `n`.
static func _screen(k: Dictionary, CS, at: Vector3, n: Vector3, w: float, h: float, scene: int, seed: float, depth := 0.045, bezel := 0.018) -> void:
	var right := Vector3.UP.cross(n).normalized()
	var bas := Basis(right, Vector3.UP, n)
	P.hbox(K.s(k, "gloss"), at - n * depth * 0.5, Vector3(w, h, depth), Color(0.07, 0.07, 0.08), bas)
	var o := at + n * 0.0015
	var hw := w * 0.5 - bezel
	var hh := h * 0.5 - bezel
	CS.uv_quad(CS.uv_st(k, "cs_screen"), o - right * hw - Vector3.UP * hh, o + right * hw - Vector3.UP * hh, o + right * hw + Vector3.UP * hh,
			o - right * hw + Vector3.UP * hh, n, Vector2(0, 0), Vector2(1, 1), Color(scene / 8.0, seed, 0, 1))


# The gaming pods: a screen on a wall arm in each, an LED strip along each divider's top edge, the look's ornament on
# each divider (a small halo, a pair of horns, nothing).
static func _pods(k: Dictionary, look: int, c: Dictionary, CS) -> void:
	var scenes: Array = [[3, 0, 4], [1, 5, 3], [3, 4, 5], [5, 3, 4]][look]
	var iron := K.s(k, "iron")
	var dark := Color(0.12, 0.12, 0.13)
	for i in DIVIDERS.size() - 1:
		var z: float = (DIVIDERS[i] + DIVIDERS[i + 1]) * 0.5
		var mon := Vector3(-4.3, 1.33, z)
		_screen(k, CS, mon, Vector3.RIGHT, 0.82, 0.48, scenes[i], 0.13 + i * 0.29, 0.04)
		# the arm: a plate on the wall, two links, a head behind the monitor
		P.hbox(iron, Vector3(-WALL_X + 0.006, 1.33, z), Vector3(0.012, 0.16, 0.1), dark)
		DK.tube(iron, [Vector3(-WALL_X + 0.012, 1.33, z), Vector3(-4.56, 1.33, z - 0.06), Vector3(-4.4, 1.33, z)], 0.016, dark, 8)
		P.hbox(iron, Vector3(-4.37, 1.33, z), Vector3(0.022, 0.1, 0.1), dark)
	for dz: float in DIVIDERS:
		P.hbox(K.s(k, "cs_led"), Vector3(-3.875 + 0.004, 1.75 - 0.03, dz), Vector3(0.012, 0.02, 0.054), Color(c["accent"], 0.4 + 0.15 * DIVIDERS.find(dz)))
		match look:
			0: CS.torus(K.s(k, "gilt"), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-4.28, 1.92, dz)), 0.11, 0.013, Color("#d8b65e"), 20, 6)
			1:
				for sx: float in [-1.0, 1.0]:
					CS.horn(K.s(k, "gloss"), Vector3(-4.28 + sx * 0.2, 1.745, dz), Vector3(sx * 0.25, 1.0, 0.0), Vector3(-sx, 0.15, 0.0), 0.28, 0.035, Color("#d9cdb5"), Color("#2a1a16"))


# The server wall: each rack's glass door with its frame and handle, the units behind it with their lights, the header's
# name; on top the look's crown (a cloud and a halo, horns, or a cable tray up to the ceiling).
static func _server(k: Dictionary, look: int, c: Dictionary, CS) -> void:
	var s: Array = SERVER
	var steel := K.s(k, "steel")
	var led := K.s(k, "cs_led")
	var gloss := K.s(k, "gloss")
	var led_cols := [Color(0.55, 0.8, 1.0), Color(0.95, 0.3, 0.12), Color(0.35, 0.9, 0.45), Color(0.35, 0.9, 0.45)]
	for ri in RACKS.size():
		var r: Array = RACKS[ri]
		var rx0: float = r[0]
		var rx1: float = r[1]
		var mid := (rx0 + rx1) * 0.5
		var wd := rx1 - rx0
		# units: dark faces a hair in front of the rack, gaps between, lights on each
		var y := FLOOR + 0.16
		var u := 0
		while y < RACK_TOP - 0.18:
			var hu := 0.09 if (u + ri) % 3 != 0 else 0.18
			P.hbox(gloss, Vector3(mid, y + hu * 0.5, RACK_FRONT + 0.006), Vector3(wd - 0.06, hu - 0.012, 0.012), Color(0.1, 0.1, 0.11).lightened(0.04 * (u % 2)))
			for li in 3:
				var lc: Color = led_cols[look] if li > 0 else Color(0.35, 0.9, 0.45)
				var ph := fposmod(0.17 * u + 0.31 * li + 0.5 * ri, 0.97)
				P.hbox(led, Vector3(rx0 + 0.07 + li * 0.04, y + hu * 0.5, RACK_FRONT + 0.0135), Vector3(0.012, 0.012, 0.003), Color(lc, ph if li == 2 else 1.0))
			y += hu
			u += 1
		# the glass door in a frame, a handle
		var zf := RACK_FRONT + 0.035
		var fc := Color(0.2, 0.21, 0.22)
		P.hbox(steel, Vector3(mid, FLOOR + 0.1, zf), Vector3(wd - 0.01, 0.03, 0.02), fc)
		P.hbox(steel, Vector3(mid, RACK_TOP - 0.02, zf), Vector3(wd - 0.01, 0.03, 0.02), fc)
		for sx: float in [-1.0, 1.0]:
			P.hbox(steel, Vector3(mid + sx * (wd * 0.5 - 0.02), (FLOOR + 0.085 + RACK_TOP - 0.005) * 0.5, zf), Vector3(0.03, RACK_TOP - FLOOR - 0.12, 0.022), fc)
		DG.slab(k, Vector3(mid, (FLOOR + 0.115 + RACK_TOP - 0.035) * 0.5, zf), Vector3(wd - 0.07, RACK_TOP - FLOOR - 0.15, 0.006))
		DK.tube(steel, [Vector3(rx1 - 0.06, 1.0, zf + 0.012), Vector3(rx1 - 0.06, 1.0, zf + 0.04), Vector3(rx1 - 0.06, 1.3, zf + 0.04), Vector3(rx1 - 0.06, 1.3, zf + 0.012)], 0.008, Color(0.7, 0.7, 0.72), 6)
	# the header's name
	var hx: float = (s[0] + s[1]) * 0.5
	CS.text(K.s(k, "gloss"), SERVER_TITLE[look], Transform3D(Basis(), Vector3(hx, (RACK_TOP + 0.03 + float(s[4])) * 0.5 - 0.055, float(s[3]) - 0.0075)), 0.11, float(s[1]) - float(s[0]) - 0.2, c["ink"])
	match look:
		0:   # the cloud: soft puffs heaped on the surround, a gilt halo over them, little sky-blue lights in it
			var puffs := K.s(k, "paint")
			var top: float = s[4]
			for p: Array in [[Vector3(-4.38, top + 0.12, -3.3), Vector3(0.36, 0.26, 0.36)], [Vector3(-3.85, top + 0.16, -3.25), Vector3(0.42, 0.32, 0.4)],
					[Vector3(-3.4, top + 0.1, -3.3), Vector3(0.3, 0.22, 0.34)], [Vector3(-4.1, top + 0.34, -3.35), Vector3(0.3, 0.24, 0.3)],
					[Vector3(-3.62, top + 0.36, -3.38), Vector3(0.28, 0.22, 0.28)]]:
				P.blob(puffs, p[0] - Vector3(0, (p[1] as Vector3).y * 0.9, 0), p[1], Color(0.98, 0.98, 0.97), 0.06, (p[0] as Vector3).x * 3.0, Color(1, 1, 1), 6)
			CS.torus(K.s(k, "gilt"), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(12.0)), Vector3(-3.92, top + 0.82, -3.3)), 0.3, 0.025, Color("#d8b65e"), 28, 8)
		1:   # horns out of the surround's top corners, an ember line along the header
			for sx: float in [-1.0, 1.0]:
				var hx2: float = s[0] + 0.15 if sx < 0.0 else s[1] - 0.15
				CS.horn(K.s(k, "gloss"), Vector3(hx2, float(s[4]) - 0.02, -3.2), Vector3(sx * 0.5, 1.0, 0.1), Vector3(-sx, 0.0, 0.0), 0.8, 0.1, Color("#d9cdb5"), Color("#2a1a16"))
			P.hbox(led, Vector3(hx, RACK_TOP + 0.045, float(s[3]) - 0.006), Vector3(float(s[1]) - float(s[0]) - 0.16, 0.012, 0.004), Color(0.92, 0.3, 0.1, 0.6))
		_:   # a cable tray from the header up to the ceiling and along it
			var tc := Color(0.55, 0.56, 0.58)
			for sx: float in [-0.12, 0.12]:
				P.hbox(steel, Vector3(-3.92 + sx, (float(s[4]) + CEIL) * 0.5, -3.35), Vector3(0.02, CEIL - float(s[4]), 0.05), tc)
			var ry := float(s[4]) + 0.15
			while ry < CEIL - 0.05:
				P.hbox(steel, Vector3(-3.92, ry, -3.35), Vector3(0.22, 0.016, 0.03), tc)
				ry += 0.2


# Behind the counter: the sky screen (heaven), the firewall's flames and lettering (hell), the cartoon (plain).
static func _feature(k: Dictionary, look: int, c: Dictionary, CS) -> void:
	var fx0: float = FEATURE[0]
	var fx1: float = FEATURE[1]
	var fy0: float = FEATURE[2]
	var fy1: float = FEATURE[3]
	var mid := (fx0 + fx1) * 0.5
	if look == 1:
		var zf := -ZI + 0.1   # the brick's face
		# flames rising out of the iron trough in front of the brick; an ember bed in the trough
		CS.flames(k, Vector3(fx0 + 0.12, 1.3, -ZI + 0.21), Vector3(fx1 - 0.12, 1.3, -ZI + 0.21), 1.05, 3, 2.2)
		P.hbox(K.s(k, "cs_led"), Vector3(mid, 1.325, -ZI + 0.21), Vector3(fx1 - fx0 - 0.2, 0.012, 0.18), Color(0.9, 0.3, 0.08, 0.5))
		CS.text(K.s(k, "gloss"), FEATURE_TITLE[1], Transform3D(Basis(), Vector3(mid, 2.72, zf + 0.0015)), 0.3, fx1 - fx0, c["ink"])
		CS.text(K.s(k, "gloss"), "NOTHING GETS THROUGH", Transform3D(Basis(), Vector3(mid, 2.55, zf + 0.0015)), 0.09, fx1 - fx0, Color("#d9cdb5"))
		return
	# (plain looks: scene 6, a hide-and-seek cartoon, played in a park (2) or a sandbox (3): COLOR.b says which.
	# Dec 15, Ted: the old status board's green squares read as nothing.)
	var scene := 0 if look == 0 else 6
	CS.uv_quad(CS.uv_st(k, "cs_screen"), Vector3(fx0, fy0, -ZI + 0.0415), Vector3(fx1, fy0, -ZI + 0.0415), Vector3(fx1, fy1, -ZI + 0.0415),
			Vector3(fx0, fy1, -ZI + 0.0415), Vector3.BACK, Vector2(0, 0), Vector2(1, 1), Color(scene / 8.0, 0.41, 1.0 if look == 3 else 0.0, 1))
	# (the title stands 2 cm off the wall: at 2 mm it was inside the lining and never showed; dark on the plain walls)
	CS.text(K.s(k, "gloss"), FEATURE_TITLE[look], Transform3D(Basis(), Vector3(mid, fy1 + 0.16, -WALL_Z + 0.02)), 0.13, fx1 - fx0, c["ink"] if look == 0 else c["skirt"])
	if look == 0:   # clouds along the screen's foot, a halo over the title
		var puffs := K.s(k, "paint")
		for i in 5:
			var x := lerpf(fx0 + 0.15, fx1 - 0.15, i / 4.0)
			P.blob(puffs, Vector3(x, fy0 - 0.2, -ZI + 0.12), Vector3(0.2 + 0.04 * (i % 2), 0.13, 0.11), Color(0.98, 0.98, 0.97), 0.05, x * 4.0, Color(1, 1, 1), 6)
		CS.torus(K.s(k, "gilt"), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(65.0)), Vector3(mid, fy1 + 0.48, -ZI + 0.2)), 0.18, 0.016, Color("#d8b65e"), 24, 6)


# The counter's face: the look's emblem in its middle (a winged halo, a pair of horns, a power symbol).
static func _counter(k: Dictionary, look: int, c: Dictionary, CS) -> void:
	var mid: float = (COUNTER[0] + COUNTER[1]) * 0.5
	var zf: float = COUNTER[3]
	var at := Vector3(mid, 0.6, zf)
	match look:
		0:
			CS.torus(K.s(k, "gilt"), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at + Vector3(0, 0, 0.012)), 0.13, 0.013, Color("#d8b65e"), 24, 6)
			var HS = load("res://scripts/house_shop.gd")
			for sx: float in [-1.0, 1.0]:
				HS._wing(load("res://scripts/demon_den.gd")._st(k, "wings"), at + Vector3(sx * 0.15, -0.12, 0.02), sx, 0.45, Vector3.RIGHT, Vector3.UP, Vector3.BACK, Color(0.97, 0.96, 0.93), false, false)
		1:
			for sx: float in [-1.0, 1.0]:
				CS.horn(K.s(k, "gloss"), at + Vector3(sx * 0.1, -0.08, 0.005), Vector3(sx * 0.6, 1.0, 0.3), Vector3(-sx, 0.3, 0.0), 0.32, 0.045, Color("#d9cdb5"), Color("#2a1a16"))
		_:
			CS.power_icon(K.s(k, "cs_led"), Transform3D(Basis(), at + Vector3(0, -0.06, 0.0015)), 0.12, Color(c["accent"], 1.0))


# The repair bench: an anti-static mat in its top with a ground lead, pegboard holes, a light bar under the shelf.
static func _bench(k: Dictionary, look: int, c: Dictionary, _CS) -> void:
	var bx: float = BENCH[0]
	var bz0: float = BENCH[1]
	var bz1: float = BENCH[2]
	var bt: float = BENCH[3]
	var mat: Color = [Color("#7fb1d8"), Color("#7a1f17"), Color("#3f6e8e"), Color("#4b7a5e")][look]
	P.hbox(K.s(k, "paint"), Vector3((bx + XI) * 0.5 + 0.03, bt + 0.0025, (bz0 + bz1) * 0.5), Vector3(XI - bx - 0.12, 0.005, bz1 - bz0 - 0.2), mat)
	P.hbox(K.s(k, "brass"), Vector3(XI - 0.1, bt + 0.007, bz0 + 0.18), Vector3(0.03, 0.006, 0.03), Color(0.8, 0.7, 0.4))
	DK.tube(K.s(k, "iron"), [Vector3(XI - 0.1, bt + 0.01, bz0 + 0.18), Vector3(XI - 0.04, bt + 0.012, bz0 + 0.2), Vector3(XI - 0.02, bt - 0.2, bz0 + 0.22)], 0.004, Color(0.15, 0.4, 0.2), 6)
	# pegboard holes: dark dots a hair proud of its face (the board is the bench's back panel, build())
	var dots := K.s(k, "paint")
	var hole := Color(0.18, 0.18, 0.19)
	var fx := XI - 0.025 - 0.0012
	var z := bz0 + 0.16
	while z < bz1 - 0.12:
		var y := 1.24
		while y < 2.1:
			CP._quad(dots, Vector3(fx, y - 0.007, z - 0.007), Vector3(fx, y - 0.007, z + 0.007), Vector3(fx, y + 0.007, z + 0.007), Vector3(fx, y + 0.007, z - 0.007), hole, Vector3.LEFT)
			y += 0.1
		z += 0.1
	# the light bar under the shelf, and the shelf's brackets
	P.hbox(K.s(k, "steel"), Vector3(XI - 0.16, 2.28, (bz0 + bz1) * 0.5), Vector3(0.06, 0.03, bz1 - bz0 - 0.4), Color(0.6, 0.62, 0.64))
	P.hbox(K.s(k, "cs_led"), Vector3(XI - 0.16, 2.264, (bz0 + bz1) * 0.5), Vector3(0.04, 0.003, bz1 - bz0 - 0.44), Color(0.95, 0.95, 0.9, 1.0))
	for bz: float in [bz0 + 0.2, bz1 - 0.2]:
		P.hbox(K.s(k, "iron"), Vector3(XI - 0.13, 2.25, bz), Vector3(0.22, 0.09, 0.012), Color(0.2, 0.2, 0.21))


# The trophy shelf: brackets, a warm light under each shelf, the plaque over it.
static func _trophy(k: Dictionary, look: int, c: Dictionary, CS) -> void:
	var z0: float = TROPHY[0]
	var z1: float = TROPHY[1]
	var metal := "gilt" if look == 0 else ("iron" if look == 1 else "brass")
	var mc := Color("#d8b65e") if look == 0 else (Color(0.16, 0.15, 0.14) if look == 1 else Color(0.78, 0.66, 0.4))
	for sy: float in TROPHY[2]:
		for bz: float in [z0 + 0.2, z1 - 0.2]:
			P.hbox(K.s(k, metal), Vector3(XI - 0.16, sy - 0.07, bz), Vector3(0.24, 0.07, 0.014), mc)
		P.hbox(K.s(k, "cs_led"), Vector3(XI - 0.1, sy - 0.0365, (z0 + z1) * 0.5), Vector3(0.03, 0.003, z1 - z0 - 0.3), Color(1.0, 0.9, 0.72, 1.0))
	var pl := Vector3(XI - 0.03 - 0.012, 2.77, (z0 + z1) * 0.5)
	var bas := Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT)   # (facing into the room, -x)
	P.hbox(K.s(k, metal), pl, Vector3(1.5, 0.24, 0.024), mc, bas)
	CS.text(K.s(k, "gloss"), TROPHY_TITLE[look], Transform3D(bas, pl + Vector3(-0.0125, -0.05, 0)), 0.1, 1.38,
			Color(0.12, 0.1, 0.08) if look != 1 else Color("#d8431f"))
	if look == 1:   # (a little pitchfork crest over "Hall of Gloat")
		CS.horn(K.s(k, "gloss"), pl + Vector3(-0.02, 0.12, -0.12), Vector3(0, 1, -0.3), Vector3(0, 0, -1), 0.14, 0.02, Color("#d9cdb5"), Color("#2a1a16"))
		CS.horn(K.s(k, "gloss"), pl + Vector3(-0.02, 0.12, 0.12), Vector3(0, 1, 0.3), Vector3(0, 0, 1), 0.14, 0.02, Color("#d9cdb5"), Color("#2a1a16"))


# The sandbox: a glass case (a brass-edged base, four panes, a lid) holding a tiny timber sandbox with sand heaped in
# it, a rubber duck on the sand and a little spade stuck in; a plaque on the pedestal facing into the shop.
static func _sandbox(k: Dictionary, look: int, c: Dictionary, CS) -> void:
	var pc := PEDESTAL
	var y0 := 1.0
	var hw := 0.25
	var hd := 0.19
	var ht := 0.36
	var brass := K.s(k, "brass")
	var bc := Color(0.82, 0.68, 0.38) if look != 1 else Color(0.3, 0.27, 0.25)
	P.hbox(brass, Vector3(pc.x, y0 + 0.02, pc.z), Vector3(hw * 2.0 + 0.02, 0.04, hd * 2.0 + 0.02), bc)
	P.hbox(brass, Vector3(pc.x, y0 + ht + 0.01, pc.z), Vector3(hw * 2.0 + 0.02, 0.02, hd * 2.0 + 0.02), bc)
	for cx: float in [-1.0, 1.0]:
		for cz: float in [-1.0, 1.0]:
			P.hbox(brass, Vector3(pc.x + cx * hw, y0 + 0.04 + (ht - 0.04) * 0.5, pc.z + cz * hd), Vector3(0.014, ht - 0.04, 0.014), bc)
	for e: float in [-1.0, 1.0]:   # (clear show glass: Dec 23)
		DG.slab(k, Vector3(pc.x, y0 + 0.04 + (ht - 0.04) * 0.5, pc.z + hd * e), Vector3(hw * 2.0 - 0.014, ht - 0.042, 0.0))
		DG.slab(k, Vector3(pc.x + hw * e, y0 + 0.04 + (ht - 0.04) * 0.5, pc.z), Vector3(0.0, ht - 0.042, hd * 2.0 - 0.014))
	# the little sandbox, the duck and the spade in it (made again, finer, in the same place: display_curios.gd, Dec 23)
	DC.duck_sandbox(DC.tool(k), Transform3D(Basis(), Vector3(pc.x, y0 + 0.04, pc.z)))
	# the plaque on the pedestal's room side (-z)
	var pl := Vector3(pc.x, 0.68, pc.z - 0.23 - 0.006)
	var bas := Basis(Vector3.LEFT, Vector3.UP, Vector3.FORWARD)
	P.hbox(brass, pl, Vector3(0.46, 0.16, 0.012), bc, bas)
	var ink := Color(0.12, 0.1, 0.08) if look != 1 else Color("#d8431f")
	CS.text(K.s(k, "gloss"), "THE SANDBOX", Transform3D(bas, pl + Vector3(0, 0.005, -0.0065)), 0.05, 0.4, ink)
	CS.text(K.s(k, "gloss"), "TRY IT HERE FIRST", Transform3D(bas, pl + Vector3(0, -0.045, -0.0065)), 0.03, 0.4, ink)


# Pendant ring lamps: a rod from the ceiling, a metal ring, a glowing ring inside it (steady, under the threshold).
static func _lamps(k: Dictionary, look: int, c: Dictionary, CS) -> void:
	var metal: String = ["gilt", "iron", "iron", "brass"][look]
	var mc: Color = [Color("#d8b65e"), Color(0.14, 0.13, 0.12), Color(0.12, 0.12, 0.13), Color(0.78, 0.66, 0.4)][look]
	var glow: Color = [Color(1.0, 0.97, 0.88, 1.0), Color(0.95, 0.42, 0.16, 1.0), Color(0.93, 0.95, 1.0, 1.0), Color(1.0, 0.9, 0.72, 1.0)][look]
	for at: Vector3 in [Vector3(-2.0, 3.2, 0.9), Vector3(2.0, 3.2, 0.6), Vector3(-0.2, 3.2, -1.2), Vector3(2.4, 3.2, -2.5)]:
		DK.tube(K.s(k, "iron"), [at + Vector3(0, 0.02, 0), Vector3(at.x, CEIL + 0.01, at.z)], 0.008, mc.darkened(0.2), 6)
		for sx: float in [-1.0, 1.0]:
			DK.tube(K.s(k, "iron"), [at + Vector3(sx * 0.33, 0.01, 0), at + Vector3(0, 0.02, 0)], 0.004, mc.darkened(0.2), 4)
		CS.torus(K.s(k, metal), Transform3D(Basis(), at), 0.34, 0.025, mc, 28, 6)
		CS.torus(K.s(k, "cs_led"), Transform3D(Basis(), at + Vector3(0, -0.026, 0)), 0.34, 0.009, glow, 28, 5)


# A poster on a wall: a board (the look's colours), a border, a picture over the lines of lettering.
static func _poster(k: Dictionary, look: int, c: Dictionary, CS, ps: Array) -> void:
	var side: String = ps[0]
	var u: float = ps[1]
	var yc: float = ps[2]
	var w: float = ps[3]
	var h: float = ps[4]
	var lines: Array = ps[5]
	var pic: String = ps[6]
	var n: Vector3
	var at: Vector3
	match side:
		"left":
			n = Vector3.RIGHT
			at = Vector3(-WALL_X, yc, u)
		"right":
			n = Vector3.LEFT
			at = Vector3(WALL_X, yc, u)
		"back":
			n = Vector3.BACK
			at = Vector3(u, yc, -WALL_Z)
		_:
			n = Vector3.FORWARD
			at = Vector3(u, yc, WALL_Z)
	var right := Vector3.UP.cross(n).normalized()
	var bas := Basis(right, Vector3.UP, n)
	var bg: Color = [Color("#eaf3fb"), Color("#1d1615"), Color("#f2f2ef"), Color("#f2f2ef")][look]
	var ink: Color = [Color("#2c4a6e"), Color("#e2552a"), Color("#1f3044"), Color("#1f3044")][look]
	var band: Color = c["accent"]
	var paint := K.s(k, "paint")
	# the board 4 mm off the wall, a border band behind it a little bigger, a stripe across the top
	P.hbox(paint, at + n * 0.004, Vector3(w + 0.03, h + 0.03, 0.006), band, bas)
	P.hbox(paint, at + n * 0.009, Vector3(w, h, 0.006), bg, bas)
	P.hbox(paint, at + n * 0.0135 + Vector3.UP * (h * 0.5 - 0.05), Vector3(w - 0.06, 0.03, 0.002), band, bas)
	var face := at + n * 0.0148
	var gloss := K.s(k, "gloss")
	var pic_y := yc + h * 0.5 - 0.22
	match pic:
		"halo":
			CS.torus(K.s(k, "gilt"), Transform3D(Basis(right, n, right.cross(n)), Vector3(face.x, pic_y, face.z) + n * 0.006), 0.09, 0.012, Color("#d8b65e"), 20, 5)
		"horns":
			for sx: float in [-1.0, 1.0]:
				CS.horn(gloss, Vector3(face.x, pic_y - 0.06, face.z) + right * sx * 0.06 + n * 0.004, right * sx * 0.5 + Vector3.UP, -right * sx, 0.14, 0.022, Color("#e2552a"), Color("#5a1810"))
		"power":
			CS.power_icon(K.s(k, "cs_led") if look != 0 else gloss, Transform3D(bas, Vector3(face.x, pic_y, face.z) + n * 0.0005), 0.07, Color(ink, 1.0))
		"duck":
			P.blob(K.s(k, "paint"), Vector3(face.x, pic_y - 0.05, face.z) + n * 0.002, Vector3(0.06, 0.035, 0.012), Color(1.0, 0.82, 0.12), 0.0, 0.0, Color(1.0, 0.82, 0.12), 6)
			P.blob(K.s(k, "paint"), Vector3(face.x, pic_y + 0.01, face.z) + right * 0.04 + n * 0.002, Vector3(0.03, 0.03, 0.012), Color(1.0, 0.82, 0.12), 0.0, 0.0, Color(1.0, 0.82, 0.12), 6)
		"pad":   # a game pad drawn flat: a body, two grips, a cross and four buttons
			var pc := Vector3(face.x, pic_y, face.z) + n * 0.0005
			var pcol := ink
			for q: Array in [[Vector2(0, 0), Vector2(0.2, 0.07)], [Vector2(-0.075, -0.045), Vector2(0.06, 0.06)], [Vector2(0.075, -0.045), Vector2(0.06, 0.06)]]:
				var qc: Vector2 = q[0]
				var qs: Vector2 = q[1]
				_flat(gloss, pc, right, qc, qs, pcol, n)
			_flat(gloss, pc + n * 0.0006, right, Vector2(-0.06, 0.0), Vector2(0.045, 0.012), bg, n)
			_flat(gloss, pc + n * 0.0006, right, Vector2(-0.06, 0.0), Vector2(0.012, 0.045), bg, n)
			for bq: Vector2 in [Vector2(0.06, 0.016), Vector2(0.06, -0.016), Vector2(0.044, 0.0), Vector2(0.076, 0.0)]:
				_flat(gloss, pc + n * 0.0006, right, bq, Vector2(0.012, 0.012), band, n)
	# the lines, centred, under the picture
	var lh := 0.07 if lines.size() <= 3 else 0.055
	var gap := lh * 1.45
	var y := yc + h * 0.5 - (0.36 if pic != "none" else 0.16) - lh
	for ln: String in lines:
		CS.text(gloss, ln, Transform3D(bas, Vector3(face.x, y, face.z)), lh, w - 0.1, ink)
		y -= gap


# A flat rectangle on a face (for posters' pictures): centre pc + right * q.x + up * q.y, size s.
static func _flat(st: SurfaceTool, pc: Vector3, right: Vector3, q: Vector2, s: Vector2, col: Color, n: Vector3) -> void:
	var c := pc + right * q.x + Vector3.UP * q.y
	var a := right * s.x * 0.5
	var b := Vector3.UP * s.y * 0.5
	CP._quad(st, c - a - b, c + a - b, c + a + b, c - a + b, col, n)
