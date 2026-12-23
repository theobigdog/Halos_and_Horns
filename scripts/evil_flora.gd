# What grows in hell (Ted, Dec 1: "We have lots of happy, pretty little flowers and trees, but we need some demon
# equivalents of this shit... a full range of sizes, from little grassy bits and weeds, to small flowers, then
# small/med/large bushes, and small/med/large trees"). Grown with flora.gd's kit: char, oxblood, bone and live coal.
#
#   weeds   evil_grass (cinder grass), evil_fingers (grave fingers), evil_weed (barbed creeper)
#   blooms  evil_eyes (watchers), evil_lily (hellfire lilies), evil_rose (blood roses), evil_snapper (gnashers),
#           evil_toadstools (brimstone toadstools)
#   bushes  evil_bush_small (thornbush), evil_bush_med (bleeding hearts), evil_bush_large (ember bramble)
#   trees   evil_tree_small (claw sapling), evil_tree_med (weeping cinder), evil_tree_large (hellwood): "building"
#           kinds, as trees.gd's are, in four fires (LOOKS)
extends RefCounted

const Flora = preload("res://scripts/flora.gd")
const FloraBones = preload("res://scripts/flora_bones.gd")
const Peepers = preload("res://scripts/peepers.gd")

# What grows in the ground: scenery (plants.gd), never a disguise (Ted, Dec 2). [label, radius, height] as before.
const GROWING := {
	"evil_grass": {"shape": "cylinder", "radius": 0.2, "height": 0.34, "label": "Cinder grass", "hp": 35, "speed": 7.5, "mass": 0.3, "cat": "Village & nature", "walk": true},
	# (Ted, Dec 6: "taller cinder grass options")
	"evil_grass_tall": {"shape": "cylinder", "radius": 0.26, "height": 0.82, "label": "Cinder grass (tall)", "hp": 40, "speed": 7.2, "mass": 0.4, "cat": "Village & nature", "walk": true},
	"evil_grass_giant": {"shape": "cylinder", "radius": 0.34, "height": 1.62, "label": "Cinder reeds (giant)", "hp": 50, "speed": 6.8, "mass": 0.6, "cat": "Village & nature", "walk": true},
	"evil_fingers": {"shape": "cylinder", "radius": 0.22, "height": 0.36, "label": "Grave fingers", "hp": 40, "speed": 7.5, "mass": 0.4, "cat": "Village & nature", "walk": true},
	"evil_weed": {"shape": "cylinder", "radius": 0.32, "height": 0.24, "label": "Barbed creeper", "hp": 40, "speed": 7.2, "mass": 0.4, "cat": "Village & nature", "walk": true},
	"evil_eyes": {"shape": "cylinder", "radius": 0.28, "height": 0.56, "label": "Watchers (eyeball flowers)", "hp": 45, "speed": 7.2, "mass": 0.4, "cat": "Village & nature", "walk": true},
	"evil_lily": {"shape": "cylinder", "radius": 0.28, "height": 0.52, "label": "Hellfire lilies", "hp": 40, "speed": 7.5, "mass": 0.4, "cat": "Village & nature", "walk": true},
	"evil_rose": {"shape": "cylinder", "radius": 0.28, "height": 0.58, "label": "Blood roses", "hp": 45, "speed": 7.2, "mass": 0.5, "cat": "Village & nature", "walk": true},
	"evil_snapper": {"shape": "cylinder", "radius": 0.32, "height": 0.62, "label": "Gnashers", "hp": 60, "speed": 6.8, "mass": 0.6, "cat": "Village & nature", "walk": true},
	"evil_toadstools": {"shape": "cylinder", "radius": 0.3, "height": 0.4, "label": "Brimstone toadstools", "hp": 45, "speed": 7.0, "mass": 0.5, "cat": "Village & nature", "walk": true},
	"evil_ooze": {"shape": "cylinder", "radius": 0.28, "height": 0.46, "label": "Oozing inkcaps", "hp": 45, "speed": 7.0, "mass": 0.5, "cat": "Village & nature", "walk": true},
	"evil_puffballs": {"shape": "cylinder", "radius": 0.3, "height": 0.34, "label": "Pustule puffballs", "hp": 45, "speed": 7.0, "mass": 0.5, "cat": "Village & nature", "walk": true},
	"evil_bush_small": {"shape": "cylinder", "radius": 0.42, "height": 0.56, "label": "Thornbush (small)", "hp": 70, "speed": 6.0, "mass": 0.9, "round": true, "cat": "Village & nature", "walk": true},
	"evil_bush_med": {"shape": "cylinder", "radius": 0.64, "height": 0.98, "label": "Bleeding-heart bush", "hp": 105, "speed": 5.2, "mass": 1.5, "round": true, "cat": "Village & nature"},
	"evil_bush_large": {"shape": "cylinder", "radius": 0.92, "height": 1.45, "label": "Ember bramble (large)", "hp": 140, "speed": 4.7, "mass": 2.2, "round": true, "cat": "Village & nature"},
}
# Potted ones are props (Ted, Dec 2: "If we don't have any potted demon plants, let's make one or 2"): demons can be these.
const TYPES := {
	"evil_pot_watchers": {"shape": "cylinder", "radius": 0.26, "height": 0.72, "label": "Potted watchers (demon)", "hp": 55, "speed": 6.8, "mass": 0.8, "cat": "Village & nature"},
	"evil_pot_gnasher": {"shape": "cylinder", "radius": 0.3, "height": 0.86, "label": "Potted gnasher (demon)", "hp": 65, "speed": 6.4, "mass": 1.0, "cat": "Village & nature"},
}
# (Ted, Dec 20: "demon-eyes blinking in hellish bushes") a bush -> how many pairs of eyes, its radius and height, how wide
# a pair is, how far out they sit. Only what grows in the ground: the potted ones are disguises and never get any.
const PEEPERS := {
	"evil_bush_small": [2, 0.42, 0.56, 0.17, 0.62], "evil_bush_med": [3, 0.64, 0.98, 0.22, 0.72],
	"evil_bush_large": [4, 0.92, 1.45, 0.27, 0.74],
}
const TREES := {"evil_tree_small": "Claw sapling", "evil_tree_med": "Weeping cinder tree", "evil_tree_large": "Hellwood"}
const SIZES := {"evil_tree_small": Vector3(1.6, 3.0, 1.6), "evil_tree_med": Vector3(6.2, 4.1, 6.4), "evil_tree_large": Vector3(8.0, 8.4, 5.4)}
# the fires a tree can burn with: its name, the coal, the heart of the flame
const LOOKS := ["Hellfire", "Blood", "Brimstone green", "Witchfire violet"]
const FIRES := [[Color(1.0, 0.22, 0.03), Color(1.0, 0.55, 0.1)], [Color(0.85, 0.02, 0.03), Color(1.0, 0.16, 0.1)],
		[Color(0.3, 0.8, 0.06), Color(0.75, 1.0, 0.2)], [Color(0.55, 0.08, 0.95), Color(0.85, 0.4, 1.0)]]

const CHAR := Color(0.1, 0.082, 0.085)
const CANE := Color(0.17, 0.1, 0.1)
const SICK := Color(0.12, 0.13, 0.07)
const OXBLOOD := Color(0.36, 0.025, 0.05)
const BONE := Color(0.82, 0.74, 0.58)
const EMBER := Color(1.0, 0.36, 0.06)

static var _mats := {}


static func material(look := 0) -> ShaderMaterial:
	look = posmod(look, FIRES.size())
	if not _mats.has(look):
		var m: ShaderMaterial = Flora.material().duplicate()
		m.set_shader_parameter("fire", FIRES[look][0])
		m.set_shader_parameter("fire2", FIRES[look][1])
		_mats[look] = m
	return _mats[look]


static func make(type_name: String, root: Node3D) -> bool:
	if not TYPES.has(type_name) and not GROWING.has(type_name):
		return false
	if type_name == "evil_pot_gnasher":
		_gnasher_parts(root)
		return true
	if type_name == "evil_puffballs" and load("res://scripts/finish_land.gd").live:
		load("res://scripts/finish_land.gd")._puffballs(root)   # (Dec 23: built there, on the same globes)
		return true
	var me: GDScript = load("res://scripts/evil_flora.gd")
	var mi := MeshInstance3D.new()
	mi.name = "Plant"
	mi.mesh = Flora.cached(type_name, func(b: Flora.Bag) -> void: me.call("_" + type_name.trim_prefix("evil_"), b, _rng(type_name)))
	mi.material_override = material(0)
	root.add_child(mi)
	if PEEPERS.has(type_name):
		var p: Array = PEEPERS[type_name]
		Peepers.add(root, type_name, Peepers.round_bush(p[0], p[1], p[2], p[3], [Peepers.EYES], p[4]))
	return true


# The mesh of one of these (the ground blocks' hell bed draws them in MultiMeshes).
static func mesh(type_name: String) -> ArrayMesh:
	var me: GDScript = load("res://scripts/evil_flora.gd")
	return Flora.cached(type_name, func(b: Flora.Bag) -> void: me.call("_" + type_name.trim_prefix("evil_"), b, _rng(type_name)))


# An old thigh bone, 45 cm, lying along x.
static func bone_mesh() -> ArrayMesh:
	return FloraBones.border("femur")   # (Dec 6: a real one; the hell bed lays flora_bones.gd's set now)


