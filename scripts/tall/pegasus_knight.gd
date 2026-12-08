# The Pegasus Knight angel (Ted, Dec 8: "Hellhounds vs Pegasi?"; her twin is the Hellhound, hellhound.gd; concepts in
# tools/previews/concepts/beasts/pegasus_knight_*.png, mood only). A winged horse can't play on the game's two-legged
# skeleton, so she is an angel cavalier who carries the pegasus in her look: noble and warm, with a touch of whimsy.
#   - head (pegasus_knight_head.gd): an original face, silver-white hair framing it; an open-faced silver helm shaped
#     like a winged horse's head (a horse's face plate down her brow, two upright ears, small gold wings at the temples)
#     with a long white mane plume down her back that sways on helper bones of its own (H.ManeSway);
#   - a silver breastplate moulded to her figure, a sky-blue enamel plackart under the bust edged in gold, a gold
#     winged horseshoe on her upper chest; a gorget in two lames; layered pauldrons, their lower edges scalloped like
#     feather tips, sky-blue enamel lames under a silver cap; fine mail on her arms (the figure's contoured arms),
#     couters, vambraces with an enamel panel; silver-white gloves;
#   - a small round shield on her left forearm (rigid on lowerarm.l), sky-blue enamel with a gold winged horse rearing
#     on it, a silver and gold rim; a leather belt with a gold boss;
#   - a short skirt of layered feather plates (sky-blue enamel below, silver above, gold-edged), each plate riding the
#     hips at its top and its own thigh toward its tip, so they part over a stride like a bird's feathers;
#   - armoured legs: mail, cuisses, knee cops with a gold horseshoe, greaves with a gold ridge; white horsehair
#     feathering over each ankle (like a heavy horse's), and gold hooves for sabatons (a silver horseshoe on each sole);
#   - crown (crown()): her own halo, a gold ring with two little feathered wings that flutter (pegasus_halo);
#   - wings (wings()): big white angel wings with a silver-blue sheen, in span sections (Arm, Forearm, Hand) for the
#     articulated wing system (built as lightkeeper.gd's / guardian_paladin.gd's).
# Her figure is tall_figure.gd's (F): everything on the body is placed with F's surface helpers and skinned by F.rule.
# Model space at rest (tall_kit.gd: KayKit units, +Z her front, +X her left, the T-pose), skinned by K's Bag. One shader
# paints the body from each vertex's rest position and part id.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const H = preload("res://scripts/tall/pegasus_knight_head.gd")
const NAME := "PegasusKnight"
const LABEL := "Pegasus Knight"
const ROLE := "angel"
const CROWN := "pegasus_halo"
const CROWN_LABEL := "Winged halo"

# Her crouch (TallRig.crouch): a knight's crouch, the feather plates riding her thighs.
const CROUCH := {
	"bends": {
		"upperleg.l": [Vector3.RIGHT, -32.0], "upperleg.r": [Vector3.RIGHT, -32.0],
		"lowerleg.l": [Vector3.RIGHT, 58.0], "lowerleg.r": [Vector3.RIGHT, 58.0],
		"foot.l": [Vector3.RIGHT, -26.0], "foot.r": [Vector3.RIGHT, -26.0],
		"spine": [Vector3.RIGHT, 14.0], "chest": [Vector3.RIGHT, 8.0], "head": [Vector3.RIGHT, -14.0],
	},
	"drop": 0.115,
}

# Colours as seen (the shaders turn them linear). Her skin is her head's (H.PALETTE).
const PALETTE := {
	"skin": "#f7dfcf",
	"silver": "#dde3ec", "silver_dark": "#576276", "silver_hi": "#ffffff",
	"gold": "#f0c15a", "gold_light": "#ffe9a8", "gold_dark": "#9a6a1e",
	"enamel": "#7fb8ee", "enamel_dark": "#355f9c",
	"mail": "#b4bcc9", "mail_dark": "#4e5666",
	"glove": "#eef0f4", "leather": "#6b4a33", "leather_dark": "#33231a",
	"hair": "#f4f6fa", "hair_shade": "#b9c3d3", "hoof_dark": "#3a404d",
}

# Part ids (CUSTOM0.w)
const P_SKIN := 0.0
const P_MAIL := 1.0       # fine mail (the torso, arms and thighs under the plate)
const P_PLATE := 2.0      # silver plate: COLOR.a says which (A_*); UV across / along it where it matters
const P_GOLD := 3.0       # polished gold: rims, rolls, the emblem, bosses
const P_ENAMEL := 4.0     # sky-blue enamel plate (gold-edged by UV.y)
const P_GLOVE := 5.0
const P_FEATHER := 6.0    # a skirt plate: UV (across -1..1, along 0..1); COLOR.a 1 enamel (the lower tier), 0.5 silver
const P_HOOF := 7.0       # the gold hooves (by rest position: the dark hoof wall at the sole, the horseshoe under it)
const P_TUFT := 8.0       # the white horsehair over the ankles (UV: round, down)
const P_SHIELD := 9.0     # the shield's face (UV: -1..1, its emblem's up toward the elbow)
const P_LEATHER := 10.0   # straps, the belt, the shield's back

const A_CUIRASS := 1.0
const A_CAP := 0.9        # a pauldron's cap
const A_LAME := 0.8       # a gorget lame (gold-edged along UV.y 0)
const A_VAMB := 0.7       # a vambrace
const A_COP := 0.6        # couters and knee cops (gold-rimmed by UV.y)
const A_CUISSE := 0.5
const A_GREAVE := 0.4

static var _cache := {}


# ================================================================ the pieces Characters asks for

static func _figure() -> void:
	F.use_cup(F.CUP_C)
	F.use_open(-1.0)


static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	H.ManeSway.ensure_bones(sk)    # (before the first K.put makes the skin, whichever slot comes first)
	_figure()
	_add(sk, slot, role, skin_hex)
	F.use_cup(F.CUP_C)
	F.use_open(-1.0)


static func _add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var skin := skin_hex if skin_hex != "" else str(PALETTE["skin"])
	match slot:
		"head":
			var pal := {}
			if skin_hex != "":
				pal["skin"] = skin_hex
			H.add(sk, role, pal)
		"upper":
			K.put(sk, "Pegasus_Body", _body_mesh(), material(skin, false))
			K.put(sk, "Pegasus_Armour", _armour_mesh(), material(skin, false))
		"lower":
			K.put(sk, "Pegasus_Legs", _legs_mesh(), material(skin, false))
			K.put(sk, "Pegasus_Skirt", _skirt_mesh(), material(skin, true))


static func hull() -> PackedVector3Array:
	return H.hull()


# ================================================================ small helpers

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


# A round tube along a closed loop (no point repeated), its section's up away from `up_of(p)`.
static func _loop_tube(b, path: Array, up_of: Callable, sides: int, r: float) -> void:
	var n := path.size()
	var rings := []
	for i in n + 1:
		var k := i % n
		var p: Vector3 = path[k]
		var t: Vector3 = ((path[(k + 1) % n] as Vector3) - (path[(k + n - 1) % n] as Vector3)).normalized()
		var up: Vector3 = up_of.call(p)
		up = (up - t * up.dot(t)).normalized()
		var sd := t.cross(up).normalized()
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			ring.append(p + (sd * cos(a) + up * sin(a)) * r)
		rings.append(ring)
	b.tube(rings, false)


# A domed round boss facing n (a shallow dome with a rolled edge).
static func _boss(b, c: Vector3, n: Vector3, r: float, h: float, segs := 16) -> void:
	var t1 := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var t2 := t1.cross(n).normalized()
	var prof := [[0.0, 1.0], [0.35, 0.95], [0.65, 0.8], [0.86, 0.55], [1.0, 0.15], [1.0, -0.2]]
	var rows := []
	for k in prof.size():
		var row := []
		for j in segs:
			var a := TAU * j / segs
			row.append(c + (t1 * cos(a) + t2 * sin(a)) * float(prof[k][0]) * r + n * float(prof[k][1]) * h)
		rows.append(row)
	var below := c - n * r
	b.grid(rows, func(p: Vector3) -> Vector3: return p - below, true)


# ================================================================ the body under the armour: mail, gloves

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(F.rule())
	b.paint(Color(1, 1, 1), P_MAIL)
	F.torso(b, 34, 1.0)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1), P_MAIL)
		F.arm(b, side, P_MAIL, 16)
		b.group()
		b.paint(Color(1, 1, 1), P_GLOVE)
		F.hand(b, side)
	_cache["body"] = F.true_normals(b, b.commit())
	return _cache["body"]


# ================================================================ the armour

static func _armour_mesh() -> ArrayMesh:
	if _cache.has("armour"):
		return _cache["armour"]
	var b := K.Bag.new()
	b.use(F.rule())
	_cuirass(b)
	_gorget(b)
	_emblem(b)
	_belt(b)
	for side: float in [-1.0, 1.0]:
		_pauldron(b, side)
		_couter(b, side)
		_vambrace(b, side)
	_shield(b)
	_cache["armour"] = b.commit()
	return _cache["armour"]


# The breastplate's top edge by the angle round her: up under her collarbones front and back, scooped under each arm.
static func _cuirass_top(a: float) -> float:
	var from_side := acos(absf(cos(a)))
	return lerpf(1.868, 1.712, smoothstep(1.32, 0.72, from_side))


const CUIRASS_Y0 := 1.335


# How far out the breastplate stands: close over the bust and back, flaring a little over the hips at its foot.
static func _cuirass_d(y: float) -> float:
	return 0.0105 + 0.0065 * smoothstep(1.41, CUIRASS_Y0, y)


