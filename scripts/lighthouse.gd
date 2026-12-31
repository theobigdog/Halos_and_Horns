# The Lighthouse of the Faithful (hollow_buildings.gd kind "lighthouse"; Ted, Dec 13: more holy and unholy buildings
# for map-making; his list: "lighthouse of the faithful"). A tapering round tower of white stone with gold bands on a
# rocky plinth, CLIMBABLE from the keeper's door to the gallery round the lantern.
#
#   the plinth   a rubble drum 3.75 m across the middle, ringed with boulders, its top a paved terrace at PL; five
#                steps up its front (an invisible ramp along their nosings is what you walk on)
#   the tower    round, 12 m from the terrace to the gallery (GAL), its outside tapering from R_B to R_T, its inside a
#                plain dressed-stone shaft R_IN across (so the walls are ~0.95 m thick at the foot and ~0.45 at the top);
#                a dressed base course, three gilt bands (BANDS), a corbel table under the gallery
#   the door     the keeper's door (DoorKit, oak, propped open inward) at the front in a stone portal with a pediment
#                and a gilt ring; the passage through the wall is straight-sided
#   the windows  six, up the stair (WIN_PHI: where the stair is under each), narrow outside and splayed inside, a
#                dressed sill and lintel with a gilt keystone; open (no glass): a crouched demon gets out of any of them
#   the stair    a spiral round a central column: 66 stone treads (20 degrees each, 3.67 turns), a smooth soffit under
#                them; an invisible helical ramp along their nosings is what you walk on (22-47 degrees from the wall to
#                the column: under the player's 50-degree floor limit). Walk tested with both capsules, up and down.
#   the top      the stair comes up through the gallery floor (the well's low edge has a stone parapet); the lantern is
#                a twelve-sided glass room (a low stone wall, gilt or iron posts, panes, a cornice, a dome, a ball, a
#                spire and a halo) with an open doorway onto the gallery: a stone deck on corbels with a railing
#   the light    the column goes on up as the lens's pedestal; the lens (eight bullseye panels) and two soft beams turn
#                together in their shaders (one turn in ~14 s: each beam passes a spot every 14 s); the beams fade out
#                along their length and toward their edges (seen end-on they are faint, so no flash when one sweeps over
#                you), unshaded, premultiplied, under the glow threshold. One OmniLight in the lens (no specular, no
#                fog, no shadows). Nothing pulses.
#
# Looks: 0 white and gold; 1 red and white bands (painted); 2 weathered grey stone, bronze and verdigris; 3 the night
# watch (white and gold, the lantern's panes and the halo lit, the beams stronger). build() is the same for all four.
# Everything round is drawn on one list of angles (angles(): every 5 degrees plus each opening's edges), so walls,
# floors, the deck and the terrace meet corner to corner. Drawn in dress() (looks only, no_collide); build() gives
# every solid its own box, cylinder or hull, and draws nothing.
extends RefCounted

const RV = preload("res://scripts/refined_village_a.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")
const DK = preload("res://scripts/door_kit.gd")
const K = preload("res://scripts/house_kit.gd")
const B13 = preload("res://scripts/finish2_b13.gd")   # (the newel, the lamp room's posts, the lens and its stand)

const LOOKS := ["Lighthouse of the Faithful (white and gold)", "Lighthouse of the Faithful (red and white)",
	"Lighthouse of the Faithful (weathered grey)", "Lighthouse of the Faithful (night watch)"]

const PL := 0.9              # the terrace, the tower's floor and its door sill
const GAL := 12.9            # the gallery and lantern floor (the deck's top)
const R_IN := 1.6            # the shaft inside
const R_B := 2.55            # the outside at the foot...
const R_T := 2.05            # ...and at the gallery
const DECK_T := 0.25
const DECK_R := 3.15
const COL_R := 0.28          # the stair's central column
const TER_R := 3.75          # the plinth drum / terrace
const SEAM := PI * 1.5       # where the stone courses' joints start round (the back)
# the stair: N_ST treads of STEP_A from PHI0 (the first riser), RISE each
const STEP_A := PI / 9.0
const PHI0 := PI * 2.0 / 3.0
const N_ST := 66
const RISE := (GAL - PL) / N_ST
const SOFFIT := 0.36         # the soffit below the nosing line
const OPEN0 := PI * 7.0 / 12.0   # the stairwell in the gallery floor runs from here (105 degrees) round to 360
# windows: where the stair is under each (degrees along the helix from 0), outside half width, inside half width, height
const WIN_PHI := [250.0, 480.0, 630.0, 750.0, 930.0, 1080.0]
const WIN_HO := 0.31
const WIN_HI := 0.475
const WIN_H := 1.0
const WIN_SILL := 0.6        # over the tread under it (0.42 over the ramp)
const DOOR_PHI := PI * 0.5   # the front (+z)
const DOOR_HW := 0.55
const DOOR_H := 2.3
const DOOR_R := 2.35         # the door frame's middle (radius)
const BANDS := [[4.25, 4.5], [8.32, 8.55], [11.55, 11.75]]
# the lantern: twelve sides (side s faces s * 30 degrees), apothems of its stone wall's faces, the panes'
const LAN_AO := 1.95
const LAN_AI := 1.83
const LAN_AM := 1.89
const LAN_PARA := 0.85
const LAN_TOP := 2.85        # (over GAL) the cornice's underside
const GDOOR_SIDE := 2        # the gallery doorway (60 degrees)
const GDOOR_H := 2.1
const RAIL_R := 3.05
const LENS_Y := 1.75         # (over GAL) the lens's middle
const SPEED := 0.45          # the lens and beams, radians a second (one turn in 14 s)


static func looks() -> Array:
	return LOOKS


static func pal(look: int) -> Dictionary:
	var gold := Color(1.0, 0.8, 0.4)
	match look:
		1:
			return {"wall": Color(0.95, 0.94, 0.91), "wall2": Color(0.74, 0.13, 0.11), "painted": true, "inner": Color(0.95, 0.94, 0.9),
				"dress": Color(0.9, 0.89, 0.86), "floor": Color(0.76, 0.74, 0.7), "tread": Color(0.8, 0.78, 0.73), "gold": gold,
				"dome": "paint", "dome_col": Color(0.66, 0.12, 0.1), "rail": "paint", "rail_col": Color(0.93, 0.93, 0.9),
				"post": "iron", "post_col": Color(0.12, 0.12, 0.12), "rock": Color(0.36, 0.34, 0.31), "lichen": Color(0.58, 0.58, 0.47),
				"ter": Color(0.72, 0.7, 0.65), "drum": Color(0.5, 0.48, 0.45), "door": Color(0.2, 0.26, 0.36, 0.4),
				"door_frame": Color(0.9, 0.9, 0.88, 0.4), "beam": 0.09, "lamp": 1.0, "lit": false}
		2:
			return {"wall": Color(0.57, 0.57, 0.55), "wall2": Color(0.57, 0.57, 0.55), "painted": false, "inner": Color(0.78, 0.77, 0.74),
				"dress": Color(0.63, 0.62, 0.59), "floor": Color(0.55, 0.54, 0.52), "tread": Color(0.6, 0.59, 0.56), "gold": Color(0.62, 0.48, 0.3),
				"dome": "paint", "dome_col": Color(0.38, 0.56, 0.5), "rail": "iron", "rail_col": Color(0.15, 0.145, 0.14),
				"post": "iron", "post_col": Color(0.15, 0.145, 0.14), "rock": Color(0.33, 0.33, 0.32), "lichen": Color(0.5, 0.52, 0.42),
				"ter": Color(0.52, 0.51, 0.49), "drum": Color(0.42, 0.41, 0.4), "door": Color(0.3, 0.27, 0.24, 0.4),
				"door_frame": Color(0.24, 0.22, 0.2, 0.4), "beam": 0.08, "lamp": 0.9, "lit": false}
		3:
			return {"wall": Color(0.9, 0.91, 0.92), "wall2": Color(0.9, 0.91, 0.92), "painted": false, "inner": Color(0.93, 0.93, 0.92),
				"dress": Color(0.85, 0.85, 0.84), "floor": Color(0.76, 0.76, 0.75), "tread": Color(0.8, 0.8, 0.79), "gold": gold,
				"dome": "gilt", "dome_col": gold, "rail": "gilt", "rail_col": gold, "post": "gilt", "post_col": gold,
				"rock": Color(0.34, 0.33, 0.32), "lichen": Color(0.55, 0.56, 0.5), "ter": Color(0.72, 0.72, 0.7), "drum": Color(0.5, 0.5, 0.49),
				"door": Color(0.31, 0.23, 0.16, 0.4), "door_frame": Color(0.25, 0.18, 0.12, 0.4), "beam": 0.22, "lamp": 1.7, "lit": true}
	return {"wall": Color(0.93, 0.92, 0.88), "wall2": Color(0.93, 0.92, 0.88), "painted": false, "inner": Color(0.95, 0.94, 0.9),
		"dress": Color(0.87, 0.85, 0.8), "floor": Color(0.78, 0.76, 0.71), "tread": Color(0.82, 0.8, 0.75), "gold": gold,
		"dome": "gilt", "dome_col": gold, "rail": "gilt", "rail_col": gold, "post": "gilt", "post_col": gold,
		"rock": Color(0.37, 0.35, 0.32), "lichen": Color(0.6, 0.6, 0.48), "ter": Color(0.74, 0.72, 0.66), "drum": Color(0.55, 0.53, 0.5),
		"door": Color(0.31, 0.23, 0.16, 0.4), "door_frame": Color(0.25, 0.18, 0.12, 0.4), "beam": 0.09, "lamp": 1.0, "lit": false}


