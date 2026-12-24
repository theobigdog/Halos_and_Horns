# The laundromat's inside (laundromat.gd is the building; its header says what it is). build() gives the machines
# and fittings their boxes (collision and the flicker check see them), dress() their fine work: portholes and their
# suds, control panels, coin boxes, the chairs, the clock, lamps, notices, scorches and cracks. Plan (x right, +z to
# the street; walls' inner faces at x +-4.25, z +-5.25, fixtures' backs 7.5 cm off them):
#   left wall    seven front-loading washers from the back corner; the change machine and the lost souls bin after
#                them; the escape casement by the front;
#   middle       an island of washers back to back (five a side) on a service chase, under a bare folding top;
#   right wall   six stacks of two dryers from the back corner under a lettered bulkhead; the bare folding counter;
#   front        gang seating of moulded plastic chairs under the shopfront, facing the machines;
#   back wall    the back door, the horned clock over it, notices.
# Every machine's door shows lm_suds (the look's colours, each machine its own phase); nothing is built on the tops.
extends RefCounted

const K = preload("res://scripts/house_kit.gd")
const MS = preload("res://scripts/music_store.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")
const DK = preload("res://scripts/door_kit.gd")
const F10 = preload("res://scripts/finish2_b10.gd")

const FLOOR := 0.15
const CEIL := 3.55
const XI := 4.175        # where a fixture's back stands (x)
const WALL_X := 4.215    # just off the linings' finished faces
const WALL_Z := 5.215
const PITCH := 0.82      # machine to machine
const WASH_W := 0.74
const WASH_D := 0.78
const WASH_TOP := 1.08
const LEFT_N := 7
const LEFT_Z0 := -4.38
const ISLE_N := 5
const ISLE_Z0 := -2.49
const ISLE_X := 0.79     # the island's fronts (x = +-)
const CHASE := 0.04
const DRY_N := 6
const DRY_Z0 := -4.38
const DRY_D := 0.8
const DRY_TOP := 1.97
const BULK_TOP := 2.42
const COUNTER := [3.475, 0.45, 3.45, 0.92]    # x front, z from, to, top
const CHANGE := [-3.725, 1.3, 1.9, 1.75]      # x front, z from, to, top
const BIN := [-3.6, 2.25, 2.95, 1.0]          # x front, z from, to, top
const SEATS := [-3.3, 0.6, 5]                 # first seat's x, pitch, count
const BEAM_Z := 4.6
const CLOCK := Vector3(0.0, 2.95, -5.215)
const LAMPS := [Vector3(-2.05, CEIL, -2.6), Vector3(-2.05, CEIL, 1.7), Vector3(2.1, CEIL, -2.6), Vector3(2.1, CEIL, 1.7)]

const NOTES := [
	[["NO DYEING", "(YOU'RE", "ALREADY DEAD)"], ["DRYERS RUN", "HOT. LIKE,", "REALLY HOT."], ["ATTENDANT", "ON DUTY", "FOREVER"]],
	[["NO TINTING", "NO DYEING", "NO PETS"], ["FLUFF &", "FOLD", "FAR OUT"], ["NO REFUNDS", "SINCE", "1666"]],
	[["THE NIGHT", "IS YOUNG.", "YOUR SOCKS", "ARE NOT."], ["NO LOITERING", "(EXCEPT", "ETERNALLY)"], ["SPIN.", "RINSE.", "REPEAT."]],
	[["CLEANLINESS", "IS NEXT TO", "GODLINESS"], ["PLEASE", "FOLD YOUR", "WINGS"], ["SOFTENER:", "BLESSED.", "OBVIOUSLY."]],
]
const BULK_WORDS := ["DRYERS  -  HOT AS HELL", "DRYERS", "DRYERS  -  25c A SPIN", "DRYERS  -  WARM AS HEAVEN"]
const CHANGE_WORDS := ["BILLS  -  SOULS  -  IOUs", "QUARTERS ONLY", "QUARTERS  -  TOKENS", "FOR THE BETTER"]
const BIN_WORDS := [["LOST SOULS", "UNCLAIMED AFTER 1000 YRS"], ["LOST SOULS", "& ODD SOCKS"], ["LOST SOULS", "NO QUESTIONS ASKED"],
		["LOST & FOUND", "(MOSTLY HALOS)"]]


static func LM() -> GDScript:
	return load("res://scripts/laundromat.gd")