static func _cuirass(b) -> void:
	b.group()
	b.paint(Color(1, 1, 1, A_CUIRASS), P_PLATE)
	var segs := 48
	var ny := 24
	var rows := []
	var uvs := []
	for i in ny:
		var row := []
		var uvr := []
		for j in segs:
			var a := TAU * j / segs - PI * 0.5
			var y := lerpf(CUIRASS_Y0, _cuirass_top(a), float(i) / (ny - 1))
			row.append(F.torso_out(y, a, _cuirass_d(y), 1.0))
			uvr.append(Vector2(float(j) / segs, float(i) / (ny - 1)))
		rows.append(row)
		uvs.append(uvr)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.01), true, uvs)
	# gold rolls round its top edge (collar and armholes) and its foot
	for k in 2:
		b.group()
		b.paint(Color(1, 1, 1), P_GOLD)
		var path := []
		for j in segs:
			var a := TAU * j / segs - PI * 0.5
			var y := _cuirass_top(a) if k == 0 else CUIRASS_Y0
			path.append(F.torso_out(y, a, _cuirass_d(y) - 0.0008, 1.0))
		_loop_tube(b, path, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.01), 5, 0.0046)


# The gorget: two lames round the base of her neck, each over the one above's foot, gold-edged along their feet.
static func _gorget(b) -> void:
	var lames := [[1.848, 1.896, 0.0175], [1.886, 1.934, 0.0125]]
	for e: Array in lames:
		b.group()
		b.paint(Color(1, 1, 1, A_LAME), P_PLATE)
		var y0: float = e[0]
		var y1: float = e[1]
		var d: float = e[2]
		var prof := [[0.0, -0.004], [0.06, 0.0], [0.5, 0.0012], [0.94, 0.0], [1.0, -0.005]]
		var rings := []
		for pr: Array in prof:
			var y := lerpf(y0, y1, float(pr[0]))
			var ring := []
			for j in 40:
				var a := TAU * j / 40.0
				ring.append(F.torso_out(y, a, d * (1.0 - 0.18 * float(pr[0])) + float(pr[1]), 1.0))
			rings.append(ring)
		b.tube(rings, false)


# On her upper chest a gold winged horseshoe: the shoe opening upward (for luck), three small gold feathers fanning out
# either side of it, lying on the breastplate.
const EMBLEM_C := Vector2(0.0, 1.772)


static func _chest_at(q: Vector2, lift: float) -> Vector3:
	return F.torso_out(q.y, F.front_a(q.y, q.x), _cuirass_d(q.y) + lift, 1.0)


static func _emblem(b) -> void:
	var c := EMBLEM_C
	# the horseshoe: a U of flat gold bar, its heels a little turned out
	var pts := []
	for k in 25:
		var t := float(k) / 24.0
		var a := lerpf(-0.35, PI + 0.35, t)
		var r := Vector2(0.0215, 0.0235)
		pts.append(_chest_at(c + Vector2(cos(a) * r.x, -sin(a) * r.y + 0.004), 0.004))
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	b.sweep(pts, Vector3(0, 0, 1), 8, func(i: int, j: int) -> Vector2:
		var a := TAU * j / 8.0
		var t := float(i) / 24.0
		var w := 0.0052 * (1.0 + 0.25 * smoothstep(0.85, 1.0, absf(t * 2.0 - 1.0)))
		return Vector2(cos(a) * w, sin(a) * 0.0028), true)
	# the feathers
	for s: float in [-1.0, 1.0]:
		var fs := [[0.18, 0.058, 0.0085], [0.62, 0.052, 0.008], [1.05, 0.042, 0.0072]]
		for k in fs.size():
			var ang: float = fs[k][0]
			var len: float = fs[k][1]
			var hw: float = fs[k][2]
			var root := c + Vector2(0.024 * s, 0.006 + 0.004 * k)
			var dir := Vector2(cos(ang) * s, sin(ang))
			var perp := Vector2(-dir.y, dir.x)
			var rows := []
			var uvs := []
			for i in 9:
				var u := float(i) / 8.0
				var w := hw * (0.55 + 0.45 * smoothstep(0.0, 0.3, u)) * sqrt(maxf(1.0 - pow(maxf(u - 0.55, 0.0) / 0.45, 2.0), 0.0))
				w = maxf(w, 0.0004)
				var row := []
				var uvr := []
				for j in 5:
					var v := -1.0 + 2.0 * j / 4.0
					var q := root + dir * len * u + perp * w * v
					row.append(_chest_at(q, 0.0032 + 0.0018 * (1.0 - v * v) - 0.0012 * k))
					uvr.append(Vector2(v, u))
				rows.append(row)
				uvs.append(uvr)
			b.group()
			b.paint(Color(1, 1, 1), P_GOLD)
			b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x * 0.3, 0.0, 1.0), false, uvs)


# A leather belt over the breastplate's foot, a gold boss at its front.
const BELT_Y := 1.338


static func _belt(b) -> void:
	b.group()
	b.paint(Color(1, 1, 1), P_LEATHER)
	var rings := []
	for e in [[-0.021, 0.0175], [-0.018, 0.0225], [0.018, 0.0222], [0.021, 0.017]]:
		rings.append(F.torso_ring(BELT_Y + float(e[0]), 64, float(e[1]), 1.0))
	b.tube(rings, false)
	var c := F.torso_front(BELT_Y, 0.0, 0.0235, 1.0)
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	_boss(b, c, Vector3(0, 0, 1), 0.024, 0.009, 20)


# ---------------------------------------------------------------- the pauldrons: layered, scalloped like feather tips

# [x from, x to, off the arm at its top edge, at its lower edge, how far round from the top it reaches at its top and at
# its lower edge (radians), kind]
const PAULDRON := [
	[0.158, 0.305, 0.007, 0.05, 1.15, 1.95, A_CAP],
	[0.284, 0.362, 0.02, 0.05, 1.9, 1.9, A_LAME],
	[0.338, 0.414, 0.019, 0.044, 1.8, 1.8, A_LAME],
]
const CAP_KNEE := 0.4
const SCALLOP := 0.011     # how far the lower edge's feather tips reach past its hollows


static func _paul_d(r: Array, u: float, v: float) -> float:
	var along := u
	if float(r[6]) == A_CAP:
		along = 0.78 * minf(u / CAP_KNEE, 1.0) + 0.22 * maxf(u - CAP_KNEE, 0.0) / (1.0 - CAP_KNEE)
	return lerpf(float(r[2]), float(r[3]), along) * (1.0 - 0.3 * v * v)


# Its lower edge scalloped in five rounded feather tips across it.
static func _paul_x(r: Array, u: float, v: float) -> float:
	var tips := pow(absf(cos(v * PI * 1.25)), 0.7)
	return lerpf(float(r[0]), float(r[1]) + SCALLOP * tips, u)


static func _paul_pt(side: float, r: Array, u: float, v: float, lift := 0.0) -> Vector3:
	var reach := lerpf(float(r[4]), float(r[5]), u)
	return F.arm_point(side, _paul_x(r, u, v), v * reach, _paul_d(r, u, v) + lift)


static func _pauldron(b, side: float) -> void:
	var cx := Vector3(0.28 * side, F.ARM_Y, 0.0)
	for r: Array in PAULDRON:
		var cap := float(r[6]) == A_CAP
		b.group()
		if cap:
			b.paint(Color(1, 1, 1, A_CAP), P_PLATE)
		else:
			b.paint(Color(1, 1, 1, 1), P_ENAMEL)
		var nu := 9 if cap else 6
		var nv := 16
		var rows := []
		var uvs := []
		for i in nu + 1:
			var u := float(i) / nu
			var row := []
			var uvr := []
			for j in nv + 1:
				var v := -1.0 + 2.0 * j / nv
				row.append(_paul_pt(side, r, u, v))
				uvr.append(Vector2(v, u))
			rows.append(row)
			uvs.append(uvr)
		b.grid(rows, func(p: Vector3) -> Vector3: return p - cx, false, uvs)
		# a gold roll along its scalloped lower edge and down its sides
		b.group()
		b.paint(Color(1, 1, 1), P_GOLD)
		var u0 := 0.25 if cap else 0.1
		var path := []
		for j in 7:
			path.append(_paul_pt(side, r, lerpf(u0, 1.0, float(j) / 6.0), -1.0))
		for j in range(1, 33):
			path.append(_paul_pt(side, r, 1.0, -1.0 + 2.0 * j / 32.0))
		for j in range(1, 7):
			path.append(_paul_pt(side, r, lerpf(1.0, u0, float(j) / 6.0), 1.0))
		var clean := [path[0]]
		for p: Vector3 in path:
			if p.distance_to(clean[clean.size() - 1]) > 0.0042:
				clean.append(p)
		b.round_tube(clean, Vector3(0, 1, 0), 4, func(_t: float) -> float: return 0.0034, true)


# The couter: a rounded cop over the point of her elbow (behind it, as the arm hangs in the T-pose), gold-rimmed.
static func _couter(b, side: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1, A_COP), P_PLATE)
	var rows := []
	var uvs := []
	for i in 9:
		var t := float(i) / 8.0
		var x := lerpf(0.575, 0.68, t)
		var row := []
		var uvr := []
		for j in 13:
			var s := float(j) / 12.0
			var phi := -PI * 0.5 + lerpf(-1.25, 1.25, s)
			var e := maxf(absf(t * 2.0 - 1.0), absf(s * 2.0 - 1.0))
			row.append(F.arm_point(side, x, phi, 0.008 + 0.014 * (1.0 - e * e)))
			uvr.append(Vector2(s, 0.15 + 0.85 * pow(e, 4.0)))
		rows.append(row)
		uvs.append(uvr)
	var c := F.arm_center(side, 0.628)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - c, false, uvs)


