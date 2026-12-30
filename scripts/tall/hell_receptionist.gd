# Karen, Hell's receptionist (Ted, Dec 10: renamed from "Hell's Receptionist"; the Pearly-gates bouncer / Hell's receptionist pair's demon; concepts in
# tools/previews/concepts/bouncer/recep_*.png, mood only). The bored, unflappable front-desk demon of the underworld:
# goofy office comedy, not scary. She has seen every soul's excuse twice and filed both.
#   - head (hell_receptionist_head.gd): warm demon-red skin, heavy-lidded amber eyes, one brow cocked, a deadpan
#     half-smile in berry lipstick; black hair up in a tidy coiled bun with a pencil stuck through it; cat-eye glasses
#     on a gold chain; a slim headset, its mic at the corner of her mouth and a little red "on call" light blinking;
#   - a cropped wine-red cardigan (knit, ribbed bands, pearl buttons done up below the bust) over a cream blouse with a
#     round Peter Pan collar; a red lanyard round her neck with her staff ID badge (her own tiny horned portrait);
#   - a high-waisted charcoal pencil skirt with pinstripes to the knee (it shortens her stride: gown_modifier.gd),
#     sheer black tights seamed up the back, oxblood pumps with little bows;
#   - in her left hand a clipboard of forms, a big red DENIED stamped across the top one; in her right fist a big
#     rubber stamp, held like a gavel, its red face (the same word, backwards) ready;
#   - a thin pointed tail with a spade tip, swishing lazily behind her and streaming back when she runs (its own
#     bones: Sway);
#   - crown (crown()): her own small curved red horns, growing up through her hair (horns_receptionist);
#   - wings (wings()): small bat wings (demon_wings.gd's bones and membrane, scaled down) in her wine and red.
# Her figure is tall_figure.gd's (F): everything on the body is placed with F's surface helpers and skinned by F.rule;
# the skirt by its own rule (skirt_weights below). Model space at rest (tall_kit.gd: KayKit units, +Z her front, +X her
# left, the T-pose), skinned by K's Bag. One shader paints the body from each vertex's rest position and part id.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const H = preload("res://scripts/tall/hell_receptionist_head.gd")
const DemonWings = preload("res://scripts/demon_wings.gd")
const NAME := "HellReceptionist"
const LABEL := "Karen"
const ROLE := "demon"
const CROWN := "horns_receptionist"
const CROWN_LABEL := "Karen's horns"

# Her crouch (TallRig.crouch): a prim little dip (the pencil skirt allows no more): the thighs come forward only 26
# degrees, the hips sinking as far as the bent legs shorten, feet flat.
const CROUCH := {
	"bends": {
		"upperleg.l": [Vector3.RIGHT, -26.0], "upperleg.r": [Vector3.RIGHT, -26.0],
		"lowerleg.l": [Vector3.RIGHT, 54.0], "lowerleg.r": [Vector3.RIGHT, 54.0],
		"foot.l": [Vector3.RIGHT, -28.0], "foot.r": [Vector3.RIGHT, -28.0],
		"spine": [Vector3.RIGHT, 12.0], "chest": [Vector3.RIGHT, 6.0], "head": [Vector3.RIGHT, -12.0],
	},
	"drop": 0.105,
}

# How much of the animations' leg swing she keeps (the pencil skirt: quick, short steps), standing and crouched.
const LEG_SWING := {
	"keep": {"upperleg.l": 0.62, "upperleg.r": 0.62, "lowerleg.l": 0.72, "lowerleg.r": 0.72},
	"crouched": {"upperleg.l": 0.4, "upperleg.r": 0.4, "lowerleg.l": 0.55, "lowerleg.r": 0.55},
}

# Colours as seen (the shaders turn them linear). Her skin is her head's (H.PALETTE).
const PALETTE := {
	"skin": "#b86f78",
	"knit": "#94365a", "knit_dark": "#5c1a34", "knit_light": "#c25a82",
	"blouse": "#f1e8d6", "blouse_shade": "#c9bba3", "pearl": "#f6efe6",
	"lanyard": "#c0182c", "card": "#f8f6f0", "card_red": "#c41a2e", "ink": "#d0142a",
	"skirt": "#3e3c46", "pin": "#77737f",
	"tights": "#120d12", "shoe": "#6a1020", "shoe_hi": "#d86070",
	"board": "#8a5a32", "metal": "#c8ccd4", "paper": "#f7f4ec", "rule": "#9fb6cf",
	"wood": "#6a3a1e", "rubber": "#1e1a1c",
	"hair": "#2b1f2e",
}

# Part ids (CUSTOM0.w)
const P_SKIN := 0.0
const P_TOP := 1.0        # the torso: cardigan, the blouse in its opening and below its hem, skin above the collar
const P_SLEEVE := 2.0     # the arms: knit sleeves, skin past the cuff
const P_RIB := 3.0        # ribbed knit bands: COLOR.a 1 the button band, 0.8 the waist band, 0.6 a cuff
const P_COLLAR := 4.0     # the blouse's collar
const P_PEARL := 5.0      # buttons
const P_LANYARD := 6.0
const P_BADGE := 7.0      # COLOR.a 1 the card (UV across it), 0.5 the clip
const P_SKIRT := 8.0      # COLOR.a 1 outside, 0.4 the hem's turn-up
const P_TIGHTS := 9.0     # UV.x round the leg (0.5 its back: the seam)
const P_SHOE := 10.0      # COLOR.a 1 the pump, 0.6 the heel, 0.3 a bow
const P_TAIL := 11.0      # UV2.x along it (0 root .. 1 the spade's point)
const P_BOARD := 12.0     # COLOR.a 1 the board, 0.6 the clip, 0.3 a sheet (UV across it), 0.2 the sheet under it
const P_STAMP := 13.0     # COLOR.a 1 the wood, 0.8 the knob, 0.5 the mount, 0.2 the rubber face (UV across it)

static var _cache := {}


# ================================================================ the pieces Characters asks for

static func _figure() -> void:
	F.use_cup(F.CUP_C)
	F.use_open(-1.0)


static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var tail := Sway.ensure_bones(sk)   # (before the first K.put makes the skin)
	_figure()
	_add(sk, slot, role, skin_hex, tail)
	F.use_cup(F.CUP_C)
	F.use_open(-1.0)


static func _add(sk: Skeleton3D, slot: String, role: String, skin_hex: String, tail: bool) -> void:
	var skin := skin_hex if skin_hex != "" else str(PALETTE["skin"])
	match slot:
		"head":
			var pal := {}
			if skin_hex != "":
				pal["skin"] = skin_hex
			H.add(sk, role, pal)
		"upper":
			K.put(sk, "Recep_Body", _body_mesh(), material(skin, false))
			K.put(sk, "Recep_Trims", _trims_mesh(), material(skin, true))
			K.hang(sk, "hand.l", "Clipboard", _clipboard_mesh(), material(skin, true))
			K.hang(sk, "hand.r", "Stamp", _stamp_mesh(), material(skin, false))
		"lower":
			K.put(sk, "Recep_Skirt", _skirt_mesh(), material(skin, true))
			K.put(sk, "Recep_Legs", _legs_mesh(), material(skin, false))
			K.put(sk, "Recep_Tail", Sway.remapped(_tail_mesh(), sk, tail), material(skin, false))
			if tail and sk.get_node_or_null("ReceptionistSway") == null:
				var s := Sway.new()
				s.name = "ReceptionistSway"
				sk.add_child(s)
			# (the pencil skirt shortens her stride: scripts/tall/gown_modifier.gd, before the rig's crouch)
			var swing: SkeletonModifier3D = load("res://scripts/tall/gown_modifier.gd").new()
			swing.name = "SkirtStride"
			swing.keep = LEG_SWING["keep"]
			swing.crouched = LEG_SWING["crouched"]
			sk.add_child(swing)


static func hull() -> PackedVector3Array:
	return H.hull()


# ================================================================ the body: torso, sleeves, hands

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(F.rule())
	# the torso, one piece: the figure's fitted-cloth surface; the shader paints the cardigan, the blouse in its opening
	# and the skin above the collar
	b.paint(Color(1, 1, 1), P_TOP)
	F.torso(b, 56, 1.0, 0.0, 1.22)   # (from inside the skirt up: nothing below to push through it)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1), P_SLEEVE)
		F.arm(b, side, P_TOP)
		b.group()
		b.paint(Color(1, 1, 1), P_SKIN)
		if side < 0.0:
			_fist(b, side)
		else:
			F.hand(b, side)
	_cache["body"] = F.true_normals(b, b.commit(), true)
	return _cache["body"]


# Her right hand closed round the stamp's handle (F.hand's palm; the fingers wrapped round HANDLE, the thumb over it).
static func _handle_c(side: float) -> Vector3:
	return Vector3(1.09 * side, F.ARM_Y - 0.03, K.curve(F.ARM_ZS, 1.0) + 0.004)


const HANDLE_R := 0.0105


static func _fist(b, side: float) -> void:
	var z0 := K.curve(F.ARM_ZS, 1.0) + 0.004
	var rings := []
	for i in 7:
		var t := float(i) / 6.0
		var x := lerpf(0.972, 1.088, t)
		var hw := lerpf(0.033, 0.037, smoothstep(0.0, 0.5, t))
		var hh := lerpf(0.0245, 0.016, smoothstep(0.0, 0.7, t))
		var ring := []
		for j in 14:
			var a := TAU * j / 14.0
			ring.append(Vector3(x * side, F.ARM_Y + sin(a) * hh - 0.002 - 0.006 * smoothstep(0.6, 1.0, t), z0 + cos(a) * hw))
		rings.append(ring)
	b.tube(rings, true)
	var hc := _handle_c(side)
	for f in 4:
		var z := z0 + lerpf(0.025, -0.024, f / 3.0)
		var r := 0.0088 if f < 3 else 0.0078
		var rf := HANDLE_R + r * 0.95
		var pts := [Vector3(1.066 * side, F.ARM_Y - 0.004, z)]
		for a: float in [20.0, 70.0, 120.0, 170.0, 215.0]:
			var ar := deg_to_rad(a)
			pts.append(Vector3(hc.x + sin(ar) * rf * side, hc.y + cos(ar) * rf, z))
		var path := K.spline(pts, 15)
		b.round_tube(path, Vector3.FORWARD, 8, func(t: float) -> float: return r * (1.0 - 0.22 * t) * sqrt(maxf(1.0 - pow(smoothstep(0.85, 1.0, t), 2.0) * 0.85, 0.0)))
	# the thumb: from the heel of the hand over the front of the handle, its tip on the index finger
	var thumb := K.spline([Vector3(0.99 * side, F.ARM_Y - 0.008, z0 + 0.03), Vector3(1.04 * side, F.ARM_Y - 0.014, z0 + 0.046),
			Vector3(1.08 * side, F.ARM_Y - 0.022, z0 + 0.044), Vector3(1.1 * side, F.ARM_Y - 0.03, z0 + 0.036)], 10)
	b.round_tube(thumb, Vector3.UP, 8, func(t: float) -> float: return 0.0105 * (1.0 - 0.28 * t) * sqrt(maxf(1.0 - pow(smoothstep(0.85, 1.0, t), 2.0) * 0.85, 0.0)))


