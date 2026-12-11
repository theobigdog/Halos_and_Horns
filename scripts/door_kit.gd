# DoorKit: one carpenter-correct door for every walk-in building (Ted, Dec 7, note 2: hinges where hinges go, leaves
# that fit the frame they close into, thick enough, attached at every angle, hardware on the latch side).
#
# HOW A BUILDING USES IT
#   var d := DoorKit.make({"at": .., "along": .., "out": .., "w": 1.0, "h": 2.2, ...})   # same spec in build() and dress()
#   DoorKit.collide(b, d)      # in build(): b.cbox() boxes for the frame, casings, sill and the leaves where they stand
#   DoorKit.draw(k, d)         # in dress(): writes into the dressing's buckets k (name -> SurfaceTool from P.begin())
#   DoorKit.cut(d, -1 / +1)    # [half width, top] (door space) where a band on the inside / outside face (skirting,
#                              # wainscot, plaster, plinth) should end: 2 mm into the casing or the frame, never touching
#   DoorKit.on_wall(side, W, D, u, y, T) -> {"at", "along", "out"} for the four walls of a box building.
# The wall opening itself is the building's: cut it with the wall (HollowBuildings Bld.wall/shell) and give the door
# op kind "hole" so the shell draws no trim of its own round it (the kit's frame lines the opening).
#
# DOOR SPACE: x along the wall (`along`), y up from the opening's foot (the finished floor), z out of the building
# (`out`); `at` is the middle of the opening's foot, in the middle of the structural wall.
#
# SPEC (only at, along, out, w, h are needed; the rest have defaults by style):
#   w, h            the opening cut in the wall (between its cut faces; h from the floor to the head)
#   z_in, z_out     the finished wall faces (default -0.125 / +0.125; pass z_in = -T/2 - lining for a plastered room)
#   style           "panel" (4 or 6 raised panels, "panels": 4/6), "glazed" (shop door: glass over a panel,
#                   "bars": Vector2i glazing bars), "plank" (ledged and braced: boards outside, ledges and braces on the
#                   side it swings to, every brace's foot at the hinge side), "oak" (heavy two-layer boarded door with
#                   studs and iron bands)
#   leaves          1 or 2 (a pair: hinged on both jambs, an astragal on the first leaf's swing side; the second leaf
#                   stands: flush bolts and the strike for the first leaf's latch bolt are let into its meeting edge)
#   hinge           a single leaf's hinge jamb: -1 the jamb toward -along, +1 toward +along
#   swing           -1 opens into the building (toward -out), +1 opens outward
#   open            degrees (0 shut); -1 = propped all the way back: the largest angle that clears the casing, the
#                   frame, the wall's linings ("clear") and anything in "avoid"; an Array gives one per leaf
#   split           a stable door: each leaf cut in two at this height (both halves at the same angle)
#   transom         height of a transom bar under a glazed light (0: none); the leaves stop under it
#   exterior        true: a hardwood sill and threshold, a weatherboard on an in-swinging leaf, 3 hinges, a keyhole
#   frame           "lining" (jamb linings and planted stops, casings), "heavy" (chunky rebated timber frame standing
#                   proud of both faces, no casings: cottages, barns), "none" (a gate between posts: no frame drawn)
#   jamb            the jamb/lining thickness across the opening (lining 0.034, exterior 0.05, heavy 0.09)
#   proud           how far a heavy frame stands out of each finished face (0.025)
#   thick           leaf thickness; never under MIN_THICK (Ted, Dec 9, D5: "Every door thickness should match the
#                   groove it WOULD slide into"): panel and glazed 0.056 inside, 0.066 outside, plank 0.07, oak 0.09.
#                   The stop's rebate is cut to the leaf: thick + 0.6 mm deep, from the strike plate's face
#   casing_in/out   [width, thickness] of the architrave on that face, [] for none (lining frames: [0.085, 0.03])
#   plinth_in/out   [height, thickness]: plinth blocks under the casing (a skirting thicker than the casing ends in them)
#   hinges          "butt" (3 per tall or outside door, else 2; the barrel ON the joint line between leaf and jamb,
#                   7.5 mm, never thrown out: Ted, Dec 9, D4; so a leaf opens as far as its casing lets it, ~100-115), "strap" (bands on pintles, on the ledges), "heavy" (long wide straps)
#   hardware        "knob", "lever", "push" (bar handles and kick plates), "latch" (Suffolk latch: grip outside, bar,
#                   staple and keeper inside), "ring" (ring handles), "none"; knob_h its height (0.97)
#   clear           [leaf face, hardware]: how far the open leaf must stay off the finished wall face it folds toward
#   avoid           extra [x0, x1, z0, z1] boxes (door space, plan) the open leaf must not enter
#   col, frame_col, casing_col, metal (Color: iron or brass by style), mats {"leaf": bucket, "frame": bucket,
#                   "iron":.., "brass":.., "glass":..} to rename the buckets drawn into (defaults "paint", "iron"...)
#
# Hinges: every knuckle's axis is at the corner of the leaf's hinge edge and the face it swings toward, against the
# jamb's corner, and the leaf is drawn by turning the shut leaf about exactly that axis, so it is hung at any angle.
# Latching (Ted, Dec 9, D1-D3): a knob, lever or push door that latches has a mortise latch: a bevelled bolt standing
# out of a forend let into the leaf's edge (_latch_bolt), a strike plate let flush into the jamb's rebate only, round
# a real hole the bolt goes into (or into the standing leaf's edge, a pair), and keyholes are real holes through an
# escutcheon or backplate (_keyplate). Every screw is a Phillips with its cross pressed into the head (_screw).
extends RefCounted

const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")

const GAP := 0.003       # leaf to frame (each side and the top)
const MEET := 0.004      # between a pair's leaves
# The shut leaf's swing-side face is this far inside the frame's (Ted, Dec 9, D5: "Every door thickness should match
# the groove it WOULD slide into": the leaf fills the rebate between the frame's edge and the stop, to a hair).
const SET := 0.001
const REVEAL := 0.012    # the casing stands back from the jamb's face this much (the lining's edge shows)
const BRASS := Color(0.8, 0.63, 0.3)
const IRON := Color(0.13, 0.12, 0.11)
const ASTRAGAL := [0.02, 0.013]   # how far a pair's astragal reaches past the first leaf's meeting edge, how thick
# The mortise latch (Ted, Dec 9, D2: "There is no latch, so this door would never stay closed"): the latch bolt in the
# leaf's edge [half height, half thickness, throw past the edge], the strike's hole round it [half height, half
# width across the jamb], the mortise behind the hole (its depth), the forend plate [half height, half width] and
# the strike plate's half height. Doors here are drawn about 1.15x real size (2.3-2.6 m tall), and so is this.
const BOLT := [0.013, 0.007, 0.012]
const STRIKE := [0.017, 0.0095, 0.022]
const FOREND := [0.085, 0.013]
const STRIKE_H := 0.046
# A butt hinge's barrel (Ted, Dec 9, D4: the knuckle is centred ON the joint line between leaf and frame, just clear of
# the leaf's swing-side face, as a real butt's is; that is what lets the door shut), and its flaps' thickness (each let
# into its edge, 0.3 mm proud, so the two together stay well inside the 3 mm gap).
const BUTT_R := 0.0075
const BUTT_T := 0.0014
# The thinnest a leaf may be that shuts into a rebate: [inside, exterior] (Ted, D5: "Otherwise it would just be a
# flimsy piece of shit"; real leaves are 40-45 mm inside, 45-55 mm outside, and ours are drawn ~1.15x).
const MIN_THICK := {"panel": [0.056, 0.066], "glazed": [0.056, 0.066], "plank": [0.07, 0.07], "oak": [0.09, 0.09]}
# Which faces of a box to leave out (`_box`, `_fb`, `_lb`): one that lies against something is never seen. In the
# box's own axes: door space (x along, y up, z out) for `_fb`, leaf space (a, y, r) for `_lb`.
const XN := 1
const XP := 2
const YN := 4
const YP := 8
const ZN := 16
const ZP := 32


static func on_wall(side: String, w: float, d: float, u: float, y: float, t := 0.25) -> Dictionary:
	match side:
		"front": return {"at": Vector3(u, y, d * 0.5 - t * 0.5), "along": Vector3.RIGHT, "out": Vector3.BACK}
		"back": return {"at": Vector3(u, y, -d * 0.5 + t * 0.5), "along": Vector3.RIGHT, "out": Vector3.FORWARD}
		"right": return {"at": Vector3(w * 0.5 - t * 0.5, y, u), "along": Vector3.BACK, "out": Vector3.RIGHT}
	return {"at": Vector3(-w * 0.5 + t * 0.5, y, u), "along": Vector3.BACK, "out": Vector3.LEFT}


# ---------------------------------------------------------------- the numbers