# The vambrace: closed round the forearm, a rolled lip at the elbow end, flaring over the wrist; the shader puts a
# sky-blue enamel panel down its outside and gold bands at its ends.
const VAMB := [[0.668, 0.003], [0.672, 0.009], [0.68, 0.0118], [0.72, 0.0112], [0.8, 0.0112], [0.88, 0.0122], [0.93, 0.0145],
		[0.952, 0.0205], [0.962, 0.023], [0.968, 0.0185], [0.97, 0.007]]


static func _vambrace(b, side: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1, A_VAMB), P_PLATE)
	var rings := []
	for e: Array in VAMB:
		var ring := []
		for j in 20:
			ring.append(F.arm_point(side, float(e[0]), TAU * j / 20.0, float(e[1])))
		rings.append(ring)
	b.tube(rings, false)


# ---------------------------------------------------------------- the shield on her left forearm

const SH_X := 0.81          # its middle along the forearm
const SH_OFF := 0.066       # its back's middle out from the forearm's axis
const SH_TILT := 0.36       # turned toward her front from straight out to her side as the arm hangs
const SH_R := 0.142
const SH_DOME := 0.024
const SH_THICK := 0.009


# [middle, along the arm (toward the hand), across, out (its face)]
static func _sh_frame() -> Array:
	var n := Vector3(0.0, cos(SH_TILT), sin(SH_TILT))
	var ax := Vector3(1.0, 0.0, 0.0)
	var acr := n.cross(ax).normalized()
	return [F.arm_center(1.0, SH_X) + n * SH_OFF, ax, acr, n]


static func _sh_pt(q: Vector2, back: bool) -> Vector3:
	var fr := _sh_frame()
	var rr := minf(q.length(), 1.0)
	var dome := SH_DOME * (1.0 - rr * rr)
	var p: Vector3 = (fr[0] as Vector3) + (fr[1] as Vector3) * (-q.y * SH_R) + (fr[2] as Vector3) * (q.x * SH_R)
	return p + (fr[3] as Vector3) * (dome - (SH_THICK * (0.6 + 0.4 * (1.0 - rr)) if back else 0.0))


static func _shield(b) -> void:
	b.use(["lowerarm.l"])
	var fr := _sh_frame()
	var n: Vector3 = fr[3]
	var segs := 36
	for face in 2:
		var rings_n := 9 if face == 0 else 4
		b.group()
		b.paint(Color(1, 1, 1), P_SHIELD if face == 0 else P_LEATHER)
		var rows := []
		var uvs := []
		for i in rings_n + 1:
			var rr := float(i) / rings_n
			var row := []
			var uvr := []
			for j in segs:
				var a := TAU * j / segs
				var q := Vector2(cos(a), sin(a)) * maxf(rr, 0.002)
				row.append(_sh_pt(q, face == 1))
				uvr.append(q)
			rows.append(row)
			uvs.append(uvr)
		var nn := n if face == 0 else -n
		b.grid(rows, func(_p: Vector3) -> Vector3: return nn, true, uvs)
	# the rim: a gold roll round it, joining the faces
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	var path := []
	for j in segs:
		var a := TAU * j / segs
		var q := Vector2(cos(a), sin(a))
		path.append((_sh_pt(q, false) + _sh_pt(q, true)) * 0.5)
	var c0: Vector3 = fr[0]
	_loop_tube(b, path, func(p: Vector3) -> Vector3: return p - c0, 6, 0.0082)
	# the straps round her forearm (over the vambrace)
	b.use(F.rule())
	for x: float in [0.75, 0.875]:
		b.group()
		b.paint(Color(1, 1, 1), P_LEATHER)
		var rings := []
		for e in [[-0.013, 0.0108], [-0.011, 0.0148], [0.011, 0.0148], [0.013, 0.0108]]:
			var ring := []
			for j in 22:
				ring.append(F.arm_point(1.0, x + float(e[0]), TAU * j / 22.0, float(e[1])))
			rings.append(ring)
		b.tube(rings, false)


# ================================================================ the skirt: layered feather plates (two-sided)

const SK_N := 14             # plates in each tier
const TIERS := [
	# [top, hem at the front, hem at the back, off the body at the top, at the hem, lift of the tier, half width (share
	#  of a plate's angle), kind (COLOR.a), offset round (share of a plate)]
	[1.3, 0.955, 0.935, 0.012, 0.034, 0.0, 1.38, 1.0, 0.0],
	[1.338, 1.135, 1.125, 0.016, 0.03, 0.0105, 1.34, 0.5, 0.5],
]


# The thighs' (and the seat's) outline at height y round a centre at z = 0 (Vector2(x, z), convex).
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


const FIT_TO := 1.2


# A point of the skirt at height y, th round from her front toward her left, `ease` off her: fitted to her own shape at
# the top, round her hips and thighs below.
static func _skirt_pt(y: float, th: float, ease: float, hulls: Dictionary) -> Vector3:
	var fit := F.torso_th(maxf(y, F.HIP_Y - 0.02), th, ease, 1.0)
	fit.y = y
	if y >= FIT_TO:
		return fit
	var key := snappedf(y, 0.005)
	if not hulls.has(key):
		hulls[key] = _hull_ring(key)
	var zc := -0.008
	var r := _hull_r(hulls[key], th, zc) + ease
	var low := Vector3(sin(th) * r, y, zc + cos(th) * r)
	return fit.lerp(low, smoothstep(FIT_TO, FIT_TO - 0.1, y))


# A plate's weights: her trunk's where it hangs (as the body under it), easing onto its own thigh toward its tip, more
# in front (where the thigh swings under it) than behind.
static func _plate_rule(thc: float) -> Callable:
	var leg := "upperleg.l" if sin(thc) >= 0.0 else "upperleg.r"
	var share := lerpf(0.92, 0.5, smoothstep(0.7, 2.7, absf(wrapf(thc, -PI, PI))))
	return func(p: Vector3) -> Dictionary:
		var trunk := F.body_weights(Vector3(p.x, maxf(p.y, 1.2), p.z))
		var s := share * smoothstep(1.27, 0.97, p.y)
		var out := {}
		for k in trunk:
			out[k] = float(trunk[k]) * (1.0 - s)
		out[leg] = float(out.get(leg, 0.0)) + s
		return F._top4(out)


static func _skirt_mesh() -> ArrayMesh:
	if _cache.has("skirt"):
		return _cache["skirt"]
	var b := K.Bag.new()
	var hulls := {}
	for tier: Array in TIERS:
		for k in SK_N:
			var thc := TAU * (float(k) + 0.5 + float(tier[8])) / SK_N - PI
			var back := smoothstep(1.2, 2.8, absf(wrapf(thc, -PI, PI)))
			var hem := lerpf(float(tier[1]), float(tier[2]), back)
			var half := PI / SK_N * float(tier[6])
			# (alternate plates a hair further out, so neighbours overlap like feathers, never in one plane)
			var lift := float(tier[5]) + (0.0034 if k % 2 == 1 else 0.0)
			b.use(_plate_rule(thc))
			b.group()
			b.paint(Color(1, 1, 1, float(tier[7])), P_FEATHER)
			var rows := []
			var uvs := []
			var nu := 8
			var nv := 7
			for i in nu + 1:
				var u := float(i) / nu
				var y := lerpf(float(tier[0]), hem, u)
				# a feather's outline: a little narrower at its root, a rounded tip
				var w := half * (0.86 + 0.14 * smoothstep(0.0, 0.35, u)) * sqrt(maxf(1.0 - pow(maxf(u - 0.62, 0.0) / 0.38, 2.0), 0.0))
				w = maxf(w, half * 0.02)
				var ease := lerpf(float(tier[3]), float(tier[4]), smoothstep(0.0, 1.0, u)) + lift
				var row := []
				var uvr := []
				for j in nv:
					var v := -1.0 + 2.0 * j / (nv - 1)
					# (domed across, its edges turned down a little: it shows a thickness edge-on)
					var dome := 0.0035 * (1.0 - v * v) - 0.002 * pow(absf(v), 6.0)
					row.append(_skirt_pt(y, thc + v * w, ease + dome, hulls))
					uvr.append(Vector2(v * w / half, u))
				rows.append(row)
				uvs.append(uvr)
			b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), false, uvs)
	# the horsehair feathering over each ankle
	b.use(F.rule())
	for side: float in [-1.0, 1.0]:
		_tuft(b, side)
	_cache["skirt"] = b.commit()
	return _cache["skirt"]


# White horsehair over the ankle, like a heavy horse's feathering: a soft flared skirt of hair from round the foot of
# the greave down over the top of the hoof, longest behind, its hem in locks.
static func _tuft(b, side: float) -> void:
	for layer in 2:
		b.group()
		b.paint(Color(1, 1, 1, 1.0 - 0.3 * layer), P_TUFT)
		var segs := 24
		var rows := []
		var uvs := []
		var nr := 5
		for i in nr + 1:
			var t := float(i) / nr
			var row := []
			var uvr := []
			for j in segs + 1:
				var a := TAU * j / segs
				var behind := 0.5 - 0.5 * cos(a)       # 0 in front .. 1 behind
				var hem := 0.112 - 0.022 * behind + 0.007 * sin(a * 9.0 + side) * (1.0 - 0.4 * layer)
				var y := lerpf(0.21 - 0.012 * layer, hem, t)
				var d := 0.016 + 0.004 * layer + (0.028 + 0.012 * behind) * pow(t, 1.4)
				row.append(F.leg_point(side, maxf(y, 0.12), a, d) + Vector3(0.0, y - maxf(y, 0.12), 0.0))
				uvr.append(Vector2(float(j) / segs, t))
			rows.append(row)
			uvs.append(uvr)
		var c := F.leg_center(side, 0.16)
		b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x - c.x, 0.0, p.z - c.z), false, uvs)


