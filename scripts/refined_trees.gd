# Trees, refined (Ted's wife, Nov 27: "all trees"). Same sizes and footprints as the KayKit ones they replace
# (refined_models.gd explains how they're used):
#   - conifers (the graveyard's golden, rust and green pines; the medieval pine and its clusters): a barked trunk
#     and tiers of drooping boughs, each bough a tapering, sagging plane with needle cards over it;
#   - broadleaf trees (the medieval round tree and its clusters): a forked trunk and a crown of leafy clumps;
#   - dead trees: gnarled, forking bare limbs of silvered wood; the decorated one has a lantern and skulls hung on it;
#   - stumps: a sawn top showing the growth rings, bark round the side, roots, chips about (singles and clearings).
#   (trunks, ends, roots and bark: refined_timber.gd)
# Everything is seeded per model, so every copy (and every screen) grows the same tree. Leaf counts are kept
# moderate: these are placed in forests.
extends RefCounted

const CP = preload("res://scripts/classic_props.gd")
const RM = preload("res://scripts/refined_models.gd")
const Timber = preload("res://scripts/refined_timber.gd")

const BUILDERS := {
	"halloween/tree_dead_large": "_dead", "halloween/tree_dead_large_decorated": "_dead", "halloween/tree_dead_medium": "_dead",
	"halloween/tree_dead_small": "_dead",
	"halloween/tree_pine_orange_large": "_pine", "halloween/tree_pine_orange_medium": "_pine", "halloween/tree_pine_orange_small": "_pine",
	"halloween/tree_pine_yellow_large": "_pine", "halloween/tree_pine_yellow_medium": "_pine", "halloween/tree_pine_yellow_small": "_pine",
	"halloween/tree_pine_green_large": "_pine", "halloween/tree_pine_green_medium": "_pine", "halloween/tree_pine_green_small": "_pine",
	"medieval/tree_single_A": "_pine", "medieval/tree_single_B": "_broadleaf", "medieval/tree_single_A_cut": "_stump",
	"medieval/tree_single_B_cut": "_stump", "medieval/trees_A_large": "_grove", "medieval/trees_A_medium": "_grove",
	"medieval/trees_A_small": "_grove", "medieval/trees_B_large": "_grove", "medieval/trees_B_medium": "_grove",
	"medieval/trees_B_small": "_grove", "medieval/trees_A_cut": "_clearing", "medieval/trees_B_cut": "_clearing",
}

const NEEDLES := {
	"green": [Color(0.1, 0.28, 0.12), Color(0.14, 0.34, 0.14), Color(0.08, 0.22, 0.1)],
	"yellow": [Color(0.85, 0.6, 0.15), Color(0.95, 0.72, 0.25), Color(0.7, 0.48, 0.1)],
	"orange": [Color(0.78, 0.32, 0.08), Color(0.88, 0.45, 0.12), Color(0.6, 0.22, 0.06)],
	"arbor": [Color(0.16, 0.4, 0.14), Color(0.22, 0.48, 0.18), Color(0.12, 0.32, 0.12)],
}
const BARK := Color(0.33, 0.24, 0.17)


static func _size(id: String) -> Vector3:
	var Models = load("res://scripts/models.gd")
	return Models.size(id)


static func _palette(id: String) -> String:
	if "yellow" in id:
		return "yellow"
	if "orange" in id:
		return "orange"
	return "green"


# A bark-covered tube (furrowed: darker in the cracks).
static func _bark(st: SurfaceTool, pts: Array, radii: Array, col: Color, sides := 8) -> void:
	CP._tube(st, pts, radii, col, sides)


# ---------------------------------------------------------------- conifers