static func make(spec: Dictionary) -> Dictionary:
	var d := spec.duplicate(true)
	var style: String = d.get("style", "panel")
	d["style"] = style
	var boarded := style == "plank" or style == "oak"
	var frame: String = d.get("frame", "heavy" if boarded else "lining")
	d["frame"] = frame
	var ext: bool = d.get("exterior", false)
	d["exterior"] = ext
	var leaves := int(d.get("leaves", 1))
	d["leaves"] = leaves
	var s := float(d.get("swing", -1.0))
	d["swing"] = s
	d["hinge"] = float(d.get("hinge", -1.0))
	d["split"] = float(d.get("split", 0.0))
	d["transom"] = float(d.get("transom", 0.0))
	d["along"] = (d["along"] as Vector3).normalized()
	d["out"] = (d["out"] as Vector3).normalized()
	var t := float(d.get("wall", 0.25))
	d["z_in"] = float(d.get("z_in", -t * 0.5))
	d["z_out"] = float(d.get("z_out", t * 0.5))
	var jt := float(d.get("jamb", {"lining": 0.05 if ext else 0.034, "heavy": 0.09, "none": 0.0}.get(frame, 0.034)))
	d["jamb"] = jt
	d["proud"] = float(d.get("proud", 0.025 if frame == "heavy" else 0.0))
	var tmin: float = (MIN_THICK.get(style, MIN_THICK["panel"]) as Array)[1 if ext else 0]
	# (a leaf in a frame fills its rebate: never thinner than MIN_THICK; a gate between posts may be as asked)
	d["thick"] = float(d.get("thick", tmin)) if frame == "none" else maxf(float(d.get("thick", tmin)), tmin)
	var cas_def := [0.085, 0.03] if frame == "lining" else []
	d["casing_in"] = d.get("casing_in", cas_def)
	d["casing_out"] = d.get("casing_out", cas_def)
	d["plinth_in"] = d.get("plinth_in", [])
	d["plinth_out"] = d.get("plinth_out", [])
	d["hinges"] = str(d.get("hinges", {"plank": "strap", "oak": "heavy"}.get(style, "butt")))
	d["hardware"] = str(d.get("hardware", {"panel": "knob", "glazed": "push", "plank": "latch", "oak": "ring"}.get(style, "knob")))
	d["knob_h"] = float(d.get("knob_h", 0.97))
	d["clear"] = d.get("clear", [0.03, 0.03])
	d["col"] = d.get("col", Color(0.35, 0.3, 0.25))
	d["frame_col"] = d.get("frame_col", Color(0.93, 0.91, 0.86))
	d["casing_col"] = d.get("casing_col", d["frame_col"])
	d["metal"] = d.get("metal", IRON if boarded else BRASS)
	var mats: Dictionary = {"leaf": "paint", "frame": "paint", "iron": "iron", "brass": "brass", "glass": "glass"}
	mats.merge(d.get("mats", {}), true)
	d["mats"] = mats
	d["avoid"] = d.get("avoid", [])
	var w: float = d["w"]
	var h: float = d["h"]
	var zw: float = d["z_in"] if s < 0.0 else d["z_out"]
	d["zw"] = zw
	d["zfs"] = zw + s * float(d["proud"])               # the frame's face on the swing side
	d["zfi"] = float(d["z_in"]) - float(d["proud"])
	d["zfo"] = float(d["z_out"]) + float(d["proud"])
	var sill_top := 0.026 if ext and bool(d.get("sill", true)) and frame != "none" else 0.0
	d["sill_top"] = sill_top
	var bottom := sill_top + (0.007 if sill_top > 0.0 else 0.01)
	d["bottom"] = bottom
	var head_y: float = d["transom"] if float(d["transom"]) > 0.0 else h - jt
	d["head_y"] = head_y
	d["lh"] = head_y - GAP - bottom
	var clear_w := w - 2.0 * jt
	d["lw"] = clear_w - 2.0 * GAP if leaves == 1 else (clear_w - 2.0 * GAP - MEET) * 0.5
	d["zface"] = float(d["zfs"]) - s * SET            # the shut leaf's swing-side face
	# the knuckle's throw (its axis in front of the swing-side face): a butt's barrel just clear of the face, a band's
	# eye round the leaf's corner. Never more: a projecting butt (its pin an inch out over the casing so the leaf could
	# fold flat) read as a hinge in the wrong place (Ted, Dec 9, D4: "it lines up right where the colors change from the
	# white of the frame to the colored part of the door itself"), so a leaf now opens as far as its casing lets it.
	# (Ted, Dec 7, Demon Store 1.2: "the pins should be right where the small gap is")
	var c := {"butt": BUTT_R + 0.0005, "strap": 0.009, "heavy": 0.011}.get(d["hinges"], BUTT_R + 0.0005) as float
	var opens: Array = d["open"] if d.get("open") is Array else []
	if opens.is_empty():
		for i in leaves:
			opens.append(float(d.get("open", 0.0)))
	d["c"] = c
	d["A0"] = GAP * 0.5
	d["A1"] = GAP * 0.5 + float(d["lw"])
	d["RS"] = -c
	d["RB"] = -c - float(d["thick"])
	d["B"] = Basis(d["along"], Vector3.UP, d["out"])
	var L := []
	for i in leaves:
		var hs: float = d["hinge"] if leaves == 1 else (-1.0 if i == 0 else 1.0)
		var lf := {"i": i, "hs": hs, "pl": Vector3(hs * (w * 0.5 - jt - GAP * 0.5), bottom, float(d["zface"]) + s * c)}
		var ang := float(opens[mini(i, opens.size() - 1)])
		if ang < 0.0:
			ang = _max_open(d, lf)
		lf["ang"] = ang
		_pose(d, lf)
		L.append(lf)
	d["L"] = L
	return d


# Where a leaf is in the building at its angle: pivot, the leaf's own axes (a across from the hinge, r to its swing side).
static func _pose(d: Dictionary, lf: Dictionary) -> void:
	var th := deg_to_rad(float(lf["ang"]))
	var ea: Vector3 = (d["along"] as Vector3) * -float(lf["hs"])
	var er: Vector3 = (d["out"] as Vector3) * float(d["swing"])
	lf["p"] = _dp(d, lf["pl"])
	lf["ad"] = ea * cos(th) + er * sin(th)
	lf["rd"] = -ea * sin(th) + er * cos(th)
	lf["B"] = Basis(lf["ad"], Vector3.UP, lf["rd"])


static func _dp(d: Dictionary, v: Vector3) -> Vector3:
	return (d["at"] as Vector3) + (d["along"] as Vector3) * v.x + Vector3.UP * v.y + (d["out"] as Vector3) * v.z


static func _lp(lf: Dictionary, a: float, y: float, r: float) -> Vector3:
	return (lf["p"] as Vector3) + (lf["ad"] as Vector3) * a + Vector3.UP * y + (lf["rd"] as Vector3) * r


# ---------------------------------------------------------------- how far it opens

# The leaf's plan (door space x, z) at angle th, from leaf-space (a, r) points.
static func _plan(d: Dictionary, lf: Dictionary, th: float, pts: Array) -> Array:
	var out := []
	var hs: float = lf["hs"]
	var s: float = d["swing"]
	var pl: Vector3 = lf["pl"]
	for q: Vector2 in pts:
		out.append(Vector2(pl.x - hs * (q.x * cos(th) - q.y * sin(th)), pl.z + s * (q.x * sin(th) + q.y * cos(th))))
	return out


static func _rect(x0: float, x1: float, z0: float, z1: float, m := 0.003) -> Array:
	var a := minf(x0, x1) - m
	var b := maxf(x0, x1) + m
	var c := minf(z0, z1) - m
	var e := maxf(z0, z1) + m
	return [Vector2(a, c), Vector2(b, c), Vector2(b, e), Vector2(a, e)]


static func _hit(p: Array, q: Array) -> bool:
	for poly: Array in [p, q]:
		var n := poly.size()
		for i in n:
			var e: Vector2 = (poly[(i + 1) % n] as Vector2) - (poly[i] as Vector2)
			var ax := Vector2(-e.y, e.x)
			var a0 := INF
			var a1 := -INF
			var b0 := INF
			var b1 := -INF
			for v: Vector2 in p:
				a0 = minf(a0, v.dot(ax))
				a1 = maxf(a1, v.dot(ax))
			for v: Vector2 in q:
				b0 = minf(b0, v.dot(ax))
				b1 = maxf(b1, v.dot(ax))
			if a1 < b0 or b1 < a0:
				return false
	return true


# The hardware on the swing-side face that reaches furthest: [a, how far it stands off the face].
static func _hw_tip(d: Dictionary) -> Vector2:
	var A1: float = d["A1"]
	match d["hardware"]:
		"knob": return Vector2(A1 - 0.065, 0.074)
		"lever": return Vector2(A1 - 0.065, 0.068)
		"push": return Vector2(A1 - 0.07, 0.064)
		"latch": return Vector2(A1 + 0.04, 0.03)
		"ring": return Vector2(A1 - 0.1, 0.045)
	return Vector2(A1 - 0.05, 0.0)


static func _max_open(d: Dictionary, lf: Dictionary) -> float:
	var hs: float = lf["hs"]
	var s: float = d["swing"]
	var w: float = d["w"]
	var jt: float = d["jamb"]
	var zw: float = d["zw"]
	var obst := []
	var outer := w * 0.5
	var cs: Array = d["casing_in"] if s < 0.0 else d["casing_out"]
	if not cs.is_empty():
		outer = w * 0.5 - jt + REVEAL + float(cs[0])
		obst.append(_rect(hs * (w * 0.5 - jt + REVEAL), hs * outer, zw, zw + s * float(cs[1])))
	var pb: Array = d["plinth_in"] if s < 0.0 else d["plinth_out"]
	if not pb.is_empty():
		obst.append(_rect(hs * (w * 0.5 - jt + REVEAL - 0.003), hs * (outer + 0.006), zw, zw + s * float(pb[1])))
		outer += 0.006
	if float(d["proud"]) > 0.0 or d["hinges"] != "butt":
		var fx := w * 0.5 + (0.02 if d["frame"] == "heavy" else 0.0)
		obst.append(_rect(hs * (w * 0.5 - jt), hs * fx, zw, zw + s * (float(d["proud"]) + 0.008)))
		outer = maxf(outer, fx)
	var clr: Array = d["clear"]
	obst.append(_rect(hs * outer, hs * (outer + 4.0), zw - s * 0.5, zw + s * float(clr[0])))
	for e: Array in d["avoid"]:
		obst.append(_rect(e[0], e[1], e[2], e[3]))
	var A0: float = d["A0"]
	var A1: float = d["A1"]
	var rs: float = float(d["RS"]) + (0.008 if d["hinges"] != "butt" else 0.0)
	var rb: float = d["RB"]
	var a1 := A1
	if int(d["leaves"]) == 2 and int(lf["i"]) == 0:   # (the astragal: on this leaf's swing side, past its meeting edge)
		rs = maxf(rs, float(d["RS"]) + ASTRAGAL[1] + 0.001)
		a1 = A1 + MEET + ASTRAGAL[0]
	var tip := _hw_tip(d)
	var wall_hw := _rect(hs * outer, hs * (outer + 4.0), zw - s * 0.5, zw + s * float(clr[1]))
	for k in range(356, 120, -1):
		var th := deg_to_rad(k * 0.5)
		var body := _plan(d, lf, th, [Vector2(A0, rs), Vector2(a1, rs), Vector2(a1, rb), Vector2(A0, rb)])
		var ok := true
		for o: Array in obst:
			if _hit(body, o):
				ok = false
				break
		if ok and tip.y > 0.0:
			var tp: Vector2 = _plan(d, lf, th, [Vector2(tip.x, float(d["RS"]) + tip.y)])[0]
			var dot := [tp - Vector2(0.004, 0.004), tp + Vector2(0.004, -0.004), tp + Vector2(0.004, 0.004), tp + Vector2(-0.004, 0.004)]
			ok = not _hit(dot, wall_hw)
			for o: Array in obst.slice(0, obst.size() - 1 - (d["avoid"] as Array).size()):
				ok = ok and not _hit(dot, o)
		if ok:
			return k * 0.5
	return 60.0


# ---------------------------------------------------------------- bands that meet the door

# [half width from the door's middle, top] (door space) where a band on the inside (-1) or outside (+1) face must
# end: 2 mm inside the casing (or the plinth block, or a heavy frame), so its end is hidden and nothing touches.
static func cut(d: Dictionary, face: int) -> Array:
	var w: float = d["w"]
	var h: float = d["h"]
	var jt: float = d["jamb"]
	var cs: Array = d["casing_in"] if face < 0 else d["casing_out"]
	if not cs.is_empty():
		return [w * 0.5 - jt + REVEAL + float(cs[0]) - 0.002, h - jt + REVEAL + float(cs[0]) - 0.002]
	if d["frame"] == "heavy":
		return [w * 0.5 + 0.018, h - 0.002]
	return [w * 0.5 - 0.002, h - 0.002]