static func _rng(of: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash(of)
	return r


static func size(kind: String) -> Vector3:
	return SIZES[kind]


static func make_tree(kind: String, look: int) -> Node3D:
	var root := Node3D.new()
	root.name = "Tree"
	var me: GDScript = load("res://scripts/evil_flora.gd")
	var mi := MeshInstance3D.new()
	mi.name = "Trunk"
	var build := func(b: Flora.Bag) -> void:
		me.call("_" + kind.trim_prefix("evil_"), b, _rng(kind))
		_BONES[kind] = b.bones
	mi.mesh = Flora.cached(kind, build)
	if not _BONES.has(kind):   # (the mesh was made before anyone asked for its bones)
		build.call(Flora.Bag.new())
	mi.material_override = material(look)
	root.add_child(mi)
	if kind == "evil_tree_small":   # (the fire held in its claw: the shared flame in this look's colours)
		var FlameFX: GDScript = load("res://scripts/flame_fx.gd")
		var fire: Array = FIRES[posmod(look, FIRES.size())]
		if _flame_mesh == null:
			var st: SurfaceTool = FlameFX.begin()
			FlameFX.bed(st, Vector3.ZERO, 0.1, 0.1, 0.5, 0.4, {"embers": 0.5, "n": 4})
			_flame_mesh = st.commit()
		var fl := MeshInstance3D.new()
		fl.name = "Flame"
		fl.mesh = _flame_mesh
		fl.material_override = FlameFX.material_rgb((fire[1] as Color).lerp(Color.WHITE, 0.3), fire[1], fire[0])
		FlameFX.dress(fl)
		fl.position = Vector3(0.02, 2.38, 0.0)
		root.add_child(fl)
	# Solid along its trunk and every limb thick enough to stand in the way (Ted, Dec 2: "I can clip into the big
	# devil tree as a demon": it was one short cylinder up the middle, and the trunk, its brow and its great
	# arms went on far past it). A capsule per stretch of trunk or limb, a little inside the bark.
	var body := StaticBody3D.new()
	body.name = "Solid"
	body.collision_layer = 1
	for bn: Array in _BONES[kind]:
		var a: Vector3 = bn[0]
		var c: Vector3 = bn[1]
		var r: float = bn[2]
		var cs := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = r
		cap.height = maxf(a.distance_to(c) + r * 2.0, r * 2.0 + 0.01)
		cs.shape = cap
		var ax := (c - a).normalized()
		var side := ax.cross(Vector3.RIGHT if absf(ax.x) < 0.9 else Vector3.BACK).normalized()
		cs.transform = Transform3D(Basis(side, ax, side.cross(ax)), (a + c) * 0.5)
		body.add_child(cs)
	root.add_child(body)
	return root


static var _BONES := {}
static var _flame_mesh: Mesh   # (the claw sapling's fire: flame_fx.gd, made once)   # tree kind -> its Bag's bones (see make_tree)


# Note what a trunk or limb is solid along, if it's thick enough (b.solid): stretches of it as straight as a
# capsule can follow, each as thick as its thinner end, less the depth of the bark's ridges.
static func _bones_of(b: Flora.Bag, pts: Array, radii: Array, deep: float) -> void:
	var i0 := 0
	while i0 < pts.size() - 1 and float(radii[i0]) >= b.solid:
		var j := i0 + 1
		while j + 1 < pts.size() and j - i0 < 3 and float(radii[j + 1]) >= b.solid * 0.8 				and ((pts[j + 1] as Vector3) - (pts[i0] as Vector3)).normalized().dot(((pts[j] as Vector3) - (pts[i0] as Vector3)).normalized()) > 0.985:
			j += 1
		var r := minf(float(radii[i0]), float(radii[j])) * (1.0 - deep * 1.2)
		var end: Vector3 = pts[j]
		if j == pts.size() - 1:   # (a free end: the capsule's round end stays inside the wood)
			end -= (end - (pts[i0] as Vector3)).normalized() * minf(r, end.distance_to(pts[i0]) * 0.5)
		if r > 0.03:
			b.bones.append([pts[i0], end, r])
		i0 = j


# ---------------------------------------------------------------- shared shapes

# A cane: a crooked line from `a`, bending over, with thorns all the way up. Returns its points.
static func _cane(b: Flora.Bag, rng: RandomNumberGenerator, pts: Array, r0: float, r1: float, col: Color, thorns: int, thorn := 0.03, sides := 5) -> Array:
	var radii := []
	for i in pts.size():
		radii.append(lerpf(r0, r1, float(i) / (pts.size() - 1)))
	b.tube(pts, radii, col, sides, 6, col.lightened(0.06))
	for i in thorns:
		var t := (i + 0.6) / thorns * (pts.size() - 1)
		var k := mini(int(t), pts.size() - 2)
		var p: Vector3 = (pts[k] as Vector3).lerp(pts[k + 1], t - k)
		var dir: Vector3 = ((pts[k + 1] as Vector3) - (pts[k] as Vector3)).normalized()
		var out := dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT).normalized().rotated(dir, i * 2.4)
		var r := lerpf(r0, r1, t / (pts.size() - 1))
		var s := thorn * rng.randf_range(0.7, 1.25)
		b.spike(p + out * r * 0.6, out * s, r * 0.42 + 0.0012, Color(0.5, 0.36, 0.24), -dir * s * 0.45, 4, 14, 2)
	return pts


# A bent line of n pieces from a, heading dir, pulled toward `pull` as it goes.
static func _bend(rng: RandomNumberGenerator, a: Vector3, dir: Vector3, len: float, pull: Vector3, n := 6, crook := 0.12) -> Array:
	var pts := [a]
	var p := a
	var d := dir.normalized()
	for i in n:
		d = (d + pull / n + Vector3(rng.randf_range(-crook, crook), rng.randf_range(-crook, crook) * 0.6, rng.randf_range(-crook, crook))).normalized()
		p += d * len / n
		p.y = maxf(p.y, 0.012)
		pts.append(p)
	return pts


# ---------------------------------------------------------------- weeds

# Cinder grass: burnt black blades, the tips still alight.
static func _grass(b: Flora.Bag, rng: RandomNumberGenerator) -> void:
	for i in 64:
		var a := i * 2.4
		var r := 0.15 * sqrt(i / 64.0)
		var d := Vector3(cos(a), 0, sin(a))
		b.sway = 0.8
		b.glow = rng.randf_range(0.7, 1.5) if i % 4 != 3 else 0.0
		b.leaf(d * r, (Vector3.UP * rng.randf_range(0.9, 1.5) + d * rng.randf_range(0.15, 0.75)).normalized(), d, rng.randf_range(0.17, 0.35), rng.randf_range(0.012, 0.021), 12, CHAR.darkened(0.2), Color(0.2, 0.13, 0.11), 4, rng.randf_range(0.3, 1.1))
	b.sway = 0.0
	b.glow = 1.2
	for i in 7:   # sparks in the ash at its foot
		var a := i * 0.9
		b.ball(Vector3(cos(a) * 0.1, 0.006, sin(a) * 0.1) * (0.5 + 0.5 * fposmod(i * 0.618, 1.0)), Vector3.ONE * 0.007, EMBER, 5, 3, 15)


# Tall cinder grass (knee high): longer burnt blades arching over, their tips alight, and seed stalks nodding over
# the top with smouldering heads.
static func _grass_tall(b: Flora.Bag, rng: RandomNumberGenerator) -> void:
	for i in 96:
		var a := i * 2.4
		var r := 0.2 * sqrt(i / 96.0)
		var d := Vector3(cos(a), 0, sin(a))
		b.sway = 1.1
		b.glow = rng.randf_range(0.7, 1.5) if i % 4 != 3 else 0.0
		var len := rng.randf_range(0.42, 0.74) * (1.0 - 0.3 * r / 0.2)
		b.leaf(d * r, (Vector3.UP * rng.randf_range(1.3, 2.2) + d * rng.randf_range(0.1, 0.6)).normalized(), d, len, rng.randf_range(0.015, 0.025), 12, CHAR.darkened(0.2), Color(0.2, 0.13, 0.11), 5, rng.randf_range(0.5, 1.5))
	for i in 9:
		var a := i * 2.4 + 0.7
		var base := Vector3(cos(a), 0, sin(a)) * 0.09 * sqrt((i + 0.5) / 9.0)
		var lean := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.06, 0.14)
		var top := base + lean + Vector3(0, rng.randf_range(0.66, 0.8), 0)
		var nod := top + lean.normalized() * 0.05 - Vector3(0, 0.035, 0)
		b.sway = 1.2
		b.glow = 0.0
		b.tube([base, base + lean * 0.3 + Vector3(0, top.y * 0.5, 0), top, nod], [0.0042, 0.0034, 0.0026, 0.002], CHAR, 4, 6, Color(0.2, 0.12, 0.1), false, false)
		# the head: a drooping spike of seed, black husks round coals
		for k in 7:
			var t := k / 6.0
			var p := top.lerp(nod, 0.3) + (nod - top) * t * 1.6 + Vector3(0, -0.012 * t * t, 0)
			b.glow = 0.0
			b.leaf(p, (Vector3.UP * 0.4 + (nod - top).normalized() + Vector3(cos(k * 2.4), 0, sin(k * 2.4)) * 0.6).normalized(), Vector3.UP, 0.028, 0.01, 12, CHAR, Color(0.24, 0.12, 0.09), 1)
			b.glow = rng.randf_range(0.8, 1.4)
			b.ball(p, Vector3.ONE * (0.0045 - 0.002 * t), Color(0.9, 0.5 + 0.4 * rng.randf(), 0), 5, 3, 15)
	b.sway = 0.0
	b.glow = 1.2
	for i in 9:   # sparks in the ash at its foot
		var a := i * 0.9
		b.ball(Vector3(cos(a) * 0.13, 0.006, sin(a) * 0.13) * (0.5 + 0.5 * fposmod(i * 0.618, 1.0)), Vector3.ONE * 0.007, EMBER, 5, 3, 15)


# Cinder reeds (head high): charred canes with live cracks, long burnt leaves hanging off their joints, and on top
# a smouldering head like a bulrush's, crusted black over its fire. Short blades crowd their feet.
static func _grass_giant(b: Flora.Bag, rng: RandomNumberGenerator) -> void:
	for i in 13:
		var a := i * 2.4 + 0.2
		var base := Vector3(cos(a), 0, sin(a)) * 0.16 * sqrt((i + 0.4) / 13.0)
		var h := rng.randf_range(1.15, 1.58) * (1.0 - 0.15 * sqrt((i + 0.4) / 13.0))
		var lean := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.04, 0.16) + Vector3(rng.randf_range(-0.03, 0.03), 0, rng.randf_range(-0.03, 0.03))
		var pts := []
		var radii := []
		for k in 7:
			var t := k / 6.0
			pts.append(base + lean * t * t + Vector3(0, h * t, 0))
			radii.append(lerpf(0.011, 0.006, t))
		b.sway = 0.9
		b.glow = rng.randf_range(0.25, 0.6)
		b.tube(pts, radii, CHAR.lightened(0.04), 6, 11, CHAR, true, true)
		for k in range(1, 5):   # leaves off the joints, arching out and hanging
			var p: Vector3 = pts[k]
			var out := Vector3(cos(a + k * 2.2), 0, sin(a + k * 2.2))
			b.glow = rng.randf_range(0.5, 1.2)
			b.leaf(p, (out + Vector3.UP * rng.randf_range(0.6, 1.3)).normalized(), out, rng.randf_range(0.3, 0.5), rng.randf_range(0.02, 0.03), 12, CHAR.darkened(0.15), Color(0.22, 0.12, 0.1), 5, rng.randf_range(1.4, 2.4))
			b.ball(p, Vector3(radii[k] * 1.25, 0.006, radii[k] * 1.25), CHAR.darkened(0.2), 6, 2, 6)   # the joint
		if i % 4 != 2:   # the head: a cigar of crusted coal, a bare spike above it
			var top: Vector3 = pts[6]
			var dir := ((pts[6] as Vector3) - (pts[5] as Vector3)).normalized()
			var hl := rng.randf_range(0.1, 0.15)
			b.glow = rng.randf_range(0.8, 1.3)
			b.tube([top - dir * hl * 1.2, top - dir * hl * 1.12, top - dir * hl * 0.55, top - dir * 0.012, top], [0.006, 0.017, 0.019, 0.015, 0.006], Color(0.16, 0.1, 0.09), 8, 11, Color(0.12, 0.08, 0.07), true, false)
			b.glow = 0.0
			b.tube([top, top + dir * rng.randf_range(0.06, 0.12)], [0.0035, 0.001], CHAR, 4, 6)
	for i in 50:   # the blades at their feet
		var a := i * 2.4
		var r := 0.22 * sqrt(i / 50.0)
		var d := Vector3(cos(a), 0, sin(a))
		b.sway = 0.9
		b.glow = rng.randf_range(0.6, 1.4) if i % 3 != 2 else 0.0
		b.leaf(d * r, (Vector3.UP * rng.randf_range(1.0, 1.7) + d * rng.randf_range(0.2, 0.7)).normalized(), d, rng.randf_range(0.25, 0.5), rng.randf_range(0.016, 0.026), 12, CHAR.darkened(0.2), Color(0.2, 0.13, 0.11), 4, rng.randf_range(0.5, 1.4))


