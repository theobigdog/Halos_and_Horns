# The music store (Ted, Dec 1: "We have all these amazing instruments now, can we make an enterable music/instrument
# store? We would add the instruments, but having the base would be nice"). A corner shop for instruments with
# nothing in it that could be taken for a prop: raised display windows either side of the door, a stage with
# steps at the back, tiered stands in the middle of the floor, shelves, a slatted wall with rails to hang things
# on (Creative's hooks fit it), a counter. build() is the part you bump into, drawn with HollowBuildings' Bld;
# dress() adds what is too fine or too round for boxes: the treble clef over the door, the awning that is a
# piano's keyboard, a neon note, gold records, a stave running round the walls, the lamps.
extends RefCounted

const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")
const RM = preload("res://scripts/refined_models.gd")

const W := 11.0
const D := 9.0
const H := 4.4
const T := 0.25
const FLOOR := 0.15
const WALL := ["#7d3f36", "#34506a", "#5d4778", "#41604c"]
const CREAM := Color(0.92, 0.88, 0.78)
const GOLD := Color(0.94, 0.73, 0.28)
const EBONY := Color(0.045, 0.045, 0.05)
const IVORY := Color(0.95, 0.94, 0.89)
const DOOR_X := 0.4
const STAGE := 0.6      # the stage's top
const SHOW := 0.64      # the display windows' floors

static var _cache := {}


