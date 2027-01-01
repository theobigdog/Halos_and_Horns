# The Bog Brute (demon; Dec 9, the three more demons: Ted, "Add all of them"). Ted's picture
# tools/previews/concepts/dec9/sludge.png showed a monster from a film: it was used for MASS and MOOD only (a hulking
# brown swamp creature, curled horns, swamp gas rising, dripping). Nothing of that film is here: he is an ORIGINAL
# swamp-mud brute, made of mud, peat and moss (never filth), goofy more than grim. Kept clearly apart from the Earth
# Elemental (lean stag-skull wood and granite) and the Magma Golem (basalt plates and lava): he is ROUND, WET and
# GLOSSY, a big soft lump of a swamp.
#   - his body of its own (Characters.TALL_FIGURE has no entry: only his own pieces mix with him), shaped on the tall
#     men's figure (tall_figure_m.gd, M: its torso, arms, legs and joins, so every joint bends as theirs do) and made a
#     hulk by bulk(): great round boulder shoulders rising beside his head, a hump of a back, a pot belly with a fold
#     over it, gorilla forearms, thick elephant legs; slumps of mud all over (lumps in the shape), runs of
#     mud down him with fat beads at their ends;
#   - the mud is the shader's (bog_brute_head.gd): wet and glossy low down and in the runs (a clear coat over it),
#     drying to a pale crust that cracks into cells on what faces up (his shoulders, the hump, his head), bubbles
#     that swell and pop in the wet, grit and peat fibres, duckweed in drifts round his feet;
#   - swamp gas: three vents (raised mud lips, glowing green down their throats) on his hump and shoulder, wisps of
#     green gas curling up off them and little gas bubbles rising and popping (Bog_Gas: its own see-through material,
#     moved in its shader; no particles);
#   - swamp junk stuck in him: a green glass bottle half sunk in his belly, an old boot heel-out of his left thigh,
#     reeds and two cattails sprouting from his left shoulder's moss, pebbles; and a little frog sitting on a lily pad
#     on his right shoulder (whimsy);
#   - big mud paws (three fat fingers and a thumb, stubby dark claws, mud dripping off the fingertips) and round
#     elephant feet with three toenails and mud squelching out round them;
#   - wings (Ted: "maybe you find a creative way to add wings"): demon_wings.gd's skeleton of a wing (the rig folds and
#     flaps it) with materials of their own: mud-caked root bones, and a membrane that is a patchwork of overlapping
#     lily pads, each with its veins, notch and reddish rim, bog-weed between them, the trailing edge scalloped by
#     the pads' own round edges;
#   - his head, neck, crown and the one shader: bog_brute_head.gd.
# Model space at rest (tall_kit.gd), skinned by the Bag.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const BH = preload("res://scripts/tall/bog_brute_head.gd")
const DemonWings = preload("res://scripts/demon_wings.gd")
const MouthRig = preload("res://scripts/mouth_rig.gd")

const MOUTH_ROLES := ["demon"]
const NAME := "BogBrute"
const LABEL := "Bog Brute"
const ROLE := "demon"
const CROWN := "horns_bog"
const CROWN_LABEL := "Muddy"
const PALETTE := BH.PALETTE

const WING_ROOT := Vector3(0.14, 1.79, -0.35)
const WING_SCALE := 0.8

static var _cache := {}
static var _zct := PackedFloat32Array()


# ---------------- the pieces Characters asks for ----------------

static func add(sk: Skeleton3D, slot: String, role: String, _skin_hex: String) -> void:
	var m := BH.material()
	match slot:
		"head":
			var hm := m
			var mouth := role in MOUTH_ROLES
			if mouth:
				# (his own copy: the mouth's swamp-light brightens with his jaw alone)
				hm = BH.own(m)
				MouthRig.mouth_material(sk, hm)
			BH.add(sk, hm, mouth)
		"upper":
			K.put(sk, "Bog_Upper", _upper_mesh(), m)
			var gas := K.put(sk, "Bog_Gas", _gas_mesh(), _gas_material())
			gas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		"lower":
			K.put(sk, "Bog_Lower", _lower_mesh(), m)


static func hull() -> PackedVector3Array:
	return BH.hull()


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return BH.crown(hull_pts, BH.material())


# Demon wings of the bog: demon_wings.gd's mesh (tagged for wing_motion), our own shaders. A little small for his bulk
# (they still lift him: that's the joke).
static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	n.set_meta("fold", {"back": 0.07})   # (shut, wing_fold.gd: clear of his hump)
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


# ---------------- small tools ----------------

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


static func _tab(t: Array, x: float, col: int) -> float:
	if x <= float(t[0][0]):
		return t[0][col]
	for i in t.size() - 1:
		var x1: float = t[i + 1][0]
		if x <= x1:
			var x0: float = t[i][0]
			var f := (x - x0) / (x1 - x0)
			f = f * f * (3.0 - 2.0 * f)
			return lerpf(t[i][col], t[i + 1][col], f)
	return t[t.size() - 1][col]


# A weight rule that gives every vertex the skin's weights at one point (a vent, a pebble, the frog: rigid on what it
# sits on, never sheared by a joint).
static func _fixed(p: Vector3) -> Callable:
	var w := M.body_weights(p)
	return func(_q: Vector3) -> Dictionary: return w


static func _bone(bone: String) -> Callable:
	return func(_q: Vector3) -> Dictionary: return {bone: 1.0}


# The bag's mesh with its first `count` points (all if -1) moved through bulk (his build), skinned as they were
# where the figure put them; normals from the moved shape, rest normals in CUSTOM1.
static func _bulked(b, count := -1) -> ArrayMesh:
	var n: int = b.v.size() if count < 0 else count
	var m0: ArrayMesh = b.commit()
	for i in n:
		b.v[i] = bulk(b.v[i])
	var a0 := m0.surface_get_arrays(0)
	var a1 := (b.commit() as ArrayMesh).surface_get_arrays(0)
	a1[Mesh.ARRAY_BONES] = a0[Mesh.ARRAY_BONES]
	a1[Mesh.ARRAY_WEIGHTS] = a0[Mesh.ARRAY_WEIGHTS]
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a1, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return BH.finish(out)


# A ball of directions round c (surf(d) -> the offset that way), every vertex given UV2 u2.
static func _ball(b, c: Vector3, lat: int, lon: int, surf: Callable, u2 := Vector2.ZERO) -> void:
	var rows := []
	var u2s := []
	for i in lat + 1:
		var th := PI * float(i) / lat
		var row := []
		var ur := []
		for j in lon:
			var ph := TAU * float(j) / lon
			var d := Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph))
			row.append(c + surf.call(d))
			ur.append(u2)
		rows.append(row)
		u2s.append(ur)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - c, true, [], u2s)


# ---------------- his build: the men's figure made a hulk ----------------
# (the body, the runs and the moss are built on M's surfaces, then every point is moved through bulk(); the weights
# stay those of the figure's own points, so he bends exactly as it does. bulk() depends on the point alone, so two
# surfaces that meet on the figure still meet on him.)
# along the arm: [x, how much fatter]: heavy ape arms, one smooth mass from the shoulder to the wrist (no domes at the
# joints: they read as armour pads)
const ARM_F := [[0.13, 1.3], [0.22, 1.95], [0.3, 2.15], [0.4, 2.05], [0.5, 1.92], [0.6, 1.82], [0.7, 1.9], [0.8, 2.08],
		[0.9, 2.15], [1.0, 2.0], [1.2, 1.8]]
# his forearms (and the hands on them) drawn this much longer past the elbow: long ape arms, the mitts hanging low
const STRETCH := 1.45
const HAND_SCALE := 1.55
# down the leg: [y, out, in, front, back]: short-looking, thick, bowed legs, kept off each other on the inside
const LEG_F := [[0.0, 1.95, 1.45, 1.9, 1.95], [0.1, 2.05, 1.45, 2.0, 2.05], [0.25, 1.95, 1.4, 1.95, 1.95], [0.4, 1.9, 1.32, 1.95, 1.9],
		[0.55, 1.9, 1.25, 1.95, 1.9], [0.7, 1.92, 1.18, 2.0, 1.95], [0.85, 1.92, 1.1, 2.0, 2.05], [1.0, 1.78, 1.02, 1.8, 1.9],
		[1.2, 1.3, 1.0, 1.18, 1.26]]
