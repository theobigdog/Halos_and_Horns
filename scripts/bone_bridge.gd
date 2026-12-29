# The bone bridge and the lava moat (Ted's holy/unholy buildings, set 3, Dec 13: "bone bridge and lava moat").
# Three "building" kinds, NOT walk-in: solid structures under 40,000 triangles whose collision matches what you see.
# Origin the bottom middle. They are made to go together at the same turn: the moat runs along x, the bridge along
# z, so a bridge set on a moat's middle (same rotation) spans its lava, its arches springing outside the banks.
#   bone_bridge       an arched footbridge 10.6 m long, 2.2 m between its railings, rising 1.2 m: a deck of charred
#                     planks (look 1: bone plates with their side processes) on a colossal spine of vertebrae down its middle and
#                     a long bone along each edge; railings of curved ribs between knobbed long bones, a long bone for
#                     a handrail; a great rib arch under each side springing from the ground, short bones between arch
#                     and deck, a skull keystone at each arch's crown; at each end a stone landing and two horned end
#                     posts (a thick bone, a skull, a pair of horns). Both capsules (angel r 0.35, demon r 0.21) walk
#                     over it; the deck's steepest is ~29 degrees (player floor_max_angle 50), the landings ~14.
#   lava_moat         a straight 6.4 m section of moat: a sunken bed of slowly flowing lava 3 m wide between two
#                     brimstone banks (a battered inner wall, a walkable top, an outer slope down to the ground). The
#                     bank's wobble is zero at both ends, so sections (and corners) join without a seam. Scalable:
#                     "size" x stretches it along its length (the lava shader measures in world metres, so its pattern
#                     doesn't stretch and runs on unbroken from section to section; the banks' rock does, a little).
#   lava_moat_corner  a quarter turn, 6.4 x 6.4 m: it joins a straight (turned 90 degrees) at its back (-z) and left (-x)
#                     sides, each opening centred on that side.
# Looks (the same number on every kind, so bridge look N sits on moat look N):
#   0 Bone and ember / Brimstone and lava   old bone, charred planks with live embers in the splits, basalt banks
#                                           crusted yellow with brimstone, lava half crusted over
#   1 Blackened bone, bone-plate deck / Black basalt and lava   soot-black bones, the deck a row of bone plates,
#                                           near-black basalt, hotter lava (more of it open)
#   2 Pearl bridge over a cloud moat (heavenly)   pearl ribs and rails, white marble planks and landings, pearls in
#                                           gilt halos for keystones and post tops, a string of pearls for a spine;
#                                           white marble banks with a gilt roll, a slow sea of cloud in the channel
#   3 Ashen                                 grey ash-bone, silvered dry planks (no embers), ash-grey banks, lava cooled
#                                           nearly all to crust, a few dull glows
# Lava gameplay: none. It is looks only (Ted's terrain lava is the same): a player who walks in stands on the bed,
# 6 cm under the lava's surface, and has to jump the 0.5 m inner wall to get out. No damage.
# Lava shader (LAVA_SHADER): crust plates drifting down the channel at 2.5-6 cm/s, warped slowly, the hot stuff showing
# between with soft edges; brightness drifts only through slow noise (nothing faster than ~0.05 Hz); emission at most
# ~0.7 linear, under the 0.95 glow threshold; cooler, crusted edges by the banks. Mode 1 is the cloud moat.
# One OmniLight per moat section (none for the cloud moat): no shadow, no specular, no volumetric fog, steady.
# Flicker safety: no two same-facing faces share a plane (checked over every triangle by a scratch tool while built);
# planks, plates and stones stand apart; the lava's edges tuck inside the banks.
# Materials: the Demon Den's (bone, tooth, wood, stone: DemonDen.part_material) with the den's skulls (den_skull.gd),
# the cloud houses' marble and gilt, the Pearly Gates' pearl, and the lava shader here (materials() for fx_warmup).
extends RefCounted

const DD = preload("res://scripts/demon_den.gd")
const DS = preload("res://scripts/den_skull.gd")
const PC = preload("res://scripts/pearly_checkpoint.gd")
const CH = preload("res://scripts/cloud_houses.gd")
const Graphics = preload("res://scripts/graphics.gd")
const F16 = preload("res://scripts/finish2_b16.gd")   # (Dec 24: the moat's banks, built of split rock)

const KINDS := {"bone_bridge": "Bone bridge (hellish, arched)", "lava_moat": "Lava moat (straight, resizable)",
		"lava_moat_corner": "Lava moat corner"}
const BRIDGE_LOOKS := ["Bone and ember", "Blackened bone, bone-plate deck", "Pearl bridge (heavenly)", "Ashen"]
const MOAT_LOOKS := ["Brimstone and lava", "Black basalt and lava", "Cloud moat (heavenly)", "Ashen, cooling lava"]

# ---- the moat (metres)
const SEC := 6.4        # a straight section's length (x); the corner's square
const HALF := 3.2       # half the moat's width, toe to toe
const WL := 1.5         # half the lava's width
const LAVA_Y := 0.12    # the lava's surface
const BED_Y := 0.06     # what you stand on in it
# the bank, across (distance from the middle, height), from the foot of the inner wall to the outer toe
const PROF := [Vector2(1.5, 0.02), Vector2(1.53, 0.2), Vector2(1.57, 0.38), Vector2(1.61, 0.55), Vector2(1.7, 0.62),
		Vector2(2.0, 0.64), Vector2(2.28, 0.61), Vector2(2.42, 0.52), Vector2(2.85, 0.24), Vector2(3.2, 0.0)]
const WOB := [0.0, 0.03, 0.035, 0.03, 0.02, 0.025, 0.02, 0.025, 0.04, 0.0]   # how far each point wanders

# ---- the bridge
const H0 := 0.25        # the deck's top at its ends
const HC := 1.45        # ...and at its crown
const ZE := 4.4         # where the deck ends (z) and the landing begins
const ZL := 5.3         # the landing's far end
const TH := 0.07        # a plank's thickness
const SX := 1.16        # the line of the side bones, posts and handrail (x)
const RAIL_H := 1.0
const ARCH_Z := 3.95    # where each great rib springs from the ground
const ARCH_Y := 0.8     # ...and its crown
const ARCH_X := 1.05
const END_Z := 4.6      # the horned end posts
const POSTS := [-4.0, -2.67, -1.33, 0.0, 1.33, 2.67, 4.0]

const OLD_BONE := Color(0.7, 0.62, 0.46)
const PALE := Color(0.9, 0.86, 0.72)
const PEARL := Color(0.96, 0.94, 0.9)
const GOLD := Color(0.96, 0.8, 0.42)

static var _cache := {}
static var _mats := {}
static var _shaders := {}
static var _sizes := {}


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func looks(kind := "") -> Array:
	return BRIDGE_LOOKS if kind == "bone_bridge" else MOAT_LOOKS


# The widest look's box.
static func size(kind := "bone_bridge") -> Vector3:
	if not _sizes.has(kind):
		var s := Vector3.ZERO
		for look in 4:
			var b: Vector3 = _data(kind, look)["size"]
			s = Vector3(maxf(s.x, b.x), maxf(s.y, b.y), maxf(s.z, b.z))
		_sizes[kind] = s
	return _sizes[kind]


static func make(kind := "bone_bridge", look := 0) -> Node3D:
	if not KINDS.has(kind):
		kind = "bone_bridge"
	look = clampi(look, 0, 3)
	var d := _data(kind, look)
	var root := Node3D.new()
	root.name = {"bone_bridge": "BoneBridge", "lava_moat": "LavaMoat", "lava_moat_corner": "LavaMoatCorner"}[kind]
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = d["mesh"]
	root.add_child(mi)
	if d.has("lava"):
		var lv := MeshInstance3D.new()
		lv.name = "Lava"
		lv.mesh = d["lava"]
		lv.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lv.set_meta("no_collide", true)
		root.add_child(lv)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	root.add_child(body)
	for s: Array in d["shapes"]:
		var cs := CollisionShape3D.new()
		cs.shape = s[0]
		cs.transform = s[1]
		body.add_child(cs)
	for spec: Dictionary in d["lights"]:
		var l := OmniLight3D.new()
		l.name = "LavaGlow"
		l.light_color = spec["color"]
		l.light_energy = spec["energy"]
		l.omni_range = spec["range"]
		l.omni_attenuation = 1.4
		l.shadow_enabled = false
		l.light_specular = 0.0
		l.light_volumetric_fog_energy = 0.0
		l.position = spec["at"]
		root.add_child(l)
	if look == 2:
		var ns := CH.NightSync.new()
		ns.name = "NightSync"
		ns.mats = CH.night_materials()
		root.add_child(ns)
	return root