# ---------------------------------------------------------------- the lines everything is drawn and built from

static func r_out(y: float) -> float:
	return lerpf(R_B, R_T, clampf((y - PL) / (GAL - PL), 0.0, 1.0))


static func _p(r: float, a: float, y: float) -> Vector3:
	return Vector3(cos(a) * r, y, sin(a) * r)


static func _rad(a: float) -> Vector3:
	return Vector3(cos(a), 0.0, sin(a))


static func _tan(a: float) -> Vector3:
	return Vector3(-sin(a), 0.0, cos(a))


# The walked ramp at helix angle a (through every tread's nosing), and the soffit under the treads.
static func ramp_y(a: float) -> float:
	return PL + ((a - PHI0) / STEP_A + 1.0) * RISE


static func soffit_y(a: float) -> float:
	return maxf(ramp_y(a) - SOFFIT, PL)


static func sill(phi_deg: float) -> float:
	return PL + (deg_to_rad(phi_deg) - PHI0) / STEP_A * RISE + WIN_SILL


static var _opens_c := []
static var _ang_c := []
static var _rows_c := []


# The openings through the wall: t (the middle, angle), ai / ao (half angles on the inner / outer face), y0, y1.
static func _opens() -> Array:
	if not _opens_c.is_empty():
		return _opens_c
	var o := []
	o.append({"t": DOOR_PHI, "ai": asin(DOOR_HW / R_IN), "ao": asin(DOOR_HW / r_out(PL + DOOR_H * 0.5)), "y0": PL, "y1": PL + DOOR_H, "door": true})
	for f: float in WIN_PHI:
		var y0 := sill(f)
		o.append({"t": wrapf(deg_to_rad(f), 0.0, TAU), "ai": asin(WIN_HI / R_IN), "ao": asin(WIN_HO / r_out(y0 + WIN_H * 0.5)),
			"y0": y0, "y1": y0 + WIN_H, "door": false})
	_opens_c = o
	return o


# Every 5 degrees, plus each opening's edges on both faces.
static func angles() -> Array:
	if not _ang_c.is_empty():
		return _ang_c
	var a := []
	for i in 72:
		a.append(TAU * i / 72.0)
	for o: Dictionary in _opens():
		for e: float in [float(o["t"]) - float(o["ai"]), float(o["t"]) + float(o["ai"]), float(o["t"]) - float(o["ao"]), float(o["t"]) + float(o["ao"])]:
			a.append(wrapf(e, 0.0, TAU))
	a.sort()
	var out := []
	for x: float in a:
		if out.is_empty() or x - float(out[-1]) > 0.00002:
			out.append(x)
	if TAU - float(out[-1]) < 0.00002:
		out.pop_back()
	_ang_c = out
	return out


# The wall's courses of cells: the terrace, every opening's sill and head, the bands' middles (a painted look's
# colours change there), the deck's underside and top.
static func rows() -> Array:
	if not _rows_c.is_empty():
		return _rows_c
	var y := [PL, GAL - DECK_T, GAL]
	for b: Array in BANDS:
		y.append((float(b[0]) + float(b[1])) * 0.5)
	for o: Dictionary in _opens():
		y.append(o["y0"])
		y.append(o["y1"])
	y.sort()
	var out := []
	for v: float in y:
		if out.is_empty() or v - float(out[-1]) > 0.0001:
			out.append(v)
	_rows_c = out
	return out


static func _cut(a: float, y: float, inner: bool) -> bool:
	for o: Dictionary in _opens():
		if y > float(o["y0"]) and y < float(o["y1"]) and absf(angle_difference(float(o["t"]), a)) < float(o["ai"] if inner else o["ao"]):
			return true
	return false


# The listed angles from t + d0 to t + d1 (unwrapped round t), in order.
static func _span(t: float, d0: float, d1: float) -> Array:
	var out := []
	for x: float in angles():
		var d := angle_difference(t, x)
		if d >= d0 - 0.00003 and d <= d1 + 0.00003:
			out.append(t + d)
	out.sort()
	return out


# The keeper's door (DoorKit, the same spec in build() and dress()): oak, iron-bound, propped open inward against the
# passage's right-hand side.
static func front_door(look: int) -> Dictionary:
	var pl := pal(look)
	return DK.make({"at": Vector3(0.0, PL, DOOR_R), "along": Vector3.RIGHT, "out": Vector3.BACK, "w": DOOR_HW * 2.0, "h": DOOR_H,
		"wall": 0.3, "style": "oak", "leaves": 1, "hinge": 1.0, "swing": -1.0, "open": -1.0, "exterior": true, "frame": "heavy",
		"hinges": "butt", "hardware": "ring", "col": pl["door"], "frame_col": pl["door_frame"], "metal": Color(0.12, 0.11, 0.1),
		"avoid": [[DOOR_HW, 3.0, -3.0, -0.15], [-3.0, -DOOR_HW, -3.0, -0.15]],
		"mats": {"leaf": "planks", "frame": "planks", "iron": "iron", "brass": "iron", "glass": "iron"}})


# Windows a crouched demon can get out of: [the middle of the opening on its sill, out].
static func open_windows(_look: int) -> Array:
	var out := []
	for o: Dictionary in _opens():
		if o["door"]:
			continue
		var y0: float = o["y0"]
		out.append([_p((R_IN + r_out(y0)) * 0.5, o["t"], y0), _rad(o["t"])])
	return out


# ---------------------------------------------------------------- build(): what you walk on and bump into

