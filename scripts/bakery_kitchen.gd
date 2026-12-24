# The bakery's working kitchen, as its owner asked for it (Quirky, Dec 7): two refrigerators, a three-bowl sink
# under the window and a hand sink, a range under a hood, pots and pans hanging over the island, rolling ingredient
# bins, the spiral mixer, rolling racks of sheet pans by the oven, a proofing cabinet with rolls rising in it, floor
# drains and a coved skirting all round. Out front: café tables and chairs, real doors propped open, sash windows.
# Nothing loose on a table or shelf a player can reach (those are for the map's own props).
#
# Each piece is drawn in its own space (standing on y = 0, its front toward +z, its middle at x = z = 0) into a
# dictionary of buckets named by material, and put in place by _place(). bakery.gd's dress() calls these; its
# build() has the boxes to bump into.
extends RefCounted

const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")
const BG = preload("res://scripts/bakery_goods.gd")
const DG = preload("res://scripts/display_goods.gd")

const SS := Color(0.8, 0.81, 0.83)        # brushed stainless
const SS_D := Color(0.6, 0.61, 0.63)
const DARK := Color(0.12, 0.12, 0.13)
const CHROME := Color(0.86, 0.87, 0.89)
const POLY := Color(0.95, 0.95, 0.93)     # the bins' food-safe white plastic


static func _s(k: Dictionary, m: String) -> SurfaceTool:
	if not k.has(m):
		k[m] = P.begin()
	return k[m]


# Draw make(buckets) through xf into k: once per bucket it uses (`names`), keeping that bucket's part each time.
static func _place(k: Dictionary, xf: Transform3D, names: Array, make: Callable) -> void:
	for m: String in names:
		P.into(_s(k, m), xf, func(t: SurfaceTool) -> void:
			make.call({m: t}))


# A frame turned to stand at `at`, its front (+z) looking along `front` (flat).
static func xf_at(at: Vector3, front: Vector3) -> Transform3D:
	var z := Vector3(front.x, 0.0, front.z).normalized()
	var x := Vector3.UP.cross(z)
	return Transform3D(Basis(x, Vector3.UP, z), at)


# P.hbox (crisp edges, the same shading) without the faces nobody can see: `skip` lists their outward directions
# (a drain's bars lie on its dark plate; a rack's runners end against its posts). The bakery is at its triangle budget.
static func _box_but(st: SurfaceTool, c: Vector3, s: Vector3, col: Color, skip: Array) -> void:
	var h := s * 0.5
	var ax := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	for i in 3:
		for sg: float in [-1.0, 1.0]:
			var n: Vector3 = ax[i] * sg
			if n in skip:
				continue
			var a1: Vector3 = ax[(i + 1) % 3] * h[(i + 1) % 3]
			var a2: Vector3 = ax[(i + 2) % 3] * h[(i + 2) % 3]
			var fc: Vector3 = c + n * h[i]
			var shade := col.darkened(0.02 * i + (0.03 if sg < 0.0 else 0.0)) if i != 1 else (col if sg > 0.0 else col.darkened(0.12))
			P.grp(st)
			CP._quad(st, fc - a1 - a2, fc + a1 - a2, fc + a1 + a2, fc - a1 + a2, shade, n)
	P.grp0(st)


# ---------------------------------------------------------------- refrigeration

# A reach-in refrigerator, `w` wide with `doors` solid doors: stainless, a louvred grille over the compressor with
# the temperature readout in it, gasketed doors with long bar handles and two hinges each, a kick plate.
static func fridge(k: Dictionary, w: float, doors: int) -> void:
	var st := _s(k, "steel")
	var dk := _s(k, "iron")
	var ch := _s(k, "chrome")
	var h := 2.05
	var d := 0.8
	var hz := d * 0.5
	P.hbox(st, Vector3(0, 0.12 + (h - 0.12) * 0.5, -0.02), Vector3(w, h - 0.12, d - 0.04), SS)
	P.hbox(dk, Vector3(0, 0.065, -0.02), Vector3(w - 0.06, 0.13, d - 0.1), DARK)
	# the grille: a dark recess with steel louvres across it, the readout at its right
	var gy := h - 0.11
	P.hbox(dk, Vector3(0, gy, hz - 0.035), Vector3(w - 0.08, 0.15, 0.012), DARK)
	for i in 4:
		P.hbox(st, Vector3(-0.08, gy - 0.05 + i * 0.033, hz - 0.026), Vector3(w - 0.3, 0.012, 0.014), SS.darkened(0.08), Basis(Vector3.RIGHT, -0.5))
	P.hbox(dk, Vector3(w * 0.5 - 0.13, gy, hz - 0.026), Vector3(0.12, 0.06, 0.012), Color(0.04, 0.04, 0.05))
	P.hbox(_s(k, "led_blue"), Vector3(w * 0.5 - 0.13, gy, hz - 0.019), Vector3(0.08, 0.026, 0.002), Color.WHITE)
	# the doors
	var y0 := 0.15
	var y1 := h - 0.2
	var gap := 0.008
	var dw := (w - 0.03 - (doors - 1) * gap) / doors
	for i in doors:
		var cx := -w * 0.5 + 0.015 + dw * 0.5 + i * (dw + gap)
		var dc := Vector3(cx, (y0 + y1) * 0.5, hz - 0.02 + 0.025)
		P.hbox(dk, Vector3(cx, dc.y, hz - 0.016), Vector3(dw - 0.01, y1 - y0 - 0.01, 0.008), DARK)   # the gasket
		P.sb(st, dc, Vector3(dw, y1 - y0, 0.04), 0.01, SS.lightened(0.04))
		var hs := 1.0 if i == 0 else -1.0   # (the handle on the side away from the hinge)
		if doors == 1:
			hs = 1.0
		var hx := cx + hs * (dw * 0.5 - 0.07)
		P.bar_handle(ch, Vector3(hx, dc.y - 0.32, dc.z + 0.02), Vector3(hx, dc.y + 0.32, dc.z + 0.02), Vector3.BACK, 0.045, 0.012, CHROME)
		for sy: float in [-1.0, 1.0]:
			P.lathe(ch, [[0.0, -0.05, CHROME], [0.011, -0.05], [0.011, 0.05], [0.0, 0.05]], Vector3(cx - hs * (dw * 0.5 + 0.002), dc.y + sy * (y1 - y0) * 0.38, hz + 0.01), 8)
	# feet
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			P.lathe(st, [[0.0, 0.0, SS_D], [0.025, 0.0], [0.02, 0.02], [0.02, 0.06], [0.0, 0.06]], Vector3(sx * (w * 0.5 - 0.06), 0, sz * (hz - 0.08)), 10)


# ---------------------------------------------------------------- sinks

# A three-bowl sink `L` long against a wall (its back at z = -0.33): drainboards with ribs at both ends, a rolled
# front edge, two swan-neck taps, legs on bullet feet with a rail round them. No splashback: it stands under the
# window, whose stool and apron close it off.
static func sink(k: Dictionary, L: float, top := 0.9) -> void:
	var st := _s(k, "polished")
	var d := 0.66
	var bw := 0.46
	var bd := 0.48
	var cz := 0.05
	var gap := 0.035
	var span := bw * 3.0 + gap * 2.0
	var bz0 := cz - bd * 0.5
	var bz1 := cz + bd * 0.5
	var t := 0.03
	var xs := []
	for i in 3:
		xs.append(-span * 0.5 + bw * 0.5 + i * (bw + gap))
	# the top round the bowls (strips), the bowls let into it
	P.hbox(st, Vector3(0, top - t * 0.5, (-d * 0.5 + bz0) * 0.5), Vector3(L, t, bz0 + d * 0.5), SS)
	P.hbox(st, Vector3(0, top - t * 0.5, (bz1 + d * 0.5) * 0.5), Vector3(L, t, d * 0.5 - bz1), SS)
	var cuts := [-L * 0.5]
	for x: float in xs:
		cuts.append(x - bw * 0.5)
		cuts.append(x + bw * 0.5)
	cuts.append(L * 0.5)
	for i in range(0, cuts.size(), 2):
		var a: float = cuts[i]
		var b: float = cuts[i + 1]
		P.hbox(st, Vector3((a + b) * 0.5, top - t * 0.5, cz), Vector3(b - a, t, bd), SS)
	for x: float in xs:
		P.basin(st, Vector3(x, top, cz), bw, bd, 0.3, SS_D)
		_bowl_out(st, Vector3(x, top - t, cz), bw, bd, 0.3 - t, t)
	# ribs on the drainboards, a rolled edge along the front, upturned ends
	var board := (L - span) * 0.5
	for sx: float in [-1.0, 1.0]:
		var bx := sx * (span * 0.5 + board * 0.5)
		for r in 5:
			P.hbox(st, Vector3(bx + (r - 2) * board * 0.17, top + 0.002, cz), Vector3(0.012, 0.004, bd - 0.06), SS.lightened(0.05))
		P.hbox(st, Vector3(sx * (L * 0.5 - 0.01), top + 0.04, 0), Vector3(0.02, 0.08, d), SS)
	P.tube(st, [Vector3(-L * 0.5, top - 0.005, d * 0.5), Vector3(L * 0.5, top - 0.005, d * 0.5)], 0.014, SS.lightened(0.03), 8, 0)
	tube_caps(st, [Vector3(-L * 0.5, top - 0.005, d * 0.5), Vector3(L * 0.5, top - 0.005, d * 0.5)], 0.014, SS.lightened(0.03), 8)
	P.hbox(st, Vector3(0, top - 0.07, d * 0.5 - 0.006), Vector3(L, 0.11, 0.012), SS)
	# taps between the bowls
	for i in 2:
		P.faucet(st, Vector3((xs[i] + xs[i + 1]) * 0.5, top, -d * 0.5 + 0.06), 0.42, 0.28)
	# legs up to the top's underside, each flaring into a gusset welded under it, a rail round them low down
	var lx := [-L * 0.5 + 0.06, -(span * 0.5 + 0.035), span * 0.5 + 0.035, L * 0.5 - 0.06]
	var under := top - t
	for x: float in lx:
		for sz: float in [-1.0, 1.0]:
			P.lathe(st, [[0.024, 0.0, SS_D], [0.03, 0.05, SS], [0.02, 0.09], [0.02, under - 0.08], [0.028, under - 0.03], [0.045, under]], Vector3(x, 0, sz * (d * 0.5 - 0.06)), 8)
	for sz: float in [-1.0, 1.0]:
		P.tube(st, [Vector3(lx[0], 0.22, sz * (d * 0.5 - 0.06)), Vector3(lx[3], 0.22, sz * (d * 0.5 - 0.06))], 0.012, SS, 6, 0)   # (ends in the legs)
	for x: float in lx:
		P.tube(st, [Vector3(x, 0.22, -(d * 0.5 - 0.06)), Vector3(x, 0.22, d * 0.5 - 0.06)], 0.012, SS, 6, 0)   # (ends in the legs)
	# the bowls' wastes: down from each bowl into one pipe along under them, and from that into the wall
	var wy := 0.44
	for x: float in xs:
		P.lathe(st, [[0.045, top - 0.3 + 0.004, SS_D], [0.045, top - 0.32], [0.024, top - 0.33], [0.0, top - 0.33]], Vector3(x, 0, cz), 10)
		P.tube(st, [Vector3(x, top - 0.33, cz), Vector3(x, wy, cz)], 0.022, SS_D, 8, 0)   # (ends in the trap and the pipe along)
	P.tube(st, [Vector3(xs[0], wy, cz), Vector3(xs[2], wy, cz)], 0.026, SS_D, 8)
	P.tube(st, [Vector3(xs[1], wy, cz), Vector3(xs[1], wy, -d * 0.5)], 0.026, SS_D, 8, 1)   # (into the wall)