# ---------------------------------------------------------------- collision

static func collide(b, d: Dictionary) -> void:
	var w: float = d["w"]
	var h: float = d["h"]
	var jt: float = d["jamb"]
	var s: float = d["swing"]
	var B := _proper(d["B"])
	var box := func(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> void:
		b.cbox(_dp(d, Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5)), Vector3(absf(x1 - x0), absf(y1 - y0), absf(z1 - z0)), B)
	if d["frame"] != "none":
		var st: float = d["sill_top"]
		var zfi: float = d["zfi"]
		var zfo: float = d["zfo"]
		for sx: float in [-1.0, 1.0]:
			box.call(sx * (w * 0.5 - jt), sx * w * 0.5, st, h, zfi, zfo)
		box.call(-(w * 0.5 - jt), w * 0.5 - jt, h - jt, h, zfi, zfo)
		var sp := _stop_span(d)
		for sx: float in [-1.0, 1.0]:
			box.call(sx * (w * 0.5 - jt - 0.013), sx * (w * 0.5 - jt), st, d["head_y"], sp[0], sp[1])
		box.call(-(w * 0.5 - jt), w * 0.5 - jt, float(d["head_y"]) - 0.013, d["head_y"], sp[0], sp[1])
		if float(d["transom"]) > 0.0:
			var tr: float = d["transom"]
			box.call(-(w * 0.5 - jt), w * 0.5 - jt, tr, tr + 0.07, zfi, zfo)
			box.call(-(w * 0.5 - jt), w * 0.5 - jt, tr + 0.07, h - jt, -0.012, 0.012)
		if st > 0.0:
			box.call(-w * 0.5, w * 0.5, -0.03, st, d["z_in"], float(d["z_out"]) + 0.05)
		for face: int in [-1, 1]:
			var cs: Array = d["casing_in"] if face < 0 else d["casing_out"]
			if cs.is_empty():
				continue
			var zf: float = d["z_in"] if face < 0 else d["z_out"]
			var zt := zf + face * float(cs[1])
			var x0 := w * 0.5 - jt + REVEAL
			var x1 := x0 + float(cs[0])
			for sx: float in [-1.0, 1.0]:
				box.call(sx * x0, sx * x1, 0.0, h - jt + REVEAL + float(cs[0]), zf, zt)
			box.call(-x1, x1, h - jt + REVEAL, h - jt + REVEAL + float(cs[0]), zf, zt)
	for lf: Dictionary in d["L"]:
		var a := (float(d["A0"]) + float(d["A1"])) * 0.5
		var r := (float(d["RS"]) + float(d["RB"])) * 0.5
		var lh: float = d["lh"]
		b.cbox(_lp(lf, a, lh * 0.5, r), Vector3(d["lw"], lh, float(d["thick"]) + 0.004), _proper(lf["B"]))


static func _proper(bas: Basis) -> Basis:
	if bas.determinant() < 0.0:
		return Basis(bas.x, bas.y, -bas.z)
	return bas


# The stop's depth range (door-space z) on the far side of the shut leaf.
static func _stop_span(d: Dictionary) -> Array:
	var s: float = d["swing"]
	var z0: float = float(d["zface"]) - s * (float(d["thick"]) + 0.0006)
	var far: float = d["zfo"] if s < 0.0 else d["zfi"]
	var depth := minf(0.036, absf(far - z0) - 0.004)
	return [z0, z0 - s * depth]


# ---------------------------------------------------------------- drawing

static func _st(k: Dictionary, d: Dictionary, m: String) -> SurfaceTool:
	var name: String = (d["mats"] as Dictionary).get(m, m)
	if not k.has(name):
		k[name] = P.begin()
	return k[name]


# P.hbox (the same shading and smoothing groups), leaving out the faces in `skip` (XN.. ZP in the basis' own axes).
static func _box(st: SurfaceTool, c: Vector3, s: Vector3, col: Color, bas: Basis, skip := 0) -> void:
	if skip == 0:
		P.hbox(st, c, s, col, bas)
		return
	var h := s * 0.5
	var ax := [bas.x.normalized(), bas.y.normalized(), bas.z.normalized()]
	for i in 3:
		for sg: float in [-1.0, 1.0]:
			if (skip & (1 << (i * 2 + (1 if sg > 0.0 else 0)))) != 0:
				continue
			var n: Vector3 = ax[i] * sg
			var a1: Vector3 = ax[(i + 1) % 3] * h[(i + 1) % 3]
			var a2: Vector3 = ax[(i + 2) % 3] * h[(i + 2) % 3]
			var fc: Vector3 = c + n * h[i]
			var shade := col.darkened(0.02 * i + (0.03 if sg < 0.0 else 0.0)) if i != 1 else (col if sg > 0.0 else col.darkened(0.12))
			P.grp(st)
			CP._quad(st, fc - a1 - a2, fc + a1 - a2, fc + a1 + a2, fc - a1 + a2, shade, n)
	P.grp0(st)


# The face bit toward `sg` (+1 / -1) on an axis whose two bits are lo (toward -) and hi (toward +).
static func _toward(sg: float, lo: int, hi: int) -> int:
	return hi if sg > 0.0 else lo


# A box in door space between two corners.
static func _fb(st: SurfaceTool, d: Dictionary, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, col: Color, skip := 0) -> void:
	_box(st, _dp(d, Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5)), Vector3(absf(x1 - x0), absf(y1 - y0), absf(z1 - z0)), col, d["B"], skip)


# A box in a leaf's space (a across from the hinge, y up from its foot, r toward its swing side), turned `rot` in
# the leaf's plane if asked.
static func _lb(st: SurfaceTool, lf: Dictionary, a0: float, a1: float, y0: float, y1: float, r0: float, r1: float, col: Color, rot := 0.0, skip := 0) -> void:
	var bas: Basis = lf["B"]
	if rot != 0.0:
		bas = bas * Basis(Vector3.BACK, rot)
	_box(st, _lp(lf, (a0 + a1) * 0.5, (y0 + y1) * 0.5, (r0 + r1) * 0.5), Vector3(absf(a1 - a0), absf(y1 - y0), absf(r1 - r0)), col, bas, skip)


# A round bar through `pts` (CP._tube's rings, P.tube's side count) with each end closed by a flat cap: an open end
# showed the bar's inside (Dec 9 face sweep). cap0 / cap1: close the first / last end (leave one open only where it
# is buried in something). The house kit and the four houses use it too.
static func tube(st: SurfaceTool, pts: Array, r: float, col: Color, n := 0, cap0 := true, cap1 := true) -> void:
	n = n if n > 0 else maxi(6, P.sides(r))
	P.tube(st, pts, r, col, n)
	var m := pts.size()
	var side := Vector3.RIGHT
	for i in m:   # (the rings as CP._tube makes them, so a cap's rim is the tube's own)
		var t: Vector3
		if i == 0:
			t = (pts[1] - pts[0]).normalized()
		elif i == m - 1:
			t = (pts[i] - pts[i - 1]).normalized()
		else:
			t = (pts[i + 1] - pts[i - 1]).normalized()
		side = (side - t * side.dot(t))
		if side.length() < 0.01:
			side = t.cross(Vector3.FORWARD)
		side = side.normalized()
		if not ((i == 0 and cap0) or (i == m - 1 and cap1)):
			continue
		var up := t.cross(side)
		var o: Vector3 = pts[i]
		var out := -t if i == 0 else t
		P.grp(st)
		for j in n:
			var a0 := TAU * j / n
			var a1 := TAU * (j + 1) / n
			CP._tri(st, o, o + (side * cos(a0) + up * sin(a0)) * r, o + (side * cos(a1) + up * sin(a1)) * r, col.darkened(0.05), out)
		P.grp0(st)


# A turned piece (lathe profile along +y) standing out of a face along `n`.
static func _turned(st: SurfaceTool, at: Vector3, n: Vector3, prof: Array, sides := 12) -> void:
	var y := n.normalized()
	var x := (Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).cross(y).normalized()
	P.into(st, Transform3D(Basis(x, y, x.cross(y)), at), func(t: SurfaceTool) -> void:
		P.lathe(t, prof, Vector3.ZERO, sides))


static func draw(k: Dictionary, d: Dictionary) -> void:
	if d["frame"] != "none":
		_frame(k, d)
	for lf: Dictionary in d["L"]:
		match d["style"]:
			"glazed": _glazed(k, d, lf)
			"plank": _plank(k, d, lf)
			"oak": _oak(k, d, lf)
			_: _panel(k, d, lf)
		_hinges(k, d, lf)
		_hardware(k, d, lf)
	if int(d["leaves"]) == 2:
		_pair(k, d)


# ---- the frame: jambs, head, stops, transom, sill, casings, plinth blocks