static func build(b, look: int, _HB) -> void:
	look = clampi(look, 0, 3)
	# the plinth (one cylinder: the terrace and the tower's floor are its top) and the steps' ramp
	var cyl := CylinderShape3D.new()
	cyl.radius = TER_R
	cyl.height = PL
	b.shapes.append([cyl, Transform3D(Basis(), Vector3(0, PL * 0.5, 0))])
	var zt := sqrt(TER_R * TER_R - 0.8 * 0.8) - 0.05
	var ramp := PackedVector3Array()
	for x: float in [-0.8, 0.8]:
		ramp.append_array([Vector3(x, 0.0, TER_R + 1.5), Vector3(x, PL, TER_R), Vector3(x, 0.0, zt), Vector3(x, PL, zt)])
	_hull(b, Array(ramp))
	b.shapes.back()[0].set_meta("ramp", true)   # (nobody sees it: a fire lies on the steps, fire_lay.gd)
	for rk: Array in _rocks():
		_hull(b, rk[3])
	# the tower's wall, in columns (and courses round the openings), each an annular piece's hull
	_wall_hulls(b)
	# the column (on up as the lens's pedestal) and the lens
	var col := CylinderShape3D.new()
	col.radius = COL_R
	col.height = GAL + 0.95 - PL
	b.shapes.append([col, Transform3D(Basis(), Vector3(0, (PL + GAL + 0.95) * 0.5, 0))])
	var lens := CylinderShape3D.new()
	lens.radius = 0.56
	lens.height = 1.8
	b.shapes.append([lens, Transform3D(Basis(), Vector3(0, GAL + 0.95 + 0.9, 0))])
	# the stair: the ramp along the nosings, one smooth helicoid (a trimesh: hull pieces' tops are twisted and their
	# seams caught a demon's capsule), solid from both sides; then the last tread (level with the floor)
	var a_end := PHI0 + (N_ST - 1) * STEP_A
	var faces := PackedVector3Array()
	var rr := [COL_R, 0.6, 0.95, 1.3, R_IN]
	var na := ceili((a_end - (PHI0 - STEP_A)) / deg_to_rad(5.0))
	for i in na:
		var a0 := lerpf(PHI0 - STEP_A, a_end, float(i) / na)
		var a1 := lerpf(PHI0 - STEP_A, a_end, float(i + 1) / na)
		for j in rr.size() - 1:
			var p00 := _p(rr[j], a0, ramp_y(a0))
			var p01 := _p(rr[j + 1], a0, ramp_y(a0))
			var p10 := _p(rr[j], a1, ramp_y(a1))
			var p11 := _p(rr[j + 1], a1, ramp_y(a1))
			faces.append_array([p00, p11, p01, p00, p10, p11])
	var tm := ConcavePolygonShape3D.new()
	tm.set_faces(faces)
	tm.backface_collision = true
	tm.set_meta("ramp", true)
	b.shapes.append([tm, Transform3D()])
	var pts2 := []
	for r: float in [COL_R, R_IN]:
		for aa: float in [a_end, a_end + STEP_A * 0.5, a_end + STEP_A]:
			pts2.append(_p(r, aa, GAL))
			pts2.append(_p(r, aa, GAL - 0.3))
	_hull(b, pts2)
	# the deck: the gallery ring (the tower's top under it) and the floor beside the stairwell
	for i in 24:
		var a0 := TAU * i / 24.0
		var a1 := TAU * (i + 1) / 24.0
		var pts := []
		for aa: float in [a0, (a0 + a1) * 0.5, a1]:
			for r: float in [R_IN, DECK_R]:
				pts.append(_p(r, aa, GAL))
				pts.append(_p(r, aa, GAL - DECK_T))
		_hull(b, pts)
	for i in 7:
		var a0 := OPEN0 * i / 7.0
		var a1 := OPEN0 * (i + 1) / 7.0
		var pts := []
		for aa: float in [a0, (a0 + a1) * 0.5, a1]:
			for r: float in [COL_R, R_IN + 0.01]:
				pts.append(_p(r, aa, GAL))
				pts.append(_p(r, aa, GAL - DECK_T))
		_hull(b, pts)
	# the parapet at the stairwell's low edge
	var pw := _well_wall()
	b.cbox(pw[0], pw[1], pw[2])
	# the lantern's wall and glass (each side a box; over the doorway only above its head), its posts, the cornice and
	# dome as one hull
	for s in 12:
		var t := s * PI / 6.0
		var bas := Basis(_tan(t), Vector3.UP, _rad(t))
		var len := 2.0 * LAN_AM * tan(PI / 12.0)
		if s == GDOOR_SIDE:
			b.cbox(_rad(t) * LAN_AM + Vector3.UP * (GAL + (GDOOR_H + LAN_TOP) * 0.5), Vector3(len, LAN_TOP - GDOOR_H, 0.14), bas)
		else:
			b.cbox(_rad(t) * LAN_AM + Vector3.UP * (GAL + LAN_TOP * 0.5), Vector3(len, LAN_TOP, 0.14), bas)
		var c := t + PI / 12.0
		b.cbox(_rad(c) * LAN_AM / cos(PI / 12.0) + Vector3.UP * (GAL + LAN_TOP * 0.5), Vector3(0.13, LAN_TOP, 0.13), Basis(_tan(c), Vector3.UP, _rad(c)))
	var roof := []
	for s in 12:
		var c := s * PI / 6.0 + PI / 12.0
		for y: float in [GAL + LAN_TOP, GAL + LAN_TOP + 0.15]:
			roof.append(_p(2.25, c, y))
	for p: Array in _dome_prof():
		for i in 12:
			roof.append(_p(float(p[0]), TAU * i / 12.0, float(p[1])))
	_hull(b, roof)
	# the gallery railing
	for i in 24:
		var a0 := TAU * i / 24.0
		var a1 := TAU * (i + 1) / 24.0
		var am := (a0 + a1) * 0.5
		var chord := 2.0 * RAIL_R * sin(PI / 24.0)
		b.cbox(_rad(am) * RAIL_R * cos(PI / 24.0) + Vector3.UP * (GAL + 0.55), Vector3(chord, 1.1, 0.08), Basis(_tan(am), Vector3.UP, _rad(am)))
	# the door's portal (pilasters, entablature) and the door itself
	for bx: Array in _portal_boxes():
		b.solid(bx[0], bx[1])
	DK.collide(b, front_door(look))
	# (the size: the rocks, the steps, up to the halo)
	b.lo = b.lo.min(Vector3(-4.95, 0.0, -4.95))
	b.hi = b.hi.max(Vector3(4.95, GAL + 5.0, TER_R + 1.55))


static func _hull(b, pts: Array) -> void:
	var sh := ConvexPolygonShape3D.new()
	sh.points = PackedVector3Array(pts)
	b.shapes.append([sh, Transform3D()])


# The wall's solid between two angles from y0 to y1, less any opening it meets there (an opening's sides run straight
# from its inner edge to its outer one): the plan outline at y, clipped.
static func _wall_plan(a0: float, a1: float, y: float, ym: float) -> Array:
	var ro := r_out(y)
	var n := maxi(2, ceili((a1 - a0) / deg_to_rad(5.0)) + 1)
	var poly := PackedVector2Array()
	for i in n:
		var aa := lerpf(a0, a1, float(i) / (n - 1))
		poly.append(Vector2(cos(aa), sin(aa)) * ro)
	for i in range(n - 1, -1, -1):
		var aa := lerpf(a0, a1, float(i) / (n - 1))
		poly.append(Vector2(cos(aa), sin(aa)) * R_IN)
	var polys := [poly]
	for o: Dictionary in _opens():
		if ym <= float(o["y0"]) or ym >= float(o["y1"]):
			continue
		var t: float = o["t"]
		var ai: float = o["ai"]
		var ao: float = o["ao"]
		# the opening's plan: its four corners pushed on out and in along its sides
		var il := Vector2(cos(t - ai), sin(t - ai)) * R_IN
		var ir := Vector2(cos(t + ai), sin(t + ai)) * R_IN
		var ol := Vector2(cos(t - ao), sin(t - ao)) * ro
		var orr := Vector2(cos(t + ao), sin(t + ao)) * ro
		var cut := PackedVector2Array([il + (il - ol) * 1.5, ir + (ir - orr) * 1.5, orr + (orr - ir) * 1.5, ol + (ol - il) * 1.5])
		var next := []
		for pg: PackedVector2Array in polys:
			next.append_array(Geometry2D.clip_polygons(pg, cut))
		polys = next
	return polys


static func _wall_hulls(b) -> void:
	var ys := rows().filter(func(v: float) -> bool: return v <= GAL - DECK_T + 0.0001)
	var step := deg_to_rad(15.0)
	var n := 24
	for i in n:
		var a0 := step * i
		var a1 := step * (i + 1)
		# courses: only where an opening reaches this column; else floor to deck in one
		var cuts := [PL, GAL - DECK_T]
		for o: Dictionary in _opens():
			var lo := float(o["t"]) - float(o["ai"])
			var d0 := angle_difference(lo, a0)
			var d1 := angle_difference(lo, a1)
			var w := 2.0 * float(o["ai"])
			var hits := (d0 >= -0.0001 and d0 <= w + 0.0001) or (d1 >= -0.0001 and d1 <= w + 0.0001) or (d0 < 0.0 and d1 > w)
			if hits:
				cuts.append(o["y0"])
				cuts.append(o["y1"])
		cuts.sort()
		for j in cuts.size() - 1:
			var y0: float = cuts[j]
			var y1: float = cuts[j + 1]
			if y1 - y0 < 0.001:
				continue
			var ym := (y0 + y1) * 0.5
			var lo := _wall_plan(a0, a1, y0, ym)
			var hi := _wall_plan(a0, a1, y1, ym)
			for k in lo.size():
				var pts := []
				for q: Vector2 in lo[k]:
					pts.append(Vector3(q.x, y0, q.y))
				var top: PackedVector2Array = hi[k] if k < hi.size() and hi.size() == lo.size() else lo[k]
				for q: Vector2 in top:
					pts.append(Vector3(q.x, y1, q.y))
				if pts.size() >= 4:
					_hull(b, pts)