# A sink bowl's outside, under the top (P.basin draws only its inside): four sloping sides and its floor, a hair
# outside the inside's, from `c` (the top's underside, the bowl's middle) down `deep`.
static func _bowl_out(st: SurfaceTool, c: Vector3, w: float, d: float, deep: float, rim := 0.0) -> void:
	var lo := 0.82
	var e := 0.004
	var top := [Vector3(-w * 0.5 - e, 0, -d * 0.5 - e), Vector3(w * 0.5 + e, 0, -d * 0.5 - e), Vector3(w * 0.5 + e, 0, d * 0.5 + e), Vector3(-w * 0.5 - e, 0, d * 0.5 + e)]
	var bot := []
	for p: Vector3 in top:
		bot.append(Vector3(p.x * lo, -deep - e, p.z * lo))
	for i in 4:
		var a: Vector3 = top[i]
		var b: Vector3 = top[(i + 1) % 4]
		P.grp(st)
		CP._quad(st, c + a, c + b, c + bot[(i + 1) % 4], c + bot[i], SS_D.darkened(0.05), a + b + Vector3(0, -0.3, 0))
	P.grp(st)
	CP._quad(st, c + bot[0], c + bot[1], c + bot[2], c + bot[3], SS_D.darkened(0.15), Vector3.DOWN)
	# its lip: up `rim` to the inside's mouth (front and back no top strip covers the 4 mm between them, and from
	# under the sink you saw in: Dec 9 sweep)
	if rim > 0.0:
		var mouth := [Vector3(-w * 0.5, rim, -d * 0.5), Vector3(w * 0.5, rim, -d * 0.5), Vector3(w * 0.5, rim, d * 0.5), Vector3(-w * 0.5, rim, d * 0.5)]
		for i in 4:
			var j := (i + 1) % 4
			CP._quad(st, c + top[i], c + top[j], c + mouth[j], c + mouth[i], SS_D.darkened(0.05), (top[i] as Vector3) + top[j])
	P.grp0(st)


# A hand sink on a wall (its back at z = 0): a deep oval stainless basin with a rolled rim, a splashback
# with rounded corners, a gooseneck spout run hands-free from a double foot pedal by the floor (the pedal's
# supply lines go into the wall), the tailpiece and trap into the wall. Polished stainless, like the big sink.
static func hand_sink(k: Dictionary) -> void:
	var st := _s(k, "polished")
	var top := 0.86
	var rx := 0.22
	var rz := 0.17
	var zc := 0.025 + rz
	var sq := Vector2(1.0, rz / rx)
	# the basin: outside up to a rolled rim, inside down to its floor (one turned profile, squashed to an oval)
	P.lathe(st, [[0.0, top - 0.19, SS_D], [rx * 0.5, top - 0.19], [rx * 0.82, top - 0.13], [rx * 0.97, top - 0.04, SS], [rx * 1.02, top - 0.006],
			[rx * 1.03, top + 0.004], [rx * 0.99, top + 0.012], [rx * 0.94, top + 0.002, SS_D], [rx * 0.86, top - 0.06], [rx * 0.62, top - 0.15],
			[rx * 0.3, top - 0.17], [0.0, top - 0.17]], Vector3(0, 0, zc), 18, sq)
	# the strainer, the tailpiece down, the trap's U-bend and its arm back into the wall (a flange where it goes in)
	P.lathe(st, [[0.0, top - 0.168, SS_D], [0.03, top - 0.168], [0.03, top - 0.165], [0.0, top - 0.165]], Vector3(0, 0, zc), 12)
	var ty := top - 0.4
	var trap := [Vector3(0, top - 0.19, zc), Vector3(0, ty, zc)]
	trap.append_array(P.arc(Vector3(0, ty, zc - 0.05), Vector3(0, 0, 1), Vector3(0, -1, 0), 0.05, 0.0, PI, 8).slice(1))
	trap.append(Vector3(0, ty + 0.03, zc - 0.1))
	trap.append(Vector3(0, ty + 0.06, zc - 0.13))
	trap.append(Vector3(0, ty + 0.06, 0.0))
	P.tube(st, trap, 0.018, SS_D, 8, 1)   # (its last end in the wall plate)
	P.into(st, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, ty + 0.06, 0.0)), func(tt: SurfaceTool) -> void:
		P.lathe(tt, [[0.0, 0.0, SS_D], [0.04, 0.0], [0.04, 0.006], [0.022, 0.01], [0.0, 0.01]], Vector3.ZERO, 12))
	# the splashback, its top corners rounded, and the spout standing out of it
	P.into(st, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, top - 0.01, 0.0)), func(tt: SurfaceTool) -> void:
		var outline := []
		for p: Vector2 in P.round_rect(0.5, 0.56, 0.06, 4):
			if p.y > 0.0:
				outline.append(p)
		outline.append(Vector2(-0.25, 0.0))
		outline.append(Vector2(0.25, 0.0))
		P.slab(tt, outline, -0.012, 0.0, SS))
	var sp := Vector3(0, top + 0.16, 0.012)
	P.tube(st, [sp, sp + Vector3(0, 0, 0.03)], 0.03, SS_D, 12, 0)
	tube_caps(st, [sp, sp + Vector3(0, 0, 0.03)], 0.03, SS_D, 12)
	var neck := [sp + Vector3(0, 0, 0.03), sp + Vector3(0, 0.0, 0.05)]
	neck.append_array(P.arc(sp + Vector3(0, 0.0, 0.11), Vector3(0, 0, -1), Vector3(0, 1, 0), 0.06, 0.0, PI, 10).slice(1))
	neck.append(sp + Vector3(0, -0.05, 0.17))
	P.tube(st, neck, 0.014, SS, 8, 0)
	tube_caps(st, neck, 0.014, SS_D, 8, 2)
	P.lathe(st, [[0.0, 0.0, SS_D], [0.016, 0.0], [0.018, 0.0], [0.018, 0.02, SS], [0.015, 0.024]], sp + Vector3(0, -0.07, 0.17), 10)
	# the double foot pedal: its valve body on a plate on the wall over the cove, the supply lines from it into the
	# wall, and from its foot two pedal arms sloping down to treads on the floor
	P.hbox(st, Vector3(0, 0.25, 0.004), Vector3(0.26, 0.15, 0.008), SS_D)
	var pv := Vector3(0, 0.25, 0.045)
	P.sb(st, pv, Vector3(0.22, 0.1, 0.075), 0.015, SS, Basis(), 2)
	for sx: float in [-1.0, 1.0]:
		P.tube(st, [pv + Vector3(sx * 0.07, 0.05, 0.0), pv + Vector3(sx * 0.07, 0.1, 0.0), pv + Vector3(sx * 0.07, 0.1, -0.045)], 0.008, CHROME, 6, 2)   # (its root in the pivot block)
		var a0 := pv + Vector3(sx * 0.055, -0.04, 0.03)
		var a1 := Vector3(sx * 0.055, 0.035, 0.27)
		P.tube(st, [a0, a1], 0.01, SS_D, 6, 0)   # (pivot block to tread)
		P.hbox(st, a1 + Vector3(0, -0.005, 0.04), Vector3(0.075, 0.018, 0.13), SS_D.darkened(0.25), Basis(Vector3.RIGHT, 0.12))
	# (the soap and towel dispensers beside it are bakery.gd's _wall_things(): their printed faces need UVs)


