# The Crooked Crypt (hollow_buildings.gd kind "crooked_crypt"; Ted, Dec 13: more holy and unholy buildings for
# map-making; his list: "crooked crypt ... stair down"). A graveyard mausoleum gone out of true, on a burial mound
# of rough stone with a vault inside it, walk-in from top to bottom.
#
# WHY IT STANDS ON A MOUND: a map's ground is one solid block (main.gd: a 1 m slab, top at y 0; on hill maps the
# terrain plus a slab at -3.5) and nothing a building does can cut a hole in it, so a vault under y 0 would be inside
# the ground: drawn over and solid. The vault is inside a rough-stone mound (the "plinth") instead, its floor at
# VF just above the ground; a flight of steps climbs the mound's front to a terrace, and inside the mausoleum on top
# the stair goes DOWN 2.5 m into the vault. Nothing is below y 0.
#
#   the mound      8.2 x 7 m of rubble walls round the vault, a footing, a coping lip round its terrace (MF), leaning
#                  buttresses on its left and back; two barred light-slits (front, back niche side) glow ember-red
#   the steps      14 risers up its front between sloping cheek walls, a newel at each foot with a skull carved on it;
#                  an invisible ramp along their nosings (35 degrees) is what you walk on
#   the mausoleum  5.3 x 5.3 m of ashlar on the terrace, LEANING: everything above the floor is sheared LEAN (2.9
#                  degrees) toward +x, and its slate roof SAGS SAG in the middle (each side two flat sheets meeting on a
#                  crease, the side walls' tops following it); quoins, a base course, string courses under both
#                  gables, a cracked and dropped lintel on two pilasters over an iron-bound oak door (DoorKit, propped
#                  open inward), a horned skull carved in the front gable, a horned iron finial set crooked on the
#                  apex, two iron tie-rods across the room holding the walls in (anchor plates outside), a barred slit
#                  in the back wall; inside: a bare stone shelf against the back wall and a ledge on the left (props)
#   the stair      down along the right wall, 13 risers, 36.5 degrees, an invisible ramp along the nosings (the angel
#                  school / tavern answer), a stone parapet round the well up top, a wall between it and the vault
#   the vault      4.25 x 5.5 m, 2.2 m clear: six loculi in the left wall and a wide niche in the back (empty: props),
#                  two segmental ribs under the ceiling, a sarcophagus in the middle with its lid shoved askew (dark
#                  inside), an iron candle wheel on three chains over it (eight candles, slow flames)
#
# Looks: 0 mossy grey; 1 black basalt (hellish, soot, bone horns); 2 the ossuary (bone-encrusted: skull rows and
# crossed bones set in the walls); 3 ashen (ash on every top, ash on the roof). Ember-red glow below in all four.
# No windows to escape by (the slits are barred): open_windows() is empty.
# Flicker safety: the lights are steady; the candle flames sway at ~0.4 Hz and stay under the glow threshold
# (at most 0.9 as seen, alpha-blended, unshaded); no two drawn faces share a plane where both show (the mound is cut
# into pieces that only meet, never overlap, and every trim stands proud). Bld draws the floors; dress() the rest
# (looks-only, no_collide); build() gives every solid its own box or hull, the mausoleum's leaned like its drawing.
extends RefCounted

const RV = preload("res://scripts/refined_village_a.gd")
const FlameFX = preload("res://scripts/flame_fx.gd")
const K = preload("res://scripts/house_kit.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")
const DK = preload("res://scripts/door_kit.gd")
const Smithy = preload("res://scripts/village_smithy.gd")
const DenSkull = preload("res://scripts/den_skull.gd")

const ROOF_ASH := false   # (lead, Dec 13: the roof's ash drifts read as scattered white bricks; the tops keep their ash)
const LOOKS := ["Crooked Crypt (mossy grey)", "Crooked Crypt (black basalt)", "Crooked Crypt (bone ossuary)", "Crooked Crypt (ashen)"]

# heights
const VF := 0.15             # the vault's floor
const VC := 2.42             # the vault's ceiling (the underside of the slab above)
const MF := 2.65             # the terrace and the mausoleum's floor (the plinth's top)
const FL := 0.02             # the mausoleum's flagstones on it
# the mound (plinth)
const PX0 := -4.1
const PX1 := 4.1
const PZ0 := -4.7
const PZ1 := 2.3
const LOC_X := -3.9          # the loculi's backs (the left wall's inner skin)
# the vault's room, the wall between it and the stairwell, the stairwell, the landing
const RX0 := -3.4
const RX1 := 0.85
const RZ0 := -3.95
const RZ1 := 1.55
const SWX := 1.05
const SX1 := 2.2
const LZ := -2.9
const LOC_Y := [[0.45, 0.95], [1.3, 1.8]]
const LOC_Z := [[-3.35, -2.15], [-1.7, -0.5], [-0.05, 1.15]]
const NICHE := [-2.6, -0.4, 0.6, 1.9]   # the back wall's wide niche: x from, x to, y from, y to
const NICHE_Z := -4.4                   # ...its back
const SLIT := [-3.0, -2.4, 1.25, 1.85]  # the front light-slit: x from, x to, y from, y to
const RIBS := [-1.925, -0.275]          # the ceiling ribs' middles (z), over the loculi's piers
# the stair down: N_IN risers from MF to VF, its head at ST_TOP, going toward -z
const N_IN := 13
const RUN_IN := 0.26
const ST_TOP := 0.3
const GUARD_Z := [-3.12, -0.6]          # the parapet round the well (z from, to)
# the steps up the front
const N_OUT := 14
const RUN_OUT := 0.27
const OSX0 := -1.4
const OSX1 := 0.6
const CHEEK := 0.35
# the mausoleum, drawn plumb then leaned (LX)
const MX0 := -2.6
const MX1 := 2.7
const MZ0 := -4.0
const MZ1 := 1.3
const MT := 0.45
const EAVE := MF + 3.0
const LEAN := 0.08           # x per metre up
const SAG := 0.2             # the roof's (and the side walls' tops') drop in the middle
const RCX := 0.05            # the ridge (x)
const ZM := -1.35            # where the roof sags most (z)
const OH := 0.35             # the eaves' overhang
const VERGE := 0.3           # the verges' overhang (front and back)
const RTH := 0.13            # the roof's thickness
const PITCH := 0.6           # rise per metre
const DOOR_X := -0.4
const DOOR_W := 1.15
const DOOR_H := 2.3
const PIL := [-1.32, -0.979, 0.179, 0.52]   # the door's pilasters: left x from, to; right x from, to
const BACK_SLIT := [-0.15, 0.25, MF + 1.5, MF + 2.3]
const TIES := [-2.6, -0.3]   # the tie-rods (z)
const TIE_Y := MF + 2.72
# the vault's fittings
const SARC := Vector3(-1.3, VF, -1.1)
const WHEEL := Vector3(-1.3, 1.98, -1.1)
const WR := 0.5


static func looks() -> Array:
	return LOOKS


static func pal(look: int) -> Dictionary:
	match look:
		1:
			return {"stone": Color(0.15, 0.142, 0.14), "dress": Color(0.21, 0.2, 0.195), "roof": Color(0.13, 0.11, 0.11), "floor": Color(0.25, 0.23, 0.22),
				"crust": "soot", "horn": Color(0.76, 0.69, 0.53), "horn_tip": Color(0.1, 0.085, 0.08), "iron": Color(0.1, 0.095, 0.09),
				"door": Color(0.22, 0.12, 0.1, 0.4), "door_frame": Color(0.16, 0.1, 0.08, 0.4), "glow": Color(1.0, 0.3, 0.1), "glow_e": 1.15,
				"inside": Color(1.0, 0.55, 0.4), "wax": Color(0.3, 0.06, 0.05), "bones": false, "ash": false}
		2:
			return {"stone": Color(0.47, 0.41, 0.34), "dress": Color(0.6, 0.53, 0.43), "roof": Color(0.21, 0.18, 0.16), "floor": Color(0.45, 0.4, 0.34),
				"crust": "soot", "horn": Color(0.84, 0.78, 0.64), "horn_tip": Color(0.42, 0.36, 0.28), "iron": Color(0.12, 0.11, 0.1),
				"door": Color(0.27, 0.19, 0.13, 0.4), "door_frame": Color(0.21, 0.15, 0.1, 0.4), "glow": Color(1.0, 0.38, 0.14), "glow_e": 1.0,
				"inside": Color(1.0, 0.8, 0.62), "wax": Color(0.86, 0.8, 0.66), "bones": true, "bone": Color(0.84, 0.79, 0.66), "ash": false}
		3:
			return {"stone": Color(0.42, 0.41, 0.4), "dress": Color(0.52, 0.51, 0.49), "roof": Color(0.25, 0.25, 0.27), "floor": Color(0.4, 0.39, 0.38),
				"crust": "ash", "horn": Color(0.14, 0.13, 0.125), "horn_tip": Color(0.4, 0.12, 0.08), "iron": Color(0.11, 0.105, 0.1),
				"door": Color(0.3, 0.28, 0.26, 0.4), "door_frame": Color(0.24, 0.22, 0.2, 0.4), "glow": Color(1.0, 0.36, 0.15), "glow_e": 1.0,
				"inside": Color(0.85, 0.88, 0.95), "wax": Color(0.8, 0.78, 0.74), "bones": false, "ash": true, "ash_col": Color(0.8, 0.79, 0.77)}
	return {"stone": Color(0.5, 0.5, 0.47), "dress": Color(0.58, 0.57, 0.53), "roof": Color(0.3, 0.33, 0.37), "floor": Color(0.44, 0.43, 0.41),
		"crust": "moss", "horn": Color(0.55, 0.54, 0.5), "horn_tip": Color(0.3, 0.3, 0.28), "iron": Color(0.12, 0.115, 0.11),
		"door": Color(0.31, 0.23, 0.16, 0.4), "door_frame": Color(0.25, 0.18, 0.12, 0.4), "glow": Color(1.0, 0.42, 0.18), "glow_e": 0.85,
		"inside": Color(0.78, 0.84, 0.95), "wax": Color(0.86, 0.82, 0.7), "bones": false, "ash": false}


# ---------------------------------------------------------------- the lines everything is drawn and built from

# The lean: x moves LEAN per metre above the floor (a shear, so every flat face stays flat).
static func lx() -> Transform3D:
	return Transform3D(Basis(Vector3(1, 0, 0), Vector3(LEAN, 1, 0), Vector3(0, 0, 1)), Vector3(-LEAN * MF, 0, 0))


# How far the roof has sagged at z (0 at the verges, SAG at ZM, straight between: each half of each side is flat).
static func sag(z: float) -> float:
	var half := (MZ1 + VERGE) - ZM
	return SAG * clampf(1.0 - absf(z - ZM) / half, 0.0, 1.0)


# The roof's top at d metres from the ridge (x) and z, and its underside straight below.
static func roof_top(d: float, z: float) -> float:
	return EAVE - 0.02 + RTH * sqrt(1.0 + PITCH * PITCH) + PITCH * ((MX1 - MX0) * 0.5 - d) - sag(z)


static func roof_under(d: float, z: float) -> float:
	return roof_top(d, z) - RTH * sqrt(1.0 + PITCH * PITCH)


# The side walls' tops at z (2 cm up into the roof at their outer faces).
static func wall_top(z: float) -> float:
	return EAVE - sag(z)


static func _rise_in() -> float:
	return (MF - VF) / N_IN


static func _rise_out() -> float:
	return MF / N_OUT


# The foot of the inner stair's ramp (z) and of the outer steps' ramp.
static func _in_foot() -> float:
	return ST_TOP - N_IN * RUN_IN


static func _out_foot() -> float:
	return PZ1 + N_OUT * RUN_OUT