static func CS() -> GDScript:
	return load("res://scripts/computer_shop.gd")


# The machine's paint: alternating in the 70s (harvest gold and avocado), else the look's own.
static func body_col(c: Dictionary, i: int) -> Color:
	return c["body2"] if i % 2 == 1 else c["body"]


# ---------------------------------------------------------------- the boxes

# The machines' and fittings' bodies: [corner, corner, colour, kind] ("solid": drawn in smooth enamel in the dressing
# and bumped into as a box; "kick": looks only, a plinth set back under a cabinet). Shared by build() and dress().
static func bodies(look: int, c: Dictionary) -> Array:
	var out := []
	for i in LEFT_N:   # the left row of washers
		var z := LEFT_Z0 + i * PITCH
		out.append([Vector3(-XI, FLOOR, z - WASH_W * 0.5), Vector3(-XI + WASH_D, WASH_TOP, z + WASH_W * 0.5), body_col(c, i), "solid"])
	# the island: a service chase, washers back to back on it (the folding top over them is build()'s)
	var iz0 := ISLE_Z0 - PITCH * 0.5
	var iz1 := ISLE_Z0 + (ISLE_N - 1) * PITCH + PITCH * 0.5
	out.append([Vector3(-CHASE, FLOOR, iz0), Vector3(CHASE, WASH_TOP - 0.002, iz1), c["panel"], "solid"])
	for sx: float in [-1.0, 1.0]:
		for i in ISLE_N:
			var z := ISLE_Z0 + i * PITCH
			var xa := CHASE * sx
			var xb := ISLE_X * sx
			out.append([Vector3(minf(xa, xb), FLOOR, z - WASH_W * 0.5), Vector3(maxf(xa, xb), WASH_TOP - 0.002, z + WASH_W * 0.5), body_col(c, i + (1 if sx > 0.0 else 0)), "solid"])
	for i in DRY_N:   # the dryers: one box a stack of two, a lettered bulkhead over them
		var z := DRY_Z0 + i * PITCH
		out.append([Vector3(XI - DRY_D, FLOOR, z - WASH_W * 0.5), Vector3(XI, DRY_TOP, z + WASH_W * 0.5), body_col(c, i), "solid"])
	var dz0 := DRY_Z0 - WASH_W * 0.5 - 0.02
	var dz1 := DRY_Z0 + (DRY_N - 1) * PITCH + WASH_W * 0.5 + 0.02
	out.append([Vector3(XI - DRY_D - 0.02, DRY_TOP + 0.012, dz0), Vector3(XI, BULK_TOP, dz1), c["fix"], "solid"])
	# the folding counter's cabinet and its kick (its bare top is build()'s)
	var cx: float = COUNTER[0]
	var cz0: float = COUNTER[1]
	var cz1: float = COUNTER[2]
	var ct: float = COUNTER[3]
	out.append([Vector3(cx + 0.04, FLOOR + 0.1, cz0 + 0.02), Vector3(XI, ct - 0.047, cz1 - 0.02), c["fix"], "solid"])
	out.append([Vector3(cx + 0.1, FLOOR + 0.002, cz0 + 0.06), Vector3(XI - 0.02, FLOOR + 0.098, cz1 - 0.06), Color(c["fix"]).darkened(0.4), "kick"])
	# the change machine, the lost souls bin and its lid
	out.append([Vector3(-XI, FLOOR, CHANGE[1]), Vector3(CHANGE[0], CHANGE[3], CHANGE[2]), Color(c["panel"]).lerp(Color(0.5, 0.5, 0.52), 0.35), "solid"])
	var bin_col: Color = c["accent"] if look != 3 else Color("#f3efe7")
	out.append([Vector3(-XI, FLOOR, BIN[1]), Vector3(BIN[0], BIN[3], BIN[2]), bin_col, "solid"])
	out.append([Vector3(-XI, float(BIN[3]) + 0.001, float(BIN[1]) - 0.03), Vector3(float(BIN[0]) + 0.03, float(BIN[3]) + 0.05, float(BIN[2]) + 0.03),
			(Color(c["accent"]) if look != 3 else Color("#c9a24a")).darkened(0.25), "solid"])
	return out