# The parapet along the stairwell's low edge: [middle, size, basis] (3 cm back from the edge).
static func _well_wall() -> Array:
	var d := _rad(OPEN0)
	var t := _tan(OPEN0)
	var r0 := COL_R + 0.03
	var r1 := 1.8
	return [d * (r0 + r1) * 0.5 - t * 0.11 + Vector3.UP * (GAL + 0.5), Vector3(0.16, 1.0, r1 - r0), Basis(t, Vector3.UP, d)]


# The door's portal: [corner, corner] boxes (the front: +z).
static func _portal_boxes() -> Array:
	return [[Vector3(-0.92, PL - 0.03, 2.1), Vector3(-0.62, PL + 2.45, 2.66)], [Vector3(0.62, PL - 0.03, 2.1), Vector3(0.92, PL + 2.45, 2.66)],
		[Vector3(-1.02, PL + 2.45, 2.1), Vector3(1.02, PL + 2.72, 2.72)]]


# The dome's profile [r, y] from its foot up (traced inward, so it faces up and out).
static func _dome_prof() -> Array:
	var out := []
	for i in 11:
		var t := float(i) / 10.0
		var r := 2.1 * pow(cos(t * PI * 0.5), 0.85)
		out.append([r if i < 10 else 0.0, GAL + LAN_TOP + 0.15 + 0.95 * sin(t * PI * 0.5)])
	return out


# The boulders round the plinth: [middle, radii, seed, hull points]. The same for every look.
static var _rocks_c := []


static func _rocks() -> Array:
	if not _rocks_c.is_empty():
		return _rocks_c
	var rng := RandomNumberGenerator.new()
	rng.seed = 91373
	var out := []
	var rings := [[28, 3.75, 4.35, 0.5, 0.95], [16, 4.45, 4.75, 0.3, 0.55]]
	for rg: Array in rings:
		var cnt: int = rg[0]
		for i in cnt:
			var a := TAU * (i + rng.randf_range(-0.3, 0.3)) / cnt
			var ar := rng.randf_range(float(rg[1]), float(rg[2]))
			if absf(angle_difference(DOOR_PHI, a)) < deg_to_rad(23.0 if ar < 4.4 else 19.0):
				continue
			var s := rng.randf_range(float(rg[3]), float(rg[4]))
			var rad := Vector3(s * rng.randf_range(0.85, 1.25), s * rng.randf_range(0.6, 0.95), s * rng.randf_range(0.85, 1.2))
			var c := Vector3(cos(a) * ar, rad.y * rng.randf_range(0.2, 0.5), sin(a) * ar)
			var seed := rng.randi()
			var pts := _rock_pts(c, rad, rng.randf() * TAU, seed)
			var hull := []
			for row: Array in pts:
				for p: Vector3 in row:
					hull.append(p)
			out.append([c, rad, seed, hull, pts])
	_rocks_c = out
	return out


# A boulder's corners: rings from the bottom pole to the top (lat 6 x lon 9), each pushed in or out by its own amount.
static func _rock_pts(c: Vector3, rad: Vector3, yaw: float, seed: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var lat := 8
	var lon := 12
	var out := []
	for i in lat + 1:
		var th := PI * i / lat
		var ring := []
		var nn := 1 if i == 0 or i == lat else lon
		for j in nn:
			var ph := yaw + TAU * j / lon + (0.25 if i % 2 == 1 else 0.0)
			var k := rng.randf_range(0.82, 1.12)
			var flat := 1.0 - 0.25 * smoothstep(0.5, 1.0, th / PI)   # (flatter on top)
			ring.append(c + Vector3(cos(ph) * sin(th) * rad.x * k, -cos(th) * rad.y * (k if i > 0 else 1.0) * flat, sin(ph) * sin(th) * rad.z * k))
		out.append(ring)
	return out


# ---------------------------------------------------------------- dress(): the look

static var _cache := {}


static func dress(root: Node3D, look: int) -> void:
	look = clampi(look, 0, 3)
	var pl := pal(look)
	if not _cache.has(look):
		var k := {}
		var rng := RandomNumberGenerator.new()
		rng.seed = 5150
		_plinth(k, pl, rng)
		_tower(k, pl, look)
		_trims(k, pl)
		_stair(k, pl, rng)
		_deck(k, pl)
		_lantern(k, pl)
		DK.draw(k, front_door(look))
		var fine := {}
		B13.newel(fine, {"pl": PL, "gal": GAL, "r": COL_R, "phi0": PHI0, "step": STEP_A, "rise": RISE, "col": (pl["inner"] as Color).darkened(0.1)})
		var gold := Color(pl["gold"], 0.5)
		B13.lens_stand(B13.SW._b(fine, "sw_bronze"), GAL, COL_R, gold)
		B13.lamp_room(B13.SW._b(fine, "sw_bronze" if pl["post"] == "gilt" else "x_iron"), {"gal": GAL, "para": LAN_PARA, "top": LAN_TOP, "r": LAN_AM / cos(PI / 12.0), "door": GDOOR_SIDE, "door_h": GDOOR_H},
				pl["post_col"])
		_cache[look] = [RV._finish(k), B13.lens_meshes()[0], _beam_mesh(), B13.SW._end(fine)]
	var made: Array = _cache[look]
	for e: Array in made[0]:
		var mi := MeshInstance3D.new()
		mi.name = "Lighthouse" + str(e[0]).capitalize().replace(" ", "")
		mi.mesh = e[1]
		mi.material_override = material(e[0], look)
		mi.set_meta("no_collide", true)
		if e[0] in ["iron", "gilt", "paint", "lh_glass", "lh_lamp", "lh_halo"]:
			mi.set_meta("no_grime", true)
		if e[0] in ["lh_glass", "lh_lamp", "lh_halo"]:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	var at := Vector3(0, GAL + LENS_Y, 0)
	var lens := MeshInstance3D.new()
	lens.name = "LighthouseLens"
	lens.mesh = made[1]
	lens.position = at
	lens.material_override = material("lh_lens", look)
	lens.set_meta("no_collide", true)
	lens.set_meta("no_grime", true)
	lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(lens)
	var ribs := MeshInstance3D.new()
	ribs.name = "LighthouseLensRibs"
	ribs.mesh = B13.lens_meshes()[1]
	ribs.position = at
	ribs.material_override = material("lh_ribs", look)
	ribs.set_meta("no_collide", true)
	ribs.set_meta("no_grime", true)
	ribs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ribs)
	B13.put(root, "LighthouseFine", "lighthouse_%d" % look, made[3])
	var beam := MeshInstance3D.new()
	beam.name = "LighthouseBeam"
	beam.mesh = made[2]
	beam.position = at
	beam.material_override = material("lh_beam", look)
	beam.set_meta("no_collide", true)
	beam.set_meta("no_grime", true)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(beam)
	# one steady light in the lens (no specular, no fog, no shadows)
	K.light(root, at, Color(1.0, 0.88, 0.66), pl["lamp"], 9.0)


# ---- helpers

static func _quv(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2, col: Color, out: Vector3) -> void:
	RV._uvtri(st, a, b, c, ua, ub, uc, col, out)
	RV._uvtri(st, a, c, d, ua, uc, ud, col, out)


static func _tri_ok(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color, out: Vector3) -> void:
	if (b - a).cross(c - a).length() < 1e-7:
		return
	CP._tri(st, a, b, c, col, out)


static func _fin(c: Color, kind: float) -> Color:
	return Color(c.r, c.g, c.b, kind)


# A level ring strip at y between samples [[angle, inner radius], ...] (in order round) and the radius ro outside them.
static func _flat_strip(st: SurfaceTool, samples: Array, ro: float, y: float, col: Color, up: bool) -> void:
	var n := Vector3.UP if up else Vector3.DOWN
	P.grp(st)
	for i in samples.size() - 1:
		var a0: float = samples[i][0]
		var r0: float = samples[i][1]
		var a1: float = samples[i + 1][0]
		var r1: float = samples[i + 1][1]
		var p0 := _p(r0, a0, y)
		var q0 := _p(ro, a0, y)
		var p1 := _p(r1, a1, y)
		var q1 := _p(ro, a1, y)
		_tri_ok(st, p0, q0, q1, col, n)
		_tri_ok(st, p0, q1, p1, col, n)
	P.grp0(st)