# ================================================================ the trims: knit bands, collar, buttons, lanyard, badge

# The cardigan's opening down her front: its half width at height y (the shader's `open_x` is the same), from the
# sides of her neck down to a V just under her bust, where it buttons.
const V_Y := 1.53
const V_TOP := Vector2(0.064, 1.9)
const HEM_Y := 1.405        # the waist band's middle (her natural waist)
const HEM_H := 0.024        # its half height
const CUFF_X := 0.928       # where a sleeve's cuff begins (out from her middle)


static func open_x(y: float) -> float:
	return V_TOP.x * pow(clampf((y - V_Y) / (V_TOP.y - V_Y), 0.0, 1.0), 0.85)


static func _trims_mesh() -> ArrayMesh:
	if _cache.has("trims"):
		return _cache["trims"]
	var b := K.Bag.new()
	b.use(F.rule())
	_button_bands(b)
	_waist_band(b)
	for side: float in [-1.0, 1.0]:
		_cuff(b, side)
	_buttons(b)
	_collar(b)
	_lanyard(b)
	_badge(b)
	_cache["trims"] = b.commit()
	return _cache["trims"]


# A band lying on her front along a line: rows along `pts` (points ON the fitted surface), `w` wide across them (in x),
# `d` out from the surface, rounded over its edges.
static func _strip(b, ys: Array, xs: Array, w: float, d: float, across := 7) -> void:
	var rows := []
	var uvs := []
	for i in ys.size():
		var row := []
		var uvr := []
		for j in across:
			var v := -1.0 + 2.0 * j / (across - 1)
			var lift := d * sqrt(maxf(1.0 - pow(absf(v), 4.0), 0.0)) + 0.0012
			row.append(F.torso_front(float(ys[i]), float(xs[i]) + v * w * 0.5, lift, 1.0))
			uvr.append(Vector2(v, float(ys[i])))
		rows.append(row)
		uvs.append(uvr)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.2), false, uvs)


static func _button_bands(b) -> void:
	# each front's band along its edge from the side of her neck down to the V, then (the left front's, over the
	# right's) down her middle to the waist band
	b.paint(Color(1, 1, 1, 1.0), P_RIB)
	var w := 0.017
	for side: float in [-1.0, 1.0]:
		b.group()
		var ys := []
		var xs := []
		var n := 30
		for i in n + 1:
			var y := lerpf(V_TOP.y - 0.004, V_Y - 0.005, float(i) / n)
			ys.append(y)
			# (the band's middle half its width outside the opening: on the cardigan)
			xs.append(side * (open_x(y) + w * 0.42 * clampf((y - V_Y) / 0.03, 0.0, 1.0)))
		if side > 0.0:
			for i in range(1, 9):
				var y := lerpf(V_Y - 0.005, HEM_Y + HEM_H - 0.004, float(i) / 8.0)
				ys.append(y)
				xs.append(0.0)
		_strip(b, ys, xs, w, 0.0034)


static func _waist_band(b) -> void:
	b.group()
	b.paint(Color(1, 1, 1, 0.8), P_RIB)
	var rings := []
	var segs := 72
	for e in [[-HEM_H - 0.002, 0.003], [-HEM_H, 0.0072], [-HEM_H + 0.006, 0.0082], [HEM_H - 0.006, 0.0078], [HEM_H, 0.0068], [HEM_H + 0.002, 0.003]]:
		rings.append(F.torso_ring(HEM_Y + float(e[0]), segs, float(e[1]), 1.0))
	b.tube(rings, false)


static func _cuff(b, side: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1, 0.6), P_RIB)
	var rings := []
	var n := 22
	for e in [[CUFF_X - 0.004, 0.0015], [CUFF_X, 0.0052], [CUFF_X + 0.008, 0.006], [0.958, 0.0056], [0.966, 0.0042], [0.968, 0.001]]:
		var ring := []
		for j in n:
			ring.append(F.arm_point(side, float(e[0]), TAU * j / n, float(e[1])))
		rings.append(ring)
	b.tube(rings, false)


# Little pearl buttons down the band below the V (on the left front, over her middle).
const BUTTON_YS := [1.51, 1.474, 1.438]


static func _buttons(b) -> void:
	b.paint(Color(1, 1, 1, 1), P_PEARL)
	for y: float in BUTTON_YS:
		b.group()
		var c := F.torso_front(y, 0.0, 0.0072, 1.0)
		var n := F.torso_normal(y, F.front_a(y, 0.0), 1.0)
		b.blob(c, 5, 10, func(d: Vector3) -> Vector3:
			var r := 0.0058
			return Vector3(d.x * r, d.y * r, d.z * r) + n * (d.dot(n) * -0.0024))


# The blouse's round Peter Pan collar: two flaps lying out over her collarbones and the cardigan's neckline from the
# back of her neck round to her front, where they meet with rounded ends. Each column walks down the fitted surface
# from the neckline (so the flap is as wide over the sloping shoulder as on her chest).
const COLLAR_TOP := 1.917   # (up her neck's base: snug round it)


static func _surf_walk(th: float, y0: float, dist: float, d: float, n: int) -> Array:
	var out := []
	var y := y0
	var p := F.torso_th(y, th, d, 1.0)
	var acc := 0.0
	var want := 0.0
	var k := 0
	out.append(p)
	while k < n:
		var y2 := y - 0.0008
		var p2 := F.torso_th(y2, th, d, 1.0)
		var seg := p.distance_to(p2)
		while k < n and acc + seg >= dist * float(k + 1) / n:
			var t := (dist * float(k + 1) / n - acc) / maxf(seg, 1e-6)
			out.append(p.lerp(p2, t))
			k += 1
		acc += seg
		y = y2
		p = p2
		if y < 1.6:
			break
	while out.size() < n + 1:
		out.append(out[out.size() - 1])
	return out


static func _collar(b) -> void:
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_COLLAR)
		var cols := 26
		var rows_n := 7
		var grid := []
		for i in rows_n + 1:
			grid.append([])
		var edge := []
		for j in cols + 1:
			var u := float(j) / cols          # 0 at her back's middle .. 1 at her front
			var th := side * lerpf(PI - 0.02, 0.06, u)
			# its width down the surface: broad at the front, where the end rounds off
			var wd := lerpf(0.044, 0.058, smoothstep(0.2, 0.85, u))
			var end := smoothstep(0.82, 1.0, u)
			wd *= sqrt(maxf(1.0 - end * end * 0.92, 0.0))
			var ytop := COLLAR_TOP + 0.006 * (1.0 - smoothstep(0.0, 0.6, u)) - 0.003 * end
			var col := _surf_walk(th, ytop, maxf(wd, 0.004), 0.0, rows_n)
			for i in rows_n + 1:
				var t := float(i) / rows_n
				var p: Vector3 = col[i]
				var nn := F.torso_normal(p.y, atan2((p.z - K.curve(F._col(F.TORSO, 3), p.y)) / K.curve(F._col(F.TORSO, 2), p.y), p.x / K.curve(F._col(F.TORSO, 1), p.y)), 1.0)
				grid[i].append(p + nn * (0.0048 + 0.0026 * smoothstep(0.0, 0.4, t) + 0.0016 * t))   # (clear of the crease where her neck meets her shoulders)
			edge.append(grid[rows_n][j])
		b.grid(grid, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.05), false)
		# its rolled outer edge
		b.group()
		b.paint(Color(1, 1, 1, 0.9), P_COLLAR)
		b.round_tube(edge, Vector3.UP, 6, func(_t: float) -> float: return 0.0021, true)


# The lanyard: a red ribbon round the back of her neck under the collar, coming out from under its front ends and
# running down to a clip at the top of her badge between her breasts.
const CLIP_Y := 1.592


static func _lanyard(b) -> void:
	b.paint(Color(1, 1, 1, 1), P_LANYARD)
	for side: float in [-1.0, 1.0]:
		b.group()
		var pts := []
		# out from under the collar's front (round the back of her neck it's hidden under it), then down her front
		# (two points down the middle of the collar's band, where it surely lies over them)
		for k in 2:
			var th := side * lerpf(0.5, 0.42, float(k))
			var col := _surf_walk(th, COLLAR_TOP, 0.048, 0.0016, 6)
			pts.append(col[3 + k])
		var top := F.torso_front(1.858, open_x(1.858) * 0.5 * side, 0.0036, 1.0)
		pts.append(top)
		for k in range(1, 9):
			var t := float(k) / 8.0
			var y := lerpf(1.858, CLIP_Y + 0.008, t)
			var x := maxf(open_x(y) * 0.5, 0.006) * side   # (inside the opening: on her blouse, clear of the bands)
			pts.append(F.torso_front(y, x, 0.0036 + 0.004 * smoothstep(0.6, 1.0, t), 1.0))
		var path := K.spline(pts, (pts.size() - 1) * 4)
		var cnt := path.size()
		var rows := []
		var uvs := []
		var acc := 0.0
		for i in cnt:
			var p: Vector3 = path[i]
			var tg: Vector3 = ((path[mini(i + 1, cnt - 1)] as Vector3) - (path[maxi(i - 1, 0)] as Vector3)).normalized()
			# (flat on her where it comes from under the collar, on the slope of her shoulders)
			var out := F.torso_normal(p.y, F.front_a(p.y, p.x), 1.0)
			if p.y < 1.86:
				out = Vector3(0, 0, 1).lerp(out, 0.3).normalized()
			var acr := tg.cross(out).normalized()
			if i > 0:
				acc += p.distance_to(path[i - 1])
			var row := []
			var uvr := []
			for j in 4:
				var v := -1.0 + 2.0 * j / 3.0
				row.append(p + acr * v * 0.0068 + out * 0.0008 * (1.0 - v * v))
				uvr.append(Vector2(v, acc))
			rows.append(row)
			uvs.append(uvr)
		b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.12), false, uvs)


# The badge: a white card hanging straight from the clip (a little crooked: she can't be bothered), clear of her front.
const CARD := Vector2(0.05, 0.066)
const CARD_TILT := -0.1


static func _card_frame() -> Array:
	var clip := F.torso_front(CLIP_Y, 0.0, 0.0, 1.0)
	var down := Vector3(sin(CARD_TILT), -cos(CARD_TILT), 0.0)
	var across := Vector3(cos(CARD_TILT), sin(CARD_TILT), 0.0)
	# (its face forward of every point of her front behind it)
	var z := -INF
	for i in 7:
		for j in 7:
			var p := clip + down * (0.008 + CARD.y * i / 6.0) + across * CARD.x * (j / 6.0 - 0.5)
			var s := F.torso_front(p.y, p.x, 0.0, 1.0)
			z = maxf(z, s.z)
	z = maxf(z, F.torso_front(V_Y, 0.0, 0.009, 1.0).z)
	return [Vector3(clip.x, clip.y, z + 0.0065), down, across]