# One conifer of height h and spread w at `at`, into the trunk and bough surfaces; its needle spots go in `spots`.
# After Sara's pine and fir pictures (Nov 28: "their texture still isn't quite right. Also, needles should extend
# all the way to the top of the tree - you left a bald spot and then a cone at the tippy top"). It was six tiers
# of flat boughs with bare trunk showing between them and above them, and a cone on a stick. Now it is skirts:
# ring on ring of drooping, pointed lobes, each ring hanging over the one below and a little narrower, closing
# to a point at the very top, so the tree is green from its lowest boughs to its tip; a sprig hangs off the end
# of every lobe. (`full`: false for the trees of a grove, which get fewer rings and lobes.)
static func _conifer(trunk: SurfaceTool, boughs: SurfaceTool, at: Vector3, h: float, w: float, pal: String, seed: int, spots: Array, full := true) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var cols: Array = NEEDLES[pal]
	var base_r := w * 0.06
	_bark(trunk, [at, at + Vector3(0, h * 0.5, 0), at + Vector3(0, h * 0.88, 0)], [base_r * 1.3, base_r * 0.7, base_r * 0.2], BARK, 8)
	for k in 4:   # root flare
		var a := TAU * k / 4.0 + rng.randf()
		_bark(trunk, [at + Vector3(0, base_r * 1.5, 0), at + Vector3(cos(a), 0, sin(a)) * base_r * 2.6 + Vector3(0, -0.02, 0)], [base_r * 0.5, base_r * 0.15], BARK.darkened(0.1), 5)
	var tiers := clampi(int(h * (2.2 if full else 1.4)), 6 if full else 5, 12 if full else 8)
	for t in tiers:
		var f := float(t) / float(tiers - 1)   # 0 the lowest skirt .. 1 the top one
		var hang := at.y + lerpf(h * 0.3, h * 0.985, f)          # where this skirt hangs from
		var reach := w * 0.5 * lerpf(1.0, 0.1, pow(f, 0.85))
		var drop := lerpf(h * 0.2, h * 0.085, f)
		var lobes := maxi(5, int(lerpf(13.0 if full else 9.0, 6.0, f)))
		var spin := rng.randf() * TAU
		var neck := reach * 0.1
		for b in lobes:
			var a0 := spin + TAU * b / lobes
			var a1 := spin + TAU * (b + 1) / lobes
			var am := (a0 + a1) * 0.5
			var d0 := Vector3(cos(a0), 0, sin(a0))
			var d1 := Vector3(cos(a1), 0, sin(a1))
			var dm := Vector3(cos(am), 0, sin(am))
			var k := rng.randf_range(0.86, 1.1)
			var c := Vector3(at.x, 0, at.z)
			var top0 := c + d0 * neck + Vector3.UP * hang
			var top1 := c + d1 * neck + Vector3.UP * hang
			var sh0 := c + d0 * reach * 0.6 + Vector3.UP * (hang - drop * 0.42)
			var sh1 := c + d1 * reach * 0.6 + Vector3.UP * (hang - drop * 0.42)
			var shm := c + dm * reach * 0.68 + Vector3.UP * (hang - drop * 0.36)     # (the lobe's ridge stands a little proud)
			var e0 := c + d0 * reach * 0.76 + Vector3.UP * (hang - drop * 0.8)
			var e1 := c + d1 * reach * 0.76 + Vector3.UP * (hang - drop * 0.8)
			var tip := c + dm * reach * k + Vector3.UP * (hang - drop * k * 1.05)
			var col: Color = cols[b % cols.size()].darkened(0.14 * (1.0 - f))
			var out := dm + Vector3.UP * 0.7
			CP._tri(boughs, top0, shm, sh0, col.darkened(0.22), out)
			CP._tri(boughs, top0, top1, shm, col.darkened(0.22), out)
			CP._tri(boughs, top1, sh1, shm, col.darkened(0.22), out)
			CP._tri(boughs, sh0, shm, e0, col.darkened(0.06), out)
			CP._tri(boughs, shm, sh1, e1, col.darkened(0.06), out)
			CP._tri(boughs, e0, shm, tip, col.lightened(0.08), out)
			CP._tri(boughs, shm, e1, tip, col.lightened(0.08), out)
			# (where a sprig hangs, and which way: out and down off the end of the lobe)
			spots.append([tip.lerp(shm, 0.25), reach * 0.16 + 0.04, (dm * 0.75 + Vector3.DOWN * 0.65).normalized()])
	# the very tip: a little green point, no bare leader
	CP._lathe(boughs, [[w * 0.045, h * 0.94], [w * 0.03, h * 0.99], [0.0, h * 1.03]], 6, func(_i, _a): return (cols[0] as Color).lightened(0.05), at)