# The mound, cut into boxes that only meet (never overlap, so no two faces share a plane where both show):
# [corner, corner]. Built solid; drawn as rubble with squared tops.
static func _plinth() -> Array:
	var o := []
	o.append([Vector3(PX0, 0, PZ0), Vector3(LOC_X, MF, PZ1)])
	var bands := [[0.0, LOC_Y[0][0]], [LOC_Y[0][1], LOC_Y[1][0]], [LOC_Y[1][1], MF]]
	for bd: Array in bands:
		o.append([Vector3(LOC_X, bd[0], RZ0), Vector3(RX0, bd[1], RZ1)])
	for row: Array in LOC_Y:
		var zs := [RZ0]
		for lz: Array in LOC_Z:
			zs.append(lz[0])
			zs.append(lz[1])
		zs.append(RZ1)
		for i in range(0, zs.size(), 2):
			o.append([Vector3(LOC_X, row[0], zs[i]), Vector3(RX0, row[1], zs[i + 1])])
	o.append([Vector3(LOC_X, 0, PZ0), Vector3(PX1, MF, NICHE_Z)])
	o.append([Vector3(LOC_X, 0, NICHE_Z), Vector3(NICHE[0], MF, RZ0)])
	o.append([Vector3(NICHE[1], 0, NICHE_Z), Vector3(PX1, MF, RZ0)])
	o.append([Vector3(NICHE[0], 0, NICHE_Z), Vector3(NICHE[1], NICHE[2], RZ0)])
	o.append([Vector3(NICHE[0], NICHE[3], NICHE_Z), Vector3(NICHE[1], MF, RZ0)])
	o.append([Vector3(LOC_X, 0, RZ1), Vector3(SLIT[0], MF, PZ1)])
	o.append([Vector3(SLIT[1], 0, RZ1), Vector3(PX1, MF, PZ1)])
	o.append([Vector3(SLIT[0], 0, RZ1), Vector3(SLIT[1], SLIT[2], PZ1)])
	o.append([Vector3(SLIT[0], SLIT[3], RZ1), Vector3(SLIT[1], MF, PZ1)])
	o.append([Vector3(SX1, 0, RZ0), Vector3(PX1, MF, RZ1)])
	o.append([Vector3(RX1, VF, LZ), Vector3(SWX, MF, RZ1)])
	o.append([Vector3(SWX, VF, ST_TOP), Vector3(SX1, MF, RZ1)])
	o.append([Vector3(RX0, VC, RZ0), Vector3(SX1, MF, LZ)])
	o.append([Vector3(RX0, VC, LZ), Vector3(RX1, MF, RZ1)])
	return o


# The parapet round the stairwell up top: [corner, corner].
static func _guard() -> Array:
	return [[Vector3(RX1, MF, GUARD_Z[0]), Vector3(SWX, MF + 0.95, GUARD_Z[1])], [Vector3(SWX, MF, GUARD_Z[0]), Vector3(SX1 + 0.07 + LEAN, MF + 0.95, LZ)]]


# The mound's coping lip round the terrace (none where the steps come up) and its footing: [corner, corner].
static func _coping() -> Array:
	var y0 := MF - 0.08
	var y1 := MF + 0.14
	var o := []
	o.append([Vector3(PX0 - 0.06, y0, PZ1 - 0.24), Vector3(OSX0 - CHEEK, y1, PZ1 + 0.06)])
	o.append([Vector3(OSX1 + CHEEK, y0, PZ1 - 0.24), Vector3(PX1 + 0.06, y1, PZ1 + 0.06)])
	o.append([Vector3(PX0 - 0.06, y0, PZ0 - 0.06), Vector3(PX1 + 0.06, y1, PZ0 + 0.24)])
	o.append([Vector3(PX0 - 0.06, y0, PZ0 + 0.24), Vector3(PX0 + 0.24, y1, PZ1 - 0.24)])
	o.append([Vector3(PX1 - 0.24, y0, PZ0 + 0.24), Vector3(PX1 + 0.06, y1, PZ1 - 0.24)])
	return o


static func _footing() -> Array:
	var y0 := -0.04
	var y1 := 0.34
	var f := 0.08
	return [[Vector3(PX0 - f, y0, PZ0 - f), Vector3(PX1 + f, y1, PZ0)], [Vector3(PX0 - f, y0, PZ0), Vector3(PX0, y1, PZ1 + f)],
		[Vector3(PX1, y0, PZ0), Vector3(PX1 + f, y1, PZ1 + f)], [Vector3(PX0, y0, PZ1), Vector3(OSX0 - CHEEK, y1, PZ1 + f)],
		[Vector3(OSX1 + CHEEK, y0, PZ1), Vector3(PX1, y1, PZ1 + f)]]


# The buttresses: [x or z of the face it leans on, middle along it, which face ("left" / "back")].
static func _buttresses() -> Array:
	return [["left", -2.9], ["left", 0.4], ["back", -2.4], ["back", 2.0]]


static func _buttress_pts(bt: Array) -> Array:
	var c: float = bt[1]
	var out := 0.95
	var top := MF - 0.35
	var w := 0.3
	if bt[0] == "left":
		# (it leans: the foot pushed out a little to the front, as if the mound had shoved it)
		return [Vector3(PX0 - out, 0, c - w + 0.06), Vector3(PX0, 0, c - w), Vector3(PX0, 0, c + w), Vector3(PX0 - out, 0, c + w + 0.06),
			Vector3(PX0 - 0.26, top, c - w + 0.02), Vector3(PX0, top, c - w), Vector3(PX0, top, c + w), Vector3(PX0 - 0.26, top, c + w + 0.02)]
	return [Vector3(c - w - 0.05, 0, PZ0 - out), Vector3(c + w - 0.05, 0, PZ0 - out), Vector3(c + w, 0, PZ0), Vector3(c - w, 0, PZ0),
		Vector3(c - w - 0.01, top - 0.1, PZ0 - 0.26), Vector3(c + w - 0.01, top - 0.1, PZ0 - 0.26), Vector3(c + w, top - 0.1, PZ0), Vector3(c - w, top - 0.1, PZ0)]


# The front steps' cheek walls: eight corners each (a sloping top).
static func _cheek_pts(x0: float, x1: float) -> Array:
	var zf := _out_foot()
	var y_low := 0.62
	var y_high := MF + 0.34
	return [Vector3(x0, 0, PZ1), Vector3(x1, 0, PZ1), Vector3(x1, 0, zf), Vector3(x0, 0, zf),
		Vector3(x0, y_high, PZ1), Vector3(x1, y_high, PZ1), Vector3(x1, y_low, zf), Vector3(x0, y_low, zf)]


# The mausoleum's walls, plumb (leaned by lx()): [corner, corner] boxes, and the side walls' segments as eight corners.
static func _maus_boxes() -> Array:
	var o := []
	var dl := DOOR_X - DOOR_W * 0.5
	var dr := DOOR_X + DOOR_W * 0.5
	var fz := MZ1 - MT
	o.append([Vector3(MX0, MF, fz), Vector3(dl, EAVE, MZ1)])
	o.append([Vector3(dr, MF, fz), Vector3(MX1, EAVE, MZ1)])
	o.append([Vector3(dl, MF + DOOR_H, fz), Vector3(dr, EAVE, MZ1)])
	var bz := MZ0 + MT
	var bs: Array = BACK_SLIT
	o.append([Vector3(MX0, MF, MZ0), Vector3(bs[0], EAVE, bz)])
	o.append([Vector3(bs[1], MF, MZ0), Vector3(MX1, EAVE, bz)])
	o.append([Vector3(bs[0], MF, MZ0), Vector3(bs[1], bs[2], bz)])
	o.append([Vector3(bs[0], bs[3], MZ0), Vector3(bs[1], EAVE, bz)])
	return o


static func _side_walls() -> Array:
	var o := []
	for xs: Array in [[MX0, MX0 + MT], [MX1 - MT, MX1]]:
		for zs: Array in [[MZ0 + MT, ZM], [ZM, MZ1 - MT]]:
			var x0: float = xs[0]
			var x1: float = xs[1]
			var z0: float = zs[0]
			var z1: float = zs[1]
			o.append([Vector3(x0, MF, z0), Vector3(x1, MF, z0), Vector3(x1, MF, z1), Vector3(x0, MF, z1),
				Vector3(x0, wall_top(z0), z0), Vector3(x1, wall_top(z0), z0), Vector3(x1, wall_top(z1), z1), Vector3(x0, wall_top(z1), z1)])
	return o


# The gables' triangles, outer face first: [left foot, right foot, apex, which way the face looks].
static func _gables() -> Array:
	var o := []
	for g: Array in [[MZ1, Vector3.BACK], [MZ0, Vector3.FORWARD]]:
		var z: float = g[0]
		var ap := roof_under(0.0, z) + 0.02
		o.append([Vector3(MX0, EAVE, z), Vector3(MX1, EAVE, z), Vector3(RCX, ap, z), g[1]])
	return o


# The roof's four flat sheets (top faces): [eave a, eave b, ridge b, ridge a].
static func _roof_sheets() -> Array:
	var o := []
	var hs := (MX1 - MX0) * 0.5 + OH
	var zf := MZ1 + VERGE
	var zb := MZ0 - VERGE
	for s: float in [-1.0, 1.0]:
		for zs: Array in [[ZM, zf], [zb, ZM]]:
			var za: float = zs[0]
			var z2: float = zs[1]
			var pt := func(d: float, z: float) -> Vector3:
				return Vector3(RCX + s * d, roof_top(d, z), z)
			o.append([pt.call(hs, za), pt.call(hs, z2), pt.call(0.085, z2), pt.call(0.085, za)])
	return o


# The front door (DoorKit, the same spec in build() and dress()): iron-bound oak in a heavy frame, opening in and
# propped back toward the left wall. In the plumb frame (leaned with the wall).
static func front_door(look: int) -> Dictionary:
	var pl := pal(look)
	return DK.make({"at": Vector3(DOOR_X, MF + FL, MZ1 - MT * 0.5), "along": Vector3.RIGHT, "out": Vector3.BACK, "w": DOOR_W, "h": DOOR_H - FL,
		"wall": MT, "style": "oak", "leaves": 1, "hinge": -1.0, "swing": -1.0, "open": -1.0, "exterior": true, "frame": "heavy",
		"hinges": "heavy", "hardware": "ring", "col": pl["door"], "frame_col": pl["door_frame"], "metal": pl["iron"],
		"mats": {"leaf": "planks", "frame": "planks", "iron": "iron", "brass": "iron", "glass": "iron"}})


# ---------------------------------------------------------------- build(): what you walk on and bump into

# Collects DoorKit's (and our own) boxes in the plumb frame, to be leaned.
class Lean:
	var boxes: Array = []

	func cbox(c: Vector3, s: Vector3, bas := Basis()) -> void:
		boxes.append([c, s, bas])

	func solid(p0: Vector3, p1: Vector3) -> void:
		cbox((p0 + p1) * 0.5, (p1 - p0).abs())


