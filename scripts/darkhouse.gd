# The Darkhouse (hollow_buildings.gd kind "darkhouse"; Ted, Dec 15: "Is there the equivalent of a Lighthouse, but it
# would be a Darkhouse, for the Demon team? The structure would be festering and decaying with evil, and it could put
# out 'darkness rays' that blind any angel in the path, temporarily? Or it could spit out flames instead of light?").
# The Lighthouse of the Faithful's (lighthouse.gd) hellish twin, a little squatter, CLIMBABLE from its door to the gallery.
#
#   the plinth   a drum of black rubble 3.8 m across the middle, ringed with rotten boulders, puddles of ooze on its
#                terrace (PL); five steps up its front (an invisible ramp along their nosings is what you walk on)
#   the tower    round, 8.7 m from the terrace to the gallery (GAL), tapering from R_B to R_T round a plain shaft R_IN
#                across; its masonry is rotten (the DK_STONE shader: blocks crumbled and fallen out, cracks, mould, and
#                ooze welling out of the joints and running down the stones, faintly lit from inside); two rusted iron
#                hoops (HOOPS) hold it together, and four giant rib bones (RIBS) clutch it from the terrace up
#   the door     DoorKit, charred oak, propped open inward, in a stone portal with iron horns and a skull in its gable
#   the windows  four, up the stair (WIN_PHI), open (a crouched demon gets out of any), a skull for each keystone
#   the stair    the lighthouse's spiral: 48 stone treads (20 degrees each) round a central column; an invisible helical
#                ramp along their nosings is what you walk on (22-47 degrees from the wall to the column: under the
#                player's 50-degree floor limit), the same pitch the lighthouse's was walk-tested at
#   the top      the stair comes up through the gallery floor (the well's low edge has a stone parapet); the lantern is
#                a twelve-sided iron CAGE (a low stone wall, bars, a few smoked shards of what glass was left) with an
#                open doorway onto the gallery; an iron onion dome with spikes, two great horns and a crooked spire
#                ringed with thorns (where the lighthouse has its halo); a railing of iron posts with spiked tips
#   the heart    on the column, in an iron cradle: a dark heart with live veins (DK_HEART, a slow, gentle beat), and
#                one dim light in it (no specular, no fog, no shadows)
#   the beam     a sweeping cone out of the heart, tipped down to rake the ground round the tower (TILT, H_HALF, V_HALF,
#                RANGE), turning once every PERIOD seconds by the WALL CLOCK (as rides.gd's rides do: the same angle on
#                every screen with nothing sent). The piece's "beam" picks its kind: "dark" (default; an inky, smoky
#                cone, blend_mix, DARK_BEAM) or "flame" (a cone of fire, premultiplied, FLAME_BEAM). Both thin out
#                near the camera, to nothing at their sides (BEAM_ACROSS) and where they meet the ground, so nothing flashes as one sweeps
#                over you.
#   blinding     main.gd `_tick_darkhouses` -> tick_blind(): OUR OWN angel's head in a beam (hits(): the cone, then a
#                line of sight that only scenery blocks) puts dark_blind.gd over this screen for BLIND_TIME, eased in
#                and out (never a flash), at most once every COOLDOWN. Nothing is sent and nobody else's position is
#                looked at, so it can never tell an angel where a disguised demon is; demons are never blinded.
#   Every number below the beam's is a FIRST GUESS for the group to try (range, cone, blind time, cooldown, speed).
#
# Looks: 0 festering basalt, blood ooze; 1 bile-green rot; 2 charred bone-ash, ember ooze; 3 the black vigil (lit: the
# heart, the ooze and the beam stronger). build() is the same for all four.
# The geometry follows lighthouse.gd's: everything round is drawn on one list of angles (angles(): every 5 degrees plus
# each opening's edges), so walls, floors, the deck and the terrace meet corner to corner. Stone is drawn with the
# village kit's SurfaceTools in our own DK_STONE shader; bone, iron and horn with the Den's kit and its PARTS shader
# (demon_den.gd). Drawn in dress() (looks only, no_collide); build() gives every solid its own box, cylinder or hull.
# The script is also the beam's node (as rides.gd is the ride's): dress() adds one, "DarkBeam", that turns itself.
extends Node3D

const RV = preload("res://scripts/refined_village_a.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")
const DK = preload("res://scripts/door_kit.gd")
const K = preload("res://scripts/house_kit.gd")
const DD = preload("res://scripts/demon_den.gd")
const DenSkull = preload("res://scripts/den_skull.gd")
const StoneGlsl = preload("res://scripts/stone_glsl.gd")
const MossGlsl = preload("res://scripts/moss_glsl.gd")

const LOOKS := ["Darkhouse (festering basalt, blood ooze)", "Darkhouse (bile-green rot)",
	"Darkhouse (charred bone-ash, embers)", "Darkhouse (the black vigil, lit)"]
const BEAMS := ["dark", "flame"]

const PL := 0.9              # the terrace, the tower's floor and its door sill
const GAL := 9.6             # the gallery and lantern floor (the deck's top)
const R_IN := 1.6            # the shaft inside
const R_B := 2.6             # the outside at the foot...
const R_T := 2.05            # ...and at the gallery
const DECK_T := 0.25
const DECK_R := 3.05
const COL_R := 0.28          # the stair's central column
const TER_R := 3.8           # the plinth drum / terrace
const SEAM := PI * 1.5
# the stair: N_ST treads of STEP_A from PHI0 (the first riser), RISE each. 48 treads end it at the back (340 degrees),
# where the gallery floor's stairwell (OPEN0 round to 360) is, as the lighthouse's 66 do.
const STEP_A := PI / 9.0
const PHI0 := PI * 2.0 / 3.0
const N_ST := 48
const RISE := (GAL - PL) / N_ST
const SOFFIT := 0.36
const OPEN0 := PI * 7.0 / 12.0
const WIN_PHI := [250.0, 470.0, 630.0, 760.0]
const WIN_HO := 0.31
const WIN_HI := 0.475
const WIN_H := 1.0
const WIN_SILL := 0.6
const DOOR_PHI := PI * 0.5   # the front (+z)
const DOOR_HW := 0.55
const DOOR_H := 2.3
const DOOR_R := 2.35
const HOOPS := [[4.25, 4.4], [5.78, 5.92]]   # (clear of every opening and the portal)
const RIBS := [145.0, 200.0, 305.0, 355.0]   # degrees round (clear of the door and windows)
# the lantern cage: twelve sides (side s faces s * 30 degrees)
const LAN_AO := 1.9
const LAN_AI := 1.78
const LAN_AM := 1.84
const LAN_PARA := 0.8
const LAN_TOP := 2.7         # (over GAL) the cornice's underside
const GDOOR_SIDE := 2
const GDOOR_H := 2.1
const RAIL_R := 2.95
const HEART_Y := 1.55        # (over GAL) the heart's middle: the beam's apex

# ---- the beam and the blinding (FIRST GUESSES, all of them)
const PERIOD := 16.0         # seconds a turn (the lighthouse's is 14)
const TILT := deg_to_rad(20.0)     # the cone's axis, down from level
const H_HALF := deg_to_rad(7.0)    # its half-width across...
const V_HALF := deg_to_rad(12.0)   # ...and up and down (a flat fan that rakes the ground ~15 to ~30 m out)
const RANGE := 30.0          # metres along the axis
const R0 := 0.35             # the cone's radius at the heart
const BLIND_TIME := 2.0      # seconds (dark_blind.gd eases in and out inside it)
const COOLDOWN := 12.0       # seconds before the same angel can be blinded again (about once a sweep)
# "Drinks daylight" (Ted, Dec 22: "a circling 'beam of darkness'... I want the beam to be the real killer"): the same beam,
# wider and longer, drawn by darkhouse_gloom.gd. hits() counts exactly this. First guesses.
const DAY_H := deg_to_rad(12.0)
const DAY_V := deg_to_rad(17.0)   # (its top edge is nearly level: from the ground it stands up against the sky)
const DAY_RANGE := 42.0
const DAY_BACK := 1.6        # (its cone comes to a point this far behind the heart: 34 cm across at the heart, as R0)
const START := 2.4           # metres out from the heart that walls begin to count (clear of its own lantern)
const AXIS := Vector3(0.9396926, -0.3420201, 0.0)   # (cos TILT, -sin TILT, 0): the cone's axis in the beam node
const UPV := Vector3(0.3420201, 0.9396926, 0.0)     # (sin TILT, cos TILT, 0): its "up", square to the axis


static func looks() -> Array:
	return LOOKS