static func _pine(root: Node3D, id: String) -> void:
	var s := _size(id)
	var pal := _palette(id) if id.begins_with("halloween") else "green"
	var parts := RM._cached("t_" + id, func() -> Array:
		var trunk := CP._begin()
		var boughs := CP._begin()
		var spots := []
		_conifer(trunk, boughs, Vector3.ZERO, s.y, minf(s.x, s.z) * 1.05, pal, hash(id) % 1000, spots)
		return [CP._end(trunk, true), CP._end(boughs, false), spots])
	RM._put(root, parts[0], CP._vmat("wood", 0.95))
	RM._put(root, parts[1], CP._vmat("plant", 0.85, -1.0, true))
	CP._foliage(root, "needles_" + id, parts[2], parts[2].size() * 2, 0.16 + s.y * 0.035, NEEDLES[pal], hash(id) % 997, "sprig")
	_no_collide_foliage(root)


# ---------------------------------------------------------------- broadleaf

static func _broadleaf_tree(trunk: SurfaceTool, at: Vector3, h: float, w: float, seed: int, spots: Array, clumps := 16) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var r := w * 0.05
	var fork := at + Vector3(rng.randf_range(-0.1, 0.1), h * 0.28, rng.randf_range(-0.1, 0.1))
	_bark(trunk, [at, at.lerp(fork, 0.5) + Vector3(0.03, 0, 0), fork], [r * 1.4, r, r * 0.85], BARK, 8)
	for k in 3:
		var a := TAU * k / 3.0 + rng.randf()
		var tip := fork + Vector3(cos(a) * w * 0.22, h * rng.randf_range(0.25, 0.35), sin(a) * w * 0.22)
		_bark(trunk, [fork, fork.lerp(tip, 0.5) + Vector3.UP * 0.1, tip], [r * 0.7, r * 0.5, r * 0.25], BARK, 6)
	var ctr := at + Vector3(0, h * 0.6, 0)
	var fatter := sqrt(16.0 / clumps)   # (fewer clumps: each a bit bigger, so the crown is as full)
	for k in clumps:
		var y := 1.0 - 2.0 * (k + 0.5) / float(clumps)
		var ring := sqrt(maxf(0.0, 1.0 - y * y))
		var a := k * 2.39996
		spots.append([ctr + Vector3(cos(a) * ring * w * 0.36, y * h * 0.3, sin(a) * ring * w * 0.36), w * rng.randf_range(0.19, 0.25) * fatter])


# The leafy mass inside a crown: the clumps a little smaller than the spots the shoots are rooted on, so the
# shoots stand clear of it and it reads as the shade inside the tree, not as balls (Nov 28).
static func _shrunk(spots: Array) -> Array:
	var out := []
	for sp in spots:
		out.append([sp[0], float(sp[1]) * 0.8])
	return out


static func _broadleaf(root: Node3D, id: String) -> void:
	var s := _size(id)
	var parts := RM._cached("t_" + id, func() -> Array:
		var trunk := CP._begin()
		var spots := []
		_broadleaf_tree(trunk, Vector3.ZERO, s.y, minf(s.x, s.z), 77, spots)
		return [CP._end(trunk, true), spots, CP._clumps(_shrunk(spots), Color(0.13, 0.3, 0.1), 9, 10, 5)])
	RM._put(root, parts[0], CP._vmat("wood", 0.95))
	RM._put(root, parts[2], CP.clump_mat(1.0, true), false)
	CP._foliage(root, "leaves_" + id, parts[1], parts[1].size() * 75, 0.5, [Color(0.17, 0.38, 0.12), Color(0.22, 0.45, 0.15), Color(0.13, 0.3, 0.09)], 33, "spray")
	_no_collide_foliage(root)