static func _badge(b) -> void:
	var fr := _card_frame()
	var top: Vector3 = fr[0]
	var down: Vector3 = fr[1]
	var across: Vector3 = fr[2]
	var fwd := Vector3(0, 0, 1)
	# the card: a rounded rectangle, a little thickness
	b.group()
	b.paint(Color(1, 1, 1, 1), P_BADGE)
	var outline := []
	var rr := 0.005
	for k in 4:
		var cx := (CARD.x * 0.5 - rr) * (1.0 if k == 0 or k == 3 else -1.0)
		var cy := (CARD.y * 0.5 - rr) * (1.0 if k < 2 else -1.0)
		for m in 5:
			var a := PI * 0.5 * k + PI * 0.5 * m / 4.0
			outline.append(Vector2(cx + cos(a) * rr, cy + sin(a) * rr))
	var cen := top + down * (0.009 + CARD.y * 0.5)
	var tris := Geometry2D.triangulate_polygon(PackedVector2Array(outline))
	var front_ids := []
	var back_ids := []
	for q: Vector2 in outline:
		var p := cen + across * q.x - down * q.y
		front_ids.append(b.add(p + fwd * 0.0012, Vector2(q.x / CARD.x + 0.5, q.y / CARD.y + 0.5)))
	for q: Vector2 in outline:
		var p := cen + across * q.x - down * q.y
		back_ids.append(b.add(p - fwd * 0.0012, Vector2(-1.0, -1.0)))
	for t in tris.size() / 3:
		b.tri(front_ids[tris[t * 3]], front_ids[tris[t * 3 + 1]], front_ids[tris[t * 3 + 2]], fwd)
		b.tri(back_ids[tris[t * 3]], back_ids[tris[t * 3 + 1]], back_ids[tris[t * 3 + 2]], -fwd)
	b.group()
	for i in outline.size():
		var i2 := (i + 1) % outline.size()
		var o: Vector3 = (b.v[front_ids[i]] + b.v[front_ids[i2]]) * 0.5 - cen
		b.tri(b.add(b.v[front_ids[i]], Vector2(-1, -1)), b.add(b.v[front_ids[i2]], Vector2(-1, -1)), b.add(b.v[back_ids[i2]], Vector2(-1, -1)), o)
		b.tri(b.add(b.v[front_ids[i]], Vector2(-1, -1)), b.add(b.v[back_ids[i2]], Vector2(-1, -1)), b.add(b.v[back_ids[i]], Vector2(-1, -1)), o)
	# the clip: a little metal tab from the lanyard's end into the top of the card
	b.group()
	b.paint(Color(1, 1, 1, 0.5), P_BADGE)
	var c0 := F.torso_front(CLIP_Y + 0.004, 0.0, 0.0085, 1.0)
	var c1 := top + down * 0.012 + fwd * 0.0022
	var cl := K.spline([c0, c0.lerp(c1, 0.5) + fwd * 0.002, c1], 8)
	b.sweep(cl, Vector3.FORWARD, 6, func(i: int, j: int) -> Vector2:
		var an := TAU * j / 6.0
		return Vector2(cos(an) * 0.0055, sin(an) * 0.0014), true)


# ================================================================ the skirt: a high-waisted pencil skirt to the knee

const SKIRT_TOP := HEM_Y + HEM_H - 0.006   # (its top under the cardigan's waist band)
const SKIRT_HEM := 0.652
const FIT_TO := 1.16                        # fitted to her own shape above this; round both thighs below
const SKIRT_EASE := [[0.64, 0.016], [0.8, 0.016], [1.0, 0.014], [1.12, 0.009], [1.25, 0.0055], [1.45, 0.004]]


# The thighs' (and the seat's) outline at height y round a centre at z = 0 (Vector2(x, z) points, convex): the skirt
# below the hips wraps all of it, straight across between the legs.
static func _hull_ring(y: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for side: float in [-1.0, 1.0]:
		for j in 24:
			var p := F.leg_point(side, y, TAU * j / 24.0, 0.0)
			pts.append(Vector2(p.x, p.z))
	if y > F.CROTCH_Y + 0.005:
		for a: float in F.torso_as(48):
			var p := F.torso_point(y, a, 1.0)
			pts.append(Vector2(p.x, p.z))
	return Geometry2D.convex_hull(pts)


# The hull's distance from (0, zc) the way th points (th from her front toward her left).
static func _hull_r(hullp: PackedVector2Array, th: float, zc: float) -> float:
	var o := Vector2(0.0, zc)
	var u := Vector2(sin(th), cos(th))
	var best := 0.0
	for i in hullp.size() - 1:
		var a := hullp[i] - o
		var e := hullp[i + 1] - hullp[i]
		var den := u.x * e.y - u.y * e.x
		if absf(den) < 1e-9:
			continue
		var t := (a.x * e.y - a.y * e.x) / den
		var s := (a.x * u.y - a.y * u.x) / den
		if t > 0.0 and s >= -1e-6 and s <= 1.0 + 1e-6:
			best = maxf(best, t)
	return best


static func _skirt_zc(y: float) -> float:
	return lerpf(-0.012, F.KNEE.z * 0.6, smoothstep(1.1, 0.65, y))


static func _skirt_pt(y: float, th: float, hullp: PackedVector2Array) -> Vector3:
	var ease := K.curve(SKIRT_EASE, y)
	var fit := F.torso_th(maxf(y, F.HIP_Y - 0.02), th, ease, 1.0)
	fit.y = y
	if y >= FIT_TO:
		return fit
	var zc := _skirt_zc(y)
	var r := _hull_r(hullp, th, zc) + ease
	var low := Vector3(sin(th) * r, y, zc + cos(th) * r)
	var k := smoothstep(FIT_TO, FIT_TO - 0.12, y)
	return fit.lerp(low, k)


static func _skirt_mesh() -> ArrayMesh:
	if _cache.has("skirt"):
		return _cache["skirt"]
	var b := K.Bag.new()
	b.use(skirt_weights)
	var m := 96
	var ys := []
	var n_top := 14
	for i in n_top:
		ys.append(lerpf(SKIRT_TOP, FIT_TO, float(i) / n_top))
	var n_low := 30
	for i in n_low + 1:
		ys.append(lerpf(FIT_TO, SKIRT_HEM, float(i) / n_low))
	var rings := []
	for y: float in ys:
		var hp := _hull_ring(y)
		var ring := []
		for j in m:
			ring.append(_skirt_pt(y, TAU * j / m, hp))
		rings.append(ring)
	b.paint(Color(1, 1, 1, 1), P_SKIRT)
	b.tube(rings, false)
	# the hem turned up inside (so its edge has a thickness), painted as the lining
	b.group()
	b.paint(Color(1, 1, 1, 0.4), P_SKIRT)
	var last: Array = rings[rings.size() - 1]
	var tr := [last]
	for e in [[0.003, 0.0035], [0.03, 0.0048]]:
		var ring := []
		var hp := _hull_ring(SKIRT_HEM + float(e[0]))
		for j in m:
			var p: Vector3 = last[j]
			var zc := _skirt_zc(SKIRT_HEM)
			var dirv := Vector3(p.x, 0.0, p.z - zc).normalized()
			ring.append(Vector3(p.x, SKIRT_HEM + float(e[0]), p.z) - dirv * float(e[1]))
		tr.append(ring)
	b.tube(tr, false)
	_cache["skirt"] = b.commit()
	return _cache["skirt"]


# The skirt's skin weights: her trunk's at the waist, easing onto the nearer thigh below the hips (most of it by the
# hem, so a pencil skirt goes where the thighs go; between them it blends across her middle), less behind the seat.
static func skirt_weights(p: Vector3) -> Dictionary:
	var t := lerpf(0.92, 1.0, smoothstep(0.86, 0.7, p.y)) * smoothstep(1.17, 0.82, p.y)
	t = maxf(t, 0.33 * smoothstep(1.2, 1.08, p.y))
	t *= 1.0 - 0.4 * smoothstep(-0.05, -0.13, p.z) * smoothstep(0.9, 1.08, p.y)
	var s := smoothstep(-0.085, 0.085, p.x)
	var out := {}
	if t > 0.0:
		if s > 0.0:
			out["upperleg.l"] = t * s
		if s < 1.0:
			out["upperleg.r"] = t * (1.0 - s)
	var hips := smoothstep(1.33, 1.2, p.y)
	var chest := smoothstep(1.5, 1.64, p.y)
	var spine := maxf(1.0 - hips - chest, 0.0)
	for k in [["hips", hips], ["spine", spine], ["chest", chest]]:
		if k[1] > 0.0:
			out[k[0]] = float(k[1]) * (1.0 - t)
	return F._top4(out)


# ================================================================ legs and shoes

static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(F.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1), P_TIGHTS)
		# (slimmed well inside the skirt and ending under it: nothing of her thighs to push through it as she runs
		# and crouches, and no end to show below the hem)
		var rings := []
		for y: float in F.leg_ys(SKIRT_HEM + 0.2, F.LEG_BOT):
			var d := -0.018 * smoothstep(SKIRT_HEM + 0.03, SKIRT_HEM + 0.15, y)
			var ring := []
			for j in 20:
				ring.append(F.leg_point(side, y, TAU * j / 20.0, d))
			rings.append(ring)
		b.tube(rings, true)
		b.group()
		b.paint(Color(1, 1, 1, 1.0), P_SHOE)
		F.foot(b, side, 0.0032)
		_heel(b, side)
		_bow(b, side)
	_cache["legs"] = b.commit()
	return _cache["legs"]


# A low block heel under the back of the pump: a tapered block from the sole down to the floor.
static func _heel(b, side: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1, 0.6), P_SHOE)
	var x := F.HIP_X * side
	var rings := []
	for e in [[0.022, 0.024, 0.03, -0.068], [0.014, 0.021, 0.026, -0.072], [0.0, 0.017, 0.02, -0.076]]:
		var ring := []
		for j in 12:
			var a := TAU * j / 12.0
			ring.append(Vector3(x + cos(a) * float(e[1]), float(e[0]), float(e[3]) + sin(a) * float(e[2])))
		rings.append(ring)
	b.tube(rings, true)


# A little bow on each toe (whimsy: she has standards).
static func _bow(b, side: float) -> void:
	var c := Vector3(F.HIP_X * side, 0.06, 0.09)
	b.paint(Color(1, 1, 1, 0.3), P_SHOE)
	for s: float in [-1.0, 1.0]:
		b.group()
		var loop := K.spline([c, c + Vector3(0.012 * s, 0.004, 0.004), c + Vector3(0.019 * s, -0.001, 0.0), c + Vector3(0.012 * s, -0.006, -0.004), c], 14)
		b.round_tube(loop, Vector3.UP, 6, func(t: float) -> float: return 0.0035 * (0.7 + 0.3 * sin(PI * t)), true)
	b.group()
	b.blob(c, 4, 8, func(d: Vector3) -> Vector3: return Vector3(d.x * 0.0045, d.y * 0.005, d.z * 0.004))


# ================================================================ the tail (its own bones: Sway)

# Out from under the cardigan's waist band at the small of her back, down behind her in a lazy S and curling up beside
# her right hip, a spade on the tip. Skinned to three bones in a chain (Sway), so it swishes as one supple whip.
const TAIL := [Vector3(0.0, 1.362, -0.09), Vector3(0.0, 1.335, -0.158), Vector3(-0.022, 1.25, -0.235), Vector3(-0.06, 1.11, -0.285),
		Vector3(-0.11, 0.985, -0.3), Vector3(-0.17, 0.915, -0.282), Vector3(-0.218, 0.93, -0.248), Vector3(-0.24, 1.0, -0.225)]