static func pal(look: int) -> Dictionary:
	match look:
		1:
			return {"wall": Color(0.31, 0.33, 0.28), "dress": Color(0.36, 0.37, 0.32), "floor": Color(0.3, 0.31, 0.27),
				"tread": Color(0.34, 0.35, 0.3), "drum": Color(0.25, 0.26, 0.22), "rock": Color(0.24, 0.25, 0.21),
				"ooze": Color(0.3, 0.38, 0.05), "ooze_glow": Color(0.55, 0.95, 0.12), "glow": 0.3,
				"rot_d": Color(0.1, 0.14, 0.05), "rot_l": Color(0.26, 0.31, 0.1), "iron": Color(0.22, 0.21, 0.18),
				"bone": Color(0.58, 0.56, 0.42), "vein": Color(0.5, 0.95, 0.15), "heart_glow": 0.55, "lamp": Color(0.5, 0.9, 0.25),
				"lamp_e": 0.55, "dark": Color(0.02, 0.03, 0.0), "dark_k": 0.5, "flame_k": 0.5, "door": Color(0.17, 0.17, 0.13, 0.4)}
		2:
			return {"wall": Color(0.5, 0.47, 0.43), "dress": Color(0.56, 0.52, 0.47), "floor": Color(0.42, 0.39, 0.36),
				"tread": Color(0.47, 0.44, 0.4), "drum": Color(0.35, 0.32, 0.3), "rock": Color(0.3, 0.28, 0.26),
				"ooze": Color(0.18, 0.06, 0.02), "ooze_glow": Color(1.0, 0.42, 0.08), "glow": 0.5,
				"rot_d": Color(0.1, 0.09, 0.08), "rot_l": Color(0.22, 0.2, 0.18), "iron": Color(0.17, 0.15, 0.14),
				"bone": Color(0.7, 0.66, 0.55), "vein": Color(1.0, 0.45, 0.08), "heart_glow": 0.6, "lamp": Color(1.0, 0.5, 0.2),
				"lamp_e": 0.6, "dark": Color(0.03, 0.02, 0.015), "dark_k": 0.5, "flame_k": 0.55, "door": Color(0.12, 0.09, 0.07, 0.4)}
		3:
			return {"wall": Color(0.19, 0.17, 0.18), "dress": Color(0.25, 0.22, 0.22), "floor": Color(0.21, 0.19, 0.19),
				"tread": Color(0.24, 0.22, 0.21), "drum": Color(0.16, 0.15, 0.15), "rock": Color(0.15, 0.14, 0.14),
				"ooze": Color(0.36, 0.02, 0.03), "ooze_glow": Color(0.95, 0.1, 0.05), "glow": 0.8,
				"rot_d": Color(0.08, 0.07, 0.04), "rot_l": Color(0.2, 0.17, 0.08), "iron": Color(0.19, 0.17, 0.16),
				"bone": Color(0.6, 0.53, 0.42), "vein": Color(1.0, 0.1, 0.06), "heart_glow": 1.1, "lamp": Color(1.0, 0.22, 0.12),
				"lamp_e": 0.9, "dark": Color(0.02, 0.0, 0.03), "dark_k": 0.62, "flame_k": 0.65, "door": Color(0.13, 0.1, 0.09, 0.4)}
	return {"wall": Color(0.21, 0.19, 0.2), "dress": Color(0.27, 0.24, 0.24), "floor": Color(0.23, 0.21, 0.21),
		"tread": Color(0.26, 0.24, 0.23), "drum": Color(0.17, 0.16, 0.16), "rock": Color(0.16, 0.15, 0.15),
		"ooze": Color(0.33, 0.02, 0.03), "ooze_glow": Color(0.9, 0.08, 0.05), "glow": 0.5,
		"rot_d": Color(0.08, 0.07, 0.04), "rot_l": Color(0.21, 0.18, 0.08), "iron": Color(0.2, 0.18, 0.17),
		"bone": Color(0.6, 0.53, 0.42), "vein": Color(0.95, 0.08, 0.06), "heart_glow": 0.6, "lamp": Color(1.0, 0.22, 0.12),
		"lamp_e": 0.6, "dark": Color(0.02, 0.0, 0.03), "dark_k": 0.5, "flame_k": 0.55, "door": Color(0.15, 0.11, 0.09, 0.4)}


# ---------------------------------------------------------------- the lines everything is drawn and built from

static func r_out(y: float) -> float:
	return lerpf(R_B, R_T, clampf((y - PL) / (GAL - PL), 0.0, 1.0))


static func _p(r: float, a: float, y: float) -> Vector3:
	return Vector3(cos(a) * r, y, sin(a) * r)


static func _rad(a: float) -> Vector3:
	return Vector3(cos(a), 0.0, sin(a))


static func _tan(a: float) -> Vector3:
	return Vector3(-sin(a), 0.0, cos(a))


# Facing out from the tower at angle a (z out, y up).
static func _face_out(a: float) -> Basis:
	var z := _rad(a)
	return Basis(Vector3.UP.cross(z), Vector3.UP, z)


static func ramp_y(a: float) -> float:
	return PL + ((a - PHI0) / STEP_A + 1.0) * RISE


static func soffit_y(a: float) -> float:
	return maxf(ramp_y(a) - SOFFIT, PL)


static func sill(phi_deg: float) -> float:
	return PL + (deg_to_rad(phi_deg) - PHI0) / STEP_A * RISE + WIN_SILL


static var _opens_c := []
static var _ang_c := []
static var _rows_c := []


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


# The wall's courses of cells: the terrace, every opening's sill and head, the deck's underside and top.
static func rows() -> Array:
	if not _rows_c.is_empty():
		return _rows_c
	var y := [PL, GAL - DECK_T, GAL]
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


static func _span(t: float, d0: float, d1: float) -> Array:
	var out := []
	for x: float in angles():
		var d := angle_difference(t, x)
		if d >= d0 - 0.00003 and d <= d1 + 0.00003:
			out.append(t + d)
	out.sort()
	return out


# The door (DoorKit, the same spec in build() and dress()): charred oak, iron-bound, propped open inward.
static func front_door(look: int) -> Dictionary:
	var pl := pal(look)
	return DK.make({"at": Vector3(0.0, PL, DOOR_R), "along": Vector3.RIGHT, "out": Vector3.BACK, "w": DOOR_HW * 2.0, "h": DOOR_H,
		"wall": 0.3, "style": "oak", "leaves": 1, "hinge": 1.0, "swing": -1.0, "open": -1.0, "exterior": true, "frame": "heavy",
		"hinges": "heavy", "hardware": "ring", "col": pl["door"], "frame_col": (pl["door"] as Color).darkened(0.2), "metal": Color(0.1, 0.09, 0.085),
		"avoid": [[DOOR_HW, 3.0, -3.0, -0.15], [-3.0, -DOOR_HW, -3.0, -0.15]],
		"mats": {"leaf": "planks", "frame": "planks", "iron": "door_iron", "brass": "door_iron", "glass": "door_iron"}})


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
	var cyl := CylinderShape3D.new()
	cyl.radius = TER_R
	cyl.height = PL
	b.shapes.append([cyl, Transform3D(Basis(), Vector3(0, PL * 0.5, 0))])
	var zt := sqrt(TER_R * TER_R - 0.8 * 0.8) - 0.05
	var ramp := PackedVector3Array()
	for x: float in [-0.8, 0.8]:
		ramp.append_array([Vector3(x, 0.0, TER_R + 1.5), Vector3(x, PL, TER_R), Vector3(x, 0.0, zt), Vector3(x, PL, zt)])
	_hull(b, Array(ramp))
	for rk: Array in _rocks():
		_hull(b, rk[3])
	_wall_hulls(b)
	# the column (on up as the heart's pedestal) and the heart in its cradle
	var col := CylinderShape3D.new()
	col.radius = COL_R
	col.height = GAL + 0.95 - PL
	b.shapes.append([col, Transform3D(Basis(), Vector3(0, (PL + GAL + 0.95) * 0.5, 0))])
	var heart := CylinderShape3D.new()
	heart.radius = 0.55
	heart.height = 1.3
	b.shapes.append([heart, Transform3D(Basis(), Vector3(0, GAL + HEART_Y, 0))])
	# the stair's ramp along the nosings (one smooth helicoid trimesh, solid from both sides), then the last tread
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
	b.shapes.append([tm, Transform3D()])
	var pts2 := []
	for r: float in [COL_R, R_IN]:
		for aa: float in [a_end, a_end + STEP_A * 0.5, a_end + STEP_A]:
			pts2.append(_p(r, aa, GAL))
			pts2.append(_p(r, aa, GAL - 0.3))
	_hull(b, pts2)
	# the deck: the gallery ring and the floor beside the stairwell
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
	var pw := _well_wall()
	b.cbox(pw[0], pw[1], pw[2])
	# the cage: each side a box (over the doorway only above its head), its corner posts, the cornice and dome as one hull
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
			roof.append(_p(2.2, c, y))
	for p: Array in _dome_prof():
		for i in 12:
			roof.append(_p(float(p[0]), TAU * i / 12.0, GAL + LAN_TOP + 0.15 + float(p[1])))
	_hull(b, roof)
	# the gallery railing
	for i in 24:
		var am := TAU * (i + 0.5) / 24.0
		var chord := 2.0 * RAIL_R * sin(PI / 24.0)
		b.cbox(_rad(am) * RAIL_R * cos(PI / 24.0) + Vector3.UP * (GAL + 0.6), Vector3(chord, 1.2, 0.08), Basis(_tan(am), Vector3.UP, _rad(am)))
	# the ribs' feet on the terrace (above 2.4 m they lie on the wall)
	for a: float in RIBS:
		var hp := []
		for q: Array in _rib_path(deg_to_rad(a)):
			var at: Vector3 = q[0]
			if at.y > PL + 2.4:
				break
			var rad: float = q[1]
			for d: Vector3 in [Vector3(rad, 0, 0), Vector3(-rad, 0, 0), Vector3(0, 0, rad), Vector3(0, 0, -rad)]:
				hp.append(at + d)
		if hp.size() >= 4:
			_hull(b, hp)
	for bx: Array in _portal_boxes():
		b.solid(bx[0], bx[1])
	DK.collide(b, front_door(look))
	b.lo = b.lo.min(Vector3(-4.95, 0.0, -4.95))
	b.hi = b.hi.max(Vector3(4.95, GAL + LAN_TOP + 4.4, TER_R + 1.55))


static func _hull(b, pts: Array) -> void:
	var sh := ConvexPolygonShape3D.new()
	sh.points = PackedVector3Array(pts)
	b.shapes.append([sh, Transform3D()])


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
	var step := deg_to_rad(15.0)
	for i in 24:
		var a0 := step * i
		var a1 := step * (i + 1)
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


static func _well_wall() -> Array:
	var d := _rad(OPEN0)
	var t := _tan(OPEN0)
	var r0 := COL_R + 0.03
	var r1 := 1.8
	return [d * (r0 + r1) * 0.5 - t * 0.11 + Vector3.UP * (GAL + 0.5), Vector3(0.16, 1.0, r1 - r0), Basis(t, Vector3.UP, d)]


static func _portal_boxes() -> Array:
	return [[Vector3(-0.92, PL - 0.03, 2.1), Vector3(-0.62, PL + 2.45, 2.7)], [Vector3(0.62, PL - 0.03, 2.1), Vector3(0.92, PL + 2.45, 2.7)],
		[Vector3(-1.02, PL + 2.45, 2.1), Vector3(1.02, PL + 2.72, 2.76)]]


# The onion dome's profile [r, height over its foot], from the foot up.
static func _dome_prof() -> Array:
	var out := []
	for i in 13:
		var t := float(i) / 12.0
		var r := 2.0 * (1.0 + 0.12 * sin(t * PI * 1.1)) * pow(cos(t * PI * 0.5), 1.25)
		out.append([r if i < 12 else 0.0, 1.55 * sin(t * PI * 0.5)])
	return out


# A rib's line up the tower at angle a: [[place, radius], ...] from its foot on the terrace to its claw tip.
static func _rib_path(a: float) -> Array:
	var out := []
	var n := 14
	for i in n + 1:
		var u := float(i) / n
		var y := PL - 0.05 + u * 6.2
		var bow := 0.95 * pow(1.0 - smoothstep(0.0, 0.45, u), 1.3) + 0.42 * smoothstep(0.82, 1.0, u)   # (out at the foot, hugging, the tip curls out)
		var rad := lerpf(0.17, 0.045, pow(u, 1.4))
		var r := r_out(y) + rad + 0.05 + bow
		var drift := 0.22 * u * u   # (bent a little round the tower, as a rib curves)
		out.append([_p(r, a + drift / r_out(y), y), rad])
	return out