# Grave fingers: somebody's hands, come up like asparagus: bones, joints, black nails.
static func _fingers(b: Flora.Bag, rng: RandomNumberGenerator) -> void:
	for i in 10:
		var a := i * 2.4 + 0.3
		var d := Vector3(cos(a), 0, sin(a))
		var p := d * 0.17 * sqrt((i + 0.3) / 10.0)
		var h := rng.randf_range(0.17, 0.33) * (1.1 - 0.25 * i / 10.0)
		var dir := (Vector3.UP + d * rng.randf_range(0.0, 0.35)).normalized()
		var curl := rng.randf_range(0.2, 0.75)
		var r := rng.randf_range(0.014, 0.019)
		var tone := BONE.darkened(rng.randf_range(0.05, 0.3))
		var flesh := Color(0.36, 0.32, 0.27)
		for k in 3:   # three bones, each a little thinner (Dec 6: real finger bones, flora_bones.gd's phalanx)
			var len: float = h * [0.44, 0.32, 0.24][k]
			var e := p + dir * len
			FloraBones.phalanx(b, p, e, r * 0.8, flesh.lerp(tone, 0.45 + 0.25 * k) if i % 3 == 0 else tone, 7, k == 2)
			p = e + dir * r * 0.12
			dir = (dir + d.rotated(Vector3.UP, 0.4) * curl * 0.5).normalized()
			r *= 0.84
		b.spike(p - dir * 0.002, dir * h * 0.16, r * 1.0, Color(0.09, 0.07, 0.07), d * h * 0.06, 6, 6, 3)
	for i in 14:   # turned earth
		var a := i * 2.4
		b.ball(Vector3(cos(a), 0, sin(a)) * 0.19 * sqrt((i + 0.5) / 14.0) + Vector3(0, 0.004, 0), Vector3(0.034, 0.014, 0.028) * rng.randf_range(0.7, 1.2), Color(0.16, 0.11, 0.08), 6, 3, 6, Color(-1, 0, 0), Basis(Vector3.UP, a), 0.3, 1.0, 0.2)


# Barbed creeper: runners that hug the ground, all barbs, torn leaves, little coals for berries.
static func _weed(b: Flora.Bag, rng: RandomNumberGenerator) -> void:
	for i in 8:
		var a := TAU * i / 8.0 + rng.randf_range(-0.2, 0.2)
		var d := Vector3(cos(a), 0, sin(a))
		b.sway = 0.0
		b.glow = 0.0
		var pts := _bend(rng, Vector3(0, 0.01, 0), d + Vector3.UP * 1.1, rng.randf_range(0.3, 0.38), Vector3.DOWN * 1.9 + d * 0.5, 7, 0.22)
		_cane(b, rng, pts, 0.009, 0.0025, CANE, 11, 0.02, 4)
		for k in 6:
			var p: Vector3 = pts[k + 1]
			var s := d.cross(Vector3.UP) * (1.0 if k % 2 == 0 else -1.0)
			b.glow = 0.8
			b.sway = 0.25
			b.leaf(p, (s + Vector3.UP * rng.randf_range(0.2, 0.9) + d * 0.3).normalized(), Vector3.UP, rng.randf_range(0.07, 0.12), rng.randf_range(0.04, 0.065), 10, SICK.lerp(OXBLOOD, rng.randf() * 0.5), CHAR, 2, 0.6, 0.2)
		if i % 2 == 0:
			b.glow = 1.1
			b.sway = 0.0
			for k in 3:
				b.ball((pts[4] as Vector3) + Vector3(0.012 * cos(k * 2.1), 0.016, 0.012 * sin(k * 2.1)), Vector3.ONE * 0.0095, EMBER, 6, 4, 15)
	for i in 9:
		var a := i * 2.4
		b.glow = 0.9
		b.sway = 0.4
		b.leaf(Vector3(0, 0.01, 0), (Vector3(cos(a), 1.1, sin(a))).normalized(), Vector3(cos(a), 0.4, sin(a)), rng.randf_range(0.13, 0.22), 0.07, 10, SICK, CHAR, 3, 0.9, 0.3)


# ---------------------------------------------------------------- blooms

# Watchers: eyeballs on stalks, in a ruff of lids and lashes.
static func _eyes(b: Flora.Bag, rng: RandomNumberGenerator) -> void:
	for i in 7:
		var a := i * 2.4 + 0.2
		var d := Vector3(cos(a), 0, sin(a))
		var r := 0.2 * sqrt((i + 0.15) / 7.0)
		var top := d * r + Vector3(0, rng.randf_range(0.3, 0.5) - r * 0.2, 0)
		b.glow = 0.0
		b.sway = 0.5
		b.tube([d * 0.02, Vector3(top.x * 0.2, top.y * 0.4, top.z * 0.2) + d.cross(Vector3.UP) * 0.03, Vector3(top.x * 0.75, top.y * 0.8, top.z * 0.75), top], [0.011, 0.009, 0.008, 0.011], Color(0.35, 0.1, 0.11), 6, 13, Color(0.5, 0.14, 0.13))
		var look := (d * rng.randf_range(0.6, 1.4) + Vector3.UP * rng.randf_range(0.25, 0.8)).normalized()
		var u := look.cross(Vector3.UP).normalized()
		var w := u.cross(look).normalized()
		var s := rng.randf_range(0.04, 0.058)
		_eye(b, top + look * s * 0.4, look, u, w, s, [Color(0.95, 0.55, 0.05), Color(0.75, 0.08, 0.05), Color(0.55, 0.75, 0.08)][i % 3])
		b.glow = 0.0
		for k in 9:   # the ruff: ragged red petals behind it, and lashes
			var pa := TAU * k / 9.0
			var pd := u * cos(pa) + w * sin(pa)
			b.leaf(top + look * s * 0.1 + pd * s * 0.35, (pd + look * 0.35).normalized(), look, s * rng.randf_range(1.0, 1.35), s * 0.85, 3, OXBLOOD.darkened(0.35), OXBLOOD.lightened(0.1), 2, 0.8, 0.2)
			b.spike(top + look * s * 0.55 + pd * s * 0.82, (pd * 0.9 + look * 0.7) * s * 0.55, s * 0.045, Color(0.06, 0.04, 0.04), look * s * 0.2, 3, 6, 2)
	for i in 12:
		var a := i * 2.4 + 1.0
		b.glow = 0.6
		b.sway = 0.4
		b.leaf(Vector3(cos(a), 0, sin(a)) * 0.02, Vector3(cos(a), rng.randf_range(0.5, 1.3), sin(a)).normalized(), Vector3.UP, rng.randf_range(0.14, 0.23), 0.06, 10, SICK, Color(0.2, 0.06, 0.06), 3, 0.9, 0.3)


# One eyeball looking along `look`.
static func _eye(b: Flora.Bag, at: Vector3, look: Vector3, u: Vector3, w: Vector3, s: float, iris: Color) -> void:
	b.glow = 0.8
	var rows := []
	var rings := 7
	var sides := 14
	for i in rings + 1:
		var t := PI * i / rings
		var row := []
		for j in sides + 1:
			var a := TAU * j / sides
			var d := look * cos(t) + (u * cos(a) + w * sin(a)) * sin(t)
			var e := Vector2(cos(a), sin(a)) * sin(minf(t, PI * 0.5)) * 0.499
			if t > PI * 0.5:
				e = e.normalized() * 0.499
			row.append(b.put(at + d * s, d, iris, Vector2(32.0 + 0.5 + e.x, 0.5 + e.y), b.sway))
		rows.append(row)
	for i in rings:
		for j in sides:
			b.tri(rows[i][j], rows[i][j + 1], rows[i + 1][j + 1])
			b.tri(rows[i][j], rows[i + 1][j + 1], rows[i + 1][j])


# Hellfire lilies: six petals curling back, black at the foot to orange at the lip, a burning throat.
static func _lily(b: Flora.Bag, rng: RandomNumberGenerator) -> void:
	for i in 16:
		var a := i * 2.4
		b.glow = 0.5
		b.sway = 0.4
		b.leaf(Vector3(cos(a), 0, sin(a)) * 0.02, Vector3(cos(a) * 0.6, 1.0, sin(a) * 0.6).normalized(), Vector3(-cos(a), 0.4, -sin(a)), rng.randf_range(0.2, 0.32), 0.032, 12, SICK.darkened(0.1), Color(0.2, 0.1, 0.06), 4, -rng.randf_range(0.5, 1.2), 0.5, 2)
	for i in 8:
		var a := i * 2.4 + 0.7
		var d := Vector3(cos(a), 0, sin(a))
		var top := d * 0.19 * sqrt((i + 0.2) / 8.0) + Vector3(0, rng.randf_range(0.28, 0.43), 0)
		b.glow = 0.0
		b.sway = 0.5
		b.tube([d * 0.02, Vector3(top.x * 0.4, top.y * 0.6, top.z * 0.4), top], [0.0075, 0.006, 0.006], SICK, 5, 6, Color(0.24, 0.08, 0.06))
		var up := (Vector3.UP + d * rng.randf_range(0.1, 0.5)).normalized()
		var u := up.cross(Vector3.FORWARD).normalized()
		var w := up.cross(u)
		var s := rng.randf_range(0.085, 0.11)
		for k in 6:
			var pa := TAU * k / 6.0
			var pd := u * cos(pa) + w * sin(pa)
			b.glow = 0.0
			b.leaf(top + up * 0.002 * (k % 2), (up * 1.25 + pd * (0.55 + 0.15 * (k % 2))).normalized(), (up * 0.6 - pd).normalized(), s, s * 0.36, 3, Color(0.2, 0.03, 0.03), Color(1.0, 0.42, 0.06), 5, -1.75, 0.25, 2)
			b.glow = 1.2
			b.tube([top + up * s * 0.1, top + up * s * (0.65 + 0.08 * (k % 2)) + pd * s * 0.14], [0.0012, 0.0009], Color(0.95, 0.5, 0.12), 3, 15)
			b.ball(top + up * s * (0.67 + 0.08 * (k % 2)) + pd * s * 0.15, Vector3(0.0035, 0.0065, 0.0035), Color(1.0, 0.75, 0.2), 4, 3, 15)
		b.glow = 1.0
		b.ball(top + up * s * 0.3, Vector3.ONE * s * 0.1, EMBER, 7, 4, 15)


# Blood roses: near-black, wound tight, on canes that are mostly thorns; one has wept.
static func _rose(b: Flora.Bag, rng: RandomNumberGenerator) -> void:
	for i in 7:
		var a := i * 2.4 + 0.4
		var d := Vector3(cos(a), 0, sin(a))
		var top := d * 0.2 * sqrt((i + 0.1) / 7.0) + Vector3(0, rng.randf_range(0.32, 0.5), 0)
		b.glow = 0.0
		b.sway = 0.3
		var pts := [d * 0.02, Vector3(top.x * 0.3, top.y * 0.35, top.z * 0.3) + d.cross(Vector3.UP) * 0.02, Vector3(top.x * 0.7, top.y * 0.72, top.z * 0.7), top]
		_cane(b, rng, pts, 0.0085, 0.006, Color(0.14, 0.12, 0.08), 9, 0.024)
		var up := (Vector3.UP + d * rng.randf_range(0.1, 0.6)).normalized()
		_rose_head(b, rng, top, up, rng.randf_range(0.048, 0.06), [OXBLOOD, Color(0.11, 0.02, 0.035), Color(0.5, 0.03, 0.05)][i % 3])
		for k in 3:
			var la := a + k * 2.1
			var p: Vector3 = (pts[1] as Vector3).lerp(pts[2], 0.2 + 0.4 * k)
			b.sway = 0.35
			for e in 3:
				var ld := Vector3(cos(la + (e - 1) * 0.8), 0.35, sin(la + (e - 1) * 0.8)).normalized()
				b.glow = 0.35
				b.leaf(p + ld * (0.02 if e == 1 else 0.0), ld, Vector3.UP, 0.07 if e == 1 else 0.052, 0.042, 10, Color(0.1, 0.1, 0.06), Color(0.2, 0.05, 0.05), 2, 0.5, 0.2)
	b.glow = 0.0
	b.sway = 0.0
	for k in 3:   # (what it wept)
		b.ball(Vector3(0.09 + 0.03 * k, 0.004, 0.06 - 0.05 * k), Vector3(0.024, 0.003, 0.019) * (1.0 - 0.2 * k), Color(0.3, 0.0, 0.01), 8, 3, 13, Color(-1, 0, 0), Basis(), 0.4, 1.0)