# Every material these use (fx_warmup.gd can compile them before a round).
static func materials() -> Array:
	var out := []
	for b in ["bone", "tooth", "wood", "stone"]:
		out.append(DD.part_material(b, false))
	for b in ["gilt", "marble", "timber"]:
		out.append(CH.material(b))
	out.append(PC.material("pearl"))
	for look in 4:
		out.append(lava_material(look))
	return out


static func material(bucket: String, look := 0, low := false) -> Material:
	match bucket:
		"lava":
			return lava_material(look)
		"gilt", "marble", "timber":
			return CH.material(bucket)
		"pearl":
			return PC.material("pearl")
		"n_rock":
			return F16.material("n_rock")
	return DD.part_material(bucket, low)


static func lava_material(look: int) -> ShaderMaterial:
	var key := "lava_%d" % look
	if _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	if not _shaders.has("lava"):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(LAVA_SHADER)
		_shaders["lava"] = sh
	m.shader = _shaders["lava"]
	# [mode, hot, warm, crust, open, glow, speed] (colours as seen; the shader turns them linear once)
	var p: Array = [
		[0, Color(1.0, 0.56, 0.14), Color(0.78, 0.16, 0.03), Color(0.1, 0.065, 0.055), 0.5, 0.62, 0.05],
		[0, Color(1.0, 0.6, 0.16), Color(0.82, 0.18, 0.03), Color(0.05, 0.045, 0.05), 0.6, 0.62, 0.06],
		[1, Color(1.0, 1.0, 1.0), Color(0.6, 0.72, 0.92), Color(0.8, 0.85, 0.95), 0.5, 0.1, 0.08],
		[0, Color(0.95, 0.4, 0.1), Color(0.6, 0.12, 0.03), Color(0.22, 0.21, 0.2), 0.3, 0.42, 0.025],
	][clampi(look, 0, 3)]
	m.set_shader_parameter("mode", p[0])
	for i in 3:
		var c: Color = p[i + 1]
		m.set_shader_parameter(["hot", "warm", "crust"][i], Vector3(c.r, c.g, c.b))
	m.set_shader_parameter("open", p[4])
	m.set_shader_parameter("glow", p[5])
	m.set_shader_parameter("speed", p[6])
	m.set_shader_parameter("half_w", WL)
	m.set_shader_parameter("bend_r", HALF)
	_mats[key] = m
	return m


static func _data(kind: String, look: int) -> Dictionary:
	var low: bool = Graphics.quality <= 0
	var key := "%s_%d_%d" % [kind, look, int(low)]
	if not _cache.has(key):
		_cache[key] = _bridge(look, low) if kind == "bone_bridge" else _moat(look, kind == "lava_moat_corner", low)
	return _cache[key]


# ---------------------------------------------------------------- shared

static func _pal(look: int) -> Dictionary:
	match look:
		1:
			return {"stone": Color(0.085, 0.08, 0.085), "sulph": Color(0.58, 0.5, 0.22), "sulph_amt": 0.25,
					"scorch": Color(0.03, 0.025, 0.025), "wood": Color(0.2, 0.13, 0.08), "burnt": 1.0,
					"horn": Color(0.16, 0.12, 0.1), "tip": Color(0.03, 0.02, 0.02), "light": 0.85}
		2:
			return {"stone": Color(0.9, 0.89, 0.87), "sulph": Color(0.99, 0.97, 0.93), "sulph_amt": 0.4,
					"scorch": Color(0.86, 0.88, 0.94), "wood": Color(0.96, 0.95, 0.93), "burnt": 0.0,
					"horn": PEARL, "tip": PEARL, "light": 0.0}
		3:
			return {"stone": Color(0.3, 0.29, 0.28), "sulph": Color(0.5, 0.49, 0.47), "sulph_amt": 0.6,
					"scorch": Color(0.16, 0.15, 0.15), "wood": Color(0.46, 0.45, 0.43), "burnt": 0.0,
					"horn": Color(0.3, 0.28, 0.26), "tip": Color(0.1, 0.1, 0.1), "light": 0.25}
	return {"stone": Color(0.2, 0.17, 0.15), "sulph": Color(0.78, 0.67, 0.28), "sulph_amt": 0.5,
			"scorch": Color(0.06, 0.04, 0.035), "wood": Color(0.22, 0.14, 0.08), "burnt": 1.0,
			"horn": Color(0.3, 0.22, 0.15), "tip": Color(0.06, 0.04, 0.03), "light": 0.7}


# Bone colours by look (the den's skulls bring their own colours, so the whole bucket is turned at the end).
static func _recol(c: Color, look: int) -> Color:
	if look == 1:
		return Color(c.r * 0.26 + 0.02, c.g * 0.24 + 0.018, c.b * 0.23 + 0.016, c.a)
	if look == 3:
		var g := c.get_luminance()
		return Color(g * 0.8 + 0.1, g * 0.79 + 0.1, g * 0.77 + 0.1, c.a)
	return c


static func _commit(k: Dictionary, look: int, low: bool) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var names: Array = k.keys()
	names.sort()
	for m: String in names:
		var st: SurfaceTool = k[m]
		st.index()
		st.generate_normals()
		var arr := st.commit_to_arrays()
		if (m == "bone" or m == "tooth") and (look == 1 or look == 3):
			var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
			for i in cols.size():
				cols[i] = _recol(cols[i], look)
			arr[Mesh.ARRAY_COLOR] = cols
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mesh.surface_set_material(mesh.get_surface_count() - 1, material(m, look, low))
		mesh.surface_set_name(mesh.get_surface_count() - 1, m)
	return mesh


static func _hull(shapes: Array, pts: PackedVector3Array) -> void:
	var s := ConvexPolygonShape3D.new()
	s.points = pts
	shapes.append([s, Transform3D()])


static func _sphere(shapes: Array, c: Vector3, r: float) -> void:
	var s := SphereShape3D.new()
	s.radius = r
	shapes.append([s, Transform3D(Basis(), c)])


static func _cyl(shapes: Array, c: Vector3, r: float, h: float) -> void:
	var s := CylinderShape3D.new()
	s.radius = r
	s.height = h
	shapes.append([s, Transform3D(Basis(), c)])


# A box on unit axes ax/ay/az, half sizes h; each face its own smoothing group. uvm 1: UV in metres along ax and a face
# number (the den's charred-timber shader); 2: metres along and across (the cloud houses' timber); seeded by `wid`.
static func _box(st: SurfaceTool, c: Vector3, ax: Vector3, ay: Vector3, az: Vector3, h: Vector3, col: Color, uvm := 0, wid := 0) -> void:
	var A := [ax, ay, az]
	var H := [h.x, h.y, h.z]
	for i in 3:
		var j := (i + 1) % 3
		var m := (i + 2) % 3
		for sg: float in [-1.0, 1.0]:
			var pts := []
			for ab: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				pts.append(c + A[i] * sg * H[i] + A[j] * ab.x * H[j] + A[m] * ab.y * H[m])
			var uv := []
			for p: Vector3 in pts:
				var d := p - c
				uv.append(Vector2(d.dot(ax) + wid * 3.7, float(wid * 6 + i * 2 + int(sg > 0.0))) if uvm == 1 else (Vector2(d.dot(ax) + wid * 1.3, d.dot(az) + d.dot(ay) + wid * 0.37) if uvm == 2 else Vector2(0.0, 0.6)))
			DD._grp(st)
			DD._t(st, pts[0], pts[1], pts[2], col, A[i] * sg, uv[0], uv[1], uv[2])
			DD._t(st, pts[0], pts[2], pts[3], col, A[i] * sg, uv[0], uv[2], uv[3])


# ---------------------------------------------------------------- the moat