static func _frame(k: Dictionary, d: Dictionary) -> void:
	var fr := _st(k, d, "frame")
	var w: float = d["w"]
	var h: float = d["h"]
	var jt: float = d["jamb"]
	var zfi: float = d["zfi"]
	var zfo: float = d["zfo"]
	var fc: Color = d["frame_col"]
	var st: float = d["sill_top"]
	var heavy: bool = d["frame"] == "heavy"
	var sh := _strike_hole(d)
	for sx: float in [-1.0, 1.0]:
		var x0 := sx * (w * 0.5 - jt)
		var x1 := sx * (w * 0.5 + (0.02 if heavy else 0.0))
		var ya := st
		var yb := h - (jt if heavy else 0.0) - 0.001
		var cj := fc.darkened(0.03 * (sx + 1.0))
		# (every face is drawn, the back against the wall's cut face, the top and the foot too: left open, the jamb's
		# inside showed from the doorway beside it, a heavy frame's back where it stands proud of the wall, and its foot
		# from below where the opening stands up off the ground outside (the ruin's); Dec 9 face sweep)
		if sh.is_empty() or sx != float(sh[0]):
			_fb(fr, d, x0, x1, ya, yb, zfi, zfo, cj)
			continue
		# the latch jamb, cut round the strike's mortise (its own faces line the hole) and the mortise's dark end grain
		var hy0: float = sh[1]
		var hy1: float = sh[2]
		var hz0: float = minf(sh[3], sh[4])
		var hz1: float = maxf(sh[3], sh[4])
		var xm := x0 + sx * float(STRIKE[2])
		_fb(fr, d, x0, x1, ya, hy0, zfi, zfo, cj, YP)
		_fb(fr, d, x0, x1, hy1, yb, zfi, zfo, cj, YN)
		_fb(fr, d, x0, x1, hy0, hy1, zfi, hz0, cj, YN | YP | ZP)
		_fb(fr, d, x0, x1, hy0, hy1, hz1, zfo, cj, YN | YP | ZN)
		_fb(fr, d, xm, x1, hy0, hy1, hz0, hz1, Color(0.05, 0.04, 0.035), YN | YP | ZN | ZP)
		# (the mortise's four walls, a shade lit only near the mouth: a quad each, facing into the hole)
		var ou: Vector3 = d["out"]
		var xa2 := x0 - sx * 0.0002
		var dk := Color(0.09, 0.075, 0.06)
		var e := 0.0002
		for wy: Array in [[hy0 + e, Vector3.UP], [hy1 - e, Vector3.DOWN]]:
			CP._quad(fr, _dp(d, Vector3(xa2, wy[0], hz0)), _dp(d, Vector3(xm, wy[0], hz0)), _dp(d, Vector3(xm, wy[0], hz1)), _dp(d, Vector3(xa2, wy[0], hz1)), dk, wy[1])
		for wz: Array in [[hz0 + e, 1.0], [hz1 - e, -1.0]]:
			CP._quad(fr, _dp(d, Vector3(xa2, hy0, wz[0])), _dp(d, Vector3(xm, hy0, wz[0])), _dp(d, Vector3(xm, hy1, wz[0])), _dp(d, Vector3(xa2, hy1, wz[0])), dk, ou * float(wz[1]))
	# (every face of the head is drawn: a heavy head's ends stand proud of the wall and show from along it, a lining
	# head's ends were seen past the jambs' tops)
	if heavy:   # (the head runs over the posts and on into the wall, as a frame's head does)
		_fb(fr, d, -(w * 0.5 + 0.06), w * 0.5 + 0.06, h - jt, h, zfi - 0.002, zfo + 0.002, fc.darkened(0.06))
	else:
		_fb(fr, d, -(w * 0.5 - jt), w * 0.5 - jt, h - jt, h, zfi, zfo, fc.darkened(0.02))
	# the stops (the rebate the leaf shuts against): both jambs and the head (or the transom bar)
	var sp := _stop_span(d)
	var hy: float = d["head_y"]
	var sc := fc.darkened(0.05)
	for sx: float in [-1.0, 1.0]:
		_fb(fr, d, sx * (w * 0.5 - jt - 0.013), sx * (w * 0.5 - jt + 0.001), st, hy, sp[0], sp[1], sc, _toward(sx, XN, XP) | YN | YP)
	_fb(fr, d, -(w * 0.5 - jt + 0.001), w * 0.5 - jt + 0.001, hy - 0.013, hy + 0.001, sp[0], sp[1], sc, XN | XP | YP)
	if float(d["transom"]) > 0.0:
		var tr: float = d["transom"]
		var tb := 0.07
		_fb(fr, d, -(w * 0.5 - jt + 0.001), w * 0.5 - jt + 0.001, tr, tr + tb, zfi - 0.004, zfo + 0.004, fc)   # (its ends drawn: it stands 4 mm proud of the jambs)
		var gl := _st(k, d, "glass")
		var gy0 := tr + tb
		var gy1 := h - jt
		var gx := w * 0.5 - jt
		P.grp(gl)
		CP._quad(gl, _dp(d, Vector3(-gx, gy0, 0)), _dp(d, Vector3(gx, gy0, 0)), _dp(d, Vector3(gx, gy1, 0)), _dp(d, Vector3(-gx, gy1, 0)), Color.WHITE, d["out"])
		P.grp0(gl)
		for zs: float in [-1.0, 1.0]:   # (glazing beads both sides of the glass)
			var bk := _toward(-zs, ZN, ZP)   # (against the glass)
			_fb(fr, d, -gx, gx, gy0, gy0 + 0.02, zs * 0.001, zs * 0.016, fc, XN | XP | YN | bk)
			_fb(fr, d, -gx, gx, gy1 - 0.02, gy1, zs * 0.001, zs * 0.016, fc, XN | XP | YP | bk)
			for sx: float in [-1.0, 1.0]:
				_fb(fr, d, sx * gx, sx * (gx - 0.02), gy0 + 0.02, gy1 - 0.02, zs * 0.001, zs * 0.014, fc, _toward(sx, XN, XP) | YN | YP | bk)
	if st > 0.0:
		# a hardwood sill: the threshold the leaf shuts over, sloped off outside to a nosing with a drip under it
		var oak := Color(0.5, 0.34, 0.2)
		var zi: float = d["z_in"]
		var zo: float = d["z_out"]
		_fb(fr, d, -w * 0.5 - 0.001, w * 0.5 + 0.001, -0.035, st, zi + 0.004, zo - 0.03, oak, XN | XP | YN)
		_fb(fr, d, -w * 0.5 - 0.04, w * 0.5 + 0.04, -0.035, st - 0.012, zo - 0.035, zo + 0.045, oak.darkened(0.06), YN)
	# casings (architraves) with a backband round their outer edge, and plinth blocks at their feet (each one's back
	# lies on the wall: never drawn; their feet are, since Dec 9: one stood over the gap under a raised floor)
	for face: int in [-1, 1]:
		var cs: Array = d["casing_in"] if face < 0 else d["casing_out"]
		if cs.is_empty():
			continue
		var cw: float = cs[0]
		var ct: float = cs[1]
		var zf: float = d["z_in"] if face < 0 else d["z_out"]
		var cc: Color = d["casing_col"]
		var cst := _st(k, d, "frame")
		var x0 := w * 0.5 - jt + REVEAL
		var x1 := x0 + cw
		var y0 := h - jt + REVEAL
		var top := y0 + cw
		var bk := _toward(-face, ZN, ZP)
		var pb: Array = d["plinth_in"] if face < 0 else d["plinth_out"]
		var foot := 0.0 if face < 0 or st <= 0.0 else -0.03
		if not pb.is_empty():
			for sx: float in [-1.0, 1.0]:
				_fb(cst, d, sx * (x0 - 0.003), sx * (x1 + 0.006), foot, pb[0], zf, zf + face * float(pb[1]), cc.darkened(0.04), bk)
			foot = float(pb[0]) - 0.002
		for sx: float in [-1.0, 1.0]:
			_fb(cst, d, sx * x0, sx * x1, foot, top - 0.003, zf, zf + face * ct, cc, bk | YP)
			_fb(cst, d, sx * (x1 - 0.018), sx * (x1 + 0.002), foot + 0.001, top - 0.004, zf, zf + face * (ct + 0.009), cc.darkened(0.03), bk | YP)
		_fb(cst, d, -(x1 + 0.004), x1 + 0.004, y0, top, zf, zf + face * (ct + 0.003), cc.darkened(0.02), bk)
		_fb(cst, d, -(x1 + 0.006), x1 + 0.006, top - 0.018, top + 0.002, zf, zf + face * (ct + 0.012), cc.darkened(0.05), bk)
	# the strike plate on the latch jamb (a single leaf that latches into the frame; Ted, Dec 9, D3: "the plate's
	# rectangular body is spreading into other pieces of the frame, which would also impede door closure"): let flush
	# into the jamb's face (1 mm in, 0.3 mm proud) between the frame's edge and the stop, the rebate the leaf shuts
	# into and nowhere else, round the hole the latch bolt goes into (the mortise behind it, above), two screws sized
	# to it
	if not sh.is_empty():
		var hs: float = (d["L"][0] as Dictionary)["hs"]
		var xl: float = -hs * (w * 0.5 - jt)
		var s: float = d["swing"]
		var za: float = float(d["zfs"]) - s * 0.0015
		var zb: float = float(d["zface"]) - s * (float(d["thick"]) + 0.0006 - 0.0015)
		var y := float(d["knob_h"])
		var br := _st(k, d, "brass")
		var xa := xl - hs * 0.001
		var xb := xl + hs * 0.0003
		var into := _toward(-hs, XN, XP)
		var hy0: float = sh[1]
		var hy1: float = sh[2]
		_fb(br, d, xa, xb, y - STRIKE_H, hy0, za, zb, BRASS, into)
		_fb(br, d, xa, xb, hy1, y + STRIKE_H, za, zb, BRASS, into)
		_fb(br, d, xa, xb, hy0, hy1, za, sh[3], BRASS, into | YN | YP)
		_fb(br, d, xa, xb, hy0, hy1, sh[4], zb, BRASS, into | YN | YP)
		var zs := (za + zb) * 0.5
		for yy: float in [y - STRIKE_H + 0.014, y + STRIKE_H - 0.014]:
			_screw(br, _dp(d, Vector3(xb, yy, zs)), (d["along"] as Vector3) * hs, BRASS, 0.0042, 0.18)


# Does this door's hardware throw a mortise latch? (knobs and levers, a single push door; ring, Suffolk latch and a
# pair of push doors have their own ways of staying shut)
static func _latches(d: Dictionary) -> bool:
	return d["hardware"] in ["knob", "lever"] or (d["hardware"] == "push" and int(d["leaves"]) == 1)


# The strike's hole on the latch jamb: [that jamb's side (sx), y0, y1, z on the swing side, z on the stop side], or []
# for no strike. The hole is round the latch bolt, which is in the middle of the leaf's thickness at the knob's height.
static func _strike_hole(d: Dictionary) -> Array:
	if int(d["leaves"]) != 1 or not _latches(d) or d["frame"] == "none":
		return []
	var s: float = d["swing"]
	var zm: float = float(d["zface"]) - s * float(d["thick"]) * 0.5
	var y := float(d["knob_h"])
	return [-float((d["L"][0] as Dictionary)["hs"]), y - STRIKE[0], y + STRIKE[0], zm + s * STRIKE[1], zm - s * STRIKE[1]]


# ---- leaf styles
# (faces that lie against another part of the leaf, or on the floor under it, are left out: XN.. in leaf space)

static func _panel(k: Dictionary, d: Dictionary, lf: Dictionary) -> void:
	var st := _st(k, d, "leaf")
	var col: Color = d["col"]
	var A0: float = d["A0"]
	var A1: float = d["A1"]
	var RS: float = d["RS"]
	var RB: float = d["RB"]
	var lh: float = d["lh"]
	var lw: float = d["lw"]
	var sw := minf(0.115, lw * 0.16)
	var tr := 0.115
	var br := 0.22
	var yl := float(d["knob_h"]) - float(d["bottom"])
	var lr := 0.18
	# stiles and rails, the full thickness
	_lb(st, lf, A0, A0 + sw, 0.0, lh, RB, RS, col, 0.0)
	_latch_stile(st, d, lf, A1 - sw, A1, col.darkened(0.01))
	var rows := [[br, yl - lr * 0.5], [yl + lr * 0.5, lh - tr]]
	_lb(st, lf, A0 + sw - 0.001, A1 - sw + 0.001, lh - tr, lh, RB, RS, col.darkened(0.02), 0.0, XN | XP)
	_lb(st, lf, A0 + sw - 0.001, A1 - sw + 0.001, yl - lr * 0.5, yl + lr * 0.5, RB, RS, col.darkened(0.02), 0.0, XN | XP)
	_lb(st, lf, A0 + sw - 0.001, A1 - sw + 0.001, 0.0, br, RB, RS, col.darkened(0.02), 0.0, XN | XP)
	if int(d.get("panels", 4)) == 6:
		var fy: float = lerpf(yl + lr * 0.5, lh - tr, 0.62)
		_lb(st, lf, A0 + sw - 0.001, A1 - sw + 0.001, fy - 0.05, fy + 0.05, RB, RS, col.darkened(0.02), 0.0, XN | XP)
		rows = [[br, yl - lr * 0.5], [yl + lr * 0.5, fy - 0.05], [fy + 0.05, lh - tr]]
	var mid := (A0 + A1) * 0.5
	var mw := 0.1
	for rw: Array in rows:
		_lb(st, lf, mid - mw * 0.5, mid + mw * 0.5, float(rw[0]) - 0.001, float(rw[1]) + 0.001, RB + 0.001, RS - 0.001, col, 0.0, YN | YP)
		for cl: Array in [[A0 + sw, mid - mw * 0.5], [mid + mw * 0.5, A1 - sw]]:
			_field(st, lf, cl[0], cl[1], rw[0], rw[1], RS, RB, col)