# ================================================================ legs: mail, cuisses, knee cops, greaves, hooves

static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(F.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1), P_MAIL)
		F.leg_tube(b, side, F.LEG_TOP, 0.56, 0.0, 16, true)
		_cuisse(b, side)
		_greave(b, side)
		_knee_cop(b, side)
		b.use(_hoof_rule)
		_hoof(b, side)
		b.use(F.rule())
	_cache["legs"] = b.commit()
	return _cache["legs"]


# The cuisse: a shaped plate over the front and outside of the thigh, from under the skirt to the knee.
static func _cuisse_d(y: float, a: float) -> float:
	var t := clampf((1.0 - y) / 0.27, 0.0, 1.0)
	return 0.0105 + 0.005 * g(a - 0.35, 0.75) * sin(PI * minf(t * 1.15, 1.0))


static func _cuisse(b, side: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1, A_CUISSE), P_PLATE)
	var rows := []
	var uvs := []
	for i in 12:
		var t := float(i) / 11.0
		var y := lerpf(1.0, 0.735, t)
		var row := []
		var uvr := []
		for j in 17:
			var s := float(j) / 16.0
			var a := lerpf(-1.4, 2.1, s)
			row.append(F.leg_point(side, y, a, _cuisse_d(y, a) - 0.0028 * pow(absf(s * 2.0 - 1.0), 6.0)))
			uvr.append(Vector2(s * 2.0 - 1.0, t))
		rows.append(row)
		uvs.append(uvr)
	var lc := F.leg_center(side, 0.87)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x - lc.x, 0.0, p.z - lc.z), false, uvs)


# The greave: closed round the calf, a soft keel down the shin, flared over the ankle (its foot inside the hoof).
static func _greave_d(y: float, a: float) -> float:
	var keel := 0.005 * g(wrapf(a, -PI, PI), 0.3)
	return 0.0115 + 0.0028 * g(y - 0.2, 0.05) + keel + 0.004 * smoothstep(0.17, 0.12, y)


static func _greave(b, side: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1, A_GREAVE), P_PLATE)
	var rows := []
	for y: float in F.leg_ys(0.6, 0.11):
		var row := []
		for j in 18:
			var a := TAU * j / 18.0
			row.append(F.leg_point(side, y, a, _greave_d(y, a)))
		rows.append(row)
	b.tube(rows, false)
	# a gold ridge down the shin
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	var ridge := []
	for k in 14:
		var y := lerpf(0.575, 0.2, k / 13.0)
		ridge.append(F.leg_point(side, y, 0.0, _greave_d(y, 0.0) + 0.0008))
	b.round_tube(ridge, Vector3(side, 0, 0), 6, func(t: float) -> float: return 0.003 * (1.0 - 0.35 * t))
	# a gold band round its top
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	var brows := []
	for e in [[0.574, -0.002], [0.579, 0.0022], [0.594, 0.0022], [0.599, -0.002]]:
		var row := []
		for j in 18:
			var a := TAU * j / 18.0
			row.append(F.leg_point(side, float(e[0]), a, _greave_d(float(e[0]), a) + float(e[1])))
		brows.append(row)
	var bc := F.leg_center(side, 0.587)
	b.grid(brows, func(p: Vector3) -> Vector3: return Vector3(p.x - bc.x, 0.0, p.z - bc.z), true)


# The knee cop: a domed plate over the knee, gold-rimmed, a gold horseshoe standing on its point (opening up, for luck);
# a lame below it over the top of the greave.
static func _knee_cop(b, side: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1, A_COP), P_PLATE)
	var rows := []
	var uvs := []
	for i in 10:
		var t := float(i) / 9.0
		var y := lerpf(0.712, 0.55, t)
		var row := []
		var uvr := []
		for j in 15:
			var s := float(j) / 14.0
			var a := lerpf(-1.45, 1.45, s)
			var e := maxf(absf(t * 2.0 - 1.0) * 0.9, absf(s * 2.0 - 1.0))
			row.append(F.leg_point(side, y, a, 0.021 + 0.012 * (1.0 - e * e)))
			uvr.append(Vector2(s, 0.15 + 0.85 * pow(e, 3.5)))
		rows.append(row)
		uvs.append(uvr)
	var c := F.leg_center(side, 0.63) - Vector3(0, 0, 0.03)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - c, false, uvs)
	# the horseshoe
	var pts := []
	for k in 19:
		var tt := float(k) / 18.0
		var an := lerpf(-0.4, PI + 0.4, tt)
		var y := 0.632 - sin(an) * 0.022
		var a := cos(an) * 0.32
		pts.append(F.leg_point(side, y, a, 0.0335 * (1.0 - 0.2 * pow(a / 0.5, 2.0)) + 0.0018))
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	b.sweep(pts, Vector3(0, 0, 1), 6, func(_i: int, j: int) -> Vector2:
		var an := TAU * j / 6.0
		return Vector2(cos(an) * 0.0045, sin(an) * 0.0024), true)
	# the lame below
	b.group()
	b.paint(Color(1, 1, 1, A_LAME), P_PLATE)
	var lrows := []
	var luvs := []
	for i in 5:
		var t := float(i) / 4.0
		var y := lerpf(0.566, 0.53, t)
		var row := []
		var uvr := []
		for j in 15:
			var s := float(j) / 14.0
			var a := lerpf(-1.25, 1.25, s)
			row.append(F.leg_point(side, y, a, 0.0185 + 0.002 * sin(PI * t) - 0.003 * pow(absf(s * 2.0 - 1.0), 6.0)))
			uvr.append(Vector2(s, 1.0 - t))
		lrows.append(row)
		luvs.append(uvr)
	var lc := F.leg_center(side, 0.55)
	b.grid(lrows, func(p: Vector3) -> Vector3: return Vector3(p.x - lc.x, 0.0, p.z - lc.z), false, luvs)


# The hooves: rigid on the foot (the toes' share given to the foot, so the hoof never creases), the ankle blended as
# the greave is.
static func _hoof_rule(p: Vector3) -> Dictionary:
	var w := F.body_weights(p)
	var out := {}
	for k in w:
		var key := str(k).replace("toes.", "foot.")
		out[key] = float(out.get(key, 0.0)) + float(w[k])
	return out


# A gold hoof for a sabaton: a rounded, blunt-fronted shell over the whole foot, the leg (in its greave) going down into
# its top at the ankle, its front wall steep and round in plan, a flat sole. Sections across the foot heel to toe, each
# a D: flat below, rounded over the top.
const HOOF_H := [[-0.104, 0.05], [-0.088, 0.096], [-0.06, 0.122], [-0.02, 0.124], [0.05, 0.112], [0.11, 0.1], [0.155, 0.088]]
const HOOF_W := 0.05


static func _hoof_w(z: float) -> float:
	var w := (HOOF_W + 0.004 * g(z - 0.09, 0.08)) * lerpf(0.86, 1.0, smoothstep(-0.09, 0.06, z))
	if z > 0.1:
		w *= sqrt(maxf(1.0 - pow((z - 0.1) / 0.062, 2.0), 0.0))
	if z < -0.078:
		w *= sqrt(maxf(1.0 - pow((z + 0.078) / 0.03, 2.0), 0.0))
	return maxf(w, 0.0015)


static func _hoof(b, side: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1), P_HOOF)
	var x0 := F.HIP_X * side
	var rings := []
	var zs := []
	var n := 22
	for i in n + 1:
		var t := float(i) / n
		# (closer together at the two rounded ends)
		zs.append(lerpf(-0.108, 0.162, 0.5 - 0.5 * cos(PI * t)))
	var secn := 16
	for z: float in zs:
		var w := _hoof_w(z)
		var h := K.curve(HOOF_H, clampf(z, -0.104, 0.155)) * (0.35 + 0.65 * sqrt(clampf(w / HOOF_W, 0.0, 1.0)))
		var ring := []
		for j in secn:
			var a := TAU * j / secn
			var ca := cos(a)
			var sa := sin(a)
			var y := 0.003 + (h - 0.003) * pow(maxf(sa, 0.0), 0.5)
			# (the wall flares a little toward the ground, as a hoof's does)
			var x := w * signf(ca) * pow(absf(ca), 0.7) * (1.0 + 0.14 * (1.0 - clampf(y / maxf(h, 0.01), 0.0, 1.0)))
			ring.append(Vector3(x0 + x, y, z))
		rings.append(ring)
	b.tube(rings, true)


# ================================================================ her crown: a gold halo with two little wings