static func build(b, look: int, HB) -> void:
	look = clampi(look, 0, 3)
	var pl := pal(look)
	var fc: Color = pl["floor"]
	# the floors (drawn here): the vault's, and the mausoleum's flags round the stairwell
	b.solid(Vector3(RX0, 0.0, RZ0), Vector3(SX1, VF, RZ1))   # (the vault floor: drawn as flagstones in dress())
	var ix0 := MX0 + MT
	var ix1 := MX1 - MT
	var iz0 := MZ0 + MT
	var iz1 := MZ1 - MT
	b.ab(HB.FLAG, Vector3(ix0, MF, iz0), Vector3(RX1, MF + FL, iz1), fc)
	b.ab(HB.FLAG, Vector3(RX1, MF, iz0), Vector3(ix1, MF + FL, GUARD_Z[0]), fc)
	b.ab(HB.FLAG, Vector3(SWX, MF, ST_TOP), Vector3(ix1, MF + FL, iz1), fc)
	b.ab(HB.FLAG, Vector3(RX1, MF, GUARD_Z[1]), Vector3(SWX, MF + FL, iz1), fc)
	# the mound, its coping and footing, the buttresses, the parapet up top
	for bx: Array in _plinth() + _coping() + _footing() + _guard():
		b.solid(bx[0], bx[1])
	for bt: Array in _buttresses():
		_hull(b, _buttress_pts(bt))
	# the front steps (solid to the ground), their cheek walls and newels, and the ramp you walk on
	var ro := _rise_out()
	for k in range(1, N_OUT):
		var z0 := PZ1 + (N_OUT - 1 - k) * RUN_OUT
		b.solid(Vector3(OSX0, 0, z0), Vector3(OSX1, k * ro, z0 + RUN_OUT))
	for xs: Array in [[OSX0 - CHEEK, OSX0], [OSX1, OSX1 + CHEEK]]:
		_hull(b, _cheek_pts(xs[0], xs[1]))
	for nw: Array in _newels():
		b.solid(nw[0], nw[1])
	var zf := _out_foot()
	var ramp := PackedVector3Array()
	for x: float in [OSX0, OSX1]:
		ramp.append_array([Vector3(x, 0.0, zf), Vector3(x, MF, PZ1), Vector3(x, 0.0, PZ1)])
	var rs := ConvexPolygonShape3D.new()
	rs.points = ramp
	rs.set_meta("ramp", true)   # (nobody sees it: a fire lies on the steps, fire_lay.gd)
	b.shapes.append([rs, Transform3D()])
	# the stair down: treads solid to the vault's floor, and the ramp along their nosings (36.5 degrees, under the
	# player's 50-degree floor limit; Ted, Dec 9: bodies stuck on a stair's first steps walk up a smooth ramp)
	var ri := _rise_in()
	for k in range(1, N_IN):
		var z0 := ST_TOP - (N_IN - k) * RUN_IN
		b.solid(Vector3(SWX, VF, z0), Vector3(SX1, VF + k * ri, z0 + RUN_IN))
	var zi := _in_foot()
	var ramp2 := PackedVector3Array()
	for x: float in [SWX, SX1]:
		ramp2.append_array([Vector3(x, VF, zi), Vector3(x, MF + FL, ST_TOP), Vector3(x, VF, ST_TOP)])
	var rs2 := ConvexPolygonShape3D.new()
	rs2.points = ramp2
	rs2.set_meta("ramp", true)
	b.shapes.append([rs2, Transform3D()])
	# the vault: the ribs, the sarcophagus (its chest solid: nothing falls in), the lid, the candle wheel
	for z: float in RIBS:
		for seg: Array in _rib_segs(z):
			_hull(b, seg)
	b.solid(SARC + Vector3(-0.62, 0, -1.28), SARC + Vector3(0.62, 0.14, 1.28))
	b.solid(SARC + Vector3(-0.5, 0.14, -1.15), SARC + Vector3(0.5, 0.86, 1.15))
	var lid := _lid_xf()
	b.cbox(lid * Vector3(0, 0.065, 0), Vector3(1.12, 0.13, 2.44), lid.basis)
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		var c := WHEEL + Vector3(cos(a), 0, sin(a)) * WR
		b.cbox(c, Vector3(0.07, 0.07, 0.4), Basis(Vector3.UP, -a))
	# the mausoleum, leaned: walls, gables, roof, door, quoins and courses, the shelf and ledge, the tie-rods, bars
	var ln := Lean.new()
	for bx: Array in _maus_boxes() + _maus_trim():
		ln.solid(bx[0], bx[1])
	DK.collide(ln, front_door(look))
	var xf := lx()
	for e: Array in ln.boxes:
		var c: Vector3 = e[0]
		var h: Vector3 = (e[1] as Vector3) * 0.5
		var bas: Basis = e[2]
		var pts := []
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					pts.append(xf * (c + bas.x.normalized() * h.x * sx + bas.y.normalized() * h.y * sy + bas.z.normalized() * h.z * sz))
		_hull(b, pts)
	for sw: Array in _side_walls():
		_hull(b, sw.map(func(p: Vector3) -> Vector3: return xf * p))
	for g: Array in _gables():
		var n: Vector3 = g[3]
		var pts := [g[0], g[1], g[2], (g[0] as Vector3) - n * MT, (g[1] as Vector3) - n * MT, (g[2] as Vector3) - n * MT]
		_hull(b, pts.map(func(p: Vector3) -> Vector3: return xf * p))
	for sh: Array in _roof_sheets():
		var nrm := _sheet_normal(sh)
		var pts := []
		for p: Vector3 in sh:
			pts.append(xf * p)
			pts.append(xf * (p - nrm * RTH))
		_hull(b, pts)
	# the slits' bars (thin, but solid: nobody squeezes through)
	for bar: Array in _bars():
		b.solid(bar[0], bar[1])
	# (the size: the whole mound, its steps and buttresses, up to the finial)
	b.lo = b.lo.min(Vector3(PX0 - 1.0, 0.0, PZ0 - 1.0))
	b.hi = b.hi.max(Vector3(PX1 + 0.1, roof_top(0.0, MZ1 + VERGE) + 1.0, _out_foot() + 0.1))


static func _hull(b, pts: Array) -> void:
	var sh := ConvexPolygonShape3D.new()
	sh.points = PackedVector3Array(pts)
	b.shapes.append([sh, Transform3D()])


static func _sheet_normal(pts: Array) -> Vector3:
	var a: Vector3 = pts[0]
	var n := ((pts[1] as Vector3) - a).cross((pts[3] as Vector3) - a).normalized()
	return n if n.y > 0.0 else -n


# The newels at the steps' feet: [corner, corner].
static func _newels() -> Array:
	var zf := _out_foot()
	return [[Vector3(OSX0 - CHEEK - 0.1, 0, zf - 0.38), Vector3(OSX0 - 0.03, 1.15, zf + 0.12)],
		[Vector3(OSX1 + 0.03, 0, zf - 0.38), Vector3(OSX1 + CHEEK + 0.1, 1.15, zf + 0.12)]]


# The mausoleum's trim that is also solid (plumb frame): base course, quoins, string courses, pilasters, the shelf,
# the ledge, the tie-rods.
static func _maus_trim() -> Array:
	var o := []
	var bt := MF + 0.32
	var p := 0.1
	o.append([Vector3(MX0 - p, MF, MZ1 - 0.3), Vector3(PIL[0], bt, MZ1 + p)])
	o.append([Vector3(PIL[3], MF, MZ1 - 0.3), Vector3(MX1 + p, bt, MZ1 + p)])
	o.append([Vector3(MX0 - p, MF, MZ0 - p), Vector3(MX1 + p, bt, MZ0 + 0.3)])
	o.append([Vector3(MX0 - p, MF, MZ0 + 0.3), Vector3(MX0 + 0.3, bt, MZ1 - 0.3)])
	o.append([Vector3(MX1 - 0.3, MF, MZ0 + 0.3), Vector3(MX1 + p, bt, MZ1 - 0.3)])
	for cx: float in [MX0, MX1]:
		for cz: float in [MZ0, MZ1]:
			var sx := -1.0 if cx < 0.0 else 1.0
			var sz := -1.0 if cz < 0.0 else 1.0
			o.append([Vector3(minf(cx + sx * 0.06, cx - sx * 0.4), bt, minf(cz + sz * 0.06, cz - sz * 0.4)),
				Vector3(maxf(cx + sx * 0.06, cx - sx * 0.4), EAVE - 0.02, maxf(cz + sz * 0.06, cz - sz * 0.4))])
	for z: Array in [[MZ1 - 0.05, MZ1 + 0.12], [MZ0 - 0.12, MZ0 + 0.05]]:
		o.append([Vector3(MX0 - 0.1, EAVE - 0.32, z[0]), Vector3(MX1 + 0.1, EAVE - 0.14, z[1])])
	o.append([Vector3(PIL[0], MF, MZ1 - 0.01), Vector3(PIL[1], MF + DOOR_H, MZ1 + 0.13)])
	o.append([Vector3(PIL[2], MF, MZ1 - 0.01), Vector3(PIL[3], MF + DOOR_H, MZ1 + 0.13)])
	# the shelf against the back wall (two piers and a slab) and the ledge on the left wall
	var bz := MZ0 + MT
	o.append([Vector3(-1.7, MF + 0.88, bz), Vector3(0.5, MF + 0.98, bz + 0.45)])
	for px: float in [-1.55, 0.05]:
		o.append([Vector3(px, MF + FL, bz), Vector3(px + 0.3, MF + 0.88, bz + 0.38)])
	o.append([Vector3(MX0 + MT, MF + 1.05, -2.9), Vector3(MX0 + MT + 0.3, MF + 1.13, -0.2)])
	for z: float in TIES:
		o.append([Vector3(MX0 - 0.04, TIE_Y - 0.025, z - 0.025), Vector3(MX1 + 0.04, TIE_Y + 0.025, z + 0.025)])
	return o


# The lintel's two halves (it cracked over the door and the right half dropped): [middle, size, basis] in the plumb frame.
static func _lintel() -> Array:
	var y0 := MF + DOOR_H
	var h := 0.42
	var z := MZ1 + 0.075
	var left := [Vector3((-1.42 + -0.36) * 0.5, y0 + h * 0.5, z), Vector3(1.06, h, 0.17), Basis()]
	# the right half turns down about its far top corner
	var piv := Vector3(0.62, y0 + h, z)
	var bas := Basis(Vector3.BACK, deg_to_rad(4.5))
	var c := piv + bas * (Vector3((-0.34 + 0.62) * 0.5, y0 + h * 0.5, z) - piv)
	return [left, [c, Vector3(0.96, h, 0.17), bas]]


# The slits' bars: [corner, corner] (plinth frame; the back slit's are leaned in dress and build).
static func _bars() -> Array:
	var o := []
	var bz := PZ1 - 0.22
	for i in 3:
		var x := lerpf(SLIT[0], SLIT[1], (i + 1) / 4.0)
		o.append([Vector3(x - 0.02, SLIT[2], bz - 0.02), Vector3(x + 0.02, SLIT[3], bz + 0.02)])
	return o


static func _back_bars() -> Array:
	var o := []
	var bs: Array = BACK_SLIT
	var z := MZ0 + 0.15
	for i in 2:
		var x: float = lerpf(bs[0], bs[1], (i + 1) / 3.0)
		o.append([Vector3(x - 0.02, bs[2], z - 0.02), Vector3(x + 0.02, bs[3], z + 0.02)])
	return o


# A ceiling rib across the vault at z: segments of a segmental arch, each eight corners (its top 2 cm into the slab).
static func _rib_segs(z: float) -> Array:
	var o := []
	var n := 10
	var w := 0.15
	var xc := (RX0 + RX1) * 0.5
	var hw := (RX1 - RX0) * 0.5
	var low := func(x: float) -> float:
		var t := (x - xc) / hw
		return VC - 0.13 - 0.3 * t * t
	for i in n:
		var x0 := lerpf(RX0, RX1, float(i) / n)
		var x1 := lerpf(RX0, RX1, float(i + 1) / n)
		var y0: float = low.call(x0)
		var y1: float = low.call(x1)
		o.append([Vector3(x0, y0, z - w), Vector3(x1, y1, z - w), Vector3(x1, y1, z + w), Vector3(x0, y0, z + w),
			Vector3(x0, VC + 0.02, z - w), Vector3(x1, VC + 0.02, z - w), Vector3(x1, VC + 0.02, z + w), Vector3(x0, VC + 0.02, z + w)])
	return o


# The sarcophagus' lid, shoved askew: its bottom's middle and turn.
static func _lid_xf() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(-8.0)), SARC + Vector3(0.13, 0.86, 0.12))


# No windows to climb out of (the slits are barred).
static func open_windows(_look: int) -> Array:
	return []


# ---------------------------------------------------------------- dress(): the look

static var _cache := {}


static func dress(root: Node3D, look: int) -> void:
	look = clampi(look, 0, 3)
	var pl := pal(look)
	if not _cache.has(look):
		var kv := {}
		var km := {}   # (the mausoleum, drawn plumb, leaned into kv at the end)
		var ku := {}   # (the flames)
		var rng := RandomNumberGenerator.new()
		rng.seed = 7341
		_mound(kv, pl, rng)
		_steps(kv, pl, rng)
		_stair(kv, pl, rng)
		_vault_floor(kv, pl, look)
		_vault(kv, ku, pl, rng)
		_mausoleum(km, pl, look)
		_roof(km, pl)
		_merge_xf(kv, km, lx())
		if pl["bones"]:
			_ossuary(kv, pl)
		var flames: ArrayMesh = (ku["cc_flame"] as SurfaceTool).commit()
		_cache[look] = [RV._finish(kv), flames]
	var made: Array = _cache[look]
	for e: Array in made[0]:
		var mi := MeshInstance3D.new()
		mi.name = "Crypt" + str(e[0]).capitalize().replace(" ", "")
		mi.mesh = e[1]
		mi.material_override = stone_material(pl["crust"]) if e[0] == "stone" else material(e[0])
		mi.set_meta("no_collide", true)
		if e[0] in ["iron", "dark"]:
			mi.set_meta("no_grime", true)
		root.add_child(mi)
	var fm := MeshInstance3D.new()
	fm.name = "CryptFlames"
	fm.mesh = made[1]
	fm.material_override = material("cc_flame")
	FlameFX.dress(fm)
	root.add_child(fm)
	load("res://scripts/finish2_b14.gd").crypt(root, look, load("res://scripts/crooked_crypt.gd"), pl)   # (the tomb, the shelf and ledge, the parapet)
	# steady lights (never a flicker): the vault (wheel and ember), the landing (it lights the stairwell up), outside
	# the front slit, and a dim one in the mausoleum
	var gc: Color = pl["glow"]
	var ge: float = pl["glow_e"]
	K.light(root, WHEEL + Vector3(0, -0.35, 0), gc, 0.95 * ge, 6.5)
	K.light(root, Vector3(1.55, 1.25, -3.3), gc, 0.7 * ge, 4.2)
	K.light(root, Vector3((SLIT[0] + SLIT[1]) * 0.5, (SLIT[2] + SLIT[3]) * 0.5, PZ1 + 0.4), gc, 0.4 * ge, 2.4)
	K.light(root, lx() * Vector3(-0.2, MF + 2.3, -1.6), pl["inside"], 0.32, 5.0)