# A floor drain (at y = 0, its middle at the origin): a steel frame round a slotted grate over a dark sump.
static func drain(k: Dictionary, s := 0.28) -> void:
	var st := _s(k, "steel")
	var dk := _s(k, "iron")
	var h := s * 0.5
	P.grp(dk)
	CP._quad(dk, Vector3(-h, 0.002, -h), Vector3(h, 0.002, -h), Vector3(h, 0.002, h), Vector3(-h, 0.002, h), Color(0.07, 0.07, 0.08), Vector3.UP)
	P.grp0(dk)
	for e: Array in [[Vector3(0, 0, -h + 0.015), Vector3(s, 0.006, 0.03)], [Vector3(0, 0, h - 0.015), Vector3(s, 0.006, 0.03)],
			[Vector3(-h + 0.015, 0, 0), Vector3(0.03, 0.006, s - 0.06)], [Vector3(h - 0.015, 0, 0), Vector3(0.03, 0.006, s - 0.06)]]:
		_box_but(st, (e[0] as Vector3) + Vector3(0, 0.004, 0), e[1], SS, [Vector3.DOWN])
	for i in 7:
		_box_but(st, Vector3(-h + 0.03 + (i + 0.5) * (s - 0.06) / 7.0, 0.0035, 0), Vector3(0.012, 0.004, s - 0.06), SS.darkened(0.06), [Vector3.DOWN])


# ---------------------------------------------------------------- cooking

# A range: four burners under cast-iron trivets, an oven under them with a window, a row of knobs on the front
# rail, a high backguard with a shelf, on legs. Its back at z = -0.4.
static func range_(k: Dictionary) -> void:
	var st := _s(k, "steel")
	var ir := _s(k, "iron")
	var ch := _s(k, "chrome")
	var w := 0.9
	var d := 0.8
	var top := 0.9
	P.hbox(st, Vector3(0, (0.15 + top - 0.04) * 0.5, 0), Vector3(w, top - 0.04 - 0.15, d), SS)
	P.hbox(ir, Vector3(0, top - 0.02, 0.02), Vector3(w - 0.04, 0.04, d - 0.08), Color(0.1, 0.1, 0.11))   # (the hob)
	# (the knob rail. Dec 10, "the stove is flickery": its top was in the hob's top plane and its ends in the body's
	# sides, overlapping, and flickered as the camera moved; it stops 5 mm under the hob and 4 mm in from each side)
	P.hbox(st, Vector3(0, top - 0.0625, d * 0.5 - 0.02), Vector3(w - 0.008, 0.115, 0.06), SS.lightened(0.04))
	for i in 6:
		_knob(ch, Vector3(-w * 0.5 + 0.1 + i * (w - 0.2) / 5.0, top - 0.06, d * 0.5 + 0.01), 0.022, Color(0.14, 0.14, 0.15))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_burner(ir, Vector3(sx * 0.21, top, 0.02 + sz * 0.17), 0.11)
	# the oven door: a window, a bar handle across its top
	var dy0 := 0.2
	var dy1 := top - 0.16
	var dz := d * 0.5 + 0.015
	var wy := (dy0 + 0.14 + dy1 - 0.12) * 0.5   # (the window's middle, between the rails)
	for e: Array in [[Vector3(0, dy1 - 0.06, dz), Vector3(w - 0.06, 0.12, 0.03)], [Vector3(0, dy0 + 0.07, dz), Vector3(w - 0.06, 0.14, 0.03)],
			[Vector3(-w * 0.5 + 0.09, wy, dz), Vector3(0.12, dy1 - dy0 - 0.26, 0.03)], [Vector3(w * 0.5 - 0.09, wy, dz), Vector3(0.12, dy1 - dy0 - 0.26, 0.03)]]:
		P.hbox(st, e[0], e[1], SS.lightened(0.06))
	P.hbox(ir, Vector3(0, wy, dz - 0.008), Vector3(w - 0.3, dy1 - dy0 - 0.26, 0.01), Color(0.05, 0.05, 0.06))
	P.bar_handle(ch, Vector3(-w * 0.5 + 0.1, dy1 - 0.05, dz + 0.015), Vector3(w * 0.5 - 0.1, dy1 - 0.05, dz + 0.015), Vector3.BACK, 0.05, 0.011, CHROME)
	# the backguard and its shelf
	P.hbox(st, Vector3(0, top + 0.28, -d * 0.5 + 0.03), Vector3(w, 0.56, 0.06), SS)
	P.hbox(st, Vector3(0, top + 0.56, -d * 0.5 + 0.132), Vector3(w + 0.008, 0.025, 0.256), SS.lightened(0.03))   # (4 mm past the backguard's sides and off its back: no faces in one plane)
	for sx: float in [-1.0, 1.0]:
		P.lathe(st, [[0.0, 0.0, SS_D], [0.028, 0.0], [0.028, 0.03, SS], [0.024, 0.04], [0.024, 0.15], [0.0, 0.15]], Vector3(sx * (w * 0.5 - 0.06), 0, d * 0.5 - 0.08), 10)
		P.lathe(st, [[0.0, 0.0, SS_D], [0.028, 0.0], [0.028, 0.03, SS], [0.024, 0.04], [0.024, 0.15], [0.0, 0.15]], Vector3(sx * (w * 0.5 - 0.06), 0, -d * 0.5 + 0.08), 10)


# A box canopy hood over the range (its back at z = -0.5, its bottom edge at y = 0): straight sides and front with a
# rolled bottom edge, a flat top, a plate on the wall; inside, the bank of baffle filters sloping down from the back
# into the grease gutter (no light panel in its ceiling: Ted, Dec 10); the duct from its top to the ceiling (`duct` tall).
static func hood(k: Dictionary, duct: float) -> void:
	var st := _s(k, "steel")
	var ir := _s(k, "iron")
	var w := 1.2
	var d := 1.0
	var hgt := 0.48
	var t := 0.02
	var hw := w * 0.5
	P.hbox(st, Vector3(0, (hgt - t) * 0.5, d * 0.5 - t * 0.5), Vector3(w, hgt - t, t), SS)
	for sx: float in [-1.0, 1.0]:
		P.hbox(st, Vector3(sx * (hw - t * 0.5), (hgt - t) * 0.5, -t * 0.5), Vector3(t, hgt - t, d - t), SS)
	P.hbox(st, Vector3(0, hgt - t * 0.5, 0), Vector3(w, t, d), SS.lightened(0.03))
	P.hbox(st, Vector3(0, (hgt - t) * 0.5, -d * 0.5 + 0.004), Vector3(w - t * 2.0, hgt - t, 0.008), SS.darkened(0.15))
	P.tube(st, [Vector3(-hw, 0.0, -d * 0.5), Vector3(-hw, 0.0, d * 0.5), Vector3(hw, 0.0, d * 0.5), Vector3(hw, 0.0, -d * 0.5)], 0.012, SS.lightened(0.05), 8)
	# the filters: a frame of baffles on a slope, from the gutter up to the back plate
	var f0 := Vector3(0, 0.11, -0.2)
	var f1 := Vector3(0, hgt - t - 0.03, -d * 0.5 + 0.02)
	var fl := (f1 - f0).length()
	var fb := Basis(Vector3.RIGHT, -atan2(f0.z - f1.z, f1.y - f0.y))
	var fc := (f0 + f1) * 0.5
	var fw := w - t * 2.0 - 0.02
	P.hbox(ir, fc, Vector3(fw, fl, 0.012), Color(0.36, 0.37, 0.39), fb)
	for i in 9:
		P.hbox(st, fc + fb * Vector3(-fw * 0.5 + 0.06 + i * (fw - 0.12) / 8.0, 0, 0.012), Vector3(0.018, fl - 0.02, 0.016), SS.darkened(0.1), fb)
	P.hbox(st, fc + fb * Vector3(0, 0, 0.012), Vector3(fw - 0.008, 0.025, 0.024), SS.darkened(0.06), fb)   # (4 mm proud of the baffles' fronts: it was in their plane)
	P.hbox(st, Vector3(0, 0.09, -0.19), Vector3(fw, 0.03, 0.06), SS.darkened(0.05))   # (the gutter)
	# (no lamp panel up inside it: Ted, Dec 10, "a yellow rectangle up inside the fume hood that can be removed")
	# the duct
	P.hbox(st, Vector3(0, hgt + duct * 0.5, -0.28), Vector3(0.44, duct, 0.4), SS)