const HALO_R := 0.158
const HALO_CLEAR := 0.075      # its underside over the top of the helm (head-bone units)
const HALO_TILT := -0.2


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "PegasusHalo"
	var top := -INF
	var rx := 0.0
	var z0 := INF
	var z1 := -INF
	for p in hull_pts:
		top = maxf(top, p.y)
	for p in hull_pts:
		if p.y > top - 0.08:
			rx = maxf(rx, absf(p.x))
			z0 = minf(z0, p.z)
			z1 = maxf(z1, p.z)
	if hull_pts.is_empty() or rx == 0.0:
		top = 0.38
		rx = 0.12
		z0 = 0.0
		z1 = 0.0
	var k := clampf(rx / 0.13, 0.6, 2.2)
	var holder := Node3D.new()
	holder.name = "Ring"
	holder.position = Vector3(0, top + HALO_CLEAR * k, (z0 + z1) * 0.5 - 0.02 * k)
	holder.rotation.x = HALO_TILT
	holder.scale = Vector3.ONE * k
	n.add_child(holder)
	var mi := MeshInstance3D.new()
	mi.name = "Halo"
	mi.mesh = _halo_mesh()
	mi.material_override = K.material("pegasus_halo", HALO_SHADER.replace("$R", "%.4f" % HALO_R), {"gold_col": Color(PALETTE["gold"]),
			"light_col": Color(PALETTE["gold_light"]), "sky_col": Color("#bfe0ff")})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(mi)
	return n


# The halo in its own frame (the ring in the xz plane round the origin): a rolled gold ring, and at either side a little
# wing of five gold feathers fanning up and out (part 1; COLOR.r its side, UV.y along each feather).
static func _halo_mesh() -> ArrayMesh:
	if _cache.has("halo"):
		return _cache["halo"]
	var b := K.Bag.new()
	b.use(["head"])
	var segs := 44
	var rows := []
	for i in 8:
		var a := TAU * i / 7.0
		var row := []
		for j in segs:
			var ph := TAU * j / segs
			var radial := Vector3(cos(ph), 0.0, sin(ph))
			row.append(radial * (HALO_R + cos(a) * 0.0115) + Vector3(0, sin(a) * 0.009, 0))
		rows.append(row)
	b.group()
	b.paint(Color(0, 0, 0, 1), 0.0)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - Vector3(p.x, 0.0, p.z).normalized() * HALO_R, true)
	for side: float in [-1.0, 1.0]:
		var root := Vector3(side * (HALO_R + 0.004), 0.0, 0.0)
		var fs := [[0.12, 0.1], [0.42, 0.112], [0.72, 0.104], [1.02, 0.088], [1.3, 0.066]]
		for k in fs.size():
			var ang: float = fs[k][0]
			var L: float = fs[k][1]
			var dir := Vector3(side * cos(ang), sin(ang), -0.12).normalized()
			var path := K.spline([root, root + dir * L * 0.5 + Vector3(0, 0.006, 0), root + dir * L + Vector3(0, 0.016, 0) * (1.0 - float(k) / 4.0)], 10)
			var pn := path.size()
			b.group()
			b.paint(Color(0.5 + 0.5 * side, 0, 0, 1), 1.0)
			b.sweep(path, Vector3(0, 0, 1), 6, func(i: int, j: int) -> Vector2:
				var s := float(i) / (pn - 1)
				var w := 0.0125 * (0.55 + 0.45 * smoothstep(0.0, 0.3, s)) * sqrt(maxf(1.0 - pow(maxf(s - 0.55, 0.0) / 0.45, 2.0), 0.0)) + 0.0006
				var an := TAU * j / 6.0
				return Vector2(cos(an) * w, sin(an) * 0.0028), true)
		b.group()
		b.paint(Color(0.5 + 0.5 * side, 0, 0, 1), 0.0)
		b.blob(root, 6, 10, func(q: Vector3) -> Vector3: return q * 0.014)
	_cache["halo"] = b.commit_rigid()
	return _cache["halo"]


const HALO_SHADER := """
shader_type spatial;
render_mode diffuse_burley, cull_disabled;
uniform vec3 gold_col; uniform vec3 light_col; uniform vec3 sky_col;
varying float pt;
varying vec2 uvv;
void vertex() {
	pt = CUSTOM0.w;
	uvv = UV;
	// the little wings flutter (each about its root at the ring's side, up and down out of step a little), and the
	// whole halo bobs gently
	if (CUSTOM0.w > 0.5) {
		float side = COLOR.r > 0.5 ? 1.0 : -1.0;
		float a = side * (0.22 * sin(TIME * 5.2 + side * 0.4) + 0.08);
		vec3 root = vec3(side * ($R + 0.004), 0.0, 0.0);
		vec3 p = VERTEX - root;
		mat2 r = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
		p.xy = r * p.xy;
		NORMAL.xy = r * NORMAL.xy;
		VERTEX = root + p;
	}
	VERTEX.y += 0.008 * sin(TIME * 1.6);
}
void fragment() {
	vec3 rr = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float sky = smoothstep(-0.2, 0.6, rr.y);
	vec3 col = mix(gold_col, light_col, 0.25 + 0.35 * sky);
	float glow = 0.4;
	if (pt > 0.5) {
		// the feathers: paler toward their tips, a breath of sky blue at the very ends
		col = mix(col, light_col, uvv.y * 0.6);
		col = mix(col, sky_col, smoothstep(0.75, 1.0, uvv.y) * 0.35);
		glow = 0.35 + 0.3 * uvv.y;
	}
	ALBEDO = pow(col, vec3(2.2));
	METALLIC = 0.3;
	ROUGHNESS = 0.5;
	SPECULAR = 0.25;
	EMISSION = pow(col, vec3(2.2)) * glow;
}
"""


# ================================================================ wings: white, a silver-blue sheen (articulated sections)

const WING_ROOT := Vector3(0.085, 1.70, -0.15)
const WING_SCALE := 1.32
const G_ELBOW := Vector2(0.2, 0.3)
const G_WRIST := Vector2(0.44, 0.64)
const G_HAND := Vector2(0.66, 0.59)
const T_WRIST := 2.0 / 3.0


static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var mat := K.material("pegasus_wing", WING_SHADER, {"white_col": Color("#fbfcfe"), "shade_col": Color("#d3dae6"),
			"under_col": Color("#e8edf5"), "sheen_col": Color("#9cc8f4"), "silver_col": Color("#c9d3e2"),
			"gold_col": Color(PALETTE["gold"])})
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(WING_ROOT.x * side, WING_ROOT.y, WING_ROOT.z)
		n.add_child(wing)
		var meshes := _wing_meshes(side)
		var joints := [Vector3.ZERO, _wj(G_ELBOW, side), _wj(G_WRIST, side)]
		var parent: Node3D = wing
		var at := Vector3.ZERO
		for k in 3:
			var sec := Node3D.new()
			sec.name = ["Arm", "Forearm", "Hand"][k]
			sec.position = (joints[k] as Vector3) - at
			at = joints[k]
			parent.add_child(sec)
			var mi := MeshInstance3D.new()
			mi.name = "Feathers"
			mi.mesh = meshes[k]
			mi.material_override = mat
			mi.position = -(joints[k] as Vector3)
			sec.add_child(mi)
			parent = sec
	return n


static func _wj(q: Vector2, side: float) -> Vector3:
	return _wing_warp(Vector3(q.x * side, q.y, 0.0)) * WING_SCALE


static func _wing_warp(p: Vector3) -> Vector3:
	var out := absf(p.x)
	return Vector3(p.x, p.y, p.z - 0.12 * out * out - 0.04 * maxf(-p.y, 0.0) * out)


static func _edge(t: float) -> Vector2:
	var pts := [Vector2.ZERO, G_ELBOW, G_WRIST, G_HAND]
	var f := clampf(t, 0.0, 1.0) * 3.0
	var i := mini(int(f), 2)
	var s := f - i
	var p0: Vector2 = pts[i - 1] if i > 0 else (pts[0] as Vector2) * 2.0 - pts[1]
	var p1: Vector2 = pts[i]
	var p2: Vector2 = pts[i + 1]
	var p3: Vector2 = pts[i + 2] if i + 2 < 4 else (pts[3] as Vector2) * 2.0 - pts[2]
	return 0.5 * (2.0 * p1 + (p2 - p0) * s + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * s * s + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * s * s * s)


static func _edge_dn(t: float) -> Vector2:
	var tg := (_edge(minf(t + 0.01, 1.0)) - _edge(maxf(t - 0.01, 0.0))).normalized()
	var dn := Vector2(tg.y, -tg.x)
	return dn if dn.y <= 0.0 else -dn


static func _dir_a(t: float) -> float:
	if t < T_WRIST:
		return lerpf(-1.56, -1.34, t / T_WRIST)
	return lerpf(-1.36, -0.56, pow((t - T_WRIST) / (1.0 - T_WRIST), 0.95))


static func _sec(t: float) -> int:
	return 0 if t < 1.0 / 3.0 else (1 if t < T_WRIST else 2)


static func _thick(t: float) -> float:
	return 0.62 * lerpf(1.0, 0.5, smoothstep(0.5, 1.0, t))


static func _stagger(t: float, face: float) -> float:
	return (-0.006 + 0.008 * t) * face