static func _rect(x0: float, x1: float, z0: float, z1: float) -> Array:
	return [Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z1)]


static func _blk(st: SurfaceTool, p0: Vector3, p1: Vector3, col: Color, bottom := false, side_col := Color(-1, 0, 0)) -> void:
	RV._prism(st, _rect(p0.x, p1.x, p0.z, p1.z), p0.y, p1.y, col, bottom, true, side_col)


# A six-sided solid from its eight corners: the bottom ring c[0..3], the top ring c[4..7] in the same order round.
# Every face must be flat.
static func _hex(st: SurfaceTool, c: Array, col: Color, side_col := Color(-1, 0, 0), bottom := true) -> void:
	if side_col.r < 0.0:
		side_col = col
	var mid := Vector3.ZERO
	for p: Vector3 in c:
		mid += p
	mid /= 8.0
	var faces := [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]
	for i in faces.size():
		if i == 0 and not bottom:
			continue
		var f: Array = faces[i]
		var a: Vector3 = c[f[0]]
		var b: Vector3 = c[f[1]]
		var cc: Vector3 = c[f[2]]
		var d: Vector3 = c[f[3]]
		P.grp(st)
		CP._quad(st, a, b, cc, d, col if i < 2 else side_col, (a + b + cc + d) * 0.25 - mid)
	P.grp0(st)


static func _fin(c: Color, kind: float) -> Color:
	return Color(c.r, c.g, c.b, kind)


# Copies every bucket of src into dst, each corner moved by xf (normals are made again when the buckets are finished).
static func _merge_xf(dst: Dictionary, src: Dictionary, xf: Transform3D) -> void:
	var names: Array = src.keys()
	names.sort()
	for m: String in names:
		var arr := (src[m] as SurfaceTool).commit_to_arrays()
		if arr[Mesh.ARRAY_VERTEX] == null:
			continue
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var cols = arr[Mesh.ARRAY_COLOR]
		var uv2 = arr[Mesh.ARRAY_TEX_UV2]
		var st := RV._s(dst, m)
		for i in vs.size():
			if uv2 != null:
				st.set_smooth_group(int((uv2[i] as Vector2).x))
				st.set_uv2(uv2[i])
			if cols != null:
				st.set_color(cols[i])
			st.add_vertex(xf * vs[i])
		P.grp0(st)


# ---- the mound

static func _mound(kv: Dictionary, pl: Dictionary, rng: RandomNumberGenerator) -> void:
	var st := RV._s(kv, "stone")
	var sc: Color = pl["stone"]
	var dc: Color = pl["dress"]
	for bx: Array in _plinth():
		var v := rng.randf_range(-0.025, 0.025)
		var c := sc.lightened(v) if v > 0.0 else sc.darkened(-v)
		# (a box over a room, loculus, niche or slit shows its underside)
		_blk(st, bx[0], bx[1], _fin(c, RV.ASHLAR), (bx[0] as Vector3).y > VF + 0.01, _fin(c, RV.RUBBLE))
	for bx: Array in _coping():
		_blk(st, bx[0], bx[1], _fin(dc, RV.DRESSED), true)
	for bx: Array in _footing():
		_blk(st, bx[0], bx[1], _fin(sc.darkened(0.08), RV.ASHLAR), false, _fin(sc.darkened(0.08), RV.RUBBLE))
	for bt: Array in _buttresses():
		_hex(st, _buttress_pts(bt), _fin(dc.darkened(0.05), RV.DRESSED), _fin(sc.darkened(0.03), RV.RUBBLE), false)
	# (the parapet: finish2_b14.gd)
	# the front slit's sill and lintel (dressed, standing proud), its bars
	var ir := RV._s(kv, "iron")
	# (its sill and its lintel stand 3 mm into the slit: flush with the wall's own edges, they flickered)
	_blk(st, Vector3(SLIT[0] - 0.12, SLIT[2] - 0.12, PZ1 - 0.02), Vector3(SLIT[1] + 0.12, SLIT[2] + 0.003, PZ1 + 0.07), _fin(dc, RV.DRESSED), true)
	_blk(st, Vector3(SLIT[0] - 0.14, SLIT[3] - 0.003, PZ1 - 0.02), Vector3(SLIT[1] + 0.14, SLIT[3] + 0.16, PZ1 + 0.07), _fin(dc, RV.DRESSED), true)
	var ic: Color = pl["iron"]
	for bar: Array in _bars():
		var p0: Vector3 = bar[0]
		var p1: Vector3 = bar[1]
		var m := (p0 + p1) * 0.5
		RV._rod(ir, Vector3(m.x, p0.y - 0.04, m.z), Vector3(m.x, p1.y + 0.04, m.z), 0.019, ic, 8)
	RV._rod(ir, Vector3(SLIT[0] - 0.03, (SLIT[2] + SLIT[3]) * 0.5, PZ1 - 0.26), Vector3(SLIT[1] + 0.03, (SLIT[2] + SLIT[3]) * 0.5, PZ1 - 0.26), 0.017, ic, 8)


# ---- the front steps, cheek walls and newels

static func _steps(kv: Dictionary, pl: Dictionary, rng: RandomNumberGenerator) -> void:
	var st := RV._s(kv, "stone")
	var sc: Color = pl["stone"]
	var dc: Color = pl["dress"]
	var ro := _rise_out()
	for k in range(1, N_OUT):
		var z0 := PZ1 + (N_OUT - 1 - k) * RUN_OUT
		var c := dc.darkened(rng.randf_range(0.0, 0.07))
		_blk(st, Vector3(OSX0, 0, z0), Vector3(OSX1, k * ro, z0 + RUN_OUT), _fin(c, RV.DRESSED))
	for xs: Array in [[OSX0 - CHEEK, OSX0], [OSX1, OSX1 + CHEEK]]:
		_hex(st, _cheek_pts(xs[0], xs[1]), _fin(dc, RV.DRESSED), _fin(sc, RV.RUBBLE), false)
	for nw: Array in _newels():
		var p0: Vector3 = nw[0]
		var p1: Vector3 = nw[1]
		_blk(st, p0, p1 - Vector3(0, 0.12, 0), _fin(dc, RV.DRESSED))
		_blk(st, Vector3(p0.x - 0.04, p1.y - 0.12, p0.z - 0.04), Vector3(p1.x + 0.04, p1.y, p1.z + 0.04), _fin(dc.darkened(0.05), RV.DRESSED), true)
		var face := Vector3((p0.x + p1.x) * 0.5, p0.y + 0.62, p1.z)
		_skull(RV._s(kv, "cc_skull"), face, Vector3.BACK, 1.25, dc.lightened(0.06))


# ---- the stair down

static func _stair(kv: Dictionary, pl: Dictionary, rng: RandomNumberGenerator) -> void:
	var st := RV._s(kv, "stone")
	var dc: Color = pl["dress"]
	var ri := _rise_in()
	for k in range(1, N_IN):
		var z0 := ST_TOP - (N_IN - k) * RUN_IN
		var c := dc.darkened(rng.randf_range(0.02, 0.1))
		_blk(st, Vector3(SWX, VF, z0), Vector3(SX1, VF + k * ri, z0 + RUN_IN), _fin(c, RV.DRESSED))


# ---- the vault floor: worn flagstones in the look's own stone, each a little tilted and sunk, some cracked in two,
# in a bed of grime (moss in the mossy look, soot, bone dust, ash) that shows in the joints

const GROUT := [Color(0.13, 0.15, 0.08), Color(0.045, 0.04, 0.04), Color(0.2, 0.17, 0.13), Color(0.26, 0.26, 0.25)]


static func _vault_floor(kv: Dictionary, pl: Dictionary, look: int) -> void:
	var st := RV._s(kv, "stone")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5521
	var sc: Color = pl["stone"]
	var gc: Color = GROUT[look]
	# the bed: one sheet under the stones, 1.5 cm down
	_blk(st, Vector3(RX0, VF - 0.03, RZ0), Vector3(SX1, VF - 0.015, RZ1), _fin(gc, RV.DRESSED))
	var j := 0.007   # half a joint
	var z := RZ0
	while z < RZ1 - 0.05:
		var z1 := minf(z + rng.randf_range(0.42, 0.64), RZ1)
		if RZ1 - z1 < 0.25:
			z1 = RZ1
		var x := RX0 - rng.randf_range(0.0, 0.3)
		while x < SX1 - 0.05:
			var x1 := minf(x + rng.randf_range(0.4, 0.78), SX1)
			if SX1 - x1 < 0.22:
				x1 = SX1
			var x0 := maxf(x, RX0)
			var hidden := (x0 > RX1 + 0.05 and z > _in_foot() + RUN_IN + 0.05) \
				or (x0 > SARC.x - 0.55 and x1 < SARC.x + 0.55 and z > SARC.z - 1.2 and z1 < SARC.z + 1.2)
			if not hidden:
				var q := [Vector2(x0 + j, z + j), Vector2(x1 - j, z + j), Vector2(x1 - j, z1 - j), Vector2(x0 + j, z1 - j)]
				for i in 4:
					q[i] += Vector2(rng.randf_range(-0.003, 0.003), rng.randf_range(-0.003, 0.003))
				var v := rng.randf_range(0.12, 0.3)
				var col := sc.darkened(v)
				if rng.randf() < 0.18:
					# cracked across: two halves, a joint's width apart, settled differently
					var t0 := rng.randf_range(0.3, 0.7)
					var t1 := rng.randf_range(0.3, 0.7)
					var across := rng.randf() < 0.5
					var a: Vector2
					var b: Vector2
					var halves: Array
					if across:
						a = (q[0] as Vector2).lerp(q[1], t0)
						b = (q[3] as Vector2).lerp(q[2], t1)
						var nn := (b - a).orthogonal().normalized() * 0.0025
						halves = [[q[0], a + nn, b + nn, q[3]], [a - nn, q[1], q[2], b - nn]]
					else:
						a = (q[0] as Vector2).lerp(q[3], t0)
						b = (q[1] as Vector2).lerp(q[2], t1)
						var nn := (b - a).orthogonal().normalized() * 0.0025
						halves = [[q[0], q[1], b - nn, a - nn], [a + nn, b + nn, q[2], q[3]]]
					for hq: Array in halves:
						_flag(st, hq, rng, col.darkened(rng.randf_range(0.0, 0.05)))
				else:
					_flag(st, q, rng, col)
			x = x1
		z = z1


# One flagstone: a four-cornered outline (convex), its top a plane a few mm under the floor line, tilted a little.
static func _flag(st: SurfaceTool, q: Array, rng: RandomNumberGenerator, col: Color) -> void:
	var cen := Vector2.ZERO
	for p: Vector2 in q:
		cen += p
	cen /= 4.0
	var yc := VF - 0.0065 - rng.randf_range(0.0, 0.005)   # (so no corner rises over the floor line)
	var gx := rng.randf_range(-0.008, 0.008)
	var gz := rng.randf_range(-0.008, 0.008)
	var c := []
	for p: Vector2 in q:
		c.append(Vector3(p.x, VF - 0.03, p.y))
	for p: Vector2 in q:
		c.append(Vector3(p.x, yc + gx * (p.x - cen.x) + gz * (p.y - cen.y), p.y))
	_hex(st, c, _fin(col, RV.DRESSED), _fin(col.darkened(0.15), RV.DRESSED), false)


# ---- the vault: ribs and corbels, the sarcophagus, the candle wheel, the niches' sills