const TAIL_SPLIT := [0.3, 0.62]     # where along it the second and third bones take over


static func _tail_path() -> Array:
	if _cache.has("tail_path"):
		return _cache["tail_path"]
	var path := K.spline(TAIL, 36)
	_cache["tail_path"] = path
	return path


static func _tail_weights(t: float) -> Dictionary:
	var a := smoothstep(TAIL_SPLIT[0] - 0.07, TAIL_SPLIT[0] + 0.07, t)
	var c := smoothstep(TAIL_SPLIT[1] - 0.07, TAIL_SPLIT[1] + 0.07, t)
	var w := {}
	var w0 := 1.0 - a
	var w1 := a - c
	if w0 > 0.001:
		w[Sway.BONES[0][2]] = w0
	if w1 > 0.001:
		w[Sway.BONES[1][2]] = w1
	if c > 0.001:
		w[Sway.BONES[2][2]] = c
	return w


static func _tail_mesh() -> ArrayMesh:
	if _cache.has("tail"):
		return _cache["tail"]
	var b := K.Bag.new()
	var path := _tail_path()
	var cnt := path.size()
	var total := 0.0
	for i in range(1, cnt):
		total += (path[i] as Vector3).distance_to(path[i - 1])
	# (the spade's length on top, for the along coordinate)
	var spade_len := 0.075
	var full := total + spade_len
	var along := []
	var acc := 0.0
	for i in cnt:
		if i > 0:
			acc += (path[i] as Vector3).distance_to(path[i - 1])
		along.append(acc / full)
	b.use(["hips"])
	b.group()
	b.paint(Color(1, 1, 1, 1), P_TAIL)
	var fr: Array = K.frames(path, Vector3(1.0, 0.0, 0.0))
	var sides := 10
	var rings := []
	var u2 := []
	for i in cnt:
		var t := float(i) / (cnt - 1)
		var r := lerpf(0.0175, 0.0066, pow(t, 0.75))
		var ring := []
		for j in sides:
			var an := TAU * j / sides
			ring.append((path[i] as Vector3) + ((fr[i][0] as Vector3) * cos(an) + (fr[i][1] as Vector3) * sin(an)) * r)
		rings.append(ring)
		u2.append(Vector2(float(along[i]), 0.0))
	b.tube(rings, false, u2)
	# the spade: a flat heart-shaped arrowhead (two rounded barbs, then straight to a point), set on along its last
	# direction, its flat side facing out to her right
	var tip: Vector3 = path[cnt - 1]
	var dir: Vector3 = (tip - (path[cnt - 3] as Vector3)).normalized()
	var flat := dir.cross(Vector3(0.0, 0.0, 1.0)).normalized()
	var spn := 16
	var sp := []
	for s in spn + 1:
		sp.append(tip + dir * (-0.006 + spade_len * s / spn))
	b.group()
	var srings := []
	var su2 := []
	for i in sp.size():
		var t := float(i) / spn
		var w := 0.006 + 0.032 * sin(PI * clampf(t / 0.42, 0.0, 1.0) * 0.5) * (1.0 - smoothstep(0.3, 1.0, t))
		w = maxf(w * (1.0 - pow(smoothstep(0.55, 1.0, t), 0.8)), 0.0005)
		# (the barbs: rounded lobes either side near its base)
		w += 0.008 * exp(-pow((t - 0.28) / 0.12, 2.0))
		var th := 0.0062 * (1.0 - 0.75 * t) + 0.0008
		var ring := []
		for j in sides:
			var an := TAU * j / sides
			ring.append((sp[i] as Vector3) + flat.cross(dir).normalized() * cos(an) * th + flat * sin(an) * w * (1.0 - 0.25 * pow(absf(sin(an)), 6.0)))
		srings.append(ring)
		su2.append(Vector2((total + spade_len * t) / full, 1.0))
	b.tube(srings, true, su2)
	var m := _commit_tail(b)
	_cache["tail"] = m
	return m


# The Bag's commit, then each vertex's weights from its along value (UV2.x) instead of its position.
static func _commit_tail(b) -> ArrayMesh:
	var mesh: ArrayMesh = b.commit()
	var arr := mesh.surface_get_arrays(0)
	var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var u2: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
	for i in u2.size():
		var w := _tail_weights(u2[i].x)
		var k := 0
		var sum := 0.0
		for key in w:
			sum += float(w[key])
		for q in 4:
			bones[i * 4 + q] = 0
			weights[i * 4 + q] = 0.0
		for key in w:
			bones[i * 4 + k] = K.bone_index(key)
			weights[i * 4 + k] = float(w[key]) / sum
			k += 1
	arr[Mesh.ARRAY_BONES] = bones
	arr[Mesh.ARRAY_WEIGHTS] = weights
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return out


# What swings: the tail, on three helper bones in a chain off her hips (each at rest exactly on the hips, so without
# Sway the tail just follows them). Every frame, after the animation and the crouch, Sway turns each about its pivot:
# a lazy swish side to side that runs down the tail (each bone a little behind the one above), a damped spring pushed
# by her motion (it trails as she sets off and streams back and up as she runs, swings on as she stops), never in
# through her legs (its range).
class Sway extends SkeletonModifier3D:
	# [bone, parent, the stand-in bone the mesh is written with, pivot (model space at rest), yaw range, pitch range,
	#  stiffness, damping, swish amplitude (radians), swish phase lag]
	const BONES := [
		["recep.tail0", "hips", "IK-toe.l", Vector3(0.0, 1.362, -0.09), Vector2(-0.45, 0.45), Vector2(-0.15, 0.85), 40.0, 5.0, 0.16, 0.0],
		["recep.tail1", "recep.tail0", "IK-toe.r", Vector3(-0.04, 1.2, -0.262), Vector2(-0.5, 0.5), Vector2(-0.3, 0.6), 30.0, 4.0, 0.2, 0.9],
		["recep.tail2", "recep.tail1", "control-toe-roll.l", Vector3(-0.12, 0.975, -0.298), Vector2(-0.6, 0.6), Vector2(-0.4, 0.5), 24.0, 3.2, 0.26, 1.8],
	]

	var _b := []                   # [bone index, pivot in the parent's rest frame]
	var _th := []                  # spring angles (yaw, pitch)
	var _om := []
	var _last := Vector3.ZERO      # the hips' last place (world) and smoothed velocity
	var _vel := Vector3.ZERO
	var _acc := Vector3.ZERO
	var _t := 0.0
	var _ph := 0.0
	var _known := false
	var _ordered := false

	# Adds the helper bones (once; false if the skin was made already without them: the tail then follows the hips).
	static func ensure_bones(sk: Skeleton3D) -> bool:
		if sk.find_bone(BONES[0][0]) >= 0:
			return true
		if sk.has_meta("tall_skin"):
			return false
		if sk.find_bone("hips") < 0:
			return false
		for e in BONES:
			var i := sk.add_bone(e[0])
			sk.set_bone_parent(i, sk.find_bone(e[1]))
			sk.set_bone_rest(i, Transform3D.IDENTITY)
			sk.reset_bone_pose(i)
		return true

	# A mesh with its stand-in bones swapped for the helper bones (or for the hips).
	static func remapped(mesh: ArrayMesh, sk: Skeleton3D, have: bool) -> ArrayMesh:
		var key := "sway" if have else "plain"
		if mesh.has_meta(key):
			return mesh.get_meta(key)
		var swap := {}
		for e in BONES:
			swap[K.bone_index(e[2])] = sk.find_bone(e[0]) if have else K.bone_index("hips")
		var arr := mesh.surface_get_arrays(0)
		var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		for i in bones.size():
			if swap.has(bones[i]):
				bones[i] = swap[bones[i]]
		arr[Mesh.ARRAY_BONES] = bones
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		mesh.set_meta(key, out)
		return out

	func _process_modification_with_delta(delta: float) -> void:
		var sk := get_skeleton()
		if sk == null:
			return
		if not _ordered:
			# (after the crouch and anything else that bends her: the rig adds those after the body is built)
			_ordered = true
			if get_index() < get_parent().get_child_count() - 1:
				get_parent().move_child.call_deferred(self, -1)
		if _b.is_empty():
			for e in BONES:
				var bi := sk.find_bone(e[0])
				var pi := sk.find_bone(e[1])
				if bi < 0 or pi < 0:
					return
				_b.append([bi, sk.get_bone_global_rest(pi).affine_inverse() * (e[3] as Vector3)])
				_th.append(Vector2.ZERO)
				_om.append(Vector2.ZERO)
			_ph = float(get_instance_id() % 1000) * 0.37
		var dt := clampf(delta, 0.0, 1.0 / 20.0)
		_t += dt
		var g := sk.global_transform
		var gb := g.basis.orthonormalized()
		var hips := sk.find_bone("hips")
		var hp := sk.get_bone_global_pose(hips)
		var turn := (hp.basis * sk.get_bone_global_rest(hips).basis.inverse()).orthonormalized()
		# her motion in the hips' own frame: velocity (it streams back as she runs) and acceleration (it trails, swings on)
		var at := g * hp.origin
		var vl := Vector3.ZERO
		var al := Vector3.ZERO
		if _known and dt > 0.0:
			var v := (at - _last) / dt
			var nv := _vel.lerp(v, 1.0 - exp(-dt * 6.0))
			_acc = _acc.lerp((nv - _vel) / dt, 1.0 - exp(-dt * 6.0))
			_vel = nv
			vl = turn.inverse() * (gb.inverse() * _vel)
			al = turn.inverse() * (gb.inverse() * _acc)
			if not vl.is_finite() or vl.length() > 40.0:
				vl = Vector3.ZERO
			if not al.is_finite() or al.length() > 80.0:
				al = Vector3.ZERO
		_last = at
		var speed := Vector2(vl.x, vl.z).length() / maxf(g.basis.get_scale().x, 0.01)
		var run := clampf(speed / 7.0, 0.0, 1.0)
		for i in BONES.size():
			var e: Array = BONES[i]
			var bi: int = _b[i][0]
			var piv: Vector3 = _b[i][1]
			# the swish: lazy, a beat down the tail behind the one above; smaller as she runs (it streams instead)
			var sw := float(e[8]) * (1.0 - 0.5 * run) * (sin(_t * 1.7 + _ph - float(e[9])) + 0.3 * sin(_t * 0.73 + _ph * 1.7 - float(e[9])))
			var lift := (0.5 if i == 0 else 0.22) * run
			var push := Vector2(-al.x * 0.012, al.z * 0.01) * (1.0 + i * 0.4)
			var lo := Vector2((e[4] as Vector2).x, (e[5] as Vector2).x)
			var hi := Vector2((e[4] as Vector2).y, (e[5] as Vector2).y)
			var aim := (Vector2(sw, lift) + push).clamp(lo, hi)
			var th: Vector2 = _th[i]
			var om: Vector2 = _om[i]
			om += (float(e[6]) * (aim - th) - float(e[7]) * om) * dt
			th += om * dt
			th = th.clamp(lo, hi)
			_th[i] = th
			_om[i] = om
			var b := Basis(Vector3.UP, th.x) * Basis(Vector3.RIGHT, th.y)
			sk.set_bone_pose_position(bi, piv - b * piv)
			sk.set_bone_pose_rotation(bi, b.get_rotation_quaternion())
		_known = true


