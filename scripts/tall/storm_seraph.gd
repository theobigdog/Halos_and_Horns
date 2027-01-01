# The Storm Seraph angel (the Storm seraph / Magma golem pair; concepts in tools/previews/concepts/storm/, mood only).
# A calm, bright guardian who brings the thunder with her: stylised and whimsical rather than grim.
#   - head (storm_seraph_head.gd): pale skin, glowing storm-blue eyes, long silver hair wind-swept to her right;
#   - a silver plate bodice (the figure's torso, painted: SHADER) engraved with lightning bolts whose inlay glows electric
#     blue, a raised rim along the scooped neckline, a silver belt with a glowing storm-blue gem and a pointed plate
#     under it; angular, layered silver pauldrons (stepped plates with hard crests) and silver bracers, both engraved
#     with bolts; a slim silver choker with a small gem;
#   - a long gown of storm cloud, pale silver-white at the waist darkening to deep slate at the hem: low wind-swept
#     swells (geometry) with streaks running with them (the shader), billowing slowly (the vertex shader); veins of
#     lightning flicker inside it now and then and big bolts crawl and flicker along the hem (the shader, from TIME:
#     no particles);
#     (Ted, Dec 10, T21: "Lightning of the Storm Seraph can slow down slightly too": every lightning clock here, the
#     gown's veins and hem bolts, the halo's arcs and core flicker, the quill sparks, runs at two-thirds its old rate.
#     Measured in code over 600 s: hem bolts 17.7 -> 11.8 strikes a second, veins 2.75 -> 1.85, halo arcs 121 -> 81.)
#   - legs in pale silver stockings and silver slippers, hidden by the gown (gown_modifier.gd keeps the knees in);
#   - crown (crown()): her own halo, a ring of crackling electric-blue lightning floating over her head;
#   - wings (wings()): big storm-grey angel wings in span sections (Arm, Forearm, Hand) for the articulated wing system
#     (built as lightkeeper.gd's), silver along the leading edge, every flight feather's tip glowing electric blue.
# Her figure is tall_figure.gd's (F): everything on the body is placed with F's surface helpers and skinned by F.rule;
# the gown and its plate by F.skirt_rule. Model space at rest (tall_kit.gd: KayKit units, +Z her front, +X her left,
# the T-pose), skinned by K's Bag. One shader paints the body from each vertex's rest position and part id.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const H = preload("res://scripts/tall/storm_seraph_head.gd")
const NAME := "StormSeraph"
const LABEL := "Storm Seraph"
const ROLE := "angel"
const CROWN := "storm_halo"
const CROWN_LABEL := "Stormy Circlet"

# Her crouch (TallRig.crouch): a sinking curtsey (the Tree-topper's): the thighs come forward only 22 degrees, so the
# knees stay inside the gown; the hips drop as far as the bent legs shorten, feet flat.
const CROUCH := {
	"bends": {
		"upperleg.l": [Vector3.RIGHT, -22.0], "upperleg.r": [Vector3.RIGHT, -22.0],
		"lowerleg.l": [Vector3.RIGHT, 50.0], "lowerleg.r": [Vector3.RIGHT, 50.0],
		"foot.l": [Vector3.RIGHT, -28.0], "foot.r": [Vector3.RIGHT, -28.0],
		"spine": [Vector3.RIGHT, 14.0], "chest": [Vector3.RIGHT, 8.0], "head": [Vector3.RIGHT, -14.0],
	},
	"drop": 0.095,
}

# Colours as seen (the shaders turn them linear). Her skin is her head's (H.PALETTE).
const PALETTE := {
	"skin": "#f3e1d8", "rim_blue": "#a9cdf5",
	"silver": "#d8dde6", "silver_dark": "#4f5869", "silver_hi": "#ffffff",
	"glow": "#56b9ff", "glow_hot": "#e4f6ff", "gem": "#1f74f0",
	"cloud": "#e6eaf1", "cloud_mid": "#a3afc3", "cloud_dark": "#5a6680", "cloud_deep": "#353f55", "cloud_blue": "#8fb1df",
	"stockings": "#e3e7ee",
}

# Part ids (CUSTOM0.w)
const P_SKIN := 0.0
const P_PLATE := 1.0      # silver: COLOR.a says which (A_*); UV in metres across / along it for the engraving
const P_BODICE := 2.0     # the torso: silver plate below the neckline, skin above
const P_CLOUD := 3.0      # the gown: COLOR.a how far out on a billow (0 a crease, 1 a billow's crown)
const P_GEM := 4.0
const P_STOCK := 5.0

const A_CAP := 1.0        # a pauldron's cap
const A_LAME := 0.8       # a pauldron's lames
const A_BRACER := 0.6
const A_BELT := 0.4
const A_FAULD := 0.3      # the pointed plate under the belt
const A_SLIPPER := 0.2
const A_RIM := 0.1        # rolled rims, the gem's setting

static var _cache := {}


# ================================================================ the pieces Characters asks for

# Her neckline: a soft scoop (its lowest point at her middle, its half width where it rises, its shape), a little
# cleavage showing above the plate.
const NECK_V := [1.69, 0.09, 2.6]


static func _figure() -> void:
	F.use_cup(F.CUP_C)
	F.use_open(NECK_V[0], NECK_V[1], NECK_V[2])


static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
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
			K.put(sk, "Storm_Body", _body_mesh(), material(skin, false))
			# (the skin above the neckline: its own piece taking no shadows, as her head's neck does (F.split_bare))
			K.put(sk, "Storm_Bare", _bare_mesh(), material(skin, false, true))
			K.put(sk, "Storm_Armour", _armour_mesh(), material(skin, true))
		"lower":
			K.put(sk, "Storm_Gown", _gown_mesh(), material(skin, true))
			K.put(sk, "Storm_Legs", _legs_mesh(), material(skin, false))
			var gown: SkeletonModifier3D = load("res://scripts/tall/gown_modifier.gd").new()
			gown.name = "Gown"
			# (the knees keep only a little of their bend, and almost none of the sneak's: the heel kicked up behind by the
			# run, the jump and the crouched creep poked out through the back of the hem (Ted, Dec 8))
			gown.set("keep", {"upperleg.l": 0.45, "upperleg.r": 0.45, "lowerleg.l": 0.28, "lowerleg.r": 0.28})
			gown.set("crouched", {"upperleg.l": 0.12, "upperleg.r": 0.12, "lowerleg.l": 0.04, "lowerleg.r": 0.04})
			sk.add_child(gown)   # (before the rig's crouch: it softens the animation's swing, not the crouch)


static func hull() -> PackedVector3Array:
	return H.hull()


# ================================================================ the body: bodice (torso), arms, hands, belt, gem

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(F.rule())
	# the torso, one piece: the figure's fitted-cloth surface; the shader paints the plate and the skin above its neckline
	b.paint(Color(PALETTE["silver"]), P_BODICE)
	F.torso(b, 56, 1.0)
	# bare arms and hands (the figure's); the arm's root is painted as the torso, so the plate carries on over the
	# shoulder under the pauldron
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(PALETTE["skin"]), P_SKIN)
		F.arm(b, side, P_BODICE)
		b.group()
		F.hand(b, side)
	var both := F.split_bare(F.true_normals(b, b.commit(), true), P_BODICE, NECK_V)
	_cache["body"] = both[0]
	_cache["bare"] = both[1]
	return _cache["body"]


static func _bare_mesh() -> ArrayMesh:
	if not _cache.has("bare"):
		_body_mesh()
	return _cache["bare"]


# ================================================================ the armour: pauldrons, bracers, belt, gem, fauld

# A pauldron's plates, angular and layered: [x from, x to, off the arm at its top edge, at its lower edge, how far round
# from the top it reaches at its top and at its lower edge (radians), how far its lower edge comes down to a point at
# the crest, kind]. Each plate is two flat-ish facets meeting in a hard crest along the top of the arm, flaring out
# toward its lower edge, which is cut to a shallow chevron; its section a polygon (FOLDS); the cap over the joint breaks once more across (a second
# hard edge where it turns down over the arm). The lames below tuck under the plate above and flare out beyond it,
# so the shoulder reads as a cascade of stepped silver plates.
const PAULDRON := [
	[0.165, 0.31, 0.006, 0.05, 1.1, 1.95, 0.032, A_CAP],
	[0.29, 0.37, 0.016, 0.05, 1.9, 1.9, 0.026, A_LAME],
	[0.35, 0.42, 0.015, 0.044, 1.8, 1.8, 0.022, A_LAME],
]
const CAP_KNEE := 0.4      # where the cap's second hard edge runs across it


# How far a plate stands off the arm at u (0 its top edge, 1 its lower) and v (-1..1 across, 0 the crest).
static func _plate_d(r: Array, u: float, v: float) -> float:
	var o0: float = r[2]
	var o1: float = r[3]
	var along := u
	if float(r[7]) == A_CAP:
		# (rising steeply off the shoulder to the knee, then nearly level to the flared edge)
		along = 0.78 * minf(u / CAP_KNEE, 1.0) + 0.22 * maxf(u - CAP_KNEE, 0.0) / (1.0 - CAP_KNEE)
	# (the facets fall away straight from the crest)
	return lerpf(o0, o1, along) * (1.0 - 0.45 * absf(v))


# Where the plates fold (v): each plate's section is a polygon, flat facets between these hard edges, not the arm's
# round (only where the cap leaves the shoulder does it follow the round, so it never cuts into it).
const FOLDS := [-1.0, -0.5, 0.0, 0.5, 1.0]