# A rose's head: petals wound in a spiral, closed at the heart, turned out at the rim.
static func _rose_head(b: Flora.Bag, rng: RandomNumberGenerator, at: Vector3, up: Vector3, s: float, col: Color) -> void:
	var u := up.cross(Vector3.FORWARD).normalized()
	var w := up.cross(u)
	var n := 19
	for k in n:
		var t := float(k) / (n - 1)
		var a := k * 2.4
		var d := u * cos(a) + w * sin(a)
		var open := lerpf(0.05, 1.15, pow(t, 1.3))
		b.leaf(at + up * s * lerpf(0.3, 0.0, t) + d * s * lerpf(0.04, 0.26, t), (up * lerpf(1.0, 0.75, t) + d * open * 0.75).normalized(), (up * 0.3 - d).normalized(), s * lerpf(0.7, 1.05, t), s * lerpf(0.55, 1.15, t), 2,
				col.darkened(0.45), col.lightened(0.12 + 0.1 * rng.randf()), 4, -lerpf(-0.5, 1.15, t), 0.5, 2)
	for k in 5:
		var a := TAU * k / 5.0
		var d := u * cos(a) + w * sin(a)
		b.leaf(at - up * s * 0.05, (d + up * 0.1).normalized(), up, s * 0.75, s * 0.2, 3, Color(0.11, 0.12, 0.06), Color(0.18, 0.16, 0.08), 2, 0.6)
	b.ball(at - up * s * 0.02, Vector3(s * 0.22, s * 0.22, s * 0.22), Color(0.13, 0.14, 0.07), 7, 4, 6)


# Gnashers: fleshy traps on necks, two jaws of teeth and a tongue; one is holding a bone.
static func _snapper(b: Flora.Bag, rng: RandomNumberGenerator) -> void:
	for i in 5:
		var a := i * 2.4 + 0.5
		var d := Vector3(cos(a), 0, sin(a))
		var top := d * (0.04 + 0.18 * sqrt(i / 5.0)) + Vector3(0, [0.46, 0.34, 0.4, 0.25, 0.3][i], 0)
		b.glow = 0.0
		b.sway = 0.35
		b.tube([d * 0.03, Vector3(top.x * 0.1, top.y * 0.45, top.z * 0.1) - d * 0.05, Vector3(top.x * 0.7, top.y * 0.95, top.z * 0.7), top], [0.02, 0.015, 0.014, 0.018], Color(0.2, 0.22, 0.1), 8, 13, Color(0.34, 0.12, 0.1))
		var s: float = [0.115, 0.085, 0.1, 0.075, 0.08][i]
		var face := (d + Vector3.UP * 0.25).normalized()
		var gape: float = [0.62, 0.3, 0.75, 0.45, 0.2][i]
		_jaws(b, rng, top, face, s, gape, i == 2)
	for i in 11:
		var a := i * 2.4
		b.glow = 0.7
		b.sway = 0.35
		b.leaf(Vector3(cos(a), 0, sin(a)) * 0.03, Vector3(cos(a), rng.randf_range(0.4, 1.0), sin(a)).normalized(), Vector3.UP, rng.randf_range(0.17, 0.27), 0.085, 10, SICK, Color(0.24, 0.08, 0.06), 3, 0.9, 0.35)


# parts (the potted gnasher's, `_gnasher_parts`): the bags its JawUpper, JawLower, Head (the knob) and Tongue go into.
static func _jaws(b: Flora.Bag, rng: RandomNumberGenerator, at: Vector3, face: Vector3, s: float, gape: float, femur := false, parts := {}) -> void:
	var side := face.cross(Vector3.UP).normalized()
	var own := b
	for j: float in [1.0, -1.0]:
		b = _part(own, parts, "JawUpper" if j > 0.0 else "JawLower")
		var up := side.cross(face).normalized() * j
		var dir := face.rotated(side, gape * 0.7 * j)
		var lip := up.rotated(side, gape * 0.7 * j)
		# a lobe: a spoon of flesh, red and wet inside, warty outside, teeth along its rim
		var rows := []
		for k in 7:
			var t := k / 6.0
			var row := []
			var wide := s * 0.62 * sqrt(maxf(1.0 - pow((t - 0.42) / 0.62, 2.0), 0.0)) + 0.001
			for e in 9:
				var x := e / 4.0 - 1.0
				var deep := s * 0.42 * (1.0 - x * x) * sin(PI * clampf(t * 0.8 + 0.2, 0.0, 1.0))
				row.append([at + dir * s * 1.15 * t + side * wide * x + lip * deep, (lip * (0.4 + (1.0 - x * x)) + side * x * 0.8 + dir * (t - 0.5) * 0.8).normalized()])
			rows.append(row)
		for skin in 2:
			var ids := []
			for k in 7:
				var r2 := []
				for e in 9:
					var p: Vector3 = rows[k][e][0]
					var n: Vector3 = rows[k][e][1]
					r2.append(b.put(p - (lip * s * 0.03 if skin == 1 else Vector3.ZERO), n if skin == 0 else -n, Color(0.17, 0.19, 0.08).lerp(Color(0.34, 0.1, 0.1), k / 6.0) if skin == 0 else Color(0.62, 0.06, 0.1), Vector2(26.0 + e / 8.0 * 0.99, k / 6.0), b.sway))
				ids.append(r2)
			for k in 6:
				for e in 8:
					b.tri(ids[k][e], ids[k][e + 1], ids[k + 1][e + 1])
					b.tri(ids[k][e], ids[k + 1][e + 1], ids[k + 1][e])
		for k in 15:   # teeth round the rim
			var t := k / 14.0
			var e := 0 if t < 0.43 else (8 if t > 0.57 else 4)
			var row_i := clampi(int(1 + t / 0.43 * 5.0), 1, 6) if t < 0.43 else (clampi(int(1 + (1.0 - t) / 0.43 * 5.0), 1, 6) if t > 0.57 else 6)
			var p: Vector3 = rows[row_i][e][0]
			if t >= 0.43 and t <= 0.57:
				p = (rows[6][int(round((t - 0.43) / 0.14 * 8.0))][0] as Vector3)
			b.spike(p, (-lip + (p - at).normalized() * 0.25) * s * rng.randf_range(0.2, 0.32), s * 0.04, BONE, -dir * s * 0.05, 5, 14, 2)
	b = _part(own, parts, "Head")
	b.ball(at, Vector3.ONE * s * 0.3, Color(0.22, 0.2, 0.09), 9, 5, 13)
	if not femur:
		b = _part(own, parts, "Tongue")
		b.tube([at + face * s * 0.15, at + face * s * 0.6 + Vector3(0, -s * 0.05, 0), at + face * s * 1.05, at + face * s * 1.3 + Vector3(0, s * 0.12, 0)], [s * 0.1, s * 0.12, s * 0.08, s * 0.015], Color(0.55, 0.05, 0.12), 6, 13)
		return
	# (Ted, Dec 2: "maybe the tongue could curve around a more-properly-defined angel's femur?") A thigh bone held
	# across the mouth: a long shaft, a round head on a neck at one end, two knuckles at the other; the tongue comes
	# out under it, curls up its far side and over the top, and holds on.
	var up := side.cross(face).normalized()
	var m := at + face * s * 0.95 + up * s * 0.05
	var half := s * 1.25
	var bone_r := s * 0.085
	# (Dec 6: flora_bones.gd's real femur, the same as the hell bed's border)
	FloraBones.femur(b, Transform3D(Basis(side, up, -face), m), half * 1.72 / 0.45, BONE, 9)
	var tongue := [at + face * s * 0.15, at + face * s * 0.6 - up * s * 0.08, m - up * (bone_r + s * 0.05) + face * s * 0.02,
			m + face * (bone_r + s * 0.06), m + up * (bone_r + s * 0.06) + face * s * 0.01, m + up * (bone_r * 0.6) - face * (bone_r + s * 0.05)]
	b.tube(tongue, [s * 0.1, s * 0.12, s * 0.09, s * 0.075, s * 0.06, s * 0.025], Color(0.55, 0.05, 0.12), 7, 13)


# The bag a part goes into (the plant's own when it isn't built in parts), set to sway and glow as the plant is now.
static func _part(b: Flora.Bag, parts: Dictionary, nm: String) -> Flora.Bag:
	var p: Flora.Bag = parts.get(nm, b)
	p.sway = b.sway
	p.glow = b.glow
	return p


# Brimstone toadstools: caps the colour of a scab, their spots lit from under, gills, some like small skulls.
static func _toadstools(b: Flora.Bag, rng: RandomNumberGenerator) -> void:
	var spots := [[Vector3(0.0, 0, 0.02), 0.36, 0.125], [Vector3(0.13, 0, -0.1), 0.25, 0.095], [Vector3(-0.15, 0, -0.06), 0.28, 0.1], [Vector3(0.12, 0, 0.14), 0.18, 0.075], [Vector3(-0.1, 0, 0.16), 0.15, 0.066], [Vector3(0.2, 0, 0.04), 0.11, 0.05], [Vector3(-0.02, 0, -0.2), 0.14, 0.06]]
	for i in spots.size():
		var at: Vector3 = spots[i][0]
		var h: float = spots[i][1]
		var r: float = spots[i][2]
		var lean := Vector3(sin(i * 2.1), 0, cos(i * 1.7)) * 0.04
		b.glow = 0.0
		b.tube([at, at + Vector3(0, h * 0.4, 0) + lean * 0.3, at + Vector3(0, h * 0.8, 0) + lean], [r * 0.3, r * 0.2, r * 0.17], BONE.darkened(0.25), 8, 14, BONE)
		b.leaf(at + Vector3(0, h * 0.55, 0) + lean * 0.6, Vector3.RIGHT, Vector3.UP, 0.001, 0.001, 6, BONE)
		var top := at + Vector3(0, h * 0.74, 0) + lean
		var bas := Basis(Vector3(cos(i * 1.3), 0, sin(i * 1.3)), 0.16)
		b.ball(top, Vector3(r * 0.5, r * 0.12, r * 0.5), BONE.darkened(0.1), 10, 2, 14, Color(-1, 0, 0), bas, 0.0, 0.5)   # a torn skirt
		b.glow = 1.1
		b.ball(top, Vector3(r, h * 0.28 + 0.01, r), Color(0.2, 0.03, 0.04), 18, 7, 17, Color(0.42, 0.07, 0.05), bas, 0.46, 1.0, 0.03)
		for k in 22:   # gills
			var a := TAU * k / 22.0
			var d := bas * Vector3(cos(a), 0, sin(a))
			b.glow = 0.0
			b.leaf(top + d * r * 0.12 - Vector3(0, h * 0.015, 0), d, bas * Vector3(-sin(a), 0, cos(a)), r * 0.84, h * 0.06, 3, Color(0.5, 0.38, 0.28), Color(0.3, 0.14, 0.1), 1)
	b.glow = 0.0
	b.sway = 0.0
	for i in 12:
		var a := i * 2.4
		b.ball(Vector3(cos(a), 0, sin(a)) * 0.23 * sqrt((i + 0.5) / 12.0), Vector3(0.04, 0.012, 0.03), Color(0.1, 0.08, 0.06), 6, 2, 6, Color(-1, 0, 0), Basis(Vector3.UP, a), 0.4, 1.0)