# Every listed angle once round, closing back on the first: [[a, r], ...].
static func _ring_samples(r: float) -> Array:
	var out := []
	for a: float in angles():
		out.append([a, r])
	out.append([float(angles()[0]) + TAU, r])
	return out


# An upright ring band on the listed angles from y0 (radius r0) to y1 (r1), facing out (or in).
static func _band(st: SurfaceTool, r0: float, r1: float, y0: float, y1: float, col: Color, inward: bool, uv_r := 0.0) -> void:
	var ang := angles()
	var n := ang.size()
	var slope := (r0 - r1) / maxf(y1 - y0, 0.0001)
	P.grp(st)
	for i in n:
		var a0: float = ang[i]
		var a1: float = ang[i + 1] if i + 1 < n else float(ang[0]) + TAU
		var am := (a0 + a1) * 0.5
		var out := -_rad(am) if inward else _rad(am) + Vector3.UP * slope
		var v00 := _p(r0, a0, y0)
		var v01 := _p(r0, a1, y0)
		var v10 := _p(r1, a0, y1)
		var v11 := _p(r1, a1, y1)
		if uv_r > 0.0:
			var u0 := wrapf(a0 - SEAM, 0.0, TAU) * uv_r
			var u1 := u0 + (a1 - a0) * uv_r
			_quv(st, v00, v01, v11, v10, Vector2(u0, y0), Vector2(u1, y0), Vector2(u1, y1), Vector2(u0, y1), col, out)
		else:
			CP._quad(st, v00, v01, v11, v10, col, out)
	P.grp0(st)


# A turned ring over part of the way round (a0 to a1), the profile [r, y] traced so it faces out, its ends capped
# (each profile step its own smoothing group). With uv_r the faces carry UV (metres round at that radius, metres along
# the profile: for "stoneuv") and the caps go into `cap` (they carry none).
static func _arc_lathe(st: SurfaceTool, prof: Array, a0: float, a1: float, n: int, col: Color, uv_r := 0.0, cap: SurfaceTool = null) -> void:
	var s := 0.0
	for i in prof.size() - 1:
		var r0: float = prof[i][0]
		var y0: float = prof[i][1]
		var r1: float = prof[i + 1][0]
		var y1: float = prof[i + 1][1]
		var ds := Vector2(r1 - r0, y1 - y0).length()
		P.grp(st)
		for j in n:
			var b0 := lerpf(a0, a1, float(j) / n)
			var b1 := lerpf(a0, a1, float(j + 1) / n)
			var bm := (b0 + b1) * 0.5
			var out := _rad(bm) * (y1 - y0) + Vector3.UP * (r0 - r1)
			if out.length() < 0.00001:
				continue
			if uv_r > 0.0:
				var u0 := (b0 - a0) * uv_r
				var u1 := (b1 - a0) * uv_r
				_quv(st, _p(r0, b0, y0), _p(r1, b0, y1), _p(r1, b1, y1), _p(r0, b1, y0), Vector2(u0, s), Vector2(u0, s + ds), Vector2(u1, s + ds), Vector2(u1, s), col, out)
			else:
				CP._quad(st, _p(r0, b0, y0), _p(r1, b0, y1), _p(r1, b1, y1), _p(r0, b1, y0), col, out)
		s += ds
	P.grp0(st)
	var cs := cap if cap != null else st
	for e: Array in [[a0, -1.0], [a1, 1.0]]:
		var aa: float = e[0]
		RV._poly(cs, prof.map(func(p: Array) -> Vector3: return _p(float(p[0]), aa, float(p[1]))), col.darkened(0.04), _tan(aa) * float(e[1]))


# ---- the plinth: the rubble drum, the paved terrace, the steps, the boulders

static func _plinth(k: Dictionary, pl: Dictionary, rng: RandomNumberGenerator) -> void:
	var su := RV._s(k, "stoneuv")
	_band(su, TER_R, TER_R, 0.0, PL - 0.16, _fin(pl["drum"], RV.RUBBLE), false, TER_R)
	_band(su, TER_R, TER_R, PL - 0.16, PL, _fin((pl["drum"] as Color).lightened(0.12), RV.ASHLAR), false, TER_R)
	var st := RV._s(k, "stone")
	# the terrace: from the tower's foot out to the drum's edge
	_flat_strip(st, _ring_samples(r_out(PL)), TER_R, PL, _fin(pl["ter"], RV.DRESSED), true)
	# the steps up the front (each runs back into the drum)
	var zt := sqrt(TER_R * TER_R - 0.8 * 0.8) - 0.3
	for j in range(1, 5):
		var zf := TER_R + (5 - j) * 0.3
		var c := (pl["ter"] as Color).darkened(rng.randf_range(0.0, 0.06))
		P.hbox(st, Vector3(0, (j - 0.5) * 0.18, (zt + zf) * 0.5), Vector3(1.6, 0.18, zf - zt), _fin(c, RV.DRESSED))
	# the boulders: one smooth lump each (its own smoothing group), every corner its own shade, lichen where it looks up
	var rs := RV._s(k, "rock")
	for rk: Array in _rocks():
		var pts: Array = rk[4]
		var c: Vector3 = rk[0]
		var lat := pts.size() - 1
		var rr := RandomNumberGenerator.new()
		rr.seed = int(rk[2]) + 7
		var base := (pl["rock"] as Color).darkened(rr.randf_range(-0.08, 0.1))
		var shade := {}
		for ring: Array in pts:
			for q: Vector3 in ring:
				var up := (q - c).normalized().y
				var cq := base.darkened(rr.randf_range(-0.07, 0.1))
				shade[q] = cq.lerp(pl["lichen"], smoothstep(0.35, 0.9, up) * rr.randf_range(0.25, 0.7))
		P.grp(rs)
		for i in lat:
			var a_ring: Array = pts[i]
			var b_ring: Array = pts[i + 1]
			var lon := maxi(a_ring.size(), b_ring.size())
			for j in lon:
				var tris := []
				if a_ring.size() == 1:
					tris.append([a_ring[0], b_ring[j], b_ring[(j + 1) % lon]])
				elif b_ring.size() == 1:
					tris.append([a_ring[j], a_ring[(j + 1) % lon], b_ring[0]])
				else:
					tris.append([a_ring[j], b_ring[j], b_ring[(j + 1) % lon]])
					tris.append([a_ring[j], b_ring[(j + 1) % lon], a_ring[(j + 1) % lon]])
				for t: Array in tris:
					var t0: Vector3 = t[0]
					var t1: Vector3 = t[1]
					var t2: Vector3 = t[2]
					var nrm: Vector3 = (t1 - t0).cross(t2 - t0)
					if nrm.length() < 1e-9:
						continue
					if nrm.dot((t0 + t1 + t2) / 3.0 - c) > 0.0:   # (Godot's front is clockwise)
						var sw := t1
						t1 = t2
						t2 = sw
					for q: Vector3 in [t0, t1, t2]:
						rs.set_color(shade[q])
						rs.add_vertex(q)
	P.grp0(rs)


# ---- the tower: its faces outside and in, and every opening's sides, sill and head

static func _wall_col(pl: Dictionary, y: float) -> Color:
	if not pl["painted"]:
		return pl["wall"]
	var bands := 0
	for b: Array in BANDS:
		if y > (float(b[0]) + float(b[1])) * 0.5:
			bands += 1
	return pl["wall2"] if bands % 2 == 0 and bands < 3 else pl["wall"]