static func build(b, look: int, HB, c: Dictionary) -> void:
	for bd: Array in bodies(look, c):
		if bd[3] == "solid":
			b.solid(bd[0], bd[1])
	# the bare tops: the island's folding top, the folding counter's
	var iz0 := ISLE_Z0 - PITCH * 0.5
	var iz1 := ISLE_Z0 + (ISLE_N - 1) * PITCH + PITCH * 0.5
	b.ab(c["top_m"], Vector3(-ISLE_X - 0.07, WASH_TOP, iz0 - 0.06), Vector3(ISLE_X + 0.07, WASH_TOP + 0.045, iz1 + 0.06), c["top"])
	b.ab(c["top_m"], Vector3(COUNTER[0], float(COUNTER[3]) - 0.045, COUNTER[1]), Vector3(XI, COUNTER[3], COUNTER[2]), c["top"])
	# ---- what to bump into where the fine work is: seats, backs, the clock, the lamps
	var sx0: float = float(SEATS[0]) - 0.3
	var sx1: float = float(SEATS[0]) + float(SEATS[1]) * (int(SEATS[2]) - 1) + 0.3
	b.solid(Vector3(sx0, FLOOR, BEAM_Z - 0.26), Vector3(sx1, 0.47, BEAM_Z + 0.2))
	b.solid(Vector3(sx0, 0.47, BEAM_Z + 0.16), Vector3(sx1, 0.9, BEAM_Z + 0.27))
	b.solid(CLOCK + Vector3(-0.36, -0.36, 0.0), CLOCK + Vector3(0.36, 0.75, 0.08))
	for at: Vector3 in LAMPS:
		b.solid(at + Vector3(-0.17, -0.08, -0.66), at + Vector3(0.17, -0.002, 0.66))


# ---------------------------------------------------------------- the fine work