static func _vault(kv: Dictionary, ku: Dictionary, pl: Dictionary, rng: RandomNumberGenerator) -> void:
	var st := RV._s(kv, "stone")
	var sc: Color = pl["stone"]
	var dc: Color = pl["dress"]
	for z: float in RIBS:
		for seg: Array in _rib_segs(z):
			_hex(st, seg, _fin(dc.darkened(0.04), RV.DRESSED))
		# corbels under its ends
		for x: Array in [[RX0, RX0 + 0.22], [RX1 - 0.22, RX1]]:
			_blk(st, Vector3(x[0], VC - 0.62, z - 0.19), Vector3(x[1], VC - 0.4, z + 0.19), _fin(dc.darkened(0.08), RV.DRESSED), true)
	# the sarcophagus: drawn by finish2_b14.gd (Dec 24) but for its dark inside (the lid's off at a corner) and its skulls
	var S := SARC
	_blk(RV._s(kv, "dark"), S + Vector3(-0.42, 0.14, -1.07), S + Vector3(0.42, 0.45, 1.07), Color(0.03, 0.025, 0.025))
	_skull(RV._s(kv, "cc_skull"), S + Vector3(0, 0.58, 1.15), Vector3.BACK, 1.0, dc.lightened(0.08))
	_skull(RV._s(kv, "cc_skull"), S + Vector3(0, 0.58, -1.15), Vector3.FORWARD, 1.0, dc.lightened(0.08), 1)
	# the candle wheel: a flat iron rim, four spokes to a hub, three chains up to a ring in the ceiling, eight candles
	var ir := RV._s(kv, "iron")
	var ic: Color = pl["iron"]
	P.lathe(ir, [[WR - 0.035, -0.03, ic], [WR + 0.035, -0.03], [WR + 0.035, 0.03], [WR - 0.035, 0.03], [WR - 0.035, -0.03]], WHEEL, 28)
	P.lathe(ir, [[0.0, -0.08, ic], [0.07, -0.08], [0.07, 0.06], [0.03, 0.12], [0.0, 0.12]], WHEEL, 10)
	for i in 4:
		var a := TAU * i / 4.0 + PI * 0.25
		var d := Vector3(cos(a), 0, sin(a))
		RV._rod(ir, WHEEL + d * 0.06, WHEEL + d * (WR - 0.03), 0.016, ic, 6)
	var hook := Vector3(WHEEL.x, VC - 0.04, WHEEL.z)
	P.lathe(ir, [[0.0, 0.0, ic], [0.08, 0.0], [0.08, 0.04], [0.0, 0.05]], hook, 10)
	for i in 3:
		var a := TAU * i / 3.0 + 0.3
		var foot := WHEEL + Vector3(cos(a), 0.03, sin(a)) * WR
		_chain(ir, hook, foot + Vector3(0, 0.03, 0), ic)
	var wax: Color = pl["wax"]
	if not ku.has("cc_flame"):
		var s0 := SurfaceTool.new()
		s0.begin(Mesh.PRIMITIVE_TRIANGLES)
		ku["cc_flame"] = s0
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		var c := WHEEL + Vector3(cos(a), 0.03, sin(a)) * WR
		c.y = WHEEL.y + 0.03
		var h := rng.randf_range(0.11, 0.17)
		P.lathe(ir, [[0.0, 0.0, ic], [0.055, 0.0], [0.055, 0.018], [0.0, 0.018]], c, 10)
		P.lathe(RV._s(kv, "paint"), [[0.0, 0.0, wax], [0.028, 0.0], [0.028, h - 0.012], [0.022, h], [0.0, h]], c + Vector3(0, 0.018, 0), 10)
		P.lathe(RV._s(kv, "dark"), [[0.0, 0.0, Color(0.05, 0.04, 0.03)], [0.003, 0.0], [0.002, 0.03], [0.0, 0.032]], c + Vector3(0, 0.018 + h, 0), 4)
		_flame(ku["cc_flame"], c + Vector3(0, 0.018 + h + 0.01, 0), 0.038, 0.12, rng.randf())
	# the loculi and the niche: dressed sills (each a little proud and in front of the shelf it sits on)
	for row: Array in LOC_Y:
		for lz: Array in LOC_Z:
			_blk(st, Vector3(RX0 - 0.03, row[0] - 0.08, lz[0] - 0.06), Vector3(RX0 + 0.04, row[0] + 0.012, lz[1] + 0.06), _fin(dc.darkened(0.04), RV.DRESSED), true)
	_blk(st, Vector3(NICHE[0] - 0.08, NICHE[2] - 0.1, RZ0 - 0.03), Vector3(NICHE[1] + 0.08, NICHE[2] + 0.012, RZ0 + 0.05), _fin(dc.darkened(0.04), RV.DRESSED), true)
	# a skull carved over the niche
	_skull(RV._s(kv, "cc_skull"), Vector3((NICHE[0] + NICHE[1]) * 0.5, NICHE[3] + 0.2, RZ0), Vector3.BACK, 0.95, sc.lightened(0.12), 2)   # (clear above the niche: its cut back must be against the wall)


# A candle flame: the shared one (flame_fx.gd, Dec 14), a card the shader turns to the camera. `w` and `h` are the
# old crossed cards' half width and height.
static func _flame(st: SurfaceTool, at: Vector3, w: float, h: float, phase: float) -> void:
	FlameFX.add(st, at - Vector3(0, 0.006, 0), h * 0.8, w * 0.34, {"seed": phase})


# A chain of closed oval links from a to b.
static func _chain(st: SurfaceTool, a: Vector3, b: Vector3, col: Color) -> void:
	var d := (b - a).normalized()
	var f1 := d.cross(Vector3.RIGHT if absf(d.x) < 0.9 else Vector3.BACK).normalized()
	var f2 := d.cross(f1).normalized()
	var n := maxi(1, ceili(a.distance_to(b) / 0.075))
	for i in n:
		var c := a.lerp(b, (i + 0.5) / n)
		var side := f2 if i % 2 == 0 else f1
		var nrm := side.cross(d).normalized()
		var rings := []
		var mids := []
		for j in 8:
			var t := TAU * j / 8.0
			var m := c + d * cos(t) * 0.045 + side * sin(t) * 0.025
			var outw := (d * cos(t) / 0.045 + side * sin(t) / 0.025).normalized()
			var ring := []
			for q in 4:
				var a2 := TAU * q / 4.0 + PI * 0.25
				ring.append(m + (outw * cos(a2) + nrm * sin(a2)) * 0.009)
			rings.append(ring)
			mids.append(m)
		P.grp(st)
		for j in 8:
			var j2 := (j + 1) % 8
			for q in 4:
				var q2 := (q + 1) % 4
				var a3: Vector3 = rings[j][q]
				var b3: Vector3 = rings[j2][q]
				var c3: Vector3 = rings[j2][q2]
				var d3: Vector3 = rings[j][q2]
				var o := (a3 + c3) * 0.5 - ((mids[j] as Vector3) + (mids[j2] as Vector3)) * 0.5
				CP._quad(st, a3, b3, c3, d3, col, o)
		P.grp0(st)


# ---- the mausoleum (plumb; leaned afterwards)

static func _mausoleum(km: Dictionary, pl: Dictionary, look: int) -> void:
	var st := RV._s(km, "stone")
	var sc: Color = pl["stone"]
	var dc: Color = pl["dress"]
	var ash := _fin(sc, RV.ASHLAR)
	var dr := _fin(dc, RV.DRESSED)
	for bx: Array in _maus_boxes():
		_blk(st, bx[0], bx[1], ash, (bx[0] as Vector3).y > MF + 0.01)   # (the heads over the door and the slit show their undersides)
	for sw: Array in _side_walls():
		_hex(st, sw, ash, Color(-1, 0, 0), false)
	for g: Array in _gables():
		RV._sheet(st, [g[0], g[1], g[2]], MT, ash, g[3])
	# trim: base course, quoins, string courses, the door's pilasters (a dressed cap on each), shelf, ledge
	var trim := _maus_trim()
	for i in trim.size():
		var bx: Array = trim[i]
		if i >= trim.size() - TIES.size():
			continue   # (the tie-rods are iron, below)
		if i >= trim.size() - TIES.size() - 4:
			continue   # (the shelf, its piers, the ledge and its corbels: finish2_b14.gd)
		var c := dr if i != 0 and i != 1 and i != 2 and i != 3 and i != 4 else _fin(dc.darkened(0.06), RV.DRESSED)
		_blk(st, bx[0], bx[1], c, true)
	for px: Array in [[PIL[0], PIL[1]], [PIL[2], PIL[3]]]:
		_blk(st, Vector3(px[0] - 0.03, MF + DOOR_H - 0.12, MZ1 - 0.01), Vector3(px[1] + 0.03, MF + DOOR_H - 0.0, MZ1 + 0.16), _fin(dc.darkened(0.05), RV.DRESSED), true)
	# the cracked lintel (two halves, the right one dropped)
	for e: Array in _lintel():
		var c: Vector3 = e[0]
		var h: Vector3 = (e[1] as Vector3) * 0.5
		var bas: Basis = e[2]
		var pts := []
		for sy: float in [-1.0, 1.0]:
			for q: Array in [[-1.0, -1.0], [1.0, -1.0], [1.0, 1.0], [-1.0, 1.0]]:
				pts.append(c + bas * Vector3(h.x * q[0], h.y * sy, h.z * q[1]))
		_hex(st, pts, _fin(dc.lightened(0.03), RV.DRESSED))
	# the door
	DK.draw(km, front_door(look))
	# the back slit's sill and bars; the tie-rods and their anchor plates
	var ir := RV._s(km, "iron")
	var ic: Color = pl["iron"]
	var bs: Array = BACK_SLIT
	_blk(st, Vector3(bs[0] - 0.1, bs[2] - 0.09, MZ0 - 0.06), Vector3(bs[1] + 0.1, bs[2], MZ0 + 0.02), dr, true)
	for bar: Array in _back_bars():
		var p0: Vector3 = bar[0]
		var p1: Vector3 = bar[1]
		var m := (p0 + p1) * 0.5
		RV._rod(ir, Vector3(m.x, p0.y - 0.03, m.z), Vector3(m.x, p1.y + 0.03, m.z), 0.018, ic, 8)
	for z: float in TIES:
		RV._rod(ir, Vector3(MX0 - 0.05, TIE_Y, z), Vector3(MX1 + 0.05, TIE_Y, z), 0.022, ic, 8)
		for ex: float in [MX0 - 0.035, MX1 + 0.035]:
			var sx := -1.0 if ex < 0.0 else 1.0
			# an S-shaped anchor: an upright bar, a hooked head and foot
			P.hbox(ir, Vector3(ex + sx * 0.0, TIE_Y, z), Vector3(0.03, 0.62, 0.07), ic)
			P.hbox(ir, Vector3(ex, TIE_Y + 0.3, z + 0.08), Vector3(0.03, 0.06, 0.2), ic)
			P.hbox(ir, Vector3(ex, TIE_Y - 0.3, z - 0.08), Vector3(0.03, 0.06, 0.2), ic)
			RV._rod(ir, Vector3(ex, TIE_Y, z), Vector3(ex + sx * 0.05, TIE_Y, z), 0.04, ic.lightened(0.05), 8)
	# the front gable: a horned skull carved in it
	var tz := MZ1
	var tc := Vector3(RCX, EAVE + 0.5, tz)
	_skull(RV._s(km, "cc_skull"), tc, Vector3.BACK, 2.0, dc.lightened(0.06))
	for s: float in [-1.0, 1.0]:
		_horn(RV._s(km, "paint"), tc + Vector3(s * 0.16, 0.18, 0.02), Vector3.BACK, s, 0.62, 0.085, pl["horn"], pl["horn_tip"])
	# the finial: a stone block on the front apex, an iron spike with two little horns, set crooked
	var apex := Vector3(RCX, roof_top(0.0, MZ1 + 0.1), MZ1 + 0.1)
	_blk(st, apex + Vector3(-0.16, -0.25, -0.16), apex + Vector3(0.16, 0.12, 0.16), dr, true)
	var tilt := Transform3D(Basis(Vector3.BACK, deg_to_rad(9.0)) * Basis(Vector3.RIGHT, deg_to_rad(-4.0)), apex + Vector3(0, 0.12, 0))
	P.into(ir, tilt, func(t: SurfaceTool) -> void:
		P.lathe(t, [[0.0, 0.0, ic], [0.09, 0.0], [0.09, 0.06], [0.04, 0.12], [0.03, 0.5], [0.05, 0.56], [0.0, 0.95]], Vector3.ZERO, 8))
	for s: float in [-1.0, 1.0]:
		_horn(ir, tilt * Vector3(s * 0.03, 0.5, 0.0), Vector3(s, 0, 0), s, 0.32, 0.03, ic, ic.lightened(0.1), tilt.basis)
	# the back apex: a plain ball
	var bap := Vector3(RCX, roof_top(0.0, MZ0 - 0.1), MZ0 - 0.1)
	_blk(st, bap + Vector3(-0.15, -0.25, -0.15), bap + Vector3(0.15, 0.1, 0.15), dr, true)
	P.blob(st, bap + Vector3(0, 0.08, 0), Vector3(0.14, 0.13, 0.14), dr)