# One feather (lightkeeper.gd's _vane): UV = (across -1..1, along 0..1), UV2 = (seed, length), COLOR.r = where along the
# wing it is, part = kind (0 primary, 1 secondary, 2 covert (2.25 the rows that carry the sheen), 3 the leading edge).
static func _vane(b, side: float, root: Vector2, dir: Vector2, len: float, hw: float, outer: float, z: float, shape: int,
		kind: float, seed: float, pos: float, us: Array, vs: Array, cup: float, drop: float, curve := 0.0, em := 0.0) -> void:
	b.group()
	b.paint(Color(pos, 0.0, 0.0, 1.0), kind)
	var perp := Vector2(-dir.y, dir.x)
	var idx := []
	for u: float in us:
		var w: float
		if shape == 0:
			w = hw * (0.5 + 0.5 * smoothstep(0.0, 0.16, u)) * (1.0 - 0.32 * em * smoothstep(0.42, 0.72, u))
			w *= sqrt(maxf(0.0, 1.0 - pow(maxf(u - 0.7, 0.0) / 0.3, 2.0)))
		elif shape == 1:
			w = hw * (0.55 + 0.45 * smoothstep(0.0, 0.14, u))
			w *= sqrt(maxf(0.0, 1.0 - pow(maxf(u - 0.8, 0.0) / 0.2, 2.0)))
		else:
			w = hw * (0.62 + 0.38 * smoothstep(0.0, 0.3, u))
			w *= sqrt(maxf(0.0, 1.0 - pow(maxf(u - 0.5, 0.0) / 0.5, 2.0)))
		var c := root + dir * len * u - perp * len * curve * u * u
		var row := []
		for v: float in vs:
			var q: Vector2 = c + perp * w * v * (outer if v > 0.0 else 1.0)
			var zz := z - cup * len * (1.0 - v * v) + drop * pow(u, 1.5)
			row.append(b.add(_wing_warp(Vector3(q.x * side, q.y, zz)) * WING_SCALE, Vector2(v, u), Vector2(seed, len)))
		idx.append(row)
	for i in us.size() - 1:
		for j in vs.size() - 1:
			b.tri(idx[i][j], idx[i][j + 1], idx[i + 1][j + 1], Vector3.FORWARD)
			b.tri(idx[i][j], idx[i + 1][j + 1], idx[i + 1][j], Vector3.FORWARD)


const US_PRIMARY := [0.0, 0.2, 0.4, 0.58, 0.74, 0.88, 0.97, 1.0]
const US_SECONDARY := [0.0, 0.22, 0.44, 0.64, 0.8, 0.92, 1.0]
const US_COVERT := [0.0, 0.55, 0.86, 1.0]
const VS_FLIGHT := [-1.0, -0.3, 0.3, 1.0]
const VS_COVERT := [-1.0, 0.0, 1.0]


static func _wing_meshes(side: float) -> Array:
	var key := "wing_%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var bags := [K.Bag.new(), K.Bag.new(), K.Bag.new()]
	for bg in bags:
		bg.use(["chest"])
	# primaries: eleven, from the hand, fanned and separate at their tips
	for i in 11:
		var s := float(i) / 10.0
		var t := lerpf(T_WRIST + 0.01, 0.985, s)
		var root := _edge(t) + _edge_dn(t) * 0.022
		var a := lerpf(-1.4, -0.56, pow(s, 0.95))
		var len := lerpf(0.52, 0.84, s) - 0.07 * pow(s, 5.0)
		var z := (0.001 + 0.007 * s) * _thick(t)
		_vane(bags[2], side, root, Vector2(cos(a), sin(a)), len, 0.04, 0.5, z, 0, 0.0, K.hash1(i + 0.5), s, US_PRIMARY, VS_FLIGHT,
				0.008, 0.045 * len * _thick(t), 0.03, smoothstep(0.6, 1.0, s))
	# secondaries and tertials, hanging from the forearm and arm
	for i in 21:
		var f := float(i) / 20.0
		var t := lerpf(T_WRIST - 0.015, 0.025, f)
		var root := _edge(t) + _edge_dn(t) * 0.045
		var a := _dir_a(t)
		var len := lerpf(0.54, 0.47, smoothstep(0.0, 0.6, f)) + 0.05 * smoothstep(0.75, 1.0, f)
		var out := smoothstep(0.06, 0.3, root.x)
		var z := (-0.002 + _stagger(t, 1.0)) * _thick(t)
		_vane(bags[_sec(t)], side, root, Vector2(cos(a), sin(a)), len, 0.044, 0.78, z, 1, 1.0, K.hash1(i + 20.5), f, US_SECONDARY,
				VS_FLIGHT, 0.006, 0.035 * len * out, 0.015)
	# coverts above (face 1) and beneath (face -1): [row, offset behind the edge, length, half width, count, t from, t to,
	# layer depth]
	for face: float in [1.0, -1.0]:
		var rows := [
			["greater", 0.1, 0.21, 0.035, 21, 0.01, T_WRIST - 0.01, 0.013],
			["primary", 0.045, 0.2, 0.027, 10, T_WRIST + 0.005, 0.97, 0.016],
			["median", 0.068, 0.135, 0.031, 16, 0.0, T_WRIST - 0.02, 0.021],
			["lesser", 0.036, 0.088, 0.028, 14, 0.0, T_WRIST - 0.02, 0.029],
			["marginal", 0.012, 0.062, 0.022, 18, 0.0, 0.975, 0.037],
		]
		for r: Array in rows:
			if face < 0.0 and r[0] == "median":
				continue
			var cnt: int = r[4]
			for i in cnt:
				var t := lerpf(float(r[5]), float(r[6]), (float(i) + 0.5) / cnt)
				var dn := _edge_dn(t)
				var root := _edge(t) + dn * float(r[1])
				var a := _dir_a(t) + (0.12 if r[0] == "marginal" else 0.0)
				var len: float = float(r[2]) * lerpf(1.0, 0.8, smoothstep(T_WRIST, 1.0, t))
				var z := (-float(r[7]) * face + _stagger(t, face)) * _thick(t)
				# (the greater and primary coverts above carry the silver-blue sheen at their edges)
				var kind := 2.0 + (0.25 if (r[0] == "greater" or r[0] == "primary") and face > 0.0 else 0.0)
				_vane(bags[_sec(t)], side, root, Vector2(cos(a), sin(a)), len, float(r[3]), 0.9, z, 2, kind,
						K.hash1(i * 7.3 + float(r[1]) * 131.0 + face), t, US_COVERT, VS_COVERT, 0.008 * face, 0.002 * face)
		for i in 3:
			var t := T_WRIST + 0.01
			var a := -0.18 - 0.12 * i
			_vane(bags[2], side, _edge(t) + _edge_dn(t) * (0.006 + 0.006 * i), Vector2(cos(a), sin(a)), 0.078 - 0.012 * i, 0.015,
					0.6, (-0.05 * face - 0.002 * i * face) * _thick(t), 2, 2.0, K.hash1(i + 40.0 + face), t, US_COVERT, VS_COVERT,
					0.01 * face, 0.002 * face)
	_edge_tube(bags, side)
	var out := []
	for bg in bags:
		out.append(bg.commit_rigid())
	_cache[key] = out
	return out


static func _edge_tube(bags: Array, side: float) -> void:
	var sides := 8
	var n := 8
	for k in 3:
		var b = bags[k]
		b.group()
		var ids := []
		var cens := []
		for i in n:
			var t := (float(k) + float(i) / (n - 1)) / 3.0
			var e := _edge(t)
			var dn := _edge_dn(t)
			var endk := sqrt(1.0 - smoothstep(0.9, 1.0, t))
			var aw := 0.022 * lerpf(1.0, 0.6, smoothstep(0.5, 1.0, t)) * endk
			var az := 0.048 * _thick(t) * endk
			var cen := e + dn * 0.012
			var row := []
			for j in sides:
				var ph := TAU * j / sides
				var q := cen + dn * aw * cos(ph)
				b.paint(Color(t, 0.0, 0.0, smoothstep(0.35, -0.35, sin(ph))), 3.0)
				row.append(b.add(_wing_warp(Vector3(q.x * side, q.y, az * sin(ph))) * WING_SCALE, Vector2(float(j) / sides, t),
						Vector2(0.37 + 0.1 * k, 0.1)))
			ids.append(row)
			cens.append(_wing_warp(Vector3(cen.x * side, cen.y, 0.0)) * WING_SCALE)
		for i in n - 1:
			for j in sides:
				var j2 := (j + 1) % sides
				var o: Vector3 = (b.v[ids[i][j]] as Vector3) - (cens[i] as Vector3)
				b.tri(ids[i][j], ids[i][j2], ids[i + 1][j2], o)
				b.tri(ids[i][j], ids[i + 1][j2], ids[i + 1][j], o)


const WING_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 white_col; uniform vec3 shade_col; uniform vec3 under_col; uniform vec3 sheen_col; uniform vec3 silver_col;
uniform vec3 gold_col;
varying float kind;
varying vec2 sl;
varying vec4 vc;

void vertex() {
	kind = CUSTOM0.w;
	sl = UV2;
	vc = COLOR;
}

uint hu(uint x) { x ^= x >> 16u; x *= 2146121005u; x ^= x >> 15u; x *= 2221713035u; x ^= x >> 16u; return x; }
float h1(float n) { return float(hu(uint(n * 4096.0 + 77.0)) & 65535u) / 65535.0; }