static func dress(k: Dictionary, look: int, c: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1666 + look
	for bd: Array in bodies(look, c):   # (the machines' and fittings' bodies: smooth enamel)
		var p0: Vector3 = bd[0]
		var p1: Vector3 = bd[1]
		P.hbox(K.s(k, "gloss" if bd[3] == "solid" else "paint"), (p0 + p1) * 0.5, p1 - p0, bd[2])
	var n := 0
	for i in LEFT_N:
		_washer(k, look, c, Vector3(-XI + WASH_D, FLOOR, LEFT_Z0 + i * PITCH), Vector3.RIGHT, i, rng.randf())
		n += 1
	for sx: float in [-1.0, 1.0]:
		for i in ISLE_N:
			_washer(k, look, c, Vector3(ISLE_X * sx, FLOOR, ISLE_Z0 + i * PITCH), Vector3.RIGHT * sx, i + (1 if sx > 0.0 else 0), rng.randf())
	for i in DRY_N:
		_dryer(k, look, c, Vector3(XI - DRY_D, FLOOR, DRY_Z0 + i * PITCH), Vector3.LEFT, i, rng.randf(), rng.randf())
	_bulkhead(k, look, c)
	_change(k, look, c)
	_bin(k, look, c)
	_seats(k, look, c)
	_clock(k, look, c)
	_lamps(k, look, c)
	var notes: Array = NOTES[look]
	_notice(k, c, Vector3(-WALL_X, 2.15, -3.1), Vector3.RIGHT, 0.7, 0.85, notes[0])
	_notice(k, c, Vector3(-2.45, 1.85, -WALL_Z), Vector3.BACK, 0.66, 0.85, notes[1])
	_notice(k, c, Vector3(WALL_X, 1.75, 2.1), Vector3.LEFT, 0.66, 0.85, notes[2])
	_marks(k, look, c, rng)
	if look == 2:
		_neon_strips(k, c)


# A front-loading washer: `f` the middle of its front face's foot, `n` out of it. A control panel along the top with a
# coin box, a dial and a display; a round door (a plate, the suds behind a domed glass, a chrome or gilt ring, a
# handle and a hinge), a kick plate.
static func _washer(k: Dictionary, look: int, c: Dictionary, f: Vector3, n: Vector3, i: int, phase: float) -> void:
	var r := Vector3.UP.cross(n).normalized()
	var bas := Basis(r, Vector3.UP, n)
	var gloss := K.s(k, "gloss")
	var steel := K.s(k, "steel")
	var body := body_col(c, i)
	var panel: Color = c["panel"]
	var pc := Vector3(f.x, WASH_TOP - 0.09, f.z)
	P.hbox(gloss, pc + n * 0.005, Vector3(WASH_W - 0.03, 0.15, 0.008), panel, bas)
	P.hbox(steel, pc + r * 0.22 + n * 0.008, Vector3(0.14, 0.11, 0.012), Color(0.7, 0.71, 0.72) if look != 3 else Color("#d8b65e"), bas)
	P.hbox(K.s(k, "paint"), pc + r * 0.22 + Vector3.UP * 0.02 + n * 0.0145, Vector3(0.012, 0.045, 0.002), Color(0.05, 0.05, 0.05), bas)
	P.hbox(K.s(k, "lm_glow"), pc - r * 0.2 + n * 0.0095, Vector3(0.1, 0.04, 0.002), c["display"], bas)
	var dial := Transform3D(Basis(r, n, r.cross(n)), pc - r * 0.03 + n * 0.008)
	P.into(gloss, dial, func(t: SurfaceTool) -> void:
		P.lathe(t, [[0.03, 0.0, Color(0.85, 0.85, 0.86)], [0.03, 0.02], [0.022, 0.03], [0.0, 0.03]], Vector3.ZERO, 14))
	_porthole(k, look, c, Vector3(f.x, 0.6, f.z), n, 0.2, phase, false, body)
	P.hbox(gloss, Vector3(f.x, FLOOR + 0.07, f.z) + n * 0.004, Vector3(WASH_W - 0.04, 0.1, 0.006), Color(body).darkened(0.35), bas)


# A round machine door: a plate in the body's colour, the suds (lm_suds) in it, a domed glass over them, the ring, a
# handle on the right and a hinge block on the left.
static func _porthole(k: Dictionary, look: int, c: Dictionary, pc: Vector3, n: Vector3, rr: float, phase: float, dryer: bool, body: Color) -> void:
	var r := Vector3.UP.cross(n).normalized()
	var bas := Basis(r, Vector3.UP, n)
	var up := Basis(r, n, r.cross(n))   # (a lathe's up out of the face)
	var plate := Color(body).lerp(Color(0.6, 0.6, 0.62), 0.25)
	P.into(K.s(k, "gloss"), Transform3D(up, pc), func(t: SurfaceTool) -> void:
		P.lathe(t, [[rr + 0.052, 0.001, plate], [rr + 0.052, 0.01], [rr + 0.048, 0.014], [rr - 0.03, 0.014]], Vector3.ZERO, 40))
	LM().uv_disc(CS().uv_st(k, "lm_suds"), pc + n * 0.016, n, rr - 0.01, 36, Color(float(c["suds"]) / 4.0, phase, 1.0 if dryer else 0.0, 1.0))
	P.into(K.s(k, "glass"), Transform3D(up, pc + n * 0.02), func(t: SurfaceTool) -> void:
		P.lathe(t, [[rr - 0.012, 0.0, Color.WHITE], [(rr - 0.012) * 0.6, 0.0118], [0.0, 0.016]], Vector3.ZERO, 36))
	CS().torus(K.s(k, c["ring_m"]), Transform3D(up, pc + n * 0.027), rr + 0.005, 0.024, c["ring"], 40, 8)
	P.hbox(K.s(k, "steel"), pc + r * (rr + 0.04) + n * 0.03, Vector3(0.035, 0.11, 0.03), c["ring"], bas)
	P.hbox(K.s(k, "steel"), pc - r * (rr + 0.045) + n * 0.02, Vector3(0.03, 0.09, 0.028), Color(c["ring"]).darkened(0.35), bas)


# A stack of two dryers: big doors, a coin strip over each, a seam between them.
static func _dryer(k: Dictionary, look: int, c: Dictionary, f: Vector3, n: Vector3, i: int, ph0: float, ph1: float) -> void:
	var r := Vector3.UP.cross(n).normalized()
	var bas := Basis(r, Vector3.UP, n)
	var body := body_col(c, i)
	var gloss := K.s(k, "gloss")
	for lv: Array in [[0.62, 0.985, ph0], [1.52, 1.89, ph1]]:
		_porthole(k, look, c, Vector3(f.x, lv[0], f.z), n, 0.24, lv[2], true, body)
		var sc := Vector3(f.x, lv[1], f.z)
		P.hbox(gloss, sc + n * 0.005, Vector3(WASH_W - 0.03, 0.1, 0.008), c["panel"], bas)
		P.hbox(K.s(k, "steel"), sc + r * 0.2 + n * 0.008, Vector3(0.16, 0.07, 0.012), Color(0.7, 0.71, 0.72) if look != 3 else Color("#d8b65e"), bas)
		P.hbox(K.s(k, "paint"), sc + r * 0.2 + n * 0.0145, Vector3(0.05, 0.01, 0.002), Color(0.05, 0.05, 0.05), bas)
		P.hbox(K.s(k, "lm_glow"), sc - r * 0.18 + n * 0.0095, Vector3(0.09, 0.035, 0.002), c["display"], bas)
	P.hbox(gloss, Vector3(f.x, 1.065, f.z) + n * 0.003, Vector3(WASH_W - 0.01, 0.014, 0.005), Color(body).darkened(0.4), bas)
	P.hbox(gloss, Vector3(f.x, FLOOR + 0.06, f.z) + n * 0.004, Vector3(WASH_W - 0.04, 0.08, 0.006), Color(body).darkened(0.35), bas)


# The bulkhead's words (and small horns either end in hell, a gilt line in heaven).
static func _bulkhead(k: Dictionary, look: int, c: Dictionary) -> void:
	var x := XI - DRY_D - 0.02 - 0.0045
	var z := DRY_Z0 + (DRY_N - 1) * PITCH * 0.5
	var bas := Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT)
	var st: SurfaceTool = K.s(k, ["gloss", "gloss", "lm_glow", "gilt"][look])
	CS().text(st, BULK_WORDS[look], Transform3D(bas, Vector3(x, 2.13, z)), 0.15, 4.4, c["ink"])
	if look == 0 or look == 2:
		for sz: float in [-1.0, 1.0]:
			CS().horn(K.s(k, "gloss"), Vector3(x + 0.05, BULK_TOP - 0.06, z + sz * 2.45), Vector3(-0.2, 1.0, sz * 0.5), Vector3(0.0, 0.3, -sz), 0.32, 0.045,
					Color("#d9cdb5") if look == 0 else Color("#ff4fa8"), Color("#2a1a16"))