# ================================================================ the clipboard (left hand) and the stamp (right fist)

# The hands' turn from rest in the idle animation (the tall rig's Idle, measured: rest -> posed, model space), so the
# clipboard hangs at her side and the stamp points forward while she stands about.
const T_L_IDLE := Basis(Vector3(-0.533797, -0.832419, 0.148794), Vector3(0.812438, -0.553656, -0.182785), Vector3(0.234535, 0.023316, 0.971828))

# The clipboard as it hangs in the idle (posed, from the hand bone's origin): its back top corner gripped between her
# fingers and palm; its face (the forms) turned out and a little forward; a little tipped.
const BOARD := Vector2(0.168, 0.236)     # width, length
const BOARD_T := 0.0055


static func _board_frame() -> Array:
	var n := Vector3(0.95, 0.02, 0.32).normalized()
	var l := Vector3(-0.02, -1.0, 0.2)
	l = (l - n * l.dot(n)).normalized()
	var w := l.cross(n).normalized()
	# (the grip: among the fingers, a little in from the palm)
	var fx := T_L_IDLE * Vector3(1, 0, 0)
	var palm := -(T_L_IDLE * Vector3(0, 1, 0))
	var grip := fx * 0.07 + palm * 0.008
	var corner := grip - l * 0.018 - w * 0.03 - n * BOARD_T * 0.5
	return [corner, n, l, w]


# A posed (idle) offset from the left hand's origin -> model space at rest.
static func _from_idle_l(o: Vector3) -> Vector3:
	return K.at("hand.l") + T_L_IDLE.inverse() * o


static func _clipboard_mesh() -> ArrayMesh:
	if _cache.has("clipboard"):
		return _cache["clipboard"]
	var b := K.Bag.new()
	b.use(["hand.l"])
	var fr := _board_frame()
	var c0: Vector3 = fr[0]
	var n: Vector3 = fr[1]
	var l: Vector3 = fr[2]
	var w: Vector3 = fr[3]
	var at := func(u: float, v: float, d: float) -> Vector3: return _from_idle_l(c0 + w * u + l * v + n * d)
	var nn := (T_L_IDLE.inverse() * n).normalized()
	# the board: a rounded rectangle, BOARD_T thick
	_slab(b, at, BOARD, 0.012, 0.0, BOARD_T, nn, Color(1, 1, 1, 1.0), Vector2.ZERO)
	# the forms: the sheet under it a little askew, the top one straight under the clip
	var sh := Vector2(BOARD.x - 0.016, BOARD.y - 0.03)
	var at2 := func(u: float, v: float, d: float) -> Vector3:
		var a := 0.06
		var uu := 0.008 + (u - sh.x * 0.5) * cos(a) - (v - sh.y * 0.5) * sin(a) + sh.x * 0.5
		var vv := 0.022 + (u - sh.x * 0.5) * sin(a) + (v - sh.y * 0.5) * cos(a) + sh.y * 0.5
		return at.call(uu, vv, d)
	_slab(b, at2, sh, 0.002, BOARD_T + 0.0004, BOARD_T + 0.0011, nn, Color(1, 1, 1, 0.2), Vector2.ZERO)
	var at3 := func(u: float, v: float, d: float) -> Vector3: return at.call(u + 0.008, v + 0.02, d)
	_slab(b, at3, sh, 0.002, BOARD_T + 0.0013, BOARD_T + 0.002, nn, Color(1, 1, 1, 0.3), sh)
	# the clip: a metal plate across the top over the forms, its lever rolled over the top edge
	var cw := 0.074
	var cu := BOARD.x * 0.5 - cw * 0.5
	var at4 := func(u: float, v: float, d: float) -> Vector3: return at.call(cu + u, v - 0.004, d)
	_slab(b, at4, Vector2(cw, 0.034), 0.006, BOARD_T + 0.0016, BOARD_T + 0.0036, nn, Color(1, 1, 1, 0.6), Vector2.ZERO)
	b.group()
	b.paint(Color(1, 1, 1, 0.6), P_BOARD)
	var lv := []
	for k in 9:
		var a := PI * float(k) / 8.0
		lv.append(at.call(cu + 0.012, 0.004 - 0.011 * sin(a), BOARD_T * 0.5 + (BOARD_T * 0.5 + 0.006) * cos(a)))
	lv.append(at.call(cu + cw * 0.5, -0.008, BOARD_T * 0.5 - BOARD_T * 0.5 - 0.006))
	for k in 9:
		var a := PI * (1.0 - float(k) / 8.0)
		lv.append(at.call(cu + cw - 0.012, 0.004 - 0.011 * sin(a), BOARD_T * 0.5 + (BOARD_T * 0.5 + 0.006) * cos(a)))
	b.round_tube(K.spline(lv, 36), nn, 6, func(_t: float) -> float: return 0.0018, true)
	_cache["clipboard"] = b.commit_rigid()
	return _cache["clipboard"]


# A flat rounded-rectangle slab at(u, v, d) (u across 0..size.x, v down 0..size.y, d through it from d0 to d1), its
# faces painted `col`; uv_size: when not zero the top face's UV runs 0..1 across it (a form to draw on).
static func _slab(b, at: Callable, size: Vector2, rr: float, d0: float, d1: float, nn: Vector3, col: Color, uv_size: Vector2) -> void:
	b.group()
	b.paint(col, P_BOARD)
	var outline := []
	for k in 4:
		var cx := (size.x - rr) if (k == 0 or k == 3) else rr
		var cy := (size.y - rr) if k < 2 else rr
		for m in 4:
			var a := PI * 0.5 * k + PI * 0.5 * m / 3.0
			outline.append(Vector2(cx + cos(a) * rr, cy + sin(a) * rr))
	var tris := Geometry2D.triangulate_polygon(PackedVector2Array(outline))
	var top := []
	var bot := []
	for q: Vector2 in outline:
		var uvq := Vector2(q.x / size.x, q.y / size.y) if uv_size != Vector2.ZERO else Vector2(-1, -1)
		top.append(b.add(at.call(q.x, q.y, d1), uvq))
		bot.append(b.add(at.call(q.x, q.y, d0), Vector2(-1, -1)))
	for t in tris.size() / 3:
		b.tri(top[tris[t * 3]], top[tris[t * 3 + 1]], top[tris[t * 3 + 2]], nn)
		b.tri(bot[tris[t * 3]], bot[tris[t * 3 + 1]], bot[tris[t * 3 + 2]], -nn)
	b.group()
	var cen: Vector3 = at.call(size.x * 0.5, size.y * 0.5, (d0 + d1) * 0.5)
	for i in outline.size():
		var i2 := (i + 1) % outline.size()
		var o: Vector3 = (b.v[top[i]] + b.v[top[i2]]) * 0.5 - cen
		var a0: int = b.add(b.v[top[i]], Vector2(-1, -1))
		var a1: int = b.add(b.v[top[i2]], Vector2(-1, -1))
		var a2: int = b.add(b.v[bot[i2]], Vector2(-1, -1))
		var a3: int = b.add(b.v[bot[i]], Vector2(-1, -1))
		b.tri(a0, a1, a2, o)
		b.tri(a0, a2, a3, o)


# The stamp, in her right fist (rest space: its handle along the fist's palm, front to back; in the idle the rubber
# faces forward, held like a gavel): a turned wooden handle with a round knob out behind her little finger, a black
# mount, a red rubber face (DENIED, backwards).
const STAMP_FACE := Vector2(0.142, 0.089)     # (Dec 13, Ted: as big as the DENIED it left on her form)


static func _stamp_mesh() -> ArrayMesh:
	if _cache.has("stamp"):
		return _cache["stamp"]
	var b := K.Bag.new()
	b.use(["hand.r"])
	var hc := _handle_c(-1.0)
	var z0 := hc.z
	# the handle and knob: a lathe along +z: [z from the fist's middle, radius, part alpha]
	var prof := [[-0.072, 0.0, 0.8], [-0.07, 0.009, 0.8], [-0.064, 0.0165, 0.8], [-0.055, 0.0195, 0.8], [-0.045, 0.0185, 0.8],
			[-0.037, 0.0125, 0.8], [-0.032, 0.0098, 1.0], [-0.01, HANDLE_R, 1.0], [0.02, HANDLE_R, 1.0], [0.045, 0.0092, 1.0],
			[0.054, 0.0125, 1.0], [0.06, 0.017, 1.0], [0.066, 0.019, 1.0]]
	var segs := 16
	var rings := []
	for e: Array in prof:
		var ring := []
		for j in segs:
			var an := TAU * j / segs
			ring.append(Vector3(hc.x + cos(an) * float(e[1]), hc.y + sin(an) * float(e[1]), z0 + float(e[0])))
		rings.append(ring)
	b.group()
	b.paint(Color(1, 1, 1, 1.0), P_STAMP)
	b.tube(rings, false)
	# (the knob's colour band: paint the back rings as the knob) -> by z in the shader (UV2.x)
	# the mount: a black block, its edges bevelled
	var mz0 := z0 + 0.066
	var mz1 := z0 + 0.094
	var at := func(u: float, v: float, d: float) -> Vector3:
		return Vector3(hc.x - STAMP_FACE.x * 0.5 + u, hc.y - STAMP_FACE.y * 0.5 + v, d)
	_slab_s(b, at, STAMP_FACE, 0.009, mz0, mz1, Vector3(0, 0, 1), Color(1, 1, 1, 0.5), false)
	# the rubber: a slightly smaller slab on its face
	var at2 := func(u: float, v: float, d: float) -> Vector3:
		return Vector3(hc.x - STAMP_FACE.x * 0.5 + 0.003 + u, hc.y - STAMP_FACE.y * 0.5 + 0.003 + v, d)
	_slab_s(b, at2, STAMP_FACE - Vector2(0.006, 0.006), 0.004, mz1 - 0.001, mz1 + 0.0045, Vector3(0, 0, 1), Color(1, 1, 1, 0.2), true)
	_cache["stamp"] = b.commit_rigid()
	return _cache["stamp"]