# A sunk panel with a raised field on both faces, in an opening of the leaf's framing (the panel's edges are in it).
static func _field(st: SurfaceTool, lf: Dictionary, a0: float, a1: float, y0: float, y1: float, RS: float, RB: float, col: Color) -> void:
	var rm := (RS + RB) * 0.5
	var pt := (RS - RB) * 0.4
	_lb(st, lf, a0, a1, y0, y1, rm - pt * 0.5, rm + pt * 0.5, col.darkened(0.05), 0.0, XN | XP | YN | YP)
	var ins := minf(0.04, minf(a1 - a0, y1 - y0) * 0.2)
	_lb(st, lf, a0 + ins, a1 - ins, y0 + ins, y1 - ins, rm + pt * 0.5 - 0.002, RS - 0.006, col.lightened(0.03), 0.0, ZN)
	_lb(st, lf, a0 + ins, a1 - ins, y0 + ins, y1 - ins, RB + 0.006, rm - pt * 0.5 + 0.002, col.lightened(0.03), 0.0, ZP)


# The stile on the latch edge: one piece, or, on a pair's second leaf (the first throws its latch bolt into it), cut
# round the strike's mortise as a latch jamb is: the plate is let in over it in _pair().
static func _latch_stile(st: SurfaceTool, d: Dictionary, lf: Dictionary, a0: float, a1: float, col: Color) -> void:
	var lh: float = d["lh"]
	var RS: float = d["RS"]
	var RB: float = d["RB"]
	var hole := _leaf_strike(d, lf)
	if hole.is_empty():
		_lb(st, lf, a0, a1, 0.0, lh, RB, RS, col, 0.0)
		return
	var y0: float = hole[0]
	var y1: float = hole[1]
	var r0: float = hole[2]
	var r1: float = hole[3]
	var am := a1 - float(STRIKE[2])
	_lb(st, lf, a0, a1, 0.0, y0, RB, RS, col, 0.0, YP)
	_lb(st, lf, a0, a1, y1, lh, RB, RS, col, 0.0, YN)
	_lb(st, lf, a0, a1, y0, y1, RB, r0, col, 0.0, YN | YP | ZP)
	_lb(st, lf, a0, a1, y0, y1, r1, RS, col, 0.0, YN | YP | ZN)
	_lb(st, lf, a0, am, y0, y1, r0, r1, Color(0.05, 0.04, 0.035), 0.0, XN | YN | YP | ZN | ZP)
	var dk := Color(0.09, 0.075, 0.06)
	var e := 0.0002
	var rd: Vector3 = lf["rd"]
	var ae := a1 + 0.0002
	for wy: Array in [[y0 + e, Vector3.UP], [y1 - e, Vector3.DOWN]]:
		CP._quad(st, _lp(lf, am, wy[0], r0), _lp(lf, ae, wy[0], r0), _lp(lf, ae, wy[0], r1), _lp(lf, am, wy[0], r1), dk, wy[1])
	for wr: Array in [[r0 + e, rd], [r1 - e, -rd]]:
		CP._quad(st, _lp(lf, am, y0, wr[0]), _lp(lf, ae, y0, wr[0]), _lp(lf, ae, y1, wr[0]), _lp(lf, am, y1, wr[0]), dk, wr[1])


# The strike's hole in a pair's second leaf's meeting edge, in its own space: [y0, y1, r0, r1], or [].
static func _leaf_strike(d: Dictionary, lf: Dictionary) -> Array:
	if int(d["leaves"]) != 2 or int(lf["i"]) != 1 or not _latches(d):
		return []
	var y := float(d["knob_h"]) - float(d["bottom"])
	var rm := (float(d["RS"]) + float(d["RB"])) * 0.5
	return [y - STRIKE[0], y + STRIKE[0], rm - STRIKE[1], rm + STRIKE[1]]


static func _glazed(k: Dictionary, d: Dictionary, lf: Dictionary) -> void:
	var st := _st(k, d, "leaf")
	var col: Color = d["col"]
	var A0: float = d["A0"]
	var A1: float = d["A1"]
	var RS: float = d["RS"]
	var RB: float = d["RB"]
	var lh: float = d["lh"]
	var sw := 0.11
	var tr := 0.1
	var br := 0.24
	var ym := float(d["knob_h"]) - float(d["bottom"]) - 0.05
	var mr := 0.16
	_lb(st, lf, A0, A0 + sw, 0.0, lh, RB, RS, col, 0.0)
	_latch_stile(st, d, lf, A1 - sw, A1, col.darkened(0.01))
	for r: Array in [[lh - tr, lh], [ym - mr * 0.5, ym + mr * 0.5], [0.0, br]]:
		_lb(st, lf, A0 + sw - 0.001, A1 - sw + 0.001, r[0], r[1], RB, RS, col.darkened(0.02), 0.0, XN | XP)
	_field(st, lf, A0 + sw, A1 - sw, br, ym - mr * 0.5, RS, RB, col)
	# the glass, held by beads on both faces; glazing bars if asked
	var g0 := ym + mr * 0.5
	var g1 := lh - tr
	var rm := (RS + RB) * 0.5
	var gl := _st(k, d, "glass")
	P.grp(gl)
	CP._quad(gl, _lp(lf, A0 + sw, g0, rm), _lp(lf, A1 - sw, g0, rm), _lp(lf, A1 - sw, g1, rm), _lp(lf, A0 + sw, g1, rm), Color.WHITE, lf["rd"])
	P.grp0(gl)
	var bc := col.lightened(0.05)
	for fs: float in [-1.0, 1.0]:
		var ra := rm + fs * 0.001
		var rb := rm + fs * 0.014
		var bk := _toward(-fs, ZN, ZP)   # (the bead's back, on the glass)
		_lb(st, lf, A0 + sw - 0.001, A1 - sw + 0.001, g0 - 0.001, g0 + 0.018, ra, rb, bc, 0.0, XN | XP | YN | bk)
		_lb(st, lf, A0 + sw - 0.001, A1 - sw + 0.001, g1 - 0.018, g1 + 0.001, ra, rb, bc, 0.0, XN | XP | YP | bk)
		_lb(st, lf, A0 + sw - 0.001, A0 + sw + 0.018, g0 + 0.018, g1 - 0.018, ra, rb, bc, 0.0, XN | YN | YP | bk)
		_lb(st, lf, A1 - sw - 0.018, A1 - sw + 0.001, g0 + 0.018, g1 - 0.018, ra, rb, bc, 0.0, XP | YN | YP | bk)
	var bars: Vector2i = d.get("bars", Vector2i(1, 1))
	for i in range(1, bars.x):
		var a := lerpf(A0 + sw, A1 - sw, float(i) / bars.x)
		_lb(st, lf, a - 0.013, a + 0.013, g0, g1, rm - 0.012, rm + 0.012, bc, 0.0, YN | YP)
	for j in range(1, bars.y):
		var y := lerpf(g0, g1, float(j) / bars.y)
		_lb(st, lf, A0 + sw, A1 - sw, y - 0.013, y + 0.013, rm - 0.0115, rm + 0.0115, bc, 0.0, XN | XP)


# The pieces a leaf is made in: the whole height, or a stable door's two halves.
static func _pieces(d: Dictionary) -> Array:
	var lh: float = d["lh"]
	var sp: float = float(d["split"]) - float(d["bottom"])
	if float(d["split"]) <= 0.0 or sp < 0.4 or sp > lh - 0.4:
		return [[0.0, lh]]
	return [[0.0, sp - GAP * 0.5], [sp + GAP * 0.5, lh]]


# Where the ledges of a piece go (their middles) and how tall they are.
static func _ledges(y0: float, y1: float) -> Array:
	var ph := y1 - y0
	if ph > 1.6:
		return [[y0 + 0.17, 0.15], [(y0 + y1) * 0.5, 0.15], [y1 - 0.17, 0.15]]
	return [[y0 + 0.15, 0.14], [y1 - 0.15, 0.14]]


static func _plank(k: Dictionary, d: Dictionary, lf: Dictionary) -> void:
	var st := _st(k, d, "leaf")
	var col: Color = d["col"]
	var A0: float = d["A0"]
	var A1: float = d["A1"]
	var RS: float = d["RS"]
	var RB: float = d["RB"]
	var lw: float = d["lw"]
	var bt := maxf(0.032, float(d["thick"]) * 0.55)   # (the boards: the edge the leaf shuts with, thick enough to read as solid)
	var n := maxi(3, roundi(lw / 0.14))
	var bw := lw / n
	for pc: Array in _pieces(d):
		var y0: float = pc[0]
		var y1: float = pc[1]
		# the boards (stop side): tongued and grooved, every other one a hair thinner, so each joint shows
		for j in n:
			var thin := 0.0015 if j % 2 == 1 else 0.0
			_lb(st, lf, A0 + j * bw, A0 + (j + 1) * bw, y0, y1, RB + thin, RB + bt - thin, col.darkened(0.035 * (j % 3)).lightened(0.02 * ((j + 1) % 2)))
		# ledges and braces (the swing side); every brace's foot is at the hinge side, so it holds the latch side up
		var led := _ledges(y0, y1)
		for l: Array in led:
			_lb(st, lf, A0 + 0.03, A1 - 0.03, float(l[0]) - float(l[1]) * 0.5, float(l[0]) + float(l[1]) * 0.5, RB + bt - 0.001, RS, col.darkened(0.1), 0.0, ZN)
		for i in led.size() - 1:
			var lo: Array = led[i]
			var hi: Array = led[i + 1]
			var ya := float(lo[0]) + float(lo[1]) * 0.5 - 0.07
			var yb := float(hi[0]) - float(hi[1]) * 0.5 + 0.07
			var ang := 0.0
			var pa := Vector2.ZERO
			var pb := Vector2.ZERO
			for it in 3:
				var sa := sin(ang)
				pa = Vector2(A0 + 0.04 + 0.06 * sa, ya)
				pb = Vector2(A1 - 0.04 - 0.06 * sa, yb)
				ang = atan2(pb.y - pa.y, pb.x - pa.x)
			var m := (pa + pb) * 0.5
			var ln := pa.distance_to(pb)
			_lb(st, lf, m.x - ln * 0.5, m.x + ln * 0.5, m.y - 0.06, m.y + 0.06, RB + bt - 0.001, RS - 0.003, col.darkened(0.14), ang, ZN)