# The change machine: a steel front, CHANGE in the look's ink, a bill slot, a display, two buttons, a coin cup.
static func _change(k: Dictionary, look: int, c: Dictionary) -> void:
	var x: float = CHANGE[0]
	var z: float = (float(CHANGE[1]) + float(CHANGE[2])) * 0.5
	var n := Vector3.RIGHT
	var r := Vector3.UP.cross(n).normalized()
	var bas := Basis(r, Vector3.UP, n)
	var steel := K.s(k, "steel")
	var face := Color(0.66, 0.67, 0.69) if look != 3 else Color("#efe8d8")
	P.hbox(steel, Vector3(x + 0.006, 1.1, z), Vector3(0.01, 1.1, 0.52), face)
	var tz := x + 0.0115
	CS().text(K.s(k, "gloss"), "CHANGE", Transform3D(bas, Vector3(tz, 1.52, z)), 0.07, 0.46, c["accent"] if look != 0 else Color("#b8321f"))
	CS().text(K.s(k, "gloss"), CHANGE_WORDS[look], Transform3D(bas, Vector3(tz, 1.45, z)), 0.026, 0.46, Color(0.12, 0.12, 0.13))
	P.hbox(K.s(k, "lm_glow"), Vector3(x + 0.0125, 1.33, z), Vector3(0.003, 0.05, 0.2), c["display"])
	P.hbox(K.s(k, "paint"), Vector3(x + 0.013, 1.2, z), Vector3(0.004, 0.025, 0.2), Color(0.04, 0.04, 0.04))
	for dz: float in [-0.07, 0.07]:
		P.hbox(K.s(k, "gloss"), Vector3(x + 0.02, 1.08, z + dz), Vector3(0.018, 0.045, 0.045), c["accent"])
	# the coin cup: a steel lip round a dark mouth
	P.hbox(steel, Vector3(x + 0.03, 0.72, z), Vector3(0.05, 0.02, 0.2), face.darkened(0.1))
	P.hbox(steel, Vector3(x + 0.03, 0.84, z), Vector3(0.05, 0.02, 0.2), face.darkened(0.1))
	for dz: float in [-0.09, 0.09]:
		P.hbox(steel, Vector3(x + 0.03, 0.78, z + dz), Vector3(0.05, 0.1, 0.02), face.darkened(0.1))
	P.hbox(K.s(k, "paint"), Vector3(x + 0.013, 0.78, z), Vector3(0.004, 0.1, 0.16), Color(0.03, 0.03, 0.03))