void fragment() {
	float v = UV.x;
	float u = UV.y;
	float seed = sl.x;
	float len = sl.y;
	bool dorsal = FRONT_FACING;
	vec3 col = dorsal ? white_col : under_col;
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 2.0);
	float sheen = 0.0;
	float gold = 0.0;
	if (kind > 2.9) {
		// the leading edge: small scalloped feathers, a fine gold lip along its top
		vec2 sp = vec2(UV.y * 150.0, UV.x * 14.0);
		sp.x += 0.5 * floor(sp.y);
		float sc = length(vec2(fract(sp.x) - 0.5, (fract(sp.y) - 0.15) * 0.6));
		float scf = smoothstep(0.25, 0.9, fwidth(sp.x));
		col *= mix(0.95 + 0.06 * smoothstep(0.15, 0.5, sc), 0.98, scf);
		gold = vc.a * 0.3 * (1.0 - scf);
	} else {
		float av = abs(v);
		if (kind < 0.5) {
			// primaries: white, a silver-blue sheen gathering toward the tips
			col = mix(col, shade_col, smoothstep(0.75, 1.0, u) * 0.22);
			sheen = 0.55 * smoothstep(0.55, 0.98, u);
		} else if (kind < 1.5) {
			col = mix(col, shade_col, smoothstep(0.85, 1.0, u) * 0.15);
			sheen = 0.4 * smoothstep(0.65, 0.98, u);
		} else {
			// coverts: each with a soft silver-blue edge, the greater and primary coverts above a little more
			float e = max(av, smoothstep(0.55, 1.0, u));
			sheen = smoothstep(0.7, 0.98, e) * (step(2.1, kind) > 0.5 ? 0.6 : 0.35);
		}
		float ph = (u * len - av * 0.025) * 650.0;
		float barbs = 0.5 + 0.5 * sin(ph + seed * 40.0);
		barbs = mix(barbs, 0.5, smoothstep(0.2, 0.7, fwidth(ph) / 6.2832));
		col *= 0.97 + 0.045 * barbs;
		float rw = mix(0.05, 0.012, u);
		float rl = (1.0 - smoothstep(rw, rw + 1.5 * fwidth(v), av)) * (1.0 - smoothstep(0.8, 0.97, u));
		// the rachis: a fine silver line
		col = mix(col, silver_col, rl * 0.6);
		col *= 1.0 - 0.12 * (1.0 - smoothstep(0.0, 0.45, u)) * (kind > 1.5 ? 0.7 : 1.0);
		col *= 1.0 - 0.06 * smoothstep(0.7, 1.0, av);
		col *= 0.975 + 0.045 * h1(seed * 29.0);
		// the sheen: silver-blue, stronger seen glancingly (a pearly play of light), shifting along the barbs
		float glint = 0.5 + 0.5 * sin(ph * 0.5 + seed * 9.0);
		vec3 sh = mix(silver_col, sheen_col, 0.55 + 0.45 * glint);
		col = mix(col, sh, sheen * (0.45 + 0.55 * fres));
	}
	col = mix(col, gold_col, gold);
	ALBEDO = pow(col, vec3(2.2));
	ROUGHNESS = mix(0.8, 0.4, sheen);
	METALLIC = sheen * 0.25 + gold * 0.5;
	SPECULAR = 0.3 + 0.2 * sheen;
	EMISSION = pow(sheen_col, vec3(2.2)) * sheen * 0.05;
	BACKLIGHT = vec3(0.12, 0.12, 0.13);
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
	var code := SHADER.replace("$EMB", "vec2(%.4f, %.4f)" % [EMBLEM_C.x, EMBLEM_C.y]).replace("$CY0", "%.4f" % CUIRASS_Y0)
	return K.material("pegasus_knight" + ("2" if two_sided else ""), head + code, params)