static func build(b, look: int, HB) -> void:
	var wall := Color(WALL[look])
	var trim := CREAM
	var wood := Color("#8a5a34")
	var dark := Color("#4a2f1e")
	var hw := W * 0.5
	var hd := D * 0.5
	var ops := {
		"front": [HB._op(-3.05, 3.7, 0.72, 3.05, "win"), HB._op(DOOR_X, 1.9, FLOOR, 2.9, "door"), HB._op(3.45, 2.7, 0.72, 3.05, "win")],
		"right": [HB._op(-2.6, 1.5, 1.0, 2.6, "win")],
		"left": [HB._op(3.0, 1.3, 1.0, 2.6, "win")],
		"back": [HB._op(3.9, 1.6, FLOOR, 2.65, "door")],
	}
	b.shell(HB.BRICK, W, D, 0.0, H, ops, wall, trim, null, true, T, true, HB.TRIM)
	b.shell(HB.STONE, W + 0.12, D + 0.12, 0.0, 0.55, ops, Color("#8d8982"), trim, null, false, T + 0.12, false)
	# flat roof, cornice, parapet, and a stepped front to carry the clef
	var stone := Color("#a29f98")
	b.ab(HB.STONE, Vector3(-hw + T, H - 0.25, -hd + T), Vector3(hw - T, H - 0.05, hd - T), stone)
	b.shell(HB.TRIM, W + 0.3, D + 0.3, H - 0.3, H + 0.05, {}, trim, trim, null, false, T + 0.15, false)
	b.shell(HB.BRICK, W, D, H + 0.05, H + 0.55, {}, wall, trim)
	b.shell(HB.TRIM, W + 0.12, D + 0.12, H + 0.55, H + 0.67, {}, trim, trim, null, false, T + 0.12, false)
	b.ab(HB.BRICK, Vector3(DOOR_X - 1.78, H + 0.67, hd - T - 0.02), Vector3(DOOR_X + 1.78, H + 1.62, hd + 0.02), wall)
	b.ab(HB.TRIM, Vector3(DOOR_X - 1.87, H + 1.62, hd - T - 0.1), Vector3(DOOR_X + 1.87, H + 1.74, hd + 0.1), trim, false)
	for sx: float in [-1.0, 1.0]:
		b.ab(HB.TRIM, Vector3(DOOR_X + sx * 1.87, H + 0.68, hd - T - 0.06), Vector3(DOOR_X + sx * 1.7, H + 1.6, hd + 0.07), trim, false)
	# brick piers between the openings, stone-capped
	for px: float in [-hw + 0.22, -0.88, 1.72, hw - 0.22]:
		b.ab(HB.BRICK, Vector3(px - 0.2, 0.56, hd + 0.005), Vector3(px + 0.2, H - 0.42, hd + 0.11), wall.darkened(0.14), false)
		b.ab(HB.TRIM, Vector3(px - 0.25, H - 0.42, hd), Vector3(px + 0.25, H - 0.31, hd + 0.17), trim, false)
		b.ab(HB.STONE, Vector3(px - 0.24, 0.0, hd + 0.02), Vector3(px + 0.24, 0.56, hd + 0.15), Color("#97938b"), false)
	HB._floor(b, W, D, HB.PLANKS, Color("#8f6238"))
	HB._step(b, DOOR_X, hd, 2.4, stone)
	# the awning: the keys are dress()'s; this is what they lie on, and what you land on
	var out := 1.35
	var hi := 3.62
	var lo := 3.2
	var slope := Vector3(0, lo - hi, out)
	var nrm := Vector3.RIGHT.cross(slope.normalized())
	if nrm.y < 0.0:
		nrm = -nrm
	var bas := Basis(Vector3.RIGHT, nrm, Vector3.RIGHT.cross(nrm))
	b.box(HB.TRIM, Vector3(0, (hi + lo) * 0.5, hd + out * 0.5), Vector3(W - 0.3, 0.05, slope.length()), EBONY, true, bas)
	b.ab(HB.TRIM, Vector3(-hw + 0.16, lo - 0.24, hd + out - 0.02), Vector3(hw - 0.16, lo + 0.02, hd + out + 0.03), Color("#7a1f24"), false)
	# the raised floors in the two display windows
	for sh: Array in [[-hw + T, -1.12], [2.02, hw - T]]:
		b.ab(HB.PLANKS, Vector3(sh[0], FLOOR, hd - T - 1.15), Vector3(sh[1], SHOW, hd - T), wood.lightened(0.12))
		b.ab(HB.TIMBER, Vector3(float(sh[0]) + 0.01, SHOW - 0.1, hd - T - 1.19), Vector3(float(sh[1]) - 0.01, SHOW + 0.008, hd - T - 1.13), dark, false)
	# the stage at the back left: boards, a nosing, two steps, a slatted wall behind
	b.ab(HB.PLANKS, Vector3(-hw + T, FLOOR, -hd + T), Vector3(-0.2, STAGE, -1.25), wood)
	b.ab(HB.TIMBER, Vector3(-hw + T + 0.01, STAGE - 0.09, -1.28), Vector3(-0.21, STAGE + 0.008, -1.2), dark, false)
	b.ab(HB.TIMBER, Vector3(-0.23, STAGE - 0.09, -hd + T + 0.01), Vector3(-0.15, STAGE + 0.0085, -1.29), dark, false)
	b.ab(HB.PLANKS, Vector3(-3.4, FLOOR, -1.25), Vector3(-2.0, 0.38, -0.85), wood.darkened(0.1))
	var n := 26
	for i in n:
		var x := lerpf(-hw + T + 0.16, -0.36, float(i) / (n - 1))
		b.ab(HB.TIMBER, Vector3(x - 0.055, STAGE, -hd + T - 0.03), Vector3(x + 0.055, 3.55, -hd + T + 0.075 + 0.03 * (i % 2)), dark.lightened(0.08 * (i % 3)), false)
	# tiered stands in the middle of the floor, carpeted
	for s: Array in [[Vector3(-1.75, 0, 0.75), Vector2(1.5, 1.0)], [Vector3(1.75, 0, 0.75), Vector2(1.3, 1.0)]]:
		var c: Vector3 = s[0]
		var e: Vector2 = s[1]
		b.ab(HB.PLASTER, Vector3(c.x - e.x * 0.5, FLOOR, c.z - e.y * 0.5), Vector3(c.x + e.x * 0.5, 0.55, c.z + e.y * 0.5), Color("#6e1d22"))
		b.ab(HB.PLASTER, Vector3(c.x - e.x * 0.28, 0.55, c.z - e.y * 0.28), Vector3(c.x + e.x * 0.28, 0.92, c.z + e.y * 0.28), Color("#57161b"))
		b.ab(HB.TIMBER, Vector3(c.x - e.x * 0.5 - 0.02, 0.5, c.z - e.y * 0.5 - 0.02), Vector3(c.x + e.x * 0.5 + 0.02, 0.525, c.z + e.y * 0.5 + 0.02), dark, false)
	# the counter, at the back right
	b.ab(HB.BOARDS, Vector3(1.3, FLOOR, -1.95), Vector3(3.0, 1.08, -1.35), wood)
	b.ab(HB.BOARDS, Vector3(1.3, FLOOR, -3.2), Vector3(1.85, 1.08, -1.95), wood)
	b.ab(HB.TIMBER, Vector3(1.22, 1.08, -2.02), Vector3(3.08, 1.15, -1.27), dark, false)
	b.ab(HB.TIMBER, Vector3(1.23, 1.08, -3.24), Vector3(1.93, 1.142, -2.03), dark, false)
	# shelves along the right wall
	var rx := hw - T
	for y: float in [0.5, 1.15, 1.85, 2.5]:
		b.ab(HB.TIMBER, Vector3(rx - 0.44, y - 0.05, -1.57), Vector3(rx, y, 2.93), dark.lightened(0.12), false)
	for z: float in [-1.55, 0.65, 2.84]:
		b.ab(HB.TIMBER, Vector3(rx - 0.42, FLOOR, z), Vector3(rx - 0.005, 2.54, z + 0.07), dark, false)
	for y: float in [0.5, 1.15, 1.85, 2.5]:
		b.cbox(Vector3(rx - 0.22, y - 0.025, 0.68), Vector3(0.44, 0.05, 4.46))
	# the slatted wall on the left, with two rails to hang things from
	for i in 13:
		b.ab(HB.TIMBER, Vector3(-hw + T - 0.03, 1.02 + i * 0.165, -1.1), Vector3(-hw + T + 0.065, 1.02 + i * 0.165 + 0.12, 2.15), wood.darkened(0.12 + 0.07 * (i % 3)), false)
	for y: float in [1.5, 2.7]:
		b.ab(HB.IRON, Vector3(-hw + T + 0.075, y, -1.15), Vector3(-hw + T + 0.11, y + 0.045, 2.2), Color(0.16, 0.16, 0.17), false)
	# inside: cream plaster over a dark wainscot, a boarded ceiling
	# (each lining is cut back a little further round the openings than the last: no two edges in one plane)
	b.shell(HB.PLASTER, W - T * 2.0 + 0.012, D - T * 2.0 + 0.012, FLOOR + 0.01, H - 0.27, _wider(ops, 0.06), Color("#e6d9ba"), trim, null, false, 0.012, false)
	b.shell(HB.BOARDS, W - T * 2.0 + 0.03, D - T * 2.0 + 0.03, FLOOR + 0.02, 0.98, _wider(ops, 0.1), dark.lightened(0.1), trim, null, false, 0.036, false)
	b.ab(HB.PLANKS, Vector3(-hw + T + 0.05, H - 0.29, -hd + T + 0.05), Vector3(hw - T - 0.05, H - 0.255, hd - T - 0.05), wood.lightened(0.25), false)
	# ceiling beams
	for z: float in [-2.3, 0.0, 2.3]:
		b.ab(HB.TIMBER, Vector3(-hw + T, H - 0.47, z - 0.1), Vector3(hw - T, H - 0.24, z + 0.1), dark, false)