# The lost souls bin: its words, a drop slot, a little ghost (a halo in heaven).
static func _bin(k: Dictionary, look: int, c: Dictionary) -> void:
	var x: float = BIN[0]
	var z: float = (float(BIN[1]) + float(BIN[2])) * 0.5
	var n := Vector3.RIGHT
	var bas := Basis(Vector3.UP.cross(n).normalized(), Vector3.UP, n)
	var words: Array = BIN_WORDS[look]
	var ink := Color("#f2e6c4") if look != 3 else Color("#a57d28")
	CS().text(K.s(k, "gloss"), words[0], Transform3D(bas, Vector3(x + 0.0015, 0.64, z)), 0.075, 0.6, ink)
	CS().text(K.s(k, "gloss"), words[1], Transform3D(bas, Vector3(x + 0.0015, 0.56, z)), 0.03, 0.6, ink)
	P.hbox(K.s(k, "paint"), Vector3(x + 0.003, 0.9, z), Vector3(0.004, 0.035, 0.42), Color(0.03, 0.03, 0.03))
	var at := Vector3(x + 0.0018, 0.32, z)
	if look == 3:
		CS().torus(K.s(k, "gilt"), Transform3D(Basis(Vector3.BACK, PI * 0.5), at + Vector3(0.012, 0.0, 0.0)), 0.08, 0.01, Color("#d8b65e"), 20, 5)
		return
	# a ghost drawn flat: a round head, a body, a wavy hem; two eyes
	var g := K.s(k, "paint")
	var pts := []
	for j in 9:
		var a := PI * j / 8.0
		pts.append(Vector2(cos(a) * 0.07, 0.04 + sin(a) * 0.07))
	pts.append(Vector2(-0.07, -0.08))
	for j in 4:
		pts.append(Vector2(-0.07 + 0.035 * (j + 0.5), -0.06 if j % 2 == 0 else -0.1))
	pts.append(Vector2(0.07, -0.08))
	var white := Color(0.94, 0.94, 0.92)
	for j in pts.size():
		var p0: Vector2 = pts[j]
		var p1: Vector2 = pts[(j + 1) % pts.size()]
		CP._tri(g, at, at + bas.x * p0.x + Vector3.UP * p0.y, at + bas.x * p1.x + Vector3.UP * p1.y, white, n)
	for ex: float in [-0.025, 0.025]:
		P.hbox(K.s(k, "gloss"), at + bas.x * ex + Vector3.UP * 0.05 + n * 0.0015, Vector3(0.016, 0.026, 0.002), Color(0.05, 0.04, 0.04), bas)


# Gang seating: moulded seats and backs on a steel beam on two T-legs, facing the machines.
static func _seats(k: Dictionary, look: int, c: Dictionary) -> void:
	var gloss := K.s(k, "gloss")
	var steel := K.s(k, "steel")
	var chair: Color = c["chair"]
	var metal := Color(0.6, 0.61, 0.63) if look != 3 else Color("#d8b65e")
	var x0: float = float(SEATS[0]) - 0.3
	var x1: float = float(SEATS[0]) + float(SEATS[1]) * (int(SEATS[2]) - 1) + 0.3
	P.hbox(steel, Vector3((x0 + x1) * 0.5, 0.36, BEAM_Z), Vector3(x1 - x0, 0.05, 0.05), metal)
	for x: float in [x0 + 0.12, x1 - 0.12]:
		DK.tube(steel, [Vector3(x, FLOOR, BEAM_Z), Vector3(x, 0.36, BEAM_Z)], 0.022, metal, 10)
		P.hbox(steel, Vector3(x, FLOOR + 0.015, BEAM_Z), Vector3(0.05, 0.03, 0.46), metal)
	var tilt := Basis(Vector3.RIGHT, deg_to_rad(-12.0))
	for i in int(SEATS[2]):
		var x: float = float(SEATS[0]) + float(SEATS[1]) * i
		P.hbox(steel, Vector3(x, 0.405, BEAM_Z), Vector3(0.05, 0.04, 0.3), metal)
		P.hbox(gloss, Vector3(x, 0.445, BEAM_Z - 0.03), Vector3(0.47, 0.03, 0.42), chair)
		P.hbox(gloss, Vector3(x, 0.46, BEAM_Z - 0.235), Vector3(0.47, 0.035, 0.03), chair.darkened(0.06))
		P.hbox(steel, Vector3(x, 0.55, BEAM_Z + 0.17), Vector3(0.04, 0.2, 0.02), metal)
		P.hbox(gloss, Vector3(x, 0.71, BEAM_Z + 0.2), Vector3(0.47, 0.32, 0.03), chair, tilt)