static func _moat(look: int, corner: bool, low: bool) -> Dictionary:
	var k := {}
	var lk := {}
	var shapes := []
	var P := _pal(look)
	var holy := look == 2
	var rng := RandomNumberGenerator.new()
	rng.seed = 52113 + look * 31 + (7 if corner else 0)
	var n := 24 if corner else 32
	var O := Vector3(-HALF, 0, -HALF)
	# frames down the channel: [middle on the ground, across (+d), t 0..1, metres along]
	var frames := []
	for i in n + 1:
		var t := float(i) / n
		if corner:
			var th := t * PI * 0.5
			var u := Vector3(cos(th), 0, sin(th))
			frames.append([O + u * HALF, u, t, th * HALF])
		else:
			frames.append([Vector3(-HALF + t * SEC, 0, 0), Vector3(0, 0, 1), t, t * SEC])
	# the profile's outward (air-side) normals
	var nd := []
	for j in PROF.size():
		var tg: Vector2 = PROF[mini(j + 1, PROF.size() - 1)] - PROF[maxi(j - 1, 0)]
		nd.append(Vector2(-tg.y, tg.x).normalized())
	var st := DD._st(k, "marble" if holy else "n_rock")
	var stone: Color = P["stone"]
	if not holy:   # (heaven's are cloud: finish2_b19_cloud.gd, below)
		F16.moat_banks(st, corner, PROF, nd, P, look, HALF, SEC)   # (Dec 24: stones fitted together; it was one smooth sheet)
	for sgn: float in [-1.0, 1.0]:
		# (the sheet that was here wandered by these numbers: they are still drawn, so the lumps below lie where they always did)
		for j in PROF.size() * 3 + (n + 1) * PROF.size():
			rng.randf_range(-1, 1)
		# collision: the bank's own profile (without the wander), one hull a straight side, one per step round a corner
		var steps := [[0, n]] if not corner else []
		if corner:
			for i in n:
				steps.append([i, i + 1])
		for s: Array in steps:
			var pts := PackedVector3Array()
			for i: int in s:
				var f: Array = frames[i]
				pts.append((f[0] as Vector3) + (f[1] as Vector3) * (sgn * 1.5))
				for j in PROF.size():
					pts.append((f[0] as Vector3) + (f[1] as Vector3) * (sgn * (PROF[j] as Vector2).x) + Vector3.UP * (PROF[j] as Vector2).y)
			_hull(shapes, pts)
		# a few brimstone lumps on the bank top (heaven: none)
		if not holy:
			for b in 3:
				var t := (b + 0.5) / 3.0 + rng.randf_range(-0.12, 0.12)
				var i := clampi(int(round(t * n)), 1, n - 1)
				var f: Array = frames[i]
				var r := Vector3(rng.randf_range(0.14, 0.26), rng.randf_range(0.07, 0.14), rng.randf_range(0.12, 0.22))
				var c: Vector3 = (f[0] as Vector3) + (f[1] as Vector3) * (sgn * rng.randf_range(1.9, 2.2)) + Vector3.UP * (0.63 - r.y * 0.3)
				var bas := Basis(Vector3.UP, rng.randf() * TAU)
				var col: Color = (P["sulph"] as Color).lerp(stone, rng.randf_range(0.3, 0.6))
				var cs := int(rng.randf() * 1000.0)
				var gray := Vector2(1.0 if look == 3 else 0.0, absi(rng.state) % 97 / 97.0)
				F16.boulder(st, c, r * 1.04, bas, Color(col.r * 0.55, col.g * 0.55, col.b * 0.55, 0.42), cs, 12, gray, 0.1)
				var hp := PackedVector3Array()
				for a in 8:
					var an := TAU * a / 8.0
					hp.append(c + bas * Vector3(cos(an) * r.x, 0.0, sin(an) * r.z))
					hp.append(c + bas * Vector3(cos(an) * r.x * 0.6, r.y * 0.75, sin(an) * r.z * 0.6))
				hp.append(c + Vector3.UP * r.y)
				_hull(shapes, hp)
	# the lava (its own mesh: no shadow), from inside one bank to inside the other
	var lst := DD._st(lk, "lava")
	var m := 8
	DD._grp(lst)
	for i in n:
		for q in m:
			var quad := []
			var uvs := []
			for ab: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var f: Array = frames[i + ab.x]
				var d := lerpf(-WL - 0.12, WL + 0.12, float(q + ab.y) / m)
				quad.append((f[0] as Vector3) + (f[1] as Vector3) * d + Vector3.UP * LAVA_Y)
				uvs.append(Vector2(f[3], d / WL))
			lst.set_uv2(Vector2(1.0 if corner else 0.0, 0.0))
			DD._t(lst, quad[0], quad[1], quad[2], Color.WHITE, Vector3.UP, uvs[0], uvs[1], uvs[2])
			DD._t(lst, quad[0], quad[2], quad[3], Color.WHITE, Vector3.UP, uvs[0], uvs[2], uvs[3])
	# a skirt of rock under the lava's open ends; what you stand on in the moat
	for e: int in [0, n]:
		var f: Array = frames[e]
		var other: Array = frames[1 if e == 0 else n - 1]
		var out: Vector3 = ((f[0] as Vector3) - (other[0] as Vector3)).normalized()
		var c0: Vector3 = f[0]
		var a: Vector3 = f[1]
		DD._grp(st)
		var sw := 1.495
		var sh := LAVA_Y - 0.005
		if not holy:      # (a hair in from the end, and on behind the banks' own cut ends: no slit beside it nor under the lava)
			c0 -= out * 0.004
			sw = 1.6
			sh = LAVA_Y - 0.0008
		DD._q(st, c0 - a * sw, c0 + a * sw, c0 + a * sw + Vector3.UP * sh, c0 - a * sw + Vector3.UP * sh, P["scorch"], out)
	for i in n:
		var pts := PackedVector3Array()
		for e in [i, i + 1]:
			var f: Array = frames[e]
			for d: float in [-1.55, 1.55]:
				for y: float in [0.0, BED_Y]:
					pts.append((f[0] as Vector3) + (f[1] as Vector3) * d + Vector3.UP * y)
		if corner or i == 0:
			if not corner:   # (a straight bed is one box)
				pts = PackedVector3Array()
				for x: float in [-HALF, HALF]:
					for d: float in [-1.55, 1.55]:
						for y: float in [0.0, BED_Y]:
							pts.append(Vector3(x, y, d))
			_hull(shapes, pts)
	var lights := []
	if P["light"] > 0.0:
		var at := Vector3(0, LAVA_Y + 0.9, 0) if not corner else O + Vector3(cos(PI * 0.25), 0, sin(PI * 0.25)) * HALF + Vector3.UP * (LAVA_Y + 0.9)
		lights.append({"at": at, "color": Color(1.0, 0.42, 0.14), "energy": P["light"], "range": 4.2})
	var mesh := _commit(k, look, low)
	if holy:
		var cloud: ArrayMesh = load("res://scripts/finish2_b19_cloud.gd").banks(corner, PROF, HALF, SEC)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, cloud.surface_get_arrays(0))
		mesh.surface_set_material(mesh.get_surface_count() - 1, cloud.surface_get_material(0))
		mesh.surface_set_name(mesh.get_surface_count() - 1, "cloud")
	var lava := _commit(lk, look, low)
	var box := mesh.get_aabb()
	var sz := Vector3(SEC, box.end.y, SEC) if not corner else Vector3(SEC, box.end.y, SEC)
	return {"mesh": mesh, "lava": lava, "shapes": shapes, "lights": lights, "size": sz}


# ---------------------------------------------------------------- the bridge

# The walking surface's height at z (the deck's parabola, then the landing's slope).
static func surf(z: float) -> float:
	var az := absf(z)
	if az <= ZE:
		return H0 + (HC - H0) * (1.0 - (az / ZE) * (az / ZE))
	return maxf(H0 - (az - ZE) * 0.24, 0.03)


static func _slope(z: float) -> float:
	return (surf(z + 0.005) - surf(z - 0.005)) / 0.01