# A pot rack hung from the ceiling over the island: a steel rail frame on four rods, S-hooks, and the pans
# hanging by their handles (copper and steel, frying pans and saucepans). In its own space the rail is at y = 0,
# the ceiling `up` above; L long along x.
static func pot_rack(k: Dictionary, L: float, up: float) -> void:
	var st := _s(k, "steel")
	var hx := L * 0.5
	var hz := 0.2
	P.tube(st, [Vector3(0, 0, -hz), Vector3(hx, 0, -hz), Vector3(hx, 0, hz), Vector3(-hx, 0, hz), Vector3(-hx, 0, -hz), Vector3(0, 0, -hz)], 0.014, SS, 8)   # (begun mid-side: begun at a corner its ends missed each other, Dec 9 sweep)
	P.tube(st, [Vector3(-hx, 0, 0), Vector3(hx, 0, 0)], 0.01, SS, 6, 0)   # (both ends in the frame)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var p := Vector3(sx * (hx - 0.1), 0, sz * hz)
			P.tube(st, [p, p + Vector3(0, up - 0.02, 0)], 0.008, SS_D, 6, 0)   # (ends in the rail and the cup)
			P.lathe(st, [[0.0, up - 0.02, SS_D], [0.04, up - 0.02], [0.04, up]], Vector3(p.x, 0, p.z), 10)
	# [x, z of its hook, kind (0 frying pan, 1 saucepan), radius, copper?, which way its bottom faces]
	var hang := [[-hx + 0.22, -hz, 0, 0.15, true, -1.0], [-hx + 0.62, hz, 1, 0.09, false, 1.0], [-0.35, -hz, 0, 0.12, false, -1.0], [0.0, hz, 1, 0.1, true, 1.0],
			[0.38, -hz, 1, 0.08, true, -1.0], [hx - 0.62, hz, 0, 0.13, true, 1.0], [hx - 0.22, -hz, 0, 0.11, false, -1.0],
			[-0.72, -hz, 1, 0.08, true, -1.0], [0.73, -hz, 0, 0.1, false, -1.0], [-hx + 0.25, hz, 0, 0.1, true, 1.0], [0.34, hz, 1, 0.075, false, 1.0],
			[hx - 0.22, hz, 1, 0.085, true, 1.0]]
	for e: Array in hang:
		var hook := Vector3(float(e[0]), 0, float(e[1]))
		# the S-hook: over the rail, resting on it, and down (Ted, Dec 10: hung things must rest on what holds them,
		# never go through it). Round the rail's middle at 18.5 mm: its 3 mm wire clears the 14 mm rail even along
		# the arc's straight chords, and the leg comes down 1.5 mm clear of the rail's side.
		var hr := 0.0185
		P.tube(st, P.arc(hook, Vector3(0, 0, 1), Vector3(0, 1, 0), hr, PI, 0.0, 4), 0.003, SS_D, 3, 0)   # (a 3 mm wire: its tip left open, the bakery's budget; its last end runs on into the leg)
		P.tube(st, [hook + Vector3(0, 0.0, hr), hook + Vector3(0, -0.05, hr)], 0.003, SS_D, 3, 0)   # (the same)
		var r: float = e[3]
		var copper := bool(e[4])
		var col: Color = P.COPPER if copper else SS
		var kind: int = e[2]
		var h := r * 0.35 if kind == 0 else r * 0.95
		var handle := r * 1.5 + 0.08
		var hold := _pan(P.begin(), r, h, handle, col, copper)   # (where its hole is, in its own space)
		var bas := Basis(Vector3.UP, PI if float(e[5]) < 0.0 else 0.0) * Basis(Vector3.RIGHT, -PI * 0.5)
		var at := hook + Vector3(0, -0.06, hr) - bas * hold
		P.into(st, Transform3D(bas, at), func(t: SurfaceTool) -> void:
			_pan(t, r, h, handle, col, copper))


# ---------------------------------------------------------------- racks, bins, the proofer

# A rolling rack for sheet pans: four angle posts on castors, runners every 7.5 cm down both sides, frames top and
# bottom; pans on some of the runners (empty and clean). 0.53 wide (x), 0.66 deep (z), 1.78 tall.
static func rolling_rack(k: Dictionary, pans: Array) -> void:
	var st := _s(k, "steel")
	var hx := 0.265
	var hz := 0.33
	var y0 := 0.12
	var y1 := 1.78
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var p := Vector3(sx * (hx - 0.0125), 0, sz * (hz - 0.0125))
			P.hbox(st, Vector3(p.x, (y0 + y1) * 0.5, p.z), Vector3(0.025, y1 - y0, 0.025), SS)
			P.lathe(st, [[0.0, y0 - 0.01, SS_D], [0.022, y0 - 0.01], [0.022, y0]], Vector3(p.x, 0, p.z), 8)
			P.into(st, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(p.x, 0.045, p.z)), func(t: SurfaceTool) -> void:
				P.lathe(t, [[0.0, -0.012, DARK], [0.045, -0.012], [0.046, 0.0], [0.045, 0.012], [0.0, 0.012]], Vector3.ZERO, 10))
			P.hbox(st, Vector3(p.x, 0.085, p.z), Vector3(0.03, 0.03, 0.05), SS_D)
	for y: float in [y0 + 0.02, y1 - 0.015]:
		for sx: float in [-1.0, 1.0]:
			P.hbox(st, Vector3(sx * (hx - 0.0125), y, 0), Vector3(0.025, 0.03, hz * 2.0 - 0.05), SS.darkened(0.03))
		for sz: float in [-1.0, 1.0]:
			P.hbox(st, Vector3(0, y, sz * (hz - 0.0125)), Vector3(hx * 2.0 - 0.05, 0.03, 0.025), SS.darkened(0.03))
	for i in 20:
		var y := y0 + 0.14 + i * 0.075
		for sx: float in [-1.0, 1.0]:
			_box_but(st, Vector3(sx * (hx - 0.03), y, 0), Vector3(0.022, 0.006, hz * 2.0 - 0.05), SS.lightened(0.04), [Vector3.BACK, Vector3.FORWARD])
	for i: int in pans:
		BG.sheet_pan(st, Vector3(0, y0 + 0.143 + i * 0.075, 0), Vector2(hx * 2.0 - 0.07, hz * 2.0 - 0.04), 0.0, 4)


# A rolling ingredient bin: white food-safe plastic, tall at the back, a clear sloping lid at the front that slides
# back, a grip moulded in the lid, castors. 0.44 wide, 0.72 deep, 0.76 tall. (Its name label is bakery.gd's.)
static func bin(k: Dictionary) -> void:
	var pt := _s(k, "paint")
	var gl := _s(k, "glass")
	var hx := 0.22
	var prof := [Vector2(-0.36, 0.1), Vector2(0.34, 0.1), Vector2(0.36, 0.13), Vector2(0.36, 0.52), Vector2(0.02, 0.73), Vector2(-0.36, 0.76)]
	_prism(pt, prof, hx, POLY)
	P.hbox(pt, Vector3(0, 0.36, 0.361), Vector3(0.34, 0.12, 0.004), Color(0.99, 0.95, 0.78))   # (its paper label)
	# the back lid (white) and the front lid (clear, in a white rim), a grip
	P.hbox(pt, Vector3(0, 0.765, -0.17), Vector3(hx * 2.0 + 0.012, 0.025, 0.4), POLY.darkened(0.04))
	var a := Vector3(0, 0.53, 0.37)
	var b := Vector3(0, 0.745, 0.01)
	var mid := (a + b) * 0.5
	var along := (b - a).normalized()
	var nrm := along.cross(Vector3.RIGHT)
	if nrm.y < 0.0:
		nrm = -nrm
	var lb := Basis(Vector3.RIGHT, nrm, Vector3.RIGHT.cross(nrm))
	var ln := (b - a).length()
	for e: Array in [[Vector3(-hx + 0.01, 0, 0), Vector3(0.024, 0.016, ln)], [Vector3(hx - 0.01, 0, 0), Vector3(0.024, 0.016, ln)],
			[Vector3(0, 0, -ln * 0.5 + 0.012), Vector3(hx * 2.0, 0.016, 0.024)], [Vector3(0, 0, ln * 0.5 - 0.02), Vector3(hx * 2.0, 0.02, 0.04)]]:
		P.hbox(pt, mid + nrm * 0.012 + lb * (e[0] as Vector3), e[1], POLY.darkened(0.06), lb)
	var g0 := mid + nrm * 0.012 + lb * Vector3(-hx + 0.022, 0, -ln * 0.5 + 0.024)
	var g1 := mid + nrm * 0.012 + lb * Vector3(hx - 0.022, 0, ln * 0.5 - 0.04)
	P.grp(gl)
	CP._quad(gl, g0, Vector3(g1.x, g0.y, g0.z), g1, Vector3(g0.x, g1.y, g1.z), Color.WHITE, nrm)
	P.grp0(gl)
	# flour under the clear lid
	P.grp(pt)
	CP._quad(pt, Vector3(-hx + 0.01, 0.6, 0.0), Vector3(hx - 0.01, 0.6, 0.0), Vector3(hx - 0.01, 0.5, 0.34), Vector3(-hx + 0.01, 0.5, 0.34), Color(0.97, 0.96, 0.92), Vector3(0, 1, 0.4))
	P.grp0(pt)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var p := Vector3(sx * (hx - 0.06), 0, sz * 0.27)
			P.into(pt, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), p + Vector3(0, 0.04, 0)), func(t: SurfaceTool) -> void:
				P.lathe(t, [[0.0, -0.012, Color(0.25, 0.26, 0.28)], [0.04, -0.012], [0.041, 0.0], [0.04, 0.012], [0.0, 0.012]], Vector3.ZERO, 10))
			P.hbox(pt, p + Vector3(0, 0.085, 0), Vector3(0.03, 0.03, 0.05), Color(0.55, 0.56, 0.58))


# A small lidded tub for the bins' tops (Ted, Dec 7: baking powder, soda, yeast): white food-safe plastic, a
# snap-on lid in its own colour with a lifting tab, a paper label on the front (its name is bakery.gd's). It
# stands on y = 0, 0.15 x 0.13 x 0.15, its front toward +z.
static func tub(k: Dictionary, lid: Color) -> void:
	var pt := _s(k, "paint")
	P.sb(pt, Vector3(0, 0.055, 0), Vector3(0.146, 0.11, 0.146), 0.014, POLY, Basis(), 2)
	P.sb(pt, Vector3(0, 0.118, 0), Vector3(0.156, 0.022, 0.156), 0.008, lid, Basis(), 2)
	P.hbox(pt, Vector3(0, 0.112, 0.082), Vector3(0.05, 0.008, 0.014), lid.darkened(0.08))
	P.hbox(pt, Vector3(0, 0.055, 0.0735), Vector3(0.12, 0.06, 0.002), Color(0.99, 0.96, 0.84))