# Oozing inkcaps (Ted, Dec 2: "1 or two other evil fungus varieties? Maybe one that oozes slime?"): tall shaggy
# bells melting at the rim into black-green slime, ropes of it dripping, a glowing puddle at their feet.
static func _ooze(b: Flora.Bag, rng: RandomNumberGenerator) -> void:
	var slime := Color(0.3, 0.75, 0.12)
	var spots := [[Vector3(0.0, 0, 0.0), 0.42, 0.07], [Vector3(0.1, 0, 0.09), 0.32, 0.056], [Vector3(-0.11, 0, 0.06), 0.36, 0.06], [Vector3(0.05, 0, -0.12), 0.26, 0.05], [Vector3(-0.07, 0, -0.1), 0.2, 0.042]]
	for i in spots.size():
		var at: Vector3 = spots[i][0]
		var h: float = spots[i][1]
		var r: float = spots[i][2]
		var lean := Vector3(sin(i * 2.3), 0, cos(i * 1.9)) * 0.03
		b.glow = 0.0
		b.sway = 0.2
		b.tube([at, at + Vector3(0, h * 0.5, 0) + lean * 0.5, at + Vector3(0, h * 0.74, 0) + lean], [r * 0.32, r * 0.24, r * 0.2], Color(0.78, 0.76, 0.7), 8, 14, Color(0.6, 0.6, 0.55))
		var top := at + Vector3(0, h * 0.68, 0) + lean
		# the bell: a tube from its crown down, flaring and melting black at the rim
		var bell := []
		var rad := []
		for k in 7:
			var t := k / 6.0
			bell.append(top + Vector3(0, h * 0.34 * (1.0 - t), 0))
			rad.append(r * (0.25 + 0.85 * sin(PI * 0.5 * pow(t, 0.7))) * (1.0 + 0.08 * t))
		b.tube(bell, rad, Color(0.62, 0.6, 0.56), 14, 13, Color(0.06, 0.08, 0.05), false, false)
		for k in 8:   # shaggy scales
			var a := TAU * k / 8.0 + i
			var d := Vector3(cos(a), 0, sin(a))
			b.leaf(top + Vector3(0, h * 0.2, 0) + d * r * 0.72, (Vector3.DOWN * 0.6 + d * 0.4).normalized(), d, r * 0.5, r * 0.35, 2, Color(0.72, 0.7, 0.64), Color(0.35, 0.33, 0.3), 1)
		for k in 5:   # slime dripping off the rim, ropes of it
			var a := TAU * k / 5.0 + i * 0.7
			var d := Vector3(cos(a), 0, sin(a)) * r * 1.05
			var len := r * rng.randf_range(1.2, 3.2)
			b.glow = 0.9
			b.sway = 0.35
			b.tube([top + d, top + d * 1.02 - Vector3(0, len * 0.5, 0), top + d - Vector3(0, len, 0)], [r * 0.07, r * 0.05, r * 0.03], slime.darkened(0.3), 5, 13, slime)
			b.ball(top + d - Vector3(0, len + r * 0.08, 0), Vector3(r * 0.09, r * 0.13, r * 0.09), slime, 6, 4, 13)
	b.glow = 0.3
	b.sway = 0.0
	for k in 4:   # puddles where it drips, not one sheet
		var a := k * 1.9 + 0.4
		b.ball(Vector3(cos(a) * 0.08, 0.002, sin(a) * 0.08), Vector3(0.05 + 0.012 * k, 0.006, 0.04 + 0.01 * k), Color(0.06, 0.12, 0.04), 12, 2, 13, Color(0.12, 0.3, 0.06), Basis(Vector3.UP, a), 0.5, 1.0, 0.08)


# Pustule puffballs: bloated purple-black globes, cracked open in places over a glowing spore-mass, warty, sagging
# on the ground, a little one budding off each.
static func _puffballs(b: Flora.Bag, rng: RandomNumberGenerator) -> void:
	var spots := [[Vector3(0.0, 0, 0.0), 0.13], [Vector3(0.15, 0, 0.08), 0.09], [Vector3(-0.13, 0, 0.1), 0.1], [Vector3(0.02, 0, -0.15), 0.08], [Vector3(-0.15, 0, -0.08), 0.06], [Vector3(0.16, 0, -0.1), 0.05]]
	for i in spots.size():
		var at: Vector3 = spots[i][0]
		var r: float = spots[i][1]
		b.glow = 0.0
		b.sway = 0.0
		var bas := Basis(Vector3.UP, i * 1.7)
		# (Ted, Dec 2: "a hair less shiny, and maybe add some light fur": kind 19, matt and downy)
		b.ball(at + Vector3(0, r * 0.82, 0), Vector3(r, r * 0.86, r), Color(0.2, 0.08, 0.2), 16, 10, 19, Color(0.32, 0.14, 0.28), bas, 0.0, 1.0, 0.05)
		for k in 9:   # warts
			var a := rng.randf() * TAU
			var y := rng.randf_range(0.1, 0.85)
			var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
			b.ball(at + Vector3(0, r * 0.82, 0) + Vector3(d.x * r, d.y * r * 0.86, d.z * r) * 0.98, Vector3.ONE * r * rng.randf_range(0.06, 0.11), Color(0.36, 0.2, 0.3), 6, 3, 14)
		# a split in its top, the glow inside, the torn lips curling back
		b.glow = 1.2
		var top := at + Vector3(0, r * 1.62, 0)
		b.ball(top - Vector3(0, r * 0.06, 0), Vector3(r * 0.42, r * 0.12, r * 0.24), Color(0.7, 1.0, 0.2), 10, 3, 15, Color(-1, 0, 0), bas, 0.5, 1.0)
		b.glow = 0.0
		for e: float in [-1.0, 1.0]:
			var side := bas * Vector3(0, 0, e)
			b.tube([top + side * r * 0.26 - bas.x * r * 0.42, top + side * r * 0.32 + Vector3(0, r * 0.06, 0), top + side * r * 0.26 + bas.x * r * 0.42], [r * 0.04, r * 0.07, r * 0.04], Color(0.28, 0.12, 0.25), 5, 13)
		b.ball(at + Vector3(r * 0.95, r * 0.22, r * 0.2), Vector3.ONE * r * 0.24, Color(0.24, 0.1, 0.22), 8, 5, 19)


# ---------------------------------------------------------------- potted ones (props)

# A cracked clay urn of hell's own earth: char with embers in its cracks, a lip, a foot, soil and ash in it.
static func _pot(b: Flora.Bag, r: float, h: float) -> void:
	# (Dec 20, Ted: weak pots and dirt. The soil was one smooth dark lid level with the lip. Now the urn has walls and a
	# rolled lip, and a heap of soil and ash lies down inside it, clods and cinders on it.)
	var FG: GDScript = load("res://scripts/flora_garden.gd")
	b.glow = 0.55
	b.sway = 0.0
	var char_col := Color(0.16, 0.1, 0.09)
	var prof := []
	for p: Array in [[0.0, 0.0], [0.0, 0.62], [0.03, 0.655], [0.06, 0.66], [0.1, 0.61], [0.2, 0.71], [0.35, 0.86], [0.52, 0.96], [0.7, 1.0], [0.8, 0.975], [0.88, 0.925], [0.905, 0.93],
			[0.925, 0.985], [0.955, 1.015], [0.985, 1.015], [1.0, 0.985], [1.0, 0.94], [0.98, 0.905], [0.9, 0.89], [0.82, 0.9]]:
		prof.append(Vector2(r * float(p[1]), h * float(p[0])))
	FG.lathe(b, Vector3.ZERO, prof, char_col, 11, 30)
	b.glow = 0.0
	var soil := Color(0.2, 0.15, 0.13)
	FG.disc(b, Vector3(0, h * 0.9, 0), r * 0.9, h * 0.07, soil, 32, 30)
	for i in 14:   # clods, ash and cinders (set by a turn, not drawn: the plants' own draws stay as they were)
		var a := i * 2.4 + 0.3
		var d := r * 0.82 * sqrt((i + 0.6) / 14.0)
		var s := r * (0.035 + 0.03 * float((i * 7) % 5) / 4.0)
		var y := h * 0.9 + h * 0.07 * (1.0 - pow(d / (r * 0.9), 2.0))
		var c: Color = [soil.lightened(0.05), Color(0.42, 0.39, 0.37), soil.darkened(0.3)][i % 3]
		b.ball(Vector3(cos(a) * d, y + s * 0.2, sin(a) * d), Vector3(s * 1.2, s * 0.7, s), c, 32, 4, 6)



static func _pot_watchers(b: Flora.Bag, rng: RandomNumberGenerator) -> void:
	_pot(b, 0.2, 0.3)
	for i in 4:
		var a := i * 2.4 + 0.6
		var d := Vector3(cos(a), 0, sin(a))
		var top := Vector3(0, 0.3, 0) + d * 0.08 * sqrt(i / 4.0 + 0.2) + Vector3(0, rng.randf_range(0.24, 0.38), 0)
		b.glow = 0.0
		b.sway = 0.5
		b.tube([Vector3(0, 0.29, 0) + d * 0.03, Vector3(top.x * 0.4, 0.29 + (top.y - 0.29) * 0.6, top.z * 0.4), top], [0.011, 0.009, 0.01], Color(0.35, 0.1, 0.11), 6, 13, Color(0.5, 0.14, 0.13))
		var look := (d * rng.randf_range(0.6, 1.2) + Vector3.UP * rng.randf_range(0.3, 0.8)).normalized()
		var u := look.cross(Vector3.UP).normalized()
		var w := u.cross(look).normalized()
		var s := rng.randf_range(0.045, 0.06)
		_eye(b, top + look * s * 0.4, look, u, w, s, [Color(0.95, 0.55, 0.05), Color(0.75, 0.08, 0.05)][i % 2])
		b.glow = 0.0
		for k in 8:
			var pa := TAU * k / 8.0
			var pd := u * cos(pa) + w * sin(pa)
			b.leaf(top + look * s * 0.1 + pd * s * 0.35, (pd + look * 0.35).normalized(), look, s * 1.2, s * 0.85, 3, OXBLOOD.darkened(0.35), OXBLOOD.lightened(0.1), 2, 0.8, 0.2)
	for i in 7:
		var a := i * 2.4
		b.glow = 0.5
		b.sway = 0.4
		b.leaf(Vector3(cos(a), 0, sin(a)) * 0.05 + Vector3(0, 0.29, 0), Vector3(cos(a), 0.9, sin(a)).normalized(), Vector3.UP, 0.17, 0.06, 10, SICK, Color(0.2, 0.06, 0.06), 3, 0.9, 0.3)


# The potted gnasher (Sara, Dec 8: "make scary noises and open and snap closed its mouth"). As a prop it is built
# in parts (`_gnasher_parts`) so prop_animator.gd's "gnash" can move them: Plant (pot, soil, leaves), Stem (turns
# about its foot in the soil), Head (the knob the jaws hinge on), JawUpper / JawLower (each turns about the hinge,
# GNASH_TOP along GNASH_FACE.cross(UP)), Tongue (shrinks back into the head from its root). Every part's mesh is
# in the plant's own space and sits at no offset, so at rest it draws (and sways) exactly as the one mesh did.
const GNASH_TOP := Vector3(0.03, 0.74, 0.02)
const GNASH_FOOT := Vector3(0, 0.3, 0)
const GNASH_S := 0.11
const GNASH_GAPE := 0.6   # (each jaw stands GNASH_GAPE * 0.7 off the face line at rest)
static var GNASH_FACE := Vector3(0.2, 0.25, 1.0).normalized()
static var _gnash_meshes := {}