# z values spaced `step` apart along the deck's curve, from -to to to.
static func _along(to: float, step: float, first: float) -> Array:
	var out := []
	var z := -to + first
	while z < to - first * 0.5:
		out.append(z)
		z += step / sqrt(1.0 + _slope(z) * _slope(z))
	return out


static func _bridge(look: int, low: bool) -> Dictionary:
	var k := {}
	var shapes := []
	var P := _pal(look)
	var rng := RandomNumberGenerator.new()
	rng.seed = 40917 + look * 13
	var bb := "pearl" if look == 2 else "bone"
	_deck(k, shapes, P, look, rng)
	_landings(k, shapes, P, look)
	_spine(k, shapes, look, rng)
	for s: float in [-1.0, 1.0]:
		_side_bone(k, s, bb, look)
		_arch(k, shapes, s, bb, look, rng)
		_railing(k, shapes, s, bb, look, rng)
		_keystone(k, shapes, s, look)
		for e: float in [-1.0, 1.0]:
			_end_post(k, shapes, P, s, e, look)
	var mesh := _commit(k, look, low)
	var box := mesh.get_aabb()
	var hx := maxf(absf(box.position.x), absf(box.end.x))
	var hz := maxf(absf(box.position.z), absf(box.end.z))
	return {"mesh": mesh, "shapes": shapes, "lights": [], "size": Vector3(hx * 2.0, box.end.y, hz * 2.0)}


static func _bone_col(rng: RandomNumberGenerator, look: int) -> Color:
	return PEARL if look == 2 else OLD_BONE.lerp(PALE, rng.randf_range(0.2, 0.85))


# Planks across the deck (look 1: vertebral plates with their side processes); its collision, a slab a step.
static func _deck(k: Dictionary, shapes: Array, P: Dictionary, look: int, rng: RandomNumberGenerator) -> void:
	var plates := look == 1
	var bucket := "bone" if plates else ("marble" if look == 2 else ("timber" if look == 3 else "wood"))
	var st := DD._st(k, bucket)
	var pitch := 0.31 if plates else 0.26
	var wid := 0
	for z: float in _along(ZE, pitch, pitch * 0.5):
		var sl := _slope(z)
		var t := Vector3(0, sl, 1).normalized()
		var nrm := Vector3(0, 1, -sl).normalized()
		var yaw := rng.randf_range(-0.02, 0.02)
		var ax := Vector3.RIGHT.rotated(nrm, yaw)
		var az := t.rotated(nrm, yaw)
		var th := 0.1 if plates else TH
		var c := Vector3(rng.randf_range(-0.015, 0.015), surf(z), z) - nrm * (th * 0.5 + rng.randf_range(0.0, 0.006))
		var col: Color
		if plates:
			col = _bone_col(rng, look)
		else:
			col = (P["wood"] as Color) * rng.randf_range(0.85, 1.12)
			col.a = P["burnt"]
		_box(st, c, ax, nrm, az, Vector3(1.09 if not plates else 1.04, th * 0.5, (0.135 if plates else 0.1175) - rng.randf_range(0.0, 0.01)), col, 0 if plates or look == 2 else (2 if look == 3 else 1), wid)
		wid += 1
		if plates:   # the transverse processes, down and out under the side bones
			for sx: float in [-1.0, 1.0]:
				var p0 := c + ax * (sx * 0.85) - nrm * 0.03
				_bone_sweep(st, _curve([p0, p0 + ax * (sx * 0.22) - nrm * 0.1, p0 + ax * (sx * 0.34) - nrm * 0.2], 5),
						[0.05, 0.043, 0.035, 0.027, 0.02], 6, col, {"squash": Vector2(1.0, 0.6), "side": t, "round1": true, "dome": [0.7, 1.35]})
	# collision: slabs whose tops are the curve itself, meeting edge to edge
	var zs := []
	for i in 19:
		zs.append(lerpf(-ZE, ZE, i / 18.0))
	for i in 18:
		var pts := PackedVector3Array()
		for z: float in [zs[i], zs[i + 1]]:
			for x: float in [-1.1, 1.1]:
				pts.append(Vector3(x, surf(z), z))
				pts.append(Vector3(x, surf(z) - 0.14, z))
		_hull(shapes, pts)


# The stone landings: a ramp down to the ground at each end, and the block under the deck's end the arches spring from.
static func _landings(k: Dictionary, shapes: Array, P: Dictionary, look: int) -> void:
	var st := DD._st(k, "marble" if look == 2 else "stone")
	var col: Color = (P["stone"] as Color).lerp(P["sulph"], 0.12 if look != 2 else 0.0)
	for e: float in [-1.0, 1.0]:
		var za := 3.88
		var zb := ZE + 0.01
		# under the deck's end (its top just under the planks), then the ramp you walk down
		var parts := [
			[Vector2(za, -0.05), Vector2(za, surf(za) - TH - 0.006), Vector2(zb, surf(zb) - TH - 0.006), Vector2(zb, -0.05)],
			[Vector2(zb, -0.05), Vector2(zb, surf(zb)), Vector2(ZL, 0.03), Vector2(ZL + 0.06, -0.05)]]
		for pi in 2:
			var prof: Array = parts[pi]
			var hw := 1.3 if pi == 0 else 1.4
			var faces := []
			for x: float in [-hw, hw]:
				var ring := []
				for v: Vector2 in prof:
					ring.append(Vector3(x, v.y, e * v.x))
				faces.append(ring)
			DD._grp(st)
			for sx in 2:
				var r: Array = faces[sx]
				var o := Vector3(-1 if sx == 0 else 1, 0, 0)
				DD._t(st, r[0], r[1], r[2], col, o)
				DD._t(st, r[0], r[2], r[3], col, o)
			for j in 4:
				var j1 := (j + 1) % 4
				var a: Vector3 = faces[0][j]
				var b: Vector3 = faces[0][j1]
				var mid: Vector3 = (a + b) * 0.5
				var ctr: Vector3 = (faces[0][0] + faces[0][1] + faces[0][2] + faces[0][3]) * 0.25
				var o: Vector3 = Vector3(0, mid.y - ctr.y, mid.z - ctr.z)
				DD._grp(st)
				DD._q(st, a, b, faces[1][j1], faces[1][j], col, o)
			var pts := PackedVector3Array()
			for r: Array in faces:
				for p: Vector3 in r:
					pts.append(p)
			_hull(shapes, pts)


# The spine down the deck's middle: vertebrae (heaven: a string of pearls), the planks resting on them.
static func _spine(k: Dictionary, shapes: Array, look: int, rng: RandomNumberGenerator) -> void:
	var st := DD._st(k, "pearl" if look == 2 else "bone")
	var zs: Array = _along(3.75, 0.285 if look == 1 else 0.3, 0.15)
	for z: float in zs:
		var sl := _slope(z)
		var t := Vector3(0, sl, 1).normalized()
		var nrm := Vector3(0, 1, -sl).normalized()
		var p := Vector3(0, surf(z), z) - nrm * ((0.1 if look == 1 else TH) + 0.15)
		var col := _bone_col(rng, look)
		if look == 2:
			DD._blob(st, p, Vector3(0.15, 0.15, 0.15), col, {"lat": 6, "lon": 10})
			continue
		var bas := Basis(Vector3.RIGHT, t, Vector3.RIGHT.cross(t))
		DD._lathe(st, [[0.0, -0.11], [0.14, -0.11, true], [0.165, -0.085], [0.148, 0.0], [0.165, 0.085], [0.14, 0.11], [0.0, 0.11, true]], p, 10, col, bas)
		# (Dec 14: the processes smooth, eight sides, tapering on a curve to a rounded tip: `_bone_sweep`)
		_bone_sweep(st, _curve([p - nrm * 0.08, p - nrm * 0.3 - t * 0.06, p - nrm * 0.44 - t * 0.13], 5), [0.052, 0.043, 0.033, 0.023, 0.014], 8, col,
				{"squash": Vector2(0.45, 1.0), "side": Vector3.RIGHT, "round1": true, "dome": [0.7, 1.35]})
		for sx: float in [-1.0, 1.0]:
			_bone_sweep(st, _curve([p + Vector3.RIGHT * (sx * 0.09), p + Vector3.RIGHT * (sx * 0.3) - nrm * 0.07, p + Vector3.RIGHT * (sx * 0.4) - nrm * 0.05], 5),
					[0.052, 0.042, 0.034, 0.026, 0.019], 8, col, {"squash": Vector2(1.0, 0.55), "side": t, "round1": true, "dome": [0.7, 1.35]})
	for i in 4:
		var za: float = lerpf(-3.85, 3.85, i / 4.0)
		var zb: float = lerpf(-3.85, 3.85, (i + 1) / 4.0)
		var pts := PackedVector3Array()
		for z: float in [za, zb]:
			var nrm := Vector3(0, 1, -_slope(z)).normalized()
			var p := Vector3(0, surf(z), z) - nrm * ((0.1 if look == 1 else TH) + 0.15)
			for o: Vector3 in [Vector3(0.17, 0, 0), Vector3(-0.17, 0, 0), nrm * 0.16, -nrm * 0.17]:
				pts.append(p + o)
		_hull(shapes, pts)