# The spiral mixer, rebuilt (Ted, Dec 7: "less blocky", one big dough hook from the middle, not bland): a cast
# body in glossy two-tone enamel whose sides swell and taper up to a chrome-trimmed shoulder, the bowl on it; the
# column and the head one rounded casting arching from the back over the bowl; one large spiral hook turning down
# from the hub under the head's middle; the timer and buttons on the column's side, a maker's plate on its front;
# the wire guard over the bowl as it was. 0.8 x 1.2 x 0.86, its front toward +z.
static func mixer(k: Dictionary) -> void:
	var en := _s(k, "enamel")
	var st := _s(k, "steel")
	var ch := _s(k, "chrome")
	var body := Color(0.16, 0.44, 0.49)
	var cream := Color(0.95, 0.91, 0.82)
	var plinth := Color(0.15, 0.16, 0.17)
	# the body: rounded-rectangle rings, lofted (a dark plinth, a cream band, the swelling enamel)
	var zc := -0.01
	var rings := [[0.0, 0.8, 0.84, 0.12, plinth], [0.05, 0.8, 0.84, 0.12, cream], [0.05, 0.784, 0.824, 0.13, cream],
			[0.12, 0.786, 0.826, 0.135, body], [0.3, 0.76, 0.8, 0.15, body], [0.45, 0.7, 0.75, 0.17, body], [0.5, 0.6, 0.66, 0.15, body]]
	var rr := []
	for r: Array in rings:
		var pts := []
		for q: Vector2 in P.round_rect(float(r[1]), float(r[2]), float(r[3]), 4):
			pts.append(Vector3(q.x, float(r[0]), q.y + zc))
		rr.append([pts, r[4]])
	_loft(en, rr, Vector3(0, 0, zc))
	_cap(en, rr[rr.size() - 1][0], Vector3(0, 0.5, zc), body, Vector3.UP)
	# the chrome band round the shoulder, vents low down each side
	var band := []
	for q: Vector2 in P.round_rect(0.722, 0.77, 0.165, 4):
		band.append(Vector3(q.x, 0.44, q.y + zc))
	band.append(band[0])
	P.tube(ch, band, 0.009, CHROME, 4)
	for sx: float in [-1.0, 1.0]:
		for v in 4:
			P.hbox(en, Vector3(sx * 0.393, 0.24, zc - 0.09 + v * 0.06), Vector3(0.012, 0.13, 0.022), plinth)
	# the column and head: one swept casting, a rounded section shrinking as it arches forward
	var path := [Vector3(0, 0.46, -0.29), Vector3(0, 0.62, -0.29), Vector3(0, 0.86, -0.29), Vector3(0, 0.98, -0.284), Vector3(0, 1.06, -0.252),
			Vector3(0, 1.115, -0.178), Vector3(0, 1.14, -0.08), Vector3(0, 1.142, 0.02), Vector3(0, 1.136, 0.1), Vector3(0, 1.13, 0.16)]
	var size := [Vector2(0.4, 0.3), Vector2(0.37, 0.28), Vector2(0.35, 0.27), Vector2(0.34, 0.27), Vector2(0.33, 0.27), Vector2(0.32, 0.27),
			Vector2(0.31, 0.27), Vector2(0.3, 0.26), Vector2(0.29, 0.25), Vector2(0.28, 0.24)]
	var sw := []
	for i in path.size():
		var a: Vector3 = path[maxi(i - 1, 0)]
		var b: Vector3 = path[mini(i + 1, path.size() - 1)]
		var t := (b - a).normalized()
		var dax := t.cross(Vector3.RIGHT).normalized()
		var sz: Vector2 = size[i]
		var pts := []
		for q: Vector2 in P.round_rect(sz.x, sz.y, minf(sz.x, sz.y) * 0.4, 3):
			pts.append((path[i] as Vector3) + Vector3.RIGHT * q.x + dax * q.y)
		sw.append([pts, body])
	_loft(en, sw, Vector3.INF)
	var tip: Vector3 = path[path.size() - 1]
	_cap(en, sw[sw.size() - 1][0], tip + Vector3(0, -0.004, 0.05), body.lightened(0.04), Vector3.BACK)
	# the controls on the column's right side, the maker's plate on its front
	P.hbox(en, Vector3(0.18, 0.8, -0.29), Vector3(0.012, 0.24, 0.17), Color(0.1, 0.1, 0.11))
	P.knob(st, Vector3(0.186, 0.86, -0.29), Vector3.RIGHT, 0.028, Color(0.9, 0.9, 0.9), true)
	for e: Array in [[-0.33, Color(0.1, 0.62, 0.26)], [-0.25, Color(0.85, 0.1, 0.1)]]:   # (the start and stop buttons)
		P.into(st, Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(0.186, 0.75, float(e[0]))), func(t: SurfaceTool) -> void:
			P.lathe(t, [[0.018, 0.0, (e[1] as Color).darkened(0.3)], [0.016, 0.012, e[1]], [0.012, 0.018], [0.0, 0.019]], Vector3.ZERO, 8))
	P.into(ch, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.74, -0.155)), func(t: SurfaceTool) -> void:
		var oval := []
		for q in 16:
			var a := TAU * q / 16.0
			oval.append(Vector2(cos(a) * 0.075, sin(a) * 0.035))
		P.slab(t, oval, -0.006, 0.0, CHROME))
	# the bowl on its seat, dough in it
	var bc := Vector3(0, 0.5, 0.06)
	P.lathe(st, [[0.2, 0.0, SS], [0.27, 0.06], [0.3, 0.3], [0.315, 0.315], [0.29, 0.3, SS_D], [0.26, 0.07]], bc, 24)   # (no floor: it stands on its seat; dough hides the inside below 0.12)
	P.lathe(en, [[0.27, 0.12, Color(0.95, 0.9, 0.78)], [0.2, 0.17], [0.08, 0.2], [0.0, 0.2]], bc, 14)
	# the hook: a hub under the head's middle, and one big spiral down from it
	P.lathe(st, [[0.0, 0.0, SS_D], [0.045, 0.0], [0.05, 0.03, SS], [0.045, 0.07], [0.0, 0.07]], bc + Vector3(0, 0.47, 0), 14)
	var hook := [bc + Vector3(0, 0.5, 0)]
	for s in 27:
		var a := s * 0.4
		var rad := minf(0.105, 0.012 + s * 0.024)
		hook.append(bc + Vector3(cos(a) * rad, 0.48 - s * 0.0165, sin(a) * rad))
	P.tube(st, hook, 0.021, SS, 6, 2)   # (its top in the hub)
	# the wire guard over the bowl (as it was)
	var guard := []
	for s in 9:
		var a := PI * s / 8.0
		guard.append(bc + Vector3(cos(a) * 0.32, 0.4, sin(a) * 0.32))
	P.tube(st, guard, 0.008, SS, 6)
	for s in 3:
		var a := PI * s / 2.0
		P.tube(st, [bc + Vector3(cos(a) * 0.32, 0.4, sin(a) * 0.32), bc + Vector3(cos(a) * 0.08, 0.58, sin(a) * 0.08)], 0.005, SS, 4, 2)   # (its foot on the guard)


# Bands between rings of points (each [points, colour], the same count each), smooth, a crisp edge where the
# colour changes; `axis`: a point on the middle line (INF: each ring's own middle).
static func _loft(st: SurfaceTool, rings: Array, axis: Vector3) -> void:
	var col: Color = rings[0][1]
	P.grp(st)
	for i in rings.size() - 1:
		var a: Array = rings[i][0]
		var b: Array = rings[i + 1][0]
		if (rings[i][1] as Color) != col:
			col = rings[i][1]
			P.grp(st)
		var ca := Vector3.ZERO
		var cb := Vector3.ZERO
		for p: Vector3 in a:
			ca += p / a.size()
		for p: Vector3 in b:
			cb += p / b.size()
		var n := a.size()
		for j in n:
			var p0: Vector3 = a[j]
			var p1: Vector3 = a[(j + 1) % n]
			var q0: Vector3 = b[j]
			var q1: Vector3 = b[(j + 1) % n]
			var m := (p0 + p1 + q0 + q1) * 0.25
			var c := (ca + cb) * 0.5 if axis == Vector3.INF else Vector3(axis.x, m.y, axis.z)
			if (p0 - q0).length() < 0.0001 and (p1 - q1).length() < 0.0001:
				continue
			CP._quad(st, p0, p1, q1, q0, col, m - c)
	P.grp0(st)


# A ring of points closed by a fan to `tip` (pushed out a little for a domed end).
static func _cap(st: SurfaceTool, ring: Array, tip: Vector3, col: Color, out: Vector3) -> void:
	P.grp(st)
	var n := ring.size()
	for j in n:
		CP._tri(st, tip, ring[j], ring[(j + 1) % n], col, out)
	P.grp0(st)