static func _tower(k: Dictionary, pl: Dictionary, _look: int) -> void:
	var m_out := "lime" if pl["painted"] else "stoneuv"
	var ang := angles()
	var n := ang.size()
	var ys := rows()
	var slope := (R_B - R_T) / (GAL - PL)
	for inner: bool in [false, true]:
		var bucket: String = "stoneuv" if inner else m_out
		var st := RV._s(k, bucket)
		var uvm := bucket == "stoneuv"
		var ur := R_IN if inner else R_B
		P.grp(st)
		for j in ys.size() - 1:
			var y0: float = ys[j]
			var y1: float = ys[j + 1]
			if not inner and y1 > GAL - DECK_T + 0.0001:
				break
			var ym := (y0 + y1) * 0.5
			var col: Color = (pl["dress"] as Color).lightened(0.05) if inner else _wall_col(pl, ym)
			col = _fin(col, RV.DRESSED if inner else (0.0 if pl["painted"] else RV.ASHLAR))
			var r0 := R_IN if inner else r_out(y0)
			var r1 := R_IN if inner else r_out(y1)
			for i in n:
				var a0: float = ang[i]
				var a1: float = ang[i + 1] if i + 1 < n else float(ang[0]) + TAU
				var am := (a0 + a1) * 0.5
				if _cut(am, ym, inner):
					continue
				var out := -_rad(am) if inner else _rad(am) + Vector3.UP * slope
				var v00 := _p(r0, a0, y0)
				var v01 := _p(r0, a1, y0)
				var v10 := _p(r1, a0, y1)
				var v11 := _p(r1, a1, y1)
				if uvm:
					var u0 := wrapf(a0 - SEAM, 0.0, TAU) * ur
					var u1 := u0 + (a1 - a0) * ur
					_quv(st, v00, v01, v11, v10, Vector2(u0, y0), Vector2(u1, y0), Vector2(u1, y1), Vector2(u0, y1), col, out)
				else:
					CP._quad(st, v00, v01, v11, v10, col, out)
		P.grp0(st)
	# the openings: sill and head (level), the two sides (from the inner edge to the outer, course by course)
	var rv := RV._s(k, "stone")
	for o: Dictionary in _opens():
		var t: float = o["t"]
		var ai: float = o["ai"]
		var ao: float = o["ao"]
		var y0: float = o["y0"]
		var y1: float = o["y1"]
		var dc := _fin(pl["dress"], RV.DRESSED)
		var fc := _fin(pl["floor"], RV.DRESSED) if o["door"] else dc
		var outs := _span(t, -ao, ao)
		var ins := _span(t, -ai, ai)
		for e: Array in [[y0, true, fc], [y1, false, dc]]:
			var y: float = e[0]
			var pts := []
			for a: float in outs:
				pts.append(_p(r_out(y), a, y))
			for i in range(ins.size() - 1, -1, -1):
				pts.append(_p(R_IN, ins[i], y))
			RV._poly(rv, pts, e[2], Vector3.UP if e[1] else Vector3.DOWN)
		var cy := ys.filter(func(v: float) -> bool: return v >= y0 - 0.0001 and v <= y1 + 0.0001)
		for sd: float in [-1.0, 1.0]:
			var a_i := t + sd * ai
			var a_o := t + sd * ao
			var face := _tan(t) * -sd
			P.grp(rv)
			for j in cy.size() - 1:
				var ya: float = cy[j]
				var yb: float = cy[j + 1]
				CP._quad(rv, _p(R_IN, a_i, ya), _p(r_out(ya), a_o, ya), _p(r_out(yb), a_o, yb), _p(R_IN, a_i, yb), dc.darkened(0.03), face)
			P.grp0(rv)
	# the floor inside (round the column)
	_flat_strip(rv, _ring_samples(COL_R), R_IN, PL, _fin(pl["floor"], RV.DRESSED), true)


# ---- what stands on the tower's face: the base course, the gilt bands, the windows' sills, lintels and keystones,
# the door's portal, the corbels under the gallery

static func _trims(k: Dictionary, pl: Dictionary) -> void:
	var st := RV._s(k, "stone")
	var gl := RV._s(k, "gilt")
	var dc := _fin(pl["dress"], RV.DRESSED)
	var gold: Color = pl["gold"]
	# the base course: proud of the wall, a chamfered top, broken for the door (the portal covers its ends)
	var b0 := r_out(PL)
	var prof := [[b0 - 0.06, PL], [b0 + 0.1, PL], [b0 + 0.1, PL + 0.36], [r_out(PL + 0.5) - 0.02, PL + 0.5]]
	_arc_lathe(RV._s(k, "stoneuv"), prof, DOOR_PHI + 0.3, DOOR_PHI - 0.3 + TAU, 72, dc, b0, st)
	# the gilt bands (rounded, 6 cm proud)
	for bd: Array in BANDS:
		var ya: float = bd[0]
		var yb: float = bd[1]
		var ra := r_out(ya)
		var rb := r_out(yb)
		P.lathe(gl, [[ra - 0.04, ya, gold], [ra + 0.03, ya], [ra + 0.06, ya + 0.04], [rb + 0.065, (ya + yb) * 0.5], [rb + 0.06, yb - 0.04],
			[rb + 0.03, yb], [rb - 0.04, yb], [ra - 0.04, ya]], Vector3.ZERO, 96)
	# the windows: a sill under and a lintel over (each 1.2 cm clear of the opening's own faces), a gilt keystone
	for o: Dictionary in _opens():
		if o["door"]:
			continue
		var t: float = o["t"]
		var bas := Basis(_tan(t), Vector3.UP, _rad(t))
		for e: Array in [[o["y0"], -1.0], [o["y1"], 1.0]]:
			var y: float = e[0]
			var r := r_out(y)
			var zc := sqrt(r * r - WIN_HO * WIN_HO)
			var h := 0.08 if float(e[1]) < 0.0 else 0.16
			var yc := y - 0.012 - h * 0.5 if float(e[1]) < 0.0 else y + 0.012 + h * 0.5
			P.hbox(st, _rad(t) * (zc + 0.025) + Vector3.UP * yc, Vector3(WIN_HO * 2.0 + 0.24, h, 0.22), dc, bas)
			if float(e[1]) > 0.0:
				P.hbox(gl, _rad(t) * (zc + 0.06) + Vector3.UP * (y + 0.13), Vector3(0.13, 0.22, 0.2), gold, bas)
	# the door's portal: pilasters, the entablature, a pediment, a gilt ring in it
	for bx: Array in _portal_boxes():
		var p0: Vector3 = bx[0]
		var p1: Vector3 = bx[1]
		P.hbox(st, (p0 + p1) * 0.5, p1 - p0, dc)
	var yb := PL + 2.72
	var yt := PL + 3.2
	var zf := 2.69
	var zb := 2.1
	var A := Vector3(-1.0, yb, zf)
	var B := Vector3(1.0, yb, zf)
	var C := Vector3(0.0, yt, zf)
	P.grp(st)
	CP._tri(st, A, B, C, dc, Vector3.BACK)
	CP._tri(st, A - Vector3(0, 0, zf - zb), B - Vector3(0, 0, zf - zb), C - Vector3(0, 0, zf - zb), dc, Vector3.FORWARD)
	P.grp(st)
	CP._quad(st, A, C, C - Vector3(0, 0, zf - zb), A - Vector3(0, 0, zf - zb), dc.darkened(0.04), Vector3(-0.48, 1.0, 0))
	P.grp(st)
	CP._quad(st, B, C, C - Vector3(0, 0, zf - zb), B - Vector3(0, 0, zf - zb), dc.darkened(0.04), Vector3(0.48, 1.0, 0))
	P.grp0(st)
	_ring_on(gl, Vector3(0, PL + 2.9, zf), Vector3.BACK, 0.12, 0.022, gold)
	# the corbels: three stones stepping out under the gallery's deck
	var yd := GAL - DECK_T
	for i in 24:
		var a := TAU * (i + 0.5) / 24.0
		var bas := Basis(_tan(a), Vector3.UP, _rad(a))
		var r0 := r_out(yd) - 0.12
		for s: Array in [[yd - 0.22, yd, 2.95, 0.26], [yd - 0.46, yd - 0.22, 2.68, 0.23], [yd - 0.68, yd - 0.46, 2.42, 0.2]]:
			var r1: float = s[2]
			P.hbox(st, _rad(a) * (r0 + r1) * 0.5 + Vector3.UP * (float(s[0]) + float(s[1])) * 0.5, Vector3(s[3], float(s[1]) - float(s[0]), r1 - r0), dc, bas)


# A ring (a torus, tube radius tr) of radius r round c, its axis n.
static func _ring_on(st: SurfaceTool, c: Vector3, n: Vector3, r: float, tr: float, col: Color, segs := 40) -> void:
	var prof := []
	for i in 13:
		var a := TAU * i / 12.0
		prof.append([r + cos(a) * tr, sin(a) * tr] + ([col] if i == 0 else []))
	var y := n.normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	P.into(st, Transform3D(Basis(x, y, z), c), func(s: SurfaceTool) -> void: P.lathe(s, prof, Vector3.ZERO, segs))


# ---- the stair: treads, risers, the soffit under them, their sides (a hair off the column and the wall)