# A long bone along each edge of the deck, the planks' ends in it, knobbed at the end posts.
static func _side_bone(k: Dictionary, s: float, bb: String, look: int) -> void:
	var pts := []
	var radii := []
	var n := 34
	for i in n + 1:
		var z := lerpf(-END_Z, END_Z, float(i) / n)
		pts.append(Vector3(s * SX, surf(z) - 0.05, z))
		var e := absf(z) / END_Z
		radii.append(0.12 + 0.06 * smoothstep(0.86, 1.0, e))
	DD._sweep(DD._st(k, bb), pts, radii, 8, PEARL if look == 2 else OLD_BONE.lerp(PALE, 0.5), {"squash": Vector2(1.0, 1.15), "side": Vector3.RIGHT})


# The great rib arch under a side, springing from the ground; short bones between it and the side bone.
static func _arch(k: Dictionary, shapes: Array, s: float, bb: String, look: int, rng: RandomNumberGenerator) -> void:
	var st := DD._st(k, bb)
	var pts := []
	var radii := []
	var n := 26
	for i in n + 1:
		var z := lerpf(-ARCH_Z, ARCH_Z, float(i) / n)
		var u := z / ARCH_Z
		pts.append(Vector3(s * ARCH_X, ARCH_Y * (1.0 - u * u) - (0.12 if i == 0 or i == n else 0.0), z))
		radii.append(0.13 + 0.05 * u * u)
	var col := PEARL if look == 2 else OLD_BONE.lerp(PALE, 0.65)
	DD._sweep(st, pts, radii, 8, col, {"squash": Vector2(0.45, 1.0), "side": Vector3.RIGHT})
	for i in range(0, n, 2):
		var hp := PackedVector3Array()
		for j in [i, i + 2]:
			var p: Vector3 = pts[j]
			var r: float = radii[j]
			for o: Vector3 in [Vector3(0.07, r, 0), Vector3(-0.07, r, 0), Vector3(0.07, -r, 0), Vector3(-0.07, -r, 0)]:
				hp.append(p + o)
		_hull(shapes, hp)
	for z: float in [-3.2, -2.4, -1.6, -0.8, 0.8, 1.6, 2.4, 3.2]:
		var u := z / ARCH_Z
		var y0 := ARCH_Y * (1.0 - u * u) + 0.1
		var y1 := surf(z) - 0.15
		if y1 - y0 < 0.08:
			continue
		var x := s * (ARCH_X + 0.04)
		var c2 := PEARL if look == 2 else OLD_BONE.lerp(PALE, rng.randf_range(0.3, 0.8))
		# (Dec 14: smooth, a knob at each end bedded in the arch below and the side bone above: `_strut`)
		var ra := 0.13 + 0.05 * u * u
		_strut(st, Vector3(x, ARCH_Y * (1.0 - u * u) + ra * 0.62, z), Vector3(x, surf(z) - 0.17, z), 0.042, c2, Vector3.BACK)
		_cyl(shapes, Vector3(x, (y0 + y1) * 0.5, z), 0.05, y1 - y0)


# Railings: a long bone for a handrail on knobbed bone posts, curved ribs between them. Collision: a slab from the
# side bone's foot to the handrail's top (the gaps between ribs are narrower than a demon).
static func _railing(k: Dictionary, shapes: Array, s: float, bb: String, look: int, rng: RandomNumberGenerator) -> void:
	var st := DD._st(k, bb)
	var holy := look == 2
	var zs := [-END_Z] + POSTS + [END_Z]
	for pi in zs.size() - 1:
		var za: float = zs[pi]
		var zb: float = zs[pi + 1]
		# the handrail
		var pts := []
		var radii := []
		for i in 9:
			var u := i / 8.0
			var z := lerpf(za, zb, u)
			pts.append(Vector3(s * SX, surf(z) + RAIL_H, z))
			radii.append(0.045 if holy else 0.05 + 0.035 * (exp(-pow(u / 0.12, 2.0)) + exp(-pow((1.0 - u) / 0.12, 2.0))))
		DD._sweep(st, pts, radii, 8, _bone_col(rng, look))
		# the ribs
		var cnt := maxi(1, int(round((zb - za) / 0.3)) - 1)
		for r in cnt:
			var z := lerpf(za, zb, (r + 1.0) / (cnt + 1.0))
			var rp := []
			var rr := []
			for v in 6:
				var u := v / 5.0
				rp.append(Vector3(s * (SX + 0.13 * sin(PI * u)), surf(z) + 0.02 + u * (RAIL_H - 0.04), z - signf(z) * 0.03 * sin(PI * u)))
				rr.append(0.03 + 0.012 * sin(PI * u))
			_bone_sweep(st, rp, rr, 6, _bone_col(rng, look), {"squash": Vector2(1.0, 0.5), "side": Vector3.BACK, "uv": Vector2(0.55, 0.75)})
		# collision, in pieces no longer than ~0.7 m so the slab follows the curve
		var cuts := maxi(1, int(ceil((zb - za) / 0.7)))
		for c in cuts:
			var z0 := lerpf(za, zb, float(c) / cuts)
			var z1 := lerpf(za, zb, float(c + 1) / cuts)
			var hp := PackedVector3Array()
			for z: float in [z0, z1]:
				for x: float in [1.02, 1.32]:
					hp.append(Vector3(s * x, surf(z) - 0.19, z))
					hp.append(Vector3(s * x, surf(z) + RAIL_H + 0.06, z))
			_hull(shapes, hp)
	# the posts between (the end posts are their own)
	for z: float in POSTS:
		var at := Vector3(s * SX, surf(z) - 0.02, z)
		var col := _bone_col(rng, look)
		if holy:
			DD._lathe(st, [[0.0, 0.0], [0.09, 0.0, true], [0.09, 0.05], [0.065, 0.12, true], [0.06, 0.9], [0.08, 0.98, true], [0.08, 1.06], [0.0, 1.07, true]], at, 10, col)
			DD._ring(DD._st(k, "gilt"), at + Vector3.UP * 0.95, Vector3.RIGHT, Vector3.BACK, 0.07, 0.014, GOLD, 16, 5)
		else:
			DD._lathe(st, [[0.0, 0.0], [0.085, 0.0, true], [0.1, 0.06], [0.075, 0.16], [0.055, 0.3], [0.05, 0.55], [0.055, 0.8], [0.075, 0.92], [0.095, 1.0], [0.08, 1.07], [0.0, 1.09]], at, 10, col)


# The keystone at each arch's crown, facing out: a skull (heaven: a pearl in a gilt halo).
static func _keystone(k: Dictionary, shapes: Array, s: float, look: int) -> void:
	var c := Vector3(s * (ARCH_X + 0.13), ARCH_Y + 0.02, 0.0)
	if look == 2:
		DD._blob(DD._st(k, "pearl"), c + Vector3(s * 0.03, 0, 0), Vector3(0.16, 0.16, 0.16), PEARL, {"lat": 8, "lon": 14})
		DD._ring(DD._st(k, "gilt"), c + Vector3(s * 0.04, 0, 0), Vector3.UP, Vector3.BACK, 0.24, 0.022, GOLD, 28, 6)
		_sphere(shapes, c, 0.2)
		return
	var xf := Transform3D(Basis(Vector3.UP, s * PI * 0.5), c)
	DS.skull(k, xf, 2.4, 0 if s > 0.0 else 1)
	_sphere(shapes, c, 0.21)