# A solid of a side profile (z, y points, clockwise seen from +x) between x = -hx and +hx.
static func _prism(st: SurfaceTool, prof: Array, hx: float, col: Color) -> void:
	var n := prof.size()
	var cen := Vector2.ZERO
	for p: Vector2 in prof:
		cen += p
	cen /= n
	for sx: float in [-1.0, 1.0]:
		P.grp(st)
		for i in n:
			var a: Vector2 = prof[i]
			var b: Vector2 = prof[(i + 1) % n]
			CP._tri(st, Vector3(sx * hx, cen.y, cen.x), Vector3(sx * hx, a.y, a.x), Vector3(sx * hx, b.y, b.x), col.darkened(0.03), Vector3(sx, 0, 0))
	for i in n:
		var a: Vector2 = prof[i]
		var b: Vector2 = prof[(i + 1) % n]
		var e := b - a
		var out := Vector3(0, -e.x, e.y)   # (the profile runs clockwise from +x: its outside is to the left)
		if out.dot(Vector3(0, (a.y + b.y) * 0.5 - cen.y, (a.x + b.x) * 0.5 - cen.x)) < 0.0:
			out = -out
		P.grp(st)
		CP._quad(st, Vector3(-hx, a.y, a.x), Vector3(hx, a.y, a.x), Vector3(hx, b.y, b.x), Vector3(-hx, b.y, b.x), col, out)
	P.grp0(st)


# The proofing cabinet (Quirky: "needs a little detail added, with some rising rolls inside"): stainless on castors,
# a glass door in a gasketed frame with a long handle and hinges, the control head with its temperature and
# humidity readouts, two dials, a rocker switch and a pilot light, a vent on top, the water pan's drawer at the foot,
# and inside, on runners, four sheet pans of rolls rising (sealed behind the glass). 0.88 x 1.95 x 0.76.
static func proofer(k: Dictionary) -> void:
	var st := _s(k, "steel")
	var dk := _s(k, "iron")
	var ch := _s(k, "chrome")
	var w := 0.88
	var h := 1.95
	var d := 0.76
	var hx := w * 0.5
	var hz := d * 0.5
	var y0 := 0.14
	var head := 0.22
	var t := 0.03
	# the case: sides, back, floor and the head
	for sx: float in [-1.0, 1.0]:
		P.hbox(st, Vector3(sx * (hx - t * 0.5), (y0 + h - head) * 0.5, 0), Vector3(t, h - head - y0, d), SS)
	P.hbox(st, Vector3(0, (y0 + h - head) * 0.5, -hz + t * 0.5), Vector3(w - 2.0 * t, h - head - y0, t), SS.darkened(0.08))
	P.hbox(st, Vector3(0, y0 + 0.11, 0), Vector3(w, 0.22, d), SS)                          # (the water pan's housing)
	P.hbox(st, Vector3(0, h - head * 0.5, 0), Vector3(w, head, d), SS)
	# the drawer for the water pan: a front with a pull
	P.sb(st, Vector3(0, y0 + 0.11, hz + 0.012), Vector3(w - 0.08, 0.16, 0.024), 0.006, SS.lightened(0.05))
	P.bar_handle(ch, Vector3(-0.15, y0 + 0.13, hz + 0.024), Vector3(0.15, y0 + 0.13, hz + 0.024), Vector3.BACK, 0.03, 0.009, CHROME)
	# the control head: a dark panel, two readouts (temperature red, humidity green), two dials, a switch, a light
	var py := h - head * 0.5
	var pz := hz + 0.004
	P.hbox(dk, Vector3(0, py, pz), Vector3(w - 0.1, head - 0.07, 0.008), Color(0.09, 0.09, 0.1))
	P.hbox(_s(k, "led_red"), Vector3(-0.28, py + 0.025, pz + 0.005), Vector3(0.1, 0.035, 0.002), Color.WHITE)
	P.hbox(_s(k, "led_green"), Vector3(-0.13, py + 0.025, pz + 0.005), Vector3(0.1, 0.035, 0.002), Color.WHITE)
	_knob(ch, Vector3(0.04, py, pz + 0.004), 0.024, Color(0.85, 0.86, 0.88))
	_knob(ch, Vector3(0.15, py, pz + 0.004), 0.024, Color(0.85, 0.86, 0.88))
	P.hbox(dk, Vector3(0.28, py, pz + 0.008), Vector3(0.04, 0.06, 0.012), Color(0.7, 0.08, 0.08), Basis(Vector3.RIGHT, 0.2))
	P.into(_s(k, "led_amber"), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.36, py, pz + 0.004)), func(tt: SurfaceTool) -> void:
		P.lathe(tt, [[0.0, 0.0, Color.WHITE], [0.009, 0.0], [0.009, 0.006], [0.0, 0.01]], Vector3.ZERO, 8))
	for i in 4:   # a label strip under the readouts
		P.hbox(dk, Vector3(-0.28 + i * 0.05, py - 0.04, pz + 0.005), Vector3(0.03, 0.006, 0.002), Color(0.75, 0.76, 0.78))
	P.lathe(st, [[0.0, h, SS_D], [0.06, h], [0.06, h + 0.04], [0.07, h + 0.05], [0.0, h + 0.055]], Vector3(-0.2, 0, -0.1), 12)   # (the vent)
	# the door: a steel frame round the glass, a dark gasket behind it, hinges on the left, the handle on the right
	var dy0 := y0 + 0.23
	var dy1 := h - head - 0.01
	var dh := dy1 - dy0
	var dz := hz + 0.018
	var fw := 0.07
	for e: Array in [[Vector3(-hx + 0.03, 0, 0), Vector3(0.04, dh + 0.01, 0.006)], [Vector3(hx - 0.03, 0, 0), Vector3(0.04, dh + 0.01, 0.006)],
			[Vector3(0, dh * 0.5 - 0.015, 0), Vector3(w - 0.1, 0.04, 0.006)], [Vector3(0, -dh * 0.5 + 0.015, 0), Vector3(w - 0.1, 0.04, 0.006)]]:   # (the gasket, round the edge)
		P.hbox(dk, Vector3(0, (dy0 + dy1) * 0.5, hz + 0.003) + (e[0] as Vector3), e[1], DARK)
	for e: Array in [[Vector3(-hx + 0.01 + fw * 0.5, 0, 0), Vector3(fw, dh, 0.03)], [Vector3(hx - 0.01 - fw * 0.5, 0, 0), Vector3(fw, dh, 0.03)],
			[Vector3(0, dh * 0.5 - fw * 0.5, 0), Vector3(w - 0.02 - 2.0 * fw, fw, 0.03)], [Vector3(0, -dh * 0.5 + fw * 0.5, 0), Vector3(w - 0.02 - 2.0 * fw, fw, 0.03)]]:
		P.hbox(st, Vector3(0, (dy0 + dy1) * 0.5, dz) + (e[0] as Vector3), e[1], SS.lightened(0.05))
	P.bar_handle(ch, Vector3(hx - 0.045, dy0 + dh * 0.32, dz + 0.015), Vector3(hx - 0.045, dy0 + dh * 0.68, dz + 0.015), Vector3.BACK, 0.05, 0.012, CHROME)
	for sy: float in [0.12, 0.88]:
		P.lathe(ch, [[0.0, -0.05, CHROME], [0.012, -0.05], [0.012, 0.05], [0.0, 0.05]], Vector3(-hx - 0.004, dy0 + dh * sy, dz), 8)
	# inside: runners on the side walls, four pans of rolls in their rows, risen more on the lower pans
	for i in 4:
		var y := dy0 + 0.1 + i * 0.32
		for sx: float in [-1.0, 1.0]:
			P.hbox(st, Vector3(sx * (hx - t - 0.012), y - 0.008, 0), Vector3(0.024, 0.008, d - 0.1), SS.darkened(0.05))
		BG.sheet_pan(st, Vector3(0, y, 0.0), Vector2(w - 2.0 * t - 0.04, d - 0.14), 0.0, 4)
	# castors
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var p := Vector3(sx * (hx - 0.07), 0, sz * (hz - 0.07))
			P.hbox(ch, p + Vector3(0, 0.1, 0), Vector3(0.05, 0.03, 0.05), SS_D)
			P.into(ch, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), p + Vector3(0, 0.04, 0)), func(tt: SurfaceTool) -> void:
				P.lathe(tt, [[0.0, -0.014, DARK], [0.04, -0.014], [0.041, 0.0], [0.04, 0.014], [0.0, 0.014]], Vector3.ZERO, 10))


# What the proofer holds, and the pane in its door (display_goods.gd's buckets; xf: where the proofer stands): nine balls
# of dough to a pan, risen more on the lower pans.
static func proofer_goods(k: Dictionary, xf: Transform3D) -> void:
	var st := DG.tool(k)
	for i in 4:
		var y := 0.47 + i * 0.32
		var rise := 0.78 + 0.08 * (3 - i)
		for a in 3:
			for b in 3:
				DG.dough_ball(st, xf * Transform3D(Basis(), Vector3(-0.25 + a * 0.25, y + 0.003, -0.2 + b * 0.21)), 0.062 + 0.004 * ((a + b + i) % 3), rise, a * 4 + b + i * 12, b + 1)
	DG.pane(k, xf * Vector3(0, 1.045, 0.398), xf.basis * Vector3(0.36, 0, 0), xf.basis * Vector3(0, 0.605, 0))


# ---------------------------------------------------------------- the room's finish