static func _oak(k: Dictionary, d: Dictionary, lf: Dictionary) -> void:
	var st := _st(k, d, "leaf")
	var ir := _st(k, d, "iron")
	var col: Color = d["col"]
	var ic: Color = d["metal"]
	var A0: float = d["A0"]
	var A1: float = d["A1"]
	var RS: float = d["RS"]
	var RB: float = d["RB"]
	var lw: float = d["lw"]
	var lh: float = d["lh"]
	var bt := 0.042
	var n := maxi(3, roundi(lw / 0.16))
	var bw := lw / n
	for j in n:
		var thin := 0.002 if j % 2 == 1 else 0.0
		_lb(st, lf, A0 + j * bw, A0 + (j + 1) * bw, 0.0, lh, RB + thin, RB + bt - thin, col.darkened(0.04 * (j % 3)))
	var m := maxi(6, roundi(lh / 0.2))
	var bh := lh / m
	for j in m:
		var thin := 0.002 if j % 2 == 1 else 0.0
		_lb(st, lf, A0 + 0.003, A1 - 0.003, j * bh, (j + 1) * bh, RB + bt - 0.001, RS - thin, col.darkened(0.06 + 0.03 * (j % 2)))
	# iron bands across the outer face, studded; studs down the boards' joints between them
	var ys := [0.3, lh * 0.5, lh - 0.3]
	for y: float in ys:
		_lb(ir, lf, A0 + 0.01, A1 - 0.01, y - 0.028, y + 0.028, RB - 0.006, RB + 0.001, ic)
		for j in n:
			var a := A0 + (j + 0.5) * bw
			_lb(ir, lf, a - 0.012, a + 0.012, y - 0.012, y + 0.012, RB - 0.011, RB - 0.005, ic.lightened(0.08))
	for j in range(1, n):
		var a := A0 + j * bw
		for q in 6:
			var y: float = lerpf(0.3, lh - 0.3, (q + 0.5) / 6.0)
			_lb(ir, lf, a - 0.01, a + 0.01, y - 0.01, y + 0.01, RB - 0.007, RB + 0.001, ic.lightened(0.05))


# ---- hinges

static func _hinge_heights(d: Dictionary) -> Array:
	var lh: float = d["lh"]
	match d["hinges"]:
		"strap", "heavy":
			if d["style"] == "plank":
				var out := []
				for pc: Array in _pieces(d):
					var led := _ledges(pc[0], pc[1])
					out.append(led[0][0])
					out.append(led[led.size() - 1][0])
				return out
			return [0.3, lh - 0.3] if lh < 1.8 else [0.3, lh * 0.5, lh - 0.3]
	var three: bool = d["exterior"] or lh > 2.15 or int(d.get("n_hinges", 2)) == 3
	if three:
		return [0.25, (0.25 + lh - 0.2) * 0.5, lh - 0.2]
	return [0.25, lh - 0.2]


static func _hinges(k: Dictionary, d: Dictionary, lf: Dictionary) -> void:
	for y: float in _hinge_heights(d):
		if d["hinges"] == "butt":
			_butt(k, d, lf, y)
		else:
			_strap(k, d, lf, y, d["hinges"] == "heavy")


# A butt hinge (Ted, Dec 9, D4: "it lines up right where the colors change from the white of the frame to the colored
# part of the door itself"): the barrel on the axis, which is ON the joint line (in the middle of the 3 mm gap
# between the leaf's hinge edge and the jamb) and just clear of the leaf's swing-side face, two knuckles (leaf and
# jamb) and a pointed finial each end; one flap let into the leaf's edge, the other into the jamb's face, each as wide as a real
# butt's is on a leaf this thick and only 0.3 mm proud, so shut they lie face to face in the gap. Two Phillips screws
# a flap, ~9 mm heads (D4: "too small and weak").
static func _butt(k: Dictionary, d: Dictionary, lf: Dictionary, y: float) -> void:
	var st := _st(k, d, "brass" if (d["metal"] as Color).r > 0.4 else "iron")
	var col: Color = d["metal"]
	var c: float = d["c"]
	var hh := 0.12 if d["exterior"] else 0.11
	var rb := BUTT_R
	var foot: Vector3 = (lf["p"] as Vector3) + Vector3.UP * (y - hh * 0.5)
	# (6 sides: a 7.5 mm barrel stands well within the model standard's 2.5 mm)
	var kc := col.darkened(0.07)
	P.lathe(st, [[0.0, -0.006, col.darkened(0.1)], [rb, -0.001, col], [rb, hh * 0.5, kc], [rb, hh + 0.001, col.darkened(0.1)], [0.0, hh + 0.006]], foot, 6)
	var A0: float = d["A0"]
	var RS: float = d["RS"]
	var fw := clampf(float(d["thick"]) * 0.78, 0.03, 0.055)   # (each flap's width from the leaf's face)
	var y0 := y - hh * 0.5 + 0.002
	var y1 := y + hh * 0.5 - 0.002
	var fa := A0 - 0.0003
	_lb(st, lf, fa, A0 + BUTT_T - 0.0003, y0, y1, RS - fw, -rb * 0.3, col, 0.0, XP)
	# the jamb's flap (it stays put)
	var w: float = d["w"]
	var hs: float = lf["hs"]
	var s: float = d["swing"]
	var xj: float = hs * (w * 0.5 - float(d["jamb"]))
	var pz: float = (lf["pl"] as Vector3).z
	var by: float = d["bottom"]
	var xa := xj - hs * 0.0003
	_fb(st, d, xa, xj + hs * (BUTT_T - 0.0003), by + y0, by + y1, pz - s * rb * 0.3, pz - s * (c + fw), col.darkened(0.05), _toward(hs, XN, XP))
	# screws: two in each flap (the leaf's in its edge, the jamb's in the jamb's face), countersunk low
	var rm := RS - fw * 0.56
	var zj := pz - s * (c + fw * 0.56)
	var al: Vector3 = d["along"]
	for yy: float in [y0 + 0.023, y1 - 0.023]:
		_screw(st, _lp(lf, fa, yy, rm), -(lf["ad"] as Vector3), col, 0.0045, 0.18)
		_screw(st, _dp(d, Vector3(xa, by + yy, zj)), al * -hs, col.darkened(0.05), 0.0045, 0.18)


# A band (strap) hinge on a pintle: the pintle's plate fixed to the frame's (or post's) face, its arm out to the pin
# on the axis; the band's eye round the pin, the band along the leaf's swing-side face (on a ledge), bolted through.
static func _strap(k: Dictionary, d: Dictionary, lf: Dictionary, y: float, heavy: bool) -> void:
	var ir := _st(k, d, "iron")
	var col: Color = d["metal"]
	var c: float = d["c"]
	var s: float = d["swing"]
	var hs: float = lf["hs"]
	var w: float = d["w"]
	var jt: float = d["jamb"]
	var by: float = d["bottom"]
	var pl: Vector3 = lf["pl"]
	var xj := hs * (w * 0.5 - jt)
	var zm: float = d["zfs"]
	var cs: Array = d["casing_in"] if s < 0.0 else d["casing_out"]
	if not cs.is_empty():
		zm += s * float(cs[1])
	var er := c - 0.0005   # (the eye reaches the leaf's face, where the band starts)
	var reach := maxf(0.05, minf(0.075, jt - 0.008)) if jt > 0.03 else 0.06
	# the pintle (fixed)
	_fb(ir, d, xj + hs * 0.004, xj + hs * reach, by + y - 0.085, by + y + 0.02, zm, zm + s * 0.006, col.darkened(0.05))
	for yy: float in [y - 0.072, y + 0.008]:
		_screw(ir, _dp(d, Vector3(xj + hs * (reach * 0.5 + 0.002), by + yy, zm + s * 0.006)), (d["out"] as Vector3) * s, col, 0.005)
	_fb(ir, d, pl.x, xj + hs * reach * 0.6, by + y - 0.052, by + y - 0.024, zm + s * 0.002, pl.z + s * 0.005, col)
	var pin: Vector3 = lf["p"]
	tube(ir, [pin + Vector3.UP * (y - 0.052), pin + Vector3.UP * (y + 0.03)], 0.0055, col.lightened(0.05), 6, true, false)   # (its foot closed; the finial caps its top)
	P.lathe(ir, [[0.0, 0.0, col], [0.0075, 0.0], [0.0, 0.006]], pin + Vector3.UP * (y + 0.03), 6)
	# the band (moves with the leaf)
	var lw: float = d["lw"]
	var RS: float = d["RS"]
	var wide := 0.062 if heavy else 0.042
	var ln := lw * (0.82 if heavy else 0.62)
	P.tube(ir, [pin + Vector3.UP * (y - 0.022), pin + Vector3.UP * (y + 0.022)], er, col, 7)
	_lb(ir, lf, 0.0, ln * 0.7, y - wide * 0.5, y + wide * 0.5, RS - 0.0005, RS + 0.006, col)
	_lb(ir, lf, ln * 0.7 - 0.01, ln, y - wide * 0.36, y + wide * 0.36, RS - 0.0005, RS + 0.0055, col.darkened(0.04))
	var tip := wide * (0.95 if heavy else 0.75)
	_lb(ir, lf, ln - tip * 0.5, ln + tip * 0.5, y - tip * 0.5, y + tip * 0.5, RS - 0.0005, RS + 0.005, col.darkened(0.02), PI * 0.25)
	if heavy:   # (a cross bar near the eye, as a heavy band's T)
		_lb(ir, lf, 0.06, 0.1, y - wide * 1.1, y + wide * 1.1, RS - 0.0005, RS + 0.0058, col)
	for f: float in [0.3, 0.9]:
		var a := ln * f
		_lb(ir, lf, a - 0.008, a + 0.008, y - 0.008, y + 0.008, RS + 0.005, RS + 0.0095, col.lightened(0.12))