# The boulders round the plinth: [middle, radii, seed, hull points, rings]. The same for every look.
static var _rocks_c := []


static func _rocks() -> Array:
	if not _rocks_c.is_empty():
		return _rocks_c
	var rng := RandomNumberGenerator.new()
	rng.seed = 66613
	var out := []
	var rings := [[24, 3.8, 4.35, 0.5, 0.95], [14, 4.45, 4.75, 0.3, 0.55]]
	for rg: Array in rings:
		var cnt: int = rg[0]
		for i in cnt:
			var a := TAU * (i + rng.randf_range(-0.3, 0.3)) / cnt
			var ar := rng.randf_range(float(rg[1]), float(rg[2]))
			if absf(angle_difference(DOOR_PHI, a)) < deg_to_rad(23.0 if ar < 4.4 else 19.0):
				continue
			var s := rng.randf_range(float(rg[3]), float(rg[4]))
			var rad := Vector3(s * rng.randf_range(0.85, 1.3), s * rng.randf_range(0.55, 0.9), s * rng.randf_range(0.85, 1.2))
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


static func _rock_pts(c: Vector3, rad: Vector3, yaw: float, seed: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var lat := 7
	var lon := 11
	var out := []
	for i in lat + 1:
		var th := PI * i / lat
		var ring := []
		var nn := 1 if i == 0 or i == lat else lon
		for j in nn:
			var ph := yaw + TAU * j / lon + (0.25 if i % 2 == 1 else 0.0)
			var k := rng.randf_range(0.78, 1.14)
			var flat := 1.0 - 0.25 * smoothstep(0.5, 1.0, th / PI)
			ring.append(c + Vector3(cos(ph) * sin(th) * rad.x * k, -cos(th) * rad.y * (k if i > 0 else 1.0) * flat, sin(ph) * sin(th) * rad.z * k))
		out.append(ring)
	return out


# ---------------------------------------------------------------- dress(): the look

static var _cache := {}


# The mesh lists for a look: [[bucket, mesh], ...] (stone kit and Den kit together), and the heart's.
static func _made(look: int) -> Array:
	if not _cache.has(look):
		var pl := pal(look)
		var k := {}    # village-kit buckets (stone), finished by RV._finish
		var kd := {}   # Den-kit buckets (iron, bone, tooth, horn, ooze), finished as the Den's are
		var rng := RandomNumberGenerator.new()
		rng.seed = 6660
		_plinth(k, kd, pl, rng)
		_tower(k, pl)
		_trims(k, kd, pl, rng)
		_ribs(kd, pl)
		_stair(k, kd, pl, rng)
		_deck(k, pl)
		_lantern(k, kd, pl, rng)
		DK.draw(k, front_door(look))
		var hk := {}
		_heart(hk, pl)
		_cache[look] = [RV._finish(k) + _den_finish(kd), _den_finish(hk), _beam_mesh()]
	return _cache[look]


static func _den_finish(kd: Dictionary) -> Array:
	var out := []
	var names: Array = kd.keys()
	names.sort()
	for m: String in names:
		var st: SurfaceTool = kd[m]
		st.index()
		st.generate_normals()
		var mesh := st.commit()
		if mesh.get_surface_count() > 0:
			out.append([m, mesh])
	return out


static func dress(root: Node3D, look: int) -> void:
	look = clampi(look, 0, 3)
	var pl := pal(look)
	var made := _made(look)
	for e: Array in made[0]:
		var mi := MeshInstance3D.new()
		mi.name = "Darkhouse" + str(e[0]).capitalize().replace(" ", "")
		mi.mesh = e[1]
		mi.material_override = material(e[0], look)
		mi.set_meta("no_collide", true)
		mi.set_meta("no_grime", true)
		if e[0] == "dk_glass":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	var node = load("res://scripts/darkhouse.gd").new()
	node.name = "DarkBeam"
	node._look = look
	node.position = Vector3(0, GAL + HEART_Y, 0)
	node.add_to_group("darkhouse_beam")
	for e: Array in made[1]:
		var hm := MeshInstance3D.new()
		hm.name = "DarkHeart" + str(e[0]).capitalize().replace(" ", "")
		hm.mesh = e[1]
		hm.material_override = material(e[0], look)
		hm.set_meta("no_collide", true)
		hm.set_meta("no_grime", true)
		node.add_child(hm)
	var cone := MeshInstance3D.new()
	cone.name = "BeamCone"
	cone.mesh = made[2]
	cone.set_meta("no_collide", true)
	cone.set_meta("no_grime", true)
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cone.custom_aabb = AABB(Vector3(-RANGE, -RANGE, -RANGE), Vector3(RANGE, RANGE, RANGE) * 2.0)   # (it turns in its node)
	node.add_child(cone)
	var lamp := OmniLight3D.new()   # (one dim light in the heart: no specular, no fog, no shadows)
	lamp.name = "HeartLight"
	lamp.light_color = pl["lamp"]
	lamp.light_energy = pl["lamp_e"]
	lamp.omni_range = 7.0
	lamp.light_specular = 0.0
	lamp.light_volumetric_fog_energy = 0.0
	node.add_child(lamp)
	root.add_child(node)
	node.set_kind("dark")


# A placed piece's "beam": "dark" (the default) or "flame". Called by main.gd and editor.gd after make().
static func set_beam(root: Node, kind) -> void:
	if root == null or not root.has_node("DarkBeam"):
		return
	root.get_node("DarkBeam").set_kind(str(kind) if str(kind) in BEAMS else "dark")


# A placed piece's "gloom": the tower drinks the daylight (darkhouse_gloom.gd; Ted, Dec 22): its beam becomes a wider,
# longer shaft of night (the DAY_ numbers), in what is drawn and in what it blinds alike. Off = nothing added or changed.
# `building`: in Creative, where walls come and go, it keeps looking for them (darkhouse_walls.gd).
static func set_gloom(root: Node, on: bool, building := false) -> void:
	if root == null or not root.has_node("DarkBeam") or root.has_node("Gloom") == on:
		return
	root.get_node("DarkBeam").set_deep(on)
	if on:
		var g: Node3D = load("res://scripts/darkhouse_gloom.gd").make()
		g.walls.keep_asking = building
		root.add_child(g)
	else:
		root.get_node("Gloom").free()


static func clean_beam(kind) -> String:
	return "flame" if str(kind) == "flame" else "dark"


# ---- helpers (the village kit's, as lighthouse.gd uses them)

static func _quv(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2, col: Color, out: Vector3) -> void:
	RV._uvtri(st, a, b, c, ua, ub, uc, col, out)
	RV._uvtri(st, a, c, d, ua, uc, ud, col, out)


static func _tri_ok(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color, out: Vector3) -> void:
	if (b - a).cross(c - a).length() < 1e-7:
		return
	CP._tri(st, a, b, c, col, out)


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


static func _ring_samples(r: float) -> Array:
	var out := []
	for a: float in angles():
		out.append([a, r])
	out.append([float(angles()[0]) + TAU, r])
	return out


# An upright ring band on the listed angles (UV: metres round at uv_r and up), facing out (or in).
static func _band(st: SurfaceTool, r0: float, r1: float, y0: float, y1: float, col: Color, inward: bool, uv_r: float) -> void:
	var ang := angles()
	var n := ang.size()
	var slope := (r0 - r1) / maxf(y1 - y0, 0.0001)
	P.grp(st)
	for i in n:
		var a0: float = ang[i]
		var a1: float = ang[i + 1] if i + 1 < n else float(ang[0]) + TAU
		var am := (a0 + a1) * 0.5
		var out := -_rad(am) if inward else _rad(am) + Vector3.UP * slope
		var u0 := wrapf(a0 - SEAM, 0.0, TAU) * uv_r
		var u1 := u0 + (a1 - a0) * uv_r
		_quv(st, _p(r0, a0, y0), _p(r0, a1, y0), _p(r1, a1, y1), _p(r1, a0, y1), Vector2(u0, y0), Vector2(u1, y0), Vector2(u1, y1), Vector2(u0, y1), col, out)
	P.grp0(st)


# A turned ring over part of the way round (a0 to a1), the profile [r, y] traced so it faces out, its ends capped into
# `cap` (UV on the faces: metres round at uv_r and along the profile).
static func _arc_lathe(st: SurfaceTool, prof: Array, a0: float, a1: float, n: int, col: Color, uv_r: float, cap: SurfaceTool) -> void:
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
			var u0 := (b0 - a0) * uv_r
			var u1 := (b1 - a0) * uv_r
			_quv(st, _p(r0, b0, y0), _p(r1, b0, y1), _p(r1, b1, y1), _p(r0, b1, y0), Vector2(u0, s), Vector2(u0, s + ds), Vector2(u1, s + ds), Vector2(u1, s), col, out)
		s += ds
	P.grp0(st)
	for e: Array in [[a0, -1.0], [a1, 1.0]]:
		var aa: float = e[0]
		RV._poly(cap, prof.map(func(p: Array) -> Vector3: return _p(float(p[0]), aa, float(p[1]))), col.darkened(0.04), _tan(aa) * float(e[1]))


# ---- the plinth: the rubble drum, the terrace, the steps, the boulders, puddles of ooze, a few skulls

static func _plinth(k: Dictionary, kd: Dictionary, pl: Dictionary, rng: RandomNumberGenerator) -> void:
	var sw := RV._s(k, "dk_wall")
	_band(sw, TER_R, TER_R, 0.0, PL - 0.16, pl["drum"], false, TER_R)
	_band(sw, TER_R, TER_R, PL - 0.16, PL, (pl["drum"] as Color).lightened(0.08), false, TER_R)
	var st := RV._s(k, "dk_stone")
	_flat_strip(st, _ring_samples(r_out(PL)), TER_R, PL, pl["floor"], true)
	var zt := sqrt(TER_R * TER_R - 0.8 * 0.8) - 0.3
	for j in range(1, 5):
		var zf := TER_R + (5 - j) * 0.3
		var c := (pl["floor"] as Color).darkened(rng.randf_range(0.0, 0.1))
		P.hbox(st, Vector3(0, (j - 0.5) * 0.18, (zt + zf) * 0.5), Vector3(1.6, 0.18, zf - zt), c)
	# the boulders: each its own smooth lump, every corner its own shade (the shader moulds their tops)
	var rs := RV._s(k, "dk_rock")
	for rk: Array in _rocks():
		var pts: Array = rk[4]
		var c: Vector3 = rk[0]
		var lat := pts.size() - 1
		var rr := RandomNumberGenerator.new()
		rr.seed = int(rk[2]) + 7
		var base := (pl["rock"] as Color).darkened(rr.randf_range(-0.12, 0.12))
		var shade := {}
		for ring: Array in pts:
			for q: Vector3 in ring:
				shade[q] = base.darkened(rr.randf_range(-0.08, 0.12))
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
						var sw2 := t1
						t1 = t2
						t2 = sw2
					for q: Vector3 in [t0, t1, t2]:
						rs.set_color(shade[q])
						rs.add_vertex(q)
	P.grp0(rs)
	# puddles of ooze on the terrace: low glossy lumps (a centimetre proud), never in the way of the steps or door
	var oz := DD._st(kd, "dk_ooze")
	for i in 6:
		var a := deg_to_rad(130.0 + i * 50.0 + rng.randf_range(-12.0, 12.0))
		var r := rng.randf_range(r_out(PL) + 0.35, TER_R - 0.45)
		var sz := Vector3(rng.randf_range(0.22, 0.42), 0.012, rng.randf_range(0.16, 0.3))
		DD._blob(oz, _p(r, a, PL + 0.002), sz, pl["ooze"], {"lat": 3, "lon": 12, "lump": 0.22, "seed": float(i) * 3.1}, Basis(Vector3.UP, rng.randf() * TAU))
	# skulls among the boulders, as if the tide of ooze left them
	for e: Array in [[200.0, 4.0, 0], [292.0, 4.25, 3], [28.0, 3.95, 2]]:
		var a := deg_to_rad(float(e[0]))
		var at := _p(float(e[1]), a, 0.1)
		var xf := Transform3D(Basis(Vector3.UP, -a + PI * 0.5).rotated(_tan(a), 0.25), at)
		DenSkull.skull(kd, xf, 1.4, int(e[2]))


# ---- the tower: its faces outside and in, and every opening's sides, sill and head

static func _tower(k: Dictionary, pl: Dictionary) -> void:
	var ang := angles()
	var n := ang.size()
	var ys := rows()
	var slope := (R_B - R_T) / (GAL - PL)
	var st := RV._s(k, "dk_wall")
	for inner: bool in [false, true]:
		var ur := R_IN if inner else R_B
		P.grp(st)
		for j in ys.size() - 1:
			var y0: float = ys[j]
			var y1: float = ys[j + 1]
			if not inner and y1 > GAL - DECK_T + 0.0001:
				break
			var ym := (y0 + y1) * 0.5
			var col: Color = (pl["dress"] as Color).lightened(0.05) if inner else pl["wall"]
			var r0 := R_IN if inner else r_out(y0)
			var r1 := R_IN if inner else r_out(y1)
			for i in n:
				var a0: float = ang[i]
				var a1: float = ang[i + 1] if i + 1 < n else float(ang[0]) + TAU
				var am := (a0 + a1) * 0.5
				if _cut(am, ym, inner):
					continue
				var out := -_rad(am) if inner else _rad(am) + Vector3.UP * slope
				var u0 := wrapf(a0 - SEAM, 0.0, TAU) * ur
				var u1 := u0 + (a1 - a0) * ur
				_quv(st, _p(r0, a0, y0), _p(r0, a1, y0), _p(r1, a1, y1), _p(r1, a0, y1), Vector2(u0, y0), Vector2(u1, y0), Vector2(u1, y1), Vector2(u0, y1), col, out)
		P.grp0(st)
	var rv := RV._s(k, "dk_stone")
	for o: Dictionary in _opens():
		var t: float = o["t"]
		var ai: float = o["ai"]
		var ao: float = o["ao"]
		var y0: float = o["y0"]
		var y1: float = o["y1"]
		var dc: Color = pl["dress"]
		var fc: Color = pl["floor"] if o["door"] else dc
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
				CP._quad(rv, _p(R_IN, a_i, ya), _p(r_out(ya), a_o, ya), _p(r_out(yb), a_o, yb), _p(R_IN, a_i, yb), dc.darkened(0.06), face)
			P.grp0(rv)
	_flat_strip(rv, _ring_samples(COL_R), R_IN, PL, pl["floor"], true)


# ---- what stands on the tower's face: the base course, the iron hoops, sills and lintels with skull keystones, the
# portal with its horns and skull, the corbels under the gallery (a few of their lowest stones fallen)

static func _trims(k: Dictionary, kd: Dictionary, pl: Dictionary, rng: RandomNumberGenerator) -> void:
	var st := RV._s(k, "dk_stone")
	var dc: Color = pl["dress"]
	var b0 := r_out(PL)
	var prof := [[b0 - 0.06, PL], [b0 + 0.12, PL], [b0 + 0.12, PL + 0.4], [r_out(PL + 0.55) - 0.02, PL + 0.55]]
	_arc_lathe(RV._s(k, "dk_wall"), prof, DOOR_PHI + 0.3, DOOR_PHI - 0.3 + TAU, 72, dc.darkened(0.08), b0, st)
	# the iron hoops, riveted, holding the rotten stone together
	var ir := DD._st(kd, "iron")
	var ic: Color = pl["iron"]
	for hp: Array in HOOPS:
		var h0: float = hp[0]
		var h1: float = hp[1]
		var ra := r_out(h0)
		var rb := r_out(h1)
		DD._lathe(ir, [[ra - 0.03, h0], [ra + 0.045, h0], [rb + 0.05, (h0 + h1) * 0.5], [rb + 0.045, h1], [rb - 0.03, h1], [ra - 0.03, h0]], Vector3.ZERO, 72, ic)
		for i in 24:
			var a := TAU * (i + 0.5) / 24.0
			var ym := (h0 + h1) * 0.5
			DD._lathe(ir, [[0.03, 0.0], [0.024, 0.014], [0.0, 0.02]], _p(r_out(ym) + 0.045, a, ym), 6, ic.lightened(0.04), _face_out(a) * Basis(Vector3.RIGHT, PI * 0.5))
	# the windows: a sill under, a lintel over, a skull for the keystone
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
			P.hbox(st, _rad(t) * (zc + 0.025) + Vector3.UP * yc, Vector3(WIN_HO * 2.0 + 0.24, h, 0.22), dc.darkened(rng.randf_range(0.0, 0.1)), bas)
		var yk: float = o["y1"]
		var rk := r_out(yk)
		var zk := sqrt(rk * rk - WIN_HO * WIN_HO)
		DenSkull.skull(kd, Transform3D(_face_out(t).rotated(_tan(t), -0.15), _rad(t) * (zk + 0.13) + Vector3.UP * (yk + 0.13)), 0.95, 2 if int(rad_to_deg(t)) % 2 == 0 else 0)
	# the door's portal: pilasters, the entablature, a gable, a skull in it, iron horns off its ends
	for bx: Array in _portal_boxes():
		var p0: Vector3 = bx[0]
		var p1: Vector3 = bx[1]
		P.hbox(st, (p0 + p1) * 0.5, p1 - p0, dc)
	var yb := PL + 2.72
	var yt := PL + 3.18
	var zf := 2.73
	var zb := 2.1
	var A := Vector3(-1.0, yb, zf)
	var B := Vector3(1.0, yb, zf)
	var C := Vector3(0.0, yt, zf)
	P.grp(st)
	CP._tri(st, A, B, C, dc, Vector3.BACK)
	CP._tri(st, A - Vector3(0, 0, zf - zb), B - Vector3(0, 0, zf - zb), C - Vector3(0, 0, zf - zb), dc, Vector3.FORWARD)
	P.grp(st)
	CP._quad(st, A, C, C - Vector3(0, 0, zf - zb), A - Vector3(0, 0, zf - zb), dc.darkened(0.06), Vector3(-0.46, 1.0, 0))
	P.grp(st)
	CP._quad(st, B, C, C - Vector3(0, 0, zf - zb), B - Vector3(0, 0, zf - zb), dc.darkened(0.06), Vector3(0.46, 1.0, 0))
	P.grp0(st)
	DenSkull.skull(kd, Transform3D(Basis(), Vector3(0, PL + 2.93, zf + 0.06)), 1.05, 4)
	var horn := DD._st(kd, "horn")
	for sd: float in [-1.0, 1.0]:
		var pts := []
		var radii := []
		for i in 11:
			var u := float(i) / 10.0
			var a := u * 2.4
			pts.append(Vector3(sd * (0.96 + 0.32 * sin(a) + 0.12 * u), PL + 2.72 + 0.55 * (1.0 - cos(a * 0.8)) + 0.05, 2.45 + 0.18 * u))
			radii.append(lerpf(0.09, 0.012, pow(u, 1.2)))
		DD._sweep(horn, pts, radii, 8, ic.lightened(0.15), {})
	# the corbels: three stones stepping out under the gallery's deck (now and then the lowest has fallen)
	var yd := GAL - DECK_T
	for i in 24:
		var a := TAU * (i + 0.5) / 24.0
		var bas := Basis(_tan(a), Vector3.UP, _rad(a))
		var r0 := r_out(yd) - 0.12
		var steps := [[yd - 0.22, yd, 2.92, 0.26], [yd - 0.46, yd - 0.22, 2.66, 0.23], [yd - 0.68, yd - 0.46, 2.42, 0.2]]
		if i % 5 == 2:
			steps.pop_back()
		for s: Array in steps:
			var r1: float = s[2]
			P.hbox(st, _rad(a) * (r0 + r1) * 0.5 + Vector3.UP * (float(s[0]) + float(s[1])) * 0.5, Vector3(s[3], float(s[1]) - float(s[0]), r1 - r0), dc.darkened(rng.randf_range(0.0, 0.12)), bas)


# ---- the ribs: four great bones from the terrace up the tower, their claws curling off it

static func _ribs(kd: Dictionary, pl: Dictionary) -> void:
	var st := DD._st(kd, "bone")
	for a: float in RIBS:
		var path := _rib_path(deg_to_rad(a))
		var pts := []
		var radii := []
		for q: Array in path:
			pts.append(q[0])
			radii.append(q[1])
		DD._sweep(st, pts, radii, 9, pl["bone"], {"squash": Vector2(1.0, 0.62), "side": _rad(deg_to_rad(a))})


# ---- the stair: treads, risers, the soffit, the column (iron-bound) and the iron cradle at its top

static func _stair(k: Dictionary, kd: Dictionary, pl: Dictionary, rng: RandomNumberGenerator) -> void:
	var st := RV._s(k, "dk_stone")
	var sw := RV._s(k, "dk_wall")
	var sub := 4
	for kk in N_ST:
		var ro := R_IN + (0.02 if kk < N_ST - 1 else 0.0)
		var ri := COL_R - 0.02
		var a0 := PHI0 + kk * STEP_A
		var top := PL + (kk + 1) * RISE
		var below := PL + kk * RISE
		var c := (pl["tread"] as Color).darkened(rng.randf_range(0.0, 0.1))
		var aa := []
		var ss := []
		for s in sub + 1:
			var a := a0 + STEP_A * s / sub
			aa.append(a)
			ss.append(soffit_y(a))
		var pts := []
		for a: float in aa:
			pts.append(_p(ro, a, top))
		for i in range(sub, -1, -1):
			pts.append(_p(ri, aa[i], top))
		RV._poly(st, pts, c, Vector3.UP)
		P.grp(st)
		CP._quad(st, _p(ri, a0, below), _p(ro, a0, below), _p(ro, a0, top), _p(ri, a0, top), c.darkened(0.08), -_tan(a0))
		var sc := (pl["tread"] as Color).darkened(0.2)
		P.grp(sw)
		for i in sub:
			var u0: float = float(aa[i]) * 0.95
			var u1: float = float(aa[i + 1]) * 0.95
			_quv(sw, _p(ri, aa[i], ss[i]), _p(ro, aa[i], ss[i]), _p(ro, aa[i + 1], ss[i + 1]), _p(ri, aa[i + 1], ss[i + 1]),
				Vector2(u0, ri), Vector2(u0, ro), Vector2(u1, ro), Vector2(u1, ri), sc, Vector3.DOWN)
		P.grp0(sw)
		if kk == N_ST - 1:
			var a1: float = aa[sub]
			P.grp(st)
			CP._quad(st, _p(ri, a1, ss[sub]), _p(ro, a1, ss[sub]), _p(ro, a1, top), _p(ri, a1, top), c.darkened(0.08), _tan(a1))
	P.grp0(st)
	# the column: stone, a skirt at its foot, iron rings up it
	var cc: Color = (pl["dress"] as Color).darkened(0.05)
	P.lathe(st, [[0.36, PL, cc], [0.4, PL + 0.04], [0.4, PL + 0.3], [COL_R, PL + 0.3]], Vector3.ZERO, 48)
	P.lathe(st, [[COL_R, PL + 0.29, cc], [COL_R, GAL + 0.75]], Vector3.ZERO, 48)
	var ir := DD._st(kd, "iron")
	var ic: Color = pl["iron"]
	for y: float in [PL + 2.0, PL + 4.0, PL + 6.0, GAL - 0.6]:
		DD._lathe(ir, [[COL_R - 0.01, y], [COL_R + 0.035, y + 0.01], [COL_R + 0.035, y + 0.07], [COL_R - 0.01, y + 0.08]], Vector3.ZERO, 24, ic)
	# the cradle: a cup on the column, and five claws reaching up round the heart
	DD._lathe(ir, [[COL_R - 0.01, GAL + 0.74], [0.36, GAL + 0.76], [0.48, GAL + 0.9], [0.5, GAL + 0.96], [0.0, GAL + 0.98]], Vector3.ZERO, 24, ic)
	for i in 5:
		var a := TAU * i / 5.0 + 0.3
		var cpts := []
		var cr := []
		for j in 8:
			var u := float(j) / 7.0
			var r := 0.46 + 0.22 * sin(u * PI * 0.8) - 0.25 * u * u
			cpts.append(_p(r, a + 0.15 * u, GAL + 0.92 + u * 0.95))
			cr.append(lerpf(0.045, 0.008, u))
		DD._sweep(ir, cpts, cr, 6, ic, {"hard": true})


# ---- the gallery deck: its floor (the stairwell open from OPEN0 round to the stair's end), underside, rim, the well's
# edges and the parapet along the low one

static func _deck(k: Dictionary, pl: Dictionary) -> void:
	var st := RV._s(k, "dk_stone")
	var fc: Color = pl["floor"]
	var dc: Color = pl["dress"]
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
	var under := []
	for a: float in angles():
		if a <= OPEN0 + 0.00001:
			under.append([a, COL_R])
	_flat_strip(st, under, R_IN, GAL - DECK_T, dc.darkened(0.08), false)
	_flat_strip(st, _ring_samples(r_out(GAL - DECK_T)), DECK_R, GAL - DECK_T, dc.darkened(0.08), false)
	var ang := angles()
	P.grp(st)
	for i in ang.size():
		var a0: float = ang[i]
		var a1: float = ang[i + 1] if i + 1 < ang.size() else float(ang[0]) + TAU
		CP._quad(st, _p(DECK_R, a0, GAL - DECK_T), _p(DECK_R, a1, GAL - DECK_T), _p(DECK_R, a1, GAL), _p(DECK_R, a0, GAL), dc, _rad((a0 + a1) * 0.5))
	P.grp0(st)
	for e: Array in [[0.0, 1.0], [OPEN0, -1.0]]:
		var a: float = e[0]
		P.grp(st)
		CP._quad(st, _p(COL_R, a, GAL - DECK_T), _p(R_IN, a, GAL - DECK_T), _p(R_IN, a, GAL), _p(COL_R, a, GAL), dc, _tan(a) * -float(e[1]))
	P.grp0(st)
	var pw := _well_wall()
	var c: Vector3 = pw[0]
	var s: Vector3 = pw[1]
	P.hbox(st, c - Vector3.UP * 0.05, Vector3(s.x, s.y - 0.1, s.z), dc, pw[2])
	P.hbox(st, c + Vector3.UP * (s.y * 0.5 - 0.05), Vector3(s.x + 0.05, 0.1, s.z + 0.03), dc.lightened(0.04), pw[2])


# ---- the lantern: a stone parapet, an iron cage of bars, a few smoked shards, the cornice, the onion dome with its
# spikes, the great horns, the crooked spire with its ring of thorns; the gallery railing

static func _lantern(k: Dictionary, kd: Dictionary, pl: Dictionary, rng: RandomNumberGenerator) -> void:
	var st := RV._s(k, "dk_stone")
	var ir := DD._st(kd, "iron")
	var ic: Color = pl["iron"]
	var dc: Color = pl["dress"]
	var gs := RV._s(k, "dk_glass")
	var h15 := PI / 12.0
	for s in 12:
		var t := s * PI / 6.0
		var c0 := t - h15
		var c1 := t + h15
		var ko := LAN_AO / cos(h15)
		var ki := LAN_AI / cos(h15)
		var m := _rad(t) * LAN_AM
		var tg := _tan(t)
		var hw := LAN_AM * tan(h15) - 0.05
		if s != GDOOR_SIDE:
			var p0 := GAL
			var p1 := GAL + LAN_PARA
			P.grp(st)
			CP._quad(st, _p(ko, c0, p0), _p(ko, c1, p0), _p(ko, c1, p1), _p(ko, c0, p1), dc, _rad(t))
			P.grp(st)
			CP._quad(st, _p(ki, c0, p0), _p(ki, c1, p0), _p(ki, c1, p1), _p(ki, c0, p1), dc, -_rad(t))
			P.grp(st)
			CP._quad(st, _p(ki, c0, p1), _p(ko, c0, p1), _p(ko, c1, p1), _p(ki, c1, p1), dc.lightened(0.04), Vector3.UP)
			for e: Array in [[s == GDOOR_SIDE - 1, c1, 1.0], [s == GDOOR_SIDE + 1, c0, -1.0]]:
				if e[0]:
					P.grp(st)
					CP._quad(st, _p(ki, e[1], p0), _p(ko, e[1], p0), _p(ko, e[1], p1), _p(ki, e[1], p1), dc, _tan(e[1]) * float(e[2]))
			# the bars (five a side) and the rails across them
			for j in 5:
				var x := lerpf(-hw + 0.08, hw - 0.08, j / 4.0)
				DD._sweep(ir, [m + tg * x + Vector3.UP * (GAL + LAN_PARA - 0.02), m + tg * x + Vector3.UP * (GAL + LAN_TOP + 0.02)], [0.018, 0.018], 6, ic, {})
			for y: float in [GAL + LAN_PARA + 0.04, GAL + 1.75, GAL + LAN_TOP - 0.05]:
				DD._box(ir, m + Vector3.UP * y, Vector3(hw * 2.0 + 0.02, 0.04, 0.05), ic, Basis(tg, Vector3.UP, _rad(t)))
			# what is left of its glass: a few dark jagged shards hanging from the top rail or standing on the bottom one
			if rng.randf() < 0.6:
				var hang := rng.randf() < 0.5
				var yb := GAL + LAN_TOP - 0.07 if hang else GAL + LAN_PARA + 0.06
				var xa := rng.randf_range(-hw + 0.05, hw - 0.45)
				var w := rng.randf_range(0.25, 0.42)
				var tip := xa + rng.randf_range(0.05, w - 0.05)
				var ln := rng.randf_range(0.3, 0.75) * (-1.0 if hang else 1.0)
				var mm := m + _rad(t) * 0.01
				CP._tri(gs, mm + tg * xa + Vector3.UP * yb, mm + tg * (xa + w) + Vector3.UP * yb, mm + tg * tip + Vector3.UP * (yb + ln), Color.WHITE, _rad(t))
		else:
			var ya := GAL + GDOOR_H + 0.04
			DD._box(ir, m + Vector3.UP * ya, Vector3(hw * 2.0 + 0.02, 0.08, 0.1), ic, Basis(tg, Vector3.UP, _rad(t)))
			for j in 5:
				var x := lerpf(-hw + 0.08, hw - 0.08, j / 4.0)
				DD._sweep(ir, [m + tg * x + Vector3.UP * (ya + 0.03), m + tg * x + Vector3.UP * (GAL + LAN_TOP + 0.02)], [0.018, 0.018], 6, ic, {})
		# the post at the corner after this side: a square iron bar (a closed box: a swept bar left its ends open)
		var pc := _rad(c1) * LAN_AM / cos(h15)
		DD._box(ir, pc + Vector3.UP * (GAL + LAN_TOP * 0.5), Vector3(0.12, LAN_TOP, 0.12), ic, Basis(_tan(c1), Vector3.UP, _rad(c1)))
	# the cornice (twelve-sided, dark stone)
	var cor := []
	for s in 12:
		var c := s * PI / 6.0 + h15
		cor.append(Vector2(cos(c), sin(c)) * 2.2)
	RV._prism(st, cor, GAL + LAN_TOP, GAL + LAN_TOP + 0.15, dc)
	# the onion dome: iron, ribbed, a ring of spikes round its foot
	var y0 := GAL + LAN_TOP + 0.15
	var prof := []
	for p: Array in _dome_prof():
		prof.append([float(p[0]), float(p[1])])
	DD._lathe(ir, prof, Vector3(0, y0, 0), 36, ic)
	for i in 12:
		var a := TAU * i / 12.0
		var rib := []
		var rr := []
		for p: Array in _dome_prof():
			if float(p[0]) < 0.12:
				break
			rib.append(_p(float(p[0]) + 0.015, a, y0 + float(p[1])))
			rr.append(0.03)
		DD._sweep(ir, rib, rr, 4, ic.lightened(0.05), {"hard": true})
		var sp := _p(2.08, a + PI / 12.0, y0 + 0.12)
		var out := _rad(a + PI / 12.0)
		DD._point(ir, sp, out.cross(Vector3.UP) * 0.035, Vector3.UP * 0.035, sp + out * 0.32 + Vector3.DOWN * 0.08, ic, 4)
	# the great horns, out of the dome's sides, curling up and back
	var horn := DD._st(kd, "horn")
	for sd: float in [-1.0, 1.0]:
		var pts := []
		var radii := []
		for i in 15:
			var u := float(i) / 14.0
			var a := u * 3.4
			pts.append(Vector3(sd * (1.55 + 0.75 * sin(a * 0.75) + 0.3 * u), y0 + 0.55 + 1.2 * (1.0 - cos(a * 0.7)) * 0.8, -0.35 * sin(a * 0.9) + 0.1))
			radii.append(lerpf(0.26, 0.02, pow(u, 1.1)))
		DD._sweep(horn, pts, radii, 10, ic.lightened(0.3), {})
	# the crooked spire and its ring of iron thorns
	var top := y0 + 1.5
	var spire := [Vector3(0, top - 0.05, 0), Vector3(0.02, top + 0.5, 0.0), Vector3(0.12, top + 0.95, 0.04), Vector3(0.32, top + 1.25, 0.08)]
	DD._sweep(ir, spire, [0.09, 0.06, 0.035, 0.006], 6, ic, {})
	var rc := Vector3(0.03, top + 0.6, 0.0)
	DD._ring(ir, rc, Vector3.RIGHT, Vector3.BACK, 0.32, 0.022, ic, 20, 5)
	for i in 10:
		var a := TAU * i / 10.0
		var d := Vector3(cos(a), 0.0, sin(a))
		var at := rc + d * 0.32
		var dir := (d + Vector3.UP * (0.4 if i % 2 == 0 else -0.25)).normalized()
		DD._point(ir, at, d.cross(Vector3.UP) * 0.022, Vector3.UP * 0.022, at + dir * 0.17, ic, 4)
	# the railing: iron posts with spiked tips every 15 degrees, a top rail and a middle one
	for i in 24:
		var a := TAU * i / 24.0
		var base := _p(RAIL_R, a, GAL)
		DD._sweep(ir, [base, base + Vector3.UP * 1.08], [0.03, 0.03], 6, ic, {})
		DD._point(ir, base + Vector3.UP * 1.08, Vector3.RIGHT * 0.03, Vector3.BACK * 0.03, base + Vector3.UP * 1.3, ic, 4)
	for y: float in [GAL + 1.04, GAL + 0.55]:
		DD._ring(ir, Vector3(0, y, 0), Vector3.RIGHT, Vector3.BACK, RAIL_R, 0.03, ic, 72, 6)


# ---- the heart (it turns with the beam): three swollen lobes with stubs of vessels, in DK_HEART

static func _heart(hk: Dictionary, pl: Dictionary) -> void:
	var st := DD._st(hk, "dk_heart")
	var c := Color(0.08, 0.03, 0.035)
	DD._blob(st, Vector3(-0.13, 0.1, 0.0), Vector3(0.3, 0.3, 0.28), c, {"lat": 8, "lon": 14, "lump": 0.07, "seed": 1.0})
	DD._blob(st, Vector3(0.14, 0.12, 0.02), Vector3(0.28, 0.29, 0.27), c, {"lat": 8, "lon": 14, "lump": 0.07, "seed": 2.3})
	DD._blob(st, Vector3(0.0, -0.18, 0.0), Vector3(0.3, 0.38, 0.27), c, {"lat": 8, "lon": 14, "lump": 0.08, "seed": 4.1,
		"def": func(d: Vector3) -> float: return 1.0 - 0.35 * maxf(0.0, -d.y) * (1.0 - absf(d.y))}, Basis(Vector3.BACK, 0.25))
	for e: Array in [[Vector3(-0.08, 0.32, 0.0), Vector3(-0.12, 0.62, -0.05), 0.09], [Vector3(0.12, 0.34, -0.04), Vector3(0.22, 0.58, -0.12), 0.07],
			[Vector3(0.0, 0.3, 0.1), Vector3(0.05, 0.5, 0.24), 0.06]]:
		var a: Vector3 = e[0]
		var b: Vector3 = e[1]
		var r: float = e[2]
		DD._sweep(st, [a, (a + b) * 0.5 + Vector3(0.02, 0.0, 0.02), b], [r, r * 0.95, r * 0.85], 8, c, {})


# The beam: an elliptical cone out of the heart along AXIS (UV.x 0 at the heart, 1 at RANGE; UV.y round it).
static func _beam_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 18
	var segs := 12
	var d0 := 0.45
	var s := Vector3.BACK
	for i in segs:
		var t0 := float(i) / segs
		var t1 := float(i + 1) / segs
		var da := lerpf(d0, RANGE, t0 * t0 * 0.3 + t0 * 0.7)
		var db := lerpf(d0, RANGE, t1 * t1 * 0.3 + t1 * 0.7)
		for j in sides:
			var a0 := TAU * j / sides
			var a1 := TAU * (j + 1) / sides
			var q := []
			for e: Array in [[da, a0], [db, a0], [db, a1], [da, a1]]:
				var d: float = e[0]
				var a: float = e[1]
				var hx := R0 + d * tan(H_HALF)
				var hy := R0 + d * tan(V_HALF)
				q.append(AXIS * d + s * cos(a) * hx + UPV * sin(a) * hy)
			var u0 := (da - d0) / (RANGE - d0)
			var u1 := (db - d0) / (RANGE - d0)
			var am := (a0 + a1) * 0.5
			var out := (s * cos(am) + UPV * sin(am)).normalized()
			RV._uvtri(st, q[0], q[1], q[2], Vector2(u0, a0 / TAU), Vector2(u1, a0 / TAU), Vector2(u1, a1 / TAU), Color.WHITE, out)
			RV._uvtri(st, q[0], q[2], q[3], Vector2(u0, a0 / TAU), Vector2(u1, a1 / TAU), Vector2(u0, a1 / TAU), Color.WHITE, out)
	st.generate_normals()
	return st.commit()


# ---------------------------------------------------------------- the beam node (one per darkhouse)

static var preview_time := -1.0   # (preview tools: draw this wall-clock moment; < 0 = the real clock)
static var _offset := 0.0
static var _synced_at := -1.0e9

var _look := 0
var beam_kind := "dark"
var deep := false            # "Drinks daylight": the DAY_ beam
var reach := RANGE


# Wall-clock seconds, smooth from frame to frame (the system clock read every 20 s, the steady tick in between), as
# rides.gd's: every screen turns every darkhouse to the same angle with nothing sent.
static func now() -> float:
	if preview_time >= 0.0:
		return preview_time
	var tk := Time.get_ticks_usec() / 1000000.0
	if tk - _synced_at > 20.0:
		_offset = Time.get_unix_time_from_system() - tk
		_synced_at = tk
	return tk + _offset


static func angle_at(t: float) -> float:
	return TAU * fposmod(t, PERIOD) / PERIOD


func set_deep(on: bool) -> void:
	deep = on
	reach = DAY_RANGE if on else RANGE
	set_kind(beam_kind)


func set_kind(kind: String) -> void:
	beam_kind = "flame" if kind == "flame" else "dark"
	var pl := pal(_look)
	if has_node("BeamCone"):   # (the shaft of night takes the smoky cone's place; the flames burn on down its middle)
		var cone := get_node("BeamCone") as MeshInstance3D
		cone.layers = 0 if deep and beam_kind == "dark" else 1   # (not `visible`: Creative measures the piece by what is visible)
		cone.material_override = material("dk_beam_" + beam_kind + ("_deep" if deep and beam_kind == "flame" else ""), _look)
	if has_node("HeartLight"):
		var l := get_node("HeartLight") as OmniLight3D
		l.light_color = Color(1.0, 0.45, 0.12) if beam_kind == "flame" and _look != 1 else pl["lamp"]
	for n in get_children():
		if n is MeshInstance3D and String(n.name).begins_with("DarkHeart") and String(n.name).ends_with("DkHeart"):
			(n as MeshInstance3D).material_override = material("dk_heart_" + beam_kind, _look)
	rotation.y = angle_at(now())


func _process(_delta: float) -> void:
	rotation.y = angle_at(now())


# Is `head` (a point in the world) in this beam's cone, with nothing but people and props between? Only scenery
# blocks it (props and players never do, real or disguised: a disguise must behave as the prop it copies).
func hits(head: Vector3, space: PhysicsDirectSpaceState3D, who: CollisionObject3D = null) -> bool:
	if not is_visible_in_tree():
		return false
	if deep:
		if inside_deep(turned(get_parent().global_transform.affine_inverse() * head - position, rotation.y)) >= 1.0:
			return false
	else:
		var gb := global_basis.orthonormalized()
		var f := (gb * AXIS).normalized()
		var u := (gb * UPV).normalized()
		var s := (gb * Vector3.BACK).normalized()
		var v := head - global_position
		var along := v.dot(f)
		if along < 1.5 or along > RANGE:
			return false
		var x := v.dot(s) / (along * tan(H_HALF) + R0)
		var y := v.dot(u) / (along * tan(V_HALF) + R0)
		if x * x + y * y > 1.0:
			return false
	if space == null:
		return true
	var exclude := _own_body()
	if who != null:
		exclude.append(who.get_rid())
	return _blocker(space, global_position + (head - global_position).normalized() * START, head, exclude).is_empty()


func _own_body() -> Array[RID]:
	var out: Array[RID] = []
	var root := get_parent()
	if root != null and root.has_node("Body"):
		out.append((root.get_node("Body") as CollisionObject3D).get_rid())
	return out


# The first thing from `from` to `to` that stops a beam (empty: nothing does). darkhouse_walls.gd asks with this too.
func _blocker(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, exclude: Array[RID]) -> Dictionary:
	for i in 8:
		var q := PhysicsRayQueryParameters3D.create(from, to)
		q.collision_mask = 1
		q.exclude = exclude
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			return hit
		var c = hit["collider"]
		if c is CharacterBody3D or c is AnimatableBody3D or (c is Node and (c as Node).is_in_group("prop")) or not (c is StaticBody3D):
			exclude.append(hit["rid"])
			continue
		return hit
	return {}


# A point (the tower's own metres, from the heart) as the beam sees it when it has turned `a`: x out along level, z across.
static func turned(v: Vector3, a: float) -> Vector3:
	return Vector3(v.x * cos(a) - v.z * sin(a), v.y, v.x * sin(a) + v.z * cos(a))


# Where in the DAY_ beam a turned() point is: 0 along its middle, 1 on its outline and past its ends.
static func inside_deep(v: Vector3) -> float:
	var along := v.dot(AXIS)
	if along < 1.5 or along > DAY_RANGE:
		return 1.0
	return minf(Vector2(v.z / tan(DAY_H), v.dot(UPV) / tan(DAY_V)).length() / (along + DAY_BACK), 1.0)


# main.gd, every frame of a hunt, for OUR OWN angel only: blinded if their head is in a beam. Returns true when it
# starts a blinding. Nothing is sent; it never looks at anyone else.
static var _ready_at := 0.0


static func tick_blind(host: Node, pl: Node3D) -> bool:
	var t := Time.get_ticks_msec() / 1000.0
	if t < _ready_at:
		return false
	var beams := host.get_tree().get_nodes_in_group("darkhouse_beam")
	if beams.is_empty():
		return false
	var fh = pl.get("_form_height")
	var head := pl.global_position + Vector3.UP * (float(fh) if fh != null else 1.7) * 0.9
	var space := pl.get_world_3d().direct_space_state
	for bm in beams:
		if bm.hits(head, space, pl as CollisionObject3D):
			_ready_at = t + COOLDOWN
			var o = load("res://scripts/dark_blind.gd").new()
			o.flame = bm.beam_kind == "flame"
			o.life = BLIND_TIME
			o.night = bm.get_node_or_null("../Gloom")
			o.name = "DarkBlind"
			host.add_child(o)
			return true
	return false


static func reset_cooldown() -> void:
	_ready_at = 0.0


# ---------------------------------------------------------------- materials

# Rotten masonry. mode 0: walls with UV in metres (round, up); 1: dressed stone anywhere (picked by the face's own
# facing: flags, treads, trims); 2: boulders (their vertex colours, mould on top); 3: a puddle of ooze. Vertex colours
# are written as seen and turned to linear once at the end.
const DK_STONE := """
shader_type spatial;
render_mode diffuse_burley;
uniform int mode = 0;
uniform bool detail = true;
uniform vec3 ooze = vec3(0.33, 0.02, 0.03);
uniform vec3 ooze_glow = vec3(0.9, 0.08, 0.05);
uniform float glow = 0.35;
uniform vec3 rot_d = vec3(0.08, 0.07, 0.04);
uniform vec3 rot_l = vec3(0.21, 0.18, 0.08);
varying vec3 lp;
varying vec3 ln;
""" + StoneGlsl.LIB + MossGlsl.LIB + """
float dk_h(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float dk_n(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(dk_h(i), dk_h(i + vec2(1.0, 0.0)), f.x), mix(dk_h(i + vec2(0.0, 1.0)), dk_h(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	lp = VERTEX;
	ln = NORMAL;
}
void fragment() {
	vec3 base = COLOR.rgb;
	vec3 an = abs(ln);
	vec2 q = (mode == 0) ? UV : (an.y > 0.7 ? lp.xz : (an.x > an.z + 0.002 ? lp.zy : lp.xy));
	float px = max(max(fwidth(q.x), fwidth(q.y)), 0.0005);
	vec3 col = base;
	float rough = 0.9;
	float spec = 0.3;
	float height = 0.0;
	vec3 emit = vec3(0.0);
	if (mode <= 1) {
		float rh = (mode == 0) ? 0.38 : 0.5;
		float row = floor(q.y / rh);
		float rr = dk_h(vec2(row, 7.0));
		float bw = mix(0.45, 0.8, rr);
		float x = q.x + rr * 3.7;
		vec2 cell = vec2(floor(x / bw), row);
		float fx = fract(x / bw) * bw;
		float fy = fract(q.y / rh) * rh;
		float wob = (dk_n(q * 11.0) - 0.5) * 0.014;
		float dj = min(min(fx, bw - fx), min(fy, rh - fy)) + wob;
		float bh = dk_h(cell + 0.5);
		float rot = smoothstep(0.55, 0.95, dk_n(q * 0.9 + 4.0));
		float jw = 0.012 + 0.022 * rot + 0.01 * dk_h(cell + 2.0);
		float joint = 1.0 - smoothstep(jw * 0.5, jw + px, dj);
		float gone = (mode == 0) ? step(0.985 - 0.04 * rot, bh) : 0.0;
		float crumble = step(0.8 - 0.25 * rot, bh);
		col = base * (0.72 + 0.42 * dk_h(cell + 3.0)) * (0.82 + 0.3 * dk_n(q * 7.0)) * mix(1.0, 0.9 + 0.2 * dk_n(q * 31.0), smoothstep(0.02, 0.004, px));
		col *= mix(1.0, 0.66, crumble * dk_n(q * 5.0));
		height = dk_n(q * 9.0) * 0.004 + crumble * (dk_n(q * 17.0) - 0.8) * 0.01;
		// stains running down from each block's top joint
		float sx = (0.15 + 0.7 * dk_h(cell + 11.0)) * bw;
		float sw = 0.03 + 0.06 * dk_h(cell + 13.0);
		float below = rh - fy;
		float stain = smoothstep(sw, sw * 0.2, abs(fx - sx)) * (1.0 - smoothstep(0.0, rh * 0.9, below)) * step(0.4, dk_h(cell + 15.0));
		// soot and damp running down the tower in long streaks, and the stone darker low down where the ooze has soaked it
		col *= 1.0 - 0.32 * smoothstep(0.55, 0.9, dk_n(vec2(q.x * 2.2, q.y * 0.12) + 31.0)) * ((mode == 0) ? 1.0 : 0.4);
		col *= 1.0 - 0.35 * stain;
		// ooze: welling out of the joints where a patch is festering (no drips: Ted, Dec 19)
		float oz_here = smoothstep(0.5, 0.72, dk_n(q * 0.45 + 9.3) * 0.7 + dk_n(q * 1.9 + 3.0) * 0.3) * ((mode == 0) ? 1.0 : 0.55);
		float oz = joint * oz_here * (1.0 - gone);
		// the dry joints are dark, sunk; a block fallen out is a black socket
		col *= 1.0 - 0.55 * joint * (1.0 - oz);
		height -= joint * 0.006;
		col = mix(col, base * (0.18 + 0.2 * dk_n(q * 23.0)) * vec3(1.0, 0.92, 0.88), gone * (1.0 - joint));   // (a socket of rubble where a block fell out)
		height -= gone * 0.03;
		float cr = st_crack(q + cell * 0.37, 2.2, 0.35, 0.004 + px * 0.4) * (1.0 - gone);
		col *= 1.0 - 0.6 * cr;
		height -= cr * 0.006;
		// mould: low on the walls and on anything that looks up
		float cover = smoothstep(0.5, 0.78, dk_n(q * 1.3 + 17.0)) * ((mode == 0) ? 0.35 + 0.65 * smoothstep(3.6, 1.0, q.y) : 0.3 + 0.7 * smoothstep(0.5, 0.9, ln.y));
		float mh = 0.0;
		vec4 mz = moss_fuzz(q, cover, px, rot_d, rot_l, mh);
		col = mix(col, mz.rgb, mz.a * 0.85 * (1.0 - oz));
		height += mh * 0.85;
		col = mix(col, ooze * (0.35 + 0.45 * dk_n(q * 40.0)), oz);
		rough = mix(0.9, 0.3, oz);
		spec = mix(0.3, 0.45, oz);
		height += oz * 0.0015;
		float core = joint * (1.0 - smoothstep(0.0, jw * 0.45, dj)) * oz_here;
		emit = ooze_glow * glow * core * (0.85 + 0.15 * sin(TIME * 0.7 + q.x * 0.9 + q.y * 0.5)) * (1.0 - gone);
	} else if (mode == 2) {
		float g = dk_n(q * 3.0) * 0.6 + dk_n(q * 11.0) * 0.4;
		col = base * (0.7 + 0.55 * g);
		height = g * 0.01;
		float cr = st_crack(q, 3.0, 0.3, 0.004 + px * 0.4);
		col *= 1.0 - 0.5 * cr;
		height -= cr * 0.006;
		float cover = smoothstep(0.2, 0.85, ln.y) * smoothstep(0.35, 0.65, dk_n(q * 1.7 + 3.0));
		float mh = 0.0;
		vec4 mz = moss_fuzz(q, cover, px, rot_d, rot_l, mh);
		col = mix(col, mz.rgb, mz.a * 0.9);
		height += mh;
	} else {
		float g = dk_n(lp.xz * 9.0) * 0.6 + dk_n(lp.xz * 31.0) * 0.4;
		col = ooze * (0.5 + 0.6 * g);
		rough = 0.06 + 0.1 * g;
		spec = 0.8;
		height = g * 0.002;
		emit = ooze_glow * glow * 0.35 * smoothstep(0.4, 0.9, g);
	}
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	EMISSION = pow(emit, vec3(2.2));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = spec;
	if (detail && height != 0.0) {
		vec3 dpx = dFdx(VERTEX);
		vec3 dpy = dFdy(VERTEX);
		vec3 r1 = cross(dpy, NORMAL);
		vec3 r2 = cross(NORMAL, dpx);
		float det = dot(dpx, r1);
		vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
		NORMAL = normalize(abs(det) * NORMAL - grad);
	}
}
"""

# The heart: wet, nearly black, veins lit from inside; it beats slowly and gently (~0.4 a second, a quarter up and down).
const DK_HEART := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 vein = vec3(0.95, 0.08, 0.06);
uniform float glow = 0.6;
varying vec3 lp;
float hh(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float nn(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hh(i), hh(i + vec3(1, 0, 0)), f.x), mix(hh(i + vec3(0, 1, 0)), hh(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hh(i + vec3(0, 0, 1)), hh(i + vec3(1, 0, 1)), f.x), mix(hh(i + vec3(0, 1, 1)), hh(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() { lp = VERTEX; }
void fragment() {
	float g = nn(lp * 9.0);
	vec3 w = vec3(nn(lp * 2.5 + 3.0), nn(lp * 2.5 + 7.0), nn(lp * 2.5 + 11.0)) - 0.5;
	float v1 = 1.0 - smoothstep(0.0, 0.035, abs(nn(lp * 4.0 + w * 1.2) - 0.5));
	float v2 = (1.0 - smoothstep(0.0, 0.025, abs(nn(lp * 10.0 + w * 2.0 + 5.0) - 0.5))) * 0.55;
	float veins = max(v1, v2) * smoothstep(0.3, 0.6, nn(lp * 1.6 + 2.0) + 0.2);
	float beat = 0.8 + 0.2 * (0.5 + 0.5 * sin(TIME * 2.5));
	vec3 col = vec3(0.07, 0.025, 0.03) * (0.7 + 0.6 * g);
	col = mix(col, vein * 0.35, veins * 0.6);
	ALBEDO = pow(col, vec3(2.2));
	ROUGHNESS = 0.22 + 0.2 * g;
	SPECULAR = 0.6;
	EMISSION = pow(vein, vec3(2.2)) * glow * veins * beat;
	float hgt = g * 0.004 + veins * 0.002;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	NORMAL = normalize(abs(det) * NORMAL - sign(det) * (dFdx(hgt) * r1 + dFdy(hgt) * r2));
}
"""

# How squarely a line of sight crosses the beam (both beam shaders): 1 through its middle, 0 along its outline, so its
# sides fade to nothing. Worked out in the beam's own cross-section, so it is the same seen from the side, from under
# it or nearly end-on, and the near and the far wall agree. (The angle to the wall alone never took the strength to 0,
# which drew the outline as a hard line on a bright sky, Dec 22.) _beam_shape() hands it the cone's numbers.
const BEAM_ACROSS := """varying vec3 cam;
uniform vec3 axis = vec3(1.0, 0.0, 0.0);
uniform vec2 spread = vec2(0.12, 0.21);
uniform float r0 = 0.35;
float across() {
	vec3 r = normalize(lp - cam);
	vec3 up = vec3(-axis.y, axis.x, 0.0);
	vec2 h = vec2(r0) + dot(lp, axis) * spread;
	vec2 u = vec2(lp.z, dot(lp, up)) / h;
	vec2 w = (vec2(r.z, dot(r, up)) - u * spread * dot(r, axis)) / h;
	float c = dot(u, w);
	return clamp(c * c / max(dot(u, u) * dot(w, w), 1e-9), 0.0, 1.0);
}
void vertex() {
	uvv = UV;
	lp = VERTEX;
	cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}
"""

# The darkness: an inky, smoky cone (it darkens what is behind it; it adds no light). Faint toward its edges and
# seen end-on, thin near the camera (a camera inside it never goes dark at once), soft where it meets the ground.
const DARK_BEAM := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float strength = 0.5;
uniform vec3 tint = vec3(0.02, 0.0, 0.03);
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
varying vec2 uvv;
varying vec3 lp;
float hh(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float nn(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hh(i), hh(i + vec3(1, 0, 0)), f.x), mix(hh(i + vec3(0, 1, 0)), hh(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hh(i + vec3(0, 0, 1)), hh(i + vec3(1, 0, 1)), f.x), mix(hh(i + vec3(0, 1, 1)), hh(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
""" + BEAM_ACROSS + """void fragment() {
	float along = uvv.x;
	float face = abs(dot(normalize(NORMAL), normalize(VIEW)));
	vec3 q = lp * 0.42 - vec3(TIME * 0.6, 0.0, 0.0);
	float sm = nn(q) * 0.55 + nn(q * 2.3 + 7.0) * 0.3 + nn(q * 5.1 + 3.0) * 0.15;
	float a = strength * smoothstep(0.0, 0.08, along) * pow(clamp(1.0 - along, 0.0, 1.0), 0.8) * mix(0.25, 1.0, face * face) * smoothstep(0.0, 1.0, across());
	a *= 0.35 + 1.0 * smoothstep(0.3, 0.75, sm);
	a *= smoothstep(1.5, 8.0, -VERTEX.z);
	vec4 sv = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
	a *= smoothstep(0.0, max(1.6, dot(lp, axis) * spread.y * 1.6), -sv.z / sv.w + VERTEX.z);   // (longer where the beam is wider)
	ALBEDO = tint;
	ALPHA = clamp(a, 0.0, 0.75);
}
"""

# The flames: a cone of fire spat out along the beam, tongues flowing outward (light added, a little soot covering),
# under the glow threshold, faint at the edges and seen end-on, thin near the camera, soft where it meets the ground.
const FLAME_BEAM := """
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float strength = 0.34;
uniform vec3 hot = vec3(1.0, 0.75, 0.3);
uniform vec3 mid = vec3(1.0, 0.35, 0.05);
uniform vec3 cool = vec3(0.6, 0.06, 0.02);
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
varying vec2 uvv;
varying vec3 lp;
float hh(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float nn(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hh(i), hh(i + vec3(1, 0, 0)), f.x), mix(hh(i + vec3(0, 1, 0)), hh(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hh(i + vec3(0, 0, 1)), hh(i + vec3(1, 0, 1)), f.x), mix(hh(i + vec3(0, 1, 1)), hh(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
""" + BEAM_ACROSS + """void fragment() {
	float along = uvv.x;
	float face = abs(dot(normalize(NORMAL), normalize(VIEW)));
	vec3 q = vec3(lp.x * 0.35 - TIME * 2.2, lp.y * 0.9, lp.z * 0.9);
	float f = nn(q) * 0.5 + nn(q * 2.1 + 5.0) * 0.3 + nn(q * 4.7 + 9.0) * 0.2;
	float fire = smoothstep(0.32, 0.78, f * (1.05 - along * 0.55) + face * 0.18);
	vec3 col = mix(cool, mid, fire);
	col = mix(col, hot, smoothstep(0.75, 1.0, fire) * (1.0 - smoothstep(0.1, 0.5, along)));
	float a = strength * fire * smoothstep(0.0, 0.06, along) * pow(clamp(1.0 - along, 0.0, 1.0), 1.1) * mix(0.3, 1.0, face * face) * smoothstep(0.0, 1.0, across());
	a *= smoothstep(1.5, 8.0, -VERTEX.z);
	vec4 sv = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
	a *= smoothstep(0.0, max(1.2, dot(lp, axis) * spread.y * 1.6), -sv.z / sv.w + VERTEX.z);   // (longer where the beam is wider)
	ALBEDO = pow(col, vec3(2.2)) * a;
	ALPHA = clamp(a * 0.3, 0.0, 0.4);
}
"""

static var _mats := {}
static var _shaders := {}


static func material(m: String, look := 0) -> Material:
	var key := "%s_%d" % [m, look]
	if _mats.has(key):
		return _mats[key]
	var pl := pal(look)
	var low: bool = load("res://scripts/graphics.gd").quality <= 0
	var out: Material
	if m in ["dk_wall", "dk_stone", "dk_rock", "dk_ooze"]:
		var sm := ShaderMaterial.new()
		sm.shader = _shader("dk_stone", DK_STONE)
		sm.set_shader_parameter("mode", {"dk_wall": 0, "dk_stone": 1, "dk_rock": 2, "dk_ooze": 3}[m])
		sm.set_shader_parameter("detail", not low)
		sm.set_shader_parameter("ooze", _v3(pl["ooze"]))
		sm.set_shader_parameter("ooze_glow", _v3(pl["ooze_glow"]))
		sm.set_shader_parameter("glow", float(pl["glow"]))
		sm.set_shader_parameter("rot_d", _v3(pl["rot_d"]))
		sm.set_shader_parameter("rot_l", _v3(pl["rot_l"]))
		out = sm
	elif m == "dk_heart" or m.begins_with("dk_heart_"):
		var sm := ShaderMaterial.new()
		sm.shader = _shader("dk_heart", DK_HEART)
		var flame := m == "dk_heart_flame"
		sm.set_shader_parameter("vein", _v3(Color(1.0, 0.45, 0.1) if flame and look != 1 else pl["vein"]))
		sm.set_shader_parameter("glow", float(pl["heart_glow"]))
		out = sm
	elif m == "dk_beam_dark":
		var sm := ShaderMaterial.new()
		sm.shader = _shader(m, DARK_BEAM)
		_beam_shape(sm)
		sm.set_shader_parameter("strength", float(pl["dark_k"]))
		sm.set_shader_parameter("tint", _v3(pl["dark"]))
		out = sm
	elif m == "dk_beam_flame" or m == "dk_beam_flame_deep":
		var sm := ShaderMaterial.new()
		sm.shader = _shader("dk_beam_flame", FLAME_BEAM)
		if m == "dk_beam_flame_deep":
			sm.render_priority = 5   # (after the dark of darkhouse_gloom.gd, 4: the fire burns in it, not under it)
		_beam_shape(sm)
		sm.set_shader_parameter("strength", float(pl["flame_k"]))
		if look == 1:   # (the bile look spits green fire)
			sm.set_shader_parameter("hot", Vector3(0.85, 1.0, 0.45))
			sm.set_shader_parameter("mid", Vector3(0.45, 0.95, 0.1))
			sm.set_shader_parameter("cool", Vector3(0.1, 0.35, 0.02))
		out = sm
	elif m == "dk_glass":
		var g := StandardMaterial3D.new()
		g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		g.albedo_color = Color(0.08, 0.06, 0.07, 0.55)
		g.roughness = 0.05
		g.metallic_specular = 0.8
		g.cull_mode = BaseMaterial3D.CULL_DISABLED
		out = g
	elif m in ["iron", "bone", "tooth", "horn", "door_iron"]:
		out = DD.part_material("iron" if m == "door_iron" else m, low)
	else:
		out = RV._mat(m)
	_mats[key] = out
	return out


# (The cone's own numbers, for across() in both beam shaders.)
static func _beam_shape(sm: ShaderMaterial) -> void:
	sm.set_shader_parameter("axis", AXIS)
	sm.set_shader_parameter("spread", Vector2(tan(H_HALF), tan(V_HALF)))
	sm.set_shader_parameter("r0", R0)


# (A colour into a vec3 uniform as the numbers written: the shaders convert to linear themselves.)
static func _v3(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)


# Every material the darkhouse draws with that the village kit and the Den don't (for fx_warmup.gd).
static func materials() -> Array:
	var out := []
	for look in 4:
		for m: String in ["dk_wall", "dk_stone", "dk_rock", "dk_ooze", "dk_heart_dark", "dk_heart_flame", "dk_beam_dark", "dk_beam_flame", "dk_glass"]:
			var mm := material(m, look)
			if not out.has(mm):
				out.append(mm)
	out.append(load("res://scripts/darkhouse_gloom.gd").material())
	return out


static func _shader(key: String, code: String) -> Shader:
	if not _shaders.has(key):
		var sh := Shader.new()
		sh.code = code
		_shaders[key] = sh
	return _shaders[key]