# A coved skirting from a to b (on the floor, against a wall whose face is there, the room toward `n`): the
# sanitary cove a commercial kitchen has (a quarter round from the floor up into the wall, a straight face over it,
# a rounded top), so nothing gathers in the corner. `ends`: close off its ends (where it stops at a door).
static func cove(st: SurfaceTool, a: Vector3, b: Vector3, n: Vector3, col: Color, ends := true, r := 0.07, top := 0.14, t := 0.012) -> void:
	var prof := []   # (out from the wall, up)
	for i in 5:
		var ph := PI * 1.5 - PI * 0.5 * i / 4.0
		prof.append(Vector2(r + t + r * cos(ph), r + r * sin(ph)))
	prof.append(Vector2(t, top - 0.006))
	prof.append(Vector2(t * 0.5, top))
	prof.append(Vector2(0.0, top))
	var pt := func(base: Vector3, p: Vector2) -> Vector3:
		return base + n * p.x + Vector3.UP * p.y
	P.grp(st)
	for i in prof.size() - 1:
		var p0: Vector2 = prof[i]
		var p1: Vector2 = prof[i + 1]
		var e := p1 - p0
		var out2 := Vector2(e.y, -e.x).normalized()   # (to the room side)
		if out2.x < -0.01 or (absf(out2.x) < 0.01 and out2.y < 0.0):
			out2 = -out2
		if i == prof.size() - 3:
			P.grp(st)
		CP._quad(st, pt.call(a, p0), pt.call(b, p0), pt.call(b, p1), pt.call(a, p1), col, n * out2.x + Vector3.UP * out2.y)
	P.grp0(st)
	if ends:
		var along := (b - a).normalized()
		for e: Array in [[a, -along], [b, along]]:
			P.grp(st)
			for i in prof.size() - 1:
				CP._tri(st, e[0], pt.call(e[0], prof[i]), pt.call(e[0], prof[i + 1]), col.darkened(0.05), e[1])
	P.grp0(st)


# A double-hung sash window filling an opening w x hgt (its middle at x = 0, its foot at y = 0, the wall's middle at
# z = 0, outside toward +z): two sashes in painted frames, each with a glazing bar, the lower one raised by `lift`.
static func sash(k: Dictionary, w: float, hgt: float, lift: float, col: Color) -> void:
	var pt := _s(k, "paint")
	var gl := _s(k, "glass")
	var hs := (hgt + 0.045) * 0.5
	var sw := w - 0.004
	for e: Array in [[hgt - hs, 0.035, 0.05], [lift, -0.035, 0.07]]:   # [foot, z, bottom rail]: the upper sash, the lower
		var y0: float = e[0]
		var z: float = e[1]
		var bot: float = e[2]
		var top := 0.05 if z > 0.0 else 0.045
		var mid := 0.045 if z > 0.0 else 0.05
		if z > 0.0:
			bot = mid   # (the upper sash's bottom rail is its meeting rail)
		else:
			top = mid
		var y1 := y0 + hs
		for sx: float in [-1.0, 1.0]:
			P.hbox(pt, Vector3(sx * (sw * 0.5 - 0.025), (y0 + y1) * 0.5, z), Vector3(0.05, hs, 0.04), col)
		P.hbox(pt, Vector3(0, y1 - top * 0.5, z), Vector3(sw - 0.1, top, 0.04), col.darkened(0.02))
		P.hbox(pt, Vector3(0, y0 + bot * 0.5, z), Vector3(sw - 0.1, bot, 0.04), col.darkened(0.02))
		P.hbox(pt, Vector3(0, (y0 + bot + y1 - top) * 0.5, z), Vector3(0.022, hs - bot - top, 0.026), col)
		P.grp(gl)
		CP._quad(gl, Vector3(-sw * 0.5 + 0.05, y0 + bot, z), Vector3(sw * 0.5 - 0.05, y0 + bot, z), Vector3(sw * 0.5 - 0.05, y1 - top, z), Vector3(-sw * 0.5 + 0.05, y1 - top, z), Color.WHITE, Vector3.BACK)
		P.grp0(gl)
		if z < 0.0:   # two brass lifts on the lower sash's bottom rail, a catch on its meeting rail
			for sx: float in [-0.35, 0.35]:
				P.tube(_s(k, "brass"), [Vector3(sx * sw, y0 + 0.03, z - 0.02), Vector3(sx * sw, y0 + 0.03, z - 0.045), Vector3(sx * sw, y0 + 0.05, z - 0.045), Vector3(sx * sw, y0 + 0.05, z - 0.02)], 0.005, Color(0.86, 0.68, 0.3), 5, 0)   # (both ends in the rail)
			P.hbox(_s(k, "brass"), Vector3(0, y1 + 0.006, z), Vector3(0.08, 0.012, 0.04), Color(0.86, 0.68, 0.3))


# A door leaf hung at x = 0 and reaching to x = w, y = 0 to h, its thickness about z = 0. `glazed`: a shop door
# (stiles and rails round a big pane over a raised panel, a brass push bar and kick plate); otherwise a back door
# (four raised panels, a lever handle, a steel kick plate). Hinges on its x = 0 edge.
static func door(k: Dictionary, w: float, h: float, col: Color, glazed: bool, th := 0.06) -> void:
	var pt := _s(k, "paint")
	var br := _s(k, "brass")
	var st := 0.11
	var top := 0.11
	var mid_y := 0.95 if glazed else 1.05
	var mid := 0.14 if glazed else 0.12
	var bot := 0.26
	P.hbox(pt, Vector3(st * 0.5, h * 0.5, 0), Vector3(st, h, th), col)
	P.hbox(pt, Vector3(w - st * 0.5, h * 0.5, 0), Vector3(st, h, th), col)
	P.hbox(pt, Vector3(w * 0.5, h - top * 0.5, 0), Vector3(w - 2.0 * st, top, th), col.darkened(0.02))
	P.hbox(pt, Vector3(w * 0.5, mid_y, 0), Vector3(w - 2.0 * st, mid, th), col.darkened(0.02))
	P.hbox(pt, Vector3(w * 0.5, bot * 0.5, 0), Vector3(w - 2.0 * st, bot, th), col.darkened(0.02))
	var iw := w - 2.0 * st
	var lo0 := bot
	var lo1 := mid_y - mid * 0.5
	var hi0 := mid_y + mid * 0.5
	var hi1 := h - top
	if glazed:
		P.grp(_s(k, "glass"))
		for z: float in [0.0]:
			CP._quad(_s(k, "glass"), Vector3(st, hi0, z), Vector3(w - st, hi0, z), Vector3(w - st, hi1, z), Vector3(st, hi1, z), Color.WHITE, Vector3.BACK)
		P.grp0(_s(k, "glass"))
		# beads round the glass, both faces
		for sz: float in [-1.0, 1.0]:
			for e: Array in [[Vector3(w * 0.5, hi0 + 0.01, 0), Vector3(iw, 0.02, 0.012)], [Vector3(w * 0.5, hi1 - 0.01, 0), Vector3(iw, 0.02, 0.012)],
					[Vector3(st + 0.01, (hi0 + hi1) * 0.5, 0), Vector3(0.02, hi1 - hi0 - 0.04, 0.012)], [Vector3(w - st - 0.01, (hi0 + hi1) * 0.5, 0), Vector3(0.02, hi1 - hi0 - 0.04, 0.012)]]:
				P.hbox(pt, (e[0] as Vector3) + Vector3(0, 0, sz * 0.012), e[1], col.lightened(0.05))
		# the panel under the mid rail
		P.hbox(pt, Vector3(w * 0.5, (lo0 + lo1) * 0.5, 0), Vector3(iw, lo1 - lo0, th * 0.5), col.darkened(0.05))
		for sz: float in [-1.0, 1.0]:
			P.hbox(pt, Vector3(w * 0.5, (lo0 + lo1) * 0.5, sz * th * 0.25), Vector3(iw - 0.12, lo1 - lo0 - 0.12, 0.016), col.lightened(0.03))
			P.hbox(br, Vector3(w * 0.5, 0.11, sz * (th * 0.5 + 0.002)), Vector3(w - 0.04, 0.2, 0.004), Color(0.86, 0.68, 0.3))   # (kick plate)
			P.bar_handle(br, Vector3(w - 0.5, 1.05, sz * th * 0.5), Vector3(w - 0.08, 1.05, sz * th * 0.5), Vector3(0, 0, sz), 0.05, 0.013, Color(0.86, 0.68, 0.3))
	else:
		for rows: Array in [[lo0, lo1], [hi0, hi1]]:
			var y0: float = rows[0]
			var y1: float = rows[1]
			var pw := (iw - st) * 0.5
			for c in 2:
				var px := st + pw * 0.5 + c * (pw + st)
				if c == 1:   # (the muntin between the panels)
					P.hbox(pt, Vector3(w * 0.5, (y0 + y1) * 0.5, 0), Vector3(st, y1 - y0, th), col)
				P.hbox(pt, Vector3(px, (y0 + y1) * 0.5, 0), Vector3(pw, y1 - y0, th * 0.5), col.darkened(0.05))
				for sz: float in [-1.0, 1.0]:
					P.hbox(pt, Vector3(px, (y0 + y1) * 0.5, sz * th * 0.25), Vector3(pw - 0.1, y1 - y0 - 0.1, 0.016), col.lightened(0.03))
		for sz: float in [-1.0, 1.0]:
			P.hbox(_s(k, "steel"), Vector3(w * 0.5, 0.13, sz * (th * 0.5 + 0.002)), Vector3(w - 0.04, 0.24, 0.004), SS)
			var lv := Vector3(w - 0.07, 1.02, sz * th * 0.5)
			P.into(br, Transform3D(Basis(Vector3.RIGHT, sz * PI * 0.5), lv), func(t: SurfaceTool) -> void:
				P.lathe(t, [[0.0, 0.0, Color(0.86, 0.68, 0.3)], [0.03, 0.0], [0.03, 0.008], [0.012, 0.01], [0.012, 0.05], [0.0, 0.05]], Vector3.ZERO, 12))
			P.tube(br, [lv + Vector3(0, 0, sz * 0.05), lv + Vector3(-0.13, 0, sz * 0.05)], 0.011, Color(0.86, 0.68, 0.3), 8)
	for f: float in [0.12, 0.5, 0.88]:
		P.lathe(br, [[0.011, -0.06, Color(0.86, 0.68, 0.3)], [0.011, 0.06], [0.0, 0.065]], Vector3(-0.004, h * f, 0), 8)