static func _plate_raw(side: float, r: Array, u: float, v: float, lift: float) -> Vector3:
	var x := lerpf(float(r[0]), float(r[1]) + float(r[6]) * (1.0 - absf(v)), u)
	var reach := lerpf(float(r[4]), float(r[5]), u)
	return F.arm_point(side, x, v * reach, _plate_d(r, u, v) + lift)


static func _plate_pt(side: float, r: Array, u: float, v: float, lift := 0.0) -> Vector3:
	var curved := _plate_raw(side, r, u, v, lift)
	var i := clampi(int(floor((v + 1.0) / 0.5)), 0, FOLDS.size() - 2)
	var v0: float = FOLDS[i]
	var v1: float = FOLDS[i + 1]
	var t := (v - v0) / (v1 - v0)
	var chord := _plate_raw(side, r, u, v0, lift).lerp(_plate_raw(side, r, u, v1, lift), t)
	var k := smoothstep(0.0, 0.35, u) if float(r[7]) == A_CAP else 1.0
	return curved.lerp(chord, k)


static func _pauldron(b, side: float) -> void:
	var cx := Vector3(0.28 * side, F.ARM_Y, 0.0)
	for r: Array in PAULDRON:
		var cap := float(r[7]) == A_CAP
		var useg := [[0.0, CAP_KNEE, 5], [CAP_KNEE, 1.0, 7]] if cap else [[0.0, 1.0, 6]]
		for us: Array in useg:
			for fi in FOLDS.size() - 1:
				# (each facet its own smoothing group: the folds and the knee are hard edges)
				b.group()
				b.paint(Color(1, 1, 1, float(r[7])), P_PLATE)
				var rows := []
				var uvs := []
				var nu: int = us[2]
				var nv := 5
				for i in nu + 1:
					var u := lerpf(float(us[0]), float(us[1]), float(i) / nu)
					var row := []
					var uvr := []
					for j in nv + 1:
						var v := lerpf(float(FOLDS[fi]), float(FOLDS[fi + 1]), float(j) / nv)
						var p := _plate_pt(side, r, u, v)
						row.append(p)
						var reach := lerpf(float(r[4]), float(r[5]), u)
						uvr.append(Vector2(v * reach * 0.075, lerpf(float(r[0]), float(r[1]) + float(r[6]) * (1.0 - absf(v)), u)))
					rows.append(row)
					uvs.append(uvr)
				b.grid(rows, func(p: Vector3) -> Vector3: return p - cx, false, uvs)
		# a narrow rolled rim along its lower chevron and its sides (the top edge is under the plate above, or on the
		# shoulder)
		b.group()
		b.paint(Color(1, 1, 1, A_RIM), P_PLATE)
		var u0 := 0.25 if cap else 0.15
		var path := []
		for j in 9:
			path.append(_plate_pt(side, r, lerpf(u0, 1.0, float(j) / 8.0), -1.0))
		for j in range(1, 21):
			path.append(_plate_pt(side, r, 1.0, -1.0 + 2.0 * j / 20.0))
		for j in range(1, 9):
			path.append(_plate_pt(side, r, lerpf(1.0, u0, float(j) / 8.0), 1.0))
		var clean := [path[0]]
		for p: Vector3 in path:
			if p.distance_to(clean[clean.size() - 1]) > 0.002:
				clean.append(p)
		b.round_tube(clean, Vector3(0, 1, 0), 4, func(_t: float) -> float: return 0.0034, true)


# A bracer's profile along the forearm: [x, off the arm]: a rolled lip at the elbow end, slimming and swelling to a
# flared cuff over the wrist, rolled back in at its end.
const BRACER := [[0.7, 0.002], [0.703, 0.009], [0.709, 0.012], [0.716, 0.011], [0.76, 0.01], [0.84, 0.0105], [0.91, 0.012],
		[0.945, 0.016], [0.958, 0.022], [0.966, 0.023], [0.971, 0.017], [0.972, 0.006]]


static func _bracer(b, side: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1, A_BRACER), P_PLATE)
	var rings := []
	var n := 24
	for e: Array in BRACER:
		var ring := []
		for j in n:
			var phi := TAU * j / n
			ring.append(F.arm_point(side, float(e[0]), phi, float(e[1])))
		rings.append(ring)
	b.tube(rings, false)


# The belt at her natural waist (over the gown's top), a pointed plate hanging from its front, and the gem on it.
const GEM_R := 0.024


static func _belt(b) -> void:
	b.group()
	b.paint(Color(1, 1, 1, A_BELT), P_PLATE)
	var belt := []
	var segs := 64
	for yg in [[-0.021, 0.006], [-0.018, 0.012], [0.016, 0.012], [0.019, 0.006]]:
		belt.append(F.torso_ring(F.WAIST_Y + float(yg[0]), segs, float(yg[1]), 1.0))
	b.tube(belt, false)


# The gem's middle and the way it faces (model space at rest).
static func _gem_frame() -> Array:
	var c := F.torso_front(F.WAIST_Y, 0.0, 0.012, 1.0)
	return [c, Vector3(0, 0.0, 1.0)]


static func _gem(b) -> void:
	var fr := _gem_frame()
	var c: Vector3 = fr[0]
	var n: Vector3 = fr[1]
	var ax := Vector3.RIGHT
	var ay := Vector3.UP
	# the setting: a silver bezel ring, with a lightning bolt flaring out either side along the belt
	b.group()
	b.paint(Color(1, 1, 1, A_RIM), P_PLATE)
	var bez := []
	for e in [[1.08, 0.0], [1.22, 0.004], [1.2, 0.008], [1.0, 0.01]]:
		var ring := []
		for j in 24:
			var a := TAU * j / 24.0
			ring.append(c + (ax * cos(a) * 0.95 + ay * sin(a) * 1.12) * GEM_R * float(e[0]) + n * float(e[1]))
		bez.append(ring)
	b.tube(bez, false)
	for s: float in [-1.0, 1.0]:
		# a little bolt: a flat zig-zag plate on the belt, out from the bezel
		b.group()
		b.paint(Color(1, 1, 1, A_RIM), P_PLATE)
		var pts := [Vector2(0.026, 0.012), Vector2(0.05, 0.004), Vector2(0.044, -0.002), Vector2(0.072, -0.01),
				Vector2(0.052, -0.004), Vector2(0.058, 0.002), Vector2(0.03, 0.002)]
		var top := []
		var bot := []
		for q: Vector2 in pts:
			var x := q.x * s
			var p := F.torso_front(F.WAIST_Y + q.y, x, 0.0145, 1.0)
			top.append(b.add(p + n * 0.003))
			bot.append(b.add(p - n * 0.003))
		var tris := Geometry2D.triangulate_polygon(PackedVector2Array(pts))
		for t in tris.size() / 3:
			b.tri(top[tris[t * 3]], top[tris[t * 3 + 1]], top[tris[t * 3 + 2]], n)
		for i in pts.size():
			var i2 := (i + 1) % pts.size()
			var mid: Vector3 = (b.v[top[i]] + b.v[top[i2]]) * 0.5
			var out: Vector3 = mid - c
			b.tri(top[i], top[i2], bot[i2], out)
			b.tri(top[i], bot[i2], bot[i], out)
	# the gem: an oval cut stone, its facets each their own smoothing group (flat, so they flash)
	b.paint(Color(PALETTE["gem"]), P_GEM)
	var rim := []
	var tab := []
	var cnt := 12
	for j in cnt:
		var a := TAU * j / cnt
		var d := ax * cos(a) * 0.95 + ay * sin(a) * 1.12
		rim.append(c + d * GEM_R + n * 0.006)
		tab.append(c + d * GEM_R * 0.52 + n * 0.019)
	var tip := c + n * 0.021
	for j in cnt:
		var j2 := (j + 1) % cnt
		b.group()
		var i0: int = b.add(rim[j], Vector2(float(j) / cnt, 0.0))
		var i1: int = b.add(rim[j2], Vector2(float(j2) / cnt, 0.0))
		var i2: int = b.add(tab[j2], Vector2(float(j2) / cnt, 0.5))
		var i3: int = b.add(tab[j], Vector2(float(j) / cnt, 0.5))
		var o: Vector3 = ((rim[j] + rim[j2]) * 0.5 - c).normalized() + n
		b.tri(i0, i1, i2, o)
		b.tri(i0, i2, i3, o)
		b.group()
		b.tri(b.add(tab[j], Vector2(0, 1)), b.add(tab[j2], Vector2(0, 1)), b.add(tip, Vector2(0, 1)), n)
	# (its back, sunk under the setting)
	b.group()
	var back: int = b.add(c - n * 0.002)
	for j in cnt:
		b.tri(back, b.add(rim[(j + 1) % cnt]), b.add(rim[j]), -n)


# Her choker: a slim silver band round her neck where the head meets the body (it also covers that join), with a
# small blue diamond-cut gem at the front.
const CHOKER_Y := 1.921


static func _neck_at(y: float) -> Vector3:
	# (the head's neck or the figure's sheath over it, whichever is outside)
	var r := maxf(K.curve(H.NECK, y), F.neck_skin_r(y))
	return Vector3(r, F.neck_zc(y), r * 1.05)