# A grove: a patch of conifers (A) or round broadleaf trees (B), spaced out over the footprint, tallest in the middle.
# Up to 27 trees in one piece, and maps plant these by the dozen, so each tree is built lighter than a tree that
# stands alone: fewer, bigger clumps with coarse leafy masses under the leaves, boughs without undersides, and
# fewer, bigger needle cards. (Nov 27 audit: a grove was 33,000 to 74,000 triangles, more than anything else in
# the game; now about 20,000.)
static func _grove(root: Node3D, id: String) -> void:
	var s := _size(id)
	var conifers := id.begins_with("medieval/trees_A")
	var parts := RM._cached("t_" + id, func() -> Array:
		var trunk := CP._begin()
		var boughs := CP._begin()
		var spots := []
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(id)
		var count := int(s.x * s.z / (4.2 if conifers else 6.0))
		var placed := []
		for k in count * 4:
			if placed.size() >= count:
				break
			var p := Vector3(rng.randf_range(-0.42, 0.42) * s.x, 0, rng.randf_range(-0.42, 0.42) * s.z)
			var clear := true
			for q in placed:
				if (q as Vector3).distance_to(p) < (1.3 if conifers else 1.9):
					clear = false
			if not clear:
				continue
			placed.append(p)
			var centre := 1.0 - 0.45 * Vector2(p.x / s.x, p.z / s.z).length() * 2.0
			var h := s.y * clampf(centre, 0.55, 1.0) * rng.randf_range(0.85, 1.0)
			if conifers:
				_conifer(trunk, boughs, p, h, h * 0.42, "green", rng.randi() % 1000, spots, false)
			else:
				_broadleaf_tree(trunk, p, h, h * 0.55, rng.randi() % 1000, spots, 10)
		var cl: ArrayMesh = null if conifers else CP._clumps(_shrunk(spots), Color(0.13, 0.3, 0.1), 9, 8, 4)
		return [CP._end(trunk, true), CP._end(boughs, false), spots, cl])
	RM._put(root, parts[0], CP._vmat("wood", 0.95))
	if conifers:
		RM._put(root, parts[1], CP._vmat("plant", 0.85, -1.0, true))
		CP._foliage(root, "needles_" + id, parts[2], parts[2].size(), 0.34, NEEDLES["green"], hash(id) % 997, "sprig")
	else:
		RM._put(root, parts[3], CP.clump_mat(1.0, true), false)
		CP._foliage(root, "leaves_" + id, parts[2], parts[2].size() * 26, 0.55, [Color(0.17, 0.38, 0.12), Color(0.22, 0.45, 0.15), Color(0.13, 0.3, 0.09)], hash(id) % 991, "spray")
	_no_collide_foliage(root)


# ---------------------------------------------------------------- dead trees and stumps
# (Ted, Dec 6: "rings garbage, roots sad, flat texture; dead trees look geometric". All of it is refined_timber.gd's
# now: a photographed bark, real end grain on every cut, buttressed feet and surface roots, and dead limbs that curve
# and taper to a point instead of six-sided sticks with boxes of lichen on them.)

const DEAD_WOOD := Color(0.5, 0.47, 0.42, 0.5)
const LIVE_BARK := Color(0.42, 0.33, 0.25, 1.0)
const END_GRAIN := Color(0.8, 0.64, 0.44)

# A list of names for Creative's Look menu that suits trees (the looks themselves are the grime overlay's):
# editor.gd _fill_looks shows Models.LOOK_NAMES for every model; for these ids it could show this instead.
const LOOK_NAMES := ["Natural", "Fresh", "Mossy", "Burnt", "Dry", "Shadowy", "Frosted", "Bloodstained"]


# A dead limb from `base` along `dir`: a curve that wanders and droops a little, tapering to a point, forking.
static func _branch(st: SurfaceTool, rng: RandomNumberGenerator, base: Vector3, dir: Vector3, len: float, r: float, depth: int, tips: Array) -> void:
	var pts := [base]
	var radii := [r]
	var p := base
	var d := dir
	var bend := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.3, 0.6), rng.randf_range(-1, 1)).normalized()
	for k in 6:
		d = (d + bend * 0.14 + Vector3(rng.randf_range(-0.12, 0.12), rng.randf_range(-0.05, 0.1), rng.randf_range(-0.12, 0.12))).normalized()
		p += d * len / 6.0
		pts.append(p)
		radii.append(maxf(r * (1.0 - 0.15 * (k + 1)), r * 0.08 if depth > 0 else 0.004))
	Timber.trunk(st, pts, radii, DEAD_WOOD, rng.randf() * 50.0, 7 if r > 0.04 else 5, 0.0, 1, 0.1)
	tips.append(p)
	if depth > 0:
		for s: float in [-1.0, 1.0]:
			var side := d.cross(Vector3.UP).normalized() * s
			var at_i := rng.randi_range(2, 4)
			var at: Vector3 = pts[at_i]
			_branch(st, rng, at - d * 0.02, (d + side * rng.randf_range(0.5, 1.0) + Vector3.UP * rng.randf_range(0.0, 0.35)).normalized(), len * rng.randf_range(0.5, 0.68), float(radii[at_i]) * 0.72, depth - 1, tips)