static func _pot_gnasher(b: Flora.Bag, rng: RandomNumberGenerator, parts := {}) -> void:
	_pot(b, 0.23, 0.32)
	b.glow = 0.0
	b.sway = 0.3
	var top := GNASH_TOP
	var st: Flora.Bag = parts.get("Stem", b)
	st.glow = b.glow
	st.sway = b.sway
	st.tube([GNASH_FOOT, Vector3(-0.04, 0.48, 0.0), Vector3(0.05, 0.62, 0.02), top], [0.024, 0.019, 0.017, 0.02], Color(0.2, 0.22, 0.1), 8, 13, Color(0.34, 0.12, 0.1))
	_jaws(b, rng, top, GNASH_FACE, GNASH_S, GNASH_GAPE, false, parts)
	for i in 8:
		var a := i * 2.4
		b.glow = 0.6
		b.sway = 0.35
		b.leaf(Vector3(cos(a), 0, sin(a)) * 0.05 + Vector3(0, 0.3, 0), Vector3(cos(a), 0.6, sin(a)).normalized(), Vector3.UP, rng.randf_range(0.16, 0.22), 0.075, 10, SICK, Color(0.24, 0.08, 0.06), 3, 0.9, 0.35)


# The potted gnasher as its moving parts (same seed, same draws, so the same plant as the one mesh).
static func _gnasher_parts(root: Node3D) -> void:
	if _gnash_meshes.is_empty():
		var parts := {}
		for nm in ["Stem", "Head", "JawUpper", "JawLower", "Tongue"]:
			parts[nm] = Flora.Bag.new()
		var plant := Flora.Bag.new()
		_pot_gnasher(plant, _rng("evil_pot_gnasher"), parts)
		_gnash_meshes["Plant"] = plant.mesh()
		for nm in parts:
			_gnash_meshes[nm] = (parts[nm] as Flora.Bag).mesh()
	var side := GNASH_FACE.cross(Vector3.UP).normalized()
	for nm in ["Plant", "Stem", "Head", "JawUpper", "JawLower", "Tongue"]:
		var mi := MeshInstance3D.new()
		mi.name = nm
		mi.mesh = _gnash_meshes[nm]
		mi.material_override = material(0)
		root.add_child(mi)
		# (what prop_animator.gd's "gnash" turns each part about)
		match nm:
			"Stem": mi.set_meta("pivot", GNASH_FOOT)
			"Head", "JawUpper", "JawLower": mi.set_meta("pivot", GNASH_TOP)
			"Tongue": mi.set_meta("pivot", GNASH_TOP + GNASH_FACE * GNASH_S * 0.15)
		mi.set_meta("axis", side)
		mi.set_meta("face", GNASH_FACE)
		mi.set_meta("rest", GNASH_GAPE * 0.7)


# ---------------------------------------------------------------- bushes

# A small thornbush: black canes tangled into a ball, all points.
static func _bush_small(b: Flora.Bag, rng: RandomNumberGenerator) -> void:
	for i in 46:
		var a := i * 2.4
		var d := Vector3(cos(a), 0, sin(a))
		var out := sqrt((i + 0.5) / 46.0)
		b.sway = 0.15
		b.glow = 0.0
		var pts := _bend(rng, d * 0.05 * out, Vector3.UP * (1.35 - 0.45 * out) + d * out * 0.9, rng.randf_range(0.42, 0.58) * (1.0 - 0.14 * out), d * 0.15 + Vector3.DOWN * 0.55 * out, 6, 0.34)
		_cane(b, rng, pts, 0.011, 0.0025, CANE.lerp(CHAR, rng.randf()), 9, 0.042, 4)
		for k in 9:
			var p: Vector3 = pts[2 + k % 5]
			b.glow = 0.45
			b.sway = 0.3
			b.leaf(p, Vector3(rng.randf_range(-1, 1), rng.randf_range(0.0, 1.0), rng.randf_range(-1, 1)).normalized(), Vector3.UP, rng.randf_range(0.08, 0.13), 0.06, 10, Color(0.11, 0.08, 0.065), CHAR.lerp(OXBLOOD, 0.35 * rng.randf()).lerp(Color(0.2, 0.15, 0.1), 0.4), 1)
	b.squeeze(0.88)


# A bleeding-heart bush: dark torn leaves on arching canes, and along each a row of hearts, hung like washing,
# beating with light, each with its drop.
static func _bush_med(b: Flora.Bag, rng: RandomNumberGenerator) -> void:
	for i in 22:
		var a := i * 2.4
		var d := Vector3(cos(a), 0, sin(a))
		var out := sqrt((i + 0.4) / 22.0)
		b.sway = 0.2
		b.glow = 0.0
		var pts := _bend(rng, d * 0.08 * out, Vector3.UP * 1.45 + d * out * 0.6, rng.randf_range(0.84, 1.0), d * 0.55 * out + Vector3.DOWN * 1.35 * out, 8, 0.12)
		_cane(b, rng, pts, 0.014, 0.004, Color(0.18, 0.07, 0.08), 5, 0.028, 5)
		for k in range(2, 9):
			var p: Vector3 = pts[k]
			var dir: Vector3 = ((pts[k] as Vector3) - (pts[k - 1] as Vector3)).normalized()
			var s := dir.cross(Vector3.UP).normalized()
			for e: float in [-1.0, 1.0]:
				for m in 2:
					b.glow = 0.55
					b.sway = 0.4
					b.leaf(p + dir * 0.04 * m, (s * e + dir * 0.6 + Vector3.UP * rng.randf_range(0.0, 0.6)).normalized(), (Vector3.UP + d * 0.4).normalized(), rng.randf_range(0.13, 0.2), rng.randf_range(0.07, 0.1), 10, Color(0.11, 0.09, 0.06).lerp(OXBLOOD, 0.4 * rng.randf()), Color(0.24, 0.05, 0.06), 1)
			if out > 0.45 and k >= 4 and k % 2 == i % 2:
				b.sway0 = 0.2 * k / 8.0   # (the cane sways this much here: what hangs from it goes with it)
				_heart(b, p, rng.randf_range(0.045, 0.058), a + k)
				b.sway0 = 0.0
	b.squeeze(0.76)


# A heart hung from the cane on its own short stalk (Ted, Dec 2: they "don't look like they attach to the bush"): a
# ♥ with full rounded lobes, a deep cleft and a firm point, glossy and veined, a pale shine on each lobe, a little
# green calyx where the stalk joins, a drop of blood forming at the point.
static func _heart(b: Flora.Bag, at: Vector3, s: float, yaw: float) -> void:
	b.glow = 0.0
	var c := at - Vector3(0, s * 1.55, 0)
	b.sway = 0.25
	b.tube([at + Vector3(0, s * 0.15, 0), at - Vector3(0, s * 0.35, 0), c + Vector3(0, s * 0.62, 0)], [0.0045, 0.0035, 0.003], Color(0.2, 0.14, 0.08), 4, 6)
	for k in 4:   # the calyx cupping the top of the cleft
		var a := yaw + TAU * k / 4.0
		b.spike(c + Vector3(0, s * 0.62, 0), Vector3(cos(a) * 0.55, -0.6, sin(a) * 0.4) * s * 0.4, s * 0.09, Color(0.16, 0.2, 0.08), Vector3.ZERO, 3, 6, 2)
	var u := Vector3(cos(yaw), 0, sin(yaw))
	var w := u.cross(Vector3.UP)
	b.glow = 0.7
	var rows := []
	var nv := 10
	var nu := 16
	for i in nv + 1:
		var v := float(i) / nv                     # 0 the cleft .. 1 the point
		var row := []
		for j in nu + 1:
			var a := TAU * j / nu
			var cx := cos(a)
			# two round lobes on top (the outline dips at the middle), tapering to a point
			var wide := s * (1.02 * sin(PI * pow(v, 0.58)) * (1.0 - 0.3 * v) + 0.02)
			var lobe := s * 0.5 * pow(absf(cx), 0.6) * (1.0 - smoothstep(0.0, 0.45, v))
			var p := c + u * cx * wide + w * sin(a) * wide * 0.58 + Vector3(0, s * (0.55 - 1.6 * v) + lobe, 0)
			var col := Color(0.8, 0.04, 0.09).lerp(Color(0.45, 0.0, 0.05), smoothstep(0.5, 1.0, v))
			if v < 0.4 and absf(cx) > 0.55 and sin(a) > 0.3:
				col = col.lerp(Color(1.0, 0.45, 0.45), 0.35 * (1.0 - v / 0.4))   # (a shine on each lobe)
			row.append(b.put(p, (u * cx + w * sin(a) * 1.5 + Vector3.UP * (0.55 - v) * 1.3).normalized(), col, Vector2(26.0 + j / float(nu) * 0.99, v), b.sway))
		rows.append(row)
	for i in nv:
		for j in nu:
			b.tri(rows[i][j], rows[i][j + 1], rows[i + 1][j + 1])
			b.tri(rows[i][j], rows[i + 1][j + 1], rows[i + 1][j])
	b.glow = 0.3
	b.ball(c - Vector3(0, s * 1.08, 0), Vector3(s * 0.11, s * 0.2, s * 0.11), Color(0.6, 0.0, 0.03), 6, 4, 13)


# A large ember bramble: great hooped canes that arch to the ground and root again, coals for berries in bunches, a
# skull it grew through.
static func _bush_large(b: Flora.Bag, rng: RandomNumberGenerator) -> void:
	for i in 28:
		var a := i * 2.4
		var d := Vector3(cos(a), 0, sin(a))
		var out := sqrt((i + 0.5) / 28.0)
		b.sway = 0.15
		b.glow = 0.0
		var pts := _bend(rng, d * 0.16 * out, Vector3.UP * 1.6 + d * out * 0.5, rng.randf_range(1.3, 1.65) * lerpf(0.95, 1.05, out), d * 0.5 * out + Vector3.DOWN * (0.4 + 1.6 * out), 10, 0.14)
		_cane(b, rng, pts, 0.026, 0.006, CANE.lerp(CHAR, 0.6 * rng.randf()), 6, 0.065, 5)
		for k in range(3, 10):
			var p: Vector3 = pts[k]
			var dir: Vector3 = ((pts[k] as Vector3) - (pts[k - 1] as Vector3)).normalized()
			var s := dir.cross(Vector3.UP).normalized().rotated(dir, rng.randf_range(-0.8, 0.8))
			for m in 5:
				b.glow = 0.8
				b.sway = 0.35
				var e := 1.0 if m % 2 == 0 else -1.0
				b.leaf(p.lerp(pts[k - 1], m / 5.0), (s * e + dir * 0.5 + Vector3.UP * rng.randf_range(-0.1, 0.7)).normalized(), Vector3.UP, rng.randf_range(0.13, 0.21), rng.randf_range(0.075, 0.11), 10, Color(0.12, 0.07, 0.05).lerp(OXBLOOD, 0.6 * rng.randf()), Color(0.26, 0.07, 0.04), 1)
			if (k + i) % 9 == 0:
				for m in 3:
					b.sway = 0.35
					var o := Vector3(cos(m * 2.4), -0.6 - 0.3 * m, sin(m * 2.4)) * 0.03
					_coal_berry(b, rng, p + o, rng.randf_range(0.017, 0.024))
	b.squeeze(0.72)
	# the skull, low on one side, a cane through its eye
	b.glow = 0.0
	b.sway = 0.0
	var c := Vector3(0.25, 0.42, 0.5)
	var bas := Basis(Vector3.UP, 0.35) * Basis(Vector3.RIGHT, 0.2)
	# (Dec 6: the Den's own skull, flora_bones.gd, in place of the old balls and pegs; coals in its sockets)
	FloraBones.skull(b, Transform3D(bas, c), 1.35, 3)
	for e: float in [-1.0, 1.0]:
		b.glow = 1.0
		b.ball(c + bas * (Vector3(e * 0.033, 0.0, 0.056) * 1.35), Vector3.ONE * 0.011, EMBER, 6, 4, 15)
		b.glow = 0.0
	_cane(b, rng, [c + bas * Vector3(0.0, 0.14, -0.12), c + bas * Vector3(0.03, 0.06, 0.02), c + bas * Vector3(0.042, -0.02, 0.14), c + bas * Vector3(0.1, -0.2, 0.2), c + bas * Vector3(0.12, -0.4, 0.16)], 0.015, 0.008, CANE, 7, 0.04)