const SHADER := """
uniform vec3 skin_col;
uniform vec3 silver_col; uniform vec3 silver_dark_col; uniform vec3 silver_hi_col;
uniform vec3 gold_col; uniform vec3 gold_light_col; uniform vec3 gold_dark_col;
uniform vec3 enamel_col; uniform vec3 enamel_dark_col;
uniform vec3 mail_col; uniform vec3 mail_dark_col;
uniform vec3 glove_col; uniform vec3 leather_col; uniform vec3 leather_dark_col;
uniform vec3 hair_col; uniform vec3 hair_shade_col; uniform vec3 hoof_dark_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;
const vec2 EMB = $EMB;
const float CY0 = $CY0;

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
float seg_d(vec2 p, vec2 a, vec2 b, float r0, float r1) {
	vec2 pa = p - a, ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h) - mix(r0, r1, h);
}
float smin(float a, float b, float k) { float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0); return mix(b, a, h) - k * h * (1.0 - h); }

// The winged horse on the shield (p in -1..1, facing -x, rearing): body, neck, head, ears, legs, tail and a raised wing.
float pegasus(vec2 p) {
	vec2 bq = p - vec2(0.12, -0.08);
	float ca = cos(-0.42), sa = sin(-0.42);
	bq = vec2(ca * bq.x - sa * bq.y, sa * bq.x + ca * bq.y);
	float d = length(bq / vec2(0.36, 0.19)) - 1.0;
	d *= 0.19;
	d = smin(d, seg_d(p, vec2(-0.12, 0.08), vec2(-0.3, 0.42), 0.13, 0.085), 0.04);
	d = smin(d, seg_d(p, vec2(-0.3, 0.44), vec2(-0.56, 0.3), 0.085, 0.05), 0.03);
	d = min(d, seg_d(p, vec2(-0.27, 0.52), vec2(-0.23, 0.66), 0.03, 0.008));
	// forelegs, raised and folded
	d = smin(d, seg_d(p, vec2(-0.16, -0.06), vec2(-0.4, -0.02), 0.055, 0.04), 0.02);
	d = min(d, seg_d(p, vec2(-0.4, -0.02), vec2(-0.46, -0.22), 0.04, 0.032));
	d = smin(d, seg_d(p, vec2(-0.08, -0.16), vec2(-0.3, -0.26), 0.05, 0.038), 0.02);
	d = min(d, seg_d(p, vec2(-0.3, -0.26), vec2(-0.3, -0.46), 0.038, 0.03));
	// hind legs, planted
	d = smin(d, seg_d(p, vec2(0.36, -0.22), vec2(0.44, -0.5), 0.07, 0.045), 0.03);
	d = min(d, seg_d(p, vec2(0.44, -0.5), vec2(0.38, -0.78), 0.042, 0.035));
	d = smin(d, seg_d(p, vec2(0.24, -0.26), vec2(0.24, -0.54), 0.06, 0.042), 0.03);
	d = min(d, seg_d(p, vec2(0.24, -0.54), vec2(0.16, -0.8), 0.04, 0.034));
	// the tail
	d = smin(d, seg_d(p, vec2(0.44, 0.0), vec2(0.66, -0.1), 0.05, 0.04), 0.03);
	d = min(d, seg_d(p, vec2(0.66, -0.1), vec2(0.72, -0.4), 0.04, 0.012));
	// the wing: feathers fanned up and back from the shoulder
	for (int k = 0; k < 5; k++) {
		float t = float(k) / 4.0;
		vec2 tip = vec2(mix(0.04, 0.66, t), mix(0.86, 0.34, t * t));
		d = min(d, seg_d(p, vec2(-0.02 + 0.08 * t, 0.12), tip, 0.075 - 0.01 * t, 0.025));
	}
	return d;
}

vec3 mail(vec2 mq, float fw0, inout float rough) {
	vec2 g = mq / 0.0062;
	g.x += 0.5 * mod(floor(g.y), 2.0);
	vec2 f = fract(g) - 0.5;
	float ring = band(length(f) - 0.32, 0.1);
	float far = smoothstep(0.3, 0.8, fwidth(g.x) + fwidth(g.y));
	float k = mix(0.3 + 0.7 * ring, 0.62, far);
	rough = 0.38;
	return mix(mail_dark_col, mail_col, k);
}

void fragment() {
	vec3 c = vcol.rgb;
	float rough = 0.6;
	float spec = 0.35;
	float metal = 0.0;
	vec3 emit = vec3(0.0);
	vec3 back = vec3(0.0);
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 2.0);
	// polished silver: the sky's light from the reflected direction (so it reads as silver indoors too), brushed faintly
	float env = smoothstep(-0.45, 0.75, reflect(-wv, wn).y);
	vec3 silver = mix(silver_col, silver_hi_col, 0.3 * env) * (0.86 + 0.16 * env) * (0.97 + 0.05 * n3(rp * vec3(40.0, 900.0, 40.0)));
	vec3 gold = mix(gold_dark_col, mix(gold_col, gold_light_col, 0.45 * env), 0.35 + 0.65 * env);
	vec3 enamel = mix(enamel_dark_col, enamel_col, 0.55 + 0.45 * env) * (0.96 + 0.05 * n3(rp * 300.0));
	float ax = abs(rp.x);
	bool shiny = false;
	if (part < 0.5 || (part < 1.5 && rp.y > 1.928 && length(rp.xz) < 0.115)) {
		// (the torso's own sheath up her neck, above the gorget, is skin)
		c = skin_col;
		rough = 0.5;
	} else if (part < 1.5) {
		// fine mail: rings in offset rows round the torso, along the arms and legs
		vec2 mq;
		if (ax > 0.26 && rp.y > 1.55) {
			mq = vec2(atan(rp.y - 1.821, rp.z) * 0.04, ax);
		} else if (rp.y < 1.2) {
			mq = vec2(atan(ax - 0.145, rp.z) * 0.06, rp.y);
		} else {
			mq = vec2(atan(rp.x, rp.z) * 0.2, rp.y);
		}
		c = mail(mq, 0.0, rough);
		metal = 0.55;
		spec = 0.5;
	} else if (part < 2.5) {
		// silver plate (COLOR.a says which)
		shiny = true;
		c = silver;
		float kind = vcol.a;
		if (kind > 0.95) {
			// the breastplate: a sky-blue enamel plackart under the bust, rising to a point at her breastbone,
			// edged in gold; a fine engraved line round its top
			if (rp.z > 0.0) {
				float t = (rp.y - CY0) / 0.24;
				float hw = 0.135 * pow(clamp(1.0 - t, 0.0, 1.0), 0.75) - 0.012 * t;
				float dd = ax - hw;
				float pl = inside(dd) * step(rp.y, CY0 + 0.24);
				c = mix(c, enamel, pl);
				c = mix(c, gold, band(dd + 0.004, 0.0026) * step(rp.y, CY0 + 0.235));
				c = mix(c, silver_dark_col, band(dd - 0.009, 0.0007) * step(rp.y, CY0 + 0.25) * 0.5);
				if (pl > 0.5) { metal = 0.12; rough = 0.16; spec = 0.7; shiny = false; }
				// a gold feather down the plackart's middle: a rachis and barbs
				float fy = (rp.y - CY0 - 0.02) / 0.17;
				if (fy > 0.0 && fy < 1.0) {
					float fw = 0.024 * sin(3.1416 * pow(fy, 0.8));
					float rach = band(rp.x, 0.0012);
					float barb = band(fract((rp.y - ax * 0.9) / 0.0085) - 0.5, 0.12) * step(ax, fw) * step(0.003, ax);
					c = mix(c, gold, clamp(rach + barb * 0.8, 0.0, 1.0) * pl);
				}
			}
			// (engraved lines round her back, the same rhythm)
			c = mix(c, silver_dark_col, band(rp.y - 1.5, 0.0007) * step(rp.z, 0.0) * 0.4);
		} else if (kind > 0.85) {
			// a pauldron's cap: a gold-inlaid feather down its crest
			float fy = (ax - 0.17) / 0.14;
			float across = atan(rp.z, rp.y - 1.821);
			if (fy > 0.0 && fy < 1.0) {
				float fw = 0.42 * sin(3.1416 * pow(fy, 0.7));
				float rach = band(across, 0.035);
				float barb = band(fract((ax - abs(across) * 0.05) / 0.009) - 0.5, 0.12) * step(abs(across), fw) * step(0.05, abs(across));
				c = mix(c, gold, clamp(rach + barb * 0.75, 0.0, 1.0));
			}
		} else if (kind > 0.75) {
			// a gorget lame or the lame under a knee: gold along its foot
			c = mix(c, gold, smoothstep(0.32, 0.24, UV.y));
		} else if (kind > 0.65) {
			// a vambrace: gold bands at its ends, an enamel panel down its outside with a gold edge
			c = mix(c, gold, step(ax, 0.686) + step(0.945, ax));
			float ph = atan(rp.z, rp.y - 1.821);
			float pd = max(abs(ph) - 0.85, max(0.735 - ax, ax - 0.905) * 12.0);
			c = mix(c, enamel, inside(pd));
			c = mix(c, gold, band(pd + 0.03, 0.022));
			if (pd < 0.0) { metal = 0.12; rough = 0.16; spec = 0.7; shiny = false; }
		} else if (kind > 0.55) {
			// a cop: gold-rimmed
			c = mix(c, gold, smoothstep(0.78, 0.86, UV.y));
		} else if (kind > 0.45) {
			// a cuisse: an engraved line along its edges
			c = mix(c, silver_dark_col, band(abs(UV.x) - 0.86, 0.02) * 0.5);
		} else {
			// a greave
		}
		if (shiny) { rough = 0.26; spec = 0.6; }
	} else if (part < 3.5) {
		c = gold;
		metal = 0.55;
		rough = 0.24;
		spec = 0.6;
		emit = gold_col * 0.04;
	} else if (part < 4.5) {
		// sky-blue enamel plate (a pauldron's lames), a gold line along its foot
		c = enamel;
		c = mix(c, gold, smoothstep(0.84, 0.9, UV.y));
		rough = 0.17;
		spec = 0.7;
		metal = 0.12;
	} else if (part < 5.5) {
		// silver-white kid gloves, a faint seam along each finger
		c = glove_col * (0.95 + 0.05 * n3(rp * 400.0));
		rough = 0.5;
		spec = 0.35;
	} else if (part < 6.5) {
		// a skirt plate shaped like a feather: sky-blue enamel (the lower tier) or silver (the upper), a gold edge round
		// it, a raised rachis down its middle and fine barbs either side
		float v = UV.x;
		float u = UV.y;
		bool blue = vcol.a > 0.75;
		c = blue ? enamel : silver;
		float rach = band(v, 0.05) * (1.0 - smoothstep(0.85, 0.97, u));
		float barb = band(fract(u * 9.0 - abs(v) * 1.4) - 0.5, 0.1) * step(0.08, abs(v)) * step(abs(v), 0.8);
		barb *= 1.0 - smoothstep(0.3, 0.8, fwidth(u * 9.0) * 3.0);
		c = mix(c, blue ? enamel_dark_col : silver_dark_col, barb * 0.3);
		c = mix(c, blue ? silver : gold, rach * 0.85);
		float edge = max(abs(v), smoothstep(0.8, 1.0, u) * 0.92);
		c = mix(c, gold, smoothstep(0.83, 0.9, edge));
		if (!FRONT_FACING) { c = blue ? enamel_dark_col * 0.6 : silver_dark_col; }
		metal = blue ? 0.12 : 0.42;
		rough = blue ? 0.17 : 0.26;
		spec = 0.65;
		shiny = !blue && FRONT_FACING;
	} else if (part < 7.5) {
		// the hooves: dark blue-grey horn, glossy, with growth rings parallel to the coronet and faint streaks down the
		// wall; a gold band at the coronet (sloping up toward the heel, under the feathering) and gold above it; a thin
		// gold shoe round the sole's edge, nailed
		float hx = rp.x - sign(rp.x) * 0.145303;
		float yc = 0.083 + 0.018 * smoothstep(0.08, -0.08, rp.z);
		float az = atan(hx, rp.z - 0.05);
		vec3 horn = hoof_dark_col * (0.86 + 0.3 * env);
		float rings = band(fract((rp.y - yc + 0.002 * sin(az * 3.0)) / 0.0095) - 0.5, 0.08);
		rings *= 1.0 - smoothstep(0.3, 0.8, fwidth(rp.y / 0.0095) * 3.0);
		float streak = n3(vec3(az * 26.0, rp.y * 6.0, 2.0));
		horn *= (0.9 + 0.16 * streak) * (1.0 - 0.12 * rings);
		// (a cool sheen down the wall from the sky)
		horn += vec3(0.05, 0.06, 0.08) * fres;
		c = horn;
		float coron = smoothstep(yc - 0.0012, yc + 0.0004, rp.y);
		c = mix(c, gold, coron);
		// (a bead of gold along the coronet's lower edge, shaded under it)
		c *= 1.0 - 0.3 * band(rp.y - yc + 0.002, 0.0011);
		c = mix(c, gold_light_col, band(rp.y - yc - 0.0018, 0.0008) * 0.5);
		float shoe = 1.0 - smoothstep(0.0095, 0.0115, rp.y);
		c = mix(c, gold * 0.9, shoe);
		metal = mix(0.1, 0.55, max(coron, shoe));
		rough = mix(0.24, 0.27, coron);
		spec = 0.6;
		if (rp.y < 0.0045) {
			vec2 sq = vec2(hx / 0.04, (rp.z - 0.06) / 0.125);
			float rr = length(sq);
			float ring = band(rr - 0.84, 0.12) * step(-0.25, sq.y);
			float nails = inside(abs(rr - 0.84) - 0.04) * band(fract(atan(sq.x, sq.y) / 0.5) - 0.5, 0.08);
			c = mix(hoof_dark_col * 0.7, gold * 0.9, ring);
			c = mix(c, gold_dark_col, nails * ring);
		}
	} else if (part < 8.5) {
		// the horsehair feathering: white strands falling down, shaded toward the roots and between the locks
		float s = UV.x * 150.0;
		float sv = h3(vec3(floor(s), 3.0, vcol.a * 7.0));
		sv = mix(sv, 0.5, smoothstep(0.3, 0.9, fwidth(s)));
		c = mix(hair_shade_col, hair_col, 0.55 + 0.35 * sv + 0.1 * UV.y);
		c *= 0.86 + 0.14 * smoothstep(0.0, 0.5, UV.y);
		if (!FRONT_FACING) { c *= 0.8; }
		rough = 0.55;
		spec = 0.35;
		back = hair_col * 0.3;
	} else if (part < 9.5) {
		// the shield's face: sky-blue enamel, a silver band round the edge between gold lines, the gold winged horse
		vec2 q = UV;
		float r = length(q);
		c = enamel;
		metal = 0.12; rough = 0.16; spec = 0.7;
		float pg = pegasus(q / 0.74);
		float horse = inside(pg);
		c = mix(c, gold, horse);
		c = mix(c, gold_dark_col, band(pg, 0.012) * 0.6);
		if (horse > 0.5) { metal = 0.55; rough = 0.24; }
		float ring = step(0.8, r);
		c = mix(c, silver, ring);
		c = mix(c, gold, band(r - 0.8, 0.012) + band(r - 0.72, 0.006));
		if (ring > 0.5) { metal = 0.42; rough = 0.26; shiny = true; }
	} else {
		// leather: straps, the belt, the shield's back; a stitched line along the belt's edges
		c = leather_col * (0.9 + 0.12 * n3(rp * vec3(300.0, 900.0, 300.0)));
		float st = band(abs(rp.y - 1.338) - 0.0155, 0.0006) * band(fract(atan(rp.x, rp.z) * 30.0) - 0.5, 0.25);
		c = mix(c, leather_dark_col, st * 0.6);
		rough = 0.65;
		spec = 0.3;
	}
	if (shiny) {
		metal = max(metal, 0.42);
		emit += silver_hi_col * env * 0.05;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2));
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = 0.15;
	RIM_TINT = 0.5;
}
"""