# The horned clock over the back door (a halo over it in heaven): a case, a rim, a face with twelve marks, hands.
static func _clock(k: Dictionary, look: int, c: Dictionary) -> void:
	var at := CLOCK
	var up := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN)   # (a lathe's up out of the back wall)
	var case_col: Color = c["panel"] if look != 3 else Color("#f3efe7")
	P.into(K.s(k, "gloss"), Transform3D(up, at), func(t: SurfaceTool) -> void:
		P.lathe(t, [[0.31, 0.002, case_col], [0.31, 0.05], [0.0, 0.05]], Vector3.ZERO, 32))
	P.into(K.s(k, "paint"), Transform3D(up, at), func(t: SurfaceTool) -> void:
		P.lathe(t, [[0.275, 0.054, c["face"]], [0.0, 0.054]], Vector3.ZERO, 32))
	CS().torus(K.s(k, c["ring_m"] if look == 3 else "gloss"), Transform3D(up, at + Vector3(0, 0, 0.05)), 0.29, 0.022, c["ring"] if look == 3 else Color(case_col).darkened(0.3), 32, 6)
	var mark: Color = Color(c["face"]).darkened(0.7) if look != 2 else Color("#2de0d0")
	var gloss := K.s(k, "gloss")
	for i in 12:
		var a := TAU * i / 12.0
		var d := Vector3(sin(a), cos(a), 0.0)
		P.hbox(gloss, at + d * 0.235 + Vector3(0, 0, 0.056), Vector3(0.012, 0.045 if i % 3 == 0 else 0.025, 0.003), mark, Basis(Vector3.BACK, -a))
	for h: Array in [[deg_to_rad(-120.0 + 360.0 * 0.0), 0.15, 0.016], [deg_to_rad(40.0), 0.22, 0.01]]:
		var a: float = h[0]
		var d := Vector3(sin(a), cos(a), 0.0)
		P.hbox(gloss, at + d * float(h[1]) * 0.42 + Vector3(0, 0, 0.06 + float(h[2]) * 0.1), Vector3(h[2], float(h[1]), 0.003), c["hands"], Basis(Vector3.BACK, -a))
	P.into(gloss, Transform3D(up, at), func(t: SurfaceTool) -> void:
		P.lathe(t, [[0.018, 0.054, c["hands"]], [0.018, 0.066], [0.0, 0.066]], Vector3.ZERO, 10))
	if look == 3:
		CS().torus(K.s(k, "gilt"), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-20.0)), at + Vector3(0, 0.45, 0.12)), 0.2, 0.018, Color("#d8b65e"), 24, 6)
		return
	var tip: Color = [Color("#d9cdb5"), Color("#e8d9b0"), Color("#ff4fa8")][look]
	for sx: float in [-1.0, 1.0]:
		CS().horn(K.s(k, "gloss"), at + Vector3(sx * 0.2, 0.2, 0.025), Vector3(sx * 0.55, 1.0, 0.05), Vector3(-sx, 0.25, 0.0), 0.42, 0.06, tip, Color("#2a1a16"))


# Fluorescent fittings on the ceiling: a housing and its diffuser (lm_glow, steady); in hell one tube is dead.
static func _lamps(k: Dictionary, look: int, c: Dictionary) -> void:
	var house := Color(0.9, 0.9, 0.88) if look != 2 else Color(0.12, 0.11, 0.14)
	for i in LAMPS.size():
		var at: Vector3 = LAMPS[i]
		P.hbox(K.s(k, "paint"), at + Vector3(0, -0.037, 0), Vector3(0.32, 0.07, 1.3), house)
		var glow: Color = c["glow"]
		if look == 2:
			glow = [Color(1.0, 0.45, 0.75), Color(0.35, 0.95, 0.9)][i % 2]
		if look == 0 and i == 2:
			glow = Color(0.28, 0.24, 0.22)
		P.hbox(K.s(k, "lm_glow"), at + Vector3(0, -0.078, 0), Vector3(0.26, 0.012, 1.22), glow)