static func _stair(k: Dictionary, pl: Dictionary, rng: RandomNumberGenerator) -> void:
	var st := RV._s(k, "stone")
	var su := RV._s(k, "stoneuv")
	var sub := 4
	P.grp(su)   # (the soffit is one smooth helicoid)
	for kk in N_ST:
		# each tread runs 2 cm into the column and the wall (no gap to see through, no sides to draw); the last one
		# stops at the wall, where the gallery floor goes on from it
		var ro := R_IN + (0.02 if kk < N_ST - 1 else 0.0)
		var ri := COL_R - 0.02
		var a0 := PHI0 + kk * STEP_A
		var top := PL + (kk + 1) * RISE
		var below := PL + kk * RISE
		var c := _fin((pl["tread"] as Color).darkened(rng.randf_range(0.0, 0.07)), RV.DRESSED)
		var aa := []
		var ss := []
		for s in sub + 1:
			var a := a0 + STEP_A * s / sub
			aa.append(a)
			ss.append(soffit_y(a))
		# the tread
		var pts := []
		for a: float in aa:
			pts.append(_p(ro, a, top))
		for i in range(sub, -1, -1):
			pts.append(_p(ri, aa[i], top))
		RV._poly(st, pts, c, Vector3.UP)
		# its riser, down to the tread before (or the floor)
		P.grp(st)
		CP._quad(st, _p(ri, a0, below), _p(ro, a0, below), _p(ro, a0, top), _p(ri, a0, top), c.darkened(0.06), -_tan(a0))
		# the soffit (dressed stone, metres round at the middle and across)
		var sc := _fin((pl["tread"] as Color).darkened(0.16), RV.DRESSED)
		for i in sub:
			var u0: float = float(aa[i]) * 0.95
			var u1: float = float(aa[i + 1]) * 0.95
			_quv(su, _p(ri, aa[i], ss[i]), _p(ro, aa[i], ss[i]), _p(ro, aa[i + 1], ss[i + 1]), _p(ri, aa[i + 1], ss[i + 1]),
				Vector2(u0, ri), Vector2(u0, ro), Vector2(u1, ro), Vector2(u1, ri), sc, Vector3.DOWN)
		# the last tread's end, under the gallery floor's edge
		if kk == N_ST - 1:
			var a1: float = aa[sub]
			P.grp(st)
			CP._quad(st, _p(ri, a1, ss[sub]), _p(ro, a1, ss[sub]), _p(ro, a1, top), _p(ri, a1, top), c.darkened(0.06), _tan(a1))
	P.grp0(st)
	P.grp0(su)
	# (the newel, drum on drum, and the lens's gilt stand on top of it: finish2_b13.gd)


# ---- the gallery deck: its floor (the stairwell open from OPEN0 round to the stair's end), its underside, its rim,
# the stairwell's edges, the parapet along the low one

static func _deck(k: Dictionary, pl: Dictionary) -> void:
	var st := RV._s(k, "stone")
	var fc := _fin(pl["floor"], RV.DRESSED)
	var dc := _fin(pl["dress"], RV.DRESSED)
	var top := []
	for a: float in angles():
		if a < OPEN0 - 0.00001:
			top.append([a, COL_R])
		elif absf(a - OPEN0) < 0.00001:
			top.append([a, COL_R])
			top.append([a, R_IN])
		else:
			top.append([a, R_IN])
	top.append([TAU, R_IN])
	top.append([TAU, COL_R])
	_flat_strip(st, top, DECK_R, GAL, fc, true)
	# underneath: the ceiling over the stair beside the well, and the gallery's underside outside the tower
	var under := []
	for a: float in angles():
		if a <= OPEN0 + 0.00001:
			under.append([a, COL_R])
	_flat_strip(st, under, R_IN, GAL - DECK_T, dc.darkened(0.05), false)
	_flat_strip(st, _ring_samples(r_out(GAL - DECK_T)), DECK_R, GAL - DECK_T, dc.darkened(0.05), false)
	_band(st, DECK_R, DECK_R, GAL - DECK_T, GAL, dc, false)
	# the well's two straight edges
	for e: Array in [[0.0, 1.0], [OPEN0, -1.0]]:
		var a: float = e[0]
		P.grp(st)
		CP._quad(st, _p(COL_R, a, GAL - DECK_T), _p(R_IN, a, GAL - DECK_T), _p(R_IN, a, GAL), _p(COL_R, a, GAL), dc, _tan(a) * -float(e[1]))
	P.grp0(st)
	var pw := _well_wall()
	var bas: Basis = pw[2]
	var c: Vector3 = pw[0]
	var s: Vector3 = pw[1]
	P.hbox(st, c - Vector3.UP * 0.05, Vector3(s.x, s.y - 0.1, s.z), dc)
	P.hbox(st, c + Vector3.UP * (s.y * 0.5 - 0.05), Vector3(s.x + 0.05, 0.1, s.z + 0.03), dc.lightened(0.04))


# ---- the lantern: its stone wall, posts, glass, the bar across, the cornice, the dome, the ball, spire and halo;
# the lens's gilt rings and the lamp; the gallery railing

static func _lantern(k: Dictionary, pl: Dictionary) -> void:
	var st := RV._s(k, "stone")
	var dc := _fin(pl["dress"], RV.DRESSED)
	var gs := RV._s(k, "lh_glass")
	var h15 := PI / 12.0
	for s in 12:
		var t := s * PI / 6.0
		var c0 := t - h15
		var c1 := t + h15
		var ko := LAN_AO / cos(h15)
		var ki := LAN_AI / cos(h15)
		if s != GDOOR_SIDE:
			var y0 := GAL
			var y1 := GAL + LAN_PARA
			P.grp(st)
			CP._quad(st, _p(ko, c0, y0), _p(ko, c1, y0), _p(ko, c1, y1), _p(ko, c0, y1), dc, _rad(t))
			P.grp(st)
			CP._quad(st, _p(ki, c0, y0), _p(ki, c1, y0), _p(ki, c1, y1), _p(ki, c0, y1), dc, -_rad(t))
			P.grp(st)
			CP._quad(st, _p(ki, c0, y1), _p(ko, c0, y1), _p(ko, c1, y1), _p(ki, c1, y1), dc.lightened(0.04), Vector3.UP)
			# the end beside the doorway
			for e: Array in [[s == GDOOR_SIDE - 1, c1, 1.0], [s == GDOOR_SIDE + 1, c0, -1.0]]:
				if e[0]:
					P.grp(st)
					CP._quad(st, _p(ki, e[1], y0), _p(ko, e[1], y0), _p(ko, e[1], y1), _p(ki, e[1], y1), dc, _tan(e[1]) * float(e[2]))
			# the pane (into the posts at its ends) and the bar across it
			var hw := LAN_AM * tan(h15) - 0.05
			var m := _rad(t) * LAN_AM
			var tg := _tan(t)
			var ya := GAL + LAN_PARA
			var yb := GAL + LAN_TOP
			CP._quad(gs, m - tg * hw + Vector3.UP * ya, m + tg * hw + Vector3.UP * ya, m + tg * hw + Vector3.UP * yb, m - tg * hw + Vector3.UP * yb, Color.WHITE, _rad(t))
		else:
			var hw := LAN_AM * tan(h15) - 0.05
			var m := _rad(t) * LAN_AM
			var tg := _tan(t)
			var ya := GAL + GDOOR_H + 0.08
			var yb := GAL + LAN_TOP
			CP._quad(gs, m - tg * hw + Vector3.UP * ya, m + tg * hw + Vector3.UP * ya, m + tg * hw + Vector3.UP * yb, m - tg * hw + Vector3.UP * yb, Color.WHITE, _rad(t))
	# (the posts at the corners, the bars between them and the frames of the panes: finish2_b13.gd lamp_room())
	# the cornice (twelve-sided), the dome, the ventilator ball, the spire, the halo
	var cor := []
	for s in 12:
		var c := s * PI / 6.0 + h15
		cor.append(Vector2(cos(c), sin(c)) * 2.25)
	RV._prism(st, cor, GAL + LAN_TOP, GAL + LAN_TOP + 0.15, dc)
	var dome := RV._s(k, pl["dome"])
	var prof := _dome_prof()
	prof[0] = [prof[0][0], prof[0][1], pl["dome_col"]]
	P.lathe(dome, prof, Vector3.ZERO, 64)
	var gl := RV._s(k, "gilt")
	var gold: Color = pl["gold"]
	var top := GAL + LAN_TOP + 1.1
	var ball := []
	for i in 13:
		var a := PI * i / 12.0
		ball.append([0.24 * sin(a), top + 0.2 - 0.24 * cos(a)] + ([gold] if i == 0 else []))
	P.lathe(gl, ball, Vector3.ZERO, 28)
	P.lathe(gl, [[0.0, top + 0.42, gold], [0.06, top + 0.42], [0.0, GAL + 5.0]], Vector3.ZERO, 12)
	_ring_on(RV._s(k, "lh_halo"), Vector3(0, GAL + 4.82, 0), Vector3.UP, 0.34, 0.045, gold, 48)
	# the lamp inside the lens
	var lamp := []
	for i in 9:
		var a := PI * i / 8.0
		lamp.append([0.15 * sin(a), GAL + LENS_Y - 0.24 * cos(a)] + ([Color.WHITE] if i == 0 else []))
	P.lathe(RV._s(k, "lh_lamp"), lamp, Vector3.ZERO, 16)
	# the railing round the gallery: posts every 15 degrees, a top rail and a middle one
	var rs := RV._s(k, pl["rail"])
	var rc: Color = pl["rail_col"]
	for i in 24:
		var a := TAU * i / 24.0
		RV._rod(rs, _p(RAIL_R, a, GAL), _p(RAIL_R, a, GAL + 1.05), 0.032, rc, 8)
	for y: float in [GAL + 1.07, GAL + 0.55]:
		var pr := []
		for i in 10:
			var a := TAU * i / 9.0
			pr.append([RAIL_R + cos(a) * 0.034, y + sin(a) * 0.034] + ([rc] if i == 0 else []))
		P.lathe(rs, pr, Vector3.ZERO, 84)