# An ember berry (Ted, Dec 2: "a little more fine detail"): a bramble's cluster of little drupes, each a coal with a
# dark crust cracked over its glow, a black calyx on top, a hair-thin stalk up to the cane.
static func _coal_berry(b: Flora.Bag, rng: RandomNumberGenerator, at: Vector3, r: float) -> void:
	b.glow = 0.0
	b.tube([at + Vector3(0, r * 2.6, 0), at + Vector3(0, r * 0.9, 0)], [r * 0.09, r * 0.12], Color(0.12, 0.08, 0.06), 3, 6)
	for k in 3:
		var a := TAU * k / 3.0
		b.spike(at + Vector3(0, r * 0.85, 0), Vector3(cos(a), 0.25, sin(a)) * r * 0.65, r * 0.12, Color(0.1, 0.07, 0.05), Vector3(0, -r * 0.25, 0), 3, 6, 1)
	var n := 6
	for k in n:
		var t := (k + 0.5) / n
		var y := 1.0 - 2.0 * t
		var rr := sqrt(maxf(0.0, 1.0 - y * y))
		var a := k * 2.39996
		var d := Vector3(cos(a) * rr, y * 1.15, sin(a) * rr)
		b.glow = rng.randf_range(0.6, 1.15)
		b.ball(at + d * r * 0.68, Vector3.ONE * r * 0.5, EMBER.lerp(Color(0.9, 0.08, 0.02), rng.randf() * 0.7), 4, 3, 11)
	b.glow = 0.0


# ---------------------------------------------------------------- trees

# A gnarled trunk or limb: a tube whose section is ridged and twists as it climbs. rad(a, t) multiplies the radius.
static func _gnarl(b: Flora.Bag, pts: Array, radii: Array, sides: int, ridges: int, deep: float, twist: float, col: Color, fade := 1.0) -> void:
	var m := pts.size()
	var g0 := b.glow
	var rows := []
	var side := Vector3.RIGHT
	var gone := 0.0
	for i in m:
		var tg: Vector3 = ((pts[mini(i + 1, m - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		side = (side - tg * side.dot(tg)).normalized()
		var up := tg.cross(side)
		if i > 0:
			gone += (pts[i] as Vector3).distance_to(pts[i - 1])
		var row := []
		var t := float(i) / (m - 1)
		b.glow = g0 * lerpf(1.0, fade, t)   # (Ted, Dec 2: the lines thinner and fewer out toward the tips)
		for j in sides + 1:
			var a := TAU * j / sides
			var f := 1.0 + deep * sin(a * ridges + twist * t) + deep * 0.5 * sin(a * (ridges - 2) - twist * 0.6 * t + 1.0)
			var d := side * cos(a) + up * sin(a)
			var slope := deep * ridges * cos(a * ridges + twist * t) * 0.8
			var nrm := (d - (up * cos(a) - side * sin(a)) * slope).normalized()
			row.append(b.put((pts[i] as Vector3) + d * float(radii[i]) * f, nrm, col.darkened(0.25 * (1.0 - f)), Vector2(22.0 + float(j) / sides * 0.9999, gone), 0.0))
		rows.append(row)
	for i in m - 1:
		for j in sides:
			b.tri(rows[i][j], rows[i][j + 1], rows[i + 1][j + 1])
			b.tri(rows[i][j], rows[i + 1][j + 1], rows[i + 1][j])
	b.glow = g0
	if b.solid > 0.0:
		_bones_of(b, pts, radii, deep)


# Roots gripping the ground round a trunk r thick.
static func _roots(b: Flora.Bag, rng: RandomNumberGenerator, n: int, r: float, reach: float, col: Color) -> void:
	for i in n:
		var a := TAU * i / n + rng.randf_range(-0.25, 0.25)
		var d := Vector3(cos(a), 0, sin(a))
		var s := d.cross(Vector3.UP) * rng.randf_range(-0.3, 0.3)
		var pts := [d * r * 0.45 + Vector3(0, r * 1.5, 0), d * r * 1.05 + Vector3(0, r * 0.62, 0), d * (r * 1.5 + reach * 0.25) + Vector3(0, r * 0.3, 0) + s * reach * 0.3, d * (r * 1.5 + reach * 0.6) + Vector3(0, r * 0.2, 0) + s * reach * 0.5, d * (r + reach) + Vector3(0, -0.03, 0) + s * reach]
		_gnarl(b, pts, [r * 0.6, r * 0.46, r * 0.3, r * 0.2, r * 0.05], 8, 3, 0.1, 3.0, col)


# A limb that forks: crooked, thorned, ending in a claw; torn leaves toward its ends.
static func _limb(b: Flora.Bag, rng: RandomNumberGenerator, a: Vector3, dir: Vector3, len: float, r: float, depth: int, leaves: int, pull: Vector3) -> void:
	var n := 7 if depth >= 2 else 5
	var pts := _bend(rng, a, dir, len, pull, n, 0.3)
	var radii := []
	for i in n + 1:
		radii.append(lerpf(r, r * 0.42, float(i) / n))
	b.glow = [0.3, 0.5, 0.8, 1.0][clampi(depth, 0, 3)]
	b.sway = 0.0
	_gnarl(b, pts, radii, [5, 6, 9, 11][clampi(depth, 0, 3)], 3, 0.11, 4.0, CHAR.lightened(0.04), 0.55)
	b.glow = 0.0
	if depth <= 1:
		for i in 3:
			var p: Vector3 = pts[1 + i]
			var o := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.2, 1), rng.randf_range(-1, 1)).normalized()
			b.spike(p, o * r * rng.randf_range(2.0, 3.6), r * 0.34, Color(0.16, 0.11, 0.1), Vector3.UP * r, 4, 6, 2)
	var end: Vector3 = pts[n]
	var last: Vector3 = (end - (pts[n - 1] as Vector3)).normalized()
	if depth == 0:
		b.spike(end - last * 0.01, last * len * 0.42, r * 0.44, Color(0.13, 0.09, 0.09), Vector3(rng.randf_range(-0.1, 0.1), 0.12, rng.randf_range(-0.1, 0.1)) * len, 4, 6, 3)
		for i in leaves:
			var p: Vector3 = (pts[2 + i % (n - 1)] as Vector3)
			b.glow = 0.9
			b.sway = 0.6
			b.leaf(p, Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.7, 0.5), rng.randf_range(-1, 1)).normalized(), Vector3.UP, rng.randf_range(0.18, 0.3), rng.randf_range(0.1, 0.15), 10, OXBLOOD.darkened(0.2 + 0.4 * rng.randf()), OXBLOOD.lerp(Color(0.5, 0.12, 0.04), rng.randf()), 2, 0.6, 0.3)
		return
	var kids := 3 if depth >= 2 else 2
	for k in kids:
		var t := lerpf(0.55, 1.0, float(k) / maxf(1.0, kids - 1))
		var x := t * n
		var p: Vector3 = (pts[mini(int(x), n - 1)] as Vector3).lerp(pts[mini(int(x) + 1, n)], x - int(x)) if int(x) < n else end
		var side := last.cross(Vector3.UP if absf(last.y) < 0.9 else Vector3.RIGHT).normalized().rotated(last, k * 2.2 + rng.randf_range(-0.5, 0.5))
		_limb(b, rng, p, (last * 0.75 + side * 0.85).normalized(), len * rng.randf_range(0.55, 0.72), r * lerpf(0.5, 0.42, t), depth - 1, leaves, pull * 0.8)


# The claw sapling: a thin burnt trunk wound like rope that opens into a hand, its fingers closing on a live coal.
static func _tree_small(b: Flora.Bag, rng: RandomNumberGenerator) -> void:
	b.glow = 0.75   # (Ted, Dec 2: its roots had no ember lines)
	_roots(b, rng, 6, 0.13, 0.42, CHAR)
	b.solid = 0.07
	var trunk := [Vector3(0, -0.04, 0), Vector3(0.02, 0.2, 0), Vector3(0.07, 0.6, 0.03), Vector3(-0.01, 1.05, 0.08), Vector3(-0.06, 1.45, 0.0), Vector3(0.0, 1.78, -0.02), Vector3(0.02, 1.95, 0.0)]
	b.glow = 1.0
	_gnarl(b, trunk, [0.2, 0.135, 0.105, 0.092, 0.085, 0.105, 0.13], 14, 4, 0.12, 7.0, CHAR.lightened(0.03))
	b.glow = 0.0
	var palm := Vector3(0.02, 2.02, 0.0)
	b.glow = 0.5
	b.ball(palm - Vector3(0, 0.04, 0), Vector3(0.15, 0.1, 0.15), CHAR, 12, 6, 13, CHAR.lightened(0.05))
	for i in 5:
		var a := TAU * i / 5.0 + 0.2
		var thumb := i == 4
		var d := Vector3(cos(a), 0, sin(a))
		var l: float = 0.62 if thumb else [0.86, 0.98, 1.0, 0.9][i]
		var pts := [palm + d * 0.07, palm + d * 0.3 + Vector3(0, 0.14, 0) * l, palm + d * 0.42 + Vector3(0, 0.42, 0) * l, palm + d * 0.32 + Vector3(0, 0.7, 0) * l, palm + d * 0.16 + Vector3(0, 0.84, 0) * l]
		b.glow = 0.7
		_gnarl(b, pts, [0.07, 0.056, 0.05, 0.038, 0.026], 8, 3, 0.1, 2.0, CHAR)
		b.glow = 0.0
		for k in [1, 2, 3]:
			b.ball(pts[k], Vector3.ONE * [0.0, 0.064, 0.058, 0.046][k], CHAR.lightened(0.06), 8, 5, 6)
		var end: Vector3 = pts[4]
		b.spike(end + Vector3(0, -0.01, 0), (Vector3.UP * 0.12 - d * 0.14) * l, 0.026, BONE.darkened(0.3), -d * 0.03, 6, 14, 4)
	b.glow = 1.3
	b.ball(palm + Vector3(0, 0.3, 0), Vector3(0.13, 0.145, 0.13), EMBER, 14, 9, 15, Color(1.0, 0.62, 0.16))
	# (the flames off it are the shared flame, flame_fx.gd, added in make_tree in the look's own colours: Dec 14,
	# they were six flat leaf cards)
	for i in 5:   # side shoots
		var t := 0.35 + 0.28 * i
		var a := i * 2.4
		_limb(b, rng, Vector3(0.02, t, 0.03), Vector3(cos(a), 0.5, sin(a)), 0.34, 0.026, 0, 5, Vector3.UP * 0.4)