# ---- the roof: four flat slate sheets, a ridge roll over the crease, ash on it in the ashen look

static func _roof(km: Dictionary, pl: Dictionary) -> void:
	var rc: Color = pl["roof"]
	var sheets := _roof_sheets()
	for i in sheets.size():
		var sh: Array = sheets[i]
		RV._roof(km, "slate", sh[0], sh[1], sh[2], sh[3], RTH, rc.darkened(0.04 if i < 2 else 0.0))
		if pl["ash"] and ROOF_ASH:
			_ash_drifts(RV._s(km, "stone"), sh, pl["ash_col"], i)
	var dc: Color = pl["dress"]
	var zf := MZ1 + VERGE + 0.02
	var zb := MZ0 - VERGE - 0.02
	for zs: Array in [[zb, ZM], [ZM, zf]]:
		var a := Vector3(RCX, roof_top(0.0, zs[0]) - 0.01, zs[0])
		var b := Vector3(RCX, roof_top(0.0, zs[1]) - 0.01, zs[1])
		RV._rod(RV._s(km, "stone"), a, b, 0.1, _fin(dc.darkened(0.12), RV.DRESSED), 10)


# Ash lying in the slate courses: broken drifts along each course's tail (the slate shader's courses are 0.2 m of
# height apart), thicker toward the eave, each a low flat-topped ridge whose foot is sunk into the slates.
static func _ash_drifts(st: SurfaceTool, sh: Array, ash: Color, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9100 + seed
	var n := _sheet_normal(sh)
	var p0: Vector3 = sh[0]
	var up := (Vector3.UP - n * n.y).normalized()   # up the slope, in the sheet
	var za := minf((sh[0] as Vector3).z, (sh[1] as Vector3).z) + 0.06
	var zb := maxf((sh[0] as Vector3).z, (sh[1] as Vector3).z) - 0.06
	# the point of the sheet at height y over z (the sheet is flat)
	var at := func(y: float, z: float) -> Vector3:
		return Vector3(p0.x - (n.y * (y - p0.y) + n.z * (z - p0.z)) / n.x, y, z)
	var y_lo := maxf((sh[0] as Vector3).y, (sh[1] as Vector3).y) + 0.08
	var y_hi := minf((sh[2] as Vector3).y, (sh[3] as Vector3).y) - 0.18
	var y := ceilf(y_lo / 0.2) * 0.2
	while y < y_hi:
		var low := 1.0 - (y - y_lo) / maxf(y_hi - y_lo, 0.01)   # 1 at the eave, 0 at the ridge
		var z := za + rng.randf_range(0.0, 0.4)
		while z < zb - 0.2:
			var z1 := minf(z + rng.randf_range(0.25, 0.6 + 0.8 * low), zb)
			if rng.randf() < 0.65 + 0.3 * low:
				var w := rng.randf_range(0.08, 0.13 + 0.1 * low)
				var h := rng.randf_range(0.012, 0.02 + 0.025 * low)
				var a: Vector3 = (at.call(y, z) as Vector3) - n * 0.01
				var b: Vector3 = (at.call(y, z1) as Vector3) - n * 0.01
				var t := (b - a).normalized()
				var e := minf(0.08, (z1 - z) * 0.3)
				var lift := n * (h + 0.01)
				var c := [a, b, b + up * w, a + up * w,
					a + t * e + up * w * 0.15 + lift, b - t * e + up * w * 0.15 + lift, b - t * e + up * w * 0.6 + lift, a + t * e + up * w * 0.6 + lift]
				var col := ash.darkened(rng.randf_range(0.06, 0.24))
				_hex(st, c, _fin(col, RV.DRESSED), _fin(col.darkened(0.05), RV.DRESSED), false)
			z = z1 + rng.randf_range(0.05, 0.35 - 0.22 * low)
		y += 0.2


# ---- horns and skulls

# A horn out of a face at `root` (n: the face's outward normal), sweeping out to side s, then up. len: how long, r: how
# thick at the root; `bas` turns the whole sweep (the finial's are tilted with it).
static func _horn(st: SurfaceTool, root: Vector3, n: Vector3, s: float, len: float, r: float, col: Color, tip_col: Color, bas := Basis()) -> void:
	var side := Vector3(s, 0, 0)
	var up := Vector3.UP
	if absf(n.y) > 0.9:
		up = Vector3.BACK
	var ctl := [root + bas * (n * r * 0.5), root + bas * (side * len * 0.45 + n * len * 0.18 - up * len * 0.05),
		root + bas * (side * len * 0.95 + n * len * 0.25 + up * len * 0.2), root + bas * (side * len * 0.85 + n * len * 0.32 + up * len * 0.95)]
	var pts := [root - bas * (n * r * 0.8)]
	var radii := [0.0]
	var cols := [col]
	var N := 26
	for i in N + 1:
		var t := float(i) / N
		var u := 1.0 - t
		var p: Vector3 = ctl[0] * u * u * u + ctl[1] * 3.0 * u * u * t + ctl[2] * 3.0 * u * t * t + ctl[3] * t * t * t
		pts.append(p)
		var rib := sin(t * 38.0) * (1.0 - t)
		radii.append(r * pow(1.0 - t, 0.8) * (1.0 + 0.07 * rib) if i < N else 0.0)
		cols.append(col.lerp(tip_col, smoothstep(0.35, 0.95, t)).darkened(0.12 * maxf(-rib, 0.0)))
	_tube_c(st, pts, radii, cols, 9)


# A tube through pts, a radius and colour at each (Smithy._tri3 shades between them); a radius of 0 closes an end.
static func _tube_c(st: SurfaceTool, pts: Array, radii: Array, cols: Array, sides: int) -> void:
	var n := pts.size()
	var rings := []
	var side := Vector3.RIGHT
	for i in n:
		var t: Vector3
		if i == 0:
			t = ((pts[1] as Vector3) - (pts[0] as Vector3)).normalized()
		elif i == n - 1:
			t = ((pts[i] as Vector3) - (pts[i - 1] as Vector3)).normalized()
		else:
			t = ((pts[i + 1] as Vector3) - (pts[i - 1] as Vector3)).normalized()
		side = side - t * side.dot(t)
		if side.length() < 0.01:
			side = t.cross(Vector3.FORWARD)
		side = side.normalized()
		var upv := t.cross(side)
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			ring.append((pts[i] as Vector3) + (side * cos(a) + upv * sin(a)) * float(radii[i]))
		rings.append(ring)
	P.grp(st)
	for i in n - 1:
		var mid: Vector3 = ((pts[i] as Vector3) + (pts[i + 1] as Vector3)) * 0.5
		for j in sides:
			var a: Vector3 = rings[i][j]
			var b: Vector3 = rings[i + 1][j]
			var c: Vector3 = rings[i + 1][(j + 1) % sides]
			var d: Vector3 = rings[i][(j + 1) % sides]
			var o := (a + c) * 0.5 - mid
			if float(radii[i + 1]) > 0.0:
				Smithy._tri3(st, a, b, c, cols[i], cols[i + 1], cols[i + 1], o)
			if float(radii[i]) > 0.0:
				Smithy._tri3(st, a, c, d, cols[i], cols[i + 1], cols[i], o)
	P.grp0(st)


# A skull in relief, half sunk in a face (c: on the face, at the skull's middle; face: which way it looks), k its scale
# (1: about 23 cm across). Ted, Dec 15: "please fix the skull - especially the teeth and lower-jaw" (the old one was a
# ball with a round jaw lump and five box teeth). It is the Demon Den's anatomical skull now (den_skull.gd: braincase,
# brow, real socket and nose hollows, cheekbones, a horseshoe of fourteen shaped teeth, a lower jaw with its own
# twelve), made SKULL_K x bigger than life per unit of k, cut off flat SKULL_SINK into the face it is set in (nothing
# behind that is drawn: the cut is inside the stone, so no back pokes through a thin wall), and coloured in this
# skull's own colour: the den's shading kept as light and dark, the teeth a little paler. variant: which of the den's
# five skulls (0 whole with its jaw; 1 heavy, teeth lost; 2 no jaw; 3 no jaw, broken brow; 4 jaw agape).
# Second pass, the same day (the first read as faceted low-poly, flat white, up close): each of the den's smoothing
# regions is ONE smoothing group here (dome and face, cheekbones, jaw: soft; the socket and nose hollows and every tooth
# their own, so only those keep hard rims), skulls from SKULL_FINE up are subdivided once onto a curved surface
# (_skull_fine: PN-triangle midpoints, so the dome's outline is round too), and the colour is aged bone that belongs to
# the building: the crypt's colour warmed, mottled by a noise in world space, grimed in the crevices (worked out from
# the surface's own hollowness), underneath, round the teeth and where it goes into the stone.
const SKULL_K := 1.62
const SKULL_SINK := 0.012
const SKULL_FINE := 0.9                       # k from which a skull is subdivided all over (smaller: only its long edges)
const SKULL_EDGE := 0.04                     # (life metres) the edges a small skull still has split: they make its outline
const SKULL_AGE := Color(0.79, 0.72, 0.56)    # aged bone, mixed into the crypt's colour
const SKULL_GRIME := Color(0.24, 0.2, 0.15)   # what collects in the hollows
const SKULL_OCC := 6.0                        # how much nearby skull over a corner counts as fully shut in (a first guess)

static func _skull(st: SurfaceTool, c: Vector3, face: Vector3, k: float, col: Color, variant := 0) -> void:
	var z := face.normalized()
	var x := Vector3.UP.cross(z).normalized()
	var y := z.cross(x)
	var s := k * SKULL_K
	var xf := Transform3D(Basis(x, y, z) * s, c - y * (0.065 * k))
	var zc := -SKULL_SINK / s   # (the cut, in the skull's own space: its z = 0 is the face it is set in)
	var ref := DenSkull.PALE.get_luminance()
	var bone := col.lerp(SKULL_AGE, 0.35)
	var tooth := bone.lightened(0.1).lerp(Color(0.86, 0.8, 0.62), 0.25)
	var seed := c * 3.1 + Vector3(variant * 17.0, 0.0, 0.0)
	var gmap := {}
	var group := -1
	for t: Array in _skull_fine(variant, 1 if k >= SKULL_FINE else 2):
		if t[1] != group:   # (one smoothing group per den region, however the den's triangles come in order)
			group = t[1]
			if gmap.has(group):
				st.set_smooth_group(gmap[group])
				st.set_uv2(Vector2(gmap[group], 0))
			else:
				P.grp(st)
				gmap[group] = P._group
		var pts: Array = t[2]
		var cols: Array = t[3]
		var gr: Array = t[4]
		var base: Color = tooth if int(t[0]) == 1 else bone
		var poly := []
		var pc := []
		var pg := []
		for i in 3:   # clipped to the face: the part of the triangle in front of the cut
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[(i + 1) % 3]
			if a.z >= zc:
				poly.append(a)
				pc.append(cols[i])
				pg.append(gr[i])
			if (a.z >= zc) != (b.z >= zc):
				var f := (zc - a.z) / (b.z - a.z)
				poly.append(a.lerp(b, f))
				pc.append((cols[i] as Color).lerp(cols[(i + 1) % 3], f))
				pg.append(lerpf(gr[i], gr[(i + 1) % 3], f))
		for i in range(1, poly.size() - 1):
			for j: int in [0, i, i + 1]:
				var p: Vector3 = poly[j]
				var wp := xf * p
				var shade := clampf((pc[j] as Color).get_luminance() / ref, 0.05, 1.08)
				# a broad tone, so no two skulls are the same (the stains and pores are SKULL_SHADER's, per pixel)
				var tone := 0.88 + 0.18 * _skull_noise(wp * 5.0 + seed)
				# grime: the surface's own hollows, and a dark seat where it goes into the stone
				var g := clampf(float(pg[j]) + (1.0 - smoothstep(0.0, 0.03 / s, p.z - zc)) * 0.55, 0.0, 1.0)
				var cl := Color(base.r * shade * tone, base.g * shade * tone, base.b * shade * tone)
				st.set_color(cl.lerp(SKULL_GRIME * maxf(shade, 0.35), g * 0.85))
				st.add_vertex(wp)
	P.grp0(st)


# Smooth value noise, 0..1 (the skulls' mottling; its own hash, never the global RNG).
static func _skull_noise(p: Vector3) -> float:
	var i := p.floor()
	var f := p - i
	f = f * f * (Vector3.ONE * 3.0 - f * 2.0)
	var h := func(q: Vector3) -> float:
		var n := int(q.x) * 73856093 ^ int(q.y) * 19349663 ^ int(q.z) * 83492791
		n = (n ^ (n >> 13)) * 1274126177
		return float((n ^ (n >> 16)) & 0xffff) / 65535.0
	var x00 := lerpf(h.call(i), h.call(i + Vector3(1, 0, 0)), f.x)
	var x10 := lerpf(h.call(i + Vector3(0, 1, 0)), h.call(i + Vector3(1, 1, 0)), f.x)
	var x01 := lerpf(h.call(i + Vector3(0, 0, 1)), h.call(i + Vector3(1, 0, 1)), f.x)
	var x11 := lerpf(h.call(i + Vector3(0, 1, 1)), h.call(i + Vector3(1, 1, 1)), f.x)
	return lerpf(lerpf(x00, x10, f.y), lerpf(x01, x11, f.y), f.z)


static var _skull_cache := {}

# A den skull's triangles, wound: [bucket, group, [a, b, c], [colours]]. Each is first turned the way the den turns it
# (by its facing hint); then every piece of surface is made to agree with itself across its shared edges (a few of the
# den's triangles behind the socket's outer pillar come out wound against their neighbours from their hint alone:
# test_faces saw them as "flipped" here, and faces_known.gd lists one on the Den's caged skeleton), each piece kept the
# way most of its triangles' hints say.
static func _skull_tris(variant: int) -> Array:
	if _skull_cache.has(variant):
		return _skull_cache[variant]
	var out := []
	for t: Array in DenSkull._data(variant)["t"]:
		var pts := [t[2], t[3], t[4]]
		var cols := [t[6], t[7], t[8]]
		if ((pts[1] as Vector3) - pts[0]).cross((pts[2] as Vector3) - pts[0]).dot(t[5]) > 0.0:
			pts = [pts[0], pts[2], pts[1]]
			cols = [cols[0], cols[2], cols[1]]
		out.append([t[0], t[1], pts, cols, t[5]])
	# edges (by rounded corners) -> the triangles that use them, per bucket
	var key := func(p: Vector3) -> Vector3i: return Vector3i((p * 200000.0).round())
	var edges := {}
	for i in out.size():
		var p: Array = out[i][2]
		for e in 3:
			var a: Vector3i = key.call(p[e])
			var b: Vector3i = key.call(p[(e + 1) % 3])
			var ek := [out[i][0], a, b] if str(a) < str(b) else [out[i][0], b, a]
			if not edges.has(ek):
				edges[ek] = []
			edges[ek].append([i, str(a) < str(b)])
	var flip := {}
	var seen := {}
	var nb := {}
	for ek in edges:
		var users: Array = edges[ek]
		if users.size() == 2:   # (only edges two triangles share: a seam three meet at says nothing)
			for q in 2:
				var me: Array = users[q]
				var other: Array = users[1 - q]
				if not nb.has(me[0]):
					nb[me[0]] = []
				nb[me[0]].append([other[0], me[1] == other[1]])   # [neighbour, the two run the edge the same way]
	for s in out.size():
		if seen.has(s):
			continue
		var comp := [s]
		var rel := {s: false}
		seen[s] = true
		var head := 0
		while head < comp.size():
			var i: int = comp[head]
			head += 1
			for n: Array in nb.get(i, []):
				var j: int = n[0]
				var want: bool = rel[i] if not n[1] else not rel[i]   # (same way along a shared edge: one of the two is wrong)
				if not seen.has(j):
					seen[j] = true
					rel[j] = want
					comp.append(j)
		var votes := 0.0
		for i: int in comp:
			var p: Array = out[i][2]
			var w: Vector3 = ((p[1] as Vector3) - p[0]).cross((p[2] as Vector3) - p[0])
			var agrees: bool = w.dot(out[i][4]) <= 0.0
			votes += w.length() * (1.0 if agrees != rel[i] else -1.0)
		for i: int in comp:
			if rel[i] != (votes < 0.0):
				flip[i] = true
	for i: int in flip:
		var p: Array = out[i][2]
		var c: Array = out[i][3]
		out[i][2] = [p[0], p[2], p[1]]
		out[i][3] = [c[0], c[2], c[1]]
	# What is left is a fold: the temple's hollow face and the braincase's front, behind the socket, share an edge
	# running the same way, each facing out by its hint. The braincase's piece (the one facing forward, shut in behind
	# the face) is the one turned round.
	var runs := {}
	for i in out.size():
		var p: Array = out[i][2]
		for e in 3:
			var ek := [out[i][0], key.call(p[e]), key.call(p[(e + 1) % 3])]
			if runs.has(ek):
				var j: int = runs[ek]
				var fwd := func(q: int) -> float:
					var pp: Array = out[q][2]
					return -((pp[1] as Vector3) - pp[0]).cross((pp[2] as Vector3) - pp[0]).normalized().z
				var turn: int = j if fwd.call(j) > fwd.call(i) else i
				var tp: Array = out[turn][2]
				var tc: Array = out[turn][3]
				out[turn][2] = [tp[0], tp[2], tp[1]]
				out[turn][3] = [tc[0], tc[2], tc[1]]
			else:
				runs[ek] = i
	_skull_cache[variant] = out
	return out


static var _fine_cache := {}

# A den skull's triangles made ready to draw: [bucket, group, [a, b, c], [colours], [grime x 3]], subdivided `level`
# times. Bone regions are split onto a curved surface (each edge's middle put where a PN triangle would have it, from
# the smooth normals at its two ends), except edges a region shares with another, or that are open: those split
# straight, so neighbours still meet. The socket and nose hollows (dark cones) and the teeth are split straight / left.
# Grime (0..1) at a corner: how hollow the surface is there (its neighbours' middle against its normal), more under
# overhangs, along the seams between regions, and on a tooth near the bone it comes out of.
static func _skull_fine(variant: int, level: int) -> Array:
	var ck := variant * 10 + level
	if _fine_cache.has(ck):
		return _fine_cache[ck]
	var key := func(p: Vector3) -> Vector3i: return Vector3i((p * 200000.0).round())
	var ekey := func(a: Vector3i, b: Vector3i) -> Array: return [a, b] if str(a) < str(b) else [b, a]
	var tris := []
	var lum := {}   # mean colour per bone region: hollows are the dark ones
	for t: Array in _skull_tris(variant):
		tris.append([t[0], t[1], (t[2] as Array).duplicate(), (t[3] as Array).duplicate()])
		if int(t[0]) == 0:
			var e: Array = lum.get(t[1], [0.0, 0])
			for cc: Color in t[3]:
				e[0] += cc.get_luminance()
				e[1] += 1
			lum[t[1]] = e
	var hollow := {}
	for g in lum:
		hollow[g] = float(lum[g][0]) / int(lum[g][1]) < 0.4
	var thr := 0.0 if level == 1 else SKULL_EDGE   # (level 2: only edges longer than this are split)
	for l in (1 if level > 0 else 0):
		var nr := _skull_normals(tris, key)
		var users := {}
		for t: Array in tris:
			if int(t[0]) != 0:
				continue
			for e in 3:
				var ek: Array = ekey.call(key.call(t[2][e]), key.call(t[2][(e + 1) % 3]))
				var u: Dictionary = users.get(ek, {})
				u[t[1]] = int(u.get(t[1], 0)) + 1
				users[ek] = u
		var out := []
		for t: Array in tris:
			if int(t[0]) != 0:
				out.append(t)
				continue
			var p: Array = t[2]
			var c: Array = t[3]
			var v := [p[0], p[1], p[2], null, null, null]   # corners, then each edge's middle (if it is split)
			var vc := [c[0], c[1], c[2], null, null, null]
			var cut := []
			for e in 3:
				var a: Vector3 = p[e]
				var b: Vector3 = p[(e + 1) % 3]
				if a.distance_to(b) <= thr:
					continue
				cut.append(e)
				var ka: Vector3i = key.call(a)
				var kb: Vector3i = key.call(b)
				var u: Dictionary = users[ekey.call(ka, kb)]
				var mid := (a + b) * 0.5
				if not hollow[t[1]] and u.size() == 1 and int(u.values()[0]) == 2:
					var na: Vector3 = nr[[t[1], ka]]
					var nb: Vector3 = nr[[t[1], kb]]
					mid -= (na * (b - a).dot(na) + nb * (a - b).dot(nb)) / 8.0
				v[3 + e] = mid
				vc[3 + e] = (c[e] as Color).lerp(c[(e + 1) % 3], 0.5)
			var parts := []   # (each keeps the triangle's winding)
			match cut.size():
				0:
					parts = [[0, 1, 2]]
				1:
					var e: int = cut[0]
					parts = [[e, 3 + e, (e + 2) % 3], [3 + e, (e + 1) % 3, (e + 2) % 3]]
				2:
					var ua := 3 - int(cut[0]) - int(cut[1])   # (the edge left whole: from corner ua to the next)
					var ub := (ua + 1) % 3
					var uc := (ua + 2) % 3
					parts = [[3 + ub, uc, 3 + uc], [ua, ub, 3 + ub], [ua, 3 + ub, 3 + uc]]
				3:
					parts = [[0, 3, 5], [3, 1, 4], [5, 4, 2], [3, 4, 5]]
			for q: Array in parts:
				out.append([t[0], t[1], [v[q[0]], v[q[1]], v[q[2]]], [vc[q[0]], vc[q[1]], vc[q[2]]]])
		tris = out
	# grime
	var nr := _skull_normals(tris, key)
	var nbs := {}      # [group, corner] -> the corners joined to it
	var where := {}    # corner -> the bone regions that use it
	var cells := {}    # bone corners by 4 mm cell (for the teeth)
	for t: Array in tris:
		for e in 3:
			var kp: Vector3i = key.call(t[2][e])
			var nk := [t[1], kp]
			var lst: Dictionary = nbs.get(nk, {})
			lst[t[2][(e + 1) % 3]] = true
			lst[t[2][(e + 2) % 3]] = true
			nbs[nk] = lst
			if int(t[0]) == 0:
				var w: Dictionary = where.get(kp, {})
				w[t[1]] = true
				where[kp] = w
				var cell := Vector3i((t[2][e] as Vector3 / 0.004).floor())
				var cl: Array = cells.get(cell, [])
				cl.append(t[2][e])
				cells[cell] = cl
	# every corner by 1 cm cell, for the occlusion below: how much of the skull stands over a corner within OCC_R
	var occ_r := 0.022
	var allc := {}
	var uniq := {}
	for t: Array in tris:
		for q: Vector3 in t[2]:
			var kq: Vector3i = key.call(q)
			if not uniq.has(kq):
				uniq[kq] = true
				var cell := Vector3i((q / 0.01).floor())
				var cl: Array = allc.get(cell, [])
				cl.append(q)
				allc[cell] = cl
	var grime := {}
	for nk: Array in nbs:
		var p := Vector3(nk[1]) / 200000.0
		var n: Vector3 = nr[nk]
		var occ := 0.0
		var oc := Vector3i((p / 0.01).floor())
		for dx in range(-3, 4):
			for dy in range(-3, 4):
				for dz in range(-3, 4):
					for q: Vector3 in allc.get(oc + Vector3i(dx, dy, dz), []):
						var dq := q - p
						var d := dq.length()
						if d > 0.0015 and d < occ_r:
							occ += maxf(n.dot(dq / d) - 0.2, 0.0) * (1.0 - d / occ_r)
		occ = clampf(occ / SKULL_OCC, 0.0, 1.0)
		var lst: Dictionary = nbs[nk]
		var avg := Vector3.ZERO
		var el := 0.0
		for q: Vector3 in lst:
			avg += q
			el += q.distance_to(p)
		avg /= lst.size()
		el /= lst.size()
		var cav := n.dot(avg - p) / maxf(el, 0.0005)   # (+ hollow, - rounded)
		var g := occ * 0.85 + clampf((cav + 0.02) * 3.0, 0.0, 0.5) + maxf(-n.y, 0.0) * 0.3 + (0.45 if hollow.get(nk[0], false) else 0.0)
		if where.has(nk[1]) and (where[nk[1]] as Dictionary).size() > 1:
			g += 0.45   # (a seam: cheekbone on the face, jaw under the skull)
		if not where.has(nk[1]):   # (a tooth: dirty near the gum)
			var near := 1.0
			var cell := Vector3i((p / 0.004).floor())
			for dx in range(-1, 2):
				for dy in range(-1, 2):
					for dz in range(-1, 2):
						for q: Vector3 in cells.get(cell + Vector3i(dx, dy, dz), []):
							near = minf(near, q.distance_to(p) / 0.006)
			g = 0.1 + (1.0 - clampf(near, 0.0, 1.0)) * 0.45 + occ * 0.3
		grime[nk] = clampf(g, 0.0, 1.0)
	var res := []
	for t: Array in tris:
		var gr := []
		for e in 3:
			gr.append(grime[[t[1], key.call(t[2][e])]])
		res.append([t[0], t[1], t[2], t[3], gr])
	_fine_cache[ck] = res
	return res


# Smooth normals of drawn triangles, [group, corner] -> outward (area-weighted; Godot's front faces wind clockwise).
static func _skull_normals(tris: Array, key: Callable) -> Dictionary:
	var nr := {}
	for t: Array in tris:
		var p: Array = t[2]
		var w: Vector3 = -((p[1] as Vector3) - p[0]).cross((p[2] as Vector3) - p[0])
		for e in 3:
			var nk := [t[1], key.call(p[e])]
			nr[nk] = nr.get(nk, Vector3.ZERO) + w
	for nk in nr:
		nr[nk] = (nr[nk] as Vector3).normalized()
	return nr


# A long bone (a femur): a shaft and two knuckled ends, from a to b.
static func _bone(st: SurfaceTool, a: Vector3, b: Vector3, col: Color) -> void:
	var d := (b - a).normalized()
	RV._rod(st, a + d * 0.03, b - d * 0.03, 0.022, col, 7)
	var side := d.cross(Vector3.BACK if absf(d.z) < 0.9 else Vector3.UP).normalized()
	for e: Vector3 in [a, b]:
		for s: float in [-1.0, 1.0]:
			P.blob(st, e + side * s * 0.022 - Vector3(0, 0.03, 0), Vector3(0.03, 0.03, 0.03), col, 0.0, 0.0, Color(-1, 0, 0), 4)


# ---- the ossuary look: skulls set in rows in the mound's walls and the mausoleum's base course, crossed bones on its
# walls. Every skull is half sunk in its face (a relief, part of the wall, not a loose skull).

# Which of the den's skulls sits at a place along a row (u: metres along it): mostly jawless, as an ossuary's are.
static func _ossuary_v(u: float) -> int:
	return [2, 0, 3, 2, 1, 3, 0, 2][posmod(int(round(u * 3.3)), 8)]   # (not 4: its dropped jaw hangs out past the cut, open underneath)


static func _ossuary(kv: Dictionary, pl: Dictionary) -> void:
	var st := RV._s(kv, "paint")
	var sk := RV._s(kv, "cc_skull")
	var bc: Color = pl["bone"]
	var y := 1.55
	# the mound's front (either side of the steps, clear of the slit), its sides and back
	for x: float in [-3.75, -1.95, 1.3, 1.85, 2.4, 2.95, 3.5]:
		_skull(sk, Vector3(x, y, PZ1), Vector3.BACK, 0.85, bc.darkened(0.04 * (int(x * 7.0) % 3)), _ossuary_v(x))
	for z: float in [-4.1, -3.5, -2.2, -1.65, -1.1, -0.45, 1.05, 1.65]:
		_skull(sk, Vector3(PX0, y, z), Vector3.LEFT, 0.85, bc, _ossuary_v(z))
		_skull(sk, Vector3(PX1, y, z), Vector3.RIGHT, 0.85, bc.darkened(0.03), _ossuary_v(z + 7.0))
	for x: float in [-3.6, -3.0, -1.8, -1.2, -0.6, 0.0, 0.6, 1.2, 2.6, 3.2, 3.75]:
		_skull(sk, Vector3(x, y, PZ0), Vector3.FORWARD, 0.85, bc, _ossuary_v(x + 3.0))
	# the mausoleum (leaned): a skull row along the base course and crossed bones on the side walls
	var xf := lx()
	var bt := MF + 0.16
	for x: float in [-2.45, -1.95, 0.85, 1.35, 1.85, 2.35]:
		_skull(sk, xf * Vector3(x, bt, MZ1 + 0.1), Vector3.BACK, 0.72, bc, _ossuary_v(x + 11.0))
	for z: float in [-3.4, -2.55, -1.7, -0.85, 0.0, 0.85]:
		_skull(sk, xf * Vector3(MX0 - 0.1, bt, z), Vector3.LEFT, 0.72, bc, _ossuary_v(z + 5.0))
		_skull(sk, xf * Vector3(MX1 + 0.1, bt, z), Vector3.RIGHT, 0.72, bc.darkened(0.03), _ossuary_v(z + 13.0))
	for z: float in [-2.6, -0.3]:
		for ex: Array in [[MX0, -1.0], [MX1, 1.0]]:
			var x: float = ex[0] + float(ex[1]) * 0.03
			var c := Vector3(x, MF + 1.4, z)
			for s: float in [-1.0, 1.0]:
				_bone(st, xf * (c + Vector3(0, -0.36, -0.36 * s)), xf * (c + Vector3(0, 0.36, 0.36 * s)), bc)
			_skull(sk, xf * (c + Vector3(float(ex[1]) * 0.03, 0.0, 0)), Vector3(ex[1], 0, 0), 0.8, bc.lightened(0.03))


# ---------------------------------------------------------------- materials

# The skulls (bucket "cc_skull"): matte old bone. The vertex colour carries each skull's shading and grime (_skull);
# this adds, per pixel and in world metres, broad yellowed stains, darker blotches and fine pores, so a skull reads as
# aged bone up close however few triangles it has. (Vertex colours arrive raw in a custom shader: turned linear here.)
const SKULL_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
varying vec3 wp;

float hh(vec3 p) {
	uvec3 q = uvec3(ivec3(floor(p)) + 32768);
	uint h = q.x * 1597334677u ^ q.y * 3812015801u ^ q.z * 2798796415u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	return float(h ^ (h >> 13u)) / 4294967295.0;
}
float vn(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hh(i), hh(i + vec3(1, 0, 0)), f.x), mix(hh(i + vec3(0, 1, 0)), hh(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hh(i + vec3(0, 0, 1)), hh(i + vec3(1, 0, 1)), f.x), mix(hh(i + vec3(0, 1, 1)), hh(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 c = pow(clamp(COLOR.rgb, 0.0, 1.0), vec3(2.2));
	float st = vn(wp * 11.0) * 0.6 + vn(wp * 29.0 + 7.3) * 0.4;     // stains, 3-9 cm
	float blot = smoothstep(0.58, 0.82, st);
	float pore = vn(wp * 150.0) * 0.6 + vn(wp * 330.0 + 2.1) * 0.4;  // pits, a few mm
	c *= 0.84 + 0.28 * st;
	c = mix(c, c * vec3(0.62, 0.52, 0.38), blot * 0.55);           // yellow-brown blotches
	c *= 0.86 + 0.14 * smoothstep(0.2, 0.6, pore);
	ALBEDO = c;
	ROUGHNESS = 0.86 - 0.12 * (1.0 - blot);
	SPECULAR = 0.3;
}
"""

const FLAME_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A candle flame on two crossed cards (crooked_crypt.gd). COLOR.r: its own phase. It leans and stretches a little,
// slowly (0.2-0.4 Hz), never flickers; at most 0.9 bright as seen (under the glow threshold).
void vertex() {
	float ph = COLOR.r * 6.2831;
	float lean = sin(TIME * 2.3 + ph) * 0.6 + sin(TIME * 1.25 + ph * 1.7) * 0.4;
	VERTEX.x += lean * 0.01 * UV.y * UV.y;
	VERTEX.z += cos(TIME * 1.9 + ph) * 0.007 * UV.y * UV.y;
	VERTEX.y += (sin(TIME * 1.6 + ph * 2.3) * 0.08) * 0.12 * UV.y;
}
void fragment() {
	float y = UV.y;
	float x = abs(UV.x * 2.0 - 1.0);
	float w = pow(max(sin(3.14159 * clamp(y * 0.85 + 0.05, 0.0, 1.0)), 0.0), 0.75) * (1.0 - 0.55 * y);
	float a = 1.0 - smoothstep(w * 0.55, w, x);
	float core = (1.0 - smoothstep(0.0, w * 0.6, x)) * (1.0 - smoothstep(0.15, 0.7, y));
	vec3 outer = vec3(1.0, 0.5, 0.17);
	vec3 inner = vec3(0.98, 0.86, 0.58);
	vec3 col = mix(outer, inner, core);
	col = mix(col, vec3(0.45, 0.55, 0.9), (1.0 - smoothstep(0.0, 0.14, y)) * 0.5);
	ALBEDO = pow(col * 0.9, vec3(2.2));
	ALPHA = a * smoothstep(0.0, 0.06, y) * 0.92;
}
"""

const _MOSS_LINE := "col = mix(col, mzf.rgb, moss * 0.8);"   # (Dec 14: the kit's moss is fuzzy now, moss_glsl.gd)

static var _mats := {}
static var _shaders := {}


static func material(m: String) -> Material:
	if _mats.has(m):
		return _mats[m]
	var out: Material
	match m:
		"cc_flame":
			out = FlameFX.material("candle")
		"dark":
			out = RV._mat("paint")
		"cc_skull":   # (matte old bone: the glossy "paint" washed the skulls' grime out to a plain white)
			var sm := ShaderMaterial.new()
			sm.shader = _shader("cc_skull", SKULL_SHADER)
			out = sm
		_:
			out = RV._mat(m)
	_mats[m] = out
	return out


# The village kit's stone with its weather changed: "moss" as it is (low on the walls, in the joints, on tops);
# "soot" black in its place; "ash" pale grey ash on every top and in the joints. If the kit's shader ever changes so the
# line isn't found, the kit's own stone is used as it is.
static func stone_material(crust: String) -> Material:
	if crust == "moss":
		return RV._mat("stone")
	var key := "stone_" + crust
	if _mats.has(key):
		return _mats[key]
	var base := RV._mat("stone") as ShaderMaterial
	var out: Material = base
	if base != null and base.shader.code.contains(_MOSS_LINE) and base.shader.code.contains("uniform int mode = 0;"):
		var code := base.shader.code.replace("uniform int mode = 0;", "uniform int mode = 0;\nuniform vec3 crust_col = vec3(0.05, 0.045, 0.04);\nuniform float crust_amt = 0.75;")
		code = code.replace(_MOSS_LINE, "col = mix(col, crust_col * (0.85 + 0.3 * fine), clamp(moss * crust_amt, 0.0, 1.0));")
		var sm := base.duplicate() as ShaderMaterial
		sm.shader = _shader("stone", code)
		if crust == "ash":
			sm.set_shader_parameter("crust_col", Vector3(0.76, 0.75, 0.72))
			sm.set_shader_parameter("crust_amt", 1.25)
		else:
			sm.set_shader_parameter("crust_col", Vector3(0.05, 0.045, 0.04))
			sm.set_shader_parameter("crust_amt", 0.75)
		out = sm
	_mats[key] = out
	return out


# Every material the crypt draws with that the village kit doesn't (for fx_warmup.gd).
static func materials() -> Array:
	return [material("cc_flame"), material("cc_skull"), stone_material("soot"), stone_material("ash")]


static func _shader(key: String, code: String) -> Shader:
	if not _shaders.has(key):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(code)
		_shaders[key] = sh
	return _shaders[key]