# The two beams: soft cones out of the lens along +x and -x (UV.x: 0 at the lens, 1 at the far end).
static func _beam_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 16
	var segs := 8
	var len := 12.0
	for dirn: float in [1.0, -1.0]:
		for i in segs:
			var t0 := float(i) / segs
			var t1 := float(i + 1) / segs
			var x0 := 0.5 + t0 * len
			var x1 := 0.5 + t1 * len
			var r0 := 0.38 + t0 * 1.9
			var r1 := 0.38 + t1 * 1.9
			for j in sides:
				var a0 := TAU * j / sides
				var a1 := TAU * (j + 1) / sides
				var p00 := Vector3(x0 * dirn, cos(a0) * r0, sin(a0) * r0)
				var p01 := Vector3(x0 * dirn, cos(a1) * r0, sin(a1) * r0)
				var p10 := Vector3(x1 * dirn, cos(a0) * r1, sin(a0) * r1)
				var p11 := Vector3(x1 * dirn, cos(a1) * r1, sin(a1) * r1)
				var out := Vector3(0, cos((a0 + a1) * 0.5), sin((a0 + a1) * 0.5))
				RV._uvtri(st, p00, p10, p11, Vector2(t0, 0), Vector2(t1, 0), Vector2(t1, 0), Color.WHITE, out)
				RV._uvtri(st, p00, p11, p01, Vector2(t0, 0), Vector2(t1, 0), Vector2(t0, 0), Color.WHITE, out)
	st.generate_normals()
	st.index()
	return st.commit()


# ---------------------------------------------------------------- materials


# The beams: unshaded, premultiplied (pure light added), brightest near the lens and fading out along their length,
# and only where the cone's side faces you (its edges and anything seen end-on stay faint: no flash as it sweeps by).
const BEAM_SHADER := """
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float speed = 0.45;
uniform float strength = 0.09;
uniform vec3 tint = vec3(1.0, 0.92, 0.72);
varying float along;
void vertex() {
	float a = TIME * speed;
	float c = cos(a);
	float s = sin(a);
	VERTEX = vec3(c * VERTEX.x - s * VERTEX.z, VERTEX.y, s * VERTEX.x + c * VERTEX.z);
	NORMAL = vec3(c * NORMAL.x - s * NORMAL.z, NORMAL.y, s * NORMAL.x + c * NORMAL.z);
	along = UV.x;
}
void fragment() {
	float face = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float a = strength * smoothstep(0.0, 0.05, along) * pow(clamp(1.0 - along, 0.0, 1.0), 1.6) * face * face;
	ALBEDO = pow(max(tint, vec3(0.0)), vec3(2.2)) * a;
	ALPHA = 0.0;
}
"""

# The lamp in the lens: steady, unshaded, under the glow threshold.
const LAMP_SHADER := """
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform float lamp = 0.8;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	// (a woven mantle: hottest where you look straight into it, its weave and pleats showing toward the edge)
	float face = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float a = atan(lp.z, lp.x);
	float px = length(fwidth(lp));
	float pleat = 0.5 + 0.5 * cos(a * 24.0);
	float weave = mix(0.5, 0.5 + 0.5 * sin(lp.y * 1400.0) * sin(a * 130.0), 1.0 - smoothstep(0.0007, 0.002, px));
	vec3 c = mix(vec3(0.98, 0.62, 0.26), vec3(1.0, 0.90, 0.68), smoothstep(0.05, 0.75, face));
	c *= 1.0 - (0.16 * pleat + 0.12 * weave) * (1.0 - 0.75 * face);
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2)) * lamp;
}
"""

static var _mats := {}
static var _shaders := {}


static func material(m: String, look := 0) -> Material:
	var pl := pal(look)
	var key := m
	if m in ["lh_lens", "lh_beam", "lh_lamp", "lh_glass", "lh_halo"]:
		key = "%s_%d" % [m, int(pl["lit"]) * 2 + (1 if look == 2 else 0)] if m != "lh_beam" else "%s_%d" % [m, look]
	if _mats.has(key):
		return _mats[key]
	var lit: bool = pl["lit"]
	var out: Material
	match m:
		"gilt", "lh_halo":
			var sm := ShaderMaterial.new()
			var code := K.GILT
			if m == "lh_halo":
				code = code.replace("EMISSION = col * env * 0.38;", "EMISSION = col * env * 0.38 + col * extra;").replace("void fragment() {", "uniform float extra = 0.0;\nvoid fragment() {")
			sm.shader = _shader(m, code)
			if m == "lh_halo":
				sm.set_shader_parameter("extra", 0.3 if lit else 0.08)
			out = sm
		"lh_lens":
			var sm := ShaderMaterial.new()
			sm.shader = _shader(m, B13.LENS)
			sm.set_shader_parameter("speed", SPEED)
			sm.set_shader_parameter("glow", 0.55 if lit else (0.16 if look == 2 else 0.22))
			out = sm
		"lh_ribs":
			var sm := ShaderMaterial.new()
			sm.shader = _shader(m, B13.rib_code(K.GILT))
			sm.set_shader_parameter("speed", SPEED)
			out = sm
		"lh_beam":
			var sm := ShaderMaterial.new()
			sm.shader = _shader(m, BEAM_SHADER)
			sm.set_shader_parameter("speed", SPEED)
			sm.set_shader_parameter("strength", pl["beam"])
			sm.set_shader_parameter("tint", Vector3(1.0, 0.92, 0.72))
			out = sm
		"lh_lamp":
			var sm := ShaderMaterial.new()
			sm.shader = _shader(m, LAMP_SHADER)
			sm.set_shader_parameter("lamp", 0.85 if lit else 0.7)
			out = sm
		"lh_glass":
			var g := StandardMaterial3D.new()
			g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			g.albedo_color = Color(0.84, 0.91, 0.95, 0.16)
			g.roughness = 0.06
			g.metallic_specular = 0.7
			g.cull_mode = BaseMaterial3D.CULL_DISABLED
			if lit:
				g.emission_enabled = true
				g.emission = Color(1.0, 0.8, 0.52)
				g.emission_energy_multiplier = 0.22
			out = g
		_:
			out = RV._mat(m)
	_mats[key] = out
	return out


# Every material the lighthouse draws with that the village kit doesn't (for fx_warmup.gd).
static func materials() -> Array:
	var out := [material("gilt"), material("lh_ribs")]
	for look in 4:
		for m: String in ["lh_lens", "lh_beam", "lh_lamp", "lh_glass", "lh_halo"]:
			var mm := material(m, look)
			if not out.has(mm):
				out.append(mm)
	return out


static func _shader(key: String, code: String) -> Shader:
	if not _shaders.has(key):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(code)
		_shaders[key] = sh
	return _shaders[key]