static func _dead(root: Node3D, id: String) -> void:
	var s := _size(id)
	var parts := RM._cached("t_" + id, func() -> Array:
		var st := CP._begin()
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(id)
		var h := s.y * 0.92
		var r := 0.12 if "large" in id else (0.09 if "medium" in id else 0.07)
		var tips := []
		# the trunk leans and twists as it climbs, then splits
		var lean := Vector3(rng.randf_range(-0.15, 0.15), 1.0, rng.randf_range(-0.1, 0.1)).normalized()
		var top := lean * h * 0.55
		var pts := []
		var radii := []
		for k in 7:
			var f := k / 6.0
			pts.append(lean * h * 0.55 * f + Vector3(0.05 * sin(f * 3.0), 0, 0.03 * sin(f * 5.0 + 1.0)))
			radii.append(r * lerpf(1.45, 0.82, f))
		Timber.trunk(st, pts, radii, DEAD_WOOD, 3.0, 10, 0.6, 4, 0.1)
		Timber.roots(st, Vector3.ZERO, r * 1.3, 5.0, 5, DEAD_WOOD, 1.8)
		top = pts[6]
		_branch(st, rng, top - lean * 0.05, (lean + Vector3(0.5, 0.3, 0)).normalized(), h * 0.5, r * 0.78, 2 if "small" in id else 3, tips)
		_branch(st, rng, top - lean * 0.05, (lean + Vector3(-0.6, 0.4, 0.1)).normalized(), h * 0.45, r * 0.68, 1 if "small" in id else 2, tips)
		# a snapped-off limb low on the trunk, its broken end showing the grain
		var stub_at: Vector3 = pts[2]
		var sd := Vector3(0.3, 0.55, 0.8).normalized()
		var rim := Timber.trunk(st, [stub_at, stub_at + sd * r * 2.2], [r * 0.45, r * 0.38], DEAD_WOOD, 9.0, 7, 0.0, 1, 0.1)
		Timber.cap(st, stub_at + sd * r * 2.2, sd, rim, END_GRAIN.darkened(0.25), 4.0)
		var deco := CP._begin()
		var dark := CP._begin()
		if id.ends_with("decorated"):
			var G = load("res://scripts/refined_graveyard.gd")
			var hang: Vector3 = tips[0] if not tips.is_empty() else top
			CP._tube(deco, [hang, hang + Vector3(0, -0.3, 0)], [0.008, 0.008], Color(0.12, 0.12, 0.13), 6)
			# (the lantern itself: lanterns.gd, added below)
			if tips.size() > 2:
				var t2: Vector3 = tips[2]
				CP._tube(deco, [t2, t2 + Vector3(0, -0.35, 0)], [0.008, 0.008], Color(0.5, 0.42, 0.3), 4)
				G._skull(deco, dark, t2 + Vector3(0, -0.47, 0), 0.11, Color(0.9, 0.85, 0.72))
		var tip: Vector3 = (tips[0] if not tips.is_empty() else top) + Vector3(0, -0.3, 0)
		return [st.commit(), CP._end(deco, false), CP._end(dark, false), tip])
	var holder := Node3D.new()
	root.add_child(holder)
	RM._put(holder, parts[0], Timber.material())
	if id.ends_with("decorated"):
		RM._put(holder, parts[1], RM._paint(Color.WHITE, 0.6, 0.4), false)
		RM._put(holder, parts[2], CP._vmat("plaster", 0.8), false)
		var L = load("res://scripts/lanterns.gd")
		L.put(holder, 0, parts[3], 0.5, 0.3, true, true)   # (a burning iron lantern hung from the first branch tip)


# A cut stump: a buttressed foot and surface roots, bark round the side, the top sawn across with its growth rings.
# lean > 0: the trunk leans toward +x by that much at the top and is sawn on a slant (the felling cut).
static func _stump_at(st: SurfaceTool, at: Vector3, r: float, h: float, seed: float, lean := 0.0) -> void:
	var pts := [at, at + Vector3(lean * 0.02, h * 0.12, 0), at + Vector3(lean * 0.3, h * 0.45, 0), at + Vector3(0.01 + lean, h, 0)]
	var mid: Vector3 = pts[3]
	var cut := Vector3.UP if lean <= 0.0 else Vector3(-0.45, 1.0, 0.12).normalized()
	var rim := Timber.trunk(st, pts, [r * 1.1, r * 1.03, r, r * 0.98], LIVE_BARK, seed, 14, 0.55, 5, 0.06, cut if lean > 0.0 else Vector3.ZERO)
	Timber.cap(st, mid, cut, rim, END_GRAIN, seed)
	Timber.roots(st, at, r, seed, 5 + int(seed * 3.0) % 2, LIVE_BARK, 1.05)