# A Phillips screw (Ted, Dec 9, D3: "the groove is both Standard, and it sticks out from the screw-head, even though
# it's supposed to look recessed... we're making the fucker a philips"): a low dome standing out of a face at `at`
# along n, radius r (sized to its plate: ~9 mm across on a hinge), height r * hk, and a cross pressed INTO it: four
# grooves from a point under the dome's top, deepest and darkest in the middle, running out shallow and lighter to
# the rim. Nothing of it stands proud of the head or reaches past it. 16 triangles (the bakery's doors carry 57 of
# them: a fuller recess at 24 took it past its budget). The cross's turn comes from where the screw is, so screws
# don't all line up (as they never do).
static func _screw(st: SurfaceTool, at: Vector3, n: Vector3, col: Color, r := 0.0045, hk := 0.32) -> void:
	var y := n.normalized()
	var x := (Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).cross(y).normalized()
	var z := x.cross(y)
	var h := r * hk
	var t := fposmod(at.x * 731.0 + at.y * 197.0 + at.z * 413.0, PI * 0.5)
	var lit := col.lightened(0.1)
	var rim := col.darkened(0.06)
	var mid := col.darkened(0.3)
	var dim := col.darkened(0.6)
	var deep := col.darkened(0.9)
	var tip := []     # (where each groove runs out, on the rim)
	var side := []    # (the rim between two grooves)
	var corner := []  # (the cross's inner corners, near the top of the dome)
	for j in 4:
		var a := t + TAU * j / 4.0
		var b := a + PI * 0.25
		tip.append(at + (x * cos(a) + z * sin(a)) * r)
		side.append(at + (x * cos(b) + z * sin(b)) * r)
		corner.append(at + (x * cos(b) + z * sin(b)) * r * 0.17 + y * h * 0.97)
	var bottom := at + y * maxf(h * 0.14, 0.00015)
	P.grp(st)
	for j in 4:
		var j1 := (j + 1) % 4
		_tri3(st, tip[j], side[j], corner[j], rim, rim, lit, y)
		_tri3(st, side[j], tip[j1], corner[j], rim, rim, lit, y)
	P.grp(st)
	for j in 4:
		_tri3(st, corner[(j + 3) % 4], tip[j], bottom, dim, mid, deep, y)
		_tri3(st, tip[j], corner[j], bottom, mid, dim, deep, y)
	P.grp0(st)


# A triangle facing `out` with a colour at each corner (CP._tri's winding).
static func _tri3(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color, out: Vector3) -> void:
	if (b - a).cross(c - a).dot(out) > 0.0:
		var t := b
		b = c
		c = t
		var tc := cb
		cb = cc
		cc = tc
	st.set_color(ca)
	st.add_vertex(a)
	st.set_color(cb)
	st.add_vertex(b)
	st.set_color(cc)
	st.add_vertex(c)


# A plate with a real keyhole through it (Ted, Dec 9, D1: "The keyhole is just a rectangular slit"): a round top over
# a slot that flares toward its foot, cut right through a plate `pt` thick standing out of a face, its walls dark and
# its floor black. c: the keyhole's round, on the face; u / v: across and up the plate; n: out of the face. The plate
# runs hw either side of c and from v0 (below c) to v1 (above), its corners cut. About 50 triangles.
static func _keyplate(st: SurfaceTool, c: Vector3, u: Vector3, v: Vector3, n: Vector3, hw: float, v0: float, v1: float, pt: float, col: Color, cut := true) -> void:
	var kr := 0.0045
	var hole := []   # (counter-clockwise in u, v)
	for i in 6:
		var a := deg_to_rad(-60.0 + 60.0 * i)
		hole.append(Vector2(cos(a), sin(a)) * kr)
	hole.append(Vector2(-0.0033, -0.016))
	hole.append(Vector2(0.0033, -0.016))
	var ch := minf(hw * 0.4, 0.006)
	var plate := [Vector2(hw - ch, v0), Vector2(hw, v0 + ch), Vector2(hw, v1 - ch), Vector2(hw - ch, v1),
			Vector2(-hw + ch, v1), Vector2(-hw, v1 - ch), Vector2(-hw, v0 + ch), Vector2(-hw + ch, v0)]
	if not cut:   # (square corners: a backplate)
		plate = [Vector2(hw, v0), Vector2(hw, v1), Vector2(-hw, v1), Vector2(-hw, v0)]
	var o := Vector2(0.0, -0.003)   # (both outlines run once round this point: the keyhole is star-shaped about it)
	var at := func(p: Vector2, k: float) -> Vector3: return c + u * p.x + v * p.y + n * k
	var fl := 0.0003
	# the plate's face: the two outlines zipped together by their angle round o
	var hl := _from_least(hole, o)
	var pl := _from_least(plate, o)
	var ang := func(p: Vector2, wrap: bool) -> float: return fposmod((p - o).angle(), TAU) + (TAU if wrap else 0.0)
	var i := 0
	var j := 0
	var m := hl.size()
	var q := pl.size()
	P.grp(st)
	while i < m or j < q:
		var ni: float = ang.call(hl[(i + 1) % m], i + 1 >= m) if i < m else INF
		var nj: float = ang.call(pl[(j + 1) % q], j + 1 >= q) if j < q else INF
		if ni <= nj:
			CP._tri(st, at.call(pl[j % q], pt), at.call(hl[i % m], pt), at.call(hl[(i + 1) % m], pt), col, n)
			i += 1
		else:
			CP._tri(st, at.call(pl[j % q], pt), at.call(hl[i % m], pt), at.call(pl[(j + 1) % q], pt), col, n)
			j += 1
	# its edge all round
	for e in q:
		var p0: Vector2 = plate[e]
		var p1: Vector2 = plate[(e + 1) % q]
		var ed := p1 - p0
		P.grp(st)
		CP._quad(st, at.call(p0, 0.0), at.call(p1, 0.0), at.call(p1, pt), at.call(p0, pt), col.darkened(0.08), u * ed.y - v * ed.x)
	# the hole: its walls, dark going down, and its floor
	var dim := col.darkened(0.7)
	var deep := Color(0.025, 0.02, 0.015)
	for e in m:
		var p0: Vector2 = hole[e]
		var p1: Vector2 = hole[(e + 1) % m]
		var ed := p1 - p0
		var inward := -u * ed.y + v * ed.x
		P.grp(st)
		_tri3(st, at.call(p0, pt), at.call(p1, pt), at.call(p1, fl), dim, dim, deep, inward)
		_tri3(st, at.call(p0, pt), at.call(p1, fl), at.call(p0, fl), dim, deep, deep, inward)
	P.grp(st)
	for e in m:
		CP._tri(st, at.call(o, fl), at.call(hole[e], fl), at.call(hole[(e + 1) % m], fl), deep, n)
	P.grp0(st)


# An outline turned to start at its point of least angle round o (for zipping two outlines together).
static func _from_least(pts: Array, o: Vector2) -> Array:
	var best := 0
	for i in pts.size():
		if fposmod(((pts[i] as Vector2) - o).angle(), TAU) < fposmod(((pts[best] as Vector2) - o).angle(), TAU):
			best = i
	return pts.slice(best) + pts.slice(0, best)


# The mortise latch in the leaf's edge at the handle's height (Ted, Dec 9, D2: "There is no latch, so this door would
# never stay closed"): the forend let flush into the edge (1 mm in, 0.3 mm proud) with a screw at each end, and the
# latch bolt standing out of it, flat on the swing side (that face holds the door shut), its bevel on the side toward
# the stop (the strike's edge pushes it in as the leaf comes shut), sized to the strike's hole it goes into.
static func _latch_bolt(k: Dictionary, d: Dictionary, lf: Dictionary) -> void:
	var br := _st(k, d, "brass")
	var A1: float = d["A1"]
	var rm := (float(d["RS"]) + float(d["RB"])) * 0.5
	var y := float(d["knob_h"]) - float(d["bottom"])
	var fa := A1 + 0.0003
	_lb(br, lf, A1 - 0.001, fa, y - FOREND[0], y + FOREND[0], rm - FOREND[1], rm + FOREND[1], BRASS.darkened(0.04), 0.0, XN)
	for yy: float in [y - FOREND[0] + 0.015, y + FOREND[0] - 0.015]:
		_screw(br, _lp(lf, fa, yy, rm), lf["ad"], BRASS, 0.0042, 0.18)
	var bh: float = BOLT[0]
	var bt: float = BOLT[1]
	var th: float = BOLT[2]
	# its section across the edge (a out of the edge, r toward the swing side), counter-clockwise
	var sec := [Vector2(fa, rm - bt), Vector2(fa + th * 0.3, rm - bt), Vector2(fa + th, rm + bt * 0.2), Vector2(fa + th, rm + bt), Vector2(fa, rm + bt)]
	var ad: Vector3 = lf["ad"]
	var rd: Vector3 = lf["rd"]
	var bc := BRASS.lightened(0.08)
	for e in 4:
		var p0: Vector2 = sec[e]
		var p1: Vector2 = sec[e + 1]
		var ed := p1 - p0
		P.grp(br)
		CP._quad(br, _lp(lf, p0.x, y - bh, p0.y), _lp(lf, p1.x, y - bh, p1.y), _lp(lf, p1.x, y + bh, p1.y), _lp(lf, p0.x, y + bh, p0.y),
				bc.darkened(0.06 * e), ad * ed.y - rd * ed.x)
	for yy: Array in [[y - bh, Vector3.DOWN], [y + bh, Vector3.UP]]:
		P.grp(br)
		for e in [1, 2, 3]:
			CP._tri(br, _lp(lf, sec[0].x, yy[0], sec[0].y), _lp(lf, sec[e].x, yy[0], sec[e].y), _lp(lf, sec[e + 1].x, yy[0], sec[e + 1].y), bc, yy[1])
	P.grp0(br)


# ---- hardware