# the trunk: [y, wider, deeper in front, deeper behind]: narrow hips, a great hump, the chest falling away under his
# jaw (the belly and the hump are added on top: _torso_f)
const TORSO_F := [[0.955, 1.12, 1.15, 1.3], [1.05, 1.16, 1.3, 1.38], [1.12, 1.2, 1.45, 1.38], [1.2, 1.24, 1.55, 1.36],
		[1.3, 1.26, 1.58, 1.36], [1.4, 1.26, 1.5, 1.42], [1.5, 1.28, 1.36, 1.6], [1.58, 1.3, 1.3, 1.85], [1.66, 1.34, 1.28, 2.15],
		[1.74, 1.4, 1.22, 2.4], [1.8, 1.46, 1.12, 2.45], [1.86, 1.5, 1.02, 2.25], [1.92, 1.42, 0.95, 1.9], [1.975, 1.2, 0.9, 1.4]]


static func _zc(y: float) -> float:
	if _zct.is_empty():
		_zct.resize(121)
		for i in 121:
			var yy := clampf(0.9 + 0.01 * i, M.CROTCH_Y + 0.005, M.TOP_Y - 0.005)
			_zct[i] = 0.5 * (M.torso_point(yy, PI * 0.5).z + M.torso_point(yy, -PI * 0.5).z)
	var f := clampf((y - 0.9) / 0.01, 0.0, 119.999)
	var i := int(f)
	var zc := lerpf(_zct[i], _zct[i + 1], f - i)
	return lerpf(zc, M.neck_zc(clampf(y, 1.84, 2.04)), smoothstep(1.86, 1.95, y))


# Slow lumps in the mud, the same for anything at that place (so runs and moss stay on the skin), and slumps: soft
# rolls of mud sagging round him, as a melting candle has, in patches.
static func _lump(p: Vector3) -> float:
	var roll := 0.04 * smoothstep(0.4, 0.75, BH.vn(Vector3(p.x * 4.0, p.y * 2.0, p.z * 4.0) + Vector3(5.0, 2.0, 8.0))) * (0.5 + 0.5 * sin(p.y * 42.0 + 6.0 * BH.vn(p * 3.0)))
	return 1.0 + roll + 0.1 * (BH.vn(p * 6.0 + Vector3(3.0, 1.0, 7.0)) - 0.5) + 0.05 * (BH.vn(p * 15.0 + Vector3(1.0, 8.0, 2.0)) - 0.5)


# Along the arm: where a point x out from the middle is drawn (the forearm longer).
static func _ax(ax: float) -> float:
	return ax if ax <= M.ELBOW_X else M.ELBOW_X + (ax - M.ELBOW_X) * STRETCH


static func _torso_f(p: Vector3) -> Vector3:
	var y := p.y
	var zc := _zc(y)
	var dz := p.z - zc
	var ax := absf(p.x)
	var sx := _tab(TORSO_F, y, 1)
	var sz := _tab(TORSO_F, y, 2) if dz > 0.0 else _tab(TORSO_F, y, 3)
	var front := smoothstep(0.0, 0.09, dz) * smoothstep(0.24, 0.06, ax)
	var back := smoothstep(0.0, -0.09, dz) * smoothstep(0.3, 0.08, ax)
	if dz > 0.0:
		# a fold where his chest slumps onto his belly
		sz -= 0.03 * g(y - 1.52, 0.05) * smoothstep(0.17, 0.03, ax)
	var l := _lump(p)
	# a skirt of mud sagging off his hips at the sides and back, its edge uneven
	l *= 1.0 + 0.075 * (0.5 + BH.vn(Vector3(p.x * 9.0, 2.0, p.z * 9.0))) * g(y - 1.0, 0.045) * (1.0 - front)
	var q := Vector3(p.x * sx * l, y, zc + dz * sz * l)
	# a great sagging belly, a crease under its overhang, a slumped roll over the chest's fold
	q.z += 0.17 * g(y - 1.24, 0.15) * g(p.x, 0.19) * front
	q.y -= 0.05 * g(y - 1.15, 0.1) * g(p.x, 0.19) * front
	q.z -= 0.02 * g(y - 1.04, 0.05) * front
	q.z += 0.03 * g(y - 1.56, 0.025) * front
	# (and the chest falls away under his jaw)
	q.z -= 0.04 * g(y - 1.9, 0.05) * front
	q = _muscles(q, q.y, dz)
	q.x *= 1.0 - 0.08 * smoothstep(1.86, 1.975, y) * smoothstep(0.12, 0.25, ax)
	# a great hump over his shoulder blades rising behind his head, and the shoulders' top line pushed up beside it
	q.z -= 0.14 * g(y - 1.8, 0.13) * g(p.x, 0.24) * back
	q.y += 0.11 * smoothstep(1.68, 1.94, y) * smoothstep(0.4, 0.1, ax) * (1.0 if dz < 0.0 else 0.5)
	return q


# (Dec 10, Ted's T17: "The Bog Brute's chest and groin are just a little too dark, especially the chest. You can't see
# any definition there.") The forms under the mud, in his own (bulked) space, so the light finds them: two broad
# slabs of pectoral with a hard lower edge (a shadow line under each), the breastbone's groove between them, the upper
# abdominals as two rows of soft blocks on the top of his belly either side of a centre line, the edge of the belly
# muscle and the obliques rolling over his hips, and a loincloth of matted peat hung from a thick roll of mud under the
# belly, falling in folds (bog_brute_head.gd's `forms()` paints the same shapes: keep the two together).
static func _muscles(q: Vector3, y: float, dz: float) -> Vector3:
	var fr := smoothstep(0.0, 0.05, dz)
	if fr <= 0.0:
		return q
	var px := absf(q.x)
	var sx := signf(q.x)
	# the pectorals: full under the collarbone, fullest low, then a crisp fold into the shadow under them
	var pec := g(px - 0.098, 0.062) * smoothstep(1.85, 1.69, y) * smoothstep(1.592, 1.63, y)
	q.z += 0.03 * pec * fr
	q.x += sx * 0.006 * pec * smoothstep(0.06, 0.14, px) * fr
	# the breastbone's groove between them
	q.z -= 0.008 * g(q.x, 0.013) * smoothstep(1.57, 1.62, y) * smoothstep(1.86, 1.78, y) * fr
	# the upper abdominals: a centre groove and two rows of blocks on the top of the belly
	var rect := smoothstep(0.15, 0.115, px)
	q.z -= 0.006 * g(q.x, 0.011) * smoothstep(1.22, 1.32, y) * smoothstep(1.56, 1.5, y) * fr
	for yl: float in [1.47, 1.395]:
		q.z -= 0.0045 * g(y - yl - 0.6 * px * px, 0.011) * smoothstep(0.006, 0.02, px) * rect * fr
	# the belly muscle's outer edge, and the obliques swelling over the hips beside it
	q.z -= 0.006 * g(px - 0.14, 0.014) * smoothstep(1.12, 1.22, y) * smoothstep(1.56, 1.46, y) * fr
	q.x += sx * 0.012 * g(y - 1.16, 0.07) * smoothstep(0.12, 0.2, px) * fr
	# the loincloth: a roll of mud under the belly (its belt), the matted peat below it standing off him a little and
	# falling in folds, its hem uneven
	var belt := g(y - 1.07, 0.016) * smoothstep(0.26, 0.18, px)
	q.z += 0.01 * belt * fr
	var cloth := smoothstep(1.075, 1.04, y) * smoothstep(0.22, 0.15, px)
	var fold := 0.5 + 0.5 * sin(q.x * 70.0 + 0.8 * sin(q.x * 31.0))
	q.z += (0.008 + 0.007 * fold) * cloth * fr
	return q


static func _arm_f(p: Vector3, side: float) -> Vector3:
	var ax := absf(p.x)
	var c := M.arm_center(side, clampf(ax, M.ARM_X0, 1.12))
	var d := p - c
	d.x = 0.0
	var f := _tab(ARM_F, ax, 1) * _lump(p)
	if d.y < 0.0:
		# (the underside, which hangs against his flank: less of it near the shoulder)
		f = lerpf(1.0 + (f - 1.0) * 0.35, f, smoothstep(0.32, 0.5, ax))
	else:
		# (the top, which faces out when it hangs: heavier)
		f = 1.0 + (f - 1.0) * 1.15
	var q := c + d * f
	q.x = _ax(ax) * side
	return q