static func _slab_s(b, at: Callable, size: Vector2, rr: float, d0: float, d1: float, nn: Vector3, col: Color, uv_on: bool) -> void:
	b.group()
	b.paint(col, P_STAMP)
	var outline := []
	for k in 4:
		var cx := (size.x - rr) if (k == 0 or k == 3) else rr
		var cy := (size.y - rr) if k < 2 else rr
		for m in 4:
			var a := PI * 0.5 * k + PI * 0.5 * m / 3.0
			outline.append(Vector2(cx + cos(a) * rr, cy + sin(a) * rr))
	var tris := Geometry2D.triangulate_polygon(PackedVector2Array(outline))
	var top := []
	var bot := []
	for q: Vector2 in outline:
		top.append(b.add(at.call(q.x, q.y, d1), Vector2(q.x / size.x, q.y / size.y) if uv_on else Vector2(-1, -1)))
		bot.append(b.add(at.call(q.x, q.y, d0), Vector2(-1, -1)))
	for t in tris.size() / 3:
		b.tri(top[tris[t * 3]], top[tris[t * 3 + 1]], top[tris[t * 3 + 2]], nn)
		b.tri(bot[tris[t * 3]], bot[tris[t * 3 + 1]], bot[tris[t * 3 + 2]], -nn)
	b.group()
	var cen: Vector3 = at.call(size.x * 0.5, size.y * 0.5, (d0 + d1) * 0.5)
	for i in outline.size():
		var i2 := (i + 1) % outline.size()
		var o: Vector3 = (b.v[top[i]] + b.v[top[i2]]) * 0.5 - cen
		var a0: int = b.add(b.v[top[i]], Vector2(-1, -1))
		var a1: int = b.add(b.v[top[i2]], Vector2(-1, -1))
		var a2: int = b.add(b.v[bot[i2]], Vector2(-1, -1))
		var a3: int = b.add(b.v[bot[i]], Vector2(-1, -1))
		b.tri(a0, a1, a2, o)
		b.tri(a0, a2, a3, o)


# ================================================================ her crown: small curved red horns

# Two slender horns up through her hair from the top of her forehead, curving up, out a touch and back, to fine
# points; glossy oxblood darkening to black at the tips, faint growth rings. Fitted to the head's hull (any demon's).
# In the head bone's space.
static func crown(hull_pts: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "ReceptionistHorns"
	var mi := MeshInstance3D.new()
	mi.name = "Horns"
	mi.mesh = _horn_mesh()
	mi.material_override = K.material("recep_horn", HORN_SHADER, {"red_col": Color("#7e1822"), "dark_col": Color("#1c0407"), "hi_col": Color("#ff8a80")})
	var own := hull()
	var top0 := -INF
	var hs0 := 0.0
	for p in own:
		top0 = maxf(top0, p.y)
		hs0 = maxf(hs0, absf(p.x))
	var top := -INF
	var hs := 0.0
	for p in hull_pts:
		top = maxf(top, p.y)
		hs = maxf(hs, absf(p.x))
	var k := hs / hs0 if hs0 > 0.0 and hs > 0.0 else 1.0
	mi.scale = Vector3.ONE * k
	mi.position = Vector3(0, top - top0 * k, 0) if top > -INF else Vector3.ZERO
	n.add_child(mi)
	return n


static func _horn_mesh() -> ArrayMesh:
	if _cache.has("horns"):
		return _cache["horns"]
	var b := K.Bag.new()
	b.use(["head"])
	var roots := H.horn_roots()
	for s in 2:
		var side := -1.0 if s == 0 else 1.0
		var root: Vector3 = roots[s][0]
		var d: Vector3 = roots[s][1]
		var outv := Vector3(side, 0.0, 0.0)
		var pts := [root - d * 0.01, root + d * 0.01, root + d * 0.03 + outv * 0.004, root + d * 0.046 + outv * 0.008 + Vector3(0, 0.004, -0.01),
				root + d * 0.056 + outv * 0.01 + Vector3(0, 0.0, -0.028), root + d * 0.054 + outv * 0.009 + Vector3(0, -0.009, -0.044)]
		var path := K.spline(pts, 20)
		var cnt := path.size()
		var acc := []
		var tot := 0.0
		for i in cnt:
			if i > 0:
				tot += (path[i] as Vector3).distance_to(path[i - 1])
			acc.append(tot)
		var fr: Array = K.frames(path, Vector3(0, 0, -1))
		var rings := []
		var u2 := []
		for i in cnt:
			var t := float(acc[i]) / tot
			var r := 0.0135 * pow(1.0 - t, 0.8) * (1.0 + 0.04 * pow(absf(sin(t * 26.0)), 4.0) * (1.0 - t)) + 0.0006
			var ring := []
			for j in 12:
				var an := TAU * j / 12.0
				ring.append((path[i] as Vector3) + ((fr[i][0] as Vector3) * cos(an) + (fr[i][1] as Vector3) * sin(an) * 0.9) * r)
			rings.append(ring)
			u2.append(Vector2(t, side))
		b.group()
		b.paint(Color(1, 1, 1), 0.0)
		b.tube(rings, true, u2)
	var to_bone := K.space("head")
	for i in b.v.size():
		b.v[i] = to_bone * b.v[i]
	_cache["horns"] = b.commit_rigid()
	return _cache["horns"]


const HORN_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 red_col; uniform vec3 dark_col; uniform vec3 hi_col;
varying vec2 hv;
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
void vertex() { hv = UV2; }
void fragment() {
	float t = hv.x;
	// oxblood at the root, deepening to near black at the point; faint rings round it
	vec3 c = mix(red_col, dark_col, smoothstep(0.35, 0.95, t));
	float rings = 0.5 + 0.5 * sin(t * 90.0);
	rings = mix(rings, 0.5, smoothstep(0.4, 1.0, fwidth(t * 90.0 / 6.2832)));
	c *= 0.9 + 0.12 * rings * (1.0 - t);
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.5);
	c = mix(c, hi_col * 0.6, fres * 0.25);
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.22;
	SPECULAR = 0.6;
	RIM = 0.2;
	RIM_TINT = 0.6;
}
"""


# ================================================================ her wings: small bat wings in wine and red

# demon_wings.gd's mesh (tagged for wing_motion), scaled down (whimsy: they look far too small to lift her, and do);
# our own materials: a wine-dark membrane glowing red where the light comes through, bones in her own deep red, the
# claws glossy black.
const WING_ROOT := Vector3(0.075, 1.705, -0.135)
const WING_SCALE := 0.42


static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var mats := _wing_materials()
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(WING_ROOT.x * side, WING_ROOT.y, WING_ROOT.z)
		n.add_child(wing)
		var mi := MeshInstance3D.new()
		mi.name = "Wing"
		mi.mesh = DemonWings.mesh(side)
		mi.scale = Vector3.ONE * WING_SCALE
		mi.set_surface_override_material(0, mats[0])
		mi.set_surface_override_material(1, mats[1])
		wing.add_child(mi)
	return n


static func _wing_materials() -> Array:
	return [K.material("recep_wing_skin", WING_SKIN_SHADER, {"skin_col": Color("#74203e"), "edge_col": Color("#2c0814"),
			"vein_col": Color("#3a0a1a"), "through_col": Color("#e03040")}),
			K.material("recep_wing_bone", WING_BONE_SHADER, {"bone_col": Color("#8e2a30"), "bone_dark_col": Color("#4a0f16"), "claw_col": Color("#140c10")})]


const WING_SKIN_SHADER := """
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_burley;
uniform vec3 skin_col; uniform vec3 edge_col; uniform vec3 vein_col; uniform vec3 through_col;
varying vec2 pv;     // x: along the fingers (0 at the wrist, 1 at the edge), y: panel + across (0..1)
varying float thin;  // 1 in the middle of a panel, 0 at the bones
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h3(vec3(i, 1.0)), h3(vec3(i + vec2(1, 0), 1.0)), f.x), mix(h3(vec3(i + vec2(0, 1), 1.0)), h3(vec3(i + vec2(1, 1), 1.0)), f.x), f.y);
}
void vertex() {
	pv = UV;
	thin = COLOR.r;
}
void fragment() {
	float across = fract(pv.y);
	float panel = floor(pv.y);
	float n = floor(2.0 + pv.x * 4.0);
	float w = across * n + (n2(vec2(pv.x * 6.0, panel * 3.1 + across * 2.0)) - 0.5) * 0.9;
	float vein = 1.0 - smoothstep(0.0, 0.07 + 0.05 * (1.0 - pv.x), abs(fract(w) - 0.5) * 2.0);
	vein *= smoothstep(0.02, 0.15, pv.x) * smoothstep(0.0, 0.12, thin);
	float wr = sin(pv.x * 90.0 + n2(vec2(across * 9.0, panel)) * 6.0) * 0.5 + 0.5;
	float mott = n2(vec2(pv.x * 18.0, across * 14.0 + panel * 7.0));
	vec3 c = skin_col * (0.8 + 0.3 * mott) * (0.92 + 0.08 * wr);
	c = mix(c, edge_col, (1.0 - smoothstep(0.0, 0.35, thin)) * 0.7);
	c = mix(c, edge_col, smoothstep(0.88, 1.0, pv.x) * 0.65);
	c = mix(c, vein_col, vein * 0.6);
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.5 + 0.25 * wr;
	SPECULAR = 0.4;
	BACKLIGHT = pow(through_col, vec3(2.2)) * thin * (1.0 - vein * 0.8) * 0.8;
}
"""

const WING_BONE_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 bone_col; uniform vec3 bone_dark_col; uniform vec3 claw_col;
varying vec4 vc;
void vertex() { vc = COLOR; }
void fragment() {
	vec3 c;
	float rough;
	if (vc.r > 0.4) {
		c = claw_col;
		rough = 0.18;
	} else {
		c = mix(bone_dark_col, bone_col, clamp(vc.r / 0.2, 0.0, 1.0));
		rough = 0.45;
	}
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = 0.5;
}
"""


# ================================================================ the body's material and shader

static func material(skin_hex: String, two_sided: bool) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	if skin_hex != "":
		params["skin_col"] = Color(skin_hex)
	var head := "shader_type spatial;\nrender_mode diffuse_burley%s;\n" % (", cull_disabled" if two_sided else "")
	var code := SHADER.replace("$V_Y", "%.4f" % V_Y).replace("$V_TX", "%.4f" % V_TOP.x).replace("$V_TY", "%.4f" % V_TOP.y) \
			.replace("$HEM_Y", "%.4f" % HEM_Y).replace("$HEM_H", "%.4f" % HEM_H).replace("$CUFF_X", "%.4f" % CUFF_X)
	return K.material("hell_receptionist" + ("2" if two_sided else ""), head + code, params)