# ---------------------------------------------------------------- café seating

# A café table: a round marble top on a cast-iron column and foot (`r` the top's radius).
static func table(k: Dictionary, r := 0.32) -> void:
	var ir := _s(k, "iron")
	var top := _s(k, "china")
	var iron := Color(0.14, 0.14, 0.15)
	P.lathe(ir, [[0.24, 0.0, iron], [0.24, 0.015], [0.2, 0.03], [0.07, 0.05], [0.045, 0.1], [0.033, 0.3], [0.03, 0.64],
			[0.045, 0.66], [0.12, 0.7]], Vector3.ZERO, 12)   # (no underside on the floor, no top under the table top)
	P.lathe(top, [[0.0, 0.705, Color(0.93, 0.92, 0.9)], [r - 0.01, 0.705], [r, 0.715], [r, 0.73], [r - 0.006, 0.737, Color(0.96, 0.95, 0.93)], [0.0, 0.737]], Vector3.ZERO, 24)


# A bistro chair facing +z: a round cane seat on four splayed iron legs with a ring between them, a hooped back with
# three spindles.
static func chair(k: Dictionary, seat_col: Color) -> void:
	var ir := _s(k, "iron")
	var wd := _s(k, "wood")
	var iron := Color(0.14, 0.14, 0.15)
	var sy := 0.46
	var r := 0.2
	P.lathe(wd, [[0.0, sy - 0.03, seat_col.darkened(0.2)], [r - 0.01, sy - 0.03], [r, sy - 0.015, seat_col], [r - 0.005, sy], [r - 0.03, sy + 0.008, seat_col.lightened(0.06)], [0.0, sy + 0.01]], Vector3.ZERO, 11)
	P.lathe(ir, [[r - 0.004, sy - 0.035, iron], [r + 0.006, sy - 0.035], [r + 0.006, sy - 0.02], [r - 0.004, sy - 0.02], [r - 0.004, sy - 0.035]], Vector3.ZERO, 11)
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		var d := Vector3(cos(a), 0, sin(a))
		P.tube(ir, [d * (r - 0.03) + Vector3(0, sy - 0.035, 0), d * (r + 0.02) + Vector3(0, 0.2, 0), d * (r + 0.05)], 0.011, iron, 5, 0)   # (ends under the seat and on the floor: left open, the bakery's budget)
	P.lathe(ir, [[r + 0.016, 0.19, iron], [r + 0.026, 0.19], [r + 0.026, 0.205], [r + 0.016, 0.205], [r + 0.016, 0.19]], Vector3.ZERO, 9)
	# the back: a hoop from one side of the seat's back half round to the other, spindles down to the seat
	var hoop := []
	for i in 7:
		var a := PI * 0.15 + PI * 0.7 * i / 6.0
		var d := Vector3(cos(a), 0, -sin(a))
		hoop.append(d * (r - 0.01) + Vector3(0, sy + 0.4 + 0.03 * sin(PI * i / 6.0), 0) + d * 0.04)
	var foot0 := Vector3(cos(PI * 0.15), 0, -sin(PI * 0.15)) * (r - 0.02) + Vector3(0, sy, 0)
	var foot1 := Vector3(cos(PI * 0.85), 0, -sin(PI * 0.85)) * (r - 0.02) + Vector3(0, sy, 0)
	var back: Array = [foot0]
	back.append_array(hoop)
	back.append(foot1)
	P.tube(ir, back, 0.011, iron, 5, 0)   # (both ends in the seat)
	var rail := []
	for i in 6:
		var a := PI * 0.2 + PI * 0.6 * i / 5.0
		var rr := r + 0.02
		if i == 0 or i == 5:   # (its ends run into the back's frame, on its line at this height: Dec 15, they stopped 3 cm short)
			a = PI * (0.15 if i == 0 else 0.85)
			rr = r + 0.005
		var d := Vector3(cos(a), 0, -sin(a))
		rail.append(d * rr + Vector3(0, sy + 0.2, 0))
	P.tube(ir, rail, 0.008, iron, 5, 0)   # (both ends in the frame)
	for a: float in [PI * 0.38, PI * 0.5, PI * 0.62]:
		var d := Vector3(cos(a), 0, -sin(a))
		P.tube(ir, [d * (r - 0.02) + Vector3(0, sy, 0), d * (r + 0.03) + Vector3(0, sy + 0.42, 0)], 0.007, iron, 4, 0)   # (both ends buried)


# ---------------------------------------------------------------- light parts (kept lean: the bakery is one model)

# A knob on a front facing +z: a skirt, a grip, a pointer line.
static func _knob(st: SurfaceTool, at: Vector3, r: float, col: Color) -> void:
	P.into(st, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at), func(t: SurfaceTool) -> void:
		P.lathe(t, [[0.0, 0.0, col.darkened(0.2)], [r * 1.1, 0.0], [r, r * 0.4, col], [r * 0.85, r * 1.3], [0.0, r * 1.4]], Vector3.ZERO, 8)
		P.hbox(t, Vector3(0, r * 1.42, -r * 0.45), Vector3(r * 0.18, 0.003, r * 0.9), Color(0.95, 0.95, 0.95)))


# A gas burner: a red enamel cap and over it a cast-iron trivet ring with four fingers.
static func _burner(st: SurfaceTool, at: Vector3, r: float) -> void:
	P.lathe(st, [[r * 0.8, 0.0, Color(0.62, 0.16, 0.12)], [r * 0.8, 0.008], [r * 0.72, 0.014], [0.0, 0.016]], at, 12)
	CP._ring(st, at + Vector3(0, 0.03, 0), r, 0.01, P.IRON, 12, 3)   # (a cast rib: flat on top, a ridge under)
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		P.hbox(st, at + Vector3(cos(a), 0, sin(a)) * r * 0.62 + Vector3(0, 0.032, 0), Vector3(r * 0.8, 0.016, 0.018), P.IRON.lightened(0.04), Basis(Vector3.UP, -a))


# A pan with its handle out along +z (h shallow for a frying pan, deep for a saucepan); copper ones have brass
# handles. Returns where the hole at its handle's end is (to hang it by).
static func _pan(st: SurfaceTool, r: float, h: float, handle: float, col: Color, copper: bool) -> Vector3:
	var wall := 0.006
	P.lathe(st, [[0.0, 0.0, col.darkened(0.3)], [r * 0.85, 0.0], [r * 0.95, h * 0.15, col], [r, h], [r + 0.004, h + 0.004, col.lightened(0.08)], [r - wall, h, col.darkened(0.15)],
			[r * 0.85 - wall, wall * 2.0, col.darkened(0.25)], [0.0, wall * 2.0]], Vector3.ZERO, 11)
	var grip := Basis(Vector3.RIGHT, -0.16)
	var root := Vector3(0, h - 0.015, r - 0.004)
	var gc := Color(0.78, 0.6, 0.3) if copper else Color(0.13, 0.13, 0.14)
	P.hbox(st, root + grip * Vector3(0, 0, handle * 0.5), Vector3(0.026, 0.014, handle), gc, grip)
	P.hbox(st, root + grip * Vector3(0, 0, handle - 0.02), Vector3(0.04, 0.016, 0.05), gc.lightened(0.05), grip)
	return root + grip * Vector3(0, 0, handle - 0.025)


# Caps for the ends of a P.tube / CP._tube drawn through `pts` (the same frame CP._tube makes, so each cap closes
# its end ring exactly). `ends`: 1 the first, 2 the last, 3 both. (Dec 9 sweep: open tube ends showed their
# insides: tap handles, rails, hoses.) P.tube's sides when n is 0: maxi(6, P.sides(r)).
static func tube_caps(st: SurfaceTool, pts: Array, r: float, col: Color, n := 0, ends := 3) -> void:
	var sides := n if n > 0 else maxi(6, P.sides(r))
	var cnt := pts.size()
	var side := Vector3.RIGHT
	for i in cnt:
		var t: Vector3
		if i == 0:
			t = ((pts[1] as Vector3) - pts[0]).normalized()
		elif i == cnt - 1:
			t = ((pts[i] as Vector3) - pts[i - 1]).normalized()
		else:
			t = ((pts[i + 1] as Vector3) - pts[i - 1]).normalized()
		side = side - t * side.dot(t)
		if side.length() < 0.01:
			side = t.cross(Vector3.FORWARD)
		side = side.normalized()
		var want := (i == 0 and ends & 1 != 0) or (i == cnt - 1 and ends & 2 != 0)
		if not want:
			continue
		var up := t.cross(side)
		var c: Vector3 = pts[i]
		var out := -t if i == 0 else t
		for j in range(1, sides - 1):   # (fanned from one corner of the rim: sides - 2 triangles, the same flat disc)
			var a0 := TAU * j / sides
			var a1 := TAU * (j + 1) / sides
			CP._tri(st, c + side * r, c + (side * cos(a0) + up * sin(a0)) * r, c + (side * cos(a1) + up * sin(a1)) * r, col, out)