static func _leg_f(p: Vector3) -> Vector3:
	var side := 1.0 if p.x >= 0.0 else -1.0
	var c := M.leg_center(side, clampf(p.y, M.LEG_BOT, M.LEG_TOP))
	var d := p - c
	var fx := _tab(LEG_F, p.y, 1) if d.x * side > 0.0 else lerpf(1.0, _tab(LEG_F, p.y, 2), smoothstep(0.0, 0.06, absf(p.x)))
	var fz := _tab(LEG_F, p.y, 3 if d.z > 0.0 else 4)
	var l := _lump(p)
	# (bowed: the knees out)
	c.x += side * 0.04 * g(p.y - 0.5, 0.2)
	return Vector3(c.x + d.x * fx * l, p.y, c.z + d.z * fz * l)


# A point of the figure (rest, model space) moved to where it is on him.
static func bulk(p: Vector3) -> Vector3:
	var ax := absf(p.x)
	var q := _torso_f(p)
	if p.y > 1.45:
		var wa := smoothstep(0.17, 0.32, ax) * lerpf(smoothstep(1.6, 1.72, p.y), 1.0, smoothstep(0.3, 0.42, ax))
		if wa > 0.0:
			q = q.lerp(_arm_f(p, 1.0 if p.x >= 0.0 else -1.0), wa)
	var wl := smoothstep(1.08, 0.94, p.y)
	if wl > 0.0:
		q = q.lerp(_leg_f(p), wl)
	return q


# Points the bag got from index i0 on, moved: scaled k about c, then shifted, then turned yaw about c (the hands and
# feet, built at the figure's size, made into his).
static func _reshape(b, i0: int, c: Vector3, k: Vector3, shift: Vector3, yaw := 0.0) -> void:
	var bs := Basis(Vector3.UP, yaw)
	for i in range(i0, b.v.size()):
		var d: Vector3 = (b.v[i] as Vector3) - c
		b.v[i] = c + shift + bs * (d * k)

# A point on the figure moved to him, and the outward normal there (from a second point further out).
static func _on(p0: Vector3, p1: Vector3) -> Array:
	var a := bulk(p0)
	var b := bulk(p1)
	return [a, (b - a).normalized()]


# A run of mud down him: control points from surf(t, d) (a point d off the figure at t 0..1), thin and sunk at its
# start, lying on the skin, ending in a fat bead. Wet (tone 0.2).
static func _run(b, surf: Callable, r: float, n := 16, sides := 7) -> void:
	r *= 1.5
	var pts := []
	for i in 6:
		var t := float(i) / 5.0
		var lift := lerpf(-0.85, 0.08, smoothstep(0.0, 0.3, t)) + 0.08 * g(t - 1.0, 0.18)
		pts.append(surf.call(t * 0.62, r * lift))
	var path := K.spline(pts, n)
	var cnt := path.size()
	var fr := K.frames(path, Vector3.FORWARD)
	var rings := []
	for i in cnt:
		var t := float(i) / (cnt - 1)
		var rr := r * (0.35 + 0.45 * smoothstep(0.0, 0.7, t) + 0.3 * g(t - 0.9, 0.09)) * sqrt(maxf(1.0 - pow(maxf(t - 0.93, 0.0) / 0.07, 2.0), 0.08))
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			ring.append((path[i] as Vector3) + (fr[i][0] as Vector3) * cos(a) * rr + (fr[i][1] as Vector3) * sin(a) * rr)
		rings.append(ring)
	var flow: Vector3 = ((path[cnt - 1] as Vector3) - (path[0] as Vector3)).normalized()
	b.group()
	b.paint(BH.axis_col(-flow, 0.2), BH.P_MUD)
	BH.loft(b, rings, func(_i: int, _j: int) -> Color: return BH.axis_col(-flow, 0.2),
			func(_i: int, _j: int) -> Vector2: return Vector2.ZERO, true)


# A moss cushion over a patch of surface: surf(u, v, d) (u, v 0..1 across the patch), domed H high in the middle, its
# ragged edge sunk under the skin.
static func _pad(b, surf: Callable, nu: int, nv: int, H: float, seed: float, tone := 0.5) -> void:
	var rows := []
	for i in nu + 1:
		var u := float(i) / nu
		var row := []
		for j in nv + 1:
			var v := float(j) / nv
			var du := 2.0 * u - 1.0
			var dv := 2.0 * v - 1.0
			var ang := atan2(dv, du)
			var edge := 0.74 + 0.26 * BH.vn(Vector3(cos(ang) * 2.4 + seed, sin(ang) * 2.4, seed * 0.7))
			var rr := sqrt(du * du + dv * dv) / edge
			var dome := pow(maxf(1.0 - rr * rr, 0.0), 0.5)
			var lump := 0.75 + 0.5 * BH.vn(Vector3(u * 7.0 + seed, v * 7.0, seed))
			row.append(surf.call(u, v, H * dome * lump - 0.006 * (1.0 - dome)))
		rows.append(row)
	b.group()
	b.paint(Color(0.5, 0.5, 0.5, tone), BH.P_MOSS)
	var c: Vector3 = surf.call(0.5, 0.5, -0.05)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - c)


# ---------------- the upper body ----------------