# The weeping cinder: a split black trunk, its limbs hooped over, curtains of burnt leaf hanging from them to the
# ground, an ember at the end of every strand.
static func _tree_med(b: Flora.Bag, rng: RandomNumberGenerator) -> void:
	b.glow = 0.3
	_roots(b, rng, 8, 0.27, 0.8, CHAR)
	b.solid = 0.1
	b.glow = 1.0
	var top := Vector3(0.12, 2.5, 0.05)
	_gnarl(b, [Vector3(0, -0.05, 0), Vector3(0.03, 0.3, 0), Vector3(-0.06, 0.9, 0.04), Vector3(0.02, 1.6, 0.1), Vector3(0.12, 2.1, 0.06), top, Vector3(0.14, 2.75, 0.05)], [0.46, 0.33, 0.27, 0.25, 0.25, 0.28, 0.12], 18, 5, 0.13, 6.0, CHAR.lightened(0.03))
	# a hollow in it, lit
	_hollow(b, Vector3(-0.03, 1.15, 0.06), 0.27, 0.16, 0.3)
	for i in 13:
		var a := i * 2.4
		var d := Vector3(cos(a), 0, sin(a))
		var up := lerpf(1.8, 6.5, fposmod(i * 0.618, 1.0))
		var len := lerpf(3.4, 4.4, fposmod(i * 0.618, 1.0))
		var pts := _bend(rng, top + d * 0.1 + Vector3(0, -0.4 + 0.05 * i, 0), Vector3.UP * up + d, len, d * 1.1 + Vector3.DOWN * 3.3, 9, 0.22)
		var radii := []
		for k in 10:
			radii.append(lerpf(0.13, 0.014, pow(k / 9.0, 0.7)))
		b.glow = 0.8
		b.sway = 0.0
		_gnarl(b, pts, radii, 8, 3, 0.12, 4.0, CHAR.lightened(0.03))
		for k in range(3, 10):
			for s in 2:
				var p: Vector3 = (pts[k] as Vector3).lerp(pts[k - 1], s * 0.5)
				_strand(b, rng, p + Vector3(rng.randf_range(-0.03, 0.03), 0, rng.randf_range(-0.03, 0.03)), clampf(p.y - rng.randf_range(0.25, 1.3), 0.4, 2.3))


static func _strand(b: Flora.Bag, rng: RandomNumberGenerator, at: Vector3, len: float) -> void:
	var pts := []
	var lean := Vector3(rng.randf_range(-0.08, 0.08), 0, rng.randf_range(-0.08, 0.08))
	for i in 5:
		var t := i / 4.0
		pts.append(at + Vector3(0, -len * t, 0) + lean * sin(t * 2.4) * len)
	b.glow = 0.0
	b.sway = 2.2
	b.tube(pts, [0.006, 0.005, 0.0045, 0.0035, 0.002], Color(0.14, 0.08, 0.07), 3, 6)
	var n := int(len / 0.11)
	for i in n:
		var t := (i + 1.0) / (n + 0.5)
		var x := t * 4.0
		var p: Vector3 = (pts[mini(int(x), 3)] as Vector3).lerp(pts[mini(int(x), 3) + 1], x - mini(int(x), 3))
		var a := i * 2.4
		b.glow = 0.85
		b.sway = 2.2 * t
		b.leaf(p, Vector3(cos(a) * 0.7, -0.9, sin(a) * 0.7).normalized(), Vector3(cos(a), 0.5, sin(a)), 0.19, 0.07, 10, CHAR.lerp(OXBLOOD, 0.75 * rng.randf()), Color(0.3, 0.08, 0.04), 1)
	b.glow = 1.1
	b.sway = 2.2
	b.ball(pts[4], Vector3(0.012, 0.018, 0.012), EMBER, 5, 3, 15)


# A lit hollow in a trunk: an upright slit of fire with a lip of bark round it, facing +z.
static func _hollow(b: Flora.Bag, c: Vector3, r: float, hw: float, hh: float) -> void:
	var glow0 := b.glow
	var mid := c + Vector3(0, 0, r * 0.97)
	var ring := []
	var n := 16
	for i in n:
		var a := TAU * i / n
		var x := sin(a) * hw * (1.0 + 0.15 * sin(i * 2.3))
		var y := cos(a) * hh
		ring.append(c + Vector3(x, y, sqrt(maxf(r * r - x * x, 0.0)) * 1.06))
	b.glow = 0.9
	var m := b.put(mid, Vector3.BACK, Color(1.0, 0.5, 0.1), Vector2(30.5, 0.5))
	var ids := []
	for p: Vector3 in ring:
		ids.append(b.put(p, Vector3.BACK, Color(0.75, 0.1, 0.02), Vector2(30.5, 0.5)))
	for i in n:
		b.tri(m, ids[i], ids[(i + 1) % n])
	b.glow = 0.4
	var lip := ring.duplicate()
	lip.append(ring[0])
	lip.append(ring[1])
	var rad := []
	for i in lip.size():
		rad.append(0.035 + 0.012 * sin(i * 1.9))
	b.tube(lip, rad, CHAR.lightened(0.02), 7, 11, Color(-1, 0, 0), true, false)
	b.glow = glow0


# The hellwood: a huge twisted trunk with a face burnt into it, howling, horns of branch over its brow, limbs like
# arms, and the last red leaves on them.
static func _tree_large(b: Flora.Bag, rng: RandomNumberGenerator) -> void:
	b.glow = 0.6
	_roots(b, rng, 11, 0.62, 1.9, CHAR)
	b.solid = 0.14   # (what's at least this thick is solid: make_tree)
	b.glow = 1.0
	var pts := [Vector3(0, -0.1, 0), Vector3(0, 0.35, 0), Vector3(0.02, 0.95, 0.02), Vector3(0.0, 1.6, 0.06), Vector3(-0.03, 2.3, 0.06), Vector3(0.02, 3.0, 0.0), Vector3(0.1, 3.7, -0.06), Vector3(0.05, 4.4, -0.1), Vector3(0.0, 5.0, 0.0)]
	var radii := [1.12, 0.86, 0.74, 0.7, 0.71, 0.66, 0.56, 0.5, 0.3]
	_gnarl(b, pts, radii, 30, 6, 0.1, 3.4, CHAR.lightened(0.03))
	_face(b, rng)
	# limbs: two great arms reaching, then the crown
	_limb(b, rng, Vector3(0.45, 3.1, 0.15), Vector3(1.0, 0.25, 0.35), 2.5, 0.27, 2, 10, Vector3.UP * 0.8)
	_limb(b, rng, Vector3(-0.45, 3.3, 0.1), Vector3(-1.0, 0.3, 0.25), 2.4, 0.26, 2, 10, Vector3.UP * 0.8)
	for i in 8:
		var a := i * 2.4 + 0.6
		var up := lerpf(0.5, 2.0, fposmod(i * 0.618, 1.0))
		_limb(b, rng, Vector3(0.05, 3.9 + 0.13 * i, -0.05), Vector3(cos(a), up, sin(a)), lerpf(1.7, 2.3, fposmod(i * 0.37, 1.0)), lerpf(0.26, 0.17, i / 7.0), 2, 12, Vector3.UP * 0.4)
	# the horns over its brow
	for e: float in [-1.0, 1.0]:
		b.glow = 0.5
		_gnarl(b, [Vector3(e * 0.3, 2.95, 0.5), Vector3(e * 0.55, 3.25, 0.78), Vector3(e * 0.88, 3.65, 0.85), Vector3(e * 1.0, 4.15, 0.72), Vector3(e * 0.9, 4.6, 0.55), Vector3(e * 0.72, 4.95, 0.5)], [0.19, 0.16, 0.125, 0.09, 0.05, 0.008], 10, 4, 0.09, 9.0, CHAR.lerp(BONE, 0.14))


# The face on the hellwood's trunk, looking out along +z: slanted eyes, a nose hole, a mouth torn open with splinters
# for teeth; fire behind all of it.
static func _face(b: Flora.Bag, rng: RandomNumberGenerator) -> void:
	var R := 0.725
	var on := func(x: float, y: float, lift := 0.0) -> Vector3:
		var rr: float = R + 0.05 * sin(y * 2.0) + lift
		return Vector3(sin(x / R) * rr, y, cos(x / R) * rr + 0.06)
	var patch := func(outline: Array, hot: Color, rim: Color, lift: float) -> void:
		var c := Vector2.ZERO
		for p: Vector2 in outline:
			c += p / outline.size()
		b.glow = 0.95
		var m := b.put(on.call(c.x, c.y, lift - 0.03), Vector3.BACK, hot, Vector2(30.5, 0.5))
		var ids := []
		var mids := []
		for p: Vector2 in outline:
			var h := p.lerp(c, 0.45)
			mids.append(b.put(on.call(h.x, h.y, lift - 0.015), Vector3.BACK, hot.lerp(rim, 0.35), Vector2(30.5, 0.5)))
			ids.append(b.put(on.call(p.x, p.y, lift), Vector3.BACK, rim, Vector2(30.5, 0.5)))
		for i in outline.size():
			var j := (i + 1) % outline.size()
			b.tri(m, mids[i], mids[j])
			b.tri(mids[i], ids[i], ids[j])
			b.tri(mids[i], ids[j], mids[j])
		var ring := []
		for p: Vector2 in outline:
			ring.append(on.call(p.x, p.y, lift + 0.005))
		ring.append(ring[0])
		ring.append(ring[1])
		var rad := []
		for i in ring.size():
			rad.append(0.05 + 0.016 * sin(i * 2.7))
		b.glow = 0.35
		b.tube(ring, rad, CHAR.lightened(0.02), 7, 11, Color(-1, 0, 0), true, false)
	var hot := Color(1.0, 0.62, 0.14)
	var rim := Color(0.7, 0.08, 0.02)
	for e: float in [-1.0, 1.0]:
		patch.call([Vector2(e * 0.08, 2.24), Vector2(e * 0.2, 2.38), Vector2(e * 0.36, 2.54), Vector2(e * 0.54, 2.66), Vector2(e * 0.54, 2.38), Vector2(e * 0.4, 2.2), Vector2(e * 0.22, 2.14)], hot, rim, 0.06)
		# a brow, heavy over it
		b.glow = 0.4
		b.tube([on.call(e * 0.02, 2.4, 0.08), on.call(e * 0.2, 2.55, 0.15), on.call(e * 0.42, 2.78, 0.14), on.call(e * 0.62, 2.92, 0.05)], [0.06, 0.1, 0.095, 0.04], CHAR.lightened(0.03), 8, 11, Color(-1, 0, 0), true)
		# cheekbones
		b.tube([on.call(e * 0.2, 2.04, 0.04), on.call(e * 0.42, 1.96, 0.1), on.call(e * 0.58, 2.12, 0.04)], [0.04, 0.07, 0.03], CHAR.lightened(0.02), 7, 11, Color(-1, 0, 0), true)
	patch.call([Vector2(0.0, 2.16), Vector2(0.07, 1.98), Vector2(0.03, 1.94), Vector2(0.0, 1.97), Vector2(-0.03, 1.94), Vector2(-0.07, 1.98)], hot, rim, 0.06)
	var mouth := [Vector2(-0.44, 1.72), Vector2(-0.28, 1.8), Vector2(-0.1, 1.76), Vector2(0.1, 1.77), Vector2(0.28, 1.8), Vector2(0.45, 1.73), Vector2(0.4, 1.42), Vector2(0.28, 1.14), Vector2(0.1, 0.98), Vector2(-0.1, 0.98), Vector2(-0.28, 1.13), Vector2(-0.4, 1.4)]
	patch.call(mouth, hot, rim, 0.06)
	for k in 8:
		var t := k / 7.0
		var up := Vector2(lerpf(-0.36, 0.36, t), 1.8 - 0.03 * absf(t - 0.5))
		b.glow = 0.0
		b.spike(on.call(up.x, up.y, 0.06), Vector3(0.01, -rng.randf_range(0.2, 0.36), 0.0), 0.05, Color(0.3, 0.22, 0.17), Vector3(0, 0, 0.02), 5, 14, 3)
		if k < 7:
			var lo := Vector2(lerpf(-0.27, 0.27, (k + 0.5) / 7.0), 1.0 + 0.13 * pow(absf(k - 3) / 3.0, 2.0))
			b.spike(on.call(lo.x, lo.y, 0.06), Vector3(0.0, rng.randf_range(0.14, 0.26), 0.0), 0.045, Color(0.3, 0.22, 0.17), Vector3(0, 0, 0.02), 5, 14, 3)