static func _wider(ops: Dictionary, by: float) -> Dictionary:
	var res := {}
	for side: String in ops:
		var list := []
		for o: Dictionary in ops[side]:
			var o2 := o.duplicate()
			o2["w"] += by
			o2["t"] += by * 0.5
			if o2["k"] == "door":   # (a band is cut back further still from a door's frame: Bld.shell)
				o2["k"] = "hole"
			if o2["k"] == "win":
				o2["b"] -= by * 0.5
			list.append(o2)
		res[side] = list
	return res


# ---------------------------------------------------------------- the fine work

static func _s(k: Dictionary, m: String) -> SurfaceTool:
	if not k.has(m):
		k[m] = P.begin()
	return k[m]


static func _mat(m: String) -> Material:
	match m:
		"gold": return RM._paint(Color.WHITE, 0.24, 0.75)
		"key": return RM._paint(Color.WHITE, 0.2, 0.0)
		"paint": return RM._paint(Color.WHITE, 0.6, 0.0)
		"iron": return RM._paint(Color.WHITE, 0.45, 0.5)
		"neon": return RM._glow(Color(1.0, 0.32, 0.6), 2.4)
		"neon2": return RM._glow(Color(0.35, 0.8, 1.0), 2.4)
		"bulb": return RM._glow(Color(1.0, 0.86, 0.6), 2.0)
	return RM._paint(Color.WHITE, 0.5, 0.0)