const SHADER := """
uniform vec3 skin_col;
uniform vec3 knit_col; uniform vec3 knit_dark_col; uniform vec3 knit_light_col;
uniform vec3 blouse_col; uniform vec3 blouse_shade_col; uniform vec3 pearl_col;
uniform vec3 lanyard_col; uniform vec3 card_col; uniform vec3 card_red_col; uniform vec3 ink_col;
uniform vec3 skirt_col; uniform vec3 pin_col;
uniform vec3 tights_col; uniform vec3 shoe_col; uniform vec3 shoe_hi_col;
uniform vec3 board_col; uniform vec3 metal_col; uniform vec3 paper_col; uniform vec3 rule_col;
uniform vec3 wood_col; uniform vec3 rubber_col; uniform vec3 hair_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;

const float V_Y = $V_Y;
const float V_TX = $V_TX;
const float V_TY = $V_TY;
const float HEM_Y = $HEM_Y;
const float HEM_H = $HEM_H;
const float CUFF_X = $CUFF_X;

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vcol = COLOR;
}

float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }
float seg_d(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h); }

float open_x(float y) { return V_TX * pow(clamp((y - V_Y) / (V_TY - V_Y), 0.0, 1.0), 0.85); }

// A capital letter in a cell 0.6 wide, 1 high (p from its lower left): the distance to its strokes. 0 D, 1 E, 2 N, 3 I.
float glyph(vec2 p, int ch) {
	float d = 1e9;
	if (ch == 0) {
		d = min(d, seg_d(p, vec2(0.0, 0.0), vec2(0.0, 1.0)));
		d = min(d, seg_d(p, vec2(0.0, 1.0), vec2(0.3, 1.0)));
		d = min(d, seg_d(p, vec2(0.3, 1.0), vec2(0.55, 0.78)));
		d = min(d, seg_d(p, vec2(0.55, 0.78), vec2(0.58, 0.5)));
		d = min(d, seg_d(p, vec2(0.58, 0.5), vec2(0.55, 0.22)));
		d = min(d, seg_d(p, vec2(0.55, 0.22), vec2(0.3, 0.0)));
		d = min(d, seg_d(p, vec2(0.3, 0.0), vec2(0.0, 0.0)));
	} else if (ch == 1) {
		d = min(d, seg_d(p, vec2(0.0, 0.0), vec2(0.0, 1.0)));
		d = min(d, seg_d(p, vec2(0.0, 1.0), vec2(0.56, 1.0)));
		d = min(d, seg_d(p, vec2(0.0, 0.5), vec2(0.42, 0.5)));
		d = min(d, seg_d(p, vec2(0.0, 0.0), vec2(0.56, 0.0)));
	} else if (ch == 2) {
		d = min(d, seg_d(p, vec2(0.0, 0.0), vec2(0.0, 1.0)));
		d = min(d, seg_d(p, vec2(0.0, 1.0), vec2(0.56, 0.0)));
		d = min(d, seg_d(p, vec2(0.56, 0.0), vec2(0.56, 1.0)));
	} else {
		d = min(d, seg_d(p, vec2(0.28, 0.0), vec2(0.28, 1.0)));
		d = min(d, seg_d(p, vec2(0.08, 0.0), vec2(0.48, 0.0)));
		d = min(d, seg_d(p, vec2(0.08, 1.0), vec2(0.48, 1.0)));
	}
	return d;
}

// The word in a box (q: 0..1 across it, 0..1 up it): how much ink, the letters inside a rounded border, patchy.
float denied(vec2 q, float seed) {
	vec2 p = (q - vec2(0.5)) * vec2(7.2, 2.0);
	// the letters: D E N I E D, each 0.6 wide with 0.32 between
	float d = 1e9;
	int word[6] = int[6](0, 1, 2, 3, 1, 0);
	for (int i = 0; i < 6; i++) {
		vec2 o = vec2(-2.62 + float(i) * 0.92, -0.5);
		d = min(d, glyph(p - o, word[i]));
	}
	float ink = inside(d - 0.1);
	// the border: a rounded rectangle round them, a double line
	vec2 bq = abs(q - vec2(0.5)) - vec2(0.44, 0.32);
	float bd = length(max(bq, 0.0)) + min(max(bq.x, bq.y), 0.0) - 0.08;
	ink = max(ink, band(bd, 0.014) + band(bd + 0.05, 0.006));
	// (stamped: patchy where the rubber missed)
	float patch = n3(vec3(q * vec2(40.0, 14.0), seed)) * 0.6 + n3(vec3(q * vec2(120.0, 40.0), seed + 3.0)) * 0.4;
	return clamp(ink, 0.0, 1.0) * smoothstep(0.18, 0.42, patch);
}

void fragment() {
	vec3 c = vcol.rgb;
	float rough = 0.7;
	float spec = 0.3;
	float metal = 0.0;
	vec3 emit = vec3(0.0);
	vec3 back = vec3(0.0);
	float rim = 0.15;
	vec3 n = normalize(NORMAL);
	float ndv = clamp(dot(n, normalize(VIEW)), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 2.0);
	float ax = abs(rp.x);
	// the knit: fine ribs running down (round the arm on a sleeve), v-shaped stitches along them, a soft fuzz
	vec3 knit = knit_col;
	{
		bool arm = part > 1.5 && part < 2.5;
		float u = arm ? atan(rp.y - 1.821, rp.z) * 0.036 : atan(rp.x, rp.z) * 0.15;
		float v = arm ? ax : rp.y;
		float s = u / 0.0058;
		float fw = fwidth(s);
		float st = fract(s);
		float t = v / 0.0042 + abs(st - 0.5) * 0.9;
		float chev = abs(fract(t) - 0.5) * 2.0;
		float rib = 0.5 + 0.5 * cos(s * 6.2832);
		float detail = (0.88 + 0.12 * rib) * (0.92 + 0.1 * smoothstep(0.2, 0.8, chev));
		detail = mix(detail, 0.95, smoothstep(0.25, 0.8, fw));
		knit = mix(knit_dark_col, knit_col, 0.25 + 0.75 * detail) * (0.96 + 0.06 * n3(rp * 700.0));
		knit = mix(knit, knit_light_col, fres * 0.35);
	}
	if (part < 0.5) {
		// skin (her head's: hell_receptionist_head.gd draws it the same)
		c = skin_col * (0.98 + 0.03 * n3(rp * 140.0));
		// (up her chest and neck the skin's fill eases to her face's, so face, neck and chest share one shade tone:
		// Ted, Dec 9, "in shade the base of the neck and upper chest go dark/mauve")
		back = mix(skin_col * vec3(0.55, 0.22, 0.16) * 0.4, vec3(0.42, 0.3, 0.3), smoothstep(1.7, 1.9, rp.y) * (1.0 - smoothstep(0.14, 0.22, abs(rp.x))));
		rough = 0.48;
		spec = 0.4;
		rim = 0.2;
	} else if (part < 1.5) {
		// the torso: skin above the blouse's collar line; in the cardigan's opening (and below its waist band) the blouse;
		// the cardigan elsewhere
		float front = smoothstep(-0.02, 0.02, rp.z);
		float collar = mix(1.925, 1.916, front);
		float ox = open_x(rp.y);
		bool in_v = rp.z > 0.0 && ax < ox && rp.y > V_Y;
		if (rp.y > collar) {
			c = skin_col * (0.98 + 0.03 * n3(rp * 140.0));
			back = mix(skin_col * vec3(0.55, 0.22, 0.16) * 0.4, vec3(0.42, 0.3, 0.3), smoothstep(1.7, 1.9, rp.y) * (1.0 - smoothstep(0.14, 0.22, abs(rp.x))));
			rough = 0.48;
			spec = 0.4;
			rim = 0.2;
		} else if (in_v || rp.y < HEM_Y - HEM_H) {
			// the blouse: cream, a fine weave, the placket down her middle with tiny buttons, shaded under the
			// cardigan's edges
			c = blouse_col * (0.97 + 0.04 * n3(vec3(rp.x * 900.0, rp.y * 900.0, rp.z * 900.0)));
			float edge = smoothstep(0.012, 0.0, ox - ax) * step(V_Y, rp.y);
			c = mix(c, blouse_shade_col, edge * 0.5);
			float plack = band(rp.x - 0.004, 0.0005) + band(rp.x + 0.004, 0.0005);
			c = mix(c, blouse_shade_col, clamp(plack, 0.0, 1.0) * 0.6);
			float by = fract((rp.y - 1.6) / 0.055 + 0.5) - 0.5;
			float btn = inside(length(vec2(rp.x, by * 0.055)) - 0.0028);
			c = mix(c, vec3(0.97, 0.95, 0.9), btn);
			c = mix(c, blouse_shade_col * 0.8, band(length(vec2(rp.x, by * 0.055)) - 0.0028, 0.0004) * 0.6);
			rough = 0.62;
			spec = 0.32;
			back = blouse_col * 0.15;
		} else {
			c = knit;
			// (a shade where the knit meets the waist band, the collar's shadow)
			c *= 1.0 - 0.18 * smoothstep(HEM_Y + HEM_H + 0.012, HEM_Y + HEM_H, rp.y);
			c *= 1.0 - 0.15 * smoothstep(collar - 0.03, collar, rp.y);
			rough = 0.9;
			spec = 0.15;
			back = knit_col * 0.2;
		}
	} else if (part < 2.5) {
		// a sleeve: knit to the cuff, her skin past it
		if (ax > CUFF_X + 0.03) {
			c = skin_col * (0.98 + 0.03 * n3(rp * 140.0));
			back = mix(skin_col * vec3(0.55, 0.22, 0.16) * 0.4, vec3(0.42, 0.3, 0.3), smoothstep(1.7, 1.9, rp.y) * (1.0 - smoothstep(0.14, 0.22, abs(rp.x))));
			rough = 0.48;
			spec = 0.4;
			rim = 0.2;
		} else {
			c = knit * (1.0 - 0.12 * smoothstep(CUFF_X - 0.02, CUFF_X, ax));
			rough = 0.9;
			spec = 0.15;
			back = knit_col * 0.2;
		}
	} else if (part < 3.5) {
		// ribbed knit bands: bold ribs across a band (along the button band, round the waist band and the cuffs)
		float a = vcol.a;
		float rib;
		if (a > 0.9) {
			rib = 0.5 + 0.5 * cos(rp.y / 0.0045 * 6.2832);
		} else if (a > 0.7) {
			rib = 0.5 + 0.5 * cos(atan(rp.x, rp.z) * 0.15 / 0.0042 * 6.2832);
		} else {
			rib = 0.5 + 0.5 * cos(atan(rp.y - 1.821, rp.z) * 0.036 / 0.004 * 6.2832);
		}
		rib = mix(rib, 0.5, smoothstep(0.3, 0.9, fwidth(rib * 3.0)));
		c = mix(knit_dark_col, knit_col * 1.08, 0.3 + 0.7 * rib) * (0.96 + 0.06 * n3(rp * 700.0));
		c = mix(c, knit_light_col, fres * 0.35);
		rough = 0.9;
		spec = 0.15;
	} else if (part < 4.5) {
		// the collar: crisp cream, a fine stitched line along its edge
		c = blouse_col * (0.98 + 0.03 * n3(rp * 900.0));
		c *= 0.92 + 0.1 * ndv;
		rough = 0.6;
		spec = 0.3;
		back = blouse_col * 0.2;
	} else if (part < 5.5) {
		// pearl buttons: a soft lustre, a rosy-green play of light at the edges
		c = mix(pearl_col, vec3(0.92, 0.86, 0.95), fres * 0.6);
		c = mix(c, vec3(0.85, 0.95, 0.9), pow(fres, 3.0) * 0.4);
		rough = 0.25;
		spec = 0.7;
	} else if (part < 6.5) {
		// the lanyard: red ribbon, a woven edge, little pitchforks printed down it
		float v = UV.x;
		c = lanyard_col * (0.92 + 0.08 * n3(rp * 2000.0));
		c *= 1.0 - 0.25 * smoothstep(0.7, 0.95, abs(v));
		float along = UV.y / 0.024;
		vec2 q = vec2(v * 0.35, (fract(along) - 0.5));
		float fork = inside(seg_d(q, vec2(0.0, -0.32), vec2(0.0, 0.25)) - 0.035);
		fork = max(fork, inside(seg_d(q, vec2(-0.12, 0.08), vec2(0.12, 0.08)) - 0.03));
		fork = max(fork, inside(seg_d(q, vec2(-0.12, 0.08), vec2(-0.12, 0.3)) - 0.03));
		fork = max(fork, inside(seg_d(q, vec2(0.12, 0.08), vec2(0.12, 0.3)) - 0.03));
		fork = max(fork, inside(seg_d(q, vec2(0.0, 0.08), vec2(0.0, 0.34)) - 0.03));
		fork *= 1.0 - smoothstep(0.3, 0.8, fwidth(along) * 6.0);
		c = mix(c, vec3(0.1, 0.02, 0.03), fork * 0.75);
		rough = 0.6;
		spec = 0.3;
	} else if (part < 7.5) {
		if (vcol.a < 0.75) {
			// the clip: steel
			c = metal_col * (0.8 + 0.3 * fres);
			metal = 0.8;
			rough = 0.3;
			spec = 0.6;
		} else if (UV.x < -0.5) {
			// the card's edges and back
			c = card_col * 0.92;
			rough = 0.4;
		} else {
			// the badge: a red header with a white pitchfork, her photo (a red face, black bun, little horns, deadpan),
			// her name and post as grey bars, a barcode
			vec2 q = UV;
			c = card_col;
			if (q.y > 0.8) {
				c = card_red_col;
				vec2 f = (q - vec2(0.14, 0.9)) * vec2(1.0, 1.32);
				float fork = inside(seg_d(f, vec2(0.0, -0.07), vec2(0.0, 0.06)) - 0.012);
				fork = max(fork, inside(seg_d(f, vec2(-0.035, 0.0), vec2(0.035, 0.0)) - 0.01));
				fork = max(fork, inside(seg_d(f, vec2(-0.035, 0.0), vec2(-0.035, 0.055)) - 0.009));
				fork = max(fork, inside(seg_d(f, vec2(0.035, 0.0), vec2(0.035, 0.055)) - 0.009));
				c = mix(c, vec3(1.0), fork);
				c = mix(c, vec3(1.0, 0.85, 0.85), (band(q.y - 0.9, 0.012) * step(0.3, q.x) * step(q.x, 0.86)) * 0.8);
			}
			// the photo
			vec2 ph = (q - vec2(0.27, 0.53)) / vec2(0.2, 0.2);
			if (abs(ph.x) < 1.0 && abs(ph.y) < 1.0) {
				vec3 pc = vec3(0.86, 0.84, 0.88);
				float face = inside(length(ph / vec2(0.5, 0.62) - vec2(0.0, -0.1)) - 1.0);
				float hair = inside(length(ph / vec2(0.6, 0.45) - vec2(0.0, 0.55)) - 1.0) + inside(length(ph - vec2(0.0, 0.86)) - 0.24);
				float horns = inside(seg_d(ph, vec2(-0.3, 0.6), vec2(-0.46, 0.98)) - 0.07) + inside(seg_d(ph, vec2(0.3, 0.6), vec2(0.46, 0.98)) - 0.07);
				float body = inside(length(ph / vec2(1.0, 0.5) - vec2(0.0, -1.9)) - 1.0);
				pc = mix(pc, vec3(0.37, 0.1, 0.18), body);
				pc = mix(pc, hair_col, clamp(hair, 0.0, 1.0));
				pc = mix(pc, skin_col, face);
				pc = mix(pc, vec3(0.55, 0.06, 0.1), clamp(horns, 0.0, 1.0));
				float eyes = inside(seg_d(vec2(abs(ph.x), ph.y), vec2(0.12, -0.04), vec2(0.28, -0.04)) - 0.03);
				float mouth = inside(seg_d(ph, vec2(-0.14, -0.4), vec2(0.16, -0.34)) - 0.025);
				pc = mix(pc, vec3(0.08, 0.03, 0.04), max(eyes, mouth) * face);
				c = mix(pc, vec3(0.6), band(max(abs(ph.x), abs(ph.y)) - 1.0, 0.03));
			}
			// the bars and the barcode
			float bars = band(q.y - 0.62, 0.025) * step(0.5, q.x) * step(q.x, 0.9);
			bars = max(bars, band(q.y - 0.51, 0.018) * step(0.5, q.x) * step(q.x, 0.82));
			bars = max(bars, band(q.y - 0.42, 0.018) * step(0.5, q.x) * step(q.x, 0.74));
			c = mix(c, vec3(0.3, 0.28, 0.3), bars * 0.8);
			float bc = step(0.5, h3(vec3(floor(q.x * 60.0), 3.0, 1.0))) * step(0.12, q.x) * step(q.x, 0.88) * step(0.09, q.y) * step(q.y, 0.24);
			bc *= 1.0 - smoothstep(0.3, 0.8, fwidth(q.x * 60.0));
			c = mix(c, vec3(0.1), bc);
			rough = 0.25;
			spec = 0.55;
		}
	} else if (part < 8.5) {
		// the skirt: charcoal wool with fine pale pinstripes, a seam down the back to a short vent; the turn-up inside
		c = skirt_col * (0.95 + 0.07 * n3(rp * vec3(500.0, 1500.0, 500.0)));
		float a = atan(rp.x, rp.z);
		float s = a * 0.2 / 0.011;
		float pin = band(fract(s) - 0.5, 0.025);
		pin *= 1.0 - smoothstep(0.2, 0.7, fwidth(s));
		c = mix(c, pin_col, pin * 0.45);
		float seam = band(rp.x, 0.0007) * step(rp.z, 0.0) * step(rp.y, 1.38);
		float vent = band(rp.x - 0.006, 0.0008) * step(rp.z, 0.0) * step(rp.y, 0.78);
		c = mix(c, skirt_col * 0.4, clamp(seam + vent, 0.0, 1.0) * 0.7);
		c *= 1.0 - 0.12 * smoothstep(0.7, 0.66, rp.y);
		if (vcol.a < 0.6 || !FRONT_FACING) { c = skirt_col * 0.45; }
		rough = 0.85;
		spec = 0.2;
		back = skirt_col * 0.2;
	} else if (part < 9.5) {
		// sheer black tights: her red showing through where they face you, black at the edges; a seam up the back
		vec3 sk = skin_col * 0.5;
		c = mix(sk, tights_col, clamp(0.45 + 0.6 * fres, 0.0, 1.0));
		float seam = band(UV.x - 0.5, 0.006) * step(0.15, rp.y);
		c = mix(c, tights_col * 0.6, seam * 0.9);
		rough = 0.45;
		spec = 0.5;
		rim = 0.3;
	} else if (part < 10.5) {
		// oxblood patent pumps: the top of the foot (in her tights) showing above the vamp; the heel; the bows
		float a = vcol.a;
		float vamp = 0.034 + 0.03 * smoothstep(0.07, -0.07, rp.z);
		if (a > 0.9 && rp.y > vamp && rp.z < 0.12 && rp.z > -0.075) {
			vec3 sk = skin_col * 0.5;
			c = mix(sk, tights_col, clamp(0.45 + 0.6 * fres, 0.0, 1.0));
			rough = 0.45;
			spec = 0.5;
		} else {
			c = shoe_col * (a < 0.4 ? 1.15 : 1.0);
			c = mix(c, shoe_hi_col, pow(fres, 3.0) * 0.35);
			if (a > 0.5 && a < 0.7) { c = shoe_col * 0.55; }
			rough = 0.1;
			spec = 0.8;
		}
	} else if (part < 11.5) {
		// the tail: her red, deepening toward the spade, a faint sheen
		float t = UV2.x;
		c = skin_col * (0.98 + 0.03 * n3(rp * 140.0));
		c = mix(c, skin_col * vec3(0.62, 0.42, 0.45), smoothstep(0.55, 1.0, t));
		back = mix(skin_col * vec3(0.55, 0.22, 0.16) * 0.4, vec3(0.42, 0.3, 0.3), smoothstep(1.7, 1.9, rp.y) * (1.0 - smoothstep(0.14, 0.22, abs(rp.x))));
		rough = 0.4;
		spec = 0.45;
		rim = 0.25;
	} else if (part < 12.5) {
		float a = vcol.a;
		if (a > 0.9) {
			// the board: brown hardboard, a faint fleck
			c = board_col * (0.9 + 0.12 * n3(rp * vec3(900.0, 300.0, 900.0)));
			rough = 0.55;
			spec = 0.3;
		} else if (a > 0.5) {
			c = metal_col * (0.8 + 0.3 * fres);
			metal = 0.85;
			rough = 0.28;
			spec = 0.6;
		} else if (a > 0.25 && UV.x > -0.5) {
			// the top form: a header box, ruled lines, check boxes, a signature line; DENIED stamped across, crooked
			vec2 q = vec2(UV.x, 1.0 - UV.y);
			c = paper_col;
			float lines = band(fract(q.y * 18.0) - 0.5, 0.03) * step(q.y, 0.7) * step(0.08, q.y) * step(0.07, q.x) * step(q.x, 0.93);
			lines *= 1.0 - smoothstep(0.3, 0.8, fwidth(q.y * 18.0));
			c = mix(c, rule_col, lines * 0.6);
			vec2 hb = abs(q - vec2(0.5, 0.82)) - vec2(0.42, 0.06);
			c = mix(c, vec3(0.35), band(max(hb.x, hb.y), 0.004) * 0.7);
			float boxes = band(max(abs(q.x - 0.12), abs(fract(q.y * 6.0) - 0.5) / 6.0) - 0.018, 0.0035) * step(q.y, 0.66) * step(0.12, q.y);
			c = mix(c, vec3(0.35), boxes * 0.6);
			// (the stamp: rotated a little, red, patchy)
			vec2 sq = q - vec2(0.5, 0.48);
			float ang = 0.22;
			sq = mat2(vec2(cos(ang), -sin(ang)), vec2(sin(ang), cos(ang))) * sq;
			vec2 st = sq / vec2(0.86, 0.3) + vec2(0.5);
			if (st.x > 0.0 && st.x < 1.0 && st.y > 0.0 && st.y < 1.0) {
				c = mix(c, ink_col, denied(vec2(1.0 - st.x, st.y), 7.0) * 0.88);   // (Dec 13: it read mirrored)
			}
			rough = 0.85;
			spec = 0.15;
		} else {
			// the sheets under it (and their edges)
			c = paper_col * 0.93;
			rough = 0.85;
			spec = 0.15;
		}
	} else {
		float a = vcol.a;
		if (a > 0.7) {
			// the handle: varnished wood, its grain along it; the knob the same, a gold band where they meet
			float g = n3(vec3(rp.x * 300.0, rp.y * 300.0, rp.z * 40.0));
			c = wood_col * (0.8 + 0.3 * g);
			rough = 0.3;
			spec = 0.55;
		} else if (a > 0.35) {
			c = rubber_col * (0.95 + 0.1 * fres);
			rough = 0.5;
			spec = 0.3;
		} else {
			// the rubber face: red ink on it, the word raised backwards (you'd read it on the page)
			c = ink_col * 0.55;
			if (UV.x > -0.5) {
				vec2 q = vec2(UV.x, UV.y);     // (Dec 13: backwards as you look at the rubber, as a stamp is)
				vec2 st = (q - vec2(0.5)) / vec2(0.96, 0.75) + vec2(0.5);
				float w = denied(st, 3.0);
				c = mix(c, ink_col, w);
			}
			rough = 0.6;
			spec = 0.25;
		}
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2));
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.5;
}
"""