static func _hardware(k: Dictionary, d: Dictionary, lf: Dictionary) -> void:
	var A1: float = d["A1"]
	var RS: float = d["RS"]
	var RB: float = d["RB"]
	var y := float(d["knob_h"]) - float(d["bottom"])
	var rd: Vector3 = lf["rd"]
	var pair := int(d["leaves"]) == 2
	match d["hardware"]:
		"knob", "lever":
			var br := _st(k, d, "brass")
			var a := A1 - 0.065
			var ad: Vector3 = lf["ad"]
			var ky := y - 0.085
			for fs: float in [1.0, -1.0]:
				var face := RS if fs > 0.0 else RB
				var at := _lp(lf, a, y, face)
				if d["hardware"] == "knob":
					# (no back to its rose: it lies on the leaf)
					_turned(br, at, rd * fs, [[0.029, -0.001, BRASS], [0.025, 0.008], [0.008, 0.012], [0.008, 0.032],
							[0.026, 0.05], [0.018, 0.069], [0.0, 0.074]], 8)
					if d["exterior"]:   # an escutcheon under it, the keyhole through it
						_keyplate(br, _lp(lf, a, ky, face), ad, Vector3.UP, rd * fs, 0.016, -0.031, 0.02, 0.0025, BRASS.darkened(0.05))
				else:
					# the backplate, the keyhole through it below the lever
					_keyplate(br, _lp(lf, a, ky, face), ad, Vector3.UP, rd * fs, 0.022, -0.04, 0.165, 0.006, BRASS, false)
					for yy: float in [y - 0.113, y + 0.066]:
						_screw(br, _lp(lf, a, yy, face + fs * 0.006), rd * fs, BRASS, 0.0038)
					_turned(br, at + rd * fs * 0.005, rd * fs, [[0.018, 0.0, BRASS], [0.009, 0.014], [0.009, 0.05], [0.0, 0.052]], 6)
					var e := at + rd * fs * 0.05
					tube(br, [e, e - ad * 0.12 + Vector3.UP * -0.008], 0.0095, BRASS, 6)
			if _latches(d) and int(lf["i"]) == 0:
				_latch_bolt(k, d, lf)
		"push":
			var br := _st(k, d, "brass")
			var a := A1 - 0.07
			for fs: float in [1.0, -1.0]:
				var face := RS if fs > 0.0 else RB
				P.bar_handle(br, _lp(lf, a, y - 0.22, face), _lp(lf, a, y + 0.26, face), rd * fs, 0.055, 0.012, BRASS)
				for yy: float in [y - 0.22, y + 0.26]:
					_turned(br, _lp(lf, a, yy, face), rd * fs, [[0.02, 0.0, BRASS], [0.0, 0.008]], 6)
				_lb(br, lf, float(d["A0"]) + 0.02, A1 - 0.02, 0.012, 0.21, face, face + fs * 0.0025, BRASS.darkened(0.04), 0.0, _toward(-fs, ZN, ZP))
				for ka: float in [float(d["A0"]) + 0.04, A1 - 0.04]:
					for kh: float in [0.03, 0.192]:
						_screw(br, _lp(lf, ka, kh, face + fs * 0.0025), rd * fs, BRASS.darkened(0.04), 0.0038)
			if _latches(d):
				_latch_bolt(k, d, lf)
		"latch":
			var ir := _st(k, d, "iron")
			var ic: Color = d["metal"]
			var active := not pair or int(lf["i"]) == 1
			var pcs := _pieces(d)
			var lo: Array = pcs[0]
			if active:
				var yy := clampf(y, float(lo[0]) + 0.3, float(lo[1]) - 0.15)
				# outside: the grip with its cusped plates, the thumb press over it
				var ag := A1 - 0.09
				for e: float in [0.13, -0.13]:
					_lb(ir, lf, ag - 0.018, ag + 0.018, yy + e - 0.045, yy + e + 0.045, RB, RB - 0.005, ic)
				P.tube(ir, [_lp(lf, ag, yy + 0.12, RB - 0.004), _lp(lf, ag, yy + 0.09, RB - 0.042), _lp(lf, ag, yy - 0.09, RB - 0.042), _lp(lf, ag, yy - 0.12, RB - 0.004)], 0.008, ic, 6)
				_lb(ir, lf, ag - 0.008, ag + 0.008, yy + 0.165, yy + 0.18, RB - 0.004, RB - 0.04, ic, 0.0)
				# inside: the bar on its stud, through a staple, its end over the keeper
				var bl := yy + 0.12
				var ap := A1 - 0.3
				_lb(ir, lf, ap - 0.012, ap + 0.012, bl - 0.022, bl + 0.022, RS - 0.0005, RS + 0.005, ic)
				_lb(ir, lf, ap - 0.004, A1 + 0.045 + (MEET if pair else 0.0), bl - 0.008, bl + 0.008, RS + 0.014, RS + 0.021, ic.lightened(0.05))
				_lb(ir, lf, A1 - 0.085, A1 - 0.07, bl - 0.03, bl + 0.03, RS - 0.0005, RS + 0.026, ic)
				_lb(ir, lf, A1 - 0.085, A1 - 0.07, bl + 0.022, bl + 0.03, RS + 0.021, RS + 0.026, ic)
				# and a ring to pull it shut by
				_ring(ir, lf, A1 - 0.16, bl - 0.12, RS, 1.0, 0.04, 0.006, ic)
				if not pair:   # the keeper on the frame's face
					var w: float = d["w"]
					var hs: float = lf["hs"]
					var s: float = d["swing"]
					var xl := -hs * (w * 0.5 - float(d["jamb"]))
					var zf: float = d["zfs"]
					var by: float = d["bottom"]
					_fb(ir, d, xl - hs * 0.02, xl - hs * 0.07, by + bl - 0.05, by + bl - 0.009, zf, zf + s * 0.028, ic)
					_fb(ir, d, xl - hs * 0.02, xl - hs * 0.07, by + bl - 0.009, by + bl + 0.012, zf + s * 0.022, zf + s * 0.028, ic)
			else:
				# the standing leaf: the keeper for the other's bar, near its meeting edge; a cane bolt into the sill
				var bl := clampf(y, float(lo[0]) + 0.3, float(lo[1]) - 0.15) + 0.12
				_lb(ir, lf, A1 - 0.065, A1 - 0.015, bl - 0.05, bl - 0.009, RS - 0.0005, RS + 0.028, ic)
				_lb(ir, lf, A1 - 0.065, A1 - 0.015, bl - 0.009, bl + 0.012, RS + 0.022, RS + 0.028, ic)
				_lb(ir, lf, A1 - 0.09, A1 - 0.075, 0.0, 0.32, RS + 0.004, RS + 0.016, ic)
				for yy: float in [0.08, 0.26]:
					_lb(ir, lf, A1 - 0.1, A1 - 0.065, yy - 0.012, yy + 0.012, RS - 0.0005, RS + 0.018, ic)
			if pcs.size() > 1:   # (the upper half: a ring, and a hook that holds it to the lower)
				var up: Array = pcs[1]
				_ring(ir, lf, A1 - 0.12, float(up[0]) + 0.3, RS, 1.0, 0.035, 0.006, ic)
				_lb(ir, lf, A1 - 0.2, A1 - 0.17, float(up[0]) - 0.06, float(up[0]) + 0.05, RS - 0.0005, RS + 0.008, ic)
		"ring":
			var ir := _st(k, d, "iron")
			for fs: float in [1.0, -1.0]:
				var face := RS if fs > 0.0 else RB - (0.006 if d["style"] == "oak" else 0.0)
				_ring(ir, lf, A1 - 0.1, y, face, fs, 0.07, 0.009, d["metal"])
				# the lock's keyhole below the ring's swing, through an iron plate (Ted, Dec 9, D1: not a slit)
				_keyplate(ir, _lp(lf, A1 - 0.1, y - 0.19, face), lf["ad"], Vector3.UP, (lf["rd"] as Vector3) * fs, 0.02, -0.03, 0.024, 0.005, d["metal"])


# A ring handle hanging from a rose on a face (fs: +1 the swing side, -1 the other).
static func _ring(st: SurfaceTool, lf: Dictionary, a: float, y: float, face: float, fs: float, r: float, tr: float, col: Color) -> void:
	var rd: Vector3 = lf["rd"]
	var ad: Vector3 = lf["ad"]
	var at := _lp(lf, a, y, face)
	_turned(st, at, rd * fs, [[0.0, 0.0, col], [r * 0.45, 0.0], [r * 0.15, 0.012], [0.0, 0.014]], 8)
	var c := at + rd * fs * (tr + 0.004) - Vector3.UP * r
	var pts := []
	for i in 11:
		var t := TAU * i / 10.0 + PI * 0.5
		pts.append(c + ad * cos(t) * r + Vector3.UP * sin(t) * r)
	P.tube(st, pts, tr, col, 5)


# A pair: the astragal on the first leaf's SWING side, reaching over the other leaf's meeting edge (Ted, Dec 7: on
# the stop side it stood in the way of shutting that leaf; this way the second leaf shuts first and the first shuts
# over it), screwed on. So the second leaf is the standing one: its flush bolts are in its meeting edge, and so is
# the strike the first leaf's latch bolt goes into (a plate let flush into the edge round the hole, the stile cut
# round the mortise behind it: _latch_stile).
static func _pair(k: Dictionary, d: Dictionary) -> void:
	var lf: Dictionary = (d["L"] as Array)[0]
	var l2: Dictionary = (d["L"] as Array)[1]
	var st := _st(k, d, "leaf")
	var A1: float = d["A1"]
	var RB: float = d["RB"]
	var RS: float = d["RS"]
	var lh: float = d["lh"]
	var ac := (d["col"] as Color).darkened(0.04)
	var aw: float = ASTRAGAL[0]
	var at: float = ASTRAGAL[1]
	# (on a ledged-and-braced leaf the swing face RS is the ledges' face: the boards stop bt short of it and the
	# ledges stop 3 cm short of the edge, so an astragal at RS floated beside the leaf, a long strip in the air:
	# Ted, Dec 10. There it lies on the boards.)
	var rs := RS
	if d["style"] == "plank":
		rs = RB + maxf(0.032, float(d["thick"]) * 0.55)
	_lb(st, lf, A1 - 0.016, A1 + MEET + aw, 0.0, lh, rs - 0.0005, rs + at, ac, 0.0)
	_lb(st, lf, A1 + MEET + aw - 0.005, A1 + MEET + aw, 0.0, lh, rs + at, rs + at + 0.003, ac.darkened(0.03), 0.0, ZN)   # (its rounded nosing)
	var sc := _st(k, d, "brass" if (d["metal"] as Color).r > 0.4 else "iron")
	var n := maxi(3, int(lh / 0.85))
	for i in n:
		_screw(sc, _lp(lf, A1 - 0.007, 0.12 + (lh - 0.24) * i / (n - 1), rs + at), lf["rd"], d["metal"])
	if d["hardware"] == "latch":
		return
	var br := _st(k, d, "brass")
	var fa := A1 + 0.0003
	for yy: Array in [[0.04, 0.24], [lh - 0.24, lh - 0.04]]:
		_lb(br, l2, A1 - 0.001, fa, yy[0], yy[1], RB + 0.012, RS - 0.012, BRASS, 0.0, XN)
	var hole := _leaf_strike(d, l2)
	if hole.is_empty():
		return
	var y := float(d["knob_h"]) - float(d["bottom"])
	var rm := (RS + RB) * 0.5
	var r0 := rm - FOREND[1] - 0.001
	var r1 := rm + FOREND[1] + 0.001
	_lb(br, l2, A1 - 0.001, fa, y - STRIKE_H, hole[0], r0, r1, BRASS, 0.0, XN)
	_lb(br, l2, A1 - 0.001, fa, hole[1], y + STRIKE_H, r0, r1, BRASS, 0.0, XN)
	_lb(br, l2, A1 - 0.001, fa, hole[0], hole[1], r0, hole[2], BRASS, 0.0, XN | YN | YP)
	_lb(br, l2, A1 - 0.001, fa, hole[0], hole[1], hole[3], r1, BRASS, 0.0, XN | YN | YP)
	for yy: float in [y - STRIKE_H + 0.014, y + STRIKE_H - 0.014]:
		_screw(br, _lp(l2, fa, yy, rm), l2["ad"], BRASS, 0.0042, 0.18)