static func dress(root: Node3D) -> void:
	if not _cache.has("mesh"):
		var k := {}
		_awning(k)
		_clef(k, Vector3(DOOR_X, H + 1.16, D * 0.5 + 0.12), 1.0)
		_neon(k)
		_records(k)
		_stave(k)
		_lamps(k)
		var mesh := ArrayMesh.new()
		for m: String in k:
			var st: SurfaceTool = k[m]
			st.index()
			st.generate_normals()
			st.commit(mesh)
			mesh.surface_set_material(mesh.get_surface_count() - 1, _mat(m))
		_cache["mesh"] = mesh
	var mi := MeshInstance3D.new()
	mi.name = "Dressing"
	mi.mesh = _cache["mesh"]
	root.add_child(mi)
	for at: Vector3 in [Vector3(-2.6, 3.0, 0.0), Vector3(2.4, 3.0, 0.0)]:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.86, 0.64)
		l.light_energy = 0.8
		l.omni_range = 5.0
		l.light_specular = 0.0
		l.light_volumetric_fog_energy = 0.0
		l.position = at
		root.add_child(l)


# The awning is a keyboard: white keys with gaps between them, the black ones in their twos and threes, a red felt.
static func _awning(k: Dictionary) -> void:
	var st := _s(k, "key")
	var z0 := D * 0.5
	var hi := 3.62
	var lo := 3.2
	var out := 1.35
	var ang := atan2(hi - lo, out)
	var bas := Basis(Vector3.RIGHT, ang)
	var L := sqrt(out * out + (hi - lo) * (hi - lo))
	var n := 35
	var kw := (W - 0.36) / n
	var top := bas * Vector3.UP
	var along := bas * Vector3.BACK
	var root := Vector3(0, hi, z0) + top * 0.028
	for i in n:
		var x := -(W - 0.36) * 0.5 + kw * (i + 0.5)
		P.sb(st, root + Vector3(x, 0, 0) + along * (L * 0.5 + 0.05) + top * 0.024, Vector3(kw - 0.016, 0.05, L - 0.06), 0.012, IVORY, bas, 2)
		if i % 7 in [0, 1, 3, 4, 5] and i < n - 1:
			P.sb(st, root + Vector3(x + kw * 0.5, 0, 0) + along * (L * 0.33 + 0.05) + top * 0.075, Vector3(kw * 0.56, 0.075, L * 0.6), 0.016, EBONY, bas, 2)
	P.sb(_s(k, "paint"), root + along * 0.035 + top * 0.03, Vector3(W - 0.34, 0.07, 0.06), 0.02, Color(0.62, 0.08, 0.1), bas, 2)


# A treble clef, `s` tall-ish, its middle at c, standing off the wall on two pins: one drawn line thick and thin.
static func _clef(k: Dictionary, c: Vector3, s: float) -> void:
	var st := _s(k, "gold")
	var pts := [Vector2(0.02, -0.06), Vector2(0.1, 0.0), Vector2(0.13, -0.11), Vector2(0.03, -0.2), Vector2(-0.12, -0.15), Vector2(-0.18, 0.0), Vector2(-0.1, 0.18), Vector2(0.06, 0.36),
			Vector2(0.14, 0.54), Vector2(0.1, 0.68), Vector2(0.02, 0.62), Vector2(-0.03, 0.44), Vector2(0.0, 0.1), Vector2(0.06, -0.3), Vector2(0.06, -0.46), Vector2(-0.03, -0.55), Vector2(-0.12, -0.48)]
	var rad := [0.012, 0.022, 0.03, 0.034, 0.036, 0.036, 0.032, 0.028, 0.026, 0.02, 0.022, 0.026, 0.026, 0.024, 0.022, 0.022, 0.034]
	var line := []
	var r := []
	for i in pts.size() - 1:
		var a: Vector2 = pts[maxi(i - 1, 0)]
		var b: Vector2 = pts[i]
		var d: Vector2 = pts[i + 1]
		var e: Vector2 = pts[mini(i + 2, pts.size() - 1)]
		for j in 5:
			var q := b.cubic_interpolate(d, a, e, j / 5.0)
			line.append(c + Vector3(q.x, q.y - 0.06, 0.0) * s)
			r.append(lerpf(rad[i], rad[i + 1], j / 5.0) * s)
	line.append(c + Vector3(pts[-1].x, (pts[-1] as Vector2).y - 0.06, 0.0) * s)
	r.append(0.03 * s)
	CP._tube(st, line, r, GOLD, 10)
	P.blob(st, (line[-1] as Vector3) - Vector3(0, 0.045, 0) * s, Vector3(0.05, 0.045, 0.034) * s, GOLD, 0.0, 0.0, Color(-1, 0, 0), 7)
	# a note either side of it, on the same stone
	for sx: float in [-1.0, 1.0]:
		_note(st, c + Vector3(sx * 0.92, -0.2, 0), 0.62 * s, GOLD, sx > 0.0, 0.034)
	for p: Vector3 in [Vector3(0, 0.3, -0.06), Vector3(0.03, -0.3, -0.06)]:
		CP._tube(st, [c + p, c + p + Vector3(0, 0, -0.07)], [0.014, 0.014], GOLD.darkened(0.3), 6)