static func _choker(b) -> void:
	b.group()
	b.paint(Color(1, 1, 1, A_RIM), P_PLATE)
	var rings := []
	for e in [[-0.0125, 0.0004], [-0.0105, 0.0032], [0.0105, 0.0032], [0.0125, 0.0004]]:
		var y := CHOKER_Y + float(e[0])
		var n := _neck_at(y)
		var ring := []
		for j in 49:
			var a := TAU * j / 48.0
			ring.append(Vector3(sin(a) * (n.x + float(e[1])), y, n.y + cos(a) * (n.z + float(e[1]))))
		rings.append(ring)
	b.tube(rings, false)
	# the gem: a little rhombus, its four facets each flat
	var nf := _neck_at(CHOKER_Y)
	var c := Vector3(0.0, CHOKER_Y - 0.002, nf.y + nf.z + 0.0032)
	var fwd := Vector3(0, 0, 1)
	var corners := [c + Vector3(0, 0.011, 0), c + Vector3(0.0075, 0, 0), c + Vector3(0, -0.013, 0), c + Vector3(-0.0075, 0, 0)]
	var tip := c + fwd * 0.0065
	b.paint(Color(PALETTE["gem"]), P_GEM)
	for j in 4:
		var j2 := (j + 1) % 4
		var o: Vector3 = (((corners[j] + corners[j2]) * 0.5 - c) as Vector3).normalized() + fwd
		b.group()
		b.tri(b.add(corners[j2], Vector2(0, 0)), b.add(corners[j], Vector2(0, 0)), b.add(tip, Vector2(0, 1)), o)
	b.group()
	var back: int = b.add(c - fwd * 0.002)
	for j in 4:
		b.tri(back, b.add(corners[j]), b.add(corners[(j + 1) % 4]), -fwd)


# The pointed plate under the belt's front: a shield-shaped tasset lying on the gown's fitted top, down to a point.
static func _fauld(b) -> void:
	b.group()
	b.paint(Color(1, 1, 1, A_FAULD), P_PLATE)
	var rows := []
	var uvs := []
	var nr := 9
	var nc := 13
	var y0 := F.WAIST_Y - 0.016
	var y1 := 1.215
	for i in nr + 1:
		var t := float(i) / nr
		var y := lerpf(y0, y1, t)
		var hw := 0.085 * pow(1.0 - t, 0.75) * (1.0 + 0.12 * sin(PI * t)) + 0.0015
		var row := []
		var uvr := []
		for j in nc + 1:
			var v := -1.0 + 2.0 * j / nc
			var x := v * hw
			var p := _gown_pt(y, x / maxf(Vector2(_gown_pt(y, 0.0).x, _gown_pt(y, 0.0).z).length(), 0.1))
			var ra := Vector3(p.x, 0.0, p.z).normalized()
			row.append(p + ra * (0.006 + 0.004 * (1.0 - v * v)))
			uvr.append(Vector2(x, y))
		rows.append(row)
		uvs.append(uvr)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), false, uvs)
	# (its rim)
	b.group()
	b.paint(Color(1, 1, 1, A_RIM), P_PLATE)
	var path := []
	for i in nr + 1:
		path.append(rows[i][0])
	for i in range(nr - 1, -1, -1):
		path.append(rows[i][nc])
	b.round_tube(path, Vector3(0, 0, 1), 6, func(_t: float) -> float: return 0.0035, true)


static func _armour_mesh() -> ArrayMesh:
	if _cache.has("armour"):
		return _cache["armour"]
	var b := K.Bag.new()
	b.use(F.rule())
	for side: float in [-1.0, 1.0]:
		_pauldron(b, side)
		_bracer(b, side)
	_belt(b)
	_gem(b)
	b.use(F.skirt_rule())
	_fauld(b)
	_cache["armour"] = b.commit()
	return _cache["armour"]


# ================================================================ the gown: billowing storm cloud

# The bell below the hips: [y, half width, half depth], flaring to a wide, cloudy hem on the floor (fuller than a plain
# gown: the billows stand out on top of it). Above it the gown is fitted: her own waist and hips, eased out.
const BELL := [[0.0, 0.6, 0.53], [0.12, 0.575, 0.505], [0.3, 0.52, 0.455], [0.6, 0.44, 0.38], [0.9, 0.365, 0.31],
		[1.05, 0.325, 0.27], [1.15, 0.295, 0.24], [1.25, 0.265, 0.205]]
const GOWN_TOP := 1.4
const GOWN_EASE := [[1.12, 0.032], [1.25, 0.017], [1.35, 0.009], [1.42, 0.007]]
const ROLLS_FROM := 1.17     # where the billows begin (just under the hips' widest)


# The cloud's billows: long, low swells swept by the wind (the same wind as her hair), [th (round from her front), y,
# half length along the sweep, half width across it (metres), how far it stands out, the sweep's slope], in rough
# rows from the hips down (longer and a little prouder toward the hem); a fixed seed, so every copy is the same cloud.
# The sweep runs down toward her right on her front and her back alike (and level at her sides): `SWEEP` metres down
# for each metre across.
const SWEEP := 0.42