# A horned end post: a thick bone, a skull on it facing out along the bridge, a pair of horns (heaven: a pearl column,
# a pearl on top, a gilt halo over it).
static func _end_post(k: Dictionary, shapes: Array, P: Dictionary, s: float, e: float, look: int) -> void:
	var base := Vector3(s * SX, surf(END_Z) - 0.03, e * END_Z)
	var col := PEARL if look == 2 else OLD_BONE.lerp(PALE, 0.55 + 0.1 * s * e)
	if look == 2:
		var st := DD._st(k, "pearl")
		DD._lathe(st, [[0.0, 0.0], [0.17, 0.0, true], [0.17, 0.08], [0.13, 0.16, true], [0.11, 1.2], [0.15, 1.28, true], [0.15, 1.36], [0.0, 1.37, true]], base, 12, col)
		DD._ring(DD._st(k, "gilt"), base + Vector3.UP * 1.24, Vector3.RIGHT, Vector3.BACK, 0.12, 0.02, GOLD, 20, 5)
		DD._blob(st, base + Vector3.UP * 1.53, Vector3(0.16, 0.16, 0.16), PEARL, {"lat": 8, "lon": 14})
		DD._ring(DD._st(k, "gilt"), base + Vector3.UP * 1.92, Vector3.RIGHT, Vector3.BACK, 0.2, 0.02, GOLD, 24, 6)
		_cyl(shapes, base + Vector3.UP * 0.69, 0.17, 1.38)
		_sphere(shapes, base + Vector3.UP * 1.53, 0.17)
		return
	var st := DD._st(k, "bone")
	DD._lathe(st, [[0.0, 0.0], [0.17, 0.0, true], [0.19, 0.08], [0.14, 0.22], [0.11, 0.45], [0.1, 0.75], [0.11, 1.0], [0.15, 1.18], [0.17, 1.28], [0.12, 1.36], [0.0, 1.38]], base, 12, col)
	_cyl(shapes, base + Vector3.UP * 0.69, 0.17, 1.38)
	var variant := 2 if s * e > 0.0 else 3
	var sk := 2.2
	var rest: float = -DS.on_surface(Vector3.DOWN, variant).y * sk
	var bas := Basis(Vector3.UP, (0.0 if e > 0.0 else PI) + s * e * 0.3)
	var xf := Transform3D(bas, base + Vector3.UP * (1.36 + rest - 0.02))
	DS.skull(k, xf, sk, variant)
	_sphere(shapes, xf.origin, 0.09 * sk)
	# the horns: out from the temples, then up, the tips curling in
	for h: float in [-1.0, 1.0]:
		var d := Vector3(h * 0.6, 0.55, 0.05).normalized()
		var r0: Vector3 = DS.on_surface(d, variant) - d * 0.01
		var path := []
		var rad := []
		var n := 10
		for i in n + 1:
			var u := float(i) / n
			var off := Vector3(h * (0.19 * sin(u * 2.2) - 0.03 * u * u), 0.17 * u * u + 0.13 * u, 0.07 * u * u * u)
			path.append(xf * ((r0 + off) * sk))
			rad.append(lerpf(0.034, 0.003, pow(u, 0.9)) * sk)
		var hc: Color = P["horn"]
		var tc: Color = P["tip"]
		DD._sweep(st, path, rad, 7, hc, {"col": func(u: float) -> Color: return hc.lerp(tc, smoothstep(0.3, 1.0, u))})
		for part in 2:
			var hp := PackedVector3Array()
			for i in range(part * 5, part * 5 + 6):
				var p: Vector3 = path[i]
				var r: float = rad[i]
				for o: Vector3 in [Vector3(r, 0, 0), Vector3(-r, 0, 0), Vector3(0, r, 0), Vector3(0, -r, 0), Vector3(0, 0, r), Vector3(0, 0, -r)]:
					hp.append(p + o)
			_hull(shapes, hp)


# ---------------------------------------------------------------- the lava

# Crust plates drifting down the channel on the molten stuff, warped slowly; the hot stuff glows under the glow
# threshold (at most `glow` linear). Measured in world metres along the channel (Dec 15: sections in a row, turned
# either way round or resized, flow as one; corners blend what their two neighbours show), so nothing stretches and
# nothing restarts at a join. Mode 1: a slow sea of cloud.
const LAVA_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform int mode = 0;
uniform vec3 hot;
uniform vec3 warm;
uniform vec3 crust;
uniform float open = 0.45;
uniform float glow = 0.6;
uniform float speed = 0.05;
uniform float half_w = 1.5;
uniform float bend_r = 3.2;   // the corner's channel radius (HALF): its openings are local (0, 0, -bend_r) and (-bend_r, 0, 0)
varying vec2 fa;      // where this point is in the flow (metres: along the flow, across it)
varying vec2 fb;      // a corner's second answer, carried on from its other opening
varying float wb;     // a corner's share of fb (0 at its back opening, 1 at its left one)
varying float acr;    // across the channel, -1 .. 1 at the lava's edges (UV.y)
varying vec3 ea;      // world directions fa grows in (along, across), and fb's: the cloud's bumps are worked out in world
varying vec3 sa;      // space from them (a tangent-space normal map flipped wherever a piece's flow ran against its UVs)
varying vec3 eb;
varying vec3 sb;
varying vec3 wup;