# A note (or two joined): its head's middle at c, `h` tall.
static func _note(st: SurfaceTool, c: Vector3, h: float, col: Color, pair: bool, deep: float) -> void:
	var heads := [Vector3.ZERO] if not pair else [Vector3(-h * 0.22, 0, 0), Vector3(h * 0.26, h * 0.06, 0)]
	for p: Vector3 in heads:
		P.into(st, Transform3D(Basis(Vector3.BACK, 0.42), c + p), func(t: SurfaceTool):
			P.blob(t, Vector3(0, -h * 0.11, 0), Vector3(h * 0.17, h * 0.11, deep), col, 0.0, 0.0, Color(-1, 0, 0), 7))
		P.sb(st, c + p + Vector3(h * 0.145, h * 0.42, 0), Vector3(h * 0.05, h * 0.84, deep * 1.1), 0.006, col, Basis(), 1)
	if pair:
		var a: Vector3 = heads[0] + Vector3(h * 0.145, h * 0.79, 0)
		var b: Vector3 = heads[1] + Vector3(h * 0.145, h * 0.79, 0)
		P.sb(st, c + (a + b) * 0.5, Vector3(a.distance_to(b) + h * 0.05, h * 0.13, deep * 1.15), 0.008, col, Basis(Vector3.BACK, (b - a).angle_to(Vector3.RIGHT)), 1)
	else:
		CP._tube(st, [c + Vector3(h * 0.16, h * 0.83, 0), c + Vector3(h * 0.26, h * 0.66, 0), c + Vector3(h * 0.4, h * 0.52, 0), c + Vector3(h * 0.36, h * 0.28, 0)],
				[h * 0.05, h * 0.055, h * 0.04, h * 0.008], col, 8)


# Neon over the stage: a guitar's outline in pink, a stave with notes in blue.
static func _neon(k: Dictionary) -> void:
	var z := -D * 0.5 + T + 0.13
	var c := Vector3(-2.85, 2.55, z)
	var body := []
	for i in 41:
		var a := TAU * i / 40.0
		var r := 0.34 + 0.07 * cos(2.0 * a) - 0.06 * cos(a) - 0.05 * exp(-pow(wrapf(a - 1.45, -PI, PI) / 0.4, 2.0)) - 0.05 * exp(-pow(wrapf(a + 1.45, -PI, PI) / 0.4, 2.0))
		body.append(c + Vector3(cos(a) * r - 0.5, sin(a) * r, 0))
	P.tube(_s(k, "neon"), body, 0.014, Color.WHITE, 6)
	P.tube(_s(k, "neon"), [c + Vector3(-0.2, 0.035, 0), c + Vector3(0.62, 0.035, 0), c + Vector3(0.68, 0.085, 0), c + Vector3(0.9, 0.07, 0), c + Vector3(0.9, -0.07, 0), c + Vector3(0.68, -0.085, 0), c + Vector3(0.62, -0.035, 0), c + Vector3(-0.2, -0.035, 0)], 0.012, Color.WHITE, 6)
	P.tube(_s(k, "neon2"), P.arc(c + Vector3(-0.4, 0, 0), Vector3.RIGHT, Vector3.UP, 0.1, 0.0, TAU, 20), 0.011, Color.WHITE, 6)
	for j in 3:
		P.tube(_s(k, "neon2"), [c + Vector3(-0.72, 0.02 * (j - 1), 0.02), c + Vector3(0.66, 0.02 * (j - 1), 0.02)], 0.004, Color.WHITE, 4)
	_note(_s(k, "neon2"), c + Vector3(1.4, 0.12, 0), 0.34, Color.WHITE, true, 0.014)
	_note(_s(k, "neon"), c + Vector3(-1.45, 0.1, 0), 0.34, Color.WHITE, false, 0.014)