# A notice on a wall: a border, a board, a band across the top, centred lines.
static func _notice(k: Dictionary, c: Dictionary, at: Vector3, n: Vector3, w: float, h: float, lines: Array) -> void:
	var right := Vector3.UP.cross(n).normalized()
	var bas := Basis(right, Vector3.UP, n)
	var paint := K.s(k, "paint")
	var band: Color = c["accent"]
	P.hbox(paint, at + n * 0.004, Vector3(w + 0.03, h + 0.03, 0.006), band, bas)
	P.hbox(paint, at + n * 0.009, Vector3(w, h, 0.006), c["note_bg"], bas)
	P.hbox(paint, at + n * 0.0135 + Vector3.UP * (h * 0.5 - 0.06), Vector3(w - 0.06, 0.03, 0.002), band, bas)
	var lh := 0.07 if lines.size() <= 3 else 0.058
	var y := at.y + h * 0.5 - 0.18 - lh
	for ln: String in lines:
		CS().text(K.s(k, "gloss"), ln, Transform3D(bas, Vector3(at.x, y, at.z) + n * 0.0125), lh, w - 0.1, c["note_ink"])
		y -= lh * 1.5


# Scorches and cracks inside: the tiles cracked here and there, soot round the dryers, by the change machine and on the
# back wall. Places from the look's own fixed-seed RNG (the same on every screen).
static func _marks(k: Dictionary, look: int, c: Dictionary, rng: RandomNumberGenerator) -> void:
	var s: float = c["scorch"]
	var cr: float = c["cracks"]
	var y := FLOOR + 0.002
	if cr > 0.0:
		for p: Vector3 in [Vector3(-2.1, 0, -1.2), Vector3(2.2, 0, -3.6), Vector3(-1.9, 0, 3.0), Vector3(1.9, 0, 3.9), Vector3(-2.5, 0, -4.4), Vector3(2.0, 0, 0.6)]:
			LM().decal(k, Vector3(p.x, y, p.z), Vector3.UP, Vector2(1.4, 1.4), 1, rng.randf(), 0.85 * cr, rng.randf() * TAU)
		LM().decal(k, Vector3(-WALL_X - 0.002, 2.4, 1.0), Vector3.RIGHT, Vector2(1.0, 1.2), 1, rng.randf(), 0.7 * cr)
	if s > 0.0:
		for i in DRY_N:
			if i % 2 == 0 or look == 0:
				LM().decal(k, Vector3(XI - DRY_D - 0.55, y + 0.001, DRY_Z0 + i * PITCH), Vector3.UP, Vector2(0.9, 0.9), 0, rng.randf(), 0.6 * s, rng.randf() * TAU)
		LM().decal(k, Vector3(-3.3, y + 0.001, 1.6), Vector3.UP, Vector2(0.8, 0.8), 0, rng.randf(), 0.5 * s)
		LM().decal(k, Vector3(2.4, 2.2, -WALL_Z - 0.002), Vector3.BACK, Vector2(1.2, 1.5), 0, rng.randf(), 0.55 * s)
		LM().decal(k, Vector3(-WALL_X - 0.002, 2.6, -1.4), Vector3.RIGHT, Vector2(1.0, 0.9), 0, rng.randf(), 0.5 * s)
		LM().decal(k, Vector3(0.0, CEIL - 0.002, -0.8), Vector3.DOWN, Vector2(1.6, 1.6), 0, rng.randf(), 0.45 * s)


# Neon night: pink strips under the island top's edges, a teal line along the top of the side walls (steady).
static func _neon_strips(k: Dictionary, c: Dictionary) -> void:
	var glow := K.s(k, "lm_glow")
	var iz0 := ISLE_Z0 - PITCH * 0.5 - 0.06
	var iz1 := ISLE_Z0 + (ISLE_N - 1) * PITCH + PITCH * 0.5 + 0.06
	for sx: float in [-1.0, 1.0]:
		P.hbox(glow, Vector3(sx * (ISLE_X + 0.05), WASH_TOP - 0.012, (iz0 + iz1) * 0.5), Vector3(0.012, 0.016, iz1 - iz0 - 0.1), c["ink"])
		P.hbox(glow, Vector3(sx * (WALL_X - 0.008), CEIL - 0.16, 0.0), Vector3(0.012, 0.02, 10.2), c["border"])