static func _upper_mesh() -> ArrayMesh:
	if _cache.has("upper"):
		return _cache["upper"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.group()
	b.paint(BH.axis_col(Vector3.UP), BH.P_MUD)
	M.torso(b, 60, 0.0)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(BH.axis_col(Vector3.RIGHT * -side, 0.5), BH.P_MUD)
		M.arm(b, side, -1.0, 24)
	b.use(M.rule())
	_torso_runs(b)
	for side: float in [-1.0, 1.0]:
		_arm_runs(b, side)
	_upper_moss(b)
	var n: int = b.v.size()
	var rng := RandomNumberGenerator.new()
	rng.seed = 9311
	for side: float in [-1.0, 1.0]:
		var i0: int = b.v.size()
		_hand(b, side)
		var wr := Vector3(M.WRIST_X * side, M.ARM_Y, K.curve(M.ARM_ZS, 1.0))
		_reshape(b, i0, wr, Vector3.ONE * HAND_SCALE, Vector3((_ax(M.WRIST_X) - M.WRIST_X) * side, 0, 0))
		_arm_weed(b, side)
	_vents(b)

	_bottle(b)
	_reeds(b)
	_frog(b)
	_pebbles_upper(b, rng)

	_cache["upper"] = _bulked(b, n)
	return _cache["upper"]


# Runs of mud down his chest, belly, sides and back (the trunk's surface: a = 0 his left, PI/2 his front).
static func _torso_runs(b) -> void:
	var to := func(y: float, a: float, d: float) -> Vector3: return M.torso_out(y, a, d, 0.0)
	# [angle, from y, to y, radius, drift]
	var specs := [[PI * 0.5 + 0.62, 1.66, 1.38, 0.0105, 0.06],
			[PI - 0.3, 1.52, 1.2, 0.0095, -0.05], [0.25, 1.5, 1.15, 0.0095, 0.05],
			[-PI * 0.5 + 0.25, 1.7, 1.32, 0.012, 0.06], [-PI * 0.5 - 0.85, 1.38, 1.05, 0.0095, -0.04]]
	for sp in specs:
		var a0: float = sp[0]
		var y0: float = sp[1]
		var y1: float = sp[2]
		var r: float = sp[3]
		var dr: float = sp[4]
		_run(b, func(t: float, d: float) -> Vector3: return to.call(lerpf(y0, y1, t), a0 + dr * sin(t * 3.0), d), r)


# Down each arm toward the hand (in the T-pose "down" is out along it: hanging, it runs down to his fists).
static func _arm_runs(b, side: float) -> void:
	var specs := [[0.0, 0.3, 0.6, 0.012], [-1.4, 0.4, 0.66, 0.01], [0.5, 0.68, 0.95, 0.012]]
	for sp in specs:
		var ph: float = sp[0]
		var x0: float = sp[1]
		var x1: float = sp[2]
		var r: float = sp[3]
		_run(b, func(t: float, d: float) -> Vector3: return M.arm_point(side, lerpf(x0, x1, t), ph + 0.25 * sin(t * 4.0), d), r)


# Moss: a low cushion on his left shoulder's top for the reeds to grow from (the rest of his moss is the shader's,
# grown over what faces up, feathered into the mud).
static func _upper_moss(b) -> void:
	_pad(b, func(u: float, v: float, d: float) -> Vector3: return M.torso_out(lerpf(1.8, 1.92, u), lerpf(-0.75, 0.15, v), d, 0.0), 12, 12, 0.014, 1.7, 0.55)


# Bog-weed trailing off his arms: strands from the back of the upper arm and forearm, lying out along the arm (so they
# hang down it when his arms hang), swaying.
static func _arm_weed(b, side: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6100 + int(side)
	for k in 7:
		var x := lerpf(0.38, 0.92, float(k) / 6.0) + rng.randf_range(-0.03, 0.03)
		var ph := rng.randf_range(-2.6, -1.7)
		var p0 := M.arm_point(side, x, ph, 0.0)
		var on := _on(p0, M.arm_point(side, x, ph, 0.03))
		var root: Vector3 = (on[0] as Vector3) - (on[1] as Vector3) * 0.004
		var out: Vector3 = on[1]
		var lenw := rng.randf_range(0.08, 0.15)
		var along := Vector3(side, 0, 0)
		var pts := [root, root + along * lenw * 0.3 + out * 0.012, root + along * lenw * 0.65 + out * 0.02 + Vector3(0, 0, -0.01),
				root + along * lenw + out * 0.018 + Vector3(0, 0, rng.randf_range(-0.02, 0.01))]
		b.use(_fixed(p0))
		BH.branch(b, pts, 9, 5, func(t: float) -> float: return 0.0042 * (1.0 - 0.55 * t) + 0.001, BH.P_WEED,
				Color("#4f6e1c") if k % 2 == 0 else Color("#6f8a2a"), true, rng.randf())


# A mud paw: a thick palm, three fat fingers curling down and a thumb forward, stubby dark claws, mud dripping off the
# fingertips (which point down when his arms hang).
static func _hand(b, side: float) -> void:
	b.use(M.rule())
	var z0 := K.curve(M.ARM_ZS, 1.0) + 0.004
	var y0 := M.ARM_Y
	var rings := []
	for i in 10:
		var t := float(i) / 9.0
		var x := lerpf(0.95, 1.1, t)
		var hw := lerpf(0.068, 0.076, smoothstep(0.0, 0.5, t)) - 0.008 * smoothstep(0.85, 1.0, t)
		var hh := lerpf(0.058, 0.036, smoothstep(0.0, 0.8, t))
		var ring := []
		for j in 18:
			var a := TAU * j / 18.0
			var up := sin(a)
			var kn := 0.006 * g(t - 0.88, 0.1) * maxf(up, 0.0)
			var p := Vector3(x * side, y0 + up * (hh + kn) - 0.004, z0 + cos(a) * hw)
			p += Vector3(0, up, cos(a)).normalized() * 0.004 * (BH.vn(p * 30.0) - 0.5)
			ring.append(p)
		rings.append(ring)
	b.group()
	b.paint(BH.axis_col(Vector3.RIGHT * -side, 0.45), BH.P_MUD)
	b.tube(rings, false)
	b.group()
	b.blob(Vector3(1.1 * side, y0 - 0.006, z0), 7, 12, func(d: Vector3) -> Vector3: return d * Vector3(0.022, 0.034, 0.07))
	for f in 3:
		var z := z0 + lerpf(0.05, -0.05, f / 2.0)
		var len: float = [0.11, 0.122, 0.1][f]
		var x0 := 1.09
		var zs := z0 + (z - z0) * 1.15
		var pts := [Vector3(x0 * side, y0 - 0.002, z), Vector3((x0 + len * 0.42) * side, y0 - 0.008, lerpf(z, zs, 0.5)),
				Vector3((x0 + len * 0.78) * side, y0 - 0.028, zs), Vector3((x0 + len) * side, y0 - 0.06, zs)]
		_finger(b, pts, 0.026, 0.03, side, f)
	var thumb := [Vector3(0.99 * side, y0 - 0.01, z0 + 0.062), Vector3(1.035 * side, y0 - 0.02, z0 + 0.095),
			Vector3(1.07 * side, y0 - 0.04, z0 + 0.11)]
	_finger(b, thumb, 0.024, 0.026, side, 3)


# A fat mud finger along pts, a stubby claw out of its end, a drip hanging off it (some of them).
static func _finger(b, pts: Array, r: float, claw_len: float, side: float, k: int) -> void:
	b.use(M.rule())
	BH.branch(b, pts, 9, 9, func(t: float) -> float:
		return r * (1.0 - 0.18 * t) * (1.0 + 0.1 * g(t - 0.45, 0.08)) * sqrt(maxf(1.0 - pow(maxf(t - 0.85, 0.0) / 0.15, 2.0), 0.3)),
			BH.P_MUD, BH.axis_col(Vector3.RIGHT * -side, 0.45), true)
	var path := K.spline(pts, 9)
	var last: Vector3 = path[path.size() - 1]
	var dir: Vector3 = (last - (path[path.size() - 2] as Vector3)).normalized()
	var cpts := [last - dir * r * 0.6, last + dir * claw_len * 0.55 + Vector3.DOWN * claw_len * 0.1, last + dir * claw_len + Vector3.DOWN * claw_len * 0.35]
	BH.branch(b, cpts, 5, 7, func(t: float) -> float: return r * 0.62 * pow(1.0 - t, 0.9) + 0.0008, BH.P_CLAW, Color(0.5, 0.5, 0.5, 0.5), true)
	if k == 0:
		# mud hanging off the finger's underside, behind the claw
		var at: Vector3 = (path[6] as Vector3) + Vector3.DOWN * r * 0.75
		BH.drip(b, at, dir + Vector3.DOWN * 0.3, 0.03 + 0.008 * k, 0.0075, 0.17 * k + (0.4 if side > 0.0 else 0.0), 7)


# The swamp-gas vents: [the spot on the figure, a point further out, the lip's radius]. On his hump, his right
# shoulder's top and low between his shoulder blades.
static func _vent_spots() -> Array:
	if _cache.has("vent_spots"):
		return _cache["vent_spots"]
	var out := []
	for e in [[1.86, -PI * 0.5 - 0.62, 0.034], [1.84, -PI * 0.5 + 0.12, 0.03], [1.52, -PI * 0.5 + 0.35, 0.022]]:
		var p0 := M.torso_out(e[0], e[1], 0.0, 0.0)
		var p1 := M.torso_out(e[0], e[1], 0.04, 0.0)
		var on := _on(p0, p1)
		# (gas wants to go up: the vents lean their mouths up off the slope of his back)
		var up := ((on[1] as Vector3) + Vector3.UP * 0.9).normalized()
		out.append([p0, on[0], up, e[2]])
	_cache["vent_spots"] = out
	return out


# A vent: a raised ring of mud with a rolled lip, its throat going down dark into him (glowing at the bottom).
static func _vents(b) -> void:
	for v in _vent_spots():
		var c: Vector3 = v[1]
		var up: Vector3 = v[2]
		var R: float = v[3]
		var s1 := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
		var s2 := up.cross(s1).normalized()
		b.use(_fixed(v[0]))
		# [height along up, radius, depth into the throat (0 outside .. 1 deep)]
		var prof := [[-0.03, R * 1.9, 0.0], [-0.004, R * 1.65, 0.0], [0.012, R * 1.25, 0.0], [0.02, R * 1.0, 0.1], [0.022, R * 0.82, 0.2],
				[0.016, R * 0.62, 0.4], [0.0, R * 0.5, 0.65], [-0.025, R * 0.42, 0.9], [-0.045, R * 0.2, 1.0]]
		var rings := []
		var u2 := []
		for e in prof:
			var ring := []
			for j in 16:
				var a := TAU * j / 16.0
				var wob := 1.0 + 0.08 * sin(a * 3.0 + R * 300.0)
				ring.append(c + up * float(e[0]) + (s1 * cos(a) + s2 * sin(a)) * float(e[1]) * wob)
			rings.append(ring)
			u2.append(e[2])
		b.group()
		b.paint(BH.axis_col(Vector3.UP, 0.4), BH.P_VENT)
		BH.loft(b, rings, func(_i: int, _j: int) -> Color: return BH.axis_col(Vector3.UP, 0.4),
				func(i: int, _j: int) -> Vector2: return Vector2(u2[i], 0.0), false)


# A green glass bottle sunk neck-up in the right of his belly, its cork still in.
static func _bottle(b) -> void:
	var p0 := M.torso_out(1.3, PI * 0.5 + 0.62, 0.0, 0.0)
	var on := _on(p0, M.torso_out(1.3, PI * 0.5 + 0.62, 0.04, 0.0))
	var ax: Vector3 = ((on[1] as Vector3) + Vector3(-0.35, 0.75, 0.1)).normalized()
	var s1 := ax.cross(Vector3.UP).normalized()
	var s2 := ax.cross(s1).normalized()
	var base: Vector3 = (on[0] as Vector3) - ax * 0.07
	b.use(_fixed(p0))
	# [along, radius]: body, shoulder, neck, lip
	var prof := [[0.0, 0.0], [0.002, 0.026], [0.012, 0.031], [0.07, 0.031], [0.085, 0.027], [0.1, 0.016], [0.112, 0.0115],
			[0.15, 0.0108], [0.152, 0.0135], [0.16, 0.0135], [0.162, 0.011]]
	var rings := []
	var u2 := []
	for e in prof:
		var ring := []
		for j in 18:
			var a := TAU * j / 18.0
			ring.append(base + ax * float(e[0]) + (s1 * cos(a) + s2 * sin(a)) * maxf(float(e[1]), 0.0005))
		rings.append(ring)
		u2.append(float(e[0]) / 0.16)
	b.group()
	var glass := Color(PALETTE["glass"])
	b.paint(glass, BH.P_GLASS)
	BH.loft(b, rings, func(_i: int, _j: int) -> Color: return glass, func(i: int, _j: int) -> Vector2: return Vector2(u2[i], 0.0), false)
	# the cork
	var cork := []
	for e in [[0.15, 0.0098], [0.175, 0.0108], [0.18, 0.0]]:
		var ring := []
		for j in 12:
			var a := TAU * j / 12.0
			ring.append(base + ax * float(e[0]) + (s1 * cos(a) + s2 * sin(a)) * maxf(float(e[1]), 0.0005))
		cork.append(ring)
	b.group()
	var cc := Color("#a8825a")
	b.paint(cc, BH.P_BOOT)
	BH.loft(b, cork, func(_i: int, _j: int) -> Color: return cc, func(_i: int, _j: int) -> Vector2: return Vector2.ZERO, false)


# Reeds and two cattails sprouting from the moss on his left shoulder's top.
static func _reeds(b) -> void:
	var p0 := M.torso_out(1.875, -0.32, 0.0, 0.0)
	var on := _on(p0, M.torso_out(1.875, -0.32, 0.04, 0.0))
	var base: Vector3 = (on[0] as Vector3) - Vector3.UP * 0.01
	b.use(_fixed(p0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4421
	var greens := [Color("#6f8a2a"), Color("#86a03a"), Color("#5c7a24"), Color("#9aa84a"), Color("#77902e")]
	for k in 6:
		var ang := TAU * k / 6.0 + rng.randf_range(-0.3, 0.3)
		var off := Vector3(cos(ang), 0.0, sin(ang)) * rng.randf_range(0.006, 0.02)
		var lean := Vector3(cos(ang) * 0.35 + 0.15, 1.0, sin(ang) * 0.3 - 0.15).normalized()
		var h := rng.randf_range(0.17, 0.27)
		var bend := Vector3(cos(ang), -0.2, sin(ang)) * h * 0.35
		var r0 := 0.0042
		var pts := [base + off, base + off + lean * h * 0.4, base + off + lean * h * 0.75 + bend * 0.4, base + off + lean * h + bend]
		var col: Color = greens[k % greens.size()]
		BH.branch(b, pts, 12, 4, func(t: float) -> float: return r0 * (1.0 - 0.85 * t) + 0.0004, BH.P_REED, col, true)
	for k in 2:
		var off := Vector3(-0.012 + 0.022 * k, 0.0, 0.006 - 0.012 * k)
		var lean := Vector3(0.1 - 0.25 * k, 1.0, -0.1 + 0.05 * k).normalized()
		var h := 0.25 + 0.06 * k
		var stalk := Color("#7a8a36")
		var pts := [base + off, base + off + lean * h * 0.5, base + off + lean * h]
		BH.branch(b, pts, 10, 5, func(_t: float) -> float: return 0.0033, BH.P_REED, stalk, false)
		# the brown sausage head, its spike above it
		var top: Vector3 = base + off + lean * h
		var hp := [top - lean * 0.06, top - lean * 0.03, top]
		BH.branch(b, hp, 6, 9, func(t: float) -> float: return 0.0105 * sqrt(maxf(1.0 - pow(2.0 * t - 1.0, 6.0), 0.1)), BH.P_REED, Color("#5e3a1c"), true)
		BH.branch(b, [top, top + lean * 0.025, top + lean * 0.045], 4, 4, func(t: float) -> float: return 0.0018 * (1.0 - 0.7 * t), BH.P_REED, stalk, true)


# A little frog sitting on a lily pad on his right shoulder, looking out at the world.
static func _frog(b) -> void:
	var p0 := M.torso_out(1.885, PI - 0.3, 0.0, 0.0)
	var on := _on(p0, M.torso_out(1.885, PI - 0.3, 0.04, 0.0))
	var up: Vector3 = ((on[1] as Vector3) + Vector3.UP * 1.5).normalized()
	var c: Vector3 = (on[0] as Vector3) + up * 0.004
	b.use(_fixed(p0))
	# the lily pad: a disc with its notch, cupped a little, lying on him
	var fwd := Vector3(-0.35, 0.0, 1.0).normalized()
	fwd = (fwd - up * fwd.dot(up)).normalized()
	var sd := up.cross(fwd).normalized()
	var R := 0.062
	var rows := []
	var uvs := []
	for i in 6:
		var rr := float(i) / 5.0
		var row := []
		var ur := []
		for j in 25:
			var a := lerpf(0.2, TAU - 0.2, float(j) / 24.0)
			var wob := 1.0 + 0.04 * sin(a * 5.0)
			var dir := fwd * cos(a) + sd * sin(a)
			row.append(c + dir * R * rr * wob + up * (0.006 * rr * rr - 0.001))
			ur.append(Vector2(float(j) / 24.0, rr))
		rows.append(row)
		uvs.append(ur)
	b.group()
	b.paint(Color.WHITE, BH.P_PAD)
	b.grid(rows, func(_p: Vector3) -> Vector3: return up, false, uvs)
	# the frog: a squat body, a wide head, bulging eyes, folded legs
	var fc := c + up * 0.017 - fwd * 0.004
	b.paint(Color.WHITE, BH.P_FROG)
	b.group()
	_ball(b, fc, 9, 14, func(d: Vector3) -> Vector3:
		var q := Vector3(d.x * 0.021, d.y * (0.016 if d.y > 0.0 else 0.012), d.z * 0.026)
		q.y += 0.006 * maxf(d.z, 0.0) * maxf(d.y, 0.0)
		return sd * q.x + up * q.y + fwd * q.z)
	for s: float in [-1.0, 1.0]:
		var ec := fc + fwd * 0.014 + sd * s * 0.011 + up * 0.012
		b.group()
		_ball(b, ec, 6, 9, func(d: Vector3) -> Vector3: return (sd * d.x + up * d.y + fwd * d.z) * 0.0068, Vector2(1.0, 0.0))
		# folded back legs and the front feet
		var lc := fc - fwd * 0.012 + sd * s * 0.018 - up * 0.006
		b.group()
		_ball(b, lc, 6, 9, func(d: Vector3) -> Vector3: return sd * d.x * 0.009 + up * d.y * 0.0075 + fwd * d.z * 0.017)
		var ft := fc + fwd * 0.018 + sd * s * 0.014 - up * 0.012
		BH.branch(b, [fc + fwd * 0.012 + sd * s * 0.01 - up * 0.004, ft], 3, 5, func(_t: float) -> float: return 0.0028, BH.P_FROG, Color.WHITE, true)


# Pebbles stuck in the mud: shoulders, forearms, the hump.
static func _pebbles_upper(b, rng: RandomNumberGenerator) -> void:
	var spots := []
	for e in [[1.0, 0.36, 0.6], [1.0, 0.8, -0.4], [-1.0, 0.44, -0.9], [-1.0, 0.9, 0.4], [1.0, 0.7, 2.2]]:
		spots.append([M.arm_point(e[0], e[1], e[2], 0.0), M.arm_point(e[0], e[1], e[2], 0.03)])
	for e in [[1.74, -PI * 0.5 - 0.2], [1.62, PI * 0.5 - 0.9], [1.36, -PI * 0.5 - 1.1]]:
		spots.append([M.torso_out(e[0], e[1], 0.0, 0.0), M.torso_out(e[0], e[1], 0.03, 0.0)])
	for s in spots:
		_pebble(b, s[0], s[1], rng)


static func _pebble(b, p0: Vector3, p1: Vector3, rng: RandomNumberGenerator) -> void:
	var on := _on(p0, p1)
	var c0: Vector3 = on[0]
	var n: Vector3 = on[1]
	var s1 := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var s2 := n.cross(s1).normalized()
	var r := rng.randf_range(0.011, 0.018)
	var ell := Vector3(rng.randf_range(1.0, 1.4), rng.randf_range(0.55, 0.75), rng.randf_range(0.8, 1.1))
	var seed := rng.randf() * 10.0
	b.use(_fixed(p0))
	b.group()
	b.paint(Color(0.5, 0.5, 0.5, rng.randf()), BH.P_STONE)
	b.blob(c0 + n * r * 0.1, 6, 10, func(d: Vector3) -> Vector3:
		var lump := 1.0 + 0.12 * (BH.vn(d * 2.5 + Vector3(seed, 0, 0)) - 0.5)
		return (s1 * d.x * ell.x + n * d.y * ell.y + s2 * d.z * ell.z) * r * lump)


# ---------------- the lower body ----------------

static func _lower_mesh() -> ArrayMesh:
	if _cache.has("lower"):
		return _cache["lower"]
	var b := K.Bag.new()
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(BH.axis_col(Vector3.UP, 0.5), BH.P_MUD)
		M.leg_tube(b, side, M.LEG_TOP, 0.1, 0.0, 24, true)
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		_leg_runs(b, side)
	var n: int = b.v.size()
	var rng := RandomNumberGenerator.new()
	rng.seed = 9377
	for side: float in [-1.0, 1.0]:
		var i0: int = b.v.size()
		_foot(b, side)
		# (wide, flat and splayed, the toes turned out)
		_reshape(b, i0, Vector3(M.HIP_X * side, 0.0, -0.02), Vector3(1.3, 0.85, 1.12), Vector3.ZERO, side * 0.26)
	_boot(b)
	for e in [[-1.0, 0.82, 0.8], [1.0, 0.4, 0.3], [-1.0, 0.3, -0.5], [1.0, 0.95, -2.0]]:
		_pebble(b, M.leg_point(e[0], e[1], e[2], 0.0), M.leg_point(e[0], e[1], e[2], 0.03), rng)
	_cache["lower"] = _bulked(b, n)
	return _cache["lower"]


static func _leg_runs(b, side: float) -> void:
	# [angle at the knee (0 front, PI/2 outside), from y, to y, radius]
	var specs := [[0.3, 1.08, 0.76, 0.012], [2.6, 1.0, 0.7, 0.011], [0.9, 0.56, 0.26, 0.011], [-0.5, 0.5, 0.22, 0.0105]]
	for sp in specs:
		var ak: float = sp[0] * side
		var y0: float = sp[1]
		var y1: float = sp[2]
		var r: float = sp[3]
		_run(b, func(t: float, d: float) -> Vector3: return M.leg_point(side, lerpf(y0, y1, t), ak + 0.2 * sin(t * 4.0), d), r)


# A round elephant foot: a broad pad, three stubby toes with dark nails, mud squelching out in a lumpy rim round it.
static func _foot(b, side: float) -> void:
	# (every part of the foot weighted as on its own side: the squelched rim reaches toward the middle once splayed)
	b.use(func(q: Vector3) -> Dictionary: return M.body_weights(Vector3(side * maxf(q.x * side, 0.07), q.y, q.z)))
	var x := M.HIP_X * side
	var path := K.spline([Vector3(x, 0.07, -0.13), Vector3(x, 0.085, -0.06), Vector3(x, 0.075, 0.03), Vector3(x, 0.055, 0.1)], 12)
	var cnt := path.size()
	b.group()
	b.paint(BH.axis_col(Vector3.UP, 0.4), BH.P_MUD)
	b.sweep(path, Vector3.UP, 18, func(i: int, j: int) -> Vector2:
		var t := float(i) / (cnt - 1)
		var w := 0.094 + 0.012 * smoothstep(0.3, 0.8, t)
		var h := lerpf(0.1, 0.06, smoothstep(0.25, 1.0, t))
		var a := TAU * j / 18.0
		var yy := sin(a) * h
		yy = maxf(yy, -((path[i] as Vector3).y - 0.004))
		var round_end := lerpf(0.55, 1.0, sqrt(smoothstep(0.0, 0.22, t))) * lerpf(1.0, 0.8, smoothstep(0.8, 1.0, t))
		var lump := 1.0 + 0.08 * (BH.vn(Vector3(t * 5.0, cos(a) * 2.0, sin(a) * 2.0 + side)) - 0.5)
		return Vector2(cos(a) * w * round_end, yy) * lump, true)
	# toes
	for k in 3:
		var u := float(k - 1)
		var c := Vector3(x + u * 0.052 * side, 0.032, 0.112 - absf(u) * 0.016)
		b.group()
		b.paint(BH.axis_col(Vector3.UP, 0.4), BH.P_MUD)
		b.blob(c, 6, 10, func(d: Vector3) -> Vector3:
			var q := d * Vector3(0.029, 0.03, 0.034)
			q.y = maxf(q.y, -0.026)
			return q)
		var nc := c + Vector3(0, -0.006, 0.026)
		BH.branch(b, [nc - Vector3(0, 0, 0.01), nc + Vector3(0, 0.002, 0.004), nc + Vector3(0, -0.012, 0.012)], 4, 8,
				func(t: float) -> float: return 0.0125 * (1.0 - 0.6 * t), BH.P_CLAW, Color(0.5, 0.5, 0.5, 0.5), true)
	# mud squelched out round the foot's base
	var rows := []
	for i in 4:
		var row := []
		for j in 30:
			var a := TAU * j / 30.0
			var wob := 1.0 + 0.16 * (BH.vn(Vector3(cos(a) * 3.0 + side * 4.0, sin(a) * 3.0, 1.0)) - 0.5)
			var rx := 0.1 * wob
			var rz := 0.15 * wob
			var k: float = [0.82, 1.08, 1.22, 1.2][i]
			var y: float = [0.06, 0.035, 0.012, 0.002][i]
			row.append(Vector3(x + cos(a) * rx * k, y, -0.012 + sin(a) * rz * k))
		rows.append(row)
	b.group()
	b.paint(BH.axis_col(Vector3.UP, 0.3), BH.P_MUD)
	var cen := Vector3(x, -0.03, -0.012)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - cen, true)


# An old boot stuck heel-out of the front of his left thigh, toe buried: its sole, heel and the open top of its leg.
static func _boot(b) -> void:
	var p0 := M.leg_point(1.0, 0.9, 0.75, 0.0)
	var on := _on(p0, M.leg_point(1.0, 0.9, 0.75, 0.04))
	var out: Vector3 = on[1]
	var at: Vector3 = on[0]
	b.use(_fixed(p0))
	# the boot's own frame: along it from the toe (buried) to the heel (out of him), its sole's side, its top
	var along := (out + Vector3(0, 0.25, 0)).normalized()
	var top := (Vector3.UP - along * Vector3.UP.dot(along)).normalized()
	top = (top + along.cross(Vector3.UP).normalized() * 0.4).normalized()
	var sd := along.cross(top).normalized()
	var leather := Color(PALETTE["boot"])
	var sole := Color("#1e1712")
	var foot_c := at + along * 0.01
	# the foot part: a rounded box, toe in the mud
	b.group()
	b.paint(leather, BH.P_BOOT)
	b.blob(foot_c, 8, 14, func(d: Vector3) -> Vector3:
		var e := 3.0
		var r := 1.0 / pow(pow(absf(d.x), e) + pow(absf(d.y), e) + pow(absf(d.z), e), 1.0 / e)
		var q := d * r
		return sd * q.x * 0.024 + top * q.y * 0.022 + along * q.z * 0.055)
	# the sole and heel under it (darker), standing a little proud
	b.group()
	b.paint(sole, BH.P_BOOT)
	b.blob(foot_c - top * 0.02 + along * 0.004, 6, 12, func(d: Vector3) -> Vector3:
		var e := 4.0
		var r := 1.0 / pow(pow(absf(d.x), e) + pow(absf(d.y), e) + pow(absf(d.z), e), 1.0 / e)
		var q := d * r
		return sd * q.x * 0.027 + top * q.y * 0.006 + along * q.z * 0.058)
	b.group()
	b.blob(foot_c - top * 0.026 + along * 0.036, 5, 10, func(d: Vector3) -> Vector3:
		var e := 4.0
		var r := 1.0 / pow(pow(absf(d.x), e) + pow(absf(d.y), e) + pow(absf(d.z), e), 1.0 / e)
		var q := d * r
		return sd * q.x * 0.022 + top * q.y * 0.012 + along * q.z * 0.016)
	# the boot's leg: up from the heel end, its top open (dark inside), folded over a little
	var rings := []
	var leg_c := foot_c + along * 0.03 + top * 0.012
	for e in [[0.0, 0.021, 0.0], [0.04, 0.023, 0.0], [0.07, 0.025, 0.0], [0.075, 0.023, 0.0], [0.07, 0.019, 0.0], [0.03, 0.017, 0.0]]:
		var ring := []
		for j in 14:
			var a := TAU * j / 14.0
			ring.append(leg_c + top * float(e[0]) + (sd * cos(a) + along * sin(a) * 0.9) * float(e[1]))
		rings.append(ring)
	b.group()
	b.paint(leather, BH.P_BOOT)
	b.tube(rings, false)
	# a frayed lace hanging off it
	var lt := leg_c + top * 0.055 - along * 0.022
	BH.branch(b, [lt, lt - along * 0.01 - top * 0.02 + sd * 0.004, lt - along * 0.012 - top * 0.045 + sd * 0.002], 6, 4,
			func(_t: float) -> float: return 0.0017, BH.P_BOOT, Color("#6a5a40"), true)


# ---------------- the swamp gas (its own see-through material, moved in its shader) ----------------

# Off each vent: three crossed ribbons of gas curling up (UV.x across, UV.y up; COLOR.r its own clock) and four little
# gas bubbles rising out of it (UV2.x 1, UV2.y the bubble's radius, COLOR.r its clock). On the chest bone alone (it
# floats; it needn't follow the skin's every move).
static func _gas_mesh() -> ArrayMesh:
	if _cache.has("gas"):
		return _cache["gas"]
	var b := K.Bag.new()
	b.use(_bone("chest"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5531
	var vi := 0
	for v in _vent_spots():
		var c: Vector3 = (v[1] as Vector3) + (v[2] as Vector3) * 0.012
		var R: float = v[3]
		var H := 0.2 + R * 3.0
		for k in 3:
			var ang := PI * k / 3.0 + vi * 0.4
			var across := Vector3(cos(ang), 0.0, sin(ang))
			var rows := []
			var uvs := []
			for i in 11:
				var t := float(i) / 10.0
				var w := R * (0.7 + 2.4 * t)
				var mid := c + Vector3.UP * H * t + Vector3(0.012 * sin(t * 5.0 + k), 0.0, -0.03 * t * t)
				var row := []
				var ur := []
				for j in 3:
					var u := float(j) / 2.0
					row.append(mid + across * (u - 0.5) * 2.0 * w)
					ur.append(Vector2(u, t))
				rows.append(row)
				uvs.append(ur)
			b.paint(Color(rng.randf(), 0.0, 0.0, 1.0), 0.0)
			b.group()
			b.grid(rows, func(_p: Vector3) -> Vector3: return across.cross(Vector3.UP), false, uvs)
		for k in 4:
			var bc := c + Vector3(rng.randf_range(-0.5, 0.5) * R, 0.0, rng.randf_range(-0.5, 0.5) * R)
			var br := rng.randf_range(0.006, 0.011)
			b.paint(Color(rng.randf(), 0.0, 0.0, 1.0), 0.0)
			b.group()
			_ball(b, bc, 4, 7, func(d: Vector3) -> Vector3: return d * br, Vector2(1.0, br))
		vi += 1
	_cache["gas"] = b.commit()
	return _cache["gas"]


static func _gas_material() -> ShaderMaterial:
	return K.material("bog_gas", GAS_SHADER, {"gas_col": Color(PALETTE["glow"]), "gas_dark_col": Color("#3f7a1a")})


const GAS_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
uniform vec3 gas_col;
uniform vec3 gas_dark_col;
varying float kind;
varying float ph;
varying float life;
varying vec3 lp;
uint hu(uvec3 v) {
	v = v * 1664525u + 1013904223u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	v.x ^= v.x >> 16u; v.y ^= v.y >> 16u; v.z ^= v.z >> 16u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	return v.x ^ v.y ^ v.z;
}
float hi(ivec3 c) { return float(hu(uvec3(c)) & 16777215u) / 16777215.0; }
float n3(vec3 p) {
	ivec3 i = ivec3(floor(p));
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hi(i), hi(i + ivec3(1, 0, 0)), f.x), mix(hi(i + ivec3(0, 1, 0)), hi(i + ivec3(1, 1, 0)), f.x), f.y),
			mix(mix(hi(i + ivec3(0, 0, 1)), hi(i + ivec3(1, 0, 1)), f.x), mix(hi(i + ivec3(0, 1, 1)), hi(i + ivec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() {
	kind = UV2.x;
	ph = COLOR.r;
	lp = CUSTOM0.xyz;
	if (kind > 0.5) {
		// a bubble: rises from the vent's mouth, swelling, and pops at the top of its climb
		float r = UV2.y;
		life = fract(TIME * (0.35 + 0.2 * ph) + ph * 7.0);
		vec3 c = VERTEX - NORMAL * r;
		float s = smoothstep(0.0, 0.2, life) * (1.0 + 0.6 * life) * step(life, 0.94);
		c.y += life * 0.22;
		c.x += sin(life * 9.0 + ph * 20.0) * 0.008;
		VERTEX = c + NORMAL * r * s;
	} else {
		// a ribbon: sways and curls as it rises
		float t = UV.y;
		life = 0.0;
		VERTEX.x += sin(TIME * 1.3 + t * 4.0 + ph * 6.0) * 0.018 * t;
		VERTEX.z += cos(TIME * 1.1 + t * 3.5 + ph * 5.0) * 0.014 * t;
	}
}
void fragment() {
	vec3 c;
	float a;
	if (kind > 0.5) {
		// a gas bubble: a bright rim, a clear middle, a glint
		float fr = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
		c = mix(gas_col * 0.6, gas_col * 1.6, fr);
		a = 0.25 + 0.65 * pow(fr, 1.5);
		float gl = smoothstep(0.9, 0.97, dot(NORMAL, normalize(vec3(-0.4, 0.6, 0.7))));
		c += vec3(gl);
		a = max(a, gl);
		a *= smoothstep(0.94, 0.85, life);
	} else {
		// the gas: wisps curling up (noise drawn upward over time), thin at the vent, spreading and fading as it rises
		float t = UV.y;
		float x = UV.x - 0.5;
		float up = TIME * 0.32;
		float w1 = n3(vec3(x * 3.0 + sin(t * 6.0 + TIME * 0.7 + ph * 9.0) * 0.5, (t - up) * 5.0, ph * 13.0));
		float w2 = n3(vec3(x * 7.0 + 3.0, (t - up * 1.4) * 11.0, ph * 7.0 + 2.0));
		float wisp = smoothstep(0.42, 0.78, w1 * 0.7 + w2 * 0.3);
		float edge = 1.0 - smoothstep(0.15, 0.5, abs(x) * (1.2 - 0.4 * t));
		a = wisp * edge * smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.55, 1.0, t)) * 0.7;
		c = mix(gas_dark_col, gas_col * 1.3, wisp * (1.0 - t * 0.5));
	}
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	ALPHA = clamp(a, 0.0, 1.0);
}
"""


# ---------------- the wings' materials ----------------

static func _wing_materials() -> Array:
	if not _cache.has("wing_mats"):
		var out := []
		var params := {}
		for k in PALETTE:
			params[k + "_col"] = Color(PALETTE[k])
		for code in [WING_SKIN + BH.NOISE + WING_SKIN_FRAG, WING_BONE + BH.NOISE + WING_BONE_FRAG]:
			var sh := Shader.new()
			sh.code = code
			var m := ShaderMaterial.new()
			m.shader = sh
			for k in params:
				m.set_shader_parameter(k, params[k])
			out.append(m)
		_cache["wing_mats"] = out
	return _cache["wing_mats"]


# The membrane (demon_wings.gd's mesh: UV.x along the fingers, UV.y panel + across, COLOR.r 1 mid-panel): a patchwork
# of overlapping lily pads (each its own round leaf: veins running out from its middle, its notch, a reddish rim, beads
# of water; young ones bronze), bog-weed between them; the trailing edge is the pads' own round edges (beyond them
# the membrane isn't there).
const WING_SKIN := """
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_burley;
uniform vec3 pad_col; uniform vec3 pad_rim_col; uniform vec3 moss_col; uniform vec3 moss_light_col; uniform vec3 weed_col;
uniform vec3 mud_col; uniform vec3 mud_dark_col; uniform vec3 mud_wet_col;
varying vec2 pv;
varying float thin;
void vertex() {
	pv = UV;
	thin = COLOR.r;
}
"""

const WING_SKIN_FRAG := """
vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
void fragment() {
	// big lily pads, few of them, on a jittered grid over the wing; where none lies, the wing's own dark wet skin
	vec2 q = vec2(pv.x * 3.2, pv.y * 1.5);
	ivec2 ci = ivec2(floor(q));
	float best = -1.0;
	vec2 bd = vec2(0.0);
	float br = 1.0;
	float bid = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			ivec2 c = ci + ivec2(x, y);
			vec2 ctr = vec2(c) + 0.2 + 0.6 * vec2(hi(ivec3(c, 1)), hi(ivec3(c, 2)));
			float rad = 0.5 + 0.2 * hi(ivec3(c, 3));
			vec2 d = q - ctr;
			float r = length(d) / rad;
			// its notch: a narrow wedge from the middle to the rim
			float na = hi(ivec3(c, 4)) * 6.2831853;
			float da = abs(mod(atan(d.y, d.x) - na + 3.14159265, 6.2831853) - 3.14159265);
			bool inside = r < 1.0 && !(da < 0.13 * (1.0 - 0.4 * r) && r > 0.06);
			float order = hi(ivec3(c, 5));
			if (inside && order > best) {
				best = order;
				bd = d / rad;
				br = r;
				bid = hi(ivec3(c, 6));
			}
		}
	}
	// the shadow a pad on top casts just past its edge (on the pad under it, or on the skin)
	float shade = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			ivec2 c = ci + ivec2(x, y);
			vec2 ctr = vec2(c) + 0.2 + 0.6 * vec2(hi(ivec3(c, 1)), hi(ivec3(c, 2)));
			float r = length(q - ctr) / (0.5 + 0.2 * hi(ivec3(c, 3)));
			if (hi(ivec3(c, 5)) > best && r >= 1.0) {
				shade = max(shade, 1.0 - smoothstep(1.0, 1.1, r));
			}
		}
	}
	bool pad = best >= 0.0;
	vec3 c;
	float rough;
	vec3 through;
	float coat;
	if (pad) {
		// a lily pad: green (some yellowing, some young and bronze), pale veins out from its middle, a pale rim with a
		// thin red edge
		vec3 pc = pad_col;
		pc = mix(pc, vec3(0.4, 0.46, 0.18), smoothstep(0.72, 0.95, bid) * 0.6);
		pc = mix(pc, vec3(0.36, 0.24, 0.12), smoothstep(0.14, 0.03, bid) * 0.6);
		float ang = atan(bd.y, bd.x);
		float vein = 1.0 - smoothstep(0.0, 0.035 + 0.03 * br, abs(fract(ang * 3.3 + 0.25 * sin(br * 5.0 + bid * 9.0)) - 0.5) * 2.0);
		c = pc * (0.85 + 0.25 * n3(vec3(bd * 6.0, bid * 30.0)));
		c = mix(c, mix(c, vec3(0.62, 0.72, 0.4), 0.25), vein * smoothstep(0.05, 0.3, br) * (1.0 - smoothstep(0.88, 0.96, br)));
		c *= 0.9 + 0.2 * smoothstep(0.2, 0.9, n3(vec3(bd * 2.5, bid * 17.0)));
		c = mix(c, c * 1.18, smoothstep(0.9, 0.95, br));
		c = mix(c, pad_rim_col * 0.8, smoothstep(0.95, 0.99, br) * 0.8);
		// a few beads of water
		vec3 cl = cells(vec3(pv.x * 40.0, pv.y * 20.0, bid * 5.0));
		float bead = (1.0 - smoothstep(0.1, 0.2, cl.x)) * step(0.85, cl.z);
		rough = mix(0.4, 0.05, bead);
		c = mix(c, c * 1.4, bead * 0.4);
		coat = 0.3 + 0.6 * bead;
		through = lin(pc * vec3(1.1, 1.3, 0.7)) * 0.8 * (1.0 - vein * 0.4);
	} else {
		// the wing's own skin between them: dark, wet mud-brown membrane
		c = mix(mud_wet_col * 0.42, mud_dark_col * 0.6, n3(vec3(pv * vec2(30.0, 12.0), 2.0)));
		rough = 0.22;
		coat = 0.8;
		through = lin(mud_col) * 0.25;
	}
	c *= 1.0 - 0.55 * shade;
	// thick, muddy and dark at the bones
	float bone = 1.0 - smoothstep(0.0, 0.22, thin);
	c = mix(c, mud_wet_col * 0.9, bone * 0.7);
	rough = mix(rough, 0.2, bone);
	ALBEDO = lin(c);
	ROUGHNESS = rough;
	SPECULAR = 0.5;
	CLEARCOAT = coat;
	CLEARCOAT_ROUGHNESS = 0.15;
	BACKLIGHT = through * thin * (1.0 - bone);
}
"""

const WING_BONE := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 mud_col; uniform vec3 mud_dark_col; uniform vec3 mud_light_col; uniform vec3 mud_wet_col; uniform vec3 claw_col;
uniform vec3 moss_col; uniform vec3 moss_light_col;
varying vec3 lp;
varying vec4 vc;
void vertex() {
	lp = VERTEX;
	vc = COLOR;
}
"""

# The wings' bones: mud-caked roots (knobbly, runs of wet mud along them, a little moss on top), the claws dark horn.
const WING_BONE_FRAG := """
vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
void fragment() {
	vec3 c;
	float rough;
	float coat = 0.0;
	if (vc.r > 0.4) {
		c = claw_col * (1.2 + 0.4 * n3(lp * 60.0));
		rough = 0.3;
	} else {
		float v = n3(lp * vec3(30.0, 30.0, 30.0)) * 0.6 + n3(lp * 90.0) * 0.4;
		c = mix(mud_dark_col, mud_col, smoothstep(0.25, 0.8, v));
		float run = n3(vec3(lp.x * 8.0, lp.y * 60.0, lp.z * 60.0));
		float wet = smoothstep(0.45, 0.7, run);
		c = mix(c, mud_wet_col, wet * 0.6);
		float m = smoothstep(0.72, 0.85, n3(lp * 9.0 + vec3(4.0)));
		c = mix(c, mix(moss_col, moss_light_col, n3(lp * 200.0)), m);
		rough = mix(0.55, 0.15, wet) * (1.0 - m) + m * 0.9;
		coat = wet * (1.0 - m);
	}
	ALBEDO = lin(c);
	ROUGHNESS = rough;
	SPECULAR = 0.45;
	CLEARCOAT = coat;
	CLEARCOAT_ROUGHNESS = 0.15;
}
"""