static func _stump(root: Node3D, id: String) -> void:
	var s := _size(id)
	var parts := RM._cached("t_" + id, func() -> Array:
		var st := CP._begin()
		var a := id.ends_with("A_cut")
		var r := minf(s.x, s.z) * (0.24 if a else 0.27)
		_stump_at(st, Vector3.ZERO, r, s.y * (0.9 if a else 0.96), 0.5 if a else 2.5, 0.16 if a else 0.0)
		return [st.commit()])
	RM._put(root, parts[0], Timber.material())


# A clearing: stumps scattered over the footprint, a felled log with both ends sawn, and chips.
static func _clearing(root: Node3D, id: String) -> void:
	var s := _size(id)
	var parts := RM._cached("t_" + id, func() -> Array:
		var st := CP._begin()
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(id)
		var placed := []
		var log_at := Vector3(s.x * 0.15, 0.25, -s.z * 0.1)
		for k in 30:
			if placed.size() >= int(s.x * s.z / 9.0):
				break
			var p := Vector3(rng.randf_range(-0.42, 0.42) * s.x, 0, rng.randf_range(-0.42, 0.42) * s.z)
			if placed.any(func(q): return (q as Vector3).distance_to(p) < 2.0):
				continue
			if absf(p.z - log_at.z) < 0.9 and absf(p.x - log_at.x) < 2.2:
				continue   # (clear of the log)
			placed.append(p)
			_stump_at(st, p, rng.randf_range(0.2, 0.32), rng.randf_range(0.3, s.y * 0.8), rng.randf() * 6.0)
		# the felled log: lying a little sunk, both ends sawn, a branch stub or two
		var a := log_at + Vector3(-1.4, 0.0, -0.1)
		var b := log_at + Vector3(1.4, 0.05, 0.2)
		var lpts := []
		var lr := []
		for k in 6:
			var f := k / 5.0
			lpts.append(a.lerp(b, f) + Vector3(0, 0.02 * sin(f * 3.0), 0))
			lr.append(lerpf(0.27, 0.22, f))
		var ax := (b - a).normalized()
		var end1 := Timber.trunk(st, lpts, lr, LIVE_BARK, 7.0, 14, 0.0, 1, 0.05)
		var end0 := Timber.first_ring.duplicate()
		Timber.cap(st, lpts[5], ax, end1, END_GRAIN, 7.0)
		Timber.cap(st, lpts[0], -ax, end0, END_GRAIN, 11.0)
		for k in 2:
			var at: Vector3 = a.lerp(b, 0.35 + 0.3 * k)
			var d := (Vector3(0, 0.8, 0) + Vector3(-ax.z, 0, ax.x) * (1.0 if k else -1.0)).normalized()
			var rim := Timber.trunk(st, [at + d * 0.15, at + d * 0.38], [0.06, 0.05], LIVE_BARK, 13.0 + k, 7, 0.0, 1, 0.1)
			Timber.cap(st, at + d * 0.38, d, rim, END_GRAIN.darkened(0.1), 13.0 + k)
		# chips round the stumps
		for p: Vector3 in placed:
			for c in 5:
				var q := p + Vector3(rng.randf_range(-0.8, 0.8), 0.012, rng.randf_range(-0.8, 0.8))
				var yaw := Basis(Vector3.UP, rng.randf() * TAU)
				var w := rng.randf_range(0.04, 0.09)
				var rim := [q + yaw * Vector3(-w, 0, -w * 0.4), q + yaw * Vector3(w, 0, -w * 0.3), q + yaw * Vector3(w * 0.8, 0, w * 0.4), q + yaw * Vector3(-w * 0.7, 0, w * 0.35)]
				Timber.cap(st, q, Vector3.UP, rim, END_GRAIN.lightened(0.05), rng.randf() * 20.0)
		return [st.commit()])
	RM._put(root, parts[0], Timber.material())


static func _no_collide_foliage(root: Node3D) -> void:
	for c in root.get_children():
		if c is MultiMeshInstance3D:
			c.set_meta("no_collide", true)