# Gold and silver discs in frames, up on the back wall behind the counter.
static func _records(k: Dictionary) -> void:
	for i in 6:
		var c := Vector3(0.55 + (i % 3) * 0.72, 2.2 + (i / 3) * 0.78, -D * 0.5 + T + 0.055)
		P.sb(_s(k, "paint"), c, Vector3(0.6, 0.64, 0.03), 0.006, Color(0.06, 0.05, 0.05), Basis(), 1)
		P.sb(_s(k, "paint"), c + Vector3(0, 0, 0.012), Vector3(0.53, 0.57, 0.02), 0.004, Color(0.16, 0.05, 0.07) if i % 2 == 0 else Color(0.06, 0.08, 0.16), Basis(), 1)
		var metal := GOLD if i % 3 != 1 else Color(0.8, 0.82, 0.85)
		P.into(_s(k, "gold"), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), c + Vector3(0, 0.04, 0.024)), func(t: SurfaceTool):
			P.lathe(t, [[0.2, 0.0, metal.darkened(0.2)], [0.198, 0.006, metal], [0.165, 0.0055, metal.darkened(0.1)], [0.163, 0.006, metal], [0.125, 0.0055, metal.darkened(0.1)], [0.123, 0.006, metal], [0.075, 0.006, Color(0.7, 0.1, 0.12)], [0.012, 0.0065, Color(0.05, 0.05, 0.05)], [0.0, 0.0065]], Vector3.ZERO, 40))
		P.sb(_s(k, "gold"), c + Vector3(0, -0.225, 0.024), Vector3(0.2, 0.045, 0.006), 0.002, metal, Basis(), 1)


# Five lines of music painted round the top of the walls, with a tune on them.
static func _stave(k: Dictionary) -> void:
	var st := _s(k, "paint")
	var ink := Color(0.24, 0.1, 0.1)
	var tune := [0, 2, 4, 5, 4, 2, 3, 1, 0, 4, 6, 5, 3, 4, 2, 0]
	for side: Array in [[Vector3(-W * 0.5 + T + 0.046, 3.4, 0), Vector3.BACK, Vector3.RIGHT, D - 2.0 * T - 0.1], [Vector3(W * 0.5 - T - 0.046, 3.4, 0), Vector3.FORWARD, Vector3.LEFT, D - 2.0 * T - 0.1]]:
		var c: Vector3 = side[0]
		var u: Vector3 = side[1] * -1.0
		var n: Vector3 = side[2]
		var L: float = side[3]
		var bas := Basis(u, Vector3.UP, u.cross(Vector3.UP))
		for j in 5:
			P.hbox(st, c + Vector3.UP * (j - 2) * 0.085, Vector3(L, 0.009, 0.006), ink, bas)
		for i in tune.size():
			var at := c + u * (-L * 0.5 + 0.45 + i * (L - 0.9) / (tune.size() - 1)) + Vector3.UP * (int(tune[i]) - 4) * 0.0425
			P.into(st, Transform3D(Basis(u, Vector3.UP, u.cross(Vector3.UP)), at + n * 0.004), func(t: SurfaceTool):
				_note(t, Vector3.ZERO, 0.3, ink, false, 0.006) if i % 4 != 3 else _note(t, Vector3.ZERO, 0.28, ink, true, 0.006))


# Hanging lamps: brass shades like the bells of trumpets.
static func _lamps(k: Dictionary) -> void:
	for at: Vector3 in [Vector3(-2.6, H - 0.47, 0.0), Vector3(2.4, H - 0.47, 0.0), Vector3(DOOR_X, H - 0.47, 2.3), Vector3(-2.85, H - 0.47, -2.3)]:
		P.tube(_s(k, "iron"), [at, at + Vector3(0, -0.5, 0)], 0.008, Color(0.1, 0.1, 0.1), 6)
		P.lathe(_s(k, "gold"), [[0.03, -0.5, GOLD], [0.036, -0.58], [0.05, -0.66], [0.085, -0.73], [0.15, -0.78], [0.2, -0.795], [0.2, -0.805], [0.14, -0.79], [0.075, -0.74], [0.04, -0.66]], at, 24)
		P.blob(_s(k, "bulb"), at + Vector3(0, -0.8, 0), Vector3.ONE * 0.045, Color.WHITE, 0.0, 0.0, Color(-1, 0, 0), 6)