static func _puffs() -> Array:
	if _cache.has("puffs"):
		return _cache["puffs"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 51461
	var out := []
	var y := ROLLS_FROM - 0.05
	while y > -0.06:
		var low := smoothstep(1.1, 0.1, y)
		var rw := lerpf(0.066, 0.09, low)
		var rl := rw * lerpf(3.3, 3.6, low)
		var circ := TAU * lerpf(0.33, 0.55, low)
		var n := maxi(5, int(round(circ / (rl * 1.25))))
		var off := rng.randf() * TAU
		for i in n:
			var th := fposmod(off + TAU * (float(i) + rng.randf_range(-0.2, 0.2)) / n, TAU)
			var w := rw * rng.randf_range(0.8, 1.2)
			out.append([th, y + rng.randf_range(-0.03, 0.03), rl * rng.randf_range(0.8, 1.25), w,
					w * lerpf(0.22, 0.52, low) * rng.randf_range(0.75, 1.15), SWEEP * cos(th)])
		y -= rw * rng.randf_range(1.35, 1.6)
	_cache["puffs"] = out
	return out


# How far out the cloud billows at height y, th round from her front: the swells blended softly into each other (a
# smooth maximum, so they flow together instead of meeting in creases), fading in under the hips. [how far, 0..1: low
# between swells .. a swell's crest].
static func _billow(y: float, th: float) -> Vector2:
	var k := smoothstep(ROLLS_FROM + 0.02, ROLLS_FROM - 0.18, y)
	if k <= 0.0:
		return Vector2(0.0, 0.55)
	var R := lerpf(0.33, 0.55, smoothstep(1.1, 0.1, y))
	var acc := 0.0
	var top := 0.0
	var on := 0.0
	for pf: Array in _puffs():
		var dy: float = y - float(pf[1])
		var rl: float = pf[2]
		if absf(dy) >= rl:
			continue
		var dth := fposmod(th - float(pf[0]) + PI, TAU) - PI
		var dx := dth * R
		if absf(dx) >= rl * 1.2:
			continue
		# (along the sweep and across it: the swell lies along a line falling SWEEP per metre toward her right)
		var sl: float = pf[5]
		var ln := sqrt(1.0 + sl * sl)
		var al := (dx + sl * dy) / ln
		var ac := (dy - sl * dx) / ln
		var q := pow(al / rl, 2.0) + pow(ac / float(pf[3]), 2.0)
		if q >= 1.0:
			continue
		var w := (1.0 - q) * (1.0 - q)
		var h: float = float(pf[4]) * w
		acc += pow(h, 4.0)
		if h > top:
			top = h
			on = w
	var best := pow(acc, 0.25)
	return Vector2(best * k, lerpf(0.55, clampf(on, 0.0, 1.0), k))


# The gown's surface at height y, `th` round from her front toward her left: fitted to her waist and hips, easing into
# a bell that falls from just under them, cloud rolls on it. The hem drifts a little to her right (the same wind as her
# hair) and trails behind.
static func _gown_pt(y: float, th: float) -> Vector3:
	var hw := K.curve(F._col(BELL, 1), y)
	var hd := K.curve(F._col(BELL, 2), y)
	var bell := Vector3(sin(th) * hw, y, cos(th) * hd - 0.02 - 0.03 * pow(1.0 - y / 1.25, 2.0))
	if cos(th) < 0.0:
		bell.z *= 1.0 + 0.2 * smoothstep(0.7, 0.0, y) * smoothstep(0.0, -0.8, cos(th))   # the train
	bell.x -= 0.05 * pow(smoothstep(1.0, 0.0, y), 1.5)
	var k := smoothstep(1.2, 1.0, y)
	var p := bell
	if k < 1.0:
		var yf := maxf(y, F.HIP_Y)
		var fit := F.torso_th(yf, th, K.curve(GOWN_EASE, yf), 1.0)
		fit.y = y
		p = fit.lerp(bell, k)
	var bw := _billow(y, th)
	var out := Vector3(p.x, 0.0, p.z).normalized()
	return p + out * bw.x


static func _gown_mesh() -> ArrayMesh:
	if _cache.has("gown"):
		return _cache["gown"]
	var b := K.Bag.new()
	b.use(F.skirt_rule())
	var rings := []
	var m := 96
	# rows: the fitted top, then evenly down the rolls (about eight a roll), then the hem rolled under
	var ys := []
	for i in 9:
		ys.append(lerpf(GOWN_TOP, ROLLS_FROM + 0.02, float(i) / 8.0))
	var n_low := 50
	for i in range(1, n_low + 1):
		ys.append(lerpf(ROLLS_FROM + 0.02, 0.03, float(i) / n_low))
	for y: float in ys:
		var ring := []
		for j in m:
			var th := TAU * j / m
			ring.append(_gown_pt(y, th))
		rings.append(ring)
	# the hem: the last roll tucks under itself onto the floor, so the cloud's edge is round, not a cut
	for e in [[0.012, 0.985], [0.004, 0.94]]:
		var ring := []
		for j in m:
			var th := TAU * j / m
			var p := _gown_pt(0.03, th)
			ring.append(Vector3(p.x * float(e[1]), float(e[0]), (p.z + 0.02) * float(e[1]) - 0.02))
		rings.append(ring)
	ys.append(0.012)
	ys.append(0.004)
	# paint each ring's points by how far out on a billow they are (COLOR.a): the tube writes the colour per vertex,
	# so lay the rings in one at a time
	var base := b.v.size()
	b.paint(Color(PALETTE["cloud"]), P_CLOUD)
	b.tube(rings, false)
	for i in rings.size():
		var y: float = ys[i]
		for j in m:
			var th := TAU * j / m
			var bw := _billow(maxf(y, 0.03), th)
			b.col[base + i * m + j] = Color(1, 1, 1, bw.y if y > 0.025 else 0.15)
	_cache["gown"] = b.commit()
	return _cache["gown"]


# Legs in pale silver stockings and silver slippers (the figure's legs and feet): hidden by the gown until she runs.
static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(F.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(PALETTE["stockings"]), P_STOCK)
		F.leg(b, side)
		b.group()
		b.paint(Color(1, 1, 1, A_SLIPPER), P_PLATE)
		F.foot(b, side, 0.003)
	_cache["legs"] = b.commit()
	return _cache["legs"]


# ================================================================ her crown: a halo of crackling lightning

# A ring floating over her head, tipped back a little: a thin white-hot core, a soft blue glow round it, and jagged
# arcs of lightning hugging the ring that snap on and off and jump to new shapes several times a second (HALO_SHADER,
# from TIME). Fitted to the head's hull (any angel's head). In the head bone's space.
const HALO_ARCS := 18
const HALO_TILT := 0.26


static func crown(hull: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "StormHalo"
	var top := -INF
	var hs := 0.0
	var z0 := INF
	var z1 := -INF
	for p in hull:
		top = maxf(top, p.y)
		hs = maxf(hs, absf(p.x))
	for p in hull:
		if p.y > top - 0.08:
			z0 = minf(z0, p.z)
			z1 = maxf(z1, p.z)
	var k := hs / 0.15
	var cz := (z0 + z1) * 0.5 if z1 > z0 else 0.0
	var c := Vector3(0, top + 0.075 * k, cz - 0.03 * k)
	var mi := MeshInstance3D.new()
	mi.name = "Halo"
	mi.mesh = _halo_mesh(k)
	mi.position = c
	mi.rotation = Vector3(-HALO_TILT, 0, 0)
	mi.material_override = K.material("storm_halo", HALO_SHADER, {"glow_col": Color(PALETTE["glow"]), "hot_col": Color(PALETTE["glow_hot"])})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	var l := OmniLight3D.new()
	l.name = "HaloLight"
	l.light_color = Color(0.55, 0.78, 1.0)
	l.light_energy = 0.5
	l.omni_range = 1.3 * k
	l.light_specular = 0.0
	l.light_volumetric_fog_energy = 0.0
	l.position = c
	n.add_child(l)
	return n


# The halo in its own space (the ring in the xz plane round the origin). UV2.x: what a vertex belongs to (0 the core,
# 0.5 the glow, 1 + i an arc), UV2.y how far along an arc; UV: (across the strand -1..1, round the ring 0..1).
static func _halo_mesh(k: float) -> ArrayMesh:
	var key := "halo_%.3f" % k
	if _cache.has(key):
		return _cache[key]
	var b := K.Bag.new()
	b.use(["head"])
	b.paint(Color(1, 1, 1), 0.0)
	var R := 0.13 * k
	var segs := 72
	# the core and the glow round it: two tubes round the ring
	for layer in [[0.0045, 0.0, 6], [0.02, 0.5, 8]]:
		b.group()
		var rings := []
		for s in segs:
			var a := TAU * s / segs
			var cen := Vector3(sin(a), 0, cos(a)) * R
			var out := Vector3(sin(a), 0, cos(a))
			var ring := []
			for j in int(layer[2]):
				var ph := TAU * j / int(layer[2])
				ring.append(cen + (out * cos(ph) + Vector3.UP * sin(ph)) * float(layer[0]) * k)
			rings.append(ring)
		rings.append(rings[0])
		var base := b.v.size()
		b.tube(rings, false)
		for i in range(base, b.v.size()):
			b.uv2[i] = Vector2(float(layer[1]), 0.0)
	# the arcs: jagged bolts round the ring, each over a stretch of it, jumping off it and back
	var rng := RandomNumberGenerator.new()
	rng.seed = 51460
	for i in HALO_ARCS:
		b.group()
		var a0 := TAU * i / HALO_ARCS + rng.randf_range(-0.1, 0.1)
		var span := rng.randf_range(0.5, 0.95)
		var pts := []
		var nn := 9
		for s in nn:
			var t := float(s) / (nn - 1)
			var a := a0 + span * t
			var jig := 0.0 if (s == 0 or s == nn - 1) else 1.0
			var r := R + jig * rng.randf_range(-0.022, 0.022) * k
			var y := jig * rng.randf_range(-0.026, 0.026) * k
			pts.append(Vector3(sin(a) * r, y, cos(a) * r))
		# (each arc a thin flat strand, crossed with a second so it reads from any side)
		for cross in [Vector3.UP, Vector3.ZERO]:
			var idx := []
			for s in nn:
				var p: Vector3 = pts[s]
				var tg: Vector3 = (pts[mini(s + 1, nn - 1)] - pts[maxi(s - 1, 0)]).normalized()
				var side: Vector3 = (tg.cross(Vector3(p.x, 0, p.z).normalized()) if cross == Vector3.UP else tg.cross(Vector3.UP)).normalized()
				var w := 0.0045 * k
				var t := float(s) / (nn - 1)
				idx.append([b.add(p + side * w, Vector2(-1, t), Vector2(1.0 + i, t)), b.add(p - side * w, Vector2(1, t), Vector2(1.0 + i, t))])
			for s in nn - 1:
				var o: Vector3 = (b.v[idx[s][0]] - b.v[idx[s][1]]).cross(pts[s + 1] - pts[s])
				b.tri(idx[s][0], idx[s][1], idx[s + 1][1], o)
				b.tri(idx[s][0], idx[s + 1][1], idx[s + 1][0], o)
	_cache[key] = b.commit_rigid()
	return _cache[key]


const HALO_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 glow_col; uniform vec3 hot_col;
varying vec2 who;

float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }

void vertex() {
	who = UV2;
	// an arc jumps to a new shape several times a second: its middle shoved about, its ends held on the ring
	if (UV2.x > 0.9) {
		float id = floor(UV2.x);
		float tick = floor(TIME * (6.0 + 3.35 * h3(vec3(id, 1.0, 2.0))) + id * 3.1);
		float t = UV2.y;
		float hold = sin(3.14159 * t);
		vec3 j = vec3(h3(vec3(id, tick, floor(t * 8.0 + 0.5))), h3(vec3(id, tick, 7.0 + floor(t * 8.0 + 0.5))),
				h3(vec3(id, tick, 13.0 + floor(t * 8.0 + 0.5)))) - 0.5;
		VERTEX += j * 0.03 * hold;
	}
}

void fragment() {
	vec3 v = normalize(VIEW);
	float a = 0.0;
	vec3 c = glow_col;
	if (who.x < 0.25) {
		// the core: white-hot, a soft flicker along it
		float f = 0.8 + 0.2 * h3(vec3(floor(UV.x * 40.0), floor(TIME * 9.5), 3.0));
		c = mix(glow_col, hot_col, 0.75);
		a = 1.6 * f;
	} else if (who.x < 0.75) {
		// the glow: strongest seen face-on to the tube, fading at its edges, breathing a little
		float facing = abs(dot(normalize(NORMAL), v));
		a = pow(facing, 2.5) * (0.42 + 0.12 * sin(TIME * 3.0 + UV.x * 25.0));
	} else {
		// an arc: on for a moment, off for a moment; bright down its middle, fading to its ends
		float id = floor(who.x);
		float tick = floor(TIME * (6.0 + 3.35 * h3(vec3(id, 1.0, 2.0))) + id * 3.1);
		float on = step(0.42, h3(vec3(id, tick, 5.0)));
		float core = 1.0 - smoothstep(0.0, 1.0, abs(UV.x));
		float ends = smoothstep(0.0, 0.12, who.y) * smoothstep(1.0, 0.88, who.y);
		c = mix(glow_col, hot_col, core * core);
		a = on * ends * (0.35 + 1.4 * core);
	}
	vec3 lit = pow(max(c, vec3(0.0)), vec3(2.2)) * a;
	// there is as much of it as it shows: with nothing behind it, in the Wardrobe, it stood there black (the light it adds is lit, whatever ALPHA is)
	ALPHA = pow(clamp(max(lit.r, max(lit.g, lit.b)), 0.000001, 1.0), 0.227);
	ALBEDO = lit / ALPHA;
}
"""


# ================================================================ her wings: storm-grey, tipped with lightning

# Built as lightkeeper.gd's (copied here, its proportions a little grander): three sections for the articulated wing
# system, "Arm" (from the shoulder), its child "Forearm" (pivot at the elbow) and its child "Hand" (pivot at the wrist),
# each its own "Feathers" mesh. The leading edge is one smooth curve wrapped in a soft rounded edge; coverts in rows
# like roof tiles; secondaries and tertials along the arm; ten primaries fanned from the hand. Every feather is a cupped
# vane (_vane); STORM_WING_SHADER draws them: storm grey above paling to silver at the leading edge, pale silver-grey
# beneath; each flight feather's tip glows electric blue (a glow that runs out along the wing and back, and now and
# then a spark up a quill).
const WING_ROOT := Vector3(0.085, 1.70, -0.135)
const WING_SCALE := 1.32
const G_ELBOW := Vector2(0.2, 0.3)
const G_WRIST := Vector2(0.44, 0.66)
const G_HAND := Vector2(0.67, 0.6)
const T_WRIST := 2.0 / 3.0


static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var mat := K.material("storm_wing", STORM_WING_SHADER, {"silver_col": Color("#eef1f6"), "storm_col": Color("#8b96a9"),
			"storm_dark_col": Color("#566174"), "under_col": Color("#cfd6e1"), "glow_col": Color(PALETTE["glow"]),
			"hot_col": Color(PALETTE["glow_hot"])})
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


# A joint of the wing (its plane's point) in the wing node's space.
static func _wj(q: Vector2, side: float) -> Vector3:
	return _wing_warp(Vector3(q.x * side, q.y, 0.0), side) * WING_SCALE


static func _wing_warp(p: Vector3, side: float) -> Vector3:
	var out := absf(p.x)
	var z := -0.12 * out * out - 0.04 * maxf(-p.y, 0.0) * out
	# (the wing rides the chest, the gown the hips and thighs: where the long inner feathers hang down past her waist
	# they lie back over the gown, WING_CLEAR behind it, never in it, or they slid in and out of its back as she ran
	# (Ted, Dec 8). Measured with the wing folded back as wing_motion.gd holds it (WING_FOLD: between standing, 0.55, and
	# running, 0.82) and moved straight back from there, so the fold never swings the moved feathers in across her spine
	# into the other wing. The whole thickness of the wing moves together, so the feathers keep their layers.)
	var root := Vector3(WING_ROOT.x * side, WING_ROOT.y, WING_ROOT.z)
	var folded := root + Basis(Vector3.UP, side * WING_FOLD) * (Vector3(p.x, p.y, z) * WING_SCALE)
	var push := _gown_push(folded.x, folded.y, folded.z) / WING_SCALE
	return Vector3(p.x + side * sin(WING_FOLD) * push, p.y, p.z + z - cos(WING_FOLD) * push)


# How far a point of the wing's sheet at (x, y, z) (model space) must move back to be WING_CLEAR behind the gown:
# a soft ramp (no crease where the push begins), from a grid of the gown's back made once.
const WING_CLEAR := 0.035
const WING_FOLD := 0.7
const CLEAR_SOFT := 0.025


static func _gown_push(x: float, y: float, z: float) -> float:
	if y > 1.44 or y < 0.9:
		return 0.0
	# (x -0.45..0.45 every 2 cm, y 0.9..1.44 every 2 cm: the wing never reaches lower)
	if not _cache.has("gown_back"):
		var g := PackedFloat32Array()
		for i in 46:
			for j in 28:
				g.append(_gown_back(-0.45 + 0.02 * i, 0.9 + 0.02 * j))
		_cache["gown_back"] = g
	var gb: PackedFloat32Array = _cache["gown_back"]
	var fx := clampf((x + 0.45) / 0.02, 0.0, 44.999)
	var fy := clampf((y - 0.9) / 0.02, 0.0, 26.999)
	var i0 := int(fx)
	var j0 := int(fy)
	var tx := fx - i0
	var ty := fy - j0
	var b := lerpf(lerpf(gb[i0 * 28 + j0], gb[i0 * 28 + j0 + 1], ty), lerpf(gb[(i0 + 1) * 28 + j0], gb[(i0 + 1) * 28 + j0 + 1], ty), tx)
	var s := z - (b - WING_CLEAR)
	if s <= -CLEAR_SOFT:
		return 0.0
	if s >= CLEAR_SOFT:
		return s
	return (s + CLEAR_SOFT) * (s + CLEAR_SOFT) / (4.0 * CLEAR_SOFT)


# The gown's back surface (z) behind the point (x, y); 1 (nothing to clear) where x is beyond its side.
static func _gown_back(x: float, y: float) -> float:
	var sd := 1.0 if x >= 0.0 else -1.0
	var lo := PI      # (x 0)
	var hi := PI - sd * PI * 0.5   # (her side)
	if absf(_gown_pt(y, hi).x) < absf(x):
		return 1.0
	for k in 12:
		var m := (lo + hi) * 0.5
		if absf(_gown_pt(y, m).x) < absf(x):
			lo = m
		else:
			hi = m
	return _gown_pt(y, (lo + hi) * 0.5).z


# The leading edge at t (0 the shoulder, 1/3 the elbow, 2/3 the wrist, 1 the hand's tip): one smooth curve.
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


# Across the wing at t: in its plane, square to the leading edge, toward the trailing edge.
static func _edge_dn(t: float) -> Vector2:
	var tg := (_edge(minf(t + 0.01, 1.0)) - _edge(maxf(t - 0.01, 0.0))).normalized()
	var dn := Vector2(tg.y, -tg.x)
	return dn if dn.y <= 0.0 else -dn


# The way a feather rooted at t points (angle in the wing's plane, 0 straight out, -PI/2 straight down): the
# secondaries hang down and a little in toward her, the primaries fan out from the wrist toward the tip.
static func _dir_a(t: float) -> float:
	if t < T_WRIST:
		return lerpf(-1.56, -1.34, t / T_WRIST)
	return lerpf(-1.36, -0.56, pow((t - T_WRIST) / (1.0 - T_WRIST), 0.95))


# The section a feather rooted at edge fraction t belongs to.
static func _sec(t: float) -> int:
	return 0 if t < 1.0 / 3.0 else (1 if t < T_WRIST else 2)


# How deep the wing's layers are at t (thick over the arm, thinner over the hand).
static func _thick(t: float) -> float:
	return 0.62 * lerpf(1.0, 0.5, smoothstep(0.5, 1.0, t))


# A layer's own small step at t (each feather a hair deeper than the one before it toward the tip, so neighbours in
# a row never share a plane). `face` 1 above, -1 beneath.
static func _stagger(t: float, face: float) -> float:
	return (-0.006 + 0.008 * t) * face


static var _edge_pts := PackedVector2Array()


# The colour fields at q: [paleness above (white toward the leading edge), greyness beneath (deeper in the wing)].
static func _fields(q: Vector2) -> Vector2:
	if _edge_pts.is_empty():
		for i in 61:
			_edge_pts.append(_edge(float(i) / 60.0))
	var d := INF
	for i in 60:
		var a := _edge_pts[i]
		var ab := _edge_pts[i + 1] - a
		var h := clampf((q - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		d = minf(d, q.distance_to(a + ab * h))
	return Vector2(0.75 * (1.0 - smoothstep(0.015, 0.13, d)) + 0.12 * smoothstep(0.1, 0.0, q.x) * smoothstep(-0.2, 0.1, q.y),
			smoothstep(0.08, 0.38, d))


# One feather: a vane from `root` along `dir`, `len` long, `hw` its half width (the leading vane `outer` times that),
# rows at `us` along it, columns at `vs` across. shape: 0 a primary (tapering to a rounded point, emarginated when
# `em` > 0), 1 a secondary (blunt, rounded), 2 a covert (short, round). z: its depth; cup lifts its middle, drop
# lowers its tip (toward `face`'s underside), curve bends it back along its length. UV = (across -1..1, along 0..1),
# UV2 = (seed, length), COLOR = (pos, paleness above, greyness beneath, 1), part = kind.
static func _vane(b, side: float, root: Vector2, dir: Vector2, len: float, hw: float, outer: float, z: float, shape: int,
		kind: float, seed: float, pos: float, us: Array, vs: Array, cup: float, drop: float, curve := 0.0, em := 0.0) -> void:
	b.group()
	var perp := Vector2(-dir.y, dir.x)      # (toward the wing's tip / leading edge: the narrow outer vane's side)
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
			var f := _fields(q)
			b.paint(Color(pos, f.x, f.y, 1.0), kind)
			row.append(b.add(_wing_warp(Vector3(q.x * side, q.y, zz), side) * WING_SCALE, Vector2(v, u), Vector2(seed, len)))
		idx.append(row)
	for i in us.size() - 1:
		for j in vs.size() - 1:
			b.tri(idx[i][j], idx[i][j + 1], idx[i + 1][j + 1], Vector3.FORWARD)
			b.tri(idx[i][j], idx[i + 1][j + 1], idx[i + 1][j], Vector3.FORWARD)


const US_PRIMARY := [0.0, 0.12, 0.28, 0.44, 0.58, 0.7, 0.8, 0.88, 0.94, 0.98, 1.0]
const US_SECONDARY := [0.0, 0.22, 0.44, 0.64, 0.8, 0.9, 0.96, 1.0]
const US_COVERT := [0.0, 0.55, 0.86, 1.0]
const VS_FLIGHT := [-1.0, -0.3, 0.3, 1.0]
const VS_COVERT := [-1.0, 0.0, 1.0]


static func _wing_meshes(side: float) -> Array:
	var key := "swing_%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var bags := [K.Bag.new(), K.Bag.new(), K.Bag.new()]
	for bg in bags:
		bg.use(["chest"])
	# ---- primaries: ten, from the hand, fanned and separate at their tips, the outer ones longest
	for i in 10:
		var s := float(i) / 9.0
		var t := lerpf(T_WRIST + 0.01, 0.985, s)
		var root := _edge(t) + _edge_dn(t) * 0.022
		var a := lerpf(-1.38, -0.56, pow(s, 0.95))
		var len := lerpf(0.56, 0.9, s) - 0.07 * pow(s, 5.0)
		var z := (0.001 + 0.007 * s) * _thick(t)
		_vane(bags[2], side, root, Vector2(cos(a), sin(a)), len, 0.036, 0.5, z, 0, 0.0, K.hash1(i + 0.5), s, US_PRIMARY, VS_FLIGHT,
				0.008, 0.045 * len * _thick(t), 0.03, smoothstep(0.6, 1.0, s))
	# ---- secondaries and tertials: along the forearm and arm, hanging to a white trailing edge
	for i in 21:
		var f := float(i) / 20.0
		var t := lerpf(T_WRIST - 0.015, 0.025, f)       # from the wrist in toward her
		var root := _edge(t) + _edge_dn(t) * 0.045
		var a := _dir_a(t)
		var len := lerpf(0.5, 0.45, smoothstep(0.0, 0.6, f)) + 0.05 * smoothstep(0.75, 1.0, f)
		var out := smoothstep(0.06, 0.3, root.x)       # (the innermost ones hang straight, clear of her back)
		var z := (-0.002 + _stagger(t, 1.0)) * _thick(t)
		_vane(bags[_sec(t)], side, root, Vector2(cos(a), sin(a)), len, 0.042, 0.78, z, 1, 1.0, K.hash1(i + 20.5), f, US_SECONDARY,
				VS_FLIGHT, 0.006, 0.035 * len * out, 0.015)
	# ---- coverts, above (face 1) and beneath (face -1): rows of [kind of row, offset behind the edge, length, half
	# width, count, t from, t to, layer depth]
	for face: float in [1.0, -1.0]:
		var rows := [
			["greater", 0.1, 0.2, 0.034, 21, 0.01, T_WRIST - 0.01, 0.013],
			["primary", 0.045, 0.19, 0.026, 10, T_WRIST + 0.005, 0.97, 0.016],
			["median", 0.068, 0.13, 0.03, 19, 0.0, T_WRIST - 0.02, 0.021],
			["lesser", 0.036, 0.085, 0.027, 18, 0.0, T_WRIST - 0.02, 0.029],
			["marginal", 0.012, 0.06, 0.021, 26, 0.0, 0.975, 0.037],
		]
		for r: Array in rows:
			if face < 0.0 and r[0] == "median":
				continue        # (beneath: greater, lesser and marginal underwing coverts)
			var cnt: int = r[4]
			for i in cnt:
				var t := lerpf(float(r[5]), float(r[6]), (float(i) + 0.5) / cnt)
				var dn := _edge_dn(t)
				var root := _edge(t) + dn * float(r[1])
				var a := _dir_a(t) + (0.12 if r[0] == "marginal" else 0.0)
				var len: float = float(r[2]) * lerpf(1.0, 0.8, smoothstep(T_WRIST, 1.0, t))
				var z := (-float(r[7]) * face + _stagger(t, face)) * _thick(t)
				_vane(bags[_sec(t)], side, root, Vector2(cos(a), sin(a)), len, float(r[3]), 0.9, z, 2, 2.0,
						K.hash1(i * 7.3 + float(r[1]) * 131.0 + face), t, US_COVERT, VS_COVERT, 0.008 * face, 0.002 * face)
		# the alula: three small stiff feathers at the wrist, lying along the hand's leading edge
		for i in 3:
			var t := T_WRIST + 0.01
			var a := -0.18 - 0.12 * i
			_vane(bags[2], side, _edge(t) + _edge_dn(t) * (0.006 + 0.006 * i), Vector2(cos(a), sin(a)), 0.075 - 0.012 * i, 0.014,
					0.6, (-0.05 * face - 0.002 * i * face) * _thick(t), 2, 2.0, K.hash1(i + 40.0 + face), t, US_COVERT, VS_COVERT,
					0.01 * face, 0.002 * face)
	_edge_tube(bags, side)
	var out := []
	for bg in bags:
		out.append(bg.commit_rigid())
	_cache[key] = out
	return out


# The wing's leading edge: a soft rounded edge over the bones, one per section, from just in front of the edge line
# back over the marginal coverts' roots (above and beneath), slimmer toward the tip. COLOR.a: 1 its upper side.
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
			var endk := sqrt(1.0 - smoothstep(0.9, 1.0, t))       # (closing to a point at the very tip)
			var aw := 0.021 * lerpf(1.0, 0.6, smoothstep(0.5, 1.0, t)) * endk
			var az := 0.047 * _thick(t) * endk
			var cen := e + dn * 0.012
			var row := []
			for j in sides:
				var ph := TAU * j / sides
				var q := cen + dn * aw * cos(ph)
				var f := _fields(q)
				b.paint(Color(t, f.x, f.y, smoothstep(0.35, -0.35, sin(ph))), 3.0)
				row.append(b.add(_wing_warp(Vector3(q.x * side, q.y, az * sin(ph)), side) * WING_SCALE, Vector2(float(j) / sides, t),
						Vector2(0.37 + 0.1 * k, 0.1)))
			ids.append(row)
			cens.append(_wing_warp(Vector3(cen.x * side, cen.y, 0.0), side) * WING_SCALE)
		for i in n - 1:
			for j in sides:
				var j2 := (j + 1) % sides
				var o: Vector3 = (b.v[ids[i][j]] as Vector3) - (cens[i] as Vector3)
				b.tri(ids[i][j], ids[i][j2], ids[i + 1][j2], o)
				b.tri(ids[i][j], ids[i + 1][j2], ids[i + 1][j], o)


const STORM_WING_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 silver_col; uniform vec3 storm_col; uniform vec3 storm_dark_col; uniform vec3 under_col;
uniform vec3 glow_col; uniform vec3 hot_col;
varying float kind;
varying vec2 sl;
varying vec4 vc;

void vertex() {
	kind = CUSTOM0.w;
	sl = UV2;
	vc = COLOR;
}

float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }

void fragment() {
	float v = UV.x;
	float u = UV.y;
	float seed = sl.x;
	float len = sl.y;
	float pos = vc.r;
	float pale = vc.g;
	float ugrey = vc.b;
	bool dorsal = FRONT_FACING;
	// storm grey above, paling to silver toward the leading edge; pale silver-grey beneath
	vec3 top = mix(storm_col, silver_col, pale);
	vec3 col;
	float glow = 0.0;
	float av = abs(v);
	// the glow runs out along the wing and back, slowly
	float run = 0.75 + 0.25 * sin(TIME * 2.1 - pos * 6.0 + seed * 2.0);
	if (kind > 2.5) {
		// the leading edge: silver, tiny scalloped feathers over it
		col = mix(mix(silver_col, under_col, 0.2), top, vc.a);
		vec2 sp = vec2(UV.y * 150.0, UV.x * 14.0);
		sp.x += 0.5 * floor(sp.y);
		float sc = length(vec2(fract(sp.x) - 0.5, (fract(sp.y) - 0.15) * 0.6));
		float scf = smoothstep(0.25, 0.9, fwidth(sp.x));
		col *= mix(0.94 + 0.07 * smoothstep(0.15, 0.5, sc), 0.98, scf);
	} else {
		if (kind < 1.5) {
			// flight feathers (primaries and secondaries): deepening toward the tip, the tip itself electric blue,
			// glowing, the glow reaching furthest up the middle
			vec3 base = dorsal ? mix(top, storm_dark_col, smoothstep(0.35, 0.85, u) * 0.55) : mix(under_col, storm_col, 0.3 * ugrey);
			float start = (kind < 0.5 ? 0.78 : 0.82) - 0.06 * (1.0 - av);
			glow = smoothstep(start - 0.05, start + 0.09, u);
			col = mix(base, glow_col, glow * 0.85);
		} else {
			// coverts: grey paling toward the leading edge above, silver beneath; the greater coverts' tips a fine blue fringe
			col = dorsal ? top : mix(silver_col, under_col, 0.6 * ugrey);
			glow = smoothstep(0.88, 0.99, u) * 0.45 * step(0.5, pos + 0.5) * (1.0 - pale);
			col = mix(col, glow_col, glow * 0.6);
		}
		// barbs sweep out from the rachis toward the tip (fading out where they would shimmer)
		float ph = (u * len - av * 0.025) * 650.0;
		float barbs = 0.5 + 0.5 * sin(ph + seed * 40.0);
		barbs = mix(barbs, 0.5, smoothstep(0.2, 0.7, fwidth(ph) / 6.2832));
		col *= 0.97 + 0.045 * barbs;
		// the rachis: a fine pale line down the middle, tapering; now and then a spark runs up a flight feather's
		float rw = mix(0.05, 0.012, u);
		float rl = (1.0 - smoothstep(rw, rw + 1.5 * fwidth(v), av)) * (1.0 - smoothstep(0.85, 0.98, u));
		col = mix(col, mix(col * 0.75 + 0.2, glow_col, glow), rl * 0.6);
		if (kind < 1.5) {
			float tick = floor(TIME * 2.0 + seed * 17.0);
			float spark = step(0.9, h3(vec3(seed * 91.0, tick, 2.0)));
			float head = fract(TIME * 2.0 + seed * 17.0);
			glow = max(glow, spark * rl * smoothstep(0.25, 0.0, abs(u - (1.0 - head))) * 1.5);
		}
		// soft shading: the covered root darker, each feather's edge a touch darker, each a hair different
		col *= 1.0 - 0.14 * (1.0 - smoothstep(0.0, 0.45, u)) * (kind > 1.5 ? 0.7 : 1.0);
		col *= 1.0 - 0.07 * smoothstep(0.7, 1.0, av);
		col *= 0.975 + 0.045 * h3(vec3(seed * 29.0, 1.0, 1.0));
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.75;
	SPECULAR = 0.35;
	EMISSION = pow(max(mix(glow_col, hot_col, 0.25 * glow), vec3(0.0)), vec3(2.2)) * glow * run * 1.6;
	BACKLIGHT = vec3(0.12, 0.13, 0.15) + pow(glow_col, vec3(2.2)) * glow * 0.4;
}
"""


# ================================================================ the body's material and shader

static func material(skin_hex: String, two_sided: bool, no_shadows := false) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	if skin_hex != "":
		params["skin_col"] = Color(skin_hex)
	var head := "shader_type spatial;\nrender_mode diffuse_burley%s%s;\n" % [", cull_disabled" if two_sided else "",
			", shadows_disabled" if no_shadows else ""]
	return K.material("storm_seraph" + ("2" if two_sided else "") + ("n" if no_shadows else ""), head + SHADER.replace("$NECKLINE", _neckline_code()), params)


# The plate's neckline for the shader (the figure's line for NECK_V, whatever is set when this is asked).
static func _neckline_code() -> String:
	var was := [F._oy, F._ow, F._op]
	F.use_open(NECK_V[0], NECK_V[1], NECK_V[2])
	var code := F.neckline_code()
	F.use_open(was[0], was[1], was[2])
	return code


const SHADER := """
uniform vec3 skin_col; uniform vec3 rim_blue_col;
uniform vec3 silver_col; uniform vec3 silver_dark_col; uniform vec3 silver_hi_col;
uniform vec3 glow_col; uniform vec3 glow_hot_col; uniform vec3 gem_col;
uniform vec3 cloud_col; uniform vec3 cloud_mid_col; uniform vec3 cloud_dark_col; uniform vec3 cloud_deep_col; uniform vec3 cloud_blue_col;
uniform vec3 stockings_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;
$NECKLINE

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vcol = COLOR;
	// the gown billows: slow swells running round and down it, strongest low down and on the billows' crowns
	if (part > 2.5 && part < 3.5) {
		float k = smoothstep(1.2, 0.15, rp.y);
		float a = atan(rp.x, rp.z);
		float sw = rp.y - 0.42 * rp.x;
		float w = 0.6 * sin(TIME * 0.9 + sw * 9.0 + a * 2.0) + 0.4 * sin(TIME * 1.37 - sw * 13.0 + a * 3.0 + 1.3);
		VERTEX += NORMAL * w * 0.011 * k * (0.5 + 0.5 * COLOR.a);
	}
}

float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }

// A lightning bolt from a to b: six straight strokes zig-zagging either side of the line (each corner its own random
// reach, from `seed`). Returns the distance to it and how far along it the nearest point is (0..1).
vec2 bolt(vec2 p, vec2 a, vec2 b, float amp, float seed) {
	vec2 d = b - a;
	vec2 nrm = normalize(vec2(-d.y, d.x));
	float best = 1e9;
	float tb = 0.0;
	vec2 prev = a;
	for (int i = 1; i <= 6; i++) {
		float t = float(i) / 6.0;
		float j = 0.0;
		if (i < 6) {
			j = (0.45 + 0.55 * h3(vec3(seed, float(i), 3.0))) * (i % 2 == 0 ? 1.0 : -1.0);
		}
		vec2 cur = a + d * (t + (i < 6 ? 0.06 * (h3(vec3(seed, float(i), 9.0)) - 0.5) : 0.0)) + nrm * j * amp;
		vec2 pa = p - prev;
		vec2 ba = cur - prev;
		float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
		float dd = length(pa - ba * h);
		if (dd < best) { best = dd; tb = (float(i) - 1.0 + h) / 6.0; }
		prev = cur;
	}
	return vec2(best, tb);
}

// An engraved bolt on the silver: a dark groove with a glowing inlay down its middle.
void engrave(float d, float w, inout vec3 c, inout vec3 emit, inout float metal, float pulse) {
	float groove = inside(d - w);
	float inlay = inside(d - w * 0.42);
	c = mix(c, silver_dark_col, groove * 0.8);
	metal *= 1.0 - 0.6 * groove;
	c = mix(c, mix(glow_col, glow_hot_col, 0.3), inlay);
	emit += glow_col * (inlay * (0.9 + 0.6 * pulse) + exp(-d / (w * 1.6)) * 0.22 * pulse);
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
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.0);
	// polished silver: the sky's light from the reflected direction (so it reads as silver indoors too), brushed faintly
	float env = smoothstep(-0.45, 0.75, reflect(-wv, wn).y);
	vec3 silver = mix(silver_col, silver_hi_col, 0.3 * env) * (0.86 + 0.16 * env) * (0.97 + 0.05 * n3(rp * vec3(40.0, 900.0, 40.0)));
	float pulse = 0.5 + 0.5 * sin(TIME * 1.7 + rp.y * 9.0);
	bool is_silver = false;
	if (part < 0.5) {
		// skin (her head's: storm_seraph_head.gd draws it the same)
		c = skin_col * (0.98 + 0.03 * n3(rp * 140.0));
		// (up her chest and neck the skin's fill eases to her face's, so face, neck and chest share one shade tone:
		// Ted, Dec 9, "in shade the base of the neck and upper chest go dark/mauve")
		back = mix(skin_col * vec3(0.5, 0.2, 0.15) * 0.4, vec3(0.63, 0.55, 0.5), smoothstep(1.7, 1.9, rp.y) * (1.0 - smoothstep(0.14, 0.22, abs(rp.x))));
		c = mix(c, rim_blue_col, fres * 0.12);
		rough = 0.5;
		spec = 0.4;
	} else if (part < 1.5) {
		// the silver pieces (COLOR.a says which)
		is_silver = true;
		c = silver;
		float kind = vcol.a;
		if (kind > 0.9) {
			// a pauldron's cap: a bolt down its crest from the shoulder to the edge, a fine line either side
			vec2 bl = bolt(vec2(UV.x, UV.y), vec2(0.0, 0.19), vec2(0.0, 0.322), 0.011, 7.0);
			engrave(bl.x, 0.0017, c, emit, metal, pulse);
			float lines = band(abs(UV.x) - 0.045, 0.0007) * step(0.2, UV.y);
			c = mix(c, silver_dark_col, lines * 0.6);
		} else if (kind > 0.7) {
			// a lame: fine engraved lines either side of its crest
			float ridge = band(abs(UV.x) - 0.045, 0.0007);
			c = mix(c, silver_dark_col, ridge * 0.55);
		} else if (kind > 0.5) {
			// a bracer: bolts along its outside and inside, engraved rings near its ends
			float ph = UV.x * 6.2832;
			float ax = abs(rp.x);
			vec2 q1 = vec2(atan(sin(ph), cos(ph)) * 0.045, ax);
			vec2 q2 = vec2(atan(sin(ph - 3.1416), cos(ph - 3.1416)) * 0.045, ax);
			vec2 b1 = bolt(q1, vec2(0.0, 0.735), vec2(0.0, 0.93), 0.011, 11.0 + sign(rp.x));
			vec2 b2 = bolt(q2, vec2(0.0, 0.745), vec2(0.0, 0.92), 0.008, 21.0 + sign(rp.x));
			engrave(min(b1.x, b2.x), 0.0015, c, emit, metal, pulse);
			float rings = band(ax - 0.721, 0.0008) + band(ax - 0.942, 0.0008);
			c = mix(c, silver_dark_col, clamp(rings, 0.0, 1.0) * 0.7);
		} else if (kind > 0.35) {
			// the belt: a zig-zag engraved all the way round
			float s = atan(rp.x, rp.z) * 0.2;
			float z = abs(fract(s / 0.032) - 0.5) * 4.0 - 1.0;
			float d = abs(rp.y - 1.41 - 0.0075 * z) * 0.8;
			engrave(d, 0.0013, c, emit, metal, pulse);
		} else if (kind > 0.25) {
			// the pointed plate: a bolt down its middle to the point, an engraved border
			vec2 bl = bolt(UV, vec2(0.0, 1.385), vec2(0.0, 1.235), 0.014, 5.0);
			engrave(bl.x, 0.0017, c, emit, metal, pulse);
		} else if (kind > 0.15) {
			// the slippers: plain silver
		} else {
			// rims and the gem's setting: brighter, more polished
			c = mix(silver, silver_hi_col, 0.25);
			rough = 0.2;
		}
		rough = kind > 0.15 ? 0.28 : 0.2;
		spec = 0.6;
	} else if (part < 2.5) {
		// the bodice: silver plate below the neckline (the figure's line: NECK_V), skin above it
		float ax = abs(rp.x);
		float front = smoothstep(-0.01, 0.03, rp.z);
		float neck = mix(mix(1.765, min(neck_line(ax), 1.895), front), 1.895, smoothstep(0.085, 0.1, ax));
		float dn = rp.y - neck;
		if (dn > 0.0) {
			c = skin_col * (0.98 + 0.03 * n3(rp * 140.0)) * cleave_ao(rp);
			back = mix(skin_col * vec3(0.5, 0.2, 0.15) * 0.4, vec3(0.63, 0.55, 0.5), smoothstep(1.7, 1.9, rp.y) * (1.0 - smoothstep(0.14, 0.22, abs(rp.x))));
			c = mix(c, rim_blue_col, fres * 0.12);
			rough = 0.5;
			spec = 0.4;
		} else {
			is_silver = true;
			c = silver;
			// the rim along the neckline: raised and bright, a dark line under it
			float rim = band(dn + 0.0055, 0.0038);
			float under = band(dn + 0.011, 0.0007);
			float fr = step(0.0, rp.z);
			// a filigree line under each cup, and one down her middle
			float arc = band(rp.y - (1.552 + 2.4 * (ax - 0.077) * (ax - 0.077)), 0.0009) * step(ax, 0.15) * fr * step(rp.y, neck - 0.012);
			float midl = band(rp.x, 0.0008) * fr * step(rp.y, 1.6) * step(1.44, rp.y);
			c = mix(c, silver_dark_col, clamp(arc + midl, 0.0, 1.0) * 0.7);
			// lightning bolts: one each side from under the bust's outer edge down toward her middle at the waist, a
			// smaller one beside it lower down; on her back the same
			vec2 q = vec2(ax, rp.y);
			float sd = rp.z > 0.0 ? 0.0 : 40.0;
			vec2 b1 = bolt(q, vec2(0.138, 1.585), vec2(0.03, 1.445), 0.012, 3.0 + sd);
			vec2 b2 = bolt(q, vec2(0.165, 1.52), vec2(0.105, 1.44), 0.008, 13.0 + sd);
			engrave(min(b1.x, b2.x), 0.0018, c, emit, metal, pulse);
			c = mix(c, mix(silver, silver_hi_col, 0.5), rim * 0.8);
			c = mix(c, silver_dark_col, under * 0.7);
			rough = 0.28;
			spec = 0.6;
			float fold = fold_ao(rp);
			c *= fold;
			emit *= fold;
		}
	} else if (part < 3.5) {
		// the gown: a storm cloud, pale silver-white at her waist darkening through blue-grey to deep slate at the hem;
		// its swells lit on their crests and shaded between, wind-swept streaks running with them (down toward her right,
		// as her hair blows), drifting slowly with the wind
		float bill = vcol.a;
		float a = atan(rp.x, rp.z);
		float hgt = clamp((rp.y - 0.02) / 1.15, 0.0, 1.0);
		vec3 base = mix(cloud_deep_col, cloud_dark_col, smoothstep(0.0, 0.32, hgt));
		base = mix(base, cloud_mid_col, smoothstep(0.25, 0.62, hgt));
		base = mix(base, cloud_col, smoothstep(0.58, 0.95, hgt));
		float sw = rp.y - 0.42 * rp.x;
		vec3 sp = vec3(rp.x * 2.2 + TIME * 0.035, sw * 26.0, rp.z * 2.2);
		float st = n3(sp) * 0.6 + n3(sp * vec3(2.1, 2.3, 2.1) + 7.0) * 0.4;
		float fine = n3(vec3(rp.x * 7.0 + TIME * 0.05, sw * 70.0, rp.z * 7.0));
		float wisp = smoothstep(0.5, 0.78, st);
		float dark = smoothstep(0.42, 0.2, st);
		float lt = smoothstep(0.05, 0.85, bill) * (0.85 + 0.15 * smoothstep(-0.2, 0.6, NORMAL.y + 0.3));
		c = base * mix(0.74, 1.1, lt);
		c = mix(c, mix(base, cloud_col, 0.45) * 1.08, wisp * 0.45 * (0.5 + 0.5 * lt));
		c *= 1.0 - 0.2 * dark - 0.06 * (fine - 0.5);
		// (a cold blue in the shadowed hollows)
		c = mix(c, cloud_blue_col * mix(0.35, 0.8, hgt), (1.0 - lt) * 0.16);
		rough = 0.95;
		spec = 0.12;
		back = c * 0.3;
		// lightning INSIDE the cloud: a vein in each of eight stretches round the gown, struck now and then (a whole-
		// number hash per vein per strike), flickering while it lasts, its light blurred through the cloud round it
		float rr = length(rp.xz);
		vec2 p = vec2(a * rr, rp.y);
		float Lv = 6.2832 / 8.0;
		float vi0 = floor((a + 3.1416) / Lv);
		float vcore = 0.0;
		float vglow = 0.0;
		for (int k = -1; k <= 1; k++) {
			float vi = mod(vi0 + float(k), 8.0);
			float rate = 0.37 + 0.33 * h3(vec3(vi, 1.0, 15.0));
			float ph = TIME * rate + h3(vec3(vi, 2.0, 15.0)) * 9.0;
			float tick = floor(ph);
			float f = fract(ph);
			if (h3(vec3(vi, tick, 16.0)) < 0.45) { continue; }
			float on = (1.0 - smoothstep(0.18, 0.42, f)) * step(0.35, fract(ph * 23.0) + 0.3 * step(f, 0.08));
			float a0 = -3.1416 + (vi0 + float(k)) * Lv + Lv * (0.25 + 0.5 * h3(vec3(vi, tick, 17.0)));
			float y0 = 0.4 + 0.6 * h3(vec3(vi, tick, 18.0));
			float ln = 0.16 + 0.14 * h3(vec3(vi, tick, 19.0));
			float slope = -0.42 * cos(a0) - 0.25;
			vec2 va = vec2(a0 * rr, y0);
			vec2 vb = va + normalize(vec2(-1.0, slope)) * ln * (h3(vec3(vi, tick, 20.0)) < 0.5 ? 1.0 : -1.0);
			vec2 bl = bolt(p, va, vb, 0.022, vi * 5.0 + tick);
			vec2 mid = mix(va, vb, 0.4 + 0.3 * h3(vec3(vi, tick, 21.0)));
			vec2 br = bolt(p, mid, mid + vec2(0.04 * (h3(vec3(vi, tick, 22.0)) - 0.5), -0.1), 0.012, vi * 9.0 + tick + 30.0);
			float d = min(bl.x, br.x + 0.0008);
			float fw = min(fwidth(d), 0.003) + 1e-5;
			vcore = max(vcore, (1.0 - smoothstep(0.0025 - fw, 0.0025 + fw, d)) * on);
			vglow = max(vglow, (exp(-d / 0.02) * 0.8 + exp(-d / 0.08) * 0.35) * on);
		}
		vec3 vein_c = mix(glow_col, glow_hot_col, 0.55);
		c = mix(c, vein_c, vcore * 0.85);
		c = mix(c, c + glow_col * 0.25, vglow * 0.6);
		emit += vein_c * vcore * 2.0 + glow_col * vglow * 0.75;
		// the hem's lightning: a big bolt in each of twelve stretches round the hem, re-forming and crawling along from one
		// end as it strikes, then fading; a fork down to the floor from some of them
		p = vec2(a * 0.56, rp.y);
		float L = 6.2832 / 12.0;
		float ci0 = floor((a + 3.1416) / L);
		float lit = 0.0;
		float halo = 0.0;
		for (int k = -1; k <= 1; k++) {
			float ci = mod(ci0 + float(k), 12.0);
			float rate = 0.74 + 0.87 * h3(vec3(ci, 1.0, 5.0));
			float ph = TIME * rate + h3(vec3(ci, 2.0, 5.0)) * 9.0;
			float tick = floor(ph);
			float f = fract(ph);
			if (h3(vec3(ci, tick, 6.0)) < 0.25) { continue; }
			float a0 = -3.1416 + (ci0 + float(k)) * L;
			vec2 pa = vec2((a0 + 0.03) * 0.56, 0.08 + 0.2 * h3(vec3(ci, tick, 7.0)));
			vec2 pb = vec2((a0 + L - 0.03) * 0.56, 0.08 + 0.2 * h3(vec3(ci, tick, 8.0)));
			vec2 bl = bolt(p, pa, pb, 0.05, ci * 7.0 + tick);
			float reveal = smoothstep(0.0, 0.3, f) * 1.15;
			float fade = 1.0 - smoothstep(0.6, 1.0, f);
			float on = step(bl.y, reveal) * fade * (0.75 + 0.25 * step(0.5, fract(ph * 11.0)));
			// (a fork to the floor from its middle, on some strikes)
			vec2 m = mix(pa, pb, 0.4 + 0.2 * h3(vec3(ci, tick, 9.0)));
			vec2 fb = bolt(p, m, vec2(m.x + 0.04, 0.0), 0.016, ci * 3.0 + tick + 50.0);
			float fork = step(0.45, h3(vec3(ci, tick, 10.0))) * step(0.5, reveal) * fade;
			float d = min(bl.x + (1.0 - on) * 9.0, fb.x + (1.0 - fork) * 9.0);
			// (d jumps at each stretch's edge: the antialiasing width is capped, or the edges drew as lines)
			float fw = min(fwidth(d), 0.003) + 1e-5;
			lit = max(lit, 1.0 - smoothstep(0.0055 - fw, 0.0055 + fw, d));
			halo = max(halo, (exp(-d / 0.022) + 0.4 * exp(-d / 0.07)) * max(on, fork));
		}
		vec3 bolt_c = mix(glow_col, glow_hot_col, 0.75);
		c = mix(c, bolt_c, lit);
		c = mix(c, c + glow_col * 0.3, clamp(halo, 0.0, 1.0) * 0.5);
		emit += bolt_c * lit * 4.0 + glow_col * halo * 1.3;
		if (!FRONT_FACING) { c *= 0.62; emit *= 0.35; }
	} else if (part < 4.5) {
		// the gem: deep storm blue, lit from within; its facets flash as she turns
		float f = pow(max(dot(normalize(NORMAL), normalize(VIEW)), 0.0), 4.0);
		float beat = 0.5 + 0.5 * sin(TIME * 2.2);
		c = mix(gem_col * 0.7, glow_hot_col, f * 0.45);
		emit = gem_col * (0.8 + 0.5 * beat) + glow_col * f * 0.7;
		rough = 0.06;
		spec = 0.9;
	} else {
		// pale silver stockings
		c = stockings_col * (0.96 + 0.04 * n3(rp * 200.0));
		rough = 0.42;
		spec = 0.5;
		c = mix(c, rim_blue_col, fres * 0.2);
	}
	if (is_silver) {
		metal = 0.42 * (1.0 - 0.6 * smoothstep(0.3, 0.7, max(max(emit.r, emit.g), emit.b)));
		emit += silver_hi_col * env * 0.07;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2));
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = is_silver || (part > 2.5 && part < 4.5) ? 0.15 : 0.2;
	RIM_TINT = 0.5;
}
"""