float hh(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p)) + 32768);
	uint h = q.x * 1597334677u ^ q.y * 3812015801u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	return float(h ^ (h >> 13u)) / 4294967295.0;
}
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hh(i), hh(i + vec2(1.0, 0.0)), f.x), mix(hh(i + vec2(0.0, 1.0)), hh(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	return vn(p) * 0.55 + vn(mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 2.03 + 17.0) * 0.3 + vn(mat2(vec2(0.28, -0.96), vec2(0.96, 0.28)) * p * 4.01 + 41.0) * 0.15;
}

// Which way a channel running along `d` (world) flows: the same answer for d and -d, so two straights end to end
// flow the same way whichever way round each was placed.
float flow_sign(vec3 d) {
	return dot(d, vec3(1.0, 0.0, 0.37)) >= 0.0 ? 1.0 : -1.0;
}
vec3 side_of(vec3 d) {
	return vec3(-d.z, 0.0, d.x);
}

void vertex() {
	// The pattern is laid in WORLD metres (Ted, Dec 15: "with multiple pieces, it looks like continuous flow"): a
	// straight's point is measured along and across its channel's world direction (flow_sign picks the way), so every
	// section in a row, turned either way round, stretched or not, carries one pattern across its joins. A corner
	// (UV2.x 1) works out what each neighbouring straight would show, unrolled round the bend from that opening
	// (fa from its back, fb from its left), and the fragment blends the two through the bend: each opening matches
	// its straight exactly. Where both neighbours flow into the bend (or both out of it) the two meet in its middle.
	vec3 ax = normalize(MODEL_MATRIX[0].xyz);
	vec3 az = normalize(MODEL_MATRIX[2].xyz);
	acr = UV.y;
	wup = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	if (UV2.x > 0.5) {
		float sc = sqrt(length(MODEL_MATRIX[0].xyz) * length(MODEL_MATRIX[2].xyz));
		float th = UV.x / bend_r;          // (UV.x: metres round the middle line at scale 1)
		float d = UV.y * half_w * sc;      // out from the bend's centre
		vec3 d1 = az * flow_sign(az);      // the back opening's straight (runs along local z)
		vec3 w1 = (MODEL_MATRIX * vec4(0.0, 0.0, -bend_r, 1.0)).xyz;
		fa = vec2(dot(w1, d1) + flow_sign(az) * th * bend_r * sc, dot(w1, side_of(d1)) + d * dot(ax, side_of(d1)));
		vec3 d2 = ax * flow_sign(ax);      // the left opening's straight (runs along local x)
		vec3 w2 = (MODEL_MATRIX * vec4(-bend_r, 0.0, 0.0, 1.0)).xyz;
		fb = vec2(dot(w2, d2) + flow_sign(ax) * (1.5707963 - th) * bend_r * sc, dot(w2, side_of(d2)) + d * dot(az, side_of(d2)));
		wb = th / 1.5707963;
		vec3 tw = normalize((MODEL_MATRIX * vec4(-sin(th), 0.0, cos(th), 0.0)).xyz);   // round the bend (th growing)
		vec3 uw = normalize((MODEL_MATRIX * vec4(cos(th), 0.0, sin(th), 0.0)).xyz);    // out from its centre
		ea = tw * flow_sign(az);
		sa = uw * sign(dot(ax, side_of(d1)));
		eb = -tw * flow_sign(ax);
		sb = uw * sign(dot(az, side_of(d2)));
	} else {
		vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 dd = ax * flow_sign(ax);
		fa = vec2(dot(wp, dd), dot(wp, side_of(dd)));
		fb = fa;
		wb = 0.0;
		ea = dd;
		sa = side_of(dd);
		eb = ea;
		sb = sa;
	}
}

// The noise the look is made of, at one place in the flow. Lava: plates, fine grain, cracks, slow heat. Cloud: the
// puffs and two neighbours (for its bumps).
vec4 fields(vec2 fp) {
	vec2 q = fp - vec2(TIME * speed, 0.0);
	vec2 w = vec2(fbm(q * 0.35 + vec2(0.0, TIME * 0.012)), fbm(q * 0.35 + vec2(5.2, -TIME * 0.01)));
	vec2 r = q + (w - 0.5) * 1.6;
	if (mode == 1) {
		return vec4(fbm(r * 0.6), fbm(r * 0.6 + vec2(0.12, 0.0)), fbm(r * 0.6 + vec2(0.0, 0.12)), 0.5);
	}
	return vec4(fbm(r * 0.9), vn(r * 4.0 + 3.0), vn(r * 2.3 + 9.0), vn(q * 0.22 + vec2(TIME * 0.02, 3.0)));
}

// Which plate of crust q (metres, carried by the flow) lies on: x how far in from its edge, y its own number, zw from its middle.
vec4 plate(vec2 q) {
	const float SIZE = 0.62;
	q = q / SIZE + (vec2(vn(q * 1.3 + 4.0), vn(q * 1.3 + 31.0)) - 0.5) * 0.7 + (vec2(vn(q * 7.0), vn(q * 7.0 + 19.0)) - 0.5) * 0.13;
	vec2 i = floor(q);
	vec2 fr = q - i;
	vec2 o[9];
	int n = 0;
	int best = 0;
	float d1 = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			o[n] = g + 0.12 + 0.76 * vec2(hh(i + g), hh(i + g + vec2(311.0, 97.0))) - fr;
			float d = dot(o[n], o[n]);
			if (d < d1) { d1 = d; best = n; }
			n++;
		}
	}
	float e = 9.0;
	for (int k = 0; k < 9; k++) {
		if (k != best) { e = min(e, dot(0.5 * (o[k] + o[best]), normalize(o[k] - o[best]))); }
	}
	return vec4(e * SIZE, hh(i + vec2(float(best % 3 - 1), float(best / 3 - 1)) + vec2(57.0, 203.0)), -o[best] * SIZE);
}
vec3 tilted(vec3 nn, vec3 v, float h) {
	vec3 dx = dFdx(v); vec3 dy = dFdy(v);
	vec3 r1 = cross(dy, nn); vec3 r2 = cross(nn, dx);
	float det = dot(dx, r1);
	return normalize(abs(det) * nn - sign(det) * (dFdx(h) * r1 + dFdy(h) * r2));
}

void fragment() {
	vec4 f = fields(fa);
	vec3 bump = ea * (f.x - f.y) + sa * (f.x - f.z);   // (the cloud's slope, in world space)
	float t = smoothstep(0.1, 0.9, wb);
	if (t > 0.0) {
		// two noises blended keeping their contrast (a plain mix flattens the middle of the bend to an even crust)
		vec4 g = fields(fb);
		float k = 1.0 / sqrt((1.0 - t) * (1.0 - t) + t * t);
		f = clamp(0.5 + ((f - 0.5) * (1.0 - t) + (g - 0.5) * t) * k, 0.0, 1.0);
		bump = (bump * (1.0 - t) + (eb * (g.x - g.y) + sb * (g.x - g.z)) * t) * k;
	}
	float across = clamp(abs(acr), 0.0, 1.2);
	if (mode == 1) {
		float c0 = f.x;
		float puff = smoothstep(0.25, 0.8, c0);
		vec3 col = mix(warm, hot, puff);
		col = mix(col, crust, smoothstep(0.75, 1.05, across) * 0.5);
		col = pow(max(col, vec3(0.0)), vec3(2.2));
		ALBEDO = col;
		EMISSION = col * glow;
		ROUGHNESS = 1.0;
		SPECULAR = 0.1;
		NORMAL = normalize((VIEW_MATRIX * vec4(normalize(wup + bump * 3.6), 0.0)).xyz);   // (was a normal map: x6, depth 0.6)
	} else {
		// (Dec 24: it was one soft cloud of orange) Plates of black crust with sharp broken edges ride down the channel; between
		// them the melt, dull red where it touches them and brightest in the middle, wrinkled into streaks that run with it.
		// A shelf of older crust clings to each bank and does not move. A bend shows one opening's plates up to a crack across
		// its middle and the other's beyond it.
		float bend = (wb - 0.5) * 1.5708 * bend_r + (vn(vec2(acr * 3.1, 8.0)) - 0.5) * 0.7 + (vn(vec2(acr * 11.0, 3.0)) - 0.5) * 0.12;
		vec2 fp = bend > 0.0 ? fb : fa;
		vec2 q = fp - vec2(TIME * speed, 0.0);
		float px = max(length(fwidth(fa)), length(fwidth(fb))) * 0.7 + 0.0001;
		vec4 pl = plate(q);
		float grit = vn(q * 23.0);
		float fine = vn(q * 61.0);
		// how far apart they have drifted here
		float room = mix(0.012, 0.21, smoothstep(0.62 - open * 0.42, 0.95 - open * 0.42, f.x)) * (0.45 + 1.1 * pl.y) + 0.007;
		float in_by = pl.x - room + (grit - 0.5) * 0.014;
		in_by = min(in_by, abs(bend) - 0.03);
		float shelf = (1.0 - across) * half_w - 0.03 - 0.17 * vn(fp * 1.9 + 7.0) - 0.05 * vn(fp * 8.0);   // (below 0: on the shelf)
		in_by = max(min(in_by, shelf - 0.02 - 0.03 * f.w), -shelf);
		vec2 on = shelf < 0.0 ? fp : q;
		float soft = max(px * 0.8, 0.004);
		float crusted = smoothstep(-soft, soft, in_by);
		float molten = 1.0 - crusted;
		// the melt: a skin that wrinkles and tears along the flow
		vec2 sw = q * vec2(1.6, 3.4) + (vec2(vn(q * 2.1), vn(q * 2.1 + 9.0)) - 0.5) * 2.6 - vec2(TIME * speed * 0.7, 0.0);
		float vein = abs(vn(sw * 2.2) - 0.5) * 2.0;
		float vein2 = abs(vn(sw * 5.1 + 5.0) - 0.5) * 2.0;
		float skin = (1.0 - smoothstep(0.1, 0.34, vein)) * 0.6 + (1.0 - smoothstep(0.08, 0.3, vein2)) * 0.32 * (1.0 - smoothstep(0.01, 0.03, px));
		float mid = smoothstep(0.0, 0.085, -in_by);
		float heat = molten * (0.4 + 0.6 * mid - 0.42 * skin * mid) * (0.86 + 0.14 * f.w);
		vec3 molten_c = mix(warm * 0.75, warm, smoothstep(0.1, 0.4, heat));
		molten_c = mix(molten_c, hot, smoothstep(0.4, 0.72, heat));
		molten_c = mix(molten_c, min(hot * vec3(1.05, 1.4, 1.9), vec3(1.0)), smoothstep(0.8, 1.0, heat) * 0.6);
		// the crust: ropes of it pushed up in folds, pores, cracks still red where it is thin
		float a0 = pl.y * 40.0;
		float along = dot(pl.zw, vec2(cos(a0), sin(a0)));
		float side = dot(pl.zw, vec2(-sin(a0), cos(a0)));
		float ropes = 0.5 + 0.5 * sin((along + side * side * 1.3) * 95.0 + 5.0 * vn(on * 5.0));
		ropes *= step(0.35, pl.y) * (1.0 - smoothstep(0.004, 0.02, px)) * smoothstep(0.02, 0.07, in_by) * step(0.0, shelf);
		float lump = vn(on * 8.5 + 3.0);
		float cn = vn(on * 5.2 + 21.0) * 0.7 + vn(on * 13.0 + 2.0) * 0.3;
		float crack = (1.0 - smoothstep(0.0, 0.016 + fwidth(cn) * 1.2, abs(cn - 0.5))) * (1.0 - smoothstep(0.02, 0.06, px));
		float lit = exp(-max(in_by, 0.0) / 0.055);        // (light from the melt on the crust beside it)
		float lip = exp(-pow(abs((in_by - 0.016) / 0.012), 2.0));
		float thin = crack * smoothstep(0.11, 0.03, in_by) * smoothstep(0.35, 0.6, lump);
		vec3 crust_c = crust * (0.62 + 0.55 * lump + 0.4 * (grit - 0.5) + 0.35 * (fine - 0.5) * (1.0 - smoothstep(0.004, 0.012, px)));
		crust_c *= (1.0 + 0.6 * (ropes - 0.4)) * (1.0 - 0.6 * crack) * (0.85 + 0.5 * pl.y);
		crust_c = crust_c * (1.0 + 0.7 * lip) + vec3(0.02) * lip;
		vec3 alb = mix(crust_c, molten_c * 0.2, molten);
		ALBEDO = pow(max(alb, vec3(0.0)), vec3(2.2));
		EMISSION = pow(molten_c, vec3(2.2)) * (heat * glow) + pow(warm, vec3(2.2)) * crusted * glow * (lit * 0.16 + thin * 0.75);
		ROUGHNESS = mix(0.86 - 0.2 * lip - 0.12 * ropes, 0.4, molten);
		float hgt = crusted * (0.006 + 0.014 * smoothstep(0.0, 0.03, in_by) + 0.004 * lip + ropes * 0.0045 + lump * 0.007 + grit * 0.0022 - crack * 0.004) - molten * skin * 0.003;
		NORMAL = tilted(NORMAL, VERTEX, hgt * (1.0 - smoothstep(0.008, 0.04, px)));
		SPECULAR = mix(0.2, 0.35, molten);
	}
}
"""


# ---------------------------------------------------------------- the smaller bones, smooth (Dec 14)
# Ted, Dec 14: "The bone bridge is amazing, but the smaller support-bones... need some smoothing". They were five- and
# six-sided den sweeps (DD._sweep) with flat cut ends, and the den's bone shader draws growth lines and a brown root by
# UV.y running 0..1 along a sweep: on a 40 cm bone that is eleven bands, which read as stripes. These are swept here
# with more sides and rings, round ends (a short dome, not a flat cap), and UV.y kept to a narrow stretch past the
# root's stain (`uv`), so the growth lines run long and faint as they do on the big bones.
#   pts / radii  the centre line and the radius at each point; o: "squash" Vector2, "side" (angle 0 at the start),
#   "uv" Vector2 (UV.y at the first and last point), "round0" / "round1" (dome that end; else a flat cap)
static func _bone_sweep(st: SurfaceTool, pts: Array, radii: Array, sides: int, col: Color, o := {}) -> void:
	var squash: Vector2 = o.get("squash", Vector2.ONE)
	var side: Vector3 = o.get("side", Vector3.RIGHT)
	var uvr: Vector2 = o.get("uv", Vector2(0.55, 0.68))
	var P := pts.duplicate()
	var R := radii.duplicate()
	# round ends: rings stepping in over a dome as deep as the end's radius, to a tiny last ring
	for e in 2:
		if not o.get("round0" if e == 0 else "round1", false):
			continue
		var i0 := 0 if e == 0 else P.size() - 1
		var i1 := 1 if e == 0 else P.size() - 2
		var end: Vector3 = P[i0]
		var away: Vector3 = (end - (P[i1] as Vector3)).normalized()
		var r: float = R[i0]
		var cap := []
		var cr := []
		for a: float in o.get("dome", [0.5, 1.0, 1.45]):
			cap.append(end + away * r * sin(a) * 0.85)
			cr.append(maxf(r * cos(a), r * 0.08))
		if e == 0:
			cap.reverse()
			cr.reverse()
			P = cap + P
			R = cr + R
		else:
			P = P + cap
			R = R + cr
	var n := P.size()
	var rings := []
	var us := []
	var total := 0.0
	var dist := [0.0]
	for i in range(1, n):
		total += (P[i] as Vector3).distance_to(P[i - 1])
		dist.append(total)
	for i in n:
		var tg: Vector3 = ((P[mini(i + 1, n - 1)] as Vector3) - (P[maxi(i - 1, 0)] as Vector3)).normalized()
		side = side - tg * side.dot(tg)
		if side.length() < 0.01:
			side = tg.cross(Vector3.FORWARD) if absf(tg.z) < 0.9 else tg.cross(Vector3.UP)
		side = side.normalized()
		var up := tg.cross(side)
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			ring.append((P[i] as Vector3) + (side * cos(a) * squash.x + up * sin(a) * squash.y) * float(R[i]))
		rings.append(ring)
		us.append(lerpf(uvr.x, uvr.y, float(dist[i]) / maxf(total, 0.001)))
	DD._grp(st)
	for j in sides:
		var j1 := (j + 1) % sides
		for i in n - 1:
			var a: Vector3 = rings[i][j]
			var b: Vector3 = rings[i + 1][j]
			var c: Vector3 = rings[i + 1][j1]
			var d: Vector3 = rings[i][j1]
			var out: Vector3 = (a + c) * 0.5 - ((P[i] as Vector3) + (P[i + 1] as Vector3)) * 0.5
			var ua := Vector2(float(j) / sides, us[i])
			var ub := Vector2(float(j) / sides, us[i + 1])
			var uc := Vector2(float(j + 1) / sides, us[i + 1])
			var ud := Vector2(float(j + 1) / sides, us[i])
			DD._t(st, a, b, c, col, out, ua, ub, uc)
			DD._t(st, a, c, d, col, out, ua, uc, ud)
	# the tiny last rings closed (and a flat cap on an end not rounded)
	for e: int in [0, n - 1]:
		var away: Vector3 = ((P[0] as Vector3) - (P[1] as Vector3)) if e == 0 else ((P[n - 1] as Vector3) - (P[n - 2] as Vector3))
		var uv := Vector2(0.5, us[e])
		for j in sides:
			DD._t(st, P[e], rings[e][j], rings[e][(j + 1) % sides], col, away, uv, uv, uv)


# A short bone from a to b (radius r at its waist): a shaft that swells to a knobbed end at each end, the knob a
# little two-lobed across (`across`), domed.
static func _strut(st: SurfaceTool, a: Vector3, b: Vector3, r: float, col: Color, across: Vector3) -> void:
	var pts := []
	var radii := []
	var prof := [[0.0, 1.38], [0.06, 1.42], [0.16, 1.22], [0.28, 1.02], [0.4, 0.92], [0.5, 0.9], [0.6, 0.92], [0.72, 1.02], [0.84, 1.22], [0.94, 1.42], [1.0, 1.38]]
	for p: Array in prof:
		pts.append(a.lerp(b, float(p[0])))
		radii.append(r * float(p[1]))
	_bone_sweep(st, pts, radii, 10, col, {"side": across, "squash": Vector2(1.08, 0.94), "uv": Vector2(0.56, 0.66), "round0": true, "round1": true})


# n points on the smooth curve through three (a parabola through the middle one).
static func _curve(p3: Array, n: int) -> Array:
	var a: Vector3 = p3[0]
	var c: Vector3 = p3[2]
	var m: Vector3 = (p3[1] as Vector3) * 2.0 - (a + c) * 0.5
	var out := []
	for i in n:
		var t := float(i) / (n - 1)
		out.append(a * (1.0 - t) * (1.0 - t) + m * 2.0 * t * (1.0 - t) + c * t * t)
	return out
